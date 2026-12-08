# A type alias

What each file here is, and which is current. The plan's item 244. The new section of the report is written 3.12 without its sign until it stands, since the documents' check reads a `§` as a citation of the report as it is.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | the question, what one writes, the design in fifteen points, the texts, the report's sentences, the guide's paragraphs, what stops building, what the rule does not hold, what was weighed and not taken, and the five points decided | current; built on 2026-12-08: taken in principle on 2026-12-07, read against its owners and read cold on 2026-12-08, its points decided that day, called ready by the user, and its sentences read cold in the report |
| `probes/alias.ern` | `type alias Pair(a) = #(a, a)` | `ern build alias.ern`: refused today at `alias`, with the help `` a type name begins with an uppercase letter: `Alias` `` |
| `probes/word.ern`, `probes/names.ern` | `type Word = String` and `type Names = List(String)` | refused by §3.1, the help writing the wrapper alone |
| `probes/box.ern` | `type Box = Box(a)` | refused, its help `` `type Box(a)` declares it ``, a whole declaration since item 243 |
| `probes/abstract.ern` | `export abstract type alias Mat3 = List(Float)` | refused today at `alias`, as `alias.ern` is |
| `probes/grid/grid.ern` | a library's type with its size and its kind in its type, `Grid(rows, cols, kind, elem)`, and two tags | builds; its page writes each function's head from its type |
| `probes/grid/plot.ern` | the type written whole, six times in three functions | builds and runs |
| `probes/grid/wrapped.ern` | a wrapper over it, taken apart at each call of the library | builds and runs |
| `probes/grid/mixed.ern` | `Grid.F32` with `Int`, an annotation no value has | refused, `the types differ at Int and Float` |
| `probes/run.log` | what each printed, `grid.ern`'s page, and the shell's answers to a type's declaration, `:type` and `:bindings` | 2026-12-08, the checkout at `0a6eae6d` |

## Read against its owners

Read on 2026-12-08. Each owner the proposal touches, and what it gains or loses when the item is built.

