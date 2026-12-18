# Letting go of code

What each file here is, and which is current. Not planned since 2026-12-18 (the log's *What a Purge Needs Leaves the Plan*).

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | the question, what it proposes with the recommendation for each thing that could still be built, and what it does not; then what that stands on: how long a node lasts, what a let-go gives back, what a version shares with the one before, when old content gets a new name, the design of the forms kept encoded, what the probes and the code show, and what a later let-go would answer | current; the forms kept encoded built, the rest not planned since 2026-12-18 |
| `probes/reload/` | a fun of a deleted and purged module reaching `undefined_lambda/3`, loaded again and run; another md5 gives `badfun` | OTP alone: from `probes/reload/`, `mkdir -p ebin && erlc -o ebin src/eh.erl src/probe.erl && erl -noshell -pa ebin -run probe run` |
| `probes/twoversion/` | Erlang's two-version limit: the third load kills a process still in the first | OTP alone: its header says how |
| `probes/old_code.erl` | a delete while a process runs the code, a reload beside the old code, and the second delete refused | OTP alone: `erlc old_code.erl reloader.erl && erl -noshell -run old_code main` |
| `probes/purge_cost.erl` | a delete and a purge timed against the processes alive | OTP alone: `erlc purge_cost.erl && erl -noshell -run purge_cost main literal 0 10000 100000` |
| `probes/freed.erl` | a unit's code before a load, after it and after a purge, and its forms as a term, as the chunk, and as the code table's row keeps them | the toolchain built: its header says how |
| `probes/residue.erl` | what a purge never gives back, per distinct unit, and that one unit loaded again under its name adds nothing | the toolchain built: its header says how |
| `probes/decode.erl` | what a reader of a unit's forms pays where they are kept encoded, against today's read: the whole chunk's decode and encode, the test for the same forms, and the record with each definition encoded alone, its bytes, its making and a definition's decode | the toolchain built: its header says how |
| `probes/reloader.erl` | the error handler `old_code` and `unit_costs` run under | |
| `probes/unit_costs.erl` | each unit's sizes, and a reload's and a remake's times | the toolchain built: its header says how |
| `probes/remade_md5.erl` | a unit remade from its forms, its md5 against the build's | the toolchain built: its header says how |
| `probes/shared.erl` | what a version of a module shares with the one before, over its committed history: the hashes held, the entries of the same bytes, and what forms kept once would return of code and row | the toolchain built: its header says how the history is made and how it runs |
| `probes/remade_diff.erl` | where such a unit differs from the build's: its functions' names and order, its `FunT` but for each entry's digest, the funs whose instructions differ, and the variables' names behind them; `host/0` shows the host order a fun's captured variables by their names | the toolchain built: its header says how; `host/0` OTP alone |
