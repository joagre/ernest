# Letting go of code no one uses

Status: the reading and what it proposes, 2026-11-29. Decided with the user that day: the forms kept compact, its first proposal. Its design is *The forms kept encoded*, which is built once the user says it is ready. The rest waits for comments. The plan's MVP 4.5, item 2.

## The question

A node holds every unit it loads for its life (report §11.2). A unit is an Erlang module that Ernest loads from a binary, off the code path: a build's module (`ern@m`), a reload's version (`ern@m$2`), or the definitions a peer sent (`ern$7`). Can a node let go of a unit and still run it when it is called again?

Since ERTS 9.0, `erlang:check_process_code/3` ignores funs, so nothing tells whether a fun of a module is alive. Here that is not asked. A module that no process runs is deleted and purged. A fun of it, called later, reaches the process's `undefined_lambda/3`, and an external call reaches `undefined_function/3`. A handler there loads the module again, and the call goes on.

All runs are on OTP 29, ERTS 17.1.2. The probes are in [`probes/`](probes/).

## What a let-go gives back

Measured by `freed.erl` and `residue.erl`, in bytes. A unit's code, what its load takes, is the first two columns' sum.

| Unit | A purge returns | Stays for the host's life | Forms, as the code table keeps them | Forms, encoded | Stripped binary |
|---|---|---|---|---|---|
| `word_frequency` | 8,008 | 5,854 | 59,080 | 3,367 | 3,022 |
| `lease_broker` | 31,648 | 13,476 | 297,400 | 13,702 | 9,196 |
| `markdown` | 152,456 | 78,824 | 1,738,712 | 76,754 | 44,569 |
| `http` | 233,288 | 134,439 | 2,748,576 | 117,359 | 68,668 |

- A purge returns 58 to 70% of a unit's code. The rest stays for each distinct module the host has loaded, as its atoms do. Two hundred loads and purges of one unit under its own name added 200 bytes in all, so letting go of the same unit again costs nothing more.
- The units that pile up on a node are those no file holds: a reload's versions, a peer's definitions and a load made from forms. For each, the code table keeps the forms as a decoded term, 4 to 7.5 times the code.
- So a let-go that keeps the stripped binary returns 5 to 7% of what such a unit costs today. With the forms kept encoded, as the `.erc` holds them, it returns 29 to 38%. Keeping the forms encoded alone, with no let-go, returns 76 to 84%.
- Against that, a let-go needs the runtime's error handler in every process that runs a program's code (9), names held for units let go (10), the 23 presence checks changed (11) and the rows kept (13), and a purge costs over a microsecond for each process alive (3). On these numbers it is not worth building alone. Keeping the forms encoded is the plain change that returns most of the memory, and whether a let-go is worth adding after it is the design's question.

## What the probes show

1. **A purged module comes back on its call** (`reload/`). After delete and purge, a fun of the module reaches `undefined_lambda/3`. A handler that loads the same binary and applies the fun gets its result. A binary with another md5 gives `badfun`. The same source compiled with `debug_info` has the same md5, and runs.
2. **Old code and a reload** (`old_code.erl`). Delete the module while a process runs it, and the process goes on in the old code. A call then loads the module again as current code beside it. A fun made by the old code runs, and runs again after a later purge. While the old code stands, `code:delete/1` answers `false` and logs `Module held must be purged before deleting`.
3. **A purge costs each live process** (`purge_cost.erl`). A delete and a purge take 1.3 ms with 43 processes, 16 ms with 10,000, 130 ms with 100,000 and 540 ms with 500,000. That is 1.1 to 1.6 µs a process, on top of the walk of the process table that OTP report erlang/otp#12210 describes. A literal of 1,000 terms in the module changes nothing.
4. **Sizes** (`unit_costs.erl`), over 42 units: the standard library, the libraries and four example programs.

   | | bytes |
   |---|---|
   | loaded code (`erlang:memory(code)`) | 1,426,368 |
   | binary after `beam_lib:strip/1`, which keeps `Line` and `Type` | 280,297 |
   | the same, gzipped | 280,859 |
   | recorded forms, encoded as the `.erc` holds them | 416,523 |
   | the same forms as a term, as the code table's ETS row holds them | 9,418,096 |

