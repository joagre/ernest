# Regular expressions

What each file here is, and which is current. The plan's item is MVP 4.5's 187.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | a library, `libs/regex`, over the host's `re`: what is decided, the shape, what the host answers, the two readings against its owners, and what is left out | current; ready, the user's word of 2026-11-30, every decision made with them and read against its owners as decided; MVP 4.5's item 187; nothing built |
| `probes/re_forms.erl` | what `re` answers for each form the library would shim: captures, split, replace, a compile error, `\d` with and without `(*UCP)`, empty matches, and a pattern run on another node | OTP alone: from `probes/`, `erlc re_forms.erl && erl -noshell -run re_forms main` |
| `probes/re_edges.erl` | what `re` answers at the edges a shim would pass on: the compiled pattern's shape, the match limit with and without `report_errors`, `\C` on a character of two bytes, a replacement's template and a split by an empty match | OTP alone: from `probes/`, `erlc re_edges.erl && erl -noshell -run re_edges main` |
| `probes/re_limit.erl` | what the host's limits on a match are and what a match holds on its way to one: the least limit that answers, the count anew from each place, ordinary patterns on texts of 1,000,000 and 5,000,000 characters with the memory held, and the depth and heap limits a pattern sets | OTP alone, on Linux: from `probes/`, `erlc re_limit.erl && erl -noshell -run re_limit main` |
