# Reading the shell

The Ernest shell is an Ernest program: `Ernest.Shell` in [`ernest/shell.ern`](ernest/shell.ern), eight modules under [`ernest/shell/`](ernest/shell/), and a front end in Erlang for what only the compiler or the host can answer. The shell's root, `src/shell/`, holds the toolchain's Ernest: the shell, and beside it `ern unpack`'s, `Ernest.Unpack` in [`ernest/unpack.ern`](ernest/unpack.ern), over its own host half, [`ern_unpack.erl`](ern_unpack.erl), and the Ernest of `ern install` and `ern uninstall`, `Ernest.Install` in [`ernest/install.ern`](ernest/install.ern), over its own, [`ern_installation.erl`](ern_installation.erl).

The rules the three jobs share, how a package is judged and written, are `Ernest.Unpack.Rules` in [`ernest/unpack/rules.ern`](ernest/unpack/rules.ern), over `ern_unpack.erl`. A node loads `Ernest.Shell` and what stands under it, and nothing else of the root (report §11.2, *The attached shell*), so a module the shell uses stands under `Ernest.Shell`, and the jobs borrow one, `Ernest.Shell.Refusal`. This page guides an Ernest programmer through its code. What the shell does is report §11.2, cited here by the names of its paragraphs. How it is built is the design note, [`docs/design/shell.md`](../../docs/design/shell.md), cited by the names of its sections and paragraphs.

## Where to start

Start at `main` in `ernest/shell.ern`. The file reads top to bottom, in eight parts:

1. **The session**: the types of every process and the front end's handles, `main`, `attach`, `EntryMsg` and `attached`, the root of an attached session's chain, the session's start, `session`, and its own functions.
2. **Commands**: what a `:` line does.
3. **The screen**: `Showing`, what it holds beside its region, and the one process that draws.
4. **The reader**: the keys, completion, and documentation.
5. **Line mode**: `lineLoop`, where the shell reads lines rather than keys (§11.2 *Editing*).
6. **The local half**: `localHalf`, on the shell's own node, which holds the terminal and the operator's files.
7. **What the parts share**: `askLocal`, a call of the local half for a file, and `cannotWrite`, which `:output` and the screen both say.
8. **The front end**: the foreign functions through which the shell reaches the host.

Then read the modules in any order. A file's path under the source root, `src/shell/`, gives its module's name: `ernest/shell/command.ern` there, `src/shell/ernest/shell/command.ern` in the repository, is `Ernest.Shell.Command`. The shell stands under `Ernest`, a namespace no program's module may take (report §4.2), so that a program's own `Shell` is no clash. A module's source names another by its shortest form from its place, `Command.wordEnd` in `Ernest.Shell.Complete` for `Ernest.Shell.Command.wordEnd` (report §4.2), and this page names each whole. Each module under `ernest/shell/` has its tests at the foot of its file.

## The processes

The comments on the mailbox types, `ShellMsg`, `ReaderMsg`, `ScreenMsg`, `LocalMsg`, `LinesMsg` and `EntryMsg`, say who sends each message.

- **The session** is `session`, then `keyLoop`, or `lineLoop` in line mode. It holds the `State` and takes one input at a time. It runs an Ernest input in a new process and waits for it in `await`. A plain shell's `main` spawns the local half and waits for what it read, `Begun`; an attached shell's session is spawned on the node by `attached`, the root of its chain, which lives while it does.
- **The local half** is `localHalf`, then `attaching` and `served`, on the shell's own node. It holds the terminal, reads what the session needs, starts the session, and then forwards each key, writes what the screen sends, and reads and appends the operator's files. In line mode `readLines`, its reader of lines, reads a line each time the session asks.
- **The reader** is `firstPrompt`, which waits for the session's `Prompted`, a call made once the first prompt is drawn, and meanwhile passes on the interrupt, which ends a running startup input, and then `readLoop`, which receives a key the local half forwards and hands it to `read`. It passes a change of the terminal's size to the screen as `Resized`. Every other event from the terminal goes through `Ernest.Shell.Editor.edit`, whose `Edit` says what to do: show the input, show the bracket a closing one closes, submit it, cancel it, clear the screen, complete, document, or leave. `matching` stands the cursor on that bracket and waits for the next key, or half a second, before it puts it back.
- **The screen** is `screenLoop`, the only process that draws. For each message that changes what is shown it sends the local half the bytes `Ernest.Shell.Region`'s function for that message gives back, and it holds where `:output` sends what programs write, which the local half appends there in place of the terminal. In line mode it runs `plainLoop` instead, which sends text as it comes.

