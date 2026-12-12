# The waits `Test` lacks

Status: written 2026-12-11 for the plan's item 268, read against its owners, and decided by the user the same day as each decision below recommends (the log's *The Waits `Test` Lacks, Decided*). Its sentences were read cold and stand in E.24, E.21 and §12.9, which own them; the sketch at the end is not current (the log's *The Waits `Test` Lacks, in the Report*).

All runs are on OTP 29.1.3. The probes are in [`probes/`](probes/), and the directory's [README](README.md) says what each shows.

## The question

`Test.until(run, ms)` runs a test again until it passes, yielding the scheduler between runs (Appendix E.24). It is a busy loop. Every busy loop in the repository's Erlang and Ernest is a defect: a process that waits has a message, a monitor, a port or a trace to wait on (the log's *Every Busy Loop Taken Up*).

*What May Wait* (2026-11-23) kept `until` for one reason. A `Down` has no order with other messages, so a test of what a server did with a `Down` has nothing to wait on.

This proposes two waits for `Test`, one on the state of other processes and one on a process's end, and the removal of `until`. It also gives a verdict on each other loop that the item's reading found.

## What the tests wait for

The reading listed every wait on nothing or on a time in the repository's Erlang and Ernest. It also read ernest-httpd's 16 calls of `Test.until`, and wrote nothing there. The waits that Ernest code needs are of four kinds.

| What the test waits for | Where | What tells of it today |
|---|---|---|
| other processes wait in a call or in a `receive`, or wait with nothing in their mailboxes | 14 of ernest-httpd's calls; a shell session in `test/ern_nodes_tests.erl`, and one test each of `ern_code_load_tests` and `ern_shell_tests` | nothing: a test reads `Process.status` again and again |
| what a server did with a `Down` | ernest-httpd's `sessions.ern:476` and `:598`; `ern_cli_tests`' test of `until` on a `Down`; the guide's §7.1 | nothing |
| a peer's telling | five programs of the tests of the nodes | nothing a program sees: a telling writes a row of the runtime's table |
| a started program's exit that no read has taken | one helper of `ern_system_module_tests`, in three tests | nothing short of a read, which these tests must not make |

The last two kinds test what the runtime does inside: its telling, and E.23's unread exit. The repository's Erlang tests already hand such waits to the Ernest programs they run, through a `foreign fn` into `ern_waits`. A user of `Test` does not meet them, so they take no function of the library.

## What this proposes

### A wait on the state of other processes

```
Test.reaches : (List(Process), (List(Process.Status)) -> Bool, Int) -> Result // the processes first, then what their statuses must pass, then the milliseconds
```

`Test.reaches(processes, check, ms)` answers `Passed` once `check` holds of the processes' statuses, given in the list's order. Where `ms` pass first, it answers `Failed` with the statuses it read last. Where one of the processes ends first, or is one `Process.status` answers `None` for, it answers `Failed` at once.

A test often asks about several processes at one moment. ernest-httpd's `readerReads` asks that a session waits with nothing queued while one of its two helpers reads and the other waits in a `receive`. Its sites tell the reader from the writer only by a line of the source, so a wait on each alone could not say which is which. With the three found once among `Process.live`, the test becomes:

```ernest
fn idle(status : Process.Status) : Bool =
    status.queued == 0 && status.activity == Process.Receiving

fn calling(status : Process.Status) : Bool = match status.activity {
    Process.Calling() -> true
  | _ -> false
}

let reads = Test.reaches([session, first, second], fn(statuses) = match statuses {
    [session, first, second] ->
        idle(session) && (calling(first) && idle(second) || idle(first) && calling(second))
  | _ -> false
}, 5000);
```

The wait asks `check` at the call, and again where the host's trace shows that a status may have changed. It traces each process in a trace session of its own, which OTP has since release 27, so that two waits on one process do not refuse each other. It works as `ern_waits:until/2` works since item 267:

- It asks again as a run of a process ends in which the host traced an event, a message taken in among them, in which the process was not at rest, or after which its status read from the host has changed. A run that only answered a read asks nothing again (the log's *The Tests' Waits Spin, Built*).
- It gives `check` an activity read from the host's own status, and the call's mark read beside it. A status read as `Process.status` reads it is answered in the process, and says `Running` while another signal waits there (the known issues' line on `ern_waits:calling/1`). `check` never sees that `Running`.
- A process the host holds is asked again once it runs. A memory that a socket or a running program counts for its writer (E.21) is not watched.

Where `ms` is 0 or less, `check` is asked once. A list that holds the caller's own process answers `Failed` at once, since the caller cannot change while it waits.

The waits beneath it are private primitives (E.0 rule 1): one begins a trace of the processes, one waits for the next run that may have changed them and answers their statuses, and one ends the trace. `reaches` is Ernest over them.

A program that does not call it pays nothing (principle 5). While it waits, the host sends the waiter a trace message for each run of each watched process. On a process at rest the waiter runs about 40 reductions a second (item 267's measure). The caller waits as a call waits, and reads no message of its mailbox (§12.9).

### A wait on a process's end and its `Down`s

```
Test.ends : (Process, Int) -> Result // the process first, then the milliseconds
```

`Test.ends(process, ms)` answers `Passed` once the process has ended and each `Down` of its end has been placed for a watcher on the caller's node. A `Down` whose wrap faulted is placed as the fault, and one whose watcher ended or restarted first is dropped (§6.9). A message the test sends a watcher after the answer arrives behind that `Down`. Where `ms` pass first, it answers `Failed("the process did not end")` or `Failed("a Down was not placed")`.

This answers *What May Wait*. A `Down` has no order because a process of the runtime's carries it (§6.9). The reaper starts every `Down` of one end in one step, and each delivery is a row of the runtime's table until it is placed. So the wait asks the reaper to answer after that step with the deliveries it started, then waits for each to end.

[`probes/down_order.erl`](probes/down_order.erl) shows the order. A server monitors a worker. The test kills the worker, then asks the server how many `Down`s it has read, 3,000 times for each way:

| What the test waited for before it asked | Misses |
|---|---|
| its own `Down` | 561 and 662, in two runs |
| the deliveries to the server on their way | 2,999 |
| its own `Down`, then the deliveries to the server | 0 |
| the same, with a busy loop on every scheduler | 0 |

The third row leaves a window that the probe never met. The reaper starts the deliveries one at a time, so the test's own can be placed before the server's has started. `ends` closes the window, since the reaper answers only after it has started them all.

The order after the answer is one §6.9 already gives. §6.4 gives none between two senders, but a restarting process waits until each `Restarted` is placed and then runs again, and §6.9 says that the `Restarted` reaches its watcher before anything the new run sends. `ends` rests on the same placing: the host puts a message in a process's mailbox of this node before the send returns. A `Restarted` needs no wait of its own, for the same reason.

The reaper today answers no request after an end's step. It already answers a restart with the deliveries it started (`delivered_restart/2`), and the end's step gains the same answer. A request for a process the reaper holds no row of is answered at once. A request whose asker ends or restarts goes with it.

Where `ms` is 0 or less, `ends` answers `Passed` only where every delivery has already been placed. A process of another node answers `Failed("a process of another node")`, and the caller's own process answers `Failed` at once. The wait beneath it is a private primitive, a request to the reaper, as one beneath `Process.subscribeFaults` reaches the runtime's report of faults (E.21).

A program that does not call it pays nothing. Each call costs the reaper one request more, and a scan of the deliveries on their way, which are keyed by their recipient first.

### What the report and the documents gain

- E.21 says that a process waiting in `reaches` or `ends` is `Calling`, its `callee` `None` and `limited` `true`, as a wait on a peer's answer is.
- §8.6 needs no sentence: each wait is timed, so a test that waits on a process that never ends fails at its time and does not fault with `deadlock`. The build marks both as timed for the reaper's look.
- §12.9's *A wait* adds the two waits to the call's and the sleep's.
- `docs/architecture.md`'s *The reaper*, `docs/design/runtime.md`'s mechanisms and the known issues' line on `ern_waits:calling/1` say what changes.
- `CHANGES.md` gains the two waits and the removal of `until`.

No rule of §3 to §9 changes, so `docs/soundness.md` is untouched.

### `Test.until` goes

With `reaches` and `ends`, no site of the reading needs `until`. Removing it takes:

- E.24's paragraph on `until`, its line, and the primitive `yield`;
- `src/stdlib/test.ern`: the module's opening sentence on `until`, and its doc block with two examples;
- the guide's paragraph on a `Down`'s effect in §7.1, rewritten with `ends`;
- the three tests of `until` in `ern_cli_tests`, replaced by tests of the two waits;
- ernest-httpd's 16 calls, which fail to compile on the release that removes it. Its tracker gets an issue, as [`clean_room.md`](../../clean_room.md) says. One call, `listener.ern:669`, waits for a process to be spawned, and becomes a wait on the listener that spawns it, which keeps the listener's address that the test now drops.

After the removal, `Test` has no wait for an effect that only an alarm or a fault's report brings about. No site of the reading waits for one. A line of the known issues says so.

The peer's telling and the unread exit wait through `ern_waits`. The telling is shown by the host's trace of the gateway's call that writes the row. The exit is shown by the program's pidfd, and then by its process taking the exit.

## The other loops the reading found

### Loops that pass over a signal, mended in the build

These need no decision: each waits instead on the signal named.

| Site | It waits for | The signal |
|---|---|---|
| `test/ern_service_tests.erl` `gone/1`, macOS alone | an agent's process to end, by `kill -0` asked again at once | kqueue's `NOTE_EXIT`, as `ern_exec.c` waits on a node; not run here, since no machine here runs macOS |
| `ern_reaper_tests.erl` and `test/ern_load.erl`, both `settled/3` | a reading of the reaper's heap that no look fell into, read until two agree | the reaper held by `erlang:suspend_process/1`, collected and read once |
| `ern_system_module_tests.erl:106` and `:140` | a killed program's mark to stay absent, by a sleep of a second | the shell's own end, by its pidfd; the shell writes its number to a file the test reads, since `Os.run` drops its output at a timeout |
| `test/ern_machine.erl` `answering/5` | a node across the network to listen, asked again with a growing pause | the node's own `listening on` line, its log followed from before the start |
| `ern_cli_tests.erl:6235` | a node's flags, read again after a yield | the host's trace of the call that writes them |
| `ern_tcp_tests.erl`'s far end in Python | its bytes taken, read again each millisecond | Linux's report that the far end acknowledged the last byte (`SO_TIMESTAMPING`) |
| `ern_cli_tests.erl:3889`, a call of `until` | a restarted service to answer | the call answers `None` at the restart (§6.6), and is made again while the process lives |
| `src/runtime/test/ern_restart_tests.erl:253` | two messages queued before a fault, by a spin of 200 ms on the clock | the process waits for a last message of the test's in a `receive` that takes nothing else, sent after the two |
| `test/fixtures/peers/desk.ern` and `calls.ern`, four places | a third node's send, an adapted address's step, and a callee that sleeps for slow work | a call that orders the send, and a reply held until a `Release` |
| `ern_supervisor_tests`' `askUntil`, `peekUntil` and `ping`, `ern_emitter_tests`' `counted`, `test/fixtures/load/supervisors.ern`'s `answered` | a call made again at once after `None`, which spins where the callee has ended | the callee's status answering `None`, which ends the retry |

### Waits on a time that stay, each with its reason beside it

Each of these waits on a time that is the test's subject, or on something no signal tells of:

- the 1 ms sleep in `test/ern_load.erl`, where the host frees a collected heap later and says nothing. OTP has a hook for this that its own test suites alone may use;
- the slow reader of `ern_tcp_tests`' `slow_pieces/2`, and the slow device of `ern_integration_tests`;
- the next millisecond of the clock in `ern_shell_tests` and `ern_rt_tests`, and the timed waits that `ern_rt_tests` tests;
- a rate measured over a time in `test/fixtures/bench/ern_code_probe.erl`;
- two sleeps of `ern_shell_tests` whose subject is the sleep or a line no input can name;
- the alarms' window in `test/fixtures/load/supervisors.ern`. Its 100 ms margin goes, since the load's own mark counts the alarms still held.

`ern_harness`' `fault_line/4` types `Unit` until the fault's line shows. Each round waits on the prompt, and a session shows a fault only at its next input (§11.2), so it stays.

A process that computes and never waits stands for a computation a test needs, as the load does: `spin/0`, `Endless` and `Spawner` in `ern_rt_tests`, and `spin` in `ern_supervisor_tests`. Each stays, with its reason beside it.

### The runtime's own three timed waits

§0's *Time* has the runtime choose a time of its own only where nothing signals what the wait is for. Each of the three stands in the report.

**A socket's closer looks at what the host holds**, after a millisecond and then after as long as has passed since the socket's end, up to a second (E.18, `ern_tcp:lingering/6`). The looks serve two ends: the host's close once it holds none of the socket's bytes, and the drop where the far end has taken nothing for 5 seconds.

Over TCP the host signals both. With the socket's watermarks set to 1 and 0, a send of nothing returns once the host holds none of the socket's bytes, as `ern_streams`'s `drained/1` already waits on a port. [`probes/drained.erl`](probes/drained.erl) gave 4 MB to a far end that read nothing for 300 ms. The send of nothing returned 3 to 4 ms after the far end began to read, with nothing pending. A low watermark set just under what the host holds, and set again at each answer, signals each step the far end takes, which keeps the 5 seconds exact.

The mend changes three things in the closer. The socket's process now shuts the writing side down before the closer takes the socket, and the host answers a send made while that shutdown waits with an error and drops what it holds. So the shutdown comes after the drain. The send of nothing holds its caller until the drain, so a process of the closer's waits in it while the closer keeps the bounds: two processes for each socket that ends with bytes held, where there is one. A table with no room for the second closes as one with no room for the first does today (E.18).

Over TLS, E.18's sentence on the looks is the one that times the record that ends the connection. A send of nothing over TLS sends nothing and reaches the host's process of the connection, not its socket. The runtime's own transport module, `ern_tls_transport`, makes each send to that socket, and the build first shows whether it can give the closer the same signal. Where it cannot, the looks stay over TLS, and a line of the known issues says so.

*The Tests Wait on What They Mean* (2026-10-08) said the host tells nothing as a socket's queue drains, which this reverses for TCP.

**The reaper looks for a deadlock** after 100 ms without a message, or a second where something could still deliver (§8.6). No host signals that every process waits. *The Reaper's Look at Rest* (2026-10-03) weighed a count of what can deliver, kept exact on four paths, and set it aside. The look stays.

**A connection the limit of open files holds back** is tried again each 7 seconds (§12.5, `ern_tls_dist:accepted/5`). The host tells no process that a descriptor was freed. The wait stays.

## The decisions

Each to the user, one at a time, with the recommendation.

1. **`Test` gains `reaches` and `ends`, and `until` goes.** Recommended. Principle 1: the reader knows processes as Erlang has them, and an Erlang test waits on what the host reports and does not poll. Principle 5: two functions, each paid for only by its caller.
2. **A socket's closer waits on the host over TCP, and over TLS where the build shows the runtime's transport can give the signal.** Recommended, by §0's *Time*, at a second process for each socket that ends with bytes held.
3. **The reaper's look and the 7-second wait stay.** Recommended, by §0's *Time*: nothing signals the end of either wait.

## What E.24 says, once decided

A sketch, for the cold reading after the decision.

> The primitives are the mark beneath `faults`, the two functions beneath `capture`, which begin a capture and end it, three beneath `reaches`, which begin a trace of processes, wait for the next run that may have changed them and end the trace, and a request to the runtime's reaper beneath `ends`, each private to the module (E.0 rule 1); the rest is Ernest over them.
>
> `reaches(processes, check, ms)` answers `Passed` once `check` holds of the processes' statuses (E.21), given in the list's order. It asks `check` at the call, and again as a run of one of the processes ends in which it may have changed, which the host's trace of its messages and its runs shows; a run that only answered a read asks nothing again. The activity it gives `check` is the host's own status with the call's mark beside it, never `Running` for a read's own run. Where `ms` milliseconds pass first it answers `Failed("got ss")`, `ss` the statuses last read as `Io.show` writes them; where `status` answers `None` for one of the processes, or one is the caller's own, it answers `Failed` at once. Where `ms` is 0 or less it asks `check` once.
>
> `ends(process, ms)` answers `Passed` once the process has ended and each `Down` of its end to a watcher on the caller's node has been placed, as the fault its wrap met where it met one, or dropped where its watcher ended or restarted first (§6.9). A message the caller sends a watcher after the answer arrives behind that `Down`, as a `Restarted` arrives before anything the new run sends. Where `ms` milliseconds pass first it answers `Failed("the process did not end")`, or `Failed("a Down was not placed")` where a wrap has not finished. A restart is not an end. A process of another node answers `Failed("a process of another node")`.
>
> The milliseconds of `reaches` and `ends` bound a wait whose end is the test's failure, and answer a `Failed`, not `Left(Timeout)`. While either waits, the caller is `Calling` (E.21).
