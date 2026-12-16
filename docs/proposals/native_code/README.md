# Calling C

What each file here is, and which is current.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | the question, what the measures say, what it proposes, how a call behaves, the alternative of building nothing, what others do, what it does not propose, and what is open | current; it matures, with nothing decided and no item in the plan; building nothing is what it recommends today |
| `probes/run.sh` | builds the three files below in a directory of its own and runs them three times | OTP and a C compiler alone: `sh probes/run.sh` |
| `probes/native.erl` | times a call of one C function by a NIF, a long NIF, a port, and a port a process of its own holds; times the start of a C process; shows whether one that never returns ends with its owner | run by `run.sh` |
| `probes/sum_nif.c` | the function as a NIF, written by hand | built by `run.sh` |
| `probes/sum_port.c` | the function in a process of its own, with its frames and the thread that watches for the owner's end | built by `run.sh` |
