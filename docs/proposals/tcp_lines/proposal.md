# Lines from a socket

Status: built, 2026-12-19, the plan's item 311 of Milestone 0.15.0, decided with the user
that day as recommended below (the log's *A Socket Reads Lines*). Report Appendix E.18 holds
its rules.

## The question

Nothing in `Tcp` reads a line. A program that speaks a line protocol reads pieces, joins
them, and finds each line feed itself, as guide §8.8 does. The guide's own reader searched
everything it held at each piece, so a line of 10 MB took 200 s until 0.14.2 (feedback 366;
the log's *The Guide's Line Reader in Linear Time*). Chat, a REPL over a socket, SMTP, IRC,
Redis's inline commands and JSON lines are all read by lines.

Feedback 254 asked for a line form on 2026-11-17 and was dropped by E.0 rule 3. A line's
limit, its text and its carriage return were choices, and the three sites made three
(the log's *Seven Entries of the Feedback*). E.0 rule 2 then gained its sentence that a
socket and a started program have no line form. This proposal answers the three choices.

## What one writes

The reader of guide §8.8:

```ernest
fn reader(socket : Address(Tcp.SocketMsg), recipient : Address(Option(Bytes))) : Unit =
    match Tcp.readLineForever(socket, 65536) {
        Right(line) -> {
            send(recipient, Some(line));
            reader(socket, recipient)
        }
      | Left(_) ->
            send(recipient, None)
    }
```

The session writes each line back as it arrives. It carries no bytes between messages and
searches nothing. `examples/shout.ern` loses `answerLines` and the bytes it carries.

## The design

```
Tcp.readLine : (Address(SocketMsg), Int, Int) -> Either(Io.Error, Bytes) // socket, the longest line, ms: the bytes through the next line feed
Tcp.readLineForever : (Address(SocketMsg), Int) -> Either(Io.Error, Bytes) // readLine without a time
```

1. **A line is the bytes through the next line feed**, byte 10, as they arrived. A carriage
   return before the line feed stays.
2. **The limit is an argument.** A read answers at most `limit` bytes, the line feed
   counted. Where `limit` bytes arrive before a line feed, the read answers those bytes, and
   the rest of the line is the next read's. A limit below 1 answers `Left(Invalid)`.
3. **The last bytes before a close are a line.** Where the connection closes after bytes
   with no line feed, the read answers them, and the next read answers `Left(Closed)`.
   E.18 already promises that what arrived before a close is read before `Left(Closed)`.
4. **A line read takes what its line needs.** It asks the host for pieces until a line feed
   or the limit, so the socket holds at most `limit` bytes and one piece for it. The bytes
   after the line wait in the socket for the next read of either kind, and a `Tcp.read`
   answers what the socket holds without a wait.
5. **A line read that times out has taken nothing**, as a read that times out has taken
   nothing. The bytes that arrived wait in the socket for the next read.
6. **Each byte is searched once.** Only the piece just taken is searched, so a line costs
   time linear in its size.
7. **TLS reads the same.** One set of functions reads over TLS or not.
8. **`readLineForever` is the twin** that item 92 gave `read` and `accept`, for a reader
   that reads for as long as the connection lives.

The three choices of feedback 254 are answered this way:

- **The limit** is the program's argument, as rule 3 asks of a choice.
- **The text** is bytes, as `Tcp.read` answers. A line the limit cuts may end inside a
  character.
- **The carriage return** stays, as the host's line mode keeps it.

The line feed stays too, unlike `Io.readLine`'s. It tells a whole line from one the limit
or the close cut. The host's port has the same three rules with a flag in place of the line
feed: `{line, L}` delivers a line longer than `L` in several messages, marked `noeol`, and
the last bytes before the end of the output as a line marked `noeol`.

## Why not the host's line mode

The host splits lines for a socket, `{packet, line}`. `probes/lines.erl` reads it as
Ernest's socket reads, on OTP 29 (`probes/run.log`):

- over TCP, a line longer than the host's buffer, 9216 bytes, arrives in pieces of 9216,
  with `packet_size` set or not;
- over TLS, the host cuts no line: a line of 1 MB arrived whole, so the far end decides
  how much the socket holds;
- over both, the bytes after the last line feed are dropped when the connection closes.

The host's line mode differs at three edges, so by E.0 rule 1 it does not do the work.

The split is the socket process's, which holds the bytes no read has taken. A split in
Ernest over `Tcp.read` would have to give the bytes after a line back to the socket. A
second reader of the socket could read between the two calls and take bytes out of their
order.

## Weighed and not taken

| Form | Why not |
|---|---|
| No limit | The far end would decide how much a socket holds. A server that faces the network would go back to `Tcp.read`. |
| A fixed limit, the host's 9216 | A choice the library makes for the program (rule 3). Over TLS the host has none, and a protocol of JSON lines meets it at once. |
| `Left` at the limit | A new error, and a second rule for what becomes of the bytes. The cut piece is the host's own form. |
| The line without its line feed | A cut line could not be told from a whole one. |
| A `String` | A cut line may end inside a character, and a socket carries bytes. |
| The line mode set once, at the open | E.18 has no options, and a protocol of a header line and a body needs both reads on one socket. |
| A line form of a started program | `Os.read` answers the pieces of two streams in the order they arrive. A line read of one stream would leave the other's pieces waiting. |

## What changes

- **E.0 rule 2.** "A socket and a started program are read in pieces of bytes and have no
  line form" becomes a sentence on a started program alone.
- **E.18.** The primitives gain `readLine` and `readLineForever`, with and without a time.
  A paragraph states the line read by the points above. `Tcp.read` answers what a line read
  left without a wait. The host takes one piece for each read, and for a line read as many
  as its line needs. The paragraphs on a timeout, on a time of 0 and on the forever twins
  name the line read. The listing gains two lines.
- **`tcp.ern`'s page** says the same.
- **Guide §8.8.** The server reads lines, and the paragraph on splitting them by hand goes.
  The guide's list of what does not deliver names `Tcp.readLine` beside `Tcp.read`.
- **`examples/shout.ern`** reads lines.
- **`docs/design/runtime.md`**: one piece taken for each read, and for a line read as many
  as its line needs.
- No rule of §3 to §9 changes, so `docs/soundness.md` does not.

## The cost

A line read is one call to the socket's process for each line. The host's line mode sends
the socket's owner one message for each line, so the build measures the call against
`{packet, line}` on lines of 50 bytes, 100 to a piece, and on a line of 10 MB.

## Decided

Both on 2026-12-19, with the user, as recommended:

1. **A socket gets a line form**, which reverses feedback 254's verdict.
2. **The design above**: the limit an argument and a cut line answered as a piece, the line
   feed and the carriage return kept, the last bytes before a close answered as a line,
   the forever twin, and no line form for a started program.
