<picture>
  <source media="(prefers-color-scheme: dark)"
          srcset="../assets/ernest-combined-dark.svg">
  <source media="(prefers-color-scheme: light)"
          srcset="../assets/ernest-combined-light.svg">
  <img src="../assets/ernest-combined-light.svg" alt="Ernest" width="256">
</picture>

# Running Ernest

This guide is for the operator: the person who runs Ernest programs as *nodes*, reads what they write on standard error, and decides when to restart one. The nodes of this guide are programs started so that they talk with one another (section 1). The guide assumes nothing of the language beyond what a program's author tells the operator. It teaches what happens at the machine: the directories, the commands, the lines a node and its commands write, and the move each line asks the operator to make.

A node runs on the Erlang runtime, OTP, which this guide calls the host. The host picks a port, compiles and loads the code a peer sends, and counts the code it holds (section 4.2). `ern` is Ernest's one command, and the word after it names the job: `ern build` compiles a program and `ern run` runs it. This guide teaches `ern config`, `ern reload`, `ern stop` and `ern shell --attach`. A *process* in what follows is one of the program's processes, and thousands of them run inside one node. The node is one process of the operating system, with a few helpers from the host beneath it. A process's *address* is where the program sends it messages, and a `network-address` is where a peer is reached on the wire.

Chapter 8 of the language guide, [*Programming in Ernest*](language.md), says how a program is written to be found, placed and upgraded across nodes, and this guide does not repeat it. The rules are in [the report](../report/README.md), Ernest's definition, above all in §8.7, §11 and §12.

The commands of sections 1, 6.3 and 8 and the shell sessions of sections 5, 6.3 and 8 are run as shown each time Ernest is tested, with other directories and ports. The service manager's unit, the command that runs a node without a service manager, the configuration of section 2.1 and the `kill` lines are shown and not run. Each number quoted comes with the machine and the day it was measured on.

## 1. One node

A program reaches peers only where it is started with a configuration directory. `prog.erc` is the compiled program, which `ern build` writes. `ern run --config-dir dir prog.erc` starts a node with the peers `dir` lists, and `ern run prog.erc` starts a node with no peers (report §8.3). A program is built by the `ern` that runs it. `ern run` refuses a compiled form that another build of `ern` wrote, even another patch release, so the operator builds the program again with a new `ern` (report §11.2). The directory is the node's identity, and it is made once.

### 1.1 The directory

```console
$ ern config --config-dir /etc/counter/b --listen 0.0.0.0:8654
created /etc/counter/b
-----BEGIN PUBLIC KEY-----
MCowBQYDK2VwAyEA...
-----END PUBLIC KEY-----
```

`ern config` creates the directory and three files in it (report §11.3). Only the owner of the directory can open it. `private-key.pem` is the node's ed25519 key, readable only by its owner. `certificate.pem` is signed by the node itself, and its dates mean nothing to a node. `ernest.conf` lists nothing yet, and it tells the node to listen where `--listen` says, here at port 8654 on every interface. `ern config` prints the public key, which another node's configuration will list. Given a directory that exists and holds `private-key.pem`, it prints that key, changes nothing, and refuses `--listen`. It refuses a directory that exists and holds no key: `b exists and holds no private-key.pem`. Only `--peer-dir`, section 2.1, writes into a directory that exists. Where `certificate.pem` is missing, the node makes one from its key when it starts and when it reloads.

The directory is made for one machine and never copied: a copied key gives two nodes one identity, and a third node cannot tell the two apart. So the directory stays out of the program's repository and out of an archive of the repository. A node also refuses a configuration that lists its own key under `peers`, `a peer has this node's own key, and a node is no peer of itself`.

A node refuses to start from a directory, or an `ernest.conf`, that anyone but its owner may write, and from a private key that anyone but its owner may read or write. It says why and how to mend it: `/etc/counter/b/ernest.conf may be written by others than its owner; chmod go-w /etc/counter/b/ernest.conf` (report §12.5).

### 1.2 The configuration

`ernest.conf` is JSON, and Appendix C of the report shows it whole. Its entries, in the order an operator meets them:

- `listen`: the address the node's listener binds to, as `ern config --listen` gave it, and absent where `--listen` gave none. It is an address and a port. The address is the address of one interface, or `0.0.0.0` for every IPv4 interface, or `::` for every IPv6 interface. Port `0` lets the host pick one. At every start the node writes a line on standard error with the address and the port it listens on, `listening on 127.0.0.1:51204`. A node without `listen` does not listen and only dials; a bare node (section 3.4) must listen.
- `peers`: a list of peers. Each peer has a `name`, a `public-key` and a `network-address`. The operator chooses the name, and the program uses it. The `network-address` is `host:port`, and it is left out where this node never dials that peer. A host name is resolved at each dial, not when the file is read. `peers` are to a node what `authorized_keys` is to ssh: a peer listed may run any code on the node.
- `services`: a service is a process a program offers under a name. A program on another node looks up the name to get the process's address, and the lookup is a *find*. Under each service's name the entry lists the peers that may offer it, in the order a find asks them. A service not listed here is found nowhere from this node.
- `measures` and `utilization-interval`: what the node measures of itself, and how often it tells its peers how busy it is, section 3.
- `limits`: the most processes and ports the node holds, `processes` and `ports`, each rounded up to a power of two. A node without them has the host's own limits: a table for 1048576 processes and a table for 65536 ports or more, both reserved as the node starts. A small node, one of many on a machine, states smaller ones: `"limits": {"processes": 65536, "ports": 4096}` (report §12.5).

Two words recur from here: a node *listens* for connections from its peers, and it *dials* a peer when it opens the connection itself, at the address its configuration lists for that peer.

The node runs over one family of addresses, IPv4 or IPv6: the family of its listener, or IPv4 where it has no listener. A peer's address of the other family is refused when the file is read. The node checks the family of a host name at each dial, and the dial fails where the name resolves only to the other family.

The host's settings come from `ernest.conf` and the command line alone. `ern` starts the host without four settings that the environment would give it: the flags, the installation, the code path and the limit of ports, from `ERL_AFLAGS`, `ERL_FLAGS`, `ERL_ZFLAGS`, `ERL_OTP29_FLAGS`, `ERL_ROOTDIR`, `ERL_LIBS` and `ERL_MAX_PORTS`. The host writes no crash dump (report §11).

A file is refused before anything runs, with a line that names the fault, where it:

- is not JSON;
- names a field the node does not know;
- names a field twice;
- holds a number, whole or not, too large for the host to read;
- names a peer twice;
- gives two peers one key;
- lists this node's own key as a peer's;
- names a peer with an empty name;
- names a service twice;
- names, under a service, a peer the file does not list;
- gives `utilization-interval` a value that is not a whole number of at least one;
- gives `limits` a field other than `processes` and `ports`, or a value that is not a whole number from 1024 to 67108864;
- stands beside a `certificate.pem` that certifies another key or names another host.

Report §12.5, *Its configuration*, lists every refusal.

### 1.3 Starting, reloading and stopping

**Starting.** `ern run` with the directory and the program starts the node:

```console
$ ern run --config-dir /etc/counter/b --main serve /srv/counter/build/counter.erc
```

`--main serve` names the function the node runs first, its *entry point*: here `serve` of the file's module `Counter`. Without it the node runs the program's `main`. The process that runs the entry point is the *entry process*.

At its start a node computes the values of the program's top-level bindings, as any program does. The top-level bindings are the values a module binds with `let` outside any function. The node listens and dials only once all the bindings have their values (report §8.5, §8.7). At its start the node reads every module on its *load path*. The load path holds the directories the node loads code from, among them the program's root and every directory beneath it. `ern run` without a configuration reads only the modules the program uses. A node refuses to start where an `.erc` on its load path holds a module whose namespace differs from the one the file's path gives, as after a build from another source root. The refusal says `ern run: old/counter.erc holds Counter, not Old.Counter; remove it, or keep a build root outside the program's root` (report §11.2).

