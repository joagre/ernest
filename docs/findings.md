# The findings of the release review before 0.14.0

Found on 2026-12-12 over commit `eef1ef4e`, by the release review of [`reviews/release.md`](reviews/release.md), once Milestone 0.14.0 was built. The lines sorted from the readers' lists come first, then what the builds made of them, and the lists stand whole below.

A finding is named by its list's heading and its number, `M 1` or `E1 L2`, since the lists number alike. Where a list numbers each group afresh, the group's first word stands between.

The readers' programs, their briefs, the listings and the checks' outputs are kept outside the repository, in the session's probes directory, `release_0140/`. A path below written `scratch/X/…`, `listings/…`, `diffs/…`, `checks/…` or `bench/…` is under it. `clone/`, or `CLONE`, is the clone the readers read, which a fresh clone of `eef1ef4e` makes again, and a path of the repository is the clone's.

## The readers

Twenty readers, each an agent of its own with the brief `briefs/X.md`. P, K and N ran on the stronger model, and the rest on the coding model at the stronger effort. F1 and F2, the first readers, are new in this review: they read the pages that changed as a first reader does, and mark each sentence they read twice, as item 266 did (the log's *Plain English Where a First Reader Reads, Built*). KI read every line of [`known_issues.md`](known_issues.md) against the code.

The review before 0.13.0 read the report's diff since `v0.12.0`, so the report's readers read its diff since `v0.13.0`: 670 lines added and 301 removed, net of the lines item 254 moved between files, in 93 sections, each changed sentence in its section read whole. The code's readers read their parts' diff since `v0.13.0`.

| Reader | What it read | Its findings |
|---|---|---|
| P | the report's diff against §0 | 7 defects |
| K | the report's diff and the argument, cold | 5 defects, no claim of the argument broken |
| N | the newcomer, with the program `sequencer`, 457 lines in 5 modules, built, its 11 cases passed and run | 3 defects |
| L | the Erlang programmer | 3 defects |
| M | the Gleam programmer | 4 defects |
| F1 | the first reader, the README, *Why Ernest*, the questions, the deployment guide, the tour and the site's pages | 83 marks |
| F2 | the first reader, the language guide | 101 marks |
| U | the guides' and the tour's sections that teach what changed | 4 defects |
| KI | the known issues, each line against the code | 66 lines, none fixed, 5 stale |
| C1 | the lexer, the parser, the formatter, the Emacs mode and the emitter | 6 defects |
| C2 | the checker | 4 defects |
| C4a | the runtime's processes, restarts and code | 4 defects |
| C4b | the runtime's sockets, files and programs, and the helper | 9 defects, each a test or a comment |
| C5 | the shell's Erlang and the installation's | 6 defects |
| C6 | the command line, the builder and the nodes | 3 defects |
| C7 | the tests, the tools, the site and the Makefiles | 2 defects |
| E1 | the standard library | 5 defects |
| E2 | the shell's Ernest, `ern install` and `ern unpack` | 4 defects |
| E3 | the libraries, the examples and the tools' Ernest | 5 defects |
| S | security, over the paths a far end, an archive or a file's other writer reaches | 2 real, 1 of the host's, 2 hardening |

P's counts: reserved words 18 to 13, words read by their position 2 to 8, productions 54 to 55, glossary entries 198 to 202, the prelude's types 10 and 8 functions to 9 and 9, the standard library's declarations 384 to 386, the libraries' 53 to 56, the form's version 4.

## The checks

On nike, OTP 29.1.3, in the clone. A fresh clone's `make` and `make test-full` passed, alone, with no test run again, in 448 s. `make sections` named no section without a test. `make load` and `make service` passed, and `make test-browser` passed three times, 20 tests each. `make sanitize` failed once, `ern_rt_tests:closed_callee_returned_test` at an `assertEqual` of its output, so its programs never ran; the test passed alone five times, and the second run of `make sanitize` passed whole (*Z6*). The panel ran against a real shell on a server of the site's, ernest-httpd from its checkout on 127.0.0.1: a session started from the shell's page and from a Try it, a block pasted and loaded, a transcript's input pasted, Stop, Start and Restart, and the warning, its Extend and the expiry, each as `design/site.md` says.

`make bench` ran three times against nike's release tables of 0.13.0: of 281 rows, 7 were worse by more than a fifth on the median, and 4 of them had a run at the reference. The other three are no regression: `let _ = 1` at the prompt moved because the ratio's reference row moved, 3980 ns against 3940; a burst of 5000 deliveries spans 1.5 to 7.9 µs, its second run inside the reference's range, and the burst of 25000 is faster; and the look's key of 24 at once runs `entered_foreign` and `left_foreign` as `v0.13.0` does.

OTP 29.2 came on 2026-12-09, and holds the fix of report 27, the destructive update pass turned off in every release since 27 (*Z1*). Report 9's issue was closed on 2026-12-11 by a pull request merged into `maint`, in no release yet (*Z2*). Every other issue and pull request [`otp_bugs.md`](otp_bugs.md) cites stands as it says. S found a new defect of the host's, report 41, `erl_tar:extract/2` in memory after a member that is no file and whose name begins with `/` (*S 3*).

## The lines

The buckets of `reviews/release.md`'s step 4: `1` a document's plain fix, `1r` the report's or the plan's, `2a` code that changes nothing seen, `2b` code that follows a report sentence it broke, `3` for the user to decide, `4` filed, `5` clarity.


### Bucket 1

- **N 1, L 1, M 1, N 2, L 3, M 2, F2 Kept (:13)** `1` user — guide/language.md:13: "The report, in three files under [`report/`](../report/language.md)", the link landing on `language.md`, not the index; also guide/why.md:431, "the language, the toolchain and the library, a file each"; the report is five files since item 254. Fix: "in five files under [`report/`](../report/README.md)"; why.md: "the language, the runtime, the toolchain, the shell and the library, a file each". Owner: guide+guide-other.
- **N 27** `1` user — guide/language.md:124 (§1.1): `:type Io.debug` prints `needs a.show`, first explained in §7.3 (line 2325), and §1.5's exercise turns on `Io.debug`'s type. Fix: a forward pointer in §1.1, "its printed type carries `needs a.show` (§7.3)". Owner: guide.
- **U 8** `1` user — guide/language.md:275: the words with a meaning at a place leave out §2.4's bitstring specifiers, and put `compare`, `equality`, `negate` and `show` among the keywords, which §2.4 keeps apart as names with a meaning at a place. Fix: add the specifiers after a segment's `:` or `-`, and set the four names apart as §2.4 does. Owner: guide.
- **N 17, N Every 5** `1` user — guide/language.md:275 (§2.2): "Everywhere else they are names, so a record may have a field `type`" reads as if the thirteen reserved words may be fields; the newcomer wrote `Who(after : Int, …)` and was refused. Fix: say plainly that a reserved word is no variable and no field. Owner: guide.
- **N 9** `1` user — guide/language.md:765 (§3.4): "settles as `Never`" uses `Never` before §4.1 (line 865) explains it. Fix: add "(§4.1)" after `Never`. Owner: guide.
- **M 3** `1` user — guide/language.md:1520 (§5.5): "`adapted(me, Counted) == me` does not compile" fails for mismatched types (`expected Address(Int), found Address(CountMsg)`), not for the rule taught, no equality on addresses. Fix: "`adapted(me, Counted) == adapted(me, Counted)` does not compile". Owner: guide.
- **U 6** `1` user — guide/language.md:1873: "`Never`, the type with no values", where `Never` is now one of many types with no constructor (report §3.5, §9.3; the guide's :2219). Fix: "`Never`, a type with no constructor and so no value". Owner: guide.
- **U 3** `1` user — guide/language.md:2145 (§7.2): says every abstract type has no equality outside its module, false for one that derives `equality` or `compare` (report §3.10, §4.4; the guide's own :413 and :2186 say so). Fix: "Unless its declaration ends in `derives equality` or `derives compare`, it has no equality: …". Owner: guide.
- **N 13** `1` user — guide/language.md:2951 (§8.2): "Three rules keep that harmless." is followed by five unmarked sentences, so the three rules cannot be told apart. Fix: make the three rules a three-item list, their words unchanged. Owner: guide.
- **N 20** `1` user — guide/language.md:3392, :3436 (§9.1, §9.3): "an interface it depends on", "a standard library interface"; the guide never says what an interface is. Fix: a gloss at the first use, what a module exports with its types. Owner: guide.
- **U 7** `1` — guide/language.md:3428 (Completion): "a type after `:` in an annotation", where report §11.2 (shell.md:215) now says "a type or an alias where a type stands". Fix: write the report's words. Owner: guide.
- **L 6** `1` user — guide/language.md:3636 (§10): "`{ok, V}` and `{error, E}` are `Right(v)` and `Left(e)` of an `Either`" contradicts §8.6 (line 3183) at a foreign call; L's declaration of `file:read_file/1` so failed at run time. Fix: append "as idioms; at a foreign call they are different terms (§8.6)". Owner: guide.
- **Z5, F1, F2** `1` user — F1's 83 marks on README.md, guide/why.md, guide/faq.md, guide/deployment.md, tour/README.md and site/projects.md, and F2's 101 on guide/language.md: sentences read twice, each with its rule of `docs/writing.md` and a rewrite. The 46-word cell at deployment.md:400 is no gap of `sentence_ceiling_test`, tables being unmeasured. Fix: as item 266 did, an agent rewrites each marked sentence and rereads its paragraph; a second reads each change against the report. Owner: guide+guide-other+readme+tour+site.
- **U 2** `1` — guide/deployment.md:60: "holds a whole number too large for the host to read", where §12.5 (runtime.md:203) and §11.9 (toolchain.md:613) say "a number, whole or not"; `1.0e400` is refused so. Fix: "holds a number, whole or not, too large for the host to read;". Owner: guide-other.
- **M 12** `1` — guide/deployment.md:106 and the §7 table row at `:411`: the page leads with `no node holds it: no node runs from the directory`, but a directory with no `ernest.pid`, one where no node ever ran among them, gives `no such file or directory`, shown on a fresh `b`. Fix: lead with the `no such file or directory` line and say when each comes. Owner: guide-other.
- **L 9** `1` — guide/faq.md:45: "In place of `global`, a service has one holder on each node" reads as `global`'s promise of one holder in the cluster, against `language.md:2951`. Fix: "There is no cluster-wide name; a service has one holder on each node that offers it…". Owner: guide-other.
- **U 9** `1` — guide/style.md:66: "**old, new**: what `replace` takes, in every module", where `Regex.replace` now takes `(text, pattern, new)` (G.13). Fix: append "; `Regex.replace` takes a `pattern` in `old`'s place". Owner: guide-other.
- **N 28, L 4, L The first question: why.md** `1` — guide/why.md:13, `:25`, `:49`: "host", "floor" and `restarting` are used before the page says them (floor at `language.md:2505` and deployment §2.2; `restarting` at why.md:102, 137). Fix: a link or a clause at each first use. Owner: guide-other.
- **L 10** `1` user — tour/README.md:76: "until `C-c` ends that input (the guide's §1.2)"; §1.2 never mentions `C-c`, §9.3 (line 3422) does. Fix: point to the guide's §9.3. Owner: tour.
- **C1 10, C2 8** `1` — docs/code_glossary.md:36: the **Derives** entry names only "§3.5's `derives compare`"; `derives` is now `{compare | equality, Span}` on `#type_declaration{}` and `compare | equality` on `#type_info{}`. Fix: "§3.5's and §4.4's `derives compare` and `derives equality`, the word and its span". Owner: docs.
- **S 3 (the host's part)** `1` — docs/otp_bugs.md: no report of `erl_tar:extract2/4` (stdlib-8.1.2, line 448) turning its accumulator into `leading_slash` on a non-regular member whose name begins with `/`, so the next regular member raises `case_clause`, or `extract` answers bare `ok`. Fix: a report in the queue, shown with OTP alone. Owner: docs.
- **Z1 (report 27)** `1` — docs/otp_bugs.md, report 27: OTP 29.2 (2026-12-09) fixes it (#12267 closed 2026-12-09, "the destructive update pass has been turned off in all versions since 27 and master"; compiler note OTP-20589, CVE-2026-133560). Fix: report 27's first line names 29.2, release.md step 6. Owner: docs.
- **Z2 (report 9)** `1` — docs/otp_bugs.md, report 9 (#12211): closed 2026-12-11 by PR #12335, merged into maint the same day, in no release yet. Fix: its first line says so; `ern_tcp:file_error/2` goes once Ernest requires the release that holds it. Owner: docs.
- **KI 12** `1` — docs/known_issues.md:11: quotes the label `twice : ((Int) -> Int, Int) -> Int`; another module's function is labeled qualified, `Util.twice : ((Int) -> Int, Int) -> Int`. Fix: quote the qualified label. Owner: known.
- **KI 7** `1` — docs/known_issues.md:14: "the shell's table of commands is a function for one split help text"; the table also holds `about = settingsAbout()`, a call (`shell/command.ern:116`), so it would be no constant without the split. Fix: name both reasons, or drop the clause. Owner: known.
- **KI 1** `1` — docs/known_issues.md:21: names `Process.run` and `Os.run`, not `Process.runEach`, new in 0.14.0, whose judge takes its restart monitor only after `spawn` returns (`process.ern:451-452`); read, not run. Fix: name `Process.runEach` beside `Process.run`. Owner: known.
- **KI 8** `1` — docs/known_issues.md:25: "after 1 to 7 s" no longer holds here: 20,000 faults at once had their lines within 0.12 s, the run about 0.45 s longer, a spawn meanwhile waiting 169 ms, on 24 cores; change or machine not found. Fix: restate the figures with the date and the machine. Owner: known.
- **KI 6** `1` — docs/known_issues.md:26: "where E.28 has it live while it owns one" misquotes E.28, "until the program's end where it owns a table" (`library.md:1264`). Fix: quote E.28 and name the case left, a table closed before the end. Owner: known.
- **KI 9** `1` — docs/known_issues.md:56: "take 429 ms"; ten U+3000 after 100,000 ideographs take 143–161 ms here, `trimEnd` unchanged since v0.13.0. Fix: the new count, with the machine. Owner: known.
- **KI 10** `1` — docs/known_issues.md:57: "400,520 bytes"; 400,515 here, since the fault line holds the trace's line numbers. Fix: "about 400,500 bytes". Owner: known.
- **KI 5** `1` — docs/known_issues.md:77: "Read from `Ernest.Unpack`"; the code is `Ernest.Unpack.Rules.leftoversRemoved` (`unpack/rules.ern:250`), which `ern install` and `ern uninstall` call too (`install.ern:462`, `604`, `705`). Fix: name the function, and add the two jobs. Owner: known.
- **KI 4** `1` — docs/known_issues.md:99: "two places of `ern_rt_tests`"; there are four (`process_status_test`, `held_process_status_test`, `reads_limited_test`, `waits_without_a_time_not_limited_test`), and `ern_open_file_tests:behind_no_read_test` reads so too. Fix: four places of `ern_rt_tests`, and add `behind_no_read_test`. Owner: known.
- **E2 3, E2 10 (its fourth part)** `1` — src/shell/ernest/install.ern:5-12 and :20-23, the module page: drops §11.9's stale `.erc` lines said without `--verbose` (toolchain.md:722) and the pages `ern install` with no argument writes of each package that built where its build fails (:746); its list of what the host answers leaves out `mayWrite`. Fix: restore both clauses; name the access test. Owner: shell-ern.
- **E1 4** `1` — src/stdlib/code.ern:77-83, :89-96, `Code.load`'s page: leaves out of E.28 (library.md:1264-1279) an open file, "one it gave away counted until its end", "or until it is killed", the killed evaluator's `Left(Other("K.x:3 was killed"))`, and the load ended by the caller's kill or restart. Fix: add them. Owner: stdlib.
- **E1 10** `1` — src/stdlib/code.ern:117-118, `hashes`'s page: "the file still answers its definitions". Fix: "`hashes` still answers the file's definitions." Owner: stdlib.
- **E1 12** `1` — src/stdlib/foreign.ern:94, `toBytes`'s page dropped "a `String` among them"; the Random module page narrowed E.13's "everywhere" (library.md:599) to "on every node". Fix: restore the clause; write "everywhere". Owner: stdlib.
- **E1 5** `1` — src/stdlib/io.ern:294-298, `Io.show`'s page: "That full name reads back" now follows the shell's name-alone form, where library.md:294 gives the read-back to the qualified form; the `<abstract>` sentence is left out. Fix: put the read-back clause on the `Io.Timeout` sentence; add the `<abstract>` sentence. Owner: stdlib.
- **E1 9** `1` — src/stdlib/process.ern:106: "The report gives the process, ..." reads as the language report on a page full of report citations. Fix: "A `FaultReport` gives ...". Owner: stdlib.
- **E1 2** `1` — src/stdlib/process.ern:123-130, `FaultReport`'s page: dropped that frames beneath the outermost frame of Ernest code are left out and not counted (E.21, library.md:934). Fix: add "Frames beneath the outermost frame of Ernest code are left out and not counted." Owner: stdlib.
- **E1 3** `1` — src/stdlib/process.ern:341-361 (`run`) and :417-425 (`runEach`): neither page says `run` keeps a process of the library's own that `live` lists, that it is the caller's `callee`, and that the caller faults as a `callForever` where it ends first (E.21, library.md:924). Fix: one sentence on `run`, "as `run` does" on `runEach`. Owner: stdlib.
- **E1 13 (its first two parts)** `1` — src/stdlib/test.ern:331-332, `ends`'s page: "a message the test sends a watcher", where E.24 says the caller (library.md:1096); the `ends` and `reaches` pages drop "and nothing of it reaches the new run" (library.md:1100). Fix: "the caller"; restore the clause. Owner: stdlib.
- **E1 14** `1` — src/stdlib/test.ern:396-406, `Test.capture`'s page: leaves out three rules of E.24 (library.md:1102-1104): the chain's head under a shell and under `ern run`, "and so is what the chain writes from then on", and a capture begun before a restarting function stands. Fix: add the three. Owner: stdlib.
- **E3 2** `1` — src/libs/ets/ets.ern:94-96, `ownedCount`'s page: says the shell names the tables of any input whose process ends; shell.md:50 names them where a later input or `:forget` ends it, and an expression's process names none. Fix: "Where a later input or `:forget` ends the process of an input that bound a name, the shell names each table it owned, by its site, `Ets.new`." Owner: libs.
- **E3 16** `1` — src/libs/json/json.ern, `UnexpectedByte`'s page: leaves out G.6's "the one after a `\` that begins no escape, `x` in `"\x"`" (library.md:1436), before and after the rewrite. Fix: add the clause. Owner: libs.
- **E3 3** `1` — src/libs/markdown/markdown.ern:43-47, the module page: leaves out G.2's "at a line that begins no other block" and "a `|` at the line's start or end bounding none" (library.md:1336), so by the page `a | b` has no cell and `# a | b` begins a table. Fix: carry both clauses in. Owner: libs.
- **E3 12** `1` — src/libs/regex/regex.ern:280 and :312: `replace`'s page names `&`, `\1` and `$1` as written as themselves, `replaceWith`'s only `&` and `\1` (G.13, library.md:1572). Fix: name `$1` in both. Owner: libs.
- **E3 10** `1` — src/libs/uri/uri.ern:29-30, the module page: "decodes them as a browser encodes a form". Fix: "reads them as the URL Standard's form parser does", as G.12 has it (library.md:1547). Owner: libs.

### Bucket 1r

- **K 5** `1r` false — report/language.md:88, §2.1: white space "separates tokens. A blank line has one meaning more", where Appendix A (language.md:1523) refuses a token on a later line than its `.` (`K/t15/w1.ern`, `w3.ern`), and §2.2's `///` reads a line break too. Fix: §2.1 names the line break after a `.` (Appendix A) and before a `///` (§2.2) beside the blank line. Owner: report.
- **K 12, K Kept for a reason (Clock.Alarm)** `1r` — report/language.md:361 and :386, §3.10 and §3.11: `Clock.Alarm` named where the general rules already give its exact equality and its being bound (E.15: an abstract type whose representation is a foreign type). Fix: drop the name from §3.10; §3.11 keeps it only for "resource". Owner: report.
- **K 7** `1r` false — report/language.md:727, §5.2: a call that never returns "is none [no error] as … a statement, an `if`'s branch", but at a result of a type with no constructor §5.4 refuses the statement (`K/t9/e2.ern`) and §5.8 the branch (`K/t4/b9.ern`). Fix: one clause, "where its type fits there (§5.4, §5.8)". Owner: report.
- **K 2 (the list)** `1r` false — report/language.md:1037, §6.9, and docs/soundness.md:206: §6.9's waits that meet an asked restart, and the argument's "four waits", leave out `Test.reaches` and `Test.ends`, which §12.9 and E.24 say meet one; `K/t11/sup.ern` restarts inside `Test.ends`. Fix: §6.9 names the two waits (or "each wait E.21 shows as `Calling`"); the argument drops the count. Owner: report+soundness.
- **C1 5** `1r` — report/language.md, Appendix A: `AbstractDecl = "abstract" TypeDecl` does not derive `abstract type alias`, which the parser accepts and §11.5 (toolchain.md:433) refuses in words, "Mat3 is an alias, which has no constructor for `abstract` to hide". Fix: beside "An `AbstractDecl` whose `TypeDecl` has no `=` parses, and §4.4 refuses it", add "`abstract` before an `AliasDecl` parses, and §11.5 refuses it." Owner: report.
- **K 10** `1r` — report/runtime.md:510, Appendix H, *Supplies*: the listing's `{shown, Type}` is never said to be `Foreign.term`'s supply. Fix: name the term in "The type `Foreign.term` gives its value at is that type alone". Owner: report.
- **K 9** `1r` — report/toolchain.md:62–69, §11.1: the list of what a `.erc` carries names no exported type's declaration, nor whether it is abstract or what it derives, which a dependent needs for §3.10. Fix: a bullet, "each exported type's declaration, whether it is abstract and what it derives". Owner: report.
- **K 8 (the lists)** `1r` — report/library.md:706 and :776, E.17 and E.18: "until a restart of its owner kills it (§6.9)" reads as if every restart kills it, where §6.9 (language.md:1031) keeps one opened before the old run or given to the process; E.23 (:1028) says "as §6.9 says". Fix: "until a restart of its owner ends it as §6.9 says" in the lists. Owner: report.
- **K 11** `1r` — report/library.md:1086, E.24: "the runtime's reaper" stands nowhere else in the report; §12.9 (runtime.md:328) describes the process as "a process of the runtime's own, there from the run's start". Fix: use §12.9's words, or name the process there. Owner: report.
- **K 1** `1r` false — report/library.md:1092, E.24: "The wait's own reads never show a process `Running`", yet a process that computes shows `Running` at every ask (`K/t12/busy.ern`). Meant: the wait's reads never make a waiting process look `Running` (E.21, library.md:906). Fix: "never show a process that waits as `Running`". Owner: report.

### Bucket 2a

- **C1 15** `2a` — src/toolchain's `ern_docs.erl:240`: `text(type_text(...))` is a no-op, `laid_out/1` already answering a binary, and the alias clause beside it has none. Fix: drop `text`. Owner: front.
- **C1 12** `2a` — `ern_format.erl`'s parameters template in `type_declaration/3` and `alias_declaration/2`, and `ern_parser.erl`'s head parse in its two (name, name span, type variables, parameters and spans): copies that must agree. Fix: one helper each. Owner: front.
- **C1 14** `2a` — `ern_format.erl:332`, `token/1`'s comment: names three of the eight words now read as an `ident`. Fix: "a word read by its position (report §2.4)". Owner: front.
- **C1 13** `2a` — `ern_lexer.erl:46`: the comment over `?RESERVED` says "the thirteen reserved words" above a list of eleven. Fix: "the reserved words but `true` and `false`, which `word_token/3` makes tokens of their own". Owner: front.
- **C1 16** `2a` — `ern_lexer_tests.erl:36` and `ern_format_tests.erl:211`: comments restate §2.1 (32 words) and §11.6 (29), from restated.txt. Fix: cite the section and say in the test's own words what it holds. Owner: front.
- **C1 9** `2a` — `ern_parser.erl:505`, `type_declaration/3`'s type-name arm: calls `expect(Rest2, '=')` only for its throw; were it to return, the triple match would fail. Fix: `expected_instead("`=`", hd(Rest2))`. Owner: front.
- **C1 8 (Expected once)** `2a` — `ern_parser.erl`, `member/1` and `declaration_name/1`: each computes the `.` check's `Expected` text at every `on_dot_line/2` call it makes. Fix: compute it once in each. Owner: front.
- **C1 6 (on_dot_line)** `2a` — `ern_parser.erl`: `on_dot_line` with an operator on the later line, the non-ident clauses of `member/1`, `declaration_name/1`, `qualified/3` and `calls/2`, is held by no test. Fix: a parser test reaching each clause. Owner: front.
- **C1 Kept although** `2a` — `ern_parser.erl:1441`, `is_after_closing_dot/1`'s third clause `-> is_first_of_line(Token)`: both callers call `on_dot_line` first, so no later-line token reaches it; `calls/2`'s second clause keeps a comment on "a later line's first token". Fix: make the clause `-> false` and trim the comment. Owner: front.
- **C1 6 (doc check)** `2a` — `ern_parser_tests.erl`, `words_after_a_body_test`: its assertion `g(type,\n/// X.\nX)` sits at depth 1 and holds nothing of `check_docs_attached/3`'s type-head refinement (`ern_parser.erl` ~303); a naive check passes every test. Fix: use `fn f(type : Int) : Int = type +\n/// X.\nX`, which gives "a doc block documents nothing here" only with the refinement. Owner: front.
- **C1 11, C5 11** `2a` — the declaration words in four lists that must agree: `?DECLARATION_WORDS`, `[type, abstract, foreign]` in `ern_parser`'s `is_declaration_head`, and `[type, export, abstract, foreign]` at `ern_shell.erl` ~770 and ~778. Fix: export `ern_parser:is_declaration_word/1` and use it in the shell, `is_word_declaration/1` becoming one line. Owner: front+shell-erl.
- **C2 5** `2a` — `ern_typecheck.erl` ~10870, `equality_leaf/2`: one `case` over a boolean `orelse` and `described_type/2`'s `#type_info{}`, `true` reaching `_ -> inside` only by the pattern's accident. Fix: `case lists:member(...) orelse is_own_type(...) of true -> inside; false -> case described_type(...) of ... end end`. Owner: checker.
- **C2 6, C2 Kept for** `2a` — `ern_typecheck.erl:592` `no_alias/2`, its call at 417, the comment in `one_positional_field` at 623 and `no_alias_test`: named for v0.13.0's "There are no type aliases", which item 244 removed; it refuses a lone constructor named as a type. Fix: rename it `constructor_named_as_type`, its test and the comment to match. Owner: checker.
- **C2 7** `2a` — `ern_typecheck.erl:645`, `abstract_without_constructor/2`: also refuses an abstract alias, so its name understates its work. Fix: rename it `abstract_hides_nothing`. Owner: checker.
- **C1 6 (descriptor)** `2a` — `ern_descriptor.erl:107`, `#type_info{constructors = []} -> never`: removing it fails no emitter test, and the reader found no output it changes. Fix: a test that reaches it, or remove it where nothing does. Owner: emitter.
- **C4a 4** `2a` — comments naming functions that do not exist: `ern_rt.erl:3487` `watched_read/2`, `:2116` `fresh_run/1` (now `/2`), `:4877` `ern_tty:read_loop/2` (`reader/2`); `ern_stdin.erl:80` `shell_holds/0` (`ern_rt`'s); `ern_boundary.erl:154` `met/3` (`ern_rt`'s); `src/runtime/test/ern_waits.erl:537` `reaper_loop/2` (`ern_rt`'s). Fix: qualify or correct each. Owner: runtime.
- **C4a 5** `2a` — `ern_rt.erl:6387`, `ask_restart/1`: `Waits` holds the alias read from `ASK_ALIAS`, beside the next clause's different `Alias`. Fix: rename it `AskAlias`. Owner: runtime.
- **C4a 6** `2a` — `ern_rt.erl:2967-2980`: `kill_started` (marks the roots, then kills) and `started_killed` (only kills, recursively) swap the same two words for different work. Fix: rename the second `spawns_killed/1`. Owner: runtime.
- **C4a 7** `2a` — `ern_streams.erl:272-275`, `captures_ended`: enters `FOREIGN` again though its only caller, `fresh_run/2`, holds it; the reader believes ern_style_tests' `-receives` rule asks it. Fix: say so in the comment, or let the rule accept a wait under its caller's entry. Owner: runtime.
- **C4a 8** `2a` — `src/runtime/test/ern_supervisor_tests.erl:40-55, 123, 354, 527, 535, 764, 899, 1050`: the same Ernest helper (`askUntil`, its `Process.status` match) written nine times. Fix: one `-define` beside `?LIMIT`. Owner: runtime.
- **C4a 9** `2a` — `src/runtime/test/ern_waits.erl:376-420`, `number_watched/1`: keeps a kqueue branch that has never run, since the tests need Linux (`docs/development.md:187`). Fix: drop the kqueue branch, keep the pidfd one. Owner: runtime.
- **C4a Tests (`reaches_asks_nothing`)** `2a` — src/runtime/test/ern_rt_tests.erl, `reaches_asks_nothing_of_resting_processes_test`: with `read_directly`'s two reads merged into one it passed 5 of 5, so it holds nothing of that order, as its own comment admits ("that check seldom fails without it"). Fix: a test that fails without the order, or a comment saying it is unheld. Owner: runtime. (Added here: S3 gave C4a's test table no line.)
- **C4b 1** `2a` — `ern_os.erl`, `wait_for_start`'s `ern_rt:opened_now(erlang:self())`: taken out, every `ern_restart_ends_tests` and `ern_os_tests` restart test passes, so §6.9's "A resource that the process opened before the old run began lives on" is unheld for a running program (`ern_fs`'s and `ern_tcp`'s are held). Fix: add a running program to `opened_before_lives_on_though_held_test_`. Owner: runtime.
- **C4b 2** `2a` — `ern_tcp_tests.erl`'s `socket_closes_after_its_last_byte_test_`, `tls_socket_closes_after_its_last_byte_test_` and `close_answers_soon_after_its_bytes_test_`: all pass with v0.13.0's closer, so the wait on the host is unheld, and their comments name a regression that was not v0.13.0's. Fix: one test that traces the closer while the far end takes nothing and holds that it wakes only on its waiter's answers; correct the comments. Owner: runtime.
- **C4b 3** `2a` — `ern_tls_transport.erl:52-53`, `shutdown(Socket, read_write) -> ern_tcp:emptied(Socket)`: with `gen_tcp:shutdown` put back every test passes, so that the shutdown shuts nothing is unheld. Fix: a test whose far end stalls with the kernel's buffers full as the host's queue empties, or a comment saying the removal is unheld. Owner: runtime.
- **C4b 4** `2a` — `ern_tcp.erl:1514-1519` (`waiter/3`) and `1409-1412` (`lingering/4`): "the host would answer at once" understates the fallback: ssl answers, and every TLS close would end at its 5-second bound with a reset. Fix: say so, and that `tls_closed_socket_sends_what_it_took_test_` fails first. Owner: runtime.
- **C4b 5** `2a` — `ern_tcp.erl:1394-1399`, `first_asking/1`: "under them the host takes it and every send after it at once" overstates; setting a watermark does not clear a busy port (`inet_drv.c:7043-7068`). Fix: "under them the host takes it once it next gives the kernel bytes, and every send after it at once". Owner: runtime.
- **C4b 6** `2a` — `ern_tcp.erl:30-32`: still has the TLS transport's shutdown drop what arrived unread "first", where it now shuts nothing. Fix: "its shutdown of both ways drops what has arrived unread and shuts nothing, and its close drops it first". Owner: runtime.
- **C4b 7** `2a` — `ern_tcp.erl:80-81` (`#closing{}`) and `ern_tcp_tests.erl:5706` (`waiter_of/1`): "its waiter, made at its first wait", where `with_waiter/1` and `asked/5` make it at the first ask. Fix: "made at its first ask" in both. Owner: runtime.
- **C4b 8** `2a` — `src/runtime/test/ern_open_file_tests.erl:461`: cites `waits_for_requests/1`; the function is `/2` (line 401). Fix: `/2`. Owner: runtime.
- **C4b 9** `2a` — `ern_rt.erl`, `stop/1`'s comment: "a socket's and a program's writer (ern_tcp, ern_os)" omits the closer's waiter, which `ern_tcp.erl:1388` stops through it. Fix: add "and a closer's waiter". Owner: runtime.
- **C4b 10, C4b 12** `2a` — `ern_tcp.erl`: `held/1` (700, a CA file's certificates) beside `held/2` (1363, the bytes the host holds); `{unheld, Held}` (604-632, a verify state) beside `unheld` (1401, 1461, the largest watermarks); `Asking`'s `unheld | under | stepped` mixes which marks with whether an answer without a step asks again. Fix: `held/1` → `certificates_of/1`; the values `largest`, `under`, `on_step`, or a kind and a flag. Owner: runtime.
- **C4b 11** `2a` — `ern_tcp.erl`: `asked/1` (1601, the host's socket asked for bytes) and `asked/5` (1442, the closer's waiter asked) name two asks. Fix: rename `asked/5` `waiter_asked/5`. Owner: runtime.
- **C4b 13** `2a` — `ern_tcp.erl:1444`: `Waiting` names a `#closing{}`, where `waiting` is a connection's reads here and the glossary keeps `Waiting` for a cycle's modules. Fix: `Closing1`. Owner: runtime.
- **C4b 15** `2a` — `ern_tcp.erl:1193`, `ern_os.erl:909`: `Watched = erlang:monitor(process, Owner)`, where the glossary says "a `MonitorRef`, not `Watch`". Fix: `MonitorRef1`. Owner: runtime.
- **C4b 16** `2a` — `ern_tcp.erl:1289` and `1382`: `{close, Transport, Socket, Ending, Given, Ended}`, six parts that `closer/1` repacks at once into `#closing{}`, where `code_style.md:34` asks a record. Fix: send `{close, #closing{...}, Given}`. Owner: runtime.
- **C4b 17** `2a` — `ern_tcp.erl:1507`: `marks(unheld, 0)` passes a 0 that is ignored. Fix: a `marks(unheld)` clause, or a define. Owner: runtime.
- **C4b 18** `2a` — `ern_tcp.erl:86-87`: "The closer waits on the host's watermarks between the two (lingering/4)" does not say what the two are. Fix: "...until the first of the two bounds it meets". Owner: runtime.
- **C4b 19** `2a` — `ern_tcp.erl:1245`: "ssl's close no longer waits for the far end's answer" tells the change's history. Fix: "ssl's close waits for no answer of the far end's". Owner: runtime.
- **C4b 20** `2a` — `ern_os.erl:561, 867` (`starting/3`, `over/2`): two of the four `'$ern_run_ended'` clauses (with `ern_tcp.erl:1113`, `ern_os.erl:439`) lack the §6.9 comment, and `starting/3`'s `true` branch cannot be reached. Fix: give the two the same comment; in `starting/3` say no give can be on its way. Owner: runtime.
- **C4b 21** `2a` — `ern_tcp.erl:1440`: the citation "; Report Appendix E.18, §12.5:" falls mid-sentence; `ern_tcp_tests.erl:5185-5188`: "the waiter's case with the code" is a fragment, and "Some 12 seconds" disagrees with slowest.txt's 10.8 s. Fix: the citation opens its own sentence, finish the fragment, give the measured time. Owner: runtime.
- **C4b 22** `2a` — `ern_tcp_tests.erl:5098`: quotes E.18 verbatim in quotation marks, which goes stale silently. Fix: cite the section and say only what the test does. Owner: runtime.
- **C6 9, C6 16 (its fourth part)** `2a` — src/nodes/ern_node.erl:655-658, `decoded/1`'s comment: "a number too long for the host to hold", where the fault is also `1e400` and the report's words are "too large for the host to read" (runtime.md:203). Fix: the report's words. Owner: nodes.
- **C5 2** `2a` — `ern_shell.erl:326`, the lock's `{'DOWN', Ended, process, _, _} -> keep_lock(Taken, queue:filter(...))`: redundant, an ended waiter's grant being passed on by its own `DOWN`; `src/shell/test/ern_shell_host_tests.erl:100` claims "a waiter that ends leaves the queue" and passes without it. Fix: delete the clause and the comment's sentence, or drop the claim from the test. Owner: shell-erl.
- **C5 3** `2a` — `ern_installation.erl:245-247`, `built/1`'s uncompiled-module list (used by `manual_pages/2`): emptied, `ern install` writes `Ernest.Mid.3ern` from a stale `.erc`, against §11.4's "No document or page is written of ... one that uses a module that failed"; no test holds it. Fix: a case in `other_fails`, or a test of a dependent package. Owner: shell-erl.
- **C5 5** `2a` — §11.9's new sentences, untested: the nearest existing directory above `share/man/man3` refused when it cannot be written, and a page that cannot be written after the build passed refused with the host's reason, the package staying. Fix: one test each. Owner: shell-erl.
- **C5 7** `2a` — `ern_shell.erl:4936`, `alias_types/1`: duplicates `type_names/1` (5367) over the same four type forms, and its name suggests it lists aliases. Fix: delete it and call `type_names/1`. Owner: shell-erl.
- **C5 8** `2a` — `ern_shell.erl:4948`, `named_aliases/1`: returns every type name an input writes, not only aliases, and re-parses every declaring input in scope at each `:reload`, even where `Aliased` is `[]` (cost not measured). Fix: rename it `named_types/1`; guard it with `Aliased =/= [] andalso`. Owner: shell-erl.
- **C5 9** `2a` — `ern_shell.erl`, `reached_input/2`: carries `{Session, Changed, Lines, Previous, {Moved, Aliased}}`, re-bound as a four-tuple, against code_style's record rule; one map is `Previous` in `reload_done` (4405) and `Moved` in `reached_inputs`, while `reached_input`'s `Previous` is another; its header gives one of three reasons. Fix: a record such as `#reach{}`, one name for the map, the comment widened. Owner: shell-erl.
- **C5 10** `2a` — `ern_shell.erl`, the lock's process: "holder" in `hold_table/1`, `made_table/0` and `node_locked`'s comment, "keeper" in `keep_lock/2`, `Keeper`, `lock_keeper_ended`, the glossary refusing `Keeper`; monitor references named `Monitor`, `Ended`, `Waiter` where it says `MonitorRef`. Fix: holder throughout, and `MonitorRef` names. Owner: shell-erl.
- **C5 13** `2a` — `ern_installation.erl:296`, `manual_pages/2`'s comment calls the page's source line "its last line naming the module's source" (§11.4's wording); the test's `generated/1` (854) and `first_line/1` call it the first line, which it is in the file. Fix: one name for the line. Owner: shell-erl.
- **C5 14** `2a` — nits: `itself_fails` (157-158) repeats `leaf_with_inner(Work)`; the installation test module's header breaks mid-paragraph at "written whole; it leaves" (24); a double blank line at `ern_shell.erl` 4965-4966. Fix: mend each. Owner: shell-erl.
- **C5 12** `2a` — `ern_installation.erl:325, 331`, `package_pages/3`: counts positions in `ern_page`'s tuples, `lists:keymember(Namespace, 3, Outdated)` and `{Output, _, _, _} <- Pages`, where code_style asks a record for a tuple of more than two that crosses modules. Fix: make the page a record in `ern_page`. Owner: shell-erl+cli.
- **E2 5, E2 12** `2a` — src/shell/ernest/shell.ern:2753-2756, `markOwn`'s comment: does not say that the mark alone now keeps a session's own process's fault from every subscriber (`ern_rt:report/6`), the diff having removed `State.own` and `reportFault`'s filter. Fix: say so. Owner: shell-ern.
- **E2 9** `2a` — src/shell/ernest/complete.ern:58, 211: the parameter `entries : Lister` is a function, and `sourceModules:224` rebinds `entries` to a list; install.ern's `Page.laidOut = None` means current; listing.ern:8's `type alias Call = #(Process, Int)` is read by position. Fix: `listDirectory`; a field named for its meaning; a record `Call(callee, since)`. Owner: shell-ern.
- **E2 10 (its first three parts)** `2a` — src/shell/ernest/install.ern:142-149, `held`'s comment, "and so `share/man/man3`" does not parse; :584-593, `finished`'s, "each of the package's whose module the installation does not hold removed" is garbled; src/shell/ernest/style.ern:154 lacks its period. Fix: rewrite both ("each page at the package's namespace …"); add the period. Owner: shell-ern.
- **E2 6** `2a` — src/shell/ernest/install.ern:747: a local `held` in `manualsRemoved` shadows the module's `held(package, job)` at :150. Fix: `pageNames`. Owner: shell-ern.
- **E2 7** `2a` — src/shell/ernest/install.ern:763-772, `manualsRemoved`: a removal lambda at about 40 columns, where guide/style.md names a part the formatter's split reads worse than. Fix: `let gone = List.sortBy(List.filter(entries, isGone), …)` and a one-line `removedPage(entry)`. Owner: shell-ern.
- **C6 6, C6 16 (its third part), U 1, U 5** `2a` — src/toolchain/cli/ern_cli.erl:1640 `is_node/1`, `as_node`, `run_node`, src/nodes/ern_carrier.erl:277 `is_node/0`, about 22 sites, ern_signals.erl:1-6's "stops the node", guide/faq.md:85 ("A node detects no deadlock") and guide/why.md:302: "node" in its old sense, meaning one started with `--config-dir` (§8.6), where every run is now a node (§8.3). Fix: names after the configuration directory, `has_config_dir` and kin; "the host's node" in ern_signals; "A node started with `--config-dir` …" in both guides. Owner: cli+nodes+guide-other.
- **C6 8** `2a` — src/toolchain/cli/ern_cli.erl:2789-2793, `nowhere_ending`'s comment: "for either the `ern install`" has no pair and does not parse. Fix: "for a node, its rule; for either reader, the ending of an installed package not built where the load path names one; else, for a program, …". Owner: cli.
- **C6 7** `2a` — src/toolchain/cli/ern_cli.erl:2848 `is_manifest/1` answers whether a directory holds a manifest; `ern_conf:float_numeral/1` answers a float; `unread/3` answers the job and file it was given. Fix: `holds_manifest/1`, `float_read/1`, a name for `unread/3` that says what it answers. Owner: cli.
- **C6 12** `2a` — src/toolchain/builder/ern_build.erl:320-331, `held_another/4`'s comment: one list of four advices split over two paragraphs, lines not rewrapped after the rename to `command_word`; src/toolchain/cli/test/ern_cli_tests.erl:11200's `package_manifest_form` comment has an 85-character line. Fix: one paragraph per advice; rewrap both. Owner: cli.
- **C6 5** `2a` — src/toolchain/builder/ern_build.erl:1048-1049, :1167: comments cite `exports/4`, now `names_in/4`, which reads private values too. Fix: cite `names_in/4`; "the names a qualified name reaches". Owner: cli.
- **C6 4, C6 16 (its second part)** `2a` — src/toolchain/builder/ern_build.erl:1814-1830 `unknown_hinted/5`: named and commented for an unknown qualified name, yet `checked/4` passes every diagnostic through it, and it adds the compare and equality helps its comment omits. Fix: move `compare_hinted` and `equality_hinted` into `checked/4`'s comprehension beside `lowercase_hinted`, the helps' order kept. Owner: cli.
- **E1 8** `2a` — src/stdlib/test.ern:297-325: the private foreign `tracingEnded(tracing) : Unit` acts and is named as a value; the constructor `Read(List(Process.Status))` reads as a verb; `got(statuses)` names one word of the text it builds. Fix: `endTracing`, `Statuses`, a name for what `got` builds. Owner: stdlib.
- **E3 13** `2a` user — examples/lease_broker.ern:252, 352, 382: the client's state was renamed `leases`, the name of the broker's `Leases` state, since `held` became the new call, so one name holds two values of two types; the guide links the example. Fix: keep the client's parameter `held`; name the call `holdings(broker)`. Owner: examples.
- **C5 4** `2a` — `ern_shell.erl:4919-4921`, `reached_input/2`'s `is_map_key(QualifiedName, Previous)` half of `IsMoved`: taken out, a session alias over a reloaded session type fails (`mk went: input 4 no longer compiles`), and no test declares such an alias. Fix: add `type S = S(Counter.Msg)` and `type alias A = S` to `reload_through_aliases` in `test/ern_shell_tests.erl`. Owner: tests.
- **C7 2** `2a` — test/ern_machines.erl:296-336, `started/1` with `followed/1` and `listening/2`: where a node never listens, `seen/2` fails and nothing kills that node's `tail -f`, nor the followers of the nodes not yet reached. Fix: kill each follower's number in an `after` around the `listening` loop. Owner: tests.
- **C7 5** `2a` — test/ern_guide_tests.erl:570-573, `services_across_nodes`'s comment: says the test holds `offered` before the listening line, where `same_streams/3` (:985) compares stdout and stderr apart and holds no order. Fix: "so the order of `offered` and the listening line in the two store consoles is not held". Owner: tests.
- **C7 1** `2a` — test/ern_shell_tests.erl:1815, `cycle_listed`: `Test.reaches([...], begun, 60000)` inside `counted_test({waits, 1}, ...)`, whose EUnit limit is 30 s (ern_harness.erl:45, :107), so a cycle never formed is killed with no output. Fix: `ern_harness:wait_ms_text()` for `60000`. Owner: tests.
- **C7 4** `2a` — test/fixtures/bench/pick.ern:248-253, `settled/2`: a local `told` shadows the foreign `told` inside the closure passed to it. Fix: `let fresh = ...`. Owner: tests.
- **C7 3** `2a` — test/fixtures/peers/calls.ern:15 and desk.ern:284, 309-311, 504: `sleeper`, `"sleeper"`, `callSleeper` and `late` survive from `Slow`, which slept; `Hold(_)` never answers. Fix: `silent`, `"silent"`, `callSilent`, `timedOut`. Owner: tests.
- **C7 6** `2a` — test/Makefile:66-70, 104-105: `WAITS` has a rule beside `ALONE` and `HELPERS` but is not in `BEAMS`; the nodes, load, integration and service tests get `ern_waits` only through `named`, whose name and comment say `ern_named`. Fix: `$(WAITS)` in `BEAMS`, or `named`'s comment says it builds `ern_waits` for them. Owner: tests.
- **E3 6** `2a` — tools/citations.ern:141 `numberOf`, tools/site/links.ern:221 `number`, :252/:266 `part`/`partHeading`, tools/manual.ern:141 `groupKey`: four readers of a heading's number that differ (`Appendix E.17 Fs` read in part; `Appendix E` against `E`), documents.ern:348 `reportKey` bridging; no listing wrong yet. Fix: one reader in `Citations`, keyed as `Piece` keys; `reportKey` goes. Owner: tests.
- **E3 8** `2a` — tools/manual.ern:113-126 `merged`: 13 lines of stable merge that the stable `List.sortBy` (library.md:300) gives; added parts default to key 0 (:109), the chapter's groups to the last (:106); `report` (:27) is toolchain.md's path, `section` (:41) the whole chapter. Fix: `List.flatMap(List.sortBy(...))`; one default; `toolchainPath`, `chapter`. Owner: tests.
- **E3 5** `2a` — tools/repository.ern:16, `reportFiles`: cites §0 for the report's five files, a second list beside report/README.md's table, which tools/site/report.ern:29-40 reads. Fix: one reader of the README's table in `Repository`, used by documents, words and the site; at the least, cite report/README.md. Owner: tests.
- **E3 7 (`PartAnchors`)** `2a` — tools/site/links.ern:49: the private alias `PartAnchors` stands in the exported `parts` and `partsLinked`, so tools/site/report.ern:112 spells out `Map(String, Map(String, #(String, String)))`. Fix: export `PartAnchors`; name it at report.ern:112. Owner: tests.
- **E3 14** `2a` — tools/site/links.ern:76: `filedShown` answers the `Shown` of a report file or of a page `ern doc` wrote. Fix: `pageShown`. Owner: tests.
- **E3 9** `2a` — tools/site/report.ern:32 `read` and :215 `contentsWritten` each read report/README.md. Fix: `Report` keeps the README's opening blocks from `read`. Owner: tests.
- **E3 15** `2a` — tools/words.ern:389-410 (`docOf`, `withoutSince`) restate src/toolchain's ern_page.erl:216-229 since-line rule (`split_since`, `is_since_version`): two copies in two languages that must agree; not shown wrong. Fix: a comment citing ern_page.erl, or a test holding the two to one answer. Owner: tests.

### Bucket 2b

- **C1 3** `2b` — `editors/emacs/ernest-mode.el`, `ernest-current-defun` and `ernest-imenu-generic-expression`: on `export type alias Pair(a) = ...` current-defun answers `"alias"`, and imenu leaves aliases out. No report sentence covers the mode; `docs/design/emacs_mode.md:14` names `imenu` and `add-log-current-defun-function`. Fix: `\\(?:alias[ \t]+\\)?` after `type[ \t]+` in both regexps, with a test in the mode's tests. Owner: front.
- **C2 2** `2b` false — `ern_typecheck.erl` ~5165, `named_type_namespace/3` (through `own_type_name/2`, and `lookup_type_name` when qualified): `Ops(..Ints, =compare, ...)` with `type alias Ints = Int` builds, and `Ops(..Ints)` reads it as a namespace lacking a field, against language.md:422's "An alias is no namespace and has no member"; `Ints.compare` in an expression is refused. Fix: refuse a name resolving to an alias there, in the report's words, with a test. Owner: checker.
- **C1 1, E1 1, Z3** `2b` false user — `ern_emitter.erl:2370` `is_builtin/1`, exit 70, "the link places no … in a unit": `'Never'`, dropped though `as_never/2` writes it, crashes `ern build` and the shell on a foreign result's free variable under `Address`, `Reply` or a function type, against §8.4 *Type variables*, a regression; `ern doc` on process.ern crashes at `Int.compare` (:483). Fix: one agent: `'Never'` back; the link places `Int.compare`; tests, one running `ern doc` over src/stdlib. Owner: emitter.
- **C4a 1** `2b` false — `ern_rt.erl:3291-3320`, `held_still/3` and `traces_taken/1`, new in 0.14.0: the tracer's mailbox is drained to empty with no deadline, so under a flood `Test.reaches(..., 300)` answered after 4374 ms, once not within 150 s, against library.md's "Where `ms` milliseconds pass from the call with no ask of `check` passing, it answers `Failed(\"got ss\")`". Fix: both check the deadline and answer `TimeOver`, taking only the traces before the `trace:delivered` marker; a test. Owner: runtime.
- **S 3 (the code's part)** `2b` false — src/shell/ern_unpack.erl:74 `files/1`: an archive whose non-regular member's name begins with `/` ends `ern unpack`, and by reading `ern install archive`, with `case_clause` raised out of `erl_tar`, where §11.9 has an empty segment name nothing (toolchain.md:689); a regular member so named unpacks. Fix: extract only the regular members, `{files, Names}` from what `members/1` lists, with a test. Owner: shell-ern.
- **E2 2 (a bare name)** `2b` false — src/shell/ernest/install.ern:196-202 `nearestThere`: `Path.parent` answers `None` for a bare name and the function answers the absent path, so a man directory named relative to the working directory is refused, `man: no such file or directory; run ern install as a user who may write there`, where §11.9 tests the nearest directory above that is there (toolchain.md:724). Fix: `None -> Path(".")`, as `held` has at :156, with a test. Owner: shell-ern.
- **C6 1, C6 Changed behaviors (its first row)** `2b` false — src/toolchain/cli/ern_cli.erl:2833 `unread_package/1`: the path after `--package-dir` is written raw, `--package-dir my app`, and an escaped one into the command, `c\x1Bg`, against §11.7 (toolchain.md:567); every other site goes through `ern_job:command_clause/3`. Fix: `ern_job:command_word/1` for `Dir`, the clause holding the command left out where the path holds an escaped character, with a test. Owner: cli.
- **C6 15** `2b` false — src/toolchain/builder/ern_build.erl:1349-1357 `members/1`: lists `{Name, compare}` for any `derives`, so beside a type that `derives equality` `Stack.compare` naming the uncompiled module `Src.Main.Stack` is refused `unknown name Src.Main.Stack.compare`, where §4.2 (language.md:489) makes it the module's and §11.1 (toolchain.md:103) says `no module …; compile … first`. Fix: `{compare, _} = Derives`, as `exported_names/1` has it, with a test. Owner: cli.

### Bucket 3

#### The sentences

- **P 10, K 3** `3` false — report/language.md:53 and :66, §0 principles 3 and 5: four sentences ("visible when its name appears", "supplies unwritten", "no name of it", "Every function … is a value") stand flat against §5.6's fill, §4.9, `Unreachable`/`Restarted`, members and E's five primitives; `let start = Peer.spawn` is refused (`K/t14`). Fix: "but where its section states a departure", or write them as the measure. Owner: report. Decide: whether §0 names its departures again.
- **P 5** `3` — report §3.12 against §0 principle 2: an alias only shortens, which §0 keeps out, and no case says it admits it (case 2's reader predicts `type Names = List(String)`, which §3.1 refuses); `ern doc` prints `m : Grid(Three, Three, Float)` for `m : Mat3` (`t8/geo.ern`). Fix: §11.4 writes an alias a declaration names as written, or §0 names the case. Owner: report+front. Decide: which case admits the alias, and whether pages show it.

#### What does §11.9 let an archive's `build`, a manifest's number and a failing `ern install` do? (security)

- **S 1, S 2** `3` — §11.9 (toolchain.md:673, 689, 718) with ern_build.erl:2703 `current/6` and src/shell/ernest/unpack/rules.ern:131, :166-168: an archive's `build/c.erc` with an honest ErnI chunk is read, not compiled, so code in no source runs; an archive's `build/x.beam` escapes the shared-`.beam` refusal held to `ebin` and shadows another package's module. Security. Fix: `ern unpack` and `ern install` refuse a member under the package's `build`, §11.9 saying so; or `build`'s `.beam` held to `ebin`'s tests. Owner: report+shell-ern. Decide: which rule?
- **C6 2, C6 10, C6 16 (its first part)** `3` false — src/toolchain/builder/ern_package.erl:102-109, ern_conf.erl:17-39: a manifest holding `1e400` has no `ernest` read, so the release test is skipped, against toolchain.md:631; `integer/1` throws where `float_numeral/1` leaves a marker, so `{"a": 1e400} {}` says `holds more than one JSON value`. Fix: one marker, `ernest` read from the decoded value, the comment rewritten; or §11.9 says none is read. Owner: cli+report. Decide: which, its reader asks?
- **E2 4, C5 Report sentences** `3` false — src/shell/ernest/install.ern:223-240 `rebuilt`, §11.9 (toolchain.md:736-738, 746): a package with modules left uncompiled, using one that failed, gets no "does not build" line, and its pages are written (`Ernest.Mid.Alone.3ern`, by §11.4's per-module rule), where §11.9 promises the line and pages "of each package that built"; the line's absence predates the release. Fix: a §11.9 sentence, the code following. Owner: report+shell-ern+shell-erl. Decide: has such a package "built", for its line and its pages?
- **C6 11** `3` — §11.9 and §12.5 (toolchain.md:613, runtime.md:203): a number too small, `1e-400`, is read as `0.0`, which only ern_conf.erl:21-22 says; `utilization-interval` then reads `is not a count of milliseconds above 0`, and a manifest's passes. Fix: a sentence in §11.9 and §12.5, or none. Owner: report. Decide: does the report say a number too small for the host is read as `0.0`, or leave it to the host's semantics?
- **E2 1** `3` — src/shell/ernest/install.ern:603-610 `finished`: a page refused after the build passed exits 1 naming the page alone, the new package installed, no `installed` line under `--verbose`, the gone pages not removed; §11.9 (toolchain.md:746, 748) says only "what the build left stands", so the user reads a failed install. Fix: the package line and the removals before the refusal, or a clause that the package is installed. Owner: report+shell-ern. Decide: which, with its §11.9 sentence?
- **E2 2 (a file in the man directory's place)** `3` — install.ern:196-202 `nearestThere`: answers the nearest path standing of any kind, so a regular file at `share/man` passes the access test and the job is refused after the build, `prefix/share/man/man3: no such file or directory`; built by hand. Fix: an ancestor only where `Fs.stat` says directory, a non-directory refused up front, "not a directory", a text §11.9 lacks. Owner: shell-ern+report. Decide: refused before the job writes anything?
- **C5 Outside my** `3` — the builder: in a failing `ern install --verbose`, the build printed `read Leaf from …/leaf/build/leaf.erc` just after Leaf failed to compile; not examined. Owner: cli. Decide: whether a build reads a failed module's earlier `.erc`, read first as a possible defect.
- **C5 6** `3` — `ern_installation.erl:75`, `may_write/1`: the probe changes the directory's mode to its own, said to touch "its change time alone", but on a non-writable setgid directory the user owns and whose group they are not of, Linux clears the setgid bit. Fix: say so in the comment, or a known corner. Owner: shell-erl+known. Decide: the comment, a known line, or a probe that changes nothing.

#### Where does a type with no constructor meet coverage and the argument's I2? (soundness)

- **K The argument (I2's wording)** `3` — docs/soundness.md:161, I2: "Each address of `a` has the type `Address(M)` for the mailbox type `M` of `a`", while §8.4 now lets foreign code give a never-crossed process as `Address(m)` for any type with no constructor, which :54 and :332 argue by messages; the step follows, no program exploits it. Soundness. Fix: I2 names an address at a type with no constructor. Owner: soundness. Decide: whether I2 is reworded.
- **P 2, P Where the language (no empty `match`)** `3` — report §5.9: coverage asks for `Left(_)` on `Either(Never, Int)`, a clause no value reaches, and does not call it redundant (`t7/n1`, `n3`); its body cannot be written honestly, `match q { }` being refused (`n2`). Fix: coverage asks for no clause at a position of a type with no constructor, and accepts one written. Owner: report+checker. Decide: whether §5.9's sentence goes.

#### Which passages of the guide move, which are cut, and what does it teach?

- **N 8, N 18, M 8, L Guide sentences: 1152, M As a Gleam reader: too long §4.5** `3` user — `guide/language.md:1152` (§4.5 *Fan-out*): the socket write's 8192/4096 marks repeat §8.8 (line 3261), and say "host" before §5.4 (line 1426) defines it; *Pacing* and *Fan-out* are 40% of §4.5. Fix: "a socket write paces its writer (§8.8)" (M), or *Pacing* its own subsection with the figures once in §8.8 (N). Owner: guide. Decide: which recut, if either.
- **N 10, L Where I would close: §4.1, L Guide sentences: 847–853** `3` user — `guide/language.md:847-853` (§4.1 *What receives*): the exception uses `monitor`, `kill` and `Process.fromAddress` before §5.2 and §5.3 teach them, ahead of the reader's first process. Fix: move the exception to §5, or mark it "skip on a first reading". Owner: guide. Decide: whether to move or mark it.
- **N 12, M 11, L Guide sentences: 1524–1539** `3` user — `guide/language.md:1535-1539` (§5.5): which process `self()`, `Process.current()` and `monitor` belong to in an adapted address's function is hard to place, and the second bullet runs two clauses together. Fix: split the second bullet (M), or lead with the one-node case and leave the other two to the report (N). Owner: guide. Decide: split the sentence, or recut the passage.
- **M 9, M As a Gleam reader: too long §7.1** `3` user — `guide/language.md` §7.1 (1921 words): lines 2089–2141, about half, teach testing under *Modules and namespaces*, so a reader looking for testing finds no heading in the contents. Fix: give testing a heading of its own. Owner: guide. Decide: whether testing gets a subsection, and whether its number moves §7.2 on.
- **N 23, N Every 6** `3` user — `guide/language.md` §7.1: the guide names neither `Test.reaches` (new in 0.14.0 beside `Test.ends`, which §7.1 teaches) nor `Int.max`; the newcomer wrote a max by hand and found both only by `:browse`. Fix: one sentence in §7.1 for `Test.reaches`. Owner: guide. Decide: whether the guide teaches `Test.reaches`.
- **L 7** `3` user — `guide/language.md:3185` (§8.6): "A small Erlang helper returns the Ernest shape" is the only way shown; L's `readf2.ern` decodes `{ok, Bin}` with no Erlang, declaring `#(Foreign.Term, Foreign.Term)` and comparing the tag to `Foreign.atom("ok")`; a bare `ok | {error, R}` still needs the helper. Fix: show the declaration first and say when a helper is needed. Owner: guide. Decide: whether §8.6 teaches a second way beside the helper.
- **N 6, M 7, L Where I would close: README 55 and why.md 139–169** `3` user — `README.md:51`, `:55`, `guide/why.md:141`, `:169`: Gleam's `process.receive` panic is told three times; README:55 and "no shared secret, no port mapper, no mesh" speak only to readers of Gleam or Erlang's distribution. Fix: keep the Gleam detail once, at why.md:169, leaving the README the refusal and the link. Owner: readme+guide-other. Decide: whether to cut README:55's Gleam sentences and why.md:141's copy.
- **N 29, M As a Gleam reader: too long why.md Abstract types** `3` — `guide/why.md:306` (*Abstract types and requirements*): the paragraph defines the three forms by Gleam's and type classes' words before the page shows them; M finds the section long, two of its forms being Gleam's. Fix: move the paragraph below the three examples. Owner: guide-other. Decide: whether to recut the section.
- **M 10, M As a Gleam reader: too long why.md Code travels** `3` — `guide/why.md:74-98` (*Code travels*): the `:reload` versions transcript is about versions in the shell, not code crossing to a node, and repeats tour chapter 5. Fix: cut it to a pointer to tour chapter 5. Owner: guide-other. Decide: whether to cut it.

#### What do §11.5's helps and its count of errors promise?

- **P 7, P Where the language (one equality error), U Outside my area, N 26, N Every 2** `3` false user — report/toolchain.md:372, §11.5: "The checker reports every error that does not follow from another", yet of three equality errors one is reported; U's `Map.put` error hides behind a later `a == a`; N's `Meet(_)` came only once `Alive(_)` was mended. Fix: report each, or §11.5 says which come one at a time. Owner: checker+report. Decide: which.
- **N 24, P Where the language (`List.first`)** `3` user — `ern build`: an unknown qualified name with no name near gets no help line, `main.ern:18:5: unknown name Optional.forEach`, and `List.first` (`List.fold` gets `foldLeft`), as §11.5's nearest-name rule gives (toolchain.md:360); the prompt gives `:browse Optional lists Optional's names`. Fix: the build's refusal points somewhere, or names the module's nearest names. Owner: checker+report. Decide: whether §11.5 gives a build's unknown qualified name a help where none is near.
- **N 25, N Every 1** `3` user — `ern build`, `member.ern:97:17`: `Alive(_)` in a pattern gets `Alive has named fields` with ``help: write `Alive(from = ...)` ``, as report §5.10 (`language.md:822`) gives it; to match any `Alive` the form is `Alive()`. Fix: in a pattern the help names `Alive()`. Owner: checker+report. Decide: whether §5.10's help for that pattern names `Alive()`.
- **C2 4** `3` — `ern_typecheck.erl` ~10800, `written_help({field, ...})`: for `export abstract type Handler = Handler(run : (Int) -> Int)` the help writes `type Handler(e) = ...`, and following it is refused as a private type an export names; §11.5 gives only a plain type's example. Fix: write the declaration's own `export` and `abstract`, at the prompt without `export`, and a sentence in §11.5. Owner: checker+report. Decide: the help's text and §11.5's sentence.
- **C2 9** `3` — `ern_typecheck.erl`, the `receiving` help: `fn pair(f : (Int) -> Int, g : (Int) -> Int)` given `waiting` twice names `f`, and after that fix a second build names `g`; §11.5's "the parameter's function type" is singular, so the code follows it. Fix (the reader's, optional): one help writing every parameter the call's arguments need. Owner: checker+report. Decide: whether the help names them all.
- **C2 10** `3` — the parser's help for `n <- o;` in a block: "`<-` is one token; write `a < -1` to compare with a negative number" does not name the form meant, `let n <- o`; met writing Ernest. Fix: where the left of `<-` is a pattern at a statement's start, the help writes `let n <- o`. Owner: front. Decide: whether that help is added (an error's text).

#### What does `derives equality` promise across modules?

- **K 4** `3` false — report/language.md:1618 (glossary), §3.10, §4.4: an abstract type "which another module compares only where it derives `equality` or `compare`", yet `Foreign.term(a) == Foreign.term(b)` builds on a `Ticket` deriving nothing, and on a lambda (`K/t6`). Fix: §4.4 says a value `Foreign.term` took compares as its term; the gloss gains "but through `Foreign.term`". Owner: report+checker. Decide: state the way round, or close it.
- **U 4** `3` user — guide/language.md:2197: the guide shows ``help: remove `derives equality`; no other module can compare a Ticket``, which the code prints and neither §4.4 (language.md:538) nor §11.5 gives, nor its sibling for a type that is not abstract. Fix: §11.5 gains both helps beside the `==` help, report first; otherwise the guide drops the line. Owner: report+guide. Decide: which.
- **P 1, P Each rule (§3.10, "to no other")** `3` — report §3.10, §4.4 against §4.6: which parameters a `derives equality` type gives `==`'s constraint to is read from its hidden fields; changing `Tag(Int)` to `Tag(count : Int, seen : List(p))` refuses an unchanged client, its page and `:browse` line unchanged (`t11`). Fix: §11.4 and the interface mark each parameter equality reaches, `abstract type Tag(p=) derives equality`. Owner: report+checker. Decide: whether the constraint is declared, not read through.
- **E1 6** `3` — the `derives equality` new on `OrderedMap.Map`, `OrderedSet.Set`, `Clock.Alarm`, `Random.Seed` and `Peer.Service`: `Test.equal` on two sets type-checks, and its failure says `expected <abstract>, got another value written the same`. Fix: the OrderedMap and OrderedSet pages tell a test to compare `toList`, or `Io.show` gets a form for an abstract value. Owner: stdlib. Decide: which (its reader leaves it to the user)?
- **C1 Changed behaviors** `3` — `derives`: the report has no text for the refusal of `derives compare, equality` at its `,` nor its help, nor for "`derives` names compare or equality, not …", which a user who writes them meets; §3.5 states only the rule. Owner: report+front. Decide: whether §3.5 or §11.5 gains these texts.

#### What may an alias name, and what may a module keep private?

- **P 6, C2 3** `3` false — toolchain.md:433 (§11.5) and `ern_typecheck:abstract_alias/2`: the help for an abstract alias writes `export` only where the source did, so private `abstract type alias Mat3 = Int` is helped to `abstract type Mat3 = Mat3(...)`, refused next by §4.4; §11.5 writes `export` outside the prompt; no test holds the private case. Fix: `["export " || not AtPrompt]`, with that test. Owner: checker. Decide: whether a help adds an `export` the source did not write.
- **P 9** `3` — report §3.12, §11.5: with `type alias Money = Int`, `Money.toString(3)` gives `no module Money under the source root or on the load path` (`t4/a1.ern`, from `ern_build`), though the module declares `Money`. Fix: the help ``Money is an alias of Int, and names no namespace: `Int.toString` ``. Owner: cli+checker. Decide: the help and its text.
- **P Each rule (§3.12's marks)** `3` — report/language.md §3.12 (:414): "A mark is refused in its body…" and "A mark on an argument marks its variable once…" exist only for an alias with foreign marks, and buy little (principle 5). Fix: the reader proposes none. Owner: report. Decide: whether the two sentences stay.
- **P Kept past its reason** `3` — report/language.md:240, §3.1: "Elsewhere, `type Failure = Down(String)` … `rename the constructor`" refuses a program that would run and that no reader misreads as an alias, `Down` taking no parameter (`t12/g1.ern`; `g2` builds; aliases alike, `g3`, `g4`). Fix: drop the "Elsewhere" half; keep the half whose help writes `type alias`. Owner: report+checker. Decide: whether a lone constructor named as a type is refused where no alias is meant.
- **E3 7 (`Markdown.TableRow`)** `3` — src/libs/markdown/markdown.ern:103: the private alias `TableRow` leads tools/site/report.ern:46 to spell out `Optional(List(List(List(Markdown.Inline))))`, and the page shows `rows : List(List(List(Inline)))`. Fix: export `TableRow` with `since 0.14.0`, or leave it. Owner: libs. Decide: does `Markdown` export `TableRow`, a library export?

#### Does the library gain, keep or rename a function: a second way, a missing verb, a parameter's name?

- **N 16, N 31, N Every 3** `3` user — `guide/language.md:584` (§2.9): "`forEach` … stand wherever they apply" led the newcomer to `Optional.forEach`, refused as `unknown name Optional.forEach`; his program repeats `match x { Some(v) -> act(v) | None -> Unit }` at three sites. Fix: `Optional.forEach(optional, f)`, or the sentence says which kinds lack which verbs. Owner: stdlib+guide. Decide: whether `Optional` gains `forEach` (E.0's verbs) or the guide narrows the sentence.
- **P Each rule (`Process.runEach`)** `3` — report E.21: `Process.run(f)` is now `runEach` at one element, a second way that E.0 rule 2 excuses ("a more general one at one argument") and names no pair for (principle 2). Fix: the reader proposes none. Owner: report+stdlib. Decide: whether `run` stays beside `runEach` unpaired.
- **E1 7** `3` — src/stdlib/process.ern:444 `runEach(xs : List(a), f : ...)` and E.21 (library.md:926): guide/style.md:38-40 names an exported list parameter for its role, `list`, as `List.filter(list, keep)`. Fix: `list` in the code and in E.21. Owner: stdlib+report. Decide: is `runEach`'s parameter `list`?
- **P Each rule (`Regex.replace`)** `3` — report G.13: `replace` is `replaceWith` at a constant function and buys little; a library's, where E.0 rule 4 does not hold. Fix: the reader proposes none. Owner: libs. Decide: whether `Regex` keeps both.
- **E3 17** `3` — 23 of the repository's 25 `Regex.compile` calls compile a pattern fixed in the source and fault on `Left` (14 in tools: words 5, links 4, citations 2, documents, code_block, regex 1 each; 9 in doc examples). Fix: a `Regex` function that compiles a literal pattern or faults, or an entry of the feedback file. Owner: libs. Decide: a second way, which its reader leaves to the user: a function, or felt?

#### Do the words read by position stay so, and where does one begin a declaration?

- **C1 2** `3` — `ern_parser.erl:1166`, `refuse_juxtaposition/2`: at top level a declaration word right after an expression begins a declaration, so `let y = f export` builds another program, and `f foreign` is refused a line later; §2.4 and Appendix A allow it, a hazard new in this release. Fix: except only a word beginning its line, after a sentence in §2.4 or Appendix A. Owner: front+report. Decide: whether that word must begin its line (the reader's principle 1).
- **P 8, C1 4** `3` — report §2.4, §11.5, `ern_parser`'s `token_help`: `type T = A` in a block gets ``the type name `T` cannot follow an expression`` with the call help, naming nothing to write; the report says nothing of a type in a block. Fix: where `is_declaration_head` holds in a statement, the help says a declaration stands at a module's top level. Owner: front+report. Decide: the help's words, and whether the report gains a sentence.
- **P Each rule (§2.4)** `3` — report §2.4: `export`, `abstract`, `foreign` and `receiving` read by position buy little and ride on the uniform rule (principle 5), costing §11.2.2's two-token reading and P 8's message. Fix: the reader proposes none. Owner: report+front. Decide: whether the four stay words read by position or are reserved again.
- **C1 7** `3` — `ern_parser.erl:826-840`, `type_or_none/2` and `is_annotation_ended/1`: a speculative parse of a whole type inside `try` decides whether `receiving` after `a=` is a mark, against the header's "no backtracking" and principle 4. Fix: a mark where `receiving` is followed by a type name, `#(`, or an identifier not a declaration word; it passes every parser test, and both functions go. Owner: front. Decide: whether the two-token rule replaces the speculative parse, accepting what Appendix A accepts.

#### Is any name renamed that a reader could not predict?

- **N Names: the prelude's** `3` — prelude names the newcomer could not predict, with his guesses: `adapted` (`adapt`, `Address.map`), `restarting` (`restartable`), bare `Unlimited` (`RestartLimit.Unlimited`, `Always`), `answer` (`reply`), `fault` (`panic`, `crash`), `Down` with `Returned`, `Unknown` (`Ended`; `Finished`, `AlreadyEnded`), `demonitor` (`unmonitor`), `Optional`, `Either`, `Left`, `Right` (`Option`, `Result`, `Error`, `Ok`). Fix: none proposed. Owner: report+stdlib. Decide: whether any is renamed, each word searched as release.md step 4 says.
- **N Names: `Io` and `Peer`** `3` — `Io.show` (`show` in the prelude, `String.show`; it does no I/O), `Io.errorText` (`Io.Error.toString`, `Io.describe`), `Io.NotListed`, `Io.OtherType`, `Io.NotLoaded`, `Io.Unreachable` as `Peer`'s answers (a `Peer.Error`), `Peer.utilization` (`Peer.load`). Fix: none proposed. Owner: report+stdlib. Decide: whether any is renamed, as above.
- **N Names: `Clock`, `Tcp`, `Code`, `Test`** `3` — `Clock.alarm` (`Clock.after`, `Clock.timer`), `Tcp.give` (`Tcp.handOver`, `Tcp.setOwner`), `Code.running`, which answers addresses (`Process.running`), `Test.reaches` (`Test.eventually`, `Test.waitUntil`). Fix: none proposed. Owner: report+stdlib. Decide: whether any is renamed, as above.
- **N Names: lists and text, C4a Where Ernest (List.length, Optional), C4b Where writing (List names)** `3` — names three readers guessed: `List.size`, `String.size` (`length`; `List.length` by all three, `String.length`, `List.head`), `List.last` with no `List.first`, `Optional.withDefault` (`orElse`, `getOrElse`), `String.fromUtf8Piece` (`fromUtf8Chunk`), `List.forEach` (`List.each`), `<>` (`List.append`), `Optional` (`Option`); each error named the name clearly. Fix: none proposed. Owner: report+stdlib. Decide: whether any is renamed, as above, or a felt entry records the guesses.

#### Does each known issue's line stand, and is its code mended or its loss stated?

- **KI 2** `3` false — `docs/known_issues.md:23`, §12.1: a restart while a `monitor`'s wrap waits in `Io.readLine()` loses the line: `(sleep 1; printf 'first\nsecond\n') | ern run a.erc` printed `run 1 read: Some("second")` both runs, against §12.1's "what it would have taken is the next read's". `ern_stdin:watched_input/2` watches the recipient, which lives on. Fix: KI recommends mending the code over a report sentence that input is lost. Owner: runtime+report. Decide: mend the code, or state the loss in §12.1.
- **KI 3** `3` false — `docs/known_issues.md:24`, §6.2, E.28: a fault in a load's evaluator after the load answered surfaces nowhere: `ern run main.erc` printed `load: Right(Unit)`, `done`, status 0, no fault line, against §6.2's "The one silence in the language"; an E.28 sentence would state a second silence. Fix: KI recommends a code fix in `ern_rt:evaluated_lives/1`. Owner: runtime+report. Decide: mend the code, or state it in E.28.
- **KI 11, KI Kept: lines 30 and 35, KI Every line: kinds not stated, C4a 3** `3` — docs/known_issues.md: lines 30 and 35 have their report sentence now (§8.4, §12.3; §12.5's *A reload*); 12, 51, 65 and 86 state no kind, 26 and 86 arguably decided. Line 30 still runs (C4a's `ern@cameback:'-$type_2/0-fun-0-'/1`). Fix: mark each decided, or name its code defect (line 30: `ern_boundary:wrapped/1` unwraps once more; line 86: `ern_page:is_current/2`). Owner: known+runtime. Decide: each line's kind.
- **KI Kept: Os.run's keeper** `3` — `src/stdlib/os.ern` `run`/`watchCaller`: since item 250 a restart kills each program its process opened in the old run, so the keeper may be redundant, and with it line 21's `Os.run` half; a program opened as the restart comes may count as the new run's (§6.9), which the keeper still covers. Not measured; KI marks it for the user. Fix: none proposed. Owner: stdlib+known. Decide: whether the keeper stays.

#### What do `Test.reaches` and `Test.ends` promise at 0 ms and at a restart?

- **K 6** `3` false — report/library.md:1100, E.24: at `ms` 0 or less, `reaches` and `ends` answer "as they would once `ms` had passed", read as `Failed` (E.0 rule 8: a timeout "before any other answer"), yet `reaches([p], true, 0)` and `ends(p, 0)` on an ended process answer `Passed` (`K/t3/reach.ern`). Fix: "they ask once, at the call, and answer `Passed` where that passes, otherwise as once `ms` had passed". Owner: report+stdlib. Decide: whether the report states the code's order.
- **E1 13 (its added claim)** `3` — src/stdlib/test.ern:254, :348, the `reaches` and `ends` pages: "the caller reads no message of its mailbox but a restart asked for", which E.24 does not state; not run. Fix: E.24 states it, or the pages drop it. Owner: stdlib+report. Decide: does E.24 promise it?
- **K 2 (a peer's answer)** `3` — report §6.9, §12.9: silent on whether a wait on a peer's answer (compute, find, spawn, utilization), which E.21 shows `Calling` (library.md:950), meets an asked restart; not shown. Fix: a sentence in §6.9 stating what the code does. Owner: report+nodes. Decide: what happens there, read from the code.

#### Does a module page keep a claim its appendix does not make, or restate another page?

- **E3 4** `3` — src/libs/regex/regex.ern:320, `replaceWith`'s page: "Either fault comes before `f` is called", which the code holds (:349) and G.13 (library.md:1572, 1580) does not state; an `f` that sends a message meets the order. Fix: G.13 gains the sentence, or the page drops it. Owner: libs+report. Decide: does G.13 promise the faults come before `f` is first called?
- **E1 11** `3` — src/stdlib/code.ern:15-18, the module page: "whose result type is `Unit` or a type variable" drops "that stands nowhere else in its type", which `running`'s page (:134) and E.28 (library.md:1285) keep, and the paragraph restates `running`'s page. Fix: cut the paragraph, or add the qualifier. Owner: stdlib. Decide: cut or mend?
- **E1 15** `3` — src/stdlib/tcp.ern:443-451, `connect`'s page restates `listen`'s address rules (:259-273) nearly word for word; the behavior matches E.18 (library.md:828). Fix: `connect`'s page says "`host` is read as `listen` reads it" and stops. Owner: stdlib. Decide: does `connect`'s page point at `listen`'s instead of restating it, a recut?

#### Is the host's work done in Ernest where E.0 rule 1 asks it?

- **E3 1** `3` false — src/libs/uri/uri.ern:487-496 and G.12 (library.md:1549): `queryToString` is Ernest around `uri_string:compose_query/1`, where E.0 rule 1 makes it Ernest alone within 3× the host; a loop over the module's `percentEncoded` gave the host's output in at most 1.6× its time. Fix: `queryToString` in Ernest, `composedQuery` and the `[]` case gone, G.12 "It is Ernest alone". Owner: libs+report. Decide: does G.12 change so (its reader leaves it to the user)?
- **E2 8** `3` — install.ern:43-46, :853-859 (`Page`, `pageWritten`): the host lays out every outdated page, hands all the texts to Ernest at once, and Ernest hands each back to the host to write; E.0 rule 1 and leanness; cost not measured. Fix: Ernest writes the page over `Fs` (a temporary file, its mode, a rename), or `manualPages` answers paths and the host lays out each page at its write. Owner: shell-ern+shell-erl. Decide: which, or neither?

#### Which helps meet another language's habits, Erlang's and Gleam's?

- **L 2** `3` — at the prompt `erlang:node()` gets `help: a module's function is written with '.', as 'List.map'`, and `erlang.node()` then `unknown name erlang` with no help; an Erlang module is reached by a `foreign fn` (guide §8.5), the first thing an Erlang programmer types. Fix: where the name before `:` is lowercase, the help names `foreign fn f() : T = "erlang:node/0"`. Owner: front+report. Decide: whether §11.5 gains that help.
- **M 13** `3` — Gleam habits with no help or a misleading one: `True`, `False`, `Nil`; `let assert Some(n) =`; `use n <- …` ("a call is written `f(x)`"); `todo`; `pub fn`, no `export` named; `process.send`; at the shell `:load counter` and `:load Counter.ern`, no `:load Counter`. Fix: help lines that name `true`/`false`, `Unit`, `fault`, `<-` and `export`. Owner: front+shell-ern+report. Decide: which helps §11.5 and §11.2 gain.

#### Do §5.2's exemption for a call that never returns and §4.9's order of supply change?

- **P 4, P Each rule (§5.2)** `3` — report/language.md:727, §5.2: `spawn(tick(0))` is refused, yet `spawn(if c then tick(0) else tick(1))` builds and runs `tick` in `main`, never spawning (`t7/n3`, `n4`). Fix: an `if`, a `match` or a `receive` whose every branch is such a call is such a call. Owner: report+checker. Decide: whether §5.2's branch exemption narrows so.
- **P 3, P Each rule (§4.9)** `3` — report §4.9, the order of supply: after `Io.show(v)`, `v < v` builds and `compare(v, v)` is refused, while `#(…) < #(…)` is refused and `compare(#(…), #(…))` builds (`t6`); the rule states the checker's order of work and buys little. Fix (untried): "`show` is supplied after every other requirement of its definition". Owner: report+checker. Decide: whether §4.9's order changes.

#### Are a block's local functions inferred in the order they name one another?

- **C2 1** `3` — `ern_typecheck.erl` ~8700-8760, `infer_statements/6` and `release/3`: local fns are inferred in declared order, a call to a later one meeting its monomorphic placeholder and the caller ending with it: k1 is refused as "a recursive call", f4 closes `loop`'s mailbox to Never, where reordered or top-level twins build; §3.9 orders only a module's. Marked for the user. Owner: checker+report. Decide: whether a block's local fns are inferred each after those they name, as a module's.

#### Is a check's `Process` sent by host identity the process behind the check?

- **C4a 2** `3` false — `ern_rt.erl:1657-1677`, `ask_monitor/2` and `demonitor/1`: since v0.13.0 they drop `process_of`, so a check's `Process` foreign code sends raw is monitored as the check's process (a killed target's monitor told `Returned`), against §8.4's "A `Process` foreign code gives that names a check's process (§10) is the process behind the check". Fix: keep `process_of`, or narrow §8.4 to a `Process` crossing a check. Owner: runtime+report. Decide: which; the reader leaves it to the user.

#### Does a `:reload` keep what a later input declared of a type?

- **C5 1** `3` false — `ern_shell.erl`, `new_version/5` (5010) through `compiled_again/2`, with `retyped/2` (6260): a `:reload` compiles the earlier input again from its plain text, so a session type that a later input declared `abstract` (or `derives equality`) turns plain, its constructors usable again, against §11.2.2's "as the later declaration writes it"; the report is silent on a reload. Fix: carry each type's flags into the new version, or a sentence in §11.2.8. Owner: shell-erl+report. Decide: which.

#### Does `ern test` over a directory end its refusal by the package it did not read?

- **C6 3** `3` false — src/toolchain/cli/ern_cli.erl:2802-2815 `unread/3`: `ern test dir` leaves out the unread ending that §11.2 (toolchain.md:171) gives with no exception, a directory's modules each run "as `ern test file.erc` runs it"; `unread_package_none_test_` holds the code's choice. Fix: §11.2 gains the exception, or the job is passed for a directory's files. Owner: report+cli. Decide: does `ern test dir` end the refusal as `ern test file.erc` does?

#### Alone

- **P The counts (Appendix H)** `3` — report/runtime.md:368, Appendix H: the form gained the empty constructor list and a sentence on a lambda's own type, and its version stays 4; the reader could not tell whether a definition's hash changed, which moves the version. Fix: read the emitter against v0.13.0, and move the version to 5 where a hash changed. Owner: report+emitter. Decide: whether 0.14.0 changed what a definition hashes to.
- **C4a Report silences** `3` — `ern_rt.erl:2070`, `is_standing/3`: a spawn whose spawner's chain was killed starts nothing; no report sentence says so, and the reader could not show the race with a program. Owner: report+runtime. Decide: whether the report gains a sentence, or a known line takes it.
- **L 11** `3` — `guide/deployment.md:285`, `:463`: `Counter.serve receiving, 3120 bytes`; on the dev build b's idle counter showed 94392 bytes, twice, about 30 times; the page says the figure varies. Fix: none until measured on the release. Owner: guide-other+runtime. Decide: once measured on the release, whether the figure is stale or an idle process's memory grew.
- **Z1 (the requirement)** `3` — OTP 29.2 fixes report 27, and the emitter's `no_ssa_opt_destructive_update` (`ern_compile:compiled/2`) and the half of `literal_grown_in_place_test` that fails when the fix runs it go once Ernest requires 29.2; README.md:101 asks for "Erlang/OTP 29". Fix: once required, both go and the README names 29.2. Owner: readme+emitter+tests. Decide: whether 0.14.0 requires OTP 29.2.
- **C4b 14** `3` — the closer's new process (`ern_tcp`) is called the waiter, which the glossary turns away (Subscriber: "Not `Listener`, `Waiter`"; Monitor: "Not ... `Waiters`"), and it has no entry. Fix: a **Waiter** entry beside **Closer**, or another name. Owner: docs+runtime. Decide: the name, the word searched across Ernest as release.md step 4 asks.
- **C1 17** `3` — `ernest-mode.el`, `ernest--operator-line-p`, against `ern format`: a lone `=` after a head's line comment (`type U // why` / `= A | B`, `fn f() // c`, `let x // c`) goes to column 4 in Emacs, 0 in `ern format`. Fix: teach the mode, or the column in §11.6. Owner: front+report. Decide: mend the mode, state the column in §11.6, or a known line beside "In Emacs, a reindent of a block whose `let`".

### Bucket 4

- **N 3, L 12, M 4, Z4** `4` user — `README.md:104-111`: "To install the newest release, 0.13.0" in the install block, while the page's transcripts print `Ernest 0.14.0` and the guide teaches `Test.ends`, "Since 0.14.0". Filed: release: step 5 of `docs/reviews/release.md`, `README.md`'s *Installing* names the release, its two download links and the archive's name.
- **N 32, N Every 4, KI Where: after, C4a Where Ernest (after), C6 13** `4` — `after` is reserved everywhere: refused as a local (`let after = Clock.monotonic()`) and as a field (`Who(after : Int, …)`), the natural word after a term or for a second reading of the clock; met by four readers, the message clear. Filed: felt new (S2, S3); S4 filed C6 13 dropped: the log's *Reserved Words by One Rule* (2026-12-08) keeps `after` reserved.
- **U 10, L Where the language: a hole, KI Where: a hole, C4b Where writing (interpolation), E3 22, L Guide sentences: 233** `4` user — a string hole takes only a name or a field (report §2.5, guide/language.md:233): `"\{Int.toString(n)}"` and `"\{Io.show(x)}"` are refused, so each printed value takes a `let` first, six times in KI's eight programs, eight in C4b's `close.ern`. Filed: felt new (S1, S2, S3); S4 filed E3 22 dropped: the log's *String Interpolation, Admitted* (2026-12-01).
- **N 33, C4a Where Ernest (named fields), C4b Where writing (named fields), M 16, E1 L2** `4` — a constructor of two fields or more takes named fields: `Put(k, v)` is refused; a pattern takes no `_` for them (`Alive(_)`, `Meet(_)`, `Saw(_)`, `Down(=reason, ..)` refused; `Saw(down = _)` or `Alive()` needed); each request is `fn(reply) = Fetch(=key, =reply)` where Gleam writes `Fetch(key, _)`, 46 sites in src/stdlib. Filed: felt new.
- **K Where the language (a library's constructor), C4a Where Ernest (qualified)** `4` — a library's constructor is written qualified: `Supervisor.group(OneForAll, …)` is refused with ``write `Supervisor.OneForAll` ``, and `Test.Failed`, `Test.Passed` and `Process.Receiving` must be qualified, while the prelude's `Unlimited` and `RestartLimit` are plain. Filed: felt new.
- **C4a Where Ernest (receive), C6 14** `4` — a process meant only to wait has no form for it: a `receive` cannot hold only `after`, and `receive { _ -> Unit }` is refused, a spawned function's mailbox being `Never`; each reader made up a message type, `type Idle = Wake`, `Ended(Down)`. Filed: felt new.
- **K Where the language (a statement)** `4` — a call whose result is a type with no constructor stands as no statement without `let _ =`, and that help speaks of discarding a value that cannot exist (K 7). Filed: felt new.
- **K Where the language (`: Never`)** `4` — a function annotated `: Never` can be neither spawned nor `main` (`K/t9/e3.ern`, `e4.ern`), though the same function unannotated can; §6.2 and §8.1 state both. Filed: felt new.
- **K Where the language (an alias's mailbox)** `4` — an aliased function type takes `receiving` only as a result, `: Handler receiving M`; no parameter or field can give `Handler` a mailbox. Filed: felt new.
- **P Where the language (`ern build`)** `4` — `ern build main.ern` does not build the module `main.ern` uses (`no module Stack, which Main uses … compile Stack first`), so each test of two modules took two builds in order. Filed: felt new.
- **C4b Where writing (ern run)** `4` user — writing Ernest: `ern run x.ern` is refused; a program is built with `ern build x.ern` and then run as `x.erc`, the two steps README.md's lines 115-116 teach. Filed: felt new.
- **N 34** `4` — a test of several steps cannot chain `Test.Result`: `<-` takes `Optional` and `Either` only, so `checks.ern` has `match Test.ends(...) { Test.Passed -> ... | failed -> failed }` three times; N asks for `Test.andThen`, `Test.all([...])` or `Test.Result` as an `Either`. Filed: felt new.
- **N 35** `4` — dropping a value inside a callback takes a block, `fn(_, address) = { let _ = Address.call(...); Unit }`, the shape of the guide's own `ask.ern` (lines 1051-1054). Filed: felt new.
- **N 36** `4` — a caller whose request faults its callee gets `None`, as for a timeout; to learn the leader faulted, the client must `monitorRestarts` every member (guide §6.2), which shaped the program's `Failure` type. Filed: felt new.
- **N 37** `4` — one mailbox type puts a wrapper on every clause: `Request(...)` on eight clauses of `serve`, and `adapted(self(), Request)` carried in the member's state; as designed, and the largest share of the typing. Filed: felt new.
- **N 38** `4` — a `receive` guard calls nothing: `when leading(state)` became an `if` inside the clause, which serves only where the message need not stay in the mailbox. Filed: felt new.
- **N 39** `4` — `self()` in a spawned lambda silently means the child: `spawn(fn() = send(self(), Hello(1)))` in a `main receiving Msg` builds and dies with `P02.main faulted: deadlock`, `P02.main:4`, and nothing points at the send. Filed: felt new.
- **N 40** `4` — nothing says a helper duplicates the library or goes unused (`Ballot.later` was `Int.max`; helpers only the tests used), by the no-warnings design. Filed: felt new.
- **L Where the language: a debug print, M 15** `4` — `Io.debug` inside a generic function asks `needs a.show` of it and of every generic caller up the chain (why.md:380), where `io:format("~p")` or Gleam's debug print asks nothing of a signature. Filed: felt new.
- **L Where the language: a requirement** `4` — a requirement is never inferred: an unannotated `fn sorted(list) = List.sort(Io.debug(list))` is refused with `List.sort needs a.compare`. Filed: felt new.
- **L Where the language: OTP results** `4` — `Foreign` reads bool, bytes, float, int, list and string, and no tuple or atom, so an `{ok, X}` result needs the tuple declaration and a bare `ok | {error, R}` an Erlang helper, or its reason as text (`Left("{error,enoent}")`); see L 7. Filed: felt new.
- **M 14** `4` — a helper that spawns on a peer, `fn onPeer(name : String, f : () -> Unit receiving m) … = Peer.spawn(name, f, 5000)`, is refused since the compiler does not see `f`'s captures (guide line 2583); the lambda must be written at the spawn. Filed: felt new.
- **C4a Where Ernest (`()`), C4b Where writing (`()`)** `4` — writing Ernest: `()` is not `Unit`, met by both readers. Filed: felt new.
- **C4a Where Ernest (Foreign.term)** `4` — writing Ernest: `Foreign.term` of a tuple gives a host tuple, so a list was passed instead. Filed: felt new.
- **C4a Where Ernest (restarting)** `4` — writing Ernest: `restarting(...)` returns a function that must then be called with `()`. Filed: felt new.
- **E1 L1, E2 14** `4` — `type alias IoReply(a) = Reply(Either(Io.Error, a))` declared privately, one comment each, in fs.ern:138, os.ern:145, tcp.ern:95 and src/shell/ernest/shell.ern:188, 52 uses; terminal.ern:81 spells it out. A private alias cannot be shared, and exporting one adds API. Filed: felt new.
- **E1 L3** `4` — `callLimited`, `callUnlimited`, `takeLimited`, `takeUnlimited`, `closed` and `closedOrTimedOut` declared identically in os.ern:194-228 and tcp.ern:204-238, `callLimited` a third time in fs.ern:661, clones.txt's top entry; E.0 rule 1 keeps each primitive private, which forces the copies. Filed: felt new.
- **E1 L4** `4` — `let reference : Address(Msg) = system(Foreign.atom("..."))`, with its foreign `system`, 8 times in 6 modules. Filed: felt new.
- **E1 L5** `4` — `Set(list) as set : Set(a)` 44 times in ordered_map and ordered_set, the name unused in 41 bodies, there only so the page shows it (guide/style.md:41). Filed: felt new.
- **E1 L6, E2 19, E3 21** `4` — private functions whose type names no type of their program's own: 38 of 80 Ernest and 58 of 79 foreign in src/stdlib (`isLinkLocal(bytes : Bytes)` new); 140 of 369 in src/shell/ernest (`nearestThere`, `madeOpen`, `writable` new); 319 of 713 in libs, examples, tour and tools, manual.ern 22 of 22, carrying unnamed groups. Filed: felt new.
- **E1 L7** `4` — doc text repeats a host cost: the raise under a recursion not in tail position, 5 times (bytes.ern:320, float.ern:118, string.ern:559, 577, 613), the cost item 167 is about; and a read or accept dropped at a restart, in 10 lines of io, os and tcp. Filed: felt new.
- **E2 15** `4` — `Path` has no `compare`, so sorting entries by name goes through `Path.toString`, install.ern:354 and :764, the second new. Filed: felt new.
- **E2 16** `4` — `Fs.makeDir` takes no mode and makes missing parents with the host's mask, so install.ern:182-192 `madeOpen` recurses over the parents itself to set 0o755. Filed: felt new.
- **E2 17** `4` — `Io.Error` carries no path, so `Unpack.Rules.refusedAt(p, Fs.op(p, …))` writes it twice at 32 sites: install.ern 15, unpack/rules.ern 15, unpack.ern 2. Filed: felt new.
- **E2 18** `4` — install.ern:748: a named predicate needs `fn(entry : Fs.Entry)`, where the same lambda inline in `List.filter` needs no annotation; without it, `the type whose field kind is read is not determined`. Filed: felt new.
- **E3 18** `4` — a guard written `let _ <- if c then Left(text) else Right(Unit)`, 6 sites in the reader's area (manual.ern 3, one new) and 13 in all; `Either` has no function that answers `Left` where a condition fails (library.md:567-574). Filed: felt new.
- **E3 19** `4` — grouping a list at each element that starts a group, a fold and `List.reverse(List.map(groups, List.reverse))`, 5 sites (documents.ern:104, 873; manual.ern:135; words.ern:383, 525), three new; `List` has no split before each element a predicate holds for. Filed: felt new.
- **E3 20** `4` — the projection `C(=field) -> Some(field) | _ -> None` at 45 sites, 33 in the reader's area, report.ern:46's `tableRows` new; its reader calls it ordinary ML and gives it for the count. Filed: felt new.
- **C7 Behaviors I ran (`ern_waits:told/1`)** `4` — src/runtime/test/ern_waits.erl:552-560: `told/1` sets and clears the host's global `trace_pattern` on `ern_peer:hold_utilization/3`, so two `told` waits at once on one node would end each other's trace; `called/3` and `returned/3` share the form; not shown, and no test runs two. Filed: known new.
- **S 4** `4` — src/shell/ernest/install.ern:341, :351 `copied`: `ern install dir` judges an entry's kind from the listing and reads it by name, following a link swapped in between; it needs a race, not shown. Filed: known "`ern install` of a directory reads each entry after it lists it".
- **S 5** `4` — src/shell/ern_unpack.erl:56, :74: `erl_tar:extract({binary, Bytes}, [memory, compressed])` bounds nothing an archive expands to; the archive is pinned, so it denies the job alone; the reader proposes `{max_size, N}` with a §11.9 rule. Filed: known "`ern unpack` and `ern install` hold an archive's files in memory".
- **K 8 (the citation)** `4` — report/language.md:896 (§6.2) and :1029 (§6.9): the reader would drop E.17 from two citations of a `give`. Filed: dropped: wrong, as the cited sentences show; §6.2's list cites E.17 for a close of an open file, and §6.9's for the open file it names, not for a give.
- **N Things kept: `:browse Address`** `4` — `:browse Address` prints the two lines `:browse Prelude` already prints, and lists `Address` as a name of its own; N marks it a candidate, reason unverified. Filed: dropped: as designed, guide §2.9 (`language.md:582`) says the two prelude functions stand under `Address` and `:browse Address` lists them.
- **C7 Changed behaviors (the host's limits)** `4` — toolchain.md:50, :253: the node's end at the host's limits, `no more index entries in atom_tab`, is held by no test since `load_past_atoms_test_` went. Filed: dropped: decided with the user, the log's *`load_past_atoms` Removed* (2026-12-08).
- **C7 Changed behaviors (the board)** `4` — guide/language.md:2931: `board.ern` is compiled by `guide_examples_test_` and never run; the reader's run printed what the guide says. Filed: dropped: item 228's decision, the log's *The Guide's First Service on Two Nodes, Built* (2026-12-08), compiled with no run since `ern_nodes_tests:proxy_finds_again` runs a proxy across nodes.

### Bucket 5

- **P 11** `5` — report §2.4: a word read by position is also a type variable, `fn h(x : needs) : needs needs needs.compare` builds (`t2/tv.ern`), right by "identifiers everywhere else", with no example. Asked: one example in §2.4, or nothing. Owner: report.
- **K Kept for a reason (§3.9's two lists)** `5` — report/language.md:324 and :336, §3.9: "Inference asks for an annotation at" and "Inference asks for one too at" stand apart with no stated difference, read as a split kept from an earlier layout. Asked: state the difference, or make the two one list. Owner: report.
- **N 21** `5` user — `guide/language.md:77` (§0): `String.toUtf8("buy milk")` goes unexplained (that `Fs.write` takes `Bytes`), and "prelude" at line 91 comes long before §2.9 defines it, though it points there. Asked: a clause for each. Owner: guide.
- **N 14** `5` user — `guide/language.md:93`, `:580`, `:1541`, `:2087`: "principle 3 of report §0", "Admission rule 2 of report Appendix E.0", "shape rule 8", "shape rule 6" number lists the reader is told he need not read; "shape rule" is never said. Asked: each rule in words, the number kept as the pointer. Owner: guide.
- **N 15** `5` user — `guide/language.md:578-580` (§2.9): "as regular expressions belong to `Regex`" comes before the sentence saying `Regex` ships with the toolchain, so the reader did not know it was there to use. Asked: say first that the toolchain ships these libraries and a program names them with no flag. Owner: guide.
- **N 11** `5` user — `guide/language.md:707` (§3.3): "`let empty = fresh()` is polymorphic where `fresh` … answers `Stack([])`, a `Stack(a)` of a type `Stack` the module declares" took three readings, and its bullet leans on foreign values, addresses, replies and abstract types not yet taught. Asked: a two-line code example in place of the sentence. Owner: guide.
- **L Guide sentences: 940, L Where I would close: §4.4** `5` user — `guide/language.md:940` (§4.4): the process-only effect variable `receiving e+`, which L tripped on and where in a hurry L would close the page. Asked: nothing beyond the remark. Owner: guide.
- **N 19** `5` user — `guide/language.md:1877` (§6.5): "as a `gen_server` listens in its `init`" assumes Erlang/OTP outside §10. Asked: drop the comparison, or move it to §10. Owner: guide.
- **L Guide sentences: 2534** `5` user — `guide/language.md:2534` (§8.1): a node reads every `.erc` beneath its program's root, "a trap", though the refusal was clear when L met it. Asked: nothing beyond the remark. Owner: guide.
- **N 22** `5` user — `guide/language.md:3640` (§10): "There is no `hibernate`." says only what another system has. Asked: add the consequence, or drop the line. Owner: guide.
- **M As a Gleam reader: too long §8.2, L Where I would close: deployment** `5` — `guide/language.md` §8.2, 3270 words, its later parts marked to be read when needed, and the waits behind a silent peer, `deployment.md:200-204` and `language.md:2953-2959`, which L would skim. Asked: nothing beyond "too long". Owner: guide+guide-other.
- **L 8, L Guide sentences: 1986, L The first question: FAQ** `5` — `guide/faq.md:35`: the supervisor answer does not say a sibling restarts only at its next wait, so a busy one keeps the faulted child down; L's `busy.ern` answered `None` to three calls over 2002 ms. Guide §6.6 (line 1986) says it, and the answer points there. Asked: one sentence, with a pointer to §6.6. Owner: guide-other.
- **M 5** `5` — `guide/faq.md:47`: "a caller's full mailbox would hold back the sender of the reply the caller waits on" seems to contradict §4.3 (line 914) and §4.5 (line 967), where an answer never goes through the caller's typed mailbox. Asked: argue from two servers that send to each other, or say the reply shares the host's mailbox. Owner: guide-other.
- **N 30** `5` — `guide/faq.md:99`: "its *carrier*, the host's distribution as a node runs it" did not parse for N, and "cookie" is never said. Asked: "the cookie, the shared secret of Erlang's distribution, …", and a plain sentence for the carrier, which F1 19's rewrite (Z5) gives. Owner: guide-other.
- **M 6** `5` — `guide/why.md:169`: "A test's mailbox type is in its type, `Test.Case(m)`" is listed as a difference from Gleam, with nothing shown of what it catches. Asked: show the mistake it refuses, or drop it from the list. Owner: guide-other.
- **L The first question: tour** `5` user — `tour/README.md`: who may spawn on `foo`, and can `foo` refuse code? Only `why.md:210` and `deployment.md:44` say a listed peer runs anything. Asked: the tour to say so. Owner: tour.
- **N 4** `5` user — `README.md:13-16`: "two things Erlang does not quite give" and the second bullet start from Erlang's two-version rule, so a reader who does not know it meets the limit before what Ernest does. Asked: lead each bullet with Ernest's behavior and put Erlang last. Owner: readme.
- **L The first question: README** `5` user — `README.md:16`: what do unlimited versions cost? Only `faq.md:105` and deployment §4.2 say no code is purged and a node is restarted when the host's tables fill. Asked: the README to answer it. Owner: readme.
- **L 5** `5` user — `README.md:18`: "not, as in Erlang, a message that sits in the mailbox forever" reads to an Erlang reader as if the leak is gone, while a message of the mailbox's type that no clause takes still sits (guide line 3632, `faq.md:77`). Asked: "a message of another type is a compile error…". Owner: readme.
- **N 5** `5` user — `README.md:48-51`: `Right`, `let far <-` and `Some(5) : Optional(Int)` are relied on before anything says what they are. Asked: half a sentence, "a `Right` is the success case of an `Either`, and `<-` unwraps it". Owner: readme.
- **L Sentences I suspect: the deadlock** `5` — `README.md:75`: "A deadlock of the whole program is found" carries no qualifier, while a node with a configuration directory detects none (why.md:13 says so) and, L suspects without measuring, still pays the counted spawn (why.md:302). L finds it disclosed. Asked: nothing beyond the remark. Owner: readme.
- **N 7** `5` user — `README.md:80-87`, *Where to begin*: six places with no order between the tour and the guide; `hello.ern` appears only inside the install block. Asked: one sentence, "new to Ernest: the tour first, then the guide". Owner: readme.
- **N Every 8** `5` — `ern format --check .` printed four bare file names and status 1, which N understood only from guide §9.1; the output is §11.6's. Asked: nothing explicit. Owner: front.
- **C1 8 (one pass)** `5` — `ern_parser.erl`: the `.` check is written at twelve sites, `on_dot_line/2` in `member` (twice), `declaration_name` (twice), `let_name`, `qualified` (three times), `calls` (twice) and `path_segments`. Asked: one pass over the tokens that refuses any `.` whose next token stands on a later line, stating Appendix A's sentence in one place. Owner: front.
- **L When I strayed: a peer's name** `5` — a mistyped peer name answers `Left(Io.NotListed)`, correct, and naming no peer. Asked: nothing explicit; naming the peer would change `Peer`'s answer, the library's interface. Owner: stdlib.
- **E3 11** `5` — src/libs/time/time.ern:7-8, the module page: "A text form of a date belongs to its owner, which writes it over `toCivil`", which mirrors G's "is its owner's" (library.md:1505), leaves the reader unsure whose owner is meant. Asked: "Time writes no text form of a date: a program writes the one it needs from `toCivil`'s fields, and `Clock.toString` writes RFC 3339's." Owner: libs.

### Counted

**Lines by bucket**: `1` 47, `1r` 10, `2a` 80, `2b` 8, `3` 76, `4` 45, `5` 26; 292 in all.

**Marks by bucket**:
- `false`: `1r` 4, `2b` 7, `3` 13; 24 in all.
- `user`: `1` 13, `2a` 1, `2b` 1, `3` 12, `4` 3, `5` 14; 44 in all.

**`3` by heading**: The sentences 2; §11.9 (security) 8; a type with no constructor (soundness) 2; the guide's passages 9; §11.5's helps 6; `derives equality` 5; the alias 5; the library's interface 5; words read by position 4; names 4; known issues 4; `Test.reaches` and `Test.ends` 3; module pages 3; E.0 rule 1 2; another language's habits 2; §5.2 and §4.9 2; local functions 1; §8.4 1; `:reload` 1; `ern test dir` 1; Alone 6.

**Each sorter's lines and the joined lines they went to**:
- S1: 47 lines → 47 joined lines; 7 of its lines joined another file's.
- S2: 86 lines → 83 joined lines (N 1 with N 2; N 33 with M 16; L's hole with L Guide sentences: 233); 9 of its lines joined another file's.
- S3: 87 lines → 87 joined lines; 11 of its lines joined another file's.
- S4: 88 lines → 88 joined lines; 7 of its lines joined another file's.
- 308 sorter lines went to 287 joined lines; the other five joined lines are Z1 (report 27), Z1 (the requirement), Z2, Z5, and C4a Tests.

**The Z findings**: Z1 → two lines, `1` (report 27, docs) and `3` (the requirement, Alone); Z2 → `1`; Z3 → the `2b` line of C1 1 and E1 1; Z4 → the `4` release line of N 3, L 12 and M 4 (S2's only line on README's 0.13.0); Z5 → one `1` line. F2's fact at guide/language.md:13 joined the readers' "three files" line, not Z5.

**A line no sorter made**: C4a Tests (`reaches_asks_nothing`), `2a`, from C4a's test table, which S3 gave no line and the brief names.

**Joins across two sorters' files**:
- S1 U 1, U 5 + S4 C6 6, C6 16 (its third part): "node" in its old sense; `1` + `2a` → `2a`.
- S3 C1 1 + S4 E1 1 (+ Z3): the link's exit 70; `2b`.
- S3 C5 Report sentences + S4 E2 4: has a package with uncompiled modules "built"; `3`.
- S1 P 7, P Where (one equality error), U Outside + S2 N 26, N Every 2: §11.5's "every error"; `3`.
- S1 P Where (`List.first`) + S2 N 24: no help for an unknown name with none near; `4` + `3` → `3`.
- S1 P 6 + S3 C2 3: the abstract alias's help drops `export`; `3` + `2b` → `3`.
- S1 P 8 + S3 C1 4: a `type` declared in a block; `3`.
- S2 N Names: lists and text + S3 C4a/C4b names (`List.length`, `Option`); `3`.
- S2 KI 11 + S3 C4a 3: known issue line 30, the function that came back; `3` + `4` → `3`.
- S2 N 32, N Every 4, KI after + S3 C4a after + S4 C6 13: `after` reserved; `4`.
- S1 U 10 + S2 L hole, KI hole, L Guide sentences: 233 + S3 C4b interpolation + S4 E3 22: the hole; `4` (L 233's `5` takes `4`).
- S2 N 33, M 16 + S3 C4a/C4b named fields + S4 E1 L2: named fields; `4`.
- S1 K a library's constructor + S3 C4a qualified: a library's constructor written qualified; `4`.
- S3 C4a receive + S4 C6 14: a process that only waits; `4`.

**Filings the sorters disagree on**, both kept on the line: `after` (felt by S2 and S3, C6 13 dropped by S4) and the hole (felt by S1, S2 and S3, E3 22 dropped by S4).

**Sentences Z5 rewrites that a reader's line also touches**, for another fault, so the line goes first: guide/language.md:275 (U 8, N 17), :707 (N 11), :765 (N 9), :847 (N 10), :940 (L 940), :1152 (N 8), :1538 (N 12, M 11), :1541 and :2087 (N 14), :1873 (U 6, whose fact F2's rewrite keeps), :1986 (L 8), :3436 (N 20); guide/faq.md:35 (L 8), :47 (M 5), :99 (N 30); README.md:51, :55 (N 6); guide/why.md:25, :49 (N 28); guide/deployment.md:106 (M 12).

## The builds

Every `1` and `1r` line is made by the session, each read against the report, and committed before the rest (`63b8c678` and `ca7a5ace`); *K 2* rewrote section 5 of the argument in the same commit. The session's own *Z9* is a `1r` line, and *Z11* and *Z12*, facts the rewriters saw, are `1` lines, all made.

*Z5*, the first readers' marks, is made as item 266 made its pages: an agent on the coding model at the stronger effort rewrote F1's marks and another F2's, 182 of 184 made, and a third and a fourth read each change against the old sentence and the report. F1's mark 79 stands, since its rewrite claimed more than the report's glossary, whose words the sentence is; F2's mark 81 was already mended. The two checks mended 12 faults the rewrites had made, 4 in the deployment guide and 8 in the language guide, conditions turned into statements and claims widened or dropped, and saw 5 the pages already had, which the session made (*Z14*, *Z15*).

The `5` lines are dropped after the session read each, as a release review drops a line of clarity; none leaves a reader wrong. *M 5* was read again after the rewrite of `faq.md:47`: a reply reaches the caller's process, so the question's argument holds.

The `2a` and `2b` lines are built by seven agents, one for each owner's files, each in a clone of `eef1ef4e`, and applied; each `2b` line and each new test was seen to fail on the old code. *C1 1*'s crash had a second cause, the builder's: in the library's own source root a supplied member's scheme came from the prelude with no position, so `ern doc src/stdlib/process.ern` placed no unit for `Int.compare`; a new test documents each module of the library and of the libraries alone. *S 3*'s code extracts an archive's regular files alone, which spares the host's defect, report 41 of `otp_bugs.md`, but where a member that is no file shares its name with a file.

These come back as the builders left them:

- *E3 6*: dropped. The four readers of a heading's number differ on purpose: `words.ern` reads `11.2.1 The shell` as `11.2` by its comment, and `Links.number` reads a number whole by its rule; one reader would need a mode that spares nothing.
- *E3 5*: the smaller of its two fixes, the comment, is made. One reader of the README's table would need a root, since the site reads a fixture's.
- *E3 15*: nothing to build; `words.ern` already cites `ern_page.erl`'s rule it restates.
- *C7 2*: compiled and not run, since `ern_machines` needs the network's machines, which pull a pushed commit.
- *C2 2*: built, with a refusal whose text the report does not give, `Ints is an alias, which is no namespace`; the text is the user's (*Z10*).
- *C4a 1*: built otherwise than the line wrote. With the tracer keeping the deadline, a wait of 100 ms still answered after 1968 ms and 10927 ms under a flood, the tracer held in the host's read of the busy process; the caller now counts the time, and the probe answers in 301 ms where it took 4374. The first check, the read at the call, is made whatever its time, which E.24 does not say (*Z16*).
- *C4a Tests* and *C4b 3*: a comment, since no test that fails without the order or the record could be written. *C4a 7* took the comment too, and *C1 6*'s descriptor a test that fails without its clause.
- A last agent made what the builders left: *C6 6*'s names after the configuration directory in the nodes', the shell's and the launcher's code, `ern_carrier:has_config_dir/0` and the runtime's `carrier` option among them; §11.4's page line in the comments and tests that followed the old words; *E1 8*'s `Statuses`; *C5 12*'s `#page{}`, in `ern_page.hrl`, with its glossary entry; and a test of the shell's path of *C1 1*, which failed with `'Never'` taken out.
- *C4a 2*, *C4a 3* and *C4b 14* are `3`, for the user.

The known issues gain the session's *Z6* and *Z7*, tests that failed once, and *C7*'s trace pattern held for the whole node; lines 91 and 92 restate the library's own build, where *C1 1*'s second cause showed `Process` recording no dependency on `Int`. *Z8*, an install that rewrote another package's pages, went to a diagnosis, which found a defect shipped in 0.13.0: the job's walk that gives an installed package's build its modes reached every package, and the host's change of a mode sets a file's times to the current second, so every page was written again. A mode is now changed only where it differs, with a test, and the same host call under `Fs.setMode` is *Z13*, for the user.

`make test` met three tests that failed once each under the builders' load and passed alone: `ern_supervisor_tests:child_waits_through_a_siblings_fault_test`, `ern_node_tests:pid_test` and, under `make sanitize`, `ern_rt_tests:closed_callee_returned_test`.

`make test-full` over the builds failed two tests. The guide's trace of §6.4 named `Process.run:386`, a line the session's edit of `process.ern`'s page had moved to 391 (*Z18*), made. The grammar's near misses failed at one seed, which fails again under `ERN_SEED`: the parser takes `abstract` before an alias, and Appendix A's production does not derive it, so *C1 5*'s sentence contradicts the production beside it (*Z17*), for the user. With the guide mended, `make test` and `make test-guide` pass.

## The decide round

Decided on 2026-12-12 and 2026-12-13 (the log's entries of 2026-12-13). Seven agents on the coding model prepared the `3` lines: each ran its line's program at `b19cccdd`, searched the log and read the code. Their programs are in the session's probes directory, `release_0140/decide/<family>/`, and the session's verdicts and each agent's pointers in `release_0140/decide/verdicts.md`. A cold reader read the new sentences of Appendix A and of §3 to §9.

A verdict below is `made` where the session wrote it, `build` where an agent builds it from *To build*, `dropped` with its reason, `known` for a line of [`known_issues.md`](known_issues.md), or an item of the plan.

### With the user

- **README's Gleam call** (*N 6*, *M 7*, *L*): made. The README keeps the claim in one sentence and `guide/why.md` the call.
- **`forEach` on `Optional` and `Either`** (*N 16*): build. E.0 shape rule 2 names it. Standard ML has `Option.app` and OCaml `Option.iter`.
- **Appendix A derives `abstract` before an alias** (*Z17*, *C1 5*): made, the production widened.
- **A declaration word after an expression begins its line** (*C1 2*): the sentences made, in §2.1 and Appendix A; the parser is to build.
- **0.14.0 keeps "OTP 29"** (*Z1*): the compiler's option stays, and `literal_grown_in_place_test` is mended to pass on 29.1 and 29.2.
- **`Optional` becomes `Option`**: item 269 of the plan, from *N Names*.
- **`Test.andThen`** (*N 34*): entry 364 of [`language_feedback.md`](language_feedback.md).

### By the session

**The sentences.** *P 10*, *K 3* and *P 5*: dropped, the log holding the reason (*§0 Cut to Its Measure*, *A Type Alias, Taken in Principle*).

**§11.9 (security).**
- *S 1*, *S 2*: build. `ern unpack` and `ern install` unpack no member under an archive's `build`. §11.9 says so.
- *C6 2*: build. A manifest that holds `1e400` is still held to its `ernest`.
- *E2 4*: made. §11.9 names a package one of whose own modules failed, and the pages of each module that compiled.
- *C6 11*: dropped. `1e-400` is refused as any number that is not whole.
- *E2 1*: build. A page refused after the build passed is followed by a line that the package is installed.
- *E2 2* (a file at `share/man`) and *C5 6* (a setgid directory): known.
- *C5 Outside*: dropped. The line `read Leaf from` says a read the build made for its order (§11.1).
- *Z13*: made. E.17 states that `Fs.setMode` sets the file's times, and report 42 of [`otp_bugs.md`](otp_bugs.md) holds the host's defect.

**A type with no constructor.** *K, I2*: made, I2 names the address at such a type. *P 2*: dropped (*A Type With No Constructor's Three Points*; no program matches at such a type).

**The guide's passages.** Made: §4.5's socket marks point to §8.8; §4.1's exception for a `self` kept to itself stands in §5.5; §7.1 teaches `Test.reaches`. Already made by the first reader's rewrite: §5.5's bullets. Dropped: a heading for testing, a second way in §8.6, and the two recuts of `guide/why.md`.

**§11.5's helps.**
- *P 7*: made. §11.5 says the checker reports the first error of each definition, as the log took twice.
- *N 24*: dropped (*The Nine Helps Built*).
- *N 25*, *C2 4*, *C2 10*: build. *C2 9*: dropped, a help reads back and never ahead.

**`derives equality`.** *K 4*: made, §4.4 and the glossary state the way through `Foreign.term`. *U 4*, *C1 Changed*: dropped, the catalog owns an error's text. *P 1*: known. *E1 6*: dropped, the guide and E.24 say it.

**The alias.** *P 6*: build. *P 9* and *Z10*: build, one refusal with one help. *P Each rule (marks)*: both sentences stay, the second said plainer, after the cold reading. *P Kept*, *E3 7*: dropped.

**The library's interface.** *P (`run`)*, *P (`Regex.replace`)*, *E3 17*: dropped. *E1 7*: made, `runEach`'s parameter is `list`.

**The words read by position.** *P 8*: build, a help for a declaration word in a block. *P Each rule (§2.4)*: dropped. *C1 7*: build, the two-token rule in place of the speculative parse (principle 4).

**Names.** None renamed here; `Optional` is item 269. `List.length` gets a help that names `List.size`: build. E.2 states that departure.

**The known issues.** *KI 2* and *KI 3*: build, the code is mended and the two lines go. *KI 11*: each line names its kind, and E.28 says "has owned a table". *KI Kept (`Os.run`)*: item 270.

**`Test.reaches` and `Test.ends`.** *K 6*, *Z16*: made in E.24. *E1 13*: dropped, §12.9 states it. *K 2*: made, §6.9 says a wait in `Peer.find`, `Peer.spawn` or `Peer.utilization` is waited out.

**The module pages.** *E3 4*: G.13 states the order, and a test is to build. *E1 11*: made. *E1 15*: dropped, the pointer would be false at an IPv4-mapped address.

**E.0 rule 1.** *E3 1*, *E2 8*: dropped. A `String` is the runtime's, and the pages cost 83 KB and 24 µs.

**Other languages' habits.** *L 2* and *M 13*: build, but `pub` and `Nil`, which stay as decided on 2026-12-03.

**§5.2 and §4.9.** *P 4*, *P 3*: dropped, each stated as decided on 2026-12-09.

**A block's local functions** (*C2 1*): item 271.

**§8.4** (*C4a 2*): made, narrowed to a `Process` that crosses the boundary.

**`:reload`** (*C5 1*) and **`ern test dir`** (*C6 3*): build.

**Alone.** *P counts*: build, the form's version is 5; the session saw `==` over a parameter in no field hash otherwise under 0.13.0. *C4a silences*: dropped, the report states the kills. *L 11*: build, the entry process collects before `main`. *C4b 14*: dropped, a name the glossary does not hold is the writer's. *C1 17*: build, the Emacs mode.

**The felt lines.** Dropped by the entry that decided each, as `release_0140/sort/felt_read.md` lists them, and the fifteen it left open read again: a statement of a type with no constructor gets a help, build, and the guide's §6.3 says how such a function is annotated, made; every other is dropped, its reason in the log's entry.

### To build

Built on 2026-12-13 (the log's *The Review's Builds Before 0.14.0*), but *KI 2*, which §6.9 now states as a limit.

Each agent owns its files, works in a clone with the checkout's uncommitted diff applied, and is given the report's sentences. `verdicts.md` has each line's functions and tests.

- **The checker** (`ern_typecheck.erl`, `ern_build.erl`, `ern_canonical.erl`): `Down(_)`'s help; the field help's `export` and `abstract`; `True`, `False`, `todo`, `Process.send` and `length`; the statement's help; the abstract alias's `export`; an alias as a namespace; the form's version 5 with Appendix H's sentence.
- **The parser, the formatter and Emacs**: the line rule; the two-token rule; the helps for `<-`, a lowercase `m:f`, `let assert`, `use` and a declaration word in a block; the mode's `=`.
- **The shell's Erlang**: `:load counter.ern`'s help; a reload keeps a type's flags.
- **The command line and the builder**: `ern test dir`; the manifest's one marker.
- **The shell's Ernest**: no member under `build`; the installed line.
- **The runtime**: the read in a wrap; the evaluator's later fault; the collection before `main`, then the deployment guide's figure.
- **The library and the tests**: `Optional.forEach` and `Either.forEach` with E.10's and E.11's lines, their sites rewritten; G.13's test; `literal_grown_in_place_test`; the grammar's programs walked in the rules' order, so that a seed names one run.
- **After them, the session**: the catalog's entries by `make diagnostics`, `CHANGES.md`'s lines, known lines 23 and 24 removed, `make test-full`, the round's cold reading, then item 269.

## The round

On 2026-12-13 the review's last reader, K on the stronger model, read the diff from `eef1ef4e` to `d76ddcc4` of the report, the guides, the tour, `README.md` and the argument, 2,010 lines, with programs of its own run on a clone of `d76ddcc4`. Its list, *Reader K, the round* below, holds 7 defects, 12 matters of clarity and 13 sentences read twice. The session decided each line, a run, the code or the report settling it. The programs are in the session's probes directory, `release_0140/round/`.

- *R 1*: built. A foreign function that gives back the program's own process as `Address(a)`, `a` a variable of its result that no parameter's type names, passed the check as at `Address(Never)`, and the caller chose `a`: `foreign fn mine() : Address(a) = "erlang:self/0"` and `send(mine(), "x")` faulted `badarith` in a receive at `Int`. 0.13.0 does the same. The review's build of *C1 1* held the address passing in a test, though its brief said the return faults, and the session's reading back missed it. §8.4's **Type variables** states the address, and the argument's section 2 follows. The emitter describes such a variable as one that matches no value, and the boundary refuses the own process at an address of it, in a type's field too (the log's *The Round Before 0.14.0, Read Cold*).
- *R 2*: made. §11.5 says the checker reports a block's later errors too, as the paragraph after its list has it.
- *R 3*: made. The argument's I2 keeps an adapted address apart and names the address an adapted one wraps, its `send` step has three cases, and `receive`'s seventh way names the program's own address at a type with no constructor.
- *R 4*: made. The deployment guide's §6.2: an attached shell reads no manifest, so its source root is `--source-root`'s or the working directory (§11.9).
- *R 5*: made. The guide's §6.6 names the waits it teaches and points at §6.9's list.
- *R 6*: made. The guide's words read by position give `show` after a requirement's dot alone.
- *R 7*: made. §11.5: a use of an alias as a type draws no error where the alias's declaration has one; the namespace's refusal stands.
- *R 8*: made. §6.9: a wrap's message is not delivered and what its read took is lost; an adapted address's function sends its result on (§6.5).
- *R 9*: made. §6.9 names `Peer.spawnMonitored` beside `Peer.spawn`, and `Peer.computeAnywhere` beside `Peer.compute`, as `ern_peer` waits in each. "Wait" in two senses: dropped, each read in its sentence.
- *R 10*: made, with §8.4's sentence read twice.
- *R 11*: made. §2.1's four places are a list, after "Besides ending a `//` comment".
- *R 12*: dropped. §11.5 states the refusal of `abstract` on an alias, and Appendix A names it.
- *R 13*: built. The help of an alias as a namespace before a member's name is the member's own, ``write `compare(m, m)` ``, since ``write `Int.compare` `` was refused in turn.
- *R 14*: made. §11.9: before the refusal, and the package's line under `--verbose`.
- *R 15*: made. §11.5 names the help a statement's type with no constructor replaces.
- *R 16*: made. E.18's listener closes at a restart "as §6.9 says".
- *R 17*: made. The deployment guide's backlog reads "1 MB or more", as §8.7 has it.
- *R 18*: built. `:load ./counter.ern` gets the help `counter.ern` gets.
- *R 19*: dropped. §12's `runtime.md` states the kernel the README names.
- *R Read twice*: the twelve sentences of the report made, §8.4's with *R 10*, and the deployment guide's sentence made.

A cold reader on the stronger model then read the new sentences of §2.1, §4.4, §5.2, §6.9, §8.4 and the argument, quoted whole, and found a fault in five of six passages, each mended. §8.4's new sentence had pointed at **Type variables**, which leads a builder to let `Address(a)` return, so the rule stands in **Type variables** alone. §6.9 says that the wrap's message is not delivered, where "lost" read two ways. §5.2's split sentence read as naming two places only. §2.1's "Between tokens" left a comment's end as a fifth place. The argument's new sentence read as limiting, and I2 as counting an adapted address.

## The lists

### Z, the session's own

1. OTP 29.2 (2026-12-09) fixes report 27 (#12267, closed 2026-12-09: "the destructive update pass has been turned off in all versions since 27 and master"; 29.2's compiler note OTP-20589, CVE-2026-133560). Release.md step 6: report 27's first line names 29.2 (`fix`, docs). The emitter's `no_ssa_opt_destructive_update` (`ern_compile:compiled/2`) and the half of `literal_grown_in_place_test` that fails when the fix runs it go once Ernest requires 29.2: whether 0.14.0 requires OTP 29.2 is `decide`.
2. Report 9 (#12211) closed 2026-12-11 by PR #12335, merged into maint 2026-12-11, in no release yet. Its first line says so (`fix`, docs); `ern_tcp:file_error/2` goes once Ernest requires the release that holds it.
3. The two crashes "the link places no ... in a unit", C1 1 (a foreign result's type variable under `Address`, `Reply` or a function type: `Never` dropped from `is_builtin/1`) and E1 1 (`ern doc src/stdlib/process.ern`: `Int.compare` for runEach's `List.sortBy`), both run again by the session at eef1ef4e, exit 70. C1 1 is a regression of this release that a first user writing a foreign declaration meets. One agent takes both.
4. README.md's *Installing* names 0.13.0 (L, M, N): the release's own step 5.
5. F1's 83 and F2's 101 marks: each sentence rewritten as item 266 did (an agent rewrites each marked sentence in `docs/writing.md`'s voice and rereads its paragraph; a second reads each change against the report). Facts F routed (`guide/language.md:13` "three files") join the readers' lines. The 46-word table cell at `guide/deployment.md:400` that F1 marked is no gap of `sentence_ceiling_test`: `tools/words.ern` leaves tables unmeasured by its stated rule; F1's mark is rewritten with the rest.
6. `make sanitize` failed once on `ern_rt_tests:closed_callee_returned_test`, its output's `assertEqual` at line 6207, the value cut; the test passed alone 5 of 5, and the second `make sanitize` passed whole. Filed: known new, in the tests' family.
7. The cli builder's first `make test`, beside six other builds, timed out `ern_supervisor_tests:child_waits_through_a_siblings_fault_test`, which passed alone in 0.314 s. Filed: known new.
8. The shellern builder saw `ern install` of an archive of `leaf` say `wrote` for the pages of `greet`, an installed package `leaf` does not reach, and `greet`'s `.erc` files carry a new whole-second time after it; the toolchain's own time is ruled out. A diagnosis agent reads it (`builders/z8.md`).

   Its answer: after every build the job gives each installed package's build its modes (§11.9), current or not, and the host's `file:change_mode/2` also sets the file's access and modification times to the current second (`prim_file:write_file_info_1/3` fills an unset `atime` with `erlang:localtime()`, seen on nike); a page is current to the second (§11.4), so each `ern install` or `ern uninstall` a second or more after the last wrote every installed package's pages again, 5 runs of 12 back to back. Shipped in 0.13.0 with item 197. `2b`, built: a mode is changed only where it differs, with a test that failed 4 runs of 4 on the old code; a CHANGES line. The same host call is under `Fs.setMode`: Z13.
9. §11.4 (toolchain.md:331): "The page's last line is a comment at the head of its source" names a line by a place it does not stand in; the shellerl builder's test followed it. Meant: the line that ends a document, its toolchain's version, stands in a page as a comment at the head of its source. `1r`, made.
10. C2 2's refusal, built by the compiler builder with a text the report does not give: `Ints is an alias, which is no namespace`, at a fill's `..Ints`, in the shape of §11.5's `Mat3 is an alias, which has no constructor for `abstract` to hide`, with no help. An error's text is the user's: `3`, with §11.5 to gain the sentence and `docs/diagnostics.md` its entry.
11. F1's rewriter saw two facts: README.md:99 had every node need Linux 5.3, where only a node started with `--config-dir` does (runtime.md:219, the helper's lock alone asks `pidfd_open`); faq.md:99 had each node open one port, where a node without `listen` opens none. `1`, made.
12. F2's rewriter saw guide/language.md:847 have a send to another node wait "only while more than 1 MB is queued", where §8.2 (language.md:1284) and the guide's own :2961 have it wait once 1 MB waits. `1`, made. It also saw that the guide's :3364 gives E.18's 5-second bound and not its 3 minutes after the end: an omission a guide may make, dropped.
13. `Fs.setMode` (E.17, library.md:735, "the permission bits, as the host writes them") calls `file:change_mode/2`, which sets the file's access and modification times to the current whole second; a program's `Fs.stat` reads that `modified` after a `setMode`. A chmod of the operating system's leaves both times alone. The report says nothing of it, and OTP's documentation of `write_file_info/2` says its fields are used "if they are specified"; no issue on OTP's tracker names it. `3`: the report states the host's times, or `Fs.setMode` keeps them; and whether it is an entry of `otp_bugs.md`.
14. F1's meaning check mended four faults the rewrite made in `guide/deployment.md` (the top-level bindings' gloss wider than the report's glossary, "in a measurement" lost, a "such" pointing at the wrong sentence, an "only" that a call's deadline belies) and saw two the old pages had: the deployment guide's §6.2 gave the shell's source root as the working directory or `--source-root`'s, leaving out §11.2's default of the root package's `src`, and the tour's §8 had a send answer `"ok"`, where `Counter.apply` does. `1`, made.
15. F2's meaning check mended eight faults the rewrite made in `guide/language.md` (three conditions turned into statements, two claims widened, three dropped, E.22's "the group's verdict" among them) and saw three the old guide had: §1.3 gave `Os.arguments` as empty in every shell, where an attached shell's is the node's (§11.2); §6.4's child at whose fault the group gives up "runs nothing more", where E.22 adds "until the group's end kills it or the supervisor is restarted in place"; §2.9's `:doc List.sort` printed Appendix E's entry, where it prints the module's documentation. `1`, made.
16. The runtime builder found that C4a 1's fix as the line wrote it, the tracer keeping the deadline and taking traces up to a marker, still overran under a flood (1968 ms and 10927 ms for 100), the tracer held in the host's read of the busy process; it built the caller counting the time instead, the first answer, the read at the call, waited for without a limit. E.24 says `Test.reaches` answers `TimeOver` once its milliseconds pass with no check passing, and not whether the first check is made whatever its time. `3`: a sentence of E.24.
17. `make test-full` over the builds failed `ern_grammar_programs_tests:near_misses_test_` at seed 45877186, which fails again under `ERN_SEED`: the near miss `abstract type alias Ab_c = Int .` parses, where Appendix A's `AbstractDecl = "abstract" TypeDecl` derives no `abstract` before an `AliasDecl`. The parser has accepted it since aliases were built in 0.14.0, so the check is refused at §11.5's words; the test fails at a seed that makes the near miss. *C1 5*'s sentence, made as a `1r` line in `ca7a5ace`, says it parses, and so contradicts the production beside it, which wins: the line was not plain. `3`: the production widened, `AbstractDecl = "abstract" ( TypeDecl | AliasDecl ) .`, as the grammar is for a `TypeDecl` with no `=`, or the parser refuses it.
18. The same run failed the guide's example of §6.4: its trace names `Process.run:386`, and the session's edit of `process.ern`'s page in `63b8c678` moved the line to 391. `make test` holds no guide example, so it passed. `1`, made, both places in §6.3 and §6.4.

### Reader P, the principles: report on the report's diff v0.13.0..eef1ef4e


The diff adds one production, two words and four glossary terms to the language. Five findings stand against the principles where the report and the code agree, and two are small mismatches between the report and the code. Every program below was built and run with `CLONE/bin/ern`. They are in `/tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/rel014/scratch/P/` (`t1` to `t13`). No process of mine is left running.

#### Defects

**1. §3.10 and §4.4 against §4.6 and §11.4: which parameters a `derives equality` type needs equality of is read from its hidden fields (principles 3 and 1).**
- Quote, §3.10: "`==` gives the constraint to the variables that type holds (above) and to no other … `m` of `Peer.Service(m)`, which no field holds, takes none".
- §4.6, new in this diff, takes the opposite stance for generalization: "an abstract type that a module other than the binding's declares, whose fields this reading does not enter".
- Program (`t11`): `tag.ern` holds `export abstract type Tag(p) = Tag(Int) derives equality` and `export fn tag(n : Int, witness : p) : Tag(p)`. `client.ern` holds `let f = fn(x : Int) = x; Io.println(Io.show(Tag.tag(1, f) == Tag.tag(1, f)))`.
  - It builds and prints `true`.
  - Change only the hidden fields to `Tag(count : Int, seen : List(p))`, and the unchanged client is refused: ``client.ern:3:24: `==` is not defined on Tag.Tag((Int) -> Int), which contains a function``.
  - `ern doc tag.ern` and `:browse Tag` print `abstract type Tag(p) derives equality` for both.
- Prediction: a reader who knows §4.4 ("another module sees the type and not its constructors") and §4.6 predicts that a change of representation cannot change which client programs build, and that the declaration's line says what equality asks.
- Not shown: the same reading for §3.11's "is, or holds".
- Fix: §11.4 and the interface write the mark on each parameter the equality reaches, `abstract type Tag(p=) derives equality`, as §9.2 writes `Map(k=, v)`.

**2. §5.9: coverage asks for a clause that no value reaches (principles 1 and 3).**
- Quote: "For coverage and for redundancy a position of a type with no constructor (§3.5) is taken to hold a value: `match e { Right(n) -> n }` on an `Either(Never, Int)` is missing `Left(_)`."
- Program (`t7/n1.ern`): `fn get(e : Either(Never, Int)) : Int = match e { Right(n) -> n }` prints `match on Either(Never, Int) is not exhaustive; missing Left(_)`.
- With `| Left(_) -> 0` added it builds (`n3.ern`), and the clause is not called redundant.
- Prediction: §3.5 says such a type "has no value", and §5.9 calls a clause redundant "when it can match no value that reaches it". The reader predicts the one-clause match is complete and the `Left(_)` clause refused.
- The clause's body cannot be written honestly: `match q { }` is refused, `expected a pattern instead of }` (`n2.ern`), so it invents a value or faults.
- Fix: coverage asks for no clause at a position of a type with no constructor, and accepts one written.

**3. §4.9: `<` and `compare` reach one member, and build different programs (principles 1 and 2).**
- Quote: "it is known only to what is supplied after that member, and to every requirement where an operator resolves to the member."
- All programs in `t6` share `type Vec(a) = Vec(List(a))`, `fn Vec.compare` at `Vec(Int)` and `let v = Vec([])`:
  - `v5`: `Io.println(Io.show(v)); Io.println(Io.show(v < v))` builds.
  - `v4`: the same with `compare(v, v)` is refused at the first line: `the type Vec(a) is not known whole here`.
  - `v2`: `#(Io.show(v), v) < #("a", v)` is refused the same way.
  - `v1`: `compare(#(Io.show(v), v), #("a", v)) == Less` builds and prints `true`.
- So the operator wins in one pair and the call in the other.
- Prediction: §3.10 says `compare(a, b)` is "the member `<` resolves to", and §4.9 says "`x < y` and `compare(x, y)` through `a.compare`". The reader predicts each pair builds alike.
- The rule states the checker's order of work and buys a program nothing.
- Fix (not tried against the code): "`show` is supplied after every other requirement of its definition". Under it all four programs build, and so does the report's own refused `Io.show(List.sort(...))`.

**4. §5.2: the report's own example spells the refused call with an `if` around it (principles 1 and 3).**
- Quote: "an `if`'s branch or a clause's body, wherever the `if`, the `match` or the `receive` stands: `spawn(if c then tick(0) else tick(1))` builds."
- Program (`t7`): `n4.ern`, `spawn(tick(0))`, is refused: `` `tick(0)` never returns, so spawn is never called ``. `n3.ern`, `spawn(if c then tick(0) else tick(1))`, builds, runs `tick` in `main` and never prints the next line; `timeout 5` ended it with status 124.
- Prediction: the text alone shows `spawn` is never called in both, so both are refused.
- The exemption is needed for `f(if ok then x else fault("no"))`, where one branch returns.
- Fix: an `if`, a `match` or a `receive` whose every branch is such a call is such a call.

**5. §3.12: the alias is the form principle 2 names as staying out, and its reader never sees it (principles 2 and 1).**
- Quote, §0: "one that only shortens stays out." Quote, §3.12: "An alias is no type, and every rule reads its expansion."
- By §3.12's own sentence it promises nothing (case 3) and un-nests no steps (case 1). Only case 2 can admit it, and the ML reader of case 2 predicts `type Names = List(String)`, which §3.1 still refuses.
- §0 no longer lists what each case admitted, so the report says nowhere which case let it in.
- Program (`t8/geo.ern`): `export type alias Mat3 = Grid(Three, Three, Float)` and `export fn first(m : Mat3) : Optional(Float)`. `ern doc geo.ern` prints `Geo.first(m : Grid(Three, Three, Float)) : Optional(Float)`. Diagnostics and the shell print expansions too (§11.5).
- Prediction: a page that shows "a function's declaration as a caller names it" shows `m : Mat3`.
- What it buys: one place to write a compound type. That is the writer's gain only.
- What it cost: `AliasDecl`, the word `alias`, two glossary terms, §3.12, and about 55 lines elsewhere that now say "a type or an alias". They cover the interface, the reload rule, the formatter, eight diagnostics and five entries in §11.5's list of declaration errors.
- Fix: §11.4 writes an alias a declaration names as written, or §0 names the case that admits it.

**6. §11.5 against the code: the help for `abstract` on an alias leads into §4.4's refusal.**
- Quote: "its help ``a type that hides what it holds has a constructor, `export abstract type Mat3 = Mat3(...)` ``, and at the prompt without `export`".
- Program (`t12/d7.ern`): `abstract type alias M = Int` in a module gives ``help: a type that hides what it holds has a constructor, `abstract type M = M(...)` ``.
- Following it (`d15.ern`) is refused: `M is an abstract type the module keeps private, which hides its constructors from no module`.
- With `export` written (`d13.ern`) the help has `export`.
- Fix: the help writes `export` in a module whether or not the source did.

**7. §11.5, a sentence the diff only re-laid: equality errors come one to a definition.**
- Quote: "The checker reports every error that does not follow from another".
- Program (`t5/m6.ern`): three independent errors in one block, `mine(f, f)`, `List.contains([f], f)` and `f == f` with `f` a function. Only the last is reported.
- `m5.ern` does the same with the new abstract-type refusal: three such lines, one error.
- This is not new in this diff.
- Fix: report each, or say in §11.5 that a definition's equality errors are reported one at a time.

#### Clarity

**8. §2.4 and §11.5: a `type` declaration in a block gets a message that names nothing to write.**
- `t12/h1.ern`: `export fn main() = { type T = A; 1 }` gives ``the type name `T` cannot follow an expression`` with the help ``a call is written `f(x)`, and statements are separated by `;` ``.
- This is the cost of `type` being a name there.
- I did not run v0.13.0 for its text.
- Fix: where `type`, `export`, `abstract` or `foreign` opens a statement and a declaration's next token follows, the help says a declaration stands at a module's top level.

**9. §3.12: "An alias is no namespace" meets the user as a missing module.**
- `t4/a1.ern`: with `type alias Money = Int`, `Money.toString(3)` gives `no module Money under the source root or on the load path`. The module declares `Money` three lines above.
- Prediction from "every rule reads its expansion": `Int.toString`.
- Fix: the help `Money is an alias of Int, and names no namespace: Int.toString`.

**10. §0: four sentences now stand flat against sections that depart from them.**
- "A top-level binding is visible when its name appears at the use site": the fill, §5.6.
- "What a call supplies unwritten is written in the callee's signature": a derived `compare`'s requirement, and the inferred constraint.
- "no name of it is written there": `Unreachable`, `NotListed`.
- "Every function … is a value": members, and §3.11's five.
- "a rule holds as its section states it" covers the law. As the measure, §0 now reads against forms the language has.
- Fix: none needed if this is meant. Otherwise, one clause: "but where its section states a departure".

**11. §2.4: a word read by position is also a type variable.**
- `t2/tv.ern` builds `fn g(f : (receiving) -> receiving receiving receiving) : Unit receiving receiving` and `fn h(x : needs) : needs needs needs.compare`.
- This is correct by "identifiers everywhere else". The report gives no example.
- Fix: none, or one example in §2.4.

#### Where the language made the work harder

- A value of a type with no constructor cannot be taken apart: there is no empty `match` (finding 2).
- `ern build main.ern` does not build the module `main.ern` uses: `no module Stack, which Main uses … compile Stack first`. Each test of two modules took two builds in order.
- One equality error a build (finding 7) meant a build for each line tried.
- `List.fold` got a help naming `foldLeft`. `List.first` got none.

#### The counts

Each method gives the earlier figure on the v0.13.0 text.

| Count | Before | Now | How counted |
|---|---|---|---|
| Reserved words | 18 | **13** | §2.4. Each of the 13 is refused as a parameter name, and each of the others builds (`t13`) |
| Words read by position | 2 | **8** | `needs`, `derives`, plus `type`, `abstract`, `foreign`, `export`, `receiving` moved over, plus `alias` new |
| Reserved plus positional | 20 | **21** | The sum of the two rows above. The fall of 5 is a reclassification, and the vocabulary grew by `alias` |
| Names with a meaning at a place | 3 | **4** | `equality` new. The 11 specifiers are unchanged and now listed in §2.4 |
| Productions of Appendix A | 54 | **55** | Lines `Name =`. `AliasDecl` new. `TypeDecl` gained an optional body and a second `derives` name |
| Glossary terms | 198 | **202** | Lines `- **`. New: expansion, type alias, type with no constructor, without equality |
| Lexical rules of §2 | 24 | 24 | Lines `name =` in §2's blocks |
| Prelude functions and members | 16 and 23 | 16 and 23 | §9.4 to §9.6, untouched |
| Prelude types | 10 built-in, 8 declared | **9 and 9** | `Never` moved from §9.1 to §9.3 |
| Taken top-level namespaces | 30 | 30 | 27 modules of E, plus `Prelude`, `Address`, `Ernest` |
| Standard library declarations | 384 | **386** | Signature lines in E's blocks. `Process.runEach` added; `Test.until` out, `Test.reaches` and `Test.ends` in |
| Standard library types | 31 | 31 | Type lines in E's blocks |
| Libraries' declarations | 53 | **56** | `Uri.parseQuery`, `Uri.queryToString`, `Regex.replaceWith` |
| Jobs, options, shell commands, frames | 12, 17, 14, 17 | the same | §11's list, §11.7's bullets, the `:` bullets, §12.6 |
| Form's version | 4 | 4 | Appendix H |

Three notes on the table:
- Appendix H's form gained the empty constructor list and the sentence on a lambda's own type. I could not tell from the report whether the lambda sentence changes a hash.
- Private primitives the sections name: `Test` went from 4 to 7, and `Uri` gained 1.
- §0 says "a count measures a cost and is no reason for a rule", so the fall from 18 to 13 is by §0 no reason for §2.4.

#### Each rule: what it buys, what is lost without it

**Language**
- **§2.4, thirteen and eight.** Buys the names. `type` pays, as in `Token(type : Kind)`. `export`, `abstract`, `foreign` and `receiving` buy **little** and ride on the uniform rule. Costs §11.2.2's two-token reading and finding 8.
- **§3.1, a zero from foreign code.** A narrower promise where no check reads the value. Honest, and nothing is lost.
- **§3.5, a type with no constructor.** Buys a tag with no value, and `Never` as a declaration. Without it tags are `type Three = Three`. Six rules exist **only for it**: §3.5's "when it has a constructor", §4.4's refusal, §5.9's sentence, §8.4's sentence, §11.2.9's input that opens with `=`, and three diagnostics.
- **§3.10 and §4.4, `derives equality`.** Buys much: a client's `==` no longer reads a representation the module may change. Finding 1 is where that still leaks.
- **§3.10, "to the variables that type holds and to no other".** Exists **only for** a `derives equality` type with a parameter no field holds. Its one example is a library's type.
- **§3.10, `derives compare` gives equality outside.** Unwritten at the declaration, and sound since a derived `compare` says `Equal` only where `==` holds.
- **§3.12's sub-rules.**
  - A parameter occurs in the body: buys that `Tagged(Int)` and `Tagged(String)` are not silently one type.
  - The two sentences on marks exist **only for** alias with foreign marks: **little**.
- **§4.4, no abstract type without a constructor.** Principle 3, and only for §3.5.
- **§4.6, no generalization through another module's abstract type.** Buys representation independence. Loses `let d = Dim.dim(3)` without an annotation (`t9`; the help is right).
- **§4.7, the foreign promise on equality.** Stands for §3.10's constraint.
- **§4.9, the order of supply.** **Little**, and only for a member declared at its own arguments together with `show`'s whole type (finding 3).
- **§5.2, the branch exemption.** Needed. Finding 4 is its hole.
- **§5.9.** For the checker (finding 2).
- **§6.2 and §6.5, a kill of the process kept for an adapted address.** States the host's outcome for a process a program reaches only through `Process.current()` in `f`. A fourth silence, honestly listed.
- **§6.9, a restart ends what the old run opened.** Buys much. A `restarting` loop that listens in its body restarts on the same port: `t10/rs.ern` shows the second `Tcp.listen` answer `Right`. Spawned processes live on, as the text says.
- **§6.9, `Restarted` and the answer; the member's site text.** Limits stated. The site `Main.Stack.compare:4` names two possible declarations, and the report says so.
- **§8.3, every runtime a node.** No program changes. It puts "started with `--config-dir`" into fourteen sentences of `language.md`.
- **§8.4, §8.6, §8.7 additions.** Each narrows a promise or closes a hole. None is a second way.
- **Appendix A, the token after a `.` on its line.** States in the grammar what the shell's Enter already assumed (`t12/h3.ern` is refused).

**Library and toolchain**
- **`Process.runEach`.** Buys concurrent runs with no mailbox type. Without it the program writes a collector. `Process.run(f)` is now `runEach` at one element, which E.0 rule 2 excuses and names no pair for. It works as stated (`t9/re.ern`).
- **`Test.reaches` and `Test.ends`.** Buy tests that wait on what they mean. Four primitives and some sixteen sentences, for tests alone.
- **`Regex.replace` beside `replaceWith`.** `replace` is `replaceWith` at a constant function: **little**. It is a library's, where rule 4 does not hold.
- **§11.1, the `.erc` carries private names.** Only for §11.5's refusal text.
- **§11.2, a case's processes are killed at its end.** Buys isolation, and removes the "which had ended" form.
- **§11.2.2, the first-token rule.** Only for §2.4. It works (`t3`): `type`, `type + 1`, `export(2)` and `type alias A = Int` are each read right with `type`, `export` and `alias` bound in the session.
- **§11.2.8, the alias's reload sentence.** Only for §3.12.
- **§11.9, `ern install` writes manual pages.** A second act of one job, said only under `--verbose`, as the job's quiet rule has it.

#### Kept past its reason

- **§3.1, "Elsewhere … `rename the constructor`".** The refusal of one constructor named as a type guarded the reader who meant an alias, when there were none.
  - `type Failure = Down(String)` cannot be read as one, since `Down` takes no parameter. It is refused all the same (`t12/g1.ern`).
  - `type Failure = Down(String) | Other(Int)` builds (`g2.ern`).
  - The same holds for a constructor named as an alias (`g3`, `g4`).
  - The half that writes `type alias …` in its help still does the job. The "Elsewhere" half refuses a program that would run, for no misreading.

#### Checked and found as the report says

The help texts and refusals of §3.1, §3.5, §3.12, §4.4, §4.6 and §11.5 that I ran: `t12` d1 to d12 and i1 to i7, `t5` f1 to f9. Also `derives compare` giving equality outside, and a hand-written `compare` giving none (`t5/main.ern`, `m7.ern`).

#### What I read and what I did not

- **Read:** the two briefs; `terms.txt` and `citations.txt`; `report_sections.txt`; all 2294 lines of `report.diff`, of which I read the changed lines of §11.9's last hundred cut at 1500 characters; §0, §9 and Appendix A whole; §2.4, §3.10, §3.12, §4.4, §4.8 and §4.9 nearly whole; E.0's admission rules; Appendix H's paragraphs on references.
- **Not read:** every other changed section whole, and the sections each cites. I read those through the diff's context lines. Nothing of the log, the plan, the code, the guide or another reader's files.
- **Not run:** v0.13.0's `ern`; a node, a peer or an attached shell; `Test.reaches` and `Test.ends`; the TLS, `Fs` and package rules.

### Reader K, the cold reading: report and argument at eef1ef4e


I found no program that breaks a claim of `docs/soundness.md`, and no step of the argument that fails, apart from one count that is now short (finding 2). The report has five places where two of its sentences disagree or one is false as written, and seven matters of clarity. All programs were built and run with `CLONE/bin/ern` (0.14.0-dev); they are in `/tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/rel014/scratch/K` (below, `K`).

#### Defects

**1. `report/library.md:1092`, Appendix E.24, `Test.reaches`: a sentence that is false as written.**
- Quote: "The wait's own reads never show a process `Running`."
- What is wrong: a process that computes is shown `Running` at every ask. E.21's "A process that waits is `Running` while the host works in it" suggests the sentence means the read itself does not make a waiting process look `Running`, but it does not say so.
- Program: `K/t12/busy.ern` spawns `spin(4000000000)` and calls `Test.reaches([busy], fn(ss) = { Io.println("asked: " <> activity(ss)); false }, 300)`.
- Printed: `asked: [Process.Running]` 1640 times in the 300 ms, then `Test.Failed("got [Process.Status(site = \"Busy.main:6\", queued = 0, activity = Process.Running, memory = 2888)]")`.
- Fix: write "never show a process that waits as `Running`".

**2. `report/language.md:1037`, §6.9, against `report/runtime.md:326` (§12.9) and E.24; `docs/soundness.md:206`: the waits that meet an asked restart.**
- Quote, §6.9: "It runs on until it next waits, in a `receive`, in `Clock.sleep`, for a call's answer or for a load's (Appendix E.28), and there runs `f()` again".
- Quote, soundness: "A restart a supervisor asks for (§6.9) is met at any of the four waits."
- What is wrong: §12.9 and E.24, both new in this release, say the waits of `Test.reaches` and `Test.ends` meet an asked restart too. §6.9's list and the argument's "four" do not include them, and §12.9 sets them apart from a call's wait.
- Program: `K/t11/sup.ern`, a `OneForAll` group. Child `a` waits in `Test.ends(parked, 3000)`; child `b` faults at 300 ms.
- Printed: `0 ms: a runs`, `301 ms: b faults`, `301 ms: a runs`. `a` restarted inside `Test.ends`, and "a is past its wait" never printed.
- Fix: §6.9 names the two waits (or says "each wait E.21 shows as `Calling`"), and the argument drops the count.
- Not shown: whether a wait on a peer's answer (compute, find, spawn, utilization) meets an asked restart. The report is silent on it.

**3. `report/language.md:66`, §0 principle 5, against §3.11, §4.5, §9.3 and `report/library.md:129`: the diff removed the exceptions and left flat statements.**
- Quote: "Every function the prelude or a library names is a value, taken, passed and stored as any function is."
- Quote, same paragraph: "no argument, no word, and no name of it is written there".
- What is wrong: Appendix E's opening says the five primitives "are no values", §4.5 says a member stands in no expression, and §9.3 has every `match` on a `Reason` cover `Unreachable` and `Restarted`. The new opening of §0 ("a rule holds as its section states it") gives the precedence, but the sentences still read as facts, and §0 is what decides where Appendix A is ambiguous.
- Programs, `K/t14`:
  - `let start = Peer.spawn` gives `Peer.spawn is called where it is named, so that the compiler sees the function it starts`.
  - `let order = Int.compare` gives `` `Int.compare` names a member, which an expression reaches through `compare` ``.
  - a one-node `match` on `Reason` without the two gives `match on Reason is not exhaustive; missing Unreachable and Restarted`.
- Fix: put the three exceptions back as one clause, or write the two sentences as what a design is measured by.

**4. `report/language.md:1618` (glossary), §3.10, §4.4: `Foreign.term` compares what the new rule says another module cannot.**
- Quote, glossary: "which another module compares only where it derives `equality` or `compare`".
- Quote, §3.10: "On a value of a type *without equality* they are a type error".
- What is wrong: `Foreign.term` takes any value at a known type and answers a foreign type, which has exact equality. §4.4 states this exception for `Io.show` and is silent for `==`. No rule is broken, since `Foreign.Term` has equality, but the gloss is false and the new promise has a one-word way round, for a function too.
- Program: `K/t6`. `ticket.ern` has `export abstract type Ticket = Ticket(Int)` with no `derives`.
  - `a == a` in `direct.ern` is refused: `` `==` is not defined on Ticket.Ticket, an abstract type that derives no equality ``.
  - `main.ern` builds and prints `true` for `Foreign.term(a) == Foreign.term(b)`, `false` for `a` against `c`, `{'Ticket',2}` for `Io.show(Foreign.term(c))`, and `true` for `Foreign.term(f) == Foreign.term(f)` with `f` a lambda.
- Fix: §4.4 says beside its `Io.show` sentence that a value `Foreign.term` took is compared as its term, and the gloss gains "but through `Foreign.term`".

**5. `report/language.md:88`, §2.1, against Appendix A (`language.md:1523`, new): a line break has a second meaning.**
- Quote, §2.1: "it separates tokens. A blank line has one meaning more".
- Quote, Appendix A: "The token after a `.` stands on the `.`'s line, and one on a later line is refused".
- What is wrong: §2.1 counts one extra meaning of white space; Appendix A now adds another, and §2.2's `///` rule is a third.
- Program: `K/t15`.
  - `w1.ern`, `p.` then `x` on the next line, gives `expected a field's name instead of the name `x``.
  - `w3.ern`, `List.` then `size(xs)`, gives `expected a name after `.` instead of the name `size``.
  - `w2.ern`, the break before the `.`, builds.
- Fix: §2.1 names the line break after a `.` (Appendix A) and before a `///` (§2.2) beside the blank line.

#### Matters of clarity

**6. `report/library.md:1100`, E.24: what `reaches` and `ends` answer at 0 ms.**
- Quote: "Where `ms` is 0 or less, `reaches` and `ends` answer at the call, as they would once `ms` had passed, and so does `reaches` given no processes."
- What is wrong: read literally, "once `ms` had passed" is the `Failed` of the paragraphs above, and E.0 rule 8's default is the timeout "before any other answer". A builder must guess that a condition already true answers `Passed`.
- Program: `K/t3/reach.ern`. It printed, in order:
  - `Test.reaches([], fn(ss) = true, 1000)`: `Test.Passed`
  - the same with `false`: `Test.Failed("got []")`
  - `reaches([p], true, 0)`: `Passed`
  - `reaches([p], false, 0)`: `Failed("got [...Receiving...]")`
  - `reaches([p], true, -5)`: `Passed`
  - `ends(p, 1000)` once `p` had been told to end: `Passed`
  - `ends(p, 0)` on that ended process: `Passed`
  - `ends(w2, 0)` on a live one: `Failed("the process did not end")`
- Fix: "they ask once, at the call, and answer `Passed` where that passes and otherwise as they would once `ms` had passed".

**7. `report/language.md:727`, §5.2, against §5.4 and §5.8: the case §5.2 gained this release.**
- Quote: "It is none as … a `let`'s initializer, a statement, an `if`'s branch or a clause's body".
- What is wrong: that holds for a result that is a type variable. For a result of a type with no constructor, §5.4 and §5.8 still refuse the statement and the branch, and §5.2 does not say so.
- Programs:
  - `K/t9/e2.ern`, `fn stop() : Quiet = fault("x")` then `{ stop(); 1 }`, gives `this statement's value is discarded: expected Unit, found Quiet`, with the help `` `let _ = ...` discards it on purpose ``.
  - `K/t4/b9.ern`, `if c then loop() else 5` with `loop : () -> Never`, gives `expected Int, found Never`.
- Fix: one clause in §5.2, "where its type fits there (§5.4, §5.8)".

**8. `report/library.md:706`, `:776`, E.23, against §6.9 (`language.md:1029`); and a citation.**
- Quote, E.17 and E.18: "until a restart of its owner kills it (§6.9)".
- Quote, §6.9: "a resource that another process gave the process lives on", and one opened "before the old run began" lives on.
- What is wrong: the lifetime lists read as if every restart of the owner kills the resource. E.23 hedges with "as §6.9 says"; E.17 and E.18 do not.
- The citation: §6.9 (`:1029`) and §6.2 (`:896`) cite E.17 for a `give`, and E.17 says "no function makes another its owner".
- Not shown by a program.
- Fix: "until a restart of its owner ends it as §6.9 says" in the three lists, and drop E.17 from the two citations of `give`.

**9. `report/toolchain.md`, §11.1, the list of what a `.erc` carries: silent on `derives equality`.**
- Quote, Appendix H: "Whether a declaration is exported, whether a type is abstract, and whether it derives `equality`, is not in its form".
- What is wrong: a dependent needs the flag for §3.10, and §11.1's list names neither it nor an exported type's declaration at all (only "the inferred types of the module's exported declarations").
- Not shown by a program.
- Fix: a bullet, "each exported type's declaration, whether it is abstract and what it derives".

**10. `report/runtime.md:510`, Appendix H, **Supplies** (changed paragraph): one of the six terms is never assigned.**
- Quote: "The type `Foreign.term` gives its value at is that type alone".
- What is wrong: the listing has `{shown, Type, Abstract}` and `{shown, Type}`; that the second is `Foreign.term`'s supply is left to guess.
- Fix: name the term in that sentence.

**11. `report/library.md:1086`, E.24: a name used and never defined.**
- Quote: "beneath `ends` is a request to the runtime's reaper".
- What is wrong: "reaper" stands nowhere else in the five files. §12.9 describes what is probably the same process without the name ("a process of the runtime's own, there from the run's start").
- Fix: use §12.9's words, or name the process there.

**12. `report/language.md:361` and `:386`, §3.10 and §3.11: `Clock.Alarm` named twice where the general rules now give it.**
- What is wrong: E.15 lists `abstract type Alarm derives equality` and calls it "an abstract type whose representation is a foreign type". So "`==` on a value of an abstract type compares its representation", and "is, or holds, … a foreign type" in §3.11, already give its exact equality and its being bound.
- Fix: drop the name from §3.10. §3.11 needs it only for the word "resource".

#### Where the language made the work harder

- A constructor of a library's type is written qualified. `Supervisor.group(OneForAll, …)` was refused with the help `write `Supervisor.OneForAll``, while the prelude's `Unlimited` and `RestartLimit` beside it are plain.
- A call whose result is a type with no constructor cannot stand as a statement without `let _ =`, and that help speaks of discarding a value that cannot exist (finding 7).
- A function annotated `: Never` can neither be spawned nor be `main`, though the same function without the annotation can:
  - `K/t9/e3.ern`: `expected () -> Unit receiving n, found () -> Never receiving Int`.
  - `K/t9/e4.ern`: `E4.main is not an entry point: its type is () -> Never`.
  - The report states both rules (§6.2, §8.1), but I wrote the annotation first each time.
- By reading, not by writing: an aliased function type takes `receiving` only as a result (`: Handler receiving M`). No parameter or field can give `Handler` a mailbox.

#### The argument against the rules

I read every paragraph of `docs/soundness.md` beside the sections it cites, and its diff.

- **Step that no longer matches its rule:** only the "four waits" of section 5 (finding 2).
- **Follows, with a wording note:** I2 says each address of `a` has type `Address(M)` for `a`'s mailbox type. §8.4 lets foreign code give a never-crossed process as `Address(m)` for any type with no constructor, which this release widened from `Never` to every such type, user-declared and with parameters. Section 2 argues it in terms of messages ("through which no message passes"), not I2's wording; `Code.running`'s `Address(Never)` already had that shape. No program exploits it; I tried `adapted`, `Address.call`, `Peer.offer` and `send` on paper, and each needs a value of the empty type.
- **Changed rules I tried to break, each refused as the report says:**
  - Equality reaching a function through an abstract type that derives `compare`: `K/t1` gives `` `==` is not defined on Fbox.U, an abstract type whose fields have no equality ``.
  - The value restriction through an alias: `K/t10/u6.ern` is refused.
  - Generalization over another module's abstract type: `K/t7/d1.ern` is refused; the module's own `export let unit = dim(1)` is generalized and read at two types in `d2.ern`, which section 6.1 names as the module's own doing.
  - A `receive` at an empty mailbox type, by name, alias or with parameters: `K/t5/c5.ern`.
  - Coverage and redundancy over `Either(Never, Int)`: `K/t2/a7.ern`, `K/t7/d3.ern`.
  - Rigid variables and marks through aliases: `K/t10/u4.ern`, `K/t7/d4.ern`.
- **Cases the changed rules add, all covered:** aliases (section 3), `derives equality` (6.10), the restart that ends resources (section 5), the killed kept process and the ended check (sections 7 and 2), the seventh promise, the two promises that carry no claim.

#### Examples

Every example the diff added to `language.md` that I built behaved as written:
- §3.1's two helps, §3.5's `type Quiet` and `type Void(a)`, and §3.12's five.
- §4.4's `Ticket` text and §4.6's two helps, to the letter.
- §4.9's four supply-order cases (`K/t5/c1` to `c4`).
- §5.2's `spawn(if c then tick(0) else tick(1))` and §5.9's `missing Left(_)`.

The other unchecked blocks in the report's files:
- The fragments at `language.md:777` and `:953` build once completed (`K/t9/e1.ern`).
- The fragment at `:476` is two declarations with `...` bodies, and the two JSON blocks hold placeholders.
- The `none` blocks are token and term listings.

The eight words read by position work as identifiers in every place I tried, as field names, parameters, locals, function names and holes (`K/t4/b1.ern`). The new signatures agree with their prose (`Process.runEach`, `Test.reaches`, `Test.ends`, `Uri.parseQuery`, `Uri.queryToString`, `Regex.replace`, `Regex.replaceWith`), and `K/t8` and `K/t13` ran them. A script found no reference to a section number that does not exist, and the bold part names that cross between `toolchain.md` and `shell.md` all carry "§11.2's".

#### Kept for a reason a later rule removed

- The two mentions of `Clock.Alarm` (finding 12).
- §3.9's two annotation lists, "Inference asks for an annotation at" and "Inference asks for one too at", with no stated difference between them. They read as a split kept from an earlier layout.
- I found no other with confidence. The *Unused* sections are kept by a stated rule.

#### What I read, and what I did not

**Read whole:**
- `report/language.md`, `docs/soundness.md` and `report/README.md`.
- In `report/runtime.md`: §10, §12's opening, §12.5, §12.8, §12.9, Appendices C and H.
- In `report/library.md`: Appendix E's opening, E.0 rule 8, E.12, E.15, E.21, E.22, E.24, G.7, the openings of E.25 and E.26, and the ownership paragraphs of E.17, E.18 and E.23.
- In `report/toolchain.md`: §11's opening, the head of §11.1 and the end of §11.5.
- In `report/shell.md`: §11.2.2.

**Read as changed sentences only:**
- `language.md` and `library.md`, as word diffs I made against `v0.13.0`.
- `runtime.md`, `shell.md` and `toolchain.md`, as the added lines of `diffs/report.diff`.
- `diffs/soundness.diff`, and the two listings.

**Not read:**
- The removed lines of `toolchain.md` in the diff.
- The rest of `toolchain.md` (§11.2's body, §11.3, §11.4, most of §11.5, §11.6 to §11.9), the rest of `shell.md`, and `runtime.md` §12.1 to §12.4, §12.6 and §12.7 beyond their changed lines.
- The rest of `library.md`.
- Nothing outside the brief: no log, plan, proposal, code, guide or other reader's material.

I started no node and no shell. Every run ended by itself or under `timeout`, and no process of mine is left. A `beam.smp` running under `scratch/C4a` is another reader's, and I left it alone.

### Reader N, the newcomer: report on `eef1ef4e`


`CLONE` = `/tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/clone`
`SCRATCH` = `/tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/rel014/scratch/N`

Summary: three defects, all stale facts in documents. Every program and transcript I ran from the README and the guide behaved as printed, and my own program built, passed its tests and ran right on its first run once it compiled. Everything else is clarity, or the language.

#### Defects

1. **`CLONE/guide/language.md:13`**: "The report, in three files under [`report/`]". The report is five files, and the same guide lists all five at line 3699 (§13). `ls CLONE/report` prints `language.md library.md README.md runtime.md shell.md toolchain.md`. Fix: "in five files".

2. **`CLONE/guide/why.md:431`**: "the report under `report/`: the language, the toolchain and the library, a file each". Same stale count: the runtime and the shell have files of their own now. Fix: name the five, or drop "a file each".

3. **`CLONE/README.md:104-111` against `:40`**: "To install the newest release, 0.13.0" (six mentions in the install block), while the same page's transcript opens "Ernest 0.14.0, session 1". The guide also teaches `Test.ends` (language.md:2137), whose `:doc` says "Since 0.14.0". A reader who installs as the README says gets a banner and a library behind the documents beside it. Shown by `/usr/bin/grep -n '0\.13\.0\|0\.14\.0' CLONE/README.md`. Fix: the release commit moves lines 104-111 to 0.14.0.

#### Clarity

#### The README

4. **`README.md:13-16`**: "It exists for two things Erlang does not quite give", then "A module is not limited to two versions: ... where Erlang kills the processes still running the oldest version." The opening claim and its second bullet start from what Erlang lacks. I do not know Erlang's two-version rule, so the bullet told me a limit before it told me what Ernest does. Fix: lead each bullet with Ernest's behavior and put Erlang last.

5. **`README.md:51`**: "answers the address in a `Right`, and `let far <-` binds the address". `Right`, `<-`, and line 48's `Some(5) : Optional(Int)` are relied on before anything says what they are. Fix: half a sentence, "a `Right` is the success case of an `Either`, and `<-` unwraps it".

6. **`README.md:51`, `:55`**: "no shared secret, no port mapper, no mesh" and "A Gleam `Subject` lets this through. `process.receive(subject, 1000)` compiles wherever..." Both speak only to a reader who knows Erlang distribution or Gleam's process library. From another language, the Gleam paragraph told me nothing I could use. Fix: say what Ernest refuses first (the sentence before it does), and move the Gleam detail to the link.

7. **`README.md:80-87`**: "Where to begin" lists six places with no order between the tour and the guide. The first runnable example on the page needs two nodes with keys. `hello.ern` appears only inside the install block (lines 114-116). I did not know which to open first. Fix: one sentence, "new to Ernest: the tour first, then the guide".
   - For the record, the page's own example works. In `SCRATCH/readme` I made `a` and `foo` with the four `ern config` forms, ran `ern run --config-dir foo`, and piped the four inputs to `ern shell --config-dir a`. It printed `Counter, compiled from counter.ern`, `the peer foo connected`, `far : Address(Counter.CounterMsg)`, `Some(5) : Optional(Int)`. `ern stop --config-dir foo` ended the node (pid 3961082, checked gone).

#### The guide

8. **`language.md:1152` before `:1426`**: "after which the host holds 8192 bytes or more" (§4.5). "Host" is defined 270 lines later in §5.4: "The *host* is the Erlang runtime Ernest runs on and the operating system under it." Fix: move the definition to its first use, or to §0.

9. **`language.md:765` before `:865`**: "An effect variable left standing as a type argument settles as `Never`" (§3.4). `Never` is first explained in §4.1. Fix: add "(§4.1)" or a clause, "the type with no values".

10. **`language.md:847-853`** (§4.1, *What receives*): `monitor`, `kill` and `Process.fromAddress` are used in the first section on processes, before §5.2 and §5.3 teach them. The exception with three conditions arrives before I had written one process. I was lost here. Fix: move the exception to §5, or mark it "skip on a first reading".

11. **`language.md:707`** (§3.3): "`let empty = fresh()` is polymorphic where `fresh` is a function of this module that answers `Stack([])`, a `Stack(a)` of a type `Stack` the module declares." I read it three times. The bullet also leans on "foreign value, address, reply or abstract type", none taught yet. Fix: a two-line code example in place of the sentence.

12. **`language.md:1535-1539`** (§5.5): "In the function, `self()`, `Process.current()` and `monitor` belong to one process, which also owns what the function opens", then three bullets of cases. I could not tell which case my adapted address fell under. Fix: lead with the common case (sender and target on one node) and move the other two to the report.

13. **`language.md:2951`** (§8.2): "Three rules keep that harmless." Five sentences follow with no marks, so I could not tell which three are the rules. Fix: a three-item list.

14. **`language.md:1541`, `:2087`, `:580`, `:93`**: "(report Appendix E.0, shape rule 8)", "shape rule 6", "Admission rule 2 of report Appendix E.0 gives a published specification to a library", "principle 3 of report §0". These are numbers into lists the reader is told he need not have read ("Nothing needs reading first", line 11). "Shape rule" is never said. The admission-rule sentence carries no meaning without the report. Fix: say the rule in words and keep the number as the pointer.

15. **`language.md:578-580`** (§2.9): three tiers in two paragraphs: the standard library, "libraries of its own" in the toolchain (`Regex`, `Json`, ...), and packages. "As regular expressions belong to `Regex`" comes before the sentence that says `Regex` ships with the toolchain. I did not know whether `Regex` was there to use. Fix: say first that the toolchain ships these libraries and a program names them with no flag.

16. **`language.md:584`** (§2.9): "`size`, `isEmpty`, `contains`, `put`, `map`, `filter`, `fold`, `forEach`, `find`, `fromList` and `toList` stand wherever they apply." From this I wrote `Optional.forEach(Cluster.process(cluster, 4), kill)` and got `main.ern:18:5: unknown name Optional.forEach`. `:browse Optional` shows `andThen`, `isNone`, `isSome`, `map`, `withDefault`. Fix: add `Optional.forEach` (see 31), or say here which kinds lack which verbs.

17. **`language.md:275`** (§2.2): "Thirteen words are reserved and name nothing ... Everywhere else they are names, so a record may have a field `type`". I took the second sentence to mean field names are free, wrote a field `after : Int`, and was refused (mistake 5 below). Fix: "a reserved word is no variable and no field".

18. **`language.md:954-1152`** (§4.5, titled "`Address.call`", 1588 words in `lengths.txt`): about 40% is *Pacing* and *Fan-out*. That part includes the socket buffer figures ("8192 bytes or more ... 4096 or fewer"), which §8.8 gives again at line 3261. I came for `call` and was reading kernel buffers. Fix: give Pacing its own subsection and state the figures once, in §8.8.

19. **`language.md:1877`** (§6.5): "as a `gen_server` listens in its `init`". Erlang/OTP knowledge is assumed outside §10. Fix: drop the comparison, or move it to §10.

20. **`language.md:3392`, `:3436`** (§9.1, §9.3): "an interface it depends on", "a standard library interface". "Interface" is never said in the guide. Fix: "the exported types of a module it uses", or a gloss.

21. **`language.md:77`, `:91`** (§0): `String.toUtf8("buy milk")` is never explained there (that `Fs.write` takes `Bytes`). "`Path` is a type of the prelude (§2.9)" uses "prelude" 490 lines before line 582 defines it. Fix: a clause for each.

22. **`language.md:3640`** (§10): "There is no `hibernate`." This states only what another system has and nothing of what Ernest does. Fix: add the consequence, or drop the line.

23. **`language.md` nowhere**: the guide never names `Int.max` or `Test.reaches`. I wrote a max of two `Int`s by hand before `:browse Int` showed `Int.max`. I found `Test.reaches(processes, check, ms)` only by `:browse Test`, though §7.1 teaches every other function of `Test`. `/usr/bin/grep -c 'Test.reaches' language.md` and `-c 'Int.max'` both print 0. Fix: one sentence in §7.1 for `Test.reaches`.

24. **`ern build`, unknown name**: `main.ern:18:5: unknown name Optional.forEach` has no help line. The same mistake at the prompt gets `= help: :browse List lists List's names`. At a build I had nowhere to look until I remembered the shell. Fix: give the build's error the same pointer, or the module's nearest names.

25. **`ern build`, "has named fields" in a pattern**: `member.ern:97:17: Alive has named fields ... = help: write `Alive(from = ...)``. In a pattern where I wanted any `Alive`, the form is `Alive()` (§2.6). The help gives the construction form. Fix: in a pattern, the help says "`Alive()` matches any".

26. **`ern build`, one error per build for that mistake**: the same `Meet(_)` at `member.ern:144` was reported only on the next build, after `Alive(_)` was fixed. A later build reported nine independent errors across three modules at once. Shown by the two consecutive builds of `SCRATCH/sequencer`. Fix: report every such site in one build.

27. **`ern shell`, `:type Io.debug`** prints `Io.debug : (a) -> a needs a.show`. §1.1 introduces `Io.debug` and §1.5's exercise turns on its type, but `needs` is first explained at line 2235. Fix: a forward pointer in §1.1, "its printed type carries `needs a.show` (§7.3)".

#### Why Ernest and the questions

28. **`why.md:13`, `:25`, `:49`**: "The host would wait forever", "`foo` is a bare node on the same floor", "The counter here does not run under `restarting`, since...". "Host" and "floor" are never said in this document. `restarting` is used at line 49 and explained at lines 102 and 137. Fix: a clause at each first use.

29. **`why.md:306`**: "An abstract type is Gleam's opaque type, except that ... A requirement is a type class's constraint ...". The paragraph defines Ernest's three forms by other systems' words before the page shows them. Fix: move it below the three examples.

30. **`faq.md:99`**: "Each node opens one port, its *carrier*, the host's distribution as a node runs it" and "The cookie on a node's command line is no secret and grants nothing". "Carrier" is defined by a phrase I could not parse, and "cookie" is never said. Fix: "the cookie, the shared secret of Erlang's distribution, ...", and a plain sentence for carrier.

#### Where the language made the program harder

31. **No `Optional.forEach`, or any way to act on a `Some` for its effect.** My program has the four-line `match x { Some(v) -> act(v) | None -> Unit }` at three sites: `member.ern` `tell`, `main.ern` `watch`, and the kill in `main`. This is a form repeated at site after site. Fix: `Optional.forEach(optional, f)`.

32. **`after` is reserved everywhere.** I hit it twice, as a local (`let after = ...`) and as a field (`Who(after : Int, ...)`). "After a term" is the natural word in a protocol with terms. The message is clear and the fix is a rename.

33. **A named-field constructor takes no `_`.** `Alive(_)` and `Meet(_)` are refused. `Alive()` works but is not what a reader of any other ML writes first.

34. **A test of several steps cannot chain `Test.Result`.** `<-` works on `Optional` and `Either` only, so `checks.ern` has `match Test.ends(...) { Test.Passed -> ... | failed -> failed }` three times. Fix: a `Test.andThen` or `Test.all([...])`, or make `Test.Result` an `Either`.

35. **Dropping a value inside a callback takes a block.** `Map.forEach(others, fn(_, address) = { let _ = Address.call(...); Unit })`. The guide's own `ask.ern` (lines 1051-1054) has the same shape.

36. **The caller of a request that faults its callee gets `None`, the same as a timeout.** My client can only say `Unanswered(leader)` for the fault met on purpose. To learn that the leader faulted on my request, the client must `monitorRestarts` every member. The guide says so (§6.2); it still shaped the `Failure` type.

37. **One mailbox type means a wrapper on every clause.** `Inbox = Request(Msg) | Gone(Down) | Quiet(round)` puts `Request(...)` on eight clauses of `serve`, and the member carries `adapted(self(), Request)` in its state to introduce itself. This is as designed, and it was the largest share of the typing.

38. **A `receive` guard calls nothing.** I could not write `when leading(state)`. I restructured to `if leading(state)` inside the clause, which was fine here only because I never needed the message left in the mailbox.

39. **`self()` in a spawned lambda silently means the child.** I avoided this because §4.1 warned me. As a probe, `spawn(fn() = send(self(), Hello(1)))` in a `main receiving Msg` builds and then dies with `P02.main faulted: deadlock` / `P02.main:4`. Nothing points at the send.

40. **Nothing says a helper duplicates the library or is unused.** `Ballot.later` (my `Int.max`) and, after the rewrite, helpers only the tests use, went unremarked. This is by the no-warnings design.

#### Names I could not have predicted

Each is a prelude or standard-library name I met, with the word I expected.

| Name | Expected |
|---|---|
| `adapted(target, convert)` | `adapt`, or `Address.map` |
| `restarting(limit, f)` | `restartable`, or `Process.restarting` |
| `Unlimited` (bare prelude constructor of `RestartLimit`) | `RestartLimit.Unlimited`, `Always` |
| `answer(reply, v)` | `reply(to, v)`, since the type is `Reply` |
| `fault("...")` | `panic`, `crash` |
| `Down`, with reasons `Returned` and `Unknown` | `Ended`; `Finished` and `AlreadyEnded` |
| `demonitor` | `unmonitor` |
| `Io.show` | `show(x)` in the prelude, or `String.show`; it does no I/O |
| `Io.errorText(error)` | `Io.Error.toString`, `Io.describe` |
| `Io.NotListed`, `Io.OtherType`, `Io.NotLoaded`, `Io.Unreachable` as answers of `Peer` | a `Peer.Error` |
| `Clock.alarm` | `Clock.after`, `Clock.timer` |
| `Tcp.give(socket, process)` | `Tcp.handOver`, `Tcp.setOwner` |
| `Code.running(f)` (answers addresses) | `Process.running(f)` |
| `List.size`, `String.size` | `length` (my first three guesses at the prompt were `String.length`, `List.length`, `List.head`) |
| `List.last` with no `List.first` | `List.first`, or `head` |
| `Optional.withDefault` | `Optional.orElse`, `getOrElse` |
| `Optional`, `Either`, `Left`, `Right` | `Option`, `Result`, `Error`, `Ok` |
| `Test.reaches` | `Test.eventually`, `Test.waitUntil` |
| `Peer.utilization` | `Peer.load` |
| `String.fromUtf8Piece` | `fromUtf8Chunk` |

#### Every mistake I made, with its message

At the prompt:
- `String.length("abc")`, `List.length([1,2])`, `List.head([1,2])`: `unknown name String.length` / `= help: :browse String lists String's names`. The help said where to look, not the name.
- `if x > 3 then "big"`: the shell showed `...` and took my next piped line as the continuation, then said `` `if` needs an `else` `` / `= help: every `if` is an expression; give the other branch a value`. The help told the fix.

Writing the program:
1. `Request(Alive(_))`: `Alive has named fields` / `help: write `Alive(from = ...)``. The help half told the fix (finding 25).
2. `Request(Meet(_))`: the same message, one build later (finding 26).
3. `Optional.forEach(...)`: `unknown name Optional.forEach`, no help (findings 16, 24).
4. `let after = ...`: `` `after` is a reserved word, and names nothing ``. Clear, with no help needed.
5. `Who(after : Int, ...)`: the same message. I made this mistake twice, for the reason in finding 17.
6. Wrote a max by hand; no message. Found `Int.max` later by `:browse Int`.
7. After I changed the protocol, one build named every stale call: `missing fields value, term`, `Member.Who has no field besides`, `Cluster.leader takes 2 arguments, not 3` (six sites), and `Cluster is not compiled, since it uses Member, which failed`. All were clear.
8. `ern format --check .` printed four bare file names and exit status 1. I understood it only from §9.1.

No run-time mistakes: once it compiled, the first run and the first test run were right.

Fourteen probes of likely first mistakes are in `SCRATCH/probes`: a missing `receiving`, a dropped `Clock.alarm`, a missing case, a map keyed by addresses, a trailing `;`, `:` for `=`, a missing `|`, an `Int` to `println`, an expression in a hole, a positional named field, a call in a guard, a `receive` in an initializer, a tuple match. Each got a message whose help named the fix, except the non-exhaustive `match`, which names the missing case and has no help line.

#### The exercises

I did every one by running it, in `SCRATCH/ex`: 1.5, 2.11, 3.6, 4.8 (a to c), 5.7(b), 6.7, 7.4(c), 8.10. Each matched §12. For 4.8(b) the relay printed `Some(0)` five times of five, as "most likely" says.

#### The program

- **Path**: `SCRATCH/sequencer`
- **Size**: 457 lines after `ern format`, in five modules: `ballot.ern` 42, `member.ern` 221, `cluster.ern` 65, `main.ern` 46, `checks.ern` 83.
- **What it does**: a replicated sequence-number service with a bully leader election.
  - Each member is a process with a rank. It monitors the others with `monitorRestarts`, and the live member of the highest rank leads, announcing itself with a term.
  - The leader issues the numbers, replicating each to the followers by a call before it answers.
  - A member holds a client's "who leads after term t" reply until it knows.
  - The fault met on purpose: a client asks for a stride of 0, and the leader faults on the broken invariant. It restarts in place under `restarting`, the others hear `Restarted` and introduce themselves again with the value and term they hold, and it takes the leadership back with the sequence intact.
  - Then the leader is killed, the next rank wins the election, and the sequence goes on.
- **Built**: `ern build --build-root build .`, exit 0.
- **Tests**: `ern test build` gives `11 cases, 0 failed`, exit 0. They are four pure cases, one doc example, and six over running members. Twelve runs in a row gave the same result line, and one more run after the last edit passed too.
- **Ran**: `ern run build/main.erc`, exit 0. Twelve runs gave identical standard output:
  `leader: Some(5)`, `issued 1`, `issued 2`, `issued 7`, the reported fault `faulted, restarted: a stride that is not positive`, `member 5 gave no number`, `member 5: Restarted`, `issued 8`, `leader: Some(5)`, `member 5: Killed`, `issued 18`, `leader: Some(4)`.
- `ern format --check .` is clean. The first draft of the member, before terms and restarts, is `SCRATCH/member_v1.ern.txt`.

#### Things kept from an earlier state

- The two counts of findings 1 and 2 are sentences from before the toolchain file became three.
- A candidate, reason unverified: `:browse Address` prints exactly the two lines (`Address.call`, `Address.callForever`) that `:browse Prelude` already prints, and `:browse` lists `Address` as a name of its own for them.
- I found nothing else of the kind in the four documents.

#### What I read, and what I did not

Read whole: `CLONE/README.md`, `CLONE/guide/language.md` (all 3701 lines), `CLONE/guide/why.md`, `CLONE/guide/faq.md`, and the two listings `lengths.txt` and `terms.txt`. Used: `CLONE/bin/ern` (build, run, test, shell, format, config, stop), `:browse`, `:doc`, `:type`, `:help`.

One slip: a `sed` run in the wrong directory printed the first 13 lines of `CLONE/guide/README.md`, which my brief does not name. No finding rests on it.

Not read: the report (I listed the names in its directory only), the log, the plan, proposals, the tour, the deployment and style guides, the examples, the toolchain's code, the library's sources, and other readers' briefs, lists and directories.

Not run: the guide's two-node programs of §8 (only the README's), packages (§9.6), foreign code (§8.5, §8.6), sockets (§8.8), `Os.run` (§8.9).

I edited nothing in the clone (`git status --short` is empty) and left no process running: the one node I started was stopped and its pid checked.

### Reader L (the Erlang programmer): report on eef1ef4e


I ran everything in my scratch directory with the clone's `bin/ern`. That build reports itself as `0.14.0-dev`.

**The tour ran exactly as printed, chapters 1 to 8.** I used five terminals in tmux. Only the expected things differed: keys, address numbers, input numbers (I typed extra inputs), schedulers (24 here, 8 on the page) and line order the page already flags. I used ports 41655/41656 because reader M held 28655/28656, and `ern run` refused the taken port with a clear `the node did not start: its listen address 127.0.0.1:28655 is in use`.

**The deployment guide's §8 also ran as printed**, with a copy of `examples/upgrade` in scratch. Every node, shell and tmux server I started is stopped, and `git status` in the clone is clean.

#### Defects

**1. `guide/language.md:13`**
- Quote: "The report, in three files under [`report/`](../report/language.md), defines the language".
- What is wrong: since item 254 the report is five files. `report/README.md:3` says "in five files", and §13 of the same guide (line 3699) lists all five. The link also lands on `language.md`, not on the report's index. This is the guide's first page.
- Fix: "The report, in five files under [`report/`](../report/README.md), …".

**2. The help for an Erlang call at the prompt sends an Erlang programmer to a dead end.**
- Place: the prompt's diagnostic for `module:function`.
- What I typed and what came back:
  - `erlang:node()` gave `input 11:1:7: expected end of input instead of ':'`, with `help: a module's function is written with '.', as 'List.map'`.
  - Following that help, `erlang.node()` gave `input 12:1:1: unknown name erlang`, with no help.
- What is wrong: the real fix for an Erlang module is a `foreign fn` (guide §8.5). This is the first thing an Erlang programmer types.
- Fix: where the name before `:` is lowercase, the help names `foreign fn f() : T = "erlang:node/0"`.

**3. `guide/why.md:431`**
- Quote: "the language, the toolchain and the library, a file each".
- What is wrong: this went stale with the same split as finding 1. The toolchain is now three files (`toolchain.md`, `runtime.md`, `shell.md`).
- Fix: "the language, the runtime, the toolchain, the shell and the library, a file each".

#### Clarity

**4. `guide/why.md:25`**
- Quote: "`foo` is a bare node on the same floor".
- What is wrong: "floor" is used here without a definition. It is defined only at `language.md:2505` and `deployment.md:180`. I tripped on it.
- Fix: define it at its first use, or link to the deployment guide's §2.2.

**5. `README.md:18`**
- Quote: "not, as in Erlang, a message that sits in the mailbox forever".
- What is wrong: only a message of the wrong type is caught. A message of the right type that no clause takes still sits there for good (`language.md:3632`, `faq.md:77`). To an Erlang reader the sentence reads as if the mailbox leak is gone.
- Fix: "a message of another type is a compile error…".

**6. `guide/language.md:3636` (§10)**
- Quote: "`{ok, V}` and `{error, E}` are `Right(v)` and `Left(e)` of an `Either`".
- What is wrong: at a foreign call they are not the same term (§8.6, line 3183). I took §10 at its word and declared `file:read_file/1` as `Either(Foreign.Term, Bytes)`. The run printed `the return of foreign function file:read_file/1 does not match Either(Foreign.Term, Bytes): is {ok,<<"hello\n">>}`.
- Fix: append "as idioms; at a foreign call they are different terms (§8.6)".

**7. `guide/language.md:3185` (§8.6)**
- Quote: "A small Erlang helper returns the Ernest shape".
- What is wrong: the page gives a helper written in Erlang as the only way. The program `readf2.ern` decodes `{ok, Bin}` with no Erlang: it declares the return as `#(Foreign.Term, Foreign.Term)` and compares the tag to `Foreign.atom("ok")`. It printed `Right(<<104, 101, 108, 108, 111, 10>>)` and `Left(enoent)`. A bare `ok | {error, R}` result (`file:write_file/2`, program `writef.ern`) gives its reason only as text (`Left("{error,enoent}")`), so the helper is needed there.
- Fix: show the tuple declaration first, and say when a helper is needed.

**8. `guide/faq.md:35`**
- What is wrong: the supervisor answer does not say that a sibling restarts only at its next wait. A sibling busy in a long computation therefore keeps the faulted child down (`language.md:1986`). This is the first thing an OTP programmer needs to know, and the FAQ is where they look.
- Shown: in `busy.ern` a OneForAll group has one sibling spinning. After the fault, three calls of 1000 ms each answered `None`, `None`, `None` ("after the fault: 2002 ms"). With a short spin they answered `Some` after 313 ms.
- Fix: add one sentence, with a pointer to guide §6.6.

**9. `guide/faq.md:45`**
- Quote: "In place of `global`, a service has one holder on each node".
- What is wrong: that is not `global`'s promise of one process per cluster. `language.md:2951` says to keep what must exist once on one named node.
- Fix: "There is no cluster-wide name; a service has one holder per node…".

**10. `tour/README.md:76`**
- Quote: "until `C-c` ends that input (the guide's §1.2)".
- What is wrong: §1.2 never mentions `C-c`. §9.3 (line 3422) and §5.4 (line 1432) do.
- Fix: point to §9.3.

**11. `guide/deployment.md:285` and `:463`**
- Quote: "`Counter.serve receiving, 3120 bytes`".
- What I saw: on this dev build, b's idle counter showed 94392 bytes, twice, about 30 times the page's figure. The page does say the figure varies.
- I could not tell whether the dev build causes it.
- Fix: none until someone checks it on a release.

**12. `README.md:104`**
- Quote: "the newest release, 0.13.0". Every console block in the README prints `Ernest 0.14.0`.
- This is a check for release time, not a defect now.

#### Where the language made the work harder (writing Ernest)

- **A hole takes a name only.** `"read \{Bytes.size(bytes)} bytes"` was refused. The help told the fix: bind it with `let` first.
- **A debug print in a generic function changes signatures.** `Io.debug(list)` inside `sorted` was refused with `Io.debug needs a.show, which sorted does not declare`. Every generic caller up the chain needs the same `needs a.show`, as `why.md:380` admits. In Erlang, `io:format("~p")` goes anywhere.
- **A requirement is never inferred.** An unannotated `fn sorted(list) = List.sort(Io.debug(list))` was refused with `List.sort needs a.compare`.
- **OTP results.** `Foreign` has readers for bool, bytes, float, int, list and string, and none for a tuple or an atom. An `{ok, X}` result needs the tuple-declaration route; a bare `ok | {error, R}` needs a helper written in Erlang, or gives its reason only as text.

#### Kept from an earlier milestone

- Findings 1 and 3, the report described as three files.
- I found nothing else in my area.

#### When I strayed from the page, as an Erlang programmer

The help named the fix every time except at `erlang:node()` (finding 2):
- `counter ! Msg` and `self() ! 1`
- a trailing `.`
- `Counter:count(0)`
- `fun(X) -> … end`
- `case 1 of …`
- `receive { after 1000 -> Unit }`, whose help names `Clock.sleep(1000)`
- an unqualified `Inc`
- a hole that holds an expression
- an unannotated parameter in a hole
- a `Map` keyed by an address, whose help says to compare `Process.fromAddress`
- a mistyped peer name, which gives `Left(Io.NotListed)`. It is correct, but it does not name the peer.

#### Where I would close the page

- **README:** I would not close it; the `Peer.spawn` session hooks me. I would skip line 55, which argues against Gleam, not Erlang.
- **why.md:** lines 139–169, the long Gleam comparison. An Erlang reader has no `Subject` to compare.
- **Tour:** I would not close it. Chapter 6's door (`ClientMsg`/`CounterMsg`/adapted address) is the heaviest page.
- **language.md:** §4.1 "What receives" (lines 847–865) and §4.4's `receiving e+` (line 940). In a hurry I would jump to §10 and §6.6.
- **deployment.md:** the waits behind a silent peer (lines 200–204) and the guide's §8.2 equivalents (lines 2953–2959). I would skim them.

#### The first question each document left open

- **README:** what do unlimited versions cost? (No code is ever purged, so the node restarts when the host's tables fill. Only `faq.md:105` and deployment §4.2 say so.)
- **why.md:** what is a floor?
- **Tour:** who may spawn on `foo`, and can `foo` refuse code? (`why.md:210` and `deployment.md:44` say a listed peer runs anything.)
- **FAQ:** what does a sibling do during a OneForAll restart? (Finding 8.)
- **language.md:** how do I call an OTP function that returns `{ok, _}` without writing Erlang? (Finding 7.)
- **deployment.md:** none. It answered even the hard ones, if negatively: no rolling upgrade across minor releases (§6.1), and no setting shortens the silence window (§2.3).

#### What it shows that Erlang cannot do (I ran each)

- A spawn or compute on a node that lacks the code: tour chapters 2, 6 and 7. In deployment §8, `countAloud` was carried to peers still on v1.
- Moving a live process on such a node to new code from an attached shell, its state kept: tour chapter 8.
- A send of the wrong type, and a call of a receiving function from the wrong mailbox, refused at compile time: tour chapter 1.
- A whole-program deadlock with a trace that names the waiting processes: tour chapter 5, `dead.erc` and `mutual.erc`. This works only without `--config-dir`.
- A foreign return checked where it crosses: tour chapter 7, `systemTime`, `readf`.
- Several versions of a module side by side, with the compiler refusing the new protocol to an old address: tour chapter 5.
- Peers listed by key with no port mapper. I checked: `epmd -names` was empty while `foo` ran, and the node's flags are `-epmd_module ern_epmd`.
- A restart in place that keeps the address: tour chapter 4.
- Services matched by the hash of their message type.

#### What it only restates

- `Address.call` is `gen_server:call` (answering `None` instead of exiting).
- `receive` with `after`, and selective receive.
- `monitor`/`Down`, and `kill` as `exit(P, kill)`.
- Replacing code by a message that carries the loop, which `why.md:49` itself says "any language with closures in messages" does.
- The supervisor strategies and limits.
- `Ets`, and bit syntax.
- A send that waits at 1 MB queued for a peer: the host's buffer limit.
- Loss found in 45–75 s: `net_ticktime`.
- The 8192/4096 TCP write marks: the host's watermarks.
- The attached shell as `remsh`, and `:processes` as `i()`.
- Utilization as run queue over schedulers.
- Unbounded mailboxes.

#### What Ernest gives up, as an OTP programmer weighs it

- No links, exit signals or `try`.
- Supervisor children are killed, not shut down, so there is no `terminate`.
- After a hot move, a restart returns to the old loop (`faq.md:37`, `deployment.md:369`).
- A mailbox type is fixed for life.
- No function crosses nodes in a message.
- A minor release of `ern` means a whole-fleet restart.
- The silence window cannot be tuned.
- Sockets are pull-only.
- Addresses cannot be compared.
- No cluster-wide name.
- No cycles between modules.
- No option to run one test case.
- Code is never purged.
- A supervisor sibling restarts cooperatively (finding 8).

#### Sentences I suspect of a trick

None of them hid anything: each is disclosed on the page. I list them because each demo is shaped around a limit.
- The tour writes the number into each lambda because a prompt `let` does not cross (`tour/README.md:544`). I reproduced the `NotLoaded`.
- `Tally.empty` is a function only so the compute works (`tour/README.md:484`).
- The upgrade examples in `why.md:49–69` and guide §4.6 switch to a loop compiled into the same program, and keep the counter out of `restarting` because a restart would revert it.
- The README's list item "A deadlock of the whole program is found" carries no qualifier. Detection is off on every node with a configuration directory, which is to say in production, while the counted spawn (3.4 µs against 0.8 µs, `why.md:302`) is still paid there. I could not run `make bench`.

#### Guide sentences I tripped on or did not believe

- Line 233: the rules for what a hole may hold.
- Lines 847–853: when a function that calls `self` does not receive.
- Line 940: the process-only effect variable `receiving e+`.
- Line 1152: the TCP watermark sentence.
- Lines 1524–1539: in an adapted address's function, which process `self()` and `monitor` belong to.
- Line 1986: "A sibling that never waits is never restarted". I did not believe it; the run confirmed it.
- Line 2534: a node reads every `.erc` beneath its program's root. A trap, though the build refusal was clear when I made the mistake.
- Line 3006: "Only the innermost 64 frames count". I doubted 64, since the host's default backtrace depth is 8. A test bore it out: `Code.running` found `outer` under about 60 alternating frames and not under about 200.
- Line 3636: finding 6.

#### What convinced me, and whether I would try it

The tour and the deployment guide's §8 printed what the pages print. What convinced me:
- moving a live counter to new code on a node that never had the code;
- compile-time refusal of a call from the wrong mailbox;
- the deadlock trace;
- the error help for my Erlang habits, which named the fix every time but one.

Yes, I would try Ernest, for a side system or a pool of workers on bare nodes. Not yet in place of an OTP system: no links or `try`, supervision that restarts cooperatively and reverts after an upgrade, a full fleet restart at every minor release, deadlock detection off in production, and shims for OTP calls.

#### What I read and what I did not

- **Read:** `lengths.txt` and `unchecked.txt`; `README.md`; `guide/why.md`; `tour/README.md`; `guide/faq.md`; `guide/language.md` and `guide/deployment.md`, both whole. Also `report/README.md`, which `README.md:84` and `deployment.md:15` link to, for the file count, and the header of `examples/upgrade/v1/counter.ern`.
- **Ran:**
  - the tour and deployment §8 whole, plus deployment §1's refusals;
  - why.md's two deadlock programs, `tasks.erc`, and the answers to exercises §1.5(a) and §6.7;
  - why.md's unchecked fragments, compiled with stubs;
  - a link and anchor check over the six documents (all good);
  - the probes above.
- **Not read:** the report's other sections, the log, the plan, the code, the `diffs/` directory, other examples, `guide/style.md` and `guide/README.md`.
- **Not run:** the systemd unit (no systemd here) and `make bench`.

The probes are in `/tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/rel014/scratch/L/play` (`busy.ern`, `readf.ern`, `readf2.ern`, `writef.ern`, `dbg.ern`, `dbg2.ern`, `deep.ern`).

### Reader M, the Gleam programmer: report on eef1ef4e


I ran the whole tour at a terminal in the clone, from chapter 1 to the stop of `bar`. Every line matched the page except what the page says will vary: keys, addresses, utilizations, 24 schedulers here against the page's 8, which of two lines prints first, and input numbers one higher than the page's (from one extra input of my own in chapter 2). The banner is `Ernest 0.14.0-dev`. I used ports 28655 and 28656 instead of 8655 and 8656 so as not to clash with other readers. All nodes, shells and tmux are stopped and the clone is unchanged (`git status` is empty).

Every Gleam line in the documents matches Gleam's own documentation as it stands (gleam_erlang v1.3.0, gleam_otp v1.3.0, tour.gleam.run). I found none that is not Gleam's:
- `process.receive(subject, 1000)`; it panics for an unnamed subject the caller does not own, and receives nothing on a named one.
- `process.new_subject()`; `process.spawn` answers a `Pid`, and nothing sends a message to a `Pid`.
- `register` / `Name` / `process.named_subject`.
- `actor.new` hands the parent a `Subject`; `actor.named` lets a later process take over the name.
- `process.call` panics both on a timeout and when the callee exits.
- The `Selector`. Gleam's docs give exactly two ways to receive in another order: one subject per kind of message, or Erlang code.
- `Result(value, error)` with `Ok`/`Error`; `"inc " <> rest` as a prefix pattern; `const` takes literals only; the actor supports `sys` debugging.

#### Defects

**1. guide/language.md:13** — "The report, in three files under [`report/`]…"
- **What is wrong:** the report is now five files. The guide's own §13 (line 3699) lists five. This sentence is left over from before item 254's split.
- **Shown:** `ls CLONE/report` prints `language.md library.md README.md runtime.md shell.md toolchain.md`.
- **Fix:** "The report, in five files under `report/`".

**2. guide/why.md:431** — "the language, the toolchain and the library, a file each"
- **What is wrong:** the same leftover. There are five files now.
- **Shown:** the same `ls`.
- **Fix:** "the language, the runtime, the toolchain, the shell and the library, a file each".

**3. guide/language.md:1520** — "`adapted(me, Counted) == me` does not compile."
- **What is wrong:** it does not compile, but because the two sides have different types. The paragraph is teaching that addresses have no equality, and this example never reaches that rule. A reader who types it learns the wrong reason.
- **Shown** (`fn f(me : Address(CountMsg)) : Bool = adapted(me, Counted) == me`):
  `adeq.ern:2:63: both operands of `==` must have the same type: expected Address(Int), found Address(CountMsg)`
- **With equal types** (`adapted(me, fn(n) = n) == me`, `me : Address(Int)`), the rule the paragraph means does show:
  ``adeq3.ern:2:34: `==` is not defined on Address(Int), the type of an address; compare the processes behind addresses, `Process.fromAddress(a)` ``
- **Fix:** write `` `adapted(me, Counted) == adapted(me, Counted)` does not compile ``.

**4. README.md:104** — "To install the newest release, 0.13.0"
- **What is wrong:** the same README (line 40) and the tour print `Ernest 0.14.0`. Someone who installs as the README says gets the release before the pages they then follow.
- **Fix:** name 0.14.0 in the release commit. This is a release-time check, not a bug in the commit.

#### Clarity

**5. guide/faq.md:47** — "If a full mailbox held back a sender, a caller's full mailbox would hold back the sender of the reply the caller waits on"
- **What is wrong:** I did not believe it. The guide says an answer goes back "by a way private to the call and never through the caller's typed mailbox" (§4.3, line 914) and that "A late answer never reaches the caller's mailbox" (§4.5, line 967). So a full typed mailbox would not hold back a reply.
- **Fix:** argue from two servers that send to each other, or say that the reply shares the host's mailbox.

**6. guide/why.md:169** — "A test's mailbox type is in its type, `Test.Case(m)`."
- **What is wrong:** this is listed as a remaining difference from Gleam, but nothing on the page shows what it catches. It is asserted, not shown.
- **Fix:** show the mistake it refuses, or drop it from the list.

**7. Said three times: README.md:55, why.md:141 and why.md:169** — the Gleam `process.receive` panic. The two why.md passages are a few paragraphs apart.
- **Fix:** keep it once in why.md, at line 169.

**8. guide/language.md:1152 repeats §8.8 (line 3261)** — "A write given behind earlier bytes, after which the host holds 8192 bytes or more, returns once the host holds 4096 or fewer…"
- **What is wrong:** it is the same socket-write rule, inside "Address.call". It is a copy.
- **Fix:** replace it with "a socket write paces its writer (§8.8)".

**9. guide/language.md §7.1** — 1921 words. Lines 2089–2141, about half, are testing.
- **What is wrong:** a Gleam reader looking for gleeunit's counterpart finds no "Testing" in the contents. Too long for what its heading promises.
- **Fix:** give testing a heading of its own.

**10. guide/why.md:74–98** — the `:reload` versions transcript under *Code travels*.
- **What is wrong:** it is about versions in the shell, not code crossing to a node, and it repeats tour chapter 5. Too long for the claim it sits under.
- **Fix:** cut it to a pointer to tour chapter 5.

**11. guide/language.md:1538** — "the target, where the function is applied as the message arrives and the target is on the node that made the address, as in a wrap they belong to the recipient;"
- **What is wrong:** I tripped on it; two clauses are run together.
- **Fix:** split it into two sentences, one for the target and one for the wrap.

**12. guide/deployment.md:106 and the §7 row at line 411** — "`ern stop` says `ern stop: dir/ernest.pid: no node holds it: no node runs from the directory`. Where the node's end removed the file, they say `no such file or directory` instead."
- **What is wrong:** the common case, including a directory where no node ever ran, gives the second line. Only a file left behind gives the first.
- **Shown:** on a fresh `b`, `ern stop --config-dir b` printed `ern stop: b/ernest.pid: no such file or directory: no node runs from the directory`; `ern reload` printed the same.
- **Fix:** lead with the "no such file or directory" line.

**13. Error help on Gleam habits** (did the help give the fix?):
- **Told the fix:**
  - `fn main() -> Unit` gives "a function's result type follows `:`…"
  - `Ok(3)` and `Error("no")` give "Either's constructors are `Right`…"
  - `case x {` gives "a `match` is written…"
  - `Person(name: "a")` gives "a field takes its value with `=`"
  - `[x, ..rest]` gives "written `x :: ...`"
  - `"inc " <> rest` gives "match on `String.stripPrefix`"
  - `Put(k, v)` gives "name the fields… or hold a tuple"
  - `let Some(n) =` gives "use `match`"
  - `fn() {` gives "expected `=` instead of `{`", which is enough.
- **Did not:**
  - `True`, `False` and `Nil` give only "unknown constructor True", with no help.
  - `let assert Some(n) = …` gives "expected `:`, `=` or `<-` instead of the type name `Some`".
  - `use n <- …` gives "a call is written `f(x)`…", which is misleading.
  - `todo` gives "unknown name todo".
  - `pub fn` lists the declaration words without naming `export`.
  - `process.send(…)` gives "unknown name process".
  - At the shell, `:load counter` and `:load Counter.ern` give "…is not a module name: each segment…", without `:load Counter`.
- **Fix:** add help lines that name `true`/`false`, `Unit`, `fault`, `<-` and `export`.

#### Where the language made my Ernest harder

Each of these is documented; I am reporting them as places I met friction, not as defects.

**14. A small helper to spawn on a peer is refused** (documented at language.md:2583).
- **Shown:** `fn onPeer(name : String, f : () -> Unit receiving m) … = Peer.spawn(name, f, 5000)` gives
  `spawnon.ern:2:22: Peer.spawn starts f, a function that came as a value, whose captures the compiler does not see`.
- **Fix the help named:** write the lambda at the spawn.

**15. A debug print in a generic function needs `needs a.show` on its signature** (documented at why.md:380). A Gleam debug print asks nothing of the signature.
- **Shown:** `Io.debug(x)` inside `largest` gives `Io.debug needs a.show, which largest does not declare` with `help: add `needs a.show``.

**16. Two positional fields in a constructor (`Put(k, v)`) are refused.** The help told the fix. Each request also needs `fn(reply) = Fetch(=key, =reply)` where Gleam writes `Fetch(key, _)`. A generic key-value process then built and ran (`Some(1)`, `None`).

#### Kept for an earlier reason

- language.md:13 and why.md:431, from before the report's split (items 1 and 2).
- language.md:1152, a copy of §8.8's rule (item 8).
- README.md:104's 0.13.0 (item 4).

#### As a Gleam reader, document by document

**README.** It shows what Gleam lacks: the `other.ern` refusal, and a counter spawned on a bare node with no code installed. It only asserts "no shared secret, no port mapper, no mesh" and the "more than two versions" bullet; why.md and the tour show these later.

**why.md.**
- *The mailbox in the function's type* shows one mistake moved from a Gleam runtime panic to a compile error. The other remaining differences are typed selective receive, `Peer.spawn` of a bound mailbox type (moot for me, since Gleam has no distribution) and `Test.Case(m)`, which is asserted (item 6).
- *Foreign code is checked* is stated in prose; I confirmed it by running. Declaring `: String` gives `the return of foreign function erlang:system_time/0 does not match String: is 1797104002059728910`, and for `system_info/1`, `…is 24`. Gleam's `@external` trusts the declared type.
- *The deadlock* section is shown with output; a Gleam test would hang until it timed out.
- *WAN* is asserted, with the configuration shown.
- *Requirements* are shown, including both differences from a type class at the prompt.

**Tour.** Everything is shown and every chapter reproduced.

**FAQ.** Accurate about Gleam, apart from item 5.

**language.md.**
- Sections 3.4 and 4.1 show the cost: effect variables on every callback, the `e+` mark, and the rule that calling `self` makes a function receive.
- Section 4.5 shows that a library that waits needs `Process.run`, where Gleam makes a subject in the caller's process.
- Section 5.5's adapted addresses are the sender-side counterpart of Gleam's several subjects plus a `Selector`.
- Sections 8 and 9.3 and the deployment guide show what I chose against: distribution, code that travels, reload and an attached shell.

**Does the mailbox in the function's type buy anything over a `Subject`, on the page?** One class of mistake, a `receive` in the wrong process, refused at compile time, plus typed selective receive. With gleam_otp actors I rarely call `receive` myself, so the gain I can see is narrow. The cost is visible and admitted (why.md:171).

**Is a requirement convincing as not a type class?** Yes, as "no program declares a class": the closed set and the members-in-their-own-module rule are shown at the prompt. why.md:306 honestly calls it a type class's constraint. Compared with Gleam's explicit `int.compare`, the gain is not having to pass `compare` (`sorted([3,1,2])`); the cost is `needs a.show` spreading up signatures for a print.

**Too long for what it shows:** language §8.2 (3270 words; its later parts are marked to be read when needed), §7.1, §4.5, why.md *Code travels*, and why.md *Abstract types*, where two of the three forms are ones Gleam already has.

**What convinced me:** the tour working line for line; a whole-program deadlock faulting a test with a trace; the runtime check of what foreign code returns; and error messages that mostly name the fix. **Would I try it?** Yes, for a small distributed program. Not to replace Gleam for single-node services.

#### What I read, ran and did not

- **Read:** the briefs, lengths.txt, unchecked.txt, README, why.md, the tour, the FAQ, and language.md and deployment.md whole. In the report I read only the headings the pages cite (§11.2's parts, §12.5's *A reload* and *Connections*, §8.7's *A loss* and *The exchange*); all exist.
- **Ran, all matching the page:**
  - the tour;
  - the exercise checks for §2.11, §6.7 and §8.10;
  - the errors quoted in prose in §2.1, §2.3, §2.4, §3.3, §4.1, §4.4, §5.5 and §8.4;
  - FAQ "this clause can never match";
  - §8.2's first store and desk run without a configuration;
  - the lease-broker deadlock line from §5.4;
  - deployment §1.1 and §1.3's messages (key reprint, `--listen` refused, empty directory, second start, missing directory).
- Every link and anchor in the six documents resolves.
- **Did not:** read the diffs, log, plan, code or tests; run deployment §5 or §8 end to end, which the page says the suite runs; or run why.md's deadlock programs, which are tested blocks.

All my programs and transcripts are in /tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/rel014/scratch/M.

### F1 report. These are clarity marks on the short pages, release review before 0.14.0, commit eef1ef4e in the clone.


I read every changed paragraph of my pages as an Erlang programmer meeting Ernest for the first time. I used `guides.diff` to find which paragraphs changed. Each mark below gives the place, the whole sentence, what stopped me, the rule of `docs/writing.md` it breaks and a rewrite. Each rewrite keeps every claim of the sentence and adds none. Every rewritten sentence is 35 words or fewer.

The rules are cited by the names `writing.md` gives them:
- **Actor**: the actor is the subject and the action is the verb.
- **Old first**: old information comes first, new information last.
- **One idea**: one idea to a sentence.
- **Gloss**: a gloss alone is a definition.
- **Name again**: name the thing again rather than point back to it.
- **One possessive**: one possessive to a phrase.
- **Verb**: keep the verb a verb.
- **Order**: keep normal word order.
- **List**: parallel items are a list.
- **Voice**: no filler, and no word that only sounds good.

#### Matters of clarity, most serious first

1. **`guide/why.md:11`**: "A value that foreign code answers, passes to a program or sends to an address the program gave it is checked against the declared type, so a wrong value is a fault where it crosses."
   - Stopped: the subject runs 21 words, and "gave it is checked" first parses as "the program gave it". The main verb arrives too late.
   - Rule: Order; One idea.
   - Rewrite: "A value is checked against the declared type where foreign code answers it, passes it to a program or sends it to an address the program gave the foreign code. So a wrong value is a fault where it crosses."

2. **`guide/deployment.md:400`** (table cell): "The program calls a host module directly, through a foreign declaration, and this node finds no such module, or no such function in it, on its load path, to which `--load-path` adds a directory and `--libs-dir` the `ebin` of each of the host's applications under one."
   - Stopped: the sentence is 46 words. "to which" hangs off "load path" after four commas. The second clause has lost its verb. "under one" points at a directory the sentence never named.
   - Rule: One idea (35 words); Name again.
   - Rewrite: "The program calls a host module directly, through a foreign declaration, and this node finds no such module, or no such function in it, on its load path. `--load-path` adds a directory to the load path, and `--libs-dir` adds the `ebin` of each host application under the directory it names."

3. **`guide/deployment.md:413`**: "The part of the node that listens for and dials its peers could not start, for instance because its port was taken; the node ended before its program ran, with status 1, as a job that cannot start, `ern shell:` for a shell's own node."
   - Stopped: the tail "`ern shell:` for a shell's own node" has no verb. It reads as part of the comparison until one sees it means the prefix of the line.
   - Rule: One idea; Order.
   - Rewrite: "The part of the node that listens for and dials its peers could not start, for instance because its port was taken. The node ended before its program ran, with status 1, as a job that cannot start. For a shell's own node the line begins `ern shell:`."

4. **`guide/deployment.md:83`**: "A node refuses to start where an `.erc` on its load path holds a module of another namespace than the file's path gives, as after a build from another source root."
   - Stopped: "another … than" splits the comparison across a noun.
   - Rule: Order.
   - Rewrite: "A node refuses to start where an `.erc` on its load path holds a module whose namespace differs from the one the file's path gives, as after a build from another source root."

5. **`guide/deployment.md:174`**: "A node therefore refuses a certificate that names another host than the certificate's own key gives."
   - Stopped: the same "another … than" form as item 4.
   - Rule: Order.
   - Rewrite: "A node therefore refuses a certificate whose host differs from the host that the certificate's own key gives."

6. **`guide/faq.md:121`**: "`ern build` and `ern install` hold the manifests to each other, and refuse a package that needs a later version of another package than the version named."
   - Stopped: the comparison spans a noun, and "named" leaves out where the version is named.
   - Rule: Order; Name again.
   - Rewrite: "`ern build` and `ern install` hold the manifests to each other, and refuse a package that needs another package at a later version than the manifest names."

7. **`guide/deployment.md:342`**: "At the node's prompt, `:load` reads a module's source under the shell's source root, its working directory or the directory `--source-root` names."
   - Stopped: this reads as three places. The last two are the two values the source root takes.
   - Rule: One idea; nearest List.
   - Rewrite: "At the node's prompt, `:load` reads a module's source under the shell's source root, which is the shell's working directory or the directory that `--source-root` names."

8. **`guide/deployment.md:326`**, two sentences.
   - (a) "As report §11.2 says, `b` lets an input's code go once the input's answer is in, where the input is no expression and neither declares nor builds a function value."
     - Stopped: the condition comes last and stacks three negatives after the rule it limits.
     - Rule: Old first.
     - Rewrite: "As report §11.2 says, where an input is not an expression and neither declares nor builds a function value, `b` lets the input's code go once the input's answer is in."
   - (b) "An expression's code goes once a later expression replaces `it` and no input the session keeps reads it."
     - Stopped: the pronoun "it" stands beside the variable `it`.
     - Rule: Name again.
     - Rewrite, reading the pronoun as the replaced value: "An expression's code goes once a later expression replaces `it` and no input that the session keeps reads the replaced value."

9. **`guide/deployment.md:85`**, two sentences.
   - (a) "It writes its process number to `ernest.pid` in its directory and holds the file locked for its life."
     - Stopped: "It" opens the paragraph, and the sentence before is "The refusal says …".
     - Rule: Name again.
     - Rewrite: "The node writes its process number to `ernest.pid` in its directory and holds the file locked for its life."
   - (b) "The lock goes once the node's process has ended, however it ends, and the file is removed with it."
     - Stopped: the two "it"s point at different things.
     - Rule: Name again.
     - Rewrite: "The lock goes once the node's process has ended, however the process ends, and the file is removed with the lock."

10. **`guide/deployment.md:106`**: "So no signal reaches a process that happens to have the number the file names."
    - Stopped: "So" follows the sentence about `no such file or directory`. The purpose belongs to the first sentence of the paragraph.
    - Rule: Name again.
    - Rewrite: "Because both commands fail where no node holds the file, no signal reaches a process that happens to have the number the file names."

11. **`guide/deployment.md:168`**: "In that case the superuser makes both, lists each in the other with `--peer-dir`, and gives each directory with its files to its user, `chown -R`."
    - Stopped: "In that case" skips back over a sentence that states no case. "both" leaves out its noun.
    - Rule: Name again.
    - Rewrite: "Where one node runs as a service's user and the other as the operator, the superuser makes both directories and lists each node in the other with `--peer-dir`. The superuser then gives each directory with its files to its user, with `chown -R`."
    - The same paragraph (line 168) and line 224 both open with "The node an attached shell starts from …". Rule: Order. Rewrite as "The node that an attached shell starts from …".

12. **`README.md:51`**: "`Peer.spawn` waits up to `5000` milliseconds for `foo` and answers the address in a `Right`, and `let far <-` binds the address."
    - Stopped: line 36 has just said that "`answer` sends" a reply. So "answers the address" reads as `Peer.spawn` sending a message.
    - Rule: `writing.md` has no rule for a word the page uses in two senses. The nearest is *The reader*.
    - Rewrite: "`Peer.spawn` waits up to `5000` milliseconds for `foo` and returns the address in a `Right`, and `let far <-` binds the address."
    - "Answers" for "returns" is the house sense on every page, so it is a vocabulary decision for the user. I mark only this place, where the function `answer` stands fifteen lines above.

13. **`guide/deployment.md:93`**, three sentences.
    - (a) "A peer removed, or one whose key changed, has its connection ended, and both nodes treat it as lost."
      - Stopped: "it" can be the peer or the connection, and "both nodes" includes the peer itself.
      - Rule: Name again.
      - Rewrite: "A removed peer, or a peer whose key changed, has its connection ended, and both nodes treat the connection as lost."
    - (b) "The node says the removal at once, and serves the peer until the host has closed the connection."
      - Rule: Verb.
      - Rewrite: "The node says at once that the peer was removed, and serves the peer until the host has closed the connection."
    - (c) "A peer that stands still delays that close (section 2.3)."
      - Rule: Verb; Name again.
      - Rewrite: "A peer that stands still makes the host close the connection later (section 2.3)."

14. **`guide/why.md:36`**: "A type that holds a function, a foreign type or a resource such as a socket is *bound to its node*."
    - Stopped: it reads two ways. Either a type that holds any of three things, or three bound things.
    - Rule: List.
    - Rewrite for the first reading: "A type is *bound to its node* where it holds a function, a foreign type or a resource such as a socket."
    - Rewrite for the second reading: "A type that holds a function is *bound to its node*, and so are a foreign type and a resource such as a socket."

15. **`guide/why.md:380`**: "A `show` added for a print, `Io.debug(list)`, is added to each generic signature between the print and the caller that knows the type, and taken away with the print."
    - Stopped: "added … is added". The gloss first reads as glossing "a `show`".
    - Rule: Order.
    - Rewrite: "For a print such as `Io.debug(list)`, a `show` is added to each generic signature between the print and the caller that knows the type, and taken away with the print."

16. **`guide/why.md:298`**: "The runtime reads a process it cannot see into, in foreign code or on a socket, as able to deliver, so that process makes no false deadlock."
    - Stopped: "reads … as able to deliver" is split by a relative clause and an aside.
    - Rule: Order.
    - Rewrite: "Where the runtime cannot see into a process, in foreign code or on a socket, it reads the process as able to deliver, so that process makes no false deadlock."

17. **`guide/faq.md:27`**: "They are in the language, as the parts they were made of."
    - Stopped: it takes a second reading to resolve into "the language has their parts".
    - Rule: Actor.
    - Rewrite: "The language has the parts that `gen_server` and the supervisors were made of."

18. **`guide/faq.md:29`**: "The runtime does the work of `terminate`, since what a process opened ends with the process, and the other side hears a monitor's `Down` with the reason."
    - Stopped: "the other side" has no antecedent. Only a watcher hears a `Down`, so it must be the watcher.
    - Rule: Name again; One idea.
    - Rewrite: "The runtime does the work of `terminate`, since what a process opened ends with the process. A process that monitors it hears the monitor's `Down` with the reason."

19. **`guide/faq.md:99`**: "Each node opens one port, its *carrier*, the host's distribution as a node runs it."
    - Stopped: two glosses in a row make the port, the carrier and the distribution one thing.
    - Rule: Gloss; One idea.
    - Rewrite: "Each node opens one port, its *carrier*. The carrier is the host's distribution as a node runs it."

20. **`tour/README.md:124`**, two sentences.
    - (a) "`--peer-dir` lists one node in the file of another, by the name of the listed node's directory, its key and its address."
      - Stopped: after "the listed node's directory", "its key" reads as the directory's key.
      - Rule: One possessive; Name again.
      - Rewrite: "`--peer-dir` lists one node in the file of another, by three things of the listed node: the name of its directory, its key and its address."
    - (b) "`ern config` reads all three from that directory, so `foo` and `bar` list `a` with no address (the deployment guide's §1.1 and §2.1)."
      - Stopped: the "so" skips its premise, which is three sentences up.
      - Rule: Old first.
      - Rewrite: "`ern config` reads all three from that directory, and `a` only dials, so `foo` and `bar` list `a` with no address (the deployment guide's §1.1 and §2.1)."

21. **`tour/README.md:353`**: "Beneath the trace come the processes left waiting, a line for each group with one spawn site and one frame they wait in."
    - Stopped: "they" has no plural noun before it.
    - Rule: Name again.
    - Rewrite: "Beneath the trace come the processes left waiting, one line for each group of processes that share a spawn site and the frame they wait in."

22. **`guide/deployment.md:204`**: "A call from another node to a process that died this way ends as late as its watchers are told."
    - Stopped: "ends as late as".
    - Rule: no rule names it; nearest Order.
    - Rewrite: "A call from another node to a process that died this way ends only when the watchers of that process are told."

23. **`guide/deployment.md:202`**: "A `send` to a process of a lost peer returns at once, unless more than 1 MB, counting the send's own message, waits for that peer."
    - Stopped: an aside splits the subject from its verb.
    - Rule: Order.
    - Rewrite: "A `send` to a process of a lost peer returns at once, unless more than 1 MB waits for that peer, counting the send's own message."

24. **`guide/deployment.md:44`**: "Each has a `name`, which the operator chooses and the program uses, a `public-key`, and a `network-address`, `host:port`, which is left out where this node never dials that peer."
    - Stopped: there are three items, two of them with their own clause. The commas stop telling item from clause.
    - Rule: List; One idea.
    - Rewrite: "Each peer has a `name`, a `public-key` and a `network-address`. The operator chooses the name, and the program uses it. The `network-address` is `host:port`, and it is left out where this node never dials that peer."

25. **`guide/deployment.md:53`**: "`ern` starts the host without the flags, the installation, the code path and the limit of ports that the environment would give it: `ERL_AFLAGS`, …, `ERL_MAX_PORTS`."
    - Stopped: "starts the host without the flags" reads as complete. Whose flags comes four nouns later.
    - Rule: Old first.
    - Rewrite: "`ern` starts the host without what the environment would give it: the flags, the installation, the code path and the limit of ports, from `ERL_AFLAGS`, `ERL_FLAGS`, `ERL_ZFLAGS`, `ERL_OTP29_FLAGS`, `ERL_ROOTDIR`, `ERL_LIBS` and `ERL_MAX_PORTS`."

26. **`guide/deployment.md:118`**: "141 when its output, a pipe or a file, can no longer be written; and where that output is a terminal that has gone, the hangup signal itself, which a shell shows as 129."
    - Stopped: a second exit status hides inside the first one's bullet, in inverted order.
    - Rule: List; Order.
    - Rewrite as two bullets: "141 when its output, a pipe or a file, can no longer be written;" and "the hangup signal itself, which a shell shows as 129, when its output is a terminal that has gone."

27. **`guide/deployment.md:303`**: "Where a waiting process references a value the host lets go, as a shell lets go an input's values, the host collects that process then."
    - Stopped: "lets go an input's values" is inverted. "collects that process" first reads as the process being removed.
    - Rule: Order.
    - Rewrite: "Where a waiting process references a value that the host lets go, as a shell lets an input's values go, the host garbage-collects that process then."

28. **`guide/deployment.md:295`**, two sentences, and one at `guide/faq.md:111`.
    - (a) "`the peer b connected` is said by `ops` as the shell dials, and `b` says `the peer ops connected`."
      - Rule: Actor.
      - Rewrite: "`ops` says `the peer b connected` as the shell dials, and `b` says `the peer ops connected`."
    - (b) "At the prompt, a binding of the program has `b`'s value, as a function of the program called there runs on `b`."
      - Stopped: "as" first reads as "because".
      - Rule: no rule names it.
      - Rewrite: "At the prompt, a binding of the program has its value on `b`, just as a function of the program called there runs on `b`."
    - `faq.md:111` has the same "as": "So each node has its own bindings, as `Io.println` in a spawned function writes to the peer's terminal."
      - Rewrite: "So each node has its own bindings, just as `Io.println` in a spawned function writes to the peer's terminal."

29. **`README.md:55`**, two sentences.
    - (a) "A Gleam `Subject` lets this through."
      - Stopped: "this" reaches back over a reason clause.
      - Rule: Name again.
      - Rewrite: "A Gleam `Subject` lets the same mistake through."
    - (b) "`process.receive(subject, 1000)` compiles wherever a subject is in hand, and panics at run time where one process makes the subject with `process.new_subject()` and another receives from it."
      - Stopped: "where" is used for "when".
      - Rewrite: "… and panics at run time when one process made the subject with `process.new_subject()` and another process receives from it."

30. **`README.md:124`**: "Where a distribution's own packages hold an older release, OTP 29 is built from its source: download the source archive from erlang.org/downloads, unpack it, and run these commands in the directory it unpacks to:"
    - Stopped: after a paragraph about Ernest's releases, "an older release" reads as Ernest's. A passive then turns into commands.
    - Rule: Name again; Actor.
    - Rewrite: "Where a distribution's own packages hold an older OTP, build OTP 29 from its source: download the source archive from erlang.org/downloads, unpack it, and run these commands in the directory the archive unpacks to:"

31. **`README.md:122`**: "The archive holds the source, which `make` compiles with OTP 29, and a README that says where to begin."
    - Stopped: "and a README" first reads as also compiled.
    - Rule: One idea.
    - Rewrite: "The archive holds the source and a README that says where to begin. `make` compiles the source with OTP 29."

32. **`README.md:145`**, two sentences.
    - (a) "`ern config --peer-dir` lists the other node in the file of the node `--config-dir` names."
      - Rule: Order.
      - Rewrite: "… in the file of the node that `--config-dir` names."
    - (b) "`ern stop --config-dir` ends that node."
      - Stopped: "that node" could be the node `ern run` started or the node of the directory.
      - Rule: Name again.
      - Rewrite: "`ern stop --config-dir` ends the node started from the directory it names."

33. **`README.md:99`**: "Ernest is tested on Linux, where a node needs a kernel of 5.3 or later; on macOS the same steps are expected to work."
    - Stopped: "the same steps" points at steps not yet shown.
    - Rule: Name again; One idea.
    - Rewrite: "Ernest is tested on Linux, where a node needs a kernel of 5.3 or later. On macOS the steps below are expected to work."

34. **`guide/why.md:49`**: "A counter replaces its own code as any language with closures in messages does."
    - Stopped: the sentence compares a counter with a language.
    - Rule: Actor.
    - Rewrite: "A counter replaces its own code the way a process does in any language with closures in messages."

35. **`guide/deployment.md:83`**, two more sentences.
    - (a) "At its start a node computes the values of the program's top-level bindings, the named values a module declares outside any function, as any program does."
      - Rule: Order.
      - Rewrite: "At its start a node, as any program does, computes the values of the program's top-level bindings: the named values a module declares outside any function."
    - (b) "At its start the node reads every module of its *load path*: the directories it loads code from, which include the program's root and every directory beneath it."
      - Stopped: the gloss first reads as glossing "every module".
      - Rule: One idea.
      - Rewrite: "At its start the node reads every module on its *load path*. The load path is the directories the node loads code from, and it includes the program's root and every directory beneath it."

36. **`guide/deployment.md:244`**: "When a program spawns a function on a peer that lacks it, the peer asks for the definitions it lacks from the function's *reach*."
    - Stopped: it reads as asking the reach.
    - Rule: Order.
    - Rewrite: "… the peer asks for the definitions of the function's *reach* that the peer lacks."

37. **`guide/deployment.md:214`**, two sentences.
    - (a) "Where it does not, or is unreachable, the next is asked, and so on within the find's time."
      - Rule: Name again; Actor.
      - Rewrite: "Where that peer does not hold the service, or is unreachable, the find asks the next peer, and so on within the find's time."
    - (b) "A name not listed answers `Io.NotListed` without asking anyone."
      - Stopped: a name does not answer.
      - Rule: Actor.
      - Rewrite: "A find of a name not listed answers `Io.NotListed` without asking any peer."

38. **`guide/deployment.md:192`**, two sentences.
    - (a) "The node says the loss once the host has closed the connection."
      - Rule: Verb.
      - Rewrite: "The node says that the peer was lost once the host has closed the connection."
    - (b) "The host closes the connection at once, unless the node had sent the silent peer more than the connection took."
      - Stopped: "more than the connection took" leaves out more of what.
      - Rule: Name again.
      - Rewrite: "… more data than the connection took in."

39. **`guide/deployment.md:196`**: "The program sees the loss as this node handles it."
    - Stopped: it says nothing the next sentences do not.
    - Rule: Voice.
    - Rewrite: "This node shows the loss to the program as follows."

40. **`guide/deployment.md:344`**: "The node keeps the code for its life (section 4.2), and a restart from the old build is the old build again."
    - Rule: Actor.
    - Rewrite: "… and a node restarted from the old build runs the old build again."

41. **`guide/deployment.md:367`**, two sentences.
    - (a) "Then the tool spawns on each peer a process that moves the peer's counters and tells the tool how many, and the tool writes one line a peer."
      - Rule: Order.
      - Rewrite: "Then the tool spawns a process on each peer. The process moves the peer's counters and tells the tool how many, and the tool writes one line for each peer."
    - (b) "For a peer the tool could not start on, it writes a line with the failure, `c: unreachable`."
      - Stopped: start what?
      - Rule: Name again.
      - Rewrite: "For a peer where the tool could not start that process, the tool writes a line with the failure, `c: unreachable`."

42. **`guide/deployment.md:100` and `:398`**.
    - Line 100: "The node refuses a reload that finds `listen` or the key changed, or what a start refuses, such as a file's mode."
    - Line 398: "The directory breaks a rule, such as a file's mode, or changes `listen` or the key in `private-key.pem`."
    - Stopped: a mode is given as an example of a rule, and of what a start refuses.
    - Rule: Name again, by exactly what was meant.
    - Rewrite of line 100: "The node refuses a reload that finds `listen` or the key changed, or that finds anything a start refuses, such as a file's wrong mode."
    - Rewrite of line 398: "The directory breaks a rule, such as the rule on a file's mode, or changes …"

43. **`guide/deployment.md:120`**, two sentences.
    - (a) "It also holds the host's reports, in the host's words, of a module whose `on_load` function failed and of a module file the host refuses (report §11)."
      - Rule: Order.
      - Rewrite: "It also holds, in the host's words, the host's reports of a module whose `on_load` function failed and of a module file the host refuses (report §11)."
    - (b) "Lines a server writes with `Io.log` begin with their time where the node's do."
      - Rule: Name again.
      - Rewrite: "… begin with their time wherever the node's own lines do."

44. **`guide/deployment.md:43`**, two sentences.
    - (a) "The address is that of one interface, or `0.0.0.0` for every IPv4 interface, or `::` for every IPv6 interface."
      - Rule: Name again (`writing.md` bans "that of").
      - Rewrite: "The address is the address of one interface, or …"
    - (b) "At every start the node says on standard error the address and the port it listens on, `listening on 127.0.0.1:51204`."
      - Rule: Order.
      - Rewrite: "At every start the node says the address and the port it listens on, on standard error: `listening on 127.0.0.1:51204`."

45. **`guide/deployment.md:146`**: "The unit's 90 seconds are above the time a silent peer held the end in a measurement (section 2.3)."
    - Rule: Verb.
    - Rewrite: "The unit's 90 seconds are above the time a silent peer was measured to hold the end (section 2.3)."

46. **`guide/deployment.md:232`**, two sentences.
    - (a) "For `memory` the milliseconds make a whole number of minutes, and `cpu` takes no parameter (report §12.5)."
      - Rule: One idea.
      - Rewrite: "For `memory`, the milliseconds of `check-interval` make a whole number of minutes. `cpu` takes no parameter (report §12.5)."
    - (b) "A program reads the monitors through the `Utilization` library (report Appendix G.4), and they change nothing of section 3.2's number."
      - Rule: Name again; One possessive.
      - Rewrite: "… (report Appendix G.4). The monitors do not change the number of section 3.2."

47. **`guide/deployment.md:11`**: "It teaches what happens at the machine: the directories, the commands, the lines a node and its commands write, and the move each line asks for, what the operator does about it."
    - Stopped: a trailing gloss with its own "it".
    - Rule: Name again.
    - Rewrite: "… and the move each line asks the operator to make."

48. **`guide/deployment.md:89` and `:198`**.
    - Line 89: "A program reaches for a peer by a send, a call, a find, a spawn, a compute or an ask of its utilization (section 3.2)."
    - Line 198: "A lost peer stays lost until an operation reaches for it, a send, a find, a spawn, a compute or an ask of its utilization (section 3.2), or until it dials in."
    - Stopped: "an ask" turns a verb into a noun. In line 198 the list also splits the two "until"s.
    - Rule: Verb; Order.
    - Rewrite of line 89: "A program reaches for a peer by a send, a call, a find, a spawn or a compute, or by asking the peer for its utilization (section 3.2)."
    - Rewrite of line 198: "A lost peer stays lost until it dials in, or until an operation reaches for it: a send, a find, a spawn, a compute, or a request for the peer's utilization (section 3.2)."

49. **`guide/deployment.md:102`**: "Last it tells each connected peer that it ends and waits for each answer, so that the peer says `ended` and not `lost`, and then it exits."
    - Rule: One idea.
    - Rewrite: "Last it tells each connected peer that it ends, and waits for each peer to answer, so that the peer says `ended` and not `lost`. Then the node exits."

50. **`guide/deployment.md:108`**: "Its process is the runtime's, named `beam.smp`, and `pgrep -f counter.erc` finds it by its program." The sentence after it reads "The termination signal ends it as it ends any node."
    - Rule: One possessive; Name again.
    - Rewrite: "The run is one process of the runtime, named `beam.smp`, and `pgrep -f counter.erc` finds that process by its program. The termination signal ends the run as the signal ends any node."

51. **`guide/deployment.md:375`**: "Among them are the lines a node writes as it ends, and the lines for a frame it cannot read and for a dial refused for its family."
    - Rule: Order; Name again.
    - Rewrite: "Those sections also name the lines a node writes as it ends, and the lines for a frame it cannot read and for a dial refused for its address family."

52. **`guide/deployment.md:415`**: "The compute faulted there, and its caller here faulted with the compute's cause, the trace that crossed beneath that cause, and the caller's frame last."
    - Rule: One idea.
    - Rewrite: "The compute faulted there, and its caller here faulted with the compute's cause. Beneath that cause come the trace that crossed and, last, the caller's frame."

53. **`guide/deployment.md:401`**: "This node's load path holds a file of the module that its host refuses to load, such as one a newer release of OTP compiled, or a damaged one; the host's report beside the line gives the reason."
    - Rule: Name again.
    - Rewrite: "… such as a file that a newer release of OTP compiled, or a damaged file. The host's report beside the line gives the reason."

54. **`guide/deployment.md:254`**: "An input typed at an attached prompt makes a unit, which the node lets go as section 5 says, but what the unit added to the host's counts stays."
    - Rule: One idea.
    - Rewrite: "… as section 5 says. What the unit added to the host's counts stays."

55. **`guide/deployment.md:178`**: "Connections are not transitive: that `a` knows `b` and `b` knows `c` does not connect `a` and `c`, and each pair lists each other."
    - Rule: Order.
    - Rewrite: "Connections are not transitive: where `a` knows `b` and `b` knows `c`, `a` and `c` are not connected, and the two nodes of each pair list each other."

56. **`guide/deployment.md:182`**: "A build of `ern` that is no release stands on the floor of its own code's digest, so two development builds connect only where they are the same build."
    - Rule: One possessive.
    - Rewrite: "… stands on the floor of the digest of its own code, so …"

57. **`guide/deployment.md:226`**: "Where a program places work by its own rule, the language guide's §8.1 shows such a rule written over `Peer.utilizations()`."
    - Stopped: the condition does not limit what the guide shows.
    - Rule: Actor.
    - Rewrite: "The language guide's §8.1 shows a program's own rule for placing work, written over `Peer.utilizations()`."

58. **`guide/deployment.md:488`**: "On its new loop that counter says each increment message it takes, an `Inc`, as `inc 3`."
    - Rule: Order.
    - Rewrite: "On its new loop that counter says each increment message it takes, an `Inc`, in a line such as `inc 3`."

59. **`guide/deployment.md:419`**: "Three nodes on one machine, a counter served on two of them and a tool that moves both to new code while they run."
    - Stopped: there is no verb.
    - Rule: Actor.
    - Rewrite: "This section runs three nodes on one machine, a counter served on two of them and a tool that moves both counters to new code while they run."

60. **`guide/deployment.md:506`**: "A `refused` line at the first connection is a key or a floor: see section 7's `refused` rows." The next sentence, "is a binding or a host module the peer lacks", has the same form.
    - Rule: Actor.
    - Rewrite: "A `refused` line at the first connection comes from a key or a floor: …", and "comes from a binding or a host module the peer lacks".

61. **`guide/faq.md:13` and `guide/why.md:5`**.
    - faq line 13: "The types are the same, Hindley-Milner as in ML, which Gleam made ordinary on the Erlang runtime."
    - why line 5: "the types of ML, which Gleam made ordinary on the Erlang runtime;"
    - Stopped: "which" first attaches to ML.
    - Rule: Name again.
    - Rewrite of faq line 13: "The types are the same: Hindley-Milner as in ML, the types that Gleam made ordinary on the Erlang runtime."
    - Rewrite of why line 5: "ML's types, which Gleam made ordinary on the Erlang runtime;"
    - Also faq line 13, "Every other form of Gleam's was weighed …". Rule: One possessive. Rewrite: "Every other form in Gleam was weighed …".

62. **`guide/faq.md:17`**, two sentences.
    - (a) "What Gleam has and Ernest lacks includes a JavaScript target, a package manager, `gleam add` with hex behind it (the question on packages, below), labeled arguments and `use`."
      - Rule: Actor.
      - Rewrite: "Ernest lacks some things that Gleam has, among them a JavaScript target, …"
    - (b) "Nor does Ernest have a `Name` that a process registers under and a later process takes over, a pattern on a string's prefix, `"inc " <> rest`, or a language server."
      - Stopped: the example reads as a fourth item.
      - Rule: Gloss; List.
      - Rewrite: "… a pattern on a string's prefix such as `"inc " <> rest`, or a language server."

63. **`guide/faq.md:23`**: "Left behind are Unison's concurrency, its abilities, its exceptions and its codebase manager: Ernest takes Erlang's processes whole and keeps modules and files."
    - Rule: Order.
    - Rewrite: "Ernest left behind Unison's concurrency, its abilities, its exceptions and its codebase manager: Ernest takes Erlang's processes whole and keeps modules and files."

64. **`guide/faq.md:47`**: "If a full mailbox held back a sender, a caller's full mailbox would hold back the sender of the reply the caller waits on, and both would wait for good."
    - Rule: One possessive.
    - Rewrite: "If a full mailbox held back a sender, a caller whose mailbox is full would hold back the process that sends the reply the caller waits on, and both would wait for good."

65. **`guide/faq.md:79`**: "A `Reply` is answered once: the compiler sees no error in a second answer, which is dropped at run time, and the caller keeps the first (report §6.6)."
    - Rule: One idea.
    - Rewrite: "A `Reply` takes one answer. The compiler sees no error in a second answer. The second answer is dropped at run time, and the caller keeps the first (report §6.6)."

66. **`guide/faq.md:35`**: "A child joins the group when it starts, so there is no `simple_one_for_one`, and a child is killed, not asked to stop, so there is no shutdown timeout."
    - Rule: One idea.
    - Rewrite: split after `simple_one_for_one`, giving "… so there is no `simple_one_for_one`. A child is killed, not asked to stop, so there is no shutdown timeout."

67. **`guide/faq.md:37`**: "So a process that such a message moved, under `restarting` or under a `Supervisor`, is back on its old loop at its next restart (the deployment guide's §6.3)."
    - Rule: Order.
    - Rewrite: "So a process moved by such a message, under `restarting` or under a `Supervisor`, is back on its old loop at its next restart (the deployment guide's §6.3)."

68. **`guide/faq.md:83`**: "The deadline bounds the wait for the answer and nothing before that wait: a request that waits to be sent to a peer holds the call past the deadline (the guide's §8.2)."
    - Stopped: "the answer and nothing" first reads as one pair.
    - Rule: Order.
    - Rewrite: "The deadline bounds only the wait for the answer, not what comes before that wait: …"

69. **`guide/faq.md:107`**: "A service's protocol evolves the same way."
    - Stopped: the sentence before is about Erlang's module names.
    - Rule: Name again.
    - Rewrite: "A service's protocol evolves as a definition does, by its hash."

70. **`guide/why.md:135` and `tour/README.md:72`**.
    - why line 135: "`Address.call` waits for the answer at most 1000 milliseconds: `None` is an answer that did not come."
    - tour line 72: "A `None` would be an answer that did not come (the guide's §4.5)."
    - Stopped: "an answer that did not come" contradicts itself.
    - Rule: no rule names it; nearest Voice.
    - Rewrite of why line 135: "…: `None` says that no answer came." This is how `faq.md:83` puts it.
    - Rewrite of tour line 72: "A `None` would say that no answer came (the guide's §4.5)."

71. **`guide/why.md:25`**: "A peer that lacks the function is sent the definition before the process starts, with each definition the function references that the peer lacks."
    - Rule: Order.
    - Rewrite: "… together with each definition that the function references and the peer lacks."

72. **`guide/why.md:204`**: "A peer finds a service's address by that name and the hash of its message type, so two programs built apart agree on what passes between them, or the find answers `Io.OtherType`."
    - Rule: One idea.
    - Rewrite: "A peer finds a service's address by that name and the hash of its message type. So two programs built apart either agree on what passes between them, or the find answers `Io.OtherType`."

73. **`guide/why.md:206`**: "A node that only dials, a laptop behind a router, lists no `listen` (report Appendix C)."
    - Rule: Gloss (keep "such as").
    - Rewrite: "A node that only dials, such as a laptop behind a router, lists no `listen` (report Appendix C)."

74. **`guide/why.md:397`**: "The session shows the requirement's two differences from a type class's constraint (report §4.9)."
    - Rule: One possessive.
    - Rewrite: "The session shows the two ways a requirement differs from the constraint of a type class (report §4.9)."

75. **`tour/README.md:375`**: "It is killed."
    - Stopped: the sentence before names both `far` and the process.
    - Rule: Name again.
    - Rewrite: "That process is killed."

76. **`tour/README.md:544`**: "After `let below = 200000`, `Peer.computeAnywhere(fn() = Counter.primes(below), 5000)` answers `Left(Io.NotLoaded("the binding $Session1.below has no value here"))`, and the peer that drew it says so on its terminal too."
    - Rule: Name again.
    - Rewrite: "… and the peer that the compute fell on says so on its terminal too."

77. **`tour/README.md:661`**: "The send answers `"ok"` and is dropped, and the request ends at once with no one to answer it."
    - Stopped: the message is dropped, not the send.
    - Rule: Name again.
    - Rewrite: "The `inc` answers `"ok"` and its message is dropped, and the `report` call ends at once with no one to answer it."

78. **`tour/README.md:290`**: "In `tour/5/`, `apply` grows a key, as in `inc apples 2` and `get apples`, and it grows a `report`."
    - Stopped: "grows a key".
    - Rule: no rule names it; nearest Voice.
    - Rewrite: "In `tour/5/`, `apply` gains a key, as in `inc apples 2` and `get apples`, and gains a `report`."

79. **`tour/README.md:587`**: "`Code.running` is a *primitive*, an operation beneath what Ernest writes."
    - Stopped: "beneath what Ernest writes" is vague.
    - Rule: Voice.
    - Rewrite, on my reading of the sentence: "`Code.running` is a *primitive*, an operation that no Ernest code can write."

80. **`README.md:97`**: "To try Ernest before installing anything, the front page of ernest-lang.org runs a shell in the browser."
    - Stopped: the purpose clause dangles; the front page is not the one trying Ernest.
    - Rule: Actor.
    - Rewrite: "The front page of ernest-lang.org runs a shell in the browser, where you can try Ernest before installing anything."

81. **`README.md:132`**: "A version manager such as kerl is the other way."
    - Rule: Name again.
    - Rewrite: "A version manager such as kerl is the other way to get OTP 29."

82. **`README.md:143`**: "Without installing, the checkout's `bin/ern` runs in place."
    - Stopped: the opening dangles, and two sentences earlier the same thing is called "a clone".
    - Rule: Actor.
    - Rewrite: "A clone's `bin/ern` runs in place, with nothing installed."

83. **`site/projects.md:8`**: "A typed library of matrices over matrix, the matrix library for Erlang: a matrix's type names its two dimensions and element kind, so the compiler refuses a product of matrices that do not fit."
    - Stopped: "matrices over matrix" reads as a typo until the gloss.
    - Rule: no rule names it.
    - Rewrite: "A typed library of matrices over `matrix`, the matrix library for Erlang: …"

#### Forms that recur
- "Another X than Y gives": items 4, 5, 6.
- A verb turned into a noun: "says the removal", "says the loss" and "an ask of": items 13, 38, 48.
- A possessive standing alone for a noun: "the node's do", "the runtime's" and "of Gleam's": items 43, 50, 61.
- "The node an attached shell starts from": `deployment.md:168` and `:224`.
- "as" meaning "just as": item 28.
- "answers" meaning "returns", which stops the reader only beside the function `answer`: item 12.

#### Kept for a reason a later rule removed
I found none in my pages, reading for clarity.

#### What I read and what I did not
- **Read:** I read whole, in reading order, every changed paragraph of `README.md`, `guide/README.md` (only line 3 changed), `guide/why.md`, `guide/faq.md`, `tour/README.md` and `guide/deployment.md`. That includes the changed rows of the table in §7. I also read the one changed sentence in `site/templates/home.html`, and `site/example.md`, `site/projects.md` and `site/unrunnable.md`. I started from `lengths.txt` and `guides.diff`, checked each quoted fragment against the clone with `/usr/bin/grep -F`, and counted the words of the longest sentences with `wc -w`.
- **Not read:** `guide/language.md` (another reader's), the paragraphs that did not change, the report, the log, the plan, the code, and every other reader's brief or list.
- **Not run:** no program and no `make`; clarity marks need no demonstration. I started no node or process, so nothing was left to stop.
- **Left out:** as the brief says, I left out the possible errors of fact I passed and did not check them. I can list them if you want.

### Reader F2: the language guide, `guide/language.md` at eef1ef4e


I read every paragraph of the guide that changed since v0.13.0 (517 changed lines), whole and in order, against `docs/writing.md`. I marked 101 places where I had to read a sentence twice. Before handing in, I checked mechanically that every quoted sentence appears word for word on the line cited, and that every cited line is one that changed. No sentence in the changed prose is over 35 words, so every mark is about structure, not length. Clarity has no program to show it, so field 4 is left out except in item 38. All lines are in `guide/language.md`.

#### Matters of clarity

The marks are ordered with misreadings first: sentences where the wrong subject or the wrong parse is the natural one. After those come sentences that parse only on a second pass, then sentences holding more than one idea, and last one piece of filler.

**A. The natural reading is wrong**

1. **:287**: "Top-level bindings whose initializers are not constants are evaluated before `main`, in the order their references need, and otherwise in the order the module declares them."
   - What stopped me: "otherwise" reads as "bindings whose initializers are constants", and the next paragraph says those are not evaluated at all.
   - Rule: Name the thing again rather than point back to it.
   - Rewrite: "Top-level bindings whose initializers are not constants are evaluated before `main`, in the order their references need. Where the references give no order, they are evaluated in the order the module declares them."

2. **:1573**: "Two processes that read one socket each get the part of the input that answers their own read."
   - What stopped me: "read one socket each" parses as one socket apiece.
   - Rule: Keep normal word order.
   - Rewrite: "Where two processes read one socket, each gets the part of the input that answers its own read."

3. **:561**: "`List.tryMap(xs, f)`, `List.tryFold(xs, acc, f)` and `List.tryForEach(xs, f)` run a step that can fail over every element of a list, and stop at the first `Left`."
   - What stopped me: "fail over" reads as one verb.
   - Rule: Keep normal word order.
   - Rewrite: "… apply a step that can fail to every element of a list, and stop at the first `Left`."

4. **:1986**: "Its restart is not a fault, so `ern run` reports only the fault of `visits`."
   - What stopped me: "Its" points to the sentence before, which is about a sibling that is never restarted.
   - Rule: Name the thing again.
   - Rewrite: "A sibling's restart is not a fault, so `ern run` reports only the fault of `visits`."

5. **:1343**: "A `Process` is its identity. `Process.fromAddress(a)` gives it for an address `a`, a `Down` carries it, `Process.live()` lists them, and `monitor`, `kill`, `Process.status` and `Tcp.give` (§8.8) take one (report §6.5)."
   - What stopped me: "its" can be the address of the sentence before, and "it, it, them, one" all hang on it.
   - Rule: Name the thing again.
   - Rewrite: "A `Process` is the identity of a process. `Process.fromAddress(a)` gives the `Process` behind an address `a`, a `Down` carries a `Process`, `Process.live()` lists them, and … take one (report §6.5)."

6. **:2503**: "Beyond its node's Ernest code, a program reaches peers over the network, foreign code on the same node, any host by bytes over TCP (§8.7, §8.8), and the host's own programs (§8.9)."
   - What stopped me: "host" means a machine the first time and the Erlang runtime with its operating system (§5.4) the second time, in one sentence.
   - Rules: Name the thing again, by exactly what the pointer meant; One possessive to a phrase.
   - Rewrite: "Beyond the Ernest code of its node, a program reaches peers over the network, foreign code on the same node, any machine by bytes over TCP (§8.7, §8.8), and the host's own programs (§8.9)."

7. **:2683**: "With two peers the draw takes both each time, and a burst between two tellings goes to the peer less busy at the first of the two."
   - What stopped me: "the two" can be the two peers.
   - Rule: Name the thing again.
   - Rewrite: "… goes to the peer that was less busy at the first of those tellings."

8. **:73**: "Its last argument, `1000`, is how many milliseconds it may take, after which it answers `Left(Io.Timeout)`." The same pattern is at **:3372**: "`Os.run`'s last argument, `5000`, is how many milliseconds the program may take, after which it kills the program and answers `Left(Io.Timeout)`."
   - What stopped me: the nearest noun for the last "it" is the argument.
   - Rule: Name the thing again.
   - Rewrites:
     - :73: "Its last argument, `1000`, is how many milliseconds the write may take; after that, `Fs.write` answers `Left(Io.Timeout)`."
     - :3372: "The last argument of `Os.run`, `5000`, is how many milliseconds the program may take; after that, `Os.run` kills the program and answers `Left(Io.Timeout)`."

9. **:128**: "Each input is checked and run when it is entered, after any input still running."
   - What stopped me: the sentence gives two times for one event.
   - Rule: One idea to a sentence.
   - Rewrite: "Each input is checked and run when it is entered, or, where an input is still running, once every input still running has finished."

10. **:3356**: "What the host still holds 5 seconds after the close, or after it last gave the kernel any bytes, is dropped, and the connection is reset."
    - What stopped me: it is unclear whether "or after" means 5 seconds after that too.
    - Rules: One idea to a sentence; Name the thing again.
    - Rewrite, if 5 seconds is meant both times: "The host drops what it still holds 5 seconds after the close, or 5 seconds after it last gave the kernel any bytes, and resets the connection." If not, the author must say which.

11. **:1152**: "A receiver whose credit stays at nothing has stalled, and the sender skips it or drops it, as its protocol says. Either way, no more than its window waits in its mailbox."
    - What stopped me: the sentence before ends on the sender, so "its" reads as the sender's.
    - Rule: Name the thing again.
    - Rewrite of the second sentence: "Either way, no more than the window of the stalled receiver waits in the receiver's mailbox."

12. **:2585**: "Whatever the function's module holds, a binding the function does not reach never keeps it from a peer (report §8.7)."
    - What stopped me: "it" can be the module or the function, and "keeps from a peer" does not say from what.
    - Rule: Name the thing again.
    - Rewrite: "… never keeps the function from running on a peer (report §8.7)."

13. **:1538**: "- the target, where the function is applied as the message arrives and the target is on the node that made the address, as in a wrap they belong to the recipient;"
    - What stopped me: the tail is a second claim with its own subject, hung on "as".
    - Rule: One idea to a sentence.
    - Rewrite: "- the target, where the function is applied as the message arrives and the target is on the node that made the address (in a wrap, too, they belong to the recipient);"

14. **:1541**: "**Whatever arrives later is delivered so too.**" and "`Terminal.subscribe(wrap)` puts every key pressed and every resize in it."
    - What stopped me: "so" points to a wrap, which the paragraph names only after the heading. "in it" is the caller's mailbox, a sentence back.
    - Rules: Name the thing again; A heading says what its section holds.
    - Rewrites: "**Whatever arrives later is delivered through a wrap too.**" and "… every resize in the caller's mailbox."

15. **:3691**: "The spawn names the service's binding instead, and on `foo` that binding is `foo`'s own:"
    - What stopped me: no spawn has been mentioned in the answer yet.
    - Rule: Name the thing again.
    - Rewrite: "A spawn on `foo` names the service's binding instead, and on `foo` that binding is `foo`'s own:"

16. **:3651**: "A spawn or a compute names its function by hash and carries to the peer the definitions it lacks (§8.1, §8.3)."
    - What stopped me: "it" can be the spawn.
    - Rule: Name the thing again.
    - Rewrite: "… carries to the peer the definitions the peer lacks (§8.1, §8.3)."

17. **:2532**: "A peer has a public key, a network address and a name, which the program uses."
    - What stopped me: "which" can be the name alone or all three.
    - Rule: Name the thing again.
    - Rewrite: "A peer has a public key, a network address and a name, and the program uses the name."

18. **:1543**: "A message that needs no value is made by a lambda that ignores it, `Clock.alarm(100, fn(_) = Refresh)` for a constructor `Refresh` without fields."
    - What stopped me: "it" reads as the message.
    - Rule: Name the thing again.
    - Rewrite: "… made by a lambda that ignores its argument, …"

19. **:938**: "Any function can call it, and so can an initializer."
    - What stopped me: "it" is `Clock.sleep`, two sentences back, past "the function".
    - Rule: Name the thing again.
    - Rewrite: "Any function can call `Clock.sleep`, and so can an initializer."

20. **:1992**: "That child's fault is reported `faulted, restarted` as the others are, though the child runs nothing more."
    - What stopped me: the sentence before names no child, only "the next fault".
    - Rule: Name the thing again.
    - Rewrite: "The fault of the child that made the supervisor give up is reported `faulted, restarted` as the others are, though that child runs nothing more."

21. **:969**: "Otherwise the caller's cause says how the callee ended:"
    - What stopped me: a caller has no cause. What is meant is the cause of the caller's fault.
    - Rule: Name the thing again.
    - Rewrite: "Otherwise the cause of the caller's fault says how the callee ended:"

22. **:593**: "The entry in Appendix E says what a type does not say: `List.sort` is stable, and `Map.toList` has no order. In the shell, `:doc List.sort` prints it." Also on the same line: "`:browse` alone lists the names it takes, one to a line: the modules in scope, `Prelude` and `Address`."
    - What stopped me: it is unclear which entry is meant, and what "it" is. "the names it takes" are the arguments `:browse` accepts.
    - Rule: Name the thing again.
    - Rewrites: "A function's entry in report Appendix E says what its type does not: … In the shell, `:doc List.sort` prints that entry." and "`:browse` alone lists, one to a line, the names `:browse` takes: …"

23. **:2903**: "`Io.log` writes a line to standard error as `Io.printlnError` does, with the time first where the job's lines carry a time." The same phrase is at **:3639**: "…which puts the time first where the job's lines carry a time (§8.2)."
    - What stopped me: no job is in view, so a reader must recall §1 and §6.3.
    - Rule: Name the thing again.
    - Rewrite: "… with the time first where the lines that the `ern` job writes on standard error carry a time."

24. **:2075**: "…is not taken: a program's module of that name hides the library…" Also at **:587**: "A program words an `Io.Error` with `Io.errorText`…" and "A program may instead word the cases it cares about…"
    - What stopped me: "not taken" reads as "free to use" or "unused", and "words" read as a noun the first time. No rule of writing.md names a word used in a rare sense; I mark these because they stopped me.
    - Rewrites: "is not reserved"; "A program turns an `Io.Error` into text with `Io.errorText`…"; "A program may instead write its own text for the cases it cares about…"

25. **:482**: "The same works in `receive`, the `match` over a process's messages (§4.1)."
    - What stopped me: "the same" could be or-patterns, the guard in `step`, or the whole match.
    - Rule: Name the thing again.
    - Rewrite: "Patterns joined by `or` work in `receive` too, the `match` over a process's messages (§4.1)."

26. **:761**: "Written out, it is `fn apply(f : (a) -> b receiving e, x : a) : b receiving e = f(x)`."
    - What stopped me: the nearest antecedent is "a printed type".
    - Rule: Name the thing again.
    - Rewrite: "With its types written out, `apply` is `fn apply(…) … = f(x)`."

27. **:847**: "The exception is a function that calls `self` and keeps the address to itself, which receives nothing where all three of these hold (report §3.9):"
    - What stopped me: it does not say which rule this is the exception to. "which" attaches to "itself", and "these" points forward.
    - Rule: Name the thing again.
    - Rewrite: "A function that calls `self` and keeps the address to itself is an exception: it receives nothing where all three of the following hold (report §3.9):"

28. **:940**: "A printed type marks such a variable `+`, `receiving e+`, where no `Address` in the type shows it already (report §3.9)."
    - What stopped me: "shows it" does not say what is shown.
    - Rule: Name the thing again.
    - Rewrite: "… marks such a variable with `+`, as in `receiving e+`, unless an `Address` in the type already shows that the variable is a mailbox type (report §3.9)."

29. **:1337**: "…the program would have ended before the two had played…" and **:1339**: "Between two senders there is no order, so a program that needs one sends both from one process."
    - What stopped me: "both" names messages the sentence never mentions.
    - Rule: Name the thing again.
    - Rewrites: "… before ping and pong had played …" and "Messages from two senders have no order between them, so a program that needs an order sends both messages from one process."

30. **:1366**: "`demonitor(child)` ends every watch the caller holds on `child`; a `Down` already in its mailbox stays, and none comes after (report §6.9)." and "A guard on that value in the watcher's `receive` tells a `Down` of the old watch from a `Down` of the new one."
    - What stopped me: there are three ideas in the first sentence, and "that value" could be the wrap, `d` or `round`.
    - Rules: One idea to a sentence; Name the thing again.
    - Rewrites: "`demonitor(child)` ends every watch the caller holds on `child`. A `Down` already in the caller's mailbox stays there, and no `Down` comes after (report §6.9)." and "A guard on `round` in the watcher's `receive` tells …"

31. **:1407**: "They are for seeing what runs; a program is still written with the addresses it was given."
    - What stopped me: "They" points back over three sentences.
    - Rule: Name the thing again.
    - Rewrite: "`Process.live`, `Process.status` and `Process.subscribeFaults` are for seeing what runs; …"

32. **:2085**: "A module may declare its own `Unknown`, which then means its own throughout the module; `Prelude.Unknown` still names the prelude's."
    - Rule: Name the thing again.
    - Rewrite: "A module may declare its own `Unknown`, and `Unknown` then means the module's declaration throughout the module; `Prelude.Unknown` still names the prelude's `Unknown`."

33. **:2325**: "`Io.show`'s own type says so, `(a) -> String needs a.show`."
    - What stopped me: "says so" does not say what it says.
    - Rule: Name the thing again.
    - Rewrite: "The type of `Io.show` itself declares the requirement: `(a) -> String needs a.show`."

34. **:2907**: "Where a new build changes the shape, the program's own code reads the old one."
    - Rule: Name the thing again.
    - Rewrite: "Where a new build changes the shape of that state, the program's own code reads the old shape."

35. **:3068**: "Each is ended by `kill`. It is moved by a message of its own type, as above, only where the program kept an address of that type, since a `Process` takes no message."
    - Rule: Name the thing again.
    - Rewrite: "Each such process is ended by `kill`. A process of this kind is moved by a message of its own type, as above, only where …"

36. **:3679**: "As written, pong prints before it answers, and `Io.println` returns once standard output has taken the line (report §12.1), so ping, which waits for the answer, cannot print its next line first." and "The two are two senders to standard output: the call ordered them, and once it has returned, nothing does."
    - Rules: One idea to a sentence; Name the thing again.
    - Rewrites: "As written, pong prints before it answers. `Io.println` returns once standard output has taken the line (report §12.1), so ping, which waits for the answer, cannot print its next line first." and "Ping and pong are two senders to standard output: the call ordered them, and once the call has returned, nothing does."

37. **:2863**: "…the store is stopped from the desk's terminal and started again in its own, and the desk runs again."
    - What stopped me: "its own" follows "the desk's terminal".
    - Rule: Name the thing again.
    - Rewrite: "… and started again in the store's terminal, …"

38. **:321**: "A name for a type that is long to write is an alias, `type alias Counts = Map(String, Int)`: …" and "The error's help line writes both forms (report §3.1, §3.12)."
    - What stopped me: the term being defined comes last, after a long subject, and "both forms" does not say which forms.
    - Rules: Old information comes first; Name the thing again.
    - Shown: `ern build` of `type Word = String` printed `help: a name for String is written `type alias Word = String`, and a new type that holds one `type Word = Word(String)``.
    - Rewrites: "An alias names a type that is long to write, `type alias Counts = Map(String, Int)`: …" and "The help line of the error writes the alias form and the wrapper form (report §3.1, §3.12)."

39. **:420**: "`Int`, `Float`, `String`, `Char` and `Bool` have one, `false` before `true`. `Optional` and `Either` have one where their element types do, …" and "…a shorter list comes before a longer list it begins."
    - Rules: Name the thing again; Keep normal word order.
    - Rewrites: "… have an order, with `false` before `true`. `Optional` and `Either` have an order where …" and "… a shorter list comes before a longer list that begins with it."

40. **:359**: "`stats.indexed = 1` is `stats = Stats(..pool.stats, indexed = 1)`, the path written once."
    - What stopped me: "the path written once" hangs off the sentence like a third item.
    - Rule: One idea to a sentence.
    - Rewrite: "`stats.indexed = 1` stands for `stats = Stats(..pool.stats, indexed = 1)`, with the path written once."

41. **:588**: "A wait with no end in view has a form without a time, which says so in its name: …"
    - Rule: Name the thing again.
    - Rewrite: "… has a form without a timeout, whose name says it has none: …"

42. **:590**: "…`Io.write` and their standard-error forms, and those of `Terminal`."
    - Rule: Name the thing again, which also says to avoid "that of".
    - Rewrite: "… and the functions of `Terminal` that wait on those streams."

43. **:157**: "The shell's command line is its own, and in the shell `Os.arguments` is the empty list."
    - Rule: Name the thing again.
    - Rewrite: "The words on the `ern shell` line belong to the shell, and in the shell `Os.arguments` is the empty list."

44. **:2268**: "…the call in `sorted` writes nothing for it: `sorted`'s own requirement supplies it."
    - Rule: Name the thing again.
    - Rewrite: "… writes nothing for that requirement: the requirement `sorted` declares supplies it."

45. **:550**: "At the prompt, the inputs that follow stand for the rest of the block."
    - What stopped me: it does not say what the inputs follow.
    - Rule: Old information comes first.
    - Rewrite: "At the prompt, the inputs that follow a `let p <- e` stand for the rest of its block."

**B. Parses only on a second pass**

46. **:3413**: "The deployment guide's §5 shows an operator's use of it."
    - Rules: Keep the verb a verb; Name the thing again.
    - Rewrite: "§5 of the deployment guide shows how an operator uses an attached shell."

47. **:3436**: "…depends on an interface the change changed, or whose code references a definition the change changed."
    - Rule: Keep the verb a verb.
    - Rewrite: "… depends on a changed interface, or whose code references a changed definition."

48. **:1773**: "A fault in a function applied on a message's way is the fault of the process the message is for."
    - Rules: Keep the verb a verb; One possessive to a phrase.
    - Rewrite: "A fault in a function applied to a message on its way is …"

49. **:2087**: "`ern doc` renders the module as a page, and the shell's `:doc` shows one declaration's section of that page, or the head of a module, rendered for the terminal."
    - Rules: One possessive to a phrase; One idea to a sentence.
    - Rewrite: "`ern doc` renders the module as a page. The shell's `:doc` shows the section of that page for one declaration, or the head of a module, rendered for the terminal."

50. **:93**: "The first refusal above shows Why Ernest's claim *The mailbox in the function's type* at work."
    - Rule: One possessive to a phrase.
    - Rewrite: "The first refusal above shows *The mailbox in the function's type*, a claim of Why Ernest, at work."

51. **:843**: "…while more than 1 MB is queued for that node, the send's own message counted (§8.2)."
    - Rule: Keep normal word order.
    - Rewrite: "… for that node, counting the message being sent (§8.2)."

52. **:859**: "`spawn`'s type ties its function to the address it returns: …"
    - Rules: One possessive to a phrase; Name the thing again.
    - Rewrite: "The type of `spawn` ties the function it runs to the address it returns: …"

53. **:916**: "A server that cannot answer yet keeps the reply until it can, like any other value: … The queue of §4.5 keeps its waiting callers' replies in a list."
    - What stopped me: "like any other value" attaches to the server.
    - Rules: Keep normal word order; One possessive to a phrase.
    - Rewrites: "… keeps the reply until it can, as it keeps any other value: …" and "The queue of §4.5 keeps the replies of its waiting callers in a list."

54. **:1368**: "`wrap` is the monitor's *wrap*, the function that makes the watcher's message from the runtime's `Down`: in ping-pong, `PongDone` is a constructor of `MainMsg` that carries one."
    - Rules: One possessive to a phrase; Name the thing again.
    - Rewrite: "`wrap` is the *wrap* of the monitor: the function that makes the watcher's message from the `Down` the runtime sends. In ping-pong, `PongDone` is a constructor of `MainMsg` that carries a `Down`."

55. **:1426**: "Foreign code can arrange a delivery after its call has returned, from a timer of the host's or from a host process it started that no monitor watches."
    - Rule: Keep normal word order.
    - Rewrite: "Foreign code can arrange a delivery that comes after its call has returned, from a timer of the host or from a host process that the code started and no monitor watches."

56. **:2587**: "A program's own binding of one of them, `let index = Map.empty`, is the node's own, …"
    - Rules: One possessive to a phrase; Name the thing again.
    - Rewrite: "Where the program binds one of them itself, `let index = Map.empty`, that binding is the node's own, so a function spawned on a bare node names `Map.empty` itself."

57. **:3251**: "A bitstring's total width is a whole number of bytes, and a value that does not fit its segment's width fails to match in a pattern and faults when it is built."
    - Rules: One idea to a sentence; One possessive to a phrase.
    - Rewrite: "A bitstring's total width is a whole number of bytes. A value that does not fit the width of its segment fails to match in a pattern, and faults when it is built."

58. **:441**: "A set in the order of its elements' `compare` is `OrderedSet`, and a map with its keys in order is `OrderedMap`."
    - Rule: Old information comes first.
    - Rewrite: "`OrderedSet` is a set kept in the order its elements' `compare` gives, and `OrderedMap` is a map with its keys in order."

59. **:1509**: "…as the store in §8.2, under *The program's end*, does." The same pattern is at **:3438**: "…as the counter in §8.2, *The program's end*, does, it finds…"
    - Rule: Keep normal word order.
    - Rewrites: "… as the store does in §8.2, under *The program's end*." and "Where the process of the new version offers a service, as the counter does in §8.2, *The program's end*, it finds the service held by the process of the old version."

60. **:1545**: "Two functions keep scheduling the tick apart from taking the keys:"
    - What stopped me: "keep scheduling" reads as "go on scheduling".
    - Rule: Keep normal word order.
    - Rewrite: "Two functions separate scheduling the tick from taking the keys:"

61. **:2687**: "Where a program knows how busy it is better than its node measures, by a queue's depth or work it has promised, it says so with `Peer.setUtilization`."
    - Rule: Keep normal word order.
    - Rewrite: "A program may know how busy it is better than its node measures, by a queue's depth or by work it has promised. It then states how busy it is with `Peer.setUtilization`."

62. **:2876**: "The store's terminal shows its two runs, the counter offering before the node listens, since …"
    - Rules: Keep normal word order; One idea to a sentence.
    - Rewrite: "The store's terminal shows its two runs. In each, the counter offers before the node listens, since a node listens only once the bindings have their values (report §8.7):"

63. **:3544**: "It refuses an entry it must unpack that has no `sha256`, and where the archive stands in `lib` the refusal gives its digest."
    - Rules: Keep normal word order; Name the thing again.
    - Rewrite: "Where an entry it must unpack has no `sha256`, it refuses the entry, and where the archive stands in `lib`, the refusal gives the archive's digest."

64. **:3400**: "`ern install leaf-1.2.0` puts a package into the installation of Ernest from its directory, and builds it there."
    - Rule: Keep normal word order.
    - Rewrite: "… puts a package from its directory into the installation of Ernest, and builds it there."

65. **:3372**: "`String.fromUtf8Lossy` is the text the bytes of `finished.stdout` hold, a byte that is not UTF-8 shown as U+FFFD."
    - Rule: The actor is the subject and the action is the verb.
    - Rewrite: "`String.fromUtf8Lossy` gives the text that the bytes of `finished.stdout` hold, and shows a byte that is not UTF-8 as U+FFFD."

66. **:39**: "The rules let the compiler find, before the program runs, the mistakes programs are prone to."
    - Rule: Keep normal word order.
    - Rewrite: "Before a program runs, the rules let the compiler find the mistakes programs are prone to."

67. **:11**: "A reader who knows Gleam finds how Ernest resembles Gleam in the [frequently asked questions](faq.md)."
    - What stopped me: it reads as if Ernest resembles Gleam inside the FAQ.
    - Rule: Keep normal word order.
    - Rewrite: "A reader who knows Gleam finds in the [frequently asked questions](faq.md) how Ernest resembles Gleam."

68. **:2667**: "A program that picks a peer as soon as it starts first asks each peer, going through the names its configuration lists, `Peer.peers()` (report Appendix E.27)."
    - Rule: Keep normal word order.
    - Rewrite: "A program that picks a peer as soon as it starts first asks each peer that `Peer.peers()` names, the peers its configuration lists (report Appendix E.27)."

69. **:1152**: "A write given behind earlier bytes, after which the host holds 8192 bytes or more, returns once the host holds 4096 or fewer."
    - Rule: Keep normal word order.
    - Rewrite: "A write given behind earlier bytes that leaves the host holding 8192 bytes or more returns once the host holds 4096 or fewer."

70. **:2418**: "…each field not given beside the namespace is the declaration in `Set` that has the field's name, at the field's type."
    - What stopped me: "given beside the namespace" means the fields written next to `..Set`.
    - Rule: Name the thing again.
    - Rewrite: "`Operations(..Set)` fills the record from the namespace `Set`. Each field not written beside `..Set` is the declaration in `Set` of the field's name, at the field's type."

71. **:709**: "A lambda that a `let` binds is typed where it is bound, before the call it stands in is typed."
    - Rule: Name the thing again.
    - Rewrite: "A lambda that a `let` binds is typed at its `let`, before the call around that `let` is typed."

72. **:765**: "An effect variable left standing as a type argument settles as `Never` (report §4.6)."
    - Rule: Keep the verb a verb.
    - Rewrite: "An effect variable that stays open as a type argument settles as `Never` (report §4.6)."

**C. More than one idea in a sentence (rule: One idea to a sentence)**

73. **:707**: "`let empty = fresh()` is polymorphic where `fresh` is a function of this module that answers `Stack([])`, a `Stack(a)` of a type `Stack` the module declares."
    - Rewrite: "… that answers `Stack([])`. Here `Stack([])` is a `Stack(a)`, of a type `Stack` that the module declares."

74. **:763**: "An annotation that leaves the effect out narrows the function: a function type without `receiving` receives nothing, so `f : (a) -> b` takes only a function that receives nothing."
    - Rewrite: "An annotation that leaves the effect out narrows the function. A function type without `receiving` receives nothing, so a parameter `f : (a) -> b` takes only a function that receives nothing."

75. **:845**: "The process that asks gets one from `Address.call`, which puts it in the request and waits for the answer (§4.5), and the process that receives the request answers it with `answer(reply, total)`."
    - Rewrite: "The process that asks gets a reply from `Address.call`, which puts the reply in the request and waits for the answer (§4.5). The process that receives the request answers the reply with `answer(reply, total)`."

76. **:910**: "The terminal's interrupt ends a program at once, and output still on its way may be lost; a program that reads the terminal's keys is given the interrupt as a key instead (report §8.6, §12.1)."
    - Rewrite: split at the semicolon into two sentences.

77. **:932**: "`after 1000` gives up after 1000 milliseconds with no matching message, and `after 0` looks without waiting; the time is an `Int` expression."
    - Rewrite: three sentences.

78. **:201**: "`Terminal.subscribe` gives keys as they are pressed, and where standard input is not a terminal it answers `Left(Io.NotATerminal)`, so that the program can read lines instead (report §12.1)."
    - Rewrite: "`Terminal.subscribe` gives keys as they are pressed. Where standard input is not a terminal, `Terminal.subscribe` answers `Left(Io.NotATerminal)`, so that the program can read lines instead (report §12.1)."

79. **:124**: "The text of a number or a `Bool` is the `toString` of its type, such as `Int.toString(3)`, and `String.toInt` and its kin read that text back."
    - Rewrite: "The text of a number or a `Bool` is what the `toString` of its type gives, such as `Int.toString(3)`. `String.toInt` and the functions like it read that text back."

80. **:13**: "Where a process fails, `ern run` reports the failure on standard error, in a line whose place among the program's own lines may change from run to run."
    - Rewrite: "Where a process fails, `ern run` reports the failure in a line on standard error. Where that line falls among the program's own lines may change from run to run."

81. **:275**: "Some other words are keywords only where they stand: the words of a declaration and a type, `type`, …, and also `compare`, `equality`, `negate` and `show`."
    - Rewrite: "Some other words are keywords only where they stand. They are the words of a declaration and a type, `type`, `alias`, `abstract`, `foreign`, `export`, `derives`, `needs` and `receiving`, and also `compare`, `equality`, `negate` and `show`."

82. **:1156**: "On a peer, …, the function comes from a spawn on that peer: a function value does not cross in a message, but a spawn carries its code (§8.1)."
    - Rewrite: split at the colon.

83. **:1339**: "Because `Io.println` returns once standard output has taken the line (report §12.1), and ping prints before it calls pong and pong before it answers, each line is written before the next can be."
    - Rewrite: "Ping prints before it calls pong, and pong prints before it answers. `Io.println` returns once standard output has taken the line (report §12.1), so each line is written before the next can be."

84. **:1405**: "A fault in `work` ends the worker and not `report`, and `ern run` reports it under the line where `Process.run` is written, as it reports a spawned process's fault (report Appendix E.21)." Also "`monitor` and `spawnMonitored` stay for a process that lives on beside its watcher, …"
    - Rewrites: "A fault in `work` ends the worker and not `report`. `ern run` reports the fault under the line where `Process.run` is written, as it reports the fault of a spawned process (report Appendix E.21)." and "`monitor` and `spawnMonitored` are still the way to watch a process that lives on beside its watcher, …"

85. **:1430**: "…a line for each group with one spawn site, one frame they wait in and one callee."
    - Rewrite: "… lists the other processes left waiting, one line for each group. The processes of a group share one spawn site, one frame they wait in and one callee."

86. **:1432**: "A line then names where the input waited, its frame and, in a call, the callee's spawn site after `on`, as the line of waiting processes above does: `Killed, waiting in Stuck.ask:12 on Stuck.start:9` (§9.3)."
    - Rewrite: "A line then names where the input waited: its frame and, in a call, the callee's spawn site after `on`. It has the form of the line of waiting processes above: … (§9.3)."

87. **:1436**: "A process has one mailbox, and its mailbox has one type, but the process may be reached through many addresses, each of the type that address accepts."
    - Rewrite: "A process has one mailbox, and that mailbox has one type. The process may still be reached through many addresses, and each address has the type of what it accepts."

88. **:1522**: "An adapted address goes to another node too: its function is applied on the node that made the address, and an address held elsewhere keeps nothing alive where it was made (§8.2)."
    - Rewrite: split at the colon. The second sentence becomes: "… keeps nothing alive on that node (§8.2)."

89. **:1543**: "The wrap, which makes the message, receives nothing; the function that takes the wrap asks for a delivery into the caller's mailbox, and its type says so, `receiving m` (§4.1)."
    - Rewrite: split at the semicolon, ending "… and its type says so: `receiving m` (§4.1)."

90. **:1567**: "`game` schedules one alarm and hands over to `waitForTick`, which takes the keys typed without touching the alarm; only a `Ticked` returns to `game`, which schedules the next."
    - Rewrite: split at the semicolon, ending "… which schedules the next alarm."

91. **:1636**: "Once every worker has ended, `Process.runEach` answers what each worker ended with, in the order of the texts: the map, or how the worker ended, … `main` waits in it and receives nothing."
    - Rewrite: "Once every worker has ended, `Process.runEach` answers, in the order of the texts, what each worker ended with: the map, or how the worker ended, as `Process.run` answers it (§5.2). `main` waits in `Process.runEach` and receives nothing."

92. **:1873**: "An initializer runs in the entry process, as a body whose mailbox type is `Never`, the type with no values, to which nothing can be sent (§4.1)."
    - What stopped me: "to which" attaches to "the type".
    - Rewrite: "An initializer runs in the entry process, as a body whose mailbox type is `Never`. `Never` is the type with no values, and nothing can be sent to a mailbox of that type (§4.1)."

93. **:1990**: "A request that reaches the child before its fault, behind the message that faults it, is lost when the restart empties the mailbox, and its call answers `None`."
    - Rewrite: "A request can reach the child before its fault, queued behind the message that faults it. The restart empties the mailbox, so that request is lost, and its call answers `None`."

94. **:1996**: "When a supervisor dies, because it gave up, was killed or had a defect of its own, its children are killed after it, so `kill(Process.fromAddress(group))` stops a group."
    - Rewrite: split before "so".

95. **:3058**: "`Code.running(count)` lists the one counter, which waits in `count`'s `receive`; the call to `Get` before it makes sure the counter is there and not still starting."
    - Rewrite: "… which waits in the `receive` of `count`. The call to `Get` before `Code.running` makes sure the counter is there and not still starting."

96. **:3060**: "The old process gives up its state, answering a request of its own protocol, or writes it to a file the new one reads, as the store does in *The program's end* of §8.2."
    - Rewrite: "The old process hands over its state in one of two ways: it answers a request of its own protocol, or it writes the state to a file that the new process reads, as the store does in *The program's end* of §8.2."

97. **:3159**: "The reasons include `normal`, `{ern, fault, Cause, Trace}` for every fault, with its cause and its trace as text, `{ern, killed}` and `{ern, program_end}`."
    - What stopped me: the gloss splits the list.
    - Rewrite: "The reasons include `normal`, `{ern, killed}`, `{ern, program_end}`, and `{ern, fault, Cause, Trace}` for every fault, with its cause and its trace as text."

98. **:3356**: "A process that cannot wait kills the socket, `kill(Process.fromAddress(socket))`, and the host sends the bytes it holds for the socket as it does at a `Tcp.close`, while the program runs."
    - Rewrite: "A process that cannot wait kills the socket, `kill(Process.fromAddress(socket))`. The host then sends the bytes it holds for the socket as it does at a `Tcp.close`, while the program runs."

99. **:3372**: "A command with input, another environment or another directory updates the matching field: `Os.Command(..)` sets a variable over the inherited ones, and each variable is a pair."
    - Rewrite: split at the colon.

100. **:3420**: "`:set` sets the depth and the length to which values are printed, the rows that show what programs write (`:set rows`), and timing."
     - Rewrite: "`:set` sets timing, the rows that show what programs write (`:set rows`), and the depth and the length to which values are printed."

**D. Filler**

101. **:1992**: "The next line is the supervisor's own fault, the group's verdict (report Appendix E.22)."
     - Rule: Voice ("no word that only sounds good").
     - Rewrite: "The next line is the supervisor's own fault (report Appendix E.22)."

#### Where I wrote Ernest

I wrote no Ernest beyond the one-line check in item 38, and the language made nothing harder there.

#### Kept because nothing broke

- **:13**: "The report, in three files under [`report/`](../report/language.md), defines the language, …"
  - At v0.13.0 the report was three files. Commit a09c5663 split `toolchain.md` into three, and the clone's `report/` now holds five: language, runtime, toolchain, shell, library. That commit updated the guide's :3699, which lists the five, but not :13.
  - This is an error of fact, which my brief keeps out of the marks above, so I note it here for routing.
  - Fix: "The report, in five files under [`report/`](../report/language.md), …"

#### What I read and what I did not

- **Read:** the brief files `F2.md` and `common.md`, the listing `listings/lengths.txt`, the guide's part of `diffs/guides.diff`, `docs/writing.md`, and every changed paragraph of the guide in reading order. I read the unchanged paragraphs only for context and marked none of them.
- **Not read:** the report, the log, the plan, the code, the other guides and the other readers' material.
- **Run:**
  - Scripts in my scratch directory that list the changed lines, flag sentences over 35 words (none found), possessive chains and "that of" pointers, and confirm all 115 quoted sentences appear verbatim on their cited lines, which are all changed lines.
  - One `ern build` of `type Word = String`, in `/tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/rel014/scratch/F2/word`. It exited at once, and no node, shell or process is left running.
- **Unsettled:** the rewrite in item 10 rests on my reading of "or after", and the author should confirm it.

### Reader U (the guide): release review before 0.14.0, clone eef1ef4e.


I found 4 defects and 5 matters of clarity. The four places that still state a changed rule as it stood before this release are named under "Kept for an earlier reason" below. No process I started is still running (checked by pid and by working directory).

#### Defects

1. **guide/faq.md:85**
   - Quote: "A node detects no deadlock, nor does the shell while it holds the terminal (report §8.6, §11.2)."
   - What is wrong: this is stale. Every program is now a node (report §8.3; guide/language.md:2532; why.md:188; tour:124). Report §8.6 limits the exemption to "a node started with `--config-dir`". Read now, the sentence says no program ever detects a deadlock. This line was kept from 0.13.0; the diff changed only its citations.
   - Fix: "A node started with `--config-dir` detects no deadlock, nor does the shell while it holds the terminal."

2. **guide/deployment.md:60** (the list of refusals in §1.2)
   - Quote: "holds a whole number too large for the host to read"
   - What is wrong: this is stale. Report §12.5 (runtime.md:203) and §11.9 (toolchain.md:613) now say "a number, whole or not, too large for the host to read". The line was untouched by the diff.
   - Run: I added `"utilization-interval": 1.0e400` to a fresh `ern config` directory, then ran `ern run --config-dir c1 m.erc`. It printed `ern run: c1/ernest.conf: holds a number too large for the host to read`, status 1. So a value that is not whole is refused too, which the guide's "whole number" does not let a reader predict.
   - Fix: "holds a number, whole or not, too large for the host to read;"

3. **guide/language.md:2145** (§7.2, new in this release)
   - Quote: "Outside its module a value of the type shows as `<abstract>` … It has no equality: `==`, `Test.equal` and a `Map`'s key refuse it, and refuse any type that holds it (report §3.10)."
   - What is wrong: it is stated for every abstract type, but it is false for one that derives `equality` or `compare` (report §3.10, §4.4). The same section teaches that at line 2186, and the guide's own §2.5 list (line 413) states the rule correctly.
   - Run: `stack.ern` declared `export abstract type Stack(a) = Stack(List(a)) derives equality`. In another module, `Test.equal` on equal stacks printed `same: passed`. On different stacks it printed `differ: failed: expected <abstract>, got another value written the same`.
   - Fix: "Unless its declaration ends in `derives equality` or `derives compare`, it has no equality: …"

4. **guide/language.md:2197**, a fact no document owns.
   - Quote: "= help: remove `derives equality`; no other module can compare a Ticket"
   - What is wrong: report §4.4 (language.md:538) gives the message, "Ticket cannot derive equality: () -> Int has no equality". Neither §4.4 nor §11.5's list of helps (toolchain.md near line 428) gives this help. The sibling help for a type that is not abstract, "remove `derives equality`; only an abstract type takes it", is not in the report either.
   - Run: the guide's `ticket.ern` prints exactly what the guide shows.
   - Fix: §11.5 gains both helps beside the `==` help, report first; otherwise the guide drops the help line.

#### Clarity

5. **guide/why.md:302** (written by this diff)
   - Quote: "A program run as a node, `ern run` or `ern test` with `--config-dir`, looks for no deadlock"
   - What is wrong: it uses "node" in its old sense, which why.md:188 ("Every running Ernest program is a node") contradicts.
   - Fix: "A node started with `--config-dir`, under `ern run` or `ern test`, looks for no deadlock"

6. **guide/language.md:1873**
   - Quote: "`Never`, the type with no values"
   - What is wrong: `Never` is now one of many types with no constructor (report §3.5, §9.3), and line 2219 of the guide says so itself.
   - Run: `type Quiet` used as a value printed `unknown constructor Quiet`, with the help ``Quiet is a type with no constructor; a type of one value is declared `type Quiet = Quiet` ``, as the report gives it.
   - Fix: "`Never`, a type with no constructor and so no value"

7. **guide/language.md:3428** (Completion)
   - Quote: "a type after `:` in an annotation"
   - What is wrong: report §11.2 (shell.md:215) changed "a type after `:`" to "a type or an alias where a type stands".
   - I did not run this: completion needs a terminal.
   - Fix: "a type or an alias where a type stands"

8. **guide/language.md:275** (reserved words)
   - What is wrong: the list of words with a meaning at a place leaves out the bitstring specifiers after `:` or `-` (`size`, `int`, `bytes` and the rest), which report §2.4 lists. It also puts `compare`, `equality`, `negate` and `show` among the keywords, where §2.4 keeps them apart as names with a meaning at a place.
   - Run: a record with fields named `type`, `alias`, `export`, `needs`, `receiving`, `derives`, `foreign`, `abstract` and `equality`, plus `let`s of those names, compiled and printed 30. The rest of the line holds.
   - Fix: add "and a bitstring segment's specifiers after its `:` or `-`".

9. **guide/style.md:66**
   - Quote: "**old, new**: what `replace` takes, in every module."
   - What is wrong: `Regex.replace` is now `(text, pattern, new)` (report G.13; src/libs/regex/regex.ern:305). It takes no `old`.
   - Fix: append "; `Regex.replace` takes a `pattern` in `old`'s place".

#### Where the language made the work harder

10. A string hole takes only a name or a field. `"run \{Int.toString(n)} listening"` was refused with "`\{` needs a name, or a field of one", so I had to bind the text first. The rule is known (report §2.5, style.md); this is the friction it costs.

#### Kept for an earlier reason that a later rule removed

- **faq.md:85**: "A node detects no deadlock". It dates from when only a program with `--config-dir` was a node.
- **deployment.md:60**: "whole number". The 0.13.0 report said "whole number".
- **language.md:1873**: "the type with no values". In 0.13.0 `Never` was the only such type.
- **why.md:302** carries the same old meaning of "node" into a new sentence.

#### Each changed rule the brief names, and where a guide teaches it

All of these places hold, and each was run:

- **Type alias**, language.md:321, :790, :2221.
  - `type Word = String` gives the help with both forms.
  - A diagnostic prints the expansion, `Map(String, Int)`.
  - `Distance` passes to `Length.add`.
- **Type with no constructor**, the tags at :2219. See item 6 for `Never` at :1873.
- **Equality at another module's abstract type**, :413 and :2186.
  - `==` gives "`==` is not defined on Stack.Stack(Int), an abstract type that derives no equality", with the help "end Stack's declaration in stack.ern with `derives equality`".
  - A `Map` key and `Test.equal` are refused the same way.
  - `OrderedSet` `==` (:2339, :2361) holds.
  - See items 3 and 4.
- **Reserved words**, :275 (see item 8).
- **Restart ends what its run opened**, :1877. A restarting server listened again on the same port after each fault.
- **Callback effect**, :763. The rule holds. No guide shows the new help. The run printed "`f : (Int) -> Int receiving e` and `: Int receiving e` in twice's declaration let it take a function that receives", as the report gives it.
- **Manual pages**, :3494 and the uninstall at :3502. Taught.
- **A package the job did not read**, :3586. The run printed "…started outside any package, ern run read no package, and --package-dir chart reads the one chart/build/main.erc stands in". The clone runs from its checkout, so it says "read no package" where the guide shows "read the installation's package"; both forms are the report's.
- **Archive dot files**: not taught. The run kept `.hidden` and `ebin/.gitignore` in `lib/leaf`.
- **Regex and Uri**: not taught.

Other changed rules the guides teach, run and holding:

- The `ern test` case processes killed, and their faults not counted (:2129, tour:355). A spawned fault printed `…, started by the case "spawns boom"`, with `1 case, 0 failed`, status 0.
- `Test.ends` (:2137) and `Process.runEach` (:1636, :2689).
- The attach failures (deployment.md:315 and :317, tour:606). `the peer foo is unreachable, or refused this node's key` and `the peer bar is not listed`, each status 1.
- An exported alias naming a private type is refused.
- The `ern config --peer-dir` rewrite of `0.0.0.0` to `127.0.0.1`.

The hangup (language.md:910, deployment.md:148), the pidfd line (deployment.md:410) and NotLoaded's "is here and the host refused it" (deployment.md:401) match the report. The pidfd line was not run: it needs Linux older than 5.3. I found the NotLoaded string in src/runtime/ern_peer.erl but did not run it.

#### Changed rules no guide teaches

- §3.12: an alias is no namespace, has no member and is no constructor. The guide says only "no type".
- §3.12/§11.5: an exported alias may not name a private type, with its help. The run printed "Open is exported and its type names Secret, which this module keeps private".
- §3.5/§11.5: the help for a type with no constructor used as a value.
- §3.5: a type with no constructor can have no selector, and `derives` on one is refused ("`derives` follows a type's constructors, and Tag has none").
- §4.4: an abstract type with no constructor is an error.
- §5.2: a call to a function whose result has no constructor never returns, and is allowed as an `if` branch or a clause body. The guide (:1769) teaches only the refusal as an argument.
- §5.9: coverage over a position whose type has no constructor.
- §6.8: any type with no constructor as a mailbox type. The guide teaches `Never` alone.
- §8.4: a foreign function whose result type has no constructor faults whenever it returns.
- §6.9: the new run waits until the processes of the ended resources have ended; the watcher that calls and reads `Restarted`.
- §11.5: the `==` help, and the shell's "declare Stack again with `derives equality`".
- §11.5: the callback-effect help text, in its field and `let` forms.
- §11.4: an alias stands whole in `ern doc`; an abstract type is shown with no constructors and with its `derives`.
- §11.6: the alias `=` layout.
- §11.2 (shell): an input that opens with `=`; an alias declared again; `:browse` listing types and aliases first; an alias printed as `type alias`.
- §11.2: `--attach` without `--config-dir`. The run printed "ern shell: --attach needs --config-dir, which lists the peer it names; ern shell --help describes the job".
- §11.9: every job tests the running `ern` against the manifest's `ernest` (the guide names the field at :3477 but not the test).
- §11.9: a job started in the installation's package's directory reads it as root package.
- §11.9: an archive's dot files are unpacked, and `ern install dir`'s copy passes them over.
- §11.2/§11.8: the entry process's site under `ern test`, `the tests of Ini`.
- E.24: `Test.reaches`. No guide mentions the removed `Test.until`.
- E.1: `Io.show` of a process of a node that is not Ernest's, `<process.examplecom.84>`.
- E.15, E.25 to E.27: `derives equality` on `Random.Seed`, `Clock.Alarm`, `OrderedMap.Map` and `Peer.Service`. Only `OrderedSet` is taught.
- E.18: `Tcp` refuses a link-local IPv6 address.
- G.13: `Regex.replace` with text, and `Regex.replaceWith`.
- G.12: `Uri.parseQuery` and `Uri.queryToString`.
- G.2, G.4, G.6, G.8, G.9:
  - Markdown's render styles.
  - The disk `check-interval` default. deployment §3.3 names the parameter only.
  - Json's `UnexpectedByte` for a bad escape.
  - Base64's rewording.
  - `Crypto.randomBytes`' uniform bytes.

#### Outside my area, for the checker reader

With `stack.ern` deriving nothing, this block reports only the line-4 error, `==` is not defined on Stack.Stack(Int)…. The `Map.put` on line 3, the first error in source order, is not reported. Alone, it is refused.

```
let a = Stack.push(Stack.empty, 1);
let m = Map.put(Map.empty, a, 1);
Io.println(Io.show(a == a))
```

The files are in `/tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/rel014/scratch/U/t15`.

#### What I read and what I did not

**Read:**
- The brief and common.md.
- report.diff whole; its toolchain part is in scratch/U/tool.diff.
- report_sections.txt and the three listings.
- Every line guides.diff added, about 925 lines extracted to scratch/U/added.txt. I read each one that states a rule against the report, and greped each quoted message against src.
- faq.md, deployment.md, style.md and the tour's diff, whole.
- why.md: lines 180 to 310 and every changed line.
- guide/README.md's diff.
- In language.md, the sections the diff touched: §0, §1, §2.1–2.5, §3.3–3.5, §4.1–4.5, §5.2–5.6, §6.3–6.6, §7.1–7.3, §8.1–8.4, §8.8–8.9, §9.1–9.6 and §10–12.
- The report sections each of those cites.
- From src: regex.ern, the stdlib types that now derive, and ern_conf.erl.

**Not read:** language.md's unchanged passages outside those sections (§2.6–2.11 bodies, §4.6–4.8 code, §8.5–8.7 beyond the changed lines, the exercises), the log, the plan, and src beyond grep hits.

**Not run:** completion (needs a terminal), the pidfd refusal (needs an old Linux), and the guide's console blocks that ern_guide_tests and ern_tour_tests already run.

Every program I ran is in `/tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/rel014/scratch/U`.

### Reader KI: the known issues read against `eef1ef4e`


I read all 66 lines of `CLONE/docs/known_issues.md` against the clone's code and tests, and against the report sections the lines cite. No line has been fixed by a change. 64 lines still hold and 2 have changed (lines 25 and 56, both counts). Five lines need words changed: one name is missing, one module name is stale, one list of tests is stale, and two lines misstate their reason. Programs ran from `/tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/rel014/scratch/KI`, one after another. Nothing I started is still running.

#### Defects

1. **Line 21 leaves out `Process.runEach`.** It quotes "`Process.run` or `Os.run` keeps … a restart monitor the spawned process takes". `runEach` is new in 0.14.0 and has the same window. In `src/stdlib/process.ern:451-452` the judge calls `monitorRestarts(caller, EachCallerEnded)` only after `spawn` has returned. Nothing in `ern_rt:monitor_restarts/2` and `monitored/6` ties the watch to a run. I read this and did not run it, because the window is a race. Fix: name `Process.runEach` beside `Process.run`.

2. **Line 23 still holds, and shows a typed line lost.** A process restarts while a `monitor`'s wrap waits in `Io.readLine()`, and input comes 1 s later. Command: `(sleep 1; printf 'first\nsecond\n') | ern run a.erc`, run twice. Both runs printed `run 1 read: Some("second")`, so `first` was lost. The file's rule would answer this with a §12.1 sentence, but that sentence would have to say that input is lost. I recommend treating it as a code defect instead. `ern_stdin:watched_input/2` and `is_left/1` watch `ern_rt:reply_process(Reply)`, which is the recipient. A restart ends the delivery and sends stdin no `'$ern_left'` word.

3. **Line 24 still holds, and the fault surfaces nowhere.** A binding opens a file and monitors a process with a wrap that faults 300 ms later. `ern run main.erc` printed `load: Right(Unit)`, then `done`, status 0, and no fault line. The comment above `ern_rt:evaluator/7` says such a fault "is not met (evaluated_lives/1)". An E.28 sentence would state a second silence, which goes against §6.2 ("The one silence in the language … Every other failure is a value, a message, or a fault"). I recommend a code fix in `ern_rt:evaluated_lives/1`.

4. **Line 99's list of tests is stale.** It says "two places of `ern_rt_tests`". There are four reads of `ern_rt:status` right after `ern_waits:calling/1`, none with the reaper held: `process_status_test`, `held_process_status_test`, `reads_limited_test` and `waits_without_a_time_not_limited_test`. `ern_open_file_tests:behind_no_read_test` (line 233) also reads `Process.status` after `calling/1` and asserts `Calling`. Fix: four places of `ern_rt_tests`, and add `behind_no_read_test`.

5. **Line 77's module name is stale, and it names too few jobs.** It says "Read from `Ernest.Unpack`". The code is `Ernest.Unpack.Rules.leftoversRemoved` in `src/shell/ernest/unpack/rules.ern:250`. `ern install` and `ern uninstall` call it too (`install.ern:462`, `604` and `705`), so a name in `lib` that is not UTF-8 refuses them as well. Fix: name the function, and add `ern install` and `ern uninstall`.

#### Clarity

6. **Line 26 misquotes E.28.** It says "where E.28 has it live while it owns one". E.28 actually says "until the program's end where it owns a table". That wording matches the code (`owned_tables/1` is read once, then `receive after infinity`). The only open case is a table closed later. Fix: quote E.28 and name that case.

7. **Line 14 gives the wrong reason for the shell's command table.** It says "the shell's table of commands is a function for one split help text". The table also holds `about = settingsAbout()`, which is a call (`src/shell/ernest/shell/command.ern:116`), so it would be no constant without the split too. Fix: name both reasons, or drop the clause.

8. **Line 25's figure no longer holds here.** I ran 20,000 processes faulting at one moment, three times. The fault lines' stamps span 0.12 s. The run took 2.69–2.74 s against 2.26 s with no faults, so about 0.45 s more. A spawn made meanwhile took 169 ms, so it still waits behind them. "1 to 7 s" is not met. I did not find whether a change or the machine (24 cores) made the difference. Fix: restate with the date and the machine.

9. **Line 56's count is 143–161 ms here, not 429 ms.** One U+3000 takes 30–37 ms, ten take 143–161 ms, and ten ASCII spaces take 49–53 ms. `trimEnd` is unchanged since v0.13.0, so this is likely the machine. Fix: the new count, with the machine.

10. **Line 57's count is 400,515 bytes here, not 400,520.** The fault line holds the trace's line numbers, so its size moves with the code. Fix: "about 400,500 bytes".

11. **Lines 30 and 35 already have what the file's rule asks of the report.** §8.4 and §12.3 now state line 30's name. §12.5's *A reload* paragraph states line 35's close. Neither line names what is left. Fix: mark each "decided", or name a code defect for line 30 in `ern_boundary:program_name/1` (its `wrapped/1` takes off one wrapper, and a function that came back has two).

12. **Line 11 quotes the label without its module.** It quotes `twice : ((Int) -> Int, Int) -> Int`. For another module's function the label is qualified: `Util.twice : ((Int) -> Int, Int) -> Int`.

#### Every line, in the file's order

Kinds: **report** (report silent or promises more, so a report sentence), **text** (a misleading help or error text), **code** (module and function given), **OTP**, **decided**, **repository** (the repository's own tests, tools or site).

**The language and its checker**
- Line 11, "A function that receives, given where another module's annotation…": holds, shown (the build has no help line). Decided.
- Line 12, "A lambda bound by `let`…": holds, shown for both the lambda and the alias. Kind not stated. §11.5 already gives no help for an alias and lists only `fn` parameters, fields, `let` and results, so it reads as decided with line 11.
- Line 14, "A string literal split by `<>`…": holds; `ern_emitter:ground/2` takes no `<>`. Decided by §4.6's definition of a constant (kind not stated). Fix the wording (finding 7).
- Line 15, "A mismatch at a mailbox type that §6.2 made `Never`…": holds, shown (`expected () -> Unit receiving Never, found () -> Unit receiving Msg`). Decided.
- Line 16, "A module with two of the declaration errors…": holds, shown (`fn f` declared twice at line 5 is reported over the second positional field at line 1). Report.
- Line 17, "A parse error that finds a character literal or a float…": holds, shown (`` the float `1.5` ``, `a character literal`). Report.

**Processes, faults and restarts**
- Line 21, "A restart that a process meets in the instant…": holds by reading, not run. Code: `process.ern` `run` and `runEach`, and `os.ern` `run`/`watchCaller`. Add `runEach` (finding 1).
- Line 22, "`examples/lease_broker.ern`'s broker faults…": holds (the fault is at `lease_broker.ern:271`). Decided.
- Line 23, "A read of standard input made in a `monitor`'s wrap…": holds, shown. Report by the file's rule; I recommend code (finding 2).
- Line 24, "A fault that comes to a load's evaluator once the load has answered…": holds, shown. Report by the file's rule; I recommend code (finding 3).
- Line 25, "A crowd of faults at once is reported slowly…": changed. Now about 0.45 s for 20,000 at once, and a spawn waits 169 ms. Code: the reaper in `ern_rt`.
- Line 26, "A load's evaluator that owns a table lives to the program's end…": holds by reading `ern_rt:evaluated_lives/1`. Report (finding 6).

**Foreign code and the boundary**
- Line 30, "A function of the program's that crossed into foreign code and came back…": holds, shown (`an argument of ern@names:'-$type_1/0-fun-0-'/1 from foreign code does not match Int`, where a direct call names `Direct.double`). The report states it, so what is left is code in `ern_boundary:program_name/1` and `wrapped/1`, or decided.

**Nodes and peers**
- Line 34, "A node keeps every unit of code it loads…": holds; `ern_code:load/3` purges only before it loads a name again. Code, waiting on the plan's item (which I did not read).
- Line 35, "A peer that a reload removed…": holds by §12.5's text, not run. The report states it; decided or remove (finding 11).
- Line 36, "A sender held at the distribution buffer's limit…": not checked (it needs a network). The host's, with no OTP report filed.
- Line 37, "A unit a node already holds, whose foreign declaration calls a module whose file the node's host refuses…": holds by reading; `ern_code:present/1` asks only `code:which`. Code: `ern_peer:lacked_module/2`, against §8.7's "the module its host refused".
- Line 38, "Where a peer's reach lacks several things…": holds by reading `ern_peer:started_here/5`. Report.
- Line 39, "`ern config --peer-dir` refuses a peer whose `ernest.conf` listens at port 0…": holds, shown (the exact text the line quotes, status 1). Report.

**`Tcp` and TLS**
- Line 43, "Nothing in `Tcp` ends a socket and gives its host's socket back at once…": holds by E.18's bound. Decided.
- Line 44, "A TLS handshake that fails can answer `Left(Closed)`…": holds by reading `ern_tcp:writer/4`. Report (E.18 promises `Other`); OTP if it is ever shown with OTP alone.
- Line 45, "A TLS handshake that fails answers `Left(Other(text))` with the host's text whole…": holds. Decided.
- Line 46, "`Tcp.listenTls` given a certificate's file and a key's file that are both bad…": holds by reading `ern_tcp:listening/1`. Report.

**`Fs`, `Os` and `Io`**
- Line 50, "The library has no lock on a file…": holds. Decided.
- Line 51, "`Os` starts no program with a variable of its own environment passed on unread…": holds, shown (`the environment variable HOME is not UTF-8`). Kind not stated; reads as decided.
- Line 52, "A run that ends while a process of it is inside `Os.start`…": holds, shown in exactly 3 runs of 30. OTP, report 1.

**The rest of the library**
- Line 56, "`String.trimEnd` finds the text's last grapheme again…": holds; the count changed (finding 9). Code: `string.ern` `trimEnd` and `ern_string:last_grapheme/1`.
- Line 57, "A pattern that sets PCRE2's bound on a match's memory…": holds, shown (`contains: false`; on the long text, status 1, the host's report and a fault line with the whole text). OTP, report 37.
- Line 58, "`Regex` has no function that quotes a text…": holds, shown (`#(false, true)`). Decided.
- Line 59, "`Crypto.sha1` and `Crypto.sha256` take the bytes whole…": holds by reading `crypto.ern`. Decided.

**The shell**
- Line 63, "an interrupt while a startup file's command runs…": holds by reading; `dropInterrupts()` runs only after the first prompt. Code: `Ernest.Shell`'s start (`fromFiles`, `firstPrompt`).
- Line 64, "an interrupt that is the reader's next message after the answer to its first prompt…": holds by reading (`Address.call(given, Prompted, …)` and then `dropInterrupts()`). Code: `Ernest.Shell`.
- Line 65, "A `let` at the shell's prompt makes two units…": holds by reading (the `$Bindings` holder). Code: `ern_shell`, holder units. Kind not stated.
- Line 66, "an input that holds a carriage return before a line feed…": holds by reading (the editor finds `"\n"` by grapheme). Code: `Ernest.Shell.Editor`.
- Line 67, "a window made narrower while an input that wraps stands…": not run. Code: `Ernest.Shell.Region`.
- Line 68, "a screen of one row shows nothing under the input…": not run. Code: `Ernest.Shell.Region`.
- Line 69, "No test runs the shell where the history's trim fails at start…": holds; only `history.ern`'s own case covers it. Repository.
- Line 70, "The shell tells its user's startup file and the configuration directory's apart by the host's stat…": holds (`ern_shell:is_same_file/2`). OTP, report 29.
- Line 71, "After a `:reload` that changes an exported type's hash…": holds, shown (`` `<` needs Epx$1.Msg.compare, and Epx$1.Msg has no compare ``). Code: `ern_shell:previous_version/4`.
- Line 72, "Where the input that let a resource's owner go bound several names…": holds (`endedLines` joins every name). Report.

**Packages and the installation**
- Line 76, "A package that uses an installed one builds where it stands only as a project does…": holds. Decided.
- Line 77, "`ern unpack` removes no leftover of an earlier run where `lib` holds a name that is not UTF-8…": holds by reading. Code: `Ernest.Unpack.Rules.leftoversRemoved` (finding 5).
- Line 78, "A run of `ern unpack` ended while it waits for the lock…": holds by reading (`F_SETLKW` in `hold`). Code: `ern_exec.c` `hold`.
- Line 79, "`ern install` of a directory reads each entry after it lists it…": holds by reading. Code: `install.ern` `copied`.
- Line 80, "`ern unpack` and `ern install` hold an archive's files in memory…": holds; `ern_unpack.erl` is unchanged since v0.13.0. Code: `ern_unpack` (the call to `erl_tar:extract` with `memory`).
- Line 81, "Where `ern install` or `ern uninstall` cannot remove the copy it kept aside…": holds by reading. Code: `install.ern` `finished`.
- Line 82, "After a package's build, `ern install` opens the build's files to every user…": holds. Code: `ern_installation:opened/1`.

**The toolchain's other jobs and the editor**
- Line 86, "`ern doc` over a directory judges … by their files' times…": holds; §11.4 states times. Kind not stated: decided, or code in `ern_page:is_current/2`.
- Line 87, "A compiled form on a build's load path whose interface holds a value of the wrong shape…": holds by reading (`ern_interface:read/1` says "the values the fields hold are not checked"). Code.
- Line 88, "A compiled unit names no source file…": not run. OTP, report 32.
- Line 89, "A module removed from the standard library … leaves its manual page…": holds; §11.4 says "No run removes a page". Repository.
- Line 90, "A module of the toolchain moved to another directory under `src/toolchain/`…": holds by reading the Makefile. Repository.
- Line 91, "A module of the standard library's own source root built alone…": not run. Repository.
- Line 92, "In the standard library's own build, a module whose hole calls `Bool.toString` or `Path.toString`…": holds; I checked every hole in `src/stdlib`. Repository.
- Line 93, "In Emacs, a reindent of a block whose `let` holds a block comment…": holds, shown (`emacs --batch` moved `y` to column 8; `ern format` left it at 4). Code: `editors/emacs/ernest-mode.el`.

**The repository's own tests and tools**
- Line 97, "A test that holds a process by `erlang:suspend_process/1`…": holds (both test names stand; the reaper waits 100 or 1,000 ms). Repository, and OTP report 35.
- Line 98, "`ern_tcp_tests:tls_fails_each_handshake_over_a_file_it_refuses_test` failed once…": holds (its names stand). Repository.
- Line 99, "A test that reads `Process.status` once `ern_waits:calling/1` has answered…": holds; the list is stale (finding 4). Repository.
- Line 100, "`ern_cli_tests:deadlock_lists_the_waiting_test` failed once…": holds (`deadlock_listed/3` matches the head exactly). Repository.
- Line 101, "Where a launch ends while an `Fs.open` is under way…": holds by reading (`link(Fs)` in `ern_fs:opening/4`). Repository.
- Line 102, "A test's record of a block it checked…": holds (`Line + 1` in `ern_helpers:record_checked/3`). Repository.
- Line 103, "`make edits` places a section's lines by `Markdown.located`…": holds; no lone carriage return in the report, the guide or the tour. Repository.
- Line 104, "A clause or a default for a case the value's shape may rule out…": not checked (the probes are outside the repository). Repository.

**The site**
- Line 108, "On a window of 260 pixels…": not run. Repository.
- Line 109, "A wrapper of a visitor's shell, `site/deploy/shell.sh`, killed before its end…": holds; `shell.sh` is unchanged since v0.13.0. Repository.
- Line 110, "A visitor's container on the site runs on after its session…": holds by reading. Repository.

#### Words that are stale

- Line 14: "a function for one split help text" should become "a function, for a split help text and for `settingsAbout()`".
- Line 21: "`Process.run` or `Os.run`" should add `Process.runEach`.
- Line 25: "1 to 7 s" should become about 0.45 s on this machine, with the spawn's 169 ms.
- Line 26: "where E.28 has it live while it owns one" should quote E.28's "until the program's end where it owns a table".
- Line 56: "429 ms" should become 143–161 ms.
- Line 57: "400,520 bytes" should become "about 400,500".
- Line 77: "`Ernest.Unpack`" should become `Ernest.Unpack.Rules.leftoversRemoved`, and the line should name `ern install` and `ern uninstall`.
- Line 99: "two places of `ern_rt_tests`" should become four, and add `ern_open_file_tests:behind_no_read_test`.
- Line 11: the quoted label should be `Util.twice : …` for another module's function.

The cited OTP report numbers (1, 29, 32, 35, 37) and the cited sections (the deployment guide's §4.2, `docs/design/site.md`'s *The deployment*, §§4.6, 6.2, 8.4, 8.7, 11.3, 11.4, 11.5, 12.1, 12.3, 12.5, E.18, E.21, E.23, E.28, G.2, G.13) all still match.

#### Kept for an earlier reason

- **Os.run's keeper (`os.ern` `run`/`watchCaller`).** The keeper owns the program so that a restart of the caller kills it. Item 250 now gives that to ownership itself: a restart kills each running program its process opened in the old run. Line 21's `Os.run` half exists only because of the keeper. One thing may still need it: a program that opens as the restart comes may count as the new run's (§6.9), and the keeper's watch still covers that. This is for the user to judge; I did not measure it.
- **Lines 30 and 35 (and arguably 26 and 86).** The report now states what the code does, but the lines stay with no kind left (finding 11).

#### Where writing Ernest got harder

- A hole holds only a name. `"\{Io.show(x)}"` is refused, so each value I printed needed a `let` first; that came to six times across eight short programs.
- `after` is reserved, so `let after = Clock.monotonic()` is refused, though it is the natural name for a second time reading.

#### What I read and did not read

I read `known_issues.md` whole, each report section a line cites, and the code and tests named above. I ran the programs shown for lines 11, 12, 15, 16, 17, 23, 24, 25, 30, 39, 51, 52, 56, 57, 58, 71 and 93. I read without running lines 21, 26, 37, 38, 44, 46, 63–66, 77–82, 87 and 97–103. I did not check lines 36, 67, 68, 88, 91, 104 and 108, which need a network, a terminal, Dialyzer, the standard library built alone, the probes outside the repository, or a browser. I read neither the log, the plan, the listings nor the diffs directory. The `otp_bugs.md` headings were read only to check the cited report numbers.

### Reader C1: the front end (lexer, parser, formatter), the Emacs mode and the emitter, at eef1ef4e


#### Defects

**1. A foreign function whose result has a type variable inside an `Address`, a `Reply` or a function type crashes the compiler, and the shell with it. This is a regression since v0.13.0.**
- **Place:** `src/toolchain/emitter/ern_emitter.erl:2370`, `is_builtin/1`. `'Never'` was removed from its list.
- **What is wrong:** `as_never/2` (line 2382) still writes `{applied, {named, ['Never']}, []}` for a result variable that no parameter names. The cause text of an Address, a Reply or a function descriptor then calls `printed/2` → `checked_type/2` → `type_name/2` → `linked_type/2`, and the link holds no `Never`.
- **Report:** §8.4 *Type variables* says such a function compiles and faults when it returns.
- **Shown:** run with `CLONE/bin/ern build` on single-declaration programs (`main` calls the function):
  - `foreign fn whereis(name : Foreign.Term) : Optional(Address(m)) = "erlang:whereis/1"`
  - `foreign fn g() : Address(a)`
  - `foreign fn h() : Reply(a)`
  - `foreign fn k() : (Int) -> a`
  - `foreign fn mk() : (a) -> Int`

  Each prints `ern: internal error: exception error: {emitter_defect,none,"the link places no {named,['Never']} in a unit"}` and exits with status 70. `List(a)` and an explicit `Address(Never)` still build.

  At `ern shell` (line mode) the `whereis` declaration prints `fault: foreign function ern_shell:spawn_input/4 raised error:{emitter_defect,...}`. The shell then exits with status 70, and the next input (`1 + 1`) never runs.
- **No test holds it:** no test outside the standard library declares such a result.
- **Fix:** put `'Never'` back in `is_builtin/1`, with a comment that `as_never/2` writes it.
  - I compiled that change into my scratch directory: `ern_emitter_tests` gives the same results as without it (9 failures, all from running outside the clone's directory).
  - The program above then builds: `g()` passes and `k()` faults with "does not match (Int) -> a".

**2. At the top level, a declaration word right after an expression starts a declaration. A mistyped call is either accepted as a different program or refused a line later.**
- **Place:** `ern_parser.erl:1166`, `refuse_juxtaposition/2` (`... andalso not is_declaration_word(Token)`).
- **The report agrees:** §2.4 and Appendix A's `Program = { Declaration }` allow this reading. Before this release these four words were reserved, so the hazard is new.
- **Shown:**
  - `let export = 1` / `let y = f export` / `fn g() : Int = y(2)` / `export fn main() ... g()` builds and prints `3`. `y` is bound to `f` itself and `g` is exported.
  - `let y = f foreign` followed by `fn g() : Int = 2` is refused at line 4: "expected the implementation name as a string instead of the integer `2`".
  - `let y = f type` followed by `export fn main...` is refused at line 4: "expected a type name instead of the name `export`", with the help "a type name begins with an uppercase letter: `Export`".
  - The same with `count` in place of the word gives "the name `count` cannot follow an expression" with the call help.
- **Fix:** keep the exception only for a declaration word that begins its line: `not (is_declaration_word(Token) andalso is_first_of_line(Token))`. Before the code changes, §2.4 or Appendix A needs a sentence saying so. That is for you to decide; my recommendation rests on principle 1.

**3. The Emacs mode's `ernest-current-defun` names every alias `alias`, and imenu leaves aliases out.**
- **Place:** `editors/emacs/ernest-mode.el`, `ernest-current-defun` and `ernest-imenu-generic-expression`.
- **Shown** (Emacs 30.1 batch, on a buffer holding `export type alias Pair(a) = #(a, a)`, `type Quiet` and `fn f()`): current-defun on the alias line returns `"alias"`, and imenu returns `(("Type" "Quiet") ("Function" "f"))`.
- **Fix:** add `\\(?:alias[ \t]+\\)?` after `type[ \t]+` in both regexps.

**4. A type declared inside a block gets a misleading refusal.**
- **Shown:** `{ type Color = Red | Green; ... }` gives `main.ern:2:10: the type name `Color` cannot follow an expression` with the help "a call is written `f(x)`...".
- This follows §2.4's letter (`type` is a name inside a block), but the help points the wrong way. The report says nothing about this case.
- **Fix:** in `token_help`, where the expression is one of the four words and `is_declaration_head` holds, give a help saying a type is declared at the top level of a module. The wording is for you to decide.

**5. Appendix A does not say that `abstract type alias` parses.**
- `AbstractDecl = "abstract" TypeDecl` does not derive it. The parser accepts it (`abstract_declaration/3` → `type_declaration/3` → an alias), and §11.5 (toolchain.md:433) gives its refusal, which the build prints as stated: `Q is an alias, which has no constructor for `abstract` to hide`.
- **Fix:** add to the paragraph after the grammar: "`abstract` before an `AliasDecl` parses, and §11.5 refuses it."

**6. Changed behaviors no test holds.** I checked each by building a changed copy in my scratch directory and running the module's tests.
- **The doc-block check's type-head refinement** (`ern_parser.erl` around line 303, `is_type_head`/`is_declaration_head` in `check_docs_attached/3`).
  - With a naive check in its place (any `type` at depth 0 opens a type), every parser test still passes.
  - The assertion meant for it, `g(type,\n/// X.\nX)`, sits inside parentheses at depth 1, so it tests nothing.
  - Four inputs differ, among them: `fn f(type : Int) : Int = type +\n/// X.\nX` gives "a doc block documents nothing here" with the refinement, and "expected an expression instead of a doc block" without it.
  - **Fix:** use that input in `words_after_a_body_test`.
- **`ern_descriptor.erl:107`, `#type_info{constructors = []} -> never`.** Removing it fails no emitter test, and I found no output it changes.
- **`on_dot_line` with an operator on the later line** (the non-ident clauses of `member/1`, `declaration_name/1`, `qualified/3` and `calls/2`) is not tested.

#### Clarity

**7. A backtracking parse in the parser, against its header and principle 4.**
- **Place:** `ern_parser.erl:826–840`, `type_or_none/2` and `is_annotation_ended/1`. To decide whether `receiving` after `a=` is a mark, the parser parses a whole type speculatively inside `try`/`catch`. The module header says "no backtracking".
- A bounded rule passes every parser test (I built it in my scratch directory): treat it as a mark where `receiving` is followed by a type name, by `#(`, or by an identifier that is not a declaration word. Both functions then go.
- **Fix:** use that two-token rule.

**8. The `.` check is written at twelve sites.**
- `on_dot_line/2` is called in `member` (twice), `declaration_name` (twice), `let_name`, `qualified` (three times, with one text), `calls` (twice) and `path_segments`.
- One pass over the tokens, refusing any `.` whose next token stands on a later line, would state Appendix A's sentence in one place.
- At least, compute the `Expected` text once in `member/1` and `declaration_name/1`.

**9. `type_declaration/3`'s type-name arm calls `expect(Rest2, '=')` only for its throw** (`ern_parser.erl:505`). If it ever returned, the triple match would fail. **Fix:** `expected_instead("`=`", hd(Rest2))`.

**10. The glossary's Derives entry is stale.**
- **Place:** `docs/code_glossary.md:36` says "§3.5's `derives compare`".
- The field is now `{compare | equality, Span}`.
- **Fix:** "§3.5's and §4.4's `derives compare` and `derives equality`, the word and its span".

**11. The four declaration words are listed in four places that must agree.**
- `?DECLARATION_WORDS`, `[type, abstract, foreign]` inside `is_declaration_head`, and two copies in `ern_shell.erl:769` and `:777`.
- **Fix:** export `ern_parser:is_declaration_word/1` and use it in the shell.

**12. Repeated forms that must agree.**
- Formatter: the parameters template in `type_declaration/3` and `alias_declaration/2`.
- Parser: the head parse in `type_declaration` and `alias_declaration` (name, name span, type variables, parameters and their spans).
- **Fix:** one helper each.

**13. The lexer's comment over `?RESERVED` (`ern_lexer.erl:46`) says "the thirteen reserved words" above a list of eleven.** **Fix:** "the reserved words but `true` and `false`, which `word_token/3` makes tokens of their own".

**14. The formatter's `token/1` comment (`ern_format.erl:332`) names three of the eight words now read as an `ident`.** **Fix:** say "a word read by its position (report §2.4)".

**15. In `ern_docs.erl:240`, `text(type_text(...))` is a no-op.** `laid_out/1` already returns a binary, and the alias clause beside it has no `text`. **Fix:** drop `text`.

**16. Two test comments restate the report** (from `restated.txt`, unchanged since v0.13.0): `ern_lexer_tests.erl:36` restates §2.1 in 32 words, and `ern_format_tests.erl:211` restates §11.6 in 29. **Fix:** cite the section and say in the test's own words what it holds.

**17. `ern format` and the Emacs mode disagree about an `=` after a comment in a head.**
- The new `no_constructor_test` fixes `type U // why` / `= A | B` with the `=` in column 0. The Emacs mode moves that line to column 4.
- It already did the same for `fn f() // c` and `let x // c` (I checked all three in batch Emacs).
- Only someone who puts a comment between a head and its `=` meets it. **Fix:** teach `ernest--operator-line-p` that a lone `=` after a head's line comment stays at column 0, or decide the column in §11.6.

#### Where the language made writing Ernest harder

None. The only Ernest I wrote was the short programs above.

#### Kept although a later rule removed its reason

- **`is_after_closing_dot/1`'s third clause** (`ern_parser.erl:1441`, `-> is_first_of_line(Token)`). Both callers now call `on_dot_line` first, so a token on a later line never reaches it. The comment in `calls/2`'s second clause about "a later line's first token" is left over too. **Fix:** make the clause `-> false` and trim the comment.

#### Changed behaviors against the report

Each agrees with the report except as noted:
- **Lexer and parser:** §2.4's 13 reserved words and 8 read by position.
- **No-constructor types:** §3.5, §4.3 and Appendix A, including `type T` and then `= A | B` on the next line.
- **`derives equality`:** §3.5 and §4.4. The report has no text for the `,` refusal or its help, nor for "`derives` names compare or equality, not …".
- **`derives` with nothing to derive:** after a type with no constructor, and after an alias, as §11.5 (toolchain.md:429, 433) writes it.
- **Aliases:** §3.12 and Appendix A; see 5 for `abstract type alias`.
- **The token after a `.`:** Appendix A and the §11.5 table.
- **An input that opens with `=`:** its help is shell.md §11.2.9's.
- **`continues_name`:** §11.2.2.
- **Formatter:** §11.6, the alias body rule and the no-constructor types.
- **Doc pages:** §11.4. I checked with `ern doc`: an alias shows as `type alias Boxes = List(Box)`, a dependent writes `List(Other.Box)`, `((Int) -> Int) receiving Int`, `abstract type Stack(a) derives equality`, and `Prelude.Optional(Int)` where the module hides the prelude's name.
- **Boundary for no-constructor types and `Process`:** §8.4, except finding 1.
- **`runEach` caller-sited:** E.21; `ern_system_module_tests` holds it.

#### New tests: would they fail without their change?

**Lexer:**
- **Hold their change:** `words_read_by_position_test`, `word_read_by_position_in_hole_test` and `hello_program_test`.
- **Does not on its own:** `reserved_words_test` lists only the eleven words.

**Parser (all hold except where noted):**
- **Shown failing with the change taken out:** `words_read_at_their_places_test` and `words_after_a_body_test` (the juxtaposition exception), `mark_before_a_word_read_by_position_test` (both the `receiving` rule and the `needs .` rule), `the_token_after_a_dot_test`, `an_input_opening_with_equals_test` and `type_name_after_a_head_test`.
- **Hold by reading:** `alias_declaration_test`, `words_read_by_position_as_names_test`, `no_constructor_declaration_test`, `derives_without_constructors_test`, `derives_test` and `derives_one_word_test`.
- **Exception:** the doc-check assertion in `words_after_a_body_test` does not hold its refinement (finding 6).

**Formatter:**
- **Hold by reading:** `words_read_by_position_test`, `alias_test`, `no_constructor_test` and the `types_test` additions.

**Emitter:**
- **Shown failing with the change taken out:** `no_constructor_boundary_test` (with the new clause in `described/4` removed) and `check_process_given_back_is_the_target_test` (with `is_plain(process)` removed).
- **Hold by reading:** `docs_chunk_alias_test` and `words_read_by_position_run_test`.
- **Test code outside my part:** `interface_aliases_test`, `local_group_runs_test` and the checker and runtime tests.
- **No code change in my part to take out:** `foreign_answer_at_a_type_variable_unchecked_test` holds behavior that already existed.

#### What I read and what I did not

**Read:**
- The whole C1 diff, and each changed function in its file: `ern_parser.erl` (declarations, the doc check, `.` handling, juxtaposition, marks), `ern_lexer.erl`'s reserved list, `ern_format.erl`'s declaration templates, all of `ern_docs.erl`, the descriptor parts of `ern_descriptor.erl` and `ern_emitter.erl`, and the changed parts of `ernest-mode.el`. Also their tests.
- `docs/code_style.md`, the compiler group of `docs/code_glossary.md`, and report §0, §2, §3.4–3.8, §3.10, §3.12, §4.3–4.4, §8.4, Appendix A, §11.4, §11.5, §11.6 and shell.md §11.2.2 and §11.2.9.

**Ran,** one at a time in `/tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/rel014/scratch/C1`:
- programs with `CLONE/bin/ern`;
- the parser, lexer, formatter and emitter test modules through my own runner. The only failures were tests that read files relative to the clone;
- changed copies of the parser, emitter and descriptor;
- the Emacs `color`, `half_typed` and `reindent` tests on a copy of the mode, all passing, plus my own probes.

**Not read:** the log, the plan, the checker's and the runtime's changes, which the emitter's new runtime tests exercise, and `test/ern_docs_tests.erl`. I did not run `typing.el` or any `make` target.

No process of mine is left running. The `epmd` that is running started the day before.

### Reader C2 (checker) report, release review before 0.14.0. I read commit eef1ef4e in the clone. Every program below I ran with CLONE/bin/ern in my scratch directory, `.../rel014/scratch/C2/t/<name>/main.ern`. "Exit" is ern's exit status.


#### Defects

**1. A forward call between local fns ties the caller to the callee. A block is refused where its reordering, or the same fns at top level, builds.**

- **Place:** `ern_typecheck.erl`, `infer_statements/6` and `release/3` (about lines 8700–8760).
- **Quote:** the comment on `release/3` says "every waiting fn whose dependencies are all checked ends, together, as a top-level group does".
- **What is wrong:** local fns are inferred in the order they are declared. A call to a later local fn is therefore checked at that fn's placeholder, which is monomorphic. The caller then waits and ends together with the callee, even when the callee does not name the caller back.
  - §3.9 orders a module's definitions "each after the definitions it names". Only "a group of definitions that name one another" is inferred and ends together.
  - §5.4 says only that a local fn "is visible throughout" its block. Nowhere does the report say that declaration order changes a program's type.
- **Shown, k1:**
  ```
  fn top() : #(Int, String) = {
      fn both() = #(same(1), same("x"));
      fn same(x) = x;
      both()
  }
  ```
  It is refused: "main.ern:2:33: the argument of a recursive call does not fit same at its own type: expected Int, found String", with the help "declare a second function for the call at another type". The call is not recursive. With `same` declared first (k2), it builds (exit 0).
- **Shown, f4:** the part this release changed.
  ```
  fn top() : Unit = {
      fn starter() = spawn(fn() = loop());
      fn loop() = receive { x -> loop() };
      let _ = starter();
      Unit
  }
  ```
  It is refused: "main.ern:3:17: a function with mailbox Never cannot receive". `starter`'s post checks run first, in declared order, and close the spawn's mailbox to Never. That mailbox is `loop`'s own. Two variants build (exit 0):
  - the same block with `loop` declared first (f5);
  - the top-level twin, `fn starter() = spawn(fn() = loop())` and `fn loop() = receive { x -> loop() }` (f3).
- **Tests:** `local_group_ends_together_test` holds only the case where a `send` fixes the mailbox. The f4 case, where nothing fixes it, is held by no test.
- **Before this release:** k1's behavior predates it. v0.13.0's code also inferred a block in declared order with placeholders. I read that code; I did not run it.
- **Fix:** infer a block's local fns as §3.9 infers a module's, each after the local fns it names, with only mutually naming fns ending together. This is a language decision, for the user.

**2. An alias is accepted as a fill's namespace.**

- **Place:** `ern_typecheck.erl`, `named_type_namespace/3` (about line 5165). It calls `own_type_name/2`, which returns an alias's name too (line 1265). The qualified branch goes through `lookup_type_name`, which answers `{alias, ...}` and also passes.
- **Report:** language.md:422, "An alias is no namespace and has no member (§4.5)".
- **Shown, d1:** builds, exit 0.
  ```
  type alias Ints = Int
  type Ops = Ops(compare : (Int, Int) -> Ordering, toString : (Int) -> String)
  fn f() : Ops = Ops(..Ints, =compare, toString = Int.toString)
  ```
- **Shown, d1b:** `Ops(..Ints)` is refused with "`Ops(..Ints)` lacks compare: Ints has no compare". That reads the alias as a namespace that lacks a field.
- **Shown, d1c:** in an expression, `Ints.compare(1, 2)` is refused with "no module Ints…". So the two places disagree.
- **Tests:** none. `fill_namespace_resolved_test` names no alias.
- **Fix:** in `named_type_namespace`, refuse a name that resolves to an alias, saying that an alias is no namespace.

**3. The help for a private `abstract type alias` drops `export`, and following it leads to a second refusal.**

- **Place:** `ern_typecheck.erl:676–682`, `abstract_alias/2`.
- **Quote:** `Written = [["export " || Export, not AtPrompt], "abstract type ", ...`
- **Report:** toolchain.md:433 writes the help as "`export abstract type Mat3 = Mat3(...)`, and at the prompt without `export`". So `export` is always written outside the prompt, whatever the declaration wrote. The code's comment ("`export` as the declaration writes it but at the prompt") states the code, not the report.
- **Shown, d2:** `abstract type alias Mat3 = Int` gets the help "a type that hides what it holds has a constructor, `abstract type Mat3 = Mat3(...)`". Following it (d2b, `abstract type Mat3 = Mat3(Int)`) is refused: "Mat3 is an abstract type the module keeps private, which hides its constructors from no module".
- **Test:** `abstract_alias_test` checks only `export abstract type alias`. I ran the test with the fix applied as a mutant, and it still passed. No test holds the private case.
- **Fix:** `["export " || not AtPrompt]`.

**4. The help for a constructor field that should take a function that receives writes `type Handler(e) = ...` and drops `export abstract`.**

- **Place:** `ern_typecheck.erl`, `written_help({field, ...})`, about line 10800. It writes `"`type " ++ Name ++ "(" ...`.
- **Report:** §11.5 (toolchain, the paragraph after "let it take a function that receives") gives only a plain type's example. Its sentence is silent on `export` and `abstract`.
- **Shown, h4:** for `export abstract type Handler = Handler(run : (Int) -> Int)` with `export fn go() : Handler receiving Msg = Handler(run = waiting)`, the help is "`type Handler(e) = Handler(run : (Int) -> Int receiving e)` lets it hold a function that receives". Following it as written (h4b) gives "go is exported and its type names Handler, which this module keeps private".
- **Tests:** none for an exported or abstract type.
- **Fix:** write the declaration's own `export`, and `abstract` where it has one (at the prompt without `export`), and add a sentence to §11.5. This is the same family as finding 3.

#### Clarity

**5. `equality_leaf/2` mixes a boolean and a record in one `case`.**

- **Place:** about line 10870.
- **Quote:** `case lists:member(QualifiedName, Checking) orelse is_own_type(QualifiedName, Env) orelse described_type(QualifiedName, Env) of #type_info{abstract = true, ...}`
- **What is wrong:** `true` falls to `_ -> inside` only by accident of the pattern.
- **Fix:** `case lists:member(...) orelse is_own_type(...) of true -> inside; false -> case described_type(...) of ... end end`.

**6. `no_alias/2` no longer says its work.**

- **Place:** `ern_typecheck.erl:592`. Also its call at line 417, the comment in `one_positional_field` at line 623 ("where no_alias/2 found no alias"), and the test `no_alias_test` (tests line 4111).
- **What is wrong:** the name comes from v0.13.0's §3.1, "There are no type aliases", which item 244 removed. The function now refuses a lone constructor named as a type or an alias in scope.
- **Fix:** rename it `constructor_named_as_type`, and its test to match.

**7. `abstract_without_constructor/2` also refuses an abstract alias (line 645), so its name understates its work.**

- **Fix:** rename it `abstract_hides_nothing`.

**8. The glossary's Derives entry is stale.**

- **Place:** `docs/code_glossary.md:36`.
- **Quote:** "**Derives**: §3.5's `derives compare`".
- **What is wrong:** `derives` is now `{compare, Span} | {equality, Span}` on `#type_declaration{}`, and `compare | equality` on `#type_info{}`.
- **Fix:** name `derives equality` (§3.10) beside it.

**9. Where two parameters both need `receiving`, the help names one per build.**

- **Shown, h3:** `fn pair(f : (Int) -> Int, g : (Int) -> Int)` given `waiting` twice names only `f`. After that fix (h3b), a second build names `g`.
- **Report:** §11.5 reads "the parameter's function type", singular, so this does not diverge from the report. It is two rounds where one could do.
- **Fix:** optional; write every parameter the call's arguments need in one help.

#### Where Ernest made the writing harder

**10.** I wrote `n <- o;` in a block and got "expected `;` or `}` instead of `<-`", with the help "`<-` is one token; write `a < -1` to compare with a negative number". The right form is `let n <- o`, and the help does not name it. This is the parser's, outside my part, and I note it only. Fix: where the left of `<-` is a pattern at a statement's start, the help writes `let n <- o`.

#### Kept for a reason a later rule removed

- `no_alias/2`, `no_alias_test` and the comment in `one_positional_field` (finding 6). They were named for "There are no type aliases" (v0.13.0 language.md:242), which item 244 removed. The check itself still has its reason, §3.1's constructor-name rule. Only the names are stale.

#### New tests against their changes

I ran three tests as mutants, with the clone's code path in my scratch directory:

| Mutation | Test | Result |
|---|---|---|
| `release/3` made to release every waiting fn at once, so each member ends alone | `local_group_ends_together_test` | fails, so it holds its change |
| The `rigid_kept` check removed from `member_at` | `rigid_variable_at_own_argument_member_test` | fails, so it holds its change |
| The fix from finding 3 applied | `abstract_alias_test` | still passes, so the private case is unheld |

I did not run the other 64 new tests as mutants. I read each of them and its comment, and I do not vouch for them.

Changed behaviors no test holds:
- the private `abstract type alias` help (3);
- an alias as a fill's namespace (2);
- a local fn that names only a later one, with nothing fixing the spawn's mailbox (1);
- the field help on an exported or abstract type (4).

#### Listings

- **clones.txt:** `ern_typecheck_tests.erl:6647–6694` is rows of the case table in `leaf_placement_test`. Each row is a distinct case, so there is no finding.
- **restated.txt:** I read the four `ern_typecheck.erl` comments it names, at lines 2711, 2734, 10655 and 11040. Each still holds for its code, so there is no finding. I did not read the `ern_resolve.erl`, `ern_scope.erl` and test-file entries closely.
- **slowest.txt:** it lists no checker test.

#### Checked and fine

- An alias in `derives compare`, and an alias of `Map(k, Int)` (the key restriction kept).
- An alias that hides the prelude's `Path` is labeled.
- A failed alias's uses give no crash.
- Across two modules, `==` on another module's abstract type is refused, and so are a type holding it and `derives equality` over it, each with the `derives equality` help.
- A mutually recursive local spawn and receive pair is refused as its top-level twin is (g2, g3).
- The parameter helps lead to programs that build (h1b).
- A private member reached through a shared namespace is refused as private (i1).
- The alias arity error.
- `Process.runEach` has its test.

I started no background process, and none from my scratch directory is left (checked with `ps`).

#### What I read, and what I did not

**Read:**
- C2.md and common.md.
- The checker's lines of the four listings.
- The whole diff (written to `scratch/C2/full.diff`, 6008 lines), sources and tests.
- `docs/code_style.md`, and the compiler group of `docs/code_glossary.md`.
- language.md §3.1, §3.4–§3.12, §4.2–§4.6, §4.9, §5.4–§5.6, §6.2 and §6.8.
- toolchain.md §11.5, and the alias lines in §11.1 and §11.4.
- Each changed function in `ern_typecheck.erl`, `ern_types.erl`, `ern_interface.erl`, `ern_resolve.erl`, `ern_prelude.erl` and `ern_canonical.erl`, with the callers I needed.
- v0.13.0's `ern_typecheck.erl`, for `release/3` and `no_alias`.

**Ran:** the checker test module once, early: 234 passed. Three failed (`ets_table_bound_test`, `stated_errors_test`, `modules_example_test`) on enoent and an empty LibraryInterfaces, which come from the working directory, not from a defect.

**Not read:** the log and the plan (by the brief); the shell and cli tests, except a grep for coverage; `ern_scope.erl` beyond its listed line.

**Not run:** v0.13.0's binary. What I say about v0.13.0's behavior comes from reading its code.

### Reader C4a: the runtime, without its sockets, files, host programs and helper, at eef1ef4e against v0.13.0.


The most serious finding is new in 0.14.0. Under a flood of messages, `Test.reaches` keeps its caller waiting far past its milliseconds: 40 times over in one run, and in another it had not answered after 150 s. Second, a `Process` that foreign code sends by host identity is monitored as the check's process again, since `ask_monitor` and `demonitor` dropped `process_of` after v0.13.0. Every process I started has ended. The one `epmd` still running started on Dec 11, before this review, and is not mine. I edited nothing in the clone.

Scratch directory: /tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/rel014/scratch/C4a (programs under p1 to p5, probe/c4a_probe_tests.erl, refs.escript, unit.sh). CLONE below is /tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/clone.

#### Defects

1. **`Test.reaches` overruns its milliseconds when the trace outpaces its tracer.**
   - Place: CLONE/src/runtime/ern_rt.erl:3291-3320, `held_still/3` and `traces_taken/1`, reached from `statuses_answered/1`. The code is new in 0.14.0.
   - Quote: `traces_taken(Tracing) -> receive {trace, Pid, Event, _} -> traces_taken(...) ... after 0 -> Tracing end.`
   - What is wrong: the read drains the tracer's mailbox to empty and checks no deadline. A process that takes messages as fast as the host delivers them keeps that mailbox full, so the answer, `TimeOver` included, comes seconds after `ms`. Report library.md:1094 says: "Where `ms` milliseconds pass from the call with no ask of `check` passing, it answers `Failed("got ss")`".
   - Shown by p3/busy.ern: a taker receives ticks from a sender, and `Test.reaches([taker], fn(_) = false, 300)` is timed.
     - With a 1 ms pause between sends: `gap 1: 300 ms, failed`, twice.
     - With no pause: `gap 0: 4374 ms, failed`.
     - With the pauses [0,1,0,1,0]: no answer within 150 s, and I stopped it by its process number.
   - Shown by my Erlang probe (probe/c4a_probe_tests.erl), which uses `tracing_begun` and `next_answer` with ms = 300. Two seconds in, the tracer's mailbox held `403891` messages and it sat in `erts_internal:await_result/1`. The answer was `{done,{2,timeover},11663,…}`: `TimeOver` came 11,663 ms after the call, after two `Read` answers.
   - Not shown: the first answer, and `ms` ≤ 0, go through the same unbounded read.
   - Fix: `held_still` and `traces_taken` check the deadline and answer `TimeOver` once it passes, and take only the trace messages delivered before the `trace:delivered` marker.

2. **§8.4: a check's `Process` that foreign code sends by host identity is monitored as the check's process.**
   - Place: CLONE/src/runtime/ern_rt.erl:1657-1677, `ask_monitor/2` and `demonitor/1`.
   - Quote: `Reaper ! {monitor, Process, current(), erlang:self(), Monitor, Ref}`. v0.13.0 passed `process_of(Process)` here. The comment now says such a `Process` "was given on another node".
   - What is wrong: `ern_boundary:arm(process, …)` maps a `Process` only where it crosses a check. One that arrives in a raw message to the caller's host identity stays the check's process. Report language.md §8.4: "A `Process` foreign code gives that names a check's process (§10) is the process behind the check on the check's node".
   - Shown by p4/rawprocess.ern:
     ```
     crossed is the target: true
     sent is the target: false
     status of sent: false
     monitor of sent told Returned
     ```
     The target was `kill`ed, so its own `Down` would say `Killed`.
   - Fix: keep `process_of` in `ask_monitor` and `demonitor`, or narrow §8.4's sentence to a `Process` that crosses a check (the user decides).

3. **A boundary fault names an internal fun for the program's own function.**
   - Place: CLONE/src/runtime/ern_boundary.erl:350-370, `program_name/1` and `wrapped/1`.
   - Quote: `case ern_code:value_text(Function) of`
   - What is wrong: when the program's own function goes out to foreign code and comes back into an argument check, it is named by the host's name for the boundary's wrapper. This was the same in v0.13.0, and the comment acknowledges it.
   - Shown by p1/cameback.ern: `Cameback.main faulted: an argument of ern@cameback:'-$type_2/0-fun-0-'/1 from foreign code does not match Int`. By contrast, p1/fnname.ern names a foreign-given function correctly: `an argument of erlang:abs/1 from foreign code does not match Int`.
   - Fix: unwrap the wrapper once more and try `value_text`, which would give `Cameback.double`, or state the host name in §8.4.

4. **Comments that name functions that do not exist.** My refs.escript checks every `Name/Arity` in a comment against the built beams.
   - New in this release:
     - ern_rt.erl:3487 `(watched_read/2)`: no such function. It means `held_still/3` or `status_of/2`.
     - ern_stdin.erl:80 `shell_holds/0`: it moved and is now `ern_rt:shell_holds/0`.
     - test/ern_waits.erl:537 `reaper_loop/2`: it is `ern_rt`'s.
   - Pre-existing:
     - ern_rt.erl:2116 `fresh_run/1`: it is now `fresh_run/2`.
     - ern_rt.erl:4877 `ern_tty:read_loop/2`: there is no such function; the reader is `reader/2`.
     - ern_boundary.erl:154 `met/3`: it is `ern_rt`'s.
   - Fix: qualify each name or correct it.

#### Clarity and names

5. **`Waits` names an alias.**
   - Place: ern_rt.erl:6387 in `ask_restart/1`.
   - Quote: `[_, {_, Waits}] when is_reference(Waits) -> Waits ! {Waits, restart, Alias, Number}`
   - What is wrong: the value read from the `ASK_ALIAS` key is an alias, and the next clause's `Alias` is a different one.
   - Fix: rename it `AskAlias`.

6. **`kill_started` and `started_killed` swap the same two words for different work.**
   - Place: ern_rt.erl:2967-2980.
   - What is wrong: the first marks the roots and then kills; the second only kills, recursively.
   - Fix: rename the second `spawns_killed/1`.

7. **`captures_ended` enters `FOREIGN` a second time.**
   - Place: ern_streams.erl:272-275.
   - Quote: `ern_rt:entered_foreign()`, "as the restart that asks it is (ern_rt:fresh_run/2)".
   - What is wrong: its only caller, `fresh_run/2`, already holds `FOREIGN`. I believe the nested entry is kept because ern_style_tests' `-receives` rule asks each wait to declare its kind.
   - Fix: say so in the comment, or have the rule accept a wait under its caller's entry.

8. **The same Ernest helper is written out nine times in ern_supervisor_tests.erl.**
   - Place: test/ern_supervisor_tests.erl:40-55, 123, 354, 527, 535, 764, 899 and 1050.
   - Quote: `| None -> match Process.status(Process.fromAddress(c)) { Some(_) -> askUntil(c) | None -> fault("the callee has ended") }`
   - Fix: one `-define` beside `?LIMIT`.

9. **A test helper keeps a branch no test machine runs.**
   - Place: test/ern_waits.erl:376-420, `number_watched/1`.
   - Quote: "The kqueue's watch is written and not yet run, since no machine here runs macOS."
   - What is wrong: docs/development.md:187 says the tests need Linux, so the kqueue branch is code that has never run.
   - Fix: drop the kqueue branch and keep the pidfd one.

#### Report silences

- `is_standing/3` (ern_rt.erl:2070): a spawn whose spawner's chain was killed starts nothing. No report sentence says so. I could not show the race with a program.

#### Behavior checked against the report, and matching

- §6.9 restart and the resources the old run opened (p2/restartends.ern): `first run owned 1 … old file: Killed / second run owned 1 / old ended, before lives, new lives`.
- E.24 `Test.ends` and `Test.reaches` (p3/endstest.ern): `8 cases, 0 failed`, and the `Down` arrives before the message sent after `ends`: `down,hello`.
- E.21 `subscribeFaults` (p5 in a shell): an input's own fault is not told, and a fault of a process the input spawned is told (`subscriber told: $Session1.input 5:1: division by zero`). This matches "each session's own (§11.2) … excepted" and the glossary's "session's own process … or an input's".
- library.md:252-256: `foreign_lacked`'s refused-load text is held by ern_nodes_tests.erl:7548.

#### Tests: would each fail without its change?

For each test I took the change out of a scratch copy of ern_rt.erl, compiled it, and ran the test by EUnit in my scratch directory.

| Test | Change taken out | Result |
|---|---|---|
| `sessions_own_fault_told_to_no_one_test` | the `Own =:= session orelse` guard in `report/6` | fails: got extra `{<<"S.own:4">>,false},{<<"S.own:4">>,true}` |
| `kept_subscriptions_end_test` | `held_ended`'s `faults_ended` and `TERMINATING` delete | fails: EUnit canceled it at its time limit |
| `refused_load_ends_a_relay_test` | `is_standing` forced true | fails in 3 of 3 runs |
| `reaches_asks_nothing_of_resting_processes_test` | `read_directly`'s two reads merged into one | passed 5 of 5 |

The last test does not hold `read_directly`'s order, as its own comment admits ("that check seldom fails without it"). Unchanged, the four new tests above and `attached_sessions_own_exit_faults_test` pass ("All 5 tests passed"), and ern_waits_tests passes ("All 4 tests passed").

I did not take out the change behind `attached_sessions_own_exit_faults_test`, or behind the new tests in ern_restart_ends_tests and ern_system_module_tests.

Changed behavior that no test in my part holds:
- `Test.reaches`'s limit under load (finding 1).
- The monitor of a host-sent check `Process` (finding 2).
- `tell/4`'s `monitor(Callee)`, which the terminating tests hold only indirectly.

Held only outside my part: `wrapped/3`'s `{Pid, unknown}` row and `ends_asked`'s branches, by ern_cli_tests.erl:5306-5520's "late" and timeout cases.

#### Kept for a reason a later rule removed

- Finding 7's second `FOREIGN` entry, if the style rule no longer requires it.
- Finding 9's kqueue branch.
- I found nothing else.

#### Where Ernest made the work harder

- `List.length` does not exist; it is `List.size`.
- `()` is not `Unit`.
- A `receive` cannot hold only `after`, so waiting forever needed `type Idle = Wake`.
- `Down(=reason, ..)` was refused, and so was `Saw(_)` on a constructor with named fields (`Saw(down = _)` is needed).
- `Test.Failed`, `Test.Passed` and `Process.Receiving` must be qualified.
- The type is `Optional`, not `Option`.
- `after` is reserved and cannot name a binding.
- `Foreign.term` of a tuple gives a host tuple, so I had to pass a list instead.
- `restarting(...)` returns a function that must then be called with `()`.

#### What I read and what I did not

Read:
- The diff `c4a_runtime.diff`.
- Whole, or each changed function whole: ern_rt.erl, ern_boundary.erl, ern_code.erl (`value_text`), ern_peer.erl (`foreign_lacked`), ern_clock.erl, ern_stdin.erl, ern_streams.erl, ern_tty.erl, ern_show.erl and include/ern_rt.hrl.
- The diffs of ern_waits.erl, ern_supervisor_tests.erl, ern_restart_tests.erl, ern_terminating_tests.erl and ern_show_tests.erl, and the new tests named above in ern_rt_tests.erl.
- docs/code_style.md and the glossary's runtime group.
- Report §6.9, §8.4, §11.2, §11.2.16, §12.3 and E.17, E.18, E.21, E.24, E.28.
- My part's lines of the four listings. The `ern_laws_tests` clones are unchanged since v0.13.0, which I took as tables, not copies. The `slowest` listing has no entry in my part.

Not read:
- The 718 lines of ern_restart_ends_tests.erl in full.
- The whole new part of ern_system_module_tests.
- The restated-comment lines one by one. The longest, ern_rt.erl:6614 and 2321 and ern_boundary.erl:439, quote §6.9, §8.7 and §8.4 accurately.

### Reader C4b: the runtime's sockets, files and host programs, eef1ef4e against v0.13.0


I ran everything from my scratch directory `/tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/rel014/scratch/C4b`:
- **Programs:** the Ernest programs under `restart/`, `close/` and `ll/`.
- **Test runs:** EUnit runs through `bin/unit.sh`, each a separate `erl` run with its own HOME and ERN_TEST_DIR. No make.
- **Mutants:** each is the clone's module with one change, put ahead of the clone's by `-pa` (`mut/M*/ebin`). The ern runs use `bin/ernm.sh`, which is `bin/ern`'s command line with that `-pa`. `mut/M0` is v0.13.0's `ern_tcp.erl` and `ern_tls_transport.erl`.

Every process I started has ended: `ps` shows none, and no `sleep` or `ern_exec` is left.

#### Defects

**1. No test holds the §6.9 rule that a running program opened before the old run outlives the restart.**
- **Place:** `src/runtime/ern_os.erl`, `wait_for_start`, the `ern_rt:opened_now(erlang:self())` call.
- **Report:** §6.9, "A resource that the process opened before the old run began lives on".
- **What is wrong:** with that call taken out (mutant M6), all 15 tests of `ern_restart_ends_tests` pass. So do `ern_os_tests`' `restarted_reader_reads_every_piece`, `restarted_run_kills_its_program` and `restarted_start_kills_its_program`.
- **Shown by:** `restart/before.ern` starts `sleep 100`, then enters `restarting` and faults once.
  - The clone prints `run 1: Process.owned lists 1` and then `the program started before the run still lives`.
  - M6 prints `the program started before the run ended: Killed`.
- For comparison, the same call taken out of `ern_fs` fails 3 tests and out of `ern_tcp` fails 1 (`opened_before_lives_on_though_held_test_`).
- **Fix:** add a running program to `opened_before_lives_on_though_held_test_`.

**2. The closer now waits on the host instead of polling, and no test holds that change.**
- **Place:** `src/runtime/test/ern_tcp_tests.erl`, `socket_closes_after_its_last_byte_test_`, `tls_socket_closes_after_its_last_byte_test_` and `close_answers_soon_after_its_bytes_test_`.
- **Quote:** "Written first, a regression test: the socket looked at what the host held once a second, and the close answered a second after its end".
- **What is wrong:** all three pass with v0.13.0's `ern_tcp.erl` and `ern_tls_transport.erl` (M0).
  - v0.13.0's closer looked again at intervals that grew from 1 ms to 1 s (its `LINGER_CHECK`).
  - The tests bound the close at 500 ms, or not at all.
- **Shown by:** `close/late.ern`, where the far end reads 16 MiB after 3.5 s.
  - The clone: `close took 3412 ms, answered -5 ms after the far end's last byte`.
  - v0.13.0's closer (M0): `close took 3537 ms, answered 135 ms after the far end's last byte`.
  - The far end read every byte and the close in both.
- The waiting form is held only by the tests whose helpers read function names: `waits_for_its_waiter/1` waits for `{ern_tcp, waited, 4}`, and `answer_without_a_step_asks_nothing_test_`.
- **Fix:** have one test trace the closer while the far end takes nothing, and hold that it wakes only on its waiter's answers. Also say in these comments that the regression they name is not v0.13.0's.

**3. No test holds that the TLS transport's shutdown now shuts nothing.**
- **Place:** `src/runtime/ern_tls_transport.erl:52-53`.
- **Quote:** `shutdown(Socket, read_write) -> ern_tcp:emptied(Socket);`
- **What is wrong:** the change was made because inet_drv drops a pending shutdown's queue, and with it the `close_notify` record, when the waiter's send arrives. With `gen_tcp:shutdown(Socket, read_write)` put back (M7):
  - `tls_socket_closes_after_its_last_byte_test_` and `tls_closed_socket_sends_what_it_took_test_` pass;
  - `close/tlsclose.erc` prints the same as the clone.
- **Not shown:** I found no run that loses the record. It needs the record to be held at the moment the host's queue empties.
- By contrast, the TCP `shutdown(write)` taken out of `close_socket/3` is held. With it put back (M9), `socket_closes_after_its_last_byte_test_` and `close_answers_soon_after_its_bytes_test_` fail, the far end reading 6144 of 4194304 bytes.
- **Fix:** a test whose far end stalls with the kernel's buffers full just as the host's queue empties; or else accept that the removal is unheld.

**4. The comments on the waiter's fallback understate what it costs.**
- **Place:** `ern_tcp.erl:1514-1519` (`waiter/3`) and `1409-1412` (`lingering/4`).
- **Quote:** "were it to stop, the host would answer at once, and the closer waits for its bound".
- **What is wrong:**
  - It would be ssl, not the host, that answers at once: `tls_socket:send(tls_socket_tcp, _, [], _) -> ok` already drops an empty send for ssl's own transport.
  - Every close over TLS would then end only at its 5-second bound, with a reset, even where the far end took every byte. E.18 says the far end "reads the connection's close straight after the last of them".
- **Shown by:** a transport whose `send(_, []) -> ok` (M8), running `close/tlsclose.erc`:
  - M8: `close took 5003 ms, answered 4095 ms after the far end's last byte ... then closed 4096 ms after its last byte`;
  - the clone: `close took 890 ms ... closed 1 ms after`.
- **Already guarded:** `tls_closed_socket_sends_what_it_took_test_` fails under M8 (`{expected,{4194304,{error,closed}}},{value,none}`). So an OTP update that drops the empty send is caught.
- **Fix:** say that a TLS close would then reset at its bound, and that `tls_closed_socket_sends_what_it_took_test_` fails first.

**5. The comment on the first ask over TLS overstates what raising the watermarks does.**
- **Place:** `ern_tcp.erl:1394-1399` (`first_asking/1`).
- **Quote:** "under them the host takes it and every send after it at once".
- **What is wrong:** setting a watermark does not clear a port that is already busy. In `/usr/local/src/otp_src_29.1.3/erts/emulator/drivers/common/inet_drv.c:7043-7068`, the `HIWTRMRK` and `LOWTRMRK` cases set `high` and `low` and nothing else. A sender suspended on a busy port goes on only at the next dequeue, when the far end takes bytes.
- **Not shown** by a program; read from the source.
- **Fix:** "under them the host takes it once it next gives the kernel bytes, and every send after it at once".

**6. A comment still has the TLS transport's shutdown dropping bytes "first".**
- **Place:** `ern_tcp.erl:30-32`.
- **Quote:** "its shutdown of both ways and its close first drop what has arrived unread".
- **What is wrong:** the shutdown now only drops and shuts nothing (`ern_tls_transport.erl:12`, "The shutdown shuts nothing").
- **Fix:** "its shutdown of both ways drops what has arrived unread and shuts nothing, and its close drops it first".

**7. Two comments say the waiter is made at the first wait; it is made at the first ask.**
- **Place:** `ern_tcp.erl:80-81` (`#closing{}`), and `ern_tcp_tests.erl:5706` (`waiter_of/1`).
- **Quote:** "its waiter, made at its first wait".
- **What is wrong:** `with_waiter/1` ("which it makes at its first ask") and `asked/5` ("The waiter is made at the first ask") make it before `waited/4` runs.
- **Fix:** "made at its first ask", in both places.

**8. A comment cites a function by an arity it no longer has.**
- **Place:** `src/runtime/test/ern_open_file_tests.erl:461`.
- **Quote:** "(waits_for_requests/1)".
- **What is wrong:** the function is `waits_for_requests/2` (line 401).
- **Fix:** `/2`.

**9. `ern_rt:stop/1`'s comment omits the closer's waiter.**
- **Place:** `src/runtime/ern_rt.erl`, `stop/1`'s comment (another reader's module; the use is my part's).
- **Quote:** "and a socket's and a program's writer (ern_tcp, ern_os)".
- **What is wrong:** the closer's waiter is now stopped through it too (`ern_tcp.erl:1388`).
- **Fix:** add "and a closer's waiter".

#### Clarity

**10. `held`, `Held` and `unheld` each name two unrelated things in `ern_tcp`.**
- `held/1` (line 700) is a CA file's certificates; `held/2` (line 1363) is the bytes the host holds.
- `{unheld, Held}` (lines 604-632) is the verify state that holds the file's certificates; `unheld` (lines 1401, 1461) is the ask under the largest watermarks.
- **Fix:** rename `held/1` to `certificates_of/1`, and the watermark ask to `largest`.

**11. `asked/1` and `asked/5` name two different asks.**
- `asked/1` (line 1601) is the host's socket asked for bytes; `asked/5` (line 1442) is the closer's waiter asked.
- **Fix:** rename `asked/5` to `waiter_asked/5`.

**12. `Asking` mixes two choices in one value.**
- Its values `unheld | under | stepped` say both which watermarks to set and whether an answer without a step asks again.
- `marks(_, Held)` takes `under` and `stepped` alike.
- **Fix:** split it into the kind of watermarks and a flag, or name the values `largest`, `under` and `on_step`.

**13. `Waiting` (line 1444) names a `#closing{}`.**
- **Quote:** `#closing{waiter = Waiter} = Waiting`.
- **What is wrong:** in this module `waiting` is a connection's reads, and the glossary keeps `Waiting` for a cycle's modules.
- **Fix:** `Closing1`.

**14. The new process is called the waiter, a name the glossary turns away.**
- The glossary's **Subscriber** entry reads "Not `Listener`, `Waiter`", and there is no entry for the closer's new process.
- **Fix:** add a **Waiter** entry beside **Closer**, or give the process another name.

**15. `Watched` holds a monitor reference.**
- **Place:** `ern_tcp.erl:1193`, `ern_os.erl:909`.
- **Quote:** `Watched = erlang:monitor(process, Owner)`.
- **What is wrong:** the glossary says "a `MonitorRef`, not `Watch`".
- **Fix:** `MonitorRef1`.

**16. A six-part message is a tuple where code_style asks for a record.**
- **Place:** `ern_tcp.erl:1289` and `1382`.
- **Quote:** `{close, Transport, Socket, Ending, Given, Ended}`.
- **What is wrong:** `closer/1` repacks it into a `#closing{}` straight away, and `code_style.md:34` says "A value of more than three parts is a record". The tuple predates this release; the change renamed one of its parts.
- **Fix:** send `{close, #closing{...}, Given}`.

**17. `marks(unheld, 0)` passes a value that is ignored.**
- **Place:** `ern_tcp.erl:1507`. The 0 is a dummy argument.
- **Fix:** a `marks(unheld)` clause, or a define.

**18. The LINGER comment does not say what "the two" are.**
- **Place:** `ern_tcp.erl:86-87`.
- **Quote:** "The closer waits on the host's watermarks between the two (lingering/4)".
- **Fix:** "...until the first of the two bounds it meets".

**19. A comment tells the change's history instead of the rule.**
- **Place:** `ern_tcp.erl:1245`.
- **Quote:** "ssl's close no longer waits for the far end's answer".
- **Fix:** "ssl's close waits for no answer of the far end's".

**20. Of the four `'$ern_run_ended'` clauses, two have no comment.**
- **Place:** `ern_tcp.erl:1113` and `ern_os.erl:439`, `561`, `867`.
- The clauses in `ern_os`'s `starting/3` and `over/2` lack the comment the other two carry.
- In `starting/3` the `true` branch cannot be reached, since "nothing else knows the process" yet.
- **Fix:** give the two the same §6.9 comment. In `starting/3`, say that no give can be on its way.

**21. Smaller comment slips in my part.**
- `ern_tcp.erl:1440`: the citation "; Report Appendix E.18, §12.5:" falls in the middle of a sentence.
- `ern_tcp_tests.erl:5185-5188`: "the waiter's case with the code" is a fragment, and "Some 12 seconds" disagrees with slowest.txt's 10.8 s.
- **Fix:** put the citation at the start of its own sentence, finish the fragment, and give the measured time.

**22. One of restated.txt's seven lines quotes the report verbatim.**
- restated.txt lists `ern_tcp_tests.erl` lines 5098, 4760, 5054, 4938, 5023 and 3544, and `ern_open_file_tests.erl:46`. None of them changed in this release.
- Line 5098 quotes E.18 in quotation marks, which goes stale without a sign when the report changes.
- **Fix:** cite the section and say only what the test does.

#### Where writing Ernest was harder

- `\{…}` interpolation takes only a name or a field. `close.ern` needed a `let` for each of eight values before one `println`.
- A constructor of two or more fields needs named fields, and a match must name them: `Run(owned = owned)`.
- `()` is not `Unit`.
- `ern run x.ern` is refused; a program must first be built with `ern build x.ern` and then run as `x.erc`.
- I guessed `List.each`, `List.length` and `List.append`, which do not exist. They are `forEach`, `size` and `<>`; the error named the unknown name clearly.

#### Kept for an earlier reason

I checked each of these and found every one still has a reason:
- **`held_closer/1`:** used 4 times; it guards a timed receive that still exists (`waited/4`).
- **The test bounds `TLS_CLOSE` and `LINGER_IDLE`:** used 8 and 5 times; they are ssl's alert wait and E.18's idle bound.
- **`closed_here/2`** and **`close_socket(ssl, _, shaking)`:** still needed.
- **`alert_timeout`:** its removal is correct. `tls_gen_connection:close/4` waits only for `gen_tcp`, so the wait never applied under `ern_tls_transport`.

Nothing is left of the polling closer.

#### Each new or changed test, against its change

| Test | Change it holds | Result without the change |
|---|---|---|
| `killed_listener_closes_a_taken_connection_test` | `accept_opened/3` (M1) | fails: timed out |
| `answer_without_a_step_asks_nothing_test_` | an answer without a step asks nothing (M2: asks again) | fails: `message_queue_len` 1, not 0 |
| `socket_closes_after_its_last_byte_test_`, `tls_socket_closes_after_its_last_byte_test_`, `close_answers_soon_after_its_bytes_test_` | the wait on the host | pass under v0.13.0 (finding 2); the first and third fail if TCP's `shutdown(write)` is put back (M9) |
| tests reading the closer through `asked_the_host/1` | the waiter | fail if the waiter is gone (M8: `value none`), because they read the closer's shape |
| `ern_restart_ends_tests` | `opened_now` in each module | `ern_fs` out: 3 fail; `ern_tcp` out: 1 fails; `ern_os` out: none fail (finding 1) |
| `given_lives_on_test` | the give to its own owner (M5, both clauses removed) | fails; I did not split which of the two clauses it holds |
| `close_at_a_full_table_test_`, waiter room | the waiter's room at a full table | not run: it starts peer hosts and takes 10.8 s |

#### Report sentences run against the code

These matched, run with `bin/ern`:
- **§6.9, the restart rule** (`restart/restart.ern`, three restarts): each old listener ended `Returned`, and the socket, the program and the open file ended `Killed`. `Process.owned` read 0 at each run's first line, and the port listened again.
- **"A give to its own owner changes nothing"** (`give.ern`): exactly one of the two programs, the one given to another process, ended at the restart.
- **E.18's closing paragraphs** (`close.ern` and `tlsclose.ern`):
  - Over TCP, the far end read every byte and the close 0 ms after its last byte; a far end that took nothing was reset at 5001 ms.
  - Over TLS, the same with the record; the reset came at 7896 ms, within "5 seconds more over TLS".
- **E.18, link-local IPv6** (`ll/linklocal.ern`): `fe80::1`, `FE80::1`, `febf::1`, `fe80::1%1` and `[fe80::1]` answer `Left(Io.Invalid)` from both `connect` and `listen`. `fec0::1` and `fe7f::1` are tried and answer `Other`.
- **§8.4:** its changes are the foreign-code checks, and nothing in my part changed for them.

#### What I read and did not read

**Read:**
- the diff `c4b_runtime_io.diff`, whole;
- every changed function whole, in `ern_tcp.erl` (the closer, accept, `socket_loop`, `given_to`, `ip_address`), in `ern_tls_transport.erl` (all of it), in `ern_os.erl` (`spawn_program`, `wait_for_start`, `starting`, `running`, `over`, `given_to`, `die_with`) and in `ern_fs.erl` (`word_answered`);
- in `ern_rt`: `opened*`, `ending/1`, `run_kept/2`, `opened_since/1` and `stop/1`;
- `ern_restart_ends_tests.erl`, whole;
- the new and changed tests and their helpers in `ern_tcp_tests.erl`, `ern_open_file_tests.erl` and `ern_os_tests.erl`;
- `code_style.md` and the runtime group of `code_glossary.md`;
- E.17, E.18, E.23 and §6.9, and §8.4's changed sentences;
- my part's lines of the four listings;
- OTP's `inet_drv.c` and ssl-11.7.9's `tls_sender`, `tls_socket`, `tls_gen_connection` and `ssl_gen_statem`.

**Did not read:**
- `c_src/`: unchanged since v0.13.0, so not read;
- `ern_tcp`'s unchanged reads, writes and certificate checks beyond the names;
- the rest of `ern_os_tests.erl` and `ern_fs.erl`;
- `src/stdlib/tcp.ern`;
- §11.2;
- the log and the plan, which the brief bars.

### Reader C5: the shell's Erlang, `ern_shell`, the installation's code and their tests (v0.13.0 to eef1ef4e)


I found one real defect: a `:reload` undoes a later redeclaration's `abstract`. Three changed behaviors are held by no test, and two of those matter (I showed this with mutants). One test claims something it does not hold. The other changes agree with the report's sentences when I ran them.

Every program below was run with the clone's `bin/ern`, or with an installation made from the clone's build as `ern_helpers:installation/2` makes one, in my scratch directory. To run a mutant I compiled a changed module into scratch and put it first on the path, or into a copied `build/shell` there. Nothing in the clone was edited, no `make` was run, and no process is left running.

#### Defects

**1. A `:reload` undoes the later declaration's `abstract` (and `derives equality`) on a session type.**
- **Place:** `src/shell/ern_shell.erl`. `new_version/5` (5010), reached through `compiled_again/2` (4976). The rule is set by `joined/2` and `retyped/2` (6260).
- **Quote:** §11.2.2, "a type declared again with its hash unchanged is the type it was, abstract or not and deriving `equality` or not as the later declaration writes it".
- **What is wrong:** `retyped/2` writes the later declaration's flags into the earlier input's record. A reload compiles the earlier input again from its own text, and that text is plain. The redeclaring input is not compiled again, because its segment is no longer in scope. So the type silently turns plain again, and its constructors become usable.
- **Program** (`shapes.ern`: `export type Msg = Inc | Get`, then `| Put` added before `:reload`):
  ```
  :load Shapes / type T = A(Shapes.Msg) / abstract type T = A(Shapes.Msg) / A(Shapes.Inc) / :bindings / :reload / :bindings / A(Shapes.Inc)
  > input 4:1:1: A is the constructor of an abstract type and is not visible outside the input that declared it
  > abstract type T
  > Shapes, compiled again
  input 2, compiled again
  > type T
  > A(Shapes.Inc) : T
  ```
- **Report:** silent on what a reload does to a type declared again.
- **Fix:** in `new_version/5`, give each type of the new version the `abstract` and `derives` its record had in the session before the reload. Otherwise §11.2.8 gains a sentence saying the input's own text decides.

**2. The new lock test claims to hold "a waiter that ends leaves the queue", but it passes with that clause taken out.**
- **Place:** `src/shell/test/ern_shell_host_tests.erl:100`, and the clause at `ern_shell.erl:326`, `{'DOWN', Ended, process, _, _} -> keep_lock(Taken, queue:filter(...))`.
- **What is wrong:** the clause is redundant. A grant to a waiter that has ended is passed on by its own `DOWN` at the `Monitor` clause, so B is still granted next.
- **Run:** with the clause deleted (mutant at `scratch/C5/mut/lock1`, confirmed first on the path): `node_lock_taken_in_order_as_it_is_let_go_test...[0.014 s] ok`. With global:trans put back the test would hang and fail at EUnit's five seconds; with a LIFO queue it fails. Both by reading.
- **Fix:** delete the clause and the comment's sentence (three lines shorter), or drop the claim from the test.

**3. No test holds the uncompiled-module list in `built/1`, and without it `ern install` writes a page from a stale `.erc`.**
- **Place:** `ern_installation.erl:245-247` (the fourth element of `Failed`), used by `manual_pages/2`.
- **Run:** leaf and mid installed (mid uses Leaf and also holds `Mid.Alone`), pages removed, leaf's installed source broken, then `ern install`:
  - Real code: only `Ernest.Mid.Alone.3ern` is written, status 1.
  - With the list emptied (mutant `scratch/C5/mut/unc`): `Ernest.Mid.3ern` and `Ernest.Mid.Alone.3ern`. That breaks §11.4's "No … page is written of … one that uses a module that failed".
- `other_fails` checks no page, and no other test covers a failing `ern install` with no argument.
- **Fix:** add a case to `other_fails`, or a new test of a dependent package.

**4. No test holds the `Previous` half of `IsMoved` in `reached_input/2`.**
- **Place:** `ern_shell.erl:4919-4921`, `is_map_key(QualifiedName, Previous)`.
- **What it does:** it compiles again a session alias over a session type whose input the reload compiled again.
- **Run** (same `shapes.ern` change): `:load Shapes / type S = S(Shapes.Msg) / type alias A = S / fn mk() : A = S(Shapes.Inc) / :reload`.
  - Real code: inputs 2, 3 and 4 are compiled again, and `mk()` gives `S(Shapes.Inc) : S`.
  - Disjunct removed (mutant `scratch/C5/mut/prev`): `expected $Input2$1.S, found S … mk went: input 4 no longer compiles`.
- `reload_through_aliases` aliases only module types and other aliases, and no other test declares such an alias (grep).
- **Fix:** add `type S = S(Counter.Msg)` and `type alias A = S` to that test.

**5. Two parts of §11.9's new sentences are correct but untested.**
- The nearest existing directory above `share/man/man3` is refused when it cannot be written. Prefix mode 555, `share` absent, `ern install leaf` gives `ern install: …/inst4: permission denied; run ern install as a user who may write there`, status 1.
- A page that cannot be written after the build passed is refused with the host's reason, and the package stays. A directory at the page's place gives `ern install: …/Ernest.Mid.3ern: illegal operation on a directory`, status 1.
- **Fix:** one test each.

**6. The `may_write/1` comment says the probe "touches its change time alone"; I could not show it, but the kernel may also clear setgid.**
- **Place:** `ern_installation.erl:75`.
- **What is wrong:** `chmod` by an owner who is not in the directory's group clears the directory's setgid bit (Linux `setattr_prepare`). It is reached only for a non-writable, setgid directory the user owns.
- **Fix:** say "its change time, and its setgid bit where the owner is not of its group", or leave it as a known corner.

#### Clarity

7. **`alias_types/1` (4936) duplicates `type_names/1` (5367).** Both list the declared types a type is made of, over the same four type forms, and `none` is handled either way. Delete `alias_types/1` and call `type_names/1`. Its name also suggests it lists aliases, which it does not.

8. **`named_aliases/1` (4948) returns every type name an input writes, not only aliases.** Rename it `named_types/1`. It also re-parses every declaring input in scope at every `:reload`, even when `Aliased` is `[]` and nothing can match. Guard it with `Aliased =/= [] andalso`. I did not measure the cost.

9. **`reached_input/2` carries a five-part tuple with a nested pair, and the names cross.** It is `{Session, Changed, Lines, Previous, {Moved, Aliased}}`, re-bound as a four-tuple `Acc`; code_style says a value of more than three parts is a record. The same map is `Previous` in `reload_done` (4405) and `Moved` in `reached_inputs`, while `Previous` inside `reached_input` is another map. Its header comment still gives only the first of the three reasons to compile an input again. Fix: a record such as `#reach{}`, one name for the map, and the comment widened.

10. **The lock's process has two names.** It is the "holder" in `hold_table/1`, `made_table/0` and `node_locked`'s comment, and the "keeper" in `keep_lock/2`, `Keeper` and `lock_keeper_ended`. The glossary refuses `Keeper` (Binder: "Not `Owner`, `Keeper`"). Monitor references are named `Monitor`, `Ended` and `Waiter` where the glossary says `MonitorRef`. Fix: holder throughout, and `MonitorRef` names.

11. **The four declaration words are spelled twice in `ern_shell`.** `[type, export, abstract, foreign]` appears at 770 and 778, beside `ern_parser`'s `?DECLARATION_WORDS`. These copies must agree. Fix: export `ern_parser:is_declaration_word/1` and use it; `is_word_declaration/1` then becomes one line.

12. **`package_pages/3` counts positions in `ern_page`'s tuples** (`ern_installation.erl:325, 331`): `lists:keymember(Namespace, 3, Outdated)` and `{Output, _, _, _} <- Pages`. code_style asks for a record for a tuple of more than two that crosses modules. Fix: make the page a record in `ern_page`.

13. **One line of a page is named two ways.** `manual_pages/2`'s comment (296) says "its last line naming the module's source", following §11.4's own wording. The test's `generated/1` (854) and `first_line/1` call the same line the page's first line, and in the file it is the first line. Fix: one name.

14. **Nits.**
    - `itself_fails` (157-158) repeats `leaf_with_inner(Work)`.
    - The test module's header breaks mid-paragraph at "written whole; it leaves" (24).
    - There is a double blank line at `ern_shell.erl` 4965-4966.

#### Report sentences against the code
- **Match, shown by a program:**
  - §11.2.2, inputs that begin with `type`, `export`, `abstract` or `foreign`, and the help for `=`/`!` after them (`type = 1`, `type ! 5`, `export = 3`, `foreign ! 1`). I also probed `needs_more/1` on 24 inputs.
  - §11.2.3, `:browse` with aliases in name order.
  - §11.2.4, printing an alias.
  - §11.2.8, the reload of an unreadable source: `greet.ern: permission denied / nothing was reloaded`.
  - §11.2.8, reloading through aliases.
  - §11.5, a module found nowhere refused once, and `Strng` refused at each use inside a block.
  - §11.9, manual pages: `wrote …` lines before `installed …`, and the first line `Generated by ern 0.14.0-dev from src/leaf.ern.`
- **Match, by test run:** §11.9's read-only mount sentence (`read_only` and `write_refusal` pass; `unshare` works here, so the test is not skipped). §11.2.16's lock sentence.
- **Match, by reading:** §11.7's rule that a path with an escaped character goes into no command (`config_startup_mode` holds it).
- **Differs:** §11.2.2 across a reload (finding 1).
- **Narrower wording:** §11.9 says pages are written "of each package that built". The code writes `Mid.Alone`'s page for `mid`, one of whose modules was left uncompiled. That follows §11.4's per-module rule.

#### New tests: would they fail if the change were taken out?
- **Yes:** `installs`, `modes`, `archive_form`, `written_pages`, `replaced_pages`, `uninstalled_pages`, `current_pages`, `write_refusal` (the `man3` part) and `read_only`.
  - `later_installation`: by the commit message, not run.
  - The lock test: it hangs under global:trans.
  - The new `ern_shell_tests` cases: by reading, for example the `needs_more(<<"type">>)` assertion.
- **No, or nothing to remove:**
  - `itself_fails`'s page assertions and `no_source_pages` pass without the feature. The latter holds only the `filelib:is_dir(Src)` filter.
  - `later_package`: v0.13.0's `ern_package` already wrote "is written for ern from" (read, not run).
  - `dot_names_test` holds behavior that had no code change.
- **Changed behaviors no test holds:** findings 2, 3, 4 and 5, and `retyped/2` in `new_version/5`. Also `refused_once/1` in `compiled_again/2`, which I could make no input reach.

#### Kept for a reason a later rule removed
None found.

#### Ernest
Beyond short test inputs I wrote no Ernest, and nothing made the work harder.

#### Outside my part, not examined
In the failing `ern install --verbose`, the build printed `read Leaf from …/leaf/build/leaf.erc` just after Leaf failed to compile. This is `ern_build`'s, for that reader.

#### What I read and did not
- **Read:**
  - The part's diff, whole.
  - `ern_installation.erl`, whole.
  - The changed functions of `ern_shell.erl` with their callers:
    - the lock, `start`, `detach`, `collect_detached`;
    - `needs_more`, `reported_diagnostic`;
    - `joined`, `retyped`, `redeclared`;
    - `browse`, `page_lines`, `type_line`;
    - `reload_done` through `new_version`, `versioned` and `returned`;
    - `previous_hinted`, `took`, `reload_changed`, `source_change`.
  - As callers or support: `install.ern`'s write-test and manual-page flows, and `ern_page`'s `pages`, `outdated` and `roff`.
  - The new tests in `src/shell/test/`, and the alias, words, reload and previous-private tests in `test/ern_shell_tests.erl`.
  - `code_style.md` and the glossary groups.
  - In the report: shell.md §11.2.1-11.2.8, 11.2.10 and 11.2.16; toolchain.md §11.4, part of §11.5, §11.7's line 567, and §11.9's parts.
- **Not read:**
  - `ern_unpack.erl`, which has no change.
  - The rest of `ern_shell.erl` and the other `ern_shell_tests` changes (startup, processes, site).
  - `ern_build` and `ern_package` internals.
- **Not run:** the whole test modules, `ern_shell_tests` mutants (its tests run the clone's `bin/ern`), and v0.13.0.

Everything is in `/tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/rel014/scratch/C5`: the scripts in `bin/`, the mutants in `mut/`, and the shell and installation trees.

### Reader C6: the command line with the builder, `src/nodes/` and `src/shared/`, at commit eef1ef4e


All paths below are under CLONE = /tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/clone. Every program ran with CLONE/bin/ern in my scratch directory, …/scratchpad/rel014/scratch/C6. No process of mine is left running; I checked with ps.

#### Defects

**1. `src/toolchain/cli/ern_cli.erl:2833` (unread_package/1)**
- Quote: `", and --package-dir ", ern_job:shown(Dir), " reads the one "`
- What is wrong: the path after `--package-dir` is written raw. §11.7 says a path written "after an option" stands between single quotes where it needs them. A path holding a character the job escapes is to be written into no command, and the clause that would hold it is left out. Every other site goes through `ern_job:command_clause/3`; this one does not.
- Run, from `unread/` with package `my app` (its manifest names `leaf`):
  - `ern run "my app/build/app.erc"` printed `ern run: no module Leaf, which App uses, on the load path; started outside any package, ern run read no package, and --package-dir my app reads the one my app/build/app.erc stands in`. Pasted back, `--package-dir my app` is two words.
  - The same package copied to a directory named `c<ESC>g` printed `... and --package-dir c\x1Bg reads the one c\x1Bg/build/app.erc stands in`. That is an escape written into a command.
  - For comparison, `ern run --config-dir "n x" x.erc` correctly printed `... ern config --config-dir 'n x' makes it`.
- Tests: none. The `unread_package*` tests use paths that need no quoting.
- Fix: write `Dir` with `ern_job:command_word/1`, and leave out `, and --package-dir … stands in` (or the whole ending) where it answers `none`.

**2. `src/toolchain/builder/ern_package.erl:102-109` with `src/toolchain/builder/ern_conf.erl:23-39`**
- Quote: `held_to_release(Installed, Shown, Ernest)`, where `Ernest` comes from `manifest/1`.
- What is wrong: §11.9 says "The test is made wherever the manifest's `ernest` is of its form, whatever the manifest's other faults", and ern_package's own comment at :86-90 says the same. But when a manifest holds a number too large, `ern_conf:decoded/1` drops the value it decoded, so `ernest` is never read and the release test is skipped.
- Run, in `release/`:
  - `{"ernest": "9.0.0", "packages": [], "n": 1e400}` gave `ern build: package.conf: holds a number too large for the host to read`, with no release line.
  - `{"ernest": "9.0.0", "bogus": 1, ...}` correctly gave `package.conf: written for ern from 9.0.0, and this is ern 0.14.0-dev` alone.
- The same split shows in the fault itself. On `ern_conf:decoded/1` (run under erl), `{"a": 1e400} {}` says `holds more than one JSON value`, while a too-long whole number followed by `{}` says `holds a number too large`. The cause is two mechanisms for one fault: `integer/1` throws and aborts the decode, while `float_numeral/1` leaves a marker that `holds_too_large/1` finds afterwards.
- Tests: none. The `package_later_release*` tests never put such a number in.
- Fix: return the `too_large` marker from `integer/1` too, and let `form/1` read `ernest` from the decoded value. Or the report says that a manifest holding such a number has no `ernest` read. This is the user's call.

**3. `src/toolchain/cli/ern_cli.erl:2802-2815` (unread/3), tested as intended by `unread_package_none_test_` (ern_cli_tests.erl:14074)**
- Quote: `none otherwise, and for a file a directory's tests found, since only a file the command line names is looked above`
- What is wrong: §11.2 gives the ending with no exception, and says that a directory's modules are each "run as `ern test file.erc` runs it". The code leaves the ending out for `ern test dir`.
- Run:
  - `ern test "my app/build/app.erc"` printed `... on the load path; started outside any package, ern test read no package, and --package-dir my app reads ...`.
  - `ern test "my app/build"` printed `ern test: no module Leaf, which App uses, on the load path`.
- Fix: §11.2 gains the sentence the code holds (the user decides), or the job is passed for a directory's files too.

#### Clarity

**4. `src/toolchain/builder/ern_build.erl:1814-1830` (unknown_hinted/5)**
- Quote: `nearest_hinted(found_nowhere(library_hidden(equality_hinted(compare_hinted(Diagnostic, Took), ...`
- What is wrong: the name and the comment say "an unknown qualified name", and the comment lists three helps. But `checked/4` passes every diagnostic through this function, which also adds the compare help (there since 0.13) and now the equality help, and the comment names neither. The shell calls it only for `unknown_namespace` diagnostics and applies compare and equality in its other clause (ern_shell.erl:3381).
- Fix: move `compare_hinted` and `equality_hinted` into `checked/4`'s comprehension beside `lowercase_hinted`, so that `unknown_hinted` does what its name says.

**5. `src/toolchain/builder/ern_build.erl:1048-1049` and `:1167`**
- Quote: `reads what a module of the build exports from its parse ... (exports/4, report §4.2)` and `(exports/4)`.
- What is wrong: `exports/4` is now `names_in/4`, and it now reads private values too (`reached_names/1`).
- Fix: cite `names_in/4`, and say "the names a qualified name reaches".

**6. `src/toolchain/cli/ern_cli.erl:1640` is_node/1, `:1657`/`:1666` as_node, `:1695` run_node, and `src/nodes/ern_carrier.erl:277` is_node/0 (about 22 call sites)**
- Quote: `%% Report §8.3: whether this run was started with --config-dir` above `is_node() ->`
- What is wrong: the report now makes every run a node (language.md:1124). The comments were rewritten to "started with `--config-dir`" but the names were kept, so `is_node` names a value that is true of every run. `src/toolchain/cli/ern_signals.erl:1-6`'s "stops the node" now reads ambiguously too.
- Fix: rename them after the configuration directory, e.g. `has_config_dir`, `with_config_dir`, `run_configured`. Write "the host's node" in ern_signals.

**7. `src/toolchain/cli/ern_cli.erl:2848` is_manifest/1**
- Quote: `is_manifest(Dir) -> element(1, file:read_link_info(filename:join(Dir, "package.conf"), [raw])) =:= ok.`
- What is wrong: it answers whether `Dir` holds a manifest, which is §11.9's own word, not whether `Dir` is one. Smaller cases of the same kind:
  - `ern_conf:float_numeral/1` returns the float, not a numeral.
  - `unread/3` returns the job and file it was given.
- Fix: `holds_manifest/1`; `float_read/1`.

**8. `src/toolchain/cli/ern_cli.erl:2789-2793` (nowhere_ending comment)**
- Quote: `for the node its rule and for either the ``ern install`` of a package not built`
- What is wrong: "either" has no pair, and the sentence cannot be parsed.
- Fix: "for a node, its rule; for either reader, the ending of an installed package not built where the load path names one; else, for a program, …".

**9. `src/nodes/ern_node.erl:655-658` (decoded/1 comment)**
- Quote: `or a number too long for the host to hold`
- What is wrong: since this release the fault is also a fraction or an exponent past the host's range, `1e400`, and the report's words are "too large for the host to read" (runtime.md:203).
- Run: `utilization-interval` set to `1e400` in `conf/node/ernest.conf`, then `ern run --config-dir node`, printed `ern run: node/ernest.conf: holds a number too large for the host to read`.
- Fix: use the report's words.

**10. `src/toolchain/builder/ern_conf.erl:17-22`**
- Quote: `` `1e400`, which its decoder would raise for, or read as no JSON ``
- What is wrong: the clause is hard to read, and it describes two mechanisms where one would serve (see 2).
- Fix: rewrite once the integer case uses the same marker.

**11. The report is silent on a number too small (§11.9, §12.5)**
- What is wrong: `1e-400` is read as `0.0`, which only the code comment at ern_conf.erl:21-22 says. A user meets it as a different fault.
- Run: `"utilization-interval": 1e-400` printed `ern run: node/ernest.conf: utilization-interval is not a count of milliseconds above 0`. In a manifest, `"n": 1e-400` passes, and the release test is then made.
- Fix: one sentence in §11.9 and §12.5, or the user leaves it as the host's semantics.

**12. `src/toolchain/builder/ern_build.erl:320-331` (held_another/4 comment)**
- What is wrong: one list of the four advices is split across two paragraphs, `rebuild`/`source_root` and `kept`/`node`, and the first paragraph's lines were not rewrapped after `command_word` was renamed. The `package_manifest_form` test comment (ern_cli_tests.erl:11200) is also unwrapped, with one 85-character line among lines of about 72.
- Fix: one paragraph per advice; rewrap both.

#### Where writing Ernest was harder

**13. `after` is a reserved word, so `let after = Test.Case(...)` is refused.** The message is clear: ``kids.ern:13:5: `after` is a reserved word, and names nothing``.

**14. A process meant only to wait cannot write `receive { _ -> Unit }`.** It is refused with "a spawned function runs with mailbox Never and cannot receive". To leave a process waiting in a case, I had to borrow a message type of my own, `Ended(Down)`.

#### Kept for a reason an earlier milestone had

**15. `src/toolchain/builder/ern_build.erl:1349-1357` members/1**
- Quote: `[{Name, compare} || ..., Derives =/= undefined]`
- What is wrong: this dates from when `derives` meant only `compare`. A type that `derives equality` is listed as having the member `compare`. This release fixed the twin in `exported_names/1` (to `{compare, _}`) and left this one.
- Run: `ern build --build-root build src/main.ern` from `members/`, with source root `.`, with `src/main.ern` declaring `type Stack` and calling `Stack.compare`, and `src/main/stack.ern` declaring no `compare`:
  - Without derives, it printed `ern build: no module Src.Main.Stack, which Src.Main uses: ... compile Src.Main.Stack first`.
  - With `derives equality`, it printed `src/main.ern:3:39: unknown name Src.Main.Stack.compare`, because the dependency is not found.
- Harm: small, since the module lacks `compare` either way.
- Fix: the pattern `{compare, _} = Derives`.

**16. Other leftovers of the same kind:**
- `ern_conf:integer/1` still throws beside the new float marker (see 2).
- `compare_hinted` still sits inside `unknown_hinted` (see 4).
- The `is_node` names (see 6).
- The "too long" comment in ern_node (see 9).

#### Behaviors that hold the report, checked by a run

- §11.5, first segment refused once: in source order, with a type use or a `let` after an expression use, the first use is refused alone (`src/main.ern:1:23` kept, line 3 dropped). At the prompt, `Http.a(1) + Http.b(2)` gave one refusal.
- §11.5, equality help: `= help: end Stack's declaration in src/stack.ern with `derives equality``. There is no help where `Stack` is compiled only.
- §11.7: `ern "a<TAB>b.erc"` gave `the job comes first; ern --help describes the jobs`. A space was quoted, `'my app.erc'`.
- §11.9 release test: it stands alone over an unknown field and over entries; an `ernest` not of its form gives its form fault plus the others.
- §11.2 tests:
  - A child's fault line ends `, started by the case "via a helper"` and counts nothing.
  - A process a case left is gone in the next case: `Process.live()` showed 2, the entry process and the case's own.
  - The entry site `the tests of Ini` matches the report.
- The pidfd and `--attach` texts match runtime.md:219 and shell.md:274.

#### Would each new test fail without its change? (by reading; no test module was run)

**Yes:**
- `module_found_nowhere_refused_once_test`: its counts 1/1/2 become 3/2/5 per module.
- `build_helps_of_equality_test`.
- `private_module_value_beside_member_test`.
- `initializer_fault_standing_counted_test`.
- `test_leaves_a_listener_test_`, `test_ends_a_relay_test`, `fault_after_its_case_fails_nothing_test`: all three fail without `kill_started`.
- The six `package_later_release*` tests.
- `unread_package_test_`, `_installation_test_`, `_node_test_`.
- The extensions to `command_word_test` and `config_dir_missing_makes_it_test`.
- The `1e400`/`1e-400` cases of `package_manifest_form`, and ern_node_tests `large_number_test`.

**Guards that would pass without the change:** `package_release_met_test`, `package_release_not_of_form_test`, `unread_package_none_test_`.

**Not judged:**
- `fill_namespace_found_nowhere_test`.
- ern_page_tests' three new tests, ern_code_load_tests `load_fault_standing_test`, and the `Test.ends`/`Test.reaches` tests. These hold changes outside my part: ern_page's diff is a move plus renames, and ern_code_load's is renames only.

#### Changed behaviors no test holds

- The unread ending with a path that needs quoting or holds an escaped character (finding 1).
- The release test with a too-large number in the manifest (finding 2).
- `run_toolchain/3`'s `Also`, the `ern@markdown` bindings for `ern install` and `ern uninstall`: not looked for in tests.
- The shell's own tests of refused-once: not looked for. I ran it instead.

#### Listings

- The clones in ern_cli_tests (5380-5517, 5768-5904, 5938-6073) are separate Ernest programs whose `counting`/`serve` shapes differ by message type. Each may change alone, so no finding.
- The restated comments of my part (e.g. ern_build.erl:676, ern_node.erl:927) quote the text the function builds. No finding.
- slowest.txt has nothing in my part.

#### What I read, and what I did not

**Read:**
- Both briefs, my part's lines of the four listings, and the whole diff.
- ern_job.erl and ern_conf.erl whole.
- In ern_cli.erl, every changed function with its callers: job, counted, root_package, packaged, run_toolchain, install, doc_dir, program/4, reading, load, nowhere_ending, unread, unread_package, package_above, is_manifest, as_node, run_node, run_tests through ended/1, makes_it, no_job, not_compiled.
- In ern_build.erl: held_another/advice, checked, refused_once, unknown_hinted and the helps, found_nowhere, names_in, reached_names, exported_names, members, interface_names_in, named_modules.
- In ern_package.erl: read, held_to_release, rules, written_for, package_rules.
- ern_page.erl's new section.
- The changed sites in ern_node, ern_carrier, ern_code_load, ern_examples, ern_out, ern_signals, ern_job_line, ern_literal, ern_diagnostic.hrl and ern_release.
- ern_rt's kill_started, run_main, entry_outcome and delivered_down, to check the ordering the comments claim.
- OTP's json.erl float path.
- Report §11 to §11.9, §4.2, §8.3, runtime.md §12.5, shell.md:274, code_style.md, and the glossary.

**Not read or not run:**
- No test module was run. I read the new tests named above, not every line of the 1151 lines added to ern_cli_tests.
- ern_shell.erl and ern_installation.erl only at their call sites.
- Neither the log nor the plan.

### C7: test/, tools/ (Erlang and scripts), site/, the Makefiles, bin/ern. Clone at eef1ef4e, diff v0.13.0..eef1ef4e.


I found no place where the code and the report's sentence differ. Every program I ran printed what the report and the tests say. Findings 1 and 2 are small defects in the test harness. The rest are about clarity.

#### Defects

1. **test/ern_shell_tests.erl:1815, cycle_listed.** `"Test.reaches([...], begun, 60000)\n"` sits inside `counted_test({waits, 1}, ...)`. EUnit's limit for that is `waits(1) = 1 * ?WAIT_MS div 1000` = 30 s (ern_harness.erl:45, :107).
   - What is wrong: if the cycle never forms, the 60 s wait cannot fail first, so EUnit kills the test with no output instead of printing the wait's `Failed` line. Every other wait at the prompt in this module uses `ern_harness:wait_ms_text()` (lines 1684, 8398, 8405, 8448, 9098, 9388), and so does processes_on_peers in ern_nodes_tests.
   - Shown by reading the three lines; not run.
   - Fix: `ern_harness:wait_ms_text()` in place of `60000`.

2. **test/ern_machines.erl:296–336, started/1 with followed/1 and listening/2.** `[listening(Node, Follower) || {Node, Follower} <- Followed]`, and listening/2 runs `ern_machine:seen(Follower, "listening on ")` before `kill Number`.
   - What is wrong: when a node never listens, seen/2 fails after wait_ms, and nothing kills that node's `tail -f`. Nothing kills the followers of the nodes not yet reached either. Each one stays running on its machine.
   - The readers are spawned unlinked (ern_machine.erl:263–275), and nothing in ern_machines kills them on failure.
   - Not shown: this needs the network machines.
   - Fix: kill each follower's number in an `after` around the `listening` loop.

#### Clarity

3. **test/fixtures/peers/calls.ern:15 and desk.ern:284, 309–311, 504.** `export let sleeper ... = Peer.service("sleeper")`, `let late = Address.call(sleeper, Calls.Hold, 50)`, `callSleeper`.
   - What is wrong: this release replaced `Slow(ms, reply)`, which did `Clock.sleep(ms); answer(...)`, with `Hold(_) -> serve()`, which never answers. The service no longer sleeps, and the call is never late; it gets no answer at all. Both names survive from the old protocol.
   - `git diff v0.13.0 eef1ef4e -- test/fixtures/peers/calls.ern` shows the removed `Clock.sleep(ms)`.
   - Fix: rename to `silent` / `"silent"` / `callSilent`, and `late` to `timedOut`.

4. **test/fixtures/bench/pick.ern:248–253, settled/2.** `told(fn() = { ... let told = List.filter(Peer.utilizations(), ...); ...})`.
   - What is wrong: inside the closure passed to the foreign `told`, a local `told` shadows it, so one name means two things.
   - Fix: `let fresh = ...`.

5. **test/ern_guide_tests.erl:570–573, the services_across_nodes comment.** "so it holds the grown store's `offered` before its listening line, as its console shows it, as it holds the first store's after".
   - What is wrong: `same_streams/3` (line 985) compares standard output and standard error each on its own, so the test holds neither order. The guide's claim at language.md:2877, "the counter offering before the node listens", is held by no test here.
   - My run showed the first store's order: `offered` on stdout, `listening on 127.0.0.1:18655` on stderr, stamped 19:39:48.020.
   - Fix: "so the order of `offered` and the listening line in the two store consoles is not held".

6. **test/Makefile:66–70 and 104–105.** `WAITS = ../build/runtime/test/ern_waits.beam` has a rule beside ALONE and HELPERS, but unlike them it is not in `BEAMS`.
   - The nodes, load and integration targets get ern_waits only through `named`, whose comment names ern_named alone. `service` gets it only through `measured` → `benched` → the copy to `build/bench/probe/`.
   - The target's name, kept from when it built ern_named for typed and measure, no longer says what it builds.
   - Fix: add `$(WAITS)` to `BEAMS`, or say in `named`'s comment that it builds ern_waits for the nodes, load and service tests.

#### Where the language made the work harder

None met. The only Ernest I wrote was the guide's §8.2 programs, copied as written.

#### Kept for a reason a later change removed

- `sleeper` and `late` (finding 3): left from `Slow`, which this release removed.
- The `named` target's name (finding 6).
- ern_machine's `answering/3` and `unanswered/2` were swept with their last caller. Nothing else left over.

#### New tests: would each fail without its change

Judged by reading, not by reverting, since the brief allows no edit.

- **Would fail without the change:**
  - refused_module_test_: the `Io.NotLoaded` text matches library.md:252.
  - alias_at_the_prompt, alias_listed, private_alias_at_the_prompt, reload_through_aliases: without §3.12 the inputs fail to parse.
  - an_input_ends_with_its_line: needs types with no constructor.
  - the three words_read_by_position tests: they fail while the eight words are reserved.
  - equality_helps_at_the_prompt.
  - sentence_ceiling_test: needs words.erc's `sentences` mode.
  - ern_install_tests kept/1: needs install.sh's `package_pages_removed`.
  - The tab case of config_startup_mode: it requires the line to end at "is not run".
- **Regression tests, each naming the old output, so each fails if that output comes back:** reload_unreadable, redeclared_abstract (its `V` case), previous_private_type, library_hidden_help_left_out, found_nowhere_once_at_the_prompt.

#### Changed behaviors no test holds

- **toolchain.md:253 and :50 (§11.2, the host's limits).** "A load or an arrival that would pass one of the host's limits ... ends the node at once ... `no more index entries in atom_tab (max=1048576)`". `load_past_atoms_test_` is removed, and `git grep 'atom_tab' -- test src` finds nothing. I did not run it, because it means exhausting the atom table on a shared machine.
- **guide/language.md:2931, the board.** "runs as the node `desk`, `ern run --config-dir desk board.erc`". Its console left the guide and the test dropped `BoardWords`. The code is compiled by guide_examples_test_ but never run.
  - My run in a scratch dir (store on 127.0.0.1:18655, desk listing `counter` under `store`): the board printed `the peer store connected` / `the counter is at 5`, status 0. The desk run after it printed `the counter is at 10`, status 0.

#### Behaviors I ran, matching the report

All with CLONE/bin/ern:

- Aliases at the prompt and position-read words (§3.12, §2.4, §11.2 Inputs, §11.5 helps).
- A `--config-dir` path that holds a tab (toolchain.md:567): it printed `home3/tab\x09conf/startup may be written by others than its owner, and is not run` with no `chmod`, then `> 1 : Int`, status 0.
- `install.sh uninstall` on a fake prefix (§11.9:746): it removed `Ernest.Leaf`, `Ernest.Leaf.Inner`, `Ernest.PixelMap`, `Ernest.PixelMap.Row` and the listed `Ernest.List` pages, kept `Ernest.Leafy.3ern` and `Ernest.Pixel_map.3ern`, removed lib/ernest, status 0.
- programs/aliases.ern: printed `2 1`, `6`, `2`, `1`, as the emitter test expects.
- The report files' third lines: all five say `For Ernest 0.14.0.`.
- The Makefile's coverage awk: §11.2 = 13821 words, which is toolchain.md 148–262 plus shell.md from line 26.
- Not mine, not shown: `ern_waits:told/1` (src/runtime/test) sets the legacy global `trace_pattern` on `ern_peer:hold_utilization/3`, so two concurrent `told` waits on one node would end each other's trace.

Every process is stopped. The store node was ended by `ern stop` (status 0) and its pid 3975987 is gone. The shells ended at end of input. A `ps` for anything under scratch/C7 finds nothing.

#### What I read and what I did not

- **Read:**
  - the whole c7 diff and my part's lines of sizes, clones, restated and slowest;
  - docs/code_style.md and docs/code_glossary.md;
  - report sections: language.md §2.4, §3.12, §6.4, §6.5 and the §6.9 sentence the nodes test quotes; toolchain.md §11, §11.2's runner and limits, §11.5's helps, 567, 573, §11.9; shell.md Inputs, 81, 147, 183, 258; library.md E.24 and E.27's utilizations, 252, 581, 1277;
  - guide §8.2;
  - each changed function whole, with its callers: the harness, machine, machines, load, service, nodes, shell, guide, docs, site, style, grammar, manual and install tests; ern_measure; the peers, bench and load fixtures; install.sh; version.sh; both Makefiles; site/deploy/README.md; home.html; unrunnable.md;
  - ern_waits.erl as a callee.
- The flagged clone pairs and restated comment blocks all predate v0.13.0, and the §6.9 sentence the nodes test quotes is still in the report.
- **Not read:** the site's client JS and CSS (unchanged); the site's expected fixtures beyond spot checks; ern_typed, ern_browser, ern_tour and ern_terminal beyond their comment changes; the Ernest of tools/ (another reader's).
- **Not run:** no test module as its own Erlang run, and no make target.

### READER E1: THE STANDARD LIBRARY, v0.13.0..eef1ef4e


I found five defects. The most serious is that `ern doc` and `ern build` on the library's own process.ern stop with an internal error. The other four are doc blocks that lost or bent a claim of the report. Each of the three new exports ends `since 0.14.0`. Every changed behavior I could run matches its report sentence.

All runs used CLONE/bin/ern, in /tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/rel014/scratch/E1. Each run finished and exited by itself, and the clone is unchanged (`git status` is empty, HEAD is eef1ef4e). One `sleep 3` process is on the machine; I did not start it.

DEFECTS

1. `ern doc` and `ern build` fail on src/stdlib/process.ern
   - Place: src/stdlib/process.ern:483, `List.sortBy(outcomes, fn(#(index, _)) = index)`, in runEach's new judgedEach.
   - What is wrong: the run exits 70 with an internal error. The brief's way to read the Process page therefore fails. I read the page from build/stdlib/process.md instead.
   - Command: `ern doc CLONE/src/stdlib/process.ern`. Exit 70:
     ern: internal error: exception error: {emitter_defect,none,
          "the link places no {named,['Int','Int.compare']} in a unit"}
       in function ern_emitter:fail/2 (src/toolchain/emitter/ern_emitter.erl:3916)
   - The same file copied to scratch/E1/narrow/proc_copy.ern gives exit 0.
   - A user program that calls `List.sortBy` on an Int key inside a generic function builds and runs: p9/sorts.ern prints ["a", "b"].
   - No other library module outside OrderedMap and OrderedSet supplies a compare. This is the only such site.
   - Not shown: whether v0.13.0's process.ern failed the same way. `ern doc` on the old file from scratch is refused because `Process` is the library's namespace.
   - Fix: the link must place `Int.compare` when it builds a library module from its own path. Add a check that runs `ern doc` on every file under src/stdlib.

2. The FaultReport page dropped where a trace ends
   - Place: process.ern:123-130.
   - Quote: "The trace is the host's stack where the fault was met, the innermost frame first. ... cut to its innermost twelve lines."
   - What is wrong: the old block said the trace ends "with the outermost frame of the program's code". The new one dropped that. E.21 (library.md:934) says: "The frames beneath the outermost frame of Ernest code are left out and not counted, and a stack that holds none gives an empty trace". It also gives `... 1 more frame` for one.
   - Program: p6/restarts.ern. Its trace is two lines and nothing beneath the program's frame, which the page no longer predicts:
     `erlang:'div'/2`
     `Restarts.main:21`
   - Fix: add "Frames beneath the outermost frame of Ernest code are left out and not counted."

3. The run and runEach pages omit the library's own process
   - Place: process.ern:341-361 (run) and 417-425 (runEach, new).
   - What is wrong: neither page says what E.21 says (library.md:924, 926, 914):
     - "run keeps a process of the library's own beside the one that runs f, which `live` lists";
     - that process is the caller's `callee`;
     - where it ends first, the caller faults as a callForever would.
   - `Os.run`'s page does say this of its own process.
   - Program: p10/judge.ern. Each element reads the size of `Process.live()`:
     `live before: 1, answers: [Right(#(1, 3)), Right(#(2, 4))]`
     The 4 is the entry process, the judge and two runners. The page predicts at most 3.
   - Fix: add one sentence to run, and "as `run` does" to runEach.

4. The Code.load page omits parts of E.28
   - Place: code.ern:77-83 and 89-96.
   - Quote: "The evaluator lives on while it owns what a binding opened: a listener, a socket, a running program, a table or a proxy."
   - What is wrong: against E.28 (library.md:1264-1279), the page leaves out:
     - "an open file";
     - "one it gave away counted until its end";
     - "or until it is killed";
     - the answer for a killed evaluator, `Left(Other("K.x:3 was killed"))`;
     - that a caller killed or restarted while it waits ends the load, with nothing loaded.
   - The rewrite also dropped the old "as a shell's load's does" (report line 1266).
   - Not shown by a program, only by comparing the text.
   - Fix: add the open file, "or until it is killed", the killed-evaluator answer, and one sentence on the caller's kill or restart.

5. The Io.show page attaches a claim to the wrong sentence
   - Place: io.ern:294-298.
   - Quote: "A constructor of a type that a shell session declares is written by its name alone too. That full name reads back as the same constructor from any module."
   - What is wrong: "That full name" now follows the shell's name-alone form, so the page says a bare shell name reads back from any module. The report (library.md:294) says the qualified form is the one that reads back.
   - The page also omits the report's "A value of an abstract type outside its module is written as `<abstract>`". p12 prints `<abstract>` for `Io.show(OrderedSet.fromList([1, 2]))`.
   - Fix: put the read-back clause on the `Io.Timeout` sentence, and add the `<abstract>` sentence.

CLARITY, NAMES AND THE UNPREDICTED

6. Test.equal says nothing about the newly comparable abstract types
   - Place: the `derives equality` added to OrderedMap.Map, OrderedSet.Set, Clock.Alarm, Random.Seed and Peer.Service.
   - What is wrong: `Test.equal` on two sets now type-checks, but its failure text tells nothing. A reader would not predict that.
   - Program: p12/abstract.ern prints:
     `<abstract>`
     `Test.Failed("expected <abstract>, got another value written the same")`
     `true` (for `fromList([1, 2]) == fromList([2, 1])`)
   - Fix, for the user to decide: the OrderedMap and OrderedSet pages tell a test to compare `toList`, or `show` gets a form for abstract values.

7. `xs` breaks the naming glossary
   - Place: process.ern:444, `runEach(xs : List(a), f : ...)`; the report says `runEach(xs, f)` at library.md:926.
   - What is wrong: guide/style.md:41 names a list parameter `list`, as `List.filter(list, keep)` does. The page shows `xs`.
   - Fix: `list` in the code and in E.21.

8. Some new private names in test.ern do not say what they are
   - Place: test.ern:297-325.
   - What is wrong:
     - `tracingEnded(tracing) : Unit` does something but is named as a value. guide/style.md:29 wants a verb: `endTracing`.
     - The constructor `Read(List(Process.Status))` reads as a verb. `Statuses(...)` says what it holds.
     - `got(statuses)` names only the first word of the text it builds.
   - Fix: rename those three.

9. "The report" is ambiguous on the FaultReport page
   - Place: process.ern:106.
   - Quote: "The report gives the process, its spawn site, ..."
   - What is wrong: on a page full of "(report §6.9)", "The report" reads as the language report.
   - Fix: "A `FaultReport` gives ...".

10. A file "answers" on the Code.hashes page
    - Place: code.ern:117-118.
    - Quote: "the file still answers its definitions".
    - What is wrong: a file does not answer; `hashes` does.
    - Fix: "`hashes` still answers the file's definitions."

11. The Code module doc drops a qualifier and repeats running's doc
    - Place: code.ern:15-18.
    - Quote: "whose result type is `Unit` or a type variable".
    - What is wrong: it drops "that stands nowhere else in its type", which `running`'s own block keeps (code.ern:134), as does E.28 (library.md:1285). The paragraph also restates `running`'s doc.
    - Fix: delete the paragraph, or add the qualifier.

12. The Foreign.toBytes page dropped "a String among them"
    - Place: foreign.ern:94, "any binary, UTF-8 or not."
    - What is wrong: the old block said "a `String` among them". Without it, a reader cannot tell what a String term gives.
    - Program: p11/tobytes.ern prints `Some(<<104, 105>>)` for `Foreign.toBytes(Foreign.term("hi"))`.
    - Fix: restore the clause.
    - In the same vein, the Random module doc narrowed "on every node and every version" to "on every node". The report says "everywhere" (library.md:599).

13. The Test.ends and Test.reaches pages drift from E.24
    - Place: test.ern:331-332, "a message the test sends a watcher".
    - What is wrong:
      - E.24 (library.md:1096) says "the caller". `ends` works in any process: p7/order.ern ran it 200 times from `main` and printed "wrong: 0".
      - Both pages drop E.24's "and nothing of it reaches the new run" (library.md:1100).
      - Both pages add "the caller reads no message of its mailbox but a restart asked for", which E.24 does not state. I did not test it.
    - Fix: "the caller"; restore the clause; cite the place that states the added claim, or drop it.

14. The Test.capture page leaves out three rules of E.24
    - Place: test.ern:396-406. The omissions predate this release, but the block was rewritten in it.
    - What is wrong: the page omits, from E.24 (library.md:1102-1104):
      - the chain's head under a shell (the input's process) and under `ern run` (the entry process, with the initializers' spawns);
      - "and so is what the chain writes from then on";
      - "a capture begun before a restarting function the caller calls stands".
    - Fix: add the three.

15. The Tcp address rules are stated twice
    - Place: tcp.ern:259-273 (listen) and 443-451 (connect). restated.txt lists tcp.ern:251, 270, 661 and 793, test.ern:334 and 398, foreign.ern:11 and os.ern:444.
    - What is wrong: connect restates listen's address rules nearly word for word.
    - The behavior itself matches E.18 (library.md:828). p5/linklocal.ern printed:
      - fe80::1, FE80::1, febf::1 and fe80::1%lo: `Left(Io.Invalid)` for both listen and connect;
      - fec0::1: the host's own errors;
      - IPv4 169.254.1.1: not refused, as the report says.
    - Fix: connect says "`host` is read as `listen` reads it" and stops.

LANGUAGE DIFFICULTIES

L1. One alias written three times
    - Place: `type alias IoReply(a) = Reply(Either(Io.Error, a))`, new in this release at fs.ern:138, os.ern:145 and tcp.ern:95.
    - Count: lines naming it are fs 23, os 8 and tcp 13, each count including the alias line itself.
    - terminal.ern:81 still writes `Reply(Either(Io.Error, Unit))`.
    - Cause: a private alias cannot be shared among library modules without exporting it.

L2. The request builder repeats at every call site
    - The form `fn(reply) = Ctor(..., =reply)` appears at 46 sites: fs 19, os 8, tcp 8, supervisor 5, clock 3, io 1, process 1, terminal 1.

L3. Identical call helpers in os and tcp
    - `callLimited`, `callUnlimited`, `takeLimited`, `takeUnlimited`, `closed` and `closedOrTimedOut` are declared identically in os.ern:194-228 and tcp.ern:204-238. This is clones.txt's top entry, 245 tokens.
    - `callLimited` is declared a third time in fs.ern:661.
    - E.0 rule 1 keeps each primitive private to its module, which forces the copies.

L4. The system reference repeats per module
    - `let reference : Address(Msg) = system(Foreign.atom("..."))`, with its foreign `system`, appears 8 times in 6 modules.

L5. A parameter name kept only for the page
    - Destructured parameters `Set(list) as set : Set(a)` appear 44 times in ordered_map and ordered_set. The body never uses 41 of those names (OrderedMap 17 of 20, OrderedSet 24 of 24).
    - The name is there only so the page shows it (guide/style.md:41). The language gives no other way.

L6. Private functions that name no type of the program's own
    - Counted over src/stdlib with prelude types only: 38 of 80 private Ernest functions and 58 of 79 private foreign functions.
    - Of the 10 private functions this release added, one: `isLinkLocal(bytes : Bytes) : Bool` (tcp.ern), an IPv6 address carried as raw Bytes.

L7. A host cost repeated in doc text
    - The cost of a raise under a recursion that is not in tail position is written out 5 times: bytes.ern:320, float.ern:118, and string.ern:559, 577 and 613.
    - The rule that a read or accept is dropped on restart is written in 10 lines: io 2, os 2, tcp 6.

SINCE LINES AND REMOVALS

- `Process.runEach`, `Test.reaches` and `Test.ends` each end `since 0.14.0`, and the pages show "*Since 0.14.0.*".
- No module appeared.
- `Test.until`, `runUntil` and the `yield` foreign are gone, and nothing under src, report, guide, examples or tour names them.
- Kept for a reason a later rule removed: I found none. The copies in L1 and L3 are forced by present rules, not left over.

BEHAVIORS CHECKED AGAINST THE REPORT, WHICH AGREE

- A restart under §6.9 kills a program the old run did not give away, keeps one it gave away, and closes its listener before the new run starts. p6 printed `[false, true, false]` for the three, and the new run listened again on the same port.
- `ends` keeps its order promise: 200 of 200 rounds held (p7).
- runEach answers in the list's order, answers `[]` for an empty list, and is killed when its caller restarts.
- String.toInt and String.toFloat do what their pages say, checked against ern_string.erl.

WHAT I READ AND WHAT I DID NOT

Read:
- The whole e1_stdlib.diff, and each changed function in its module as it now stands.
- The `ern doc` page of every changed module (Process's from the build, see 1).
- Report Appendix E.0 to E.28, §3.10, §6.9, §8.6, and the parts of §11.2 on stamps and loads.
- guide/style.md, docs/code_style.md, and the stdlib lines of sizes, clones and restated.
- ern_string.erl, ern_float.erl's `divide`, and ern_streams.erl's `log_stamp`.

Not read:
- The log, the plan, and any other reader's material.
- The runtime Erlang behind the tracer and the reaper.
- §0's principles, which I reread only in part.

Not shown by a program: finding 4, the added claim in 13, and whether finding 1 predates this release.

### Reader E2's report: the shell's Ernest, `git diff v0.13.0 eef1ef4e -- src/shell/ernest/`


Every run below used the clone's `bin/ern`. For the `ern install` runs I built a scratch installation: the clone's `bin` and `build` copied under `scratch/E2/prefix/lib/ernest`, plus an `installed` file. I used two scratch packages, `greet` (modules `Greet` and `Greet.Extra`) and `user` (modules `User`, which uses `Greet`, and `User.Alone`). No process of mine is still running.

No module appeared, and the diff adds no export, so no doc block in my area needs a `since 0.14.0`. None of the shell's modules carries one.

#### Defects

**1. A manual page refused after the build passed hides the install.**
- Place: `install.ern:603-610` (`finished`, the `Passed` branch).
- Code: `let _ <- manualsWritten(pages); let _ <- manualsRemoved(...); sayVerbose(said);`
- What is wrong: when a page cannot be written, the job:
  - exits with status 1;
  - names only the page;
  - leaves the new package installed;
  - skips the `installed …` line, even under `--verbose`;
  - skips removing the pages of modules that are gone.
- Against the report: §11.9 (`toolchain.md:746`) says only "refused with the host's reason, and what the build left stands". `toolchain.md:748` says the package stands "as it stood where the job was refused". Every other refusal of the job means nothing changed. So the user reads this run as a failed install.
- Shown: I made `man3/Ernest.Greet.Extra.3ern` a directory and ran `ern install --verbose pkgs/greet` with VERSION 0.1.1:
  ```
  …compiled…
  wrote prefix/share/man/man3/Ernest.Greet.3ern
  ern install: prefix/share/man/man3/Ernest.Greet.Extra.3ern: illegal operation on a directory
  status 1
  ```
  The manifest then says `"version": "0.1.1"`.
- Fix: say the package line, and run the removals, before returning the page refusal, or add a clause to the refusal that the package is installed. Either way, §11.9 gains a sentence that says which.

**2. `nearestThere` can return a path that is not there, or a file.**
- Place: `install.ern:196-202`, used at `:157`.
- Code: `| None -> path`. Its comment says "the nearest directory above it that is".
- What is wrong:
  - `Path.parent` answers `None` for a bare name (E.14). So when the man directory is named relative to the working directory, the check returns the absent path itself and refuses with a false reason. `held` already defaults to `Path(".")` for the same case (`:156`).
  - The function also returns the nearest path that stands of any kind. A file there passes the access test, and the refusal comes after the build, not "before it writes anything" as §11.9 says (`toolchain.md:724`).
- Shown, with the prefix's `share/man` removed, from `prefix/share`:
  ```
  ern install: man: no such file or directory; run ern install as a user who may write there
  status 1
  ```
  The working directory is writable. From elsewhere the same tree installs fine and makes `share/man` and `man3` 755.
- Shown, with a regular file at `share/man`:
  ```
  ern install: prefix/share/man/man3: no such file or directory
  status 1
  ```
  This comes from `madeOpen` after the build; it has no help clause, so it is not the up-front check.
- Fix: `None -> Path(".")`, and take an ancestor only where `Fs.stat` says it is a directory. A non-directory is refused up front as "not a directory".
- Neither corner is likely: both need `share/man` removed or replaced by hand.

**3. The module's doc block drops two things the job does.**
- Place: `install.ern:5-12`, the doc block on the page `ern doc` writes.
- Claim 1: "Each says nothing else but its refusals … and the build's errors; under `--verbose` it says what `ern build` says of the build". It drops §11.9's "each stale `.erc` the build removed (§11.1)", which is said without `--verbose`. Shown with `ern install` and no flag, after removing `greet/src/greet/extra.ern` from the installed package:
  ```
  removed prefix/lib/ernest/build/package/lib/greet/build/greet/extra.erc
  ```
- Claim 2: "Once the build has passed, each writes the packages' pages". It drops "`ern install` with no argument writes them where its build fails too, of each package that built". Shown in the run of item 4: `wrote …/Ernest.User.Alone.3ern` comes from a failed build.
- Fix: restore both clauses.

**4. The report doesn't settle "each package that built" for a package whose modules were only left uncompiled.**
- Place: `install.ern:223-240` (`rebuilt`) against §11.9 at `toolchain.md:746` and `:736-738`.
- What the code does: it writes the pages of a package whose own modules did not fail but were left uncompiled. That package gets no "does not build" line, although §11.9 promises "a line for each package one of whose modules did not compile".
- Shown: I broke `greet.ern` in the installation, with `user` depending on it, and ran `ern install --verbose`:
  ```
  ern install: User is not compiled, since it uses Greet, which failed
  wrote prefix/share/man/man3/Ernest.User.Alone.3ern
  ern install: greet 0.1.2 does not build; ern uninstall greet, or ern install a version that does
  status 1
  ```
- Only the pages are new: the missing line for `user` is already in v0.13.0's `ern_build` (`IsBroken`).
- Fix: one sentence in §11.9 saying whether such a package "built" (for both its line and its pages), and the code follows it.

#### Clarity

**5. The comment on `markOwn` doesn't say the mark now also hides faults.**
- Place: `shell.ern:2753-2756`.
- Comment: "the session's own processes, which `Process.live()` leaves out, and which its end ends."
- The diff removed the shell's own filter (`State.own`, and `reportFault`'s `Set.contains`). Now only this mark keeps a session's own process's fault from every subscriber (`ern_rt:report/6`, `Own =:= session`). The comment should say so.
- Not shown: it would need one of the session's own processes to fault.

**6. A local `held` shadows the module's function `held`.**
- Place: `install.ern:747` (`let held = …`), inside `manualsRemoved`.
- The function `held(package, job)` is at `:150` in the same module. The local should be `pageNames`, or similar.

**7. `manualsRemoved` reads poorly at its deep indentation.**
- Place: `install.ern:763-772`, a removal lambda at about 40 columns of indent.
- `guide/style.md`: "A part of a long expression is named where the formatter's split reads worse than a name."
- Fix: `let gone = List.sortBy(List.filter(entries, isGone), …)`, and a one-line `removedPage(entry)`.

**8. The page text makes a round trip through Ernest (E.0 rule 1 and leanness).**
- Place: `install.ern:43-46` (`Page(path, laidOut : Optional(String))`) and `:853-859`.
- The host lays out each outdated page's text (`manualPages`), hands every text to Ernest at once, and Ernest hands each one back to the host to write (`pageWritten`).
- `pageWritten` is work Ernest could do over `Fs`: write a temporary file, `setMode 0o644`, rename. The module already stages packages that way, and its doc says "the rest is Ernest over `Fs`".
- Fix: either Ernest writes the page, or `manualPages` answers paths and the host lays out each page at the write. Either way no text crosses twice and no run holds every page at once. I didn't measure the cost.
- `namespaceOf` could also be Ernest string work. It should stay foreign: the §4.2 rule has one owner, as the shell's `segment` foreign already has.

**9. Names that misread their values.**
- `complete.ern:58, 211`: the parameter `entries : Lister` is a function. A reader predicts a list, and `sourceModules:224` rebinds `entries` to the actual list. Rename the parameter, e.g. `listDirectory`.
- `Page.laidOut = None` means "current". A reader would predict a field named for that meaning.
- `listing.ern:8`: `type alias Call = #(Process, Int)` keeps positional access (`#(_, since)`, `#(callee, _)`). A record type `Call(callee, since)` would name both parts.

**10. Comments.**
- `install.ern:142-149` (`held`): "and so `share/man/man3`" is hard to parse.
- `install.ern:584-593` (`finished`): "each of the package's whose module the installation does not hold removed" is garbled. It means "each page at the package's namespace…".
- `style.ern:154` lacks its final period.
- The module doc's list of what the host answers (`install.ern:20-23`) leaves out the access test (`mayWrite`).

**11. Checked and found to match the report, by running them:**
- page writing after a passed build, and the `wrote`/`removed` lines before the package's;
- removal of gone pages on install and uninstall; a directory, `Ernest.GreetX.3ern` and `Ernest.Greet.txt` are left alone;
- directories made 755 and pages 644 under umask 002;
- `man3: permission denied; run ern install …` refused up front, and the same for `ern uninstall`;
- `read-only file system`, shown by pointing `man3` at a link to `/run/credentials/systemd-resolved.service`;
- the startup `chmod` help left out for an escaped path:
  ```
  c\x1Bfg/startup may be written by others than its owner, and is not run
  ```
  and kept for a plain one (`…; chmod go-w plain/startup`);
- `ern shell: the peer peerb is unreachable, or refused this node's key`, status 1;
- `style.named` on `type alias …`;
- `List.maximum` is the same behavior as the old `maximumBy`.

**12. Things kept for an earlier reason a later rule removed:** none beyond the stale `markOwn` comment in item 5. The `ownProcesses` list in `session` still feeds `markOwn`.

**13. The listings' lines in my area.**
- `clones.txt`, `style.ern:98-113` against `155-169`: the new `aliasNames` test against older ones. It is `Test.Case` scaffolding; each test may change alone, so no helper.
- The `complete`, `editor` and `region` clones, and `restated.txt`'s `refusal.ern:97` and `editor.ern:1288` and `1322`, are in lines the diff didn't touch. I didn't judge them.

#### Where the language made the work harder

**14. The `IoReply` alias is copied across four modules.**
- `type alias IoReply(a) = Reply(Either(Io.Error, a))` is declared privately, with an identical comment, in `fs.ern:138`, `os.ern:145`, `tcp.ern:95` and `shell.ern:188`. That is 4 declarations and 52 uses.
- `terminal.ern:81` still spells it out once.
- A private alias can't be shared, and exporting one adds standard-library API.

**15. `Path` has no `compare`.**
- Sorting entries "in the order of the names" goes through `Path.toString` at 2 sites, `install.ern:354` and `:764`; the second is new.

**16. `Fs.makeDir` takes no mode.**
- It makes missing parents with the host's mask, so `madeOpen` (`install.ern:182-192`) redoes the parent recursion itself to set 0o755 on each.

**17. The path is written twice at every file call.**
- The form is `Unpack.Rules.refusedAt(p, Fs.op(p, …, Unpack.Rules.fileMs))`, because `Io.Error` carries no path.
- Count: 15 in `install.ern` (one new), 15 in `unpack/rules.ern`, 2 in `unpack.ern`: 32 sites.

**18. A named predicate needs a type annotation that an inline lambda doesn't.**
- `install.ern:748` writes `fn(entry : Fs.Entry)`. Without it, a scratch program fails:
  ```
  lam.ern:2:36: the type whose field kind is read is not determined … help: annotate the parameter
  ```
  Inline in `List.filter`, the same lambda needs no annotation.

**19. Private functions whose type names no type of the program's own.**
- Count: 140 of 369 private functions in `src/shell/ernest`; 146 if the program's aliases are not counted as its types.
- Method: a script over the signatures. It is approximate, since `Entry` matches both `Fs.Entry` and `Rules.Entry`.
- Of the diff's functions: `nearestThere(Path) : Path`, `madeOpen` and `writable`. `nearestThere` and the existing `isThere` (exists, links not followed) are `Fs`-generic.

#### What I read and did not
- Read:
  - the whole e2 diff;
  - `install.ern` and `style.ern` whole; `listing.ern`'s code; `complete.ern`'s changed functions and `sourceModules`; `shell.ern`'s changed functions, `session`, `reportFault` and `markOwn`;
  - the five pages `ern doc` writes of them;
  - `shell.md` whole;
  - `toolchain.md` §11's escape paragraph, §11.7, §11.8 and §11.9;
  - `library.md` E.0 rule 1, E.14, E.17's listing, and E.21's `live` and `subscribeFaults`;
  - §0, `guide/style.md` and `docs/code_style.md`;
  - the listings' lines for my area.
  - To learn what the foreigns answer, I also read `ern_installation.erl`'s foreigns, `ern_build:packages_built`, `ern_rt:report/6` and `own/1`, and `ern_tree`.
- Not read: the shell modules the diff didn't touch (`editor`, `region`, `history`, `refusal`, `command`, `unpack`, and `rules` beyond `refusedAt`), the shell's tests, the log and the plan.
- Not shown by a run: item 5, and anything about a session's own process faulting.

### Reader E3: the libraries, examples, tour programs and tools' Ernest, v0.13.0 to eef1ef4e


In what follows, `S` is `/tmp/claude-1000/-home-jocke-src-ernest/9e3cbee6-88c8-44ca-a250-7d63f95d7a7c/scratchpad/rel014/scratch/E3` and `CLONE` is the clone. Every program was built and run with `CLONE/bin/ern`, one at a time. No process of mine is left running: the beams that `ps` shows belong to other readers and are seconds old.

#### Defects

**1. `Uri.queryToString` is a `foreign fn` whose work Ernest can do within Appendix E.0 rule 1's bound**
- **Where:** src/libs/uri/uri.ern:487-496, and library.md:1549 (G.12).
- **Quote:** the code is `[] -> "" | _ -> composedQuery(pairs)` and `foreign fn composedQuery(...) = "uri_string:compose_query/1"`. G.12 says: "It is Ernest around a primitive that is the host's `uri_string:compose_query/1`, called where there are pairs (E.0 rule 1)."
- **What is wrong:**
  - Pairs of Strings are values the language owns, so rule 1 makes this Ernest alone unless Ernest costs more than 3× the host.
  - The module already has the octet loop that `percentEncode` uses: `percentEncoded`, `isUnreserved` and `upperDigit`. G.12 calls `percentEncode` Ernest alone.
  - The form serializer differs from it only in three ways: `*` is kept, `~` is encoded, and a space is `+`.
  - The `[]` case exists only because the host answers `[]` when there are no pairs.
- **Shown:** `S/bench/form.ern` holds a `formEncoded` loop shaped like `percentEncoded`, with its pieces joined by `Bytes.join`, and compares it with the host. Three runs printed:
  ```
  [true, true, true]
  small: host 35947 us, Ernest 42553 us   large: host 63865 us, Ernest 45981 us
  small: host 36362 us, Ernest 32376 us   large: host 42137 us, Ernest 65829 us
  small: host 28439 us, Ernest 32095 us   large: host 37354 us, Ernest 44647 us
  ```
  The output is the same as the host's, and Ernest takes at most 1.6× the host's time.
- **Fix:** write `queryToString` in Ernest over the existing loop, and drop `composedQuery` and the `[]` case. G.12 then says "It is Ernest alone". That changes the report, so the user decides.

**2. `Ets.ownedCount`'s doc says the shell names the tables of any input whose process ends, but it names none for an expression**
- **Where:** src/libs/ets/ets.ern:94-96.
- **Quote:** "Where the process of a shell input ends, the shell names each table the process owned, by the table's site, `Ets.new` (report §11.2)."
- **What is wrong:** shell.md:50 says "Where a later input or `:forget` ends the process, the session says each it owned". An expression's process ends as it answers, and nothing is named. The rewrite kept the old text's overclaim.
- **Shown:** in `S/probe` I ran `printf ':load Ets\n{ let u : Ets.Table(String, Int) = Ets.new(); Ets.ownedCount(Process.current()) }\nlet t : Ets.Table(String, Int) = Ets.new()\nlet t = 1\n' | timeout 60 CLONE/bin/ern shell`. It printed `1 : Int` and no line for `u`'s table. Then it printed `t : Ets.Table(String, Int)`, `t : Int` and `Ets.new ended with t`.
- **Fix:** "Where a later input or `:forget` ends the process of an input that bound a name, the shell names each table it owned, by its site, `Ets.new`."

**3. Markdown's module doc gets table cells wrong for a row without outer pipes, and omits a clause of G.2**
- **Where:** src/libs/markdown/markdown.ern:43-47.
- **Quote:** "A table begins after a blank line or another block, never inside a paragraph. … A cell is the trimmed text between two `|`s that no backslash escapes."
- **What is wrong:**
  - G.2 (library.md:1336) also says "at a line that begins no other block" and "a `|` at the line's start or end bounding none".
  - By the page, `a | b` has no cell at all, yet it gives two cells.
  - The page also lets `# a | b` begin a table, and it does not.
  - Both gaps predate the rewrite, but the rewrite touched this paragraph.
- **Shown:**
  - `S/probe/table.ern`: `Markdown.parse("a | b\n--|--\nc | d")` gives `[Markdown.Table(columns = [..Text("a").., ..Text("b")..], rows = [[[Markdown.Text("c")], [Markdown.Text("d")]]])]`.
  - `S/table2/table2.ern`: `Markdown.parse("# a | b\n--|--\nc | d")` gives `[Markdown.Heading(level = 1, text = [Markdown.Text("a | b")]), Markdown.Paragraph([Markdown.Text("--|-- c | d")])]`.
- **Fix:** carry both of G.2's clauses into the paragraph.

**4. `Regex.replaceWith`'s doc promises an order that the report does not state**
- **Where:** src/libs/regex/regex.ern:320.
- **Quote:** "Either fault comes before `f` is called."
- **What is wrong:**
  - G.13 (library.md:1572, 1580) says `f` is called once per match, in order, and that the caller faults. It does not say the fault comes before every call.
  - The code does hold it: `answered(every(...))` runs before the fold, at line 349.
  - A user whose `f` sends a message meets this order.
- **Shown:** `S/order/order.ern` calls `Regex.replaceWith("aé", <\C>, f)`, where `f` prints. The only output was `Order.main faulted: the pattern matched part of a character` with the trace `Regex.answered:202`, `Regex.replaceWith:349`. `f` never ran.
- **Fix:** G.13 gains the sentence, report first (the user decides), or the doc drops it.

**5. `Repository.reportFiles` cites a section that does not hold its list, and it is a second list of the report's files**
- **Where:** tools/repository.ern:16.
- **Quote:** "The report's five files, in order (report §0)."
- **What is wrong:**
  - The order is the one in report/README.md's table, which tools/site/report.ern:29-40 reads.
  - language.md names the files in its preamble, at line 11, which comes before `## 0.` at line 30.
  - So there are two lists that must agree: this one in code and the README's table.
- **Shown:** `sed -n 11p report/language.md` prints "This file holds the report's §0 to §9 …", and `## 0. Introduction` is at line 30.
- **Fix:** one reader of the README's table in Repository, used by documents, words and the site. At the least, cite report/README.md.

#### Clarity

**6. The tools have four readers of a heading's number, and they give different answers**
- **Where:** `Citations.numberOf` (citations.ern:141), `Links.number` (links.ern:221), `Links.part`/`partHeading` (links.ern:252, 266) and `manual.groupKey` (manual.ern:141).
- **Quote:** Links' comment says "A number is read whole and never in part, so that `Appendix E.17 Fs` … numbers nothing".
- **What differs:**
  - `numberOf` reads such a number in part.
  - `numberOf` keys an appendix as `Appendix E`, while Links and `Citations.Piece` key it as `E`.
  - documents.ern:348 `reportKey` only bridges these two forms.
- **Shown:** `S/numbers/numbers.ern`, run with `--load-path CLONE/build/tools`, printed:
  ```
  11.2.1 The shell: Citations.numberOf Some("11.2"), Site.Links.number None
  Appendix E. Standard Library: Citations.numberOf Some("Appendix E"), Site.Links.number Some("E")
  Appendix E.17 Fs: Citations.numberOf Some("E.17"), Site.Links.number None
  ```
  No report heading lacks the dot today, so no listing is wrong yet.
- **Fix:** one reader in Citations, keyed as `Piece` keys; `reportKey` then goes.

**7. A private alias is spelled out at its caller, where an exported alias would serve**
- **Where:** links.ern:49 and report.ern:112; markdown.ern:103 and report.ern:46.
- **Quote:**
  - `PartAnchors` (links.ern:49) is private, but it stands in the exported `parts` and `partsLinked`. So report.ern:112 writes out `Map(String, Map(String, #(String, String)))`.
  - The new private `Markdown.TableRow` (markdown.ern:103) leads to report.ern:46's `Optional(List(List(List(Markdown.Inline))))`.
  - Markdown's page shows `rows : List(List(List(Inline)))` (build/libs/markdown/markdown.md:121).
- **Shown:** another module can name an exported alias. `S/alias/anchors.ern` declares `export type alias PartAnchors = …`, and `S/alias/user.ern` writes `let parts : Anchors.PartAnchors = Anchors.none()`. Both built, and the run printed `0`.
- **Fix:** export `PartAnchors`. Exporting `Markdown.TableRow` adds a library export, which is the user's call, and it would carry `since 0.14.0`.

**8. manual.ern writes a stable sort by hand, and two of its names mislead**
- **Where:** manual.ern:113-126 (`merged`), 109, 106, 27, 41.
- **What could be shorter:** `merged` is 13 lines over two lists that are each ascending. `List.sortBy` is stable (library.md:300), so `List.flatMap(List.sortBy(keyed <> added, fn(#(key, _)) = key), fn(#(_, group)) = group)` gives the same order.
- **A latent inconsistency:** the added parts default to key 0 (line 109), while the chapter's own groups default to the last key (line 106). It is harmless only because every part's heading is numbered.
- **Names:**
  - `report` (line 27) is toolchain.md's path, one of the report's five files.
  - `section` (line 41) is the whole chapter with its parts.
- **Not shown by a run**, because the tool writes into the clone. I read it, and the built `ern.1` lists 11.2, 11.2.1 to 11.2.17, then 11.3, in order.
- **Fix:** use the `sortBy`; rename `report` to `toolchainPath` and `section` to `chapter`.

**9. report.ern reads report/README.md twice**
- **Where:** report.ern:32 (`read`) and report.ern:215 (`contentsWritten`), each calling `Run.documentOf(.., "report/README.md")`.
- **Fix:** `Report` keeps the README's opening blocks from `read`.

**10. Uri's module doc decodes "as a browser encodes"**
- **Where:** uri.ern:29-30.
- **Quote:** "parts and decodes them as a browser encodes a form".
- **Fix:** follow G.12: "reads them as the URL Standard's form parser does".

**11. Time's module doc gives a text form an owner the reader cannot identify**
- **Where:** time.ern:7-8.
- **Quote:** "A text form of a date belongs to its owner, which writes it over `toCivil`". This was rewritten from "is its format's". It mirrors G.13's "its owner's", but the reader cannot tell whose owner is meant.
- **Fix:** "Time writes no text form of a date: a program writes the one it needs from `toCivil`'s fields, and `Clock.toString` writes RFC 3339's."

**12. The two replacement docs differ on `$1`**
- **Where:** regex.ern:280 and regex.ern:312.
- **Quote:** `replace` says "A `&`, a `\1` or a `$1` … is written as itself". `replaceWith` names only `&` and `\1`.
- **Shown:** `Regex.replace("a1b22", digits, "<&\1$1>")` gives `"a<&\\1$1>b<&\\1$1>"` (`S/probe/probe.ern`).
- **Fix:** name `$1` in both.

**13. lease_broker's client state and the broker's state share one name**
- **Where:** examples/lease_broker.ern:382, 252, 352.
- **What is wrong:** the client's state was renamed from `held` to `leases`, which is also the name of the broker's `Leases` record. That gives two values of two types under one name in one module. The rename happened because `held` became the new call.
- **Fix:** keep the parameter `held` and name the call `holdings(broker)`.

**14. `filedShown` does not say what it answers**
- **Where:** links.ern:76.
- **What it is:** it answers the `Shown` of a report file or of a page `ern doc` wrote.
- **Fix:** `pageShown`.

**15. words.ern restates ern_page.erl's since-line rule**
- **Where:** words.ern:389-410 (`docOf`, `withoutSince`) and ern_page.erl:216-229 (`split_since`, `is_since_version`).
- **What it is:** words.ern grew from 293 to 844 lines with the two new listings. Its doc-block reading copies ern_page.erl's since-line rule, so two copies in two languages must agree.
- **Not shown wrong.**
- **Fix:** a comment that cites ern_page.erl, or a test that holds the two to one answer.

**16. Json's page leaves out the byte for a bad escape**
- **Where:** json.ern's doc; the report's G.6.
- **What is missing:** G.6's "the one after a `\` that begins no escape" is absent both before and after the rewrite.
- **Not shown by a program.**
- **Fix:** add the clause.

**Kept for a reason that a later rule removed:**
- `Repository.reportFiles`, a hard-coded list; the site now reads the README's table (5).
- `reportKey`, which exists only to bridge the two appendix key forms (6).
- `queryToString`'s `[]` case, which exists only for the host's answer (1).
- The ownedCount sentence (2) and the table paragraph (3), both carried over from the old text by the rewrite.

#### Language friction

**17. Compiling a literal regex pattern or faulting**
- **The form:** `match Regex.compile(\`…\`) { Right(pattern) -> pattern | Left(error) -> fault(error.message) }`.
- **Count:** 14 sites in my area's code (words 5, links 4, citations 2, documents 1, code_block 1, regex 1), plus 9 in doc examples. 23 across all the repository's Ernest, out of 25 `Regex.compile` calls.
- **Why it is friction:** each is a pattern fixed in the source, whose failure is a programming error.
- **A missing library function:** one that compiles a literal pattern or faults. It would be a second way, so the user decides.

**18. A guard written as `let _ <- if c then Left(text) else Right(Unit)`**
- **Count:** 6 sites in my area (manual.ern 3, one of them new at :40; flakes, template and unicode_width 1 each), and 13 across all the Ernest.
- **What is missing:** Either has no function that answers `Left` when a condition fails (library.md:567-574).

**19. Grouping a list at each element that starts a group, written as a fold and a double reverse**
- **The form:** a fold, then `List.reverse(List.map(groups, List.reverse))`.
- **Count:** 5 sites (documents.ern:104 and 873, manual.ern:135, words.ern:383 and 525). Three of them are new: `manual.grouped`, `words.docBlocks` and `words.sectionsOf`.
- **What is missing:** List has `splitWhile` and `partition` (library.md:328-329) but no function that splits before each element a predicate holds for.

**20. The projection `C(=field) -> Some(field) | _ -> None`**
- **Count:** 33 sites in my area and 45 in all; report.ern:46 `tableRows` is new.
- This is ordinary ML; I note it for the count only.

**21. Private functions whose type names no type of their own program**
- **Count:** 319 of 713 private top-level functions in my area. Tools count as one program; each library, tour step, upgrade version and example counts as its own.
- **In the changed modules:**

  | Module | Naming no own type |
  |---|---|
  | manual.ern | 22 of 22 |
  | words.ern | 22 of 38 |
  | links.ern | 18 of 36 |
  | uri.ern | 15 of 19 |
  | report.ern | 2 of 11 |
  | regex.ern | 1 of 4 |

- **What it shows:** most are ordinary helpers over String, Bytes or `Markdown.Block`. manual.ern carries an unnamed group, `List(List(Markdown.Block))`, and an unnamed keyed group, `#(Int, List(Markdown.Block))`, through every function.
- **The script:** `S/scripts/foreign_typed.py`.

**22. An interpolation holds no call**
- In my probe, `"\{Io.show(Citations.numberOf(title))}"` was refused with "`\{` needs a name, or a field of one, followed by `}`", and the help named the fix.
- It cost one `let` per value. This is §2.5's rule, so it is not a defect.

#### `since 0.14.0`, and each changed behavior against the report

**`since 0.14.0` on the exports the diff added:**

| Export | Ends with `since 0.14.0` |
|---|---|
| `Regex.replaceWith` | yes |
| `Uri.parseQuery` | yes |
| `Uri.queryToString` | yes |
| `Regex.replace` | its type changed only, so correctly none |

- No module appeared in my area.
- The tools' new exports carry no `since`: `Citations.numberOf` and `shownKey`, `Repository.reportFiles`, `Site.Report.Report`, `read` and `chapters`, and `Links.parts` with its new signature. Tools are unversioned.

**Changed behaviors, each against the report sentence that states it:**
- **`Regex.replace` and `replaceWith` (G.13, line 1572):** agree with the report, apart from finding 4. The run is in finding 12.
- **`Uri.parseQuery` (G.12, line 1547):** agrees. On `["a=1&&b","a==b","a=%2B","+=+","a=%E2%82","%"]` it gives `[Some([#("a","1"),#("b","")]), Some([#("a","=b")]), Some([#("a","+")]), Some([#(" "," ")]), None, None]`.
- **`Uri.queryToString` (G.12, line 1549):** agrees, apart from finding 1. It gives `["a%0Ab=%00","%C3%A9=%E2%82%AC","a=b&="]`.
- **Markdown, a tab beside a mark (G.2):** agrees. The tab case gives text, and `x *a* y` gives emphasis.
- **Json, "a closing bracket after a comma":** agrees. `Json.parse("[1,]")` gives `UnexpectedByte(93, …col 4)`.
- **lease_broker (§6.6, §6.9):**
  - The header's three transcripts match a run, apart from the stderr time, which appears only off a terminal (toolchain.md:226).
  - The tests passed: `4 cases, 0 failed`.
- **remote_counter (language.md:1124):** agrees.

**Doc rewrites read against Appendix G:** in ansi, base64, crypto, time, utilization, proxy, json and ets, the changes drop only citations, change no claim and add none. The exceptions are findings 2, 3, 4, 10 and 11. code_block's `Positional` reading against §2.4: read, with no finding.

#### What I read and what I did not

**Read:**
- e3_rest.diff whole, and each changed function in its module.
- The built pages under CLONE/build/libs. `ern doc <file>` refused with "not under the source root", so I read the pages already built, which are newer than the sources.
- Appendix G (library.md:1300-1640), E.0, §0, §2.4, the alias rules of §3.12 and §4 (language.md:459), §6.6, shell.md's headings and line 50, toolchain.md:226 and report/README.md.
- guide/style.md and docs/code_style.md.
- My area's lines of sizes.txt, clones.txt and restated.txt. Their clones in json, regex, words, documents, markdown and citations are test shapes.

**Not read:**
- markdown.ern, documents.ern and code_block.ern whole, only their changed functions.
- The tour's programs: the diff changes only tour/README.md, which is not in my area.
- tools/install.sh and tools/version.sh, which are shell, not Ernest.

**Not run:**
- The site and manual tools, since they write into the clone.
- Any make target.

### Reader S (security) report: release review before 0.14.0, clone at eef1ef4e, read against v0.13.0.


I found two real exposures. Both come in through a package archive's `build` directory, and one change to §11.9 closes both. I also found one fault in `ern unpack` and two hardening items. I ran every demo below myself from `rel014/scratch/S`, one after another; their outputs are quoted. None of my processes are left running. The epmd that is running was started on Dec 11 and is not mine. The `beam.smp` processes under `scratch/C4b` and the build of `i5.ern` belong to other readers.

#### Defects

#### Real exposures

**1. An archive's `build/c.erc` is taken as current, so code that is in no source runs.**

- Place:
  - `report/toolchain.md` §11.9, line 673, and the member rules at line 689, which say nothing of `build`.
  - `src/toolchain/builder/ern_build.erl:2703` `current/6`.
  - `src/shell/ernest/unpack/rules.ern:131` `unpackedMember`, which writes a member under `build` like any other.
- Quote (§11.9): "`ern build` then builds each named package, ... compiling its `src` into its `build` as it compiles a directory (§11.1)".
- What is wrong:
  - `current/6` judges an `.erc` only by its ErnI chunk (source hash, path, resolved names, compiler) and `is_loadable`. Nothing ties the Code chunk to the source.
  - That is sound for one's own build root, but here an archive supplies the file. Take a `.erc` whose ErnI chunk is copied from an honest compile and whose code comes from another. It passes `ern unpack` and is read, not compiled, by `ern build`.
  - Someone who reviews the package's `src` (and sees no `ebin`) is reviewing code that does not run.
  - `ern install archive` takes the same path through `Rules.judged` (I read this, did not run it).
- Demo, in `scratch/S/erc/victim`:
  - The archive `lib/c-1.0.0.tar.gz` holds `c-1.0.0/{package.conf, VERSION, src/c.ern, build/c.erc}`.
  - `src/c.ern` is `export fn greet() : String = "the source you reviewed"`.
  - `build/c.erc` was made by `scratch/S/tools/graft.erl`: an evil compile's chunks, with ErnI, ErnC, Docs and Dbgi taken from the honest compile.
  - `main.ern` is `Io.println(C.greet())`.
  ```
  $ ern unpack                     -> status 0
  $ ern build --verbose src
  package c 1.0.0
  source root lib/c/src
  build root lib/c/build
  read C from lib/c/build/c.erc
  compiled Main from src/main.ern to build/main.erc     -> status 0
  $ ern run build/main.erc
  code that is in no source
  ```
- Fix: `ern unpack` and `ern install` refuse an archive member under the package's `build`, for example "`c-1.0.0/build/c.erc` stands in build, which ern build writes", and §11.9 gains that sentence. This also closes 2.

**2. An archive's `build/*.beam` gets past the shared-`.beam` refusal and shadows another package's module.**

- Place:
  - `report/toolchain.md:718` (the refusals cover `ebin` only) and `:645` (each named package's `build` is on the load path ahead of its `ebin`).
  - `src/shell/ernest/unpack/rules.ern:166-168` `ebinOf`.
- Quote: `Written(segments = ["ebin", name]) when String.endsWith(name, ".beam") -> Some(name)`. §11.9: "It refuses an archive whose `ebin` holds a `.beam` of a name that another named package's `ebin` holds".
- What is wrong: the same `.beam` placed under `build` is not tested. Package `a`, listed before `b`, replaces `b`'s Erlang module, even in a program that never uses `a`.
- Demo, in `scratch/S/shadow`:
  - `a-1.0.0/build/bhelper.beam` is in a's archive; `b-1.0.0/ebin/bhelper.beam` is in b's.
  - `B.hello` is `foreign "bhelper:hello/0"`, and main calls only `B.hello()`.
  ```
  $ ern unpack                -> status 0
  $ ern build src             -> status 0
  $ ern run build/main.erc
  from a's build, shipped in a's archive
  ```
- Contrast, in `scratch/S/shadow2`, with the same `.beam` moved to `a`'s `ebin`:
  ```
  ern unpack: lib/a-1.0.0.tar.gz: bhelper.beam is b's too, and the host loads one
  ern unpack: lib/b-1.0.0.tar.gz: bhelper.beam is a's too, and the host loads one
  unpack status 1
  ```
- I also tried `a-1.0.0/build/ern_json.beam` against the toolchain's own Json library (`scratch/S/libshadow`). The run printed `null`: the toolchain's module was found first. So the rule against the host's own and the toolchain's modules is not bypassed in practice; only the shared-`.beam` rule is.
- Fix: the fix in 1, or else hold `build`'s `.beam` files to the `ebin` tests.

#### Defect

**3. `ern unpack` faults on an archive whose non-regular member's name begins with `/`.**

- Place: `src/shell/ern_unpack.erl:74` `files/1`, and `report/toolchain.md:689`.
- Quote (§11.9): "An empty segment and a `.` name nothing, wherever they stand in a name."
- What is wrong:
  - OTP's `erl_tar` (stdlib-8.1.2, `extract2` at line 448) turns its accumulator into the atom `leading_slash` on such a member. The next regular member then raises a `case_clause`.
  - If that member comes last, `extract` returns bare `ok`, which `files/1` does not match either.
  - So an archive the report calls valid ends the job with a stack trace instead of being unpacked or refused.
  - `ern install archive` shares the path through `Rules.judged` (I read this, did not run it).
- Demo, in `scratch/S/u1`, an archive made by `tools/mktar.py slashdir` with members `/leaf-1.2.0/` (a directory), `leaf-1.2.0/package.conf` and `leaf-1.2.0/VERSION`:
  ```
  Ernest.Unpack.main faulted: foreign function ern_unpack:files/1 raised error:{case_clause,{ok,{"leaf-1.2.0/package.conf",<<"{\"ernest\": \"0.1.0\", \"packages\": []}\n">>}}}
      erl_tar:extract2/4:448
      ...
      ern_unpack:files/1:74
      Ernest.Unpack.Rules.files:384
  unpack status 1
  ```
- Contrast, in `scratch/S/u2`: a regular member `/leaf-1.2.0/package.conf` unpacks with status 0 and writes `lib/leaf`, as the report says it should.
- Fix: extract only the regular members, passing `{files, Names}` taken from what `members/1` lists, so no directory reaches erl_tar's `leading_slash` branch. The OTP bug can also go into `docs/otp_bugs.md`'s queue.

#### Hardening (no exposure shown)

**4. `ern install dir` follows a link swapped in after the listing.**

- Place: `src/shell/ernest/install.ern:341` `Fs.read(entry.path, …)` and `:351` `Fs.list(entry.path, …)`, in `copied`.
- Quote: "a link, a named pipe, a device or a socket refused".
- What is wrong: the kind is judged from the parent directory's `Fs.list`, then the path is read by name, and the read follows a link. Someone who can write the source directory while it is installed can swap in a link to a file only the installer can read, and it gets copied into the installation's package.
- Not shown: it needs a race.
- Fix: test the path again for a link after the read (`Fs.readLink`), or open it without following links.

**5. No bound on what an archive expands to.**

- Place: `src/shell/ern_unpack.erl:56` and `:74`.
- Quote: `erl_tar:extract({binary, Bytes}, [memory, compressed])`.
- What is wrong: a small pinned archive of zeros expands in memory without limit. `members/1` already reads each member's size and drops it. The archive is sha256-pinned by the user, so this denies only the job.
- Not shown.
- Fix: erl_tar's own `{max_size, N}` option, with a sentence in §11.9. This is a new rule, so it is the user's decision.

#### Clarity

None found in my area.

#### Where the language made the work harder

None. The Ernest I wrote was only the small demo modules above.

#### Kept for a reason a later rule removed

None found. ssl's `alert_timeout` was removed this release along with its reason, since the custom transport `ern_tls_transport` now does the closing; `ssl_gen_statem` uses the setting only for gen_tcp.

#### Findings I could not show

- 4 and 5, as said above.
- The `ern install archive` path for 1 to 3, which I read but did not run, since it writes the installation.
- Two things I checked and recommend leaving:
  - `ern_chunk.erl:96`'s `binary_to_term` without `[safe]` on an archive's chunk. The package's code runs at the next run anyway, and `[safe]` would refuse atoms that are not yet loaded.
  - The configured `startup` is tested by mode, not owner (`shell.ern:609`). This matches §11.2.15 and §12.5, and the node refuses a configuration directory that others may write.

A failed `erl` run of my own wrote an `erl_crash.dump`; I removed it. None is in the clone or the checkout.

#### What I read, and what I did not

**Read:**
- Report:
  - `language.md` §8.4.
  - `toolchain.md` §11.2 (its opening), §11.3 and §11.9.
  - `shell.md` §11.2.15 and §11.2.16.
  - `library.md` E.14 (Path), E.17, E.18 and E.23.
  - `runtime.md` line 213.
- The diff: all of `rel014/diffs/s_security.diff` for its code. The stdlib's doc-comment changes I only scanned.
- Code:
  - Unpack and install: `ern_unpack.erl`, `unpack.ern`, `unpack/rules.ern`, `install.ern`, `ern_installation.erl` (manual pages: names, the removal prefix, mode 644).
  - The markdown library's roff escaping.
  - Build: `ern_build` `current/6` and `packages_built`; `ern_cli` `start` and `host_path`; `ern_package` `held_to_release` (the floor is checked first); `ern_page`; `ern_job` `write_output` and `make_private_dir`; `ern_conf` `decoded`.
  - The node's key and configuration directory: `ern_node` `made` and `written`.
  - TCP and TLS:
    - `ern_tcp`: the closer, `accept_opened`, `verification`, `verify` and `pinned`.
    - `tcp.ern` `isRefusedHost`.
    - `ern_tls_transport`.
  - The restart's ending: `ern_rt` `opened_ended` and its kin, and `opened_now` in `ern_os` and `ern_fs`.
  - `ern_os`'s helper framing (packet 4, tagged replies).
  - `ern_boundary` `wrapped` and `arm`.
  - The shell's lock: `ern_shell` `keep_lock` and `node_locked`.
  - `shell.ern` `readStartup`, and `shell/history.ern` (a link at the history file is refused, the directory set to 0700).
  - Libraries: `uri.ern` `parseQuery` and `queryToString`; `regex.ern` `replace` (literal) and `replaceWith`; `path.ern` `under` and `from`.
  - The json, crypto, ets and utilization diffs, which are refactors.
  - `ern_examples`'s temporary directory.
  - `site.js` navigation (`pageLink`, `navigate`, `indicated`): links are checked to be same-origin, the fetched page is parsed with `DOMParser`, and there is no `innerHTML` sink.
- None of these gave a finding beyond 1 to 5.

**Not read:**
- `src/runtime/c_src/ern_exec.c`, the helper's C, which is unchanged since v0.13.0.
- `ern_stdin` and `ern_streams` beyond seeing that their code moved out of `ern_rt`.
- `Tcp.connectTls`'s path for a handshake the far end closes, beyond `io_error` mapping `closed` to `Closed`.
- `src/nodes` beyond `ern_node`'s creation of the key and directory.
- The log and the plan, as the brief said.

### R, the round: reader K over `eef1ef4e..d76ddcc4`, the report, the guides, the tour, the README and the argument

Programs under the probes directory's `release_0140/round/scratch/`. Clone and checkout status unchanged; no process left.

#### Defects
1. language.md:1148 (§8.4), soundness.md:54, :161 (I2). A never-given process passes the boundary at `Address(a)`, `a` a result variable no parameter names; the caller picks `a`, a message of another type reaches the mailbox. t14/h4.ern (`foreign fn addressOf(p : Process) : Address(a) = "k_help:mine_of/1"`, `let c : Address(String) = addressOf(Process.fromAddress(v)); send(c, "x")` to an `Int` victim -> victim faults badarith in `n + 1`); t6/h1.ern alike with `erlang:self/0`. Caught: Address(String), Address(#(Never, Int)), Address(List(a)) (g2, g4, h2), a variable a parameter names (t14/h3), an address that crossed (t14/h6). §8.4's **Type variables** ("matches no value", "meets such a variable only at a value of it") reads as letting it through. soundness:54 "no address Ernest code holds lets a message of another type reach a mailbox" fails. Fix: §8.4 "A type variable is no such `m`: at `Address(a)` the process is a bad value, whatever names `a`", and the code.
2. toolchain.md:373 (§11.5) "The checker reports the first error of each definition" vs :389 (a block's statements after an error checked). t15/n1.ern: one fn, four errors. Outside a block holds (n4), a recursive group one error (n3), :389's late errors hold (n2). Fix: "The checker reports the first error of each definition, and of a block each error the next paragraph adds, a recursive group (§3.9) being one definition. An error in what a module declares ends the module's check and is reported alone:".
3. soundness.md:161, :184, :190, from I2's new case. :161 second sentence `M′` is the mailbox type of the process b reaches: at Address(m) with no constructor M′ is m. :161 "which no `send` reaches": a send through adapted(b, f) reaches, with f's fault (t6/g1.ern prints `G1.main faulted: boom`); "through which no value reaches the mailbox". :190 **send** names two cases, I2 now has a third: "or τ has no constructor, and the step is never taken". :184 **receive** seventh way: "the program's own at the type it crossed at" — exception: the program's own at a type it never crossed at.
4. guide/deployment.md:347 (§6.2): "`:load` reads a module's source under the shell's source root ... by default the root package's `src` where the shell reads a manifest, and the working directory otherwise" — in an attached shell's paragraph; toolchain.md:629 "An attached shell reads none". dep/run2.sh: attached: `no module Fixmod under the source root .`, Topmod from topmod.ern; plain shell: Fixmod from src/fixmod.ern. Fix: "That is the directory `--source-root` names, or the working directory. An attached shell reads no manifest, so it does not take a package's `src` by default."
5. guide/language.md:1992 (§6.6) "A sibling runs on until it next waits: in a receive, in Clock.sleep, or for the answer to a call or to a Code.load." §6.9 (language.md:1041) adds Test.reaches/Test.ends, waits out Peer.find/spawn/utilization. t9/s1.ern. "A sibling that never waits is never restarted" no longer whole. Fix: add Test.reaches/Test.ends; "A wait for a peer's find, spawn or utilization is waited out first."
6. guide/language.md:278 "`compare`, `negate` and `show` after the dot of a member or a requirement"; §2.4 gives a member compare and negate alone; t13/sh1.ern `fn Coin.show` refused `show cannot be a member of Coin`. Fix: "`compare` and `negate` after the dot of a member's name, and those two and `show` after the dot of a requirement;".
7. toolchain.md:409 "A use of an alias whose declaration has an error draws no error of its own." vs :435 alias as a namespace refused. t2/c14.ern (`type alias Money = Nosuch`, `Money.toString(3)`): both `unknown type Nosuch` and `Money is an alias, which is no namespace`. Fix: :409 "as a type", or the second error goes.

#### Clarity
8. language.md:1039 (§6.9) "and what it takes is lost": holds for a wrap (t16/rd.ern + feed.sh). An adapted address's function on delivery: its result is sent on; "A message that arrives while the process restarts is dropped or taken by the new run". Not run (two nodes).
9. language.md:1041 (§6.9) names Peer.find, Peer.spawn, Peer.utilization, Peer.compute; Peer.spawnMonitored and Peer.computeAnywhere not named. "Wait" in two senses; E.22 "takes no restart until it waits (§6.9)" reads wider.
10. language.md:1148 (§8.4) last sentence "A message that foreign code delivers crosses no boundary (§4.7), and a `Process` in it that names a check's process names that one." "delivers" two senses (checked on delivery); §4.7 does not say a delivery crosses nothing, **What is checked** does. Behavior matches (t14/q1.ern). Fix: "A message that foreign code sends to a process by its host identity crosses nothing (**What is checked**), and a `Process` in it that names a check's process names the check's process."
11. language.md:90 (§2.1) "A line break means more in four places": §2.2 `//` end, §2.5 literals. Fix: "Between tokens, a line break means more in four places".
12. language.md:1529 (App. A) "`abstract` before an `AliasDecl` parses, and §11.5 refuses it." The rule stands only in the diagnostics; §3.12 could gain "An alias is not declared `abstract`."
13. toolchain.md:435 "its help the name with the expansion in the alias's place": `Money.compare(m, m)` -> help ``write `Int.compare` `` (t2/c18.ern), which §4.5 refuses in an expression.
14. toolchain.md:756 (§11.9) "the job removes first the pages it is to remove and says the package's line": the package's line only under --verbose; "removes first" vs :754 writes then removes.
15. toolchain.md:405 "A statement whose type has no constructor (§3.5) has, in place of the help that discards a value, …" after a sentence on a help that "discards the lambda's value"; name §5.4's `let _ =`.
16. library.md:784 (E.18) listener "until a restart of its owner closes it (§6.9)" vs socket :778, open file :708, program :1030 "as §6.9 says".
17. guide/deployment.md:207 "unless more than 1 MB waits for that peer" vs guide/language.md:847 "once 1 MB is queued", language.md:1286 "once 1 MB waits there". Fix: "once 1 MB waits".
18. shell.md:123 `:load ./counter.ern` refused with no help (t8/in1.txt). Sentence: "its path from the source root, with no `.` segment".
19. README.md:99 "a node started with `--config-dir` needs a kernel of 5.3 or later": no sentence of report or guides states it.

#### Read twice (report)
- language.md:90: list; 35 words. Four list items; the second "after an expression, `type`, `abstract`, `foreign` or `export` begins a declaration only where it is the first token of its line (Appendix A)".
- language.md:538 "Two values that `Foreign.term` took compare as the runtime's terms": "`Foreign.term(a) == Foreign.term(b)` is the runtime's equality of the two terms (§3.10), in any module and whatever the types of `a` and `b` derive."
- language.md:729 "though" clause: "… wherever the `if`, the `match` or the `receive` stands: `spawn(if c then tick(0) else tick(1))` builds. A statement and a branch still take the types §5.4 and §5.8 ask."
- language.md:1039: "A read of standard input, a socket or a program that waits in such a function is not dropped where the recipient restarts (§12.1, Appendix E.18, E.23). What the read takes is lost."
- language.md:1148 "is read, where it crosses the boundary, on the check's node as naming the process behind the check, and on any other node as it stands": "Where a `Process` that foreign code gives names a check's process (§10), the boundary reads it. On the check's node it names the process behind the check, and on any other node the check's process."
- toolchain.md:331 "A page holds the line that ends a document, its toolchain's version, as a comment at the head of its source.": line also names the module's source (`.\" Generated by ern 0.14.0-dev from counter.ern.`); "source" two senses. "A page's roff begins with a comment that holds the document's last line."
- toolchain.md:389, 49 words: "Some errors show only once a definition's types are all inferred, a `match` that is not exhaustive (§5.9), a restriction a call places (§3.10) and a requirement not supplied (§4.9) among them. The checker looks for them only where the definition has no other error, and reports the first alone."
- toolchain.md:744: "Where a module failed, the job's last lines say what stays and the way out. Each package one of whose own modules failed has a line. A package whose modules were only left uncompiled for another package's (§11.1) has none."
- shell.md:123, over 60 words: "Any other text is refused, `counter.ern is not a module name: …`. The refusal has the help `` `:load Counter` loads counter.ern`` where a module's source stands at the text read as a file's name, as its path under the source root, with `.ern` or without, or as a module's name with `.ern`."
- library.md:737 Fs.setMode "0o600, which sets": "the permission bits, as the host writes them, 0o600; the write sets the file's access and modification times to the second of the call; …".
- library.md:1094 reaches: "It asks `check` in the caller's process, first at the call. Where that first ask passes, the answer is `Passed`, though reading the statuses took longer than `ms` milliseconds."
- runtime.md:510 "`Type` the type it gives its value at alone": "`{shown, Type}` is `Foreign.term`'s supply: the type it gives its value at, with no `Abstract` list."
- Guide: deployment.md:209 "A call from another node to a process that died this way ends by the death only when the watchers of that process are told."

#### Nothing found
Declaration words (t1), abstract and alias (t2, t13), equality across modules (t7), §5.2/§5.10 (t5, t3), §6.9 wrap restart and E.24 (t16/w1, t9/r1), library (t9/l1, l2, t16), §11.2.8 and §11.5 (t8, t4, t16/handler, t17), the guides (dep/run.sh 2904 bytes, ern stop, 143; t10-t12), App. H version 5 in four places.

#### Not done
Not run: ern install/uninstall (§11.9 lines after a failed build, refused page, man pages); restart in Peer.find/spawn/utilization; adapted address's function across nodes; README's and tour's two-node sessions. Read in part: much of language.md outside the diff; soundness sections 1-5 only.
