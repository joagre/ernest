# The findings of the release review before 0.15.0

Found on 2026-12-20 over commit `f1bfaa15`, by the release review of [`reviews/release.md`](reviews/release.md) run as a patch runs it, with one more reader of the checker's code: the user's word for this release, since every item was read back and passed `make test-full` in its commit. The lines sorted from the readers' lists come first, and the lists stand whole below. A finding is named by its list's letter and its number, `K 3`.

The readers' briefs and the checklist are kept outside the repository, in the session's probes directory, `release_0150/`.

## The readers

Six readers, each an agent of its own with the brief `brief_X.md`. K ran on the stronger model, C1, C2, C3, S and W on the coding model at the stronger effort. The report's diff since `v0.14.2` is 239 lines added and 45 removed, most of them Appendix I.

| Reader | What it read | Its findings |
|---|---|---|
| K | the report's diff `v0.14.2..f1bfaa15` and the argument's, cold, each changed sentence in its section read whole | 9 defects, 10 silent cases, 15 sentences read twice |
| C1 | the runtime and the library: a call to oneself, `Os.run` without its keeper, lines from a socket, `Json.errorText` | 3 defects, 8 of clarity and tests, 3 kept for a reason gone |
| C2 | the builder, the command line, the shell and the diagnostics: items 318, 320, 322, 324 and the site's manifest | 7 defects, 3 silent cases, 11 of clarity, 3 kept for a reason gone |
| C3 | the front end and the checker: item 271's groups, item 320's codes, item 323's help | no unsoundness; 7 defects, 9 of clarity |
| S | security, over what the release changed where untrusted input reaches | 6 real, 2 of them the release's; 4 hardening |
| W | the peak and the time against the input, over each job and function the release changed, 0.14.2 beside it | 2 of Ernest's own, both older than the release |

## The checks

On nike, OTP 29.1.3, in a fresh clone at `f1bfaa15`. `make` and `make test-full` passed, alone, with no test run again, in 462 seconds. `make sections` named no section without a test. `make site TAG=HEAD` built epx 0.5.0, http 0.2.0, ernest-httpd 0.5.1 and matrix 0.2.0 from their releases with this `ern`, each `ern build` and `ern doc` passing.

The release changed the runtime's calls, `Os` and `Tcp`, so `make load` and `make bench` run over the review's fixes. The helper's C, the service's files and the site's client are unchanged, so `make sanitize`, `make service` and `make test-browser` did not run. Since `v0.14.2` the new exports are `Json.errorText`, `Tcp.readLine` and `Tcp.readLineForever`, each with its `since 0.15.0`. No OTP release came since 29.2 (2026-12-09). Of the issues and pull requests [`otp_bugs.md`](otp_bugs.md) follows, three changed since 2026-12-15, and the document already says each: report 16's closed into `maint`, report 35's cause posted by another user, and reports 4's and 21's fix approved.

Over the fixes and the decisions, at `e182b570`: `make test-full` passed in 440 seconds, and `make load` in 59. Three `make bench` runs on the idle machine took 495 to 499 seconds each. Of `bench.txt`'s rows, one median stands more than a fifth above 0.14.2's release run: restarting entered and returning, a try, 42.28x, 50.07x and 46.86x against 38.33x. Its code is what 0.14.2 had, and each iteration makes a host alias and an atomics array, so the row moves with the host, as the review before 0.12.0 read it; the first run stands within a fifth. `code.txt`'s times between nodes moved both ways, -62% to +94%, and the host's own rows with them.

## The lines

Each line is sorted as fixed, decided with the user, known, or dropped.

### To decide with the user

- **D1. What an install of a directory copies from its top** (S 1, C2 1, C2 9, C2 10, K 13). Item 324 copies every regular file at the top whose name begins with no dot. Unweighed when it was decided: a private file at the top, mode 0600, is installed 0644, readable by every user of the installation; a file named `build` takes the place of the package's build root, and the install fails naming the installation's path; and a link at `src`, `ebin` or `priv` is refused where §11.9 says an entry at the top is passed over. Recommended (principle 3): copy only the regular files at the top that every user may read, and pass over one named `build`; §11.9 states that a link at `src`, `ebin` or `priv` is refused. Decided as recommended, 2026-12-20; its build waits for D2 to D6.
- **D2. How `Json.errorText` writes a member's name and a byte** (S 4, C1 3, K 16). The name goes out raw, so a sender's escape sequences and line feeds reach a terminal or a log; a backtick is quoted between backticks; a `byte` a program builds outside 0 to 255 is written `0x12C`. Recommended (principles 1 and 3): write a member's name as `Json.encode` writes a string, every character outside printable ASCII and the backtick escaped; settle the byte's hex digits and what a byte outside 0 to 255 shows. Decided 2026-12-20: the name as `Io.show` writes a `String`; a backtick byte `byte 0x60`; a byte's value in at least two hexadecimal digits.
- **D3. `Os.run` over `Os.start`** (C1 2, C1 9, K 7). `run` sends `Start` itself only because E.23 names it a primitive; its program's site is `Os.start`, where E.23 says the function that started it; E.23's list of what faults where the helper fails leaves `run` out; and E.0's rule 4 still gives `Os.run` as an Ernest function with a case of its own. Recommended (principles 2 and 5): `run` calls `start(command)`, E.23's list of primitives drops `run`, its program's site is stated as `Os.start`, and E.0's rule 4 holds again. K 7(c) stands as it is, since `run`'s wait is a read on the program's process. Decided as recommended, 2026-12-20.
- **D4. The empty build's line, and `ern format` of an empty directory** (C2 5, C2 6, K 17). `nothing is compiled` follows a named package's compile in the same run; `ern format` and `ern format --check` of an empty directory say nothing, so a check aimed at the wrong directory passes. Recommended (principle 1): `ern build: src holds no .ern`, without `; nothing is compiled`, and the same line from `ern format` and `ern format --check` of such a directory. Decided as recommended, 2026-12-20, with status 0.
- **D5. The guide's `shout` ends on an accept that fails** (S 3). A client that holds connections past the open-file limit makes `acceptForever` answer a `Left`, and the server returns from `main` with status 0. Recommended: the guide's server ends with a fault where an accept fails, so its status is not 0 and a service manager restarts it; no loop that retries. Decided 2026-12-20: `Os.exit(1)` after its line, as its failed listen does.
- **D6. `surrogate-escape` names a value above U+10FFFF too** (C3 6). Recommended (principle 1): rename it for what it covers, `non-scalar-escape`, in Appendix I, the code and the catalog. Decided as recommended, 2026-12-20.

### Fixed in the report

