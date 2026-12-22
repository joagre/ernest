# The examples on the site

What each file here is, and which is current. Item 340 of the plan; the log's *The Examples on the Site* and *The Claims and the Examples, Read Again* decided what it builds.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | what a reader sees, the design in twelve points, what was weighed and not taken, what a first user meets, and what each owner gains | current; ready, 2026-12-22, each recommendation taken, point 12's the same day |
| `probes/comments.sh` | the twelve examples' opening comments, each line's `// ` taken off, through the site's own generator, appended to a copy of the questions page | run 2026-12-22 on the comments as they stand |
| [`examples/philosophers.ern`](../../../examples/philosophers.ern) | the dining philosophers, which ends in the deadlock's report on every run | point 9; a probe, moved to `examples/` with item 340's build |
| [`examples/mandelbrot.ern`](../../../examples/mandelbrot.ern) | the Mandelbrot set as text, its rows computed on peers by `Peer.computeAnywhere` | point 10; a probe, moved to `examples/` with item 340's build |
| [`examples/sharded_store.ern`](../../../examples/sharded_store.ern) | a store whose shards `Peer.spawnMonitored` starts on bare peers, told on standard input, which says a peer's loss as it comes | point 12; a probe, moved to `examples/` with item 340's build |
