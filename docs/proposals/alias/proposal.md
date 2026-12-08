# A type alias

Status: built, 2026-12-08 (the log's *A Type Alias, Built*). Taken in principle with the user on 2026-12-07 (the log's *A Type Alias, Taken in Principle*), the plan's item 244, third of the three changes to types in Milestone 0.14.0. Read against each owner it touches and read cold on 2026-12-08, which the directory's README holds, and its three open points decided with the user that day, with a fourth that the second brought (*Decided*). The user called it ready that day. Its sentences were then written in the working tree's report and read cold in place, which the README holds too, and a fifth point that the reading brought was decided with the user.

The new section of the report is written 3.12, without its sign, until it stands, since the documents' check reads a `§` as a citation of the report as it is. The runs are on the checkout at `0a6eae6d`. The probes are in [`probes/`](probes/), and the README says what each shows.

## The question

A program names a type that it writes at site after site with a wrapper, `type Mat3 = Mat3(Grid.Grid(Grid.Three, Grid.Three, Grid.F32, Float))`, and three things follow, each run on the checkout.

- **A wrapper is a new type.** Its values go to no function of the module whose type it wraps: `probes/grid/wrapped.ern` takes each one apart at every call of `Grid.multiply` and puts it back together after.
- **Without one the type is written whole.** `probes/grid/plot.ern` writes `Grid.Grid(Grid.Three, Grid.Three, Grid.F32, Float)` six times in three functions.
- **The library owns a pair its user writes.** `Grid.F32` goes with `Float` alone, and `Grid.Grid(Grid.Three, Grid.Three, Grid.F32, Int)` is an annotation no value has (`probes/grid/mixed.ern`).

And the reader of principle 1 writes `type Word = String`, as Standard ML and OCaml do, which today declares a constructor named `String` and is refused (§3.1). An alias is a second spelling of the type written whole, and principle 2's second case admits it, the spelling that reader predicts; §0's list of what that case has admitted gains it.

## What one writes

```
type alias Mat3 = Grid.Grid(Grid.Three, Grid.Three, Grid.F32, Float)

type alias Pair(a) = #(a, a)

fn view(rotation : Mat3, scaling : Mat3) : Mat3 =
    Grid.multiply(rotation, scaling)
```

`Mat3` is the type it names wherever it is written, and a printed type writes that type. Of `fn size(m : Mat3) : Mat3 = Grid.size(m)`, as the item would report it:

```
size.ern:4:5: the body does not have the declared result type: expected Grid.Grid(Grid.Three, Grid.Three, Grid.F32, Float), found Int
3 | fn size(m : Mat3) : Mat3 =
  |                     ---- result type Grid.Grid(Grid.Three, Grid.Three, Grid.F32, Float) declared here
4 |     Grid.size(m)
  |     ^^^^^^^^^^^^
```

## The design

1. **The form.** `type alias Name(a, b) = Type`, with `export` or without. `alias` is a word of Appendix A read by position, after `type`, and an identifier everywhere else (§2.4). A lowercase word cannot begin a type's name, so the token after `type` decides between a type and an alias (principle 4).

2. **An alias is its expansion.** Wherever `Name(A, B)` is written, an annotation, a field's type, a `foreign fn`'s signature and another alias's body among them, it is the body with `A` and `B` in place of `a` and `b`. An alias is no type: every rule reads the expansion, equality and ordering (§3.10), what is bound to a node (§3.11), generalization (§4.6), a member's resolution (§4.8), a type with no constructor (§3.5) and the foreign boundary's check (§8.4) among them.

3. **The expansion is one type.** It stands where the alias is written as a type in parentheses does, and so does each argument where the body holds it (§3.4). With `type alias Handler = (Int) -> Int`, `fn f() : Handler receiving M` receives `M` and returns a `Handler`, as `fn f() : ((Int) -> Int) receiving M` does, and not as the text `(Int) -> Int receiving M` would read. With `type alias Later(a) = () -> a receiving Msg`, `Later((Int) -> Int)` is `() -> ((Int) -> Int) receiving Msg`.

