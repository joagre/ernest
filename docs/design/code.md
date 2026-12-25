# Ernest's Code Across Nodes: Design

Status: the code note, which changes when the canonical form, the code table, the exchange, an arrival's making or a load's placement do. It is not a proposal, and not authoritative. The report states what a program is promised of code known by its hash, in §3.11, §6.10, §8.7, §11.1, §11.2, §12.7 and Appendices E.28 and H. This note states the shape the runtime keeps those promises by, as it stands.

A line here is a shape a reader must know to change the component without breaking a promise. What one function does is never here: it is the code's. The module map and the tables are [`architecture.md`](../architecture.md)'s, and the nodes' connections, frames and losses are [`nodes.md`](nodes.md)'s. The reasons are the log's, named at each line. How the design was weighed is the log's, *The Nodes' Reasons, Kept* and *What Other Systems Taught the Nodes* among its entries; the proposals it came from stood under `docs/proposals/nodes_and_code/` until 2026-10-24. Where the code and this note differ, the code is what is built and this note is corrected.

## The rule

A definition is known by the hash of its canonical form, on every node and in every build. A node holds every definition it has ever loaded for its life (§8.7, *Definitions and their hashes*). Code crosses between nodes as forms with a spawn or a compute and nowhere else. It is verified by hash where it arrives and loaded whole before any of it runs (§8.7, *The exchange*; Appendix H; the log's *The Nodes' Reasons, Kept*, *The Canonical Form, Built*).

Nothing is evaluated because code arrived. A binding's value is its node's own, and a received definition reads it where the node holds it or is refused before it runs (the log's *The Module Peer*, *What the Outline Asked*). The shell's code is no exception: a node holds its own build's shell from its start, as it holds its build. A shell of another build crosses to the node it attaches to as a program's code does (§8.7, §11.2; the log's *The Shell Attaches as a Program Spawns*, *A Node Holds the Shell*).

A lookup is by hash and never by a name. Two nodes that hold one hash hold one function or one type, whose form holds its qualified name, and two builds that differ in a definition hold two. A binding is its name with the hash. `Code.running` is the one exception, on its own node, where a name's earlier definitions are found at a mailbox type's hash (*Loading at run time*).

## Hashes and identities

A definition's canonical form leaves out everything that does not change what the code does. A top-level function and a type hold their qualified names, so that two of one body are two definitions. A trace, a spawn site and a deadlock's line then name the one that ran (Appendix H, *What is left out*, *References*; §8.7, *Connections*).

A binding's identity is its qualified name with its definition's hash, since a binding is found where it was evaluated and not by its form alone. The hash, its version and every other identity are the report's (§8.7, *Definitions and their hashes*; §12.5; Appendix H; the log's *The Canonical Form, Built*, *Positional Names Wait for Code That Arrives*). An address's descriptor carries the hash of the type it crosses at, by which the boundary finds its check (§8.4, Appendix H).

A definition's reach is the definition with everything it references, transitively. The `.erc` records it with each function's bindings and foreign declarations, so that a node knows what a spawned function needs without reading its code (§11.1).

A form is kept beside the code it compiled to, in the unit's recorded chunk (`#recorded{}`). It is kept sourced, with the lines of its source, and with the name its sites write where the form does not hold it. The exchange sends it and `Code.hashes` reads it (§11.1, Appendix E.28; `ern_canonical:read/1`).

A shell session's declarations have a form too, under the session's namespace, which carries its number on its node, `$Session3`. So a function typed at the prompt crosses as a build's does, and two sessions' declarations of one name are two (§11.2).

Where the node was started with `--config-dir`, the namespace's atom carries the node's public key after the number: `$Session3@` and the base64 of its PEM. So the declarations of one name in sessions of two nodes are two as well. A printed name leaves the key out, wherever it is written (Appendix H; `ern_namespace:printed_segment_text/1`; the log's *Sites, Sessions and Their Names*).

## The code table

A unit is a compiled module of the host's that holds definitions: one per source module in a build, one for the definitions one exchange brought, one for each module a load brings. A unit names its functions by their position, so that it adds one name to the host's, its own (§10, §11.1).

A node's code table is kept for the host's life by a holder of its own (`ern_code`), and is read from each unit's `'$code'/0` as the unit loads. A node's start loads the shell's units of its build of `ern`, its load path's and the standard library's (§8.7, §11.2). The table maps:

- each function's hash to its unit, function, arity and reach;
- each lambda or local function a spawn may start to its entry, the function of its unit that runs it over its captures;
- each type's hash to its unit;
- each binding by its identity to the key its value is kept under, and by its hash to the unit that holds its form, which the exchange ships for a lambda written in it;
- each namespace to the units that hold functions under it.

A constant (§4.6) is held by its form's hash, under `{constant, Hash}`, since one form is one value. Its row holds the value itself and the getter of the unit that lists it. A read of the binding is compiled to the value, which no node need evaluate.

Each foreign declaration maps to the host's module and function it names. The unit's own row holds the units its code calls. A reach's bindings and foreign declarations are read in the called units that hold them (§8.5, §8.7, §11.1; the log's *The Code Table, Built*).

A build unit's forms are read from its `.erc` at the first request for them, checked against the loaded code's digest and kept for the node's life. So a build written under a running node leaves a unit no peer had asked for with no forms to ship. That is why a new build goes in a directory of its own (the deployment guide's §6.1).

