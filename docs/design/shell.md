# The Ernest Shell: Design

Status: the shell's design note, which changes when the shell does. It is not a proposal, and not authoritative: the report states what the shell does.

How `ern shell` is built. What the shell does is report §11.2, cited here by the names of its paragraphs, *Inputs*, *Scope*, *Editing* and the rest. How its code reads is [`src/shell/README.md`](../../src/shell/README.md). Why it is built so, and how it came to be, is the decisions log's; when each part was built is the plan's.

## Shape

The shell is an Ernest program over a front end in Erlang. Its source is a tree of its own, `src/shell/`, beside `src/stdlib/` and `src/libs/`, which `make` compiles into `build/shell/`, where `ern shell` finds it. It is the toolchain's own program, neither standard library nor a library under `src/libs/`. The tree holds beside the shell `ern unpack`'s Ernest, `Ernest.Unpack` over `ern_unpack.erl`, the rules it shares with `ern install`, `Ernest.Unpack.Rules`, and the Ernest of `ern install` and `ern uninstall`, `Ernest.Install` over `ern_installation.erl`, which share `Ernest.Shell.Refusal` with it and which no node holds (§11.9; `ern_cli:is_shells/1`).

Its modules stand under the toolchain's taken namespace, `Ernest.Shell` and those under it, which `src/shell/` as their source root gives the paths `ernest/shell.ern` and `ernest/shell/` (§4.2, §11.1). `ern build` refuses `Ernest` to every other source root, so a program's module names none of the shell's units, which a node holds beside the program from its start, read from its build of `ern` and in no scope (§8.7, §11.2; the log's *Four Lines From the Deployment*, *A Node Holds the Shell*).

`Ernest.Shell`, in `src/shell/ernest/shell.ern`, holds the processes and the front end's declarations: everything that sends, receives or reaches the host, but the history file and the questions `Ernest.Shell.Complete` asks of the front end. A process only carries messages and writes bytes.

The decisions are pure functions in modules of their own, each tested by its `Test` values (Appendix E.24). `Ernest.Shell.Editor` decides what a key does, `Ernest.Shell.Region` what the screen shows, `Ernest.Shell.Complete.complete` what a word completes to, `Ernest.Shell.Command` what a command line selects, `Ernest.Shell.Listing` the lines `:processes` writes, `Ernest.Shell.Style` how a line is colored, and `Ernest.Shell.Refusal` the words of a refusal, a path and a control character. `Ernest.Shell.History` reads and writes the history file.

## Processes

The shell runs as four processes, the session, the reader, the screen and the local half, and in line mode the local half's reader of lines beside them. Each input runs in one more, and so does each module a load evaluates (*Loading and reloading*). The local half is on the shell's own node and the rest on the node the session runs on, one node in a plain shell and two in an attached one (*The attached shell*).

**The session** runs no user code. In a plain shell it is the entry process (§8.1), `Ernest.Shell.main`; in an attached one it is spawned on the node. Its `State` holds the front end's `Session`, the settings, whether it colors, its own processes, its local half, the fault reports `:faults` lists, and what names an input: the count of what was entered at the prompt, the serial of the last input run, and the file and line of a startup input while one runs.

**The local half** holds the terminal and the operator's files. It records itself as the terminal's holder before it subscribes, so that the keys are its alone and the interrupt reaches it as a key (§11.2 *The shell*, §12.1 *Interrupt*). It forwards each event to the reader, writes the bytes the screen sends, and reads and appends the files the session asks of it, one message at a time in the order they come. In line mode its reader of lines holds the terminal and reads a line each time the session asks, so that the local half writes while a line is awaited.