- **K 1, K 2, K 3, K 10** §3.9, §5.4 and the argument's paragraph on schemes: a group is generalized over no variable that a `let` its `fn`s read holds, directly or through another `fn`, shadowed since or not; a group stands before every `let` or expression that names one of its `fn`s, directly or through another local `fn`, at any depth of nesting, a nested block's `fn` among them, and a group that must stand before a `let` its `fn`s read is refused as used before that `let`. The checker already holds each; the text did not say it.
- **K 4, C3 5** Appendix I: `local-member` §4.5, `foreign-without-result` §4.7; `undetermined-type` gains §5.6, `unknown-name` §5.4, `argument-count` and `unknown-field` §5.6. §4.5 says that two adjacent declarations of one name are refused as one function of two clauses.
- **K 5, K 11, K 12** E.18: a read answers what the socket's process holds, or one piece; a read's milliseconds count from its call, its turn among them; the host takes at most one piece for a `read`. Appendix F's *piece*.
- **K 6, K 19** §6.6: the fault is the caller's, or, in a function a send or the runtime applies, the process's that §6.5 or §6.9 names; `Process.current()` cited at E.21.
- **K 8, C2 2** §11: a dependency at a named package's namespace that another build wrote ends `; ern build builds it`, and where the root package is the installation's `; ern install builds it`, as §11.9's ending for a package not built; with the code.
- **K 9** E.0's shape rule 6 knows the ending `// refused: c`; Appendix F glosses *read*, *line read*, and a group of local `fn`s.
- **K 15, C3 4** §11.5's table: the help for a `:` after a specifier names the specifiers as `-` joins them, and stands only where each part after the `:` is a whole specifier; with the code.
- **K 18, C2 4, S H1** §11.1: `--verbose` says no `read` line for a module it refuses, and a form whose records are not of the kinds a build writes is refused as another build's, before §11.1's tests, whose order stands: a stale form another build wrote is still refused as stale, since `compile Util first` is no advice for a source that is gone. §11.4: `ern doc` reads a current `.erc` only where this build wrote it. With the code.
- **C2 8** §11.2: an example refused by a refusal with no error code fails with that refusal, whatever its last line.
- **C3 1, C3 2** §6.2 states the help for a call refused at an `Address(Never)`, and §5.4 that the refusal of an earlier use names the latest `let` it stands before; Appendix I's `reserved-word` gains §3.4.
- **S, outside its brief** E.23: when the program exits, the processes still in its process group are killed, so `read` answers `Exited(status)` once the program has exited and its output has ended. A writer in the background loses what it writes after. The helper has done so since before 0.14.2.
- **C3 1** `CHANGES.md`: a local `fn` that spawns a local function with no mailbox type, used above its declaration, is now refused, as one at the top level always was.

### Fixed in the code

- **C1 1** `Fs.close` reaches its callee by `callee_of/1`, so a close of the caller's own open file through an adapted address faults with `callee is the caller`; the test gains its row. **C1 4, C1 5, C1 6, C1 7, C1 10, C1 11** with it.
- **C2 3** `ern doc` of a directory reads a source root's `.erc` only where this build wrote it, as its comment says. **C2 4, S H1** a build passes over the uses that another build's form records, and refuses a form whose recorded path or uses are not of their kind, where it crashed with status 70. **C2 2** the ending of K 8. **C2 7** the Makefile's comment names its condition. **C2 11 to C2 21**, `module_text/3` and `doc_dir`'s second walk with them.
- **W 1** a file's diagnostics split its source into lines once, where each diagnostic decoded the whole source: 4,000 errors took 13 s, and 400 errors in a module of 50,000 lines took 64 s. Older than 0.14.2.
- **C3 1** a send whose address's mailbox type nothing fixed gains the help the checker already gives, naming `receiving`. **C3 2** the used-before-let help names the latest `let`. **C3 3** a local member is refused at its own statement, so an earlier error stands beside it. **C3 4** the specifier help, as K 15. **C3 6** a `fn` where a type stands is `reserved-word`; a guard's selection of no call is `receive-guard-operand`. **C3 7** a diagnostic's code is of the type `ern_error_code` exports, and a test fails on a diagnostic made with none, since Dialyzer reads a union of more than 13 atoms as any atom. C3's points of clarity with them.

### Known

- **C1 1, the other half**: `Fs.close` of an address adapted onto a process that is no open file ends that process as a return does. Only an adapted address built on purpose reaches it.
- **S 2**: a link swapped in between an install's listing of a directory and its copy is followed. The host's `file:open` has no way to refuse a link; known since the review before 0.13.0, and that line now says the swap passes D1's test of a mode too.
- **S 5**: `Os.run` collects its program's output with no bound but its time. Older than 0.14.2. The host's `os:cmd/2` takes a `max_size`; Ernest's `run` has none, a gap of the library's.
- **S 6**: a linked checkout's own `build` is read where its records match its `src`, so a forged record runs other code than the `src` shows. Older than 0.14.2.
- **C3 1, the other half**: the new help names a spawned function where the `Never` is none's, `let x = send(self(), 1)`; the cause of known issue 16, a `Never` that records no origin, so that line is widened.
- **W 2**: the emitter's search for what a block's local `fn`s capture grows with the cube of `fn`s that name one another: 4,000 in a chain build in 22 s. Older than 0.14.2; only generated code meets it.

### The round

K read the fixes cold (Fable high). Fixed in the report: a group is generalized over no type variable of any variable its `fn`s read, a parameter's and a pattern's among them (1); §6.2's help sentence describes its call (2); a group stands before every use of its block, and a name in a nested block's `fn` is a use where that block stands (3, 4); the refusal names the latest of the `let`s the function references (5); §11.2's refused example in `ern run`'s words (6); §11.1's unreadable records taken for another build's (7); §11.5's specifier row (8); a started program leads a process group of its own (9); a field its constructor lacks is an error, `unknown-field` gains §5.10 (10); a read that times out before its turn has the host take nothing (12); and the clarity points.

Fixed in the code: two adjacent `fn`s of one name and different counts are two declarations of one name (11), and `ern doc` refuses a `.erc` whose records are not of their kinds (13).

Kept: `reserved-word` keeps §3.4, where the diagnostics' catalog places it; the specifier help may join two specifiers of one kind, `big-little`, which the next refusal names.

### Dropped

- **D1's build, an archive**: a file at an archive's top at mode 0600 is installed 0644; an archive is published, so nothing in it is private.
- **S H2**: a program that opens in its caller's new run runs on, which E.23 says, and which item 270 decided.
- **S H3**: a child that leaves the program's process group outlives it, the host's, which E.23 says.
- **K 14**: "native code" takes in a long native call, and the process's end is §6.9's.
- **C3 6, `control-character`**: §2.1 refuses control characters, bidirectional controls and separators in one rule, so one code.
- **C1 8**: the second read of the process dictionary costs 3 ns of a call's 1.5 µs; no code is kept only for speed.
- **W's TLS line of 100 MB**: within the floor, at 2 to 2.5 times OTP's own, its cause the allocator's segments.
- **W's blocks nested 800 deep in local `fn`s**: twelve times faster than 0.14.2, still the square of the depth; no program nests so.

## The lists

Each reader's list as it handed it back, its lines kept and its words shortened.

### K: the report and the argument since 0.14.2, cold (Fable high)

Probes: scratchpad/r/K/ t1-t9. Not run: ern install (8), two nodes, native code (9).

#### Defects