4. **Its parameters and its body.** The parameters are distinct type variables. Each occurs in the body, so that two arguments that differ give types that differ: `type alias Tagged(t) = Float` is refused, since `Tagged(Meters)` would be `Tagged(Feet)`. The body names no other type variable, as a constructor's fields name none (§3.9). A mark, `k=`, is refused in the body as in an annotation (§4.7). A mark on an argument in a foreign function's parameters, `Pair(a=)`, marks its variable once, though the body writes it twice: today `#(a=, a)` beside `element : a=` is refused as two marks, and `Pair(a=)` on a declared `type Pair(a)` builds.

5. **Always applied whole.** An alias is written with as many arguments as it has parameters, as a type is. Ernest has no type that takes a type, so nothing else could stand there. Today's text for a type written with another count names a module's own type qualified, `Argq.Pair takes 1 type argument, not 0`, and at the prompt by an internal name, `$Input1_1.Pair`, where §11.5 prints a name the module or the session declares plain. The build mends it for a type and an alias alike: `Pair takes 1 type argument, not 0`.

6. **What its body names.** The types and aliases in scope where it is declared, in a module wherever they are declared, as a type's fields do. An alias whose body names it, directly or through other aliases, is refused: `type alias Tree = List(Tree)`. A type is recursive through an alias as through its expansion: `type Tree = Node(Forest)` with `type alias Forest = List(Tree)` builds, and §3.9's rule for a recursive group reads the expansion.

7. **Where an error inside an expansion is reported.** An error that the body alone shows, an unknown type or a wrong count of arguments, is reported in the body, at the declaration. One that a use shows is reported at the alias as written there, and prints the expansion. For a type of a recursive group named at other parameters (§3.9), `Node(Forest)` over `type alias Forest = List(Tree(Int))`, the name in the body is labeled too, so that §3.9's help, ``write `Tree(a)` ``, has its place. A use of an alias whose declaration has an error draws no error of its own, as a use of a definition whose check failed does not (§11.5).

8. **Visibility.** An alias is exported or private as any declaration (§4.2). An exported alias's body names no type the module keeps private, which §4.2's rule for an exported declaration's type gives with today's text: `Mat3 is exported and its type names Cell, which this module keeps private`. A private alias may stand in an exported declaration's type, an exported type's fields and an exported alias's body, each of which is its expansion (*Decided*, point 1). Named by another module, a private alias is refused as private, as a private function is (*Decided*, point 2). So, built beside it, are a private type that no exported declaration names and its constructor, which today are unknown there, `unknown type Plain.Hidden` and `unknown constructor Plain.Hidden` (*Decided*, point 4).

9. **A name of the module's types.** An alias's name is unique among the module's types (§4.2), and may take a prelude type's name, as a type may. §3.1's refusal of a type whose one constructor is named as a type in scope holds of an alias's name too: `type Wrap = Names` reads as an alias of `Names`, and the help writes one, `Names` as written.

10. **No namespace, no member, no constructor.** A declared type is a nested namespace (§4.2 **Type members**), and an alias is none: `fn Pair.+` is refused, and a type's member is declared on the type. The grammar gives an alias no `derives` and no `abstract`, and each is refused with a text of its own (*The texts*). An alias's name is no constructor, and named as a value or a pattern it is an unknown constructor with a help.

11. **What is printed.** A printed type is the expansion: in a diagnostic, its message, its labels and its helps; at the shell, a value's type, `:type`, `:bindings`, `:browse`, completion, a signature and `Shift-Tab`; in `ern doc`, a function's head, a binding's type and the fields of a type's declaration; and in a fault the foreign boundary's check raises (§12.3). An alias's own declaration is printed whole, its body expanded where it names another alias: one that `grid.ern` declares is `type alias Mat3 = Grid(Three, Three, F32, Float)` on its page. The session answers its declaration with `type alias` and its name, `type alias Pair`, as it answers a type's with `type Shape` (§11.2), and `:bindings` and completion write it so.

12. **The interface.** A module's compiled interface carries each exported alias, its parameters and its body, each alias the body names written as its expansion, by which a dependent expands it (§11.1). Every type the interface carries is an expansion. Of a private alias it carries the name alone, and of a private type it does not carry whole its constructors' names, each left out of the interface's hash, so that a change to them recompiles no dependent (*Decided*, points 2 and 4).

