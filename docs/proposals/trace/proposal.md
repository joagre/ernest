# Tracing a function's calls

Status: it matures. Its six open points were decided with the user on 2026-12-04 (the log's *The Trace's Six Points*), and the item stands in Milestone 0.15.0 (*Items 1 and 2 Move to Milestone 0.15.0*): whether and when it is built is decided after the plan's item 2. It is not yet ready: it is still to be read against each owner it touches, and the build's first probes may change it. The plan's item 1.

All runs are on OTP 29.1.3, ERTS 17.1.2. The probes are in [`probes/`](probes/), and the directory's README says what each shows.

## The question

An operator at a node's prompt asks what a function is called with and what it returns, while the node runs. Today the answer is a print added to the source and a reload, and in a generic function the print's `show` edits every signature above it (feedback 313). The host can say it: its tracer sends a message for each call of a function and each return. Ernest uses none of it today, and the guide's FAQ says that there is no tracing.

`:trace f` prints each call of `f` on the node, and each return, at the prompt. The design says what `f` may name, how a function of a unit is found on the host, what is printed for a value, and what bound keeps a busy node safe.

## What one types

```
> fn fact(n : Int) : Int = if n == 0 then 1 else n * fact(n - 1)
fact : (Int) -> Int
> :trace fact
tracing fact for 100 lines; :trace ends it
> fact(2)
<process.90> fact(2)
<process.90> fact(1)
<process.90> fact(0)
<process.90> fact returned 1
<process.90> fact returned 1
<process.90> fact returned 2
2 : Int
> :trace
the trace of fact ended
```

At an attached prompt, on a node that serves and was reloaded once:

```
> :trace Counter.serve
tracing Counter.serve for 100 lines, its calls alone; :trace ends it
<process.153> Counter.serve(52)
<process.171> Counter$1.serve(...)
<process.153> Counter.serve(53)
...
the trace of Counter.serve ended at 100 lines
```

## The design

1. **The command.** `:trace f` starts a trace of `f`, and `:trace` alone ends it and says so, or says that no trace is on. A session has one trace of one function: a second `:trace g` ends the first, says so, and starts `g`'s. Two sessions that trace do not see each other. The trace ends with its session, however the session ends. It works in a plain shell and in an attached one, and reaches the processes of the session's node alone.

2. **What `f` names.** What the prompt can call: a top-level `fn` in the session's scope, named as `:type` names one. That is an exported function of a module, the standard library's and a library's among them, or a function the session declared. Refused, each in words of its own: a function its module keeps private, in `:type`'s words; a foreign function, which compiles to the host's own call and has no function of the unit to trace; a `let`; a member; a local `fn` and a lambda, which have no name at the prompt.

3. **The versions traced.** The trace covers every version of `f` the node holds when the command is given. A call of the current version is written with its values. A call of a previous version is written without them, `<process.171> Counter$1.serve(...)`, the version named as a previous version's type is, and has no return line: a session holds a previous version's types only where its own inputs named it, so it has nothing to write that version's values by. Where the host can be told so for one version and not another, it sends that call's number of arguments and not the arguments (*What the build checks first*). A version that arrives while the trace is on is not traced, since the host traces a module's code as loaded: a `:reload` that changes `f`'s module, in any session, ends the trace and says so, `the trace of Counter.serve ended: Counter was reloaded`. A version a program loads itself with `Code.load` is not traced and nothing says so, a line of the known issues.

4. **A line.** A call is the process, as `Io.show` writes one, then the call as code writes it: `<process.153> Counter.add(51, 1)`. A return is `<process.153> Counter.add returned 52`. Each value is written as `Io.show` writes it at the parameter's or the result's type, to the session's depth and length (`:set depth`, `:set length`). The lines go where a fault's report goes: above the prompt, the input kept; in line mode before the next prompt. A call an input makes is printed before the input's value.

