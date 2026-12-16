# Calling C from Ernest

Status: it matures. Nothing here is decided, no item of the plan holds it, and it is not read against the report's sections it would change. What is recommended today is to build nothing (*The alternative: nothing new*). The probes are in [`probes/`](probes/), run on 2026-12-16 on OTP 29, ERTS 17.1.2.

## The question

Erlang has two ways to call C. A NIF runs inside the node: it is fast, its interface is large, and a crash in it ends the node. A port program is a process of the operating system: a crash in it harms nothing else, but its author invents a protocol and writes both ends.

Ernest reaches C through Erlang today, since `foreign fn` names an Erlang function (report §4.7). So an author who needs a C function writes three things: the C function, its glue in C, and an Erlang module. Can that be only the C function?

## What the measures say

One small C function, the sum of a binary's bytes, called in four ways. Microseconds a call, the lowest and the highest of three runs:

| Bytes | NIF | Long NIF | Port | Port held by a process |
|---|---|---|---|---|
| 8 | 0.02 to 0.03 | 1.6 to 1.9 | 3.2 to 5.0 | 6.0 to 8.3 |
| 3,000 | 0.7 to 1.0 | 1.6 to 4.2 | 5.3 to 5.8 | 6.1 to 6.8 |
| 1,000,000 | 230 | 234 to 239 | 462 to 464 | 463 to 466 |

A long NIF is one its library marks as long, which the host runs on a scheduler of its own. The last column is the one to compare with, since Ernest would hold a port in a process, as it holds a socket.

- **A port loses on small calls.** On a call whose work takes 100 µs, its 6 to 8 µs are less than a tenth.
- **Data sent to a port is copied.** A megabyte took 0.23 ms more than in a NIF. A large answer was not measured.
- **A long call is no bargain as a NIF**, since it must be marked long, and the mark costs 1.6 µs or more.
- **A C process starts in about 0.4 ms**, its first answer included.

So the two mechanisms are good enough, and the work lies in the glue. To write it for an Erlang program, a tool needs the types stated somewhere beside the code. Ernest has them in the code: a `foreign fn` states each one.

## What this proposes

**The author writes an ordinary C function, and `ern` writes the glue from the Ernest declaration.** The same C function runs in a process of its own or inside the node, and one word of the declaration says which.

```ernest
export foreign type Mixer

export foreign fn start(seed : Bytes) : Either(Io.Error, Mixer) = "port:mixer_start"

export foreign fn mix(mixer : Mixer, votes : List(Bytes)) : List(Bytes) = "port:mixer_mix"
```

The C beside it uses no header of Erlang's. `ern` writes a header with the types of the declarations:

```c
bytes_list mixer_mix(struct mixer *mixer, bytes_list votes);
```

A program that calls it sees an ordinary module:

```ernest
fn mixed(votes : List(Bytes), seed : Bytes) : Either(Io.Error, List(Bytes)) = {
    let mixer <- Mixer.start(seed);
    Right(Mixer.mix(mixer, votes))
}
```

The Ernest of this section was built and run on 0.14.2, with an Erlang module in place of the two `port:` strings. The strings and the glue behind them are what is new. The language gains no word and no form.

**`port:` or `nif:` stands in the declaration**, since it decides what a crash does, and a failure is visible where it is written (principle 3). A reader who knows Erlang knows both words (principle 1). `port:` is the one to begin with, and `nif:` is for a call that was measured and found too slow.

## How a call behaves

| | `port:` | `nif:` |
|---|---|---|
| Runs in | a process of the operating system | the node |
| `ern` writes | a `main` in C that reads a call, makes it and writes its answer | a wrapper that reads the terms, makes the call and builds the answer |
| A crash in the C | faults the process that called | ends the node |
| A call that never returns | ends when the owner of the handle is killed | cannot be stopped |

**A handle is a resource, as a socket is.** `start` starts the C process, and the process that called `start` owns it. The C process ends when its owner ends. `start` can fail, so it answers an `Either`. A program that wants four at once starts four, and no pool is hidden behind the call.

**The glue must watch for the owner's end.** A C process in a loop that never returns outlives its port: the probe found it running 300 ms after its owner was killed. With a thread in the glue that waits for its input to close, it was gone.

**Types.** Plain data crosses: `Int`, `Float`, `Bool`, `String`, `Bytes`, and lists, tuples and records of them. An `Int` that does not fit 64 bits faults and is never cut. A function, an address and a `Reply` do not cross, and a declaration that names one is refused.

## The alternative: nothing new

Ernest builds nothing, and an author who needs C goes through an Erlang module, as today: `foreign fn` names the Erlang function, and behind it stands a NIF or a port written by hand. **This is recommended until a program needs more.**

- **It works.** ernest-epx and ernest-matrix call Erlang libraries over native code this way, and their Ernest holds no C.
- **The types are checked already.** The runtime checks what a foreign function answers against its declared type (report §8.4), whatever stands behind it.
- **Ernest stays small**, with one way to declare a foreign function (principles 2 and 5). The tools that write glue for Erlang can be used behind the Erlang module.

What it costs is the author's: the glue and the Erlang module are written by hand, and two traps are met alone. A crash in a NIF ends the node, and a C process that never returns outlives its owner.

The guide says nothing of either. One paragraph where it teaches foreign functions would say how C is reached, that a port is the way to begin, and the two traps. That paragraph is the whole of what this alternative would add.

## The rule the proposal would add

**A `port:` function takes or answers a handle.** Without the rule, a plain function such as a checksum would have the runtime start a C process that no line of the program names, against principle 3.

The price is that a plain function has only the unsafe way, `nif:`, unless its author gives it a handle and a `start`. This is the weakest point of the proposal.

## On a peer

A C function does not travel. A spawn or a compute whose function reaches one is refused on a node that lacks it, as for any foreign function whose module the node lacks (report §8.7, §12.7). So C must be installed on each node that runs it, a bare node among them.

## What others do

- **Unifex**, for Elixir, is the nearest. It writes the glue from a specification, and the same C runs as a NIF or in a process of its own, a C node. So the two ways from one source are not new. What Ernest would add is that the declaration is the specification, and that a handle has an owner.
- **Nifty**, for Erlang, makes NIFs from a C library.

Both were read by their descriptions alone. Unifex is to be tried before this is decided.

## What this does not propose

- **WebAssembly.** It would run C inside the node with no crash of the node, and the same bytes on every machine, so that C could travel with a spawn. It needs a large engine in the runtime, and Ernest asks a machine for a new OTP and nothing else new.
- **A third mechanism** beside the port and the NIF, such as memory shared between the node and the C process. It would save the copy of a large binary, and no program has shown the need.
- **C that calls Ernest**, or sends to a mailbox. C answers its call and does nothing else.
- **An end to `"module:function/arity"`.** An Erlang function is declared as before.

## What is open

1. **Whether it is worth building.** No application calls C of its own today. It waits for a program that needs C which OTP lacks, and whose author found the glue to be the hard part.
2. **The rule of the handle**, and whether a plain function deserves a safe way.
3. **Who compiles the C**: `ern build`, which then needs a C compiler, or the package's own `Makefile`, over the glue `ern` writes.
4. **How a `nif:` function says that it is long.** One that is long and does not say so holds up other processes.
5. **Who frees what the C answers**, and what the header says of it.
6. **What a fault says** when a C process ends: the function, and the signal or the status.
7. **Whether the wait of a `port:` call takes a time**, as a library function's wait does, or ends only with the owner.
