# The Ernest Shell: Design

Status: the shell's design note, which changes when the shell does. It is not a proposal, and not authoritative: the report states what the shell does.

How `ern shell` is built. What the shell does is report §11.2, cited here by the names of its paragraphs, *Inputs*, *Scope*, *Editing* and the rest. How its code reads is [`src/shell/README.md`](../../src/shell/README.md). Why it is built so, and how it came to be, is the decisions log's; when each part was built is the plan's.

## Shape

The shell is an Ernest program over a front end in Erlang. Its source is a tree of its own, `src/shell/`, beside `src/stdlib/` and `src/libs/`, which `make` compiles into `build/shell/`, where `ern shell` finds it. It is the toolchain's own program, neither standard library nor a library under `src/libs/`.

The tree holds beside the shell the Ernest of `ern unpack`, `ern install` and `ern uninstall` (§11.9):

- `Ernest.Unpack`, over `ern_unpack.erl`, is `ern unpack`.
- `Ernest.Install`, over `ern_installation.erl`, is `ern install` and `ern uninstall`.
- `Ernest.Unpack.Rules` is the rules `ern unpack` shares with `ern install`.

These modules share `Ernest.Shell.Refusal` with the shell, and no node holds them (`ern_cli:is_shells/1`).

The shell's modules, `Ernest.Shell` and those under it, stand under the toolchain's taken namespace. `src/shell/` as their source root gives them the paths `ernest/shell.ern` and `ernest/shell/` (§4.2, §11.1). `ern build` refuses `Ernest` to every other source root, so a program's module names none of the shell's units. A node holds those units beside the program from its start, read from its build of `ern` and in no scope (§8.7, §11.2; the log's *Four Lines From the Deployment*, *A Node Holds the Shell*).

`Ernest.Shell`, in `src/shell/ernest/shell.ern`, holds the processes and the front end's declarations: everything that sends, receives or reaches the host, but the history file and the questions `Ernest.Shell.Complete` asks of the front end. A process only carries messages and writes bytes.

The decisions are pure functions in modules of their own, each tested by its `Test` values (Appendix E.24):

- `Ernest.Shell.Editor` decides what a key does.
- `Ernest.Shell.Region` decides what the screen shows.
- `Ernest.Shell.Complete.complete` decides what a word completes to.
- `Ernest.Shell.Command` decides what a command line selects.
- `Ernest.Shell.Listing` decides the lines `:processes` writes.
- `Ernest.Shell.Style` decides how a line is colored.
- `Ernest.Shell.Refusal` decides the words of a refusal, a path and a control character.

`Ernest.Shell.History` reads and writes the history file.

## Processes

The shell runs as four processes, the session, the reader, the screen and the local half, and in line mode the local half's reader of lines beside them. Each input runs in one more, and so does each module a load evaluates (*Loading and reloading*). The local half is on the shell's own node and the rest on the node the session runs on, one node in a plain shell and two in an attached one (*The attached shell*).

**The session** runs no user code. In a plain shell it is the entry process (§8.1), `Ernest.Shell.main`; in an attached one it is spawned on the node. Its `State` holds:

- the front end's `Session`;
- the settings, and whether it colors;
- its local half;
- the fault reports `:faults` lists;
- what names an input: the count of what was entered at the prompt, the serial of the last input run, and the file and line of a startup input while one runs.

**The local half** holds the terminal and the operator's files. It records itself as the terminal's holder before it subscribes, so that the keys are its alone and the interrupt reaches it as a key (§11.2 *The shell*, §12.1 *Interrupt*). It forwards each event to the reader, writes the bytes the screen sends, and reads and appends the files the session asks of it, one message at a time in the order they come. In line mode its reader of lines holds the terminal and reads a line each time the session asks, so that the local half writes while a line is awaited.

It writes through the job's standard output, `ern_out`'s, never the host's `user`. So a screen its terminal or pipe can no longer take ends the shell through its run, as a program's stream does (§12.1, §11.8; the log's *A Write to a Terminal That Is Gone, Built*).

It reads and appends those files alone, and answers `Denied` for any other (§11.2 *The attached shell*; the log's *The Release Review's Code Fixes, 2026-10-31*):

- a file under the source root, read or listed, a path that steps out of the root with `..` refused;
- a startup file it found, read again for a diagnostic;
- the path `:output` took, which it tries itself, and appends to.

A process of the node that finds its address asks no more of it than the session does.

**The reader** edits the line at a terminal. A run of characters typed goes through `Ernest.Shell.Editor.editTyped`, or through `typed` where another event already waits after it. Every other event the local half forwards goes through `Ernest.Shell.Editor.edit`, but a change of the terminal's size, which the reader passes to the screen. The reader sends the screen the line to show and the session what was entered. A character typed takes with it the characters typed already waiting in the mailbox, as one run (*The editor*), and the first other key is read after the run. The reader draws nothing, and it stays live while an input runs.

Before the session tells the reader that the first prompt is drawn, the reader takes no event but the interrupt. Keys and a paste that came earlier wait in its mailbox, and are read after that prompt as if typed there (§11.2 *Startup and history*, the log's *The Client's Questions*). It passes the interrupt on, which ends a running startup input.

**The screen** is the only process that draws. It holds an `Ernest.Shell.Region.Region` and sends the local half the bytes the region answers, which the local half writes. In line mode it sends what it is sent as it comes.

**An input's process** runs the input at its own inferred mailbox type (the log's *The Shell's Design*). That type is known only once the input is checked, so the front end spawns the process. The process is chained to the session, so that what the input starts writes to the session's screen through the session's row (*Output*). It is given what it needs to compute its value, and not the session.

It catches its own fault and answers the session with its outcome and the serial the session gave the input, so nothing monitors it. The outcome carries the input's value and what the input bound, which the session binds and joins in the session's own process (*The session's scope*). The input's process writes nothing of the session's, so that one the interrupt kills leaves nothing half made. Its address is what the interrupt kills. An input that binds a name keeps its process while the scope holds the name (*What the session lets go*).

### The screen's messages

The shell's own text is `Said` once an input has finished and `Noted` while one is being typed. They are two messages since only the sender knows which a line is (the log's *An Input That Spans Lines*). A program's bytes are `Wrote`. `ShowInput` carries the line, the cursor and the rows shown under it, so that one write paints all that stands there. `Resized` carries the terminal's new size, which the reader takes from the local half's event. `Flush` is a call, answered once the local half has written everything sent before it, which the screen asks of it by `Drain`. `Abandoned` is the reader's call for a line `C-c` abandoned (*Cancel*). What each message commits is the region's, *What is committed*.

The reader can send `ShowInput` faster than the screen paints it, so the screen paints only the newest one waiting, and takes any other message waiting after that paint. So `Entered`, `Abandoned` and `Flush` never find an input older than the newest sent before them.

### Ordering

The session drains the screen with `Flush` before each prompt and before it ends (the log's *Checkpoint 0 on a Terminal*). A program's text reaches the screen from the program's own processes, not through the session, so without the drain a prompt could come before what the input printed. The screen writes to the terminal through its local half, so the runtime's flush at the end of a program (§8.6) does not reach it.

### Queueing

While an input runs, the session waits in `await`, which takes only the input's outcome, the interrupt, fault reports, and the ends of the reader, the screen and the local half. An input typed meanwhile, the end of input and a reload by another session wait in the mailbox and are taken after the run. The queue holds text, so a queued input is checked when it runs, after the input before it has bound what it may use.

While `:load` or `:reload` runs, the session waits inside the foreign call, in the runtime's wait on each evaluator. That wait takes the interrupt from the session's mailbox and nothing else of the session's (*Loading and reloading*). So everything else waits there in its order, as during a run, and an input typed meanwhile runs after the command's answer.

Each outcome carries its input's serial, so an outcome that still arrives from a killed input is dropped. Every outcome comes to one address, `adapted(self(), Done)`, with the serial passed to `spawnInput` beside it. An address given to a foreign function is exposed through a checker, one for each distinct address (§8.4), so one address keeps the inputs to one checker.

### Start and end

The runner, `ern_cli`, loads the file and its dependencies and runs their initializers (§8.5). Through `ern_shell:loaded/1` it hands the front end the load path, the source root, the loaded modules' interfaces, the entry point to spawn, the configuration directory's startup file and the peer `--attach` names. It then runs `Ernest.Shell.main` as the entry point, or `Ernest.Shell.attach` with `--attach`, with standard output and standard error bound to `ern_shell:to_screen`.

`main` spawns the local half, which reads what the session needs and sends it, and `attach` is the local half itself. The two halves are ordered by what each step needs from the one before:

1. Where the terminal answers a size, the local half holds it and waits until its subscription is granted or refused. A granted subscription means the terminal no longer echoes (§12.1 *Keys*), so nothing typed at an earlier prompt is echoed and read as a line.
2. It makes its user's directory its owner's alone, and then reads the startup files and, at a terminal, the history.
3. It gives the session what it read: as a message to a plain shell's session, or in the spawn on the peer (*The attached shell*).
4. The session spawns its screen and, at a terminal, its reader, marks its own processes, and starts the front end's session, which writes the screen's row. It then tells the local half its process and the addresses the keys and the shell's own node's output go to, a call, so that the output is routed before the next step.
5. It says the greeting, subscribes to faults with `Process.subscribeFaults`, and only then spawns the file's entry point, so that a fault in the entry point is reported. Then it says what the local half had to say of the files it read.
6. It monitors the reader. The reader's end is the session's, and an input running then is killed with it, since no key can interrupt that input any more; so is the local half's.
7. It runs the startup inputs, and writes the first prompt, which drains the screen first, as before every prompt, and tells the reader the prompt is drawn, a call. Once the reader has answered, every interrupt it passed on is in the session's mailbox, and the session drops those that ended no startup input.

`finish` takes the region away, leaves the cursor on a fresh line, and drains the screen. When a plain shell's session returns, every process it spawned ends with `ProgramEnd` (§8.6), its local half among them; an attached session detaches.

### Line mode

Where standard output has no size, or standard input is not a terminal and the local half's subscription is refused (E.16), there is no reader. The local half's reader of lines holds the terminal and reads a line each time the session asks. The session takes it as a line it read itself, and takes further lines by the rule `Enter` follows at a terminal (§11.2 *Editing*). The screen sends what it is sent as it comes.

The session waits for its line, so a fault report waits in its mailbox; the screen's end does not, and faults the session as it waits, since the line may never come. Every waiting fault report is said before the next prompt, and one that came while the session read a line is said once the line has come, before the line runs. The end of input and `:quit` come at a prompt whose line no input ended. The session ends that line before it says the faults that waited, so that each stands on a line of its own.

## The front end

`src/shell/ern_shell.erl` answers every foreign function the shell declares, but `holdTerminal` and `waitForDeliveries`, which the runtime answers, and `dialMs`, the carrier's, which states the dial's time once (`ern_carrier:dial_ms/0`). Where each is declared is [`src/shell/README.md`](../../src/shell/README.md)'s *The front end*.

### The foreign interface

The front end's values reach the shell as handles of four foreign types, `Session`, `Checked`, `Value` and `Bound`, so the shell cannot pass one kind where another is expected. The shell never looks inside them, and types reach it as text.

- **The session**: `start`, `number`, `check`, `checkType`, `spawnInput`, `load`, `reload`, `reloadedBy`, `forget`, `collectBound`, `collect`, `going`, `letGo`, `markOwn`, `changedAtStart` and `detach`.
  - Each but `number`, `going`, `letGo`, `markOwn`, `changedAtStart`, `detach` and `spawnInput` answers the `Session` it made. `spawnInput` answers one only beside the fault of a full table that left the input no room, with the input's number given back (§2.3, §7.4).
  - `check` answers §11.5's text instead for an input that does not check, and a `Checked` beside the `Session` for one that does. `checkType` checks `:type`'s expression so.
  - `spawnInput`'s outcome carries the input's value and the `Bound`, what it bound, or the input's fault. `collectBound` binds what the `Bound` holds and joins it to the session. After a fault, `collect` lets the input's unit go.
  - `going` answers the processes of inputs a collection set to go, and `letGo` lets them go.
- **A result**: `typeText`, `isUnit`, `isExpression`, `declared` and `leavesItUnchanged` read a `Checked` for what is printed and what `:type` and `it` do. `declared` reads the input's `Value` too, since a `let` with `<-` binds by its value's side. `declaredType` reads the `Session` and an input's text, for `:type` of one name. `show` prints a `Value` to a depth and a length.
- **The commands** that reach past the shell: `bindings`, `browse` and `doc`.
- **The questions the reader and `Ernest.Shell.Complete` ask**: `names`, `sessionNames`, `sessionTexts`, `browseNames`, `slot`, `needsMore`, `opening`, `fields`, `documentation`, `signature`, `segment` and `component`. None takes a `Session`; those that read the session read the front end's copy.
- **The host's alone**: `version`, `configStartup`, `isSameFile`, `commandWord`, `givenSourceRoot`, `attachTo`, `sayEnd`, `spawnProgram`, `write`, `setNodeScreen`, `dialMs`, `holdTerminal`, `waitForDeliveries`, `isEntry` and `waiting`.

`check` is told where the input came from: the count of what was entered at the prompt, or a startup file's line and the column the input begins in.

`spawnInput` takes an address, `adapted(self(), Done)`, and not the wrap E.0 shape rule 8 gives a function that delivers later. Foreign code may pass a function value back but not call it (§12.2), so the shell wraps at its end and the front end only sends (the log's *Checkpoint 0, in Line Mode*).

What any program reads, the shell reads as one: `NO_COLOR`, and `HOME` for the history, with `Os.getEnv`, which the local half reads, and what runs and what faulted through `Process` (E.21).

### The front end's copy

The front end keeps the latest `Session` of its own, beside the one the session holds. The reader completes and documents while an input runs, when the session waits in `await` and answers nothing, so the reader's questions cannot be messages to the session. The copy is set once an input has run and the session has joined what it bound, once an input, and by the commands that change the session.

The copy is a row of the front end's table, and so is everything else that changes as inputs run:

- each of the session's units;
- the units a collection may let go, and those of them a kept unit needs (*What the session lets go*);
- each declaring input's text;
- the modules whose last `:load` was refused, with the refusal;
- the processes of the inputs that bound names;
- the session's own processes and the input that runs, which the session's end ends.

The session's own process alone writes its rows, with two exceptions. Each of the session's own processes that marks itself adds itself to the row of them (`ern_shell:own/1`). The root of an attached session's chain writes them as it detaches a session that ended by a fault (*The attached shell*).

The numbers of the inputs and holders the session let go, which are given again first, and the highest number of each, are the `Session`'s own. A number is taken out in the `Session` a check or a collection answers, so that a check the session does not keep takes none.

A session's rows stand under the root of its processes, by which the reader's questions find their session. They go at an attached session's end, whether it left or faulted; one that faulted is detached by the root of its chain. The node's rows are:

- the next session's number;
- the node's modules and their version;
- each session's address by its root, at which another session's reload is said (*The attached shell*);
- each input unit's name, which its spawn sites read while the unit lives and which goes with the unit;
- what a detached session left.

The table is held by a process of its own for the host's life, since sessions come and go on a node, and a plain shell's launch empties it.

A persistent term replaced has the host scan every process, so only what is set once is one. The shell's are among the host's terms that the runtime's note lists ([`runtime.md`](runtime.md)).

The prelude's environment, about 64,000 words, is built at its first need on the host and held as one term, since the toolchain's tree does not change under a running host (`ern_typecheck:held_prelude_env/0`). A build's check of each module, the shell, a node's exchange and a load of a peer's code read that term. It is built again only where the standard library's directory is set, by a test or by the library's own build (`ern_prelude:set_stdlib_directory/1`).

Each set is a setting of its own, and the held environment and the library's held interfaces are tagged with the setting they were read under. So one that was put from what was read before a set is built again at the next need (`ern_prelude:stdlib_setting/0`).

What a binding's holder keeps, and the value an expression's unit holds, is a persistent term too, so that a read does not copy it. The scan is paid once, as the holder goes (the log's *The Hardening Built*).

A spawn and a message copy no persistent term, and a row of the table copies all it holds, so the session's row holds no environment (the log's *A Line-Mode Input's Cost*). The session's row is written once an input; its own record stays in its process, and crosses to no input's process and back (the log's *An Expression's One Unit, and an Input's Cost Flat*).

### An input as a module

Each input is compiled as a module of its own, `$Input<s>_<n>`, and loaded (the log's *The Shell's Design*). An expression's module holds the value `it` names, under a getter of its own after its definitions (§11.2 *Inputs*, `ern_compile`'s `held`). So does the module of a `let` with `<-`, for the `Left` or the `None` it may show. What a `let` binds is held by a module `$Bindings<s>_<n>`. `:type`'s expression and the text `fields` and `signature` read are checked in `$Type`, `$Fields` and `$Signature`, which load no module and so make no host name.

`s` is the session's number on its node, given once in the node's life, so that two sessions' modules never meet (§11.2 *The attached shell*). The session's declarations are named under `$Session<s>` in their forms. Where the node was started with `--config-dir`, its public key stands after the number, and a printed name leaves the key out (Appendix H; [`code.md`](code.md)'s *Hashes and identities*). No identifier holds a `$` (§2.3), so no input can name one.

The number of an input or a holder the session has let go is given again, so an input's module costs no new atom (the log's *An Input's Number Is Given Again*). Its number is therefore no input's count, and a type a later input shadows prints under the count instead (§11.2 *Scope*).

The text is read as an expression, whose value is `it`; failing that, as declarations; and failing that, as a `let` with a pattern, which becomes a block that answers the names it binds. An expression or a `let` becomes the body of `export fn '$input'()`, whose effect is left a variable, so that the input's process takes the input's own mailbox type (§8.1). No identifier is spelled `'$input'`, so it shadows no name the session declares, `main` among them (the log's *The Session's Names in Spawn Sites*).

A `let` with `<-`, `let p <- e`, becomes `export fn '$input'('$rest') = { let p <- e; '$rest'(names) }`, the session standing for the block's rest (§11.2, §5.5; the log's *`<-` at the Prompt*). The block's sum type is the checker's, and the front end calls the entry with that type's value side, `Right` or `Some`, as the rest. The input then answers the names under that constructor, which the session binds, or it answers the `Left` or the `None`. Such a `Left` or `None` binds no name. It is bound to `it` at the type of `e`, held by the input's unit as an expression's value is (§11.2 *Inputs*; the log's *The Input's Process*).

An input's declarations are its module's own, each exported. An input that declares holds no `let`, so its process runs nothing, and its value is `Unit`.

### Text read and not run

Text that is read and not run makes no name of the host's, since the host keeps a name forever (the log's *The Hardening Built*). The questions that read the line being typed lex it so that a name the host has not met is one stand-in, which names nothing. The standard library's interfaces are read once before, so that every name a completion offers has been met.

A name given to `:doc`, `:forget`, `:browse` or `:load` is made a name only where it can name something: each segment met before, or a module there is a file of.

### The session's scope

The checker takes the session as its fourth argument, `ern_typecheck:check/7`: three maps, of values, types and constructors, with the inputs' names beside them. Each map goes from an unqualified name to the qualified name of the input that declared it. The session is a scope of its own, looked in where §11.2 *Scope* puts it, and a later declaration of a name replaces its entry. The fifth argument is the prelude's environment with the session's interfaces added (`ern_typecheck:seeded/2`), and the third none.

A fourth map, `uses`, holds the session's `use`s, each last segment with the namespace its target resolved to, and an input's own `use`s replace its entries once the input has run, as a declaration does. An input of `use`s alone declares nothing, and its unit goes as an expression's does.

Before the check the front end resolves the input as `ern build` resolves a module, through `ern_resolve:resolved/4`. It is given the session's `use`s, kept resolved, which the input's own replace by their last segment. So a first segment is looked up among both, a name written longer than its shortest form is refused, and the checker's diagnostics write code under both.

A namespace holds a module where a module in scope stands at it or under it, and an input's own namespace holds none (`namespace_test/1`). What the input prints is in the session's names, the type state printing code through the shortest form under both kinds of `use` (`in_session_names/3`). The check refuses an input's own `use` as §4.2 refuses a module's, the session's having been checked at their own inputs.

A command's argument and the reader's questions read a first segment through the same map (`routed/2`, `read_name/2`). A name the session declares, a member `T.f` among them, is read as it is, and any other through the `use`s. But `:load`'s argument, and the whole names the front end makes itself, a module's signature among them, are read from the root. `:type` reads its one name as an input reads it, so a name written longer than its shortest form falls to the check that refuses it.

The session keeps the environment of the fifth argument between inputs, so that an input's check adds no interface again:

- Where the interfaces are those it was made over, it is taken as it is.
- Where only the session's own inputs and holders came or went, whose names no other interface holds, those gone are taken out (`without_interface/2`) and those come added.
- Where any other interface changed, a load's, a reload's or another session's, it is made again.

The environment holds what the interfaces fix, and goes with them or with the session. That is the argument for this cache, and the session's row holds no environment (the log's *An Expression's One Unit, and an Input's Cost Flat*). The node's modules are read only where their version moved since the session's last look (`synced/1`).

A reference to a name the session declared is resolved to the input that declared it. So the emitter sees an ordinary reference to another module, and knows nothing of a session (the log's *The Spike: How an Input Sees the Session*).

What a `let` at the prompt binds is computed in the input's process, not by an initializer (§8.5), and bound by the session as the answer comes, before it is said. The session writes each value to the runtime's store and loads its holder, whose getters read the values. So a later input reads a binding with the call the emitter makes for any other module's value. An expression's value, which `it` names, goes under its own module's getter.

Before the spawn, the session makes what it binds the value by: the names with their schemes, and what the holder's forms name it by. The input's answer carries this back with the value. The session joins the interface it makes to its scope and its interfaces. The store holds the term alone; an input's outcome carries its value with the descriptor of its type, which `show` prints by.

`#session{}` holds what the checker and the commands need between inputs:

- its number;
- the load path and the source root;
- the local half and its working directory;
- the interfaces behind the session, and the scope;
- the compiled modules `:doc` reads that no file holds;
- the source hashes `:reload` compares;
- the name each declaring input prints with;
- the version of the node's modules it last read;
- the checker's environment over its interfaces.

The modules a session has beside its own are the node's. They are a row of the node's, which a load or a reload by any session writes, one at a time, and which each session reads at its next check, `:browse` and `:doc`.

At a node's first session the row is made from the interfaces of the code the node runs, as its runner read each module's compiled form and loaded it. Each module's chunk is kept beside the unit's other rows of the code table. The row is never made from the files, which a build may have written again under the node (`ern_code:load/4`, `chunks/0`). Where another session reloaded a module, a type the session's own inputs named moves to the previous version as the session's own reload moves it (*Loading and reloading*).

### What the session lets go

A `let`'s module is deleted and purged by the collection that follows its answer, unless its code builds a function value. The same holds for the module of an expression that faulted or left `it` as it was (§11.2 *Inputs*). An expression's module that holds `it` is kept while `it` names it, and a holder while a name in scope stands under it, each too while an input the session keeps reads its value.

An input that declares and one whose code builds a function value are kept while the session runs. Such an input costs about 24 KB and two atoms where it declares a function, and about 8 KB and two atoms where it binds a lambda. The two atoms are its namespace's and its unit's. Its definitions make none, a unit naming its functions by their position (measured 2026-10-12 over 2,000 inputs of each; [`code.md`](code.md)'s *The code table*).

Each unit is a row of its own, which records as the unit is loaded what it needs of the session's units:

- A kept unit needs those its code calls, since its code may run again, and those whose types its interface names. It also needs those whose definitions its forms name, which its interface chunk's `references` holds, a type its body alone names among them.
- An expression's unit and a holder need those whose types their interfaces name and whose functions their values hold. They do not need what the expression's code called, which runs no more.

An input's unit is recorded before the input runs. So the unit of an interrupted input, where the session does not keep it, is let go at the next collection. A holder is made by the session itself, whole, as the answer comes.

The session collects once an input has answered and at each `:forget`. It reads only the units it may let go, those that hold a value or that it does not keep. Each of these lives while a name of its own in scope reaches it, or a kept unit needs it, the units kept units need being a row of their own. The session frees the rest (`collected/1`; the log's *What the Loads Found* and *An Expression's One Unit, and an Input's Cost Flat*). Of a unit it does not keep, the values, code, interface and number go, and of one it keeps, the values and the interface.

The process of an input that binds a name answers and waits, and the session records it, by its holder, as it binds the answer. At each collection the session sets to go each such process whose holder no name in its scope stands under. The process ends at the session's end too. So what a `let` opened stays open while its name is in scope (§11.2 *Inputs*).

A process set to go is asked what it owns while it lives, since what it owned ends with it. Once the input's answer is said, or at `:forget`, the session reads each one's `Process.owned` and `Ets.ownedCount`. It says a line for each thing owned, by its site, `Ets.new` for a table, with the names the process's holder held. Only then does it let the processes go (`going/0`, `let_go/0`; the log's *The Input's Process*). For `Ets.ownedCount` the shell is compiled against `libs/ets`, beside `libs/ansi` and `libs/markdown`.

Shadowing is by name in the scope, not by replacing code, so a closure made before a declaration keeps the code it was compiled against (the log's *A Binding That Holds a Function*). How the session's memory is checked is [`memory_checks.md`](../memory_checks.md)'s.

### Loading and reloading

`:load` compiles a source in memory with `ern build`'s compiler, writing nothing, and loads a compiled form where §11.2 *Loading and reloading* takes one. A form is held to its source by what it records, and never by the two files' times, which an attached shell's two machines keep by two clocks. The digest of its source is held against the digest of the source the local half reads. The namespace it records for each qualifier is held against the tree as the local half lists it.

Each module is a unit of its Erlang name, or, where the node holds other code of that name, of a name of its own, `ern@counter$2`. A unit the node holds with the same code is taken as it is.

Each module's top-level bindings are evaluated (§8.5), dependencies first, in an evaluator of its own. The evaluator is the runtime's, as for `Code.load` ([`code.md`](code.md)), and writes its row of the session's screen before a binding runs. It ends once every binding has its value, but where it owns what a binding opened, it lives on while it owns it. Such an evaluator lives on past an attached session's end too, so that what the binding opened stays open ([`runtime.md`](runtime.md)'s *The process model*). The evaluator catches a binding's fault, so the fault is `:load`'s answer and not a fault report; a kill, which nothing catches, is seen by a monitor (`ern_rt:evaluate/3`).

The interrupt kills the evaluator that runs, as `kill` kills a process, so that its end reads killed, and no evaluator starts after it (§11.2). The evaluator says once that it begins its first binding, its site written first (`ern_rt:initializing/1`), and only then does the wait take the interrupt, which kills it wherever it runs. One that came before the evaluator was spawned, while the load compiled among the ways, has the evaluator kill itself as it begins that binding, so that the answer names it every time. An evaluator whose bindings are all constants (§4.6) begins none, so a load that evaluates no binding is not ended.

The wait puts the interrupt back. Once `load` or `reload` has returned, the session takes every interrupt that came, and then answers (`dropInterrupts`). So none reaches the prompt or an input typed meanwhile. The reader has by then drawn the end of each line an interrupt abandoned (*Cancel*).

A load reads its sources through the session's local half, which holds the operator's files. The build's reads of the source root go through an access the load gives for its extent, and a file is named from the local half's working directory. A compiled form beside its source is taken in a plain shell alone, and an attached session's load path is the node's (§11.2 *The attached shell*).

A load finds each module where a build finds it (§11.9; `ern_build:looked_in/3`). It finds a named package's namespace under that package's build, and refuses a compiled form at that namespace under another root, as the build does. It gathers no source of the root package as a dependency at such a namespace (the log's *The Root Package Read* and *A Compiled Module at a Named Package's Namespace Is Refused*).

A declaring input keeps, beside its text, the session's names and `use`s as they stood at it, those its text writes. `:reload` resolves and checks it again under them, so a later `use` of a last segment changes nothing it meant (§11.2 *Loading and reloading*).

The load has two refusals of a module found nowhere: of one `:load` names, and of one a compiled form uses. Both end as the build's does (§11.9; `ern_build:installed_ending/2`; the log's *The Ending of a Package Not Built, in the Shell Too*). There is an ending at the namespace of an installed package not built, where the root package is the installation's. There is another at the namespace of a package the installation holds and a project's manifest does not name.

A load gathers every module it takes before it compiles any (`found/3`; the log's *A Compiled Form's Sources*). The walk starts at the module named and follows what each source and each compiled form uses. It takes each module the session has not loaded by its source first and else by its compiled form, and the placing takes a form from what the walk read.

Every module of the set, a source or a compiled form, is tested against the hiding rule before any is compiled, however the walk reached it. So is every module the session holds that one of the set uses, whatever its interface, by its file.

The modules that may depend on the hidden one are those of every library's and named package's build, the set's compiled forms, and the compiled forms the session holds. The first in the load path's order is named, once (§11.1, §11.2; `load_refusals/2`, `load_taken/2`). A form an earlier load took is loaded under its unit's name, so the session keeps its file (`form_files`, `held_file/2`).

The `:load` help asks the same of what `:load` would take (`load_found/3`, `hidden/2`). It walks the load only where the session finds a module at a library module's namespace outside that library's build (`may_hide/1`), since the walk parses each source it takes.

The walk reads each source once and parses it as a build does. It keeps of the parse what ordering the set and finding its dependencies need, and it keeps the bytes it read. The load hashes those bytes, and compiles them against the dependencies the walk found, which the compile does not find again (`ern_build:source_module/4`, `compile_source/6`; §11.2). A source the walk reads before its turn, for the names `M.T.compare` reaches in M.T (§4.2), is kept with its bytes until its turn, which takes them.

A compiled form's interface chunk, decoded where the walk or the test of a current form reads the form, goes with the module to its install. What the module's forms record is decoded once, at the install, so that a load of many modules holds no module's decoded forms.

The load orders the set (`ern_build:order/1`) and places every module of it, a module after those it uses. A module that fails is recorded once, with its text, and the placing goes on. One rule says what comes of a module once what it uses is placed, for a source and a compiled form alike. The module is not loaded where one it uses failed, and has the build's line (`used_placed/3`; §11.2; the log's *Each Failure Once*). A compiled form's interfaces are tested as it is placed, in a load and in a reload, so that a module that uses a refused form has its line.

Each evaluator is the root of what its evaluation started. So a refused load kills what each started, whatever code it runs, and erases what its bindings stored, while the units it brought stay loaded out of scope (§11.2).

`:reload` finds a changed source by the hash its compiled module carries (§11.1). It also finds a module one of whose names would now resolve elsewhere, by the qualifiers the module records, resolved again with no parse (`ern_resolve:qualifiers/3`, §4.2). It compiles every changed module, and every loaded module `ern build` would compile again for it, before it installs any.

What a loaded module's compiled form records, `:reload` reads as the session compiled it. For a module the node's runner loaded, it reads the chunk as the runner read it at the load, kept in the code table, and never the file again (`ern_code:chunk/1`). It loads each module it compiled as a unit of its own beside the previous version's, unloading nothing, so that a process or a function value of the previous version keeps it (§6.10).

So neither `:load` nor `:reload` lets anything go while the session runs. Three things are kept for the session's life, by design: each version's unit, its bindings' values, and the interface of every type a reload changed, under its previous version's namespace. The session says when the units near a limit of the host's (§11.2; [`code.md`](code.md)'s *The host's counts*; the log's *The Shell's Reload by Hash, Built*).

A type whose hash the reload changed moves, in the interfaces of the session's inputs and holders, to the previous version's namespace, `Counter$1`, whose interface reaches the previous unit. The checker is given those interfaces beside the loaded modules'.

## The attached shell

The cut: the operator's machine is the terminal and the files, everything else is the node's (§11.2 *The attached shell*; the log's *The Attached Shell's Cut*). The local half is the entry point of the shell's own node. The session, its reader and its screen run on the node, as this note has them, and touch the terminal and the files through the local half alone. What crosses is the terminal's events, the screen's bytes and the calls the session makes of the local half's files. A read of a source is one of those calls, and the source is shipped as text.

**The session's start.** The local half spawns on the peer, with what it read, the root of the session's chain, a process whose mailbox type crosses (§3.11). The root spawns the session and lives while it does. The local half monitors the root from the spawn, so that it sees the node lost or ended while the session starts.

The whole attach waits twice as long as a dial is waited for: the dial's time for the connection, and as much again for the session. So a node nothing answers is unreachable at the dial's end (§8.7; the log's *The Shell's Own Node*). The local half then monitors the session, and the session the local half.

**The shell's units on the node.** A node holds the shell of its own build of `ern` from its start, so a session of that build ships nothing to it (§8.7, §11.2; the log's *A Node Holds the Shell*). A session of another build sends what the node lacks of the shell by the exchange, as a program's code crosses, once for each shell build that attaches (§8.7, §12.7). So a node of another release on the shell's floor runs the shell. The start line names the node's release, which the session's `version()` answers there (§11.2 *Startup and history*).

A node that could not compile or load the shell answers `Other(r)`, its reason, which the local half says as it is. One that lacks a module the shell calls answers `NotLoaded(text)`. The local half says that text in the same form (`refusal`; the log's *Four Lines From the Deployment*, *The Shell Attaches as a Program Spawns*, *The Shell Says a Refusal in the Jobs' Words*).

The bindings the session's reach names are constants. Those that are not, its history's paths and `colorAllowed`, are the local half's, which no spawn's reach names, so a node holds them without values and no arrival links one. An end of the chain's root before the session began is the start's refusal (`startRefusal`).

**Sessions and their numbers.** A node gives each session a number once in its life. The plain shell's own session is 1, and so is the first attached to a node `ern run` started. The session's start line says the number. Every host name an input makes carries it (*An input as a module*), and so does each of the session's spawn sites, under its namespace (*Faults*). The node's modules are every session's, and a reload by any session is the node's (*The session's scope*).

**A reload said.** A reload by any session is said at every other session's prompt as a fault is (§11.2 *The attached shell*; the log's *Sites, Sessions and Their Names*). Each session gives the front end its own address as it starts, which a row of the node's holds by the session's root until the session detaches. The reloading session, under the node's lock and once it has published the node's modules, sends each other session `Reloaded`, with the modules whose version the reload moved and its own number (`ern_shell:reload_said/2`).

A session takes `Reloaded` where it takes a fault report, at its prompt or before a line runs, and has the front end take the node's modules as they stand. It says a line for each module, and the lines that name its bindings moved, which the syncs since its last notice gathered (`reloaded_by/3`).

**The rows.** The session's row of its screen is its root's. So an input, chained to it, and whatever an input starts write there. An evaluator heads a chain of its own, and writes its own row with the sink of the chain that started it. This holds alike of a `:load`'s evaluator and of the evaluator of a `Code.load` an input called. The row is kept past the evaluator's end, since what the evaluator started is the session's until the session ends (§12.1). Each of the session's own processes is marked as the session's, and every evaluator as the runtime's. The node's `Process.live()` leaves them all out (E.21, E.28).

**The detach.** `:quit`, `C-d`, the end of input and the local half's end or loss end the session's reader, its screen, an input that runs and each input that bound a name. The front end ends them from the rows that record the session's own processes as they are marked (`ern_shell:own/1`).

What the session started stays the node's, the evaluators of its `:load`s that live on among it, still left out of `Process.live()`. Every row of the session's screen is dropped, each evaluator's among them. So what the session started writes to the node's standard output and standard error from then on (§12.1; `ern_rt:drop_screens/1`).

A session that ends otherwise, by a fault, is detached by the root of its chain, which learns of its end. So it leaves what an orderly leave leaves. A detach whose rows have gone finds nothing to do.

**What the detach keeps.** The session's units that declare a function or build a function value stay for the node's life, as a load's do, each with every unit it needs. Where none of them needs such a unit, its values go (`kept_for_life/1`). The ground is the host's: `erlang:check_process_code/2` counts no function value as code a process holds. So no purge can tell which process holds a function of a unit (the log's *The Detach Keeps What Declares a Function*).

A unit declares a function where its `'$code'/0` lists a function or a foreign function, a member a type derives among them, and builds one where its interface chunk says `builds_functions` (`lasting/3`). What stays is bounded by what the session declared and built. Each such input costs the 24 KB or 8 KB of *What the session lets go*, and a holder kept with one costs the values it holds.

**What the detach lets go.** The rest are deleted, a unit after those that use it, and purged where no process runs one. One a process runs stays as its old code, with every unit it uses and its rows of the code table, until a later session's start or collection finds the process gone. A node no session attaches to again keeps such units, a cost bounded by what the session made (§11.2 *What a node holds*, *The attached shell*; `detach/0`, `collect_detached/0`).

The node's row of what detached sessions left is written under the node's lock, as a load is, since every session's start and collection reads it. The process that holds the front end's table keeps the lock: it grants it in the order asked, the next as the holder lets it go or ends (`ern_shell:node_locked/1`).

**The shell's own node.** As the node starts, before anything dials, the runner tells the carrier which peer the session attaches to. The node then tells no peer how busy it is, so that no compute that names no node runs on the operator's machine. It says nothing of that peer's end or loss, which the shell's line says (§11.2, Appendix E.27; `ern_carrier:attaching/1`; the log's *The Attached Shell's Own Node, Quiet*).

**The end.** The local half ends with the session. It says the line of the session's end on the job's standard error, and ends the shell with its status by `Os.exit`. A process of the shell's own ends the shell's run with `Os.exit`, as under `ern run` (Appendix E.23; the log's *The Library's Lines*). The end decides the line and the status:

- a detach says nothing and has status 0;
- the node ended has status 0;
- the node lost has status 1;
- an attach refused has status 1, with the job's refusal;
- any other end is a failure of the shell's own (§11.8).

The screen has gone with the session, or with its node, so the shell's own node writes to its own standard output from then on. The end's drain asks nothing of a screen on a node that may be lost, which the host would dial again (`ern_shell:node_screen/1`).

With each write the screen sends the bytes that end what it drew where that write leaves it. At a terminal they are the region's `ending`. They take away what was typed after the prompt and the rows under it, and leave the cursor on a fresh line under the tail and the prompt. In line mode they are a line feed after a line left unended.

A detach has taken its region away. At any other end the screen has gone with the session, and the local half writes the last ending it was sent before it says the line. So the line stands on a row of its own (the log's *The Attached Shell's Last Row*).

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

The tail takes at most the rows `:set rows` gives it, and at most half the screen less a row, so that the input has room. A line takes the rows it fills at the screen's width, each a line of the tail. A line not yet ended keeps its last row back, so the region holds one row of it at most. The scrollback holds the rest, as the rows the terminal would have wrapped it into (the log's *An Unfinished Line Leaves the Region a Row at a Time*).

Each of the input's lines is its prompt and its text, wrapped at the screen's width. A line whose width is a multiple of the screen's takes an empty row after it, where the cursor goes on.

The input and the rows under it share the screen's rows less the tail's. The input is drawn through a window of them, which the region holds as the first of the input's screen rows it draws (§11.2 *Editing*). With nothing under the input the window is every shared row. With something under it the window is what those rows leave, and at least half the shared rows, rounded up. A redraw moves the window only as far as brings the cursor's row inside, and back where the input no longer reaches its end, so an input that fits is drawn whole. The rows under the input take the shared rows the input leaves, and the last counts the lines that did not fit (§11.2). An entered input is committed whole, the rows its window did not draw among them (the log's *A Window onto the Input*).

### Width

A row is measured with `Terminal.width` (E.16), a grapheme at a time, so a wide glyph takes two columns and is never split across rows. An escape sequence takes no column. A clipped row keeps its sequences whole and ends with the reset where one was cut short. One cutter wraps every line, the tail's, the input's and what is shown under it. Each row a line wraps onto begins with the escape sequences since the last reset, the style in force. So the line's color carries on as it would unbroken, in the fewest bytes.

A tab is painted by the row it falls on (§11.2 *Editing*), and what is committed keeps it.

The size is asked for at start and at each resize, which the reader passes on, so a window that changes while the session is idle is repainted then.

## Output

The session writes a row of its screen for the root of its processes (§12.1 *A session's screen*). So what a process of its chain writes to standard output or standard error reaches the screen as `Wrote`, the bytes as they came. The writes of an input, and of what an input starts, are among them. Each evaluator writes a row of its own.

The runner binds the shell's own node's standard output and standard error to `ern_shell:to_screen`, and the local half names the screen they go to. So the node's own processes, a plain shell's program among them, write there too. Until the screen is named, they go to standard output.

Every sink sends `Wrote` to the screen's process by its host identity, which the session and the local half give the front end as a `Process`, as a drain sends `Flush` (§4.7, §8.4). So what standard output or standard error has taken stands in the screen's mailbox before any drain that follows it, the end's among them (the log's *The End's Lines Reach the Screen*).

The screen decodes a sink's bytes through `String.fromUtf8Piece`, keeping a character cut across two writes until its end comes, one cut to a screen whichever stream wrote, and it goes with the screen.

Once the program's end has waited for its subscribers (§8.6), the runtime drains the screen as a prompt does. So what a subscriber wrote after a plain shell's session ended is written before the screen ends with the program. The local half writes it, living until the end. The runner's wait on the screen ends too at the end of the runtime's standard output, which a termination during the flush kills. So no drain of the screen's holds an end at once (`ern_shell:flush_screen/0`; the log's *The Shell Ends at Once*).

`:output path` is the session's, in Ernest (the log's *What Erlang Held, Moved*). Its local half tries the path with an append of nothing on the shell's own node. The append creates a file that is not there, and refuses what is neither a file nor a device (E.17). A named pipe is refused so, since opening one no one reads would hold the session. Where the append succeeds, the local half appends to the path it tried from then on, and to no other.

The screen then holds where output goes, and has the local half append each `Wrote` there instead of drawing it; where an append fails, it draws again (§11.2). An append opens the file each time, about 0.2 ms a line against the live region's 0.08, a cost the same entry weighs.

## The editor

`Ernest.Shell.Editor` is a pure function from the state being edited and a `Terminal.Event` to an `Edit`, which tells the reader what to do. It writes nothing and knows no names: the reader completes and documents, and puts the line back. The state, `Editing`, is abstract (§4.4), so the editor alone keeps the cursor inside the input and a search inside the history. What it last killed outlives the input.

**Lines.** A line is what stands between two line feeds of the input, however many rows it wraps onto, so the editor needs no size of the screen. The column a move between lines keeps is counted in graphemes from the line's start. The screen's column would need the prompt, which only the screen knows (the log's *An Input Edited by Its Lines*).

**The key before.** The state holds what the key before did: a kill, a move between lines with the column it kept, or anything else. A kill reads it to join the kill before it, and a move between lines to keep that column. Every other key forgets it. A resize, which is no key, and the `Escape` and the characters that begin a key pass it on.

**Sequences.** §12.1 delivers a sequence it does not name as `Escape` and its characters. So `Escape` and a key is that key's Meta binding. The editor holds the characters of a sequence begun by `Escape [` or `Escape O` until the one that ends it, and names the key from them:

- `[Z` is `Shift-Tab`;
- `[H`, `OH`, `[1~` and `[7~` are `Home`;
- `[F`, `OF`, `[4~` and `[8~` are `End`;
- `[3~` is `Delete`.

Any other sequence does nothing, one with a modifier among them. The reader keeps its record of the key before while a sequence is begun, so that `Shift-Tab` twice is two presses and not six keys.

**History.** The walk stands at a place, 0 being the input being typed. Each place it leaves keeps the text it was left with, in a map by place. One function answers what a place shows, to a walk and to a search alike: the text being edited, the text kept, or the history's. The kept texts go when an input is entered or abandoned, so the history is never changed. A search shows Readline's search prompt with its match in place of the input.

**Submit.** `Enter` asks whether the input continues: its text and its last line are not blank, and the parser ran out of input, as it does after a last `.` (`ern_shell:needs_more/1`). The parser marks its diagnostic `incomplete`. The front end tries the text as an expression, as declarations and as a statement, since an input that could still become any of them is unfinished (the log's *An Input That Spans Lines*).

**Runs.** The characters of keys that came together, as a terminal that brackets no paste sends a paste (§12.1), go in through `typed` as one text. That takes one slice and one count of the input rather than one a key. `typedChar` answers which keys a run takes: a printable character, with no search running and no key begun with `Escape`.

The run leaves what its keys typed one at a time leave. Put in at once, it would leave another text only before a grapheme that one of its characters joins, such as a combining mark that begins a line. There the editor types it a key at a time.

**Matching.** The bracket a `)`, `]` or `}` closes is found by the compiler's lexer, so that a string, an interpolation, a character or a comment hides what it holds. The reader stands the cursor on it and waits for the next key with an `after` of 500 ms. A key that comes first puts the cursor back and is read, so typing is never held (the log's *The Shell Shows a Bracket's Match*). A closing bracket inside a run, or at its end with the next key already come, shows nothing.

**Cancel.** On `C-c` the reader appends what was typed to the history and calls the screen with `Abandoned`. The call ends the abandoned line, keeps its prompt and is answered as the screen takes it. The reader then sends the session `Interrupted` and starts a fresh line. The keys typed after `C-c` are the reader's too, so one sender's order (§6.4) draws them on the fresh line wherever the session is, inside a `:load` or a `:reload` among the ways.

Once the session has the interrupt, it says the line of the input it kills, or the answer of the command whose evaluator it kills, and at the prompt nothing. What it says comes after the abandoned line's end, which the screen took before it answered. The session draws no prompt for the interrupt: at the prompt the kept one stands, and elsewhere one follows the answer.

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

The names come from the front end, which `Ernest.Shell.Complete` asks itself: every name in reach, read from the compiled interfaces and the session, each with its kind and the line a listing shows. The session's `use`s change what is offered (`used_names/2`):

- A name under a target is offered from the `use`'s last segment and not whole.
- A name whose first segment a `use` hides is not offered.
- Each last segment is offered as its target is, a module or a namespace, listed as the `use` prints.

`:forget` and `:browse` take a last segment whole, as a module `:browse` takes (`browse_names/0`, `session_names/0`).

For the text before a `.`, the front end checks it as an input in `$Fields`, which does not enter the session, and answers the fields its type selects (§3.5). So a chain of selections is the checker's.

A check of the reader's takes the checker's environment over the session's interfaces, which is kept in the reader's own process and goes with the reader (`reader_session/0`). It is made again only where the interfaces changed since the reader's last question, so that a `Tab` adds no interface again. The session's row holds none (*The front end's copy*).

For `:load`, only the one directory of the source root the typed segments name is listed, by the local half, which holds the operator's files, so a large root is never walked. Each entry is named by the compiler's path-shape rule (§11.1).

Matching a word is pure (`Ernest.Shell.Complete.complete`). It answers the word to stand in place of the one typed, and the candidates. The word replaces rather than extends, since an abbreviation is no prefix of what it reaches. The candidates are listed as the rows under the line, which the next key's `ShowInput` takes away.

### Documentation

`Shift-Tab` asks the front end for the page `:doc` shows of the whole name the cursor stands in, with its module's *Since* line added where the page has none of its own. A module the runner loaded is documented as it was loaded, its documentation kept in the code table with its interface chunk, never read from its file again (§11.2 *Commands*; `ern_code:documented/1`). The first press shows a brief read from the parsed page, its first sentence by `Markdown.firstSentence`, and the second press the whole page.

Where the name has no page, the front end answers the call or constructor the input stops inside, in three parts: before the parameter at the cursor, the parameter, and after it. The parser records the innermost call on its diagnostic. The text is tried as an expression, a statement and declarations, so a `let` and a `fn` body find it, and a command's word is cut off before, so a command's argument finds it too.

A function callee is checked as a one-name input in `$Signature`, and its declared type printed with the parameter names its documentation carries (`ern_types:format_call/4`).

Pages are rendered by `libs/markdown`, which the shell is built against, at the width §11.2 *Rendering* gives.

## Commands

`Ernest.Shell.Command.commands` is the one table of commands: each command's name, its action, what it takes and what completes after it, and its help line. `commands_mirror_test`, in `test/ern_shell_tests.erl`, holds it equal to the list of §11.2 *Commands*. The session carries each action out, most through the foreign function of its name.

`Ernest.Shell.Editor.boundKeys` is the one table of the keys the editor binds, which `:keys` lists through `Ernest.Shell.Command.keys`. Each row holds the keys that do the same and their help, and each key the runs of events a terminal sends for it (§12.1). The dispatch does not read the table.

Two of the editor's tests hold the table to `edit` both ways, `every key of the table is bound` and `every key the editor binds is in the table`. Each plays the keys it tries on four states: an empty input, an input of several lines, a kill held after a walk back, and a search under way. A key is bound where it changes one of them, the record of the key before aside, or in a search does more than end it.

The settings are an Ernest value in the session's state, not the front end's.

`:processes` lists what `Process.live()` lists at the prompt, each with its activity and memory beside its site as `Process.status` answers them. A call's callee is named by its site, or by the peer `Process.peer` names. The cycles of calls without limit come after the processes. `Ernest.Shell.Listing` writes both.

`Process.live()` leaves out every load's evaluator, the runtime's own, and the processes every session marks as its own. `ern_rt:own/1` marks the session, its screen and its reader, its local half with that half's reader of lines, and the root of an attached session's chain. `ern_rt:own_input/1` marks the inputs that bound names and the input that asks.

`:faults` reads the session's state, each fault with the time it was met, its report's `time` (Appendix E.21). `:quit` leaves every shell, an attached one detaching its session (the log's *One Word to Leave*).

## Faults

Beside its subscription to faults, `Process.subscribeFaults`'s (§11.2 *Faults*), the session monitors nothing but the reader, the screen and its local half. The screen's end leaves the session nothing to show itself on, so the session faults with the screen's cause, a failure of the shell's own (§11.8). A plain shell's local half is part of it. Its end faults the session too, with the local half's cause where it had one, its standard input's among them. The end of an attached session's local half ends the session as a detach does. An attached session's own fault ends it, and the root of its chain detaches it (*The attached shell*).

The runtime tells no subscriber of a fault of a process marked by `ern_shell:own/1`, which an input's process is not. The session says each report that reaches it and keeps it for `:faults`, but a report of the running input's process, which is the input's answer.

An input's process catches its own fault and answers it as its outcome, so no report of it comes but for a fault a signal brought, which `await` takes as the input's answer. So an input's fault is reported once. An evaluator catches its own likewise.

A spawn site in an input's module is written as §11.2 *Faults* says, under the session's namespace as it prints, the node's key left out (the log's *Sites, Sessions and Their Names*). The emitter is told that it compiles an input, the line offset its diagnostics use and that namespace, its site namespace. It writes a site in a declared function under the namespace, `$Session1.start:2`, as a trace writes a frame. A site in the input's own expression is a call of `ern_shell:input_site/2`, which reads the name recorded for the input, the namespace and the file its diagnostics name, `$Session1.input 3`.

## Startup files

The local half finds the paths in Ernest, on the shell's own node. Its user's comes first, beside the history's file, under the same rule for a `HOME` that is no absolute path. The configuration directory's comes next, which the runner computes (§11.2). The host answers only what it alone knows, the configuration directory's file and whether two paths are one file, by device and node (the log's *The Full Review's Questions, One by One*). Each startup file, the history file and `$HOME/.ernest` are named from the working directory (§11.5).

The local half reads each file with `Fs`, held to no owner and no mode (§11, the log's *The Trust Said Once*), but the configuration directory's. That one it does not run where its mode lets any but its owner write it, as a node refuses such an `ernest.conf` (§11.2, §12.5; `readStartup`). The mode is asked of a regular file alone, a link followed.

The local half takes a file's inputs from its lines by line mode's rule, each carrying its file and the line it begins on. What it has to say of a file it did not run, it gives the session to say after the greeting.

While a startup input runs, the session holds its file and line, which a refusal and a fault's report put before what they say. A command runs as a typed one does. Any other input runs with printing off and its file and line passed to `check`. So a diagnostic names them and quotes the file's lines, which the local half reads again, the file being the operator's.

## Testing

**The modules but `Ernest.Shell`** are tested by their `Test` values (Appendix E.24, §11.2), at the foot of each file, which `make test-shell` runs for every module. Each of the editor's tests plays a list of events onto a fresh line and reads the text and the cursor; the region's read the bytes a redraw writes and where the cursor rests.

**The session** is tested by `test/ern_shell_tests.erl`. A golden test is a file of inputs run in line mode, `test/fixtures/session/basic.in`, against its expected output. A session that drives a program is not one, since where a fault report lands among the inputs depends on when the process faults; that test asserts what must be true of it instead.

**The terminal** is tested through `test/ern_pty.erl`'s harness, the Ernest program `test/fixtures/pty/pty.ern`, which runs the shell under `Os.startTerminal` (Appendix E.23) and sends each key once the screen shows what the step waits for. With `--screen` it renders the writes onto a grid of the terminal's size, since a shell that repaints writes a line many times over, and what is painted is asserted on that grid.

**The attached shell** is tested by `test/ern_nodes_tests.erl`, over the harness's nodes on one machine, its own node listed there without an address. A golden session is typed in line mode at a bare node, `test/fixtures/session/attached.in` against its expected output, as a plain shell's is.

Beside it stand tests of:

- two sessions on one node at once, a reload by one said at the other's prompt and no evaluator left by either;
- two nodes' sessions of one number declaring two names;
- `Terminal.size` at a session on a node with a terminal and on one without;
- a server a detached session left running;
- the functions of a detached session's units called through the processes that hold them;
- a session that faults and is detached;
- an input checked against the code the node runs after a build under it;
- a startup input's diagnostic;
- the files the local half reads and appends for the session and none other;
- a session at a terminal through the pseudo-terminal's harness;
- the end of a node ended or lost in both modes;
- a node lost whose dial would wait;
- an attach refused for each error §11.2 names.

An attach of another build of `ern` is between two releases the test makes from the tree, the second's shell compiled with one function's form changed. An attach of the node's own build makes no arrival there, and a node of a tree whose shell is not built is refused at its start.

The command line's refusals of `--attach` are tested by `src/toolchain/cli/test/ern_cli_tests.erl`. The deployment guide's and the tour's attached sessions are run whole by `test/ern_deployment_tests.erl` and `test/ern_tour_tests.erl`, and the lines the guide quotes of an attached shell's end and of a refusal are held to the shell's. A plain shell runs the attach's path between its session and its local half, so every test above runs it too.
