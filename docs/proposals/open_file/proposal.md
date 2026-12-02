# A file read through one open

Status: probes run and the proposal written, 2026-12-02. **Decided** with the user that day, each of its five points: the mechanism, an open file as a process, that it is read and not written, that it has no `give`, that `readRange` goes, and the names. Read cold once that day, by a reader who knew other systems' file interfaces and saw none of the reasoning, and mended by what the reading found. Read against each owner that day, which its directory's README holds. **Ready**, the user's word of that day: the report's sentences are written from it, read cold, and the code follows. The plan's MVP 4.5, item 186, and issue 30 of Ernest's tracker.

## The question

Every function of `Fs` takes a path, and each call opens its path anew (report Appendix E.17). A file read in ranges is so read by several opens. Where another file is renamed over the path between two of them, the first ranges are the old file's and the later ones the new file's.

A server that sends a large file a piece at a time meets it at a deploy. Issue 30's run sent a body of the announced 20,000,000 bytes, 10,878,976 of the old file and 9,121,024 of the new. `rsync`, and every deploy that writes a file beside its place and renames it in, does this to a server it does not know.

E.17 states today's rule. The question is whether `Fs` gains a read that holds one file across calls, and in what form, and what then becomes of `readRange`.

## What the host gives

Run on OTP 29 and Linux 6.12, the host alone, on ext4 and on tmpfs with the same answers but for the last row. The programs are in [`probes/`](probes/).

| What was run | What the host answered |
|---|---|
| A file opened, another renamed over its path, the open file read | the old file's bytes; its size 8 by the open file and 12 by the path |
| A file opened, its path removed, the open file read | the file's bytes, and its entry |
| A file opened, its path written in place as `Fs.write` writes, the open file read | the new bytes, and the end where the new content ends |
| The open file read by a process that did not open it | refused: `not_on_controlling_process` |
| The process that opened it killed | the file is closed as the death is told |
| That process killed while the host reads for it | the death is told at once, and the file closes when the read returns |
| `file:read_file_info/2` given the open file | the entry of the file that is open |
| A file's device and inode numbers, after another file is renamed over it | on ext4 the next file made took both, in 100 runs of 100; on tmpfs in none |
| The same while the replaced file is held open | no file of 50 made took them, in 100 runs, and the path's never equaled the open file's |
| The open file's size, after an append and after a shorter write in place | 8, then 12, then 2, and a read at 8 then answers no bytes |
| 8 bytes read with a count of 2^44 | `enomem`: the host makes room for the count before it reads |
| `/proc/cpuinfo`, a regular file | size 0 by its entry and 45,503 bytes read; its end cannot be sought |

Two of these decide the form. On the host an open file belongs to one process and closes with it, so it is a process's already. And where no file is held open, nothing the host says of a path tells a file from the one that replaced it: the device and inode numbers, the only identity the host gives a path's file, are another file's a moment later. They are not while the file is held open.

## What this proposes

**An open file is a process**, as a socket and a running program are (E.18, E.23). Decided. E.0's rule 1 ends on the sentence that decides it: where a value's identity, lifetime or failure is the program's concern, it is a process.

```
abstract type FileMsg // what an open file takes
Fs.open : (Path, Int) -> Either(Io.Error, Address(FileMsg)) // a regular file, opened for reading
Fs.readAt : (Address(FileMsg), Int, Int, Int) -> Either(Io.Error, Bytes) // up to count bytes from offset, fewer at the end of the file and none past it; an offset or a count below 0 is 0
Fs.statOpen : (Address(FileMsg), Int) -> Either(Io.Error, Entry) // the open file as it is now, its path the one it was opened by
Fs.close : (Address(FileMsg)) -> Unit
```

A server opens the file, reads its entry for the response's length and date, reads each piece through it, and closes it. Every byte and both headers are then one file's.