5. **Which functions have a return line.** A function whose result is `Unit`, `Never` or a type variable that stands nowhere else in its type has no return line and no return trace, and the trace's first line says so: `tracing Counter.serve for 100 lines, its calls alone`. The host's return trace takes a function's tail calls away while it is on, and a receive loop never gives the stack back (*What the host gives*). Those three results are the functions a process loops in, and a `Unit` has no value to print. Such a function keeps its tail calls, and the trace leaves nothing behind on it. Every other function has its return line; one that never returns, a loop annotated `: Int`, keeps four words a traced call, which the bound holds to four hundred.

6. **A value at a type variable.** It is written by its representation (§12.2), always, which the printer does today for a descriptor that names no type: a constructor by its bare name, its fields in order without their names, `Point(3, 4)`; a `Char` as its number; a `String` as text, and `Bytes` that are UTF-8 as text too; a function as `<function>`, an address as `<address.84>`. The representation does not tell a tuple that begins with a constructor from a construction, a `Set` from a `Map` or a `Char` from an `Int`. A value of an abstract type is written so too, since nothing at a type variable says that it is abstract; `Foreign.term` shows as much at any prompt. The members a requirement adds to a call are left out of the line and are not read, a `show` among them. This is feedback 313's answer: the trace asks nothing of a signature, and says less of such a value than `Io.show` would.

7. **The bound.** A count of lines alone, `:set trace n`, 100 at start. Calls and returns are each a line, a previous version's call among them. At the count the trace ends and says so, `the trace of Counter.add ended at 100 lines`. A function called rarely keeps its trace until `:trace` ends it, at no cost between calls. `:set trace 0` is refused: for the depth and the length 0 sets no limit, and a trace without a bound is what the bound is for. There is no rate and no bound by time.

8. **What a trace costs the node.** Nothing where no trace is on: there is no hook in the runtime and no process of the trace. While one is on, each call of the current version of `f`, in any process, sends one message that holds the call's arguments, copied, and each return one that holds the result. The trace's first process counts the messages and hands them on, and at the count it ends the host's session before it does anything else, so what a busy function sends past the count is what arrives while a hundred messages are counted. A second process writes the lines. An argument of many megabytes is copied once a traced call, up to the count: the host sends a call's arguments or their number, and nothing between.

## What was weighed and not taken

- **A private function traced.** The helper an operator wants to see is often private, and tracing it would spare an `export` and a reload. The prompt would then see more through `:trace` than it can call.
- **The current version alone.** A process still on the previous version would answer with silence. A line that said an older version exists would be true for the node's life after any reload, whether or not anything runs it.
- **A previous version's values.** They need its types, which only its kept forms hold for a session that did not name it: a second way to make descriptors.
- **A return line for every function.** The bound would hold what stays on a loop's stack to four words a line, for the process's life and again at each trace.
- **A value written whole where the function's requirement names `show`.** The call carries the descriptor, but only for functions that could already call `Io.debug`.
- **A rate, and a count as the command's argument.** A second number, and a second place to set one.
- **Several functions in one trace.** `:trace f g`, one count and one end, can be added without changing `:trace f`.

## What this does not propose

