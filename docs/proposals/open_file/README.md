# A file read through one open

What each file here is, and which is current. The plan's MVP 4.5, item 186, and issue 30 of Ernest's tracker.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | the proposal: an open file is a process, opened for reading by `Fs.open`, read by `Fs.readAt` and `Fs.statOpen`, and ended by `Fs.close` or with its owner | current; written 2026-12-02, each of its points decided with the user that day, read cold once and mended, read against its owners, and called ready by the user that day; in the report since that day, which owns it now, and built that day (the log's *The Open File, Built*); the directory goes when the plan's item 186 closes |
| `probes/host.erl` | what the host answers of a file kept open: a read after a rename over its path, after a removal and after a write in place, a read by another process, the opener's death, the open file's entry, and a replaced file's device and inode | OTP alone: `erlc host.erl && erl -noshell -pa . -run host main DIR`, `DIR` a directory to write in, once on each file system |
| `probes/cost.erl` | a 20 MB file read in pieces of 64 KiB by its path, through a process that holds it open, and by the host's read alone; an open and a close; what 1,000 open files hold | OTP alone: `erlc cost.erl && erl -noshell -pa . -run cost main DIR` |
| `probes/append.erl` | a line of 100 bytes appended by its path, as `Fs.append` writes one, and written through a file kept open | OTP alone: `erlc append.erl && erl -noshell -pa . -run append main DIR` |
| `probes/held.erl` | what the cold reading showed, run again: a replaced file's device and inode while it is held open, the open file's size after writes in place, a count far past a file's end, and a regular file with no size | OTP alone: `erlc held.erl && erl -noshell -pa . -run held main DIR`, once on each file system |
| `probes/stuck.erl` | a process killed while the host reads for it, a named pipe standing in for a device that does not answer | OTP alone: `erlc stuck.erl && erl -noshell -pa . -run stuck main DIR` |

The user called it ready on 2026-12-02, and the report's sentences were written from it, read cold and built that day. What is left is the release's, as the plan's item 186 says.

## Read against its owners

Read on 2026-12-02. Each owner the proposal touches, and what it gains or loses when the report is written. The report is written, and the two entries of the log that say so, *The Open File in the Report* and *The Open File's Sentences, Read Cold*, name what this list lacked or had wrong: §6.9, §7, §10, §12.3, §12.4, E.21 and the glossary gained an open file too, and E.0's admission rule 2 did not.

- **Appendix E.17.** Its opening has every function reach the file system's process: `open` does, and `readAt`, `statOpen` and `close` reach the open file's process, each through a call private to the module, as E.18's opening has it of a socket. A call of `readAt` or `statOpen` has a time of its own, as a path's request has, since the open file's process is held while the host reads and cannot answer by a time itself; `close` takes none. The sentence that each call opens its path anew stays, said of every function that takes a path, a `stat` and a `read` among them, and its half on ranges goes. `open` takes `readRange`'s place among the functions that work on regular files. The listing loses `readRange` and gains the type and the four functions. The open file's paragraphs are the proposal's points 1 to 8, with what is left out said where a reader would look for it: no position, no write, no `give`.
- **Appendix E.1.** `Fs`'s constructors gain `Closed`.
- **Appendix E.0.** Admission rule 2's sentence on what is read in pieces of bytes and has no line form gains an open file. Shape rule 2's sentence on how a resource's opening is named gains a file kept open, `open`, and its sentence on a second kind gains `statOpen` beside `closeListener`. Shape rule 8 stands as it is: `close` waits on a process of the runtime's own, and a request of a file still has no `Forever` form.
- **§3.11.** A resource is the address of a socket, a listener, a program the runtime started or an open file, and `Fs.FileMsg` is bound with the three message types. A rule of §3 changes, so `docs/soundness.md`'s *What crosses* names an open file's message type in the same commit, and the sentences are read cold before the code.
- **§6.6 and §7.4.** Nothing changes: both speak of a `Forever` form, and an open file has none.
- **§6.9.** Nothing changes: E.17 states the site, `Fs.open`, with no line, as E.18 states a socket's.
- **§8.6.** The sentence on what holds a program from ending for want of progress names a listener and a socket, and gains an open file, which the runtime counts as it counts them. An open file with no read under way holds nothing.
- **§11.2.** An open file joins what an input's process owns and the session says at its end, `Fs.open ended with f`, with E.17 among the appendices cited.
- **§12 and §12.5.** Nothing changes: §12's sentence on an operation that would open a file beyond the limit covers `open`, and E.17's own on a full table of processes does.
- **Appendix E.21.** Nothing changes: E.17 says, as E.18 does of a socket, that an open file is a foreign process and no system process, so `Process.live`, `Process.status` and `Process.subscribeFaults` include it.
- **Appendix E.28.** An open file joins what a binding of a load may open and its evaluator then owns. It counts as ended only when it has ended, having no state that is spent as a closed connection is.
- **`docs/design/runtime.md`.** The file system's section gains the open file's process, and the passages on a load's evaluator and on what is spent name it.
- **`Fs`'s manual page.** `read`'s sentence that a file too large to hold whole is read with `readRange` names `open`. The page says that an open file holds one of the host's open files until it ends, so that a process that lives long closes on each path, and that a read to an announced size ends on a read of no bytes too. The guide teaches `Fs.read` and `Fs.write` alone and does not change.
- **What `readRange` leaves.** `ern_fs`'s clause and `range/3`, its tests in `ern_stdlib_tests`, and its row of the bench. The release's note says that it went and what to write.
- **Issue 30.** Answered when the build is released, and ernest-httpd's session told of the archive and that `readRange` is gone from it.

## For the build

- `open` reads the path's entry before it opens, as every function here does, since a named pipe's open waits for a writer. It reads the open file's own entry after, and answers `Left(NotAFile)` where that is no regular file.
- `close` ends the process as a kill does and waits for its end, so that it never waits behind a read. The signal is a kill's and the reason is not: a closed resource's process ends `{ern, closed}`, which is `Returned` (§6.9, §12.3). It does not wait for the host to close the file, which the host does now and then a moment after the process's end.
- The host makes room for a read's count before it reads, and answers `enomem` for a count it has no room for. `range/3` bounds the count by the file's size, found by seeking its end, which the host refuses on a file such as `/proc/cpuinfo`, and whose entry has size 0. `readAt` needs a bound on every read that does not refuse a file `Fs.read` reads whole, and the cost's prototype has none. The host answers `einval` for an offset from 2^63-1 and for a count from 2^64, where E.17 has no bytes past the end and what the file holds.
- The cost of a read through an open file is measured against the host's read and against a socket's, and the open file's memory against a socket's.
