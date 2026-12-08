# A type with no constructor

What each file here is, and which is current. The plan's item 243.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | the question, what one writes, the design in fourteen points, the texts, the report's sentences, the guide's paragraph, what stops building, what the rule does not hold, what was weighed and not taken, and the three points decided | current; it matures: taken in principle on 2026-12-07, read against its owners and read cold on 2026-12-08, its three points decided that day |
| `probes/bare.ern` | `type Feature` with no `=` | `ern build bare.ern`: refused today, `` expected `=` `` |
| `probes/wrapper.ern` | a `receive` in a function `receiving Feature`, over `type Feature = Feature(Never)` | `ern build wrapper.ern`: builds |
| `probes/never.ern` | the same function `receiving Never` | refused by §6.8 |
| `probes/calls.ern` | a call in a list of a function whose result is the wrapper, and of one whose result is `Never` | the second alone is refused by §5.2 |
| `probes/cover.ern`, `probes/covered.ern` | a `match` on an `Either(Never, Int)` without `Left(_)` and with it, a `match` on a `Never`, and `==` on two | the first is refused as not exhaustive; the second builds and runs |
| `probes/own_never.ern` | a module that declares its own `Never` | the prelude's is printed `Prelude.Never` |
| `probes/boundary.ern` | foreign code that gives back the calling process as an `Address(Never)`, as an `Address(Feature)` and as a `Feature` | the first passes and the second faults |
| `probes/tag.ern` | today's tag, `export abstract type F32 = F32(Never)`, as a type argument no field holds | builds and runs |
| `probes/length.ern`, `probes/length_main.ern` | the guide's example over today's wrappers, two tags and a length, and a sum of meters and feet | the second is refused, `the types differ at Length.Meters and Length.Feet` |
| `probes/comment.ern` | a type with a line comment after its name, as `ern format` leaves it | its `=` opens the second line |
| `probes/run.log` | what each printed; `type T` at the prompt, which takes `= A \| B` as its second line; an input that opens with `=`; a type's name as a value; and the types `:browse Prelude` lists | 2026-12-08, the checkout at `4e22cc5a` |

## Read against its owners

Read on 2026-12-08. Each owner the proposal touches, and what it gains or loses when the item is built.

