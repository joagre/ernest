# A type with no constructor

Status: it matures. Taken in principle with the user on 2026-12-07 (the log's *A Type With No Constructor, and `Never` Declared*), the plan's item 243, second of the three changes to types in Milestone 0.14.0. Read against each owner it touches and read cold on 2026-12-08, which the directory's README holds, and its three open points decided with the user that day (*Decided*). The user called it ready that day.

The runs are on the checkout at `4e22cc5a`. The probes are in [`probes/`](probes/), and the README says what each shows.

## The question

A type with no value exists today as one built-in, `Never` (§3.7). A program that wants its own writes a wrapper over it, `type Feature = Feature(Never)`, and three things follow, each run on the checkout.

- **The wrapper escapes the rules that rest on emptiness.** `fn wait() : Unit receiving Feature = receive { _ -> Unit }` builds and waits for ever, where the same function `receiving Never` is refused (§6.8). A call of `fn halt() : Feature = halt()` in a list is taken, where one of `fn stop() : Never = stop()` is refused (§5.2). Foreign code that gives back the calling process as an `Address(Never)` passes, and as an `Address(Feature)` faults (§8.4).
- **The wrapper has a constructor nobody can call,** which a library then hides: ernest-matrix's six element tags are `abstract` for that alone.
- **`Never` is nearly a declared type already.** A `match` on an `Either(Never, Int)` without `Left(_)` is refused as not exhaustive, and `==` on two values of `Never` builds.

## What one writes

A declaration without `=` declares a type with no constructor and no value:

```
export type Meters

export type Feet

export abstract type Length(unit) = Length(Float)

export fn meters(n : Float) : Length(Meters) =
    Length(n)
```

The prelude's `Never` is declared so, `type Never` in §9.3, and is no longer built in.

A rule that rests on emptiness holds of every such type:

```
type Quiet

fn wait() : Unit receiving Quiet =
    receive { _ -> Unit }
```

```
quiet.ern:4:5: wait is declared with mailbox Quiet, a type with no constructor, and cannot receive
3 | fn wait() : Unit receiving Quiet =
  |                            ----- wait is declared `receiving Quiet` here
4 |     receive { _ -> Unit }
  |     ^^^^^^^^^^^^^^^^^^^^^
  | = help: give wait another mailbox type with `receiving`; to wait a time, write `Clock.sleep(ms)`
```

## The design

1. **The form.** `type T` and `type T(a, b)`, with `export` or without, declare a type with no constructor. It is the zero case of a sum type: nothing constructs it, no pattern but `_` and a variable stands at it, and it has no value.

2. **`Never` is the prelude's.** §9.3 declares `type Never`, and §9.1 and §3.7 lose it. A module may declare a `Never` of its own, as it may a `Unit` (§4.2), and the prelude's is then printed `Prelude.Never`, as today.

3. **One line sorts every rule that names `Never`.** A rule that rests on emptiness reads "a type with no constructor". A rule that picks a type keeps `Never`'s name.

   Resting on emptiness:
   - §6.8: a `receive` in a body receiving such a type is a type error, where the type is written, `receiving Quiet`, and where the type expected of a lambda gives it, `let a : Address(Quiet) = spawn(fn() = receive { _ -> Unit })`.
   - §5.2: a call of a name whose result is such a type is known never to return.
   - §8.4: a process of the program's whose address foreign code was never given passes as an address at such a type, through which no message passes.

   Picking `Never`: a spawned function's unfixed mailbox type (§6.2), on a peer and a compute's too (§3.11), an initializer's (§4.6, §8.5), the entry process's (§8.1), a type argument left open in a top-level `let` (§4.6) and at the prompt (§11.2), a test's and an example's process (§11.2), a reload's and a load's evaluator (§11.2, E.28), `Process.run`'s process (E.21) and `Code.running`'s addresses (E.28). §6.8's second paragraph and Appendix F's *unfixed* say the same, and stand.

4. **"A type with no constructor" is a term.** §3.5 defines it, a type declared with `type` and no `=`, and Appendix F holds it. The plain words fit a foreign type and a built-in type too, which have values. §3.8 says "has no constructors" of a foreign type today, and is reworded.

5. **At the foreign boundary such a type matches no value.** A foreign function whose result it is faults whenever it returns, as one whose result is a type variable no parameter names (§8.4). `Never` is so today.

6. **No selector.** §3.5 gives a type the selector `f` when every one of its constructors has a named field `f`, which a type with no constructor satisfies for every `f`. It gains its clause: a type that has a constructor.

7. **No `derives`.** The grammar gives `derives` after a constructor alone, and there is nothing to derive over. `type Quiet derives compare` is a syntax error with a text of its own. Where `<` needs a `compare` of such a type, the help names `fn Quiet.compare` alone.

8. **`abstract` is refused.** `abstract type Quiet` hides nothing, so the word has no effect (principle 3). The refusal also tells two printed lines apart: `ern doc`, `:browse` and Appendix E write an abstract type without its constructors, `abstract type Stack(a)`, and a type with no constructor whole, `type Quiet`. Where an exported signature names a private type with no constructor, the help says to export it, and does not offer `abstract`.

9. **Equality, sending and generalization follow from what the type holds.** It holds nothing (§3.10), so it has equality, is not bound to its node (§3.11), and does not stop a binding's generalization (§4.6). As a type argument no field holds, `Length(Meters)`, it is not read at all.

10. **A `match` takes such a type to hold a value.** A position of such a type is covered by `_` or a variable alone, so `match e { Right(n) -> n }` on an `Either(Never, Int)` is missing `Left(_)`, as today. The check asks for a type's constructors only where a pattern names one, and no pattern names one of such a type, so it needs no change. §5.9 calls a clause redundant when it can match no value, which read to the letter refuses the `Left(_)` that the check requires. It gains a sentence (*Decided*, point 1).

11. **A member may be declared.** `fn Quiet.compare` builds in the type's module, as it does for any type, and is never called.

12. **In a hash nothing changes.** A type's form holds its constructors in declared order (Appendix H), and a type with none holds the empty list. The prelude's `Never` is referenced by its qualified name, as a built-in type and a prelude's declared type both are, so no form that names it changes and the form's version stays 4. The log's entry counted a changed hash among the costs. It is not paid.

13. **Where an input ends at a line.** `type T` is a whole input. Today the prompt takes another line after it, so `type T`, then `= A | B`, declares a type of two constructors. After the item the first line declares `T`, and the second is refused, with a help. Line mode and a startup file take their inputs by the same rule (§11.2). In a source file `type T` followed by a line that opens with `=` is one declaration, as today. `ern format` writes a type's `=` on its first line, but after a line comment that follows the name, `type U // why`, where it opens the next.

14. **What is printed.** `type Quiet`, whole, in `ern doc`'s code block and in `:browse`. The session answers a type's declaration with its keyword and its name (§11.2), `type Shape` for a `Shape` of two constructors, and so for one of none. `:browse Prelude`, `:doc Int` and the prelude's page write a built-in type as `type Int` today, which after the item would read as a type with no constructor beside `type Never`, which is one. They write it as §9.1 and §9.2 list it, `Int`, `Address(m)`, `Map(k=, v)` (*Decided*, point 2).

## The texts

The receive's refusals keep their words for `Never`. For another type they name it and say what it is:

```
wait is declared with mailbox Quiet, a type with no constructor, and cannot receive
a function with mailbox Quiet, a type with no constructor, cannot receive
```

§5.2's refusal is unchanged, its label the name with its type, `halt : () -> Quiet`.

At the declaration:

```
Quiet has no constructor for `abstract` to hide
  help: write `export type Quiet`
`derives` follows a type's constructors, and Quiet has none
```

The help writes the declaration as written, without `abstract`. For one written without `export` this refusal comes before that of an abstract type that is not exported. The second text is for `derives` after a declaration without `=`, where the text would otherwise be `expected a declaration`.

Where the type is named as a value or as a pattern, today's text gains a help. The first is for a type the module or the session declares, and the second for any other, the prelude's `Never` among them:

```
unknown constructor Quiet
  help: Quiet is a type with no constructor; a type of one value is declared `type Quiet = Quiet`
unknown constructor Never
  help: Never is a type with no constructor, and has no value
```

An input that opens with `=`, at the prompt, in line mode and in a startup file, whatever input stood before it:

```
expected an expression instead of `=`
  help: an input ends with its line; write the `=` at the end of the line before it
```

Two helps of today lose a clause for such a type. The help for a type with no `compare` (§11.5) is ``give Quiet a compare, `fn Quiet.compare` ``, as it is for a foreign type. The help for a private type an exported signature names is `export Quiet`, without `` or export it as `export abstract type Quiet` ``.

## What the report gains

`TypeDecl`, at the head of §4 and in Appendix A:

```
TypeDecl    = "type" typename [ "(" typevar { "," typevar } ")" ]
              [ "=" Constructor { "|" Constructor } [ "derives" ( "compare" | "equality" ) ] ] .
```

Appendix A's closing prose, which lists what parses and a section refuses, gains: an `AbstractDecl` whose `TypeDecl` has no `=` parses, and §4.4 refuses it.

§3.1, for "The prelude declares `Unit`, the one-value type, §9.3; its only value is `Unit`. The empty type is `Never`, §3.7.":

> The prelude declares (§9.3) `Unit`, the one-value type, whose only value is `Unit`, and `Never`, a type with no constructor (§3.5).

§3.5, a paragraph after the one on a second positional field:

> A `type` declaration without `=` declares a *type with no constructor*: `type Quiet`, `type Void(a)`. Such a type has no value, at any arguments, and stands for no other type.

§3.5, for "A type declaration may end in `derives compare`":

> A type declaration with constructors may end in `derives compare`

§3.5, the paragraph on a selector, for "A type has the selector `f` when every one of its constructors has a named field `f`":

> A type has the selector `f` when it has a constructor and every one of its constructors has a named field `f`

§3.5's help for a group's types, ``declare `type Forest(a)` ``, writes a line that is now a declaration of its own, and reads ``declare `type Forest(a) = ...` ``.

§3.7 loses `Never` and the sentences on it. That a function that never returns may have a type variable as its result is §5.2's and §9.6's:

> `Address(m)` is an address of a process that receives `m`. `Reply(a)` is a one-shot address for the answer to a request, §6.6. The prelude types are listed in §9.

§3.8, for "A type declared `foreign type T` has no constructors: its values are made and used only by foreign functions":

> The values of a type declared `foreign type T` are made and used only by foreign functions

§4.3:

> `type` declares a sum type, with its constructors or with none (§3.5).

§4.4, a sentence after "An abstract type is exported: one the module keeps private is an error.":

> An abstract type with no constructor (§3.5) is an error.

§5.2, for "and the name's result is `Never` or a type variable":

> and the name's result is a type with no constructor (§3.5) or a type variable

§5.9, after the paragraph on redundancy, in its words:

> For coverage and for redundancy a position of a type with no constructor (§3.5) is taken to hold a value: `match e { Right(n) -> n }` on an `Either(Never, Int)` is missing `Left(_)`.

§6.2, "`n` is *unfixed*, and is `Never` (§9.1)" cites §9.3.

§6.8, the first paragraph. The second, on where `Never` is the mailbox type, stands, its citation for the entry process §8.1 and not §8.6, and so does the heading:

> A function receiving a type with no constructor (§3.5), `Never` among them, can send but never receive a message: a `receive` written in a body receiving one is a type error, and such a body waits a time with `Clock.sleep` (Appendix E.15). A function whose mailbox type is a variable, called at such a type, waits in its `receive` for a message that cannot come, and where nothing else can run the entry process faults with `Fault("deadlock")` (§8.6). No other wait of a process whose function receives such a type meets a fault that stands in its mailbox, one in the wrap of a `monitor` it asked for among them (§6.9): the process meets it as its function returns (§6.3).

§8.4, **What is checked**, after the paragraph on `Unit`:

> A type with no constructor (§3.5) matches no value: a foreign function whose result it is faults whenever it returns.

§8.4, **Addresses and answers**, for "except as an `Address(Never)`, through which no message passes":

> except as an `Address(m)` whose `m` is a type with no constructor (§3.5), through which no message passes

§9.1 loses `Never // the type with no values`, and §9.3 gains, before `Unit`:

```
type Never // no constructor, §3.5; the mailbox type where nothing fixed one, §6.8
```

§11.2, after its rule for `Enter`:

> An input that opens with `=`, as the line after a `type T` that Enter ran, is refused with the help ``an input ends with its line; write the `=` at the end of the line before it``, at a terminal, in line mode and in a startup file.

§11.4, after "an abstract type's without its constructors, `abstract type Stack(a) derives equality`":

> , and a built-in type as §9 lists it, `Map(k=, v)`

§11.5, in the line on §5.2's refusal, "of a mismatch where the call answers `Never`" reads "a type with no constructor".

§11.5, in the help for a type with no `compare`, for "each without its `derives compare` for a foreign type":

> each without its `derives compare` for a foreign type and for a type with no constructor

§11.5's list of the errors in what a module declares, each reported alone, gains an abstract type with no constructor. Its helps gain an item with the three other texts of *The texts*: the type's name as a value or a pattern, `abstract` on such a type, and `derives` after it.

Appendix F: *type with no constructor* is a new entry, "a type declared with `type` and no `=`; it has no value. §3.5."; *`Never`* is "the prelude's type with no constructor; as a mailbox type, a process that cannot receive. §3.5, §6.8, §9.3."; *sum type* is "a type declared with `type` (§4.3), with its constructors or with none. §3.5."; and *field selection* ends "where the type has a constructor and every one has it".

Appendix H, in the sentence on what a type holds, after "its fields in declared order":

> , and the empty list for a type with no constructor

Appendix H's "A type applied to its arguments names its constructor's reference" reads "the type's reference".

`docs/soundness.md`: section 3's grammar of types loses `Never`'s production, since `Never` is a declared type, and says there why such a type has no value: no construction makes one, the boundary's check takes none (§8.4), and where no check stands section 2's assumptions give none. Section 2's sentence that quotes §8.4's exception follows it. The three rules changed each refuse more, or let through an address nothing is sent to, so no argument changes.

The sentences stand in the working tree's report, written on 2026-12-08 and read cold in place, and are committed with the build.

## The guide

§7.2 gains, after its paragraph on `derives equality`:

> A type may take a parameter that none of its fields holds. Such a parameter only tells two types apart:
>
> ```ernest
> export type Meters
>
> export type Feet
>
> export abstract type Length(unit) = Length(Float)
>
> export fn meters(n : Float) : Length(Meters) =
>     Length(n)
>
> export fn feet(n : Float) : Length(Feet) =
>     Length(n)
>
> export fn add(Length(a) : Length(unit), Length(b) : Length(unit)) : Length(unit) =
>     Length(a + b)
> ```
>
> `Length.add(Length.meters(1.0), Length.feet(3.0))` is refused, `the types differ at Length.Meters and Length.Feet`. `Meters` and `Feet` are *tags*. Each is declared without `=`, a type with no constructor, of which no program holds a value, as the prelude's `Never` is (§4.1; report §3.5). A tag that a function is given as a value, so that its caller names the type by passing it, has one constructor, `type Meters = Meters`. A `foreign type` (§8.5) is no tag: it says that foreign code makes its values.

§8.5's "Ernest has no constructor for it and cannot match it", of a foreign type, reads "Ernest cannot construct it or match it". §6.5's "`Never`, the type with no values" stands.

## What stops building

Nothing a program of 0.13.0 writes. What changes is point 13's: at the prompt, in line mode and in a startup file, `type T` no longer waits for a line that opens with `=`.

## What it does not hold

- **Emptiness.** A type is read by its declaration, and no rule asks whether a type has a value. `type Feature = Feature(Never)` and `type Loop = Loop(Loop)` have none, and a `receive` at either builds, as today.
- **A variable.** A function whose mailbox type is a variable, called at a type with no constructor, waits for what cannot come, as §6.8 says of `Never` today.

## Weighed and not taken

- **A `match` that knows the type.** A constructor whose field is of a type with no constructor would need no clause, and a clause for it would be redundant, so `match e { Right(n) -> n }` on an `Either(Never, Int)` would build. It is what principle 3 asks, a clause no value reaches refused. It also refuses every clause on a scrutinee of such a type, and the grammar has no `match` without a clause. *Decided*, point 1.
- **`abstract type T` accepted.** A second spelling of `type T` that hides nothing.
- **`derives` accepted, a `compare` that answers `Equal`.** A member over no value.
- **A term of one word, *empty type*.** §3.1 uses the words today. A reader takes it for any type without a value, `Feature(Never)` among them, which the rules do not mean.
- **The receive's texts in one form for every type,** `Never` among them, `with mailbox Never, a type with no constructor`. `Never` is the type a first user meets there, through a spawn nothing fixed, and its name says it.
- **The session's answer to a type's declaration written whole,** so that `type T` alone says that `T` has no constructor. It is a line for every type declared, long for a long one, where the help at the refused `=` says what happened.

## Decided

The three points the readings left open, each decided with the user on 2026-12-08 as the session recommended.

1. **A `match` takes a position of such a type to hold a value** (point 10), as today, with §5.9's sentence. Principle 5 decides: it is the check that stands, and nothing in the tree matches at such a type. Not taken: a `match` that knows the type, which principle 3 asks and which can be taken later, when a program matches at such a type at site after site.
2. **A built-in type is printed as §9.1 and §9.2 list it** (point 14), `Int`, `Address(m)`, `Map(k=, v)`, by `:browse Prelude`, `:doc` and the prelude's page, with §11.4's clause. Principle 1 decides: a reader who has learned `type T` reads `type Int` as one. Not taken: `type Int` kept and stated.
3. **The texts** of *The texts*, as written there.