13. **In a hash nothing changes.** An alias is no definition and has no form (Appendix H). A type a form holds is the expansion, and annotations are left out of the form today, so a program written with an alias hashes as the one written with the expansion. The form's version stays 4, and the item is additive.

14. **At the prompt.** `type alias P = Int` is a whole input. `type alias P` is not, since the grammar expects its `=`, so `Enter` takes another line, and `= Int` there finishes it (§11.2). An alias declared again stands for its new body in later inputs, and what earlier inputs declared keeps the types it had. A later input that declares again a type the alias's body names leaves the alias naming the one it named, as in OCaml's toplevel. A reload compiles again an alias of the session whose expansion names a type it changes, as it compiles again a declaration of the session's, and a declaration of the session's that names an alias whose body the reload changes or that it compiles again (§11.2's **Loading and reloading**, *Decided*, point 5).

15. **The formatter.** An alias's body stays on its `=`'s line when it fits, and otherwise begins the next line a step in, as a `let`'s does (§11.6). A type's arguments, a tuple type's and a function type's parameters already break one a line, which §11.6's brackets now name, so a long body needs no rule of its own.

## The texts

§3.1's refusal of a constructor named as a type keeps its message for a type and takes the alias's for an alias, and its help writes both forms, the type as written:

```
constructor List is named as the type List
  help: a name for List(String) is written `type alias Names = List(String)`, and a new type that holds one `type Names = Names(List(String))`
constructor Names is named as the alias Names
  help: a name for Names is written `type alias Wrap = Names`, and a new type that holds one `type Wrap = Wrap(Names)`
```

Its two helps where what is written does not read as the type, ``rename the constructor; A is a type this module declares`` and ``rename the constructor; A is a type the session declares``, read `an alias` for an alias.

At the declaration, each at the place named:

```
the alias Tree names itself
  help: a type that holds itself has a constructor, `type Tree = Tree(List(Tree))`
the alias A names itself through B and C
  help: a type that holds itself has a constructor, `type A = A(List(B))`
the parameter t of Tagged occurs nowhere in its body
  help: a parameter that only tells two types apart is a type's, `type Tagged(t) = Tagged(Float)`
type variable a is not a parameter of Items
  help: `type alias Items(a) = ...` declares it
```

A cycle is reported at the first of its aliases in source order, at the name in its body that leads into the cycle, the others named in the cycle's order. The parameter is reported at the parameter, and the type variable at the variable, as today. The help for a type's field, ``help: `type Box(a)` declares it``, writes a whole declaration of a type with no constructor since item 243, and reads ``help: `type Box(a) = ...` declares it``. A second declaration of an alias's name, an alias's or a type's, is today's `type Pair is declared twice`.

The parser's, each at the word it refuses:

```
Mat3 is an alias, which has no constructor for `abstract` to hide
  help: a type that hides what it holds has a constructor, `export abstract type Mat3 = Mat3(...)`
`derives` follows a type's constructors, and the alias Mat3 has none
```

The first is at `abstract`, and its help writes no `export` at the prompt (§11.2). The second is for `derives` after an alias's body, where the text would otherwise be `expected a declaration`.

A member, at its declared name, where today's text is `Pair is not a type declared in this module`:

```
Pair is an alias, and takes no member
  help: declare it on the type, `fn Vec.+`
```

The help stands where the expansion is a type the module declares, `Vec` written as the member's prefix is.

An alias named as a value or as a pattern, today's text with a help, where no other help of an unknown constructor stands:

```
unknown constructor Point
  help: Point is an alias of #(Int, Int), and has no constructor
```

The effect error whose annotation ends in a `receiving` (§11.5) labels it ``the `receiving` here is the result type's, and f receives nothing``. Where the `receiving` stands in an alias's expansion, `fn f() : Handler` over `type alias Handler = (Int) -> Int receiving Msg`, the label at the alias reads ``the `receiving` is Handler's, and f receives nothing``, and the help writes the alias with the mailbox type after, ``write `: Handler receiving Msg` ``.

Another module that names a private alias, a private type or a private type's constructor, the second and third today's for a private type an exported declaration names, and now for every private type:

```
Plain.Mat3 is an alias Plain keeps private
  help: `export type alias Mat3` in Plain exports it
Plain.Hidden is a type Plain keeps private
  help: `export type Hidden` in Plain exports it
Plain.Hidden is a constructor of Plain.Hidden, a type Plain keeps private
  help: `export type Hidden` in Plain exports it
```

## What the report gains

The sentences as they stand in the working tree's report, after its cold reading (the README's *The report's sentences, read cold*).

§0, principle 2's second case, for "as `e.f`, a number's literal forms and the raw string":

> as `e.f`, a number's literal forms, the raw string and a type alias

Appendix A, and the head of §4:

```
Declaration = [ "export" ] ( TypeDecl | AliasDecl | AbstractDecl | FnDecl | LetDecl | ForeignDecl ) .
AliasDecl   = "type" "alias" typename [ "(" typevar { "," typevar } ")" ] "=" Type .
```

Appendix A's paragraph on what decides a nonterminal gains, among its later tokens: "`type` a `TypeDecl` or an `AliasDecl` (`alias` after it makes an alias)".

§2.4, for "`needs` and `derives` are words ... and `derives` after a type declaration's last constructor (§3.5)":

> `needs`, `derives` and `alias` are words of Appendix A read by position, as a bitstring's specifiers are (§5.11), and identifiers everywhere else: `needs` after a `fn` declaration's parameters or result type (§4.9), `derives` after a type declaration's last constructor (§3.5), and `alias` after `type` (3.12).

§3.1 loses "There are no type aliases." Its next paragraph becomes two:

> A type whose one constructor is named as a type or an alias in scope other than its own is an error: `type Word = String` declares a constructor `String`, and is refused, and so is `type Names = List(String)`. Where what is written reads as that type or alias, its positional fields as many as its parameters, the help writes the alias and the wrapper, the type as written: `` a name for List(String) is written `type alias Names = List(String)`, and a new type that holds one `type Names = Names(List(String))` ``.
>
> Elsewhere, `type Failure = Down(String)`, the help is `rename the constructor; Down is the prelude's type`, or, for a type or an alias the module or the session declares, `rename the constructor; A is a type this module declares`, `the session declares` at the prompt and `an alias` for an alias.

The second's last sentence stands. The session's help is today's, which the report did not hold.

3.12, a new section after §3.11:

> ### 3.12 Type aliases
>
> `type alias Name(a, b) = Type` declares a *type alias*: wherever `Name(A, B)` is written as a type, it is `Type` with `A` and `B` in place of `a` and `b`, its *expansion*. `type alias Mat3 = Grid.Grid(Grid.Three, Grid.Three, Grid.F32, Float)`, `type alias Pair(a) = #(a, a)`. The expansion, and each argument where the body holds it, stands as a type in parentheses does (§3.4): with `type alias Handler = (Int) -> Int`, `fn f() : Handler receiving M` receives `M`. An alias is no type, and every rule reads its expansion.
>
> An alias's parameters are distinct type variables, and each occurs in its body. Its body names no other type variable. A mark is refused in its body as in an annotation (§4.7). A mark on an argument marks its variable once, whatever the body writes. An alias is written with as many arguments as it has parameters.
>
> Its body names the types and aliases in scope where it is declared. An alias whose body names it, directly or through other aliases, is an error: `type alias Tree = List(Tree)`. A type is recursive through an alias as through its expansion: `type Tree = Node(Forest)` with `type alias Forest = List(Tree)`.
>
> An error in an expansion that the alias's body shows is reported in the body, and one that a use shows, a type of a recursive group named at other parameters (§3.9) among them, at the alias as written there (§11.5).
>
> An alias is no namespace and has no member (§4.5), and its name is no constructor.

§4.2, for "The type of an exported declaration, and the field types of an exported type that is not abstract, may not name a type the module keeps private.":

> The type of an exported declaration, the field types of an exported type that is not abstract, and the body of an exported alias may not name a type the module keeps private. An alias the module keeps private may stand in each, as its expansion (3.12).

§4.2, for "No module and no type is named `Prelude`. Within a module, type names are unique and constructor names are unique across its types.":

> No module, no type and no alias is named `Prelude`. Within a module, type names, an alias's among them (3.12), are unique, and constructor names are unique across its types.

§4.2, "A module's own type or constructor" reads "A module's own type, alias or constructor" in **Declarations are local** and in **Qualified lookup**; and **Unqualified lookup**, for "A module may declare a type, a constructor, a function or a value with a prelude name": "a type, an alias, a constructor, a function or a value".

§4.3 gains, after its first sentence:

> `type alias` declares a type alias, 3.12.

§11.1's list of what a compiled module carries gains, after the inferred types of its exported declarations:

> - each exported alias, its parameters and its body, each alias the body names written as its expansion (3.12);
> - the name of each type and each alias it keeps private, and the names of the constructors of each private type it does not carry whole, by which a dependent refuses them as private (§11.5);

§11.2's **Commands**, `:bindings`, for "lists what the session declares, with their types": "lists what the session declares, each as **Printing** prints its declaration". `:browse`, for "a type as its page's code block writes it (§11.4)": "a type or an alias as its page's code block writes it (§11.4)".

§11.2's **Printing**, for "An input that is one name, `Io.readLine`, has its type printed as the name's declaration writes it, under the declaration's own variable names. A declaration is printed with its name and type, and a type declaration with its keyword and its name.":

> An input that is one name, `Io.readLine`, has its type printed under its declaration's own variable names. A declaration is printed with its name and type, a type declaration with its keyword and its name, and an alias with `type alias` and its name.

§11.2's **Scope** gains, after its second paragraph:

> An alias the session declares again stands for its new body in later inputs, and what earlier inputs declared keeps the types it had. A type that a later input declares again leaves an alias naming the one it named.

§11.2's **Loading and reloading**, after "the prompt uses the new version from then on." (*Decided*, point 5):

> So is an alias of the session whose expansion names such a definition (3.12), and a declaration of the session's, an alias among them, that names an alias whose body the reload changes or that the reload compiles again.

The sentence after it begins a paragraph of its own, "A declaration compiled again that no longer compiles", for "One that no longer compiles".

§11.2's **Completion**, for "a type after `:`": "a type or an alias where a type stands"; and for "a name with its type": "a name with its type, a type with its keyword, `type Shape`, an alias with `type alias`".

§11.2's **Documentation**, for "A name that is both a type and a module has both, the type's section first": "A name that is both a type or an alias and a module has both, the type's or the alias's section first".

§11.4, for "or a type declaration standing whole in §11.6's layout":

> or a type declaration or an alias standing whole in §11.6's layout, `type alias Pair(a) = #(a, a)`

and from "A type declaration writes its own name plain", a paragraph of its own:

> A type declaration or an alias writes its own name plain. Every other name in a declaration is printed as §11.5 prints one in a diagnostic of that module. An alias a declaration names is written as its expansion (3.12), in an alias's own body too.

§11.5 gains, before "A printed type elides an effect variable bound to none (§3.9).":

> A printed type writes an alias as its expansion (3.12).

§11.5's paragraph on a private name, for "A type a module keeps private and its compiled form carries (§11.1) ... and one of a type it does not carry is unknown.":

> A type a module keeps private, named by a dependent or at the shell's prompt, is refused as `Plain.Msg is a type Plain keeps private`, an alias as `Plain.Mat3 is an alias Plain keeps private`, a private function or binding as `Plain.start is a function Plain keeps private`, `a binding` for a binding, and a constructor of a private type as `Plain.Add is a constructor of Plain.Msg, a type Plain keeps private` (§4.2, §11.2).

Its help's list, "`export let`, `export type` and, for a foreign function, `export foreign fn` alike", gains `export type alias`.

§11.5, for "A diagnostic prints the name of a type, a function, a binding or a constructor plain": "the name of a type, an alias, a function, a binding or a constructor".

§11.5's list of the errors in what a module declares, each reported alone: "a constructor named as a type" reads "a constructor named as a type or an alias", "a type named `Prelude`" reads "a type or an alias named `Prelude`", and the list gains an alias that names itself, an alias's parameter that its body does not name, and a member of an alias.

§11.5's first item of *Other errors* gains:

> A use of an alias whose declaration has an error draws no error of its own.

§11.5's effect error, after "Where that annotation is a function type that ends in a `receiving`, the label says that the `receiving` is the result type's, and the help writes the result type in parentheses without it, the mailbox type after.":

> Where the `receiving` stands in an alias's expansion, the label says that it is the alias's, ``the `receiving` is Handler's, and f receives nothing``, and the help writes the alias with the mailbox type after, ``write `: Handler receiving Msg` ``.

§11.5's helps gain five items, after the one for a type with no constructor:

> - A type or an alias written with another number of arguments than it has parameters is refused at its name, `Pair takes 1 type argument, not 0`.
> - An alias that names itself is refused at the first of its cycle's aliases in source order, at the name in its body that leads into the cycle, as `the alias Tree names itself`, or `the alias A names itself through B and C`, the others in the cycle's order; an alias's parameter that its body does not name, at the parameter, as `the parameter t of Tagged occurs nowhere in its body`. Each has the help that writes the alias as a type whose one constructor holds its body, ``a type that holds itself has a constructor, `type Tree = Tree(List(Tree))` `` and ``a parameter that only tells two types apart is a type's, `type Tagged(t) = Tagged(Float)` `` (3.12).
> - A type variable that is no parameter, in a type's fields or in an alias's body, has the help that writes the declaration's head with it, ``help: `type Box(a) = ...` declares it`` and ``help: `type alias Items(a) = ...` declares it`` (§3.9, 3.12).
> - `abstract` on an alias is refused at the word with ``Mat3 is an alias, which has no constructor for `abstract` to hide``, its help ``a type that hides what it holds has a constructor, `export abstract type Mat3 = Mat3(...)` ``, and at the prompt without `export` (§11.2), and `derives` after an alias's body with `` `derives` follows a type's constructors, and the alias Mat3 has none ``. A member of an alias is refused at its declared name with `Pair is an alias, and takes no member`, its help ``declare it on the type, `fn Vec.+` `` where the expansion is a type the module or the session declares (3.12, §4.4).
> - An alias named as a value or as a pattern is an unknown constructor, with the help `Point is an alias of #(Int, Int), and has no constructor` where no other help of an unknown constructor stands. A type of a recursive group named at other parameters through an alias (3.12) labels the name in the alias's body.

§11.6's rule for a lambda's and a `let`'s body takes an alias's:

> **The body after a lambda's `=`, a `let`'s `=` or `<-`, or an alias's `=`, stays on its line when it fits**, whole or up to a brace that ends its first line, and a `let`'s up to a `then` that ends its first line too. Otherwise it begins the next line. A lambda, a `let` and an alias have no other rule of their own.

and its brackets, for "a call's arguments, a function's parameters": "a call's arguments, a type's arguments, a function's parameters, a function type's parameters", which the formatter breaks today and the rule did not name.

§12.2, "the call's alias", reads "the host's alias for the call"; §12.6, "a frame that carries an alias of its own", reads "a frame that carries a host's alias of its own". The host's word stands where §12.6 writes "the host's alias", and `alias` alone is the type alias.

§12.3, for "Each names the declared type.": "Each names the declared type, an alias as its expansion (3.12)."

Appendix F: *type alias* is a new entry, "a name for a type, declared with `type alias`; every rule reads the type it names, its expansion. 3.12."; *expansion*, "the type a type alias names at its arguments. 3.12."; and *compiled interface* gains "the names it keeps private".

Appendix H, **What is hashed**, for "a `foreign fn` and a `foreign type` are no definitions and have no hash":

> a `foreign fn`, a `foreign type` and a type alias are no definitions and have no hash

Appendix H, **What is left out**, gains: "an alias, each type the form holds being its expansion (3.12)".

Appendix E.0's shape rule 1, "No aliases, no argument-order variants", means a function under a second name, and after the item reads as a type alias. It reads "No second name for a function, no argument-order variants". Shape rule 7, "A type a module exports is listed in its section", reads "A type or an alias a module exports".

`docs/soundness.md`, section 3's first paragraph, which lists the conveniences the calculus leaves out, gains: a type alias is its expansion (3.12). No rule of the calculus changes. Its two sentences on the host's alias, in section 2 and in section 7, write "the host's alias" and "a host's alias of its own", as §12.6 does.

The sentences stand in the working tree's report, read cold there, and are committed with the build.

## The guide

§2.3's paragraph on a wrapper reads:

> A type that holds a string is a wrapper, `type Word = Word(String)`, a new type: a `String` is no `Word`, and a function that takes a `Word` takes no `String`. A name for a type that is long to write is an alias, `type alias Counts = Map(String, Int)`: `Counts` is `Map(String, Int)` wherever it is written, and the compiler prints `Map(String, Int)`. `type Word = String` is refused, since it would declare a nullary constructor named `String`, and its help writes both forms (report §3.1, 3.12).

§7.2 gains, after its paragraph on tags:

> A module that writes another module's type at site after site names it once, with an alias: `type alias Distance = Length.Length(Length.Meters)`. A `Distance` goes to `Length.add` as it is, where a wrapper would be taken apart first. An alias is no type, so `type alias Miles = Float` beside `type alias Kilometers = Float` tells nothing apart: that is the tags' job (report 3.12).

`guide/faq.md` drops "type aliases" from what Gleam has that Ernest lacks.

## What stops building

Nothing. `type alias` is refused today at `alias` (`probes/alias.ern`), and `alias` stays an identifier everywhere but after `type`.

## What it does not hold

- **A name that tells types apart.** `type alias Meters = Float` beside `Feet` looks like safety and gives none; a wrapper or a tag gives it.
- **An alias's name in what is printed.** A diagnostic, the shell, `ern doc` and a fault write the expansion, however long.

## Weighed and not taken

- **An alias's name kept in a diagnostic where it helps** (the log's entry): two forms in one diagnostic.
- **A parameter the body does not name, accepted.** `Tagged(Meters)` and `Tagged(Feet)` would be one type, which the reader takes for two.
- **`abstract type alias` as a hidden name.** A second spelling of `abstract type T = T(...)`.
- **An alias in a block.** A type is declared at top level, and so is an alias.
- **A private alias refused in an exported signature.** The signature's type is its expansion, which names nothing private, and `ern doc` prints it. *Decided*, point 1.
- **`unknown` kept for a private alias,** and for a private type that no exported declaration names and its constructor, which the log's *A Private Name Is Refused as Private* of 2026-10-31 had closed for a function. *Decided*, points 2 and 4.
- **The help at a value writing no expansion,** `Point is a type alias, and has no constructor`. The expansion tells the reader what to write instead, `#(1, 2)` for `Point(1, 2)`.