The node writes its process number to `ernest.pid` in its directory and holds the file locked for its life. A second node started from the same directory finds the lock and refuses. The `ern run` command, not a node, says `ern run: dir is the configuration directory of the running node N, which ernest.pid names`. The lock goes once the node's process has ended, however the process ends, and the file is removed with the lock. A file left behind, as when the machine itself stopped, is overwritten at the next start.

A program started without a configuration directory faults with `deadlock` where every process waits and nothing can deliver. A node started with one detects no deadlock, and in that state it keeps waiting until it is stopped (report §8.6).

**Reloading.** `ern reload --config-dir dir` sends the node the hangup signal, and the node reads `ernest.conf` again (report §12.5, *A reload*). An added peer is listed, and nothing more happens until the program reaches for the peer or the peer dials in. A program reaches for a peer by a send, a call, a find, a spawn or a compute, or by asking the peer for its utilization (section 3.2). A send is a message to a process on the peer, and a *call* is a send that waits for its answer. A spawn starts a process there, and a compute runs a function there for its value.

The reload handles each change it finds as follows:

- A removed peer, or a peer whose key changed, has its connection ended, and each of the two nodes treats the other as lost. The node says at once that the peer was removed, and serves the peer until the host has closed the connection. A peer that stands still makes the host close the connection later (section 2.3).
- A peer whose address changed keeps its connection, and the next dial uses the new address.
- A change to `measures` starts or stops the host's monitors that `measures` names, and a change to `utilization-interval` holds from the node's next report to its peers (section 3).
- A change to `limits` holds from the node's next start, and the node says so.

The node says `ernest.conf was read again` and a line for each peer added, removed or renamed.

`listen` and the node's key in `private-key.pem` cannot change while the node runs. The node refuses a reload that finds `listen` or the key changed, or that finds anything a start refuses, such as a file's wrong mode. It says `the reload was refused, and the configuration stays as it was: ...`, and the old configuration stays.

`ern reload` first reads the directory as the node would, making no certificate. Where the node would refuse the configuration, `ern reload` refuses it with status 1 and sends no signal. A changed `listen` or key is the exception: `ern reload` signals and exits with status 0, and the node alone refuses the change, saying so on its standard error. For a service manager that sends the signal itself, the form is `kill -HUP` by the number in `ernest.pid`. `kill -HUP` signals without reading, and the node itself then refuses what `ern reload` would have refused.

**Stopping.** `ern stop --config-dir dir` sends the node the termination signal, waits on the lock until the node has ended, and then returns (report §11.2). Termination is orderly, in three steps. First the node tells the processes that asked to be told of the end, its *subscribers*, and waits for each to answer, so that what a program keeps is written. While it waits, the node says `the end waits for 1 subscriber: Keeper.main`. Then the node writes out what its standard output and standard error hold, and waits until they have taken it. Last it tells each connected peer that it ends, and waits for each peer to answer, so that the peer says `ended` and not `lost`. Then the node exits. A peer that has fallen silent holds the end until it is lost (section 2.3; report §8.7, §12.6).

A second `ern stop` while the first waits is a second termination, which ends the node at once. A termination while the node writes out its output cuts the writing short, and what was not written is lost. The node still tells its peers, and a further termination ends it at once (report §8.6, §8.7). `kill -TERM` by the number in `ernest.pid` sends the signal a service manager sends when it stops a node, and does not wait.

Both `ern stop` and `ern reload` fail where no node runs from the directory. Where it holds no `ernest.pid`, since no node ran there or the node's end removed the file, `ern stop` says `ern stop: dir/ernest.pid: no such file or directory: no node runs from the directory`. Where the file is there and no node holds it, the line says `no node holds it` in place of `no such file or directory`. Because both commands fail where no node holds the file, no signal reaches a process that happens to have the number the file names. Each command refuses an `ernest.pid` that the user running it does not own, even where that user is the superuser. The refusal says `ern stop: dir/ernest.pid: is another user's, and names no node of this user's` (report §11.2).

A run started without a configuration directory writes no `ernest.pid` and is not stopped by `ern stop`. The run is one process of the operating system, the runtime named `beam.smp`, and `pgrep -f counter.erc` finds that process by its program. The termination signal ends the run as it ends any node.

### 1.4 Exit statuses and the two streams

A process *faults* when it meets an error it did not expect, such as a division by zero. A node exits with (report §11.8):

- 0 when its entry point returns;
- the status the program itself chose, where it calls `Os.exit`;
- 1 when its entry process faults or is killed, or the program exhausts the host's memory. The status is 1 too when a load would pass a host limit on code (section 4.2), or the node dials a peer with its own table of processes full;
- the termination signal itself when termination ends it, which a shell shows as 143 and a service manager counts as a clean stop;
- 141 when its output, a pipe or a file, can no longer be written;
- the hangup signal itself when its output is a terminal that has gone, which a shell shows as 129.

Standard output is the program's own; the node never changes it. Standard error is the node's. It holds every fault, as `the process <process.84> of Counter.main:75 faulted: division by zero`, and every line of section 7 that a node writes. It also holds, in the host's words, the host's warning of a module whose `on_load` function failed. A warning that repeats the last warning of that module is not written again. The host's reports of a module file it refuses are there too (report §11).

Where standard error is a file or a pipe, not a terminal or a service manager's journal (section 1.5), each line begins with its UTC time. The lines then make a log: `2026-10-13T14:22:11.836Z the peer a connected`. A host's report has the time on its first line alone (report §11.2). Lines a server writes with `Io.log` begin with their time where the node's own lines do. Nothing else the program writes is changed (report Appendix E.1). The two streams together are the node's record; keep both.

### 1.5 Under a service manager

`ern` has no mode of its own for a service manager: a node runs in the foreground, and the operating system's service manager starts it, restarts it and keeps what it writes. This unit for systemd, saved as `/etc/systemd/system/counter-b.service`, runs the counter's node as the user `counter`, the owner of `/etc/counter/b`:

```ini
[Unit]
Description=The counter, node b

[Service]
User=counter
ExecStart=/usr/local/bin/ern run --config-dir /etc/counter/b --main serve /srv/counter/build/counter.erc
ExecReload=/usr/local/bin/ern reload --config-dir /etc/counter/b
WorkingDirectory=/srv/counter
Restart=on-failure
TimeoutStopSec=90

[Install]
WantedBy=multi-user.target
```

