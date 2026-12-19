# Lines from a socket

What each file here is, and which is current. The plan's item 311 of Milestone 0.15.0.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | the question, what one writes, the design in eight points, why not the host's line mode, what was weighed and not taken, what changes, the cost, and the two decisions | current; decided with the user on 2026-12-19 and read against its owners; to be built |
| `probes/lines.erl` | the host's `{packet, line}` over `gen_tcp` and `ssl`, read with `{active, once}` as Ernest's socket reads: lines in one write, a carriage return, long lines with and without `packet_size` and `buffer`, a last line with no line feed before a close, and a switch to raw bytes after a line | OTP alone; its header says how to run it |
| `probes/run.log` | what `lines.erl` printed | 2026-12-19, OTP 29 |
