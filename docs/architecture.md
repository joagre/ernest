# Ernest Toolchain: Architecture Notes

How the toolchain's code is arranged: its stages, its modules and what each does, the runtime, and the kinds of tests. The code wins any conflict with this document. The language is the report's; the layout of the repository and the commands are [`development.md`](development.md)'s; the reasons are the [decisions log](log/README.md)'s; the roadmap is the [plan](plan.md)'s. The Erlang follows [`code_style.md`](code_style.md). How a function does its work is its own comment's; this document says where the function is.

## The pipeline

One Ernest module goes through these stages, each row's modules under `src/toolchain/`, the runtime's under `src/runtime/` and `shared`'s under `src/shared/`:

| Stage | Modules | In | Out |
|---|---|---|---|
| lexer | `ern_lexer` | source text | tokens |
| parser | `ern_parser`; `ern_ast`, a node's span and the walks later stages share | tokens | AST, records of `ern_ast.hrl` |
| resolution | `ern_resolve`, §4.2's `use`s and climb, a pass of its own once a module is parsed: each `use`'s target is looked up without the `use`s, and a qualified name's first segment among the `use`s' last segments before the climb. It asks a function of the build's whether a namespace below the root holds a module, and asks of the root only for the help of a name a nearer module or a `use` hid (§11.5). Every later stage reads each name whole, and a `use` is gone but for its node, by which the checker refuses it and the code a diagnostic writes takes its forms | AST | AST with each `use`'s target's namespace in its node, each qualified name's namespace and the namespace as written beside it; what the `.erc` records (§11.1), each `use`'s target and each qualifier no `use` routes with the namespace it resolved to; and the names written longer than their shortest form |
| formatter | `ern_format` and its printer `ern_pretty` (§11.6) | source, tokens with comments, AST | the text laid out |
| checker | `ern_typecheck`, with `ern_types`, `ern_prelude` (§9), `ern_exhaust` (§5.9), `ern_bound` (§3.11), `ern_scope` (§5.4), `ern_bitspec` (§5.11), `ern_interface`, the interface chunk, `ern_canonical`, the canonical forms and their chunk (Appendix H), and `ern_error_code`, the error codes a diagnostic names (§11.5, Appendix I) | AST, dependency interfaces | typed AST, interface, environment; the canonical forms and their hashes |
| emitter | `ern_compile`, a checked module's compile; `ern_emitter`, the back end, which makes a unit from canonical forms; `ern_docs`, the `Docs` chunk; `ern_descriptor` (§8.4), the shell's descriptors | typed AST and environment; for the back end, a `#unit{}` | Erlang forms, then BEAM with the `ErnI`, `Docs` and `ErnC` chunks |
| runtime | `ern_rt`, the processes and the runner; `ern_boundary` (§8.4); `ern_show` (E.1); the system modules `ern_streams`, `ern_stdin`, `ern_fs`, `ern_tty`, `ern_tcp`, `ern_os` and `ern_clock`; `ern_tls_transport`, the transport `ern_tcp` gives the host's `ssl`; `ern_peer` (§8.7); `ern_code`, the code table (§8.7); the standard library's shims; `ern_tty_signal`; `ern_exec`, the one helper in C | | what compiled code calls |
| diagnostics | `ern_diagnostic`, in `shared`, beneath every stage | a `#diagnostic{}`, the source | the text of §11.5 |
| chunks | `ern_chunk`, in `shared`, which reads a compiled module's chunk as data alone (§11.1) | a chunk's bytes | the term, or `error` |
| namespaces | `ern_namespace`, in `shared`, the one mapping between a path's components and a namespace's segments (§4.2, §11.1) | a component or a segment | the other |
| literals | `ern_literal`, in `shared`, a value as Ernest writes its literal, which `ern_show`, `Float.toString` and the parser's helps write through (§2.5, E.9) | a float, a string or a character | its literal |
| tree | `ern_tree`, in `shared`, the toolchain's tree, the builds of its own under it and its own Erlang (§11.1, §11.2) | a build's path | its directory |
| job's lines | `ern_job_line`, in `shared`, a line of the toolchain's own on the job's standard error, its device and whether it begins with its time (§11.2, §12.5) | a line | the line on the job's standard error |
| builder | the build's modules below | sources, compiled modules, manifests | `.erc` files, pages, load paths |
| cli | the command line's modules below | command lines | `ern`'s jobs |

The applications call one another in one order, `shared`, `lexer`, `parser`, `formatter`, `checker`, `emitter`, `runtime`, `builder`, `nodes`, `shell` and `cli`, each calling only those before it, which `test/ern_xref_tests.erl` holds (*Calls*).

`ern_json`, `ern_uri` and `ern_regex` stand beside the stages, the shims of `libs/json`, `libs/uri` and `libs/regex`, each beside its library's Ernest (*The libraries' primitives*).

The modules of `builder`, under `src/toolchain/builder/`:

| Module | Job |
|---|---|
| `ern_build` | the build every job reaches (§11.1) |
| `ern_job` | what §11 says of every job: a refusal's words, a path made absolute, the files a job reads and writes, the job's escape, the shown path and a shell's access to its source root |
| `ern_package` | a job's root package read, its manifest's faults and its named packages (§11.9) |
| `ern_conf` | a JSON file of the toolchain's own read the one way, `ernest.conf` and `package.conf` (§12.5, §11.9) |
| `ern_page` | §11.4's renderer, the pages of `ern doc` and the shell's `:doc` |
| `ern_release` | the version text, `-dev` marking a build that is no release |

The modules of `cli`, under `src/toolchain/cli/`:

| Module | Job |
|---|---|
| `ern_cli` | the command, its jobs and the runner's start (*The tools*) |
| `ern_examples` | a module's doc examples as the cases of `ern test` (§11.2) |
| `ern_out` | a job's standard output and standard error (§11) |
| `ern_signals` | the handler of termination and hangup (§8.6, §11.2) |
| `getopt` | the vendored option parser, each job's options a spec of its own |

The shell's host half is `ern_shell`, the shell's front end, beside its Ernest in `src/shell/` (§11.2, *The shell*). `ern unpack`'s is `ern_unpack`, and `ern install`'s and `ern uninstall`'s is `ern_installation`, each beside its Ernest there (§11.9, *The unpacking*). A node's modules stand under `src/nodes/`:

| Module | Job |
|---|---|
| `ern_node` | a node's configuration directory, made, checked and read (§8.3, §11.3, Appendix C) |
| `ern_carrier`, `ern_tls_dist`, `ern_epmd`, `ern_gateway` | a node's carrier, its distribution module, its port mapper and its gateway (*A node*) |
| `ern_exchange`, `ern_arrival` | the exchange and the unit an exchange makes (*The exchange and arrivals*) |
| `ern_code_load` | `Code.load` (E.28, *The code table*) |

### The launcher

`bin/ern` finds its tree and refuses a working directory whose name is not UTF-8. It starts the host with `-noinput` and with the toolchain's Erlang under `build/` on its code path, and its header comment says what else it sets and why.

No compiled Ernest module is on that path. A unit of the standard library, of the shell's build or of the shell's four libraries is loaded from its `.erc` at its first call (*The code table*). A node's start loads the shell's units whole (§8.7).

The launcher calls `ern_signals:install/0` and then `ern_cli:start/0`. [`design/install.md`](design/install.md) lays out the installed tree.

`ern_cli:start/0` installs `ern_signals` again, for a caller that is no launcher, and runs `ern_cli:ern/2`, whose status the host ends with (§11.8).

Every job writes its text through `ern_out`, and so do the shell's screen and the host's default log handler. `ern_out` writes through ports on descriptors 1 and 2 in place of the host's `user`, which stops the host's own processes at a write it cannot make (§11). It writes each request in the encoding the request names, text as UTF-8 and bytes as they are, so it refuses a run's setting for bytes (`ern_rt:bytes_out/0`).

`ern_out` reads whether each stream is a terminal as the job starts, which `ern_tty:is_terminal/1` asks `user`, since a terminal that has hung up no longer answers it (§11.8). A stream it can no longer write ends a run in progress through `ern_rt:stream_gone/1`, and otherwise ends the job at once (§12.1).

`ern_signals` takes `SIGTERM` and `SIGHUP` from OTP's default handler. During a run it ends the run through `ern_rt:signal/1` (§8.6); on a node hangup asks `ern_carrier:reload/0` (§12.5); otherwise it ends `ern` at once, `die/2` sending the signal again (§11.2).

The Makefile's `ERLC_FLAGS` pass `VERSION` to `erlc` as a macro, with `DEVELOPMENT` beside it, by which `ern_release:version_text/0` carries `-dev`. The release archive recompiles `ern_release` without it (`tools/install.sh`). `ern_carrier:cookie/2` reads the mark: a development build's floor is the digest of its own code (§12.5).

The Emacs mode calls the toolchain only as `ern format -` ([`design/emacs_mode.md`](design/emacs_mode.md)).

## Tokens and AST

`ern_lexer:tokenize/1` returns `{ok, [Token]}` or `{error, #diagnostic{}}`. A token is `{Category, Position, Value}` for a literal, an `ident`, a `typename`, a `doc` block or a `module_doc` block, and `{Symbol, Position}` for the rest. The value of a doc block of either kind is its lines, each with its line and column. `Position` is `{Line, Column, End, PreviousEnd}`. An `interpolation` holds its text runs and each hole's tokens at their own columns, which the parser reads as it reads a name outside a string (§2.5). `tokenize/2` with `comments` adds each comment as a token, for the formatter, one among a doc block's lines after the block.

`ern_parser:parse/1` takes tokens; `parse_string/1`, `parse_expr/1`, `parse_type/1` and the shell's `parse_statement/1` are conveniences. The diagnostic of an unfinished input carries `expected`, which completion reads, and `within`, which `Shift-Tab` reads (§11.2).

Expressions are parsed by one precedence-climbing loop, patterns by a second, and declarations by recursive descent. Nothing backtracks: the lookaheads are those Appendix A's last paragraph names.

Every node is a record of `src/toolchain/parser/include/ern_ast.hrl`, one per production of Appendix A, `span` first, which `ern_ast:span/1` reads. Expressions and patterns end in a `type` field the checker fills, and declarations carry `doc` and `export`.