A program that names packages reads its manifest from the directory it is started in, here the directory `WorkingDirectory` names. A program started from another directory is given the directory of its manifest with `--package-dir /srv/counter` (the language guide's §9.6, report §11.9).

`ern` runs the `erl` it finds on the path. systemd's path holds `/usr/local/bin` and `/usr/bin`, and no version manager's directory. For an OTP installed elsewhere, as kerl installs it, `[Service]` puts that OTP's `bin` first on the path: `Environment=PATH=dir/bin:/usr/local/bin:/usr/bin:/bin`, where `dir` is the directory OTP was installed in.

systemd keeps both streams in its journal, which stamps every line, and `journalctl -u counter-b` reads them. `systemctl reload counter-b` runs the reload. `systemctl stop counter-b` sends the termination signal and waits `TimeoutStopSec` for the orderly end, after which it kills what still runs. The unit's 90 seconds are above the time that a silent peer held the end in one measurement (section 2.3). Where the host takes longer, or a subscriber answers later, systemd kills the node before its end is done: its peers say `lost`, and what a subscriber had not written is lost. So a node whose subscribers are slow is given a longer `TimeoutStopSec`. `Restart=on-failure` starts the node again after a crash and after an `Os.exit` with a status other than 0, and not after `ern stop`.

Without a service manager, `ern run --config-dir b ... >> b.log 2>&1 &` keeps the two streams in one file, with only the node's own lines stamped. The node runs on once its terminal has closed: closing the terminal sends the hangup signal, and a node started with a configuration directory takes the hangup as a reload (report §8.6).

## 2. Two nodes

### 2.1 Listing each other

Each node is made on its own machine with `ern config`, and the two then list each other. Node `a`'s `ernest.conf` names `b` with `b`'s public key and address. `b`'s `ernest.conf` names `a` with `a`'s key, and with `a`'s address only where `b` is ever to dial `a`. A peer listed without an address is never dialed, and is out of reach until it dials in; a node that is to be reached must listen. Nothing is shared but the keys, by whatever means the operator moves text between machines.

```json
{
  "listen": "0.0.0.0:8654",
  "peers": [
    { "name": "b", "network-address": "b.example:8654", "public-key": "<b's key>" }
  ],
  "services": { "counter": ["b"] }
}
```

Two nodes on one machine list each other without an edit. `ern config --config-dir b --listen 127.0.0.1:8655` makes `b` on a port of its own, since the two cannot share one. `ern config --config-dir a --peer-dir b` then lists `b` in `a`'s file under the name `b`. It takes the key from `b`'s certificate and the address from `b`'s `listen`, writing `127.0.0.1` in place of `0.0.0.0` (report §11.3). `--peer-dir a` does the same the other way. `services` is written by hand, on one machine or two.

Where one node runs as a service's user and the other as the operator, neither can open the other's directory. The node that an attached shell starts from runs as the operator (section 5). For the service's node and the operator's node, the superuser makes both directories, lists each node in the other with `--peer-dir`, and gives each directory with its files to its user, with `chown -R`. A later `--peer-dir` into either directory is then run by that directory's user or by the superuser. Only the user who runs the service's node can `ern reload` or `ern stop` it (section 1.3).

### 2.2 The connection

Two nodes hold at most one connection, opened by the first operation that needs it and over TLS 1.3 with a certificate on each side (report §12.5, *Connections*).

A node accepts a connection only from a peer whose key its configuration lists, and only under the name that key gives on the wire. A node's name on the wire holds a digest of its key, and its certificate carries that name. A node therefore refuses a certificate that names a host other than the one the certificate's own key gives. A dialed node that answers with another listed peer's key is refused too, as happens where a listed key stands beside the wrong address. The dialing node then says `the peer c was refused: it answered the dial of the peer b`, and the answering node says nothing. Two nodes started from one copied directory have one key, and are one node to their peers (section 7's `replaced` row).

The refusing node says why, `a node with the key ... was refused: no peer has its key`, naming an unlisted node by its key's digest since it has no name here.

Connections are not transitive: `a` knowing `b` and `b` knowing `c` does not connect `a` and `c`, and the two nodes of each pair list each other.

Two nodes connect only where they stand on one *floor*: one major and minor release of `ern` on one major release of OTP, which the handshake proves before anything passes (report §12.5). A patch release stands on the floor of its minor, so `0.11.0` and `0.11.1` connect, and `0.11.x` and `0.12.0` do not. The node that was dialed says `the peer b was refused: it stands on another floor, another release or build of ern or another major release of OTP`. The node that dialed, `b`, says nothing and finds the dialed node unreachable, so read the standard error of the dialed node. Where each dials the other, both nodes write the refusal.

A build of `ern` that is no release stands on the floor of the digest of its own code, so two development builds connect only where they are the same build. Nodes of different builds of the *program* connect, and agree on the code they share by a hash of each definition (section 6). A *definition* is one function or type of the program. Its *hash* is a number computed from the names of the definition and its module, from what the definition does and from what it uses. A changed comment or layout leaves the hash as it was, and a moved or renamed module is new code (report §8.7).

The handshake proves the floor by its *cookie*. The cookie is the digest of the protocol's version, the version of the form (report Appendix H), the major and minor release of `ern` and the major release of OTP. For a development build it is the digest of the build's own code (report §12.5). The command line of every node carries the cookie, as `-setcookie` and the digest, which `ps` shows. The cookie is the same on every node of one floor. It is no secret and grants nothing: a connection is accepted by its key alone.