- **§0.** Principle 2's second case admits the alias, the spelling the reader of principle 1 predicts, and its list of what it has admitted gains it.
- **Appendix A.** `Declaration` gains `AliasDecl`, a production of its own, and the paragraph on what decides a nonterminal gains `type`, decided by the token after it. `AbstractDecl` stands: it takes a `TypeDecl`, so `abstract type alias` does not parse, and §11.5 gives the refusal its text.
- **§2.4.** Gains `alias` among the words read by position. The reserved words stay eighteen.
- **§3.1.** Loses "There are no type aliases". Its refusal of a constructor named as a type takes an alias's name too, its message and its helps an alias's words, and its help writes both forms. The help that names a type the session declares, today's, gains its words there.
- **§3.5.** Stands. Its `derives` is a type declaration's with constructors, and its selector a type's.
- **§3.6, §3.7, §3.8.** Stand.
- **§3.9.** Stands. Its rule for a recursive group, and its rule that a constructor's fields name no type variable but a parameter, are a type's; 3.12 says that the first reads the expansion and states the second of an alias.
- **§3.10, §3.11.** Stand: each reads a type, which is the expansion.
- **3.12.** New: the form, the expansion as one type, the parameters and a mark, the body's scope and cycles, where an error inside an expansion is reported, and that an alias is no namespace and its name no constructor.
- **§4's head.** `Declaration` and `AliasDecl`, as Appendix A.
- **§4.2.** Gains the exported alias's body among what may name no private type, and a private alias in each (*Decided*, point 1); its type names unique, an alias's among them; and **Unqualified lookup** an alias among what may take a prelude name. **Type members** stands: an alias is no type, and 3.12 says it is no namespace.
- **§4.3.** Gains its sentence.
- **§4.4.** Stands. `abstract type alias` is the grammar's refusal.
- **§4.5, §4.8, §4.9.** Stand. A member is declared on a type, and an operator resolves by the operand's type, the expansion.
- **§4.6.** Stands: generalization reads the expansion.
- **§4.7.** Stands. 3.12 cites its rule for a mark, and says that a mark on an alias's argument marks its variable once.
- **§5, §6, §7.** Stand: no rule names an alias.
- **§8.4.** Stands. A `foreign fn`'s signature is checked as its expansion, and the boundary's check is the expansion's.
- **§8.7.** Stands. A service's message type is hashed as a type written whole (Appendix H), the expansion.
- **§9.** Stands: the prelude declares no alias.
- **Appendix B.** Stands.
- **Appendix E.** Shape rule 1 of E.0 says "No aliases" of a function's second name, and is reworded; shape rule 7 lists an exported alias as a type. No listing declares an alias; item 245 reads the library for where one would serve.
- **Appendix F.** Gains *type alias* and *expansion*.
- **Appendix H.** An alias is no definition, and is left out of the form, each type the form holds being its expansion. No form changes, and the version stays 4.
- **§11.1.** The interface gains each exported alias, its body expanded, each private alias's name, and the constructors' names of each private type it does not carry whole (*Decided*, points 2 and 4). A unit's positions are its definitions', and an alias takes none.
- **§11.2.** In §11.2's **Printing** the answer to a declaration writes `type alias` and the name, and in **Commands** `:bindings` and `:browse` list an alias. **Scope** gains an alias declared again, and **Loading and reloading** a reload that changes a type an alias names. **Completion** offers an alias where a type may stand and writes a lone candidate as a type's is written, which it did not say, and in **Documentation** the name that is both a type and a module takes an alias. **Editing**'s rule for `Enter` stands: `type alias P` is an input the parser cannot finish.
- **§11.4.** Gains an alias's declaration and that a declaration's alias is written as its expansion.
- **§11.5.** Its paragraph on a private name refuses every private type, alias and constructor as private, and loses "a type the form does not carry is unknown there" and its constructor's like (*Decided*, points 2 and 4); its help's list gains `export type alias`. It gains that a printed type writes an alias as its expansion, which 3.12 points at, and an alias among the names a diagnostic prints plain. Its list of the errors reported alone gains three and a constructor named as an alias, a use of an alias whose declaration has an error draws no error, the effect error gains its label at an alias, and its helps gain an item. The code a help writes stands: a name in its shortest resolving form, a type as the expansion.
- **§11.6.** Gains its sentence for an alias's body. A type's arguments already break one a line.
- **§12.2, §12.6.** "The call's alias" and "an alias of its own" are the host's, and say so.
- **§12.3.** A cause the boundary's check raises names the declared type, an alias as its expansion.
- **`docs/soundness.md`.** Section 3's first paragraph, the conveniences the calculus leaves out, gains an alias. No rule of the calculus changes.
- **The lexer.** Stands: `alias` is an identifier.
- **The parser.** `declaration/2` sends `type` to `type_declaration/3`, which reads an alias where `alias` and a type name follow `type`, into a record of its own in `ern_ast.hrl`; its body is read as a field's type is, by `field_type/1`, which refuses a mark. `abstract_declaration/3` and a `derives` after the body get their texts.
- **The resolver.** `ern_resolve:declared_names/1` lists an alias's name as a type's, and the names in its body are resolved as a field's are.
- **The checker.** `lookup_type_name/4` finds an alias, and `annotation_type/3` puts its arguments in its body; a field's type takes that path through `declared_field_type/4`, and a `foreign fn`'s signature through `signature_shape/3`. `recursive_groups/2` reads the names in a type's fields from their syntax, and reads through an alias to the types its expansion names. New: an alias's own checks, its parameters, its body's variables and a cycle among aliases. `private_type_diagnostic/3` gains an exported alias, its text today's. The refusal of a member of a type the module does not declare, of an unknown constructor, and `no_alias/2`'s of a constructor named as a type, each gain an alias. `declared_field_type/4`'s help writes `` `type Box(a) = ...` ``. `unknown_type/3` refuses as private a type the back end's facts name and the interface's types do not, and an alias the interface names; an unknown constructor that names a private type's constructor is refused as private, as one of a type the form carries is today. `annotation_type/3`'s text for a type written with another count of arguments names the type as §11.5 prints a name, where it writes `Argq.Pair` and `$Input1_1.Pair` today. The effect error's label and help at an alias, and §3.9's label in an alias's body, are new.
- **The interface.** `ern_interface.erl` carries each exported alias, which a dependent's checker expands, each private alias's name and the constructors' names of each private type it does not carry whole, which `hash/1` leaves out as it leaves out the private functions. A private type's hash by its qualified name is in its back end's facts already (`ern_canonical:interface/2`).
- **The canonical form, the emitter and the runtime.** No change expected: each reads the checker's types, the expansions. A cause of §12.3 is worded from the type the boundary's descriptor holds, the expansion.
- **`ern doc`.** `ern_docs:signature/3` writes an alias's declaration whole. A type's declaration writes its fields from their syntax, `ern_ast:type_text(Annotation, resolved)`, and writes an alias there as its expansion. A function's head and a binding's type come from their schemes, already expansions.
- **The formatter.** `ern_format:declaration/2` lays out an alias.
- **The shell.** `ern_shell.erl`'s `exported/1`, `kind/1` and `declared_name/1` gain the alias, `kind/1` writing `type alias`; its completion's candidates, `type ` and a name today, and the reload's lines gain the alias. The listing's painting in `shell/style.ern`'s `named/2` takes `type alias Pair = ...`, which begins `type `, and bolds `Pair`, the last word before ` = `.
- **The build.** `ern_build:exported_names/1` lists values and members, and an alias has neither. Stands.
- **The Emacs mode.** Paints `alias` after `type`, as it paints `derives` before its word. Its tests gain a case.
- **The guide.** §2.3's paragraph on a wrapper is rewritten, §7.2 gains a paragraph after tags, and the FAQ drops type aliases from what Gleam has that Ernest lacks.
- **`guide/why.md`, the README, the site and the tour.** No sentence names an alias, searched for `alias`.
- **`docs/diagnostics.md`.** Gains the refusals, by `make diagnostics`, and its entry for a type variable that is no parameter takes the help's new text.
- **`CHANGES.md`.** 0.14.0's section says the form, that a printed type writes the expansion, and the help of `type Word = String`.
- **The known issues and `language_feedback.md`.** No line names an alias.
- **The log.** Its four refusals of an alias carry the mark of *A Type Alias, Taken in Principle* already.
- **ernest-matrix.** May name `Matrix(r, c, F32, Float)`, its session's to decide against 0.14.0.

