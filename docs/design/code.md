# Ernest's Code Across Nodes: Design

Status: the code note, which changes when the canonical form, the code table, the exchange, an arrival's making or a load's placement do. It is not a proposal, and not authoritative: the report states what a program is promised of code known by its hash, in §3.11, §6.10, §8.7, §11.1, §11.2, §12.7 and Appendices E.28 and H, and this note states the shape the runtime keeps those promises by, as it stands.

A line here is a shape a reader must know to change the component without breaking a promise, never what one function does, which is the code's; the module map and the tables are [`architecture.md`](../architecture.md)'s, the nodes' connections, frames and losses are [`nodes.md`](nodes.md)'s, and the reasons are the log's, named at each line. How the design was weighed is the log's, *The Nodes' Reasons, Kept* and *What Other Systems Taught the Nodes* among its entries; the proposals it came from stood under `docs/proposals/nodes_and_code/` until 2026-10-24. Where the code and this note differ, the code is what is built and this note is corrected.

## The rule

A definition is known by the hash of its canonical form, on every node and in every build, and a node holds every definition it has ever loaded for its life; code crosses between nodes as forms with a spawn or a compute and nowhere else, verified by hash where it arrives and loaded whole before any of it runs (§8.7, *Definitions and their hashes*, *The exchange*; Appendix H; the log's *The Nodes' Reasons, Kept*, *The Canonical Form, Built*).

Nothing is evaluated because code arrived: a binding's value is its node's own, and a received definition reads it where the node holds it or is refused before it runs (the log's *The Module Peer*, *What the Outline Asked*). The shell's code is no exception: a node holds its own build's shell from its start, as it holds its build, and a shell of another build crosses to the node it attaches to as a program's code does (§8.7, §11.2; the log's *The Shell Attaches as a Program Spawns*, *A Node Holds the Shell*).

A lookup is by hash and never by a name: two nodes that hold one hash hold one function or one type, whose form holds its qualified name, and two builds that differ in a definition hold two; a binding is its name with the hash. `Code.running` is the one exception, on its own node, where a name's earlier definitions are found at a mailbox type's hash (*Loading at run time*).

## Hashes and identities

A definition's canonical form leaves out everything that does not change what the code does, and a top-level function and a type hold their qualified names, so that two of one body are two definitions, and a trace, a spawn site and a deadlock's line name the one that ran (Appendix H, *What is left out*, *References*; §8.7, *Connections*).

A binding's identity is its qualified name with its definition's hash, since a binding is found where it was evaluated and not by its form alone; the hash, its version and every other identity are the report's (§8.7, *Definitions and their hashes*; §12.5; Appendix H; the log's *The Canonical Form, Built*, *Positional Names Wait for Code That Arrives*).

A definition's reach is the definition with everything it references, transitively, which the `.erc` records with each function's bindings and foreign declarations, so that a node knows what a spawned function needs without reading its code (§11.1).

A form is kept beside the code it compiled to, sourced, with the lines of its source and the name its sites write where the form does not hold it, in the unit's recorded chunk (`#recorded{}`); the exchange sends it, `Code.hashes` reads it, and a shell session's declarations have one under the session's namespace, which carries its number on its node, `$Session3`, so that a function typed at the prompt crosses as a build's does and two sessions' declarations of one name are two (§11.1, §11.2, Appendix E.28; `ern_canonical:read/1`).

Where the node was started with `--config-dir`, the namespace's atom carries the node's public key after the number, `$Session3@` and the base64 of its PEM, so that two nodes' sessions' declarations of one name are two as well; a printed name leaves the key out, wherever it is written (Appendix H; `ern_namespace:printed_segment_text/1`; the log's *Sites, Sessions and Their Names*).

## The code table

A unit is a compiled module of the host's that holds definitions, one per source module in a build, one for the definitions one exchange brought, one for each module a load brings; a unit names its functions by their position, so that it adds one name to the host's, its own (§10, §11.1).

A node's code table, kept by a holder of its own for the host's life (`ern_code`), is read from each unit's `'$code'/0` as the unit loads, a node's start loading the shell's units of its build of `ern`, its load path's and the standard library's (§8.7, §11.2). It maps each function's hash to its unit, function, arity and reach; each lambda or local function a spawn may start to its entry, the function of its unit that runs it over its captures; each type to its hash; each binding by its identity to the key its value is kept under and the unit that holds its form by its hash, which the exchange ships for a lambda written in it; and each namespace to the units that hold functions under it.

A constant (§4.6) is held by its form's hash, since one form is one value, with the value itself and the getter of the unit that lists it, under `{constant, Hash}`, which a read of the binding is compiled to and no node need evaluate. Each foreign declaration maps to the host's module and function it names, and the unit's own row holds the units its code calls, by which the reach's bindings and foreign declarations are read in the units that hold them (§8.5, §8.7, §11.1; the log's *The Code Table, Built*).

A build unit's forms are read from its `.erc` at the first request for them, checked against the loaded code's digest and kept for the node's life, so a build written under a running node leaves a unit no peer had asked for with no forms to ship, which is why a new build goes in a directory of its own (the deployment guide's §6.1). The build bounds them: the standard library's 27 units' forms, all read, took 2,425,824 bytes in the table, about 25 times their compressed chunks, `Terminal`'s 588 KB the largest (measured 2026-10-12, the same in seven runs; the log's *The Report for Code with a Spawn*). A unit no file holds, a load's, a shell input's or an arrival's, keeps what its compiled form records, its forms among it, in a row of its own for as long as its other rows (§11.2).

Such units pile up on a node, so the row keeps each definition's form and its form with the source's lines as one compressed binary beside its hash, group, kind and names, an eighth to a tenth of the decoded term: a peer's request and an arrival's link of a type decode the definitions they read and no other, a load's test for a unit made from the same forms compares the encoded records, and a fault's name for a shell input's frame is read beside the binaries (`ern_code:decoded/1`; the log's *Each Definition Encoded Alone*).

