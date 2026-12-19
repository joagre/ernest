# The error codes, drafted

Status: decided, 2026-12-19, the plan's item 320: the user read the codes, and they stand
(the log's *The Error Codes' Names, Read*). An agent drafted the names from the catalog and
the places that make a diagnostic, and the session read them against the scheme in
[`proposal.md`](proposal.md)'s points 1 to 3.

Each row is one code: the section whose rule it names, as the new appendix will list it, and
the catalog's entries it covers, in the catalog's order. [`places.txt`](places.txt) maps
each place in the source that makes a diagnostic to its code, for the build.

156 codes cover the catalog's 378 entries and 331 places in the source. Eleven codes have no
entry yet, and the catalog gains one for each (*Codes the catalog lacks*).

## The codes

| Code | Section | The catalog's entries |
|---|---|---|
| `illegal-character` | §2.1 | A character outside the language |
| `invalid-utf8` | §2.1 | A byte that is not UTF-8 |
| `control-character` | §2.1 | A control character |
| `name-too-long` | §2.3 | A name longer than 255 characters |
| `misplaced-underscore` | §2.5 | An underscore that does not stand between two digits / An underscore after a base prefix |
| `letter-after-number` | §2.5 | A letter directly after a number |
| `empty-base-prefix` | §2.5 | A base prefix with no digit |
| `digit-outside-base` | §2.5 | A digit outside the base |
| `uppercase-base-prefix` | §2.5 | An uppercase base prefix |
| `float-too-large` | §2.5 | A float beyond the largest finite Float |
| `unclosed-delimiter` | §2.5, §2.2 | A raw string that never closes / A block comment that never closes |
| `line-break-in-literal` | §2.5 | A line break inside a string / A line break inside a character literal / A line break after a backslash |
| `empty-character` | §2.5 | An empty character literal |
| `multi-character-literal` | §2.5 | A character literal of two characters |
| `malformed-unicode-escape` | §2.5 | A Unicode escape with no digit / A Unicode escape that does not close |
| `surrogate-escape` | §2.5 | A Unicode escape of a surrogate |
| `unknown-escape` | §2.5 | An escape the language does not have |
| `malformed-hole` | §2.5 | A hole that holds no name |
| `trailing-doc-comment` | §2.2 | A doc comment after code |
| `detached-doc-block` | §2.2 | *none yet* |
| `shallow-heading` | §11.4 | *none yet* |
| `unexpected-token` | Appendix A | Tokens after a whole input at the shell / An input at the shell that opens with `=` / Something that begins no declaration / `import` where a declaration stands / `abstract` before something other than a type / A type member without its name / A type's name where a function's name stands / A declaration with no name / A foreign function whose implementation is not a string / `foreign` before something other than `type` or `fn` / Empty parentheses where a type stands / Parenthesized types that are no function type / A qualified type that ends in a lowercase name / Something that is no type where a type stands / A function type written with `fn` / A qualified name that ends in no name / Two expressions with nothing between them / Something that is no expression where one stands / Empty parentheses where an expression stands / A tuple written in parentheses / A statement followed by neither `;` nor `}` / An `=` after an expression / An `=` after a call's argument / A `let` without `=` or `<-` / `as` without a name / A negative pattern that is no number / A function's name where a pattern's constructor stands / Something that is no pattern where one stands / Empty parentheses where a pattern stands / A constructor pattern the input ends inside / Something that is no bitstring specifier / A missing parenthesis / `<-` where a comparison with a negative number was meant / `++` where a concatenation was meant / A lowercase name where a type's name stands |
| `one-component-tuple` | §3.2 | *none yet* |
| `arrow-result-type` | §4.5, §5.3 | A `->` after a function's parameters |
| `second-receiving` | Appendix A, §3.4 | *none yet* |
| `derives-without-constructors` | §3.5, §3.12 | `derives` after an alias's body / `derives` after a type with no constructor |
| `invalid-member` | §4.5, §4.9 | A type's other operation declared as a member / A requirement that names no member |
| `let-member` | §4.5 | A member declared with `let` / An operator declared with `let` |
| `named-member` | §4.5 | An operator's member named in an expression / An operator after `.` on an expression that is no name / A member's name called / A member's name as a value / A requirement's member named in a body |
| `reserved-word` | §2.4 | A reserved word where a name stands |
| `bind-outside-block` | §4.6, §5.5 | `<-` in a top-level `let` |
| `foreign-without-result` | §8.4 | A foreign function without its result type |
| `misplaced-equality-mark` | §4.7 | An equality mark in parentheses / An equality mark outside a foreign function / An equality mark in a foreign function's result type |
| `process-only-mark` | §4.7 | *none yet* |
| `missing-else` | §5.8 | An `if` without its `else` |
| `wildcard-expression` | §5.10 | `_` where an expression stands |
| `reserved-word-operand` | §5 | A reserved word as an operand |
| `empty-block` | §5.4 | An empty block |
| `type-mismatch` | §3.9 | Two errors of one block / A value of a type's previous version at the prompt / A parameter pattern that does not fit its annotation / A body that does not have the declared result type / A value that does not have the declared type / A `let` pattern that does not fit the value / A shadowed prelude constructor where the prelude's is wanted / A field read at another type than its own / A field of the wrong type / `..` from a value of another type / A filled field of another type / An operator whose result is used at another type / Operands of two types / An operator member used at a type it was not declared for / `&&` on a value that is no Bool / `\|\|` on a value that is no Bool / `!` on a value that is no Bool / `::` onto a list of another type / An argument of the wrong type / An argument a constructor mends / A lambda whose value is discarded where `Unit` is expected / A lambda body that does not have the declared type / A condition that is no Bool / Branches of two types / A list of two types / A body at another type than its uses gave its result / A recursive call at another type than the definition's / A type variable of an annotation used as a type / Two type variables of an annotation used as one / A `<-` pattern that does not fit the value inside / A block after `<-` of another sum type / A pattern that does not fit the value matched / Clauses of two types / A guard that is no Bool / A list pattern of two types / A `::` pattern whose tail is no list of the head's type / Alternatives of two types / Alternatives that bind a variable at two types / A size that is no Int / A function that receives where one that receives nothing is expected / A lambda that receives where a function that receives nothing is expected / An `after` time that is no Int / An `after` body of another type than the clauses' |
| `missing-block-value` | §5.4 | A block that ends with `;` / A block that ends with a `let` / A block that ends with a local function |
| `pattern-hole` | §5.10 | A hole in a pattern |
| `unit-specifier` | §5.11 | `unit`, which a size does not take |
| `unknown-specifier` | §5.11 | A bitstring specifier the language does not have |
| `after-only-receive` | §6.3 | A `receive` with an `after` clause alone |
| `misplaced-after` | §6.3 | An `after` clause before another clause |
| `type-argument-count` | §3.9, §3.12 | A type given the wrong number of arguments / An alias given the wrong number of arguments |
| `unknown-name` | §4.2 | A type nothing declares / A type near one in scope / A qualified type nothing declares / `Prelude.` before a type the prelude lacks / A name nothing binds / A qualified name nothing declares / A qualified name near one its namespace exports / A root module a nearer namespace hides / A constructor nothing declares / A constructor near one in scope / A type with no constructor named as a value / An alias named as a value / The prelude's `Never` named as a pattern / A constructor of another module's type written plain / `Prelude.` before a constructor the prelude lacks / A qualified constructor nothing declares |
| `private-name` | §4.2 | A type another module keeps private / An alias another module keeps private / A constructor of a private type that no export names / A function another module keeps private / A binding another module keeps private / A constructor of a type another module keeps private / A field of a type another module keeps private / A path through a type another module keeps private |
| `prelude-as-name` | §4.2 | A type named `Prelude` / An alias named `Prelude` |
| `duplicate-declaration` | §4.3, §3.5, §4.6, §5.4 | A type declared twice / A constructor declared twice / A field named twice in a constructor / A value declared twice / A local function declared twice |
| `constructor-named-as-type` | §3.1 | A constructor named as a type / A type that holds a prelude type / A constructor named as the prelude's type / A constructor named as an alias / A constructor named as another type of the module / A constructor named as a type of the session |
| `several-positional-fields` | §3.5 | A constructor with two positional fields |
| `duplicate-variable` | §4.3, §4.5, §5.10 | A type parameter written twice / A variable twice in one pattern |
| `unbound-type-variable` | §3.9, §3.12 | A type variable that is no parameter / A type variable that is no parameter of an alias |
| `recursive-alias` | §3.12 | An alias that names itself / Aliases that name one another |
| `unused-alias-parameter` | §3.12 | An alias's parameter that its body does not name |
| `nonuniform-recursion` | §3.9 | A recursive type named at other than its parameters / A recursive type named at its parameters in another order / A recursive type named at other than its parameters through an alias |
| `duplicate-mark` | §4.7 | A foreign function's equality mark written twice |
| `multiple-clauses` | §4.5 | A function written in two clauses |
| `member-of-undeclared-type` | §4.2, §4.5 | A member of a type the module does not declare |
| `alias-member` | §3.12, §4.5 | A member of an alias |
| `host-name-too-long` | §11.1 | A member whose Erlang name the host cannot hold |
| `member-signature` | §4.8 | An operator member of the wrong shape / A `compare` that returns no Ordering |
| `ungeneralized-let` | §4.6 | A top-level `let` whose initializer is no value and whose type is not determined / A top-level `let` whose initializer is no value and whose type holds another module's abstract type |
| `implementation-arity` | §8.4 | A foreign implementation of the wrong arity |
| `malformed-implementation` | §8.4 | A foreign implementation that is no `module:function/arity` |
| `implementation-names-unit` | §11.1, §8.4 | A foreign implementation that names a unit |
| `type-not-known-whole` | Appendix E.1, E.12 | `Foreign.term` on a type variable / `Io.show` at a type not known whole |
| `refutable-parameter` | §4.5 | A refutable parameter pattern |
| `unused-receiving` | §4.5 | `receiving m` on a body that receives nothing / `receiving m` on a lambda that receives nothing |
| `no-mailbox` | §6.1 | A `receiving` in an alias's expansion / A function that receives, called in a guard / A call of a function that receives, from one that receives nothing / A call of a function that receives, from one whose `receiving` is its result type's / A call of a parameter whose mailbox the caller chooses, from a function that receives nothing / `self` in a function that receives nothing / A wrap in a function that receives nothing / `receive` in a function that receives nothing |
| `refutable-let` | §4.6 | A refutable `let` pattern |
| `cyclic-initializer` | §8.5 | A top-level `let` that depends on itself through a function / A top-level `let` that names itself |
| `unknown-module` | §4.2 | A module found nowhere |
| `toolchain-namespace` | §4.2 | A name under `Ernest`, the toolchain's own |
| `prelude-namespace` | §4.2 | `Prelude.` before a namespace / A fill from `Prelude.` |
| `alias-namespace` | §3.12 | An alias as a namespace |
| `overqualified-name` | §4.2 | `Prelude.` where nothing hides the name / A module's own name written qualified where nothing hides it / A module's own constructor written qualified / A name written longer than its shortest resolving form |
| `abstract-constructor` | §4.4 | Another module's abstract constructor / An abstract constructor of an earlier input |
| `private-abstract-type` | §4.4 | A private abstract type |
| `abstract-hides-nothing` | §4.4 | An abstract type with no constructor / An abstract alias |
| `exposed-private-type` | §4.2 | A private type in an exported signature / A private type with no constructor in an exported signature / An exported alias that names a private type |
| `empty-parentheses` | §5.6 | Empty parentheses after a nullary constructor |
| `unknown-field` | §3.5 | A field of a type that has none / A field of a tuple / A field the type lacks / A field the constructor lacks / A field the constructor lacks, matched |
| `partial-field` | §3.5 | A field one constructor lacks |
| `inconsistent-field-type` | §3.5 | A field of two types |
| `abstract-fields` | §4.4 | A field of another module's abstract type / A path through another module's abstract type |
| `undetermined-type` | §4.8, §5.5 | A field of a value whose type is not determined / A field of a message whose type is not determined / A path through a field whose type is not determined / An operator on operands whose type is not determined / An operator on a name a parameter's pattern binds / A hole whose type is not determined / `<-` on a value whose sum type is not determined |
| `field-of-type-variable` | §4.9 | A field of a value of a type variable of the signature |
| `no-fields` | §5.6, §5.10 | Fields given to a constructor that has none / Fields matched on a constructor that has none |
| `one-positional-field` | §5.6, §5.10 | Named fields given to a positional constructor / A pun given to a positional constructor / A positional constructor matched without its field / A pun matched in a positional constructor / A single-positional constructor matched with two positional fields |
| `named-fields` | §5.6, §5.10 | A positional field given to a constructor of named fields / A constructor of named fields matched by position / A constructor pattern with two positional fields / A constructor of named fields matched by one `_` / A constructor of named fields matched bare |
| `duplicate-field` | §5.6, §5.10 | A field given twice / A path given twice / A field matched twice |
| `missing-field` | §5.6 | A field left out |
| `several-constructors` | §5.6 | `..` on a type of two constructors / A path through a type with several constructors |
| `fill-lacks-field` | §5.6 | A fill that lacks a field / A fill of a field that names a member |
| `unnameable-requirement` | §4.9 | A fill whose record type leaves a requirement's variable undetermined / An operator on a type no operand fixes / A requirement in a `let`-bound lambda / A declaration with a requirement as a value at the prompt |
| `undeclared-requirement` | §4.9 | A fill that needs a requirement the declaration does not declare / A call that needs a member the function does not declare / An operator on a type variable no requirement names / `Io.show` at a type variable no requirement names |
| `misplaced-path` | §5.6 | A path where a construction gives a field / A path in a pattern / A path in a fill |
| `fieldless-path` | §5.6 | A path through a type without fields |
| `overlapping-paths` | §5.6 | A path that updates what a field updates |
| `empty-update` | §5.6 | A record update that gives no field |
| `piped-construction` | §5.6, §5.7 | *none yet* |
| `undefined-operator` | §4.8, §5.1 | An operator the type does not define / A negation the type does not define |
| `hole-type` | §2.5 | A hole of a type it does not take / A hole of a type variable of the signature |
| `missing-member` | §4.9, §3.10 | An ordering operator on a type of the program's without compare / An ordering operator on a type of the prelude's without compare / An ordering operator on a type with no constructor / A known type without the member / `compare` on a foreign type without one / A function type without the member |
| `no-equality` | §3.10 | `==` on functions / `==` reached through a function's type variable / `==` reached through a function a call answers / `==` reached through a later use of a function / `==` on another module's abstract type / `==` on a library's abstract type that derives no equality / `==` on a type that holds another module's abstract type / Equality reached at another module's abstract type / `==` on another module's abstract type whose fields have no equality |
| `requirement-in-let` | §4.9 | A top-level `let` that would need a requirement |
| `member-misfit` | §4.9 | A member of another result type / A requirement at a type the member's own does not fit / A derived compare at a field the member's own does not fit |
| `unknown-requirement-variable` | §4.9 | A requirement on no type variable of the signature |
| `duplicate-requirement` | §4.9 | A requirement that names a member twice |
| `effect-variable-requirement` | §4.9 | A requirement on an effect variable |
| `lambda-requirement` | §4.9 | A lambda with a requirement |
| `underivable-member` | §3.5, §4.4 | A derived compare over a field without one / `derives equality` over a field without equality / `derives equality` over an abstract type of the module's that derives none |
| `derived-and-declared` | §3.5 | A type that derives compare and declares it |
| `unknown-derivation` | §3.5 | `derives` of what is neither compare nor equality |
| `derives-both` | §3.5 | `derives` of two words |
| `non-abstract-equality` | §4.4 | `derives equality` on a type that is not abstract |
| `argument-count` | §5.2 | A call with the wrong number of arguments / A call of a callee that is no name / A call of a selected field |
| `not-a-function` | §5.2 | A call of a value that is no function |
| `infinite-type` | §3.9 | A function applied to itself / `<-` on an Option that would contain itself / `<-` on an Either that would contain itself |
| `never-returns` | §5.2 | A call that never returns, given as an argument |
| `rigid-type-variable` | §3.9 | *none yet* |
| `ungeneralized-type-variable` | §3.9 | *none yet* |
| `discarded-value` | §5.4 | A statement whose value is dropped |
| `local-member` | §5.4 | A type-member name on a local function |
| `local-function-shadows` | §5.4 | A local function with a variable's name |
| `used-before-let` | §5.4 | A local function used before the `let` it reads |
| `not-either-or-option` | §5.5 | `<-` on a value that is no sum type |
| `mismatched-alternatives` | §5.10 | Alternatives that bind different variables |
| `nested-or` | §5.10 | An `or` inside a pattern |
| `non-exhaustive-match` | §5.9 | A `match` that misses a constructor |
| `unreachable-clause` | §5.9 | A clause that can never match |
| `misplaced-specifier` | §5.11 | A sign on a segment that is no integer / A byte order on a `bytes` segment / A size on a UTF segment |
| `float-segment-size` | §5.11 | A float of a size the runtime lacks |
| `conflicting-specifiers` | §5.11 | Two byte orders on one segment |
| `unaligned-bitstring` | §5.11 | A bitstring that is no whole number of bytes / A bitstring pattern that is no whole number of bytes |
| `complex-segment-pattern` | §5.11 | A segment pattern that is no variable or literal |
| `uncomputable-size` | §5.11 | A size in a pattern that the match cannot compute |
| `size-before-binding` | §5.11 | A size that names a variable bound elsewhere in the same pattern |
| `rest-segment-not-last` | §5.11 | A `bytes` segment without a size before another segment |
| `literal-overflows-segment` | §5.11 | *none yet* |
| `wrong-mailbox` | §6.1 | A call that needs another mailbox / A call of a parameter whose mailbox the caller chooses, from a function of another mailbox / A call of a function that receives, in a top-level initializer |
| `cannot-receive` | §6.8 | `receive` in a function of mailbox Never / `receive` in a function whose mailbox is a type with no constructor / `receive` in a spawned function whose mailbox nothing fixes / `receive` in the function given to `Process.run` or `Process.runEach` whose mailbox nothing fixes / `receive` in a function whose mailbox is `Never` as it stands / `receive` in an entry point whose mailbox nothing fixes / `receive` in a top-level initializer |
| `receive-guard-order` | §6.3 | A `receive` guard that orders a type of its own |
| `receive-guard-call` | §6.3 | A `receive` guard that calls a function / A `receive` guard that selects a field through a call |
| `receive-guard-operand` | §6.3 | A `receive` guard that compares a computed value |
| `crossing-type-variable` | §3.11 | A service at a message type not known where it is made / A capture whose type holds a type variable / A spawned process whose mailbox type is not known whole / A compute whose function's result type holds a type variable |
| `node-bound-value` | §3.11 | A service at a type bound to its node / A capture of a type bound to its node / A spawned function that uses a member of the requirement in force / A spawned process whose mailbox type is bound to its node / A compute whose function answers a value bound to its node / A compute's process whose mailbox type is bound to its node |
| `uncalled-primitive` | §3.11, Appendix E.28 | `Peer.spawn` taken as a value / `Peer.computeAnywhere` taken as a value / `Code.running` taken as a value |
| `unseen-captures` | §3.11 | A spawn on a peer of a function that came as a value / A spawn on a peer of a top-level `let` / A spawn on a peer of a function a call answers |
| `running-non-declaration` | Appendix E.28 | `Code.running` of a local / `Code.running` of a lambda / `Code.running` of a top-level `let` / `Code.running` of a foreign declaration / `Code.running` of the prelude's function |
| `running-result-type` | Appendix E.28 | `Code.running` of a function whose result type is not `Unit` |
| `running-mailbox-variable` | Appendix E.28 | `Code.running` of a function whose mailbox type holds a type variable |
| `let-beside-declaration` | §11.2 | *none yet* |
| `unsettled-binding` | §11.2 | *none yet* |

