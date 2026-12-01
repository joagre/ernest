# What a socket's end holds, drops and tells

Status: probes run and read, 2026-11-30. **Decided** with the user that day, each proposal below as written and the two sentences after them; E.18 and E.21 state them, read cold once, and the build follows. On 2026-12-01 the first proposal's emptying was shown not to hold over TLS past one piece, and its form there is open again (the log's *The Emptying Does Not Hold Over TLS*); decided the same day: a transport module under the host's `ssl`, and the emptying bounded by the kernel's buffer, which covers what had arrived and no more (the log's *The Transport Module and What Has Arrived*). The plan's MVP 4.5, items 122 and 158, and the two halves issue 23 of Ernest's tracker left open. Built 2026-12-01, E.18 and E.21 stating it, the writer's collection and a narrower sentence over TLS decided with the user that day (the log's *A Socket's End, Built*).

## The questions

Four questions hang on one mechanism, the socket's closer (report Appendix E.18).

1. Does a close with bytes the program never read have to reset the connection?
2. Can a read tell a reset from a close?
3. Does `Tcp` gain a function that ends a socket at once and drops what its host holds?
4. Are a writer's timed-out writes bounded?

Kept as the log decided them: `Tcp.close` answers once its bytes are with the kernel and waits for nothing the far end does; `Tcp` has no half-close; the closer looks once a second, over TCP and TLS alike; its bounds are 5 seconds and 3 minutes.

All runs are on OTP 29.1.3 and Linux 6.12, over the loopback. The programs, the prototype and every figure are kept with the project's probes, `mvp45_close_round/`, whose `notes.md` says how each is run.

## What the probes show

### A close and the bytes it never read

Three forms of the closer were prototyped beside today's.

- **empty**: what has arrived unread is taken and dropped just before the host's close, over TLS before the closing record. Nothing else changes.
- **drain**: a process reads and drops what arrives after the close has answered, until the far end closes or 5 seconds pass.
- **drain by downgrade**, over TLS only: the host's `ssl` writes the record and hands back the raw socket, which is then read.

What a far end written in Python received of 2,621,440 bytes, reading TLS strictly:

| Far end | today | empty | drain |
|---|---|---|---|
| sent 20,000 bytes first, then reads, TCP | all, then a reset, 8 of 9 | all, clean end | all, clean end |
| the same, reading slowly, TCP | lost, 6 of 6 | all, 3 of 3 | all, 3 of 3 |
| the same, TLS | lost, 5 of 11 | all, 8 of 8 | all, 4 of 4, by downgrade |
| sends on after the close, reads at once | all, then a reset | all, clean end | all, clean end |
| sends 20,000 bytes after the close, reads nothing before, TCP | 112,704 | 112,704 | all |
| the same, TLS | 98,304 | 98,304 | all, by downgrade only |

What each form holds after the close has answered:

| Far end | today and empty | drain | drain by downgrade |
|---|---|---|---|
| closes at once | nothing | 0 to 2 ms | 1 to 45 ms, and 5 s in one case not explained |
| stays open | nothing | 5 s | 5 s |
| keeps sending | nothing | 5 s, dropping 8 MB | no bound: 60 s and 98 MB in the run |

No form made `Tcp.close` answer later than today by more than 0.1 ms.

The host's own close empties nothing. With OTP alone, a server socket sent 20,000 bytes that its process never took, then written 2,621,440 bytes and closed:

| The server's reading mode | The client reads | Then |
|---|---|---|
| passive, nothing unread | all | closed |
| passive, 20,000 unread | 2,458,752, and 1,043,712 in a second run | a reset |
| active once, one piece taken | all | a reset |
| `{active, true}`, the host's usual mode | all, both runs | closed |

In `{active, true}` the host's driver takes every byte as it arrives, so nothing is left in the kernel at the close. A socket in Ernest takes one piece for each read (E.18), which leaves the rest there.

Over TLS the plain drain mends nothing more than empty does: the shutdown that writes the record shuts the reading side too.

### A reset as a read sees it

72 cases, 3 runs each, the same every time.

- With the options the runtime reads by, a reset reads as a close in every case, over TCP and over TLS.
- With the host's `show_econnreset`, over TCP a reset reads apart only where no end of the stream came before it. An end followed by a reset reads as a close. That is the order the socket's own closer sends when its bound passes.
- Over TLS a reset never reads apart. With the option, a read armed after the reset is told nothing at all and waits to its deadline.

### What a writer holds

A program wrote 64 KiB every 10 ms to a far end that read nothing.

- 41 writes answered `Right(Unit)`. Every later one answered `Left(Timeout)` and waits in the mailbox of the socket's writer.
- At 3,000 writes the node held 250 MB, from 46 MB. Nothing bounds it but the writes the program makes.
- A close, a kill or the owner's death gives it all back at once. Writes still in the mailbox are never sent.
- The far end reading gives the mailbox back, but 9 seconds later the writer still held 44 MB of writes already sent, until it next ran.
- `Process.status` of the socket read 2.9 MB while 194 MB waited in the writer's mailbox.
- A write of 16 MiB answered `Left(Timeout)` at its 2 seconds with 11.6 MB of its own bytes still in the host's queue, 3 runs of 3.

## What this proposes

**1. The close empties what arrived unread.** It is a promise beyond the host's close, and its reason is the table above: it gives back at the close what the host's usual mode gives, where the loss comes from how a socket in Ernest reads and not from the program. As a socket closes, what has arrived and its program has not read is dropped before the host's close. It mends the case a first user meets, a server that answers and closes with a request's bytes unread, over TCP and TLS by one mechanism. It costs no process, no hold and no time a run could measure. Bytes that reach a socket after its close still reset it, which E.18 states.

The session leaned to the drain before the probes: it is set aside for its 5 seconds on every close whose far end stays open, and for TLS, where only the downgrade mends more and its wait has no bound.

**2. A reset reads as `Closed`.** No `Io.Error` is added. The host cannot tell a reset from a close over TLS, nor over TCP for the reset this runtime's own closer sends. An answer given sometimes is one no program can rest on. E.18 says that a read cannot tell them apart, and that a program which must know that it has every byte frames what it sends.

**3. No function ends a socket at once.** Item 158's function is not built. A kill already gives back the node's memory at once, and holds the host's socket only for E.18's bound. What is left, a place held 5 seconds over TCP and 15 over TLS, gets its line in the known issues.

**4. A write that timed out is the socket's to send, and its cost is stated.** E.18 says where such a write waits, that nothing bounds what a program writes so but the program, and that it is dropped unsent at the socket's end. A bound of the runtime's own would cut a gap in the stream or end the socket at the first timeout, and is not proposed.

**5. What is held past its use is given back.** The writer lets go of the writes it has sent once its mailbox is empty. The build shows its cost as a fraction of a write on a connection that writes small pieces often, or comes back with the figures.

## Sentences a run shows false

Each is mended whatever is decided above. Of the bound, E.18 now says that where it passes the reset drops what the kernel's buffer still held too; of a failed write, that over TLS the piece the host had taken ahead is still read.

| Where | It says | A run shows |
|---|---|---|
| E.18, a write's wait | the milliseconds never wait on the far end's taking of the write's own bytes | they do: the host counts the write's own bytes in its queue |
| E.18, the bound | the bound is over what the host's driver holds; what the kernel took is sent on the kernel's time | the reset at the bound drops what the kernel took too |
| E.18, unread bytes | a close with unread bytes resets, and the far end reads `Closed` | not over TLS for bytes the host had taken ahead; and a far end not written in Ernest reads a reset. Proposal 1 replaces the sentence |
| E.18, the close after the last byte | over TCP the far end reads the close straight after the last byte | not where unread bytes stood at the close: a reset and no end. Proposal 1 makes it true |
| E.18, a failed write | what had arrived and no read had taken is lost | over TLS the piece the host took ahead is still read |
| E.21, a socket's memory | its mailbox and each binary it references are counted | a waiting message's binaries are not |

For E.21 the choice is to count them or to say so. Saying so is proposed: counting reads every waiting message.

## What this does not propose

- A half-close in `Tcp`, set aside twice by the log.
- A time for `Tcp.close`, which E.18's bound already ends.
- A change to the closer's look or its two bounds.

## Not shown

- Any of it over a real network, or on another system than Linux.
- A far end that keeps sending and reads slowly, against the empty form: by the figures above it would lose as today.
- A byte that arrives between the emptying and the host's close. It was not seen, and it is then a byte after the close.
- The writer over TLS.