The node says `the peer b connected` as the connection opens, and `the peer b ended` when `b` stopped in order. Where `b` dialed anew while the old connection was alive, as after `b`'s restart, the node says `the peer b's connection was replaced by another from the same node`.

### 2.3 A lost peer

A connection is lost when the network breaks it, when the node's own detector finds the peer silent, or when a faulty *frame* arrives (report §8.7, *A loss*). A frame is one unit of what two nodes send each other. Any traffic is a sign of life, and a tick is sent where nothing else was sent for 15 seconds. A peer from which nothing came in four such intervals is found silent. The host states that this happens between 45 and 75 seconds after the last traffic. A peer that closes is found at once.

The node says that the peer was lost once the host has closed the connection. The host closes the connection at once, unless the node had sent the silent peer more data than the connection took in. In that case the host closes it later, at a time of its own and with no bound. In one measurement, the loss came 84.9 seconds after the last traffic (a machine of twelve cores, 2026-11-17).

The node says `the peer b was lost: it fell silent` or `the peer b was lost: it closed`.

This node shows the loss to the program as follows. Every process here that watches a process of `b` through a monitor gets a `Down` message with the reason `Unreachable`. A peer that stopped in order gives `ProgramEnd` instead (the language guide's §5.2). Every call waiting on a process of `b` ends, and a process waiting forever on a process of `b` faults. Nothing else ends.

A lost peer stays lost until it dials in, or until an operation reaches for it: a send, a find, a spawn, a compute, or a request for the peer's utilization (section 3.2). The connection is never opened again in the background. A dial that nothing answers is given up after 7 seconds.

When a process here restarts and a process of `b` monitors or calls it, the restart waits for `b`'s answer, at the latest until the loss or `b`'s end (report §6.9, §8.7). While `b` is silent, the restarting service is down: the line of its fault says `restarted` at once, and its new run begins at `the peer b was lost`. The host's protocol sets the time until the loss, and no setting of `ernest.conf` changes it (report §12.6, Appendix C). Nothing at this node shortens it. Meanwhile the operator looks at the network and at `b`'s machine, as section 7's table says.

A `send` to a process of a lost peer returns at once, unless 1 MB or more waits for that peer, counting the send's own message. The sender then waits until that backlog drains or the dial fails (report §8.7). A `send` to a peer that is silent and not yet lost waits the same way, until the loss. While a send waits so, a call, a find, a spawn, a compute or an ask of utilization towards that peer waits with it. Each answers only when the send's wait ends, even where its own time ran out long before (report §6.6, Appendix E.27). The message waits behind the dial, and is sent where the connection opens and dropped where it does not.

A silent peer can delay a `Down` for another node too. A process killed while its send to the silent peer waits is reported to watchers on other nodes only once the peer takes data again or is lost. The same may hold where a process of the silent peer monitors a process that dies while 1 MB waits for that peer. A call to that process from another node ends only once its watchers are told of the death. Watchers and callers on the dead process's own node wait on no peer (report §6.6, §8.7).

The move: look at `b`'s machine. If `b` stopped in order the line was `ended`, unless `a` connected while `b` was stopping. In any other case, `lost` means the network or the process. `b` restarting shows as `connected` again on `a`, or as `replaced` where `a` still believed the old connection alive.

## 3. Services and placement

The language guide's §8.1 and §8.2 say how a program offers a service, finds one, places a computation and sets its own utilization. This section is the operator's half: the entries that govern them.

### 3.1 Services

Under each service's name, `services` lists the peers that may offer that service, in the order a find asks them (report §8.7). A find asks the first peer listed, and where that peer holds the service, the find answers the service's address. Where that peer does not hold the service, or is unreachable, the find asks the next peer, and so on within the find's time. A find of a name not listed answers `Io.NotListed` without asking any peer. The order is the preference the operator gives the program, and a reload changes it live.

A service carries a hash of its message type, the type of the messages its process takes. A peer that offers the name at another message type answers `Io.OtherType`. The answer means that two builds of the program disagree on the protocol, which no retry mends. The move is to align the builds (section 6), or to tell the program's author that the service's message type changed while peers still find the service at the old type. A find answers the last failure it met, so a later peer's `Io.NotOffered` or `Io.Unreachable` hides an earlier `Io.OtherType` (report Appendix E.27).

### 3.2 How busy a node is

A node measures how busy it is on one scale: at 1.0 every scheduler is busy, below 1.0 there is room, and above 1.0 work waits (report §12.8). A scheduler is one of the host's threads that run processes, one for each core as a rule. The measure divides the processes running or ready by the number of schedulers, an instant reading and not an average.

A program may set the number itself, with `Peer.setUtilization`, when it knows its load better than the host does (the language guide's §8.1).

A node that lists peers sends each of them a *telling* of its utilization every `utilization-interval` milliseconds, and once as a peer connects. Where that entry is absent, the interval is 5000 milliseconds. The node that an attached shell starts from sends no telling, so a compute that names no node never runs there (report §11.2, *The attached shell*). The first telling is measured as the connection opens, while the processes that open the connection run, so a peer that just connected may look busy. The next telling measures the peer's own work.

Each node holds the last number heard from each peer. For a compute that names no peer, a program calls `Peer.computeAnywhere`, which draws two of the peers whose numbers the node may use and picks the less busy. A number older than twice the interval of the peer that sent it is not used, and a peer never heard from is not chosen. For a program that places work by its own rule, the language guide's §8.1 shows such a rule written over `Peer.utilizations()`.

The cost of the telling is one small frame per peer per interval, which replaces the host's idle ticks rather than adding to them. At the default interval, three idle nodes exchanged about 1.2 packets a second, on one machine of eight cores and across machines alike (2026-10-20). Each connection carried two packets a telling. A shorter interval buys fresher numbers for more frames; a longer one the reverse.

### 3.3 The host's measures

`measures` turns on the host's monitors of the machine, `cpu`, `memory` and `disk`. `memory` and `disk` each take the host's parameters `check-interval`, in milliseconds, and `almost-full`. For `memory`, the milliseconds of `check-interval` make a whole number of minutes. `cpu` takes no parameter (report §12.5). A program reads the monitors through the `Utilization` library (report Appendix G.4). The monitors do not change the number of section 3.2. No monitor runs where `measures` is absent, and a reload starts or stops them. Their cost is the host's, and Ernest adds nothing to it.

### 3.4 A bare node

`ern run --config-dir dir` with no `.erc` starts a bare node (report §8.7). It holds no program of its own. It evaluates the standard library, the modules that every Ernest program has and that a node holds from its start. Then it waits, listening for what its peers spawn and compute on it. The code it needs crosses with the first spawn or compute of each function (section 4). It offers the services that the processes spawned on it offer. A bare node is a worker that any listed peer on its floor can give work to by naming the node.

It must listen, or no peer could reach it. It has no entry point to return, so it ends in any other way a program ends, such as termination or an `Os.exit` in a process on it (report §8.6, §11.8). Its first spawn is the slow one: about 250 milliseconds on a machine of eight cores and 650 on one of two (2026-10-20). Most of that time is the host's compiler starting, and each later spawn costs what the exchange itself costs (section 4.1).

## 4. Code across nodes

### 4.1 What crosses, and when

Code crosses between nodes with a spawn and a compute, and nowhere else: not with a message and not with a find. The report calls the crossing *the exchange* (report §8.7, *The exchange*). When a program spawns a function on a peer that lacks it, the peer asks for the definitions of the function's *reach* that the peer lacks. The reach is the function and everything it uses, directly or through others. Each is known by the hash of its definition. The peer verifies each as it arrives, compiles them together as one host module and loads it whole before the process starts. Nothing compiled ever crosses, and no part of the module runs before the whole module is loaded.

A definition that arrived is kept, so the second spawn of the same function ships nothing. On one machine of eight cores (2026-10-13), a spawn whose code crosses costs about 7 milliseconds for one definition, 9 for five and 23 for twenty. There a spawn of a function the peer already holds costs a third of a millisecond. Across a wire to a machine of two cores (2026-10-20), the same spawns cost 17, 27 and 72 milliseconds, mostly in that machine's compiler. A spawn of a function that machine holds costs about a millisecond and a half, the wire's round trip.

Two things never cross. One is the value of a top-level binding a node evaluates, which each node computes from its own program at its start. The other is a host module that the program calls directly, through a foreign declaration, which a node finds on its load path. Where a spawned function needs such a value or host module and the node lacks it, the node does not start the spawn, and says so (section 4.3). A binding whose initializer is a *constant* (the language guide's §2.2) is evaluated nowhere, and crosses with the code that names it (report §4.6).

A shell attached to a node sends it a module's source as text, which the node compiles as its own (section 6.2); there too nothing compiled crosses.

### 4.2 What a node keeps, and when to restart

For as long as a node runs, it keeps every *unit* of code it loads, a unit being what the host counts as one module (report §11.2, *What a node holds*). A node's units are the modules of its build, the modules it was sent, and the modules that a program or an attached shell loaded into it. An input typed at an attached prompt makes a unit. The node lets the unit go as section 5 says, but what the unit added to the host's counts stays. The host counts what the units add in four tables it fills and never empties: module names, exported functions, defined functions and *atoms*, its interned names. Every new name in received code adds to them, and the host never gives an entry back, so a node that is sent new code without end slowly uses the counts up.

The limits are the host's: 65,536 module names, 524,288 export entries, 524,288 function entries and 1,048,576 atoms. When a count reaches four fifths of its limit, the node says so once: `the host has used 52429 of its 65536 module names, which it never gives back`. A load or a spawn of new code that would pass a limit ends the node at once, every process with it, as running out of memory does. It exits with status 1, and the host writes its own line, `no more index entries in atom_tab (max=1048576)`. The line at four fifths is the time to plan the restart below.

How fast the counts move is a question of how much new code a node is sent, not of how long it runs or how much work it does. A node that runs the same build as its peers is sent almost nothing.

The counts move on a node that developers spawn their edits onto, or whose program often loads new code into itself with `Code.load` (the language guide's §8.4). They move too where an operator often types at the node's prompt, each input a unit (section 5). Counted on one machine (2026-10-13), a small definition spawned costs one module name, about five exports, an atom, and a function entry per *lambda*, a function written in place without a name. So two hundred such spawns a day reach four fifths of module names after about 260 days. A program of twenty modules upgraded whole through `Code.load` reaches four fifths of function entries after about 416 upgrades.

The move is a restart at a time the operator chooses. A restarted node holds its build and is sent the rest again as its peers need it. Nothing is lost but what was in its memory, which a node never promises to keep.

### 4.3 The lines a spawn can leave

Where a peer asked for a spawn or a compute and this node did not start it, this node says so on its standard error. The line names the peer, the site in the program where the spawn is written, and what was lacking. Section 7's `was not loaded` rows give each line, what happened and the move.

The program on the spawning side sees each of these as a failed result, a `Left`. The `Left` holds `Io.NotLoaded(text)` for a lacking binding or host module, and `Io.Other` for the rest (report Appendix E.1). In `Io.NotLoaded(text)`, `text` holds the words after `was not loaded:`.

The rows are a selection. Report §12.5, *What it says*, and §12.7 name every line a spawn or a compute can leave, including a compute's lines and the exchange's time running out.

## 5. Looking in

**Attaching.** A shell attached to a node is the operator's window. `ern shell --config-dir ops --attach b` runs a session on `b`: each input is checked against `b`'s modules, compiled on `b` and run in a process there. The terminal, the history and the files the session reads stay with `ops`, the node the shell starts from (report §11.2, *The attached shell*). Every module of `b`'s build is in scope at the prompt. With `--attach`, `ern shell` refuses a program file, `--main`, `--load-path`, `--libs-dir` and `--package-dir`, since the program and the load path are the node's.

`ops` is a directory of its own, made with `ern config` and no `--listen`, since the shell dials in. `ops` lists `b` with `b`'s address, and `b` lists `ops` without an address. On one machine, `ern config --peer-dir` lists each in the other (section 2.1). Every peer `b` lists may attach to it, as every one may spawn on it. Where `b` runs as another user than the operator, section 2.1 says who makes the two directories.

**A session.** On section 8's `b`, whose counter `--main serve` started:

```
$ ern shell --config-dir ops --attach b
the peer b connected
Ernest 0.16.1, session 1. :help for help.
> :processes
Counter.serve receiving, 2904 bytes
> List.map(Process.live(), Process.status)
[Some(Process.Status(site = "Counter.serve", queued = 0, activity = Process.Receiving, memory = 2904))] : List(Option(Process.Status))
> Peer.peers()
["a", "ops"] : List(String)
> :browse Counter
Counter.serve() : Unit receiving Counter.CounterMsg
> :quit
```

`ops` says `the peer b connected` as the shell dials, and `b` says `the peer ops connected`. The shell prints each value with its type. `Peer.peers()` answers from `b`'s configuration. At the prompt, a binding of the program has the value it has on `b`, just as a function of the program called there runs on `b`.

**The processes.** `:processes` lists the live processes of `b`, each by its spawn site, what it does and the bytes it holds, a figure that differs from build to build. What it does is `running`, `receiving`, `calling` or `suspended`; here the counter waits for a message, and a process in `Clock.sleep` is `receiving` too (report Appendix E.21). After `calling`, the listing gives the callee's site, or the peer the callee is on, then `without limit` where no time ends the wait, and the seconds the caller has waited. After the processes, a line names each cycle of calls that wait without limit (report §11.2).

A process is `running` while the host works in it. When `b` lets code go, the host works for a moment in every process of `b`, so a process that waits can show `running` once. A process at work is `running` in listing after listing. A process that the host has paused is `suspended`, and so is a process whose `send` waits for a peer that takes no more (report §8.7, Appendix E.21).

`Process.live()` and `Process.status` answer for `b` at its prompt. Like `:processes`, `Process.live()` leaves out the processes the shell runs to serve any session, this one or another (report Appendix E.21).

No line of the node's standard error says how much memory a process holds; `:processes` shows each process's bytes (report §10). A process that waits holds what it no longer uses until it runs again or ends, so a server's idle connections can hold their last responses. Where a waiting process references a value that the host lets go, as a shell lets an input's values go, the host garbage-collects that process then. The bytes of a waiting process can therefore fall after an input runs.

**A site and its version.** The site of a process is the declaration its spawn is written in, with the line of the spawn: `Counter.main:75` for the counter that the tool of the second build spawns (section 6.3). The entry process, which no spawn starts, has the entry point's name and no line, `Counter.serve` above (report §6.9). A site carries the number of the version that spawned the process, fixed at the spawn. The site is plain for the build and the first load, and carries the number for a reload's version: `Counter$2.main:75` for that spawn in the module's first reload. A site of a process a session started carries the session, `$Session2.input 3:1`, in every shell's lines and on the node's standard error alike (report §11.2, *Faults*). A type carries its version's number too, where that version is no longer current (report §11.2, *Loading and reloading*).

**Output and faults.** The prompt shows the output of each process the session started, and the output of the node's program stays on the node's standard output. Every fault on `b`, the program's too, is said at the prompt of each shell attached to it and on `b`'s standard error. `:faults` lists those said since the session attached. A fault of an input's own process is said at its prompt alone. A fault's trace names each function by the name its program gives it, also in code that arrived from a peer. Where a peer spawned the process, the fault's line says `, spawned by the peer a` (report §11.2).

**Leaving, and a node that ends.** `:quit` leaves, as `C-d` on an empty input does, and the shell exits with status 0. What the session started stays on `b`: a process that an input spawned keeps running, and from then on writes to `b`'s standard output. Once the session has ended, an `Os.exit` in such a process ends the node; while the session runs, the `Os.exit` faults the process that called it (report §11.2). `b` says `the peer ops ended`. Several shells may attach to one node at once, each from a directory of its own, each a session of its own.

A session ends with its node. Where `b` ends, by `ern stop` or by its program's end, the shell says `the node b ended` under its last prompt and exits with status 0, as section 8's stop shows. Where the connection is lost, it says `the node b is lost` and exits with status 1 (report §11.8).

**An attach that fails.** It is refused with status 1 and a line that names why:

- `ern shell: the peer b is unreachable, or refused this node's key or its floor` where no connection opens or it is lost before the session starts;
- `ern shell: the peer b did not answer in time` where a connection opens and no session starts within twice the 7 seconds a dial waits;
- `ern shell: the peer b is not listed` where `ops` lists no `b`;
- `ern shell: the node b could not start the shell:` followed by the reason, where the session's root on `b` ends before the session starts.

