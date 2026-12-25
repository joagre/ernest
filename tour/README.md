<picture>
  <source media="(prefers-color-scheme: dark)"
          srcset="../assets/ernest-combined-dark.svg">
  <source media="(prefers-color-scheme: light)"
          srcset="../assets/ernest-combined-light.svg">
  <img src="../assets/ernest-combined-light.svg" alt="Ernest" width="256">
</picture>

# The tour

*The Importance of Being Ernest, a Trivial Comedy for Serious People*

Ernest in an evening: one program, a counter, grown through eight chapters. The counter starts as a process with a typed mailbox and ends on a node started with none of the program's code, where it moves to new code. The tour is for a programmer who has used a functional language and will read neither the report nor the guide first.

An hour to read, and about three to follow along. You need `ern`, installed as the [README](../README.md) says, and five terminals: your own, one for `ern shell`, two for chapter 2's nodes, and one in chapter 8 for a shell attached to a node.

The directories `tour/1/` to `tour/8/` hold the program as it stands at the end of each chapter. Each is a program of its own, and its build and tests run from that directory alone. Work in a directory of your own, make the nodes' directories in it, and copy a chapter's files into it as the chapter begins. From chapter 2 the shell you start runs to the end, so chapters 2 to 8 are one session. The shell attached in chapter 8 runs beside that session. A reader who starts at chapter 5 types chapters 2 to 4 first.

Each chapter shows what was typed and what was printed, mostly after a change to the program, and then says what those lines showed. The page is one run. In your run, lines that nothing orders may come the other way round, and a number particular to each run differs: a key, an address or a utilization. Each rule the tour meets is stated in the guide, [*Programming in Ernest*](../guide/language.md), or, where the tour enters the operator's world, in the [deployment guide](../guide/deployment.md). The tour points to the section, and to the report where no guide states the rule. Where the program does what your language cannot, the tour names the claim of [*Why Ernest*](../guide/why.md) it meets.

