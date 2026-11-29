# Letting go of code no one uses

Status: the reading and what it proposes, 2026-11-29. Its first proposal, the forms kept encoded, each definition alone, was decided with the user and built that day, and the numbers here are written for it. A let-go waits, decided with the user that day, and nothing of it is built. The plan's MVP 4.5, item 2.

## The question

A node holds every unit it loads for its life (report §11.2). A unit is an Erlang module that Ernest loads from a binary, off the code path: a build's module (`ern@m`), a reload's version (`ern@m$2`), or the definitions a peer sent (`ern$7`). Can a node let go of a unit and still run it when it is called again?

Since ERTS 9.0, `erlang:check_process_code/3` ignores funs, so nothing tells whether a fun of a module is alive. Here that is not asked. A module that no process runs is deleted and purged. A fun of it, called later, reaches the process's `undefined_lambda/3`, and an external call reaches `undefined_function/3`. A handler there loads the module again, and the call goes on.

All runs are on OTP 29, ERTS 17.1.2. The probes are in [`probes/`](probes/).

## What a let-go gives back

Measured by `freed.erl` and `residue.erl`, in bytes. A unit's code, what its load takes, is the first two columns' sum.

| Unit | A purge returns | Stays for the host's life | Forms, as the code table keeps them | Forms as a term, kept until 2026-11-29 | Stripped binary |
|---|---|---|---|---|---|
| `word_frequency` | 8,008 | 5,854 | 7,687 | 59,080 | 3,022 |
| `lease_broker` | 31,648 | 13,476 | 32,662 | 297,400 | 9,196 |
| `markdown` | 152,456 | 78,824 | 194,142 | 1,738,712 | 44,569 |
| `http` | 233,288 | 134,439 | 270,245 | 2,748,576 | 68,668 |

- A purge returns 58 to 70% of a unit's code. The rest stays for each distinct module the host has loaded, as its atoms do. Two hundred loads and purges of one unit under its own name added 200 bytes in all, so letting go of the same unit again costs nothing more.
- The units that pile up on a node are those no file holds: a reload's versions, a peer's definitions and a load made from forms. For each, the code table keeps the forms with each definition's encoded, 0.55 to 0.85 times the code. It kept them as a decoded term, 4 to 7.5 times the code, and the encoding returned 70 to 80% of such a unit's memory.
- So such a unit now costs its code and its row, 22 KB for `word_frequency` and 638 KB for `http`. A let-go that keeps the stripped binary returns 23 to 29% of it: 5 KB, 22 KB, 108 KB and 165 KB for the four. It returned 5 to 7% while the forms were a term.
- Against that, a let-go needs the runtime's error handler in every process that runs a program's code (9), names held for units let go (10), the 23 presence checks changed (11) and the rows kept (13), and a purge costs over a microsecond for each process alive (3). Whether 23 to 29% is worth that is not decided.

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
   | the same forms as a term, as the code table's ETS row held them until 2026-11-29 | 9,418,096 |

5. **A reload's time** (`unit_costs.erl`). A load of the stripped binary at the first call takes 0.3 to 6.6 ms, median 0.9. A remake from the forms by the back end, with its load, takes 8 ms to 2.2 s; the largest library, `http`, takes 2.2 s.
6. **A remake's md5** (`remade_md5.erl`). Remade from its recorded forms by `ern_compile:from_compiled/5` under its own name, a unit keeps the build's md5 in 23 of the 24 programs, libraries and shell modules the probe remade. `http` differs in `Code` and `FunT`, for a reason not found, and the probe could not remake the shell's main module. In the standard library a unit keeps its md5 in 3 of 27: the build emits a standard module's foreign calls through `ern_boundary:shim_raised/6` (`#unit{standard = true}`), and a remake does not set that mark. Two remakes in one host were always identical.

## What the code shows

7. **No unit's binary is kept.** A build's unit has its `.erc` on disk, which a later build may overwrite; the md5 in the unit's row tells. A unit no file holds, an arrival, a load made from forms or a version, keeps only its forms, encoded.
8. **An arrival's code depends on the node.** It is linked against the code table as the table stands when it arrives, to the latest unit holding a binding's value and to what the node lacked. Remade later, it may link elsewhere and get another md5. This is read from the code, not run.
9. **The handler.** `ern_rt` is the error handler of every process the runtime starts for a program, of each process kept for an adapted address, and of each checker. It already loads a toolchain unit from its `.erc` at the first call. Three kinds of process have the host's handler and still run a program's code: a delivery's process, which applies a monitor's wrap or an adapted address of an alarm (`counted_link/3`); a terminal's courier, which applies a subscriber's wrap; and any process that foreign code or OTP starts and hands a fun.
10. **Names.** `ern_code:is_free/1` calls a name free once no current or old code holds it, so a name let go would go to the next version or load (`fresh_unit/1`, `made_beside/3`, `placement/4`). Arrivals take their names from a count that only grows.
11. **Presence checks.** Twenty-three sites in the runtime, the nodes and the shell ask `erlang:function_exported/3` or `module_loaded/1` of a unit, and a unit let go answers as absent at each. At `linkable/1`, a peer's later spawn would be sent the definition again, and the node would make a second unit of it. At `recorded/2`, a build's unit whose forms were not yet read gets `non_existing` from `code:which/1`, and the exchange tells the peer this node no longer holds it.
12. **A peer's spawn by hash.** `spawnable/1` reads the code table's rows alone, so it finds a unit that was let go and starts a process that calls `Unit:'$spawned'/2`. Today's handler finds no file for a program's unit, and the host's handler answers `undef`.
13. **Rows.** `ern_code:unloaded/1` drops a unit's rows and the mark that its bindings have their values. A unit that is to come back keeps both.
14. **No call time.** Short of tracing, the host keeps no time of a module's last call. A handler sees each reload and not each call.

