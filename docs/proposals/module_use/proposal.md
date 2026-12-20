# A module named by its last segment

Status: ready, 2026-12-20, the plan's item 325 (the log's *A Module Named by Its Last
Segment*). Its six decisions were made with the user that day (*Decided*), and it was read
against its owners that day (*What changes*). The report states it since that day (the
log's *The Report's Sentences for `use`*), and holds where the two differ. Nothing of it is
built yet.

## The question

A name from another module is written in full (§4.2). There is no `import` and no alias:
the log's *Names Stay Qualified, Without Import or Alias* (2026-09-25) weighed one file,
`shell.ern`, which names its own children. It also named what would reverse it: "the
prefixes spreading past a module that composes its own children, until ordinary code is hard
to read for them; the form would then be the alias, never an import."

Packages spread them. A package owns its namespace (§11.9). So a caller writes three
segments for each module of a package that has several. Names of three segments that end in
a function or a value, counted on 2026-12-20, in code and in comments apart:

| Checkout | In code | In comments |
|---|---|---|
| ernest-libsodium | 46, in its 7 example programs | 1,574, nearly all in the examples its pages give a caller |
| ernest-epx | 41, 35 of them in the 2,019 lines of its examples | 97 |
| ernest-httpd | 3 | 57 |
| Ernest's `src` | 58, 53 of them `Unpack.Rules` | 1 |

The evidence is the shape §11.9 gives every caller, shown in a few hundred lines of the
projects' own examples. It is no body of programs, and a count decides nothing (principle
5). Ernest's 53 are `Unpack` naming its own child, the case of 2026-09-25. An example in a
doc block compiles as a module of its own (§11.2), and most name their module once or twice,
so most of the 1,574 stay whole under the style rule (*Decided*, 4).

Five lines that seal and open a message write `Libsodium.SecretBox` four times. The package
cannot fix that itself: §11.9 puts its 52 modules under `Libsodium`, and one module of all
their functions would be worse.

## What one writes

```
use Libsodium.SecretBox

fn hello() : Option(String) = {
    let key = SecretBox.randomKey();
    let nonce = SecretBox.randomNonce();
    let sealed = SecretBox.seal(String.toUtf8("hello"), nonce, key);
    Option.andThen(SecretBox.open(sealed, nonce, key), String.fromUtf8)
}
```

## The design

1. **A `use` names a namespace, and its last segment stands for it.** `use
   Libsodium.SecretBox` makes `SecretBox.seal` name `Libsodium.SecretBox.seal`. It covers a
   function, a value, a type, an alias and a constructor alike, and a module under it, as a
   first segment does (§4.2). The target is a namespace §4.2's lookup finds, a module's or
   a directory's, `Libsodium.IpCrypt`.
2. **A `use` gives no name of its own.** A module reads the same in every file that uses
   it, so its page, a search and the reader agree on it.
3. **No name comes in unqualified.** A `use` names a namespace and never a declaration:
   `use Libsodium.SecretBox.seal` is refused.
4. **The uses stand first**, after the module's doc block and before every declaration, so
   a reader finds them at the file's head. A `use` covers the whole module. `export use` is
   refused, since a `use` is its module's alone.
5. **A target is written as any qualified name is**, in its shortest resolving form from the
   module's namespace (§4.2), resolved without the uses, its own among them. So the order of
   the uses changes nothing.
6. **A file has one spelling of a name.** With the `use` standing, `Libsodium.SecretBox.seal`
   is longer than its shortest resolving form. §4.2 already refuses it, and its help names
   `SecretBox.seal`.
7. **A `use` that shortens nothing is refused**, as a form that can have no effect is
   (principle 3). That covers `use Io`, and `use Top.Shell.Command` in `Top.Shell`, where
   `Command` already names it. A `use` of the module itself is refused too.
8. **Two uses of one last segment are refused**, as two declarations of one name are. A
   `use` of each one's parent tells them apart: with `use A.B.C` and `use X.Y.Z`, the two
   modules named `D` are `C.D` and `Z.D`. The refusal's help writes the two uses. Where the
   parents share a last segment too, the step goes up again, and a namespace at the root is
   written whole.
