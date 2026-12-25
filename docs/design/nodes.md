# Ernest's Nodes: Design

Status: the nodes' design note, which changes when the carrier, the gateway, the peers' workers, the notes or the processes kept for addresses do; the code table and the exchange are [`code.md`](code.md)'s. It is not a proposal, and not authoritative. The report states what a program is promised of nodes, in §6.5, §8.3, §8.7, §11.2, §11.3 and Appendices C and E.27, and what the carrier does, in §12.5, §12.6 and §12.8. This note states the shape the runtime keeps those promises by, as it stands.

A line here is a shape a reader must know to change the component without breaking a promise. What one function does is never here: it is the code's. The module map and the tables are [`architecture.md`](../architecture.md)'s, and the runtime's own bookkeeping is [`runtime.md`](runtime.md)'s. The reasons are the log's, named at each line. How the design was weighed is the log's, *The Nodes' Reasons, Kept* and *What Other Systems Taught the Nodes* among its entries; the proposals it came from stood under `docs/proposals/nodes_and_code/` until 2026-10-24. Where the code and this note differ, the code is what is built and this note is corrected.

## The rule

Two nodes are two files and one connection. What passes between them is the host's distribution carrying the host's terms, so a message between nodes costs what the host's send costs. The runtime adds its own frame only where the receiving node must do something a message cannot, such as start a process, apply a function, record a wait or carry code (§12.6, *What passes*).

Nothing is initialized, evaluated or loaded because a peer asked, beyond the code a spawn or a compute carries. A binding is its node's own, and a bare node runs what it is sent and nothing else (§8.7, §12.7; the log's *The Module Peer*, *What the Outline Asked*).

