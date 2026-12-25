# The Ernest Runtime: Design

Status: the runtime's design note, which changes when the runtime does. It is not a proposal, and not authoritative. The report states what a program is promised, in §6 to §9 and Appendix E. It states what every runtime must give, and how this one gives it, in §10 and §12. This note states the shape the runtime keeps those promises by, as it stands.

A line here is a shape a reader must know to change the runtime without breaking a promise. It is never what one function does, which is the code's. The module map is [`architecture.md`](../architecture.md)'s, and the reasons are the log's, named at each line. Where the code and this note differ, the code is what is built and this note is corrected.

## The rule

What the runtime adds to an operation of the host costs a fraction of it, and on a call that answers at once its bookkeeping writes nothing (CLAUDE.md's *What the user wants of Ernest*, §10). That bookkeeping follows one rule: no operation writes a shared row for the look's sake. What the deadlock look needs of a process, the process marks in its own state, and the look reads it when the program seems idle. A shared row exists only where a process other than its owner must read it, and each such row names that reader below. The log's *The Sitting on §8.6's Bookkeeping* argues the rule.

## What an operation may cost

§10 holds what the runtime or the compiled code adds to an operation of the host to a fraction of it, growing with nothing but the operation's own input. The exceptions, a load's wait, a restart's and the return of a process's outermost `restarting` function among them, are of the growth alone: what those three cost with nothing waiting is held to the fraction. A call's wait and a sleep's read none of the messages waiting, by the host's marked receive (*A call, a restart, a kill*). The rule reaches the processes the runtime makes for a program, a system process, a socket, a listener, a running program and an open file. It does not reach a library or the shell, which are Ernest and are read against the same work in Erlang, a library by E.0 rule 1.

A row of the bench at a multiple of the host's is by design only where a bullet of §10 or the operation's section states what it pays. What such a row pays for is one of these:

- a message to the runtime and its answer, at a spawn, a monitor and an open;
- a message at a process's end;
- a process for a delivery through a wrap;
- a message to a process that holds what the operation needs;
- a fault's texts;
- the check of a foreign function's return and of a callback's arguments.

Any other row at a multiple is a defect. The log's *The Cost's Rules Read* argues the readings, and *The Cost's Rows Read* holds each row's verdict and the rate at which a program feels it.

A ratio is read against what the host's side does. Where the host's side does less, answers at once, returns a literal or reports nothing, the ratio says nothing. The time added is then set against how often a program pays it: a fault's 22 µs at 1,000 faults a second is 2 to 3 percent of a core.

## The host's settings

Where the host offers a setting, Ernest takes the host's default. It sets another only where the default's outcome is silent to the program, or holds what no program can release. The report states the value set, and no program chooses it (the log's *The Host and the Toolchain in §0*). The runtime sets these:

- A listener's backlog is the largest the host keeps, 65535. Under the host's 5, a connection is reset with no word to the program (E.18; the log's *A Listener's Backlog*).
- A listener's port is taken while an earlier listener's connections still close, by the host's `SO_REUSEADDR`. A listener takes its address's family alone, by the host's `IPV6_V6ONLY` (E.18).
- One piece is taken from the kernel for each read, as many pieces as its line needs for a line read, and nothing without a read. Over TLS, `ssl`'s `internal_active_n` sets this (E.18; the log's *What One Read Answers*, *A Socket Reads Lines*).
- The host's process of a connection over TLS hibernates after a millisecond's wait. Idle, it holds 2 MiB otherwise (E.18; the log's *Nothing at the Wait*).
- A connection over TLS runs over a transport of the runtime's own, `ern_tls_transport`, given by `ssl`'s `cb_info`. It is `gen_tcp`, but that its shutdown of both ways and its close first drop what has arrived unread. Under it the host's close waits for no answer of the far end's. Over `gen_tcp` that close waits for the answer up to 5 seconds and, after a fatal alert of the host's own, up to the host's `alert_timeout`, 5 seconds unset. That wait would hold a close and a kill of a socket whose handshake had failed (E.18; the log's *The Transport Module and What Has Arrived*, *The Host's Wait After Its Alert Goes*).
- The host keeps 64 frames of a stack, where its default is eight (§10, E.21, E.28).

The launcher's flags, the schedulers among them, are [`install.md`](install.md)'s *The launcher*, and the carrier's flags and its sockets' linger are [`nodes.md`](nodes.md)'s.

## The process model

A program's processes are the host's, spawned by the runtime, which keeps a row for each (§6.9, §8.5). The reaper, one process, monitors every process the program spawns and every resource a system module opens, delivers each `Down` through a process of its own, and makes the deadlock look (§8.6). It watches its launch's runner and ends with it, its killer with it (the log's *A Reaper That Outlives Its Runner*).

The system processes are stdout, stderr, stdin, the clock, the file system, the terminal, TCP and the host (§8.2). They are foreign processes the runtime starts at a launch and stops at its end, and each counts what it holds that can still deliver. The standard streams stop in order, after what was sent them, so that a line of the toolchain's own that a stream did not take is written by its sayer.

The entry process runs the initializers in dependency order and then `main` (§8.5). A launch is one run of the runner. It is tagged by a reference that the runner's messages and the adapted addresses carry (§6.5, §11.2). The log's *The Numbers Across Machines* and *The Rows That Grew* measure what a spawn, a monitor and a restart cost.

A listener and a socket are processes TCP's process starts. Each holds the host's socket, `gen_tcp`'s or, over TLS, `ssl`'s, whose functions the code calls alike. A socket's writes are made by its writer, a process of the socket's own. A socket that `accept` or `acceptForever` answers on a listener over TLS shakes hands in its writer, before the first write the writer takes, while the socket's process answers the rest.

Once the writer has answered a write and finds no other in its mailbox, it is collected before it waits. The socket then references none of the bytes of the writes it has answered (E.18; the log's *A Socket's End, Built*). A write that answered `Left(Timeout)` waits in the writer's mailbox, and is dropped unsent with the writer at the socket's end. `Process.status` counts the writer's memory and the binaries its heap references, not those of a write that waits (E.18, E.21).

A socket's process holds the bytes no read has taken and the reads that wait, oldest first. Bytes that arrive join the held bytes, and the oldest read is answered while they answer it. A read takes all the held bytes. A line read takes those through the first line feed among its first `limit`, or `limit` bytes where no line feed is among them. A read behind one that waits waits too, so reads are answered in the order they came. The host is asked for a piece only while the oldest read waits on an open connection.

The process keeps how many of the first held bytes are known to hold no line feed, so no byte is searched twice, however many line reads time out over one line. An answer that keeps referenced more than twice its bytes, such as a short line of a piece, is copied. So a line a program keeps holds about its own bytes, as one of the host's line mode does. The split is the process's and not the host's `{packet, line}`, whose edges differ (E.18; `ern_tcp:served/1`; the log's *A Socket Reads Lines*).

Once the connection has closed, from either end or by a failure, the reads that wait are served from the held bytes first. A line read then answers held bytes with no line feed as its line. The reads left answer `Left(Closed)`, or a failed handshake's `Left`.

A failed handshake's `Left` that no read or write waited on is kept for the first read or write given after, and every later one answers `Left(Closed)`. So the failure is answered whichever reaches the process first, the request or the writer's word (`ern_tcp:failed_handshake/2`). A `Tcp.close` answers each read that waits `Left(Closed)`, whatever the process holds, as the socket ends (E.18).

The host refuses the handover of an accepted socket over TLS whose connection could not read or refused the listener's file as it started. The host closes that connection as the accept's worker ends. So where the host refuses, the worker, still the socket's owner on the host, asks for the handshake itself. The host answers at once with its reason, and the writer starts from that answer in place of its own handshake.

The reason reads as `listenTls` answers for the file. The reason for a key's file never reads as the host's term, which may hold the key (E.18; `ern_tcp:handed_over/4`; the log's *A TLS Listener's Refused File Is Said*).

A listener answers each accept by a worker of its own and watches the worker until it ends. `closeListener` is a call the listener never answers, which answers at the listener's end (`ern_rt:call_until_ended/2`). At a close the listener closes its host socket and ends once its last worker has, so each accept it holds is answered before the close returns. At any other end, a kill, a fault, its owner's death or the program's, it ends with its socket open, and the host closes the socket as it dies.

A worker whose accept the host answers `closed` asks the host once whether the listener lives. One that lives is closing, and the accept answers `Left(Closed)`. One whose end has begun ended otherwise, and the accept answers nothing, so its caller meets the listener's end, `Left(Closed)`, or ends with the program (E.18, §8.6; the log's *The Two Closes Answer*).

A worker that has opened its socket asks the same. Where the listener's end has begun, the worker ends the socket as at its owner's death and answers nothing, so no socket lives on that no address reaches (E.18).

The listener watches each accept's caller too. It drops the accept where the caller ends or the caller's restart names it (*A call, a restart, a kill*), while it listens and while it closes. To drop the accept it kills the worker, and a kill in the host's accept takes no connection. It also deletes the worker's count as a source at once, which the worker's own end of the count then finds gone. So neither takes the count below 0, and a listener that ends before the worker's `Down` leaves no count.

The worker stays among those a close waits for until it has ended. A socket a worker opens watches the worker until it is given the host's socket, and ends where the worker ends first (E.18, §6.9, §8.6; the log's *A Wait a Restart Left Is Dropped*).