- A name, `#e_var{}`, carries its `referent`, what §4.2's lookup resolved, which the canonical form reads (Appendix H).
- A `fn` declaration's requirement is a list of `#member{}` (§4.9). A member's name stands in no expression, so `a.compare` in a body parses as a selection, which the checker refuses, and an operator after `.` is the parser's refusal (§4.5).
- The parser rewrites three times:
  - parentheses make no node;
  - `x |> f(a)` is a call with its `pipe` flag set (§5.7);
  - a pun, `=seen`, is `seen = seen`, the field spanning the pun from its `=` and the name standing at its identifier (§5.6, §5.10).
- A clause's `or` alternatives are one `#p_or{}` (§5.9).
- `check_docs_attached` refuses a doc block where §2.2 attaches none, and every `//!` block but the module's, which is `#module_doc{}`, first in the list. `parse_string/2` with `no_module_doc` reads a text with no page, an input at the prompt or a doc example, and refuses that one too.

## The type checker

`ern_typecheck:check/3` takes a namespace, the declarations and the `#interface{}` records of the modules referred to. It returns `{ok, Typed, Interface, Env}` or `{error, [#diagnostic{}]}`. The shell calls `check/5`, with its session's scope and the prelude's environment it holds. In the module, `infer/2` gives an expression its type and `check_expr/5` checks one against an expected type, which gives a diagnostic §11.5's labels.

Types are the terms of `src/toolchain/checker/include/ern_types.hrl`. Each type variable has a `#type_variable{}`, with its level and its restrictions (§3.9), in the `#type_state{}`. `ern_types` owns that state: unification, generalization, instantiation, and the printer that diagnostics and `ern doc` share.

`ern_prelude` holds §9 as tables, each entry documented. `ern_typecheck:prelude_env/0` builds the starting environment from them and from `ern_prelude:stdlib_interfaces/0`, which reads the library's files once and holds their interfaces; `held_prelude_env/0` holds the environment, built once, which every check of a module starts from. `ern_prelude:docs/0` gives `ern_page` the prelude's page.

A module is checked in this order:

1. `declare_types`, and with it:
   - the aliases, each refused cycle and unnamed parameter first (`alias_errors/1`) and each body then after the aliases it names (`declare_aliases/2`, §3.12);
   - the types and their constructors (§3.5);
   - `mark_abstract`, which marks each type's `abstract` and `derives`;
   - `derived_equality`, which refuses a `derives equality` that can give no module equality (§4.4);
   - `check_recursive_groups` (§3.9).
2. `check_values`: the value declarations in dependency groups (§4.2), each checked by `check_group` when `run_group` reaches it or `demand` asks for it (§4.8), and `let_cycles` after each (§8.5).
3. `post_checks`, per definition, which the module's header comment lists; then `ern_bound:check/2` reads each top-level definition for a spawn on a peer (§3.11) and a `Code.running` (E.28).
4. `check_abstract` and `check_exports` (§4.2, §4.4).
5. `interface_of`: the exported types, aliases and values, and the private types they name (`private_types/4`, §4.2, §11.1). The interface holds too the names of the private aliases and types it does not carry, and of every private type's constructors. By these a dependent refuses such a name as private (`private_names/3`, §11.5).

An alias is expanded where a type is written. `annotation_type/3` reads its name through the environment's `aliases`, each an `#alias_info{}` whose body is an internal type, and gives the expansion. Nothing after the checker sees an alias (§3.12). `expanded/2` gives a written type with its aliases expanded, for `ern_docs`.

A requirement (§4.9) is held in these places:

- on a declaration's `#scheme{}`, which `ern_types:format_scheme/2` prints and `ern_types:instance/2` instantiates;
- in the environment's `requirement`, the members in force;
- in a use's `supplies` or an operator's `member`, a `#pending_member{}` until the definition ends, when `supplied/2` replaces each with a supply of `ern_types.hrl` (`docs/code_glossary.md`'s *Supply*).

`lacks_equality/2` reads a type for §3.10's equality, and stops at two kinds of abstract type of another module:

- one whose record derives nothing. A refusal at it names the type in the diagnostic's `unequal`, where its declaration may end in `derives equality`. The build and the shell turn that into the help (`ern_build:equality_hinted/2`, §11.5).
- one that derives, and whose own fields, its parameters read as types with equality, hold a type without equality. A refusal names it without its fields (`equality_leaf/2`, `own_fields_lack/3`, §11.5).

`derived_members/3` makes each `derives compare` an `fn T.compare` declaration before the values are checked, each field compared by a call of the prelude's `compare`, which at the field's type is that type's (`derived_compare/6`, §3.5). `filled/7` reads `Ops(..Set)` as a construction, and `updated_through_paths/7` a path in a record update as bindings and constructions (§5.6).

A hole's type is checked as an operator's operand is, at once or when the definition ends. `supplied/2` then makes the interpolation its `<>` chain, each hole through its type's `toString`. `to_string/1` names that `toString` by its qualified name, with no module given (§2.5, Appendix H).

A block's local `fn`s (§5.4), an initializer (§4.6, `is_value_form/1`) and the members a prelude type's module declares with the type's name, `fn Int.compare` in `int.ern` (`member_of_type/2`, §4.8), are checked in the same module.

The environment is opaque outside the module. The compiler and the shell read it through functions of its own: `type_state/1`, `resolve_type/2`, `lookup_type/2`, `lookup_constructor/4`, `node_type/1`, `foreign_implementation/1`, `declared_scheme/3`, `fields/2` and `let_order/1` (§8.5) among them. `with_interfaces/2` adds interfaces to it, each name's back-end facts replaced whole (`add_interface/2`), and keeps a shim only in the standard library's interfaces, or in every interface while the library's own source root builds (`honored/3`, §11.1).

## The compiler

The build's path is typed tree, form, unit. `ern_compile:compile/5` takes the checker's typed tree and environment, has `ern_canonical:module/5` write the forms, and gives `ern_emitter:unit/1` a `#unit{}` (`src/toolchain/emitter/include/ern_unit.hrl`).

A `#unit{}` holds the module's `#definition{}`s with their sourced forms, what the build adds that is no definition's, and the link, `#link{}`, which `ern_compile:link/5` reads from the environment's interfaces. The emitter reads nothing else, so that a unit a node makes from forms that arrived goes through the same back end (`units_from_forms_alone_test_`).

The `ErnI` and `Docs` chunks are the build's and no unit's. `ern_compile:interface/5` makes the interface that the `ErnI` chunk holds and that the build gives a dependent once the module is checked. It is the checker's interface, with the forms' hashes, reaches and positions, and with the values of the module's exported ground bindings. `ern_emitter:ground_terms/2` gives those values over a link of the types the bindings name (§11.1).

Three makers give the emitter a `#unit{}`:

- the build, `ern_compile:compile/5`;
- the shell's load and `Code.load`, from what a `.erc` records, `ern_compile:from_compiled/7`;
- a node's arrival, `ern_arrival`, linked through the code table.

All three compile through `ern_compile:compiled/2`.

`ern_emitter:unit/1` builds Erlang forms with `erl_syntax` in one traversal of each form, threading `#emit_context{}`. `prepared/2` first marks the references within a group and each lambda's and local fn's position (Appendix H). A value's representation is §12.2's ABI.

A unit's functions are named by position (§11.1), as `ern_emitter`'s header comment gives them:

- `'$N'` for the function at position N (`function_name/1`);
- `'$N.P'` for a lifted local fn;
- `'$N.P.entry'` for an entry;
- `'$N.init'` for a binding's initializer;
- `'$N.fallthroughK'` for the clauses a `match` guard falls through to, and `'$N.P.fallthroughK'` where the match stands in a lambda or a local fn;
- `'$type_K'` for a descriptor.

An arrival's `'$lacked_K'` for a lacked function is `ern_arrival`'s. The functions the runtime calls keep their names: `'$init'/0`, `'$deps'/0`, `'$tests'/0`, `'$spawned'/2` and `'$code'/0`. The `position` of a function's `#back_end{}` in the interface says where a dependent calls it.

A caller from Erlang finds a function by its qualified name through `ern_code:function/2`: `ern_cli` for the entry point and the shell's program, `ern_shell` for an input's entry, `ern_page`, and the tests through `ern_named`.

A fault's trace (`ern_rt:trace/1`) names each frame of a unit's code as a spawn site is named, through `ern_code:function_text/2`. That function reads the unit's `'$code'/0`, which holds the namespace the unit's sites name its declarations under. It also reads the name the recorded forms give an input's expression. A frame of a binding's initializer, `'$N.init'`, is named by the binding. The frames beneath the program's outermost, `'$init'/0`'s among them, are left out (E.21).

A function value has no line, so `ern_code:value_text/1` names it the same way without one, for the cause of an argument foreign code gives it (§8.4). The boundary's wrapper around a function foreign code gave names no definition, and that cause names the function it wraps as the host does.

### What the emitter writes

Each construct's function says how it is written:

- A local `fn` is lifted to `'$N.P'` (§5.4).
- `let p <- e` is a `case` (§5.5).
- A selected field (§3.5, §8.4).
- A clause's alternatives, `alternatives/3` (§5.9).
- A `match` with a guard that is no Erlang guard, `general_clauses/4` and `fallthrough/4` (§5.9). The clauses after such a guard are a function of the unit, given what they read, and the guard falls through to it by a tail call.
- A top-level `let` is a getter over `persistent_term` that its initializer fills (§8.5, §11.1). The initializer is an exported function of its own, `initializer_function/2`. `'$init'/0` calls it by the unit's name, in dependency order, a call the host's type pass does not follow (`init_function/2`).
- A top-level `let` whose initializer is a ground term, `ground/2`, is read as its value, `term_form/1`, in its module and in a dependent (§11.1). A dependent has the value through the `term` of the binding's `#back_end{}` in the interface and a `#linked{}`'s `term`. `'$init'/0` gives the binding its value before any initializer runs.
- A spawn on a peer, `spawned/2`, its captures, `captures/1`, and a service's hash, `service_hash/1` (§8.7, §12.6).
- A spawn's site, `site_name/2`, is written by `ern_namespace:site_text/2` as a frame of a trace is (§6.9, E.21).
- A caller-sited declaration, `Process.run` or `Process.runEach`, which `caller_sited/1` names (E.21). Its body reads a last parameter in place of its private `callerSite`, and its arity is one more, in the interface too (`site_arity/1`). Every call passes its own site, `caller_site/3`, and so does every value of the declaration, `caller_sited_value/3`.
- A fault the code meets, `raised/2`, is a call of `ern_rt:fault/1` in a `try` with an empty `after` (§7.3).
- A requirement's members, `supply_form/2` and `enclosing_members/3` (§4.9).
- A call of a foreign function of the standard library's, `shim_call/4`, is a call of the host's function its declaration names (§11.1, §12.3). A dependent has that function from the `shim` of the declaration's `#back_end{}` in the interface and a `#linked{}`'s `shim`. The call stands inside the `try` that names the foreign function, but for a host function `raiseless/0` lists. A private foreign function that the library's unit calls in no other way has no function of its own (`foreign_kept/4`).
- `compare` at a prelude type, `host_compare/4` (§11.1).
- A `Float` operation, `float_operation/4`, is the host's own operation with no `try`, whose fault the runtime reads, and a float segment's variable is `variable_form/1` (§3.1, §7.4).
- A type's descriptor, `describe/4`, a function type's maker, `built_descriptor/1`, and the printing of a check's cause, `printed/2` (§12.3, §11.5).
- Whether the unit builds a function value, `function_value/2` (§11.2).

`'$code'/0` lists what the unit holds, which the code table reads. `compile/5` alone writes it, so the golden files and `--emit-erl` have none. `ern_emitter:source/1` is `--emit-erl`, each function under a comment that names it.

A unit is the module's Erlang name, `ern@` and its path (§11.1), unless `compile/5`'s `units` names another, a reload's version's (`ern_compile:unit_of/2`, §11.2, *The shell*). An input of the shell's session has its lines counted as the session counts them before the emitter reads its forms (`ern_compile:session_lined/3`), so that its code's lines, its sites' and its trace's agree.

### The chunks

| Chunk | Owner | Holds |
|---|---|---|
| `ErnI` | `ern_interface`: `encode/2`, `read/1`, `written/1`, `hash/1` | a format number, the canonical interface, and what §11.1's recompile rule compares, `references` and `builds_functions` among them |
| `ErnC` | `ern_canonical`: `module/4`, `closed/1`, `recorded_source/1`, `read/1` | `{FormVersion, #recorded{}}`, the records of `ern_canonical.hrl` (§8.7, Appendix H) |
| `Docs` | `ern_docs`: `ern_docs:build/4`, `read/1`, `doc_key/2` | EEP 48's documentation, an entry per declaration §11.4 renders, an abstract type's constructors marked private, which a page leaves out, a member's signature its form (`member_form/4`) and its metadata its type and name, by which a page orders it, its `BeamLanguage` `ernest` |

Each chunk is read through `ern_chunk`. A name a shell session declares is written under its session's namespace (*The shell*) in a form and in `'$code'/0` (`form_name/2` in `ern_canonical` and in `ern_emitter`; Appendix H, §11.2). The session makes the namespace as it starts (`ern_shell:form_namespace/1`), and every printed name leaves out the node's key it carries (`ern_namespace:printed_segment_text/1`, `printed_segments/1`; [`design/code.md`](design/code.md)'s *Hashes and identities*).

## The runtime

`ern_rt` is what compiled code calls for processes, and the runner. Its header comment gives a value's representation (§12.2), the shapes of an address and a reply (§6.5, §6.6), and the answers a call takes. This section is the map of the runtime's modules and functions. The shape the runtime keeps its promises by is [`design/runtime.md`](design/runtime.md)'s: what it keeps and where, the look, a launch, a call, a kill, the boundary and the frames.

### The tables

| Table | Owner | Row, keyed by its first element | Holds |
|---|---|---|---|
| `ern_processes` | `ern_rt` | `#process_row{}`, `ern_rt.hrl`'s, keyed by its process | each process the runtime started or adopted |
| `ern_callees` | `ern_rt` | `{{Callee, Caller}, Reply}`, `{compute, Alias}` in `Reply`'s place for a peer's compute, ordered, with the host's write concurrency | each pending call by a process of the node, its callee a process of any node or the gateway of a compute's peer, and each by another node's process on one of this node's (§6.6, §8.7); a callee's restart reads its own (§6.9) |
| `ern_faults` | `ern_rt` | `{Subscriber, Address, Courier}` | the subscriptions to faults (E.21) |
| `ern_terminating` | `ern_rt` | `{Subscriber, Address, Told}` | the subscriptions to the program's end (E.23) |
| `ern_held` | `ern_rt` | `{{source, Holder}, Count}`, `{{opened, Pid}, Owner, Moment}`, `{{open_file, Pid}}`, `{{listener, Pid}}` and `{{spent, Pid}}` | the sources, the processes a system module opened, each with the moment it opened or that it was given, which a restart reads (§6.9), the open files and the listeners among them, and those whose owner is spent (§8.6) |
| `ern_deliveries` | `ern_rt` | `{{Recipient, Of, Starter, Pid}}`, ordered | the deliveries in flight (§6.9) |
| `ern_checkers` | `ern_rt` | `{{checker, Key}, Checker}` and `{{behind, Checker}, Pid, Address, Key}` | the checkers (§8.4) |
| `ern_launch` | `ern_rt` | `#launch{}`, keyed `launch`; `{reading, Kind}`, `{entry_process, Pid}`, `{deadlock_victim, Pid}`, `{ending, Runner, Launch}`, `{wait_over}`, `{utilization, Utilization}`, `{program_ended}` | the launch in progress, and a row for each of a few facts of its run (§8.6, §8.7, §12.1, E.27) |
| `ern_offers` | `ern_rt` | `{{Name, Hash}, Address, Process}`, ordered | the node's offers (E.27) |
| `ern_offered` | `ern_rt` | `{Process, Service}`, a bag | each process's own services (E.27) |
| `ern_initialized` | `ern_rt` | `{ErlangModule}` | the modules whose initializers have run (§8.7) |
| `ern_notes` | `ern_rt` | `{{CallerNode, Reply}, Callee, Caller}`, ordered | the notes of calls from other nodes, a compute's among them (§8.7) |
| `ern_screens` | `ern_rt` | `{Root, Sink}` | each root of a session's on a node a shell is attached to, with the sink of its screen (§12.1, §11.2) |
| `ern_captures` | `ern_rt`, read and written by `ern_streams` | `{{Head, Order}, Collector, Caller}` | each `Test.capture` that runs, by the head of the chain whose writes it takes and the order it began in, with its collector and its caller (Appendix E.24) |
| `ern_collectors` | `ern_rt`, read and written by `ern_streams` | `{Collector}` | each capture's collector that has not ended, which the run's end waits for (Appendix E.24, §8.6) |
| `ern_spawns` | `ern_peer`, held by the gateway | `{{Node, Ref}, Waiting, Order}`, ordered | the spawns on a peer that wait for an answer (E.27) |
| `ern_utilizations` | `ern_peer`, held by the gateway, written by it and by a process that asks a peer | `{Node, Utilization, At, Interval}` | each peer's last telling, or its answer to an ask (E.27) |
| `ern_code` | `ern_code`, held by the code table's holder | a bag, its keys under *The code table* | the code table (§8.7) |
| `ern_code_sums` | `ern_code`, beside it | a row for each count | the sums of the host's counts (§11.2) |
| `ern_shell` | `ern_shell`, held by a holder of its own for the host's life | `{{Root, Key}, Value}`, and the node's `{Key, Value}` | each session's state under the root of its processes, each of its units a row of its own, and the node's: the next session's number, the modules the sessions loaded and their version, each session's address by its root, which a reload is said at, each input unit's name, what a detached session left (§11.2) |

`run_main` makes `ern_rt`'s fifteen (`tables/0`), each described where its name is defined, in `ern_rt` or, for the two of `ern_streams`, in `ern_rt.hrl`; `make load` counts their rows ([`memory_checks.md`](memory_checks.md)). `ern test`'s `run_tests/6` keeps the running test in a table of its own.

### The processes

| Process | Started by | Held by | Job |
|---|---|---|---|
| the runner | the caller of `run_main/3` | | starts the rest and waits for the end (*The runner*) |
| the entry process | the runner | the runner's monitor | the initializers, then the entry point (§8.5) |
| the reaper | the runner | | spawns and monitors every process of the program, and finds a deadlock (*The reaper*) |
| `stdout`, `stderr`, `stdin`, `fs`, `terminal`, `tcp`, `os`, `clock` | the runner (`started_system/1`) | `persistent_term`, `{ern_rt, Name}`, read by `system_process/1` | the system processes (§8.2, *The system processes*) |
| a delivery | the reaper, the clock or an end's teller (`counted_link/2`, `wrapped/3`) | a link to its starter | applies a wrap and delivers the message (§6.5, §6.9) |
| an end's teller | the runner (`told/3`) | the reaper (`reaper_held/2`) | tells one subscriber of `Os.subscribeTermination` (§8.6, E.23) |
| a kept process | a gateway's worker (`kept/1`) | the reaper (`reaper_held/2`) | applies an adapted address's function to a peer's messages (§6.5, §12.6) |
| the launch's killer | the runner (`killer/0`) | the reaper (`reaper_held/2`) | carries out every kill, one after another (§6.9, §8.6, §12.9) |
| the later sayer, registered `ern_say_later` | the job's start or the first line said later (`later_sayer/0`) | | says each line said later, in order |
| a checker | `ern_rt:checker_for/3` | `ern_checkers` | checks each message foreign code sends (§8.4) |
| a courier | the terminal | a link to the terminal | applies one subscriber's wrap to its keys (E.16) |
| a courier of faults | the reaper (`subscribed_to_faults/3`) | the reaper (`reaper_held/2`) | applies one subscriber's wrap to its fault reports (E.21) |
| a request's worker | `fs` | | does one `Fs` request (E.17) |
| an open file's process | an open's worker (`opened/4`) | `ern_held`, as opened, and a link to `fs` | holds one raw file of the host's, which it alone may read (E.17) |
| a listener's or a socket's process | `tcp` (`opened/6`) | `ern_held`, as opened | a listener or a socket (E.18) |
| a connect's or an accept's worker | `tcp` (`counted_request/2`) | `ern_held`, as a source | one connect or accept (E.18) |
| a socket's writer | a socket's process, before its address is given out (`socket_process/6`) | a link to the socket | makes the socket's writes one after another, and is collected before it waits (`writer/4`, `sending/5`, E.18) |
| a closer | a socket as it ends (`close_socket/3`) | | closes a host socket once the far end has taken its bytes (`lingering/4`, E.18) |
| a closer's waiter | a closer, at its first ask (`with_waiter/1`) | a link to the closer | sends the host nothing at each of the closer's asks, a send the host answers as it gives the kernel bytes (`waiter/3`, E.18) |
| a running program's process | `os` | `ern_held`, as opened | owns the program's `ern_exec` port (E.23) |
| the code table's holder | `ern_code`, at the table's first use | | holds `ern_code` and `ern_code_sums` for the host's life |
| the carrier's acceptor | the host's `net_kernel`, as the carrier listens (`ern_tls_dist:accept/1`) | a link to `net_kernel` | takes each peer's connection, and makes a process for each that shakes hands with the peer and hands the connection to the host (*A node*) |
| the gateway, registered `ern_gateway`, and a worker for each peer | `ern_carrier:start/1` | | takes the runtime's frames from the peers (*A node*) |
| the exchange, registered `ern_exchange` | `ern_gateway:start/0` | | carries a reach's definitions between nodes (*The exchange and arrivals*) |
| the shell's table's holder | `ern_shell`, at the table's first need (`table/0`) | | holds `ern_shell` for the host's life |
| a capture's collector | `Test.capture` (`ern_streams:capture_writes/0`) | `ern_collectors`, which the run's end waits on (`wait_for_collectors/0`) | takes what the caller's chain writes while the capture runs, and writes it back where the caller ends or restarts first (E.24) |
| a tracer | `Test.reaches` (`tracing_begun/2`) | a monitor of its caller, and the caller's `TRACERS` key, which a restart reads (`tracers_ended/1`) | takes the router's trace of the processes the wait watches, and answers each of the caller's asks (E.24) |
| the router, registered `ern_trace_router` | the first wait's caller (`trace_router/0`) | | holds the node's one trace session for `Test.reaches`, traces a process while a tracer follows it, and hands each trace message to those tracers (E.24) |
| an evaluator | `Code.load` and a shell's load (`ern_rt:evaluate/3`) | the reaper, as a process of the program, its caller's monitor while the caller waits | evaluates a load's bindings, the root of what they start, its row of the session's screen its own where the chain that started it has one, and ends with them unless it owns what one opened (§11.2, E.28) |

The gateway, the exchange, the later sayer and the router are the only registered processes. A delivery, a courier and a kept process act for their recipient through `ern_rt:acting_for/1`, the recipient in their dictionary, or none where it is on another node (§6.5, §6.9).

### Processes, calls and restarts

- A spawn goes through the reaper, which writes the process's `ern_processes` row. `run/1` wraps every process body, so that an exception is a fault (§7.4).
- `met/3` makes the fault, a `#fault{}` (`ern_rt.hrl`), and every place a host error becomes one goes through it, a throw of the runtime's among them. `ended_with/2` writes the fault into the process's row and gives the host's term of the end (§12.2).
- The host's `badarith` is `division by zero` where its frame holds the integer operands of `div` or `rem`. It is `float arithmetic error` where its frame holds floats, or where the host raised in the program's own frame from its float registers (`arithmetic_cause/1`, §3.1).
- `send/2` applies an adapted address's functions (`adapted_way/2`), and a message to an address made on another node goes to that node's gateway (§6.5, §12.6).
- A call (§6.6) is made by one of these:
  - `call/3,4` and `call_forever/2,3`;
  - `call_limited/2`, for a library's request that carries its own time, and `call_unlimited/2`, for one that takes none. Each answers `None` where its callee, a socket, a listener or a running program, has ended (E.18, E.23).
  - `call_timed/3`, for a request of an open file, which its caller's own time ends and which answers `Left(Closed)` where the open file has ended.
- `close_until_ended/1` ends an open file by an exit signal and waits for its end (E.17).
- A compute (§8.7) is `compute/4`, its process on the peer running `computing/2`.
- Each call's wait and a sleep are marked by the host, and take a restart's ask through their reference (`ask_restart/1`, §6.9, §10).
- `restarting/2` runs a restarting function; `fresh_run/2`, `restarted/1` and `tell_restart_monitors/0` begin a new run (§6.9). `ask_restart/1`, `start_cause/0` and `spawn_order/1` are `Supervisor`'s shims (E.22).
- A time is a deadline on the monotonic clock, `deadline/1` and `remaining/1` (§6.3), which a timed receive and `Clock.sleep` wait toward (`sleep/1`, E.15). The clock, `ern_clock`, holds the alarms, each by the reference it answered for it, setting those at a time again when the host's time offset changes (`set_again/1`) and ending one a cancel names (`canceled/3`, E.15).
- A caller keeps its call under its `CALL` key, a `#call{}` of its callee, the reply, the moment it was made and whether a time ends its wait. The key is put before the request is sent and erased once the call's records are dropped (`pending/1`, `uncalled/0`). The callee's row is written with it, and for a callee of another node a note goes to that node's gateway too (§6.6, §8.7, §12.6).
- Every end but the program's that the runtime gives a process from outside it goes through `killed/2`, or, for what a case or a refused load started, through `killed_together/1`. The launch's killer carries out each as one kill (`killing/2`, §11.2), and ends an open file at once, without suspending it first (E.17). A `kill` of a process of another node is a frame to that node's gateway, which carries it out so (§6.9, §12.6). How a kill ends its victim's call is [`design/runtime.md`](design/runtime.md)'s *A call, a restart, a kill*.
- `Process.status` reads `ern_processes`, the host's status and the process's `CALL`, `LOAD` and `PEER_WAIT` keys. `PEER_WAIT` is a wait for a peer's answer, a restart's wait for its watchers, or a wait of `Test.reaches` or `Test.ends` (`peer_wait/1`, §6.9, E.24, E.27). `Process.peer` is `ern_peer:peer_of/1`, the name the configuration gives the process's node (E.21).

### The reaper

- It monitors every process a program spawns, every listener, socket, running program and open file a system module opens (`opened/3`), and every process a `monitor` names that it did not start (§6.9).
- Each `Down` is delivered by `wrapped/3`, a delivery. Where the reaper learns of a process's end, it ends the process's deliveries of `Restarted` not yet placed before it gives the end's `Down` (`restarts_ended/2`, §6.9), and every delivery to it (`abandoned/1`).
- At a restart (`new_run/3`) the reaper cancels the process's own monitors. It tells the process's restart monitors, each a `#monitor{restarts = true}` beside the others, a `Down` with `Restarted` (`delivered_restart/2`, §6.9).
- Where a peer's frame asks, the reaper tells the same to the restart monitors it holds of a process of another node (`peer_restarted/1`, §8.7). The gateway's worker answers the frame once the deliveries have ended (`ern_gateway`'s `waited/3`).
- `Test.ends` asks the reaper for the deliveries of a process's end once the process has ended (`end_deliveries/1`). For a process it holds a row of or monitors, the reaper answers at the step that starts every `Down` of that end (`ends_answered/3`). For any other it answers at once, with that end's deliveries still on their way (`ends_asked/4`). The caller then waits for each delivery to end (E.24).
- It looks for a deadlock (`look/0`, §8.6) after `LOOK_SOON` or `LOOK_LATER` milliseconds without a message. It does not look on a node or while the shell holds the terminal.
- Sources (§8.6) are counted where they begin: the clock's alarms, `stdin`'s requests, the terminal's subscriptions, the reaper's own monitors, and a kill under way (`killed/2`).
- What the look needs of a process, the process keeps in its own dictionary, under the look's keys. The look reads it with the process's top frame once every process waits (`still/1`). What the look reads of each mark is [`design/runtime.md`](design/runtime.md)'s *What the runtime keeps, and where* and *The look*. The marks are:
  - `TIMED`, a receive with a deadline (`timed/0`, `untimed/0`);
  - `CALL`, a call (`pending/1`);
  - `FOREIGN`, a process inside foreign code where its stack cannot show it (`entered_foreign/0`, `left_foreign/0`). The wrapper that `ern_emitter`'s `called/1` writes keeps the mark while a function given to foreign code runs. The runtime keeps it while it waits on a peer, a port, the code table's holder, a restart's answers, `Code.load`'s evaluation or the program's end.
- Whether the function on top of a stack is a unit's or the toolchain's own is `is_ernest/1` and `ern_code:own_modules/0`.
- A call to a system process, a listener, a socket, a running program or an open file is a pending I/O by its `CALL` key (`calling_the_system/2`). A call to a foreign process, one with no row, is a monitor of it (`calling_the_foreign/1`, §6.6). Either call can still be answered.
- Faults are reported by `report/6` (E.21), from the `#fault{}` the process's row holds. Each goes to the run's `faults` function, and to each subscriber in `ern_faults` through its courier, a source until the courier delivers it.
- A `callForever` carries its callee's fault with the callee's site beside the cause (`callee_fault/3`, §6.6), and a compute the peer's with the peer's name (`compute/4`, §8.7).
- `run_main` sets the host's backtrace depth to 64, of which a trace shows twelve (E.21, E.28). A fault the runtime gives a waiting process, a deadlock, carries the process's stack as `found_fault/2` finds it (§7.3).

### The runner

`run_main(EntryPoint, Site, Options)` makes the tables, starts the reaper and the system processes, and runs in the entry process the standard library's initializers, the `init` option and the entry point (§8.5). Its comment lists its outcomes and its options.

The runner's `init` is `ern_rt:init_modules/1` over the modules it loaded, ordered by each one's `'$deps'/0`, the shell's own among them for `ern shell`.

At the end the runner tells the subscribers of `Os.subscribeTermination` (`told/3`, §8.6), ends every process with `ProgramEnd`, and flushes `stdout` and `stderr` (`sink_flushed/1`). `ern_cli:report_outcome/3` makes the outcome §11.8's status.

A reference tags each launch. The launch's row of `ern_launch`, `#launch{}`, holds the reference with the launch's runner, its reaper, its killer, its standard error process and what its options give. The row goes with the table at the end (`launch/0`). Each adapted address the launch's processes make holds the reference (§8.7, §11.2).

### The system processes

- `stdout` and `stderr` write through a function or a port on a descriptor, `{fd, N}`, which learns when the stream has gone (§12.1). `stdin` is a port on descriptor 0, opened for each request. The two streams are `ern_streams`'s, `stdin` is `ern_stdin`'s, and the clock is `ern_clock`'s.
- A write by a process whose chain has a row of `ern_captures` goes to the collector of its last such row first, which answers once it holds the bytes (`ern_streams:capture_writes/0`, `captured/1`, `is_taken/3`, `is_captured/3`, Appendix E.24).
- A write by a process whose root has a row of `ern_screens` goes through that row's sink instead (`ern_rt:screen/2`, `drop_screens/1`, `screen_of/1`). The same row keeps the process from `stdin` and the terminal (`is_kept_from_terminal/1`) and has its `Os.exit` fault it (`exit_program/1`, §12.1, §11.2). A session marks its own processes in their rows, which `processes/0` leaves out (`own/1`, `own_input/1`, E.21).
- `ern_fs`, `ern_tty` and `ern_tcp` are the processes behind `Fs`, `Terminal` and `Tcp` (E.17, E.16, E.18), each speaking its module's message types. `ern_tcp:strict_address/1` is the primitive beneath `Tcp.ipAddress`, the host's `inet:parse_strict_address/1`. `ern_tcp:is_lax_address/1` is the one beneath the openers' reading of a host, the host's `inet:parse_address/1` answering whether it takes the text.
- An open file is a process of `ern_fs` over a raw file of the host's (`file_loop/4`), which makes its own reads (`read_at/3`, `pieces/5`, E.17). How it lives, ends and reads is [`design/runtime.md`](design/runtime.md)'s *The process model*.
- The terminal reads keys through standard input in `stty`'s raw mode, which a shell the first subscription opens sets and holds. That shell keeps the settings it found until the program's end or the host's, and then gives them back. `ern_tty_signal`, added to OTP's signal server at the first subscription, sends the terminal each `SIGWINCH`.
- A socket is a process over its `gen_tcp` port, its writes made by a writer of its own. A socket whose bytes the far end has not taken, or one over TLS, hands its host socket as it ends to a closer it makes then, `close_socket/3`. The closer waits on the host's watermarks through a waiter of its own. How a socket writes and closes is [`design/runtime.md`](design/runtime.md)'s *The process model* and *The host's settings*.
- What has arrived on a socket unread is dropped (`emptied/1`). Over TCP `host_closed/2` drops it just before the host's socket closes. Over TLS `ern_tls_transport`, the transport `ssl` runs the connection over, drops it as the host takes the record that ends the connection.
- `ern_os` (E.23) answers `Start` and `StartTerminal` with the program's process, which owns a port of `ern_exec` (`src/runtime/c_src/ern_exec.c`), its `run` mode with pipes or its `terminal` mode under a pseudo-terminal. Run with no program, the helper answers `ern_os:host/0`, for `Os.user` and `Os.getEnv`.
- `ern_exec` also holds a node's lock on `ernest.pid`, its `lock` mode, and signals the node that holds one, its `node` mode (§12.5, §11.2). Its `hold` mode holds a job's lock on a file until its port closes, waiting first while another holds it, for `ern_os:job_locked/1` (§11.9). Its `signal` mode sends a process a signal, by which `ern` ends by the signal that ended a running program (§11.2).

### A node

A node's modules (§8.7), whose design is [`design/nodes.md`](design/nodes.md)'s:

- `ern_node` reads the configuration directory into a `#configuration{}` (`src/nodes/include/ern_node.hrl`) and holds `ernest.pid` through the helper's `lock` mode, a port the runner's process owns (`pid_written/1`).
- `ern_carrier` is the carrier:
  - the host's boot flags (`boot_flags/1`), the node's name (`name/1`, `host/1`) and the cookie (`cookie/0`);
  - the rule that accepts a peer (`verify/3`);
  - the start (`start/1`), a reload (`reload/0`) and the end in order (`depart/0`);
  - the lines a node says (`say/1`), and `say_later/1` for a process that must not wait on standard error, which `ern_rt:say_later/2` says through a process of its own.
- `ern_tls_dist` is the host's distribution over TLS with an acceptor of the node's own (§12.5).
- `ern_epmd` answers the host in the port mapper's place, from the configuration.
- `ern_gateway` takes every frame of the runtime's from every peer and hands each to a worker for that peer, which `ern_peer:frame/2` reads. Its header comment lists the frames.
- The gateway records a call's notes in `ern_notes` itself (§8.7, §12.6).
- The gateway answers an ask for the node's utilization, with the interval of its tellings where it tells the asker. An asker it tells holds the answer in `ern_utilizations` (`ern_peer:hold_answer/3`). The gateway tells each connected peer the node's utilization every `utilization-interval`, and holds each peer's telling in the same table.
- A gateway's worker keeps a process for each adapted address a peer sends to (`ern_rt:kept/1`), and hands a spawn or a compute of a function the node lacks to the exchange.
- `ern_peer` is `Peer`'s shims (E.27): `offer/2`, `find/2`, `spawn/3`, `compute/3`, `utilization/2` and `pick/0`, with the work its frames give the gateway. It holds the one reading of a node's key's digest from the node's name (`host_of/1`, `digest/1`), which `ern_carrier`'s lines and `ern_show` (E.1) call, since the runtime calls nothing of `nodes`.

### The code table

The code table (§8.7) is `ern_code`'s bag of that name, made at its first use by a process of its own (`ensure/0`). `load/3` loads a unit from its file, and `loaded/2` and `loaded/3` put a unit's rows as it loads, read from its `'$code'/0`; `unloaded/1` takes them.

`load/4`, the runner's, keeps beside those rows the interface chunk it read of the unit, which `chunk/1` and `chunks/0` answer. It keeps the unit's documentation chunk too, which `documented/1` answers. So a shell's view of its node's modules reads the code the node runs (§11.2).

`ensure_loaded/1` loads a module where the host holds none of its name, as the host's `code:ensure_loaded/1` does. It loads a unit of the toolchain's own from its `.erc`, which `own_file/1` finds by namespace in `build/stdlib` and in the builds `own_builds/0` names. Those are `build/shell`, `build/libs/ansi`, `build/libs/markdown`, `build/libs/ets` and `build/libs/crypto`. It loads any other module as the host loads it.

A unit is loaded so at a first call by the runtime's error handler, `ern_rt:undefined_function/3`. Each process the runtime starts for a program has that handler, and so do each process the reaper holds by `reaper_held/2` and each checker. A delivery's process and a terminal's courier have the host's. The process a job runs in has the host's too, and reaches a unit through `ern_code:function/2`, which calls `ensure_loaded/1` as well. A node's start calls it for each unit of the shell's own in `build/shell`, `Ernest.Shell` and those under it (`ern_cli:shell_build/0`, `is_shells/1`).

The code table's keys are:

- `{hash, Hash}` for a function or a type;
- `{lambda, Hash, Position}`, `{unit, Unit}` and `{binding, QualifiedName, Hash}`;
- `{constant, Hash}` for a constant's getter and value;
- `{foreign, QualifiedName}` and `{declared, QualifiedName}`;
- `{namespace, Namespace}` for the units that hold functions under it, which `Code.running` reads (E.28);
- `{forms, Unit}` for what a unit's compiled form records, each definition's forms one binary for a unit no file holds;
- `{chunk, Unit}` and `{documented, Unit}` for the interface chunk and the documentation chunk the runner read.

The module's header comment gives each row.

- The table's lookups are `function/2`, `function_text/2`, `value_text/1`, `spawnable/1`, `holders/1`, `linkable/1`, `valued/1`, `holder/1`, `ground/1`, `forms/1`, `recorded/2`, `definitions/2`, `decoded/1`, `called/1`, `absent_binding/1,2`, `foreign/2`, `declared/1,2` and `present/1`. Where several units hold an identity, `answering/1` picks one (§8.7, §11.2).
- `running/1` is `Code.running`, and `hashes/1` is `Code.hashes` (E.28).
- `is_free/1`, `is_held/2`, `fresh_unit/1`, `made_beside/3` and `placement/4` name and place a unit for the shell's load and `Code.load`. `binding_keys/1` gives the values a refused load erases.
- The host's limits (§11.2) are `counts/0`, the sums `ern_code_sums` keeps (`summed/1`), and `nearing/0`. `ern_carrier:say_limits/0` says the lines at a run's start, at each arrival and `Code.load`, and at each load of the shell's.

`Code.load` (E.28, §11.2) is `ern_code_load:load/1`, run in the calling process; its header comment gives its steps. It finds each module on the run's load path, `ern_build:load_path/0`, places it through `ern_code:placement/4`, and makes a unit from forms through `ern_compile:from_compiled/7`. Its units load in one `code:atomic_load/1`, and their bindings are evaluated in an evaluator while the caller waits (`ern_rt:evaluate_load/2`), a refused load undone by `ern_rt:withdraw_load/2`.

### The exchange and arrivals

- The exchange (§12.7) is `ern_exchange`, registered on each node from its start, which keeps its exchanges in its own state and no table. It plays both parts, the spawner's node and the node asked, which its header comment gives.
- Its frames are `reach_request`, `reach`, `lacks` and `code_frame`, passed to it by the gateway as they come. `ern_canonical:verified/2` verifies a code frame's forms.
- `ern_peer:reach_lacked/2` and `ern_peer:foreign_lacked/1` find what a reach needs that the node lacks; `ern_peer:failed/4` gives every refusal, said through `ern_gateway:outcome/2`.
- An arrival (§12.7, §11.2) is `ern_arrival:received/5`: a reach's definitions made one `#unit{}`, compiled by `ern_compile:compiled/2`, loaded off the code path, and put in the code table with what it records.
- An arrival is named from the pool, `ern$N` (`ern_arrival:name/1`). A binding it names that the node holds is linked to its holder, with its value or not (`ern_code:holder/1`), and a program's foreign type as a foreign type (§12.7). What it names that the node lacks is linked to a lacked function, `'$lacked_K'` (`lacked/2`).

### The standard library

Appendix E is one Erlang module per namespace, `ern@list` and so on, compiled by `make` from `src/stdlib/` into `build/stdlib`, one `.erc` each. The standard library is every `.erc` of that directory beside the toolchain (`ern_prelude:stdlib_files/0`), whose interfaces the checker reads and whose modules a run loads at its start, for their initializers (`ern_rt:stdlib_modules/0`, §8.5). The library's own build sets the directory aside (`ern_prelude:set_stdlib_directory/1`), and `ern build` lets its source root take prelude namespaces (`ern_build:is_stdlib_root/1`, §4.2).

`ern_prelude` holds §9 alone. A module declares its own types, and a prelude operation in a type's namespace, `Int.compare`, is in that type's module.

- A shimmed module's Erlang helper is `ern_` and the module's name: `ern_bytes`, `ern_char`, `ern_float`, `ern_foreign`, `ern_int`, `ern_io`, `ern_map` and `ern_string`. Each says in its header comment what it holds that no host function does as it stands (E.0 rule 1). The rest of the primitives are host functions named in their `foreign fn`s.
- `ern_char` reads E.6's predicates from the host's `unicode_util` tables. A `Set` is a version 2 `sets:set`, the host's default, and `Set`'s primitives are `sets` functions (§12.2).
- `ern_io:show/2` writes through `ern_show`, which reads a value by its type's descriptor (`ern_descriptor`, E.1); the shell prints through `ern_show` with a depth and a length.
- `ern_bits` makes the checks of §5.11 and §7.4 that the host's bit syntax does not.
- The foreign boundary is `ern_boundary` (§8.4): `expose/2,3`, `raised/6`, `check/3`, `value/3` and `returned/3`, with `conformed/3` beneath them (§3.1). A return's cause names the part that fails, read only once the check has failed (`returned_cause/3`).
- A function value's wrappers call `result/4`, `argument/5` and `raised/4`, whose causes name the function. The descriptor leaves the function's name for them to write in, as `ern_emitter:named_cause/2` writes the host's function into the cause of a foreign function's return (§12.3).
- The wrapper of a function foreign code gave calls `expose/3` on each argument whose type holds an address, a `Reply` or a function. The wrapper of a function given to foreign code calls it on the function's result, where the result's type holds one of these (§8.4).

The tests that hold the library to its names: `src/runtime/test/ern_stdlib_tests.erl` calls each module by the ABI, each function found through `ern_named`. `primitives_test`, in `src/toolchain/checker/test/ern_prelude_tests.erl`, holds each module's `foreign fn`s equal to its section's primitives. `prelude_targets_test`, in `src/toolchain/emitter/test/ern_emitter_tests.erl`, and `stdlib_targets_test`, in `src/runtime/test/ern_doc_tests.erl`, hold each name at the position its interface gives it.

### The libraries' primitives

A library under `src/libs/` stands on the host as the standard library does. The primitives it needs in Erlang are a shim beside its Ernest, named for the library. The shim is compiled beside the library's `.erc`, where the load path finds it. It is found before any other `.beam` of the program's, since it is the toolchain's own (§11.2).

`src/libs/json/ern_json.erl` is `libs/json`'s (G.6): `ern_json:decode/1`, `ern_json:format/1` and `ern_json:encode/1`.

`libs/base64` has no shim: its primitives are the host's `base64:encode/1` and `base64:decode/1`, named in its `foreign fn`s (G.8).

`src/libs/uri/ern_uri.erl` is `libs/uri`'s (G.12): `ern_uri:parse/1`.

`src/libs/regex/ern_regex.erl` is `libs/regex`'s (G.13): `ern_regex:compile/1` over the host's `re:compile`, and `ern_regex:has_match/2`, `ern_regex:first/2` and `ern_regex:every/2` over its `re:run`, as its comments say. They answer as values that the host's limit passed and that a match cuts a character. The library's Ernest then faults with G.13's texts, as `Ets.size` does, since a shim raises a fault with the host's class and reason (§12.3).

## The tools

`ern_cli:ern/2` takes the job from the first word (`jobs/0`), each job's options a getopt spec of its own. `no_job/1` refuses a word that is no job, and `one_spelling/2` an option's second spelling.

`ern_build` holds the build and what every other job takes from it: a module's source and namespace, an interface and the load path. It alone of the jobs is in the compiler's hash (`compiler_modules/0`, §11.1), with `ern_job`, which it calls.

`load_path/1` is every job's load path past the roots the job puts first, `with_root/2`, and gives a `#load_path{}` no other module looks inside. The path holds the options' directories first, then those of the named packages of the root package the job read, `ern_package:packages/1`. After them it holds the build of each library, which `ern_tree:libraries/0` lists (§11.1, §11.2, §11.9).

Every lookup by namespace asks `looked_in/3` where to look, a module found out of its place refused by `found_out_of_place/4`, and a node's start walks the load path through `compiled_on/1` (§11.9).

`ern_job` holds what §11 says of every job:

- a refusal (`fail/1`);
- a path made absolute (`absolute/1`);
- a file read where it is a regular file (`regular_bytes/1`), and a file written whole (`write_whole/2`, `write_output/2,3`);
- the job's escape (`control_free/1`) and the path a line shows (`shown/1`);
- a shell's access to its source root (`read_through/2`).

`ern_cli:root_package/3` looks for a manifest's name once, as a job that reads one begins, and gives the job's options its root package. The options carry the named packages, and the lines `--verbose` says, as data. `ern_package:read/4` reads the package and refuses it whole. It refuses a running `ern` earlier than the package's `ernest` first and alone, but in the installation's package (`held_to_release/3`). Of these jobs `ern build` alone holds the package to the build's rules.

A job that reads no manifest of the working directory, but `ern unpack`, reads the installation's package's, `ern_tree:build("package")`; a job with neither loads nothing more (§11.9). `ern install` and `ern uninstall` read the installation's package with the build's rules, in their own words (`rule_words/3`).

`ern build` started in a root package builds its named packages first, in `ern_package:built_order/1`'s order (`ern_build:packages_built/4`), a module that fails or is not compiled held in the package's `failed` (`is_failed/2`). The root package's `src` and `build` are the roots of a path under that `src` (§11.1, §11.9). Where a namespace is looked for, what a job takes of its root package and how the named packages are built are [`design/code.md`](design/code.md)'s *Loading at run time*.

`ern run`, `ern test` and `ern shell` also install `ern_signals`, for a test that calls the job, and lower the host's logger to warnings.

- **`ern build`** (§11.1): `modules_of/4` finds the modules, and `parse_all/3` parses each to find what it uses. The parse keeps none of a module's declarations, which the module's turn parses again where the module is not current (`build/9`). `order/2` puts each module after those it uses, and otherwise in the order of their paths (`ordered/2`). It orders them over a `digraph` that holds the build root's and the load path's modules too (`recorded_uses/4`), and `module_cycle/1` refuses a cycle. A checked module is written once every module its forms name is checked (`built/4`).
- **`ern run`** (§11.2): `program/3` loads the `.erc` and its dependencies (`loaded_unit/5`, `no_cycle/2`) and calls `run_main`. `reporting_options/2` gives the run `report_fault/4` as its `faults`.
- With `--config-dir` and no `.erc`, `ern run` starts a bare node (`with_config_dir/5`, `run_bare/3`, §8.7).
- **`ern shell`** loads a file and names its entry point (`shell_entry/2`); `ern_cli:shell/3` starts the shell (*The shell*).
- **`ern test`** is `run_tests/6`. It runs the module's tests in one launch (`cases_launch/6`), each in a monitored process of its own, which `ern_rt:deadlock_victim/1` names to the reaper (§11.2).

  It then runs each of the module's doc examples in a launch of its own (`run_examples/4`, `example_launch/3`), which initializes the modules the example uses. Where the launch ends before the example returns, that end is the example's line alone, since the reporter knows the entry process's fault by `ern_rt:entry_process/0`.

  Each case heads a spawn chain of its own (`ern_rt:spawn_monitored_root/3`), which `run_test/3` kills as the case's process ends (`ern_rt:kill_started/1`). `reported/4` names the case on the line of a fault of its chain. It counts every other fault reported apart from a case's line, and such a fault fails the launch (§11.8). Each module's run answers its count of cases, those that failed and those faults, and `tallied/1` writes the job's one line from them, a directory's summed by `report_tree/1`.

  `ern_examples:cases/5` compiles the examples before the run, each in a module of its own. An example of a private declaration or of an abstract type's constructor is compiled inside its module's source, in a unit of its own.

  Each example is checked in the checker's environment, which is seeded once for the module, as the shell's is between its inputs (`ern_typecheck:seeded/2`). The interfaces of the modules the example names are added to it. `ern_build:compiled_dependencies/1` finds those modules on the load path as a build finds those a source names, and the run's load loads them with those they use.

  `in_directory/3` makes an example's empty directory, which is the host's working directory while the example's launch runs. `unload/1` takes the examples' units out after the last has run.
- **`ern format`** is `ern_format:format/1`, printed by `ern_pretty` in 100 columns; `ern_format:markdown/1` lays out a CommonMark text's Ernest blocks (§11.6).
- **`ern doc`** renders a page with `ern_page:page/2` from the two chunks (§11.4). `doc_dir/3` writes a directory's pages that are `ern_page:outdated/2`, by the rules `ern install` writes a package's pages by too (§11.9); `--man` renders through `libs/markdown`'s `roff` in a started runtime (`in_runtime/2`). `ern(1)` is `tools/manual.ern`'s, which `make manual` runs over §11.
- **`ern config`** writes Appendix C's file and an Ed25519 key pair (`ern_node:create/3`, §11.3), and with `--peer-dir` lists in the file a node of this machine, read from its own directory (`ern_node:add_peer/2`).
- **`ern reload`** and **`ern stop`** signal the node that holds their directory's `ernest.pid`, through the helper's `node` mode (`ern_node:signaled/2`, `ern_node:stopped/1`, §12.5).
- **`ern unpack`** is `unpack/3`, which runs `Ernest.Unpack.main` as `ern run` runs an entry point (`run_toolchain/3`, *The unpacking*, §11.9).
- **`ern install`** and **`ern uninstall`** are `install/3` and `uninstall/3`, which run `Ernest.Install.main` the same way, `libs/markdown`'s bindings evaluated with it for the packages' manual pages (*The unpacking*, §11.9).

### The shell

The shell is an Ernest program over `Terminal`: `src/shell/ernest/shell.ern`, the module `Ernest.Shell`, and its modules under `src/shell/ernest/shell/`, compiled by `make` into `build/shell` against its four libraries in `build/libs` (*The code table*). [`src/shell/README.md`](../src/shell/README.md) guides a reader through the code, and [`design/shell.md`](design/shell.md) holds the design.

`ern_shell` is the front end the shell reaches through `foreign fn`. It holds the session and checks an input with `ern_typecheck:check/5`, the input a module of its own (§11.2). A session's rows stand under the root of its processes (`kept/2`, `session_root/0`), and the node's modules, which every session's next input is checked against, are a row of the node's (`synced/1`, `published/1`, `node_load/2`).

- `:load` places each module after the modules it uses (`#placing{}`, `needed_placed/3`, `dependency_placed/3`, `in_dependency_order/1`). A module is compiled (`compile_unit/5`), taken from its current compiled form (`current_form/4`, `compiled_unit/5`, `install_one/2`), or taken as a unit the node holds of the same code.
- `:reload` brings each version beside the previous one and compiles again what `ern build` would (`stale_users/3`). A changed type moves to the previous version's namespace, `Counter$1` (`versioned/3`, `returned/3`), whose interface `#session.previous` holds and whose unit `#session.units` names.
- `:reload` compiles again each declaring input of three kinds (`reached_inputs/3`, `changed_aliases/3`, `compiled_again/2`, `input_text/2`, `out_of_scope/3`, §3.12):
  - one whose forms reference a changed hash;
  - one whose alias's expansion names a type that moved;
  - one that names an alias whose body changed, or an alias that `:reload` compiled again.
- A version names its sites under its own namespace (`site_namespace/2`).
- A load evaluates each module's bindings in an evaluator (`evaluate/4`, `ern_rt:evaluate/3`), and a reload tells every other session of the node what it compiled again (`reload_said/2`, `reloaded_by/3`). An input runs in a process chained to the session, and the file's entry point in one that heads a spawn chain of its own (`ern_rt:spawn_root/2`); the session marks its own processes (`ern_rt:own/1`, §11.2). A refused load is undone by `withdraw/2`, and a module refused again makes no unit (`kept_or_fresh/5`).
- A load reads the operator's sources through the session's local half, by the access the build reads in the load's extent (`source_access/1`, `ern_job:read_through/2`).
- A session's declarations are named under its namespace, `$Session<s>`, and its inputs and holders are `$Input<s>_<n>` and `$Bindings<s>_<n>` (`session_namespace/1`, `input_namespace/2`, `redeclared/2`). A type declared again with its hash unchanged takes the later declaration's `abstract` and `derives` (`redeclared/2`, `retyped/2`, §11.2). 
- Which of an input's units the session keeps is `is_kept/2`, and the collection that follows an input's answer `collected/1` ([`design/shell.md`](design/shell.md)'s *What the session lets go*). The input's process answers its value and what it bound, which the session binds and joins in its own process (`bound_value/3`, `collect/3`). The session keeps the checker's environment between inputs, as the reader keeps its own (`session_env/1`, `reader_session/0`). The process of an input that binds a name lives while the scope holds one (`binders/0`, `let_go/0`).
- An attached session's detach keeps for the node's life its units that declare a function or build a function value (`lasting/3`, `kept_for_life/1`), and lets the rest go (`detach/0`, `released/4`, `collect_detached/0`; [`design/shell.md`](design/shell.md)'s *The attached shell*).
- `Shift-Tab` is `documentation/1` or `signature/1`, which prints through `ern_types:format_call/4`. `:doc` is `ern_page`'s `declaration/3`, `session_declaration/3` or `module_head/1`.

### The unpacking

`ern unpack` is an Ernest program beside the shell: `src/shell/ernest/unpack.ern`, the module `Ernest.Unpack`, compiled into `build/shell` with the shell and against `libs/crypto`, whose `sha256` checks an archive (§11.9). It shares `Ernest.Shell.Refusal`, the words of a refusal, with the shell, and no node holds it.

`ern_package:read/4` reads the root package's manifest for the job, and `ern_package:entries/1` gives each entry of its form with its `url` and its `sha256`. `ern_cli:unpack/3` hands the entries to `ern_unpack:given/2`, with whether the job was given `--verbose`, before it runs the program.

`ern_unpack` answers the program's `foreign fn`s:

- the entries;
- an archive's members and its regular files' bytes, as `erl_tar` reads them from memory, the regular files alone extracted (`members/1`, `files/2`);
- the lock on `lib/.unpack`, which `ern_os:job_locked/1`'s helper holds for the program's process until that process ends (`hold/1`);
- whether a `.beam` names a module the host finds first (`is_found_first/1`);
- a `VERSION`'s form, `ern_package`'s test (`held_version/1`, `version_of/1`).

The rest is Ernest over `Fs`. It reads what stands under `lib`, and judges each archive whole before any is unpacked. It unpacks each into `lib/.<name>-<version>` and renames it, and by a walk over `Fs.list` and `Fs.remove` it removes what a run left. Its tests are `src/shell/test/ern_unpack_tests.erl`, which write each archive header by header.

What `ern install` shares with `ern unpack` is `Ernest.Unpack.Rules`, `src/shell/ernest/unpack/rules.ern`, over `ern_unpack` too:

- an archive judged;
- an `ebin` held to the host's modules and to the other packages';
- a `VERSION` read;
- a package staged under a dot name, and withdrawn where it fails;
- the leftovers removed;
- the lock.

`ern install` and `ern uninstall` are `Ernest.Install`, `src/shell/ernest/install.ern`, over `ern_installation`, which answers what must be Erlang:

- the command;
- the installation's package, and none where the tree is no installation by its `installed` (`ern_tree:is_installation/0`);
- whether a directory may be written;
- the installed manifest, read by `ern_package:entries_read/1` and written whole in `ern config`'s layout (`ern_conf:written/1`);
- the packages a package's manifest names;
- the one namespace at the top of a package's `src`, as `ern_job:sources/1` finds a module;
- a name §4.2 or a library takes (`ern_package:taken_by/1`);
- the build, `ern_build:packages_built/4` over the installation's package read with the build's rules. Its errors and its `--verbose` lines go where `ern build` writes them, and each package's build is opened to every user.

An archive's name is read in `install.ern`, its package's name and version tested by `ern_package:is_name/1` and `ern_build:is_version/1`.

The rest is Ernest over `Fs`: the copy of a package's directory, what is kept aside under `.<name>-` and put back where the build fails, and the last lines. Its tests are `src/shell/test/ern_installation_tests.erl`, which run each job by the launcher of an installation made under the test's directory (`ern_helpers:installation/2`).

### The site's generator

`tools/site.ern`, the module `Site`, writes the website as static files: `main` takes the root that holds the repository's files, the directory to write, which must not be there, the version and the tag. `make site` runs it over a tag's export, after `tools/downloads.ern` has listed the packages' archives it downloads, a line each.

Its header comment gives its steps in their order, and [`design/site.md`](design/site.md)'s *The generation* the rules they keep. The modules beneath it:

- `Site.Book` writes the guide and the tour, a contents page and a page for each chapter, and gives the report the guide's sections that cite each of its sections.
- `Site.Report` writes the report's files, as `report/README.md`'s table names them, and its contents page.
- `Site.Library` reads the build's pages, gives the declarations a qualified name links to, and writes each module's page and the library's contents pages.
- `Site.Packages` writes the page of each module of each package through `Site.Library`, on the package's shelf, and the package's contents page.
- `Site.Document` writes Why, the questions, Install, Releases, the deployment guide, Packages and the examples' list.
- `Site.Examples` writes a page for each program of `examples/`: its module's doc block, which `ern_lexemes:module_doc/1` reads through the toolchain's lexer, and then its code.
- `Site.Manifest` reads `site/package.conf`, for the generator and for `tools/downloads.ern` alike: each release's name, version, url and digest, and the owner, the project and the tag its url names. It reads too what a release's package needs, from the manifest of its unpacked archive.
- `Site.Run` holds what every page is written with: the run, a page put together through `base.html`, its sidebar, its previous and next, its title and its description, and the files read and written. The footer names the page's source, where it has one, with its date, and a package's source with no date.
- `Site.Template` cuts a token file of `site/templates/` once and fills it, a value of several lines indented as its token's line but a `<pre>`'s body.
- `Site.Html` is the HTML of `libs/markdown`'s tree, `html` a clause for each `Block` and `inline` one for each `Inline`. A heading has the anchor its page gives it, and an anchor is percent-encoded as a link's fragment (`fragment`).
- `Site.CodeBlock` writes a code block:
  - It colors Ernest through `ern_lexemes:lexed/1`, the tools' helper over `ern_lexer` in `tools/ern_lexemes.erl`. Each qualified name of the library in the block is a link, read through the block's own `use`s.
  - It marks a transcript's inputs and output and a diagnostic's carets.
  - It decides the buttons each block gets by its document's tests: the guide tests' grouping, Copy alone, or a module page's signature and examples.
  - It reads the types a page's code declares, whose members no name of the page links to.
- `Site.Links` makes a citation a link, the log's *Title* among them, as `Citations` reads it in `tools/citations.ern`. `tools/documents.ern`, which lists the sections cited, and the documents test read citations through `Citations` too. `Site.Links` makes a qualified name in backticks a link as well. It leads a link the source writes for GitHub to the site's page of its target, and anchors a document's headings, by number or by GitHub anchor.
- `Site.Check` reads every page written back, and gives the sitemap every page's address. It refuses a site with an internal link that leads nowhere, a page's, an anchor's, an asset's or an icon's, naming each with its page. It also refuses a site with a link whose fragment `libs/uri` cannot decode. It reads a page's attributes as bytes, which are HTML's characters, and the host's search for them costs a fraction of the run.

## Tests

`make test-full` runs every kind below but the last subsection's; the targets, the light `make test` among them, are [`development.md`](development.md)'s.

### The code and the programs

- **Unit tests**: EUnit under each root's `test/` in `src/`, one function per behavior, each citing what it tests; `make sections` lists the report sections none cites.
- A test runs a program as the runner does with `ern_program:run/3`, in `src/runtime/test/`, which the emitter's tests, the runtime's suites of programs, `ern_supervisor_tests`, `ern_restart_tests`, `ern_reaper_tests`, `ern_system_module_tests` and `ern_terminating_tests`, and the library's share.
- **Golden files**: `test/fixtures/emitted` holds the Erlang emitted for each program `golden_names/0` lists, from `test/fixtures/programs` and the examples `hello` and `services`, compared as text. `test/fixtures/target` holds the two expectations the emitter did not write, for `hello` and `counter`. Both name a call into the standard library by its position there.
- **Programs**: `test/ern_integration_tests.erl` builds and runs the programs of `test/fixtures/programs`, and the examples `hello` and `remote_counter`, comparing their output with `test/fixtures/outputs` as a multiset of lines. Programs that need input, a file or a client run under tests of their own in the same file.
- The same file tests the signals, the streams, `Os`, and that every library's build has its source (`library_builds_test`). Its helpers serve `test/ern_manual_tests.erl`, which holds the manual pages to §11, and `test/ern_install_tests.erl`, which installs into a scratch prefix and from the release archive.
- `test/ern_measure_tests.erl` holds that `make bench`'s measuring machine reaches every function of the library.
- **The corpus**: `ast_coverage_test` holds that the examples, the programs, the standard library and the libraries use every AST record, and the checker's tests type-check every example and program.
- **Calls**: `test/ern_xref_tests.erl` (`make xref`) reads, by the host's xref, the calls of the toolchain's own Erlang, its shims and the compiled standard library, shell and libraries. It holds each call to a function that exists, and each call between two of the toolchain's applications to their order (*The pipeline*).
- **Generated programs**: `test/ern_grammar_programs_tests.erl` derives programs from Appendix A, read by `test/ern_grammar.erl`. `test/ern_typed_programs_tests.erl` generates well-typed programs and runs each against an interpreter. `src/runtime/test/ern_laws_tests.erl` holds the standard library to its laws on drawn cases ([`soundness.md`](soundness.md)).

### The documents

- **Documentation**: the CLI's tests hold `docs/module_doc_template.md` equal to `ern doc`'s page for `test/fixtures/programs/template.ern`. `src/runtime/test/ern_doc_tests.erl` checks the documentation of the template, `src/stdlib/` and `src/libs/`.
- **The examples**: `ern test` is their one checker. `make test-library` runs it over `build/stdlib`, `build/libs` and `build/tools`. `ern_doc_tests` runs it over a build of the template and over the prelude's page, whose examples it writes into a module's doc block, since no `.erc` holds them.
- **Style**: `test/ern_style_tests.erl` checks `docs/code_style.md`'s tested rules, `ern format`'s layout over every module and every Ernest block of the report and the guide, and the Emacs mode's word lists against the lexer and the parser.
- **Citations**: `test/ern_docs_tests.erl` (`make test-docs`) resolves every section citation. It holds the contents lists equal to the headings, and a list that lives in two places to its other place, where that is cheap ([`development.md`](development.md)'s *Lists in two places*). It checks the backticked paths of the documents that say where things are, and the paths the toolchain's comments name. It and the style tests read the repository through `test/ern_repository.erl`.
- **The site**: `test/ern_site_tests.erl` runs the generator over `test/fixtures/site/tree/`, each document standing at the path of the one it plays, and over an export of HEAD too. It runs `make site`'s refusals. It holds:
  - the generator's pages to `test/fixtures/site/expected/`, the assets' digests aside;
  - the gathered icons to their files;
  - the qualified names' and the log's links to their targets;
  - the build's check to refusing a link and an anchor that lead nowhere;
  - each template to the tokens `site/templates/README.md` lists.
- `ern_tour_tests` runs the homepage's example, `site/example.md`, on two nodes. `test/ern_site_shell_tests.erl` pastes every block the site's pages offer the shell into a bare `ern shell` through the pseudo-terminal's harness, and holds `site/unrunnable.md`, which the generator reads, to those it cannot run.
- **The guide and the report**: `test/ern_guide_tests.erl` compiles every `ernest` block, runs every program a console shows, checks every `ernest-rejected` block's error, and replays every shell session, in the guide, the report and the README. It checks `docs/diagnostics.md` the same way.
- **The blocks checked**: each test that checks a document's fenced blocks records each block as it reads it in its record, `build/checked/<test>.txt` (`ern_helpers:record_checked/3`). `make unchecked` (`tools/documents.ern`) lists each code block of the report, the guide and the tour that no record names. What a record holds is the recorder's comment's, and when one is read as naming none is the target's in [`development.md`](development.md).

### Nodes, the shell and waits

- **Nodes**: `test/ern_nodes_tests.erl` runs real nodes on one machine, each an `ern run --config-dir` of its own, its streams read by a watcher registered under the node's directory. Its programs are under `test/fixtures/peers/`, beside `ern_peers_host.erl`, and `harness.ern` there holds the time each of their waits is given, the harness's `ern_harness:wait_ms/0`, which a test holds equal. The harness the tests that run nodes, shells and programs share is `test/ern_harness.erl`: a node's start, its streams' watcher, its configuration directory and the steps a test counts.
- **Deployment**: `test/ern_deployment_tests.erl` runs the deployment guide through the same harness, its consoles, its section 8, and each line its sections 7 and 5 quote (`catalog_test`).
- **The shell**: `test/ern_shell_tests.erl` runs sessions in line mode and under the pseudo-terminal, and `test/ern_terminal_tests.erl` drives §12.1's keys, the terminal's restoration and `snake`. Both reach the harness through `test/ern_pty.erl`, which runs the Ernest program `test/fixtures/pty/pty.ern`, built by `test/Makefile`'s `pty` target, the command under `Os.startTerminal`.
- **Waits**: no busy loop. A test sleeps to wait for something only where no other way is reasonable, which is rare, with its reason beside it. A wait that is a time bounds an absence, with its reason beside it (CLAUDE.md, *What the user wants of Ernest*; the log's *Every Busy Loop Taken Up*). `src/runtime/test/ern_waits.erl` holds the waits the tests share, each read from what the host reports.
- **Helpers**: `src/runtime/test/ern_helpers.erl` holds the other helpers the tests share, among them:
  - a module loaded from text and unloaded, a unit out of the code table among them;
  - a mailbox's messages of one tag;
  - the side of an Either;
  - a run's options that let its standard output go;
  - a process of another node;
  - a document's fenced blocks with the record of those a test checks (*The documents*).
- **Steps**: a test that states its steps, of nodes, the shell, the terminal or the integration, runs through `ern_harness:nodes_test/2` or `counted_test/2`, which keep its count of steps in its process's dictionary. A test fails past its count or short of it.

  Each wait of the harness's takes a step as it runs (`ern_harness:step/1`), in `ern_harness`, `ern_deployment_tests`, `ern_integration_tests`, `ern_pty` and `ern_machine`. The waits are for a node's line, its end, what it said, a command's or a bare `erl`'s run, a build, a terminal session's expect and its end, and a socket or a machine.
- **Alone**: `make test`'s roots, the flake hunt and the areas whose tests run one after another take their tests from `src/runtime/test/ern_eunit.erl`. Each test function runs in a process of its own and is begun in the run's directory, so that a test ended at its time limit ends no other. A generator's tests share its process.

  The areas whose tests run side by side take the same tests in lanes, as many as the host has schedulers (`ern_eunit:side_by_side/2`). Each lane takes the next test as its own ends and gives it a process of its own, each of a generator's tests among them. `test/ern_guide_tests.erl` does so too for each example of the guide, the report and `docs/diagnostics.md` that loads nothing into the test's node.
- A module compiled from a root's `test/`, a wait's helper among them, stands in that root's `test/` under `build/`, so it ships with no installation and is outside a development build's code digest (`tools/install.sh`, `ern_tree:own_code/0`).
- **The Emacs mode**: `make test-emacs` runs the tests under `editors/emacs/test/` ([`design/emacs_mode.md`](design/emacs_mode.md)).

### Outside `make test-full`

- `make load` runs [`memory_checks.md`](memory_checks.md)'s loads: `test/ern_load.erl` runs each program under `test/fixtures/load/`, and the shell under a session it writes.
- `make bench` is the measuring machine. `test/bench/ern_bench.erl` sets `test/fixtures/bench/bench.ern`'s operations beside Erlang's, and `test/bench/ern_measure.erl` every function of the library beside the host's.
- `test/bench/ern_nodes_costs.erl` measures the costs between two nodes of `test/fixtures/peers/`, and `test/bench/ern_code_costs.erl` the costs of code that crosses, through `test/fixtures/bench/ern_code_probe.erl`.
- `make service` runs `test/ern_service_tests.erl`, a program under the host's service manager.
- `make flakes` is the flake hunt. `tools/flakes.ern` starts a host for each part of the split suites beside busy loops, relays the lines the hosts write and says what they found. In each host `src/runtime/test/ern_flakes.erl` runs the part's tests round after round, and its EUnit listener writes each test that does not pass to `build/flakes/`.
- `make test-browser` runs `test/ern_browser_tests.erl`. A headless Chrome over its DevTools protocol reads the fixture's pages, which OTP's `httpd` serves. The shell panel's session runs on a stub of the server's client at `/shell/client.js`, `test/fixtures/site/client.js`. The stub has the client's interface, and the test sets its states.
