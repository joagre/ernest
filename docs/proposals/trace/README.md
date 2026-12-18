# Tracing a function's calls

What each file here is, and which is current. Not planned since 2026-12-18 (the log's *`:trace f` Leaves the Plan*).

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | the question, what one types, the design in eight points, what was weighed and not taken, what it does not propose, what the host and the code give, what the report gains, and the probes the build makes first | current; not planned since 2026-12-18: its six points decided with the user on 2026-12-04, not yet read against each owner it touches |
| `probes/tr.ern` | the program traced: a function of two parameters, a generic one with a requirement, one with a local `fn` and a lambda, one that takes a record, a list and a tuple, and a receive loop, called round after round by a driver | the toolchain built: `bin/ern build tr.ern` |
| `probes/tprobe.erl` | runs on the program's host: a session of the host's tracer whose tracer process hands a bounded count of messages on or counts them, the looper's memory, what a reload and a tracer's death leave of a trace | loaded there by `tctl` |
| `probes/tctl.erl` | runs on a host of its own beside the program's, joined by the host's distribution, and drives each probe; its header says how | OTP alone, beside the program run with `bin/ern`'s own command line and a short name |
| `probes/run.log` | what `tctl` printed: the functions of the unit, a call and a return of each kind as the host's terms, the pattern without `local` that delivers nothing, a reload and a tracer's death | 2026-12-04 |
| `probes/memory.log` | the looper's stack and memory each 100,000 messages: untraced, under a return trace, after the session's end, under a call trace alone | 2026-12-04, on a fresh host |