## Codes the catalog lacks

Each was run with `ern build`, the file's name left out here.

| Code | A program that gives it | What it printed |
|---|---|---|
| `shallow-heading` | `/// # Title`, a blank `///` and text above a declaration | ``1:1: a heading of level 1 in the module's doc block, which the page's title is`` |
| `detached-doc-block` | `/// stray` on a line of its own inside a block | ``2:3: a doc block documents nothing here`` |
| `process-only-mark` | `fn f(x : a+) : Int = 1` | ``1:10: the process-only mark is never written`` |
| `second-receiving` | `fn f() : (Int) -> Int receiving String receiving Int = fn(x) = x` | ``1:40: a second `receiving` after a function type's own`` |
| `one-component-tuple` | `fn f() : #(Int) = 1` | ``1:10: a tuple has two components or more`` |
| `piped-construction` | `type P = P(x : Int)` and `fn f(n : Int) : P = n \|> P(x = 1)` | ``2:26: a construction is a value, not a call, and `\|>` does not fill it`` |
| `rigid-type-variable` | `fn f(x : Either(a, Int)) : Either(String, Int) = { let y <- x; Right(y) }` | ``1:1: type variable a in the annotation is used as String`` |
| `ungeneralized-type-variable` | `fn f() : Int = { let y : List(b) = []; 1 }` | ``1:18: type variable b in the annotation means every type, and a `let` in a block is generalized only over a lambda`` |
| `literal-overflows-segment` | `<<300:size(8)>>` | ``1:20: the literal does not fit an unsigned segment of 8 bits, which holds 0 to 255`` |
| `let-beside-declaration` | `fn g() : Int = 1 let x = 1` at the prompt | ``input 1:1:18: a `let` at the prompt is an input of its own`` |
| `unsettled-binding` | `let xs = []` at the prompt | ``input 1:1:1: the type of xs is not determined by this input; it is List(a)`` |

