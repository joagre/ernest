# The findings of the release review before 0.13.0

Found on 2026-12-05 over commit `b650ea2d`, by the release review of [`reviews/release.md`](reviews/release.md). It is Milestone 0.13.0's item 5, step 2. The lines sorted from the readers' lists come first, then what the builds made of them, and the lists stand whole below.

A finding is named by its list's heading and its number, `M 1` or `E1 L2`, since the lists number alike. Where a list numbers each group afresh, the group's first word stands between.

The readers' programs, their briefs, the listings and the checks' outputs are kept outside the repository, in the session's probes directory, `release_0130/`. A path below written `scratch/X/…`, `listings/…`, `diffs/…`, `checks/…` or `bench/…` is under it. `clone/`, or `CLONE`, is the clone the readers read, which a fresh clone of `b650ea2d` makes again, and a path of the repository is the clone's.

## The readers

Seventeen readers, each an agent of its own with the brief `briefs/X.md`. P, K and N ran on the stronger model, and the rest on the coding model at the stronger effort, the readers of the guides among them, to spare the stronger model's share.

The review before 0.11.0 read the report whole, and the review before 0.12.0 read its diff since `v0.11.0`, so the report's readers read its diff since `v0.12.0`, 2,304 lines, each changed sentence in its section read whole. The code's readers read their parts' diff since `v0.12.0`.

| Reader | What it read | Its defects |
|---|---|---|
| P | the report's diff against §0 | 7 |
| K | the report's diff and the argument, cold | 8 |
| U | the guides' and the tour's sections that teach what changed | 9 |
| N | the newcomer, with the program `depot`, 462 lines in 6 modules, built, its 14 cases passed and run | 4 |
| L | the Erlang programmer | 1 |
| M | the Gleam programmer | 3 |
| C1 | the parser, the formatter, the Emacs mode and the emitter | 4 |
| C2 | the checker | 4 |
| C4a | the runtime's processes, restarts and code | 3 |
| C4b | the runtime's sockets, files and programs, and the helper | 4 |
| C5 | the shell's Erlang | 4 |
| C6 | the command line, the builder and the nodes | 2 |
| C7 | the tests, the tools and the site | 3 |
| E1 | the standard library | 4 |
| E2 | the shell's Ernest, `ern install` and `ern unpack` | 4 |
| E3 | the libraries, the examples and the tools' Ernest | 3 |
| S | security, over the paths a far end, an archive or a file's other writer reaches | 3 real, 6 hardening |

P's counts: declarations 377 to 384, types 30 to 31, libraries 69 to 53, jobs 10 to 12, glossary entries 195 to 198, lexical rules 22 to 24, the form's version 3 to 4.

## The checks

On nike, OTP 29.1.3, in the clone. A fresh clone's `make` and `make test-full` passed, alone, with no test run again, in 444 s. `make sections` named no section without a test. `make sanitize`, `make load` and `make service` passed, and `make test-browser` passed three times, 20 tests each. The panel ran against a real shell on a server of the site's, ernest-httpd from its checkout on 127.0.0.1: a session started from the shell's page and from a Try it, a block pasted and loaded, a transcript's input pasted, Stop, Start and Restart, and the warning, its Extend and the expiry, each as `design/site.md` says.

`make bench` ran three times against nike's release tables of 0.12.0: of 266 rows, 16 were worse by more than a fifth on the median, and all but two had a run at the reference. Those two are one cost, restarting's entry and return, in all three runs: 185.9 ns to 249.0, 279.0 and 281.2 (`restarting.txt`), and 206 to 285, 303 and 299 with a `try` (`bench.txt`). It is *Z4*.

OTP made no release since 29.1.3, which the review before 0.12.0 read, and each issue and pull request [`otp_bugs.md`](otp_bugs.md) cites stands as it says.

## The lines

The buckets of `reviews/release.md`'s step 4: `1` a document's plain fix, `1r` the report's or the plan's, `2a` code that changes nothing seen, `2b` code that follows a report sentence it broke, `3` for the user to decide, `4` filed, `5` clarity.

### Bucket 1

- **U 8, N 1** `1` user — guide/language.md:177: the paragraph explains `<>` ("`<>` joins two strings"), which the program at :167 no longer uses, and not the hole `\{name}` it does use. Fix: "`\{name}` in a string writes `name`'s value into it (§2.5)". Owner: guide.
- **U 14** `1` user — guide/language.md:413: "a tuple and a list where every component's type does"; a list has one element type. Fix: "a tuple where every component's type does, and a list where its element's does". Owner: guide.
- **U 13** `1` — guide/language.md:761: an open effect variable settles as none, omitting §4.6's effect variable as a type argument settling as `Never`. Fix: add that case in a clause. Owner: guide.
- **N 17, L 7** `1` user — guide/language.md:841: three conditions of the `self` exception in one relative clause; readers lost. Fix: split into a short list of the three conditions, with one such function and its printed type. Owner: guide.
- **U 4, P 13 (§5.2 and §3.7)** `1` user — guide/language.md:1762: "`fault` has every type", no line teaching §5.2's refusal of a never-returning call as an argument; no guide or tour line cites §5.2 or §3.7. Fix: add that such a call is refused where it would be an argument (§5.2). Owner: guide.
- **N 16, L 9, M 12** `1` user — guide/language.md:1766, :1772, :2817; deployment.md:98; why.md:308: "but" meaning "except" reads as a contrast. Fix: "except" at each. Owner: guide+guide-other.
- **N 24** `1` user — guide/language.md:1967: "the fault line names the child's binding" holds only where the spawn is written in the binding; children spawned at one site share one line. Fix: say the line names the spawn's site, which several children at one site share. Owner: guide.
- **L 4** `1` user — guide/language.md:1975 against :1979: "a call to it answers `None` until every sibling has reached a wait" reads as an immediate `None`; a run shows the call waits to its deadline and an expired request is still served. Fix: "a call to it waits, and answers `None` where its deadline passes before every sibling has reached a wait; its request is still served". Owner: guide.
- **M 11 (language.md:2058, :2110, why.md:9, faq.md:9)** `1` user — four sentences a reader could not parse: "a named package of its `package.conf`", "`Test.Case(Reported)`, which nothing writes", "its name with its module's a part of it", "which being the language buys". Fix: rewrite each plainly, same meaning. Owner: guide+guide-other.
- **N 4** `1` user — guide/language.md:2068: says a diagnostic, a trace and `ern doc` print a name whole (report §4.2), where report §4.2 has only a trace and a site so, and §11.4/§11.5 print a module's own names plain. Fix: restate as report §4.2 says, pointing to §11.4 and §11.5 for `ern doc` and a diagnostic. Owner: guide.
- **N 19, L 8** `1` user — guide/language.md:2478: "refuses §7.1's `build/` beneath it" reads as refusing a directory, and which directory to make is implicit. Fix: "and refuses to start where §7.1's `build/` lies beneath that root", and name the steps (a new directory, `square.ern` built there). Owner: guide.
- **U 6** `1` — guide/language.md:2861: a node's end "waits for nothing else", where §8.7 waits for each peer's answer and keeps connections through the flush; deployment.md:100 agrees with the report. Fix: say it waits for each peer's answer, a silent peer holding the end until lost. Owner: guide.
- **U 5, N 2, N Things that look kept (G:3537)** `1` user — guide/language.md:2885, :3175 use `Io.log` (E.1), never named; :3537 says "There is no `logger`" and names only `Io.printlnError`; :2712 writes a server's line with `printlnError`. Fix: say what `Io.log` is (the time first, a line to standard error) where a server first writes one (§8.8), use it at :2712, and name it at :3537. Owner: guide.
- **U 12** `1` — guide/language.md:2908 and tour/README.md:588: *primitive* glossed "a call the compiler reads by a rule of its own", narrower than the report's glossary (language.md:1606). Fix: use the glossary's sentence. Owner: guide+tour.
- **U 2** `1` user — guide/language.md:3163 and :1126: a write "waits only behind earlier writes", where E.18 has it wait on its own bytes too. Fix: both places say a write is answered once the far end has taken nearly all earlier bytes and its own (E.18). Owner: guide.
- **U 1** `1` user — guide/language.md:3258: "`Tcp.close` ... cuts nothing off" against E.18's reset and 5-second drop; a run lost 1.7 MB of 4 MB. Fix: state E.18's rule: a far end that may send reads to `Left(Closed)` before closing, and bytes untaken for 5 s are dropped. Owner: guide.
- **U 3** `1` user — guide/language.md:3298: `ern format` "only line breaks and spaces change", where §11.6 also writes a pun. Fix: add "and a field given its own name is written as a pun". Owner: guide.
- **U 15** `1` user — guide/language.md:3322: `C-c` "abandons the line", where §11.2 says the input, which may span lines. Fix: "abandons the input being typed". Owner: guide.
- **U 16** `1` user — guide/language.md:3479: "the program finds no `leaf`, which was uninstalled above" holds only for a reader who ran the uninstall step. Fix: name the step it depends on. Owner: guide.
- **U 7** `1` — guide/deployment.md:100–102: "a termination during that wait ends the node", and the flush placed after the peers are told; §8.7 has the flush first and a termination ending the flush leave the stop to follow. Fix: reorder, and say the node still tells its peers and a further termination ends it at once (§8.7). Owner: guide-other.
- **L 1, M 3 (deployment's text)** `1` — guide/deployment.md:311: `the peer b is unreachable` said only "where no connection opens"; the same line comes where b refuses the shell's key (known issue "A node that dials a peer"), and the tour's 607 says so. Fix: add "or where b does not list the shell's key: b's standard error then says `was refused: no peer has its key`". Owner: guide-other.
- **U 11** `1` — guide/deployment.md:413–418: "Each prints its key" omits the `created` line `ern config` writes, shown at deployment.md:27 and language.md:2485. Fix: "Each says `created` with its directory, and prints its key". Owner: guide-other.
- **M 9** `1` — guide/faq.md:13: gives `Con(..x, f = v)` as following Gleam, which writes `f: v`. Fix: "the `..` update". Owner: guide-other.
- **N 29 (F:17, F:23)** `1` — guide/faq.md:17, :23: "named in the acknowledgments" with no link, though `ACKNOWLEDGMENTS.md` exists. Fix: link it. Owner: guide-other.
- **L 10, M 11 (why.md:17)** `1` — guide/why.md:17: "`sys` is [*Where are ...*], and the release [...]" reads as "sys is a question". Fix: "for `sys` see [...], for releases see [...]". Owner: guide-other.
- **M 2** `1` — guide/why.md:139: says a Gleam parent can send to a bare spawn only after the child sends back a `Subject`; gleam_erlang's `Name` lets the parent `register` the pid and send through `named_subject` at once. Fix: add "unless the parent registers it under a `Name`". Owner: guide-other.
- **U 9, N 26, L 5, M 10, N Things that look kept (W:437), L Things kept (why.md:437), M Kept (why.md:437)** `1` — guide/why.md:437: `Http` "moved out after the launch"; it is out in this release, and no page defines the launch. Fix: "moved out in 0.13.0". Owner: guide-other.
- **L 11** `1` user — tour/README.md:124: "`a` listed with none" — none of what. Fix: "`a` listed with no address". Owner: tour.
- **L 12, M 14** `1` user — tour/README.md:545 and guide/why.md:34: a reader expects a prompt `let` of a constant to cross, by the constant rule; it answers `NotLoaded`. Fix: tour "a `let` typed at the prompt, even of a constant, binds a name of the session's node"; why.md adds "a `let` at the prompt is the session's node's alone". Owner: tour+guide-other.
- **N 7** `1` user — README.md:51: "no epmd" is jargon the guides call the port mapper (faq:107, guide:3553). Fix: "no port mapper". Owner: readme.
- **Z1** `1` — docs/reviews/release.md step 3, *The report*: "since the last release where a review read the report whole within it", read to the letter, gives the diff since v0.11.0; the log's *The Report's Readers Read the Diff* means what no review read, and the session gave v0.12.0's. Fix: "over the report's diff since the last release, whose review read the report whole or read its diff". Owner: docs.
- **C4b 10, E1 5** `1` — src/stdlib/fs.ern:231-234 and :268, the pages of `readAt` and `statOpen`: promise `Left(Closed)` on an ended file, leaving out what E.17 (library.md:688) states, "or restarted" and one given 0, which answers `Left(Timeout)`. Fix: both pages say what E.17 says. Owner: stdlib.
- **E1 7** `1` — src/stdlib/io.ern:48: `Closed` described as a connection's alone; an ended open file and an ended program answer it too. Fix: "`Closed`: the connection, open file or program has closed or ended." Owner: stdlib.
- **E1 6** `1` — src/stdlib/tcp.ern:449, the listenTls page: "which the host reads as the listener opens", stale against E.18's look every 2 minutes and read again. Fix: write E.18's three sentences on the page. Owner: stdlib.

### Bucket 1r

- **K 5** `1r` false — §2.1 second paragraph: "Outside a comment, a doc block and a literal" refuses `§` inside an interpolation, which §2.5 says is no literal; `ern` accepts it. Fix: "a literal and an interpolation", as §2.1's first paragraph writes. Owner: report.
- **K 10** `1r` — §5.10: "an `...` for each pattern written or for each element of the declared tuple" does not say which applies when. Fix: "for each pattern written where the field is a type variable, and for each element where it is a tuple", as `ern` does. Owner: report.
- **K 6** `1r` — §8.6: "a socket, a listener or a program that the entry process's death has ended answers `Left(Closed)` (E.18, E.23)" lacks the open file every other such list gained. Not run. Fix: add "an open file" and E.17. Owner: report.
- **K 11 (citation)** `1r` — §8.7: "ends the node at once (§11)"; §11 says a run ends once the runtime has stopped, not at once. Fix: cite §11.8 or §12.4. Owner: report.
- **K 12 (G.13)** `1r` — G.13: `Left(Error(message, at))` writes two positional arguments, which §3.5 and §5.10 now refuse. Fix: `Error(message = …, at = …)`. Owner: report.

### Bucket 2a

- **C1 8** `2a` — editors/emacs/ernest-mode.el:783-784: `(ernest--result-open)` computed twice, each a scan back. Fix: bind the result once. Owner: front.
- **C1 9** `2a` — ern_parser.erl:538-539: a comment's "so" does not follow. Fix: cite §4.7's "an `=` in an annotation outside a foreign declaration" instead. Owner: front.
- **C2 8** `2a` — ern_bound.erl:292-310 and ern_typecheck.erl:6113-6133: §5.2's "a result variable that stands nowhere else" is coded twice. Fix: one exported helper. Owner: checker.
- **C2 13** `2a` — ern_bound.erl `declared_running/5`: a five-line precondition where code_style.md asks one line; `member_of_type/2` computes `session_name(types, ...)` when `LocalTypes` already answers. Fix: one line; compute the name only when needed. Owner: checker.
- **C2 9** `2a` — ern_prelude.erl:608-635: the §9.6 table writes each type's name twice by hand (a clone of 173 tokens). Fix: rows of `{Type, Member, Text}`, the name built by `ern_canonical:member_qualified/2`. Owner: checker.
- **C2 6** `2a` — ern_typecheck.erl:498-510, `declared_key/3`: the new key draws no distinction the old `{MemberOf, Name}` did not; the `Env` argument is a leftover of `declaring`. Fix: key on `{Kind, Key}` again with `declared_twice/1`. Owner: checker.
- **C2 7** `2a` — ern_typecheck.erl:1346-1380 against 1145 ff.: the group graph is built twice, by the help and by the check, and nothing holds them to one answer. Fix: one helper returning the groups, used by both. Owner: checker.
- **C2 11** `2a` — ern_typecheck.erl:3962, `to_string/2`'s own-module clause: reached by no source and held by no test; in such a module `toString` would call itself. Fix: drop the clause, or hold it with a test. Owner: checker.
- **C2 10** `2a` — ern_typecheck.erl 4474, 5536, 5755, 5921, 7561, 8267: six sites restore `locals`, `generalized` and `local_fn_params` by hand. Fix: one `restore_scope(Outer, Inner)` helper. Owner: checker.
- **C2 5** `2a` — ern_typecheck.erl:6303-6327, `argument_text/1`: a second writer of help text beside `ern_ast:help_text/1`, a name code_style.md's glossary refuses. Fix: fold its clauses into `ern_ast:help_text/1` and call that, no help's text changing. Owner: checker.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Small Lines*): built otherwise than the line asks: the fold would change ten texts and write `--1`; one writer follows §11.5's "a literal", which `after 2.5` and `after "x"` did not.
- **C2 12** `2a` — `mismatch_help/4` (6965) and `mismatch_help/5` (9340) do two works under one name; the printing state is `Printing` in one and `TypeState` in `effect_help/3`. Fix: `effect_mismatch_help/4`, one name for the state. Owner: checker.
- **C1 5** `2a` — ern_docs.erl:123-127 and 141-145: `member_form/4` and `member_heading/3` hold the same `case` table. Fix: one `applied(Member, Texts)`. Owner: emitter.
- **C1 6** `2a` — ern_docs.erl 52-62, 98-102, 165-187: `Member` names both the pair from `doc_key` and the member's own name. Fix: call the pair `Declared` or `MemberOf`. Owner: emitter.
- **C1 7** `2a` — ern_docs.erl:152, `page_params/1`: named for one of four users; the shell calls it at ern_shell.erl:2260, 2726, 3063, 3109 and binds `Written`. Fix: rename it `written_params/1`. Owner: emitter+shell-erl.
- **C1 4** `2a` — ern_emitter.erl:2086-2095, `member_value/3`: `{named, ['Int', _]}` and `{named, [TypeName, _]}` match the module where the type is meant (a leftover of two-segment member names); no program reaches it today. Fix: `supply_form` passes `{TypeQualifiedName, Member}` from `member_of`; match `{['Int'], '+'}` and `{[TypeName], '<>'}`. Owner: emitter.
- **C4a 12** `2a` — ern_code.erl:1033-1036, `fresh_unit/1`: passes a test that never matches and a dummy accumulator to `beside/4`. Fix: `beside` takes `fun((module()) -> boolean())`; the memoized encoding stays inside `made_beside`. Owner: runtime.
- **C4b 6** `2a` — ern_fs.erl 194, 209, 250 and ern_rt.erl:3787: four jobs named "opened". Fix: rename `opened_answer/3` for its wait (`word_answered/3`) and `opened_regular/1` (`regular_opened/1`). Owner: runtime.
- **C4a 2** `2a` — ern_io.erl:93: the runtime's only `re:replace`, against code_style.md:63's "No regular expression answers a fixed question in the runtime". Fix: `binary:split` on `\n`, trim the white space at each join, drop empty middles, join with a space. Owner: runtime.
- **C4b 7** `2a` — ern_os.erl:669-677 against ern_tcp.erl:1491: `left_read` walks a gb_trees iterator in three clauses where ern_tcp does it in one. Fix: one comprehension over `gb_trees:to_list(Waiting)`. Owner: runtime.
- **C4b 8** `2a` — ern_os.erl:916-920: repeats `ern_io:helper_error/1`'s dispatch over a helper's reason. Fix: one ern_io function that takes the atom's mapper, called from both. Owner: runtime.
- **C4a 14** `2a` — ern_rt.erl:943, `call_timed/3`: its `'None'` also takes a callee's `restarted`, which an open file never sends. Fix: a comment, or `call_timed`'s own wait without that clause. Owner: runtime.
- **C4a 4** `2a` — ern_rt.erl 965, 1464 return `'$ern_restart'` where 1167, 1200, 1227 return `restart` for the same restart asked. Fix: return `restart` from every wait. Owner: runtime.
- **C4a 5** `2a` — ern_rt.erl:1061, 1070-1071, `until_answered/4`: a guarded catch and two clauses do one thing. Fix: catch unguarded; one clause `restart -> left(Callee, Reply, Taking andalso is_opened(Callee))`. Owner: runtime.
- **C4a 10** `2a` — ern_rt.erl:1197, `finisher_ended/1`: returns the host's `{ended, normal}` under a tag that elsewhere holds a §9.3 Reason. Fix: return `{ended, 'Returned'}`. Owner: runtime.
- **C4a 11** `2a` — ern_rt.erl:1754, `killing/2`: picks an open file by its row's displayed site text `<<"Fs.open">>`. Fix: mark open files in `?HELD` with a kind and test the mark. Owner: runtime.
- **C4a 9** `2a` — ern_rt.erl 4797, 4808: `watched_input/2` and `input_watched/3` cannot be told apart by name. Fix: rename `input_watched/3` to `first_arrival/3`. Owner: runtime.
- **C4a 8** `2a` — ern_rt.erl 6490, 6499, 6669: `restart_now/0` and `restart_asked/0` do not say how they differ; `restart_taken/1` means another thing. Fix: `restart_counted/0`, `restart_by_reference/0`, `new_run_told/1`. Owner: runtime.
- **C4a 6** `2a` — ern_rt.erl: new `taken/0` and `unasked/0` share names with `taken/1`, `taken/2` and `unasked/2`, which do other work. Fix: names that say the work, `ask_taken/0`, `asks_dropped/0`. Owner: runtime.
- **C4a 7** `2a` — docs/code_style.md:160 and ern_rt.erl: "Asked" names §8.7's frames and E.22's local ask; `#restartable{asks, taken}`, the priority message and the ask's number have no glossary entry. Fix: a glossary entry **Ask**, and the functions renamed to it (`ask_before/0`, `is_ask_current/2`). Owner: runtime+docs.
- **C4a 13** `2a` — ern_rt_tests.erl 4824, 4950, 5074: tests match `#restartable{}`'s tuple layout by hand. Fix: the record in a header, or a test accessor. Owner: runtime.
- **C4a 1** `2a` — src/runtime/test/ern_peer_tests.erl:322-338, `program_lives_in_each_run_test`: a regression test that cannot fail; the `{program_ended}` window it was written for is held by no test. Fix: test inside the end's window from a `flush` option, as `faulted_at_the_end/1` does. Owner: runtime.
- **C4b 9** `2a` — ern_tcp.erl:276, `listen/6`: the tuple reads both PEM files, signs and resolves the host before answering a port out of range `Invalid`; the answers stay as they are. Fix: check port and host first, then call `listening/1`. Owner: runtime.
- **C4b 5** `2a` — ern_tcp.erl:1279-1281: a plain TCP close calls `ern_tls_transport:emptied/1`. Fix: move `emptied/1` to ern_tcp; ern_tls_transport calls it there. Owner: runtime.
- **C5 12** `2a` — ern_installation.erl:78-91 `installed/0` is install.ern:693's `readManifest`; its spec says `[term()]` where `manifest_written/1` spells the entry. Fix: one name for both, and a `-type entry()` both specs use. Owner: shell-erl+shell-ern.
- **C5 13** `2a` — ern_installation.erl:111-117, `top_namespace/1`: a fold that `lists:uniq` does. Fix: `lists:uniq([Top || {top, Top} <- Placed])`. Owner: shell-erl.
- **C5 14** `2a` — ern_installation.erl:168-180, `archive_named/1`: one suffix stated as a bare 7 and as a computed size. Fix: `Size = byte_size(Name) - 7` and a binary match on `<<Stem:Size/binary, ".tar.gz">>`. Owner: shell-erl. (E2 15 would move this work to Ernest.)
- **C5 11** `2a` — ern_installation.erl:220-250, `built/1`: `Given` is the error device, `Silent` beside `IsVerbose`, `/dev/null` opened every run, `not Silent` redundant. Fix: `JobDevice`, `IsSilent`, open `/dev/null` only for a silent build, `[verbose || IsVerbose]`. Owner: shell-erl.
- **C5 15** `2a` — ern_installation.erl:261, `opened/1`: a comprehension used for its effect. Fix: `lists:foreach`. Owner: shell-erl.
- **C5 6** `2a` — ern_shell.erl 673, 820, `needs_more`: three parses without `no_new_names` make atoms; `quit_word`'s option and comment save none. Fix: `[no_new_names]` on `needs_more`'s three parses; drop the option and sentence from `quit_word`. Owner: shell-erl.
- **C5 5** `2a` — ern_shell.erl:1062-1064: the `quit_hinted` wrap on the `refused` branch never adds a help. Fix: drop the wrap. Owner: shell-erl.
- **C5 16** `2a` — ern_shell.erl:2356-2366, `browse/3`: each entry looked up twice. Fix: `value_lines` takes one fun answering `{Params, Position}`. Owner: shell-erl.
- **C5 17** `2a` — ern_shell.erl:3136 against 2331, 2343: `member_scheme/2` and `browse/3` join session and library interfaces in opposite orders; not shown to meet, since hiding a library is refused. Fix: one order in one helper. Owner: shell-erl.
- **C5 10** `2a` — ern_shell.erl:3201-3226, `load_hinted/2`: named for one of its five helps; the header covers its first clause only. Fix: rename it (`session_hinted/2`) and give the second clause its sentence. Owner: shell-erl.
- **C5 9** `2a` — ern_shell.erl:4023: `IsKept` now asks only whether a unit is uninitialized. Fix: name it `IsUninitialized`. Owner: shell-erl.
- **C5 7** `2a` — ern_shell.erl:6009-6013, `value_key/2`: `lists:last(lists:nthtail(length(Namespace), QualifiedName))` is `lists:last(QualifiedName)`, a leftover of two-segment members. Fix: that, and drop `Namespace` at both callers (5673, 5953). Owner: shell-erl.
- **C5 8** `2a` — ern_shell.erl:6107-6132: `declared_name/1` still answers `{[MemberOf], Name}`, undone by a local `member_of/1` that shares its name with `ern_canonical:member_of/1`. Fix: answer `{undefined | MemberOf, Name}` and drop the local `member_of/1`. Owner: shell-erl.
- **C5 18** `2a` — ern_unpack.erl:5-7: a short line left by a reflow. Fix: refill the paragraph. Owner: shell-erl.
- **E2 9** `2a` — shell.ern:2250-2253: an `other` clause for an error E.27's spawn cannot answer. Fix: `| _ -> fault("a spawn answers no other error")`. Owner: shell-ern.
- **E2 10** `2a` — install.ern:162 `one`, :56/:481 `old`, :303 `held`; shell.ern:518, :370, :1615, :1297: private names that shadow or misname their value. Fix: rename each, e.g. `one` to `asList`, `old` to `stood`. Owner: shell-ern.
- **E2 14** `2a` — install.ern:189, :204, :390, :631: `Optional.withDefault(place.entries, [])` four times. Fix: `entries : List(Entry)` and a `manifestStood : Bool`. Owner: shell-ern.
- **E2 8 part 1** `2a` — install.ern:596 `removedAt` repeats `rules.ern:260 removed`'s directory case. Fix: `removedAt` probes, then calls `Rules.removed`. Owner: shell-ern.
- **E2 7** `2a` — install.ern:661 against unpack.ern:281-286: `say` verbose in one, always printing in the other. Fix: rename install's to `sayVerbose`. Owner: shell-ern.
- **E2 11** `2a` — rules.ern:53-58, :171, :216, :244, :272, install.ern:49, :450, :529: doc comments name parameters capitalized and write `putBack/1`. Fix: code-spanned lowercase names, no arity. Owner: shell-ern.
- **E2 5** `2a` — src/shell/ernest/unpack/rules.ern:15-45: exported types and `fileMs` carry `//`, so their page is bare; `Kind` and `Member` exported for no user. Fix: `///` on each, unexport `Kind` and `Member`. Owner: shell-ern.
- **E2 13** `2a` — shell/refusal.ern:2 omits `ern install`; ern_unpack.erl:122 names `Ernest.Unpack.Held`: stale comments. Fix: update both. Owner: shell-ern+shell-erl.
- **E2 15** `2a` — ern_installation.erl:168 `archiveNamed`, and `isInstallation`/`package`: String work done by foreign fns, two calls for one fact. Fix: the split in Ernest over foreign `isName`/`isVersion`; one `Optional(Path)`. Owner: shell-ern+shell-erl.
- **E2 6** `2a` — unpack.ern:93, :98, :194, install.ern:294, :308, rules.ern:353: "a path and its error" written six times beside `refusedAt`. Fix: one `Rules.refusal(path, error)` used by all. Owner: shell-ern.
- **E2 12** `2a` — unpack.ern:261-264, :291, :49, shell.ern:1131, :520-525: `<>` chains where install interpolates. Fix: bind first and interpolate. Owner: shell-ern.
- **C6 8** `2a` — ern_cli.erl:2135-2136: comment says "and a path", which `unit_refused/1` does not test. Fix: drop "and a path". Owner: cli.
- **C6 3, C6 Kept** `2a` — ern_build.erl:1023, ern_conf.erl:84, ern_node.erl:781: §2.1's refused set spelled three times; `ern_build:is_control/1` a wrapper of `ern_char:is_control/1` that new code bypasses. Fix: one `ern_char:is_refused/1`, drop the wrapper. Owner: cli+nodes.
- **C6 6** `2a` — ern_build.erl:1469-1485, `declared_members/2`: a boolean flag choosing two sets; `exported_type/1` serves unexported types. Fix: `exported_members/1` and `members/1`, rename to `type_declared/1`. Owner: cli.
- **C6 5** `2a` — ern_build.erl:1957-1965, `lowercase_hinted/4`: recomputes `beginnings/3` and `module_taken/3` its caller holds; its comment names a `Beginnings` not in scope. Fix: pass `Took` and `Beginnings`. Owner: cli.
- **C6 4** `2a` — ern_build.erl:1983-2005, `is_exported_value/3`: repeats `exported_names/1` and `interface_names/3`. Fix: `exports(...)` then `lists:member`. Owner: cli.
- **C6 7** `2a` — ern_page.erl:17, 250-255 against `ern_build:shown/1`: `shown` names a signature and a path. Fix: type `signature()`, function `with_signature/3`. Owner: cli.
- **E1 8** `2a` — ern_rt.erl:1010, a stdin-only case in `call_forever`, where Os and Tcp drop a restarted caller's read through private `takeLimited`/`takeUnlimited`. Fix: give Io a private `takeUnlimited`, drop the stdin case. Owner: stdlib+runtime.
- **E1 9** `2a` — src/stdlib/fs.ern:627-631, the comment on `asked`: says the file system's process can hold no time, which `open` contradicts. Fix: "for a request whose host operation it makes itself, which cannot be stopped". Owner: stdlib.
- **E1 10** `2a` — fs.ern:638 against os.ern:214, tcp.ern:222: private `timed` names two helpers of different shapes. Fix: rename the Os/Tcp one, e.g. `closedOrTimedOut`. Owner: stdlib.
- **E1 12** `2a` — os.ern:171, :830: `KeeperMsg`'s `Watching` is a question named as a state; `keep` says nothing. Fix: `AskWatching` and `watchCaller`. Owner: stdlib.
- **E3 11** `2a` — regex.ern:359, test/ern_regex_tests.erl:7: "written before" is history, not a reason. Fix: drop the clause. Owner: libs+tests.
- **E3 10** `2a` — examples/wc.ern:14 against :89: header says `measured` counts bytes, it counts over code points. Fix: reword the header. Owner: examples.
- **K 13** `2a` — the lexical block at report/language.md:150, which gained `interpolation` and `hole`, is checked by no test (`listings/unchecked.txt`); the reader found it agrees with `ern` by hand. Fix: a test that checks the block, its comment citing §2.5. Owner: tests.
- **C7 11** `2a` — Makefile, the comment above `shell:`: a line broken early. Fix: reflow. Owner: tests.
- **C7 12** `2a` — test/bench/ern_call_costs.erl:365: `get('$ern_start')` copies ern_rt's private `?START`. Fix: call `ern_rt:asked_before()`, or say the copy. Owner: tests.
- **C7 Leftovers** `2a` — test/bench/ern_code_costs.erl:116, 119, 178 ("MVP 3.2's costs"), ern_measure.erl:1683, the load fixtures' line 2 ("plan, MVP 2.7"), fixtures/bench/bench.ern:70: stale milestone names. Fix: drop them. Owner: tests.
- **C7 10** `2a` — test/fixtures/load/sockets.ern:31-42: any `Left` but `Closed` retries at once, a busy loop. Fix: end on any `Left`. Owner: tests.
- **C7 5** `2a` — test/ern_nodes_tests.erl:1397-1439, 1449-1491: a copied program and run loop. Fix: one helper taking the last `match` and the Free values. Owner: tests.
- **C7 4** `2a` — test/ern_nodes_tests.erl:10538-10556, 10596-10613: a copied window setup. Fix: one helper. Owner: tests.
- **C5 19, C7 9** `2a` — test/ern_shell_tests.erl: `?assertMatch({_, _}, binary:match(...))` at 352 or 477 sites (the two readers' counts) and `?assertEqual(nomatch, ...)` 121 times; clones.txt's three shell-test pairs are runs of it. Fix: helpers `has(Output, Text)` and `lacks(Output, Text)`. Owner: tests.
- **C7 7** `2a` — test/ern_style_tests.erl:806, 835: one expression in `written_texts/0` and `document_texts/0`. Fix: a `document_fences/0`. Owner: tests.
- **C7 6** `2a` — test/ern_style_tests.erl:1234-1263: `joined/chains/chain` repeat `string_chains` and its walkers. Fix: `joined/1` over `string_chains/1`, delete the copy. Owner: tests.
- **E3 9** `2a` — tools/documents.ern:123: comment overstates what `headingOf` writes. Fix: "the heading written with `#` marks for its level, then its title". Owner: tests.
- **C6 New tests, C7 Changed behaviors no test holds** `2a` — behaviors no test holds: `ern_exchange:grouped/5`'s `Gathered` dedupe, `make_private_dir/1`'s `{ok, {error, _}}` branch, install.sh:155-157's unwritable package refusal, the `kept:` form with no VERSION. Fix: a test for each, if wanted. Owner: tests.

### Bucket 2b

- **C1 1** `2b` — ern_parser.erl:2240-2251, `named_help/2`: `1 + import List` and `g(1) + open List` get the call help, where §11.5's row "the name `import` or `open` ... before a type name" says there is no `import`. Fix: `token_help(last_operand(Expr), Token, Rest)` in both branches; a test. Owner: front.
- **C2 1** `2b` — ern_typecheck.erl:8500-8510, `is_member_name/3`: `IsValue` counts only exported values, so a private `compare` of `main/stack.ern` beside `export fn Stack.compare` is refused as a member, against §4.2 (language.md:455, "whether or not `Stack` has the member"). Fix: count the module's private values, giving §11.5's "is a function Main.Stack keeps private"; a test. Owner: checker. (The same sentence as P 3 in `3`.)
  - Decided with the user on 2026-12-05 (the log's *The Review's Family of a Type Beside Its Module*): a line of the known issues, no build; the stated fix may not see the private value where the member stands.
- **C2 2** `2b` — `never_returns/4` and `placed/3`: `0 |> tick |> Some` says "so Some is never called", where §5.7 makes it `Some(tick(0))` and toolchain.md:611 says "so Some is never made" for a constructor's argument. Fix: a constructor at a pipe's head takes the constructor's place; a test. Owner: checker.
- **E1 3** `2b` — src/stdlib/test.ern:142, its Int hole: `ern doc src/stdlib/test.ern` ends `ern: internal error`, status 70, `emitter_defect`, where §11.4 writes the page. Fix: the emitter places `Int.toString` for a hole in a library module compiled alone; a test. Owner: emitter.
- **C5 1** `2b` user — ern_shell.erl:3269-3274, `beginnings/1`: the nearest-name help offers `$Input1_1` and `$Bindings1_1`, which no name can begin with, against §11.5 (toolchain.md:580, "the namespaces a qualified name may begin with there"). Fix: `not is_session_segment(First)` in the comprehension; a test typing `Input.x` after an input. Owner: shell-erl.
- **E2 1 part 1** `2b` user — install.ern:200-203, `fromArchive`: a bad `package.conf` in an archive is refused naming the removed copy under `lib`, against §11.9 (toolchain.md:902) "each refusal naming the archive given". Fix: check the manifest in `fromArchive`, naming the archive given; a test. Owner: shell-ern.
- **E1 1** `2b` false — os.ern:805: `Os.run`'s keeper spawned in the caller faults it at a full table, against §12.5 (toolchain.md:1052) "answers `Left(Other("error:system_limit"))` ... the process that made it lives on". Fix: Os's process makes the keeper, answering `Left` at a full table; a test. Owner: stdlib.

### Bucket 3

#### The sentences

- **P 9** `3` — §0 principle 2: its list "may enter only in the three cases below" names no case for the raw string (§2.5); `derives compare` fits only the third, unnamed. Fix: name the raw string under a case, or give it a sixth thing. Owner: report. Decide: the sentence for §0.
  - Decided with the user on 2026-12-05, and made (the log's *The Review's Sentences Family*): the second case names the raw string, and the third an order that follows its type's declaration.
- **P 10** `3` — E.0 rule 3 and E.1: a third by-name exception, E.1's words for an error, added in the sentence that states the rule; `Io.log` and `Io.printlnError` write the same bytes at a terminal, a pair E.0 does not name. Fix: E.0 names the pair with its reason, the runtime's stamp. Owner: report. Decide: name the pair in E.0 (see U 5, N 2 in `1`, S 5 below).
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Sentences Family*): the exception by name is *An Error in Words*'s, and `Io.log` is no pair with `Io.printlnError`, since it adds the time and rule 3 names its door.
- **P 11** `3` — E.0 rule 2 (library.md:170): `toString` of a number or a `Bool` beside `Io.show` kept "(E.1)", a reason E.1 does not give. Fix: cite §2.5's hole, or drop the clause. Owner: report. Decide: cite the hole or drop?
  - Decided with the user on 2026-12-05, and made (the log's *The Review's Sentences Family*): the clause cites §2.5.
- **K 12 (E.0 rule 11), K Kept "E.0 shape rule 11", E3 3** `3` — E.0 shape rule 11 (library.md:235) names `Http.writeResponse` beside `Http.readRequest`; `Http` has left the toolchain and the report, its one instance `libs/http`. Fix: "a library that speaks HTTP over `Tcp` would put `writeResponse` beside `readRequest`", a library the report lists, or drop the rule. Owner: report. Decide: does rule 11 stay, with which example?
  - Decided with the user on 2026-12-05, and made (the log's *The Review's Sentences Family*): the rule and the example stay, the example naming no module.

#### `ern install` and the installation: which of these does the release mend, and what does §11.9 say of each?

Beside it: E2 1 part 1 in `2b`; C5 11 to C5 15 and E2 5 to E2 15 in `2a`; U 16 in `1`.

- **C7 2** `3` false — report/toolchain.md:819 (§11.9) against tools/install.sh:23-30, 143-191: "`ern install` and `ern uninstall` alone write it", yet `make install` removes the packages' builds and prints `kept: ...`; ern_install_tests `kept/1` cites §11.9 for it. Fix: a sentence in §11.9, amend "alone write it". Owner: report+tests. Decide: the sentence for `make install` over an installation.
  - Decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): §11.9 says that an Ernest installed over the installation removes each package's `build`.
- **E2 3** `3` false — install.ern:543, `finished`'s `Passed` branch: a failed removal of the kept-aside copy refuses with status 1 while the new package stands, against toolchain.md:914; contrived (`chmod 555` in the installed package). Fix: remove the kept copy before the build can pass, or a warning with status 0 and a sentence. Owner: shell-ern+report. Decide: which, or a known issue.
  - Decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): a line of the known issues; it takes a mode changed by hand inside the installation's package.
- **S 1, S 10** `3` false — install.ern:284-315, `copied`: an entry swapped for a link between `Fs.list` and `Fs.read`/`Fs.list` is followed, its target copied 0644, against §11.9 (toolchain.md:900) "The copy follows no link"; §11 (toolchain.md:80) trusts a writer of the input, so whom the rule protects is unsaid. Fix: the copy in the host half (lstat, `O_NOFOLLOW`, fstat), and a sentence in §11.9. Owner: shell-ern+shell-erl+report. Decide: mend the race, or narrow §11.9.
  - Decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): the narrower promise. §11.9 has a link refused as the job lists it, where it said the copy follows no link, and the race is a line of the known issues; §11 trusts a writer of the directory given, and a copy that follows no link needs the runtime's helper.
- **E2 1 part 2** `3` user — install.ern:200-203, `fromDirectory` and a failed build: a bad `package.conf` in a directory, and a compile error, name the copy under `lib` that the put-back removed; the report is silent on which path they name. Fix: check the manifest in `fromDirectory`; a sentence in §11.9. Owner: shell-ern+report. Decide: the path a failed install's diagnostics name.
  - Decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): §11.9 says that a fault of the package's manifest and an error of its source name the file in the installation's package, which the job removes where it fails. No check before the copy is built, here or for *E2 1 part 1*: it would cover the manifest and not a compile error.
- **U 17** `3` user — §11.2, §11.5: `ern build`'s refusal ends "leaf 1.2.0 is installed and not built; ern install builds it", `ern run`'s and a node's say only "no module Leaf, which Words uses, on the load path". Fix: give §11.2's refusal the same ending, or say why it has none. Owner: report+cli. Decide: the run's text.
  - Decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): built, the run's refusal gains the ending; the log of 2026-12-02 had the run never meet it, and it does after `make install` of the same build.
- **S 4** `3` — ern_unpack.erl:56, :74: `ern unpack` and `ern install` inflate a whole archive in memory, unbounded, about 5.5x its inflated size (300 MB of zeros from 291 KB peaked at 1.6 GB). Fix: extract member by member under a bound checked against `table`'s sizes. Owner: shell-erl. Decide: whether to bound, and the bound.
  - Decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): a line of the known issues.
- **S 7** `3` — rules.ern:280, :314, :322, :343, install.ern:158-159: staging directories made under the host's mask, opened only when whole, so a group-writable window lets a group member plant a link a later write follows. Fix: 0o700 after each `makeDir`, 0o755 once whole. Owner: shell-ern. Decide: whether the hardening goes in now.
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): *The Trust Said Once* of 2026-11-14 took the same hardening out for the same window.
- **S 8** `3` — rules.ern:260-270, `removed`: an entry listed as `Directory` and then swapped for a link is listed through the link and its contents removed; only a writer §11 trusts can. Fix: remove in the host half by lstat and compare, or skip on a fresh `Link`. Owner: shell-ern+shell-erl. Decide: whether, and where.
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): the walk runs under its lock in a directory §11 trusts (*An Archive Read by the Host*, *Fs.removeAll Removed*).
- **P 6** `3` — §11.9 **The namespaces**: an installed package takes its namespace from every program on the machine built outside a package, an input no command line shows; §4.2 has a program's module hide a toolchain library. Not shown. Fix: a program's module hides an installed package's; the refusal stays for one a manifest names. Owner: report+cli. Decide: hide, or refuse as now?
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): decided twice on 2026-12-02 with this cost named (*A Package's Namespace Is the Package's, Installed Too*); shown, and the refusal's advice clears it.
- **P 7** `3` — §11.9: `ern install` with no argument rebuilds the installation's packages and, holding none, does nothing and says nothing, status 0. Not shown. Fix: it says what it did, `nothing is installed` or a line per package. Owner: report+cli. Decide: what it says.
  - Decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): built, `ern install` with no argument and no package installed says `ern install: no package is installed; ern install dir installs one`, status 0.
- **U 18** `3` — §11.9 (the reader writes §9.6) and the guide's §9.6: a checkout's `ern install` is refused, unsaid, while README says the checkout's `bin/ern` runs in place. Fix: a sentence in the report and the guide. Owner: report+guide. Decide: does the report state it?
  - Decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): the report holds the refusal already, and the guide's §9.6 gains its sentence.
- **C5 2** `3` — ern_installation.erl:223-235: `ern install` writes `removed .../old.erc` without `--verbose`, where §11.9 says it says nothing but refusals and the build's errors, and §11.1 has the build say each removed `.erc` with the flag or without. Fix: §11.9 gains "and each stale `.erc` the build removed" (recommended), or the sweep goes through `Say`. Owner: report+shell-erl. Decide: which sentence moves, §11.9's or the code?
  - Decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): §11.9's sentence moves: each job says each stale `.erc` the build removed, as §11.1 has.
- **C5 3** `3` — §11.9's "The copy follows no link": `ern install dir` refuses an Emacs lock link `.#name.ern` that `ern build` passes over, §11.1's walk skipping dot names. Fix: the copy passes over dot names, or a known issue line. Owner: report+shell-erl. Decide: does the install's copy pass over dot names as §11.1's walk does?
  - Decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): built, the copy passes over a name that begins with a dot, as §11.9 has every job that walks a directory do; a dot file of `priv` is then not installed from a directory.
- **C5 4** `3` — ern_installation.erl:65-76, `may_write/1`: its comment promises the host's reason, but `access` carries none, so a read-only file system is told "permission denied; run ern install as a user who may write there"; not shown. Fix: the comment says "permission denied", or probe with a real write and give its error. Owner: shell-erl. Decide: mend the comment, or give the host's reason by a real write?
  - Decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): the two comments say `permission denied`, and the read-only mount is a line of the known issues.
- **C6 1** `3` — ern_build.erl:2308-2317, `dependency_interface/6`: a stale `.erc` at a later-named package's namespace is refused ahead of the package's build, and renaming as told never clears it; the code follows §11.9's and §11.1's letter. Fix: pass over a `.erc` whose source is gone first, or say it is stale. Owner: cli+report. Decide: which of the two, with its sentence in §11.9.
  - Decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): built, a build passes over a stale `.erc` at a named package's namespace, which its cleanup removes; the run refuses it still.
- **C7 8** `3` — tools/install.sh:189: `kept: leaf 1.0.0; ern install builds them` for one package, beside §11.9:823's "builds it". Fix: "it" for one package, with `kept/1`'s assertion. Owner: tests. Decide: whether the text changes.
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): the plural is as decided on 2026-12-02 (*The Packages Kept by a New Installation, Built*).
- **E2 2** `3` — src/shell/ernest/shell/refusal.ern:36-37: `Timeout` and `Invalid` have the shell's own words, `ern install` saying "the path is not one the host can take" where `ern run` says "file name too long", against §11 (toolchain.md:68) "refused with the host's reason". Fix: drop both cases to `Io.errorText`. Owner: shell-ern. Decide: drop to `Io.errorText` or give the host's reason.
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): decided on 2026-11-21 (*The Shell Says a Refusal in the Jobs' Words*); `Io.errorText` gives `invalid argument`, no nearer the host's reason.
- **E2 8 part 2** `3` — rules.ern:333, :342, install.ern:154 and ern_installation.erl:256: "every user may read" walked three times; the Erlang walk ignores every `change_mode` error while the Ernest walks refuse. Fix: one owner, or the Erlang walk says its failures. Owner: shell-ern+shell-erl. Decide: which walk owns the rule and what a failure does.
  - Decided with the user on 2026-12-05 (the log's *The Review's Installation Family*): a line of the known issues.

#### The help a slip gets: which slips get one, and in which words?

Beside it: C1 1 in `2b`.

- **M 1** `3` user — the compiler's help for a `match` whose clauses lack `|` (Gleam's form): `the type name None cannot follow an expression`, help about calls and `;`; with literal patterns no help at all; the prompt the same. Fix: inside a `match` or `receive`, the help says "a `match`'s clauses are separated by `|`". Owner: front. Decide: the help's text.
  - Decided with the user on 2026-12-05 (the log's *The Review's Helps Family*): built, a token that can begin a pattern, the first of a later line after a clause's body, has the help of a `;` there.
- **M 4, M 8** `3` — Gleam habits with no help: `fn() { ... }` and `export fn main() {` (`expected = instead of {`), `"inc " <> rest` as a pattern, `p.0`, `let assert`. Fix: a help line each, "a function's body follows `=`: `fn() = ...`" and the like. Owner: front. Decide: which slips get a help, and its words.
  - Decided with the user on 2026-12-05 (the log's *The Review's Helps Family*): built, a `<>` after a pattern names `String.stripPrefix` and `String.stripSuffix`, and `p.0` is refused at the integer with the help of a tuple's pattern. Dropped: `fn() {`, whose message names `=`, and `let assert`, which Ernest writes as no one thing and which hangs on another language's word.
- **C1 2** `3` — ern_parser.erl:1481-1487, 1538-1541: a `:` after a named field's value or a base, `P(x = y : Int)`, `P(..p : 1)`, gets "a field takes its value with `=`"; the pattern side gives none; §11.5's row names "a constructor's argument that is a name". Fix: a place of their own taking no field help, or the row widened. Owner: front+report. Decide: is a named field's value or a base a "constructor's argument" for that row?
  - Decided with the user on 2026-12-05 (the log's *The Review's Helps Family*): built, a `:` after a named field's value or an update's base has no help, and §11.5's row says a positional argument.
- **L Strays from the page (Partly or not)** `3` — helps that miss: `Counter.inc(5)` names `:browse Counter`, not `Inc`; `if` without `else` waits for a line first; `ern config --peer foo` says "not an option" with no hint of `--peer-dir`; `send(far, ...)` after `let far = Peer.spawn(...)` names no `<-` or `match`. Fix: a help naming the fix at each. Owner: front+checker+cli. Decide: which get a help, and its words.
  - Decided with the user on 2026-12-05 (the log's *The Review's Helps Family*): built, a constructor written in lowercase is named, `the constructor is Counter.Inc`, and a value still in its `Either` or its `Optional` is told where it is, with `match` and `<-`. Dropped: an `if` without `else` at the prompt, unfinished by §11.2's rule, and `ern config --peer`, whose refusal names `--help`.
- **M 5** `3` — `List.sort([3, 1, 2], Int.compare)` gets `List.sort takes 1 argument, not 2`, with no word of `List.sortBy` or the type's `compare`. Fix: help "List.sort orders by the type's own compare; another order is List.sortBy with a key". Owner: checker. Decide: the help's text.
  - Decided with the user on 2026-12-05 (the log's *The Review's Helps Family*): built, `List.sort` given two arguments names its order and `List.sortBy`.
- **M 6** `3` — the help for a wait in a function that is not `main` says `give squares its mailbox type, receiving Done`, then at `main` the same, pushing a private type up; it never names `Process.run`, which §4.5 prescribes. Fix: add "or run the wait in a process of its own, `Process.run`". Owner: checker. Decide: the help's text.
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Helps Family*): decided on 2026-11-29 (*The Process.run Help Stands at a Top-Level Let*): in a body the help can build a deadlock.
- **M 7** `3` — a callback annotated without `receiving e`: the message is clear, no help line. Fix: help "write `receiving e` in the parameter's function type". Owner: checker. Decide: the help's text.
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Helps Family*): the message and its label say it, and a help would be wrong for `adapted`'s function: two meanings, so none (*A `monitor` in an Adapted Address's Function*, 2026-11-19).
- **N Every 6** `3` — `List.forEach needs a mailbox, and decide receives nothing` names `List.forEach` where the lambda's `monitorRestarts` is the cause. Fix: name the call in the lambda that receives. Owner: checker. Decide: whether the error names the inner cause.
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Helps Family*): the help names the fix, and the label of the inner cause is the mismatch's alone, as 2026-11-19 narrowed it.
- **C2 4** `3` — `reply_lacking/6` against toolchain.md:619: for a request whose only field is its `Reply`, `Address.call(a, Get(), 100)` gets "write `fn(reply) = Get(reply)`", where guide/style.md:72 passes `Get` bare, which checks. Fix: §11.5 and the code write ``write `Get` `` there. Owner: report+checker. Decide: does §11.5's help write the bare constructor when the `Reply` is its only field?
  - Decided with the user on 2026-12-05 (the log's *The Review's Helps Family*): built, the help writes the constructor alone, `Get`, as the style guide passes it.

#### A name or a function of the library: does it change, go or come?

- **N Names I could not have predicted (prelude rows)** `3` — names a newcomer could not predict: `answer`, `adapted`, `restarting`, `fault`, `Either`/`Left`/`Right`, `Down`/`Returned`, `demonitor`, `Process.run`, `Process.live`, `Address.call`/`callForever` (qualified where `send` is bare). Fix: none proposed; the expected words are in the table. Owner: report+stdlib. Decide: whether any name changes.
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Names Family*): no name changes. `answer`, `adapted`, `restarting`, `Either`, `Down`, `Process.run` and `Address.call` as *The Round's Library Names Family* of 2026-12-04 left them; `fault` §7's word, `demonitor` Erlang's, `Process.all` shape rule 2's predicate, `Finished` `Os.Finished`.
- **N Names I could not have predicted (library rows)** `3` — `Io.errorText`, `Io.printlnError`, `Io.debug`, `Io.log` (nothing says it adds the time), `Map.update`, `Clock.alarm`, `Tcp.give`, `Supervisor.group`/`child`, `Test.faults`/`until`, `Code.running`. Fix: none proposed; the expected words are in the table. Owner: report+stdlib. Decide: whether any name changes.
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Names Family*): no name changes. `Map.update`, `Supervisor.group` and `child`, `Test.faults` and `until` as 2026-12-04 left them; `Io.errorText`, `Io.log`, `Clock.alarm`, `Tcp.give` and `Io.printlnError` by their entries; for `Io.debug`, `Io.errorText` and `Code.running` the reader's languages agree on no word.
- **P Kept "Tcp.acceptForever"** `3` — §7.4, E.18, E.23: `acceptForever`, `Tcp.readForever`, `Os.readForever` are now the timed functions without `Left(Timeout)`, and §7.4 has no upper bound on a duration. Fix: none proposed; the reader asks what keeps them. Owner: report+stdlib. Decide: do the three stay beside their twins (item 202)?
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Names Family*): the three stay, by *Seven Entries of the Feedback* of 2026-11-17, a program having no number to choose; a time has no upper bound, and `Tcp.accept(listener, 10^100)` is taken.
- **P Buys "Char.isAsciiLetter"** `3` — E.6: `isAsciiLetter` is two comparisons, a rule that buys little, and E.6 gives it no reason as it gives `isAsciiDigit` one. Fix: give its reason, or drop it. Owner: report+stdlib. Decide: reason or drop?
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Names Family*): it stays, by *The Round's Library Functions Family* of 2026-12-03, and E.6 gives no rationale.
- **N Names (Wanted and absent), N Every 5** `3` — `Optional.orElse` is absent, and `unknown name Optional.orElse` offers nothing. Fix: the function, or a help naming `Optional`'s functions. Owner: stdlib+checker. Decide: whether `Optional` gains `orElse`, and whether an unknown qualified name gets a help.
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Names Family*): `Optional.orElse` stays out, a composition, as on 2026-10-01 and 2026-11-14, and the unknown name's help stays as *The Unknown Name's Refusal, Whole* left it.
- **E3 5, E3 15** `3` — G.13, `Match(text, groups)`: no position, no text between matches, no group by name; tools/citations.ern:60-64 matches twice and leans on no empty match. Fix: export `every`'s pieces as `Regex.pieces`, or give `Match` an index. Owner: libs+report. Decide: whether `Regex` gains positions or pieces.
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Names Family*): decided on 2026-12-03, feedback 351, until a program asks. The comment of `tools/citations.ern` cites the sentence G.13 has.
- **E3 6** `3` — markdown.ern:1915, `Markdown.text` (item 215): beside the constructor `Text` and the field `text` that mean other things, against shape rule 10; the pun `Link(=text, ...)` had to go at four sites. Fix: `plainText`. Owner: libs. Decide: rename item 215's `text`.
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Names Family*): `text` stays, by *The Inlines' Text, and No `flatten`* of 2026-12-04.
- **E3 7** `3` — markdown.ern:262, `Markdown.located` (item 175): answers leaf blocks' first lines, while the glossary's word is "position" and rejects `location`. Fix: e.g. `numbered`. Owner: libs. Decide: rename item 175's `located`.
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Names Family*): `located` stays; `numbered` is Appendix H's word for a local and `positioned` would promise a column.
- **E3 8** `3` — regex.ern:87-346: `since 0.13.0` on all nine declarations beside the module's own, so the page prints it ten times; Base64, Proxy, Time write it once, Uri repeats it. Fix: drop the nine lines. Owner: libs. Decide: the house style of `since` under shape rule 6.
  - Decided with the user on 2026-12-05 (the log's *The Review's Names Family*): the thirteen lines of `Regex` and `Uri` that repeat their module's `since` go, shape rule 6 has a declaration's own be a later one, and the test refuses one equal to its module's.

#### A fault that stands in a mailbox: is it a second silence, whose stack does its trace name, and when does the entry process meet one?

- **P 1, K 1, K felt "A wrap that must not fail silently"** `3` false — §6.2, §6.3, §6.8, §6.9, §11.2: a fault in a wrap or adapted function that no `receive` reaches is reported nowhere, status 0; a faulting subscriber's wrap holds the end. Fix: §6.2 names a second silence, or a fault standing at its process's end or restart is reported. Owner: report+runtime. Decide: a second silence stated, or the narrower report of a standing fault?
  - Decided with the user on 2026-12-05 (the log's *A Standing Fault Is Met at the Return*): a fault that no `receive` has reached is met as the process's function returns, and the process ends by it; one read of the mailbox at each return, which §10 states. A second silence in §6.2 was not taken. What stays unmet is stated: a process that neither receives nor returns, a restart, a kill and the program's end.
- **K 3** `3` false — §7.3 and E.21 (library.md:894, 900): "the host's stack where the fault was met", with "meet" now the recipient's act at `receive`; `ern` prints the stack where the fault arose, in another process. Fix: "where the fault arose", and line 900 cites §8.4 and §7.4's delivery, not §6.5. Owner: report. Decide: say "arose", or move the trace?
  - Decided with the user on 2026-12-05 (the log's *A Standing Fault Is Met at the Return*): the report says where and when the fault arose, in §7.3, E.21, §11.2 and the glossary, and E.21 says whose stack a fault that arose in no function carries; no code.
- **K 4** `3` false — §7.3, §7.4, §6.3; docs/soundness.md section 5 line 193: a fault the runtime gives the entry process (keys not UTF-8) ends it at once during a sleep, while §7.3 has it end "once that process meets it (§6.3)", only at `receive`; soundness's "at once" follows from no cited rule. Fix: §7.4 (or §12.1, §8.6) states it ends at once; §7.3's "(§6.3)" limited to mailbox faults. Owner: report+docs. Decide: where the sentence goes.
  - Decided with the user on 2026-12-05 (the log's *A Standing Fault Is Met at the Return*): §7.3 has a fault the runtime gives the entry process end it at once, wherever it stands.
- **K 8** `3` — docs/soundness.md section 2 line 31: the assumption "§9.4, §9.5 and the operations §9.6 says are the runtime's own" no longer covers `fault`, which §9.6 lists and does not call the runtime's. Fix: section 2 names `fault`, or §9.6 says it is the runtime's own. Owner: docs+report. Decide: soundness names it, or the report?
  - Decided with the user on 2026-12-05 (the log's *A Standing Fault Is Met at the Return*): the argument's section 2 names `fault`.
- **K Kept "docs/soundness.md section 3"** `3` — soundness section 3's (sleep) step and section 6.3's sentence on `Clock.sleep`: the step existed since a sleep met a mailbox fault; what is left holds of a call's wait too, and (call) says nothing of it. Fix: recut the step. Owner: docs. Decide: how the argument's steps read now.
  - Decided with the user on 2026-12-05 (the log's *A Standing Fault Is Met at the Return*): (call) says of a restart asked for what (sleep) says, and the paragraph follows the rule.
- **K 14** `3` — E.21 against §6.3: silent whether a fault standing in a mailbox counts among `Process.status`'s `queued`. Not shown. Fix: one clause in E.21. Owner: report+runtime. Decide: does it count?
  - Decided with the user on 2026-12-05 (the log's *A Standing Fault Is Met at the Return*): E.21 says that `queued` counts a fault that stands in the mailbox and a restart asked for, as the host counts.
- **K Kept "§10 and §12.9"** `3` — §10, §12.9: a load's wait "read[s] the messages that wait in the process's mailbox", while under §6.3 it takes none and meets no fault. Not shown. Fix: state what the reading is for, or cut it. Owner: report+runtime. Decide: is the sentence stale?
  - Dropped, decided with the user on 2026-12-05 (the log's *A Standing Fault Is Met at the Return*): the sentence states a cost that holds, the load's wait having two clauses with no reference, a restart's ask and the shell's interrupt.

#### The guide's and the README's first pages: are they recut for a newcomer?

- **N 6** `3` user — README.md:55: two sentences on Gleam's API, and a diagnostic of `other.ern`, a program the README does not show. Fix: show `other.ern`'s six lines here, and leave the Gleam sentence to why.md:141, where it stands. Owner: readme. Decide: whether the README keeps the Gleam sentence or shows the refused program whole (a recut).
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Family of the Guide's First Pages*): decided on 2026-11-06 and dropped again in the round (*The Round's Guides Families*); the third raising brings nothing new.
- **N 10** `3` user — guide/language.md:124 (§1.1): the paragraph after hello-world names `<abstract>`, a foreign value's host text and `needs a.show`, all untaught. Fix: keep `Io.debug` and `Io.show` to two sentences and move the rest to §7.2, §7.3, §8.5. Owner: guide. Decide: whether §1.1's paragraph is cut back and its detail moved (a recut).
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Family of the Guide's First Pages*): §1.1 is cut back to `Io.debug`, `Io.show` and `toString`; what it named untaught stands where it is taught, a foreign value's term in §8.5.
- **N 11** `3` user — guide/language.md:275 (§2.2): the contextual words' detail needs members, requirements and `derives`, taught in §2.5 and §7.3, and names `Coin`, a type nowhere else. Fix: keep the sentence that points to §2.5 and §7.3, move the last sentence's detail there. Owner: guide. Decide: whether the detail is cut from §2.2 (a recut).
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Family of the Guide's First Pages*): §2.2 names the five words and points to §2.5 and §7.3, where each one's place stands.
- **N 12** `3` user — guide/language.md:573 (§2.9): a reader cannot tell whether `Regex` may be used; the toolchain's libraries are named in passing and listed nowhere. Fix: a list of the toolchain's libraries, a line each, and "a program names one with no flag; the shell takes `:load`". Owner: guide. Decide: whether the guide gains a list of the toolchain's libraries.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Family of the Guide's First Pages*): one sentence in §2.9 names the toolchain's libraries and how a program and the shell take one; the list is Appendix G's.
- **N 13, M 13 (§7.1)** `3` user — guide/language.md:2076-2126: testing is a bold paragraph inside §7.1, 1,822 words, not in the contents; `Test.capture` is not taught. Fix: a section "Testing" of its own, naming `Test.capture`. Owner: guide. Decide: whether testing gets its own section (a recut; section numbers of the guide).
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Family of the Guide's First Pages*): `Test.capture` gains its paragraph in §7.1; no section of its own, since the contents list chapters alone and the guide's numbers stay after the launch.
- **N 20, M 13 (§8.2)** `3` user — guide/language.md:2663-2747 (§8.2, 2,851 words): the first service on two nodes is a 75-line store with a termination subscription, a file renamed and a wait on a holder. Fix: lead with offer and find alone, about 20 lines, then grow it. Owner: guide. Decide: whether §8.2 is recut around a first service without persistence.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Family of the Guide's First Pages*): an item of Milestone 0.14.0: §8.2 opens with an offer and a find alone, as `examples/remote_counter.ern` has them. The reason of 2026-11-23, text nobody had read before the launch, has lapsed.

#### The hole: which helps does it give, and does the report state them?

Beside it: U 8, N 1 in `1`; K 5 in `1r`; E1 3 in `2b`; the felt line of a `let` written to feed a hole in `4`.

- **C1 3** `3` user — ern_lexer.erl:484 (a malformed hole `"x \{f(a)}"`), 556-560 (an unknown escape's added help), ern_parser.erl:1869-1873 (a hole in a pattern): message and help texts no report sentence states. Fix: a sentence each in §2.5 or §11.5, or drop the helps. Owner: front+report. Decide: does the report state these three texts, or do they go?
  - Decided with the user on 2026-12-05 (the log's *The Review's Hole Family*): §11.5 states the three helps, no code.
- **P 5 (first)** `3` — §2.5 against §11.5: one value wanted as a `String` gets two helps, `Uri.toString(reference)` for `<>` and `Io.show(reference)` for a hole, giving different text. Fix: the hole's help writes `T.toString` where §11.5's would. Owner: report+checker. Decide: one help for both?
  - Decided with the user on 2026-12-05 (the log's *The Review's Hole Family*): built, a hole's help writes the type's `toString` where it has one, and `Io.show` otherwise.
- **C2 3** `3` — ern_typecheck.erl:7343-7356, `same_operands/6`: a left `Int`/`Float` operand of `<>` gets "`Int.toString` makes the Int a String", a help no report sentence states, beside §11.5's `to_string_help` for the right side; other types get none on the left. Fix: a report sentence for the left operand, or the clauses go and `to_string_help` serves both. Owner: checker+report. Decide: does the left operand of `<>` get a help, and which text?
  - Decided with the user on 2026-12-05 (the log's *The Review's Hole Family*): built, the left operand of `<>` beside a `String` has §11.5's `toString` help where no help above it is given; `path <> "a"` keeps ``write `Path(...)` ``, which is its other meaning.
- **P 5 (second)** `3` — §4.8, §9, §9.6: a hole resolves to `Char.toString`, `Int.toString`, `Float.toString`, `Bool.toString`, `Path.toString`, which §9.6, "Operations required by the language", does not list. Fix: §9.6 lists the five, or §9 says a hole's functions are the library's. Owner: report. Decide: list them, or say they are the library's?
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Hole Family*): *The Interpolation Proposal Swept* of 2026-12-02 left §9.6, since §9's opening names a library function by its namespace, and §9.6's closing sentence would call the five members.
- **E1 L2 part 2** `3` — the refusal of `\{after}`: "`\{` needs a name, or a field of one" where outside a hole the same word gets "`after` is a reserved word, and names nothing". Fix: the hole's refusal names the reserved word. Owner: checker. Decide: whether a hole holding a reserved word is told so.
  - Decided with the user on 2026-12-05 (the log's *The Review's Hole Family*): built, a hole that holds a reserved word is told so, as the word is outside a hole.

#### Fs and Os at their edges: does the runtime close each hole, or do E.17 and E.23 promise less?

Beside it: E1 1 in `2b`.

- **C4b 1, S 2, S 9** `3` false — ern_fs.erl:236-260, 409, 436-454 (stat, then open by name) and ern_exec.c:1008-1010, 1071-1073, 1110-1112 (a lock's lstat, then open): a named pipe swapped in makes the open wait; ten hold every dirty I/O thread and later `Fs` calls time out, against E.17 (library.md:670) and the comment. Fix: open `O_NONBLOCK`, fstat, clear it, in the helper; or E.17's narrower promise and a known issue. Owner: runtime+report. Decide: the mechanism or the narrower promise?
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Family of the Edges of `Fs` and `Os`*): the narrower promise: E.17 states the look and the open and whose a name changed between them is, the code's comment is corrected, and the known issues gain the line. No mechanism: the runtime has no NIF, a helper an open costs a millisecond beside 30 µs, and the directory's writer is trusted (*The Trust Said Once*, 2026-11-14).
- **E1 2** `3` false — os.ern:767, :808-809 against E.23 (library.md:1003) "leaves no process behind": `Os.run` returns with the program's process and the keeper still live, kill being asynchronous. Fix: wait for both `Down`s, or drop the phrase. Owner: stdlib+report. Decide: wait for both ends at each run's cost, or narrow E.23 and the page.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Family of the Edges of `Fs` and `Os`*): narrowed: E.23 and the page say `run` kills both, and that `live` may still list either as it answers; waiting for both ends is a promise beyond the host's kill.
- **S 3, S Kept** `3` false — E.23 (library.md:955), os.ern:239, ern_os.erl:985-1006: "A name that occurs twice keeps its first value", but `bin/ern`'s `/bin/sh` passes one value, the last under dash, so the runtime's rule never sees a duplicate. Fix: E.23 says the launcher keeps one, or drop the sentence and the rule. Owner: report+runtime. Decide: which.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Family of the Edges of `Fs` and `Os`*): the sentence, the page's clause and the check go, the launcher's shell passing one value on.
- **C4b 2** `3` — report E.17 (library.md:692), fs.ern:216, ern_fs.erl:209-215: an `Fs.open` whose caller restarts before it is answered leaves an open file owned by the restarted process, no address held, a descriptor leaked; E.18 states this for sockets, E.17 not; E.23's `start` is as silent (not shown). Fix: E.17 gains E.18's sentence, or a restart kills the file as `Os.run` does. Owner: report+runtime. Decide: state the leak, or kill the file at a restart?
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Family of the Edges of `Fs` and `Os`*): stated: E.17 gains E.18's sentence and E.23 one for `start`, as item 205 decided of a socket.
- **C4b 3** `3` — library.md:995, ern_os.erl:131-136: a command both `Invalid` and with an empty `workingDirectory` answers `Invalid`; E.23 gives no order. Fix: E.23 says `Invalid` is answered before `NotFound`. Owner: report. Decide: does E.23 state that order?
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Family of the Edges of `Fs` and `Os`*): E.17 and E.23 say `Invalid` is answered before any other.

#### What the shell and the command line write: does the text change, or the report?

- **N 3, N Every 3** `3` user — `ern test`: a doc example that does not compile fails with the message alone, `Txn.Stock.changed example 1: failed: ...`, no file and line, as §11.4 says ("fails with the diagnostic's message"). Fix: give the example's error its file and line, as a module's error has. Owner: report+cli. Decide: whether §11.4 has an example's compile error carry its position.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Family of What the Shell and the Command Line Write*): built, a doc example that does not compile says the line and column in the example before the message; the sentence is §11.2's.
- **U 19** `3` — §11.2 `:browse`: `:browse Fs` writes `kind : Kind`, a name not in scope at the prompt (`Fs.Kind`), as the report's text has it. Fix: decide whether `:browse` writes types in the session's names. Owner: report+shell-ern. Decide: the session's names or the module's?
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Family of What the Shell and the Command Line Write*): item 225 decided it the same day (*`:browse` Writes a Type Whole, Built*): a name inside a declaration stands as the page writes it.
- **N 23** `3` — `:processes`: `Txn.Coordinator.start:19 receiving 10928 bytes` reads as a process receiving that many bytes; the form is §11.2's own. Fix: `waits in receive, holds 10928 bytes`. Owner: report+shell-ern. Decide: whether `:processes`' text changes.
  - Decided with the user on 2026-12-05 (the log's *The Review's Family of What the Shell and the Command Line Write*): a comma, `Counter.serve receiving, 3120 bytes`.
- **E2 4** `3` — shell.ern, the reader's `Cancel` branch: one `C-c` with text typed while an input runs both abandons the text and kills the input; §11.2 (toolchain.md:406, :287) says each alone. Fix: a sentence in §11.2. Owner: report+shell-ern. Decide: whether one key does both, said, or one. (U 15 in `1` is the guide's sentence on `C-c`.)
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Family of What the Shell and the Command Line Write*): §11.2 says one `C-c` does both, as `:help` does and 2026-09-30 decided, and that a line typed while an input runs is drawn with no prompt; no code.
- **C6 2** `3` — ern_cli.erl:563-564: the "makes it" help writes the directory unquoted, so a pasted command fails for a path with a space. Fix: quote as a shell word. Owner: cli+report. Decide: whether §11.7:749 gains a quoting rule and the text changes.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Family of What the Shell and the Command Line Write*): built, a path in a command a help gives stands between single quotes where it is no plain word, and §11.7 says so.

#### A member declared at one instance of its type: what do §4.8 and §4.9 say of the order and the refusals?

Beside it: K 7 (s4) in `4`.

- **K 2, K felt "Inline against bound"** `3` false — §4.8, §4.9: with a member declared at one instance, `Io.show(List.sort([Vec([]), Vec([])]))` is refused and the same bound by `let` builds; `<` fixes the argument where it stands, against "supplied once the enclosing definition is inferred". Fix: state when an open argument becomes the member's and the order of resolutions, or make the checker order-free. Owner: report+checker. Decide: which order, stated or removed?
  - Decided with the user on 2026-12-05 (the log's *The Review's Family of a Member at One Instance*): a line of the known issues. `show` supplied last was agreed and taken back the same day: its cold reading showed the same order left for every other requirement, operator and hole, and found a type hole beside it, a requirement of a block's lambda supplied after the lambda is generalized, which is fixed.
- **K 7 (s3, s2)** `3` — §3.5, §4.9: `derives compare` over a field whose `compare` is declared at another instance has no stated refusal; and an instance holding a signature's variable is refused at the declaration with `type variable b in the annotation is used as Int`, not §4.9's error at the call. Fix: a sentence in §3.5 and in §4.9. Owner: report+checker. Decide: the texts and place of both refusals.
  - Decided with the user on 2026-12-05 (the log's *The Review's Family of a Member at One Instance*): §3.5 states the refusal of a field whose type has its `compare` at other arguments, no code; the signature's variable joins the known issues' line of `derives compare` on such a type, a corner built on purpose.
- **P 8** `3` — §4.8: a second `fn Vec.+` at another instance is refused `a function has one clause`, help ``write one clause whose body is a `match` ``, which no program can follow; `needs a.+` serves both. Fix: the refusal says a type has one member of a name, and names `needs a.+`. Owner: checker+report. Decide: the text.
  - Decided with the user on 2026-12-05 (the log's *The Review's Family of a Member at One Instance*): built, two declarations of one name whose parameters are annotated with types that differ are told `declared twice` next to each other as apart, for a function as for a member; the help of one clause stays where they could be clauses.

#### A module's `compare` beside a type's member: refuse the pair again, or keep two functions under one name?

Beside it: C2 1 in `2b`, the code of the same §4.2 sentence.

- **P 3, K felt "A type beside the module of its name"** `3` — §4.2 **Type members**: `compare(a, b)` gives `Less` and `Geo.Stack.compare(a, b)` `Greater`; 0.12.0 refused the pair; `<` is refused as "Main.Stack has no compare" beside a callable `Main.Stack.compare`. Known line "A trace and a site name a member's frame". Fix: refuse again an exported `compare`/`negate` beside a type with the member. Owner: report+checker. Decide: refuse the pair again, or keep the release's rule?
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Family of a Type Beside Its Module*): item 171 took the refusal out on 2026-12-03 (*A Member Headed by Its Form*), principle 5, and the reader brings no new case.
- **K Kept "§4.2, lines 455 to 457"** `3` — §4.2: "the module of that name shares it" and the exact-name `STACK` sentence decide nothing now that a module's `compare` is no member whether or not the type has one. Fix: cut them. Owner: report. Decide: cut them (with P 3's answer)?
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Family of a Type Beside Its Module*): the sentences decide the shared namespace, which a program ran, `Stack.one()` and the member through one name, and `case_distinct_names_test` holds `STACK`.

#### What got slower: is it mended before the release?

- **E3 1, S 6** `3` — src/libs/markdown/markdown.ern:243-246, :680-681: `parse` builds and drops `located`'s leaves, about 2x slower than v0.12.0, and appends items and leaves on the right, quadratic in a list's items (S: 1 s of CPU per 80 KB of untrusted Markdown). Fix: accumulate reversed, reverse once; `parse` skips the leaves. Owner: libs. Decide: a speed defect no sentence covers; the fix looks plain.
  - Decided with the user on 2026-12-05 (the log's *What Got Slower, and the Bench's Row*): mended before the release, the items and the leaves collected in reverse; `parse` keeps building the leaves, which cost 5% on the report and the guide, since a path that skips them would be code kept only for speed.
- **E1 4** `3` — string.ern:216-231, ern_string.erl:150-157: `stripSuffix` and `endsWith` O(n·m) on text with no ASCII near its end, 6.6 s against 4 ms at v0.12.0 on CJK. Fix: compare the suffix's bytes once, check one boundary, bound `last_grapheme`'s walk. Owner: stdlib+runtime. Decide: a speed defect no sentence covers; whether and how mended before the release.
  - Decided with the user on 2026-12-05 (the log's *What Got Slower, and the Bench's Row*): mended before the release, the suffix's bytes compared once and one boundary found, as E.5 defines the search.

#### §5.2's call that never returns: where is it refused, and is the rule narrowed or widened?

Beside it: U 4, P 13 in `1`; C2 2 in `2b`.

- **P 4, K 9** `3` — §5.2 against §0 principle 3: the refusal of a never-returning call covers a constructor argument and `fault("no") || flag`, yet a scrutinee, condition, guard, `let` initializer and four places more build; the help does not name the `let`. Known line "A call of a function within its own recursive group". Fix: state the rule as the mistake, or widen it; at least name the places left out. Owner: report+checker. Decide: narrow, widen, or state the edge?
  - Decided with the user on 2026-12-05 (the log's *§5.2's Rule Stays, Its Edge Stated*): the rule of 2026-12-04 stays, and §5.2 names the places that are none of its own, a scrutinee, a condition, a guard, an `after`'s time, a segment's `size`, a `let`'s initializer and a statement. Not taken: the rule widened to every place but a body, a branch, a block's last statement and the right operand of `&&` and `||`; and the help naming the `let`, which is the known issues' hole. *C2 2* is built as sorted.

#### `Io.log` and a far end's text: does it escape the text, or does the report tell a program to?

Beside it: U 5, N 2 in `1`; P 10 under *The sentences*.

- **S 5** `3` — io.ern:247: `Io.log` writes a far end's line feeds and ESC as given, so a logged path forges stamped lines, a fault line among them, as library.md:253 says it may. Fix: escape controls as a fault's line does, or the report tells a program to `Io.show` outside text. Owner: stdlib+report. Decide: escape, or a sentence.
  - Decided on 2026-12-05 by the session, on the user's word to decide it (the log's *The Review's Small Lines*): E.1 says `log` writes its text as given and that text from outside is written with `show`. An escape costs 40 to 50% of a short line and twice a long one, and what a program writes with `Io` is its own (2026-09-28).

#### why.md's promise of `:trace`: does it stay?

- **U 10, N 25, L 6** `3` — guide/why.md:382: "The answer is" `:trace f`, "designed and not yet built", linking its proposal; at the prompt `:trace` is `no command`. Fix: state the cost as it is today and what a reader does now, and drop the promise; or keep it until item 1 (Milestone 0.14.0), where U 10 filed it. Owner: guide-other. Decide: does why.md keep the unbuilt `:trace` as its answer?
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Small Lines*): the sentence stays, the user's word of 2026-12-04, and why.md says before it what a reader does today, a print around the call, where the type is known.

#### Alone

- **P Kept "§4.8's The standard library module"** `3` — §4.8 (language.md:558): "The standard library module of a prelude type (§9) declares that type's members the same way" introduced an exception the diff removed and repeats §9.6's last paragraph. Fix: cut it. Owner: report. Decide: cut the sentence?
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Small Lines*): the sentence stays: it alone says how a prelude type's members are declared, and the argument's 6.6 cites it; §9.6 says which module, not how.
- **E3 2** `3` false — report/library.md:1443 (G.13), regex.ern:29, :258: "the next match is looked for a code point on", but under `(*CRLF)` an empty match steps over a CR LF, as the host does. Fix: G.13 and the page add "or past a CR LF where the pattern's newline convention holds one". Owner: report+libs. Decide: follow the host in G.13.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Small Lines*): G.13 and the page follow the host's step past a CR LF.
- **P 12** `3` — Appendix A `Constructor`, `AtomPat`: widened to admit forms no program has, only to place two errors in §3.1 and §3.5. Fix: none if accepted; otherwise narrow the productions and state the error as the parser's. Owner: report+front. Decide: keep the widened grammar?
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Small Lines*): decided with the user on 2026-12-04 (*Several Positional Types and Patterns in Appendix A*).
- **P 2** `3` — E.1 against §4.4: `Io.show(Foreign.term(secret))` writes an abstract value's representation, `{'Secret',<<"hunter2">>}`, outside its module; 0.12.0 wrote `<foreign>`. Fix: a `Foreign.Term` written `<foreign>` and only a module's own foreign type as the host's term, or §4.4 states the departure. Owner: report+stdlib. Decide: close the hole or state it (item 199's text).
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Small Lines*): §4.4 states it; item 199's log named the consequence and took it, and `<foreign>` for `Term` alone would close nothing, any `foreign fn` taking the value.
- **N 30, N Every 4** `3` user — a `let`-bound lambda inside a callback cannot use the callback's parameter with an operator or a field read: `the operand type of + is not determined`, though the same without the `let` builds; the guide is silent. Fix: a sentence in §3.3, or the checker types the lambda once the parameter is known. Owner: guide+checker. Decide: whether the guide states it (item 169's rule) or the checker types the lambda later.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Small Lines*): the guide's §3.3 gains the sentence; the checker stays as item 169 left it on 2026-12-03, and the help names the fix.
- **L 2** `3` — guide/why.md:304: a node looks for no deadlock, yet pays the same count: 200,000 spawns with monitors take ~1.5 s under `ern run` and with `--config-dir`, against ~0.3 s for the host. Fix: one sentence saying a node pays the count too. Owner: guide-other+runtime. Decide: whether the page says so, or a node, which never looks, stops counting.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Small Lines*): why.md says a node sends the same message at each spawn, for the record `Process.live` and `Process.status` read; no code, the round trip serving more than the count.
- **C7 3** `3` — test/ern_nodes_tests.erl:10584-10622, `terminated_while_stopping_test_`: by its comment, holds nothing of its change, at 13 waits of four nodes. Fix: remove it, or keep it and drop "regression test". Owner: tests. Decide: keep the stop held for its own sake or remove the test. (C4a 1 in `2a` is another test that cannot fail.)
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Small Lines*): the test stays, as the one test of §8.7's last clause, and its comment says so.

### Bucket 4

- **M 17** `4` — a debug print in a generic function needs `needs a.show` on each signature up to the caller that knows the type. Filed: item 1 (Milestone 0.14.0, `:trace f`, with which feedback 313 was decided).
- **C7 1** `4` — site/deploy/README.md:129, step 5: quotes `ern config`'s `--listen` refusal as "is not given", where the code and §11.3 say "is not taken ... ; edit listen in n/ernest.conf". Filed: release step 6, the deploy's sentences of `site/deploy/README.md` (step 5's quote, issue 3's text and item 221's advice).
- **P 14, K felt "A hole takes a name alone", K felt "H1.limit in a hole", U felt "A hole takes only a name", N 31, L Where writing Ernest was harder, N Every 1, E1 L2 part 1, E2 16, E3 12, E3 13, S 11** `4` user — §2.5: a hole takes a name or a field alone, so each computed value needs a `let`: 149 over all sources, the guide's among them; errors' words written two ways. Filed: felt new (the log's *`Io.debug`, and String Interpolation Considered*).
  - Dropped, decided with the user on 2026-12-05 (the log's *The Review's Filed Lines*): decided on 2026-12-01 with its count before the user (*Never a Mixed Line*) and again on 2026-12-03; eleven readers and 149 `let`s add number and no new argument.
- **P 15** `4` — §4.2's own example: once `main/stack.ern` takes the type in a signature, `main.ern` cannot call it (`module cycle: Main, Main.Stack`). Filed: felt new.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): §4.2 says so beside its own example, a cycle (§4.1).
- **U felt "`if` as a statement"** `4` — `if` as a statement needs `else Unit` and `let _ = ...; Unit` in its branch. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): decided four times, last in *The Review's Feedback Decided* of 2026-11-11.
- **N 32, M 18** `4` — "ask every one, wait for all" is about forty lines by hand, a helper process per call, and a function that waits for its replies cannot wait in its caller's process; the guide writes the shape three times. Filed: felt new.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): item 229 of Milestone 0.14.0, with *N 33*: the program 2026-10-23 waited for.
- **N 33** `4` — `demonitor` leaves a `Down` already told in the mailbox, and nothing catches a forgotten drain. Filed: felt new.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): with item 229; the host's `demonitor` with its flush was never weighed.
- **N 34** `4` — two senders have no order, so an `Abort` sent beside a helper's `Prepare` had to become a call. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): the host's order, §6.4, and a call is the answer the reader found.
- **N 35, N Every 6 (the `receive` clause removed)** `4` — a `receive` is never checked for coverage; a dropped clause built and deadlocked under test. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): a `receive` that leaves a case out is a `receive` that waits for one reply (*Paring the Report*, 2026-09-18), which the checker cannot tell from a slip; the deadlock's report named the line.
- **N 36** `4` — a deadlock report under `ern test` lists earlier tests' leftovers (as §11.4 states), and a test has no way to end what it started. Filed: felt new.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): item 230 of Milestone 0.14.0.
- **N 37** `4` — a restart keeps the address and loses the state, so each stateful warehouse cost a second process. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): *A Restart Begins Afresh* of 2026-09-30, decided with the user.
- **N 38, E2 22** `4` — no import and no module alias: tests write `Txn.Coordinator.Committed` in every expectation, `Io.show` prints the whole path, and install.ern writes `Unpack.Rules.` 70 times. Filed: felt new (meets the log's *Names Stay Qualified, Without Import or Alias*).
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): *Names Stay Qualified, Without Import or Alias* of 2026-09-25 waits for prefixes that make ordinary code hard to read; one file that composes a sibling's child, 65 names, is not that.
- **N 39** `4` — a test is named twice, its binding and its `name =`, and `ern format` pushes a long-named test's body to column 18. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): both halves decided on 2026-12-04 (*The Round's Toolchain Family*).
- **N 40, N Every 2** `4` — `after` is reserved and is the natural name for "the stock after"; `or`, `as`, `when`, `then` alike. Filed: felt new (meets the log's *`after` Stays Reserved*).
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): *`after` Stays Reserved*, again on 2026-12-03; its two sharp edges, a doc example's refusal with no position and the hole's refusal, are built in this review.
- **N 41** `4` — lexical errors come one a build: the hole, then `after`, then two type errors. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): §11.5's rule, the parser's one error a file; errors are fixed one at a time (*Every Error That Follows From None*, 2026-09-29).
- **M 16** `4` — a second order needs a type and a member; `List.sortBy` refuses a comparator. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): *A Member Has One Face* of 2026-10-24, three times decided.
- **M 19** `4` — every callback annotation carries `receiving e`. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): the type tells the truth (*What the Feedback Left*, 2026-10-24).
- **M 20** `4` — `Address.call` takes (address, make, ms) where Gleam's `process.call` takes (subject, timeout, make); the message sufficed. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): E.0's shape rule 8, the milliseconds last.
- **E1 L1** `4` — a `foreign fn` is private, so `system_process`, `callLimited`, `takeLimited` and the rest are copied across six library modules, the library's largest clone 245 tokens. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): *Two Visibilities Stand* of 2026-12-03 counted the same copies.
- **E1 L3** `4` — an `as` name only to name a parameter on the page, 43 sites in OrderedMap and OrderedSet. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): decided and built on 2026-12-04 (*The Round's Toolchain Family*).
- **E1 L4 part 2** `4` — the caller must be captured before the lambda: `spawn(fn() = opener(self()))` runs `self()` in the child and deadlocked; 2 sites in the library. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): `let me = self()` stays, 2026-10-02 and 2026-12-03.
- **E1 L5, E2 23, E3 17** `4` — private functions whose types name no type of their program's own: 71 in src/stdlib, 21 of 60 in install/unpack/rules, 313 of 664 in libs, examples and tools; some only wrap the standard library. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): a count; *The Round's Library Functions Family* of 2026-12-03 weighed its candidates.
- **E2 17** `4` — `refusedAt(p, Fs.f(p, ..., fileMs))` names the path twice, 33 calls; `fileMs` passed at 59 sites. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): a program's own helper; shape rule 8 keeps the milliseconds.
- **E2 18** `4` — Fs has no lstat or existence test that leaves links alone; `Fs.readLink` is the probe in 4 functions. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): `Fs.readLink` with `stat` is the test (2026-12-03, feedback 355).
- **E2 19** `4` — Fs has no recursive remove and no tree walk: 2 recursive removes and 2 mode walks written by hand. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): *Fs.removeAll Removed* of 2026-10-06 and E.0's rule 3, 2026-12-03.
- **E2 20** `4` — `Either.mapLeft(x, fn(r) = [r])`, a second way to lift one refusal into a list, 11 sites. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): a composition of one line, E.0's rule 4.
- **E2 21** `4` — `let _ <- if c then ... else Right(Unit)` for want of an Either guard, 6 sites, 24 `Right(Unit)`. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): a guard that only shortens (*The Review's Feedback Decided*, 2026-11-11, 246).
- **E3 14** `4` — compiling a fixed pattern takes a four-line match, 17 sites and a private helper; no compile that faults on a bad pattern. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): a faulting twin for one `Either` asks one for each (2026-12-03, feedback 347).
- **E3 16** `4` — counting a code point builds a list of every code point (wc.ern:89), String's searches matching whole graphemes; no count of a character. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): a count of a code point is `Bytes.split` over `String.toUtf8`, run.
- **E3 18** `4` — `"cannot <verb> <path>: <errorText>"` written out at 24 sites in tools and examples. Filed: felt new.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Filed Lines*): a format and a composition, E.0's rules 3 and 4.
- **K 7 (s4)** `4` — §3.5: `type W(a) = W(v : Vec(a)) derives compare` with `Vec.compare` at `Vec(Int)` is refused `type variable a in the annotation is used as Int`. Filed: known "`derives compare` on a type whose parameter reaches a member".
- **M 3 (the shell's line)** `4` — `ern shell --attach` says `unreachable` where the node refuses the shell's key; the alternative fix, the shell saying "refused". Filed: known "A node that dials a peer whose configuration lists no peer with its key".
- **C4a 3** `4` — ern_rt.erl:4596-4601, 4797-4806: a read of standard input made in a wrap's delivery is not dropped when the delivery ends at its recipient's restart, against §12.1; not shown. Filed: known "A read of standard input made in an adapted address's function".
- **C4b 4** `4` — ern_open_file_tests.erl:474: `order_test` counts the open file's queue, which holds `go` too where the file has not yet run; a candidate cause, not shown in 15,000 opens; fix offered, wait for `file_loop/4` first. Filed: known "`ern_open_file_tests:order_test` failed once in three runs" (the user's word: diagnosed where it fails again; the candidate may join the line).
- **E1 L4 part 1** `4` — os.ern:830-831, Process.run's judge: a spawn watches its spawner only from its first act, so a restart in the instant before is missed, and `Os.run` pays a round trip to close half of it. Filed: known "A restart that a process meets in the instant".
- **E3 4** `4` — the Regex page: no way to quote a program's text into a pattern; `\Q...\E` breaks on `\E`. Filed: known "`Regex` has no function that quotes a text".
- **E1 13** `4` — E.0 rule 1 over the new `foreign fn`s `stamp`, `lineParts`, `lastGrapheme`, `isLaxAddress` and Fs's: the reader recommends no change. Filed: dropped: asks for nothing.

### Bucket 5

- **K 11 (the two stops)** `5` — §8.6, E.18 and §8.7: "the runtime stops" and "the node *stops*" are two things one word apart. Asked: name the two stops apart. Owner: report.
- **M 15** `5` — guide/language.md:11 points the Erlang reader to §10 and the Gleam reader nowhere. Asked: one sentence pointing Gleam readers to the FAQ's first question. Owner: guide.
- **N 22** `5` user — guide/language.md:93, :573, :1513, :2074: "principle 3", "admission rule 2", "shape rule 8/6" stand for an explanation, though :11 says nothing of the report needs reading. Asked: say each rule in words, the citation in parentheses. Owner: guide.
- **N Things that look kept (G:3557, G:203)** `5` — §11 "The design" (37 words) and §1.4 "A taste of the rest" (50 words) are pointers, sections whose content moved out. Asked: whether they stay as sections. Owner: guide.
- **N Things that look kept (G:575)** `5` — guide/language.md:575: three prelude functions carry a module's name while fifteen are bare, no reason given. Asked: the reason, or the names made alike. Owner: guide.
- **N 15** `5` user — guide/language.md:841 and through §4-§5: "answers" for a function's result collides with the prelude's `answer`. Asked: "returns" for a function's result. Owner: guide.
- **N 18** `5` user — guide/language.md:1507-1511 (§5.5): three cases of whose `self()` a function sees, hard to follow. Asked: a three-row table. Owner: guide.
- **N 21** `5` user — guide/language.md:3320 (§9.3): one sentence lists ten commands and breaks at `:set`. Asked: a list, a command a line, as `:help` prints. Owner: guide.
- **P 13 (§2.1, "start number")** `5` — no guide or tour line cites §2.1's refused characters, and the glossary's "start number", whose gloss changed, is used nowhere else in the report. Asked: a guide line citing §2.1, and whether the glossary entry earns its place. Owner: guide+report.
- **N 14** `5` user — words used before the text says what they are: G:157 `Os.arguments` binding, G:149 "faults", G:955 "callee", G:1023-1034 `Process.run`/`Reason`/`fault`, G:1507 `Process.current()`, G:2058 "source root", W:49 "under no `restarting`". Asked: move each gloss to the first use. Owner: guide+guide-other.
- **M 13 (§4.5, why.md Code travels, faq)** `5` — too long for what they show: §4.5 (1,499 words, fan-out with no program), why.md *Code travels* (930 words, three unchecked fragments), faq *Where are `gen_server`* (608 words). Asked: shorter, with a program where one is promised. Owner: guide+guide-other.
- **N 27** `5` — guide/faq.md:107: "carrier" and "cookie" unexplained. Asked: drop "carrier"; say "Erlang's cookie" in half a sentence. Owner: guide-other.
- **L 3** `5` — guide/why.md:248, :294: the mutual-call demo finds the deadlock because every call is `callForever`; with a deadline Ernest behaves as the `gen_server` it is set against. Asked: say the look covers waits without a deadline, and that a call with one answers `None` as `gen_server:call` exits. Owner: guide-other.
- **L Things kept from an earlier milestone (versions)** `5` — deployment.md:178, :313 and language.md:3367, :3424 write versions 0.11.0, 0.11.1, 0.12.0 in a 0.13.0 guide; still correct, but dated. Asked: nothing beyond noting it; the reader marks them dated. Owner: guide-other+guide.
- **L The persona's answers (first question)** `5` — how an Ernest node talks to existing Erlang or Elixir nodes is unanswered; README:78 and the FAQ cover only the same node. Asked: the FAQ answers it. Owner: guide-other.
- **L The persona's answers (hot moves)** `5` — every hot move is shown on a counter under no `restarting`; the supervised production case, said honestly to take new code only as a new process, is never shown. Asked: a showing of the common case. Owner: guide-other+tour.
- **C7 13** `5` — test/fixtures/pty/pty.ern:128-131: guide/style.md:35's split rule cuts a usage line inside `[--step STEP]`. Asked: nothing; the rule's cost, noted for the user. Owner: guide-other.
- **M Kept from an earlier milestone (tour's `watch`)** `5` — `watch` and `WatchMsg` stay in tour/5-8 though nothing calls them after chapter 4 (tour:393 says they change in nothing else). Asked: whether they stay. Owner: tour.
- **N 5** `5` — README.md:13, :16, :18: opens on what Erlang lacks, the second bullet a negation of Erlang's rule. Asked: state each as what Ernest does first, Erlang after. Owner: readme.
- **L The persona's answers (code travels)** `5` — README.md:15 reads wider than "code travels" holds: a program's own Erlang helper must be installed on the peer (deployment §4.1, §7). Asked: README:15 says the code that travels is Ernest's. Owner: readme.
- **N 8** `5` — README.md:36-51: the session cannot be reproduced from the README alone; `Right` and `<-` unexplained. Asked: label the block `counter.ern`, and give the four `ern config` lines and the `ern run` beside the session. Owner: readme.
- **N 9** `5` — README.md:93 "Where it stands" says nothing of what is known missing. Asked: link `docs/known_issues.md` there, as faq:113 does. Owner: readme.
- **N 28** `5` — "build" means a build of `ern` (README:121) and a program's build (G:2453, :2867); a clone's reader cannot tell which. Asked: "the program's builds" in the guide, "build of `ern`" in the README. Owner: readme+guide.
- **N 29 (the rest)** `5` — README lists six claims where why.md:3 says seven, "Little else" unlinked; W:49 "The door" unglossed; §12's answer to §5.7(b) has no program; the glossary is first named at G:3601. Asked: align the count, gloss "door", a program for §5.7(b), the glossary named early. Owner: readme+guide+guide-other.
- **E1 11** `5` — io.ern:336-338, the errorText page: names 3 of its 16 texts, the rest only in E.1. Asked: list all sixteen texts on the page. Owner: stdlib.

## The builds

Every `1` and `1r` line is made, the documents' by an agent and the report's by the session, each read against the report. Of the `5` lines, four that leave a reader wrong are made as `1` lines: *L 3*, *L The persona's answers (code travels)*, *N 9* and *M 15*; the rest are dropped, as a release review drops a line of clarity.

The `2a` and `2b` lines are built by five agents, one for each owner's files, each in a clone of `b650ea2d`, and merged; each `2b` line and each new test was seen to fail on the old code. These come back unbuilt, and stand with the `3` lines:

- *C2 5*: folding `argument_text/1` into `ern_ast:help_text/1` changes five helps at the latter's other callers, `Clock.sleep(...)` to `Clock.sleep(-5)` among them, which no test holds.
- *C4a 14*: its premise is false. An adapted address whose target restarts reaches `call_timed/3`'s `restarted` clause through `Fs.readAt`, which answers `Left(Timeout)` at once though 3000 ms were given; E.17 says nothing of an `Address(FileMsg)` that is no open file.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Small Lines*): a comment, and a line of the known issues for an `Address(FileMsg)` that is no open file.
- *E1 8*: Io's own `takeUnlimited` only moves the standard input's case from `call_forever` to Io, and `readLine`'s `callForever` would answer an `Optional` whose `None` cannot come, which needs a fault's text.
  - Dropped on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Small Lines*): *A Line Read for No One, Built* of 2026-12-04 set `Io`'s own foreign function aside, and the move needs a fault's text no sentence states.
- *E2 1 part 1*: an archive's `package.conf` checked before the copy needs `ern_package` to export its reading of a manifest's text, and the refusal's words.
- *C4a 8*, in part: `restart_now/0` keeps its name, which the emitter writes into every emitted module.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Small Lines*): `restart_now/0` keeps its name.
- *C5 6*, in part: `quit_word/1` keeps its `no_new_names`, which saves a name where a parse's refusal gets the `:quit` help; `typing_makes_no_names` showed it.
  - Decided on 2026-12-05 by the session, the user's word that a self-evident line is decided (the log's *The Review's Small Lines*): `quit_word/1` keeps its option, and its comment names the path that needs it, a checker's refusal reached from completion.
- *C2 1* and *C2 2* wait on their families, the module's `compare` and §5.2's call that never returns.

*E1 3* is built in a second round: its fault is the build's, which reads no interface of a module a hole's `toString` names.

`make test` met four tests that failed once each under the builders' load and passed alone: `ern_tcp_tests`' `tls_ends_at_once_after_its_handshake_failed_test_`, `buffers_of_a_slow_reader_test` and `tls_fails_each_handshake_over_a_file_it_refuses_test`, and `ern_cli_tests`' `foreign_unloadable_said_test`.

## The round

Reader K read the diff the review's own rounds wrote, `git diff b650ea2d..78ff9dfc -- report guide tour README.md docs/soundness.md`, 1,296 lines, cold, by one agent on the stronger model with programs of its own, its brief `round/K_brief.md`. Its lines are named *KR*, its list *Reader K, the round* below. Each was decided by the session, the user's word that a self-evident line is decided, a run or the code settling it (the log's *The Review's Round Read Cold*).

- **KR 1** `fix` — E.17: a path that holds U+0000 answered `Left(Invalid)` "before any other answer", and a wait given 0 answers `Left(Timeout)` first, as E.0 has it: `Fs.read(Path("a\u{0}b"), 0)` is `Left(Timeout)`. E.17 now says "before any other answer but that of a wait given 0". E.23's `start` takes no time and stays.
- **KR 2** `fix` — §6.9 had `restarting(Unlimited, f)` run `f()` again after every fault, and §7.3 a fault the runtime gives the entry process end it at once; a deadlock under `restarting(Unlimited, ...)` ends the program, as §8.6 says, the runtime giving the fault by a kill. §6.9 now says that a fault that ends its process at once restarts none and that `Unlimited` restarts with no limit, §7.3 cites §6.9, the argument's paragraph and the guide's §6.5 follow, and a test holds it.
- **KR 3** `fix` — §11.2's shell: a process that returns "is not reported", and one that returns with a fault standing is. Now "returns with no fault standing".
- **KR 4** `fix` — E.21's comment on `Process.run`: "the reason it ended with first", where a fault standing at the return ends it after `f` returned. Now "otherwise", as the prose.
- **KR 5** `fix` — the guide's §6.3: a trace "where the fault was met"; it is where the fault arose (§7.3). Now "arose".
- **KR 6** `fix` — §11.5: the help for a `Reply` called with one argument wrote "the callee and the argument as written", and `ern` writes them as the item on a call's text does, `answer(reply, ...)`. It now points at that item.
- **KR 7** `fix` — §11.9: `ern install` "says nothing but its refusals, the build's errors and each stale `.erc`", and with no argument it says that no package is installed. Now named.
- **KR 8** — §11.7's quoting. `fix`: §11.1's refusal wrote `--source-root My Projects` unquoted, which a user with a space in a directory's name copies and fails with; §11.7 now names a path written after an option, `--source-root` among them, and the builder writes it as a command's word; so do a held `.erc`'s advice, `build with --source-root 'x y'`, and the help `ern run 'my prog.erc'` given when the job is left out, which §11.7 already asked. Each has a test seen failing on the old code. `known`: a path that holds a control character holds the job's escape inside its quotes, a new line of the known issues.
- **KR 9** `fix`, `known` — E.17: a name longer than the host holds was `Left(Invalid)` "as one that holds U+0000 is", which a reader carries to the order, and `Fs.rename(Path(""), long, 100)` answers `NotFound`. The comparison goes; the order of two faults in one call, a long name, a mode or a time out of range beside a path that names nothing, is a new line of the known issues.
- **KR 10** `fix` — E.17: "reads what its path names before it opens the file, and what it has opened after" read badly and was false of every function but `open`, which alone looks again (`ern_fs:regular_opened/1`); a writer opening a pipe put there leaves `open` answering `Left(NotAFile)`. The sentence now says so.
- **KR 11** `fix` — E.17: an open file for a restarted caller "lives on, the process its owner"; now "owned by that caller", as E.23's twin.
- **KR 12** `fix` — E.23: a program not found in a `workingDirectory` not there answers the directory's `Left(Other("nodir: NotFound"))`. E.23 now has the directory answered before the program is looked for, as a relative program is resolved against it.
- **KR 13** `dropped` — §5.2's places: `id((tick(0)))` is the call itself, a block's last statement is a statement, and `tick(0).a` is refused by §3.5, the selected type not determined.
- **KR 14** `fix` — §11.5: a help writes `None` as written, and its list named "a name, a field's selection or `[]`". Now "a constructor without arguments" too; `Io.Timeout` is written so as well.
- **KR 15** `fix` — §11.5: a hole of a type variable of the signature has the help ``under `needs a.show`, write its text first, `let text = Io.show(x)` ``, which a test holds and the report did not state. Now stated.
- **KR 16** `fix` — the argument's section 5: a fault the runtime gives "the entry process", where §7.3 adds the process §8.6 names in its place. Now both, with KR 2.
- **KR 17** `fix` — §11.1's *Cleanup* said nothing else is removed, against §11.9's removal of a stale compiled module at a named package's namespace. It now excepts that.
- **KR 18** `dropped` — `p.1.0` lexes as the float `1.0` and has no help: a nested tuple's component is written only after `p.1`'s help has taught the pattern.

## The lists

### Z

- **Z1** `docs/reviews/release.md` step 3, *The report*: "over the report's diff since the last release where a review read the report whole within it". Read to the letter, this review's P and K would read the diff since v0.11.0, since 0.12.0's review read the diff alone; the log's *The Report's Readers Read the Diff* has them read what no review read. The session gave them the diff since v0.12.0. Fix: "over the report's diff since the last release, whose review read the report whole or read its diff". Bucket `1`, owner `docs`.
- **Z2** The session's brief of E2 gave the shell as §11.5 and an installation as §11.3 and §11.7; they are §11.2 and §11.9. The reader read the right sections. No line.
- **Z3** Reader S wrote `run.out` into the main checkout by a mistyped `cd` and removed it the same minute; `git status --short` is empty after the readers. No line.
- **Z4** The bench: restarting's entry and return costs 249 to 281 ns where it cost 185.9 at 0.12.0 (`restarting.txt`), and 285 to 303 with a `try` where 206 (`bench.txt`), in each of three runs. Item 174 (`c8397012`) has an outermost restarting function's return read the waiting messages and gave the ask its alias and its note, which the log's measures put at about 350 ns on a sleep in a restarting function. Bucket `3`: the cost accepted and logged, or a diagnosis.
  - Decided with the user on 2026-12-05 (the log's *What Got Slower, and the Bench's Row*): accepted. The 80 ns are the count of asks that item 174 has the outermost restarting function make as it enters, `atomics:new/2` beside the alias, which a supervisor's ask bumps; the release's bench tables take the figure.

### Reader P, the principles: report on `report/` at b650ea2d against v0.12.0

Seven defects and six matters of clarity, numbered through; five of the defects are shown by programs I ran, and two (6 and 7) could not be run because the clone's `ern` refuses `ern install`. Programs are in `scratch/P/cases/<name>/`, built and run one at a time with `CLONE/bin/ern`. No process of mine is left running.

#### Defects

**1. A fault that stands in a mailbox is lost without a word when no `receive` reaches it (principle 3).**
- Place: §6.3 and §6.8, against §6.2, §6.9 and §11.2.
- Quote: §6.3 "a fault that no `receive` reaches is not met"; §6.2 "The one silence in the language is an act on what has ended … Every other failure is a value, a message, or a fault"; §6.9 "A fault in it is the fault of the process it delivers to"; §11.2 "`ern run` reports every fault of every process".
- Wrong: this is a second silence, and §6.2 still says there is one. A reader predicts the report line and status 1, since §6.9 calls it the process's fault. A restart asked for is still met at a sleep, a call and a load (§6.9, E.15), so the two pending things now differ.
- Shown, `cases/silent_wrap`:
  ```

  export fn main() : Unit = {
      let worker = spawn(fn() = Unit);
      monitor(Process.fromAddress(worker), fn(d) = fault("the wrap failed"));
      Clock.sleep(200);
      Io.println("main ends, having met nothing")
  }
  ```
  It prints `main ends, having met nothing`, nothing on standard error, status 0. `cases/call_wait` shows the same for a process that does receive: a fault from a failing adapting function arrives while it waits in `Address.call`, it returns, status 0. `cases/silent_adapted` likewise.
- Fix: §6.2 names the second silence; or, the narrower promise, a process that ends or restarts with a fault standing in its mailbox has it reported as §11.2 reports one.

**2. `Io.show(Foreign.term(v))` writes an abstract value's representation outside its module (principle 1, §4.4).**
- Place: E.1, the new paragraph on a foreign type's value.
- Quote: "An Ernest value the term holds stands in it as the host's term for it"; §4.4 "Outside its module, `Io.show` writes a value of an abstract type as `<abstract>`"; §12.2 "Ernest does not inspect them".
- Wrong: before this release the text was `<foreign>`, and `Foreign.toList` opens no tuple, so no Ernest code outside the module could read inside. Now any module can, as text. A reader predicts `<abstract>` or `<foreign>`.
- Shown, `cases/abs` (`vault.ern` exports `abstract type Secret = Secret(String)` and `seal`):
  ```
  Io.println(Io.show(secret));                 // <abstract>
  Io.println(Io.show(Foreign.term(secret)));   // {'Secret',<<"hunter2">>}
  ```
- Fix: `Io.show` writes a `Foreign.Term` as `<foreign>` and only a module's own `foreign type` as the host's term; or §4.4 states the departure.

**3. One qualified name, two functions, two answers (principles 1 and 2).**
- Place: §4.2 **Type members**.
- Quote: "A `compare` or a `negate` that `main/stack.ern` declares … is that module's and no member of `Stack`, whether or not `Stack` has the member".
- Wrong: 0.12.0 refused the pair (`Main.Stack.compare is a member of the type Stack in the module Main`); the diff removed the refusal. §11.5 and `:doc` still print the member as `Geo.Stack.compare`. A reader who knows `Int.compare(a, b)` is refused with "written `compare(a, b)`" predicts a refusal, or the member.
- Shown, `cases/twocompare`: `geo.ern` declares `Stack` with `export fn Stack.compare` by depth; `geo/stack.ern` exports `fn compare(left : Geo.Stack, right : Geo.Stack) : Ordering = Greater`; `main.ern` has `a` of depth 1 and `b` of depth 2:
  ```
  compare(a, b)            -> Less

  Geo.Stack.compare(a, b)  -> Greater
  a < b                    -> true
  ```
- Fix: refuse again an exported `compare` or `negate` in the module of a type's name where that type has the member.

**4. §5.2's refusal is wider than the mistake it catches and narrower than the principle it rests on (principles 1 and 3).**
- Place: §5.2, second paragraph; §3.7.
- Quote: "Such a call is an error where it is given as an argument of a call or a constructor, as a callee, as an operand …".
- Wrong: the rule catches `spawn(tick(0))`, which would otherwise loop in the caller in silence. But it also refuses the stub a reader of ML or Erlang predicts will compile, and accepts the same dead code one token away. Principle 3 refuses "a clause no value reaches".
- Shown:
  - `cases/nr_some`: `Config(port = fault("todo"), name = "x")` is refused, `` `fault("todo")` never returns, so Config is never made ``.
  - `cases/nr_ok`: `let v = fault("todo"); n + v` builds; `fault("no") || flag` is refused and `flag || fault("no")` builds.
  - `cases/nr_scrut`: `match fault("x") { 0 -> 1 | _ -> n }`, `if fault("x") then 1 else n` and `let #(a, b) = fault("y")` all build.
  - `cases/nr_stmt`: `{ fault("first"); Io.println("never") }` builds.
  - The help `call it in a branch of its own` does not name the `let` that keeps the stub.
- Fix: state the rule as the mistake (a never-returning call where a function is expected), or as the principle (add a scrutinee, a condition, a `let`'s initializer and a statement before the last).

**5. A hole's help contradicts §11.5's, and the language now requires five functions §9 does not list (principles 1 and 5).**
- Place: §2.5, §4.8, §9, §11.5.
- Quote: §2.5 "A hole of another type is a type error, whose help writes `Io.show`"; §11.5 "`T.toString`, `T` the found type's own module … the help line writes that call"; E "The prelude in §9 is what the language itself requires".
- Wrong, first: one value, wanted as a `String`, gets two helps that give different text. A reader who knows `\{path}` is `Path.toString` predicts `Uri.toString`.
- Shown, `cases/uri_two_helps`:
  ```
  "at " <> reference   help: write `Uri.toString(reference)`
  "at \{reference}"    help: write its text first, `let text = Io.show(reference)`
  ```
  `cases/uri_show`: `Io.show` gives `Uri.Reference(scheme = Some("http"), …)`, `Uri.toString` gives `http://a/b`.
- Wrong, second: §4.8 has a hole "resolved in the same way" as an operator, to `Char.toString`, `Int.toString`, `Float.toString`, `Bool.toString` or `Path.toString`. §9.6, "Operations required by the language", lists none of them, and §9's new clause "or a rule of this report names it" would admit them.
- Fix: the hole's help writes `T.toString` where §11.5's would; §9.6 lists the five, or §9 says a hole's functions are the library's.

**6. An installed package takes its namespace from every program on the machine built outside a package. Not shown.**
- Place: §11.9 **The namespaces**, **The root package**.
- Quote: "`util.ern: Util is the package util's, which /usr/local/lib/ernest/build/package/package.conf names; give util another name, or start the job in a directory that holds a package.conf`".
- Wrong: the project named nothing; the machine did. §4.2 has a program's module hide a toolchain library of its namespace, so a reader predicts the same here. The job also reads an input its command line does not show (principle 3 as §0 holds the toolchain to it).
- Fix: a program's module hides an installed package's, as it hides a library's; the refusal stays for a package a manifest names.

**7. `ern install` with no argument does another job and may say nothing. Not shown.**
- Place: §11.9 **`ern install` and `ern uninstall`**.
- Quote: "`ern install` with no argument builds the installation's packages … Where the installation holds none, it does nothing."
- Wrong: §11 has a job given no argument where it requires one refused with what it requires. A reader in a package's directory predicts that refusal, or an install of that directory, and gets silence and status 0.
- Why not shown: `ern install` and `ern install .` from the clone both print `ern install: this ern runs from its checkout, which holds no package; make install PREFIX=dir installs one that does`.
- Fix: with no argument it says what it did, `nothing is installed` or a line for each package built.

#### Matters of clarity

**8. A member at one instance invites a second, whose refusal has a help no program can follow.**
- Place: §4.8, the new paragraph "A member whose declaration writes arguments of its own".
- Shown, `cases/vec_two`: `fn Vec.+` at `Vec(Int)` and again at `Vec(Float)` gives `a function has one clause`, help ``write one clause whose body is a `match` ``. `cases/vec_needs`: `fn Vec.+(left : Vec(a), right : Vec(a)) : Vec(a) needs a.+` serves both.
- Fix: the refusal says a type has one member of a name, and names `needs a.+`.

**9. Principle 2's rewritten list has no case for the raw string.**
- Place: §0, principle 2: "may enter only in the three cases below", "Each thing is followed by the forms it has admitted".
- Wrong: the raw string (§2.5) does none of the five things, the reader of ML and Erlang does not predict it, and it promises nothing more. `derives compare` fits only the third case, unnamed there.
- Fix: name the raw string under a case, or give it a sixth thing.

**10. Rule 3 of E.0 gains a third exception by name in the sentence that states it; `Io.log` is a second way E.0 does not name.**
- Place: E.0 admission rule 3; E.1.
- Quote: "but for E.13's generator, E.27's draw and E.1's words for an error, each kept by name"; the next paragraph refuses "a format, a locale".
- Wrong: `Io.errorText` chooses English words. `Io.log(s)` and `Io.printlnError(s)` write the same bytes at a terminal (`cases/iolog`), and §0 lets the library add a second way "only where Appendix E.0 names the pair".
- Fix: E.0 names the pair `log` and `printlnError` with its reason, the stamp only the runtime knows.

**11. E.0 rule 2 cites E.1 for a reason E.1 does not give.**
- Quote: "`toString` of a number or a `Bool` beside `Io.show` (E.1)". E.1 does not mention `toString`.
- Fix: the reason is now §2.5's hole; say so, or drop the clause.

**12. Appendix A now admits two forms no program has.**
- Place: `Constructor`, `AtomPat`: "A `Constructor` that lists more than one `Type` parses, and §3.1 or §3.5 refuses it."
- Wrong: the report's first paragraph has Appendix A hold over the prose. The widening exists only to place two errors.
- Fix: none needed if the user accepts it; otherwise keep the productions narrow and state the error as the parser's.

**13. Three sections where the diff wrote a rule a first user meets are cited by no line of the guide or the tour (from `listings/citations.txt`).**
- §5.2 and §3.7 (the never-returning call) and §2.1 (the refused characters). The glossary's "start number", whose gloss the diff changed, is used nowhere else in the report (`listings/terms.txt`).

#### Where Ernest made the work harder

**14.** A hole takes a name only, so each computed value needed a `let` or `Int.toString(...)` (`Io.println(Int.toString(pick(1)))`). The refusal's help says so.

**15.** §4.2's own example, a module `main/stack.ern` beside a type `Stack` in `main.ern`: once that module takes the type in a signature, the type's module cannot call it (`ern build: module cycle: Main, Main.Stack`). Finding 3 needed a third module.

#### The counts (principle 5)

| Count | Was | Is | How counted |
|---|---|---|---|
| Reserved words | 18 | 18 | §2.4's table |
| Productions of Appendix A | 54 | 54 | lines `Name = ` in Appendix A; `Constructor`, `AtomPat` widened, `Primary` and `AtomPat` one alternative more |
| Lexical rules of §2 | 22 | 24 | `interpolation`, `hole` |
| Glossary terms | 195 | 198 | `- **` lines; plus hole, interpolation, installation's package, open file, restart monitor; minus form, service monitor |
| Prelude functions | 16 | 16 | §9.4, §9.5, `fault`, `compare`; `monitorService` renamed `monitorRestarts` |
| Prelude members | 23 | 23 | §9.6 |
| Taken top-level namespaces | 30 | 30 | 27 modules, `Prelude`, `Address`, `Ernest` |
| Standard library declarations | 377 | 384 | lines `Ns.name : ` in Appendix E, same pattern on both commits; plus `Io.errorText`, `Io.log`, `Char.isAsciiLetter`, `Fs.open`, `Fs.readAt`, `Fs.statOpen`, `Fs.close`, `Fs.sync`; minus `Fs.readRange` |
| Standard library types | 30 | 31 | `Fs.FileMsg` |
| Library declarations | 69 | 53 | Appendix G; minus 24 of `Http`, plus 6 of `Regex`, 2 of `Markdown` |
| Jobs | 10 | 12 | §11's first sentence; `install`, `uninstall` |
| Options | 17 | 17 | §11.7 |
| Shell commands | 14 | 14 | §11.2.3 |
| Frames | 17 | 17 | §12.6 |
| Form's version | 3 | 4 | Appendix H |

Not in the last list, and moved:
- Resources of §3.11: 4 to 5.
- Functions the language requires outside §9: 0 to 5 (finding 5).
- By-name exceptions in E.0: 8 to 9.
- Causes: one fewer (`callee was closed`).
- §11.5 gained a 37-row help table.
- The report grew from 622 K to 658 K, the toolchain file by 12%.

#### Principle 4

No finding. `interpolation` is a token. `(` in a pattern's place is decided by its first token, and Appendix A's paragraph names it. The widened constructor productions need only the two-token test (`ident :`, `ident =`) the paragraph already names. `cases/paren_pat`, `two_pos` and `two_pos_pat` behave as written.

#### What each rule buys

Tags: **little** means the answer is little; **for another** means the rule exists only for another.

Language:
- **Hole (§2.5).** Buys a string that reads whole. Without it, a `<>` chain. Its §3.9 bullet, the §4.8 sentence "no requirement reaches it" and Appendix H's chain are **for another**.
- **Bidirectional controls refused; `#` alone and a stray character refused (§2.1).** Buys source that reads as it runs. Real.
- **Second positional field refused by the checker (§3.5, §5.10).** Buys the alias help before a parse error. **Little**; the widened grammar is **for another**.
- **A private type's fields and paths closed outside its module (§3.5, §5.6).** Closes a corner that must be built on purpose. Small, and it holds a guarantee.
- **Never-returning call (§5.2).** Buys the catch of `spawn(tick(0))`. Its breadth beyond "a function is expected" is **little** (finding 4). §3.7's clause and E.28's "or a type variable that stands nowhere else" are **for another**.
- **Help for a group's types of different parameter counts (§3.9).** Error text. **Little**.
- **A tuple's `compare` is the language's; a tuple is a known type (§3.10, §4.9).** Buys ordered sets of tuples (`cases/tuple_cmp`). Real.
- **Prelude types' members declared prefixed (§4.2, §4.8).** Removes an exception. A gain.
- **A module's `compare` beside a type's member allowed (§4.2).** Removes a check and a build-time reading (§11.1). Costs finding 3.
- **Negated literal and a parenthesized value are values (§4.6).** Buys `let low = -1` generalized. **Little**; the parenthesis sentence is **for another**.
- **A member at its own arguments (§4.8, §4.9).** Buys `+` at one instance. **Little**: `needs a.+` gives every instance. It costs two errors, a heading form in §11.4 and a grouping in `:browse`.
- **A fill takes no member (§5.6).** **For another** (§4.5's "a member is no value"). The help's `=compare` is what the compiler would have filled (`cases/fill_member`, `fill_member2`).
- **Parenthesized pattern (§5.10).** Buys `(p as h) :: rest`, unwritable before. Real.
- **A fault met at `receive` alone (§6.3).** Buys a call's and a sleep's wait that no longer costs with the mailbox (§10). Loses finding 1. §6.5's and §6.8's sentences, §7.3's clause and E.15's are **for another**.
- **`Forever` forms answer `Left(Closed)` (§6.6, §7.4, E.18, E.23).** Removes a cause and a rule. A gain.
- **Restart monitor (§6.9).** A rename.
- **The end: a process runs on, and its calls answer `Left(Closed)` (§8.6).** Replaces a fault nobody saw.
- **A node's end: flush, then stop (§8.7).** States an order.
- **§9's entry sentence and "without a namespace".** States what was implied; see finding 5.

Library:
- **Open file: `open`, `readAt`, `statOpen`, `close` for `readRange` (E.17).** Buys one file read across a rename, and its `stat` of the same file. Costs a fifth resource through ten sections. Real.
- **`Fs.sync`.** Durability. Real.
- **`Io.errorText`.** Saves a 16-clause `match` in every program that prints an error. Real, by exception (finding 10).
- **`Io.log`.** Buys the runtime's stamp, which a program cannot know. Real.
- **`Char.isAsciiLetter`.** Two comparisons. **Little**; E.6 gives it no reason as it gives `isAsciiDigit` one.
- **"`Either` has no `Ok` and no `Error`" (E.11).** **For another** (§11.5's help).
- **A foreign value shown as the host's term (E.1).** Buys debugging of a shim. Loses finding 2.
- **The key checked at `listenTls`; the host's reread of a certificate (E.18).** The check is real. The reread is the host's, stated, and unchecked.
- **`Os.getEnv`, `Uri.percentEncode`, `Uri.percentDecode`.** Renames.
- **`Os.run` a primitive with a kept process (E.23).** States what `live` shows.
- **`Regex` in, `Http` out (Appendix G).** The list follows E.0.

Toolchain:
- **`ern install`, `ern uninstall` and the installation's package (§11.9).** Buys a package without a project. Costs two jobs and findings 6 and 7.
- **§11.5's help table.** Each row buys a first user a line; each is **for another** (an error's text). "`Enter` runs … where the input's last token is a `.`" (§11.2.9) is **for another**, the row "nothing ends with `.`".
- **`ern format` writes the pun (§11.6).** Buys one spelling in formatted code, in the direction of principle 2.
- **`ern doc`: `_index.md`, `man3`, no page removed, `--doc-root` refused with a file (§11.4).** Each closes a collision. Real.

#### What the text does not show (principle 3), beyond finding 1

Each of these is stated by the report:
- A TLS listener reads its certificate files again every 2 minutes after one `listenTls` (E.18).
- Whether `Io.log` writes a time (E.1).
- The installation's package a job reads (§11).
- The process `Os.run` keeps, which `Process.live` lists with a site in the library's source (E.23).

#### Kept for a reason a later rule removed

- **`Tcp.acceptForever`, `Tcp.readForever`, `Os.readForever`.** In 0.12.0 each faulted its caller on an ended resource, as `Address.callForever` does. Now each is the timed function without `Left(Timeout)`, and §7.4 has "a duration has no upper bound". What remains is the absence of a number.
- **E.0 rule 2's "kept" clause for `toString` beside `Io.show`** (finding 11).
- **§4.8's "The standard library module of a prelude type (§9) declares that type's members the same way".** The sentence introduced the exception the diff removed, and now repeats §9.6's last paragraph.
- **The grammar's widened `Constructor` and `AtomPat`** (finding 12): the parser's old refusal moved to the checker, and the productions were left to admit what it refuses.

#### What I read and did not

Read:
- `briefs/P.md`, `briefs/common.md`, `listings/terms.txt`, `listings/terms.err`, `listings/citations.txt`.
- `diffs/report.diff`, whole, every line.
- From the clone's report, whole: §0, §1, §2, §3.1 to §3.8, §4.1 to §4.7, §5.1 to §5.10, §8.4, §8.5, §9, the introduction to Appendix E, E.0 and E.12.
- Every other changed sentence in its paragraph and the diff's context: §3.9 to §3.11, §4.8, §4.9, §5.11, §6, §7, §8.6, §8.7, Appendices A, F and H, the other sections of E and G, and §10 to §12.
- The v0.12.0 report through `git show`, for counting only.

Did not read: the log, the plan, the code, the guide, the tour, or any other reader's files.

Did not run: `ern install` and `ern uninstall` (refused from the checkout), anything over TLS, a node, the shell, or `ern doc` and `ern format`. The private-type refusals, §3.9's new help, E.17's open files and E.18 were read and not run.

### Reader K, the cold reader: report for 0.13.0 (commit b650ea2d)

Scratch: `scratch/K` (`t1/` single files, `t2/` one source root). Every program below was built and run with `CLONE/bin/ern` (`ern 0.13.0-dev`), one after another. No process of mine is left running, and the clone's `git status` is empty.

Most of the changed rules agree with what `ern` does. Of about 60 probe programs, six findings show a disagreement or a guess (1 to 4, 7 and 13); the rest are from the text alone.

#### Defects

**1. A second silence, against §6.2 and §0 principle 3.**
- Place: `report/language.md` §6.2 (line 833), against §6.3 (849), §6.8 (918) and §6.9 (950).
- Quote: §6.2 "The one silence in the language is an act on what has ended, or cannot be reached, that asks nothing back … Every other failure is a value, a message, or a fault"; §6.3 "a fault that no `receive` reaches is not met"; §6.9 "a fault that stands in the mailbox (§6.3) lost with the rest".
- What is wrong: a fault in a wrap or an adapted address's function, for a process that sleeps, calls, returns or restarts before a `receive` reaches it, ends nothing and is reported nowhere. That is a failure that is no value, no message and no fault anyone meets. §11.2's "`ern run` reports every fault of every process" and the glossary's new gloss do not cover it either.
- Shown by `t1/silent.ern`:
  ```

  export fn main() : Unit = {
      let worker = spawn(fn() = Unit);
      monitor(Process.fromAddress(worker), fn(d) = fault("the worker ended: " <> Io.show(d.reason)));
      Clock.sleep(300);
      Io.println("main goes on, and nothing was said")
  }
  ```
  It printed `main goes on, and nothing was said`, status 0, no fault line.
- Also `t1/endwait.ern`: a subscriber of `Os.subscribeTermination` whose wrap faults, sleeping 4 s. The end waited the 4 s, then `the subscriber Endwait.main:12 ended without answering`, status 0, the wrap's fault never said. A subscriber that never receives would hold the end without limit, where §8.6 reads "The end goes on without a subscriber that faults".
- Fix: §6.2 names the unmet fault as the second silence, or §6.9 has a fault still standing at its process's end or restart reported.

**2. §4.8's new rule makes acceptance depend on an order the report does not give.**
- Place: §4.8 (line 572), §4.9 (586).
- Quote: "is used at a type its own fits, and an argument the use leaves open is the member's"; "The requirement is supplied once the enclosing definition is inferred".
- What is wrong: a member declared at one instance now fixes a type variable when it is resolved or supplied. So which of two resolutions of one definition comes first decides whether a program compiles, and no sentence orders them.
- Shown by `t1/ord1.ern` and `t1/ord2.ern`, with `fn Vec.compare(Vec(l) : Vec(Int), Vec(r) : Vec(Int))`:
  - `Io.println(Io.show(List.sort([Vec([]), Vec([])])))` is refused: `the type List(Vec(a)) is not known whole here, and Io.show writes a value by its type`.
  - `{ let s = List.sort([Vec([]), Vec([])]); Io.println(Io.show(s)) }` builds and prints `[Ord2.Vec([]), Ord2.Vec([])]`.
  - The same pair with `total(Vec([]), Vec([]))` under `needs c.+`: inline refused (`ord3`), bound first accepted (`op3`). The operator inline, `Io.show(Vec([]) + Vec([]))`, is accepted (`ord4`).
- Also `t1/op8.ern`: `let e = Vec([]); let b = e < e; let w = match e { Vec(l) -> "a" :: l }` is reported at the `::` (`expected List(String), found List(Int)`). So `<` fixed the argument where it stands, not "once its definition is inferred", where the argument is no longer open and the error would be the member's misfit at `<`.
- Fix: one sentence in §4.8 saying when an open argument becomes the member's and in what order a definition's resolutions and supplies are made.

**3. "Where the fault was met" now says the wrong stack.**
- Place: §7.3 (line 1002); `report/library.md` E.21 lines 894 and 900.
- Quote: "A fault carries a trace, the host's stack where the fault was met, at the moment it was"; "A frame of a process that waits in a `receive` names the `receive`'s own line, and so does a frame of a fault met there (§6.5, §8.4)".
- What is wrong: §6.3 and the glossary now make "meet" the recipient's act at its `receive`. Read so, the trace of a wrap's fault or of a fault in an adapted address's function is the recipient's stack at the `receive`. `ern` prints the stack where the fault arose, in another process, and no frame names the `receive`.
- Shown by `t1/adapt.ern` (function `bad` faults at line 4, applied by `sender`'s `send` at line 7, `main`'s `receive` at line 16):
  ```

  Adapt.main faulted: f failed on 7
      Adapt.bad:4
      Adapt.sender:7
  ```
- `t1/silent2.ern` (a wrap that faults, `main`'s `receive` at line 11) printed `Silent2.main faulted: wrap failed` over the one frame `Silent2.wrap:3`.
- Only §8.4's case holds: `t1/badmsg.ern` (a foreign `erlang:send/2` of a `String` to an `Address(Int)`) printed `Badmsg.main faulted: message does not match Int` over `Badmsg.main:14`, the `receive`'s line.
- Fix: §7.3 and E.21 say "where the fault arose", and line 900 cites §8.4 and §7.4's delivery, not §6.5.

**4. When the entry process meets a fault the runtime gives it is unsaid, and §7.3 read with §6.3 says the opposite of what runs.**
- Place: §7.3 (line 1000), §7.4 (1010), §6.3 (849); `docs/soundness.md` section 5, line 193.
- Quote: §7.3 "or the runtime makes it for a process, the process §6.5, §6.9, §7.4 and §8.4 name, once that process meets it (§6.3)"; §7.4 "keys that are not UTF-8 … faults the entry process"; soundness "A fault the runtime gives the entry process (§8.6, §12.1) is met at once, at no wait."
- What is wrong: §7.4 names the entry process for these faults, §7.3 has it end "once that process meets it (§6.3)", and §6.3 lets nothing but a `receive` meet a fault. Neither §8.6 nor §12.1, which the argument cites, says "at once". The argument's step does not follow from the rules it cites.
- Shown by `t1/keys.ern`, run under `script` with the byte `\377` sent while `main` is in `Clock.sleep(4000)` after `Terminal.subscribe`:
  ```

  subscribed, sleeping
  Keys.main faulted: the standard input is not UTF-8
      Keys.main:8
  ```
  Line 8 is the sleep, so the fault was met at once, at no `receive`.
- Fix: §7.4 (or §12.1 and §8.6) states that a fault given the entry process ends it at once, and §7.3's "(§6.3)" is limited to faults that stand in a mailbox.

**5. §2.1 refuses what §2.5 admits.**
- Place: §2.1 (line 102) against §2.5 (line 180).
- Quote: "Outside a comment, a doc block and a literal, a character that begins no token is an error, `§`"; "An interpolation is an expression of type `String` and no literal".
- What is wrong: by the letter a `§` inside an interpolation is an error.
- Shown by `t1/hole.ern`, whose line `Io.println("§ count is \{count} of \{name}")` draws no error.
- Fix: "a literal and an interpolation", as §2.1's first paragraph already writes.

**6. §8.6's list of ended resources lacks the open file.**
- Place: §8.6 (line 1098).
- Quote: "a call of it on a socket, a listener or a program that the entry process's death has ended answers `Left(Closed)` (Appendix E.18, E.23)".
- What is wrong: every other list of the four resources gained "an open file" (§3.11, §6.9, §8.6's deadlock sentence, §12.2, E.21), and E.17 has `readAt` and `statOpen` answer `Left(Closed)` on one that has ended. Not run.
- Fix: add "an open file" and E.17.

**7. `derives compare` over a field whose `compare` is declared at another instance is a case §3.5 leaves silent; and §4.9's error is not the one given at a signature's variable.**
- Place: §3.5 (line 282), §4.9 (line 590).
- Quote: "A field whose type has no `compare` is an error at the declaration"; "Each of the errors below is reported at the call … `total needs Vec(Float).+ : …, and the member's type is …`".
- What is wrong: the new "member whose declaration writes arguments of its own" adds a field whose type has a `compare` that does not fit. No sentence gives its refusal or its text.
- Shown, with `Vec.compare` declared at `Vec(Int)`:
  - `t1/s3.ern`, `type W = W(v : Vec(String)) derives compare`: `compare needs Vec(String).compare : (Vec(String), Vec(String)) -> Ordering, and the member's type is (Vec(Int), Vec(Int)) -> Ordering`.
  - `t1/s4.ern`, `type W(a) = W(v : Vec(a)) derives compare`: `s4.ern:15:27: type variable a in the annotation is used as Int`, a text the report gives nowhere for a `derives`.
  - `t1/s2.ern`, `fn g(v : Vec(b)) : Vec(b) = total(v, v)` under `needs c.+`: `s2.ern:17:1: type variable b in the annotation is used as Int`, at the declaration and not at the call.
- All three are refused, so nothing unsound runs.
- Fix: a sentence in §3.5 for the field whose member does not fit, and in §4.9 for an instance that holds a variable of the signature.

**8. The argument's narrowed assumption no longer covers `fault`.**
- Place: `docs/soundness.md` section 2, line 31; `report/language.md` §9.6 (lines 1301 to 1307).
- Quote: "The runtime gives the functions of §9.4 and §9.5, and the operations §9.6 says are the runtime's own, their types and their meaning".
- What is wrong: §9.6 says which operators, orderings and negations are the runtime's own, that a module provides each `T.f`, and that no module provides `compare`. Of `fault : (String) -> a` it says nothing. So the assumption that gave `fault` its type before the diff ("§9.4 to §9.6") gives it none now, while section 5 still counts `fault` among the defined faults.
- Fix: §9.6 says what `fault` is (the runtime's own), or section 2 names it.

Otherwise the argument follows the changed rules. Sections 6.6 and 6.7 (a tuple's `compare`, a member at one instance, the unprefixed `compare`) hold in every program I ran:
- `Vec.+` at `Vec(Int)` is refused on `Vec(b)` and `Vec(Float)`.
- It is refused through `List`, `Optional`, a tuple and `OrderedSet.fromList` (`s1`, `s5`, `tq1` to `tq3`).
- A tuple of a signature's variable is refused without `needs` (`tq5`).
- `Main.Stack(1) < Main.Stack(2)` is refused though `main/stack.ern` exports `compare`, and `Main.Stack.compare(…)` calls that function, printing `Greater` (`t2`).

#### Matters of clarity

**9. §5.2's list of refused places has no stated edge.**
- Place: §5.2 (line 672), against §0 principle 3 ("refuses what the text alone shows can have no effect … a clause no value reaches").
- `t1/nr3.ern` and `t1/nr5.ern` build with `match tick(0) { 1 -> 1 | _ -> 2 }`, `if tick(0) then 1 else 2`, `after tick(0) -> 2`, `<<1:size(tick(0))>>` and a guard `when tick(0)`, each with clauses or branches no value reaches.
- Everything the list names is refused as written, a piped argument included (`nr1`, `nr2`, `nr4`, `nr6` to `nr10`).
- Fix: one sentence saying a scrutinee, a condition, a time, a size and a guard are not among the places.

**10. §5.10: "with an `...` for each pattern written or for each element of the declared tuple" does not say which applies when.**
- Place: line 763.
- `ern` writes one for each pattern written where the field is a type variable (`Box(q, r, s)` gives `Box(#(..., ..., ...))`), and one for each declared element where it is a tuple (`Pt(q, r, s)` on `Pt(#(Int, Int))` gives `Pt(#(..., ...))`).
- Fix: "for each pattern written where it is a variable, and for each element where it is a tuple".

**11. §8.7 cites "(§11)" for "ends the node at once".**
- Place: line 1126.
- §11 says of a run that a termination ends it "once the runtime has stopped as §8.6 says (§11.8)", which is not "at once". "The runtime stops" (§8.6, E.18) and "the node *stops*" (§8.7) are two things one word apart.
- Fix: cite §11.8 or §12.4 and name the two stops apart.

**12. Two examples the report's own rules no longer stand behind.**
- E.0 shape rule 11 (`library.md` line 235) names `Http.writeResponse` and `Http.readRequest`, which the report no longer defines (G.11 is Unused).
- G.13 (line 1441) writes `Left(Error(message, at))` of `type Error = Error(message : String, at : Int)`, a form with two positional arguments that this release's §3.5 and §5.10 refuse.
- Fix: name a library the report lists, and write `Error(message = …, at = …)`.

**13. The lexical block that gained `interpolation` and `hole` is one no test checks.**
- Place: `listings/unchecked.txt`, `none report/language.md:150`.
- I held it to `ern` by hand, and all agree with the grammar and §2.5:
  - accepted: `\{_x}`, `\{r._f}`, `\{Os.user}`, `\{request.target.authority}`;
  - refused: `\{ count }`, `\{}`, `\{count`, `\{count + 1}`, `\{Os}`, `\{r.}`, `\{Some}`;
  - `"\\{c}"` is text; an interpolation is refused as a pattern, as a `foreign fn`'s implementation and in a `receive` guard;
  - a hole of a `List`, of a signature's variable under `needs a.show`, and of an undetermined type each draw the stated error;
  - a top-level hole orders initializers, and `let loop = "loop \{loop}"` is a cycle.

**14. Silent: whether a fault standing in a mailbox counts among `Process.status`'s `queued`.**
- Place: §6.3, against E.21 "the messages in its mailbox". Not shown.
- Fix: one clause in E.21.

#### Where the language made the work harder

- **Inline against bound.** `Io.show(List.sort([Vec([]), Vec([])]))` had to become a `let` and then `Io.show(s)` (finding 2). Nothing in the error says that binding first helps.
- **A wrap that must not fail silently.** I wrote `monitor(p, fn(d) = fault(…))` in a `main` that receives nothing, expecting the program to end when the worker did. It compiles, and nothing happens (finding 1). The form reads as a link and is a no-op.
- **A type beside the module of its name.** In `main/stack.ern` the parent's type must be written `Main.Stack`, which reads as the module's own namespace; plain `Stack` is `unknown type Stack`. The refusal ``` `<` needs Main.Stack.compare, and Main.Stack has no compare``` stands beside a callable `Main.Stack.compare`.
- **A hole takes a name alone.** `"\{d.reason}"` of a `Reason` and `"\{count + 1}"` each need a `let` or `<> Io.show(…)`. The help says so; it is the rule.
- **`H1.limit` in a hole** inside module `H1` is refused by the shortest-form rule (`write limit`), which I met only because §2.5's example is qualified.

#### Kept for a reason a later rule removed

- **§4.2, lines 455 to 457**: "the module of that name shares it" and "The sharing is by the exact name: `main.ern` declaring `STACK` beside `main/stack.ern` shares nothing". The rule that gave sharing a consequence, the collision of a member with the module's exported value, went in this diff, with §11.1's reading of the members. A module's `compare` is now "no member … whether or not `Stack` has the member", so the exact-name sentence decides nothing.
- **`docs/soundness.md` section 3, the (sleep) step and "its step is (sleep) below"; section 6.3's sentence on `Clock.sleep`**. The step existed because a sleep met a fault in the mailbox. What is left, "a restart asked of it reaches it first", is true of a call's wait too ("met at any of the four waits"), and (call) says nothing of it.
- **§10 and §12.9, a load's wait that "read[s] the messages that wait in the process's mailbox"**. Under §6.3 a load's wait takes no message and meets no fault, and a call's wait and a sleep's now "read none of them". From the report alone I cannot tell what the load's reading is still for. Not shown; I read no code.
- **E.0 shape rule 11**. Its one instance in the report was `libs/http`, now a package outside the report.
- **§9.7, E.19, G.5 and G.11 "Unused"**. These are placeholders the numbering rule keeps, not rules.

#### What I read, and what I did not

Read:
- `diffs/report.diff` whole (2304 lines) and `diffs/soundness.diff` whole.
- `report/language.md` §0 to §9 and Appendices A and B as they stand, whole; Appendix F only in its diff.
- `docs/soundness.md` whole.
- `report/library.md`: E.21 whole, the listings of E.1, E.16, E.18 and E.23, and every changed hunk.
- `report/toolchain.md`: every changed hunk, §11.9's manifest paragraphs, and sentences found by search.
- `listings/unchecked.txt` and `listings/edits.txt`.

Not read:
- The sections of `library.md` and `toolchain.md` whole outside their hunks: E.17, E.18, E.23, E.27, E.28, §10 to §12, Appendices C, D, G and H beyond the changed lines.
- So each changed sentence there was read in its hunk's context, not in its section whole; each section it cites was read only where I searched for it.
- The glossary whole.
- The log, the plan, proposals, code, guides, and any other reader's files.

Not tried: the toolchain's and the library's changed jobs and resources (`ern install`, `ern doc --man`, `Fs.open`, TLS, `Regex`) were read for agreement between sections only, and none was run.

### Reader U: the guides and the tour checked against the report and the code at b650ea2d

CLONE is clone and SCRATCH is scratch/U. Every program below was built and run with CLONE/bin/ern in SCRATCH. The install runs used the release tree built from b650ea2d (CLONE/build/release/ern-0.13.0.tar.gz), installed into SCRATCH/inst/prefix; `ern version` there says 0.13.0+b650ea2d.

The three worst findings are about `Tcp`. The guide says closing a socket cuts nothing off; a run lost 1.7 MB of 4 MB (finding 1). The guide also says a write waits only behind earlier writes; a run showed it waiting on its own bytes (finding 2). Findings 1–9 are defects and 10–19 are clarity matters; the lists of what still holds, what no guide teaches and what I read follow them.

#### Defects

1. **CLONE/guide/language.md:3258 (report E.18, library.md:765–767)**
   - Quote: "`Tcp.close` returns once the bytes written are sent or dropped, so a program that writes, closes and ends cuts nothing off".
   - What is wrong: E.18 now resets the connection in two cases, and both drop data:
     - bytes the far end sends after the close, or that it sent and the program never read, reset the connection and drop what the kernel still held for the far end;
     - bytes the host still holds 5 seconds after it last gave the kernel any are dropped.
   - Shown by SCRATCH/s/cut2.ern: the server writes 4,000,000 bytes and closes while the client reads.
     - Plain run: `close took 767 ms`, `client read 4000000 of 4000000`.
     - With `late`, where the client writes one byte after the close: `close took 767 ms`, `client read 2270080 of 4000000`.
   - Shown also by SCRATCH/s/cut_t.ern, where the client starts reading only after the close: `close took 5539 ms`, `client read 127104 of 4000000`.
   - Fix: replace the sentence with E.18's rule. A far end that may send reads until `Left(Closed)` before it closes, and bytes the far end stops taking for 5 seconds are dropped.

2. **CLONE/guide/language.md:3163, and the same claim at :1126 (report E.18, library.md:789)**
   - Quote: "waits, within its milliseconds, only behind earlier writes the far end has not yet taken". Line 1126 says "a write waits behind earlier writes the far end has not taken".
   - What is wrong: the report says "a write's milliseconds may wait on the far end's taking of the write's own bytes". A write given while the host holds bytes is answered only once the host holds 4096 or fewer, its own bytes included.
   - Shown by SCRATCH/s/wr.ern: two writes of 4,000,000 bytes, with the far end reading slowly.
     - `first Right(Unit) returned with 9216 bytes read by the far end`
     - `second Right(Unit) returned with 5581056 bytes read by the far end`
     - The second write returned only after 1.58 MB of its own bytes had been read, well after the first write was taken whole.
   - Fix: "a write given while earlier bytes wait is answered once the far end has taken nearly all of them and of its own (report Appendix E.18)", at both places.

3. **CLONE/guide/language.md:3298 (report §11.6)**
   - Quote: "only line breaks and spaces change, and every comment stays where it was".
   - What is wrong: §11.6 now changes one spelling as well: `ern format` writes a pun.
   - Shown by SCRATCH/s/desk.ern, which holds `Desk(local = local, size = s)`. `ern format --check desk.ern` names the file with status 1, and `ern format - < desk.ern` writes `Desk(=local, size = s)`.
   - Fix: "only line breaks and spaces change, and a field given its own name is written as a pun".

4. **CLONE/guide/language.md:1762 (report §5.2)**
   - Quote: "`fault("...")` has every type and faults when it is reached".
   - What is wrong: §5.2 now refuses a call known never to return where a value is built from it. No guide teaches that rule.
   - Shown by SCRATCH/never.ern, which holds `let x : Optional(Int) = Some(fault("no"))`. It is refused with "`fault("no")` never returns, so Some is never made" and the help "call it in a branch of its own, as a `match` or an `if` has".
   - Fix: add "and is refused where it would be an argument, since that call never returns (report §5.2)".

5. **CLONE/guide/language.md:3537 (report E.1)**
   - Quote: "There is no `logger`: a program writes to standard error with `Io.printlnError`".
   - What is wrong: `Io.log` exists (E.1).
     - The guide uses it unexplained at :2885 and :3175 (`Io.log("cannot listen: " <> Io.errorText(error))`).
     - CLONE/guide/deployment.md:118 says a server writes its lines with `Io.log`.
     - Yet :2712 writes a server's line with `Io.printlnError`. One job is taught two ways, and one of them is called the only way.
   - Shown: `Io.log` writes its line with a UTC time stamp; I ran it.
   - Fix: teach `Io.log` once, where a server first writes a line, use it at :2712, and change :3537 to "a program logs a line to standard error with `Io.log`".

6. **CLONE/guide/language.md:2861 (report §8.7, language.md:1124)**
   - Quote: "A node that ends tells each peer so behind what is already placed for it, and waits for nothing else."
   - What is wrong: §8.7 says the node waits for each peer's answer, "so a peer that has fallen silent holds the node's end until it is lost". CLONE/guide/deployment.md:100 says the same, so the two guides disagree. §8.7's new sentence, that the node keeps its connections and takes new ones through the flush, is untaught.
   - Not shown by a run: it needs a silent peer, which is 45 to 75 seconds of a second node.
   - Fix: "tells each peer so behind what is already placed for it and waits for its answer, a silent peer holding the end until it is lost; it waits for nothing else".

7. **CLONE/guide/deployment.md:102 (report §8.7, language.md:1126; §8.6)**
   - Quote: "a termination during that wait ends the node, and what was not written is lost (report §8.6)".
   - What is wrong: on a node, §8.7 says "A termination that ends the flush (§8.6) leaves the stop to follow". The peers are still told. Only a termination during the stop ends the node at once.
   - The order is also off. Lines 100–102 put the output's flush after the peers are told. §8.7 puts the flush first, with the connections kept, and then the stop.
   - Not shown by a run.
   - Fix: "a termination during that wait ends the flush, and what was not written is lost; the node still tells its peers it ends, and a further termination ends it at once (report §8.7)".

8. **CLONE/guide/language.md:177 (report §2.5)**
   - Quote: "and `<>` joins two strings (§2.1)".
   - What is wrong: the example it explains, at :167, now reads `Io.println("hello, \{name}")`. It has no `<>`, so the sentence explains a form the example no longer holds, and interpolation is not named.
   - Shown by reading :167 against :177.
   - Fix: "and `\{name}` in a string writes `name`'s value into it (§2.5)".

9. **CLONE/guide/why.md:437**
   - Quote: "it was written beside the toolchain, as the library `Http`, and moved out after the launch".
   - What is wrong: `Http` is already gone in this release (report G.11 is "Unused"). No document a user reads defines "the launch" or says it has happened, so the sentence reads as false or as unexplained.
   - Not shown beyond the report's G.11: the documents I may read do not say whether a launch has happened.
   - Fix: "and moved out in 0.13.0".

#### Clarity matters

10. **CLONE/guide/why.md:382**
    - Quote: "`:trace f` at the shell's prompt ... it is designed and not yet built ([its proposal](../docs/proposals/trace/proposal.md))".
    - What is wrong: a user's guide promises a command that no normative document owns, and links to a non-authoritative proposal.
    - Shown: `:trace main` at the prompt answers `no command :trace; :help lists them`.
    - Fix: drop the promise and the link, or say only that no trace command exists.

11. **CLONE/guide/deployment.md:418**
    - Quote: "Each prints its key."
    - What is wrong: `ern config` also writes `created a` on standard error, which the guide's own console blocks show at deployment.md:27 and language.md:2485. The block at :413–415 omits it.
    - Shown: `ern config --config-dir a` printed `created a` and the key. language.md:2485's block holds, though unchecked.txt says no test checks it.
    - Fix: "Each says `created` with its directory, and prints its key."

12. **CLONE/guide/language.md:2908 and CLONE/tour/README.md:588**
    - What is wrong: both gloss *primitive* as "a call the compiler reads by a rule of its own". That is narrower than the report's glossary (language.md:1606). With the "form" entry removed, the glossary speaks of five primitives called where they are named.
    - Not a run matter.
    - Fix: use the glossary's sentence.

13. **CLONE/guide/language.md:761 (report §4.6, language.md:536)**
    - What is wrong: the line teaches that an open effect variable settles as none. It omits §4.6's case of an effect variable that stands as a type argument, which settles as `Never`.
    - Fix: add that case in one clause.

14. **CLONE/guide/language.md:413**
    - Quote: "a tuple and a list where every component's type does".
    - What is wrong: a list has one element type, not components.
    - Fix: "a tuple where every component's type does, and a list where its element's does".

15. **CLONE/guide/language.md:3322 (report §11.2)**
    - Quote: "at a line being typed `C-c` abandons the line".
    - What is wrong: the report says it abandons the input. An input may span several lines.
    - Fix: "abandons the input being typed".

16. **CLONE/guide/language.md:3479**
    - Quote: "Started elsewhere, it takes the installation's package, and the program finds no `leaf`, which was uninstalled above."
    - What is wrong: this holds only for a reader who followed the uninstall step. A reader who ran `ern install leaf-1.2.0.tar.gz` and not the uninstall sees the program run.
    - Shown: after `ern uninstall leaf`, a run says `ern run: no module Leaf, which Words uses, on the load path`.
    - Fix: name the step it depends on.

17. **`ern run`'s refusal lacks the install hint**
    - What is wrong: `ern build`'s refusal ends with "leaf 1.2.0 is installed and not built; ern install builds it", but `ern run` and a node over the same installation say only "no module Leaf, which Words uses, on the load path". The report names only §11.5's and the shell's refusals, so this is a gap in the report and the code, not in the guides.
    - Fix: give §11.2's refusal the same ending, or say in §9.6 why it has none.

18. **The checkout's `ern install` refusal**
    - What is wrong: §9.6 does not say a checkout's `ern install` is refused, while CLONE/README.md says the checkout's bin/ern runs in place.
    - Shown: CLONE/bin/ern install answers "ern install: this ern runs from its checkout, which holds no package; make install PREFIX=dir installs one that does".
    - Fix: one sentence in §9.6, and one in the language guide's §9.6.

19. **`:browse Fs` writes a type the session cannot name**
    - What is wrong: `:browse Fs` writes a field's type as `kind : Kind`, a name that is not in scope at the prompt, where it is `Fs.Kind`. This follows the report's own text, so it is the report's matter, and no guide quotes it.
    - Fix: decide in §11.2 whether `:browse` writes types in the session's names.

#### Where the language made the work harder

- A hole takes only a name. Every value shown with `Io.show` or `Io.errorText` needed its own `let` before the string: four times in the eight programs I wrote, for example `let shown = Io.show(written); Io.println("server wrote: \{shown}")`.
- `if` as a statement needs `else Unit` and `let _ = ...; Unit` in its branch.

#### Kept from an earlier milestone after a later rule removed its reason

- Finding 1: "cuts nothing off" dates from before E.18's drop and reset.
- Finding 2: "only behind earlier writes" dates from before E.18's write rule.
- Finding 3: "only line breaks and spaces" dates from before puns.
- Finding 5: "There is no `logger`" dates from before `Io.log`.
- Finding 8: "`<>` joins two strings" explains the greet example as it stood before interpolation.
- Finding 4: "`fault` has every type" dates from before §5.2's refusal. It still holds in a branch.

The purge "price" sentences are gone from README and faq as they should be. I found nothing else of this kind.

#### Changes checked that still hold

- **Interpolation:**
  - A hole of each allowed type (Int, Path, Char, Float, Bool) writes its value.
  - A hole of any other type is refused, with a help that writes `Io.show`.
  - A raw string keeps `\{count}`.
- **Patterns and compare:**
  - `Some(=x)` is refused.
  - `Bytes` has no compare; tuples compare.
  - A parenthesized `as` pattern works.
- **`Io` and `Process`:**
  - `Io.errorText` writes "not found", "not listed" and "unreachable".
  - `Io.show` of a foreign value is as E.1 says (`"{ok,1}"`, `"<<230,151,165,230,156,172>>"`).
  - The `Process.run` fault trace matches language.md:1809–1812.
  - The deadlock report's form matches language.md:1402, checked on examples/lease_broker.ern.
- **The shell:**
  - `:doc` and `:browse` (types whole, members grouped).
  - `:type monitorRestarts`, `Code.running` and `Peer.spawn`, with their rule lines.
  - The `Code.running` refusal; the quit help; the hides-library refusal.
- **`ern test`:** the names `module Checks example 1`, a declaration's examples, and the abstract-value failure text.
- **`ern doc`:** `as` parameters, `_index.md`, and `--man` into `man3`, read with `man -M`.
- **`ern config` and the configuration directory:**
  - `ern config` writes `created a` on standard error.
  - The `--listen` refusal and the missing `--config-dir` refusal.
- **`Fs` and `Os`:**
  - `Fs.sync`.
  - `NotFound` for a missing path and for an empty one.
  - `Os.getEnv`.
- **`Tcp`:**
  - `acceptForever` on a closed listener answers `Left(Io.Closed)`.
  - A run that is no node is found by `pgrep -f` and ended by TERM.
- **Help text:** `ern --help` lists install and uninstall; why.md's color compare help.
- **Examples:** examples/upgrade/v2 runs.
- **The whole install flow of the language guide's §9.6:**
  - install, build, run and `:load` from the installation;
  - uninstall, and install from an archive;
  - the "mid" refusal text, which matches the guide exactly;
  - `kept: leaf 1.2.0; ern install builds them`, and `ern install` alone rebuilding;
  - a job started in `sub/examples` runs over the installation;
  - the installation's package.conf names leaf 1.2.0 with its sha256.

#### Changed report sentences no guide teaches

- §0 principle 4's three cases.
- §2.1: bidirectional controls, line and paragraph separators, `§` and a lone `#`.
- §3.1: a constructor's second positional field is refused, with its message.
- The help on a type's arity (Thin/Wide).
- §3.5/§4.2: a private type has no selectors, and its refusal.
- §4.2: a member namespace's `compare` and `negate` belong to the module.
- §4.5: a standard module's members are written with its prefix (`Float.compare`).
- §4.8: a member with type arguments of its own, and a call at a type the member's own does not fit.
- §4.9's new helps.
- §5.2: a call known never to return (finding 4).
- §5.10: the constructor pattern messages.
- §6.3: a fault in the mailbox is met only at `receive`, not at a sleep, a call or a load.
- §6.5: an adapted address's "f runs on".
- §8.6: a process runs on until ended, its calls answering `Left(Closed)`.
- §8.7: connections are kept through the flush (finding 6); the runtime draws the start number.
- §9.7 is now Unused.
- E.1: a foreign value written as `~0tp` writes it; text beyond Latin-1 written as its bytes.
- E.17: `Fs.open`, `readAt`, `statOpen`, `close`; an empty path answers `NotFound`.
- E.18:
  - the TLS key check, `not the certificate's key`;
  - the certificate read again every 2 minutes;
  - a socket's owner and a restart;
  - drop and reset (finding 1);
  - Linux buffer sizes;
  - `ipAddress`'s last-label rule;
  - a zero-byte write.
- E.21: memory leaves out a waiting message's binary; `live` includes `Os.run`'s process.
- E.23: `run` keeps an owning process; `workingDirectory` has no symlink segment; an empty `workingDirectory` answers `NotFound`.
- `Char.isAsciiLetter`.
- `Either` has no Ok/Error help.
- G.12: Uri's `percentDecode` and `percentEncode`.
- G.13: `Regex`, which language.md:573 only names.
- Markdown's `located` and `text`; Json's escapes.
- §11:
  - escapes;
  - `ern doc` refuses a `--doc-root` that is a file;
  - the table of parse-error helps;
  - the nearest-namespace help;
  - the `io.println` help.
- §11.6: a comment at a line's end is not counted; the result type's layout.
- `ern unpack`: it says a removed link, and the order of its refusals.
- §12: the restart frames; the form's version 4; interpolation's canonical form.

#### What I read and did not read

**Read:**
- The briefs U.md and common.md.
- The listings citations.txt, citations.err, terms.txt and unchecked.txt.
- The report's diff and the guides' diff whole; every sentence the guides' diff wrote.
- CLONE/guide/style.md, faq.md and CLONE/guide/README.md whole.
- CLONE/guide/language.md 60–247, 318–417, 470–510, 566–600, 660–800, 833–967, 1120–1127, 1490–1520, 1637–1990, 2058–2132, 2166–2173, 2449–2548, 2611–2635, 2636–2665, 2690–2913, 3157–3602.
- CLONE/guide/deployment.md 1–179, 325–439, 486–496.
- CLONE/guide/why.md 340–437.
- The report's §2.2, §2.5, §4.6, §5.2, §5.3, §8.4, §8.6, §8.7, §11.6, E.1, E.12, E.17, E.18, and toolchain line 622.

**Not read:**
- The rest of language.md, deployment.md and why.md.
- The tour, beyond its diff and lines 19, 345–354, 528–543 and 588; the tour test checks the tour's blocks.
- The log and the plan, by the brief.

**Not run:**
- why.md:304's figures from `make bench`, since running make is forbidden.
- Findings 6, 7 and 9, as each says.

**Processes:** every beam and shell I started has ended; `pgrep` shows none under the scratch directory. I killed one beam, pid 1080589, by its number. One `pgrep -f` pattern matched my own shell, and the TERM it sent ended only that shell. I edited nothing in the clone and wrote only under SCRATCH.

### Reader N, the newcomer: report on b650ea2d

The guide held up: every exercise I ran gave the answer §12 states, the README's two-node shell session ran as printed, and my program built, passed its tests and ran. I found four small defects, about twenty matters of clarity and twelve places where the language made the program harder.

Paths: `G` = `CLONE/guide/language.md`, `W` = `CLONE/guide/why.md`, `F` = `CLONE/guide/faq.md`, `R` = `CLONE/README.md`. Scratch: `scratch/N`.

#### Defects

1. **G:177 explains an operator the program above it does not use, and leaves unexplained the form it does use.**
   - Quote: "`fn(name) = ...` is a function written in place (§3.2), and `<>` joins two strings (§2.1)."
   - The program at G:159-169 holds no `<>`. Its line 167 is `Io.println("hello, \{name}")`, a hole, the first in the guide's teaching text, and the paragraph says nothing of it.
   - Shown by the text itself.
   - Fix: replace the `<>` clause with "`\{name}` writes the name into the string (§2.1)".

2. **G:2885 and G:3175 use `Io.log`, which the guide never names, and G:3537 denies there is a logger.**
   - Quote (G:3175): `Left(error) -> Io.log("cannot listen: " <> Io.errorText(error))`. Quote (G:3537): "There is no `logger`: a program writes to standard error with `Io.printlnError`".
   - `/usr/bin/grep -n "Io\.log" language.md why.md faq.md ../README.md` gives only those two code lines.
   - `:doc Io.log` in the shell prints "*Since 0.13.0.* Writes the string to standard error and a line feed after it … with the time first … A server writes its own lines with it".
   - Fix: one sentence at §8.8 saying what `Io.log` is, and G:3537 naming it beside `Io.printlnError`.

3. **`ern test` reports a doc example that does not compile with no position.**
   - My `txn/stock.ern` had `fn(after) = …` in a `///` example. `ern build --build-root build .` passed with status 0, and `ern test build/txn/stock.erc` printed:
     ```
     Txn.Stock.changed example 1: failed: `after` is a reserved word, and names nothing
     4 cases, 1 failed
     ```
   - Every other compile error I met had `file:line:column` and the source line; this one names neither, in an example of five lines.
   - Fix: give the example's error its file and line, as a module's error has.

4. **G:2068 says `ern doc` prints a name whole, and it prints a module's own types bare.**
   - Quote: "A diagnostic, a trace and `ern doc` print a name whole (report §4.2)."
   - `ern doc --source-root . --build-root build txn/store.ern` printed `Txn.Store.start(group : Address(Supervisor.GroupMsg), opening : Txn.Stock.Stock) : Address(Msg)` and `reply : Reply(Vote)`: `Msg` and `Vote` are bare, and the other module's `Txn.Stock.Stock` is whole.
   - The shell's `:doc Txn.Stock.changed` prints `Txn.Stock.Stock` whole for the same kind of name.
   - Fix: say in G:2068 that a page writes its own module's types bare, or print them whole.

#### Clarity

5. **R:13, R:16, R:18: the README opens on what Erlang lacks.**
   - Quotes: "It exists for two things Erlang does not quite give"; "A module is not held to two versions: … where Erlang kills those still running the oldest"; "and not, as in Erlang, a message that sits in the mailbox forever".
   - A reader from another language cannot weigh "held to two versions" before knowing what Ernest does. The second bullet is worded as a negation of Erlang's rule.
   - Fix: state each as what Ernest does first ("Every version of a module stays loaded while a process runs it"), with Erlang after.

6. **R:55 spends two sentences on Gleam's API, and shows an error for a program the README does not hold.**
   - Quote: "`process.receive(subject, 1000)` compiles wherever a subject is in hand, and panics at run time in a process given a subject that another process made with `process.new_subject()`."
   - The diagnostic for `other.ern` follows, and only its lines 4 to 6 are visible. This put me off: I know neither library.
   - Fix: show the six-line `other.ern` here and move the Gleam sentence to `why.md`, where it already stands (W:141).

7. **R:51: unexplained jargon.**
   - Quote: "no shared secret, no epmd, no mesh".
   - "epmd" appears nowhere else in what I read; F:107 and G:3553 say "port mapper".
   - Fix: "no port mapper".

8. **R:36-51: the session cannot be reproduced from the README, and uses three things it has not said.**
   - The counter's file name is never given; I inferred `counter.ern` from the session's output.
   - "answers the address in a `Right`, which `let far <-` binds" uses `Right` and `<-` unexplained.
   - The directories `a` and `foo` are made in the tour.
   - With G:2485-2496's four `ern config` lines and `ern run --config-dir foo`, the session ran exactly as printed (port 18713).
   - Fix: label the block `counter.ern`, and give the four `ern config` lines and the `ern run` beside the session.

9. **R:93 "Where it stands" tells too little to go on.**
   - Quote: "Young: the releases page names the latest, and until 1.0 a release may refuse a program the previous one accepted."
   - Nothing says what is known to be missing. F:113 links `docs/known_issues.md`; the README does not.
   - Fix: link the known issues here.

10. **G:124 (§1.1) names five untaught ideas in the paragraph after hello-world.**
    - Quote: "`<abstract>` for a value of an abstract type outside its module (§7.2), and a value of a foreign type as the *host* … writes its term, `{ok,1}` … says `needs a.show`, a requirement".
    - This was the first place I was lost.
    - Fix: keep `Io.debug` and `Io.show` to two sentences here and move the rest to §7.2, §7.3 and §8.5.

11. **G:275 (§2.2): the paragraph on the five contextual words is unreadable where it stands.**
    - Quote: "`compare`, `negate` and `show` stand after the dot of a requirement's member, `needs a.show`, `compare` and `negate` after the dot of a member's name, `fn Coin.compare`, and `compare` after `derives`."
    - Members, requirements and `derives` come in §2.5 and §7.3. `Coin` is a type found nowhere else in the guide.
    - Fix: "Five more words are reserved only in the forms §2.5 and §7.3 teach", and the detail there.

12. **G:573 (§2.9): I could not tell whether `Regex` can be used, or which libraries exist.**
    - Quote: "since report Appendix E.0's admission rule 2 makes a published specification a library's and no module's vocabulary, and report Appendix G lists the toolchain's own, any other being a package".
    - The guide names `Regex`, `Json`, `Proxy`, `Ets`, `Markdown` and `Ansi` in passing, and lists them nowhere.
    - In the shell, `:browse Regex` answers "no module Regex is in scope; :load Regex puts it in scope", and `:browse` alone does not list it.
    - Fix: a plain list of the toolchain's libraries with a line each, and "a program names one with no flag; the shell takes `:load`".

13. **Testing has no heading and is not in the contents.**
    - It is a bold paragraph inside G:2007 "§7.1 Modules and namespaces" (G:2076-2126), 1,822 words by `lengths.txt`, and so is documenting a module.
    - `Test.capture`, which `:browse Test` lists, is not in the guide. I wanted a way to hold or quiet the fault line of a process a test faults on purpose, and found none taught.
    - Fix: "§7.x Testing" as a section of its own, naming `Test.capture`.

14. **Words used before the text says what they are.** Fix for each: move the gloss to the first use.
    - G:157 "`Os.arguments` is a top-level binding", defined at G:277.
    - G:149 "faults there", defined at G:151.
    - G:955 "the callee may still be computing", defined at G:957 ("the callee, the process called").
    - G:1023-1034 `Process.run`, `Reason` and `fault`, taught in §5.2 and §6.3.
    - G:1507 `Process.current()`, its only mention, never said.
    - G:2058 "the source root", said at G:2062.
    - W:49 "under no `restarting`", said at W:137.

15. **"answers" for "returns" collides with the prelude's `answer`.**
    - Quote (G:841): "it answers the process's own address, as `self` does".
    - In §4, where `answer(reply, v)` is being taught, I first read this as a reply to an address.
    - Fix: "returns" for a function's result, at least through §4 and §5.

16. **"but" for "except" made me reread three sentences.**
    - G:1766 "The loss of a peer faults no process, but one waiting in `Address.callForever`".
    - G:1772 "the runtime's own frames left out but where the cause names a host error".
    - G:2817 "Every end tells the subscribers, … but the caller of the `Os.exit` that began it".
    - Fix: "except".

17. **G:841 and G:845 (§4.1): lost at the exception and at what an `Address(m)` "shows".**
    - Quotes: "The exception is a function that calls `self` and keeps the address to itself, which receives nothing where nothing fixes the address's message type and the address stands in neither the function's parameters nor its result"; "The `Address(m)` shows it, and a printed type marks nothing more."
    - Fix: an example of the exception (one function, its printed type), as the next sentence has for the rule.

18. **G:1507-1511 (§5.5): the three cases of whose `self()` a function sees.** I could not follow them without an example.
    - Fix: a three-row table (where applied, whose process).

19. **G:2478 (§8.1): the instruction is implicit.**
    - Quote: "Two nodes on one machine run here from one directory, a new one, since a node reads every compiled file under its program's root and refuses §7.1's `build/` beneath it".
    - I could not tell which directory to make or what to copy into it.
    - Fix: the three commands (`mkdir`, build `square.ern` there, `cd`).

20. **G:2663-2747 (§8.2): the first service on two nodes is a 75-line store.**
    - It carries a termination subscription, a file written and renamed, and a wait on a holder. G:2661 says the opening parts are "what a first service on two nodes needs".
    - Fix: lead with offer and find alone (about 20 lines), then grow it.

21. **G:3320 (§9.3): one sentence lists ten commands and breaks at `:set`.**
    - Quote: "`:set` sets the depth and length values are printed to, the rows that show what programs write, `:set rows`, and timing".
    - Fix: a list, a command a line, as `:help` prints.

22. **Another document's numbers stand in for an explanation.**
    - G:93 "principle 3"; G:573 "admission rule 2"; G:1513 "shape rule 8"; G:2074 "shape rule 6, a section 3 manual page".
    - G:11 says nothing of the report needs reading first.
    - Fix: say the rule in words; keep the citation in parentheses.

23. **The shell's `:processes` gives a count without what it counts.**
    - Run on my program: `Txn.Coordinator.start:19 receiving 10928 bytes`.
    - I read it as a process receiving 10,928 bytes. G:1379 says it is the memory the process holds.
    - Fix: `waits in receive, holds 10928 bytes`.

24. **A fault line cannot tell apart processes started at one site.**
    - `ern run build/main.erc` printed `the process of Txn.Store.start:21 faulted, restarted: a change of nothing` for one of three warehouses, all spawned by `start`.
    - G:1967 says "the fault line names the child's binding", which holds only where the spawn is written in the binding.
    - Fix: say so at G:1967.

25. **W:382: the argument answers a cost with a feature that does not exist.**
    - Quote: "The answer is a trace of a function's calls, `:trace f` at the shell's prompt, … it is designed and not yet built".
    - "The answer" has no question before it, and the paragraph does not say the `show` chain is a cost.
    - Fix: state the cost plainly, and what a reader does today.

26. **W:437: "the launch" is undefined.**
    - Quote: "it was written beside the toolchain, as the library `Http`, and moved out after the launch."
    - Nothing I read says what launch.
    - Fix: drop the clause or date it.

27. **F:107: "carrier" and "cookie" are unexplained.**
    - Quotes: "the node's own *carrier*, the host's distribution as a node runs it"; "The cookie a node's command line carries is no secret".
    - `terms.txt` counts "carrier" once in the guides and "cookie" twice.
    - Fix: drop "carrier"; say "Erlang's cookie" in half a sentence.

28. **"build" means two things (not shown: I had one build).**
    - R:121: "A clone is a development build, which connects only to nodes of the same build".
    - G:2453: "their builds may differ"; G:2867: "Nodes of different builds connect".
    - A reader running `bin/ern` from a clone, as R:125 allows, cannot tell which holds.
    - Fix: "the program's builds" in the guide, "build of `ern`" in the README.

29. **Smaller.**
    - R:69-76 lists six claims and W:3 says seven; "Little else" has no link.
    - F:17 and F:23 say "named in the acknowledgments" with no link; `ACKNOWLEDGMENTS.md` exists.
    - W:49 "The door" is a word the guides do not gloss.
    - §12's answer to §5.7(b) (G:3583) is prose with no program. I wrote one, and it printed `job 1: 1`, `job 2: 4`.
    - The guide first mentions a glossary at G:3601, its last section.

#### Where the language made the program harder

30. **A `let`-bound lambda inside a callback cannot use the callback's parameter with an operator or a field read.** The guide says nothing of it.
    - `ex/fd.ern`:
      ```
      fn total(sizes : List(Int)) : Int =
          List.foldLeft(sizes, 0, fn(sum, size) = {
              let add = fn(n) = n + size;
              add(sum)
          })
      ```
      ```
      fd.ern:3:27: the operand type of `+` is not determined
        | = help: annotate the parameter, `n : ...`
      ```
    - `sum + size` written directly in the callback compiles (`ex/fe.ern`), and so does the same `let` in a function whose parameter is annotated (`ex/ff.ern`).
    - In my coordinator, `part.store` on one line was accepted and `part.changes` in a `let ask = fn(reply) = …` on the next was refused: "the type whose field changes is read is not determined", with the help "annotate the parameter, `part : ...`".
    - The help gives a fix. The message is false to the reader, since `sizes : List(Int)` determines the type.
    - Fix: a sentence in §3.3, or resolve the lambda once the callback's parameter is known.

31. **A hole takes only a name or a field, so each formatted value costs a `let`.**
    - My `main.ern` binds `outcome`, `bolts` and `nuts` only to print them.
    - The guide does the same: G:1360 `let reasonText = Io.show(reason)`, G:1788, G:2384, G:2645.
    - Fix: a library `Io.show`-style helper will not do it; this is a form repeated at site after site, to be decided as language.

32. **"Ask every one, wait for all" is about forty lines by hand.**
    - `decide`, `votes`, `drained` and `first` in `txn/coordinator.ern` are a helper process per call, a private constructor, a counting loop, a restart monitor on each, a `demonitor` and a drain.
    - The guide writes the same shape three times (`gathered`, G:1031; `countAll`/`collect`, G:1597; G:2637).
    - Fix: a library function for it.

33. **`demonitor` leaves a told `Down` in the mailbox, and nothing catches a forgotten drain.**
    - Without `drained()`, a stale `Watched` would abort the next move. I found this by reasoning from G:1338, not from a message.

34. **Two senders have no order, so `Abort` had to become a call.**
    - As a `send` from the coordinator, it could arrive after the next move's `Prepare`, which a helper sends. G:1313 warned me; no tool would have.

35. **A `receive` is never checked for coverage, even in a loop that must take every case.**
    - Dropping `Voted(None)` from `votes` built with status 0. `ern test build/checks.erc` then gave `6 cases, 2 failed`, both `faulted: deadlock`.
    - The deadlock report did name the place: `1 process of Txn.Coordinator.start:19 waits in Txn.Coordinator.votes:77`.

36. **A deadlock report under `ern test` lists the leftovers of earlier tests.**
    - The same run listed `8 processes of Txn.Store.start:20 wait in Txn.Store.vault:25` and six more groups from earlier cases around the one line that mattered.
    - G:2116 says a test's processes outlive it. I found no way for a test to end what it started.

37. **A restart keeps the address and loses the state, so each stateful warehouse cost a second process.**
    - The vault in `txn/store.ern` is one more message type, a spawn, and a `callForever` at each start. G:1820 says to do so.

38. **No import and no alias.**
    - `checks.ern` writes `Txn.Coordinator.Committed` and `Txn.Coordinator.Aborted(…)` in every expectation.
    - `Io.show` prints the same path, so the program's own output and its journal read `1: Txn.Coordinator.Committed` unless a `text` function is written for each type.

39. **A test is named twice, and the formatter pushes a long-named test's body to column 18.**
    - Each test has a binding name nothing reads and a `name =` string.
    - `ern format` laid `faultAborts` out with `run = fn() = {` under `Test.Case(` and each tuple element on a line of its own.

40. **`after` is reserved and is the natural name for "the stock after the change".** I hit it twice. `or`, `as`, `when` and `then` are the same kind of word.

41. **Lexical errors come one a build.** The first build reported only the hole, the second only `after`, and the third two type errors.

#### Names I could not have predicted

| Name | The word I expected |
|---|---|
| `answer(reply, v)` | `reply` |
| `adapted(target, f)` | `Address.map` or `Address.wrap` |
| `restarting(limit, f)` | `restartable`, or `Supervisor.restart` |
| `fault("…")` | `panic` or `crash` |
| `Either`, `Left`, `Right` | `Result`, `Error`, `Ok` |
| `Down`, `Returned` | `Ended`, `Finished` |
| `demonitor` | `unmonitor` |
| `Process.run(f)` | `Process.await`; "run" does not say "in a new process, and wait" |
| `Process.live()` | `Process.all()` |
| `Address.call`, `Address.callForever` | bare `call`, as `send` and `answer` are bare |
| `Io.errorText` | `Io.describe` |
| `Io.printlnError` | `Io.eprintln` |
| `Io.debug` (returns its argument) | `Io.inspect` |
| `Io.log` | nothing told me it adds the time |
| `Map.update` (sees an `Optional`, stores for an absent key too) | `Map.upsert` or `Map.alter` |
| `Clock.alarm` | `Clock.after` or `Clock.timer` |
| `Tcp.give` | `Tcp.handOver` |
| `Supervisor.group`, `Supervisor.child` (functions that return the function to spawn) | `Supervisor.start`, `Supervisor.startChild` |
| `Test.faults`, `Test.until` | `Test.expectFault`, `Test.eventually` |
| `Code.running(f)` | `Code.processesOf` |

Guessed right at the first try: `Either.map`, `List.tryFold`, `List.all`, `Optional.isSome`, `List.reverse`, `Map.put`. Wanted and absent: `Optional.orElse`. `:browse Optional` shows five functions, and the error, `unknown name Optional.orElse`, offered nothing.

#### Things that look kept from an earlier state

I read no history, so these are candidates by their look.

- **G:3557 "§11. The design"**: 37 words that point at report §0 and `why.md`; a section whose content moved out.
- **G:203 "§1.4 A taste of the rest"**: 50 words, a pointer to the tour.
- **G:3537** "There is no `logger`: … `Io.printlnError`": reads as written before `Io.log` (since 0.13.0).
- **W:437**, the `ernest-http` sentence: history of where a library once stood.
- **G:575** "Two of its functions stand under its type `Address` … a third, `Io.show`, stands under `Io`": three prelude functions carry a module's name while fifteen are bare, with no reason given.

#### The program

- **Path**: `scratch/N/depot`
- **What it does**: a two-phase commit over warehouses.
  - A coordinator asks every warehouse of a move to prepare its part, all at once through helper processes, and commits where all vote yes, or aborts at each.
  - Warehouses are `Supervisor` children whose committed stock a vault process keeps.
  - A journal process records each step.
  - The fault on purpose is a change of nothing: it faults the warehouse as it prepares, the supervisor restarts it in place, the coordinator sees no vote and aborts, and the next move commits.
- **Lines and modules**: 462 lines in 6 modules.

  | Module | Lines |
  |---|---|
  | `Main` | 46 |
  | `Checks` | 86 |
  | `Txn.Coordinator` | 103 |
  | `Txn.Journal` | 35 |
  | `Txn.Stock` (abstract type) | 66 |
  | `Txn.Store` | 126 |

- **Built**: `ern build --build-root build .`, status 0; `ern format --check .`, status 0.
- **Tests**: `ern test build` printed `14 cases, 0 failed`, status 0 (13 tests and one doc example). It passed five runs in a row before formatting and one after.
- **Ran**: `ern run build/main.erc`, status 0. It printed the four moves (`Committed`, `Aborted("nut: 2 short")`, `Aborted("a warehouse did not vote")` with `ern run`'s fault report, `Committed`), the three stocks and eight journal lines.
- **Not tested**: the `InDoubt` path, a restart between a vote and the commit. I found no way to force it.

##### Every mistake, its message, and whether the help told the fix

1. `Left("\{item}: \{-now} short")`
   - Message: ``txn/stock.ern:36:24: `\{` needs a name, or a field of one, followed by `}` ``, help ``bind any other value first, `let ... = ...` ``.
   - The help told the fix.
2. `fn(after) = …`
   - Message: ``43:26: `after` is a reserved word, and names nothing``, no help.
   - The fix was plain.
3. The same `after` in a doc example.
   - The build passed. `ern test` printed ``Txn.Stock.changed example 1: failed: `after` is a reserved word, and names nothing``, with no position (finding 3).
4. `part.changes` in a `let`-bound lambda inside `List.forEach(parts, fn(part) = …)`.
   - Message: `44:66: the type whose field changes is read is not determined`, help ``annotate the parameter, `part : ...` ``.
   - The help told the fix, and not why the line above was accepted (finding 30).
5. `Optional.orElse(…)`
   - Message: `64:13: unknown name Optional.orElse`, no help.
   - I browsed `Optional` and wrote `first` over `Optional.withDefault`.
6. Six mistakes made on purpose in a copy, each with a clear message:
   - an unqualified `Committed`: `unknown constructor Committed`, help ``write `Txn.Coordinator.Committed` ``;
   - `receiving Msg` left off `decide`: `List.forEach needs a mailbox, and decide receives nothing`, help ``give decide its mailbox type, `receiving Msg` ``. It names `List.forEach` where the lambda's `monitorRestarts` is the cause;
   - `Txn.Stock.Change` inside `txn/`: `written longer than its shortest resolving form`, help ``write `Stock.Change` ``;
   - `Txn.Stock.Stock(Map.empty)` outside its module: `is the constructor of an abstract type and is not visible outside its module`;
   - a `match` clause removed: `is not exhaustive; missing #(None, Left(_))`;
   - a `receive` clause removed: built, then deadlocked (finding 35).

#### What I read and did not

- **Read whole**: `README.md`, `guide/language.md` (3,603 lines), `guide/why.md`, `guide/faq.md`, `listings/lengths.txt`, `listings/terms.txt`, and the two briefs.
- **Used**: `CLONE/bin/ern` `build`, `run`, `test`, `shell` (with `:type`, `:doc`, `:browse`, `:processes`, `:load`, `:help`), `doc`, `format`, `config`, `stop` and `--version`.
- **Exercises run**: §1.5, §2.11, §3.6, §4.8(c), §5.7(b), §6.7, §7.4(c) and §8.10; each matched §12. §4.8(a, b), §5.7(a) and §7.4(a, b) I answered by reading.
- **Did not read**: the report, the log, the plan, any proposal, the tour, the deployment and style guides, the examples, the library's or the toolchain's source, or any other reader's material. For five linked files I checked only that they exist.
- **Did not run**: any `make` target, the manual pages, or the guide's own programs beyond the exercises and the README's session.
- **Left behind**: the node `foo` I started (pid 1083137) was ended with `ern stop` and is gone; no process of mine is left; the clone's `git status` is clean. Scratch holds `depot/`, `ex/` (exercises and probes) and `nodes/` (the README's session).

### Reader L, the Erlang programmer: release review before 0.13.0, at b650ea2d

I did the whole tour at a terminal: chapters 1 to 8, in five tmux terminals, every input as printed. I also ran the deployment guide's §5, §6.3 and §8 sessions, the README's hello example and why.md's `mutual.ern`, plus some programs of my own. **Every output matched its page**, apart from the numbers the page calls the run's own (keys, `<address.N>`, utilizations, schedulers 24 against 8, which nodes the computes landed on, the bytes `:processes` shows) and the banner, which a clone prints as `Ernest 0.13.0-dev`. I found no false statement in the tour. The findings below are one defect and some clarity matters.

#### Defects

**1. deployment.md:311, an attach to a node that does not list you**
- Quote: "`ern shell: the peer b is unreachable` where no connection opens"
- What is wrong: the same line comes when the connection opens and the node refuses the shell's key. An operator reading §5 would go and check the network. The real move is to list the shell's node on the peer and run `ern reload`. The tour (README:607) has it right; deployment §5 does not.
- Shown: with `foo` running, `ern config --config-dir ops2 --peer-dir foo` and no reload on foo, then `ern shell --config-dir ops2 --attach foo`:
  - the shell printed `ern shell: the peer foo is unreachable`, status 1, after 0.68 s;
  - foo's stderr printed `a node with the key 75d2784d…602c was refused: no peer has its key`.
- Fix: "where no connection opens, or where b refuses the shell's key: b's standard error then says `was refused: no peer has its key`."

#### Clarity

**2. why.md:304, does a node pay for deadlock detection?**
- Quote: "Finding one costs a program at work the count behind it … A program run as a node … looks for no deadlock"
- What is wrong: this was the second question I asked and nothing answers it. A node, which never looks for a deadlock, pays the same count.
- Shown: `bench/spawns.ern` makes 200,000 `spawnMonitored(fn() = Unit, Ended)` calls, each with its `Down` received.
  - `ern run`: 1464 / 1514 / 1524 ms.
  - `ern run --config-dir solo` (no peers): 1529 / 1476 / 1493 ms.
  - The same loop compiled as Erlang (`hostspawn.erl`, `spawn_monitor`): 301 / 321 / 259 ms. That is about 5x, which agrees with the page's 6.7 against 1.2.
- Fix: one sentence saying a node pays the count too.

**3. why.md:248 and :294, the mutual-call deadlock demo** (I suspected a trick)
- Quote: "a `gen_server:call` gives up after five seconds with an exit that names the timeout and not the cause"
- What is wrong: the demo finds the deadlock because every call is `callForever`. The idiomatic call has a deadline, and then the program behaves exactly like the gen_server it is set against.
- Shown: in `timed.ern` each `callForever` became `Optional.withDefault(Address.call(…, 5000), -1)`. It printed `-1` after 5.2 s, status 0, and named no deadlock. The page's `mutual.erc` printed the page's fault.
- Fix: say that the look covers waits without a deadline (`receive` without `after`, `callForever`), and that a call with a deadline answers `None` as `gen_server:call` exits.

**4. language.md:1975 against :1979, a call to the faulted child while a sibling computes**
- Quotes: "a call to it answers `None` until every sibling has reached a wait" and "A call to the child that faulted, made after its fault, is answered by the group restarted whole"
- What is wrong: read quickly, the two contradict. The run shows the call answers `None` only at its own deadline, and a request that expired is still served later.
- Shown: `sup/busy.ern` runs OneForAll; `sales` computes for 3 s, `visits` faults:
  - `visits -1: None after 0 ms`
  - `visits 1, deadline 1000: None after 1001 ms`
  - `visits 1, deadline 5000: Some(2) after 1999 ms`
  - It is `Some(2)` and not `Some(1)` because the expired request was served too.
- Fix: "a call to it waits, and answers `None` where its deadline passes before every sibling has reached a wait; its request is still served."

**5. why.md:437, a sentence that is history and names a launch** (I could not show this one)
- Quote: "ernest-http's library is the exception: it was written beside the toolchain, as the library `Http`, and moved out after the launch."
- What is wrong: no other page I read mentions a launch, and the README says only "Young". A reader cannot tell whether the launch has happened.
- Fix: drop the sentence, or say what the launch is.

**6. why.md:382, an unbuilt command offered as the answer**
- Quote: "The answer is … `:trace f` … it is designed and not yet built"
- Shown: at the prompt, `:trace List.map` prints `no command :trace; :help lists them`.
- Why it matters: to a hurried reader, the debugging answer is a link to a proposal.
- Fix: state the cost as it is today, and drop the promise from the page.

**7. language.md:841, a sentence I tripped on**
- Quote: "The exception is a function that calls `self` and keeps the address to itself, which receives nothing where nothing fixes the address's message type and the address stands in neither the function's parameters nor its result"
- What is wrong: three conditions in one relative clause.
- Fix: split it into a short list of the three conditions.

**8. language.md:2478, a sentence I tripped on**
- Quote: "since a node reads every compiled file under its program's root and refuses §7.1's `build/` beneath it"
- What is wrong: it reads as if a node refuses a directory. It means the node refuses to start when a build of other namespaces lies under its root.
- Fix: "and refuses to start where §7.1's `build/` lies beneath that root".

**9. language.md:1766 and :2817, "but" meaning "except"**
- Quotes: "The loss of a peer faults no process, but one waiting in `Address.callForever`…" and "Every end tells the subscribers, … but the caller of the `Os.exit` that began it"
- What is wrong: I first read both as a contrast.
- Fix: "except".

**10. why.md:17, a sentence I tripped on**
- Quote: "`sys` is [*Where are `gen_server` and the supervisors?*], and the release [*Where are ETS…*]"
- What is wrong: it reads as "sys is a question".
- Fix: "for `sys` see …, for releases see …".

**11. tour/README.md:124, a sentence I tripped on**
- Quote: "`--peer-dir` lists one node in another's file by the name of its directory, its key and its address, read from the directory, `a` listed with none"
- What is wrong: "none" of what? It means no address.
- Fix: "`a` listed with no address".

**12. tour/README.md:545, a prompt `let` of a constant does not cross**
- Quote: "after `let below = 200000`, … answers `Left(Io.NotLoaded(…))`"
- What is wrong: `200000` is a constant by the guide's §2.2. Chapter 6 (tour:485) and the guide's §8.1 say a constant's binding crosses with the code, so I expected this one to cross. The guide's §8.1 and §9.3 do make prompt lets an exception, but the tour does not say "even a constant".
- Shown: my run printed the page's `Left(…)`, and foo printed `was not loaded: the binding $Session1.below has no value here`.
- Fix: "a `let` typed at the prompt, even of a constant, binds a name of the session's node".

#### Where writing Ernest was harder

- Small Ernest programs (`spawns.ern`, `busy.ern`, a variant of `mutual.ern`) compiled on the first try.
- One friction: a hole takes only a name, so `Io.show(add(…))` had to be bound to a `let` before the string. The guide's §2.1 states this.

#### Things kept from an earlier milestone

- **why.md:437**: the history of ernest-http above (finding 5).
- **deployment.md:178 and :313**: the version examples are `0.11.0`, `0.11.1` and `0.12.0`, in a guide shipped with 0.13.0. They are still correct, but dated.
- **language.md:3367 and :3424**: the package examples write `"ernest": "0.11.0"` as the least release.

#### Strays from the page, and whether the help gave the fix

The help gave the fix for these:

| What I typed | What the help said |
|---|---|
| `counter ! Counter.Inc(1)` | a send is written `send(address, message)` |
| a trailing `.` | nothing ends with `.` |
| `Address.call` without its timeout | "lacks `ms : Int`" |
| `fn double(X)` | "a value's name begins with a lowercase letter" |
| `case … of … end` | the `match` form |
| statements separated by `,` | statements are separated by `;` |
| a trailing `;` in a block | remove the trailing `;` |
| Erlang's placement of `after` | "`| after 1000 -> ...`" inside the braces |
| `foreign fn` naming `"erlang:system_info"` without arity | write it `module:function/1` |
| a value dropped from a statement | `let _ = ...` |
| `q()` | `:quit` ends the shell |
| `ern run counter.ern` | build it first |
| `--attach` without `--config-dir` | `--attach needs --config-dir` |
| a second `ern run` from one directory, a port already taken, `ern config` run again on a directory that exists | each line the deployment guide's §7 lists |

Partly or not:
- `Counter.inc(5)` (lowercase constructor): the help names `:browse Counter`, not `Inc`.
- `if` without `else`: the shell first waits for another line; an empty Enter then gives "`if` needs an `else`".
- `ern config --peer foo`: "not an option", with no hint of `--peer-dir`.
- `let far = Peer.spawn(…)` then `send(far, …)`: "expected Address(a), found Either(Io.Error, Address(…))", with no pointer to `<-` or `match`.
- The attach from a node foo does not list: finding 1.

#### The persona's answers

**Where I would close the page**
- In the FAQ, at "there is no tracing and no `observer`" (faq:47), read together with deployment:53 ("the host writes no crash dump"), "no links, no exit signals", "no shutdown timeout", and deployment:327 (a fleet moves to a new minor release whole, so there is no rolling upgrade).
- For a production OTP shop, that is the point where I stop. In the guide I would stop in §8.2, at its 2851 words; the section itself says its second half can wait.
- The tour itself never lost me.

**The first question the documents do not answer**
- How does an Ernest node talk to my existing Erlang or Elixir nodes? README:78 says only "a plain Erlang node cannot be a peer". The FAQ's "How does Ernest talk to Erlang" covers only the same node.
- The second unanswered question is finding 2.

**What Erlang cannot do, shown at the terminal**
- A send of the wrong type refused, and a receiving function refused in a process of another mailbox type (tour chapter 1).
- `Peer.spawn` and `Peer.compute` on a bare node that holds none of the code, the code crossing by hash (chapters 2, 6 and 7).
- More than two versions of a module, with old processes running on (`Counter$3`, chapters 4 and 5).
- The compiler refusing a new protocol to an old process (chapter 5).
- A spawn refused because its mailbox type is bound to its node (chapter 6).
- A foreign return checked at the crossing (my `: String` stray printed `does not match String: is 24`).
- A whole-program deadlock found, but only off a node (chapter 5).
- `Code.running(f)` finding processes by function and message-type hash, with a fix moved onto a bare node from an attached prompt (chapter 8).
- An address that survives a restart in place, and a service find that checks the protocol's hash.

**What only restates the host**
- Selective receive, `after`, order per sender, monitors, `kill`.
- `Address.call` and `callForever`, which are `gen_server:call` with a timeout and with `infinity`.
- The 45 to 75 s silence (`net_ticktime`) and the 1 MB send wait (`dist_buf_busy_limit`).
- TLS distribution with no epmd and no mesh. OTP does this through configuration, and why.md admits the wire is the host's.
- `Process.run` is `spawn_monitor` plus a receive; credit pacing is the program's own; the atom and module tables are the host's.
- `Ets`, bitstrings, `Os.run`, `Clock.alarm` and `Clock.cancel`, `Process.status`, and `Supervisor` with its strategies.

**What I suspected of being arranged**
- The deadlock demos run off a node and use `callForever` (finding 3).
- Every hot move runs on a counter under no `restarting`. why.md:49, tour:641 and deployment §6.3 say honestly that a supervised service takes new code only as a new process, but the common production case is the one not shown.
- "Code travels" holds for pure-Ernest code. A program's own Erlang helper must already be installed on the peer (deployment §4.1, §7). It is stated, but README:15 reads wider.
- The spawn cost applies to nodes as well (finding 2).

**What convinced me, and whether I would try it**
- Two tour chapters: chapter 2, a spawn onto a node with nothing installed; and chapter 8, a running counter on that node moved to new code from an attached prompt, its tally kept. Every line came back as printed.
- The compiler's answers to my Erlang habits also convinced me.
- I would try Ernest for a new, small distributed service. I would not port an OTP system to it: there is no cluster interop, no tracing, no crash dump, no rolling minor upgrade, and each Erlang library needs hand-written foreign declarations.

#### What I read and what I did not

**Read whole:** README.md, guide/why.md, tour/README.md (with the `tour/1` to `tour/8` files compared chapter by chapter), guide/faq.md, guide/language.md, guide/deployment.md, `listings/lengths.txt` and `listings/unchecked.txt`.
- Of the report, only `report/language.md` §8.6, which why.md:304 points to.
- I saw the top comment of `bin/ern` while checking the layout.

**Not read:** the rest of the report, the log, the plan, the code, the diffs, `site/projects.md`, the `examples/` sources (I copied `upgrade/` and `hello.ern` to run them), and no other reader's material.

**Unchecked blocks in my area:** guide/language.md:2485 and :2502 match what my tour produced. Five other blocks are fragments or examples marked "shown, not run": why.md:28, :41, :52, :178 and deployment:125.

Everything I ran is in `scratch/L` (`work/`, `deploy/`, `why/`, `bench/`, `sup/`, `stray/`). Every node, shell and the tmux server I started is stopped, I found no beam process of mine left, and the clone is unchanged (`git status` is clean).

### Reader M (the Gleam programmer): report on b650ea2d

**Defects**

1. **The help for a Gleam-style `match` gives the wrong fix.**
   - Place: the compiler's help, met on the first page a Gleam programmer writes.
   - What I wrote: clauses with no `|` between them, as Gleam's `case` has.
   - Run in a file:
     ```
     nobar.ern:4:9: the type name `None` cannot follow an expression
     4 |         None -> "none"
       | = help: a call is written `f(x)`, and statements are separated by `;`
     ```
   - With literal patterns (`0 -> ... / _ -> ...`) there is no help at all: `expected `}` instead of `_``. The prompt behaves the same (`match ... { Some(n) -> n  None -> 0 }`).
   - Fix: when this error falls inside a `match` or `receive`, the help should say "a `match`'s clauses are separated by `|`".

2. **why.md:139 says more about Gleam than Gleam's docs allow.**
   - Quote: "A bare `process.spawn` in Gleam answers a `Pid`, which takes no message: the child makes a `Subject` with `process.new_subject()` and sends it back to its parent before the parent can send to it."
   - gleam_erlang v1.3.0's own `Name` doc offers names to avoid exactly that: "without names subjects and pids would need to be passed up from the started process and then back down". With a bare spawn, the parent can `process.register(pid, name)` and send through `process.named_subject(name)` straight away.
   - Line 167 mentions names only for actors.
   - Fix: add "unless the parent registers it under a `Name`".

3. **An attach to a node that does not list the shell's key is told "unreachable".**
   - Place: tour line 607 states this, and deployment §5 *An attach that fails* says "`ern shell: the peer b is unreachable` where no connection opens".
   - Run: node `b` started, `ops2` listed in `b`'s file without `ern reload`, then `ern shell --config-dir ops2 --attach b`. It printed `ern shell: the peer b is unreachable` and exited with status 1 after 0.6 s.
   - Meanwhile `b` wrote `a node with the key 1d42… was refused: no peer has its key`. The shell's line hides the real cause, and forgetting the reload is exactly what a hurried reader does.
   - Fix: deployment §5 should name this case ("or where the node does not list this shell's key; its standard error says so"), or the shell's line should say "refused".

**Clarity**

4. **A Gleam-style lambda or body gets no help.** `spawn(fn() { Counter.count(0) })` and `export fn main() {` both give only `expected `=` instead of `{``. Fix: help "a function's body follows `=`: `fn() = ...`".

5. **The Gleam-style sort gets no help.** `List.sort([3, 1, 2], Int.compare)` gives `List.sort takes 1 argument, not 2`, with no word of `List.sortBy` or of the element type's `compare`. Fix: help "List.sort orders by the type's own compare; another order is List.sortBy with a key".

6. **The help for a wait leads the wrong way.**
   - I wrote a Gleam-style function that gathers replies in the caller's process. The help says `give squares its mailbox type, `receiving Done``, and then at `main`: `give main its mailbox type, `receiving Done``.
   - So it pushes a private message type up through every caller. It never names `Process.run`, which §4.5 *A library that waits* prescribes.
   - Fix: for a function that is not `main`, the help should add "or run the wait in a process of its own, `Process.run`".

7. **A callback annotated without `receiving e`:** the message itself is clear ("(a function that receives nothing and one that receives do not match)"), but there is no help line. Fix: help "write `receiving e` in the parameter's function type".

8. **Three more Gleam habits get no help:**
   - `"inc " <> rest` as a pattern gives `expected `->` instead of `<>``.
   - `p.0` gives `expected end of input instead of `.``.
   - `let assert Some(n) = ...` gives `expected `=` instead of the type name `Some``.

   Fix: one help line each. By contrast, `case`, `import`, `pub`, a missing `;` and `[first, ..rest]` all got good help.

9. **faq.md:13 shows Ernest's syntax as Gleam's.** Quote: "`fn`, the pipe `|>`, the update `Con(..x, f = v)` … follow it". Gleam writes `Con(..x, f: v)`. Fix: "the `..` update".

10. **why.md:437 uses an undefined term.** Quote: "moved out after the launch". No document I read defines "the launch". Fix: give the release.

11. **Sentences I could not parse on first reading:**
    - why.md:9: "its name with its module's a part of it"
    - why.md:17: "`sys` is [*Where are…*], and the release [*Where are…*]"
    - faq.md:9: "which being the language buys and a library cannot"
    - language.md:2058: "a library taken from an archive is a named package of its `package.conf`"
    - language.md:2110: "its type is `Test.Case(Reported)`, which nothing writes"

    Fix: rewrite each.

12. **"but" used for "except" made me stop and reread:**
    - language.md:1766: "The loss of a peer faults no process, but one waiting in `Address.callForever`"
    - language.md:2817: "but the caller of the `Os.exit`"
    - deployment.md:98: "but for a changed `listen` or key"
    - why.md:308: "but for two things"

    Fix: write "except".

13. **Too long for what they show:**
    - language.md §8.2 (2851 words): its "first service" example carries `Os.subscribeTermination`, keeping a file by write and rename, the wait for a holder's end, sync, the proxy, losses, sends and `Down`s that wait, order and builds.
    - §7.1 (1822 words): testing and doc examples are buried under "Modules and namespaces".
    - §4.5 (1499 words): pacing and fan-out with no program for fan-out.
    - why.md *Code travels* (930 words): three unchecked fragments and no program it runs itself; it sends the reader to the tour for proof.
    - faq *Where are `gen_server`…* (608 words).

    Fix: split §7.1's testing into its own section, and give §8.2 a first service without persistence.

14. **why.md:34 sets up a wrong expectation.** It says a binding "whose initializer is no constant has its value on the node that evaluated it alone", so a reader expects `let below = 200000`, a constant, to cross. At the prompt it does not: I ran it and got `Left(Io.NotLoaded("the binding $Session1.below has no value here"))`. Tour chapter 7 explains this; why.md does not. Fix: add "a `let` at the prompt is the session's node's alone".

15. **The guide says nothing to the Gleam reader it invites.** language.md:11 points only the Erlang reader to §10; every Gleam comparison lives in why.md and faq.md. Fix: one sentence at line 11 pointing Gleam readers to the FAQ's first question.

**Where I wrote Ernest: what the language made harder**

16. **A second order needs a type and a member.** A sort by name descending then age ascending took `type Descending = Descending(String)`, `fn Descending.compare`, and a tuple key. Gleam passes a comparator. Passing one to `List.sortBy` is refused: "a function of 2 arguments where one of 1 was expected". It ran correctly once written (`bo 3 / al 2 / al 9`).

17. **A debug print in a generic function needs `needs a.show`,** added to each signature between the print and the caller that knows the type (`Io.debug needs a.show, which firstOf does not declare`). Gleam's `io.debug` and `echo` work anywhere. why.md:382 admits this; `:trace` is not built.

18. **A function that waits for its own replies cannot wait in the caller's process.** It needs `Process.run` plus helper processes (§4.5's `gathered`). Gleam's `new_subject` waits in place.

19. **Every callback annotation carries `receiving e`** (item 7).

20. **`Address.call` takes its arguments in another order than `process.call`:** (address, make, ms) against Gleam's (subject, timeout, make). The message showed the signature, which was enough to fix it.

**Kept from an earlier milestone (candidates; I read no log to confirm)**

- why.md:437, the paragraph on ernest-http "written beside the toolchain, as the library `Http`": history that no 0.13 reader needs.
- The tour's `watch` and `WatchMsg` stay in tour/5–8 though nothing calls them after chapter 4 (tour:393 says they "change in nothing else").

**Gleam lines checked** against gleam_erlang v1.3.0, gleam_otp v1.3.0 and gleam_erlang's source:
- Correct: `process.receive(subject, 1000)`, which panics on a non-named subject it does not own; `process.new_subject()`; `process.spawn` returning `Pid`, with no function that sends to a `Pid`; `actor.new` returning a `Subject` to the parent; `actor.named`, `named_subject` and a `Name` that a failed process's successor takes over; `process.call` panicking on timeout and on the callee's exit; `Result`/`Ok`/`Error`, `Option`, `Nil`; labeled arguments, `use`, type aliases, `"inc " <> rest`, a language server, a JavaScript target, `gleam add`, `const` being inlined; actors supporting OTP's tracing and debugging; the two documented ways to another order (send's *Ordering*: "two different subjects … or … Erlang code").
- "On a named subject receives nothing" holds by the source; the docs say nothing on it.
- Not Gleam's: why.md:139 (item 2) and faq.md:13's `f = v` (item 9).

**Chapter by chapter**
- **README:** it shows the refused `other.ern` and a spawn on a bare node. The Gleam panic is asserted only; Gleam's docs confirm it, but no Gleam program is shown.
- **why.md:** it shows, with programs, the deadlock found, the foreign return checked (I ran it: `erlang:system_time/0 does not match String: is 1796473431933696381`), versions after a reload (reproduced, `Counter.Inc(1)` refused as stated), and the requirement's refusals. *Code travels* is asserted in fragments and shown only in the tour.
- **Mailbox in the type vs `Subject`:** on the page it buys one refusal Gleam leaves to a run-time panic, plus refusals for distribution, which I do not use. The page states its costs honestly (effect variables, `self()` first, `receiving e+`, a process for each waiting library); for me they outweigh the gain on one node.
- **Requirement:** convincing as "no user type classes", and why.md itself says it is a type class's constraint with a closed set and the member in the type's own module. That is honest, and the `hash` and `String.negate` refusals show the closed set.
- **Tour:** all eight chapters typed as printed. Every output matched, apart from what the page says is the run's own (keys, addresses, utilizations, line order) and the version string `0.13.0-dev`. The exercise answers in §2.11, §3.6, §6.7 and §8.10 match the compiler. The lease_broker deadlock line in §5.4 matches. Deployment §8 ran as printed, with statuses 0, 143 and 143, and the shell exited 0.

**What convinced me, and would I try it.** Two things convinced me, seen at my own terminal: the deadlock reported as a fault with a trace, and the check at the foreign boundary. The tour's spawn on a node holding none of the code is impressive, but I chose a language without distribution. I would try Ernest for a distributed worker pool. I would not try it for a single-node service: there is no package manager, no language server, no JavaScript target, and the effect variables and `needs a.show` cost me more than the mailbox type bought.

**What I read and did not; where I strayed from the page**
- Read whole: README, why.md, tour/README.md, faq.md, guide/language.md, guide/deployment.md, and both listings. Not read: the report, the log, the code, other readers' files.
- I used ports 28655 and 28656 instead of 8655 and 8656, so as not to collide with other readers.
- A stray `clear` I typed into the chapter 1 shell counted as an input; the session restarts at chapter 2, so later input numbers were unaffected.
- I did not run `make bench`, so why.md:304's timings are unchecked.
- The clone is unchanged. All nodes, shells and tmux are stopped; no `beam.smp` remains. Scratch files are in `scratch/M`.

### Reader C1: the front end, the formatter, the Emacs mode and the emitter, v0.12.0..b650ea2d

I found three defects you can show with a program, one hidden defect that no program reaches today, three help texts the report does not state, and five matters of clarity. Every command below ran from scratch/C1 with CLONE/bin/ern.

#### Defects

**1. A `+ import List` (or `+ open List`) after an operator gets the wrong help.**
- Place: src/toolchain/parser/ern_parser.erl:2240–2251, `named_help/2`.
- Quote: `none -> token_help(Expr, Token, Rest);` and `undefined -> token_help(Expr, Token, Rest);`
- What is wrong: `named_help` looks up the name through `last_operand(Expr)`, but it hands `token_help` the whole expression. `token_help`'s clause `token_help(#e_var{namespace = [], name = Name}, {typename, _, _}, _)` for `import`/`open` therefore never matches when the name is an operator's right operand. §11.5's row "the name `import` or `open` … before a type name" should give "there is no `import`". Instead the last row gives the call help.
- Shown:
  - `printf 'fn f() : Int = { let a = 1 + import List; a }\n' | ern format -` printed `-:1:37: the type name `List` cannot follow an expression … help: a call is written `f(x)`, and statements are separated by `;``.
  - `fn f() : Int = g(1) + open List` printed the same help.
  - For comparison, `let a = import List` printed `help: there is no `import`: a module is named where it is used, as `List.map``.
- No test holds this.
- Fix: `token_help(last_operand(Expr), Token, Rest)` in both branches.

**2. The `:` help after a named field's value, or after `..base`, tells the user to make the value a field.**
- Place: ern_parser.erl:1481–1487 (the `..` branch, `{constructor, Last}` with Last the last field's value or the base) and 1538–1541 (`named_construction`, `{constructor, Last}`).
- What is wrong: the place `constructor` is given to an expression that is not a constructor's argument. `after_expression_help({constructor, #e_var{…}}, [':'|_])` then writes `field_colon_help` with the value's name. The pattern side (`named_pattern` → `expect_after_items/1`) gives no help at the same spot, so the two sides disagree, and the report's row ("a `:` after a constructor's argument that is a name") does not cover a field's value.
- Shown:

  | Input | What it printed |
  |---|---|
  | `fn f(y : Int) : P = P(x = y : Int)` | `expected `,` or `)` instead of `:` … help: a field takes its value with `=`, `y = ...`` |
  | `P(..p : 1)` | `help: … `p = ...`` |
  | `P(..p, x = y : 1)` | `help: … `y = ...`` |
  | the pattern `match p { P(x = y : Int) -> y }` | `expected `,` or `)` instead of `:`` and no help |

- `a_field_colon_test` holds `P(a, b : 1)` and `Tally(made = 0, refused : 0)`, but not these cases.
- Fix: give the base and a named field's value a place of their own, for example `field_value`, that keeps the `=` row's "none" and takes no `:` field help, as the pattern side does.

**3. Three help texts the code writes and the report does not state.** §2.5 says only "is an error", and §11.5's table has no row that fits; its first-row rule implies no help at all.
- a. ern_lexer.erl:484, a malformed hole. `"x \{f(a)}"` printed ``\{` needs a name, or a field of one, followed by `}` … help: bind any other value first, `let ... = ...`; a raw string, between backticks, takes `\{` as written``. Neither the message nor the help is in the report.
- b. ern_lexer.erl:556–560, an unknown escape, whose help gained "; a raw string, between backticks, takes a backslash as written". `"x \q"` printed it. No report sentence gives any help for an unknown escape.
- c. ern_parser.erl:1869–1873, an interpolation in a pattern. `match a { "x \{a}" -> 1 | _ -> 0 }` printed `a string in a pattern holds no hole … help: bind the value and compare it in a guard`. Neither text is in the report.
- Fix: one sentence each in §2.5 / §11.5, or drop the helps.

**4. Hidden: `member_value` matches the module's name where it means the type's.** I could not show this with a program.
- Place: src/toolchain/emitter/ern_emitter.erl:2086–2095.
- Quote: `member_value({named, ['Int', _]}, Operator, …)` and `member_value({named, [TypeName, _]}, '<>', Context) -> operator_value('<>', [TypeName], Context);`
- What is wrong:
  - A member's qualified name is now `['Namespace', 'Type.member']`. The clause was rewritten from `[TypeName, '<>']` to `[TypeName, _]`, so it now matches any `<>` member in a one-segment namespace. It binds `TypeName` to the module, and `binop('<>', {tcon, [Module], []}, …)` would call `Module.Module.<>`.
  - The `['Int', _]` clauses likewise match any arithmetic member of any type declared in `int.ern`.
  - `member_applied` (line 2252) checks this correctly through `ern_canonical:member_of/1`. `supply_form` (line 1914) computes `member_of` too, then throws the type away.
- Why no program reaches it: only standard-library references are `{named, …}` (`ern_canonical:declaration_reference`, where `provided` is the standard library alone), and every standard-library `<>`/Int member is on its module's own type. A root module's own `Stack.<>` passed as a supply compiles to `fun '$2'/2` and runs correctly (`p4`: printed `[1, 2, 3]`).
- Fix: have `supply_form` pass `{TypeQualifiedName, Member}` from `member_of`, and match `{['Int'], '+'}` and `{[TypeName], '<>'}`.

#### Clarity

**5. Two copies of one table.** ern_docs.erl:123–127 and 141–145: `member_form/4` and `member_heading/3` each hold the same `case {Member, Texts} of {compare,…} / {negate,…} / {Operator,…}`. Fix: one `applied(Member, Texts)`.

**6. `Member` names two things in ern_docs.** At lines 52–62, 98–102 and 165–187 it is the pair `{TypeQualifiedName, Name} | none` from `doc_key`. Inside `doc_signature`'s `{_, Member}` and in `member_form` it is the member's own name. Fix: call the pair `Declared` (or `MemberOf`).

**7. `page_params/1` is named after one of its four users.** ern_docs.erl:152. The shell calls it at ern_shell.erl:2260, 2726, 3063 and 3109 (`:browse`, `:doc`, Shift-Tab) and binds the result as `Written`. Fix: rename it `written_params/1`.

**8. One result computed twice.** editors/emacs/ernest-mode.el:783–784: `((ernest--result-open) (+ (ernest--brace-base (ernest--result-open)) ernest-indent-offset))` scans back over the previous code line twice. Fix: bind the result once.

**9. A comment whose reason does not follow.** ern_parser.erl:538–539: "a field's type … is no list of types, so a type variable marked there is refused as a parameter's is." The "so" does not follow. The rule that decides is §4.7's "an `=` in an annotation outside a foreign declaration". Fix: cite that sentence instead.

#### Left over from an earlier naming

- The clause shapes in finding 4 (`{named, ['Int', _]}`, `{named, [TypeName, _]}`) come from the time a prelude member's name was `[Type, member]`. The member atom became `_`, and the pattern's meaning went with it.
- I found nothing else of this kind in the part.

#### New tests: would they fail without their change?

- **Shown by mutating a scratch copy and running ern_format_tests (59 tests):**
  - With the doc-example width taken out (`render(…, 0)`), `doc_example_width_test` fails.
  - With no pun rewrite, `long_pair_test`, `long_pair_comment_test`, `long_pair_keeps_the_tokens_test` and `long_pair_in_examples_test` fail. `long_pair_stays_test` checks the opposite case and passes either way, as it should.
  - With the result type never moving, 7 fail: `result_type_moves`, `_moves_unbroken`, `_lambda_and_foreign`, `_moves_whole`, `_moved_breaks`, `function_type_result` and `result_type_after_comment`. The tests that check the type staying put pass, as they should.
  - Emacs: without the `ernest--result-open` rule, `half_typed/result.ern` gives column 12 where 8 is wanted, and `half_typed/lambda_result.ern` gives 16 where 12 is wanted.
- **By reading:** `type_pass_crash_compiled_again_test` would fail without the `beam_types:join([])` clause, and it also checks that the host still crashes. `interpolation_program_test`, `parenthesized_pattern_test` and `docs_chunk_member_form_test` (the headings) would fail too. All four pass when run.
- **Changed behavior no test holds:**
  - `ern_compile:printed_apart/1` (lines 243–336). It works: the bare `compile:noenv_forms` on the crash module printed `Sub pass ssa_opt_type_continue` / `Function: '$2'/1`, and `ern_compile:compiled/2` printed nothing and returned `{ok,…}`. I did not show the path that prints on failure.
  - The cases in findings 1 and 2.

#### Checked and consistent with the report

- About 30 rows of §11.5's help table (`/=`, `/=<`, `++`, `;` after a clause, `!`, the closing `.`, `case`/`not`/`catch`/`try`/`return`, `andalso`, `div`, `end`, `%`, `-module`, `-import`, `import`, `|` and `..` in a list, `->`, `=` after an argument, a selection or a statement, `<-`).
- §11.6:
  - A result type stays up to exactly 100 columns and moves at 101.
  - The parameters break first, for a function's head, a lambda's and a `foreign fn`'s.
  - `needs` follows a moved result type.
  - The pun rewrite leaves a path alone and keeps a comment inside the pair, and its output formats to itself unchanged.
- §11.4: member pages are headed as the report says.
- §5.10: a parenthesized `or` pattern is refused with its help.
- Field marks are refused per §4.7.
- Re-indenting 95 sources (36081 lines) with the Emacs mode moved 0 lines.
- Test runs:

  | Test module | Result |
  |---|---|
  | ern_lexer_tests | 49 pass |
  | ern_format_tests | 59 pass |
  | ern_pretty_tests | 8 pass |
  | ern_parser_tests | 192 pass, 1 fails for my scratch directory's relative paths, not a defect |
  | Emacs half_typed | passes |

#### Where I wrote Ernest

Only small probes. Nothing in the language made the work harder.

#### What I read and what I did not

- **Read:**
  - The briefs, my part's lines of the listings (none of my part is in clones.txt or slowest.txt), the diff, and CLONE/docs/code_style.md.
  - Report §2.1–2.6, §4.7, §11.4–11.6 (the brief's "§11.4's ern format" is §11.6) and Appendix A.
  - ern_lexer.erl whole, ern_format.erl whole and ern_docs.erl whole.
  - ern_parser.erl lines 1–130, 340–560, 630–760, 1020–1180, 1236–1470, 1617–1660, 1856–2035 and 2138–2454.
  - The ern_ast diff; ern_pretty.erl 1–305; ern_compile.erl 20–40 and 210–345.
  - In ern_emitter: `supply_form`, `member_value`, `operator_value`, `binop('<>')` and `member_applied`. In ern_canonical: `member_reference`, `member_qualified`, `member_of` and `printed`.
  - ernest-mode.el 100–124 and 275–575, plus every hunk of its diff.
  - The text of the new emitter tests and of four new parser tests.
- **Not read:**
  - The parser's declarations (130–340), types (760–1020) and bit segments (2035–2138).
  - ern_pretty after line 305; the rest of ern_emitter; ern_descriptor beyond its one-line comment change.
  - Most new parser and lexer test bodies.
  - The Emacs tests other than half_typed and reindent.
- **Not run:** the full ern_emitter_tests (I ran only those four tests).
- **Processes:** none of mine are left running. The two beam processes still on the machine belong to scratch/S and scratch/E3, and I left them alone.

### Reader C2: the checker, v0.12.0..b650ea2d

I read and ran only the clone. I edited nothing, ran no make target and started no agent. None of my processes is still running; the one beam that is running belongs to C4b. My programs are in scratch/C2: the harness is c2h.erl with h.sh, and the build cases are p5 and p6.

#### Defects

1. **A private module function is taken for a member.**
   - Place: src/toolchain/checker/ern_typecheck.erl:8500-8510, `is_member_name/3`.
   - Quote: `IsValue = is_map_key(Namespace ++ [Name], Globals) orelse (Namespace =:= OwnNamespace andalso is_map_key(Name, LocalValues))`
   - What is wrong: `IsValue` counts only exported values. Take a private `compare` in main/stack.ern beside `export fn Stack.compare` in main.ern. Then `Main.Stack.compare(...)` in another module is refused as a member, with a help that points the user away from the function. §4.2 (language.md 453-461) says the qualified name is the module's `compare` "whether or not `Stack` has the member". With the member removed, the same call gets the correct refusal, "Main.Stack.compare is a function Main.Stack keeps private", with the help "`export fn compare` in Main.Stack exports it". No test holds this case.
   - Shown: scratch p5, `ern build .`:
     ```
     user.ern:1:36: `Main.Stack.compare` names a member, which an expression reaches through `compare`
       | = help: write `compare(..., ...)`
     ```
   - Fix: count the module's private values in `IsValue` (the keys of `Env#env.private_values` for a foreign namespace).

2. **A constructor at the end of a pipe gets the wrong wording.**
   - Place: the §5.2 message built by `never_returns/4` and `placed/3`, against toolchain.md:611.
   - Quote (report): "for a constructor's argument, a field's value or a base `so Some is never made`".
   - What is wrong: under §5.7, `0 |> tick |> Some` is `Some(tick(0))`, so `tick(0)` is a constructor's argument. The checker says "so Some is never called" for the pipe and "so Some is never made" for the direct form.
   - Shown (c2h, t14.ern):
     ```
     fn f() = 0 |> tick |> Some    ->  `tick(0)` never returns, so Some is never called
     fn f() = Some(0 |> tick)      ->  `tick(0)` never returns, so Some is never made
     ```
   - Fix: when the callee at a pipe's head is a constructor, use the constructor's place.

3. **The left operand of `<>` keeps a help the report does not state.**
   - Place: ern_typecheck.erl:7343-7356, `same_operands/6`.
   - Quote: `{'<>', [?INT, ?STRING], _} -> {help, Text, "`Int.toString` makes the Int a String"}`, under the comment "report §4.8: a number joined to a string is made a string first".
   - What is wrong: no sentence of the report states this help (no "makes the" in report/), and §4.8 says nothing of the kind. These two clauses date from v0.12.0 (line 6437 there) and were kept beside the new §11.5 `to_string_help/4` (toolchain.md:596). The result is two texts for one mistake, depending on its side, and no help at all for a left operand of any other type that has a `toString` (`Uri.Reference`). Nothing broke, so they stayed.
   - Shown (t10.ern):
     ```
     "a" <> n  ->  help "write `Int.toString(n)`"
     n <> "a"  ->  help "`Int.toString` makes the Int a String"
     x <> "a"  ->  help "`Float.toString` makes the Float a String"
     ```
   - Fix: either the report gains a sentence for the left operand, or the two clauses go and `to_string_help` serves both sides.

4. **For a request whose only field is its reply, the help contradicts the guide.** This is for the report.
   - Place: `reply_lacking/6`, against toolchain.md:619 ("and `reply` added last for a positional field").
   - Quote: help "write `fn(reply) = Get(reply)`".
   - What is wrong: the code follows §11.5, but guide/style.md:72 says such a request "is passed to `Address.call` bare, `Address.call(counter, Get, ms)`". That form checks. The help writes the longer form.
   - Shown (t14.ern):
     ```
     Address.call(a, Get(), 100)  ->  Get takes 1 argument, not 0 / help "write `fn(reply) = Get(reply)`"
     Address.call(a, Get, 100)    ->  no refusal of the call
     ```
   - Fix: §11.5 and the code write ``write `Get` `` where the `Reply` is the constructor's only field.

#### Clarity

5. **A name the glossary refuses, and a second writer of help text.**
   - Place: ern_typecheck.erl:6303-6327, `argument_text/1`.
   - Quote: `argument_text(#e_literal{kind = char, value = Value}) -> ...`
   - What is wrong: code_style.md's glossary says "HelpText: ... `ern_ast:help_text/1` ... Not `argument_text`." This is a second writer beside `ern_ast:help_text/1`. It adds literals of every kind, `[]`, nullary constructors and negation, so the two can drift apart.
   - Shown (t11.ern): `tick(0x10)` is written `tick(16)` and `1.0e3` is written `1000.0`. That output is correct, but it comes from this second writer.
   - Fix: fold its clauses into `ern_ast:help_text/1` and call that.

6. **The new key does nothing the old one did not.**
   - Place: ern_typecheck.erl:498-510, `declared_twice/2` with `declared_key/3`.
   - Quote: `declared_key(value, {MemberOf, Name}, Env) -> value_qualified_name(Env, MemberOf, Name);`
   - What is wrong: the comment says this makes `fn Int.compare` and `fn compare` two names. The old key `{MemberOf, Name}` already set `{'Int', compare}` apart from `{undefined, compare}`, and `ern_canonical:qualified/3` is injective, so the new key draws no new distinction. The extra `Env` argument looks like what is left of the removed `declaring` field.
   - Fix: go back to keying on `{Kind, Key}` with `declared_twice/1`.

7. **The group graph is built twice.**
   - Place: ern_typecheck.erl:1346-1380 (`named_groups/2`, `named_nodes/1`) against 1145 ff. (`check_recursive_groups/2`, `named_in/2`).
   - What is wrong: the help repeats the declared list, vertices, edges and `digraph_utils:cyclic_strong_components`, and the walk over annotations. The groups the help names must be the groups the check refuses, and nothing enforces that.
   - Fix: one helper that returns the groups, which both use.

8. **The rule "a result variable that stands nowhere else" is written twice.**
   - Place: ern_bound.erl:292-310 (`declared_running/5`, `Elsewhere` over `[Effect | Params]`) and ern_typecheck.erl:6113-6133 (`never_returning/3`).
   - What is wrong: §5.2 and E.28 state it once, in one phrase. The two copies must agree.
   - Fix: one exported helper.

9. **The §9.6 table repeats each type's name.**
   - Place: ern_prelude.erl:608-635 (listings/clones.txt, 173 tokens).
   - Quote: `{['Int', 'Int.compare'], "(Int, Int) -> Ordering", none, module}`
   - What is wrong: every row writes the type twice, by hand. `ern_canonical:member_qualified/2` already builds that name.
   - Fix: rows of `{Type, Member, Text}`, with the name built by `member_qualified/2`.

10. **A scope is restored by hand at six sites.**
    - Place: ern_typecheck.erl 4474, 5536, 5755, 5921, 7561 and 8267.
    - What is wrong: each site restores `locals`, `generalized` and `local_fn_params` on its own. The copies must agree, and the new `generalized` field had to be added to each one.
    - Fix: one `restore_scope(Outer, Inner)` helper.

11. **A clause nothing reaches and no test holds.**
    - Place: ern_typecheck.erl:3962, `to_string/2`.
    - Quote: `to_string(Name, #env{namespace = [Name], local_values = #{toString := QualifiedName}} = Env)`
    - What is wrong: a module's own type in a hole calls its own `toString`. No library source reaches this clause, since no module interpolates its own type, and no test holds it. In such a module, `fn toString(n : Int) : String = "\{n}"` would call itself. I could not show the loop, because a user program cannot be the module `Int`.
    - Fix: drop the clause, or hold it with a test.

12. **Two works share one name, and one value has two names.**
    - Place: `mismatch_help/4` (ern_typecheck.erl:6965, an effect's mismatch) and `mismatch_help/5` (9340, unification).
    - What is wrong: one name covers two different works. Separately, the same value is called `Printing` in `mismatch_help/5` and `TypeState` in `effect_help/3`.
    - Fix: rename `mismatch_help/4` to `effect_mismatch_help/4`, and use one name for the printing state.

13. **Minor.**
    - ern_bound.erl, `declared_running/5`: the `Why =:= none orelse fail(...)` precondition spans five lines, where code_style.md asks for one line. Older code does the same.
    - `member_of_type/2` evaluates `session_name(types, ...)` even when `LocalTypes` already answers.
    - The second clone in clones.txt, ern_typecheck_tests.erl:5853-5900 (`leaf_placement_test`), is a table of cases. I leave it as it is.

#### Tests

- **Would fail without their change:** the new tests I read assert text that did not exist at v0.12.0, or a program the old checker refused, so taking their change out would fail them. I judged this by reading; I could not remove code from the clone to confirm it.
  - ern_typecheck_tests: `a_call_that_never_returns_*` (8563-9021), the hole tests, the group-help tests, `names_that_begin_test`, `a_call_short_of_arguments_test`, `code_running_result_variable_test`, `a_lowercase_module_test`.
  - ern_canonical_tests: `member_qualified_name_test`, `foreign_member_beside_module_value_test`, `interpolation_is_its_chain_test`.
  - ern_prelude_tests: `call_pages_test`.
  - ern_cli_tests: `build_helps_of_other_modules_test`, for the private foreign, derived and type member helps.
- **Changed behavior that no test holds:**
  - the private-value case of `is_member_name/3` (finding 1, which is wrong);
  - `to_string/2`'s own-module clause (finding 11);
  - `declared_key/3`, whose change does nothing to hold (finding 6);
  - the left-operand `<>` help for a type that is neither `Int` nor `Float` (finding 3).

#### Kept for an earlier reason

- The `<>` `Int` and `Float` clauses (finding 3).
- `declared_key/3`'s `Env` argument (finding 6).
- The things that went with the old member names (`declaring`, `without_shadowed/2`, `builtin_operators/2`, `is_unprefixed_member/2`, `ern_prelude:is_member/1`) are gone: a grep of src/ finds no leftover use.

#### Ernest-writing difficulties

None. I wrote only small test programs.

#### Read and not read

- **Read:**
  - the whole of diffs/c2_checker.diff, and each changed function whole in ern_typecheck, ern_canonical, ern_bound, ern_prelude, ern_types and ern_interface, with the callers inside the checker;
  - listings sizes.txt, clones.txt and slowest.txt (no checker test is among the slowest);
  - CLONE/docs/code_style.md;
  - report §2.5, §3.9 (310-314), §4.2, §4.5, §4.6, §4.8, §5.2, §5.6, §5.7 (as Appendix H cites it), the §9 introduction, §9.6, toolchain.md §11.5 (568-647), Appendix H's "What is hashed" and "References", and library.md E.28;
  - guide/style.md line 72, a single line outside the brief that I read because a help contradicted it.
- **Not read:**
  - each of the roughly 1,558 added test lines one by one (I read the groups listed above);
  - the callers outside the checker of `member_of`, `qualified` and `is_type_module` (emitter, shell, build) beyond a grep;
  - `ern_types:format_params/3`'s callers beyond the diff.
- **Not done:** I did not confirm by removing code that each test fails without its change, since the clone may not be edited.

### Reader C4a

Reader C4a: the runtime but its sockets, files, host programs and helper, b650ea2d against v0.12.0

I found no behavior that differs from the report's sentence. Defect 1 is a regression test that cannot fail. Defect 2 breaks a rule of code_style.md. Defect 3 is a possible lost line of input that I could not show. The rest are matters of clarity, mostly in the new restart-ask code.

#### Defects

1. **A regression test that cannot fail.**
   - Place: src/runtime/test/ern_peer_tests.erl:322-338, `program_lives_in_each_run_test`, which says "A regression test, written after the fix".
   - Wrong: it checks `is_program_live()` only before a run, inside it, and after `run_main` returns. At each of those moments the old `is_launched/0` gives the same answer, because after a run `launch_reaper()` is already `none`. The change itself is not held by any test. That change is the `{program_ended}` row that `ended_program/2` writes (ern_rt.erl:2501), which makes `is_program_live/0` false from the end's start until the reaper stops (7167), and `ended_program/0` answering `{program_ended, Ref}` so that `asked_of_run/1` returns `none` during the flush (2540, 7088).
   - Shown: `erl -pa <build ebins> -eval 'ok = ern_rt:run_main(fun() -> ok end, <<"main">>, ern_helpers:quiet()), R = ern_rt:launch_reaper(), ...'` printed `reaper none alive false live false`.
   - Fix: test inside the end's window, for example from a `flush` option as `faulted_at_the_end/1` does: `is_program_live()` is false there, and `asked_of_run({offered, ...})` answers `none` without waiting.

2. **A regular expression in the runtime.**
   - Place: src/runtime/ern_io.erl:93, new in this diff: `re:replace(Text, <<"[ \t\r\v\f]*\n[ \t\r\v\f\n]*">>, <<" ">>, [global, {return, binary}])`.
   - Wrong: docs/code_style.md:63 says "No regular expression answers a fixed question in the runtime." It is now the only `re:` call under src/runtime.
   - Shown: `/usr/bin/grep -rn 're:replace\|re:run\|re:split\|re:compile' src/runtime/*.erl` gives only `ern_io.erl:93`. Its behavior agrees with E.1: `folded(<<"a \r\n\n  b">>)` gave `<<"a b">>`, and `folded(<<"a\r b">>)` gave `<<"a\r b">>`.
   - Fix: `binary:split(Text, <<"\n">>, [global])`, trim the ASCII white space at each join, drop the empty middle parts, and join with `<<" ">>`.

3. **A read made by a delivery may not be dropped when the delivery ends (not shown).**
   - Place: ern_rt.erl:4596-4601 (`is_left/1`) and 4797-4806 (`watched_input/2`), which watch `reply_process(Reply)`.
   - Wrong: for a process of the runtime's own that acts for another, `Reply`'s process is the recipient (`current()`), not the process that waits. If a wrap's delivery calls `Io.readLine` and is then ended (for example by its recipient's restart, which cancels its deliveries), standard input still sees a live caller. It reads the next line and answers it to a dead alias, so the line is lost. §12.1 says such a read "is dropped, and what it would have taken is the next read's".
   - I did not build a program that shows it, because it needs a wrap that reads standard input.
   - Fix: watch the alias's own process, the pid the monitor was made from, as well as the recipient. Or state in §12.1 that a delivery's read is its recipient's.

#### Clarity

4. **One value under two names.**
   - Place: `waited_answer/3` (ern_rt.erl:965) and `computed_answer/2` (1464) return the atom `'$ern_restart'` for a restart asked. `forever_answer/2` (1227), `until_ended/2` (1167) and `finisher_ended/1` (1200) return `restart` for the same thing. `call/4`, `call_timed/3` and `compute/4` then match `'$ern_restart' -> restart_asked()`, and the others match `restart -> ...`.
   - Fix: return `restart` from every wait.

5. **`until_answered/4` could be shorter.**
   - Place: ern_rt.erl:1061 `throw:'$ern_restart' when Taking -> restart`, then 1070-1071 `restart when Taking -> left(Callee, Reply, is_opened(Callee)); restart -> restart_asked()`.
   - The guard on the catch and the two clauses do one thing, since `left(_, _, false)` is already `restart_asked()`.
   - Fix: catch unguarded, and use one clause, `restart -> left(Callee, Reply, Taking andalso is_opened(Callee))`.

6. **New names that collide with existing functions in the same module.**
   - `taken/0` (6763) counts a restart's priority message. `taken/1` (5852) marks a termination's word, and `taken/2` (3039) joins captured bytes.
   - `unasked/0` (6484) drops standing restart asks. `unasked/2` (3425) hands a `Test.faults` trace to the launch.
   - Shown: `/usr/bin/grep -n` finds all of them at the lines given.
   - Fix: rename to say the work, for example `ask_taken/0` and `asks_dropped/0`.

7. **"Asked" names two things, and the ask has no glossary entry.**
   - Place: docs/code_style.md:160 defines **Asked** as §8.7's two restart frames across nodes. The new local protocol uses the same word for the supervisor's ask (§6.9, E.22): `asked_before/0`, `asked/2`, `restart_asked/0`, and the alias variable `Asked` in `{Reply, restart, Asked, Number}`. `#restartable{asks, taken}`, the priority message and the ask's number are in no glossary entry, though the tests and ern_supervisor_tests use them.
   - Fix: add a glossary entry **Ask** for E.22's ask, and rename the functions to it, for example `ask_before/0` and `is_ask_current/2`.

8. **`restart_now/0` and `restart_asked/0` (6490, 6499) do not say how they differ.**
   - One counts the priority message it took. The other counts nothing, because the restart's `emptied(outer)` counts it later. (`restart_taken/1` at 6669 means something else again: asking the system processes to take a restart.)
   - Fix: names that say it, for example `restart_counted/0` and `restart_by_reference/0`. Rename `restart_taken/1` to `new_run_told/1`.

9. **`watched_input/2` (4797) and `input_watched/3` (4808) are an anagram pair** whose names do not tell them apart.
   - Fix: rename `input_watched/3` to `first_arrival/3`.

10. **`finisher_ended/1` returns a host term under a tag that elsewhere holds a Reason.**
    - Place: ern_rt.erl:1197 returns `{ended, normal}`, a host exit term. `until_ended/2` (1162) returns `{ended, reason(...)}`, a §9.3 Reason, and callers match `{ended, 'ProgramEnd'}`.
    - Fix: return `{ended, 'Returned'}`.

11. **`killing/2` finds an open file by its row's site text.**
    - Place: ern_rt.erl:1754 `[#process_row{site = ?OPEN_FILE_SITE}] -> exit(Pid, How)`, with `?OPEN_FILE_SITE = <<"Fs.open">>` at 188. A displayed text decides how the kill is carried out.
    - It holds today, because a program's site always carries a line.
    - Fix: mark open files in `?HELD`, for example `{opened, Pid}` with a kind, and test that mark.

12. **`fresh_unit/1` works around `beside/4`'s accumulator.**
    - Place: ern_code.erl:1033-1036 `beside(Namespace, fun(_, Encoded) -> {false, Encoded} end, none, 2)`. `beside/4` threads `Encoded` (1056-1080) only so that `made_beside/3` can encode the load's record once, so `fresh_unit/1` has to pass a test that never matches and a dummy accumulator.
    - Fix: let `beside` take a `fun((module()) -> boolean())`, and keep the memoized encoding inside `made_beside`'s own walk.

13. **Tests match `#restartable{}`'s tuple layout by hand.**
    - Place: ern_rt_tests.erl:4824 `{_, {restartable, _, _, Asks, Taken}} = erlang:process_info(Pid, {dictionary, '$ern_start'})`, and again at 4950 and 5074. A field added to the record breaks four tests with a badmatch.
    - Fix: put the record in a header, or export a test accessor.

14. **A leftover in `call_timed/3`.**
    - Place: ern_rt.erl:943 `'None' -> {'Left', 'Timeout'}` also takes `waited_answer/3`'s `{Reply, restarted, _} -> closed(), 'None'` (961), a callee's restart. An open file runs no restarting function and never sends that, so in `call_timed` this `'None'` stands for two things, one of them unreachable.
    - Fix: say so in a comment, or give `call_timed` its own wait without that clause.

Things kept from an earlier milestone: only 14 above. The old `watched/1` and `noted_call/4` helpers are gone and their four-line preamble is repeated at each call. That repetition is deliberate: call/4's comment explains the host's receive marker, and I checked with `beam_disasm` that every wait (`waited_answer`, `forever_answer`, `until_ended`, `finisher_ended`, `computed_answer`, `sleep_until`) uses `recv_marker_use`.

#### Changed behaviors held by no test

- stty's words over several lines folded onto one (ern_tty.erl:477). Both tests use one-line words. My run with a fake stty that writes two lines gave `{refused,{'Left',{'Other',<<"the terminal's mode could not be set: stty: first line second line">>}}}`, which is correct.
- `computed_trace/2`'s join of the compute's line with a run it continues (E.21). No test was found: ern_peer_tests:595 checks the trace's start only.
- The program's end window: see defect 1.

#### Changed behaviors checked against the report (no difference found)

- E.1 foreign values, by `foreign_show.ern` run with `CLONE/bin/ern`. It printed `'a\u{202E}b'`, `{<<"x\ny">>,[1,2,3],113}`, `<<"tab\there\\">>` and `<<255,0>>`.
- E.1 `Io.log`, by `logstamp.ern` run with stderr to a file. The file held `2026-12-05T12:28:52.647Z outside`, and the captured line was `inside` with no stamp.
- §6.3 (a fault is met only at a `receive`): no wait in ern_rt takes `'$ern_fault'` any more.
- §6.9 and E.15 (a restart reaches a `receive`, a sleep, a call and a load): read against `ask_restart/1`, `asked_before/0`, `asked/2` and `emptied/1`. The order of the priority send, the count and the reference send holds in the cases I traced: a wait noted before or after the asker's read, an inner restart, a return, and an ask that arrives after the function it named has returned.
- `host_term` as `~0tp`: `<<"a\nb">>` gives `<<\"a\\nb\">>`.
- `ern_show:controls/2` matches `ern_literal:escape/2` but keeps the backslash.
- `String.lines`'s `line_parts/1` agrees with the grapheme rule.
- E.1's fold: a trailing line feed becomes a trailing space (`folded(<<"address in use\n">>)` gives `<<"address in use ">>`), as the sentence reads.

#### New tests: would each fail without its change?

- **Yes, by reading:** `fault_met_at_a_receive_alone`, `restart_reaches_every_wait`, `restart_empties_a_standing_fault`, `ask_taken_once`, `ask_reaches_no_later_outermost_function`, `inner_restart_leaves_an_ask` and `return_takes_every_ask` (both say "failed without it", which matches the old `emptied/0` and the single take), `inner_restart_leaves_the_supervisors_ask`, `closed_callee_returned`, `host_term`, `log_stamp_inside_a_capture`, ern_show's foreign and bidirectional tests, ern_io's `folded` and `described_on_one_line`, and `forms_kept_encoded`.
- **Not deterministically:** `asks_taken_once_each_test_` is a random stress test, 10000 asks.
- **No:** `program_lives_in_each_run` (defect 1).
- **Passes by design:** `string_lines_and_strip_suffix_as_before` holds the old answers, so it passes either way.
- **Not judged one by one:** the standard input tests (`restarted_reader_reads_on`, `killed_reader_loses_nothing`, `part_of_a_line_kept`, `read_left_behind_another_dropped`, `word_of_an_answered_read`), the Fs tests in ern_stdlib_tests, and the rewritten ern_tty test.

#### Writing Ernest

Nothing in the language got in the way of the three small programs.

#### What I read and what I did not

- **Read:** the whole of `diffs/c4a_runtime.diff`; `listings/sizes.txt`, `listings/clones.txt` and `listings/slowest.txt`; docs/code_style.md; in the report, §6.1-6.10, §7.3-7.4, §8.6-8.7, §12 to §12.3 (with §12.1 whole), toolchain §11.2's lines on stamps and the shell's depth, and library E.1, E.5's primitives, E.15-E.17, E.21-E.22, E.24's capture and E.27's compute.
- **Read whole in ern_rt.erl, as it stands:** the restart machinery (6418-6770); the call family (875-1405); `compute` (1405-1500); `faulted`/`kept` (462-640); `killed`/`killing` (1680-1815); `ended_program` (2489-2542); `log_stamp` and the capture helpers; the open-file rows (3770-3845); sleep (3901-3960); `host_term`; standard input (4540-4850); `owned` and the evaluator's life (6228-6345); `asked_of_run` and `is_program_live`.
- **Also read:** ern_code.erl 575-700 and 1015-1130; ern_show.erl's dispatch; ern_io.erl; `ern_literal:escape/2`; ern_fs.erl's open file, for its callers only; and the new restart tests in ern_rt_tests.erl (4700-5120).
- **Not read:** the unchanged rest of ern_rt.erl, the clones in ern_laws_tests (the listed pairs are tables of law names, not duplicated logic), ern_named, and the body of each standard input test.
- No `make` was run. Nothing of mine is left running, and my scratch files are in `scratch/C4a`.

### Reader C4b

Reader C4b's report, clone at b650ea2d. The runtime's sockets, files and host programs, with the C helper.

#### Defects

**1. A path swapped to a named pipe after the open file's stat blocks the host's I/O thread and, ten times over, every file operation of the run.**
- **Place:** src/runtime/ern_fs.erl:236-238, the comment over opening/4, and opened_regular/1 at :250. synced/2 at :409 (Fs.sync, new) has the same open. Report E.17 (library.md:670) says "`read`, `open`, `write`, and `copy` work on regular files: a path that names anything else, … a named pipe … answers `Left(NotAFile)`."
- **Quote:** "then the entry of the file it opened, so that a path made to name another kind between the two is refused as well".
- **What is wrong:** the refusal holds only for a device. When the path is a pipe at the open, `file:open(Text, [read, raw, binary])` blocks in a dirty I/O scheduler until a writer opens the pipe. Killing the open file at its deadline does not end that wait. Once the 10 dirty I/O schedulers are held, every Fs call, code loading and logger output waits behind them. Fs.read of an unrelated file answers Timeout, and an Erlang call into the code server hung for over 50 s in an earlier run.
- **Shown:** scratch/C4b/fifo/fifo_race.erl ran 300 `Fs.open(target, 50)` while swap.py renamed a regular file and a pipe over `target` in turn. A writer's non-blocking open of the pipe released the blocked opens; the run then killed the swapper. Output:

  `{answers,[{right,4},{'Timeout',285},{'NotAFile',11}],{other_file_read_before_release,{'Left','Timeout'}},{writers_opened,"200\n"},{other_file_read_after,{'Right',<<"abc">>}},{dirty_io_schedulers,10}}`
  The read before the release took 1001 ms. Any process that can write the directory can trigger this.
- **Fix:** the host's `file:open` has no O_NONBLOCK. Correct the comment and add a line to the known issues, or open through the C helper with O_NONBLOCK if the user wants it closed. Fs.read, write and copy (older code, same stat-then-open) and Fs.sync share it.

**2. E.17 is silent on an `Fs.open` whose caller restarts before it is answered. The open file lives on, owned by the restarted process, and no process holds its address.**
- **Place:** report E.17, library.md:692. Code: fs.ern:216 (callLimited, which does not take what it is answered, so no `'$ern_left'` is sent) and ern_fs.erl:209-215 (`ern_rt:opened_file(File, Owner)`, then `File ! go`).
- **Quote:** "It lives until `close`, … until its owner dies, … or until the program ends, and a restart is no death (§6.9)."
- **What is wrong:** E.18 gained the sentence for sockets in this release: "a socket opened for a caller that has restarted before it is answered lives on, the process its owner, and no process holds its address". E.17 did not, and the restart leaks a descriptor until the owner dies. Os.run kills its program in the same case (restarted_run_kills_its_program_test_).
- **Shown:** scratch/C4b/probe/restart_open.erl. A supervised child holds a restart ask, then calls `Fs.open("/etc/hostname", 5000)`. Output: `{result,[],{restarted,<0.128.0>},[{<0.130.0>,{current_function,{ern_fs,file_loop,4}}}]}`. Before the open the child owned nothing. After its restart, `ern_rt:owned` lists an open file in its loop.
- **Fix:** E.17 gains E.18's sentence, or a restart kills such a file as it does Os.run's program. The user decides which.
- E.23's `start` has the same silence. Not shown.

**3. E.23 does not say which answer wins when a command is both Invalid and has an empty `workingDirectory`.**
- **Place:** library.md:995; ern_os.erl:131-136.
- **Quote:** "A `workingDirectory` that is empty answers `Left(NotFound)`".
- **What is wrong:** the code answers Invalid first, and the report gives no order.
- **Shown:** scratch/C4b/order/order.ern, run with CLONE/bin/ern, printed `empty directory: not found` / `NUL argument: invalid argument` / `both: invalid argument`.
- **Fix:** one sentence in E.23: Invalid is answered before NotFound.

**4. ern_open_file_tests:order_test counts the open file's queue, which assumes the open file has already taken its `go`.**
- **Place:** ern_open_file_tests.erl:474; ern_fs.erl:213.
- **Quote:** `{message_queue_len, Queued} = erlang:process_info(Pid, message_queue_len)`, expected 3.
- **What is wrong:** opened_answer/3 sends `File ! go` before the open is answered. If the open file has not run when the test suspends it, its queue holds `go` plus three requests, so Queued is 4. This is a candidate cause of the known failure ("once in three runs").
- **Not shown:** scratch/C4b/probe/go_race.erl found the file already in `file_loop` with an empty queue in 15,000 of 15,000 opens: default, `+S 1:1`, and `+S 2:2` with 8 CPU-burning processes.
- **Fix:** before suspending, wait until the open file waits in `file_loop/4` (waits_for_requests/1 already exists).

#### Clarity

**5. The TCP path calls a function of the TLS transport.**
- **Place:** ern_tcp.erl:1279-1281.
- **Quote:** `host_closed(gen_tcp, Socket) -> ern_tls_transport:emptied(Socket), gen_tcp:close(Socket);`
- **What is wrong:** a plain TCP close depends on a module named for TLS.
- **Fix:** move emptied/1 to ern_tcp beside host_closed/2 and have ern_tls_transport call `ern_tcp:emptied/1`.

**6. Four different jobs are all named "opened".**
- **Place:** ern_fs.erl:194, 209, 250; ern_rt.erl:3787.
- **Quote:** `opened/4`, `opened_answer/3`, `opened_regular/1`, `ern_rt:opened_file/2`.
- **What is wrong:** they are the open's answer, the wait for the open file's word, the host's open, and the record of an owner. opened/4 and opened_answer/3 both name the open's answer.
- **Fix:** name opened_answer/3 for its wait (for example `word_answered/3`) and opened_regular/1 for the open (`regular_opened/1`).

**7. The same work has two shapes in two modules.**
- **Place:** ern_os.erl:669-677 against ern_tcp.erl:1491.
- **Quote:** `left_read(Reply, {_, _, Iterator}, Waiting) -> left_read(Reply, gb_trees:next(Iterator), Waiting).`
- **What is wrong:** ern_os walks a gb_trees iterator by hand in three clauses. ern_tcp does the same job with one `lists:keyfind`.
- **Fix:** `case [P || {P, #read{reply = R}} <- gb_trees:to_list(Waiting), R =:= Reply] of [P] -> dropped(P, Waiting); [] -> Waiting end`.

**8. The terminal's refusal repeats ern_io's dispatch.**
- **Place:** ern_os.erl:916-920.
- **Quote:** `Words -> {'Other', ern_io:folded(Words)}`
- **What is wrong:** it repeats ern_io:helper_error/1's dispatch over helper_reason. Only the atom branch differs (`other/2` against `host_error/2`).
- **Fix:** give ern_io one function that takes the atom's mapper, and call it from both.

**9. listen/6 does the TLS work before the port check.**
- **Place:** ern_tcp.erl:276.
- **Quote:** `case {in_range(Port), ip_address(Host), listening(Kind)} of`
- **What is wrong:** the tuple evaluates eagerly. For a port out of range the listen still reads both PEM files, signs with the key and resolves the host, then answers Invalid. The key check made that work larger in this release.
- **Not shown:** it costs time only.
- **Fix:** check the port and host first, then call listening/1.

**10. The readAt page leaves out two cases E.17 states.** Outside my part, noted.
- **Place:** src/stdlib/fs.ern:233-234.
- **Quote:** "One that answered `Left(Timeout)`, and one whose caller has ended, are still made".
- **What is wrong:** E.17 (library.md:688) adds "or restarted" and "but one given 0".
- **Fix:** the page follows E.17.

#### Checked, with no finding
- **The key check (E.18):** keypair.ern and cross.ern listened with each own pair (RSA, EC, Ed25519, RSA-PSS). They refused each other key of the same kind, and the pairs rsa+ec, ec+rsa, ec+ed, ed+ec, rsa+pss and pss+rsa, each with "…: not the certificate's key", in 0.34 s. An "EC PARAMETERS" block is filtered out by is_key_entry/1.
- **The writer's collection after a burst (sending/5):** scratch/C4b/probe/gc_cost.erl timed 200,000 sends of 100 bytes over loopback. A bare `gen_tcp:send` took 1.46-1.72 µs; with a collection after each, 1.78-1.96 µs. That is a smaller fraction still of Ernest's whole write path, so no finding.
- **ern_exec.c:** `ends_with_helper` (PR_SET_PDEATHSIG plus the getppid check) matches E.23.
- **ern_tls_transport.erl:** read whole. emptied/1 is bounded by `recbuf`, as E.18 says.
- **The removed program-end tests** were rewritten in ern_rt_tests.erl:2863 and :2873, over a callForever on the entry process.
- **ern_open_file_tests,** run once in its own erl in scratch: "All 13 tests passed."

#### New tests: would each fail without its change?
**They would fail:**
- ern_open_file_tests: all 13; the feature is new. owner_death_ahead_of_requests fails without the priority monitor, and lets_go_of_answered_reads without file_loop's collection, both by reading.
- ern_os_tests:
  - program_ends_with_its_helper_test_ fails without PDEATHSIG.
  - empty_working_directory_test fails without the change.
  - The readForever *_closed tests fail without the Left(Closed) rule.
  - restarted_reader_reads_every_piece fails without ern_os's `'$ern_left'` clause.
  - owned_lists_what_a_process_owns fails without given_owner/1.
- ern_tcp_tests:
  - unread_bytes_reset_nothing and drop_waits_for_no_more fail without the drop or its bound; "hose" would hold an unbounded drop.
  - close_at_the_bound_over_tls and close_at_a_full_table (10 s against 5 s).
  - socket_lets_go_of_answered_writes.
  - tls_transport_loaded_at_the_start.
  - listen_tls_refuses_another_key, takes_its_own_key, takes_the_first_certificates_key.
  - accept_forever_after_the_close and the *_closes_* tests.
  - accept_of_an_ended_caller_dropped (the caller's monitor).
  - restarted_acceptor_serves_the_next_client, closed_with_a_dropped_accept, restarted_reader_reads_every_piece.
  - owned_lists_what_a_process_owns, owned_once_an_accept_is_answered.
  - tls_unknown_authority (the folding).

**They would pass, as their own comments say:** these hold E.18 sentences about the host, not code changes.
- fatal_alert_drops_what_arrived ("the host read what had arrived before too").
- reset_read_as_closed, write_of_no_bytes, write_of_no_bytes_behind_held_bytes, watermarks_count_the_records.
- bytes_after_the_close_reset, own_closing_record_after_the_close, piece_taken_read_after_a_failed_write.
- buffers_as_read, buffers_of_a_slow_reader, write_waits_its_turn, status_leaves_out_waiting_writes.
- listen_tls_refuses_a_file_first, listen_tls_passes_a_key_it_cannot_sign_with.
- tls_serves_a_pair_written_over_its_files, tls_takes_a_pair_written_over_unchecked, tls_fails_each_handshake_over_a_file_it_refuses, tls_leaves_the_pem_cache_settings.

**Changed behavior no test holds:**
- opened/7's watch on its opener (ern_tcp.erl:243): a worker killed after the socket's process starts and before `go`. held_by_a_worker holds the worker in prim_inet's accept, which comes before opened/7. Without the watch, that process would wait in `receive go` for good, even after its owner died.
- no_terminal/1's folding at its call site. ern_io_tests:folded_test holds folded/1 itself.
- Finding 2's case.

#### Left over from an earlier milestone
None found. I checked:
- ern_os's `is_taken`, which dropped its `Directory =/= <<>>` test.
- ern_fs's ReadRange, gone with its tests.
- The tcp tests' forever helpers, which now call the library.
- The program-end tests, moved to ern_rt_tests.
- ern_tls_transport's reason, which is still current (otp_bugs 10).

#### Where the language made the work harder
None worth an entry. In keypair.ern I wrote `++`, and the build's error said to write `<>`.

#### What I read and what I did not
**Read:**
- The briefs, and the whole diff c4b_runtime_io.diff.
- Read whole: ern_fs.erl, ern_tls_transport.erl and ern_open_file_tests.erl.
- ern_tcp.erl lines 1-1500 and 1485-1500.
- ern_os.erl's changed functions with start/4, running/4 and no_terminal/1.
- ern_exec.c's change.
- The callers in ern_rt.erl: call_timed, call_limited, until_answered, left, asked_before, owned, opened_file.
- ern_io.erl: helper_error, folded, limited.
- fs.ern's open, read, asked, timed, callLimited and the readAt page.
- ern_helpers:supervised; ern_stdlib_tests:fs_sync_test; ern_rt_tests' program-end tests.
- My part's lines of sizes, clones and slowest.
- docs/code_style.md, and report E.17, E.18, E.23 as the word diffs show them.

**Not read:**
- ern_tcp.erl lines 1500-1613.
- §8.4 and §11.2 beyond the sentences cited.
- os.ern's run, which is Ernest outside my part.
- The log and the plan, by the brief.

**Not run:** ern_tcp_tests and ern_os_tests.

All of my processes are stopped by their process numbers: the swappers 1163623, 1171992, 1194138, 1195835, 1196597 and 1197205, and each erl. The beam 1167216 still running has its working directory in another reader's scratch, and I left it alone. The clone and the checkout are clean.

### Reader C5

C5 report: the shell's Erlang and the installation's (diffs/c5_shell.diff, v0.12.0..b650ea2d)

CLONE is clone, and every program below ran there, in scratch/C5.

#### Defects

1. **The nearest-name help offers the session's own namespaces.** `src/shell/ern_shell.erl:3269-3274`, `beginnings/1`, new in this release.
   - Quote: `[First || #interface{namespace = [First | _]} <- Interfaces] ++ ...`
   - What is wrong: `Interfaces` holds the inputs' `$Input<s>_<n>` and the holders' `$Bindings<s>_<n>`, so the help can name a namespace no name can begin with. §11.5 (toolchain.md:580) says the help names "the nearest of the namespaces a qualified name may begin with there (§4.2)". Any first user meets it once a session has had an input.
   - Run: `printf '1 + 1\nlet a = 2\nInput1_2.x\nBindings1_1.x\nInput.x\n' | CLONE/bin/ern shell` printed:
     - for `Input.x`: `no module Input under the source root or on the load path` / `= help: the nearest name is `$Input1_1``
     - for `Input1_2.x`: `$Input1_1`
     - for `Bindings1_1.x`: `$Bindings1_1`
   - No test holds it: `module_helps_at_the_prompt` (test/ern_shell_tests.erl:6781) types its unknown name as the session's first input.
   - Fix: add `not is_session_segment(First)` to the comprehension, and add a test that types `Input.x` after an input.

2. **`ern install` says a removed `.erc` without `--verbose`.** `src/shell/ern_installation.erl:223-235`: `built/1` passes the job's device to `ern_build:packages_built/4`, whose sweep writes on it (`ern_build.erl:266`, `saying(ErrorDevice)`).
   - What is wrong: §11.9 says "Each says nothing but its refusals and the build's errors; under `--verbose` it writes what `ern build` writes". §11.1 (line 149) has the build write each stale `.erc` it removed "with it or without".
   - Run: an archive `stale-1.0.0.tar.gz` whose `build` holds `old.erc` and no `old.ern`. `ern install stale-1.0.0.tar.gz` printed `removed /…/build/package/lib/stale/build/old.erc`, status 0. No test holds it. Only an archive that ships a stale build meets it.
   - Fix (recommended): §11.9's sentence gains "and each stale `.erc` the build removed", as §11.4 and `ern unpack`'s paragraph say theirs. The alternative is to route the sweep through `Say`.

3. **`ern install dir` refuses an editor's lock link that every other job passes over.** The rule is §11.9's "The copy follows no link and holds directories and regular files alone", and the code follows it. The matter is the sentence: Emacs leaves a dangling link `.#name.ern` beside every modified buffer, and §11.1's walk passes over names that begin with a dot.
   - Run: `ln -s 'jocke@nike.12345:1700000000' lockpkg/src/.#lockp.ern`, then:
     - `ern install lockpkg` printed `ern install: lockpkg/src/.#lockp.ern is neither a directory nor a regular file`, status 1;
     - `ern build lockpkg/src` ended with status 0.
   - Fix (your call): the copy passes over dot names as §11.1's walk does, or the known issues gain the line.

4. **`may_write/1` cannot give the reason its comment promises.** `ern_installation.erl:65-76`.
   - Quote: the comment says "or the host's reason where it may not"; the code has `{ok, _} -> {'Left', text(file:format_error(eacces))}`.
   - What is wrong: the `access` field is access(2)'s yes or no and carries no reason. A package directory on a read-only file system would be refused with "permission denied; run ern install as a user who may write there", which no user can act on.
   - Not shown: no read-only mount is reachable as this user.
   - Fix: say "permission denied" in the comment, or probe with a real write and give its error.

#### Clarity

5. **Dead help on the refused branch.** `ern_shell.erl:1062-1064`: `{refused, Diagnostic} -> ... [quit_hinted(Session, Input, Diagnostic)]`.
   - `refused` comes only from `unsettled/4` (1222), which is reached only for a binding.
   - `quit_word/1` matches only a lone `quit` word, alone or called with no argument. Such an input binds `it`, and `undetermined/4` answers `none` for `it` (1206), so this wrap never adds a help.
   - Fix: drop the wrap.

6. **`no_new_names` that saves no name, and comments that do not hold.**
   - Quotes: `ern_shell.erl:673` says "so that no name is made of it"; `ern_shell.erl:820` says "A line being typed makes no name, as slot/1 says".
   - `quit_word` reads an input that `input/1` (793) has already parsed whole, names made.
   - Where `is_dot_last` answers false, three parses without the option follow it (668-670); where it answers true, the input runs.
   - Run (erl with the clone's ebins, after a warm-up):
     - `ern_shell:needs_more(<<"zzqq_never_seen_1(">>)` → `true`, atom_count +1
     - `<<"zzqq_never_seen_2.">>` → `false`, +0
     - `<<"let Zzqq_never_seen_3 = {">>` → `true`, +1
   - Only an unfinished input abandoned by an interrupt keeps the name, so no user meets it.
   - Fix: pass `[no_new_names]` to the three parses in `needs_more` (the parser takes it, as `slot/1` uses it). Drop the option and the sentence from `quit_word`.

7. **Leftover in `value_key/2`.** `ern_shell.erl:6009-6013`: `none -> lists:last(lists:nthtail(length(Namespace), QualifiedName))` is just `lists:last(QualifiedName)`.
   - The `nthtail` served v0.12.0's two segments `[MemberOf, Name]` after the namespace, which Appendix H's `'Stack.compare'` removed.
   - Fix: use `lists:last(QualifiedName)` and drop `Namespace` at both callers (5673, 5953).

8. **Leftover, and one name for two jobs.** `ern_shell.erl:6107-6132`.
   - `declared_name/1` still answers `{[MemberOf], Name}`. That was for v0.12.0's `Namespace ++ MemberOf ++ [Name]`.
   - The change added `member_of([]) -> undefined; member_of([MemberOf]) -> MemberOf.` to undo the list for `ern_canonical:qualified/3`.
   - The same file calls `ern_canonical:member_of/1` (2229, 6010), which does other work: it splits a qualified name.
   - Fix: `declared_name` answers `{undefined | MemberOf, Name}`, `local_name` takes that, and `member_of/1` goes.

9. **`IsKept` no longer tests what its name says.** `ern_shell.erl:4023`: `IsKept = fun(Unit) -> not ern_rt:is_initialized(Unit) end`. The forms test moved into `ern_code:made_beside/3`, so the fun now asks only whether the unit's bindings have no value.
   - Fix: name it `IsUninitialized`.

10. **`load_hinted/2` names one of its five helps.** `ern_shell.erl:3201-3226`. It gives the `:load` help, the build's helps with the nearest name, `:browse`, compare, and lowercase.
    - The header covers the first clause only, and nothing says the lowercase help.
    - Fix: rename it (for example `session_hinted/2`) and give the second clause its sentence.

11. **Names and needless work in `built/1`.** `ern_installation.erl:220-250`.
    - `{{Job, _}, IsVerbose, Given} = given()`: `Given` is the error device, which `given/3` calls `ErrorDevice`.
    - `Silent` stands beside `IsVerbose`.
    - `/dev/null` is opened on every run, though only a silent build writes there.
    - `[verbose || IsVerbose, not Silent]`: the `not Silent` is redundant, since the silent device is `/dev/null`.
    - Fix: `JobDevice`, `IsSilent`, open `/dev/null` only for a silent build, and `[verbose || IsVerbose]`.

12. **One thing named two ways.** `installed/0` (`ern_installation.erl:78-91`) is `readManifest` in install.ern:693. Its spec says `[term()]`, while `manifest_written/1` (189-191) spells out the Entry tuple.
    - Fix: one name for both, and a `-type entry()` that both specs use.

13. **A fold that `lists:uniq` already does.** `top_namespace/1`, `ern_installation.erl:111-117`: the fold that keeps each top once, in order, is `lists:uniq([Top || {top, Top} <- Placed])`. `ern_code` and `ern_canonical` already call `lists:uniq`.

14. **`archive_named/1` states one suffix two ways.** `ern_installation.erl:168-180`: `binary:longest_common_suffix([Name, <<".tar.gz">>]) =:= 7` sits beside a `binary:part` with `max(0, …)`. A bare 7 and a computed size say the same suffix.
    - Fix: `Size = byte_size(Name) - 7, case Name of <<Stem:Size/binary, ".tar.gz">> -> …`
    - Run: `erl -eval` of that match over `gz`, `.tar.gz`, `epx-0.3.0.tar.gz` and `epx.tgz` printed `[none,{stem,<<>>},{stem,<<"epx-0.3.0">>},none]`, so a negative size fails cleanly.

15. **A comprehension used for its effect.** `opened/1`, `ern_installation.erl:261`: `[opened(...) || Name <- Names], ok`.
    - Fix: `lists:foreach`.

16. **Each value looked up twice in `browse/3`.** `ern_shell.erl:2356-2366`: the funs take element 1 and then element 2 of the same `Entry`.
    - Fix: `value_lines` takes one fun answering `{Params, Position}`.

17. **One lookup, two orders.** `member_scheme/2` (`ern_shell.erl:3136`) builds `stdlib_interfaces() ++ Interfaces` and takes the last match, so the session's wins. `browse/3` (2331, 2343) builds `Interfaces ++ stdlib_interfaces()` and also takes the last, so the library's wins.
    - Not shown: both may never meet, since hiding a library is refused.
    - Fix: one order, in one helper.

18. **A short line from a reflow.** `ern_unpack.erl:5-7`: "an\n%% archive's members and its regular\n%% files' bytes".
    - Fix: refill the paragraph.

19. **One assertion repeated site after site in the shell tests.** In test/ern_shell_tests.erl:
    - `?assertMatch({_, _}, binary:match(Output, …))` appears 477 times (461 at v0.12.0), counted with `/usr/bin/grep -c -F`;
    - `?assertEqual(nomatch, binary:match(…))` appears 121 times.
    - clones.txt's three shell-test pairs (3952/4006, 3993/4055, 4189/6352) are runs of it.
    - Fix: two helpers, `has(Output, Text)` and `lacks(Output, Text)`.

**Kept for an earlier reason that a later rule removed:** findings 7 and 8. Both come from the two-segment member names that Appendix H's member names replaced.

#### Tests

- **New shell tests.** Each holds text its change introduced, so by reading each would fail without its change. I ran the programs of quit, closing dot in line mode, reload with a name in a hole, `:browse Prelude` and a module's browse order against `ern doc`, lowercase module, and `Adress`/`Prelud.x`; each printed what its test holds. `package_load_found_elsewhere` and `installation_package_load` hold the `found_out_of_place` and `not_built` endings, which v0.12.0 lacked. I ran no test module.
- **`ern_unpack_tests`.** `removed_link_test`, `order_test` and `leaves_test`'s changed expectation hold `removed the link lib/leaf`, which v0.12.0 neither wrote nor stated (its toolchain.md:786), so they fail without the change. `standing_link_test` and `refused_link_test` would pass at v0.12.0: they guard where the new line must not appear.
- **`ern_installation_tests`.** The module is new, so every test fails without it.
- **Changed behaviors no test holds** (each shown by a probe unless said otherwise):
  - findings 1 and 2;
  - a path-shape refusal under `src` at install: `ern install: shapepkg/src/Bad/m.ern: path component `Bad` must be lowercase`;
  - a `src` that is a file: `ern install: filesrc/src: not a directory`;
  - a faulty installation manifest refused by both jobs: "the entry for dot has no version", "the file has the unknown field extra";
  - a link at the installation's manifest, replaced by a regular file with the link's target left as it was;
  - leftovers beside `lib/dot` removed at install: `.dot-left`, `.dot-kept.tar.gz` and `.dot-link` went, `.other-left` stayed;
  - an entry whose directory is gone: `dot 1.0.0 is not under …; ern install puts it there`.

#### Listings

- **slowest.txt:** `input_cost_flat` (17.0 s) and `config_startup_mode` (11.0 s) are unchanged by the diff. Each comment gives its reason; I found nothing to cut.
- **sizes.txt:** ern_shell.erl grew by 216 lines and ern_shell_tests by 579; ern_installation.erl (275) and its tests (641) are new.

#### Could not show

Findings 4 and 17.

#### What I read and did not

**Read:**
- the diff whole; ern_installation.erl, ern_unpack.erl and install.ern whole;
- every changed function of ern_shell.erl, with its callers;
- the new tests in the three test modules (ern_installation_tests in part: lines 1-130 and every refusal it asserts), and the terminal tests' 22 added lines;
- parts of ern_build, ern_package (60-340), ern_code (`made_beside`), ern_docs, ern_canonical and ern_lexer;
- code_style.md;
- toolchain.md: §11.1 line 149, §11.2.3, §11.2.9, §11.2.11, §11.4 lines 544 and 564, §11.5 lines 580-623, §11.9 lines 864-914.

**Not read:**
- the Erlang behind the terminal tests' `Io.log` lines, which lies outside the part;
- ern_shell.erl's unchanged functions;
- the log and the plan.

**Outside the brief:**
- I opened `test-full.status`, `make.status` and the tail of `test-full.out`, which my brief does not name. They said "test-full status 0", and I rely on none of it.
- A `pgrep` for leftover processes showed two other readers' running commands; I opened nothing of theirs.
- None of my processes is left running. My scratch holds an installation tree under `scratch/C5/inst`.

### Reader C6

C6's report: the command line with the builder, `src/nodes/` and `src/shared/`, at b650ea2d, read against v0.12.0

I found two defects and six matters of clarity. I wrote no Ernest beyond small probe programs, so there is no third heading.

#### Defects

**1. A stale `.erc` at a named package's namespace blocks every build, and following the refusal's advice does not clear it.**
- **Where:**
  - `src/toolchain/builder/ern_build.erl:2308-2317`: `dependency_interface/6` calls `found_out_of_place/4` before `gone/3`.
  - `looked_in/3` at 2583 looks in the other roots first and in the package's build last.
  - The comment at 2293 says "A stale .erc is no module."
- **Report:** §11.9 (toolchain.md:833) says a compiled module at a package's namespace under another root "is refused as a `.erc` found at a module's path that holds another module is". §11.1:145 says "The namespace a `.erc` holds is tested before its staleness". So the code follows the report's letter.
- **What a first user meets:** they had a module `PlBig`, then add a package `pl_big`. The source is refused, and they rename it as the refusal says. The old `build/pl_big.erc` is now stale, but it is still found ahead of the package's build and refused. §11.1:177's cleanup runs only after a successful directory build, so it never removes the file. Every `build` and `run` fails with the same advice, which the user has already followed. The comment "A stale .erc is no module" no longer holds at a package's namespace.
- **Shown** in `scratch/C6/e13`:
  ```

  $ ern build src            # package.conf names no package yet
  b=0 pl_big.erc pl_main.erc
  # package.conf now names pl_big 1.0.0, under lib/pl_big
  $ ern build src
  ern build: src/pl_big.ern: PlBig is the package pl_big's, which package.conf names; give pl_big another name
  ern build: build/pl_big.erc: PlBig is the package pl_big's, which package.conf names; give pl_big another name
  $ mv src/pl_big.ern src/my_big.ern; ern build src
  ern build: build/pl_big.erc: PlBig is the package pl_big's, which package.conf names; give pl_big another name
  $ ern run build/pl_main.erc
  ern run: build/pl_big.erc: PlBig is the package pl_big's, which package.conf names; give pl_big another name
  ```
  `scratch/C6/e12` shows the same with single-file builds and `ern build .`.
- **Fix, one line:** pass over a `.erc` whose recorded source under the source root is gone before the out-of-place test, so the package's build provides the namespace and the cleanup removes the file. Or have the refusal say that the file is stale and should be removed. Either needs a sentence in §11.9, so it is the user's decision.

**2. The "makes it" help writes the directory unquoted, so a pasted command fails for a path with a space.**
- **Where:** `src/toolchain/cli/ern_cli.erl:563-564`, `"; ern config --config-dir " ++ Directory ++ " makes it"`.
- **Shown** in `scratch/C6/e3`:
  ```
  $ ern run --config-dir "no such dir" m.erc
  ern run: no such dir: no such file or directory, which --config-dir names; ern config --config-dir no such dir makes it
  ```
- **Fix, one line:** quote `Directory` as a shell word where it holds a space or a shell metacharacter. §11.7:749 would gain the rule.

#### Clarity

**3. One predicate is written three ways.**
- **Where:**
  - `ern_build.erl:1023`, `ern_conf.erl:84` and `ern_node.erl:781-784` each spell out §2.1's refused set, `is_control(C) orelse ern_literal:is_bidirectional_or_separator(C)`.
  - `ern_build:is_control/1` (1032) is a one-line wrapper over `ern_char:is_control/1`. `ern_node` calls the wrapper, while the new code in `ern_conf:quoted/1` calls `ern_char` directly. That is one function called two ways.
- **Fix:** one exported `ern_char:is_refused/1` for "a character §2.1 refuses", and drop the wrapper.

**4. `is_exported_value/3` repeats work two other functions already do.**
- **Where:** `ern_build.erl:1983-2005`. Its source branch re-matches the clauses of `exported_names/1` (1444-1448), and its `.erc` branch re-reads the interface, as `interface_names/3` does.
- **Fix:** `{Values, _} = exports(Module, SourceRoot, LoadPath, #{}), lists:member(Field, Values)`.

**5. `lowercase_hinted/4` recomputes what its caller already holds.**
- **Where:** `ern_build.erl:1957-1965`. It calls `beginnings/3` and `module_taken/3` itself. Its caller `checked/4` holds both as `Beginnings` and `Took`, and passes them to `unknown_hinted/5`. Its comment says "The segment is one Beginnings lists", but no `Beginnings` is in scope. Recomputing means a second walk of every root's directories for each such diagnostic.
- **Fix:** give it `Took` and `Beginnings`, as `unknown_hinted/5` takes them.

**6. `declared_members(Declarations, true | false)` takes a boolean flag that selects two different sets.**
- **Where:** `ern_build.erl:1469-1485`.
  - `true` gives exported explicit members without a derived `compare`; `exported_names/1` adds that itself.
  - `false` gives every member, derived `compare` included, through `exported_type/1`, whose export is ignored there. So `exported_type/1` also serves types that are not exported.
- **Fix:** split it into `exported_members/1` and `members/1`, and rename `exported_type/1` to `type_declared/1`.

**7. `shown` names two things.**
- **Where:** `src/toolchain/builder/ern_page.erl:17, 250-255`. The type `shown()` and the function `shown/3` are a signature as the shell gives it. `ern_build:shown/1`, which `ern_node` uses as `Shown`, is a path named from the working directory.
- **Fix:** call the type `signature()` and the function something like `with_signature/3`.

**8. A comment describes a check the code does not make.**
- **Where:** `ern_cli.erl:2135-2136` says "names a unit, a module `ern@` and a path". `unit_refused/1` tests the module or function name alone.
- **Fix:** drop "and a path".

#### Kept for a reason a later rule removed

- `ern_build:is_control/1` (finding 3). It is a wrapper that stood before `ern_char` was the owner. Its only callers are `control_free/1` and `ern_node`, and new code bypasses it.
- I found no other copy, table or check of that kind in the part.

#### Behaviors checked against the report, with no difference found
Each was run with `CLONE/bin/ern`:
- **`ern doc` refusals (§11.4):** with a file or a `.erc`, `--doc-root` is refused, and so are `--source-root`, `--build-root` and `--load-path` with a `.erc`. The first option on the command line is the one named, in both orders I tried (e2).
- **`ern config` (§11.3):** it writes `created my node` on standard error. `--listen` is refused for a directory that exists, with "edit listen in my node/ernest.conf" (e3).
- **Bidirectional controls:** U+202E in a refused path is written `\xE2\x80\xAE` (§11). In a source it is refused, shown as U+FFFD, with help `\u{202E}` (§2.1, §11.5) (e4).
- **Installation's package:** in a scratch installation laid out as `ern_helpers:installation/2` lays one out, a job builds no named package, and the refusal ends "; lib_pkg 1.0.0 is installed and not built; ern install builds it" (§11.9:823) (e5).
- **Doc examples (§11.2:215):** cases are named `module Money example 1`, `compare(Money.Money, Money.Money) example 1` and `Money.Money + Money.Money example 1`, the module's own first. Page headings are as §11.4 gives them (e6).
- **New helps (§11.5:580, 586, 622):** the uppercase help and "the nearest name is `Money`" (e6). The compare help "give Stack a compare in src/shapes.ern, ..." for a compiled source, and "hold it in a type of your own ..." for a type read from a `.erc` (e9).
- **`unit_refused/1`'s assumption:** OTP 29's emulator writes `Error loading module 'ern@top':`, quoted, and `foo_bar` unquoted (e1). The filter depends on the C printer quoting atoms that hold `@`. It holds today; a later OTP could change it, which I could not show.

#### New tests
These are judged by reading; I ran none of the clone's test modules.

**Would fail without their change:**
- `package_namespace_found_elsewhere`, `package_namespace_named_later`
- `doc_file_options`, `config_dir_missing_makes_it`
- `refusal_bidirectional_written`, `peer_name_bidirectional`, `quoted_bidirectional`, `bidirectional_shown`
- the `doc_man_keeps_*` tests
- `module_example_named_module`, `member_example_named_by_heading`
- `lowercase_module_at_the_roots`, `build_helps_of_other_modules`
- the `installation_package_*` tests
- the new copy case of `foreign_unloadable_said_test`, which fails if every `beam_load` report is dropped again

**Would not fail without its change:** `encoded_forms_answered_test` does not hold `ern_exchange:grouped/5`'s new `Gathered` dedupe. The answer is the same without it.

**Changed behaviors no test holds:**
- the `Gathered` dedupe above;
- `make_private_dir/1`'s new `{ok, {error, _}}` branch, a `list_dir` failing after `chmod`;
- the gateway answering `Unreachable` and telling none between two runs of `ern test`; the test's own comment at `ern_peer_tests.erl:328` says so. The not-live case once the program's processes have died is held at `test/ern_nodes_tests.erl:10518`.

#### Not shown
Findings 3 to 8 are from reading alone.

#### What I read and did not
- **Read:** all of `diffs/c6_cli_nodes.diff`; `CLONE/docs/code_style.md`; toolchain.md §11's introduction and §11.1, §11.3, §11.4, §11.5, §11.7 (749), §11.9, the `ern test` lines 203-225 and language.md §2.1. Each changed function I examined is read whole, with its callers: `ern_cli` (option handling, `root_package`, `file_options`, `makes_it`, `said_otherwise`, `whole_build` and `compiled_file`), `ern_build` (dependencies and exports, the helps, `dependency_interface`, `control_free`, `make_private_dir`), `ern_node` (`create` and `peer`), `ern_conf:quoted`, `ern_page`, `ern_gateway`'s gating, and `ern_helpers:installation/2`.
- **Listings:** none of the part's modules is in `clones.txt` or `slowest.txt`.
- **Not read:** the log and the plan; `src/shell` beyond the callers of `ern_package` and `ern_tree`; the new tests' bodies beyond the diff; `ern_exchange` and `ern_arrival` beyond their hunks.
- **Not run:** no test module of the clone and no `make`.
- **State left:** the clone's `git status` is clean. I started no lasting process, and none of mine is running. The programs are in `scratch/C6/e1` to `e13`; the scratch installation is removed.

### Reader C7

Reader C7: test/, tools/ (Erlang and scripts), site/ (deploy, client, templates), the Makefiles and bin/ern, at b650ea2d against v0.12.0

The clone's own `make test-full` had passed (status 0 in 444 s, per test-full.status). I ran no make target, edited nothing in the clone, and left no process running. The one tmux session under rel013 is reader L's, not mine. All my runs were in scratch/C7, one after another.

#### Defects

1. **site/deploy/README.md:129, step 5: a refusal quoted in an old form.**
   - Quote: "`ern config: --listen is not given for a directory that exists: ern config changes nothing in /home/httpd/ernest-httpd/node`".
   - Problem: the code (src/nodes/ern_node.erl:75), report/toolchain.md:522 (§11.3) and test/ern_deployment_tests.erl all say "is not taken", and add "; edit listen in n/ernest.conf". An operator searching for the printed line finds no match. No test reads the steps' quotes.
   - Shown: `CLONE/bin/ern config --config-dir node --listen 127.0.0.1:8654`, run twice in scratch/C7/cfg. The first run printed `created node` on stderr. The second printed `ern config: --listen is not taken for a directory that exists: ern config changes nothing in node; edit listen in node/ernest.conf` and exited 1.
   - The other refusals the steps quote match the code; I ran each one:
     - `a peer is named "ops" already`
     - `absent: no such file or directory`
     - `the file has the unknown field public-key`
     - `the peer node is not listed`
     - `the peer node is unreachable`
     - The texts of bin/ern and the Makefile.
   - Fix: quote `ern config: --listen is not taken for a directory that exists: ern config changes nothing in /home/httpd/ernest-httpd/node; edit listen in /home/httpd/ernest-httpd/node/ernest.conf`.

2. **report/toolchain.md:819 (§11.9) against tools/install.sh:23-30 and 143-191: the report does not state what `make install` now does over an installation.**
   - Quote from §11.9: "The first `ern install` makes it, and `ern install` and `ern uninstall` alone write it."
   - Problem: `make install` over an installation now writes the installation's package. It removes every `build/package/lib/*/build`, keeps the rest, and prints `kept: …; ern install builds them`. The report says none of this: `make install` appears in it only at toolchain.md:894.
   - Only docs/design/install.md:75 and guide/language.md:3404 state it.
   - The comment on test/ern_install_tests.erl `kept/1` cites "report §11.9" for this keeping, and §11.9 does not hold it.
   - Shown: I ran `sh CLONE/tools/install.sh install FROM "" ROOT` over a fake installation in scratch/C7/inst, with package `leaf` (VERSION 1.0.0, a build) and package `tree` (no VERSION, a build). It printed `kept: leaf 1.0.0, tree; ern install builds them` and exited 0. Afterwards both builds were gone, and `package.conf`, `leaf/VERSION` and the `tree` directory stood.
   - Fix (the user's decision): a sentence in §11.9 for `make install` over an installation (packages kept, builds removed, the `kept:` line), and amend "alone write it".

3. **test/ern_nodes_tests.erl:10584-10622, `terminated_while_stopping_test_`: holds nothing of the change it came with.**
   - Quote: "A regression test, written before the fix, which passed then: the fix changes nothing of the stop."
   - Problem: by its own comment, the test passes with the change taken out. It costs 13 waits of a four-node setting.
   - Not shown by a run: the comment says it.
   - Fix: keep it only if the user wants that stop held for its own sake, and then drop "regression test". Otherwise remove it.

#### Clarity

4. **test/ern_nodes_tests.erl:10538-10556 and 10596-10613: a copied setup** (clones.txt line 24, 220 tokens).
   - Quote: `Program = ending_build(Base), Pipe = held_pipe(Base), {Store, Desk, Third, Late} = window_nodes(Base), …` up to `"the end ended "`.
   - Problem: about twelve lines are copied, and the two tests must agree on the setting.
   - Fix: one helper that starts the window setting and returns the inputs and waits.

5. **test/ern_nodes_tests.erl:1397-1439 and 1449-1491: a copied program and run loop** (clones.txt line 25, 191 tokens).
   - Quote: `start_at_a_full_table` and `open_at_a_full_table` hold the same `room`, `filled` and `waited` Ernest, and the same `Runs = [begin … ern_harness:made(… "free" …) … end || Free <- …]`.
   - Fix: one helper taking the program's last `match` and the list of Free values.

6. **test/ern_style_tests.erl:1234-1263: two copies of one walker.**
   - Quote: `joined/1`, `chains/1` and `chain/2` repeat `string_chains/1`, `level_chains/1` and `level_chain/3` (1014-1038) clause for clause. The only difference is that the first set applies `reported/1` where the second collects `{Operands, Operators}`.
   - Fix: `joined(Items) -> lists:append([reported(lists:reverse(Operands)) || {Operands, _} <- string_chains(Items)]).` Then delete chains/1 and chain/2.

7. **test/ern_style_tests.erl:806-807 and 835-836: one expression written twice.**
   - Quote: `lexed_texts([{File, Fence} || File <- tracked_documents() -- ?DOCUMENTS, Fence <- fences(numbered(File)), Fence =/= []])` appears in both `written_texts/0` and `document_texts/0`.
   - Fix: a `document_fences/0` that both call.

8. **tools/install.sh:189 against report/toolchain.md:823: "it" and "them" for one package** (a text, the user's call).
   - Quote: `kept: leaf 1.0.0; ern install builds them` next to `leaf 1.0.0 is installed and not built; ern install builds it`.
   - Problem: with one package, the `kept:` line says "them". test/ern_install_tests.erl `kept/1` asserts exactly that text.
   - Fix: "builds it" for one package, or leave as decided.

9. **test/ern_shell_tests.erl: one form at 352 sites** (clones.txt lines 28, 29, 31 are runs of it).
   - Quote: `?assertMatch({_, _}, binary:match(Output, <<…>>))`.
   - Problem: counted with `/usr/bin/grep -c`: 352.
   - Fix: a helper such as `holds(Output, Text)`.

10. **test/fixtures/load/sockets.ern:31-42: a retry with no wait.**
    - Quote: `| Left(Io.Closed) -> Unit | Left(_) -> serve(listener)`.
    - Problem: the change rightly ends the loop at Closed; the old code spun even there. Any other error still retries at once, so a persistent one, such as a full file table, would loop busily.
    - Not shown.
    - Fix: end on any `Left`, or print the error and end.

11. **Makefile, the comment above `shell:`: a line broken early.**
    - Quote: "where the jobs load them by\n# namespace, with\n# libs/ansi and libs/markdown".
    - Fix: reflow the paragraph.

12. **test/bench/ern_call_costs.erl:365: a literal copy of the runtime's private key.**
    - Quote: `undefined = get('$ern_start')`.
    - Problem: it repeats ern_rt's `?START` (src/runtime/ern_rt.erl:150) and models only `asked_before/0`'s first case. A rename would show as a badmatch, so it is held, but by a crash rather than a name.
    - Fix: call `ern_rt:asked_before()`, or say in the comment that it copies `?START`.

13. **test/fixtures/pty/pty.ern:128-131: a usage line split inside its brackets.**
    - Quote: `"… [--screen] [--step "` then `<> "STEP]... -- COMMAND, …"`.
    - Problem: guide/style.md:35's split rule cuts at the last space that fits, which here falls inside `[--step STEP]`. The text is right; the source reads worse.
    - Fix: none within the rule. This is the rule's own cost, noted for the user.

#### Changed behaviors against the report, all run with CLONE/bin/ern

- §11.3 `created n` (toolchain.md:518): matches. `created node` and `created ops` were printed on stderr.
- §11.3 the `--listen` refusal (toolchain.md:522): the code matches the report. The deploy steps do not (finding 1).
- E.1 `Io.log` (library.md:253, toolchain.md:247): matches.
  - To a file: `2026-12-05T12:27:43.611Z a shell started` then `second`, so the stamp is written once.
  - With `JOURNAL_STREAM` set to the file's dev:ino: no stamp.
  - Under `Test.capture`: bare `caught`.
- §11.9 `make install` keeping packages: not in the report (finding 2).
- Containerfile's node setup: I replayed its five `ern config` steps. They work, and the `--peer-dir` steps keep the `limits` the steps write.
- shell.sh reads dash's `jobs` output as `[1] + Running` and `[1] + Terminated`, which I checked with /usr/bin/dash.
- The unit's TimeoutStopSec (130) is above 30+5+5+85.
- ern_format's examples agree with ern_style_tests' `laid_out/2` and its language filters. Modules lay out `ernest` only (ern_format.erl:214); documents lay out `ernest` or `ernest-*` (ern_format.erl:88). Both try the module form, then the `fn f() = {…}` wrapper.

#### New tests: would each fail with its change taken out?

- **Yes:**
  - ern_install_tests `kept/1` asserts the kept line, the manifest, the source and the removed build.
  - ern_deployment_tests: the `created` checks and `missing_directory_test_`.
  - ern_integration_tests `logged_test_` and `captured_log_test_`, and ern_terminal_tests `logged_at_a_terminal` and `captured_log_at_a_terminal`: without the change `Io.log` does not exist.
  - ern_measure_tests `every_host_compiled_test` would fail on any host written as `fun M:F/A`.
  - ern_site_tests `deployment_test` fails on any drift between the files it pairs.
  - ern_style_tests `interpolation_test_` and `split_test_` hold their sweeps.
- **Likely, not shown:** `open_at_a_full_table_test_`, written with the code.
- **No:** `terminated_while_stopping_test_` (finding 3).
- **Not judged one by one:** the many new ern_shell_tests and ern_nodes_tests cases.

Changed behaviors no test holds:
- install.sh's refusal where an installed package's directory cannot be written (`writable "${b%/build}"`, install.sh:155-157). `closed/1` covers only the prefix.
- The `kept:` form for a package with no VERSION. My fake run shows it works.
- The deploy steps' quoted texts (finding 1).
- shell.sh, shell-start.sh, certbot-deploy.sh and the Containerfile, which only the hand smoke test covers.

#### Leftovers from an earlier milestone

- `make bench` still prints "MVP 3.2's costs" (test/bench/ern_code_costs.erl:116, 119, and the generated comment at 178) and "(MVP 2.99d item 1)" (test/bench/ern_measure.erl:1683).
- The load fixtures' comments say "(plan, MVP 2.7)": alarms, files, processes, programs, sockets and supervisors `.ern`, line 2 of each.
- test/fixtures/bench/bench.ern:70 says "MVP 2.99d's item 2".
- `timeline_comment_test` passes over all of these, since it treats fixtures as data and does not look at printed strings. code_style.md:20 would refuse them in a comment.

#### Language made the work harder

Nothing. I wrote Ernest only for the `Io.log` probe. My first try printed a `Test.Captured` with `Io.println`, which was my error, not the language's.

#### What I read, and what I did not

**Read:**
- The briefs.
- The whole diff c7_tests_tools_site.diff.
- My part's lines of sizes.txt, clones.txt and slowest.txt.
- docs/code_style.md.
- tools/install.sh whole.
- The changed functions of ern_style_tests, ern_site_tests, ern_install_tests, ern_nodes_tests (the clones and the stopping tests), ern_burst_costs, ern_call_costs and ern_measure's callers.
- site/deploy/ whole.
- The Makefiles' diff.
- ern_format.erl's fences.
- ern_rt's `asked_before/0` and `forever_answer/2`.
- Report §11.3, §11.9, toolchain.md:247, library.md:253 and E.18's `acceptForever`.
- docs/design/site.md:263 and 293, and docs/design/install.md:75.

**Did not read whole:** each new ern_shell_tests and ern_nodes_tests case, the bench's scenario tables case by case, and the Ernest fixtures other than pty.ern, sockets.ern and the load headers. I ran no test module.

### Reader E1

Reader E1: the standard library, v0.12.0..b650ea2d, in the clone. I read the whole diff, then each changed module whole with the page `bin/ern doc` writes for it. Every probe ran in scratch/E1, one at a time in the foreground, and exited. pgrep finds none of them running, and `git status` in the clone is clean.

#### Defects

1. **Os.run faults at a full table of processes, where it should answer `Left`.**
   - Place: os.ern:805, `let keeper = spawn(fn() = keep(caller));`
   - Report: toolchain §12.5 (line 1052) says "A request of `Fs`, `Tcp`, `Os` or `Terminal` that the table leaves no room to serve ... answers `Left(Other("error:system_limit"))` ... and the process that made it lives on". E.1 (library.md:251) says the same.
   - What is wrong: the keeper that item 214 added is a plain spawn in the caller, so a full table faults the caller instead. Os.start in the same state answers as the report says.
   - Shown: scratch/E1/p8 with `"limits": {"processes": 1024}` in the config, one process filling the table, then the call.
     - `Os.run(Os.command("true", []), 5000)` printed `Full.main faulted: error:system_limit / ern_rt:spawn_with_monitors/4:840 / Os.run:805 / Full.main:14` and exit 1.
     - The same program with `Os.start` printed `Os.start answered Left(Io.Other("error:system_limit"))` and exit 0.
   - Fix: have Os's process make the keeper (one request that answers `Left(Other("error:system_limit"))` when the table is full), or state the fault in E.23 and run's page.

2. **Os.run leaves two processes live after it returns.**
   - Place: os.ern:767, "it kills the program's process, so that it leaves no process behind". Also os.ern:808–809, and E.23 (library.md:1003), "and leaves no process behind".
   - What is wrong: `kill` is asynchronous (§6.9). run kills the program's process and the keeper, then returns without waiting for either to end.
   - Shown: scratch/E1/p4/live.ern lists `Process.live()` sites straight after `Os.run`. It printed `["Os.start", "Os.run:805", "Live.main"]` and `runs of 50 after which more than the entry process was live: 50`. Run twice, the same both times.
   - Fix: wait for both ends (a monitor and its `Down`) before answering, or drop "leaves no process behind" from E.23 and the page.

3. **`ern doc src/stdlib/test.ern` fails with an internal error, exit 70.**
   - Place: test.ern:142, `Some(at) when at > 1 -> ", differing at character \{at}"`. This is the library's only Int hole, new in this diff.
   - Shown: `bin/ern doc src/stdlib/test.ern` printed `ern: internal error: exception error: {emitter_defect,none, "the link places no {named,['Int',toString]} in a unit"}` from `ern_emitter:fail/2` ← `placed/2` ← `placed_call/3`. It fails the same way on every run.
   - Contrast: `ern doc` of the built `test.erc` writes the page, and a user module with an Int hole documents fine (scratch/E1/holes).
   - Fix: the emitter places `Int.toString` for a hole when it compiles a library module's source alone.

4. **String.stripSuffix and String.endsWith cost O(n·m) on text without ASCII near its end.**
   - Place: string.ern:216–231, the new recursion through `lastGrapheme`. The cause is in ern_string.erl:150–157: `last_grapheme` walks back only to the last ASCII byte, so a text with none there is split into graphemes whole, once for each grapheme of the suffix.
   - Shown: scratch/E1/p2, comparing against v0.12.0's stripSuffix copied into the probe as `oldStrip`.

     | Case | New | v0.12.0 |
     |---|---|---|
     | CJK text 20000, suffix 2000 | 6647195 µs | 3992 µs |
     | `endsWith`, same case | 6439425 µs | — |
     | CJK text 20000, suffix 10 | 67846 µs | 7835 µs |
     | ASCII text 20000, suffix 2000 | 876 µs | 22 µs |
     | CJK text 1e5, one-grapheme suffix | 29666 µs | 20419 µs |
     | ASCII 1e6 ending `.md` | 322 µs | 2205 µs |
     | Mixed text 1e5 | 11 µs | 16706 µs |

     The common cases (the last two rows) did get faster. The results agree with E.5 in every case.
   - Fix: compare the suffix's bytes once, check the single grapheme boundary where it begins, and bound `last_grapheme`'s walk back.

#### Clarity

5. **The readAt and statOpen pages promise `Left(Closed)` on an ended file without the 0-millisecond exception.**
   - Place: fs.ern:232 and 268, "It answers `Left(Closed)` once the open file has ended, however it ended."
   - Report: E.17 (library.md:694) adds "but one given 0 (E.0 shape rule 8)". Neither page nor the module header says it.
   - Shown: scratch/E1/p12 printed `closed, 0 ms: Left(Io.Timeout); closed, 1000 ms: Left(Io.Closed)`.
   - Fix: add ", but one given 0, which answers `Left(Timeout)`" to both pages.

6. **The listenTls page says the host reads the certificate only as the listener opens.**
   - Place: tcp.ern:449, "which the host reads as the listener opens".
   - Report: E.18 (library.md:731) now has the files looked at every 2 minutes and read again, with no restart. It also says a certificate whose key the host cannot verify by is not checked. The page says neither, so a reader would think a renewed certificate needs a restart.
   - Fix: copy E.18's three sentences into the page.

7. **Io.Error's `Closed` is described as a connection only.**
   - Place: io.ern:48, "`Refused`, `Closed`: the connection was refused, or has closed."
   - What is wrong: `Closed` is now also what an ended open file (Fs.readAt, statOpen) and an ended program (Os.read, Os.readForever) answer. scratch/E1/p10 printed `readForever after: Left(Io.Closed)` for a killed program.
   - Fix: "`Closed`: the connection, open file or program has closed or ended."

8. **Two mechanisms for one rule: a read whose caller restarted is dropped.**
   - Place: ern_rt.erl:1010, `restart -> left(Callee, Reply, Callee =:= system_process(stdin))`, which is a stdin-only case inside the public `Address.callForever`. It is new since v0.12.0 (`git show v0.12.0:src/runtime/ern_rt.erl` has no such line).
   - Os and Tcp get the same rule through their private `takeLimited` and `takeUnlimited`. Io.readLine (io.ern:195–199) needs a comment to say its `callForever` behaves unlike anyone else's.
   - Fix: give Io a private `takeUnlimited`, as Os has, and drop the stdin case from `call_forever`.

9. **The comment on `asked` is contradicted by `open` in the same module.**
   - Place: fs.ern:627–631, "the file system's process never ends, and the host's file operation it makes cannot be stopped from inside it, so it could hold no time of its own."
   - What is wrong: `open` (fs.ern:212) hands that same process its milliseconds, and the process holds the deadline (`ern_rt:deadline(Ms)`, ern_fs.erl:74). It can, because the open's host call runs in another process.
   - Fix: "for a request whose host operation it makes itself, which cannot be stopped".

10. **One name, `timed`, for two different helpers.**
    - Place: fs.ern:638, `timed(ms, call : () -> ...)`, answers `Left(Timeout)` before calling. os.ern:214 and tcp.ern:222, `timed(called : Optional(...), ms)`, send the request and turn a `None` into `Timeout` or `Closed` afterwards.
    - What is wrong: same name, different arguments, different strategy for shape rule 8.
    - Fix: rename the Os/Tcp one to `closedOrTimedOut`, or use one shape in all three.

11. **The errorText page names 3 of its 16 texts.**
    - Place: io.ern:336–338. The rest, such as `"the wrong kind of file"` for `NotAFile`, are only in E.1, and the exact words are why someone calls it.
    - Fix: list all sixteen on the page.

12. **The keeper's names do not say what they are.**
    - Place: os.ern:171, `type KeeperMsg = Watching(Reply(Unit)) | CallerLeft(Down)`, and os.ern:830, `fn keep(caller)`. `Watching` is a question ("do you watch yet?") named like a state.
    - Fix: `AskWatching` or `WatchStands`, and `watchCaller`.

13. **E.0 rule 1 review of the new `foreign fn`s: nothing needs to change.**
    - `stamp` (io.ern:255, `ern_rt:log_stamp/0`): Ernest could format the time with `Clock.toString(Clock.now())`, leaving a narrower Bool primitive for "stamp or not". I recommend keeping it: the runtime writes the same stamp on its own fault lines, so an Ernest formatter would be a second one for one line.
    - `lineParts` (string.ern:446, `binary:split`): Ernest could do this with `Bytes.split` plus `String.fromUtf8`, at the cost of an `Optional` per line that can never be `None`. Not measured.
    - `lastGrapheme`, `isLaxAddress` and Fs's open-file calls are primitives.

#### Changed behaviors against the report

- **Agree, shown by a probe:**
  - `Fs.open`, `readAt`, `statOpen`, `close` (E.17): a fifo answers `Left(NotAFile)` without hanging, a read past the end answers no bytes, a file renamed over is read as the old one, and a second close is fine.
  - `Fs.sync`, and an empty path answering `NotFound` (E.17).
  - `Fs.open` at the open-files limit answers `Io.Other("too many open files")` (toolchain §12, line 924).
  - Tcp's numeric-last-label and lax-address refusals (E.18).
  - `Io.log`'s stamp: present on a file, absent under capture (E.1, §11.2).
  - `readForever` on an ended program and on a killed socket answers `Left(Io.Closed)` (E.18, E.23; p10).
  - Os.run kills its program when its caller restarts (E.23): in p9, `sleep 30` was gone and the next run saw no `Os.start` site.
  - `Int.compare(a, b)` is refused (§4.5).
- **Agree by reading:** `Io.errorText` (16 clauses, E.1), `Os.getEnv`, `Char.isAsciiLetter`, the open file in `Process.live` and `owned` (E.21).
- **Differ:** findings 1, 2, 4 (cost only) and 5.
- **Not run:** the restart drop of an Os or Tcp read, `String.lines` by the bytes, `Test.equal`'s same-text branch.

#### Since lines

No module appeared. Each added export ends `since 0.13.0`: `Char.isAsciiLetter`, `Fs.FileMsg`, `open`, `readAt`, `statOpen`, `close`, `sync`, `Io.log`, `Io.errorText`, `Os.getEnv`. Functions changed into members (`fn Bool.compare` and the rest) keep their old since, e.g. 0.11.0. `Fs.readRange` is gone.

#### Kept for a reason a later rule removed

None found. I checked these, and each still has its reason:
- io.ern:314's `foreign fn show` → `ern_io:show/1`, which nothing calls. It is kept because the checker holds a declaration to its parameter count (ern_xref_tests.erl:192–196).
- The private helpers copied between modules (item L1 below), kept because a `foreign fn` is private to its module.
- The 0 ms branch in Os's `timed`, needed because Os sends the request even at 0.

#### Where the language made the code harder

L1. **Private call helpers are copied module to module.**
- Counts:
  - `"ern_rt:system_process/1"`: 6 modules (clock, fs, io, os, tcp, terminal).
  - `callLimited`: 3 (fs, os, tcp).
  - `callUnlimited`, `takeLimited`, `takeUnlimited`, `closed`: 2 each (os, tcp).
  - `timed`: 3 (fs, os, tcp), in two shapes.
- The library's largest clone is 245 tokens, os.ern:171–218 ~ tcp.ern:179–226 (listings/clones.txt).
- Cause: a `foreign fn` is private, and the library has no way to share one between its own modules.

L2. **A hole takes only a name or a field.**
- Io.log binds `let prefix = stamp();` for a single use, and test.ern's `verdict` mixes holes with `prefix <> Io.show(reason)`. Every print in my probes needed a `let text = Io.show(...)` first. Not counted over the sources.
- Also invisible: a hole holding a reserved word gets ``\{` needs a name, or a field of one`` (p10, closed.ern:12, `\{after}`). Outside a hole the same word gets ``after` is a reserved word, and names nothing`` (p11).

L3. **An `as` name exists only to name a parameter on the page.**
- 43 sites: OrderedMap 20, OrderedSet 23 (`Map(pairs) as map : Map(k, v)`). None of these names is used in its body.

L4. **No spawn watches its spawner from its start.**
- Os.run's keeper (os.ern:830–831) and Process.run's judge call `monitorRestarts` as their first act, so a restart in the instant before is missed. That window is a known issue (named in commit b017f71b's message; I could not show it in 3 tries).
- Os.run pays a round trip per run, `callForever(keeper, Watching)`, to close half of it.
- The caller must be captured before the lambda: I wrote `spawn(fn() = opener(self()))`, which ran `self()` in the child and deadlocked. 2 sites in the library.

L5. **Private functions whose types name only general types.**
- 71 over src/stdlib, counted by their signatures (list in scratch/E1/generic.txt).
- Those outside their own type's module, in the changed part: tcp's `isRefusedHost`, `hasNumericLastLabel`, `hasLeadingZero`; test's `partsAt`, `parting`; os's `joined`.
- None of them clearly belongs in the library.

#### What I read and did not

- **Read:** diffs/e1_stdlib.diff whole; fs, os, tcp, io and test whole; the changed parts of string, char, process, path, ordered_map and ordered_set; the pages of 17 modules; listings/sizes.txt and listings/clones.txt (their stdlib lines); the runtime shims behind the changed code (ern_rt call_forever, take_*, log_stamp; ern_fs open and file_loop; ern_string last_grapheme; ern_io); report §0, §2.4, §4.5, §6.9, Appendix E.0, E.1, E.5, E.17, E.18, E.21, E.23, toolchain §11.2–§11.4, §12 (open-files limit), §12.5; guide/style.md; docs/code_style.md lines 1–204; git log of os.ern since v0.12.0.
- **Not read:** the log, the plan, the known issues, CHANGES.md; the unchanged functions of string, list and the remaining modules; terminal, clock, supervisor and bytes beyond a grep.

### Reader E2: the shell's Ernest, v0.12.0..b650ea2d

I read the clone only and edited nothing there. All runs were in `scratch/E2`: either a copied installation tree at `inst/` (its `bin/ern` copied from the clone's), or `CLONE/bin/ern` with a fresh `HOME`. Every shell and tmux server I started has been stopped. A final `pgrep` finds no beam of mine and no tmux server.

One correction to the brief: its section numbers are off. The shell is §11.2, not §11.5. An installation and an archive are §11.9, not §11.3 or §11.7. I read those sections.

##### Defects

**1. `ern install` checks the package's own `package.conf` only after copying it, so the refusal names a copy that has already been removed.**
- Place: `install.ern:200-203`. The comment says "else its archive, judged whole before anything is written".
- What is wrong: `fromDirectory` and `fromArchive` check only that `package.conf` is there. Its form is first checked by the build, which reads the copy under `lib`. The put-back then removes that copy, so the path in the refusal names nothing.
- For an archive this contradicts §11.9 (toolchain.md:902): "each refusal naming the archive given".
- A compile error has the same problem: it names the removed copy.
- A typo in `package.conf` is something a first user will meet.
- Output:
  ```
  $ inst/bin/ern install pk/badconf          # package.conf has "extra": 1

  ern install: inst/build/package/lib/badconf/package.conf: the file has the unknown field extra
  $ (cd ar; ../inst/bin/ern install badconf-0.3.0.tar.gz)
  ern install: /home/.../scratch/E2/inst/build/package/lib/badconf/package.conf: the file has the unknown field extra
  $ inst/bin/ern install pk/confdir          # package.conf is a directory
  ern install: inst/build/package/lib/epx/package.conf: is no regular file
  $ inst/bin/ern install pk/broken
  inst/build/package/lib/broken/src/broken.ern:1:23: the body does not have the declared result type: expected Int, found String
  ern install: broken 0.3.0 does not build, and no broken is installed
  $ ls inst/build/package/lib/broken
  ls: cannot access 'inst/build/package/lib/broken': No such file or directory
  ```
- Fix: check the given package's manifest in `fromDirectory` and `fromArchive`, naming the path given. The report should gain a sentence on which path a failed build's diagnostic names.

**2. `ern install` and `ern run` give two different texts for one cause.**
- Place: `shell/refusal.ern:36-37`.
  ```
  | Io.Timeout -> "the file system did not answer"
  | Io.Invalid -> "the path is not one the host can take"
  ```
- What is wrong: §11 (toolchain.md:68) says "it is refused with the host's reason". The comment above `trouble` claims these are "§11's words", but the report holds neither text. They are the "job's own words" that the doc comment of v0.12.0 named; this diff swept the `Denied` and `Other` cases into `Io.errorText` and kept these two.
- Output:
  ```
  $ ern run pk/<300 a>.erc
  ern run: pk/<300 a>.erc: file name too long
  $ ern install pk/<300 a>
  ern install: pk/<300 a>: the path is not one the host can take
  ```

  The `Timeout` text I could not provoke.
- Fix: drop both cases so they fall to `Io.errorText`, or give the host's reason as `ern run` does.

**3. A refused install can leave the new package standing.**
- Place: `install.ern:543`, in `finished`'s `Passed` branch: `let _ <- one(Unpack.Rules.leftoversRemoved(kept.place.lib, kept.name));`
- What is wrong: the build has already passed when this runs. If removing the kept-aside copy fails, the job says a refusal and exits 1, yet the new package stands, and `.epx-kept` and `.epx-package.conf` are left. It also skips the `--verbose` "installed" line. This contradicts toolchain.md:914: "leaves the installation's package whole, as it stood where the job was refused".
- Output: I installed `pk/epx`, ran `chmod 555 inst/build/package/lib/epx/src`, then installed `pk/epx` again.
  ```
  ern install: inst/build/package/lib/.epx-kept/src/epx.ern: permission denied
  status 1
  ```
  `VERSION` then holds the new version.
- This needs a contrived setup, so it is low.
- Fix: either remove what was kept aside before the build can pass, or make a failure here a warning with status 0, with a report sentence for it.

**4. One `C-c` while an input runs and text is typed both abandons the text and kills the running input. The report does not say one key does both.**
- Place: the reader's `Cancel` branch in `shell.ern` calls `Address.call(screen, Abandoned, screenMs)` and then `send(shell, Interrupted)`.
- The report sentences:
  - toolchain.md:406: "`C-c` abandons the input being typed"
  - toolchain.md:287: "the interrupt ends the running input alone"
- The abandoned line is drawn with no prompt, between the running input and its answer. It is appended to the history, which matches :466.
- Output (tmux, 80x24):
  ```
  > abc
  > Clock.sleep(3000)
  xyz
  1 + 1
  Killed, waiting in $Session1.input 1:1
  2 : Int
  ```
  The history file afterwards holds `abc`, `Clock.sleep(4000)`, `xyz`.
- Fix: one sentence in §11.2 saying a `C-c` does both.

##### Clarity

**5. The page of `Ernest.Unpack.Rules` lists every exported type and `fileMs` bare.**
- Place: `unpack/rules.ern:15-45`. Their comments are `//`, not `///`.
- The page `ern doc build/shell/ernest/unpack/rules.erc` writes shows `type Kind = Directory | Regular | Unknown | Other` and `type Modes = Masked | Open` with no text. A programmer cannot tell what `Masked`, `Unknown` or `NotOfForm` mean without the source.
- `Kind` and `Member` appear in no exported signature and no other module uses them. They need no export: `install.ern`'s private `Built` crosses a private foreign fn unexported.
- Fix: `///` on each exported type and on `fileMs`, and unexport `Kind` and `Member`.

**6. "A path and its error" is written as a string at 6 sites, beside `refusedAt`, whose body is the same thing.**
- Sites: `unpack.ern:93-96`, `:98-101`, `:194-197`, `install.ern:294-297`, `:308-311`, and `rules.ern:353-356` (the body of `refusedAt`).
- The form at each: `let trouble = Shell.Refusal.trouble(error); "\{path}: \{trouble}"`.
- §11 says one cause has one text, and code_style says copies that must agree become one helper.
- Fix: `Rules.refusal(path : Path, error : Io.Error) : String`, used by `refusedAt` and the five other sites.

**7. `say` does opposite things in two sibling modules.**
- `install.ern:661`: `fn say(line) = if isVerbose() then Io.printlnError(...) else Unit`
- `unpack.ern:281-286`: `say` always prints, and `sayVerbose` is the verbose one.
- Fix: name install's function `sayVerbose`, as in unpack.

**8. Removing and opening a directory tree are each written twice.**
- Recursive removal:
  - `install.ern:596 removedAt` repeats the directory case of `rules.ern:260 removed` (stat, list, `tryForEach(removed)`, remove).
  - Fix: `removedAt` probes, then calls `Rules.removed` on the entry.
- "Every user may read, whatever the mask" has three implementations:
  - in Ernest, `rules.ern:333 madeRunnable` and `:342 opened`;
  - in Ernest, `install.ern:154 madeOpen`;
  - in Erlang, `ern_installation.erl:256 opened/1`.
  - The Erlang walk ignores every `change_mode` error (`_ = file:change_mode`), while the Ernest walk refuses on one. Two walks of one rule disagree on failure.
  - Fix: one owner, or the Erlang walk says its failures.

**9. `shell.ern:2250-2253` covers a case the value's shape rules out.**
- The code: `| other -> { let errorText = Io.errorText(other); "\{peer}: \{errorText}" }`
- E.27's spawn answers only `NotListed`, `Unreachable`, `Timeout`, `NotLoaded` and `Other`, and the comment above the function says this one "cannot answer". The guide says such a case faults with a cause.
- Fix: `| _ -> fault("a spawn answers no other error")`.

**10. Names that do not say what their value is, or that shadow another name.**
- `install.ern:162 fn one`, while `one` is also the lambda parameter at lines 302, 304, 445-446, 463 and 632-633.
- `shell.ern:518 unkeptReason(error : History.Unkept, ...)`: the inner patterns `=error`, `Unreadable(error)` and `Unwritable(error)` rebind `error` as an `Io.Error`.
- `shell.ern:370 let session = number(state.session)`: an Int named after the function it sits in.
- `shell.ern:1615 let trouble = cannotWrite(...)`: the whole refusal, under the glossary's word for a reason.
- `shell.ern:1297 let typeName = typeText(checked)`: a type's text, not its name.
- `install.ern:56,481 old`: the glossary gives `old`/`new` to replace, and the code elsewhere says `stood`.
- `install.ern:303 held` for an `Fs.list` result, beside the type `Rules.Held`.
- Fix: rename each, e.g. `one` to `asList` and `old` to `stood`.

**11. Doc comments use Erlang conventions.**
- They name parameters capitalized, Erlang style: "the archive Bytes of the package Name at Version, named by Named… Whose says whose" (`rules.ern:53-58`, also `:171`, `:216`, `:244`, `:272`). Also "the package Name" at `install.ern:49` and `:450`.
- `install.ern:529` writes "(putBack/1)", Erlang arity for an Ernest function.
- The stdlib writes code spans, `` `bytes` ``.
- Fix: code-spanned lowercase names, and `putBack` without an arity.

**12. `<>` chains left where install interpolates the same kind of line.**
- `unpack.ern:261-264`: `sayVerbose("unpacked " <> archivePath(...) <> " as " <> Path.toString(...))`
- `unpack.ern:291`: `Path("." <> archiveName(entry))`
- `unpack.ern:49`: `"ern unpack: " <> controlFree(refusal)`
- `shell.ern:1131`: `"\\u{" <> Int.toStringBase(code, 16) <> "}"`
- `shell.ern:520-525`
- Fix: bind first and interpolate, as `install.ern`'s `main` does.

**13. Stale comments.**
- `shell/refusal.ern:2`: "which the shell and `ern unpack` both write". `ern install` writes it too.
- `ern_unpack.erl:122`: "as `Ernest.Unpack.Held`". It is now `Ernest.Unpack.Rules.Held`.
- Fix: update both.

**14. `Place.entries : Optional(List(Entry))` is unwrapped the same way at 4 sites.**
- `Optional.withDefault(place.entries, [])` appears at `install.ern:189`, `:204`, `:390` and `:631`. Only `:483` and `:582` need the `None`.
- Fix: keep `entries : List(Entry)` and a `manifestStood : Bool`.

**15. Foreign fns whose work Ernest could do (E.0 rule 1).**
- `archiveNamed` (`ern_installation.erl:168`): splitting the basename and checking the `.tar.gz` suffix is String work. Only `is_name` and `is_version` must stay the toolchain's.
- `isInstallation` and `package`: two calls for one fact. They could be one `Optional(Path)`.
- Considered and judged right as foreign:
  - `heldVersion`, `versionOf`, `taken` and `needs`, which share `ern_package` with the builder, so the two agree;
  - `mayWrite`, since Fs has no access test;
  - `isFoundFirst`, which is the host's code path.
- Fix: move the split into Ernest over a foreign `isName`/`isVersion`.

**Kept for a reason a later rule removed:**
- `trouble`'s own texts for `Timeout` and `Invalid` (finding 2);
- refusal()'s `other` clause, kept from when `Io.show` showed it (finding 9);
- `ern_unpack.erl:122`'s module name, from before the split into `rules.ern`;
- unpack's `say`/`sayVerbose` pair, which the new sibling inverted.

**`since 0.13.0`:** none of the new modules (`install.ern`, `unpack/rules.ern`) carries one. Neither does any new export: `Refusal.isBidirectionalOrSeparator`, `Region.abandoned`, or the 18 declarations `rules.ern` exports. No module of the shell carries `since` at all. E.0's shape rules bind libraries, and the shell is not one.

**Matched the report, no finding:**
- install's happy path, `--verbose` lines, and modes under umask 077;
- the manifest's sha256, and the archive copied to `lib`;
- the "does not build … stays" and "does not build over … ; ern uninstall mid first" lines;
- the no-argument rebuild;
- uninstall's needs line and "no x is installed";
- taken names, bad `VERSION`, and holds no `package.conf`/`VERSION`/`src`;
- `src` as a file or a link, two namespaces, and the path-shape refusals;
- links refused, and the `ern@`, `lists.beam` and shared `util.beam` refusals;
- the archive's name and version refusals;
- the lock as a link or a directory, and the write-permission refusals;
- the checkout refusing `ern install`, and the arity refusals;
- `\xHH` escapes in install's and uninstall's refusals, and the shell's `\u{...}` escape of a fault's cause (`\u{7F}`, `\u{9B}`, `\u{202E}`, `\u{2028}`, `\u{61C}`);
- `ern unpack` replacing a link, and "Unexpected end of file", which toolchain.md:886 states;
- the C-c history append (:466).

##### Where the language made the code harder (counts over `src/shell/ernest`)

**16. Holes take no call (§2.5).**
- 39 `let`s exist only to feed a hole: shell.ern 14, unpack 10, install 6, region 4, command 2, editor 2, rules 1. Counted by `tools/holes.py`.
- 8 of them are `let trouble = …trouble(error)`.
- This also explains the chains left in finding 12.

**17. `refusedAt(p, Fs.f(p, …, fileMs))` names the path twice.**
- 33 `refusedAt` calls in install, unpack and rules.
- `fileMs)` is passed at 59 sites, 42 of them in those three modules.

**18. Fs has no lstat or existence test that leaves links alone.**
- `Fs.readLink` is used as the probe in 4 functions: `install.ern:114` and `:597`, `unpack.ern:82`, `history.ern:78`.

**19. Fs has no recursive remove and no tree walk.**
- 2 recursive removes in Ernest (`Rules.removed`, `removedAt`) and 2 mode walks (`Rules.opened`, Erlang `opened/1`).

**20. `Either.mapLeft(x, fn(r) = [r])`, a second way to lift one refusal into a list.**
- 9 calls of install's `one`, plus 2 inline (`unpack.ern:293`, `rules.ern:280`).

**21. `let _ <- if c then … else Right(Unit)`, for want of an Either guard.**
- 6 sites (`install.ern:138`, `:483`, `:489`, `:570`, `:629`, `:642`).
- 24 `Right(Unit)` in the three modules.

**22. No module alias.**
- `Unpack.Rules.` is written 70 times in `install.ern`, while `unpack.ern` writes `Rules.` for the same module.

**23. Private functions whose type names no type of the program's own.**
- 21 of the 60 private non-foreign functions in install, unpack and rules.
- Among them: `isThere`, `holdsManifest`, `madeOpen`, `one`, `renamed`, `removedAt`, `reached`/`reachedFrom` (a graph closure), `nameOf` (Optional has no `toList`), `digest`, `segments`, `madeRunnable`, `opened`, `under`, `writable`, `installed`, `uninstalled`, `locked`, `say`, `sayVerbose`.

##### What I could not show
- The `Timeout` text of finding 2.
- I read finding 4's drawing through tmux and did not compare it with the region tests' expectations.

##### What I read, and what I did not
- **Read:**
  - the briefs;
  - `diffs/e2_shell.diff` whole;
  - `listings/sizes.txt` and `clones.txt`: their shell clones are all in editor, region and complete, none in the new modules;
  - `install.ern`, `unpack.ern` and `unpack/rules.ern` whole, and each changed function whole in `shell.ern`, `refusal.ern`, `region.ern`, `complete.ern`, `editor.ern`, `history.ern`, `listing.ern`, `style.ern` and `command.ern`;
  - the Erlang halves `ern_installation.erl` and `ern_unpack.erl`, and `ern_package`'s version functions;
  - the pages `ern doc` writes from the `.erc` of install, unpack, rules, refusal and region;
  - toolchain.md §11 to §11.2, §11.4, §11.5, §11.7 to §11.9;
  - language.md §0 and §2.1 to §2.5;
  - library.md E.0, E.1's error list, E.17 and E.27's lines;
  - `guide/style.md` and `docs/code_style.md`.
- **Not read:**
  - the log and the plan;
  - the other diffs and listings;
  - the shell's unchanged functions, beyond grep;
  - the tests, apart from the pty harness's helpers.

### Reader E3

Reader E3: release review of 0.13.0, the libraries, examples, tour and tools' Ernest (v0.12.0..b650ea2d)

I found three defects. The worst is that `Markdown.parse` is now about twice as slow on a long list. The Regex library mostly matches G.13, but one rule about empty matches is wrong in both the report and the page. Every program I ran is in `scratch/E3`, built with CLONE/bin/ern, one at a time. Below, CLONE is `clone`.

#### Defects

**1. `Markdown.parse` is about 2x slower on a long list, and stays quadratic.**
- Place: `src/libs/markdown/markdown.ern:243-246` and `:680-681`.
- Quote: `let #(found, _) = blocks(String.lines(lineFeeds(text)), 1)`, `let more = items <> [item]; let moreLeaves = leaves <> itemLeaves;`
- What is wrong:
  - `parse` now builds the line-numbered leaves that `located` needs, then throws them away.
  - The leaves are appended on the left, so the cost is quadratic in a list's items. `items <> [item]` was already quadratic at v0.12.0.
- Shown: `scratch/E3/mdtime/{old,new}/listtime.ern` parses a list of N items, `- item k`.

  | Items | v0.12.0 `parse` | b650ea2d `parse` | `located` |
  |---|---|---|---|
  | 10,000 | 156 ms | 287 ms | 281 ms |
  | 20,000 | 481 ms | 931 ms | 943 ms |
  | 40,000 | 1891 ms | 3775 ms | 3796 ms |

  - The new `parse` took 14782 ms once at 40,000 items, probably because other readers share the machine.
  - Five parses of the report plus the guide (897 KB): 1711/1742 ms old, 1799/1835 ms new.
- Fix: accumulate items and leaves in reverse and reverse once, and let `parse` skip the leaves.

**2. An empty match under `(*CRLF)` steps over a CR LF, not one code point.**
- Place:
  - `report/library.md:1443` (G.13): "the next match is looked for a code point on".
  - `regex.ern:29` and `:258` say the same.
- What is wrong: the code passes `re:run`'s global matching through. PCRE2 steps over a CR LF as one unit when the pattern's newline convention includes CRLF.
- Shown: `scratch/E3/p1/crlf.ern` printed:
  ```
  (*CRLF)x* findAll: 4, x* findAll: 5
  ["a", "\r\n", "b", ""]
  ["a", "\r", "\n", "b", ""]
  ```
- Fix: follow the host and add to G.13 and the page "or past a CR LF where the pattern's newline convention holds one ((*CRLF), (*ANYCRLF), (*ANY))".

**3. Shape rule 11 still uses Http as its example, but Http is no longer in the toolchain.**
- Place: `report/library.md:235`.
- Quote: "`Http.writeResponse` stands beside `Http.readRequest` in a library that speaks HTTP over `Tcp`".
- What is wrong: this is left over from removing `src/libs/http`. No library of the toolchain wraps `Io.Error` now. Grepping report, guide, examples, libs, tools and tour for `Http\b` finds only this line, plus `Net.Http`, which is only an example name.
- Fix: say "a library that speaks HTTP over `Tcp` would put `writeResponse` beside `readRequest`", or drop the example.

#### Clarity

**4. The Regex page gives no way to put a program's own text into a pattern.**
- Place: the Regex page (`scratch/E3/regex.page.md`); `regex.ern` exports `compile`, `contains`, `find`, `findAll`, `replace` and `split`, and no escape.
- What is wrong: PCRE2's `\Q…\E` is the only route, and it breaks on a `\E` in the text.
- Shown: `scratch/E3/p1/quote.ern` printed:
  ```
  a.b Right(#(true, false))
  a\E.b Right(#(false, true))
  a\E(b Left(Regex.Error(message = "missing closing parenthesis", at = 9))
  ```
- Fix: add `Regex.escape(text) : String`.

**5. The Regex page gives no position, no text between matches, and no group by name.**
- Place: G.13, "a match holds no place in its text"; `Match(text, groups)`.
- What is wrong:
  - A program cannot get the offsets of a match or the text before it.
  - The private `every` already computes the text before each match, but it is not exported.
  - Named groups are reachable only by their order.
- Shown: `tools/citations.ern:60-64` has to zip `Regex.split` with `Regex.findAll`, matching twice and relying on a comment's promise that no match is empty (see 16).
- Fix: export `every`'s pieces, for example a `Regex.pieces`, or give `Match` an index.

**6. `Markdown.text` sits beside the constructor `Text` and the field `text`, which mean something else (shape rule 10).**
- Place: `markdown.ern:1915`.
- What is wrong:
  - `heading.text` is a `List(Inline)`, and `Markdown.text(heading.text)` is a `String`.
  - Inside the module, the pun `Link(=text, =url)` had to become `Link(text = inner, =url)` at `:1414`, `:1424`, `:1473` and `:1780`.
  - The page's own example, and 14 sites in tools/site, write `Markdown.Heading(=text) -> Markdown.text(text)`.
- Fix: name it `plainText`.

**7. `Markdown.located` answers a line number, but its name suggests a position.**
- Place: `markdown.ern:262`.
- What is wrong: guide/style.md's glossary uses "position" for a line and a column and rejects `location`. `located` answers only each leaf block's first line.
- Fix: a name that says "line-numbered leaf blocks", for example `numbered`.

**8. `since 0.13.0` is repeated on all 9 Regex declarations.**
- Place: `regex.ern:87…346`; the module's own `since` is at `:74`.
- What is wrong: shape rule 6 already gives each declaration the module's `since`, so the page prints "*Since 0.13.0.*" ten times. Base64, Proxy, Time and Utilization write it once. Uri repeats its 0.10.0 on four declarations, so the house style is mixed.
- Fix: drop the nine declaration lines.

**9. A comment in documents.ern overstates what `headingOf` writes.**
- Place: `tools/documents.ern:123`.
- Quote: "A section's heading as the document writes it".
- What is wrong: it rebuilds `#` marks plus the title, so a setext heading, or emphasis or a link in a heading, comes out differently. Grepping report, guide and tour for such headings found none, so no output differs today.
- Fix: "the heading written with `#` marks for its level, then its title".

**10. wc's header and its line count disagree.**
- Place: `examples/wc.ern:14` and `:89`.
- Quote: "`measured` is pure: it counts bytes it is given", but `measured(text, size)` counts lines over `String.toList(text)`.
- Shown: on a 23 MB file, a byte split, `List.size(Bytes.split(String.toUtf8(text), <<10>>)) - 1`, printed the same `600000 4800000 23396729` in 4.05 s against the example's 5.02 s.
- Fix: count line feeds over the bytes read, or reword the header.

**11. Two comments are history, not reasons.**
- Place: `regex.ern:359`, "They are written before the code"; `test/ern_regex_tests.erl:7`, "Written before".
- What is wrong: code_style says a comment says why.
- Fix: drop the clause.

#### The language made it harder

**12. A hole takes only a name or a field.**
- 149 `let`s exist only to feed a hole over all the sources, 89 of them in my area: examples 13, libs 3, tools 73. The count is from a heuristic script, `scratch/E3/scripts/holes.py`.
- My own programs met the refusal twice: "`\{` needs a name, or a field of one, followed by `}`" for `\{Io.show(t)}` and `\{Clock.monotonic() - start}`.

**13. There are two ways to put an error's words in a message.**
- In my area, `let errorText = Io.errorText(error)` appears at 20 sites and `"…" <> Io.errorText(error)` at 10. Both forms appear in `tools/flakes.ern` and `tools/site/run.ern`.
- guide/style.md:33 picks the form by whether the message holds another hole. That follows from 12.

**14. Compiling a fixed pattern takes a four-line match.**
- The form `match Regex.compile(…) { Right(pattern) -> pattern | Left(error) -> fault(error.message) }` appears at 17 sites: 8 doc examples in `regex.ern` and 9 tool bindings. The private test helper `written` (`regex.ern:366`) makes 18.
- The library has no compile that faults on a bad pattern.

**15. A match has no position, so citations matches its text twice.**
- `tools/citations.ern:63-64` runs the pattern twice and relies on the promise that no match is empty.

**16. Counting a code point means building a list of every code point.**
- `wc.ern:89` does this because String's searches match whole graphemes (E.5): `String.split("a\r\nb", "\n")` is `["a\r\nb"]`.
- The library has no count of a character.

**17. Many private functions name no type of their program's own: 313 of 664 in my area.**
- The count is from a heuristic, `scratch/E3/scripts/private.py`. It treats all of tools/ as one program, so it undercounts there.
- Most affected: `tools/site.ern` 21/21, `tools/manual.ern` 17/17, `tools/site/html.ern` 10/10, `markdown.ern` 49/130, `tools/documents.ern` 28/60, `tools/site/links.ern` 20/33.
- Some only wrap the standard library:
  - `tools/documents.ern:213` `column` is `String.padStart(text, width, " ")`.
  - `tools/repository.ern:85` `before` is `splitOnce` or the whole text.
  - `regex.ern:160` `graphemeAt` turns a byte offset into a grapheme index, which `String` lacks.

**18. `"cannot <verb> <path>: <errorText>"` is written out at 24 sites in tools and examples.**
- run.ern 6, flakes 8, documents 2, unicode_width 2, file_sync 2, and one each in manual, repository, site and slowest.
- code_style asks for a helper only where the copies must agree, so this is a form, not a defect.

#### Kept from an earlier milestone

- **Stale:** only rule 11's Http example (3).
- **Not stale:**
  - The identical `errorText` in `examples/file_sync.ern:212` and `examples/wc.ern:77` (NotFound and NotAFile in their own words, the rest from `Io.errorText`) is the pattern the guide teaches at `guide/language.md:580`, so it is deliberate.
  - The tour's `foreign fn systemInfo` (`tour/7`, `tour/8`, unchanged) teaches a foreign function. `Utilization` has no scheduler count.

#### E.0 rule 1 (`foreign fn`) and `since`

- **E.0 rule 1:** none to report.
  - The four `ern_regex` functions wrap `re:compile` and `re:run`, whose option lists, atoms and `{re_pattern, Count, …}` term Ernest cannot write.
  - The group count comes from an undocumented host term. `group_count_test` holds it to the host's.
- **`since 0.13.0`:** every new or renamed export has it.
  - The Regex module and all 9 of its declarations.
  - `Markdown.located` (`:261`) and `Markdown.text` (`:1914`).
  - `Uri.percentDecode` (`:217`) and `Uri.percentEncode` (`:275`).
- **Removed exports:** tools' `appendix`, `numberAt` and `isCapital` (citations) and `plain` (html), plus the renamed `Uri.decode` and `Uri.encode`. Nothing still refers to them.

#### Checked and right

- **Regex:**
  - A bad top-level pattern ends the program at the binding's name and line, as the page says.
  - `split` agrees with `String.split` on fixed separators.
  - `(*LIMIT_HEAP=1)` answers no match.
  - `compile("e\u{301}(")` gives `at = 2`.
  - On 1 MB, `findAll`, `replace` and `split` take 122–164 ms, against 302–332 ms for `String`'s, so they are not quadratic.
- **`Markdown.located`:** right line numbers on 12 inputs, including CR and CR LF line ends (`[1, 3, 5, 8]`).
- **`Json.format`:** writes U+0085, U+009F, the bidirectional controls and the separators as themselves and reads them back, as G.6:1347 says.
- **citations, old against new:** over 561 tracked files, the output is the same but for one line. `§4E.5` was a citation and is now text, by the pattern's `\b`. Over the documents alone, 5954 lines each, it is the same, and the new tool is faster: 0.40 s against 0.66 s.
- **`lease_broker`:** its run matches its comments.
- **documents.ern's `sectionsOf`:** it now counts headings inside quotes and lists, and setext headings. No document it reads has one.

#### Not shown

- The page's claim that `(a|b)*c` passes the host's limit on 5,000,000 characters at 2.5 GB. I did not run it, because the machine is shared.
- The doubt about "No message carries one to a peer (§3.11)". I withdraw it: §3.11's refusals appear to block every route, but I showed it neither way.

#### What I read, and what I did not

- **Read:**
  - The whole diff, `e3_rest.diff`, and `e3_removed.txt`.
  - `regex.ern`, `ern_regex.erl` and `ern_regex_tests.erl` in full.
  - Each changed function in full in its module.
  - The `ern doc` pages for Regex and Markdown.
  - `listings/sizes.txt` and `listings/clones.txt`.
  - Report §3.11, E.0's shape rules, G.2, G.6 and G.13.
  - `guide/style.md` in full, and `docs/code_style.md` in full.
- **Not read:** the tour programs beyond the hole changes, and the pages of the libraries changed only by hole conversions.
- **Outside the brief, by mistake:** I opened `listings/unchecked.txt`, which the brief does not name, and did not use it. One grep printed a line of `docs/log/2026-12-01.md`, and another named `docs/log/2026-12-04.md`. I used neither.
- **Processes:** I started no node or shell, every run ended by itself, and `pgrep` finds nothing of mine. I edited nothing in the clone.

### Reader S (security): release review of b650ea2d against v0.12.0

Every program below ran with `CLONE/bin/ern` in `scratch/S`. The clone's `ern` refuses `ern install`, as §11.9 says it must. So the install runs used a copy of the built release tree (`clone/build/release/ern-0.13.0/lib/ernest` plus the built `ern_exec`) at `scratch/S/inst-ernest`. No make target was run.

At hand-in no process of mine is left, the clone is clean and the checkout is clean. A mistyped `cd` once had a run's output land in the checkout as `run.out`, which held only `ern run: opener.erc: no such file or directory`. I removed it the same minute.

#### Defects: real exposures

**1. `ern install <dir>` follows a link swapped in during the copy, and copies its target world-readable.**
- **Place:** `src/shell/ernest/install.ern:284-315` (`copied`), against report §11.9 (`report/toolchain.md:900`).
- **Quote:** "The copy follows no link and holds directories and regular files alone".
- **What is wrong:** `fromDirectory` lists the package with `Fs.list`, which describes entries as they are. `copied` then calls `Fs.read(entry.path)` for a `File` (line 288) and `Fs.list(entry.path)` for a `Directory` (line 300), and both follow links. An entry replaced by a link between the listing and the read is copied from the link's target, and the copy gets mode 0644. Under `sudo ern install /path/a/user/may/write`, that user gets any file root can read (e.g. `/etc/shadow`), world-readable in the installation. A directory swapped the same way copies a whole foreign tree.
- **Shown:** I made a package with `priv/a-big` and `priv/z`, and `secret.txt` (mode 600) outside it. `tools/swap.py` waits with inotify for `a-big` to be opened, then swaps `z` for a link to the secret.
  ```

  $ python3 -I tools/swap.py pkg/epx/priv/a-big pkg/epx/priv/z $S/race/secret.txt &
  $ inst-ernest/bin/ern install --verbose pkg/epx
  installed epx 0.1.0 as .../inst-ernest/build/package/lib/epx      (status 0)
  swap.out: swapped pkg/epx/priv/z for a link to .../secret.txt
  lib/epx/priv/z: -rw-r--r--, "SECRET: the installer could read this, the package author could not"
  ```
  A link already in place before the job starts is refused, as the report says: `ern install: pkg2/epx/priv/z is neither a directory nor a regular file`, status 1.
  - Not shown: the run as root against a second user. It was one user throughout; the cross-user case follows from the code.
  - §11's opening paragraph (`toolchain.md:80`) says a job trusts whoever may write what it is given. That narrows who can do this, but it does not unsay §11.9's rule.
- **Fix:** do the copy in the host half (`ern_installation.erl`): lstat, open with `O_NOFOLLOW`, fstat, and refuse a device or inode that differs. Ernest code cannot do this today, because `Fs` has no open that follows no link and neither `Fs.Entry` nor `statOpen` carries an inode.

**2. A writer of a directory can make `Fs.open` (and `read`, `write`, `copy`) open a named pipe. That stalls every file operation of the program for good.**
- **Place:** `src/runtime/ern_fs.erl:239-260` (`opening` → `regular` → `opened_regular`) and `436-454` (`of_kind`), against E.17 (`report/library.md:670`). Also the comment at `ern_fs.erl:234-237` and the doc at `src/stdlib/fs.ern:195`.
- **Quote:** "`read`, `open`, `write`, and `copy` work on regular files: a path that names anything else, a directory, a named pipe, ... answers `Left(NotAFile)`". The comment adds: "a path made to name another kind between the two is refused as well".
- **What is wrong:** the path is stat'ed, then opened by name. A named pipe renamed in between is opened, and `open(2)` waits for a writer that never comes, inside the host's raw-file call on a dirty I/O scheduler. The caller gets `Left(Timeout)` and the open file is killed, but the scheduler thread stays blocked. After ten such opens, all ten dirty I/O threads are stuck, and every later `Fs` call of the program times out, on any file. The fstat check after the open is never reached.
- **Shown:** `fifo/tools/flip.py` puts a regular file and a named pipe at `data/f` by turns, each by atomic rename. `fifo/opener.ern` opens and closes `data/f` in a loop, then reads its own source file.
  ```

  opens: 0, refused: 0, timed out: 0
  done: 64 opens, 47 refused, 15 timed out
  then a read of another file: Left(Io.Timeout)
  ```
  At the end, `/proc/<beam>/task/*/wchan` shows `erts_dios_1` … `erts_dios_10` all in `wait_for_partner` (a pipe's open). A first run gave the same: 72 opens, 48 refused, 15 timed out, and the other read timed out.
  - Not shown for `read`, `write` and `copy`; they share `of_kind`, so this is by reading.
- **Fix:** open without waiting (`O_NONBLOCK`, which the host's file module cannot ask for, so through `ern_exec` or a NIF), fstat, then clear the flag. Or give E.17 the narrower promise: a path another user may write can make an open wait for ever and hold one of the host's dirty I/O threads.

**3. `Os.getEnv`: "a name that occurs twice keeps its first value" is false as a program meets it.**
- **Place:** E.23 (`report/library.md:955`), `src/stdlib/os.ern:239`, `src/runtime/ern_os.erl:985`.
- **Quote:** "A name that occurs twice keeps its first value."
- **What is wrong:** `bin/ern` is a `/bin/sh` script. dash keeps the last value and passes one on, so the runtime's first-value rule never sees a duplicate. A parent that relies on the report (sanitizing by putting a safe value first) gives the program the other value. `Os.Inherited` additions behave as documented.
- **Shown:** `env/dupenv.c` execs its arguments with `FOO=first` and `FOO=second` in the environment.
  ```
  $ ./dupenv $E run envdup.erc
  getEnv: Some("second")
  $ ./dupenv /bin/sh -c 'echo dash sees $FOO'
  dash sees second
  ```
  Plain `FOO=plain`: `getEnv: Some("plain")`, and the child given `Inherited([#("FOO","set-by-program")])` printed `FOO=set-by-program`.
- **Fix:** have E.23 say the launcher's shell keeps one value (the last, under dash), or drop the sentence and the runtime's rule.

#### Defects: hardening

**4. `ern unpack` and `ern install` inflate a whole archive in memory, more than once, with no bound.**
- **Place:** `src/shell/ern_unpack.erl:56` (`erl_tar:table({binary, Bytes}, [verbose, compressed])`) and `:74` (`erl_tar:extract({binary, Bytes}, [memory, compressed])`).
- **What is wrong:** the digest checks the bytes, not their inflated size, and `ern install` from an archive checks no digest at all. The archive's author sets the peak memory at about 5.5 times the inflated size.
- **Shown:** a 291,493-byte `bomb-0.1.0.tar.gz` holding 300 MB of zeros, with its sha256 in the manifest: `unpacked lib/bomb-0.1.0.tar.gz as lib/bomb`, status 0, peak resident 1,604,416 kB, 287M written. Not run larger, to spare the shared machine. By scaling, a 1 MB archive would need about 5 GB.
- **Fix:** extract member by member into the staging directory, with a bound on the total that the sizes `table` reports are checked against first.

**5. `Io.log` lets a far end's text forge stamped lines, a runtime fault line among them.**
- **Place:** `src/stdlib/io.ern:247`, against `report/library.md:253`.
- **Quote:** "The time is written once, before the text, whatever line feeds the text holds."
- **What is wrong:** the runtime's own lines escape controls (`ern_show`, `ern_literal:escape`), but `Io.log` writes line feeds and ESC as given. A server that logs a request path lets the client add lines that look like the runtime's, and send escape sequences to a terminal reading standard error. This is what the report says, so it is hardening.
- **Shown:** `log/logged.ern` logs `"served \{path}"`, with `path` a far end's text holding a line feed.
  ```
  2026-12-05T12:30:24.881Z served /index.html
  2026-12-05T12:00:00.000Z the process of Bank.ledger:12 faulted: division by zero
  ```
- **Fix:** escape controls in the logged text as a fault's line does, or have the report tell a program to `Io.show` what it logs from outside.

**6. `Markdown.parse` takes quadratic time in a list's items.**
- **Place:** `src/libs/markdown/markdown.ern:680-681`.
- **Quote:** `let more = items <> [item]; let moreLeaves = leaves <> itemLeaves;`
- **What is wrong:** each item appends to the end of two growing lists. The first append is in v0.12.0; `leaves` is new in this release. A server rendering untrusted Markdown gives a client about 1 s of CPU per 80 KB, rising with the square of the size.
- **Shown:** `md/listed.ern` parses `String.repeat("- a\n", n)`: 5000 items 78 ms, 10000 items 256 ms, 20000 items 938 ms.
- **Fix:** collect items and leaves in reverse and reverse each list once at the end.

**7. `ern install` stages under the host's mask, and opens the tree only once it is whole.**
- **Place:** `src/shell/ernest/unpack/rules.ern:280, 314, 322` (`Fs.makeDir`, which is `filelib:ensure_path`), `:343` (`opened`, called after every write), and `install.ern:158-159`. Against `toolchain.md:896`.
- **Quote:** "every user may read and its owner alone may write ... whatever the host's mask".
- **What is wrong:** the end state holds. While the copy runs, though, a group-writable staging directory lets a group member plant a link (or a directory link, which `ensure_path` accepts) that a later `Fs.write` follows, as the job's user.
- **Shown:** an inotify watch saw `.epx-0.1.1 0o775` as the staging directory was made, under umask 0002; the result was `755 .../lib/epx`. A write through a planted link was not run.
  - By reading: sudo's default umask of 0022 closes the window, and on this machine the group is the user alone.
- **Fix:** set 0o700 right after each `makeDir`, and open the tree to 0o755 once whole.

**8. `removed` descends into a directory that was swapped for a link.**
- **Place:** `rules.ern:260-270`.
- **What is wrong:** an entry listed as `Directory` is then listed again with `Fs.list(found.path)`, which follows a link, and its contents are removed. Only a writer of `lib` (or of the staging directory) can do the swap, and §11 trusts that writer.
- **Not shown.**
- **Fix:** remove in the host half through a no-follow lstat and compare, or skip the recursion when a fresh lstat says `Link`.

**9. The helper checks a job lock's kind, then opens it by name.**
- **Place:** `src/runtime/c_src/ern_exec.c:1110-1112` (and `1008-1010`, `1071-1073`).
- **Quote:** `if (is_unopened(argv[2])) ... open(argv[2], O_WRONLY | O_CREAT | O_CLOEXEC | O_NOFOLLOW, 0666)`
- **What is wrong:** a named pipe renamed in after the `lstat` makes the open wait. This is the same race as item 2, but only a writer of `lib` can reach it, so it is hardening.
- **Not shown.**
- **Fix:** add `O_NONBLOCK` to the open, fstat for `S_ISREG`, then clear `O_NONBLOCK`.

#### Clarity

**10. §11 says a job trusts whoever may write its input, so §11.9's no-link rule reads as having no threat to meet.**
- **Place:** `toolchain.md:80` against `toolchain.md:900`.
- **Quote:** "A job trusts whoever the host lets write what it is given ... it holds what it reads to no owner and no mode."
- **What is wrong:** a reader cannot tell whom the no-link rule protects, nor whether item 1's race is in scope.
- **Fix:** one sentence in §11.9 saying the rule keeps a package's writer from reaching what that writer could not read.

#### Where the language made the work harder

**11. String interpolation takes a name alone.**
`Io.println("getEnv: \{Io.show(Os.getEnv("FOO"))}")` was refused with "help: bind any other value first, `let ... = ...`". Every printed value in my five programs needed a `let` first: `envdup.ern`, `served.ern` three times, `listed.ern` twice, `opener.ern`. It is a form repeated site after site.

#### Kept for a reason a later rule removed

- `ern_os.erl:985-1006` keeps a name's first value when it occurs twice. Behind `bin/ern`'s shell no duplicate ever reaches it (item 3). Whether an earlier start without the shell passed duplicates through, I cannot tell without the log, which my brief excludes.
- Nothing else found.

#### Checked and found sound

- **Archives:** member names, `..`, links and kinds are refused; staging happens under the lock.
- **Node configuration:** the key's mode (0600) is set before its data is written; the configuration directory and `ernest.conf` are checked for go-w, the key for go-rw.
- **Private directories:** the builder's `make_private_dir` and the runtime's `temp_dir` → `private` both make the directory, chmod it 700, and require it empty. An entry planted before the chmod is found and left.
- **Helper:** `PR_SET_PDEATHSIG`, close-on-exec descriptors, and `O_NOFOLLOW` on its locks.
- **Terminal:** `ern_tty` runs `stty` through `/bin/sh` with `LC_ALL=C`.
- **Escaping:** `ern_show` and `ern_literal:escape` escape controls, bidi marks and line separators; a peer's name refuses bidi.
- **Code and network:** `ern_code` decodes only binaries it encoded itself; `is_another_key` holds; so does `hasNumericLastLabel`; `Path.under` holds.
- **Shell:** the history refuses a link and makes its directory 0700; the startup file is checked by its mode alone, which `toolchain.md:80` says it is.
- **Os.run:** the keeper process behaves as described.
- **site.js:** it swaps in only same-origin pages whose script and stylesheet are unchanged, uses `textContent`, and uses a fragment only for `getElementById`.
- **TLS:** a raw non-TLS record at `Tcp.listenTls` answers the read with one line, `Left(Io.Other("TLS server: In state hello at tls_record.erl:524 generated SERVER ALERT: Fatal - Unexpected Message {unsupported_record_type,71}"))`, with nothing on standard error, and the listener accepted the next two connections.

#### What I read and did not

**Read:**
- Both briefs.
- The report: §11's opening paragraphs, §11.2 (startup), §11.3, §11.7, §11.9 (unpack, install), §8.4, E.17, E.18, E.23, and the `Io.log` paragraph.
- All of `diffs/s_security.diff`.
- Whole, or function by function with what reaches them: `install.ern`, `unpack.ern`, `unpack/rules.ern`, `ern_unpack.erl`, `ern_installation.erl`, `ern_exec.c` (fork, environment, locks), `ern_fs.erl`, `ern_os.erl` (environment, run), `ern_tcp.erl`, `ern_tls_transport.erl`, `ern_show.erl`, `ern_literal.erl`, `ern_io.erl`, `ern_code.erl`, `ern_node.erl` (configuration checks, key), `ern_build.erl` (`make_private_dir`, `write_output`), `ern_out.erl`, `ern_tty.erl` (`stty`), `history.ern`, `shell.ern` (startup).
- The changed hunks of `ern_shell.erl`, `ern_cli.erl` and `ern_package.erl`.
- The stdlib diffs of `path`, `io`, `os`, `fs` and `tcp`.
- The libs diffs: ansi, base64, crypto, json, uri, regex, markdown.
- `site.js`: paste, navigation, fragments.

**Not read:**
- `ern_rt.erl` past its changed hunks (`stdin_loop` and `take_limited` were not traced in depth).
- The nodes' wire code past its decode sites.
- `ern config`'s certificate making, past `is_another_key` and the mode checks.
- The helper's terminal (pty) code.
- Library code with no change.
- `/shell/client.js`.

**Not run:** anything as root or as a second user. The cross-user consequences of items 1 and 7 are from reading the code.

### Reader K, the round: the review's own diff, b650ea2d..78ff9dfc

Programs under `round/scratch/` (abs der doc fill fs g help nr ns ns2 pkg q req sf).

#### Defects
1. library.md:672 (E.17), :985, :1005/:1013 (E.23): two "firsts" collide. U+0000 path `Left(Invalid)` "before any other answer", and a wait given 0 answers `Left(Timeout)` "before any other answer" (E.23). Run fs/edges.ern: Fs.read(Path("a\u{0}b"), 0) -> Left(Timeout); Fs.setMode(bad, 0o1000, 0) -> Timeout; Os.run(program "s\u{0}h", 0) -> Timeout; with a time > 0 each Invalid. Reword: "before any other answer but a time of 0's Left(Timeout)", in E.17 and E.23's start.
2. language.md:1006 (§7.3 new) vs :958 (§6.9). "A fault the runtime gives the entry process, or the process §8.6 names in its place, ends it at once, in whatever wait or computation it is" vs "restarting(Unlimited, f) runs f() again after every fault". sf/d1.ern: main = restarting(Unlimited, wait)(), deadlock -> D1.main faulted: deadlock, status 1, no restart; sf/dl.ern under ern test alike. Reword §7.3: "..., and no restarting restarts it".
3. toolchain.md:332 (§11.2.7) vs §6.3/§6.9: "A process that returns, that is killed, or that ends with the program is not reported". One returning with a fault standing is reported (sf/s1.ern; sf/sh1.txt the shell). Reword: "A process that returns with no fault standing, ...".
4. library.md:925 (E.21 signature comment) vs :888: "// the value f returned in a process of its own, or the reason it ended with first". sf/s4.ern: Left(Fault("wrap boom")) for an f that returned 7. Reword: "or the reason it ended with otherwise".
5. guide/language.md:1779 vs report language.md:1008: "ern run writes the fault's trace, where the fault was met" vs "the host's stack where the fault arose, at the moment it did". sf/s1.ern, sf/ad.ern: trace is the wrap's/adapter's frame. Reword: "where the fault arose". Tour:235 true of its example.
6. toolchain.md:622 (§11.5): "A call of a Reply with one argument, reply(n), has the help write `answer(reply, n)`, the callee and the argument as written". help/h41, h123, h125: reply(total + amount) -> answer(reply, ...); f()(1) -> answer(..., 1). The :614 item speaks of "the helps above"; this help is below it. Reword: "the callee and the argument written as a help writes a call's (above)".
7. toolchain.md:905 vs :921 (§11.9): "Each says nothing but its refusals, the build's errors and each stale .erc the build removed" vs ern install with no argument says "no package is installed", status 0. Not run. Reword :905: "..., and, with no argument, that no package is installed".

#### Clarity
8. toolchain.md:758 (§11.7) quoting: silent on a character the job's escape rewrites: --config-dir $'tab\tx' -> ern config --config-dir 'tab\x09x' makes it; a line feed 'new\x0Aline'; neither a shell word for the path. Unquoted: ern build 'sp ace/m.ern' writes `--source-root sp ace leaves it out of the namespace` (:159's help): whether an option with its path is "a command" is a guess. Not in known issues.
9. library.md:676 (E.17) long name `Left(Invalid)` "as one that holds U+0000 is": reader carries the order over; Fs.rename(Path(""), long, 100) and Fs.rename(Path("missing"), long, 100) -> NotFound, U+0000 -> Invalid. Unsaid: Fs.setMode(Path("missing"), 0o1000, 100) -> Invalid (mode first); Fs.setModified(Path("missing"), huge, 100) -> NotFound (path first). Proposal: "in the host's order with the other answers" for the long name and the time; a mode's Invalid before the path is read.
10. library.md:674 (E.17) "A function reads what its path names before it opens the file, and what it has opened after." Second clause does not parse at first reading; silent on what is answered when a writer opens the pipe (NotAFile, or the bytes). Not run.
11. library.md:696 (E.17) "One opened for a caller that has restarted before it is answered lives on, the process its owner"; E.23's twin "its process owned by that caller". Proposal: "that caller its owner".
12. library.md:1003-1005 (E.23) order of start's other answers silent: program not found + workingDirectory not there -> Left(Other("nodir: NotFound")), not Left(NotFound) (fs/edges.ern line 18).
13. language.md:676 (§5.2) three places in neither list: selection operand tick(0).a refused as `the type whose field a is read is not determined` (nr/t36); id((tick(0))) refused as the call is (nr/t39); id({ tick(0) }) builds (nr/t40). Every listed place behaved as listed.
14. toolchain.md:614 (§11.5) "an argument that is a name, a field's selection or [] as written, a literal as its value..., any other as ...": None written as written, [1] as ... (help/h25). A nullary constructor is no "name" in §2.3's vocabulary. Proposal: "a name, a nullary constructor, a field's selection or []".
15. toolchain.md:598 (§11.5) and §2.5: at a type variable of the signature the hole's help is `under needs a.show, write its text first, let text = Io.show(x)`, also where the signature declares needs a.show (help/h142, h143); the sentence does not give it.
16. soundness.md:199 "A fault the runtime gives the entry process (§8.6, §12.1) ends it at once, at no wait (§7.3)": §7.3 now says "the entry process, or the process §8.6 names in its place". Add those words.
17. toolchain.md:177 (§11.1) "Nothing else is removed" / "Single-file mode does not sweep" vs :844 (§11.9) "A build removes such a compiled module that is stale (§11.1), in directory mode or given one file". pkg/proj: §11.9 is right. §11.1's Cleanup wants a pointer.
18. toolchain.md:659 (§11.5 table) "an integer after a `.`": p.1.0 lexes as float 1.0, no help (help/h60). A note only.

#### Nothing found
19. When a requirement is supplied: no hole, across block lambdas, local fn, top-level fn/let, tuples, lists, nested, groups, operators, derived Pair.compare, List.sort, name as value, fill, the shell (req/, fill/).
20. A standing fault: every sentence held where run (sf/).
21. soundness.md: the steps and paragraphs follow; only 16.
22. Items 5 to 8 as each sentence says (§11.5 table rows, §5.10 texts, holes, escapes, List.sort, Main.Stack.compare, Foreign.term abstract, :processes comma, doc example 4:5, Io.log, Regex, CR LF).
23. Guide's new bullet, why.md's Io.debug line, ern install refusal ran as written.

#### Not read / not run
Not run: two nodes (compute, peers' lines), C-c at a terminal, ern install/uninstall on an installation, a bad message's trace, full-table corners, restarted caller of Fs.open/Os.start; guide's Tcp sentences not checked against E.18.