9. **A `use` is nearer than any module.** Its last segment is looked up before §4.2's walk
   outward, so it hides a module of that name, as the nearer namespace hides the farther.
   A name unknown under the target that the hidden module holds has a help that names both:
   `help: Box here is Libsodium.Box, which this module's use names; drop the use to reach
   the root's Box`. No `use` hides a taken namespace, since no segment of a module's
   namespace is a taken one (§4.2).
10. **A `use` is a dependency.** The module depends on the target as on any module a
    qualified name names (§11.1), whether or not the module uses it. An unused `use` is
    accepted, as what is only unused is (principle 3).
11. **Nothing of a `use` reaches the run.** Every name resolves whole before the check, so a
    canonical form and its hash are what the module would have without the `use` (§8.7).
    A trace, a site, a diagnostic's message and `ern doc` print names whole, as now
    (§11.4, §11.5). Code that a diagnostic writes takes the shortest resolving form where
    it stands (§11.5), so in a file with the `use` it writes `SecretBox.seal`.
12. **At the prompt a `use` is the session's**, as a declaration is (§11.2's **Inputs**),
    and covers later inputs. A later `use` of the same last segment replaces it, as a later
    declaration of a name does. An input that begins with `use` is read as one that begins
    with `type` is. `:browse SecretBox` and completion after `SecretBox.` read the `use`.
    `:bindings` lists it, and `:forget SecretBox` forgets it, as each does a declaration.
13. **An example in a doc block sees the uses of the module it is compiled in.** An example
    compiled in a module of its own sees none, and may write its own before its
    declarations, since its declarations are the run that parses as a module's (§11.2). A
    private declaration's example, compiled inside its module, has the module's uses and
    writes none.
14. **A `use` and a type of one name stand together**, as a type and a module of one name
    already do (§4.2, **Type members**). With `type SecretBox` and `use
    Libsodium.SecretBox` in one file, `SecretBox.seal` is the use's, and `fn SecretBox.+`
    declares a member of the type.

## What the siblings do

| Language | Form | Its default name | Renaming | Unqualified names | The full name without the form |
|---|---|---|---|---|---|
| Java | `import javax.crypto.Cipher;`, a class, then `Cipher.getInstance(...)` | the last segment | none | `import static`, and `*` | yes |
| Go | `import "golang.org/x/crypto/nacl/secretbox"`, then `secretbox.Seal(...)` | the package's name, by convention the last segment | `import sb "..."` | `import . "..."` | no: every package used is imported |
| OCaml | `module SB = Lib.SecretBox` | none: a name is always given | the only form | `open Lib` | yes |
| Gleam | `import gleam/io`, then `io.println` | the last segment | `import gleam/io as out` | `import gleam/option.{Some, None}` | no: every module used is imported |
| Elixir | `alias Foo.Bar`, then `Bar.f()` | the last segment | `alias Foo.Bar, as: B` | `import Foo` | yes |
| Standard ML | `structure SB = Lib.SecretBox` | none: a name is always given | the only form | `open Lib` | yes |
| Rust | `use std::io;`, then `io::stdin()` | the last segment | `use std::io as x;` | `use std::io::stdin;`, and `*` | yes |
| D | `import io = std.stdio;`, then `io.writeln(...)` | none: a plain `import` brings the names in unqualified | the only qualified short form | `import std.stdio;`, the default | no: every module used is imported, by `static import` for the full name |
| Erlang, the host | none: a module's name is one flat atom, `lists:map` | none | none | `-import(lists, [map/2])` | yes |

Five of the eight name a module, or Java's class, by its last segment unless a name is
given. OCaml, Standard ML and D give a module a short name only by renaming it. This
proposal takes the last segment alone, as Java's single-type import does, with no renaming
and no unqualified names.

Rust's book makes this form its idiom for a function: "Specifying the parent module when
calling the function makes it clear that the function isn't locally defined while still
minimizing repetition of the full path." For a struct or an enum it brings in the item
itself, and says "There's no strong reason behind this idiom." Ernest keeps the module at
every name, a type's too (principle 3).