- **Appendix A.** `TypeDecl`'s `=`, its constructors and its `derives` become one optional group. `AbstractDecl` stands, and the prose refuses an abstract type with no constructor, as it refuses one that is not exported.
- **§2.4.** Stands: no word is added.
- **§3.1.** Its sentence that the empty type is `Never`, §3.7, is rewritten, and its "no type aliases" stands until item 244.
- **§3.5.** Gains the paragraph on the form, which takes §3.7's sentences on a type that unifies with itself alone, and the clause on a selector.
- **§3.6.** Stands.
- **§3.7.** Loses `Never`.
- **§3.8.** Its "has no constructors" is reworded, so that "a type with no constructor" is §3.5's alone.
- **§3.9.** Stands: it names no `Never`.
- **§3.10, §3.11, §4.6.** Stand. Each reads what a type holds, and such a type holds nothing.
- **§4.2.** Stands. A type with no constructor is exported or private as any type, and `Never` fills no namespace.
- **§4.3, §4.4.** Each gains its sentence.
- **§4.6.** Stands: its rules pick `Never`.
- **§5.2.** The result that makes a call known never to return is a type with no constructor.
- **§5.9.** Gains a sentence that a position of such a type is taken to hold a value. Read to the letter, its definition of a redundant clause refuses the `Left(_)` that the check requires on an `Either(Never, Int)` today.
- **§6.2, §8.1.** Stand, but for §6.2's citation of §9.1: their rules pick `Never`.
- **§6.8.** Its first paragraph is rewritten for every such type. Its second, on where `Never` is the mailbox type, stands, and so does its heading.
- **§8.4.** Gains that such a type matches no value, and its exception for an address foreign code was never given names every such type.
- **§9.1, §9.3.** `Never` moves from the first to the second.
- **§11.2.** Stands. Its rule for `Enter` makes `type T` a whole input, which changes what the prompt does with a second line that opens with `=`. A type declared again with other constructors is another type, as today.
- **§11.4, §11.6.** Stand: a type declaration stands whole, and `type T` is one line. §11.4 gains how a built-in type is written on the prelude's page, which writes `type Int` today.
- **§11.5.** Its line on §5.2's refusal names `Never` once, and follows. Its help for a type with no `compare` writes `derives compare`, which such a type does not take, and its list of the errors reported alone gains the refusal of `abstract`.
- **Appendix E.** Stands: no listing declares such a type, and each that names `Never` picks it.
- **Appendix F.** *`Never`*, *sum type* and *field selection* are rewritten, and *a type with no constructor* is a new entry.
- **Appendix H.** Gains the empty list. No form changes: `Never` is `{named, ['Never']}` built in and declared alike, by `ern_canonical:type_reference/2`, and the form's version stays 4.
- **`docs/soundness.md`.** Section 2's sentence that quotes §8.4 follows it, and section 3's grammar of types loses `Never`'s production and says why such a type has no value.
- **The parser.** `type_declaration/3` expects `=` today. `derives` after a declaration without `=` gets its text.
- **The checker.** `Never` is one of `ern_prelude:builtin_types/0`, kept as a foreign type that `is_builtin/1` tells apart, and moves to `declared_types/0` with its doc block. Of the eight sites that name `?NEVER` in `ern_typecheck.erl`, three test for it and rest on emptiness, `clause_mailbox/3`, `never_given/3` and `never_returning/3`; the five others make a variable `Never` or name the entry's and the initializer's mailbox, and keep it. `unfixed_mailboxes/2` reads a `receive` whose mailbox is `Never` by then, which is emptiness too.
- **The exhaustiveness check.** `ern_exhaust:complete/2` asks for a type's constructors only where a pattern names one, and a column that names none is not complete. A column of such a type is one of wildcards, so nothing changes.
- **The emitter and the runtime.** `ern_descriptor.erl` and `ern_emitter.erl` give `Never` the descriptor `never`, which `ern_boundary:matches/3` refuses and lets through as an address's. A declared type with no constructor takes it. Each `is_builtin/1` loses `Never`.
- **The interface.** A type's record lists its constructors, and takes none.
- **The shell.** The echo writes `type T` for every type today. `:browse` and `ern doc` write the declaration whole.
- **The formatter.** Lays out a declaration without `=`.
- **The Emacs mode.** Paints `type` and an uppercase name by rules that need no `=`. Its tests gain a case.
- **The standard library, the libraries, the examples and the tour.** No `.ern` in the tree wraps `Never` or declares a tag, searched for `(Never)`.
- **The guide.** §7.2 gains the paragraph on a tag, and §8.5's sentence that Ernest has no constructor for a foreign type is reworded. §6.5's "the type with no values" stands.
- **`guide/why.md`, the FAQ, the README.** No sentence names a type with no value.
- **`docs/diagnostics.md`.** Gains the refusals, by `make diagnostics`.
- **`CHANGES.md`.** 0.14.0's section says the form, that `Never` is declared, and what the prompt does.
- **The known issues.** The lines that name `Never`, a mismatch at a mailbox that §6.2 made `Never` and two spawned lambdas that hash apart, stand.
- **ernest-matrix.** Its six element kinds are `abstract` over `Never` and may become `type I8`, its session's to decide against 0.14.0.

## Read cold

Read on 2026-12-08 by one reader with the proposal, the report, `docs/soundness.md` and the guide alone, who ran its cases on the checkout over `Never` and over a wrapper. What came of it, each mended in the proposal:

- **§5.9's sentence was false.** It said that a clause at such a position is not redundant, and a second `Left(_)` is. It now says, in §5.9's words, that the position is taken to hold a value.
- **Two helps of today name what such a type refuses:** `derives compare` where `<` needs a `compare`, and `export abstract type` where an exported signature names a private type.
- **A built-in type is printed `type Int`** by `:browse Prelude` and on the prelude's page, a line that after the item reads as a type with no constructor. The second point decided.
- **The phrase fits a built-in type too.** It is now a term, defined in §3.5 and held by Appendix F, and each sentence that uses it elsewhere cites §3.5.
- **§3.5's paragraph carried §3.7's sentence whole,** three rules in one, of which "unifies with itself alone" is false of `T(a)`. It now says that the type stands for no other.
- **The guide's paragraph gave a reason that is false of a tag:** a type argument no field holds is not held, so a `foreign type` there binds nothing to its node. The paragraph now shows its declarations, and says of a foreign type only that foreign code makes its values.
- **The formatter opens a line with `=`** after a line comment that follows the type's name, and line mode and a startup file end an input as the prompt does. Point 13 says both, and the refused line has a help.
- **Sentences that stay.** The grammar stands at the head of §4 too. Appendix A's closing prose, §3.5's sentence on `derives compare`, §11.5's list of the errors reported alone, Appendix F's *field selection* and section 3 of `docs/soundness.md`, each now in *What the report gains*. Four sentences that pick `Never` were not listed in point 3.
- **A type's name as a value** is refused as an unknown constructor with no help. It gains one.

One finding did not hold: that today's answer of a `match` must be built on purpose once `Never` is declared. `ern_exhaust:complete/2` gives it unchanged.