Its interface chunk, which the runner read and checked as it loaded the unit, is kept in a row of the unit's own from the load, and so is its documentation, so that what reads a running module's interface or its documentation, a shell's view of its node's modules, a reload's dependencies and `:doc`, reads the code the node runs and never a file a build wrote again or took away (`ern_code:load/4`, `chunk/1`, `documented/1`; the log's *The Claims, the README and the Tour*). The runner reads no unit of the shell's, so none has those rows, and none is in a session's scope.

A unit loaded again with other code replaces its rows, and a definition another unit's code may reach by its hash, a type or a function its unit exports, is *linkable*; a definition held in no unit that exports its function is one a peer must be sent, as if the node lacked it (`ern_code:linkable/1`).

## Units, placement and versions

A module a node comes to hold after its start, by `Code.load` or a shell's load, is placed as a unit the node already holds of the same code, as its compiled file loaded as it is, or as a unit made from its forms, in that order, each candidate tried where it was compiled by this build of `ern`, against the interfaces the node holds, and calls no module the node holds at a unit other than its own (§11.2, *Loading and reloading*; `ern_code:placement/4`).

A shell's reload makes a version, a unit of its own, `ern@counter$2`, whose sites carry its number, `Counter$2.service:5`, so that a fault names the code that faulted (§6.10; §11.2, *Loading and reloading*; the log's *The Shell's Reload by Hash, Built*).

Nothing a load, an arrival or a version brought is unloaded while the node runs, since a process may still run it and a peer may still name it by hash (§11.2, *What a node holds*). A session's own units, an input's and a holder's, are the exception among them: the session lets each go once nothing it holds reaches it, and at an attached session's end one a process runs is kept, with what its code calls and its rows, until a later collection finds the process gone (§11.2, *Inputs*, *The attached shell*; [`shell.md`](shell.md)). A unit unloaded takes its rows with it, and the runtime's mark that its bindings have their values (`ern_rt:uninitialized/1`).

## The exchange

A peer that lacks a spawn's identity, or a compute's, asks the spawner's node through one registered process of the exchange's on each node, which plays both parts for every peer (§12.7, *The exchange*). As the spawner's node it answers a request for a reach from the code table and the forms kept beside the code, and the answer holds, beside what §12.7 lists, the constants its reach names, which cross as definitions do, the other bindings its reach names and each foreign function's type.

A code frame holds the sourced form with its lines, a binding's name and a function's where its code shows another than its form's, a session's input's or a version's (§12.7, *The exchange*; Appendix H).

The arrival names a type, and a function the frame gave no name, by the qualified name its form holds, as atoms the form's decoding made, and a binding, and a function the frame named, a session's input's or a reload's version's, by the frame's name, as text (`ern_exchange:frame_name/1`). How a mutually recursive group and a lambda cross is §12.7's (the log's *The Full Review Before 0.5.0*).

