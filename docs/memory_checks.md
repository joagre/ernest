# Memory

How the project checks that nothing grows with the work done, and that a large input costs no more than it must. This document holds:

- the loads that measure growth, and the reading that looks for it;
- what the host keeps, with where the design notes say what each component keeps and what lets it go;
- how a growth is traced to its cause;
- how a job's peak is measured against its input.

The rule: memory that no collection reclaims is a defect, and so is a peak past what the work holds. [`reviews/release.md`](reviews/release.md) says when the loads run, and [`architecture.md`](architecture.md) how each table is keyed.

## The loads

`make load` runs each load in an Erlang node of its own. It prints each load's samples and whether it stayed flat, and writes the same to `test/build/load/<load>.txt`. It takes about a minute on a machine of 12 cores.

A load does the same work in each of fourteen rounds and calls `mark(round)` after each, a `foreign fn` of `test/ern_load.erl`. The programs are under `test/fixtures/load/`; the harness writes the shell's session.

| Load | Each round |
|---|---|
| `processes` | 300 times: a call answered; a callee monitored and killed; a call answered after its time, and one never answered; a process that faults, watched from its start; a short-lived process that watches a service which outlives it; a subscription to faults that ends with its process; a capture that returns, and one whose caller faults inside it |
| `supervisors` | 100 times: a child of a `OneForOne` group and one of a `OneForAll` group fault and restart in place, each then answering a call; a child joins and returns |
| `sockets` | 200 connections to an echo server, one message each way, a read that times out, then closed |
| `programs` | 20 times: `Os.run` of `cat` and of a program not found; `Os.start` of `sleep` killed; one that runs past its time |
| `files` | 100 times: a file written, appended, read, stated, copied, listed, renamed and removed |
| `alarms` | 500 times: an alarm after a millisecond and one at the time now, each taken, and a wait that times out |
| `shell` | 101 inputs at the prompt in line mode: expressions, `let`s, a function as a value, a value of a type, output, a process spawned, and `:type`, `:bindings`, `:doc` and `:faults`; the function, the type and what the process runs are declared once, before the first round, since an input that declares is kept while the session runs |

`mark` waits until what the round set going has ended, collects every other process's garbage, and samples the node at rest. Its comments give the steps, and the one wait that is a time (the log's *A Load Samples a Node at Rest* and *The Tests Wait on What They Mean*). A sample holds:

- `memory`, the node's memory in use, without the harness's own and the unused words of every heap;
- `code`, the loaded code's memory;
- `reaper`, the memory of the runtime's reaper, which holds every wait on a process (report §6.9);
- `atoms`, `procs` and `ports`, the node's counts;
- `rows`, the rows of the runtime's tables, `ern_rt:tables()`, and of the code table, `ern_code`;
- `terms`, the persistent terms.

The first six rounds are the warm-up, in which heaps, caches and windows settle, the supervisors' restart window of a second among them. The sockets load runs on one scheduler, whose one stack of the host's socket buffers holds what each round has outstanding (*Socket buffers* below). From the seventh round on:

- the code, the atoms, processes, ports, rows, persistent terms and the reaper's memory may not grow at all, the last sample against the first;
- the node's memory may not grow by more than 128 KB, the mean of the last three samples against the mean of the first three.

On loads that leak nothing the memory varies by about 15 KB either way. A leak of about a hundred bytes an operation passes the bound over the eight counted rounds of a load of a few thousand operations. A load that grew prints what grew and by how much, and `make load` fails.

## Reading the code

The loads show only what they exercise, so the code is read too, for what a long-lived process, a table or a persistent term keeps, and when it lets it go:

- a table row, a persistent term, or an entry in the process dictionary, and what removes it;
- a map or a list in a long-lived process's loop state, the runtime's system processes, the reaper and the shell's session among them;
- anything kept for one process by another, a monitor, a subscription, a waiting request, a call's row, and whether it goes when the first one dies, not only when the second does;
- a module or an atom made for an input at the prompt, and whether it is given back;
- in Ernest, a service's state that grows with its requests, as a store without expiry would.

## What is kept, and what lets it go