## Read cold

Read on 2026-12-08 by one reader with the proposal, the report, `docs/soundness.md` and the guide alone, who decided its cases from the text and ran today's toolchain where a case turned on it. What came of it, each mended in the proposal:

- **A `receiving` after an alias was decided two ways.** `fn f() : Handler receiving M` over `type alias Handler = (Int) -> Int` is `f`'s `receiving` by Appendix A, and a function's that receives by the expansion read as text. The expansion, and an argument where the body holds it, stands as a type in parentheses does (§3.4), point 3.
- **A mark on an alias's argument was not decided.** `Pair(a=)` over `#(a, a)` writes the mark twice in the expansion, which §4.7 refuses. It marks the variable once.
- **Today's text for a count of arguments names a module's own type qualified,** `Argq.Pair takes 1 type argument, not 0`, and at the prompt `$Input1_1.Pair`, where §11.5 prints it plain. A defect a first user meets; the build mends it, point 5.
- **§3.1's paragraph was false of an alias** in its message and its helps, and today's help for a type the session declares was in no sentence. Each takes an alias's words, and the help writes the type as written.
- **§11.5's list of the errors reported alone** took a type variable that is no parameter, which for a type is not reported alone. It is left out, and a use of an alias whose declaration has an error draws no error of its own.
- **Principle 2 was not named.** Its second case admits the alias, and §0's list of what that case admitted gains it.
- **§3.9's error at an alias** underlined the alias, with a help that would replace it. The name in the body is labeled too.
- **"Type declaration" was used of an alias in one sentence and not in another,** and the rule that a printed type writes the expansion had no owner. §11.5 owns it, 3.12 points at it, and §12.3's causes write the expansion.
- **Small places not listed,** each now in *What the report gains*: §4.2's **Unqualified lookup**, §11.5's names printed plain, `:bindings`, a reload, completion's candidates and the name that is a type and a module in §11.2, §11.1's body expanded, §12.2's and §12.6's host's alias, and E.0's shape rule 7.
- **Texts:** a longer cycle and which alias is reported, where each declaration error stands, a help at a pattern that read "names no value", and the effect error's label where no `receiving` is written.
- **Said twice:** a reason in §11.2's **Scope**, the new section's sentence on an alias's name, and "keywords" in **Printing**.

