# Frequently asked questions

The questions a reader of [*Programming in Ernest*](language.md) brings, each answered by what Ernest does. [Why Ernest](why.md) is the argument the answers rest on.

### It looks like Gleam. What differs?

In Ernest the process is part of the language, where Gleam's typed messaging is a well-made library over the runtime's processes. A receiving function names its mailbox type, and a `receive` reads only the mailbox of its own process, so the compiler checks every spawn and every receive against the function's type (the guide's §4).

A language can promise two things that a library cannot. A function that receives is refused in a process whose mailbox takes another type. A `Peer.spawn` of a function whose mailbox type is bound to its node is refused before the run (the guide's §8.3). Much else is alike. `spawn` types the address from the function, as `actor.new` in `gleam/otp` hands the parent a `Subject` of the actor's message type. A send of the wrong type is refused in both languages. A caller makes a `Reply` and hands it over in its request, as a Gleam caller makes a reply `Subject`, and `Address.call` is `process.call`. A call that gets no answer differs: Ernest's call answers `None` when its deadline passes or the callee ends first, where Gleam's call panics in both cases (the guide's §4.5).

Nodes are part of the language too. A node lists its peers by their public keys, and a spawn on a peer sends the peer the definitions it lacks, each known by a hash of its content (the guide's §8). A function generic in a type names what it needs of that type, `needs a.compare`.

The types are the same: Hindley-Milner as in ML, the types that Gleam made ordinary on the Erlang runtime. The look is the same too, and Ernest owes it to Gleam: `fn`, the pipe `|>`, the `..` update and the line comment. Every other form in Gleam was weighed against the design principles of report §0, and left out where it only gave a shorter way to write what the language already says.

Gleam's `Result(value, error)` is `Either(e, a)`, its parameters the other way round: `Ok` is `Right` and `Error` is `Left`. Gleam's `Nil` is `Unit`, and `Pid` is `Process` (report §9.1, §9.3).

Ernest compiles to the Erlang runtime, OTP 29, and to nothing else. Ernest lacks some things that Gleam has, among them a JavaScript target, a package manager, `gleam add` with hex behind it (the question on packages, below), and labeled arguments. It lacks Gleam's `use` expression too, which passes the rest of its block as a callback. Ernest also lacks the `actor` of `gleam/otp`, which handles OTP's system messages for the host's debugging and tracing tools. Nor does Ernest have a `Name` that a process registers under and a later process takes over, a pattern on a string's prefix such as `"inc " <> rest`, or a language server.

Ernest's `use` is Gleam's `import`: `use Shop.Order` lets `Order.parse` name `Shop.Order.parse`, and brings no name in unqualified. Gleam's opaque type is Ernest's abstract type, which another module compares only where the type's declaration ends in `derives equality` or `derives compare`. Gleam's record of functions is Ernest's operations record. Gleam's author is named in the [acknowledgments](../ACKNOWLEDGMENTS.md).

### Is this Unison on the Erlang runtime?

It began there. Ernest's core was taken from Unison's. Types are inferred, and a signature is optional except for a requirement, which is written and never inferred. Sums and products have exhaustive matching. Unison writes an effect in a function's type, and Ernest keeps one effect: what the function receives. Equality is structural, with none on functions, and a definition is known by the hash of its form.

Ernest left behind Unison's concurrency, its abilities, its exceptions and its codebase manager: it takes Erlang's processes whole and keeps modules and files. Ernest uses the hash to exchange code between nodes and to tell a module's versions apart, not to keep a store in place of files (report §8.7). Unison runs a distributed program on Unison Cloud, its hosted service, or with its software on machines of your own; Ernest's nodes are yours, with no service between them, each listed in the other's `ernest.conf`. Unison's founders are named in the [acknowledgments](../ACKNOWLEDGMENTS.md).

### Where are `gen_server` and the supervisors?

The language has the parts that `gen_server` and the supervisors were made of. A server is a `receive` loop that keeps its state in its arguments, and a request carries a `Reply`, which `Address.call` waits on with a deadline (the guide's §4.5).

In Ernest, the `code_change` that `gen_server` adds to the loop is a message of the process's own type that carries the new loop. The runtime does the work of `terminate`, since what a process opened ends with the process, and whoever monitors the process hears a `Down` with the reason. `sys`, with its suspend, its state read from outside and its trace, has nothing in its place: a shell attached to the node is the operator's window (the deployment guide's §5).

Failure arrives as a message. A `monitor` turns the end of the watched process, a `Down` with its reason, into a message of the watcher's own type. There are no links, no exit signals and no exceptions. A process is ended from outside by `kill` and by the program's end, and a worker that must end with its owner monitors it (the guide's §5.2, §5.3).

A process that must come back runs its function under `restarting`, which runs the function again in the same process when it faults, so its address holds. A service is a top-level binding that holds such an address. The binding is made when the program starts and holds the address for the program's life, so a node keeps no registry of its own processes. Past its restart limit the process ends, and the binding names an ended process for the rest of the run (the guide's §6.5).

A supervision tree is the standard library's `Supervisor`: a group with a strategy, `OneForOne`, `OneForAll` or `RestForOne`, and a restart limit. Its children are restarted in place with their addresses kept, and killed in the reverse of their order when the supervisor dies (the guide's §6.6). A child joins the group when it starts, so there is no `simple_one_for_one`. A child is killed, not asked to stop, so there is no shutdown timeout. Nothing stands in for `terminate` where a child is killed. A child that must write what it keeps is sent a message of its own protocol before the group is stopped. What a killed child kept is lost, since the runtime does not own it. At the program's end a process that subscribed with `Os.subscribeTermination` is told and waited for (the guide's §8.2).

A process replaces its own code by a message of its type that carries the new loop, but a restart runs the function the process was started with. So a process moved by such a message, under `restarting` or under a `Supervisor`, is back on its old loop at its next restart (the deployment guide's §6.3).

The guide's §6 builds these, and its §10 says what else an Erlang programmer finds in place of OTP's parts.

### Where are ETS, tracing, `observer`, `global`, `pg`, back pressure and releases?

A table is the library `Ets`, the host's table with Ernest types on it, owned by the process that made it and read and written by every process of its node (report Appendix G.1). There is no tracing and no `observer`. A shell attached to a node is the operator's window: its inputs run on the node, and `:processes` lists each process there by its spawn site and what it does (the deployment guide's §5). A `foreign fn` declared at an attached prompt reaches any function of the host on the node, the host's tracer too, and nothing in Ernest vouches for what the `foreign fn` does there.

There is no cluster-wide name in place of `global`: a service has one holder on each node that offers it. `Peer.find` answers the address of the holder on the first peer that offers the service, in the order `services` lists the peers under the service's name (the guide's §8.2). In place of `pg`, a program keeps its own group of processes across nodes, in a process that holds the members' addresses.

A mailbox is unbounded, as Erlang's is. Back pressure is left to the program: a credit the receiver grants, or a call. A process may wait in a `receive` for one message, a credit say, while others fill its mailbox. If a full mailbox held back a sender, it would hold back the sender of that message too, and both would wait for good. A release of a program is its `.erc` files beside `ern`. `ern build` writes those files, and the deployment guide runs them in its §1 and §6.

### How does Ernest talk to Erlang, and to the other languages on the runtime?

Through `foreign fn` and `foreign type`, the one door. A `foreign fn` names a function of the host, in any language the runtime runs, and declares its Ernest type, with nothing generated from the other side. A `foreign type` names a value that Ernest holds without looking inside (the guide's §8.5). A library of the host, such as one from hex, the BEAM's package index, is built by its own tools. `ern run`, `ern test` or `ern shell` takes it with `--libs-dir dir`, which puts each `dir/*/ebin` on the load path.

The foreign side promises the declared types. A return value that breaks the promise faults the caller when the call returns. The check walks the value, so its cost grows with the size of the value. When foreign code sends a message to an address the program handed it, the message is checked on delivery. So a compiled `receive` never sees a value of the wrong shape through such an address (report §8.4). A foreign function that delivers into its caller's own mailbox, declared `receiving M`, is trusted to deliver values of `M` alone, and nothing checks it. A delivery that such a function arranges after its call has returned is the one the runtime cannot see coming when it looks for a deadlock (the guide's §5.4).

The standard library stands on the host through such declarations, and an Ernest program is otherwise written in Ernest, as [Why Ernest](why.md) says. No Erlang or Elixir module is built with the program, and foreign code reaches the program only through an address or a function the program hands it.

### Why one mailbox per process, and not several typed channels?

A process receives values of one type, so every clause of a `receive` is checked against that type, and a clause that can never match is refused. A `receive` takes the first message a clause matches and leaves the others in the mailbox (the guide's §4.4).

A process that hears from several sources gives each an adapted address, `adapted(self(), Logged)`, where `Logged` is a constructor of the process's own type that wraps that source's messages as they arrive. Where another language opens a second channel, an Ernest process hands out such an address, a value sent to whoever should write to it (the guide's §5.5). The gain over channels is not that the protocol is one type but that the type is in the function. The loop runs only in a process of that type, and the compiler sees it at the spawn.

The cost of one mailbox per process falls on a library that waits on messages of its own. Such a library runs its own process and is reached by a call, where a channel would be made in the caller's process (the guide's §4.5).

### Why does a function that receives say `receiving M`, while one that only sends says nothing?

A `receive` reads the mailbox of the process the function runs in, and a mailbox takes messages of one type, so the function runs only in a process whose mailbox is of that type. `receiving M` states in the function's type that the function runs only in a process whose mailbox takes `M`. The compiler refuses to run the function anywhere else: as the function that a `spawn` starts in a process whose mailbox takes another type, or in a guard, which receives nothing (report §6.1, §5.9).

A send needs no such fact. The type of a send's message is in the address, `Address(M)`, and a send reads nothing of the sender's mailbox. Neither does a spawn, an answer, or a call, which waits on its reply and not on the caller's mailbox. So a function that only sends runs in any process and stands wherever a function receiving `M` is expected. Such a function says nothing, since a type carries what keeps messages safe and nothing of what a function does (report §0, principle 5).

### What does a typed mailbox catch, and what does it not?

A message is checked at both ends against the mailbox's one type. A `receive` is checked against it, and a clause that cannot run is refused: in a counter, `Inc(_) -> count(total)` after `Inc(amount)` is refused with `this clause can never match`. A `send` is checked against the type its address carries, and `send(counter, "increment")` is refused with `the argument does not fit send: expected CounterMsg, found String` (report §6.3, §6.5).

An address takes exactly its type and no smaller one. A client written to send only `Ticked`, a type whose one constructor is `Ticked`, is given an address of that type: `adapted(counter, fn(Ticked) = Inc(1))`. A message sent to that `Address(Ticked)` reaches the counter as `Inc(1)` (the guide's §5.5).

A `receive` need not cover its type, so the compiler accepts a request of the mailbox's type that no clause takes. The request waits in the mailbox for good, and the caller's `Address.call` answers `None` at its deadline (the guide's §4.4).

A `Reply` takes one answer. The compiler sees no error in a second answer. The second answer is dropped at run time, and the caller keeps the first (report §6.6). Whether a reply is answered at all is the next question.

### Is a forgotten answer caught?

Not by the compiler: a reply is a value, kept, passed on or dropped as any value is (the guide's §4.3). What protects the caller is the call it chose. `Address.call` has a deadline, and answers `None` when the deadline passes. `None` says that no answer came, and nothing of why. The deadline bounds only the wait for the answer, not what comes before that wait: a request that waits to be sent to a peer holds the call past the deadline (the guide's §8.2). Where the callee ends or restarts before it answers, the wait ends at once: `Address.call` answers `None`, and `Address.callForever` faults its caller (the guide's §4.5).

Where every process waits and nothing is in flight, the program ends with `Fault("deadlock")`. A node started with `--config-dir` detects no deadlock, nor does the shell while it holds the terminal (report §8.6, §11.2).

Nothing catches `Address.callForever` on a callee that lives on and never answers: the caller waits for as long as the callee lives. So `callForever` is for a callee that always answers, such as a queue's `Take`.

### Is there a type class, an interface or a trait?

Not as a construct. The members of a type are the functions its own module declares under the type's name, such as `Int.compare`, so a type has one `compare`. A member is declared by `fn T.compare` or `derives compare`. A function generic in `a` that needs the `compare` of `a` writes a requirement, `needs a.compare`, which names members of a closed set and is written, never inferred. A call writes nothing, since the compiler supplies the type's own member (report §4.9). Code written once over several representations takes a record of functions the program declares, and `Operations(..Set)` fills each field from the declaration of the same name in the module `Set` (the guide's §7.3).

*Little else* in [Why Ernest](why.md#little-else) shows a requirement, an abstract type and an operations record, with what sets a requirement apart from a class and what its closed set rules out.

### What does "needs no trusted network" mean?

That two nodes on two networks are the ordinary case, and the network between them is not trusted. Nodes talk over Erlang's own distribution, which Ernest sets up in one fixed way and not through the distribution's options. A node knows a peer by a name, a public key and an address in its own configuration. The node accepts a connection only from a listed key, under the name made from that key, and opens one TLS connection to a peer when an operation first needs it (report §8.7, §12.5).

A program's nodes talk where its configuration says and nowhere else, so there is no mesh. A node listens on one port at most, for its *carrier*, the host's distribution as a node runs it. A node finds a peer by the peer's listed address, so there is no port mapper. The carrier and the listed address are also why a plain Erlang node, started without Ernest, cannot be a peer. The key is the identity, so the configuration is the whole of what an operator reads to know who talks to whom ([the deployment guide](deployment.md)). The cookie on a node's command line is no secret and grants nothing (the deployment guide's §2.2).

### How is code replaced in a running program, and why not old and new code?

A process replaces its own loop by a message in its type that carries the new function, and switches with a tail call. So the replacement is a line of the program, and the type says when such a message may arrive (the guide's §4.6).

A module reloaded in the shell gets a version beside its earlier versions, each named. So a process still running the old version runs it to its end, and a value of an old type prints with that version's name (report §11.2). A version stays loaded for the node's life, one of the [known issues](../docs/known_issues.md); the deployment guide's §4.2 says when a node is restarted.

Across nodes a definition is known by the hash of its form, and for a function or a type the form holds the names of the definition and of its module. So two nodes agree on a function by its content, and not by a module's name alone, and a moved or renamed module is new code (report §8.7). In Erlang a module's name stands for whichever of its two loaded versions is current. A service's protocol evolves as a definition does. A service of a new message type is a new service, found by the new type's hash, and the old service runs on for the finders built against it.

### Why does a function spawned on a peer read the peer's top-level bindings, and not the spawner's?

Because a top-level `let` is where an Ernest program starts its processes: its initializer may spawn, send and call, and a service is such a binding (report §4.6). So each node has its own bindings, just as `Io.println` in a spawned function writes to the peer's terminal. What the function needs from where it was written is a capture, a parameter or a constant, and these cross with the code (the guide's §8.1).

Three answers exist to the question. Emerald and Obliq keep the free names of a moved closure pointing back at the site they live on, and each read of such a name is a round trip. Unison, Cloud Haskell and Spark's `object`s take a top-level definition as code, evaluated once where it runs. This answer is safe where the top level is pure, as Unison's abilities and Haskell's `IO` type make it. The third answer takes a rule from each of three systems. Erlang's funs make a top-level name belong to the receiving node, Scala's spores make a local an explicit capture, and Gleam's `const` makes a constant part of the code. Ernest takes the third answer, since its top level is not pure and a reader from Erlang predicts that answer.

### Why does Ernest have packages and no package manager?

A package is a directory with a manifest. `ern install` puts a package into the installation of Ernest, and the installation's own manifest names the package. A program outside a project uses the package from the installation. A project's manifest names the packages the project uses, each an archive that `ern unpack` unpacks under the project's `lib` (the guide's §9.6). No job resolves a version, and there is no lockfile and no registry.

Three things then hold of every program, and its files show each:

- A program is held to one manifest, its project's or the installation's.
- The manifest names every package the program loads, including the packages reached through another package.
- It names each at the version the program is built with.

So a package that brings a thousand others costs its user a thousand entries.

Nothing chooses a version. `ern build` and `ern install` hold the manifests to each other, and refuse a package that needs another package at a later version than the program's manifest names.

No job runs code of a package while it unpacks, installs or builds it. `ern unpack` and `ern install` read no network, and a package's code first runs under `ern run`, `ern test` or `ern shell`.

The three things have a cost. To take a new version of a package that other packages use, the author edits the program's manifest by hand, or installs the version by hand, since nothing resolves it.

None of this makes a package safe to run. A named package's `ebin` holds compiled Erlang, and `--libs-dir` lets in any library of the host's. What holds is that no package is loaded unnamed.

### Why `fn(x) = ...` for a lambda, and not `x -> ...`?

It begins with `fn`, so a reader and the parser see a lambda begin at its first word. A function's number of arguments is part of its type, and `fn(x, y)` shows that number where the lambda is written, in the form a declaration and a call already have (report §5.3).

### Why is the compiler so strict, and why does it give no warnings?

A program builds or it does not, so that a program that builds meets every rule, and its reader knows which rules those are. A warning would be a rule the compiler states and does not hold. A program built with warnings would be one whose author decided each warning, or did not, and its reader cannot tell which.

The rules are few, and each catches a mistake concurrent programs are prone to. One is a message of a type the process does not take. Another is a value, such as a failure, that a statement drops without `let _` (the guide's §0). A third is a constructor a `match` leaves out (the guide's §2.3).

The compiler leaves habits of style alone: `ern format` lays the code out, and the reader's eye does the rest.
