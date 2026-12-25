# Code style

The repository's own rules for every language it is written in, and for its Erlang, its C and its own Ernest, the shims of its libraries among it. This file also says where they differ from widely accepted guides. For Erlang the guides are Ericsson's *Programming Rules and Conventions* (Eriksson, Williams and Armstrong) and Inaka's *Erlang Coding Standards & Guidelines*. What a program written in Ernest looks like is [`guide/style.md`](../guide/style.md)'s, installed with the guide; the repository's Ernest follows it too.

Where the guides and this file differ, this file holds. A guide serves the reader and is not a law: a rule a test checks holds always, and where another would make the code read worse, judgment goes first. `test/ern_style_tests.erl` checks what is marked *(tested)*, and `test/ern_docs_tests.erl` what a user reads. The names that recur across the modules are [`code_glossary.md`](code_glossary.md)'s, read when a concept is named.

## Every language

A name in the Erlang and the C is chosen as [`guide/style.md`](../guide/style.md) says the standard library chooses one, and spelled as each language spells a name, `parse_module` in Erlang. The guide's rules of form, a function on one screen and a module with one job among them, hold for the Erlang and the C too. The repository adds these:

- A step of indentation is four spaces, and no file holds a tab, but a Makefile *(tested)*.
- A line of code is at most 100 characters; prose in markdown may be longer, and so may a line a command wrote, quoted under it in a block *(tested)*.
- A paragraph of a tracked document is at most 150 words, a list item among them *(tested)*. `tools/words.ern`, given 150, lists those past it, and the test holds the ceiling. The log and the proposals are left out, as the listing leaves them.
- A block of commands in a document is shell a reader can paste: a comment beside a command begins with `#`, and so does each line under it that carries the comment on. A tree of files, which no one runs, is annotated bare *(tested)*.
- A name in a namespace shared with other code carries the repository's name: an Erlang module begins `ern` *(tested)*, an Emacs Lisp symbol `ernest-`.
- The spelling test reads every tracked file of text but a proposal under `docs/proposals/`, a vendored file, `THIRD_PARTY_LICENSES` and `LICENSE` *(tested)*. A quotation keeps its author's spelling, and a name of the host's its own, `-behaviour`.
- `Acc`, for what a fold carries, is an abbreviation the report writes, beside the host's the guide allows.
- A repeated form becomes a helper where its copies must agree, so that a change to one is a change to all, and stays written out where each site may change alone. No count of sites decides it.
- A record names what it holds, as the guide says of a type: `#emit_context{}`, not `#cx{}`. A function that gives a value made so is a past participle, `armed`, `held`.
- In Ernest a value changing through a function is bound again under its name (report §4.6). No variable's or function's name ends in a number *(tested)*. [`guide/style.md`](../guide/style.md)'s *What the standard library does* says both for every program. In Erlang, which binds a name once, such a value is numbered, `Env1`, `Env2`, a numbered name is nothing else, and past two steps the function is split.
- A comment says why and cites the report section the code implements, `%% Report §8.4: ...`, `// Report §11.2: ...`; the names say what it does.
- A comment names no MVP, milestone, plan item, review finding or date, in the code and in a test, since each points into a document that deletes it. It cites the report's section, a design note's, and the log entry by its title where the history matters, and a regression test still says it is one *(tested)*.
- What a user reads names no step of the plan, no MVP and no milestone *(tested)*. A user reads the report, the guides and the tour, and the doc blocks the manual pages are written from. A user also reads the strings of the toolchain's Erlang and the shell's Ernest, which hold what `ern` and the shell print.
- A comment is paragraphs as a document is. A blank comment line, `%%` or `//` alone, stands between them, and each says one thing. None is past 150 words, the ceiling a paragraph of a document has (above) *(tested)*. A module's header keeps what a reader of the module needs and points at the design note for the rest, which lives there. `tools/words.ern` lists the blocks past a hundred words for `make comments`, and the test holds them at the ceiling.

## Erlang

For the toolchain's Erlang under `src/`.

