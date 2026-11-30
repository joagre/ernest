# What a socket's end holds, drops and tells

What each file here is, and which is current. The plan's MVP 4.5, items 122 and 158, with the two halves issue 23 of Ernest's tracker left open.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | what the probes show of a close with unread bytes, of a reset as a read sees it and of what a socket's writer holds; what it proposes of each; and the sentences of E.18 and E.21 a run shows false | current; written and decided 2026-11-30, E.18 and E.21 stating it, its build to follow |

The probes are kept with the project's probes, `mvp45_close_round/`: `notes.md` with every figure and how each program is run, the programs, the far ends in Python, and the prototype of the closer's forms as a diff of `src/runtime/ern_tcp.erl`.