Where `b` does not list the shell's key, `b`'s standard error says `a node with the key ... was refused: no peer has its key`.

**Another release, and what an attach costs.** The shell's code crosses to the node as a program's code does, so a node that runs another release of `ern` on the shell's floor runs the shell (report §11.2, *The attached shell*). A shell of `0.11.1` attached to a node of `0.11.0` then says `Ernest 0.11.1, session 1 on ern 0.11.0. :help for help.`, naming the node's release after its own. A node that could not compile or load that code answers `ern shell: the node b could not load the shell:` followed by its reason. A node on another floor refuses the connection, and says so on its own standard error, as section 2.2 says.

An attach takes as long as a shell started with `--config-dir` takes to start: about half a second on an idle machine of twelve cores, and longer under load (2026-11-08). A node holds the shell of its own build of `ern` from its start, so a shell of that build ships nothing to it. A shell of another build sends the node the code it lacks. The node compiles that code as it compiles any code that crosses (section 4.1), and holds it for its life. The first attach of that build takes up to about three seconds on that machine and eleven on one of two cores. The shell waits twice a dial's 7 seconds for it, so on a machine of two cores under load that attach may be refused as one that `did not answer in time`, as above. A later attach of that build ships nothing.

After an attach, `b` compiles and loads each input as a unit, and the unit adds to the counts of section 4.2. As report §11.2 says, where an input is not an expression and neither declares nor builds a function value, `b` lets the input's code go once the input's answer is in. An expression's code goes once a later expression replaces `it` and no input that the session keeps reads the expression's value. `b` also lets an input's code go when the session ends. A unit is kept while a process still runs its code, and a unit that declares a function or builds a function value is kept for the node's life. The host never gives its counts back.

