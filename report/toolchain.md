# Ernest Report: The Toolchain

For Ernest 0.14.0.

This file holds the report's §10 to §12 and Appendices C and H. §0 to §9 and Appendices A, B and F are in [`language.md`](language.md), and Appendices D, E and G in [`library.md`](library.md). The three files are one report. It is normative, but Appendix G is informative apart from its list of libraries, and where a gloss of Appendix F and the section it names differ, the section holds. Where the prose and Appendix A differ, Appendix A holds; where Appendix A is ambiguous, §0 decides.

**Contents**
<!-- contents -->
- [10. Runtime Requirements](#10-runtime-requirements)
- [11. Toolchain](#11-toolchain)
- [12. The Runtime](#12-the-runtime)
- [Appendix C. Configuration](#appendix-c-configuration)
- [Appendix H. The Canonical Form](#appendix-h-the-canonical-form)
<!-- /contents -->

## 10. Runtime Requirements

- Tail calls take constant stack space. A function's body is in tail position. Where an expression is in tail position, so are both branches of an `if`, the body of each `match`, `receive`, and `after` clause, the last expression of a block, the right operand of `&&` and `||`, and the call a pipe makes.
- Processes are scheduled preemptively; a process cannot prevent others from running.
- Processes share no memory, except what foreign functions share (§4.7); a message is a copy or immutable.
- Mailboxes are unbounded; a program is responsible for its own backpressure.
- A value no process reaches any longer is reclaimed by its process's collections, which the host runs as the process allocates, in two generations: a collection frees what it finds unreached among the values made since the last one, and a full collection, which the host runs when the old generation must grow or after a count of the others, frees what survived one.
- A process that waits allocates nothing, so the host does not collect it, and it holds what it dropped until it runs again, or until the host lets go a value it references that lives in no process, a binding's value or a unit's constants, as a shell lets go an input's (§11.2): the host then collects that process alone. A process that has ended holds nothing.
- What the runtime or the compiled code adds to an operation of the host, a check, a count or a row, costs a fraction of that operation and never a multiple, but where it keeps a promise the host does not make, and then it costs what a bullet below or the operation's section states. It grows with nothing but the operation's own input, but for a load's wait, a restart's, the return of a `restarting` function and a process's return (below), and what §8.7 places for a peer without waiting, which waits in the host's buffer for that peer with no bound, and a burst of processes' ends, each a message to the runtime (below), which wait in its mailbox until it has read them.
- A system process, a socket, a listener, a running program or an open file costs its message where the process holds what the operation needs, and no message where the host answers without one. A listen, a connect and an accept each cost a process of their own beside the message.
- The cost of a load's wait (Appendix E.28), of the return of a process's outermost `restarting` function and of the return of a process's function (§6.3), grows with the messages that wait in the process's mailbox as it begins (§12.9). A `restarting` function costs, as it is entered and as it returns, what lets a supervisor ask the process to restart (§6.9, Appendix E.22).
- A spawn, a monitor, an `Fs.open` and the open of a socket, a listener or a program cost, beside the host's operation, a message to the runtime and its answer, and a process's end a message to the runtime. A `kill` costs a message (§12.9); a message the caller of `kill` sends after it may reach the process before it ends (§6.9).
- A delivery through a wrap, a `Down`'s, an alarm's and the end's, costs a process of its own (§12.9); a subscription to the terminal or to faults costs one process (§12.1, Appendix E.21); and a message to an adapted address from another node than the one that made it costs, on that node, two messages, and a process's start where none waits (§6.5, §12.9).
- A foreign function's return costs its check against its declared type, to the value's depth, and a function that foreign code calls costs the check of each argument and a mark of its process (§8.4, §8.6).
- A check of what foreign code sends to an address (§8.4) costs a process, kept while the check lasts, whose start as the address crosses costs a message to the runtime and its answer, as a spawn does. Each message foreign code sends to the address costs a message on. A check of a process whose node is out of reach is kept at least until that node connects again. While it waits so it costs a second process, a message to the host and its answer, a message for each connection that opens or closes, and one more for that node's connection (§12.9).
- A compute on a peer costs what a spawn there costs and a call's answer; a utilization costs its frame and its answer, the peer reading the host's own counters and scanning nothing; a node's telling costs one frame to each peer every `utilization-interval` and one as a peer connects, and a pick a read of what the node holds and a draw, no frame (Appendix E.27).
- A restart costs, for each other node with a process that monitors the restarting one or whose call on it has not ended, a frame each way (§6.9, §8.7).
- A node's end costs a frame to each connected peer and that peer's answer (§8.7).
- A spawn or a compute whose function the peer lacks costs the crossing of what the peer lacks of its reach and the peer's compile of it, once for each definition on each node (§8.7, §12.7).

  A node holds the code it receives, and the code it loads after its start, as units of the host's beside its build's, for its life but for what §11.2's **What a node holds** lets go (§11.1); each unit adds to the host's counts of module names, export entries, function entries and atoms, which never fall in the host's life (§11.2).
- A record update (§5.6) builds its record anew and writes none in place.
- A raise, a fault's among them, costs the frames the host reads of the stack beneath it, and it reads until it has kept 64 (Appendix E.28). Consecutive frames that return to one call are kept as one and read whole, so a raise beneath a recursion whose call is not in tail position costs the recursion's depth. A primitive that answers the host's raise as a value costs the same: one that refuses an element in `List.map`'s function costs the element's position in the list. A trace shows twelve lines of the frames kept (Appendix E.21).
- A fault costs, beside its raise, the text of its trace, a frame a line, and the line of its report (§11.2, §12.9); a foreign function's raise costs the text of the host's error too (§12.3).
- Memory is the host's. A program that exhausts it ends at once, every process with it: no process faults, no monitor is told, and the host's message is written to standard error (§11.8).
- `Int` has arbitrary precision. A result beyond the host's integers faults with `Fault("error:system_limit")`, a limit of the host met (§7.4).
- Bitstrings are constructed and matched by the runtime's bit syntax (§5.11).
- Unicode's tables, which decide a `Char`'s category and case, and a `String`'s graphemes and White_Space (Appendix E.6, E.5), are the host's, of the version it ships.
- The representation of values is fixed and documented.
- How nodes authenticate each other, the carrier between them with its frames and its numbers (§12.5, §12.6), and the wire format, the runtime's external term format (§12.2), are the runtime's, fixed and documented with it, and the same on every node.
- `Down` carries a reason distinguishable from every other.
- The runtime detects a deadlock (§8.6).
- No compiled code crosses between nodes; a definition crosses as its form (§8.7).
- A node holds its definitions by hash in a *code table*, each with the *unit* that holds it, a compiled module of the host's (§11.1); nothing in a program names a unit, and what crosses between nodes crosses as §12.7 says.
- The runtime detects the loss of a connection on both of its nodes, at once where it is closed. It finds a connection silent within 45 to 75 seconds, and runs the loss once the host has closed the connection (§12.6). It carries messages and keeps addresses as §8.7 says.

## 11. Toolchain

The toolchain is one command, `ern`, whose first word is its job: `ern build`, `ern doc`, `ern format`, `ern run`, `ern test`, `ern shell`, `ern config`, `ern reload`, `ern stop`, `ern unpack`, `ern install`, and `ern uninstall`. `ern --help` and `ern --version` are options. Given with another word, each is refused, `--help stands alone: ern --help, or ern <job> --help`. A job's `--help` given with another word is refused the same way, `--help stands alone: ern build --help`.

Options are long: `--name`, or `--name value` for one that takes a value. An option that names a directory ends in `-root` where the directory's layout gives namespaces (§4.2), in `-dir` where it is a plain directory, and in `-path` where it is a root that may be given more than once. Only a `-path` option is given more than once. `--name=value` is refused with the spelling `--name value`, and so is an empty value. An option given without its value is refused with the spelling the job's usage writes, `--build-root takes a value: --build-root build-root`. `--` ends a job's options: a word after it is an argument, whatever it looks like.

A job writes a refusal of its command line, or of what it was given to work on, on standard error after its name and a colon, `ern build: nosuch.ern: no such file or directory`. A refusal made before `ern` reads its job, of the first word or of a working directory whose name is not UTF-8, is written after `ern:`, `ern: a job is required`. An error at a place in a source is written as §11.5 says, what the shell says at its prompt as §11.2 says, and what a running node says as §12.5 says.

One cause has one text in every job, and the host's words where the host has them; the advice after it is the job's. A refusal of the form of a command line, of its job, an option, the form of an option's value, options given together or the count of its arguments, ends by naming the help, `; ern build --help describes the job`, or `; ern --help describes the jobs` where no job is read, but where its own words name the help or the job that takes the option, and writes nothing after it. An example in the report may leave out what stands before the refusal's own words, and the help named after them.

A command line without a first word, or with an empty one, is refused, `a job is required`. A first word that is no job is refused, and the refusal names the jobs. A `.erc` given first is refused with the job that runs it, `the job comes first: ern run x.erc`. An option a job takes, given before the job, is refused with where it goes, `--load-path comes after the job: ern <job> --load-path`.

A job that runs a program takes a `.erc`. `ern build`, `ern doc` and `ern format` read a source's text, and the shell's `:load` compiles one, a session being where a source is tried. `ern format` takes any number of paths, `ern build`, `ern doc` and `ern test` one, `ern install` one or none, and `ern uninstall` a package's name.

A job given no argument where it requires one is refused with what it requires, `a file or a directory is required`. One given more arguments than it takes is refused with what it takes and how many were given, `one file or directory is taken, and 2 were given`, and `no argument is taken, and 1 was given` of a job that takes none.

A path a job is given that names nothing is refused, `x.erc: no such file or directory`. A link to nothing names nothing, and so does a path through a regular file or through a loop of links (Appendix E.1). Where the host will not say what the path reaches, it is refused with the host's reason, `closed/x.ern: permission denied`.

A job reads a file only where its name reaches a regular file, a link followed, and opens nothing else as a file to read: not a directory, a named pipe, a device or a socket. A job that looks for a module along the load path or for a module's source, and `ern build` or `ern doc` that looks for a file where it writes one, passes over a name there that reaches anything else, as though nothing stood there. Any other file a job reads, one it is given or one it finds as it walks a directory among them, is at such a name a file the job cannot read, and where the job would say the host's reason it says `is no regular file`.

A directory that a walk meets is no such name: it is walked as §11.1 says. Where a job is given such a path as a file to read, it refuses the path where it refuses one that names nothing: `f.ern: is no regular file`.

A job makes each path its command line gives, an argument or an option's value, absolute from the working directory, the one the host names with no link in it, and resolves its `.` and `..` segments without following a link. A `..` at the root names the root, and a `/` that ends a path or stands beside another names no segment. It judges, writes and opens the path as resolved. A refusal names the path as resolved, as §11.5 writes a file.

A value a job writes is written in the escape of the notation it comes from: the job's own, `\xHH`, JSON's, or Ernest's (§2.5) for a fault's cause and for what is typed at the prompt. Each escapes a control character, a bidirectional control and a line or a paragraph separator (§2.1): U+202E is written `\xE2\x80\xAE`, `\u202E` and `\u{202E}`. The job's own writes one in a path, in a word of the command line or in a text read from a file as its bytes in UTF-8, each as `\xHH`: `ern build: a\x1Bb.ern: no such file or directory`, and U+009B is written `\xC2\x9B`. A backslash is written as itself. A value quoted from `ernest.conf` or from a manifest is written as JSON writes it, `"a\u001Bb"`.

`ern` refuses to start in a working directory whose name is not UTF-8. `ern --help` and `ern --version` run in any working directory. A job reads from the directory it is started in only what its command line names or its user asks for, a file, a root, or a module the shell loads. The exception is a package: a job started in one, and given no `--package-dir`, reads its manifest and what the manifest names under `lib`, and `ern build` and `ern unpack` write there, as §11.9 says. Started where there is none, `ern build`, `ern doc`, `ern run`, `ern test` and `ern shell` read the installation's package (§11.9).

A job trusts whoever the host lets write what it is given, the directory it is started in, or the toolchain's own tree, the installation's package in it (§11.9): it holds what it reads to no owner and no mode. The exceptions are three tests: of a root package's directory (§11.9), of a node's configuration directory, its `ernest.conf`, its `startup` and its key, each by its mode and not its owner (§11.2, §12.5), and of `ernest.pid` (§11.2).

`ern` starts the host without the flags, the installation, the code path and the limit of ports the environment would give it, `ERL_AFLAGS`, `ERL_FLAGS`, `ERL_ZFLAGS`, the flags variable named for the host's major release, `ERL_OTP29_FLAGS`, `ERL_ROOTDIR`, `ERL_LIBS` and `ERL_MAX_PORTS`, and writing no crash dump, `ERL_CRASH_DUMP_SECONDS` set to 0 (§11.8), and calls the host's compiler without the options `ERL_COMPILER_OPTIONS` would give it. A program's environment is the one `ern` was started in all the same: those nine, and what the host's own start sets or changes, `BINDIR`, `EMU`, `PROGNAME`, `ROOTDIR` and the head of `PATH`, reach a program as they were given (Appendix E.23). `PWD` is the exception: a program finds it naming the working directory, as the launcher's shell sets it, where it was unset or named another directory. `PATH` names the host, which is the `erl` found on it, and `HOME` the shell's startup file (§11.2).

A word of the command line that is not UTF-8 is refused before the job begins, `ern build: a word that is not UTF-8: n\xFFme.ern`, each byte past ASCII written `\xHH`; an argument of a program is refused as §11.2 says.

A `.erc` a job is given that is no compiled module is refused, `x.erc is not a compiled module`. A `.erc` whose code the host will not load, its code chunk damaged or in a form the host's release does not read, a later major release's among them, is no compiled module to a job that loads it, `ern run`, `ern test` and the shell, nor to `ern build` where it is the `.erc` of one of its sources (§11.1). Any other job takes of a `.erc` only what it reads: `ern doc` its documentation, and `ern build` a dependency's interface.

What the host logs as a warning or worse, a job writes on standard error with the text the host gives it, the time first as §11.2 writes it where the job's lines are stamped, and no blank line after it, and a shell of its own where it writes what a program writes to standard error (§11.2). What a node's host logs is the node's, whichever process logged it, an attached session's among them (§12.1). What the host logged before a job's end is written before the job ends, but where the host ends the job (§10, §11.2, §12.5), where the job ends at once, as at the host's interrupt (§8.6), and where standard error can no longer be written. What the host logs, or a node says (§12.5), once the job's output is flushed at its end is not written.

The host's report of an outcome that the program sees as a value or a fault, or that the job says in a line of its own, is not written, nor are its reports of its nodes (§12.5), nor its report of a `.erc` whose code it will not load, nor what it logs as it ends the job (§11.8), but for the one line that names its reason, which is its message there, `no more index entries in atom_tab (max=1048576)` at the atoms (§11.2). Its reports of a module's `on_load` function that failed, and of a module's file it refuses, are written (§12.3). The emulator's own reports, a refused file's among them, reach the host's logger after the emulator makes them, and one it makes as the job ends may not be written.

A failure of `ern` itself is a defect of the toolchain, and it is reported on standard error with the host's stack. The host's termination or hangup ends a job at once, and a run once the runtime has stopped as §8.6 says (§11.8); a hangup to a node started with `--config-dir` is a reload (§8.6). A job whose standard output or standard error can no longer be written (§12.1) writes nothing more to the stream and ends at once; a run in progress ends as §8.6 says (§11.8). A stream closed as the job begins is one that can no longer be written.

A file a job writes is written whole or not at all: a job that ends as it writes leaves the file as it was. That is said of a job that ends while the machine runs. No job waits for what it writes to reach the disk, and what a file holds once the machine itself has ended, at a loss of power, is the file system's.

A link where `ern build` or `ern doc` writes a file is replaced by the file, and so is a named pipe, a device or a socket. A link to the module `ern format` lays out, or to the `ernest.conf` that `ern config --peer-dir` writes, is followed. Two jobs that write one file at once leave it as one of them wrote it. A file its owner may not write is not replaced: the job refuses it, `x.ern: permission denied`, and writes nothing beside it. A file whose directory the job cannot write a file into is refused with the directory, `closed: permission denied, and m.ern is written whole by a rename there`.

The toolchain's manual page, `ern(1)`, is this section, rendered as §11.4 renders a manual page: each job's usage line as its SYNOPSIS, this section with §11.1 to §11.6 and §11.9 as its subsections as its DESCRIPTION, and §11.7 and §11.8 as its OPTIONS and EXIT STATUS.

### 11.1 `ern build` (compiler)

`ern build [--source-root src-root] [--build-root build-root] [--load-path dir]... [--emit-erl] [--verbose] file.ern | src-dir` compiles a module to `file.erc`, or every module under `src-dir`, as below. That file carries these, and dependent modules are checked against them:

- the inferred types of the module's exported declarations;
- each exported alias, its parameters and its body, each alias the body names written as its expansion (§3.12);
- the name of each type and each alias it keeps private, and the names of the constructors of each private type it does not carry whole, by which a dependent refuses them as private (§11.5);
- each function's requirement (§4.9);
- which of them are values rather than functions (§4.6);
- the private types its exported declarations name, a mailbox type an exported function receives and a type an exported abstract type's fields name among them, and those theirs name, by which a dependent describes a value of each where it is printed or checked (Appendix E.1, §8.4) and which it cannot name (§4.2).

A module depends on each module a qualified name in its source names, and on each module that declares a type the interface of a module it depends on names; the compiler checks it against the interfaces of them all, and the `.erc` records them.

The `.erc` records beside the interfaces, compressed, each definition's *canonical form* and its hash (§8.7), the form and its version as Appendix H states them, and beside the form a binding's name and the lines of its source, which the hash leaves out. The interface holds the hash of each of the module's definitions by its qualified name, by which a dependent's forms name it, and marks each foreign declaration; it holds too, for each function, the bindings and the foreign declarations its reach names (§8.7), which a dependent's reaches take in.

A lambda or a local `fn` that a `Peer.spawn` or a `Peer.spawnMonitored` starts, or a `Peer.compute` or a `Peer.computeAnywhere` runs, is compiled, beside its use, to a function of the module that takes the values it captures, in the order the spawn frame carries them (§12.6). The module lists every function for the code table by its identity, these among them, each with the bindings and the foreign declarations its reach names (§8.7), exports the functions its module exports, and exports every binding's getter, through which a received definition (§8.7) reads a binding of its module where the node holds it with its value.

A unit adds one name to the host's, its own (§10), and names its functions by their position in it: its definitions in the order of their forms, a type taking a position though it has no function, then its foreign declarations in the order written. The function a lambda or a local `fn` that a spawn starts or a compute runs is compiled to is named by its definition's position and its own (Appendix H). The interface holds the position of each function a dependent may name, by which the dependent's code calls it. The interface of a module of the standard library holds too the host's module and function that each of its exported foreign declarations names (§8.4).

A call of a foreign function of the standard library's, written or through a pipe, is compiled to a call of the host's function its declaration names, with no call of the declaration's own function between them. Its arguments reach the host as they are, its return is not checked (§8.4), and a raise in it faults as §12.3 says. A call of `compare` at `Int`, `Float`, `String`, `Char` or `Bool` (§3.10) is compiled to the host's comparison of its two operands. A program's foreign function, and a library's (Appendix G), is called through its declaration's function, which checks its return (§8.4).

A top-level binding whose initializer is a constant (§4.6) is compiled to that value where it is read, `[#(1, "a")]`, and not `1024 * 1024`; any other is read from the value its initializer gave (§8.5). The interface holds the value of each such binding a dependent may name, which the dependent's code holds.

The compiler makes a unit from its definitions' forms and what the module adds that is no definition's, the source's lines beside them, which give its code its lines and its spawn sites theirs (§6.9); a definition that arrives (§8.7) is compiled so from its code frame (§12.7). A build's units are one per source module. A node reads the units of its build that it takes (§4.2) from its build directory, and one started with `--config-dir` the shell's from `ern`'s (§11.2), at its start and never after; a compiled module reaches it after its start through `Code.load` (Appendix E.28) or a shell's `:load` (§11.2) alone. A node reads a definition's form from its `.erc` when a peer first asks for it (§8.7); where the `.erc` has been written over since the node started, the spawn fails with `Other`.

The `.erc` carries the module's documentation too: every doc block of §2.2, each declaration's signature, and each function's parameter list as the module writes it. On the BEAM that is the EEP 48 `Docs` chunk, which the host's own documentation tools read. It also records the path from `build-root` to its source, the digest of its source, and the module each qualified name in its source resolved to (§4.2).

Given `src-dir`, `ern build` compiles every `.ern` under it in dependency order, each module after those it uses and otherwise in the order of their paths, mirroring the source tree into `build-root` and creating directories as needed. A cycle among the modules (§4.1), through the load path's modules as among the sources, is reported with the modules in it, and no build holds one. A module that does not compile does not stop the others: every module is compiled but one that uses a module that failed, and every failure is reported. A module so left uncompiled is reported in a line of its own, `Main is not compiled, since it uses Util, which failed`.

A module is recompiled in these cases, and otherwise found current:

- its source, or the path from `build-root` to it, has changed;
- the interface of a module it depends on has changed;
- the hash of another module's definition that its forms reference has changed;
- a qualified name in its source would now resolve (§4.2) to another module, or to none, than its `.erc` records;
- an interface of the standard library has changed;
- it was compiled by another build of `ern`, another version or the same version's code changed;
- its `.erc` is no compiled module (§11).

A change confined to a dependency's bodies recompiles only a dependent whose forms reference a definition whose hash the change changed.

A module outside the source root is read from its `.erc` under `build-root`, then under each `--load-path` root, then under the build of each named package (§11.9), and then under the build of each library of the toolchain's own (Appendix G), found by namespace as §11.2 finds it. Cross-module references link at load, against the `.erc` files so found.

A module whose source the source root holds is the source root's, compiled or not, and no module of its namespace under a later root is found for it (§4.2), a named package's namespace aside (§11.9). Of the source root's modules a build compiles the sources it is given and no other. A module of the source root that is not among them, and on which one of them depends, is read from its `.erc` under `build-root`. Where its source has changed since that `.erc` was compiled, the module that depends on it fails as a module that does not compile fails: `build/util.erc was compiled from src/util.ern, which has changed since; compile Util again first`. Where `build-root` holds none, it fails so too: `no module Util, which Main uses: build/util.erc: no such file or directory; compile Util first`.

A `.erc` that holds another namespace than the build names is not written over. A build given no `--source-root` refuses it and names the source root that the `.erc`'s path and the namespace it holds give: `src/geo/shape.erc holds Geo.Shape, not Src.Geo.Shape; build with --source-root src, Geo.Shape's source root, or remove src/geo/shape.erc`. Where the path does not end in that namespace's segments, the advice is the removal alone. A build given `--source-root` refuses it and asks for its removal: `src/geo/shape.erc holds Src.Geo.Shape, not Geo.Shape; remove it to build Geo.Shape there`. A `.erc` found for a module the build uses that holds another module is refused as `ern run` refuses one (§11.2); a build given no `--source-root` gives it the advice above instead, the source root or the removal.

The namespace a `.erc` holds is tested before its staleness. A `.erc` is stale when the path it records, taken from the root it lies under, names a source under the source root that is not there. A stale `.erc` is not read: a module that uses it is an error, `no module Util, which Main uses: build/util.erc was compiled from src/util.ern, which is not there`.

`--emit-erl` writes the module's Erlang source as `.erl` instead, for reading, each function under a comment that names its definition; it carries no interface. Its first line is a comment that names the module's source by its path, as §11.5 writes one, `%% Generated by ern build from src/net/http.ern`.

`--verbose` writes on standard error, a line each as it decides them, what the build decides without saying:

- the source root and the build root it took, `source root src` and `build root build`;
- each module it compiled, with its source and the file written, `compiled Net.Http from src/net/http.ern to build/net/http.erc`;
- each module not among its sources that it read, with the `.erc` found for it, `read Ets from build/libs/ets/ets.erc`.

A module found current is not named. A path is written as §11.5 writes one. Without the flag a build says nothing but its errors; with it or without, it writes on standard error each stale `.erc` it removed, a line each, `removed build/old.erc`.

In a root package (§11.9), `--verbose` writes after the build root the manifest it read, `manifest package.conf`, and each named package it put on the load path, with the version its `VERSION` holds, or `no version`, and, where `lib/epx` is a link, its target, taken from `lib` with no further link followed, and where the package stands in the installation's package, its directory, each written as §11.5 writes a path: `package epx 0.2.1`, `package leaf 1.3.0 at /home/ada/src/leaf`, and `package epx 0.3.0 at /usr/local/lib/ernest/build/package/lib/epx` under `manifest /usr/local/lib/ernest/build/package/package.conf`.

**Source root.** Each file's namespace comes from its path under the source root (§4.2). `--source-root` names it. Without it, a path under the standard library's or the shell's source root (§4.2) uses that root, and a path under the root package's `src` uses that `src` (§11.9). Otherwise single-file mode uses the current directory, and directory mode uses the directory passed to `ern build`. In single-file mode without `--source-root`, a file's namespace is its path from the current directory: `ern build net/http.ern` compiles `Net.Http`, and `ern build app/net/http.ern` compiles `App.Net.Http`.

Output mirrors the source root, not the directory argument: `ern build --source-root src --build-root build src/net` writes `src/net/http.ern` to `build/net/http.erc`, not `build/http.erc`. `build-root` defaults to the source root, and for each of the toolchain's own source roots (§4.2) to its build root beside the toolchain, where its modules are built, and to the root package's `build` where the source root is its `src` (§11.9).

**Path shape.** The name of each `.ern` file compiled, and of each directory between it and the source root, is one or more words joined by single `_`, a word being a lowercase letter followed by lowercase letters and digits: `http`, `httpv2`, `ordered_set`. Extensions are `.ern` and `.erc`.

A path that breaks the rule is an error, and so is `http_2`, whose second word begins with a digit, or a `_` that does not stand between two words; the root itself and files that are not modules are not checked. The error names the file by its path from the working directory, ``src/Net/http.ern: path component `Net` must be lowercase``, and in directory mode fails that file alone, as a module that does not compile does. In single-file mode, a directory that breaks the rule is refused with the source root that leaves it out of the namespace, the deepest such directory: ``tA/main.ern: path component `tA` must be lowercase; --source-root tA leaves it out of the namespace``. A file whose name does not end in `.ern` is refused, `notes.txt does not end in .ern`.

In directory mode, a file or directory under `src-dir` whose name begins with a dot is not a module and is passed over, as an editor's lock file `.#http.ern` is. So is a symbolic link to a directory. A link to a file is read as that file, and is a module at the link's path. A name that is not UTF-8, of a `.ern` file or of a directory that holds one, is an error, `a name that is not UTF-8: src/n\xFFme.ern`, its bytes written as §11 writes those of a word that is not UTF-8.

A `.ern` under a directory that the job cannot read, a link to nothing among them, is an error with the host's reason, `src/closed.ern: permission denied`, and fails that file alone, as a module that does not compile does. Where its path breaks the shape, it is not read, and the shape's error is its only one. A directory under `src-dir` that the job cannot read is refused with the host's reason, `src/sub: permission denied`, and nothing is compiled.

**Names the host holds.** The host holds a name of at most 255 characters. A module's Erlang name is `ern@` and its path under the source root, `.ern` dropped and `@` for `/`: `net/http.ern` is `ern@net@http`. A module whose Erlang name is longer is an error at its file: ``the module's Erlang name, `ern@` and its path, is 265 characters long, and the host's names are at most 255``.

`ern build`, `ern doc`, and the shell's `:load` and `:reload` refuse a module whose namespace is that of a module of a library of the toolchain's own (Appendix G), and whose source lies outside that library's source root, where a module the job takes (§4.2), of a library of the toolchain's own, that library's among them, or of a named package (§11.9), depends on the library's module. `ern build` and `ern doc` test every module of the sources they are given, one found current among them, and `:load` and `:reload` every module they take, a compiled form among them; `ern doc` given a `.erc` tests none.

A module so refused fails as a module that does not compile fails: in `ern build` and `ern doc` that file alone, and in `:load` and `:reload` as §11.2's **Loading and reloading** says. The test comes before the module is compiled, and a module it refuses is not compiled: its refusal is its only error.

The refusal names the library or the named package of one module that depends on the library's module, the first in the load path's order (§11.2), and ends with the file to rename: `ansi.ern: Ansi hides the library Ansi, which the library Markdown uses; give ansi another name`, and `src/base64.ern: Base64 hides the library Base64, which the package server uses; give base64 another name`. A named package's modules are those of its build as the job finds it, which `ern build` builds first where the root package is not the installation's (§11.9).

`ern build`, `ern doc` and the shell's `:load` refuse a file one of whose namespace's segments is taken (§4.2), naming the first such segment, whose it is, and the part of the path to rename, a file or a directory, as written: `app/io.ern: Io is the standard library's namespace, and no segment of a module's; give io another name`, and `ernest/shell.ern: Ernest is the toolchain's namespace, and no segment of a module's; give ernest another name`. A segment two take is named the prelude's. The file fails alone, as a module that hides a library's does.

A member's name, as the unit lists it and its documentation keys it, is its type's name and its own joined by `.`: `Vec.+`. A member whose name so joined is longer is an error, a foreign member and a derived `compare` (§3.5) among them. A `foreign fn` whose implementation (§8.4) names a module or a function longer than the host holds is an error, and so is one whose implementation names a unit, a module `ern@` and a path.

**Cleanup.** After a successful directory-mode compilation to `.erc`, `ern build` removes every stale `.erc` from the mirrored build subtree, and each directory of the subtree that the removals leave empty. Nothing else is removed, but a stale compiled module at a named package's namespace (§11.9): not a `.erc` whose source lies outside the source root, nor one this build of `ern` cannot read, nor a directory that was empty before, nor `build-root` itself. The sweep passes over each name that begins with a dot, each symbolic link, and a `lib` that stands beside a `package.conf` (§11.9). `ern build --source-root src --build-root build src/net` sweeps `build/net/` and leaves `build/main.erc`. Single-file mode does not sweep.

### 11.2 `ern run`, `ern test`, and `ern shell` (runner)

`ern run [--config-dir dir] [--load-path dir]... [--libs-dir dir] [--package-dir dir] [--main name] [--verbose] [file.erc [argument]...]` loads the module and, on demand, the modules on the load path. They are found by namespace: `A.B.C` is `a/b/c.erc`, each segment written as its file's name is (§4.2), `OrderedSet` as `ordered_set`. A type-member reference `A.B.C.T.member` is found through the interface of `a/b/c.erc`, the module that owns `T`. A cycle among the modules a program uses is refused as `ern build` refuses one (§11.1), before anything runs.

The runner starts the system processes (§8.2) and calls the entry point (§8.1): the `export fn main` of the loaded module, or the function of that module that `--main` names, by its name alone, `--main check`. A qualified name is refused with what to write, `--main takes the function's name: --main check`, and any other word that is no name with the form, `--main name`. A compiled form another build of `ern` wrote, another version or the same version's code changed (§11.1), is refused before anything runs, naming the file, `ern run: main.erc: compiled by another build of ern`; `ern test` refuses one the same way. `ern run` runs a compiled form as it stands and reads no source.

The load path holds the standard library and the root of the loaded module: the directory reached from the module's file by going up one directory per segment of its namespace. `--load-path` adds a directory, and `--libs-dir dir` the `ebin` directory of each application under `dir`, in the order the options are given. After them stands the root package's `ebin`, and then the build and the `ebin` of each named package, in the manifest's order (§11.9). Last stands the build of each library of the toolchain's own (Appendix G), a root each, in the order of their directories' names, and a program names none of them. Where a named package's namespace is found is §11.9's.

An application's directory under `dir` is named `name` or `name-version`, the version digits separated by dots, as the host lays its applications out, and holds the directory `ebin`; one with no `ebin` adds nothing. The `ebin` directories a `--libs-dir` adds stand in the order of their applications' directory names, by code point. A directory's application is its name up to its first `-`, as the host names it: `foo-1.0` and `foo-bar` both hold the application `foo`. The host finds an application's `priv` beside its `ebin`, and so too beside a directory named `ebin` that `--load-path` names, whose application is named by the directory that holds it; a `--load-path` directory of another name has none. Two or more directories of one application's name under `dir` are refused, naming them: `lib holds more than one directory of the application foo, foo-1.0 and foo-1.1, which --libs-dir names`.

`--verbose`, of `ern run` and `ern test`, writes on standard error the manifest the job read and each named package it put on the load path, as `ern build`'s does (§11.1), and a line for each module the job reads, the standard library's and the shell's aside, with the file it read, `read Main from build/main.erc`, as it reads it. Under `--config-dir` every module of the load path is read so at the start (§8.7). A path is written as §11.5 writes one, and standard output stays the program's.

Under `--verbose`, `ern run` writes too, once the program's end has ended its processes (§8.6), how many it ended, `the end ended 3 processes`, and `the end ended 1 process` for one.

`--config-dir dir` starts the run's node with `dir` as its configuration directory (§8.3, §11.3), whose `ernest.conf` gives it its peers. `ern test` and `ern shell` take it too: `ern test --config-dir dir` runs the tests on such a node, and `ern shell --config-dir dir` is one like any other, whose inputs find, call and send to its peers' services (§8.7). Such a node that cannot read a module of its load path at its start is refused, `ern run: build/util.erc: permission denied`. One whose load path holds a file that holds another module than its path names is refused with advice of its own, `build/main.erc holds Main, not Build.Main; remove it, or keep a build root outside the program's root`, and where the file's path does not end in the segments of the module it holds, with the removal alone, `build/moved.erc holds Extra, not Moved; remove it`.

A function typed at the shell has a hash as any definition has (§8.7), and a spawn or a compute of it on a peer carries it, with its reach, to a peer that lacks it, as a definition of the build crosses (§8.7); its form is kept beside its code for that, as a received definition's is (**What a node holds**). A service at a type the session declares names that type by its hash, as any service does. `:load` and `:reload` work in a shell started with `--config-dir` as in any.

`ern run --config-dir dir` with no `.erc` starts a bare node (§8.7), whose load path is the standard library, the directories `--load-path` and `--libs-dir` add, the root package's `ebin` and the named packages' builds and `ebin` directories (§11.9), and the toolchain's libraries, and `ern shell --config-dir dir` with no `.erc` is a bare node with a prompt (§8.7). `ern run` with neither a `.erc` nor `--config-dir` is refused, `a .erc is required, or --config-dir for a bare node`.

A module compiled against another interface of a module it uses, or against another standard library, is refused before anything runs: `Main was compiled against another Geo.Shape; build Main again`. Where that module is a library's or a named package's, and the module found for a library's module it uses is not the one that library's build holds, the refusal is §11.1's, naming the file found: `ern run: build/ansi.erc: Ansi hides the library Ansi, which the library Markdown uses; give ansi another name`. `ern test`, `ern shell` given a file, and `:load` refuse it the same way.

A file at a module's path that holds another module is refused before anything runs too, `build/geo/shape.erc holds Src.Geo.Shape, not Geo.Shape; remove it, and build Geo.Shape from its source root`, and so is a file given at a named package's namespace or under it, outside that package's build, as §11.9 refuses one found there, `ern run: build/epx.erc: Epx is the package epx's, which package.conf names; give epx another name`, and one given in a named package's build at any other namespace, `ern run: lib/epx/build/tool.erc holds Tool, and the package epx provides Epx and what stands under it`. `ern test`, and `ern shell` given a file, refuse each the same way.

A module the load path lacks is refused before anything runs too, with the module that uses it, `no module Util, which Main uses, on the load path`, by `ern test` and by `ern shell` given a file as by `ern run`. Where the job was started outside any package and given no `--package-dir`, a directory the file stands under holds `package.conf`, and the refusal ends in nothing else, it ends with what the job read and the nearest such directory, each path as §11.5 writes it: `no module Leaf, which App uses, on the load path; started outside any package, ern run read the installation's package, and --package-dir app reads the one app/build/app.erc stands in`, the job naming itself, and `read no package` where the installation holds none.

The words after `file.erc` are the program's, `Os.arguments` (Appendix E.23), even one that begins with `-` and a `--` among them; an argument that is not UTF-8 is refused before anything runs, `ern run` naming it by its position.

An Erlang module that a `foreign fn` names (§8.4) is the host's own, a module of an application the host's installation holds, the toolchain's among them, or a `.beam` file of that name in a directory of the load path; the host's own is found first. The toolchain's modules are its own Erlang and the Erlang modules of its libraries (Appendix G), each beside its library's `.erc`, and a `.beam` of such a name in another directory of the load path is not found. The working directory is such a directory only where it is a root of the load path. The path-shape rule of §11.1 applies to every `.erc` opened as a module and to each directory between its load-path root and it. Other files are not checked.

`ern test [--config-dir dir] [--load-path dir]... [--libs-dir dir] [--package-dir dir] [--verbose] file.erc | dir` runs every top-level `let` of type `Test.Case(m)` in the module (Appendix E.24), exported or not, one at a time in the order the module declares them, each in a process of its own whose mailbox type is `m`, an `m` left open being `Never`, as §8.1 has it for an entry point. The test's name alone is its process's spawn site (§6.9), and the entry process's is `the tests of` and the module's name, `the tests of Ini`.

`ern test` refuses, before anything runs, a module whose source, the one its `.erc` records, has changed since the `.erc` was compiled: `build/doubles.erc was compiled from src/doubles.ern, which has changed since; compile Doubles again first`. It refuses so one whose source is not there, `build/doubles.erc was compiled from src/doubles.ern, which is not there`.

The module's initializers (§8.5) run first, in the entry process, which then runs the tests; a service binding among them starts its service and offers it as under `ern run` (§6.5, §8.7). It prints each test's line as the test ends: the test's name with `passed`, with `failed` and the text of `Test.Failed`, with `faulted` and the cause, followed by what follows a cause in `ern run`'s line (below), or with `killed` where the test's process is killed.

`ern test` runs the module's doc examples too (Appendix E.0 shape rule 6), after its tests, each as a case named by the declaration it documents and the example's number among that declaration's, `List.take example 2`, a member's by its heading (§11.4), `List(a) <> List(a) example 1`, and the module's own as `module List example 1`. The module's own run first, then each declaration's in the order the module writes the declarations.

An example's declarations are the longest run of its first paragraphs, its lines between empty lines, short of its last paragraph, that parses as a module's declarations, and the paragraphs after them are its body; where no run parses so, the whole example is its body.

An example is compiled as those declarations and a function whose body is the rest, in a module of its own that uses the module, a private declaration's inside its module, and fails with the diagnostic's place and its message where it does not compile, the line the module's source's, as a frame's is (below), and the column the example's own, ``Stock.changed example 1: failed: 4:5: `after` is a reserved word, and names nothing``. The example's module may name any module the module's build root or the load path holds, as a module may (§11.1). A private declaration's example is compiled with its module's source, the one its `.erc` records. A module of its own stands directly under the root and holds no module, so a qualified name in the example resolves at the root, and one compiled inside its module resolves from the module's namespace (§4.2).

An example whose last line is `// => v`, on a line of its own, runs in a process whose mailbox type is that of the function it is compiled into, an open one being `Never`, as a test runs, and fails where `Io.show` of its value is not `v`, `expected v, got w`, which says where the two differ as `Test.equal`'s failure does (Appendix E.24). One without that line is compiled and not run, and its case's line says `compiled` where it compiles.

A case passes where its line says `passed` or `compiled`. A job that ran a case, and that no refusal or signal ended, writes last on standard output one line that counts its cases and those that did not pass, `14 cases, 2 failed` or `1 case, 0 failed`, and the faults §11.8 counts that stand in no case's line, `14 cases, 0 failed, 1 fault outside a case`.

A trace names a frame of an example's own code by its case and the line of the module's source the frame stands at, `Ex.f example 1:5`, and holds no frame of the function it is compiled into.

Each example runs as a program of its own (§8.5) in an empty directory of its own, made for it under `TMPDIR`, or `/tmp` where it is unset or empty, and removed after it; the modules the example names are initialized in that directory, and `Os.workingDirectory` (Appendix E.23) names it. An example whose program ends before the example returns, an initializer faulting among them, fails with `faulted` and the cause, and the next example runs; a signal, or a stream that can no longer be written, during an example ends the module's run. The examples run are the fenced `ernest` blocks of the module's doc blocks (§2.2).

A deadlock while a test runs (§8.6) is that test's fault, its report carrying §12.4's lines of the waiting processes beneath the trace as `ern run`'s does, and the run goes on with the next test; under `--config-dir` a test that waits forever is not found (§8.6). Every other fault is reported on standard error as `ern run` reports it (below); a test's own fault, one that stood as the test returned among them, whatever it returned (§6.3), and the end of an example's program (above), is reported by the case's line, its trace beneath it. A module with neither tests nor examples prints `no tests`. A module two of whose tests have one name is refused before any test runs.

As a case's process ends, every process the case started, directly or through one it started, is killed (§6.9); one it spawned on a peer runs on there, as at the program's end (§8.6). A case has ended once its process and each of those have ended.

Under `ern test` the line of a fault of a process a case started, directly or through a process it started, ends by naming the case, after everything else the line names, the name written as a string literal is (§2.5): `, started by the case "via a helper"`. A process the initializers started has its plain line.

Given a directory, `ern test` runs the tests of every `.erc` under it, the files found by the walk that finds `ern build` its sources (§11.1), in the order of their paths. Each module is run as `ern test file.erc` runs it, from its own root (above), as a program of its own, with the module's name on a line before what its run writes. So the directory may hold several roots, a copy of a build whose recorded paths still reach its sources among them, and a directory between it and a module's root is held to no shape.

Under `--config-dir` the runs are one node, which keeps its connections between them. Between two runs it tells no peer how busy it is (Appendix E.27), a peer's find, spawn, compute or utilization that arrives answers `Unreachable`, and a message to an adapted address of the node is dropped. There a unit is held for its run and not the node's life (**What a node holds**), and an adapted address made by an earlier run is dead, as one made by an earlier start of the node is (§8.7): a message to it is dropped.

A module with neither tests nor examples is passed over and not run, and a directory with none prints `no tests`. A module that cannot be loaded, that the job refuses for its source (above), or two of whose tests have one name, ends the job at its turn, as it ends `ern test file.erc`.

The runtime writes on standard error, unasked:

- a fault of a process;
- a node's connections and their loss, a spawn a peer asked for that the node did not start and a frame it could not read or deliver (§12.5);
- a limit of the host's that its loads near;
- the end's wait for the subscribers of `Os.subscribeTermination` and a subscriber it waits for no longer (§8.6);
- the host's failure that ends the program;
- what the host logs as a warning or worse, as §11 says.

It writes nothing of a program's own act, a message dropped among them, and nothing else the host says of itself.

`ern run` reports every fault of every process the runtime started, the system processes, its own and those `Test.faults` started (Appendix E.24) excepted (§6.9), on standard error, as it happens, while the program runs and while its end waits (§8.6), a line each: the process of its spawn site and the cause of §6.9, `the process of Counter.worker:23 faulted: division by zero`, `faulted, restarted:` before the cause where the process restarts (§6.9). The entry process's line names its entry point alone, `Hello.main faulted: division by zero`, and an initializer's is §8.5's.

After the cause the line names, in this order, the callee's site where the fault was carried from a call (§6.6), `, the fault of the callee Ledger.start:6`, or where the cause says how the callee ended, the site as a `Down` gives it, `the process of Shop.till:62 faulted: callee was killed, the callee Ledger.start:6`, nothing where the site is empty, as a callee's of another node is, and the peer where the fault was carried from a compute (§8.7) or from a callee of another node (§6.6), `, on the peer p`, as the fault's report gives them (Appendix E.21), and the peer whose spawn or compute started the process (§8.7), `, spawned by the peer desk`, a peer the configuration no longer lists named by its key's digest as §8.7's lines name one, `, spawned by the node` and the digest.

A term of the host's that a cause or an `Other(text)` holds as the host writes it, a host error's reason among them (§7.4, §12.3, Appendix E.1), stands on one line, as `~0tp` of the host's `io_lib:format/2` writes it. The cause is written in Ernest's escape (§11), a line feed as `\n`; `ern test` and the shell write a cause so too, and `ern test` a test's name.

Where standard error is neither a terminal nor the stream the environment's `JOURNAL_STREAM` names, each line begins with its time, a fault's being its report's `time` (Appendix E.21), in UTC as RFC 3339 writes it, to the millisecond: `2026-09-27T14:22:11.836Z the process of Counter.worker:23 faulted: division by zero`. Beneath the line it prints the fault's trace (§7.3, Appendix E.21), a frame a line, indented by four spaces, and beneath a fault a compute carried from a peer (§8.7) the trace that crossed with it; the cause a program sees in `Down` (§6.9) is the text alone. A system process's fault is not reported. The report is the runtime's own subscriber of `Process.subscribeFaults` (Appendix E.21). A killed entry process is reported on standard error by its site and `killed`, in a line written as a fault's is, its time first where the lines are stamped: `Main.main killed`.

A line a program writes with `Io.log` (Appendix E.1) begins with its time where those lines do, the time `Io.log` was called. Nothing else a program writes is changed.

The host limits what one runtime loads in its life, and gives none of it back; the limits are the host's, as OTP 29 sets them: 65,536 module names, 524,288 export entries, one for each function a module exports or calls in another, 524,288 function entries and 1,048,576 atoms. Each time the runtime loads units, a program's at its start and the shell's at each input, `:load` and `:reload`, it reads how much of each the host has used, and where one has reached four fifths of its limit it says so on standard error, once for each limit in the host's life, which under `ern test` over a directory spans every module's run, written as a fault's line is: `the host has used 52429 of its 65536 module names, which it never gives back`.

Where the program's end waits for subscribers (§8.6), the runtime says:

- how many and which, once, each by its spawn site, `the end waits for 2 subscribers: Counter.counter:7, Log.writer:3`;
- one that subscribes while the end waits as it is told, `the end waits for Store.late:9 too`;
- each subscriber as it answers, ends or restarts before it answers, `the subscriber Counter.counter:7 answered`, `ended without answering` or `restarted without answering`, and one whose delivery was killed `is no longer waited for` (§8.6);
- a wait an `Os.exit` or a termination cut short (§8.6) with each subscriber whose answer the end had not taken, `the end was cut short, 1 subscriber unanswered: Counter.counter:7`, the interrupt leaving no time for a line.

Each is written as a fault's line is. A line names its subscribers in the order they were spawned.

The end may take an `Os.exit` or a termination before an answer given before it, so `the end was cut short` may name a subscriber that answered, one that answers and then calls `Os.exit` among them.

`ern shell [--config-dir dir] [--load-path dir]... [--libs-dir dir] [--package-dir dir] [--source-root src-root] [--main name] [--attach name] [file.erc]` runs an interactive shell with every loaded module in scope. `--source-root` names where the shell finds a module's source, by default the root package's `src` where the shell reads a manifest and the package has one (§11.9), then, for a shell given a file, the root of the loaded module (above) where that root holds the source the file records (§11.1), and the working directory otherwise, and `--attach name` attaches the shell to a listed peer (**The attached shell**).

In the shell, but for an attached one (**The attached shell**), and under `ern test`, `Os.arguments` is the empty list. `Os.exit` in a process a session started (§12.1), and in any process under `ern test`, faults its caller, as Appendix E.23 says, and ends neither the shell nor the run of the tests; from a process of the shell's own it ends the shell with its status (§11.8), and any other process on the shell's own node it faults too, one a peer spawned there among them. A *process of the shell's own* is a session's own process on the shell's own node, an input's process aside (**The attached shell**).

#### 11.2.1 The shell

The shell is the entry point (§8.1), but in an attached shell, where it is a process spawned on the node (**The attached shell**). A file's entry point is spawned beside it, so §8.6 ends the program when the shell ends, not when that entry point returns; `--main` then names the function to spawn. That entry point is a process the session started (§12.1). A file without an entry point, and without `--main`, is loaded and nothing is spawned. `--main` without a file is refused.

The terminal is the shell's, at a terminal and in line mode alike: `Terminal.subscribe`, `Io.readLine` and `Io.read` from any other process fault with `Fault("the shell holds the terminal; run the program with ern run to give it the keyboard")`, and the terminal's interrupt reaches the shell as a key rather than ending the program (§8.6). A deadlock is not detected while a shell holds the terminal.

The shell ends by `:quit`, by `C-d`, or at the end of its input. Before it ends it writes every fault reported to it until then; a process that still runs ends with the program (§8.6), which is no fault. In line mode what programs write to standard output and to standard error, and what the shell says, goes to standard output in the order written, as all of it goes to the screen at a terminal; a fault reported while the shell waits for a line is written before the next prompt.

#### 11.2.2 Inputs

The shell's prompt is `> `, and each line of an input after its first stands under `... `. An input is taken without the whitespace at its ends (Appendix E.5). Each input is checked, compiled as a module of its own, and run in a process of its own. An input whose first token is `type`, `export`, `abstract` or `foreign` is read as an expression where that token ends the input or the token after it can continue an expression that begins with a name, as in `type` and `type.size`, and as a declaration otherwise (§2.4). Where the token after it is `=` or `!`, the declaration's refusal has the help that token has after a name (§11.5).

An input may declare what a module may, and every declaration it makes is the session's, so `export` at the prompt adds nothing, and an `abstract type` there needs none. What it declares is named as the session's in its form whatever input declares it (Appendix H), and a type declared again with its hash unchanged is the type it was, abstract or not and deriving `equality` or not as the later declaration writes it. An `abstract type` keeps its constructors to the input that declares it (§4.4).

A `let` at the prompt is typed as a `let` in a block is (§4.6), not as a top-level `let`, and stands alone in its input. It binds no constant (§4.6), whatever its initializer. Its pattern binds each name it contains, as in a block, and `let _ = e` runs `e` and binds nothing. A name it binds is a binding of the session's node, read where the code that names it runs: a function that names it runs on no peer (§8.7), whereas a block's local that a lambda captures crosses with it (§3.11).

A `let` with `<-`, `let p <- e`, takes `e` apart as in a block (§5.5), the session standing for the block's rest: on `Right(v)` or `Some(v)` its pattern binds `v`; on `Left(err)` or `None` its pattern binds nothing, and the input shows that value and its type and binds it to `it`, at the `Either` or `Optional` type, as an expression's value is shown and bound.

An effect variable left in the type an input gives a name, `it` among them, is closed as §4.6 closes the type of a top-level `let` that is not generalized: one that stands in no value position and is not process-only is none where it stands as a function type's effect, and `Never` where it stands as a type argument. With `fn twice(f) = #(f, f)`, `let p = twice(fn(x : Int) = x)` gives `p` the type `#((Int) -> Int, (Int) -> Int)`.

An input that binds a name whose type the input itself does not settle is refused at the whole binding, with a help line naming an annotation that settles it or a `fn` declaration. Where the input binds one name to an address, the help names the binding's annotation, `let p : Address(T) = ...`, and, where the binding's right side is a spawn, the mailbox type the spawned function may declare instead, `receiving T`. An expression's value is bound to `it`, except where the input does not settle its type, which leaves `it` as it was, and the shell says so beneath what it printed, `` `it` is unchanged: this input did not determine the type of its value ``.

The session counts what is entered at the prompt, an input or a command, from 1, and a diagnostic names a typed input as the file `input 3`, its count after the word. Bindings survive a fault or an interruption in an input. The session keeps an input's code while the session runs where the input declares, or builds a function value, which may be held anywhere; one that does neither is let go once its answer is in, an expression's once a later expression binds `it` and no input the session keeps reads it. The unit of an input that the interrupt or the host ends (§6.9) is let go at the next answer.

The process of an input that binds a name lives while a name it bound is in scope, and ends when the session lets the last of them go, by `:forget` or by a later input that binds or declares the name (**Scope**), or when the session ends; an expression's process ends as it answers. A listener, a socket, a running program, an open file or a table that an input opens, or a process it starts to end with the input's own, is owned by the input's process (Appendix D, E.17, E.18, E.21, E.23), and ends with it, but for a socket or a running program given to a process that lives on. Where a later input or `:forget` ends the process, the session says each it owned, by its site, `Tcp.listen ended with l`.

An input that faults answers with `fault: ` and the cause, its trace beneath as `ern run` writes a fault's (Appendix E.21), and one the interrupt ends with `Killed`, followed, where its process waited, by its waiting frame where the stack shows one (Appendix E.21) and, where it waited in a call, by `on` and the callee's spawn site, as a deadlock's line writes them (§12.4):

- `Killed, waiting in Deadlock.awaitDone:51`;
- `Killed, waiting in Stuck.ask:12 on Stuck.start:9`;
- `Killed, waiting on Stuck.start:9`.

An input that a full table of processes leaves no room to compile, to run or to bind answers `fault: error:system_limit` with no trace, and binds nothing (§7.4, §12.5).

An input entered while another runs waits, and runs after it, in the order entered; the interrupt ends the running input alone. `C-d` on an empty input and the end of input, entered while an input runs, wait as an input typed meanwhile does.

#### 11.2.3 Commands

A command begins with `:` and is not an Ernest function. A command that takes nothing refuses an argument. A command is one line: `Enter` runs it whatever its argument, and one given a second line, by `M-Enter` or a paste, is refused. A command is edited and kept in the history as an input is (**Editing**, **Startup and history**). `:type` refuses an expression the parser cannot finish with the parser's error. A command is selected by its name or by a prefix of its name that begins no other command's name; a prefix that begins more than one is refused with the names it begins. A refusal writes what was typed as a fault's cause is written, `no command :help\tme; :help lists them`. The commands, in the alphabetical order the shell's help lists them:

- `:bindings` lists what the session declares, each as **Printing** prints its declaration.
- `:browse Module` lists the exports of `Module` with their types, in the session's names, a type or an alias as its page's code block writes it (§11.4), but for its own name, which is the session's, `type Counter.Msg = Inc | Get(reply : Reply(Int))`, a function as its page's code block writes it, each parameter's name beside its type, and after the functions the members in their page's order (§11.4), each by the first line of its code block, each run of members whose operands have one type under a line naming that type, `List(a)`, `Geo.Vec(Int)`. The types and aliases stand first, as one run in the order of their names by code point, and the functions after them in the order of theirs.

  `:browse Prelude` lists the prelude's types and values, and `:browse Address` the prelude's functions under `Address` (§9). `:browse` alone lists what it takes, a name a line in the order of the names by code point: the modules in scope, the standard library's and the loaded ones, `Prelude` and `Address`.
- `:doc Name` shows the documentation of `Name` as the node loaded its module, whatever its file holds since; `:doc Prelude` shows the prelude's page, and `:doc Prelude.name` the prelude's `name` past one the session declares.
- `:faults` lists the faults reported since the session began, the last hundred of them, each by its line alone, without its trace, after the moment the fault arose, its report's `time` (Appendix E.21), written as a stamped line of `ern run`'s writes a time.
- `:forget name` forgets a name the session declared, and `:forget *` forgets all of them.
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
- `:type e` shows the type of the expression `e`, which is not run, and refuses a `let` and a declaration. Of one of §3.11's five primitives it prints `a primitive: called where it is named` on a second line, and of `Code.running` that `a` is the name of a top-level `fn` and `m` its mailbox type.

#### 11.2.4 Printing

An expression's value is printed with its type (§11.5), the value as `Io.show` writes it (Appendix E.1), except a value of type `Unit`, which prints nothing. An input that is one name, `Io.readLine`, has its type printed under its declaration's own variable names. A declaration is printed with its name and type, a type declaration with its keyword and its name, and an alias with `type alias` and its name.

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

The session's declarations are a scope. An unqualified name is looked up first among the names bound around it, then in the input's own declarations, then in the session's, then in the prelude (§4.2). The session's namespace stands directly under the root and holds no module, so a qualified name in an input resolves at the root (§4.2).

A type the session declares prints unqualified, except one a later declaration of its name has shadowed, which prints under the input that declared it: `$Input2.T` for the `T` of the second input entered at the prompt, and `$Startup2.T` for that of the second input checked from the startup files, which the session's count leaves out. A later input may declare a member of a type the session declares, `fn Coin.+` after `type Coin`, and the member is the session's; it belongs to the latest declaration of the type's name, and a type declared again starts with no members.

An alias the session declares again stands for its new body in later inputs, and what earlier inputs declared keeps the types it had. A type that a later input declares again leaves an alias naming the one it named.

#### 11.2.7 Faults

The shell prints a line for each process that faults while the session runs, as `ern run` does and in place of its report, but for a process spawned by a peer the configuration no longer lists, whose line names no spawner (Appendix E.21). In an attached shell the node's own report stands, and every session attached says the line too. An input's own fault is said at its prompt as its answer (**Inputs**) and nowhere else, but one that stood as its process ended (§6.3), which is said as any process's is, as the input's process ends. A process that returns with no fault standing, that is killed, or that ends with the program is not reported, nor is one of the session's own processes, an input's aside, whose fault is §11.8's. The shell learns of the faults as a subscriber of `Process.subscribeFaults` (Appendix E.21).

A spawn site in the session carries the session's namespace (Appendix H) wherever a site is written, a fault's line, a `Down`, `Process.status` and `:processes` among them (§6.9, Appendix E.21), in a plain shell as in an attached one: in a function an input declares, the namespace and that function's name, `$Session1.start:2`, and in an input's own expression the namespace and the file its diagnostics name, `$Session1.input 3:1`. The line is counted as its diagnostics count it, within a typed input and within the file for an input of a startup file. A fault's cause writes a type an input declares under the namespace too, `does not match $Session1.R` (§12.3).

#### 11.2.8 Loading and reloading

`:load` takes a module by its namespace. It compiles the module's source under the source root, a named package's namespace aside (§11.9), or, where there is none, loads its compiled form, found under the source root first and then on the load path (§4.2). Where a compiled form of the module stands beside its source or on the load path, compiled from that source, whose digest it records, by this build of `ern`, against the interfaces the session holds, and calling no module the session holds at a unit other than its own, a reload's version among them, `:load` takes it and compiles nothing. Candidates are tried under the source root first and then in the load path's order, and the first that qualifies is taken.

A compiled form is refused as `ern run` refuses one: one compiled against another interface of a module it uses, or of the standard library, than the session holds, and a file at a module's path that holds another module; and nothing is loaded. Each module it uses that the session has not loaded is loaded the same way, and a module is compiled against the modules the session has loaded.

`:load` answers with a line for the module it names and for each module it took whose source the source root holds, a module after those it uses. A source it compiled is `Greet, compiled from greet.ern`, and a compiled form it took is `Greet, from greet.erc`, the file named from the working directory as §11.5 names one. No other module it took has a line.

A module that fails does not stop the others: every module the load takes is compiled or placed but one that uses a module that failed, every failure is reported once, and nothing is loaded. A module so left, a source or a compiled form, is reported in a line of its own, as `ern build` reports one (§11.1), `Main is not loaded, since it uses Util, which failed`, however `Util` failed.

A compiled form fails where it is refused, and where a module it uses is found nowhere, a refusal that names the form's module and the source root, written as §11.5 writes a path: `no module Util, which Main uses, under the source root . or on the load path`. A module `:load` names that is found nowhere is refused so, with no module that uses it: `no module Util under the source root . or on the load path`.

A module that §11.1 refuses at the namespace of a library's module is refused before any module is compiled, a compiled form with the sources, and so is a file it refuses for a taken segment of its namespace (§4.2). Each such refusal is reported, and the load answers nothing else.

`:load` evaluates the top-level bindings of each module it loads, as §8.5 orders them, in an evaluator, as `Code.load` evaluates a module's (Appendix E.28): a process of the runtime's own, which ends once every binding has its value, or lives on past the session (**The attached shell**) owning what a binding opened, as the entry process lives through a program under `ern run` (§8.5, Appendix E.18).

A binding that faults is reported with its cause, its trace beneath the refusal's line as `ern run` writes a fault's (Appendix E.21), and one whose evaluator is killed as it runs by its site and `was killed`, `K.x:3 was killed`, the evaluator's site being the binding it evaluates (Appendix E.28); nothing is loaded. The interrupt kills the evaluator that runs, in a `:load` or a `:reload`. One that comes before any binding is evaluated kills the evaluator of the first, at that binding. One that kills no evaluator, in a load or a reload that evaluates no binding among them, ends nothing and is dropped.

Every process the load's evaluation started, directly or through one it started, is killed (§6.9), and the refusal names each by its spawn site. A process running before the load runs on, one the evaluation spawned on a peer runs on there, as at the program's end (§8.6), and every binding the load evaluated is without a value again, in a unit the node held before the load as in one the load brought. A process that reads such a binding faults with `Fault("the binding has no value, since its load did not finish")`, one a peer spawned here after its check found the binding with its value among them (§8.7).

A unit the refused load brought is held by the node, out of scope, for the node's life (**What a node holds**): its definitions stay in the node's code table, and a peer that names one by its identity finds it there where no other unit holds it, as it finds one of a unit the session never evaluated. The same module loaded again, unchanged, makes no unit, refused or not.

The module is then in scope by its qualified name. A module the session has loaded already is refused by `:load`, a module of the standard library among them, `Io is the standard library's, in scope from the start`.

A qualified name an input writes that names nothing in scope, and a name given to `:browse` or `:doc` that names nothing, is answered with the `:load` that would put it in scope, `:load Greet puts it in scope`, where the longest module under the source root or on the load path that the name names, or whose name begins it, is one the session has not loaded. Where `:load` would refuse that module as §11.1 refuses one, the answer is the refusal: `ansi.ern: Ansi hides the library Ansi, which the library Markdown uses; give ansi another name`. For an input the answer is its diagnostic's help line (§11.5); for a command it follows the refusal. Where the module's last `:load` was refused, the answer names the refusal instead, `:load Greet was refused: Greet.limit:1 faulted: division by zero; nothing was loaded`.

`:reload` compiles again a loaded module where `ern build` would recompile it (§11.1), and fails one whose source it cannot read as `:load` fails it, `greet.ern: permission denied`. A declaration of the session's in scope whose forms reference a definition the reload changes is compiled again the same way, as a new version of its input, against the modules at their new versions and the session's names as they stood at that input; the prompt uses the new version from then on. So is an alias of the session whose expansion names such a definition (§3.12), and a declaration of the session's, an alias among them, that names an alias whose body the reload changes or that the reload compiles again.

A declaration compiled again that no longer compiles is reported with its diagnostic, which names its input, and is gone from scope, said as a type the new version lacks is, and the reload goes on. It compiles all of them before it loads any; where one fails, none is loaded and the session is as it was.

`:reload` answers with a line for each module it compiled again, `Counter, compiled again`. A module it loads for the first time has the line `:load` gives it, or none. A module that fails, and one that uses a module that failed, is reported as `:load` reports it.

A module the session compiled from its source, or one of the program the shell was started over, whose source the source root no longer holds is named by `:reload`; a library's, loaded from its compiled form, is not.

A loaded module's source is the file at its namespace under the source root. Where one appears there for a module the session loaded from its compiled form under a later root, a library's of the toolchain's own among them, it is that module's source from then on. `:reload` compiles it where it is not the source the loaded form records, and the module then hides the later root's (§4.2), as `:load` in a new session finds it; a module §11.1 refuses is refused. A file at a taken namespace (§4.2), or at a named package's namespace or under it (§11.9), is no module's source, and `:reload` passes it over.

A loaded module that uses what a reload changes, and has no source under the source root to be compiled again from, refuses the reload: `X uses what the reload changes, and the source root holds no source of it`, and nothing is reloaded.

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

`Enter` runs the input where the parser can finish it, and takes another line where it cannot. An input the parser cannot finish is one that ends where the grammar expects more, an unfinished raw string or block comment among them. `M-Enter` takes another line whatever the parser says. `Enter` runs what there is where the last of the input's lines is blank, and where the input's last token is a `.`, which no further line makes a field's selection. An input that opens with `=`, as the line after a `type T` that Enter ran, is refused with the help ``an input ends with its line; write the `=` at the end of the line before it``, at a terminal, in line mode and in a startup file.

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

- what `:browse` alone lists for `:browse`;
- a module whose source is under the source root, or a directory there whose name §11.1's path shape makes a namespace, offered whether or not it holds a module, for `:load`;
- any name for `:doc`;
- a name the session declares for `:forget`;
- a setting for `:set` and, after `timing`, `on` or `off`;
- an expression for `:type`.

Nothing completes after another command.

What the candidates reached by prefix share is completed, and never less than was typed. Where the candidates are reached by the starts of their words alone, the namespace they are all in is completed and the last segment is kept as typed: `L.fM` gives `List.fM`. A lone candidate is completed as far as it goes: a module with the dot after it, and a command or a setting that takes a value with a space after it.

A lone candidate is listed whenever `Tab` reaches it, a name with its type, a type with its keyword, `type Shape`, an alias with `type alias`, and a command or a setting with its help line. Several candidates are listed by a second `Tab`, and by a `Tab` that adds nothing to the line. They are listed alphabetically, those reached by prefix before those reached by the starts of their words.

Where nothing is typed, the candidates are the names the session declares, the modules in scope, and the prelude's names other than its constructors; every other name is reached by typing its first letters. `Tab` with only spaces before the cursor on its line indents four spaces. Elsewhere, with nothing before the cursor to complete, it lists what may stand there, after a command as anywhere.

#### 11.2.11 Documentation

`Shift-Tab` on a name, the whole name the cursor stands in, shows the first line of its documentation's code block, its first section's where it has two, its first sentence (§11.4), and the version it appeared in, and its documentation (§11.4) when pressed again.

A name's documentation is its declaration's section of §11.4's page, headed by the name as the session writes it, a member's by its form (§11.4), and showing its declaration in the session's names, a function's as the page shows it. A constructor's documentation is its type's. A module's is the head of its page: the title, the version, and the module's doc block. A name that is both a type or an alias and a module has both, the type's or the alias's section first. A member's name, `Int.+` or `Main.Stack.compare`, has the member's section, after the section of the value of that name where the module of the type's name exports one. A namespace that is neither lists what it holds, each name with its type. A name bound by a `let` at the prompt has its name and type alone. `:doc` shows the same documentation.

#### 11.2.12 Rendering

The shell shows documentation rendered for the terminal rather than as the CommonMark §11.4 writes. A heading is shown as its text, a code block without its fences, a list item behind a bullet or its number, a block quote behind a bar, a table as its rows in columns under its headings, and a link as its text with its URL after it. Emphasis, strong emphasis, and a code span are shown in the terminal's styles where the shell colors, and as written where it does not. What the shell does not render, raw HTML among it, is shown as written. Prose wraps at the screen's width, 80 columns where there is no terminal.

#### 11.2.13 Signatures

Inside a call, where no name at the cursor is documented, it shows the callee's signature with its parameters as declared, each named as §11.4 names it, and the one at the cursor marked, in cyan where the shell colors and between asterisks where it does not; inside a constructor, its fields, the one whose value is at the cursor marked. The call is found wherever the input stands, in a `let`, a declaration, or a command's argument. A callee that is not a function has no signature, and nothing is shown.

What `Tab` and `Shift-Tab` show stands in the region under the input, and the next key takes it away. A line wider than the screen wraps. What is shown takes rows from an input that leaves it too few, and leaves the input at least half the rows under what programs have written; the input is then drawn as one taller than the screen is (**Editing**). The lines the screen has no room for are counted on its last row: `and 7 more`.

#### 11.2.14 What a node holds

A node holds the units of its build that it takes (§4.2), the shell's of its build of `ern` where it is started with `--config-dir` (**The attached shell**), the units its loads and reloads made (**Loading and reloading**), the units its peers' spawns brought, the definitions of one exchange one unit (§8.7), and the units `Code.load` made (Appendix E.28). The canonical form of every definition it holds, with its name where the form does not hold it and the lines of its source (§11.1), is kept beside the code, the build's read from its `.erc`. The node ships a definition onward as its own, and a received definition's code shows, faults and reports as the sender's does (§6.9). A trace names a received definition as the sender's build does, its name and its line (Appendix E.21).

A unit, once loaded, is held for the node's life, but for one `ern test` made over a directory, held for its run; and a session's own, an input's, which the session lets go as **Inputs** says, and at its end as **The attached shell** says.

A load or an arrival that would pass one of the host's limits on what it loads (above) ends the node at once, as exhausted memory does (§10), with status 1 (§11.8). The host's message is written to standard error, at the atoms `no more index entries in atom_tab (max=1048576)`. Nothing of a node's code is on its disk but what its load path holds (above) and the shell's: a node restarted holds them again, and is sent the rest again.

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

The shell waits for the node twice as long as a dial is waited for (§8.7), the dial's time for the connection and as much again for the session. An attach the node does not answer in that time, or that no connection or no spawn gives, is the job's refusal: the shell names the spawn's `Io.Error` (Appendix E.27), `ern shell: the peer foo is unreachable, or refused this node's key` where no connection opens, exits with status 1 (§11.8), and dials again never.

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

#### 11.2.17 `ern reload` and `ern stop`

`ern reload --config-dir dir` sends the node started with that directory, named by its `ernest.pid`, the hangup signal. `ern stop --config-dir dir` sends it the termination signal (§8.6) and returns once the node has ended. It waits for that on the lock the node holds on `ernest.pid` (§12.5), let go once the node's process has ended, however it ends. A second `ern stop` while the first waits is a second termination (§8.6). `kill -TERM` by `ernest.pid` signals without waiting.

Each signals only a node that holds `ernest.pid` (§12.5), and fails where there is no file or no node holds it. Each refuses an `ernest.pid` that is not its user's own: `ern stop: dir/ernest.pid: is another user's, and names no node of this user's`. The superuser's is refused to another user, and another user's to the superuser. Each follows no link at `ernest.pid`, and refuses one that is a link with the host's reason, `ern stop: dir/ernest.pid: too many levels of symbolic links`. `ern config` is §11.3's.

`ern reload` first reads the directory as the node reads it at a reload (§12.5), making no certificate, and where the node would refuse the configuration, it refuses before it signals, with status 1, in the job's own form: `ern reload: a/ernest.conf: is not JSON`. It does not compare the node's own key or its `listen` with the running node's, a change the node alone refuses (§12.5). `ern reload`'s exit status 0 says that the signal was delivered, and `ern stop`'s that the node has ended.

### 11.3 Configuration setup

A node's configuration directory is the one `--config-dir` names (§8.3). `ern config --config-dir dir [--listen address:port] [--peer-dir dir]` creates the configuration directory `dir`, prints the public key of one that exists, or, given `--peer-dir`, lists a peer in it. `--config-dir` is required, as `ern reload` and `ern stop` require it, and its absence is refused, `--config-dir is required: it names the configuration directory`.

Without `--peer-dir`, and where `dir` does not exist, `ern config` creates the directory, which only its owner can open, with the node's ed25519 private key, `private-key.pem`, readable only by its owner, the certificate the node signs itself, `certificate.pem`, and `ernest.conf`, the two readable by all and writable by their owner alone, whose `listen` is the one `--listen` gives, and which has no `listen` where it gives none, a node that only dials (§12.5), and prints the node's public key in PEM, which is what another node's configuration lists. It says the creation on standard error before it prints the key, the directory written as §11.5 writes a path, `created n`.

It fails where the parent does not exist, `no/such: no such file or directory`; it creates no directory but `dir`. A `--listen` that is no `listen` of §12.5 is refused before the directory is made, as a node refuses it, `--listen names no address: localhost:8655`, an IPv4-mapped address among them, `--listen names an IPv4-mapped address, [::ffff:127.0.0.1]:0, which no listener takes`.

Without `--peer-dir`, and where `dir` exists and holds `private-key.pem`, `ern config` prints that key's public key as it prints a created directory's, the key read as a node reads its own (§12.5), and changes nothing; `--listen` is refused there, `--listen is not taken for a directory that exists: ern config changes nothing in n; edit listen in n/ernest.conf`. A directory `dir` that holds no `private-key.pem` is refused, `n exists and holds no private-key.pem`, and a `dir` that is a file as §11.7 refuses one, `f: not a directory, which --config-dir names`.

Given `--peer-dir dir`, `ern config` creates no directory and prints nothing: it lists the node whose configuration directory is `dir`, a directory of this machine, among the peers of the directory `--config-dir` names, which exists. The peer's name is its directory's, the last segment of the directory's absolute path. Its public key is the one its `certificate.pem` certifies. Its `network-address` is its `listen`, with `127.0.0.1` for a host of `0.0.0.0` and `::1` for one of `::`, and is left out where the peer has no `listen`.

The peer's directory, its `ernest.conf` and its `certificate.pem` are read as a node reads its own (§12.5), and no certificate is made where it holds none (§11.7); its private key is not read. A certificate that names another host than its key gives is refused, `a/certificate.pem: names another host than its key gives, and a peer refuses it; remove it, and its node makes one from its key at its start`. The directory `--config-dir` names is read whole as a node reads its own, and no certificate is made for it. The peer is listed last in `peers`, and `ernest.conf` is written again with every other field as it was, in the layout of a file `ern config` creates.

`--listen` with `--peer-dir` is refused, `--listen and --peer-dir are not given together: --peer-dir creates no directory`. `--peer-dir` is refused:

- where `dir` holds this node's own key, `a has this node's own key, and a node is no peer of itself`;
- where a peer of its name is listed, `a/ernest.conf: a peer is named "foo" already`;
- where a listed peer has its key, `a/ernest.conf: the peer "b" has the key of foo already`;
- where its `listen` names port 0, which the host picks as the peer starts;
- where the peer's entry breaks a rule of **Its configuration** (§12.5), an address of the other family among them.

A refusal writes nothing.

`ernest.conf` holds what §12.5 says and Appendix C shows; a freshly created file lists no peer and no service. The directory is made for one machine and never copied (§12.5). The node writes `ernest.pid` there at its start (§12.5), and the shell runs the inputs of its `startup` file (§11.2).

### 11.4 Documentation extraction

`ern doc [--man] [--source-root src-root] [--build-root build-root] [--doc-root doc-root] [--load-path dir]... [--verbose] file.ern | file.erc | src-dir` writes the module's documentation to stdout as CommonMark. The documentation is read from the compiled module, so `ern doc file.erc` writes the same text, and a source path is compiled first. A file that ends in neither `.ern` nor `.erc` is refused, `notes.txt ends in neither .ern nor .erc`.

Given a file, the job writes nothing under `doc-root`, and `--doc-root` is refused, `--doc-root is not taken with a file: its document goes to standard output`. Given a `.erc`, the job reads that file alone, and `--source-root`, `--build-root` and `--load-path` are each refused, `--source-root is not taken with a .erc: its document is read from the file alone`. Where several such options are given, the refusal names the first the command line gives.

The text is: a title naming the module, `# Ernest module Net.Http`, the module's `since v` line (E.0 shape rule 6) as *Since v.* where the module has one, and the module's doc block. Then, in source order, every exported declaration and every declaration with a doc block, a member (§4.5) excepted, each under a heading of its name as a caller writes it, `Net.Http.parse`.

Under the heading stands, in a code block:

- a function's declaration as a caller names it, each parameter's name beside its type, a parameter written as a pattern by the name its `as` gives the whole (§5.10), `Set(list) as set : Set(a)` as `set : Set(a)`, and by `_` where it has none, `_ : Plan`, its restrictions marked (§11.5) and its requirement after its result (§4.9), `Net.Http.parse(text : String) : Optional(Request)`;
- a binding's name and type;
- a type declaration or an alias standing whole in §11.6's layout, `type alias Pair(a) = #(a, a)`, an abstract type's without its constructors, `abstract type Stack(a) derives equality`, and a built-in type as §9 lists it, `Map(k=, v)`.

A type declaration or an alias writes its own name plain. Every other name in a declaration is printed as §11.5 prints one in a diagnostic of that module. An alias a declaration names is written as its expansion (§3.12), in an alias's own body too.

After it come a `since v` line of its own as *Since v.*, the line *Private to the module.* where the module does not export it, the rest of its doc block, and the doc blocks of its constructors or fields as a list, none for an abstract type (§4.4).

A member (§4.5) is headed by the form a program writes at its type, each operand written as its type, each name as a caller writes it: `Int + Int`, `compare(List(a), List(a))`, `-Int`, and `Geo.Vec(Int) + Geo.Vec(Int)` for a `+` that `geo.ern` declares on `Vec(Int)`. The first line of its code block is the form with each operand written as its parameter's name, one written as a pattern as a function's is, then its result type and its requirement: `left + right : Int`, `compare(left, right) : Ordering needs a.compare`, `-int : Int`. The rest of its section is a declaration's. The members follow the module's other declarations, each type's together, the types in the order of their first members in the source; of a type's members `compare` comes first, then the infix operators by their text's code points, then `negate`, the prefix `-`.

`ern doc src-dir` compiles the directory as `ern build` does (§11.1), writing no `.erc` and removing none, and writes one such document per module into `doc-root`, which is `build-root` where `--doc-root` names none, named as the module's `.erc` is with `.md` for `.erc`, `net/http.md`, and `_index.md` listing them, a name §11.1's path shape gives no module. For the standard library's own source root it also writes the prelude's page, `prelude.md`, titled `# Ernest prelude`, first in the listing. The last line of each document names the toolchain's version text (§11.7) and the module's source by its path, as §11.5 writes one: `Generated by ern 0.11.0-dev from src/net/http.ern.`

A declaration's heading is level two, so a heading inside its doc block, or a constructor's or a field's, is level three or deeper; a heading in the module's doc block is level two or deeper. A heading shallower than that, outside fenced code, is an error at its `///` line, which every job that parses the module reports, `ern format` among them. Appendix E.0 shape rule 6 says what a doc block contains.

**Manual pages.** `--man` writes a manual page instead, in the roff of man(7), which `man` reads. The page is laid out by `libs/markdown`, one of the libraries Appendix G lists, which reads the document above as CommonMark and writes it as below. Its code runs as a program's does, its top-level bindings and the standard library's evaluated first (§8.5). The page is named `Ernest.` and the module's name as a caller writes it, in section `3ern`: `Ernest.Net.Http(3ern)`, and the prelude's `Ernest.Prelude(3ern)`. The prefix names the manual's section and no namespace of §4.2's; the shell's modules, which no program calls, have no page.

`ern doc --man src-dir` writes every page into one directory, `man3` under `doc-root`, where `man -M doc-root` finds it, in a file named as `man` finds it, `man3/Ernest.Net.Http.3ern`, and writes no index.

The page's header names the page, and its footer the toolchain's version text (§11.7). Its NAME line is the page's name and the module's first sentence, the text of the first paragraph of its doc block up to the first period a space follows outside emphasis, code spans, and links, or the whole paragraph where there is none; a module whose doc block has no paragraph has its page's title there.

The page's body is the page above after its title, under DESCRIPTION:

- a heading of level two is a subsection and a deeper one a paragraph in bold;
- a code span and strong emphasis are bold;
- emphasis is in italics;
- a code block is indented and not filled;
- a list item follows its bullet or its number;
- a block quote is indented;
- a table is its rows in columns and is not filled;
- a link is its text with its URL after it.

The page's last line is a comment at the head of its source.

**What is written.** `ern doc src-dir`, with `--man` or without, writes a module's document or page only where none is there, or where the one there is older than what it is made from: the module's source, the module's `.erc` in `build-root` where `ern build` has written one, the compiled `libs/markdown` that lays a manual page out, or any file of the toolchain's own code. A file as new as all of them is left as it is. A module whose `.erc` in `build-root` is as new as its source is read from the `.erc` and not compiled again, and where every document or page is as new as what it is made from, nothing is compiled. `_index.md` is written where its text would differ from the one there, and left as it is otherwise.

A module that does not compile does not stop the others, as in `ern build` (§11.1), and every failure is reported as the build reports it. No document or page is written of a module that failed or of one that uses a module that failed. One written before is left as it is. `_index.md` lists each module of the directory whose document stands.

A document, a page and `_index.md` are regular files: where anything else stands at the place of one, a link among them, none is there.

A run of `ern doc src-dir`, with `--man` or without, in which no module failed removes every document `ern doc` wrote of a module under the directory whose source is gone, as the build removes its `.erc` and says it, on standard error with the flag or without (§11.1), `removed build/net/web.md`. Every run writes `_index.md` again where it lists such a module. A document names its module in its title and stands at the module's place, and a file that does not is kept. A doc root holds the documents of one source root, and a run removes the document of a module of another. No run removes a page, and the page of a module whose source is gone stays.

`--verbose` writes on standard error, a line each as it decides them, what the job decides without saying, as `ern build`'s does (§11.1): the source root and the build root it took, the doc root where `--doc-root` names one, the manifest it read, each named package it put on the load path, each module it compiled or read, and each document or page it wrote. A path is written as §11.5 writes one.

### 11.5 Diagnostics

An error is reported as `file:line:column: message`, then the source. Lines and columns count from 1. A line ends at a line feed, and a column is a code point: a tab is one column, and a letter written as two code points is two. The file is the source's path from the working directory, or its absolute path when it lies outside that directory or that directory is the root. A path is written as the job reached it, no link in it followed and in the job's own escape (§11).

A diagnostic's first line, `file:line:column: message`, is the one a tool reads, and no line after it begins with a path. The source shows a gutter of line numbers, the line before the earliest line any of its spans covers, the erroneous span underlined with `^`, any second span the message depends on, underlined with `-` and labeled, and at most one `help:` line naming the fix. Where the lines shown are not one after another, a line `...` stands for those passed over. The source shows a tab as a space, a control character below U+0080 as its picture, `␛` for U+001B, and any other character §2.1 refuses as U+FFFD. A byte that begins no character is shown as U+FFFD, one column. Each error is followed by an empty line, but the last that an input or a command writes at the prompt.

A type a module keeps private, named by a dependent or at the shell's prompt, is refused as `Plain.Msg is a type Plain keeps private`, an alias as `Plain.Mat3 is an alias Plain keeps private`, a private function or binding as `Plain.start is a function Plain keeps private`, `a binding` for a binding, and a constructor of a private type as `Plain.Add is a constructor of Plain.Msg, a type Plain keeps private` (§4.2, §11.2).

A field selected of a value of a private type (§3.5), in another module or at the prompt, is refused as `Plain.Msg is a type Plain keeps private, and its fields are its module's alone`, and so is a record update's path that reaches the type (§5.6). The refusal of a private name, and of such a field or path, in a dependent and at the prompt, has the help ``help: `export fn parseAndAdd` in Parse exports it``, `export let`, `export type`, `export type alias`, and for a foreign function and a foreign type `export foreign fn` and `export foreign type`, alike. A previous version's type has §11.2's help instead.

A use of a member that its module does not export, by an operator, a `compare`, a prefix `-`, a requirement that names it or a `derives compare` over a field of its type (§4.2), is refused in another module and at the prompt as `Bank.Money.+ is a member Bank keeps private`, `Bank.Money.compare` and `Bank.Money.negate` alike, with the help:

- ``help: `export fn Money.+` in Bank exports it``;
- ``help: `export foreign fn Money.+` in Bank exports it`` for a foreign member;
- for a derived `compare` the help of its type, ``help: `export type Money` in Bank exports it``.

A qualified name whose first segment is found nowhere (§4.2) is refused by naming the module, `no module Geo under the source root or on the load path`, for a type as for a name, with a help line that names, where one is near by the measure below, the nearest of the namespaces a qualified name may begin with there (§4.2), ``help: the nearest name is `Address` `` for `Adress.call`. Where none is near, the first segment is refused once in a module, or in an input at the prompt, at its first use; where one is near, at each use. Any other qualified name that names nothing, one under `Prelude` among them, is `unknown name List.foo`, a type `unknown type`, and a constructor `unknown constructor`.

The help line of such a refusal names the nearest name of its kind, a function or a binding, a type, or a constructor, that the namespace exports, for `List.foldl` ``help: the nearest name List exports is `List.foldLeft` ``, where one is near: the name most similar to the one written, by the host's `string:jaro_similarity/2` of the two, each without its namespace, in lower case with each `_` left out, and of two as similar the later by code point, where its similarity is 0.85 or above.

Where none is near, and one to three names of its kind that the namespace exports begin with the one written, so compared, the help line names them in order by code point, ``help: the names List exports that begin with `fold` are `List.foldLeft` and `List.foldRight` ``, three as `` `a`, `b` and `c` ``, and one as ``help: the name String exports that begins with `ends` is `String.endsWith` ``. A help line that §4.2 gives the refusal stands in its place, and at the prompt so does the `:load` that §11.2 answers with. At the prompt, where none of them stands and `:browse` takes the namespace (§11.2), the help line of an input's refusal is `:browse List lists List's names`; a refusal in a file that `:load` compiles has none.

An unknown name before a field's selection, `io.println`, where that name with its first letter in uppercase makes a qualified name that names something there, has the help ``a module's name begins with an uppercase letter, `Io.println` ``. Any other unknown name that, with its first letter in uppercase, is a constructor visible there, `Counter.inc` beside `Counter.Inc`, has in place of any other the help ``the constructor is `Counter.Inc` ``. An unknown name `not`, `return`, `catch` or `try` has the help the table below gives a token after it.

A parse error names:

- the token it found by its kind and its text, ``the name `erlang` ``, ``the type name `Coin` ``, ``the reserved word `let` `` and ``the integer `1` ``, a number's text as `Int.toString` or `Float.toString` writes its value;
- a string, an interpolation, a character, a doc block and the end of input by their kind alone, `a string literal`, `an interpolation`;
- a symbol as written, `` `->` ``.

The parser reports one error per file. The checker reports every error that does not follow from another, but an error in what a module declares, which ends the module's check and is reported alone:

- a name declared twice;
- a type parameter written twice;
- a constructor named as a type or an alias;
- a constructor's second positional field;
- a type or an alias named `Prelude`;
- an alias that names itself;
- an alias's parameter that its body does not name;
- a member of a type the module does not declare;
- a member of an alias;
- a member's name longer than the host holds (§11.1);
- a `compare` derived beside a declared one or over a field that has none or keeps its own private;
- a `derives equality` on a type that is not abstract or over a field without equality;
- an abstract type with no constructor (§4.4).

Within a block, an error in a statement that binds nothing, or in a `let` whose annotation fixes its name's type, does not stop the block, and the statements after it are checked; an error in any other binding does.

A type mismatch is reported at the innermost expression whose type is fixed: the last expression of a body or block, a branch, clause or element after the first, an argument, an operand, or a pattern. The message shows both whole types. The label marks the span that fixed the expectation: an annotation, a callee's type, the first branch, clause, or element, the left operand, the value matched, or the use that gave a function its result type. No message, label or help cites the report. A message writes source text in backticks, what the user wrote or is to write, and a name the program declares or binds and a printed type plain.

A selection or an operator resolved after a later use fixed its operand type (§3.5, §4.8) has that use labeled as well, ``this fixes `+`'s operands as Int``. Where the mismatch is at a lambda that receives, and a function that receives nothing is expected, a use in the lambda is labeled as well, `this makes the lambda receive`. It is the first `receive`, `self`, call that takes a wrap or call of a function that receives after which §3.9 no longer makes the lambda's mailbox none, and where each leaves that open, the first of them.

The help line names the part in which the types differ. Where the whole types differ, and the expected type has one constructor, visible there, whose one positional field is of the found type, the help line writes the constructor, ``help: write `Path(...)` ``. Where the whole types differ, and the found type is an `Either` whose second argument, or an `Optional` whose argument, is the expected type, the help line says where the value is, ``help: the value is in the `Right`: take it out with a `match`, or with `<-` in a function that answers an `Either` ``, and for an `Optional` the same with `Some` and `Optional`. It says so of an expression's type alone, no pattern's, and of no argument that is a type variable alone, `None`'s.

Where the mismatch is at an expression, the expected type is `String`, and `T.toString`, `T` the found type's own module, `Int` for `Int` and `Uri` for `Uri.Reference`, takes the found type and answers `String`, the help line writes that call on the expression where it is a name and on `...` otherwise, ``help: write `Int.toString(total)` ``. The left operand of `<>` whose right operand is a `String` has that help too, where no help above is given, and a hole of such a type has it on the hole's name, ``help: write its text first, `let text = Uri.toString(reference)` ``, ``let text = Io.show(reference)`` where the type has no `toString`, and ``help: under `needs a.show`, write its text first, `let text = Io.show(x)` `` where it is a type variable of the signature, `a` (§2.5, §4.9).

Where the types differ inside another type only at a function type's mailbox, which the expected type gives and the found one does not (§3.9), the help line names that function type as expected, ``help: a function inside another type keeps its effect: give it the type (Int) -> Unit receiving Int``.

Where the types differ only at a function type's mailbox, which the found type gives and the expected one does not, and the annotation that fixed the expected type stands in the module the check reads, or in the same input at the prompt, the help line writes that annotation so that it takes a function that receives. For the parameter of a function that a `fn` or a `foreign fn` declares, it writes the parameter's function type, where the parameter is annotated, and the function's result, where it names no mailbox, each with the function's mailbox type where it names one and otherwise `receiving e`, or the first letter after `e` that neither the declaration nor one around it names, ``help: `f : (Int) -> Int receiving e` and `: Int receiving e` in twice's declaration let it take a function that receives``.

Where that annotation is a constructor's field, the help gives the type a parameter for the mailbox type, named as a function's is, ``help: `type Handler(e) = Handler(run : (Int) -> Int receiving e)` lets it hold a function that receives``. For a `let`'s annotation, and for a result's that fixed the function a body answers, it writes the found mailbox type, ``help: `handler : (Int) -> Int receiving Msg` lets it hold a function that receives``, and none where that type is a variable no annotation names. No such help is given where the function type stands in an alias's expansion.

Where the mismatch is at a lambda that writes no result type, the expected type is a function's whose result is `Unit`, and the types differ at the result alone, the help line writes the block that discards the lambda's value, ``help: `{ let _ = ...; Unit }` discards the value on purpose`` (§5.4). Where the mismatch would bind a type variable of an annotation (§3.9), the help line says that the variable stands for every type a caller may choose; where it would bind two to one another, that the two stand for types a caller chooses apart.

Other errors are placed and told as follows.

- A use of a definition whose check failed draws no error of its own from what that definition's signature leaves open; the definition's error stands alone. A use of an alias whose declaration has an error draws no error of its own.

- An effect error names the `receive`, the `self`, the call that takes a wrap or the call of a function that receives, and the function, `let`, or guard whose type names no mailbox, and labels the annotation that made it so; its help names the mailbox type where one is known, and otherwise `receiving e`, or at a `receive` that it is the type of the messages it takes. Where that annotation is a function type that ends in a `receiving`, the label says that the `receiving` is the result type's, and the help writes the result type in parentheses without it, the mailbox type after. Where the `receiving` stands in an alias's expansion, the label says that it is the alias's, ``the `receiving` is Handler's, and f receives nothing``, and the help writes the alias with the mailbox type after, ``write `: Handler receiving Msg` ``.
- Where the call of a function that receives stands in a top-level `let`'s initializer and the next item gives it no help, the effect error's help is ``run f in a process of its own with `Process.run` `` (Appendix E.21), `f` the function called, and no other effect error has that help: a `receive` there has the help `receive in a process the initializer spawns`, and a call that takes a wrap has none.
- A call given in one of §5.2's places, but a callee and a field's value in an update that names a path (§5.6), where a function of no parameter is expected and the lambda that calls it fits the type expected, has the help that writes the lambda in its place, the other arguments, fields or elements as `...`: ``write `Process.run(fn() = tick(0))` ``, and as the whole `f` of `spawn` or `spawnMonitored` ``to start loop in a process of its own, write `spawn(fn() = loop(0))` ``. It is the help of §5.2's refusal, and, where the call answers no function, of a mismatch at the call and of the call's effect error, one in a top-level `let`'s initializer among them.
- §5.2's refusal of a call whose result is a variable has, where a function of parameters is expected, the help ``give the function itself, `loud`, or a lambda that calls it``; as the argument of `Code.running` (Appendix E.28), ``give the function itself, `tick` ``; and elsewhere where no function is expected, ``call it in a branch of its own, as a `match` or an `if` has``. No other refusal of §5.2 has a help but the lambda's, and a field's value in an update that names a path has none.
- §5.2's refusal is reported at the call, the name in it labeled with its type, `tick : (Int) -> a`, in place of the call's effect error, of a mismatch where the call answers a type with no constructor, of an error that asks for an annotation of a type the call left open, and of §3.11's and E.28's refusals. A refused call with an error in its own arguments or in their number has that error alone, and of the calls refused among one call's arguments, one construction's fields, one literal's elements or one operator's operands the first stands alone.
- §5.2's message is `` `tick(0)` never returns, so spawn is never called ``, the callee plain or `the callee` where it is no name; and for a constructor's argument, a field's value or a base `so Some is never made`, for an element `so the list is never made`, the tuple or the bitstring, for an operand `so + is never applied`, and for a callee `so nothing is called`.
- A call that §5.2's message and the helps above write is its callee and its arguments, none in parentheses and a pipe written as the call it is: a callee that is a name or a field's selection as written, an argument that is a name, a constructor without arguments, a field's selection or `[]` as written, a literal as its value is written (Appendix E.1), a `-` before it or not, and any other as `...`. A help writes an update's base that is a name as written, `..j`, any other as `...`, and a fill as written.
- A call of a selected field, `operations.intersection(...)`, names the field as written where a message would say `the callee`.
- An error in a hole is reported inside the string, at the hole's name or its selector, and a hole that holds anything else or does not close at its `\{` (§2.5), with the help ``bind any other value first, `let ... = ...`; a raw string, between backticks, takes `\{` as written``. A hole that holds a reserved word (§2.4), alone or as a field, is refused at the word as the word is outside a hole, `` `after` is a reserved word, and names nothing``.
- A hole in a pattern's string is refused `a string in a pattern holds no hole`, with the help `bind the value and compare it in a guard` (§5.10). An unknown escape's help lists the escapes and names the raw string: ``the escapes are `\'`, `\"`, `\\`, `\n`, `\r`, `\t` and `\u{...}`, which writes any code point, a bell as `\u{7}`; a raw string, between backticks, takes a backslash as written``.
- An `after` that the parser refuses where an expression has ended has a help line that gives the place of a `receive`'s `after` clause (§6.3). Any other refused `after`, one where a name or a pattern is expected among them, has none, but an `after` clause that stands alone, whose help is §6.3's, and one that a pattern clause follows, which has the help `move it after the pattern clauses`.
- A `->` after a function's parameters is refused with ``a function's result type follows `:` and its body `=`, not `->` ``, whatever follows it, and its help line writes both, `fn(x) : Int = x + 1` (§4.5, §5.3).
- An error whose span holds a use of a name the module's own declaration hides from the prelude (§4.2) labels that use with the prelude's qualified name: `Unknown here is this module's constructor, and the prelude's is Prelude.Unknown`.
- A call that gives a function fewer arguments than it takes has the help ``a call supplies all the arguments; this one lacks `ms : Int` ``, each parameter it lacks named as §11.4 names it, two as `` `a : Int` and `b : Int` ``, where each has a name there and the arguments given fit the parameters before those. Otherwise its help is ``a call supplies all the arguments; there is no partial application`` (§5.2). A call that gives `List.sort` two arguments has the help `` `List.sort` orders by the elements' own `compare`; `List.sortBy` orders by a key `` (Appendix E.2).
- A call of a `Reply` with one argument, `reply(n)`, has the help ``write `answer(reply, n)` ``, the callee and the argument each written as the item above writes a call's (§6.6). A construction that lacks only its one field of type `Reply`, where a function from a `Reply` is expected, `Address.call(server, Hold(amount = 1), 100)`, has the help that writes that function, its parameter the field's name, ``write `fn(reply) = Hold(amount = 1, =reply)` ``, and for a positional field, the constructor's only one (§3.5), the constructor alone, ``write `Get` ``.
- An unknown constructor, unqualified and without arguments, that stands as the whole pattern of a block's `let`, of a `<-` or of a parameter, `{ let Total = 5; ... }`, or in an expression where a local whose name it is with its first letter in lowercase is in scope, has, where that name is no reserved word, the help ``a value's name begins with a lowercase letter, `total` `` (§2.3), in place of §4.2's help that writes a qualified name. An unknown constructor `Ok` or `Error`, unqualified, with an argument or without, has in place of any other the help ``Either's constructors are `Right` for a result and `Left` for an error`` (§9.3).
- An unknown name `String.take` has in place of any other the help ``String has no take: `String.slice(text, 0, count)` is the first count graphemes``, and `Bytes.take` ``Bytes has no take: `Bytes.slice(bytes, 0, count)` is the first count octets`` (Appendix E.5, E.20). An unknown name `List.takeWhile` has in place of any other the help ``List has no takeWhile: `List.splitWhile(list, test)` answers the prefix and the rest``, and `List.dropWhile` the same with `dropWhile` (Appendix E.2). An unknown name `show`, unqualified, has in place of any other the help ``a value as Ernest writes it is `Io.show` `` (Appendix E.1).
- Where an operator or `compare` needs an order of a type that has none (§3.10), the type a tuple's, a list's, an `Optional`'s or an `Either`'s component among them, the help names where to give that type one: ``give Stack a compare, `derives compare` on its declaration or `fn Stack.compare` `` for a type of the module; ``give Stack a compare in shapes.ern, `derives compare` on its declaration or `export fn Stack.compare` `` for a type of another module whose source the job or the session compiles, its file written as a diagnostic's is; each without its `derives compare` for a foreign type and for a type with no constructor; and ``hold it in a type of your own that declares `compare` `` for any other.
- Where `==` or the equality constraint meets another module's abstract type that derives neither `equality` nor `compare` (§3.10), the help names the declaration to end, ``end Stack's declaration in stack.ern with `derives equality` ``, for a type whose source the job or the session compiles, its file written as a diagnostic's is, and ``declare Stack again with `derives equality` `` for a type of the session, each where the declaration may end so (§4.4); for any other there is none. A `derives equality` refused over a field that holds such a type has the same help. An abstract type that derives `compare` and is without equality at arguments with equality is named outside its module without its fields, `Entry.Entry, an abstract type whose fields have no equality`, and has no help.
- A type with no constructor (§3.5) named as a value or as a pattern is an unknown constructor, with the help ``Quiet is a type with no constructor; a type of one value is declared `type Quiet = Quiet` `` for a type the module or the session declares, and `Never is a type with no constructor, and has no value` for any other, each where no other help of an unknown constructor stands. `abstract` on such a type is refused with ``Quiet has no constructor for `abstract` to hide``, its help the declaration without the word, `` write `export type Quiet` ``, and at the prompt without `export` (§11.2), and `derives` after such a declaration with `` `derives` follows a type's constructors, and Quiet has none `` (§3.5, §4.4).
- A type or an alias written with another number of arguments than it has parameters is refused at its name, `Pair takes 1 type argument, not 0`.
- An alias that names itself is refused at the first of its cycle's aliases in source order, at the name in its body that leads into the cycle, as `the alias Tree names itself`, or `the alias A names itself through B and C`, the others in the cycle's order. An alias's parameter that its body does not name is refused, at the parameter, as `the parameter t of Tagged occurs nowhere in its body`. Each has the help that writes the alias as a type whose one constructor holds its body, ``a type that holds itself has a constructor, `type Tree = Tree(List(Tree))` `` and ``a parameter that only tells two types apart is a type's, `type Tagged(t) = Tagged(Float)` `` (§3.12).
- A type variable that is no parameter, in a type's fields or in an alias's body, has the help that writes the declaration's head with it, ``help: `type Box(a) = ...` declares it`` and ``help: `type alias Items(a) = ...` declares it`` (§3.9, §3.12).
- `abstract` on an alias is refused at the word with ``Mat3 is an alias, which has no constructor for `abstract` to hide``, its help ``a type that hides what it holds has a constructor, `export abstract type Mat3 = Mat3(...)` ``, and at the prompt without `export` (§11.2), and `derives` after an alias's body with `` `derives` follows a type's constructors, and the alias Mat3 has none ``. A member of an alias is refused at its declared name with `Pair is an alias, and takes no member`, its help ``declare it on the type, `fn Vec.+` `` where the expansion is a type the module or the session declares (§3.12, §4.4).
- An alias named as a value or as a pattern is an unknown constructor, with the help `Point is an alias of #(Int, Int), and has no constructor` where no other help of an unknown constructor stands. A type of a recursive group named at other parameters through an alias (§3.12) labels the name in the alias's body.
- At the prompt, an input that is `quit`, `exit`, `q` or `halt`, alone or called with no argument, where the name names nothing, has the help `:quit ends the shell` for the error it meets, and so does such an input with a `.` after it (§11.2).
- A `#` before a `{`, which §2.1 refuses, has the help ``a map is made by `Map.fromList([#(k, v)])` `` (Appendix E.3).
- A construction as a pipe's right-hand side, `x |> Some(2)` or `x |> W(b = 2)` (§5.7), is refused with ``a construction is a value, not a call, and `|>` does not fill it``, and the help `put the piped value in the construction itself`.

A token the parser refuses has, where no other sentence of the report gives it one, the help line of the table's first row that fits where it stands, a name in the table being that name unqualified:

| Where the token stands | The help line |
|---|---|
| a `<-` where the parser expects a delimiter | names `a < -1` (§2.6) |
| a `++` whose second `+` stands where the parser expects an expression | names `<>` (§4.8) |
| a `fn` where the parser expects a type | names the form a function type is written in, `(Int) -> Int` (§3.4) |
| a `()` where the parser expects an expression, a pattern or a type | names `Unit` (§3.1) |
| a token other than `->` after two or more types in parentheses | ``a tuple type is written with `#(`, as `#(Int, Int)` `` (§3.2) |
| a type name where the parser expects a `fn`'s name | `a function's name begins with a lowercase letter` (§2.3) |
| a type name where the parser expects a `let`'s name | `a value's name begins with a lowercase letter` (§2.3) |
| a `,` after an expression or a pattern in parentheses | ``a tuple is written `#(a, b)` `` (§3.2) |
| a `,` after a statement of a block | ``a tuple is written `#(a, b)`, and statements are separated by `;` `` (§3.2, §5.4) |
| an `=` after a constructor's argument, or where a clause's `->` is expected | none |
| an `=` after a parameter, where §4.7 does not refuse it as a mark | `a parameter has no default value` (§4.5) |
| an `=` straight before a `<` | ``less than or equal is written `<=` `` (§4.8) |
| an `=` straight after a `/` | ``inequality is written `!=` `` (§4.8) |
| an `=` after an argument of a function's call | says that an argument is given by its position, and names `==` (§5.2) |
| an `=` after a field's selection | ``there is no assignment: a record with a field changed is a new value, `Point(..p, x = 1)` `` (§5.6) |
| an `=` after any other expression | says that there is no assignment, and names `let` and `==` (§5.4, §4.8) |
| a `:` after a named field's value or an update's base | none |
| a `:` after a constructor's positional argument that is a name, in a construction or a constructor's pattern | ``a field takes its value with `=`, `made = ...` ``, the name before the `=` (§5.6) |
| a `:` after a name, a type name or a qualified name in an expression, where a name follows the `:` | ``a module's function is written with `.`, as `List.map` `` (§4.2) |
| a `->` where the parser expects `then` | none |
| a `->` after an expression | ``a lambda is written `fn(x) = x + 1` `` (§5.3) |
| a `;` after a clause's body | ``clauses are separated by `\|`, and a clause of several statements is a block, `p -> { a; b }` `` (§5.9, §5.4) |
| a `<>` after a pattern | ``no pattern takes a part of a string; match on `String.stripPrefix` or `String.stripSuffix` `` (§5.10, Appendix E.5) |
| a `!` after an expression | ``a send is written `send(address, message)` `` (§6.2) |
| the token after a `.`, where it is a `}`, the end of the input, or the first token of a later line | ``nothing ends with `.`, and statements are separated by `;` `` (§5.4) |
| an integer after a `.` that follows an expression other than a type name, which is refused at the integer | ``a tuple's component is taken by a pattern, `let #(first, _) = p` `` (§3.2, §5.10) |
| a `%` where the parser expects an expression or a declaration | ``a comment begins with `//` `` (§2.2) |
| a token after the name `case`, or after a call of it | ``a `match` is written `match x { 1 -> a \| _ -> b }` `` (§5.9) |
| a token after the name `not` | ``negation is written `!b` `` (§4.8) |
| a token after the name `catch` or `try` | ``nothing catches a fault: a failure a program expects is a value, an `Either` `` (§7.1, §7.3) |
| a token after the name `return` | ``there is no `return`: a block's value is its last expression's`` (§5.4) |
| the name `andalso` or `orelse` after an expression | ``they are written `&&` and `\|\|` `` (§4.8) |
| the name `div` or `rem` after an expression | ``integer division is written `/`, its remainder `%` `` (§3.1) |
| the name `end` after an expression | ``there is no `end`: a `match`, a `receive` and a block end at `}` `` (§5.4, §5.9, §6.3) |
| the name `import` or `open` where the parser expects a declaration, at the start of an input at the prompt, or before a type name | says that there is no `import`, or no `open` (§4.2) |
| a `-` where the parser expects a declaration, before the name `import` | the help of the name `import` |
| a `-` where the parser expects a declaration, before any other name or a reserved word | ``a module has no attributes: its name is its file's, and `export` stands before what it exports`` (§4.1, §4.2) |
| a `..`, or a `_` after a named field's pattern, directly in a constructor's pattern | ``leave the other fields out, `Point(x = 1)` ``, the named fields written before it, and where none is written ``write `_` for each positional field, and leave a named one out`` (§5.10) |
| a `..` where an element of a list is expected, or a `\|` after an element, in a pattern or an expression | ``a list's head and tail are written `x :: ...` ``, the elements written before it joined by `::`, `a :: b :: ...`, and `x :: ...` where none is written (§3.3, §5.10) |
| a name, a type name, a literal, a `_`, a `#(` or a `[` after a clause's body, the first token of a later line | the help of a `;` after a clause's body |
| a name, a type name or a literal after an expression | ``a call is written `f(x)`, and statements are separated by `;` `` (§5.2, §5.4) |

A printed type writes an alias as its expansion (§3.12). A printed type elides an effect variable bound to none (§3.9). An effect variable that occurs once in a printed type, and is not process-only, is printed as none, but within a parameter's type, and where an annotation of the definition names it, where it is printed, as §3.9's examples show, and so in a type printed before its definition ends: `let h : Int = fn(x : Int) = x` is reported as `found (Int) -> Int`.

The compiler shows the two inferred restrictions of §3.9. In a printed type a variable with the equality constraint is `a=`, and a process-only effect variable that occurs in no value position `e+`: `equal : (a=, a=) -> Bool`, `skip : () -> Unit receiving e+`. An effect variable that occurs in a value position is not marked: `self : () -> Address(m) receiving m`. A printed type is not an annotation: `e+` is written in none, and `a=` only as §4.7 says.

A diagnostic prints the name of a type, an alias, a function, a binding or a constructor plain where the module or the session declares it, as §9 lists it where the prelude declares it, and otherwise whole, from the root. A member is printed as its type's name and its own, `App.Util.Vec.+`, and a namespace whole. A name nothing declares is printed with the namespace its first segment names whole, `Top.Shell.Util.nope`, and as written where that names none. Printed otherwise are:

- a prelude name that a declaration of the module or of the session hides, or a binding where the error stands, `Prelude.x`, and a module's own name that a binding hides there, whole;
- a session's type that a later input declares again, and a type of a module's previous version, as §11.2 says;
- the name that §4.2's error of a name written longer than its shortest resolving form is about, whole, from the root, a prelude name as `Prelude.x`.

Code that a diagnostic writes, in its message or in its help, writes each name in its shortest resolving form where the error stands (§4.2), a type's among them: an annotation a help writes, the form a message asks for, `write Util.Circle(radius = ...)`, a fill as §5.6 quotes one, and the patterns of a `match` that does not cover its type. A pattern it writes has the parentheses it needs and no others (§5.10). A name no form reaches there is printed as a diagnostic prints a name (above). An error whose own sentence states its names otherwise prints them so.

A type variable is printed under its annotation's name; an unnamed one is `a`, `b`, ... for a value variable and `e`, `e1`, ... for an effect variable, avoiding the names in use and those a pattern the message shows binds.

An error at a rejected call site is reported at the first argument whose type breaks the restriction, names the argument's place, `which equal requires of its first argument`, and labels the callee with its type, which carries the restriction. Where the callee is not a name, `pair()(r)`, or a later use breaks the restriction, the error is reported at the function's name and shows its type. A declaration's printed type ends in its requirement as declared, `(List(a)) -> OrderedSet.Set(a) needs a.compare`, in a diagnostic, in `ern doc` (§11.4), and in the shell's `:type` and its completion listing (§11.2) alike.

### 11.6 `ern format`

`ern format [--check] [--verbose] path...` lays out each module named, and every module under each directory named, as `ern build` finds them (§11.1), in the one layout below, and writes it back in place. A module already in the layout is left as it is: nothing is written. A directory named is no source root: the path shape is checked from it, and nothing a namespace decides (§4.2). A file named alone is a module when its name ends in `.ern` and meets §11.1's path shape; one that is not is refused and left as it is, and so is a file under a named directory whose path from that directory breaks the shape; the other modules under it are laid out. So is a file the job cannot read, named alone or under a named directory, and the other modules named are laid out. The layout has no options.

`ern format -` lays out the module on standard input and writes it to standard output, and a diagnostic names that module `-`. `-` stands alone: a path beside it is refused. With `--check` nothing is written back: the path of each module not in the layout is written to standard output, a line each, as §11.5 writes one. `--verbose` writes on standard error a line for each module written back, `formatted src/x.ern`, its path written so too. A module that does not parse is left as it is, and its diagnostic is written as §11.5 says; `ern format -` without `--check` writes such a module to standard output as it came.

Only line breaks, the spaces between tokens and one spelling change. A field, not a path, given or matched by its own name alone, `seen = seen`, with no comment within it, is written as a pun, `=seen` (§5.6, §5.10), and a module that holds such a field is not in the layout. Every other token is written as it was written, so a literal keeps its spelling and a parenthesis stays.

Every comment stays beside the token it was beside. A comment that ends a line is not counted in that line's width. No rule moves a comment or breaks a token, so a line passes 100 columns by a comment or by a token too long for it. A block comment on a line of code is one space apart from the tokens around it, but for none after an opening bracket and none before a closing bracket or a separator.

A blank line inside a construct is kept, one where there were several, except after an opening bracket and before a closing one. One blank line stands between two top-level declarations. A doc block is kept as written, and each Ernest example in it that parses as a module or as a function's body is laid out as one, each of its lines measured with the indentation and the `/// ` before it; any other is left as it is.

The layout indents by steps of four spaces, and fits a line within 100 columns where these rules can:

- **A line stands a step in from the line on which the innermost construct open around it began**: a bracket, a brace, an expression an operator carries on, or a body after a `=`, `->`, `then` or `else` that ends a line.

  A line that opens with a closing bracket or brace, or with `else`, stands at its construct's line. An item standing after its bracket counts as beginning a line there, and so does an expression or a pattern standing after its opening parenthesis.

  A further clause, and a further line of a type's alternatives, opens with its bar two columns left of the step.

  Only a bracket's items are aligned; nothing is lined up under an `->`, an `=` or a trailing comment.
- **A line that opens with a binary operator carries on the expression above it.** A further line of the same expression stands at the same step. A line whose operator binds more tightly carries on the operand begun on the line above, and stands a step further in.
- **A block, a `match` and a `receive` run over lines however short**, a statement or a clause a line. What follows the closing brace, an `else`, a `then`, a `;`, a `)` or an operator, follows it on its line.
- **A bracket stays on one line when the whole line fits, and otherwise holds one item a line.** A bracket is the parenthesis, square bracket or `<<` around a call's arguments, a type's arguments, a function's parameters, a function type's parameters, a constructor's fields, declared or built, or the items of a tuple, a list or a bitstring.

  The first item stays on the bracket's line, each further item stands under it, and the closing bracket ends the last item's line. The outermost bracket breaks first, and of two on one line the first. A bracket of one item does not break.

  A comment before the first item that ends its line, a doc block among them, puts that item on a line of its own, and the items a step in.
- **A last item that opens a brace keeps the items on the bracket's line** where that line fits up to the brace, as a lambda whose body is a `match` does. The brace and the bracket close together.

  An item opens a brace when it is a `match`, a `receive` or a block, or a lambda, a call or a constructor whose body, last argument or last field opens one. A list, a tuple, a bitstring, a parenthesized expression, an operation and an `if` open none, and neither does an item that goes on past its brace, a bitstring's segment with a size or a type among them.
- **An `if` stays on one line when it fits, and otherwise breaks at every `then` and `else`.** A branch whose first line ends in a brace or a `then` stays beside its `then` or `else` when that fits: `then {`, `} else {`, `else match x {`, and `else if` are each written on one line.
- **The clauses of a `match` or a `receive` are laid out alike.** Where every clause's body fits whole on its `->`'s line, each stays there. Otherwise every body of the construct begins the line after its `->`, a body that is a block opening its brace at the end of the `->`'s line. A `receive`'s `after` clause is a clause.
- **The body after a lambda's `=`, a `let`'s `=` or `<-`, or an alias's `=`, stays on its line when it fits**, whole or up to a brace that ends its first line, and a `let`'s up to a `then` that ends its first line too. Otherwise it begins the next line. A lambda, a `let` and an alias have no other rule of their own.
- **A function's body begins on the line after its head's `=`, however short.** A body that is a block opens its brace at the end of the head's line. A `foreign fn`'s implementation string stands where a body does. A requirement (§4.9) follows the result type on its line, and `derives` (§3.5) the last constructor on its.
- **A head's result type stays on the line of the parameters' closing parenthesis where that line fits up to the head's `=`, a block's brace with it, the type whole.** Otherwise it begins the next line, a step in, opening with its `:`, `    : Either(ParseError, #(Expression, List(Token))) = {`. The parameters break first: a head that does not fit one line holds a parameter a line before its result type moves. A function's head, a lambda's and a `foreign fn`'s are laid out so.
- **A type whose alternatives do not fit breaks after its `=`**, and holds one alternative a line, as a `match` holds one clause a line.

### 11.7 Options

Each option, the jobs that take it, and the section that says what it does:

- `--attach name`, of `ern shell`: the listed peer the shell attaches to, with `--config-dir` and no file (§11.2).
- `--build-root build-root`, of `ern build` and `ern doc`: the root the compiled modules are written under (§11.1), and under `ern doc` read from (§11.4).
- `--check`, of `ern format`: nothing written back, and each module not in the layout named (§11.6).
- `--config-dir dir`, of `ern run`, `ern test` and `ern shell`, whose node it gives its key and peers, and of `ern config`, `ern reload` and `ern stop`, which require it, `ern config` creating it, printing its public key where it exists, or, with `--peer-dir`, listing a peer in it: the configuration directory (§8.3, §11.3).
- `--doc-root doc-root`, of `ern doc` given a directory: the root the documents or the pages are written under, the build root where it is not given (§11.4).
- `--emit-erl`, of `ern build`: the module's Erlang source written instead (§11.1).
- `--help`, alone, or alone after a job: the jobs, or the job's options, written to standard output.
- `--libs-dir dir`, of `ern run`, `ern test` and `ern shell`: a directory of the host's applications, each one's `ebin` a directory of the load path (§11.2).
- `--listen address:port`, of `ern config`: the `listen` of the directory it creates (§8.7, §11.3).
- `--load-path dir`, of `ern build`, `ern doc`, `ern run`, `ern test` and `ern shell`, given more than once: a root under which modules are found (§11.1, §11.2).
- `--main name`, of `ern run` and `ern shell`: the function run as the entry point, by its name alone (§11.2).
- `--man`, of `ern doc`: a manual page written instead (§11.4).
- `--package-dir dir`, of `ern run`, `ern test` and `ern shell`: the root package, in place of the directory the job is started in or the installation's package (§11.9).
- `--peer-dir dir`, of `ern config`: a node of this machine, by its configuration directory, listed among the peers of the directory `--config-dir` names (§11.3).
- `--source-root src-root`, of `ern build` and `ern doc`: the source root (§11.1); of `ern shell`, where the shell finds a module's source (§11.2).
- `--verbose`, of `ern build`, `ern doc`, `ern format`, `ern run`, `ern test`, `ern unpack`, `ern install` and `ern uninstall`: what the job decided or wrote, a line each on standard error (§11.1, §11.2, §11.4, §11.6, §11.9).
- `--version`, alone: `ern` and the toolchain's version text, written to standard output: `ern 0.11.0` for a release; `ern 0.11.0-dev` for the repository's own build; and `ern 0.11.0+1a2b3c4d` for an archive made from a checkout that does not stand at the release's tag or whose tree has uncommitted changes, the commit after `+`, with `.dirty` after the commit where the tree had them. A build whose version text is not the version alone is no release (§12.5).

An option a job does not take is refused with the jobs that take it, `--check is not an option of ern build; ern format takes it`.

A `--load-path`, a `--libs-dir`, a `--package-dir`, a `--source-root`, and a `--config-dir` of any job but `ern config`, or of `ern config` with `--peer-dir`, name a directory that is there; one that names none is refused with the path and the option, `nonexist: no such file or directory, which --load-path names`, and one that names a file so, `p: not a directory, which --load-path names`. A `--peer-dir` names a configuration directory that holds its `certificate.pem`; one that names nothing is refused as a `--load-path` is, and one that holds no `ernest.conf` or no `certificate.pem`, `conf: no configuration directory, which --peer-dir names`.

A `--config-dir` of `ern run`, `ern shell` or `ern test` that names none is refused with what makes it too: `ern run: nodir: no such file or directory, which --config-dir names; ern config --config-dir nodir makes it`.

A path that a help writes into a command or after an option, this one's, `ern build`'s (§11.2), a `chmod`'s (§11.2, §12.5) and §11.1's `--source-root` among them, stands between single quotes where it holds a character other than an ASCII letter, a digit, `/`, `.`, `_`, `-`, `+`, `:`, `@`, `%`, `=` or `,`, a single quote in it written `'\''`: `ern config --config-dir 'no such dir' makes it`. A path that holds a character the job escapes (§11) is written into no command: the help, or the refusal's clause, that would hold the command is left out.

### 11.8 Exit status

A job exits with status 0 when it has done what it was asked, and with status 1 when it refuses its command line or cannot do it: an option it does not take, a module that does not compile, a file it cannot read or write, a node whose carrier cannot start (§12.5). `--help` and `--version` exit with status 0.

`ern test` exits with status 1 unless every case passed and no process faulted during the run, and with status 0 for a module with neither tests nor examples. A fault of a process that a `Test.faults` outside a case started does not count, nor one of a process a case started, directly or through a process it started (§11.2, Appendix E.24). The fault of a process the initializers started, a service's among them, counts. `ern format` exits with status 1 where a module does not parse, and with `--check` where a module is not in the layout.

`ern run` exits with the status `Os.exit` gives when a process calls it, and with status 0 when the entry point returns with no fault standing (§6.3). A bare node (§8.7) exits by the termination that ends it, as below, or with the status an `Os.exit` on it gives. `ern run` exits with status 1 when the entry process faults, by a deadlock (§8.6) as by any other cause, or is killed.

The shell exits with status 0 when it ends, whatever its inputs did; with the status `Os.exit` gives where a process of the shell's own calls it (§11.2); and with status 1 where it cannot start, a file that does not load or an initializer that faults, or where its standard input faults it (§12.1), and says so as it ends, `the shell ends: its standard input is not UTF-8`. Keys it can no longer read, or its terminal that can no longer be written (§12.1), end it by the hangup's signal, with `--config-dir` or without it, and it says so, `the shell ends: its terminal is gone`.

An attached shell exits with status 1 where its attach is refused or its node is lost, and with status 0 where the node ended (§11.2). A fault of the shell's own for any other cause is a failure of `ern` itself.

A failure of `ern` itself exits with status 70. A job whose program exhausts the host's memory (§10), whose host would pass one of the four limits §11.2 names, or whose node dials a peer with its table of processes full (§12.5), exits with status 1, writing nothing of the host's but its message (§11). A job whose standard output or standard error can no longer be written exits with status 141, 128 plus the number of `SIGPIPE`, where the stream is no terminal; a stream is what it was as the job started.

A job the host's termination or hangup ends, `ern run` among them once the runtime has stopped as §8.6 says, ends by that signal where the signal began the end, and with the status of what began it, or of an `Os.exit` since, where the signal cut short an end already begun (§8.6). A signal that comes before the runtime can take signals is §12.4's. A job the host's interrupt ends, at once (§8.6), ends by that signal too: a shell reports its status as 130, 128 plus the number of `SIGINT`. `ern test` ends by that signal where it cut short the end of a run too, a module's tests' or an example's.

A job whose keys the host can no longer read, or whose terminal can no longer be written, ends by the hangup's signal, with `--config-dir` or without it (§12.1), which it sends itself once its output is flushed: a shell reports its status as 129, 128 plus the number of `SIGHUP`.

### 11.9 Packages

A *package* is a directory that holds a *manifest*, the file `package.conf`. Its Ernest stands under `src` and is built under `build` (§11.1), and its Erlang stands compiled under `ebin`. Its version is its file `VERSION`, one line that holds a version and ends in a line feed. A `VERSION` not of that form gives its package no version. So does one the job cannot read. No job reads the root package's `VERSION`.

```json
{
  "ernest": "0.11.0",
  "packages": [
    {
      "name": "epx",
      "version": "0.2.1",
      "url": "https://example.org/epx/epx-0.2.1.tar.gz",
      "sha256": "<64 hexadecimal digits>"
    }
  ]
}
```

**The manifest.** `package.conf` is JSON, an object of two fields, `ernest` and `packages`. `ernest` is a version, the least release of Ernest the package is written for. `packages` is a list that holds an entry for every package whose modules the package's own modules use, directly or through another package.

An entry has a `name` and a `version`, and may have a `url` and a `sha256`, which `ern unpack` alone uses (**`ern unpack`**). In the root package's manifest, an entry's version is the one the root package is built with. In a named package's, it is the least version of its package that the named package works with (**The build**).

A name is written as a file's name is (§11.1). The package's namespace is the one §4.2 makes of its name: the package `pixel_map` provides `PixelMap`. A version is three numbers joined by `.`, `0.2.1`, none written with a leading zero. Two versions compare number by number, the first number first. A `url` is an RFC 3986 URI whose scheme is `https`, in either case, and whose host is not empty. A `sha256` is 64 hexadecimal digits, their letters lowercase.

A manifest holds neither the name nor the version of its own package: a package's name is its directory's under `lib`.

A job refuses a manifest that is not JSON, that holds a number, whole or not, too large for the host to read, that gives a field it does not know or one twice, that lacks `ernest`, `packages`, or an entry's `name` or `version`, that gives a field a value not of its form, or that names one package in two entries. It says every fault, a line each, in the order of where each stands. An absent field's fault stands at the end of the object that lacks it. An entry that gives a name an earlier entry gives has a fault at its end too, each such entry one. Faults at the end of one object stand in the order this paragraph names them. A manifest that is not JSON, or that holds such a number, is one fault.

A refusal over a manifest names the job, the file and what is wrong: `ern build: package.conf: two entries name leaf`. A refusal writes a digest whole, which the examples here cut short.

**The root package.** `ern build`, `ern doc`, `ern run`, `ern test`, `ern shell` and `ern unpack` read the manifest of the directory they are started in, where it holds one. That directory is then the job's *root package*, and a package its manifest names is a *named package*. A job started in the installation's package's own directory reads it as such a root package, and `ern build` and `ern unpack` there write it by the rules of any other. Started where there is none, each but `ern unpack` takes the installation's package as its root package where the installation holds one (**The installation's package**), and otherwise has none. `ern unpack` started where there is no manifest is refused, `ern unpack: package.conf: no such file or directory`.

A directory holds a manifest where it holds the name `package.conf`, whatever the name reaches. A manifest the job cannot read is one fault of the manifest's form. A link to nothing is refused as a path that names nothing is (§11), `ern build: package.conf: no such file or directory`. A file the job cannot read is refused with the host's reason, `ern build: package.conf: permission denied`. A job that cannot tell whether the directory holds the name is refused the same way.

A job given a file or a directory as its argument reads the manifest only where the path, resolved as §11 says, begins with the working directory's segments, and otherwise is as one started where there is none. No job looks for a manifest in a directory above the one it is started in. An attached shell reads none: its load path and its named packages are its node's (§11.2).

`ern run`, `ern test` and `ern shell` take `--package-dir dir`. The root package is then `dir`, and not the directory the job is started in. The job reads the manifest of `dir` whatever path it is given, and no other. A `dir` that holds no manifest is refused, `ern run: /opt/chart/package.conf: no such file or directory`.

The examples here are of a job started in its root package. A refusal writes each path of the root package that it names, the manifest and `lib` among them, as §11.5 writes a path, wherever the path stands in its text. So a job started elsewhere under `--package-dir` writes `ern run: /opt/chart/package.conf: epx 0.2.1 is not under /opt/chart/lib; ern unpack puts it there`.

A job given no `--package-dir` is refused where every user may write its root package's directory and the directory has the sticky bit, as `/tmp` has: `ern run: .: may be written by every user`. Every user may write a directory where its mode lets those write it who are neither its owner nor of its group. The directory's owner is not tested. The installation's package is held to no such test (§11).

A named package stands under the root package's `lib` at its name, `lib/epx`, a directory or a link to one. A job that reads the manifest, `ern unpack` aside, refuses a named package that is not there: `ern build: package.conf: epx 0.2.1 is not under lib; ern unpack puts it there`. No job reads a `lib` but the root package's: a named package's own `lib` is passed over.

A job that reads the root package's manifest refuses a running `ern` whose release, the three numbers of its version text (§11.7), is earlier than the release the manifest's `ernest` names: `ern unpack: package.conf: written for ern from 0.9.0, and this is ern 0.8.2`. The line writes the version text whole, `and this is ern 0.11.0-dev`. The test is made wherever the manifest's `ernest` is of its form, whatever the manifest's other faults. A job refused so says no other refusal of its root package. The installation's package is held to no such test.

A job says its root package's refusals in this order, each group whole: the manifest's form, the directory every user may write, the entries' namespaces (**The namespaces**), the named packages not under `lib`, a path given under `lib` (**The build**), and, in `ern build`, the build's rules. An entry's namespace and its place under `lib` are tested only where the entry is of its form.

A job refuses first what its command line alone shows, an option it does not take, an option's spelling and the count of its arguments among it, and a directory an option names that is not there or is no directory (§11.7). A job that refuses so says no refusal of its root package. A job whose root package is refused says no other refusal of the path it is given, a file that is not there among them. In single-file mode `ern build` refuses the file it is given before it builds a named package: a path that names nothing, one that is no regular file, a name that does not end in `.ern`, and a path that breaks §11.1's rule of its shape. Where it refuses the file, it builds no named package.

In directory mode (§11.1), a directory named `lib` that stands beside a `package.conf` is passed over, as a name that begins with a dot is, by every job that walks a directory, `ern format` among them.

**The installation's package.** An installation of Ernest holds a package beneath its prefix in `lib/ernest/build/package`, the *installation's package*: a manifest and a `lib`, and nothing else of a package's. The first `ern install` makes it, and `ern install` and `ern uninstall` write it (**`ern install` and `ern uninstall`**), as do `ern build` and `ern unpack` started in its directory (**The root package**); an Ernest installed over the installation, as `make install` does, removes each package's `build`. `make install` names the packages it keeps on one line, each by its name and the first line of its `VERSION`, or by its name alone where it holds no `VERSION`: `kept: epx 0.3.0, http 0.1.0; ern install builds them`. The installation's package's manifest names each installed package at the version installed, and its `ernest` names the release of the `ern` that last wrote it. The repository's own build (§11.7) holds none.

A job that takes the installation's package as its root package, started where there is no manifest (**The root package**), builds no named package and holds none of the build's rules (**The build**): it reads the named packages' builds as they stand, as `ern doc` reads a project's. Its refusal of a named package not under `lib` ends `; ern install puts it there`, `ern run: /usr/local/lib/ernest/build/package/package.conf: epx 0.3.0 is not under /usr/local/lib/ernest/build/package/lib; ern install puts it there`, and its refusal of a path given under `lib` ends `which ern install builds`.

Where the root package is the installation's, and a refusal of a module found nowhere, §11.5's, the shell's or a run's (§11.2), names one at the namespace of a named package whose `build` is not there, the refusal gains an ending: `main.ern:2:16: no module Epx under the source root or on the load path; epx 0.3.0 is installed and not built; ern install builds it`.

**The load path.** The build of each named package, `lib/epx/build`, stands on the job's load path, in the manifest's order (§11.1, §11.2). Under `ern run`, `ern test` and `ern shell` its `ebin` stands there too, `lib/epx/ebin`, as an application's does (§11.2). The host takes the package's name for the application's, and finds the package's `priv` beside that `ebin`. A named package's `build` or `ebin` that is not there adds nothing. A directory that an option names too, by a path that resolves to the same one (§11), stands on the load path once, at the option's place.

Under `ern run`, `ern test` and `ern shell` the root package's own `ebin` stands on the load path too, after the directories the options add and before the named packages' (§11.2): a `.beam` of the root package's is found before a named package's of the same name, and no job checks for one. The host takes the root package's directory's name, up to its first `-`, for the application's, and finds `priv` beside the `ebin` by it. A root package's `ebin` that is not there adds nothing, and one an option names too stands once, at the option's place. The manifest does not put the root package's own `build` on the load path; §11.1 and §11.2 place it, as they place any directory.

No job compiles a package's Erlang. No job but `ern run`, `ern test` and `ern shell` runs code of a package.

**The namespaces.** A job that reads a manifest refuses an entry whose namespace is one §4.2 takes or one a library of the toolchain's own provides (Appendix G): `ern run: package.conf: the entry for io names Io, which no package may take`, and `ern run: package.conf: the entry for json names Json, which a library of the toolchain's own provides`.

A named package's namespace, and every namespace under it, is found under that package's build alone, and in the package's own build under its `src` too. A compiled module at one of them under any other root of the load path, found where a job looks for a module or read at a node's start under `--config-dir` (§8.7), is refused as a `.erc` found at a module's path that holds another module is (§11.1, §11.2), in the words of the build's refusal below at the file found: `ern run: /home/ada/src/leaf/build/leaf.erc: Leaf is the package leaf's, which package.conf names; give leaf another name`. The package's build provides no other namespace, wherever it stands on the load path, and a compiled module given there at another namespace is refused (§11.2).

A build removes such a compiled module that is stale (§11.1), in directory mode or given one file, says so as it says each stale `.erc` it removes, and finds the module in the roots after it; `ern doc`, which removes no `.erc` (§11.4), passes over it.

A module outside the named packages is one whose source lies under no named package's `src`. A job that compiles one, `ern build`, `ern doc` and the shell's `:load`, refuses it at a named package's namespace or under it, and fails that file alone, as a module that does not compile fails (§11.1): `src/leaf.ern: Leaf is the package leaf's, which package.conf names; give leaf another name`, the part of the path to rename named as §11.1 names it. Where the root package is the installation's, the refusal names both ways out: `util.ern: Util is the package util's, which /usr/local/lib/ernest/build/package/package.conf names; give util another name, or start the job in a directory that holds a package.conf`. `:load` of a module the package's build holds loads that module and compiles no such file, and `:reload` passes one over (§11.2).

**The build.** `ern build` alone reads the named packages' manifests, and holds the manifests to each other before it compiles. It refuses the build where one of these rules is broken, and says every rule broken before anything compiles, a line each. Each entry's lines come first, in the order of the root package's entries: its manifest's form first, then this list's rules in its order, a module's by its path. Each cycle's line comes last.

- A named package holds a manifest and a `VERSION` of its form: `ern build: package.conf: lib/leaf holds no package.conf`, `ern build: package.conf: lib/leaf holds no VERSION`, and `ern build: package.conf: lib/leaf/VERSION is not one line that holds a version`. Its `VERSION` says its entry's version: `ern build: package.conf: the entry for leaf says 1.2.0, and lib/leaf holds 1.3.0; remove it, and ern unpack puts 1.2.0 there`. Where `lib/leaf` is a link, the text ends `; ern unpack puts 1.2.0 there`. A `VERSION` not of its form is held to no entry's version.
- The running `ern` is of the release a named package's `ernest` names or of a later one, as the root package's is tested (**The root package**): `ern build: package.conf: leaf 1.2.0 is written for ern from 0.11.0, and this is ern 0.10.2`.
- For each entry of a named package's manifest, the root package's manifest holds an entry of that name whose version is that entry's or a later one: `ern build: package.conf: mid 0.4.0 needs leaf from 1.3.0, and the entry for leaf says 1.2.0`, and `ern build: package.conf: mid 0.4.0 needs codec from 1.1.0, and no entry names codec`. Where the root package's entry of that name is not of its form, the rule says nothing of it.
- Every module under a named package's `src` stands at the namespace of the package's name or under it, `Epx` and `Epx.Window` for `epx`: `ern build: lib/leaf/src/util.ern: the package leaf provides Leaf and what stands under it`. A module is found as directory mode finds one (§11.1), its namespace is its path's, and no source is read: a `.ern` the job cannot read is held to the rule as any other.
- The named packages hold no cycle, each with the packages its manifest names: `ern build: package.conf: a cycle among the packages: mid, leaf`. A cycle is the named packages under `lib` that each reach themselves and each other through the packages their manifests name. Its line names them in the order of the root package's entries, and the cycles stand in the order of their first packages.

The rule of a package's modules holds a path that breaks §11.1's rule of its shape to no namespace, and it fails where the package is built. A `src` that cannot be walked is refused in the words directory mode has for it (§11.1), in the place of the package's modules. A `src` that is there and reaches no directory, a file or a link to nothing among them, is refused in the same place, `ern build: lib/leaf/src: not a directory`. A named package whose directory does not hold the name `src` has no module: its build compiles nothing, writes nothing and removes nothing, and `--verbose` names no root of it.

The rules are held of each named package that stands under `lib`. Its manifest is read as the root package's is, and a fault of its form names its file: `ern build: lib/leaf/package.conf: two entries name codec`. A manifest with such a fault is held to the rules in what it holds of its form, its `ernest` and each entry of its form. The namespace of a named package's entry is not tested. A line names a named package by its name and its entry's version, `leaf 1.2.0`.

An entry whose package no module uses is accepted.

`ern build` then builds each named package, whatever file or directory it builds, compiling its `src` into its `build` as it compiles a directory (§11.1), after the packages its manifest names and otherwise in the root package's order.

`ern build` refuses a path it is given that is the root package's `lib`, a named package's directory, or a path under one, and `ern doc` refuses each but a `.erc`: `ern build: lib/epx/src/epx.ern is the package epx's, which ern build builds`, and `ern build: lib holds the named packages, which ern build builds`. A path under `lib` and under no named package's directory is refused as `lib` is. Each job refuses its `--build-root` there the same way, after the paths it is given. `ern doc` given a named package's `.erc` reads it as it reads any (§11.4).

A path is under a directory, in this section, where its segments, resolved as §11 says, begin with the directory's: `lib/epx/src/epx.ern` is under `lib/epx` for a named package that is a link as for one that is a directory. No link is followed: a path that reaches the same file by other segments is under neither `lib` nor a named package's directory.

The load path of a named package's build is the standard library, the builds of the packages its own manifest names, each under the root package's `lib`, and the builds of the toolchain's libraries. Under `--emit-erl` the named packages are built as without it, and the root package's modules are written as `.erl`. `--verbose` speaks of the named packages' builds as of the root package's, each package's source root and build root first, and of them all before the root package's modules. `ern doc` builds no named package, and reads their builds as they stand.

A module of a package that does not compile fails as §11.1 says: a module that uses it, of a named package or of the root package, is not compiled, and every failure is reported.

**Versions.** A version of a package from 1.0.0 on keeps every name that a version from 1.0.0 on before it exports, at its type and with what it does. A version that does not is a version of a package of another name. A version before 1.0.0 promises nothing. No job checks the promise.

**`ern unpack`.** `ern unpack [--verbose]` takes no argument and reads no network. It says nothing but its refusals, a link it removed (below) and, under `--verbose`, a line on standard error for each named package: `unpacked lib/leaf-1.2.0.tar.gz as lib/leaf` for one it unpacked, and `lib/epx stands at 0.2.1` for one that stood at its entry's version. For each named package that does not stand under `lib` at its entry's version, by its `VERSION`, it unpacks the package's archive there, in the manifest's order. An entry it refuses stops no other. It says its lines first, in the manifest's order, and then its refusals, in the manifest's order, those of a write that failed last.

It reads the archive from `lib`, under the entry's name, `-`, its version and `.tar.gz`: `lib/epx-0.2.1.tar.gz`. The archive is a tar archive compressed by gzip, read as the host's `erl_tar` reads one. Its members all stand in one directory, named as the archive is without `.tar.gz`, `epx-0.2.1`. That directory is a package whose `VERSION` says the entry's version.

A member's name is that directory's name, alone or with segments after it, joined by `/`, none `..`. An empty segment and a `.` name nothing, wherever they stand in a name. A directory a member stands in need not be a member, and the archive holds it all the same. Where two members have one name, the last stands. A file or a directory whose own name begins with a dot is unpacked as any other, `leaf-1.0.0/ebin/.gitignore`, where the copy of `ern install dir` passes it over.

A member is a directory or a regular file, tar's contiguous file among them. An archive that holds a symbolic link, a hard link, a named pipe or a device is refused. A member of a kind the host does not know is passed over, whatever its name, a pax global header among them, which `git archive` writes.

The job checks the archive's SHA-256 against the entry's, and an archive that fails the check is read no further. It unpacks the bytes it checked, the archive's directory as `lib/epx`. Each directory and each file is made with the permission bits the host's mask leaves it (Appendix E.17). A file whose member's mode lets its owner run it may be run by whoever may read it, and nothing else of a member's mode is read.

A link at `lib/epx` is removed, and not followed, once the archive has passed every check, and the job says so on standard error, with `--verbose` or without, before the package's own line, `removed the link lib/epx`; a refused archive leaves it.

Anything else there, a directory of another version or of none among it, is refused and left as it is:

- `ern unpack: package.conf: the entry for epx says 0.2.1, and lib/epx holds 0.2.0; remove it, and ern unpack puts 0.2.1 there`;
- `ern unpack: package.conf: the entry for epx says 0.2.1, and lib/epx holds no VERSION; remove it, and ern unpack puts 0.2.1 there`;
- `ern unpack: package.conf: the entry for epx says 0.2.1, and lib/epx/VERSION is not one line that holds a version; remove it, and ern unpack puts 0.2.1 there`;
- `ern unpack: package.conf: the entry for epx says 0.2.1, and lib/epx is no directory; remove it, and ern unpack puts 0.2.1 there`.

The archive stays where it is.

The job holds `lib/.unpack` locked while it works, as a node holds `ernest.pid` (§12.5), making the file where it is absent and leaving it at its end. A second run waits for the lock. `ern install` and `ern uninstall` hold the installation's package's `lib/.unpack` so, for the whole of their work. A link at `lib/.unpack` is refused, with the host's reason, as one at `ernest.pid` is (§11.2).

The job unpacks into `lib/.epx-0.2.1` and renames it `lib/epx`. A job that ends as it unpacks leaves `lib/epx` as it was, as the archive holds it, or absent where a link stood, and never with part of an archive. What the machine's own end leaves there is the file system's (§11). A run that unpacks a package first removes whatever a run left beside `lib/epx`, each name in `lib` that begins with `.epx-`, a link removed and not followed.

The job refuses an entry it must unpack that has no `sha256`, and gives the archive's SHA-256 where the archive is there: `ern unpack: package.conf: the entry for leaf has no sha256; lib/leaf-1.2.0.tar.gz has 71be…`. It refuses a named package whose archive is not there, in one line that says where to put it and, where the entry has a `url`, what to download: `ern unpack: package.conf: epx 0.2.1 is not under lib; download https://example.org/epx/epx-0.2.1.tar.gz to lib/epx-0.2.1.tar.gz`, and `ern unpack: package.conf: leaf 1.2.0 is not under lib; put leaf-1.2.0.tar.gz in lib`.

It refuses an archive whose SHA-256 is not the entry's, `ern unpack: lib/leaf-1.2.0.tar.gz: its sha256 is 71be…, and the entry for leaf says 9f2c…`. It refuses one that holds no manifest or no `VERSION`, `ern unpack: lib/leaf-1.2.0.tar.gz: holds no package.conf`, one whose `VERSION` is not of its form, `ern unpack: lib/leaf-1.2.0.tar.gz: leaf-1.2.0/VERSION is not one line that holds a version`, and one whose `VERSION` says another version, `ern unpack: lib/leaf-1.2.0.tar.gz: holds leaf 1.3.0, and the entry for leaf says 1.2.0`.

It refuses an archive the host cannot read with the host's reason, one that holds a name that is not UTF-8 among them: `ern unpack: lib/leaf-1.2.0.tar.gz: Unexpected end of file`. A path the job cannot write is refused with the host's reason, `ern unpack: lib/.leaf-1.2.0/a: no space left on device`.

It refuses one with a member of another kind, `ern unpack: lib/leaf-1.2.0.tar.gz: leaf-1.2.0/fifo is neither a directory nor a regular file`, and one with a name that breaks the rule above, `ern unpack: lib/leaf-1.2.0.tar.gz: other-1.0/x stands outside leaf-1.2.0`, and `ern unpack: lib/leaf-1.2.0.tar.gz: leaf-1.2.0/a/../b is no member's name`, a line for each such member, in the archive's order.

It refuses an archive whose `ebin` holds a `.beam` of a name that another named package's `ebin` holds, that of its archive where the package does not stand at its entry's version, and that under `lib` where it does: `ern unpack: lib/leaf-1.2.0.tar.gz: util.beam is mid's too, and the host loads one`. It refuses one whose `ebin` holds a `.beam` named as a module of the host's own or of the toolchain's, which §11.2 finds first, `ern unpack: lib/leaf-1.2.0.tar.gz: lists.beam is the host's own module, which is found first`, or named as a unit is, `ern@` and a path (§11.1), `ern unpack: lib/leaf-1.2.0.tar.gz: ern@leaf.beam is named as a unit is`. A named package that stands at its entry's version, one linked by hand among them, is held to none of these refusals.

Nothing of a refused archive is unpacked. A refusal of one named package stops no other, and the job says every refusal of its run.

**`ern install` and `ern uninstall`.** `ern install [--verbose] [dir | name-version.tar.gz]` enters a package into the installation's package, from the package's directory or its archive, and `ern uninstall [--verbose] name` takes the package of that name out. Neither reads a network or the manifest of the directory it is started in. Each says nothing but its refusals, the build's errors, each stale `.erc` the build removed (§11.1) and, `ern install` with no argument, that no package is installed (below); under `--verbose` it writes what `ern build` writes of the build below (§11.1), a line for each manual page it writes or removes (below), and a line for the package, `installed epx 0.3.0 as /usr/local/lib/ernest/build/package/lib/epx` or `uninstalled epx 0.3.0`. The repository's own build refuses `ern install`: `ern install: this ern runs from its checkout, which holds no package; make install PREFIX=dir installs one that does`.

Before it writes anything, each job refuses an installation's package it cannot write, or, where there is none, the directory it would make it in, with the host's reason and who may: `ern install: /usr/local/lib/ernest/build/package: permission denied; run ern install as a user who may write there`. On a file system mounted read-only the reason is the host's alone, `ern install: /usr/local/lib/ernest/build/package: read-only file system`. It refuses so a `share/man/man3` beneath the prefix that it cannot write, which it writes too (below), or, where there is none, the nearest directory above it that is there. It then holds the lock (**`ern unpack`**). Each directory and file it writes, every user may read and its owner alone may write, and a file its owner may run, every user may run, whatever the host's mask.

`ern install` given a path that reaches a directory takes a package's directory, which holds `package.conf`, `VERSION` and `src`: `ern install: /home/ada/src/epx: holds no VERSION`. Its version is its `VERSION`'s, `ern install: /home/ada/src/epx/VERSION is not one line that holds a version`. Its name is the one namespace at the top of `src`, a module `src/epx.ern` or a directory `src/epx` that holds one, each found as directory mode finds a module and held to its rule of a path's shape (§11.1): `ern install: /home/ada/src/epx/src holds no module`, and `ern install: /home/ada/src/epx/src holds Epx and Util at its top, and a package provides one namespace and what stands under it`. A name an entry may not give is refused as the entry is (**The namespaces**), in the two jobs' words: `ern install: /home/ada/src/json/src: the package json names Json, which a library of the toolchain's own provides`.

The job copies `package.conf`, `VERSION` and `src`, and `ebin` and `priv` where the directory holds them, into the installation's package's `lib` under a name that begins with `.epx-`, and renames the copy `lib/epx` once whole, as `ern unpack` writes a package. The copy passes over a name that begins with a dot, and holds directories and regular files alone, as an archive does, a link or any other entry refused as the job lists it: `ern install: /home/ada/src/epx/priv/libx.so is neither a directory nor a regular file`. The entry it writes names the package and its version, and holds no `url` and no `sha256`.

`ern install` given any other path takes a package's archive, named as `ern unpack` reads one, `epx-0.3.0.tar.gz` for `epx` at 0.3.0: `ern install: epx.tgz is not named name-version.tar.gz, as a package's archive is`. The job copies the archive into the installation's package's `lib` and unpacks it there by `ern unpack`'s rules but the digest's, each refusal naming the archive given: `ern install: epx-0.3.0.tar.gz: holds no package.conf`, and `ern install: epx-0.3.0.tar.gz: holds epx 0.4.0, and its name says 0.3.0`. The entry it writes holds the archive's SHA-256.

Either way, the job holds the package's `ebin` to `ern unpack`'s tests of an archive's, against every other installed package, `ern install: /home/ada/src/epx: util.beam is mid's too, and the host loads one`. It removes first what a run left beside `lib/epx`, as `ern unpack` does. It writes the entry into the installation's manifest in place of one of that name, and keeps the directory, the archive and the entry that stood there aside, under a name that begins with `.epx-`, until the build has passed.

The job then builds the installation's packages, the installation's package as the root package, as `ern build` builds a project's named packages (**The build**), a package no longer current compiled again (§11.1). It says the build's refusals in the two jobs' words, which name no manifest and speak of what is installed: `ern install: foo 0.1.0 needs epx from 0.3.0, and no epx is installed; ern install puts it there`, and `ern install: foo 0.1.0 needs epx from 0.4.0, and epx 0.3.0 is installed; ern install puts a later one there`. Any other is the build's, without its manifest. A fault of the package's own manifest and an error of its source name the file in the installation's package, which the job removes where it fails.

Where the build fails, the job removes what it wrote, puts back what it kept aside and builds again, saying nothing of that build, so that the installation's package stands as it stood. Where a module did not compile, its last lines say, a line for each package one of whose modules did not compile, what stays and the way out:

- `ern install: epx 0.4.0 does not build, and epx 0.3.0 stays`, or `and no epx is installed` where none stood;
- for a package that uses it, directly or through another, `ern install: foo 0.1.0 does not build over epx 0.4.0, and epx 0.3.0 stays; ern uninstall foo first`;
- for one that does not, `ern install: bar 0.2.0 does not build, and epx 0.3.0 stays; ern uninstall bar first`.

`ern install` with no argument builds the installation's packages, a package whose `build` is not there among them, with nothing to put back. Where the installation holds none, it does nothing and says so, with status 0: `ern install: no package is installed; ern install dir installs one`. A package that does not build stands as it is, and its line says so: `ern install: foo 0.1.0 does not build; ern uninstall foo, or ern install a version that does`.

`ern uninstall name` takes the package out, its directory, its archive and its entry. It refuses a name the installation's package does not name, `ern uninstall: no epx is installed`, and, before anything is removed, a package another installed package needs, a line for each that needs it: `ern uninstall: mid 1.0.0 needs leaf; ern uninstall mid first`. It then builds the packages as `ern install` does, with nothing in the package's place, and puts the package back where the build fails, its last lines as `ern install`'s: `ern uninstall: bar 0.2.0 does not build, and epx 0.3.0 stays; ern uninstall bar first`.

Once its build has passed, each job writes the manual page of each module of the installed packages into `share/man/man3` beneath the prefix, where `man` finds Ernest's own: `share/man/man3/Ernest.Epx.3ern`. A page is named, laid out and written as `ern doc --man` writes a directory's (§11.4), from the package's build, and names its module's source from the package's directory, `src/epx.ern`. `ern install` with no argument writes them where its build fails too, of each package that built. Each job then removes there each page at the namespace of a package it entered or took out, or under it, whose module the installation does not hold. Under `--verbose` each page written or removed is a line, `wrote /usr/local/share/man/man3/Ernest.Epx.3ern` or `removed /usr/local/share/man/man3/Ernest.Epx.Gone.3ern`, before the package's. A page the job cannot write or remove is refused with the host's reason, and what the build left stands.

An install or an uninstall that runs to its end leaves the installation's package whole, as it stood where the job was refused, and two started at once run one after the other. While one runs, a job that reads the installation's package may be refused for a moment, between a package standing in `lib` and the packages that use it being compiled again. One that is ended as it works leaves what it had written, and the entry and the directory may then say two versions, which an install of that package puts right. A node that runs meanwhile keeps the modules it read at its start: where it spawns on a peer a definition of a package replaced since, the spawn fails with `Other` (§11.1).

## 12. The Runtime

What the runtime does behind the rules of §7 to §9, which a program relies on through those sections alone and a toolchain promises whole: its system processes, the host's terms for Ernest's values, the causes it raises at its boundaries, how it ends a program, the carrier between nodes with its frames, its exchange and its measure of a node's load, and which process pays a cost of §10. §10 states what every runtime must give, and this chapter how this one gives it; the keys and the causes of §12.1 and the causes of §12.3, which a program matches, bind a toolchain as §10 does. What §8.7 names of the runtime's own is placed for a peer without waiting; a restart and a node's end wait for a peer's answer, as §8.7 says.

The runtime runs one scheduler, and one scheduler for the host's long native calls, for each processor its program may run on as it starts: the processors online, within those the operating system lets it use. A processor brought online later is used from the next start.

The operating system limits the files a run holds open, as `ulimit -n` sets the limit, its sockets, its listeners and the programs it starts among them. The limit leaves the system processes, a fault's report and the end able to run: a run loads at its start the toolchain's own Erlang that a run calls, which is the runtime's and the Erlang module of each of the toolchain's libraries (Appendix G), each module with the host's modules it calls, and loads each unit with every module its code calls, its foreign functions' among them (§8.4).

An operation that would open a file beyond the limit answers the host's refusal, `Left(Other("too many open files"))` (Appendix E.1), and the process that took it lives on. A module that only a foreign module calls is loaded at its first call, and a call that the limit leaves the host unable to load is a raise of the foreign function that made it, `raised error:undef` (§12.3).

### 12.1 The system processes

The system processes of §8.2, what each does with what its module asks.

**Standard output and standard error.** `stdout` writes the bytes it receives to standard output as they are, and adds nothing; a string reaches it as its UTF-8 bytes. `stderr` does the same to standard error. A write returns once its stream has taken the bytes, and waits while the stream is behind. A stream that can no longer be written, its reader gone or its device failing, ends the program (§8.6), and what was still to be written to it is lost. Where the stream is a terminal, the program ends by the hangup's signal, whether the write or the hangup comes first (§11.8).

**A session's screen.** On a node a shell is attached to (§11.2), `stdout` and `stderr` write what a process a session started sends them to that session's screen; a *process a session started* is one the session started on its node, directly or through a process it started there, until the session ends (§11.2). A session's own process (§11.2) writes to that session's screen too, and faults where it reads a line or subscribes to the terminal, as a process the session started does (§11.2). What any other process sends goes to the node's own standard output or standard error, which in a shell are its own screen. A process of the runtime's own that acts for another (§6.5, §6.9) writes as the one it acts for.

**Text from the host.** Text the host gives a program is UTF-8, or is an error of the function that met it: a value where the function's type carries one, and a fault of the process that asked where it does not. Nothing is left out for its bytes; where a whole cannot be given as text, a directory's listing, the error names it.

**Standard input.** Standard input is read as UTF-8, whatever the host's locale. `stdin` answers each request with the next line, without its line feed and without one carriage return before the line feed, and with `None` at end of input. A last line without a line feed is a line, and keeps a carriage return it ends in. A line that is not UTF-8 faults the process that asked for it with `Fault("the standard input is not UTF-8")`. A standard input that cannot be read as lines or bytes faults the process that asked for the line or the bytes with `Fault("the standard input could not be read: r")`, `r` the host's reason, but one that is a directory, or a descriptor open for writing alone, answers no read, and the process that asked waits without end; keys are **Keys**'s.

A request for bytes is answered with what has arrived, at least one byte, and `None` at end of input. A line is read whole however long it is. Lines and bytes are read from one stream, each request taking up where the one before it stopped.

A read of a line or of bytes whose caller has ended or restarted (§6.9) before it is answered is dropped, and what it would have taken is the next read's. A restart drops the read its process waits in before the new run begins. A line or bytes answered before `stdin` learns of its caller's end or restart are dropped with the answer (§6.2), and are no later read's.

**The terminal.** The terminal sends each subscriber an `Event` (Appendix E.16) for every key pressed and for every change of the terminal's size. A subscription is held and ends as Appendix E.0 shape rule 2 says. Where standard input is not a terminal, a subscription is refused with `Left(NotATerminal)` and claims nothing, whether or not a line or bytes were read before it. The terminal answers a request for the size with the size now, and with `Left(NotATerminal)` where standard output is not a terminal or its terminal has no rows or no columns (Appendix E.16).

The terminal and standard input are one terminal, read as keys or as lines: a subscription claims it for keys as it is made, and gives the claim back where it is refused, and a read of a line or of bytes claims it for lines. Keys are read as UTF-8 too, and keys that are not UTF-8 fault the entry process with `Fault("the standard input is not UTF-8")`.

The first claim stands, and a claim the other way faults the process that makes it. A subscription after a line or bytes were read faults the subscriber with `Fault("the terminal is already read as lines")`. A read of a line or of bytes after a subscription was granted faults the reader with `Fault("the terminal is already read as keys")`. A subscription is answered in this order: `Left(NotATerminal)` first, which claims nothing; then the claim, whose fault stands before any refusal; then the refusals of §12.5 and the mode's (**Keys**), which give the claim back.

**Keys.** A subscription is answered once the terminal is in the mode the keys need: nothing typed after `subscribe` returns is echoed. While a program is subscribed, the terminal delivers each key as it is pressed and does not echo it, and the runtime gives the terminal back with the settings the program found when the program ends.

Keys the host can no longer read, its read of the terminal failing or answering the end of input, end the program as a stream that can no longer be written does (§8.6), with no fault and by the hangup's signal, whether the read or the hangup comes first (§11.8). A subscription the table of ports or of processes leaves no room to serve answers `Left(Other(text))` as any request does (§12.5), and so does one whose mode the terminal cannot be put in, `text` the reason. Where a full table of ports leaves no room to read a key after the subscription, the entry process faults with `Fault("the standard input could not be read: system_limit")` (§12.5).

A key the terminal sends as one character arrives as `Key` of it, a control character among them: Enter is `Key('\r')`, or `Key('\n')` where the terminal sends a line feed, Backspace `Key('\u{7f}')` or `Key('\u{8}')`, and Tab `Key('\t')`. The escape character begins a sequence: an arrow's arrives as the arrow, and one the runtime does not name as `Escape` and the characters after it. `Escape` is delivered once no escape sequence can still follow it, or once 50 milliseconds have passed with no more of a sequence, the characters after it then coming as keys. The terminal delivers a subscriber's keys through a process made with its subscription, which applies its wrap to each in turn, keeping them in order (§10). A wrap that does not finish delays that subscriber's keys and no other's.

**Paste.** While a program is subscribed, the runtime asks the terminal to bracket a paste where standard output is the terminal too; where it is not, a paste arrives as keys. Pasted text then arrives as one `Pasted`, not as the keys of its characters, and its line endings are line feeds. A paste whose end the terminal does not send ends when no more of it arrives for 200 milliseconds, what came of it being the `Pasted`, and an end that comes after it is nothing. A terminal that does not bracket a paste sends its characters as keys.

**Interrupt.** While the terminal is claimed for keys, it sends no interrupt's signal, and the character U+0003, which `C-c` sends, is delivered to every subscriber as `Interrupt`. Otherwise the terminal's interrupt sends the signal that ends the program (§8.6).

### 12.2 The host binding

The host's terms for Ernest's values at the boundary of §8.4, and the term a process ends with.

**ABI.** The runtime maps Ernest values to host terms:

- `Int` → arbitrary-precision integer.

- `Float` → IEEE double, finite (§3.1).

- `Bool` → atom `true` or `false`.

- `Char` → integer, the code point.

- `String` → binary, UTF-8.

- `Bytes` → binary.

- Nullary constructor `C` → the quoted atom of its source spelling, `'Ready'`, `'None'`.

- `Unit` → `'Unit'`, or `ok` at the top of a foreign function's return declared `Unit`, a function value's result among them (§8.4).

- Positional constructor `C(v)` → `{'C', v}`.

- Named constructor `C(f1 = v1, ..., fk = vk)` → `{'C', v1, ..., vk}` with the fields in their declared order (§3.5).

- Tuple `#(v1, ..., vn)` → `{v1, ..., vn}`.

- `List(a)` → proper list.

- `Map(k, v)` → a map from each key's term to its value's term.

- `Set(a)` → a set of Erlang's `sets` module in its version 2, a map from each element's term to `[]`.

- `Process` → the process's pid, its host identity.

- `Address(m)`, function values → opaque handles foreign code may pass back but not inspect. Foreign code but the runtime's own sends to an address that crossed into it (§8.4) with the host's send, `Address ! Term`, `Term` the message's term by this list. It calls a function value that crossed into it as the host calls a function of its arity, `Function(Term1, ..., TermN)`, each argument its term by this list, and the call returns the function's result as this list gives it.

- `Reply(a)` → `{Alias, Pid}`, the host's alias for the call and the caller's process: foreign code answers `v` by sending `{Alias, v}` to `Alias`, and a reply it makes names the process `Process.fromReply` answers.

- Foreign values → as foreign code made them; Ernest does not inspect them.

A process's end is a host term too, the `Reason` of §9.3 as the host sees it. The runtime ends a process with one of these terms; any other end is the host's (§6.9). A process that returned with no fault standing (§6.3) exits `normal`. One that faulted exits `{ern, fault, Cause, Trace}`, `Trace` its trace (§7.3, Appendix E.21) as text. One killed, by `kill` or by its owner's death (§6.9), exits `{ern, killed}`, and one ended with the program `{ern, program_end}`. A socket, a listener or an open file the program closed exits `{ern, closed}`, which is `Returned` (§6.9).

A fault a foreign process is given (§6.5, §8.4) is an exit signal whose reason is the term of a process that faulted, its `Trace` empty for a check's. A foreign process on another node than the one where the fault arose takes it as the message `{'$ern_fault', Fault}`, `Fault` a term of the runtime's own.

Same-named constructors of different types share an atom; the receiver's declared type disambiguates. Cross-node transport uses the runtime's external term format for these representations.

### 12.3 The causes the runtime raises

The causes the runtime raises at the boundary of §8.4, each a `Fault` of the process named.

A foreign function that raises faults the calling process with `Fault("foreign function m:f/n raised ...")`; a function value foreign code gives is a foreign function, `m:f/n` the host's name for it. After `raised` stand the host's class and reason (§7.4), `raised error:badarg`, the reason as the host writes it (§11.2). What the host says of the raise stands on its trace's first line (Appendix E.21) and is no part of the cause; the call's arguments are not written.

A module the host lacks when the call is made faults the call with `Fault("foreign function m:f/n: no module m on the load path")`, and a function the module does not export with `Fault("foreign function m:f/n: m exports no f/n")`, `m:f/n` the implementation the declaration names; each trace is a raise's (Appendix E.21). A cause writes a host function as the host writes it, an atom quoted where the host quotes one, `erlang:'div'/2`, as a trace does (Appendix E.21).

A module the load path holds and the host cannot load is lacked too. One whose `on_load` function fails faults the call with `Fault("foreign function m:f/n: m's on_load function failed")`, and the host's reports of the failure, where it writes any, hold its reason (§11). One whose file the host refuses as the module's code faults the call with `Fault("foreign function m:f/n: the host cannot load m.beam")`, and the host's report of the refusal holds its reason (§11).

A unit's load loads each module its foreign functions name (§12), and the host loads a module it lacks again at each call of one of its functions. So an `on_load` function that fails runs at the unit's load, with no call made, and again at each call, and the host reports each. A file the host refuses it refuses at the unit's load, at each call and as the call's cause is worded, and reports each. Wording a cause loads no module and runs no `on_load` function.

A function of the program's that foreign code calls faults as it would anywhere, and the foreign function passes the fault on as it is; a restart asked for while it runs is a restart (§6.9).

A mismatch at a check of §8.4 faults the calling process: `Fault("the return of foreign function m:f/n does not match T")`, `Fault("reply does not match T")`, and an argument foreign code gives an Ernest function with the cause §8.4 states.

A return's cause names after `T` the first part of the return that fails and the host's term there, `the return of foreign function m:f/n does not match List(#(Int, String)): element 3, field 2, is three`, the term as the host writes one in a cause (§11.2), with a `chars_limit` of 80, which ends what it cuts with `...`. The parts are named from the outside in: a list's element and a tuple's or a constructor's field by its place from 1, a map's key as `a key` and the value of one as `the value of key K`, `K` the key's term, and a set's element as `a member`. A return that fails whole names no part, `does not match Int: is ok`.

A message foreign code sends that does not match the type its address crossed at, `M`, faults the receiver on delivery (§8.4): `Fault("message does not match M")`.

Each names the declared type, an alias as its expansion (§3.12). A type name in it is written whole from the root, as a trace writes a name (§4.2), whichever module's crossing made the check, and a type variable in it is written `a`, `b` and on in the order the variables stand in the type, whatever names the declaration writes (Appendix H), and with its mark where §11.5 prints one. Each check reaches as far as §8.4 has it reach: its **What is checked** and **Type variables** say what crosses unchecked.

The causes of a terminal claimed the other way and of a standard input that is not UTF-8 or cannot be read are §12.1's, and that of a terminal a shell holds §11.2's.

### 12.4 Termination

What the end of §8.6 does beyond its rules: a signal before the runtime takes signals, and the form of a deadlock's report.

A signal that comes before the runtime can take signals, in the host's first fraction of a second, may be lost, or may end the program as the host ends it, with status 0 and a line of the host's own. At the host's interrupt, and at a termination during the end's flush (§8.6), output the system processes have not yet written may be lost. The runtime prints nothing of its own about a signal.

**A deadlock's report** (§8.6, §11.2) lists the waiting processes beneath the trace, the faulting process left out, in lines indented by four spaces as a frame of the trace is. Where the faulting process waits in a call, its trace's first line names the callee's spawn site as a listed line does, `Forgot.main:21 on Forgot.main:19`.

A line stands for each group of processes that share a spawn site, a waiting frame (Appendix E.21) and a callee's site; a group that waits in a `receive` has no callee. The line gives the group's count, its site, its frame where the stack shows one, and, where the group waits in a call (§6.6), `on` and the callee's spawn site (§6.9): `3 processes of Dinner.table:40 wait in Dinner.take:112`, `1 process of Dead.main:7 waits in Dead.work:14`, `1 process of Mutual.main:6 waits in Mutual.firstLoop:20 on Mutual.main:7`. A listener, a socket, a running program and an open file (Appendix E.17, E.18, E.23) are among the processes listed, and their stacks show no frame: `2 processes of Tcp.listen wait`.

The lines are ordered by their sites, then by their frames and then by their callees' sites, each compared by its name's code points and then by its line as a number, one without a line first, and a group without a frame or without a callee before one with it: `Dead.alpha:9` before `Dead.alpha:10`.

### 12.5 The carrier

The carrier of §8.7 as a node runs it: its configuration read, its files, its start, what it says, a reload, and a connection with its keys and its floor.

**Its configuration.** `ernest.conf` (Appendix C) holds the node's `listen`, its peers, its `services`, its `measures`, its `utilization-interval` and its `limits`. `listen` is what the node's listener binds to, an address of one interface, or `0.0.0.0` or `::` for every interface of its family, and a port, or port 0, at which the host picks one; a node without `listen` does not listen, and only dials. An IPv4-mapped address as `listen`, `[::ffff:a.b.c.d]:port`, is refused when the configuration is read and by `ern config --listen` (§11.3), as `Tcp.listen` refuses it (Appendix E.18).

A peer has a name, which is not empty and holds no control character, bidirectional control or line or paragraph separator (§2.1), a public key and a `network-address`, `host:port`, the host a name or an address, an IPv6 address in brackets; a name is resolved by the host at each dial, and not when the configuration is read. A peer listed without an address is never dialed, and is out of reach until it opens a connection itself.

A node runs over one family of addresses, IPv4 or IPv6, its listener's, or IPv4 where it has no listener. A peer whose address is an address of the other family is refused when the configuration is read, with an error that names the peer and the one case that gives the node its family: `peer "store"'s network-address "127.0.0.1:8654" is IPv4, and this node runs over IPv6, its listener's family`, and for a node with no listener `..., and this node runs over IPv4, since it has no listener`. A name's family is checked at each dial, where the host resolves it: a dial to a name that resolves only to the other family fails as a refused dial does, and the node says why on its standard error.

`measures` is an object that names which of the host's measures run on the node, `cpu`, `memory` and `disk`, each with the host's parameters under it, named by their meaning: `check-interval`, in milliseconds, and for `memory` a multiple of 60000, and `almost-full`, a fraction from 0 to 1; `cpu` takes none, and none runs where the section is absent.

`limits` is an object that names the most of the host's processes and of its ports the node holds, `processes` and `ports`, each a whole number from 1024 to 67108864. The node's limit is the least power of two at or above the number given. Where the field or the section is absent the limit is the host's own: 1048576 processes, and 65536 ports or, where the operating system lets the node open more files, the least power of two at or above that count.

The runtime's processes count among the processes. A spawn beyond the limit of processes faults as §7.4 says, and the host's own report of it is not written, the fault's line saying it (§11.2). A request of `Fs`, `Tcp`, `Os` or `Terminal` that the table leaves no room to serve, its own process or the resource's, answers `Left(Other("error:system_limit"))` (Appendix E.1), and the process that made it lives on, as at a full table of ports. A connection to a peer, dialed or accepted, that the table leaves no room to serve is closed as it opens, and the node says so (**What it says**).

A node whose table of processes has room for no process ends when it dials a peer, which an operation of its own that first reaches a peer it is not connected to does: a send, a call, a find, a spawn, a compute or a utilization (§8.7). The host's own process of the node's connections ends first, and the node runs the loss of every peer, the dial's wait among those that end (§8.7 **A loss**), its processes running on. The host then ends the node, every process with it, its line written to standard error, with status 1 (§11.8). So a process may see a loss before the end, and the node may say one (**What it says**). Its peers see a loss. A dial with room to begin and none to serve its connection is closed as above.

A socket, a listener, a program the node starts, the node's listener, each connection to a peer and the runtime's own streams hold a port. An operation that would open a port beyond the limit of ports answers the host's refusal, `Left(Other(text))` (Appendix E.1), and an `accept` that would do so closes the connection it took, which the node says of its own listener's (**What it says**). Nothing the runtime's end needs waits on a new process or port, a telling it cannot make faulting its subscriber (§8.6), so a full table leaves the program able to end. A node started without `--config-dir` holds the host's limits.

A connection the operating system's limit of open files (§12) keeps the node's listener from taking waits unaccepted. The node tries to take it again each time 7 seconds have passed, the time after which §8.7 gives up a dial that nothing answers, and says once that a connection waits. A connection waits the same way where the machine's own table of open files is full, and the line names which limit with the host's reason, `a connection waits: too many open files` or `a connection waits: file table overflow`.

A node refuses to start where `ernest.conf`:

- is not JSON;
- gives a field it does not know or one twice;
- holds a number, whole or not, too large for the host to read;
- names a peer or an entry of `services` twice;
- gives two peers one public key;
- lists its own key as a peer's;
- names under a service of `services` a peer it does not list;
- gives `utilization-interval` a value that is no whole number of at least one;
- breaks a rule of **Its configuration**.

Its key is `private-key.pem`'s. Where the directory holds no `certificate.pem` the node makes one from its key, at its start and at a reload, as `ern config` makes one (§11.3, Appendix C). One that certifies another key or names another host than that key gives is refused (**Connections**), `n/certificate.pem: certifies another key than private-key.pem; remove it, and the node makes one from its key` and `n/certificate.pem: names another host than its key gives, and a peer refuses it; remove it, and the node makes one from its key`.

A key whose mode lets any but its owner read or write it is refused, `n/private-key.pem may be read or written by others than its owner; chmod go-rw n/private-key.pem`, and so is an `ernest.conf`, or a configuration directory, whose mode lets any but its owner write it, `n/ernest.conf may be written by others than its owner; chmod go-w n/ernest.conf` and `n may be written by others than its owner; chmod go-w n`. A directory that holds no `ernest.conf` is refused, `n: no configuration directory, which --config-dir names`, and one that holds no key, `n/private-key.pem: no such file or directory`. A refusal to start names the file or the directory, and the rule.

**Its start.** A node whose carrier cannot start, its port taken among the reasons, ends once its initializers have their values and before `main` runs (§8.7), as a job that cannot start: `ern run: the node did not start: r`, `r` the host's reason, or `its listen address a:p is in use` where that is the reason, `ern shell:` for a shell's own node, and status 1 (§11.8).

A node writes its process number to `ernest.pid` in its directory at its start and holds the file locked until an instant after its process has ended, however it ends; the file is removed then, before the lock is let go. One that starts and finds the file held refuses to start, saying so, and overwrites a file no node holds, whatever number it names, making it its owner's alone to write as it takes it.

On Linux a node started with `--config-dir` needs `pidfd_open`, which Linux 5.3 and later have, and refuses to start where the operating system does not have it, making no file, `ern run: a node started with --config-dir needs pidfd_open, of Linux 5.3 and later, which this host, Linux 4.15.0-213-generic, does not have`.

It follows no link at `ernest.pid`, and one that starts and finds a link there refuses to start, `ern run: dir/ernest.pid: too many levels of symbolic links`. `ern stop` and `ern reload` refuse the file as §11.2 says. A node ends when its program ends, or by termination (§8.6), which `ern stop` sends (§11.2).

**What it says.** A node says on its standard error, one line each:

- that a peer connected;
- that a peer ended;
- that a peer was lost, and whether it fell silent or closed;
- that a peer was refused for its key, for answering the dial of another peer, for standing on another floor, or for the node's full table of processes;
- that a connection was refused for the node's full table of ports;
- that a connection waits at the limit of open files;
- that a living connection was replaced by another from the same node;
- what a reload did.

An attached shell's own node says nothing of the end or the loss of the node its session runs on (§11.2).

Each line names the peer by its name in `ernest.conf`, by its key's digest where it is not listed, and by the address its connection came from where the node refused the connection before the TLS handshake gave the key: `a connection from 10.0.0.7:53114 was refused: this node's table of processes is full`. A node refused for a name its key does not give is named by the name it gave, `a node named ghost@node.ernest was refused: its key gives another name`.

A connection's lines read `the peer store connected`, `the peer store ended`, `the peer store was lost: it fell silent`, `the peer store was lost: it closed` and `the peer store's connection was replaced by another from the same node`. A line of a connection the node did not take names no peer. Each is written as `ern run` writes a fault's line, its time first where standard error is neither a terminal nor a journal (§11.2). A node says which address and port it listens on as it starts to, `listening on 127.0.0.1:51204`, once.

A dial answered by another listed peer than the one dialed is refused by the dialing node, which says which peer answered the dial of which, `the peer c was refused: it answered the dial of the peer b`; the answering node says nothing. A spawn or a compute a peer asked for that this node did not start is said, with what the node lacked, `the peer b's spawn at $Session1.input 2:1 was not loaded: the binding $Session1.limit has no value here`, and so is a frame this node could not read or deliver (below). A node that nears a limit of the host's on the code it holds says so (§11.2). Nothing is said for a message or a call, and the host's own reports of its nodes are not written.

**A reload.** At the hangup signal, which `ern reload` sends (§11.2) and `kill -HUP` sends as well (§8.6), the node reads its configuration directory again, as its start reads it.

What a reload does to a peer added, removed or changed is §8.7's. The node says a removal at once, and serves the peer as a peer until the host has closed its connection. The host closes it at once where the connection has taken all that was sent to the peer, and otherwise at a time the host decides, which §12.6 states for a silent peer alone. The next dial of a peer whose address changed uses the new address, and of a peer whose name changed under the same key only the name a program uses changes.

A change to `measures` starts or stops the host's services it names, and one to `utilization-interval` holds from the next telling. A change to `limits` holds from the node's next start, and the node says so: `the change to limits holds from the node's next start`.

A reload that finds the node's own key, in `private-key.pem`, or its `listen` changed is refused (§8.7), `n/private-key.pem: the node's key cannot change while the node runs` and `n/ernest.conf: listen cannot change while the node runs`, and so is one that finds what the start refuses, a mode among it; the old configuration stays. The node says on its standard error that it read `ernest.conf` again and each peer added, removed or renamed, or why the reload was refused; the signal carries nothing back.

**Connections.** A connection (§8.7) runs over TLS 1.3 with a certificate on each side. A node accepts a connection from a peer whose public key its configuration lists, and no other, and only under the name that key gives it: a node's name on the carrier holds the digest of its public key, its certificate names that name's host, and a certificate that names another host than its key gives is refused. A node it dials must answer with the key of the peer dialed, under the name that key gives. A certificate's dates mean nothing to a node. A node finds a peer's address in its configuration, and nowhere else. Where both dial at once, one connection is kept.

The handshake proves that two nodes stand on one floor (§8.7) by the *cookie*, the digest of the protocol's version, the form's version (Appendix H), `ern`'s major and minor and OTP's major release, and nothing of the program's build. A patch release changes none of these, and no type of the standard library's and no foreign declaration's type, which agree by the floor (§8.7); the protocol's version moves at the release whose frames (§12.6) differ from the last release's, a minor or a major. A build of `ern` that is no release, which its version text marks, stands on the floor of its own code's digest.

The cookie stands on the node's command line, is no secret and grants nothing.

### 12.6 The frames

The frames of §8.7's *What passes*, the runtime's own between nodes, and what the host carries for it.

**What passes.** Seventeen frames are the runtime's own:

- a message to an adapted address, which goes to the node that made it (§6.5);
- a spawn on a peer, and its answer;
- a compute on a peer;
- a find;
- a utilization, and a node's telling of its own (Appendix E.27);
- that a call waits, and that it is over;
- a `kill` of a process of another node, which that node's runtime carries out as its own `kill` on a process it started and otherwise drops (§6.9);
- that a node ends;
- a restart of a process that a process of a peer monitors or calls, and that its watchers there have been told (§8.7);
- the exchange's four, the request for a reach, the reach, the lacks and a code frame (§12.7).

A monitor and its `Down`, the answer to a call, to a find, to a compute, to a utilization or to a node's end, a sign of life, and the proof that two nodes stand on one floor are the host's.

A frame a node cannot read is faulty, and the node ends the connection. A frame whose sender is no process of a peer belongs to no connection, and is dropped, which the node says.

A message between nodes costs what the host's send costs (§10).

Any traffic is a sign of life, and a tick is sent where nothing else was for 15 seconds; a peer from which nothing came in four such intervals is found silent; a silence is found between 45 and 75 seconds after the last traffic, as the host states it; a peer that closes is found at once. The loss is run once the host has closed the connection (§8.7). Where more was sent to a silent peer than its connection took, the host closes it later than it finds the silence, by a time the host decides.

**A node's end.** A node that ends tells its peers as §8.7 says, one peer after another, each by a frame of its own, which the peer says as an end and not a loss, and waits for each peer's answer before it tells the next; a peer lost while another is waited for has ended with its loss, and is not asked.

**A restart's frames.** The restarting process asks each node it tells (§8.7) with a frame that carries a host's alias of its own, which takes one answer and is let go when the wait ends; the node answers that its watchers have been told with a frame that names the alias. The ask goes as a message does (§8.7). The answer goes over the connection that stands and opens none, a loss having ended the wait.

**A call.** A `Reply` crosses as the host's alias and its caller's process, the alias taking one answer and dropping any other (§6.6, §8.7).

**A spawn's frame** carries `f`'s identity, the values it captured (§3.11) in the order its body first names them, a reply among them crossing as it crosses in a message, the spawn's site (§6.9) and `ms`; for `restarting(limit, g)` it names `restarting`, `limit` and `g`'s identity and captures. A compute's frame carries the same with the compute's site (§8.7), and the peer answers `f`'s value through the host's alias, as a call is answered. A utilization's frame asks how busy the peer is, and the peer answers through the host's alias, as a find is answered, the `Float` it tells, the run queue's measure (§12.8), read from the host's counters with no scan, or what `Peer.setUtilization` set.

A large value crosses in pieces, and other senders' messages pass between them.

### 12.7 The exchange

How the definitions a spawn or a compute needs cross to a peer that lacks them (§8.7, Appendix H).

**The exchange.** A spawn's frame, or a compute's, names its function by its identity. A peer that holds the identity starts the process without an exchange, as §8.7 says. One that lacks it asks the spawner's node for the function's reach. The node answers with the identities the function references, transitively, code and types, and the foreign functions it reaches, each by its name with the host's module and function its declaration names and the line it is declared at.

The peer answers with the identities it lacks, among them a definition it holds in no unit that exports its function (§11.1), or with `NotLoaded(text)` (§8.7) where it lacks the module a foreign declaration names, or the function in it, or a binding of the reach has no value there. The node then sends each lacking definition as a *code frame*, dependencies first, which carries the definition's canonical form (Appendix H) with the definition's name where the form does not hold it and the lines of its source, and never compiled code.

The peer waits for the reach and its code frames until the furthest of the deadlines of the frames that wait on them, each frame's `ms` counted from the frame's coming. When that passes it drops the exchange and those frames, says that the spawn or the compute was not loaded, its time run out before the function's reach and code arrived, and answers nothing.

A mutually recursive group crosses whole in one code frame (Appendix H). A lambda or a local function crosses as the definition that encloses it, a function or a top-level binding, whose form is one, with every identity that definition references; a binding that crosses so is never evaluated there, its value being the node's (§8.5).

A code frame carries beside its form the host's module and function of each foreign declaration its definition calls, and the line each is written at, which the peer calls as it calls the reach's (§8.4). What the definition names, in the spawned function's reach and beyond it, is linked on the peer:

- a binding the peer holds to the unit that holds it, the latest loaded of those with its value, or of all of them where none has;
- a binding the peer holds in no unit, and a foreign function whose module, or the function in it, it lacks, to a fault that names each.

A foreign type the definition names is linked by its qualified name (Appendix H) as a foreign type, declared on the peer or not, and no value of it is looked into there (§8.4).

A foreign function spawned or computed by its name (§3.11), which has no hash (Appendix H), crosses as its declaration where the peer lacks it, its name, its type and the host's module and function, in the reach and in no code frame; the peer calls the host's function through the check of §8.4, as the declaring module does.

The peer verifies each form against its hash as it arrives and holds it apart until the reach is complete; then it compiles the reach, loads it whole and starts the process: nothing of the reach runs before all of it is loaded. A form whose hash is not the one named is a faulty frame, and the connection ends. A reach the spawner's node no longer holds when the peer asks for it fails the spawn with `Other(text)`, as one the peer cannot compile or load does (§8.7), `text` saying so.

The exchange runs within the spawn's time, as the dial does, and two spawns that wait on one identity share one exchange; a frame of an exchange that has ended is dropped.

### 12.8 The utilization measure

How a node measures how busy it is, which `Peer.utilization` answers and a telling carries (Appendix E.27).

The measure is on one scale: 1.0 is every scheduler busy, below it room, above it work waiting. It is the processes running or ready to run, the measuring process left out, over the number of schedulers, which the host counts with no window and no wait.

### 12.9 The processes that pay

Which process pays a cost of §10, where its bullet cites this section.

**A wait.** A load's wait (Appendix E.28), the return of a process's outermost `restarting` function and the return of a process's function, which meets a fault that stands in its mailbox (§6.3), read the messages that wait in the process's mailbox as they begin. A call's wait and a sleep's (Appendix E.15) read none of them but a restart asked for (§6.9). The waits of `Test.reaches` and `Test.ends` read none of them either, but for a restart asked for (Appendix E.24).

**A `kill`.** A `kill` is a message to a process of the runtime's own, there from the run's start, which reads the killed process's call (§6.6) before it ends it.

**A wrap.** The process of a delivery through a wrap applies the wrap (§6.9).

**An adapted address.** A message to an adapted address from another node than the one that made it is, on that node, a message to the process kept for the address and the sender's node (§6.5), and one back from it.

**A check.** The process of a check of what foreign code sends to an address is §8.4's. Where the node of the check's target is out of reach, its second process asks the host, is told of each connection that opens or closes, and tells the check's process of that node's.

**A fault.** A fault's process writes the text of its trace, and a process of the runtime's the line of its report (§11.2).

## Appendix C. Configuration

`ernest.conf`, as `ern config` creates it and then given a peer, by an edit or by `ern config --peer-dir` (§11.3), and a service, by an edit:

```json
{
  "listen": "0.0.0.0:8654",
  "peers": [
    {
      "name": "store",
      "network-address": "store.example:8654",
      "public-key": "<PEM public key>"
    }
  ],
  "services": { "counter": ["store"] }
}
```

`listen` is what this node's listener binds to, and is left out on a node that only dials; a peer's `network-address` is left out where the peer is never dialed (§12.5). `services` is §8.7's.

`measures`, absent here, is the library `Utilization`'s (Appendix G.4) and names the host's measures that run on the node, `cpu`, `memory` and `disk`, each with the host's parameters under it by their meaning, `check-interval`, `almost-full` (§12.5): `"measures": {"cpu": {}, "memory": {"check-interval": 60000, "almost-full": 0.8}, "disk": {"check-interval": 1800000, "almost-full": 0.9}}`. `utilization-interval`, absent here, is the milliseconds between a node's tellings of how busy it is to its peers (Appendix E.27), 5000 where it is left out: `"utilization-interval": 2000`. `limits`, absent here, names the most processes and ports the node holds, the host's own where it is left out (§12.5): `"limits": {"processes": 65536, "ports": 4096}`.

The private key is in the same directory, `private-key.pem`, readable only by its owner, beside the certificate the node signs itself, `certificate.pem`, whose name is a constant and whose validity runs from 1970 to the end of 9999.

## Appendix H. The Canonical Form

A definition's canonical form (§8.7, §11.1) is a term of the host's, and its hash is the SHA-256 of the bytes `term_to_binary(Term, [deterministic, {minor_version, 2}])` gives it: the host's external term format, as the major release of OTP the floor names documents it (§8.7). The term holds no map. This appendix states the term node by node.

Two definitions whose forms are one term have one hash, and §11.2 and §12.7 say which unit a reference by hash reaches. A top-level function's qualified name is in its form. A binding's name is not: two bindings of one form are two bindings, each referenced by its name with the hash (**References**). A form crosses in a code frame (§12.7), the lines of its source and a binding's name beside it, and the node it arrives at hashes it so and compiles it from the form.

**The version.** The form's version is 4, and is part of the floor (§8.7). It moves with the release in which what a definition hashes to changed, by this appendix, by the checker or by the elaboration the form records, the supplies of §4.9 among it.

**What is hashed.** A definition is a function, a top-level binding or a type of a module; a `foreign fn`, a `foreign type` and a type alias are no definitions and have no hash. A module's definitions fall into the strongly connected components of the graph whose edges are their references to one another by hash (**References**). A definition in a component of its own is hashed as `{ernest_form, 4, Form}`. A component of two or more definitions, a mutually recursive group, is hashed as `{ernest_form, 4, {group, Forms}}`, its members' forms in source order; the hash of the member at position `p`, counted from 1, is the SHA-256 of `{ernest_member, 4, GroupHash, p}`, written as above.

A lambda's or a local function's identity is the pair `{Hash, Position}` of its enclosing definition's hash and its position among the definition's lambdas and local functions, counted from 1 in the order the walk meets them.

**A type's hash.** A type written whole, the message type a service carries (§8.7) or the type an address crossed at (§8.4), is hashed as `{ernest_type, 4, Type}`, written as above, `Type` as **Types** writes it, each type in it by its reference (**References**). Every type variable in it is `{variable, 1}`. So `Counter.Msg`'s hash is built from its declaration's, and `Optional(Counter.Msg)`'s from that and `Optional`'s name.

**Definitions.**

```
{function, QualifiedName, Scheme, Params, Expr}
{function, Scheme, Params, Expr}
{binding, Scheme, Expr}
{type, QualifiedName, Arity, Derives, Compare, Constructors}
```

A top-level function holds its qualified name (**References**), its scheme, its parameters and its body, and a local function the last three. A binding holds its scheme and its initializer.

A type holds:

- its qualified name (**References**);
- the number of its parameters;
- `true` where it derives `compare` and `false` otherwise;
- the reference of the `compare` its module declares for it, written or derived, `none` where it has none;
- its constructors in declared order, each `{Name, none}`, `{Name, {positional, Type}}` or `{Name, {named, [{Field, Type}]}}`, its fields in declared order, and the empty list for a type with no constructor.

Its parameters are the variables 1 to its arity, in order. An abstract type's hash covers its constructors as any type's does. A type's hash covers its `compare` (§3.10) and no other member. A type and a `compare` its module declares in Ernest reference each other, and so are one group (**What is hashed**); a foreign `compare` is referenced by its name and scheme (**References**).

A derived `compare` (§3.5) is hashed as a written one, the function the checker makes of it: `compare(left, right)` of the type to `Ordering`, its requirement the members its fields' comparisons reach (§4.9), in the order of the type's parameters, and a parameter's several members in the order of their names' code points, its body a `match` on the tuple of the two.

For each constructor in declared order the body holds a clause for two values of it, which compares their fields in order, each through the prelude's `compare` (§3.10) at the field's type, the prelude's where the module declares a `compare` of its own too, its supply that type's `compare` (**Supplies**). Every comparison but the last is a `match` whose `Equal` clause is the comparisons after it and whose other clause is the order found, the last standing alone, and `Equal` where there is no field. After each constructor's clause but the last's stand a clause that makes a value of it less than one of any later constructor and one that makes it greater.

Whether a declaration is exported, whether a type is abstract, and whether it derives `equality`, is not in its form; the view a `show` has of an abstract type is in the form of the function that shows it (**Supplies**).

A `Scheme` is `{scheme, Quantified, Type, Requirement}`: `Quantified` lists each quantified variable as `{Number, Restrictions}`, its restrictions a sorted list of `equality` and `process_only` (§3.9); `Requirement` lists `{Number, Member}` in the order the requirement names them (§4.9). A parameter is its pattern.

**References.**

```
{local, Number}
{hash, Hash}
{binding, QualifiedName, Hash}
{in_group, Position}
{named, QualifiedName}
{foreign, QualifiedName, Scheme}
```

A local is its number. A function or a type of a program is its hash, a binary of 32 bytes; a top-level binding is its qualified name with its hash; a member of the definition's own group, itself among them, is its position.

Whatever the standard library or the prelude declares, a definition or a foreign declaration, a built-in type, and a foreign type are their qualified names, wherever they are referenced, the library's own modules among them. A foreign function a program declares is its qualified name with its scheme, numbered on its own.

A qualified name a shell session declares, a type's, a function's, a binding's or a foreign function's, is under its session's namespace whatever input declares it, which carries the session's number on its node, `$Session3` (§11.2). In the form the namespace's atom carries the node's public key after the number, `$Session3@` and the base64 of the key's PEM (§12.5), where the node has one (§8.3); a printed name leaves the key out. A member that an operator, a negation or a supply resolves to is the function that declares it (§4.8). A qualified name is a list of atoms, and a name, a field, a member and an operator an atom. A member's qualified name is its module's namespace and its name as the unit lists it (§11.1): `['Net', 'Http', 'Request.compare']` for the `compare` that `net/http.ern` declares for `Request`, and `['Int', 'Int.+']`.

**Types.**

```
{variable, Number}
{applied, Reference, Types}
{tuple, Types}
{arrow, Types, Effect, Type}
```

A type applied to its arguments names the type's reference, `{applied, {named, ['Int']}, []}` for `Int`. An arrow's `Effect` is `none` or a type.

**The walk.** The walk visits a term's parts in the order the term lists them, depth first. Locals are numbered from 1 in each definition in the order the walk binds them, as parameters, in patterns and as local functions. A block binds its local functions' names, in the order they are declared, as the walk enters it, and then walks its statements. A use of a local is the number of the binding in scope. A pattern's alternatives bind the numbers its first alternative gave. A size in a bitstring pattern names the locals in scope where the pattern begins and those its bitstring's earlier segments bind.

Type variables are numbered from 1 in each definition in the order the walk first meets them. The walk begins at the definition's scheme, which lists its quantified variables in the order they first stand in its type. A foreign function's scheme, in a reference, is numbered by itself.

**Expressions.**

```
{literal, Kind, Value}
{var, Reference, Supplies}
{var, Reference, Supplies, Type}
{construct, Constructor, Arguments}
{tuple, Exprs}
{list, Exprs}
{bitstring, Segments}
{block, Statements}
{call, Expr, Exprs}
{piped_call, Expr, Exprs}
{select, Expr, Reference, Field}
{not, Expr}
{negate, Expr, Operation}
{operator, Operator, Expr, Expr, Operation}
{lambda, Params, Type, Expr}
{if, Expr, Expr, Expr}
{match, Expr, Clauses}
{receive, Clauses, After}
```

A literal's `Kind` is `int`, `float`, `char`, `string` or `bool`, and its `Value` the host's integer, the host's float, the character's code point, the string's UTF-8 as a binary, or `true` or `false`.

A lambda holds its parameters, the type the checker gave it, an arrow, and its body. That type is the lambda's own, before §3.9 gives its expression a fresh effect variable: `spawn(fn() : Unit = Unit)` holds `() -> Unit`, and `spawn(fn() = Unit)` holds `() -> Unit receiving Never` (§6.2).

A use of `Address.call` or `Address.callForever` holds the type of the answer, against which the reply is checked (§6.6). Every other name is `{var, Reference, Supplies}`, its supplies those of its declaration's requirement and of `Io.show`, `Foreign.term` and `Peer.service`.

A `Constructor` is `{constructor, Reference, Position}`, its type's reference and its position among the type's constructors, counted from 1. A construction's `Arguments` are `none`, `{positional, Expr}` or `{named, Base, [{field, Field, Expr}]}`, the fields in the order written and `Base` `none` or the expression after `..`. A constructor of one positional field named alone, a function value (§5.6), is `{construct, Constructor, none}`. A fill (§5.6) lists the fields written, in their order, then those the namespace fills, in declared order, each the `{var, ...}` of the namespace's binding.

An update through a path (§5.6) is the block the checker makes of it: a `{bind, Type, Expr, {local, N}}` of the base, then one of each field's expression in the order written, then the construction, its base the base's local, a field given plainly its local, and a field reached through a path the inner update whose base is that field selected from the base's local.

An interpolation (§2.5) is the `<>` chain the checker makes of it, joined left to right: each run of its text before, between or after its holes a string literal where it is not empty, and each hole its value, or the call of its type's `toString` on it.

A `Segment` is `{segment, Kind, Size, Unit, Endian, Sign, Value}`, §5.11's specifiers with their defaults. `Kind` is `int`, `float`, `bytes`, `utf8`, `utf16` or `utf32`, and `int` where none is written. `Size` is `{const, Count}` for a size written as an integer literal, `{expr, Expr}` for any other size written, and where none is written `{const, 8}` in an `int` segment, `{const, 64}` in a `float` one and `none` in any other. `Unit` is 8 for `bytes` and 1 otherwise. `Endian` is `big` or `little`, and `Sign` is `signed` or `unsigned`; one not written is `big` or `unsigned`, in a segment whose kind takes none too.

A pipe whose callee is not a name, a constructor or a lambda is `{piped_call, ...}` (§5.1); every other call is `{call, ...}`, whose callee is the right-hand side's head and whose arguments are the piped value and then the right-hand side's own (§5.7): `x |> (fn(a, b) = a + b)(y)` is the lambda called with `x` and `y`. A selection holds the reference of the type its field is selected from. An `Operation` is the supply of the member an operator or a negation resolves to; `{runtime, Type}` for an arithmetic operator, `<>`, an ordering and a negation that the runtime applies itself, at its operand's type, which it holds; and `runtime` for `==`, `!=`, `&&`, `||` and `::`.

A statement is an expression, a function, `{bind, Type, Expr, Pattern}` for `let p = e`, or `{unwrap, Reference, Type, Expr, Pattern}` for `let p <- e`, its reference `Either`'s or `Optional`'s. A `let`'s `Type` is the type the checker gave `e`, and a `<-`'s the type of what it unwraps to. A clause is `{clause, Pattern, Guard, Expr}`, its guard `none` or an expression, and `After` is `none` or `{after, Expr, Expr}`.

In every type the form holds that the checker gave a node, a lambda's, the answer's that a use of `Address.call` or `Address.callForever` holds, the operand's of a `{runtime, Type}`, a `let`'s and a `<-`'s, an effect variable that no scheme of the definition or of its local `fn`s quantifies, and that stands in no value position of the type, is written `none`.

**Patterns.**

```
wildcard
{local, Number}
{literal, Kind, Value}
{construct, Constructor, Arguments}
{tuple, Patterns}
{list, Patterns}
{cons, Pattern, Pattern}
{as, Pattern, {local, Number}}
{alternatives, Patterns}
{bitstring, Segments}
```

A pattern's `Arguments` are `none`, `{positional, Pattern}` or `{fields, Patterns}`, a named constructor's fields in declared order, `wildcard` where the pattern leaves one out. A segment's `Value` is a pattern. A literal pattern is `{literal, Kind, Value}` as an expression's literal is, and one written with `-` holds the negative number, `{literal, int, -1}`, but for `-0` and `-0.0`, which hold `0` and `0.0`.

**Supplies.**

```
{known, Reference, Supplies}
{tuple, Supplies}
{required, Type, Member}
{shown, Type, Abstract}
{shown, Type}
{service, Type}
```

A known type's member is the reference of the function that declares it, with its own requirement supplied. A tuple's `compare` is its components' compares in order, each a supply, and so is the operation of `<` on a tuple. A member of the requirement in force is its type variable and its name.

`show` at a type known whole is that type with the view the site has of it, the representation inside an abstract type's module and `<abstract>` outside it (Appendix E.1). `Abstract` lists the references of the abstract types of other modules the printer meets, once each in the order it meets them, reading a tuple's elements, a list's, a set's or a map's and a declared type's fields, and not inside one of them, an address, a reply, a function or a foreign type. The type `Foreign.term` gives its value at is that type alone, and a service's message type is that type, from which its hash follows (§8.7).

**What is left out.** Spans, layout, comments and doc blocks; the names of locals and of annotation variables; the annotations; a `needs` clause, which the scheme's `Requirement` lists; the namespace a name was written with; a node's inferred type, but where this appendix places one; the order a pattern writes a constructor's fields in; and an alias, each type the form holds being its expansion (§3.12).