It writes through the job's standard output, `ern_out`'s, never the host's `user`, so that a screen its terminal or its pipe can no longer take ends the shell through its run, as a program's stream does (§12.1, §11.8; the log's *A Write to a Terminal That Is Gone, Built*).

It reads and appends those files alone: a file under the source root, read or listed, and a startup file it found, read again for a diagnostic, each refused `Denied` outside them, a path that steps out with `..` among it; and an append to the path `:output` took, which it tries itself, refused to any other (§11.2 *The attached shell*; the log's *The Release Review's Code Fixes, 2026-10-31*). A process of the node that finds its address asks no more of it than the session does.

**The reader** edits the line at a terminal. Each event the local half forwards goes through `Ernest.Shell.Editor.edit`, and the reader sends the screen the line to show and the session what was entered. A character typed takes with it the characters typed already waiting in the mailbox, as one run (*The editor*), and the first other key is read after the run. It draws nothing, and it stays live while an input runs. It takes no event but the interrupt before the session tells it the first prompt is drawn, so that keys and a paste that came earlier wait in its mailbox and are read after that prompt as if typed there (§11.2 *Startup and history*, the log's *The Client's Questions*). It passes the interrupt on, which ends a running startup input.

**The screen** is the only process that draws. It holds an `Ernest.Shell.Region.Region` and sends the local half the bytes the region answers, which the local half writes. In line mode it sends what it is sent as it comes.

**An input's process** runs the input at its own inferred mailbox type (the log's *The Shell's Design*). That type is known only once the input is checked, so the front end spawns the process, chained to the session, so that what it starts writes to the session's screen through the session's row (*Output*). It is given what it needs to compute its value, and not the session.

It catches its own fault and answers the session with its outcome and the serial the session gave the input, so nothing monitors it; the outcome carries its value and what it bound, which the session binds and joins in its own process (*The session's scope*). It writes nothing of the session's, so that one the interrupt kills leaves nothing half made. Its address is what the interrupt kills. An input that binds a name keeps its process while the scope holds the name (*What the session lets go*).

### The screen's messages

The shell's own text is `Said` once an input has finished and `Noted` while one is being typed, two messages since only the sender knows which a line is (the log's *An Input That Spans Lines*). A program's bytes are `Wrote`. `ShowInput` carries the line, the cursor and the rows shown under it, so that one write paints all that stands there. `Resized` carries the terminal's new size, which the reader takes from the local half's event. `Flush` is a call, answered once the local half has written everything sent before it, which the screen asks of it by `Drain`. `Abandoned` is the reader's call for a line `C-c` abandoned (*Cancel*). What each message commits is the region's, *What is committed*.

The reader can send `ShowInput` faster than the screen paints it, so the screen paints only the newest one waiting, and takes any other message waiting after that paint. So `Entered`, `Abandoned` and `Flush` never find an input older than the newest sent before them.

### Ordering

The session drains the screen with `Flush` before each prompt and before it ends (the log's *Checkpoint 0 on a Terminal*). A program's text reaches the screen from the program's own processes, not through the session, so without the drain a prompt could come before what the input printed. The screen writes to the terminal through its local half, so the runtime's flush at the end of a program (§8.6) does not reach it.

### Queueing

While an input runs, the session waits in `await`, which takes only the input's outcome, the interrupt, fault reports, and the ends of the reader, the screen and the local half. An input typed meanwhile, the end of input and a reload by another session wait in the mailbox and are taken after the run. The queue holds text, so a queued input is checked when it runs, after the input before it has bound what it may use.

While `:load` or `:reload` runs, the session waits inside the foreign call, in the runtime's wait on each evaluator, which takes the interrupt from the session's mailbox and nothing else of the session's (*Loading and reloading*). So everything else waits there in its order, as during a run, and an input typed meanwhile runs after the command's answer.

Each outcome carries its input's serial, so an outcome that still arrives from a killed input is dropped. Every outcome comes to one address, `adapted(self(), Done)`, with the serial passed to `spawnInput` beside it. An address given to a foreign function is exposed through a checker, one for each distinct address (§8.4), so one address keeps the inputs to one checker.

### Start and end

The runner, `ern_cli`, loads the file and its dependencies and runs their initializers (§8.5). Through `ern_shell:loaded/1` it hands the front end the load path, the source root, the loaded modules' interfaces, the entry point to spawn, the configuration directory's startup file and the peer `--attach` names. It then runs `Ernest.Shell.main` as the entry point, or `Ernest.Shell.attach` with `--attach`, with standard output and standard error bound to `ern_shell:to_screen`.

`main` spawns the local half, which reads what the session needs and sends it, and `attach` is the local half itself. The two halves are ordered by what each step needs from the one before:

1. Where the terminal answers a size, the local half holds it and waits until its subscription is granted or refused. A granted subscription means the terminal no longer echoes (§12.1 *Keys*), so nothing typed at an earlier prompt is echoed and read as a line.
2. It makes its user's directory its owner's alone, and then reads the startup files and, at a terminal, the history.
3. It gives the session what it read: as a message to a plain shell's session, or in the spawn on the peer (*The attached shell*).
4. The session spawns its screen and, at a terminal, its reader, marks its own processes, and starts the front end's session, which writes the screen's row. It then tells the local half its process and the addresses the keys and the shell's own node's output go to, a call, so that the output is routed before the next step.
5. It says the greeting, subscribes to faults with `Process.subscribeFaults`, and only then spawns the file's entry point, so that a fault in the entry point is reported; then it says what the local half had to say of the files it read.
6. It monitors the reader. The reader's end is the session's, and an input running then is killed with it, since no key can interrupt that input any more; so is the local half's.
7. It runs the startup inputs, and writes the first prompt, which drains the screen first, as before every prompt, and tells the reader the prompt is drawn, a call. Once the reader has answered, every interrupt it passed on is in the session's mailbox, and the session drops those that ended no startup input.

`finish` takes the region away, leaves the cursor on a fresh line, and drains the screen. When a plain shell's session returns, every process it spawned ends with `ProgramEnd` (§8.6), its local half among them; an attached session detaches.

### Line mode

Where standard output has no size, or standard input is not a terminal and the local half's subscription is refused (E.16), there is no reader. The local half's reader of lines holds the terminal and reads a line each time the session asks, which the session takes as a line read itself, taking further lines by the rule `Enter` follows at a terminal (§11.2 *Editing*). The screen sends what it is sent as it comes.

The session waits for its line, so a fault report waits in its mailbox; the screen's end does not, and faults the session as it waits, since the line may never come. Every waiting fault report is said before the next prompt, and one that came while the session read a line is said once the line has come, before the line runs. The end of input and `:quit` come at a prompt whose line no input ended, and the session ends that line before it says the faults that waited, so that each stands on a line of its own.

## The front end

`src/shell/ern_shell.erl` answers every foreign function the shell declares, but `holdTerminal` and `waitForDeliveries`, which the runtime answers, and `dialMs`, the carrier's, which states the dial's time once (`ern_carrier:dial_ms/0`). Where each is declared is [`src/shell/README.md`](../../src/shell/README.md)'s *The front end*.

### The foreign interface

The front end's values reach the shell as handles of four foreign types, `Session`, `Checked`, `Value` and `Bound`, so the shell cannot pass one kind where another is expected. The shell never looks inside them, and types reach it as text.

- **The session**: `start`, `number`, `check`, `checkType`, `spawnInput`, `load`, `reload`, `reloadedBy`, `forget`, `collectBound`, `collect`, `going`, `letGo`, `markOwn`, `changedAtStart` and `detach`, each but `number`, `going`, `letGo`, `markOwn`, `changedAtStart`, `detach` and `spawnInput` answering the `Session` it made; `spawnInput` answers one only beside the fault of a full table that left the input no room, with the input's number given back (§2.3, §7.4). `check` answers §11.5's text instead for an input that does not check, and a `Checked` beside the `Session` for one that does; `checkType` checks `:type`'s expression so. `spawnInput`'s outcome carries the input's value and the `Bound`, what it bound, which `collectBound` binds and joins to the session, or its fault, after which `collect` lets the input's unit go; `going` answers the processes of inputs a collection set to go, and `letGo` lets them go.
- **A result**: `typeText`, `isUnit`, `isExpression`, `declared` and `leavesItUnchanged` read a `Checked` for what is printed and what `:type` and `it` do, and `declaredType` reads the `Session` and an input's text, for `:type` of one name; `declared` reads the input's `Value` too, since a `let` with `<-` binds by its value's side. `show` prints a `Value` to a depth and a length.
- **The commands** that reach past the shell: `bindings`, `browse` and `doc`.
- **The questions the reader and `Ernest.Shell.Complete` ask**: `names`, `sessionNames`, `sessionTexts`, `browseNames`, `slot`, `needsMore`, `opening`, `fields`, `documentation`, `signature`, `segment` and `component`. None takes a `Session`; those that read the session read the front end's copy.
- **The host's alone**: `version`, `configStartup`, `isSameFile`, `commandWord`, `givenSourceRoot`, `attachTo`, `sayEnd`, `spawnProgram`, `write`, `setNodeScreen`, `dialMs`, `holdTerminal`, `waitForDeliveries`, `isEntry` and `waiting`.

`check` is told where the input came from: the count of what was entered at the prompt, or a startup file's line and the column the input begins in.

`spawnInput` takes an address, `adapted(self(), Done)`, and not the wrap E.0 shape rule 8 gives a function that delivers later. Foreign code may pass a function value back but not call it (§12.2), so the shell wraps at its end and the front end only sends (the log's *Checkpoint 0, in Line Mode*).

What any program reads, the shell reads as one: `NO_COLOR`, and `HOME` for the history, with `Os.getEnv`, which the local half reads, and what runs and what faulted through `Process` (E.21).

### The front end's copy

The front end keeps the latest `Session` of its own, beside the one the session holds. The reader completes and documents while an input runs, when the session waits in `await` and answers nothing, so the reader's questions cannot be messages to the session. The copy is set once an input has run and the session has joined what it bound, once an input, and by the commands that change the session.

The copy is a row of the front end's table, and so is everything else that changes as inputs run: each of the session's units, the units a collection may let go and those of them a kept unit needs (*What the session lets go*), each declaring input's text, the modules whose last `:load` was refused, with the refusal, the processes of the inputs that bound names, and the session's own processes and the input that runs, which its end ends.

The session's own process alone writes its rows, but the row of its own processes, which each of them that marks itself adds to (`ern_shell:own/1`), and the root of an attached session's chain, which detaches a session that ended by a fault (*The attached shell*). The numbers of the inputs and holders the session let go, given again first, and the highest of each, are the `Session`'s own, taken out in the `Session` a check or a collection answers, so that a check the session does not keep takes none.

A session's rows stand under the root of its processes, which the reader's questions find their session by, and go at an attached session's end, whether it left or faulted, the root of its chain detaching it then; the node's rows are the next session's number, the node's modules and their version, each session's address by its root, which another session's reload is said at (*The attached shell*), each input unit's name, which its spawn sites read while the unit lives and which goes with the unit, and what a detached session left. The table is held by a process of its own for the host's life, since sessions come and go on a node, and a plain shell's launch empties it.

A persistent term replaced has the host scan every process, so only what is set once is one, the shell's among the host's terms that the runtime's note lists ([`runtime.md`](runtime.md)). The prelude's environment, about 64,000 words, is built at its first need on the host and held, one term that a build's check of each module, the shell, a node's exchange and a load of a peer's code read, since the toolchain's tree does not change under a running host (`ern_typecheck:held_prelude_env/0`). It is built again only where the standard library's directory is set, by a test or by the library's own build (`ern_prelude:set_stdlib_directory/1`): each set is a setting of its own, which the held environment and the library's held interfaces are tagged with, so that one put from what was read before a set is built again at the next need (`ern_prelude:stdlib_setting/0`).

What a binding's holder keeps, and the value an expression's unit holds, is one too, so that a read does not copy it, the scan paid once as the holder goes (the log's *The Hardening Built*).

A spawn and a message copy no persistent term, and a row of the table copies all it holds, so the session's row holds no environment (the log's *A Line-Mode Input's Cost*). The session's row is written once an input; its own record stays in its process, and crosses to no input's process and back (the log's *An Expression's One Unit, and an Input's Cost Flat*).

### An input as a module

Each input is compiled as a module of its own, `$Input<s>_<n>`, and loaded (the log's *The Shell's Design*). An expression's module holds the value `it` names, under a getter of its own after its definitions (§11.2 *Inputs*, `ern_compile`'s `held`), and so does a `let` with `<-`'s, for the `Left` or the `None` it may show; what a `let` binds is held by a module `$Bindings<s>_<n>`; and `:type`'s expression and the text `fields` and `signature` read are checked in `$Type`, `$Fields` and `$Signature`, which load no module and so make no host name.

`s` is the session's number on its node, given once in the node's life, so that two sessions' modules never meet (§11.2 *The attached shell*), and the session's declarations are named under `$Session<s>` in their forms, the node's public key after the number where the node was started with `--config-dir`, which a printed name leaves out (Appendix H; [`code.md`](code.md)'s *Hashes and identities*). No identifier holds a `$` (§2.3), so no input can name one.

The number of an input or a holder the session has let go is given again, so an input's module costs no new atom (the log's *An Input's Number Is Given Again*). Its number is therefore no input's count, and a type a later input shadows prints under the count instead (§11.2 *Scope*).

The text is read as an expression, whose value is `it`; failing that, as declarations; and failing that, as a `let` with a pattern, which becomes a block that answers the names it binds. An expression or a `let` becomes the body of `export fn '$input'()`, whose effect is left a variable, so that the input's process takes the input's own mailbox type (§8.1). No identifier is spelled `'$input'`, so it shadows no name the session declares, `main` among them (the log's *The Session's Names in Spawn Sites*).

A `let` with `<-`, `let p <- e`, becomes `export fn '$input'('$rest') = { let p <- e; '$rest'(names) }`, the session standing for the block's rest (§11.2, §5.5; the log's *`<-` at the Prompt*). The block's sum type is the checker's, and the front end calls the entry with that type's value side, `Right` or `Some`, as the rest: the input answers the names under it, which the session binds, or the `Left` or the `None`, which binds no name and is bound to `it` at the type of `e`, held by the input's unit as an expression's value is (§11.2 *Inputs*; the log's *The Input's Process*).