## 6. Builds

### 6.1 Several builds on one floor

Nodes of different builds of a program connect, as long as they stand on one floor of `ern` (section 2.2). They agree on what they share by hash: a service names its message type by the hash of its definition, and a spawn names its function by the hash of its definition. A definition that did not change hashes the same in both builds (report §8.7).

A definition's hash covers the hashes of the definitions it uses, so a fix to one function changes its hash and the hashes of the functions that use it. Only the definitions whose hashes changed cross to a node that runs the old build. Two versions of a type are two types, and a service offered at one is not found at the other, which `Io.OtherType` says (section 3.1, report Appendix H).

Nodes on two floors never connect (section 2.2). A fleet moves to a new minor release of `ern`, or a new major release of OTP, in one of two ways. Either every node is stopped and started again on the new floor, or a second fleet starts beside the first, with directories of its own. Finds and placements then go to the second fleet, and the first fleet is stopped once nothing needs it.

Where `ern build` writes a new build into the directory that holds the running node's `.erc`, the build reaches the node at its next start and not before. Code reaches a running node from disk through `Code.load` (the language guide's §8.4), or through `:load` at a shell attached to the node. `:load` takes the node's own compiled form where the node's load path holds one (section 6.2). Put each build in a directory of its own, outside every other build's root, and point the service manager's unit at the one meant. A node refuses to start where its program's root holds an `.erc` of another namespace (section 1.3).

### 6.2 A fix from a shell

A fix reaches a running node from a shell attached to it (section 5). At the node's prompt, `:load` reads a module's source under the shell's source root. That is the directory `--source-root` names, or the working directory, since an attached shell reads no manifest. `:load` sends the source to the node as text. The node compiles the source as its own, or takes its own compiled form where its load path holds one built from that source. `:load` refuses a module of the node's own build. `:reload` compiles such a module again where its source has changed, and the module's next version is the one the node's prompts use from then on (report §11.2).

A running process keeps its code until a message of its own type hands it the new code. A fix therefore reaches only a service written to take that message, which section 6.3 sends at the node's prompt. The node keeps the code for its life (section 4.2), and a node restarted from the old build runs the old build again. The shell's `:help` lists its commands.

### 6.3 A service moved to new code

A running service is moved to new code by the program's own message, never by the runtime. The service is written to take a message that hands it its new function. A function of the new build lists the processes running the old function and sends each of them that message (report §6.10, Appendix E.28). The language guide's §8.4 says how a service is written to take that message; the operator calls the new build's function at the node's prompt.

The example `examples/upgrade/` is one module, `Counter`, in two builds. The first, [`v1/counter.ern`](../examples/upgrade/v1/counter.ern), is the counter alone, which section 8 starts on the peers. The second, [`v2/counter.ern`](../examples/upgrade/v2/counter.ern), is the counter with a new loop, `countAloud`; a function `moved`, which moves the counters of its node to the new loop and answers how many it moved; and a tool. A shell attached to `b` from `ops` (section 5) moves a counter of the first build that section 8 starts on `b`. The operator runs the shell from `examples/`, with the second build's directory as its source root:

```
$ ern shell --config-dir ops --attach b --source-root upgrade/v2
the peer b connected
Ernest 0.16.1, session 1. :help for help.
> :reload
Counter, compiled again
> Counter.moved()
1 : Int
> Counter.moved()
0 : Int
> :quit
```

`:reload` finds that the source of `b`'s `Counter` has changed, and `b` compiles the second build from the text the shell sends. `Counter.moved()` runs on `b`, and the shell prints its value with its type. Inside `moved`, `Code.running` lists the processes running the old loop, `count`, by the loop's name and message type, which both builds write alike. Here the list holds the counter that `serve` started. `moved` sends each the `Upgrade` that hands it `countAloud`. Called again once the counter has taken its `Upgrade`, `moved` finds no process on the old loop.

The tool, the second build's `main`, makes the move from a node of its own, for every peer at once. It moves a counter of its own first. Then the tool spawns a process on each peer. The process moves the peer's counters and tells the tool how many, and the tool writes one line for each peer. The spawn carries `countAloud` to a peer at the first build, which lacks it and keeps it. Section 8 runs the tool. For a peer where the tool could not start that process, the tool writes a line with the failure, `c: unreachable`. For a peer lost before its process told, the tool waits five seconds and writes `c: no word of the move`.