- [1. The counter](#1-the-counter): a process with a typed mailbox, and a wrong message and a wrong mailbox refused
- [2. Two bare nodes](#2-two-bare-nodes): the same counter on a node that holds none of its code
- [3. The client](#3-the-client): a function that reads a line, and a quiet reload
- [4. A fault](#4-a-fault): a process ended, a restart that keeps the address, a watcher told
- [5. Per key](#5-per-key): an abstract type with a requirement, a test, a deadlock of the whole program found, and a protocol refused across versions
- [6. The door](#6-the-door): the message by which new code will reach the counter
- [7. Work anywhere](#7-work-anywhere): a question to the host checked at the crossing, and a compute that names no node
- [8. The fix](#8-the-fix): the counters moved to new code with their tallies kept, those on `foo` from a shell attached to `foo`, and a node's end

## 1. The counter

`counter.ern`, the whole program:

```ernest
export type CounterMsg = Inc(Int) | Get(Reply(Int))

export fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) ->
            count(total + amount)
      | Get(reply) -> {
            answer(reply, total);
            count(total)
        }
    }
```

In the directory that holds it:

```console
$ ern shell
Ernest 0.17.0, session 1. :help for help.
> :load Counter
Counter, compiled from counter.ern
> let counter = spawn(fn() = Counter.count(0))
counter : Address(Counter.CounterMsg)
> send(counter, Counter.Inc(5))
> Address.call(counter, Counter.Get, 1000)
Some(5) : Option(Int)
> send(counter, "five")
input 5:1:15: [type-mismatch] the argument does not fit send: expected Counter.CounterMsg, found String
1 | send(counter, "five")
  | ---- send : (Address(a), a) -> Unit
  |               ^^^^^^
> fn other() : Unit receiving String = Counter.count(0)
input 6:1:38: [wrong-mailbox] Counter.count needs mailbox Counter.CounterMsg, and the mailbox here is String
1 | fn other() : Unit receiving String = Counter.count(0)
  |                             ------ other is declared `receiving String` here
  |                                      ^^^^^^^^^^^^^^^^
```

A counter is a process that holds a number, and `count` is its loop: it takes one message, `Inc` or `Get`, does what the message says, and calls itself with the total. Its type says what it takes, `receiving CounterMsg`. The type and the loop are exported so that the prompt can name `Counter.Inc` and `Counter.count`. `spawn` starts a process on the loop and answers its address, whose type comes from the loop's type. `send` puts a message in the mailbox and answers nothing. `Address.call` makes a `Reply`, gives it to `Get`, sends the request and waits up to 1000 milliseconds for the answer. The counter sends the answer with `answer`, and the call answers `Some(5)`. A `None` would say that no answer came (the guide's §4.5).

The last two inputs never run. The address carries the mailbox's type, and a `String` is not a `CounterMsg`. And `count` receives from the mailbox of the process that runs it, so a function whose mailbox takes a `String` cannot call `count`, though no address is in sight. A typed address alone refuses the send of `"five"`, as Gleam's `Subject` does. The refusal of `other` is *Why Ernest*'s claim *The mailbox in the function's type*, and that claim says what a `Subject` lets through. Each refusal gives its place: the send of `"five"` is at `input 5:1:15`, the session's fifth input, line 1, column 15.

`:load` puts a module in scope. It compiles `counter.ern` from the shell's directory, or takes a compiled form where one was compiled from that source. The line `:load` prints says which. `:quit` ends the shell. An input that waits, such as `Counter.count(0)` typed at the prompt, prints nothing, and the lines typed after it wait until `C-c` ends that input (the guide's §9.3).

## 2. Two bare nodes

The program does not change. In your own terminal, in your directory, seven commands:

```console
$ ern config --config-dir a
created a
-----BEGIN PUBLIC KEY-----
MCowBQYDK2VwAyEA6UybIOO9Cx/+QIRHGqSce3mvI+1v/B3pmkxPHm+wLCk=
-----END PUBLIC KEY-----
$ ern config --config-dir foo --listen 127.0.0.1:8655
created foo
-----BEGIN PUBLIC KEY-----
MCowBQYDK2VwAyEAt0us/x3+136OtVNkAwklPbf6lv1ZhqfVLwyncvrF3Qw=
-----END PUBLIC KEY-----
$ ern config --config-dir bar --listen 127.0.0.1:8656
created bar
-----BEGIN PUBLIC KEY-----
MCowBQYDK2VwAyEANy/2jjlu+c2WNavTjSFQAoHBb9F3IXodXnpM//xyrdI=
-----END PUBLIC KEY-----
$ ern config --config-dir a --peer-dir foo
$ ern config --config-dir a --peer-dir bar
$ ern config --config-dir foo --peer-dir a
$ ern config --config-dir bar --peer-dir a
```

`a/ernest.conf` now reads:

```json
{
  "peers": [
    {
      "name": "foo",
      "network-address": "127.0.0.1:8655",
      "public-key": "-----BEGIN PUBLIC KEY-----\nMCowBQYDK2VwAyEAt0us/x3+136OtVNkAwklPbf6lv1ZhqfVLwyncvrF3Qw=\n-----END PUBLIC KEY-----\n"
    },
    {
      "name": "bar",
      "network-address": "127.0.0.1:8656",
      "public-key": "-----BEGIN PUBLIC KEY-----\nMCowBQYDK2VwAyEANy/2jjlu+c2WNavTjSFQAoHBb9F3IXodXnpM//xyrdI=\n-----END PUBLIC KEY-----\n"
    }
  ],
  "services": {}
}
```

Every program and every shell runs as a node, and one started with a configuration directory has peers. `ern config` makes the directory: a key, a certificate, and `ernest.conf`, which holds the port the node listens on where `--listen` gives one. `a` only dials. `foo` and `bar` each get a port, since two nodes on one machine cannot share one. `--peer-dir` lists one node in the file of another, by three things of the listed node: the name of its directory, its key and its address. `ern config` reads all three from that directory, and `a` only dials, so `foo` and `bar` list `a` with no address (the deployment guide's §1.1 and §2.1).

A node accepts a connection only from a listed key, and nothing else is set up. Two nodes are two configuration files, each naming the other, with no cluster to join and no shared secret. That is *Why Ernest*'s claim *Distribution needs no trusted network*.

In two more terminals, run `ern run --config-dir foo` in one and `ern run --config-dir bar` in the other. Each says where it listens, `listening on 127.0.0.1:8655` for `foo`, and waits. `foo` and `bar` are *bare nodes*, started with no program: they hold none of the counter's code and wait for work. Then `:quit` the shell of chapter 1 and start it again in your directory as a node:

```console
$ ern shell --config-dir a
Ernest 0.17.0, session 1. :help for help.
> :load Counter
Counter, compiled from counter.ern
> let counter = spawn(fn() = Counter.count(0))
counter : Address(Counter.CounterMsg)
> let far <- Peer.spawn("foo", fn() = Counter.count(0), 5000)
the peer foo connected
far : Address(Counter.CounterMsg)
> send(far, Counter.Inc(5))
> Address.call(far, Counter.Get, 1000)
Some(5) : Option(Int)
```

Chapter 1's counter ended with its shell; this shell runs to the end of the tour. `foo`'s terminal says `the peer a connected`.

`Peer.spawn` starts `count` on `foo` and answers an `Either`: `Right(address)`, or `Left(error)` with the reason it could not. `let far <-` binds the address inside a `Right`, as `<-` does in a block (the guide's §2.7). On a `Left` it binds no name and shows the reason. Where no peer is named `foo`, it shows `Left(Io.NotListed)`, as in a shell started without `--config-dir a`, since that shell lists no peer. The shell connected to `foo` when the spawn needed it, and `count` crossed with the spawn, since `foo` had none of its code. The counter there is then the counter of chapter 1: the same `send`, the same call, the same answer. That is *Why Ernest*'s claim *Code travels*: a process started on another node brings its code along, and nothing was installed first.

One thing on the page is not promised: that the `Inc` reaches `foo`'s counter before the `Get`. Each input runs in a process of its own, and messages keep their order only from one sender (the guide's §5.1 and §9.3).

## 3. The client

`counter.ern` gains a function that reads a line, does what the line says, and answers what to print:

```ernest
export fn apply(counter : Address(CounterMsg), line : String) : String =
    match String.words(line) {
        ["inc", text] ->
            match String.toInt(text) {
                Some(amount) -> {
                    send(counter, Inc(amount));
                    "ok"
                }
              | None ->
                    "not a number: \{text}"
            }
      | ["get"] ->
            match Address.call(counter, Get, 1000) {
                Some(total) -> Int.toString(total)
              | None -> "no answer"
            }
      | _ ->
            "unknown: \{line}"
    }
```

At the shell, the module is compiled again and the function tried on both counters:

```console
> :reload
Counter, compiled again
> Counter.apply(counter, "inc 3")
"ok" : String
> Counter.apply(far, "get")
"5" : String
```

In passing, `apply` shows the part of the language that computes with values (the guide's §2). A `match` over the list of words has a pattern for each shape of line. An `Option`, `Some(amount)` or `None`, holds a number that may not parse. A hole writes a value into a string, `\{text}`. `apply` sends an `Inc` without waiting and answers `"ok"`, and asks for the total with the call of chapter 1.

`:reload` compiles again every loaded module whose source changed. Here it says only `Counter, compiled again`: no type changed, so every binding of the session stands as it was (the guide's §9.3). The counter's address is a value like any other, so the same `apply` serves the counter here and the one on `foo`, which still holds its 5.

## 4. A fault

`count` refuses a negative amount, and `watch` hears a counter's end:

```ernest
type WatchMsg = Ended(Down)

export fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) -> {
            if amount < 0 then fault("a negative amount") else Unit;
            count(total + amount)
        }
      | Get(reply) -> {
            answer(reply, total);
            count(total)
        }
    }

export fn watch(counter : Address(CounterMsg)) : Unit receiving WatchMsg = {
    monitor(Process.fromAddress(counter), Ended);
    receive {
        Ended(Down(=reason)) -> Io.println("the counter ended: " <> Io.show(reason))
    }
}
```

The counter of chapter 3 keeps the loop it was started with (the guide's §4.6), so `kill` ends it from outside and a new one is spawned on the new loop. `kill` takes a process, as `monitor` does, and `Process.fromAddress` gives the process behind an address. The new counter is given a bad amount:

```console
> :reload
Counter, compiled again
> kill(Process.fromAddress(counter))
> let counter = spawn(fn() = Counter.count(0))
counter : Address(Counter.CounterMsg)
> Counter.apply(counter, "inc -1")
"ok" : String
the process <process.204> of $Session1.input 11:1 faulted: a negative amount
    Counter$3.count:8
> Counter.apply(counter, "get")
"no answer" : String
```

`fault` ends the process with its cause, and nothing catches it: there is no handler to write (the guide's §6.3). Below, a process that must outlive a fault is restarted. The `inc -1` answers `"ok"`, since a send does not wait. The fault is reported as the counter meets it, with the process, the input that spawned it and the place it faulted. The input is `$Session1.input 11:1`, in the session numbered on the shell's first line, and the place is `Counter$3.count:8`. The report and the answer are written as each happens, in no fixed order. The next `get` has no one to answer it.

The `$3` is the third version of the module in this session. The reload of this chapter compiled that version, and the frame runs its code.

A counter that must come back is started under `restarting`, and a watcher monitors it:

```console
> let counter = spawn(restarting(RestartLimit(restarts = 1, within = 3600000), fn() = Counter.count(0)))
counter : Address(Counter.CounterMsg)
> let watcher = spawn(fn() = Counter.watch(counter))
watcher : Address(Counter.WatchMsg)
> Counter.apply(counter, "inc 2")
"ok" : String
> Counter.apply(counter, "inc -1")
"ok" : String
the process <process.209> of $Session1.input 14:1 faulted, restarted: a negative amount
    Counter$3.count:8
> Counter.apply(counter, "get")
"0" : String
```

After a fault, a process started under `restarting` runs its function again from the start, its mailbox emptied and its address kept (the guide's §6.5). So `counter` is still good, and the count is gone: `"0"`. That is *Why Ernest*'s claim *A restart keeps the address*. The limit allows one restart in an hour, so the next fault within that hour is the end:

```console
> Counter.apply(counter, "inc -1")
"ok" : String
the process <process.209> of $Session1.input 14:1 faulted: a negative amount
    Counter$3.count:8
the counter ended: Fault("a negative amount")
```

The line names `<process.209>` again, since the restart ran the function in the same process.

`watch` gives `monitor` the constructor that wraps the end in the watcher's own type, so the end arrives as `Ended(Down(...))`. The reason in the `Down` is the fault: `Fault` with its cause (the guide's §5.2). The pattern `Down(=reason)` binds the field `reason` to a variable of the same name, a *pun* (the guide's §2.6).

A program binds the address of a process started under `restarting` at the top of a module and sends to it by name, and the restart keeps the binding good. That is a *service* (the guide's §6.5), which the tour's counters at the prompt do not need. The counter on `foo` has felt none of this.

## 5. Per key

The counter now counts per key, which is why the program gets another module, a build and a test. `tally.ern`, a second file beside `counter.ern`:

```ernest
export abstract type Tally(k) = Tally(Map(k, Int))

export fn empty() : Tally(k) =
    Tally(Map.empty)

export fn inc(Tally(counts) : Tally(k), key : k, amount : Int) : Tally(k) =
    Tally(Map.update(counts, key, fn(count) = Option.withDefault(count, 0) + amount))

export fn get(Tally(counts) : Tally(k), key : k) : Int =
    Option.withDefault(Map.get(counts, key), 0)

export fn report(Tally(counts) : Tally(k)) : List(#(k, Int)) needs k.compare =
    List.sortBy(Map.toList(counts), fn(#(key, _)) = key)
```

Below are `counter.ern`'s type, its loop, the helper that writes a report, and two tests. In `tour/5/`, `apply` gains a key, as in `inc apples 2` and `get apples`, and gains a `report`. The second test is the tour's one planted mistake: it waits for a message nothing sends.

```ernest
export type CounterMsg =
    Inc(key : String, amount : Int)
  | Get(key : String, reply : Reply(Int))
  | Report(Reply(List(#(String, Int))))

type TestMsg = Reported(List(#(String, Int)))

export fn count(tally : Tally.Tally(String)) : Unit receiving CounterMsg =
    receive {
        Inc(=key, =amount) -> {
            if amount < 0 then fault("a negative amount") else Unit;
            count(Tally.inc(tally, key, amount))
        }
      | Get(=key, =reply) -> {
            answer(reply, Tally.get(tally, key));
            count(tally)
        }
      | Report(reply) -> {
            answer(reply, Tally.report(tally));
            count(tally)
        }
    }

fn shown(entries : List(#(String, Int))) : String =
    String.join(List.map(entries, fn(#(key, total)) = "\{key}: \{total}"), ", ")

let countsPerKey : Test.Case(m) = Test.Case(name = "counts per key", run = fn() = {
    let counter = spawn(fn() = count(Tally.empty()));
    let _ = apply(counter, "inc apples 2");
    let _ = apply(counter, "inc apples 1");
    Test.equal(apply(counter, "get apples"), "3")
})

let reports : Test.Case(TestMsg) = Test.Case(name = "reports", run = fn() = {
    let counter = spawn(fn() = count(Tally.empty()));
    let _ = apply(counter, "inc apples 2");
    receive {
        Reported(entries) -> Test.equal(entries, [#("apples", 2)])
    }
})
```

`Tally` is an *abstract type*: only its own module can use its constructor, so `counter.ern` holds a tally through `empty`, `inc`, `get` and `report` and never sees the map inside (the guide's §7.2). `report` sorts by the key and says what it needs of the key's type, `needs k.compare`. At the call in `count` you wrote no `compare`, and the compiler supplied the `compare` of `String`. That is the requirement of *Why Ernest*'s claim *Little else*. A generic function names the operations it needs of its type, and at each call the compiler supplies the operations of the type used there (the guide's §7.3).

The rest of the notation is in the guide's §2: `#(k, Int)` is a tuple, and a constructor's fields may be named and are matched by name. `Tally(counts) : Tally(k)` takes a parameter apart in the head, and `let _ =` discards a value on purpose. The second test's type, `Test.Case(TestMsg)`, is the mailbox in the type once more: its `run` receives, so the type says what it receives. The first test's type, `Test.Case(m)`, leaves the mailbox type open, since that test's `run` receives nothing.

In your own terminal:

```console
$ ern build .
$ ern test counter.erc
counts per key: passed
reports: faulted: deadlock
    Counter.reports:71
    1 process of Counter.reports:69 waits in Counter.count:11
2 cases, 1 failed
```

`ern build .` compiles both modules, and `ern test` runs every `Test.Case` the program declares. The planted test waits for a `Reported` that no process sends. Where your test framework would wait for its timeout, the runtime ends the test with a fault, and the trace names the line of the `receive` it waits in (the guide's §5.4). That is *Why Ernest*'s claim *A deadlock of the whole program is found*: a program started without a configuration directory faults with a trace when every process waits for a message none can send.

Beneath the trace come the processes left waiting, one line for each group of processes that share a spawn site and the frame they wait in. Here that is only the planted test's counter: the first test's counter was killed as that test ended (the guide's §7.1).

Chapter 6 fixes the test with a `Report` call in place of the `receive`.

At the shell, the reload brings the new type in, and the counter on `foo` is still of the old one:

```console
> :reload
Tally, from tally.erc
Counter, compiled again
Counter.CounterMsg changed: the bindings counter and far are of its previous version, Counter$3.CounterMsg
> Counter.apply(far, "inc apples 2")
input 21:1:15: [type-mismatch] the argument does not fit Counter.apply: expected Address(Counter.CounterMsg), found Address(Counter$3.CounterMsg)
1 | Counter.apply(far, "inc apples 2")
  | ------------- Counter.apply : (Address(Counter.CounterMsg), String) -> String
  |               ^^^
  | = help: the types differ at Counter.CounterMsg and Counter$3.CounterMsg; Counter$3.CounterMsg is of a previous version of Counter, which a reload replaced
> kill(Process.fromAddress(far))
```

`:reload` brings `Tally` in from the build and compiles `Counter` again, and this time a type changed. Each reload makes a *version* of the module, counted from the first load; `Counter$3` is the third, as in chapter 4's trace. A trace numbers every version but the first. A type is numbered only where the version that holds it is no longer current. `CounterMsg` did not change from the first version to the third, so the three versions share it. The shared type takes the number of the newest of the three, `Counter$3.CounterMsg` (report §11.2). A process keeps its mailbox type for life. So the two counters spawned under the old type are of `Counter$3.CounterMsg`: `counter`, bound in chapter 4 and since ended, and `far`, spawned in chapter 2 under the first version. The compiler refuses them the new protocol and gives the reason.

*Why Ernest*'s claims *Code travels* and *The mailbox in the function's type* meet here. A process on another node that has run since chapter 2 cannot be sent what it does not take. Only `far`, bound before the reload, still reaches that process. That process is killed. Chapter 8 changes a counter's code without a kill, through the door chapter 6 gives it. A new counter counts per key:

```console
> let counter = spawn(fn() = Counter.count(Tally.empty()))
counter : Address(Counter.CounterMsg)
> Counter.apply(counter, "inc apples 2")
"ok" : String
> Counter.apply(counter, "inc pears 1")
"ok" : String
> Counter.apply(counter, "inc apples 1")
"ok" : String
> Counter.apply(counter, "report")
"apples: 3, pears: 1" : String
```

## 6. The door

The counter gets the door by which new code will reach it, and its protocol splits in two: what a client sends, and what the counter itself takes. `start` makes a counter where it is called and answers an address for clients. `watch` and `apply` change only to take `Address(ClientMsg)`, and `shown` is unchanged:

```ernest
export type ClientMsg =
    Inc(key : String, amount : Int)
  | Get(key : String, reply : Reply(Int))
  | Report(Reply(List(#(String, Int))))

type CounterMsg =
    Client(ClientMsg)
  | Upgrade(next : (Tally.Tally(String)) -> Unit receiving CounterMsg)

type WatchMsg = Ended(Down)

export fn start() : Address(ClientMsg) =
    adapted(spawn(fn() = count(Tally.empty())), Client)

export fn count(tally : Tally.Tally(String)) : Unit receiving CounterMsg =
    receive {
        Client(message) -> count(handle(tally, message))
      | Upgrade(=next) -> next(tally)
    }

fn handle(tally : Tally.Tally(String), message : ClientMsg) : Tally.Tally(String) =
    match message {
        Inc(=key, =amount) -> {
            if amount < 0 then fault("a negative amount") else Unit;
            Tally.inc(tally, key, amount)
        }
      | Get(=key, =reply) -> {
            answer(reply, Tally.get(tally, key));
            tally
        }
      | Report(reply) -> {
            answer(reply, Tally.report(tally));
            tally
        }
    }
```

The tests spawn with `start()`, and the second asks for its report instead of waiting for one:

```ernest
let reports : Test.Case(m) = Test.Case(name = "reports", run = fn() = {
    let counter = start();
    let _ = apply(counter, "inc apples 2");
    Test.equal(Address.call(counter, Report, 1000), Some([#("apples", 2)]))
})
```

In your own terminal, both pass:

```console
$ ern build .
$ ern test counter.erc
counts per key: passed
reports: passed
2 cases, 0 failed
```

At the shell, the reload, a spawn the compiler refuses, and both counters started again from `start`:

```console
> :reload
Counter, compiled again
Counter.CounterMsg changed: the binding counter is of its previous version, Counter$4.CounterMsg
> Peer.spawn("foo", fn() = Counter.count(Tally.empty()), 5000)
input 29:1:19: [node-bound-value] Peer.spawn starts a process whose mailbox type Counter.CounterMsg is bound to its node, since it holds a function
1 | Peer.spawn("foo", fn() = Counter.count(Tally.empty()), 5000)
  |                   ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  | = help: start it on the peer from `Peer.compute`, whose function spawns it and answers an adapted address of a type that crosses, or keep a function on this node and send the process values that cross
> kill(Process.fromAddress(counter))
> let counter = Counter.start()
counter : Address(Counter.ClientMsg)
> let far <- Peer.compute("foo", fn() = Counter.start(), 5000)
far : Address(Counter.ClientMsg)
> Counter.apply(counter, "inc apples 2")
"ok" : String
> Counter.apply(far, "inc apples 3")
"ok" : String
> Counter.apply(far, "inc pears 1")
"ok" : String
> Counter.apply(far, "report")
"apples: 3, pears: 1" : String
```

`Upgrade` carries the loop the counter is to run next, a function of the same type as `count`. The loop switches to it with a tail call and keeps the tally (the guide's §4.6). A function cannot cross to another node as a value, so a type that carries one is *bound* to its node. `Peer.spawn` refuses the loop that receives such a type (the guide's §8.3). The spawn of chapter 2 carried `count` as code, by its hash. A message to this process could carry a function as a value, and nothing carries such a value across.

So the counter's messages are two types. `ClientMsg` is what a client sends, a type that crosses. `CounterMsg` wraps each client message in `Client` and adds the door. `start` spawns the loop and answers an *adapted address*, an `Address(ClientMsg)` whose messages reach the counter as `Client(...)` (the guide's §5.5). The client, `apply`, knows nothing of the door. An adapted address crosses to another node though it holds `Client`, since the function it holds never leaves the node that made the address. When a message to the adapted address comes from another node, a process that the runtime keeps for the address wraps the message on the counter's node before the counter sees it.

The type changed again, so chapter 5's counter is killed and its tally lost, as a restart loses a tally. From here the counter's type does not change, and the tally is kept through everything that follows.

`Peer.compute` runs a function on the named peer and answers its value, here the address that `start` answers on `foo`. `Tally`, which `foo` never had, crossed with the compute, as `count` did with the spawn in chapter 2: *Code travels* once more. This compute is why `Tally.empty` is a function and not a top-level binding. `Tally(Map.empty)` is no constant, so a binding of it would have its value only on a node that loaded the module, and `foo` loaded nothing (the guide's §8.1).

A program that did not start a process finds that process as a service, by the service's name and the hash of its message type (the guide's §8.2). Both counters are spawned plain, with no `restarting` around them. A restart runs the function it was given, so a counter moved to new code through its door would fall back to the old loop at its next fault (the guide's §8.4).

## 7. Work anywhere

For one page, this chapter leaves the counter. `counter.ern` gains a question to the host and some invented work, the primes below a number:

```ernest
export fn schedulers() : Int =
    systemInfo(Foreign.atom("schedulers"))

foreign fn systemInfo(item : Foreign.Term) : Int =
    "erlang:system_info/1"

export fn primes(below : Int) : Int = {
    Io.println("counting the primes below \{below}");
    List.size(List.filter(List.range(2, below - 1), isPrime))
}

fn isPrime(number : Int) : Bool =
    hasNoDivisorFrom(number, 2)

// A divisor above the square root of `number` pairs with one below it,
// so the search stops there.
fn hasNoDivisorFrom(number : Int, divisor : Int) : Bool =
    divisor * divisor > number || number % divisor != 0 && hasNoDivisorFrom(number, divisor + 1)
```

First the question, asked on each bare node:

```console
> :reload
Counter, compiled again
> Peer.compute("foo", fn() = Counter.schedulers(), 5000)
Right(8) : Either(Io.Error, Int)
> Peer.compute("bar", fn() = Counter.schedulers(), 5000)
the peer bar connected
Right(8) : Either(Io.Error, Int)
```

`schedulers` asks the host through a `foreign fn`, which declares the Ernest type of a host function (the guide's §8.5). `erlang:system_info/1` takes an atom, so the question is passed as one. Each node answers the number of schedulers on its machine, 8 on the machine the page was run on. The declaration promised an `Int`, and the runtime checked the answer against it as it arrived. Where the declaration says `: String`, the same call faults its caller at the crossing with `the return of foreign function erlang:system_info/1 does not match String: is 8`. The message names the function, the type and what the host returned. That is *Why Ernest*'s claim *The mailbox in the function's type*, whose check holds for what the host answers too.

The shell connected to `bar` when the first compute on it needed to, and `bar`'s terminal says `the peer a connected`. Both peers are now connected. Each told the shell how busy it is as it connected, so the computes below, which name no node, have utilizations to choose by. Before any peer has told it, such a compute answers `Left(Io.Unreachable)`.

Then the work, three times, naming no node:

```console
> Peer.utilizations()
[#("foo", 0.0, 720), #("bar", 0.25, 387)] : List(#(String, Float, Int))
> Peer.computeAnywhere(fn() = Counter.primes(200000), 5000)
Right(17984) : Either(Io.Error, Int)
> Peer.computeAnywhere(fn() = Counter.primes(200000), 5000)
Right(17984) : Either(Io.Error, Int)
> Peer.computeAnywhere(fn() = Counter.primes(200000), 5000)
Right(17984) : Either(Io.Error, Int)
```

Each compute printed `counting the primes below 200000` in the terminal of the node that ran it. In the page's run, `foo` ran all three. `Peer.computeAnywhere` takes the less busy peer by what each last told the shell. `Peer.utilizations()` lists each peer with its utilization and how many milliseconds ago it said so (the guide's §8.1, *Which peer*). `bar`'s 0.25 is what it read as it connected. Five seconds later `bar` tells the shell again. Both peers then read near 0.0, and the computes fall on either node. Nothing was installed on `foo` or `bar`, and nothing named either. That is *Why Ernest*'s claim *Code travels*: a computation that names no node goes to the less busy of two peers drawn at random, and no program is deployed first.

The number is written into each lambda. A `let` typed at the prompt, even of a constant, binds a name on the session's node, and no peer has that name. A function that captures the name is not started on a peer (the guide's §9.3). After `let below = 200000`, `Peer.computeAnywhere(fn() = Counter.primes(below), 5000)` answers `Left(Io.NotLoaded("the binding $Session1.below has no value here"))`, and the peer that the compute fell on says so on its terminal too. A block's local crosses with the lambda that captures it, so `{ let n = below; Peer.computeAnywhere(fn() = Counter.primes(n), 5000) }` runs.

## 8. The fix

A client's bad amount ends the counter and its tally, and a restart would start it from nothing. The new loop, written beside the old one, passes a bad amount over. It has a name of its own, so that `Code.running` tells the counters still on the old loop from those moved to the new one. `start` spawns it, and `move` moves every counter on its node:

```ernest
export fn start() : Address(ClientMsg) =
    adapted(spawn(fn() = countGuarded(Tally.empty())), Client)

export fn countGuarded(tally : Tally.Tally(String)) : Unit receiving CounterMsg =
    receive {
        Client(Inc(=amount)) when amount < 0 -> countGuarded(tally)
      | Client(message) -> countGuarded(handle(tally, message))
      | Upgrade(=next) -> next(tally)
    }

export fn move() : Unit =
    List.forEach(Code.running(count), fn(counter) = send(counter, Upgrade(next = countGuarded)))
```

The counters move first at the shell that is `a`, then at a shell attached to `foo`. That shell is a prompt on a node started with none of the program's code, and no compute carries the move there. First on this node:

```console
> :reload
Counter, compiled again
> Code.running(Counter.count)
[<address.221>] : List(Address(Counter.CounterMsg))
> Code.running(Counter.countGuarded)
[] : List(Address(Counter.CounterMsg))
> Counter.move()
> Counter.apply(counter, "report")
"apples: 2" : String
> Code.running(Counter.count)
[] : List(Address(Counter.CounterMsg))
> Code.running(Counter.countGuarded)
[<address.221>] : List(Address(Counter.CounterMsg))
> Counter.apply(counter, "inc apples -1")
"ok" : String
> Counter.apply(counter, "report")
"apples: 2" : String
```

`Code.running(f)` lists the processes on this node that are running `f`, or an earlier definition of the same name with the same message type as `f`, within the limits the guide states. So the two lists show the two versions side by side. `Code.running` is a *primitive*, an operation beneath what Ernest writes. Its argument `f` is the name of a top-level `fn` (the guide's §8.4).

`move` sends each counter on the old loop its `Upgrade`, whose `next` is a function on this node that never crosses. Each counter switches to `countGuarded` with its tally in hand. The next input, the `report`, was answered after the `Upgrade`. A `send` puts its message in the mailbox before it returns, and the shell runs an input only once the one before it has ended (the guide's §1.2 and §4.1). The lists then read the other way round, the same address in each, which shows where the process now runs.

`Client(Inc(=amount)) when amount < 0` names one field and guards the clause (the guide's §2.6). A negative amount is now passed over, and the tally stands.

Then on `foo`, which never had `countGuarded` or `move`, from a shell *attached* to it. The attached shell runs its inputs on `foo`, and the terminal and the files stay with the node the shell starts from. That node is `ops`, which `foo` lists without an address (the deployment guide's §5). In your own terminal, make `ops` as `a` was made, with no `--listen`:

```console
$ ern config --config-dir ops
created ops
-----BEGIN PUBLIC KEY-----
MCowBQYDK2VwAyEATN5sCXrynIquQLA6+WkGN5RrSe53fB6B1V7zAIIr7JI=
-----END PUBLIC KEY-----
$ ern config --config-dir ops --peer-dir foo
$ ern config --config-dir foo --peer-dir ops
$ ern reload --config-dir foo
```

`foo`'s terminal says `ernest.conf was read again` and `the peer ops was added`. Without the reload `foo` does not know `ops`, and the attach below is told `the peer foo is unreachable, or refused this node's key or its floor`. Then, in a fifth terminal, in your directory:

```console
$ ern shell --config-dir ops --attach foo
the peer foo connected
Ernest 0.17.0, session 1. :help for help.
> :load Counter
Tally, compiled from tally.ern
Counter, compiled from counter.ern
> Code.running(Counter.count)
[<address.131>] : List(Address(Counter.CounterMsg))
> Code.running(Counter.countGuarded)
[] : List(Address(Counter.CounterMsg))
> Counter.move()
```

`ops` says `the peer foo connected` as the shell dials, and `foo` says `the peer ops connected`. `:load` read `counter.ern` and `tally.ern` from your directory and sent them to `foo` as text. `foo` compiled them, as it compiles each input, and no compiled code crossed. The `count` that `foo` compiled from the source has the same name and message type as the `count` that crossed with chapter 6's compute, so `Code.running` lists the counter on `foo`. `move` ran on `foo` and sent the counter its `Upgrade` there, so no function crossed in a message. As on `a`, the `Upgrade` was in the mailbox before the input answered, and so before anything `a` sends next. Back at the shell that is `a`:

```console
> Counter.apply(far, "inc apples -1")
"ok" : String
> Counter.apply(far, "report")
"apples: 3, pears: 1" : String
```

At the attached shell the lists now read the other way round, as on `a`:

```console
> Code.running(Counter.count)
[] : List(Address(Counter.CounterMsg))
> Code.running(Counter.countGuarded)
[<address.131>] : List(Address(Counter.CounterMsg))
```

The counter on `foo`, the node started with none of this program's code, runs its new code with the tally it has counted since chapter 6. It is the same process on new code, its state kept, told by a message of its own type. The move lasts as long as the node: a node started again runs the build on its disk, and holds nothing a shell or a peer gave it (the deployment guide's §6.2).

`start` spawns `countGuarded` from here on, so a counter started after the fix runs it. `count` stays in the source, since its name and its message type are how the counters still on it are found. It may go once `Code.running(count)` is empty on every node. Nothing a node has loaded is unloaded while it runs, so a node reloaded without end grows with its versions (the deployment guide's §4.2). After a fix in `count` or in a function it calls, `Code.running(count)` would still find the counters, and after a change to `CounterMsg` it would not.

In your own terminal, run `ern stop --config-dir foo`. The attached shell ends with `foo`, where its session ran, and exits with status 0. Its last prompt is left as it stood, with the shell's line under it:

```console
> 
the node foo ended
```

The shell that is `a` says:

```console
the peer foo ended
> Counter.apply(far, "inc apples 1")
"ok" : String
> Counter.apply(far, "report")
"no answer" : String
```

`ern stop` ends a node in order, and each shell connected to it is told. `foo`'s own terminal says `Terminated`, the word your command shell uses for a job that the termination signal ended, with status 143 (the deployment guide's §1.4). `far` now names a process that ended with its node. `Counter.apply` answers `"ok"` for `inc`, whose message is dropped, and the `report` request ends at once with no one to answer it. A process that monitored the counter would have heard a `Down` with the reason `ProgramEnd`. A peer started again is reached by a new spawn or compute, since its processes are gone with it (the deployment guide's §2.3). `ern stop --config-dir bar` ends the rest, and the shell says `the peer bar ended`.

The tour ends here, where the operator's work begins. The deployment guide's §8 runs this move across three nodes with `examples/upgrade/`, and the deployment guide's §6.3 is the operator's side of it. The guide's §8.4 states the rule the move rests on, and the guide's §9 names the tools.

Libraries and programs written in Ernest, each in a repository of its own, are listed in [`site/packages.md`](../site/packages.md). Whole programs, each read in one sitting, are under [`examples/`](../examples/): work you know, written in Ernest, and what Ernest adds to a program on the Erlang runtime.
