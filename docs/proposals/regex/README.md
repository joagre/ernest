# Regular expressions

What each file here is, and which is current. Not yet in the plan.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | a library, `libs/regex`, over the host's `re`: what is decided, the shape proposed, what the host answers, the reading against its owners, and the decisions still open | current; read against its owners 2026-11-30, six decisions open under *Open*, not yet ready; nothing built |
| `probes/re_forms.erl` | what `re` answers for each form the library would shim: captures, split, replace, a compile error, `\d` with and without `(*UCP)`, empty matches, and a pattern run on another node | OTP alone: from `probes/`, `erlc re_forms.erl && erl -noshell -run re_forms main` |
| `probes/re_edges.erl` | what `re` answers at the edges a shim would pass on: the compiled pattern's shape, the match limit with and without `report_errors`, `\C` on a character of two bytes, a replacement's template and a split by an empty match | OTP alone: from `probes/`, `erlc re_edges.erl && erl -noshell -run re_edges main` |