Not taken as offered at first: the interface carrying a private alias's name, so that another module that names it is told it is private. The proposal recommended against it, as a private type the form does not carry is unknown there today; the log's entry of 2026-10-31 that refused a private function as private reversed the recommendation, and it is *Decided*, point 2. §4.3's sentence stays as a pointer, as §3.5's is, and §4.2's on a private alias stays and covers the three places it may stand. A second declaration of an alias's name keeps today's text, `type Pair is declared twice`.

Found sound: that nothing stops building; the texts quoted of today; the mailbox's exemption for an exported alias's body; an alias of an alias, of a type variable, of `Never` as a mailbox type, and of a function type whose parameter stands after `receiving`; a recursive group through an alias and `docs/soundness.md`'s 6.9; an alias over an abstract type and a `derives compare` over a field written with one; an alias named as a prelude type, a constructor or a module; the helps' declarations, which build; the prompt's answers and `Enter`; the hash, version 4; the formatter's layout of a long type; Appendix A, §2.4, Appendix F, E.0's rule 1 and the guide's paragraphs.

The cold reading ran on Fable 5.2 at high and took 13 minutes.

## The report's sentences, read cold

The sentences were written in the report on 2026-12-08 and read there by a second reader, with the report and `docs/soundness.md` alone, who decided thirty cases from the text, twenty-seven of them cleanly. What it found, each mended in the report and in the proposal:

- **A session alias named a type's previous version after a reload,** as a binding does, while a declaration of the session's is compiled again against the new version. `fn show(m : C)` with a pattern of the new version then failed and left scope, where `m : Counter.Msg` survived; and no declaration followed a module's alias whose body a reload changed, since an alias has no hash. The user decided that a session alias follows a reload as a declaration does (*Decided*, point 5), and the reload's line for an alias goes.
- **§11.1 did not carry a private type's name,** which §11.5 now refuses as private; a private `foreign type` has no hash to carry it. It carries the name of each private type and alias.
- **Places an alias made incomplete:** §4.2's "a module's own type or constructor", twice; completion, which offered values in an alias's body (the code offers types wherever the parser expects one, which the sentence now says); an input that is one name, whose type read as written with the alias; the member's help, which left the prompt out; and Appendix F's *compiled interface*.
- **Silent where a first user meets it:** the text of a type written with another number of arguments, now an item of §11.5, `Pair takes 1 type argument, not 0`; and §11.6's brackets, which named no type's arguments, though the formatter breaks them.
- **Said twice:** where a recursive group's error through an alias is reported, in 3.12 and §11.5; §11.5 keeps the label alone. The alias's rule in §11.6 joins the rule for a lambda's and a `let`'s body.
- **Tightness:** 3.12's list of where a type is written, its sentence of three rules, its last sentence and §4.2's "which"; and `docs/soundness.md`'s two sentences on the host's alias.

Placed beyond the proposal's words at writing, each now in it: E.0's rule is shape rule 1; §11.2's **Scope** takes its paragraph after its second, which says how a type declared again prints; an alias is named `Prelude` no more than a type is; and three paragraphs are split at the documents' ceiling of 150 words.

Found sound: the grammar, decided by the token after `type`, the reserved words still eighteen; 3.12's core, the expansion as one type, the cycle, the parameter, the one mark and recursion through an alias; §3.1's refusal and its helps; the privacy rule with §11.1; the texts; "as its expansion" in §11.4, §11.5, §12.3 and Appendix H; and `docs/soundness.md`'s clause, every expansion a finite type.

The reading ran on Fable 5.2 at high and took 11 minutes.

## For the build

The report's sentences, in `report/language.md`, `report/toolchain.md`, `report/library.md` and `docs/soundness.md`, stand in the working tree and are committed with the code that holds them. What the code needs, as the readings left it:

- **The parser.** `declaration/2` sends `type` to `type_declaration/3`, which reads an alias where `alias` and a type name follow `type`, into a record of its own in `ern_ast.hrl`; its body is read as a field's type is, by `field_type/1`, which refuses a mark. `abstract` before an alias and `derives` after its body have the proposal's texts. `alias` stays an identifier everywhere else.
- **The resolver.** `ern_resolve:declared_names/1` lists an alias's name as a type's, and the names in its body are resolved as a field's are.
- **The checker.** `lookup_type_name/4` finds an alias, and `annotation_type/3` puts its arguments in its body, the expansion standing as one type (point 3) and a mark on an argument marking its variable once (point 4); a field's type takes that path through `declared_field_type/4`, and a `foreign fn`'s signature through `signature_shape/3`. `recursive_groups/2` reads through an alias to the types its expansion names. New: an alias's own checks, its parameters, its body's variables and a cycle, each reported alone. The refusal of a member of a type the module does not declare, of an unknown constructor, and of a constructor named as a type, each gain an alias; §3.1's help writes the type as written, its head's parameters among it, `type alias Names(a) = List(a)`, where today's drops them. The effect error's label and help at an alias, and §3.9's label in an alias's body, are new.
- **Privacy.** `private_type_diagnostic/3` gains an exported alias's body; a private alias may stand in an exported declaration's type, an exported type's fields and an exported alias's body. Another module or the prompt that names a private alias, a private type that no exported declaration names, a private `foreign type`, or a private type's constructor, is refused as private; today the second, the third and a constructor of a type the interface does not carry whole are `unknown` there.
- **The interface.** `ern_interface.erl` carries each exported alias, its body expanded, which a dependent's checker expands; the name of each private type and alias; and the constructors' names of each private type it does not carry whole. `hash/1` leaves the names out, as it leaves out the private functions. A change to an exported alias's body changes the interface, so a dependent is recompiled (§11.1).
- **Two texts of today.** The text for a type written with another number of arguments names the type as §11.5 prints a name, `Pair takes 1 type argument, not 0`, where it writes `Argq.Pair` and `$Input1_1.Pair` today. The help for a field's type variable that is no parameter writes `` `type Box(a) = ...` declares it ``.
- **The canonical form, the emitter and the runtime.** No change expected: each reads the checker's types, the expansions. No hash changes, and the form's version stays 4: a test holds that a program written with an alias hashes as the one written with the expansion.
- **What is printed.** A printed type is the expansion wherever §11.2, §11.4 and §11.5 print one. `ern_docs:signature/3` writes an alias's declaration whole, its body expanded where it names another alias, and a type's fields written with an alias as the expansion.
- **The shell.** `type alias P = Int` is a whole input and `type alias P` is not. The answer to a declaration, `:bindings` and a lone completion candidate write `type alias P`; `:browse` writes an exported alias as its page does. An alias declared again, and a type declared again under an alias, as §11.2's **Scope** says. At a reload, an alias of the session whose expansion names a changed type is compiled again, and so is a declaration of the session's that names an alias whose body the reload changes or that it compiles again, as **Loading and reloading** says. The listing's painting in `shell/style.ern` takes `type alias Pair = ...`.
- **The formatter.** `ern_format:declaration/2` lays out an alias, §11.6.
- **The Emacs mode.** Paints `alias` after `type`, with a test.
- **What follows.** The guide's §2.3 and §7.2 paragraphs and the FAQ's line, as the proposal's *The guide* writes them; `docs/diagnostics.md` by `make diagnostics`; `docs/architecture.md` where it names what changed; and `CHANGES.md`'s section for 0.14.0, which says the form, that a printed type writes the expansion, the help of `type Word = String`, and that a private type and its constructor are refused as private where they were unknown.
- **The tests.** One for each of the design's points and each text, the probes here among their programs, each citing its section: §0, §2.4, §3.1, 3.12, §4.2, §4.3, §11.1, §11.2, §11.4, §11.5, §11.6, §12.3, Appendix A and Appendix H.
- **What comes back to the user.** A place where the expansion as one type, or a private name refused as private, changes what a program of 0.13.0 does or prints.

`make test-full` closes it.
