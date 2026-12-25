# The findings of the release review before 0.16.1

Found on 2026-12-24 over commit `19118709`, by the release review of [`reviews/release.md`](reviews/release.md) for a patch: steps 1, 4, 5 and 6 whole, `make sections` and the checks the patch's changes reach of step 2, and the readers K, C, S and W of step 3 (the log's *The Review of 0.16.1's Lines, Decided*). The lines sorted from the readers' lists come first, and the lists stand whole below. A finding is named by its reader's letter and number; C's two parts are numbered through, C13 to C27 being the second's C2.1 to C2.15.

The readers' briefs, their scratch directories and the checklist are kept outside the repository, in the session's probes directory, `release_0161/`.

## The readers

| Reader | What it read | Its findings |
|---|---|---|
| K | the report's diff since `v0.16.0`, 40 lines added and 31 removed, cold | 7 defects, 11 of clarity, 1 of the language, 13 sentences read twice |
| C, part 1 | the command line, the builder, the nodes and the shared code | 3 defects, 9 of clarity |
| C, part 2 | the shell's Erlang and the installation | 6 defects, 9 of clarity |
| S | security, over what the patch changed where untrusted input reaches | 4 real exposures, 1 hardening, 1 of clarity, 3 of the language |
| W | the peak and the time against the input, over each changed job and function, 0.16.0 beside it | 1 cost the release made, 1 older that it adds to; the rest equal to 0.16.0 or faster |

## The checks

On nike, OTP 29.1.3, in a fresh clone at `19118709`. `make` passed in 11 seconds, and `make test-full` in 468 seconds with no test run again. The listings were made in the clone and handed to the readers. Step 6: no OTP release since 29.2.1 and 28.5.0.11, both of 2026-12-21 and read in 0.16.0's review, and no followed issue changed since.

Of step 2, `make sanitize` is not run, since the helper's C is unchanged, nor `make test-browser` and the panel, since the site's client and the shell's reader are unchanged. `make sections`, `make load`, `make service` and three runs of `make bench` run over the review's fixes, on the idle machine.

W ran alone, on cores 0 to 3, against 0.16.0 built from its tag beside the clone.

Over the review's fixes, at `7d06f33a`, on the idle machine: `make sections` named no section without a test, and `make load` and `make service` passed. `make test-full` passed over each fix before its commit.

Three `make bench` runs over the fixes read against 0.16.0's release run. Two runs beside them were set aside, since work of an agent's ended during them and rows of the host's alone, its compiler's first run, stood a quarter above. The spawn that crosses to a peer stands 23 to 50% above in its emit, load and code frame steps. Run in turn with 0.16.0 built from its tag, twice each, `make bench-code` gives the same figures or lower for this commit, so 0.16.0's release run was a fast one and nothing of the patch moved them. `Address.call` among eight callers and a key put and taken among 24 processes stand a fifth above in two runs, each with a run within it, and nothing on their paths changed since 0.16.0.

The round read the fixes' lines at `383fe7c1`, and its 21 lines were fixed in `982bcec4` and `452290fb`. A second round read those fixes' lines at `452290fb`, and its 14 lines were fixed in `8c450545`, the changed sentences of §4.2 and §8.4 read cold. The log's *The Round of 0.16.1's Review, Decided* and *The Second Round of 0.16.1's Review, Built* say how each line was decided. Over `8c450545`, on the idle machine, `make sections`, `make load` and `make bench` passed. `String.toInt` failing at depth 8 stood a quarter above 0.16.0's release run, though nothing on its path changed, and `make bench-core` run again gave 1.57x, within the review's earlier runs.

## The lines

### Decided with the user, 2026-12-24, as recommended

- **D1. A run takes a program's module in place of a library's where its exported types match** (K1). A named package's module then calls the program's `Crypto`. A run refuses the module as §11.1 refuses one, by the file found, whatever its interface; §4.2's repeated sentence goes, and §11.2 says so. Code: the run, with C1.
- **D2. The remedy for a root package's `ernest` earlier than a named package's** (K4). One line, naming the latest release the named packages name and the first package of it in the manifest's order (§11.9).
- **D3. A page keeps a footer its package no longer has** (K5, C3). A page whose footer would differ is written again (§11.4).
- **D4. An archive's `VERSION` and a manifest read whole** (S3). A job reads at most 4 KiB of a `VERSION`, a longer one not of its form, and refuses a manifest larger than 1 MiB, `ern build: package.conf: larger than 1 MiB` (§11.9).
- **D5. `ern install dir` makes a private file below the top readable by every user** (S4). A directory the job copies that not every user may read and enter, and a file below the top that not every user may read, are refused: `ern install: /home/ada/src/epx/priv/key.pem may not be read by every user` (§11.9). Principle 3, as at the top since 2026-12-20.
- **D6. A link swapped in while `ern install dir` copies** (S1). The narrower promise: an entry changed between the listing and the copy is copied as it then stands, so whoever may write the directory while the job runs decides what is installed (§11.9). A hard link is a known line.
- **D7. `$HOME/.ernest/startup` runs whatever its mode** (S5). It is held to the configuration directory's rule: a startup file others may write is reported and not run (§11.2.15). The owner is a known line.
- **D8. Item 374's words** (issue 141). A module's name in a `foreign fn` holds only characters from U+0020 to U+007E and from U+00A0 to U+00FF (§8.4), refused as `malformed-implementation` with ``help: the host takes a module's name of Latin-1 characters, and no control character``. The reading for the decision found that a character above U+00FF ends the build the same way, `non_latin1_module_unsupported`, so the sentence holds both.

### To fix in the report

Made by the session with D1 to D8.

- **K3**: §11.9's line of an installed package ends with its remedy.
- **K7, K10, K15, C2**: §11.4's footer: the toolchain's, `Ernest 0.16.1`; a named package's module names its package and its own `VERSION`; any other module the job is given, by a directory or a file, the root package's; the toolchain's where the `since` line names no package.
- **K8**: §11.4's older sentence on the document's last line goes.
- **K9**: §11.1, "the session's source root (§11.2)" and "the loaded module's root (§11.2)".
- **K11, K12, C27**: §11.5, a refusal with no help line where a `use` would not reach; the `:load` that the name itself names, and else the `:load` first.
- **K13**: §11.9, the rule "is not made where the root package is the installation's".
- **K14**: §11.9, the ending at or under a package's namespace, the version the installation's entry names, and the installation's manifest read for this ending alone.
- **K16**: §11.9, three packages, and standard error.
- **K17**: G.6's repeat named by the name whose second appearance comes first; `List.flatten`'s citation, admission rule 4; the two rows of §11.5's table for a `use` made one; §11.9, "which names it in a page's footer".
- **K18**: §11.7, `-dev` for a build made in a checkout and one `make install` installs from it.
- **K's sentences read twice**, 1 to 13: §4.2's, §11.1's and §11.2's hiding sentences split, §11.5's conversion and `use` helps, and §11's line of `ern install` with no argument.

### To fix in the code

Agents, one area at a time, each with a test that fails before.

