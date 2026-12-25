# Ernest Report: The Shell

For Ernest 0.17.0.

This file holds the parts of the report's §11.2 from **The shell** to **Signatures**, **Startup and history** and **The attached shell**. The rest of §11 is in [`toolchain.md`](toolchain.md), §11.2's opening and its other parts among it, and so is Appendix I. §0 to §9 and Appendices A, B and F are in [`language.md`](language.md), §10, §12 and Appendices C and H in [`runtime.md`](runtime.md), and Appendices D, E and G in [`library.md`](library.md). The five files are one report. It is normative, but Appendix G is informative apart from its list of libraries, and where a gloss of Appendix F and the section it names differ, the section holds. Where the prose and Appendix A differ, Appendix A holds; where Appendix A is ambiguous, §0 decides.

**Contents**
<!-- contents -->
- [11.2.1 The shell](#1121-the-shell)
- [11.2.2 Inputs](#1122-inputs)
- [11.2.3 Commands](#1123-commands)
- [11.2.4 Printing](#1124-printing)
- [11.2.5 Color](#1125-color)
- [11.2.6 Scope](#1126-scope)
- [11.2.7 Faults](#1127-faults)
- [11.2.8 Loading and reloading](#1128-loading-and-reloading)
- [11.2.9 Editing](#1129-editing)
- [11.2.10 Completion](#11210-completion)
- [11.2.11 Documentation](#11211-documentation)
- [11.2.12 Rendering](#11212-rendering)
- [11.2.13 Signatures](#11213-signatures)
- [11.2.15 Startup and history](#11215-startup-and-history)
- [11.2.16 The attached shell](#11216-the-attached-shell)
<!-- /contents -->

#### 11.2.1 The shell

The shell is the entry point (§8.1), but in an attached shell, where it is a process spawned on the node (**The attached shell**). A file's entry point is spawned beside it, so §8.6 ends the program when the shell ends, not when that entry point returns; `--main` then names the function to spawn. That entry point is a process the session started (§12.1). A file without an entry point, and without `--main`, is loaded and nothing is spawned. `--main` without a file is refused.

The terminal is the shell's, at a terminal and in line mode alike: `Terminal.subscribe`, `Io.readLine` and `Io.read` from any other process fault with `Fault("the shell holds the terminal; run the program with ern run to give it the keyboard")`, and the terminal's interrupt reaches the shell as a key rather than ending the program (§8.6). A deadlock is not detected while a shell holds the terminal.

The shell ends by `:quit`, by `C-d`, or at the end of its input. Before it ends it writes every fault reported to it until then; a process that still runs ends with the program (§8.6), which is no fault. In line mode what programs write to standard output and to standard error, and what the shell says, goes to standard output in the order written, as all of it goes to the screen at a terminal; a fault reported while the shell waits for a line is written before the next prompt.

#### 11.2.2 Inputs

The shell's prompt is `> `, and each line of an input after its first stands under `... `. An input is taken without the whitespace at its ends (Appendix E.5). Each input is checked, compiled as a module of its own, and run in a process of its own. An input whose first token is `use` is read as an expression in two cases: that token ends the input, or the token after it can continue an expression that begins with a name, as in `use` and `use.size`. Any other such input is read as a `use` (§2.4). Where the token after the `use` is `=` or `!`, the input is refused with the help that token has after a name (§11.5).

An input may declare what a module may, and every declaration it makes is the session's, so `export` at the prompt adds nothing, and an `abstract type` there needs none. What it declares is named as the session's in its form whatever input declares it (Appendix H), and a type declared again with its hash unchanged is the type it was, abstract or not and deriving `equality` or not as the later declaration writes it. An `abstract type` keeps its constructors to the input that declares it (§4.4).

A `use` at the prompt is the session's (§4.2): its last segment names its target in the declarations of its own input and in every later input. An input that begins with a `use` holds `use`s and then declarations, none of them a `let`, and no expression. A `use` of that last segment in a later input replaces the earlier `use`, as a later declaration of a name replaces the earlier (**Scope**).

A `let` at the prompt is typed as a `let` in a block is (§4.6), not as a top-level `let`, and stands alone in its input. It binds no constant (§4.6), whatever its initializer. Its pattern binds each name it contains, as in a block, and `let _ = e` runs `e` and binds nothing. A name it binds is a binding of the session's node, read where the code that names it runs: a function that names it runs on no peer (§8.7), whereas a block's local that a lambda captures crosses with it (§3.11).

A `let` with `<-`, `let p <- e`, takes `e` apart as in a block (§5.5), the session standing for the block's rest: on `Right(v)` or `Some(v)` its pattern binds `v`; on `Left(err)` or `None` its pattern binds nothing, and the input shows that value and its type and binds it to `it`, at the `Either` or `Option` type, as an expression's value is shown and bound.

An effect variable left in the type an input gives a name, `it` among them, is closed as §4.6 closes the type of a top-level `let` that is not generalized: one that stands in no value position and is not process-only is none where it stands as a function type's effect, and `Never` where it stands as a type argument. With `fn twice(f) = #(f, f)`, `let p = twice(fn(x : Int) = x)` gives `p` the type `#((Int) -> Int, (Int) -> Int)`.

An input that binds a name whose type the input itself does not settle is refused at the whole binding, with a help line naming an annotation that settles it or a `fn` declaration. Where the input binds one name to an address, the help names the binding's annotation, `let p : Address(T) = ...`, and, where the binding's right side is a spawn, the mailbox type the spawned function may declare instead, `receiving T`. An expression's value is bound to `it`, except where the input does not settle its type, which leaves `it` as it was, and the shell says so beneath what it printed, `` `it` is unchanged: this input did not determine the type of its value ``.

The session counts what is entered at the prompt, an input or a command, from 1, and a diagnostic names a typed input as the file `input 3`, its count after the word. Bindings survive a fault or an interruption in an input. The session keeps an input's code while the session runs where the input declares, or builds a function value, which may be held anywhere; one that does neither is let go once its answer is in, an expression's once a later expression binds `it` and no input the session keeps reads it. The unit of an input that the interrupt or the host ends (§6.9) is let go at the next answer.

The process of an input that binds a name lives while a name it bound is in scope, and ends when the session lets the last of them go, by `:forget` or by a later input that binds or declares the name (**Scope**), or when the session ends; an expression's process ends as it answers.

A listener, a socket, a running program, an open file or a table that an input opens, or a process it starts to end with the input's own, is owned by the input's process (Appendix D, E.17, E.18, E.21, E.23), and ends with it, but for a socket or a running program given to a process that lives on. Where a later input or `:forget` ends the process, the session says each it owned, by its site and every name the input bound: `Tcp.listen ended with l`, and `Tcp.listen ended with a, b` for an input that bound `a` and `b`.

An input that faults answers with `fault: ` and the cause, its trace beneath as `ern run` writes a fault's (Appendix E.21), and one the interrupt ends with `Killed`, followed, where its process waited, by its waiting frame where the stack shows one (Appendix E.21) and, where it waited in a call, by `on` and the callee's spawn site, as a deadlock's line writes them (§12.4):

- `Killed, waiting in Deadlock.awaitDone:51`;
- `Killed, waiting in Stuck.ask:12 on Stuck.start:9`;
- `Killed, waiting on Stuck.start:9`.

An input that a full table of processes leaves no room to compile, to run or to bind answers `fault: error:system_limit` with no trace, and binds nothing (§7.4, §12.5).

An input entered while another runs waits, and runs after it, in the order entered; the interrupt ends the running input alone. `C-d` on an empty input and the end of input, entered while an input runs, wait as an input typed meanwhile does.

#### 11.2.3 Commands

A command begins with `:` and is not an Ernest function. A command that takes nothing refuses an argument. A command is one line: `Enter` runs it whatever its argument, and one given a second line, by `M-Enter` or a paste, is refused. A command is edited and kept in the history as an input is (**Editing**, **Startup and history**). `:type` refuses an expression the parser cannot finish with the parser's error. A command is selected by its name or by a prefix of its name that begins no other command's name; a prefix that begins more than one is refused with the names it begins. A refusal writes what was typed as a fault's cause is written, `no command :help\tme; :help lists them`. The commands, in the alphabetical order the shell's help lists them:

- `:bindings` lists what the session declares and its `use`s, each as **Printing** prints it.
- `:browse Module` lists the exports of `Module` with their types, in the session's names, a type or an alias as its page's code block writes it (§11.4), but for its own name, which is the session's, `type Counter.Msg = Inc | Get(reply : Reply(Int))`, a function as its page's code block writes it, each parameter's name beside its type, and after the functions the members in their page's order (§11.4), each by the first line of its code block, each run of members whose operands have one type under a line naming that type, `List(a)`, `Geo.Vec(Int)`. The types and aliases stand first, as one run in the order of their names by code point, and the functions after them in the order of theirs.

  `:browse Prelude` lists the prelude's types and values, and `:browse Address` the prelude's functions under `Address` (§9). `:browse Net`, where `Net` is no module's namespace and modules in scope stand under it at any depth, lists those modules, each by its name in the session, a name a line in the order of the names by code point. `:browse` alone lists the modules in scope, a name a line in the order of the names by code point, each by its whole name. The modules in scope are the standard library's, the loaded ones, `Prelude` and `Address`. A module that a `use` of the session hides (§4.2) is left out.
- `:doc Name` shows the documentation of `Name` as the node loaded its module, whatever its file holds since; `:doc Prelude` shows the prelude's page, and `:doc Prelude.name` the prelude's `name` past one the session declares.
- `:faults` lists the faults reported since the session began, the last hundred of them, each by its line alone, without its trace, after the moment the fault arose, its report's `time` (Appendix E.21), written as a stamped line of `ern run`'s writes a time.
- `:forget name` forgets what the session holds under a name: what it declared, and its `use` that ends in the name. `:forget *` forgets every declaration and every `use` of the session. A name under which the session holds nothing is refused, `the session holds nothing under the name Box`.
- `:help` lists the commands, each with a line of help, and names the manual page.
- `:keys` lists the keys the shell binds at a terminal, those that do the same on one line, each line with its help.
- `:load Module` loads a module, as **Loading and reloading** below says.
- `:output path` appends what programs write, as the live region would show it, to the terminal, another device or the file that `path` names. A path that names none of these is refused, as one that names a named pipe is. `:output -` sends what programs write back to the live region at a terminal, and to standard output in line mode. `:output` alone says where it goes. The shell writes `path` as typed, in the job's own escape (§11). Where a write there fails, what programs write goes back likewise, and the shell says why.
- `:processes` lists the live processes by spawn site, with each one's activity and memory beside its site as `Process.status` answers them (Appendix E.21), `running`, `receiving`, `calling` or `suspended` and, after a comma, the bytes, `Counter.serve receiving, 3120 bytes`: those `Process.live()` at the prompt lists, the processes the session's inputs and loads started and, in an attached shell, the node's (**The attached shell**), and no session's own process. One site's processes stand in the order of their activity's word, `calling`, `receiving`, `running` and then `suspended`, and then of their memory, the least first; two that tie stand in an unspecified order.

  After `calling` stands the callee: its spawn site where it has a status, and otherwise `a process of the peer` and the name `Process.peer` gives it; a callee that is `None`, or has neither a status nor a peer, is not written. Then come `without limit` where the wait is not limited, and `for` with the whole seconds from the wait's beginning to the moment the listing read its last process: `Stuck.main:14 calling Stuck.main:15 without limit for 41 s, 2848 bytes`.

  After the processes a line follows for each cycle of calls without limit whose calls all began before the listing read its first process, each call's callee the next call's process and the last's the first's: `a cycle of calls without limit for 41 s: Stuck.main:14, Stuck.main:15`. It names the cycle's processes by their sites, in the calls' order from the process listed first, after the age of the cycle's youngest call, as its line gives it. The lines are in the order of the processes they begin with.
- `:quit` leaves the shell, as `C-d` on an empty input does; an attached shell's node runs on (**The attached shell**).
- `:reload` compiles again the loaded modules `ern build` would recompile, as **Loading and reloading** below says.
- `:set depth n`, `:set length n`, `:set rows n`, and `:set timing on` or `off` set the depth and the length a value is printed to, the rows that show what programs write, and timing; `:set` alone shows them.
- `:type e` shows the type of the expression `e`, which is not run, and refuses a `let`, a declaration and a `use`. Of one of §3.11's five primitives it prints `a primitive: called where it is named` on a second line, and of `Code.running` that `a` is the name of a top-level `fn` and `m` its mailbox type.

#### 11.2.4 Printing

An expression's value is printed with its type (§11.5), the value as `Io.show` writes it (Appendix E.1), except a value of type `Unit`, which prints nothing. An input that is one name, `Io.readLine`, has its type printed under its declaration's own variable names. A declaration is printed with its name and type, a type declaration with its keyword and its name, and an alias with `type alias` and its name. A `use` is printed as `use` and its target. In four places the shell writes a name as an input would write it, in its shortest form that resolves at the prompt under the session's `use`s (§4.2). The places are a type, the lines of `:browse` given a name, `:doc`'s heading and declaration, and the call's brief (**Signatures**). A doc block's text stays as written.

A value is printed to a depth and a length, 10 and 100 at start, and what they leave out prints as `...`; `:set depth n` and `:set length n` change them, and 0 sets no limit. A value of a foreign type is cut by the host instead: it is written as `~0tP` of the host's `io_lib:format/2` writes it at the depth `length`, and whole where `length` is 0. With timing on, a result is followed by the time its run took.

The live region is the rows at the foot of the screen that the shell draws again: what programs have written, the input under it, and under that what `Tab` and `Shift-Tab` show. It is drawn again when the terminal's size changes. What a program writes to standard output and standard error is shown there in as many rows as `:set rows` gives it, five at start and none at 0. A byte that is not UTF-8 is shown as U+FFFD, and the writes are read as `String.fromUtf8Piece` reads a stream (Appendix E.5): the bytes of a character a write ends inside wait for the next write to either stream, and go with the session where none comes. What the shell itself says is written above the region and scrolls with the terminal, except what `Tab` and `Shift-Tab` show.

#### 11.2.5 Color

At a terminal, and where the environment's `NO_COLOR` is unset or empty, the shell colors what it says:

- a fault report, a diagnostic's first line, and every refusal of a command in red, what the shell answers being plain;
- the type after a printed value dimmed;
- a name bold in a completion listing and a `Shift-Tab` brief;
- the parameter a signature marks in cyan;
- in documentation a heading and strong emphasis bold, emphasis in italics, and a code span in cyan.

A color takes no column. Elsewhere, and in `ern build`'s diagnostics, nothing is colored.

#### 11.2.6 Scope

The session's declarations are a scope. An unqualified name is looked up first among the names bound around it, then in the input's own declarations, then in the session's, then in the prelude (§4.2). The session's namespace stands directly under the root and holds no module, so a qualified name in an input resolves at the root (§4.2). The first segment of a qualified name is looked up first among the last segments of the session's `use`s wherever the shell reads a name, in an input, a command's argument or a completion. `:load` alone takes a module's namespace whole.

A `use` of the session's hides as a module's `use` does (§4.2). The help of a name unknown under its target names `:forget`: ``help: Box here is Libsodium.Box, which the session's `use` names; :forget Box reaches the root's Box``. Under an input's own `use` the help is a module's, with `input` for `module`, ``help: Box here is Libsodium.Box, which this input's `use` names; drop the `use` to reach the root's Box``. Where the `:load` that would put the name in scope is answered (**Loading and reloading**), it stands in place of either help.

A type the session declares prints unqualified, except one a later declaration of its name has shadowed, which prints under the input that declared it: `$Input2.T` for the `T` of the second input entered at the prompt, and `$Startup2.T` for that of the second input checked from the startup files, which the session's count leaves out. A later input may declare a member of a type the session declares, `fn Coin.+` after `type Coin`, and the member is the session's; it belongs to the latest declaration of the type's name, and a type declared again starts with no members.

An alias the session declares again stands for its new body in later inputs, and what earlier inputs declared keeps the types it had. A type that a later input declares again leaves an alias naming the one it named.

#### 11.2.7 Faults

The shell prints a line for each process that faults while the session runs, as `ern run` does and in place of its report, but for a process spawned by a peer the configuration no longer lists, whose line names no spawner (Appendix E.21). In an attached shell the node's own report stands, and every session attached says the line too. An input's own fault is said at its prompt as its answer (**Inputs**) and nowhere else, but one that stood as its process ended (§6.3), which is said as any process's is, as the input's process ends. A process that returns with no fault standing, that is killed, or that ends with the program is not reported, nor is one of the session's own processes, an input's aside, whose fault is §11.8's. The shell learns of the faults as a subscriber of `Process.subscribeFaults` (Appendix E.21).

A spawn site in the session carries the session's namespace (Appendix H) wherever a site is written, a fault's line, a `Down`, `Process.status` and `:processes` among them (§6.9, Appendix E.21), in a plain shell as in an attached one: in a function an input declares, the namespace and that function's name, `$Session1.start:2`, and in an input's own expression the namespace and the file its diagnostics name, `$Session1.input 3:1`. The line is counted as its diagnostics count it, within a typed input and within the file for an input of a startup file. A fault's cause writes a type an input declares under the namespace too, `does not match $Session1.R` (§12.3).

#### 11.2.8 Loading and reloading

`:load` takes a module by its namespace. Any other text is refused, `counter.ern is not a module name: each segment of one is words beginning with a capital letter, as in Http.Parser or OrderedSet`. The refusal has the help `` `:load Counter` loads counter.ern`` where a module's source stands at the text read as a file's name or as its path under the source root, with `.ern` or without, or as a module's name with `.ern`.

It compiles the module's source under the source root, a named package's namespace aside (§11.9), or, where there is none, loads its compiled form, found under the source root first and then on the load path (§4.2). Where a compiled form of the module stands beside its source or on the load path, compiled from that source, whose digest it records, by this build of `ern`, against the interfaces the session holds, and calling no module the session holds at a unit other than its own, a reload's version among them, `:load` takes it and compiles nothing. Candidates are tried under the source root first and then in the load path's order, and the first that qualifies is taken.

A compiled form of a module without a source is refused as `ern run` refuses one: one another build of `ern` wrote (§11.2), one compiled against another interface of a module it depends on, or of the standard library, than the session holds, and a file at a module's path that holds another module; and nothing is loaded. Each module it depends on that the session has not loaded is loaded the same way, and a module is compiled against the modules the session has loaded.

`:load` answers with a line for the module it names and for each module it took whose source the source root holds, a module after those it depends on. A source it compiled is `Greet, compiled from greet.ern`, and a compiled form it took is `Greet, from greet.erc`, the file named from the working directory as §11.5 names one. No other module it took has a line.

A module that fails does not stop the others: every module the load takes is compiled or placed but one that depends on a module that failed or was itself so left, every failure is reported once, and nothing is loaded. A module so left, a source or a compiled form, is reported in a line of its own, as `ern build` reports one (§11.1), `Main is not loaded, since it names Util, which failed`, or `which is not loaded` where `Util` was itself left.

A compiled form fails where it is refused, and where a module it depends on is found nowhere, a refusal that names the form's module and the source root, written as §11.5 writes a path: `no module Util, which Main names, under the source root . or on the load path`. A module `:load` names that is found nowhere is refused so, with no module that depends on it: `no module Util under the source root . or on the load path`. Where the name's first segment is the last of a session's `use`, and the name with that `use`'s target in its place names a module the load would find, the refusal ends with it: `no module Box.Sub under the source root . or on the load path; :load takes a name whole, :load Libsodium.Box.Sub`.

A module that §11.1 refuses at the namespace of a library's module is refused before any module is compiled, a compiled form with the sources, and so is a file it refuses for a taken segment of its namespace (§4.2). Each such refusal is reported, and the load answers nothing else.

`:load` evaluates the top-level bindings of each module it loads, as §8.5 orders them, in an evaluator, as `Code.load` evaluates a module's (Appendix E.28): a process of the runtime's own, which ends once every binding has its value, or lives on past the session (**The attached shell**) owning what a binding opened, as the entry process lives through a program under `ern run` (§8.5, Appendix E.18).

A binding that faults is reported with its cause, its trace beneath the refusal's line as `ern run` writes a fault's (Appendix E.21), and one whose evaluator is killed as it runs by its site and `was killed`, `K.x:3 was killed`, the evaluator's site being the binding it evaluates (Appendix E.28); nothing is loaded. The interrupt kills the evaluator that runs, in a `:load` or a `:reload`. One that comes before any binding is evaluated kills the evaluator of the first, at that binding. One that kills no evaluator, in a load or a reload that evaluates no binding among them, ends nothing and is dropped.

Every process the load's evaluation started, directly or through one it started, is killed (§6.9), and the refusal names each by its spawn site. A process the kill takes does not fault for a callee the kill took. A process running before the load runs on, one the evaluation spawned on a peer runs on there, as at the program's end (§8.6), and every binding the load evaluated is without a value again, in a unit the node held before the load as in one the load brought. A process that reads such a binding faults with `Fault("the binding has no value, since its load did not finish")`, one a peer spawned here after its check found the binding with its value among them (§8.7).

A unit the refused load brought is held by the node, out of scope, for the node's life (§11.2's **What a node holds**): its definitions stay in the node's code table, and a peer that names one by its identity finds it there where no other unit holds it, as it finds one of a unit the session never evaluated. The same module loaded again, unchanged, makes no unit, refused or not.

The module is then in scope by its qualified name. A module the session has loaded already is refused by `:load`, a module of the standard library among them, `Io is the standard library's, in scope from the start`.

A qualified name an input writes that names nothing in scope, a `use`'s target among them, and a name given to `:browse` or `:doc` that names nothing, is answered with the `:load` that would put it in scope, `:load Greet puts it in scope`, where the longest module under the source root or on the load path that the name names, or whose name begins it, is one the session has not loaded. Where `:load` would refuse that module as §11.1 refuses one, the answer is the refusal: `ansi.ern: Ansi hides the library Ansi, which the library Markdown names; give ansi another name`.

For an input the answer is its diagnostic's help line (§11.5); for a command it follows the refusal. Where the module's last `:load` was refused, the answer names the refusal instead, `:load Greet was refused: Greet.limit:1 faulted: division by zero; nothing was loaded`. A `use` whose target is no module in scope, and under which no module in scope stands, is refused as `:browse` refuses that name, `no module Greet is in scope`.

`:reload` compiles again a loaded module where `ern build` would recompile it (§11.1), and fails one whose source it cannot read as `:load` fails it, `greet.ern: permission denied`. A declaration of the session's in scope whose forms reference a definition the reload changes is compiled again the same way, as a new version of its input, against the modules at their new versions and the session's names and `use`s as they stood at that input; the prompt uses the new version from then on. So is an alias of the session whose expansion names such a definition (§3.12), and a declaration of the session's, an alias among them, that names an alias whose body the reload changes or that the reload compiles again. A type the reload compiles again stays abstract or not, and deriving `equality` or not, as the session last declared it (**Inputs**).

A declaration compiled again that no longer compiles is reported with its diagnostic, which names its input, and is gone from scope, said as a type the new version lacks is, and the reload goes on. It compiles all of them before it loads any; where one fails, none is loaded and the session is as it was.

`:reload` answers with a line for each module it compiled again, `Counter, compiled again`. A module it loads for the first time has the line `:load` gives it, or none. A module that fails, and one that depends on a module that failed, is reported as `:load` reports it.

A module the session compiled from its source, or one of the program the shell was started over, whose source the source root no longer holds is named by `:reload`; a library's, loaded from its compiled form, is not.

A loaded module's source is the file at its namespace under the source root. Where one appears there for a module the session loaded from its compiled form under a later root, a library's of the toolchain's own among them, it is that module's source from then on. `:reload` compiles it where it is not the source the loaded form records, and the module then hides the later root's (§4.2), as `:load` in a new session finds it; a module §11.1 refuses is refused. A file at a taken namespace (§4.2), or at a named package's namespace or under it (§11.9), is no module's source, and `:reload` passes it over.

A loaded module that depends on what a reload changes, and has no source under the source root to be compiled again from, refuses the reload: `X names what the reload changes, and the source root holds no source of it`, and nothing is reloaded.

A module reloaded has two versions in the session, each its own by its hashes (§8.7): what a reload brings becomes a unit of its own, and nothing a load or a reload gave the session is unloaded while it runs. A process still running the previous version keeps it, as §6.10 requires, and so does a binding that holds a function of it.

Where the session holds a definition in two versions, a peer that names it by its identity (§8.7) finds it in the latest version whose bindings, as its code reads them, have their values, as the session does. A function runs for a peer only where each binding its reach names has its value in the unit its code reads it from, so a unit the session never evaluated, its build's, runs one only where its reach reads no binding there.

A type in the session is its hash, so a binding made before a reload keeps the type it was checked under. A type of a reloaded module whose hash the reload changes, or which the new version does not declare, is the previous version's wherever the session held it before the reload. A previous version's type whose hash a later reload declares again is that version's no longer, but the current version's wherever the session held it.

A module's versions are counted from its first load, and a previous version's type prints with the version's number after the module's name: `Counter$1.Msg` is the `Msg` of the first version of `Counter`; a type several versions hold, by one hash, takes the number of the last of them. A site of a reload's version, a spawn's, a faulting binding's or a killed one's, carries the number too, `Counter$2.service:5`, the version's number, whatever unit holds it; a program's sites never change, and a declaration of the session's keeps its site, which names its session and no module (**Faults**). The reload names each binding of the session whose type names such a type, `Counter.Msg changed: the binding c is of its previous version, Counter$1.Msg`, and `went` for a type the new version does not declare.

A message of a type's new version sent to an address of the previous one, or the reverse, is a type error. A diagnostic that names a previous version's type says so in its help: `Counter$1.Msg is of a previous version of Counter, which a reload replaced`. A process of the previous version runs on until it ends or is killed, reachable through the addresses of its version alone, and a service it holds is offered again only once it has ended.

A reloaded module's top-level bindings are evaluated again, as `:load` evaluates them, in a fresh process at `Never` while the session waits. One that faults is reported with its cause, its trace beneath as `:load` writes it, and one whose evaluator is killed by its site and `was killed`. Such a binding and the bindings after it keep the values the previous version gave them, each binding whose hash the reload did not change, and a process its evaluation spawned before the fault or the kill runs on, as §6.9 says of any process. What its evaluator owned, a listener, a socket, a started program, an open file or a proxy, ends with the evaluator (Appendix E.17, E.18, E.23, G.7).

A binding among them whose hash the reload changed, or which the previous version did not have, is then without a value, and a use of it faults as a use of one a refused load left does (above); a constant (§4.6) has it, being compiled to its value (§11.1).

A module a reload loads for the first time is loaded as `:load` loads it; where a binding of it faults or its evaluator is killed, or either before it leaves one unevaluated, nothing is reloaded, and the reload is undone as a refused `:load` is (above).

A service binding (§6.5) evaluated again starts a service of the new version.

#### 11.2.9 Editing

At a terminal a line of the input wider than the screen wraps onto the rows below it. Of an input taller than the screen the shell draws the rows the screen has room for, the cursor's row among them. A control character of the input other than a tab and a line feed, a bidirectional control and a line or a paragraph separator are each drawn as a diagnostic's source draws it (§11.5), DEL as `␡`; the input holds the character itself. In the live region a tab is drawn as the spaces to the next tab stop, a stop every eight columns from the start of the row: in the input, in what programs have written, and in what `Tab` and `Shift-Tab` show. A line written above the region, and what `:output` appends, keeps its tabs.

`C-x` is the key `x` pressed with Control, and `M-x` the key `x` pressed after `Escape` or, where the terminal sends an `Escape` for it, with Alt. A control key does nothing where it sends no character of a key this section names (§12.1).

`Enter` runs the input where the parser can finish it, and takes another line where it cannot. An input the parser cannot finish is one that ends where the grammar expects more, an unfinished raw string or block comment among them. `M-Enter` takes another line whatever the parser says. `Enter` runs what there is in one case more: the last of the input's lines is blank. An input that opens with `=`, as the line after a `type T` that Enter ran, is refused with the help ``an input ends with its line; write the `=` at the end of the line before it``, at a terminal, in line mode and in a startup file.

A line is taken at the cursor, and what stands after the cursor on its line goes to the new one. At a terminal the first input of the session to hold a second line, typed, pasted or recalled, is preceded by the line `Enter runs a finished input, M-Enter adds a line.` A paste goes into the input at the cursor, its line feeds adding lines and running nothing. What a terminal that brackets no paste sends is typed (§12.1).

The input is edited with these of GNU Readline's Emacs keys:

- `C-a` and `C-e` move to the start and the end of the cursor's line, and `C-b`, `C-f`, `M-b`, `M-f`, and the left and right arrows by a character or a word;
- `Backspace`, `C-h`, and `C-d` delete a character;
- `C-k` kills to the end of the cursor's line, and at a line's end its line feed, `C-u` kills back to the line's start, and `C-w`, `M-d`, and `M-Backspace` kill a word;
- `C-y` puts back what the last kill took;
- `C-p`, `C-n`, the up and down arrows, `M-<`, and `M->` move between the input's lines and walk the history (below);
- `C-r` and `C-s` search the history, and `C-g` leaves a search for the input it began from;
- `C-l` clears the screen and draws the live region at its top.

`Home`, `End` and `Delete` do as `C-a`, `C-e` and `C-d`, but `Delete` on an empty input does nothing, where `C-d` leaves the shell (**Commands**). A key the terminal sends as an escape sequence, other than those named here and `Shift-Tab`, does nothing either, the function keys among them. Kills made one after another are one kill. A character is a grapheme (Appendix E.5), and a line feed is a character: a key that moves, deletes or kills by a character or a word passes a line's end, and `C-u` at a line's start kills nothing. A word is a run of letters and digits for the `M-` keys, and of anything but a space, a tab or a line feed for `C-w`, as in Readline.

The up arrow and `C-p` move the cursor to the line above, and from the input's first line walk the history back; the down arrow and `C-n` move it to the line below, and from its last line walk the history forward. `M-<` walks to the history's first input and `M->` to the input being typed, from any line. At an end of the history a walk goes nowhere. A walk keeps each input as it was left, changed or not, the one being typed among them, until an input is entered or abandoned.

At a terminal `C-c` abandons the input being typed: it stays above the live region as it was typed, with its prompt, and what is typed after it is the next input. Where an input runs then, the same `C-c` ends that input too (**Inputs**), and a line typed while an input runs is drawn with no prompt.

Moved to another line, the cursor keeps its column, counted in characters from the line's start, and stands at the end of a line shorter than that. The column is remembered from one such move to the next, and forgotten at a walk and at any other key. An input a walk back recalls shows with the cursor at the end of its first line, and one a walk forward recalls at the end of its last.

`C-r` and `C-s` begin a search of the history, backward and forward. Each character typed joins the search's text, and the shell shows the nearest input that holds the text, the cursor at the text's start in it. `C-r` and `C-s` in a search go to the next such input backward and forward. `Backspace` takes the text's last character, and the search begins again from the input it began from. Before the input the search shows its direction and its text, ``(reverse-i-search)`two': print two``, `i-search` for a search forward, and `failed` before the direction where no input holds the text, the input last found staying. `C-g` puts the cursor back where it stood when the search began. Any key but these and `C-g` ends the search at the input shown and does there what it does, so `Enter` runs it.

A `)`, `]` or `}` typed into the input shows the bracket it closes, the `(` of a `(` or a `#(`, a `[` or a `{`: the cursor stands on it for half a second, or until the next key, and then returns. A bracket that closes another kind, or none, and one in a string, an interpolation, a character literal or a comment, moves nothing, and so does one pasted.

When input or output is not a terminal, the shell is in *line mode*: it reads lines and does not edit them. An input the parser cannot finish takes the next line, as at a terminal, and a blank line or the end of input runs what there is.

#### 11.2.10 Completion

At a terminal `Tab` completes the name before the cursor a segment at a time: what is typed before the last `.` names a namespace, and the last segment reaches the names directly in it, a namespace completing with its dot; a member (§4.5) completes nowhere, and `:type` on its name refuses it as an expression does. Where what is typed before the last `.` is a name the session binds or a module exports, or a selection from one, the last segment reaches the fields its type selects (§3.5), and so along a chain: `it.co` reaches `it.count`. After the `.` of a path in a record update (§5.6), the last segment reaches the fields of the type the path has reached, none where the path may not reach it. A name the unfinished input binds, a parameter or a local `let`, is not completed there.

A segment matches by its prefix or by the starts of its words, `L.fM` reaching `List.filterMap`, and its first letter as typed (§2.3). A namespace is offered only where it holds a name that may stand there. The names come from what may stand there: a type or an alias where a type stands, a constructor in a pattern, a field inside a named constructor, a command at an input's start, and a value, constructor, or module anywhere else.

After a command, what completes is what the command takes:

- what `:browse` alone lists, and the last segments of the session's `use`s, for `:browse`;
- a module whose source is under the source root, or a directory there whose name §11.1's path shape makes a namespace, offered whether or not it holds a module, for `:load`;
- any name for `:doc`;
- a name the session declares, or the last segment of one of its `use`s, for `:forget`;
- a setting for `:set` and, after `timing`, `on` or `off`;
- an expression for `:type`.

Nothing completes after another command.

What the candidates reached by prefix share is completed, and never less than was typed. Where the candidates are reached by the starts of their words alone, the namespace they are all in is completed and the last segment is kept as typed: `L.fM` gives `List.fM`. A lone candidate is completed as far as it goes: a module with the dot after it, and a command or a setting that takes a value with a space after it.

A lone candidate is listed whenever `Tab` reaches it, a name with its type, a type with its keyword, `type Shape`, an alias with `type alias`, and a command or a setting with its help line. Several candidates are listed by a second `Tab`, and by a `Tab` that adds nothing to the line. They are listed alphabetically, those reached by prefix before those reached by the starts of their words.

Where nothing is typed, the candidates are the names the session declares, the last segments of its `use`s, the modules in scope, and the prelude's names other than its constructors; every other name is reached by typing its first letters. `Tab` with only spaces before the cursor on its line indents four spaces. Elsewhere, with nothing before the cursor to complete, it lists what may stand there, after a command as anywhere.

#### 11.2.11 Documentation

`Shift-Tab` on a name, the whole name the cursor stands in, shows the first line of its documentation's code block, its first section's where it has two, its first sentence (§11.4), and the version it appeared in as its page's *Since* line writes it, and its documentation (§11.4) when pressed again.

A name's documentation is its declaration's section of §11.4's page, headed by the name as the session writes it, a member's by its form (§11.4), and showing its declaration in the session's names, a function's as the page shows it. A constructor's documentation is its type's. A module's is the head of its page: the title, the version, and the module's doc block. A name that is both a type or an alias and a module has both, the type's or the alias's section first. A member's name, `Int.+` or `Main.Stack.compare`, has the member's section, after the section of the value of that name where the module of the type's name exports one. A namespace that is neither lists what it holds, each name with its type. A name bound by a `let` at the prompt has its name and type alone. `:doc` shows the same documentation.

#### 11.2.12 Rendering

The shell shows documentation rendered for the terminal rather than as the CommonMark §11.4 writes. A heading is shown as its text, a code block without its fences, a list item behind a bullet or its number, a block quote behind a bar, a table as its rows in columns under its headings, and a link as its text with its URL after it. Emphasis, strong emphasis, and a code span are shown in the terminal's styles where the shell colors, and as written where it does not. What the shell does not render, raw HTML among it, is shown as written. Prose wraps at the screen's width, 80 columns where there is no terminal.

#### 11.2.13 Signatures

Inside a call, where no name at the cursor is documented, it shows the callee's signature with its parameters as declared, each named as §11.4 names it, and the one at the cursor marked, in cyan where the shell colors and between asterisks where it does not; inside a constructor, its fields, the one whose value is at the cursor marked. The call is found wherever the input stands, in a `let`, a declaration, or a command's argument. A callee that is not a function has no signature, and nothing is shown.

What `Tab` and `Shift-Tab` show stands in the region under the input, and the next key takes it away. A line wider than the screen wraps. What is shown takes rows from an input that leaves it too few, and leaves the input at least half the rows under what programs have written; the input is then drawn as one taller than the screen is (**Editing**). The lines the screen has no room for are counted on its last row: `and 7 more`.

#### 11.2.15 Startup and history

At start the shell says `Ernest v, session n. :help for help.`, `v` the shell's version text (§11.7) and `n` the session's number on its node (**The attached shell**); an attached shell whose node runs another release of `ern` says `Ernest v, session n on ern w. :help for help.`, `w` the node's version text. Keys and a paste that arrive before the first prompt are kept, but the interrupt, and are read after it as if typed there.

A shell given a file says once, at start, each module of its program whose source `:reload` would find changed (**Loading and reloading**), a line each, and compiles nothing: `greet.erc was compiled from greet.ern, which has changed since; :reload compiles it again`. The entry point runs from the compiled form given. Of a module whose source is no longer there it says nothing.

After the file's entry point is spawned, the shell runs the inputs in `$HOME/.ernest/startup`, and then, where `--config-dir` names the configuration directory, those in its `startup`, neither file required. A file's inputs are taken from its lines as line mode takes them. A file both paths name is run once. Such an input is checked and run as a typed one, a command among them, and its value is not printed; one that fails is reported with the file and the line it came from, and the session goes on. The interrupt ends a running startup input as it ends a typed one.

A startup file that is not UTF-8 is reported and not run, `/home/ada/.ernest/startup is not UTF-8, and is not run`. So is one the shell cannot read, with the host's reason, `/home/ada/.ernest/startup could not be read: permission denied`, and one that is no regular file, `/home/ada/.ernest/startup is no regular file`. A configuration directory's `startup` whose mode lets any but its owner write it is reported and not run, `n/startup may be written by others than its owner, and is not run; chmod go-w n/startup`.

The shell makes `$HOME/.ernest` its owner's alone to read, write and enter as it starts, where it is there. A session at a terminal makes the directory where it is not there, its owner's alone, before it reads the history file, and makes its missing parents as `Fs.makeDir` makes them (Appendix E.17). A link at `$HOME/.ernest` is followed. The directory `--config-dir` names keeps its mode.

The inputs of a session at a terminal are kept in `$HOME/.ernest/history`, one input a line, a newline in an input written `\n` and a backslash `\\`. Each is appended as it is entered; a blank input and one equal to the input before it are not. A line `C-c` abandons is appended as an entered input is and runs nothing. The last thousand are kept, in the session as in the file, and the file is trimmed to them at start. A session in line mode neither reads the file nor writes it.

A history file that cannot be read at start is reported once, with the host's reason, `the history is not kept, since /home/ada/.ernest/history could not be read: permission denied`, and the session goes on without one. So is one that cannot be written, at start where it is trimmed or as an input is appended, `the history is not kept, since /home/ada/.ernest/history could not be written: no space left on device`. So is one that at start is a link, `the history is not kept, since /home/ada/.ernest/history is a link`, one that is then anything else but a regular file, `the history is not kept, since /home/ada/.ernest/history is no regular file`, and one that is then not UTF-8, `the history is not kept, since /home/ada/.ernest/history is not UTF-8`. A file so reported is not written, and one that is a link or no regular file is not read.

Where the host refuses to make `$HOME/.ernest` or to set its mode, a session at a terminal neither reads nor writes the history file, and says so once, at start, with the host's reason: `the history is not kept, since /home/ada/.ernest could not be made its owner's alone: permission denied`. Where `$HOME/.ernest` is anything but a directory, it says `the history is not kept, since /home/ada/.ernest is no directory`. Where the environment sets no `HOME`, or sets one that is no absolute path, the shell reads no startup file of its user's, and a session at a terminal keeps no history and says so once, at start: `the history is not kept, since HOME is not set`, or `the history is not kept, since HOME is no absolute path`.

The shell names a startup file, the history file and `$HOME/.ernest` as §11.5 names a source's file.

#### 11.2.16 The attached shell

`ern shell --config-dir dir --attach name` attaches the shell to the listed peer `name` (§8.3): the shell of this section, its session, its inputs and their processes, runs on that node, and the shell's own node, started from `dir`, is its terminal and its files. The shell dials the node, which lists the shell's key among its peers, without an address (§12.5); on one machine `ern config --peer-dir` lists each in the other (§11.3). The shell's own node tells no peer how busy it is, and a `Peer.computeAnywhere` on a peer never picks it (Appendix E.27); a spawn or a compute that names it runs there as on any listed peer.

`--attach` takes no file: a file, `--main`, `--load-path`, `--libs-dir` and `--package-dir` are refused with it, the refusal naming the option, `--load-path is not taken with --attach: the load path is the node's`, `--libs-dir` and `--package-dir` in the same words, and `--attach` without `--config-dir` is refused, `--attach needs --config-dir, which lists the peer it names`.

The shell waits for the node twice as long as a dial is waited for (§8.7), the dial's time for the connection and as much again for the session. An attach the node does not answer in that time, or that no connection or no spawn gives, is the job's refusal: the shell names the spawn's `Io.Error` (Appendix E.27), `ern shell: the peer foo is unreachable, or refused this node's key or its floor` where no connection opens or it is lost before the session starts, exits with status 1 (§11.8), and dials again never.

The other errors are said in the same form, `ern shell: the peer foo is not listed`, `ern shell: the peer foo did not answer in time`, and `ern shell: the node foo could not start the shell: text` where the session's root ends before the session starts, `text` the root's reason as `Io.show` writes it, which the shell learns from the root's end and not from the spawn's answer.

A node started with `--config-dir` holds the definitions of the shell of its own build of `ern` from its start, read from that build, by hash in its code table (§8.7), in scope nowhere: the build is on no load path, and `Ernest` is taken (§4.2). The shell's definitions, `Ernest.Shell` and what stands under it (§4.2), cross to the node as any program's do, by the exchange (§8.7, §12.7), a node of the shell's build lacking none of them, and a node of another release of `ern` on the shell's floor runs them as it runs any peer's code, the start line naming the node's release (**Startup and history**).

A node that could not compile or load them answers the spawn `Other(r)` as §8.7 answers a reach the peer cannot load, and the shell says the reason as it is, `ern shell: the node foo could not load the shell: r`. A node that lacks a module the shell's definitions call answers the spawn `NotLoaded(text)` (§8.7), and the shell says `ern shell: the node foo could not load the shell: text`, `text` what `NotLoaded` carries.

An input is checked against the node's interfaces, compiled as a module of the node and run in a process of the node, and a binding is read there; the session's load path is the node's, and its source root is the shell's own node's, where `--source-root` names it. The shell's own node holds the terminal and reads the keys, reads and keeps the history, reads the startup files, `HOME` and `NO_COLOR`, reads a module's source for `:load` and `:reload` and lists the source root for completion, and appends what `:output path` takes to `path`, a file of its own. The startup file of the configuration directory is `dir`'s, and in line mode the shell's own node reads each line. Beyond the shell's definitions at the attach (above), what crosses between the two nodes is the terminal's events, its size and the bytes written to it, and those files' contents.

A system process an input reaches is the node's, as it is for a process spawned on a peer (§8.2), but for the terminal: a process the session started that reads a line or subscribes to the terminal faults as it does in any shell (**The shell**), and the node's own processes read the node's own standard input as before. `Terminal.size` reads the node's standard output, and answers `Left(NotATerminal)` on a node with none (Appendix E.16). `Os.arguments` is the node's. `Os.exit` faults a process the session started, as in any shell, and the session's own processes on the node (Appendix E.23), and from any other process ends the node. A write to standard output or standard error by a process the session started goes to the session's screen, and any other's to the node's (§12.1).

Sessions are many on a node, each with a number from 1 in the node's life, given to no later session: a plain shell's own session is its node's 1, and on a node `ern run` started the first session attached is. A session's declarations are under its namespace, which carries its number (Appendix H), so two sessions that declare one name declare two, on one node or on two.

Each session says every fault of the node at its prompt (**Faults**), the node's program's among them, and `:faults` lists them. A load by any session is the node's: the module is in every session's scope. The node makes one load or reload at a time: one that comes while another session's runs waits for it to end. A reload by any session is the node's, and said at every session's prompt (below): a module has one current version on the node, every session's next input is checked against it, and the previous versions a session holds are those its own inputs named (**Loading and reloading**).

`:load` compiles the module's source, which the shell's own node reads under the source root and ships as text, against the node's interfaces, and takes a compiled form from the node's load path alone, never one beside the source; `:reload` finds a changed source the same way, by the digest its compiled form records (§11.1).

A reload by another session is said at this session's prompt as a fault is, `Counter compiled again by session 3`, a line for each module reloaded, and each binding of this session whose type the reload moved to a previous version is named as the session's own reload names it (**Loading and reloading**). The type moves at the next input, as under the session's own reload, and the session's declarations are not compiled again.

`Process.live()` on the node leaves out every *session's own process*, one the shell runs to serve the session, the session's, its reader's, its screen's, its local half's or an input's (Appendix E.21), and every evaluator, as everywhere (Appendix E.28), so `:processes` in any session lists the node's program's processes and what any session's inputs and loads spawned.

`:quit`, `C-d` on an empty input and the end of input end the session: its own processes and an input that runs end, and what it started stays the node's, the evaluators of its loads that live on, what they started and every process an input spawned, as `Code.load` leaves what it evaluated (Appendix E.28). From then on they write to the node's standard output and standard error, and an `Os.exit` of theirs ends the node. The session's units are let go as **Inputs** lets one go, but one a process still runs, kept while it does, and one that declares a function or builds a function value, kept for the node's life as a load's units are, with every unit of the session its code reads.

The session and the shell's own node monitor each other (§6.9, §8.7). A connection lost ends the session as `:quit` ends it, and the shell says `the node foo is lost` on its standard error and exits with status 1. A node that ended, by `ern stop` or by its program's end (§8.6), ends the shell with `the node foo ended` on the shell's standard error and status 0. Either line stands under the shell's last prompt, which the shell leaves as it stood. The shell's own node says nothing of that node's end or loss (§12.5). The shell's own node's end, or its loss, ends the session as `:quit` does.