## Decided

The three points the readings left open, each decided with the user on 2026-12-08 as the session recommended, a fourth that the second brought, and a fifth that the cold reading of the report's sentences brought.

1. **A private alias may stand in an exported declaration's type, an exported type's fields and an exported alias's body** (point 8), as its expansion. Principle 1 is not in play: neither choice changes what a program means, only whether it is refused or asks a line more, an `export` on the alias, and there principles 2 to 5 decide and the report states the departure (§0), in §4.2's sentence. Principle 5 decides: what §4.2 reads is a type, and an alias is none. Not taken: refused, which makes a module export an alias its callers never see printed.
2. **A private alias that another module names is refused as private** (point 8), `Plain.Mat3 is an alias Plain keeps private`, the interface carrying its name. Principle 2 decides, as in the log's *A Private Name Is Refused as Private* of 2026-10-31: one answer for every private name a module holds, and `unknown` for what no module holds. Not taken: unknown there, as a private type that no exported declaration names is today.
3. **The texts** of *The texts*, as written there, the help at a value writing the expansion.
4. **A private type that no exported declaration names, and its constructor, are refused as private too** (point 8), built in this item beside the alias, since §11.5's paragraph holds them together. The interface holds such a type's hash by its qualified name already (`ern_canonical:interface/2`), and carries its constructors' names. Principle 2 decides, as for point 2. Not taken: `unknown` kept for them, with a line in the known issues.
5. **A session alias follows a reload** (point 14), decided by the user's word to decide it as the session recommended. An alias of the session whose expansion names a type the reload changes is compiled again, as a declaration of the session's is, and so is a declaration of the session's that names an alias whose body the reload changes or that it compiles again. Principle 1 decides: a declaration written with the alias does what the one written with the expansion does, and a session follows a module's changed alias as `ern build` does, through the interface. Not taken: the alias naming the type's previous version, as a binding does, which point 14 had: `fn show(m : C)` with a pattern of the new version failed and left scope, where `m : Counter.Msg` survived; and no declaration followed a module's changed alias, since an alias has no hash.