5. **A reload's time** (`unit_costs.erl`). A load of the stripped binary at the first call takes 0.3 to 6.6 ms, median 0.9. A remake from the forms by the back end, with its load, takes 8 ms to 2.2 s; the largest library, `http`, takes 2.2 s.
6. **A remake's md5** (`remade_md5.erl`). Remade from its recorded forms by `ern_compile:from_compiled/5` under its own name, a unit keeps the build's md5 in 23 of the 24 programs, libraries and shell modules the probe remade. `http` differs in `Code` and `FunT`, for a reason not found, and the probe could not remake the shell's main module. In the standard library a unit keeps its md5 in 3 of 27: the build emits a standard module's foreign calls through `ern_boundary:shim_raised/6` (`#unit{standard = true}`), and a remake does not set that mark. Two remakes in one host were always identical.

## What the code shows

7. **No unit's binary is kept.** A build's unit has its `.erc` on disk, which a later build may overwrite; the md5 in the unit's row tells. A unit no file holds, an arrival, a load made from forms or a version, keeps only its forms.
8. **An arrival's code depends on the node.** It is linked against the code table as the table stands when it arrives, to the latest unit holding a binding's value and to what the node lacked. Remade later, it may link elsewhere and get another md5. This is read from the code, not run.
9. **The handler.** `ern_rt` is the error handler of every process the runtime starts for a program, of each process kept for an adapted address, and of each checker. It already loads a toolchain unit from its `.erc` at the first call. Three kinds of process have the host's handler and still run a program's code: a delivery's process, which applies a monitor's wrap or an adapted address of an alarm (`counted_link/3`); a terminal's courier, which applies a subscriber's wrap; and any process that foreign code or OTP starts and hands a fun.
10. **Names.** `ern_code:is_free/1` calls a name free once no current or old code holds it, so a name let go would go to the next version or load (`unit_beside/2`, `placement/4`). Arrivals take their names from a count that only grows.
11. **Presence checks.** Twenty-three sites in the runtime, the nodes and the shell ask `erlang:function_exported/3` or `module_loaded/1` of a unit, and a unit let go answers as absent at each. At `linkable/1`, a peer's later spawn would be sent the definition again, and the node would make a second unit of it. At `forms/1`, a build's unit whose forms were not yet read gets `non_existing` from `code:which/1`, and the exchange tells the peer this node no longer holds it.
12. **A peer's spawn by hash.** `spawnable/1` reads the code table's rows alone, so it finds a unit that was let go and starts a process that calls `Unit:'$spawned'/2`. Today's handler finds no file for a program's unit, and the host's handler answers `undef`.
13. **Rows.** `ern_code:unloaded/1` drops a unit's rows and the mark that its bindings have their values. A unit that is to come back keeps both.
14. **No call time.** Short of tracing, the host keeps no time of a module's last call. A handler sees each reload and not each call.

## What this proposes

1. **The forms kept encoded**, decided. A unit no file holds keeps its forms as the encoded chunk of its compiled form, and they are decoded when a peer's request or an arrival's link reads them. That returns 76 to 84% of such a unit's memory, and touches only the code table's row and its readers. Its design is the next section.
2. **Then a measure.** What a node that piles up versions and arrivals still holds is measured again, and a let-go is weighed against it. This document's numbers are then written again for the encoded forms.

## The forms kept encoded

Measured by `decode.erl`, and the compile by `unit_costs.erl`.

**The row.** The code table's row of a unit's forms holds a binary in place of a term: `term_to_binary/2` of the unit's record, compressed, which is the `.erc`'s chunk. A unit made from a compiled module carries that module's chunk unchanged, and a unit the shell compiles carries its own, so the row takes the chunk's bytes. An arrival's compiled form carries no chunk, so its record is encoded as it loads. A build's unit is as today: its forms are read from its `.erc` at the first request and kept as a term, and the build bounds them.

