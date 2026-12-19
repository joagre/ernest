# Error codes

Status: proposed, 2026-12-19, the plan's item 320 of Milestone 0.15.0 (the log's *An Example
That Expects a Refusal*). Nothing here is decided.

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

A program that compares two secrets is refused with the code at the end of the first line:

```text
$ ern build main.ern
main.ern:4:5: `==` is not defined on Secret.Secret, an abstract type that derives no equality [no-equality]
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
Secret.Secret example 1: failed: compiled, where the refusal no-equality is expected
1 case, 1 failed
```

## The design

1. **Every diagnostic has a code**: the lexer's, the parser's, the checker's and the
   build's, at the prompt as in a build. Which refusals a test may name is then no judgment
   made at each site.

2. **A code is a name**: lowercase ASCII words joined by `-`, saying what is refused, such
   as `no-equality`, `refutable-let` and `unreachable-clause`. A name reads in a test where
   a number needs a table, and a name needs no numbering scheme.

3. **A code names a refusal, not a wording.** A message whose words change with what it
   names keeps its code, and so does a message the report rewords. A help line does not
   split a code. The catalog, `docs/diagnostics.md`, shows 378 refusals, an entry each, and
   each entry gets one code. Two entries that show one refusal, in a build and at the
   prompt, share it.

4. **The first line ends with the code in brackets**, `file:line:column: message [code]`.
   The first line is the one a tool reads (§11.5), so the code stands there. The Emacs
   mode's pattern reads up to the column, and is unchanged.

5. **The report lists the codes** in a new appendix, a row each: the code, the section
   whose rule refuses, and what it refuses, in the order of the sections. §11.5 says that
   each diagnostic has a code of the appendix, and where the code is written.

6. **An example whose last line is `// refused: c`** is compiled and not run. It passes
   where the diagnostic it would fail with has the code `c`, and its line says `refused`.
   - Where it compiles, it fails: `failed: compiled, where the refusal no-equality is
     expected`.
   - Where it is refused with another code, it fails with that diagnostic's line:
     `failed: expected the refusal no-equality, got 7:1: message [other-code]`.
   - Where `c` is no code of the appendix, it fails with the nearest code, found by
     §11.5's measure: `failed: no-equalty is no code; the nearest is no-equality`.

## What other compilers do

| Compiler | Codes | Where shown |
|---|---|---|
| Erlang | a term for each error, `{unbound_var, 'X'}`, which `format_error/1` words | not shown |
| OCaml | none for errors; a number and a name for each warning | `Warning 26 [unused-var]: ...` |
| Rust | numbers, with an `--explain` page each | `error[E0308]: ...`; a `compile_fail` doc example may name its code |
| TypeScript | numbers | `error TS2322: ...` |
| GCC, Clang | the option that turns a warning on | at the end, `[-Wunused-variable]` |
| LSP | a `code` field on each diagnostic, a number or a string | the editor's |

The reader of principle 1 knows Erlang and OCaml, whose errors show no code, so the code is
a departure that §11.5 states. That reader meets a name in brackets in OCaml's warnings, and
GCC writes its own at the end of the line.

## Weighed and not taken

- **Numbers.** A number is read through the appendix, and needs a scheme to give it.
- **`--explain` pages.** The report states each rule, and the catalog shows each refusal
  with a program that gives it. A page would be a third place.
- **A code that is listed and not printed.** The writer of a test would then search the
  appendix for a refusal's words.
- **A code on a line of its own**, `= code: no-equality`. A tool reads the first line
  alone (§11.5), so the code would be lost to it.
- **Codes for the checker's refusals alone**, the ones a library's types promise. Which
  refusals a test may name would be judged at each site, and a diagnostic would come in two
  kinds.
- **The message matched in part**, by a prefix or a pattern. It still pins the wording.

## What changes

- **The report.** §11.5 gains two sentences: each diagnostic has a code of the new appendix, and
  its first line ends with it. §11.2 gains the paragraph of `// refused: c`, and its line
  `refused` among the lines that pass. The appendix is new, about 380 rows.
- **The record.** `#diagnostic{}` gains `code`, and `ern_diagnostic:short/2` writes it.
- **Each place that makes a diagnostic names its code**, about 370 of them. The checker's
  `fail` has 156 calls, the parser's 72, the lexer's `error_at` 30, `ern_bound`'s `fail` 27
  and the build's 18. Records made in place, the shell's, the resolver's and `ern_scope`'s
  hold the rest.
- **A module lists the codes**, which a test holds to the appendix, as `ern_prelude` is held to
  §9.3. The test also fails a code the compiler makes that the appendix lacks, and a row
  that no entry of the catalog gives.
- **The catalog.** Each entry's heading names its code, and `make diagnostics` rewrites its
  printed errors.
- **The documents.** The guide's printed errors and the README's one.
- **`ern_examples`.** `split_result/1` reads `// refused: c`, and the case compares the
  code.
- **The tests that compare a printed first line.** Those that read the record's message
  stand.
- **The log.** *Diagnostics* (2026-09-18) gains its mark, reversed in part.

## The cost

- Every printed error grows by its code, about 15 characters.
- Nothing at run time, and nothing measurable at compile time: the compiler fills one more
  field.
- Most of the work is mechanical, but each of 380 names is a judgment. An agent drafts them
  from the catalog's headings, the session reads them against the scheme, and the user reads
  the list once, since an error's text is the user's.
- A library's example that names a code breaks where a later Ernest renames the code, as a
  test that calls a renamed function does.

## The decisions

Each for the user, one at a time:

1. A code is a name and not a number (point 2).
2. A code names a refusal, one to each entry of the catalog (point 3).
3. Every diagnostic has one (point 1).
4. The first line ends with it in brackets (point 4).
5. A new appendix lists every code (point 5).
6. The example's lines (point 6).

The build then runs in this order: the names drafted and read, the report, the code, and
issue 96's `// refused: c` last.