Something may be kept as long as a program holds what it stands for. A socket is kept until `Tcp.close`, and a running program until it is killed. A program `Os.run` runs is kept until `Os.run` has read the exit status. A checker (report §8.4) is kept for as long as the process behind it (the log's *A Check at the Boundary Lasts as Long as Its Process*). What nothing can use again is a defect. A limit the report states, as §11.2's history of a thousand inputs, is a rule and not a cap.

What each component keeps, and when it lets it go, is its design note's, which a reading of the code reads it against. The notes are:

- [`design/shell.md`](design/shell.md) for the shell's session, its inputs and its front end's table;
- [`design/runtime.md`](design/runtime.md)'s *What the runtime keeps, and where* for a process's own, the runtime's tables and the persistent terms, and its *The process model* for a load's evaluator;
- [`design/nodes.md`](design/nodes.md) for the gateway's rows, the peers' workers, the notes of calls and the offers;
- [`design/code.md`](design/code.md) for the code table, the exchange, the arrivals and what a load brings.

What the host keeps beneath the components is this document's.

### What the host keeps

**The host's code.** OTP keeps an entry for each lambda of each distinct version of a module it loads, for as long as the node lives. It shows as `code` that rises with every new version of a module, and not with a version loaded again. New versions come from the shell's inputs and loads, from code that arrives from peers, and from `Code.load`. The log's *The Shell's Code Memory* has the figures.

**The host's limits.** The host's counts of module names, export entries, lambdas and atoms never fall, and each has a limit. The runtime says that a load nears a limit, and past a limit the host ends the node (report §11.2; [`design/code.md`](design/code.md)'s *The host's counts*).

**Atoms.** The host never frees an atom, so what makes one is read for as well as counted. A running program makes none from what it is given. The shell makes them of the inputs it runs, and none of text that is typed and not run. The log's *Atoms, Counted* has what each costs.

**Socket buffers.** The host's inet driver keeps up to 14 released receive buffers on each scheduler, of 9,216 bytes each and 1 MiB at most, for the next reads of any socket. No process references them, so they show as `binary` memory that a collection leaves, up to about 130 KB a scheduler, 3 MB on 24 schedulers. A buffer released on another scheduler than the one that took it moves between their stacks. So a stack fills once the host first gives its scheduler a socket's work, which may come at any time (the log's *The Sockets Load on One Scheduler*).

## Tracing a growth

- **One kind at a time.** The same input a hundred times at the prompt, between two readings of `erlang:system_info(atom_count)` through `foreign fn info(k : Foreign.Term) : Int = "erlang:system_info/1"`, one kind of input a run.
- **A longer run.** The load edited to forty rounds and run through `ern_cli:ern(["run", ...])`, with the table `ern_load_samples` made by hand, tells settling from growth.
- **One process's memory.** A column for the suspected process, as `reaper` was added, shows a growth that the node's total hides in its variation.
- **Every process at each sample.** Each process's memory and heap sizes (`erlang:process_info(P, garbage_collection_info)`) written at each sample, beside the kinds of `erlang:memory()` at the sample and a moment after. A heap that steps between two sizes is a swing and not a growth; a kind that differs only at the sample is the host's lag.
- **Same and distinct.** The same input a hundred times against a hundred inputs that each differ, `1 + 1` against `1 + n`, between two readings of `erlang:memory(code)`. A cost of the distinct ones alone is a cost per version of the code. One module loaded, deleted and purged in a loop in plain Erlang tells the host's cost from the program's.
- **One process's binaries.** `Process.status` counts them with no scan (report Appendix E.21), and `process_info(Pid, binary)` lists them. A wait for them to go reads again only after a run that may have changed them, a traced collection among them (`ern_waits:freed/2`), and not in a loop. A new process's small heap is collected as soon as it fills, so a test of what a waiting process holds gives its processes room (`ern_waits:with_room/1`).
- **With and without.** The fix set aside, then the tree rebuilt and the load run again beside the run with the fix: the difference is the fix's. The fix is set aside by keeping a copy of the file and restoring the committed file, since the checkout is shared. A regression test is checked the same way, and fails without the fix.

  A file put back takes a new modification time, since `make` goes by time and would keep the beam built without the fix. Each case starts from a run that passes, since a beam left over fails the next case for the wrong reason.

A growth found becomes a regression test in `make test-full` where one can show it in seconds:

- `declarations_kept_while_reached_test_`, `expressions_leave_no_code_test_` and `expressions_again_leave_no_code_test_` in `test/ern_shell_tests.erl`;
- `monitors_let_go_test` in `src/runtime/test/ern_reaper_tests.erl`, and `tellers_leave_no_monitor_test` in `src/runtime/test/ern_terminating_tests.erl`;
- `work_makes_no_atoms_test_` in `src/toolchain/emitter/test/ern_emitter_tests.erl`;
- `kept_tables_stay_bounded_test` in `src/runtime/test/ern_rt_tests.erl`, and `tls_connection_hibernates_test` in `src/runtime/test/ern_tcp_tests.erl`;
- the editor's `lastThousand` in `src/shell/ernest/shell/editor.ern`.

## Adding a load

A new system module, a new long-lived process, or a new kind of state the shell keeps gets a load, or a line in an existing one, and a row in the table above. A load is an Ernest program under `test/fixtures/load/`, named for what it loads and not for a module of the standard library, whose namespaces a program may not take. It declares `mark`, does the same work in each of its fourteen rounds, and is added to `LOADS` in `test/Makefile`.

A round that sets work going for later waits for it before it marks, as the supervisors' load waits out its restart window. A sample that meets a delivery on its way counts a process and a row more than the node holds at rest (the log's *The Supervisors Load Sampled at Rest*).

## A job's peak against its input

The loads show what grows with the work, and not what one large input costs. A job or a library function given a large input may hold its input, its answer and the copies the host's collector makes of that answer, and nothing more. The release review of 0.14.1 found five that held more, `ern unpack` 2 GB for an archive that holds 400 MB among them (the log's *The Review of 0.14.1*). W, a reader of every review, measures so ([`reviews/full.md`](reviews/full.md)).