A service under `restarting`, started so that the runtime restarts it at a fault, stays on the new code only until its next fault. The restart then runs the function the service was started with, the old code (report §6.9). Such a service takes new code as a new service, started when the new build's binding is evaluated. That happens at `Code.load`, the program loading a build into itself (the language guide's §8.4), or at a shell's `:reload`, which loads a module's new source in place of the old (report §11.2, Appendix E.28).

Either way the new service starts beside the old one, which runs on. The exception is a binding that offers its service and, where it finds the service held, waits for the holder to end (report Appendix E.27). `:processes` lists the old version's processes, each under the site its version gave it (section 5), and `kill` ends each of them. The language guide's §8.4 says what finds those processes and moves them.

## 7. What a node says, and what to do

Every line below is written once, on the node's standard error, with its time where that is a file or a pipe. The lines that begin `ern run:` or `ern stop:` are written by the command instead of a node. They name the directory by its path from the working directory, or by its whole path where it lies outside that directory (report §11). The table is a selection. Report §12.5, *What it says*, and §11.2 name every line a node writes. Those sections also name the lines a node writes as it ends, and the lines for a frame it cannot read and for a dial refused for the family of its address.

The first column is the line as it is written. A peer is named by its name in `ernest.conf`, or by `the node` and its key's digest where it is not listed. `Site` stands for a place in the program, as `Module.function:line`; `Q` for a name in the program, as `Module.name`; `M` for a module; and `N` for a number.

| The line | What happened | The move |
|---|---|---|
| `listening on 127.0.0.1:51204` | The node listens; the port is the host's where `listen` had port 0. | Tell the peers that dial it, where they do not know the port. |
| `the peer b connected` | A connection opened, dialed by either side. | None. |
| `the peer b ended` | `b` stopped in order; a process here that monitored one of `b`'s was told `ProgramEnd`, or `Unreachable` where `b`'s end dropped the `Down` (report §8.7). | None; expected at `b`'s stop. |
| `the peer b was lost: it closed` | The connection broke at once: `b`'s process died or its machine closed the socket, or this node connected while `b` stopped in order. | Look at `b`'s machine and journal. |
| `the peer b was lost: it fell silent` | `b` was found silent in 45 to 75 seconds and lost when the host closed the connection (section 2.3): network, or a frozen machine. A restart here of a process that `b` monitored or called waited until this line, and so did this node's own end, where it had begun. | Look at the network between them; `b` reconnects at the next operation. |
| `the peer b's connection was replaced by another from the same node` | `b` dialed anew while the old connection was believed alive, as after a restart; or two nodes were started from one copied directory, which have one key and are one node to their peers. | None after a restart; where the line repeats, look for a second node started from a copy of `b`'s directory. |
| `a node with the key ... was refused: no peer has its key` | A node dialed in whose key this node's `peers` does not list, named by its key's digest; or this node's own dial of a listed address reached a stranger, named the same way. | Add its key under `peers`, then `ern reload`; or ignore a stranger. |
| `a node named ... was refused: its key gives another name` | A node dialed in under a name that is not the one its key gives, named as it named itself. | Check which key is listed beside which address on the dialing node. |
| `the peer c was refused: it answered the dial of the peer b` | This node dialed the address listed for `b`, and the node there holds `c`'s key. | Check which address is listed beside which key on this node. |
| `the peer b was refused: its certificate names another host than its key gives` | A certificate signed by `b`'s key names another host than that key gives. A node does not start from such a directory (report §12.5), so `b`'s key is used by something that is no node started from `b`'s directory. | Make `b`'s directory again with `ern config` on `b`'s machine, and give its peers the new key. |
| `the peer b was refused: it stands on another floor, another release or build of ern or another major release of OTP` | `b` dialed this node, and the two run different minor releases of `ern`, different development builds, or different major releases of OTP. | Install one release of each on both. |
| `the peer b was refused: this node's table of processes is full` | `b` dialed in while this node's table of processes was full, and the connection was closed; the node runs on, and accepts `b` once there is room. Where the node refused it before the TLS handshake gave the key, the line names the address it came from instead, `a connection from 10.0.0.7:53114`. | Find what holds the processes, `:processes` from an attached shell (section 5); or raise `processes` under `limits`, which holds from the node's next start. |
| The same for ports, `a connection was refused: this node's table of ports is full` | A peer dialed in while this node's table of ports was full. | Find what holds the ports; or raise `ports` under `limits`, which holds from the node's next start. |
| The host's own line, then status 1 | The node dialed a peer while its own table of processes had no room, and ended: it may first say that it lost a peer, and its peers say that they lost it (section 1.4). | Raise `processes` under `limits`, and start it again. |
| `a connection waits: too many open files` | The node's process holds as many files as the operating system lets it open, and a peer's connection waits unaccepted; the node tries again every 7 seconds, and says so once while it waits. `file table overflow` in its place is the machine's own table full. | Find what holds the files, or raise the limit of the node's process: `ulimit -n` in the shell that starts it, or `LimitNOFILE=` in its unit (section 1.5). |
| `ernest.conf was read again` | A reload succeeded. | None; the peer lines that follow say what changed. |
| `the peer b was added` / `was removed` / `is now named c` | What the reload changed. | None. |
| `the reload was refused, and the configuration stays as it was: ...` | The directory breaks a rule, such as the rule on a file's mode, or changes `listen` or the key in `private-key.pem`. | Mend what the line names and reload again; for `listen` or the key, restart. |
| `the peer a's spawn at Site was not loaded: the binding Q has no value here` | The spawned function reads a top-level binding whose value lives only where the program that declares it was started. | Run that program on this node, or place the work with a compute on a node that runs it. |
| `the peer a's spawn at Site was not loaded: the module M, which Q calls, is not here`, or `has no function f/0 here` | The program calls a host module directly, through a foreign declaration, and this node finds no such module, or no such function in it, on its load path. `--load-path` adds a directory to the load path, and `--libs-dir` adds the `ebin` of each of the host's applications under the directory it names. | Install the module there, or the right version of it. |
| `the peer a's spawn at Site was not loaded: the module M, which Q calls, is here and the host refused it` | This node's load path holds a file of the module that its host refuses to load, such as a file that a newer release of OTP compiled, or a damaged file. The host's report beside the line gives the reason. | Install a file of the module that this node's OTP loads. |
| `the peer a's spawn at Site was not loaded: this node could not take the code it received: ...` | The host refused to compile or load what arrived. | Restart the node when convenient. |
| `the peer a's spawn at Site was not loaded: the spawner's node no longer holds the function's reach` | The spawning side let go of the code between asking and sending. | None here; the spawner sees `Io.Other`. |
| `the host has used N of its M module names, which it never gives back` | Four fifths of a host count, from the code the node was sent or loaded. | Plan a restart at a quiet time; the node runs on meanwhile. |
| `the process <process.84> of Counter.moving:124 faulted: division by zero, spawned by the peer a` | A process a peer spawned here faulted; its trace follows. | The program's author's; the site says where. |
| `the end waits for 1 subscriber: Keeper.main` | Termination has told a subscriber and waits for its answer. | Wait, or a second `ern stop` ends at once, losing what it was writing. |
| `the subscriber Keeper.main answered` | The subscriber has done its work, and the end goes on. Both lines are written at every orderly end of a program with a subscriber, however short the wait. | None. |
| `ern run: dir: no such file or directory, which --config-dir names; ern config --config-dir dir makes it` | The directory `--config-dir` names is not there; the `ern run` command writes it, and `ern shell` and `ern test` the same. | Make it with the command the line names, or give the directory meant. |
| `ern run: dir is the configuration directory of the running node N, which ernest.pid names` | A second start from a directory whose `ernest.pid` a running node holds; the `ern run` command writes it, not a node. | Stop the first, or start from the directory meant. |
| `ern run: a node started with --config-dir needs pidfd_open, of Linux 5.3 and later, which this host, Linux 4.15.0-213-generic, does not have` | The operating system cannot say when a process has ended, which a node's lock on `ernest.pid` needs; the `ern run` command writes it. | Run the node on Linux 5.3 or later; in a container, allow the call. |
| `ern stop: dir/ernest.pid: no such file or directory: no node runs from the directory` | `ern stop` or `ern reload` with no running node there; `no node holds it` in place of `no such file or directory` where the file is there and no node holds it. The command writes it. | None; the node is already down. |
| `ern run: prog.erc: compiled by ern 0.14.0, and this is ern 0.14.1; ern build compiles it again` | Another release of `ern` wrote the `.erc`, the one the line names first. Where another build of the same release wrote it, the line says `another build of ern 0.14.1`, and where the `.erc` records no build, `another build of ern`. The `ern run` command writes it, and `ern test` the same. | Build the program again with the `ern` that runs it. A program installed without its source is installed again with that `ern`, or run with the `ern` that built it. |
| `ern run: the node did not start: ...` | The part of the node that listens for and dials its peers could not start, for instance because its port was taken. The node ended before its program ran, with status 1, as a job that cannot start. For a shell's own node the line begins `ern shell:`. | Free the port or change `listen`, and start again. |

