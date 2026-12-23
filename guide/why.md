# Why Ernest

The argument for the design, in six claims. [*Programming in Ernest*](language.md), the guide, teaches the language; this document says why it is as it is.

Ernest's parts come from elsewhere: Unison's small core and code known by the hash of its definition; ML's types, which Gleam made ordinary on the Erlang runtime; and Erlang's processes.

What Ernest adds is where the parts meet:

- **Code travels.** Each function is known by a hash of its definition, so the function crosses to a node that lacks it. The hash covers the names of the function and of its module.
- **The mailbox in the function's type.** The mailbox type of a process is part of the type of the function it runs, so the compiler checks every send against the mailbox the send reaches. What foreign code sends or answers is checked as it arrives.
- **Distribution needs no trusted network.** Ernest runs Erlang's own distribution over TLS, and a node accepts a connection only from a public key that the node's configuration file lists. Two nodes on two networks need each other's key and address, and no shared secret, port mapper or mesh.
- **A deadlock of the whole program is found.** A program started without a configuration directory faults with a trace when every process waits for a message none can send, where the Erlang runtime would wait forever. The deadlock is found under `ern run` and `ern test`.
- **A restart keeps the address.** A process started under `restarting` runs its function again when it faults, in the same process. An address kept anywhere, on another node too, therefore still reaches it, with no registry. OTP's supervisor starts a new process, with a new pid.
- **Little else.** The language has seventeen reserved words, and no macro, no mutable variable and no behavior with callbacks: a server is a `receive` loop, and a supervision tree is the library's `Supervisor`. Generic code names what it needs of a type, and the compiler supplies it.

Ernest is for programs written in it from the start. An Ernest program is not an OTP application, and its own code is Ernest. What ships with Erlang/OTP is reached through declarations that give it Ernest types. So is any other library of the host, such as a package from hex, the BEAM's package index. A program may write such declarations for itself. The guide's §10 and [the questions](faq.md) say what an OTP programmer finds in place of OTP's parts. For `sys` see [*Where are `gen_server` and the supervisors?*](faq.md#where-are-gen_server-and-the-supervisors), and for releases see [*Where are ETS, tracing, `observer`, `global`, `pg`, back pressure and releases?*](faq.md#where-are-ets-tracing-observer-global-pg-back-pressure-and-releases).

## The claims, in code

### Code travels

The hash is never written in a program. It is what a peer asks for, and what tells two versions of a definition apart.