**Who reads the row.**

| Reader | Today | Encoded |
|---|---|---|
| A peer's request (`ern_exchange`). An exchange that carries code makes two, for the reach and for the code frames, and each reads every unit of the reach once | the term copied out of the table | one decode a unit a request |
| An arrival that links a type to its form (`ern_arrival:type_form/2`) | the same | one decode a unit an arrival |
| A load that asks of each version of its module whether it was made from the same forms (`ern_code:placement/4`, the shell's `kept_or_fresh/5`) | the term copied out and compared | the bytes compared with the load's own chunk, and no decode |
| A fault's trace that names a frame of a shell's input (`ern_code:input_name/1`) | the term copied out and searched | the name in a row of its own, written at the load, and no decode |

`Code.hashes` reads the file at its path and never the row. A unit's foreign declarations have rows of their own today. Equal records encode to equal bytes: each of the build's 69 units, encoded again in another host, gave its file's chunk.

**What it costs.** The first five columns are microseconds, the median of 31. The last is the back end's compile of the whole unit from its forms, with its load, which is what a node pays for code that arrives.

| Unit | Read today | Decode | Encode | Same forms today | Same forms by bytes | Compile, ms |
|---|---|---|---|---|---|---|
| `hello`, a shell input's size | under 1 | 5 | 7 | under 1 | under 1 | |
| `word_frequency` | 4 | 176 | 154 | 8 | under 1 | 26 |
| `lease_broker` | 101 | 1,013 | 1,260 | 183 | under 1 | 127 |
| `markdown` | 414 | 7,132 | 7,286 | 685 | 1 | 1,439 |
| `http` | 646 | 11,193 | 11,309 | 1,182 | 1 | 2,270 |

- **Code that arrives** pays one encode beside its compile, 0.5 to 1% of it.
- **Code sent from a build's unit** pays nothing new.
- **Code sent from a unit no file holds** pays two decodes a unit, 0.35 ms to 22 ms. Where the whole unit travels that is 1 to 2.5% of the compile at the far end. Where one small definition of a large unit travels it is the unit's decode against the definition's compile, and the two may be alike. Each peer asks once for a reach.
- A decode takes 10 to 45 times today's read. Nine tenths of it is the host building the term: `http`'s record decodes from its bytes uncompressed in 10.7 ms. The exchange is one process a node, so a request waits behind another's decode.
- A build's unit pays more today, once: its first request reads its `.erc` and decodes the chunk as data alone, 24 ms for `http`.
- A load's test for the same forms falls from a millisecond to a microsecond a version, and a trace decodes nothing.

**Each definition encoded alone, not proposed.** A request would then decode what it reads and not the unit, 0.17 ms for `http`'s largest definition. The bytes are 1.7 to 2 times the chunk's, 223 KB against 117 for `http`, so it returns 73 to 81% of such a unit's memory in place of 76 to 84%. It needs an index by hash and by group, and a second layout beside the `.erc`'s. The chunk is the plain form and is proposed. This one answers the small definition of a large unit, if a program shows that case to cost.

## What this does not propose

- **A let-go now.** It needs the machinery in *What a let-go gives back* for 5 to 7%.
- **A reload from the forms.** It takes up to 2.2 s at the call, and gives an arrival no md5 (5, 8).
- **A request to OTP.** The log's *A Purge Needs Sight* drafted two: a count of funs per module kept by the emulator, and `check_process_code/3` counting funs again when asked. The reload works without either, and the gain asks for neither.
- **A token of the runtime's own in each fun.**
- **Freeing the host's own tables.** Module names, export and fun entries and atoms stay counted for the host's life whatever is purged, and bound a node's life as §11.2 states.

## What a later let-go would answer

- What a reload loads: the stripped binary, a fifth of the code and the same md5 by construction, or the forms, which cost nothing more but give no md5 for an arrival and take up to seconds.
- How every process that runs a program's code carries the handler: the three kinds in 9 among them, and foreign code's processes.
- When a unit is let go, given 3 and 14.
- The names in 10, the checks in 11 and the rows in 13.