1. §3.9 with §5.4, soundness 6.1: by the letter a local fn is generalized over a variable a later let holds, since §3.9 generalizes over "the type variables of their types that no name in scope around them holds" and a fn may name a later fn that reads a later let. t1/cell.ern: `fn first() = second(); let c = spawn(fn() = cell(None)); fn second() = c; ...`, where by the letter `first : ∀a. () -> Address(Cell(Option(a)))`. The checker refuses it (`14:38: [type-mismatch] ... found Option(Option(Int))`); t1/b.ern and t1/g.ern the same with []. Rule under-written, code right. Fix: "a group is generalized over no variable that a let its fns read, directly or through another fn, holds".
2. soundness §3 new sentences: "which Γ does not hold" names no Γ that works for a group. Γ at the latest point: a let the fn reads may be shadowed there: t1/cell2.ern `let c = spawn(...); fn get() = c; let c = 0; send(get(), Put(Some(1))); ... Address.call(get(), Get, 100)` at String: Γ(c) Int at the point, cell's variable quantified. Γ at the declaration: finding 1 fails. Checker refuses both. Fix: the group typed under the bindings in force at each fn's declaration, quantified over no variable a let its fns read holds, shadowed or not.
3. §5.4 par 3 vs par 4, and the argument's last sentence: naming inside a nested block's unused fn. t1/d.ern `let a = { fn f() = g(); 1 }; let w = 2; fn g() = w; a + g()`: by par 3 nothing uses g before let w (f never used; a call in a fn's body no use; t1/b.ern `fn f() = g();` before the let builds). By par 4 let a names g at depth, so g's group before let w, which g reads; the argument's "so it is typed before the group" fails. Toolchain refuses `d.ern:3:24: [used-before-let] local function g is used before let w`: a rule §5.4 doesn't state. t1/e.ern same nested fn inside a fn of the block builds. Fix: §5.4 "a let or an expression that names a local fn at any depth, in a nested block's fn among them, uses it".
4. Appendix I vs its sections. local-member | §5.4: rule is §4.5 ("in a block it is an error"), t9/localmember2.ern. foreign-without-result | §8.4: rule is §4.7, t9/foreignres.ern. Two codes for one rule (§5.4 two fn of one name in one block): adjacent `{ fn g() = 1; fn g() = 2; g() }` gives [multiple-clauses] a function has one clause; apart gives [duplicate-declaration]; same at top level (t9/top2fn.ern, top2fnapart.ern); neither §4.5 nor §5.4 says adjacency decides. Rows lacking a section: §5.6's path in a record update through a field whose type nothing fixes is undetermined-type (t9/pathupd.ern), row says §4.8, §5.5; §5.4's reads a name bound only by a later let is [unknown-name] (t9/laterlet.ern), row says §4.2. Order: script-checked, all 156 in order, no code twice. Fix: local-member §4.5, foreign-without-result §4.7, add §5.6 and §5.4, one sentence in §4.5 on adjacent declarations.
5. E.18: a Tcp.read no longer answers "one piece", three places still say so: signature comment `// one piece of what has arrived, at least one byte`; "Over TCP a piece is at most 9216 bytes"; Appendix F "piece — the bytes one read of a stream answers"; vs "the read answers them all without a wait". t3/c.ern: 30000 bytes no LF, read 9216, readLine(s, 100000, 300) times out, next read 20784. Fix: comment "one piece, or all the socket's process holds"; gloss "the bytes the host hands a read at once".
6. §6.6 vs §6.5: "faults the caller" where the fault is not the caller's. t2/b.ern adapted(t, fn(n) = { let _ = Address.call(me, Ping, 100); Other(n) }) sent to by me: target t faults with `callee is the caller`, sender (Process.current()) goes on. Fix §6.6: "the fault is the caller's, or, in a function a send or the runtime applies, that of the process §6.5 or §6.9 names".
7. E.23, run: (a) the helper-fails list (start, startTerminal, read, readForever, write, resize, signal, closeInput) lacks run, now a primitive; (b) "its site is Os.start or Os.startTerminal, the function that started it": run's program not covered, t4/a.ern shows Os.start; (c) E.23 says run reaches Os's process, E.21 says callee None where the wait is on a system process; t4/b.ern waiting caller is Calling(callee = Some(p), limited = true), p the program's process; a kill of p by a third process makes run answer Left(Closed); (d) E.0 admission rule 4 still gives Os.run as its example of a function "with a case of its own" (Ernest kind); E.23 lists it as a primitive. Fix: run in (a)'s list; "its site is Os.start" (b); a sentence on what run waits on (c); another example in rule 4.
8. (reading) §11 refused dependency advice doesn't fit an installed package: "compile Epx first" where ern install builds it (§11.9 gives the not-built case `; ern install builds it`). Fix: same ending for a named package of the installation's.
9. E.0 shape rule 6 doesn't know `// refused: c`; Appendix F lacks *read*, *line read* (E.18 italics), and "group" glossed only as Supervisor's. Fix: a clause in rule 6, three glosses.

#### Guesses and silent cases

10. §5.4: a group only another group names has no upper bound ("before every let or expression that names one of its fns"); its latest point is the block's end; the argument reads "directly or through another fn", §5.4 doesn't; "at any depth" read as nesting. t1/b.ern shows the transitive reading. Fix: "that names one of its fns, directly or through another local fn, at any depth of nesting".
11. E.18 a read's ms and its turn: t3/b.ern read(s, 200) behind a 600 ms line read answers Timeout at ~200 ms, read(s, 0) at once. Fix: "its milliseconds count from its call".
12. E.18 "one for a read": false of a read answered from what the process holds. Fix "at most one".
13. (reading) §11.9 install of a directory: a src/ebin/priv link at the top passed over by "any other entry" (priv link: installed without native code, said nowhere); VERSION a directory under neither sentence; VERSION a link: §11 follows for the read, new sentence refuses at the listing, order unsaid; listing's refusals one line or a line each unsaid.
14. §12 long native calls: "A process killed while its native code runs (§6.9) ends when that code returns" then "A long native call holds its scheduler until it returns, whether killed or not": whether the first covers a long native call, when Down is sent, what it owns killed. Not run.
15. §11.5 table "the specifiers before and after the : as the segment writes them": t8/p7.ern `<<n : int-size(8) : big>>` gets `size(8)-big`, int dropped. Fix: "the specifier before and the name after".
16. G.6 errorText: digits of byte 0xC3 (evidence two, upper: 0x07, 0x0A); a member name or text not escaped: {"a\nb":1,"a\nb":2} words over two lines, a backtick inside backticks; a byte outside 0-255 a program can construct (0x12C, 0x-1). t5/a.ern. Appendix G informative: light.
17. §11.1 empty build's sweep: build's sentence silent on stale .ercs (doc's says "the rules above hold"); t6/gone: ern build prints `removed gone/a.erc` after the "holds no .ern" line.
18. §11.1 "its staleness before the build that wrote it": namespace and staleness read from a form §11 lets be unreadable; order undecided for a form this build can't read.
19. §6.6 "(§6.9)" after Process.current(): §6.9 gives it for a wrap alone; E.21 defines it, §6.5 the adapted function's. Fix: cite E.21.

#### Worked, no finding

- Groups (t1): two types OK, `#(1, "s")`; a let after another group's use OK; a nested block's scheme read; an enclosing parameter not generalized; effects and `app(f)` at two types; a later let's variable stays (eff.ern refused right); an unused group inferred and its error reported (i.ern). The argument's sentences 1 to 3 follow; 4 does not (d.ern, finding 3).
- Self-call (t2/a.ern): call, callForever, call 0, adapted(self(), f) all fault; before the request (selfCallZero printed nothing); a wrap's call of its recipient faults the recipient (by the rule, t2/b.ern). I1, I3 hold.
- readLine (t3): limit <1 Invalid even ended; 0 ms Timeout first; longer than limit `abcde` then `fgh\r\n`; timeout mid-line holds the part, a read answers it all; read after a two-line piece answers `y\nz`; close before LF Right(tail) then Closed; CR kept; two line reads each their line.
- Os.run (t4): caller owns, no other process; killed before every answer; timeout kills; run(command, 0) Timeout starts nothing; caller's end/restart kills; opens after restart runs on unread.
- Item 6 (t6, t7/ex.ern): empty build/doc as written; refused c first then another: refused; another code: `expected the refusal no-equality, got 18:1: [unknown-name] ...`; compiles: `... and it compiled`; unknown code: `no-equalty is no error code; the nearest is no-equality`, `zzz is no error code`; trailing blanks/tab; count `13 cases, 9 failed`; a one-paragraph refused declaration example cannot name its code ([unexpected-token]).
- Item 7 (t8, t9): conversion help as written for Int.fromString, Int.ofString, Int.parse, String.fromInt, Float.parse, String.ofChar, List.ofString; none for Int.fromFloat, Bytes.fromString. Specifier rows as written but 15.

#### Read twice

§5.4 "Each group is inferred at the latest point ... at any depth" (what "at any depth" attaches to). §6.6 "the one Process.current() answers (§6.9)". E.18 "has taken nothing ... as do the pieces a line read took from the host"; E.18 "holds bytes no read has taken ..., the read answers them all"; E.18's limit below 1 against a given 0. E.23 "Nothing then ends the input". G.6 "which stand after a program's own".

§11 "Where it cannot read that in a .erc it is given, which another build wrote, it names ...". §11.1 "and that before a change of its source". §11.2 "and where none is near, `no-equalty is no error code`" (the example has a near one). §11.4 "it says so on standard error with status 0". §11.5 "The help line stands in place of the nearest name's below". §11.9 why `package.conf` alone is refused as a directory. §12's two sentences (14). The argument's "Every let that a group's fns read stands before ...".

Sections read: language §2.2, §2.4, §3-3.4, §3.9, §4.5-4.8, §5-5.5, §5.11, §6-6.6, §6.8-6.10, §7, §8.4 opening, §9; App A FnDecl, Stmts, FnResult; App F changed/related. runtime §10 native line, §12 opening, §12.3. toolchain §11 opening, §11.1, §11.2 opening + ern test/examples, §11.4 around the change, §11.5, §11.9 from unpack members through uninstall and its load path, App I. library E.0, E.18, E.21, E.22, E.23, G opening, G.6. shell searched. soundness §1-6.3, 6.4-6.7 skimmed. App I checked by probe for ~50 codes of 156.

### C1: the runtime and the library, 0.15.0 (clone f1bfaa15)

Probes: scratchpad/r/C1/. Read c1_diff.txt, each changed function with callers and tests.

#### Defects

1. Fs.close bypasses callee_of, and through an adapted address ends any process silently. ern_rt.erl:1192 close_until_ended/1: `Callee = process_of(Address),` then `exit(Callee, {ern, closed})`. Fs.close(adapted(self(), File)) exits the caller itself: it ends Returned, no fault, rest never runs. Fs.close(adapted(p, File)) ends any process p whose mailbox holds Fs.FileMsg under a constructor; its Down says Returned. Contradicts design/runtime.md:218 ("The library's calls of ... an open file compare too"), known_issues.md:33 (faults with `callee is the caller`), the log's *A Call to Oneself Faults*, Built. Test ern_rt_tests.erl:6606 resource_call_to_the_caller_faults covers Tcp.read, Fs.readAt, Tcp.close, not Fs.close. Shown: fsclose/main.ern prints `before`, never `after`, exit 0; fsclose/down.ern `Down(process = <process.154>, reason = Returned, site = "Down.main:11")`; fsclose/other.ern worker never runs, Down Returned. Fix: `Callee = callee_of(Address)`, the test row "Fs.close(file)"; for another process send the exit only where is_opened(Callee). The report is silent on what such a close does: one sentence or a known line.
2. Os.run's program's site is Os.start. ern_os.erl:116 site(pipes) -> <<"Os.start">>, reached by run's own Start (os.ern:820-821). E.23: a program's "site is `Os.start` or `Os.startTerminal`, the function that started it"; run started it, and since the keeper went it shows in the caller's own Process.owned. Tests pin Os.start (ern_os_tests reads_a_program, read_callee). Shown osrun/main.ern prints `owned: Os.start`. Fix: E.23 says run's program has the site Os.start, or the site Os.run (a field in Start). Report.
3. Json.errorText writes a name or byte that breaks its own quoting. json.ern:541-549 "the member `\{name}` named twice" and byteWritten. G.6 silent on a member name with a line feed or backtick, and on byte 0x60: written raw. Shown json/main.ern: [unexpected ``` at line 1, column 1]; [the member `a` + line break + `b` named twice]. Fix: G.6 says how such a name or byte is written (escaped as JSON writes it).

Races: none breaks E.18. Checked: timeout vs bytes in one mailbox; caller's end vs answer (served/1 checks alive; an end after loses the answer, E.18 states it); restart vs held bytes ('$ern_left' after an at-once answer loses the line, E.18 states); write's Left(Closed) while a line read waits (answered held bytes without LF, E.18's close-after-bytes); far-end close mid-line with a read behind (partial line, then Left(Closed)); two reads waiting (oldest first, host asked only while oldest waits); limit reached mid-piece (rest held, searched count carries); bytes searched at most once (count holds across timed-out and dropped reads, smaller limit, piece reads; answerable calls binary:match only where Searched < Scope).

#### Clarity

4. callee_of's reasons false for a wrap: ern_rt.erl:957-962 "The caller could not answer it while it waits, and the host makes no monitor of a process by itself"; for a wrap's recipient the delivery process waits, recipient could answer, the delivery's monitor is real with an alias; the log admits the recipient "could have answered". Fix: cite §6.9 (a wrap's doing is its recipient's) and §6.6's Process.current().
5. Names in ern_tcp.erl: own/1 (1663) reuses glossary's Owner/Owned (resource's owner "and nothing else"), rename unshared/1; took/3 past tense, `{Taken, Took} = took(...)` (1610, 1736) Took is a connection: taken/3 returning {Taken, Connection1}; answerable/4 reads yes/no but answers {Count | none, Known}; field `searched` and Searched before, Known after: Searched1 or field `known`; ended_reads(Error, Before, ...) (1794) also closes and marks spent, Before doesn't say state before; read kind `piece` vs glossary Piece (code_glossary.md:84, ern_os's alone): glossary gains E.18's piece. Lesser: json.ern:549 `let char = String.fromUtf8Lossy(<<byte>>)`, glossary char is a Char.
6. Comments: os.ern:819 "so that its death or its restart kills it" (a restart kills only where it opened during the old run); ern_tcp.erl arrived/2 "where none waits, its read timed out as they came" add "or was dropped"; ern_os_tests.erl:2057 second paragraph without blank %% line.
7. Tests: ern_tcp_tests.erl:2787 asserts only Searched =< byte_size(Line), passes with nothing traced; assert =:= (checked bench/c1_trace.erl that call trace sees binary:match/3). ern_os_tests.erl:2097 is_started/1 repeats helper_of/1 and child_number/1: call them.
8. Cost of the check: bench/c1_cost.erl best of 7 x 5M: process_of 28.4 ns, with comparison 31.7 ns, same adapted; +3.4 ns on a ~1.5 µs call, ~0.2%. noted/3 reads current() a second time: one read could go (optional).

#### Kept for a reason the change removed

9. run copies start's body: os.ern:820-821 repeats start (474-476); kept because E.23 names run a primitive reaching Os's process, which stood for the keeper. Call start(command); E.23's primitive list could drop run. Report.
10. restarted_run_kills_its_program_test_ (ern_os_tests.erl:2028) same scenario as restarted_run_keeps_no_process_of_its_own_test_ (2225): delete the old, keep its note.
11. ended_reads's Before only so Close marks spent before exit; evaluator learns from its monitor, forget_opened deletes the row: mark spent in closed/2 alone, drop the parameter.

Listings: clone os.ern:173-222 ~ tcp.ern:193-242 (260 tokens) predates (245 at 0.13.0), grew as KeeperMsg no longer splits it; each module declares its foreign fns: no action. restated tcp.ern:672 readLine's doc restates E.18 by 31 words: a manual page, no action. sizes: ern_tcp.erl 1898 (+93), tcp.ern +123, os.ern -47, ern_os.erl -10, json.ern +91.

Silent: Fs.close of an address adapted onto a non-file (1); site of run's program (2); errorText for a name with LF/backtick and byte 0x60 (3).

### C2: the toolchain and the shell, 0.15.0 (clone f1bfaa15)

Probes: scratchpad/r/C2/ (p1-p7, forge.sh rewrites a .erc's compiler keeping its time, inst/ = make install).

#### Defects

1. (324, regression) `ern install dir` copies a regular file named `build` from the top. install.ern:371-381 isCopiedAtTop `|| entry.kind == Fs.File && !String.startsWith(name, ".")`. Writes lib/<name>/build, where the package's build root goes; install fails naming an installation path: `ern install: .../inst/lib/ernest/build/package/lib/leaf/build: file already exists` / `ern install: leaf 1.0.0 does not build, and no leaf is installed` (1). The archive skips that member (unpack/rules.ern:160 `#(_, _ :: "build" :: _) -> None`): directory and archive disagree. Shown p4: leaf/ with package.conf, VERSION 1.0.0, src/leaf.ern and an executable script `build`. Fix: `| Some("build") -> false`; §11.9's "files at the top" names the exception.
2. (322) after an upgrade `ern doc` in a root package refuses with advice a user cannot follow (ern_build.erl:2550 compile_advice/2). Where another ern wrote a named package's build, `ern doc src` says `no module Leaf, which Main uses: lib/leaf/build/leaf.erc: compiled by ern 0.14.0, and this is ern 0.15.0; compile Leaf first`, but `ern doc` builds no named package (§11.9), and Leaf cannot be compiled alone; `ern build` is the fix. Before 322 `ern doc` read it silently. Shown by p3. Fix: for a module at a named package's namespace, end `; ern build builds it`, §11.9's words.
3. (322) `ern doc src-dir` takes a source-root module's .erc that another build wrote; the comment says it does not. ern_page.erl:430-457 read_compiled, is_compiled_from: comment "A .erc this toolchain does not read is none: its module is compiled, as `ern build` compiles again a module another build of `ern` compiled", but is_compiled_from tests only namespace, docs chunk, source path, never compiler. ern doc writes the page from the other build's chunk and compiles dependents in memory against that interface untested (build/9's {memory, Given}). Shown p1: build, forge build/util.erc, touch src/main.ern, rm build/util.md, `ern doc --verbose --build-root build src` prints `read Util from build/util.erc`, `compiled Main`, `wrote build/util.md`; ern build --verbose then `compiled Util`. Fix: is_compiled_from requires compiler =:= ern_build:compiler_build(); §11.4's "is read from the .erc" gains "one this build wrote"; or drop the comment's claim.
4. `ern build --verbose` says it read a dependency, then refuses it. ern_build.erl:2709-2720 recorded_uses: `read Greet from .../greet/build/greet.erc` then `ern build: no module Greet, which Main uses: .../greet.erc: compiled by ern 0.14.0, and this is ern 0.15.0; compile Greet first`. A .erc that does not read gets no read line; recorded_uses reads deps of another build's chunk to order. Shown p2 `ern build --verbose --load-path ../greet/build main.ern`. Fix: recorded_uses passes over a chunk another_build_of/2 reports.
5. (318) "nothing is compiled" printed after named packages compiled in the same run. ern_build.erl:110, 128-131, §11.1. p3 root package `ern build --verbose empty`: `compiled Leaf from lib/leaf/src/leaf.ern to lib/leaf/build/leaf.erc`, then `ern build: empty holds no .ern; nothing is compiled`; without --verbose only the second though leaf.erc written. Fix: `ern build: empty holds no .ern`. Report text.
6. `ern format empty` and `--check empty` exit 0 silently; §11.6 silent; CI on a wrong dir passes. 318 covered build and doc. Fix: same line for format, or a known line.
7. Makefile:274-276 comment "so that a project's release reaches the site without a release of Ernest" holds only for a release the tag's ern accepts (a later `ernest`, or a manifest form the tag's reader doesn't know, stops make site loudly). Fix: comment states the condition.

- Silent:
8. A `// refused: c` example naming a module the run refuses (a cycle through the documented module, a hiding module) fails with the run's refusal alone, no `expected the refusal c, got`. ern_examples.erl:419.
9. A link at src, ebin or priv at a package directory's top is refused (`... is neither a directory nor a regular file`); §11.9 says "any other entry at the directory's top" is passed over, names only package.conf and VERSION as refused there.
10. Every regular top file copied 0644 (Unpack.Rules.Open): erl_crash.dump, an archive, a private file; LICENSES/ (REUSE) skipped as a directory.

#### Clarity

11. ern_build.erl:119 given/1 re-tests filelib:is_dir though compile/5 (77-78) holds Kind and IsDirectory; packages_built tests is_dir(Src) (173) before given(Src); built_tree (223) derives Mode and IsDirectory from one tag. Fix: given(Path, IsDirectory), keep one name.
12. ern_build.erl:110 `[no_source_said(...) || {directory, _, []} <- [Given]]` one-element generator: a case.
13. `Given` names three things in ern_build (given/1, interfaces a check is given build/9 checked/4, modules ern doc read {memory, Given}).
14. ern_build.erl:2513 another_build_of/2 beside exported another_build/2: names don't say which tests and which writes the refusal.
15. ern_examples.erl:390-403 tag `refusal` carries a binary in and an atom out; {unknown, Unknown} carries a failure text. split_result -> {refused, Written}; promised -> {refusal, ErrorCode} | {unknown, Failure}.
16. ern_examples.erl:183, 441 failed/2 duplicates unrun/2: unrun(Name, {'Failed', unicode:characters_to_binary(Text)}).
17. ern_cli.erl:2506-2532 run_test writes the passing words twice (receive and lists:member(Outcome, [passed, compiled, refused])).
18. ern_examples.erl:407-418 Placing and judged/5 reuse glossary words (Placement/#placing{} the shell's; Judged Ernest.Unpack.Judged).
19. install.ern: isCopiedAtTop's comment (363-370) one tangled sentence; fromDirectory's comment "holds directories and regular files alone" but a top link of another name is passed over; `| None -> false` (378) for a case a listing rules out (guide/style.md's last rule); nameOf, isDotNamed likewise.
20. install.ern:335-341 and 405-412 two folds of one form whose order must agree: one helper.
21. ern_cli_tests.erl:4447 secret_module/1 comment "holds one example", two tests pass three.

#### Kept for a reason removed

- ern_examples.erl:552-557 module_text/3 called only by two lines of ern_cli_tests (4863, 4867), turns laid_out/3's {value, V} back to V | none for the test.
- given/1's re-test of is_dir (11).
- ern_cli.erl:909 doc_dir walks the directory, compile_in_memory walks again via given/1.

#### Holding

322: dependency_interface/6 in the report's order; named packages with src rebuilt (current/6 compares compiler); the shell does not test (its comment; §11.2 refuses at placing). 320: refused example right in module doc, exported, private (p5: refused / and it compiled / got 11:18: [type-mismatch]); under ern test of a file and a directory, unknown code, trailing blanks, a parse error (p7); counts and status right. Codes: every #diagnostic{} with a message names a code (scanned src); every writer through ern_diagnostic:format/short; shell startup `file:line: text` is §11.2's refusal form. 324: a refusal leaves the installation as it was. 318: tests hold; ern doc of empty dir with --doc-root naming a regular file says the line, exit 0.

### C3: the front end and the checker, v0.14.2..f1bfaa15

Probes: scratchpad/r/C3/a, run by r/C3/bin/probe.sh new|old file.ern.

Item 271's soundness: no program accepted that then crashes, no well-typed program refused. Held: a1 enclosing parameter read through a fn at Int and String refused; a2 monomorphic `let r = []` captured refused; g4, g5 captured parameter not generalized. Placement: n2 a let between use and declaration shadowing a read name refused used-before-let; n1 a later shadowing let doesn't leak, prints "2s"; b2 mutual recursion with lets between prints 31. At any depth: d1 guard, d2 receive clauses and after, d3 nested block's fn, d4 lambda, d5 constructor fields, g3 block inside a let-lambda: all build and run. §3.10 equality restriction holds (h1); > on fns undetermined (h2). `<-` beside local fns: c1, c2, j1 as 0.14.2; j2 now accepted, well typed.

#### Defects

1. A local spawner above its use is now refused; CHANGES.md doesn't say. ern_typecheck.erl:8913-9130; CHANGES.md:11. a/f1.ern `let a = start(); send(a, 5); fn start() = spawn(worker); fn worker() = receive { _ -> Io.println("got") };`: 0.14.2 printed "got"; 0.15.0 `f1.ern:3:13: [type-mismatch] the argument does not fit send: expected Never, found Int`, no help. Follows §5.4 with §6.2 (start's group ends before the let, n unfixed -> Never). Top-level a/f4.ern refused the same in both: no soundness hole. CHANGES.md:11 names only the parameter case (twice) and says "a starter written above the loop it spawns" now builds. Fix: CHANGES.md gains the mailbox case; the refusal gains a help `give worker its mailbox type, fn worker() : Unit receiving Int`.
2. used-before-let help can name a let after which the use is still refused. ern_scope.erl:163-165 `[{LetName, LetPosition} | _] = lists:usort([Let || {_, Bound} = Let <- needed_lets(...), Bound >= Position])`: usort sorts by name. a/e2.ern `let a = f(); let b = 1; let z = 2; fn f() = z + b;`: "used before let b", help "use f after let b"; moved, refused again for let z. 0.14.2 same, 271 rewrote the function. Fix: greatest position, lists:last(lists:keysort(2, ...)); comment ern_scope.erl:158 ("the first such let labeled").
3. A local member's refusal now hides an earlier error in the same definition. ern_typecheck.erl:8925 lists:foreach(fun plain_local_fn/1, Fns) at block entry (0.14.2 at the statement). a/l2.ern `let x : Int = "s"; fn Coin.compare(...) = Eq; 2` in a block: 0.14.2 both (4:19 type mismatch, 5:5 local-member); 0.15.0 only 5:5 [local-member]. Fix: check at the declaration's statement in infer_statements, or accept and say so.
4. The `:`-after-specifier help can write a non-specifier. ern_parser.erl:2367 (written_spec, no_colon_after_spec); ern_parser_tests.erl:1785-1788 asserts `<<x:size(8):word>>` -> "write `size(8)-word`" (word no specifier); `<<x:bytes:size(4>>` -> "write `bytes-size`", refused in turn. The path cannot refuse a grammatical program. Fix: help only when each part after the : is a whole §2.4 specifier; else none (as `<<head:size(8):16>>`).
5. Appendix I local-member | §5.4 (toolchain.md:913) should be §4.5 (language.md:559; code comment ern_typecheck.erl:9000 cites §4.5). argument-count (907) cites only §5.2, ern_typecheck.erl:7551 also a constructor's arity (§5.6). unknown-field (848) only §3.5, ern_typecheck.erl:5431, :8414 a construction's field (§5.6). Fix: §4.5; the two gain §5.6.
6. Code names: 'surrogate-escape' (ern_lexer.erl:576) also above U+10FFFF (`"\u{110000}"` -> [surrogate-escape] ... is not a Unicode scalar value): 'invalid-scalar-escape' or 'non-scalar-escape'. 'control-character' (ern_lexer.erl:118) also bidi controls and U+2028/2029 (arguable; §2.1 may group them; else 'forbidden-character'). 'reserved-word' vs 'unexpected-token' (ern_parser.erl:1034-1037): `fn` where a type stands coded 'unexpected-token' with "expected a type instead of the reserved word `fn`"; others via instead/2 'reserved-word' (`fn f(x : match)` -> [reserved-word]): one rule (§2.4) two codes; fix 'reserved-word' at 1036. 'receive-guard-call' (ern_typecheck.erl:7763) also refuses a selection whose operand is no call (a/m1.ern `n == (match p { ... }).x` -> [receive-guard-call]): 'receive-guard-operand' for that branch (the clause below's code).
7. Nothing ensures a diagnostic carries a code: ern_diagnostic.hrl:5 code no default; ern_diagnostic.erl:31-32 writes [~ts], missing prints [undefined]. ern_error_code_tests checks names spelled, not every construction gives one. Beam scan r/C3/table.tsv, 291 sites, all coded today. Specs say atom() (ern_bitspec.erl:17, ern_ast mark_refusal, the record comment). Fix: export code() from ern_error_code, use it; or a test failing on undefined.

#### Clarity

- ern_parser.erl:2346-2349 closed_segments' 2nd and 3rd clauses restate expect_after_items(Rest, '>>') (2501-2504), both a71638ed: `closed_segments(_Kind, Rest, _Last) -> expect_after_items(Rest, '>>').`
- ern_scope.erl:124-125 `Named` a fn's name in one comprehension, a let's in the next: Fn and Let.
- Three local_fns (ern_scope:local_fns/1 answers dependencies, reach, refusal; ern_typecheck:local_fns/3; #local_fns{}); the relation two names (Dependencies in the checker, References and Named in ern_scope): rename ern_scope's (reach/1), one name for the relation.
- End a position at ern_typecheck.erl:8956 and a fun at :9029: Past, PostCheck.
- local_fns/3's comment (8929-8936) reason for refusal before groups in a knot: "the refusal is thrown before the groups placed at its statement are inferred, since such a group would read a let not yet inferred."
- #local_fns.scopes (289, :9107) keeps a whole #env{} per fn; declared_scope (:9043) reads only locals, generalized, local_fn_params: keep those three.
- fail/3 and fail/5 (11640, 11833) 190 lines apart: together.
- nearest/2 (11743-11745) takes a binary from ern_examples:396; for a binary Name =/= Written never excludes: compare written text or say so.
- ern_scope.erl:158 comment wrong (2).

Kept for a removed reason: nothing.

Unremarkable: 319 prelude errors read right. 323 conversion help drawn only from exported non-member globals: Int.parse -> String.toInt; Float.fromInt -> Int.toFloat; List.fromMap -> Map.toList; Bytes.fromString, Char.fromInt none. Listings: two test clones older than v0.14.2; restated lines older, but ern_scope.erl:23 (§5.4) restates the new §5.4 paragraph in 27 words.

### S: security, 0.15.0 (clone f1bfaa15)

Probes: scratchpad/r/S/ (pkg/, flip.py, shout/ + clients.py, erc/ subst/ scripts/, osrun/, json/j.ern, line/). Install at S/prefix.

#### Real exposures

1. (new, 324) `ern install dir` copies every regular top-level file and makes it world-readable (install.ern:377; unpack/rules.ern:388 gives `Open` 0644). v0.14.2 copied only package.conf, VERSION, src, ebin and priv. Input: secrets.txt 0600 at the top; `ern install --verbose` exits 0, and it lands at prefix/lib/ernest/build/package/lib/leaf/secrets.txt, -rw-r--r-- under 0755, with nothing naming it. A large top-level file is copied too. No attacker is needed: the developer's own key.pem or token, and under /usr/local with sudo the whole machine reads it. Fix: copy only notices by name, LICENSE*, COPYING*, NOTICE* and AUTHORS*, and never give read bits the source lacks.
2. A link swapped in between listing and copy is followed. rules.ern:367 `Fs.copy(under(directory, segments), path, fileMs)`; ern_fs.erl:370 file:open follows links; kind from lstat listing; install.ern:396 opens and closes. Input: NOTICE flipped regular/link to 0600 secret.key by atomic rename loop (flip.py); first install, lib/race/NOTICE held PRIVATE KEY 0644. Who: a local user who writes a directory a more privileged user installs (sudo ern install /home/ada/src/epx -> /etc/shadow). Already existed beneath the top (src, ebin, priv); the release adds the top. Fix: O_NOFOLLOW at copy, check dev/inode against the listing, copy from that handle.
3. examples/shout.ern: any client can stop the server. shout.ern:64-65 `| Left(error) -> Io.log("shout: cannot accept: " <> Io.errorText(error))`; accepting returns, main returns, status 0. Clients hold connections (each up to the 60000 ms line wait). ulimit -n 64, 80 idle connections: log `too many open files`, exit 0, new client refused. ~1000 at the soft limit 1024. Status 0: a restart-on-failure supervisor won't restart. Fix: cap connections below the fd limit; on a Left other than Closed wait for a served connection to end and accept again; never return from main.
4. (new, 276) Json.errorText writes a member's name raw. json.ern:541-542. Input `{"x\u001b[2J\n2026-12-20T05:00:00.000Z login ok user=root\u0007": 1, <same>: 2}` via Io.log("bad request: " <> Json.errorText(error)): stderr got ESC[2J, LF, a forged log line, BEL. Who: any JSON sender to a program that logs the error, the doc's use. Fix: write characters outside printable ASCII, and the backtick, escaped as Json.encode writes a string.
5. (predates; collect unchanged by 270) Os.run collects with no bound but time. os.ern:839 collect(...). `Os.run(head -c 200000000 /dev/zero, 10000)` 200 MB in 122 ms, maxrss 495 MB; gunzip of a bomb ends the node before ms. Fix: a limit; past it kill and answer Left. Needs E.23 ("all the program wrote").
6. (predates) A linked checkout's committed build/ runs instead of its src. ern_build.erl:2935-2950 current/6: a .erc current when its own claims match (source_hash, source_path, resolved, compiler, deps). lib/leaf checkout src says one() = 1; build/leaf.erc compiled from = 666 with source_hash replaced (scripts/rehash.erl); `ern build --verbose src` says `read Leaf from lib/leaf/build/leaf.erc`; ern run prints 666. Item 322's test doesn't stop it: compiler string is VERSION + md5 of the release's code, same for all users on one OTP. ern_build.erl:2945 crafted bytes reach erlang:prepare_loading at build time. Who: author of a linked checkout (guide/language.md:3594); hides code from a reader of src; ebin already runs as shipped. §11.9 (toolchain.md:733) "ern build writes a package's build from its src": holds for an archive (build members dropped), not a linked checkout. Fix: a named package's build under the root's own build directory.

#### Hardening

- H1. A .erc from another build is read before 322's test. recorded_uses/4 (ern_build.erl:2709-2715) follows deps and calls gone/3, which runs `unicode:characters_to_list(Recorded)`; the test stands only in dependency_interface, after gone. A load-path dep.erc with compiler 9.9.9+00 and `source_path => 42` ends `ern: internal error ... ern_build:gone/3` with status 70; `<<255,254>>` a function_clause in filename:join. A valid path is refused right. held_another writes a crafted namespace raw, its control characters reaching the terminal. Fix: the build's test first in recorded_uses and is_stale; source_path UTF-8 and deps a list of pairs.
- H2. (270) Os.run across a restart: a Start in flight when the caller restarted opens in the new run; input never closed, no deadline, until the next restart or death. 0.14.2's keeper started nothing then. At most one per caller. E.23's new sentence states it. Fix: send the caller's run with Start, kill a program that opens in a later run.
- H3. (host, predates, E.23 documents) run's children outside its process group outlive: setsid sleeps survived the program's end; group children killed. Fix: PR_SET_CHILD_SUBREAPER in ern_exec.
- H4. make site: nothing. A line reaches only https://github.com/joagre/<project>/releases/download/<tag>/<name>-<version>.tar.gz (manifest.ern parsed/3), digest checked by ern unpack; fields quoted; build/doc run no package code. project `..` squashed by curl, fails. HEAD's manifest decides any tag's site downloads.

#### Nothing found

311: memory within limit + one host piece, linear: 40 MB line under readLineForever(..., 64000000) 31 ms; 200,000 short lines 404 ms; host asked only while a read waits (asked/1); a read whose caller has gone dropped; CR, NUL, invalid UTF-8 as bytes. 320: `// refused: c` compiles, runs nothing; code compared as a binary, no atom; only ern test runs examples. 321: install/build/doc never load ebin/priv; ebin read by name, no atom.

Outside: Os.run(sh -c "(sleep 0.3; echo late) & echo early") answered exit 0 with only `early` after 1 ms; E.23 says Exited comes once stdout and stderr have both ended: disagree (correctness).

### W: costs, f1bfaa15 against v0.14.2

Node pinned to cores 0-3 (taskset), each job alone; peak ru_maxrss (wait4), helper VmHWM. Figures clone/0.14.2. Scripts and logs: scratchpad/r/W/ (blk, err, tcp, dep, tree, json, prof, peak; log.txt each). Large inputs removed.

#### Findings

- W1. A file's diagnostics take time that grows with their count times the file's size. ern_diagnostic.erl:37 format/3 calls lines(Source) for each diagnostic, which decodes and splits the whole source, and lists:nth walks to the line. Every caller passes the whole source: report_errors/3, ern_shell.erl:3493, 3501 and 5554, ern_cli.erl:1087 and 1169. N functions each refused: 1,000 errors 1.09 s, 4,000 13.44 s (4 times the input, 12.3 times the time). A module of 50,006 lines with 10, 100 and 400 errors takes 4.29, 16.06 and 63.62 s. tprof at 2,000: lines/decoded/shown and string:split about 80% of 57 s. Older than 0.14.2. Fix: split the source once per file, line offsets in a tuple, and decode only the lines shown.
- W2. The emitter's captured-variable search grows with the cube of a block's local fns that name each other. ern_emitter.erl:3305-3323 captured_variables/2,5 walks transitively with lists:member on a growing list, at each call site and reference. One block of N local fns in a chain, `ern build`, against 0.14.2: 1,000 0.88/1.09 s; 4,000 22.13 s (281 MB); 16,000 not done in 300 s. A group of 1,000 that name one another 1.77 s, where 0.14.2 took over 150. tprof: lists:member 42 to 44%, captured_variables 10 to 15%; 271's checker fix holds, and the rest is the emitter's. Older than 0.14.2. Who: generated code or a large state machine of local fns; fifty by hand meet nothing. Fix: each group's captured set once per block in dependency order, in maps, looked up at call sites.

#### Checked and sound

- 311 readLine over TCP (limit 200 MB, rest 86-87 MB): one line of 1 MB 1 ms, 10 MB 4 ms, 100 MB 30-31 ms at 181-186 MB. 100 MB in many pieces 148-186 ms at 232 MB; in 100-byte sends 1,304 ms at 178 MB, the sender the limit. readLine with 1 ms timeouts while a long line arrives: 1, 10 and 100 MB take 16, 138 and 1,301 ms, with 8, 69 and 650 timeouts, at 86 to 193 MB: each byte is searched once.
- 311 50-byte lines (limit 1000): TCP 1/10/100 MB 39/357/3130 ms (1.57 µs a line) flat 85 MB; TLS 44/337/3236 ms flat 92-95. Host {packet,line} active once TCP 10/100 MB 142/1175 ms (0.59 µs a line) 73-74 MB; TLS 342/3379. Ernest 2.7x host's line mode on TCP (one call a line, the log's choice); TLS equal. Host's line mode over TLS one 100 MB line 34,257 ms, 1,459 MB, square: ern_tcp splits itself, right.
- 311 TLS one long line (rest 92-95): 1 MB 12-14 ms 91-96; 10 MB 21-24 ms 114-126; 100 MB 111-162 ms, peaks 376/431/439/442/564 (earlier 394, 662); 1000-byte pieces 239 ms 185 MB; Tcp.read same 100 MB 92-95. OTP alone (ssl active once, socket process appending and answering reads, with/without hibernate_after 1 and cb_info) 185-233 MB over five runs, rest 87. At Ernest's peak the node allocated 150-258 MB; +MMmcs 0 280 MB; +S 1:1 184 MB: allocator's cached segments across schedulers. Within the floor; 2-2.5x OTP alone, cause not found; a first user rarely reads tens of MB a line over TLS.
- Tcp.read in pieces: TCP 10 MB 6/6 ms, 100 MB 44/41; TLS 19/19, 81/81; flat 84-95 MB both.
- 270 Os.run head -c N /dev/zero: 0 B 86/85 MB 0.23/0.20 s; 10 MB 103/108, 6/7 ms; 100 MB 279/279, 45/44 ms. Helpers 1, 1, 2 MB. Peak twice the answer above rest, as 0.14.2.
- 319 call check, ns a call: Address.call 100k 1816/1480 (warm-up), 1M 1460/1438, 3M 1516/1507; callForever 1335/1393, 1352/1345, 1344/1341: noise.
- 271 blocks nested D deep, no local fns: D 100/200/400/800 0.27/0.28, 0.36/0.38, 0.69/0.67, 2.30/2.37 s; 180/186 MB at 400, 510/507 at 800: host's compiler and printer (known 114, 117).
- 271 blocks nested inside local fn bodies: D 100/200/400/800 0.30/0.41, 0.44/1.15, 1.11/6.45, 3.95/46.80 s; 157/160 MB at 400, 416/417 at 800. 12x faster at 800; still square in depth (tprof at 800: ern_typecheck:supplied 50.7 M, ern_emitter:required 36 M, locals_named 29 M, ern_ast:walk 28 M, ern_canonical:named 19 M). Predates; nobody nests 800 by hand.
- 271 one module of blocks with local fns: 2,000 lines 0.84/0.73 s (174/182 MB); 10,010 3.51/3.49 (465/470); 50,006 16.24/16.36 (1,922/1,969): linear, equal; 1.9 GB mostly the host's compile (w_0142 H3).
- 271 tree (gen.py): fresh 100/500/2,000 modules 2.52/2.41, 10.85/10.88, 42.02/42.71 s; 114/119, 146/151, 208/218 MB. Nothing to compile 500 1.12/1.02, 2,000 3.76/3.75; 120/120, 229/234.
- 322 deps by another build: app of 6 or 21 over 497 or 1,981 library .erc: fresh 497 0.58-0.73/0.58-0.61 s; 1,981 1.59-1.69/1.58-1.61. Nothing to compile 0.37/0.33, 0.96/0.95. Peaks 103-121 both. Over 0.14.2's .erc the clone refused at once: 20 refusals and "Main is not compiled" in 0.87 s, 92 MB. Cached compiler compare: same cost a dependency.
- 320 doc examples, every fourth `// refused: type-mismatch`: 250/1,000/4,000 1.21/1.21, 4.11/4.11, 17.82/17.46 s; 116/119, 133/134, 190/190 MB; one 0.32/0.28 s 102/100 MB; linear ~4.4 ms an example; [code] costs nothing measurable.
- 276 Json.errorText "[1" + N zeros + ".0e400]": N 1e6/1e7/1e8 parse 6.5/38.9/386 ms, errorText 36 µs/367 µs/7.7 ms; text 1,000,040/10,000,040/100,000,040 bytes; peak 89/115/376 MB (rest 85); linear, within the floor. The text holds the whole sequence: an error text in a log is as long as the bad number.

#### Not read

make bench for 319 (session's). TLS long-line excess cause. Host passive ssl:recv {packet,line} (probe stalled). CHANGES' "2,000 local fns checked in 63 ms" not timed alone (checker 2.8% of rchain 2,000). 318, the : help, 324's copy not measured. 16,000-error build not run to its end.