An input's declarations are its module's own, each exported. An input that declares holds no `let`, so its process runs nothing, and its value is `Unit`.

### Text read and not run

Text that is read and not run makes no name of the host's, since the host keeps a name forever (the log's *The Hardening Built*). The questions that read the line being typed lex it so that a name the host has not met is one stand-in, which names nothing. The standard library's interfaces are read once before, so that every name a completion offers has been met.

A name given to `:doc`, `:forget`, `:browse` or `:load` is made a name only where it can name something: each segment met before, or a module there is a file of.

### The session's scope

The checker takes the session as its fourth argument, `ern_typecheck:check/7`: three maps, of values, types and constructors, each from an unqualified name to the qualified name of the input that declared it, with the inputs' names beside them. It is a scope of its own, looked in where §11.2 *Scope* puts it, and a later declaration of a name replaces its entry. The fifth argument is the prelude's environment with the session's interfaces added (`ern_typecheck:seeded/2`), and the third none.

A fourth map, `uses`, holds the session's `use`s, each last segment with the namespace its target resolved to, and an input's own `use`s replace its entries once the input has run, as a declaration does. An input of `use`s alone declares nothing, and its unit goes as an expression's does.

Before the check the front end resolves the input as `ern build` resolves a module, through `ern_resolve:resolved/4`, given the session's `use`s, kept resolved, which the input's own replace by their last segment, so that a first segment is looked up among both, a name written longer than its shortest form is refused, and the checker's diagnostics write code under both. A namespace holds a module where a module in scope stands at it or under it, and an input's own namespace holds none (`namespace_test/1`). What the input prints is in the session's names, the type state printing code through the shortest form under both kinds of `use` (`in_session_names/3`). The check refuses an input's own `use` as §4.2 refuses a module's, the session's having been checked at their own inputs.

A command's argument and the reader's questions read a first segment through the same map (`routed/2`, `read_name/2`): a name the session declares, a member `T.f` among them, as it is, and any other through the `use`s, while `:load` and the whole names the front end makes itself, a module's signature among them, are read from the root. `:type` reads its one name as an input reads it, so a name written longer than its shortest form falls to the check that refuses it.

