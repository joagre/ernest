<picture>
  <source media="(prefers-color-scheme: dark)"
          srcset="../assets/ernest-combined-dark.svg">
  <source media="(prefers-color-scheme: light)"
          srcset="../assets/ernest-combined-light.svg">
  <img src="../assets/ernest-combined-light.svg" alt="Ernest" width="256">
</picture>

# Programming in Ernest

This guide teaches Ernest to a programmer who has used a functional language. It assumes immutable values, sum types, pattern matching, functions as values and recursion, and shows only how Ernest writes them. Processes and messages it teaches from the start, since their types are what is new; a reader who knows Erlang will recognize the model, and §10 says what carries over; one who knows Gleam finds the likeness in [the questions](faq.md). Nothing of Ernest or of its report needs reading first.

Each of sections 1 to 8 builds on the ones before it and has an exercise, whose answer is in §12. A complete program is shown whole, and a fragment is part of the program around it. Each complete program in the guide compiles as shown and prints what is shown after it, and the guide's tests run every one. Where a process fails, `ern run` reports it on standard error, and where that line falls among the program's own lines may differ from run to run. A program the compiler refuses is shown with what the compiler says of it. The language is defined by the report, in three files under [`report/`](../report/language.md), to which the guide points where a question turns on a detail.

**Contents**
<!-- contents -->
- [0. What the compiler refuses](#0-what-the-compiler-refuses)
- [1. Run a program](#1-run-a-program)
- [2. Compute with immutable values](#2-compute-with-immutable-values)
- [3. Pass behavior](#3-pass-behavior)
- [4. Run a protocol](#4-run-a-protocol)
- [5. Manage process lifetime](#5-manage-process-lifetime)
- [6. Handle failure](#6-handle-failure)
- [7. Organize code](#7-organize-code)
- [8. Cross boundaries](#8-cross-boundaries)
- [9. Tools](#9-tools)
- [10. From Erlang](#10-from-erlang)
- [11. The design](#11-the-design)
- [12. Answers to the exercises](#12-answers-to-the-exercises)
- [13. Reading further](#13-reading-further)
<!-- /contents -->

Beside the guide: [Why Ernest](why.md), the argument for the design, and [Frequently asked questions](faq.md).

## 0. What the compiler refuses

Ernest is a functional language for concurrent programs, built on two ideas. A function computes a value from its arguments, and the compiler infers its type. A process runs a function and receives messages in its mailbox, and processes are how a program acts on the world. A function that receives says so in its type, and runs only in a process whose mailbox takes what it receives. A process receives messages of one type, which the compiler checks every send against, and a process started on another *node*, a program started so that it talks with others (§8), brings its code along: nothing is installed there first. The other rules say where the two meet: what a function may do in the process that runs it, and what may be sent to a process.

The rules let the compiler find, before the program runs, the mistakes programs are prone to. Two follow, each as a program and what `ern build`, the compiler, says about it.

**A message the process does not take.** The counter receives `CounterMsg`, so the address `spawn` returns, where a `send` goes, takes a `CounterMsg` and nothing else.

```ernest-rejected
type CounterMsg = Inc(Int) | Get(Reply(Int))

fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) ->
            count(total + amount)
      | Get(reply) -> {
            answer(reply, total);
            count(total)
        }
    }

export fn main() : Unit = {
    let counter = spawn(fn() = count(0));
    send(counter, "increment")
}
```

```console
$ ern build message.ern
message.ern:15:19: the argument does not fit send: expected CounterMsg, found String
14 |     let counter = spawn(fn() = count(0));
15 |     send(counter, "increment")
   |     ---- send : (Address(a), a) -> Unit
   |                   ^^^^^^^^^^^
```

An error in a module's source has this form: the position as `file:line:column`, the message, and the source with the error's span underlined with `^`. A span the error depends on is underlined with `-` and labeled, here the type of `send`, whose two arguments must agree. The names in these examples, `spawn`, `send`, `receive`, an address, `Reply`, `answer`, and `receiving`, are taught in §1 to §4; here only the errors matter.

**A failure dropped.** `Fs.write` returns `Either(Io.Error, Unit)`, a value that is `Right(Unit)` or `Left(error)` (§2.7): the file was written, or the reason it was not. Its last argument, `1000`, is how many milliseconds it may take, after which it answers `Left(Io.Timeout)`. A statement in a block must be `Unit`, so a statement cannot drop the failure; `let _ = ...` discards it where that is meant. A failure bound to a name the code never reads is not reported, since the compiler says nothing of what is merely unused (report §0).

```ernest-rejected
export fn main() : Unit = {
    Fs.write(Path("notes.txt"), String.toUtf8("buy milk"), 1000);
    Io.println("saved")
}
```

```console
$ ern build notes.ern
notes.ern:2:5: this statement's value is discarded: expected Unit, found Either(Io.Error, Unit)
1 | export fn main() : Unit = {
2 |     Fs.write(Path("notes.txt"), String.toUtf8("buy milk"), 1000);
  |     ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  | = help: `let _ = ...` discards it on purpose
```

`Path` is a type of the prelude (§2.9): a file's path, a constructor around its text (report §9.3).

These rules come from one design. [Why Ernest](why.md), beside this guide, argues what Ernest adds to the parts it takes from Erlang, ML and Unison; the first refusal above is its second claim at work, the mailbox in the function's type, and the second is principle 3, that nothing is invisible, a failure least of all (report §0).

## 1. Run a program

A program is a module that exports a function `main`. Put these lines in `hello.ern`, a file named by lowercase words joined by `_` (§7.1):

```ernest
export fn main() : Unit =
    Io.println("hello, world")
```

Compile and run, with `ern` installed as the [README](../README.md) says:

```console
$ ern build hello.ern         # produces hello.erc
$ ern run hello.erc          # runs main()
hello, world
```

`ern` is the whole toolchain, and its first word is the job. `ern build` compiles a `.ern` file to a compiled module, `.erc`. `ern run` loads it and the modules it uses, the standard library among them, starts the runtime's processes, and calls `main`. §9 lists the options a program first needs, and `ern <job> --help` the rest.

### 1.1 What the line says

`fn` begins a function definition, and `export` makes it visible outside the module. `ern` runs the function `main` of the module it loads; `--main` names another (§7.1).

`: Unit` is the result type, written after the parameters as a parameter's type is written after its name. `Unit` is a type with one value, also written `Unit`, the result of a function whose work is its effect.

`main` runs in the process the program starts it in, the *entry process*. A function that receives messages says so after its result type, `receiving` and the type it receives (§3.4, §4.1); one that only sends, as `main` does here through `Io.println`, says nothing. Types may also be left out, and the compiler infers them (§3.3).

`Io.println` sends its text to standard output's process, which the runtime provides and `Io` alone reaches: a process of the runtime is used through its module, never by `send`. `Io.printlnError` sends to standard error's, so a program whose output another program reads can still report trouble. Sending to a process of the runtime is one of the two ways a program reaches the world; the other is `foreign fn` (§8).

`Io.debug(x)` prints a value as its literal or construction is written, where it has one, to standard error, and returns it, so it wraps an expression where it stands: `let n = Io.debug(f(x))`. `Io.show(x)` is the text it prints, a value as its source would write it (report Appendix E.1). A number's or a `Bool`'s own text is its type's `toString`, `Int.toString(3)`, which `String.toInt` and its kin read back.

### 1.2 The shell

`ern shell` starts a shell. An input is an expression, a declaration, or a `let`. It is checked and run when it is entered, after any input still running, and an expression's value is printed with its type and kept as `it`. The inputs below use lists and functions, which §2 and §3 teach; here only the shell matters.

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> 1 + 2
3 : Int
> let xs = [3, 1, 2]
xs : List(Int)
> List.sort(xs)
[1, 2, 3] : List(Int)
> fn square(n : Int) : Int = n * n
square : (Int) -> Int
> List.map(xs, square)
[9, 1, 4] : List(Int)
> Io.println("hello")
hello
```

The first line names the release of `ern` and the session's number, which counts the sessions a node has had, a plain shell's own being 1 (§9.3, report §11.2). A value of type `Unit` prints nothing, so the last input shows only what it wrote. An error at the prompt is placed as `input n:line:column`, `n` counting what is entered, commands among them (report §11.2). A command begins with `:`. `:type e` prints the type of `e` without running it, `:doc List.sort` prints the documentation of `List.sort`, and `:help` lists the rest.

`ern shell hello.erc` starts the shell with the compiled module in scope, as it was built, and its `main` running beside the prompt; a `main` that reads lines, bytes or keys faults there, and is run with `ern run` (report §11.2). `:load Hello` at the prompt compiles the module where its source has changed, says what it loaded and runs nothing (§9.3). A module without `main` is put in scope with nothing running. The prompt sees a module's exported names; a private `fn` is tried by entering it at the prompt, or by exporting it.

A process that faults, that meets an error it did not expect (§6.3), is reported at the prompt with the place it was spawned. An input that faults itself is reported as `fault:` and its cause, the fault's trace beneath.

`Tab` completes the word before the cursor, and `Shift-Tab` shows what the name at the cursor is: its declaration and the first sentence of its documentation. §9.3 has the rest of the shell: the terminal's keys and its screen, completion in full, the other commands, and loading a module from its source.

### 1.3 Reading input

A program's first input is its command line. `main`, the *entry point*, the function the program starts with, takes no arguments: the words after the `.erc` file on `ern run`'s line are `Os.arguments`, a list of strings. `Os.arguments` is a top-level binding and not a function, so it is written without parentheses, as `Os.workingDirectory` below is. The shell's command line is its own, and in the shell `Os.arguments` is the empty list.

```ernest
export fn main() : Unit =
    match Os.arguments {
        [] -> {
            Io.printlnError("usage: greet name...");
            Os.exit(2)
        }
      | names ->
            List.forEach(names, fn(name) = Io.println("hello, \{name}"))
    }
```

```console
$ ern run greet.erc Ada Grace
hello, Ada
hello, Grace
```

`match` takes the first clause whose pattern fits the value: `[]` fits the empty list, and `names` fits any other and names it (§2.3). A block, `{ ...; ... }`, runs its statements in order (§2.2), `fn(name) = ...` is a function written in place (§3.2), and `\{name}` in a string writes `name`'s value into it (§2.1).

`Os.exit(status)` ends the program with that exit status. A program whose `main` returns exits with 0, and one whose entry process faults exits with 1. A variable of the environment is asked for by its name: `Os.getEnv("HOME")` answers `Some(dir)` where the home directory is set, and `None` where it is not, the two values of `Optional` (§2.3). The directory the program was started in is `Os.workingDirectory`, and a relative path names a file under it.

`Io.readLine()` waits for a line of standard input and answers `Some(line)`, or `None` at its end. A program that reads its input to the end loops:

```ernest
export fn main() : Unit =
    match Io.readLine() {
        Some(line) -> {
            Io.println(String.toUpper(line));
            main()
        }
      | None ->
            Unit
    }
```

```console
$ printf 'hello\nworld\n' | ern run upper.erc
HELLO
WORLD
```

Standard input is read as UTF-8, and a line that is not faults the process that read it. Input that is not text is read as bytes: `Io.read()` answers `Some(bytes)` with what has arrived, and `Io.write(bytes)` writes bytes to standard output as they are. Lines and bytes come from one stream, so a program can read a line and then the bytes after it. A program reads lines or single keys, not both: `Terminal.subscribe` gives keys as they are pressed, or answers `Left(Io.NotATerminal)` where standard input is not a terminal, so that the program can read lines instead (report §12.1).

### 1.4 A taste of the rest

A process started on another node is sent the code it lacks, and its address is used as any other, which §8.1 teaches. The whole picture in an evening is [the tour](../tour/README.md), whose chapter 2 starts a counter from the shell on a node that holds none of its code.

### 1.5 Exercise

Consider hello-world written with `Io.debug`, which prints its argument and returns it (§1.1), (a) with no annotation:

```ernest
export fn main() =
    Io.debug("hello, world")
```

and (b) with `: Unit`, as §1 writes `main`:

```ernest-rejected
export fn main() : Unit =
    Io.debug("hello, world")
```

Which of these compile, what type does each give `main`, and which can `ern run` run?

## 2. Compute with immutable values

Everything in Ernest is immutable. Bindings introduce names; there is no assignment.

### 2.1 Scalars, Unit, and literals

The scalar types, with `Bytes` and `Unit`, are these. An `Int` is an integer of arbitrary precision, written `42`, or in another base `0xFF`, `0o644` and `0b1010`, and an `_` between digits groups them, `1_000_000`. A `Float` is an IEEE 754 binary64 number, finite values only, written `3.14`. A `Char` is one Unicode scalar value, a code point other than a surrogate, written `'a'`.

A `String` is Unicode text, written `"hello"`, with the escapes `\n`, `\t`, `\\`, `\"` and `\u{1F600}` among them (report §2.5). A hole, `\{count}`, writes a value's text into the string: `"count is \{count} of \{total}"`. It holds the name of a value, qualified or not, or a field selected from one, `\{Config.port}`, `\{request.path}`, whose value is a `String`, written as it is, or a `Char`, an `Int`, a `Float`, a `Bool` or a `Path`, written as its type's `toString` writes it. Any other value is bound first, `let text = Io.show(items)`. A hole does not fix its name's type, so a parameter it names is annotated: `fn greet(name : String) = "hello \{name}"`. `<>` joins two strings, `first <> last`, and `Io.show` makes the text of any value, as its source would write it (§1.1). A hole formats nothing, and `String.padStart` lays text out in columns.

A `Bytes` is a sequence of octets, written between `<<` and `>>`, one octet per number: `<<0, 1, 2>>` (§8.7). A `Bool` is `true` or `false`; `&&` and `||` short-circuit, and `!` negates. `Unit` has one value, also called `Unit`.

A raw string, between backticks, is taken exactly as written, with no escapes and no hole, except that a line break in it is a line feed. It is the form for text full of backslashes or quotes, and for text over several lines, since a line break in it is part of the text. The shell prints a string as a `"..."` literal, so it shows what the raw string saved writing:

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> let number = `\d+(\.\d+)?`
number : String
> number
"\\d+(\\.\\d+)?" : String
```

`Int` division `/` and remainder `%` by zero fault, and so does `Float` arithmetic whose result would not be finite. `Int.div` and `Int.rem` return `Optional(Int)` instead. A fault ends the process, or restarts it where it was started to restart (§6).

`Int` and `Float` are separate types, and nothing converts between them implicitly: `1 + 2.0` is a type error. Convert with `Int.toFloat`, or with `Float.round`, `Float.floor`, `Float.ceil`, or `Float.truncate`.

A comment runs from `//` to the end of its line, or from `/*` to its `*/`, and the second form nests (report §2.2). `<`, `<=`, `>` and `>=` compare two values of one type that has an order (§2.5). A `-` before an expression negates it, `-x`, and binds tighter than any binary operator, whose precedence is the table of report §2.6.

### 2.2 Bindings and blocks

At the prompt, as in a block, `let` binds a name:

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> let x = 5
x : Int
> let y = x + 1
y : Int
> let area = { let side = 5; side * side }
area : Int
> area
25 : Int
```

A block groups statements between `{` and `}`, separated by `;`. Its value is the last statement, which must be an expression, with no `;` after it. Statements run in order, each to completion. A statement before the last must be `Unit`, and a value dropped on purpose is dropped with `let _ = e`, as in §0.

Shadowing is allowed: a later `let` with the same name hides the earlier one from the next statement on. The original value is unchanged where it was already used; there is no mutation.

A name begins with a lowercase letter or `_`, and thirteen words are reserved and name nothing: `match`, `when`, `receive`, `after`, `as`, `or`, `if`, `then`, `else`, `fn`, `let`, `true` and `false` (report §2.4). The words of a declaration and a type, `type`, `alias`, `abstract`, `foreign`, `export`, `derives`, `needs` and `receiving`, and `compare`, `equality`, `negate` and `show`, are words only where they stand and names everywhere else, so a record may have a field `type` (report §2.4).

**Top-level bindings.** A `let` at the top level, outside any `fn`, is a *top-level binding*, whose value is set once, before `main` starts. Its name is lowercase like any value's; an uppercase name is a type or a constructor. `export` makes it visible to other modules.

```ernest
let pi : Float = 3.14159265358979

let defaultPort : Int = 8080

export let helloBanner : String = "hello, world"
```

A top-level binding whose initializer is no constant is evaluated before `main`, in the order their references need, and otherwise in the order the module declares them. A cycle among them is an error (report §4.6, §8.5).

A *constant* is a literal, a negated number literal, a constructor of no fields, or a constructor, a tuple or a list of constants. The three initializers above are constants. A top-level binding whose initializer is a constant is not evaluated: it has its value from the program's start (report §4.6), and §8.1 says what that gives a function run on another node.

An initializer may do more than compute, and a top-level `let` that holds a process's address is a *service binding*. §6.5 teaches both, once §4 has taught processes.

### 2.3 Sum types and pattern matching

A type declaration names its cases. `Direction` has four *constructors*, and `match` picks between them:

```ernest
type Direction = North | South | East | West

fn opposite(direction : Direction) : Direction =
    match direction {
        North -> South
      | South -> North
      | East -> West
      | West -> East
    }
```

The compiler checks that clauses cover every case; a missing case is a type error. So is a clause that can never match, because the clauses above it take every value it would: after `North -> South`, a second `North -> ...` is never reached.

Constructors can carry data. `Optional(a)` is the standard example:

```ernest-prelude
type Optional(a) = None | Some(a)
```

`Optional(a)` takes a type parameter `a`. `None` carries nothing; `Some(a)` carries one value of type `a`. So `Some(5) : Optional(Int)` and `None : Optional(a)` for any `a`.

A constructor has one of three shapes. A constructor of no fields, `None` or `North`, is an ordinary value, named where it is used. A constructor of one positional field, `Some(a)`, carries one value, and is also a function, `(a) -> Optional(a)`, which can be passed: `List.map(xs, Some)`. A constructor takes one positional value or named fields; several values without names are a tuple, `Point(#(Int, Int))`, `#(Int, Int)` a tuple type (§2.5). A constructor of named fields, `Person(name : String, age : Int)`, is built with the fields' syntax, `Person(name = "Alice", age = 30)`, and is no function value.

A type that holds a string is a wrapper, `type Word = Word(String)`, a new type: a `String` is no `Word`, and a function that takes a `Word` takes no `String`. A name for a type that is long to write is an alias, `type alias Counts = Map(String, Int)`: `Counts` is `Map(String, Int)` wherever it is written, and the compiler prints `Map(String, Int)`. `type Word = String` is refused, since it would declare a nullary constructor named `String`, and its help writes both forms (report §3.1, §3.12).

### 2.4 Named fields, selection, and `..` update

For constructors that carry several things, name each field. Ernest uses `:` for types (`name : String`, and a function's result, `fn age() : Int`) and `=` for values (`name = "Alice"`); `->` stands in a function type, `(Int) -> Int`:

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> type Person = Person(name : String, age : Int)
type Person
> let alice = Person(name = "Alice", age = 30)
alice : Person
> let older = Person(..alice, age = 31)
older : Person
> older
Person(name = "Alice", age = 31) : Person
> older.age
31 : Int
```

`older.age` reads one field. A type with several constructors has a field only where every constructor has it, with one type: in `type Shape = Dot(at : Point) | Circle(at : Point, radius : Int)`, `s.at` reads any shape's point, and `s.radius` is refused, since a `Dot` has none; a `match` reads it. An abstract type's fields are its own module's (§7.2).

`..alice` copies the fields not listed, and `age = 31` overrides one. `..` works on a type with one constructor, since the value might otherwise have been built by another. `alice` is unchanged; `older` is a second `Person` value.

A field of a field is updated through a path:

```console
> type Stats = Stats(indexed : Int, hits : Int)
type Stats
> type Pool = Pool(name : String, stats : Stats)
type Pool
> let pool = Pool(name = "p", stats = Stats(indexed = 0, hits = 0))
pool : Pool
> Pool(..pool, stats.indexed = 1)
Pool(name = "p", stats = Stats(indexed = 1, hits = 0)) : Pool
```

`stats.indexed = 1` is `stats = Stats(..pool.stats, indexed = 1)`, the path written once; `pool` is evaluated once, and each type along the path has one constructor (report §5.6).

Where a field's value is what the field's own name names in scope, the field is written once, `=name` for `name = name`, a *pun*, which stands beside the other forms (report §5.6):

```console
> let name = "Bob"
name : String
> Person(=name, age = 40)
Person(name = "Bob", age = 40) : Person
> Person(..alice, =name)
Person(name = "Bob", age = 30) : Person
```

A pun names a field, so a constructor with one positional field takes none: `Some(=x)` is refused, `Some has one positional field`, with the help ``write `Some(x)` ``.

The fields may be given in any order, and are evaluated in the order written; a value prints them in the order the type declares them.

### 2.5 Lists, tuples, maps, sets

**Lists** are `List(a)`, with `[]` for the empty list and `::`, right-associative, to add an element in front; `<>` joins two lists, as it joins two strings. **Tuples** are `#(...)`, of fixed size and positional. **Maps and sets** have no literal syntax and are built with functions. In the session, `|>` passes a value on as the first argument (§2.8), and `fn(v) = ...` is a function written in place (§3.2):

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> let xs = 1 :: [2, 3]
xs : List(Int)
> match xs { [] -> "empty" | head :: _ -> "first is \{head}" }
"first is 1" : String
> let point = #(3, 4)
point : #(Int, Int)
> let #(x, y) = point
x : Int
y : Int
```

A map and a set are built from the empty one, or from a list:

```console
> let scores = Map.empty |> Map.put("a", 1) |> Map.put("b", 2)
scores : Map(String, Int)
> Map.get(scores, "a")
Some(1) : Optional(Int)
> Map.update(scores, "a", fn(score) = Optional.withDefault(score, 0) + 1)
Map.fromList([#("a", 2), #("b", 2)]) : Map(String, Int)
> Set.fromList([1, 2, 3])
Set.fromList([1, 2, 3]) : Set(Int)
```

`Map.update` sees the entry as an `Optional`, present or not, and stores what the function returns: the counting idiom in one call.

**Equality and order.** Map keys and set elements need equality. `==` and `!=` are defined on every type except a function type, the type of an address or of a reply, the `Reply` an answer goes back on (§4.3), another module's abstract type that derives neither `equality` nor `compare` (§7.2), and a type that holds one in a field or as an argument of a built-in type. On a value of a foreign type, `Foreign.Term` (§8.5) among them, it is the runtime's exact equality (report §3.10). A map keyed by addresses is a type error at its first operation, since an address has no equality; key it by the identity of the process behind each address instead, a `Process`, which `Process.fromAddress` gives (§5.2).

The compiler infers which type variables need equality, and a printed type marks each with `=`: `fn equal(a, b) = a == b` prints as `equal : (a=, a=) -> Bool`. An annotation writes no mark. The one mark a program writes is `=` on a foreign declaration's type variable, since the compiler cannot see what the Erlang compares (§8.5, report §11.5).

Ordering is separate: `a < b` asks the type's `compare`, which answers an `Ordering`: `Less`, `Equal`, or `Greater`. `Int`, `Float`, `String`, `Char` and `Bool` have one, `false` before `true`; `Optional` and `Either` have one where their element types do, `None` before `Some` and `Left` before `Right`, a tuple where every component's type does, and a list where its element's does, component by component from the left, a shorter list before a longer one it begins; `Path`, `Bytes`, `Map` and `Set` have none. A type a program declares gets one by `derives compare` on its declaration (§7.3), or by declaring `compare` in its module.

`compare(a, b)` is the function form of `<`, which answers the `Ordering` itself. A type's *members* are the functions declared under its name in its own module, so a function named `Rank.compare` is a member of the type `Rank` (§7.2). A program declares one for an order `derives compare` does not give, here the reverse of the number's, rank 1 the highest:

```ernest
type Rank = Rank(Int)

fn Rank.compare(Rank(left), Rank(right)) : Ordering =
    compare(right, left)

export fn main() : Unit =
    Io.println(if Rank(1) > Rank(2) then "rank 1 is the higher" else "rank 2 is the higher")
```

```console
$ ern run rank.erc
rank 1 is the higher
```

In the body, `compare` compares the two `Int`s, by `Int`'s order, the right before the left: `compare` and `>` choose by the type of their operands. They are how a program reaches `Rank.compare`, whose name stands in no expression (§7.2).

A set in the order of its elements' `compare` is `OrderedSet`, and a map with its keys in order `OrderedMap`; code written once over both kinds of set is §7.3's. `Set` is the prelude's type (§2.9), so the type of the module `OrderedSet` is written with its module's name, `OrderedSet.Set`.

### 2.6 Patterns and irrefutability

The same patterns appear in `match` clauses, `let` bindings, and function parameters.

A name in a pattern *introduces* a binding; it does not compare with a variable already bound.

A literal is a pattern too, and matches the value equal to it: a number, a character, a string, `true` or `false`. A list pattern takes literals as it takes names:

```ernest
fn reply(words : List(String)) : String =
    match words {
        ["hello"] -> "hello to you"
      | "add" :: numbers -> "adding " <> Int.toString(List.size(numbers)) <> " numbers"
      | _ -> "pardon?"
    }
```

A name appears at most once in a pattern. A pattern of a constructor with named fields may leave out the fields it does not need: with `type Shape = Rectangle(width : Int, height : Int)`, `Rectangle(width = w)` binds one field, and `Rectangle()` matches any. A field bound to a variable of its own name is a pun here too, `Rectangle(=width)` for `Rectangle(width = width)`, which binds `width` (§2.4).

A clause may list several patterns separated by `or`; it matches when any of them does. Every alternative binds the same variables at the same types, so the body uses them whichever alternative matched:

```ernest
type Direction = North | South | East | West

type Move = Forward(Int) | Back(Int) | Stay

fn axis(direction : Direction) : String =
    match direction {
        North or South -> "vertical"
      | East or West -> "horizontal"
    }

fn step(move : Move) : Int =
    match move {
        Forward(n) or Back(n) when n > 0 -> n
      | _ -> 0
    }
```

The same works in `receive`, the `match` over a process's messages (§4.1). `Some(x) or None -> x` is a type error, since `None` binds no `x` (report §5.9).

`as` binds the whole value beside its parts: `Some(x) as present` binds `x` to the payload and `present` to the whole `Optional`. A pattern may stand in parentheses, which is how `as` names a list's first element: `(Some(x) as first) :: rest`.

To compare a value with a variable already bound, use a guard, `when` and a condition after the pattern:

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> let x = 3
x : Int
> match 3 { n when n == x -> "same as x" | _ -> "different" }
"same as x" : String
```

A guard is a `Bool` expression that receives nothing. A guard after `or` alternatives sees the variables they share, as `step`'s does. A guard that is `false` passes to the next clause; one that faults faults the process. No guard is read for redundancy or for coverage: a guarded clause does not count toward coverage, so a `match` with guards usually ends in an unguarded clause.

A `let` and a parameter need an *irrefutable* pattern, one that cannot fail to match: a name, `_`, a tuple of irrefutable patterns, the only constructor of its type with irrefutable fields, or an irrefutable pattern with `as`:

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> let #(x, y) = #(3, 4)
x : Int
y : Int
> let #(Some(a), b) = #(Some(1), 2)
input 2:1:1: a `let` pattern must be irrefutable
1 | let #(Some(a), b) = #(Some(1), 2)
  | ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  | = help: use `match` for a pattern that can fail
> type Shape = Rectangle(width : Int, height : Int)
type Shape
> let Rectangle(width = w, height = h) = Rectangle(width = 2, height = 3)
w : Int
h : Int
```

### 2.7 `if` and `<-`

`if cond then a else b` is an expression, and both branches have the same type. There is no `if` without `else`. As an operand it is parenthesized: `1 + (if c then a else b)`.

`<-` short-circuits on `Optional`, which is `None | Some(a)` as §2.3 declares it, or on `Either(e, a)`, which is `Left(e) | Right(a)` (report §5.5).

In an `Optional` chain each step that answers `None` ends the block with `None`:

```ernest
fn parseAndAdd(leftText : String, rightText : String) : Optional(Int) = {
    let left <- String.toInt(leftText);
    let right <- String.toInt(rightText);
    Some(left + right)
}
```

If `String.toInt(leftText)` returns `None`, the whole block evaluates to `None`; the rest is skipped. `parseAndAdd("2", "3")` returns `Some(5)`; `parseAndAdd("2", "oops")` returns `None`.

An Either chain uses `Left(e)` to short-circuit and `Right(v)` to bind and continue:

```ernest
fn positiveInt(text : String) : Either(String, Int) = {
    let number <- Either.fromOptional(String.toInt(text), "not an integer");
    if number > 0 then Right(number) else Left("not positive")
}
```

- `positiveInt("3")` → `Right(3)`.
- `positiveInt("oops")` → `Left("not an integer")`: `String.toInt` returned `None`, which `Either.fromOptional` turned into a `Left`, and the chain stopped.
- `positiveInt("0")` → `Left("not positive")`: the parse succeeded, and the `if` refused the value.

At the prompt the session is the rest of the block: `let p <- e` binds what is inside a `Some` or a `Right`, and shows a `None` or a `Left` as an expression's value is shown, binding none of its pattern's names, and binding the value shown to `it` (report §11.2):

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> let n <- String.toInt("42")
n : Int
> let m <- String.toInt("forty-two")
None : Optional(Int)
```

A block is an `Optional` chain or an `Either` chain, never both. To run a step that can fail over every element of a list, `List.tryMap(xs, f)`, `List.tryFold(xs, acc, f)` and `List.tryForEach(xs, f)` stop at the first `Left`.

### 2.8 The pipe operator `|>`

`|>` passes a value on from left to right, as the first argument of the call after it, where the standard library's functions take their subject (§2.9, report §5.7):

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> "abc" |> String.toList |> List.reverse |> String.fromList
"cba" : String
```

`x |> f` is `f(x)`, and `x |> f(a, b)` is `f(x, a, b)`: the pipe inserts the first argument. A lambda is parenthesized, `x |> (fn(y) = y + 1)`, since its body would take in a `|>` after it (§3.2). The other corners are report §5.7's.

### 2.9 The standard library

The standard library is a module per type, `List`, `Map`, `Set`, `String`, `Char`, `Bytes`, `Bool`, `Int`, `Float`, `Optional`, `Either`, `Path`, and the rest that report Appendix E lists, `Random` among them. Beside them stand the system modules `Io`, `Clock`, `Terminal`, `Fs`, `Tcp`, and `Os`, through which a program uses the runtime's *system processes*, the processes the runtime starts for a program, standard output's and the clock's among them (report §8.2). The library is always on the load path, where a program's compiled modules are found (§9.1).

A data format, a protocol and a pattern language each belong to a library outside the standard library, regular expressions to `Regex` (report Appendix G.13), since report Appendix E.0's admission rule 2 makes a published specification a library's and no module's vocabulary, and any other than the toolchain's own is a package (§9.6). The toolchain's own are `Ansi`, `Base64`, `Crypto`, `Ets`, `Json`, `Markdown`, `Proxy`, `Regex`, `Time`, `Uri` and `Utilization` (report Appendix G): a program names one with no flag, and the shell takes it by `:load` (§9.1, §9.3). Mathematics over collections of floats, statistics, matrices and numerical methods, is a library's too.

The names every module may use without a module's name before them, `Some`, `Left`, `spawn` and `send` among them, are the *prelude*'s (report §9). In the shell, `:browse Prelude` lists its types whole, their constructors among them, its functions with their types and each type's members, and `:doc Optional` shows a type's declaration with its documentation. Two of its functions stand under its type `Address`, `Address.call` and `Address.callForever` (§4.5), and `:browse Address` lists them too; a third, `Io.show`, stands under `Io` (§1.1). The library's rules let a reader guess a name before looking it up (report Appendix E.0):

- **One verb per operation on each kind of type.** `Map.get(m, k)` and `List.get(xs, 0)`; `remove` takes the key, `Map.remove(m, k)`, and a list's removal by index is `List.removeAt(xs, 0)`; `size`, `isEmpty`, `contains`, `put`, `map`, `filter`, `fold`, `forEach`, `find`, `fromList`, `toList` wherever they apply, and `foldLeft` in place of `fold` where the container has an order, as a list has. A kind has its own verb where its operation differs: an `Optional`'s and an `Either`'s next step is `andThen`, a list's `flatMap`.
- **Subject first, callbacks last**, so the pipe works: `xs |> List.foldLeft(0, fn(acc, x) = acc + x)`.
- **A conversion is named by the other type.** Where one type is built from the other, or the other is its encoding, both directions are that type's module's: `String.fromList` and `String.toList`, `Bytes.toHex` and `Bytes.fromHex`. Any other conversion is its argument's module's `toX`: `String.toInt`, `Int.toString`.
- **A partial operation returns `Optional`; one with a cause returns `Either`.** `List.get` and `String.toInt` return `Optional`, `Fs.read` returns `Either(Io.Error, Bytes)`. A program words an `Io.Error` with `Io.errorText`, `"not found"` for `Io.NotFound`, or words the cases it cares about by a `match` over its constructors and leaves the rest to `Io.errorText`. `Io.Error` is no prelude type, so its constructors are written with the module's name, `Io.Timeout`, `Io.NotFound`, in a pattern as in an expression (report §4.2).
- **A function that waits takes a timeout in milliseconds, last**, and may answer `Left(Io.Timeout)`: `Fs.read(path, 5000)`. `Io.Timeout` is `Io.Error`'s, whichever module answers it, `Peer.find` (§8.2) among them. A file, a socket, a peer and a program the runtime started are waited on so, since each can hang unseen. A wait for a life has a form without a time, which says so in its name: `Tcp.acceptForever`, `Tcp.readForever` and `Os.readForever` (§8.8, §8.9).

  The functions that wait on the program's own streams take no time: `Io.readLine`, `Io.read`, `Io.print`, `Io.println`, `Io.write` and their standard-error forms, and `Terminal`'s; a read that fails faults the process that asked, and a stream that cannot be written ends the program (report §7.4, §12.1).
- **A `String` is text, not a list.** Its length and positions count what a reader sees as letters, which `String.graphemes` gives one by one; `String.toList` gives its `Char`s.

What a type does not say, the entry in Appendix E does: `List.sort` is stable, `Map.toList` has no order. In the shell, `:doc List.sort` prints it. `:browse Fs` lists a module's types whole and its functions with their types, and `:browse` alone lists what it takes, a name a line: the modules in scope, `Prelude` and `Address`. `:doc Fs.Entry` shows a type's declaration with its documentation and its fields'.

### 2.10 A word counter, by hand

Sections 2 to 5 build one program, a word counter, a stage in each. Here it is values at the prompt: a text, its words, and a count kept in a map.

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> let text = "the cat and the hat"
text : String
> let words = String.words(text)
words : List(String)
> words
["the", "cat", "and", "the", "hat"] : List(String)
> let counts = Map.update(Map.empty, "the", fn(count) = Optional.withDefault(count, 0) + 1)
counts : Map(String, Int)
> Map.update(counts, "the", fn(count) = Optional.withDefault(count, 0) + 1)
Map.fromList([#("the", 2)]) : Map(String, Int)
```

`Map.update` counts a word: a word not yet in the map is `None`, and its count starts at 0. Counting every word is a fold over the list with a function, and functions are §3.

### 2.11 Exercise

Given:

```ernest-fragment
type Reading = Count(value : Int, unit : String) | Ratio(value : Float, unit : String)
```

and a value `r : Reading`, which of these compile?

- (a) `r.unit`
- (b) `r.value`
- (c) `Ratio(..r, unit = "m")`
- (d) `match r { Count(=value) -> Int.toFloat(value) | Ratio(=value) -> value }`

## 3. Pass behavior

Functions are values. This section is about writing them and passing them around.

### 3.1 Definitions and arity

`fn` declares a function by its name, its parameters and its body:

```ernest
fn double(value : Int) : Int =
    value * 2

fn hypotenuseSquared(a : Int, b : Int) : Int =
    a * a + b * b
```

A function body is a single expression, as `value * 2` is, or a block (§2.2). Arguments evaluate strict left-to-right before the call. Top-level declarations stand in any order, so a function may call one declared below it (report §4.5).

Function arity is fixed and part of the type. `hypotenuseSquared(3, 4)` is `25`. `hypotenuseSquared(3)` is a type error, not a partially applied function. To make a unary version, write a lambda: `fn(b) = hypotenuseSquared(3, b)`.

A block may declare a `fn` of its own, `{ fn square(n : Int) : Int = n * n; square(3) }`. It is visible in the whole block, but may be used only after the `let`s it reads (report §5.4).

### 3.2 Lambdas and closures

A lambda, `fn(x) = ...`, is a function written where it is used, with no name of its own:

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> let increment = fn(x) = x + 1
increment : (Int) -> Int
> increment(5)
6 : Int
> let n = 10
n : Int
> let addN = fn(x) = x + n
addN : (Int) -> Int
> addN(1)
11 : Int
```

`addN` captures `n`: a lambda closes over the bindings it names.

A lambda's body extends as far as the text allows, so it takes in a `|>` after it, which is why a lambda before a pipe is parenthesized (§2.8). A `{` the body opens, a block's or a `match`'s, `fn() = { ... }` or `fn(x) = match x { ... }`, is the body's, and the body runs to its closing `}`. Where else it ends is report §5.3's and Appendix A's.

### 3.3 Type inference and its limits

Ernest infers types Hindley-Milner style. You can omit annotations on parameters and returns:

```ernest
fn double(value) =
    value * 2 // inferred (Int) -> Int
```

The literal `2` is an `Int`, so `*` is `Int.*` and `value : Int`. But **Ernest does not infer a "numeric type" or default to `Int`**:

```ernest-rejected
fn twice(value) =
    value + value
```

```console
$ ern build twice.ern
twice.ern:2:5: the operand type of `+` is not determined
1 | fn twice(value) =
2 |     value + value
  |     ^^^^^^^^^^^^^
  | = help: annotate the parameter, `value : ...`
```

Without a source that fixes the type, `value + value` is a type error, and `(value : Int)` or `(value : Float)` fixes it. A field read is the same: `fn age(person) = person.age` is refused until `person : Person` says whose field it is. Once the type is fixed, `+` is that type's: `Int.+` for an `Int`, and `Distance.+` for a user type that declares it as a member, `fn Distance.+` (report §3.5, §4.8). Where a function is wanted a lambda passes the operation, `List.foldLeft(xs, 0, fn(sum, x) = sum + x)`, since a member is no value (§7.2).

**What is polymorphic.** A polymorphic name may be used at one type here and at another there.

- A `fn` is polymorphic.
- A top-level `let` is polymorphic where its initializer is a value: a literal, a negated number literal, a name, a lambda, a tuple or a list of values, a list built with `::` from values, or a constructor applied to values, `let empty = []`.
- A top-level `let` whose initializer is no value, such as a call or an `if`, is polymorphic where its type holds no function, foreign value, address, reply or abstract type of another module (§7.2). `let empty = fresh()`, `fresh` a function of the module's that answers `Stack([])`, a `Stack(a)` of a type `Stack` the module declares, is polymorphic; `let shared = spawn(...)`, an address (§4.1), is not (report §4.6).
- A `let` in a block is polymorphic only where it binds a lambda. Any other `let` in a block has one type.
- A lambda that a `let` binds is typed where it is bound, before the call it stands in is: inside a callback, `let add = fn(n) = n + size` does not yet know the type of the callback's `size`, and `fn(n : Int)` says it.

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> { let pair = fn(x) = #(x, x); #(pair(1), pair("a")) }
#(#(1, 1), #("a", "a")) : #(#(Int, Int), #(String, String))
> { let one = List.take; #(one([1, 2], 1), one(["a"], 1)) }
input 2:1:46: the argument does not fit one: expected List(Int), found List(String)
1 | { let one = List.take; #(one([1, 2], 1), one(["a"], 1)) }
  |                                          --- one : (List(Int), Int) -> List(Int)
  |                                              ^^^^^
  | = help: the types differ at Int and String
```

`pair` binds a lambda and is used at `Int` and at `String`. `one` binds another function's value, so its first use settles its type, and the second is refused.

**A type nothing settles.** After `let xs = []` in a block, the element type of `xs` is settled by an annotation, by a later use in the block, or by `xs` reaching the block's result. Where nothing settles it, as `List.size(xs)` does not, the type stays open and the block compiles.

A top-level `let` that is not polymorphic, and a `let` at the prompt, must have their types settled, by an annotation where nothing else settles them:

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> let xs = []
input 1:1:1: the type of xs is not determined by this input; it is List(a)
1 | let xs = []
  | ^^^^^^^^^^^
  | = help: bind it with an annotation that settles the variable, as in `let xs : List(Int) = []`, or declare a function with `fn`
> let xs : List(Int) = []
xs : List(Int)
```

An expression at the prompt whose type stays open is run, and the shell shows the open type and keeps `it` as it was:

```console
> List.reverse([])
[] : List(a)
`it` is unchanged: this input did not determine the type of its value
```

How a top-level `let` settles an *effect variable*, the `e` of `receiving e`, is §3.4's.

### 3.4 Higher-order functions and effect variables

A function whose type has `receiving M` receives messages of the type `M`, and one whose type has no `receiving` receives nothing and runs in any process; what receiving is, once processes are taught, is §4.1's. Either may send, spawn, print, or call another process (§4).

A function that calls a function it is given receives where that function receives:

```ernest
fn apply(f, x) =
    f(x)
```

The inferred type is `((a) -> b receiving e, a) -> b receiving e`. The `e` is an *effect variable*: it stands for the mailbox type of the process the function runs in, or for none, so `apply` receives where the function it is given receives, and `apply(f, x)` receives nothing when `f` receives nothing. The letters of a printed type's variables, `e`, `m` and `n`, are names only. Written out, it is `fn apply(f : (a) -> b receiving e, x : a) : b receiving e = f(x)`. `List.map`, `List.forEach`, and every other function of the standard library that calls a function it takes are the same.

An annotation that leaves the effect out narrows the function: a function type without `receiving` receives nothing, so `f : (a) -> b` takes only a function that receives nothing. A callback's annotation writes `receiving e`, as each of the standard library's does.

An effect variable that must stand for a mailbox type is §4.1's and §4.4's.

A top-level `let` whose type leaves a function type's effect variable open settles it as none: with `fn twice(f) = #(f, f)`, `let p = twice(fn(x : Int) = x)` is `#((Int) -> Int, (Int) -> Int)`, and an effect variable left standing as a type argument settles as `Never` (report §4.6).

Where a function's result is itself a function, a `receiving` written after it belongs to the result: `fn later() : () -> Unit receiving e` answers a function that receives, and `later` receives nothing. For the function declared to receive, its result stands in parentheses: `fn first() : (() -> Unit) receiving e` receives, and answers a function that receives nothing. A printed type puts the parentheses the same way (report §3.4).

### 3.5 The word counter as functions

The counter becomes functions in a file of its own. A file is a module named after it, so the functions of `words.ern` are `Words.count` and the rest to the code outside it (§7.1).

```ernest
// words.ern
type alias Counts = Map(String, Int)

export fn words(text : String) : List(String) =
    String.words(String.toLower(text))

export fn count(text : String) : Counts =
    words(text) |> List.foldLeft(Map.empty, fn(counts, w) = add(counts, w, 1))

export fn add(counts : Counts, word : String, amount : Int) : Counts =
    Map.update(counts, word, fn(old) = Optional.withDefault(old, 0) + amount)

export fn top(counts : Counts, limit : Int) : List(#(String, Int)) =
    Map.toList(counts) |> List.sortBy(fn(#(word, count)) = #(-count, word)) |> List.take(limit)
```

`Counts` is §2.3's alias, and the shell prints the type it names. `words` lowers the text and splits it at its whitespace (report Appendix E.5). `count` folds the words into a map with `add`. `top` sorts the pairs by count, most first and by word where counts are equal, and keeps `limit` of them.

`List.sortBy` orders the pairs by a key, which the lambda makes of each pair, its parameter a pattern that takes the pair apart. The key is a tuple, the count made negative, so that the larger comes first, beside the word. A tuple is ordered component by component from the left, as a list is, where each component's type is ordered, so the word decides between equal counts (report §3.10, Appendix E.2).

A list is sorted last first by a sort reversed, `List.reverse(List.sort(list))`. A key that cannot be negated, a string, and that stands in a tuple beside a key sorted first, is wrapped in a type with a `compare` of its own, as §2.5's `Rank` is. `ern shell words.erc` puts the module in scope (§1.2):

```console
$ ern build words.ern
$ ern shell words.erc
Ernest 0.14.0, session 1. :help for help.
> Words.count("the cat and the hat")
Map.fromList([#("and", 1), #("cat", 1), #("hat", 1), #("the", 2)]) : Map(String, Int)
> Words.top(Words.count("the cat and the hat"), 2)
[#("the", 2), #("and", 1)] : List(#(String, Int))
```

### 3.6 Exercise

Given:

```ernest
fn map2(f, x, y) =
    #(f(x), f(y))
```

What type does the compiler infer for `map2`, and what does the call `map2(fn(n) = send(address, n), 1, 2)`, with `address : Address(Int)`, bind `a`, `b` and `e` to?

## 4. Run a protocol

A process holds state, receives messages, and answers requests. This section builds a counter.

### 4.1 Message type and receive loop

A process's function is a loop over its messages, and its mailbox takes one type, here a counter's:

```ernest
type CounterMsg = Inc(Int) | Get(Reply(Int))

fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) ->
            count(total + amount)
      | Get(reply) -> {
            answer(reply, total);
            count(total)
        }
    }
```

`count` keeps its state in the parameter `total`, and its mailbox takes `CounterMsg`. `receive` waits for a message that matches a clause and evaluates that clause. Both clauses call `count` again with the new state; a tail call does not grow the stack, so the loop runs forever.

`let counter = spawn(fn() = count(0))` starts a process that runs the lambda, and `counter` is its address. The lambda calls `count`, whose mailbox takes `CounterMsg`, so the address is an `Address(CounterMsg)`, and nothing but a `CounterMsg` can be sent to it. The process runs on this node, the runtime the program runs in; `Peer.spawn(name, f, ms)` starts one on another node (§8).

`send(counter, Inc(5))` puts `Inc(5)` in the mailbox of the process at `counter` and returns at once, without waiting for it to be received. A send to a process of another node waits only while more than 1 MB waits to go to that node, its own message counted (report §6.2, §8.7), which §8.2 comes back to. `self()` is the address of the process that calls it, so a parent that gives a child its own address takes it first: `let me = self(); spawn(fn() = child(me))`.

A `Reply(Int)` is where an answer goes. The process that asks gets one from `Address.call`, which puts it in the request and waits for the answer (§4.5), and the process that receives the request answers it with `answer(reply, total)`. §4.2 runs the counter whole.

**What receives.** A function whose type has `receiving M` involves the mailbox of the process it runs in, whose type is `M`: it takes a message in a `receive`; it answers the process's own address, as `self` does, an `Address(M)`; it asks for a message to be delivered into the mailbox, as `monitor` does; or it calls a function that does one of these (report §6.1). The exception is a function that calls `self` and keeps the address to itself, which receives nothing where all three of these hold (report §3.9):

- Nothing fixes the address's message type.
- No parameter of the function holds the address.
- The function's result does not hold the address.

`fn stop() = kill(Process.fromAddress(self()))` is such a function, a `() -> Unit`. Where something fixes the message type, the function receives: `fn ping() = send(self(), 5)` is a `() -> Unit receiving Int`, and `fn ping() : Unit = send(self(), 5)` is refused.

A `receive` moved into a helper therefore changes the type of each function that calls it, up to `main` or the function a `spawn` runs; a wait that leaves its callers' types as they were runs in a process of its own (§4.5).

An effect variable that also appears inside `Address`, the type of an address to a process whose mailbox is `m`, as in `self : () -> Address(m) receiving m`, stands for a mailbox type only, since an address needs one (§3.4). The `Address(m)` shows it, and a printed type marks nothing more.

**A process that receives nothing.** A process with no `receive` has nothing in it that says what its mailbox takes. `spawn`'s type ties its function to the address it returns: the function is a `() -> Unit receiving n`, and the address an `Address(n)`. A function that receives nothing fits wherever one with a mailbox type is expected, so it is spawned as any other, and the definition the spawn is written in fixes `n`:

- The first `send` to the address fixes it: in `{ let worker = spawn(fn() = Unit); send(worker, 5); worker }`, `worker` is an `Address(Int)`.
- A call of the definition fixes it where it stands in a parameter's type: `fn start(f) = spawn(f)` is an `(() -> Unit receiving n) -> Address(n)`, and `start(fn() = count(0))` an `Address(CounterMsg)`.
- The process the definition runs in fixes it where it is the definition's own mailbox type: `fn standIn(here : Bool) = if here then self() else spawn(fn() = Unit)` is a `(Bool) -> Address(a) receiving a`, which called in the counter answers an `Address(CounterMsg)`.

Where nothing fixes it by the end of the definition the spawn is written in, or of the input at the prompt, the process receives nothing and its mailbox type is `Never`, one rule for every process: one spawned here or on a peer (§8.1), and `main` (§1.1). Its address is an `Address(Never)`, to which nothing can be sent:

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> let worker = spawn(fn() = Unit)
worker : Address(Never)
```

### 4.2 Running the counter

The counter of §4.1 with a `main` that uses it, in `counter.ern`:

```ernest
type CounterMsg = Inc(Int) | Get(Reply(Int))

fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) ->
            count(total + amount)
      | Get(reply) -> {
            answer(reply, total);
            count(total)
        }
    }

export fn main() : Unit = {
    let counter = spawn(fn() = count(0));
    send(counter, Inc(5));
    send(counter, Inc(3));
    match Address.call(counter, Get, 1000) {
        Some(total) -> Io.println("count is \{total}")
      | None -> Io.println("counter did not answer")
    }
}
```

```console
$ ern build counter.ern
$ ern run counter.erc
count is 8
```

The count is 8 because messages from one sender arrive in the order sent: both `Inc`s come before the `Get`. Were the counter too slow, `main` would print `counter did not answer`.

When `main` returns, or its process ends in any other way, the program ends: every process on the node ends with the reason `ProgramEnd`, one of the reasons a `Down` carries (§5.2), which is not a fault, and output still on its way is written first. A program stopped from outside by a termination signal ends the same way, and so does one run without `--config-dir` at a hangup signal, which a node takes as a reload (§9.2). The terminal's interrupt ends a program at once, and output still on its way may be lost; a program that reads the terminal's keys is given the interrupt as a key instead (report §8.6, report §12.1, report §12.4).

### 4.3 A reply

A `Reply` in a message type says that whoever sends the message waits for an answer, and for what: a `Get(Reply(Int))` is answered with an `Int`. `answer(reply, v)` is the one operation on a reply: it sends `v` to the caller waiting on it, by a way private to the call and never through the caller's typed mailbox. A second answer to a reply is dropped, and so is an answer that comes after the caller stopped waiting (report §6.6).

A reply is a value. A server that cannot answer yet keeps it until it can, as anything else it keeps: in a parameter of its loop, in a list, a map or a message, or captured by a lambda. The queue of §4.5 keeps its waiting callers' replies in a list, and what a caller sees while its reply is kept is §4.5's.

### 4.4 Selective receive and `after`

`receive` takes the first message that matches a clause and leaves the others in the mailbox for later. Unlike `match`, it need not cover every case, but a clause that can never match is still an error.

```ernest
type Inbox = Data(Int) | Woke

fn waitForData() : Optional(Int) receiving Inbox =
    receive {
        Data(n) -> Some(n)
      | after 1000 -> None
    }
```

`after 1000` gives up after 1000 milliseconds with no matching message, and `after 0` looks without waiting; the time is an `Int` expression. Without `after`, the process waits for as long as it takes. The `after` clause comes last, after every pattern clause (report §6.3).

If a `Woke` is already in the mailbox, `waitForData` leaves it there and waits for a `Data`; a later `receive` can take the `Woke`.

A guard in `receive` is narrower than one in `match`, since it chooses a message before taking it: it compares and tests only what is already at hand, the variables in scope, a field of one, `s.at`, a top-level `let`, literals and nullary constructors, joins these with `!`, `&&` and `||`, and calls nothing (report §6.3). For more, receive the message and `match` it. That is another program: the message is then out of the mailbox, where a guard that does not hold would have left it for a later `receive`.

**A timed wait.** A `receive` has a pattern clause and always receives: one with an `after` clause alone is refused, naming `Clock.sleep`, and a function receiving `Never` writes no `receive` (report §6.3, §6.8). A wait for a time alone is `Clock.sleep(ms)`, which takes no message, so a function that sleeps, where nothing else in it fixes a mailbox type, receives nothing and is called from any function and from an initializer (report §6.8, report Appendix E.15).

**A receive that takes anything.** A `receive` whose pattern is a wildcard, or a variable whose type nothing else fixes, takes a message of whatever type the mailbox holds, so its function receives at its caller's mailbox type, and its effect variable is *process-only*, a mailbox type and never none. A printed type marks such a variable `+`, `receiving e+`, where no `Address` in the type shows it already (report §3.9, report §11.5). Written out, such a function carries `receiving e`, and so does every function that calls it:

```ernest
fn skip() : Unit receiving e =
    receive {
        _ -> Unit
    }

fn rest() : Unit receiving e =
    skip()
```

`skip` prints as `skip : () -> Unit receiving e+`. Written `fn rest() : Unit = skip()`, the caller is refused, `skip needs a mailbox, and rest receives nothing`. A top-level `let` whose type leaves a process-only variable unsettled is refused until an annotation settles it (§3.3, report §4.6). A field read or an operator on a message whose type nothing fixes is refused with the request to give the function its mailbox type, `receiving M` (report §4.8).

### 4.5 `Address.call`

`Address.call` sends a request and waits for its answer:

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> :type Address.call
Address.call : (Address(m), (Reply(a)) -> m, Int) -> Optional(a)
```

`Address.call(counter, Get, 1000)` makes a fresh `Reply`, gives it to the function that builds the request, here `Get`, a positional constructor and so a function (§2.3), sends the request to `counter`, and waits up to 1000 ms. A request that carries more than its reply is built by a lambda: `fn(reply) = Add(amount = 5, =reply)`. A request called from many places is built by a function of its own, `fn add(amount) = fn(reply) = Add(=amount, =reply)`, and each call is `Address.call(counter, add(5), 1000)`.

The call returns `Some(v)` for an answer and `None` for none. `None` does not cancel the work: the callee may still be computing, so a request that changes state and is sent again may change it twice. A late answer never reaches the caller's mailbox (§4.3), so `Address.call` works whatever that mailbox's type is (report §6.6).

`Address.callForever` waits without a deadline and returns the answer itself. When the callee, the process called, ends or restarts before it answers, either call ends at once: `Address.call` returns `None`, and `Address.callForever` faults its caller. A callee that faulted gives the caller its cause, the text that says what went wrong, unchanged (§6.3). Otherwise the caller's cause says how the callee ended:

- it was killed;
- it returned without answering;
- it was restarted with a sibling (§6.6);
- it had ended already;
- its node ended in order, with its program;
- it is unreachable, its node out of reach (§8.2).

A callee that lives on without answering holds a `callForever` caller for as long as it lives, whether it keeps the reply or dropped it.

A queue answers a `Take` with an item it has, or keeps the reply (§4.3) until a `Put` brings one:

```ernest
type QueueMsg = Put(Int) | Take(Reply(Int))

type MainMsg = Took(Int)

// Items no one has asked for yet, and the replies of the callers waiting for
// an item.
fn queueing(items : List(Int), waiting : List(Reply(Int))) : Unit receiving QueueMsg =
    receive {
        Put(item) ->
            match waiting {
                reply :: rest -> {
                    answer(reply, item);
                    queueing(items, rest)
                }
              | [] ->
                    queueing(items <> [item], [])
            }
      | Take(reply) ->
            match items {
                item :: rest -> {
                    answer(reply, item);
                    queueing(rest, waiting)
                }
              | [] ->
                    queueing([], waiting <> [reply])
            }
    }

export fn main() : Unit receiving MainMsg = {
    let queue = spawn(fn() = queueing([], []));
    let me = self();
    let _ = spawn(fn() = send(me, Took(take(queue))));
    send(queue, Put(7));
    receive {
        Took(item) -> Io.println("took \{item}")
    }
}

// Waits for an item, for as long as it takes.
fn take(queue : Address(QueueMsg)) : Int =
    Address.callForever(queue, Take)
```

```console
$ ern run queue.erc
took 7
```

A `Put` answers the first caller waiting, and a `Take` answers at once or keeps its reply in the list. A `main` that asks before it puts cannot make the call itself, since the answer comes only after the `Put`, which `main` sends. So a helper process makes the call and sends the answer on to `main` as `Took(item)`, and `main` puts the item and waits for `Took`. A process that must keep receiving while an answer is on its way calls from such a helper; one with nothing else to do calls.

A kept reply outlives a caller that ends. `Process.fromReply(reply)` is the caller's `Process`, the identity of a process, which §5.2 teaches, and which the server may monitor to drop the reply of a caller that has ended (report §6.6).

**A library that waits.** A function that receives is tied to the mailbox type of the process it runs in, so a function that must wait on messages of its own, from whatever process calls it, runs in a process of its own. `Process.run(f)`, which §5.2 teaches, runs a function in one, whose mailbox type is the function's, and answers its value or how the process ended, §5.2's `Reason`, so the caller's mailbox is left as it was. `first` asks every server at once, through a helper each that makes the call and sends home what it answered, and answers the first `Some`, or `None` once every helper has answered `None`:

```ernest
// ask.ern
type AskingMsg(a) = Answered(Optional(a))

export fn first(servers : List(Address(m)), request : (Reply(a)) -> m, ms : Int) : Optional(a) =
    match Process.run(fn() = asking(servers, request, ms)) {
        Right(found) -> found
      | Left(reason) -> fault("the asking ended: " <> Io.show(reason))
    }

fn asking(servers : List(Address(m)),
          request : (Reply(a)) -> m,
          ms : Int) : Optional(a) receiving AskingMsg(a) = {
    let me = self();
    List.forEach(servers, fn(server) = {
        let _ = spawn(fn() = send(me, Answered(Address.call(server, request, ms))));
        Unit
    });
    firstAnswer(List.size(servers))
}

// Each helper sends one message, so the wait ends at the first `Some`, or
// once every helper has been heard from.
fn firstAnswer(left : Int) : Optional(a) receiving AskingMsg(a) =
    if left == 0 then
        None
    else receive {
        Answered(Some(found)) -> Some(found)
      | Answered(None) -> firstAnswer(left - 1)
    }
```

```ernest
// lookup.ern
type ServerMsg = Lookup(Reply(String))

fn answering(word : String) : Unit receiving ServerMsg =
    receive {
        Lookup(reply) -> {
            answer(reply, word);
            answering(word)
        }
    }

// Keeps every reply and answers none.
fn keeping(kept : List(Reply(String))) : Unit receiving ServerMsg =
    receive {
        Lookup(reply) -> keeping(reply :: kept)
    }

export fn main() : Unit = {
    let servers = [spawn(fn() = keeping([])), spawn(fn() = answering("hello"))];
    Io.println(Io.show(Ask.first(servers, Lookup, 1000)))
}
```

```console
$ ern build ask.ern
$ ern build lookup.ern
$ ern run lookup.erc
Some("hello")
```

`AskingMsg` is the library's own and stays private: the caller sees `first`'s signature and nothing of how it waits. `asking` receives an `AskingMsg(a)`, and `first`, which runs it in a process of its own, receives nothing. `firstAnswer` ends on what it waits for and needs no deadline of its own, since each call has `ms`. The answers after the first wait in the mailbox of the process `Process.run` started, and go with it as it ends, so the caller's mailbox never sees them. A helper whose call ends after that sends to a process that has ended, which drops it (report §6.2). An asking that ends without its value faults its caller, by `fault` (§6.3).

**Pacing.** A mailbox has no limit. A process that sends faster than its receiver takes messages fills the receiver's mailbox, and the node's memory with it. A call paces its caller, since the caller waits for each answer before it asks again. A stream of messages is paced by a window of credits: the receiver grants a number of messages, and the sender waits for the next grant when it has sent them.

```ernest
type ConsumerMsg = Item(Int) | Finished

type ProducerMsg = Granted(Int)

// Sends the items from `next` to `last` while it has credit, and waits for
// more when it has none.
fn produce(consumer : Address(ConsumerMsg),
           next : Int,
           last : Int,
           credit : Int) : Unit receiving ProducerMsg =
    if next > last then
        send(consumer, Finished)
    else if credit == 0 then receive {
        Granted(granted) -> produce(consumer, next, last, granted)
    } else {
        send(consumer, Item(next));
        produce(consumer, next + 1, last, credit - 1)
    }

// Takes the items, granting ten more each time it has taken ten.
fn consume(producer : Address(ProducerMsg), taken : Int, sum : Int) : Unit receiving ConsumerMsg =
    receive {
        Item(value) -> {
            if (taken + 1) % 10 == 0 then send(producer, Granted(10)) else Unit;
            consume(producer, taken + 1, sum + value)
        }
      | Finished ->
            Io.println("sum \{sum}")
    }

export fn main() : Unit receiving ConsumerMsg = {
    let me = self();
    let producer = spawn(fn() = produce(me, 1, 100, 0));
    send(producer, Granted(10));
    consume(producer, 0, 0)
}
```

```console
$ ern run pacing.erc
sum 5050
```

However slow the consumer, no more than ten items wait in its mailbox. Where nothing paces a queue, `Process.status` (§5.2) shows it building: for a live process it answers `Some(status)`, and `status.queued` is the number of messages waiting in its mailbox. A write paces its writer as a call does: `Io.println`, and every other write of the system modules, returns once its stream has taken the bytes, so a program's output goes at the pace of what reads it.

**Fan-out.** A process that sends each message to many receivers, as a chat room sends each line to its members, is not paced by any of them. A call to each would pace it by the slowest, and one receiver that stalls would then hold up all the others. So each receiver gets a window of its own. The sender keeps the credit each receiver has left, and sends only to one that has some; each receiver grants more as it takes what it was sent.

A receiver that writes each message on to a socket grants once its write has returned, and a write given behind earlier bytes returns once the far end has taken nearly all of them and its own (§8.8), so a client that stops reading stops the grants. A receiver whose credit stays at nothing has stalled, and the sender skips it or drops it, as its protocol says. Either way, no more than its window waits in its mailbox. `Process.status` shows such a queue building too, and a program paces its messages with its own protocol.

### 4.6 Explicit code replacement

A process can change its code while it runs, keeping its address and its state. The new code arrives in a message that the process's type provides for, as a function value. Here the function is one compiled into the program. In the shell it is one from a module that `:reload` compiled, the shell's command that compiles a changed module again (§9.3). On a peer, a node the program's configuration lists (§8), it is one that a spawn there brings, since a function value does not cross in a message but a spawn carries its code (§8.1, §8.3).

The counter of §4.2 gains an `Upgrade` constructor. The program is three parts of one file, `counter.ern`, which replaces the one of §4.2:

```ernest
// counter.ern
type CounterMsg = Inc(Int) | Get(Reply(Int)) | Upgrade(next : (Int) -> Unit receiving CounterMsg)

fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) ->
            count(total + amount)
      | Get(reply) -> {
            answer(reply, total);
            count(total)
        }
      | Upgrade(=next) ->
            next(total)
    }
```

`Upgrade` carries a function, `next`, the new loop. `next(total)` is a tail call into the new loop with the state.

A replacement loop that doubles each increment:

```ernest
// counter.ern
fn countTwice(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) ->
            countTwice(total + 2 * amount)
      | Get(reply) -> {
            answer(reply, total);
            countTwice(total)
        }
      | Upgrade(=next) ->
            next(total)
    }
```

And a `main` that upgrades after the first `Get`:

```ernest
// counter.ern
export fn main() : Unit = {
    let counter = spawn(fn() = count(0));
    send(counter, Inc(5));
    send(counter, Inc(3));
    match Address.call(counter, Get, 1000) {
        Some(total) -> Io.println("before upgrade: \{total}")
      | None -> Io.println("timeout")
    };
    send(counter, Upgrade(next = countTwice));
    send(counter, Inc(1));
    match Address.call(counter, Get, 1000) {
        Some(total) -> Io.println("after upgrade: \{total}")
      | None -> Io.println("timeout")
    }
}
```

```console
$ ern build counter.ern
$ ern run counter.erc
before upgrade: 8
after upgrade: 10
```

The address `counter` is unchanged, and the process behind it now runs `countTwice`, where `Inc(1)` adds 2.

### 4.7 The word counter as a process

A tally is a process that holds the counts and adds to them. `words.ern` continues:

```ernest
// words.ern, continued
export type TallyMsg = Add(Counts) | Top(limit : Int, reply : Reply(List(#(String, Int))))

export fn tally(counts : Counts) : Unit receiving TallyMsg =
    receive {
        Add(more) ->
            tally(Map.fold(more, counts, add))
      | Top(=limit, =reply) -> {
            answer(reply, top(counts, limit));
            tally(counts)
        }
    }
```

`Add` brings a map of counts, and `Map.fold` adds each word's count in with `add`, which takes the map, a word, and a count, the order the fold gives them. `Top` is a request, so it carries a `Reply`.

```console
$ ern build words.ern
$ ern shell words.erc
Ernest 0.14.0, session 1. :help for help.
> let tally = spawn(fn() = Words.tally(Map.empty))
tally : Address(Words.TallyMsg)
> send(tally, Words.Add(Words.count("the cat and the hat")))
> send(tally, Words.Add(Words.count("the bat")))
> Address.call(tally, fn(reply) = Words.Top(limit = 2, =reply), 1000)
Some([#("the", 3), #("and", 1)]) : Optional(List(#(String, Int)))
```

A `send` is `Unit`, which the shell does not print.

### 4.8 Exercise

**(a)** Does `Address.call(counter, ..., 1000)` returning `None` guarantee the callee did no work?

**(b)** A relay stands in front of the counter of §4.1 and passes every message on:

```ernest
type CounterMsg = Inc(Int) | Get(Reply(Int))

fn relay(counter : Address(CounterMsg)) : Unit receiving CounterMsg =
    receive {
        Inc(amount) -> {
            send(counter, Inc(amount));
            relay(counter)
        }
      | Get(reply) -> {
            send(counter, Get(reply));
            relay(counter)
        }
    }
```

Who answers a `Get` sent to the relay? With `answer(reply, 0)` written after the relay's `send`, what does a caller of the relay get?

**(c)** Add a request `Reset` to §4.1's `CounterMsg`: it answers the total and sets it to zero. Write its clause in `count`. Then leave the clause out and predict: does the program still compile, and what happens to a `Reset` sent to that counter?

## 5. Manage process lifetime

Two processes that talk must also know when the other is done.

### 5.1 Ping-pong

Two processes play: `ping` asks and `pong` answers, three rounds, and `main` waits for `pong` to end.

```ernest
type PongMsg = Ping(round : Int, reply : Reply(Int)) | Stop

type MainMsg = PongDone(Down)

export fn main() : Unit receiving MainMsg = {
    let opponent = spawnMonitored(fn() = pong(), PongDone);
    let _ = spawn(fn() = ping(opponent, 3));
    receive {
        PongDone(_) -> Unit
    }
}

fn ping(opponent : Address(PongMsg), round : Int) : Unit =
    if round == 0 then
        send(opponent, Stop)
    else {
        Io.println("ping \{round}");
        match Address.call(opponent, fn(reply) = Ping(=round, =reply), 5000) {
            Some(_) ->
                ping(opponent, round - 1)
          | None -> {
                Io.println("pong is not answering");
                send(opponent, Stop)
            }
        }
    }

fn pong() : Unit receiving PongMsg =
    receive {
        Ping(=round, =reply) -> {
            Io.println("pong \{round}");
            answer(reply, round);
            pong()
        }
      | Stop ->
            Unit
    }
```

`ping` receives nothing, and calls and sends all the same, so its type names no mailbox (§3.4).

`main` starts pong with `spawnMonitored`, which §5.2 explains, so that a `PongDone` arrives when pong ends, and waits for it. Had `main` returned at once, the program would have ended before the two had played, since returning from `main` ends every process (§4.2).

The output is `ping 3`, `pong 3`, `ping 2`, and so on, alternating. Messages from one sender arrive in the order sent, so ping's requests reach pong in order. Between two senders there is no order, so a program that needs one sends both from one process. `Io.println` returns once standard output has taken the line (report §12.1), and ping prints before it calls pong, pong before it answers, so each line is written before the next can be. Two processes whose writes nothing orders, two workers printing as they go, interleave in an order no rule fixes.

### 5.2 `monitor` and `Down`

An address is the permission to send to a process. A `Process` is its identity, which `Process.fromAddress(a)` gives for an address `a`, `Process.live()` lists, a `Down` carries, a monitor watches and `kill` ends, and which `Process.status` and `Tcp.give` (§8.8) take (report §6.5).

A monitor tells a process when another ends:

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> :type monitor
monitor : (Process, (Down) -> m) -> Unit receiving m
> :type monitorRestarts
monitorRestarts : (Process, (Down) -> m) -> Unit receiving m
> :type spawnMonitored
spawnMonitored : (() -> Unit receiving n, (Down) -> m) -> Address(n) receiving m
```

```ernest-prelude
type Down = Down(process : Process, reason : Reason, site : String)

type Reason = Returned | Killed | ProgramEnd | Fault(String) | Unknown | Unreachable | Restarted
```

`monitor(child, wrap)` puts `wrap(d)` in the watcher's mailbox when the process `child` dies, or at once if it is dead already, with the reason `Unknown`, since the runtime keeps nothing of a process that has ended. `child` is a `Process`: watching a process needs no permission to send to it, so a server watches the clients it holds no address to. A process a program starts is watched from its start with `spawnMonitored(f, wrap)`, `spawn` and `monitor` in one step, so that no end comes before the watch. `monitorRestarts(child, wrap)` watches as `monitor` does and is told of each restart in place too, with the reason `Restarted` (§6.5).

`demonitor(child)` ends every watch the caller holds on `child`; a `Down` already in its mailbox stays, and none comes after (report §6.9). A watcher that watches `child` again tells such a `Down` from the new watch's by a wrap that carries what each watch is for, `fn(d) = Watched(round, d)`, and a guard on it where it receives.

`wrap` is the monitor's *wrap*, the function that makes the watcher's message from the runtime's `Down`: in ping-pong, `PongDone` is a constructor of `MainMsg` that carries one. A `Down` says the process ended, not that it succeeded; its `process` says which, its `reason` says how, and its `site` says where it was spawned, the top-level declaration and the line of the spawn, `Counter.main:19`.

A process that monitors a worker while waiting for its result gets two messages, the result and the death. A `Down` comes from the runtime and not from the process that ended, so the report gives it no order with that process's own messages (§5.1, report §6.4, report §6.9). Whichever comes second is still in the mailbox when the next worker is monitored.

A worker whose whole job is to compute a value is run by `Process.run(f)` instead. It runs `f` in a process of its own, waits for the process's end, and answers once: `Right(v)` with the value `f` returned, or `Left(reason)` with the reason the process ended with:

```console
> :type Process.run
Process.run : (() -> a receiving m) -> Either(Reason, a)
```

```ernest
fn work(job : Int) : Int =
    job * job

fn report(job : Int) : Unit =
    match Process.run(fn() = work(job)) {
        Right(value) ->
            Io.println("job \{job}: \{value}")
      | Left(reason) -> {
            let reasonText = Io.show(reason);
            Io.println("job \{job}: the worker ended, \{reasonText}")
        }
    }

export fn main() : Unit = {
    report(1);
    report(2)
}
```

```console
$ ern run jobs.erc
job 1: 1
job 2: 4
```

`report` receives nothing: the answer reaches it as a call's does (§4.5), and it waits as long as a direct call of `work` would. A fault in `work` ends the worker and not `report`, and `ern run` reports it under the line where `Process.run` is written, as it reports a spawned process's fault (report Appendix E.21). `monitor` and `spawnMonitored` stay for a process that lives on beside its watcher, whose end is news and not an answer.

`Process.live()` lists the live processes, `Process.status(process)` tells where one was spawned, how many messages wait for it, whether it runs, waits in a `receive` or calls, on whom and since when, and the bytes it holds, and `Process.subscribeFaults(wrap)` sends the subscriber every fault as it happens (report Appendix E.21). They are for seeing what runs, and a program is still written with the addresses it was given.

### 5.3 `kill`

One process may end another:

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> :type kill
kill : (Process) -> Unit
```

`kill(process)` ends the process, and its monitors receive `Down(reason = Killed, ...)`. It takes a `Process`, as `monitor` does (§5.2): `kill(Process.fromAddress(worker))` for one at an address, and one kept by its identity or found by `Process.live()` as it stands (report §6.9). The process may run a little before it stops. The interpreter of [`examples/interpreter.ern`](../examples/interpreter.ern) kills an evaluation that runs too long.

### 5.4 Deadlock

When every process waits in a `receive` or a `callForever` that nothing can ever satisfy, the entry process faults with `deadlock`, and the program ends. A process waiting for a timer, a key, a socket, a file, a program it started or a foreign process's answer is waiting for something that can come, so an idle server is not deadlocked. A process stuck while another can still run or deliver is not found: two workers waiting on each other in a server with its listener open wait on, as they would on Erlang. Report §8.6 gives the exact condition. `:processes` in the shell shows such a part: it names each call's callee and how long it has waited, and writes a line for each cycle of calls without limit (report §11.2).

A delivery that foreign code arranges for after its call has returned, from a timer or a process of the *host*, the Erlang runtime Ernest runs on and the operating system under it, is one the runtime does not see coming, so `ern run` and `ern test` fault a program that waits for it alone with `deadlock` (§8.5).

The fault's trace is the entry process's. A frame of a process waiting in a `receive` names the `receive`'s line (report Appendix E.21).

Beneath the trace the fault's report lists the other processes left waiting, a line for each group with one spawn site, one frame they wait in and one callee, with their count. A process waiting in a call has the call's callee, which the line names by its spawn site after `on`. One waiting in a `receive` has none. [`examples/lease_broker.ern`](../examples/lease_broker.ern) run with the argument `deadlock` writes so of its three clients, which call the broker: `3 processes of LeaseBroker.started:349 wait in LeaseBroker.holding:367 on LeaseBroker.broker:161` (report §12.4).

A node started with `--config-dir` detects no deadlock: it goes on waiting where every process waits, and a wait on another node's process, which only such a node can make, is never found to be one (report §8.6). Nor does a shell detect one while it holds the terminal. There `C-c` ends an input left waiting, and its line names where it waited, the input's frame and, where it waited in a call, the callee's spawn site after `on`, as the line of waiting processes above writes them: `Killed, waiting in Stuck.ask:12 on Stuck.start:9` (§9.3, report §11.2).

### 5.5 A process's addresses

A process has one mailbox, and its mailbox has one type, but the process may be reached through many addresses, each of the type it accepts. `self()` is one: in a process whose mailbox is `GameMsg`, an `Address(GameMsg)`. `adapted` makes others:

```console
$ ern shell
Ernest 0.14.0, session 1. :help for help.
> :type adapted
adapted : (Address(b), (a) -> b) -> Address(a)
```

`adapted(target, convert)` is an `Address(a)`: an `a` sent to it arrives at `target` as `convert(a)`. An adapted address is not a process; it is a value, kept like any other.

**A sender of another type.** Whoever sends need not know the type of the mailbox it sends to. A worker written to report to an `Address(Either(String, Int))` knows nothing of the program's `GameMsg`. Given `adapted(me, Done)`, its report arrives as `Done(result)`:

```ernest
type GameMsg = Done(Either(String, Int)) | Ticked(Int)

fn worker(report : Address(Either(String, Int))) : Unit =
    send(report, Right(42))

fn startWorker() : Unit receiving GameMsg = {
    let me = self();
    let _ = spawn(fn() = worker(adapted(me, Done)));
    receive {
        Done(Right(n)) -> Io.println("done: \{n}")
      | Done(Left(error)) -> Io.println("failed: \{error}")
      | Ticked(_) -> Unit
    }
}
```

A library is used the same way, written against a message type of its own, so a program never needs one message type for all its processes.

**A protocol apart from the mailbox.** A mailbox type holds what a process tells itself, a tick or a `Down`, beside what others ask of it, and whoever holds the process's address could send it either. A process that is to be sent its protocol alone has two types, the protocol and the mailbox's own around it, and is reached by an adapted address of the protocol's type:

```ernest
type CounterMsg = Inc(Int) | Get(Reply(Int))

type Msg = Request(CounterMsg) | Ticked(Int)

// A counter of the hour, which starts over at each tick of its own alarm.
// The address it is reached by takes a CounterMsg and no tick.
fn start() : Address(CounterMsg) =
    adapted(spawn(fn() = hour()), Request)

fn hour() : Unit receiving Msg = {
    let _ = Clock.alarm(3_600_000, Ticked);
    count(0)
}

fn count(total : Int) : Unit receiving Msg =
    receive {
        Request(Inc(amount)) ->
            count(total + amount)
      | Request(Get(reply)) -> {
            answer(reply, total);
            count(total)
        }
      | Ticked(_) ->
            hour()
    }

export fn main() : Unit = {
    let counter = start();
    send(counter, Inc(5));
    Io.println("this hour: " <> Io.show(Address.call(counter, Get, 1000)))
}
```

```console
$ ern run hourly.erc
this hour: Some(5)
```

`counter` is an `Address(CounterMsg)`, so `send(counter, Ticked(0))` is refused as §0's send of a `String` is, and the loop takes each request inside `Request`. `Clock.alarm` puts the tick in the counter's own mailbox, as *Whatever arrives later is delivered so too* says below. A service offered to other nodes may have the same two types, as the store of §8.2's *The program's end* does.

**One process behind them all.** Addresses have no equality, since an adapted address holds a function. The process behind an address has: `Process.fromAddress(a)` is the same `Process` (§5.2) through every adapted address, which can key a `Map` or be kept in a `Set` and to which nothing can be sent.

```ernest
type CountMsg = Counted(Int)

fn oneProcess(me : Address(CountMsg)) : Bool =
    Process.fromAddress(adapted(me, Counted)) == Process.fromAddress(me)
```

`oneProcess(self())` is `true`, and `adapted(me, Counted) == me` does not compile.

**Addresses travel.** An address is a value: it goes in a message, a field or a list, as `Link(me)` does in [`examples/file_sync.ern`](../examples/file_sync.ern). To another node, an adapted address of the sender's own process goes too: its function is applied here, and the address keeps nothing alive here meanwhile (§8.2, report §6.5).

**Where the function runs.** The function is applied on the node that made the adapted address. A `send` from that node applies it in the sender, at the `send`, which returns once it has; a message from another node has it applied as the message arrives there (report §6.5, §8.7). The sender's messages keep their order through it (§5.1). A wrap has no sender to run in, so the runtime applies it as it delivers the message. Either way, a fault in the function is the fault of the process the message is for, not of the one that sent it (report §6.5, report §6.9), so keep the function to shaping the value:

```ernest
type SplitMsg = Half(Int)

fn halves(target : Address(SplitMsg)) : Address(Int) =
    adapted(target, fn(n) = Half(100 / n))
```

A `0` sent to `halves(t)` faults the process `t` names, with `division by zero`, and the sender goes on.

In the function, `self()`, `Process.current()` and `monitor` are those of one process, which also owns what the function opens (report §6.5, report §6.9):

- the sender's, where the `send` applies the function;
- the target's, where the function is applied as the message arrives and the target is on the node that made the address, as a wrap's are its recipient's;
- the process the runtime keeps for the address, where the function is applied as the message arrives and the target is on another node.

**Whatever arrives later is delivered so too.** Wherever something arrives later, the function that asks for it takes the function that makes the caller's message from its own, as report Appendix E.0's shape rule 8 has a function that delivers later take it: `monitor(child, wrap)` (§5.2), `Clock.alarm(ms, wrap)`, which puts `wrap(time)` in the caller's mailbox after `ms` milliseconds, `time` the moment it fired, `Terminal.subscribe(wrap)`, which puts every key pressed and every resize in it, and `Process.subscribeFaults(wrap)`.

A constructor with one positional field is a function value, so `Clock.alarm(100, Ticked)` delivers `Ticked(time)`. A message that needs no value is made by a lambda that ignores it, `Clock.alarm(100, fn(_) = Refresh)` for a constructor `Refresh` without fields. The function that makes the message receives nothing; the one that takes it asks for a delivery into the caller's mailbox, and its type says so, `receiving m` (§4.1).

`Clock.alarm` fires once. A periodic tick is scheduled again after each tick is handled, and only then: a loop that scheduled one on every message would add a timer per key pressed. Two functions keep the two apart:

```ernest
type GameMsg = Ticked(Int) | Typed(Char)

type World = World(score : Int)

fn step(world : World) : World =
    World(score = world.score + 1)

fn game(state : World) : Unit receiving GameMsg = {
    let _ = Clock.alarm(100, Ticked);
    waitForTick(state)
}

fn waitForTick(state : World) : Unit receiving GameMsg =
    receive {
        Ticked(_) -> game(step(state))
      | Typed(_) -> waitForTick(state)
    }
```

`game` schedules one alarm and hands over to `waitForTick`, which takes the keys typed without touching the alarm; only a `Ticked` returns to `game`, which schedules the next. `Clock.alarm` answers the alarm it set, a `Clock.Alarm`, which `Clock.cancel` ends; `game` never cancels one, so it drops it with `let _` (report Appendix E.15). `step` reads the world's field by selecting it, `world.score`.

`Clock.cancel(alarm)` ends an alarm that has neither fired nor ended, and answers `true`; any other it leaves, and answers `false`. A fired alarm's message is on its way or in the mailbox, which no cancel takes back. So a deadline for a piece of work carries the work's id, `let alarm = Clock.alarm(5000, fn(_) = Expired(job))`, and the loop that waits cancels it when the work ends and still matches every `Expired`, acting on one whose job is still open and dropping the rest; a message that no `receive` takes stays in the mailbox for as long as the process lives (report Appendix E.15).

A time is the milliseconds since the epoch, which `Clock.now()` answers, and elapsed time is measured by `Clock.monotonic()`, a reading that never goes back (report Appendix E.15). A program that wants a fresh seed takes the time, `Random.seed(Clock.now())`.

**What does not deliver.** `Io.readLine`, `Os.read` (§8.9) and `Tcp.read` (§8.8) put nothing in the reader's mailbox. Each is a call, answered to the process that made it, which waits for the answer; two processes that read one socket each get the part that answers their own read. A process that must go on taking messages while input may come gives the reading to a process of its own, which reads and sends what it read to an address it was given:

```ernest
type ChatMsg = Line(Optional(String)) | Said(String)

fn reader(listener : Address(Optional(String))) : Unit = {
    let line = Io.readLine();
    send(listener, line);
    match line {
        Some(_) -> reader(listener)
      | None -> Unit
    }
}

fn chat() : Unit receiving ChatMsg = {
    let me = self();
    let _ = spawn(fn() = reader(adapted(me, Line)));
    talk()
}

fn talk() : Unit receiving ChatMsg =
    receive {
        Line(Some(text)) -> {
            Io.println("you: \{text}");
            talk()
        }
      | Line(None) ->
            Unit
      | Said(text) -> {
            Io.println("them: \{text}");
            talk()
        }
    }
```

### 5.6 The word counter at once

Several texts are counted at once, by a worker each, and the tally totals them. `words.ern` gets its `main`:

```ernest
// words.ern, continued
export fn main() : Unit = {
    let totals = spawn(fn() = tally(Map.empty));
    let texts = ["the cat and the hat", "the bat and the ball", "a cat"];
    List.forEach(Process.runEach(texts, count), fn(outcome) = match outcome {
        Right(counts) -> send(totals, Add(counts))
      | Left(reason) -> Io.println("a worker ended: " <> Io.show(reason))
    });
    match Address.call(totals, fn(reply) = Top(limit = 3, =reply), 1000) {
        Some(best) -> List.forEach(best, fn(#(w, c)) = Io.println("\{w} \{c}"))
      | None -> Io.println("the tally did not answer")
    }
}
```

```console
$ ern build words.ern
$ ern run words.erc
the 4
and 2
cat 2
```

`Process.runEach(texts, count)` runs `count` on each text in a process of its own, all at once, and once every one has ended answers what each ended with, in the order of the texts: the map, or how the worker ended, as `Process.run` answers it (§5.2). `main` waits in it and receives nothing. Each worker counts one text, and the map goes to `main`, not to the tally. Messages are ordered per sender only (§5.1), so an `Add` a worker sent to the tally could arrive after the `Top` that `main` sends; sent by `main`, they arrive in order. A worker that faults is reported.

### 5.7 Exercise

**(a)** The ping-pong program prints `ping 3`, `pong 3`, `ping 2`, and so on (§5.1). Move pong's `Io.println` below its `answer`. Is the alternation still guaranteed?

**(b)** Write §5.2's `report` with `spawnMonitored` and a `receive` in place of `Process.run`. Which clauses does the wait need, and what can `jobs.erc` print for job 1 without the one that reads a `Down`'s reason?

## 6. Handle failure

Something goes wrong in one of three ways, and each has its place. A failure the caller can act on is a value. A failure another process must act on is a message. What the program did not expect is a fault, which ends the process it happens in, or restarts it in place, and the processes that watch it decide what follows. Nothing is caught: there is no exception to throw and no handler to catch one, so the path a failure takes is always in the code.

### 6.1 A value

A failure the caller can act on is returned: `Optional` when absence is the whole story, `Either` when there is a reason (report §7.1). `<-` passes a `Left` on without a line written for it (§2.7), and a statement cannot drop one (§0).

```ernest
type Config = Config(port : Int, workers : Int)

fn field(text : String, name : String) : Either(String, Int) = {
    let number <- Either.fromOptional(String.toInt(text), "\{name} is not a number");
    if number > 0 then Right(number) else Left("\{name} must be positive")
}

fn parse(portText : String, workersText : String) : Either(String, Config) = {
    let port <- field(portText, "port");
    let workers <- field(workersText, "workers");
    Right(Config(=port, =workers))
}

fn show(result : Either(String, Config)) : String =
    match result {
        Right(Config(=port, =workers)) -> "port \{port}, \{workers} workers"
      | Left(error) -> "no config: \{error}"
    }

export fn main() : Unit = {
    Io.println(show(parse("8080", "4")));
    Io.println(show(parse("8080", "four")))
}
```

```console
$ ern run config.erc
port 8080, 4 workers
no config: workers is not a number
```

`field` checks one number, `parse` chains two checks and stops at the first `Left`, and `show` is the one place that decides what a failure means.

### 6.2 A message

Between processes a failure is part of the protocol. A request whose work can fail is answered with an `Either`, and the process that asked handles a `Left` as it handles any answer (report §7.2). `Address.call` adds a case of its own, `None`, for an answer that did not come: in time, or at all, where the callee ended or restarted (§4.5) or its node went out of reach (§8.2). A deadline bounds how long the caller waits for the answer: `None` says that no answer was obtained, not whether the callee did the work, or will.

```ernest
type ParserMsg = Parse(text : String, reply : Reply(Either(String, Int)))

fn parsing() : Unit receiving ParserMsg =
    receive {
        Parse(=text, =reply) -> {
            answer(reply, Either.fromOptional(String.toInt(text), "\{text} is not a number"));
            parsing()
        }
    }

fn outcome(parser : Address(ParserMsg), text : String) : String =
    match Address.call(parser, fn(reply) = Parse(=text, =reply), 1000) {
        Some(Right(n)) -> "parsed \{n}"
      | Some(Left(error)) -> "refused: \{error}"
      | None -> "no answer"
    }

fn doubled(parser : Address(ParserMsg), text : String) : Either(String, Int) = {
    let answered = Address.call(parser, fn(reply) = Parse(=text, =reply), 1000);
    let parsed <- Either.fromOptional(answered, "no answer");
    let number <- parsed;
    Right(2 * number)
}

export fn main() : Unit = {
    let parser = spawn(fn() = parsing());
    Io.println(outcome(parser, "42"));
    Io.println(outcome(parser, "forty-two"));
    Io.println(Io.show(doubled(parser, "21")))
}
```

```console
$ ern run ask.erc
parsed 42
refused: forty-two is not a number
Right(42)
```

The parser refuses the text and goes on serving. A refusal is an answer, not a failure of the parser.

A caller that answers an `Either` itself chains both failures with `<-` (§6.1): `doubled` names the call's `None` as a `Left`, and its two binds stop at the first `Left`, the call's or the parser's.

### 6.3 A fault

A fault is what the program did not expect: a division by zero, a `Float` result out of range, a `fault("...")` the program calls on an invariant it finds broken. A failure of the runtime, a spawn past the host's limit of processes among them, is one too (report §7.4). Running out of memory is no fault: the host ends the whole program (report §10).

A fault ends the process it happens in, and only that process, unless the process restarts (§6.5). A process that monitors it receives a `Down` whose reason is `Fault(cause)`:

```ernest
type MainMsg = WorkerDied(Down)

fn average(total : Int, count : Int) : Int =
    total / count

fn worker(count : Int) : Unit =
    Io.println(Int.toString(average(100, count)))

export fn main() : Unit receiving MainMsg = {
    let _ = spawnMonitored(fn() = worker(0), WorkerDied);
    receive {
        WorkerDied(Down(reason = Fault(cause), =site)) ->
            Io.println("the worker spawned at \{site} faulted: \{cause}")
      | WorkerDied(_) ->
            Io.println("the worker ended")
    }
}
```

```console
$ ern run faults.erc
the process of Faults.main:10 faulted: division by zero
    erlang:'div'/2
    Faults.average:4
    Faults.worker:7
the worker spawned at Faults.main:10 faulted: division by zero
```

`average` receives nothing and still faults. A function that receives and one that does not can each fault or run forever: `a / b` with `b = 0` faults although its type is `(Int, Int) -> Int`, and `fault("...")` has every type and faults when it is reached, though a call known never to return, `fault`'s among them, is refused where it is given as an argument (report §5.2). `receiving` says only that a function receives, not whether it can fault.

The first four lines are `ern run`'s own: it writes every fault to standard error as it happens, a line naming the process by its spawn site, a `Down`'s `site` (§5.2), with the cause, whatever the program does about it.

A fault in one process does not affect another, apart from the faults that reach beyond their process. A fault in the entry process ends the program, and `ern run` exits with status 1, as a fault in an initializer does. A fault in a function that makes a message, an adapted address's (§5.5) or the wrap given to `monitor`, `Clock.alarm`, `Terminal.subscribe` or `Process.subscribeFaults`, is the fault of the process the message is for, which meets it at a `receive` or as its function returns (report §6.3). The loss of a peer faults no process, except one waiting in `Address.callForever` on one of its processes (§8.2, report §8.7).

A fault in a process that a `callForever` waits on faults the caller with the same cause. The caller's line names the callee's spawn site after the cause, `, the fault of the callee` and the site, or, where the callee is a process of another node, whose site is empty here, its peer, `, on the peer foo`, as a compute's fault is named (§8.1). A `Down` of the caller carries the cause alone (report §6.6, report §11.2).

A process that is killed, or that ends with the program, has not faulted. A deadlock is a fault of the entry process (§5.4).

Beneath a fault's line `ern run` writes the fault's trace, where the fault arose, a frame a line, the innermost first: the host's division, in `average` at line 4, which `worker` called at line 7. A frame of the program is named as a spawn site is, a lambda's by the declaration it is written in, and the trace goes no deeper than the program's outermost frame, the runtime's own frames left out except where the cause names a host error, a failure of the runtime or a foreign function's raise (report §7.4, Appendix E.21). A function whose last act is a call leaves no frame, since the call takes its place, as a tail call does in §4.1, so the lambda that called `worker` is not among them: a trace shows where the process stood, not every call that led there.

A trace keeps twelve lines, and a deeper stack's ends with a thirteenth that counts the frames left out, `... 6 more frames`. A run of identical lines is one line, so a function that calls itself shows one frame, whatever its depth. A frame of the standard library's own Ernest names its line in the library's source, `Process.run:366` in §6.4's trace. The repository holds that source and an installation does not ship it, so a reader does not follow the frame (report Appendix E.21).

Where standard error goes to a file or a pipe, and not to a service manager's journal (§9.5), each line begins with the time of the fault (report §11.2).

### 6.4 Let it crash

A worker need not guard against what it did not expect. It faults, and the process that watches it decides what follows: it tries again, gives up, or ends too. The recovery is written once, in the watcher, and the worker's code is only its work. The watcher supervises the worker, and it runs each job by `Process.run` and reads the answer (§5.2):

```ernest
fn supervise(jobs : List(Int)) : Unit =
    match jobs {
        [] ->
            Io.println("all jobs done")
      | job :: rest -> {
            let ended = outcome(Process.run(fn() = 100 / job));
            Io.println("\{job}: \{ended}");
            supervise(rest)
        }
    }

// The worker's answer, or how it ended.
fn outcome(ran : Either(Reason, Int)) : String =
    match ran {
        Right(value) -> Int.toString(value)
      | Left(Fault(cause)) -> "failed, \{cause}"
      | Left(reason) -> "ended, " <> Io.show(reason)
    }

export fn main() : Unit =
    supervise([4, 0, 5])
```

```console
$ ern run tasks.erc
4: 25
the process of Tasks.supervise:6 faulted: division by zero
    erlang:'div'/2
    Tasks.supervise:6
    Process.run:366
0: failed, division by zero
5: 20
all jobs done
```

A process for each job is the restart: the job that faulted ends its own worker, and the next job starts with a fresh one. Of the program, only `supervise` prints, so what became of each job is said in one place; the second line, with the trace beneath it, is `ern run`'s report of the fault (§6.3). Its last frame is `Process.run`'s, which called the job's function in the worker. The worker's answer comes back to its supervisor, which knows the job and decides what follows.

What must survive a fault lives in the process that does not fault: here the list of jobs is the watcher's. A long-lived process restarts in place instead, which §6.5 shows, and a group of them restarts together under the standard library's `Supervisor`, which §6.6 shows. A process that must not outlive another monitors it and returns when it dies.

### 6.5 A service

A *service* is a process the program reaches by name. The name is a top-level binding whose value is the process's address, `counter` below, so a module sends to the process by writing its name, and `export` says which modules may. The name is resolved by the compiler, in the module's scope, like any other name, and is typed by its declaration, so a node keeps no registry of its own processes.

```ernest
export type CounterMsg = Add(amount : Int, reply : Reply(Int))

// The service: the program's counter, reached by this name.
export let counter : Address(CounterMsg) = start()

// A counter, restarted in place after a fault. A test calls it for a
// counter of its own.
export fn start() : Address(CounterMsg) =
    spawn(restarting(RestartLimit(restarts = 3, within = 5000), fn() = count(0)))

// The counter's loop, which faults on a negative amount.
fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Add(=amount, =reply) ->
            if amount < 0 then
                fault("a negative amount")
            else {
                answer(reply, total + amount);
                count(total + amount)
            }
    }

export fn main() : Unit = {
    let add = fn(amount) = Address.call(counter, fn(reply) = Add(=amount, =reply), 1000);
    Io.println(Io.show(add(2)));
    Io.println(Io.show(add(-1)));
    Io.println(Io.show(add(3)))
}
```

```console
$ ern run counter.erc
Some(2)
the process of Counter.start:9 faulted, restarted: a negative amount
    Counter.count:16
None
Some(3)
```

`counter` is evaluated before `main` runs, like every top-level `let` (§2.2). An initializer runs in the entry process, as a body whose mailbox type is `Never`, the type with no values, to which nothing can be sent (§4.1): it may spawn, send, call and sleep, and a `receive` in its own body is a type error (report §4.6). So a service's `let` starts its process and nothing waits.

`restarting(RestartLimit(restarts = 3, within = 5000), f)` is a function that runs `f`, and runs it again after a fault, in the same process, with the same address. The new run begins with an empty mailbox, and what the process asked the runtime for, an alarm, a monitor, a subscription, is canceled (report §6.9). Whoever holds the address keeps it, so nothing is handed out again after a restart. What the loop held is gone: the count starts at zero again, as `Some(3)` shows.

After three restarts within five seconds, the next fault ends the process (report §6.9); `restarting(Unlimited, f)` restarts with no limit. The binding then names an ended process for the rest of the run, an `Address.call` to it answering `None` at once, and the program goes on unless a process that monitors the service acts on its end, by ending the program or by starting a new service. A restart is not an end: no `monitor` hears of it, and the process's `Down` comes only when it ends for good; a restart monitor hears of it, as the end of this section shows.

A client is not told of a restart, which ends a call waiting at it (§4.5): `Address.call` answers `None`, as the call waiting when the counter faulted does here, and `Address.callForever` would fault the caller with the same cause, `a negative amount` (§6.3, report §6.6). A caller that must outlive a service's faults calls with a limit. The second line, with the trace beneath it, is `ern run`'s report of the fault (§6.3).

The path that calls `fault` (§6.3) does not answer `reply`: the fault ends the counter's run, and the call waiting on it with it. `start` is exported beside the binding so that a test can start a counter of its own instead of sharing the program's.

A process that keeps something for another, a lease it lent or a lock it granted, must hear of the other's restart, since the new run holds nothing of the old one. `monitorRestarts(process, wrap)` is a *restart monitor*: a monitor that is told of each restart too, with the reason `Restarted`, and stands until the process ends or its node is lost (§8.2), each of which it is told of as `monitor` is (report §6.9):

```ernest
type MainMsg = Watched(Down)

type HolderMsg = Hold(lease : Int) | Use(lease : Int)

// A holder of leases, restarted in place, which faults on a lease it does
// not hold.
fn hold(leases : List(Int)) : Unit receiving HolderMsg =
    receive {
        Hold(=lease) -> hold(lease :: leases)
      | Use(=lease) -> if List.contains(leases, lease) then hold(leases) else fault("no such lease")
    }

// What the holder was lent, taken back when the restart monitor tells of
// a restart, since the new run holds none of it, or of the end.
fn takeBack(lent : List(Int)) : Unit receiving MainMsg =
    receive {
        Watched(Down(=reason)) -> Io.println(Io.show(reason) <> ", taken back: " <> Io.show(lent))
    }

export fn main() : Unit receiving MainMsg = {
    let holder = spawn(restarting(Unlimited, fn() = hold([])));
    monitorRestarts(Process.fromAddress(holder), Watched);
    send(holder, Hold(lease = 1));
    send(holder, Hold(lease = 2));
    send(holder, Use(lease = 3));
    takeBack([1, 2]);
    kill(Process.fromAddress(holder));
    takeBack([])
}
```

```console
$ ern run lease.erc
the process of Lease.main:21 faulted, restarted: no such lease
    Lease.hold:10
Restarted, taken back: [1, 2]
Killed, taken back: []
```

`main` lends the holder two leases and asks it to use a third, which faults it. The restart monitor tells `main` of the restart, and `main` takes back what the old run held. The monitor stands, so the `kill` is told too; a `monitor` in its place would have told only the `Killed`.

The `Restarted` reaches the watcher before anything the new run sends: the restart waits until each restart monitor's wrap has placed its message, so a wrap that does not finish holds the restart up (report §6.9).

### 6.6 A supervisor

`restarting` restarts one process. A *supervisor* restarts a group of processes, its children, together when one of them faults, and gives up when they fault too often. The standard library's `Supervisor` is one (report Appendix E.22). The program spawns the supervisor and each child, usually as service bindings:

```ernest
// pair.ern
type CounterMsg = Add(amount : Int, reply : Reply(Int))

let group : Address(Supervisor.GroupMsg) =
    spawn(Supervisor.group(Supervisor.OneForAll, RestartLimit(restarts = 3, within = 5000)))

let visits : Address(CounterMsg) = spawn(Supervisor.child(group, fn() = count(0)))

let sales : Address(CounterMsg) = spawn(Supervisor.child(group, fn() = count(0)))

fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Add(=amount, =reply) ->
            if amount < 0 then
                fault("a negative amount")
            else {
                answer(reply, total + amount);
                count(total + amount)
            }
    }

fn add(counter : Address(CounterMsg), amount : Int) : Optional(Int) =
    Address.call(counter, fn(reply) = Add(=amount, =reply), 1000)

export fn main() : Unit = {
    Io.println(Io.show(add(visits, 2)) <> " " <> Io.show(add(sales, 5)));
    Io.println(Io.show(add(visits, -1)));
    Io.println(Io.show(add(visits, 1)) <> " " <> Io.show(add(sales, 1)))
}
```

```console
$ ern run pair.erc
Some(2) Some(5)
the process of Pair.visits:7 faulted, restarted: a negative amount
    Pair.count:15
None
Some(1) Some(1)
```

`Supervisor.group(strategy, limit)` is the function the supervisor runs, its mailbox type `Supervisor.GroupMsg`, which the module keeps abstract, and `Supervisor.child(group, f)` the function a child runs. The program spawns each itself, as it spawns the function `restarting` gives (§6.5), so the fault line names the spawn's site, which several children spawned at one site share. A child joins the group before `f` runs, and waits until the supervisor has it. After a fault it runs `f` again in place, as under `restarting`.

**Which siblings restart.** The strategy says which siblings restart with the child that faulted:

- `OneForOne` restarts none.
- `OneForAll` restarts every other child, so `sales` starts from zero too.
- `RestForOne` restarts the children spawned after it, for services that use the ones before them. The order is the order of the `spawn`s, not of the joins, which the scheduler decides.

**How a sibling restarts.** A sibling runs on until it next waits, in a `receive`, in `Clock.sleep`, for a call's answer or for a load's, and restarts there, with the same address, as a fault restarts a process. A sibling that never waits is never restarted (report Appendix E.22). Its restart is not a fault, so `ern run` reports only the fault of `visits`. The child that faulted waits meanwhile, and runs again only once each sibling has restarted, so a sibling busy in a long computation keeps it down, and a call to it waits, and answers `None` where its deadline passes before every sibling has reached a wait; its request is still served.

**What a caller sees.** A call waiting on a sibling as it restarts ends: `Address.call` answers `None`, and `Address.callForever` faults with `callee was restarted` (report §6.6). So for a moment after a fault, a call to a sibling may be answered from its old state, end, or be answered from its new one.

A call to the child that faulted, made after its fault, is answered by the group restarted whole (report Appendix E.22): `add(visits, 1)` is, and `sales` has restarted before `main` asks it. A request that reaches the child before its fault, behind the message that faults it, is lost with the mailbox the restart empties, and its call answers `None`. A restart keeps the address and loses the state, so a client that relies on a service's state after a fault takes the state as lost and asks again.

**The limit.** The limit is the group's. When its children have faulted `restarts` times within `within` milliseconds, the next fault makes the supervisor give up: it faults, with `supervisor restart limit reached`. That child's fault is reported `faulted, restarted` as the others are, though the child runs nothing more, and the supervisor's own fault is the next line, the group's verdict (report Appendix E.22). A supervisor at the root that gives up dies, and its children are killed after it (*Stopping a group*, below). Its bindings then name ended processes for the rest of the run, a call to one answering `None` at once, and the program goes on unless a process that monitors the supervisor acts on its end. A `main` that is to end with its group monitors `Process.fromAddress(group)` and returns at the `Down`.

**A tree of groups.** A supervisor is a child like any other, `spawn(Supervisor.child(parent, Supervisor.group(...)))`, so groups form a tree. A supervisor under a parent restarts in place when it gives up, or when its parent restarts it with a sibling, and asks each of its children to restart; every binding keeps its address, and the fault is the parent's to count. A child that waits to run again, the child at whose fault the supervisor gave up among them, is not asked, and runs again once each of the others has restarted or ended. A supervisor and its children run on one node; between nodes, a process watches another with `monitor` (§8).

**Stopping a group.** When a supervisor dies, given up, killed, or of a defect of its own, its children are killed after it, the last spawned first, each once the one before has ended; so `kill(Process.fromAddress(group))` stops a group. A killed process runs nothing more, so a child that must finish its work, a file to flush, is sent a message of its own protocol first.

**Who is in a group.** A child that returns or is killed leaves the group, and a child may join at any time, so one supervisor also holds the children a program starts while it runs, one per connection.

### 6.7 Exercise

Given:

```ernest
fn first(list : List(Int)) : Int =
    match list {
        x :: _ -> x
      | [] -> fault("first of an empty list")
    }
```

What happens when `main` calls `first([])`, and how would `first` make the empty list the caller's to handle?

## 7. Organize code

A program is one or more modules. A module is a `.ern` file, and its path is its namespace. Two modules may not depend on each other, directly or through others (report §4.1).

### 7.1 Modules and namespaces

A module is a file, and a program of two is a module that uses another:

```ernest
// shop/order.ern  (namespace Shop.Order)
export type Order = Order(item : String, count : Int)

/// The order a text holds: never `None` for two words, the second an integer.
export fn parse(text : String) : Optional(Order) =
    match String.words(text) {
        [item, digits] -> Optional.map(String.toInt(digits), fn(count) = Order(=item, =count))
      | _ -> None
    }
```

```ernest
// main.ern  (namespace Main)
export fn main() : Unit =
    match Shop.Order.parse("apples 3") {
        Some(Shop.Order.Order(=item, =count)) -> Io.println("\{count} \{item}")
      | None -> Io.println("bad order")
    }
```

`main.ern` stands at the root, so it names the constructor `Shop.Order.Order` by its whole name, as it names the function.

Compile the whole tree into `build/` and run:

```console
$ ern build --build-root build .         # walks the source tree, writes build/shop/order.erc and build/main.erc
$ ern run build/main.erc                 # build/shop/order.erc is found under main.erc's root, build, which is on the load path
3 apples
```

A module may export several entry points: `ern run` runs `export fn main`, and `--main` names another exported function that takes no arguments and returns `Unit`, here `check`, which `main.ern` gains:

```ernest
// main.ern, continued
export fn check() : Unit =
    Io.println(Io.show(Shop.Order.parse("pears two")))
```

```console
$ ern build --build-root build .
$ ern run --main check build/main.erc
None
```

Directory mode compiles the modules in the order their dependencies need, and a second run compiles again only what changed (§9.1).

A build of one file, `ern build main.ern`, compiles that module alone, so a program of several modules builds its directory. A build reads a module's namespace from the source root and writes its `.erc` beside the source, unless `--build-root` names another directory. In a package (§9.6) the source root is its `src` and the build root its `build`. A program becomes a package when it names one: a library taken from an archive is a package, named by its `package.conf` (§9.6). A directory of the program's own compiled modules needs none, and is added with `--load-path` (§9.1).

**The file's path is its namespace.** A file at `a/b/c.ern` under the source root declares the namespace `A.B.C`: each directory and the file name is one or more lowercase words joined by `_`, and the namespace capitalizes each word and drops the `_`, `ordered_set.ern` for `OrderedSet`. A directory adds a namespace segment: `shop/order.ern` is `Shop.Order`, a module apart from `shop_order.ern`'s `ShopOrder`.

The source root is `--source-root dir`; without it, the directory `ern build` is given, or for a single file the working directory, and in a package its `src` (§9.6). No segment of a module's namespace, at any depth, may be a namespace the prelude or the standard library has, nor `Ernest`, the toolchain's own: `io.ern`, `fs/entry.ern`, `shop/io.ern`, `ernest.ern` and `ernest/shell.ern` are refused (report §4.2, report §11.1).

The namespace of a library of the toolchain's own, `Json` (report Appendix G), is not taken: a program's module of its name hides the library's, which stands last on the load path (report §4.2). A module that hides one another library uses is refused where the program uses that library, as `ansi.ern` is beside a module that uses `Markdown`, since `Markdown` uses `Ansi`. A node and the shell's `:load` refuse it whether or not the program uses the library. The refusal ends with what to do: `ansi.ern: Ansi hides the library Ansi, which the library Markdown uses; give ansi another name` (report §4.2, report §11.1).

**Declarations use local names.** In `shop/order.ern`, `export fn parse(...)` declares `parse`, which the code outside reaches as `Shop.Order.parse`, and the code inside by its plain name (report §4.2).

**A qualified name resolves from the module's place.** Its first segment is looked up under the module itself, then beside it, then beside each namespace the module stands in, and last at the root; the segments after it descend from there. In `shop/cart.ern`, `Order.parse` is its sibling's `Shop.Order.parse`, `Item.price` is `Shop.Cart.Item.price` where `shop/cart/item.ern` stands, and `Io.println` is the standard library's. Where two namespaces hold the first segment, the nearer wins. The farther is reached only by a name whose first segment is found above it, and one at the root is out of reach from there. With `order.ern`, `shop/order.ern` and `shop/store/order.ern`, `Order.name` in `shop/store/cart.ern` is `Shop.Store.Order.name`, `Shop.Order.name` reaches the second, and the root's `Order` is out of reach.

A name is written in its shortest form: `Shop.Order.parse` in `shop/cart.ern` is an error whose help writes `Order.parse`. A trace and a site print a name whole, from the root (report §4.2); a diagnostic and `ern doc` print a module's own names plain (report §11.4, §11.5).

**`export` marks the boundary.** A declaration with `export` is visible from other modules, and one without is the module's own. There is no `import` and no export list. The constructors of an exported type are exported with it; an abstract type's constructors are visible only in its own module (§7.2). An exported declaration's type, and the fields of an exported type that is not abstract, may name only exported types. A function's mailbox type is exempt, so an exported `main` may receive a private message type (report §4.2).

**A module's own name hides the prelude's.** A module may declare its own `Unknown`, which then means its own throughout the module; `Prelude.Unknown` still names the prelude's (report §4.2).

**Documenting a module.** A `///` block, on lines of its own, documents the declaration on the line after it, and one first in the file, with a blank line after it, documents the module. The text is CommonMark; `ern doc` renders the module as a page, and the shell's `:doc` shows a declaration's part of it, or a module's head, rendered for the terminal. `parse`'s block above says when its `Optional` is never `None`, which its type cannot. What a module's documentation contains is report Appendix E.0's shape rule 6, a section 3 manual page written for the programmer about to use the module, and [`docs/module_doc_template.md`](../docs/module_doc_template.md) shows it on an example module.

**Testing a module.** A test is a top-level `let` of the type `Test.Case(m)`, a name and a function returning `Test.Passed` or `Test.Failed(text)` (report Appendix E.24). `Test.equal(actual, expected)` is the comparison most tests make: `Test.Passed` where the two are equal, and otherwise `Test.Failed("expected 2, got 3")`, each value as `Io.show` writes it. Several values are compared at once as a tuple, `Test.equal(#(add(1, 1), add(0, 3)), #(2, 3))`. A module with two tests and a doc example, `checks.ern` beside `main.ern`:

```ernest
/// The sum of two integers.
///
/// ```ernest
/// Checks.add(1, 2)
/// // => 3
/// ```
export fn add(left : Int, right : Int) : Int =
    left + right

let addsTwo = Test.Case(name = "adds two", run = fn() = Test.equal(add(1, 1), 2))

type Reported = Reported(Int)

let answersBack = Test.Case(name = "a worker answers back", run = fn() = {
    let me = self();
    let _ = spawn(fn() = send(me, Reported(add(1, 1))));
    receive {
        Reported(n) -> Test.equal(n, 2)
    }
})
```

```console
$ ern build --build-root build .
$ ern test build/checks.erc
adds two: passed
a worker answers back: passed
Checks.add example 1: passed
3 cases, 0 failed
```

A test's `run` is `() -> Test.Result receiving m`: it runs in a process whose mailbox type is `m`, as an entry point does (report §8.1), so it may spawn, send, call and receive. `addsTwo` receives nothing and leaves `m` open, and `ern test` runs it with `Never`; `answersBack` receives a `Reported`, so its type is `Test.Case(Reported)`, which the compiler infers and no annotation writes. A test left waiting with nothing to wake it is faulted with `deadlock` while the run goes on (report §11.2).

`ern test` runs every test of the module, one at a time in the order the module declares them, each in a process of its own, and prints each as it ends: passed, failed with its text, faulted with its cause, or killed. Last it prints a line that counts the cases and those that did not pass, and names any fault that counted outside a case, `3 cases, 0 failed, 1 fault outside a case`. It exits with status 1 unless every case passed, the doc examples below among them, and no process faulted during the run.

No option picks one case. A test is a value, so one its module exports runs alone at the shell's prompt once the module is loaded: declared `export let addsTwo`, it is run by `Checks.addsTwo.run()`, which answers `Test.Passed`.

A process a test started, directly or through one it started, is killed as the test's process ends, so a later test never meets it (report §11.2). Its fault does not count, nor does one of a process `Test.faults` started, and its line names the test, `, started by the case "adds two"`; a fault of a service the module's bindings started does (report §11.8).

It then runs the module's doc examples as cases (report §11.2). A doc example is an `ernest` block in a declaration's doc block, the `///` lines above it, and is named by the declaration, `Checks.add example 1`, or one in the module's own doc block by the module, `module Checks example 1`. One whose last line is `// => v`, alone on its line, passes where `Io.show` of its value is `v`; one without the line is reported `compiled` where it compiles. An example that declares a function or a value of its own writes its declarations first and a blank line after them, and what follows is its body.

An exported declaration's example is compiled in a module of its own at the root, as a caller's code is, so it writes the module's names as a caller writes them, as `Checks.add(1, 2)` does above; a private declaration's is compiled inside the module, and writes them bare, `add(1, 2)`, and other modules' from the module's place. An example with `// =>` runs as a test does, at the mailbox type its code fixes, so it may send to `self()` and receive; `Never` where it fixes none (report §11.2).

`Test.faults(run, cause)` tests that a call faults: `Test.Passed` where `run` faults with `cause`, and otherwise `Test.Failed` naming what came instead, `expected the fault division by zero, got a return`. `run` runs in a process of its own, whose fault no job reports, `ern test`, `ern run` or the shell, since the test's answer carries it (report Appendix E.24).

A test that asks a server what it did with a `Down` has nothing to wait on: the `Down` has no order with the test's own request (§5.2), so the server may answer before it has seen the death. `Test.until(fn() = Test.equal(Address.call(server, Count, 1000), Some(1)), 1000)` runs the test again until it passes or the milliseconds end, and answers the last outcome (report Appendix E.24): the test waits for the effect it means, and the milliseconds only bound the wait.

A test of what a function prints captures it: `Test.capture(run)` runs `run` and answers its value with what it and the processes it started wrote, `#(value, Captured(stdout, stderr))`, each as `Bytes`, and none of it reaches the terminal (report Appendix E.24).

Given a directory, `ern test build` runs the tests of every module compiled under it, each module's name on a line before what it writes, and passes over a module that has neither tests nor examples.

### 7.2 Abstract types

An abstract type keeps its representation to its module: every definition in the module may name its constructor, and no other module can. A type's operations are functions of its module, so a stack is a module of its own, `stack.ern`, whose functions other modules call `Stack.push` and `Stack.pop`. Only a member is declared with the type's name before its own, one of the six operators, `+`, `-`, `*`, `/`, `%` and `<>`, `compare` or `negate`, as report §4.8's `fn Distance.+` is (report §3.6, §4.4). Outside its module a value of the type shows as `<abstract>`, in `Io.show` and at the prompt, and has no equality: `==`, `Test.equal` and a `Map`'s key refuse it, and a type that holds it (report §3.10).

```ernest
// stack.ern  (namespace Stack)
export abstract type Stack(a) = Stack(List(a))

export let empty = Stack([])

export fn push(Stack(items), item) =
    Stack(item :: items)

export fn pop(Stack(items)) =
    match items {
        [] -> None
      | item :: rest -> Some(#(item, Stack(rest)))
    }

export fn size(Stack(items)) =
    List.size(items)
```

Inside `stack.ern` the operations are `push` and the rest, and any definition may take a `Stack` apart, a private helper or a test included. Outside, they are `Stack.push` and the rest, the type is `Stack.Stack`, and `Stack.Stack([])` is an error: another module sees the type and the operations, never the constructor.

The representation may change later, a tree for the list, and the modules that use the stack still work, since none of them could name it.

`empty` is a constant (§2.2), a constructor applied to an empty list, so a function run on another node may name it (§8.1).

An abstract type is exported, since one its module keeps would hide from no module:

```ernest-rejected
abstract type Stack(a) = Stack(List(a))
```

```console
$ ern build hidden.ern
hidden.ern:1:1: Stack is an abstract type the module keeps private, which hides its constructors from no module
1 | abstract type Stack(a) = Stack(List(a))
  | ^^^^^^^^
  | = help: export it, or declare it `type`
```

A declaration that ends in `derives equality` gives the type its equality in other modules, `export abstract type Stack(a) = Stack(List(a)) derives equality`, and one that ends in `derives compare` its order and its equality (report §3.5, §4.4). There a failed `Test.equal` of two values says `expected <abstract>, got another value written the same`, so a test there compares through the module's functions. `derives equality` stands on an abstract type alone, and is refused over a field that no other module could compare:

```ernest-rejected
export abstract type Ticket = Ticket(id : Int, note : () -> Int) derives equality
```

```console
$ ern build ticket.ern
ticket.ern:1:55: Ticket cannot derive equality: () -> Int has no equality
1 | export abstract type Ticket = Ticket(id : Int, note : () -> Int) derives equality
  |                                                       ^^^^^^^^^
  | = help: remove `derives equality`; no other module can compare a Ticket
```

A type may take a parameter that none of its fields holds. Such a parameter only tells two types apart:

```ernest
export type Meters

export type Feet

export abstract type Length(unit) = Length(Float)

export fn meters(n : Float) : Length(Meters) =
    Length(n)

export fn feet(n : Float) : Length(Feet) =
    Length(n)

export fn add(Length(a) : Length(unit), Length(b) : Length(unit)) : Length(unit) =
    Length(a + b)
```

`Length.add(Length.meters(1.0), Length.feet(3.0))` is refused, `the types differ at Length.Meters and Length.Feet`. `Meters` and `Feet` are *tags*. Each is declared without `=`, a type with no constructor, of which no program holds a value, as the prelude's `Never` is (§4.1; report §3.5). A tag that a function is given as a value, so that its caller names the type by passing it, has one constructor, `type Meters = Meters`. A `foreign type` (§8.5) is no tag: it says that foreign code makes its values.

A module that writes another module's type at site after site names it once, with an alias: `type alias Distance = Length.Length(Length.Meters)`. A `Distance` goes to `Length.add` as it is, where a wrapper would be taken apart first. An alias is no type, so `type alias Miles = Float` beside `type alias Kilometers = Float` tells nothing apart: that is the tags' job (report §3.12).

A member is no value. It is reached by its operator or by `compare`, and its name stands in its declaration and in a requirement (§7.3): in an expression it is refused, `Rank.compare(a, b)` being written `compare(a, b)`, and where a function is wanted a lambda passes the operation (report §4.5). A member that another module's operator reaches is exported as a function is, `export fn Rank.compare`; without `export` it is its own module's alone (report §4.2).

### 7.3 Code written once over several representations

Code is often written once for a kind of thing that has several representations: a set kept in a hash and a set kept in order, a sum over `Int` and over `Float`. Ernest has three forms for it, each for a need of its own:

| The need | The form |
|---|---|
| A type's own operation, in a function generic in the type | a *requirement*, `needs a.compare` |
| One algorithm over several representations | an *operations record* |
| Values of several representations in one list | a record of closures |

**A requirement.** A function generic in a type may need the type's own operation: its order, to find the largest of a list. It says so after its result type, `needs a.compare`, a *requirement* (report §4.9):

```ernest
// largest.ern  (namespace Largest)
fn largest(first : a, rest : List(a)) : a needs a.compare =
    List.foldLeft(rest, first, fn(best, x) = if x > best then x else best)

fn largestOf(list : List(a)) : Optional(a) needs a.compare =
    match list {
        [] -> None
      | first :: rest -> Some(largest(first, rest))
    }

fn sorted(list : List(a)) : List(a) needs a.compare =
    List.sort(list)

export fn main() : Unit = {
    Io.println(Int.toString(largest(3, [8, 5])));
    Io.println(largest("pear", ["fig", "apple"]));
    Io.println(Io.show(largestOf([1.5, 0.5])));
    Io.println(Io.show(sorted([3, 1, 2])))
}
```

```console
$ ern build largest.ern
$ ern run largest.erc
8
pear
Some(1.5)
[1, 2, 3]
```

In the body, an operator resolves to the member of whatever type `a` stands for, as it would on a known type: `x > best` in `largest` is `a.compare`, and `compare(x, best)` would answer its `Ordering`. The member's name, `a.compare`, stands in the requirement alone (§7.2). `List.sort` declares `needs a.compare` too, and the call in `sorted` writes nothing for it: `sorted`'s own requirement supplies it.

A call writes nothing for the requirement. `largest(3, [8, 5])` is `largest` with `Int.compare`, which the compiler supplies, since the element type is known there, and the next call is supplied `String.compare`. Where the element type is itself a type variable, the calling function declares the requirement too, as `largestOf` does for `largest`, and the member it was given goes along. Without the requirement the call is refused, naming what to add:

```ernest-rejected
fn largest(first : a, rest : List(a)) : a needs a.compare =
    List.foldLeft(rest, first, fn(best, x) = if x > best then x else best)

fn largestOf(list : List(a)) : Optional(a) =
    match list {
        [] -> None
      | first :: rest -> Some(largest(first, rest))
    }
```

```console
$ ern build generic.ern
generic.ern:7:31: largest needs a.compare, which largestOf does not declare
6 |         [] -> None
7 |       | first :: rest -> Some(largest(first, rest))
  |                               ^^^^^^^
  | = help: add `needs a.compare` to largestOf's signature
```

A requirement is always written: the compiler infers none, and a body that uses `>` on an `a` without it is refused the same way. Equality is no requirement but the runtime's own on every type that has it (§2.5), so it is inferred and marked, `fn same(a, b) = a == b` being `(a=, a=) -> Bool` (§2.5).

A requirement names `compare`, `negate`, one of the six operators of §7.2, or `show`, and nothing else. Several are separated by commas, `needs a.+, a.compare`. A sum is written once for `Int`, for `Float`, and for any type that declares a `+`:

```ernest
// members.ern  (namespace Members)
type Date = Date(year : Int, month : Int, day : Int) derives compare

fn sum(first : a, rest : List(a)) : a needs a.+ =
    List.foldLeft(rest, first, fn(total, x) = total + x)

fn shown(list : List(a)) : Unit needs a.show =
    List.forEach(list, fn(x) = Io.println(Io.show(x)))

export fn main() : Unit = {
    Io.println(Int.toString(sum(1, [2, 3])));
    Io.println(Float.toString(sum(0.5, [1.5])));
    let dates = [Date(year = 2026, month = 10, day = 2), Date(year = 2025, month = 1, day = 1)];
    shown(List.sort(dates))
}
```

```console
$ ern build members.ern
$ ern run members.erc
6
2.0
Members.Date(year = 2025, month = 1, day = 1)
Members.Date(year = 2026, month = 10, day = 2)
```

`Date` gets its order from its declaration. `derives compare` gives the type the member `compare`, which orders two values by constructor in declaration order and then by field from left to right, each by its type's `compare`, so the dates print by year, then month, then day. A field whose type has no `compare`, a `Set`, is refused at the declaration (report §3.5).

`shown` declares `needs a.show`. `show` is no member a type declares: every type can be shown. `Io.show` writes a value by its type, which a function generic in `a` does not know, so the function declares `needs a.show`, and each call supplies it for its type. The type tells what the value does not carry: which of `String` and `Bytes`, or of `Char` and `Int`, a host value is, since each pair is one host value, `"hi"` and `<<104, 105>>` as `'a'` and `97` (report §12.2). `Io.show`'s own type says so, `(a) -> String needs a.show`, and under the requirement it writes `a` and any type built from it, `List(a)` as well (report §9.4, Appendix E.1).

**A module built on a requirement.** The standard library's `OrderedSet` keeps a set's elements in the order of their type's `compare`, and each of its functions that needs the order declares `needs a.compare`. A program uses it without naming an order:

```ernest
// sets.ern  (namespace Sets)
fn unique(list : List(a)) : List(a) needs a.compare =
    OrderedSet.toList(OrderedSet.fromList(list))

export fn main() : Unit = {
    let small = OrderedSet.fromList([3, 1, 3]);
    let both = OrderedSet.union(small, OrderedSet.fromList([2]));
    Io.println(Io.show(OrderedSet.toList(both)));
    Io.println(Io.show(OrderedSet.minimum(both)));
    Io.println(Bool.toString(both == OrderedSet.fromList([2, 3, 1])));
    let doubled = OrderedSet.map(both, fn(n) = n * 2);
    Io.println(Bool.toString(OrderedSet.contains(doubled, 6)));
    Io.println(Io.show(unique(["b", "a", "b"])));
    let ages = OrderedMap.fromList([#("bo", 42), #("al", 7)]);
    Io.println(Io.show(OrderedMap.keys(ages)))
}
```

```console
$ ern build sets.ern
$ ern run sets.erc
[1, 2, 3]
Some(1)
true
true
["a", "b"]
["al", "bo"]
```

`OrderedSet.fromList([3, 1, 3])` is `fromList` with `Int.compare`, and `unique`, generic in its element, declares the requirement and passes it on. `map` needs its result's order, `b.compare`, since the set it makes is in the results' order; `size`, `toList`, `filter` and the rest need none.

The set is a sorted list and nothing else, so it is data: two sets built in different orders are `==`, a set keys a `Map`, and a set is sent to another node. `put`, `contains` and `remove` are linear in the set's size, as a sorted list is, and `fromList` is a sort (report Appendix E.25). `OrderedMap` is written the same way over its keys, filled and read as a `Map` is (report Appendix E.26).

An order belongs to a type, since a type has one `compare`. A second order on `Int` is a second type with a `compare` of its own, and two sets in two orders are of two types, which cannot meet:

```ernest-rejected
type Descending = Descending(Int)

fn Descending.compare(Descending(left), Descending(right)) : Ordering =
    compare(right, left)

export fn main() : Unit = {
    let up = OrderedSet.fromList([1]);
    let down = OrderedSet.fromList([Descending(1)]);
    Io.println(Int.toString(OrderedSet.size(OrderedSet.union(up, down))))
}
```

```console
$ ern build mixed.ern
mixed.ern:9:66: the argument does not fit OrderedSet.union: expected OrderedSet.Set(Int), found OrderedSet.Set(Descending)
8 |     let down = OrderedSet.fromList([Descending(1)]);
9 |     Io.println(Int.toString(OrderedSet.size(OrderedSet.union(up, down))))
  |                                             ---------------- OrderedSet.union : (OrderedSet.Set(a), OrderedSet.Set(a)) -> OrderedSet.Set(a) needs a.compare
  |                                                                  ^^^^
  | = help: the types differ at Int and Descending
```

**An operations record.** A requirement names a type's members and nothing else. `fromList` and `intersection` are a module's functions, not members, so an algorithm written once over two representations of a set takes them another way: as a record, which the program declares.

```ernest
// common.ern  (namespace Common)
type Operations(s, a) =
    Operations(fromList : (List(a)) -> s, intersection : (s, s) -> s, toList : (s) -> List(a))

let hashed : Operations(Set(Int), Int) = Operations(..Set)

let ordered : Operations(OrderedSet.Set(Int), Int) = Operations(..OrderedSet)

fn common(list : List(a), other : List(a), operations : Operations(s, a)) : List(a) =
    operations.toList(operations.intersection(operations.fromList(list),
                                              operations.fromList(other)))

export fn main() : Unit = {
    Io.println(Io.show(common([4, 2, 3], [3, 4, 5], ordered)));
    Io.println(Int.toString(List.size(common([4, 2, 3], [3, 4, 5], hashed))))
}
```

```console
$ ern build common.ern
$ ern run common.erc
[3, 4]
2
```

`Operations` is an *operations record*: the record of the operations `common` uses, each field's type over the record's parameters, `s` the representation and `a` the element. The parameter `s` keeps one call to one representation. `intersection : (s, s) -> s` takes two sets of it and gives a third, so `common` can pass what `fromList` made to `intersection` and its result to `toList`, and cannot mix a hashed set with an ordered one.

`Operations(..Set)` fills the record from the namespace `Set`: each field not given beside the namespace is the declaration of its name there, at the field's type. `Operations(..OrderedSet)` fills it from `OrderedSet`, where `fromList`'s requirement is met with `Int.compare`, since the record's type fixes `a`. A field the namespace lacks, or one of another type, is refused where the record is built (report §5.6).

`common` is an ordinary function over the record, and `operations.fromList` a field read, which the parameter's annotation makes possible (§3.3). It is written once and called with either record, so the caller chooses the representation at each call. The standard library declares no such record: a program declares the one it needs, three fields here, and reaches what a representation has beyond it, `OrderedSet.minimum`, through its module.

**A record of closures.** An operations record keeps the representations apart: a list of sets is a list of one representation. Where values of different representations are to meet in one list or one message, a record of a second kind hides the representation. Its fields are functions that close over the value:

```ernest
// shapes.ern  (namespace Shapes)
type Shape = Shape(name : String, area : () -> Float)

fn circle(radius : Float) : Shape =
    Shape(name = "circle", area = fn() = Float.pi * radius * radius)

fn square(side : Float) : Shape =
    Shape(name = "square", area = fn() = side * side)

export fn main() : Unit =
    List.forEach([circle(1.0), square(2.0)], fn(shape) = {
        let area = shape.area();
        Io.println("\{shape.name}: \{area}")
    })
```

```console
$ ern build shapes.ern
$ ern run shapes.erc
circle: 3.141592653589793
square: 4.0
```

A circle and a square are both a `Shape`, since the radius and the side are not in the type: each is captured by the function in its record. The list holds both, and `shape.area()` runs the function the value carries.

The same form serves the two sets, where an operation answers another such record: `put` closes over one set and answers a `Bag` over the next.

```ernest
// bag.ern  (namespace Bag)
/// A set of either representation, which carries its operations and shows
/// no representation, so that a list may hold both.
type Bag(a) = Bag(contains : (a) -> Bool, put : (a) -> Bag(a), toList : () -> List(a))

fn ordered(set : OrderedSet.Set(a)) : Bag(a) needs a.compare =
    Bag(contains = fn(x) = OrderedSet.contains(set, x),
        put = fn(x) = ordered(OrderedSet.put(set, x)),
        toList = fn() = OrderedSet.toList(set))

fn hashed(set : Set(a)) : Bag(a) =
    Bag(contains = fn(x) = Set.contains(set, x),
        put = fn(x) = hashed(Set.put(set, x)),
        toList = fn() = Set.toList(set))

export fn main() : Unit =
    List.forEach([ordered(OrderedSet.empty), hashed(Set.empty)], fn(bag) = {
        let filled = List.foldLeft([2, 1, 2], bag, fn(acc, x) = acc.put(x));
        Io.println(Io.show(#(List.size(filled.toList()), filled.contains(1))))
    })
```

```console
$ ern build bag.ern
$ ern run bag.erc
#(2, true)
#(2, true)
```

`ordered` declares the requirement, and the lambdas it makes close over the member it was given with the set.

A record of closures gives up what an operations record keeps:

- The representation is hidden, so nothing can take two bags apart to unite them. An operation over two of them needs a design of its own, as one that goes through `toList`.
- The value holds functions, so it has no `==` (§2.5) and does not go to another node (§8.3).

Reach for an operations record where code written once must keep the representation's type, and for a record of closures where values of different representations meet.

A service with state needs none of the three: two processes of different representations take one message type, and the caller holds an `Address(M)` (§4).

### 7.4 Exercise

**(a)** Can a private helper in `stack.ern` match `Stack(items)`? And which may `main.ern` write: `Stack.Stack([1])`, or `Stack.push(Stack.empty, 1)`?

**(b)** §7.3 has two records of sets, `hashed` and `ordered` in `common.ern`, and two bags, `hashed(Set.empty)` and `ordered(OrderedSet.empty)` in `bag.ern`. Which pair can stand in one list, and why?

**(c)** With `sorted` of §7.3, write `firstTwo`, which answers the two smallest elements of a list. What does its signature declare, and what does the call `firstTwo([3, 1, 2])` write for the order?

## 8. Cross boundaries

A program reaches outside its node's Ernest code to peers over the network, to foreign code on the same node, by bytes over TCP to any host (§8.7, §8.8), and to a program of the host's (§8.9).

Two nodes connect when the first operation needs it, over TLS, each accepting the other by its listed key alone, and only where both stand on one *floor*, one minor release of `ern`, any patch, on one major release of OTP, the Erlang release Ernest runs on; their builds may differ (§8.2). What a node says on its standard error is report §12.5's, and `ern reload` and `ern stop` are §9.2's; this chapter teaches what a program writes.

Every example here runs under `ern run` without `--config-dir` too: a program with no configuration has no peers, and `Peer.find`, `Peer.spawn` and `Peer.computeAnywhere` answer `Left(Io.NotListed)`.

### 8.1 Work on a peer

Work runs on a peer by the peer's name. `Peer.compute(name, f, ms)` runs `f` in a process started on the peer named `name`, and answers its value within `ms` milliseconds, or an `Io.Error` that says why not; the program names the peer, and the runtime chooses no node for it (report §6.7, §8.7, Appendix E.27):

```ernest
// square.ern
fn heavy(a : Int, b : Int) : Int =
    a * a + b * b

export fn main() : Unit =
    match Peer.compute("foo", fn() = heavy(3, 4), 5000) {
        Right(value) -> Io.println("foo computed \{value}")
      | Left(error) -> Io.println("no foo: " <> Io.errorText(error))
    }
```

```console
$ ern run square.erc
no foo: not listed
```

With a peer named `foo` in `ernest.conf`, it prints `foo computed 25`. Two nodes on one machine run here from one directory, a new one with `square.ern` built in it, since a node started with `--config-dir` reads every compiled file under its program's root and refuses to start where §7.1's `build/` lies beneath that root (report §11.2): `square.erc` on the node `a`, and `foo` a *bare node*, started from its configuration directory with no program, which holds nothing of `square`'s and is sent `heavy` by the compute (report §8.7). Both stand on one floor (§8).

Every running program is a *node*, and one started with `--config-dir` has *peers*, the nodes its `ernest.conf` lists (report §8.3). `ern config` makes the directory once: `ernest.conf` with the `listen` address `--listen` gives, no peer and no service yet, and the private key and a certificate beside it. A peer has a name, which the program uses, a public key and a network address, and `ern config --peer-dir` adds a peer of the same machine, reading all three from the peer's directory.

A node started with `--config-dir` reads every module of its load path at its start, the program's root and every directory beneath it among them, and refuses to start where an `.erc` there holds a module of another namespace than its path gives, one built from another source root (the deployment guide's §1.3). What a peer must hold itself is the host's part, the Erlang modules a foreign declaration calls; Ernest definitions are sent to it (report §8.7). Each node has a configuration directory of its own, and each lists the other:

```console
$ ern config --config-dir a
created a
-----BEGIN PUBLIC KEY-----
MCowBQYDK2VwAyEAxPrYwmRdoys5yu9UJVah/ssQO8AeM8Sz8XSW+1BQOVg=
-----END PUBLIC KEY-----
$ ern config --config-dir foo --listen 127.0.0.1:8655
created foo
-----BEGIN PUBLIC KEY-----
MCowBQYDK2VwAyEAbcsDUdMBCWTaHU5iYs2EHT4fDQzaUBer/dL+n5DPJrk=
-----END PUBLIC KEY-----
$ ern config --config-dir a --peer-dir foo
$ ern config --config-dir foo --peer-dir a
```

`a` only dials, made without `--listen`, and `foo` listens on the port `--listen` gives it, which the operator who knows the machine chooses. `--peer-dir` reads the peer's directory: the peer's name is the directory's, its key is its certificate's, and its address is its `listen`, with `127.0.0.1` for `0.0.0.0`, since the peer is on this machine (report §11.3). `a/ernest.conf` then reads:

```json
{
  "peers": [
    {
      "name": "foo",
      "network-address": "127.0.0.1:8655",
      "public-key": "-----BEGIN PUBLIC KEY-----\nMCowBQYDK2VwAyEAbcsDUdMBCWTaHU5iYs2EHT4fDQzaUBer/dL+n5DPJrk=\n-----END PUBLIC KEY-----\n"
    }
  ],
  "services": {}
}
```

`foo/ernest.conf` lists `a` by its key and with no address, since `a` listens nowhere: `a` dials `foo` when an operation first needs it, opens the connection to it, as the report's word is (Appendix F), and `foo` answers over that connection.

What `--peer-dir` does not write is written by hand: a peer on another machine, its key the one `ern config` printed there, as one JSON string with its line breaks `\n`, and `services`. Under `services`, each service's name lists the peers that may offer it, in the order a *find* asks them (report §8.7, Appendix C). A peer offers a service by holding a process under its name for peers to find, and a find is the lookup of a service by its name (§8.2). One key listed under two names is refused, `two peers have one public-key, and two nodes with one key are one node`.

Start `foo` first, in a terminal of its own, with `ern run --config-dir foo`. A node says where it listens as it begins to, `listening on 127.0.0.1:8655`, and a compute that reaches `foo` before it listens answers `Left(Io.Unreachable)`. Each terminal shows its own node's lines: `foo`'s says `the peer a connected` as `a` dials it, and `the peer a ended` when `a`'s run ends. Then, in another:

```console
$ ern run --config-dir a square.erc
the peer foo connected
foo computed 25
$ ern stop --config-dir foo
```

The compute takes with it the values the lambda captured, and nothing more. The peer is sent `heavy`, with every definition it reaches, before the process starts, and holds each by its *hash*, the digest of its definition by which nodes know code (report §8.7, *The exchange*, by which a spawn or a compute carries to a peer the definitions it lacks; the deployment guide's §4.1).

On the peer the function has the peer's system processes, so an `Io.println` in it prints there, and a top-level binding it names is the peer's, so a service binding names the peer's service. Its value crosses back at the type the compiler found where `compute` is written, which is known whole there and is bound to no node (§8.3).

The compiler must see what the function captures, so the function a compute or a spawn on a peer runs is written where it can see it: a declaration's name, or, in the same definition, a lambda written at the compute or bound by a `let`, a local `fn`, or `restarting` applied to one of these. A function that came as a value, a parameter or a message, is refused (report §3.11).

The function runs on the peer once the peer holds it and what it reaches, which cross where the peer lacks them, and only where every top-level binding the function reaches has its value on the peer and every module a foreign declaration it reaches calls is there; otherwise the compute answers `Left(Io.NotLoaded(text))`, and the peer says on its standard error what it lacked, `text` its words for it. A binding the function does not reach keeps it from no peer, whatever its module holds (report §8.7, Appendix E.27).

So a value a spawned function needs from where it was written is a parameter, a local it captures, or a constant: a binding whose initializer is a constant, `let limit = 10` or `let empty = Stack([])`, has its value wherever its code is (§2.2), and any other binding is the node's own. The standard library's bindings, `Map.empty` among them, have their values on every node, since every node holds the library from its start; a program's own binding of it, `let index = Map.empty`, is the node's own, so a function spawned on a bare node names `Map.empty` itself. A value that is computed, `1024 * 1024`, is written as a function, `fn limit() = 1024 * 1024`, in a module meant for such work, and a `let` typed at the shell's prompt is the session's node's own too (§9.3).

A fault in `heavy` is the caller's, as if `heavy(3, 4)` had faulted here: the caller faults with its cause, unchanged, and this node reports the fault once, its line naming the peer after the cause, `, on the peer foo`, and beneath it the trace that crossed with it, followed by the caller's frame where the compute is written; the peer writes nothing of it (report §8.7, report §11.2). A lambda's frame is named by the declaration it is written in (§6.3), so a lambda written on the compute's line that faults there gives a frame on the peer that reads as the caller's here, and the two are one line (report Appendix E.21).

Where the process ends on the peer before it answers, killed or with the peer's program, the compute returns `Left(Io.Other(text))`, `text` the process's reason; where the caller stops waiting, its time run out or its process ended, the process is killed there.

**A result that comes later.** A program that is not to wait for the value spawns a process that computes it and sends it back, one message later:

```ernest
// later.ern
type Msg = Computed(Int)

fn heavy(n : Int) : Int =
    n * n

export fn main() : Unit receiving Msg = {
    let me = self();
    let _ = spawn(fn() = send(me, Computed(heavy(5))));
    Io.println("asked");
    receive {
        Computed(value) -> Io.println("computed \{value}")
    }
}
```

```console
$ ern run later.erc
asked
computed 25
```

On a peer the process is spawned there by `Peer.spawn(name, f, ms)`, which answers the new process's address within `ms` milliseconds, or the failure, and the result comes back as the same message:

```ernest
// sent.ern
type Msg = Computed(Int)

fn heavy(n : Int) : Int =
    n * n

export fn main() : Unit receiving Msg = {
    let me = self();
    match Peer.spawn("foo", fn() = send(me, Computed(heavy(5))), 5000) {
        Right(_) ->
            receive {
                Computed(value) -> Io.println("foo computed \{value}")
            }
      | Left(error) ->
            Io.println("no foo: " <> Io.errorText(error))
    }
}
```

```console
$ ern run sent.erc
no foo: not listed
```

What the function captures, and where it runs, is as for a compute: `me` crosses, and still names this process. A process spawned so that it never receives needs no annotation: nothing fixes its mailbox type, which is then `Never` (§4.1).

A fault in it is the process's, not the caller's, so a caller that must know spawns with `Peer.spawnMonitored` and receives a `Down` (§5.2). One spawned `restarting` is watched through its restarts with `monitorRestarts`, as §6.5's holder is (§8.2). Its `site` is empty for a process of another node; that node's standard error reports the fault with the site (report §6.9).

**Which peer.** `Peer.computeAnywhere(f, ms)` names no peer: the node picks one, and runs `f` there as `Peer.compute` runs it on the peer named (report §8.7, Appendix E.27):

```ernest
// placed.ern
export fn computed(n : Int) : Either(Io.Error, Int) =
    match Peer.computeAnywhere(fn() = heavy(n), 5000) {
        Left(Io.Unreachable) or Left(Io.NotListed) -> Right(heavy(n))
      | result -> result
    }

fn heavy(n : Int) : Int =
    n * n
```

The node picks by what its peers tell it. A node that lists peers tells each one it is connected to how busy it is, every `utilization-interval` milliseconds its `ernest.conf` names, 5000 where it names none, and each such message is a *telling*. An attached shell's own node tells none (report §11.2, *The attached shell*). On the scale a telling carries, lower is less busy. The number is the processes running or ready to run over the host's schedulers, its threads that run processes, so 1.0 is every scheduler busy (the deployment guide's §3.2). `Peer.computeAnywhere` draws two of the peers it has heard from, at random, and takes the less busy. How the node measures it, how old a telling may be used and what a peer's loss does are the report's (report §12.8, Appendix E.27).

Where no peer has told a utilization the node may use, the compute answers `Left(Io.Unreachable)`, and where the node lists no peer, as a node started without `--config-dir` lists none, `Left(Io.NotListed)`; at both, `placed.ern` runs the work here, `heavy(n)`: a node has no name for itself, and `compute` takes none.

`Peer.utilization(name, ms)` asks one peer how busy it is now, where the node's table holds what each said last. A telling opens no connection, so a node holds the utilization of a peer only once an operation has connected the two: a program that picks from its start first asks each peer so, over `Peer.peers()`, the names its configuration lists (report Appendix E.27).

A rule of the program's own is a function over `Peer.utilizations()`, the utilizations the node holds, each peer's name, its utilization and the milliseconds since it came, in the configuration's order, a peer not heard from left out. The least busy of them all:

```ernest
// least.ern
export fn computed(n : Int) : Either(Io.Error, Int) =
    match List.minimumBy(Peer.utilizations(), fn(#(_, utilization, _)) = utilization) {
        Some(#(name, _, _)) -> Peer.compute(name, fn() = heavy(n), 5000)
      | None -> Right(heavy(n))
    }

fn heavy(n : Int) : Int =
    n * n
```

The rule takes the utilizations as the node holds them, one older than the pick would use among them, and names the same peer for every compute between two tellings, so a burst sent within one interval lands whole on the first peer the minimum finds. `Peer.computeAnywhere` draws two peers at random for each compute, and so spreads a burst among three peers or more; with two peers the draw takes both each time, and a burst within one telling goes to the one less busy at it (report Appendix E.27). A rule that spreads a burst draws, as the pick does, or filters by the age the list gives.

Another rule is another function beside it; none is a line of `ernest.conf`. A process is placed where it is to live, by a deployment's decision, so `Peer.spawn` always names its peer.

A program that knows how busy it is better than its node's measure does, by a queue's depth or work it has promised, says so with `Peer.setUtilization`, a number at or above 0.0 on the same scale: from then on its node tells its peers that number, and answers it to a `Peer.utilization`, until the program sets it again or its run ends. A number below 0.0 faults the caller (report Appendix E.27).

**Many at once.** A compute is a call, and its caller waits for it. Work spread over the peers at once is `Process.runEach` with a compute as the work: a process for each piece, all at once, each outcome at its piece's place in the list, a fault among them as a `Left` (§5.6). `Placed.computed` is the work, so a piece that finds no peer runs here:

```ernest
// spread.ern
export fn main() : Unit =
    Io.println(Io.show(Process.runEach([3, 1, 2], Placed.computed)))
```

```console
$ ern run spread.erc
[Right(Right(9)), Right(Right(1)), Right(Right(4))]
```

The outer `Right` says the piece's process returned, and the inner one is the compute's answer. A piece whose compute faulted stands as `Left(Fault(cause))`, and `ern run` reports the fault, as it reports every fault (§6.3).

### 8.2 Services across nodes

The first parts of this section offer a counter as a service on one node and find it from another. *The program's end* grows the program so that its count outlives a stop, and *A service that comes back* is how a client reaches a service that was stopped and started again. The parts from *A loss* on say what a node does when a peer stands still or is lost, in what order messages arrive, and what a find meets across two builds, and can be read when a program needs them.

On one node a service is a top-level binding that holds an address (§6.5). A binding names an address on its own node alone, so a service that peers reach is offered as a `Peer.Service`, a name and a message type, which `counter.ern` declares beside the type for the store and the desk to share:

```ernest
// counter.ern
export type Msg = Add(Int) | Get(Reply(Int))

export let service : Peer.Service(Msg) = Peer.service("counter")
```

The store offers its own process as the service, and the desk finds it and calls it:

```ernest
// store.ern
export fn main() : Unit receiving Counter.Msg =
    match Peer.offer(Counter.service, self()) {
        Right(Unit) -> {
            Io.println("offered");
            count(0)
        }
      | Left(holder) ->
            Io.println("the service is held by " <> Io.show(holder))
    }

fn count(total : Int) : Unit receiving Counter.Msg =
    receive {
        Counter.Add(amount) ->
            count(total + amount)
      | Counter.Get(reply) -> {
            answer(reply, total);
            count(total)
        }
    }
```

```ernest
// desk.ern
export fn main() : Unit =
    match Peer.find(Counter.service, 5000) {
        Right(counter) -> {
            send(counter, Counter.Add(5));
            match Address.call(counter, Counter.Get, 1000) {
                Some(total) -> Io.println("the counter is at \{total}")
              | None -> Io.println("no answer")
            }
        }
      | Left(error) ->
            Io.println("no store: " <> Io.errorText(error))
    }
```

The three files stand in a new directory, and `ern build .` builds them there, since a program of several modules builds its directory (§7.1). Run without `--config-dir`, the desk has no peers:

```console
$ ern run desk.erc
no store: not listed
```

Run so, the store prints `offered` and faults with `deadlock`, since no node can reach it (§5.4).

On two nodes the desk finds the store. The store's configuration directory is made with `ern config --config-dir store --listen 127.0.0.1:8655`, and the desk's with `ern config --config-dir desk`, with no `--listen`, since it only dials. `ern config --config-dir desk --peer-dir store` lists the store in the desk's, and `ern config --config-dir store --peer-dir desk` the desk in the store's. `"services": {"counter": ["store"]}` is written by hand into `desk/ernest.conf`, in place of its `"services": {}`. The store runs in a terminal of its own:

```console
$ ern run --config-dir store store.erc
listening on 127.0.0.1:8655
offered
the peer desk connected
the peer desk ended
```

The desk runs in another, as the node `desk`, and `ern stop` ends the store:

```console
$ ern run --config-dir desk desk.erc
the peer store connected
the counter is at 5
$ ern stop --config-dir store
```

`Peer.offer(service, address)` lets the store's peers find the address as the service for as long as its process lives. A service has one holder on a node: the offer answers `Right(Unit)` where it took the service, and `Left(holder)`, that process, where a living process holds it already. In the first store no process can hold it, since nothing else offers it; the counter of *The program's end* meets one after a `:reload`.

`Peer.find(service, ms)` asks the peers the desk's `ernest.conf` lists under `"counter"`, in that order, and answers the first address offered under the name at the service's message type; a peer out of reach, offering nothing, or offering the name at another type is passed over, and where none offers it the find answers the last failure met, or `Left(Io.Timeout)`. Where a service lives is the configuration's, and no find names a node.

The address found is used as any other: `send`, `Address.call`, `monitor` and `kill` reach the store's process as they reach one here, nothing checks a message on arrival, since the find compared the service's type, and the address is as good on a third node it is sent to (report §8.4, §8.7).

**The program's end.** The first store's count ends with it at a stop: started again, it counts from 0. The grown store changes three things. Its counter is a process of its own, which a service binding holds (§6.5), so that a `:reload` at the shell's prompt starts the new version's counter beside the old (§9.3). The counter's mailbox type holds the end's message and a holder's `Down` beside the requests, so it offers an adapted address. Told of the end, the counter keeps its count in a file, which it reads at its next start:

```ernest
// store.ern
type Msg = Request(Counter.Msg) | Terminating(Reply(Unit)) | HolderEnded(Down)

type Ended = Ended(Down)

let counter : Address(Msg) = spawn(fn() = {
    Os.subscribeTermination(Terminating);
    serve()
})

fn serve() : Unit receiving Msg =
    match Peer.offer(Counter.service, adapted(self(), Request)) {
        Right(Unit) -> {
            Io.println("offered");
            count(kept())
        }
      | Left(holder) -> {
            monitor(holder, HolderEnded);
            receive {
                HolderEnded(_) -> serve()
              | Terminating(reply) -> answer(reply, Unit)
            }
        }
    }

fn count(total : Int) : Unit receiving Msg =
    receive {
        Request(Counter.Add(amount)) ->
            count(total + amount)
      | Request(Counter.Get(reply)) -> {
            answer(reply, total);
            count(total)
        }
      | Terminating(reply) -> {
            match keep(total) {
                Right(_) -> Unit
              | Left(error) -> Io.log("the count was not kept: " <> Io.errorText(error))
            };
            answer(reply, Unit)
        }
    }

fn kept() : Int =
    match Fs.read(Path("count"), 1000) {
        Right(bytes) ->
            match Optional.andThen(String.fromUtf8(bytes), String.toInt) {
                Some(total) -> total
              | None -> fault("the file count holds no number")
            }
      | Left(Io.NotFound) ->
            0
      | Left(error) ->
            fault("the file count cannot be read: " <> Io.errorText(error))
    }

fn keep(total : Int) : Either(Io.Error, Unit) = {
    let _ <- Fs.write(Path("count.new"), String.toUtf8(Int.toString(total)), 1000);
    Fs.rename(Path("count.new"), Path("count"), 1000)
}

export fn main() : Unit receiving Ended = {
    monitor(Process.fromAddress(counter), Ended);
    receive {
        Ended(_) -> Unit
    }
}
```

`store.ern` is replaced by the grown one and built again. The store runs, the desk runs, the store is stopped from the desk's terminal and started again in its own, and the desk runs again; the file `count` appears in the directory the store runs from. The desk's terminal shows the count kept:

```console
$ ern run --config-dir desk desk.erc
the peer store connected
the counter is at 5
$ ern stop --config-dir store
$ ern run --config-dir desk desk.erc
the peer store connected
the counter is at 10
$ ern stop --config-dir store
```

The store's terminal shows its two runs, the counter offering before the node listens, since a node listens only once the bindings have their values (report §8.7):

```console
$ ern run --config-dir store store.erc
offered
listening on 127.0.0.1:8655
the peer desk connected
the peer desk ended
the end waits for 1 subscriber: Store.counter:6
the subscriber Store.counter:6 answered
$ ern run --config-dir store store.erc
offered
listening on 127.0.0.1:8655
the peer desk connected
the peer desk ended
the end waits for 1 subscriber: Store.counter:6
the subscriber Store.counter:6 answered
```

`adapted(self(), Request)` is an address of `Counter.Msg` whose messages arrive in the counter's mailbox wrapped in `Request` (§5.5), so a peer sees the protocol alone.

`ern stop` is termination, as a service manager's stop is ([*Running Ernest*, section 1.5](deployment.md#15-under-a-service-manager)), and the counter is told of it: `Os.subscribeTermination(Terminating)` subscribes the calling process, and at the end the runtime puts `Terminating(reply)` in its mailbox, waits until the reply is answered, and only then ends the program. Every end tells the subscribers, a return of `main`, an `Os.exit` and a termination alike, except the caller of the `Os.exit` that began it, which is neither told nor waited for (report §8.6).

While the end waits every process runs on, and a peer still finds and calls the store. The runtime sets no time on the wait: a second `ern stop`, and the interrupt, end the program at once. `ern stop` itself returns once the node has ended, so a script that restarts a node writes `ern stop --config-dir store && ern run --config-dir store store.erc`.

The runtime says on standard error whom the end waits for, each subscriber by its spawn site, and each as it answers, as the store's console shows, for a program run with `--config-dir` and without alike; where a second termination cuts the wait short, a second `ern stop` for a node, it names the subscribers whose answers it had not taken (report §8.6, report §11.2, Appendix E.23).

At the end the counter writes its total to `count.new` beside the kept file, renames it over `count`, answers, and ends; a rename replaces a file whole, so a reader of `count` sees the old count or the new, whole, and never a part (report Appendix E.17). Where it cannot keep the count it says so with `Io.log`, which writes a line to standard error as `Io.printlnError` does, the time first where the job's lines carry one (report Appendix E.1).

Neither the write nor the rename waits for the disk, and a power loss may undo either. A count that must survive one is synced: written beside its place, `Fs.sync` of the file, `Fs.rename` over the old, and `Fs.sync` of the directory, `Fs.sync(Path("."), 1000)`, each sync answering once the host has written what it names to the disk (report Appendix E.17).

What the program keeps is its own: the runtime holds no state and reads none back, a state of more parts is written in the form the program chooses, `Json` (report Appendix G.6) among them, and where a new build changes the shape, the program's own code reads the old one.

No file `count` is the first start, and 0, and a file that holds no number was written by nothing of the store's, so the counter faults with its cause rather than begin at 0 unsaid.

After a `:reload` the new version's counter finds the service held by the old one, `Left(holder)`: it monitors the holder, waits for its end with its requests left in its mailbox, and offers again; it reads what was kept only once it holds the service, so it reads what the holder wrote last.

The store's `main` offers nothing and subscribes to nothing: it waits for its counter's end, so a fault that ends the counter ends the store too. A program that is to keep running waits so for what it serves, or, where it waits on nothing else, for the end's own message; a `Clock.sleep` would end it on time, not on purpose.

**A service that comes back.** When the store is stopped and started again the address the desk found is dead: it died with its process, and an address names one start of its node, so no address of the store's survives a new start (report §8.7).

A client that is to go on calling the counter finds it again, or holds a *proxy* for the service from the library `Proxy` (report Appendix G.7), as `board.ern` does:

```ernest
// board.ern
export fn main() : Unit = {
    let counter = Proxy.start(Counter.service, 5000);
    send(counter, Counter.Add(5));
    match Address.call(counter, Counter.Get, 1000) {
        Some(total) -> Io.println("the counter is at \{total}")
      | None -> Io.println("no answer")
    }
}
```

The board is built beside the desk and runs as the node `desk`, `ern run --config-dir desk board.erc`. `Proxy` is on the load path as every library of the toolchain's is (§9.1), and a node reads its load path at its start (§8.1), so the board holds the library with no flag.

`Proxy.start(Counter.service, 5000)` answers the proxy's address, an `Address(Counter.Msg)`, `5000` the milliseconds each of its finds may take. Behind it the proxy's process finds the service and forwards each message to the service found. When that service ends or its node is lost, the proxy finds it again at the next message, on whichever listed peer offers it, one find under way at a time. The proxy's process ends with the one that called `start`; at the shell's prompt that is the input's process, which lives while a name it bound is in scope (report §11.2).

A find that answers `Io.OtherType`, the service offered at another type (*Two builds*, below), faults the process, and the fault's line names the service: that is what the board of an older build sees against a store whose protocol changed.

A message sent through the proxy while the service is away, where the proxy's find fails, goes to the last address the proxy held: it is lost there as a message to an ended process is, or reaches the service where its node is back in reach (report Appendix G.7); so a call through the proxy's address answers `None` at its own time, which says nothing of whether the request ran (report §8.7), and a client asks again with a request that is harmless run twice.

The proxy is one process more on the message's way, so a message through it may pass one sent to the service directly; a program that is to monitor the service holds the address `Peer.find` gives.

A `restarting` loop keeps its address and its offer through its restarts (report §6.9). A restart monitor, `monitorRestarts`, on a process of another node is told of each of its restarts, by the runtime's own frames, before anything the new run sends, and of its end and of a loss (*A loss*, below) as `monitor` is (report §6.9, §8.7). [`examples/lease_broker.ern`](../examples/lease_broker.ern) runs its broker and its clients on two nodes so.

**A loss.** A loss is a connection that breaks or a peer that falls silent. A node that ends in order is no loss to the peers connected then: a monitor on its processes gives `ProgramEnd`, and a `callForever` on one of them faults with `callee ended with its program`. What such an end may drop is **A node's end waits for neither**, below. A peer that fell silent is found silent in 45 to 75 seconds and given up when the host closes the connection (the deployment guide's §2.3), and one whose connection closed is given up at once (report §8.7, report §12.6).

Each node then ends what it held with the other and nothing else: every monitor on the peer's processes gives one `Down` with the reason `Unreachable` and an empty `site`, every call waiting on one of them answers `None`, and a `callForever` faults with `callee is unreachable`; what waited to be sent is dropped, and a later `send` dials again, and vanishes only where the dial fails. No other process of the program dies of it.

A restart of a process that a process of another node monitors or calls waits for that node's answer, at the latest until a loss or the peer's end (report §6.9, §8.7). A peer that falls silent so holds the restart up until it is given up, though the fault's line has said `restarted` at once.

The address outlives the loss: once the nodes connect again, which the next operation that needs it does, the same address reaches the same process, for as long as it lives and its node has not been started again. A monitor does not outlive it: a program that goes on watching calls `monitor`, or `monitorRestarts`, again, on the process the `Down` named, and while the peer stays out of reach the new monitor answers `Unreachable` once the dial has failed.

`Unreachable` says the process may be alive, which a replacement would make two. Three rules keep that harmless: replace at `Unreachable` only work that may run twice; let a process spawned on a peer watch whoever it works for, and end when told `Unreachable`, which it is, since both nodes run the loss; and keep what must exist once on one named node, found there as a service, unavailable while that node is out of reach rather than started again elsewhere.

**A send that waits.** A `send` to another node places its message in the host's buffer for that peer while less than 1 MB waits there, a large message in parts. Once 1 MB waits there the `send` waits, with whatever of its message is not yet placed, until the connection has taken enough from the buffer or the peer is lost; its process takes nothing from its mailbox meanwhile (report §8.7). A call's deadline bounds the wait for the answer and nothing before it, so a call whose request waits so is held past its deadline (report §6.6).

A process that must go on serving sends a large message, or one to a peer that may stand still, from a process it spawns for the send. That message is then another sender's: it has no order with what the process itself sends (§5.1), and nothing holds back how many such senders wait.

**A `Down` that waits.** A process that dies while what it sends waits to be placed has sent it: the rest is placed as the wait would have placed it, and watchers on other nodes are told only then, or once a loss has dropped it. A `Down` for a watcher on another node may itself wait where 1 MB waits for that node, and hold back the `Down`s of the same death for other nodes, until the node takes again or is lost (report §8.7). So a peer that stands still can delay what a third node learns of a death, a caller there as much as a watcher (report §6.6). A watcher on the dead process's own node waits on no peer.

**A node's end waits for neither.** A node that ends tells each peer so behind what is already placed for it, and waits only for each peer's answer, so a peer fallen silent holds the end until it is lost. What a `send` or a death has not placed for a peer by then may be dropped, and a watcher on another node whose `Down` is dropped is told `Unreachable` (report §8.7). A process that needs its message across before its program ends waits for an answer to it. A peer that connects while the node stops is told nothing, and says `lost` when the node has stopped.

**Order.** What one process sends another arrives in the order it was sent, through whichever addresses, with two exceptions. A message to an adapted address made on another node is wrapped on that node, a step more, so a message sent straight after it to the target's own address can arrive first (report §6.5, §8.7). A message foreign code sends to an address the program gave it is checked on its way (§8.5), a step more too, so what the same process sends after it another way can arrive first, and a `receive` with `after 0` straight after the foreign function can find nothing (report §8.4). A protocol that must keep the order sends both through the same address.

**Two builds.** A service holds the hash of its message type beside its name, and a find passes over a peer that offers the name at another type, as `Peer.find`'s paragraph above says; where every listed peer does, the find answers `Left(Io.OtherType)`. A store built with one constructor more in `Counter.Msg` is, to a desk of the earlier build, a service it cannot find, never one that reads its messages wrongly; the desk is rebuilt and started again.

Nodes of different builds connect, since the *handshake*, the opening of a connection, proves the floor and not the build (report §8.7).

### 8.3 Values bound to their node

A value crosses to another node as a value, and some cannot: a function, a foreign value, a `Foreign.Term` or an `Ets.Table` of §8.5, a *resource*, a thing of the host's a process opened or set and owns, a socket, a listener, a program `Os.start` started or a `Clock.Alarm` among them (report §3.11), and an address or a reply whose message type holds one of these. Their types are *bound* to the node, and nothing of a bound type leaves it.

Every address a program holds of another node's process came from a find, a spawn or a compute, or in a message, and the compiler refuses what would let a bound value cross: a service at a bound type, a spawn or a compute whose function captures a bound value, or one whose type is not known whole, a spawn whose mailbox type is bound, and a compute whose result type is bound or not known whole (report §3.11). So a message to another node is of a type that crosses, by construction, and nothing is checked at a `send`.

The listener below is a resource, so the lambda that captures it cannot be spawned on `alice`:

```ernest-rejected
export fn main() : Unit =
    match Tcp.listen("127.0.0.1", 7000) {
        Right(listener) -> {
            let _ = Peer.spawn("alice", fn() = serve(listener), 5000);
            Unit
        }
      | Left(error) ->
            Io.log("cannot listen: " <> Io.errorText(error))
    }

fn serve(listener : Address(Tcp.ListenerMsg)) : Unit =
    match Tcp.accept(listener, 60000) {
        Right(socket) -> Tcp.close(socket)
      | Left(_) -> Unit
    }
```

```console
$ ern build bound.ern
bound.ern:4:54: the function Peer.spawn starts captures listener, whose type Address(Tcp.ListenerMsg) is bound to its node, since it holds the address of a listener
3 |         Right(listener) -> {
4 |             let _ = Peer.spawn("alice", fn() = serve(listener), 5000);
  |                                                      ^^^^^^^^
  | = help: compute what the process needs of listener before the spawn and capture that, or spawn on this node
```

A program that needs such a thing on another node makes it there: the spawned function opens the listener on `alice`, with the address to bind captured in its place. State in a table crosses the same way, as the entries it is made of, from which the peer fills a table of its own (§8.6).

### 8.4 A service moved to new code

A process changes its code by a message of its own type that carries the new loop (§4.6). Across a program, the processes running a function are listed by `Code.running(f)`, a *primitive*, an operation beneath what Ernest writes, where `f` names a top-level `fn`. It lists the addresses of the processes on this node whose stack holds a frame of `f`, or of another version of its name with the same message type, at that moment. Only the innermost 64 frames count, the ones the host keeps, consecutive frames that return to one call counted as one, so a process whose such frame lies deeper is not listed (report §3.11, Appendix E.28). `:type Code.running` prints `(a) -> List(Address(m))`, and beneath it the rule, ``a primitive: called where it is named; a is the name of a top-level `fn` and m its mailbox type``.

The move's limits are three: the same message type, a frame of `f` among the 64 the host keeps, and no `restarting` around the process, whose restart runs the old loop (report §6.9; the deployment guide's §6.3). A tool moves every counter by sending each its `Upgrade`:

```ernest
type CounterMsg = Inc(Int) | Get(Reply(Int)) | Upgrade(next : (Int) -> Unit receiving CounterMsg)

export fn main() : Unit = {
    let counter = spawn(fn() = count(0));
    send(counter, Inc(2));
    let _ = Address.call(counter, Get, 1000);
    let old = Code.running(count);
    List.forEach(old, fn(counter) = send(counter, Upgrade(next = countAloud)));
    Io.println(Int.toString(List.size(old)) <> " moved");
    send(counter, Inc(3));
    Io.println("total: " <> Io.show(Address.call(counter, Get, 1000)))
}

fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) ->
            count(total + amount)
      | Get(reply) -> {
            answer(reply, total);
            count(total)
        }
      | Upgrade(=next) ->
            next(total)
    }

fn countAloud(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) -> {
            Io.println("inc \{amount}");
            countAloud(total + amount)
        }
      | Get(reply) -> {
            answer(reply, total);
            countAloud(total)
        }
      | Upgrade(=next) ->
            next(total)
    }
```

```console
$ ern run moved.erc
1 moved
inc 3
total: Some(5)
```

`countAloud` is the new loop, written beside the old. `Code.running(count)` lists the one counter, which waits in `count`'s `receive`; the call to `Get` before it makes sure the counter is there and not still starting. `next(total)` carries the total from the old loop to the new. The order of the moves is the program's, and nothing of the runtime orders them. A process still on the old loop may spawn others on it after the move, which a later `Code.running(count)` lists, so the move is made again until it finds none.

A new loop whose state has another type is given by a lambda at `next` that makes the new state of the old, `Upgrade(next = fn(total) = countBoth(total, 0))`. A process keeps its mailbox type for life, so a server whose message type changes is a new process of the new build, started from the old one's state. The old one gives its state up in answer to a request of its own protocol, or writes it to a file the new one reads, as the store of §8.2's *The program's end* keeps its count. The clients are then given the new process's address, or find it again as a service (§8.2).

On a peer, the move is made at the peer's own prompt, from a shell attached to it (§9.2). Its inputs run on the peer, and `:reload`, or `:load` for a module the peer does not hold, sends the new build's source there as text, which the peer compiles as its own (report §11.2). A function of the new build called at that prompt runs `Code.running` on the peer and sends each counter its `Upgrade` there, so no function value crosses in a message (§8.3). With a counter of `examples/upgrade`'s first build on the peer `b`, and `ops` the operator's node, which `b` lists, the second build's `moved` moves the counters of its node and answers how many, the session the deployment guide's §6.3 shows: `:reload` at `b`'s prompt, and `Counter.moved()` answering `1 : Int` and then `0 : Int`.

`b`'s build holds `Counter`, so `:reload` compiles the second build there as the module's next version, `countAloud` among it, which `b` never had. `count`'s message type is the same in both builds, so `Code.running(count)` in `moved` lists the counter `b`'s build started. It would list it after a fix in `count` or in a function it calls as well, and not after a change to `CounterMsg`, since nothing of the new type can be sent to it (report Appendix E.28).

A reload starts a service binding's service a second time, beside the old (§9.3), and the old version's processes run on.

`:processes` and `Process.status` list each under the site its version gave it, the build's plain, `Counter.main:57` for the counter `examples/upgrade`'s tool spawns, and a reload's with the version's number, `Counter$2.main:57`; the entry process's site is the entry point's name, with no line (report §6.9). A frame of a trace carries the number of the version whose code it runs, which need not be the version that spawned its process. The two find the processes where `Code.running` cannot, a new build having changed the message type of the function they run. Each is ended by `kill`. It is moved by a message of its own type, as above, only where the program kept an address of that type, since a `Process` takes no message.

A type that carries `Upgrade` holds a function, so it is bound to its node (§8.3). A process reached from another node, a service or one spawned on a peer, is offered through an adapted address (§5.5) of a type without it, and its upgrade is sent on its own node.

New code that is not in the program's build comes by `Code.load(path)`, which loads a compiled module and its *reach*, every definition its code names, directly or through others, on the running node and evaluates their bindings (report Appendix E.28). A counter's program loads the build whose path it reads on standard input, and the build's binding `moved` moves the counter as it is evaluated:

```ernest
// counter.ern
export type CounterMsg =
    Inc(Int)
  | Get(Reply(Int))
  | Upgrade(next : (Int) -> Unit receiving CounterMsg)

export fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) ->
            count(total + amount)
      | Get(reply) -> {
            answer(reply, total);
            count(total)
        }
      | Upgrade(=next) ->
            next(total)
    }

export fn main() : Unit = {
    let counter = spawn(fn() = count(0));
    send(counter, Inc(2));
    Io.println("total: " <> Io.show(Address.call(counter, Get, 1000)));
    match Io.readLine() {
        Some(path) -> Io.println("loaded: " <> Io.show(Code.load(Path(path))))
      | None -> Unit
    };
    send(counter, Inc(3));
    Io.println("total: " <> Io.show(Address.call(counter, Get, 1000)))
}
```

```ernest
// twice.ern
let moved : Unit =
    List.forEach(Code.running(Counter.count),
                 fn(counter) = send(counter, Counter.Upgrade(next = countTwice)))

fn countTwice(total : Int) : Unit receiving Counter.CounterMsg =
    receive {
        Counter.Inc(amount) ->
            countTwice(total + 2 * amount)
      | Counter.Get(reply) -> {
            answer(reply, total);
            countTwice(total)
        }
      | Counter.Upgrade(=next) ->
            next(total)
    }
```

```console
$ ern build --build-root build .
$ printf 'build/twice.erc\n' | ern run build/counter.erc
total: Some(2)
loaded: Right(Unit)
total: Some(8)
```

`counter.ern` names nothing of `Twice`, so the run holds that module only once `Code.load` has read it. Its binding is evaluated while `main` waits in the load, and the `Inc(3)` after it adds 6.

The example `examples/upgrade` is the whole of the move, a counter's two builds, [`v1/counter.ern`](../examples/upgrade/v1/counter.ern) and [`v2/counter.ern`](../examples/upgrade/v2/counter.ern), the second's `moved` called at a node's prompt and its tool, which moves the first's counters here and spawns the move on every peer, and the deployment guide's §6.3 is the operator's side of the move.

### 8.5 Foreign types and functions

A module reaches Erlang through declarations that give an Erlang function an Ernest type, as `ets.ern` does for `ets`, the host's table:

```ernest
// ets.ern
export foreign type Table(k=, v)

export foreign fn toList(table : Table(k, v)) : List(#(k, v)) =
    "ets:tab2list/1"
```

External callers write `Ets.Table` and `Ets.toList`. `foreign type` declares a type whose values only foreign functions make and read; Ernest cannot construct it or match it. `foreign fn` binds a name to a function on the other side, here Erlang's `ets:tab2list/1`, written as Erlang names a function: module, `:`, name, `/` and the number of arguments.

The `=` in `k=` says the keys need equality, since `ets` compares them: a table keyed by functions is a type error at its first operation, as a `Map` is (report §4.7). A `foreign fn` whose Erlang compares the values of a type variable marks the variable the same way, once, in its parameters, the one mark a program writes (§2.5): `foreign fn member(element : a=, list : List(a)) : Bool = "lists:member/2"` cannot be given a function.

The foreign side promises the declared types. A return value of the wrong shape faults the calling process when the function returns, the whole value checked, and a function in it when that function is called; an Erlang exception becomes a fault of the calling process; and a message of the wrong type that foreign code sends to an address the program gave it faults its receiver on delivery.

An address given to foreign code costs a process that checks what foreign code sends to it, one for each address, kept until the process the address names ends (report §8.4, §10). An adapted address is an address of its own for each function and each value its function captured. A server that gives foreign code a fresh `adapted(self(), convert)` for every request therefore keeps a process for each request while the server lives. Give foreign code one address and let the message carry what tells the requests apart, or the address of a process of the request's own, whose check ends with it.

A `foreign fn` declared `receiving M` may deliver into the calling process's mailbox, and is trusted to deliver values of `M` alone; one declared without `receiving` is trusted neither to receive from that mailbox nor to deliver into it; and nothing checks either promise (report §4.7).

In the other direction, an Ernest process's end is an Erlang exit reason, `normal`, `{ern, fault, Cause, Trace}` for every fault, its cause and its trace as text, `{ern, killed}` and `{ern, program_end}` among them, which Erlang code that monitors it reads; report §12.2 lists them all.

A value foreign code made and Ernest does not inspect has the foreign type `Foreign.Term`; `Foreign.toInt` and the rest of Appendix E.12 read it (report §3.8, Appendix E.12). `Io.show` writes a value of a foreign type as the host writes its term, `{ok,1}` (report Appendix E.1).

### 8.6 The shim pattern

A shim is a `foreign fn` over the host (report Appendix F). Where the host's function answers the type Ernest wants, the `foreign fn` is exported as it is, as `toList` is in §8.5. Where it does not, the `foreign fn` stays private and an exported Ernest function gives it the type Ernest wants. Erlang's `ets:lookup` returns a list, since a key matches no entry or one:

```ernest
// ets.ern
export foreign type Table(k=, v)

export fn get(table : Table(k, v), key : k) : Optional(v) =
    match rawLookup(table, key) {
        [#(_, value)] -> Some(value)
      | _ -> None
    }

foreign fn rawLookup(table : Table(k, v), key : k) : List(#(k, v)) =
    "ets:lookup/2"
```

`rawLookup` is the module's own, and callers use `Ets.get`.

Erlang's `{ok, V}` and `{error, R}` are not an Ernest `Either`, whose values are `{'Right', V}` and `{'Left', R}` (report §12.2).

A small Erlang helper returns the Ernest shape, with an integer for `Int` and a UTF-8 binary for `String`:

```erlang
-module(entries_helper).
-export([lookup/1]).

lookup(Key) ->
    case find(Key) of
        {ok, V} -> {'Right', V};
        {error, R} -> {'Left', R}
    end.

find(<<"answer">>) -> {ok, 42};
find(Key) -> {error, <<"no entry for ", Key/binary>>}.
```

The Ernest `foreign fn` binds to that helper, and the term it returns is already an Ernest `Either`:

```ernest
// entries.ern (namespace Entries)
export foreign fn lookup(key : String) : Either(String, Int) =
    "entries_helper:lookup/1"

export fn main() : Unit =
    match lookup("answer") {
        Right(n) -> Io.println("found \{n}")
      | Left(error) -> Io.println(error)
    }
```

`ern` finds a program's own Erlang module as a `.beam` in a directory of its load path, which includes the root of the module it runs (report §11.2):

```console
$ ern build --build-root build entries.ern
$ erlc -o build entries_helper.erl
$ ern run build/entries.erc
found 42
```

A helper converts whatever its Erlang function returns to the declared type; Ernest does not. A `foreign fn` that takes a `Foreign.Term` is given one by `Foreign.term(value)`, which gives the value as an argument of its type crosses, so the type must be known where `Foreign.term` is written. `Foreign.atom(name)` makes an Erlang atom, the host's symbol, a name that is its own value. An atom is never freed while its node lives, so `Foreign.atom` is given the names a shim needs, never text a program receives (report Appendix E.12).

[`src/libs/ets`](../src/libs/ets) is such a library, report Appendix G.1, which Appendix D shows with a shorter documentation, and a program names it with no flag, since the toolchain's libraries are on the load path already (§9.1).

### 8.7 Bitstrings

A bitstring builds and takes apart a binary format, a segment at a time:

```ernest
fn frame(bodySize : Int, body : Bytes) : Bytes =
    <<bodySize:size(16)-big, body:bytes>>

fn parseFrame(bytes : Bytes) : Optional(#(Int, Bytes, Bytes)) =
    match bytes {
        <<bodySize:size(16)-big, body:size(bodySize)-bytes, rest:bytes>> ->
            Some(#(bodySize, body, rest))
      | _ ->
            None
    }
```

A segment's specifiers follow its `:`, joined with `-`. `size(N)` is the segment's width, in bits, or in octets for `bytes`. `int` and `float` are numbers, 8 bits wide and 64 where no size is given; `bytes` is a nested `Bytes` value, whole bytes; and `utf8`, `utf16` and `utf32` are a character in that encoding. `big` and `little` are the byte order, `big` where none is given. A format states its byte order, and data in the host's own order comes through foreign code, which converts it. `signed` and `unsigned` are the sign of an `int`, `unsigned` where none is given.

A segment without specifiers is `int` of size 8, which is why `<<0, 1, 2>>` is three bytes. `int` binds to `Int`, `float` to `Float`, the `utf` forms to `Char`, `bytes` to `Bytes`.

In a pattern, `size(bodySize)` may name a variable bound by an earlier segment. A `match` over bitstrings ends with a clause that takes anything, as `parseFrame` does, since the compiler does not decide whether bitstring patterns cover every `Bytes` value.

A bitstring's total width is a whole number of bytes, and a value that does not fit its segment's width fails to match in a pattern and faults when it is built; report §5.11 has the rest of the rules.

A `Bytes` value is read with the `Bytes` module: `Bytes.size`, `Bytes.get` for one octet, `Bytes.slice`, and `Bytes.toList` for all of them. Text crosses with `String.toUtf8` and `String.fromUtf8`. A frame is taken apart with a pattern, as `parseFrame` does, and not octet by octet with `Bytes.get`.

### 8.8 Sockets

A server is a listener and a process for each connection. `Tcp.listen(host, port)` answers a listener, and `Tcp.accept(listener, ms)` the next connection, a socket, or `Left(Io.Timeout)` when none came within `ms` milliseconds. A server that accepts for as long as it runs has no time to give: `Tcp.acceptForever(listener)` waits without a limit, and answers `Left(Io.Closed)` once the listener has ended, before the call or while it waits.

A socket is read by pulling. `Tcp.read(socket, ms)` answers what has arrived, at least one byte, `Left(Io.Timeout)` when nothing did, and `Left(Io.Closed)` once the connection has closed; nothing the socket receives comes to a mailbox. `Tcp.readForever(socket)` reads without a limit, for a reader that reads for as long as the connection lives. A process waits on one thing at a time, so one that must wait on its socket and on its mailbox gives the socket to a reader of its own, as §5.5 teaches.

One process may read a socket while another writes to it, and a read that waits answers `Left(Io.Closed)` when the socket is closed. The host takes a write whole, whatever its size. A write given while the host holds nothing returns at once, and one given behind earlier bytes returns, within its milliseconds, once the far end has taken nearly all of them and its own (report Appendix E.18). A write answers `Left(Io.Closed)` once the far end has gone.

Bytes arrive in pieces that may end inside a line, and inside a character, so lines are split off the bytes before they become text: the bytes up to the last line feed, `Bytes.lastIndexOf(bytes, <<10>>)`, are whole lines, and those after it wait for the next piece. A stream of text whose pieces may cut a character is read with `String.fromUtf8Piece`, which answers a piece's text and the bytes of the character it ends inside, to go before the next piece (report Appendix E.5).

A server that sends each line back, and says it is still there every ten seconds:

```ernest
type Session = Arrived(Optional(Bytes)) | Ticked(Int)

export fn main() : Unit =
    match Tcp.listen("127.0.0.1", 7000) {
        Right(listener) -> serve(listener)
      | Left(error) -> Io.log("cannot listen: " <> Io.errorText(error))
    }

fn serve(listener : Address(Tcp.ListenerMsg)) : Unit =
    match Tcp.acceptForever(listener) {
        Right(socket) -> {
            let talker = spawn(fn() = session(socket));
            Tcp.give(socket, Process.fromAddress(talker));
            serve(listener)
        }
      | Left(_) ->
            Unit
    }

// The session waits on its mailbox, and its reader on the socket.
fn session(socket : Address(Tcp.SocketMsg)) : Unit receiving Session = {
    let me = self();
    let _ = spawn(fn() = reader(socket, adapted(me, Arrived)));
    let _ = Clock.alarm(10000, Ticked);
    talk(socket, <<>>)
}

// What the socket gives, and None once the connection has gone, sent to an
// address that knows nothing of the session's mailbox.
fn reader(socket : Address(Tcp.SocketMsg), recipient : Address(Optional(Bytes))) : Unit =
    match Tcp.readForever(socket) {
        Right(bytes) -> {
            send(recipient, Some(bytes));
            reader(socket, recipient)
        }
      | Left(_) ->
            send(recipient, None)
    }

fn talk(socket : Address(Tcp.SocketMsg), rest : Bytes) : Unit receiving Session =
    receive {
        Arrived(Some(bytes)) -> {
            let received = rest <> bytes;
            match Bytes.lastIndexOf(received, <<10>>) {
                Some(index) ->
                    match Tcp.write(socket, Bytes.slice(received, 0, index + 1), 5000) {
                        Right(_) -> talk(socket, Bytes.drop(received, index + 1))
                      | Left(_) -> Tcp.close(socket)
                    }
              | None ->
                    talk(socket, received)
            }
        }
      | Ticked(_) ->
            match Tcp.write(socket, String.toUtf8("still here\n"), 5000) {
                Right(_) -> {
                    let _ = Clock.alarm(10000, Ticked);
                    talk(socket, rest)
                }
              | Left(_) ->
                    Tcp.close(socket)
            }
      | Arrived(None) ->
            Tcp.close(socket)
    }
```

A socket lives until `Tcp.close`, so the session closes it when its reader finds the connection gone, and when a write answers a `Left`, which ends the session. It is owned by the process that accepted it and is killed when its owner dies, so the loop that accepts gives each socket to its session, `Tcp.give`, and a session that faults takes its connection with it. Its process, and the listener's, are the program's: `Process.live` lists them, and a fault in one is reported under the function that opened it, `Tcp.listen` for the listener and `Tcp.acceptForever` for a socket (report Appendix E.18).

A socket `Tcp.connect` opens is owned the same way, by the process that connected. So a function that connects and may give up before it closes, as a block's `<-` gives up at a `Left`, runs under `Process.run` (§5.2): its process ends as the function returns, and closes what it opened.

```ernest
// The first bytes a server sends in answer to a line, or why none came.
fn asked(host : String, port : Int, line : String) : Either(Io.Error, Bytes) =
    match Process.run(fn() = ask(host, port, line)) {
        Right(answer) -> answer
      | Left(reason) -> Left(Io.Other(Io.show(reason)))
    }

// A `Left` at a step ends the block with the socket open, and the process's
// end closes it.
fn ask(host : String, port : Int, line : String) : Either(Io.Error, Bytes) = {
    let socket <- Tcp.connect(host, port, 5000);
    let _ <- Tcp.write(socket, String.toUtf8("\{line}\n"), 5000);
    Tcp.read(socket, 5000)
}
```

`Tcp.close` returns once the bytes written are with the kernel, or dropped: those the host still holds 5 seconds after it last gave the kernel any are dropped, and the connection reset. Bytes the far end sends as the socket ends reset it too, so a program whose far end may send reads to `Left(Io.Closed)` before it closes (report Appendix E.18). That the far end took what was written a program learns only from what the far end sends back. A process that cannot wait kills the socket, `kill(Process.fromAddress(socket))`: its bytes are sent the same way while the program runs (report Appendix E.18).

`Tcp.listenTls` and `Tcp.connectTls` open a listener and a socket over TLS, which the same functions accept, read, write, give and close. A listener takes connections of its address's family alone, so a server for IPv4 and IPv6 opens `"0.0.0.0"` and `"::"` on one port (report Appendix E.18). A program that speaks HTTP opens its connection with `Tcp` and reads and writes it with the package `http`, one of the [projects](../site/projects.md).

### 8.9 A program of the host

A program the host has is run with `Os.run`, which gives it its input and answers its exit status and what it wrote once it has ended, or an `Io.Error` where it could not start. Its name is found as the host finds a command, and each argument reaches it as it is, with no shell between:

```ernest
export fn main() : Unit =
    match Os.run(Os.command("echo", ["hi"]), 5000) {
        Right(finished) -> Io.print(String.fromUtf8Lossy(finished.stdout))
      | Left(error) -> Io.printlnError(Io.errorText(error))
    }
```

`Os.command(program, arguments)` is the command of a program and its arguments alone: its input is empty, its program inherits this program's environment, and runs in the directory this program was started in. A command with input, with another environment or in another directory updates that field, `Os.Command(..Os.command("sh", arguments), environment = Os.Inherited([#("LANG", "C")]))`, which sets a variable over the inherited ones, each variable a pair. `String.fromUtf8Lossy` is the text the bytes of `finished.stdout` hold, a byte that is not UTF-8 shown as U+FFFD. `Os.run`'s last argument, `5000`, is how many milliseconds the program may take, after which it kills the program and answers `Left(Io.Timeout)`.

```console
$ ern run echo.erc
hi
```

`Os.start` starts one to talk with while it runs: `Os.write` feeds it, `Os.read` answers what it wrote, piece by piece, `Os.signal` sends it the host's termination, hangup or interrupt, and the running program is a process, which `kill` ends and `monitor` watches (§5.2, §5.3; report Appendix E.23). `Os.startTerminal` starts one under a pseudo-terminal of a given size, for a program that reads and writes a terminal.

### 8.10 Exercise

A service `Registry`, with `type Msg = Register((Int) -> Int)` and a binding `registry` that holds its address, runs on the peer `foo`. A program on another node declares `let service : Peer.Service(Registry.Msg) = Peer.service("registry")`, means to find the service by it, and to send `Register(fn(x) = x + 1)`. What happens, and how does the function get to the service?

## 9. Tools

The tools are one command, `ern` (§1), and a mode for Emacs. `ern --help` lists the jobs and `ern build --help` a job's options; report §11 defines each.

### 9.1 Building

- `ern build hello.ern` compiles one module to `hello.erc`, beside it (§7.1).
- `ern build --build-root build src` compiles every module under `src` in dependency order, mirroring the tree into `build`. A module is compiled again only when its source or the path to it, an interface it depends on, a definition of another module its code uses, any interface of the standard library, or the compiler has changed, when a qualified name in its source would now resolve to another module or to none, or when its `.erc` is no compiled module (report §11.1). A `.erc` whose source is gone is removed.
- `--source-root dir` names the directory a module's namespace is read from, as §7.1 describes. `--load-path dir` adds compiled modules from outside the tree, such as a build of the program's own modules made elsewhere, and may be given more than once; a library that is none of the toolchain's is a package (§9.6); the toolchain's libraries, report Appendix G, are on the load path already, after every directory it adds.
- `--emit-erl` writes the Erlang the module compiles to, for reading.
- `ern doc file.ern` writes the module's documentation to standard output as CommonMark (report §11.4). It reads the compiled forms of the modules that module uses under the build's roots, so after the directory build above it is given both roots: `ern doc --source-root src --build-root build src/file.ern`. `ern doc src` writes a page for each module under `src` and an `_index.md` listing them, and for the standard library's root a `prelude.md` as well. `ern doc --man` renders a manual page instead, to standard output for one module and, for a directory, as a file each in the doc root's `man3`: `ern doc --man --build-root build src` writes a module `Shapes`'s page as `build/man3/Ernest.Shapes.3ern`, which `man -M build Ernest.Shapes` shows.
- `ern format file.ern` lays the module out in the one layout report §11.6 states, and `ern format src` every module under `src`; only line breaks and spaces change, and a field given its own name is written as a pun; every comment stays where it was. `ern format --check src` names each module not laid out and changes none; `ern format - < file.ern` writes the module as `ern format` would lay it out, to standard output, and changes nothing.
- `ern unpack` unpacks each package the program's manifest names from its archive under `lib`, once the archive's digest is its entry's, and reads no network (§9.6, report §11.9).
- `ern install leaf-1.2.0` puts a package into the installation of Ernest from its directory, or from its archive, `ern install leaf-1.2.0.tar.gz`, and builds it there; `ern uninstall leaf` takes it out, and `ern install` alone builds every installed package again (§9.6, report §11.9).

### 9.2 Running

- `ern run hello.erc` runs `main` and exits with status 0 when it returns. It runs the compiled form as it stands and reads no source. Every fault is printed on standard error as it happens, the spawn site and the cause, and a fault of the entry process makes the status 1 (§6.3); an entry process that is killed prints its site and `killed`, `Hello.main killed`, and the status is 1.

  A termination tells the processes that subscribed with `Os.subscribeTermination` first (§8.2), and the runtime says on standard error that it waits for them and each as it answers; of the signal itself it prints nothing, and `ern run` ends by it, which a shell reports as 128 plus its number, 143 for a termination.
- `--main name` runs another exported function of the module, of no arguments, instead of `main`.
- `--load-path dir` adds compiled modules and Erlang `.beam` files the program needs (§8.6).
- `--libs-dir dir` adds the Erlang applications under `dir`, each one's `ebin`: one flag where a program's foreign functions call several of them (report §11.2).
- `--package-dir dir` names the program's root package where the program is started from another directory (§9.6).
- `ern test module.erc` runs the module's tests, and `ern test dir` those of every module compiled under the directory; it exits with status 1 unless every case passed and no process faulted during the run, apart from those §7.1 excepts. The module's top-level bindings are evaluated first, so a service binding starts its service under `ern test` as under `ern run`.
- `ern shell`, with or without a file, starts the shell (§1.2). A file's `main`, or the function `--main` names, runs beside it (§1.2). `--source-root dir` names where `:load` finds a module's source, and `--config-dir dir` the configuration directory.
- `ern shell --config-dir dir --attach name` attaches the shell to the peer `name` that `dir` lists: the session runs on that node, every module of its build in scope, and `:load` and `:reload` send a module's source there as text, or `:load` takes the node's own compiled form where its load path holds one; the terminal and the files stay with the shell's own node, started from `dir`, which `name` lists without an address. `:quit` leaves, and what the session started runs on (§8.4, report §11.2); the deployment guide's §5 is the operator's use of it.
- `ern config --config-dir dir` makes the configuration a node with peers needs (§8) in the directory `dir`, listening where `--listen address:port` says, and only dialing without it; `ern config --config-dir dir --peer-dir other` lists the node of `other`, a directory of this machine, in `dir`'s (§8.1, report §11.3). `ern run --config-dir dir` runs the program as that node.
- `ern reload --config-dir dir` has the running node read its configuration again. It reads the directory as the node would, and refuses a configuration the node would refuse, with status 1, before it signals (report §11.2).
- `ern stop --config-dir dir` has the running node end, and returns once it has (§8.2, report §11.2).

### 9.3 The shell

§1.2 teaches inputs and the first commands, `:type`, `:doc` and `:help`. Among the others, `:browse` lists a module's exports, `:load` puts a module in scope and `:reload` brings in what changed, `:bindings` and `:forget` manage what the session has declared, `:processes` and `:faults` show what runs and what has faulted, `:faults` a line for each fault without its trace, `:set` sets the depth and length values are printed to, the rows that show what programs write, `:set rows`, and timing, `:output` sends what programs write to a terminal or a file, and `:keys` lists the keys the shell binds at a terminal.

An input runs in a process of its own, and at a terminal `C-c` ends it, which answers `Killed`, followed, where the input waited, by its frame and its callee as a deadlock's line names them (§5.4), the session and its bindings kept (report §11.2). `Killed` is the reason a process ended from outside gives (§5.3), and `C-c` abandons the input being typed.

A `let` at the prompt binds a name of the session's node, the one its inputs run on, which no peer has, so a function that captures the name is not started on a peer: after `let below = 2000`, `Peer.compute("foo", fn() = below + 1, 5000)` answers `Left(Io.NotLoaded("the binding $Session1.below has no value here"))`, the reason the peer says on its standard error too. A local of a block that the lambda captures crosses with it, as a value: `{ let n = below; Peer.compute("foo", fn() = n + 1, 5000) }` answers `Right(2001)` (§8.1; report §11.2, *Inputs*).

A command may be shortened to a prefix of its name that begins no other, `:br` for `:browse`; `:b` begins `:bindings` too, and the shell says so.

**Completion.** `Tab` (§1.2) completes a word by its prefix or by its word starts, `S.pS` to `String.padStart`. After a value the session knows and a `.`, it completes the fields the value's type selects: `it.co` to `it.count`. It offers only what may stand there: a command after a leading `:` and what the command takes after it, a type after `:` in an annotation, a constructor in a pattern, a field inside a named constructor's parentheses.

A name completed alone is shown under the line with its type, and a second `Tab`, or one with nothing to add, lists the candidates there alphabetically, until the next key. With no word begun, as after `f(`, they are the session's names, the modules in scope, and the prelude's names other than its constructors, and every other name comes from its first letters. At the start of a row `Tab` indents instead.

`Shift-Tab` (§1.2) shows the release the name appeared in beside its declaration, `String.trim(text : String) : String` and what it does, and pressed again its documentation. Inside a call, on no documented name, it shows the callee's signature with the parameter at the cursor marked, and inside a constructor its fields.

**Loading and reloading.** `:load Words` puts the module `Words` in scope: it compiles `words.ern` under the source root, or takes a compiled form beside it or on the load path where one was compiled from that source, and says which, `Words, compiled from words.ern` or `Words, from words.erc`. `ern shell words.erc` starts with the compiled module in scope as it was built, and compiles nothing (§1.2). Nothing is loaded by being named, since a load evaluates the module's bindings, which may start processes; a name not in scope is answered with the `:load` that would put it there.

`:reload` compiles and loads again each loaded module whose source has changed, and with it each loaded module that uses one or whose code references a definition the change changes; where one of them does not compile, `:reload` loads none of them. A declaration of the session's that references what changed is compiled again too, and one that no longer compiles leaves scope while the reload goes on (report §11.2).

Both evaluate a module's top-level bindings, so a service it declares starts, and after a reload a service of the new version runs beside the old. One that offers a service, as the counter of §8.2's *The program's end* does, finds the service held by the old one, and waits on the old one's end to take it.

`kill(Process.fromAddress(old))`, `old` the old one's address, which a binding made before the reload holds, ends the old one, as does a request of its protocol that makes it write what it keeps and end; the service moves to the new one at the old one's `Down`. What the old one counted since it last wrote is lost at a `kill`, which is why a service that must lose nothing writes at each change, or on request.

Processes running the old version go on running it, and a binding that holds a function of it keeps it: a reload unloads nothing. A binding made before a reload keeps the type it was checked under. Where the reload changed a type, the binding's type is the previous version's, which prints as `Counter$1.Msg`, and a message of the new version sent to it is a type error. The previous version's types are gone from the session, since a type's name names the current version, so a process of the previous version is reached only through a value bound while they were there: its address, and a constructor of its type bound beside the address (report §11.2).

**The terminal.** At a terminal the shell edits the input with Readline's Emacs keys, which `:keys` lists, stands the cursor for a moment on the bracket a typed `)`, `]` or `}` closes, and keeps a history across sessions that `C-r` searches. An input the parser cannot finish takes another line, and `M-Enter` adds one whatever the parser says. In an input of several lines the up and down arrows move between its lines, and walk the history from its first and its last.

What programs write appears in a region at the foot of the screen, apart from the inputs. A fault, an error, and a refused command are shown in red and a result's type dimmed, and documentation is styled, unless the environment sets `NO_COLOR`. A line wider than the screen wraps as it is typed.

The history is kept in `$HOME/.ernest/history`. When the shell starts it runs the inputs in `$HOME/.ernest/startup`, and then, if `--config-dir` names a configuration directory, those in its `startup`. A directory the shell merely starts in runs nothing of its own. A startup line may be a command, and one that fails is reported with its file and line.

### 9.4 Emacs

`editors/emacs/ernest-mode.el` highlights Ernest, indents it as `ern format` lays it out (report §11.6), and lets `M-x compile` with `ern build` jump to each error. [`editors/emacs/README.md`](../editors/emacs/README.md) says how to load it and what it leaves to the editor's own configuration.

### 9.5 Running a program as a service

A program meant to keep running is left to the operating system's service manager, which starts it, restarts it and keeps what it writes; a service here is the operating system's, not §6.5's. The deployment guide, *Running Ernest*, teaches it in its [section 1.5](deployment.md#15-under-a-service-manager): a unit for systemd, the journal that keeps both streams, a stop, a reload and a restart, and the statuses a manager reads.

### 9.6 Packages

A *package* is a directory that holds a *manifest*, the file `package.conf`, with its Ernest under `src` and its version in the file `VERSION`. `ern install` puts a package into the installation of Ernest once, and a program in any directory then uses it. A *project*, a directory whose manifest names each package it uses at one version, uses those alone, and `ern unpack` unpacks each from its archive under the project's `lib` (report §11.9).

**A package.** `leaf` is a library of one module, at version 1.2.0:

```console
$ mkdir -p leaf-1.2.0/src
$ echo 1.2.0 > leaf-1.2.0/VERSION
$ echo '{"ernest": "0.11.0", "packages": []}' > leaf-1.2.0/package.conf
```

```ernest
// leaf-1.2.0/src/leaf.ern  (namespace Leaf)
/// The words of a text, each once, in the order they first stand.
export fn words(text : String) : List(String) =
    List.unique(String.words(text))
```

The manifest's `ernest` is the least release of Ernest the package is written for, and its `packages` names the packages its modules use, here none. The package `leaf` provides the namespace `Leaf` and what stands under it, and no other: its modules are `src/leaf.ern` and those under `src/leaf/`.

**Installed once.** A program of one file uses `Leaf`, with no manifest of its own:

```ernest
// words.ern  (namespace Words)
export fn main() : Unit =
    Io.println(String.join(Leaf.words("to be or not to be"), " "))
```

```console
$ ern install leaf-1.2.0
$ ern build words.ern
$ ern run words.erc
to be or not
```

`ern install` copies the package's directory into the installation, builds it there, writes its modules' manual pages beside Ernest's, and says nothing. A job started where no `package.conf` stands takes the installation's package as its *root package*, so each installed package's modules stand on its load path, `:load Leaf` in `ern shell` finds `Leaf` too, and `man Ernest.Leaf` shows its page. The installation stands beneath the prefix Ernest was installed under: one under `/usr/local` takes `sudo ern install`, or `sudo env PATH="$PATH" ern install` where `sudo`'s own `PATH` finds no `erl`, as with an OTP built by kerl, and one that `make install PREFIX=$HOME/.local` made takes no `sudo`. An `ern` that runs from its checkout holds no installation, and its `ern install` is refused with the `make install PREFIX=dir` that makes one.

An installation holds one version of a package. `ern install` of another replaces it and builds again each installed package that uses it, and where that build fails, the version that stood is put back. `ern uninstall leaf` takes the package out, its pages with it:

```console
$ ern uninstall leaf
$ ern run words.erc
ern run: no module Leaf, which Words uses, on the load path
```

A new Ernest keeps the packages and not their builds, since one `ern` refuses a module another compiled: its `make install` says `kept: leaf 1.2.0; ern install builds them`, and `ern install` with no argument builds them.

**An archive.** A package travels as an archive named by the package's name, `-` and its version, which holds one directory of that name:

```console
$ tar -czf leaf-1.2.0.tar.gz leaf-1.2.0
$ sha256sum leaf-1.2.0.tar.gz
bbba7f66…  leaf-1.2.0.tar.gz
```

The digest is 64 hexadecimal digits, cut short on this page. Yours differs, since `tar` records each file's time and owner. `ern install leaf-1.2.0.tar.gz` installs the package from its archive as from its directory.

**A project.** `chart` is a program, and a package too, since it holds a manifest. Its manifest, `chart/package.conf`, names `leaf`:

```console
$ mkdir -p chart/src
```

```json
{
  "ernest": "0.11.0",
  "packages": [
    {
      "name": "leaf",
      "version": "1.2.0",
      "url": "https://example.org/leaf/leaf-1.2.0.tar.gz",
      "sha256": "bbba7f66…"
    }
  ]
}
```

```ernest
// chart/src/main.ern  (namespace Main)
export fn main() : Unit =
    Io.println(String.join(Leaf.words("to be or not to be"), " "))
```

An entry's `version` is the version the program is built with. Its `url` says where the archive is downloaded from, and its `sha256` is the archive's digest, written whole. `ern unpack` alone reads the two, and refuses an entry without a `sha256` in a line that gives the archive's.

A job started in `chart` reads its manifest. `chart` is then the job's root package, in place of the installation's, and `leaf` a *named package*, which stands under the root package's `lib`; no installed package stands on its load path. A job refuses one that is not there:

```console
$ cd chart
$ ern build src
ern build: package.conf: leaf 1.2.0 is not under lib; ern unpack puts it there
$ ern unpack
ern unpack: package.conf: leaf 1.2.0 is not under lib; download https://example.org/leaf/leaf-1.2.0.tar.gz to lib/leaf-1.2.0.tar.gz
```

`ern unpack` reads no network: it says what to download and where to put it. Here the archive made above stands in for the download:

```console
$ mkdir lib
$ cp ../leaf-1.2.0.tar.gz lib
$ ern unpack
$ ern build src
$ ern run build/main.erc
to be or not
```

`ern unpack` checks the archive's SHA-256 against its entry's, unpacks it as `lib/leaf`, and says nothing. `ern build` builds each named package into its own `build`, `lib/leaf/build`, and then the program's `src` into `build`. `ern run`, `ern test` and `ern shell` find a named package's modules there.

A package's Erlang (§8.6) stands compiled under its `ebin`, with its `priv` beside it. No job compiles it, and `ern run`, `ern test` and `ern shell` put that `ebin` on the load path.

**Every package is named in the root.** The root package's manifest names every package the program loads, those a named package uses among them. An entry of a named package's manifest says the least version that package works with, and the root package's entry of that name says that version or a later one. `ern build` refuses a build where it does not: `ern build: package.conf: mid 0.4.0 needs leaf from 1.3.0, and the entry for leaf says 1.2.0`.

**A package that uses another.** `mid`, a package whose modules use `Leaf`, names `leaf` in its own manifest at the least version it works with, and is built and tested where it stands as a project is, with an archive of `leaf` under its own `lib`. `ern install` then builds it over the installed `leaf`, and refuses it until a `leaf` of that version or a later one is installed: `ern install: mid 0.4.0 needs leaf from 1.3.0, and leaf 1.2.0 is installed; ern install puts a later one there`.

No job chooses a version. A new version of a package is an edit of its entry, and a job then refuses what stands under `lib`: `ern build: package.conf: the entry for leaf says 1.3.0, and lib/leaf holds 1.2.0; remove it, and ern unpack puts 1.3.0 there`.

**What a digest promises.** `ern unpack` unpacks only an archive whose SHA-256 is its entry's, so what it puts under `lib` is what that archive holds. The digest promises nothing of a `lib` filled by hand or changed since. A build reads `lib` as it stands and holds a named package to its `VERSION` alone, and `ern unpack` passes by a package that stands at its entry's version.

So a checkout linked at `lib/leaf`, a package worked on beside its program, is built as it stands, and so is a file changed after it was unpacked. Removing `lib/leaf` and running `ern unpack` checks the digest again.

**Started from another directory.** A job reads the manifest of the directory it is started in, and looks for none in a directory above. Started elsewhere, it takes the installation's package, and the program finds no `leaf`, which `ern uninstall leaf` took out of the installation above. So does a job started below a package's own directory, in its `examples` or its `src`: it runs over the installed version of the package, not over the checkout's.

```console
$ cd ..
$ ern run chart/build/main.erc
ern run: no module Leaf, which Main uses, on the load path; started outside any package, ern run read the installation's package, and --package-dir chart reads the one chart/build/main.erc stands in
$ ern run --package-dir chart chart/build/main.erc
to be or not
```

`--package-dir dir`, of `ern run`, `ern test` and `ern shell`, names the root package in place of the directory the job is started in. A program installed on a machine is started so, its launcher or its service manager's unit naming the directory that holds its `package.conf` and its `lib` (the deployment guide's [section 1.5](deployment.md#15-under-a-service-manager)).

## 10. From Erlang

Ernest runs on the Erlang runtime, and a program in it is processes that send messages, as in Erlang. What an Erlang programmer knows mostly carries over. What differs is where the types reach.

**What carries over.**

- A process is a function that loops by a tail call and keeps its state in its arguments.
- `receive` selects a message by pattern and leaves the others in the mailbox. `after` gives a timeout in milliseconds.
- Messages from one sender arrive in the order they were sent.
- `monitor` delivers a message when a process dies, whatever the reason, and `monitorRestarts` at each restart in place too (§6.5). `kill` ends a process from outside.
- `Address.call` is `gen_server:call` with a timeout, which answers `None` for a timeout and for the callee's end alike, and `Address.callForever` is the call without one, whose fault carries the callee's cause, or how else the callee ended (§4.5).
- The shell's `:load` is `c()` and `l()` as needed, compiling where the compiled form was not made from that source and loading the compiled form where it was; nothing loads by being named, since loading a module runs its top-level bindings, which Erlang's modules have none of.
- Integers are exact and of arbitrary precision, to the limit Erlang's have. On `Int`, `/` is Erlang's `div` and `%` is `rem`.
- A `foreign fn` calls an Erlang function directly, `"ets:lookup/2"`, and the values cross as report §12.2 lists: a constructor is a tagged tuple or an atom, and a `String` is a UTF-8 binary.

**How it is written.** Each row is Erlang's form and Ernest's for the same thing:

| Erlang | Ernest |
|---|---|
| `X`, `Count` | `x`, `count`: a name is lowercase, and an uppercase name is a type, a constructor or a module (§2.2) |
| `X = 1,` and the next expression | `let x = 1;` in a block, `{ let x = 1; x + 1 }` (§2.2) |
| `% a comment` | `// a comment` |
| `lists:map(F, L)` | `List.map(l, f)`: a module's name is uppercase and a `.` follows it |
| `{A, B}` | `#(a, b)` |
| `[H \| T]`, `L1 ++ L2` | `h :: t`, `l1 <> l2` |
| `<<"abc">>`, `<<1, 2>>` | `"abc"`, a `String`, and `<<1, 2>>`, a `Bytes` |
| `case X of P -> E end` | `match x { p -> e }`, its clauses parted by `\|` |
| `f(0) -> a; f(N) -> b.` | one clause, `fn f(n) = match n { 0 -> a \| _ -> b }` |
| `fun(X) -> X + 1 end` | `fn(x) = x + 1` |
| `Pid ! Msg` | `send(address, message)` |
| `receive P -> E after 1000 -> T end` | `receive { p -> e \| after 1000 -> t }` |
| `=:=`, `=/=`, `=<` | `==`, `!=`, `<=` |
| `andalso`, `orelse`, `not` | `&&`, `\|\|`, `!` |
| `R#person.age`, `R#person{age = 2}` | `r.age`, `Person(..r, age = 2)` (§2.4) |
| `io:format("~p~n", [X])` | `Io.println(Io.show(x))` |
| `-module(m).`, `-export([f/1]).` | the file's path names the module, and `export fn f` exports (§7.1) |

**What differs.**

- A mailbox has a type, so a message not of the mailbox's type is a compile error, not a message that sits in the mailbox forever; one of its type that no clause takes still sits there (§4.4).
- A function says in its type whether it receives, `receiving M`, and one that only sends says nothing (§3.4).
- A wait for a time alone is no `receive` (§4.4): `timer:sleep` is `Clock.sleep`, and `erlang:cancel_timer` is `Clock.cancel` (report Appendix E.15).
- A failure is a value, a message, or a fault (§6): there are no exceptions, no `catch` and no `try`.
- `{ok, V}` and `{error, E}` are `Right(v)` and `Left(e)` of an `Either`, and a result whose failure has nothing to say is an `Optional` (§6.1).
- There are no list comprehensions: `List.map`, `List.filter`, `List.filterMap` and `List.flatMap` write them (report Appendix E.2).
- There is no process dictionary: a process keeps its state in its arguments (§4.1).
- There is no `logger`: a program writes to standard error with `Io.printlnError`, or with `Io.log`, which puts the time first where the job's lines carry one (§8.2), and `ern run` reports every fault there itself (§6.3).
- There is no `hibernate`.
- A process watches another through a monitor alone, and one that must die with another monitors it and returns: there are no links and no exit signals.
- A `Down` has no order with the last message of the process that ended (§5.2), where Erlang's `'DOWN'` comes after it.
- A node keeps no registry of its own processes (§6.5). Where Erlang registers a name for any code to reach the process by, a top-level binding holds its address. Where it registers one to find the process again after a restart, `restarting` restarts the process in place, so its address stays good across its faults and the binding holds it for the program's life. Where another node reaches the process by name, it is offered under a service's name and found there, and an offer that finds the service held answers its holder, so the name keeps one process to it on a node (§8.2).

  Addresses cannot be compared; the processes behind them can, `Process.fromAddress(a)`, which is a pid without the right to send.

  A process is reached through an address it was given, through a service binding, a top-level binding that holds one (§6.5), or, from another node, by the name it is offered under (§8.2).
- Constructors are the tags: there are no atoms in the language, and `Foreign.atom` makes one for a foreign call.
- A server is a `receive` loop with `Reply`, restarted in place by `restarting` and reached through a service binding (§6.5), and a supervision tree is the standard library's `Supervisor`, its children restarted in place so that their bindings keep their addresses (§6.6): there are no OTP behaviors.
- A running program replaces its code by a message that carries the new function (§4.6). A new version of a module arrives by the shell's `:reload`, by `Code.load` (§8.4), or with a peer's spawn or compute (§8.1).
- `erpc:call(Node, F)` is `Peer.compute(name, f, ms)`, which runs `f` in a process started on the peer named and answers its value or an `Io.Error` (§8.1).
- There is no `net_kernel:monitor_nodes`: a peer's loss is told by the monitors on its processes, each `Down` with the reason `Unreachable` (§8.2).
- A function value does not travel to another node in a message: the compiler refuses a service or a spawn that would take one; a spawn or a compute names its function by hash and carries to the peer the definitions it lacks (§8.1, §8.3).
- ETS is a library outside the standard library, [`src/libs/ets`](../src/libs/ets) (§8.6).
- Nodes talk over Erlang's distribution, over TLS, with no port mapper, no mesh, and a rule that accepts a peer by its listed key; nodes of different builds connect where they stand on one floor (§8), share what they share by hash, and a spawn or a compute carries to a peer the code it lacks (report §8.7).

The reasons are the decisions log's, [`docs/log/`](../docs/log/README.md).

## 11. The design

The rules of the guide follow from the five principles of report §0, which also says how Ernest stands to the runtime beneath it. [Why Ernest](why.md) argues the design the principles give, a claim at a time.

## 12. Answers to the exercises

**§1.5.** (a) compiles, and gives `main` the type `() -> String`: `Io.debug` returns its argument, and inference takes the body's type. It sends to standard error's process, and a function that only sends receives nothing, so its type names no mailbox. `ern run` refuses it, since an entry point is a function of no arguments that returns `Unit` (§7.1). (b) is refused when it is built: `: Unit` declares the result, and the body is a `String`. With `Io.println`, as §1 writes it, both compile to `() -> Unit`, and `ern run` runs both.

**§2.11.** (a) and (d) compile. Every constructor of `Reading` has `unit`, with one type, so `r.unit` reads it whichever built `r`.

(b) is refused: every constructor has `value`, but an `Int` in `Count` and a `Float` in `Ratio`, so the read would have no one type, `Reading has no field value of one type` (§2.4).

(c) is refused: `..r` would copy `value` from a `Ratio`, and `r` may be a `Count`, so `..` is allowed only on a type with one constructor.

(d) asks which constructor built `r`, and each clause binds `value` at its own constructor's type; a pattern may leave out the fields it does not need.

**§3.6.** `map2`'s inferred type is `((a) -> b receiving e, a, a) -> #(b, b) receiving e`. The call binds `a = Int`, `b = Unit`, and `e` to none: the function only sends, so it receives nothing, and nor does the call.

**§4.8.** (a) No. The deadline bounds only the caller's wait. The callee may still be computing, and may answer later; an answer that comes late is dropped, and the work the callee did is not undone.

(b) The counter answers: the relay sends the `Get` on with its reply, and the counter answers it as it answers any `Get`. With `answer(reply, 0)` after the `send` the program still compiles, and the reply is answered twice: the caller gets the answer that comes first, most likely the relay's `0`, since the counter answers only once it has taken the `Get`, and the other is dropped (§4.3). Nothing checks it, so a relay leaves the answer to the process it hands the reply to.

(c) The type gains `Reset(Reply(Int))`, and `count` the clause `Reset(reply) -> { answer(reply, total); count(0) }`. Without the clause the program still compiles. A `receive` takes the messages its clauses match and leaves the others in the mailbox (§4.4), so the `Reset` waits there for a clause that never comes: its caller's `Address.call` answers `None` at its deadline, and the counter goes on serving `Inc` and `Get`. A `match` must cover its type; a `receive` need not, and a protocol's new request is the programmer's to give a clause.

**§5.7.** (a) No. As written, pong prints before it answers, and `Io.println` returns once standard output has taken the line (report §12.1), so ping, which waits for the answer, cannot print its next line first. With the print below the `answer`, ping is free to print `ping 2` while pong has still to print `pong 3`. The two are two senders to standard output, and nothing orders them: the call did, and it has returned.

(b) `report` then receives, so it has a mailbox type of the result and the `Down`, and its wait has three clauses: the result; a `Down` with `Returned`, after which it waits on, since a worker that returned sent its result before it did; and any other `Down`, which says the worker died. Without the second, job 1 may print `job 1: 1` or that the worker died. The result comes from the worker and the `Down` from the runtime, two senders, so either may be received first (§5.1). Where the `Down` comes first, the wait answers though the worker did its work, and the result arrives afterwards, for the next wait to take. A run seldom shows it; the report promises no order. `Process.run` makes that wait once, and answers with one value.

**§6.7.** `main` faults with the cause `first of an empty list`, and since it is the entry process the program ends and `ern run` prints the fault, `Main.main faulted: first of an empty list` for a `main` in `main.ern`. To give the case to the caller, return `Optional(Int)`, as `List.get` does: `[] -> None`.

**§7.4.** (a) Yes. The boundary of an abstract type is its module, so every definition in `stack.ern` may name the constructor, a helper or a test included. `main.ern` writes `Stack.push(Stack.empty, 1)`: another module sees the type and its operations, never the constructor, so `Stack.Stack([1])` is refused.

(b) The two bags. A list's elements have one type. `hashed` is an `Operations(Set(Int), Int)` and `ordered` an `Operations(OrderedSet.Set(Int), Int)`: an operations record keeps the representation in its type, so the two records are of two types, and a list of both is refused. Both bags are a `Bag(Int)`, since a record of closures hides the representation in its functions.

(c) `fn firstTwo(list : List(a)) : List(a) needs a.compare = List.take(sorted(list), 2)`. It calls `sorted` at its own type variable, so it declares the requirement and passes on the member it is given. The call writes nothing: the compiler supplies `Int.compare`.

**§8.10.** The build stops at the service: `Peer.service names a service at Registry.Msg, which is bound to its node, since it holds a function` (§8.3). The registry's address is bound too, so no process on `foo` can be given it. The spawn names the service's binding instead, which on `foo` is `foo`'s own: `Peer.spawn("foo", fn() = send(Registry.registry, Registry.Register(fn(x) = x + 1)), 5000)`. The function may be written in any module: the spawn carries to `foo` what it lacks, and runs since `Registry.registry` has its value there (§8.1, report §8.7).

## 13. Reading further

The programs under [`examples/`](../examples/README.md) are complete, each larger than a section can hold, and [`examples/README.md`](../examples/README.md) lists them by topic, with what each shows.

Libraries and programs written in Ernest, each in a repository of its own, are listed in [`site/projects.md`](../site/projects.md).

For the language rules themselves, the report is the authority: [`report/language.md`](../report/language.md), the language, [`report/toolchain.md`](../report/toolchain.md), the toolchain, and [`report/library.md`](../report/library.md), the standard library. Appendix F glosses every technical term.

Why Ernest looks as it does is argued in [Why Ernest](why.md), and the questions a reader of this guide brings, from Gleam, from Erlang or from Unison, are answered in the [frequently asked questions](faq.md). Behind both stands [`docs/log/`](../docs/log/README.md), the dated record of the design decisions, with what was tried and rejected.
