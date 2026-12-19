# Error codes

Status: built, 2026-12-20, the plan's item 320 of Milestone 0.15.0, decided with the user
on 2026-12-19 (the log's *An Example That Expects a Refusal* and *Error Codes, Decided*).
Report §11.2, §11.5 and Appendix I hold its rules.

## The question

An example cannot expect a refusal (issue 96). A library whose types promise a refusal, such
as a key with no equality or a constructor its module hides, holds the promise by hand, and a
change that breaks it passes every check. The user decided that an example's last line
`// refused: c` names the refusal the example expects, by a code and not by its message.

Ernest's diagnostics have no codes. The log's *Diagnostics* (2026-09-18) did not take them,
with `--explain` pages, which pay off at Rust's scale and cost a numbering scheme. This
proposal gives each refusal a code that a test can name and a reworded message keeps.

## What one writes

ernest-libsodium's `Secret`, with its promise held:

````text
/// A secret, which has no equality, so that no `==` compares one in time
/// that depends on it.
///
/// ### Examples
///
/// ```ernest
/// Secret.make(<<1>>) == Secret.make(<<1>>)
/// // refused: no-equality
/// ```
export abstract type Secret = Secret(Bytes)
````

A program that compares two secrets is refused with the code after the place:

```text
$ ern build main.ern
main.ern:4:5: [no-equality] `==` is not defined on Secret.Secret, an abstract type that derives no equality
```

`ern test` passes the example:

```text
$ ern test build
Secret
Secret.Secret example 1: refused
1 case, 0 failed
```

A change that gives `Secret` `derives equality` fails it:

```text
Secret.Secret example 1: failed: expected the refusal no-equality, and it compiled
1 case, 1 failed
```

## The design

1. **Every diagnostic has an error code**: the lexer's, the parser's, the checker's and the
   build's, at the prompt as in a build. Which refusals a test may name is then no judgment
   made at each site. A refusal of a job, such as `ern run: main.erc: compiled by ern
   0.14.0, ...`, is no diagnostic and has no code, and `// refused: c` never meets one.

2. **A code is a name**: lowercase ASCII words joined by `-`, saying what is refused, such
   as `no-equality`, `refutable-let` and `unreachable-clause`. A name reads in a test where
   a number needs a table, and a name needs no numbering scheme.

3. **A code names what the program did wrong, not a wording.** A message keeps its code
   when the report rewords it, and a help line does not split a code. The catalog,
   `docs/diagnostics.md`, has 378 entries, laid out to show each message. Entries whose
   messages differ only in the names and the kinds of thing they write share a code. So
   the five refusals of a name another module keeps private, `a type`, `an alias`, `a
   function`, `a binding` and `a constructor of ... a type`, are one code,
   `private-name`. So are two entries that show one refusal in a build and at the
   prompt.

4. **The code stands in brackets after the place**, `file:line:column: [code] message`.
   The reader finds it where the eye already lands, and a long message never pushes it off
   the line. A listing of first lines, a search of a build's output or an editor's list of
   errors, keeps it. The Emacs mode's pattern reads up to the column, and is unchanged.

5. **The report lists the codes** in a new appendix, a row each: the code and the section
   whose rule it names, in the order of the sections. The name says what is refused and
   the section states the rule, so a row says no more. §11.5 says that each diagnostic has
   a code of the appendix, and where the code is written.

6. **An example whose last line is `// refused: c`** is compiled and not run. It passes
   where the diagnostic it would fail with, its first, has the code `c`, and its line says
   `refused`, as `compiled` says what happened where nothing ran. An error before the
   promised refusal is the example's own, and fails it.
   - Where it compiles, it fails: `failed: expected the refusal no-equality, and it
     compiled`.
   - Where it is refused with another code, it fails with that diagnostic's line:
     `failed: expected the refusal no-equality, got 7:1: [unknown-name] message`.
   - Where `c` is no code of the appendix, it fails with the nearest code, found by
     §11.5's measure for a near name: `failed: no-equalty is no code; the nearest is
     no-equality`. Where none is near, the line ends at `is no code`.

   The case fails, and the run goes on, as a case's failure stops no other. `ern doc`
   shows the line as written, so a page's reader sees which refusal a type promises.

## What other compilers do

| Compiler | Codes | Where shown |
|---|---|---|
| Erlang | a term for each error, `{unbound_var, 'X'}`, which `format_error/1` words | not shown |
| OCaml | none for errors; a number and a name for each warning | `Warning 26 [unused-var]: ...` |
| Rust | numbers, with an `--explain` page each | `error[E0308]: ...`; a `compile_fail` doc example may name its code |
| GHC, since 9.6 | numbers | after the place, before the message, `error: [GHC-88464]` |
| TypeScript | numbers | `error TS2322: ...` |
| GCC, Clang | the option that turns a warning on | at the end, `[-Wunused-variable]` |
| LSP | a `code` field on each diagnostic, a number or a string | the editor's |

The reader of principle 1 knows Erlang and OCaml, whose errors show no code, so the code is
a departure that §11.5 states. That reader meets a name in brackets before the message in
OCaml's warnings, as Rust and GHC write their numbers.

## Weighed and not taken

- **Numbers.** A number is read through the appendix, and needs a scheme to give it.
- **`--explain` pages.** The report states each rule, and the catalog shows each refusal
  with a program that gives it. A page would be a third place.
- **A code that is listed and not printed.** The writer of a test would then search the
  appendix for a refusal's words.
- **A row that says what its code refuses.** It would state the section's rule a second
  time.
- **Each section's refusal naming its code where the section states it.** The list would
  stand scattered across the report, and `ern test` would have no one list to check a code
  against.
- **The code at the end of the first line**, as GCC writes it. Ernest's messages are long,
  so the code would stand far to the right, and wrap where the line does.
- **A code on a line of its own**, `= code: no-equality`. A listing of first lines would
  lose it.
- **Codes for the checker's refusals alone**, the ones a library's types promise. Which
  refusals a test may name would be judged at each site, and a diagnostic would come in two
  kinds.
- **The message matched in part**, by a prefix or a pattern. It still pins the wording.

## What changes

- **The report.** §11.5 gains two sentences: each diagnostic has a code of the new
  appendix, and its first line writes it after the place. §11.2 gains the paragraph of
  `// refused: c`, and its line `refused` among the lines that pass. The appendix is new, a
  row for each code.
- **The record.** `#diagnostic{}` gains `code`, and `ern_diagnostic:short/2` writes it.
- **Each place that makes a diagnostic names its code**, 331 of them, which
  [`places.txt`](places.txt) maps: 165 in the checker, 102 in the parser, 28 in the lexer,
  22 in `ern_bound`, and the rest in `ern_bitspec`, `ern_exhaust`, `ern_scope`,
  `ern_resolve`, the shell and the build. The build's other refusals are a job's, with no
  code.
- **A module lists the codes**, which a test holds to the appendix, as `ern_prelude` is
  held to §9.3. The test also fails a code the compiler makes that the appendix lacks, and a row
  that no entry of the catalog gives.
- **The catalog.** Each entry's heading names its code, and `make diagnostics` rewrites its
  printed errors.
- **The documents.** The guide's printed errors and the README's one.
- **`ern_examples`.** `split_result/1` reads `// refused: c`, and the case compares the
  code.
- **The tests that compare a printed first line.** Those that read the record's message
  stand.
- **The log.** *Diagnostics* (2026-09-18) gains its mark, reversed in part.

## Read against its owners

- **§11.2.** The example's paragraph gains `// refused: c`. "One without that line is
  compiled" becomes one without either line. An example that does not compile fails with
  its place, its code and its message, and the quoted `Stock.changed example 1` line shows
  the code. A case passes where its line says `passed`, `compiled` or `refused`.
- **§11.5.** The form `file:line:column: message` stands twice, and becomes
  `file:line:column: [code] message` at both.
- **§11.9.** The ending of a refusal of a module found nowhere quotes a whole first line,
  `main.ern:2:16: no module Epx ...`, which gains its code.
- **Appendix E.0 shape rule 6** is unchanged. The standard library's examples show calls,
  and each ends in `// => v` or is only compiled. A refusal the language makes is the
  report's to state and the catalog's to show.
- **§2.2 and §11.4** are unchanged: an example is still a fenced `ernest` block.
- **The guide.** Its paragraph on doc examples gains a sentence for `// refused: c`, and
  its printed errors gain their codes, as does the README's one.
- **The catalog does not hold every diagnostic.** Of the places that build a diagnostic's
  message from a literal, 199 have it in the catalog and 20 do not: 9 of the parser's, 6 of
  the checker's, 4 of the lexer's and 1 of `ern_bound`'s, three of them a message another
  place also makes. §11.4's refusal of a heading
  shallower than its doc block allows is not in it either, and the draft finds the rest.
  Each code is held to an entry, so the catalog gains one for each code it lacks.
- **A diagnostic that no program can give** guards against a defect of the toolchain's own.
  It is raised as the emitter raises its defects, and has no code.
- **The word.** In the report "code" means a program's code: the glossary's *code frame*,
  *code replacement* and *code table*, and §11.5's "Code that a diagnostic writes". So the
  report and the documents say "error code", and the report's glossary gains it. In the
  toolchain the field is `#diagnostic{}`'s `code`, and a variable that holds one is
  `ErrorCode`, never `Code`, which names loaded code; the code glossary gains the entry.
- **The shell** prints a refusal at the prompt as a build does, with its code. A startup
  input's file and line still stand before it (`docs/design/shell.md`).
- **The Emacs mode's** pattern reads up to the column and is unchanged, and its
  `*ern format*` buffer shows the diagnostic as printed.
- **The new appendix** gets the test that holds the list to it, whose comment cites it.

## The cost

- Every printed error grows by its code, about 15 characters.
- Nothing at run time, and nothing measurable at compile time: the compiler fills one more
  field.
- Most of the work is mechanical, but each name is a judgment. An agent drafts them
  from the catalog's headings, the session reads them against the scheme, and the user reads
  the list once, since an error's text is the user's.
- A library's example that names a code breaks where a later Ernest renames the code, as a
  test that calls a renamed function does.

## The decisions

Each for the user, one at a time:

1. A code is a name and not a number (point 2). Decided with the user, 2026-12-19.
2. A code names what the program did wrong, and entries whose messages differ only in what
   they name share it (point 3). Decided with the user, 2026-12-19.
3. Every diagnostic has one, and a refusal of a job none (point 1). Decided with the user,
   2026-12-19.
4. The code stands in brackets after the place (point 4). Decided with the user,
   2026-12-19.
5. A new appendix lists every code, a row each with its section alone (point 5). Decided
   with the user, 2026-12-19.
6. The example's lines (point 6). Decided with the user, 2026-12-19.

The build then runs in this order: the names drafted and read, the report, the code, and
issue 96's `// refused: c` last.