The build bounds the forms kept: the standard library's 27 units' forms, all read, took 2,425,824 bytes in the table, about 25 times their compressed chunks. `Terminal`'s 588 KB were the largest (measured 2026-10-12, the same in seven runs; the log's *The Report for Code with a Spawn*).

A unit no file holds, a load's, a shell input's or an arrival's, keeps what its compiled form records, its forms among it. It keeps them in a row of its own for as long as its other rows (§11.2).

Such units pile up on a node, so the row keeps each definition's form and its form with the source's lines as one compressed binary. Beside the binary stand the definition's hash, group, kind and names. The binary is an eighth to a tenth of the decoded term. The rows are read so (`ern_code:decoded/1`; the log's *Each Definition Encoded Alone*):

- a peer's request and an arrival's link of a type decode the definitions they read and no other;
- a load's test for a unit made from the same forms compares the encoded records;
- a fault's name for a shell input's frame is read beside the binaries.

The runner reads and checks a unit's interface chunk as it loads the unit. The chunk is kept in a row of the unit's own from the load, and so is the unit's documentation (`ern_code:load/4`, `chunk/1`, `documented/1`). So what reads a running module's interface or its documentation reads the code the node runs, and never a file a build wrote again or took away. A shell's view of its node's modules, a reload's dependencies, `:doc` and the doc examples `ern test` runs read them so (the log's *The Claims, the README and the Tour*). The runner reads no unit of the shell's, so none has those rows, and none is in a session's scope.

A unit loaded again with other code replaces its rows. A definition another unit's code may reach by its hash is *linkable*: a type, or a function its unit exports. A definition a peer holds in no unit that exports its function must be sent to the peer, as if the peer lacked it (`ern_code:linkable/1`).

## Units, placement and versions

A module a node comes to hold after its start, by `Code.load` or a shell's load, is placed as the first of these that can be had (§11.2, *Loading and reloading*; `ern_code:placement/4`):

- a unit the node already holds, of the same code or made from the same forms, that calls the units the modules it uses are placed as;
- its compiled file loaded as it is, where the host holds no code of its name and each module it uses is at the unit of its own name;
- a unit made from its forms, linked to the units of the modules it uses.

A compiled file is tried only where this build of `ern` compiled it, against the interfaces the node holds. A compiled file is a candidate, and a `.erc` a compiled module to a build, only where the host's loader, asked to prepare its code, which loads nothing, does not refuse it (§11.1; `ern_chunk:is_loadable/2`).

A shell's reload makes a version, a unit of its own, `ern@counter$2`, whose sites carry its number, `Counter$2.service:5`. So a fault names the code that faulted (§6.10; §11.2, *Loading and reloading*; the log's *The Shell's Reload by Hash, Built*).

