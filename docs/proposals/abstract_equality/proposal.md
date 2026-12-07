# Equality stops at another module's abstract type

Status: it matures. Taken in principle with the user on 2026-12-07 (the log's *Equality Stops at Another Module's Abstract Type*), the plan's item 242, first of the three changes to types in Milestone 0.14.0. Read against each owner it touches and read cold on 2026-12-07, which the directory's README holds, and its five open points decided with the user that day (*Decided*). The user called it ready that day. It was built on 2026-12-08, from the README's *For the build* (the log's *Equality Stops at Another Module's Abstract Type, Built*).

The runs are on the checkout at `47cbff59`. The probes are in [`probes/`](probes/), and the README says what each shows.

## The question

Outside its module an abstract type has no constructor and no selector (§3.5, §4.4), its value shows as `<abstract>` (Appendix E.1), and §4.6 does not read through it. `==` reads through it. So `a == b` on another module's abstract values answers from fields the reader cannot see, and the type's author cannot refuse it.

Three things follow today, each run on the checkout.

- **Every comparison answers.** With `export abstract type Stack(a) = Stack(List(a))`, another module's `a == b`, `Box(a) == Box(b)` for its own `type Box = Box(Stack.Stack(Int))`, `List.contains([a], b)` and `Map.put(Map.empty, a, 1)` all build and answer from the list inside.
- **An author refuses `==` only through what the type hides.** ernest-matrix's matrix is a host reference, on which `==` is the host's identity: two matrices of equal elements are not equal. Wrapping it in an abstract type refuses nothing. The library refuses `==` by holding a function in the type.
- **A refusal names what is hidden.** `==` on two values of `Tcp.SocketMsg` is refused with `which contains a reply`, and on an abstract type that holds a function with `which contains a function`. The type's fields are its module's alone, and the text reads them out.

## What one writes

An abstract type's author decides whether other modules compare it. A declaration that says nothing keeps equality to its module:

```
// stack.ern
export abstract type Stack(a) = Stack(List(a))
```

```
// main.ern
fn same(a : Stack.Stack(Int), b : Stack.Stack(Int)) : Bool =
    a == b
```

```
main.ern:2:5: `==` is not defined on Stack.Stack(Int), an abstract type that derives no equality
1 | fn same(a : Stack.Stack(Int), b : Stack.Stack(Int)) : Bool =
2 |     a == b
  |     ^^^^^^
  | = help: end Stack's declaration in stack.ern with `derives equality`
```

One that ends in `derives equality` gives every module the equality of its representation:

```
export abstract type Stack(a) = Stack(List(a)) derives equality
```

`derives compare` gives it as well. Inside `stack.ern` a stack is compared as before, by every definition there, a test included.

## The design

1. **The rule.** In a module other than the one that declares it, an abstract type is without equality unless its declaration derives `equality` or `compare`. `==` and `!=` on its value are a type error, and so is the equality constraint instantiated with it (§3.10).

2. **Where a comparison stands.** `==` is read in the module that writes it. A constraint is read in the module that instantiates it, at a call or at a name taken as a value, where §3.10 checks it today. So `fn same(a, b) = a == b` in any module compares stacks where `stack.ern` uses it, and nowhere else. `Test.equal` carries the constraint and takes no rule of its own: a module's tests stand in the module.

3. **A type that holds one.** A type that holds an abstract type without equality is without equality: a tuple, a list, a `Map`'s key, and a declared type through its fields. The program's own `Box` above is without equality in its own module too. "Holds" is §3.10's, unchanged, and §3.11 and §4.6 read it as before.

4. **Inside the module.** The module's own abstract type is read as any declared type is, as today.

5. **`derives equality` adds nothing to the type.** It gives no member and no code, and `==` stays the one structural comparison (§4.8). It is not in the type's form, as `abstract` is not (Appendix H), so a hash does not change with it.

6. **`derives compare` gives equality too.** An order holds an equality: `a <= b && b <= a` builds wherever `<=` does. A type with a derived order and no `==` would send every reader to `compare(a, b) == Equal`, and every abstract type with an order would write two marks.

   The two can differ. Where a field's own `compare` is declared and says `Equal` for two values that `==` tells apart, the derived `compare` does too, as §3.10 says of a derived `compare` today. A private `type Name` ordered without case, inside `abstract type User = User(name : Name) derives compare`, has `compare(a, b) == Equal` true and `a == b` false for "Ann" and "ann", run on the checkout. So `derives compare` on an abstract type opens the representation's equality, which is finer than the order there. An author who wants the order alone declares `fn User.compare`, which gives no equality: its `Equal` is the author's promise.

