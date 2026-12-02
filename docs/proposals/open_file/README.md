# A file read through one open

What each file here is, and which is current. The plan's MVP 4.5, item 186, and issue 30 of Ernest's tracker.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | the proposal: an open file is a process, opened for reading by `Fs.open`, read by `Fs.readAt` and `Fs.statOpen`, and ended by `Fs.close` or with its owner | current; written 2026-12-02, each of its five points decided with the user that day, read cold once and mended; not ready, the owners' reading to come |
| `probes/host.erl` | what the host answers of a file kept open: a read after a rename over its path, after a removal and after a write in place, a read by another process, the opener's death, the open file's entry, and a replaced file's device and inode | OTP alone: `erlc host.erl && erl -noshell -pa . -run host main DIR`, `DIR` a directory to write in, once on each file system |
| `probes/cost.erl` | a 20 MB file read in pieces of 64 KiB by its path, through a process that holds it open, and by the host's read alone; an open and a close; what 1,000 open files hold | OTP alone: `erlc cost.erl && erl -noshell -pa . -run cost main DIR` |
| `probes/append.erl` | a line of 100 bytes appended by its path, as `Fs.append` writes one, and written through a file kept open | OTP alone: `erlc append.erl && erl -noshell -pa . -run append main DIR` |
| `probes/held.erl` | what the cold reading showed, run again: a replaced file's device and inode while it is held open, the open file's size after writes in place, a count far past a file's end, and a regular file with no size | OTP alone: `erlc held.erl && erl -noshell -pa . -run held main DIR`, once on each file system |
| `probes/stuck.erl` | a process killed while the host reads for it, a named pipe standing in for a device that does not answer | OTP alone: `erlc stuck.erl && erl -noshell -pa . -run stuck main DIR` |

Nothing flows from it into the report until the user says it is ready.

## To read before it is ready

Each owner the proposal touches, and what the reading must settle there.

- Appendix E.17, whole: the opening's sentence that every function is a primitive reaching the file system's process, the sentence that each call opens its path anew, whose half on ranges read by several calls goes, the sentence that names the functions that work on regular files, and the listing, which loses `readRange`.
- Appendix E.1: `Closed` among the constructors `Fs` answers.
- Appendix E.0: shape rule 2, a second kind's names and `open` among the acts that open a resource; shape rule 8, `close` beside `Tcp.close` and the sentence that a request of a file has no `Forever` form.
- §3.11: an open file's address among the resources bound to their node, and `Fs.FileMsg` among the bound message types. A rule of §3 changes, so `docs/soundness.md`'s paragraph is rewritten with it, and the sentences get their cold reading before the code.
- §6.6 and §7.4: what a call on an open file that has ended answers, and that no `Forever` form is added.
- §6.9: the site of an open file.
- §8.6: an open file with a read under way among what holds a program from its end.
- §11.2: an open file among what a shell's input owns.
- §12 and §12.5: the limit of open files and a full table of processes, at `open`.
- Appendix E.21: `Process.live`, `Process.status` and `Process.subscribeFaults` on an open file, and what `Process.status` reads of a wait on one.
- `docs/design/runtime.md`: the open file's process beside a socket's and a running program's.
- The guide, where it teaches `Fs`, and `Fs`'s manual page: `read`'s sentence that a file too large to hold whole is read with `readRange` names `open`. The page says that an open file holds one of the host's open files until it ends, so that a process that lives long closes on each path, and that a read to an announced size ends on a read of no bytes too.
- What `readRange` leaves: `ern_fs`'s clause and `range/3`, its tests in `ern_stdlib_tests`, and its row of the bench. The release's note says that it went and what to write.
- Issue 30, answered when the build is released, and ernest-httpd's session told of the archive and that `readRange` is gone from it.

## For the build

- `open` reads the path's entry before it opens, as every function here does, since a named pipe's open waits for a writer. It reads the open file's own entry after, and answers `Left(NotAFile)` where that is no regular file.
- `close` ends the process as a kill does and waits for its end, so that it never waits behind a read.
- The host makes room for a read's count before it reads, and answers `enomem` for a count it has no room for. `range/3` bounds the count by the file's size, found by seeking its end, which the host refuses on a file such as `/proc/cpuinfo`, and whose entry has size 0. `readAt` needs a bound on every read that does not refuse a file `Fs.read` reads whole, and the cost's prototype has none.
- The cost of a read through an open file is measured against the host's read and against a socket's, and the open file's memory against a socket's.
