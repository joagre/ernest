# Equality stops at another module's abstract type

What each file here is, and which is current. The plan's item 242.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | the question, what one writes, the design in fourteen points, the texts, the library's marks, the report's sentences, what stops building, what the rule does not hold, what was weighed and not taken, and five points to decide | current; it matures: taken in principle on 2026-12-07, read against its owners and read cold that day, its five points not yet decided |
| `probes/stack.ern` | a module of three abstract types: a stack, a ticket that holds a function, and a day that derives `compare` | built first: `ern build stack.ern` |
| `probes/main.ern` | another module's comparisons of them: `==` on the value, on the module's own type that holds it, `List.contains`, a `Map`'s key, `Foreign.term` of each, and `==` beside `compare` on the day | `ern build main.ern && ern run main.erc` |
| `probes/ticket.ern` | `==` on the ticket, refused by what its hidden field holds | `ern build ticket.ern` |
| `probes/sock.ern` | `==` on `Tcp.SocketMsg`, refused the same way | `ern build sock.ern` |
| `probes/user.ern`, `probes/user_main.ern` | an abstract type that derives `compare` over a private type ordered without case: `compare` says `Equal` and `==` false | `ern build user.ern && ern build user_main.ern && ern run user_main.erc` |
| `probes/key.ern`, `probes/entry.ern`, `probes/entry_main.ern` | the same over another module's abstract type that declares its `compare` | each built in that order, then `ern run entry_main.erc` |
| `probes/run.log` | what each printed, and a type declared again at the prompt as abstract and as not | 2026-12-07, the checkout at `47cbff59` |

## Read against its owners

Read on 2026-12-07. Each owner the proposal touches, and what it gains or loses when the item is built.