TCP's process starts the host's `ssl` application at a launch's first request over TLS where nothing has started it. It does so on a node too, whose carrier runs without it. The host loads the modules of `ssl` each at its first call (E.18, §12, §12.5; the log's *TLS in `Tcp` and a Terminal in `Os`*, *Lean at the Limits*).

Before that start, TCP's process sets the host's `ssl` to take one piece of a connection at a time, `internal_active_n` 1. A socket then asks the host for bytes only for a read, over TCP and over TLS alike (E.18; the log's *What One Read Answers*).

A listener and a connection over TLS name the runtime's transport, `ern_tls_transport`, in their options. The runtime loads that module with its other modules at a run's start (E.18; the log's *The Transport Module and What Has Arrived*).

A program `Os.start` started is a process that owns a port to its run of `ern_exec`, the one helper in C. The two talk in frames the helper's header lists. The command's environment and its directory are frames ahead of the command.

The helper first puts back, in the environment it inherited, what the launcher kept. Under `Only` a frame then empties the helper's environment. The helper sets each variable over what is left, and enters the directory before it forks, answering itself where it cannot (E.23; the log's *A Program's Environment, and a Signal Named Built*). On Linux the program it forks asks the kernel to kill it as the helper dies. So on Linux a helper killed from outside the run ends its program (E.23; the log's *A Program Ends With Its Helper*).

A signal is a frame the helper sends the program alone, answered by whether the program had already exited. A write waits in a queue of the process's for its answer, and a signal and a resize in a second, each in order, and the program's exit answers what remains.

When the host reports the program's exit, whether or not its outputs have ended, the helper stops taking its input and kills the processes still in its process group. The helper's kill ends the group too (E.23; the log's *A Program's Environment, and a Signal Named Built*, *A Write and a Resize after an Unread Exit*, *The Release Review Before 0.10.0*).

A running program's process owns its helper's port, linked to it, and traps exits. It gives every frame to the program's writer, a process of its own that sends each to the helper in the order given, as a socket's writer does. The host holds the writer, and never the program's process, at a port that takes no more. The port's end with a reason of the host's is the helper's failure.

A kill, a fault sent it, the owner's end, the program's end and a linked process's end end the process at once with their reason. Its writer is ended first and the port closed, which ends the helper and its program. The writer does not trap exits, so the process's end ends it. A program's memory in `Process.status` counts its writer (E.21, E.23, §6.9, §7.4, §8.6; the log's *What a Program's Helper Holds*).

A write is given the helper a piece at a time, as `i` frames of at most 65,536 bytes, the helper's `CHUNK`. Each piece is a part of the caller's bytes, and is given once the helper has answered the piece before it, of whichever write. The last piece's answer, or a `d`, answers the write. Under pipes the end of the input waits behind the writes before it; under a terminal it is given at once, and each write that waits answers `Left(Closed)`.

The process keeps each waiting write's timer by the write's reply, and each waiting read by its place. So a time that passes or a caller that ends finds its entry without a scan. A caller that restarts names its read by the read's reply, which a scan finds.

A write after `closeInput` answers in the process and reaches no helper. The helper reads an `i` frame straight into the input the program is behind on. It lets that input, and its record of the frames not yet answered, go once either holds nothing. A write's bytes are the caller's, held by the program's process while they wait. The host's port and the helper hold a piece of them at most, and the runtime's own code copies none (E.23; the log's *What a Program's Helper Holds*, and *The Review of 0.14.1*).

A program `Os.startTerminal` started has the process, the frames and the reads of one `Os.start` started. Its helper holds the pseudo-terminal's master, which is both the program's input and its output. The end of its input is the terminal's hangup. A resize is a frame the helper applies to the master. The helper answers it as it answers a signal, by whether the terminal was hung up or the program had exited.

The program is its own session's leader, and so its process group's. The helper's kill ends that group with it (E.23; the log's *TLS in `Tcp` and a Terminal in `Os`*, *A Write and a Resize after an Unread Exit*).

A `closeInput` is a call. With pipes it is answered once its `e` frame is given to the writer, behind every frame before it, and one that comes after the first is answered at once. Under a terminal the helper answers the `e` with an `h` frame once the hangup is made, and the close, with any that came meanwhile, is answered then. A close that waits when the program exits is answered, and one that waits when the helper fails faults, as a close after the failure does (E.23; the log's *The Two Closes Answer*).

The file system's process makes each request in a worker of its own, so that one slow file holds up no other. The work that opens a file goes around the host's file server, raw, as the host calls it. Every open file is linked to the file system's process, and the runtime kills that process at the program's end, so that no open file outlives the program. The process traps exits, so that one file's end takes nothing else with it, and forgets that file's row (`ern_fs:serving/1`, `ern_rt:forget_opened/1`).

An open file is a process the file system's process starts for an `open`, through the request's worker. It holds a raw file of the host's, which only the process that opened it may read. So the open file makes each read and each stat itself, one request at a time, in the order they came (E.17).

The request's worker keeps the open's time. It starts the open file, which links to the file system's process and watches its owner before it opens anything. The worker answers the open file's address once the file is open and the runtime holds its row (`ern_rt:opened_file/2`). At the time's end the worker kills the open file, which then holds nothing. The host closes a file the open file has opened as the open file ends.

The open file reads the path's entry before the open, so that no named pipe or device is opened. It reads the opened file's own entry after, so that a path made to name another kind between the two is refused (`ern_fs:opening/4`).

The open file traps no exits, so a `close` and a kill end it at once, even while the host makes a read for it. The host closes its file as it ends, or once that read returns. A `close` is an exit signal of the reason `{ern, closed}` sent by the caller, which waits for the open file's end (`ern_rt:close_until_ended/1`).

The open file takes a fault sent it in its loop, as a socket does. It watches its owner by the host's priority monitor, so it takes its owner's death ahead of the requests already in its mailbox and makes none of them. A read the host is making then returns first (§6.9).

A read of an open file asks the host for no more than 1 MiB or, for a larger count, for no more than the file's entry says it holds. It asks for nothing past the largest offset a file may have. So the host neither makes room for a count the file does not hold nor refuses an offset.

A count of at most 1 MiB is one piece. A larger one is asked for at once up to the size the open file's entry states, so that no pieces are joined. The rest of the count, of a file that grew, is read in pieces only where that read came back full, the first piece no larger than that read.

A file that states no size past the offset, such as `/proc/cpuinfo`, whose end the host cannot seek, is read in pieces of 1 MiB. A piece shorter than asked is the file's end, since the host's own read loops until its buffer is full or the file ends (`ern_fs:read_at/3`, §10).

An open file that has answered and finds no other request in its mailbox is collected before it waits, as a socket's writer is, so that it holds none of the bytes it answered. `readAt` and `statOpen` are a call that the caller's own time ends, and that answers `Left(Closed)` where the open file ends first (`ern_rt:call_timed/3`, E.17, E.21).

A process whose root has a screen is a session's. What it writes to standard output and standard error goes to that screen, unless a capture of its chain runs, which takes it first (E.24). Standard input and the terminal refuse it as a shell's terminal does. Its `Os.exit` faults it.

Any other process's `Os.exit` does what the launch's row says: in `ern run` it ends the run, and in the shell and `ern test` it faults every caller. The exception is a process of the shell's own in the shell's own run, whose row says so and whose `Os.exit` ends the shell (§12.1, §11.2, E.23).

Everything the end uses is there before the end. The reaper, the launch's killer, the sayer of the lines said later and the system processes are there from the run's start. The terminal's holder is there from the first subscription to keys. It is a shell that keeps the settings the program found, and gives them back when told or as its input ends with the host. So a full table of the host's stops no end, and a node's limit is the one `limits` states (§12.1, §12.5; the log's *A Node's Limits*).

At a full table, a request of `Fs`, `Tcp`, `Os` or `Terminal` whose process the host refuses answers the host's class and reason as a value, `ern_io:limited/0`. The process that took the request lives on (§7.4, §12.5; the log's *The Shell at a Full Table*). A program's writer is a process the host may refuse so: the start answers so, its port closed. A process the host's TLS makes for a request, a connection's own or a listener's tracker, is another. The host raises where the table refuses it, and the request answers so (`docs/otp_bugs.md`, 15).

The table may also refuse a spawn on a message's way: a delivery, a teller of the end or a process kept for an adapted address. The refusal faults the process the message is for at the `receive` that reaches it, as a fault in an adapted address's function does (§6.3, §6.5, §7.3, §7.4).

A subscription's courier, the terminal's and the faults', is made with the subscription and lives while it does. Nothing on a key's or a report's way makes a process, and a subscription the table leaves no room for is refused as it is made (§12.1, E.21). The reaper makes the faults' courier and gives it each report as a source, which the shell's end waits on beside its deliveries (§8.6, §11.2; the log's *A Full Table's Answers, Built*).