1. **`open` opens what the path names at that call**, its links followed, for reading. It answers as `read` answers for a path: `Left(NotFound)`, `Left(Denied)`, `Left(Invalid)`, and `Left(NotAFile)` for anything but a regular file. At the limit of open files and at a full table of processes it answers as §12 and §12.5 say.
2. **Every read through it is of that one file**, whatever its path names later, and never of another. A file renamed over or removed is read as it was opened, or, where the host can no longer reach it, a file on another machine removed there, its read answers a `Left`.
3. **The promise is one file, and not one content.** A file written in place while it is open, by `Fs.write`, `Fs.append` or a copy onto it, is read as it is at each read. This is the host's rule, and E.17 would state it.
4. **`readAt` reads a range**: up to the count of bytes from the offset, fewer at the file's end and none past it, an offset or a count below 0 being 0, as `readRange` reads one today. The open file keeps no position, so a read by one process moves nothing for another. Its reads are made one at a time, in the order they came, and a read's milliseconds run while it waits behind another. A program that reads one file from several processes side by side opens it once for each.
5. **`statOpen` answers the open file's entry as it is at that call**, the entry of the file its reads read, where a `stat` of the path may be another file's. A file written in place after it is longer or shorter than the entry said (point 3), and some files of the host have no size in their entry. So a program that reads to a size it announced ends on a read of no bytes too.
6. **It lives as a socket lives.** Its site is `Fs.open`. The process that called `open` owns it, and it lives until `close`, until it is killed, until a fault ends it, until its owner dies, or until the program ends. It is bound to its node (§3.11). It is a foreign process and no system process, so `Process.live`, `Process.status` and `Process.subscribeFaults` include it. On one that has ended, or that ends while a call waits on it, `readAt` and `statOpen` answer `Left(Closed)`, and `close` does nothing.
7. **`close` takes no milliseconds.** It answers once the open file has ended, which waits on the runtime's own process and never on the file's device (E.0 shape rule 8). The host closes the file as the process ends, or, where the host is still making a read, when that read returns.
8. **`open`, `readAt` and `statOpen` take milliseconds**, as every request of a file does. A read that answered `Left(Timeout)` is still made by the host, and a later read waits behind it. An `open` that answered `Left(Timeout)` holds nothing: a file the host opens after it is closed at once.

Four things are left out, each on purpose, and one function goes.

9. **An open file is read, and not written.** Decided. `write`, `append` and `sync` stay the path's. A program writes files of its own, which no stranger renames over between two appends, so no program has shown a write that a path gets wrong. An append by its path follows a log that is rotated, which an open file would not. On the host alone a line of 100 bytes appended by its path costs 7 to 9 µs, and about 1 µs through a file kept open, and nothing is built only to go faster. `Fs` writes at no offset, which an open file that writes would give, and no program has asked for it. A file opened for writing would be a function and a message type of its own.
10. **There is no `give`.** Decided. A socket is accepted once and a program started once, by a process that hands it on, so each needs a way to change its owner. A file is opened by the process that reads it. A listener and a table of `Ets` have an owner and no `give` either. An open file's address is sent as any address is, and another process reads through it while its owner lives. A process that opens a file and wants another to send it has that one open it: a second `open` may be another file.
11. **There is no read with a position.** One function reads from any place, and a second that reads on from the last would add a state that two readers share.
12. **Nothing asks whether the path still names the open file.** Decided. The probe shows that the host could answer it: while a file is held open its device and inode are no other file's. A program that follows a log across its rotation would ask, and until one does it tells a rotation by the size and the time, which is a guess. It can be added later and breaks nothing.
13. **`readRange` goes**, in the release that brings `open`. Decided. It was added so that a file too large to hold whole could be read a part at a time, which is the loop that mixes two files, and its page and `read`'s teach that loop. The open file does that job soundly. A `stat` and then a range are two opens of what may be two files, as two ranges are. No file interface the comparison below names reads a range by a path. What is left of it is one range alone, a file's first bytes, which is three calls then, `open`, `readAt` and `close`, a second way to do what they do (principle 2). No program in Ernest's repository calls it, and each of ernest-httpd's three calls follows a `stat`. E.17's sentence on ranges read by several calls goes with it, and the sentence that each call opens its path anew stays.

## What it costs

Measured with the host alone, a prototype of the process and not the built thing: a 20 MB file read in 306 pieces of 64 KiB, each figure the median of 20 readings, run eight times, on ext4 and on tmpfs.

| | A piece |
|---|---|
| By the path, as `readRange` serves a range today: a process, a stat, an open and a close each piece | 19 to 30 µs |
| Through a process that holds the file open | 5 to 9 µs |
| The host's read alone | 4 to 7 µs |

An open and a close, with the process made and ended, took 9 to 19 µs. An open file held 4 to 8 KB of the node's memory, and holds one of the host's open files.

So a file sent through one open costs a quarter to a half of what it costs today. Within a run the process added about 1 µs to the host's read in seven runs of the eight, and 4 µs in one.