7. **One of the two.** `derives` names `compare` or `equality`, never both. A type that derives `equality` may declare a `compare` of its own.

8. **A type that derives is read as any declared type.** Its fields are read from the module where the comparison stands, with its arguments in place of its parameters. So `OrderedSet.Set((Int) -> Int)` is without equality, as `List((Int) -> Int)` is. And an abstract type that derives `compare` over a field without equality there is without equality. With another module's `Key`, which declares its `compare` and derives nothing, `abstract type Entry = Entry(key : Key.Key, n : Int) derives compare` has its order and no `==`, in its own module and outside. A type with a declared `compare` over a function is such a type today.

9. **`derives equality` is refused where it can give no module equality.** That is where a field's type is without equality in a module that declares none of the types the field names, the type's parameters read as types with equality: a function type, or an abstract type that derives nothing, the module's own among them. `abstract type Ticket = Ticket(id : Int, note : () -> Int) derives equality` is refused, and so is `abstract type Tree(a) = Leaf(a) | Node(Forest(a)) derives equality` beside an abstract `Forest(a)` that derives nothing. The text alone shows that the mark has no effect (principle 3), as `derives compare` is refused over a field with no `compare` (§3.5). So a type that derives `equality` has it wherever its arguments do.

10. **`derives equality` is written on an abstract type alone.** On any other type it is refused: the type is compared wherever its constructors are seen, so the mark has no effect (principle 3). That refusal is the only one of the mark there, whatever the fields hold. Each refusal of the mark ends the module's check and is reported alone, as a `compare` that cannot be derived is (§11.5).

11. **What stays.** A foreign type keeps the runtime's exact equality, and so do `Process` and a value `Foreign.term` took. The fields of an abstract type are read as before for a function type, an address or a reply by §3.11 and by §3.9's value positions.

12. **At the prompt.** An input is a module of its own, and an `abstract type` keeps its constructors to the input that declares it (§11.2). It keeps its equality there too, unless it derives. A type declared again with its hash unchanged is the type it was, and takes `abstract` and `derives equality`, which are not in its form, as the later declaration writes them, so that the refusal's help works at the prompt. `derives compare` is in the form, so a type declared again with it is another type, as today. Each input that declares the type sees its constructors, as today. Today the first declaration's `abstract` stays whatever the later one says: after `abstract type V = V(Int)` and then `type V = V(Int)`, which the session echoes as `type V`, `V(1)` is refused as the constructor of an abstract type, run on the checkout.

13. **Where the mark is printed.** An abstract type's line ends in its `derives`: `abstract type Stack(a) derives equality` in `ern doc`'s code block, in `:browse`, and in Appendix E's listings. Today the line of an abstract type that derives `compare` does not say so.

14. **A refusal names nothing hidden.** Outside its module, an abstract type that is without equality at arguments with equality is named alone, with no help, and its field is not. By points 1 and 9 only a type that derives `compare` reaches that text, point 8's `Entry`. A type without equality through its arguments, `OrderedSet.Set((Int) -> Int)`, keeps today's text, `which contains a function`.

## The texts

On the type itself, on a type that holds it, and on point 8's `Entry`. `!=` is refused in the same words, as it is today:

```
`==` is not defined on Stack.Stack(Int), an abstract type that derives no equality
`==` is not defined on Box, which contains Stack.Stack(Int), an abstract type that derives no equality
`==` is not defined on Entry.Entry, an abstract type whose fields have no equality
```

The constraint's refusal keeps its form:

```
Stack.Stack(Int), an abstract type that derives no equality, does not support equality, which List.contains requires of its first argument
```

The help names what to write, as §11.5 does for a type with no `compare`. It stands where the job or the session compiles the type's source and the declaration would take the mark (point 9), the file written as a diagnostic's is:

```
help: end Stack's declaration in stack.ern with `derives equality`
help: declare Stack again with `derives equality`
```

The second is for a type the session declares. For any other type, a library's or a named package's among them, there is no help: nothing a program writes gives it equality.

At the declaration:

```
Ticket cannot derive equality: () -> Int has no equality
  help: remove `derives equality`; no other module can compare a Ticket
Tree cannot derive equality: Forest(a) has no equality
  help: end Forest's declaration with `derives equality`
Point derives equality and is not abstract
  help: remove `derives equality`; only an abstract type takes it
`derives` names compare or equality, not the name `show`
`derives` names one of compare and equality
  help: `derives compare` gives an abstract type its equality too
```