Nothing a load, an arrival or a version brought is unloaded while the node runs: a process may still run it, and a peer may still name it by hash (§11.2, *What a node holds*).

A session's own units, an input's and a holder's, are the exception. The session lets each go once nothing it holds reaches it (§11.2, *Inputs*). At an attached session's end, a unit a process runs is kept, with what its code calls and its rows, until a later collection finds the process gone (§11.2, *The attached shell*; [`shell.md`](shell.md)). A unit unloaded takes its rows with it, and the runtime's mark that its bindings have their values (`ern_rt:uninitialized/1`).

## The exchange

A peer that lacks a spawn's identity, or a compute's, asks the spawner's node through one registered process of the exchange's on each node, which plays both parts for every peer (§12.7, *The exchange*). As the spawner's node it answers a request for a reach from the code table and the forms kept beside the code. The answer holds, beside what §12.7 lists, the constants the reach names, which cross as definitions do, the other bindings the reach names and each foreign function's type.

A code frame holds the sourced form with its lines, a binding's name and a function's where its code shows another than its form's, a session's input's or a version's (§12.7, *The exchange*; Appendix H).

The arrival names a type, and a function the frame gave no name, by the qualified name its form holds, as atoms the form's decoding made. It names a binding, and a function the frame named, by the frame's name, as text (`ern_exchange:frame_name/1`). A function the frame named is a session's input's or a reload's version's. How a mutually recursive group and a lambda cross is §12.7's (the log's *The Full Review Before 0.5.0*).

A peer whose wait for a reach has run out answers nothing, since the spawner's own wait has ended (§12.7, *The exchange*).

The peer holds each exchange it asked for, with the code frames it verified, apart from the code table. It holds it until one of these comes:

- the reach is received, made a unit and loaded, or refused with its reason;
- the reach gives `NotLoaded`, or says that the spawner's node no longer holds it, at the request or at the lacks;
- a frame of the spawner's node is faulty;
- the spawner's node is lost, or the wait for the reach runs out, as above.

As the spawner's node the exchange keeps nothing between a peer's frames.

## Arrivals

The definitions one exchange brings become one unit on the node they arrive at, an *arrival*. It is named from the node's pool, `ern$1`, `ern$2`, by the first name the host holds no unit of, and the pool's count is kept for the node's life. The build's own back end makes it from the same forms as a build's. So a received definition is compiled as its build was, its frames and its foreign declarations' at the sender's lines. The host compiles the arrival and loads it whole before any process runs it (§12.7; the log's *The Report for Code with a Spawn*).

An arrival the full table leaves the host's compiler no room for is not made. Each spawn or compute that waited on it answers `Other("error:system_limit")`, as one the node cannot start does (E.27; the log's *A Node's Own Processes at a Full Table*).

A binding that crosses, for a lambda written in it or as a member of its group, is the arrival's for its lambdas' entries alone. Its initializer is compiled for them and never evaluated (§12.7, *The exchange*). A constant that crosses is the arrival's whole, its value read from its form.

A node has no checker's environment of the sender's. So what the forms reference outside the unit is linked through the code table (the log's *The Report for Code with a Spawn*, *A Top-Level Binding Stays the Node's*):

- a definition of another unit by its hash, to a unit that exports its function;
- a type to the forms the unit that holds it keeps;
- a binding by its identity, through its getter, to the unit that holds it, the latest loaded of those with its value;
- a binding that no unit holds with its value, to the latest loaded of all that hold it, whose code reads it once a load gives it its value;
- a constant to the value a unit lists, the arrival's own among them.

