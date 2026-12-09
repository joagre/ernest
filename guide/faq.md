# Frequently asked questions

The questions a reader of [*Programming in Ernest*](language.md) brings, each answered by what Ernest does. [Why Ernest](why.md) is the argument the answers rest on.

### It looks like Gleam. What differs?

The process is the language, where Gleam's typed messaging is a well-made library over the runtime's processes. A function that receives names its mailbox's type, and a `receive` reads only the mailbox of its own process, so the compiler checks every spawn and every receive against the function's type (the guide's §4).

That is what a language can promise and a library cannot: a function that receives is refused in a process whose mailbox takes another type, and a `Peer.spawn` of a function whose mailbox type is bound to its node is refused before the run. Much else is alike. `spawn` types the address from the function, as `gleam/otp`'s `actor.new` hands its parent a `Subject` of its message type. A send of the wrong type is refused in both languages. A caller makes a `Reply` and hands it over in its request, as a Gleam caller makes a reply `Subject`, and `Address.call` is `process.call`. A call that gets no answer differs: Ernest's answers `None` when its deadline passes or the callee ends first, where Gleam's panics in both cases (the guide's §4.5).

Nodes are the language too: a node lists its peers by their public keys, and a spawn on a peer sends it the definitions it lacks, each known by a hash of its content (the guide's §8). A function generic in a type names what it needs of that type, `needs a.compare`.

The types are the same, Hindley-Milner as in ML, which Gleam made ordinary on the Erlang runtime, and so is the look, which Ernest owes Gleam: `fn`, the pipe `|>`, the `..` update, foreign declarations as the one door to Erlang, and the line comment. Every other form of Gleam's was weighed against the design principles of report §0, and left out where it only gave a shorter way to write what the language already says.

Gleam's `Result(value, error)` is `Either(e, a)`, its parameters the other way round: `Ok` is `Right` and `Error` is `Left`. Gleam's `Option` is `Optional`, `Nil` is `Unit`, and `Pid` is `Process` (report §9.1, §9.3).

Ernest compiles to the Erlang runtime, OTP 29, and to nothing else. What Gleam has and Ernest lacks includes a JavaScript target, a package manager, `gleam add` with hex behind it (the question on packages, below), labeled arguments, `use`, `gleam/otp`'s `actor`, which handles OTP's system messages for the host's debugging and tracing tools, a `Name` that a process registers under and a later process takes over, a pattern on a string's prefix, `"inc " <> rest`, and a language server. Gleam's opaque type is Ernest's abstract type, which another module compares only where its declaration ends in `derives equality` or `derives compare`, and its record of functions is the operations record. Gleam's author is named in the [acknowledgments](../ACKNOWLEDGMENTS.md).

### Is this Unison on the Erlang runtime?

It began there. Ernest's core was taken from Unison's: types inferred, with a signature optional except for a requirement, which is written and never inferred; sums and products with exhaustive matching; an effect written in a function's type, of which Ernest keeps one, what the function receives; structural equality, with none on functions; and a definition known by the hash of its form.

Left behind are Unison's concurrency, its abilities, its exceptions and its codebase manager: Ernest takes Erlang's processes whole and keeps modules and files. The hash serves the exchange of code between nodes and a module's versions, not a store in place of files (report §8.7). Unison runs a distributed program on Unison Cloud, its hosted service, or with its software on machines of your own; Ernest's nodes are yours, with no service between them, each listed in the other's `ernest.conf`. Unison's founders are named in the [acknowledgments](../ACKNOWLEDGMENTS.md).

### Where are `gen_server` and the supervisors?

In the language, as what they were made of. A server is a `receive` loop that keeps its state in its arguments, and a request carries a `Reply`, which `Address.call` waits on with a deadline (the guide's §4.5).

Of what `gen_server` adds to the loop, `code_change` is a message of the process's own type that carries the new loop. `terminate`'s work is the runtime's, since what a process opened ends with it, and the other side hears a monitor's `Down` with the reason. `sys`, with its suspend, its state read from outside and its trace, has nothing in its place: a shell attached to the node is the operator's window (the deployment guide's §5).

Failure arrives as a message. A `monitor` turns the watched process's end, a `Down` with its reason, into a message of the watcher's own type, and there are no links, no exit signals and no exceptions. A process is ended from outside by `kill` and by the program's end, and a worker that must end with its owner monitors it (the guide's §5.2, §5.3).