The last is for a `,` after the word `derives` names, where today's text is `expected a declaration`.

## The library

Five of the library's ten abstract types have equality today. The other five are message types that hold a reply, `Tcp.ListenerMsg`, `Tcp.SocketMsg`, `Fs.FileMsg`, `Os.ProgramMsg` and `Supervisor.GroupMsg`, and are compared nowhere.

| Type | Its representation | `derives equality` |
|---|---|---|
| `OrderedSet.Set(a)` | a list in order | yes: the guide and the doc blocks compare two sets |
| `OrderedMap.Map(k, v)` | a list of pairs in order | yes: the doc blocks compare two maps |
| `Clock.Alarm` | a host reference | yes: §3.10 and E.15 name its equality |
| `Random.Seed` | the generator's state | yes: `Random`'s own doc blocks compare two results of `nextInt`, each a `#(Seed, Int)`, and `Seed`'s says that a seed can be compared |
| `Peer.Service(m)` | a name and a hash | yes: a service is data, and a program's record that holds one keeps its `==` |

The toolchain's own Ernest, the shell and the site's tools, takes the mark where the build under the rule refuses a comparison.

## What the report gains

Appendix A, `TypeDecl`:

```
TypeDecl    = "type" typename [ "(" typevar { "," typevar } ")" ] "="
              Constructor { "|" Constructor } [ "derives" ( "compare" | "equality" ) ] .
```

§2.4: `equality` is a word read by position after `derives`, as `compare` is.

§3.5, for "`derives` names `compare` and nothing else":

> `derives` names `compare` or `equality` (§4.4).

§4.2's **Type members** says `derives compare` where it says "a `derives` over a field of its type".

§3.10, the first paragraph. Its sentence on a foreign type stands between the two below, and the sentence on what a type holds moves here from the paragraph on the constraint, in its own words:

> `==` and `!=` are structural. On a value of a type *without equality* they are a type error, and on every other value they are defined. A type is without equality where it is a function type, the type of an address or of a reply, or another module's abstract type that derives neither `equality` nor `compare` (§4.4), and where it holds one of them. A tuple holds its components, a built-in or a foreign type its arguments, and a declared type the types of its fields, its arguments in place of its parameters. Another module is one other than the module that writes the `==` or that instantiates the constraint (below).
>
> `==` on a value of an abstract type compares its representation.

§3.10, the paragraph on the constraint:

> A function that applies `==` to a value of a type variable gives that variable an *equality constraint*, inferred and never written; instantiating it with a type without equality is a type error at that call site.

§3.10, for "is rejected at its first operation", since a `Map` made in the key's module is met in another:

> A value of such a type over a type without equality is rejected at each operation on it.

§4.4 loses "and `==` compares its representation (§3.10)", and gains a paragraph:

> An abstract type's declaration may end in `derives equality`, which gives the type its equality in other modules (§3.10): `export abstract type Stack(a) = Stack(List(a)) derives equality`. It gives the type no member. On a type that is not abstract it is an error. On an abstract type it is an error over a field whose type is without equality (§3.10) in a module that declares none of the types the field names, the type's parameters read as types with equality: `export abstract type Ticket = Ticket(id : Int, note : () -> Int) derives equality` is refused, `Ticket cannot derive equality: () -> Int has no equality`.

§11.2, for its sentence on a type declared again. That an abstract type keeps its equality to the input that declares it follows from an input being a module of its own, and takes no sentence:

> A type declared again with its hash unchanged is the type it was, abstract or not and deriving `equality` or not as the later declaration writes it.

§11.2's `:browse` writes a type as its page's code block does, and loses "whole, with its constructors and their fields" for an abstract type.

§11.4, after "or a type declaration standing whole in §11.6's layout":

> , an abstract type's without its constructors, `abstract type Stack(a) derives equality`.

§11.5, beside the help for a type with no `compare`:

> Where `==` or the equality constraint meets another module's abstract type that derives neither `equality` nor `compare` (§3.10), the help names the declaration to end, ``end Stack's declaration in stack.ern with `derives equality` ``, for a type whose source the job or the session compiles, its file written as a diagnostic's is, and ``declare Stack again with `derives equality` `` for a type of the session, each where the declaration may end so (§4.4); for any other there is none. A `derives equality` refused over a field that holds such a type has the same help. An abstract type that derives `compare` and is without equality at arguments with equality is named outside its module without its fields, `Entry.Entry, an abstract type whose fields have no equality`, and has no help.

§11.5's list of the errors in what a module declares, each reported alone, gains the two refusals of `derives equality`.