What the standard library and the prelude declare is linked by its name, as the build links them, from the prelude's environment. That environment is built at the host's first need of it, a session's, an arrival's or a load's from forms. It is kept for the node's life, about 370 KB (the log's *The Report for Code with a Spawn*). A name that environment does not describe is a program's foreign type, and is linked as one (§12.7, Appendix H).

Units are off the host's code path, loaded whole by the runtime at an arrival or a load and never by the host's autoload. So no name is ever resolved by the host at a call.

The definitions may name, beyond the spawned function's reach, what the node lacks: a binding it holds in no unit, or a foreign function without its module, or without the function in it. Each is linked to one of the unit's lacked functions, `'$lacked_K'`, which faults naming it. No process reaches that function, since a spawn whose reach names what it stands for is refused before it starts (§12.7). How a foreign function spawned by its name crosses, and which function of the host's a received definition calls, are §12.7's and §8.7's (*Connections*).

## Loading at run time

`Code.load(path)` loads a compiled module and its reach, found under the module's root and then on the load path, as `ern run` loads a program. Each definition is verified against its hash and placed as a unit as above. Then the bindings of the module and of its reach that have no value on the node are evaluated in §8.5's order. Each is evaluated as a body at `Never`, in an evaluator while the caller waits.

A binding that faults undoes the load. Every process the evaluation started is killed as a shell's load kills them, the bindings' values are erased and the evaluator is ended. The node holds the unit the load brought, out of scope (§11.2, Appendix E.28; `ern_rt:withdraw_load/2`).

A job's load path holds its named packages with its roots. Every lookup by namespace asks one function where a module is looked for: a build's, a run's, a node's start's, `Code.load`'s and the shell's (`ern_build:looked_in/3`). A named package's namespace is looked for under every other root, where a compiled module found at it is refused, and then under that package's build (`found_out_of_place/4`; §4.2; §11.9, *The namespaces*). Any other namespace is looked for under the roots that are no package's build (the log's *The Root Package Read* and *A Compiled Module at a Named Package's Namespace Is Refused*). A node holds its load path for its life, its named packages with it (§11.2; §11.9, *The root package*).

A module whose source lies outside a library's source root, at the namespace of that library's module, hides that module. It is refused where a module the job takes depends on the hidden one. The modules that count are the compiled ones the job takes from any other root but the job's own, the roots it puts first (`ern_build:with_root/2`). A library's and a named package's are among them. One under the hiding module's own root was compiled against that module, and is passed over too.

The refusal names the first such module in the load path's order, by its build where it has one and by itself where not (§4.2, §11.1; `ern_build:hiding/6`, `taken_dependents/4`). A build and a run count the modules they take, a session and `Code.load` every library's and named package's build whole beside them (`dependents/4`).

A build reads its reach for it only where one of its modules hides a library's. A run tests every module it loads, whatever its interface, before anything runs. It lists the libraries' modules once, and reads its program's reach only where a module it loaded stands at one's namespace (§11.2; `ern_cli:not_hiding/3`, `ern_build:library_modules/1`, `taken_hiding/5`). Where the module it refuses as compiled against another interface uses one that hides a library's, that refusal stands in its place. A node started with `--config-dir` takes its whole load path, and tests it once its start has read it (§4.2, §8.7; `ern_cli:whole_build/2`).

`ern build` builds a root package's named packages through the one build a directory takes, and then the root package's modules over the packages as built. What the build needs of a package reaches it as data in the job's options, the order among it, since the build calls no module outside the compiler's hash. A package's module that the job failed or left uncompiled has no compiled form. So the job's own record of it, the package's `failed`, is what makes it a module to the one that uses it (§11.1; §11.9, *The build*; `ern_build:packages_built/4`, `is_failed/2`; the log's *The Named Packages Built*).

The installation's package, which a job that reads no manifest takes as §11.9 says (*The root package*, *The installation's package*), stands at `build/package` under the toolchain's tree. It gives no root and no `ebin` of its own.

Each named package carries whether it is the installation's. Where it is, a module refused at its namespace is told the other way out, a directory that holds a manifest. Where such a package's build is not there, a module found nowhere at its namespace is told that `ern install` builds it. The build's refusal says so, and so do a run's and the shell's two.

Under a project's root package, a package the installation holds may be one the project's manifest does not name. A module found nowhere at that package's namespace is told that a package reads only what `package.conf` names (§11.9; `ern_cli:root_package/3`, `ern_build:packages_namespace/3`, `installed_ending/2`; the log's *The Installation's Package, Built*).