## What this proposes

1. **The forms kept encoded**, built. A unit no file holds keeps each definition's forms encoded, and a definition is decoded when a peer's request or an arrival's link reads it. That returned 70 to 80% of such a unit's memory, and touched only the code table's row and its readers. Its design is the next section.
2. **A let-go**, which waits. With the forms encoded it returns 23 to 29% of what a unit no file holds costs, against the machinery in *What a let-go gives back*.

## The forms kept encoded

Measured by `decode.erl`, the compile by `unit_costs.erl`, and a spawn that crosses by `make bench-code`.

**The row.** For a unit no file holds, the code table's row of its forms keeps the unit's record with each definition's form and its form with the source's lines as one binary: `term_to_binary/2` of the pair, compressed. A definition's hash, group, kind and names stay terms beside it, and so do the unit's foreign declarations and its bindings' order. A build's unit is unchanged: its forms are read from its `.erc` at the first request and kept as a term, and the build bounds them.

**Who reads the row.**

| Reader | Before | Each definition encoded |
|---|---|---|
| A peer's request (`ern_exchange`). An exchange that carries code makes two, for the reach and for the code frames | the whole term copied out of the table | the definitions it names found by their hashes and decoded, and no other |
| An arrival that links a type to its form (`ern_arrival:type_form/2`) | the same | that type's definition decoded |
| A load that asks of each version of its module whether it was made from the same forms (`ern_code:placement/4`, the shell's `kept_or_fresh/5`) | the term copied out and compared | the load's record encoded so once and compared with each row, and no decode |
| A fault's trace that names a frame of a shell's input (`ern_code:input_name/1`) | the term copied out and searched | the name read beside the binaries, and no decode |

`Code.hashes` reads the file at its path and never the row. A record encodes to the same bytes each time: each of the build's 69, encoded again in another host, gave its file's chunk.

**What it costs.**

| Unit | Row as a term, bytes | Row encoded, bytes | Encoding it, µs | Its largest definition decoded, µs | Compile, ms |
|---|---|---|---|---|---|
| `hello`, a shell input's size | 1,328 | 513 | 5 | 4 | |
| `word_frequency` | 58,464 | 7,687 | 273 | 36 | 26 |
| `lease_broker` | 295,184 | 32,662 | 1,989 | 85 | 127 |
| `markdown` | 1,738,656 | 194,142 | 8,972 | 150 | 1,439 |
| `http` | 2,748,520 | 270,245 | 13,155 | 188 | 2,270 |

The times are medians of 31. The compile is the back end's of the whole unit from its forms, with its load.

- The row falls to between an eighth and a tenth, which returns 70 to 80% of such a unit's memory.
- **Code sent from a unit no file holds** pays a decode for each definition it reads, under 0.2 ms each. In the code bench a reach of 5 from a module of 436 definitions held as a version takes its sender 0.50 ms to answer the request and 0.35 ms to make the frames, against 0.42 and 0.57 from the build's unit, in a spawn of 6 to 10 ms.
- **Code that arrives** is encoded as it loads, 0.6 to 2% of its compile.
- **Code sent from a build's unit** pays nothing new.
- A load encodes its record once for the test, beside a read of its chunk that takes 24 ms for `http` today.

**The whole chunk, not built.** The `.erc`'s chunk kept as it is takes 0.4 times these bytes, returns 76 to 84%, and is the simplest row. A request then decodes the whole unit, twice an exchange: 1.0 to 1.6 ms for `lease_broker`, 11 ms for `http`, 6 to 8 ms for the bench's module of 436 definitions, nine tenths of it the host building the term. A reload makes such a unit, and each peer's first spawn of the new code is served from it. That spawn, 3 to 8 ms today, would take up to twice as long from a program of `lease_broker`'s size and three times from the bench's large module.

## What this does not propose

- **A reload from the forms.** It takes up to 2.2 s at the call, and gives an arrival no md5 (5, 8).
- **A request to OTP.** The log's *A Purge Needs Sight* drafted two: a count of funs per module kept by the emulator, and `check_process_code/3` counting funs again when asked. The reload works without either, and the gain asks for neither.
- **A token of the runtime's own in each fun.**
- **Freeing the host's own tables.** Module names, export and fun entries and atoms stay counted for the host's life whatever is purged, and bound a node's life as §11.2 states.

## What a later let-go would answer

- What a reload loads: the stripped binary, a fifth of the code and the same md5 by construction, or the forms, which cost nothing more but give no md5 for an arrival and take up to seconds.
- How every process that runs a program's code carries the handler: the three kinds in 9 among them, and foreign code's processes.
- When a unit is let go, given 3 and 14.
- The names in 10, the checks in 11 and the rows in 13.