Found sound: that no hash changes, read from a compiled unit's forms; the boundary, a selector, equality, a `Map`'s key, a service's message type and generalization over `Never` and the wrapper; a private type of another module as a mailbox type, whose constructors the interface carries; and the grammar, decided by one token.

## The report's sentences, read cold

The sentences were written in the report on 2026-12-08 and read there by a second reader, with the report and `docs/soundness.md` alone, who decided twenty-two cases from the text. It decided seventeen cleanly. What it found, each mended in the report and in the proposal:

- **§3.5's defining sentence fit a `foreign type T`,** which is a declaration without `=` too. It now says a `type` declaration.
- **Nothing said that `Void(Int)` is one,** for `type Void(a)`. §3.5 shows the form with a parameter and says "at any arguments".
- **The selector's rule was true of such a type and taken back a sentence later.** The rule now asks that the type has a constructor.
- **§3.5 said a rule of §5.2 and §9.6 again,** that a function that never returns may have a type variable as its result. It now says that such a type stands for no other.
- **A help of today writes a type's head,** ``declare `type Forest(a)` ``, which is now a declaration of its own. It writes ``declare `type Forest(a) = ...` ``.
- **Texts the report did not hold:** the help for an input that opens with `=`, now §11.2's, and the three other texts, now an item of §11.5.
- **Small:** §6.8's "as `Never` is" could be read of the function; Appendix H's "its constructor's reference" used the word in another sense; and §6.8 cited §8.6 for the entry process, where §8.1 says it.

Left as it is: §0's principle 3 names "a clause no value reaches" among what the compiler refuses, and §5.9 now requires one at such a type, which the log's *A Type With No Constructor's Three Points* decided. Three other sentences write a type's head as shorthand and stay true.

All three changed places of `docs/soundness.md` were found true, and no other sentence of it rests on `Never` being built in.

## For the build

The report's sentences, in `report/language.md`, `report/toolchain.md` and `docs/soundness.md`, stand in the working tree and are committed with the code that holds them. What the code needs, as the readings left it:

- **The parser.** `type_declaration/3` takes a declaration without `=`, its constructors the empty list. `derives` after one has the text of the proposal's *The texts*.
- **The prelude.** `Never` leaves `ern_prelude:builtin_types/0` for `declared_types/0`, `type Never`, with its doc block, and each `is_builtin/1` loses it. `ern_canonical`'s `?NEVER_FORM` stands: a prelude type is referenced by name.
- **The checker.** The three tests that rest on emptiness, `clause_mailbox/3`, `never_given/3` and `never_returning/3`, with the `receive` that `unfixed_mailboxes/2` reads at `Never`, hold of every declared type with no constructor, another module's among them. The sites that make a variable `Never`, or name the initializer's and the entry's mailbox, keep it. A type with no constructor has no selector. `abstract` on one is refused with the declaration errors that are reported alone, before the refusal of an abstract type that is not exported.
- **The emitter and the runtime.** A declared type with no constructor takes the descriptor `never`, as the prelude's `Never` does, in `ern_descriptor.erl` and in `ern_emitter.erl`, so that the boundary's check takes no value for it and lets through an address at it.
- **The exhaustiveness check.** No change is expected: `ern_exhaust:complete/2` asks for a type's constructors only where a pattern names one. The tests hold §5.9's sentence.
- **A help of today.** The help for a group's types that take different numbers of parameters writes ``declare `type Forest(a) = ...` ``.
- **The texts,** the proposal's: the receive's two, the two at the declaration, the help for the type's name as a value or a pattern in its two forms, the help for an input that opens with `=`, and the two helps that lose a clause.
- **What is printed.** `ern doc`, `:browse` and `:doc` write `type Quiet` whole, and a built-in type as §9.1 and §9.2 list it, `Int`, `Address(m)`, `Map(k=, v)`.
- **The formatter and the interface.** Each takes a type with no constructor. The interface's format moves only where its shape does.
- **What follows.** The guide's §7.2 paragraph and §8.5's sentence, as the proposal's *The guide* writes them; the Emacs mode's tests; `docs/diagnostics.md` by `make diagnostics`; `docs/architecture.md` where it names what changed; and `CHANGES.md`'s section for 0.14.0, which says the form, that `Never` is declared, how a built-in type is printed, and where an input now ends.
- **The tests.** One for each of the design's points and each text, the probes here among their programs, each citing its section: §3.5, §4.4, §5.2, §5.9, §6.8, §8.4, §9.3, §11.4, Appendix A and Appendix H.
- **What comes back to the user.** A place in the tree where `Never` being declared changes what a program of 0.13.0 does or prints, other than the prelude's page.

`make test-full` closes it.