## No code

- **A refusal of a job**, which has no place: about 133 calls, 77 of them in `ern_cli.erl`,
  20 in `ern_build.erl` and 19 in `ern_node.erl`, and 10 of the shell's commands. Among them
  is a cycle among modules, `module cycle: A, B`, which has no place either.
- **The emitter's defects**, 12 calls of `ern_emitter`'s `fail/2`, which raise
  `emitter_defect` after the checker accepted the program.
- **`ern_typecheck.erl:7675`**, ``X is a function, and a `receive` guard calls nothing``. The
  guard is checked as a `Bool` before this walk sees it, so a name of a function type is
  refused first, by `==` or by the type of a bare operand. It is raised as a defect.

## How the grain was decided

Point 3 decides each: one code for one refusal, shared by messages that differ only in the
names and the kinds of thing they write, and never split by a help line.

- **`unexpected-token`** takes every "expected X instead of Y": only the kind expected
  differs. A reserved word where a name stands is its own, `reserved-word`, as its message
  is.
- **`unknown-name`** takes a type, a constructor and a name that nothing declares, which
  differ in kind alone. **`unknown-module`** is its own, since §11.5 refuses a first segment
  found nowhere by naming the module.
- **`type-mismatch`** takes every "does not fit", a function's arity and its mailbox among
  them. A type variable of an annotation used as a type prints the same message, with a
  help of its own, so it is `type-mismatch` too. **`rigid-type-variable`** is the `<-`
  refusal whose message names the variable. **`infinite-type`** has a message of its own,
  "a type that would contain itself".
- **`unclosed-delimiter`** takes a string, a raw string, a character literal and a block
  comment that never close, and an input that ends inside an escape.
- **`duplicate-declaration`** takes a field declared twice in a constructor. A field given
  or matched twice is **`duplicate-field`**.
- **`private-name`** takes a field and a path through a type another module keeps private,
  and a member it keeps private. **`abstract-fields`** is apart, since an abstract type is
  exported.
- **`Code.running`'s** refusals of a result type and of a mailbox type are two codes, as
  their rules are two.