**The floor.** A value built in one process peaks at about 3.5 times its own size, since the host's collector copies the heap as it grows. An Ernest loop that builds 10 million pairs, 400 MB, peaked 1,449 MB above the resting node. A peak is judged past that floor, and not against the input alone.

**How it is measured.**
- Each job runs alone as the checkout's `ern run` runs it, at 10 MB and at 100 MB of input, and again with an empty input for the resting node.
- The node's peak is the high-water mark of its process, `ru_maxrss` as `wait4` gives it and `time -v` prints it; a helper's is its `VmHWM` in `/proc`.
- A job is read where its peak above rest passes its input, its answer and the floor's copies of the answer.

**What held more.** Each was the program's, and none the host's:
- a value held whole that could be read a piece at a time: an archive inflated in memory, a write given the helper whole;
- a list of every part made before the work: `Bytes.split` at each `%` of a text to decode;
- a recursion whose frames keep the rest of the input: `Markdown`'s blocks, a frame each;
- a copy where none was needed: `x <> y` copies `y` where `x` is empty (`language_feedback.md`'s 365).

**What the host holds.** Ernest never tries to cost less than the host. A job is measured against the host's best way of doing the same work. One with no counterpart in the host is measured against the work alone: time that grows with its input, and memory within the floor. A cost that is the host's own is shown with OTP alone and becomes a line of [`known_issues.md`](known_issues.md) and a report in [`otp_bugs.md`](otp_bugs.md)'s queue, and Ernest writes nothing around it. Using the host's wrong tool is Ernest's defect: `ern unpack` now reads an archive through `erl_tar`'s own reader.

Three are the host's so far:
- `Regex`'s global search keeps a frame for each match, report 43;
- `Json.parse` builds its value through the host's decoder;
- a process that holds part of a large binary runs a full collection every other time.

**A regression test.** Each fix has one that fails without it, at a size that runs in a second:
- a process whose `max_heap_size` counts its binaries, killed past a bound: `bounded/2` in `src/libs/uri/test/ern_uri_tests.erl`;
- a process whose heap alone is bounded at its input's size, killed past it, where the answer is a binary appended to outside the heap: `large_text_shown_test` in `src/runtime/test/ern_show_tests.erl`;
- the most words a process holds across its traced collections, under `fullsweep_after` 0, against its answer's: `parse_holds_what_it_reads_test_` in `src/toolchain/builder/test/ern_page_tests.erl`;
- the peak of the host's allocators above a base, and a helper's `VmHWM`: `write_held_once_test` in `src/runtime/test/ern_os_tests.erl`, and `big_file_test_` in `src/shell/test/ern_unpack_tests.erl` and `src/shell/test/ern_installation_tests.erl`;
- the node's high-water mark around one write: `write_shown_uncopied_test_` in `test/ern_shell_tests.erl`;
- the most words a process holds on its stack across its traced collections, against its answer's, where a recursion in the body holds no more heap than a loop and its reverse: `list_builders_loop_test` in `src/runtime/test/ern_stdlib_tests.erl`.

## What the loads leave out

The loads leave out these, and each is read for instead:

- the terminal's keys, which need a terminal;
- the shell at a terminal, whose editor and screen the line-mode session does not reach;
- peers, whose calls were measured by hand and left nothing on the callee's node (the log's *Nodes a Failed Test Left Running*);
- checkers, which are kept by design.

No load measures growth with time rather than with work. A program that grows over hours brings a load, with that evidence.
