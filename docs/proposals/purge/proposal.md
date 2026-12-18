# Letting go of code no one uses

Status: not planned. The reading was made on 2026-11-29, and its first proposal, the forms kept encoded, was decided with the user and built that day. What could still be built was measured on 2026-12-02, and nothing more is built now, decided with the user that day. On 2026-12-18 the rest left the plan, not planned, until a program loads code while it runs (the log's *What a Purge Needs Leaves the Plan*).

All runs are on OTP 29, ERTS 17.1.2. The probes are in [`probes/`](probes/), and the directory's README says what each shows.

## The question

A node holds every unit it loads for its life (report §11.2). A unit is an Erlang module that Ernest loads from a binary, off the code path: a build's module (`ern@m`), a reload's version (`ern@m$2`), or the definitions a peer sent (`ern$7`). Can a node hold less of the code no one uses, and can it let go of a unit and still run it when it is called again?

The units that pile up are those no file holds:

- a reload's versions;
- a peer's definitions, the definitions of one exchange one unit;
- a load made from forms;
- the inputs of a shell's session that declared a function or built a function value, which stay once the session has detached (`ern_shell:kept_for_life/1`).

What a user meets today: a node that is reloaded or sent new code without end grows, and is restarted.

## What this proposes

| | Returns, of what a unit no file holds costs | Needs | |
|---|---|---|---|
| 1. The forms kept encoded | 70 to 80% | the code table's row and its readers | built |
| 2. The row holds each form once | 4 to 5% of what is left | nothing new | recommended |
| 3. Forms kept once by hash | 15 to 27% of what is left | a table of entries, and a count on each | not now |
| 4. A let-go | 23 to 29% of what is left | the handler in every process, names held, 23 checks changed, the rows kept, a purge | not recommended |

1. **The forms kept encoded**, built. A unit no file holds keeps each definition's forms encoded, and a definition is decoded when a peer's request or an arrival's link reads it. Its design is *The forms kept encoded*.
2. **The row holds each form once**, recommended. A definition's entry keeps its form with the lines alone, and a reader that wants the form strips it. It adds no mechanism, and a read is no slower (*What a version shares with the one before*). Where a definition has no form with lines, which its record allows, the entry keeps its form.
3. **Forms kept once by hash**, not now. Every path that lets a unit go must keep the count right, and a wrong count loses a form a peer asks for. No program has shown versions piling up.
4. **A let-go**, not recommended. A module no process runs is deleted and purged, and a handler loads it again at its next call. A process that foreign code starts cannot carry the handler (9), and the rest of the machinery is *What a let-go gives back*.

**None of 2 to 4 changes what a user meets.** A node that grows is restarted after 65 days with nothing more built and after about 135 with all of it (*How long a node lasts*). The forms kept encoded were the change in kind.

**What would change this** is a program that makes code without end, a server that loads modules it generates. A quarter returned does not help it either. It needs a way to give code back, which is another design, and no such program exists yet. The probes and the measures stay here for that day.

**Before it is decided**, two things are worth reading, since neither was measured:

- how many units a node that loads new code while it runs holds, and its code memory, over some weeks. No program does so today: ernest-httpd is restarted at each deploy, and no proposal has it take new code while it serves. So there is no such node to read yet;
- how many units one reload makes. A load makes a version of a module, its forms unchanged, where a module it uses was placed as a version (`ern_code:placement/4`, read from the code), so *How long a node lasts* counts units and not reloads.

## What this does not propose

- **An arrival named by its content**, the name made from its definitions' hashes and what it links to, so that the same content keeps its name and its md5. *When old content gets a new name* shows nothing to reuse a name for while the unit is held, and a let-go as this proposal has it brings a unit back under its own name, from its own binary.
- **A reload from the forms.** It takes up to 2.2 s at the call, and gives an arrival no md5 (5, 8).
- **A request to OTP.** The log's *A Purge Needs Sight* drafted two: a count of funs per module kept by the emulator, and `check_process_code/3` counting funs again when asked. The reload works without either, and the gain asks for neither.
- **A token of the runtime's own in each fun.**
- **Freeing the host's own tables.** Module names, export and fun entries and atoms stay counted for the host's life whatever is purged, and bound a node's life as §11.2 states.
- **Code shared between versions.** It needs a grain finer than the unit, each definition a module of the host's. That spends module names, the table that ends first: the code bench's module of 436 definitions would take 436 where it takes one.

## How long a node lasts

Arithmetic on the table of *What a let-go gives back*. No node was run so.

| Unit | A version costs, code and row | A version an hour adds, a day | 65,536 versions |
|---|---|---|---|
| `word_frequency` | 21,549 | 0.5 MB | 1.4 GB |
| `lease_broker` | 77,786 | 1.9 MB | 5.1 GB |
| `markdown` | 425,422 | 10.2 MB | 27.9 GB |
| `http` | 637,972 | 15.3 MB | 41.8 GB |

- A unit takes one module name, and the host has 65,536, less those it and the build hold. At a version an hour they last 7 years, and at one a minute 45 days.
- Module names end before atoms. The same content under a new name adds one atom, its name: 200 names added the 99 atoms beyond their own that 40 added (`residue.erl`). A version that names new functions adds theirs.
- So memory ends a node before a table of the host's does, unless its modules are small and its machine large.

What each thing that could still be built gives a node with 1 GB to spare, at a version of `http` an hour:

| Built | Returns of a version's cost | The node lasts |
|---|---|---|
| Nothing more | | 65 days |
| The row holds each form once | 4.6% | 68 days |
| Forms kept once by hash | 24 to 27% | 86 to 89 days |
| A let-go | 26% | 88 days |
| Forms kept once and a let-go | about 51% | about 135 days |

Each row is a node restarted every few months, and none is a node that runs for good.

## What a let-go gives back

Measured by `freed.erl` and `residue.erl`, in bytes. A unit's code, what its load takes, is the first two columns' sum.

| Unit | A purge returns | Stays for the host's life | Forms, as the code table keeps them | Forms as a term, kept until 2026-11-29 | Stripped binary |
|---|---|---|---|---|---|
| `word_frequency` | 8,008 | 5,854 | 7,687 | 59,080 | 3,022 |
| `lease_broker` | 31,648 | 13,476 | 32,662 | 297,400 | 9,196 |
| `markdown` | 152,456 | 78,824 | 194,142 | 1,738,712 | 44,569 |
| `http` | 233,288 | 134,439 | 270,245 | 2,748,576 | 68,668 |

- A purge returns 58 to 70% of a unit's code. The rest stays for each distinct module the host has loaded, as its atoms do. Two hundred loads and purges of one unit under its own name added 200 bytes in all, so letting go of the same unit again costs nothing more.
- For a unit no file holds, the code table keeps the forms with each definition's encoded, 0.55 to 0.85 times the code. It kept them as a decoded term, 4 to 7.5 times the code, and the encoding returned 70 to 80% of such a unit's memory.
- So such a unit now costs its code and its row, 22 KB for `word_frequency` and 638 KB for `http`. A let-go that keeps the stripped binary returns 23 to 29% of it: 5 KB, 22 KB, 108 KB and 165 KB for the four. It returned 5 to 7% while the forms were a term.
- Against that, a let-go needs the runtime's error handler in every process that runs a program's code (9), names held for units let go (10), the 23 presence checks changed (11) and the rows kept (13), and a purge costs over a microsecond for each process alive (3).

## What a version shares with the one before

Measured by `shared.erl` on 2026-12-02, over the committed histories of seven modules, each version built by today's compiler. A reload that changes one definition makes a unit that holds every other definition again, its code and its forms.

| History | Versions, pairs | Hashes held from the version before | Of those, the same bytes today | The same with lines counted from the definition's first | Forms once by hash returns | Entries once returns |
|---|---|---|---|---|---|---|
| `http` | 19, 17 | 92.4% | 38.3% | 99.4% | 23.8% | 26.7% |
| `json` | 14, 13 | 70.9% | 60.3% | 99.0% | 18.1% | 19.9% |
| `markdown` | 4, 3 | 65.0% | 33.5% | 98.8% | 16.5% | 17.8% |
| `lease_broker` | 7, 6 | 87.8% | 76.4% | 99.0% | 18.7% | 20.0% |
| `web_server` | 9, 7 | 86.5% | 45.6% | 95.6% | 15.2% | 14.6% |
| `file_sync` | 8, 7 | 87.3% | 62.7% | 90.9% | 18.6% | 18.2% |
| `snake` | 5, 4 | 84.2% | 66.3% | 98.0% | 17.4% | 18.6% |

A pair is two versions whose commits follow one another and both compile. The last two columns are of the code and the rows of every version that compiles, as a node that loaded each would hold them, each version's code measured in a host of its own.

- **Most hashes are held.** A commit keeps 65 to 92% of the definitions' hashes, and one commit of `json` kept 11%. A commit is many edits and a reload often one, so a reload keeps more.
- **The bytes differ by the lines alone.** Of the definitions held, 34 to 76% have the same entry in the row. Counted from the definition's first line, 91 to 99% do.
- **Forms kept once return 15 to 27%** of what these versions cost, about what a let-go returns, 23 to 29%, and not more. Two forms were measured: each form once by its hash with every version's lines beside it, and each entry once where the hash and the lines counted from the definition's first are the same.
- **The ceiling is 27 to 33%.** The entries are 69 to 77% of a row, and the fields kept as terms beside them, a definition's hash, group, kind and names, stay in every version. The row is 38 to 46% of code and row here, as in *What a let-go gives back*.
- **The row holds each form twice.** A definition's form is its form with the lines, stripped (`ern_canonical:stripped/1`), which held of every definition of the 66 versions. Kept with the lines alone, the entries return 3.6 to 4.9% of code and row, with no table and no count. `http`'s largest definition is decoded and stripped in 120 µs, against 180 decoded as kept (`shared:largest/1`).
- **The two add.** A let-go returns code and forms kept once return row, so both together return between two fifths and a half.
- **What forms kept once would need**: a table of entries by hash, a count on each for the units that are let go, a shell's input and a test's run today, and each row naming its entries. It needs no handler, no purge and no name held.

What limits the measure: 66 of the 177 committed versions compile today, the rest failing against today's library; the histories are short, and the first version of each shares nothing; and no history of reloads was at hand, only of commits.

## When old content gets a new name

Read from the code. A node gives no new name to content it holds:

- A module loaded again with the same forms, linked to the same units, makes no unit, and a change taken back finds the first unit (`placement/4`, `made_beside/3`).
- A peer is asked only for the definitions the node lacks by hash (`ern_exchange:reached/3`), so what it holds does not arrive again.
- A shell input that is let go gives its module's name to a later input (`ern_shell:given_input/1`).

Three cases are left:

- The same forms linked to other units make a version. Its code is other code, since it calls other units.
- A definition that a build's unit holds and does not export arrives once, into a unit that exports it (`linkable/1`).
- Two exchanges in flight whose reaches share a definition each bring it, since the node says what it lacks for each before the other's unit loads. Not run.

So a unit's content comes back only after the unit was let go, and nothing is let go today but a shell's input and a test's run.

## The forms kept encoded

Built on 2026-11-29. Measured by `decode.erl`, the compile by `unit_costs.erl`, and a spawn that crosses by `make bench-code`.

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

## What the probes show

What a let-go stands on. The points here and in *What the code shows* are numbered through, and the other sections cite them.

1. **A purged module comes back on its call** (`reload/`). Since ERTS 9.0, `erlang:check_process_code/3` ignores funs, so nothing tells whether a fun of a module is alive, and here that is not asked. After delete and purge, a fun of the module reaches `undefined_lambda/3`, and an external call `undefined_function/3`. A handler that loads the same binary and applies the fun gets its result. A binary with another md5 gives `badfun`. The same source compiled with `debug_info` has the same md5, and runs.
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
6. **A remake's md5** (`remade_md5.erl`, `remade_diff.erl`). Remade from its recorded forms by `ern_compile:from_compiled/7` under its own name, a unit keeps the build's md5 in 23 of the 24 programs, libraries and shell modules the probe remade, and that is chance. The probe could not remake the shell's main module. Two remakes in one host were always identical.

   - **Where `http` differs.** Its 615 functions have the same names in the same order. `FunT` differs only in each entry's digest, which is 27 bits of the module's md5. Three funs of two definitions, `$225` and `$238`, hold their captured variables in another order, and nothing else differs.
   - **Why.** The build names a local's Erlang variable after its source name and a count, `Placed_1573`, `IsDirectory_1576` (`ern_emitter:erlang_variable/2`). A compiled form records no local's name, so that a node that reads it makes no atom of one (`ern_canonical:recorded_source/1`, §11.1), and a remake names the same two by their count alone, `L_1573`, `L_1576`. The host holds a fun's captured variables in the order of their names, which the probe's `host/0` shows with OTP alone.
   - **What follows.** A remake has the build's md5 only where no fun captures locals whose names sort against their counts. A unit made from forms twice is named by count both times, so this touches only a build's unit against its remake.
   - **The standard library.** A unit keeps its md5 in 3 of 27: the build emits a standard module's foreign calls through `ern_boundary:shim_raised/6` (`#unit{standard = true}`), and a remake does not set that mark. No load remakes a standard module: both callers of `from_compiled/7` leave the mark unset, but no module may take a standard namespace (§4.2), `Code.load` admits only a file this build wrote against the standard library the node holds (`ern_code_load:found/2`), and the node holds that library's modules as they are. This is read from the code.

## What the code shows

7. **No unit's binary is kept.** A build's unit has its `.erc` on disk, which a later build may overwrite; the md5 in the unit's row tells. A unit no file holds, an arrival, a load made from forms or a version, keeps only its forms, encoded.
8. **An arrival's code depends on the node.** It is linked against the code table as the table stands when it arrives, to the latest unit holding a binding's value and to what the node lacked. Remade later, it may link elsewhere and get another md5. This is read from the code, not run.
9. **The handler.** `ern_rt` is the error handler of every process the runtime starts for a program, of each process kept for an adapted address, and of each checker. It already loads a toolchain unit from its `.erc` at the first call. Three kinds of process have the host's handler and still run a program's code: a delivery's process, which applies a monitor's wrap or an adapted address of an alarm (`counted_link/3`); a terminal's courier, which applies a subscriber's wrap; and any process that foreign code or OTP starts and hands a fun.
10. **Names.** `ern_code:is_free/1` calls a name free once no current or old code holds it, so a name let go would go to the next version or load (`fresh_unit/1`, `made_beside/3`, `placement/4`). Arrivals take their names from a count that only grows.
11. **Presence checks.** Twenty-three sites in the runtime, the nodes and the shell ask `erlang:function_exported/3` or `module_loaded/1` of a unit, and a unit let go answers as absent at each. At `linkable/1`, a peer's later spawn would be sent the definition again, and the node would make a second unit of it. At `recorded/2`, a build's unit whose forms were not yet read gets `non_existing` from `code:which/1`, and the exchange tells the peer this node no longer holds it.
12. **A peer's spawn by hash.** `spawnable/1` reads the code table's rows alone, so it finds a unit that was let go and starts a process that calls `Unit:'$spawned'/2`. Today's handler finds no file for a program's unit, and the host's handler answers `undef`.
13. **Rows.** `ern_code:unloaded/1` drops a unit's rows and the mark that its bindings have their values. A unit that is to come back keeps both.
14. **No call time.** Short of tracing, the host keeps no time of a module's last call. A handler sees each reload and not each call.

## What a later let-go would answer

- Whether forms kept once come first: *What a version shares with the one before* measured them at about a let-go's return, for a table and a count.
- What a reload loads: the stripped binary, a fifth of the code and the same md5 by construction, or the forms, which cost nothing more but give no md5 for an arrival and take up to seconds.
- How every process that runs a program's code carries the handler: the three kinds in 9 among them, and foreign code's processes.
- When a unit is let go, given 3 and 14.
- The names in 10, the checks in 11 and the rows in 13.