At the design's edges they differ:

- **At the head (point 4).** Java and Go require imports before every other declaration.
  Elixir, Rust and D let one stand anywhere, even inside a function.
- **The target (point 5).** D's spec says "the order in which ImportDeclarations occur has
  no significance". D's targets are written from the root, "not considered to be relative
  to the module that imports them", and Rust's are relative to the current scope since its
  2018 edition. A `use`'s target is relative, as every qualified name in Ernest is.
- **One spelling (point 6).** After D's renamed import the full name is unknown, "std is
  undefined", so the short name is the file's only spelling.
- **Two of one name (point 8).** Java, Go, Gleam and Rust refuse two imports of one name. D
  refuses a name used unqualified that two imports bring in. Java then writes the second
  class whole, beside an imported `java.util.List` the other as `java.awt.List`, and Go,
  Gleam, Elixir and Rust rename one. A `use` of each parent tells them apart without a name
  of the writer's.
- **Hiding (point 9).** Java's import hides a type of the file's own package of that name.
  Go refuses an import whose name the package declares. D finds the module's own
  declarations before its imports, and its spec promises that "if a module C imports
  modules A and B, any modifications to B will not silently change code in C that is
  dependent on A". A `use` keeps the same promise (*Decided*, 2).
- **Unused (point 10).** Go refuses an unused import, Gleam, Elixir and Rust warn, and Java
  says nothing. Ernest has no warning, and accepts what is only unused (principle 3).

## The principles

- **1, least surprise.** The reader knows SML and OCaml, and both give a module a short
  name, `structure SB = Lib.SecretBox`. Asked to call a nested module at site after site,
  that reader writes a short name, so the full name surprises.
- **2, one way.** A `use` only shortens, and principle 2 keeps out a second spelling that
  only shortens. It enters by principle 2's second case alone: the reader predicts it. What
  the reader predicts is a name of the writer's choosing, and this form refuses that part.
  A rule that only refuses what the reader predicts is decided by principles 2 to 5, and the
  report states the departure (§0). Principle 2 decides it here: a module reads the same in
  every file (point 2), and a file has one spelling of a name, by §4.2's existing rule
  (point 6).
- **3, nothing invisible.** Each use still names its module, and the file's head says which.
  No name arrives unqualified.
- **4, simple to parse.** `use` opens a top-level declaration, read by its position, so the
  first token still dispatches.
- **5, small.** One declaration form and no reserved word. A program that writes no `use`
  pays nothing.

## Weighed and not taken

| Form | Why not |
|---|---|
| Names in full, as now | Every program that uses a package of several modules writes three segments at each call. |
| Unqualified names, an `import` or an `open` | A name no longer shows its module where it is used (principle 3), as the log decided on 2026-09-25. |
| A name of the writer's choosing, OCaml's form | Two files may name one module two ways, and `SB.seal` sends the reader to the file's head. |
| OCaml's form with the name required to be the last segment | It writes the name twice, `module SecretBox = Libsodium.SecretBox`. |
| The word `alias` | It already follows `type` for a type alias (§3.12), so one word would mean two things. |
| The word `import` | Erlang's `-import` brings names in unqualified, so the Erlang reader would predict the opposite. |
| A `use` of a module alone, never of a directory | Two modules of one last segment under directories that hold no module would have no `use` to tell them apart (point 8). |
| A suffix of a `use`'s target as a second spelling, `D.foo` and `C.D.foo` after `use A.B.C.D` | Two spellings of one name in a file, which §4.2's shortest form refuses (principle 2). A `use` of each parent gives the longer name alone. |
| A package that flattens its modules | §11.9 places a package's modules under its name. One module of libsodium's 52 would hold hundreds of functions. |
| A `use` anywhere in the file, as Elixir's alias | A `use` at line 300 would change line 10, which the reader has passed (principle 3). |
| A `use` in a block, covering the rest of the block, as Rust, Elixir and D allow | One name would have two spellings in a file, `SecretBox.seal` under the block's `use` and `Libsodium.SecretBox.seal` elsewhere, and `D.foo` two meanings (principle 2). The head would no longer say alone what a name means (principle 3). It can come later without breaking a program. |
| A `use` required for every nested module, as Go and Gleam require an import | One spelling in the whole program, but a file that names a module once pays a declaration for it, and two modules of one last segment (point 8) still need the full name. |
| A local `let seal = Libsodium.SecretBox.seal` | It works for a function today, but drops the module where the name is used, and no type or constructor can be bound so. |