## Weighed and set aside

**The file system's process holding every open file**, a handle being a value. `Fs` has one system process, which today starts a process for each request so that one slow file does not hold up the rest. The host lets only the process that opened a file read it, so the system process would make every read of every open file itself, one at a time. It would watch each handle's owner and close the file at the owner's death, a socket's bookkeeping kept in a table. And the handle would be a value with a lifetime, which E.0's rule 1 refuses. A process for each open file is one process where a file read in 306 pieces starts 306 today.

**`open` answering the entry with the address.** It saves a server one call. A program that follows a file still needs `statOpen`, so it would be a second way to the same entry.

**A function of `Tcp` that sends a file**, as the host's `sendfile` does. The response's headers still need the open file's entry, it does nothing over TLS, and it serves no program that reads a file for itself.

**A fold over a file's pieces.** One function that opens, calls the program's function for each piece and closes. It hides the same resource: a fold whose caller dies midway needs the owner's rule all the same. It also needs the entry for the headers, an offset for a part of a file, a way to stop early and a rule for what its milliseconds bound, and it is then one server's loop with six arguments. A program writes that loop in a few lines over `open`.

**A read that refuses a file that changed.** `readRange` would take what a `stat` answered and answer an error where the path names another file. It cannot finish the old file, so a download during a deploy is cut. And it is not sound: the probe's last row is a new file with the old one's device and inode. A check of the size and the time beside them is a guess.

**A hard link of the program's own**, read in ranges and then removed. It needs no new mechanism. But a server does not own the files it serves, and Linux then refuses the link: `ln /etc/hostname` here answers `Operation not permitted`. It also needs a directory on the same file system, and leaves links behind where the program is killed.

**A module of its own, `File`.** Its names would be shorter. But a reader looks for a file's operations in `Fs`, and the file system's reference is private to `Fs` (§8.2).

**Other names.** Decided: `open`, `readAt`, `statOpen`, `close` and `FileMsg`. The read has no counterpart by a path once `readRange` is gone, so it has a verb of its own, and Ernest says a place with `At`, `List.removeAt` and `Clock.alarmAt`. `readOpen` would read as the whole open file, beside `Fs.read`. The entry is `Fs.stat` of the second kind, which E.0's shape rule 2 names with the kind, as `closeListener` is named. `statFile` and `readFile` are set aside, since a reader who knows Erlang's `file:read_file` takes them for a path's, and `entry`, after `Tcp.port`, since it would give one operation two names on two kinds.

## Beside the file interfaces a reader knows

| The proposal | Erlang's `file` | POSIX |
|---|---|---|
| `Fs.open(path, ms)`, a process that ends with its owner | `file:open/2`, which without `raw` answers a process that ends with its opener | `open` |
| `Fs.readAt(file, offset, count, ms)` | `file:pread/3` | `pread` |
| `Fs.statOpen(file, ms)` | `file:read_file_info/1` given the open file | `fstat` |
| `Fs.close(file)` | `file:close/1` | `close` |
| not taken: a position, and a read from it | `file:read/2`, `file:position/2` | `read`, `lseek` |
| not taken: a write through the open file | `file:write/2`, `file:pwrite/3`, `file:sync/1` | `write`, `pwrite`, `fsync` |
| `Fs.read(path, ms)`, the whole file by its path, as today | `file:read_file/1` | none |
| `Fs.readRange`, which goes | none | none |

What is taken is each interface's own, under names of Ernest's. What is not taken can be added later and breaks no program. The one thing removed, a range read by a path, is in neither.

## What an earlier decision said

The log's *What `Fs` Holds*, of 2026-09-28, in its paragraph on a file read in parts, weighed an open file as a process against `readRange` and took `readRange`. It gave three reasons: a handle and its lifetime in `Fs`, a message for every part, and a concept no program had asked for. A program has now asked. The lifetime is the one a socket and a running program have, under the same owner's rule. And the message costs less than the open and the close it replaces.

## Not shown

A device that does not answer was not run. A named pipe that nothing writes to stood in for it, in `probes/stuck.erl`. A network file system was not run: that a file removed on another machine answers an error at the next read, and never another file's bytes, is what its protocol says, and point 2 is worded for it.

The costs are the host's alone. The call from Ernest and the owner's bookkeeping are not in them, and the build measures them against a socket's.