A peer whose wait for a reach has run out answers nothing, since the spawner's own wait has ended (§12.7, *The exchange*).

The peer holds each exchange it asked for, with the code frames it verified, apart from the code table, until the reach is received, made a unit and loaded, or refused with its reason; until the reach answers `NotLoaded`, or that the spawner's node no longer holds it, at the request or at the lacks; until a frame of that peer's is faulty; and until that peer's loss or the time above. As the spawner's node the exchange keeps nothing between a peer's frames.

## Arrivals

The definitions one exchange brings become one unit on the node they arrive at, an *arrival*, named from the node's pool, `ern$1`, `ern$2`, the first the host holds no unit of, the pool's count kept for the node's life; it is made by the build's own back end from the same forms as a build's, so that a received definition is compiled as its build was, its frames and its foreign declarations' at the sender's lines, and compiled by the host and loaded whole before any process runs it (§12.7; the log's *The Report for Code with a Spawn*). An arrival the full table leaves the host's compiler no room for is not made, and each spawn or compute that waited on it answers `Other("error:system_limit")`, as one the node cannot start does (E.27; the log's *A Node's Own Processes at a Full Table*).

A binding that crosses, for a lambda written in it or as a member of its group, is the arrival's for its lambdas' entries alone: its initializer is compiled for them and never evaluated (§12.7, *The exchange*). A constant that crosses is the arrival's whole, its value read from its form.

A node has no checker's environment of the sender's, so what the forms reference outside the unit is linked through the code table: a definition of another unit by its hash, to a unit that exports its function; a type to the forms the unit that holds it keeps; a binding by its identity, through its getter, to the unit that holds it, the latest loaded of those with its value, or of all of them where none has, whose code reads it once a load gives it its value; and a constant to the value a unit lists, the arrival's own among them (the log's *The Report for Code with a Spawn*, *A Top-Level Binding Stays the Node's*).

What the standard library and the prelude declare is linked by its name, as the build links them, from the prelude's environment, built at the host's first need of it, a session's, an arrival's or a load's from forms, and kept for the node's life, about 370 KB (the log's *The Report for Code with a Spawn*). A name that environment does not describe is a program's foreign type, and is linked as one (§12.7, Appendix H).

Units are off the host's code path, loaded whole by the runtime at an arrival or a load and never by the host's autoload, so no name is ever resolved by the host at a call. What the definitions name beyond the spawned function's reach that the node lacks, a binding it holds in no unit or a foreign function without its module, or the function in it, is linked to one of the unit's lacked functions, `'$lacked_K'`, which faults naming it and which no process reaches, since a spawn whose reach names it is refused before it starts (§12.7). How a foreign function spawned by its name crosses, and which function of the host's a received definition calls, are §12.7's and §8.7's (*Connections*).

## Loading at run time

`Code.load(path)` loads a compiled module and its reach, found under the module's root and then on the load path, as `ern run` loads a program: each definition verified against its hash and placed as a unit as above, then the bindings of the module and of its reach that have no value on the node evaluated in §8.5's order, each as a body at `Never`, in an evaluator while the caller waits. A binding that faults undoes the load, every process the evaluation started killed as a shell's load kills them, the bindings' values erased, the evaluator ended, the unit the load brought held by the node out of scope (§11.2, Appendix E.28; `ern_rt:withdraw_load/2`).

A job's load path holds its named packages with its roots, and every lookup by namespace asks one function where a module is looked for: a build's, a run's, a node's start's, `Code.load`'s and the shell's. A named package's namespace is looked for under every other root, where a compiled module found at it is refused, and then under that package's build; any other namespace is looked for under the roots that are no package's build (§4.2; §11.9, *The namespaces*; `ern_build:looked_in/3`, `found_out_of_place/4`; the log's *The Root Package Read* and *A Compiled Module at a Named Package's Namespace Is Refused*). A node holds its load path for its life, its named packages with it (§11.2; §11.9, *The root package*).

`ern build` builds a root package's named packages through the one build a directory takes, and then the root package's modules over the packages as built. What the build needs of a package reaches it as data in the job's options, the order among it, since the build calls no module outside the compiler's hash. A package's module that the job failed or left uncompiled has no compiled form, so the job's own record of it, the package's `failed`, is what makes it a module to the one that uses it (§11.1; §11.9, *The build*; `ern_build:packages_built/4`, `is_failed/2`; the log's *The Named Packages Built*).