A socket's closer lingers over what the socket has not sent. It is made as the socket ends, once the socket's writer has ended, so that it takes the writer's room. Where the table refuses it, the socket closes with a linger of no time (E.18, §12.5; the log's *Lean at the Limits*). The closer and its waiter, below, have no row, and `Process.status` counts neither. A `Tcp.close` answers once the closer has ended (the log's *A Close Answers Once Its Bytes Are Sent*).

The closer waits on the host through a waiter, a process it makes at its first ask, which sends the host nothing. With the low watermark just under what the host holds and the high one at it, the host answers that send as it next gives the kernel bytes. The closer asks again only after such a step. At 5 seconds without one, or 3 minutes after the end, it closes with a linger of no time, as it does where the table refuses the waiter.

Over TCP the closer closes the host's socket once the host holds none. Over TLS it first has `ssl` pass the host every write its sender holds. It then has `ssl` write the record that ends the connection, by its shutdown of both ways, and waits on the record as on the bytes (`ern_tcp:lingering/4`; the log's *The Waits `Test` Lacks, Decided*).

What has arrived unread is dropped by reads of no wait, bounded by the kernel's buffer for receiving. Over TCP the socket's process or its closer drops it just before the host's socket closes, but not at a linger of no time. Over TLS the transport `ssl` runs the connection over drops it, as the host takes the record (`ern_tcp:emptied/1`; E.18; the log's *The Transport Module and What Has Arrived*).

A read of standard input opens its input for the read alone, so that nothing is read ahead, and one whose input cannot be opened faults its reader as a request. A read whose caller has ended, or whose restart's word already stands behind it, is dropped as standard input takes it, without opening the input.

While its input is open, standard input watches the read's caller by a monitor. The caller's end or its restart's word closes the input and drops the read. What arrived before the close is the next read's, a part of a line among it, and so is an end that came after it. The monitor is removed with its messages, and a word that names no read it holds is taken by its loop (§12.1, §6.9; `ern_stdin:watched_input/2`; the log's *A Line Read for No One*).

The clock holds each alarm by the reference it answered for it, which a cancel names. The host's timers have an upper bound and an alarm's time has none. So an alarm's timer is set for the next wait toward its moment, and set again until the moment has come, and the clock keeps each timer's alarm (E.15; `ern_clock:timed_alarm/5`).

The first subscription to keys opens the holder, claims the terminal, opens the reader's first input, and only then sets the terminal's mode. A refusal of the holder or of the input, or a mode that cannot be set, answers the subscription, and a claim already made is given back. A key whose input cannot be opened after the subscription faults the entry process (§12.1, §12.5; the log's *The Release Review Before 0.10.0*).

What the runtime calls is loaded before the operating system's limit of open files can refuse it. A run's start loads the toolchain's own Erlang of the run's side, `ern_tree:run_code/0`. With it come the host's modules its import tables name and the few a report reaches through the host's own. A unit loads with the modules its import table names, its foreign functions' among them. The host's TLS loads as the host loads it, so a handshake at the limit can fail (E.18).

A later load that the host cannot make faults its call, as a call of a module the host lacks does. The host's loader gives no reason (§12, §8.4; `docs/otp_bugs.md`, 13; the log's *The Runtime at the Limit of Open Files*).

A load's evaluator meets a fault that stands in its mailbox once every binding has its value, as a process's function meets one as it returns. The load answers it as a binding's fault (`met_at_return/0`, §6.3, E.28). The evaluator ends then, unless it owns what a binding opened, which would end with it (E.17, E.18, E.23, G.1, G.7):

- a listener, a socket, a running program or an open file, each of which watches its owner from before its address is given out until it is given to another;
- a table it made that it still owns;
- a process it started to end with it, a proxy's.

A running program's process whose program has exited, or a socket's whose connection has closed, is *spent*. It marks itself so in `ern_held`, tells an evaluator that owns it, and keeps that evaluator alive no longer (E.28). An open file is never spent: it holds its file until it ends.

To learn what it owns, the evaluator asks the host what watches it, and keeps each watcher whose row in `ern_held` names it the owner. It also reads the tables it made and the processes it started to end with it. It reads its own state and the runtime's rows, and no other process's state. The caller waits for the end of an evaluator that ends, so such a load answers once its evaluator has gone (E.28; the log's *Sites, Sessions and Their Names*).

An evaluator that lives on reads what it owns again at each end or spending among them. It ends once none lives unspent or a fault comes to it. Its fault is no longer expected once its load has answered. Nothing ends a table but the program's end or a kill of the evaluator. A load of what the node holds evaluates nothing and starts no evaluator, so the evaluators that live on are bounded as the loads whose bindings open something are.

A `Code.load`'s evaluator is spawned by a settler, a process of the runtime's own that watches the caller from before the spawn and makes the load whole or undoes it however the caller ends. A caller killed while it waits, or one that meets a restart asked for at that wait, leaves the load undone as a binding's fault does. A fault that stands in the caller's mailbox does not reach that wait (§6.3).

To undo the load, the settler kills the evaluator first and takes its end from the reaper's notice. That notice comes after every spawn the evaluator asked for, so that the withdrawal finds each process the evaluation started (E.28, §6.9; `ern_rt:evaluate_load/2`; the log's *The Release Review Before 0.7.0*, *The round*).

`Test.reaches` follows the processes it waits on through a tracer, a process of the runtime's own with no row, one for each wait. The trace itself is the router's, `ern_trace_router`, another such process, started by the first wait and kept for the node's life. The router holds one trace session for the node, the runtime's own, so that no trace message reaches a program's mailbox and a test's own trace, in another session, refuses nothing. A process is traced while a tracer follows it, and the router hands each trace message to every tracer that follows its process. The session is destroyed only where the router ends, since a destroyed session's cleaner signals every process of the node. The host turns a trace on and off without a signal to the process (the log's *A Wait Leaves Nothing Behind, Decided*).

The tracer takes each process's runs, what it receives and its links, and reads a process's status again only once a run may have changed it. A process read waiting is read again where its run took a message, a time out or a link's signal, or where at the run's end the host shows it held or ending. One read held is read again once the host no longer holds it, and any other at each run's end. So a run in which the host only answered a read asks nothing (E.24; the log's *The Tests' Waits Spin, Built*, *A Held Process in `Test.reaches`*).

The tracer reads the processes one after another. It reads again each one read waiting that has taken an event or no longer waits, until one pass finds them all still, as `ern_waits:held/3` reads one process. Each status's activity is the host's own, read before the reads that run the process. The caller waits for each answer as a call waits, through the alias of its monitor of the tracer, which a restart's ask reaches too (§12.9), and marked as a wait on a peer is. The tracer ends with the call, at the caller's end by its monitor, and at the caller's restart, which ends the tracers its run began, as it ends its captures.

A wait leaves nothing in the processes it watched, so the wait's own reads never make a process that waits `Running` (E.21, E.24). The tracer monitors none of them, and the trace's `exit` tells a process's end. The caller itself asks the router to begin the tracer's watch and to end it, so the router takes the two in order. At the call's end and at a restart, the caller waits for the router's answer, then kills the tracer without waiting. So before `reaches` returns, the router has turned off the trace of each process no other tracer follows, and the tracer begins no read after. The host takes a process's locks to turn its trace off, and a status read that finds them taken is answered in the process, as `running`. The router reads no status, so a busy process holds up no end.

The router monitors each tracer, and takes the end of one whose caller asked nothing as its watch's end. It acts on a request only where the request names a watch it holds, by the tracer and a tag the caller made. It acts on a tracer's end only where its own monitor gives it. So a message that foreign code sends it ends no watch and does not end the router. It hands on an `exit` only of a process no longer alive: the host sends one only as the process exits, so an `exit` of a live process is not the host's (§8.4, E.24).

`Test.ends` waits for the process's end by a monitor, and then asks the reaper for the deliveries of the `Down`s that end gave on this node. For a process it holds a row of or monitors, the reaper answers at the step that starts those deliveries. For any other it answers at once, from the deliveries still on their way, leaving out those of a monitor made after the end. The caller then waits for each delivery to end. A delivery places its message before it ends, so the caller's next message to a watcher arrives after the watcher's `Down` (E.24, §6.9).

A refused load and a case's end kill a chain by its root, and mark the root in the launch's table before they look for the chain. The reaper writes a spawned process's row and only then asks two things: whether the process's root is marked, and whether the process of this node that asked for it has ended. Where either holds, the reaper ends the process before it runs. So a spawn on its way as the kill begins starts nothing, whether its spawner was killed or ended of itself. The first look finds every process given the root before the mark.

The mark stays for the launch, since a process of the runtime's own may act for one of the chain and no look finds it. Such a process may ask to spawn into the chain until the reaper takes the end of the process it acts for (§11.2, §6.9; `ern_rt:kill_started/1`; the log's *What a Test Started Ends With It, Built*).

A refused load and a case's end kill the processes each look finds together. The killer suspends each before it ends any, and a suspended process takes its exit as it stands. So no caller among them runs to meet its callee's end and fault with `callee was killed`.

Two kinds are not held so, and neither makes a call. One is an open file, which the killer ends unsuspended (below). The other is a process that traps exits, a socket, a listener or a running program's process. It takes its exit as a message once let go, and runs (§11.2; `ern_rt:killing/2`; the log's *A Fault the Case's End Causes, Built*).

A line of the toolchain's own that a program's own process says waits until standard error has taken it, so that it stands in order with the program's output. The lines the runner says of the end's wait are not waited for. Each goes to standard error's process as a fault's line does, before the subscribers it names are told and before the end's flush. So a stalled stream keeps the runner from no word (`ern_rt:say/2`; §8.6, §11.2; the log's *The Runner Waits for No Line*).