Lines that name a process and its site and say it `faulted`, with no peer named, are the program's own faults, as on one node. A line with `, on the peer b` after the cause is the program's own fault too, from a compute this node ran on `b`. The compute faulted there, and its caller here faulted with the compute's cause. Beneath that cause come the trace that crossed and, last, the caller's frame. The language guide's §6 and §8.1 teach what these lines mean to the program's author.

## 8. A deployment, end to end

This section runs three nodes on one machine, a counter served on two of them and a tool that moves both counters to new code while they run. All of it comes from the two builds of section 6.3's example: `upgrade/v1`, whose `serve` is the counter's old loop, and `upgrade/v2`, whose `main` is the tool. Every step is run from `examples/` and shows the command and what each node says; the move when a step fails is in section 7.

**Make the directories.** On one machine `b` and `c` take ports of their own, since two nodes on one machine cannot share one; across machines each may listen on the same port on its own machine.

```console
$ ern config --config-dir a
$ ern config --config-dir b --listen 127.0.0.1:8655
$ ern config --config-dir c --listen 127.0.0.1:8656
```

Each says `created` with its directory, and prints its key. Make a fourth directory, `ops`, for the shell that a later step attaches. Make it as `a` was made, with no `--listen`, since `a` and `ops` only dial.

Then `--peer-dir` lists each node where it is to be known (section 2.1):

```console
$ ern config --config-dir a --peer-dir b
$ ern config --config-dir a --peer-dir c
$ ern config --config-dir ops --peer-dir b
$ ern config --config-dir ops --peer-dir c
$ ern config --config-dir b --peer-dir a
$ ern config --config-dir b --peer-dir ops
$ ern config --config-dir c --peer-dir a
$ ern config --config-dir c --peer-dir ops
```

The files of `a` and `ops` list `b` and `c` with their keys and addresses. The files of `b` and `c` list `a` and `ops` with their keys and no address, since neither `a` nor `ops` listens. Each node then lists exactly who may connect to it and whom it may reach.

**Build and start the counters.** The first build is the counter alone, and its `serve` runs the counter's loop, `count`, as the node's own process:

```console
$ ern build upgrade/v1
$ ern run --config-dir b --main serve upgrade/v1/counter.erc &
$ ern run --config-dir c --main serve upgrade/v1/counter.erc &
```

Each says the address and the port it listens on, `listening on 127.0.0.1:8655` from `b`, and nothing more until a peer connects. The counters wait.

**Check from a shell.** `ops` lists `b` and `c` with their addresses, and `b` and `c` list `ops` without an address (section 5). In a terminal of its own, attach a shell to `b` from `ops`, and look at `b`:

```
$ ern shell --config-dir ops --attach b
the peer b connected
Ernest 0.16.1, session 1. :help for help.
> :processes
Counter.serve receiving, 2904 bytes
```

`b` says `the peer ops connected` as the shell dials it. `:processes` lists the counter by its site, the entry point that `--main` named. The counter waits for a message. Leave the shell attached.

**Reload a configuration.** Make a directory `d` as `ops` was made, with no `--listen`, list it in `b`'s file with `ern config --config-dir b --peer-dir d`, and reload:

```console
$ ern reload --config-dir b
```

`b` says `ernest.conf was read again` and `the peer d was added`. Nothing connects until `d` dials in.

**Move the counters to new code.** Build `upgrade/v2`, which adds the new loop `countAloud`, the function `moved` and the tool, and run the tool on `a`:

```console
$ ern build upgrade/v2
$ ern run --config-dir a upgrade/v2/counter.erc
here: 1 moved
inc 3
total: Some(5)
b: 1 moved
c: 1 moved
```

`a` moves a counter of its own first. On its new loop that counter says each increment message it takes, an `Inc`, in a line such as `inc 3`. Asked for its total, it answers, and the tool prints `total: Some(5)`; `Some` is how Ernest prints a value that is there.

Then `a` dials `b` and `c`. Each says `the peer a connected`, and `a` says `the peer b connected` and `the peer c connected` on its standard error, which the block leaves out. On each peer `a` spawns a process that lists the counters on the old loop and sends each its message. The spawn carries `countAloud`, which the peers at the first build lack. The two peers' lines come in the order they answer, each saying that it moved its one counter to the new code. `a` ends with status 0, and each peer says `the peer a ended`.

**Stop in order.**

```console
$ ern stop --config-dir b
$ ern stop --config-dir c
```

Neither writes a `the end waits for` line, since the counter subscribed to no termination. Each tells every connected peer that it ends. Then each exits by the termination signal, status 143 in a shell. The shell attached to `b` ends with `b` and exits with status 0 (section 5). The shell leaves its last prompt as it stood and writes its line under that prompt:

```
> 
the node b ended
```

`b` and `c` never connected to each other, and `a` has ended, so no node hears `c`'s end.

**When a step fails.** A `refused` line at the first connection comes from a key or a floor: see section 7's `refused` rows. A `not loaded` line at the tool's spawn comes from a binding or a host module the peer lacks: see section 7's `not loaded` rows. Where a peer's line shows a failure in place of a count, as `c: unreachable`, the tool could not start on that peer, and the line gives the reason. Nothing of the above changes the nodes' directories: a deployment that goes wrong is stopped, the files fixed, and started again.