`ern install` and `ern uninstall` alone build the installation's package, with the build's rules in their words (§11.9, *`ern install` and `ern uninstall`*; `ern_package:rule_words/3`, `ern_build:packages_built/4`, `Ernest.Install`).

The evaluator is the runtime's one way of evaluating a load, a shell's `:load` and `:reload` evaluating each module in one ([`shell.md`](shell.md)). It is a process of the runtime's own that heads a spawn chain of its own (§8.6, Appendix E.28; `ern_rt:evaluate/3`, `evaluate_load/2`):

- it ends once every binding has its value, or lives on where it owns what a binding opened ([`runtime.md`](runtime.md)'s *The process model*);
- a deadlock faults it in place of its caller while the caller waits;
- a `Code.load`'s settler kills it with the load where its caller ends first ([`runtime.md`](runtime.md)).

The log's *The Argument's Four Decisions* and *Sites, Sessions and Their Names* argue it.

`Code.running(f)` is a primitive the compiler reads. It counts the frames of the definition `f` reaches (§3.11, Appendix E.28). It counts those of the definitions of one of `f`'s names too, where the mailbox type has the same hash, on any version or arrival the node holds (§6.10; the log's *What `running` Finds*).

The call names `f` by its hash alone, so its names are those the units that hold it list it under. A name's definitions are read from the code lists of the units that hold functions under its namespace, each function listed with its mailbox type's hash. That hash is `Never`'s where the function receives nothing or is process-only, and `none` where the type holds any other variable, which no `Code.running` names (`ern_canonical:mailbox_hash/1`; the log's *What `running` Finds, Built*). How the stacks are read, and the sixty-four frames the host keeps of one, are Appendix E.28's (§10).

A frame is `f`'s where it is a frame of `f`'s function, of a timed receive's wait written in `f`'s own body, or of the clauses a guard there falls through to. Where the match is in `f`'s tail, the frame of those clauses is the only frame of `f` a process has.

A frame of a lambda or a local fn written in `f` is theirs and no definition's, and so is a frame of the clauses a guard in their body falls through to. The emitter names each so that the name tells which (`ern_code:frame_function/2`; §5.9; Appendix E.28; the log's *`Code.running` Past a Guard*).

## The host's counts

The host limits what one runtime loads in its life and gives none of it back: 65,536 module names, 524,288 export entries, 524,288 function entries and 1,048,576 atoms, as OTP 29 sets them (§11.2). Nothing measures a load against them before it: a load past one ends the host, as exhausted memory does (§10, §11.2; the log's *A Load Past the Host's Limits*).

The code table keeps the sums the host counts (`ern_code_sums`) and reads them each time units load: a program's at its start, an arrival's, a shell's at an input, a load's and a reload's. Where a count has reached four fifths of a limit, the runtime says so on standard error, once for each limit in the host's life (§11.2).

A definition spawned onto a node costs about one module name, five exports, a function entry per lambda and an atom. How many days that gives a node is the deployment guide's §4.2 (the log's *What MVP 3.1 Costs, Measured*). A unit's functions are named by position so that a unit costs one atom for its name and none for its functions beyond the host's own (§10).

A module of twenty functions, each with a lambda, and a binding, which `Code.load` brings, adds one module name, two atoms, twenty-five export entries and twenty function entries (measured 2026-10-12 by `make bench`).

## What it does not do

It sends no compiled code, only forms, so that a node compiles what it runs and a mismatch of hash is caught before anything is loaded. It unloads no unit of a load, an arrival or a version while a node runs, so a version a process still runs is never taken from under it (§6.10, §11.2). The cost, a node that grows with its versions, is said and counted. A node sent code without end holds each definition once, in the unit of the exchange that brought it. So it grows with the exchanges that bring it distinct definitions and the definitions they bring, not with its spawns or its time.

It initializes nothing because a peer asked, neither the shell a node holds from its start nor the shell's code an attach of another build brings. It looks nothing up by name across nodes, and keeps no table of which node holds which definition. A node knows what it holds and asks for what it lacks, and the spawner's node answers from what it holds. So there is no store to keep consistent and no name to translate between builds (the log's *The Report Rewritten for MVP 3.1*).