Appendix H, for "Whether a declaration is exported, and whether a type is abstract, is not in its form":

> Whether a declaration is exported, whether a type is abstract, and whether it derives `equality`, is not in its form.

Appendix F: *abstract type* gains "and which another module compares only where it derives `equality` or `compare`"; *derives* names both words; and *without equality* is a new entry, of a type in the module that compares it.

Appendix E's listings gain the mark, E.13, E.15, E.25, E.26 and E.27, with E.0 rule 7's example.

`docs/soundness.md` 6.10: outside its module `==` on an abstract type is refused where it derives neither, which narrows what builds and changes no answer, so the argument stands as it is and its second sentence is rewritten.

The sentences stand in the working tree's report, written on 2026-12-07 and read cold in place, and are committed with the build.

## What stops building

It is not additive. A program for 0.13.0 that compares another module's abstract value stops building until the type's declaration ends in `derives equality`:

- `==` and `!=` on the value, or on a value of the program's own type that holds it;
- the value as a `Map`'s key or a `Set`'s element, and as an argument of `List.contains`, `Test.equal` and any function that carries the constraint;
- an exported declaration's doc example that compares its module's abstract type, since such an example is compiled outside the module (§11.2);
- the same on a library's type that takes no mark.

Nothing changes what a program that builds answers. `CHANGES.md` says so in 0.14.0's section, with the refusal's text.

## What it does not hold

- **Foreign code.** `Foreign.term(a) == Foreign.term(b)` builds and compares the two terms, as it does for two functions. `Foreign.term` is where a value crosses to foreign code, and what foreign code does with a value is its promise (§4.7).
- **An order beside its equality.** Point 6: under `derives compare`, `==` may tell apart what the order calls `Equal`.
- **The equality itself.** A type that derives is compared by its representation. An author who wants another equality exports a function, and gives the type no mark.

## Weighed and not taken

- **A mark that refuses, with `==` open by default.** The author who does not think of it keeps representation equality, which is today's surprise.
- **No mark, and an exported `equal`.** A `Map`'s key and `List.contains` need the constraint, which a function cannot give.
- **`derives ==`.** `derives compare` names the member the type gains, and `derives ==` would read as a member `Stack.==`, which §4.8 says no type has. The mark gives the constraint as well as the operator, and "equality" is the report's word for both. Standard ML's reader knows the word: a signature's `eqtype` is what lets an abstract type be compared.
- **`derives equality` accepted on any type, as a check that the type has equality.** A second job for the mark, and one no program needs: the comparison that needs equality is refused where it stands.
- **`derives equality` accepted over a field without equality, and the comparison refused where it is written.** The declaration then promises what no site can use.
- **A type that derives read as its own module reads it,** so that `Tree` above is compared outside though `Forest` derives nothing. A second reading beside §3.10's one, where a mark on `Forest` says the same.
- **`derives compare` refused on an abstract type over a field without equality.** It refuses an order that builds today, for the sake of an equality its author did not ask for.

## Decided

The five points the readings left open, each decided with the user on 2026-12-07 as the session recommended.

1. **`derives compare` gives equality** (point 6). The log's reason, that refusing `==` would hide nothing, is false where a field's declared `compare` is coarser than its `==`. It stands, on the reason point 6 gives. Not taken: `derives compare` gives none, the grammar takes a list, and an abstract type with an order and an equality writes `derives compare, equality`.
2. **The spelling.** `derives equality`, which the log called provisional, for the reasons under *Weighed and not taken*.
3. **The two refusals at the declaration** (points 9 and 10). Both, each on principle 3. The first has the author meet a mark that gives nothing at the declaration, and not a user of the type at a comparison. The second can be relaxed later and break no program.
4. **A type declared again at the prompt takes the later declaration's `abstract` and `derives equality`** (point 12). Taken. The session echoes the later line, and the refusal's help would otherwise name a step that changes nothing.
5. **`Random.Seed` and `Peer.Service` take the mark.** The log gave them none, since nothing in the tree compares one, searched by name. One comparison holds a seed without naming it: `Random`'s doc blocks show that a seed gives the same sequence with `Random.nextInt(Random.seed(42), 100) == Random.nextInt(Random.seed(42), 100)`, two values of `#(Seed, Int)`. The mark asks whether the representation's equality is the value's, and it is for both: `Seed`'s doc block says that a seed "can be stored, compared and sent to another node", and two services are equal where their names and message types are. Without it a program's own record that holds one loses `==` and `Test.equal`, with nothing it can write to get them back. `Peer.name` compares two services of one message type already, so the service's mark rests on that record alone.