A shell of another build than the node's has its code carried this way (the log's *The Shell Attaches as a Program Spawns*). The node holds the shell of its own build from its start (the log's *A Node Holds the Shell*).

A node trusts a listed peer whole and no one else: the list of peers is the whole of the trust, and a peer that may spawn may run anything (the log's *The Carrier*).

## A node

What a node is, and its family of addresses, are the report's (§8.3, §11.3; §12.5, *Its configuration*). Its name on the carrier is a constant at the digest of its public key, written as two labels of 32 hexadecimal digits (`ern_carrier:host/1`), and names no network address. The node's own port map, `ern_epmd` in place of the host's, answers a dial from the configuration. So no port mapper runs. Connections are never transitive, by the boot flag `-connect_all false` (§12.5, *Connections*; the log's *The Carrier*).

The carrier is the host's distribution over TLS 1.3, each side with a certificate whose subject is the same for every node, with what hurts in the host's distribution turned off. The handshake's verification is `ern_carrier:verify/3` and the cookie is `ern_carrier:cookie/0`'s; whom the one accepts and what the other is the digest of are §12.5's (*Connections*).

The carrier's distribution module is the node's own, `ern_tls_dist`, whose acceptor is the node's and whose every other function is the host's TLS one (`inet_tls_dist`), over the node's family of addresses. The acceptor takes each connection itself before it makes the connection's process, so that a spawn it cannot make closes that connection and leaves the acceptor accepting.

Each later step that needs room closes the connection the same way: the host's TLS, its handshake and the handshake's timer. The node says so, naming the connection's address before the TLS handshake gives the key and the peer after it (§12.5; the log's *The Carrier's Acceptor at a Full Table*).

At the limit of open files the acceptor tries again once a dial's time has passed, since the host signals no file freed. A dial is the host's alone, so a dial from a full table is not the module's to refuse.

The acceptor speaks `net_kernel`'s side of a connection as the host's guide to a carrier states it, the ERTS User's Guide's *Alternative Carrier*. It rests on three things of the host's that the guide does not promise. The first is `inet_tls_dist`'s exported functions over a family of addresses and its server's options. The second is the messages the host's TLS acceptor and its handshake trade, `{Acceptor, controller}` among them. The third is `net_kernel` passing the answer of `accept_connection/5` to the acceptor unread, which lets the module answer `limited` where the guide asks for a process. A new OTP is read against the three, and the acceptor's tests at a full table hold them.

The flags the host boots with are the carrier's, among them the limits of processes and ports that `limits` names, `+P` and `+Q` (`ern_carrier:boot_flags/1`; the log's *Two Nodes on One Machine, Built*, *A Node's Limits*). Where the words of an `ern run`, `ern test` or `ern shell` hold `--config-dir`, the launcher starts the host once before the node's own start, to ask the carrier for them. Every other job starts the host once, `ern config`, `ern reload` and `ern stop` among them, which make no node.

That first start checks the directory as the node's start does, its modes among it. It makes a missing `certificate.pem` from the key, since the TLS options name the file on the host's command line. `ern reload` and `ern config --peer-dir` read the directory and make none (§11, §12.5; `ern_node:read/2`).

The lock on `ernest.pid` is the runtime's helper's: it holds the file locked until the node's process has ended, and removes it, where the path still names it, before it lets the lock go. The helper watches the process by the operating system's own call for it (§12.5, *Its start*; §11.2; the log's *A Lock Held to the Process's End*). Where the host has none, a Linux without `pidfd_open` or a system the helper has no watch for, the helper's `k` frame names the system's name and release, and the node refuses to start (`ern_os:locked/2`).

A node starts the host's measures its file names. It starts its listener once its bindings have their values, so that nothing of a peer's arrives before them (§8.5, §8.7, §12.5; the log's *The Carrier*, *The Module Peer*).

A carrier that cannot start ends the node there, before `main`, as a job that cannot start. The end tells the subscribers of `Os.subscribeTermination` and waits for them, as any end does. Then the job says the carrier's line (§12.5, §8.6, §11.8; `ern_rt:refused/1`; the log's *The Shell's Own Node*, *The Release Review Before 0.7.0*).

Each start of a node has a number, which the node's port map draws (`ern_epmd:register_node/3`) and the host puts in every address. So an address of an earlier start is dead on arrival (§8.7, *Addresses*).

A node that ends stops by `ern_carrier:depart/0` (§8.7, *Its start and its end*; §12.6, *A node's end*). The host calls a process gone at once, though its exit may still place a message or a `Down`, and the node waits for no such exit. So the halt drops what is not yet placed (§8.6; §8.7, *Messages*; the log's *A Node's End Waits for No Send*). A peer that connects after the list of connected peers is read is told nothing.

A reload, which the hangup signal asks of the carrier (`ern_signals`), reads the directory the node started with. It does so whatever the working directory is since, which a doc example's run may have set (§11.2). A missing certificate is made once the key is found the running node's, and a changed `limits` is checked (§12.5, *A reload*; the log's *A Node's Limits*).

The lines a node says of its peers, one each on its standard error, are the carrier's (§12.5, *What it says*; §11.2). They are said by `ern_carrier:say/1`, and by `say_later/1` for the gateway, the checks of a peer and a reload, which wait on no stream (the runtime's note's *The process model*). Each is written as a fault's line is: to the launch's standard error process while it takes such lines, and to the job's error device while none does.

An attached shell's own node says no line of the end or the loss of the node its session runs on, which the shell's own line says. The shell's job puts that node's name on the carrier once, as the shell's own node starts (§11.2 *The attached shell*; `ern_carrier:attaching/1`; the log's *The Attached Shell's Own Node, Quiet*).

## The gateway and its workers

A node has one gateway, a registered process that takes every frame of the runtime's from every peer from the node's start, so that the frame which opens a connection finds it. It reads some frames itself and hands the rest to a worker for the sender's node (§12.6, *What passes*; §8.7, *Calls*). Those it reads itself are:

- a call's two notes, which it records;
- a compute's frame, which it records as the call's first note and hands on to the worker;
- a utilization, which it answers with the node's measure, or the number the program set where one is, and with the interval of its tellings where it tells the asker (Appendix E.27, *A utilization*);
- a telling, which it holds with the moment it came and the teller's interval;
- a node's end, which it records against the loss to come;
- the exchange's four frames, which it hands to the exchange's process.

A worker is one process for one peer across the losses of that peer's connection. It is made as the connection opens, which the host tells the gateway before any frame over it, so that no frame waits on a spawn. A connection the full table leaves no room for a worker is closed as it opens, and the node says so (§12.5, *Its configuration* and *What it says*).

A worker applies the frames in the order they came. It runs the loss once it has read every frame that came before it, and it reads the frames that come after the connection is opened again (§6.4).

A worker that has run a loss, and whose connection has not opened again, asks the gateway to end it once it holds no frame, no process kept for an address and no restart's deliveries. It asks by `{idle, Node, Worker, Taken}`, `Taken` the count of what it has taken from the gateway: each frame, each loss and each connection opened again. Where the gateway has handed it no more than that, the gateway answers `stop`, at which the worker ends. So no frame handed meanwhile is lost (§6.5; the log's *The Runtime's Own Processes*, *Kill Darlings* on the kept process).

A frame the peer's worker cannot read is faulty, and the node ends the connection; a message to the gateway that names no process of a peer names no connection, and is dropped and said.

The gateway is the teller too. While the node lists peers it keeps one timer of its own, armed from the interval. Each time the interval has passed it sends a telling to every connected peer with no dial, so that a telling never opens a connection (the log's *Placing Work by Name*).

The gateway waits on no peer. What it sends a peer itself goes by the host's `nosuspend`, so what the host would hold, the peer's buffer being past its limit, is not sent. A telling is stale by the next one, so one not sent is the right answer. Every other process that serves the whole node sets `async_dist` instead (Appendix E.27; §8.7, *Messages*; the log's *What a Full Buffer Holds*).

A node ends a connection at three places: a frame it cannot read, a reload that removes a peer, and the refusal at a full table. Each asks the host by `net_kernel:async_disconnect/1`, which sends the connection's process its exit and waits for nothing. The host's `erlang:disconnect_node/1` waits for that process's end in the host's process of the node's connections, which a process that stands in a send to a full socket holds without limit ([`otp_bugs.md`](../otp_bugs.md), report 26). The connection ends when the host closes it, and until then the peer's frames are served (§12.5, *A reload*; the log's *The Disconnect Waits for Nothing*).

Other processes of the runtime's serve the whole node and send a peer a signal of their own. They wait on no peer either: the killer, the reaper and the exchange's process each set the host's `async_dist`. What one of them sends a peer is placed in that peer's buffer whatever it holds, and is taken by the peer or dropped at the loss. The host counts nothing they place against the buffer's limit, so a program's `send` waits as §8.7 has it.

Each of the three sends a peer one signal for one operation of a program's or one frame of the peer's, and never a stream of its own making:

- the killer sends a call's second note;
- the reaper sends a monitor, a demonitor, a call's second note and, to a compute's caller, how the compute's process ended;
- the exchange sends its frames, each answering a frame of the peer's.

A test holds the list of the three to the code (§6.9, §8.7, §12.7; the log's *The Runtime's Processes Wait on No Peer*).

A peer's worker sets the flag around one send alone: the fault it sends an adapted address's process where the full table left no room for the process kept for the address (`ern_rt:kept/1`). That process may be on a third node, whose full buffer would hold the worker, and its own peer's frames behind it. Every other send of a worker's that leaves the node goes to its own peer (§6.5, §12.5; the log's *What a Peer's Worker Waits On*).

The frames are seventeen, listed in the runtime's note and in §12.6's *What passes*, and a test holds both lists to the modules that read them (`test/ern_docs_tests.erl`, `runtime_frames_test`). Everything else that crosses is the host's: a message straight into the mailbox, a monitor and its `Down`, an answer through an alias, a sign of life, the handshake. A `kill` of a process of another node is a frame to that node. That node carries it out as its own kill, suspending the victim, reading its call and ending it (§6.9; the runtime's note, *A call, a restart, a kill*).

## A loss

When a connection is lost is §8.7's (*A loss*) and §12.6's. The detector's tick, the dial's seven seconds and the buffer's limit are boot flags, which `ern` sets the same on every node, and none is in `ernest.conf`. The dial's time is stated once, in `ern_carrier:dial_ms/0`, which the shell asks.

Each node is told of a loss by its own host, as `nodedown`. The gateway watches nodes of every kind, since a node without a listener is hidden to the host. It hands the peer's worker the `nodedown` as `{lost, Order}`, `Order` the place among the node's moments at which the gateway learned of the loss. The worker runs the loss after the frames that came before it.

The host says `nodedown` once it has closed the connection. Where the socket holds nothing the peer has not taken, it closes the connection at once after the detector's decision. Where the socket is full, it closes it about ten seconds after the decision, a time of the host's own TLS (§12.6; the log's *A Connection That Cannot Drain*).

The reaper gives the loss's `Down` for each monitor on the peer's processes, as the host ends the reaper's own monitor of each process with `noconnection`. Before a process's `Down` it ends each delivery of `Restarted` for that process not yet placed (*A restart*).

A spawn's wait that began before the loss ends with it, told apart by the moment its row was written in the gateway's ordered table of spawns (`ern_spawns`; §8.7, *A loss*). The wait for the peer's answer to a find, a compute, a utilization or a restart ends by its waiter's watch of the peer's gateway (the log's *The Nodes' Reasons, Kept*, *The Runtime's Own Processes*).

What a new dial over a connection believed alive does, and how a connection is opened again, are §8.7's (*A loss*).

The busy limit of the host's buffer for a peer is `ern`'s, 1 MB (`+zdbbl 1024`). A program's `send` is the host's plain send. That send places a message above 64 KB in fragments of 64 KB while less than the limit waits, and then suspends its sender, with any fragments not placed. By the host's code the sender goes on once less than half the limit waits, which no probe has shown. So the wait of §8.7 is the host's and nothing of the runtime's (§8.7, *Messages*; the log's *The Outside Reviews Read* and *A Message Is Placed in Parts*).

A process's exit is the host's too. It first tells the monitors of its own node, and then finishes a send the process had begun, waiting at the buffer as the send did. Last it tells the monitors of other nodes one after another, each `'DOWN'` waiting at a busy buffer as a send does.

Where the exit's reason is an immediate term, an atom among them, the host tells the monitors of other nodes before it finishes the send. The peer then gets the `'DOWN'` before the rest of the message. Every end the runtime gives a program's process but a return has a tuple for its reason (§12.2). A call's answer rests on that: it is not overtaken by its callee's `Down` (§6.9; §8.7, *Messages*). `ern_nodes_tests`' two tests of a killed callee's answer hold it (the log's *A Down Follows the Send*; `docs/otp_bugs.md`, report 25).

Every socket of the carrier has a linger of no time from its start (`ern_carrier:boot_flags/1`). Each dialed socket has it by the boot flag `inet_dist_connect_options`, which the host reads at each dial. The listener has it by `inet_dist_listen_options`, and each connection it accepts takes the listener's linger.

The linger of no time is kept for a loss: a socket closed at a loss drops what it still holds, as a loss drops what waited. A socket that lingered would keep its queue, and the peer would take messages after both nodes ran the loss (§8.7, *A loss*; the log's *A Connection That Cannot Drain*). The boot flag sets it before a connection is up, so it costs a refusal its last bytes, which a reset can drop before the refused peer reads them.

The job halts without the host's flush, so a node's end waits for no socket, a peer's or a program's (§12.6, *A node's end*; Appendix E.18; the log's *The Job Halts Without the Host's Flush*).

## Addresses

An address names its process for as long as the process lives, on whichever node, and is as good on a third node as on the one that made it. A loss does not end it, and an address of an earlier start of its node is dead (§6.5, §8.7, *Addresses*).

An adapted address holds its function, its target, its maker and the launch it was made in, `{adapted, Function, Target, Maker, Launch}`. The function is applied on the node that made the address, never where the message is sent from. So a function never crosses in a message, and a type that holds one stays bound to its node (§3.11, §6.5).

A message to an adapted address from another node is a frame to the making node. There the worker for the sending peer keeps one process for each address that peer sends to. It holds a `#kept{}` for each: the process, the worker's monitor of it and `handed`, the count of the messages handed to it and not yet applied. The worker hands the process each message in the order the frames came, `{apply, Message}`, and tells it to stop once none waits (§12.6; `ern_rt:kept/1`; the log's *The Runtime's Own Processes*).

A kept process acts for the address's target where the target is on this node. So what the function opens is the target's, and `Process.current` in it is the target. Where the target is on another node, the kept process acts for none (§6.5, §6.9).

Where it acts for none, a monitor its function makes is its own. A fault may then be given it, in that monitor's wrap or for a delivery the runtime had no room for. The fault goes from the process that gives it straight to the target, as a fault in the function does, and takes no message's place. The kept process names the target in its dictionary as it starts. The function runs on, and no order is promised between the fault and the function's result, as a check's fault has none.

No fault reaches a kept process from another node: its function receives nothing (§3.9), so nothing is sent to its address. A wrap's fault or a delivery's is made on the kept process's node (§6.5, §6.9; `ern_rt:faulted/3`; the log's *A Wrap's Fault Met in the Function Is the Target's*, *A Waiting Fault's Sentences, Read Cold*).

The launch's tag ends the address with the launch. So a later run of the same node drops what is sent to it, wherever its function would be applied (§6.5, §11.2; the log's *The Sitting on §8.6's Bookkeeping*). The next run of `ern test` over a directory is such a run. An address exposed to foreign code has a checker in front of it, which is the runtime's note's.

## Calls and computes across nodes

What a call's reply is is §12.6's (*A call*). The caller monitors the callee while it waits, so the callee's end and a loss both end the call (§6.6; §8.7, *Calls*).

A call to a process of another node sends that node a note that this caller waits. The note is a row of `ern_notes` beside the call's row of `ern_callees`, keyed by the caller's node so that a loss drops a peer's notes together. A restart in place reads every note that came before it and tells each caller `restarted`. A note comes before its request, but for a request through an adapted address made on a third node.

A call may end otherwise: its time runs out, it is answered from another node, or its caller ends. It then sends the second note, by which the node lets the first go (§6.6, §6.9, §8.7, §12.6; the log's *Calls Across Nodes*). So a note goes at an answer given on its node, the callee's restart or end, the second note, or the loss of the caller's node.

A compute's frame is the call's first note, and the process the peer starts is the compute's callee, with a row in `ern_callees` beside a call's. The function's value or its fault crosses back through the alias. The call's second note kills the callee where the caller gave up first. A fault once the first note has gone is the process's own, reported on the peer (§8.7 and Appendix E.27, *A compute*).

A restart reads the nodes it tells (§8.7, *A restart*) as the host lists the processes that monitor the restarting one (§6.9; §12.6, *A restart's frames*).

The node's worker for the peer asks the node's reaper to deliver `Restarted` through the restart monitors the reaper holds of the process. Once every delivery has ended, the worker answers by a frame to the restarting node's gateway. It waits for the deliveries in its own state, watching each, so the wait needs no process (§7.4, §12.5). So a wrap that does not finish holds up that restart and no frame of the peer's. The answer goes over the connection that stands and opens none, and the restarting node's worker hands it to the alias.

The host ends the reaper's monitor of the process at the process's end, a loss among the ends. The reaper then ends each delivery of `Restarted` not yet placed, before it gives the process's `Down`. The answer then reaches no alias (the runtime's note's *A call, a restart, a kill*; the log's *The Release Review Before 0.6.0*, its decision K3, and *No Restarted After a Death*).

A late answer finds the alias let go and is dropped (§12.6, *A restart's frames*). The restarting process watches the peer's gateway while it waits. So a loss ends its wait, and so does the peer's end, which ends the peer's gateway. A node with no restart monitor of the process answers at once; its processes monitor it otherwise or wait for its answer (the log's *A Restart Told Across Nodes*, *A Restart Told Across Nodes, Built*).

## A spawn

What a spawn's frame and a compute's carry is §12.6's (*A spawn's frame*; §11.1), the function named as `ern_peer`'s `spawned()`.

The peer's worker looks the identity up in the node's code table. Where the node holds the function, the worker starts the process through the node's runtime or answers `NotLoaded(text)`. The process's row holds the peer whose spawn started it, and `text` is the words the gateway says of the spawn. Where the node lacks the function, the worker hands the spawn to the node's exchange. The answer goes back through the spawner's gateway, which kills a process no one waits for any more (§8.7 and Appendix E.27, *A spawn*; the log's *The Spawn by Hash, Built*).

A spawn's row in `ern_spawns` goes when its answer comes, when the spawner gives up, or at a loss of the peer's connection that the gateway learned of after the row was written. A monitored spawn's process waits on the peer until its spawner has made the monitor or has ended.

What the peer lacks of the function's reach the exchange brings, which is the code note's ([`code.md`](code.md)). A function typed at a shell, and the shell's own session, has a hash as any definition has, and crosses the same way. The session is the exception on a node of the shell's build, which holds it from its start and lacks none of it (§8.7, §11.2).

## Services and the pick

A service a peer may find is an offer. An offer is a row in `ern_offers` under the service's name and its message type's hash, and a row in `ern_offered` for the process whose address is offered. Both rows are kept while that process lives, and are never withdrawn. The reaper sees the end of a process the runtime started or opened, and watches for the end of any other. A second offer under a held name answers the holder, so that the caller may monitor it and offer again at its end (Appendix E.27, *An offer and a find*).

A find asks the peers `services` lists under the name through their gateways, in order, each given the time left. Each gateway compares the hash and answers the address, `NotOffered` or `OtherType`. A find ships no code (the log's *The Nodes' Reasons, Kept*, *The Service Named*).

A telling goes in place of the host's own idle tick where one would go. The gateway holds each peer's last telling in `ern_utilizations`, one row per peer by its name on the carrier, so that a peer a reload renames keeps its row. Each telling replaces the row and a loss drops it, so the table is bounded by the configuration (Appendix E.27, *A utilization*; the log's *Placing Work by Name*, *The Numbers Across Machines*).

A peer that tells answers an ask with its utilization and its interval. The process that asked holds the answer in the peer's row before `Peer.utilization` answers (`ern_peer:hold_answer/3`), so the table, which the gateway owns, is public. The gateway drops a peer's row at the loss, and an answer that came before the loss may be held after that drop. So the asker drops the row again where the peer is no longer in `nodes(connected)`. The host takes a connection out of that list before it sends the `nodedown` the gateway drops at, and holds a new connection's `nodeup` until it has sent it. So a drop before the hold is seen at the check, and a drop after it removes the row. A connection opened again between the answer and the hold keeps the answer until the peer's next telling (§8.7, §12.6, Appendix E.27).

Whether a node tells is `ern_carrier:tells/0`, false on an attached shell's own node alone. That node answers an ask with its utilization alone, which the asker does not hold (§11.2, Appendix E.27; the log's *The Attached Shell's Own Node, Quiet*).

Once a node's program's processes have died, and between two runs of `ern test`, the gateway's timer goes on so that the next run tells. Meanwhile the gateway tells none and answers an ask `Unreachable`. It reads that the program has ended from a row of the launch's, which the end writes before it ends the first process (`ern_rt:is_program_live/0`).

Once the processes have died, the reaper answers a peer's find, spawn or compute that the program has ended, so that none waits for the flush (§8.7, §11.2, Appendix E.27; `ern_rt:asked_of_run/1`).

The node's own measure is the processes running or ready to run, the one measuring left out, over its schedulers, read from the host's counters with no scan. The number a program set with `Peer.setUtilization` is a row of the launch's. It is told and answered in the measure's place until it is set again, and is gone with the run (`ern_rt:set_utilization/1`). A pick is a read of the held rows and a draw, a few microseconds and no frame.

## Costs

A message between nodes is the host's send. A spawn on a peer that holds the function is a frame and an answer, a few milliseconds on one LAN. The first spawn that carries code to a bare node is the slow one, most of it the host's compiler starting. It takes about 250 milliseconds on a machine of eight cores and 650 on one of two (the deployment guide's §3.4). Every spawn after it that carries code pays the exchange's own cost, under a hundred milliseconds for a definition of ordinary size (the log's *The Numbers Across Machines*, *What MVP 3.1 Costs, Measured*).

Three idle nodes exchange about 1.2 packets a second at the default telling interval, the tellings in place of the host's idle ticks and not beside them (the deployment guide's §3.2). A process kept for an adapted address costs its peer's messages one hop more on the making node, and nothing to any other process (§6.5; the log's *The Sitting on §8.6's Bookkeeping*).

A correct program's traffic makes no atom on a node but in three bounded cases:

- a spawn's or a compute's captures, which the host decodes before the identity is looked up;
- an adapted address made in a unit the receiver lacks;
- the name of a node not yet met.

A faulty peer can make any atom, which the trust in a listed peer admits (the log's *The Spawn by Hash, Built*).

## What the nodes' machinery does not do

It opens no connection in the background and sends nothing a second time. A message arrives once or not at all, and where one is dropped the connection is lost with everything that waited (§8.7, *Messages*). The machinery connects no third node through a second: that A knows B and B knows C connects A and C in no way.

The nodes' machinery evaluates no binding, runs no initializer and loads no module because a peer asked, beyond the reach a spawn or a compute carries. So a bare node's offers are what the processes spawned on it offer and nothing of its own. The machinery looks for no deadlock on a node, since a peer can reach it (§8.6). It keeps nothing for a peer it has lost but what §8.7 names, a node's end recorded against the loss and a worker that lives until it holds no frame and no kept process. And it names no node to itself: a program that must say where it runs is given the name by whoever spawned it (the log's *What the Feedback Left*, 2026-10-20).