A process that must come back runs its function under `restarting`, which runs the function again in the same process when it faults, so its address holds. A service is a top-level binding that holds such an address, made when the program starts and good for its life, which is why a node keeps no registry of its own processes. Past its restart limit the process ends, and the binding names an ended process for the rest of the run (the guide's §6.5).

A supervision tree is the standard library's `Supervisor`: a group with a strategy, `OneForOne`, `OneForAll` or `RestForOne`, and a restart limit. Its children are restarted in place with their addresses kept, and killed in the reverse of their order when the supervisor dies (the guide's §6.6). A child joins the group when it starts, so there is no `simple_one_for_one`, and a child is killed, not asked to stop, so there is no shutdown timeout. Nothing stands in for `terminate` where a child is killed: a child that must write what it keeps is sent a message of its own protocol before the group is stopped, and what a killed child kept, which the runtime does not own, is lost. At the program's end a process that subscribed with `Os.subscribeTermination` is told and waited for (the guide's §8.2).

A process replaces its own code by a message of its type that carries the new loop, but a restart runs the function the process was started with: a process under `restarting` or a `Supervisor` that such a message moved is back on its old loop at its next fault (the deployment guide's §6.3).

The guide's §6 builds these, and its §10 says what else an Erlang programmer finds in place of OTP's parts.

### Where are ETS, tracing, `observer`, `global`, `pg`, back pressure and releases?

A table is the library `Ets`, the host's table with Ernest types on it, owned by the process that made it and read and written by every process of its node (report Appendix G.1). There is no tracing and no `observer`. A shell attached to a node is the operator's window: its inputs run on the node, and `:processes` lists each process there by its spawn site and what it does (the deployment guide's §5). A `foreign fn` declared at an attached prompt reaches any function of the host's on the node, the host's tracer too, and nothing in Ernest vouches for what it does there.

In place of `global`, a service has one holder on each node that offers it, and a find answers the address offered by the first peer that offers it, in the order the configuration lists them (the guide's §8.2). In place of `pg`, a group of processes across nodes is the program's own, a process that keeps their addresses.

A mailbox is unbounded, as Erlang's is, and back pressure is the program's, a credit the receiver grants or a call. A full mailbox that held a sender would hold a caller waiting on that sender's reply, and the two would wait for good. A release of a program is its `.erc` files beside `ern`, which `ern build` writes and the deployment guide's §1 and §6 run.

### How does Ernest talk to Erlang, and to the other languages on the runtime?

Through `foreign fn` and `foreign type`, the one door. A `foreign fn` names a function of the host's, in any language the runtime runs, and declares its Ernest type, with nothing generated from the other side; a `foreign type` names a value Ernest holds without looking inside (the guide's §8.5). A library of the host's, such as one from hex, the BEAM's package index, is built by its own tools and given to `ern run`, `ern test` or `ern shell` with `--libs-dir dir`, which puts each `dir/*/ebin` on the load path.

The foreign side promises the declared types. A return value that breaks the promise faults the caller when the call returns; the check walks the value, and so costs with its size. A message foreign code sends to an address the program handed it is checked on delivery, so a compiled `receive` never sees a value of the wrong shape from it (report §8.4). A foreign function that delivers into its caller's own mailbox, declared `receiving M`, is trusted to deliver values of `M` alone, and nothing checks it. A delivery it arranges after its call has returned is the one the look for a deadlock cannot see coming (the guide's §5.4).

The standard library stands on the host through such declarations, and an Ernest program is otherwise written in Ernest, as [Why Ernest](why.md) says: no Erlang or Elixir module is built with it, and foreign code reaches it only through what the program hands it, an address or a function.

### Why one mailbox per process, and not several typed channels?

A process receives values of one type, so every clause of a `receive` is checked against that type, and a clause that can never match is refused. A `receive` takes the first message a clause matches and leaves the others in the mailbox (the guide's §4.4).

A process that hears from several sources gives each an adapted address, `adapted(self(), Logged)`, where `Logged` is a constructor of the process's own type that wraps that source's messages as they arrive. Where another language opens a second channel, an Ernest process hands out such an address, a value sent to whoever should write to it (the guide's §5.5). The gain over channels is not that the protocol is one type but that the type is in the function: the loop runs only in a process of that type, and the compiler sees it at the spawn.

Its cost is the library that waits on messages of its own: it runs a process of its own and is reached by a call, where a channel would be made in the caller's process (the guide's §4.5).

### Why does a function that receives say `receiving M`, while one that only sends says nothing?

A `receive` reads the mailbox of the process the function runs in, and a mailbox takes messages of one type, so the function runs only in a process whose mailbox is of that type. `receiving M` is that fact in the function's type, and the compiler refuses to run the function anywhere else: as the function a `spawn` starts with a mailbox of another type, or in a guard, which receives nothing (report §6.1, §5.9).

A send needs no such fact. What it sends is in the address, `Address(M)`, and it reads nothing of the sender's mailbox; neither does a spawn, an answer, or a call, which waits on its reply and not on the caller's mailbox. So a function that only sends runs in any process, stands wherever one receiving `M` is expected, and says nothing, since a type carries what keeps messages safe and nothing of what a function does (report §0, principle 5).

### What does a typed mailbox catch, and what does it not?

A message is checked at both ends against the mailbox's one type. A `receive` is checked against it, and a clause that cannot run is refused: in a counter, `Inc(_) -> count(total)` after `Inc(amount)` is refused with `this clause can never match`. A `send` is checked against the type its address carries, and `send(counter, "increment")` is refused with `the argument does not fit send: expected CounterMsg, found String` (report §6.3, §6.5).

An address takes exactly its type and no smaller one. A client written to send only `Ticked`, a type whose one constructor is `Ticked`, is given an address of that type, `adapted(counter, fn(Ticked) = Inc(1))`, an `Address(Ticked)` whose messages reach the counter as `Inc(1)` (the guide's §5.5).

A `receive` need not cover its type, so a request of the mailbox's type that no clause takes compiles: it waits in the mailbox for good, and its caller's `Address.call` answers `None` at its deadline (the guide's §4.4).

A `Reply` is answered once: a second answer is no error the compiler sees, and is dropped as it runs, the caller keeping the first (report §6.6). Whether a reply is answered at all is the next question.

### Is a forgotten answer caught?

Not by the compiler: a reply is a value, kept, passed on or dropped as any value is (the guide's §4.3). What protects the caller is the call it chose. `Address.call` has a deadline, and answers `None` when it passes, which says that no answer came and nothing of why. The deadline bounds the wait for the answer and nothing before it: a request that waits to be sent to a peer holds the call past it (the guide's §8.2). Where the callee ends or restarts before it answers, the wait ends at once: `Address.call` answers `None`, and `Address.callForever` faults its caller (the guide's §4.5).

Where every process waits and nothing is in flight, the program ends with `Fault("deadlock")`. A node detects no deadlock, nor does the shell while it holds the terminal (report §8.6, §11.2).

What nothing catches is `Address.callForever` on a callee that lives on and never answers: the caller waits for as long as the callee lives, which is why `callForever` is for a callee that always answers, such as a queue's `Take`.

### Is there a type class, an interface or a trait?

Not as a construct. A type's members are the functions declared under its name in its own module, `Int.compare`, so a type has one `compare`; a member is declared by `fn T.compare` or `derives compare`. A function generic in `a` that needs it writes a requirement, `needs a.compare`, which names members of a closed set and is written, never inferred. A call writes nothing, since the compiler supplies the type's own (report §4.9). Code written once over several representations takes a record of functions the program declares, and `Operations(..Set)` fills each field from the declaration of its name in the module `Set` (the guide's §7.3).

*Abstract types and requirements* in [Why Ernest](why.md) shows all three in code, with what sets a requirement apart from a class and what its closed set rules out.

### What does "built for a WAN" mean?

That two nodes on two networks are the ordinary case. Nodes talk over Erlang's own distribution, set up one way and not through its options. A node knows a peer by a name, a public key and an address in its own configuration, accepts a connection from a listed key alone, under the name that key gives it, and opens one TLS connection to a peer when an operation first needs it (report §8.7, §12.5).

A program's nodes talk where its configuration says and nowhere else, so there is no mesh. Each node opens one port, its *carrier*, the host's distribution as a node runs it, and finds a peer by its listed address, so there is no port mapper; that is also why a plain Erlang node, started without Ernest, cannot be a peer. The key is the identity, so the configuration is the whole of what an operator reads to know who talks to whom ([the deployment guide](deployment.md)). The cookie on a node's command line is no secret and grants nothing (the deployment guide's §2.2).

### How is code replaced in a running program, and why not old and new code?

A process replaces its own loop by a message in its type that carries the new function, and switches with a tail call, so the replacement is a line of the program and the type says when it may arrive (the guide's §4.6).

A module reloaded in the shell gets a version beside its earlier ones, each named, so that a process still running the old version runs it to its end, and a value of an old type prints as that version's (report §11.2). A version stays loaded for the node's life, one of the [known issues](../docs/known_issues.md); the deployment guide's §4.2 says when a node is restarted.

Across nodes a definition is known by the hash of its form, which for a function or a type holds its name with its module's. So two nodes agree on a function by its content, and not by a module's name alone, which in Erlang stands for whichever of its two loaded versions is current; and a moved or renamed module is new code (report §8.7). A service's protocol evolves the same way: a service of a new message type is a new service, found by the new type's hash, and the old runs on for the finders built against it.

### Why does a function spawned on a peer read the peer's top-level bindings, and not the spawner's?

Because a top-level `let` is where an Ernest program starts its processes: its initializer may spawn, send and call, and a service is such a binding (report §4.6). So a binding is the node's, as `Io.println` in a spawned function writes to the peer's terminal, and what the function needs from where it was written is a capture, a parameter or a constant, which cross with the code (the guide's §8.1).

Three answers exist to the question. Emerald and Obliq keep a moved closure's free names pointing back at the site they live on, each read a round trip. Unison, Cloud Haskell and Spark's `object`s take a top-level definition as code, evaluated once where it runs, which is safe where the top level is pure, as Unison's abilities and Haskell's `IO` type make it. The third takes a rule from each of three systems: Erlang's funs make a top-level name the receiving node's, Scala's spores make a local an explicit capture, and Gleam's `const` makes a constant part of the code. Ernest takes the third, since its top level is not pure and a reader from Erlang predicts it.

### Why does Ernest have packages and no package manager?

A package is a directory with a manifest. `ern install` puts one into the installation of Ernest, whose own manifest names it, and a program outside a project uses it from there. A project's manifest names the packages the project uses, each an archive that `ern unpack` unpacks under the project's `lib` (the guide's §9.6). No job resolves a version, and there is no lockfile and no registry.

Three things then hold of every program, and its files show each. The manifest the program is held to, its project's or the installation's, names every package the program loads, including those reached through another package, each at the version it is built with. So a package that brings a thousand others costs its user a thousand entries.

Nothing chooses a version. `ern build` and `ern install` hold the manifests to each other, and refuse a package that needs a later version of another than the one named.

No job runs code of a package while it unpacks, installs or builds it. `ern unpack` and `ern install` read no network, and a package's code first runs under `ern run`, `ern test` or `ern shell`.

The cost stands beside them: a new version of a package that other packages use is an edit by hand in the program's manifest, or an install by hand, since nothing resolves it.

None of this makes a package safe to run. A named package's `ebin` holds compiled Erlang, and `--libs-dir` lets in any library of the host's. What holds is that no package is loaded unnamed.

### Why `fn(x) = ...` for a lambda, and not `x -> ...`?

It begins with `fn`, so a reader and the parser see a lambda begin at its first word. A function's number of arguments is part of its type, and `fn(x, y)` shows it where the lambda is written, in the form a declaration and a call already have (report §5.3).

### Why is the compiler so strict, and why does it give no warnings?

A program builds or it does not, so that a program that builds meets every rule, and its reader knows which rules those are. A warning would be a rule the compiler states and does not hold, and a program built with warnings one whose author decided each, or did not, which its reader cannot tell.

The rules are few, and each catches a mistake concurrent programs are prone to: a message of a type the process does not take, a value a statement drops without `let _`, such as a failure (the guide's §0), and a constructor a `match` leaves out (the guide's §2.3).

What is a habit of style the compiler leaves alone: `ern format` lays the code out, and the reader's eye does the rest.
