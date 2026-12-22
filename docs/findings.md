# The findings of the release review before 0.16.0

Found on 2026-12-22 over commit `4c0a1070`, by the whole release review of [`reviews/release.md`](reviews/release.md), steps 1 to 6, every reader of step 3 (the log's *The Review of 0.16.0, Whole*). The lines sorted from the readers' lists come first, and the lists stand whole below. A finding is named by its list's letter and its number, `K 3`, or by the number the reader gave it, `C2-4`.

The readers' briefs, their scratch directories and the checklist are kept outside the repository, in the session's probes directory, `release_0160/`.

## The readers

Twenty readers, each an agent of its own with a brief of its letter. P, K, N, L, M, F and U ran on the stronger model, KI, C1 to C7, E1 to E3, S and W on the coding model at the stronger effort; W ran alone, after the others. The report's diff since `v0.15.0` is 139 lines added and 75 removed, net of moves, in 45 sections.

| Reader | What it read | Its findings |
|---|---|---|
| P | the report's diff against §0's five principles, and the counts | 7 defects, 8 of clarity |
| K | the report's diff and the argument's paragraphs for the changed rules, cold | 5 defects, 10 of clarity, 3 kept for a reason gone |
| N | a newcomer: the README, the guide, *Why Ernest* and the FAQ, and a program, `tictac`, a round robin of tic-tac-toe players under a supervisor, 767 lines in seven modules | 4 defects, 13 of clarity, 10 of the language |
| L | an Erlang programmer: the README, *Why Ernest*, the tour, the FAQ and the changed chapters | 4 defects, 16 of clarity, 1 of the language |
| M | a Gleam programmer, the same pages | 4 defects, 11 of clarity, 3 of the language |
| F | the first reader of each changed paragraph and the examples' doc blocks | 68 of clarity |
| U | the guide's sections that teach the changed rules | 6 defects, 7 of clarity |
| KI | each of the 93 lines of `known_issues.md` against the code | none fixed; 5 defects, 8 lines with stale words |
| C1 | the lexer, the parser, the formatter, the Emacs mode | 4 defects, 9 of clarity |
| C2 | the checker | 7 defects, 15 of clarity |
| C3 | the runtime, the helper and the nodes | 3 defects, 9 of clarity |
| C4 | the shell's Erlang and the installation | 5 defects, 8 of clarity |
| C5 | the command line and `ern test`'s examples | 5 defects, 10 of clarity |
| C6 | the builder and the shared code | 3 defects, 12 of clarity |
| C7 | the tests, the tools, the site, the Makefiles | 5 defects, 5 of clarity |
| E1 | the standard library and the libraries | 3 defects, 12 of clarity, 4 of the language |
| E2 | the shell's and the tools' Ernest | 4 defects, 9 of clarity, 7 of the language |
| E3 | the examples and the tour's programs | 5 defects, 8 of clarity, 8 of the language |
| S | security, over what the release changed where untrusted input reaches | 2 real exposures, 1 defect, 1 hardening |
| W | the peak and the time against the input, over each changed job and function, 0.15.0 beside it | 7 costs that grow faster than their input, 6 of them made by the release |

## The checks

On nike, OTP 29.1.3, in a fresh clone at `4c0a1070`. `make` passed in 11 seconds. `make test-full` passed on its second run, in 451 seconds, with no test run again; its first run failed on `ern_supervisor_tests:child_waits_through_a_siblings_fault_test`, which ran out its time on an idle machine (Z1 below). The listings were made in the clone and handed to the readers.

Step 6: OTP 29.2.1 came on 2026-12-21. Of its notes, a compiler crash on a constructor of 255 fields or more was probed and not met on 29.1.3, and nothing else reaches Ernest. Reports 4 and 21 were closed by a fix merged into OTP's master on 2026-12-21, in no release yet (Z3 below). Report 5's issue was updated and stays open; every other issue is as on 2026-12-20.

Step 2's six checks ran in the clone after W, one after another, on a machine whose other sessions were at rest. `make load` passed, its seven loads flat, in 59 seconds; `make service` passed its 2 tests; `make sections` named no section without a test; `make test-browser` passed its 26 tests. `make sanitize` failed on one test of the runtime's, the sanitizer's own memory counted as the helper's (Z4 below), and runs again once that test is mended.

The panel against a real shell passed, driven by an agent in a headless Chrome on ernest-httpd 0.6.0 with the clone's `ern shell`: a session from the shell page and the homepage's Try it, a block pasted and loaded, a transcript's input pasted, Stop, Start and Restart, the warning and the end, and a package's Copy, with no page exception and no failed request.

`make site TAG=HEAD` failed, and the site was built in scratch from mended package sources (Z5 below): four of the five packages do not compile under 0.16.0, as the plan expects until each project releases on it. Their module doc blocks are `///` lines with a blank line after them, which now document the first declaration, so a `## Examples` in them is `shallow-heading`: epx 0.6.0 at 3 places, http 0.3.0 at 1, libsodium 0.1.0 at 53, and ernest-httpd 0.6.0 through http, with a test's `Json.RepeatedMember(name = "port")`, which G.6 gave an `at`. matrix 0.3.0 builds. The messages to the projects' sessions say both.

`make bench` ran three times, 498 to 501 seconds each. Of 159 rows read against 0.15.0's release run, five medians stand more than a fifth above it. Two have a run within a fifth of it: deliveries in flight and the counter's program. The other three are a `foreign fn`'s result checked as `Ordering`, `String` and `Option(Int)`. Their own times are equal or lower, 15.9 ns against 20.7, 27.7 against 32.9 and 34 against 36. They stand higher as ratios because the release run measured the host's call at 10.0 ns, with a range up to 10.6, where these runs measured 6.0 to 6.3. No row is slower.

Over the review's fixes, at `eb27c4e5`, on the idle machine: `make test-full` passed whole, `make load` passed in 59 seconds, and `make sections` named no section without a test. `make sanitize`, which failed at step 2 on Z4, passed whole in 405 seconds.

Three `make bench` runs took 496 to 499 seconds each. Of 159 rows read against 0.15.0's release run, six medians stand more than a fifth above it. Four are step 2's. The three `foreign fn` rows took 15.8, 28.0 and 32.8 ns in the third run against 20.7, 32.9 and 36.0, and the counter's program took 55.5 to 59.0 ms against 75.4; each ratio rose because the host's own row ran faster.

The other two are deliveries in flight, delivered, at 5,000 and 25,000, against the table's own row of 1,000. Within one run a delivery takes about 1,900 or about 5,500 ns, as in the release run's range, so a median of seven moves from run to run. Nothing on that path changed since the review began. Three runs of the part alone on 0.15.0's code, alternated with three on the release's, gave 0.78x to 1.37x and 0.86x to 1.20x at 5,000, and 0.97x to 1.59x and 1.08x to 1.68x at 25,000. No row is slower. `make bench-release` kept the third run as the release's, and `guide/why.md`'s figures are written from it, D7's among them.

## The lines

Each line is sorted as one to decide with the user, one to fix, known, felt, or dropped. A line to fix is made at once: a sentence or prose by the session, code and tests by agents.

### To decide with the user

- **D1. The examples' node programs refused once `upgrade/` is built** (E3.1). `ern build upgrade/v1` writes `upgrade/v1/counter.erc`, which holds `Counter`, beneath the examples' root, so every `--config-dir` run in `examples/` is then refused, as §8.7 and §11.2 say. The examples lead a reader into it, and the forum reply on the examples waits on it. Two ways: the node programs, `mandelbrot`, `sharded_store` and `remote_counter`, build into `build/` and run from there, as the guide's §7.1 lays a program out; or the upgrade's two builds write their `.erc` outside `examples/`. Decided with the user on 2026-12-22, as recommended: the three node programs build into `build/` and run from there, and the README says why.
- **D2. "uses" for "depends on" in the messages** (P11). About thirty sentences of §11.1, §11.2, §11.9 and the shell's, and the messages they quote, `no module Util, which Main uses`, now read as the form `use`. The cold reading of item 325 changed one for that reason, "depends on" in §11.2. Decided with the user on 2026-12-22, as recommended: the messages say "names", `no module Util, which Main names, on the load path` and `Main is not compiled, since it names Util, which failed`, true of a qualified name and a `use` alike (§11.1), and the prose that means a dependency says "depends on".
- **D3. How the shell writes a name under a session's `use`** (K3, C4-5). `:browse Box`, `:doc Box.open` and the brief of a call write names whole, `Libsodium.Box.open`, which the session then refuses as longer than its shortest form; `:browse Net` and a call's signature write the short form. The log's *`use` in the Shell, Built* kept the whole form where the report left a choice; the report's "headed by the name as the session writes it" reads as the short one. Decided with the user on 2026-12-22, as recommended: what the shell writes itself, `:browse`'s lines, `:doc`'s heading and declaration and the brief, goes through the session's `use`s in the shortest form, and a doc block's text stays as written.
- **D4. `Json.errorText` quotes a sequence whole, however long** (S6). A number the host cannot hold, and a repeated member's name, are quoted whole, so a far end that sends a million digits makes a million-character error line, which a server that logs the text writes. Decided with the user on 2026-12-22, as recommended: a quoted sequence or name longer than 40 characters is written to its 40th and then `…`, and G.6 says so. E1 E1, a character `Io.show` writes unescaped and a terminal does not show, is known: *`Json`'s Errors Name What the Text Holds, Built* decided one rule for what `show` escapes, and known issue 67 widens to it.
- **D6. The help of a name under a `use` that hides a module** (C2-2). Where a namespace of the `use`'s last segment stands nearer or at the root, every unknown name under the target has §4.2's help for the hidden module, `write Top.Box.sael to reach Top.Box`, and loses the nearest name the target exports, `Box.seal`. The log's *The Report's Sentences for `use`* gave the hiding help wherever the lookup outward finds a namespace, since the hidden module's interface is not the checker's to read; the target's interface is. Decided with the user on 2026-12-22, as recommended: where the target exports a name near the one written, the nearest-name help stands, and the hiding help otherwise; §11.5 says so.

  The cold reading found that this lost the hiding help where the hidden module exports the name written; decided with the user the same day, as recommended: the help line gives the near name first and the hiding help's way to the hidden module after its `;`.
- **D7. *Why Ernest* prices a spawn and a monitor alone** (L8). The Erlang reader's first question is what a send, a call and a foreign call's check cost against `!` and `gen_server:call`; `make bench` has those rows. Decided with the user on 2026-12-22, as recommended: one sentence beside the spawn's figures gives a send and its receive, `Address.call` and a `foreign fn`, each against the host's, from the same run, and `reviews/release.md`'s step 5 writes them again with the spawn's.
- **D8. `ern format` drifts a first lambda right** (N26). `spawnMonitored(fn() = { … }, fn(down) = Ended(down))` is laid one item a line, so the lambda's body stands a step in from the column after the parenthesis: column 35 in N's program, whose 631 lines became 767, and column 31 in `test/fixtures/peers/desk.ern:300`. Only a last item that opens a brace keeps its bracket's line. Decided with the user on 2026-12-22, as recommended, the one felt line serious enough to fix in this release: a first item that opens a brace keeps the bracket's line where the items after it fit on the line of its closing brace, so the body stands a step in from the statement and `}, fn(down) = Ended(down));` closes it. **`ern format`**'s rule gains the clause, and `ern format` lays the repository's Ernest again.
- **D9. `ern test` of a directory runs one module twice, unseen** (N2). After `ern build --build-root build .` and `ern build .`, `ern test .` ran each module twice under one heading, `Board`, `Board`, 46 cases for 23, where a node refuses the tree. §11.2 lets the directory hold several roots, a copy of a build among them (*The Release Review Before 0.11.0, Decided*). Decided with the user on 2026-12-22, as recommended, the narrower promise: the roots stay, and where another `.erc` under the directory holds a module of that name, the heading names the file after it, `Board (build/board.erc)`.

### To fix in the report

- **K1**: §8.4, a module's name is not empty; `"'':''/1"` refused as `malformed-implementation`, where it ends `ern build` with status 70.
- **K2, K6**: §6.6 names `close` beside the calls, and E.17, E.18 and E.23 each name their functions that fault `callee is the caller`.
- **K5**: §6.6 states one order, the fault before a wait given 0 answers, as `Address.call`, `Tcp` and `Os` keep it; `Fs.readAt` and `Fs.statOpen`, which answered `Left(Timeout)` first, fault first too (principle 3: the program's mistake stays visible whatever its time), a line of the code's.
- **K7**: §6.6's bullet for `callee returned without answering` covers a callee that `Fs.close` ended through an adapted address, which exits as `Returned` (§12.2).
- **K9**: E.27 says that the node that asked holds no answer that carries no interval, which an attached shell's own node's is, and a node that does not list the asker; a node whose program's processes have died answers `Unreachable`, as E.1 says.
- **K11**: §11.2.2, "a `use` of a later input" replaces the earlier one.
- **K12**: §8.4, an operator stands bare as the function of any module, as the code takes `lists:+/2`.
- **K13, P9, P10**: Appendix F's *namespace* is what a dotted prefix names, a module's path or a directory's; *target* gains the process an adapted address delivers to (§6.5); §4.2 refuses a target that names no module's or directory's namespace.
- **K14**: §11.2 states the message for a `use` in a private declaration's example, ``a `use` stands in no example of a private declaration``, and the code writes it.
- **K15**: §2.2 and the parser: a doc block between `export` and `fn` is `detached-doc-block`.
- **K8, C1 C7**: §11.6 lays out an example by §11.2's reading, its `use`s, its declarations and its body, and the formatter lays it out through `parse_example`.
- **K10**: the argument's member paragraph (soundness 6.6) covers a module that a `use` names by a type's name.
- **K kept**: §11.2's sentence that `Enter` runs an input ending in `.`, whose reason left with the line rule: the input is now one the parser cannot finish, as `1 +` is, and waits for more.
- **P14**: Appendix A's list names what `export`, `abstract` and `foreign` begin, and that a `Use` of one type name parses and §4.2 refuses it.
- **P15**: §8.4 says that the string's value is what is read, and that an arity is a decimal integer as Erlang reads one.
- **C1 C5**: §11.5's two `import` rows in the order the code applies them.
- **C1 C8**: §11.6 says that a comment between a doc block and its declaration stays, and the blank lines around it go.
- **C5 C3**: §11.2's quoted line of a failed refusal gains the help the case's line now writes.
- **KI1, C5 C2**: §11's sentence on a raising `on_load` narrowed to what the code holds, the host's trace keeping the loader's frame: a raise beneath eight or more calls before the launch has its report written. Known issue 32 goes.
- **KI2**: §11.2, a directory's run reads each unit once.
- **S8**: E.24 gives `Test.faults`' whole text for a return, `expected the fault c, got a return`.
- **C4-1, C7.1**: §11.2.8, a `use` of a module that stands under the root and is not loaded is refused as `no module Far.Away is in scope`, the words `:browse` gives, with the `:load` help.
- **C4-4**: §11.2.3, `:browse` alone leaves out a module a session's `use` hides, as completion does.
- **C4-11, C5 C14**: §11.9, an address's scheme in either case, `HTTPS://`, as a manifest's `url` takes it.
- **N2**: see D9.

### To fix in the guides, the tour and the examples

The session writes these, and a tightening agent applies F's sixty-eight rewrites, each read back against [`writing.md`](writing.md).

- **L1, M1, U1, U2, L22, L23**: the tour names *Little else* at its line 335 and *The mailbox in the function's type* at 525, chapter 4 names *A restart keeps the address*, and the tour's test checks each claim it names against *Why Ernest*'s headings; *Why Ernest*'s opening bullet for the mailbox names the check of foreign code.
- **U3, U4, M6**: the guide's §1.2 and §9.3 name a `use` at the prompt, `:browse` and completion take the `use`s, `:bindings` lists them and `:forget` drops one.
- **U5**: *Why Ernest*'s opening, "no shared secret, port mapper or mesh".
- **U6**: the guide's list of when a module is compiled again points at §11.1.
- **U7, M13 (2147)**: the guide says that an exported declaration's example writes its own `use`s, with an example of a body after declarations.
- **U8, U11, M14, L16**: the linked checkout's walk-through says that `ern unpack` takes the link away where the entry's archive stands in `lib`; *An archive* says that `tar` makes the page's stand-in; the link's refusal reads "change the entry to 1.3.0 to build the link".
- **U9**: the count of reserved words stands in *Why Ernest*'s opening alone.
- **U10**: the deployment guide's attach refusal adds "or is lost before the session starts".
- **U12**: the style guide cites §4.2 for what a `use` is, and the guide points at the style guide for when to write one.
- **L5**: the FAQ's argument on a full mailbox stated as the code holds it, or another reason.
- **L6, N6**: the README's session says the order of `Inc` and `Get` is not promised, and what `far` is where `foo` cannot be reached.
- **L7**: *A restart keeps the address* names the silent peer's hold, pointing to the deployment guide's §2.3.
- **L9**: the tour says why the fix is a new function beside the old.
- **L11, L12**: the guide says that a find of an unlisted service answers `Io.NotListed`, and shows a stopped node's `Terminated` once, in §8.1.
- **L13, L15, L17, L20, N7, N9, N10, N11, N14, N15, M5, M9, M13**: the guide's sentences and pointers each names (§10 gains `Clock.alarm` for `send_after`, maps and `gen_statem`, and points to why a `Down` keeps no order); the FAQ says that Ernest's `use` names a module as Gleam's `import` does, and drops foreign declarations from the look Ernest shares with Gleam.
- **N4**: §12's answer to exercise §5.7(b) names job 2's wait.
- **E3.2 to E3.13, C7.4, F11 to F51**: the examples, as each line says: `mandelbrot` falls back only on `Unreachable` and `NotListed` and says any other failure, and its doc block says the bindings cross as constants; `services` says an empty stock and the store's end past its group's limit; the upgrade's tool spawns with `Peer.spawnMonitored`; `///` on `serve` and `moved`; the names; `sharded_store` reads its peers once; the README's *Lines* counts the lines below the doc block; and `sharded_store`'s test sends the interrupt, as `C-c` does, and expects 130.
- **E3 kept**: `wc` and `file_sync` write `Io.errorText` where each kept a copy that rewords one constructor.

### To fix in the code

Each by an agent, from a brief that names the lines in its files and the shape of each fix.

**The runtime and the library**

- **S1**: `handed_over/4` catches the exit of a TLS connection process the host's `ssl:controlling_process` raises, answers it as the failed handshake in the key's words, and answers the accept that waited; `said_otherwise/2` drops the host's crash and supervisor reports of a TLS connection process, which hold the key.
- **S2, S7**: a raise of the host's at `ssl:listen` is answered in Ernest's words for the file it concerns, never the raised term, which held the whole key.
- **S3, C3-1**: a bare `{keyfile, Reason}` at a handshake is answered with the listener's key file, `key.pem: not a key`.
- **S4, C3-2**: an answer to `Peer.utilization` is held only under the telling's guard, a float of 0.0 or above and an interval of 1 or more.
- **E1 E3**: a lone high surrogate before another escape is quoted alone.
- **E1 E4, S5**: a repeated member's object is found in one more decode that counts the objects, where the halving took about twelve parses.
- **E1 E5 to E15, E7, E8**: the redundant `numberIndex` helpers go; `UnexpectedCharacter`'s field is `char`, as the style guide names a `Char` (G.6 with it); the `Tcp`, `Peer`, `Json` and `Io` pages as each line says; the names, the reasons in doc blocks and the repeated test lambda.
- **C3-4 to C3-12**: the names, the stale comments, the 6-tuple in a test, the pair built in three places.

- **K5**: `Fs.readAt` and `Fs.statOpen` look for the caller's own process before a wait given 0 answers, as `Tcp`'s and `Os`'s calls do.

**The front end, the checker and the build**

- **C6.1**: a `use` whose target names nothing, and a qualified name of the same shape, make no dependency of the module before the last segment unless it declares that segment as a type, an alias or a constructor; a typo then reads as the unknown module it is, where it read as a module cycle.
- **C6.3**: a `use` under `Ernest` is refused with `toolchain-namespace`'s words.
- **C2-1, C2-3, K4, C2-4, C2-5, C2-6, C2-7, P6, P12**: the `use` helps: the help writes the name a module's or a session's existing `use` gives it; the prelude's name plain; the longest target that is a prefix; no help where another `use` hides the form; a private target refused as private; a module's own type plain; `duplicate-use` before `use-shortens-nothing` where another `use` holds the segment; a first segment that is another `use`'s last has the help that writes the target whole. §11.5 gains each sentence.
- **C1 C1, C1 C2, C5 C4, M7**: a doc block in an example's body is `detached-doc-block`; a `//!` in an input or an example has the help ``an input and an example have no module doc block; a comment is written `//` ``; a `///` block at a file's head refused as detached has the help that names `//!`.
- **C1 C6, P13**: a type name after a `.` that follows a call has the closing `.`'s help again; a field read on `Unit` has the help of the token after a `.`, and an operator whose left operand is `Unit` the call's.
- **P4, L21**: a `let` refused as a top-level `let` in an example has the help that ends it with `;`; a destructuring `let` at a module's top level has the help that a top-level `let` binds one name.
- **P7, M4, M5, M8, N1, N12, N13, L3, L18**: the helps for a habit: a lowercase name after `use` at a module's head, `use Shop.Order as O`, `use Shop.Order.{parse}` and a string after `use` at the prompt; `pub`, `type T {`, `Nil`, `panic` and `opaque`; `[arrow-result-type]`'s help written "as in"; `Process.fromAddress` where an `Address` stands for a `Process`; `List.get` for `xs[0]`; `List.map` and `List.filter` after `||` in a list; a module named by its last segment that stands deeper, `Order.parse`, with the help that writes the `use`.
- **M3**: no `never-returns` for a call whose callee's type came from a definition that already failed.
- **C1 C4, C1 C12**: the Emacs mode's line after `x + /* a */ // b`, and `use` painted across a line break.
- **C1 C9 to C1 C13, C2-8 to C2-22, C6.4 to C6.15, C2 kept**: the dead guards and lookahead, the names, the comments that restate the report, `check/5` and `out_of_reach/5`.

- **K1**: the checker refuses `"'':f/1"` as `malformed-implementation`, a module's name empty, where `ern build` ended with status 70.

- **K14**: a `use` in an example of a private declaration is refused as ``a `use` stands in no example of a private declaration``, where the parser said ``the name use cannot follow an expression``.

**The shell, the command line and the tools**

- **N2, D9**: `ern test` of a directory writes a heading's path where two `.erc` hold one module.
- **K kept**: `Enter` on an input whose last token is a `.` takes another line, as on `1 +`, where it ran the input and refused it.
- **L14**: kept, as E.22 reads it: a child's own `restarting` restarts it at the fault where its group gives up, and it then waits, so `faulted, restarted` is true of it.
- **M2**: `let p <- e` at the prompt closes an open mailbox type as `Never`, as `let p = e` does.
- **L2**: a destructuring `let` at the prompt reports a later syntax error where it stands.
- **C4-2, C4-3, C4-10, C4-11**: the `:load` help before the hiding help, and `:load` of a namespace under a `use` says it takes the namespace whole; an input's own `use` has the module's help; `:forget`'s refusal names what the session holds.
- **C4-6 to C4-9, C4-12, C4-13**: names, stale comments, shorter forms.
- **C5 C1**: `ern test` of an empty `ernest` fence on a doc block's last line, which ends with status 70.
- **C5 C5**: an example that begins `use =` or `use !` has the prompt's help.
- **C5 C6 to C5 C13**: the filter's comment, `no_module_doc`, the names, `unit` beside `where`, the clause no input reaches.
- **L10**: `a peer is named "foo" already` names the entry to edit.
- **E2.2, C7.2**: `tools/words.ern` and the tests read a doc block through the lexer.
- **E2.3, E2.4**: a listed package shows its license and platform without a release; the list's refusal names the line.
- **E2.5 to E2.13**: the tools' banners as `//!` blocks, the names, `Packages.address`, the record for a need, the heading, and the clause on `build/projects/`.
- **C7.3, C7.5 to C7.10**: `quotes/2` strips a list item's indent; `manifest_test` checks each entry once; `printed/1` and the three compiled examples go; one unstamping helper; the packages page's steps; the fragment's names.

**The decided lines and the report's lines that change the code**

- **D1**: the three node examples build into `build/` and run from there; the README says why (with the examples' lines above).
- **D2**: every message that says a module uses another says it names it, `no module Util, which Main names, on the load path`, `Main is not compiled, since it names Util, which failed`, the library's hiding refusal and the reload's among them, with their tests.
- **D3**: the shell writes the names of `:browse`, `:doc` and the brief in their shortest form under the session's `use`s.
- **D4**: `Json.errorText` cuts a quoted sequence or name at 40 characters and `…`.
- **D6**: under a `use`, where the target exports a name near the member written, the help line begins with the near name and keeps the hiding help's way to the hidden module after its `;`.
- **D8**: `ern format` keeps a first item that opens a brace on its bracket's line, and lays the repository's Ernest again.
- **K8, C1 C7, C1 C8**: the formatter lays out an example through `parse_example`, and keeps a comment between a doc block and its declaration with no blank line.
- **K15**: the parser refuses a doc block between `export` and `fn` as `detached-doc-block`.
- **C4-1, C4-4**: at the prompt, a `use` of a module not loaded is refused as `no module X is in scope`; `:browse` alone leaves out a module a `use` hides.

**The costs**

- **W1**: `Json.parse` finds a repeated member's position by a search over prefixes, so a text with a repeat costs log₂N + 1 decodes: 282 ms at 1 MB where a valid parse takes 29, and 35 s at 100 MB. A server that parses untrusted bodies pays it per request. *`Json`'s Errors Name What the Text Holds, Built* measured the search at 1 MB, and §10's fraction holds only where G.6 states a cost. The fix W measured: the decoder's `object_start` numbers each object and the repeat is raised with its number, then one scan counts the `{` outside strings to it, 1.7 s at 100 MB against 35.3, the same line and column. Before the release.
- **W2**: a doc block whose lines have comments among them is lexed in time worse than the square of their count, `Later ++ Comments` in the body recursion of `ern_lexer:doc_block/6`: 64,000 lines take 8.7 s to build and 25 s to check the format. An accumulator makes it linear.
- **W3**: the shell's completion matches every name in scope against every `use` of the session, 175 ms at 250 `use`s; a map from each target's text to its `use`.
- **W4**: each shell input resolves every `use` of the session again, so the `use`s grow as the square of their count, 46 s for 4,000; the session keeps its resolved `use`s.
- **W5**: a module's `use`s are checked in time square in their count, `ern_resolve:first_refused/4` and `ern_typecheck:use_target/6`; a map of last segments and a set of the standing modules built once.
- **W6**: `ern run` with many plain `--load-path` directories asks for the `ebin` roots' applications again for each, 2.2 s at 1,600 against 0.5; the set is made once.

**The known issues**

- **KI6, KI7, KI kept**: each line names its kind; the stale words of lines 16, 39, 65, 80, 92, 106, 112 and 117 are written again; lines 25 and 26 go, answered by E.24 and E.21.
- **Z1**: the supervisor test that ran out its time on an idle machine, which line 126 puts down to load, is diagnosed by an agent once the checks have run.
- **Z4**: `make sanitize` fails `ern_os_tests:write_held_once_test`, the helper grown by 14.9 MB for a write of 10 MiB, since AddressSanitizer quarantines each frame the helper reads and frees (`read_frame` in `ern_exec.c`). The test came on 2026-12-14, after the last run of `make sanitize`. Under the sanitizers the test leaves the helper's figure out, the node's held, and `make sanitize` runs again whole: its run stopped at the runtime's tests, before the programs and the sanitizers' logs.
- **Z5**: the `shallow-heading` refusal of a `///` block that stands first in its file gains the help ``a module's doc block is written with `//!` ``, which every project met at 0.16.0 (§11.4).
- **Z3**: `otp_bugs.md`'s reports 4 and 21 say that OTP's master holds the fix, in no release yet.

### Known

- **C3-3**: `listenTls` takes a certificate file whose certificate does not decode, and each handshake then fails with an unrelated alert. Older; only a garbled file reaches it.
- **C6.2**: an option's `ebin` of the root package's application takes that application's `priv`, without a word. Only a load path built on purpose reaches it.
- **E1 E2**: a path through a loop of links answers `NotFound`, whose text reads `no such file or directory`; only a loop built on purpose reaches it. `Code.load`'s missing dependency was weighed in *`NotFound` Reads `no such file or directory`*.
- **E1 E1**: a no-break space, a zero-width space or a word joiner in `Json.errorText` is written raw, unseen; known issue 67 widens from the byte-order mark to them.
- **W7**: a shell input's time grows with the session's declarations and loads, 6.0 ms after 1,000 `let`s against 2.4 ms at the start, so a session of N `let`s is square; older than 0.15.0. `input_cost_flat_test_` counts reductions and does not see it, and cites a sentence of §11.2 that is not there: its comment is fixed with the line.
- **KI3**: an interrupt during a startup file's command (line 71). **KI4**: line 79's help misleads, and the line says so. **KI5**: `Fs.close` of an address adapted onto a listener, a socket or a program (line 51).

### Felt

Written as entries 371 to 375 of [`language_feedback.md`](language_feedback.md). The user's word on 2026-12-22: a serious one is considered for a fix in this release, and N26 was, D8. The rest are small, and the user's word the same day takes them, with the asks *Dropped* names as decided by the log, to item 350 of 0.17.0.

- **E2.20**: `Io.Invalid` and `Io.Timeout` carry no reason, so Ernest's own code cannot write the host's words.
- **E1 L1**: a byte is compared with an ASCII character's code in hex, `0x5C` for `\`, at 75 sites; `Char.isAsciiDigit` takes no byte.
- **E1 L3**: two modules of the standard library cannot share a private function; `os.ern` and `tcp.ern` hold four functions twice.
- **E3.20**: `let _ = List.map(...)` where `List.forEach` would take a function that answers a value.
- **N25**: "any" written `Some(_)` for a positional field and `Dice()` for named ones.

### Dropped

- **P1**: §11.1 makes a module depend on each `use`'s target whether or not a name is written under it, and §8.5 initializes what the program depends on; the cycle names both modules.
- **P2**: the log's *A Module Named by Its Last Segment* admits `use` by principle 2's second case, principle 1's reader knowing SML's and OCaml's module names.
- **P3**: E.17 and §12.2 state what `Fs.close` does through an adapted address, the narrower promise of item 329.
- **P5, C1 C3, U13**: a doc block joins across blank lines and comments by *No Line Break Decides What Code Means*, and `CHANGES.md` says that a `///` block first in a file now documents the first declaration.
- **P8**: *No Line Break Decides What Code Means* reserves a word that may stand straight after an expression and reads the others by their position.
- **N3, L4, M15**: the README's release is the release step's.
- **N5, N8, N16, L19, M10, M11, M12**: the pages' audience and proportions; no line to mend.
- **The hole** (P16, M L2, N24, U14, S9, E2.17, E3.16): decided twice, *Never a Mixed Line* of 2026-12-01 and the user's word of 2026-12-05.
- **E2.16**: `List.concat`, dropped three times by E.0 rule 4 (*238, `List.concat`, dropped*; *No `flatten`*).
- **E2.18**: a regular expression made a constant through a `match` that faults, *A Regex Literal Weighed* (2026-10-26) and *`Option.expect` Stays Out* (2026-12-20); a constant initializer the compiler evaluates is the named mechanism, not asked.
- **N18**: a call's `None` for a slow callee and an ended one, *A call's `None` has one meaning* (2026-10-07); a monitor's `Down` gives the reason.
- **N20**: a look with `after 0` for a group's `Down` between rounds races, as on the host; a call to the process is the wait in step, and the reader's program took it.
- **N21**: a process named, out by the capability model (2026-09-13); a fault a program expects is still a fault the run reports (principle 3).
- **E2.14**: `Json.encode`'s order is the host encoder's.
- **E2.1**: the shell's own words for `Invalid` and `Timeout` stay, the rule of 2026-11-21. §11's one text (2026-11-25) is the host's words, which the shell cannot have while `Invalid` carries no reason (E2.20, felt), and `Io.errorText`'s `invalid argument` is wrong for a name too long.
- **N19, L17's order**: *A `Down` Keeps No Order with the Dead Process's Messages*; the guide points to it.
- **N22, N23, M L1, E2.15, E3.19**: an abstract value's `<abstract>`, a constructor qualified by its module, a requirement climbing signatures, constructors unique in a module, a three-list zip: each the language's rule, decided.
- **E3.14, E3.15, E3.17, E3.18**: the asks before a pick (*A Fresh Utilization Is Held*), a binding crossing as a constant (§8.7), standard input pulled (*Standard Input Stays a Pull*), and a fault for an index known in range (*`Option.expect` Stays Out*).
- **E1 L2, E1 L4, E2.19, E3.21**: counts of private functions, and an index json alone computes.
- **N17, S10, U15, P17, P18, C3 `String.toBytes`, L18's `spawn_link` and `ok`**: a name guessed, which `:browse` lists; a build's order; `//!` refused as a comment, which §2.2 states.
- **N names table**: names decided in their items; none means two things.
- **N13's deadlock on a node**: §8.6 states that a node finds none.
- **N27**: known issue 13.
- **C5 C15**: the floor reaches the start directory's manifest, as §11.9 says.

## The lists

Each reader's list as it handed it back, whole, its headings set three levels down.

### P: the principles (Fable high)

#### Reader P, the principles: 0.16.0's report diff against §0

Every program below was run by me with `CLONE/bin/ern` (`ern 0.16.0-dev`, commit `4c0a1070`). Sources are in `/home/jocke/.claude/projects/-home-jocke-src-ernest/probes/release_0160/scratch/P/` (`t1`–`t5`, `ex1`–`ex3`, `cases/*`); a few files of `t2` were removed between runs and their text is quoted here.

##### Defects

**P1. An unused `use` runs its target's initializers and can make a module cycle (principle 3).**
- Place: `language.md` §4.2 **`use`**, `toolchain.md` §11.1, read with §8.5.
- Quote: "A `use` under which no name is written is accepted." / "A module depends on … each module a `use` in its source names, whether or not a name is written under the `use`".
- Wrong: §4.2 presents a `use` as a naming device, but through §11.1 and §8.5 the line alone initializes the target's module. No name of that module appears at any use site. A reader of §4.2 and §8.5 ("another module the program does not depend on is not initialized") predicts that an unused `use` does nothing.
- Program (`t3`): `fx/side.ern` holds `let started = Io.println("Fx.Side's initializer ran")`; `main.ern` is `use Fx.Side` and `export fn main() = Io.println("main ran")`. `ern run main.erc` printed `Fx.Side's initializer ran` then `main ran`. The same program without the `use` printed `main ran` only.
- Second program (`t4`): `x/a.ern` holds an unused `use Y.B`, and `y/b.ern` calls `X.A.f()`. `ern build .` printed `ern build: module cycle: X.A, Y.B`.
- Fix: §11.1 makes a module depend on a `use`'s module only through a name written under it; or §4.2 states that a `use` alone initializes its target.

**P2. `use` is a second spelling that only shortens, and §0 names no case for it (principle 2).**
- Place: §0 principle 2 (unchanged by this release) against §4.2 **`use`**.
- Quote: "A second spelling of what the language already writes may enter only in three cases, and one that only shortens stays out." / "A `use` whose target has a shortest resolving form of one segment shortens nothing and is an error".
- Wrong: §4.2's own test of a `use` is whether it shortens. None of the three cases fits: it nests nothing, the reader of principle 1 predicts no such form, and it promises nothing new. Before 0.16.0 a qualified name's meaning depended on the writer's namespace and the tree; it now also depends on the module's head, so one line means different things in two modules of one namespace.
- Program (`t1`): `main.ern` is `use Geo.Vec` with `Vec.show(Vec.add(Vec.Vec(x = 1, y = 2), Vec.Vec(x = 3, y = 4)))`; `main2.ern` writes `Geo.Vec.show(Geo.Vec.add(…))` with no `use`. Both compile and both print `4,6`.
- Fix: principle 2 names the case that admits `use`, or §4.2 states the departure.

**P3. `Fs.close` ends a process of the program's own, and its monitor reads `Returned` (principles 3, 2, 1).**
- Place: `library.md` E.17 and `runtime.md` §12.2, both new sentences; against `language.md` §6.9.
- Quote: "Through such an address, `close` ends that process as it ends an open file" / "and so does a process of the program's that `Fs.close` ended through an adapted address".
- Wrong: §6.9 says a process dies "when its function returns, when `kill` is called on it, on a fault, or when the program ends", and that its `Reason` says which. This is a fifth way, written `Fs.close`, and its reason is false. `Tcp.close` on the same construct does what a reader of §6.5 predicts, and E.18 says nothing of it.
- Program (`cases/d1`): a worker `loop()` receiving `File(Fs.FileMsg) | Ping` is started with `spawnMonitored`; main makes `let fake : Address(Fs.FileMsg) = adapted(worker, File)` and calls `Fs.close(fake)`. Output: `Returned`. The worker never printed its `got a FileMsg` line.
- Program (`cases/d2`), the same with `Tcp.SocketMsg` and `Tcp.close`: the worker printed `got a SocketMsg`, and the run ended `M.main faulted: deadlock` / `Tcp.close:833 on M.main:6`.
- Fix: `Fs.close` through such an address ends nothing (or the process's reason is `Killed`), and E.18 states `Tcp.close`'s case.

**P4. In a doc example a `;` decides whether a `let` is the module's or the body's, and the refusals do not name the `;` (principles 2, 1, 3, 4).**
- Place: `toolchain.md` §11.2.
- Quote: "The body begins at the first statement that begins no top-level declaration: an expression, or a `fn` or a `let` that a `;` ends. Any other `fn` or `let` is a declaration, read as a module's."
- Wrong, two spellings: `let n = 2` and `let n = 2;` before a body both pass (`ex1` examples 1 and 4), so the reader learns that the `;` is optional. Where the two differ, the refusal is the top level's and names another fix. At the prompt the same `let` is a block's (§11.2.2).
- Wrong, principle 4: the token that tells a `LetDecl` from a `Binding` stands after the whole `Expr`, at no bounded distance. Appendix A has no production for an example or an input and names no such token.
- Programs (`ex2`, `ex3`, `ern test ex.erc`):
  - `let me = self()` / `send(me, 1);` / `receive { n -> n + 1 }` failed with `16:10: [type-mismatch] the argument does not fit send: expected Never, found Int; give the spawned function its mailbox type with `receiving`…`. The same with `let me = self();` passed.
  - `let #(a, b) = #(1, 2)` / `a + b` failed with `24:5: [unexpected-token] expected a name instead of `#(``, no help. With `;` it passed.
  - `let a <- Some(1)` / `Some(a)` failed with `23:7: [bind-outside-block] `<-` is a block form; a top-level `let` uses `=``. The fix is a `;`, not `=`.
- Fix: a `let` in an example that is refused as a top-level `let` has the help that ends it with `;`. Appendix A's paragraphs name the example's form and say that a `let` is read as a `Binding` and the token after it decides.

**P5. A doc block left above another now joins it silently, as one paragraph (principle 3).**
- Place: `language.md` §2.2.
- Quote: "`///` lines with no token between them form one doc block, whatever blank lines and comments stand among them."
- Wrong: 0.15.0 refused a detached block ("documents nothing and is an error"). Now the doc of a commented-out function becomes the next declaration's. The lines are "joined by line feeds", so two runs that a blank line and a comment separate become one CommonMark paragraph. `ern format` removes blank lines among the lines but keeps a comment, so the text goes on showing two blocks.
- Program (`t5/m.ern`): `/// Answers 41, the old way.`, blank line, `// export fn old() : Int = 41`, blank line, `/// Answers 42.`, `export fn new() : Int = 42`. `ern doc m.ern` wrote under `## M.new` the two lines `Answers 41, the old way.` and `Answers 42.` as one paragraph, exit 0.
- Fix: a comment among a doc block's lines is an error (the layout already removes the blank lines); or §2.2 says that a gap joins as a line feed and not as a paragraph break.

**P6. The help of a `use` that "shortens nothing" is false where another `use` holds the name.**
- Place: `toolchain.md` §11.5; §4.2.
- Quote: "A `use` that shortens nothing is ``a `use` of Top.Shell.Command shortens nothing``, with the help `` `Command` names it already``."
- Program (`t2/top/app6.ern`, in `Top.App6` beside `top/box.ern`): `use Libsodium.Box` then `use Top.Box`. Output: `top/app6.ern:2:5: [use-shortens-nothing] a `use` of Top.Box shortens nothing` / `help: `Box` names it already`. In that module `Box` names `Libsodium.Box`; `app.ern` beside it prints `libsodium box` for `Box.open()`.
- Wrong: both refusals of §4.2 hold, and the checker picks the one whose help is untrue here.
- Fix: where another `use` of the module ends in that segment, the refusal is `duplicate-use`, whose help names both.

**P7. `use geo.Vec` at a module's head gets a help about callbacks.**
- Place: `toolchain.md` §11.5, the token table.
- Quote: "a name after the name `use`, at a module's head as in an expression | ``a callback is a lambda, `f(x, fn(n) = ...)`, and `let n <- e` takes …``".
- Wrong: no expression stands at a module's head, so the help can never be what the writer meant there. The likely slip is a lowercase namespace, for which §11.5 already has a help at `io.println`. At the prompt, the SML reader's `use "main.ern"` (SML's file loader) gets no help at all.
- Program (`cases/e1`): `use geo.Vec` printed `m.ern:1:5: [unexpected-token] expected a type name instead of the name `geo`` with that callback help. In the shell, `use fx.Side` printed the same, and `use "main.ern"` printed `expected a type name instead of a string literal` with no help.
- Fix: at a module's head and first in an input, a name after `use` has the help ``a module's name begins with an uppercase letter, `use Geo.Vec` ``, and a string after it at the prompt names `:load`.

##### Matters of clarity

**P8. `use` is read by position in the release that reserved four words to end that reading (principles 5 and 4).**
- Place: §2.4; `shell.md` §11.2.2; `toolchain.md` §11.2 and §11.5.
- Quote: "An input whose first token is `use` is read as an expression in two cases…".
- Wrong: six of the seven words that begin a top-level item are reserved, and the seventh is not. The prompt's two-token rule, the example's sentence that cites it, and the table rows for "the name `use`" exist only because `use` is no reserved word. The same rule stood for `type`, `export`, `abstract` and `foreign` in 0.15.0 and was removed by reserving them.
- Program (`cases/a5`, `a4`): `let use = 1; let alias = 2; let needs = 3; let derives = 4; let receiving = 5;` compiles and prints `15`; `let type = 1` gives `[reserved-word] `type` is a reserved word, and names nothing`. In the shell, `use(1)` is an unknown name and `use = 1` is `expected a type name instead of `=``.
- Fix: the user's choice between 18 reserved and 4 by position (22 either way) and today's 17 and 5 with those rules kept.

**P9. "target" has two meanings in `language.md`, and the glossary gives one.**
- Place: Appendix F, **target**; §6.5 and §6.6.
- Quote: "**target** — the namespace a `use` names, a module's or a directory's. §4.2." against §6.6's "whose fault is its target's (§6.5)".
- Wrong: the word stood 18 times in 0.15.0's `language.md` for an adapted address's process, with no gloss. The new gloss sends a reader of §6.5 to §4.2.
- Fix: the entry gains "; also the process an adapted address delivers to (§6.5)", as **handshake** does.

**P10. A type "names no namespace" three paragraphs after "is a nested namespace".**
- Place: §4.2 **`use`** against **Type members**.
- Quote: "A target that names no namespace is an error, one that names a type, an alias or a constructor among them." / "A type `T` declared in a module, concrete or abstract, is a nested namespace."
- Fix: "A target that names no module's or directory's namespace is an error, a type's nested namespace among them".

**P11. The verb "uses" for "depends on" now reads as `use`.**
- Place: §11.1, §11.2, §11.9, `shell.md` §11.2.8, and the messages they quote.
- Quote: `no module Util, which Main uses`; `Main is not compiled, since it uses Util, which failed`.
- Wrong: the diff changed one such sentence to "depends on" (§11.2, the example's module) and left about thirty.
- Program (`t1`): `ern build main2.ern`, a module with no `use`, printed `ern build: no module Geo.Vec, which Main2 uses: geo/vec.erc: no such file or directory; compile Geo.Vec first`.
- Fix: the messages say `which Main names`, or the prose says once that "uses" means depends on.

**P12. One `use` cannot name another's last segment, and the refusal names nothing to write.**
- Place: §4.2, "except that its first segment is not looked up among the `use`s".
- Wrong: a reader predicts that the line below sees the line above, as a body does.
- Program (`t2/top/app12.ern`): `use Net.Http` then `use Http.Client` printed `2:5: [unknown-module] no module Http.Client under the source root or on the load path`, no help. With `use Net.Http.Client` it builds.
- Fix: where the first segment is another `use`'s last, the help writes the target whole.

**P13. A stray `.` or a missing `;` before a line has a help for `(` only.**
- Place: §11.5, the new "A call given an argument, whose callee is a call that answers `Unit`", and the row for the token after a `.`.
- Wrong: 0.15.0's line rule gave these the `.` help; a `Unit` value has no field and no operator, so the same help fits with no line rule.
- Programs:
  - `cases/c7`: `Io.println("a")` then `(Io.println("b"))` gives `[not-a-function] … help: statements are separated by `;``.
  - `cases/c2`: `Io.println("a").` then `count()` gives `4:5: [unknown-field] Unit has no field count`, no help.
  - `ex3` example 7: `Io.println("k")` then `-k` gives `[type-mismatch] both operands of `-` must have the same type: expected Unit, found Int`, no help.
- Fix: a field read on `Unit` has the help of the token after a `.`, and an operator whose left operand is `Unit` the help of the call.

**P14. Appendix A's list no longer says what three reserved words begin, and one `Use` that always fails is not listed.**
- Place: Appendix A, the list after the grammar and the "parses, and … refuses it" paragraph.
- Wrong: the removed paragraph was the only prose for `export`, `abstract` and `foreign` (`foreign` is decided by the `type` or `fn` after it). `use Io`, a `Use` of one `typename`, parses and is always refused by §4.2 (`cases/b1`: `[use-shortens-nothing]`).
- Fix: three list items, and "A `Use` of one `typename` parses, and §4.2 refuses it".

**P15. A `foreign fn`'s implementation has several spellings (principle 2).**
- Place: §8.4.
- Quote: "A reserved word of Erlang's may stand bare too, `erlang:band/2`, and so may an operator".
- Wrong: the bare forms only shorten what Erlang's reader writes quoted. The cause prints the quoted form (§12.3), not the one written. "Erlang's escapes" inside an Ernest string need the backslash doubled or a raw string, which the sentence does not say.
- Program (`cases/g1`): `"erlang:+/2"`, `"erlang:'+'/2"`, `"'erlang':'+'/2"`, `"erlang:band/2"`, `"erlang:'band'/2"`, `"erlang:abs/1"`, `"'erlang':'abs'/1"`, `"erlang:abs/01"`, `"erlang:'\\x61bs'/1"` and `` `erlang:'a\x62s'/1` `` all compile; output `[3, 3, 3, 2, 2, 1, 1, 1, 1, 1]`. `"erlang:'\x61bs'/1"` is `[unknown-escape]`.
- Fix: say that the string's value is what is read, and whether an arity with a leading zero is meant.

##### Where the language made the work harder

**P16.** A hole takes a name only, so `"\{Int.toString(n(Box.Key(3)))}"` and `"\{ops.seal()}"` were each refused `[malformed-hole]` and each cost a `let`. The help named the fix, as §2.5 says.

**P17.** A module that names another module could not be built alone the first time: `ern build main.ern` gave `no module Geo.Vec … compile Geo.Vec first`, and `ern build .` was the way.

**P18.** `//!done`, a commented-out line that begins with `!`, is refused (`cases/a6`: `[detached-doc-block] … a comment is written `//``). §2.2 states it and the help names the fix; it is the cost of `//!` to a language whose negation is `!`.

##### The two grammar changes under principle 4

| Form | Tokens to decide | Where named |
|---|---|---|
| `use` at a module's head | 1: `use` where the first declaration may begin | §2.4, Appendix A's list |
| End of a `Use` | 1: `.` continues | the production only |
| A later `use` | none; a name after an expression, refused | §11.5 table |
| `use` first in an input or an example | 2: `use` and the next token | §11.2.2 and §11.2; not Appendix A |
| `type`, `export`, `abstract`, `foreign` | 1 each, anywhere | §2.4; Appendix A's list has `type` only (P14) |
| `//`, `///`, `////`, `//!` | the character after `//`, and one more after `///` | §2.2 |
| What a doc block documents | 1: the token after the block | §2.2 |
| An example's `fn` or `let`, module's or body's | the `;` after the whole statement, unbounded | §11.2 only (P4) |
| Help for a missing `\|` between clauses | a whole pattern and the token after it, unbounded, in a refusal only | §11.5 table |

- In a module I found no backtracking and no unnamed lookahead: every top-level item begins with a reserved word or the head's `use`. `let y = 1 fn g() = y export fn main() = …` on one line builds and prints `1` (`cases/e2`).
- The clause row reads a pattern of any depth: `Some(#(a, [b, c, Some(#(d, e))])) when a > 0 -> 1` after a clause's body got the `|` help (`cases/f2`).
- What dropping the line rule costs is where declarations and expressions mix. In an example, `let n = 2` then `-Ex.double(n)`, and `fn twice(x) = …` then `(twice(1))`, each fail with `an example ends with an expression, not a declaration; … end a `fn` or a `let` before it with `;`` (`ex1`), as §11.2 states.
- In a block, a missing `;` before `(` or `-` continues the statement silently where the types allow: `let g = f` then `(1);` binds `g` to `f(1)` (`cases/c6`), and `let x = 1` then `-1;` binds `x` to `0` (`cases/c5`).

##### Each rule the diff wrote: what it buys, what is lost

Rules whose answer is little:
- **E.17 and §12.2, `Fs.close` through an adapted address** buy no program anything and make a second `kill` (P3).
- **§11.1, dependence on an unused `use`** buys nothing a program asks for; it costs an initialization and a cycle (P1).
- **§8.4, a bare reserved word of Erlang's** buys two quote characters (P15).
- **§11.9, `ern format` testing the manifest of the directory it starts in "whatever paths it is given"** buys a clearer refusal than a parse error when an older `ern` meets new grammar. It is keyed to the start directory, not to the files laid out.

Rules that exist only for another:
- For `use`: `use-shortens-nothing`, `duplicate-use`, `use-of-declaration`; the hiding rule and its three helps; the target not looked up among the `use`s; a `use` beside a type of its name and the `alias-namespace` exception; the fill's sentence in §5.6.
- For `use` in the shell: replacement by a later `use`, `:bindings`, `:forget`, `:type`'s refusal, three completion sentences, **Scope**'s lookup and `:load`'s exception, and the reload's "`use`s as they stood".
- For `use` in the toolchain: three sentences on examples; the `.erc`'s record and the recompile case; the layout's sentence; two paragraphs and six rows of §11.5.
- In all, 49 of the diff's 139 added lines name `use`. It takes one production, one word, three error codes and two glossary terms. It gives one or more segments off a name under another top-level namespace; no namespace of Appendices E or G is deep enough to take one.
- For `use` being read by position: the prompt's two-token rule and what cites it (P8).
- For the removed line rule: reserving the four words (four identifiers lost, `type` the likeliest wanted: `type Event = Event(type : String)` is `[reserved-word]`, `cases/e3`); the `;` rule of examples (P4); the pattern-reading clause help.

Rules that hold their own:
- §2.1's one sentence for four line rules.
- `//!`: a module's documentation no longer hangs on a blank line.
- The four "says one of them" sentences (§8.7, E.18, §11.3, §11.5), each a narrower promise.
- §6.6's fault for a library call on the caller's own process.
- `Io.errorText` as the one text in `listenTls`'s and `workingDirectory`'s answers.
- The refusal of one application held by an option and a named package.
- G.6's `Char` and position.

Checked and as stated: hiding and its two helps, the overqualified name under a `use`, a `use` beside a type of its name, a `use` of a type, a directory as target, and `duplicate-use`'s help, which compiles when followed (`t2`); a last segment in a type, a pattern, a fill and a hole (`app10`, prints `limit 7 key 3 sealed`); a session's `use`, `:bindings` and `:forget Box`, which forgets the type and the `use` together (shell runs).

##### Kept for a reason a later rule removed

- §11.5's row "a name after the name `use`" was written when `use` was no word of Ernest's; the diff stretched it to the module's head (P7).
- §11.5's row for the token after a `.` still tests the token after `type`, `abstract`, `foreign` or `export`, a test that only mattered while they could be field names. `r.fn + 1` gets the help `nothing ends with `.`…` and `r.type + 1` gets none (`cases/h2`, `h1`); the six words are one class now.
- Appendix F glosses six terms the report uses nowhere else: concat operator, cons operator, generalization, restart limit, start number, structural equality. They are as old as `v0.14.0`.

##### The counts

Method as the brief gives it, checked by running it on `v0.14.0`'s tag.

| Count | 0.14.0's eve | Now | Moved by |
|---|---|---|---|
| Reserved words | 13 | 17 | this release |
| Read by position | 8 | 5 | this release (`use` in; `type`, `abstract`, `foreign`, `export` out) |
| Both | 21 | 22 | this release, +1 |
| Names with a meaning at a place | 4 | 4 (and 11 bitstring specifiers) | none |
| Productions of Appendix A | 55 | 56 | this release (`Use`) |
| Glossary terms | 202 | 207 | 0.15.0 +3 (error code, line read, read); this release +2 (target, `use`) |
| Lexical rules of §2 | 24 | 24 | none; `//!` is prose only |
| Prelude functions, members | 16, 23 | 16, 23 | none (§9 is byte-identical since `v0.14.0`) |
| Prelude types, built-in and declared | 9, 9 | 9, 9 | none |
| Taken top-level namespaces | 30 | 30 | none |
| Standard library declarations | 386 | 390 | 0.15.0 +2 (`Tcp.readLine`, `Tcp.readLineForever`); this release 0 |
| Standard library types | 31 | 31 | none |
| Library declarations (G) | 56 | 57 | 0.15.0 +1 (`Json.errorText`); this release 0 |
| Jobs, options, shell commands, frames | 12, 17, 14, 17 | 12, 17, 14, 17 | none |
| The form's version | 4 | 5 | already 5 at `v0.14.0`'s tag; Appendix H unchanged since `v0.15.0` |
| Error codes of Appendix I | none | 159 | 156 in 0.15.0, where the appendix came; this release +3 (`duplicate-use`, `use-of-declaration`, `use-shortens-nothing`) |

- My method gives 388 standard library declarations at `v0.14.0`'s tag, not the recorded 386. The form's version also differs between the eve's count and the tag, so the eve's text was not the tag's; I could not tell which two lines.
- In G.6 a constructor changed its name and one gained a field; the count did not move.
- The utilization's answer now carries an interval; it is the host's and no frame, so 17 stands.

##### What I read and what I did not

- Read: both briefs; `report.diff` whole; `report_sections.txt`, `terms.txt`, `citations.txt`.
- Read whole in `CLONE/report/`: §0–§2, §4 with §4.1, §4.2 and §4.6, §5.4–§5.5, §8.5, §9, Appendix A, `shell.md` §11.2.2, §11.2's paragraphs on `ern test` and examples, §11.7, §12.6, Appendix H's opening, and E.17's prose.
- Read by search only: §6.9, E.18, the changed rows of §11.5's tables and the changed paragraphs of §11.6 and §11.9.
- Used `git show` on `v0.14.0`–`v0.15.0` of `report/` for the counts only.
- Not read: the log, the plan, the code, the guide, `CHANGES.md`, any other reader's brief or scratch.
- Not tried: §11.9's application rules, §12.3's `on_load` warnings, E.18's TLS answers, E.27's utilization, G.6's JSON errors, a `use` in an example of a private declaration, and anything across two nodes. For those I read the sentences and judged them on their text.
- Not shown by a program: P2's claim about the reader's prediction, P9, P10 and P14; they rest on the text.
- No process of mine is left running; the scratch directory holds 2.9 MB; the clone's `git status` is clean.

### K: the report and the argument, cold (Fable high)

#### Reader K, the cold reader: Ernest 0.16.0's report and its soundness argument

Clone read: `/home/jocke/.claude/jobs/40c5f19a/tmp/rc` at `4c0a1070`. Every program below was built and run with the clone's `bin/ern`, from `/home/jocke/.claude/projects/-home-jocke-src-ernest/probes/release_0160/scratch/K` (the directory named in each finding).

The two grammar changes hold. I built a program at each edge I could find where Appendix A and the prose might decide differently, for `use` (§4.2) and for line breaks (§2.1), and found no disagreement. The findings are at the rules' other edges.

##### Defects

**K1. `ern build` fails with an internal error on an implementation that §8.4 admits.**
- Place: `report/language.md:1195` (§8.4).
- Quote: "A module or a function is written as Erlang writes an atom, bare or between single quotes".
- Wrong: `''` is an atom Erlang writes, so `"'':''/1"` is an implementation by the rule. The toolchain neither accepts nor refuses it.
- Shown (`t15c/f09.ern`): `foreign fn f(a : Int) : Int = "'':''/1"` gives `ern: internal error: exception error: {emitted_erlang_does_not_compile, [{[],[{{1,1},erl_lint,empty_module_name}]}]}`, status 70. `"lists:''/1"` builds.
- Fix: §8.4 gains "a module's name is not empty", and the checker refuses it as `malformed-implementation`.

**K2. `Fs.close` on an adapted address that names the caller: two sections give two answers, and the toolchain picks the one E.17 does not state.**
- Place: `report/library.md:714` and `:682` (E.17); `report/language.md:986` (§6.6).
- Quote: "Through such an address, `close` ends that process as it ends an open file, and answers `Unit` once the process has ended."
- Wrong: §6.6 gives the fault to "a function of the library that calls … an open file". E.17 says only `readAt` and `statOpen` reach the process "through a call", and that `close` "ends that process and waits for its end". By E.17's letter a `close` of the caller's own process ends the caller.
- Shown (`t5/main.ern`): `Fs.close(adapted(self(), Wrap))` gives `the process of Main.main:21 faulted: callee is the caller`, with the frame `Fs.close:330`.
- Fix: §6.6 says "that calls or closes", or E.17 states the fault for `close`.

**K3. Under a session's `use`, `:browse` and `:doc` print a name that the session refuses when typed.**
- Place: `report/shell.md:71` and `:246`, beside §11.2.6.
- Quote: "in the session's names"; "headed by the name as the session writes it".
- Wrong: under `use LibA.Deep` the session writes `Deep.two`. §11.2.6 says the `use`s apply "wherever the shell reads a name" and says nothing of what it prints.
- Shown (`t8/in2.txt`, `t8/in1.txt`): after `use LibA.Deep`, `:browse Deep` prints `LibA.Deep.two() : Int` and `type LibA.Deep.Key = Key(Int)`, and `:doc Deep.two` is headed `LibA.Deep.two`. The input `LibA.Deep.two()` then gives `[overqualified-name] … help: write Deep.two`.
- Fix: the shell prints these names by the session's `use`s, or §11.2.6 gains "the shell prints a name whole, whatever `use` the session holds".

**K4. The help of `use Prelude.Some` writes code that the compiler refuses.**
- Place: `report/toolchain.md:398` and `:551` (§11.5).
- Quote: "Code that a diagnostic writes … writes each name in its shortest resolving form where the error stands".
- Shown (`t20/u4.ern`, `t21/v1.ern`): `use Prelude.Some` has the help `` `Prelude.Some` names it without a `use` ``. In the same module `Prelude.Some(1)` gives `[overqualified-name] Prelude.Some is written only where the module hides the prelude's Some … help: write Some`.
- Fix: the help writes the plain name where the plain name is the prelude's.

**K5. A wait given 0 and the self-call fault have no stated order, and the two call families differ.**
- Place: `report/language.md:986` (§6.6); `report/library.md:232` (E.0 shape rule 8).
- Quote: "It faults before it sends anything"; "a wait given 0 has run out as it begins, answering `Left(Timeout)` before any other answer".
- Wrong: a fault is no answer, so neither sentence orders the two. A builder must guess.
- Shown (`t5/main.ern`, `t6/main.ern`):
  - `Fs.readAt(adapted(self(), Wrap), 0, 1, 0)` answers `Left(Io.Timeout)`;
  - the same call with 50 faults `callee is the caller`;
  - `Address.call(self(), f, 0)` faults `callee is the caller`.
- Fix: one sentence in §6.6 says that a library function given 0 answers `Left(Timeout)` first, and that `Address.call` does not.

##### Matters of clarity

**K6. §6.6 cites three appendices for a fault that none of them states.**
- Place: `report/language.md:986`.
- Quote: "(Appendix E.17, E.18, E.23)".
- Wrong: "callee is the caller" stands nowhere in `library.md`. §7.4 says a library function's cause stands "in its section", and E.0 shape rule 6 gives a function that faults an `Errors` section. Which functions of `Tcp` and `Os` "call" is left to the reader; K2 is the case where the guess goes wrong.
- Fix: each of E.17, E.18 and E.23 names its functions that fault so.

**K7. A callee that `Fs.close` ended is in none of `callForever`'s cases.**
- Place: `report/language.md:996` (§6.6); `runtime.md` §12.2.
- Quote: "with `Fault("callee returned without answering")` where its function returned with no fault standing".
- Wrong: the callee's function did not return. The same holds of its `Down`'s `Returned`; and a `restarting` process ended so is not restarted, which only "as it ends an open file" tells.
- Shown (`t14/main.ern`): `the process of Main.main:8 faulted: callee returned without answering, the callee Main.main:7`. `t13/main.ern`: `Down(…, reason = Returned, …)` for a `restarting` process, which was not run again.
- Fix: the bullet adds "or `Fs.close` ended it through an adapted address (Appendix E.17)".

**K8. `ern format` lays out an example by a reading that §11.2 no longer has.**
- Place: `report/toolchain.md:573` (§11.6) against `:203` (§11.2).
- Quote: "each Ernest example in it that parses as a module or as a function's body is laid out as one".
- Wrong: §11.2 now reads an example as "a module's `use`s and declarations followed by its body". The ordinary example, declarations and then a body, is neither of §11.6's two, and is left as written.
- Shown (`t10/fm.ern`, `ern format -`): the example `use LibA.Deep` / `fn twice(x : Int) : Int =   x * Deep.two()` / `let k   = 1` / `let z = twice( k );` / `z+1` comes back unchanged, while the module around it is laid out.
- Fix: §11.6 says "that §11.2 reads as an example", and the layout follows; or §11.6 says that an example with both parts is left as it is.

**K9. The answer of a peer that tells none: held or not?**
- Place: `report/library.md:1237` (E.27); `report/runtime.md:289` (§12.6).
- Quote: "holds a utilization's answer as it holds a telling, with the interval the answer carries"; "Where the peer tells, the answer carries the interval".
- Wrong: E.27 names three nodes that tell none: one whose program's processes have died, one between two runs of `ern test`, and an attached shell's. Only the last has "its answer is not held". For the other two the answer carries no interval, and nothing says whether it is held or whether `Peer.computeAnywhere` may draw the node.
- Not shown: it needs two nodes.
- Fix: "the answer of a node that tells none is not held".

**K10. The argument, 6.6: the member paragraph does not cover the module that a `use` names by the type's name.**
- Place: `docs/soundness.md:289`, the one paragraph that cites §4.2.
- Quote: "an unprefixed `compare` of the module of `T`'s name is not `T`'s".
- Wrong: §4.2 now adds a second module that the name `T` reaches: with `type SecretBox` beside `use Libsodium.SecretBox`, `SecretBox.compare(…)` is the target's function, and `fn SecretBox.+` is the type's member. The step still follows from §4.2 as it stands, but the paragraph does not make it.
- Shown (`t6/main.ern`), the rule holding:
  - with `use LibA.Deep`, `type Deep = Deep(Int) derives compare` and `fn Deep.negate`, `Deep.compare(1, 2)` prints `module's compare`;
  - `compare(Deep(1), Deep(2))` prints `Less`, and `-Deep(1)` prints `Main.Deep(1)`;
  - `fn Deep.-` in a module that has the `use` and no type `Deep` gives `[member-of-undeclared-type]`.
- Fix: the sentence adds "nor one of a module that a `use` names by `T`'s name".
- I found no other step of the argument that the changed rules break; what I compared is listed under "What I read".

**K11. A `use` twice in one input at the prompt.**
- Place: `report/shell.md:40`.
- Quote: "A later `use` of that last segment replaces the earlier `use`".
- Wrong: §4.2 makes two `use`s of one last segment an error, and "later" does not say "of a later input".
- Shown (`t8/in1.txt`): `use LibA.Deep use Other.Deep` in one input gives `[duplicate-use]`; on two inputs the second replaces the first.
- Fix: "A `use` of a later input".

**K12. §8.4: an operator as a function of another module than `erlang`.**
- Place: `report/language.md:1195`.
- Quote: "so may an operator that `erlang` exports, as the function: `erlang:+/2`".
- Wrong: whether `lists:+/2` is "written otherwise" is a guess.
- Shown (`t15`): `"lists:+/2"`, `"erlang:+/02"`, `"band:band/2"` and `"a@b:c@d/1"` build; `"erlang: +/2"`, `"m:f/1_0"` and `"Elixir.String:length/1"` give `[malformed-implementation]`.
- Fix: "may stand bare as the function, of any module".

**K13. The glossary's "namespace".**
- Place: `report/language.md:1750`.
- Quote: "the dotted prefix of a name; equal to the module's path".
- Wrong: under a `use` the prefix `SecretBox.` is not the module's path, and the new entry "target" has a namespace that is "a module's or a directory's".
- Fix: "what a dotted prefix names: a module's path or a directory's".

**K14. A private declaration's example that begins with `use` is refused with a message that is false of it.**
- Place: `report/toolchain.md:209`.
- Quote: "a `use` that the example writes, wherever it stands, is refused so".
- Wrong: the report gives the help and no message.
- Shown (`t9/ex.ern`): `Ex.b example 1: failed: 65:1: [unexpected-token] the name use cannot follow an expression; an example of a private declaration has its module's uses`. The `use` is the example's first token.
- Fix: the report states the message, and the toolchain says "a `use` stands in no example of a private declaration".

**K15. A doc block between `export` and `fn`.**
- Place: `report/language.md:100` (§2.2).
- Quote: "A doc block anywhere else documents nothing and is an error".
- Wrong: this place is refused by the parser under another code, which §2.2 does not tell.
- Shown (`t7`): `export` / `/// doc` / `fn g() = 2` gives `[unexpected-token] expected a declaration … instead of a doc block`, where every other misplaced block gives `[detached-doc-block]`.
- Fix: §2.2 names the place among its examples, or the parser gives it the one code.

##### Where the language made the work harder

Nothing to report. The programs were small. One was refused once, for `Process.run`'s discarded `Either`, and its help said what to write.

##### Kept for a reason that a later rule removed

- **`report/shell.md:191`, Enter on a final `.`.** "`Enter` runs what there is in two cases more: … or the input's last token is a `.`." The 0.15.0 text gave the reason, "which no further line makes a field's selection", which rested on the rule that the token after a `.` stands on the `.`'s line. §2.1 removed that rule and the reason was cut, but the behavior stays. Shown (`t8/in2.txt`): in line mode `q.` then `x` gives `expected a field's name instead of the end of input` and then `unknown name x`, while `1 +` then `2` gives `3 : Int`, and a module takes `p.` / `x` as one selection (`t11/a10.ern` builds). A final `.` is now an input the parser cannot finish, as `1 +` is.
- **`report/toolchain.md:573`, "parses as a module or as a function's body"** (K8): the two shapes of the reading that §11.2 replaced.
- **`report/language.md:1750`, the gloss of "namespace"** (K13): written when a prefix could only be a module's path.

##### What I read, and what I did not

Read:
- `diffs/report.diff` whole, with `listings/unchecked.txt`, `listings/edits.txt` and `diffs/report_sections.txt`.
- `language.md` whole sections: §1 to §2.6, §4 to §4.2, §4.8, §4.9, §5.6, §5.7, §6.5, §6.6, §7 and Appendix A.
- `library.md` whole sections: E.0 and E.17.
- `toolchain.md`: §11.2's part on `ern test` and doc examples, and §11.5's part on how names are printed.
- `docs/soundness.md`: sections 1 to 3 and 5 whole, 6.5 to 6.7, and section 7's paragraphs on code standing while it runs. In them I compared against the changed rules every paragraph that cites §4.2, §4.8, §4.9, §5.6 or §6.6.

Read only at the changed sentences and their neighbors, not whole:
- `language.md` §8.4, §8.7, §6.9 and Appendix F.
- `library.md` E.1, E.18, E.23, E.27 and G.6.
- `runtime.md` §12.2, §12.3, §12.5, §12.6 and the head of Appendix H.
- `shell.md` §11.2.2 to §11.2.10 and §11.2.16.
- `toolchain.md` §11, §11.1, §11.3, §11.4, §11.6 and §11.9.

Not read:
- The rest of the report: §3, §5 but for §5.6 and §5.7, §6.1 to §6.4, §6.7 to §6.10, §8.1 to §8.3, §8.5, §8.6, §9, §10, and Appendices B, C, D, G but for G.6, and I.
- `docs/soundness.md` section 4, 6.1 to 6.4, 6.8 to 6.10, and most of section 7. Its paragraphs that cite §8.4 and §8.7 I searched by word for what the diff's two sentences touch and found nothing, but did not read them whole.

Not shown by a run:
- K9.
- §11.9's and §11.2's new rules on which directory holds an application; I read them once and did not test them.
- The recompilation rule for a `use`'s target (§11.1).

Clean-up: nothing is left running, the scratch directory is 1.1 MB, and the clone is unchanged.

### N: the newcomer (Fable high)

#### Reader N, the newcomer: Ernest 0.16.0 at `4c0a1070`

Paths: `CLONE` = `/home/jocke/.claude/jobs/40c5f19a/tmp/rc`, `SCRATCH` = `/home/jocke/.claude/projects/-home-jocke-src-ernest/probes/release_0160/scratch/N`. Every command below was run by me with `CLONE/bin/ern` (it prints `0.16.0-dev`).

##### Defects

**N1. The help of `[arrow-result-type]` is a fixed example that reads as the fix.**
- Place: the compiler's message, met at the shell.
- Quote: `= help: write `fn(x) : Int = x + 1``
- Wrong: the same help comes whatever the code is. I wrote a lambda with `->`, the FAQ's own question, and read the help as "add `: Int`".
- Shown (`SCRATCH/ex/in5.txt`): `fn w(list) = List.map(list, fn(x) -> String.toUpper(x))` printed `[arrow-result-type] a function's result type follows `:` and its body `=`, not `->`` and `= help: write `fn(x) : Int = x + 1``. `fn v(x) -> x` and `fn u(x : Int) -> Int = x` got the same help.
- Fix: write the help from the code (`fn(x) = String.toUpper(x)`), or say `as in`.

**N2. `ern test dir` runs a module twice, silently, in a tree that a node refuses.**
- Place: `ern test`; guide §7.1, language.md:2159, "runs the tests of every module compiled under it".
- Wrong: after both `ern build --build-root build .` and `ern build .`, `ern test .` runs every module twice under one heading, with no path and no word of the duplicate. Not checked against the report, which I do not read.
- Shown (`SCRATCH/ex/copy`): `ern test .` printed the headings `Board`, `Board`, `League`, `Main`, … and `46 cases, 0 failed` for a program of 23 cases. In the same directory `ern run --config-dir ../../cfg main.erc` printed `ern run: build/board.erc holds Board, not Build.Board; remove it, or keep a build root outside the program's root`.
- Fix: have `ern test dir` refuse it, or name the second file, as the node does.

**N3. The README installs 0.15.0 as "the newest release".**
- Place: `CLONE/README.md:104-111`.
- Quote: "To install the newest release, 0.15.0", with `ern-0.15.0.tar.gz` in four commands.
- Wrong: the same page's banner (line 40) says `Ernest 0.16.0`, and the guide teaches `use` and `//!`, which the common brief says are this release's forms. A newcomer who follows the page installs 0.15.0 and then reads a guide for 0.16.0. If the bump is a release step, drop this.
- Fix: bump the block to 0.16.0 in the release commit.

**N4. The answer to exercise §5.7(b) misses what a run shows every time.**
- Place: language.md:3754 (§12); the exercise is at 1652.
- Quote: "Without the second, job 1 may print `job 1: 1` or that the worker died … A run seldom shows it".
- Wrong: without the clause that reads the `Down`'s reason, the `Returned` of job 1 is still in the mailbox when job 2 waits, so job 2 is misreported on every run. The answer speaks of job 1 alone.
- Shown (`SCRATCH/ex/ex5b.ern`, clauses `Result(value)` and `Ended(down)`): three runs of three printed `job 1: 1` then `job 2: the worker ended, Returned`.
- Fix: add "and job 2's wait takes job 1's `Down`, on nearly every run".

##### Matters of clarity

**N5. The README argues from what Erlang lacks before it says what Ernest does.**
- `README.md:13`: "It exists for two things Erlang does not quite give:". Line 16: "A module is not limited to two versions … where Erlang kills the processes still running the oldest version." A reader from another language does not know which two versions.
- `README.md:55`: "A Gleam `Subject` lets the same mistake through". It is the page's one comparison in depth, and it put me off, since I know no Gleam.
- Also: "two things" (13), then "Mailboxes have types as well" (18), then six claims (71-76). I could not tell whether Ernest adds two, three or six things.
- Fix: open each bullet on what Ernest does, with Erlang after it.

**N6. The README's session relies on words it never explains.**
- `README.md:43-51`: `let far <- Peer.spawn(...)`, "returns the address in a `Right`", `Some(5) : Option(Int)`.
- `<-` is explained only as "binds the address", `Right` not at all, and nothing says what `far` is if `foo` is not there or why the answer is a `Some`. `:load Counter` answers `compiled from counter.ern`, and the page never says the block above is that file.
- Fix: one sentence: "a `Left` with the reason if `foo` cannot be reached, and `None` if no answer comes in time".

**N7. "Where to begin" does not say which to read first.** `README.md:82-87` lists six entries; only guide §1.4 says the tour "gives the whole picture in an evening". Fix: "Read the tour first, then the guide."

**N8. Other claims that open on another system.**
- `guide/why.md:315`, the first words of *A restart keeps the address*: "In OTP, a supervisor starts a new process in place of one that crashed". Ernest comes in the second paragraph.
- `why.md:73`: "Erlang keeps two versions of a module. A third loads only once the oldest is purged" stands before "Ernest keeps each version".
- `why.md:191`: "Run as Erlang sets it up, the distribution assumes a trusted network" stands before "What is Ernest's is who connects".
- `language.md:3713`: "There is no `hibernate`." says only what is missing.
- Fix: turn each round, and give `hibernate` its half sentence or drop it.

**N9. Words and code relied on before the text says what they are** (language.md unless noted).
- 124: `:type Io.debug`, a shell command, one section before the shell (§1.2).
- 157: "in an attached shell" is defined at 3441.
- 584: "names a toolchain library with no flag". The flag, `--load-path`, comes in §9.1.
- 769: "settles as `Never`" is defined at 863 and 1883.
- 855: "a printed type puts no other mark on `m`". The mark `+` comes at 938.
- 908: `--config-dir`, first explained at 2551.
- 965: "callee", defined one paragraph later at 967.
- 420: `Foreign.Term`; 1422: "a foreign process's answer"; 1424: "Foreign code". The guide defines foreign code only in §8.5.
- 1541: `Process.current()`, its only appearance, never introduced.
- 1887: "as a `gen_server` listens in its `init`", though line 11 says nothing needs reading first.
- 1996: `Code.load`, from §8.4.
- `why.md:11`: "no cookie, port mapper or mesh", explained at 191.
- Fix: a pointer or three words at each.

**N10. Places I was lost.**
- 713: "A lambda that a `let` binds is typed at its `let`, before the call that holds the `let` is typed." I understood it only by running it (`SCRATCH/ex/in6.txt`): `List.map([1, 2], fn(size) = { let add = fn(n) = n + size; add(1) })` is refused with `[undetermined-type] the operand type of `+` is not determined`, and `fn(n : Int)` answers `[2, 3]`. Fix: show that refusal.
- 851-863: three dense paragraphs in the first section on processes. The third bullet at 861 took three readings. Fix: move them behind §4.2.
- 1541-1545: "In the function, `self()`, `Process.current()` and `monitor` belong to one process, which also owns what the function opens". I could not tell what a program does with this. Fix: point to the report.
- 2553: "A build root beneath the program's root, such as §7.1's `build/`, holds `.erc` files of this kind, so the example runs from a new directory." I read it as "§7.1's layout does not run as a node". It does: `ern run --config-dir ../cfg build/main.erc 30` ran my program whole. The refusal comes only for an `.erc` at the root with `build/` beneath (N2). Fix: say so.

**N11. Counts and ordinals without what they count.**
- 3730: "the five principles of report §0". The guide names one (line 93), the FAQ another (`faq.md:69`), and nothing I was given lists the five.
- 584: "Admission rule 2 of report Appendix E.0"; 1547: "shape rule 8"; 2103: "shape rule 6".
- `faq.md:119`: "Three things then hold of every program". They are spread over three paragraphs, and the first holds two statements.
- `why.md:362`: "three forms answer". Why's three are a requirement, an operations record and an abstract type; the guide's "three forms" (2245-2251) are a requirement, an operations record and a record of closures.
- Fix: name the five in §11, set the FAQ's three apart, and make the two lists of three agree.

**N12. An `Address` where a `Process` is wanted gets no help.**
- Shown (`SCRATCH/ex/m/m3.ern`): `monitor(asker, Ended)` and `kill(asker)` printed `expected Process, found Address(a)` with no help line. A `Char` for a `String` gets `write `Char.toString(...)`` and an `Int` under `<>` gets `write `Int.toString(n)``.
- Fix: `= help: write `Process.fromAddress(asker)``.

**N13. Smaller messages.**
- `xs[0]` prints `[unexpected-token] expected end of input instead of `[`` with no help, where `total = total + 1` has one. Fix: name `List.get(xs, 0)`.
- `[reserved-word] `after` is a reserved word, and names nothing` has no help. The fix was obvious.
- `ern run --config-dir cfg dead.erc`, why.md's deadlock program run as a node, prints nothing and waits; my `timeout` ended it after 20 seconds. That is as language.md:1430 says, but nothing at the terminal says a node looks for no deadlock.

**N14. `ern doc`, `:doc` and `:browse` write `_` for a destructured parameter, the form the guide teaches.**
- Place: language.md:2171-2180 and `why.md:462-466` write `export fn push(Stack(items), item)`.
- Shown (`SCRATCH/ex/doc/stack.ern`): `ern doc stack.ern` printed `Stack.push(_ : Stack(a), item : a) : Stack(a)`, and `Stack.size(stack : Stack(a)) : Int` once I wrote `Stack(items) as stack`. My own `:doc Board.place` read `Board.place(_ : Board.Board, cell : Int, mark : Board.Mark)`.
- Fix: one sentence in §7.2 that `as` names the parameter for the documentation.

**N15. `List.tryMap` takes an `Either` step only, and line 565 reads as if it took either chain.**
- Quote: "A block is an `Option` chain or an `Either` chain, never both. `List.tryMap(xs, f)` … stop at the first `Left`."
- Shown (`SCRATCH/ex/in1.txt`): `List.tryMap(["1","x"], String.toInt)` printed `expected (String) -> Either(e, b), found (String) -> Option(Int)`.
- Fix: add "for an `Option` step, `Either.fromOption` first".

**N16. The guide's shape, from `lengths.txt`.** §8 is 10473 of 41668 words, a quarter, and my program needed none of it. §8.2 alone is 3269 and §9.6 is 1979. Four sections are a pointer and little else: §11 (37 words), §9.4 (37), §1.4 (51), §9.5 (70). Fix: mark §8.2 from *A loss* on, §8.4 and §9.6 as reference.

**N17. What I wanted and did not find in the guide.**
- How to tell a slow callee from one that ended (N18).
- How to name a process, or keep an expected fault off standard error (N21).
- How to show an abstract value at the prompt (N22).
- Whether tests can live outside the module they test.
- `Either.mapLeft`, which `:browse Either` showed me after I had written a `match` for it.
- `List.sum`, `List.head` and `List.indexOf`. The `unknown-name` help, `:browse List lists List's names`, was good.

##### Where the language made the program harder

**N18. `Address.call` answers `None` for a slow callee and a faulted one alike.** My referee must tell them apart. That took a helper process with `Address.callForever`, `spawnMonitored`, a private type `Moved(turn, cell) | AskerEnded(turn, down)`, a turn number in both, two guards and a clause for stale `Down`s (`SCRATCH/tictac/referee.ern:36-97`). I expected the call to say which, as `Process.run` answers `Either(Reason, a)`.

**N19. A `Down` has no order with the dead process's last message.** The wait in `awaited` needs `AskerEnded() -> awaited(...)` to skip a `Returned` of this turn or an earlier one. I got it right only because exercise §5.7(b) had bitten me first.

**N20. Nothing says in step whether a `Supervisor` still stands.** My first league monitored the group and looked with `receive { GroupEnded(_) -> … | after 0 -> … }` between rounds. It compiles and is wrong.
- Shown (`SCRATCH/ex/poll/poll.ern`, three crashers, limit 1): eight runs printed `abandoned before round 3` five times and `played every round` three times.
- I put a `Ready(Reply(Unit))` request into the players' protocol and call the faulted player; that passed 7 runs of 7.

**N21. A fault line names a spawn site, and a program cannot name a process or mark a fault as expected.** Six players spawned in one `List.map` all read `the process of League.play:18 faulted, restarted`. Each crash my program handles still writes two fault lines with their traces to standard error, the player's and the asker's.

**N22. An abstract value shows as `<abstract>`.** `Board.place(Board.empty, 4, Board.X)` answers `Right(<abstract>) : Either(Board.Refusal, Board.Board)` at the prompt, so I looked at boards only through my own `Board.render`.

**N23. Another module's constructors are qualified at every site, in patterns too.** `Referee.Win(=loser, how = Referee.Forfeit(Referee.Crashed(_)))` (`league.ern:52`). `use` shortens a path and brings no constructor in.

**N24. A hole takes a name only.** `"round \{index + 1}"` is refused with `[malformed-hole]`, and `\{reason}` with `[hole-type]`; each cost a `let`. Both helps gave the fix.

**N25. "Any" is spelled two ways.** `Some(_)` for a positional field, `Dice()` for named ones; `Dice(_)` is refused (mistake 2 below).

**N26. The one layout drifts right.** `ern format` turned my 631 lines into 767. A block lambda that is not the last argument hangs from the open parenthesis: the body of `spawnMonitored(fn() = { … }, …)` starts at column 35 (`referee.ern:53-60`), and a `Test.Case` with a long name puts its body at column 18.

**N27. A callback's own parameter does not type a lambda bound inside it** (N10, line 713). I did not meet it in the program; I had annotated `let line = fn(name : String, cells : List(String))` from habit.

##### Names I could not have predicted

| Name | Expected | Why |
|---|---|---|
| `adapted(target, convert)` | `Address.adapt` | a participle, bare in the prelude while `Address.call` stands under `Address` |
| `restarting(limit, f)` | `Process.restart` or `restartable` | a participle beside the verbs `spawn`, `send`, `kill` |
| `Peer.compute(name, f, ms)` | `Peer.run` | `Process.run(f)` is the same operation on this node |
| `Random.nextInt(seed, bound)` | `Random.int` | "next" reads as a generator with state, and the seed is threaded by hand |
| `List.findIndex` | `List.indexOf(list, element)` | `String.indexOf` exists |
| `Io.errorText` | `Io.errorToString` | every other text of a value is a `toString` |
| `Clock.toString(time : Int)` | `Clock.format` | its argument is an `Int` |
| `Test.reaches` | `Test.eventually` | |
| `Supervisor.group`, `Supervisor.child` | `Supervisor.start`, `Supervisor.startChild` | nouns for functions that answer a function to spawn |
| `String.fromUtf8Piece` | `fromUtf8Partial` | |
| `String.padStart(text, count, pad : String)` | a `Char` pad | the type, not the word |

##### Kept for an earlier reason: candidates, none verified, since I read no history

- Guide §11 *The design*, 37 words: one pointer to report §0 and Why Ernest, which lines 33, 93 and 3774 give already.
- Guide §9.5 and §9.4: stubs that point to the deployment guide and the Emacs README.
- `why.md:456-467`, `stack.ern`: a shortened copy of language.md:2165-2182; Why's has no `pop`. *Little else* tells requirements and `Operations(..Set)` a second time, and `faq.md:91` a third.
- language.md:3256 says a copy of `src/libs/ets` "with shorter documentation" stands in report Appendix D.
- language.md:3495 and 3555: the example manifests say `"ernest": "0.11.0"`, an old floor in a guide for 0.16.0.

##### Mistakes I made as I wrote, each with its message

1. `Crasher(after : Int)`: `bot.ern:13:13: [reserved-word] `after` is a reserved word, and names nothing`. No help; the fix was obvious.
2. `| Dice(_) ->` on a constructor of named fields: `[named-fields] Dice has named fields`, `= help: write `Dice()` to match any Dice`. The help was the fix.
3. `String.padEnd(name, width, ' ')`: `[type-mismatch] the argument does not fit String.padEnd: expected String, found Char`, with the signature and `= help: write `Char.toString(...)``. The signature told me; the direct fix is `" "`.
4. A doc example whose expected value I guessed wrong: `Schedule.rounds example 1: failed: expected […], got […], differing at character 26`. Clear.
5. A test named "X takes the top row" for a game X wins by a diagonal. Nothing catches that.
6. The polling design of N20: no message, wrong three runs of eight.
7. The node run of a deadlocking program (N13): no message, a hang.

Everything else compiled at the first build: `referee.ern`, `league.ern` and `main.ern` whole.

##### The program

- Path: `SCRATCH/tictac`; as first written, in `SCRATCH/before_format`.
- 767 lines after `ern format` (631 as written), in seven modules: `Board` 116, `Bot` 91, `Schedule` 70, `Referee` 137, `Standings` 127, `League` 114, `Main` 112.
- What it does: a round robin of six tic-tac-toe players, each a process under one `Supervisor`. Each round's games run at once under `Process.runEach`, a referee to a game, and a table process ranks the verdicts. A slow player forfeits by the deadline and a cheat by `Board.place`'s refusal.
- The fault met on purpose: the crasher's `fault("the crasher lost its nerve")`. It forfeits the game with its cause, is restarted in place and plays on. A test drives three crashers past a limit of one restart and gets `Left("p0 did not come back from its fault")`.
- Built: `ern build --build-root build .` exits 0, and `ern format --check .` exits 0.
- Tests: `ern test build` printed `23 cases, 0 failed` (21 tests, 2 doc examples), exit 0. The league's and the referee's tests passed 7 runs of 7.
- Ran: `ern run build/main.erc` printed five rounds and the table (careful 15, dice 12, first 9, crasher 6, cheat 3, sleepy 0), exit 0, in 0.7 s. A bad argument exits 2 with the usage, an unwritable file exits 1 with `the table was not kept: no such file or directory`, and it ran as a node with `--config-dir` too.

##### What I read and what I did not

Read whole: `CLONE/README.md`, `CLONE/guide/language.md` (all 3774 lines), `CLONE/guide/why.md`, `CLONE/guide/faq.md`, `listings/lengths.txt` and `listings/terms.txt`.

Exercises: I ran §1.5, §2.11, §3.6, §4.8(c) and §5.7(b) and checked each against §12. §6.7, §7.4 and §8.10 I answered by reading. I also ran why.md's `dead.ern` and the README's `other.ern`; both print what the pages show.

From `ern` I used its messages, `:browse` (List, Random, Map, Supervisor, Test, Clock, Option, Process, Prelude, Io, Either, String, Int), `:doc`, `:type`, `:help`, `:processes` and `ern doc`.

Not read: the report, the log, the plan, any proposal, the tour, the deployment and style guides, `examples/`, the toolchain's and the library's sources, the diffs, and any other reader's brief, list or directory. I ran no `make` target and no git command, and wrote only under `SCRATCH`. No process of mine is left running; one node run was ended by my own `timeout` after 20 seconds.

### L: the Erlang programmer (Fable high)

#### Reader L, the Erlang programmer: Ernest 0.16.0 at 4c0a1070

Everything the pages print came back the same at my terminal, apart from the differences the pages announce (keys, addresses, scheduler counts, line order). The findings are two defects in the documents' consistency, two in error texts, and a list of places where a hurried Erlang reader trips or is left with a question.

##### Defects

**L1. The tour names two claims that *Why Ernest* no longer has, and does not name the new one where it shows it.**
- Place: `tour/README.md:335`, `:525`, and chapter 4 (`:256`, `:268`); the promise is at `:19`.
- Quotes: "That is *Why Ernest*'s claim *Abstract types and requirements*." and "That is *Why Ernest*'s claim *Foreign code is checked, not trusted*."
- Wrong: `guide/why.md:9-14` now lists six claims, and neither name is among them. Chapter 4 shows a restart that keeps the address and names no claim, though `:19` says "the tour names the claim of *Why Ernest* it meets".
- Shown: `/usr/bin/grep -rn "Foreign code is checked\|Abstract types and requirements" README.md guide tour` hits only `tour/README.md:335` and `:525`. `grep -o "claim \*[^*]*\*" tour/README.md` lists no *A restart keeps the address*.
- Fix: `:335` names *Little else*, `:525` names *The mailbox in the function's type*, and chapter 4 names *A restart keeps the address*.

**L2. At the prompt, a destructuring `let` with any syntax error after its pattern is reported at the pattern, with a message that is untrue there.**
- Place: the shell; the guide teaches the form at the prompt in `guide/language.md:393` and `:508`.
- Shown, each typed at `ern shell`:
  - `let #(x, y) = #(1 2)` gives `input 28:1:5: [unexpected-token] expected a name instead of` `` `#(` ``, caret under `#(`.
  - `let #(x, y) = {1, 2}` (Erlang's tuple on the right) gives the same line.
  - `let [h, t] = [1 2]` gives ``expected a name instead of `[` ``.
  - `let [h|t] = [1, 2]` gives ``expected a name instead of `[` `` with no help, while `match [1, 2] { [h|t] -> h | [] -> 0 }` and `fn head([h|t]) = h` both give ``help: a list's head and tail are written `h :: ...` ``.
  - Control: `let #(x, y) = #(1, 2)` binds `x` and `y`. `let x = #(1 2)` is placed rightly at `1:13`. In a block inside a file, the same mistakes are placed rightly (`letpat2.ern:2:23: the integer 2 cannot follow an expression`).
- Wrong: the place and the words. A `#(` or `[` pattern is a form there, and the mistake is on the right-hand side.
- Fix: where the pattern parses, report the error the statement form met.

**L3. A list comprehension gets a help that advises the wrong fix.**
- Place: the shell and the compiler's help; `guide/language.md:3710` says there are no comprehensions.
- Shown: `[x * 2 || x <- [1, 2]]` gives ``input 5:1:13: [unexpected-token] expected `,` or `]` instead of `<-` `` with ``help: `<-` is one token; write `a < -1` to compare with a negative number``.
- Wrong: every other Erlang form I typed got help that names Ernest's form; this one names an unrelated fix.
- Fix: after `||` inside a list, the help names `List.map` and `List.filter`.

**L4. The README installs 0.15.0 while its sessions say 0.16.0.**
- Place: `README.md:104-111` against `README.md:40`; `VERSION` holds `0.16.0`.
- Quote: "To install the newest release, 0.15.0".
- Wrong only if the release step does not rewrite these lines; I could not tell from what I read.
- Fix: the release's commit moves the eight lines to 0.16.0.

##### Clarity

**L5. The FAQ's argument about back pressure rests on a reply arriving in the caller's mailbox, which the same page and the guide deny.**
- Place: `guide/faq.md:47` against `guide/faq.md:69` and `guide/language.md:965`.
- Quotes: "a caller whose mailbox is full would hold back the process that sends the reply the caller waits on"; against "a call, which waits on its reply and not on the caller's mailbox" and "A late answer never reaches the caller's mailbox".
- I did not believe the first sentence after reading the other two. Not shown by a run.
- Fix: say where the reply waits on the host, or give another reason.

**L6. The README shows as certain an answer the tour says is not promised.**
- Place: `README.md:46-48` against `tour/README.md:149`.
- Quote (tour): "One thing on the page is not promised: that the `Inc` reaches `foo`'s counter before the `Get`."
- The README's `send(far, Counter.Inc(5))` then `Some(5)` is the same session with no such word. It printed `Some(5)` in my run.
- Fix: one clause in `README.md:51`, or a pointer to the tour's caveat.

**L7. *A restart keeps the address* leaves a cost out that the two guides state.**
- Place: `guide/why.md:356` against `guide/deployment.md:205` and `guide/language.md:2968`.
- Quote (deployment): "While `b` is silent, the restarting service is down".
- The claim says the address holds "on another node too"; its cost paragraph names the lost state and the unheard restart, not that a silent peer which monitors or calls the process holds the restart for 45 to 75 seconds or more.
- Fix: one sentence in the cost paragraph, pointing to deployment §2.3.

**L8. *Why Ernest* prices a spawn and a monitor and nothing else.**
- Place: `guide/why.md:309`.
- Quote: "a counted spawn took 3.4 microseconds where the host's took 0.8".
- My first question after that line: what do a `send`, an `Address.call` and a foreign call's check cost against `!` and `gen_server:call`, and how long does the first spawn of new code take on a peer that must compile it (`README.md:51`: "`foo` compiled `count` and its type before the process started")? No page I read answers.
- Fix: the figures `make bench` already has, or a sentence that says there are none.

**L9. The tour does not say why the fix is a new function beside the old.**
- Place: `tour/README.md:548`, `:642`.
- Quote: "The new loop, written beside the old one".
- An Erlang reader fixes `count` and expects the next qualified call to take it. `:642` says a fix in `count` would still be found by `Code.running(count)`, which makes the new name look unnecessary; the reason (moved and unmoved counters could not be told apart) is left to guess. Not run.
- Fix: one sentence at `:548`.

**L10. A taken port leaves the tour's reader with three hand edits, and one message gives no fix.**
- Place: `tour/README.md:88-101`. Another reader held 8655 and 8656.
- Shown:
  - `ern run --config-dir foo` gives `ern run: the node did not start: its listen address 127.0.0.1:8655 is in use`, status 1. Clear.
  - `ern config --config-dir foo --listen 127.0.0.1:4731` gives `ern config: --listen is not taken for a directory that exists: ern config changes nothing in foo; edit listen in foo/ernest.conf`. Tells the fix.
  - `ern config --config-dir a --peer-dir foo` then gives `ern config: a/ernest.conf: a peer is named "foo" already`. Does not say to edit `network-address` in `a/ernest.conf`.
- Fix: the third message names the field to edit, or the tour says to choose free ports before the seven commands.

**L11. A forgotten `services` entry reads the same as no configuration at all.**
- Place: `guide/language.md:2783` and `:2788`.
- Shown: with both directories made and no `"counter": ["store"]` in `desk/ernest.conf`, `ern run --config-dir desk desk.erc` prints `no store: not listed`, the line `:2783` shows for a run with no `--config-dir`.
- Fix: a sentence at `:2788` that a find of an unlisted service answers `Io.NotListed` too.

**L12. The guide's terminals leave out the `Terminated` line a stopped node's terminal shows.**
- Place: `guide/language.md:2900-2914` ("The store's terminal shows its two runs") and `:2595`; the tour explains the line at `tour/README.md:661`.
- Shown: after `ern stop --config-dir store` the store's terminal ended with `the subscriber Store.counter:6 answered`, then `Terminated`, status 143. `grep -n Terminated guide/language.md guide/deployment.md` finds nothing.
- Fix: the tour's sentence, once, in §8.1.

**L13. "the process" has two referents in one paragraph.**
- Place: `guide/language.md:1579`.
- Quote: "gives the reading to a process of its own. The reader hands each line ... to an address it was given, and the process answers once it has taken the line".
- Fix: "and that address's process answers".

**L14. A line says `restarted` of a child that runs nothing more.**
- Place: `guide/language.md:2002`.
- Quote: "The fault that made the supervisor give up is reported `faulted, restarted` as the others are. Yet the child that faulted runs nothing more".
- I did not believe it until I ran `pair.ern` with `restarts = 1` and two faults: the second fault printed `the process of Pair.visits:7 faulted, restarted: a negative amount`, then `the process of Pair.group:5 faulted: supervisor restart limit reached`, and the next calls answered `None None`. The guide is right; the line misleads an operator.
- Fix: the user's to decide, since it is an error's text; the guide's sentence is accurate.

**L15. A clause I could not parse.**
- Place: `guide/deployment.md:123`.
- Quote: "the host's warning of a module whose `on_load` function failed, written again only where it says something new".
- Written again after what, and new against what, is not said.
- Fix: say when the warning repeats.

**L16. A refusal whose last clause reads as a fact, not a move.**
- Place: `guide/language.md:3642`.
- Quote: "the entry for leaf says 1.2.0, and lib/leaf holds 1.3.0; the entry says 1.3.0 to build the link". Printed so in my run.
- Fix: "change the entry to 1.3.0 to build the link".

**L17. §10, *From Erlang*, misses three things I looked for, and states one loss without a reason.**
- Place: `guide/language.md:3681-3726`.
- Missing: `erlang:send_after` (it is `Clock.alarm`, §5.5; `grep -c send_after` gives 0), the map forms `#{k => v}` and `maps:get` (the table has tuples, lists, binaries and records), and `gen_statem`.
- `:3715`: "A `Down` may come before or after the last message of the process that ended, while Erlang's `'DOWN'` comes after that message." It is the one place Ernest promises less than the host, and no page I read says why.
- Fix: two table rows, and a pointer from `:3715` to the reason.

**L18. Erlang habits, and whether the help told the fix.**

| Typed | Got | Told the fix |
|---|---|---|
| `counter ! Counter.Inc(5)` | ``help: a send is written `send(address, message)` `` | yes |
| `Counter:count(0).` | ``a module's function is written with `.`, as `List.map` `` | yes |
| `send(counter, {inc, 5})` | ``a tuple is written `#(a, b)` `` | half: no word on constructors for atoms |
| `send(...)).` | ``nothing ends with `.` `` | yes |
| `spawn(fun() -> ... end)` | ``a lambda is written `fn(x) = x + 1` `` | yes |
| `spawn(Counter.count(0))` | ``write `spawn(fn() = Counter.count(0))` `` | yes |
| `spawn(Counter.count, [0])` | `spawn takes 1 argument, not 2` | no |
| `X = 5` | ``there is no assignment: `let` binds a name`` | yes |
| `let Total = 5` | ``a value's name begins with a lowercase letter, `total` `` | yes |
| `case 1 of ...`, `fn(x) -> ...`, `"a" ++ "b"`, `io:format(...)`, `#{"a" => 1}`, `try ... catch`, `import Shop.Order`, `String.length(s)` | each a help naming Ernest's form | yes |
| `kill(Counter.start())`, `monitor(address, ...)` | `expected Process, found Address(Counter.ClientMsg)` | no: `Process.fromAddress` is not named |
| `Order.parse(...)` with no `use` | `no module Order under the source root or on the load path` | no: `Shop.Order` stands there |
| `use Shop.Order as O` | ``expected a `use` or a declaration ... instead of the reserved word `as` `` | no |
| `spawn_link(...)`, `ok` | `unknown name` | no |
| `:laod Counter` | `no command :laod; :help lists them` | yes |

Fix: help lines for `kill` and `monitor` given an address, and for a qualified name whose module stands deeper.

**L19. Where the proportions lost me.** By `lengths.txt`, *Little else* is 1010 words and *A restart keeps the address* 331. The claim that answers OTP most directly gets one program; the longest stretch of the page is requirements, operations records and abstract types. The FAQ opens with Gleam and Unison (660 words) before `gen_server`. Fix: none proposed; this is where I stopped reading closely.

**L20. A paragraph met too early.** `guide/language.md:2553` ("A node started with `--config-dir` reads every module of its load path as it starts ...") stands before the reader has started a node, and made me doubt that a bare node is bare. I tested it (see *What convinced me*). Fix: move it after the first run of §8.1.

##### Where the language made the work harder

**L21. A destructuring `let` is a form at the prompt and in a block, and not at a module's top level.** `let #(x, y) = #(1, 2)` as the first line of `toplet.ern` gives ``toplet.ern:1:5: [unexpected-token] expected a name instead of `#(` ``, with no help; §2.2 does not say a top-level `let` binds one name only. I wrote little Ernest otherwise (a `main` around §5.5's chat, a probe module, variants of §7.1 and §8.6), and met nothing else.

##### Kept for a reason an earlier milestone had

**L22.** The tour's two claim names (L1) are the seven-claim page's, kept because no check reads a claim's name.

**L23.** `guide/why.md:158-167` is the removed claim *Foreign code is checked, not trusted*, now five paragraphs under *The mailbox in the function's type*, whose bullet at `:10` says nothing of foreign code. The abstract type at `:454-485` is the removed *Abstract types and requirements*, under *Little else*, whose bullet at `:14` names requirements only. A reader sent by the tour finds neither by the list.

##### The reading, as that programmer

**Where I would close the page.**
- README: at `:78`, "A plain Erlang node cannot be a peer", with `why.md:16`, "An Ernest program is not an OTP application". A shop with a running OTP system has no way in.
- *Why Ernest*: at *Little else* (L19).
- Tour: nearly at `:373`, the paragraph on which version number a shared type takes; I finished.
- Guide §8.4 and deployment §6.3: "no `restarting` around the process". Code replacement excludes every supervised process, which is every process I would want it for.
- Guide §8.8: a socket is only pulled, so a connection that also takes messages costs a reader process and a call a line.

**First question each document left open.**
- README: what it costs against plain Erlang (L8).
- *Why Ernest*: the cost of a send and a call, and of the first spawn of new code.
- Tour: why the fix is a new name (L9).
- FAQ: `gen_statem`, and what an operator has when the host dies, since `deployment.md:53` says "The host writes no crash dump".
- Guide: why a `Down` has no order with the dead process's messages (L17).

**What Erlang cannot do.**
- A spawn on a node that holds none of the code, the definitions sent by hash.
- Any number of versions of a module side by side, with no purge.
- A function refused in a process of another mailbox, at compile time.
- A foreign return checked at the crossing.
- A fault with a trace when the whole program waits, under `ern run` and `ern test`.
- A protocol refused across a reload's versions, with the reason.

**What only restates what I have.**
- Selective receive, `after`, monitors, state in arguments, order per sender, unbounded mailboxes.
- The 45 to 75 seconds, which is the net tick; the 1 MB at which a send waits, which is the distribution buffer; atoms and module names never given back.
- `Peer.compute`, which is `erpc:call`.
- TLS distribution with no port mapper and no mesh: each is an option of the host, and the page says so ("What is Ernest's is who connects, and when").
- `restarting`: a loop in a `try` keeps a pid too; what is new is the emptied mailbox, the canceled monitors and the ended calls.

**Sentences I suspected of a trick.**
- `README.md:46-48`, the order (L6).
- "they hold none of the counter's code" (`tour/README.md:128`), since `foo` starts in the program's directory. Tested; it holds.
- The deadlock programs have no timer, socket or listener; the page says a node with `--config-dir` finds none, so the claim never holds on a deployed node. Stated plainly at `why.md:307-309`.
- `guide/language.md:3080`, "The call to `Get` before `Code.running` makes sure the counter is there": a demo arranged to work, and confessed.
- The move in chapter 8 works because chapter 6 built the door before the bug was known, and chapter 5's counter had to be killed. The tour says so.

**What convinced me.**
- The bare node is bare. I built a module with `export let stamp : Int = Clock.monotonic()`, started `foo` in that very directory, and `Peer.compute("foo", fn() = Probe.read(), 5000)` answered `Left(Io.NotLoaded("the binding Probe.stamp has no value here"))`.
- No `epmd` ran: `pgrep -u jocke -a epmd` printed nothing with three nodes up.
- My Erlang helper returning `{ok, 42}` faulted with `the return of foreign function entries_helper:raw/1 does not match Either(String, Int): is {ok,42}`.
- A monitor across nodes heard `the counter ended: ProgramEnd` when I stopped `bar`.
- The error messages know Erlang (L18).
- The documents state their own limits before I found them.

**Would I try it.** Yes, for a new small program across a few machines where shipping code is the problem, and for tests that find a deadlock. Not beside an existing OTP system, and not on a hot path before I have the figures of L8.

##### What I ran

- README: `hello.ern` built and run. Not run: the install, the browser, `man`.
- *Why Ernest*: all ten whole programs; outputs equal the page. At a terminal the fault lines carry no time; through a pipe they do, as deployment §1.4 says. The `: String` variant of `systemTime` printed the page's message. Not run: the two shell sessions (`Reset` after a reload; `needs a.hash`).
- Tour: all eight chapters typed in five terminals, on ports 4731 and 4732 since 8655 and 8656 were held. Every line matched, input numbers included (`input 5:1:15`, `11:1`, `14:1`, `21:1:15`, `29:1:19`). Chapter 7's three computes fell two on `foo` and one on `bar`. The attach before `ern reload` was refused with the page's words, and the attached shell exited 0 at `foo`'s end (seen in deployment §8's run).
- Guide: §1.3's two programs; §5.4's philosophers line; §5.5's chat; §6.6's pair, and with a limit of 1; §7.1's modules and tests and ten ways to get `use` wrong; §8.2's store, desk, grown store and board; §8.6's helper; §8.8's server on port 47311; §9.6's project, link and moved `VERSION`. `ern install` was refused from the checkout, as the page says.
- Deployment §8: three nodes and the attached shell, as printed.
- Not run: §9.6's `git` steps, since the brief forbids a git command that writes; §1.5's unit; §8.4's two programs.

##### What I read, and what I did not

- Read whole: `README.md`, `guide/why.md`, `tour/README.md`, `guide/faq.md`; the language guide's chapters 1, 2, 5, 6, 8, 9 and 10 to 13; the deployment guide's §1, §2, §5, §6 and §8.
- Read in part: chapter 7 (lines 2330 to 2440 of §7.3 skipped); chapter 4 (only §4.4 and the head of §4.5, where pages sent me); deployment §7 (its table's long cells cut at 700 characters).
- Not read: the language guide's chapters 0 and 3 and the rest of 4, changed only in the session banner; deployment §3 and §4, unchanged; `guide/style.md`; any section of the report; the log, the plan, the code, another reader's work.
- Of `unchecked.txt`, I ran the equivalents of `why.md:27`, `:51` and `:175` and of `guide/language.md:625` and `:2556`; not `why.md:40` or the JSON and ini blocks.

##### What my run left behind

- My first shell sessions wrote their inputs into `$HOME/.ernest/history`, as the shell does (`guide/language.md:3476`). I learned it at §9.3 and ran the later sessions with `HOME` in my scratch directory. Other readers' lines are in the same file, so I did not touch it.
- Every node, shell and the tmux server I started is stopped, the server by its process number; ports 4731, 4732 and 47311 are free; no `ernest.pid` remains. The clone's `git status --short` is empty. My scratch directory holds 796K, at `/home/jocke/.claude/projects/-home-jocke-src-ernest/probes/release_0160/scratch/L`.

### M: the Gleam programmer (Fable high)

#### Reader M, the Gleam programmer: list for 0.16.0 at 4c0a1070

Scratch: `/home/jocke/.claude/projects/-home-jocke-src-ernest/probes/release_0160/scratch/M` (below `S`). `CLONE` is `/home/jocke/.claude/jobs/40c5f19a/tmp/rc`. Every program below was run by me with `CLONE/bin/ern`. All nodes and shells I started are stopped, and ports 8655, 8656 and 7000 are free.

Overall: the tour ran exactly as printed, the Gleam the documents show is Gleam's, and I found three defects and one wrong help text.

##### Defects

**M1. The tour names two claims that *Why Ernest* no longer has, and does not name the new one.**
- Place: `tour/README.md:335`, `:525`, `:256`; the promise at `:19`.
- Quotes: "That is *Why Ernest*'s claim *Abstract types and requirements*." (335); "That is *Why Ernest*'s claim *Foreign code is checked, not trusted*." (525).
- Wrong: `guide/why.md` now has six claims and neither is among them. Requirements moved under *Little else*, and the foreign check under *The mailbox in the function's type*. The sweep fixed line 126 (*built for a WAN*) and missed these two. Chapter 4 shows a restart that keeps the address (256) and names no claim, though *A restart keeps the address* is now one of the six.
- Shown: `/usr/bin/grep -n "Foreign code is checked\|Abstract types and requirements" CLONE/tour/README.md` prints lines 335 and 525; the same grep over `CLONE/guide/why.md` prints nothing.
- Fix: write *Little else* at 335, *The mailbox in the function's type* at 525, name *A restart keeps the address* at 256, and let the tour's test check each named claim against why.md's headings.

**M2. At the prompt, `let p <- e` does not close an open mailbox type as `Never`, where `let p = e` and a bare expression do.**
- Place: guide §4.1 (`language.md:863`) "Where nothing fixes it by the end of that definition, or of the input at the prompt, the process receives nothing and its mailbox type is `Never`"; §8.1 (`:2666`) "A process spawned so that it never receives needs no annotation"; report §11.2 (`shell.md:46`) "An effect variable left in the type an input gives a name … `Never` where it stands as a type argument".
- Wrong: the first stray a tour reader makes in chapter 2, printing on `foo`, is refused, and its help asks for an annotation the guide says is not needed.
- Shown, in `S/tour` with `ern shell --config-dir a`:
  ```
  > Peer.spawn("foo", fn() = Unit, 2000)
  Left(Io.Unreachable) : Either(Io.Error, Address(Never))
  > let far = Peer.spawn("foo", fn() = Unit, 2000)
  far : Either(Io.Error, Address(Never))
  > let far <- Peer.spawn("foo", fn() = Io.println("hi"), 2000)
  input 3:1:30: [crossing-type-variable] Peer.spawn starts a process whose mailbox type a is not known whole here
    | = help: give the function its mailbox type, `fn() : Unit receiving Msg = ...`: an instance of this definition could make the variable a type bound to its node
  > let w4 = Some(spawn(fn() = Unit))
  w4 : Option(Address(Never))
  > let w3 <- Right(spawn(fn() = Unit))
  input 4:1:1: [unsettled-binding] the type of w3 is not determined by this input; it is Address(a)
  ```
  The block form `{ let far <- Peer.spawn("foo", fn() = Unit, 2000); Right(far) }` is accepted, and so is the help's own fix, `fn() : Unit receiving Never = ...`.
- Fix: close the effect variable of a `let p <- e` input as `shell.md:46` closes any name an input gives.

**M3. A false second diagnostic follows a first one through an unannotated caller.**
- Place: the compiler; met while doing what `why.md:405` describes, a `Io.debug` in generic code.
- Wrong: `outer` returns; the second error is false and sends the reader to the wrong line.
- Shown, `S/dbg/dbg2.ern`:
  ```ernest
  fn inner(list) =
      List.reverse(Io.debug(list))

  fn outer(list) =
      inner(list)

  export fn main() : Unit =
      Io.println(Io.show(outer([3, 1, 2])))
  ```
  ```
  dbg2.ern:2:18: [type-not-known-whole] Io.debug needs List(a).show, and Io.show writes a type known whole, or a requirement's type variable
  dbg2.ern:8:24: [never-returns] `outer(...)` never returns, so Io.show is never called
    |                        ----- outer : (a) -> b
    | = help: call it in a branch of its own, as a `match` or an `if` has
  ```
  Without `outer` (`S/dbg/c1.ern`) only the first error comes.
- Fix: report no `never-returns` for a call whose callee's type came from a definition that already failed.

**M4. A mistyped module `use` at a file's head gets the help meant for Gleam's `use` expression.**
- Place: the compiler's help; the form is the one guide §7.1 teaches this release.
- Wrong: the reader wrote a module `use` in Gleam's spelling of a path, and the help talks of callbacks. The fix, `use Shop.Order`, is not told. "A type name" is also not what is expected there: a module's name is.
- Shown, `S/s1/main.ern` with the first line `use shop/order`:
  ```
  main.ern:1:5: [unexpected-token] expected a type name instead of the name `shop`
    | = help: a callback is a lambda, `f(x, fn(n) = ...)`, and `let n <- e` takes the value of an Either or an Option
  ```
  Inside a block (`{ use n <- List.map([1, 2]); n + 1 }`) the same help is right.
- Fix: where a `use` may begin a module, help with "a `use` names a module, `use Shop.Order`".

##### Matters of clarity

**M5. The `import` help and the FAQ do not lead a Gleam reader to `use`.**
- Place: the compiler's help; `guide/faq.md:17` "It lacks Gleam's `use` expression too, which passes the rest of its block as a callback."
- Wrong: `import shop/order` answers `help: there is no `import`: a module is named where it is used, as `List.map``. The message's first line does name `use`, but the help, written before `use` existed, does not. The FAQ says Ernest lacks Gleam's `use` and never says Ernest has a `use` of its own that does what Gleam's `import` does.
- Fix: the help ends "…, or named once at the head, `use Shop.Order`"; the FAQ gains "Ernest's `use` names a module, as Gleam's `import` does, and brings no name in unqualified".

**M6. The guide is silent on `use` at the prompt.**
- Place: guide §7.1 (`language.md:2097`) and §9.3 (`:3448`, which lists `:bindings` and `:forget` without `use`).
- Wrong: a `use` typed at the prompt holds for the session, `:bindings` lists it, and from then on the whole name is refused. The guide says none of it; `shell.md:40` does.
- Shown, in `S/shop`:
  ```
  > :load Shop.Order
  > Shop.Order.parse("apples 3")
  Some(Shop.Order.Order(item = "apples", count = 3)) : Option(Shop.Order.Order)
  > use Shop.Order
  > Shop.Order.parse("apples 3")
  input 5:1:1: [overqualified-name] Shop.Order.parse is written longer than its shortest resolving form
    | = help: write `Order.parse`
  ```
- Fix: one sentence in §9.3: a `use` at the prompt is the session's, listed by `:bindings` and dropped by `:forget Order`.

**M7. A 0.15.0 module's documentation is refused with a help that does not name `//!`.**
- Place: the compiler's help for `detached-doc-block`; guide `language.md:2103`.
- Wrong: a `///` block first in the file with a blank line after it was the module's documentation until this release. It is now refused, and the help does not name the new form.
- Shown, `S/u/main.ern` beginning `/// The shop's entry point.` and a blank line:
  ```
  main.ern:1:1: [detached-doc-block] a doc block documents nothing here
    | = help: a doc block stands directly above a top-level declaration, a constructor or a named field; a comment is written `//`
  ```
- Fix: where the block stands at the head of the file, the help adds "a module's documentation is written `//!`".

**M8. Gleam habits: which helps told the fix.** All run at the prompt or in a file, in `S/p`, `S/t1`, `S/g`.
- Told the fix (17): `case x {}` (match); `Ok(1)` (Right, Left); `True`; `io.println` and `list.map` (uppercase module); `Int.to_string` (`Int.toString`); `String.length` (`String.size`); `let assert` (match); `-> Int` and `fn(x) -> e` (`:` and `=`); `Person(name: "A")` (`=`); `Person("A", 3)`; `Person(name = n, ..)`; `[1, ..[2]]` (`::`); `#(1, 2).0`; `todo` (fault); `counter ! msg`; `echo xs`; `"a" <> 1`; `spawn(Counter.count(0))` (writes the lambda); a constructor or a module not in scope (`write Counter.Inc`, `:load Counter puts it in scope`).
- Did not tell the fix:
  - `pub fn main()`: `expected a `use` or a declaration (...) instead of the name `pub``, no help; at the prompt `expected end of input instead of the reserved word `fn``.
  - `type Msg { Inc(Int) }`: `expected a declaration (...) instead of `{``, no help. `type Msg` alone is read as a tag, so the message never speaks of the type.
  - `Nil`: `unknown constructor Nil`, no help, though `faq.md:15` gives the answer, `Unit`.
  - `panic`: `unknown name panic`, no help, where `todo` gets one.
  - `1.0 +. 2.0`: `expected an expression instead of `.``.
  - `export opaque type`: `expected a declaration (...)`; the list holds `abstract` but does not say it is the word.
  - `fn(x) { x + 1 }`: `expected `=` instead of `{``, which is enough, with no help line.
  - `use Shop.Order.{parse}`: `expected a type name instead of `{``, no help that a `use` brings no name in unqualified.
- Fix: a help line for `pub`, `type T {`, `Nil`, `panic` and `opaque`, as `Ok` and `case` have.

**M9. `faq.md:13` counts foreign declarations in the look Ernest shares with Gleam; Gleam's form today is another.**
- Quote: "The look is the same too, and Ernest owes it to Gleam: `fn`, the pipe `|>`, the `..` update, foreign declarations as the one door to Erlang, and the line comment."
- Wrong: Gleam's tour as it stands writes `@external(erlang, "rand", "uniform")` above a `pub fn`. Ernest's `foreign fn f() : T = "m:f/0"` resembles the `external fn` form that, as far as I remember and not checked, Gleam had before `@external`.
- This is the only Gleam statement I found off. Every other one checks against gleam_erlang 1.3.0, gleam_otp 1.3.0 and tour.gleam.run, fetched today into `S/gleamdocs`:
  - `process.spawn` answers a `Pid`; `new_subject()`; `register`, `named_subject`, `Name`, and a new process adopting a failed one's name.
  - `process.receive(subject, 1000)` panics on a non-named subject the process does not own, and receives nothing on a named one.
  - `process.call` panics on a timeout and on the callee's exit.
  - `actor.new` and `actor.start` hand the parent a `Subject`; the actor module supports OTP's tracing and debugging.
  - The two ways to another order are in `send`'s *Ordering* note, word for word: a subject for each kind, or Erlang code.
  - `Result(value, error)`, `Nil`, `"Hello, " <> name` as a pattern, `use x <- f`, `const`, `pub opaque type`, labeled arguments.
- Fix: drop "foreign declarations" from the list of the look, or say "as Gleam once wrote them".

**M10. What the documents show that Gleam lacks, and where they only assert it.**
- README: shows the counter, the spawn on a bare node and the refused `other.ern`. It says why.md "shows Gleam's call"; why.md shows one inline expression, `process.receive(subject, 1000)`, and no Gleam program beside the refused Ernest one.
- why.md, *Code travels*: shown. The reload session ran as printed (`S/rel`), and the unchecked fragments at 27, 40, 51 and 175 compile and run in context (`S/why/frag.ern`, `spawnfrag.ern`). Gleam has nothing like it.
- *The mailbox in the function's type*: the refusal is shown (`S/why/other.ern`, printed as on the page). What I could see it buy over a `Subject`:
  - `spawn` types the address with no subject sent back by hand: shown, in the counter program.
  - The wrong-mailbox call refused at compile time where Gleam panics at run time: shown for Ernest, asserted in prose for Gleam, and true by Gleam's documentation. The page says itself that an `actor` already keeps a handler to one type, so what remains is narrow for a program built on actors.
  - `Peer.spawn` refused for a bound mailbox: asserted here, shown in the tour's chapter 6.
  - "A test's mailbox type is in its type, `Test.Case(m)`" (170): asserted. Neither why.md nor the tour's chapter 5 shows what it catches.
  - Selective receive: one sentence here, shown in guide §4.4. It is a property of `receive`, not of the function's type.
  - The costs paragraph (185) is the most convincing part: every higher-order function carries `receiving e`, and a library that waits runs a process of its own, where a Gleam library makes a subject in the caller.
- *Distribution needs no trusted network*: the tour's seven commands and two files, run by me. Shown.
- *A deadlock of the whole program is found*: `dead.ern` and `mutual.ern` ran as printed, and the tour's planted test faulted where gleeunit would time out. Shown, with its limit stated up front (no `--config-dir`).
- *A restart keeps the address*: `shares.ern` ran as printed. Gleam's answer, a `Name`, is described fairly in the mailbox claim and not mentioned here; the cost paragraph is honest.
- *Little else*: asserted by a count of reserved words. Gleam too has no macro and no mutable variable. The guide that teaches the "little" is 41,668 words, with effect variables, `e+`, `a=`, `needs`, `derives`, members, tags, adapted addresses and wraps.

**M11. Is a requirement convincing as not a type class?**
- Place: `why.md:364` "It is a type class's constraint, and each generic caller declares it again."
- The page does not claim it; it concedes the constraint and shows two limits: the closed set (`hash` refused at the prompt, shown) and the member declared in its type's module (`fn String.negate` refused, shown).
- The session at 407 to 420 convinces me that no program can add a class. To a Gleam programmer it is still the thing Gleam left out: a constraint that climbs signatures. Line 405 says so of `Io.debug`, and I ran it (L1 below).
- `sorted` against Gleam's `list.sort(list, int.compare)`: the page shows the call writing nothing and does not show what the explicit function costs, so the gain is asserted.

**M12. Too long for what it shows.**
- `why.md:172-183`, about 300 words on foreign checks under the mailbox heading: the former claim, which the heading does not announce.
- `why.md:301-309`: four paragraphs on how the count works and its microseconds, after the two programs made the case.
- `why.md` *Little else*, 1,010 words and four programs, the second longest claim. The stack at 454 to 485 shows "Gleam's opaque type with one difference", which a Gleam reader has.
- Tour chapter 5 (1,031 words) carries five things at once: an abstract type, a requirement, tests, the deadlock and a protocol refused across versions. The paragraph at `tour/README.md:373` spends nine sentences on how versions are numbered.
- Guide §8.2 (3,269 words): its own opening says the parts from *A loss* on "can be read when a program needs them".

**M13. Sentences I tripped on in the guide's changed chapters.**
- `language.md:847` "A send to a process on another node waits only once 1 MB is queued": "only once" reads as "a single time".
- `:857-863`: three bullets on what fixes `n`, with `standIn`, in the section that first teaches a receive loop.
- `:938` the process-only variable and `receiving e+`.
- `:1579` "and the process answers once it has taken the line": which process.
- `:1616` "would wait there whole".
- `:2083` "A program becomes a package when it names a package: a library taken from an archive is a package, and the program's `package.conf` names it."
- `:2093` "The farther namespace is reached only by a name whose first segment is found above it."
- `:2095` and `:2097` give the same example twice: "`Shop.Order.parse` … is an error whose help writes `Order.parse`".
- `:2147`, new this release: "its body begins at its first expression, or at a `fn` or a `let` that a `;` ends". It has no example, and I could not tell a declaration from a body without one.
- `:2984` the heading "A node's end waits for neither": neither of what.
- Fix for 2147: one example of four lines.

**M14. A refusal whose remedy reads as a contradiction.**
- Place: `language.md:3642`, and the same from `ern build` in `S/pk/chart`.
- Quote: `ern build: package.conf: the entry for leaf says 1.2.0, and lib/leaf holds 1.3.0; the entry says 1.3.0 to build the link`.
- Wrong: "the entry says 1.2.0 … the entry says 1.3.0". Its sibling at 3603 is an imperative: "remove it, and ern unpack puts 1.3.0 there".
- Fix: "…; change the entry to 1.3.0 to build the link".

**M15. The README's install block names 0.15.0 beside transcripts that say 0.16.0.**
- Place: `README.md:104-111` "To install the newest release, 0.15.0", against `:40` "Ernest 0.16.0, session 1."
- The clone's `ern --version` prints `0.16.0-dev`, so every banner I got reads `Ernest 0.16.0-dev`. Both are the release step's to change; said so that it is not missed.

##### Where the language made the work harder

**L1. One debug print in generic code costs a signature a function.** `S/dbg/dbg.ern`: `Io.debug(list)` in `inner` took three builds, each naming the next signature (`inner`, `middle`, `outer`) to gain `needs a.show`, as `why.md:405` says. In an unannotated function (`S/dbg/c1.ern`) the print is refused with `[type-not-known-whole] Io.debug needs List(a).show, and Io.show writes a type known whole, or a requirement's type variable`, and the function must gain its whole signature first, since a requirement is never inferred. Gleam's `echo` asks nothing.

**L2. A hole takes a name and nothing else.** Writing `putRow` I wrote `"\{row}: " <> Io.show(pixels)`. The guide's own programs bind first at site after site: `let reasonText = Io.show(reason)` (`language.md:1386`), `let area = shape.area()` (`:2454`).

**L3.** M2's refusal, met while writing a spawn at the prompt.

##### Kept from an earlier milestone

- The tour's two claim names, from the seven claims (M1).
- The help "there is no `import`: a module is named where it is used", from before `use` (M5).
- The callback help on a `use` at a module's head, from when `use` was only Gleam's word (M4).
- `language.md:2095`'s example beside its copy at 2097, which the new `use` paragraph repeats (M13).
- `README.md:104`, the last release's number (M15).

##### What convinced me, and whether I would try Ernest

- The tour. I typed all eight chapters into one session with `foo`, `bar` and an attached `ops`. Every line came back as printed, down to the input numbers (`input 21:1:15`, `input 29:1:19`, `$Session1.input 14:1`) and `Counter$3`. The only differences were what the page says differs (keys, addresses, 24 schedulers for 8, utilizations, the order of a fault's lines), the `-dev` banner, and the UTC time before each node's line, because my nodes wrote to files (deployment §1.4 says so).
- Code that travels: a counter started on a node with none of its code, `Tally` crossing with a compute, and a fix moved onto `foo` from a shell that sent source as text. Gleam has none of this, and nothing in the documents overstated it.
- Seven `ern config` commands and no cookie.
- The planted test faulting with `deadlock` and a line number.
- The helps: 17 of my Gleam habits were answered with the fix.
- Not convinced: that the mailbox in the function's type buys much over an `actor` (the page half agrees), and *Little else*.
- I would try it for a program on more than one node. I would not move a single-node Gleam program to it for the types.

##### What I read and what I did not

- Read whole: `README.md`, `guide/why.md`, `tour/README.md`, `guide/faq.md`; the language guide's chapters 1 to 9 and 13; the deployment guide's opening and chapters 1, 2, 5, 6, 7 and 8; `diffs/guides.diff`, `listings/lengths.txt` and `listings/unchecked.txt`.
- Not read: the language guide's chapters 0, 10, 11 and 12 and the deployment guide's chapters 3 and 4, which the diff does not touch; `guide/style.md` and `guide/README.md` beyond their diff hunks.
- Of the report, only where a page sent me: §0's opening, §2.4, §4.2's paragraphs on `use`, and `shell.md` lines 40 to 46. I also grepped `shell.md` for `use` and `Never` to place M2 and M6, which is more than a page's pointer.
- Run:
  - the tour, whole;
  - why.md's `dead`, `mutual`, `shares`, `counter`, `other`, `sorted`, the reload session and the four unchecked fragments;
  - the guide's §5.5 chat, §7.1 shop with `use`, §8.1 `square` on two nodes, the §8.8 server (echo, line, tick) and §9.6's project, link and version refusal;
  - the FAQ's refused clause, refused send, adapted `Ticked` and second answer.
- Not run:
  - §9.6's `ern install` (a checkout's `ern` refuses it, as the guide says) and its `git` steps (I write with no git); the wrongly named archive was shown with `tar` instead;
  - §8.2's store and desk;
  - the deployment guide's commands;
  - the README's install.
- Could not show: what `:processes`, the foot-of-screen region and a peer's notice look like at a real terminal. My first harness, `script` with a piped input, gave the shell a screen of no size, where `C-c` did not end a waiting input. With a 24 by 80 pseudo-terminal (`S/pty.py`) `C-c` answered `Killed, waiting in Counter.count:4` as the tour says, so I report no defect there.
- No other reader's brief, list or directory was opened, and nothing in the clone or any repository was written.

### F: the first reader (Fable high)

Reader F, the first reader: 68 marks, all matters of clarity, numbered through, the hardest stops first. No program was needed to show any of them and none was run. Each rule named is the bold rule of `CLONE/docs/writing.md` under *Sentences*, or *Voice*.

##### Matters of clarity

###### The guide and *Why Ernest*: sentences I could not settle on a second reading

F1. `guide/language.md:3363` — "A close ends the reader's read too, so the session ends at its reader's `Ended`, and never while its reader waits in `Address.callForever`, which would fault the reader (§4.5)."
Stopped: four ideas; "which" has no noun to point at (it means the session ending while the reader waits); "ends at its reader's `Ended`" hides the action. Rules: One idea to a sentence; Name the thing again.
Rewrite: "A close ends the reader's read too, so the session ends when it takes the `Ended` of its reader. The session never ends while its reader waits in `Address.callForever`, since that end would fault the reader (§4.5)."

F2. `guide/language.md:2147` — "An example may declare what a module declares, and its body begins at its first expression, or at a `fn` or a `let` that a `;` ends (report §11.2)."
Stopped: two rules in one sentence; "what a module declares" first reads as "the same things its module declares"; "that a `;` ends" puts the actor last. Rules: One idea to a sentence; The actor is the subject.
Rewrite: "An example may hold declarations of the kinds a module holds. Its body begins at its first expression, or at a `fn` or a `let` that ends in a `;` (report §11.2)."

F3. `guide/why.md:183` — "What a checked program never does, such as take a message of another type than its mailbox's, is set out in [the soundness argument](../docs/soundness.md), with what it does not argue."
Stopped: the verb comes after a 17-word subject; "its mailbox's" is an elliptical possessive; "it" is the argument, not the subject. Rules: The actor is the subject; Name the thing again (avoid "that of").
Rewrite: "[The soundness argument](../docs/soundness.md) sets out what a checked program never does, such as take a message of a type other than its mailbox type. The argument also says what it does not argue."

F4. `guide/why.md:183` — "The repository's tests generate programs the compiler accepts and run them, to find one that breaks it."
Stopped: "it" can be the compiler, the argument or the program; I took the argument. Rule: Name the thing again.
Rewrite: "The repository's tests generate programs that the compiler accepts, and run them to find a program that breaks the argument."

F5. `guide/why.md:172` — "A message foreign code sends to an address the program gave it is checked against the address's type as it arrives, and one that does not fit faults the receiver (report §8.4)."
Stopped: two relative clauses without "that" collide at "gave it is checked"; "it" is first the foreign code, then the message. Rules: Name the thing again; One idea to a sentence.
Rewrite: "A message that foreign code sends to an address the program gave that code is checked against the type of the address as the message arrives. A message that does not fit faults the receiver (report §8.4)."

F6. `guide/why.md:179` — "A reply foreign code gives and each argument it passes to an Ernest function are checked too."
Stopped: "A reply foreign code gives" reads as a noun string before the verb shows.
Rule: Keep normal word order.
Rewrite: "A reply that foreign code gives is checked too, and so is each argument that foreign code passes to an Ernest function."

F7. `guide/why.md:179` — "The fault names the type, and for a return or an argument it also names the function."
Stopped: "The fault" points at a fault the paragraph no longer introduces; the sentence that did went out in this release. Rule: Old information comes first.
Rewrite: "A value that fails its check faults, and the fault names the type. For a return or an argument the fault also names the function."

F8. `guide/language.md:1579` — "A process that must go on taking messages while input may come gives the reading to a process of its own. The reader hands each line by `Address.callForever` to an address it was given, and the process answers once it has taken the line:"
Stopped: "gives the reading" hides the verb; two processes are in play and "the process answers" does not say which. Rules: Keep the verb a verb; Name the thing again.
Rewrite: "A process that must go on taking messages while input may come has a process of its own read the input. That reader hands each line by `Address.callForever` to an address it was given, and the process that takes messages answers once it has taken the line:"

F9. `guide/language.md:1616` — "A line sent with `send` would stand in the mailbox, so input that comes faster than `talk` takes it would wait there whole, every `Said` behind it. Handed by a call, the input waits in its stream, and a `Said` waits behind one line at most."
Stopped: "would wait there whole, every `Said` behind it" is three ideas with the last one verbless; "Handed by a call" attaches to "the input", though a line is what is handed. Rules: One idea to a sentence; The actor is the subject.
Rewrite: "A line sent with `send` would stand in the mailbox. Input that comes faster than `talk` takes it would then all wait in the mailbox, and every `Said` would wait behind it. Where a call hands each line, the input waits in its stream, and a `Said` waits behind one line at most."

F10. `guide/language.md:3327` (comment in the §8.8 program) — "// Each line the socket gives, handed to the session, which answers once it has written the line back, and then the connection's end. A line waits in the socket until then, and not in the session's mailbox."
Stopped: "and then the connection's end" stands 14 words from the "Each line" it pairs with; "until then" can point at the answer or at the connection's end. Rules: One idea to a sentence; Name the thing again.
Rewrite: "// Hands the session each line the socket gives, and then the connection's end. The session answers once it has written the line back. Until the session answers, a line waits in the socket, and not in the session's mailbox."

###### The examples' doc blocks

F11. `examples/upgrade/v2/counter.ern:10` — "Nothing of the runtime orders the upgrade: the list is the program's, and so is the order it sends in."
Stopped: "orders" reads as "commands" and as "puts in order", and "the order" follows in the same sentence. Rule: Voice (a word that only sounds good); Keep the verb a verb.
Rewrite: "Nothing in the runtime directs the upgrade: the program makes the list, and the program chooses the order in which it sends."

F12. `examples/interpreter.ern:12` — "Each expression is evaluated in a process of its own by `Process.run`, which a helper waits on and answers to a call."
Stopped: I could not tell what "answers to a call" answers, or to whom. Shown only by reading: I did not read the code. Rules: The actor is the subject; One idea to a sentence.
Rewrite: "`Process.run` evaluates each expression in a process of its own. A helper waits on that `Process.run`, and answers a call with what it gave." (the last four words are my reading of "answers")

F13. `examples/services.ern:53` — "The fault's lines are `ern run`'s, on standard error, and the restart's line may follow the answer after it, since `main` reads the restart only once it waits for a line."
Stopped: "may follow the answer after it" says a line may follow what comes after it; three possessives. Rules: One idea to a sentence; One possessive to a phrase.
Rewrite: "`ern run` writes the lines of the fault, on standard error. The line of the restart may come below the answer shown after it here, since `main` reads the restart only once it waits for a line."

F14. `examples/philosophers.ern:21` — "Beneath its trace the report lists the processes left waiting, a line for each spawn site, the frame its processes wait in and the site of the process they call (report §12.4)."
Stopped: "the report" is the fault's report and, nine words later, the language report; the list reads as four things listed before it reads as one line for three things. Rules: Name the thing again; One idea to a sentence.
Rewrite: "Beneath its trace, the fault's report lists the processes left waiting. Each line stands for one spawn site, the frame its processes wait in and the site of the process they call (report §12.4)."

F15. `examples/upgrade/v1/counter.ern:15` and `examples/upgrade/v2/counter.ern:16`:

- "The second build's tool finds the processes this build started by `count`'s name and message type (report §8.7, Appendix E.28)."
- "`Code.running(count)` finds the processes the first build started by `count`'s name and message type, as it would after a fix in `count` that left the message type as it is (report §8.7, Appendix E.28)."

Stopped: "started by `count`'s name" reads as how the processes were started; "by" belongs to "finds". Rule: Keep normal word order.
Rewrite (v1): "By the name and the message type of `count`, the tool of the second build finds the processes that this build started (report §8.7, Appendix E.28)."
Rewrite (v2): "By the name and the message type of `count`, `Code.running(count)` finds the processes that the first build started. It would find them the same way after a fix in `count` that left the message type as it is (report §8.7, Appendix E.28)."

F16. `examples/shout.ern:3` — "A server that answers each line it is sent in capitals, until it is stopped."
Stopped: "sent in capitals" binds before "answers ... in capitals". Rule: Keep normal word order.
Rewrite: "A server that is sent lines and answers each in capitals, until it is stopped."

F17. `examples/word_frequency.ern:3` — "Counts the words of the file named on the command line twice: once in the hash map `Map`, and once in `OrderedMap`, which keeps its keys in order."
Stopped: "named on the command line twice". Rule: Keep normal word order.
Rewrite: "Takes the file named on the command line and counts its words twice: once in the hash map `Map`, and once in `OrderedMap`, which keeps its keys in order."

F18. `examples/file_sync.ern:4` — "Each is watched by a process of its own, which sends what changed to its peer; a file the peer sends where this side's copy is newer is saved beside it as a conflict."
Stopped: no "side" has been named; "is newer is saved"; "beside it". Rules: One idea to a sentence; Name the thing again.
Rewrite: "Each directory is watched by a process of its own, which sends what changed to its peer. Where the peer sends a file and the process's own directory holds a newer copy, the process saves the file beside that copy, as a conflict."

F19. `examples/file_sync.ern:44` — "Each directory then holds the other's file, `b`'s `notes.txt` has replaced `a`'s, and `b` keeps `a`'s beside its own as `notes.txt.conflict`."
Stopped: five possessives, three of them elliptical. Rules: One possessive to a phrase; avoid "that of".
Rewrite: "Each directory then holds the other's file. The `notes.txt` of `b` has replaced the `notes.txt` of `a`, and `b` keeps the older one beside its own, as `notes.txt.conflict`."

F20. `examples/sharded_store.ern:4` — "Each shard is a process started on its peer, which never saw this module, and keeps its keys there through every request after its one spawn."
Stopped: the "which" clause is the peer's and the next verb is the shard's; "after its one spawn" hides the verb. Rules: One idea to a sentence; Keep the verb a verb.
Rewrite: "Each shard is a process started on its peer, and the peer never saw this module. The shard is spawned once, and keeps its keys on the peer through every request after that."

F21. `examples/sharded_store.ern:12` — "A key's shard is the program's own rule: the sum of the key's UTF-8 bytes, modulo the count of shards."
Stopped: a shard is not a rule. Rule: The actor is the subject and the action is the verb.
Rewrite: "The program picks a key's shard by a rule of its own: the sum of the key's UTF-8 bytes, modulo the count of shards."

F22. `examples/sharded_store.ern:13` — "A shard lost with its peer is said as the loss comes, and its keys go with it: they are not placed again elsewhere." Also `examples/README.md:25`, "a peer's loss said as it comes".
Stopped: "is said as the loss comes" has no one saying it, and "as it comes" reads as manner before it reads as time. Rule: The actor is the subject.
Rewrite: "Where a shard is lost with its peer, the program says so when the loss comes. The shard's keys go with the shard: they are not placed again elsewhere." Table cell: "the loss of a peer, said when it comes".

F23. `examples/sharded_store.ern:24` and `examples/services.ern:29`:

- "`main`'s mailbox takes both the lines, which a process of their own reads, and each shard's `Down`, so a loss is said while `main` waits for a line (report §6.9)."
- "Its mailbox takes both the restart and the lines, which a process of their own reads, so the restart is said while `main` waits for a line."

Stopped: "a process of their own" gives the lines a process. Rules: One idea to a sentence; The actor is the subject.
Rewrite (store): "A process of its own reads the lines. The mailbox of `main` takes both the lines and the `Down` of each shard, so `main` says a loss while it waits for a line (report §6.9)."
Rewrite (services): "A process of its own reads the lines. The mailbox of `main` takes both the restart and the lines, so `main` says the restart while it waits for a line."

F24. `examples/sharded_store.ern:72` — "`a` says `the peer c was lost: it closed` on standard error, and on standard output the shard's loss, after which `c`'s keys are gone and `b`'s are still there:"
Stopped: the second object comes before its place is clear; "the shard's loss" hides the verb. Rules: Keep normal word order; Keep the verb a verb.
Rewrite: "`a` says `the peer c was lost: it closed` on standard error, and says on standard output that the shard is lost. After that, the keys of `c` are gone and the keys of `b` are still there:"

F25. `examples/services.ern:13` — "A take of more than the stock holds is a change the store cannot take, and it faults."
Stopped: "take" in two senses; "it" is the store, not the subject. Rule: Name the thing again.
Rewrite: "A `take` of more than the stock holds is a change that the store cannot make, and the store faults."

F26. `examples/services.ern:25` — "A call waiting on the store when it faults ends with no answer, and one made after it is answered once the group has restarted whole (report §6.6, Appendix E.22)."
Stopped: "it" is the store, then the fault. Rule: Name the thing again.
Rewrite: "A call that waits on the store when the store faults ends with no answer. A call made after the fault is answered once the whole group has restarted (report §6.6, Appendix E.22)."

F27. `examples/services.ern:33` — "At each restart it asks the new run what it holds of each key `main` knew, and takes the answers in place of what it knew."
Stopped: "it" is `main`, then the new run, then `main`. Rule: Name the thing again.
Rewrite: "At each restart `main` asks the new run what that run holds of each key `main` knew, and takes the answers in place of what `main` knew."

F28. `examples/upgrade/v2/counter.ern:20` — "`moving` spawns on a peer a process that moves the peer's counters and tells the tool how many it moved. The spawn carries to a peer of the first build what its function names that the peer lacks, `countAloud`, `moved` and `ToolMsg` among it (report §8.7)."
Stopped: both sentences put the place before the object; "what its function names that the peer lacks". Rule: Keep normal word order.
Rewrite: "`moving` spawns a process on a peer, and the process moves the peer's counters and tells the tool how many it moved. To a peer of the first build, the spawn carries each thing that its function names and the peer lacks, `countAloud`, `moved` and `ToolMsg` among them (report §8.7)."

F29. `examples/upgrade/v2/counter.ern:24` — "A peer the tool could not start on is said with its failure, a value, and passed over."
Stopped: "is said with its failure". Rule: The actor is the subject.
Rewrite: "Where the tool could not start on a peer, it says the peer and the failure, which is a value, and passes the peer over."

F30. `examples/upgrade/v2/counter.ern:3` — "A counter moved to new code while it runs, its total kept, by the program's own message (report §6.10)."
Stopped: the actor comes last, after two insertions. Rule: The actor is the subject.
Rewrite: "The program's own message moves a counter to new code while the counter runs, and the counter keeps its total (report §6.10)."

F31. `examples/upgrade/v2/counter.ern:5` — "This file is the counter's second build, the same module, `Counter`: `count` stands as the first build wrote it, and `countAloud`, which says each `Inc`, and the tool, `main`, are new."
Stopped: "and ..., and ..., are new" reads as a list of three until the verb. Rule: One idea to a sentence.
Rewrite: "This file is the counter's second build, the same module, `Counter`. `count` stands as the first build wrote it. Two things are new: `countAloud`, which says each `Inc`, and the tool, `main`."

F32. `examples/upgrade/v2/counter.ern:57` — "Or move `b`'s counter at `b`'s own prompt, from a node `ops` that `b` lists without an address (the deployment guide's §5), with `:reload` and then `Counter.moved()` typed there:"
Stopped: "at", "from" and "with" phrases in a row, and "typed there". Rule: One idea to a sentence.
Rewrite: "Or move the counter of `b` at the prompt of `b` itself. Attach from a node `ops` that `b` lists without an address (the deployment guide's §5), and type `:reload` and then `Counter.moved()` there:"

F33. `examples/upgrade/v1/counter.ern:3` — "Read it first, and then [the second build](../v2/counter.ern), which is the same module, `Counter`, with a new loop and a tool that moves this build's counters to it while they run, their totals kept."
Stopped: 37 words; "to it" is the new loop; "their totals kept" is verbless. Rule: One idea to a sentence.
Rewrite: "Read it first, and then [the second build](../v2/counter.ern). The second build is the same module, `Counter`, with a new loop and a tool. The tool moves the counters of this build to the new loop while they run, and keeps their totals."

F34. `examples/upgrade/v1/counter.ern:14` — "The second build writes `count` and its message type as this build does, so a definition of either has one hash in both builds."
Stopped: "a definition of either". Rule: Name the thing again.
Rewrite: "The second build writes `count` and its message type as this build does, so `count` has one hash in both builds, and so has its message type."

F35. `examples/philosophers.ern:6` — "The table, the program's entry process, lets them reach for the right fork only once all five have told it they hold their left, so every run meets the order the problem warns of."
Stopped: "meets the order the problem warns of". Rule: One idea to a sentence.
Rewrite: "The table, the program's entry process, lets a philosopher reach for the right fork only once all five have told the table that they hold their left fork. Every run therefore meets the order that the problem warns of."

F36. `examples/philosophers.ern:9` — "Each right fork is held as a neighbor's left, every philosopher waits, and nothing can go on."
Stopped: "is held as a neighbor's left". Rule: The actor is the subject.
Rewrite: "A neighbor holds each right fork as a left fork, every philosopher waits, and nothing can go on."

F37. `examples/philosophers.ern:27` — "The lines from the fault on are `ern run`'s report, on standard error (report §11.2):"
Stopped: "from the fault on are". Rule: Keep normal word order.
Rewrite: "The line of the fault and the lines after it are the report of `ern run`, on standard error (report §11.2):"

F38. `examples/mandelbrot.ern:5` — "Each row is computed in a process of its own, so the rows run at once, and on a peer where the node has one; a row that no peer computes is computed here."
Stopped: "and on a peer" belongs to "is computed", a clause back. Rule: One idea to a sentence.
Rewrite: "Each row is computed in a process of its own, so the rows run at once. A row is computed on a peer where the node has one, and a row that no peer computes is computed here."

F39. `examples/mandelbrot.ern:12` — "`Process.runEach` runs `computedRow` on each row's index, each in a process of its own and all at once, and answers what each ended with in the order of the rows (report Appendix E.21)."
Stopped: three "each" with three meanings. Rule: Name the thing again.
Rewrite: "`Process.runEach` runs `computedRow` on the index of each row, every run in a process of its own and all runs at once. It answers what the runs ended with, in the order of the rows (report Appendix E.21)."

F40. `examples/mandelbrot.ern:16` — "Each compute starts its process on the peer as `Peer.spawn` does, and the function's code crosses as a spawn's does (report §12.6)."
Stopped: "as a spawn's does". Rule: avoid "that of".
Rewrite: "Each compute starts its process on the peer as `Peer.spawn` does, and the function's code crosses as the code of a spawn crosses (report §12.6)."

F41. `examples/remote_counter.ern:15`, `examples/mandelbrot.ern:58`, `examples/sharded_store.ern:40` — "As two nodes, make `a` and `b` with `ern config`, `b` listening, and list each in the other (guide §8.1)." (and "As three nodes, make `a`, `b` and `c` with `ern config`, `b` and `c` listening, list `b` and `c` in `a` and `a` in each of them (guide §8.1).")
Stopped: "As two nodes" attaches to the reader, who makes them. Rule: The actor is the subject.
Rewrite: "To run it as two nodes, make `a` and `b` with `ern config`, with `b` listening, and list each in the other (guide §8.1)." And: "To run it as three nodes, make `a`, `b` and `c` with `ern config`, with `b` and `c` listening. List `b` and `c` in `a`, and `a` in each of them (guide §8.1)."

F42. `examples/remote_counter.ern:3` — "A counter whose mailbox has one type, on a node of its own, `b`, reached from another node, `a`, as a service."
Stopped: no verb, four modifiers. Rule: The actor is the subject and the action is the verb.
Rewrite: "A counter whose mailbox has one type runs on a node of its own, `b`. Another node, `a`, reaches the counter as a service."

F43. `examples/snake.ern:3` — "The world, which holds its players by number, is updated ten times a second; the player steers with the arrow keys between ticks; apples appear at random on free cells, and the score is counted."
Stopped: four ideas; "its players" and then "the player". Rule: One idea to a sentence.
Rewrite: "The world, which holds its players by number, is updated ten times a second. The player steers with the arrow keys between ticks. Apples appear at random on free cells, and the score is counted."

F44. `examples/snake.ern:22` and `examples/README.md:42` — "It draws with the library `libs/ansi`, which is on the load path already, as every library of the toolchain's is." and "One program uses a library of the toolchain's, which is on the load path already: `snake.ern` draws with `libs/ansi`."
Stopped: the double possessive, the rule's own example. Rule: One possessive to a phrase.
Rewrite: "... as every library of the toolchain is." and "One program uses a library of the toolchain, which is on the load path already: ..."

F45. `examples/wc.ern:13` — "Reading the file is the one thing that acts, and its failure is a value, an `Either`, which `counted` turns into a line on standard error (report §7.1)."
Stopped: "the one thing that acts"; "its failure". Rule: Keep the verb a verb.
Rewrite: "The program acts only where it reads the file. A read that fails answers a value, an `Either`, which `counted` turns into a line on standard error (report §7.1)."

F46. `examples/word_frequency.ern:19` — "The most frequent words sort by a key, the count negated and then the word, so that the most frequent come first and words seen as often stand in order."
Stopped: words do not sort; "seen as often" as what. Rule: The actor is the subject.
Rewrite: "The program sorts the words by a key, the count negated and then the word. The most frequent then come first, and words seen equally often stand in order."

F47. `examples/word_frequency.ern:33` — "The hash map's line may come in another order, since the order a hash map gives its keys in is its own (report Appendix E.3)."
Stopped: "gives its keys in is its own". Rule: Keep normal word order.
Rewrite: "The hash map's line may come in another order, since a hash map gives its keys in an order of its own (report Appendix E.3)."

F48. `examples/shout.ern:16` — "A line longer than `longestLine`, 4096 bytes, comes in parts of that many, each shouted as it comes, so a client cannot make the server hold more."
Stopped: "that many"; "more" than what. Rule: Name the thing again.
Rewrite: "A line longer than `longestLine`, 4096 bytes, comes in parts of 4096 bytes, each shouted as it comes, so a client cannot make the server hold more than 4096 bytes."

F49. `examples/shout.ern:19` — "The process that accepts a connection owns its socket, and `Tcp.give` hands it to the process that serves it, so that the socket is closed when that process ends, however it ends."
Stopped: "its", "it", "it", "that process", "it" over three nouns. Rule: Name the thing again.
Rewrite: "The process that accepts a connection owns the connection's socket. `Tcp.give` hands the socket to the process that serves the connection, so that the socket is closed when the serving process ends, however that process ends."

F50. `examples/shout.ern:23` — "Every other wait has a limit in milliseconds, and an error is a value: a connection silent for a minute, or one the client has closed, is closed here too."
Stopped: three ideas; "too" fits the closed connection and not the silent one. Rule: One idea to a sentence.
Rewrite: "Every other wait has a limit in milliseconds, and an error is a value. The server closes a connection that was silent for a minute, and one that the client has closed."

F51. `examples/file_sync.ern:11` — "A change is seen by a later modification time, which is read to the second (report Appendix E.17). A change in the same second as the one before is not seen."
Stopped: "seen by" a time; "the one before". Rules: The actor is the subject; Name the thing again.
Rewrite: "The program sees a change by a later modification time, which it reads to the second (report Appendix E.17). It does not see a change made in the same second as the change before."

###### The guide, the rest

F52. `guide/language.md:2097` — "Under `use Shop.Order`, `Order` names `Shop.Order` throughout the module, wherever a qualified name's first segment stands. A `use` brings no name in unqualified, so `parse` alone names nothing of `Shop.Order`. The shortest form holds under it too: `Shop.Order.parse` is an error whose help writes `Order.parse`."
Stopped: "wherever a qualified name's first segment stands"; "brings no name in unqualified"; "The shortest form holds under it" points at a rule of the paragraph before. Rules: Keep normal word order; Name the thing again.
Rewrite: "Under `use Shop.Order`, an `Order` that is the first segment of a qualified name names `Shop.Order`, throughout the module. A `use` lets no name be written without its module, so `parse` alone names nothing of `Shop.Order`. Under a `use` a name is still written in its shortest form: `Shop.Order.parse` is an error whose help writes `Order.parse`."

F53. `guide/language.md:2688` — "A program that picks a peer as soon as it starts first asks each of the peers its configuration lists, whose names `Peer.peers()` gives. The node holds each answer as it holds a telling, so a `Peer.computeAnywhere` right after the asks can pick a peer (report Appendix E.27)."
Stopped: "starts first asks"; "the asks" is a verb made a noun. Rules: Keep normal word order; Keep the verb a verb.
Rewrite: "A program that picks a peer as soon as it starts asks each peer first. `Peer.peers()` gives the names of the peers that its configuration lists. The node holds each answer as it holds a telling, so a `Peer.computeAnywhere` that runs right after the program has asked can pick a peer (report Appendix E.27)."

F54. `guide/language.md:275` — "Five more are words only where they stand, and names everywhere else: `alias`, `use`, `derives`, `needs` and `receiving`."
Stopped: each of the five is a word everywhere; the sentence means a reserved word. Rule: Name the thing again, by exactly what the pointer meant.
Rewrite: "Five more are reserved only where they stand, and are names everywhere else: `alias`, `use`, `derives`, `needs` and `receiving`."

F55. `guide/language.md:2103` — "`//!` lines at the head of the file, before anything but comments, document the module."
Stopped: "before anything but comments". Rule: Keep normal word order.
Rewrite: "`//!` lines at the head of the file, with nothing but comments before them, document the module."

F56. `guide/language.md:3635` — "It needs no `url` and no `sha256`, `{"name": "leaf", "version": "1.2.0"}`, since `ern unpack` skips a package that stands at its entry's version."
Stopped: the entry stands in apposition to `sha256`, between the claim and its reason. Rule: Keep normal word order.
Rewrite: "It needs no `url` and no `sha256`, since `ern unpack` skips a package that stands at its entry's version: `{"name": "leaf", "version": "1.2.0"}`."

F57. `guide/language.md:3645` — "Once 1.3.0 is released, the entry gains its archive's `url` and `sha256`, and removing the link lets `ern unpack` unpack the archive in its place."
Stopped: "its" is the release, then the link. Rule: Name the thing again.
Rewrite: "Once 1.3.0 is released, the entry gains the `url` and the `sha256` of the 1.3.0 archive. Removing the link then lets `ern unpack` unpack that archive where the link stood."

F58. `guide/language.md:3647` — "The checkout linked above is made a git repository here, as a package's checkout already is:"
Stopped: "is made ... here, as ... already is". Rule: Old information comes first.
Rewrite: "A package's checkout is already a git repository. The checkout linked above is made one here:"

F59. `guide/language.md:3660` — "The archive that GitHub makes of a tag does not serve. Its directory is named after the repository, which is often named otherwise than the package."
Stopped: "does not serve" has no object; "named otherwise than". Rule: Keep normal word order.
Rewrite: "The archive that GitHub makes of a tag does not serve as the package's archive. Its directory is named after the repository, and the repository often has another name than the package."

F60. `guide/language.md:3662` and `:3664` — "Publish the archive where its `url` will say, on GitHub as a file of the tag's release." and "A package with Erlang or C has its `ebin` and its `priv` built, not held by git, so `git archive` leaves them out."
Stopped: "where its `url` will say"; "has its `ebin` and its `priv` built, not held by git". Rule: The actor is the subject and the action is the verb.
Rewrite: "Publish the archive at the address its `url` will give, on GitHub as a file of the tag's release." and "The `ebin` and the `priv` of a package with Erlang or C are built and not held by git, so `git archive` leaves them out."

F61. `guide/language.md:3768` — "[`examples/README.md`](../examples/README.md) lists them in two groups, *Bread and butter*, work you know written in Ernest, and *What Ernest adds*, with what each shows and how long it is." Also `tour/README.md:665`, "Whole programs, each read in one sitting, are under [`examples/`](../examples/): work you know written in Ernest, and what Ernest adds to a program on the Erlang runtime."
Stopped: four appositions before "with what each shows", which belongs to "lists"; in both, "work you know written in Ernest" lacks the comma that `examples/README.md:3` has. Rule: One idea to a sentence.
Rewrite (guide): "[`examples/README.md`](../examples/README.md) lists them in two groups, with what each shows and how long it is. *Bread and butter* is work you know, written in Ernest, and the other group is *What Ernest adds*."
Rewrite (tour): "... are under [`examples/`](../examples/): work you know, written in Ernest, and what Ernest adds to a program on the Erlang runtime."

###### *Why Ernest*, the rest

F62. `guide/why.md:11`, `:12`, `:13` (the opening list)
- "Ernest runs Erlang's own distribution over TLS, and a node accepts a connection only from a public key its file lists." Stopped: "its file", when no file has been named. Rule: Name the thing again. Rewrite: "... only from a public key that the node's configuration file lists."
- "It is found under `ern run` and `ern test`." Stopped: "It" is the deadlock of the heading; the subject before is the program. Rule: Name the thing again. Rewrite: "The deadlock is found under `ern run` and `ern test`."
- "A process started under `restarting` runs its function again when it faults, in the same process, so an address kept anywhere, on another node too, still reaches it, with no registry." Stopped: three insertions between commas. Rule: One idea to a sentence. Rewrite: "A process started under `restarting` runs its function again when it faults, in the same process. An address kept anywhere, on another node too, therefore still reaches it, with no registry."

F63. `guide/why.md:191` and `:217` — "Run as Erlang sets it up, the distribution assumes a trusted network: a shared cookie guards a node, the port mapper answers anyone, and every node connects to every other." and "If `foo` runs another patch release of `ern`, it is sent the shell's code as it would be any program's (report §11.2)."
Stopped: "Run" reads as an imperative; "as it would be any program's". Rules: Keep normal word order; avoid "that of".
Rewrite: "As Erlang sets the distribution up, it assumes a trusted network: ..." and "If `foo` runs another patch release of `ern`, the shell's code is sent to `foo` as the code of any program would be (report §11.2)."

F64. `guide/why.md:354` and `:356`
- "What the loop held is gone, and so is what waited in its mailbox, so the count begins at zero again. What the faulted run asked the runtime for, its alarms and its monitors among them, is canceled, and what it spawned lives on (report §6.9)." Stopped: four "what" subjects; the count begins at zero for the first loss only. Rule: The actor is the subject; One idea to a sentence. Rewrite: "What the loop held is gone, so the count begins at zero again. What waited in its mailbox is gone too. The runtime cancels what the faulted run asked it for, its alarms and its monitors among them. What the faulted run spawned lives on (report §6.9)."
- "`monitor` hears of the process's end and of no restart, and a `None` may be a timeout." Stopped: two unrelated ideas; a function "hears". Rule: One idea to a sentence. Rewrite: "A process that watches with `monitor` hears of the process's end and of no restart. A `None` from a call may be a timeout."

F65. `guide/why.md:362` and `:364`
- "The seventeen reserved words are those of the report's §2.4." Rule: avoid "that of". Rewrite: "The report's §2.4 lists the seventeen reserved words."
- "A reader who hears that no program declares a type class, an interface or a trait asks how generic code is written, and three forms answer." Stopped: 17 words before the verb, and nothing before this sentence says it. Rule: Old information comes first. Rewrite: "No program declares a type class, an interface or a trait. Three forms answer the reader who then asks how generic code is written."
- "It is a type class's constraint, and each generic caller declares it again. It differs in two things: its set is closed, and a member is declared in the module of its type." Stopped: "It is" a constraint, then "It differs", from what is not said. Rule: Name the thing again. Rewrite: "A requirement is the constraint of a type class, and each generic caller declares the requirement again. A requirement differs from such a constraint in two things: its set is closed, and a member is declared in the module of its type."

F66. `guide/why.md:75`, `:493`, `:495`
- "`:reload` compiles again every module edited since it was loaded, and a binding made before the reload keeps the old version." Rule: Keep normal word order (the rule's own example). Rewrite: "`:reload` recompiles every module edited since it was loaded. A binding made before the reload keeps the old version."
- "An example of what Ernest refuses ends in the error code, `// refused: wrong-mailbox`, and passes only while it is refused so (report §11.2)." Stopped: "refused so". Rule: Name the thing again. Rewrite: "... and passes only while Ernest refuses it with that code (report §11.2)."
- "The [packages](../site/packages.md), libraries and programs each in a repository of its own, are built against Ernest's release alone, as a stranger builds with it, and never against its source." Stopped: reads as a list of three nouns. Rule: One idea to a sentence. Rewrite: "The [packages](../site/packages.md) are libraries and programs, each in a repository of its own. They are built against Ernest's release alone, as a stranger builds with it, and never against its source."

###### The deployment guide, the examples' README and the packages page

F67. `guide/deployment.md:123` and `:185`
- "It also holds, in the host's words, the host's warning of a module whose `on_load` function failed, written again only where it says something new." Stopped: what is written again, and "it". Rule: One idea to a sentence. Rewrite: "It also holds, in the host's words, the host's warning of a module whose `on_load` function failed. The warning is written again only where it says something new."
- "The node `b` that dialed says nothing, and finds the peer unreachable, so read the other node's standard error. Where each dials the other, both say it." Stopped: "the peer" and "the other node" are one node, which the sentence before calls "the node that was dialed"; "it" is a line quoted two sentences back. Rule: Name the thing again. Rewrite: "The node that dialed, `b`, says nothing, and finds the dialed node unreachable. So read the standard error of the dialed node. Where each dials the other, both say that line."

F68. `examples/README.md:3`, `:38`; `site/packages.md:10`, `:50`
- "Each group begins with its shortest, and Lines counts the lines of a program's code." Stopped: "Lines counts the lines", the column unmarked. Rule: One idea to a sentence. Rewrite: "Each group begins with its shortest program. The column *Lines* counts the lines of a program's code."
- "The tests of the repository run each program as its doc block does and compare what it prints." Stopped: a doc block runs nothing, and the comparison has one side. Rule: The actor is the subject. Rewrite: "The tests of the repository run each program by the commands of its doc block, and compare what it prints with what the doc block shows." (the last six words name the side I took to be meant; `:3` says the block gives "what the run prints")
- "A library over libsodium, the cryptography library, through its Erlang binding `libsodium`: a module for each page of libsodium's documentation, such as authenticated encryption, signatures and password hashing." Stopped: "over ... through"; whether the three are pages or modules. Rule: One idea to a sentence. Rewrite: "A library over libsodium, the cryptography library, reached through its Erlang binding `libsodium`. It has a module for each page of libsodium's documentation, such as the pages on authenticated encryption, signatures and password hashing."
- "All of them then find the package." Stopped: "them" is the small programs of the sentence before, not its subject. Rule: Name the thing again. Rewrite: "Every such program then finds the package."

##### Kept for a reason a later change removed

One, in the paragraphs I read: `guide/why.md:362`, "A reader who hears that no program declares a type class, an interface or a trait asks ...". The removed section *Abstract types and requirements* stated that sentence outright; nothing before line 362 says it now (F65 gives the rewrite). I found no other, and looked nowhere outside the changed paragraphs.

##### What I read, and what I did not

Read: `docs/writing.md`; the whole of `diffs/guides.diff` for `README.md`, `guide/README.md`, `guide/why.md`, `guide/faq.md`, `guide/language.md`, `guide/deployment.md` and `tour/README.md`, with each changed paragraph read whole in the clone for its line; all of `guide/why.md`'s prose from line 1 to 230 and 290 to the end; the diffs of `site/example.md`, `site/unrunnable.md` and `site/templates/home.html`; `site/packages.md` and `examples/README.md` whole; the `//!` block of all thirteen programs under `examples/`, the two builds of `upgrade/` among them.

No mark in: `README.md` (one new sentence, line 55), `guide/faq.md` (lines 17, 93, 97), `site/example.md` and `site/unrunnable.md` (code only), `site/templates/home.html` (two new doors and a moved link), `examples/hello.ern`.

Read and left unmarked because no sentence in them is new: paragraphs whose only change is a version, a line number, a date, a URL, a link's target or a removed sentence, such as `guide/deployment.md:310`, `guide/language.md:591`, `:2962`, `:3090` and `guide/why.md:309`. The table rows of `examples/README.md` that only lost their Guide column are in that group too.

Not read: `guide/style.md`, which the diff holds and my brief does not name; the report, the log, the plan, any code below a doc block, any other reader's material. F12 and the second item of F68 rest on that: I could not check my reading of them against the code.

I ran one script of my own, `scratch/F/long.py`, which counts words per sentence; it is the only file I wrote. I started no node, shell or agent, and edited nothing in the clone.

### U: the guide (Fable high)

#### Reader U, the guide: report on 0.16.0 at 4c0a1070

Six defects, seven matters of clarity and two notes on writing Ernest. Every sentence `guides.diff` wrote, other than those listed here, held against the report and the runs I made.

Paths are under `CLONE` = `/home/jocke/.claude/jobs/40c5f19a/tmp/rc`. Runs are in `/home/jocke/.claude/projects/-home-jocke-src-ernest/probes/release_0160/scratch/U`.

##### Defects

**U1. `tour/README.md:335`: names a claim that *Why Ernest* no longer has.**
- Quote: "That is *Why Ernest*'s claim *Abstract types and requirements*."
- Wrong: `guide/why.md` now argues six claims, and none has that name. Requirements, operations records and abstract types stand under *Little else*.
- Shown by: `/usr/bin/grep -n "Abstract types and requirements" guide/why.md` prints nothing; `guide/why.md:9-14` lists the six.
- Fix: write "That is the requirement *Why Ernest* shows under *Little else*."

**U2. `tour/README.md:525`: names a second claim that is gone.**
- Quote: "That is *Why Ernest*'s claim *Foreign code is checked, not trusted*."
- Wrong: that heading was folded into *The mailbox in the function's type* (`guide/why.md:169`).
- Shown by: the same grep for the old name, which hits only the tour.
- Fix: name *The mailbox in the function's type*, which now holds the check of foreign code.

**U3. `guide/language.md:128`: the list of what an input is lacks `use`.**
- Quote: "An input is an expression, a declaration, or a `let`."
- Wrong: a `use` is an input too (shell §11.2.2).
- Shown by: in `shop1`, `:load Shop.Order`, then `use Shop.Order` printed `use Shop.Order`, and `Order.parse("apples 3")` answered `Some(Shop.Order.Order(item = "apples", count = 3)) : Option(Shop.Order.Order)`.
- Fix: add "or a `use`", and give §9.3 one sentence on a `use` at the prompt.

**U4. `guide/language.md:597`, `:3448`, `:3458`: three shell sentences are stale by the session's `use`s and by `:browse Net`.**
- Quotes:
  - "`:browse` alone lists, one to a line, the names it takes as an argument: the modules in scope, `Prelude` and `Address`."
  - "`:bindings` and `:forget` manage what the session has declared."
  - "With no word begun … the candidates are the session's names, the modules in scope, and the prelude's names other than its constructors."
- Wrong:
  - `:browse` now takes a namespace that is no module and a `use`'s last segment, and `:browse` alone lists neither.
  - `:bindings` lists the `use`s and `:forget` forgets one.
  - Completion's candidates include the `use`s' last segments (§11.2.3, §11.2.10).
- Shown by, in the same session:
  - `:browse Shop` printed `Shop.Order`, while `:browse` alone listed `Shop.Order` and no `Shop`.
  - `:browse Order` under the `use` listed the module.
  - `:bindings` printed `use Shop.Order`.
  - After `:forget Order`, `Order.parse("a 1")` gave `[unknown-module] no module Order under the source root or on the load path`.
  - Completion was not run, since line mode has no `Tab`.
- Fix: drop "the names it takes as an argument" at 597, and name the `use`s at 3448 and 3458.

**U5. `guide/why.md:11`: "no cookie" contradicts the deployment guide.**
- Quote: "Two nodes on two networks need each other's key and address, and no cookie, port mapper or mesh."
- Wrong: `guide/deployment.md:189` says "The handshake proves the floor by its *cookie*" and that every node's command line carries it. `guide/faq.md:99` says the cookie "is no secret and grants nothing". Two nodes do need one cookie, the floor's; what they lack is a secret one.
- Shown by: reading only. The section's own body, `why.md:193`, has it right: "There is no shared secret, no port mapper and no mesh."
- Fix: write "and no shared secret, port mapper or mesh" in the bullet.

**U6. `guide/language.md:3420`: the closed list of when a module is compiled again lacks the `use` case.**
- Quote: "A module is compiled again only when one of these changed: … It is also compiled again when a qualified name in its source would now resolve to another module or to none".
- Wrong: §11.1 gained "or a `use`'s target to another namespace", and a `use` under which no name is written is accepted (§4.2). The list is §11.1's, restated outside its owner.
- Shown by: not shown by a run.
- Fix: add the `use`'s target, or cut the list to the pointer at §11.1.

##### Matters of clarity

**U7. `guide/language.md:2149`: an exported declaration's example does not get its module's `use`s, and the guide does not say so.**
- Quote: "An exported declaration's example is compiled in a module of its own at the root, as a caller's code is, so it writes the module's names as a caller does".
- Wrong: §11.2 says such an example "has the `use`s it writes and none of the module's". A first user who writes `use Shop.Order` and then `Order.parse` in an exported function's example meets a message with no help.
- Shown by: `shop1/main.ern` with three examples, `ern test build/main.erc`:
  ```
  Main.count example 1: failed: 6:12: [unknown-module] no module Order under the source root or on the load path
  Main.count example 2: passed
  Main.first example 1: passed
  ```
  Example 2 writes its own `use Shop.Order`; `first` is private.
- Fix: one sentence: such an example writes its own `use`, and a private declaration's has the module's.

**U8. `guide/language.md:3623-3645`: the linked checkout's walk-through leaves the old archive in `lib`, where `ern unpack` removes the link.**
- Quote: "When the checkout's `VERSION` moves on, the build refuses the link until the entry follows it".
- Wrong: the steps of *A project* leave `lib/leaf-1.2.0.tar.gz` in `lib`. A reader who answers the refusal with `ern unpack` loses the link and builds the old 1.2.0 again. The report allows it (§11.9, "A link at `lib/epx` is removed, and not followed"); the guide says only "removing the link lets `ern unpack` unpack the archive".
- Shown by: the guide's steps typed in `pkg/chart`:
  ```
  $ echo 1.3.0 > ../leaf/VERSION
  $ ern build src
  ern build: package.conf: the entry for leaf says 1.2.0, and lib/leaf holds 1.3.0; the entry says 1.3.0 to build the link
  $ ern unpack
  removed the link lib/leaf
  ```
  `ern unpack` exited 0, and `lib/leaf` was then a directory at 1.2.0.
- Fix: one sentence after the refusal: `ern unpack` takes the link away where the entry's archive stands in `lib`.

**U9. `guide/why.md:14`, `guide/why.md:362`, `guide/language.md:275`: the count of reserved words stands in three places outside §2.4.**
- Quote: "The language has seventeen reserved words"; "The seventeen reserved words are those of the report's §2.4"; "Seventeen words are reserved and name nothing: …".
- Wrong: nothing is false today. The count moved from thirteen to seventeen this release, and all three were edited by hand.
- Fix: keep the count in `why.md:14` alone, and let `why.md:362` point at §2.4 without it.

**U10. `guide/deployment.md:320`: the attach refusal's condition is narrower than the report's.**
- Quote: "`ern shell: the peer b is unreachable, or refused this node's key or its floor` where no connection opens".
- Wrong: shell §11.2.16 says "where no connection opens or it is lost before the session starts".
- Shown by: not run, since it needs a connection lost mid-attach.
- Fix: add "or is lost before the session starts".

**U11. `guide/language.md:3537` and `:3647`: making a package's archive is taught two ways, and a third is named.**
- Quote: "`$ tar -czf leaf-1.2.0.tar.gz leaf-1.2.0`", then "An archive for others to download is made from a tag instead", then "`make release` of ernest-template builds them and packs them".
- Wrong: nothing false. I ran the `git archive` steps, which hold `leaf-1.3.0/VERSION`, `package.conf` and `src/leaf.ern`. I ran the refusal `ern unpack: lib/leaf-1.3.0.tar.gz: ernest-leaf-1.3.0 stands outside leaf-1.3.0`, which is as quoted. The `tar` way stays only because the walk-through needs an archive before a repository exists.
- Fix: say at *An archive* that `tar` makes this page's stand-in and a real archive is *A release*'s.

**U12. `guide/style.md:51`: a rule of style cites the report for what the report does not say.**
- Quote: "A `use` names a nested module that the file names at more than one site, and one named once is written whole (report §4.2)."
- Wrong: §4.2 defines `use`, and has no rule of sites. `guide/language.md:2057` gives the same reason for its example, so the rule has two homes in the guides.
- Fix: cite §4.2 after "A `use`" only, and let `language.md` point at the style guide.

**U13. `guide/language.md:2103`: nothing tells a reader what the old module-doc form now does.**
- Quote: "`//!` lines at the head of the file, before anything but comments, document the module."
- Wrong: a file written for 0.15.0, a `///` block, a blank line and a declaration, compiles and silently documents the first declaration.
- Shown by: `printf '/// The program.\n\nexport fn main() : Unit = Io.println("x")\n'` builds clean, and `ern doc` puts "The program." under `## Main.main`.
- Fix: a clause at 2103: a `///` block at the head documents the first declaration.
- Not checked: whether `CHANGES.md` says this; I did not read it.

##### Where the language made the work harder

**U14. A hole takes only a name or a field.** I wrote `"\{errorText}  \{Io.show(error)}"` and got `[malformed-hole]` with the help "bind any other value first". The help was right; the second value cost a `<>` chain.

**U15. A `Path` from a `String` is the constructor `Path("…")`.** I guessed `Path.fromString` from shape rule 3, and `[unknown-name] unknown name Path.fromString` came with no help.

##### Kept for a reason a later rule removed

- The `tar -czf` archive of *An archive* (U11), since *A release* now owns the job.
- Nothing else in the guides or the tour. The two stale claim names (U1, U2) are leftovers, not kept things.

##### Changed rules of the report that no guide teaches

**Language**
- §2.1, Appendix A: a line break between two tokens is whitespace.
- §2.2: a doc block runs across blank lines and comments; a doc block before a `use` or after the last declaration is an error; a `//!` anywhere but the head is an error.
- §4.2: a target's shortest form; a `use` that shortens nothing (`use Io`); what a `use` hides and its help; a `use` beside a type of its name. The guide points at §4.2 for these.
- §4.8, §4.9: the helps for a `receive` and a requirement in an input or a doc example's body.
- §5.6: a fill's namespace found through a `use`.
- §6.6: a library function given the caller's own listener, socket, program or file faults `callee is the caller`. No guide names that cause at all.
- §8.4: a `foreign fn`'s module and function quoted as Erlang quotes an atom. I ran `'Elixir.String':'valid?'/1` and `erlang:band/2`; both are accepted.
- §8.7: a peer that lacked several says one.

**Library**
- E.1: `NotLoaded`'s text quotes an atom as the host does.
- E.17, §12.2: `Fs.close` through an adapted address, and its `{ern, closed}`.
- E.18: `listenTls`'s texts (`cert.pem: no such file or directory`, which I ran), one file named of two, and a failed handshake's first read.
- E.23: `workingDirectory`'s text.
- E.27, §12.6: an attached shell's answer is not held; the answer carries the interval.
- G.6: `UnexpectedCharacter`, `RepeatedMember`'s position, the byte-order mark. I ran all three. The style guide names only `Json.errorText`.

**Shell**
- §11.2.2: `use` at the prompt; `Tcp.listen ended with a, b`.
- §11.2.3: `:browse Net`; `:type` refusing a `use`.
- §11.2.6: the help that names `:forget`.
- §11.2.8: the `:load` hint for a `use`'s target; a reload under the `use`s.
- §11.2.9: an input that ends in `.`.

**Toolchain**
- §11.1: a module depends on what a `use` names.
- §11.2: the load path's applications; a `use` in a doc example and its two refusals; a case line's help.
- §11.3: the port 0 refusal (ran, as the report writes it); "says one of them".
- §11.4: a heading's level in a `//!` block.
- §11.5: the `use` diagnostics, the parse error's token names, one error reported of several, the `;` help for a call given an argument, and the table's new rows.
- §11.6: `--check`'s line on standard error with its command; the layout of `use`s and doc blocks. I ran both, as the report writes them.
- §11.9: `ern format`'s floor (ran: `ern format: package.conf: written for ern from 0.17.0, and this is ern 0.16.0-dev`); an application two places hold; the `--load-path` way out of a named package's refusal; a URL given to `ern install` (ran, as written); the modes the host refuses to change; `ern uninstall leaf` for a package written for a later release.
- Appendix I: `duplicate-use`, `use-of-declaration`, `use-shortens-nothing`.

##### What I read, and what I did not

**Read**
- Both briefs, `report.diff` and `guides.diff` whole, `report_sections.txt`, `citations.txt`, `terms.txt`, `unchecked.txt`.
- `guide/style.md`, `guide/faq.md`, `guide/why.md` and `guide/README.md` whole.
- Of `guide/language.md`: §1.2, §2.2's reserved words, §7.1, §8.1's *Which peer*, §8.5, §8.6, §9.1 to §9.6, and every line a search for a changed rule's words reached.
- Of `guide/deployment.md`: §1.4, §2.1, §2.2, §3, §5's attach and §7's table.
- Of `tour/README.md`: the opening and every line that names a claim or a changed message.
- Report §8.4, §6.9's restart, and the parts of §11.9 on a link.

**Not read**
- The rest of `language.md`, `deployment.md` and the tour, line by line.
- `src/stdlib` and `src/libs` beyond what the runs showed.
- The log and the plan.

**Not run**
- Anything that needs an installation: this `ern` refuses `ern install` from its checkout, so *Installed once*, `ern uninstall` and `mid` were not run.
- Two floors, `Tab` completion, and the `--libs-dir` and `--load-path` refusals.
- `make bench`'s figures in `why.md:309`, and `make release` of ernest-template.
- No `make` target at all.

**Two things to know**
- The guide's *A release* steps had me run `git init`, `git add`, `git commit` and `git tag` in a fresh repository of my own at `scratch/U/pkg/leaf`. It stood under no other repository, and I removed its `.git` afterwards. The clone and the checkout were not touched.
- One search of the whole clone for the removed claims' names printed a few lines of `docs/log`. I used none of them.

No process of mine still runs, and the scratch directory holds 348K.

One line outside my brief: the top `README.md` still says "the newest release, 0.15.0" with its download lines, beside a session that prints `Ernest 0.16.0`. I take it for the release step's.

### KI: the known issues (Opus xhigh)

#### Reader KI: the known issues against 4c0a1070

I read each of the file's 93 lines against the clone. **No line is fixed at 4c0a1070.** Four lines changed in their words or numbers: 39, 80 and 117, and 134 possibly (not rendered). The rest hold.

Kinds used below:
- **A**: the report is silent or promises more; the way out is a report sentence.
- **B**: a help or an error text that misleads.
- **C**: a defect in the code, with its module and function.
- **D**: OTP's.
- **E**: decided, not built.
- **F**: the repository's own tests, tools or site.

`L<n>` is the file's line number. Programs are in `scratch/KI/l<n>/`.

##### The list, in the file's order

**The language and its checker**
- L11 "A page and `:browse` do not show…": holds, shown. `tag.md` prints `abstract type Tag(p) derives equality`, and the dependent's page prints `Dep.same(a : Tag.Tag(p=), b : Tag.Tag(p=))`. **C**: `ern_docs:signature/3`, its `#abstract_declaration{}` clause. `:browse` reads the page through `ern_shell:page_lines/3`, so one fix serves both. §11.4's example `abstract type Stack(a) derives equality` changes with it.
- L12 "A function that receives, given where another module's annotation…": holds, shown; no help line. **E**.
- L13 "A lambda bound by `let`…": holds, shown for the `let` lambda and for the alias; a declaration's annotation still gets its help. **E**.
- L14 "A string literal split by `<>`…": holds.
  - `ern_emitter:ground/2` takes no operator form.
  - `--emit-erl` gives `let joined = "abc" <> "def"` an initializer `'$1.init'`, which writes `<<"abc", "def">>` at the start.
  - The bare node's `NotLoaded` was not run.
  - Kind not named in the line. §4.6's list of constants states the rule, so it is **E** in effect.
- L15 "A mismatch at a mailbox type that §6.2 made `Never`…": holds, shown. `expected () -> Unit receiving Never, found () -> Unit receiving Msg`, and `let x = send(self(), 1)` gets `help: give the spawned function its mailbox type with receiving`. **E**.
- L16 "The check that no clause … is redundant…": holds. The checker alone took 0.24, 0.74 and 2.86 s on 2,000, 4,000 and 8,000 clauses `#(1, k)`; clauses of Int literals took 0.13 s at 8,000. **C**: `ern_exhaust:grouped_useful/3`, unchanged since item 307.
- L17 "A use of a constructor finds the constructor's position by a walk…": holds by reading (`lists:takewhile` and `lists:nth`); not timed. **C**: `ern_canonical:constructor/4`, `ern_emitter:constructor_at/2`.

**Processes, faults and restarts**
- L21 "`Test.reaches`'s first ask…": holds by reading; its code is unchanged since v0.15.0. Needs a flood: read, not run. Kind not named: it is the host's cost, and E.24 states the first ask "whatever its time". It stays as the host's record.
- L22 "A restart … between its spawn of the process … `Process.run` keeps…": holds by reading `process.ern`, where the judge calls `monitorRestarts` only after its spawn. A window: not run. **C**: `Process.run` and `Process.runEach`.
- L23 "A crowd of faults at once…": read, not run (needs load). **C**, undiagnosed: the reaper's fault path in `ern_rt`. No function can be named until it is diagnosed.
- L24 "A process whose children send to it…": holds. The only `message_queue_data` in `src` is `ern_clock.erl:42`, the runtime's own clock. Kind not named: the host's cost, with a host option Ernest does not set. Either decide, or send it to the next item that changes `ern_rt`'s spawn.
- L25 "`Test.reaches` can answer `Failed` with a status `Running`…": holds by reading. E.24 now states both halves ("not where the host only worked in it", "one the host works in … is `Running`"). **A, answered**: drop the line, or mark it "decided as E.24 states it".
- L26 "A `Process.status` read just after `Test.reaches`…": holds by reading (needs load). E.21 says "A process that waits is `Running` while the host works in it". **A, answered**: mark it decided as E.21 states it. OTP alone shows it too.
- L27 "`Test` has no wait for … an alarm…": holds; `Test` exports equal, faults, reaches, ends and capture. **E**.

**Foreign code and the boundary**
- L31 "A function of the program's that crossed into foreign code and came back…": holds by reading; `ern_boundary` changed only `unloaded_text/1`. §8.4 names a function value foreign code gave by the host's name. **E**.
- L32 "The host's crash report of an `on_load` function that raised…": holds, shown (finding KI1). **A**: §11 must except this case.

**Nodes and peers**
- L36 "A node keeps every unit…": holds by reading; `ern_code:load/3` purges only the old copy of a name it loads again. **E**.
- L37 "A peer that a reload removed…": holds by reading; §12.5 (runtime.md:246) states it. **E**.
- L38 "A sender held at the distribution buffer's limit…": read, not run (1 poll in 11). Kind not named: the host's, and not in `otp_bugs.md`.
- L39 "A unit a node already holds, whose foreign declaration calls a module whose file the node's host refuses…": holds by reading. `ern_peer:lacked_module/2` asks only `ern_code:present/1`, that is, loaded or a file found. **Changed in its words**: the cause it quotes is stale (KI8). **C**: `ern_peer:lacked_module/2`.

**`Tcp` and TLS**
- L43 "Nothing in `Tcp` ends a socket … at once": holds; no such export. **E**.
- L44 "A TLS handshake that fails answers `Left(Other(text))`…": holds by reading. The last clause of `ern_tcp:io_error/2` (`ssl:format_error/1`) is unchanged; item 346 changed only the refused files' clauses. **E**.

**`Fs`, `Os` and `Io`**
- L48 "The library has no lock on a file": holds. **E**.
- L49 "`Os` starts no program with a variable … passed on unread": holds; `Environment` is unchanged. **E**.
- L50 "A run that ends while a process of it is inside `Os.start`…": read, not run (3 runs in 30). **D**: otp_bugs 1.
- L51 "`Fs.close` of an address adapted onto a listener's…": holds, shown for a listener. `Fs.close(adapted(listener, fn(m : Fs.FileMsg) = fault("never")))` gives the listener's `Down` `Returned`. The socket's and the program's cases were read: the `{'EXIT', _, ExitReason}` clauses of `ern_tcp:socket_loop/1` and of `ern_os`. **A**: a sentence in E.17.
- L52 "`Os.run` collects all its program writes with no bound…": holds by reading `os.ern:812` (`run`, `collect`). Kind not named. **C**: `Os.run`/`collect`. A bound would change `run`'s type, which is the user's call.

**The rest of the library**
- L56 "`String.trimEnd` finds the text's last grapheme again…": holds, shown. 100,000 ideographs then ten U+3000: 132 ms. With ten spaces: 23 ms. With one U+3000: 42 ms. **C**: `ern_string:last_grapheme/2`.
- L57 "`String.toLower` and `String.toUpper` peak at about 170 times…": holds by reading (`string:lowercase/1`). **D**: 44.
- L58 "A pattern that sets PCRE2's bound…": holds, shown. `Regex.contains("ababc", p)` is `false` under `(*LIMIT_HEAP=1)(a|b)*c` and `true` without the limit. The `internal_error` half was read, not run. **D**: 37.
- L59 "`Regex` has no function that quotes a text…": holds, shown. `\Qa\Eb\E` matches `ab`, not `a\Eb`, and `regex.ern` exports no quote. **E**.
- L60 "`Crypto.sha1` and `Crypto.sha256` take the bytes whole": holds; there are four exports. **E**.
- L61 "`Regex.replace`, `Regex.split` and `Regex.findAll` peak at about 9.5 times…": holds by reading; `regex.ern` changed only in comments. **D**: 43.
- L62 "`Json.parse` peaks at about 39 times its text…": holds by reading. Item 331 rewrote only the error path; a success still goes through `ern_json:decode/1` → `json:decode/3`. Kind not named: the host decoder's cost, not in `otp_bugs.md`.
- L63 "`Markdown.parse` of a paragraph of megabytes peaks at 80 to 500 times…": holds by reading; code unchanged. **C**, undiagnosed: in `libs/markdown`, outside the inline reader.
- L64 "`Markdown.parse` reads a paragraph of megabytes up to 45% slower…": holds by reading. **C**: Markdown's inline reader (`Bytes.get` per byte).
- L65 "A process that holds part of a large binary…": holds by reading. **D**: erlang/otp#11841 and #11840. These are not in `otp_bugs.md`, and their status online was not checked.
- L66 "`String.toAsciiLower` and `toAsciiUpper` of a short text…": holds by reading `mapChars`/`mappedFrom`. Kind not named. **C**: `String.mappedFrom`, a trade-off against a list's memory.
- L67 "`Json.errorText` of a byte-order mark that is not at the text's start…": holds, shown. `" \u{FEFF}1"` gives `unexpected '<EF BB BF>' at line 1, column 2`. **E**.

**The shell** (the shell's Ernest code is unchanged but for two texts and its `use` lines)
- L71 "an interrupt while a startup file's command runs…": holds by reading. `fromFiles` → `perform` takes no message, and the next startup input's `await` takes the interrupt. **A** (KI3), or **C** in `Ernest.Shell.fromFiles`.
- L72 "an interrupt that is the reader's next message after the answer to its first prompt…": holds by reading. The `dropInterrupts()` after `Address.call(given, Prompted, …)` takes it. **C**: `Ernest.Shell`'s start.
- L73 "A `let` at the shell's prompt makes two units": holds by reading; `ern_shell:holder_bound/3` compiles a holder unit beside the input's. **C**: `ern_shell:holder_bound/3`.
- L74 "an input that holds a carriage return before a line feed…": holds, shown. `String.indexOf("a\r\nb", "\n")` and `lastIndexOf` are `None`, and the size is 3. **C**: `Ernest.Shell.Editor.lineStart`/`lineEnd`.
- L75 "a window made narrower…": read, not run (needs a terminal). Kind not named: the terminal's wrapping.
- L76 "a screen of one row…": read. **C**: `Ernest.Shell.Region`.
- L77 "No test runs the shell where the history's trim fails at start": holds; the only case is `history.ern:220`. **F**.
- L78 "…by the host's stat, which holds a file's number in 32 bits": holds (`ern_shell:is_same_file/2`). **D**: 29.
- L79 "After a `:reload` that changes an exported type's hash…": holds, shown (KI4). **C**: `ern_shell:previous_version/4`. Its help is also **B**.
- L80 "`ern shell` reading from a pipe…": holds; the numbers changed (KI13). **C**: `Ernest.Shell.moreLines`, which runs `ern_shell:needs_more/1` over the whole text at each line.
- L81 "An input whose own `send` leaves a fault standing…": read, not run (a flake). Undiagnosed: **F** unless the diagnosis finds the shell at fault.

**Packages and the installation** (`install.ern` and `unpack.ern` changed only in their `use` lines)
- L85 "A package that uses an installed one…": holds. **E**.
- L86 "`ern unpack` removes no leftover … not UTF-8": holds, shown; `Fs.list` of a directory holding `.leaf-\xff` answers `not UTF-8`. **C**: `Ernest.Unpack.Rules.leftoversRemoved`.
- L87 "A run of `ern unpack` ended while it waits for the lock…": holds by reading `ern_exec.c`'s `hold` (the `F_SETLKW` loop at line 1120). Kind not named: the platform's limit, **E** in effect.
- L88 "`ern install` of a directory reads each entry after it lists it…": holds by reading `Ernest.Install.copied`, which takes the kind and mode from the listing, then calls `Fs.open`. Kind not named: §11's trust states it, so **E**.
- L89 "A regular file standing at `share/man`…": holds by reading; `held` tests `nearestThere(manualDirectory())`. **C**: `Ernest.Install.held`.
- L90 "The test … of a directory they may not write changes its mode…": holds by reading `ern_installation:may_write/1`. Not run (needs root). **C**: that function.
- L91 "…cannot remove the copy it kept aside…": holds by reading. **C**: `Ernest.Install.standing`.
- L92 "Where a program's directory has the name of a package it uses…": holds by reading. `ern_code:without_application/1` (`filename:join(Dir, ".")`) and the comment on `ern_build:gives_up_application/2` say so. Not run. Kind not named: **A**, since §11.2/§11.9 are silent on the `dir/.` form.

**The toolchain's other jobs and the editor**
- L96 "`ern doc` over a directory judges … by their files' times": holds; §11.4 states it. **E**.
- L97 "`ern test` over a directory reads each module's `.erc` once": holds by reading (`ern_cli.erl:1451`). **A** (KI2).
- L98 "A source edited during a directory build…": holds by reading `ern_build:build/10`. Its dependencies come from the first parse, and the source is read again and resolved anew. Not run (a race). **C**: `ern_build:build/10`.
- L99 "A compiled form … whose interface holds a value of the wrong shape…": holds by reading; `ern_interface:read/1` says "the values the fields hold are not checked". **E**.
- L100 "…a Dialyzer warning…": read. **D**: 32.
- L101 "A module removed … leaves its manual page": holds by reading. **F**.
- L102 "A module of the toolchain moved … leaves its old `.beam`": holds by reading. **F**.
- L103 "A module of the standard library renamed or removed leaves its `.erc`": holds by reading. **F**.
- L104 "A module of the standard library's own source root built alone reads … with no line under `--verbose`": holds, shown. `ern doc --verbose` of `process.ern` says `read List`, `read Map`, `read Option`, `compiled Process`, and nothing of `Int`. **F**.
- L105 "…records no dependency on a module that a hole or a supplied member alone names": holds, shown. The `deps` of `build/stdlib/process.erc` are `[List, Map]`, with no `Int`. **F**/**C**: `ern_build:build/10`.
- L106 "A list or a tuple literal of more than 256 elements…": holds by reading (`?LONG_LITERAL` is 256). **D**: 45. Its citation is wrong (KI10).
- L107 "The host's compiler takes time … a long chain of bindings": read. **D**: 45.
- L108 "…tens of thousands of distinct string literals": read. **D**: 46.
- L109 "`ern format` of a chain that mixes the operators of one level…": holds, shown. Mixed chains of 2,000, 4,000 and 8,000 terms take 0.28, 0.70 and 1.91 s; 8,000 of one operator take 0.23 s. **C**: `ern_pretty:fits/3` over each operator's group.
- L110 "`ern build --emit-erl` of a deep nesting…": read. Kind not named: the host's `erl_prettypr`, not in `otp_bugs.md`.
- L111 "A doc example of a private declaration is compiled with its module's source…": holds by reading (`ern_examples:where/1` → `inside`). Small run: 20 private examples 0.66 s, 20 exported 0.46 s. **C**: `ern_examples`.
- L112 "In a doc example, a body that begins with `(` straight after a `type`…": holds, shown, `;` case too. **E**. Its quote and count are stale (KI11).
- L113 "The emitter's search for the variables a block's local `fn`s capture…": holds, shown. Chains of 500, 1,000 and 2,000 build in 0.50, 0.93 and 3.65 s. **C**: `ern_emitter`'s capture search.

**The repository's own tests and tools**
- L117 "…`erlang:suspend_process/1` loses it…": holds; its count is stale (KI9). **F**, and **D**: 35.
- L118 "Under `make flakes`, `ern_cli_tests:directory_above_a_beam_test` fails…": holds by reading; the test never unloads `ern_cli_above`. **F**.
- L119 "A test that reads `Process.status` once `ern_waits:calling/1` has answered…": holds by reading; E.21 states it. The list of places was not counted again. **F**.
- L120 "Under `make flakes` with fifteen busy loops…": read. **F**, undiagnosed.
- L121 "`ern_restart_ends_tests:listener_closed_at_each_restart_test_` failed once…": holds by reading `listened_again/2` (`free_port()` once, then listened on at each round). **F**.
- L122 "…the open file's process may link to the `fs` process after it has ended…": holds by reading (`link(Fs)` in `ern_fs:opening/4`). **F**.
- L123 "A test's record of a block it checked names the line after the block's opening fence…": holds by reading (`Line + 1`). An awk scan finds no empty block in `report/`, `guide/` or `tour/`. **F**.
- L124 "`make edits` places a section's lines by `Markdown.located`…": holds by reading `tools/documents.ern`. No carriage return in those three documents. **F**.
- L125 "`ern_rt_tests:closed_callee_returned_test` failed once…": read. **F**.
- L126 "Under the load of seven builds…": read. **F**.
- L127 "`ern_waits:told/1`, `called/3` and `returned/3` set the host's trace pattern…": holds by reading. **F**.
- L128 "A clause or a default for a case the value's shape may rule out…": read; the probes it cites are outside my brief. Its kind is not actionable (see "Kept for an earlier reason").
- L129 "`ern_service_tests`' launchd checks have never run": holds by reading. **F**.
- L130 "The pseudo-terminal harness's screen…": holds by reading `written/2` and `isOnScreen/1` in `pty.ern`. **F**.

**The site**
- L134 "On a window of 260 pixels…": read, not rendered. The footer (`.site-footer`) has no wrap rule and `.page-nav` has no `flex-wrap`, so those two parts hold. Item 339 (eeba463f, 2026-12-21) gave `.article` `overflow-wrap: break-word`, which may now wrap a heading's anchor. **F**; possibly changed in part.
- L135 "A wrapper of a visitor's shell, `site/deploy/shell.sh`, killed before its end…": holds by reading; the file is unchanged since 9c93e9c2. **F**.
- L136 "A visitor's container on the site runs on after its session…": holds by reading. **F**.

##### Lines with stale words, and the fix
- **L39**: the quoted cause `foreign function p_other:f/0 raised error:undef` is stale. Run locally (scratch/KI/l39, a garbage `p_other.beam`), the call prints `M.main faulted: foreign function p_other:f/0: the host cannot load p_other.beam`, from `ern_boundary:unloaded_text/1` (since 3e98e4a7, 2026-11-28). Not run on a peer, but the boundary code is the same there. Fix: quote that cause.
- **L117**: "Two places of `ern_tcp_tests` can meet it" undercounts. Since 2026-12-09 the reaper, which waits on 100 or 1,000 ms timeouts, is also suspended in:
  - `ern_tcp_tests:killed_listener_closes_a_taken_connection_test` (line 509);
  - `ern_rt_tests` at lines 3353 and 5165;
  - `ern_restart_ends_tests` at line 302;
  - `ern_waits:reaper_held/2` at line 507.

  Fix: name them, or say "each suspension of the reaper".
- **L106**: "(§5.1)" cites evaluation order, which says nothing of a long constant literal. Fix: cite §4.6's *constant*, or drop the citation.
- **L112**: the quoted refusal is now longer: `…uppercase name; a type's arguments are written in parentheses, as List(a), and a lowercase name after . names a value`. "757 examples" could not be reproduced: tracked `.ern` files hold 547 ```` ```ernest ```` doc blocks and 527 `// =>` lines. Fix: quote the text whole, and recount or drop the count.
- **L92**: it has no date and no provenance, unlike every other line. Fix: "Met 2026-12-21 by item 342's build", with the log's entry.
- **L80**: 250, 500 and 1,000 lines now take 0.61, 0.83 and 1.84 s, and 2,000 take 6.34 s. That is still quadratic, but the line's 0.9, 2.1 and 7.2 s are out of date (measured on a shared machine).
- **L16**: alone, the checker takes 0.74 s for 4,000 clauses `#(1, k)`, against the line's "0.2 to 0.4 s" (shared machine).
- **L65**: it cites OTP issues that `otp_bugs.md` does not hold, though the file's head says OTP's defects belong there.

##### Findings

###### Defects
- **KI1.** toolchain.md:53 (§11) says "Where the function raised, its report of the process that ran it is not written." Known issues L32 holds. An `on_load` that raises beneath ten calls (scratch/KI/l32, `deep.erl`) prints `=ERROR REPORT==== Error in process <0.144.0> with exit value: {{deep_raise,10},[{deep,f10,1,…},…,{deep,f3,1,…}]}` beside the warning. One that raises at once prints the warning alone. Fix: a §11 sentence that excepts a raise beneath eight or more calls at a unit's load before the launch.
- **KI2.** toolchain.md:229 (§11.2) says "Each module is run as `ern test file.erc` runs it." The code reads each `.erc` once per job (`ern_cli.erl:1451`), which is L97. Fix: a §11.2 sentence saying a directory's run reads each unit once.
- **KI3.** shell.md:260 says keys "before the first prompt are kept, but the interrupt". An interrupt during a startup command is kept and ends the next startup input (L71, by reading `Ernest.Shell.fromFiles` and `await`). Fix: a sentence, or the code drops it.
- **KI4.** L79's refusal (scratch/KI/l79, shown) is `` `<` needs Epx$1.Msg.compare, and Epx$1.Msg has no compare ``, with `help: hold it in a type of your own that declares compare; …`. The type derives `compare`, so both the error and the help's first half mislead. Fix: say that a previous version's member is out of reach, not absent (`ern_shell`'s previous-version help).
- **KI5.** E.17 is silent on L51 (shown). Fix: a sentence on what `Fs.close` does to an address that is no open file's.

###### Clarity
- **KI6.** Twelve lines name no kind: 14, 21, 24, 38, 52, 62, 66, 87, 88, 92, 110, 128. Fix: give each its word: decided, OTP's, or the module and function.
- **KI7.** The stale words above: L39, L117, L106, L112, L92, L80, L16, L65.

##### Kept for an earlier reason
- L25 and L26 were written while E.24 and E.21 were silent. Both sections now state them (and L119's "E.21 allows"). They can go, or be marked decided.
- L101's report half is now §11.4's "No run removes a page"; what is left is the Makefile's.
- L128 is a count from MVP 4.4's hunt whose reports lie outside the repository. It is in no shape a later item can take.

##### Writing Ernest
Nothing in it was harder than one refusal. Each refusal I met carried a help with the fix: `->` before a result type, `()` for `Unit`, `|` between clauses, `;` between local `fn`s, a qualified name in an exported example. A private `main` builds, and is refused only by `ern run`.

##### What I read, and what I did not
- **Read**: the file, its diff, the code of each line at 4c0a1070, and the report sections the lines cite.
- **Run**: the programs named above, one at a time, in `scratch/KI` (2.3 MB, no large files). No process of mine is left, and the clone's `git status` is clean.
- **Not run**: the lines that need load, a flood, a race, a terminal, root, a peer or gigabytes: L21–23, 26, 38, 50, 57, 58's second half, 61–65, 75, 81, 87–92, 98, 107, 108, 110, 117–128. Those were read only.
- **Not rendered**: L134's site.
- **Not opened**: the log, the plan, `probes/mvp44_item8`, and the OTP issues online.

### C1: the front end (Opus xhigh)

C1's list: the front end (lexer, parser, formatter, Emacs mode, emitter) of Ernest 0.16.0 at 4c0a1070

I worked from the clone. Every program below was run from scratch/C1 with CLONE/bin/ern, or with an Erlang probe module (scratch/C1/bin/probe.erl) that calls ern_parser:parse_string/2 and parse_example/1. No node, shell or process of mine is left running, and I made no large file.

##### Defects

**C1.** A doc block inside a doc example's body gets the wrong code.
- **Place:** src/toolchain/parser/ern_parser.erl:497-531 (example_declarations/2, body_place/1).
- **Quote:** "Report §2.2: a doc block before the body documents nothing, and a `//!` is refused wherever an example holds one."
- **What is wrong:** A `///` or `//!` inside an example's body, or inside a call's brackets, is refused as `unexpected-token`, "expected an expression instead of a doc block". §2.2 and Appendix I make it `detached-doc-block`, and the same text in a module gets that code. body_place/1 hands the tokens to statements/3, which knows no doc token. So `// refused: detached-doc-block` cannot be written for this case.
- **Shown:**
  - `ern test` on an example `1;\n/// D.\n2\n// refused: detached-doc-block` gives: `failed: expected the refusal detached-doc-block, got 25:1: [unexpected-token] expected an expression instead of a doc block`.
  - The probe gives:
    - `[example] 1;\n/// D.\n2` → `'unexpected-token' expected an expression instead of a doc block`, no help.
    - `[example] 1;\n//! D.\n2` → the same.
    - `[example] f(\n/// D.\n1)` → the same.
    - The module `fn f() : Int = {\n 1;\n /// D.\n 2\n}` → `'detached-doc-block' a doc block documents nothing here`.
- **Fix:** run check_docs_attached/1 over the body's tokens in body_place/1, or refuse a `doc` or `module_doc` token there with doc_documents_nothing/1 or module_doc_misplaced/1.

**C2.** A `//!` at the head of a prompt input or a doc example gets a help that sends the user back to where it already stands.
- **Place:** ern_parser.erl:372-374 (module_doc_misplaced/1).
- **Quote:** "a `//!` line stands at the head of a module, before its first `use`, declaration and `///`; a comment is written `//`".
- **What is wrong:** §2.2 refuses a `//!` "in an input at the prompt or in a doc example". When the `//!` is at the input's or the example's head, the help says to put it at the head, which is where it already stands. §11.5 states neither detached-doc-block help, so the report is silent here.
- **Shown:**
  - `[example] //! M.\n1` → `'detached-doc-block' a doc block documents nothing here`, help `"a `//!` line stands at the head of a module, before its first `use`, ..."`.
  - `parse_string("//! M.\nlet x = 1", [input])` → the same.
  - `ern test` on such an example → `failed: 4:1: [detached-doc-block] ... a `//!` line stands at the head of a module ...`.
- **Fix:** in the `text` and `input` readings and in examples, give a help like "an input and an example have no module doc block; a comment is written `//`". §11.5 should gain both helps.

**C3.** A module written for 0.15.0 changes meaning silently.
- **Place:** report language.md §2.2; ern_lexer.erl doc_block/6.
- **Quote:** 0.15.0's §2.2 read "The first doc block before the first declaration, with a blank line after it, is the module's documentation." 0.16.0 joins `///` lines "whatever blank lines and comments stand among them".
- **What is wrong:** A 0.15.0 module's doc block still builds with no diagnostic. Its text becomes the first declaration's doc, joined to that declaration's own. This is correct by the new §2.2, but a user who moves to 0.16.0 is told nothing. I did not read CHANGES.md, since the brief does not name it, so I do not know whether a line there covers this.
- **Shown:** src/old.ern is `/// The module, as 0.15.0 wrote it.\n\n/// One.\nexport fn one() : Int = 1`. `ern build` exits 0. `ern doc` gives `# Ernest module Old` with no module text, then `## Old.one ... The module, as 0.15.0 wrote it.\nOne.`
- **Fix:** a CHANGES.md line telling users to write `//!`. This is the user's call; a diagnostic would contradict §2.2.

**C4.** The Emacs mode indents the line after `x + /* a */ // b` wrongly.
- **Place:** editors/emacs/ernest-mode.el:327-349 (ernest--code-line-end).
- **What is wrong:** When a block comment is followed by a `//` comment on the same line, the code is taken to end after `*/`. The line is then not seen as ending in an operator.
- **Shown:** a batch Emacs (scratch/C1/cle.el) on a copy of the mode:
  - For `x + /* a */` and for `x + // b`, the code ends at `x +` and the next line is indented to 8.
  - For `x + /* a */ // b`, the code ends at ` */` and the next line is indented to 0.
  - `ern format` puts that next line at 8.
- **Fix:** after forward-comment over a block comment, skip spaces. If a line comment opens there, set end to the start of the block comment, not to the line comment.

##### Clarity

**C5.** §11.5's import rows are in the wrong order.
- **Place:** report toolchain.md:527-528, in the §11.5 table.
- **Quote:** row 527: "the name `import` or `open` where the parser expects a declaration, …". Row 528: "… before two or more type names joined by `.` …".
- **What is wrong:** The table applies "the table's first row that fits" (line 483). `import Libsodium.SecretBox` fits row 527 first, so row 528 can never apply. The code rightly gives row 528's help.
- **Shown:**
  - `import Libsodium.SecretBox\nfn f() = 1` → help "there is no `import`: write `use Libsodium.SecretBox`, and `SecretBox` then names it".
  - `import Io\nfn f() = 1` → help "… a module is named where it is used, as `List.map`".
- **Fix:** put row 528 before row 527.

**C6.** An Erlang-style closing `.` before a module call lost its help. This is arguable, so it goes to the user.
- **Place:** report toolchain.md:515; ern_parser.erl:1750-1760 (is_after_closing_dot); the test a_closing_dot_test.
- **What is wrong:** 0.15.0's test expected the closing-dot help for `{ Io.println("a").\n Io.println("b") }`. 0.16.0's test asserts `undefined`, and row 515 lists no type name. A type name after a `.` that follows a call can never be selected, so the help would hold whatever the line breaks.
- **Shown:**
  - `fn f() = { Io.println(1).\nIo.println(2) }` → `expected `;` or `}` instead of `.``, help undefined.
  - `fn f() = Io.println(1).\nIo.println(2)` → `expected a declaration (...) instead of `.``, help undefined.
- **Fix:** add to row 515 "a type name after a `.` that follows an expression other than a qualifier", and give the help in is_after_closing_dot.

**C7.** `ern format` never lays out a §11.2 example that has `use`s or declarations.
- **Place:** report toolchain.md §11.6, on examples; the formatter's example layout.
- **Quote:** "each Ernest example in it that parses as a module or as a function's body is laid out".
- **What is wrong:** §11.2's form, a module's `use`s and declarations followed by a body, is neither a module nor a function's body. So an example that has uses or declarations is never laid out.
- **Shown:** in a doc block, `use   Lib.Box\nBox.open( 1 )` and `fn d(x)  =  x * 2\nd(...)` are left as written. `Box.open( 1 )` alone becomes `Box.open(1)`.
- **Fix:** §11.6 names §11.2's example form, and the formatter lays it out through parse_example.

**C8.** The report does not say where a comment between a doc block and its declaration goes.
- **Place:** report §11.6.
- **What is wrong:** §11.6 covers a comment among a doc block's lines and one above a block, but not one below it. The formatter's choice, which drops the blank lines, is unstated.
- **Shown:** `/// F.\n\n// note\n\nfn f() = 1` formats to `/// F.\n// note\nfn f() =\n    1`, and formatting that again leaves it unchanged.
- **Fix:** add a sentence to §11.6.

**C9.** Two guards in declaration/4 can never be false.
- **Place:** ern_parser.erl:654 and 658.
- **Quote:** `Starts = case not Export andalso First andalso Doc =:= undefined of`, and `After = case Doc =:= undefined andalso not Export of`.
- **What is wrong:** check_placed_docs/1, and example_declarations/2 for examples, refuse every doc block that is not followed by a declaration's word. So the catch-all branch never sees `Doc` set. The `After` guard was live in 0.15.0, when `type` was a positional ident; the `Starts` guard is new and was dead from the start.
- **Shown:** I mutated both to drop `Doc =:= undefined`, compiled the copy in scratch/C1/mut and ran ern_parser_tests. 111 passed and 1 failed, the same as unmutated; the failure is the cwd-dependent ast_coverage_test, see the tests section. `/// D.\nfoo` still names "a `use` or a declaration", because the earlier_error path parses without doc tokens.
- **Fix:** drop both `Doc =:= undefined` conjuncts.

**C10.** A lookahead and a comment left from when `type` was read by its position.
- **Place:** ern_parser.erl:451-452 (is_type_head) and the comment at 323-324.
- **Quote:** "`type` begins a type's declaration only before a token that may follow it in one (report §2.4)".
- **What is wrong:** 0.15.0 had `is_type_head([{ident, _, type} | Rest])`. `type` is now reserved, and §2.4 no longer reads it by position, so the lookahead has no reason left.
- **Shown:** I mutated it to `is_type_head([{type, _} | _]) -> true`. ern_parser_tests and ern_format_tests gave the same results as unmutated: 111 passed with the 1 cwd failure, and 73 passed.
- **Fix:** `is_type_head([{type, _} | _]) -> true`, and drop the comment's clause.

**C11.** One concept goes by three names, and the parse/2 comment reads as four readings.
- **Place:** ern_parser.erl:33-36, 68-79.
- **What is wrong:**
  - The option `no_module_doc`, the Reading `text` and the comment's "a text with no page" are one concept, used only by ern_examples:703.
  - parse/2's comment lists "a `module`'s, a `text` with no page, a doc example, or an `input` at the prompt", which reads as four readings. There are three atoms.
  - `module` is both a Reading and a Within, with different sets beside it.
- **Fix:** use one name, for example `example`, for the option and the Reading. Write the comment as "a `module`'s, a doc example's `text`, which has no page, or an `input`".

**C12.** The Emacs mode does not color `use` across a line break.
- **Place:** ernest-mode.el font lock, `("\\_<\\(use\\)[ \t]+[A-Z]" 1 ...)`.
- **What is wrong:** `use\n    Net.Http` is a `use`, since §2.1 says line breaks never decide meaning, but `use` is not colored.
- **Shown:** batch Emacs (scratch/C1/face.el): `use Net.Http` gets font-lock-keyword-face; `use\n    Net.Http` gets nil.
- **Fix:** `[ \t\n]+`, or leave it, since `ern format` joins the line.

**C13.** Three comments restate the report's sentences instead of saying why.
- **Place:** ern_parser.erl:1750-1754, which copies §11.5's row 515 word for word; ern_parser.erl:481-484, from §11.2; ern_format_tests.erl:1402-1405, from §11.6.
- **What is wrong:** they say what the report says, which code_style.md:19 does not ask of a comment ("says why and cites"), and they will drift when the report changes.
- **Shown:** the listing restated.txt, read beside the report.
- **Fix:** cite the row, and say only what the code adds.

##### Places the language made it harder

None met. I wrote only small probe programs.

##### Left from an earlier milestone

- C10: the is_type_head lookahead and its comment.
- C9: the `Doc =:= undefined` guard on `After`.
- The removed closing-dot help in C6 came from the rule that "a line break decides". Its removal is consistent with §2.1, but it took the type-name case with it.

##### Changed behaviors against the report, all checked with ern or the probe and in agreement

- **The four reserved words:** `type`, `export`, `abstract` and `foreign` are refused in every name place, each with `reserved-word`: let, a parameter, a field, a selection, a hole, a type parameter, a type, a pun, a pattern field and a fn name.
- **A declaration's word after an expression:** on one line, a declaration after a body builds. After `g(1\n`, `x +\n` or `let y = x\n` in a block, it is refused per Appendix A and row 515.
- **A `.` at a line's end:** `r.\n size` and `r.\nsize` select; `fn answer() : Int = 42.\nexport fn …` gives reserved-word with the closing-dot help.
- **A doc block across blank lines and comments:** `//!` and `///` across blank lines, `//` and `/* */` form one block, as `ern doc` shows. The formatter keeps the comments and is stable on its own output, CRLF input included.
- **`use` in each place:**
  - It is accepted at the head, after `//!`, across a line, and before a declaration on its line.
  - It is refused after a declaration, in a block and under `export`, each with §11.5's help.
  - It is refused under `///` and between `use`s as detached-doc-block.
  - It is an identifier elsewhere.
  - An input `use Lib.Box\nlet x = 1` parses.
- **ern doc on a module with a `use`:** works (scratch/C1/p/ex2).

##### Tests

- **Runs:**
  - ern_lexer_tests: 56 of 56 pass.
  - ern_format_tests: 73 of 73 pass.
  - ern_parser_tests: 111 pass, and two fail only because they read files relative to the repository root: ast_coverage_test (enoent), and the examples_parse_test_ generator (`length(Files) >= 12`). Not defects.
  - Emitter: foreign_quoted_names_test, foreign_unloadable_test, words_read_by_position_run_test and docs_chunk_test pass.
  - Emacs (on a copy beside a link to the clone's src): color, editing and half_typed pass; reindent moves 0 of 46 lines.
- **Tests that do fail when their change is taken out (mutation runs):**
  - Without the `//!` in comment-start-skip, editing.el fails twice: "M-j continues //!" and "M-q fills //!".
  - Reverting ernest--code-line-end moves 1 line in reindent.el.
  - Treating a `module_doc` like a `doc` in check_placed_docs fails module_doc_block_misplaced_test.
- **New by construction:** the new lexer, parser and formatter tests for `//!`, `use` placement and `use` layout test forms 0.15.0 did not have, so they fail without the change by construction. Of these I reasoned through, without mutating: uses_test holds `tight`, comment_above_doc_block_test holds `comment_above`, and the_token_after_a_dot_test holds the `use Lib.` dot ending.
- **ern_docs `documented(#use{}) -> false`:** held by every build of a module with a `use`, since ern_compile:100 builds the docs chunk on each compile. Without the clause, doc_exported/1 has no `#use{}` clause and raises function_clause; I reasoned this from the code and did not run that mutation.
- **No test holds:** C9's guards and C10's lookahead, both dead. The example-body doc block (C1) is untested and wrong.
- **foreign_quoted_names_test:** it comes from item 337, a typechecker change outside this part. I did not check whether it fails without that change.
- **Listed clones:** ern_parser_tests.erl:480-499 against 1960-1982, and 2903-2930 against 2946-2973, are tables of assertions in one shape. There is nothing to share between them.

##### What I read and what I did not

- **Read:**
  - Both briefs.
  - The whole diff.
  - The sizes, clones and restated listings; slowest has nothing for this part.
  - language.md §2.1-2.6, §4.2 and Appendix A; toolchain.md §11.2 (examples), §11.4, §11.5 (whole), §11.6 and Appendix I's codes for this part; shell.md §11.2.2 Inputs.
  - docs/code_style.md, and the compiler group of docs/code_glossary.md.
  - The changed functions whole, and their callers:
    - ern_lexer.erl lines 1-360 and the RESERVED list;
    - ern_parser.erl: the head, docs, declarations, examples, dot and help paths;
    - ern_format.erl: the trivia, uses and doc-block layout;
    - ernest-mode.el: the changed functions;
    - ern_docs, from documented/1 to doc_of/1;
    - ern_shell.erl callers at 760-800 and 1095-1120;
    - ern_examples.erl 593-617 and 690-715.
- **Not read:** the log, the plan, CHANGES.md, other readers' material, the rest of ern_emitter.erl, ern_pretty, the Emacs indentation internals beyond the changed functions, and typing.el, lint.el, flatten.el and format.el, which I did not run.

### C2: the checker (Opus xhigh)

C2: the checker (`src/toolchain/checker/` and its tests), Ernest 0.16.0 at 4c0a1070

I ran every program below with `CLONE/bin/ern` from my scratch directory, `scratch/C2`. In the `t1` tree, `lib/box.ern` exports `type Key = Key(Int)` and `seal`, `lib/box/inner.ern` exists, `top/box.ern` exports `open`, and the module under test is `top/app.ern` (Top.App), built with `ern build .`.

#### Defects

**C2-1. The help asks for a `use` the module already has, and following it gives a second error.**
- Place: `ern_resolve.erl:574-581`, `names_declaration/4`.
- Quote: `"write `use " ++ ern_namespace:text(Form) ++ "`, and `"`.
- What is wrong: the help is always computed with no `use` in force (`target_form/2` passes `#{}`). Where the module already writes the `use` of the declaring namespace, the help tells the user to write it again. Doing so is refused as `duplicate-use`. §11.5 does not cover this case. A first user meets it: someone who writes `use Lib.Box` and then adds `use Lib.Box.Key` to name the type alone.
- Run:
  ```
  use Lib.Box
  use Lib.Box.Key
  ```
  printed `[use-of-declaration] Lib.Box.Key is a type, which no `use` names` with `help: write `use Lib.Box`, and `Box.Key` then names it`. Writing that `use` gives `[duplicate-use] Lib.Box has two `use`s`. At the prompt the same help appears after a session `use Lib.Box`.
- Fix: where the module's (or session's) `use`s already name the declaring namespace, the help writes the name it has under them, `` `Box.Key` names it ``. §11.5 needs that sentence; it goes to you first.

**C2-2. Under a `use`, a typo loses the nearest-name help. The code follows the report here, so this one is your call.**
- Place: `ern_resolve.erl:437-440`, and §11.5: "A help line that §4.2 gives the refusal stands in its place".
- What is wrong: wherever a namespace of the `use`'s last segment exists nearer or at the root, every unknown name under the target gets §4.2's "hidden" help instead of the nearest name.
- Run: `use Lib.Box` then `Box.sael(Box.Key(1))` printed `help: Box here is Lib.Box, which this module's `use` names; write `Top.Box.sael` to reach Top.Box`. With no hidden namespace (the same input at the prompt) it printed `help: the nearest name Lib.Box exports is `Box.seal``.
- Fix (recommendation): let the nearest-name help stand where the target exports a near name, and §4.2's help otherwise. Principle: the user's likely mistake comes first.

**C2-3. `use Prelude.Some` gets a help that is itself refused.**
- Place: `ern_resolve.erl:582-585`.
- Quote: `shortest(Declaring, OwnNamespace, Uses, IsNamespace) ++ [Name]`.
- What is wrong: for `Declaring = ['Prelude']` the help writes `Prelude.Some`. §11.5 requires code a diagnostic writes to be in its shortest resolving form, which is `Some`.
- Run: `use Prelude.Some` printed `help: `Prelude.Some` names it without a `use`` (the same happens for `use Prelude.Option`). Writing `Prelude.Some(1)` then printed `[overqualified-name] Prelude.Some is written only where the module hides the prelude's Some` with `help: write `Some``.
- Fix: write the prelude's name plain unless the module declares that name.

**C2-4. With two nested targets, the help names the wrong `use`.**
- Place: `ern_resolve.erl:437-440`.
- Quote: `[Target || QualifiedName =/= undefined, Target <- maps:values(Uses), lists:prefix(Target, Namespace)]`.
- What is wrong: the first prefix in map-key order wins, not the target the name was written through.
- Run: `use Lib.Box`, `use Lib.Box.Inner`, then `Inner.nope` printed `help: Box here is Lib.Box, which this module's `use` names; write `Top.Box.Inner.nope` to reach Top.Box`. With `use Lib.Box.Inner` alone there is no help. Whether it goes wrong depends on the alphabetical order of the last segments.
- Fix: take the longest target that is a prefix of the namespace.

**C2-5. The help is false where another `use` hides the declaring namespace.**
- Place: `ern_resolve.erl:582-585` and `shortest_form/4` at Index 1. It only happens when built on purpose.
- Run: with root `stack.ern` (`export type Item`) and `other/stack.ern`, the module `use Other.Stack` / `use Stack.Item` printed `help: `Stack.Item` names it without a `use``. Writing `Stack.Item` then printed `unknown type Other.Stack.Item`.
- Fix: give no help where a `use` hides the first segment of the form that `shortest/4` returns.

**C2-6. Naming another module's private type sends the user to a private-name error.**
- Place: `ern_typecheck.erl:472-479`, `env_kind/2` ("a private one among them").
- Run: `use Lib.Box.Hidden` (where `Hidden` is private) printed `help: write `use Lib.Box`, and `Box.Hidden` then names it`. Following it printed `[private-name] Lib.Box.Hidden is a type Lib.Box keeps private`. The report says nothing on this case.
- Fix: refuse the target as private, with the private refusal's own help; this needs a report sentence.

**C2-7. Targets naming a type are treated inconsistently (low).**
- Place: `ern_resolve.erl:593-595`; `ern_typecheck.erl:462-466`.
- Runs:
  - `use App.Foo` in Top.App, which declares `Foo`, printed `Top.App.Foo is a type…`. §11.5 prints a module's own type plain.
  - `use Foo` (the module's own type) printed `no module Foo under the source root or on the load path`.
  - `use Reply` printed `Reply is a type, which no `use` names`.
- Fix: print the module's own type plain, and treat a one-segment own type as `use Reply` is treated; the report should decide which.

#### Clarity

**C2-8. The `ern_resolve` header restates the report, and one claim in it no longer holds.**
- Place: `ern_resolve.erl:1-19`. It is the only restated-listing hit in my part that this release wrote (33 words of §4.2).
- Quote: "the root … is asked of only for the help of a name unknown".
- What is wrong: `IsNamespace` now asks the roots about a target's tree (`held/3` probing `Lib.Box.Inner`, and `use_target/6` calling `IsNamespace(Target)`).
- Fix: cite §4.2's *Qualified lookup*, and say the roots are asked about a target's tree.

**C2-9. A comment cites the wrong arity.** `ern_resolve.erl:416` says "(use_hidden/4)", but `use_hidden` takes 5 arguments. Fix: write /5.

**C2-10. `Target` names two things.** The glossary makes a target "the type names as written", and `resolved/3:70` and `resolution()` use it that way. But `uses()` values, `held/3` (`Targets = maps:values(Uses)`), `shortest_form`, `out_of_reach`, `use_hidden` and `ern_typecheck:use_target(Target, …)` all use `Target` for the resolved namespace. Fix: use `Namespace` (or `TargetNamespace`) for the resolved one.

**C2-11. `Uses` and `First` each name several things.**
- `ern_resolve.erl:528-529`: `Uses = [Use || #use{} = Use <- Declarations]` is a list of `#use{}` records, sitting beside `uses(Uses)`, which is the map that every other `Uses` in the code and the glossary names.
- `First` is a segment in `qualifier_resolved`, a `#use{}` at `:548`, and a namespace in `given_twice`.
- Fix: rename the list `UseNodes`, and the `#use{}` at `:548` `Earlier1`.

**C2-12. Some names do not say what their value or work is.**
- `used_checked/8`: it refuses a `use` or checks; suggest `use_refused_or_checked`.
- `use_target/6` answers a kind; suggest `target_kind`.
- `ern_typecheck:named/3` (`:3601`) is the foreign implementation's outcome; suggest `implementation_named`.
- `-type named()` sits beside the internal `named/6` in `ern_resolve`; suggest `target_kind()`.

**C2-13. `Namespace` where the glossary wants `OwnNamespace`.** `ern_typecheck.erl:434,453` (`use_target`, `declared_kind`) use `Namespace` for the module's own namespace beside a name's. Fix: `OwnNamespace`.

**C2-14. One predicate is written twice.** `ern_typecheck.erl:446-448` `is_prelude_namespace([Name])` has the same body as `ern_prelude:is_type_module/1`. Fix: `T =:= ['Prelude'] orelse ern_prelude:is_type_module(T)`.

**C2-15. The `uses()` map is built twice.** `ern_resolve.erl:435-436` rebuilds it with the same expression as `uses/1` ("first of two that give one segment"). Fix: one helper from `{Segment, Namespace}` pairs.

**C2-16. A case computes a list and then mostly ignores it.** In `ern_resolve.erl:539-552`, `case [Given || …] of _ when length(Short) =:= 1 -> …; _ when … ->` builds the duplicates list, and its first two clauses do not look at it. Fix: make the three checks in order, in plain sequence.

**C2-17. Positional booleans.** `ern_typecheck.erl:481-484`: `kind_of([Bool, Bool, Bool])` makes the reader count positions. Fix: a `case`/`if` that answers the kind directly in `declared_kind` and `env_kind`.

**C2-18. The help text does not parse.** `ern_typecheck.erl:3537-3538` reads "…as `module:function/1`, a name Erlang quotes between single quotes". Fix: "…as `module:function/1`, each written as Erlang writes an atom, `'Elixir.String':'valid?'/1`". It is a help text, so it goes to you.

**C2-19. A type comment is incomplete.** `ern_resolve.erl:36-39`, `-type is_namespace()`: it is also asked of a target itself (`use_target/6`), not only of namespaces under one.

**C2-20. One word used for different things.**
- `Place` in `ern_resolve` (the writer's `{OwnNamespace, Uses, IsNamespace}`) shares its word with §5.2's `#place{}` in `ern_typecheck`.
- In `use_hidden`, `Written` is a help string, while everywhere else in the module it is a written qualifier.
- Fix: rename them `Writer` and `Code`.

**C2-21. A test comment tells history.** `ern_typecheck_tests.erl:3216-3217` says "which the checker took bare as a function before". Fix: state the rule only.

**C2-22. A field doc omits a part (written before this release).** `ern_typecheck.erl:58`: the `receives` doc says "its span and that type", but each entry also holds the function that the changed `undetermined/6` reads.

#### Where Ernest made the work harder

Nothing of substance. I wrote only small programs. An Erlang escape inside an implementation needs a raw string, and the refusal's help said so.

#### Kept because nothing broke

- **`check/5`** (`ern_typecheck.erl:485-497`). Its doc says it checks an input "as written". Inputs now go through `check/7`; the only non-test caller left is the shell's `$Signature` check, which has no declarations. The tests at `ern_typecheck_tests:784,4656,8895` and `ern_canonical_tests:573` still use the old path. Fix: have those callers use `check/7`, and drop `check/5`.
- **`out_of_reach/5`** is a one-line wrapper for one caller (`ern_build`). Fix: that caller passes `module` to `/6`.

#### Changed behaviors against the report

I checked each by a run, with the exceptions above:
- §4.2 *`use`* ¶1–¶5 (target naming, resolving without the `use`s, shortest form, written longer, hiding, beside a type): agree.
- §11.5 `use` refusals: agree, except C2-1, C2-3, C2-5, C2-6 and C2-7.
- §11.5 forms under a `use` (`write `Box.Key(...)``, `missing Box.Key(_)`): agree.
- §4.8 `receive` at the prompt: agrees.
- §11.5 Unit-callee help (`statements are separated by `;``): agrees.
- §8.4 quoting: agrees. 50,000 random quoted atoms gave 0 differences from `erl_scan`, and an end-to-end run of `'lists':'reverse'/1`, `erlang:'+'/2`, `erlang://2`, `erlang:band/2` and `erlang:'\x{62}and'/2` printed `[3, 2, 1] 3 0.25 2 2`.
- `lists:+/2` is accepted bare. §8.4's "an operator that `erlang` exports" can be read either way.
- The malformed-implementation help text is stated by no sentence of the report.

#### New tests: would each fail with its change taken out?

- **Fail:** `use_resolution_test`, `use_left_out_test`, `erlang_operators_test`, `quoted_implementation_test`, the new `unit_implementation_test` assert, `a_unit_callee_test`, `a_capital_local_test` (it holds the lexer's reserved `type`), and the help assert of `foreign_implementation_name_test`.
- **Mixed:** in `operator_implementation_test`, the `'+'`, `+++` and `<-` asserts fail; `erlang://2` passed before too.
- **Pass either way:**
  - The eight white-space and arity cases of `foreign_implementation_name_test` passed before too; they guard the new reader.
  - `one_declaration_error_test` holds behavior this release did not change: commit 448451a1 added the sentence and the test, with no checker code.

#### Changed behaviors no test holds

I applied five mutations together: a prelude namespace as a target; the own-type and one-segment-type help; the root-hiding help through a `use`'s target; `use_hidden` staying silent when nothing is hidden; and a private declaration as a target. With all five in, the 540 checker and canonical tests and 9 cli `use` tests still passed. By reading, no test covers the session's `use`s in the forms of a help at the prompt, and none covers the nested targets of C2-4.

#### What I ran, read, and did not read

- **Ran:** all of `ern_typecheck_tests` (495 passed), `ern_canonical_tests`, `ern_error_code_tests` (4 passed, with the clone as working directory), and 9 cli `use` tests, all as their own Erlang runs.
- **Read:**
  - the diff whole and `ern_resolve.erl` whole;
  - the changed functions of `ern_typecheck.erl` whole;
  - their callers in `ern_build` and `ern_shell`;
  - the new tests, and the cli and shell `use` tests;
  - §4.2, §8.4, the `use` and help parts of §11.5, the `use` sentences of §11.2, §4.8's sentence on `receive`, and Appendix I;
  - `docs/code_style.md` and the glossary's compiler group.
- **Not read:** the rest of `ern_typecheck.erl`, the builder and shell beyond those callers, the rest of the cli and shell tests, the log and the plan. I ran no shell tests and not the whole cli suite.
- **Cleanup:** I removed the 27 directories my first run left in `/tmp`, plus my beams and test directories. No process of mine is left.

### C3: the runtime and the nodes (Opus xhigh)

C3: the runtime, its C helper and the nodes, in Ernest 0.16.0's release review (clone at 4c0a1070, compared with v0.15.0)

I found two defects in the changed code, plus one older gap that the release's new E.18 sentence exposes. The rest are clarity items. Every program below ran with the clone's `bin/ern`, and the programs are in `/home/jocke/.claude/projects/-home-jocke-src-ernest/probes/release_0160/scratch/C3`. Nothing I started is still running, and there are no large files.

##### Defects

**C3-1. A handshake over an encrypted key answers the host's term, with no file name.**
- **Where:** `src/runtime/ern_tcp.erl:1926-1978` (`io_error/2`, `refused_file/3`), reached through `handed_over/4` at line 1044. The comment at `refused_file` says "for any other reason of a key's `not a key`, never the host's reason, which may hold the key".
- **What is wrong:**
  - E.18 (`library.md:762`) says "Such a handshake fails with what `listenTls` answers for the file". E.1 (`library.md:261`) says such a text holds the file's name.
  - At a handshake, the host's ssl reads the key with password `undefined`. For an encrypted key, `public_key:pem_entry_decode` raises something other than badmatch.
  - In that case `ssl_config:file_error/2` throws a bare `{keyfile, Reason}`, not `{options, {keyfile, File, Reason}}`.
  - `io_error/2` has no clause for the bare shape, so it falls through to `ern_io:other/2` and the host's term.
- **Program:** `handshake_files.ern`. It listens over copies of a good pair, copies a broken key over the key file, calls `ssl:clear_pem_cache/0` through a foreign fn, connects with `connectTls`, then reads the accepted socket. It printed:
  ```
  hs_enc first read: Io.Other("{keyfile,badarg}")
  hs_enc listenTls now: Io.Other(".../hs_enc.key: not a key")
  hs_legacy first read: Io.Other("{keyfile,function_clause}")
  hs_legacy listenTls now: Io.Other(".../hs_legacy.key: not a key")
  hs_garbled first read: Io.Other(".../hs_garbled.key: not a key")   (for comparison: this case is right)
  ```
  `hs_enc` is a PKCS#8 key encrypted with `openssl pkey -aes256`; `hs_legacy` is from `openssl genrsa -traditional -aes128`. Each case's next read answered `Io.Closed`. `listenTls` refuses an encrypted key at start, so a user meets this only after rotating a running listener's key file to one with a passphrase.
- **Fix:** give the accepted socket the listener's key file (`listening/1` has it), and answer a bare `{keyfile, _}` as `file_other(KeyFile, "not a key")`.

**C3-2. A peer's utilization answer is held unchecked, while a telling is checked.**
- **Where:** `src/runtime/ern_peer.erl:465` (`{Utilization, Interval} when is_float(Utilization) -> ok = hold_answer(...)`), against `src/nodes/ern_gateway.erl:161`, where a telling must have `Utilization >= 0.0` and `Interval >= 1`.
- **What is wrong:**
  - Both paths write the same row of `ern_utilizations`.
  - The answer's interval and range are never checked, so a negative utilization is held and then picked as the least busy peer.
  - E.27 (`library.md:1260`) says a utilization is "0.0 or above".
  - An interval that is not an integer is held too and lists in `Peer.utilizations()`. `pick/0` skips it, because a list-comprehension filter that raises counts as false.
- **Program:** a fake peer gateway (`fake_gateway.erl`) on a node without epmd, answering `{-2.0, 5000}`, asked by `ern_peer:utilization/2` on the clone's code path. It printed:
  ```
  ask: {'Right',-2.0}
  held: [{<<"b">>,-2.0,3}]
  pick: {picked,'b@127.0.0.1',<<"b">>}
  ```
  Answering `{0.5, foo}` gave `held: [{<<"b">>,0.5,3}]`. Only a misbehaving peer with a listed key can do this.
- **Fix:** guard the pair as the telling is guarded: `is_float(U), U >= 0.0, is_integer(I), I >= 1`. Anything else becomes `Left(Unreachable)` or is treated as unreadable.

**C3-3. `listenTls` takes a certificate file whose certificate does not decode.** This is older behavior in unchanged code (`listening/1`, `is_another_key/2`), but the new E.18 handshake sentence touches it.
- **What is wrong:** the host checks only that a `Certificate` PEM entry exists, and `is_another_key/2` passes any decode error. Each handshake then fails with an unrelated alert, and the report does not cover this case.
- **Program:** `garbled_cert.ern` (DER cut by 8 bytes). It printed:
  ```
  first read: Left(Io.Other("TLS server: ... Illegal Parameter illegal_parameter_in_client_hello"))
  connectTls: Left(Io.Other("TLS client: In state hello received SERVER ALERT: Fatal - Illegal Parameter"))
  ```
  `listenTls` itself answered `Right`. A first user is unlikely to meet this.
- **Fix:** have `listenTls` answer `cert.pem: no certificate` where the first certificate's DER does not decode.

##### Clarity

**C3-4. `Handed` clashes with the glossary, and one value has two names.**
- `ern_tcp.erl:261-263` uses `{go, Handed}` and `Loop(MonitorRef, Held, Handed)`. The same value is `Start` in `socket_process`'s Loop (line 1022) and the writer's fourth argument.
- The glossary's **Handed** means a kept process's messages.
- `handed/2` (line 282) and the atom `handed` (line 320) repeat `handed_over/4`'s second clause.
- **Fix:** name it `Start` throughout, and hand the listener's socket over through `handed_over/4`, dropping `handed/2` and the listener Loop's unused third argument.

**C3-5. `told_utilization/1` and four comments still say "told" only.** Since this release the rows are told or answered.
- `ern_peer.erl:495`, named `told_utilization`, has the comment "The utilization a peer last told" (line 492).
- Line 16: "the utilizations its peers told it".
- Line 396: "which its telling carried".
- Line 483: "since its telling came".
- **Fix:** rename it `held_utilization`, and say "told or answered".

**C3-6. `answer_held_test` tests the opposite of its name.** At `ern_peer_tests.erl:162` it asserts that the answer is dropped where the peer is not connected (`[] = utilizations()`). **Fix:** name it after the drop.

**C3-7. The gateway builds the told pair in three places.**
- `ern_gateway.erl` reads `#configuration{utilization_interval = Interval}` at lines 286, 320 and 339.
- It builds `{utilization(), Interval}` both in `answered/2` and in `told/1`, though the answer must agree with the telling ("as a telling does").
- **Fix:** one helper that gives the told pair.

**C3-8. Some comments no longer hold.**
- `ern_tcp.erl:4`: reads answer "then `Left(Closed)`"; they can now get a failed handshake's failure first.
- `ern_tcp.erl:245`: "watches its opener until it is given the host's socket"; on a refused handover it never is.
- `ern_tcp.erl:916-920`: "hands it to the socket process ... the handshake, which the socket runs (writer/4)"; on a refused handover the worker keeps the socket and asks the handshake itself.
- `ern_gateway.erl:326`: "the number an ask answers"; an ask now also gets the interval.

**C3-9. A six-element tuple in a test.** `refused_at_the_handshake/4` (`ern_tcp_tests.erl:4262`) returns a 6-tuple, which callers read as `{Name, _, First, _, _, _}` three times. `Breaks` holds 4-tuples. code_style.md says a value of more than three parts is a record. **Fix:** use a record.

**C3-10. A test comment restates the report.** `ern_tcp_tests.erl:4029` repeats E.18's sentence; the restated listing counts 28 words. **Fix:** cite E.18 instead.

**C3-11. Test names hide what they test.**
- The quoting of host names was added into `not_loaded_from_reach_test` (`ern_exchange_tests.erl:724`) and `spawn_by_identity_test` (`ern_peer_tests.erl:418`), whose names do not say so.
- In `listen_tls_both_refused_test` (line 4082), `Certificate` and `Key` mean files in one comprehension and `{File, Word}` pairs in the next.

**C3-12. `ern_tcp.erl` holds several jobs.** It is 2021 lines (+121): TCP, the TLS listener and connect, certificate checks, and the words for TLS file errors (`regular*`, `refused_file`, `file_name`, `unread`, `readable`, `file_error`, `file_other`). **Fix:** give the TLS file checks a module of their own.

##### Changed behaviors against the report

| Behavior | Report | Verdict | Shown by |
|---|---|---|---|
| `Io.errorText(NotFound)` is `no such file or directory` | E.1 | agrees | io_error_text_test |
| `listenTls` file texts use errorText's words | E.18 | agrees | `listen_files.ern`: missing, permission denied, the wrong kind of file, no certificate, not one key, not a key |
| Both files wrong names one of them | E.18 | agrees | names the certificate |
| A handshake fails with `listenTls`'s answer for the file | E.18 | differs for encrypted keys | C3-1 |
| Failure kept for the first read or write after | E.18 | agrees | `failed_first.ern`: the write answered `Io.Other("TLS server: ...")`, then `Io.Closed` twice |
| `workingDirectory` texts | E.23 | agrees | `workdir.ern`: permission denied, no such file or directory, the wrong kind of file; an empty one gives `Io.NotFound` |
| Host modules quoted in causes | §12.3 | agrees | `refused.ern`: "the host cannot load Elixir.ErnC3.Refused.beam", "no module 'Elixir.ErnC3.Absent' on the load path", three host reports |
| Answer held with its interval | E.27, §12.6 | agrees on the hold | C3-2 run; scale unchecked (C3-2) |
| Calls through an address adapted onto the caller fault | §6.6 | agrees | `callee.ern`, 12 more functions, each `Fault("callee is the caller")` |
| A toolchain library's build holds no application | §11.1 | agrees | a dot-ended path gives `code:lib_dir(json)` = `{error,bad_name}` |
| `on_load` warning written once | §12.3 | agrees | `onload.ern` (the filter is ern_cli's, not my part) |

##### New tests: would they fail with the change taken out?

- **Ran each, and they pass on the clone:**
  - In ern_tcp_tests: `tls_failure_answers_the_first_read_after_it_test`, `tls_failure_answered_to_the_write_waiting_test`, `tls_fails_each_handshake…`, `listen_tls_both_refused_test`, `listen_tls_refuses_a_garbled_key_test`.
  - Elsewhere: `answer_held_test`, `spawn_by_identity_test`, `refused_quoted_module_test`, `not_loaded_from_reach_test`, `close_ends_a_process_behind_an_adapted_address_test`.
- **Shown by mutation:** I compiled copies of `ern_tcp.erl` in scratch and put them first on the code path.
  - Without the kept failure, `tls_failure_answers_the_first_read_after_it_test` failed: it read `Left(Closed)` where it expected `Other`.
  - Without `handed_over/4`'s TLS clause, `tls_fails_each_handshake_over_a_file_it_refuses_test` failed.
  - `tls_failure_answered_to_the_write_waiting_test` passed without the change, as its comment says.
- **By reading:**
  - These fail without the change: `listen_tls_refuses_a_garbled_key_test` (would answer `wrong_password`), `answer_held_test`, `refused_quoted_module_test`, `spawn_by_identity_test`, `not_loaded_from_reach_test` (all three would show the name unquoted), and `cookie_test`.
  - These fail on the words alone: the errorText-word tests and `listen_tls_both_refused_test`, whose "names one" part held before.
  - These would pass on v0.15.0, because they hold report sentences written for behavior that already existed (ern_rt, ern_fs, tcp.ern and os.ern have no code change): `close_ends_a_process_behind_an_adapted_address_test` and the widened `resource_call_to_the_caller_faults`.

##### Changed behaviors no test holds

- `ern_peer:linked_to_fault/2`'s "was not here when its code arrived", now quoted. No test holds this text at all.
- The encrypted-key handshake (C3-1).
- A malformed answer from a peer (C3-2).
- `path_error`'s claim that it "opens no file at the limit of open files".
- The hold while a peer stays connected is held only by `test/ern_nodes_tests.erl`'s `held_answer_test`, outside my part. I saw its diff and did not run it.

##### Kept for an earlier reason

- `handed/2` and the listener Loop's `handed` argument (C3-4).
- The name `told_utilization` (C3-5).

##### Where Ernest made the work harder

- `String.toBytes` drew "unknown name" with no help pointing at `String.toUtf8`. This is minor.

##### What I read and did not

- **Read:**
  - The c3 diff, with each changed function whole in ern_tcp, ern_peer, ern_gateway, ern_io, ern_os, ern_boundary, ern_code and ern_carrier, and every changed test.
  - code_style.md and the glossary's runtime group.
  - The report: E.1, E.17, E.18, E.23 and E.27 in part, §6.6, §8.7, §12.3, §12.5, §12.6, and the application paragraph of toolchain §11.1.
  - The host's ssl_config, ssl_gen_statem, tls_server_connection and code_server.
- **Not read:** the log, the plan, design notes, ern_rt.erl, ern_fs.erl, ern_cli's on_load filter (another part), and `test/ern_nodes_tests.erl` beyond its diff.
- **No change:** the C helper (`c_src`) has none since v0.15.0.
- **Not run:** no test across two real Ernest nodes.
- **Listings:** none of my part's slowest entries (`close_at_a_full_table_test_` and `close_at_the_bound_over_tls`, about 10 s each) changed in this release. My part has no clone in the changed code.
- **A slip of mine:** I typed `chmod 000 /dev/null` by mistake. It failed as a non-root user, and `/dev/null` is unchanged (`crw-rw-rw-`).

### C4: the shell's Erlang and the installation (Opus xhigh)

C4: the shell's Erlang (ern_shell.erl), its tests, the terminal's tests, and the installation's tests (ern_installation.erl and ern_unpack.erl did not change)

All programs below ran with CLONE/bin/ern in my scratch directory. The source root `p1` there holds `net/http.ern`, `net/http/client.ern`, `libsodium/box.ern` (`open`, `type Key`), `libsodium/box/sub.ern` (`f`), `box.ern` at the root (`close`) and `top/net/http.ern` (`get`). `p2` is the same without `box.ern`.

##### Defects

**C4-1. A `use` of a module on disk but not loaded is refused with a false message.**
- Place: ern_shell.erl:1243, `is_namespace/1`. It answers only for modules in scope, and the checker then words the target as one found nowhere. The report (§11.2.8, §11.5) says nothing about this case at the prompt.
- What is wrong: every first user who types a `use` before `:load` meets this. The message says the module is not under the source root, and the help line under it says the opposite. A qualified name in the same state gets a true message.
- Shown, in p1 with nothing loaded:
  ```
  > Libsodium.Box.open(1)
  [unknown-name] unknown name Libsodium.Box.open     help: :load Libsodium.Box puts it in scope
  > use Libsodium.Box
  [unknown-module] no module Libsodium.Box under the source root or on the load path
    = help: :load Libsodium.Box puts it in scope
  ```
- Fix: at the prompt, refuse such a target in the words `:browse` uses (`no module Libsodium.Box is in scope`), and add the sentence to §11.2.8.

**C4-2. The `use`-hiding help displaces the `:load` answer of §11.2.8.**
- Place: ern_shell.erl:1205–1210. In `check_module`, `use_hinted` runs before `session_hinted`, which gives the load help only where no help is set. ern_shell.erl:2856, `refused_suffix/2`, tries `use_help` before `load_suffix` in the same way.
- What is wrong: when a module of the `use`'s last segment's name stands at the root, a name under the target that an unloaded module would supply gets the `:forget` advice. After `:forget Box` the name still names nothing. §4.2 gives the `:load` answer first for a library's hiding help ("At the prompt the `:load` … is the answer where §11.2 gives one"). The report says nothing about the order for a `use`.
- Shown, after `:load Libsodium.Box` and `use Libsodium.Box`:
  - in p1: `Box.Sub.f()` gives `help: Box here is Libsodium.Box, which the session's `use` names; :forget Box reaches the root's Box`. `:doc Box.Sub.f` and `:browse Box.Sub` give the same.
  - in p2: `help: :load Libsodium.Box.Sub puts it in scope`, and `; :load Libsodium.Box.Sub puts it in scope` for both commands.
- Fix: apply `session_hinted` before `use_hinted`, and in `refused_suffix` try `load_suffix(routed_text)` before `use_help`.

**C4-3. The help for an input's own `use` names the session's `use` and `:forget`, which then refuses.**
- Place: ern_shell.erl:1256, `use_hinted/5`. It always passes `session` as the writer to `ern_resolve:out_of_reach/6`, even where the hiding `use` is the input's own. The report does not cover an input's own `use`.
- Shown, after `:load Libsodium.Box` and `:load Box`:
  ```
  > use Libsodium.Box fn h() : Int = Box.close()
  = help: Box here is Libsodium.Box, which the session's `use` names; :forget Box reaches the root's Box
  > :forget Box
  the session declares no Box
  ```
- Fix: where the target is one of the input's own `use`s (its `Own`), give the module-style help ("drop the `use`…", with "this input's `use`"), and give the report a sentence for it.

**C4-4. `:browse` alone lists modules a session `use` hides; completion after `:browse` leaves them out.**
- Place: ern_shell.erl:2458 (`browse(Given, <<>>)` gives `browsable/1` unfiltered) against :2281 (`browse_names/0` filters with `is_hidden`).
- What is wrong: §11.2.10 says completion offers "what `:browse` alone lists, and the last segments of the session's `use`s", so the two should match. The listing names a module the user cannot reach by that name: `:browse` of that name shows another module.
- Shown, after `:load Top.Net.Http`, `:load Net.Http` and `use Top.Net`:
  - `:browse` lists both `Net.Http` (the root's, hidden) and `Top.Net.Http`.
  - `:browse Net.Http` gives `Top.Net.Http.get() : Int`.
  - `:browse N` + Tab offers only `Net` (listed `use Top.Net`).
- The comment of `browsable/1` (":2472 … which `:browse` alone lists and completion after `:browse` offers") no longer holds.
- Fix: have `:browse` alone leave out what `browse_names` leaves out, and say so in §11.2.3.

**C4-5. Under a `use`, the shell writes the same name in two ways, and the report reads as asking for the short one.**
- Place: ern_shell.erl:2634 (`browse/3`), `doc_of`/`page`, and `call_signature` (:3123).
- The two ways:
  - `:browse Box`, `:doc Box.open` and the Shift-Tab brief write names whole: `Libsodium.Box.open(key : Int) : Int`.
  - `:browse Libsodium` and `:browse Net` write the shortest form (`Box`, `Http`), and the signature inside a call writes `Box.open(key : Int) : Int`.
  - `:doc Net` lists `` `Net.Http.get : () -> Int` `` while `:browse Net` lists `Http`.
- What is wrong: §11.2.11 says a name's documentation is "headed by the name as the session writes it". The session writes `Box.open` and refuses `Libsodium.Box.open` (`[overqualified-name] … write Box.open`). §11.2.3 says "in the session's names" for `:browse Module` and "by its name in the session" for `:browse Net`, and the code reads those two phrases two ways. The test `use_browse_and_doc` holds the whole form on purpose.
- The comment of `browse/3` ("each name and each type as the session writes it") no longer holds under a `use`.
- Fix: decide one form. Either the report says "whole, from the root" for `:browse Module`, `:doc` and the brief, or the code writes them through `ern_resolve:shortest/4` as `directory_listing/2` does.

##### Clarity

**C4-6. Names.**
- The glossary says a session's `use`s are `SessionUses`. That name appears only in `input_resolved/4`'s parameter. `forget/2` (:2420), `directory_listing/2` (:2677) and `used_names/2` call them `Uses`, which is also the name for an input's own `use`s (`#checked.uses`, `used/2`).
- `Module` holds a namespace in new code, which the glossary forbids: `is_namespace/1` (:1246, `#interface{namespace = Module}`), `directory_listing/2` (:2682), and `doc_of/2` (:3365, `Module = … routed(...)`).
- `is_namespace/1` returns a fun, not a boolean. The build's same question is `ern_build:namespace_test/3`. Suggest `namespace_test/1`.
- In `used_names/2`, `Written` holds the `use`s as segment and target texts, not anything written. Suggest `UseTexts`. `Kept` there means "names no `use` touches", while elsewhere in the module `Kept` is `is_kept/2`'s.
- `Resolutions` in ern_shell is `Resolved` in ern_resolve for the same list.

**C4-7. Comments that no longer hold.**
- `slot/1` (:2047) says "Both readings are tried, as `input/1` tries them". `input/2` now reads declarations with `input`; `slot/1` and `enclosing_call/1` (:3281) do not. So completion still runs in an input that `//!` makes refused.
- `record_uses/5` (:1886) chooses `Named` by `Binds =:= declarations`, while its comment and `is_kept/2` mean `declares/1`. It makes no difference today, since a `use`-only input's interface is empty. Fix: use `declares(Checked)`.
- `operator_helped/3` (:1100) matches any `{ident, _, _}` first token, and its comment says "a word read as a declaration's start". Since `type`, `export`, `abstract` and `foreign` became reserved, only `use` reaches it. Match `{ident, _, use}`.

**C4-8. Could be shorter.**
- `use_hinted/5`'s `[]` clause (:1256) does nothing: `out_of_reach` returns the diagnostic unchanged for an empty list.
- `input_resolved/4`'s `{0, []}` clause (:1229) is a fast path: `ern_resolve:resolved/3` gives the same result at the root, and its cost is the input's size, not the session's. I did not measure it.
- `use_help/2` (:2869) and `routed_text/2` (:2900) repeat the same lookup of a first segment among the `use`s.
- `routed_text/2`'s `[[".", After] || After <- Rest]` iterates the result of a split without `global`, which has at most one element.
- `use_names/1` and `used_names/2`'s `Used` build the same entries, but `use_names` always gives kind `'Module'`.
- `bindings/1`'s `Uses =` line (:2032) breaks `#{}` onto its own line; binding the map first reads better.

**C4-9.** `new_version/5` (:5416) fills `#checked.declarations` with `Typed` only so that `declares/1` answers. The record's comment says that field holds the parsed declarations with their `use`s.

**C4-10.** `forget/2`'s refusal (:2436), "the session declares no X", ignores that `:forget` now takes a `use` too (§11.2.3: "forgets what the session holds under a name"). This is an error text, so it is the user's to decide.

**C4-11.** Report silences a first user meets:
- `:load Box.Sub` under `use Libsodium.Box` answers only `no module Box.Sub under the source root . or on the load path`, with no word that `:load` takes the namespace whole.
- `ern install HTTPS://…` is not refused as an address. §11.9 writes the address test lowercase, while a manifest's `url` scheme is "in either case".

**C4-12. Tests.**
- `input_cost_flat` (test/ern_shell_tests.erl): the bound is 1.05, the measured value 1.03, and the regression it names is 1.06. I did not run it (about 15 s).
- `checkout_test`'s comment "and an address as an installation refuses it" reads garbled.
- New test comments cite `*Inputs*` where the code's comments cite `**Inputs**`.
- The clone listing's test/ern_shell_tests.erl:3150–3201 is three separate scenarios, rightly written out.

**C4-13.** The restated listing's comments copy the report nearly word for word:
- ern_shell.erl:5005, which is §11.2.8's compiled-form sentence;
- :2472 and :5672;
- ern_installation.erl:120;
- ern_installation_tests.erl:60.

##### Kept from an earlier rule

- `operator_helped/3`'s general `{ident, _, _}` and the "words read by position" wording in `reported_diagnostic/4`'s neighbors (C4-7).
- `ern_parser:is_declaration_word/1`, still exported for the shell's `declaration_start/1`, now that those words are keyword tokens.

##### Changed behaviors no test holds

1. The `:reload` of an input whose alias names a type through a session `use` (`named_types/2`). It works: `use Lib.Box`, `type alias S = Box.Size`, `fn g(s : S)…`, then Size changed to String and `:reload` gave "input 3, compiled again / input 4, compiled again" and `g(1)` a mismatch.
2. Completion hiding the root's module and its names. Neither `browse_names` nor `used_names` is exercised, since no test loads `Box` and then completes.
3. `:type Lib.Box.seal` under `use Lib.Box` refused (`read_var`'s too-long check).
4. A command's `:load` help through a `use` (`routed_text`).
5. A constructor's signature through a `use` (`named_constructor/3`).
6. A `use`-only input's unit let go (`declares/1`).
7. `:forget` of a segment that is both a session type and a `use`.
8. Nested targets in `nearest_target/2`.

##### New tests: would each fail with its change taken out?

- **Yes:**
  - ern_shell_host_tests:use_input_read_by_its_position_test (I ran it: passes);
  - in test/ern_shell_tests: use_inputs, use_commands, use_browse_and_doc, use_hides, use_doc_of_a_session_type, use_reload, use_completion, module_doc_comment_needs_no_more, module_doc_comment_at_the_prompt, the rewritten words_read_by_position tests, and closing_dot's `use Lib.` case;
  - the installation tests that gained address refusals (directory_refusals, checkout_test, write_refusal, command_line_test);
  - the `; ern uninstall` suffix in install_refused and uninstall_refused; later_package's unchanged body holds its absence for the entered package;
  - ern_unpack_tests:foreign_nif_test, whose count went from 2 to 1 (I ran it: passes);
  - ern_terminal_tests:snake_frame and snake_narrow (reasoned from their bodies; not run).
- **A form change only:** written_pages, from `///` to `//!`.

##### What I read and what I did not

I read:
- the whole c4 diff, and every changed function in ern_shell.erl in place with its callers;
- the parser and resolver functions these call (`ern_parser`'s `parse_string`, `is_use_expression` and `program`; `ern_resolve`'s `resolved`, `shortest` and `out_of_reach`) and `ern_typecheck:check/7`;
- the changed tests in src/shell/test, test/ern_shell_tests.erl, test/ern_terminal_tests.erl and test/ern_site_shell_tests.erl;
- `complete.ern`'s use of the exports;
- report §2.2, §2.4, §4.2, §11.2.2–§11.2.13 and §11.9's install lines; code_style.md; the glossary's compiler, shell and Ernest groups.

I did not read the log, the plan, docs/design/shell.md or install.ern's code. I did not make an installation: the installation tests' assertions are explicit, and I checked the address refusal only through the checkout. I ran no long test. No process of mine remains, and the scratch directory holds 132 KB.

### C5: the command line (Opus xhigh)

C5: the command line (`src/toolchain/cli/` and its tests), v0.15.0 to 4c0a1070

Programs were run with `CLONE/bin/ern` in `scratch/C5`. Test modules were run as their own `erl` host from `scratch/C5/run`, which links to the clone's `bin/ern` and `src`. The clone is unchanged (`git status` is clean). One note: I compiled three variant modules with `cd CLONE && erlc -o scratch/C5/var/...`, so the shell stood in the clone while erlc ran. Every output went to scratch.

##### Defects

**C1. `ern test` fails with an internal error (status 70) on an empty `ernest` fence that opens on a doc block's last line.**
- Place: `ern_examples.erl:581-586` (`source_line/3`), fed by `example_lines/2` at :288-289.
- Quote: `false -> lists:last(SourceLines) + Index - length(SourceLines)`
- What is wrong: `example_lines/2` answers `lists:nthtail(Offset, DocLines)`. When the fence's opening line is the block's last line, that is `[]`. The missing-body refusal at 1:1 then calls `lists:last([])`.
- I believe this is a regression: v0.15.0's `example_line/2` computed `DocLine + Offset`. I did not run v0.15.0 to confirm.
- Shown:
  ```
  $ printf '/// One.\n///\n/// ```ernest\nexport fn one() : Int = 1\n' > src/open.ern
  $ ern build --build-root build src; ern test build/open.erc
  ern: internal error: exception error: no function clause matching lists:last([]) (lists.erl:467)
    in function  ern_examples:source_line/3 (src/toolchain/cli/ern_examples.erl:585)
    in call from ern_examples:placed/4 ...
  test 70
  ```
- Fix: `example_lines/2` answers `none` where no doc line follows the opening fence, or `source_line/3` counts on from the opening line.

**C2. The crash report of a raising `on_load` function is written when the raise sits deeper than the host's kept frames.**
- Place: report `toolchain.md:53` against `ern_cli.erl:2187-2228` (`said_otherwise/2`, `is_on_load_runner/1`).
- The report says: "Where the function raised, its report of the process that ran it is not written."
- What is wrong: the code drops the report only where the trace's outermost kept frame is `code_server:'-schedule_on_load/4-fun-0-'`. The host keeps 8 frames before a launch and 64 after, so a deeper raise has its report written. The code's own comment says so; the report does not.
- Shown with `init() -> _ = 1 + a(20), ok.`, where `a/1` and `b/1` call each other and the innermost raises `error(no_library)`, run under `ern run --load-path beams`:
  ```
  ...Z =ERROR REPORT==== ...
  Error in process <0.144.0> with exit value:
  {no_library,[{c5_deep,a,1,...},{c5_deep,b,1,...}, ... 8 frames]}
  ...Z =WARNING REPORT==== ... The on_load function for module c5_deep returned: ...
  ...Z Deep.main faulted: ... c5_deep's on_load function failed
  ```
  A shallow raise (10 frames of one function, which the host collapses into one) has no error report, as the report says.
- Fix: narrow the report's sentence to the code's promise ("where the host's trace keeps its loader's frame"), or find the runner by something other than the kept trace.

**C3. A line the report quotes in §11.2 is no longer what `ern test` prints.**
- Place: report `toolchain.md:213`.
- Quote: `expected the refusal no-equality, got 7:1: [unknown-name] unknown name Secret.mak`
- What is wrong: the case's line now writes the diagnostic's help, as §11.2's own rule says.
- Shown:
  ```
  Secret.make example 1: failed: expected the refusal no-equality, got 6:1: [unknown-name] unknown name Secret.mak; the nearest name Secret exports is `Secret.make`
  ```
- Fix: add the `; the nearest name Secret exports is `Secret.make`` part to the report's example.

**C4. The help for a `//!` in a doc example names a fix that is not one.**
- Place: `ern_parser.erl:375` (`module_doc_misplaced/1`), reached from `parse_example`. The parser is not my part, but the text is `ern test`'s and `doc_example_module_doc_comment_test` pins it.
- Quote: `a `//!` line stands at the head of a module, before its first `use`, declaration and `///``
- What is wrong: §2.2 refuses a `//!` anywhere in an example. In the test the `//!` already stands at the example's head (4:1) and gets this help.
- Fix: inside an example, the help reads "an example has no page; a comment is written `//`".

**C5. An example that begins `use =` or `use !` is refused without the help the prompt gives.**
- Place: report `toolchain.md:203` ("read … by the rule for an input at the prompt") with `shell.md:36` ("Where the token after the `use` is `=` or `!`, the input is refused with the help that token has after a name"). The cause is `ern_parser:example_body/1`.
- Shown:
  ```
  V.one example 1: failed: 4:5: [unexpected-token] expected a type name instead of `=`
  V.one example 2: failed: 8:5: [unexpected-token] expected a type name instead of `!`
  ```
  At the prompt, `use = 3` gives `help: there is no assignment: ...` and `use ! 3` gives `help: a send is written ...`.
- This rests on reading "the rule" as including its refusal sentence. That reading is arguable.
- Fix: `parse_example` gives the help for `=` and `!` as the prompt's reading does.

##### Clarity

**C6. A comment in `job/6` promises more than the code holds.**
- Place: `ern_cli.erl:283-291`.
- Quote: "since a test's host runs many jobs, some at once, and none drops a warning another wrote"
- What is wrong: the filter is global. Each job removes the last job's filter and adds its own, so the job begun last judges every job's warnings against its own table. Once that job ends, its table is gone and every warning is written. Between the remove and the add, no filter stands. In the launcher (one job per host) none of this matters.
- Not shown.
- Fix: say that the job begun last judges every warning.

**C7. The `no_module_doc` option in `checked/4` can no longer decide anything (kept from before `parse_example`).**
- Place: `ern_examples.erl:700-705`.
- Quote: `outside -> [no_module_doc];`
- What is wrong: `parse_example` refuses every `//!` before `checked/4` parses. A `//!` among the declarations gives `detached-doc-block`; one in the body gives "expected an expression instead of a doc block" (shown by a run).
- Shown by a variant with `outside -> []`: `doc_example_module_doc_comment_test`, `doc_examples_run_test` and `module_example_named_module_test` all pass.
- Fix: call `ern_parser:parse_string(Text)` and drop the comment. The parser's `no_module_doc` option then serves only its tests.

**C8. Two comments in `ern_examples` say only the declarations are refused, but the body is refused there too.**
- Place: `ern_examples.erl:392` ("an example whose declarations are refused, read alone, fails with that refusal") and :590 ("or the refusal of its declarations").
- What is wrong: `parse_example` parses the body to its end. `/// 1 +` gives `4:4: ... instead of the end of input`, which comes from there and not from the laid-out module, whose parse would meet `}`.
- Fix: "whose declarations or body are refused".

**C9. Names in `ern_examples` that no longer say their value, or name two things one way.**
- `lined/2:271`: `Lines` holds doc blocks (their line numbers with their text).
- `doc_line/2` now answers a block's lines.
- `DocLines` is the lexer's `{Line, _, _}` tuples in `lined/2` and source line numbers in `cases/5`.
- In `toolchain_named/1:736`, `Calls` holds one call expression.
- Fix: `Blocks`, `doc_lines/2`, `DocTokens` for the lexer's, and `Called`.

**C10. One fact in two fields (a field kept from before).**
- Place: `ern_examples.erl:36`, `#example_module{where, unit}`.
- What is wrong: `where = inside` holds exactly where `unit = fresh`.
- Fix: `unit_built/3` reads `where`, and `unit` goes.

**C11. The `--check` help names one thing two ways.**
- Place: `ern_cli.erl:1106`.
- Quote: `"name the modules not laid out, and change none"`
- What is wrong: the line the job writes says "not in the layout", and so does §11.7.
- Fix: "say the modules not in the layout, and change none".

**C12. A clause no input reaches.**
- Place: `ern_examples.erl:741-742`.
- Quote: `_ -> Laid` in `toolchain_named/1`.
- What is wrong: the layout's functions always end the parsed text, and the body has already parsed. Were the clause reached, `loaded/7`'s `{Shown, 0} = ...` would crash.
- Fix: drop the clause.

**C13. A guard and a repeated form in `said_otherwise/2` could be shorter.**
- Place: `ern_cli.erl:2187`.
- Quote: `{_, Frames} when length(Frames) > 0 ->`
- What is wrong: the guard walks the whole list, and `case … of true -> stop; false -> ignore end` repeats.
- Fix: `{_, [_ | _] = Frames} ->`.

**C14. An address is refused only in lower case.**
- Place: `ern_cli.erl:554-557`; report §11.9 at `toolchain.md:806` against :671.
- What is wrong: a manifest's url takes its scheme "in either case", but `ern install HTTPS://…` is resolved as a path and loses a slash.
- Shown: `ern build HTTPS://example.org/epx-0.3.0.ern` gives `ern build: HTTPS:/example.org/epx-0.3.0.ern: no such file or directory`. The clone, as a checkout build, gives the checkout's refusal for `ern install HTTPS://…`, so I could not show the install itself.
- Fix: match the scheme in either case, and say so in §11.9.

**C15. The format floor reaches only the package's own directory.**
- This follows the report ("started in"), and every job reads only the working directory's manifest.
- Shown: from the package's `src`, `ern format /abs/pkg/src/main.ern` exits 0 and lays out the module of a package whose manifest names `0.17.0`.
- No change proposed; noted because the test's comment names this outcome as the reason for the floor.

**Things kept from before:** C7 (`no_module_doc` in `checked/4`), C10 (`unit` beside `where`), C12 (the fallback clause).

##### Where the language made the work harder

None. I wrote only small fixtures.

##### Behavior checked against the report, with no gap found

- **§11.6, `--check`.** The line goes to standard error with its command. Paths with a space, a `'`, a leading `-`, or outside the working directory are quoted or written as §11.7 says. `-` gives its own line. Nothing is written to standard output.
- **§11.9, the order of refusals.** No path, and `-` beside a path, are refused before the floor.
- **§11.9, the floor.** It holds for every path, `-` among them. A non-JSON manifest, a FIFO, a duplicated `ernest` (the first counts) and a link to nothing behave as the report says.
- **§11.9, `ern install` and an address.** Refused before the checkout's refusal, with a control character escaped.
- **§11, repeated `on_load` warnings.** Only one warning is written for the load and the call.
- **§11.2, examples.**
  - Diagnostics on the seam line have the example's own columns in code points, `é` included.
  - Trace lines skip blank and comment lines among `///` lines.
  - The requirement help for an example's body matches language.md's §4.9 help.
  - An example or a module may declare `docExample` and `docShown` (passes).

##### Tests

All 44 tests I ran in my own host pass (12 format and on_load, 19 doc example, 11 priv and package, 2 on_load generators).

**New or changed tests, and whether they fail with the change taken out:**
- **Yes, by reading:**
  - `format_check_says_why_test` and the reworded `--check` tests.
  - `format_later_release_test` and `format_later_release_command_line_test`.
  - `failed_on_load_anew_test_`, `failed_on_load_filter_test`, and the changed `foreign_unloadable_said`.
  - The doc example tests: `doc_example_module_doc_comment_test` (the old formula gives 14:1, not 16:1), `doc_example_read_by_tokens_test`, `doc_example_seam_line_test`, `doc_example_unfinished_body_test`, `doc_example_line_writes_help_test`, `private_doc_example_has_module_uses_test` and `doc_example_use_has_its_help_test`.
  - `doc_example_writes_use_test` and `doc_example_use_frames_test` would fail under the old blank-line reader, but for that reader, not for what they name.
- **Yes, by variant run:**
  - `package_application_refused_in_order_test_`, with the `load_path` line in `program/5` removed.
  - `priv_beside_ebin_test`, `package_priv_beside_its_name_test_` and `package_priv_beside_the_root_ebin_test_`, with v0.15.0's `host_path/1`.
- **No:**
  - `directory_above_a_beam_test` passes on v0.15.0's `host_path/1`. It guards the `.` form against too wide a use, as its comment says.
  - `format_reads_no_package_test` passes without the floor. It holds the floor's narrowness instead.
- **Caveat:** in `foreign_unloadable_said` and `failed_on_load_anew`, the check that a repeat is dropped depends on the host writing the repeat before the job ends. `failed_on_load_filter_test` holds the dedupe firmly.
- **Not assessed:** tests in this file of other components' changes (the `use_*` tests, `recompiled_on_use_resolution_test`, `config_peer_one_refusal_test`, the package namespace and held-twice/held-once tests, `installation_package_namespace`, `package_build_linked_version_test`). Those I ran pass.

**Changed behaviors no test holds:**
- C1 (the crash).
- C2 (the deep raise).
- Per-job filter replacement for jobs in one host: every dedupe test runs `bin/ern` in a host of its own.
- An example declaring `docExample` or `docShown`.
- C14 (upper-case scheme).
- C5 (no help).
- The install address refusal is held only by `ern_installation_tests`, not by a test in my part.

##### Listings

- **sizes:** `ern_cli_tests.erl` has 16,630 lines (+1,215), the largest module. Much of the growth tests other components through the command line (§4.2 `use`, §11.9 packages, §11.3 config).
- **clones:** the three clones in `ern_cli_tests` (6861-7556) and the seven **restated** lines (603, 10919, 13248, 13299, 14858, 15199, 15303) all lie outside this release's hunks. Not judged.
- **slowest:** no CLI test is listed.

##### What I read and did not read

- **Read:**
  - All of `c5_cli.diff`. It drops repeated lines (fences, `end.`), so I read each test in the file.
  - In `ern_cli.erl`, every changed function whole with its callers: `job/6`, `counted/3`, `file_options`, `root_package/3`, `resolved_arguments/2`, `address_fail/1`, format and its helpers, `program/5`, `host_path/1` and its callers in run and shell, `run_started`, and `said_otherwise/2` with its helpers.
  - All of `ern_examples.erl`.
  - To judge the calls: `ern_parser`'s `parse_example`/`example_body`, `ern_package:release_held/1`, `ern_build:gives_up_application/2`, `ern_code:load_runtime/0` and `without_application/1`.
  - `docs/code_style.md`; the glossary's compiler group and its runtime-and-command-line group.
  - Report §2.2, §2.4, §11 intro, §11.2, §11.6-§11.8, all of §11.9, §12.3, shell.md's Inputs sentence, and language.md's §4.9 help lines.
- **Not read:** `ern_out`, `ern_signals`, `getopt` (unchanged); the unchanged parts of `ern_cli_tests`; the log and the plan; `ern_installation_tests`.
- **Not run:** v0.15.0 itself.
- **Cleanup:** no node, shell or process is left running; scratch holds 4.3 MB of small files.

### C6: the builder and the shared code (Opus xhigh)

Reader C6: the builder and the shared code (`src/toolchain/builder/`, `src/shared/`), Ernest 0.16.0 at 4c0a1070.

I found three defects and eleven clarity matters. The serious one is C6.1: a misspelt `use` target can be reported as a module cycle, and then the whole build compiles nothing. Every program below was run in my scratch directory with the clone's `bin/ern` (`ern 0.16.0-dev`).

##### Defects

**C6.1 A `use` whose target names nothing makes a module its writer does not use a dependency.**
- **Where:** `src/toolchain/builder/ern_build.erl:1722`, `use_dependency/3`: "otherwise the module before its last segment, where one stands, whose interface tells the checker the target names a type…".
- **What is wrong:** §11.1 says "A module depends … on each module a `use` in its source names". The code also makes the writer depend on the module before the target's last segment, even where the target names nothing at all, such as a typo. The report has no sentence for that dependency. It changes what the user is told in three ways:
  - **A module cycle in place of the use's error.**
    - `src/app.ern`: `export fn main() : Unit = Io.println(Handler.greet())`
    - `src/app/handler.ern`: `use App.Modles` (a typo for the directory `src/app/models/`)
    - `ern build src` prints `ern build: module cycle: App, App.Handler`, status 1, and compiles nothing.
    - Corrected to `use App.Models`, it gives the expected `[use-shortens-nothing]` error.
  - **A failed module hides the use's error.**
    - `src/geo.ern` has a type error; `src/app/al.ern` has `use Geo.Shapez`.
    - `ern build src` prints Geo's error, then `ern build: App.Al is not compiled, since it uses Geo, which failed`. The user never sees `no module Geo.Shapez`.
  - **Single-file mode asks for a module the writer does not use.**
    - `ern build --source-root src --build-root build src/app/al.ern` with `use Geo.Nothing` prints `ern build: no module Geo, which App.Al uses: build/geo.erc: no such file or directory; compile Geo first`.
    - Only after Geo is compiled does it print the right refusal, `[unknown-module] no module Geo.Nothing under the source root or on the load path`.
- **Same root, older:** a qualified name already did this before this release. `App.Modles.User.name()` gives the same cycle.
- **Where the dependency is right:** for a target that names a type, the cycle is real once the help's own fix is applied (§4.2's main/stack case).
- **Fix:** depend on the declaring module only where it declares the target's last segment as a type, an alias or a constructor, read the way `names_in/4` reads `M.T.f`. Otherwise the report gains the sentence.

**C6.2 An option's application silently takes the root package's.**
- **Where:** `ern_build.erl:2891`, `one_holder/3`, which compares options against named packages only. The root package's `ebin` is only excluded, by `Ebin =/= RootEbin`.
- **Report:** §11.9 says "The host takes the root package's directory's name … for the application's, and finds `priv` beside the `ebin` by it".
- **What is wrong:** a `--libs-dir` or `--load-path` `ebin` of that application stands first on the load path, so the host names it. The root package's code then finds the option's `priv`, and nothing is said.
- **Shown:**
  - Root package `rpk`; `ebin/ern_c6_priv.beam` answers `code:priv_dir(rpk)`.
  - `ern run main.erc` prints `…/C6/rpk/priv`.
  - `ern run --libs-dir ../erl3 main.erc`, with `erl3/rpk/ebin` present, prints `…/C6/erl3/rpk/priv`, status 0.
- **The report is silent here.** Reaching it takes a deliberate setup.
- **Fix:** count `RootEbin` as a holder of its application in `one_holder/3` wherever no named package takes it, refused in the same words; or put a line in `docs/known_issues.md`.

**C6.3 A `use` under `Ernest` is not refused as the toolchain's.**
- **Where:** `ern_resolve:first_refused/4`, which is outside my part. `ern_build:found_nowhere/4` passes it on in the same words.
- **Report:** §4.2 says "a program names nothing under `Ernest`: `Ernest.Shell.main` is an unknown name, said so".
- **Shown:**
  - `use Ernest.Shell` prints `[unknown-module] no module Ernest.Shell under the source root or on the load path`.
  - `Ernest.Shell.main()` prints `[toolchain-namespace] unknown name Ernest.Shell.main: a name under Ernest is the toolchain's own, and no program's`.
- **Fix:** refuse a target under `Ernest` with the `toolchain-namespace` words.

##### Clarity

**C6.4** `ern_build.erl:2312`, `found_nowhere/4`: `Named = case Code of 'unknown-module' -> Namespace; _ -> [First] end`.
- `Named` is the module's and the glossary's word for named packages (`#load_path.named`).
- The code `'unknown-module'` is the only thing that marks a `use` target's refusal, and nothing says so.
- Fix: rename it `Missing`, and say that `refused_use/4`'s diagnostic is the only one that arrives with that code.

**C6.5** `src/shared/ern_namespace.erl:162`: private `quoted/1` writes one character of a quoted atom. The glossary's **Quoted** is `ern_conf:quoted/1`, a JSON value. Fix: rename it `atom_char/1`.

**C6.6** `ern_build.erl:1418`, `Own = top_roots(…)`. The glossary's **Own** is a process's. Fix: rename it `WriterRoots`.

**C6.7** `src/toolchain/builder/include/ern_build.hrl:42`: "`roots`, which the host's code path and a node's start take whole" no longer holds.
- `ern_cli:host_path/1` leaves the libraries out, and gives a root that gives up its application as `Dir/.`.
- This diff dropped the same words from `directories/1` but kept them here.
- Fix: "which a node's start takes whole".

**C6.8** `ern_build.erl:1382` and `:1654`: `fun(Target) -> (namespace_test(hd(Target), …))(Target) end` passes the target's own first segment as `First`.
- `namespace_test`'s comment says roots are "found once for First, the writer's", so it describes neither wrapper.
- `checked/5` (`:2049`) rebuilds the writer's roots at every ask, plus the target's roots beside them.
- Fix: build `namespace_test(hd(Namespace), …)` once where `Namespace` is at hand, or say in the comment that the wrapper puts off every stat.

**C6.9** `use_dependency/3`'s comment speaks only of a target that names a type, an alias or a constructor. A target that names nothing gets the dependency too (C6.1). Fix it with C6.1.

**C6.10** `docs/code_glossary.md`:
- Line 143 (LoadPath) names `roots`, `named` and `given_alone`, but not `root_ebin`. It also reserves `Root` alone for a process's, while the new `gives_up_application(Root, …)` and `is_held_by_ebin(Root, Roots)` use it for a directory of the load path, as the builder has throughout.
- Line 150 (IsNamespace): "the question the climb asks" is now also asked of a `use`'s target, by `use_dependency/3` and by the checker.
- Fix: add `root_ebin` and the `use` ask, and name "a root of the load path" in the entry.

**C6.11** `ern_build.erl:755`, `packages_namespace/4`: the parameter `Given` holds zero or one root. Elsewhere `Given` is a given load path (`ern_cli`) or the given paths (`ern_package`). Fix: rename it `LeftOut`.

**C6.12** `ern_build.erl:2868`: `Added = [{element(1, Option), Dir} || Option <- Options, Dir <- added(Option)]`. Fix: `[{Key, Dir} || {Key, _} = Option <- Options, Dir <- added(Option)]`.

**C6.13** `ern_build.erl:740`, flagged by `restated.txt` (29 words of §11.9): the comment quotes §11.9's example whole, and `packages_namespace/4`'s comment quotes the second example too. Fix: cite §11.9 and keep one short example.

**C6.14** `ern_build.erl:2291`: "so the first segment of the namespace a name resolved to is the one written wherever it is found nowhere". Under a `use`, the resolved first segment is the target's, not the one written. The sentence holds only because a target found nowhere is refused first, on its own. Fix: add that clause.

**C6.15** `one_holder/3` is a noun, and it refuses. Fix: rename it `held_once/3`.

##### Kept for an earlier reason

`checked/5`'s lazy `IsNamespace` wrapper was kept for "asked only where a diagnostic is made". It is now asked of every `use` target that no given interface holds, at every check. It is harmless, but that reason has narrowed. I found nothing else stale: `reserved_words/0`, `application_name/1` and `host_application/1` each stand beside a host function for a reason the code gives (making no atom, or the host's hidden code).

##### The changed behaviors against the report, and their tests

**Behaviors that match the report**
- `found_out_of_place/4` with `given_alone` (§11.9): `leave out --load-path …, or give leaf another name` under run, build and doc. No such line where `with_root` gives the same root.
- `one_holder/3` (§11.9): both refusal texts are exact, and the `--libs-dir` refusals come first.
- `gives_up_application/2` (§11.2, §11.9): with `--load-path ebin` in root package `prk`, the named package `prk` keeps `lib/prk/priv`.
- `release_held/1` (§11.9): `ern format: package.conf: written for ern from 0.17.0, and this is ern 0.16.0-dev`. Option errors are said first.
- `version_rule` for a link (§11.9): `…lib/leaf holds 1.3.0; the entry says 1.3.0 to build the link`.
- `found_nowhere/4` names the whole target (§11.5): `no module Geometri.Plane …` with `help: the nearest name is \`Geometry\``.
- A directory target (§4.2): `use Geo.Shapes` builds and runs.
- `atom_text/1` (E.27, §12.3): 200,000 random names matched `io_lib:write_atom/1`. The reserved-word list equals `erl_scan`'s.
- `removed_by/2` I could not run: the clone refuses `ern install`. `ern_installation_tests`' `written_later` and `later_package` hold it.

**New tests**
- `atom_text_test`: would fail without the change. It passes.
- `page_of_doc_blocks_test`, `package_since_test` and `package_since_under_test` (`//!`): would fail without the change.
- `ern_page_tests` passes 17 of 17 when run as the Makefile runs a root's unit tests.
- `words_read_by_position_page_test` only renamed its words, after §2.4 reserved four of them. It would not fail if that change were taken out.
- `ern_build_tests`' new `modules/1` would not fail on a clean tree. It guards against an editor's lock file, which `filelib:wildcard("*.ern")` does match (checked).

**Tests elsewhere** hold `given_alone` (cli, shell and nodes tests), `one_holder`, `gives_up_application`, `use_dependency`'s module, directory and type cases, and the whole target (shell `use Far.Away`).

**No test holds** `use_dependency`'s dependency for a target that names nothing (C6.1), or the root package's application against an option's (C6.2).

##### What I read and what I did not

- **Read:** the whole diff; each changed function whole, with its callers:
  - `ern_cli`: `host_path`, `packaged`, `root_package`, `program`.
  - `ern_resolve`: `refused_use`, `out_of_reach`.
  - `ern_examples:example_help`.
  - The `atom_text` callers in `ern_peer` and `ern_typecheck`.
- **Tests read:** the builder and shared tests, and the cli, installation and shell tests that hold the changed behaviors.
- **Report:** §2.2, §2.4, §4.2, §11.1, the `use` and first-segment paragraphs of §11.5, the load path paragraphs of §11.2, and §11.9 whole. Also `code_style.md` and the glossary's builder entries.
- **Ran:** `ern_namespace_tests` and `ern_page_tests`, both pass.
- **Not run:** `ern_build_tests`, whose documentation test runs up to 300 s.
- **Not read:** the unchanged modules (`ern_page`, `ern_job`, `ern_conf` and the rest), the log, the plan.

One slip: an `erl -eval` one-liner of mine failed to parse and wrote `erl_crash.dump` into `/home/jocke/src/ernest`. I removed it in my next command. `git status` is clean in both the checkout and the clone, and no process of mine is left.

### C7: the tests, the tools and the site (Opus xhigh)

C7: tests, tools, site, Makefiles, bin/ern. Ernest 0.16.0 review (v0.15.0..4c0a1070)

I found no defect that a user of the release meets. Four of the defects are tests that hold less than their comments or the report say. One is an error text that the shell gives and a test holds. `bin/ern` and `test/fixtures/pty/pty.ern` did not change since v0.15.0.

##### Defects

**C7.1** `test/ern_shell_tests.erl:125-127` (use_inputs), together with `use_root/0` at line 271
- Quote: `"[unknown-module] no module Far.Away under the source root or on the load path"`.
- What is wrong: `use_root` puts `far/away.ern` under the session's source root, so this main line is false. The help on the next line contradicts it (`:load Far.Away puts it in scope`). `:browse` says the same case truly: `no module Far.Away is in scope`.
- The report: §11.2 *Loading and reloading* (shell.md:153) gives only the help line and is silent on the main line. shell.md:139 keeps this text for a module found nowhere, and there it names the root: `under the source root . or on the load path`.
- Run (`CLONE/bin/ern shell --source-root root`, with `root/far/away.ern` present):
  ```
  > input 1:1:5: [unknown-module] no module Far.Away under the source root or on the load path
    | = help: :load Far.Away puts it in scope
  > :browse Far.Away
  no module Far.Away is in scope; :load Far.Away puts it in scope
  ```
- Fix: for a `use` whose target stands unloaded under a root, say `no module Far.Away is in scope`, as `:browse` does. This is an error's text, so it is the user's to decide. The shell's code is another reader's part; the test is mine.

**C7.2** `test/ern_integration_tests.erl:2971` `doc/1`, and through it `blocks/1`, `block/2`, `shown/2` and `quotes/2`; also `test/ern_docs_tests.erl:263` `code_lines/1`
- Quote: `lists:takewhile(fun(<<"//!", _/binary>>) -> true; ...`
- What is wrong: both read a module's doc block as the run of `//!` lines from line 1. §2.2 says the block is "the `//!` lines of a module that stand before its first token", so comments may stand before and among them. `ern format` keeps such comments; I ran `ern format -` on that input. The site reads the block through the lexer (`ern_lexemes:module_doc/1`), so the site and the tests disagree. `doc/1` is new in 0.16.0.
- Run: a scratch `examples/x.ern` opening with `// lead`, a blank line, `//! X: a program`, `// a note among`, `//! Run it:` …
  - `ern_integration_tests:block("x.ern", <<"$ ern run x.erc">>)` gives `{badmatch,[]}` at line 3000.
  - The same file without the lead comment gives the same.
  - `ern_lexemes:module_doc` gives `{'Some',{'ModuleDoc',<<"X: a program\nRun it:\n\n    $ ern run x.erc\n    x">>,9}}`.
- This is latent: no example has such a comment today.
- Fix: read the doc text through the lexer's `module_doc` token.

**C7.3** `test/ern_integration_tests.erl:3021-3028` `quotes/2`
- Quote: "its lines joined as a reader reads them, a span that a line break parts among them"
- What is wrong: it joins the lines with one space, but a list item's continuation lines keep their two-space indent. A backticked span broken inside a list item therefore never matches.
- Run: scratch `z.ern` with "- an item that quotes \`the peer c / connected\`" and a paragraph that quotes \`the peer b / connected\`. `quotes(.., "the peer c connected")` gives `false`; `quotes(.., "the peer b connected")` gives `true`.
- Fix: strip each line's leading spaces before joining.

**C7.4** `test/ern_nodes_tests.erl:9451` (sharded_store_test_)
- Quote: "Then c is killed, as `C-c` ends it"
- What is wrong: the test sends `kill -KILL` and asserts 137. `C-c` sends the interrupt, which ends a node with 130 (§8.6, language.md:1222). So the doc block's own claim, that `C-c` on `c` gives `Unreachable` and `the peer c was lost: it closed`, is held by no test.
- Run (it holds): nodes `a` and `c` in scratch, `kill -INT` sent to `c`.
  - `c` ended with status 130.
  - `a.out`: `lime went to c` / `the shard on c is lost: Unreachable` / `lime went with c`.
  - `a.err`: `the peer c was lost: it closed`.
- Fix: `kill -INT`, and assert 130.

**C7.5** `test/ern_site_tests.erl`, `manifest_test`
- Quote: "the repositories its entries name are those site/packages.md links, each once"
- What is wrong: it compares `lists:sort(Listed)` with the sorted repositories. That passes when `packages.md` lists a repository twice and `package.conf` has two entries for it. The v0.15.0 check `lists:usort(Projects) =:= lists:sort(Projects)` was dropped.
- Shown by reading only.
- Fix: `?assertEqual(lists:usort(Listed), lists:sort(Repositories))`.

##### Clarity

**C7.6** `test/ern_integration_tests.erl:3074-3079` `printed/1` (exported at line 14)
- Quote: "what a run printed, standard output and standard error"
- What is wrong: nothing calls it. Its only callers were the lease_broker tests, removed in this release (v0.15.0 had two calls in `ern_nodes_tests`). A grep for `printed(` finds only its definition, plus `has_printed`, `private_mailbox_printed` and the other modules' own `printed`.
- Fix: delete it and its export.

**C7.7** `test/ern_integration_tests.erl:45-58` `?COMPILES` / `compiles_test_`
- Quote: "snake waits for a terminal, so it is only compiled here"
- What is wrong: the comment is false, and all three examples are built elsewhere: snake at lines 105 and 118 and in `ern_terminal_tests:474`, interpreter at 229, file_sync at 253 and 314. This is a leftover from when they were not.
- Fix: drop the three from `compiles_test_` and keep echo.

**C7.8** `test/ern_nodes_tests.erl:9507` `lines/1` (new)
- What is wrong:
  - It is a copy of `ern_integration_tests:unstamped_lines/1` (line 2724), with the loose `T[0-9:.]+Z` pattern, though the module defines `?STAMP` at line 35.
  - `lines/1` in `ern_integration_tests` (line 2948) returns sorted lines, so one name names two things.
  - The stamp pattern stands at 17 places across `test/`.
- Fix: export one unstamping helper and call it; rename the sorting one, for example `sorted_lines`.

**C7.9** `test/ern_guide_tests.erl:682` `packages_page_test_`
- Quote: `{waits, 5}`
- What is wrong: unlike its neighbors, it names no steps. By my reading of §9.6 the five are the first two blocks' three commands, the build and the run.
- Fix: add "Its steps: …".

**C7.10** `site/templates/fragments/package-release.html:1`
- Quote: `data-entry="{{entry}}">{{release}} ·`
- What is wrong: `entry` names a `package.conf` entry here, while `entries_html` names sidebar headings in `contents.html` and its siblings. `release` holds a line of text, not the glossary's Release record.
- Fix: rename, for example `{{manifest_entry}}` and `{{release_line}}`. This is low.

##### Kept for an earlier milestone's reason

- `printed/1` (C7.6) and the three examples in `?COMPILES` (C7.7) have lost their reason.
- The Makefile still writes to `build/projects/<project>/`, and `downloads.txt` still has a `project` field, after Projects became Packages. The Makefile's comment gives the reason: a tag's generator reads its pages there. That holds while an older tag's site is built, so it is no defect.

##### Checked and found to hold

- `input_cost_flat`: I rebuilt the test's input and ran it with `CLONE/bin/ern shell` three times. The ratio was 1.0304, 1.0308 and 1.0308, as the comment's 1.03 says, under the bound of 1.05.
- `quoted_lines` reading `sharded_store`'s blocks gives the lines the doc shows.
- `ern_lexemes:module_doc`'s following line is right, comments and blank lines among the doc lines included.
- The code-line counts in `examples/README.md` match, upgrade's 95 among them (18 + 77).
- The wait counts match their steps: hello, wc, word_frequency, file_sync, interpreter, services, shout (8 and 4), the four new nodes examples, sharded_store (11) and the home example (17).
- The site fixture's tag commit 6be1a8c7 holds every source the expected pages cite.

##### New tests: would each fail without its change?

- **Would fail:**
  - `snake_narrow`, `attach_other_floor` and `held_answer`.
  - The grammar programs' line breaks after `.`.
  - The `use_*` shell tests, the `module_doc` comment tests and `words_read_by_position`.
  - `format_input` (`--check` to standard error), `package_load_found_elsewhere` and `package_node_start` (the text that says to leave `--load-path` out).
  - The `no such file or directory` texts of wc and word_frequency.
- **Pass on the old code:** `attached_utilization`'s new part (its comment says so). The doc-block runs of the new examples test the examples, not a toolchain change.
- **No test holds:** `C-c` on a sharded_store peer (C7.4); "each once" in `package.conf` (C7.5); an example whose doc block has a comment before or among its `//!` lines (C7.2).

##### What I read and what I did not

- **Read:**
  - The C7 and common briefs, and the listings: status, sizes, clones, restated, slowest.
  - `c7_tests_tools_site.diff` whole; `c7_fixtures.diff` in part (its file list, and the inputs and outputs a test compares).
  - `code_style.md`, and the glossary's group for the runtime and the command line.
  - Report §2.1–§2.4; §11.2 *Inputs*, *Scope*, *Loading and reloading*, *Completion* and the attached shell; §11.6; the floor lines of §12.5; toolchain.md's refusal texts.
  - `CHANGES.md`'s notes for 0.16.0.
  - Every changed function in the integration, nodes, guide, site, docs and shell tests, with its helpers and the harness's watcher.
  - `tools/ern_lexemes.erl` whole; the doc tokens in `ern_lexer`; the consumer in `tools/site/code_block.ern`.
  - Every example's doc block; the changed hunks of `site.css` and `site.js`; `shell.html`; the Makefile's site and tools targets.
- **Not done:**
  - I ran no browser test (they need Chrome), no make target, and no whole test module. I only called the exported helpers in scratch.
  - I did not read `site/deploy/README.md`, `tools/install.sh` or `package.html` beyond their diffs, nor the rest of `c7_fixtures.diff`.

Every process I started has ended: the shells, two nodes and the `erl` runs. Scratch holds only small files.

### E1: the libraries (Opus xhigh)

E1: the standard library and the libraries, Ernest 0.16.0 review (clone at 4c0a1070)

What changed in my part: `src/libs/json/json.ern` and `ern_json.erl` (G.6), and the pages of `io.ern` (E.1), `os.ern` (E.23), `peer.ern` (E.27) and `tcp.ern` (E.18). Every other module in `src/stdlib` and `src/libs` changed only `///` to `//!`.

- **since 0.16.0:** no module appeared and no declaration was added to any export list. `UnexpectedCharacter` and `RepeatedMember`'s new `at` are constructors of `Json.Error`, which keeps the module's since, as shape rule 6 says for a change of type. Nothing is owed.
- **use:** the release added no `use` line, and none stands anywhere in `src/stdlib` or `src/libs`.

##### Defects

**E1. An invisible or space-like character is invisible in `Json.errorText`.**
- Place: `src/libs/json/json.ern:664-668`, and G.6's "A character is written as `Io.show` writes a `Char`".
- `Io.show` escapes only controls, bidirectional controls and U+2028/U+2029 (§2.1). So a no-break space, a zero-width space, a stray byte-order mark, a word joiner or a soft hyphen comes out raw between the quotes.
- This is new in this release: 0.15.0 wrote `byte 0xC2`. A no-break space in JSON pasted from a web page is the case the page's own word-processor example points at.
- Shown (`cat -A`): `"[1,\u{A0}2]"` gives `unexpected 'M-BM- ' at line 1, column 4`, which a terminal shows as `unexpected ' '`. `"{\"port\":\u{200B}4001}"` gives `unexpected '' at line 1, column 9` as displayed, and `" \u{FEFF}1"` gives `unexpected ''` the same way.
- Fix (a report change, the user's call): write any character outside printable ASCII with its code point too, for example `unexpected ' ' (U+00A0) at line 1, column 4`.

**E2. `Io.errorText`'s new words for `NotFound` claim the path is absent where it exists.**
- Place: `src/stdlib/io.ern:373` `NotFound -> "no such file or directory"` (E.1 l.267), together with E.28 (a module the load path lacks is `NotFound`) and E.17 (a path through a loop of links is `NotFound`).
- `Code.load(Path("plug/plugin.erc"))` with `plugin.erc` present and `helper.erc` removed printed `load: Left("no such file or directory")`.
- `Fs.read(Path("loop"), 1000)` on `ln -s loop loop` printed `Left("no such file or directory")`, where `cat` says `Too many levels of symbolic links`.
- Fix (the user's call): E.28 answers a missing dependency with a text that names the module, or E.1's words for `NotFound` are ones that hold for all three cases.

**E3. A lone high surrogate followed by another `\u` escape is quoted as both escapes.**
- Place: `escapeError`, `json.ern:394-400`. It is new this release but carries 0.15.0's answer. G.6 says the sequence is "a surrogate's escape without its pair's … as the text writes it".
- `"\"\\ud800\\u0041\""` gives `UnexpectedSequence(text = "\\ud800\\u0041", column 2)`.
- `"\"\\ud800\\ud800\\udc00\""` gives `text = "\\ud800\\ud800"`, which quotes an escape that pairs validly.
- `"\"\\ud800 and more\""` gives `"\\ud800"`, as `lone` does.
- Fix: where the host's sequence is twelve bytes whose second escape has four hex digits, answer its first six, as `lone` does.

##### Clarity

**E4. The search for a repeated member's object costs about log2(n) full decodes.**
- Place: `json.ern:402-424` (`repeatEnd`, `repeatEndWithin`), and the page at `json.ern:162-165`.
- Measured on a 2,040,049-character array: valid parse 100 ms, bad character at the end 116 ms, repeat at the end 1016 ms.
- The decoders can count the objects that end before the repeat, by threading the count through their accumulators. My `scratch/E1/p9/counted.erl` gives `[1,0,1,0,3,1]` for the test's texts, the right `}` each time. It takes 42-63 ms on the same 2 MB, against 33 ms for `ern_json:decode`.
- Fix: on `NamedTwice`, decode once more with counting decoders and let `objectBegunFrom` take the (k+1)-th `}` outside strings in its one scan. `repeatEnd`, `repeatEndWithin`, their comment and the page's logarithm sentence go, and the valid path is untouched.

**E5. `numberIndex` keeps three helpers that `numberEnd` now makes redundant (kept for an earlier reason).**
- Place: `json.ern:310-350` (`numberIndex`, `isNumberByte`, `isWritten`, `afterNumber`). They were written before `numberEnd` existed; it now gives a number's exact end.
- A copy in `scratch/E1/p8` passes a number by `numberEnd` and compares `Bytes.slice(text, index, end) == digits`. It passes all 39 cases, `tooLongReadOnce` and the other too-long tests among them, and is 21 lines shorter with the three helpers gone.
- Fix: as in the copy.

**E6. The field `character` departs from the glossary's `char`.**
- Place: `json.ern:150`, and G.6's `UnexpectedCharacter(character : Char, at)`.
- `guide/style.md` names a `Char` `char`. The tests must write `character = char` at `json.ern:906` and `:975`.
- Fix (report-owned, the user's call): `UnexpectedCharacter(char : Char, at : Position)`.

**E7. The Tcp page contradicts itself on a reread file.**
- Place: `tcp.ern:502-505`, "The read or write waiting answers `Left(Other(text))`, in the host's words". The paragraph before (l.495) says a reread file's handshake fails with `listenTls`'s words (`key.pem: permission denied`), which `ern_tcp_tests.erl:4204ff` asserts.
- "or where none waits the first read or write given after the failure" lacks its verb.
- The page also omits E.18's "where both files are wrong, the answer names one of them" (l.758, l.762).
- Fix: "…in the host's words, or for a file reread as above what `listenTls` answers for it; where no read or write waits, the first one given after the failure answers so."

**E8. The Peer page leaves the attached-shell sentence without its consequence.**
- Place: `peer.ern:287-290`. "its answer is not held" has an ambiguous "its" and drops E.27's "so `Peer.computeAnywhere` never picks it".
- The module paragraph at `peer.ern:22` still says the node "holds what each peer told it", but answers to `utilization` are now held too.
- Fix: add the consequence, and make l.22 "told it or answered it".

**E9. The Json page does not say an earlier error wins over a repeat.**
- G.6 l.1462 says an error the text holds before the repeated object's `}` is answered in its place. The page omits it.
- `{"a": 1, "a": 2, "b": x}` gives `unexpected 'x'`, though "a" repeats first.
- Fix: add G.6's sentence to `Error`'s `RepeatedMember` paragraph.

**E10. `RepeatedMember`'s `at` is the object's `{`, where every other constructor's `at` is the offending text.**
- `Position`'s doc says "Where an error begins". A reader predicts the second name's position.
- Fix: `Position`'s doc adds "or, for a member named twice, where its object begins".

**E11. Some names do not say what they are.**
- `afterMark` (`json.ern:253`): which mark? Write `afterByteOrderMark`.
- `objectBegun` (`:429`): it answers an index but reads as an object. Write `objectStart`.
- The test lambda `at` (`:761`) builds an expected `Left`, while `at` is a `Position` elsewhere in the module.
- `unexpected`'s fault cause (`:279`) says "the byte the host raised at", but it is also called on bytes the library finds itself.

**E12. Doc blocks give reasons, against shape rule 6.**
- "which an editor may write and not show" (`json.ern:37`).
- "the host gives no position" (`:162`).
- Fix: drop both, keep the facts.

**E13. The Io page's `Other(text)` line is out of date.**
- `io.ern:77` says "another reason, in the host's words". E.1 l.261, and the Tcp and Os pages, put `Io.errorText`'s words into `Other` for a file.
- Fix: add E.1's file case.

**E14. The errorText example on the Io page shows a form the guide rejects.**
- `io.ern:357` writes `"cannot read the file: " <> Io.errorText(error)`, the form `guide/style.md` names as wrong. The guide's trigger (a literal joined to a name or a field) is not met, so the style test passes, but the page that teaches `errorText` shows the rejected form.
- Fix: bind `errorText` first and interpolate it, or make the guide say which rule applies.

**E15. The same expected-error lambda is written twice.**
- `let sequence = fn(text, column) = …` appears word for word in `tooLarge` and `brokenEscape`. The tests build expected errors with seven local lambdas in all.
- Fix: one module-level helper, as `longDigitsRefusedAt` already is.

##### Report sentence for each changed behavior

| Behavior | Report | Result |
|---|---|---|
| `UnexpectedCharacter` | G.6 bullet 2 | Matches; E1 is the report's own choice. |
| Numbers quoted as written | G.6 bullet 3 | Matches, including `[1e400-1]`, `[-1.5e+400x]` and `[1e400` at the text's end. |
| Repeat position | G.6 bullet 4, l.1462 | Matches on 13 tricky texts (escaped quote, `{` inside strings, nesting, BOM). |
| BOM | G.6 l.1451 | Matches. |
| `errorText` | G.6 l.1464, E.1 l.267 | Matches; see E1 and E2. |
| Os working directory | E.23 l.1064 | Matches: `build: no such file or directory`, `afile: the wrong kind of file`, `locked: permission denied`, empty directory `Left(Io.NotFound)`. |
| listenTls / connectTls files | E.18 | Matches: `missing.pem: no such file or directory`, `.: the wrong kind of file`. |
| Reread handshake failure (E.18) | E.18 | Not run: it needs the host's 2-minute look. |
| Peer answer held (E.27) | E.27 | Not run: it needs two nodes. |

##### Where the language made the code harder

**L1. A byte is compared with the hex code of an ASCII character.**
- `Some(0x5C)` stands for `\`, and `0x2D`, `0x2E`, `0x65`/`0x45` and `0x2B` for `-`, `.`, `e`/`E` and `+` (`json.ern:222`, `358-366`). A character literal reaches a byte only inside a bitstring pattern, so json writes `\` two ways.
- Count: 75 sites over 7 modules (json 22, base64 18, uri 16, markdown 14, terminal 2, shell region 2, crypto 1).
- The ASCII-digit test on a byte is written 5 times over 4 libraries (base64 ×2, markdown, json, uri ×2). `Char.isAsciiDigit` takes only a `Char`.

**L2. Private functions whose type names no type of their module's own.**
- 174 over `src/stdlib` and `src/libs`. The count is crude: `list.ern`'s own type is built-in.
- By module: markdown 63, json 22, uri 16, list 10, path 8, base64 8, ordered_set 7, tcp 6, string 6, utilization 6, the rest 1-4.
- json added 7 this release: `afterMark`, `numberEnd`, `digitsEnd`, `repeatEnd`, `repeatEndWithin`, `objectBegun`, `objectBegunFrom`. They are byte scanners of JSON; only the byte-digit tests point at a missing library function.

**L3. Two standard-library modules cannot share a binding without exporting it to every program.**
- `os.ern:184-222` and `tcp.ern:204-242` each bind `call_limited`, `call_unlimited`, `take_limited` and `take_unlimited`, and write `closed` and `closedOrTimedOut` word for word. This is clones.txt's largest Ernest clone, 260 tokens.
- `ern_rt:system_process/1` is bound in 6 modules. Nothing here changed this release.

**L4. A bitstring pattern hands back the rest and not its index.** json computes the index 8 times through `indexOfRest`. Only json does this.

The restated.txt lines in my part are doc blocks, which must state the facts themselves (shape rule 6), so they gave no finding. The only stale copy I found is E5's three helpers.

##### Read and not read

- **Read:** the whole E1 diff; `json.ern` and `ern_json.erl` whole; the changed doc blocks and their functions in io, os, peer and tcp; the `ern doc` pages of those five modules; E.0, E.1, E.18, E.23, E.27 and G.6; §0, §2.1, §5.10 and §11.2.16; `guide/style.md` and `docs/code_style.md`; my parts of the three listings; the host's `json.erl` for its decoders and its raises.
- **Not read:** the other stdlib modules beyond the clone lines, and the runtime's Erlang beyond `ern_tcp.erl:1990-2021` and one test.
- **Run:** probes and two copies in `scratch/E1`. No node was started, no process is left, and no large file remains.
- **A slip:** one grep across the clone matched lines of the log's and CHANGES.md's copies under `test/build` and `build/release`. I read no further and used nothing from them.

### E2: the shell's and the tools' Ernest (Opus xhigh)

E2 report: the shell's Ernest and the tools' Ernest, v0.15.0 to 4c0a1070

I ran every program in the scratch directory S=/home/jocke/.claude/projects/-home-jocke-src-ernest/probes/release_0160/scratch/E2 with CLONE/bin/ern, where CLONE=/home/jocke/.claude/jobs/40c5f19a/tmp/rc. I edited nothing in the clone (`git status` is clean). No process of mine is left running. I removed the large outputs (the site build of 4.5 MB and the build of the tools); about 700 KB of small probe files remain.

##### Defects

**E2.1.** `src/shell/ernest/shell/refusal.ern:30-38`, `trouble`:
```
Io.Timeout -> "the file system did not answer"
| Io.Invalid -> "the path is not one the host can take"
```
- **What is wrong:** one cause gets two texts. The shell writes its own words for a path the host refuses, while the other jobs write the host's words. This breaks §11's "One cause has one text in every job, and the host's words where the host has them" (toolchain.md §11, its ninth paragraph). The doc block says "in §11's words where they are a file's", but no version of the report has ever held either text: I searched report/*.md at v0.15.0 and at 4c0a1070 and found nothing. The release dropped the `NotFound` line here once `Io.errorText` gave §11's words; the two lines beside it were left. A program's `Io.errorText(Invalid)` says a third text, "invalid argument".
- **Shown**, from `$S/sr`, with a 300-character name `LONG`:
```
$ printf ':output LONG.txt\n' | ern shell
> cannot write to LONG.txt: the path is not one the host can take
$ ern build LONG.ern
ern build: LONG.ern: file name too long
$ ern run LONG.erc
ern run: LONG.erc: file name too long
```
- **Fix:** drop both lines and write `Io.errorText(error)`. Settle in §11 what an `Invalid` path and a `Timeout` say in every job (see E2.20).

**E2.2.** `tools/words.ern:45-49` (the header) and `docBlocks`, lines 370-385:
> A doc block is a run of lines whose first characters but blanks are `///` … or `//!`
- **What is wrong:** this restates v0.15.0's "consecutive `///` lines". 0.16.0's §2.2 joins `///` lines into one block whatever blank lines and comments stand among them. The checker therefore reads two blocks where the language reads one. A sentence that runs across a comment is measured as two, and a `since` line after a comment is not left out. This is the one thing in the changed code kept for an earlier rule that a later rule removed.
- **Shown:** I added a probe test to a scratch copy, `$S/t/words.ern`, on `"/// One two\n// a note among the lines\n/// three four.\nfn f() = 1\n"`:
  - `docBlocks` → `[#(1, "One two"), #(3, "three four.")]`
  - `docSentencesOf` → `[#(1, "One two"), #(3, "three four.")]`
  - `ern doc` of the same lines (`$S/split/split.ern`) renders one block: "One two / three four."
- **Today:** a scan of every tracked `.ern` found no doc block of one kind split by a blank line or a comment, so no source meets this yet.
- **Fix:** read the blocks through the toolchain's lexer, as `Site.Examples.moduleDoc` does (`ern_lexemes`), or keep a block open across blank and `//` lines until code. Rewrite the header's sentence either way.

**E2.3.** `tools/site/document.ern:233-249`, `packageHtml`:
```
None -> Right([])
```
- **What is wrong:** a package's license and platform reach the page only through the release line. `fragments/package.html` shows icon, name, purpose and release line, and no license. For a package that site/packages.md lists but site/package.conf gives no release, both are parsed and checked, then never shown.
- **Shown** in a scratch site build (root `$S/root`, `ern run build/tools/site.erc … 0.16.0 4c0a1070`): with the release, the line is `0.6.0 · Ernest 0.15.0 or later · needs http 0.3.0 or later · Linux on x86-64 · 0BSD`; with an empty manifest the package's `<li>` holds no license or platform. All five packages listed today have releases, so no visitor meets it now.
- **Fix:** show the license and platform in the fragment from the list, and keep the release line for version, needs and links. Or refuse a listed package that has no release.

**E2.4.** `tools/site/document.ern:331-334`, `packageOf`'s refusal:
> site/packages.md: a package's line is `[project](https://github.com/<owner>/<project>), license: purpose` or …
- **What is wrong:** it names neither the line nor the project, so with five lines the writer must hunt.
- **Shown** by the probe test in `$S/t/site/document.ern`: each of these got the same text with nothing to say which line was refused:
  - a trailing `/` on the URL
  - `GitHub.com` as the host
  - `MIT AND *Apache*` (emphasis splits the Text)
- **Fix:** put the item's text, or its project where a link was read, before the form.

##### Clarity

**E2.5.** The tools' pages, `ern doc tools/site.ern` and `tools/downloads.ern`. The page reads `## Site.main` and `Site.main() : Unit` with nothing else.
- **What is wrong:** every tool module opens with a `//` banner, so no page has a module description. Each `main`'s usage (`ern run site.erc root out version tag`, and Downloads' likewise) stands only in that comment. A programmer reading the page cannot run the tool. The new modules Site.Examples and Site.Packages are pages of bare declarations. 0.16.0 added `//!` for exactly this.
- **Shown:** `$S/docs/site.md`, `site_examples.md` and `downloads.md`.
- **Fix:** turn each banner into a `//!` block, with the usage in it.

**E2.6.** `tools/site/code_block.ern:354-359`, `copied`'s doc:
> the tour's and the README's …, the deployment guide's, a node's, and the report's and the release notes'
- **What is wrong:** the list of callers is stale. It is now also called by `Site.Examples`, the packages list (document.ern:190, 223), the library's opening (library.ern:120, 387) and the fixed pages (site.ern:255).
- **Shown:** `grep -rn 'CodeBlock.copied' tools` gives 16 sites.
- **Fix:** say what it does ("each block with Copy alone") and drop the list of callers.

**E2.7.** Three functions named `qualified`, with three meanings:
- `code_block.ern:629`: tokens split off the head of a list;
- `html.ern:92`: escaped HTML with `<wbr>`;
- `run.ern:452`: a `Template.Value`.

`Html.qualified`'s doc, "A module's name, or a declaration's qualified by it, which a line may break after each of its dots", describes its argument and never says it answers escaped markup. A reader who knows `Markdown`/`Template` would expect a name. Shown on the page `$S/docs/site_html.md`.
- **Fix:** rename them: `Html.breakableName` ("the name's HTML, escaped, `<wbr>` after each dot"), `Run.breakableName`, and `CodeBlock.nameTokens`.

**E2.8.** The address `"/packages/\{project}/"` is built at three sites that must agree: `links.ern:119`, `packages.ern:82` and `document.ern:263`. docs/code_style.md says "A repeated form becomes a helper where its copies must agree".
- **Fix:** add `Packages.address(project)` and call it at all three.

**E2.9.** `tools/words.ern:112`:
```
"examples/*.ern", "examples/upgrade/*/*.ern"
```
- **What is wrong:** the second pathspec is redundant. git's `*` crosses `/`, so the first already lists the upgrade programs. The line suggests a depth limit that does not exist.
- **Shown:** `git -C CLONE ls-files 'examples/*.ern' | grep upgrade` prints `examples/upgrade/v1/counter.ern` and `examples/upgrade/v2/counter.ern`.
- **Fix:** drop the second pathspec.

**E2.10.** `tools/site/run.ern:52`:
```
Released(repository : String, project : String, tag : String, path : String)
```
Its only builder, `library.ern:275-278`, derives all three of repository, project and tag from one `Manifest.Release`.
- **Fix:** `Released(release : Manifest.Release, path : String)`, with the fragment reading `Manifest.repository(release)`.

**E2.11.** `tools/site/manifest.ern:30`:
```
Needs(ernest : String, packages : List(#(String, String)))
```
An unnamed pair of name and version; `document.ern:273` takes it apart as `#(name, version)`.
- **Fix:** a record such as `Need(name, version)`.

**E2.12.** `tools/site/library.ern:264`:
```
Template.Line("<h1>" <> Html.qualified(module.name) <> "</h1>")
```
Every other page's heading goes through `Run.headingHtml`/`Html.heading` (run.ern:152). This one is HTML written by hand beside them.
- **Fix:** a `Run.headingHtml` that takes a name broken as `Html.qualified` breaks it.

**E2.13.** `tools/site/packages.ern:4, 41` and `links.ern:109-138` read `build/projects/<project>/`. The pages, addresses and module are now "packages".
- **Why it stays:** this is kept for an earlier milestone's reason that still holds. Per docs/design/site.md, an older tag's generator reads build/projects/.
- **What is wrong:** no comment at these sites says so, and a reader will "fix" it.
- **Fix:** one clause at packages.ern:4.

The `/projects/` page (`site.ern:52-56`, `fixedWritten`) is kept the same way: a forward from the old address, left out of the sitemap. Its reason still holds; no finding.

##### Where the language made the work harder

**E2.14.** `Json.encode` writes an object's members in code-point order (Appendix G.6). `document.ern:286-301`, `entryText`, therefore builds the JSON by hand, encoding each value with `Json.encode(Json.Text(value))` and joining `"\"name\": …"` strings. That is a second way to write JSON, made only to keep site/package.conf's member order (name, version, url, sha256) on the button's copy.
- **Fix:** an encode that keeps the members' given order.

**E2.15.** Constructor names are unique across a module's types. code_block.ern's `Part` holds `Declaration`, so the new `HeadingKind` must be `SectionHeading | DeclarationHeading | ExamplesHeading`, every constructor carrying its type's name.
- **Shown:** `type Part = Use | Declaration` with `type HeadingKind = Section | Declaration | Examples` gives `clash.ern:2:30: [duplicate-declaration] constructor Declaration is declared twice`.

**E2.16.** `List` has no concat (list.ern exports no `concat`/`flatten`), so `List.flatMap(xs, fn(each) = each)` stands in for it.
- **Count:** 11 sites in tools/, 17 over every tracked `.ern`, counting one-line forms only. The new `examples.ern:55` is one; others are check.ern:169, run.ern:143 and 461, template.ern:81, links.ern:542, report.ern:147, book.ern:288, library.ern:121 and documents.ern:155.
- **Fix:** add `List.concat`.

**E2.17.** A hole holds only a name or a field (§2.1). So an error's words are bound first and then interpolated:
```
let errorText = Io.errorText(error); "cannot read \{path}: \{errorText}"
```
- **Count:** 22 sites over every tracked `.ern`, 19 of them in tools/ and src/shell/ernest. 16 of those are a "cannot read/write/list…" refusal, 9 inside `Either.mapLeft(…, fn(error) = {…})`.
- `manifest.ern:96-99` (changed in this release) restates `Run.bytesOf` (run.ern:504-508) in this form.

The same bind-then-interpolate form is used at entryText's `encoded` and `joined` and at code_block's `span` (`escaped`).

**E2.18.** A regex fixed at build time becomes a constant only through
```
match Regex.compile(`…`) { Right(pattern) -> pattern | Left(error) -> fault(error.message) }
```
- **Count:** 14 sites in tools/, 22 over every tracked `.ern`. The new `code_block.ern:534` `caretLine` is one.
- **Fix:** a compile of a literal checked at build time.

**E2.19.** Private functions whose type names no type of their own program. I counted with a heuristic script, `$S/py/private_types2.py`: a head counts as naming its program's type where it names a type declared in the file or qualified by a module of the same program.
- tools/: 204 of 425; src/shell/ernest: 145 of 391.
- The changed modules: examples 3/4, document 2/12, manifest 2/4, code_block 16/58, links 21/39, site 16/21, html 4/10, packages 0/2, words 22/38.
- Examples among the new code: `Examples.programs`, `programOf` and `shownAsRun`; `CodeBlock.isOneInput`, `printed` and `span`; `Document.isRepository`.

**E2.20.** `Io.Invalid` and `Io.Timeout` carry no host reason. So the shell's Ernest cannot write the host's words that the Erlang jobs write ("file name too long"), which is the root of E2.1.

##### Checked, and in agreement
- **`since 0.16.0`:** neither new module (Site.Examples, Site.Packages, which has no module doc at all) nor any added export ends its doc block with it. The added exports are `CodeBlock.Headed`/`HeadingKind`, `Document.repositories`/`packagesWritten`, `Examples.written`, `Html.qualified`, `Manifest.Needs`/`repositoriesOrigin`/`needs`, `Packages.Packages`/`written`, and `Run.Source`/`qualified`. This is consistent: E.0 shape rule 6 (library.md:210, 217) governs the library, and no module or declaration under tools/ or src/shell/ernest carries a `since` line (the only hit is a test string at words.ern:758).
- **The `use`s the release added** all meet guide/style.md's rule: `install.ern` `use Shell.Refusal` (2 sites) and `use Unpack.Rules` (74), `unpack.ern` `use Shell.Refusal` (2), and `downloads.ern` `use Site.Manifest` (2). `unpack/rules.ern:413` writes `Shell.Refusal.trouble` whole, once.
- **The two new `foreign fn`s** are both justified under E.0 rule 1: `Examples.moduleDoc` (`ern_lexemes:module_doc/1`, the toolchain's lexer) and `Complete.browseNames` (`ern_shell:browse_names/0`, whose session state lives in Erlang).
- **`CodeBlock.isOneInput` against the shell:** eight pasted inputs through a pseudo-terminal, and every verdict agreed.
- **The shell:**
  - §11.5's caret and `-` lines are as described;
  - `:type use Lib.Box` gives "…a `let`, a declaration or a `use` is not one";
  - completion after `:forget` and `:browse` offers a `use`'s last segment, listed as the `use` prints;
  - `:forget Box` removes the `use`;
  - the peer line matches §11.2.16.
- **The site build:** the examples' pages, their titles "· Examples", the package module page linking a doc example's `use Epx.Gc` to `/packages/ernest-epx/epx/gc.html#Epx.Gc.size`, the footer "src/epx.ern of ernest-epx v0.6.0", the sitemap without /projects/, and the reserved words of §2.4 colored as code_block's test says.
- **`ern test`** passes on code_block, document, examples, manifest and links.
- **The clones listing:** both pairs in this part (complete.ern:568-585/698-717 and words.ern:653-674/774-794) are runs of tests of one shape. No finding.

##### What I read, and what not
- **Read:** the E2 and common briefs; the diff whole; my part's lines of sizes.txt, clones.txt and restated.txt.
- **Read whole at 4c0a1070, each changed module:** install, unpack, unpack/rules (the changed parts), shell, shell/command, shell/complete and shell/refusal; downloads, words, site, and site/ code_block, document, examples, html, library, links, manifest, packages and run.
- **Read, as each changed module's page and around it:**
  - the `ern doc` page of each;
  - the changed functions of tools/ern_lexemes.erl;
  - ern_shell.erl's `browse_names`, `session_names` and `use_names`;
  - the site's templates, site/packages.md, site/package.conf and examples/README.md;
  - the lines of docs/design/site.md that the code cites.
- **The report:** shell.md §11.2 whole; toolchain.md §11's opening, §11.2's `ern test` reading, §11.4, §11.5's opening, and §11.9's parts on the manifest, root and build; language.md §0, §2.1-2.4 and §4.2; library.md E.0, E.1's `errorText` and G.6; guide/style.md; docs/code_style.md.
- **Not read:** the log, the plan, other readers' material, and the shell's Erlang beyond those foreign targets.
- **Not read whole:** the unchanged tool modules (book, check, report, template, citations…), which I only counted with grep.
- **Not run or not read for the build directory's name:** I did not run `make install` (I used the built clone's bin/ern), and did not read the Makefile's site target, so E2.13's reason for build/projects/ rests on site.md alone.
- **Not shown:** the Timeout half of E2.1 (a file system that does not answer); that finding is shown for `Invalid` only.

### E3: the examples (Opus xhigh)

Reader E3: the examples and the tour's programs, 0.16.0 release review (clone at 4c0a1070)

I found five defects. The most serious: once `upgrade/` is built, every program in `examples/` started as a node is refused. Every doc block's run, done as it is written, printed what the doc block shows. In this part I found no place where the code and the report's sentence differ.

##### Defects

**E3.1 (high). Once `upgrade/` is built, every node run in `examples/` is refused.**
- **Place:** `examples/README.md:38`, `examples/upgrade/v1/counter.ern:20-23`, and v2's doc block.
- **Quote:** "`upgrade/` is one module, `Counter`, in two directories, and each is built as a directory, `ern build upgrade/v1`".
- **What is wrong:** the upgrade's doc blocks build `upgrade/v1` and `upgrade/v2` inside `examples/`. After that, the `--config-dir` run that each node program's doc block gives is refused: `mandelbrot`, `sharded_store` and `remote_counter`. This is the rule of toolchain.md:175 and language.md:1263 (§8.7), applied as stated. The examples lead the user into it, and the README lists `upgrade/` before `sharded_store`.
- **Shown:** in a fresh copy of `examples/`, `ern build upgrade/v1`, then the doc blocks' `ern config` lines, then `ern run --config-dir a mandelbrot.erc`. It prints `ern run: upgrade/v1/counter.erc holds Counter, not Upgrade.V1.Counter; remove it, or keep a build root outside the program's root`, status 1. `remote_counter.erc` and `sharded_store.erc` get the same refusal. Without `--config-dir` they run.
- **Fix:** give `upgrade/`'s two builds a build root outside `examples/` in their doc blocks, or move `upgrade/` out of the examples' root. Say so in the README.

**E3.2 (medium). `mandelbrot` hides every failed compute, and its doc block omits why the bindings can cross.**
- **Place:** `mandelbrot.ern:104` and `:19-21`.
- **Quote:** `| Left(_) -> #(row(index), false)`, and "the function brings what it names, `row`, `shade`, `escapeTime` and the bindings they read".
- **What is wrong:** the four bindings reach a peer only because each is a constant (§8.7, language.md:1325). `Left(_)` hides every failure.
- **Shown:** with `let limit = Int.max(30, 1)`, run on `a` against a bare `b`. `a` prints only `peers computed 0 of 24 rows`. `b`'s stderr says, 24 times, `the peer a's compute at Mandelbrot.computedRow:102 was not loaded: the binding Mandelbrot.limit has no value here`. The guide's own `placed.ern` (§8.1, *Which peer*) falls back only on `Left(Io.Unreachable) or Left(Io.NotListed)`.
- **Fix:** match those two, as the guide does, and say any other `Left` with `Io.errorText`. Write "the bindings they read, each a constant, which crosses with its form (report §8.7)".

**E3.3 (medium-low). `services` prints an empty stock line.**
- **Place:** `services.ern:155` and `:263-264`.
- **Quote:** `"the store restarted, and holds " <> stocked(known)`.
- **What is wrong:** when `main` knows no key, the line ends with nothing after "holds".
- **Shown:** `printf 'take apples 5\ncount apples\n' | ern run services.erc 2>/dev/null | cat -A` prints `the store restarted, and holds $`.
- **Fix:** `stocked` answers "nothing" for an empty map, as `audited` answers "none".

**E3.4 (low-medium). `services` never says the store has ended.**
- **Place:** `services.ern:153`.
- **Quote:** `| Watched(Down(reason = Restarted)) ->`.
- **What is wrong:** past the group's limit (3 restarts within 10 s), the store is killed with the group. Its `Down` matches no clause and stays in the mailbox (§6.3). `main` then answers "no answer" to every later line and never says the store ended.
- **Shown:** four `take a 1` lines, then `add a 2`, `count a`, `audit`. Stderr shows `the process of Services.services:85 faulted: supervisor restart limit reached`. Stdout then shows `add a 2: no answer`, `count a: no answer`, `audit: no answer`, status 0.
- **Fix:** add a clause `Watched(down)` that says the store ended, with `Io.show(down.reason)`, and ends.

**E3.5 (low; the code predates this release).** `upgrade/v2/counter.ern:131`, `told(left)`, waits without a limit for a `Moved` from each peer whose `Peer.spawn` answered `Right`. A peer lost after that leaves the tool waiting forever, and a `--config-dir` node finds no deadlock (§8.6). I did not show this with a run. Fix: spawn with `Peer.spawnMonitored`, and count a `Down` as a peer that did not tell.

##### Clarity

**E3.6. Pages say nothing of the functions the doc blocks tell the user to run.**
- **Place:** `upgrade/v2/counter.ern:110-111`, `upgrade/v1/counter.ern:30`, `remote_counter.ern:51-54`.
- **What is wrong:** `Counter.moved`, `Counter.serve` and `RemoteCounter.serve` carry `//` comments, so their `ern doc` pages and `:doc` show no word for them.
- **Shown:** `ern doc counter.ern` in v2 writes `## Counter.moved` and the code line `Counter.moved() : Int`, and nothing more.
- Each new program's page also names a private type it never shows: `receiving TableMsg`, `StoreMsg`, `MainMsg`.
- **Fix:** `///` on `serve` and `moved`.

**E3.7.** `mandelbrot.ern:117`, `let index = count * 9 / limit;`. The 9 is `String.size(shades) - 1` written as a number, so another `shades` mis-shades without a word. Fix: `count * (String.size(shades) - 1) / limit`.

**E3.8. Names.**
- `services.ern:175` `obeyed`, `:199` `told` and `mandelbrot.ern:101` `computedRow` each act: they call or print. guide/style.md says a function that acts is a verb whatever it answers. code_style.md's past-participle rule pulls the other way, and the verb fits better here. `told` says neither what it does nor what it gives.
- `Watched(Down)` (`services.ern:78`) names the watching, not the event; `sharded_store`'s `ShardLost` and `StoreEnded` are the form.
- `HoldsLeft` (`philosophers.ern:45`) is an event not in the past tense.
- `stocked` (`:263`) is the stock as text.
- Fix: `obey`, `tellHeld`, `computeRow`, `StoreDown`, `TookLeft`, `stockText`.

**E3.9.** `philosophers.ern:21-24`, "Beneath its trace the report lists … (report §12.4)". In one sentence "report" names both `ern run`'s fault report and the language report. Fix: "Beneath its trace `ern run` lists …".

**E3.10.** `mandelbrot.ern:18`, "the function's code crosses as a spawn's does (report §12.6)". The code crosses by §12.7's exchange. Fix: cite §12.6 and §12.7.

**E3.11.** `sharded_store.ern:107-111` and `:131` read `Peer.peers()` twice. Each unreachable peer is said on stdout (`no shard on b: unreachable`) and the refusal after it on stderr; I ran this with the peers down. Fix: bind the peers once, and print the per-peer line with `printlnError`.

**E3.12.** `examples/README.md:3`, "Lines counts the lines of a program's code". The column counts the lines below the doc block, comments and blank lines among them: `mandelbrot` shows 53 where its code alone is 33 lines. Fix: "the lines below the doc block".

**E3.13.**
- `services.ern:96`, `let asked = -by;`, shadows the module's own function `asked` (`:233`).
- `held` names an `Int` in `storing` and an `Option(Int)` in `change` and `told`.
- Fix: `let wanted = -by;`, and a name of its own for the `Option(Int)`.

##### Where the language made the work harder

- **E3.14. A warm-up that should not be needed.**
  - **Place:** `mandelbrot.ern:89`, `let _ = List.map(Peer.peers(), fn(name) = Peer.utilization(name, 5000));`.
  - **Why it is there:** E.27 says "A telling opens no connection", so `computeAnywhere` passes over a listed, running peer until something else connects to it.
  - **Shown:** with the line removed and `b` up, the run prints `peers computed 0 of 24 rows`.
  - **Count:** 1 site in the sources. The guide's §8.1 tells every program that picks a peer as it starts to write it.
  - **Cost:** the asks wait one peer after another, each up to 5 s.
- **E3.15. Something invisible: a binding reaches a bare peer only as a constant (§8.7).** Nothing at the call site shows it, and only the peer's terminal says so (E3.2's run).
- **E3.16. Repeated form: a binding made only to fill an interpolation hole.**
  - **Count:** 115 sites over `src/`, `tools/`, `examples/` and `tour/`; 24 of them are `let errorText = (Io.)errorText(…)`.
  - **This release:** new code adds 5 (`mandelbrot:95`, `services:96`, `sharded_store:109`, `:130`, `:181`).
  - **Why:** §2.5 refuses a call in a hole, and guide/style.md prescribes the binding.
- **E3.17. Repeated form: the standard-input reader.**
  - **Place:** `services.ern:163-171` and `sharded_store.ern:161-169` are one function under one comment, with the same `Line(line, reply)` and `InputEnded` constructors. The guide's §5.5 teaches the same reader.
  - **Count:** 2 sites in the sources, 3 with the guide.
  - Keys arrive as messages and lines do not. Commit af2ba727 records "standard input stays a pull", so this is a count only.
- **E3.18. Repeated form: a fault for a `List.get` index that is known to be in range.** `sharded_store.ern:212-215` and `snake.ern:258-260`, 2 sites; `None -> fault(` stands at 34 sites over the sources. guide/style.md prescribes the fault.
- **E3.19. Repeated form: three lists zipped by nesting.** `List.zip(names, List.zip(forks, rights))` with the pattern `#(name, #(left, right))` (`philosophers.ern:54`). 3 sites: also `markdown.ern:1947` and `tools/site/run.ern:235`. A three-list zip is a composition, which E.0 rule 4 refuses.
- **E3.20. A second way to drop a value.** `List.forEach` takes `(a) -> Unit`, so `mandelbrot` builds a list only to drop it, `let _ = List.map(…)` (1 site). `file_sync.ern:117` and `shell/history.ern:39` write `forEach(…, fn(x) = { let _ = …; Unit })` (2 sites).
- **E3.21. Private functions whose type names no type of the program's own.**
  - **Count:** 596 of 1286 private top-level functions over `src/`, `tools/`, `examples/` and `tour/`.
  - **In the changed modules:** `mandelbrot` 4 of 4; `services` 9 of 15 (`obeyed`, `told`, `stockOf`, `change`, `asked`, `counted`, `inStock`, `audited`, `stocked`); `philosophers` and `sharded_store` 0.
  - None belongs in the library: each is the program's domain, a composition, or a policy that E.0 rules 3 and 4 refuse.

##### Kept for a reason that has gone

`wc.ern:78` and `file_sync.ern:223` keep the same helper, `errorText`. This release removed its `NotFound` case, since E.1 now says "no such file or directory". What is left rewords one constructor: "the wrong kind of file" becomes "not a regular file" (`ern run wc.erc upgrade` prints `wc: upgrade: not a regular file`). Whether one rewording earns two copies is your call. I found nothing else.

##### What the brief asked me to say

- **`since 0.16.0`:** `mandelbrot`, `philosophers` and `sharded_store` appeared. None of their doc blocks ends with `since 0.16.0`, and none is owed: E.0 shape rule 6 binds a library's module, and these are programs. The diff added no declaration to a module's exports; `services`' `main` changed only its type.
- **`use`:** the release added none in `examples/` or `tour/`.
- **`foreign fn`:** none in the changed code. `tour/7` and `tour/8`'s `systemInfo` are unchanged.
- **The tour:** only `tour/README.md` changed. Its new claim name, its refusal text (`shell.ern:2344`, which the tour quotes without its `ern shell:` prefix) and its packages link all check out.
- **Changed behaviors against the report:** each matched its sentence.

| Program | Sections |
|---|---|
| `wc`, `file_sync` | E.1 |
| `snake` | E.5 `slice` |
| `services` | §6.9, E.22 |
| `philosophers` | §8.6, §12.4 |
| `mandelbrot` | E.21, E.27, §8.7 |
| `sharded_store` | E.27, §8.7: `Unreachable` at `C-c`, `ProgramEnd` at `ern stop` |

##### What I ran
- **Each doc block's run, compared with what it shows:**
  - `hello`, `wc`, `word_frequency`, `interpreter`, `shout` (with `nc`) and `file_sync` (with a 7 s wait).
  - `services` three times, and under a pty.
  - `philosophers` under a pty, status 1.
  - `snake` in a 12×60 pty to tick 20.
  - `mandelbrot` alone and from `a` to `b` (24 of 24).
  - `sharded_store` alone, with its peers down, and on `a`, `b`, `c`, once with `C-c` typed into `c`'s pty and once with `ern stop c`.
  - `remote_counter` alone and from `a` to `b`.
  - The upgrade, alone and with v1 on `b` and v2's tool on `a`.
- **Checks:** `ern test` on `file_sync` and `snake`; `ern format --check` on the four changed programs; `ern doc` on each module.
- **Stderr stamps:** when stderr is not a terminal its lines begin with a time (§11.2). The doc blocks show the terminal's form, which the pty runs matched.
- **A caveat for testing `C-c`:** a node started in the background from a non-interactive shell inherits SIGINT ignored. I restored it with `env --default-signal=INT` to reproduce `C-c`; this is not a defect.
- **Not run:** the upgrade's `ern shell --attach` path, and `philosophers` on a `--config-dir` node.
- **Cleanup:** every node I started is stopped and the listening ports are clear. The clone is untouched, and the scratch directory holds 1.2 MB.

##### What I read and did not read
- **Read:**
  - The E3 diff whole, and every changed module whole in the clone.
  - The `ern doc` page of each.
  - My lines of `sizes.txt`; no example appears in `clones.txt` or `restated.txt`.
  - Report §0, §2.2, §2.5, §6.3–6.9, §8.6, §8.7 (parts), §11.2 (fault lines), §11.4, §12.4, §12.6, §12.7, and E.0, E.1, E.2, E.5, E.21, E.22, E.27.
  - `guide/style.md` and `docs/code_style.md`.
  - For comparison: the guide's §8.1 *Which peer*, its §5.5 reader and `why.md`'s compute claim, and CHANGES.md's lines on the examples.
- **Not read:** the log, the plan, the repository's tests (so I cannot say why they miss E3.1), and the unchanged bodies of `interpreter`, `shout` and `word_frequency` beyond their heads.

My scratch files are in `/home/jocke/.claude/projects/-home-jocke-src-ernest/probes/release_0160/scratch/E3`.

### S: security (Opus xhigh)

#### Reader S (security): Ernest 0.16.0 release review, clone at 4c0a1070

Scratch directory: `/home/jocke/.claude/projects/-home-jocke-src-ernest/probes/release_0160/scratch/S`. Programs are under `tls/` and `json/`. Every run has ended, and no beam process of mine is left; I checked by each process's working directory.

##### Defects

###### Real exposures

**S1. A key the host cannot use, written over a running TLS listener's key, puts the private key on standard error, and `Tcp.accept` then never answers.**
- **Place:** `src/runtime/ern_tcp.erl:1044`, `handed_over/4`, which is new in this release.
- **Quote:** `case ssl:controlling_process(Socket, Pid) of {error, closed} -> {shaken, ssl:handshake(Socket, infinity)}; _ -> handshaking`
- **What is wrong:**
  - The key is a real X25519 key, or any PKCS#8 key of an algorithm the host does not take. The host re-reads it at the next handshake, and its connection process crashes in `ssl_config:group_pairs` with a `function_clause`.
  - The host's `ssl_gen_statem:call` turns only noproc, normal and shutdown into `{error, closed}`. Any other exit is re-raised, so `ssl:controlling_process` raises. Nothing in `handed_over/4` or `held_open/3` catches it, so the accept's worker dies.
  - The listener then only removes the request in `worker_ended/2` (line 838) and never answers it. The caller's accept carries no timer of its own, so `Tcp.accept(l, 5000)` waits forever, and `acceptForever` the same.
  - The host's CRASH REPORT and SUPERVISOR REPORT reach standard error, and `said_otherwise/2` in `ern_cli.erl` does not drop them. Both hold `private_key => {'PrivateKeyInfo',...,<<4,32,K...>>}`, which is the whole private key.
  - This breaks two rules:
    - §11: "The host's report of an outcome that the program sees as a value … is not written."
    - E.18: a handshake that meets a refused file "fails with what `listenTls` answers for the file", here `p8x25519.pem: not a key`, and never with the host's reason, "which may hold the key".
- **Shown:** `tls/swap2.ern` listens on `live_cert.pem` and `live_key.pem`, writes an X25519 key over the key file, sleeps 125 s so the host re-reads it on its own, then connects and calls `Tcp.accept(listener, 5000)`.
  - Command: `timeout 150 ern run swap2.erc p8x25519.pem key`
  - Standard output: `accepting at …`, then `client: Left(Io.Closed)`, then status 124. The accept answered nothing in the 25 s after its 5 s limit.
  - Standard error holds 9303 bytes, with `private_key=>{'PrivateKeyInfo',v1,{…{1,3,101,110}…},<<4,32,…>>`. Those 32 bytes are the key file's own: `openssl pkey -outform DER | tail -c 32` gives the same bytes.
  - The same happened in 6 of 6 faster runs that force the re-read with `ssl:clear_pem_cache/0` (`tls/swap.ern`).
  - In isolation, `erl` showed `ssl:controlling_process` raising `{function_clause,…}` in 2 of 3 runs and answering `{error, closed}` in the third.
- **Who supplies the input:** whoever writes the key file, such as an operator or a certificate-renewal tool. After that, any TLS client decides when the leak and the hang happen.
- **Fix:** catch an exit in `handed_over/4` and answer it as the failed handshake, in the key's words (`not a key`). Also drop the host's crash and supervisor reports of a TLS connection process in `said_otherwise/2`.

**S2. `listenTls` puts the whole private key in its answer when a key block carries a stray `Proc-Type: 4,ENCRYPTED` line.**
- **Place:** `src/runtime/ern_tcp.erl:480` (`guarded/1`), `:763` (`failed/2`) and `:1936` (the `io_error(ssl, Error)` catch-all).
- **Quote:** `guarded(Call) -> try Call() catch _:Error -> {error, Error} end.`
- **What is wrong:**
  - The host's `ssl_config:handle_key_file` and `do_handle_cert_file` call `public_key:pem_decode` outside any `try`. For such a block, `pubkey_pem:decode_pem_entry` raises `{badmatch, [NextLine]}`, and the next line is the key's base64.
  - `guarded` passes the raise on to `io_error/2`, which writes the host's term.
  - This breaks E.18: "for any other reason of a key's `not a key`, never the host's reason, which may hold the key". The answer does not name the file either.
  - The comment at line 382 ("its reason, which may hold the key, is dropped") holds for Ernest's own check, but the host's answer then carries the key.
  - A combined certificate file, holding the certificate and such a key block, answers the same.
- **Shown:** `tls/listen.ern` prints `listenTls`'s answer. `proctype.pem` is `key.pem` with a `Proc-Type: 4,ENCRYPTED` line put after its first line.
  - `ern run listen.erc cert.pem proctype.pem` printed `Io.Other("{badmatch,[\"MC4CAQAw…\"]}")`. That is the whole Ed25519 key, byte for byte (its bytes elided here; the key was the reader's own, made for the test).
  - `ern run listen.erc combined.pem key.pem` printed the same.
  - At a handshake the same file answers `live_key.pem: not one key`, so only `listenTls` leaks it.
- **Who supplies the input:** whoever writes the key file or the certificate file. The program usually logs or shows its listen error.
- **Fix:** in `listening/1`, map any raise from `ssl:listen` to the file it concerns, with Ernest's own words (`key.pem: not a key`, `cert.pem: no certificate`), and never write the raised term.

###### Other defects

**S3. TLS file failures are not said as E.18 says: the file is not named, and a handshake's words differ from `listenTls`'s.**
- **Place:** `src/runtime/ern_tcp.erl:1926–1942`, `io_error/2`. The clauses match only `{options, {Opt, …}}`.
- **Quote, E.18:** "the file's name and what is wrong on one line", and "Such a handshake fails with what `listenTls` answers for the file". The new `tcp.ern:495` doc repeats the second rule.
- **What is wrong:** the host's `{keyfile, Reason}`, thrown at a handshake, and a raise at listen both fall to the catch-all.
- **Shown:**
  - `ern run listen.erc cert.pem nob64.pem` answers `Io.Other("missing_padding")`, with no file named.
  - Under a live listener (`swap.erc`):
    - `enc.pem` answers `Left(Io.Other("{keyfile,badarg}"))`, where `listenTls` answers `enc.pem: not a key`;
    - `nob64.pem` answers `Left(Io.Other("{keyfile,missing_padding}"))`.
- **Who supplies the input:** whoever writes the key file.
- **Fix:** answer `{keyfile, R}` as `refused_file(keyfile, KeyFile, R)`, using the listener's own key path, and a raise at listen likewise.

###### Hardening

**S4. `Peer.utilization` holds a peer's answer without the guard that a telling gets.**
- **Place:** `src/runtime/ern_peer.erl:465`, against `src/nodes/ern_gateway.erl:161`.
- **Quote:** the new clause is `{Utilization, Interval} when is_float(Utilization) -> ok = hold_answer(Node, Utilization, Interval)`. A telling must instead pass `is_float(Utilization), Utilization >= 0.0, is_integer(Interval), Interval >= 1`.
- **What is wrong:** a faulty peer's answer can carry any `Interval` and a utilization below 0.0, and it goes into the shared table.
  - It is then met in another process. `pick/0` (`2 * Interval`) raises `badarith` in whichever process calls `Peer.computeAnywhere`.
  - A negative utilization wins every draw.
  - §8.4 says a faulty peer's value "is met where the receiving process matches on it".
  - A listed peer can already run code on the node, so this is hardening and not an exposure.
- **Not shown by a run;** read only.
- **Who supplies the input:** a listed peer, a faulty one or foreign code on it.
- **Fix:** give the answer the telling's guard, and treat any other answer as one that is not held.

**S5. `Json.parse` of a text that names a member twice costs about twelve parses.** This is new this release: `repeatEnd`, `json.ern:410`, finds the object's `{` by halving, one decode of a prefix per step.
- **Shown:** `json/big.ern` on 2,600,018 bytes printed `plain: parsed in 172 ms` and `repeated: the member "a" named twice … column 2600002 in 2129 ms`.
- **Who supplies the input:** a far end that sends JSON.
- **Fix:** find the object's `{` in one scan of the text (the cost is n log n now).

**S6. `Json.errorText` quotes an unreadable number whole.** It is at `json.ern:669–671`, and G.6 asks for it, but a far end then sets the size of a program's log line.
- **Shown:** `json/long.ern` printed `1000036 characters in 16 ms: unexpected \`100000000000000000…`.
- **Fix:** cut a quoted sequence at a bound, and say that it was cut.

##### Matters of clarity

**S7. `ern_tcp.erl:382`, in the comment on `is_another_key/2`, says the reason "which may hold the key, is dropped".** That holds for Ernest's own check, but the host's own answer for the same file still carries the key (S2). The comment should say so, or the code should make it true.

##### Where the language made the work harder

**S8. `Test.faults`' text for a return is `expected the fault c, got a return`.** E.24 shows only `got a return`, so a `match` on `Test.Failed("got a return")` never matched. A program that asks whether a call faults at all must name a cause and then test the text.

**S9. A hole in a string takes only a name or a field.** `"listen: \{Io.show(error)}"` is refused, so I bound the value first or wrote `<>`. The help said so.

**S10. `List.each` was refused as `unknown name List.each`, with no hint at `List.forEach`.**

Other checks that came back clean:
- 4000 random mutations of JSON texts (`json/fuzz.ern`) found no fault in `parse` or `errorText`.
- The new `NotLoaded` names (`ern_namespace:atom_text/1`) take only UTF-8 text from a peer, which `ern_exchange:is_text/1` checks.
- `ern install` refuses a URL and writes its controls as `\x1B`.
- `site.js`'s new `data-entry` Copy writes only to the clipboard, from JSON the site's own generator encodes.
- A TLS certificate file written over a live listener (corrupt, short, key-only, garbage) did not hang and leaked nothing.

**Kept for a reason a later rule removed:** none found in my area.

##### What I read and what I did not

**Read:**
- Report: §8.4; §11 (on the host's reports); §11.2 opening, 11.2.15 and 11.2.16; §11.3; §11.9; E.17; E.18; E.23; G.6; E.27's utilization rules; §12.6's frames.
- c3: all runtime and nodes code hunks; its tests only skimmed.
- c4: the first ~350 lines of the `ern_shell.erl` diff, then hunk headings only; test files not read.
- e1: `ern_json.erl`; `json.ern`'s `parse` and `errorText` code; `io`, `os`, `peer` and `tcp`.
- e2: the shell part only (`install`, `shell`, `command`, `complete`, `refusal`, `unpack`).
- c5: `ern_cli.erl` whole, and the first ~300 lines of `ern_examples.erl`.
- c6: `ern_namespace`, `ern_build` and `ern_package`; tests not read.
- The `site.js` diff, plus a scan of the whole file for DOM sinks.
- The host's `ssl_config`, `ssl_gen_statem` and `pubkey_pem` sources, to follow S1 to S3.

**Not done:**
- I did not run `make install`, so I did not exercise `ern install` or `ern unpack` against an archive. Their code is unchanged but for `use` renames.
- I did not run a two-node peer test, so S4 is unshown.
- I did not read the helper's C, which is unchanged since v0.15.0, or `history.ern`, which has no code change.
- I did not read the libraries other than json, or `tools/site`.
- I did not check whether S1's crash report and S2's raise path were already present in v0.15.0. `handed_over/4`, and with it S1's hang, is new.

### W: the costs (Opus xhigh)

W of 0.16.0: costs. The clone at 4c0a1070 was measured against 0.15.0 (old015). All runs were pinned to cores 0-3 with HOME set to the scratch directory. Peak is ru_maxrss from wait4. E is 0.16.0 and O is 0.15.0. The scripts and logs are in /home/jocke/.claude/projects/-home-jocke-src-ernest/probes/release_0160/scratch/W/. The large inputs (about 1.6 GB) are removed and no process I started is left running.

Resting figures: `ern build` of a tiny file takes 0.27 s and 89 MB on E, 0.18 s and 81 MB on O. A tiny `ern run` takes 0.21–0.23 s and 90–93 MB on both. A running node holds 47–55 MB (erlang:memory total). The shell answers an input in 2.4 ms at the start of a session.

##### Findings

**W1. `Json.parse` of a text that names a member twice costs log₂N + 1 full decodes.**
- Place: src/libs/json/json.ern:220 calls `repeatEnd`/`repeatEndWithin` (410–424), which binary-search over prefix decodes.
- Time, repeat in the last object, 1/10/100 MB: E 282 / 3,833 / 35,300 ms; O 18 / 177 / 1,496 ms. A valid parse of the same size takes 29 / 305 / 2,842 ms.
- Repeat in the middle: E 119 / 1,943 / 22,089 ms; O 9 / 107 / 753 ms.
- One large object with the repeat last: E 331 / 3,883 / 50,644 ms; O 25 / 325 / 3,327 ms.
- Peak at 100 MB: 4,114 MB against 3,416 MB, and 2,132 against 1,668 MB for the middle case. That is about 41× the text, the host decoder's own peak (already a known issue).
- Growth is N log N, so it does not pass the floor's growth rule. Against the host's best way it is 10–25×.
- Report: G.6 states no cost for the position. runtime.md:23 says an addition costs "a fraction … never a multiple" unless the section states its cost. The log (2026-12-21, *The repeat's position*) decided this search on a 1 MB measure.
- Made by this release: 0.15.0 answered without a position, in one decode.
- A first user meets it in a server that parses untrusted bodies. A 1 MB body with a repeat costs 282 ms of CPU instead of 29 ms, about a 10× amplification per request.
- Fix, the host's way, measured in plain erl (j/jhost.erl):
  - In `ern_json:decoders/0`, `object_start` numbers each object as it begins and the repeat is thrown with its number. One `json:decode` takes 1,514 ms at 100 MB.
  - One scan then counts the `{` outside strings to that number: 193 ms at 100 MB, 2 ms at 1 MB.
  - Together that is about 1.7 s against 35.3 s, at the same line and column.

**W2. The lexer is worse than quadratic in comments that stand among one doc block's lines.**
- Place: src/toolchain/lexer/ern_lexer.erl:266–279. Line 276, `{DocLines, Later ++ Comments, …}`, sits in a body-recursive `doc_block/6`. It runs whether or not the `comments` option is given.
- Input: one doc block whose `///` lines each have a `//` comment after them, at 4,000 / 16,000 / 64,000 lines.

| | 4,000 | 16,000 | 64,000 | Plain 64,000-line block |
|---|---|---|---|---|
| `ern build` | 0.30 s | 0.71 s | 8.67 s (366 MB) | 0.51 s |
| `ern format --check` | 0.19 s | 1.50 s | 25.0 s (779 MB) | 0.90 s |
| Lexer alone, one core | 28 ms | 826 ms | 22,707 ms | 129 ms |

- A block with blank lines between its lines is linear.
- Report: language §2.2 joins doc lines across comments. runtime.md:23 says cost grows with the operation's own input.
- Made by this release: 0.15.0 refused such input with "a doc block stands directly above…".
- No first user meets it; it takes thousands of comments inside one block. Every job that lexes the file pays it.
- Fix: gather the comments in an accumulator passed down the recursion, which makes it O(C).

**W3. Completion's names cost (names in scope) × (session `use`s) on every Tab.**
- Place: src/shell/ern_shell.erl:2200–2238. `used_names/2` calls `nearest_target/2` for each name, which matches it against every `use` and sorts.
- Time of `ern_shell:names/0`, timed inside the session, at 0 / 250 / 1,000 / 2,000 uses: E 2 / 175 / 1,390 / 5,100 ms; O with the same loads and no uses: 2 / 3 / 6 / 11 ms.
- Report: §11.2 *Completion*.
- Made by this release.
- A first user's session, with tens of uses, stays in milliseconds. At 250 uses a Tab lags 175 ms.
- Fix: a map from each target's text to its `use`, looked up by each name's segment prefixes.

**W4. Every shell input re-resolves all of the session's `use`s.**
- Place: src/shell/ern_shell.erl:1221–1235, `input_resolved/4`, which prepends every session `use` and calls `ern_resolve:resolved/3`.
- Input: line mode from a pipe; U `:load`s, U `use`s, U bindings, then 200 inputs of `1`.
- Per later input, at 250 / 1,000 / 4,000 uses: E 4.6 / 9.7 / 40.7 ms; O, with the same loads and bindings and no uses, 4.0 / 7.8 / 32.3 ms.
- The `use` inputs themselves grow with the square of their count: 0.54 / 3.2 / 46.0 s for 250 / 1,000 / 4,000.
- Whole session at 4,000: 181.9 s and 583 MB against 115.1 s and 543 MB.
- `:bindings` at 4,000: 329 ms against 305 ms.
- Made by this release. No first user meets it.
- Fix: keep the session's resolved `use`s in its scope, and resolve only the input's own `use`s and names.

**W5. A module's `use`s are checked in time square in their count.**
- Place: src/toolchain/checker/ern_resolve.erl:531–555, `first_refused/4`, which scans `Earlier` per `use` and builds `Earlier ++ [Use]`. Also ern_typecheck.erl:434–441, `use_target/6`, which builds `Standing` (interfaces plus `maps:keys(Modules)`) for each `use`.
- `refused_use` inside the rebuild, at 1,000 / 2,000 / 4,000 uses: 26 / 109 / 391 ms.
- Rebuild of the edited module: E 1.27 / 2.73 / 7.33 s; O 1.17 / 2.49 / 6.36 s. The rest is the host compiler on a 4,000-element list, already a known issue.
- Made by this release. No first user meets it.
- Fix: a map of last segments for the repeat check, and a standing set built once.

**W6. `ern run` with many plain `--load-path` directories is quadratic.**
- Place: src/toolchain/cli/ern_cli.erl:2076–2083, `host_path/1`, calls `ern_build:gives_up_application/2` (ern_build.erl:2956–2964) for each directory. Each call rebuilds the list of `ebin` applications over all roots.
- `ern run` with 100 / 400 / 1,600 non-`ebin` directories: E 0.21 / 0.34 / 2.17 s; O 0.20 / 0.24 / 0.54 s.
- `ebin` directories (0.59 against 0.56 s at 1,600), `--libs-dir` (0.49 against 0.47 s) and `ern build` (0.29 against 0.31 s) are flat.
- Made by this release. No first user meets it.
- Fix: compute the set of applications the `ebin` roots hold once.

**W7 (predates 0.15.0). A shell input's time grows with the session's declarations and loads.**
- After 1,000 `let`s an input of `1` takes 6.0 ms against 2.4 ms at the start; after 1,000 `fn` declarations 3.8 ms; after 1,000 `:load`s 3.7 ms. Both releases are the same.
- A session of N `let`s is square: 0.96 / 7.2 / 81 s for 250 / 1,000 / 4,000 on O.
- `input_cost_flat_test_` counts reductions (ratio 1.03), so it does not see a time growth of 1.55× after 1,000 `fn`s. The report's §11.2 has no cost sentence; the test cites one.
- Not in the known issues. No first user meets it at a few hundred inputs.

##### Checked and sound (E against O)

**Builds**
- One module of 6,671 / 19,971 / 49,896 lines in the new form (O on the old form):
  - Time: 1.67 / 4.68 / 14.1 s against 1.67 / 4.77 / 11.7 s.
  - Peak: 281 / 579 / 1,309 MB against 279 / 656 / 1,323 MB.
- On identical input E is 15% slower from about 30,000 lines: 12.7 against 11.1 s on one core, 14.0 against 11.4 s on four. The times are equal at 19,000 lines.
  - The front-end phases are equal: lex 120–139 against 111–112 ms, parse 56–60 against 59–62 ms, check 658 against 673 ms.
  - The emitted Erlang is byte-identical and every module's Code chunk is identical.
  - The gap sits in the host compiler's call. In plain erl, the host compiler's time on these forms varies by about 10% with the VM's state, with either release's forms ahead.
  - I count it as the host's, not as Ernest's work, but did not pin its cause.
- A tree of 103 / 497 / 2,002 modules with `use`s and chains broken over lines:

| | E | O |
|---|---|---|
| Fresh build | 2.38 / 10.95 / 42.38 s | 2.31 / 10.63 / 42.10 s |
| Fresh build peak | 135 / 190 / 227 MB | 129 / 196 / 229 MB |
| No-op build | 0.35 / 1.06 / 3.95 s | same |
| `ern doc`, every page | 0.48 / 1.96 / 10.19 s | 0.48 / 1.99 / 9.78 s |
| `format --check` | 0.56 / 2.31 / 8.46 s | 0.56 / 2.20 / 8.33 s |

- The format job's manifest floor check costs nothing measurable: 2.34 against 2.26 s at 497 modules, 8.48 against 8.39 s at 2,002.
- A tree of 500 / 1,000 / 2,000 / 4,000 modules each named by one `use` in one main module:
  - Fresh build: 1.47 / 2.46 / 5.29 / 12.94 s against 1.25 / 2.41 / 5.16 / 12.41 s.
  - `ern run` is equal.
  - `format --check` of the main module at 4,000 uses: 0.25 against 0.24 s.

**Doc blocks and doc examples**
- Doc blocks with blank lines among their lines, at 1,000 / 2,000 / 4,000 blocks:
  - Build: 0.92 / 1.55 / 3.17 s against 0.89 / 1.58 / 3.30 s.
  - `ern doc`: 0.22 / 0.28 / 0.45 s against 0.21 / 0.27 / 0.44 s.
  - `format --check`: 0.28 / 0.48 / 1.16 s against 0.26 / 0.57 / 1.10 s.
- A plain doc block of 64,000 lines: build 0.51 against 0.61 s; format 0.90 s and 524 MB against 1.00 s and 504 MB.
- Doc examples read by tokens, each with a `use` and declarations before its body, at 1,000 / 2,000 / 4,000:
  - `ern test`: 5.52 / 11.50 / 27.13 s against 6.13 / 12.44 / 28.98 s; peak 145–209 MB against 148–206 MB.
  - The same counts in one doc block: 4.43 / 8.75 / 18.88 s against 4.77 / 9.64 / 20.58 s. The `nthtail` for each example does not show.

**Json**, at 1 / 10 / 100 MB
- Valid text: 29 / 305 / 2,842 ms on both; peak 3.9 GB at 100 MB on both.
- Refused at the last character: 25 / 253 / 2,270 ms against 26 / 243 / 2,251 ms.
- A trailing character: equal.
- A number too large at the end: 19 / 180 / 1,526 ms against 25 / 230 / 2,085 ms.
- A byte-order mark first: now parses the whole text in 2.83 s at 100 MB. O refused it at column 1 in 0.70 s.
- `Json.errorText` takes 0 ms in every case.

**Other runtime changes**
- TLS listener whose key file is removed after the listen (the host's PEM cache cleared, as its 2-minute look does), at 1,000 / 4,000 / 16,000 failed handshakes:
  - Node memory from listening to served: +2.1–2.2 MB at every count, on both.
  - Time: 155 / 486 / 2,089 ms against 128 / 493 / 2,105 ms; peak 95–98 MB.
  - The first and last reads answer `key.pem: no such file or directory`; O answered `closed`.
- `Peer.utilization`, 10,000 / 100,000 / 1,000,000 asks:
  - 379 / 3,957 / 42,973 ms against 367 / 3,973 / 42,114 ms.
  - The asking node holds one row of 365 words and its memory is flat.
  - The hold alone costs about 1 µs in plain erl, against about 43 µs for the ask.
- Failed `on_load`, 100 / 1,000 / 10,000 calls:
  - 144 / 1,198 / 11,933 ms against 127 / 1,246 / 12,392 ms.
  - One warning, against 102 / 1,002 / 10,002 on O.
  - ETS memory flat at 918 KB.

##### Not read

- Completion at a terminal: I measured `ern_shell:names/0` inside the session (W3), not the whole Tab path through a pseudo-terminal.
- The shell at a terminal: all shell figures are line mode from a pipe.
- Many named packages: from reading, `one_holder/3` and `given_alone` cost added directories × named packages, which is small for real manifests. Not measured.
- The utilization's drop path, a peer lost between its answer and the hold. Not measured.
- The cause of the 50,000-line gap, beyond the evidence above that it is the host compiler's.