- **A trace by process, by argument or by a guard.** The host's match specifications can narrow a trace to calls whose arguments match. One function, every process, is the form that answers the first question, and the line names the process.
- **The depth of a recursion shown by indentation.** It needs every call's return, which point 5 takes from the functions that loop.
- **Times.** The host stamps each message; no line prints the stamp.
- **A trace of a peer's processes.** The tracer and what it traces are on one node. An operator attaches to the node they ask about.
- **A print for debugging that asks nothing of a signature**, in the language. Feedback 313 asked for one; the trace is the tool, and the requirement stays written (the log's *The First Hour Decided*).

## What the host gives

- **Sessions.** The `trace` module (since OTP 27) gives each user of the tracer a session of its own, with its own tracer process, and destroying the session removes everything it set. Two shells that trace, or a shell and a test, do not see each other. A session whose tracer dies loses its process flags at once, and the session is destroyed when its handle is collected.
- **Local calls.** A call within a unit is a local call on the host and a call across units an external one (`ern_emitter`'s `placed_call/3`). The host's default pattern sees external calls of exported functions alone: the probe's pattern on `Tr.add` without `local` matched and delivered nothing in 1.2 s of calls. The trace sets `local`.
- **The messages.** `{trace, Pid, call, {M, F, Args}}` and, where the pattern asks, `{trace, Pid, return_from, {M, F, Arity}, Value}`. A process flag has the host send the arguments' number in place of `Args`.
- **Tail calls.** The host's guide to match specifications warns that `return_trace` on a tail-recursive function "destroys that property", so that on a perpetual server it "can only be active for a limited period of time, or the emulator will eventually use all memory". The probe measured it on `Tr.loop`, a receive loop: 5 words of stack before; 400,049 after 100,000 messages under `return_trace`; 800,146 after 200,000; and 800,145 after the session was destroyed and another 100,000 messages had passed untraced. A call trace alone did not grow the stack. The loop sent no return message at all.
- **New code.** A module loaded again loads untraced (probe). A reload's version is a new module in any case (`ern@counter$2`).
- **No bound.** The host has no count and no rate on trace messages. recon_trace bounds a trace in its tracer process, which exits at the count and so takes the trace down, and prints from a second process so that the first never waits on a terminal. Its tracer is linked to the shell that asked, so that a shell that goes away ends the trace. This design takes all three.

## What the code gives

- **A function by its name.** A unit is a module of the host's, `ern@counter`, and a reload's version stands beside it, `ern@counter$2`. Its definitions are functions named by their position, `'$2'`, and `ern_code:function(Unit, Name)` reads the unit's code table for the position and the arity of a qualified name, as every caller from Erlang by a name does. The session's `unit_of/2` gives the unit a namespace runs as, and the code table lists the units that hold a namespace.
- **A name back.** `ern_code:function_text/2` names a host function as a fault's trace does, `Counter.add`.
- **The arguments.** The host function takes the parameters, then one argument for each member its requirement names, and `Process.run` its caller's site last. The probe's `Tr.describe(x : a) needs a.show` was called with `[54, int]`: the second argument is the member.
- **The types.** A unit's interface holds the scheme of each exported function, its parameters' and its result's types with its requirement, and the session holds the schemes of what it declared. A module has one current version on the node, which every session's next input is checked against, and the previous versions a session holds are those its own inputs named (§11.2's **The attached shell**). `ern_descriptor:describe/3` makes of a type the descriptor that `ern_show:show/4` writes a value by, to a depth and a length; a type variable's descriptor is `any`, which writes by the representation.
- **The lines' way out.** The session's process runs on the node, and what it says goes to its screen as `Noted`, which commits the line above the prompt and keeps the input. A fault's report takes that way today, unasked, and waits for the next prompt in line mode.

## What the report gains

- §11.2's **Commands**: `:trace f` and `:trace`, with what `f` names and each refusal's words, the line's forms, the versions traced, which functions have a return line and what ends a trace; `:set trace n`.
- §11.2's **Printing**: how a value at a type variable is written in a trace's line, and what that does not tell.
- `docs/design/shell.md`: the trace's two processes, the host's session and what ends it.
- `docs/known_issues.md`: a version a program loads with `Code.load` while a trace is on.
- `guide/faq.md`, which says that there is no tracing.
- §11.5: where the error of a print in a generic function, `Io.debug needs a.show, which firstOf does not declare`, leads its reader to the trace, which nothing says yet.

## What the build checks first

Each is a probe before the code, since the answer changes the design:

1. Whether the host's `meta` pattern serves in a session. It traces every process without setting a flag on one, which is the lighter way; otherwise the session sets `call` on all processes, the ones to come among them. And whether a previous version's calls can be sent with the arguments' number alone: the flag is a process's and not a pattern's, so it may take a second session of the host's, or the arguments are sent and dropped.
2. That a fault's trace (§7.3) and `Code.running` read the same stack while a return trace is on.
3. What a function called without pause on every scheduler sends past the count, and the most the trace's first process ever holds.
4. That a call an input makes is printed before the input's value: the session asks the trace's process once, before it prints a value, whether it has handed on what it was sent.
5. That the session's end by `:quit`, by a detach, by a kill and by the node's stop each leaves no session of the host's.