A counter is a process that holds a number. A spawn names its function by hash. A peer that lacks the function is sent the definition before the process starts, together with each definition that the function references and the peer lacks. `foo` is a bare node on the same floor, one minor release of `ern` on one major release of OTP, started from a configuration directory and no program (the guide's §8). It holds the standard library and the host modules that the program's foreign declarations name, and nothing of the program. It runs whichever version the spawn names:

```ernest-fragment
match Peer.spawn("foo", fn() = count(0), 5000) {
    Right(counter) -> send(counter, Inc(5))
  | Left(error) -> Io.println("no foo: " <> Io.errorText(error))
}
```

`Peer.spawn` waits at most 5000 milliseconds for the peer, and answers `Left` with the reason where it cannot reach it. The tour's chapter 2 runs this spawn on a bare node and shows what each terminal printed. What crosses is code and what the function captured, never a node's values: a top-level binding whose initializer is not a constant has its value only on the node that evaluated it (the guide's §8.1).

So a counter whose messages carry no function may run on a peer that holds none of its code. A spawned function crosses as code, by its hash. A function in a message would have to cross as a value, and no function crosses that way. A type is *bound to its node* where it holds a function, a foreign type or a resource such as a socket. `Peer.spawn` refuses a function whose mailbox type is bound, before the run (report §3.11).

A computation needs capacity more than a particular node, so it need not name a node at all. `Peer.computeAnywhere(f, ms)` draws two peers at random from those that have told the node how busy they are, and runs `f` on the less busy one. It carries the code of `f` there as the spawn does, and answers the value within `ms` milliseconds, or `Left` with the reason (report Appendix E.27):

```ernest-fragment
match Peer.computeAnywhere(fn() = render(scene, row), 5000) {
    Right(pixels) -> putRow(row, pixels)
  | Left(error) -> Io.println("no peer: " <> Io.errorText(error))
}
```

Nothing of the program was installed on the peer, and nothing names the peer. `scene` and `row`, which the function captured, cross with each call. The tour's chapter 7 runs such a compute three times between two bare nodes.

A counter replaces its own code the way a process does in any language with closures in messages. A message of the counter's type carries the new loop, and the process switches to that loop with a tail call, keeping its address and its state. The old loop keeps running wherever a process still runs it. The counter here does not run under `restarting`, which runs a process's function again after a fault, since such a process is back on its old loop at its next fault. The deployment guide's §6.3 says how such a service is moved. `countTwice`, a loop of the same type from the guide's §4.6, is sent as a value:

```ernest-fragment
type CounterMsg =
    Inc(Int)
  | Get(Reply(Int))
  | Upgrade(next : (Int) -> Unit receiving CounterMsg)

fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) ->
            count(total + amount)
      | Get(reply) -> {
            answer(reply, total);
            count(total)
        }
      | Upgrade(=next) ->
            next(total)
    }

send(counter, Upgrade(next = countTwice))
```

`=next` is `next = next`, the field bound to a variable of its own name. `next` is of the counter's own type, `receiving CounterMsg`, so the loop that a message may install reads this mailbox and no other. A message that carries a loop changes the loop and not the messages. A process keeps its mailbox type for life, so changing the messages takes a new process, started beside the old one or in its place.

Erlang keeps two versions of a module. A third loads only once the oldest is purged, and the purge kills the processes still running it. Ernest keeps each version beside the others, and no load ends a process. The cost is memory, since a version stays loaded while its node lives.

In the shell the versions are visible. `:reload` recompiles every module edited since it was loaded. A binding made before the reload keeps the old version.

Here the counter is the module `Counter`, and `CounterMsg` gained a `Reset` between the two spawns. Both processes run. A message of the new type to the old process is refused by the compiler, with the reason. `Counter.Inc(1)` is refused the same way, since every constructor is of the new type.

```console
$ ern shell
Ernest 0.17.0, session 1. :help for help.
> :load Counter
Counter, compiled from counter.ern
> let old = spawn(fn() = Counter.count(0))
old : Address(Counter.CounterMsg)
> :reload
Counter, compiled again
Counter.CounterMsg changed: the binding old is of its previous version, Counter$1.CounterMsg
> let new = spawn(fn() = Counter.count(0))
new : Address(Counter.CounterMsg)
> send(old, Counter.Reset)
input 5:1:11: [type-mismatch] the argument does not fit send: expected Counter$1.CounterMsg, found Counter.CounterMsg
1 | send(old, Counter.Reset)
  | ---- send : (Address(a), a) -> Unit
  |           ^^^^^^^^^^^^^
  | = help: Counter$1.CounterMsg is of a previous version of Counter, which a reload replaced
```

A version's name, `Counter$1`, is printed and cannot be written. The old version's types are gone from the session, so a process of the old version is reached only through a value bound while those types were there, here `old` (the guide's §9.3).

Whole programs: [`examples/mandelbrot.ern`](../examples/mandelbrot.ern), [`examples/sharded_store.ern`](../examples/sharded_store.ern) and [`examples/upgrade/`](../examples/upgrade/v1/counter.ern).

### The mailbox in the function's type

The counter's mailbox type, `CounterMsg`, is in the type of `count`, so a `send` of anything else to the counter's address is refused before the program runs. A `String` is refused with `the argument does not fit send: expected CounterMsg, found String`. `counter`, the program's counter, is bound at the top of the module, so any module sends to it by name. Here is the program:

```ernest
export type CounterMsg = Inc(Int) | Get(Reply(Int))

export let counter : Address(CounterMsg) =
    spawn(fn() = count(0))

export fn main() : Unit = {
    send(counter, Inc(5));
    send(counter, Inc(3));
    match Address.call(counter, Get, 1000) {
        Some(total) -> Io.println("count is \{total}")
      | None -> Io.println("counter did not answer")
    }
}

fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) ->
            count(total + amount)
      | Get(reply) -> {
            answer(reply, total);
            count(total)
        }
    }
```

```console
$ ern run counter.erc
count is 8
```

`main` receives nothing, so its type names no mailbox. The counter is spawned on this node as the program starts, before `main` runs (report §8.5). `Address.call` gives `Get` a `Reply(Int)` of its own, and the counter answers that reply with `answer`. `Address.call` waits for the answer at most 1000 milliseconds: `None` says that no answer came.

A function that receives runs only in a process of the mailbox type it names. `spawn` takes the type of the address from the function: `spawn(fn() = count(0))` is an `Address(CounterMsg)` and nothing else. The one channel a call makes is a `Reply`, which the caller hands over in its request (report §6.6). A bare `process.spawn` in Gleam answers a `Pid`, which takes no message. The child makes a `Subject` with `process.new_subject()` and sends it back to its parent before the parent can send to the child. A parent skips that step if it registers the child's `Pid` under a `Name` and sends through `process.named_subject`.

No process reads the mailbox of another, since `receive` reads the mailbox of the process it runs in, and the function's type names that mailbox. `count` is refused when it is called in a process whose mailbox takes another type, here the mailbox of `main`, though no address is in sight. A Gleam `Subject` lets this mistake through. `process.receive(subject, 1000)` compiles wherever a subject is in hand, and panics at run time if another process made the subject with `process.new_subject()`:

```ernest-rejected
type CounterMsg = Inc(Int)

type OtherMsg = Ticked

export fn main() : Unit receiving OtherMsg =
    count(0)

fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) -> count(total + amount)
    }
```

```console
$ ern build other.ern
other.ern:6:5: [wrong-mailbox] count needs mailbox CounterMsg, and the mailbox here is OtherMsg
4 |
5 | export fn main() : Unit receiving OtherMsg =
  |                                   -------- main is declared `receiving OtherMsg` here
6 |     count(0)
  |     ^^^^^^^^
```

`gleam/otp` gives a Gleam program more than a bare process. An actor made with `actor.new` hands its parent a `Subject` of the actor's message type as the actor starts, so no subject is sent back by hand. The actor's handler takes that one type. An actor started under a `Name` is reached through `process.named_subject(name)` by any process that was passed the name, and a new process may take the name of one that failed.

The difference that remains is what the function's type says. A function that receives is refused in a process of another mailbox, as above. `process.receive` in Gleam takes any subject in hand. In a process that does not own the subject, it panics, or receives nothing on a named subject. A `Peer.spawn` of a function whose mailbox type is bound to its node is refused before the run. A test's mailbox type is in its type, `Test.Case(m)`. And `receive` takes the first message that matches a clause, wherever it waits in the mailbox (the guide's §4.4). A Gleam process takes the next message of a subject, or of a `Selector` over several subjects. Gleam's documentation gives two ways to take messages in another order: a subject for each kind of message, or Erlang code.

The mailbox type holds for what the host sends too. To a program, the host's own code is *foreign code*: Erlang's libraries and whatever else runs on the runtime. A message that foreign code sends to an address the program gave that code is checked against the type of the address as the message arrives. A message that does not fit faults the receiver (report §8.4). A program calls foreign code through a `foreign fn`, which declares the Ernest type of a host function, and each answer is checked the same way (the guide's §8.5):

```ernest-fragment
foreign fn systemTime() : Int =
    "erlang:system_time/0"
```

Declared `: String` instead, `systemTime` would fault its caller at the first call, with `the return of foreign function erlang:system_time/0 does not match String: is 1795614508141772086`. A reply that foreign code gives is checked too, and so is each argument that foreign code passes to an Ernest function. A value that fails its check is a fault, and the fault names the type. For a return or an argument the fault also names the function.

A wrong value from a library is therefore a fault where it crosses, with a trace, not a crash later in code that trusted the value. A foreign function that delivers into the caller's own mailbox is trusted to deliver its declared type, and nothing checks what it delivers (the guide's §8.5). The standard library is the runtime's own and pays for no check. A check walks the value it checks, and its cost grows with the size of the value.

[The soundness argument](../docs/soundness.md) sets out what a checked program never does, such as take a message of a type other than its mailbox type. The argument also says what it does not argue. It is prose, and no machine checks it. The repository's tests generate programs that the compiler accepts, and run them to find a program that breaks the argument.

The claim has its costs. Every higher-order function carries an effect variable, `receiving e`, and a callback annotated without it takes only a function that receives nothing (the guide's §3.4). A parent that gives its own address to a child takes it first, with `let me = self()`. The type of a function that receives whatever the caller's mailbox holds is printed with a mark, `receiving e+`, that is never written (the guide's §4.4). And a library that waits on messages of its own runs in a process of its own (the guide's §4.5).

A whole program: [`examples/services.ern`](../examples/services.ern).

### Distribution needs no trusted network

Every running Ernest program is a node. A node started from a configuration directory has peers, whether it runs a program or none. What passes between two nodes is the host's: Erlang's own distribution, with its protocol and its way of finding that a peer is lost ([the questions](faq.md#what-does-needs-no-trusted-network-mean)). As Erlang sets the distribution up, it assumes a trusted network: a shared cookie guards a node, the port mapper answers anyone, and every node connects to every other. What is Ernest's is who connects, and when. There is no shared secret, no port mapper and no mesh. A node's `ernest.conf` lists the peers it knows, each by a name, a public key and an address. A node accepts a connection only from a listed key, under the name that key gives. It dials the one connection to a peer over TLS when an operation first needs that connection:

```json
{
  "listen": "0.0.0.0:8654",
  "peers": [
    {
      "name": "foo",
      "network-address": "foo.example.net:8654",
      "public-key": "-----BEGIN PUBLIC KEY-----\nMCowBQYDK2VwAyEAbcsDUdMBCWTaHU5iYs2EHT4fDQzaUBer/dL+n5DPJrk=\n-----END PUBLIC KEY-----\n"
    }
  ],
  "services": {}
}
```

`ern config` makes the directory, the node's private key and its certificate, and prints the public key, which is what another node lists. A service is a process that a node offers its peers under a name. A peer finds a service's address by that name and the hash of its message type, so either two programs built apart agree on what passes between them, or the find answers `Io.OtherType`. `services`, empty here, lists each service a program looks up, with the peers that may offer it.

A node keeps one connection to a peer, opened at the first operation towards the peer. A peer that closes is found lost at once. A peer that falls silent is found silent in 45 to 75 seconds, as the host's distribution finds a silence, and is found lost when the host closes the connection. The next operation towards the peer dials again. No setting shortens that window, and the deployment guide's §2.3 says what waits on a silent peer meanwhile. A node that only dials, such as a laptop behind a router, lists no `listen` (report Appendix C).

When a peer goes out of reach, whoever monitors a process on it receives the monitor's `Down` with the reason `Unreachable`. The `Down` says nothing of whether the process lives. A program is written for that case as for any other end.

A listed peer is trusted whole. One that may spawn on a node may run anything on it, so the list of peers is the whole of the trust.

The same trust gives the operator access to a node. `ern shell --config-dir ops --attach foo` runs a shell whose every input runs on `foo`. At the prompt the operator lists the processes of `foo`, reads their faults, and loads and reloads its modules. A binding made at the prompt lives on the node while its name is in scope. The operator's machine keeps only the terminal and the files. The shell is a node of its own, which `foo` lists under the shell's key, so attaching is a connection like any other and nothing is installed on `foo` first. `:quit` leaves `foo` running. The deployment guide's §5 looks into a node this way. The tour's chapter 8 moves a fix from a prompt on a node that was started with none of the program's code.

The shell is itself [a program written in Ernest](../src/shell/README.md), and it travels. If `foo` runs another patch release of `ern`, the shell's code is sent to `foo` as the code of any program would be (report §11.2).

A whole program: [`examples/remote_counter.ern`](../examples/remote_counter.ern).

### A deadlock of the whole program is found

A program in which every process waits for a message none can send ends with `Fault("deadlock")` and a trace, under `ern run` and under `ern test`. Under `ern test` the deadlock is the test's fault, and the run goes on (report §8.6, §11.2). `main` waits for `Done` from the worker, and the worker waits for `Go` from `main`:

```ernest
type MainMsg = Done

type WorkerMsg = Go

export fn main() : Unit receiving MainMsg = {
    let me = self();
    let worker = spawn(fn() = work(me));
    receive {
        Done -> Io.println("done")
    }
}

fn work(main : Address(MainMsg)) : Unit receiving WorkerMsg =
    receive {
        Go -> send(main, Done)
    }
```

```console
$ ern run dead.erc
Dead.main faulted: deadlock
    Dead.main:8
    1 process of Dead.main:7 waits in Dead.work:14
```

The trace names line 8, the `receive` that `main` waits in. Beneath the trace the fault lists the processes left waiting, a line for each spawn site and the frame its processes wait in. Here the fault lists the worker, spawned on line 7 and waiting in the `receive` of `work` on line 14 (report §12.4).

Two servers that call each other wait the same way. The first answers `AskFirst` by calling the second, the second answers `AskSecond` by calling the first, and `main` calls the first. Each call uses `Address.callForever`, which waits as long as its callee lives:

```ernest
type FirstMsg = Meet(Address(SecondMsg)) | AskFirst(Reply(Int))

type SecondMsg = AskSecond(Reply(Int))

export fn main() : Unit = {
    let first = spawn(fn() = meet());
    let second = spawn(fn() = secondLoop(first));
    send(first, Meet(second));
    Io.println(Int.toString(Address.callForever(first, AskFirst)))
}

fn meet() : Unit receiving FirstMsg =
    receive {
        Meet(second) -> firstLoop(second)
    }

fn firstLoop(second : Address(SecondMsg)) : Unit receiving FirstMsg =
    receive {
        AskFirst(reply) -> {
            answer(reply, Address.callForever(second, AskSecond));
            firstLoop(second)
        }
    }

fn secondLoop(first : Address(FirstMsg)) : Unit receiving SecondMsg =
    receive {
        AskSecond(reply) -> {
            answer(reply, Address.callForever(first, AskFirst) + 1);
            secondLoop(first)
        }
    }
```

The fault comes once the program is quiet, and its lines name both servers, each by its spawn site, the call it waits in and the server it waits on:

```console
$ ern run mutual.erc
Mutual.main faulted: deadlock
    Mutual.main:9 on Mutual.main:6
    1 process of Mutual.main:6 waits in Mutual.firstLoop:20 on Mutual.main:7
    1 process of Mutual.main:7 waits in Mutual.secondLoop:28 on Mutual.main:6
```

The fault names the deadlock and the processes it left waiting. On Erlang a bare `receive` waits forever, and a `gen_server:call` gives up, by default after five seconds, with an exit that names the timeout and not the cause. A programmer learns of the deadlock from that exit, from a dashboard or from a user. A call given a deadline waits on the clock too, so it is in no deadlock. It answers `None` when the deadline passes, where a `gen_server:call` exits instead (the guide's §4.5).

Ernest can decide whether a program is deadlocked because the runtime owns every source of a message but one, named below. A process is spawned by the runtime, which monitors it. The clock, the file system and TCP are system processes, and a socket and a running program are processes of the runtime, each counting what it holds. Foreign code is entered through a declaration, and a process inside it is read as able to deliver.

So "nothing can deliver and everyone waits" is a question with an answer, and the runtime answers it by the rule of report §8.6. No forward progress is possible when every process waits, no message is in flight, and nothing the runtime counts holds a timer, a pending I/O or a computation that would deliver a message.

A deadlock is quiescence, not a cycle. The runtime may find one late, and is wrong in one case alone. Where the runtime cannot see into a process, in foreign code or on a socket, it reads the process as able to deliver, so the process makes no false deadlock. The one false deadlock is a delivery that foreign code arranges after its call has returned, from a host timer or a host process nothing monitors. The runtime cannot see that delivery coming. When a program waits for it alone, `ern run` and `ern test` fault the program with `deadlock` (report §8.6).

A process stuck while another can still run or deliver is not found: two workers waiting on each other in a server whose listener is open keep waiting, as they would on Erlang.

Finding a deadlock rests on a count, and the count costs a running program a message at each spawn, at each monitor and when each process ends. The check itself runs only once the program has been quiet. A program started with `--config-dir`, by `ern run` or `ern test`, looks for no deadlock, since a peer can always deliver to it (report §8.6). It still sends the same message at each spawn, for the record that `Process.live` and `Process.status` read.

In a checkout of the repository, `make bench` measures a counted spawn and a counted monitor against the host's own spawn and monitor. Measured on one scheduler of a machine of twelve cores on 2026-12-23, a counted spawn took 3.4 microseconds where the host's took 0.8. In the same run, a counted spawn with its monitor and its `Down` received took 7.0 where the host's took 1.2. A send and its receive took 100 nanoseconds where the host's took 88, and an `Address.call` 1.5 microseconds where a call made as `gen_server:call` makes one took 0.9. A `foreign fn` took 6.5 to 33 nanoseconds by the type of the result it checks, `Int` to `Option(Int)`, where the host's call took 6.3.

A whole program: [`examples/philosophers.ern`](../examples/philosophers.ern).

### A restart keeps the address

In OTP, a supervisor starts a new process in place of one that crashed, with a new pid. A pid that a program kept is then stale, so a server that must be reached after a crash is reached by a registered name.

In Ernest, a process started under `restarting` runs its function again when it faults, in the same process. Its address holds wherever it was kept, in a variable, in a message or on another node:

```ernest
type CounterMsg = Inc(Int) | Share(ways : Int, reply : Reply(Int))

export fn main() : Unit = {
    let counter = spawn(restarting(Unlimited, fn() = count(0)));
    send(counter, Inc(6));
    Io.println(Io.show(share(counter, 2)));
    Io.println(Io.show(share(counter, 0)));
    Io.println(Io.show(share(counter, 2)))
}

fn share(counter : Address(CounterMsg), ways : Int) : Option(Int) =
    Address.call(counter, fn(reply) = Share(=ways, =reply), 1000)

fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) ->
            count(total + amount)
      | Share(=ways, =reply) -> {
            answer(reply, total / ways);
            count(total)
        }
    }
```

```console
$ ern run shares.erc
Some(3)
the process <process.84> of Shares.main:4 faulted, restarted: division by zero
    erlang:'div'/2
    Shares.count:19
None
Some(0)
```

`share(counter, 0)` faults the counter. The call that waits on the counter ends at once with `None`, and the next call reaches the same address. What the loop held is gone, so the count begins at zero again. What waited in the counter's mailbox is gone too. The runtime cancels what the faulted run asked it for, its alarms and its monitors among them. What the faulted run spawned lives on (report §6.9). `RestartLimit` in place of `Unlimited` ends the process after too many faults. The children of a `Supervisor` are restarted in place too (the guide's §6.5, §6.6).

The claim has a cost. A new pid tells whoever kept the old one that the state is gone, and a kept address tells nothing. A process that watches with `monitor` hears when the watched process ends, and hears of no restart. A `None` from a call may be a timeout. A process that must know asks with `monitorRestarts`, which is told of each restart. And a restart waits for each peer whose process monitors or calls the process, so a silent peer holds the restart until the peer is lost (the deployment guide's §2.3).

A whole program: [`examples/services.ern`](../examples/services.ern).

### Little else

The report's first sentence says it: Ernest has two concepts, functions and processes, and everything else is a rule for how the two show up in each other. The report's §2.4 lists the reserved words. No program declares a type class, an interface or a trait. Three forms answer the reader who then asks how generic code is written.

A *requirement* names what a generic function needs of its type, and the compiler supplies it at each call. A requirement is the constraint of a type class, and each generic caller declares the requirement again. A requirement differs from such a constraint in two things: its set is closed, and a member is declared in the module of its type. The closed set is a limit chosen on purpose, and it is less than a class or a trait gives. The second form follows it here, an *operations record*, a record of functions as Gleam writes one. Last comes an *abstract type*, which keeps a type's representation to its module as Gleam's opaque type does; another module compares its values only where the type's declaration ends in `derives equality` or `derives compare`.

A requirement may name a type's `compare`, `negate`, one of the six operators `+`, `-`, `*`, `/`, `%` and `<>`, or `show`. One `needs` names several, separated by commas. `sorted` needs a `compare` of `a`, the type of the list's elements, since `List.sort` needs one. Written over `List(Int)` it would sort integers alone. When `sorted` is written with `needs`, the caller writes nothing more, and the compiler finds the `compare` declared under the name of the element type.

```ernest
fn sorted(list : List(a)) : List(a) needs a.compare =
    List.sort(list)

export fn main() : Unit = {
    Io.println(Io.show(sorted([3, 1, 2])));
    Io.println(Io.show(sorted(["b", "a"])))
}
```

```console
$ ern run sorted.erc
[1, 2, 3]
["a", "b"]
```

One `sorted` sorts integers and strings. Nothing declared `Int` or `String` sortable: each has its own `compare`, and the compiler supplies it. A type the program declares gets a `compare` by `derives compare`, or by declaring the function under the type's name in its own module. Another order takes a key, as in `List.sortBy(list, String.size)`. A type that has no `compare` is refused at the call:

```ernest-rejected
type Color = Red | Green

fn sorted(list : List(a)) : List(a) needs a.compare =
    List.sort(list)

export fn main() : Unit =
    Io.println(Io.show(sorted([Green, Red])))
```

```console
$ ern build color.ern
color.ern:7:24: [missing-member] sorted needs Color.compare, and Color has no compare
6 | export fn main() : Unit =
7 |     Io.println(Io.show(sorted([Green, Red])))
  |                        ^^^^^^
  | = help: give Color a compare, `derives compare` on its declaration or `fn Color.compare`
```

For a print such as `Io.debug(list)`, a `show` is added to each generic signature between the print and the caller that knows the type, and taken away with the print. The compiler names the next signature at each build. A print around the call, where the type is known, asks nothing of a signature: `Io.debug(sorted(Io.debug(list)))`.

At the prompt a requirement of a `hash` is refused, and so is a `negate` for `String`, a type the prompt does not declare:

```console
$ ern shell
Ernest 0.17.0, session 1. :help for help.
> fn hashed(x : a) : Int needs a.hash = 0
input 1:1:30: [invalid-member] `hash` is not what a requirement names: `+`, `-`, `*`, `/`, `%`, `<>`, `compare`, `negate` or `show`
1 | fn hashed(x : a) : Int needs a.hash = 0
  |                              ^^^^^^
> fn String.negate(s : String) : String = s
input 2:1:4: [member-of-undeclared-type] String is not a type declared in this module
1 | fn String.negate(s : String) : String = s
  |    ^^^^^^^^^^^^^
```

The session shows the two ways a requirement differs from the constraint of a type class (report §4.9). A requirement stands in the signature, so what a call supplies is written where the function is declared. No abstraction stands on a class, whether a functor, a monad or a tower of them. The closed set is the whole of what a type can promise.

No type declares `show` as a member: every value has `show` through `Io.show` (report §4.9). The guide's §7 teaches requirements.

An operations record is filled from a module by naming it. `Operations(..Set)` takes `fromList` and `toList` from the module `Set`, and `Operations(..OrderedSet)` the same two from `OrderedSet`. `Set` is the prelude's type and has no order of its own. The prelude is what every module sees without naming a module. `OrderedSet` is a module of the standard library, so its type is written whole, `OrderedSet.Set`:

```ernest
type Operations(s, a) = Operations(fromList : (List(a)) -> s, toList : (s) -> List(a))

let unordered : Operations(Set(Int), Int) = Operations(..Set)

let ordered : Operations(OrderedSet.Set(Int), Int) = Operations(..OrderedSet)

fn unique(list : List(a), operations : Operations(s, a)) : List(a) =
    operations.toList(operations.fromList(list))

export fn main() : Unit = {
    Io.println(Io.show(unique([3, 1, 3], ordered)));
    Io.println(Int.toString(List.size(unique([3, 1, 3], unordered))))
}
```

```console
$ ern run unique.erc
[1, 3]
2
```

`unique` is one function over two representations, and the caller chooses at each call. The unordered set's list comes in no order a program may rely on, so its size is printed. `Operations` is the program's own record of the two functions it uses; the standard library declares no such record.

`sorted` and `unique` are not two ways to one thing. A requirement asks for what every element type has of its own, and a record carries what the caller chooses.

An abstract type keeps its constructor to its module. Another module compares its values only where the type's declaration ends in `derives equality` or `derives compare`. Every function of `stack.ern` takes a `Stack` apart, and no other module can:

```ernest
// stack.ern  (namespace Stack)
export abstract type Stack(a) = Stack(List(a))

export let empty = Stack([])

export fn push(Stack(items), item) =
    Stack(item :: items)

export fn size(Stack(items)) =
    List.size(items)
```

`main.ern` uses it. `ern build .` compiles the two to `stack.erc` and `main.erc`, and `ern run` runs `main.erc`:

```ernest
// main.ern  (namespace Main)
export fn main() : Unit = {
    let stack = Stack.push(Stack.push(Stack.empty, 1), 2);
    Io.println(Int.toString(Stack.size(stack)))
}
```

```console
$ ern build .
$ ern run main.erc
2
```

`Stack.Stack([])` in `main.ern` is refused, so a caller holds a stack through `empty`, `push` and `size` alone. The list inside can become anything, and no caller knows.

A whole program: [`examples/word_frequency.ern`](../examples/word_frequency.ern).

## Reading on

The rest of the evidence for *Little else* is the report under [`report/`](../report/): the language, the runtime, the toolchain, the shell and the library, a file each, which state everything the programs above rely on.

The tools keep to the claim. `ern` is the one command, and `ern format` writes one layout and takes no settings (report §11.6). An example in a module's documentation is a test, which `ern test` runs. An example of what Ernest refuses ends in the error code, `// refused: wrong-mailbox`, and passes only while Ernest refuses it with that code (report §11.2).

The guide's §0 shows what the compiler refuses and how it says so, and its §1 runs the first program. [The questions](faq.md) answer what a reader brings, such as the likeness to Gleam. The log, [`docs/log/`](../docs/log/README.md), gives the reasons behind each rule, dated. The [packages](../site/packages.md) are libraries and programs, each in a repository of its own. They are built against Ernest's release alone, as a stranger builds with it, and never against its source.