The session keeps that environment between inputs, so that an input's check adds no interface again. Where the interfaces are those it was made over it is taken as it is; where only the session's own inputs and holders came or went, whose names no other interface holds, those gone are taken out (`without_interface/2`) and those come added; where any other changed, a load's, a reload's or another session's, it is made again. It holds what the interfaces fix and goes with them or with the session, a cache on that argument; the session's row holds none (the log's *An Expression's One Unit, and an Input's Cost Flat*). The node's modules are read only where their version moved since the session's last look (`synced/1`).

A reference to a name the session declared is resolved to the input that declared it, so the emitter sees an ordinary reference to another module and knows nothing of a session (the log's *The Spike: How an Input Sees the Session*).

What a `let` at the prompt binds is computed in the input's process, not by an initializer (§8.5), and bound by the session as the answer comes, before it is said. The session writes each value to the runtime's store and loads its holder, whose getters read them, so a later input reads a binding with the call the emitter makes for any other module's value; an expression's value `it` names goes under its own module's getter. The session makes, before the spawn, what it binds the value by, the names with their schemes and what the holder's forms name it by, and the input's answer carries it back with the value. The session joins the interface it makes to its scope and its interfaces. The store holds the term alone; an input's outcome carries its value with the descriptor of its type, which `show` prints by.

`#session{}` holds what the checker and the commands need between inputs: its number, the load path and the source root, the local half and its working directory, the interfaces behind the session, the scope, the compiled modules `:doc` reads that no file holds, the source hashes `:reload` compares, the name each declaring input prints with, the version of the node's modules it last read, and the checker's environment over its interfaces.

The modules a session has beside its own are the node's: a row of the node's, which a load or a reload by any session writes, one at a time, and each session reads at its next check, `:browse` and `:doc`. At a node's first session the row is made from the interfaces of the code the node runs, as its runner read each module's compiled form and loaded it, its chunk kept beside the unit's other rows of the code table, and never from the files, which a build may have written again under the node (`ern_code:load/4`, `chunks/0`). Where another session reloaded a module, a type the session's own inputs named moves to the previous version as the session's own reload moves it (*Loading and reloading*).

### What the session lets go

A `let`'s module is deleted and purged by the collection that follows its answer, unless its code builds a function value, and so is an expression's that faulted or left `it` as it was (§11.2 *Inputs*). An expression's module that holds `it` is kept while `it` names it, and a holder while a name in scope stands under it, each too while an input the session keeps reads its value.

An input that declares and one whose code builds a function value are kept while the session runs. Such an input costs about 24 KB and two atoms where it declares a function, and about 8 KB and the same two where it binds a lambda, its namespace's and its unit's; its definitions make none, a unit naming its functions by their position (measured 2026-10-12 over 2,000 inputs of each; [`code.md`](code.md)'s *The code table*).

Each unit is a row of its own, recording as it is loaded what it needs of the session's units: a kept unit those its code calls, since its code may run again, those whose definitions its forms name, which its interface chunk's `references` holds, a type its body alone names among them, and those whose types its interface names; an expression's unit and a holder those whose types their interfaces name and whose functions their values hold, and not what the expression's code called, which runs no more. An input's unit is recorded before the input runs, so that an interrupted input's own unit, where the session does not keep it, is let go at the next collection; a holder is made by the session itself, whole, as the answer comes.

The session collects once an input has answered and at each `:forget`, and reads only the units it may let go, those that hold a value or that it does not keep: each lives while a name of its own in scope reaches it, or a kept unit needs it, the units kept units need being a row of their own. It frees the rest, the values, code, interface and number of each unit it does not keep, and the values of one it keeps (`collected/1`; the log's *What the Loads Found* and *An Expression's One Unit, and an Input's Cost Flat*).

The process of an input that binds a name answers and waits, and the session records it, by its holder, as it binds the answer. At each collection the session sets to go each whose holder no name in its scope stands under, and it ends at the session's end too, so that what a `let` opened stays open while its name is in scope (§11.2 *Inputs*).

A process set to go is asked what it owns while it lives, since what it owned ends with it: once the input's answer is said, or at `:forget`, the session reads each one's `Process.owned` and `Ets.ownedCount`, says a line for each by its site, `Ets.new` for a table, with the names its holder held, and only then lets them go (`going/0`, `let_go/0`; the log's *The Input's Process*). So the shell is compiled against `libs/ets` beside `libs/ansi` and `libs/markdown`.

Shadowing is by name in the scope, not by replacing code, so a closure made before a declaration keeps the code it was compiled against (the log's *A Binding That Holds a Function*). How the session's memory is checked is [`memory_checks.md`](../memory_checks.md)'s.

### Loading and reloading

`:load` compiles a source in memory with `ern build`'s compiler, writing nothing, and loads a compiled form where §11.2 *Loading and reloading* takes one: a form qualifies by the digest of its source it records, against the digest of the source the local half reads, and by the namespace it records for each qualifier, against the tree as the local half lists it, and never by the two files' times, which an attached shell's two machines keep by two clocks. Each module is a unit of its Erlang name, or, where the node holds other code of that name, of a name of its own, `ern@counter$2`. A unit the node holds with the same code is taken as it is.

Each module's top-level bindings are evaluated (§8.5), dependencies first, in an evaluator of its own, the runtime's, as `Code.load` evaluates ([`code.md`](code.md)), which writes its row of the session's screen before a binding runs, and ends once every binding has its value, or, where it owns what a binding opened, lives on while it owns it, past an attached session's end, so that what the binding opened stays open ([`runtime.md`](runtime.md)'s *The process model*). The evaluator catches a binding's fault, so the fault is `:load`'s answer and not a fault report; a kill, which nothing catches, is seen by a monitor (`ern_rt:evaluate/3`).

The interrupt kills the evaluator that runs, as `kill` kills a process, so that its end reads killed, and no evaluator starts after it (§11.2). The evaluator says once that it begins its first binding, its site written first (`ern_rt:initializing/1`), and only then does the wait take the interrupt, which kills it wherever it runs. One that came before the evaluator was spawned, while the load compiled among the ways, has the evaluator kill itself as it begins that binding, so that the answer names it every time. An evaluator whose bindings are all constants (§4.6) begins none, so a load that evaluates no binding is not ended.

The wait puts the interrupt back. Once `load` or `reload` has returned, the session takes every interrupt that came, the reader having drawn the end of each line one abandoned (*Cancel*), and then answers (`dropInterrupts`), so that none reaches the prompt or an input typed meanwhile.

A load reads its sources through the session's local half, which holds the operator's files: the build's reads of the source root go through an access the load gives for its extent, and a file is named from the local half's working directory. A compiled form beside its source is taken in a plain shell alone, and an attached session's load path is the node's (§11.2 *The attached shell*). A load finds each module where a build finds it, a named package's namespace under that package's build, refuses a compiled form at it under another root as the build does, and gathers no source of the root package as a dependency at such a namespace (§11.9; `ern_build:looked_in/3`; the log's *The Root Package Read* and *A Compiled Module at a Named Package's Namespace Is Refused*).

A declaring input keeps, beside its text, the session's names and `use`s as they stood at it, those its text writes, and `:reload` resolves and checks it again under them, so a later `use` of a last segment changes nothing it meant (§11.2 *Loading and reloading*).

The load's two refusals of a module found nowhere, the one `:load` names and one a compiled form uses, end as the build's does: at the namespace of an installed package not built, where the root package is the installation's, and at that of a package the installation holds and a project's manifest does not name (§11.9; `ern_build:installed_ending/2`; the log's *The Ending of a Package Not Built, in the Shell Too*).

A load gathers every module it takes before it compiles any (`found/3`; the log's *A Compiled Form's Sources*). The walk starts at the module named and follows what each source and each compiled form uses. It takes each module the session has not loaded by its source first and else by its compiled form, and the placing takes a form from what the walk read.

Every module of the set, a source or a compiled form, is tested against the hiding rule before any is compiled, however the walk reached it, and so is every module the session holds that one of the set uses, whatever its interface, by its file. The modules that may depend on the hidden one are every library's and named package's build, the set's compiled forms and those the session holds; the first in the load path's order is named, once (§11.1, §11.2; `load_refusals/2`, `load_taken/2`). A form an earlier load took is loaded under its unit's name, so the session keeps its file (`form_files`, `held_file/2`). The `:load` help asks the same of what `:load` would take (`load_found/3`, `hidden/2`), and walks the load only where the session finds a module at a library module's namespace outside that library's build (`may_hide/1`), since the walk parses each source it takes.

The walk reads each source once and parses it as a build does, keeping of its parse what ordering the set and finding its dependencies need, and the bytes it read, which the load hashes and compiles against the dependencies the walk found, which the compile does not find again (`ern_build:source_module/4`, `compile_source/6`; §11.2). A source the walk reads before its turn, for the names `M.T.compare` reaches in M.T (§4.2), is kept with its bytes until its turn, which takes them. A compiled form's interface chunk, decoded where the walk or the test of a current form reads the form, goes with the module to its install. What its forms record is decoded once, at the install, so that a load of many modules holds no module's decoded forms.

The load orders the set (`ern_build:order/1`) and places every module of it, a module after those it uses. A module that fails is recorded once, with its text, and the placing goes on. One rule says what comes of a module once what it uses is placed, for a source and a compiled form alike: it is not loaded where one of them failed, and has the build's line (`used_placed/3`; §11.2; the log's *Each Failure Once*). A compiled form's interfaces are tested as it is placed, in a load and in a reload, so that a module that uses a refused form has its line.

Each evaluator is the root of what its evaluation started. So a refused load kills what each started, whatever code it runs, and erases what its bindings stored, while the units it brought stay loaded out of scope (§11.2).

`:reload` finds a changed source by the hash its compiled module carries (§11.1), and a module one of whose names would now resolve elsewhere by the qualifiers it records, resolved again with no parse (`ern_resolve:qualifiers/3`, §4.2). It compiles every changed module, and every loaded module `ern build` would compile again for it, before it installs any, reading what a loaded module's compiled form records as the session compiled it, or for one the node's runner loaded, as the runner read it at the load, its chunk kept in the code table, and never from the file again (`ern_code:chunk/1`). It loads each as a unit of its own beside the previous version's, unloading nothing, so that a process or a function value of the previous version keeps it (§6.10).

So neither `:load` nor `:reload` lets anything go while the session runs: each version's unit, its bindings' values, and the interface of every type a reload changed, under its previous version's namespace, are kept for the session's life, by design, and the session says when the units near a limit of the host's (§11.2; [`code.md`](code.md)'s *The host's counts*; the log's *The Shell's Reload by Hash, Built*).

A type whose hash the reload changed moves, in the interfaces of the session's inputs and holders, to the previous version's namespace, `Counter$1`, whose interface reaches the previous unit. The checker is given those interfaces beside the loaded modules'.

## The attached shell

The cut: the operator's machine is the terminal and the files, everything else is the node's (§11.2 *The attached shell*; the log's *The Attached Shell's Cut*). The local half is the shell's own node's entry point, and the session, its reader and its screen run on the node, as this note has them, touching the terminal and the files through the local half alone. What crosses is the terminal's events, the screen's bytes and the calls the session makes of the local half's files, the reads of a source among them, shipped as text.

**The session's start.** The local half spawns on the peer, with what it read, a process whose mailbox type crosses (§3.11), monitored from the spawn: the root of the session's chain, which spawns the session and lives while it does, so that the monitor sees the node lost or ended while the session starts. The whole attach waits twice as long as a dial is waited for, the dial's time for the connection and as much again for the session, so that a node nothing answers is unreachable at the dial's end (§8.7; the log's *The Shell's Own Node*). The local half then monitors the session, and the session the local half.

**The shell's units on the node.** A node holds the shell of its own build of `ern` from its start, so a session of that build ships nothing to it (§8.7, §11.2; the log's *A Node Holds the Shell*). A session of another build sends what the node lacks of it by the exchange, as a program's code crosses, once for each shell build that attaches (§8.7, §12.7), so a node of another release on the shell's floor runs it, and the start line names the node's release, which the session's `version()` answers there (§11.2 *Startup and history*).

A node that could not compile or load it answers `Other(r)`, its reason, which the local half says as it is, and one that lacks a module the shell calls answers `NotLoaded(text)`, whose text it says in the same form (`refusal`; the log's *Four Lines From the Deployment*, *The Shell Attaches as a Program Spawns*, *The Shell Says a Refusal in the Jobs' Words*).

The bindings the session's reach names are constants. Those that are not, its history's paths and `colorAllowed`, are the local half's, which no spawn's reach names, so a node holds them without values and no arrival links one. An end of the chain's root before the session began is the start's refusal (`startRefusal`).

**Sessions and their numbers.** A node gives each session a number once in its life, the plain shell's own session 1 and the first attached to a node `ern run` started 1 too, which its start line says, every host name an input makes carries (*An input as a module*), and each of its spawn sites carries under its namespace (*Faults*). The node's modules are every session's, and a reload by any session is the node's (*The session's scope*).

**A reload said.** A reload by any session is said at every other session's prompt as a fault is (§11.2 *The attached shell*; the log's *Sites, Sessions and Their Names*). Each session gives the front end its own address as it starts, which a row of the node's holds by the session's root until the session detaches. The reloading session, under the node's lock and once it has published the node's modules, sends each other session `Reloaded`, with the modules whose version the reload moved and its own number (`ern_shell:reload_said/2`). The session takes it where it takes a fault report, at its prompt or before a line runs, has the front end take the node's modules as they stand, and says a line for each module and the lines that name its bindings moved, which the syncs since its last notice gathered (`reloaded_by/3`).

**The rows.** The session's row of its screen is its root's, so an input, chained to it, and whatever an input starts write there; an evaluator heads a chain of its own and writes its own row with the sink of the chain that started it, a `:load`'s and that of a `Code.load` an input called alike, a row kept past the evaluator's end, since what it started is the session's until the session ends (§12.1). Each of the session's own processes is marked so, and so is every evaluator, and the node's `Process.live()` leaves them out (E.21, E.28).

**The detach.** `:quit`, `C-d`, the end of input and the local half's end or loss end the session's reader, its screen, an input that runs and each input that bound a name, which the front end ends from the rows the session's own processes are recorded in as they are marked (`ern_shell:own/1`). What the session started stays the node's, the evaluators of its `:load`s that live on among it, still left out of `Process.live()`, and every row of its screen dropped, each evaluator's among them, so that it writes to the node's standard output and standard error from then on (§12.1; `ern_rt:drop_screens/1`). A session that ends otherwise, by a fault, is detached by the root of its chain, which learns of its end, so that it leaves what an orderly leave leaves; a detach whose rows have gone finds nothing to do.

**What the detach keeps.** The session's units that declare a function or build a function value stay for the node's life, as a load's do, each with every unit it needs, and the values of one that none of them needs go (`kept_for_life/1`). Their ground is the host's: `erlang:check_process_code/2` counts no function value as code a process holds, so no purge can tell which process holds a function of a unit (the log's *The Detach Keeps What Declares a Function*). A unit declares a function where its `'$code'/0` lists a function or a foreign function, a member a type derives among them, and builds one where its interface chunk says `builds_functions` (`lasting/3`). What stays is bounded by what the session declared and built, each such input the 24 KB or 8 KB of *What the session lets go*, and a holder kept with one the values it holds.

**What the detach lets go.** The rest are deleted, a unit after those that use it, and purged where no process runs one; one a process runs stays as its old code, with every unit it uses and its rows of the code table, until a later session's start or collection finds the process gone, and a node no session attaches to again keeps them, a cost bounded by what the session made (§11.2 *What a node holds*, *The attached shell*; `detach/0`, `collect_detached/0`). The node's row of what detached sessions left is written under the node's lock, as a load is, since every session's start and collection reads it. The process that holds the front end's table keeps the lock: it grants it in the order asked, the next as the holder lets it go or ends (`ern_shell:node_locked/1`).

**The shell's own node.** The runner puts the peer the session attaches to as the node starts, before anything dials, and the node then tells no peer how busy it is, so that no compute that names no node runs on the operator's machine, and says nothing of that peer's end or loss, which the shell's line says (§11.2, Appendix E.27; `ern_carrier:attaching/1`; the log's *The Attached Shell's Own Node, Quiet*).

**The end.** The local half ends with the session, says the line the session's end says on the job's standard error, and ends the shell with its status by `Os.exit`, which a process of the shell's own ends the shell's run with as under `ern run` (Appendix E.23; the log's *The Library's Lines*): a detach nothing and 0, the node ended 0, the node lost 1, an attach refused 1 with the job's refusal, any other end a failure of the shell's own (§11.8). The screen has gone with the session, or with its node, so the shell's own node writes to its own standard output from then on, and the end's drain asks nothing of a screen on a node that may be lost, which the host would dial again (`ern_shell:node_screen/1`).

The screen sends with each write the bytes that end what it drew where that write leaves it: at a terminal the region's `ending`, which takes away what was typed after the prompt and the rows under it and leaves the cursor on a fresh line under the tail and the prompt, and in line mode a line feed after a line left unended. A detach has taken its region away; at any other end the screen has gone with the session, and the local half writes the last ending it was sent before it says the line, so that the line stands on a row of its own (the log's *The Attached Shell's Last Row*).

## The screen and the region

A line the shell has finished with is committed: written into the terminal, scrolled by it, and never touched again. So the scrollback, the search and the selection stay the terminal's (the log's *The Panes Become a Live Region*). The last rows are the live region, which the shell repaints: the tail of what programs wrote, the input being typed, and the rows `Tab` and `Shift-Tab` show under it.

Nothing is ever written below the region, which is what makes the erase correct. The region never addresses a row: it does not know where on the screen it sits, and never asks.

`Ernest.Shell.Region` is pure (the log's *The Region Is a Pure Function*). Each event takes the region and answers the region after it and the bytes to write, which the screen writes. The region is abstract (§4.4), so its module alone keeps the tail within its rows and the cursor within the input. Beside what it shows, it holds where its window onto the input begins, the row the cursor rests on, the terminal's size, and the rows the tail may take.

### Drawing

Each event's bytes are one write, so a redraw is never seen half done. The write has three parts:

- *erase*: `\r`, up by the row the cursor rests on, `Ansi.clearRow`, right by one column, `Ansi.clearBelow` and `\r`, which clears the region's first row and then the rest of the screen;
- *commit*: each line that leaves the region, with its line feed;
- *paint*: the region's rows joined by line feeds, then up from the last row painted to the row the cursor rests on, `\r`, and right to its column.

The row the cursor rests on is counted from the region's first: the tail's rows, and the rows of the input's window before the cursor's. The next erase climbs by it. Between messages the cursor rests where the caret belongs (the log's *What the Live Region Cost to Build*).

Only `C-l` clears the screen, and paints the region at the top. After it, and under a window, the region's first row is the screen's top. tmux, by its default `scroll-on-clear`, saves the screen to its scrollback at a clear from that corner, a row at each key. So the erase clears the first row by itself and the rest from one column in, which is no clear from the corner (the log's *The Live Region Named Once*). No test runs tmux, so a unit test of the region holds the erase's bytes.

`ending` clears from the column after the prompt and writes a line feed where the input's first row is drawn and a prompt stands on it. Otherwise it climbs to the first row of the input that is drawn, erases there as the region erases, and writes no line feed.

### What is committed

- `Said` commits the tail and then the session's complete lines, so the scrollback reads in the order the lines were written. What is left without a line feed is the prompt the next input is typed after.
- `Noted` commits the tail and the line, and keeps the prompt.
- `Wrote` commits a line the tail has no room for, as it leaves.
- `Entered` commits the input, a row a line with the prompt each was typed after, and takes away what was under it; with no prompt and nothing typed, it commits no row.
- `Abandoned` commits the input as `Entered` does, and keeps the prompt for the line typed next.
- `Taken`, which the session sends as it takes an input, drops a prompt no input was typed after, as when the input was typed ahead.
- A change of the size or of the tail's height commits what no longer fits.

### Rows

The tail takes at most the rows `:set rows` gives it, and at most half the screen less a row, so that the input has room. A line takes the rows it fills at the screen's width, each a line of the tail. A line not yet ended keeps its last row back, so the region holds one row of it at most, and the scrollback holds the rest as the rows the terminal would have wrapped it into (the log's *An Unfinished Line Leaves the Region a Row at a Time*).

Each of the input's lines is its prompt and its text, wrapped at the screen's width. A line whose width is a multiple of the screen's takes an empty row after it, where the cursor goes on.

The input and the rows under it share the screen's rows less the tail's. The input is drawn through a window of them, which the region holds as the first of the input's screen rows it draws (§11.2 *Editing*). With nothing under the input the window is every shared row. With something under it the window is what those rows leave, and at least half the shared rows, rounded up. A redraw moves the window only as far as brings the cursor's row inside, and back where the input no longer reaches its end, so an input that fits is drawn whole. The rows under the input take the shared rows the input leaves, and the last counts the lines that did not fit (§11.2). An entered input is committed whole, the rows its window did not draw among them (the log's *A Window onto the Input*).

### Width

A row is measured with `Terminal.width` (E.16), a grapheme at a time, so a wide glyph takes two columns and is never split across rows. An escape sequence takes no column. A clipped row keeps its sequences whole and ends with the reset where one was cut short. One cutter wraps every line, the tail's, the input's and what is shown under it, and each row a line wraps onto begins with the escape sequences since the last reset, the style in force, so its color carries on as it would unbroken in the fewest bytes.

A tab is painted by the row it falls on (§11.2 *Editing*), and what is committed keeps it.

The size is asked for at start and at each resize, which the reader passes on, so a window that changes while the session is idle is repainted then.

## Output

The session writes a row of its screen for the root of its processes (§12.1 *A session's screen*), so that what a process of its chain writes to standard output or standard error reaches the screen as `Wrote`, the bytes as they came, an input's and what an input starts among them; each evaluator writes a row of its own. The runner binds the shell's own node's standard output and standard error to `ern_shell:to_screen`, which the local half names the screen of, so that the node's own processes, a plain shell's program among them, write there too. Until the screen is named, they go to standard output.

Every sink sends `Wrote` to the screen's process by its host identity, which the session and the local half give the front end as a `Process`, as a drain sends `Flush` (§4.7, §8.4). So what standard output or standard error has taken stands in the screen's mailbox before any drain that follows it, the end's among them (the log's *The End's Lines Reach the Screen*).

The screen decodes a sink's bytes through `String.fromUtf8Piece`, keeping a character cut across two writes until its end comes, one cut to a screen whichever stream wrote, and it goes with the screen.

Once the program's end has waited for its subscribers (§8.6), the runtime drains the screen as a prompt does, so that what a subscriber wrote after a plain shell's session ended is written before the screen ends with the program; the local half writes it, living until the end. The runner's wait on the screen ends too at the end of the runtime's standard output, which a termination during the flush kills, so that no drain of the screen's holds an end at once (`ern_shell:flush_screen/0`; the log's *The Shell Ends at Once*).

`:output path` is the session's, in Ernest (the log's *What Erlang Held, Moved*). Its local half tries the path with an append of nothing on the shell's own node, which creates a file that is not there and refuses what is neither a file nor a device (E.17), and appends to that path from then on and to no other. A named pipe is refused so, since opening one no one reads would hold the session.

The screen then holds where output goes, and has the local half append each `Wrote` there instead of drawing it; where an append fails, it draws again (§11.2). An append opens the file each time, about 0.2 ms a line against the live region's 0.08, a cost the same entry weighs.

## The editor

`Ernest.Shell.Editor` is a pure function from the state being edited and a `Terminal.Event` to an `Edit`, which tells the reader what to do. It writes nothing and knows no names: the reader completes and documents, and puts the line back. The state, `Editing`, is abstract (§4.4), so the editor alone keeps the cursor inside the input and a search inside the history. What it last killed outlives the input.

**Lines.** A line is what stands between two line feeds of the input, however many rows it wraps onto, so the editor needs no size of the screen. The column a move between lines keeps is counted in graphemes from the line's start. The screen's column would need the prompt, which only the screen knows (the log's *An Input Edited by Its Lines*).

**The key before.** The state holds what the key before did: a kill, a move between lines with the column it kept, or anything else. A kill reads it to join the kill before it, and a move between lines to keep that column. Every other key forgets it. A resize, which is no key, and the `Escape` and the characters that begin a key pass it on.

**Sequences.** §12.1 delivers a sequence it does not name as `Escape` and its characters. So `Escape` and a key is that key's Meta binding. The editor holds the characters of a sequence begun by `Escape [` or `Escape O` until the one that ends it, and names the key from them: `[Z` is `Shift-Tab`; `[H`, `OH`, `[1~` and `[7~` are `Home`; `[F`, `OF`, `[4~` and `[8~` are `End`; and `[3~` is `Delete`. Any other sequence does nothing, one with a modifier among them. The reader keeps its record of the key before while a sequence is begun, so that `Shift-Tab` twice is two presses and not six keys.

**History.** The walk stands at a place, 0 being the input being typed. Each place it leaves keeps the text it was left with, in a map by place, and one function answers what a place shows, to a walk and to a search alike: the text being edited, the text kept, or the history's. The kept texts go when an input is entered or abandoned, so the history is never changed. A search shows Readline's search prompt with its match in place of the input.

**Submit.** `Enter` asks whether the input continues: its text and its last line are not blank, and the parser ran out of input, as it does after a last `.` (`ern_shell:needs_more/1`). The parser marks its diagnostic `incomplete`, and the front end tries the text as an expression, as declarations and as a statement, since an input that could still become any of them is unfinished (the log's *An Input That Spans Lines*).

**Runs.** The characters of keys that came together, as a terminal that brackets no paste sends a paste (§12.1), go in through `typed` as one text, with one slice and one count of the input rather than one a key. `typedChar` answers which keys a run takes: a printable character, with no search running and no key begun with `Escape`. The run leaves what its keys typed one at a time leave. Put in at once, it would leave another text only before a grapheme that one of its characters joins, a combining mark that begins a line, so there the editor types it a key at a time.

**Matching.** The bracket a `)`, `]` or `}` closes is found by the compiler's lexer, so that a string, an interpolation, a character or a comment hides what it holds. The reader stands the cursor on it and waits for the next key with an `after` of 500 ms. A key that comes first puts the cursor back and is read, so typing is never held (the log's *The Shell Shows a Bracket's Match*). A closing bracket inside a run, or at its end with the next key already come, shows nothing.

**Cancel.** On `C-c` the reader appends what was typed to the history and calls the screen with `Abandoned`, which ends the abandoned line, keeps its prompt and is answered as the screen takes it; it then sends the session `Interrupted` and starts a fresh line. The keys typed after `C-c` are the reader's too, so one sender's order (§6.4) draws them on the fresh line wherever the session is, inside a `:load` or a `:reload` among the ways. What the session says once it has the interrupt, the line of the input it kills or the answer of the command whose evaluator it kills, comes after the line's end, which the screen took before it answered. The session draws no prompt for it: at the prompt the kept one stands, and elsewhere one follows the answer.

**The hint.** The first time an input takes a second line, the reader sends §11.2 *Editing*'s hint as `Noted`. It stands above the region, so the column the input is typed in does not move, and its wording is true where `Enter` has just added the line.

## The history file

`Ernest.Shell.History` is Ernest over `Os`, `Fs`, `String` and `List`, with no foreign function; where the file is and what it holds is §11.2 *Startup and history*. It decodes a line left to right, since `\\n` is a backslash and an `n`, which two passes of `String.replace` would read as a newline. It answers the inputs newest first, the order the editor walks.

The local half reads the file at start, and the session hands the inputs to the reader. The reader has the local half append each input it takes and each `C-c` abandons, where the editor says the input is kept, and asks no more once an append has failed. The file's name, as the shell names it, comes in the session's `Desk` and the reader's `Reading`, so that an attached reader names the file of the shell's own node without reading a binding there.

## Completion and documentation

### Completion

`Ernest.Shell.Complete` decides from the line what may stand at the cursor:

- in a command's name, a command, without asking the parser, since a command is not the language's;
- after a command, what `Ernest.Shell.Command` says the command takes;
- anywhere else, what the parser says it wanted where it stopped, given the text before the word.

The names come from the front end, which `Ernest.Shell.Complete` asks itself: every name in reach, read from the compiled interfaces and the session, each with its kind and the line a listing shows. Under the session's `use`s a name under a target is offered from the `use`'s last segment and not whole, a name whose first segment a `use` hides is not offered, and each last segment is offered as its target is, a module or a namespace, listed as the `use` prints (`used_names/2`). `:forget` and `:browse` take a last segment whole, as a module `:browse` takes (`browse_names/0`, `session_names/0`).

For the text before a `.`, the front end checks it as an input in `$Fields`, which does not enter the session, and answers the fields its type selects (§3.5). So a chain of selections is the checker's. The checker's environment over the session's interfaces, which a check of the reader's takes, is kept in the reader's own process, made again only where the interfaces changed since its last question, so that a `Tab` adds no interface again, and goes with the reader (`reader_session/0`; the session's row holds none, *The front end's copy*).

For `:load`, only the one directory of the source root the typed segments name is listed, by the local half, which holds the operator's files, so a large root is never walked. Each entry is named by the compiler's path-shape rule (§11.1).

Matching a word is pure (`Ernest.Shell.Complete.complete`). It answers the word to stand in place of the one typed, and the candidates. The word replaces rather than extends, since an abbreviation is no prefix of what it reaches. The candidates are listed as the rows under the line, which the next key's `ShowInput` takes away.

### Documentation

`Shift-Tab` asks the front end for the page `:doc` shows of the whole name the cursor stands in, with its module's *Since* line added where the page has none of its own. A module the runner loaded is documented as it was loaded, its documentation kept in the code table with its interface chunk, never read from its file again (§11.2 *Commands*; `ern_code:documented/1`). The first press shows a brief read from the parsed page, its first sentence by `Markdown.firstSentence`, and the second press the whole page.

Where the name has no page, the front end answers the call or constructor the input stops inside, in three parts: before the parameter at the cursor, the parameter, and after it. The parser records the innermost call on its diagnostic. The text is tried as an expression, a statement and declarations, so a `let` and a `fn` body find it, and a command's word is cut off before, so a command's argument finds it too.

A function callee is checked as a one-name input in `$Signature`, and its declared type printed with the parameter names its documentation carries (`ern_types:format_call/4`).

Pages are rendered by `libs/markdown`, which the shell is built against, at the width §11.2 *Rendering* gives.

## Commands

`Ernest.Shell.Command.commands` is the one table of commands: each command's name, its action, what it takes and what completes after it, and its help line. `commands_mirror_test`, in `test/ern_shell_tests.erl`, holds it equal to the list of §11.2 *Commands*. The session carries each action out, most through the foreign function of its name.

`Ernest.Shell.Editor.boundKeys` is the one table of the keys the editor binds, which `:keys` lists through `Ernest.Shell.Command.keys`: each row the keys that do the same and their help, and each key the runs of events a terminal sends for it (§12.1). Two of the editor's tests hold it to `edit` both ways, `every key of the table is bound` and `every key the editor binds is in the table`. Each plays the keys it tries on four states, an empty input, an input of several lines, a kill held after a walk back and a search under way, and a key is bound where it changes one of them, the record of the key before aside, or in a search does more than end it. The dispatch does not read the table.

The settings are an Ernest value in the session's state, not the front end's. `:processes` lists what `Process.live()` lists at the prompt, each with its activity and memory beside its site as `Process.status` answers them, a call's callee named by its site or by the peer `Process.peer` names, and the cycles of calls without limit after them, as `Ernest.Shell.Listing` writes them. `Process.live()` leaves out the processes every session marks as its own, the session, its local half where it is beside it, its screen and its reader, the inputs that bound names and the input that asks (`ern_rt:own/1`), and every load's evaluator, the runtime's own, and `:faults` reads the session's state, each fault with the time it was met, its report's `time` (Appendix E.21). `:quit` leaves every shell, an attached one detaching its session (the log's *One Word to Leave*).

## Faults

Beside its subscription to faults, `Process.subscribeFaults`'s (§11.2 *Faults*), the session monitors nothing but the reader, the screen and its local half. The screen's end leaves the session nothing to show itself on, so the session faults with the screen's cause, a failure of the shell's own (§11.8). A plain shell's local half is part of it, and its end faults the session too, with its cause where it had one, its standard input's among them; an attached session's ends the session as a detach does. An attached session's own fault ends it, and the root of its chain detaches it (*The attached shell*).

The session passes over a report of its own processes, which it keeps as a `Set(Process)`, since a `Process` has equality where an address has none. It says every other report and keeps it for `:faults`.

An input's process catches its own fault and answers it as its outcome, so no report of it comes but for a fault a signal brought, which `await` takes as the input's answer. So an input's fault is reported once. An evaluator catches its own likewise.

A spawn site in an input's module is written as §11.2 *Faults* says, under the session's namespace as it prints, the node's key left out (the log's *Sites, Sessions and Their Names*). The emitter is told that it compiles an input, the line offset its diagnostics use and that namespace, its site namespace, and writes a site in a declared function under it, `$Session1.start:2`, as a trace writes a frame. A site in the input's own expression is a call of `ern_shell:input_site/2`, which reads the name recorded for the input, the namespace and the file its diagnostics name, `$Session1.input 3`.

## Startup files

The local half finds the paths in Ernest, on the shell's own node: its user's beside the history's file, under the same rule for a `HOME` that is no absolute path, and then the configuration directory's, which the runner computes (§11.2). The host answers only what it alone knows, the configuration directory's file and whether two paths are one file, by device and node (the log's *The Full Review's Questions, One by One*). Each startup file, the history file and `$HOME/.ernest` are named from the working directory (§11.5).

The local half reads each file with `Fs`, held to no owner and no mode (§11, the log's *The Trust Said Once*), but the configuration directory's, which it does not run where its mode lets any but its owner write it, a regular file's alone, a link followed, as a node refuses such an `ernest.conf` (§11.2, §12.5; `readStartup`), and takes its inputs from its lines by line mode's rule, each carrying its file and the line it begins on; what it has to say of a file, one it did not run, it gives the session to say after the greeting.

While a startup input runs, the session holds its file and line, which a refusal and a fault's report put before what they say. A command runs as a typed one does. Any other input runs with printing off and its file and line passed to `check`, so that a diagnostic names them and quotes the file's lines, which the local half reads again, the file being the operator's.

## Testing

**The modules but `Ernest.Shell`** are tested by their `Test` values (Appendix E.24, §11.2), at the foot of each file, which `make test-shell` runs for every module. Each of the editor's tests plays a list of events onto a fresh line and reads the text and the cursor; the region's read the bytes a redraw writes and where the cursor rests.

**The session** is tested by `test/ern_shell_tests.erl`. A golden test is a file of inputs run in line mode, `test/fixtures/session/basic.in`, against its expected output. A session that drives a program is not one, since where a fault report lands among the inputs depends on when the process faults; that test asserts what must be true of it instead.

**The terminal** is tested through `test/ern_pty.erl`'s harness, the Ernest program `test/fixtures/pty/pty.ern`, which runs the shell under `Os.startTerminal` (Appendix E.23) and sends each key once the screen shows what the step waits for. With `--screen` it renders the writes onto a grid of the terminal's size, since a shell that repaints writes a line many times over, and what is painted is asserted on that grid.

**The attached shell** is tested by `test/ern_nodes_tests.erl`, over the harness's nodes on one machine, its own node listed there without an address. A golden session is typed in line mode at a bare node, `test/fixtures/session/attached.in` against its expected output, as a plain shell's is.

Beside it stand two sessions on one node at once, a reload by one said at the other's prompt and no evaluator left by either, two nodes' sessions of one number declaring two names, and `Terminal.size` at a session on a node with a terminal and on one without.

So do a server a detached session left running, the functions of a detached session's units called through the processes that hold them, a session that faults and is detached, an input checked against the code the node runs after a build under it, a startup input's diagnostic, the files the local half reads and appends for the session and none other, a session at a terminal through the pseudo-terminal's harness, the end of a node ended or lost in both modes, a node lost whose dial would wait, and an attach refused for each error §11.2 names.

An attach of another build of `ern` is between two releases the test makes from the tree, the second's shell compiled with one function's form changed. An attach of the node's own build makes no arrival there, and a node of a tree whose shell is not built is refused at its start.

The command line's refusals of `--attach` are tested by `src/toolchain/cli/test/ern_cli_tests.erl`. The deployment guide's and the tour's attached sessions are run whole by `test/ern_deployment_tests.erl` and `test/ern_tour_tests.erl`, and the lines the guide quotes of an attached shell's end and of a refusal are held to the shell's. A plain shell runs the attach's path between its session and its local half, so every test above runs it too.
