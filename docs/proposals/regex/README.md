# Regular expressions

What each file here is, and which is current. Not yet in the plan.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | a library, `libs/regex`, over the host's `re`: what is decided, the shape proposed, what the host answers, and the decisions still open | current; decided with the user 2026-11-30, to be read against its owners before it is called ready; nothing built |
| `probes/re_forms.erl` | what `re` answers for each form the library would shim: captures, split, replace, a compile error, `\d` with and without `(*UCP)`, empty matches, and a pattern run on another node | OTP alone: from `probes/`, `erlc re_forms.erl && erl -noshell -run re_forms main` |