## What changes

Read against each owner on 2026-12-20, by the session.

- **The language report.**
  - §2.2: the module's doc block stands before the first `use`. A doc block directly before
    a `use` documents nothing and is an error, as a doc block anywhere else is.
  - §2.4: `use` joins the words read by position, at the start of a top-level line.
  - §4.2: a paragraph, **Uses**, of points 1 to 10 and 14. **Qualified lookup** looks a
    first segment up among the uses before it walks outward. "There is no export list and
    no `import`" becomes "There is no export list, and a name of another module is never
    written unqualified." "A module is hidden by a module of its namespace alone" gains the
    `use`.
  - §5.6: a fill's namespace may be a use's name, `Operations(..SecretBox)`, since a fill
    names a namespace as a qualified name does.
  - Appendix A gains `Program = { Use } { Declaration } .` and `Use = "use" typename { "."
    typename } .` Appendix F gains an entry, **use**.
  - §0, §8.7, §9 and Appendix H do not change. "Use site" stays in §0, §4.2 and §5.6: the
    report writes the form in code, `use`, as it writes `type` beside the word type.
- **The toolchain report.**
  - §11.1: a module depends on a use's target. The `.erc` records the target among the
    qualifiers it resolved, so a target that would now resolve elsewhere recompiles the
    module, as any qualified name does.
  - §11.2: point 13 in the paragraph on a doc example.
  - §11.5: the help of point 9. Point 11's sentence on code a diagnostic writes holds as it
    stands. An alias as a first segment is refused only where no `use` holds the name,
    which follows, since the name is then a namespace.
  - §11.6: `ern format` writes the uses one to a line, in the order written, with no blank
    line between them and one after the last.
  - Appendix I gains a code for each new refusal.
- **The shell report.** **Inputs** reads `use` as it reads `type`. **Scope** looks a first
  segment up among the session's uses before it resolves at the root. **Printing** prints a
  `use` as written. `:bindings`, `:forget`, `:browse`, `:doc` and completion read it.
  `:browse` of a namespace that holds no module, a directory's, lists the modules under it.
  `:load` and `:reload` take a module's whole namespace, and a `use` does not reach them.