A line said where a wait would hold up others waits on no stream. Such a line is one of these:

- the gateway's, which routes every frame;
- one of the check of a certificate, inside the host's TLS;
- the port map's, on a dial;
- the host's log filter's;
- the job's log handler's (`ern_out:log/2`; §11);
- a reload's, in the host's signal handler.

Such a line goes to one process of the runtime's own, `ern_say_later`, which says each line as a waiting line is said, in the order its caller said them. The process is started by the job's start, the first run or the first line given it. It is kept for the host's life but for the kill below. A launch's end and the job's end wait for it to have said what it was given (`ern_rt:say_later/2`, `wait_for_later/0`; §12.5, §11.2).

A termination once the end's wait is over ends the end at once. It kills both standard streams and the sayer of the lines said later, with what they hold. Each wait of the end on them then goes on at their end, the shell's on its screen among them, and the job writes out nothing more.

The signal's handler sends the runner its word before it reads the launch's row that the wait is over, and the runner reads its mailbox once it has written that row. So one of them, or both, takes a termination that comes as the wait ends (§8.6, §11.2; the log's *A Termination Ends a Stalled Flush*).

The word carries a reference of its own. The runner writes a row for each word it takes before the wait is over, the one that begins the end and the one that cuts the wait. The handler ends the end only for a word no row names. So one termination never both begins the end or cuts the wait and ends the flush (§8.6; the log's *The Runner Waits for No Line*).

A termination that ends the end at once tells the terminal's process too. That process writes nothing more of the terminal's mode and leaves a write of it under way, so that the end of the paste mode is lost with the rest. Its holder gives the settings back without waiting for what was written to go out (§12.1, §12.4; `ern_tty:at_once/1`; the log's *The Shell Ends at Once*).

An `Os.exit` once the end has begun gives the program its status, the first one the runner reads. One read during the wait cuts it, and no later one is read. A process that outlives the wait, such as one kept for an adapted address on a node, may call `Os.exit` during the end's flush. The runner reads that one once the flush is over, from its mailbox before what the run sent it is dropped, and its status stands in place of what began the end. The flush goes on meanwhile, and a termination that ends it changes nothing (`ern_rt:exit_read/2`; §8.6; the log's *An Os.exit After the Wait Gives Its Status*).

## What the runtime keeps, and where

A process's own, in its dictionary, dying with it, read by the process and by the look, and by another process where a line says so:

- The mark that it is inside foreign code, put by the boundary's wrapper while a function given to foreign code runs, and by each slow wait of the runtime's own around its receive (§8.4, §8.6).
- The mark that it is in a receive with a deadline (§6.3).
- Its call, while a call waits (§6.6): the callee, the reply, the moment the call was made and whether a time ends its wait. The look, a deadlock's lines (§12.4), `Process.status` and a kill read it. A library's request that carries its own time is a call whose wait is limited. Its twin without a time, `Tcp.acceptForever`, `Tcp.readForever` or `Os.readForever`, is a call whose wait is not limited. The twin's request carries no time, and its callee arms no timer (E.18, E.21, E.23).
- On a socket's process, and on a running program's, the process of its own that does its writes. That process has no row, and `Process.status` counts it as the socket's or the program's. A socket's is collected before it waits. The process that does a socket's close is made as the socket ends, is held in no dictionary, and outlives the socket (E.18, E.21).
- While a restarting function runs, its outermost's start cause and the alias a supervisor asks the process to restart through, which a supervisor reads of the process as it asks (§6.9, E.22).
- The evaluator a load's caller waits for and the moment its wait began, which a deadlock faults in the caller's place and `Process.status` reads (§8.6, E.21, E.28).
- The moment a wait of one of these kinds began, which `Process.status` reads (§6.9, E.21, E.24, E.27):
  - a wait for a peer's answer to a find, a spawn or a utilization;
  - a restart's wait for its watchers;
  - a wait of `Test.reaches` or `Test.ends`.
- The tracers its waits of `Test.reaches` began (E.24). Each stands with the order it began in, which the process's restart reads, the tag of its watch at the router, and the limit of the wait for its next answer.
- What a process of the runtime's own acts for: its recipient, or none where the recipient is on another node (§6.5, §6.9).
- The tables it made, which `Ets.new` tells the runtime of, and the processes it started to end with it, a proxy's, which `Proxy.start` tells. Each is a list that drops what the process no longer holds once it has doubled, so that it stays within twice what the process holds. A load's evaluator reads its own at its end. `Process.owned` and `Ets.ownedCount` read another's, with what watches it and names it the owner in `ern_held` (E.21, E.28, G.1, G.7).
- On a shell's load's evaluator, until it begins its first binding, its caller and the reference to tell it so under. Where an interrupt came before the evaluator was spawned, the word of that interrupt stands in their place, and kills the evaluator there (§11.2; `ern_rt:evaluate/3`).

The compiler writes a receive with an `after` as a fun applied where it stands, which it enters again until the deadline has passed. The fun's frame is its definition's to `Code.running` and writes the receive's line in a trace, and a fun in a lambda's body is named apart (E.21, E.28).

A receive without an `after` is the host's `receive`, after a call of the runtime's that does nothing, `ern_rt:at_receive/0`, at the receive's line. The host's wait holds no line and gives a waiting frame the last call's, so the call is what makes the frame name the receive (E.21). The log's *Nothing at the Wait Built* argues the host's `receive`.

Shared rows, in the runtime's tables, which a launch makes and deletes at its end, each with the reader outside its owner that needs it (`ern_rt:tables/0`):

- A process's row (`ern_processes`) holds its spawn site, order, root and the peer whose spawn started it. A fault's report, the program's end, `Process.status` and `Process.live` read these (§6.9, §8.6, E.21), and the screens' readers below read its root. The row also holds the fault the process ended with: its cause, its trace, the site of the callee or the name of the peer it was carried from, and the moment it was met. The process writes the fault as it ends, and the reaper reports it beside the host's term of the end, which carries the cause and the trace alone. For a compute's process the row holds instead that the fault went to its caller, which the reaper reports to no one (§6.6, §8.7, §12.2, E.21).
- A process's row (`ern_processes`) also holds the mark that its fault is expected, by which the reaper reports its fault to no job and no subscriber. The process `Process.run` starts for `Test.faults` sets the mark as it begins, through a function of the runtime's that `Test` declares. A load's evaluator is given the mark as it is spawned and loses it as its load answers, its fault until then the load's answer (E.21, E.24, E.28).
- A process's row (`ern_processes`) also holds whose own the process is, where it is one of three kinds. `Process.live()` reads it and leaves all three out. It leaves out too any process the host says has ended, since a row stands until the reaper has taken its process's end. `Process.status` knows no evaluator. So the set of a session's own is its processes' rows, and goes with them (§11.2, E.21, E.23, E.28). The kinds are these:
  - The shell's are the session and the processes the shell runs to serve it, which the session marks. The reaper tells no subscriber of their faults. Their `Os.exit` ends the shell's run where the root of their chain is no peer's spawn. In an attached session it faults them, as it does the session's processes.
  - An input's is the process of an input, one that runs or one that bound a name, which marks itself.
  - The runtime's is a load's evaluator, given the mark as it is spawned.
- The callees' rows (`ern_callees`) are one for each pending call, keyed by the callee, a process of this node or another or the gateway of a compute's peer. A call by another node's process on one of this node's has a row here too ([`nodes.md`](nodes.md)'s *Calls and computes across nodes*). A callee's restart reads them to end every call waiting on it, and the caller's end of the call or its kill drops them. The reaper reads them for a caller the host ended, whose call it drops and whose peer it tells. That is a read of every row, which such an end alone pays (§6.6, §6.9, §8.7). The row is the one shared write a call makes. Its table has the host's write concurrency, and is an ordered set since the restart reads its own rows by prefix (the log's *Measured 2026-10-22, the callee's table under eight writers*).
- The sources and the opened resources (`ern_held`) are few rows, which the look reads first (§8.6). An opened resource's row names its owner, and is written as the resource opens and at each give. `Process.owned` and an evaluator read it. They keep a watcher only where its row names the process, since a resource also watches a process that waits in a read or an accept of it (E.21, E.28). The row also holds the moment the resource opened, or that a give to another process took it, which its owner's restart reads (§6.9). The moment is written before the resource's open answers, once the resource watches its owner and the row stands.
- The deliveries (`ern_deliveries`) are each keyed by its recipient, then by the process whose `Down` it carries and whether that `Down` tells of a restart or of an end. So each reader reads one range of the ordered table (§6.9, §11.2; the log's *No Restarted After a Death*). The readers are these:
  - a recipient's restart and its end;
  - a `demonitor`, which ends the `Down`s of its process on their way;
  - a process's end, which ends its deliveries of `Restarted` to each caller with a restart monitor of it;
  - the shell's end, which waits for those on their way to the shell as it begins to end.
- The fault subscriptions (`ern_faults`) are read by a fault, and the termination subscriptions (`ern_terminating`) by the end (E.21, E.23).
- The checkers (`ern_checkers`) stand in front of exposed addresses, one for each address and type it crosses at, keyed by the type's hash. The reaper makes and holds each, writes its rows and takes them at its end. A checker that has ended before then is none to a crossing. A checker acts for its address's target (the log's *A Checker Acts for the Target*). It stands through a loss of its target's node, a lookout beside it until that node connects or the checker ends (the log's *A Check Stands Through a Loss*). The rows are read where an address foreign code gives is held, which then carries the process behind it to any node it is sent to. The look reads them too, and reads each checker among the processes of its two reads (§8.4, §8.6).
- The launch's row (`ern_launch`) is read by every process of the launch. It holds the runner, the tag, the reaper, the killer, the standard error process while it takes the toolchain's lines, and the reporter. It also holds the function given a fault `Test.faults` did not ask for, the arguments, how `Os.exit` ends the run and whether the run is a node's. Beside it the table holds a row for each of a few facts of the run, all gone with the table at the end (§8.6, §8.7, §11.2, E.27):
  - its entry process;
  - how the terminal is read;
  - the process a deadlock faults and the lines of what it left waiting;
  - that the program has ended;
  - while the end looks for its subscribers and waits for them, the runner, which is told of a late one;
  - that the end's wait is over;
  - each termination's word the runner took before then;
  - each root whose chain a case's end or a refused load kills, which the reaper reads at a spawn into the chain (*The process model*);
  - the utilization the program set.
- The offers stand in two tables, the node's (`ern_offers`) and each process's own (`ern_offered`) (§8.7, E.27).
- The initialized modules (`ern_initialized`) are a row for each unit whose initializers a run or a load has run. A session's input or holder has none, since no peer can name a session's binding (§8.7, E.27).
- The notes of calls from other nodes (`ern_notes`) are keyed by the caller's node, so that a loss drops a peer's together (§8.7, E.27).
- The screens (`ern_screens`) hold a row for each root a session heads, with the sink its chain's writes go through. The roots are the session's own, which its inputs are chained to, and that of each evaluator its chain started. The session writes its row, and such an evaluator writes its own as it begins. An evaluator's row is kept past its end while the session lasts. The session drops every row of its sink as it detaches, and a load withdrawn drops its evaluators' rows (§12.1, §11.2, E.28; the log's *The Session's Screen and the Toolchain's Units, Built*).
- The screens' rows (`ern_screens`) are read by the standard streams at each write, by standard input and the terminal at each request, and by `Os.exit`. A write reads the writer's row, the captures' step back and the root's screen. These three lookups take under a tenth of a microsecond against a write's two to ten. Where a process of the runtime's own writes, the writer is the process it acts for (§12.1, §11.2, E.28; the log's *The Argument's Four Decisions*).
- The captures (`ern_captures`) hold a row for each `Test.capture` that runs, with its collector and its caller. The row is keyed by the head of the chain whose writes the capture takes and the order the captures began in. The collector is a process of the runtime's own and of no chain's, which no kill of the chain's reaches. The row is written as a capture begins. Its collector deletes it as the capture ends, as its caller does, or as its caller restarts the run that began it (E.24; the log's *A Case's Standard Error*).
- The captures' rows (`ern_captures`) are read by the standard streams at each write, before the screens. `Io.log` reads them where the job's lines are stamped, and writes no time where its caller's chain is captured. Each reads by one step back from the head's last key (E.1, E.24; the log's *A Log Line Captured With No Time, Built*).
- The collectors (`ern_collectors`) hold a row for each that has not ended. The row is written as the collector's capture begins. The collector deletes it as its last act, once it has answered or written back what it took. The run's end reads the rows once every process of the run has ended. It tells each collector that the run ends, at which the collector writes back as at its caller's end. It waits for each before it flushes the streams (E.24, §8.6; the log's *A Capture Written Back at the End*).

Beyond the runtime's tables, the gateway keeps two for a node's life, the spawns it waits on and its peers' utilizations (`ern_spawns`, `ern_utilizations`). The code table keeps two for the host's life, the units and their sums (`ern_code`, `ern_code_sums`) (§8.7, §11.1, E.27).

The host's persistent terms, each put once at a job's start, a launch or a reload, but where its line says otherwise:

- `{ern_build, compiler_build}`, the build of `ern` that every `.erc` records, its version and the compiler's digest, which a run compares before anything runs (§11.1, §11.2).
- Put as the job starts (§11.2, §11.8, §12.1):
  - `{ern_cli, streams}`, whether the job writes through the process's own streams or a test's device;
  - `{ern_job_line, stamped}`, whether a line on standard error begins with its time;
  - `{ern_out, terminals}`, the streams that were terminals, which decide how a stream that can no longer be written ends the job.
- `{ern_job_line, error_device}`, the device a line of the toolchain's own goes to while no launch's standard error takes it (§12.5).
- `{ern_cli, flags}`, put in the launcher's first start of a job that makes a node, which says the node's flags and runs no program (§11.2, §12.5).
- `{ern_build, load_path}`, where `Code.load` finds the modules a module it loads uses, put as the job's program is loaded (Appendix E.28).
- `{ern_signals, ended}`, the signal that ended the running program, put as the job ends by it (§8.6, §11.2).
- `{ern_signals, taken}`, the signal the job took, put by the handler before it tells the runtime. `ern test` and `ern doc` read it as a launch ends, since a signal that cut short the launch's end ends those jobs too (§8.6, §11.8).
- `{ern_cli, host_ends}`, put as the host's process of a node's connections ends on a spawn beyond the limit, after which the job waits for the host's end (§11.8, §12.5).
- `{ern_code, own_modules}`, the toolchain's own modules, a map put once in a host's life. It is put at a run's start, before any process of the program runs, or at the first trace or look of a host where no run has started (§10).
- `{ern_rt, holder}`, the process that holds the terminal for a shell, put as the shell claims it and erased at each launch (§11.2, §12.1).
- Each system process's pid, under its name, put at each launch (§8.2).
- `{ern_rt, at_once}`, put where a termination once a launch's end had begun ended it at once, and erased at each launch, after which the job writes out nothing more (§8.6).
- `{ern_os, umask}`, the file mode mask the host's facts gave, kept for the program's life (Appendix E.17).
- `{ern_unpack, given}`, the root package's entries and whether the job was given `--verbose`, put as `ern unpack` starts, which its program reads (§11.9).
- `{ern_installation, given}`, the command, whether the job was given `--verbose` and the device the build writes on, put as `ern install` or `ern uninstall` starts, which its program reads (§11.9).
- `{ern_peer, names}`, `{ern_peer, nodes}`, `{ern_peer, named}`, `{ern_peer, services}`, `{ern_carrier, configuration}` and `{ern_carrier, peers}`, a node's configuration, peers and services, put as it starts and again at each reload (§8.7, §12.5).
- `{ern_carrier, attached}`, the node an attached shell's session runs on, on the shell's own node (§11.2).
- `{ern_prelude, stdlib_directory}`, the standard library's directory, found once in a host's life and put again where a test or the library's own build sets it (§11.1).
- `{ern_prelude, stdlib_interfaces}`, the standard library's interfaces, put at their first need with the setting they were read under and put again at the next need after the directory is set (§11.1).
- `{ern_typecheck, prelude_env}`, the prelude's environment, put with the standard library's setting at its first need, and put again at the next need after the directory is set. A build's check, the shell, a node's exchange or a load of a peer's code is what needs it (§8.7, §11.1).
- `{ern_shell, loaded}` and `{ern_shell, screen}`, the shell's: what the runner loaded and the screen of the shell's own node, each put once ([`shell.md`](shell.md)).
- A top-level binding's value, under its unit's key, put as its unit is initialized and erased as the unit goes, a shell's at almost every input. A ground binding needs no read of it (§8.5, §11.2).

## The look

A deadlock is quiescence (§8.6; the log's *Deadlock Is Quiescence*): nothing in the program can deliver a message, and every process waits. The runtime can decide it because it owns every source of a message. The look runs in the reaper after a while without a message, and never on a node or while a shell holds the terminal.

The look reads the cheap facts first, the sources, the terminations and the system processes' quiet. Only where nothing can deliver does it read every process and every checker, its status and reductions, twice. The second read also takes each waiting one's top frame and three marks, in one `process_info`.

A message foreign code sent that a checker has not passed on is in flight. So the look reads each checker among the processes of its two reads, by its status, its reductions and its marks. It leaves out one that has ended (§8.4, §8.6; the log's *A Message at a Checker*, *A Checker Among the Processes*).

The two reads rest on a premise of the host's: a process with a message on its way never reads as `waiting`. In OTP 29.1.2 a local send marks its receiver active in the sender's own call, and the receiver's status then reads `runnable` (`erl_proc_sig_queue.c`, `erl_process.c`). Erlang's documentation does not promise it and no test shows it, so a release of OTP may change it (the log's *A Deadlock of the Whole Program*).

What the second read finds of a waiting process says what its wait is (§8.6, §6.6; the log's *A Deadlock of the Whole Program*):

- A host module on top is a host receive inside foreign code.
- The foreign mark is a callback inside foreign code.
- The timed mark is a timed receive's.
- The call's mark is a call's. The call can still be answered where its callee is a system process, a listener, a socket, a running program, an open file, or a foreign process, one with no row in the processes' table.
- Anything else is Ernest's wait.

A module is Ernest's where it exports `'$code'/0`, as every unit does, or it is one of the toolchain's own beams, never by a prefix. Every slow wait of the runtime's own that a program process can be inside marks itself. A test holds that for every `receive` of the toolchain's Erlang, by the module's `-receives` attributes (docs/code_style.md's *Erlang*).

The second read asks the waiting processes one by one, a `process_info` each, until one cannot be a deadlock's. So a look of a program at rest whose one timed wait is in its last process asks every process. But the look comes seldom while something can deliver.

Once the look has found a deadlock, it reads the waiting processes' marks of a load's evaluator. Where a load's caller waits for one, the look faults the evaluator spawned last of those waited for. That refuses the evaluator's load, whose answer is the fault's one report (§8.6, E.28; the log's *The Argument's Four Decisions*).

Otherwise, before it faults the entry process or the test that runs, it reads each other waiting process's stack and its call's mark in one `process_info`, while every process still waits. It groups the processes by their spawn site, their waiting frame and their callee's spawn site. The waiting frame is the first of the program's frames, and the callee's spawn site is read from the callee's row. The look keeps a line for each group, with its count, in the order of the sites. The lines stand in the launch's table beside the process the look faults, and the fault's report takes them and writes them beneath the trace (§12.4, §11.2).

Nothing of it is read before the verdict. Who waits on whom is read there, and by `Process.status`, which `:processes` writes with the cycles of calls without limit among them (E.21, §11.2).

## A call, a restart, a kill

A call is the host's monitor with an alias, a send, a receive with its deadline and the answer (§6.6). Its reply is the alias with the caller's process beside it, which `Process.fromReply` answers. The call writes its callee's row and marks itself.

Its wait is one the host marks. The calling function makes the monitor itself, every clause of the receive carries the alias, and the wait is reached by direct calls. So the wait skips the messages that waited before the call, and so does the flush as the call settles (§10, §12.9). A compute waits so on the alias of its watch of the peer's gateway. A close that waits for its callee's finisher waits so on the alias of its monitor of the finisher, which the call's mark names from then on.

A `callForever` reads its callee's spawn site as it begins, while the row stands. The call may end with a fault of the callee's, or with a cause that says how the callee ended. Either then names the site after the cause, `Faulted` of it or `Ended` (§6.6, E.21).

Before its monitor, a call compares the process its address names with the caller's, the one `Process.current()` answers, a wrap's recipient where a delivery applies it, and faults where they are one (§6.6; `ern_rt:callee_of/1`). The host makes no monitor of a process by itself, and so no alias: such a wait could be neither answered nor reached by a restart's ask (the log's *A Call to Oneself Faults*). A wrap's call of its recipient faults too, though the recipient could answer it, since what a wrap does is its recipient's (§6.9). The library's calls of a socket, a listener, a running program and an open file compare too, since an adapted address makes one of the caller's own at their message types.

A restarting function may be entered in a process of the runtime's own that applies a function for another: a wrap's delivery, a courier or a kept process. It then faults before anything of a restart begins, a fault the recipient meets as it meets any fault given it (§6.9; the log's *The Argument's Four Decisions*).

A supervisor asks a child to restart in three steps, in this order (§6.9, E.22; `ern_rt:ask_restart/1`). It sends a priority message to the alias of the child's outermost restarting function, which a receive and a load's wait take before the messages already there. It adds one to the count of asks that function keeps beside its alias, one cell of the host's atomics. Last, it reads the child's call's mark, or the alias a sleep notes under its own key, and sends the ask's number through that reference.

A call's wait and a sleep note their reference and only then read the count. Where the count passes the priority messages the process has taken, an ask's message is sent and not taken. The wait takes that message alone and restarts. A wait noted before the asker's read is reached through its reference; one noted after it sees the count.

The process counts each priority message it takes: at a receive, at a load's wait, at a wait that finds an ask counted, and as the restart of its outermost restarting function empties its mailbox. A process that faults before it takes the ask has restarted by its fault (E.22). The restart of a function nested in the outermost leaves each priority message where it stands, uncounted, since a restart asked for runs the outermost function again, and the next wait takes it (§6.9; `ern_rt:emptied/1`). As the outermost function returns, every priority message that stands is taken, so that none reaches a later outermost function.

A marked wait restarts at a numbered ask only where the number passes that count and the ask names the outermost function the process runs now. So an ask whose message the process already met restarts nothing, and one sent to a function the process has returned from restarts no later one (the log's *A Call's Wait Is Marked, Decided*). A process that runs no restarting function pays one read of its own dictionary a call, and its sleep reads no message.

A read's call and an accept's, `Tcp`'s and `Os`'s, and `Io`'s read of a line or of bytes, tell their callee when a restart ends the wait. The restart may end it at the wait, or at an ask counted before it, the request sent by then. The callee is a resource a system module opened, or standard input's process.

The caller sends the callee the request's reply before it restarts. So the host orders the reply after the request and before anything the new run sends. The callee drops the request as one whose caller has ended (E.18, E.23, §12.1, §6.9; the log's *A Wait a Restart Left Is Dropped* and *A Line Read for No One*).

A message that names no request the callee holds, one answered or timed out first, does nothing, and every loop of the callee takes it. No other call sends it: `Io`'s reads are `Address.callForever`, whose wait tells standard input's process alone, every request of which is a read. A call that no restart ends pays nothing measured (`ern_rt:take_limited/2`, `take_unlimited/2`, `call_forever/3`).

A restart runs in the restarting process, in six steps (§6.9). The captures the old run began end first, the last begun first. Each collector writes back what it took as at its caller's end, and is waited for. Then each tracer of `Test.reaches` the old run began ends: the router ends its watch, which is waited for, and the tracer is killed (E.24). Then what the old run opened ends, as said below.

Then the clock and the terminal cancel what the old run asked of each, with the deliveries each started to it, and answer, as the gateway does. After them the reaper cancels the process's own monitors, its subscriptions and its requests of `Test.ends`, with every delivery to it, and answers. The reaper comes after so that a monitor a delivery of the clock's or the terminal's asked for is canceled with the rest.

To end what the old run opened, the restart takes the new run's start, and then reads the processes that watch the restarting one, as `Process.owned` reads. It keeps each whose row names the process, is not given and opened after the old run began.

A resource's moment is written once it watches its owner and before its open answers. So one the read misses is the new run's, and one whose moment is not yet written is the old run's. One opened before a run began is never that run's, however late its process runs. A process that opened nothing pays that one read.

Each listener is closed as `Tcp.closeListener` closes it, and each open file killed as a kill ends it. Each socket and running program is sent a message of the restarting process's own, which it takes after every give the process sent it. Where a give took it from the run, it answers that it is kept, and otherwise it ends as a kill ends it. The restart asks them all and then waits for each by its monitor, a listener ending once its host socket has closed. It waits for nothing the host does after a resource's end: a closer's bytes, an open file's read or a program's reaping (E.17, E.18, E.23).

No restart asks an end's teller. A teller's delivery reads its subscriber's subscription once its own row is written. Where the subscription's row no longer holds the end's telling, the delivery delivers nothing, and tells the teller of the restart instead. The reaper deletes the subscription before it reads the deliveries, and the check rests on that order (the log's *The Teller's Late Delivery, Built*).

The process empties its mailbox, a nested function's restart leaving a restart asked for (above). It reads its own callees' rows and tells each caller `restarted`, asked or with the cause. Last, it tells its restart monitors, here and on other nodes, and waits for each answer before the new run begins. Whether a fault is one met as the program ends, which ends the process with the program unreported, the process that meets it asks as it meets it (§8.6, §11.2).

The reaper tells each restart monitor of the process, a monitor it keeps marked, a `Down` with `Restarted` through a delivery of its own, the monitor standing.

A restart on this node is told to other nodes too. Once it has ended the calls waiting on it, the restarting process reads the processes that monitor it, as the host lists them. Each other node with such a process is told by a frame. It is a watcher's node, whose reaper holds the watcher's monitor, or the node of a caller whose call's end has not reached it. That node's reaper takes the frame as this one's takes the restart, the `Down` of a process of another node having an empty site. A node whose processes hold no restart monitor of the process answers at once.

Each answer comes once every delivery has ended, from a process of the runtime's own where a delivery is under way. It comes through an alias of the restarting process's, which takes one answer and is let go when the wait ends. The process waits for each answer, or for its watch of the reaper or of the node's gateway to end, a loss and the node's end among the ends.

A process's end ends its deliveries of `Restarted` not yet placed, and no other delivery. The end may be a death on this node, the end of a peer's process that the host's monitor gives, or a loss, which the host gives as `noconnection`. At each, the reaper ends every delivery of `Restarted` of that process to a caller with a restart monitor of it. It waits for each before it gives the end's `Down`.

A monitor made after the end gives the reaper a second end of the process, which ends no `Down` of the first on its way. On a watching node, the deliveries' end lets go an answer that reaches no alias (§6.9, §8.7, *A restart*, §12.6). The reasons are the log's, in *No Restarted After a Death* and, for a loss, in *The Release Review Before 0.6.0*, its decision K3.

Every end the runtime gives a process from outside it but the program's end goes through one kill. The launch's killer carries it out, a process no program can name, made with the reaper at the run's start. The killer suspends the victim, reads its call's mark, drops the callee's row and the peer's note, ends the victim and lets it go. It carries out one kill after another, a chain's processes in one kill (*The process model*). It is there before any kill, so a kill needs no room in a full table (§6.9, §12.9).

An open file makes no call, and the host suspends no process while it makes a read of the host's for it, a read that may never return. So the killer ends an open file at once, unsuspended (E.17; `ern_rt:killing/2`). A kill of a process of another node is a frame, which that node carries out as its own kill (§12.6).

The killer is collected once its mailbox is empty after a kill, before it waits, so that it holds no heap of the largest kill of the launch (`ern_rt:killer/0`).

An end the host gives a caller, foreign code's kill, leaves no mark to read, and the reaper finds its call among the callees' rows as it learns of the end.

A fault may be sent to a process: a fault in an adapted address's function, a wrap's, a delivery's the runtime had no room for, or a bad message's. It reaches a process the program spawned as a message, and a process of this node the runtime did not start as an exit signal (`ern_rt:faulted/3`, §6.5, §8.4). The message stands in the mailbox, and the compiled `receive` that reaches it raises it. No other wait reads it. One that still stands as the process's function returns is raised there, by the one read of the mailbox `ern_rt:run/1` makes after the function (`met_at_return/0`, §6.3, §6.8).

A listener, a socket, a running program's process and an open file have no wait of Ernest's. Each takes such a fault in its own loop, beside its clause for a kill, and ends as at a kill, but with the reason `Fault(cause)`. The fault stands in its row for the reaper to report, a bad message's with an empty trace (`ern_rt:fault_ended/1`, E.17, E.18, E.23; the log's *A Resource Ends at a Fault*).

The process kept for an adapted address has no row, and marks itself with the address's target as it starts. A subscription its function made, where it acts for none, ends with it as a process's does (§6.5, E.21, E.23).

A fault sent to the kept process goes from the process that gives it straight to the target, as a fault in the function does, and takes no message's place. A fault in the wrap of a monitor its function made is one such. The function runs on, and no order is promised between the fault and the function's result, as a check's fault has none (`ern_rt:faulted/3`, §6.5, §8.4; the log's *A Waiting Fault's Sentences, Read Cold*).

A call from the runner to a process that ends with the program waits for the program's end. So the runner calls none but through an alias under a monitor, as its flush of the shell's screen does. Its lines on standard error are sent and not waited for.

A process of the runtime's own that kills the process it acts for ends at the kill, as that process would had it killed itself. A monitor it asks for is that process's, made only while both live (§6.5, §6.9; the log's *A Wrap's `self` Is Its Recipient's*). The reaper keeps such an asker beside the monitor and watches it until it ends. One that ends otherwise than it returns, such as a delivery ended with its recipient's run, takes its monitors with it.

A fault's trace is the host's stack as it stood, twelve of the program's and the host's frames of the sixty-four the host keeps. The runtime's own frames are left out but where a host error was met in its code. A frame of a unit that names no definition of the program's is among the runtime's (§7.3, §7.4, E.21). A host function is written as the host writes it, quoted where the host quotes it, in a trace and in a cause alike. A fault a compute carries back is the peer's cause and trace, the cause naming the peer and the trace ending in the compute's site (§8.7).

A frame of a unit is named by one lookup in the row of names its `'$code'/0` lists first, each function's as its sites write it. So the name costs the same whatever the unit holds. An input's expression is `input` there, and its name is read from the forms the input's load recorded, since no unit's code holds it (§10, E.21).

## The boundary

What crosses between foreign code and the program is checked where it enters the program (§8.4, §12.3):

- a foreign function's return;
- a reply foreign code gives;
- a message to an address exposed to foreign code, through a checker process;
- each argument foreign code calls an Ernest function with.

The standard library and the system processes are the runtime's own and are not checked.

A function given to foreign code runs inside a wrapper that marks the process and turns a raise into the fault §12.3 names. The wrapper gives foreign code the function's result as a foreign function's call gives an argument, an address in it behind its checker and a function in it wrapped. A function value foreign code gives is a foreign function, named as the host names it, and its wrapper gives it each argument as a foreign function's call does.

A function the standard library gives the host is given as it is, with no wrapper, and a host error met in it is told by the stack the raise kept. Where the innermost frame, past an operator's such as `erlang:'div'/2`, is Ernest's own code, the error is the fault it would be anywhere. Where that frame is the host's, the foreign function raised (`ern_boundary:shim_raised/6`). That rests on no host function a shim names raising in its caller's frame, as `erlang:error/1` does, which a test holds. A foreign function of the program's reads no stack, since every function it gives the host is wrapped.

The foreign call itself is the host's call inside one `try`, and writes nothing. A call of the standard library's foreign function is that call at the call site, the declaration's own function left out (§11.1; the log's *The Emitter's Calls Against the Host's*).

## Nodes

Two nodes are two files and one TLS connection, the host's distribution as the carrier runs it (§8.3, §12.5). Seventeen frames are the runtime's own:

- a message to an adapted address;
- a spawn and its answer;
- a compute;
- a find;
- a utilization and a node's telling;
- that a call waits and that it is over;
- a kill of a process the runtime started on this node;
- that a node ends;
- a restart of a process that a process of this node monitors or calls and that its watchers there have been told;
- the exchange's four, the request for a reach, the reach, the lacks and a code frame.

The gateway takes them from each peer. It reads some itself and hands the exchange's four to the exchange and the rest to that peer's worker. A test holds this list, and §12.6's, to the code that reads them.

The exchange carries to a peer the definitions its spawn's reach names and the peer lacks, verified by hash and loaded whole before the process starts ([`code.md`](code.md)). A node detects no deadlock, since a peer can reach it.

## Addresses and code, owned by the nodes' and the code's notes

Two shapes this note only points at are [`nodes.md`](nodes.md)'s and [`code.md`](code.md)'s. An adapted address applies its function on the node that made it, where a process kept for it applies a peer's messages in order. An address exposed to foreign code has a checker in front of it (§6.5, §8.4, §8.7). A unit is a compiled module of the host's holding definitions each named by its hash. A module a load brings is placed as a unit the node already holds, as its file or as its forms. An arrival is the unit one exchange's definitions make (§8.7, §11.1, §12.7, Appendix H).

## The mechanisms, and what each is for

A mechanism is what the runtime does of its own that no program names: a process, a message between its processes, a wait, a count or a table. A row is one mechanism, or the few that exist only together to keep one promise. The language's own steps, a check made in the calling process, a library function's own work and what is the host's are no rows.

The rows were read on 2026-11-21 against one measure, sound first and then the simplest thing that holds it, and each stays (the log's *The Mechanisms' Reading Closed*). A row that changes, comes or goes changes its line here.

The fourth column names the claim of [`docs/soundness.md`](../soundness.md) that is argued from the row, with the argument's sections. For some rows it names instead the paragraph of its section 5 or 7 that the row rests on, by its bold name, or the assumption the argument starts from. A row with an entry there may get a simpler way to hold its claim, and never goes. The last column names the log's entries that weighed the row's simpler form.

Rows 1 and 14 are [`code.md`](code.md)'s, and rows 2 to 4, 11, 12, 15, 25 and 36 are [`nodes.md`](nodes.md)'s. Row 37 is the library's, `supervisor.ern`. Row 27's promise is as it stands since `Tcp.close` waits.

| | The mechanism | The promise it keeps | The claim it holds | The log's entries |
|---|---|---|---|---|
| 1 | The exchange and the code table | A function spawned or computed on a peer that lacks it runs there, carried as its form by its hash (§8.7, §12.7) | section 7's **Code that crosses.** | *What the Design Notes Argued*, *Code Travels Only With a Spawn* |
| 2 | How busy a node is: the measure, the telling, the rows held and the pick | `Peer.computeAnywhere` runs on the less busy of two peers, and `Peer.utilization` answers (§8.7, §12.8, E.27) |  | *Placing Work by Name*, *The Placement Proposals Swept* |
| 3 | The carrier: its keys, its floor, its own acceptor and port map | A node connects only to a listed key, on one floor (§8.7, §12.5) | its keys and its floor: what the argument assumes of a peer, section 7's **What is not argued.**; its acceptor and its port map hold no claim | *The Nodes' Reasons, Kept* |
| 4 | The gateway, a worker for each peer, and the seventeen frames | What a message cannot do on a peer is done there in order, and the runtime's own processes wait on no peer (§8.7, §12.6) |  | *The Nodes' Reasons, Kept* |
| 5 | The eight system processes | Each system module is answered by a process the runtime starts (§8.2, §12.1) |  | *Ambient Sys, Five Principles* |
| 6 | A load's evaluator and its settler | A load evaluates its bindings outside its caller, and is whole or undone however the caller ends (E.28, §11.2) | every message fits its mailbox (6.4) | *The Argument's Four Decisions* |
| 7 | A full table and the limit of open files, answered | At a limit of the host's a request answers a value, a delivery faults its recipient, and the end can still run (§7.4, §12, §12.5) |  | *A Node's Limits*, *The Carrier's Acceptor at a Full Table* |
| 8 | A restart told to its restart monitors and waited for, on other nodes too | A `Down` with `Restarted` reaches its watcher before anything the new run sends (§6.9, §8.7, §12.6) | section 5's **Faults, kills and restarts.** with section 7's **What crosses.** | *The Check Stays a Process* |
| 9 | The end's wait for the subscribers of `Os.subscribeTermination` | Each subscriber is told and waited for before the program ends (§8.6, §11.2, E.23) | no process runs after the end (7) | *The Check Stays a Process*, *A Termination Ends a Stalled Flush*, *The Job Halts Without the Host's Flush* |
| 10 | The check of what foreign code sends: a process for each address that crossed | A message foreign code sends to an address it was given is of the mailbox's type, or faults its receiver (§8.4) | every message fits its mailbox (2, 5) | *The Check Stays a Process* |
| 11 | The process kept for an adapted address on the node that made it | An adapted address works from any node, its function applied where it was made, a peer's messages in order (§6.5) | every message fits its mailbox (7) | *The Check Stays a Process* |
| 12 | A reload of `ernest.conf` at the hangup | A node's peers change while it runs (§8.7, §12.5) |  | *A Node's End and Its Reload* |
| 13 | The deadlock look, and what each process marks for it | A program in which nothing can deliver faults with `deadlock`, and its report lists who waits (§8.6, §12.4) |  | *Deadlock Detection Distinguishes Idle Server From Deadlocked Program*, *The Sitting on §8.6's Bookkeeping* |
| 14 | What a node holds of code and lets go, and the host's limits counted | A session's units and a test run's go, and a node says when it nears a limit of the host's (§10, §11.2) | a process's code stands while it runs (7) | *Lean at the Limits*, *A Purge Needs Sight* |
| 15 | A node's end told to each peer and waited for | A peer says `ended` and not `lost`, and what was placed before the word crossed (§8.7, §12.6) |  | *MVP 3.1 Read*, *A Node's End Waits for No Send* |
| 16 | A session's screen and a session's own processes | What a session's processes write goes to its shell's screen (§11.2, §12.1) |  | *The Attached Shell's Sentences* |
| 17 | The record of a waiting call: the caller's mark, the callee's row and the note on its node | A restart ends every call waiting on it, and `Process.status` and a deadlock's report say who waits on whom (§6.6, §6.9, §8.7, E.21) | every answer fits its call (4) | *The Sitting on §8.6's Bookkeeping* |
| 18 | A process for each delivery through a wrap, acting for its recipient | A wrap that does not finish holds up no other delivery, and what it opens is its recipient's (§6.5, §6.9, §12.9) | every message fits its mailbox (6.3) | *The Check Stays a Process* |
| 19 | A restart a supervisor asks for, taken at the child's next wait: a priority message, and a count of the asks and a numbered ask through the reference a call's wait or a sleep takes it by; a read's or an accept's wait that takes it, standard input's among them, tells the callee | A supervisor restarts a child's siblings in place, a call's wait and a sleep cost the same whatever waits in the mailbox, and a read or an accept the restart leaves takes nothing (§6.9, §10, §12.1, §12.9, E.18, E.22, E.23) | section 5's **A fault met at a receive, a restart at a wait.** | *A Sibling Restarts at Its Next Wait*, *A Call's Wait Is Marked, Decided*, *A Wait a Restart Left Is Dropped*, *A Line Read for No One* |
| 20 | The terminal's claim, its reader and its holder | One terminal is read as keys or as lines, and is given back as it was found (§12.1) |  | *`Keys`, and Who Owns the Terminal* |
| 21 | A fault's trace: twelve lines, the runtime's frames left out | A trace shows the program's frames (§7.3, E.21) |  | *Every Fault Carries a Trace* |
| 22 | A resource's process owned by its opener | A socket, a listener, a running program and an open file end with the process that opened them or was given them (§6.9, E.17, E.18, E.23) |  | *Who Owns a Process*, *A Process Owns What It Opens* |
| 23 | The lock on `ernest.pid` | One node to a directory, and `ern stop` returns once the node has ended (§11.2, §12.5) |  | *MVP 3.1 Read* |
| 24 | A fault that stands in a mailbox and is met at the `receive` that reaches it, or as its process's function returns | A fault in an adapted address's function, and a bad message's, is its target's (§6.3, §6.5, §7.3, §8.4) | every message fits its mailbox (2, 5) | *The Check Stays a Process*, *A Call's Wait Is Marked, Decided* |
| 25 | A compute's process on the peer and its fault carried to the caller | A fault in the function a compute runs is the caller's, with its trace (§8.7, E.27) | section 7's **What crosses.** | *Placing Work by Name* |
| 26 | The reaper and a row for each process | A `Down` and a fault's line name the spawn site, and `Process.live` lists the program's processes (§6.9, E.21) |  | *Supervision Stays in the Reaper*, *Spawn Keeps Its Wait* |
| 27 | A socket's writer, its closer and the closer's waiter, and the runtime's transport under `ssl` | A write that waits holds up no read, `Tcp.close` answers once the bytes a socket took are sent, or dropped at a bound, a far end reads the close straight after the last byte, and what arrived unread is dropped and resets nothing (E.18) |  | *A Node's Own Processes at a Full Table*, *A Close Answers Once Its Bytes Are Sent*, *The Transport Module and What Has Arrived*, *The Waits `Test` Lacks, Decided* |
| 28 | The runtime's own lines: a line that waits for standard error, and the sayer of lines said later | None of the report's: the order of the runtime's lines among a program's output is promised nowhere |  |  |
| 29 | A listener's workers, the watch of each accept's caller, and the close that waits for its end | An accept whose caller has ended or restarted takes no connection, and `Tcp.closeListener` answers once the listener has ended, each accept it held answered or dropped first (E.18, §6.9) |  | *`Tcp`, Measured, and the Refusals Gone*, *The Two Closes Answer*, *A Wait a Restart Left Is Dropped* |
| 30 | A capture's collector | `Test.capture` takes what its caller's chain writes, and writes it back where the caller ends first (E.24) |  | *A Case's Standard Error* |
| 31 | The killer: every kill through one process | A kill ends the call its victim waited in, and needs no room in a full table (§6.9, §12.9); a case's end and a refused load, one kill of every process a look found, leave none to fault with `callee was killed` (§11.2) |  | *The Sitting on §8.6's Bookkeeping*, *A Node's Limits*, *A Fault the Case's End Causes, Built* |
| 32 | The helper `ern_exec` | A program `Os.start` started has its pipes or its terminal, its signals and its process group, which ends with it (E.23) |  | *`Os.run` Runs Through a Helper in C* |
| 33 | A courier for each subscription to keys and to faults | A subscriber's keys and reports arrive in order, and a wrap that does not finish delays no other subscriber's (§12.1, E.21) | every message fits its mailbox (6.3) | *The Check Stays a Process* |
| 34 | A restart cancels what the old run asked for | An alarm, a monitor and a subscription of the old run, with what is on its way, reach no new run (§6.9) | no process runs after the end (7) | *A Restart Begins Afresh* |
| 35 | `Process.run`'s second process, `Process.runEach`'s one beside its runners, and the mark of an expected fault | `Process.run` and `Process.runEach` answer a fault as a value, and `Test.faults` keeps its fault from every report (E.21, E.24) |  | *A Worker's Value or Its End Built*, *Ask Every One, Wait for All, Built* |
| 36 | The launch's tag in an adapted address | An adapted address an earlier run made is dead, its function not applied (§8.7, §11.2) | a process's code stands while it runs (7) |  |
| 37 | The supervisor's two processes | A group keeps its children across its supervisor's restart, and ends them in order at its death (E.22) |  | *A `Supervisor` in the Standard Library, and `fault`*, *The `Supervisor`'s Shape* |
| 38 | The moment each resource opened, in its row, and the restart's word to each socket and running program the old run opened | A restart ends what the old run opened and gave to no other process, a give the process sent before it taken first, and the new run begins once each has ended (§6.9, E.17, E.18, E.23) | section 5's **Faults, kills and restarts.** | *A Restart Ends What Its Run Opened, Decided*, *A Restart Waits for What It Ends* |
| 39 | `Test.reaches`'s tracer for each wait, and the router's one trace session for the node | `Test.reaches` asks again only where the host stopped running a process, its trace reaches no program's mailbox and no new run, and its own reads never make a process that waits `Running` (E.24, §6.9, §12.9) |  | *The Waits `Test` Lacks, Decided*, *The Waits `Test` Lacks, in the Report*, *A Held Process in `Test.reaches`*, *A Wait Leaves Nothing Behind, Decided* |
| 40 | The reaper's answer to `Test.ends` with the deliveries of an end | Once `Test.ends` answers `Passed`, a message the caller sends a watcher arrives after the watcher's `Down` of that end (E.24, §6.9) |  | *The Waits `Test` Lacks, Decided* |

The rows stand on five decisions of the language. Code runs on a peer that never held it. A resource of the library's is a process with an owner. Nothing is silent at the host's edge. A restart keeps its process's address. A function applied on a message's way may wait. A simpler Ernest would come from one of the five, and not from a mechanism.

## What the runtime does not do

It makes no scan on an operation's path that grows with other processes' work:

- a restart reads its own rows;
- a socket or a program that drops a read for a restart reads the reads that wait on it, as standard input does at each read it takes;
- a kill reads its victim;
- the look reads every process and every checker only when nothing else can deliver;
- only an end the host gives reads every row of its kind, a caller's every pending call and a delivery's every delivery.

It keeps no cache without a rule for letting go: a launch reads the host's facts again (E.23). It routes around no defect of the host. What the host does not signal, a port's queue emptied, is waited for through the host's own busy state and not polled (§12.1; the log's *Built* paragraphs on the fixed waits).