- **Every module is `ern_<thing>`**, `<thing>` unique across the repository and not repeating its application, which its directory names; a vendored file keeps its upstream name. A module compiled from Ernest is `ern@<namespace>`, the path with `@` for `/` (report §11.1): `src/stdlib/io.ern` is `ern@io`. The log's *One Token for the Project* says why.
- **One `-export` list at the top**, in the order the functions appear *(tested)*.
- **Every export is called**: by the toolchain's own code, by the code the compiler writes, or by a test, which stands in a module of its own and calls what it tests by its export. `make xref` holds it (`test/ern_xref_tests.erl`), with a short list of the exports the host calls by a name the code computes, each with its reason.
- **`-spec` on every exported function**, under `test/` as under `src/`. `erlc +warn_missing_spec` holds it in the toolchain's modules and the shims, and the style test in the tests' modules, whose tests EUnit exports *(tested)*. A type shared between modules is a `-type` of its owner.
- **Every `receive` that can wait is named by its function under its kind** *(tested)*. It is named in the module's `-receives` attributes, `-receives({own_process, [loop/1]}).`, which stand after its `-export` list and its includes. The reason is the deadlock look, which reads a process that waits in the toolchain's own Erlang as one that waits as Ernest waits (report §8.6). The kinds are [`code_glossary.md`](code_glossary.md)'s **Receives**. A `receive` with `after 0` waits on nothing and is named by none.
- **A shared record lives in `include/*.hrl`**, any other in its module. The only macros are the few constants that need a name.
- **Tokens and AST nodes are plain data**, records and tuples, never closures or ETS state. A value of more than three parts is a record, and so is a tuple of more than two that crosses modules: a positional tuple makes its reader count. A map whose keys are fixed is such a value, counted by its keys.
- **A precondition is `Cond orelse fail(...)` on one line**; two or more conditions are a `case`.
- **No OTP behavior for the toolchain's own processes, and no rebar3**; a callback module one of OTP's servers calls, a signal handler, is no such process. The log's *No OTP in the Toolchain* says why.
- **`make` compiles with `+debug_info -Werror`**: a warning is an error.
- **Tests are EUnit**, in a root's `test/` under `src/`, or in `test/` when they span roots. A test module is `<module>_tests`, or names what it tests, `ern_grammar_tests`. A test function tests one behavior, is named after it, and has above it a comment naming what it tests: `%% report §x.y`, or a document's path.

## C

The runtime's helper, `src/runtime/c_src/ern_exec.c`, is C99 and compiles with `-pedantic -Wall -Wextra -Wshadow -Werror` and `-D_FORTIFY_SOURCE=2`, under which the C library ends it where a call would pass a buffer's size or a descriptor set's.

## Ernest

For every Ernest source and every Ernest block of the report and the guide. The layout is `ern format`'s (report §11.6), which `make test` holds every source to and `make format` restores.

Of [`guide/style.md`](../guide/style.md)'s rules the style test holds its block rule *(tested)*. It also holds its pun, its request whose only field is its reply, its interpolation, its split of a long text and its `errorText` *(tested)*. It reads these five in the Ernest blocks of every document the paragraph listing reads too. In those documents' shell inputs it reads them all but the split. The repository adds these, which bind its own Ernest and no program's:

- **A name the report states changes only through the report**, and a new word that departs from the report's goes to the user first.
- **Every private function is called**: a top-level `fn` without `export`, in a module under `src/`, `tools/`, `examples/` or `tour/`, is named elsewhere in its file *(tested)*. The test holds it since the checker says nothing of a function that no code calls (report §0's principle 3).
- **A test that compares answers `Test.equal`**, over a tuple for several values, `Test.equal(#(rowsOf(region), resting(region)), #(["> a"], 0))`, and writes no failure text of its own. One that compares with a tolerance or a predicate answers `Passed` or `Failed` itself.

### Shims

How the standard library's and the libraries' operations stand on the host is the report's, Appendix E.0's rule 1 (`report/library.md`). It says where an operation is a shim of a host function and where it is Ernest around one. It says where an Erlang adapter closes the difference in the host's language, and where the operation is Ernest alone. The repository adds these:

- **An Erlang adapter written for what the Ernest costs has its numbers in the log.**
- **Whether a type's representation is the runtime's is a decision of its own**, recorded in E.0 and the log.
- **Write a shim with the upstream manual page open.** Carry its arguments, edge cases and the errors it returns and raises into the Ernest contract. A host function is exact only by its page: one whose page leaves unspecified what the contract states, the order it calls a callback in among it, is not exact, and Ernest closes the difference.

  The page is a source of truth, never of wording: the prose is ours, nothing is copied.

  A host module or function whose documentation is hidden is used only where decided with the user. These are decided:
  - `unicode_util`'s tables behind `Char` (the log's *Char Reads the Host's Tables*);
  - `unicode_util:spec_version/0`, the version of Unicode `tools/unicode_width.ern` holds its data to (the log's *The Decisions Before the Readers*);
  - `net_kernel:async_disconnect/1` where a node ends a connection (the log's *What a Peer's Worker Waits On*);
  - what the carrier's distribution module rests on, which `docs/design/nodes.md`'s *A node* lists.
- **No regular expression answers a fixed question in the runtime.** A shim that asks one thing of each value, a category, a literal's form, tests it directly.