The installation's package, which a job that reads no manifest takes as §11.9 says (*The root package*, *The installation's package*), stands at `build/package` under the toolchain's tree. It gives no root and no `ebin` of its own. Each named package carries whether it is the installation's: a module at its namespace is then told the other way out, a directory that holds a manifest, and one found nowhere at the namespace of a package whose build is not there is told that `ern install` builds it, in the build's refusal and in the shell's two (§11.9; `ern_cli:root_package/3`, `ern_build:packages_namespace/3`, `not_built/2`; the log's *The Installation's Package, Built*).

`ern install` and `ern uninstall` alone build the installation's package, with the build's rules in their words (§11.9, *`ern install` and `ern uninstall`*; `ern_package:rule_words/2`, `ern_build:packages_built/4`, `Ernest.Install`).

The evaluator is the runtime's one way of evaluating a load, a shell's `:load` and `:reload` evaluating each module in one ([`shell.md`](shell.md)): a process of the runtime's own that heads a spawn chain of its own, that ends once every binding has its value or lives on where it owns what a binding opened ([`runtime.md`](runtime.md)'s *The process model*), that a deadlock faults in place of its caller while the caller waits, and that a `Code.load`'s settler kills with the load where its caller ends first ([`runtime.md`](runtime.md)) (§8.6, Appendix E.28; `ern_rt:evaluate/3`, `evaluate_load/2`; the log's *The Argument's Four Decisions*, *Sites, Sessions and Their Names*).

`Code.running(f)` is a primitive the compiler reads, and the definitions whose frames it counts, beside the one `f` reaches, are those of one of its names whose mailbox type has the same hash, on any version or arrival the node holds (§3.11, §6.10, Appendix E.28; the log's *What `running` Finds*).

The call names `f` by its hash alone, so its names are those the units that hold it list it under, and a name's definitions are read from the code lists of the units that hold functions under its namespace, each function listed with its mailbox type's hash (the log's *What `running` Finds, Built*). How the stacks are read, and the sixty-four frames the host keeps of one, are Appendix E.28's (§10).

A frame is `f`'s where it is a frame of `f`'s function, of a timed receive's wait written in `f`'s own body, or of the clauses a guard there falls through to, the only frame of `f` a process has where the match is in `f`'s tail. A frame of a lambda or a local fn written in `f`, the clauses a guard in their body falls through to among them, is theirs and no definition's; the emitter names each so that the name tells which (`ern_code:frame_function/2`; §5.9; Appendix E.28; the log's *`Code.running` Past a Guard*).

## The host's counts

The host limits what one runtime loads in its life and gives none of it back: 65,536 module names, 524,288 export entries, 524,288 function entries and 1,048,576 atoms, as OTP 29 sets them (§11.2). Nothing measures a load against them before it: a load past one ends the host, as exhausted memory does (§10, §11.2; the log's *A Load Past the Host's Limits*).

The code table keeps the sums the host counts (`ern_code_sums`) and reads them each time units load, a program's at its start, an arrival's, a shell's at an input, a load's and a reload's, saying once on standard error, for each limit in the host's life, where one has reached four fifths of it; a definition spawned onto a node costs about one module name, five exports, a function entry per lambda and an atom, which the deployment guide's §4.2 turns into days (§11.2; the log's *What MVP 3.1 Costs, Measured*). A unit's functions are named by position so that a unit costs one atom for its name and none for its functions beyond the host's own (§10).

A module of twenty functions, each with a lambda, and a binding, which `Code.load` brings, adds one module name, two atoms, twenty-five export entries and twenty function entries (measured 2026-10-12 by `make bench`).

## What it does not do

It sends no compiled code, only forms, so that a node compiles what it runs and a mismatch of hash is caught before anything is loaded. It unloads no unit of a load, an arrival or a version while a node runs, so a version a process still runs is never taken from under it (§6.10, §11.2); the cost, a node that grows with its versions, is said and counted. A node sent code without end holds each definition once, in the unit of the exchange that brought it, so it grows with the exchanges that bring it distinct definitions and the definitions they bring, not with its spawns or its time.

It initializes nothing because a peer asked, neither the shell a node holds from its start nor the shell's code an attach of another build brings. It looks nothing up by name across nodes, and keeps no table of which node holds which definition: a node knows what it holds, asks for what it lacks, and the spawner's node answers from what it holds, so there is no store to keep consistent and no name to translate between builds (the log's *The Report Rewritten for MVP 3.1*).