- **The hiding refusal**: D1; C1, the run names its first dependent among the modules it takes, as the build does; C13, `:load` names one module, once; C14, a form an earlier `:load` took is refused by its file; C15, the load help gives the refusal where `:load` would give it; C8, C9, C19, C21 to C24, names and comments; C10 and C26, the design documents and the glossary.
- **Packages and pages**: D2; D3; C2, a named package's `.erc` names its own version; D4's manifest and `VERSION` bounds in the Erlang that reads them; C4, the usage line in the glossary's words; C6, C7, C11, C25, names and shapes.
- **The shell's Ernest and startup**: D4 in `ern unpack`; D5 and D6 in `ern install dir`; D7.
- **The checker**: D8, with item 374, and the blank name the host refuses too.
- **The runtime**: S2, `Tcp.connectTls`'s file of certificates answers in Ernest's words, `no certificate`, where the host raises, as E.18 says.
- **W1**: `Json.parse`'s refusal of a repeated member takes 2 to 2.6 times 0.16.0's, a foreign call to decode each name. The scan compares a name's bytes, and the host decodes only a name that holds a `\`, so two names are equal exactly where the host's are (*A Repeated Member's Own Place, Built*).
- **W2**: a first segment found nowhere lists the source root and the load path again for each refusal, older than 0.16.0, and item 372 reads the installation's manifest at each. The listing is taken once a module, and the manifest read once a job. `ern doc --man` lists the toolchain's libraries once a page for the footer, once a job.
- **C18**: after a refused `:load`, the help writes the `use` alone, since §11.5 writes `:load` first only where it would load the module.

### Known

- **K2**: the help for a type a `use` names stands wherever the type is written, once the build gives the check the interface of the module that declares it, which is known issue 18; item 363 closes it.
- **K6**: a load path's module refused as naming the library's module where it names its own root's.
- **S1**: a hard link to a private file, where the host lets a user make one, is copied as a regular file.
- **S5**: a startup file is not tested for its owner.
- **C17**: `ern install`'s refusal of an installed package moved out of `lib` names the manifest and itself as the remedy.

### Felt

- **K19, S's third**: a hole takes a name or a field alone, entry 376.
- **S's first**: a spawn's address left unused stops the build, entry 377.

### Dropped

- **S6**: E.1 promises a refused file's text in the host's words; once S2 is fixed no path is known to write a file's bytes, and a promise past the host's would need a mechanism.
- **C5**: an application's module names its first segment in its footer, `main 0.7.0`, as its `since` line does (the log's *A Package's Manual Page Names the Package, Decided*); a root package of two namespaces is no package `ern install` takes, so its pages are its author's alone.
- **S's second**: `monitor` takes a `Process` and `spawn` answers an `Address`; `spawnMonitored` spawns and monitors in one call (§6.2), which the probes did not use.
- **C16**: the shell counts every library's and named package's build for §11.1's test, where `ern build` counts what it takes, so a lone `ansi.ern` is refused by `:load` alone. §4.2 says a session takes every library and every named package on its load path, so the shell keeps the report's rule; the fix's build found the sentence.
- **C12**: three copies of one program in `ern_cli_tests`, older than the patch, which the next full review reads.

## The readers' lists

### K, the cold reader

Seven defects, eleven matters of clarity, one place the language made the work harder. All runs are in `/home/jocke/.claude/projects/-home-jocke-src-ernest/probes/release_0161/scratch/K`, with the clone's `bin/ern` or the scratch installation `prefix/bin/ern` (`ern 0.16.1-dev`). `CLONE` is `/home/jocke/.claude/jobs/40c5f19a/tmp/r161`.

#### Defects

**K1. §4.2 and §11.2 disagree on the run's refusal, and the run follows neither whole: a named package's module silently calls the program's module.**
- Place: `report/language.md` §4.2, the paragraph the diff rewrote; `report/toolchain.md` §11.2, "A module compiled against another interface...".
- Quote, §4.2: "It is refused where the job compiles it, and where a run, a session or a node takes it compiled", and "A run that finds it in place of the library's module, for a module compiled against the library's, is refused (§11.2)."
- Quote, §11.2: "A module compiled against another interface of a module it depends on ... Where that module stands under another root ... the refusal is §11.1's".
- Wrong: §4.2 refuses without condition. §11.2 refuses only a module "compiled against another interface". §11.1 says the interface holds each definition's hash, so a program's `Crypto` with other bodies is another interface even by §11.2. The run compares the exported types alone.
- Shown, in `hidepkg/`: the named package `leaf` has `export fn h(b : Bytes) : Bytes = Crypto.sha256(b)`; `src/main.ern` prints `Leaf.h(<<1>>)`; `src/crypto.ern` is built singly.
  - With `src/crypto.ern` holding `sha256` alone: `ern run build/main.erc` prints `ern run: build/crypto.erc: Crypto hides the library Crypto, which the package leaf names; give crypto another name`, status 1.
  - With `src/crypto.ern` holding G.9's four signatures, each body answering its argument: `ern run build/main.erc` prints `<<1>>`, status 0. The package's module ran the program's `sha256`, not SHA-256.
  - The same with a `--load-path` module in `hide/app`: `read Crypto from crypto.erc`, then `<<1>>`. Without the program's `crypto.erc` it prints the 32-byte digest.
  - Directory mode (`ern build src`) and `:load Crypto` do refuse. The hole needs single-file builds.
- Fix: §11.2 refuses by the file found, whatever its interface; or §4.2 narrows its promise to a module whose exported types differ from the library's.

**K2. The new help of an unknown type that is a `use`'s last segment is missing where it is most often met.**
- Place: `report/toolchain.md` §11.5, "An unknown type written unqualified that is the last segment of a `use`...".
- Quote: "has the help that writes that type in its shortest form there (§4.2) in place of the nearest name's, ``help: write `Epx.Window`; the `use` names the module``".
- Wrong: the rule names no position. In a module the help stands only in a function's result type and a block's `let` annotation.
- Shown, in `helps2/` (`epx.ern` exports `type Window`, `epx/window.ern` is a module), `ern build main.ern`:
  - `use Epx.Window` / `export fn f() : Window = Epx.Window(1)` gives `unknown type Window` with ``help: write `Epx.Window`; the `use` names the module``.
  - `export fn f(w : Window) : Int = 1` gives `main.ern:2:17: [unknown-name] unknown type Window` and no help.
  - No help either for `fn f(w : List(Window))`, a lambda's parameter, `export let x : Option(Window) = None`, `export type T = T(Window)` and `export type alias T = Window`.
  - At the prompt, `fn f(w : Window) : Int = 1` after `use Epx.Window` does get the help.
  - The nearest name's help stands in all those positions: `export fn f(w : Optional(Int))` gives ``help: the nearest name is `Option` ``.
- Fix: give the help wherever an unknown type is refused, as the nearest name's is.

**K3. §11.9's example of an installed package's line is one `ern install` never writes.**
- Place: `report/toolchain.md` §11.9, the paragraph the diff split off, "The root package's line names its manifest...".
- Quote: "a named or an installed package's names the package, `ern install: http 0.1.0 is written for ern 0.13.0, and this is ern 0.14.0`", then "and an installed package's with `; install a later release of http`."
- Wrong: the first example shows the line without the ending that the next sentence gives every such line.
- Shown: `ern install pk/delta` (`ernest` 0.13.0, a module that does not compile) prints `ern install: delta 0.1.0 is written for ern 0.13.0, and this is ern 0.16.1-dev; install a later release of delta`. `ern install` with no argument and `ern uninstall beta` write the ending too.
- Fix: end the first example with `; install a later release of http`, or drop it for the two that follow.

**K4. The new rule's remedy does not pass the build where two named packages name later releases.**
- Place: `report/toolchain.md` §11.9, **The build**, third rule.
- Quote: "`ern build: package.conf: written for ern from 0.15.0, and matrix 0.4.0 from 0.16.0; write "ernest": "0.16.0"`".
- Wrong: the report does not say whether there is a line for each package or which release the line writes. The build writes one line a package, each with that package's own release.
- Shown, in `proj/` (root `ernest` 0.15.0, `leaf` 0.16.0, `mid` 0.16.1), `ern build src`:
  ```
  ern build: package.conf: written for ern from 0.15.0, and leaf 0.1.0 from 0.16.0; write "ernest": "0.16.0"
  ern build: package.conf: written for ern from 0.15.0, and mid 0.4.0 from 0.16.1; write "ernest": "0.16.1"
  ```
  With `"ernest": "0.16.0"` written as the first line says, the build refuses again with the second line.
- Fix: every line writes the latest release that the named packages name, and the rule says so.

**K5. A page keeps a package's version that the package no longer has.**
- Place: `report/toolchain.md` §11.4, **What is written**.
- Quote: "the `VERSION` whose version a page's footer names".
- Wrong: the rule is silent on a `VERSION` removed, or made not of its form, after the page was written. The page then stands, naming the old version.
- Shown, in `proj/`: with `VERSION` 1.2.4 the footers are `main 1.2.4` and `shop 1.2.4`. After `printf '1.2\n' > VERSION`, and again after `rm VERSION`, `ern doc --man --verbose src` writes nothing and the footers stay `1.2.4`. A fresh doc root with the same malformed `VERSION` gives `Ernest 0.16.1\-dev`.
- Fix: a page whose footer would differ from the one that stands is written again; or the report says the old page stands.

**K6. The refusal says a load path's module names the library's module where it names its own root's.**
- Place: `report/toolchain.md` §11.1, "where a compiled module the job takes from the load path ... depends on the library's module".
- Wrong: the rule is about a module that depends on the library's module. The build tests the namespace alone.
- Shown, in `hide/ext4` and `hide/app4`: `ext4` holds its own `crypto.ern` (`mine`) and `leaf.ern`, which calls `Crypto.mine`. Without a program's `crypto.ern` the program runs and prints `7`. With one, `ern build --load-path ../ext4 .` prints `ern build: crypto.ern: Crypto hides the library Crypto, which the module Leaf names; give crypto another name`. `Leaf` names `ext4`'s `Crypto`, not the library's.
- This corner must be built on purpose.
- Fix: the test reads which module the compiled form records; or §11.1 says "a module at the library's namespace".

**K7. The footer of a package's page whose module's `since` line names no package is unsaid, and comes out as Ernest's.**
- Place: `report/toolchain.md` §11.4, "names instead the package, as the module's `since` line names it".
- Wrong: a `since` line names no package where the first segment is a library's namespace, which §4.2 allows a program (`time/zone.ern`). The report is silent on that page's footer.
- Shown, in `proj/` with `VERSION` 1.2.6: `src/time/zone.ern` and `src/json.ern` get `.TH "Ernest.Time.Zone" "3ern" "" "Ernest 0.16.1\-dev" "Ernest Manual"`, while `main.ern` and `shop/order.ern` get `main 1.2.6` and `shop 1.2.6`.
- Also unsaid: one root package gets as many "package" names as it has top namespaces.
- Fix: a sentence: "Where the `since` line names no package, the footer is the toolchain's."

#### Matters of clarity

**K8. §11.4 says the document's last line twice, with two versions.** The new paragraph has "`Generated by ern 0.16.0 from src/net/http.ern.`". The next paragraph still has "The last line of each document names the toolchain's version text (§11.7) ... `Generated by ern 0.11.0-dev from src/net/http.ern.`". Fix: delete the older sentence.

**K9. "the shell's source root" has two meanings in §11.1.** The new sentence: "the build root, the loaded module's root and the shell's source root". In §4.2 and in §11.1's **Source root**, "the shell's source root" is the toolchain's own, which provides `Ernest`. Here it is the session's `--source-root`: in `hide/app2`, a `leaf.erc` under the session's source root is passed over and gets `Leaf was compiled against another Crypto; build Leaf again`. "the loaded module's root" is used here before §11.2 defines it. Fix: "the session's source root (§11.2)" and "the loaded module's root (§11.2)".

**K10. The toolchain's footer is not given.** "its footer the toolchain's version text (§11.7)", and the version text is `0.16.1-dev`. The page writes `Ernest 0.16.1-dev`. The diff gives an example for the package's footer only. Fix: add the example `Ernest 0.16.1`.

**K11. "It writes none" (§11.5).** None of what: no `use`, or no help line at all? The run gives no help line, and the nearest name's help does not return (`helps/top/app.ern`). Fix: "The refusal then has no help line."

**K12. Two sentences on the prompt's `:load` read as rivals (§11.5).** "At the prompt the `:load` that §11.2 answers with stands in its place." Then: "a help that writes the `use` of a module the session has not loaded ... writes that `:load` first". They are disjoint only once §11.2's "longest module ... that the name names, or whose name begins it" is worked through. The run agrees with both: ``help: :load Shop.Order, then write `use Shop.Order`, and `Order` then names it``. Fix: join them, the first for a module the name itself names, the second otherwise.

**K13. "the installation's package is held to none" (§11.9, the new rule).** None of what? The run: `ern install` does not make the rule. Fix: "and is not made of the installation's package."

**K14. The new ending's reach is a guess (§11.9, "matrix 0.4.0 is installed, and a package reads only what package.conf names").**
- "at the namespace": `use Alpha.Sub` in a file gets the ending, so under it counts too.
- "the shell's": `:load Alpha` gets it; `:browse Alpha` and a `use` at the prompt (`no module Alpha.Sub is in scope`) do not.
- "holds": the manifest's entry or the directory under `lib`, and which of them gives the version, is unsaid.
- It is the first rule that has a job in a project read the installation's package. §11's "Started where there is none ... read the installation's package" does not say so.
- Fix: one sentence each.

**K15. Which modules are "in" the root package for the footer (§11.4, §11.9).** `ern doc --man other` (a directory outside `src`), `ern doc --man src/main.ern` and `ern doc --man build/main.erc` all write the root package's version: `extra 1.2.6`, `main 1.2.6`. §11.4 says of a `.erc` "the job reads that file alone". §11.9's "Every module a job compiles in a root package counts as the root package's" is said of the `ernest` line only. Fix: say it once for both.

**K16. `ern install` with no argument: three packages and the stream are unsaid (§11.9).** The report gives one and two. The run writes `ern install: alpha 0.1.0, beta 0.2.0 and gamma 0.3.0 are installed`, on standard error. The line also names a package that did not build, at status 1. Fix: an example of three, and "on standard error".

**K17. Smaller.**
- G.6, "by the first name that object names a second time": the name whose second appearance comes first (`{"a":1,"b":2,"b":3,"a":4}` answers `b` at column 14), which the words do not settle.
- §11.5, `List.flatten`'s "(Appendix E.0)": it is admission rule 4, which the other citations there would name.
- §11.5's table: the two rows for a `use` (a `.` and a name; a `{`) now give the same help and can be one.
- §11.9's first paragraph: "whose pages' footer names it".

**K18. Outside the diff, met on the way.** §11.7 gives `-dev` to "the repository's own build", and §11.9 says that build refuses `ern install`. The installation `make install PREFIX=...` makes from the clone says `ern 0.16.1-dev` and takes `ern install`. Fix: §11.7 names the installed build made from a checkout.

#### Where the language made the work harder

**K19.** A hole takes a name or a field alone: `"\{label}: Left \{Io.errorText(error)}"` was refused (`[malformed-hole]`, with a clear help), and each such line became `<>` joins. Nothing else stopped me: the helps for `Command` (``write `Os.Command` ``) and for `main`'s missing mailbox were right the first time.

#### Kept for a reason a later rule removed

- §11.4's older "The last line of each document..." sentence (K8).
- §11.9's `ern install: http 0.1.0 ...` example without its ending (K3).
- §4.2's last sentence, "A run that finds it in place of the library's module ... is refused (§11.2)", repeats the sentence before it, "where a run, a session or a node takes it compiled" (K1).
- The second of the table's two rows for a `use` (K17).

#### Sentences of the diff I read twice

1. §4.2, "…where a compiled module that the job takes from a root other than the program's own (§11.1) depends on the library's module": a noun left out ("the program's own" roots), defined only in §11.1.
2. §4.2, "`Code.load` refuses it only where that compiled module is…": "that" points back two sentences.
3. §4.2, "A run that finds it in place of the library's module, for a module compiled against the library's, is refused": three modules, one named "it".
4. §11.1, "refuse a module whose namespace is that of a module of a library of the toolchain's own …, and whose source lies outside …, where a compiled module the job takes from the load path …, a library's of the toolchain's own and a named package's … among them, depends on the library's module": a chain of possessives and four ideas.
5. §11.1, "The refusal names one module that depends on the library's module by its library or its named package, and by itself where it has neither": "by" hangs far from "names"; "by itself" means by its own name.
6. §11.2, "Where that module stands under another root of the load path than the loaded module's, and the module found for a library's module it depends on is not the one that library's build holds": "that module" points back; "another … than" split.
7. §11.4, "The footer of a module's page in a package that holds a `VERSION` (§11.9) names instead the package, as the module's `since` line names it, and that version": is the page or the module in the package; "as … names it" points at another paragraph's rule.
8. §11.5, "It writes none where a `use` written there does not reach the module, from `Top.App` where `Shop` is `Top.Shop`": "none"; the example is three facts in nine words.
9. §11.5, "An unknown name `X.toT` … has the help line that names the conversion the rule places in the type built": "the rule" points back; "the type built".
10. §11.5, "An unknown type written unqualified that is the last segment of a `use`, the module's or the session's, whose target also names a type that code there may write, has the help that writes that type in its shortest form there": five clauses before the verb.
11. §11.9, "The rule is made where the rule above passes and the root package's `ernest` is of its form, and the installation's package is held to none."
12. §11.9, "Where the root package is not the installation's, and such a refusal names one at the namespace of a package the installation's package holds and the root package's manifest does not name": "such a refusal", "names one", two possessives.
13. §11.9, "…and, `ern install` with no argument, which packages are installed (below)": the verb is missing from the inserted phrase.

#### What agreed with the report when run

- The fault's line under `ern run`, `ern test` (`, started by the case "via a helper"`) and the shell: `the process <process.154> of Main.main:21 faulted: division by zero`, the number `Io.show(Process.current())` writes; the entry process's `Main.main faulted: ...`.
- E.17's `Left(Other("file name too long"))` in eighteen `Fs` functions, `Code.load`, `Code.hashes` and `Os.run`; E.23's working directory, `Other("aaa…: file name too long")`.
- G.6's repeated member in eighteen texts: position, byte-order mark, an escaped name, the cut at 40 code points, and an error before the object's end.
- The helps for `X.toT`, `T.fromX`, `T.parse`, `List.flatten` and `List.concat`.
- The help that writes a `use`, in a file and at the prompt, before and after `:load`.
- The table's rows for a `use`.
- The order and the status of every case of §11.9's changed rules:
  - the manifest's form, then the named package's lines;
  - the new rule not made where the running `ern` is too early for the package, or the root's `ernest` is not of its form;
  - the earlier-`ernest` line after its package's errors and before `Main is not compiled...`;
  - the root's line under `ern doc`;
  - status 1 throughout; `ern install` at status 0 where all build.
- §11.1's order of the refusal's named module: `Aleaf` before `Leaf` within a root, `Zeta` first when its root is first.
- The fragments of §4.2, §5.7 and §6.5 that no test checks compile with a context around them.

#### What I read and what I did not

- **Read whole**: §4.1 to §4.3; §11's opening, §11.1, §11.2 in `toolchain.md` with 11.2.14 and 11.2.17, §11.4, §11.5, §11.7, §11.8, §11.9; in `shell.md` 11.2.6 to 11.2.8; Appendix E.1, E.17, E.28, G.6, G.9; `diffs/report.diff`, `report_sections.txt`, `unchecked.txt`, `edits.txt`.
- **Read with long lines cut**: E.0 past about 2,200 characters a line, and §11.5's table past 1,500.
- **Read in part**: E.21 (the fault report's type and `subscribeFaults`), E.23 (the working directory's sentence, signatures), E.24's head, E.2, E.5 and E.11 by their signatures, Appendix F by the entries on the diff's terms, and the fragments of §5.7 and §6.5.
- **Not read**: §0 to §3, §5 to §9 otherwise, Appendices A, B, C, D, H and I, the rest of `runtime.md`, `shell.md` and the library. Nothing outside the report.
- **Not run**: a node under `--config-dir` (§4.2's `ansi.ern` example), `Code.load`'s refusal, `:reload`, `ern install` from an archive, and K1 with a library of the toolchain's own in the package's place (it would need the library's source, which my brief does not let me read).
- The clone is unchanged (`git status` empty) and no process of mine runs. The scratch directory holds 5.8 MB, the installation among it.

### C, part 1: the command line, the builder, the nodes and the shared code

Reader C1: the toolchain's code (cli, builder, nodes, shared), commit 19118709 against v0.16.0.

The clone is `/home/jocke/.claude/jobs/40c5f19a/tmp/r161` (paths below are relative to it). My scratch directory is `/home/jocke/.claude/projects/-home-jocke-src-ernest/probes/release_0161/scratch/C1`, which holds probe directories t1 to t10. Every run used `HOME` set to the scratch directory. No process of mine is left running.

#### Defects

**C1.** `src/toolchain/builder/ern_build.erl:651-663` (`hiding_found/6`) and `dependents/3` at `:671`.
- Quote: `hides(Found, Dependency, Library, dependents(Libraries, LoadPath, [User | Taking()]))`
- What is wrong: the run's refusal reads every named package's build and every library's build whole. It does not limit them to the modules the run takes. So `ern run` names a package the program never takes, and the build of the same program names a different one.
  - §4.2: "The modules a job takes are those it is given and each module they depend on, for `ern build` and `ern doc` as for a run."
  - §11.1 says the refusal names the first such module in the load path's order.
  - §11.2 says the run's refusal "is §11.1's".
  - The build takes the right route: `refused_hiding/4` → `reached_dependents/3` → `hides_reached/4`.
- Program (t9): the root package names `alpha` then `fancy`. Both packages use `Crypto`. The program has `src/crypto.ern`, and `main.ern` uses `Fancy` only.
  - `ern build src` printed: `ern build: src/crypto.ern: Crypto hides the library Crypto, which the package fancy names; give crypto another name`
  - After building a file at a time, `ern run build/main.erc` printed: `ern run: build/crypto.erc: Crypto hides the library Crypto, which the package alpha names; give crypto another name`
- 0.16.0 already read whole builds here. Item 364 rewrote this function and the report's sentence, and left this part as it was.
- Fix: in `hiding_found` use `hides_reached(Found, Dependency, Library, reached_dependents(Libraries, LoadPath, [User | Taking()]))`. For a `--config-dir` node, which takes its whole load path, let `Taking` give every module of the load path.

**C2.** `src/toolchain/cli/ern_cli.erl:916-944` (`page/4`, `root_version/1`).
- Quote: `%% page, naming its source, Source, and in its footer the root package's version where it holds one`
- What is wrong: `ern doc --man` given a named package's `.erc` names that package with the root package's version.
  - §11.4: "The footer of a module's page in a package that holds a `VERSION` names instead the package … and that version."
  - §11.9 allows `ern doc` to take a named package's `.erc`.
- Program (t6): root `VERSION` 0.7.0, `lib/leaf/VERSION` 1.2.0. `ern doc --man lib/leaf/build/leaf.erc` printed `.TH "Ernest.Leaf" "3ern" "" "leaf 0.7.0" "Ernest Manual"`.
- Fix: for a `.erc` under a named package's `build`, take the version of the `#named_package{}` the options carry. Take the root package's version only for a file outside `lib`.

**C3.** `src/toolchain/builder/ern_page.erl` (`version_modified/2`, `pages/7`). This is a corner, and the report is silent on it.
- What is wrong: a page whose footer names `epx 0.7.0` is not written again once that `VERSION` is removed, or once it is no longer of its form. A fresh page would name `Ernest 0.16.1-dev`.
- §11.4's "What is written" lists only the `VERSION` "whose version a page's footer names".
- Program (t5): ran `ern doc --man src`, then `rm VERSION`, then `ern doc --man src` again. The footer still read `epx 0.7.0`. It still read so after a `VERSION` of `0.7` (not of its form) was written with an old mtime.
- Fix: a line in `docs/known_issues.md`, or a report sentence that the page is written again where its footer would change.

#### Clarity

**C4.** `src/toolchain/cli/ern_cli.erl:274`.
- Quote: `install    add a package to the installation, or build and name its packages`
- What is wrong: the new verbs leave the report's and the glossary's words.
  - The glossary's package verbs say "Not `installs`, `adds` …: a package by `ern install` alone, which enters it".
  - §11.9 says `ern install` "enters a package into the installation's package".
  - "Name" here means "list", but the report and the glossary keep "names" for a manifest naming a package.
- The text is pinned by `src/shell/test/ern_installation_tests.erl:1534`.
- Fix: `enter a package into the installation, or build the installed packages and list them`.

**C5.** Root packages and their footer. `ern_page:footer/2`, following §11.4's sentence ("as the module's `since` line names it").
- What is wrong: a root package's module outside any package's namespace gets a footer that names a package that does not exist.
- Program (t5): `ern doc --man src` gave `.TH "Ernest.Main" … "main 0.7.0"` and `.TH "Ernest.Tools" … "tools 0.7.0"`.
- The code follows the report, so this is a question for the user. Fix: the report says what an application's own modules name, perhaps the Ernest version text.

**C6.** `Installed` names two things.
- In the glossary and in `packages_namespace/4`, `named_packages/6` and `earlier_remedy/2`, it is a boolean, whether the root package is the installation's.
- In `ern_build.erl:2530` (`Installed = installed_ending(...)`) and `ern_cli.erl:3173` (`Installed -> Installed`) it is the ending text.
- `InstalledVersion` (`ern_build.erl:866`, `:890`) holds a function, not a version.
- Fix: `Ending`, and `VersionInstalled` (a reader).

**C7.** `src/shared/include/ern_diagnostic.hrl:90`, and `Written` in `found_nowhere` (`ern_build.erl:2516-2535`).
- Quote: `written_use: [atom(), ...], the target of the `use` the help writes`
- What is wrong: the field holds a Target in the glossary's words ("Use, Target"), not a Use. `Written` is the glossary's name for a qualified name's namespace as the source writes it.
- Fix: name the field `use_target` and the variable `Target`.

**C8.** `ern_cli.erl:3340-3356` (`same_interface/4`, `another_interface/4`).
- What is wrong:
  - The parameter `Given` is a namespace here, but `program/5` and `ern_code_load:reach/2` use `Given` for a load path.
  - `another_interface` reads `ern_build:load_path()` from the persistent term, although its caller `read_and_load` holds `LoadPath`. This is a leftover of Code.load's need for the stored path.
- Fix: pass `LoadPath` through, and rename the parameter `GivenModule`.

**C9.** New names say "reach" for "the modules a job takes".
- The names: `taken_reached/4`, `reached_dependents/3`, `hides_reached/4`, the variable `Reached`.
- §4.2 and the glossary's TakenForm say "takes". The glossary's Reach is §8.7's.
- `Each` in `dependents/3` (`:675`) and `reached_dependents/3` (`:687`) says nothing about its value.
- Fix: `taken_dependents`, `hides_taken`, and `Form`.

**C10.** Comments and docs that no longer hold.
- `docs/code_glossary.md:147` (Page) says `ern_page:pages/6` and that `modified` is the times of source and `.erc`. It is now `pages/7`, and `modified` includes the `VERSION`'s time.
- `docs/code_glossary.md:143` (LoadPath) does not list `own` or `installed_version`.
- `docs/design/code.md:85` and `docs/design/shell.md:183` name `not_built/2`, now `installed_ending/2`, and describe only the not-built ending.
- `docs/design/code.md:81` says "whose build is read whole". That holds for a session and a run, not for `ern build` or `ern doc`.
- `ern_build.hrl` `#taken_form` comment says the test reads a taken form only under a root that is no library's or package's. `reached_dependents/3` reads every taken form's uses.
- `form_hiding/5`'s "the same of a compiled form" now stands six functions below `hiding/6`.
- `reached_dependents/3` says "a module of the job's own is none". It is left out, not none.
- Fix: update each of these.

**C11.** Small code-shape items.
- `ern_cli.erl:3001-3002`: `uses =` is misaligned under `#taken_form{`.
- `page/4` and `root_version/1` both test `man`.
- The unpacking `{_, Held} -> Held` is repeated in `page/4` and `ern_page:pages/7`.
- `ern_page_tests:compiled/2` (`:302`) was added beside ten inline copies of its two lines (`:25`, `:47`, … `:272`).
- The roff escape is written twice: `ern_cli_tests:roff_escaped/1` and inline in `package_footer_test`.
- Fix: use one helper at each site, and pass `page/4` the version alone.

**C12.** From the listings, both older than this patch:
- `ern_cli_tests.erl` lines 7266-7404, 7654-7789 and 7824-7959 are three copies of one Ernest program, about 130 lines each.
- `restated.txt` flags `ern_build.erl:811`. It is a refusal's example, which is fine.
- None of my part is in `slowest.txt`.

#### Where you write Ernest
Nothing in my small probes made the work harder.

#### Kept for an earlier reason
- C1: the whole-build dependents in `hiding_found` come from before the run had `taken_from`.
- C8: `another_interface` reads the stored load path although its caller holds it.

#### The new state
- **`#taken_form{}`**
  - Filled by `taken_reached/4`: in the build's `reach/3`, only where a module of the build hides a library's; in the run's `taken_from/2`, only at a refusal. Also by `read_and_load` (the `User`, one per loaded module) and by `ern_shell`.
  - Read by `standing/3`, through `dependents/3`, `reached_dependents/3` and `hiding_found/6`.
  - At its largest it holds one record for each compiled module of the job's reach past its own, with its recorded uses. It is dropped once the refusal is decided.
  - The build computes it once. The run reads it again from disk at the refusal, so it can differ from what was loaded only if a file changes between the two.
- **`#load_path.own`**
  - Filled by `with_root/2`: the build root, the run's module root, Code.load's root, and the shell's source root.
  - Read only by `standing/3`.
  - At most two or three roots. For a run it lives in the persistent term for the run's life.
  - The session holds `[SourceRoot, ModuleRoot]` and the run's term holds `[ModuleRoot]`. Code.load passes no taken forms, so it never reads `own`. The readers agree.
- **`#load_path.installed_version`**
  - Filled by `load_path/1` from `packaged/5`'s option, only where the root package is a project's.
  - Read by `installed_ending/2`, from `found_nowhere` and `nowhere_ending`.
  - It holds one external fun and keeps nothing it reads; it reads the installation's manifest again at each refusal.
  - Two refusals in one job can name different versions only if `ern install` writes the manifest between them, since no lock is taken.
- **`#diagnostic.written_use`**
  - Filled by `ern_parser` and `found_nowhere`. Read by `ern_shell:load_first/2`, which calls `ern_diagnostic:load_first/1`.
  - It holds one namespace and goes with its diagnostic.
  - It is set together with the help, and `found_nowhere` clears it where another help stands, so the two agree. If they ever did not, `string:replace` would leave the help unchanged without a word.

#### Code against the report, as run
- §11.1 / §4.2 build refusal: matches.
  - t1: `…which the module Leaf names…`
  - t3: Leaf or Mid.A, by root order, and among one root's modules by namespace.
- §4.2 node: matches. t8: `ern run --config-dir` refused `ansi.erc … which the library Markdown names`, while `ern build` and `ern run` passed.
- §11.2 run refusal: differs (C1).
- §11.2 fault line: matches. t7: `the process <process.154> of Names.main:7 faulted: division by zero`.
- §11.4 footer: matches for the root package's own modules (t5: `epx 0.7.0`); differs for a named package's `.erc` (C2); see C3 and C5.
- §11.5 use help and `:load` first: matches. t10 printed both of these:
  - `help: :load Shop.Order, then write `use Shop.Order`, and `Order` then names it`
  - `there is no `import`: :load Shop.Order, then …`
- §11.9 root `ernest` rule: matches. t4: `package.conf: written for ern from 0.16.0, and leaf 1.2.0 from 0.16.1; write "ernest": "0.16.1"`. It is held to none where either `ernest` is not of its form.
- §11.9 unnamed-installed ending: not run by me, since it needs `make install`. It is held by `installation_package_unnamed_test`.

#### Tests
- **Fail without their change:**
  - `ern_diagnostic_tests:use_help_test`
  - `ern_page_tests:package_footer_test`
  - `load_path_module_hiding_refused_test`, and the first half of `load_path_module_hiding_run_test`
  - `load_path_module_named_first_test`
  - `module_named_by_its_last_segment_test`, `use_help_out_of_reach_test`, `doc_example_writes_use_test`
  - `fault_line_names_its_process_test`, and the updated fault-line tests
  - `doc_man_package_footer_test`, `doc_writes_pages_older_than_version_test`
  - `package_build_rules_said_test`, `package_build_root_earlier_test`, `package_build_root_earlier_each_test`
  - `package_earlier_release_test`
  - `installation_package_outside_test`, `installation_package_unnamed_test`
- **Pass without it (guards):**
  - `doc_man_footer_without_version_test`, which asserts what the old code always did
  - `package_build_root_not_earlier_test`, `package_build_root_earlier_later_package_test`, `package_build_root_ernest_not_of_form_test`
  - the refactored `first_dependent_named_test`, and the last part of `load_path_module_hiding_run_test`
- `nearest_name_help_test`'s new `Option.toEither` line tests the checker, not this part.
- **Changed behaviors no test holds:**
  - the run naming among packages and libraries (C1)
  - a named package's `.erc` under `--man` (C2)
  - a page after its `VERSION` goes (C3)
  - the unnamed-installed ending under `--config-dir`, in `nowhere_ending(config_dir, …)`
- `; install a later release of` is held only by `src/shell/test/ern_installation_tests.erl`.

#### What I read and what I did not
- **Read:**
  - the whole of `c_builder.diff`
  - every changed function whole in `ern_build.erl` (hiding through `in_order`, `installed_ending`, `unnamed_installed`, `found_nowhere`, `checked`, `load_path/1` and `/0`, `with_root`, `compiled_found`), with their callers
  - in `ern_package.erl`: the earlier-release line and its remedy, `installed_version`, `package_rules`, `root_release_rule`, `version_held`
  - `ern_page.erl`'s changed functions
  - in `ern_cli.erl`: usage, `packaged`, `page`, `root_version`, `documented`, `program`, `host_path`, `read_and_load`, `compiled_file`, `nowhere_ending`, `report_fault`, `same_interface`, `another_interface`, `whole_build`
  - `ern_diagnostic.erl`'s head, `ern_code_load`'s `reach` and `not_hiding`, the shell's call sites of `load_first` and `with_root`
  - the report: §11.1, most of §11.2, §11.4, §11.5's help paragraphs, most of §11.9, §4.2's paragraphs on hiding, and E.28's list of `Invalid` answers
  - `code_style.md`, the glossary's compiler and command-line groups and its package words, and my lines of the four listings
- **Not read:** the rest of `ern_shell` (another reader's), the unchanged nodes code, the log, the plan.
- **Not run:** `make install`, and no test module.

### C, part 2: the shell's Erlang and the installation

C2 report: release review 0.16.1, the shell's Erlang and the installation's

I found 4 defects in the changed code, 2 smaller ones in or next to it, and 9 clarity items. Every program below ran in my scratch directory `/home/jocke/.claude/projects/-home-jocke-src-ernest/probes/release_0161/scratch/C2` with the clone's `bin/ern` and `HOME=scratch/home`. For the `ern install` probes I made an installation of my own (`make install PREFIX=scratch/C2/prefix`). Paths below are relative to CLONE (`/home/jocke/.claude/jobs/40c5f19a/tmp/r161`). No process of mine is still running.

#### Defects

**C2.1 `:load` names the wrong module in the hiding refusal, once for each form it refuses** (new in this patch)
- Place: `src/shell/ern_shell.erl:4313-4317`, `another_interface/6`.
- Quote: `fun() -> placed_taken(All) ++ held_taken(Session) end`
- What is wrong: the modules that may depend on the hidden one are only those placed so far, not every form the load takes. §11.1 says "the refusal names one module … the first in the load path's order", and §11.2 says `:load` refuses "the same way" as `ern run`. The shell instead says the same file's refusal once for each form compiled against the library's module, and each line names that form itself.
- Program: `r1/zz.ern` and `r2/bb.ern` both use `Crypto.sha256` and are built where they stand; `app/crypto.ern` is a program's own Crypto; `app/top.ern` uses `Zz` and `Bb`. Input `:load Crypto`, then `:load Top`, run with `--source-root app --load-path r1 --load-path r2`. It printed:
  `app/crypto.ern: Crypto hides the library Crypto, which the module Bb names; give crypto another name`
  `app/crypto.ern: Crypto hides the library Crypto, which the module Zz names; give crypto another name`
  `Top is not loaded, since it names Bb, which failed`
- The same program given to `ern shell --load-path r1 --load-path r2 prog/main.erc` printed one line: `ern shell: prog/crypto.erc: Crypto hides the library Crypto, which the module Zz names; …`
- When `:load Top` also compiles `crypto.ern` in the same load, `compile_in_order` gives the right single line naming Zz. The two readers of the list disagree.
- Fix: give `refused_form` the whole load's forms (`load_taken(Session, Forms)`, carried in `#placing{}`) and say a file's refusal once.

**C2.2 After an earlier `:load` took the hiding form, `:load` says "build Leaf again", which no build mends**
- Place: `ern_shell.erl:4331-4334` (`held_form/3`) and `6159-6170` (`held_taken/1`).
- Quote: "one an earlier load took as a compiled form is held by none, its file not kept."
- What is wrong: §11.2 says `:load` refuses such a module as `ern run` does, naming the file found. The patch fixed this for a module the runner loaded and for one compiled from source, but not for a form an earlier `:load` took.
- Program: `leaf/leaf.ern` uses `Crypto.sha256` and is built; `other/crypto.ern` is a user's Crypto, built. Input `:load Crypto`, `Crypto.rot13("x")`, `:load Leaf`, run with `--source-root app --load-path other --load-path leaf`. It printed:
  `Crypto, from other/crypto.erc`
  `"x" : String`
  `Leaf was compiled against another Crypto; build Leaf again`
- `ern run --load-path other --load-path leaf prog/main.erc` on a program that uses both printed: `ern run: other/crypto.erc: Crypto hides the library Crypto, which the module Leaf names; give crypto another name`
- Fix: keep the file of each form a load takes (a map in the session, by namespace), and have `held_form` and `held_taken` read it.

**C2.3 The load help says `:load Zz puts it in scope`, and `:load Zz` is then refused with §11.1's refusal** (new: before this patch that refusal was not §11.1's)
- Place: `ern_shell.erl:6180-6202`, `hidden/2`.
- What is wrong: `hidden/2` tests only the module's own namespace. It does not test the §11.2 path, which now ends in §11.1's text. `shell.md` line 153 says that where `:load` would refuse the module as §11.1 refuses one, the answer is the refusal.
- Program: the C2.1 setup, input `:load Crypto`, `Zz.z("y")`, `:load Zz`. It printed:
  `= help: :load Zz puts it in scope`
  `app/crypto.ern: Crypto hides the library Crypto, which the module Zz names; give crypto another name`
- `load_first` takes its answer from `hidden/2` too, so it has the same gap.
- Fix: have `hidden/2` also run, for a compiled form, the test of the interfaces it was compiled against that `refused_form` runs.

**C2.4 §11.1's new sentence and the shell's rule differ; `ern build` and `:load` disagree on a lone `ansi.ern`** (this needs your decision)
- Place: §11.1 ("where a compiled module the job takes from the load path …, a library's … and a named package's … among them, depends on the library's module") against `ern_build:dependents/3` as `source_refusal/4` calls it. The shell counts every library's build and every named package's build, whatever the session takes.
- Program: a directory holding only `ansi.ern` (`export fn mine() : String = "mine"`).
  - `:load Ansi` printed `ansi.ern: Ansi hides the library Ansi, which the library Markdown names; give ansi another name`.
  - `ern build` and `ern doc` of the same directory both exited 0 and wrote `ansi.erc` and `ansi.md`.
  - Of the 11 library names tried, only Ansi is refused.
- The shell's code is unchanged since 0.16.0; the patch changed the sentence. The tests `load_hiding_a_library`, `load_form_hiding_a_library` and `reload_hiding_a_library` hold the old rule.
- Recommendation: narrow the shell to what the load and the session take, so that one rule holds for build and shell (principle of one rule). A later `:load Markdown` is still refused by §11.2, naming `ansi.ern`; the existing test `load_beside_a_module_hiding_a_library` shows that. The other way is to change the report sentence to say the shell counts every library and named package.

**C2.5 `ern install`'s refusal of a package not under `lib` names the manifest and gives circular advice** (predates the patch; the words are `ern_package`'s, not my part's)
- Place: `src/toolchain/builder/ern_package.erl:131`. §11.9 says of the two jobs' refusals: "Any other is the build's, without its manifest."
- Program: in my installation, move `lib/zeta` away, then run `ern install`. It printed `ern install: …/build/package/package.conf: zeta 0.3.0 is not under …/build/package/lib; ern install puts it there` with status 1. `ern install` is the job that just refused.
- Fix: in the installation jobs, drop the manifest from the line, and name what does put the package there: `ern install dir`, or `ern uninstall zeta`.

**C2.6 `:load` first is still offered after a refused `:load`, while the `use` help names the refusal** (report wording)
- Place: `ern_shell.erl:3802-3812`, `load_first/2`.
- Quote: "A module whose last `:load` was refused is one `:load` would load".
- What is wrong: §11.5 says "where `:load` would load it", and `shell.md` line 155 says that where the last `:load` was refused, the answer names the refusal.
- Program: `shop/order.ern` has an error. Input `:load Shop.Order`, `Order.parse("x")`, `use Shop.Order.parse`, `Shop.Order.parse("x")`. The helps were:
  `:load Shop.Order, then write `use Shop.Order`, …` (twice)
  `:load Shop.Order was refused: shop/order.ern:1:60: [unknown-name] unknown name nope`
- Fix: either leave the help as the `use` alone where `kept({refused, Name})` holds, or reword §11.5 to "where `:load` finds it and §11.1 does not refuse it".

#### Clarity

**C2.7** `ern_shell.erl:4081-4086`, `4227-4229`, `4257` (`taken_uses`) and `6187-6200` (`taken_refusal`): `Taken` names `compiled_of`'s `{ok, File, Beam, Chunk}`. In the same module, `#taken_form{}` and `load_taken`, `placed_taken` and `held_taken` name another shape. `module_loaded` binds the value as `Taken` while `source_loaded` binds the same value as `Form`. `Taken` is left over from `taken_form/2`, which this patch removed. Fix: call the tuple `Form`, with `form_uses/1` and `form_found_refusal/3`.

**C2.8** `load_first/2` at `3808` gives a diagnostic with its help changed. Its neighbors that do the same are all past participles (`quit_hinted`, `browse_hinted`, `lowercase_hinted`, `equality_hinted`), as `code_style.md` asks. Fix: rename it `load_hinted/2`.

**C2.9** `6164`: "so its file is not known, and is none of them" is the wrong reason. `code:which` of a unit the shell loaded returns its name as a string: I ran `load_binary(M, atom_to_list(M), B)` and `code:which` gave `"zz_probe"`, which passes `is_list`. What leaves the unit out is that `ern_code:chunk/1` has no row for it. Fix: say it has no chunk row.

**C2.10** `4310`: "as `ern run` names it" does not hold (C2.1). Fix: correct the comment along with C2.1.

**C2.11** `held_form/3` now returns a `.ern` source path, while its name and its caller's binding (`Erc <- [held_form(...)]`, `4877`) say compiled form. Fix: rename it `held_file/3`.

**C2.12** `hidden/2` with `found_refusal` and `taken_refusal` repeats how `module_loaded`, `source_loaded` and `form_loaded` decide what `:load` takes. The two must agree, and C2.3 shows how they drift. Fix: one function that gives what `:load` would take, read by both.

**C2.13** `src/shell/ern_installation.erl:316-320`: "…which the package's `VERSION` holds, and none where it is current" now reads as if the footer were none. Fix: move "and none where it is current" back beside "where it is not current".

**C2.14** `docs/design/shell.md:183` and `docs/design/code.md:85` still name `ern_build:not_built/2`, which is gone, and give only the not-built ending. Fix: name `installed_ending/2` and the ending for a package the manifest does not name.

**C2.15** §11.5: "At the prompt the `:load` that §11.2 answers with stands in its place." The sentence that followed it was removed, and I found no case left where a `:load` answer and the `use` help both apply. Fix: drop the sentence or say its case.

`test/ern_shell_tests.erl:7875`, which the restated listing flags, restates §11.5's new sentence word for word.

#### Kept for a reason now removed
- The shell's count of every library's and named package's build (C2.4) is the 0.16.0 rule; the report has narrowed it.
- The `Taken` names (C2.7) are left over from `taken_form/2`.
- The C2.15 sentence lost the sentence that paired with it.

#### The new table of state, `#taken_form{}`
- **Nothing stores it.** Each list is built when a test asks for it (`Taking` funs) and dropped once the refusal test answers.
- **What fills it:** the load's compiled forms as `compiled_of` read them (`load_taken/2`); the modules placed so far (`placed_taken/1`); and the runner-loaded units of the session's interfaces, through `ern_code` chunk rows and `code:which` (`held_taken/1`). For `hidden/2`, `taking/3` walks `found/3` again and parses sources.
- **What reads it:** `ern_build:hiding/6` through `dependents/3`, called only where a module stands at a library module's namespace, and `ern_build:hiding_found/6`.
- **At its largest:** the load's forms plus every runner-loaded module of the session; on a `--config-dir` node, that is the node's whole build. It is computed again for each hiding module and each form with another interface, never cached.
- **When it goes:** after each call. The chunk rows it reads go with their unit.
- **Can two readers differ?** Yes:
  - `compile_in_order` sees all the load's forms; `another_interface` sees only those placed (C2.1).
  - Neither sees a form an earlier `:load` took (C2.2).
  - `hidden/2` sees only the module's own §11.1 test (C2.3).
  - `ern run` uses the whole reach (`taken_from/2`).

#### Changed behaviors against the report
- **§11.1 hiding test (item 364):** C2.4.
- **§11.2 another-interface refusal (364):** C2.1, C2.2, C2.3.
- **§11.5 `:load` first (357):** C2.6.
- **§11.9 `installed_ending`:** matches. A `:load` whose dependency is found nowhere printed `no module Zeta, which User names, under the source root . or on the load path; zeta 0.3.0 is installed, and a package reads only what package.conf names`.
- **§11.4 footer:** matches, `.TH "Ernest.Leaf" "3ern" "" "leaf 1.0.0" "Ernest Manual"`. The entry's version equals `VERSION`, since the build refuses a mismatch; I tested that.
- **§11.9 `ern install` with no argument:** matches:
  - with nothing installed: `no package is installed…`
  - in order by name: `a_b 0.1.0, leaf 1.0.0 and zeta 0.3.0 are installed`
  - with a package that does not build: the error lines, then the named line last, status 1, the same under `--verbose`
  - where the build refuses: the refusal only

#### New tests: would each fail with its change taken out?
- **Fail without the change:** `use_help_loads_first_at_the_prompt` (both call sites), `load_hiding_beside_a_load_path_module`, `load_load_path_module_beside_hiding` (both halves), `named`, `no_argument_unwritten_page`, `earlier_installation`, and the footer asserts in `written_pages` and `replaced_pages`.
- **Hold only the exception, not the change:** `package_load`'s added assertion fails only if `load_first` drops its `hidden` condition. `no_argument_refused` passes against 0.16.0 code too.
- **Not my code:** `shell_finding_a_load_path_module_hiding` tests `ern_cli`'s path.

#### Changed behaviors no test holds
- `held_taken/1` and `placed_taken/1`: both could return `[]` and every test would pass.
- `found_nowhere/3` with the "is installed, and a package reads only what package.conf names" ending.
- `hidden/2`'s path for a compiled form that depends on a `--load-path` module.
- A man page rewritten because the package's `VERSION` is newer, under `ern install`.

#### What I read, and what I did not
- **Read:** the diff; every changed function in `ern_shell.erl` and `ern_installation.erl` whole, with its callers (`load_help`, `module_loaded`, `refused_form`, `changed_at_start`, `compile_all`); the `ern_build` hiding functions, `ern_cli:another_interface`, `ern_page`'s footer, `ern_diagnostic:load_first` and the parser's `with_help`; `install.ern`'s diff; the changed tests in `test/ern_shell_tests.erl` and `src/shell/test/ern_installation_tests.erl`; `code_style.md`; the glossary group by search; report §11.1, part of §11.2, the §11.5 helps, the §11.9 install paragraphs and `shell.md` 153-155; `docs/design/shell.md` 180-190.
- **Not read or not run:** the log and the plan, as the brief said; `ern_unpack.erl`, which is unchanged; the rest of `ern_shell.erl`; the `.ern` sources beyond `install.ern`'s diff. I ran no test module.

### S, security

Reader S, security: release review of 0.16.1 (clone at 19118709)

I found four real exposures and one hardening item, and showed all but the owner part of S5 by running them. Two of the four are in code this release changed or right beside it: connectTls still leaks a key that the listenTls fix now hides, and the VERSION decompression bomb.

#### Defects

**S1. `ern install dir` follows a link that is swapped in after the listing, and publishes any file the installer can read, readable by every user.**
- **Place:**
  - `src/shell/ernest/install.ern:452` `copied` lists and classifies the entries.
  - `src/shell/ernest/unpack/rules.ern:366` copies them later: `refusedAt(path, Fs.copy(under(directory, segments), path, fileMs))`. `Fs.copy` follows links.
  - Report §11.9: "Beneath the top it holds directories and regular files alone, as an archive does, a link or any other entry refused as the job lists it." The same section says every file written can be read by every user.
- **What is wrong:** the link rule holds only at the moment of the listing. Whoever can write the package's directory can swap a directory, or a top-level file, for a link between the listing and the copy. The copy then takes whatever the link names. The case that matters: an administrator runs `sudo ern install ~alice/epx`, which §11.9's own refusal recommends ("run ern install as a user who may write there"). Alice can then publish root-only files into the installation, mode 0644. Where `fs.protected_hardlinks=0`, a hard link does the same with no race, because a hard link is a regular file.
- **Shown:**
  - Setup: `pkg/leak` holds `priv/id` (text "dummy") and a link `privlink` to the directory `secret` (mode 0700). `secret/id` is mode 0600 and holds "TOPSECRET".
  - A 4-second loop ran `mv -T --exchange priv privlink` while `ern install pkg/leak` ran (my own `make install` prefix).
  - The first attempt printed `install status=0`, and the installed file showed `attempt 1: TOPSECRET 644`. `stat` gave `600 …/secret/id` and `644 …/package/lib/leak/priv/id`.
- **Who supplies it:** anyone who may write the package's directory, or a directory in it, while another user installs it.
- **Fix:** refuse a package directory, or any directory under it, that a user other than the job's may write, as the root package's sticky test does. Or copy only through a descriptor opened without following links, and check its device and inode against the listing.

**S2. `Tcp.connectTls` with `Verified(file)` answers the host's raise, which holds the private key's bytes. This is the leak 0.16.1 fixed for `listenTls`.**
- **Place:**
  - `src/runtime/ern_tcp.erl:623` `authorities/1` (through `holds_a_certificate/1`) decodes only the `CERTIFICATE` blocks.
  - The host then decodes the whole file, raises, and the answer reaches `refused_file(_, File, Reason) -> file_error(File, Reason)` at `:2087`, which writes `ern_rt:host_term(Reason)`.
  - Report E.18: "a file of certificates it cannot read or refuses answers as `listenTls`'s files do".
- **What is wrong:** a CA or pin file that holds a certificate followed by an `ENCRYPTED PRIVATE KEY` block with no encrypted key, or a key block with a stray `Proc-Type: 4,ENCRYPTED` line, gives `Left(Other(text))` with the key in it. A program that logs `Io.errorText` publishes the key.
- **Shown** (`scratch/S/ca/ca.ern`: a listener on `cert.pem`/`key.pem`, then `connectTls("localhost", port, Verified(Path("ca_combined.pem")), 5000)`):
  - `ca_combined.pem` printed `connectTls: Io.Other("…/ca_combined.pem: {error,{asn1,{{wrong_tag,{{expected,16},{got,4,{4,<<48,129,135,2,1,0,…,4,32,163,60,101,135,93,13,…>>}}}},…`. That is the whole EC key: `4,32,` followed by the 32-byte private scalar, `A33C6587…` in my key.
  - The stray-line form printed `…/ca_stray.pem: [\"MIGHAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBG0wawIBAQQgozxlh10NUsIhA0t3\"]`, which holds 12 bytes of the scalar.
  - The same `ca_combined.pem` given to `listenTls` as its certificate's file answers `Left(Io.Other("ca_combined.pem: no certificate"))`, and the wrapped block as a key file answers `wrapped.key: not a key`. So the `listenTls` fix works, and `connectTls` is the residue.
- **Who supplies it:** the writer of the file the program pins or trusts, for example a PEM bundle that holds a certificate and a key, one of them mislabeled.
- **Fix:** in `authorities/1`, decode the whole file as the host does, inside a `try`, and answer `file_other(File, "no certificate")` where it raises. Alternatively, add a `cacertfile` clause to `refused_file/3` for every reason that is not an atom.

**S3. `ern unpack` and `ern install` hold an archive's `VERSION` whole in memory, so a small archive can make either job use gigabytes.**
- **Place:**
  - `src/shell/ernest/unpack/rules.ern:111-117` `versionRead` (`let contents <- files(bytes, [member])`).
  - Report §11.9: "holds no file whole in memory but the `VERSION`".
- **What is wrong:** gzip inflates up to about 1000:1, and the `VERSION` is read whole before its one-line form is tested. `ern install archive` checks no digest, so anyone who hands a user an archive can do this. `ern unpack` runs after the digest, so the attacker is the package's author.
- **Shown:**
  - An archive of 305,656 bytes whose `VERSION` is 300 MB of zeros. `ern unpack` refused it (`leaf-1.0.0/VERSION is not one line that holds a version`) at `maxrss_kb=411112`.
  - The same archive with a 300 MB ordinary file under `src` and a normal `VERSION` unpacked at `maxrss_kb=100620`.
  - Same class: a named package's `package.conf` of 300 MB of spaces before its JSON unpacked fine. `ern build src` then read it whole, at `maxrss_kb=417028`.
- **Who supplies it:** an archive's author.
- **Fix:** read at most a bounded prefix of `VERSION`, say 64 bytes; anything longer is not of its form. Bound a manifest's size the same way.

**S4. `ern install dir` makes a file below the top that the installer kept private (mode 0600) readable by every user.**
- **Place:**
  - `src/shell/ernest/install.ern:415-416`: `isCopiedAtTop` passes over a top-level file that not every user may read, "so that the copy makes no file readable that was not".
  - `copied` at `:452` applies no such test below the top.
  - Report §11.9: "Each directory and file it writes, every user may read".
- **What is wrong:** the code follows the report, and the result is an exposure. Its own stated aim holds only at the top. A `priv/secret.key` or `src/x.ern` that the installer kept at 0600 becomes 0644 in the shared prefix.
- **Shown:** `pkg/epx/priv/secret.key` (600) and `src/epx.ern` (600) were installed as `-rw-r--r-- … secret.key` and `-rw-r--r-- … epx.ern` (`stat`: `600 …/pkg/epx/priv/secret.key`, `644 …/package/lib/epx/priv/secret.key`).
- **Who supplies it:** the installer's own directory. No adversary is needed; the file is disclosed to the other local users.
- **Fix:** refuse, or pass over, a file anywhere in the package that not every user may read, as the top level already does. This changes a §11.9 sentence, so it is the user's decision.

**S5 (hardening). `$HOME/.ernest/startup` runs whatever its mode or owner, and the mode tests elsewhere never test the owner.**
- **Place:**
  - Report §11.2.15, shell.md:266-268: the configuration directory's `startup` is refused where others may write it; `$HOME/.ernest/startup` is tested for nothing.
  - runtime.md:215 has the node's mode tests on the key, `ernest.conf` and the directory, which test the mode and never the owner.
- **What is wrong:** a startup file planted while `$HOME/.ernest` was open to others runs as the user. The shell chmods the directory to 0700 first and then runs the file anyway. The same applies under `sudo -E ern shell`, where `HOME` is another user's. A file owned by another user with mode 0644 passes every "may be written by others than its owner" test.
- **Shown:** `$HOME/.ernest` at 0777 and `startup` at 0666 holding `Io.println("startup ran")`. `ern shell` printed `startup ran`, and afterwards the directory was `drwx------` and the file still `-rw-rw-rw-`. I could not show the other-owner case without root.
- **Fix:** hold `$HOME/.ernest/startup` to the configuration directory's rule, run neither startup file where `$HOME/.ernest` could not be made the owner's alone, and test that each file's owner is the job's user.

#### Matters of clarity

**S6. Report E.1 ("Where the host writes a term for a file it refuses, it holds the file's name and what is wrong … in Ernest's words for a reason the host names and else as the host writes it") permits exactly the text S2 shows.** E.18 relies on a narrower promise for `listenTls` alone. Fix: say instead that a refused file's text never holds bytes the file holds.

#### Where the language made the work harder

1. A spawned process's address that is not used stops the build: I had to write `let _ = spawn(...)`, and `let _ = Tcp.read(...)` likewise.
2. `monitor` takes a `Process` and `spawn` answers an `Address`, so every probe needed `Process.fromAddress(p)`.
3. An interpolation cannot hold a call whose argument is a string literal: `"\"k\{Int.toString(i)}\""` was refused, and I had to bind the value first.

#### Left behind by a later rule

None found. I checked the `listened_socket` and `failed`/`is_limited` reshuffle, the removed `enametoolong` clause and the helper's `posix_name`, the removed `Refusal.trouble` (no leftovers), the renamed `not_built` and `taken_form` (no callers left), and json's `objectStart` (still the start for `secondName`).

#### Checked and found sound

- **`Json.parse` with a repeated member:** 12 adversarial texts (escaped names, nesting, whitespace before `:`, bidi and ESC in names) gave the right positions, with no fault. A repeat after 200k members took 940 ms against 152 ms without one, which grows linearly.
- **The foreign boundary (§8.4):** 22 bad returns, all caught.
- **Path confinement:** `Path.under` refuses every `..` and `.` form I tried.
- **Manual pages:** roff escaping holds for doc text and Raw blocks, and the `VERSION` footer is validated.
- **TLS client checks:** an expired pinned leaf, an expired leaf with its intermediate, and an expired pinned intermediate are each refused.
- **The node carrier:** peer verification reads sound.
- **Startup files of the host:** `.erlang` is not evaluated.
- **`listenTls` at the limit of open files:** it answers `cert.pem: too many open files`.

#### What I read and what I did not

- **Read:**
  - the report's §8.4, §11.2, §11.3, §11.9, E.1, E.17, E.18, E.23 and G.6, with §2.1, §3.1, §12.2, parts of §12.5, shell §11.2.11-16, and the text of G.2 and E.14;
  - all of `s_runtime_libs.diff` and `s_shell_ernest.diff`, and from `c_builder.diff` the parts in `ern_build`, `ern_package`, `ern_page`, `ern_cli` and `ern_code_load`;
  - in the code: `ern_tcp.erl`'s TLS paths, the parse and repeat code of `json.ern`, `install.ern`'s directory copy and no-argument line, `unpack/rules.ern`'s judging, staging and removal, `ern_exec.c`'s fork, exec and environment code, `ern_carrier` verify, `ern_node` and `ern_job` key and file writing, the launcher's environment, and `site.js` navigation.
- **Not read:** `ern_os.erl` and the Fs server in full, the rest of `ern_shell.erl` beyond the diff, `ern_unpack.erl` whole, the libraries other than json beyond the report's text, and the site's shell client.

My `make install` prefix, the secret and the large probe files are removed, no process of mine is left running, and the clone is clean.

### W, the costs

**What ran.** E is the review's clone at 19118709 (`ern 0.16.1-dev`). O is 0.16.0 at old016. Each job ran alone on cores 0-3 (`taskset`), or on core 2 alone where a figure says "one core". The peak is `wait4`'s ru_maxrss of the node, and the time is the wall clock.

**Resting node, E/O:**
- `ern build` of a one-function module: 0.24-0.27 s, 87-92 MB.
- `ern run`: 0.20 s, 89 MB.
- The shell: 0.31-0.33 s, 105-109 MB.
- The Json job on a tiny text: 0.22-0.26 s, 86-90 MB.

**What is kept.** Probes and logs are under `probes/release_0161/scratch/W/`: `measure.py`, `m.sh`, `j/genjson.py`, `j/host/jh.erl`, `lp/gen.py`, `h/genbad.py`, `p/pk.py`, `d/gen016.py`, `f/faults.ern`, `q/make.py` and `q/tt.erl`, each series' `*.log` beside them. Every input is removed. My cleanup also removed the two small generators `p/proj.py` and `p/unnamed.py`; `q/make.py` stands in for `unnamed.py`. No process of mine runs, and the clones and the checkout have clean `git status`.

#### Findings

**W1. `Json.parse` now refuses a repeated member by decoding every member name of the object again, one foreign call per name.** It is linear, so this is not a growth finding. But the change does not hold its cost: a refusal now takes 2-2.6 times 0.16.0's time and 5-7 times a valid parse of the same text. The release made it (item 361).
- **Place:** `src/libs/json/json.ern:220` (the `NamedTwice` branch of `parse`) and `:428-465` (`secondName`, `secondNameFrom`, `memberName`). From the object's start, each depth-0 member name is decoded through `ern_json:decode/1` and compared, about 1.7 µs per name.
- **Input:** a flat object of short members whose first name is repeated as its last member, at 1, 10 and 100 MB (4.4M members at 100 MB). The same with escaped names. An object of small records with the repeat last.
- **Parse time, E vs O, with a valid text of the same shape in parentheses:**
  - Flat object: 1 MB 156 vs 60 ms (30); 10 MB 1,605 vs 763 ms (279); 100 MB 15,961 vs 8,381 ms (2,332).
  - Escaped names: 119 vs 60, 1,922 vs 788, 21,825 vs 16,048 ms.
  - Object of records: 67 vs 43, 731 vs 517 (438), 7,290 vs 4,962 (4,160) ms.
  - Repeat at the outer level after a deep value, 100 MB: 7,278 vs 4,694 ms.
  - Equal in E and O: a repeat at an object's start, one inside a small object of an array, and the valid texts. `errorText` takes 0 ms everywhere.
- **Peaks** are equal: 100 MB flat object 4,286 vs 4,265 MB, against a rest of 87-90 MB. This is known issue 64's host peak.
- **Plain Erlang on the 100 MB flat text:**
  - `json:decode` alone: 2,066 ms.
  - The second name found by an Erlang scan that decodes each name: 1,500 ms.
  - The same scan comparing raw bytes: 850 ms.
  - Ernest's scan adds 7,600 ms.
- **Promise:** Appendix G.6, "`RepeatedMember` ... the position of the `"` that opens its second appearance". No cost is promised.
- **First user:** a server that parses untrusted bodies. A 1 MB body with a repeated member took 60 ms to refuse in 0.16.0. It now takes 156 ms, and a valid body takes 30 ms.
- **Fix:** find the second name in `ern_json`, beside `repeated_object/1`. Compare raw name bytes, and decode only a name that holds `\`. That costs 0.85 s where this costs 7.6 s at 100 MB.
- **Older costs beside it, both in 0.16.0 too:** `ern_json:decode`'s throw path (`repeated/2`) costs 3.4 times the host's decode (6,964 vs 2,066 ms). `position/2` counting code points over a 58 MB line takes about 2 s (a deep text, equal in E and O).

**W2. A first segment found nowhere walks the whole source root and every load-path root again for each refusal.** A module with K such refusals in a tree of N modules therefore takes time K×N. This predates 0.16.0. Item 372 adds one read and parse of the installation's manifest to each such refusal.
- **Place:** `src/toolchain/builder/ern_build.erl`.
  - `:2224-2228`: the `Beginnings` and `Ending` funs are built once per module and evaluated once per diagnostic.
  - `:2518-2530`: `found_nowhere/4`.
  - `:2422`: `ending_in/3`, which runs `modules_under` over every base.
  - `:2403`: `beginnings/3`.
  - For item 372: `installed_ending/2` (`:866`) calls `unnamed_installed/2` (`:890`), which calls `ern_package:installed_version/1` (`ern_package.erl:345`). That reads and parses `build/package/package.conf` at every call.
- **Input:** a module of K functions, each naming `Nowhere.f` (the nearest-name help) or `Order.count` where `Shop.Order` exists (the help that writes a `use`). Each was built with `ern build FILE` and with the shell's `:load`, in two settings:
  - (a) a tree of 215 source modules with a `--load-path` of 1,000 compiled modules;
  - (b) a project of 20 modules, inside an installation whose manifest lists 160 packages.
- **Times in (a):**
  - Nearest-name help at K = 100/250/1000: build E 4.63/11.26/44.24 s vs O 4.38/10.81/44.54 s; shell `:load` E 4.46/11.13/43.52 s vs O 4.47/10.52/41.74 s. About 42 ms per refusal.
  - `use` help at K = 100/250/1000: E 2.62/5.87/22.83 s vs O 2.53/5.63/22.50 s. About 22 ms per refusal.
  - For scale, a clean module of 250/1000/4000 functions builds in 0.38/0.78/2.69 s.
  - Peaks are 93-146 MB.
- **Times in (b), K = 100/1000:**
  - Nearest-name help: E 0.64-0.82/4.87-5.06 s vs O 0.49-0.52/3.27-3.68 s.
  - K uses of an installed package the project does not name: E 0.64/5.04-5.68 s vs O 0.51-0.52/3.28-3.44 s.
- **Traced per refusal in (b)**, trace cost included: E `beginnings` 3.3 ms, `ending_in` 2.6 ms, `installed_version` 0.5 ms; O `beginnings` 2.0 ms, `ending_in` 1.4 ms.
  - The manifest read alone, in a warm node: 0.40 ms at 160 entries, 0.07 ms at 10.
  - Most of the remaining E/O gap in (b) comes from the clone's own build, not the release. Its `build/libs` holds test and page files (82 entries against 51), and the walk lists them too.
- **Promise:** §11.5, which gives the nearest-name help and the help that writes a `use`. No cost is promised.
- **First user:** someone who renames a module, or forgets a `use`, in a module that names it at many sites. Each site is a refusal, and each refusal walks the tree again. At 100 sites that is 0.3 s in a small project and 4.4 s beside a load path of 1,000 modules, again at each `:load`. The prompt reports only the first name: one input of 1,000 refused names takes 0.30 s in E and 0.32 s in O.
- **Fix:** take the listing once per module check. `Beginnings()` takes no argument, and `Ending`'s listing is the same for every segment, so the funs built in `checked/5` can hold the listing and filter it per segment. The fun that `ern_cli:packaged` gives should read the installation's manifest once per job.

#### Checked and sound (E vs O)

- **Item 364, a module that hides a library, refused through the load path.** The setting is 200 program modules with a load path of 250/1000/4000 compiled modules.
  - Program, E vs O:

    | Job | 250 | 1000 | 4000 |
    |---|---|---|---|
    | `ern build` | 0.77 / 0.77 s | 1.21 / 1.20 s | 2.88 / 2.84 s |
    | No-op build | 0.35 / 0.36 s | 0.66 / 0.66 s | 1.99 / 2.15 s |
    | `ern run` | 0.34 / 0.34 s | 0.67 / 0.66 s | 2.32 / 2.32 s |
    | `ern test` | 0.42 / 0.44 s | 0.73 / 0.85 s | 3.03 / 3.00 s |
    | Shell `:load` | 1.20 / 1.15 s | 2.55 / 2.44 s | 8.05 / 8.35 s |

    Peaks are equal, up to 285 MB for the shell at 4000.
  - A program that hides `Json`:
    - `ern build`: E refuses in 0.82/1.31/3.34-3.42 s. O builds in 0.82/1.31/3.18-3.39 s.
    - E's build peaks 144-149 MB against O's 114-122 MB. The extra 30 MB comes from reading the dependencies recorded in 4,000 `.erc` files (17 MB on disk), within the floor.
    - `ern run`: E refuses in 0.21/0.30/0.68 s (89/106/157 MB). O gives a different refusal in 0.18-0.19 s.
    - Shell `:load`: E refuses in 0.60/1.52/4.44 s. O refuses in 0.65/1.49/4.83 s.
  - Read: `read_and_load`'s `lists:last([Namespace | Waiting])` is O(depth) per dependency, which is negligible.
- **Item 365, `ern install` with no argument,** at 1/10/40/160 installed: 0.23/0.25-0.27/0.37-0.38/0.91-0.93 s vs 0.23/0.25-0.27/0.37/0.87-0.93 s. Peaks are 90-125 MB vs 92-121 MB.
  - Installing one more package at 1/40/80/160 installed: 0.38/0.46/0.65/1.00 s vs 0.34/0.47/0.62/0.90 s. This is linear and equal to 0.16.0.
  - `install.ern`'s `listed` copies its text once per name (quadratic in bytes), but the line is 2 KB at 160 packages.
- **Item 371, `ern build src` of a project naming 10/40/160 packages, beside an installation of 160:**
  - Fresh: 0.37/0.51/1.83 s vs 0.31/0.53/1.90 s.
  - No-op: 0.21-0.24/0.31/1.25-1.41 s vs 0.19-0.20/0.30-0.35/1.21-1.45 s. On one core at 160: 2.48-2.58 vs 2.34-2.35 s.
  - Peaks: 79-119 MB vs 79-117 MB.
  - A manifest written for 0.15.0: E refuses in 0.16/0.17/0.20-0.21 s, with one line per package. O builds it.
- **Item 372:** its cost is the manifest read per refusal, in W2.
- **Item 353, `X.toT`,** with 250/1000/4000 refusals in a module:
  - Build: E 0.24/0.47/1.55-1.74 s vs O 0.25/0.41/1.33-1.40 s.
  - Shell: E 0.32/0.52/1.75-1.95 s vs O 0.33/0.50/1.45-1.48 s.
  - That is about 70 µs more per refusal, for the conversion's lookup over the interfaces' names. It is linear.
- **Item 362, an unknown type under a `use`:** E is faster. Build 0.19/0.23/0.37 s vs 0.20/0.25/0.46 s; shell 0.34/0.39/0.62 s vs 0.33/0.40/0.72 s.
- **Item 370:** E is faster. Build 0.22/0.34/1.03 s vs 0.26/0.46/1.54 s; shell 0.29/0.43/1.25 s vs 0.31/0.54/1.63 s.
- **Item 357, the help that writes a `use`:** equal; its time is W2's walk.
- **Item 360, `ern doc --man` over 100/400/1600 modules:**
  - Written: 0.71/1.75/7.61 s vs 0.68/1.61/7.50 s, peaks 111/150/333 MB vs 105/154/335 MB.
  - Left as it is: 0.23/0.38/1.06-1.27 s vs 0.21/0.34/0.98-1.01 s. On one core at 1600: 2.26-2.32 vs 1.95-1.98 s.
  - So a no-op run is about 16% slower at 1600 modules. The cause is per page: `version_modified` calls `package_name`, which calls `ern_package:taken_by/1`, which lists the toolchain's libraries, and it also stats `VERSION`. A trace counts 1,598 of each where 0.16.0 makes none, about 0.1-0.2 ms per page (`ern_page.erl:141-147, 455, 541-547`).
  - This is linear and a fraction of the job; doing it once per job would remove it. The footers now read `g16 1.2.3`.
- **Item 351, a fault's line naming its process,** with 0/1000/4000/16000 faults:
  - `ern run`: 0.20-0.21/0.23-0.24/0.28-0.29/0.57-0.58 s vs 0.19/0.22/0.28/0.53-0.55 s. Peaks 83-110 MB vs 86-117 MB.
  - stderr at 1000 faults is 157,577 vs 143,000 bytes, about 15 bytes more per line, and about 2 µs per line.
  - Shell: 0.33/0.35/0.41/0.66-0.67 s vs 0.32/0.35/0.40-0.41/0.65-0.67 s. Peaks 106-137 MB vs 105-131 MB.
- **Items 352 and 369, read only:** `ern_io` loses a clause, and `ern_tcp`'s `is_limited/1` runs on the raise path only. No cost was left to measure.
- **Item 353 to 370's parser and `ern_diagnostic` changes:** they only change text, so there is no cost.

#### Not read

Nothing in scope. Not measured: `ern test` of the program that hides a library (only its build, run and `:load` were), and `ern uninstall`, which is outside the scope.