- **Appendix A and §2.4.** `TypeDecl`'s `derives` takes `compare` or `equality`. `equality` joins the words read by position, an identifier everywhere else, and the count of reserved words stays eighteen.
- **§3.5.** Its sentence that `derives` names `compare` and nothing else is rewritten. The rest stands: a derived `compare` is as it was.
- **§3.6.** Stands.
- **§3.8.** Stands: a foreign type's equality is §3.10's, the runtime's.
- **§3.10.** The first paragraph and the constraint's paragraph are rewritten around one term, a type without equality. The definition of what a type holds keeps its words and moves to the first paragraph, and §3.11 and §4.6 cite it as before. The sentence on `Clock.Alarm` stands, the alarm taking the mark. The sentence that `Map(k=, v)` over a type without equality is rejected at its first operation says each operation, since a map made in its key's module is met in another.
- **§3.11 and §4.6.** Stand. Each reads what a type holds for a function type, a foreign type, an address or a reply, and enters an abstract type's fields or stops at them by its own rule.
- **§4.2.** **Type members** says `derives compare` where it says a `derives` over a field. The rest stands.
- **§4.4.** The sentence that `==` compares the representation outside the module is rewritten, and a paragraph on `derives equality` follows it.
- **§4.8.** Stands: `==` cannot be defined per type, and the mark defines nothing.
- **§4.9.** Stands: a requirement names no equality.
- **§9.** Stands: the prelude declares no abstract type, and `Map` and `Set` carry the constraint as before.
- **§11.1.** Stands. Its list of what a compiled module carries names no type's declaration, so neither `abstract` nor `derives`.
- **§11.2.** Gains that an abstract type declared at the prompt keeps its equality to the input that declares it, unless it derives, and that a type declared again takes the later declaration's `abstract` and `derives`. `:browse` prints the type's line as §11.4 has it, and loses "whole, with its constructors and their fields" for an abstract type. The shell's `redeclared/2` keeps the earlier type's record whole today.
- **§11.4.** Gains how an abstract type's code block reads, the declaration without its constructors and with its `derives`, as the exception to a type declaration standing whole. The page of an abstract type that derives `compare` does not say so today.
- **§11.5.** Gains the help that names the declaration to end with `derives equality`, beside the help for a type with no `compare`, and how a type whose own fields are without equality is named outside its module. The help for a type with no `compare` stands: for an abstract type its two ways now differ, `derives compare` giving equality and `export fn Stack.compare` none.
- **§11.6.** Stands: `derives` follows the last constructor on its line, whatever it names.
- **Appendix E.** E.25, E.26 and E.15 list the type with its mark, and E.13 and E.27 as point 4 is decided. E.0's rule that a type is listed as its functions are stands.
- **Appendix F.** *abstract type* gains that it is without equality outside its module unless it derives, *derives* names both words, and *without equality* is a new entry. *equality constraint* and *structural equality* stand.
- **Appendix H.** Its sentence on what is not in a form gains the mark. No hash changes with it.
- **`docs/soundness.md`.** 6.10's second sentence is rewritten. The argument stands, since the rule only refuses.
- **The checker.** One reading decides equality, `lacks_equality/2` over `found_in/3`, for `==` and for every pending constraint, with the site's module in its environment. Item 238 tells another module's abstract type there by the module's own types. The type's record gains what its declaration derives, and the interface carries it.
- **The parser, the formatter and the docs.** `optional_derives/1` takes the second word, and its refusal's text names both. The formatter lays out any word after `derives`. `ern_docs` prints an abstract type's line.
- **The Emacs mode.** Its rule paints `derives` before `compare`, and gains `equality`.
- **The standard library.** The marks of the proposal's table. The doc blocks of `OrderedSet`, `OrderedMap`, `Clock` and `Random` compare their types in examples, which are compiled outside the module.
- **The guide.** §7.2 says that a failed `Test.equal` of two abstract values outside the module is written the same, so that a test there compares through the module's functions. It gains the rule and the mark, and its sentence then holds of a type that derives. §2 on `==` gains a clause. `guide/why.md`'s sentence that an abstract type is Gleam's opaque type is read again, since Gleam compares an opaque type in every module.
- **The tour.** `Tally(k)` is abstract from its fifth step. The build under the rule says whether a step compares one from another module.
- **`docs/diagnostics.md`.** Gains the refusals, by `make diagnostics`.
- **`CHANGES.md`.** 0.14.0's section says what stops building.
- **ernest-matrix.** Its matrix refuses `==` by holding its kind, whose functions make it a type error. Under the rule an abstract matrix with no mark is refused by the rule, and whether the library changes is its session's.
- **The known issues and the language feedback.** No line names an abstract type's equality.

## Read cold

Read on 2026-12-07 by one reader with the proposal and the report's sections alone, who ran its cases on the checkout. What came of it, each mended in the proposal:

- **A type that derives `equality` could be without equality outside its module,** where a field is the module's own abstract type that derives nothing. Point 9 now refuses the mark there, read as another module reads the field.
- **`derives compare` over a field with a declared `compare`.** The log's reason for its equality, that refusing `==` would hide nothing, is false there: `compare` says `Equal` and `==` false, the probes `user.ern` and `entry.ern`. Point 6 states it and gives the reason that holds, and it is the first point to decide. Point 8 says what `==` does over a field without equality, and point 14 what the refusal names.
- **A type declared again at the prompt** kept its first declaration's `abstract`, so the help's step would have changed nothing. Point 12, the fourth point to decide.
- **The texts.** A help that named a mark the declaration would refuse, a help false for a private type, no text for both words after `derives`, and an example that named the wrong argument.
- **Sentences that stay.** §3.10's first operation, §11.4's type declaration standing whole, `:browse`, Appendix F's *derives* and its missing entry, Appendix H's sentence and E.0 rule 7's example, each now in *What the report gains*.
- **Style.** §3.5's sentence said three rules, §4.4 repeated §3.10, and §3.10 used its term before defining it.

Found sound: a constraint across three modules, another module's type that holds the abstract type, a type with parameters that derives, a guard, a `Map`'s key and a foreign type's `k=`, a test, and the grammar.