What each process holds, and how the session orders and queues its work, is the design note's *Processes*.

`Terminal.Resized` is the terminal's event and a bare `Resized` in `shell.ern` the screen's message, which the reader sends on taking the event.

## Start and end

`main` runs in the order the design note's *Start and end* gives.

- `holdKeys` has the local half record itself as the terminal's holder (`holdTerminal`) and subscribe to the keys where standard output has a size, and line mode is chosen where there is no size or the subscription is refused. In line mode the local half's reader of lines records itself as the holder instead.
- The local half reads the startup files and the history, and gives the session what it read, a `Desk`: by `Begun` in a plain shell, and in an attached one in its spawn of `attached` on the peer.
- The session spawns its screen and, at a terminal, its reader (`startReader`), and tells the local half the address its keys go to and the screen's process, which its node's own output goes to, `Attached`, a call; the local half binds its node's sinks to the screen (`setNodeScreen`). Then the session says the greeting, which names the version, the session's number on its node (`number`), and `:help`. It does so in either mode.
- `prompt` writes every `> `, after draining the screen: at a terminal `session` calls it after the startup files and `taking` after each input, and the prompt a line `C-c` abandoned was typed after stays for the next, the reader's `Abandoned` keeping it; in line mode `lineLoop` calls it before each line, and `moreLines` writes `... ` itself.

At a terminal `leave` ends the session: `reportRemaining` writes the faults reported until then, and `finish` takes the region away. In line mode `leaveLines` ends it, since the end of input and `:quit` come at a prompt whose line no input ended: it ends that line, and then `reportRemaining` writes the faults. A startup file's `:quit` comes before any prompt, and `leave` ends the session then at a terminal, and in line mode `leftLines`, which writes no line feed of its own.

An attached session then detaches (`detachNode`): the front end's `detach` ends its reader and its screen and leaves what it started to the node, and the root of its chain, `attached`, calls the same `detach` where the session ended by a fault; the local half's `endWithSession` ends the screen where it last drew, but after a detach, names no screen for its node from then on (`setNodeScreen`), says its line on the job's standard error (`sayEnd`), and ends the shell with its status by `Os.exit` (`end`).

## One input, end to end

At a terminal:

1. A key reaches the local half as `Pressed(event)`, which forwards it to the reader as `Key(event)`, and `Ernest.Shell.Editor.edit` answers `Submit`.
2. `continues` asks the parser (`needsMore`) whether the input takes another line. It does not, so the reader has the local half append the input to the history (`remember`), sends the screen `Entered` and the session `Typed(text)`, and starts the next line.
3. `keyLoop` receives `Typed`, sends the screen `Taken`, and calls `taking`. `taking` passes a line that is not blank to `submit`, which sends a `:` line to `perform` and any other to `evaluate`.
4. A command: `Ernest.Shell.Command.parse` answers the action and its argument, or a refusal. `obey` carries out the action.
5. Ernest: `evaluate` calls `execute`, which checks the input (`check`) and starts it (`spawnInput`). `await` waits for the input's `Done`, has the front end bind what it bound and let go what nothing reaches (`collectBound`, or `collect` for an input that faulted), and says what it came to; then, for each input's process the collection set to go (`going`), what it owned that ends with it, before it lets them go (`sayAndLetGo`, `letGo`). A fault report of the input's own process is its answer too: such a fault is one a signal brought, and no `Done` follows it.
6. `say` sends the screen `Said`, and the screen writes the bytes `Ernest.Shell.Region.said` gives back.
7. `taking` calls `prompt`, which drains the screen with a `Flush` call and writes the next `> ` (the design note's *Ordering*).

An input typed while another runs waits in the session's mailbox, and so do `C-d` and the end of input, and `C-c` kills the run, `await` reading first where the input waits (`waiting`) for its line (the design note's *Queueing*). While `:load` or `:reload` runs they wait the same, and `C-c` kills the evaluator that runs, taken by the front end's wait on it. `dropInterrupts` then takes every `Interrupted` that came, before `obey` answers (the design note's *Loading and reloading*). A reload by another session arrives as `Reloaded`, which `keyLoop` takes as it takes a fault report: `sayReload` has the front end name what the reload moved (`reloadedBy`) and sends the lines to the screen as `Noted` (the design note's *A reload said*).

In line mode `lineLoop` takes the place of steps 1 to 3. It says the fault reports and the reloads that waited (`reportPending`), writes the prompt, asks the local half for a line (`nextLine`), and says the reports that came while it waited. `takingLine` then passes the line, with the lines after it that `moreLines` takes while the parser cannot finish the input, to `submit` (the design note's *Line mode*).

## The modules

| Module | File | What it is |
|---|---|---|
| `Ernest.Shell` | [`ernest/shell.ern`](ernest/shell.ern) | The processes and the front end's declarations: all that sends, receives, or reaches the host, the local half among them, but the person's directory and the history file in it, and the questions `Ernest.Shell.Complete` asks of the front end. |
| `Ernest.Shell.Command` | [`ernest/shell/command.ern`](ernest/shell/command.ern) | The table of commands, and the parsing of a command line and of `:set`'s argument. |
| `Ernest.Shell.Editor` | [`ernest/shell/editor.ern`](ernest/shell/editor.ern) | The editor: Readline's Emacs keys and the table of them `:keys` lists, the moves between an input's lines, the walk through the history, which keeps each input as it was left, and the incremental search. |
| `Ernest.Shell.Complete` | [`ernest/shell/complete.ern`](ernest/shell/complete.ern) | Completion: what may stand at the cursor, the names that may, gathered from the session and the source root, and matching a word against them. |
| `Ernest.Shell.Region` | [`ernest/shell/region.ern`](ernest/shell/region.ern) | The live region at the foot of the terminal, and the bytes each event writes. |
| `Ernest.Shell.History` | [`ernest/shell/history.ern`](ernest/shell/history.ern) | The person's directory and the history file in it, over `Os` and `Fs`. |
| `Ernest.Shell.Listing` | [`ernest/shell/listing.ern`](ernest/shell/listing.ern) | The lines `:processes` writes: each process by its site, what it does and the bytes it holds, and each cycle of calls without limit. |
| `Ernest.Shell.Refusal` | [`ernest/shell/refusal.ern`](ernest/shell/refusal.ern) | The words a refusal is written in, which `ern unpack`, `ern install` and `ern uninstall` write too: a path named from the working directory, a control character, bidirectional control or separator as `\xHH`, the set of the last two, which the shell's escape of a fault's cause and the region's drawing of the input take too, and the host's reason for a file. |
| `Ernest.Shell.Style` | [`ernest/shell/style.ern`](ernest/shell/style.ern) | The colors. Each function is given `Markdown.Styled` or `Markdown.Plain`, as documentation is rendered. |
| `Ernest.Unpack` | [`ernest/unpack.ern`](ernest/unpack.ern) | Not part of the shell: `ern unpack`, which checks each named package's archive and unpacks it under `lib` (report §11.9), over its own host half, `ern_unpack.erl`. |
| `Ernest.Unpack.Rules` | [`ernest/unpack/rules.ern`](ernest/unpack/rules.ern) | Not part of the shell: what `ern unpack` and `ern install` share, a package's archive judged, its `ebin` held to the host's modules and to the other packages', its version read, a package staged under a dot name and withdrawn where it fails, what a run left removed, and the lock (report §11.9), over `ern_unpack.erl`. |
| `Ernest.Install` | [`ernest/install.ern`](ernest/install.ern) | Not part of the shell: `ern install` and `ern uninstall`, which enter a package into the installation's package, or take one out, and build its packages, putting back what stood where the build fails, and write and remove the packages' manual pages (report §11.9), over its own host half, `ern_installation.erl`, which lays the pages out by `Markdown` as `ern doc --man` does. |
| `Markdown` | [`libs/markdown`](../libs/markdown/markdown.ern) | A library, not part of the shell, which renders documentation. |
| `Ansi` | [`libs/ansi`](../libs/ansi/ansi.ern) | A library, not part of the shell, which writes the terminal's styles and the cursor's moves. |
| `Ets` | [`libs/ets`](../libs/ets/ets.ern) | A library, not part of the shell, whose tables an input's process owns, which the shell counts as it lets the process go. |
| `Crypto` | [`libs/crypto`](../libs/crypto/crypto.ern) | A library, not part of the shell, whose SHA-256 `Ernest.Unpack` checks an archive with, and `Ernest.Install` writes an archive's entry with. |

`Ernest.Shell` uses each module under `ernest/shell/`, `Markdown` and `Ets`, and not `Ansi`, which `Ernest.Shell.Region`, `Ernest.Shell.Style` and `Markdown` write with; `Ernest.Unpack` and `Ernest.Install` use `Ernest.Unpack.Rules`, `Ernest.Shell.Refusal` and `Crypto`, and `Ernest.Unpack.Rules` uses `Ernest.Shell.Refusal`. Of the modules under `ernest/shell/`, four use another: `Ernest.Shell.Editor` reads the history's limit, `Ernest.Shell.History.kept`; `Ernest.Shell.Complete` reads `Ernest.Shell.Command`'s table, what each command takes and where its word ends; `Ernest.Shell.Command` lists the editor's keys for `:keys`, `Ernest.Shell.Editor.boundKeys`; and `Ernest.Shell.Style` takes a `Markdown.Output`.

Each module under `ernest/shell/` but `Ernest.Shell.History`, `Ernest.Shell.Complete` and `Ernest.Shell.Refusal`, which names a path from the working directory, is pure, and `Ernest.Shell.Complete`'s matching is. `Ernest.Shell.Editor.Editing` and `Ernest.Shell.Region.Region` are abstract (§4.4), so the shell reads them through their modules' functions, such as `Ernest.Shell.Editor.text`. Each module under `ernest/shell/` is tested by its `Test` values (Appendix E.24, §11.2), the impure ones' tests reaching their pure parts. `make test-shell` runs them with the tests of the session and the terminal (the design note's *Testing*). The front end's foreign functions are tested without a terminal by `src/shell/test/ern_shell_host_tests.erl`. `Ernest.Unpack` is tested whole, the job run over archives its tests write, by `src/shell/test/ern_unpack_tests.erl`, and `Ernest.Install` the same, the jobs run by the launcher of an installation made under the test's directory, by `src/shell/test/ern_installation_tests.erl`.

## The front end

The shell reaches the host as any program does: through the system modules `Terminal`, `Io`, `Fs`, `Os` and `Clock` (§8.2), and through the standard library's `Process` and `Peer` (E.21, E.27). Beyond them it declares `foreign fn`s (§4.7). Each declaration's string names the Erlang function that answers it, whose name may differ: `markOwn` is `ern_shell:own/1`. [`ern_shell.erl`](ern_shell.erl) answers every one but `holdTerminal` and `waitForDeliveries`, which the runtime answers, and `dialMs`, which the carrier answers. `Ernest.Shell.Complete` declares its own questions of the front end, `names` among them, after `sourceModules` in `complete.ern`. The design note's *The foreign interface* groups them by what they are for.

`ern_shell.erl` has no banners, and its exports stand in the file's order, which is the session's work. The records and the front end's table come first, then the session's start, `start`, `number` and `reloadedBy`, and the host's alone that the local half asks, `isEntry` to `isSameFile`. Then an input: its check, `needsMore`, `opening`, `check` and `checkType`, what a result reads, `isUnit` and `typeText`, its run, `spawnInput`, `going`, `letGo` and `waiting`, and its value, `show`.

The commands and the reader's questions follow, `bindings` to `declaredType`, `names` and `browse` among them. Then `load`, and the parts that a `%%` line names with its report section: the units, the reloading, `reload` and `changedAtStart` among it, the session's declarations at a reload, the previous versions and the source root. Then the screen, `version`, `write` and `setNodeScreen`, the collection, `leavesItUnchanged` and `collect`, the session's own processes and its end, `markOwn` and `detach`, and last what an input's unit is, `isExpression` and `declared`.

Four exports are no foreign function's: the runner, `ern_cli`, calls `loaded/1` with what it loaded before the shell starts, and gives `to_screen/1` as the sink of its node's standard output and standard error, and `flush_screen/0` as the flush its end waits for (§8.6); the code of an input, as the emitter writes it, calls `input_site/2` for the site of a spawn the input makes.

`Session`, `Checked`, `Value` and `Bound` are foreign types (§3.8), handles the shell never looks inside. The session process keeps the `Session` in its `State` and passes it to `check`, `spawnInput`, `collectBound`, with the value and the `Bound` an input's outcome carries, what the input bound, `collect`, and each command's function that needs it. The reader's questions, such as `names` and `documentation`, take no `Session`. They read the front end's own copy of the session, which the design note's *The front end's copy* explains.

`start` begins the session on its node with its local half's address, its screen's process, the operator's source root and working directory, whether it is attached, and the session's own address, at which another session's reload is said; `detach` ends an attached one. The local half's own are `givenSourceRoot`, `attachTo` and `configStartup`, what the runner was given, `isSameFile`, whether two paths name one file, and `sayEnd`, its end's line on the job's standard error. The screen decodes a program's bytes through `String.fromUtf8Piece`, which keeps a character a write cut.

## Idioms to notice

- **`Address(Never)`** is the address of a process that receives nothing, such as an input's. Nothing can be sent to it, but it can be killed (§6.8, §6.5).
- **A constructor as a function.** `Process.subscribeFaults(Reported)` delivers each fault report as `Reported(report)` (E.21), and `monitor(Process.fromAddress(reader), ReaderDied)` delivers the reader's end as `ReaderDied(down)`. `adapted(given, Key)` is the reader's address seen through `Key`, so each event the local half forwards arrives as `Key(event)` (§6.5).
- **`Process.fromAddress(a)`** is the process behind an address. It has equality where an address has none. So the session keeps its own processes, whose faults are not reported (§11.2 *Faults*), in a `Set(Process)`, and knows an input's fault by comparing processes.
- **`Address.call` with a `Reply`** is request-reply (§6.6). `drain` calls the screen with `Flush` and waits up to five seconds for its answer.
- **A function of no parameters for a value.** The session's half of the shell crosses to the node it attaches to as any program's code does, and a bare node evaluates the standard library's bindings alone (§8.5, §8.7), so a value of the shell's that is no constant (§4.6) is a function, its value built at each call: `defaults` and `localMs` in `shell.ern`, `Ernest.Shell.Command.commands`, and the editor's `fresh` (the log's *The Shell Attaches as a Program Spawns*).

## The shell's own names

The names that recur across the shell's modules beyond those [`guide/style.md`](../../guide/style.md) gives every program, `cursor`, `serial`, `color`, `ending`, `rows`, `window` and `typedWord`, are the toolchain's glossary's, [`docs/code_style.md`](../../docs/code_style.md)'s *Ernest*.

## Building and trying it

```
make                                        # builds the shell into build/shell
bin/ern shell                               # a session
bin/ern build --build-root build/modules test/fixtures/programs/modules
bin/ern shell build/modules/main.erc        # a session beside a running program
bin/ern test build/shell/ernest/shell/editor.erc   # one module's tests
bin/ern test build/shell/ernest/shell/style.erc    # with the libraries, which the load path holds
make test-shell                             # every module's tests, and the terminal sessions
```
