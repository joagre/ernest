# Ernest Report: The Runtime

For Ernest 0.16.0.

This file holds the report's §10, §12 and Appendices C and H. §0 to §9 and Appendices A, B and F are in [`language.md`](language.md), and Appendices D, E and G in [`library.md`](library.md). §11 and Appendix I are in [`toolchain.md`](toolchain.md), but for §11.2's parts from **The shell** to **Signatures**, **Startup and history** and **The attached shell**, which are in [`shell.md`](shell.md). The five files are one report. It is normative, but Appendix G is informative apart from its list of libraries, and where a gloss of Appendix F and the section it names differ, the section holds. Where the prose and Appendix A differ, Appendix A holds; where Appendix A is ambiguous, §0 decides.

**Contents**
<!-- contents -->
- [10. Runtime Requirements](#10-runtime-requirements)
- [12. The Runtime](#12-the-runtime)
- [Appendix C. Configuration](#appendix-c-configuration)
- [Appendix H. The Canonical Form](#appendix-h-the-canonical-form)
<!-- /contents -->

## 10. Runtime Requirements

- Tail calls take constant stack space. A function's body is in tail position. Where an expression is in tail position, so are both branches of an `if`, the body of each `match`, `receive`, and `after` clause, the last expression of a block, the right operand of `&&` and `||`, and the call a pipe makes.
- Processes are scheduled preemptively, and a process cannot prevent others from running, except while it runs a foreign function's native code (§12).
- Processes share no memory, except what foreign functions share (§4.7); a message is a copy or immutable.
- Mailboxes are unbounded; a program is responsible for its own backpressure.
- A value no process reaches any longer is reclaimed by its process's collections, which the host runs as the process allocates, in two generations: a collection frees what it finds unreached among the values made since the last one, and a full collection frees what survived one. The host runs a full collection when the old generation must grow, when the binaries the process refers to outside its heap pass a bound the host keeps, or after a count of collections since the last full one.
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

## 12. The Runtime

What the runtime does behind the rules of §7 to §9, which a program relies on through those sections alone and a toolchain promises whole: its system processes, the host's terms for Ernest's values, the causes it raises at its boundaries, how it ends a program, the carrier between nodes with its frames, its exchange and its measure of a node's load, and which process pays a cost of §10. §10 states what every runtime must give, and this chapter how this one gives it; the keys and the causes of §12.1 and the causes of §12.3, which a program matches, bind a toolchain as §10 does. What §8.7 names of the runtime's own is placed for a peer without waiting; a restart and a node's end wait for a peer's answer, as §8.7 says.

The runtime runs one scheduler, and one scheduler for the host's long native calls, for each processor its program may run on as it starts: the processors online, within those the operating system lets it use. A processor brought online later is used from the next start.

A foreign function's implementation may be native code, which the host loads from a shared library. Native code runs on its caller's scheduler until it returns, unless its shared library marks the function as a long native call. While it runs on its caller's scheduler, other processes, their alarms and the program's end (§8.6) may wait for it. A process killed while its native code runs (§6.9) ends when that code returns. A long native call holds its scheduler until it returns, whether its process was killed or not. Where every scheduler for long native calls is held, the next long native call waits for one to come free.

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

A process's end is a host term too, the `Reason` of §9.3 as the host sees it. The runtime ends a process with one of these terms; any other end is the host's (§6.9). A process that returned with no fault standing (§6.3) exits `normal`. One that faulted exits `{ern, fault, Cause, Trace}`, `Trace` its trace (§7.3, Appendix E.21) as text. One killed, by `kill` or by its owner's death (§6.9), exits `{ern, killed}`, and one ended with the program `{ern, program_end}`. A socket, a listener or an open file the program closed exits `{ern, closed}`, which is `Returned` (§6.9), and so does a process of the program's that `Fs.close` ended through an adapted address (Appendix E.17).

A fault a foreign process is given (§6.5, §8.4) is an exit signal whose reason is the term of a process that faulted, its `Trace` empty for a check's. A foreign process on another node than the one where the fault arose takes it as the message `{'$ern_fault', Fault}`, `Fault` a term of the runtime's own.

Same-named constructors of different types share an atom; the receiver's declared type disambiguates. Cross-node transport uses the runtime's external term format for these representations.

### 12.3 The causes the runtime raises

The causes the runtime raises at the boundary of §8.4, each a `Fault` of the process named.

A foreign function that raises faults the calling process with `Fault("foreign function m:f/n raised ...")`; a function value foreign code gives is a foreign function, `m:f/n` the host's name for it. After `raised` stand the host's class and reason (§7.4), `raised error:badarg`, the reason as the host writes it (§11.2). What the host says of the raise stands on its trace's first line (Appendix E.21) and is no part of the cause; the call's arguments are not written.

A module the host lacks when the call is made faults the call with `Fault("foreign function m:f/n: no module m on the load path")`, and a function the module does not export with `Fault("foreign function m:f/n: m exports no f/n")`, `m:f/n` the implementation the declaration names; each trace is a raise's (Appendix E.21). A cause writes a host function as the host writes it, an atom quoted where the host quotes one, `erlang:'div'/2`, as a trace does (Appendix E.21).

A module the load path holds and the host cannot load is lacked too. One whose `on_load` function fails faults the call with `Fault("foreign function m:f/n: m's on_load function failed")`, and the host's warning of the failure, where it gives one, holds its reason (§11). One whose file the host refuses as the module's code faults the call with `Fault("foreign function m:f/n: the host cannot load m.beam")`, and the host's report of the refusal holds its reason (§11).

A unit's load loads each module its foreign functions name (§12), and the host loads a module it lacks again at each call of one of its functions. So an `on_load` function that fails runs at the unit's load, with no call made, and again at each call, and the host warns of each. A file the host refuses it refuses at the unit's load, at each call and as the call's cause is worded, and reports each. Wording a cause loads no module and runs no `on_load` function.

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

A dial answered by another listed peer than the one dialed is refused by the dialing node, which says which peer answered the dial of which, `the peer c was refused: it answered the dial of the peer b`; the answering node says nothing. A dial from another floor is refused by the node dialed, which alone says so. A spawn or a compute a peer asked for that this node did not start is said, with what the node lacked, `the peer b's spawn at $Session1.input 2:1 was not loaded: the binding $Session1.limit has no value here`, and so is a frame this node could not read or deliver (below). A node that nears a limit of the host's on the code it holds says so (§11.2). Nothing is said for a message or a call, and the host's own reports of its nodes are not written.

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

**A spawn's frame** carries `f`'s identity, the values it captured (§3.11) in the order its body first names them, a reply among them crossing as it crosses in a message, the spawn's site (§6.9) and `ms`; for `restarting(limit, g)` it names `restarting`, `limit` and `g`'s identity and captures. A compute's frame carries the same with the compute's site (§8.7), and the peer answers `f`'s value through the host's alias, as a call is answered. A utilization's frame asks how busy the peer is, and the peer answers through the host's alias, as a find is answered, the `Float` it tells, the run queue's measure (§12.8), read from the host's counters with no scan, or what `Peer.setUtilization` set. Where the peer tells, the answer carries the interval of its tellings, as a telling does (Appendix E.27).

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

**The version.** The form's version is 5, and is part of the floor (§8.7). It moves with the release in which what a definition hashes to changed, by this appendix, by the checker or by the elaboration the form records, the supplies of §4.9 among it.

**What is hashed.** A definition is a function, a top-level binding or a type of a module; a `foreign fn`, a `foreign type` and a type alias are no definitions and have no hash. A module's definitions fall into the strongly connected components of the graph whose edges are their references to one another by hash (**References**). A definition in a component of its own is hashed as `{ernest_form, 5, Form}`. A component of two or more definitions, a mutually recursive group, is hashed as `{ernest_form, 5, {group, Forms}}`, its members' forms in source order; the hash of the member at position `p`, counted from 1, is the SHA-256 of `{ernest_member, 5, GroupHash, p}`, written as above.

A lambda's or a local function's identity is the pair `{Hash, Position}` of its enclosing definition's hash and its position among the definition's lambdas and local functions, counted from 1 in the order the walk meets them.

**A type's hash.** A type written whole, the message type a service carries (§8.7) or the type an address crossed at (§8.4), is hashed as `{ernest_type, 5, Type}`, written as above, `Type` as **Types** writes it, each type in it by its reference (**References**). Every type variable in it is `{variable, 1}`. So `Counter.Msg`'s hash is built from its declaration's, and `Option(Counter.Msg)`'s from that and `Option`'s name.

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

A statement is an expression, a function, `{bind, Type, Expr, Pattern}` for `let p = e`, or `{unwrap, Reference, Type, Expr, Pattern}` for `let p <- e`, its reference `Either`'s or `Option`'s. A `let`'s `Type` is the type the checker gave `e`, and a `<-`'s the type of what it unwraps to. A clause is `{clause, Pattern, Guard, Expr}`, its guard `none` or an expression, and `After` is `none` or `{after, Expr, Expr}`.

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

`show` at a type known whole is that type with the view the site has of it, the representation inside an abstract type's module and `<abstract>` outside it (Appendix E.1). `Abstract` lists the references of the abstract types of other modules the printer meets, once each in the order it meets them, reading a tuple's elements, a list's, a set's or a map's and a declared type's fields, and not inside one of them, an address, a reply, a function or a foreign type. `{shown, Type}` is `Foreign.term`'s supply, with no `Abstract`, `Type` the type it gives its value at, and `{service, Type}` a service's, `Type` its message type, from which its hash follows (§8.7).

**What is left out.** Spans, layout, comments and doc blocks; the names of locals and of annotation variables; the annotations; a `needs` clause, which the scheme's `Requirement` lists; the namespace a name was written with; a node's inferred type, but where this appendix places one; the order a pattern writes a constructor's fields in; and an alias, each type the form holds being its expansion (§3.12).