- **The library and runtime reports** do not change.
- **The help for `import` and `open`.** It now says there is none (§11.5's table). Where a
  qualified name of two segments or more follows the word, the help writes the `use`:
  ``there is no `import`: write `use Libsodium.SecretBox`, and `SecretBox` then names it``.
  Anywhere else it stays as it is. `alias` with such a name after it, at the start of a
  declaration, has the same help, ``write `use Libsodium.SecretBox` ``.
- **The code.** The parser (`ern_parser.erl`), the resolver (`ern_resolve.erl`), the
  formatter, the shell's input reader, its scope and its completion, the compiling of
  `ern doc`'s examples, the Emacs mode and the site's highlighter
  (`tools/site/code_block.ern`). The resolver holds a name to its shortest form only within
  the writer's own tree (`held/4`), so point 6 extends it to a name a `use` shortens.
- **The guide.** Its section on modules (`guide/language.md`) teaches the `use` where
  `main.ern` names `Shop.Order` at three sites, which the style rule then writes `use
  Shop.Order`. Its paragraph on `export` loses "There is no `import`". `guide/style.md`
  gains, beside its paragraph on how a module reads top-down: "A `use` names a nested
  module that the file names at more than one site, and one named once is written whole."
- **The packages.** A file without a `use` means what it meant, so nothing breaks. Each
  project's session adopts it at its own release.
- **The documents.** `docs/architecture.md`'s row for resolution, `docs/design/shell.md`'s
  session maps, `docs/design/emacs_mode.md`, `docs/design/site.md`, where a code block's
  qualified names link through the block's own uses, `docs/code_glossary.md`'s group for
  the checker, which gains **Use**, and the catalog `docs/diagnostics.md`. The fixture
  `test/fixtures/programs/modules/main.ern` says "there is no import" in a comment.
- **`docs/soundness.md` does not change.** A `use` is gone once names resolve, and the
  argument reads resolved names.
- **The log.** *Names Stay Qualified, Without Import or Alias* (2026-09-25) is marked
  reversed by the entry that records this proposal. Nothing in `docs/known_issues.md` or
  `docs/language_feedback.md` touches it.

## The cost

The resolver looks up a qualified name's first segment among the uses before it walks
outward, one lookup in a map. The run pays nothing (point 11).

## The cold reading

The grammar and a rule of §4 change, so the report's sentences had one cold reading before
the code started, on 2026-12-20 (the log's *The Report's Sentences for `use`*).

## Decided

1. **The word is `use`**, decided with the user on 2026-12-20, as recommended. It is read by
   position as `type` is, and is Rust's word for this form. `alias` already belongs to a
   type alias. `import` was the strong rival, since Java, Go and Gleam spell this very form
   so. But principle 1's reader knows Erlang, whose `-import` brings names in unqualified,
   and SML and OCaml, which have no `import`. The shell and a file now answer `import` with
   the help that there is none (§11.5), and `use` keeps that help true.
2. **A `use` hides a module of its name** (point 9), and is not refused, decided with the
   user on 2026-12-20, as recommended. A refusal would let a new module of the program, or
   a library a later release adds, break a file that never named it. With the hiding,
   nothing outside a file changes what its `use` names, so a reader learns it from the
   file alone (principle 1). Its one silent case takes the writer's own edit: a file that
   names its own `Box.f` gains `use Libsodium.Box`, and both modules hold an `f` of one
   type.
3. **The help for `import` and `open` writes the `use`** where a qualified name of two
   segments or more follows the word, as *What changes* says, decided with the user on
   2026-12-20, as recommended. A refusal names what to write (§0), and one who writes
   `import Libsodium.SecretBox` wants what `use` gives. The help stays, since a first
   reader meets `import` in the first minute (the log's *Erlang's Spellings in the Guide,
   and Import at the Prompt*, 2026-11-29). The parser cannot tell a module from a type, so
   `import Libsodium.SecretBox.Key` is told to write a `use` that point 3 then refuses, a
   second step that names its own fix.
4. **A file writes a `use` for a nested module it names at more than one site**, and
   writes one named once whole, decided with the user on 2026-12-20, as recommended. It is
   the bar `guide/style.md` sets for a type alias, a shorthand earned by repetition. A
   `use` for every nested module would cost a line at the head for a single call, and two
   modules of one last segment would still need the full name. A search for
   `SecretBox.seal` finds `Libsodium.SecretBox.seal` too, since a `use` renames nothing.
5. **A collision is answered by a `use` of each parent** (point 8), and a `use` names a
   directory as well as a module, decided with the user on 2026-12-20, as recommended. Two
   modules of one last segment then read alike, `C.D.foo` and `Z.D.foo`, each a suffix of
   its whole name. Java writes the second whole, and Go, Gleam, Elixir and Rust rename one.
   A longer suffix written beside the short name, `C.D.foo` beside `D.foo`, would give one
   name two spellings in a file. A `use` of a module alone, as an earlier draft had it, left
   a collision under directories with no answer but the whole name.
6. **`alias` before a module's name has the help that writes the `use`**, as `import` and
   `open` have, decided with the user on 2026-12-20, as recommended. `alias
   Libsodium.SecretBox` is Elixir's spelling of this form, and Elixir's own `use` is a
   macro. Of the readers this form surprises, the Elixir reader was the one left without a
   help.
