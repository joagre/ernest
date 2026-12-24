<picture>
  <source media="(prefers-color-scheme: dark)"
          srcset="../assets/ernest-combined-dark.svg">
  <source media="(prefers-color-scheme: light)"
          srcset="../assets/ernest-combined-light.svg">
  <img src="../assets/ernest-combined-light.svg" alt="Ernest" width="256">
</picture>

# Programming in Ernest

This guide teaches Ernest to a programmer who has used a functional language. It assumes immutable values, sum types, pattern matching, functions as values and recursion, and shows only how Ernest writes them. It teaches processes and messages from the start, since their types are what is new. A reader who knows Erlang will recognize the model, and §10 says what carries over. A reader who knows Gleam finds in the [frequently asked questions](faq.md) how Ernest resembles Gleam. Nothing needs reading first.

Sections 1 to 8 each build on the ones before and end in an exercise, answered in §12. A complete program is shown whole, compiles as it is, and prints the output shown after it. The guide's tests run every such program. A fragment is part of the program around it. Where a process fails, `ern run` reports the failure in a line on standard error. The place of that line among the program's own lines may change from run to run. A program the compiler refuses is shown with what the compiler says. The report, in five files under [`report/`](../report/README.md), defines the language, and the guide points to it where a question turns on a detail.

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

Ernest is a functional language for concurrent programs, built on two ideas. A function computes a value from its arguments, and the compiler infers its type. A process runs a function and receives messages in its mailbox, and processes are how a program acts on the world. A function that receives says so in its type, and runs only in a process whose mailbox takes what the function receives. A process receives messages of one type, and the compiler checks every send against it. Every running program is a *node* (§8). A process started on another node brings its code along: nothing is installed there first. The other rules say where functions and processes meet: what a function may do in the process that runs it, and what may be sent to a process.

Before a program runs, the rules let the compiler find the mistakes that programs are prone to. Two such mistakes follow. Each is shown as a program and what `ern build`, the compiler, says about it.

**A message the process does not take.** The counter receives `CounterMsg`, so a `send` to the address that `spawn` returns takes a `CounterMsg` and nothing else.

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
message.ern:15:19: [type-mismatch] the argument does not fit send: expected CounterMsg, found String
14 |     let counter = spawn(fn() = count(0));
15 |     send(counter, "increment")
   |     ---- send : (Address(a), a) -> Unit
   |                   ^^^^^^^^^^^
```

An error in a module's source has this form: the position as `file:line:column`, the error code in brackets, the message, and the source with the error's span underlined with `^`. The error code names what the program did wrong, and report Appendix I lists the codes. A span the error depends on is underlined with `-` and labeled. Here the label is the type of `send`, whose two arguments must agree. `spawn`, `send`, `receive`, `Reply`, `answer` and `receiving` are taught in §1 to §4; here only the errors matter.

**A failure dropped.** `Fs.write` returns `Either(Io.Error, Unit)`, a value that is `Right(Unit)` or `Left(error)` (§2.7): the file was written, or the reason it was not. Its last argument, `1000`, is how many milliseconds the write may take. After that, `Fs.write` answers `Left(Io.Timeout)`. A statement in a block must be `Unit`, so a statement cannot drop the failure. `let _ = ...` discards the failure on purpose. A failure bound to a name the code never reads is not reported, since the compiler says nothing of what is merely unused.

```ernest-rejected
export fn main() : Unit = {
    Fs.write(Path("notes.txt"), String.toUtf8("buy milk"), 1000);
    Io.println("saved")
}
```

```console
$ ern build notes.ern
notes.ern:2:5: [discarded-value] this statement's value is discarded: expected Unit, found Either(Io.Error, Unit)
1 | export fn main() : Unit = {
2 |     Fs.write(Path("notes.txt"), String.toUtf8("buy milk"), 1000);
  |     ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  | = help: `let _ = ...` discards it on purpose
```

`Path` is a type of the prelude (§2.9) for a file's path, and its constructor wraps the text of the path.

These rules come from one design. [Why Ernest](why.md) argues for what Ernest adds to the parts it takes from Erlang, ML and Unison. The first refusal above shows a claim of Why Ernest at work: *The mailbox in the function's type*. The second is principle 3 of report §0: nothing is invisible, a failure least of all.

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

`ern` is the whole toolchain, and the first word after `ern` names the job. `ern build` compiles a `.ern` file to a compiled module, `.erc`. `ern run` loads it and the modules it uses, the standard library included, starts the runtime's processes, and calls `main`. §9 lists the options a program first needs, and `ern <job> --help` the rest.

### 1.1 What the line says

`fn` begins a function definition, and `export` makes it visible outside the module. `ern` runs the function `main` of the module it loads; `--main` names another (§7.1).

`: Unit` is the result type, written after the parameters as a parameter's type is written after its name. `Unit` is a type with one value, also written `Unit`. A function whose work is its effect returns `Unit`.

The program starts `main` in a process, the *entry process*. A function that receives messages says so after its result type, with `receiving` and the type it receives (§4.1). A function that only sends, as `main` does here through `Io.println`, says nothing. Types may also be left out, and the compiler infers them.

`Io.println` sends its text to the runtime's process for standard output. Only `Io` reaches that process: a process of the runtime is used through its module, never by `send`. `Io.printlnError` sends to standard error, so a program whose output another program reads can still report trouble. A program reaches the world in two ways: through a process of the runtime, and through `foreign fn` (§8).

`Io.debug(x)` prints `x` to standard error and returns `x`, so it wraps an expression in place: `let n = Io.debug(f(x))`. `Io.debug` writes `x` as its literal or construction where `x` has one. `Io.show(x)` is the text `Io.debug(x)` prints. The text of a number or a `Bool` is what the `toString` of its type gives, such as `Int.toString(3)`. `String.toInt` and its kin read that text back. In the shell (§1.2), `:type Io.debug` prints `(a) -> a needs a.show`, whose `needs` §7.3 explains.

### 1.2 The shell

`ern shell` starts a shell. An input is an expression, a declaration, a `let`, or a `use` (§9.3). Each input is checked and run when it is entered, or, where earlier inputs are still running, after them. An expression's value is printed with its type and kept as `it`. The inputs below use lists and functions, which §2 and §3 teach; here only the shell matters.

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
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

The first line names the release of `ern` and the number of the session, which counts the sessions a node has had. In a plain shell the number is 1 (§9.3). A value of type `Unit` prints nothing, so the last input shows only what it wrote. An error at the prompt is placed as `input n:line:column`, where `n` counts the inputs entered, commands included. A command begins with `:`. `:type e` prints the type of `e` without running it, `:doc List.sort` prints the documentation of `List.sort`, and `:help` lists the rest.

`ern shell hello.erc` starts the shell with the compiled module in scope as it was built, and with the module's `main` running beside the prompt. A `main` that reads lines, bytes or keys faults in the shell, so it is run with `ern run`. A module without `main` is put in scope with nothing running. `:load Hello` at the prompt compiles the module where its source has changed, says what it loaded and runs its top-level bindings, but no `main` (§9.3). The prompt sees a module's exported names; a private `fn` is tried by entering it at the prompt, or by exporting it.

A process faults when it meets an error it did not expect (§6.3). The shell reports such a fault at the prompt, with the place where the process was spawned. An input that itself faults is reported as `fault:` and its cause, with the trace of the fault beneath.

`Tab` completes the word before the cursor, and `Shift-Tab` shows what the name at the cursor is: its declaration and the first sentence of its documentation. §9.3 has the rest of the shell.

### 1.3 Reading input

A program's first input is its command line. `main` is the *entry point*, the function the program starts with, and takes no arguments. The words after the `.erc` file on the `ern run` line are `Os.arguments`, a list of strings. `Os.arguments` is a top-level binding and not a function, so it is written without parentheses, as `Os.workingDirectory` below is. The words on the `ern shell` line belong to the shell, and in the shell `Os.arguments` is the empty list, but in a shell attached to a running node (§9.2) it is the node's.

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

`Os.exit(status)` ends the program with that exit status. A program whose `main` returns exits with 0, and one whose entry process faults exits with 1. A variable of the environment is asked for by its name: `Os.getEnv("HOME")` answers `Some(dir)` where the home directory is set, and `None` where it is not, the two values of `Option` (§2.3). The directory the program was started in is `Os.workingDirectory`, and a relative path names a file under it.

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

Standard input is read as UTF-8, and a line that is not UTF-8 faults the process that read it. Input that is not text is read as bytes: `Io.read()` answers `Some(bytes)` with what has arrived, and `Io.write(bytes)` writes bytes to standard output as they are. Lines and bytes come from one stream, so a program can read a line and then the bytes after it. A program reads lines or single keys, not both. `Terminal.subscribe` gives keys as they are pressed. Where standard input is not a terminal, it answers `Left(Io.NotATerminal)`, so that the program can read lines instead (report §12.1).

### 1.4 A taste of the rest

A process started on another node is sent the code it lacks, and its address is used as any other address is (§8.1). [The tour](../tour/README.md) gives the whole picture in an evening. Its chapter 2 starts a counter from the shell on a node that holds none of the counter's code.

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

The scalar types follow, and with them `Bytes` and `Unit`. An `Int` is an integer of arbitrary precision, written `42`, or in another base `0xFF`, `0o644` and `0b1010`. An `_` between digits groups them: `1_000_000`. A `Float` is an IEEE 754 binary64 number, finite values only, written `3.14`. A `Char` is one Unicode scalar value, a code point other than a surrogate, written `'a'`.

A `String` is Unicode text, written `"hello"`; its escapes include `\n`, `\t`, `\\`, `\"` and `\u{1F600}` (report §2.5). A hole, `\{count}`, writes a value's text into the string: `"count is \{count} of \{total}"`. It holds the name of a value, qualified or not, or a field selected from one: `\{Config.port}`, `\{request.path}`. A hole writes a `String` as it is, and writes a `Char`, an `Int`, a `Float`, a `Bool` or a `Path` as the type's `toString` writes it. Any other value is first bound as text, `let text = Io.show(items)`, and the hole holds `text`. A hole does not fix its name's type, so a parameter it names is annotated: `fn greet(name : String) = "hello \{name}"`. `<>` joins two strings, `first <> last`. `Io.show` makes the text of any value, its literal or construction where it has one. A hole does no formatting. `String.padStart` lays text out in columns.

A `Bytes` is a sequence of octets, written between `<<` and `>>`, one octet per number: `<<0, 1, 2>>` (§8.7). A `Bool` is `true` or `false`; `&&` and `||` short-circuit, and `!` negates. `Unit` has one value, also called `Unit`.

A raw string, between backticks, is taken exactly as written, with no escapes and no hole, except that a line break in it is a line feed. It is the form for text full of backslashes or quotes, and for text over several lines. The shell prints a string as a `"..."` literal, so it shows the escapes that the raw string left out:

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
> let number = `\d+(\.\d+)?`
number : String
> number
"\\d+(\\.\\d+)?" : String
```

`Int` division `/` and remainder `%` by zero fault, and so does `Float` arithmetic whose result would not be finite. `Int.div` and `Int.rem` return `Option(Int)` instead. A fault ends the process. Where the process was started to restart, the fault restarts it instead (§6).

`Int` and `Float` are separate types, and nothing converts between them implicitly: `1 + 2.0` is a type error. Convert with `Int.toFloat`, or with `Float.round`, `Float.floor`, `Float.ceil`, or `Float.truncate`.

A comment runs from `//` to the end of its line, or from `/*` to its `*/`, and the second form nests. `<`, `<=`, `>` and `>=` compare two values of one type that has an order (§2.5). A `-` before an expression negates it, `-x`, and binds tighter than any binary operator. The table of report §2.6 gives the precedence of the binary operators.

### 2.2 Bindings and blocks

At the prompt, as in a block, `let` binds a name:

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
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

A name begins with a lowercase letter or `_`. These words are reserved and name nothing: `match`, `when`, `receive`, `after`, `as`, `or`, `if`, `then`, `else`, `fn`, `let`, `type`, `abstract`, `foreign`, `export`, `true` and `false`. None of them is a variable or a field, so a field for what JSON calls `type` takes another name, such as `kind`. Other words are reserved only where they stand, and are names everywhere else: `alias`, `use`, `derives`, `needs` and `receiving`. A few names mean something at one place alone (report §2.4):

- `compare` and `equality` after `derives`;
- `compare` and `negate` after the dot of a member's name, and those two and `show` after the dot of a requirement;
- a bitstring segment's specifiers, such as `size` and `utf8`, after its `:` or `-`.

**Top-level bindings.** A `let` at the top level, outside any `fn`, is a *top-level binding*, whose value is set once, before `main` starts. Its name is lowercase like any value's; an uppercase name is a type or a constructor. `export` makes it visible to other modules.

```ernest
let pi : Float = 3.14159265358979

let defaultPort : Int = 8080

export let helloBanner : String = "hello, world"
```

Top-level bindings whose initializers are not constants are evaluated before `main`, in the order their references need. Where the references give no order, they are evaluated in the order the module declares them. A cycle among them is an error (report §4.6, §8.5).

A *constant* is a literal, a negated number literal, a constructor of no fields, or a constructor, a tuple or a list of constants. The three initializers above are constants. A top-level binding whose initializer is a constant is not evaluated: it has its value from the program's start. §8.1 says what such a binding gives a function run on another node.

An initializer may do more than compute. A top-level `let` that holds a process's address is a *service binding*. §6.5 teaches such initializers and service bindings, once §4 has taught processes.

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

The compiler checks that clauses cover every case; a missing case is a type error. A clause that can never match is a type error too, because the clauses above it take every value it would take: after `North -> South`, a second `North -> ...` is never reached.

Constructors can carry data. `Option(a)` is the standard example:

```ernest-prelude
type Option(a) = None | Some(a)
```

`Option(a)` takes a type parameter `a`. `None` carries nothing; `Some(a)` carries one value of type `a`. So `Some(5) : Option(Int)` and `None : Option(a)` for any `a`.

A constructor has one of three shapes. A constructor of no fields, `None` or `North`, is an ordinary value, named where it is used. A constructor of one positional field, `Some(a)`, carries one value, and is also a function, `(a) -> Option(a)`, which can be passed: `List.map(xs, Some)`. A constructor takes one positional value or named fields, so several values without names go in a tuple: `Point(#(Int, Int))`, where `#(Int, Int)` is a tuple type (§2.5). A constructor of named fields, `Person(name : String, age : Int)`, takes its fields by name, `Person(name = "Alice", age = 30)`, and is no function value.

A wrapper, `type Word = Word(String)`, holds a string in a new type: a `String` is no `Word`, and a function that takes a `Word` takes no `String`. A type that is long to write is named by an alias, `type alias Counts = Map(String, Int)`: `Counts` is `Map(String, Int)` wherever it is written, and the compiler prints `Map(String, Int)`. `type Word = String` is refused, since it would declare a nullary constructor named `String`. The help line of the error writes the alias form and the wrapper form (report §3.1, §3.12).

### 2.4 Named fields, selection, and `..` update

For constructors that carry several things, name each field. Ernest uses `:` for types (`name : String`, and a function's result, `fn age() : Int`) and `=` for values (`name = "Alice"`); `->` stands in a function type, `(Int) -> Int`:

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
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

`older.age` reads one field. A type with several constructors has a field only where every constructor has the field, with the same type in each. In `type Shape = Dot(at : Point) | Circle(at : Point, radius : Int)`, `s.at` reads the point of any shape. `s.radius` is refused, since a `Dot` has no radius, and a `match` reads the radius instead. Outside its module, an abstract type's fields cannot be read (§7.2).

`..alice` copies the fields not listed, and `age = 31` overrides one. `..` works on a type with one constructor, since otherwise the value might have been built by another constructor. `alice` is unchanged; `older` is a second `Person` value.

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

`stats.indexed = 1` writes the path once, and means `stats = Stats(..pool.stats, indexed = 1)`. `pool` is evaluated once, and each type along the path must have one constructor (report §5.6).

Where a field's value is the value of the same name in scope, the field is written once, `=name` for `name = name`. Such a field is a *pun*, and one construction may mix puns with the other forms:

```console
> let name = "Bob"
name : String
> Person(=name, age = 40)
Person(name = "Bob", age = 40) : Person
> Person(..alice, =name)
Person(name = "Bob", age = 30) : Person
```

A pun names a field, so a constructor with one positional field takes no pun: `Some(=x)` is refused with `Some has one positional field` and the help ``write `Some(x)` ``.

The fields may be given in any order, and are evaluated in the order written; a value prints them in the order the type declares them.

### 2.5 Lists, tuples, maps, sets

**Lists** are `List(a)`, with `[]` for the empty list and `::`, right-associative, to add an element in front; `<>` joins two lists, as it joins two strings. **Tuples** are `#(...)`, of fixed size and positional. **Maps and sets** have no literal syntax and are built with functions. In the session, `|>` passes a value on as the first argument (§2.8), and `fn(v) = ...` is a function written in place (§3.2):

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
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
Some(1) : Option(Int)
> Map.update(scores, "a", fn(score) = Option.withDefault(score, 0) + 1)
Map.fromList([#("a", 2), #("b", 2)]) : Map(String, Int)
> Set.fromList([1, 2, 3])
Set.fromList([1, 2, 3]) : Set(Int)
```

`Map.update` sees the entry as an `Option`, present or not, and stores what the function returns: the counting idiom in one call.

**Equality and order.** Map keys and set elements need equality. `==` and `!=` are defined on every type except these:

- a function type;
- the type of an address or of a reply, the `Reply` an answer goes back on (§4.3);
- another module's abstract type that derives neither `equality` nor `compare` (§7.2);
- a type that holds one of these in a field, as a tuple's component, or as an argument of a built-in or a foreign type.

On a value of a foreign type (§8.5), such as `Foreign.Term`, `==` is the runtime's exact equality (report §3.10). A map keyed by addresses is a type error at its first operation, since an address has no equality. Key it instead by the identity of the process behind each address, a `Process`, which `Process.fromAddress` gives (§5.2).

The compiler infers which type variables need equality, and a printed type marks each with `=`: `fn equal(a, b) = a == b` prints as `equal : (a=, a=) -> Bool`. An annotation writes no mark. The one mark a program writes is `=` on a type variable of a foreign declaration, since the compiler cannot see what the Erlang code compares (§8.5).

Ordering is separate: `a < b` asks the type's `compare`, which answers an `Ordering`: `Less`, `Equal`, or `Greater`. `Int`, `Float`, `String`, `Char` and `Bool` have an order, with `false` before `true`. `Option` and `Either` have an order where their element types do, `None` before `Some` and `Left` before `Right`. A tuple has an order where every component's type has one, and a list has an order where its element type has one. Both compare component by component from the left, and a shorter list comes before a longer list that begins with it. `Path`, `Bytes`, `Map` and `Set` have none. A type a program declares gets one by `derives compare` on its declaration (§7.3), or by declaring `compare` in its module.

`compare(a, b)` is the function form of `<`, and answers the `Ordering` itself. A type's *members* are the functions declared under its name in its own module, so a function named `Rank.compare` is a member of the type `Rank` (§7.2). A program declares a `compare` member for an order that `derives compare` does not give. Here `Rank` orders its numbers in reverse, so rank 1 is the highest:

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

In the body, `compare` compares the two `Int`s by `Int`'s order, with the right one first. `compare` and `>` choose by the type of their operands. A program reaches `Rank.compare` through `compare` and `>`: no expression may name the member itself.

A set that keeps its elements in the order of their `compare` is `OrderedSet`, and a map that keeps its keys in order is `OrderedMap`. §7.3 writes code once over both kinds of set. `Set` is the prelude's type, so a program writes the `Set` type of the module `OrderedSet` with the module's name: `OrderedSet.Set`.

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

A name appears at most once in a pattern. A pattern of a constructor with named fields may leave out the fields it does not need. With `type Shape = Rectangle(width : Int, height : Int)`, `Rectangle(width = w)` binds one field, and `Rectangle()` matches any. A field bound to a variable of its own name is a pun here too, `Rectangle(=width)` for `Rectangle(width = width)`, which binds `width` (§2.4).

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

Patterns joined by `or` work the same in `receive`, the `match` over a process's messages (§4.1). `Some(x) or None -> x` is a type error, since `None` binds no `x`.

`as` binds the whole value beside its parts: `Some(x) as present` binds `x` to the payload and `present` to the whole `Option`. A pattern may stand in parentheses, which is how `as` names a list's first element: `(Some(x) as first) :: rest`.

To compare a value with a variable already bound, use a guard, `when` and a condition after the pattern:

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
> let x = 3
x : Int
> match 3 { n when n == x -> "same as x" | _ -> "different" }
"same as x" : String
```

A guard is a `Bool` expression that receives nothing. A guard after `or` alternatives sees the variables they share, as the guard in `step` does. A guard that is `false` passes to the next clause, and a guard that faults makes the process fault. The compiler reads no guard when it checks clauses for redundancy or coverage: a guarded clause does not count toward coverage, so a `match` with guards usually ends in an unguarded clause.

A `let` and a parameter need an *irrefutable* pattern, one that cannot fail to match. Such a pattern is a name, `_`, a tuple of irrefutable patterns, the only constructor of its type with irrefutable fields, or an irrefutable pattern with `as`:

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
> let #(x, y) = #(3, 4)
x : Int
y : Int
> let #(Some(a), b) = #(Some(1), 2)
input 2:1:1: [refutable-let] a `let` pattern must be irrefutable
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

`<-` short-circuits on `Option`, which is `None | Some(a)`, or on `Either(e, a)`, which is `Left(e) | Right(a)` (report §5.5).

In an `Option` chain each step that answers `None` ends the block with `None`:

```ernest
fn parseAndAdd(leftText : String, rightText : String) : Option(Int) = {
    let left <- String.toInt(leftText);
    let right <- String.toInt(rightText);
    Some(left + right)
}
```

If `String.toInt(leftText)` returns `None`, the whole block evaluates to `None`; the rest is skipped. `parseAndAdd("2", "3")` returns `Some(5)`; `parseAndAdd("2", "oops")` returns `None`.

An Either chain uses `Left(e)` to short-circuit and `Right(v)` to bind and continue:

```ernest
fn positiveInt(text : String) : Either(String, Int) = {
    let number <- Either.fromOption(String.toInt(text), "not an integer");
    if number > 0 then Right(number) else Left("not positive")
}
```

- `positiveInt("3")` → `Right(3)`.
- `positiveInt("oops")` → `Left("not an integer")`: `String.toInt` returned `None`, which `Either.fromOption` turned into a `Left`, and the chain stopped.
- `positiveInt("0")` → `Left("not positive")`: the parse succeeded, and the `if` refused the value.

At the prompt, the inputs that follow a `let p <- e` stand for the rest of its block. `let p <- e` binds what is inside a `Some` or a `Right`. A `None` or a `Left` is shown and kept as `it`, like the value of an expression, and no name of the pattern is bound:

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
> let n <- String.toInt("42")
n : Int
> let m <- String.toInt("forty-two")
None : Option(Int)
```

A block is an `Option` chain or an `Either` chain, never both. `List.tryMap(xs, f)`, `List.tryFold(xs, acc, f)` and `List.tryForEach(xs, f)` run `f`, a step that can fail, on every element of a list, and stop at the first `Left`. An `Option` step is made an `Either` step first, by `Either.fromOption`.

### 2.8 The pipe operator `|>`

`|>` passes a value on from left to right, as the first argument of the call after it. The standard library's functions take their subject as the first argument (§2.9):

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
> "abc" |> String.toList |> List.reverse |> String.fromList
"cba" : String
```

`x |> f` is `f(x)`, and `x |> f(a, b)` is `f(x, a, b)`: the pipe inserts the first argument. A lambda is parenthesized, `x |> (fn(y) = y + 1)`, since its body would take in a `|>` after it (§3.2). Report §5.7 has the other corners.

### 2.9 The standard library

The standard library is a module per type, `List`, `Map`, `Set`, `String`, `Char`, `Bytes`, `Bool`, `Int`, `Float`, `Option`, `Either`, `Path`, and the rest that report Appendix E lists, such as `Random`. Beside them stand the system modules `Io`, `Clock`, `Terminal`, `Fs`, `Tcp`, and `Os`. Through them a program uses the runtime's *system processes*, which the runtime starts for a program, such as the processes for standard output and for the clock. The library is always on the load path, where a program's compiled modules are found (§9.1).

A data format, a protocol and a pattern language each belong to a library outside the standard library, as regular expressions belong to `Regex`. Admission rule 2 of report Appendix E.0 gives a published specification to a library. The toolchain has libraries of its own, `Ansi`, `Base64`, `Crypto`, `Ets`, `Json`, `Markdown`, `Proxy`, `Regex`, `Time`, `Uri` and `Utilization` (report Appendix G). A program names a toolchain library with no `--load-path` (§9.1), and the shell takes such a library by `:load`. Any other library is a package (§9.6). Mathematics over collections of floats, such as statistics, matrices and numerical methods, belongs to a library too.

The *prelude* holds the names every module may use without a module's name before them, such as `Some`, `Left`, `spawn` and `send` (report §9). In the shell, `:browse Prelude` lists its types whole with their constructors, its functions with their types, and each type's members; `:doc Option` shows a type's declaration with its documentation. Two functions of the prelude stand under its type `Address`, `Address.call` and `Address.callForever` (§4.5), and `:browse Address` lists them too. A third, `Io.show`, stands under `Io`. The library's rules let a reader guess a name before looking it up (report Appendix E.0):

- **One verb per operation on each kind of type.** `Map.get(m, k)` and `List.get(xs, 0)`. `remove` takes the key, `Map.remove(m, k)`, and `List.removeAt(xs, 0)` removes from a list by index. `size`, `isEmpty`, `contains`, `put`, `map`, `filter`, `fold`, `forEach`, `find`, `fromList` and `toList` stand on each container they apply to. An `Option` and an `Either` are no containers: each has `map`, `andThen`, `withDefault` and `forEach`, and a `match` does the rest. Where the container has an order, as a list has, `foldLeft` stands in place of `fold`. A kind has its own verb where its operation differs: the next step of an `Option` or an `Either` is `andThen`, and the next step of a list is `flatMap`. With the identity, `List.flatMap(lists, fn(list) = list)`, it joins a list of lists, after a `tryMap` as after a `map`; no type has a `flatten`.
- **Subject first, callbacks last**, so the pipe works: `xs |> List.foldLeft(0, fn(acc, x) = acc + x)`.
- **A conversion is named by the other type.** Where one type is built from the other, or the other encodes it, the module of the first type holds both directions: `String.fromList` and `String.toList`, `Bytes.toHex` and `Bytes.fromHex`. Any other conversion is a `toX` in the module of its argument: `String.toInt`, `Int.toString`.
- **A partial operation returns `Option`; one with a cause returns `Either`.** `List.get` and `String.toInt` return `Option`, `Fs.read` returns `Either(Io.Error, Bytes)`. A program turns an `Io.Error` into text with `Io.errorText`, which gives `"no such file or directory"` for `Io.NotFound`. A program may instead write its own text for the cases it cares about, by a `match` over the constructors of `Io.Error`, and leave the rest to `Io.errorText`. `Io.Error` is no prelude type, so its constructors are written with the module's name, `Io.Timeout`, `Io.NotFound`, in a pattern as in an expression.
- **A function that waits takes a timeout in milliseconds, last**, and may answer `Left(Io.Timeout)`: `Fs.read(path, 5000)`. `Io.Timeout` is an `Io.Error` whichever module answers it, `Peer.find` (§8.2) too. A wait on a file, a socket, a peer or a program the runtime started takes a timeout, since each can hang unseen. A wait with no end in view has a form that takes no timeout and says so in its name: `Tcp.acceptForever`, `Tcp.readForever`, `Tcp.readLineForever` and `Os.readForever` (§8.8, §8.9).

  The functions that wait on the program's own streams take no timeout: `Io.readLine`, `Io.read`, `Io.print`, `Io.println`, `Io.write` and their standard-error forms, and the functions of `Terminal` that wait on those streams. A read that fails faults the process that asked, and a stream that cannot be written ends the program (report §7.4, §12.1).
- **A `String` is text, not a list.** Its length and positions count what a reader sees as letters, which `String.graphemes` gives one by one; `String.toList` gives its `Char`s.

A function's entry in report Appendix E says what its type does not: `List.sort` is stable, and `Map.toList` has no order. In the shell, `:doc List.sort` prints the function's documentation, which says so too. `:browse Fs` lists a module's types whole and its functions with their types. `:browse` alone lists, one to a line, the modules in scope, `Prelude` and `Address`. `:doc Fs.Entry` shows the declaration of a type with its documentation and the documentation of its fields.

### 2.10 A word counter, by hand

Sections 2 to 5 build one program, a word counter, a stage in each. The first stage works with values at the prompt: a text, its words, and a count kept in a map.

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
> let text = "the cat and the hat"
text : String
> let words = String.words(text)
words : List(String)
> words
["the", "cat", "and", "the", "hat"] : List(String)
> let counts = Map.update(Map.empty, "the", fn(count) = Option.withDefault(count, 0) + 1)
counts : Map(String, Int)
> Map.update(counts, "the", fn(count) = Option.withDefault(count, 0) + 1)
Map.fromList([#("the", 2)]) : Map(String, Int)
```

`Map.update` counts a word: a word not yet in the map is `None`, and its count starts at 0. Counting every word is a fold over the list with a function, which §3 teaches.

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

A function body is a single expression, as `value * 2` is, or a block. Arguments evaluate strict left-to-right before the call. Top-level declarations stand in any order, so a function may call one declared below it (report §4.5).

Function arity is fixed and part of the type. `hypotenuseSquared(3, 4)` is `25`. `hypotenuseSquared(3)` is a type error, not a partially applied function. To make a unary version, write a lambda: `fn(b) = hypotenuseSquared(3, b)`.

A block may declare a `fn` of its own, `{ fn square(n : Int) : Int = n * n; square(3) }`. It is visible in the whole block, but may be used only after the `let`s it reads (report §5.4).

### 3.2 Lambdas and closures

A lambda, `fn(x) = ...`, is a function written where it is used, with no name of its own:

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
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

A lambda's body extends as far as the text allows, so it takes in a `|>` after it. A lambda before a pipe is therefore parenthesized (§2.8). A body that is a block or a `match`, `fn() = { ... }` or `fn(x) = match x { ... }`, runs to its closing `}`. Report §5.3 and Appendix A say where else it ends.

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
twice.ern:2:5: [undetermined-type] the operand type of `+` is not determined
1 | fn twice(value) =
2 |     value + value
  |     ^^^^^^^^^^^^^
  | = help: annotate the parameter, `value : ...`
```

Without a source that fixes the type, `value + value` is a type error, and `(value : Int)` or `(value : Float)` fixes it. A field read is the same: `fn age(person) = person.age` is refused until `person : Person` says whose field it is. Once the type is fixed, `+` is the `+` of that type: `Int.+` for an `Int`, and `Distance.+` for a user type that declares `+` as a member, `fn Distance.+` (report §4.8). A member is no value (§7.2), so where a function is wanted, a lambda passes the operation: `List.foldLeft(xs, 0, fn(sum, x) = sum + x)`.

**What is polymorphic.** A polymorphic name may be used at one type here and at another there.

- A `fn` is polymorphic.
- A top-level `let` is polymorphic where its initializer is a value, as in `let empty = []`. A value here is a literal, a negated number literal, a name, a lambda, a tuple or a list of values, a list built with `::` from values, or a constructor applied to values.
- A top-level `let` whose initializer is no value, such as a call or an `if`, is polymorphic where its type holds no function, foreign value, address, reply or abstract type of another module (§7.2). `let empty = fresh()` is polymorphic where the module declares the type `Stack` and `fresh` is a function of this module that answers `Stack([])`, a `Stack(a)`. `let shared = spawn(...)`, an address, is not (report §4.6).
- A `let` in a block is polymorphic only where it binds a lambda. Any other `let` in a block has one type.
- A lambda that a `let` binds is typed at its `let`, before the call that holds the `let` is typed. Inside a callback, `let add = fn(n) = n + size` does not yet know the type of the callback's `size`. So `List.map([1, 2], fn(size) = { let add = fn(n) = n + size; add(1) })` is refused, ``the operand type of `+` is not determined``. `fn(n : Int)` states that type.

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
> { let pair = fn(x) = #(x, x); #(pair(1), pair("a")) }
#(#(1, 1), #("a", "a")) : #(#(Int, Int), #(String, String))
> { let one = List.take; #(one([1, 2], 1), one(["a"], 1)) }
input 2:1:46: [type-mismatch] the argument does not fit one: expected List(Int), found List(String)
1 | { let one = List.take; #(one([1, 2], 1), one(["a"], 1)) }
  |                                          --- one : (List(Int), Int) -> List(Int)
  |                                              ^^^^^
  | = help: the types differ at Int and String
```

`pair` binds a lambda and is used at `Int` and at `String`. `one` binds another function's value, so its first use settles its type, and the second is refused.

**A type nothing settles.** After `let xs = []` in a block, the element type of `xs` is settled by an annotation, by a later use in the block, or by `xs` reaching the block's result. Where nothing settles the element type, the type stays open and the block compiles. A use such as `List.size(xs)` does not settle it.

A top-level `let` that is not polymorphic, and a `let` at the prompt, must have their types settled, by an annotation where nothing else settles them:

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
> let xs = []
input 1:1:1: [unsettled-binding] the type of xs is not determined by this input; it is List(a)
1 | let xs = []
  | ^^^^^^^^^^^
  | = help: bind it with an annotation that settles the variable, as in `let xs : List(Int) = []`, or declare a function with `fn`
> let xs : List(Int) = []
xs : List(Int)
```

An expression at the prompt whose type stays open is run, and the shell shows the open type and leaves `it` unchanged:

```console
> List.reverse([])
[] : List(a)
`it` is unchanged: this input did not determine the type of its value
```

### 3.4 Higher-order functions and effect variables

A function whose type has `receiving M` receives messages of the type `M`. One whose type has no `receiving` receives nothing and runs in any process. Either may send, spawn, print, or call another process (§4).

A function that calls a function it is given receives what the given function receives:

```ernest
fn apply(f, x) =
    f(x)
```

The inferred type is `((a) -> b receiving e, a) -> b receiving e`. The `e` is an *effect variable*: it stands for the mailbox type of the process the function runs in, or for none. Through `e`, `apply` receives what the function it is given receives, and `apply(f, x)` receives nothing when `f` receives nothing. In a printed type, the letters of the variables, `e`, `m` and `n`, are names only. With its types written out, `apply` is `fn apply(f : (a) -> b receiving e, x : a) : b receiving e = f(x)`. `List.map`, `List.forEach`, and every other function of the standard library that calls a function it takes are the same.

An annotation that leaves the effect out narrows the function. A function type without `receiving` receives nothing, so a parameter `f : (a) -> b` takes only a function that receives nothing. A callback's annotation writes `receiving e`, as every callback annotation of the standard library does.

Where the type of a top-level `let` leaves the effect variable of a function type open, the `let` settles that variable as none. With `fn twice(f) = #(f, f)`, `let p = twice(fn(x : Int) = x)` is `#((Int) -> Int, (Int) -> Int)`. An effect variable that stays open as a type argument settles as `Never` (§4.2, report §4.6).

Where a function's result is itself a function, a `receiving` written after it belongs to the result: `fn later() : () -> Unit receiving e` answers a function that receives, and `later` receives nothing. For the declared function itself to receive, its result type stands in parentheses: `fn first() : (() -> Unit) receiving e` receives, and answers a function that receives nothing. A printed type puts the parentheses the same way (report §3.4).

### 3.5 The word counter as functions

The counter becomes functions in a file of its own. A file is a module named after the file, so code outside `words.ern` names its functions `Words.count` and the rest (§7.1).

```ernest
// words.ern
type alias Counts = Map(String, Int)

export fn words(text : String) : List(String) =
    String.words(String.toLower(text))

export fn count(text : String) : Counts =
    words(text) |> List.foldLeft(Map.empty, fn(counts, w) = add(counts, w, 1))

export fn add(counts : Counts, word : String, amount : Int) : Counts =
    Map.update(counts, word, fn(old) = Option.withDefault(old, 0) + amount)

export fn top(counts : Counts, limit : Int) : List(#(String, Int)) =
    Map.toList(counts) |> List.sortBy(fn(#(word, count)) = #(-count, word)) |> List.take(limit)
```

`Counts` is the alias of §2.3, and the shell prints the type it names. `words` lowers the text and splits it at its whitespace. `count` folds the words into a map with `add`. `top` sorts the pairs by count, most first and by word where counts are equal, and keeps `limit` of them.

`List.sortBy` orders the pairs by a key, which the lambda makes of each pair. The lambda's parameter is a pattern that takes the pair apart. The key is a tuple of the count made negative and the word, so that the larger count comes first. Where each component's type has an order, a tuple is ordered component by component from the left, as a list is, so the word decides between equal counts.

A list is sorted in descending order by reversing a sort, `List.reverse(List.sort(list))`. In a tuple after the key compared first, a key that cannot be negated, such as a string, is wrapped in a type with a `compare` of its own, as `Rank` is in §2.5. `ern shell words.erc` puts the module in scope (§1.2):

```console
$ ern build words.ern
$ ern shell words.erc
Ernest 0.16.1, session 1. :help for help.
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

What type does the compiler infer for `map2`? With `address : Address(Int)`, what does the call `map2(fn(n) = send(address, n), 1, 2)` bind `a`, `b` and `e` to?

## 4. Run a protocol

A process holds state, receives messages, and answers requests. This section builds a counter.

### 4.1 Message type and receive loop

A process's function is a loop over its messages, and its mailbox takes one type, here a counter's message type:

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

`send(counter, Inc(5))` puts `Inc(5)` in the mailbox of the process at `counter` and returns at once, without waiting for it to be received. A send to a process on another node waits only where 1 MB or more is queued for that node, its own message included (§8.2). `self()` is the address of the process that calls it, so a parent that gives its own address to a child takes the address before the spawn: `let me = self(); spawn(fn() = child(me))`.

A `Reply(Int)` is where an answer goes. The process that asks gets a reply from `Address.call`, which puts the reply in the request and waits for the answer (§4.5). The process that receives the request answers it with `answer(reply, total)`.

**What receives.** A function whose type has `receiving M` involves the mailbox of the process it runs in, a mailbox of type `M`. It does one of four things. It takes a message in a `receive`. It answers the process's own address, an `Address(M)`, as `self` does. It asks for a message to be delivered into the mailbox, as `monitor` does. Or it calls a function that does one of these (report §6.1). A function that calls `self` and keeps the address to itself may receive nothing, and §5.5 says when.

A `receive` moved into a helper therefore changes the type of each function that calls it, up to `main` or the function a `spawn` runs. To leave the callers' types as they were, a wait runs in a process of its own (§4.5).

An effect variable that also appears inside `Address`, as in `self : () -> Address(m) receiving m`, stands for a mailbox type only, since an address needs one. The `Address(m)` shows that `m` is never none, and a printed type puts no other mark on `m`, such as the `+` of §4.4.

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

When `main` returns, or its process ends in any other way, the program ends. Every process on the node ends with the reason `ProgramEnd`, one of the reasons a `Down` carries (§5.2) and not a fault. Output still on its way is written before the program ends. A termination signal from outside ends a program the same way. So does a hangup signal, for a program run without `--config-dir`, a node's configuration directory (§8.1). A node started with `--config-dir` takes a hangup as a reload (§9.2). The terminal's interrupt ends a program at once, and output still on its way may be lost. A program that reads the terminal's keys is given the interrupt as a key instead (report §8.6, §12.1).

**A process that receives nothing.** A process with no `receive` has nothing in it that says what its mailbox takes. The type of `spawn` ties the function it runs to the address it returns: the function is a `() -> Unit receiving n`, and the address an `Address(n)`. A function that receives nothing fits wherever one with a mailbox type is expected, so it is spawned as any other. The definition that the spawn is written in fixes `n`:

- The first `send` to the address fixes it: in `{ let worker = spawn(fn() = Unit); send(worker, 5); worker }`, `worker` is an `Address(Int)`.
- A call of the definition fixes `n` where `n` stands in a parameter's type: `fn start(f) = spawn(f)` is an `(() -> Unit receiving n) -> Address(n)`, and `start(fn() = count(0))` an `Address(CounterMsg)`.
- The process the definition runs in fixes `n` where `n` is the definition's own mailbox type. `fn standIn(here : Bool) = if here then self() else spawn(fn() = Unit)` is a `(Bool) -> Address(a) receiving a`, and a call of `standIn` in the counter answers an `Address(CounterMsg)`.

Where nothing fixes it by the end of that definition, or of the input at the prompt, the process receives nothing and its mailbox type is `Never`. The same rule holds for every process: one spawned here, one spawned on a peer (§8.1), and `main`. The address of a process whose mailbox type is `Never` is an `Address(Never)`, to which nothing can be sent:

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
> let worker = spawn(fn() = Unit)
worker : Address(Never)
```

### 4.3 A reply

A `Reply` in a message type says that whoever sends the message waits for an answer, and for what: a `Get(Reply(Int))` is answered with an `Int`. `answer(reply, v)` is the one operation on a reply: it sends `v` to the caller waiting on it, by a way private to the call and never through the caller's typed mailbox. A second answer to a reply is dropped, and so is an answer that comes after the caller stopped waiting (report §6.6).

A reply is a value. A server that cannot answer yet keeps the reply until it can. It keeps the reply as it keeps any other value: in a parameter of its loop, in a list, a map or a message, or captured by a lambda. The queue of §4.5 keeps the replies of its waiting callers in a list.

### 4.4 Selective receive and `after`

`receive` takes the first message that matches a clause and leaves the others in the mailbox for later. Unlike `match`, it need not cover every case, but a clause that can never match is still an error.

```ernest
type Inbox = Data(Int) | Woke

fn waitForData() : Option(Int) receiving Inbox =
    receive {
        Data(n) -> Some(n)
      | after 1000 -> None
    }
```

`after 1000` gives up after 1000 milliseconds with no matching message. `after 0` looks without waiting. The time is an `Int` expression. Without `after`, the process waits for as long as it takes. The `after` clause comes last, after every pattern clause.

If a `Woke` is already in the mailbox, `waitForData` leaves it there and waits for a `Data`; a later `receive` can take the `Woke`.

A guard in `receive` is narrower than one in `match`, since it chooses a message before taking it. It compares and tests only what is already at hand: the variables in scope, a field of one, `s.at`, a top-level `let`, literals and nullary constructors. It joins these with `!`, `&&` and `||`, and calls nothing (report §6.3). For more, receive the message and `match` it. A `match` after the `receive` makes a different program: the message is already out of the mailbox, where a guard that does not hold would have left it for a later `receive`.

**A timed wait.** A `receive` has a pattern clause and always receives. One with an `after` clause alone is refused, and the error names `Clock.sleep` (report §6.3). A function receiving `Never` writes no `receive` (report §6.8). A wait for a time alone is `Clock.sleep(ms)`, which takes no message. Where nothing else in a function that sleeps fixes a mailbox type, the function receives nothing. Any function can call `Clock.sleep`, and so can an initializer.

**A receive that takes anything.** A `receive` whose pattern is a wildcard, or a variable whose type nothing else fixes, takes a message of whatever type the mailbox holds. The function that holds such a `receive` receives at its caller's mailbox type, and its effect variable is *process-only*: a mailbox type, never none. A printed type marks such a variable with `+`, as in `receiving e+`, unless an `Address` in the type already shows that the variable is process-only (report §3.9). Written out, such a function carries `receiving e`, and so does every function that calls it:

```ernest
fn skip() : Unit receiving e =
    receive {
        _ -> Unit
    }

fn rest() : Unit receiving e =
    skip()
```

`skip` prints as `skip : () -> Unit receiving e+`. A caller written `fn rest() : Unit = skip()` is refused with `skip needs a mailbox, and rest receives nothing`. A top-level `let` whose type leaves a process-only variable unsettled is refused until an annotation settles it (§3.3). A field read or an operator on a message whose type nothing fixes is refused, and the error asks for the function's mailbox type, `receiving M`.

### 4.5 `Address.call`

`Address.call` sends a request and waits for its answer:

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
> :type Address.call
Address.call : (Address(m), (Reply(a)) -> m, Int) -> Option(a)
```

`Address.call(counter, Get, 1000)` makes a fresh `Reply` and gives it to the function that builds the request, here `Get`, a positional constructor and so a function (§2.3). It sends the request to `counter` and waits up to 1000 ms. A request that carries more than its reply is built by a lambda: `fn(reply) = Add(amount = 5, =reply)`. A request called from many places is built by a function of its own, `fn add(amount) = fn(reply) = Add(=amount, =reply)`, and each call is `Address.call(counter, add(5), 1000)`.

The call returns `Some(v)` for an answer and `None` for none. `None` does not cancel the work: the callee, the process called, may still be computing, so a request that changes state and is sent again may change it twice. A late answer never reaches the caller's mailbox, so `Address.call` works whatever that mailbox's type is (report §6.6).

`Address.callForever` waits without a deadline and returns the answer itself. When the callee ends or restarts before it answers, either call ends at once: `Address.call` returns `None`, and `Address.callForever` faults its caller. A callee that faulted passes its cause, the text that says what went wrong, to the caller unchanged (§6.3). Otherwise the cause of the caller's fault says how the callee ended:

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

A `Put` answers the first caller waiting, and a `Take` answers at once or keeps its reply in the list. A `main` that asks before it puts cannot make the call itself, since the answer comes only after the `Put`, which `main` sends. So a helper process makes the call and sends the answer on to `main` as `Took(item)`, and `main` puts the item and waits for `Took`. A process that must keep receiving while an answer is on its way makes the call from such a helper, and a process with nothing else to do makes the call itself.

A kept reply outlives a caller that ends. `Process.fromReply(reply)` is the caller's `Process`, the identity of a process (§5.2), which the server may monitor to drop the reply of a caller that has ended.

**A library that waits.** A function that receives is tied to the mailbox type of the process it runs in. So a function that must wait on messages of its own, from whatever process calls it, runs in a process of its own. `Process.run(f)` runs `f` in a process with the mailbox type of `f`, and answers the value `f` returns or how the process ended, a `Reason` (§5.2). The caller's mailbox is left as it was. `first` asks every server at once, through one helper per server, which makes the call and sends home what the call answered. It answers the first `Some`, or `None` once every helper has answered `None`:

```ernest
// ask.ern
type AskingMsg(a) = Answered(Option(a))

export fn first(servers : List(Address(m)), request : (Reply(a)) -> m, ms : Int) : Option(a) =
    match Process.run(fn() = asking(servers, request, ms)) {
        Right(found) -> found
      | Left(reason) -> fault("the asking ended: " <> Io.show(reason))
    }

fn asking(servers : List(Address(m)),
          request : (Reply(a)) -> m,
          ms : Int) : Option(a) receiving AskingMsg(a) = {
    let me = self();
    List.forEach(servers, fn(server) = {
        let _ = spawn(fn() = send(me, Answered(Address.call(server, request, ms))));
        Unit
    });
    firstAnswer(List.size(servers))
}

// Each helper sends one message, so the wait ends at the first `Some`, or
// once every helper has been heard from.
fn firstAnswer(left : Int) : Option(a) receiving AskingMsg(a) =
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

`AskingMsg` belongs to the library and stays private: the caller sees `first`'s signature and nothing of how it waits. `asking` receives an `AskingMsg(a)`, and `first`, which runs it in a process of its own, receives nothing. The helpers' answers end the wait in `firstAnswer`, which needs no deadline of its own, since each call has `ms`. The answers that come after the first `Some` wait in the mailbox of the process that `Process.run` started. That process takes them with it as it ends, so the caller's mailbox never sees them. A helper whose call ends later sends to a process that has ended, and that process drops the message (report §6.2). Where `asking` ends without its value, `first` faults its caller with `fault` (§6.3).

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

However slow the consumer, no more than ten items wait in its mailbox. Where nothing paces a queue, `Process.status` (§5.2) shows the queue building. For a live process of the node, `Process.status` answers `Some(status)`, and `status.queued` is the number of messages waiting in that process's mailbox. A write paces its writer as a call does. `Io.println`, and every other write of the system modules, returns once its stream has taken the bytes, so a program's output goes at the pace of what reads it.

**Fan-out.** A process that sends each message to many receivers, as a chat room sends each line to its members, is not paced by any of them. A call to each would pace it by the slowest, and one receiver that stalls would then hold up all the others. So each receiver gets a window of its own. The sender keeps the credit each receiver has left, and sends only to one that has some; each receiver grants more as it takes what it was sent.

A receiver that writes each message on to a socket grants once its write has returned. A client that stops reading makes that write wait (§8.8), and so stops the grants. A receiver whose credit stays at nothing has stalled, and the sender skips it or drops it, as its protocol says. Either way, no more than the window of the stalled receiver waits in its mailbox. `Process.status` shows such a queue building too. A program paces its messages with its own protocol.

### 4.6 Explicit code replacement

A process can change its code while it runs, keeping its address and its state. The new code arrives as a function value, in a message that the process's type provides for. Here the function is compiled into the program. In the shell it comes from a changed module that `:reload` compiled again (§9.3). On a peer, a node the program's configuration lists, the function comes from a spawn on that peer. A function value does not cross in a message, but a spawn carries its code (§8.1).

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

`Add` brings a map of counts. `Map.fold` adds in the count of each word with `add`, which takes the map, a word, and a count, in the order the fold gives them. `Top` is a request, so it carries a `Reply`.

```console
$ ern build words.ern
$ ern shell words.erc
Ernest 0.16.1, session 1. :help for help.
> let tally = spawn(fn() = Words.tally(Map.empty))
tally : Address(Words.TallyMsg)
> send(tally, Words.Add(Words.count("the cat and the hat")))
> send(tally, Words.Add(Words.count("the bat")))
> Address.call(tally, fn(reply) = Words.Top(limit = 2, =reply), 1000)
Some([#("the", 3), #("and", 1)]) : Option(List(#(String, Int)))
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

`ping` calls and sends but receives nothing, so its type names no mailbox (§3.4).

`main` starts pong with `spawnMonitored`, which §5.2 explains, so that a `PongDone` arrives when pong ends. `main` waits for that `PongDone`. Had `main` returned at once, the program would have ended before ping and pong had played, since returning from `main` ends every process (§4.2).

The output is `ping 3`, `pong 3`, `ping 2`, and so on, alternating. Messages from one sender arrive in the order sent, so ping's requests reach pong in order. Messages from two senders have no order between them, so a program that needs an order sends both messages from one process. Ping prints before it calls pong, and pong prints before it answers. `Io.println` returns once standard output has taken the line (report §12.1), so each line is written before the next can be. Where nothing orders the writes of two processes, as with two workers printing as they go, the writes interleave in an order no rule fixes.

### 5.2 `monitor` and `Down`

An address is the permission to send to a process. A `Process` is the identity of a process. `Process.fromAddress(a)` gives the `Process` of an address `a`, a `Down` carries one, `Process.live()` lists them, and `monitor`, `kill`, `Process.status` and `Tcp.give` (§8.8) take one (report §6.5).

A monitor tells a process when another ends:

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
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

`monitor(child, wrap)` puts `wrap(d)` in the watcher's mailbox when the process `child` dies. If `child` is dead already, `wrap(d)` arrives at once, with the reason `Unknown`, since the runtime keeps nothing of a process that has ended. `child` is a `Process`: watching a process needs no permission to send to it, so a server watches the clients it holds no address to. A process a program starts is watched from its start with `spawnMonitored(f, wrap)`, `spawn` and `monitor` in one step, so that the process cannot end before it is watched. `monitorRestarts(child, wrap)` watches as `monitor` does and is told of each restart in place too, with the reason `Restarted` (§6.5).

`demonitor(child)` ends every watch the caller holds on `child`. A `Down` already in the caller's mailbox stays there, and no `Down` comes after (report §6.9). A watcher that watches `child` again gives each watch a wrap that carries what the watch is for, `fn(d) = Watched(round, d)`. A guard on `round` in the watcher's `receive` tells a `Down` of the old watch from a `Down` of the new one.

`wrap` is the *wrap* of the monitor: the function that makes the watcher's message from the `Down` the runtime sends. In ping-pong, `PongDone` is a constructor of `MainMsg` that carries a `Down`. A `Down` says the process ended, not that it succeeded. Its `process` says which, its `reason` says how, and its `site` says where it was spawned, the top-level declaration and the line of the spawn, `Counter.main:19`.

A process that monitors a worker while waiting for its result gets two messages, the result and the death. A `Down` comes from the runtime and not from the process that ended, so it has no order with that process's own messages (report §6.9). Whichever comes second is still in the mailbox when the next worker is monitored. So a look with `after 0` can miss an end that has happened. Whether a process still stands is asked by a call to it, and whether a supervisor's group stands by a call to the child that faulted (§6.6).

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

`report` receives nothing: the answer reaches it as a call's answer does (§4.5), and it waits as long as a direct call of `work` would. A fault in `work` ends the worker and not `report`. `ern run` reports the fault under the line where `Process.run` is written, as it reports the fault of a spawned process (report Appendix E.21). `monitor` and `spawnMonitored` are still the way to watch a process that lives on beside its watcher, a process whose end is news and not an answer.

`Process.live()` lists the live processes. `Process.status(process)` tells where the process was spawned, how many messages wait for it, and the bytes it holds. The status also tells whether the process runs, waits in a `receive` or calls, and if it calls, on whom and since when. `Process.subscribeFaults(wrap)` sends the subscriber every fault as it happens (report Appendix E.21). `Process.live`, `Process.status` and `Process.subscribeFaults` are for seeing what runs; a program is still written with the addresses it was given.

### 5.3 `kill`

One process may end another:

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
> :type kill
kill : (Process) -> Unit
```

`kill(process)` ends the process, and its monitors receive `Down(reason = Killed, ...)`. It takes a `Process`, as `monitor` does: `kill(Process.fromAddress(worker))` ends the process at an address, and a `Process` kept or found by `Process.live()` goes to `kill` as it stands. The process may run a little before it stops (report §6.9). The interpreter of [`examples/interpreter.ern`](../examples/interpreter.ern) kills an evaluation that runs too long.

A call answers `None` whether its callee was too slow or had ended (§4.5). A caller that must know which watches the callee from its spawn, and on `None` kills it and reads its one `Down`. A kill does nothing to a process that has ended, so `Killed` says the callee was alive when the kill came, and any other reason says how it ended first:

```ernest
type BotMsg = Move(Reply(Int))

type Msg = BotEnded(Down)

/// The move, or why none came: a bot spawned by
/// `spawnMonitored(bot, BotEnded)` is killed when no answer comes in time,
/// which does nothing to one that has ended, and its one `Down` says which.
fn moveOf(bot : Address(BotMsg), deadline : Int) : String receiving Msg =
    match Address.call(bot, Move, deadline) {
        Some(cell) ->
            "moved \{cell}"
      | None -> {
            let process = Process.fromAddress(bot);
            kill(process);
            endOf(process)
        }
    }

fn endOf(process : Process) : String receiving Msg =
    receive {
        BotEnded(Down(process = ended, reason = Killed)) when ended == process ->
            "too slow"
      | BotEnded(Down(process = ended, reason = Fault(cause))) when ended == process ->
            "crashed: \{cause}"
      | BotEnded(Down(process = ended, =reason)) when ended == process ->
            "ended: " <> Io.show(reason)
    }
```

The form ends the callee, which is right where no answer forfeits it, as a referee forfeits a player too slow to move. A callee that restarts is watched by `monitorRestarts` instead, since a restart sends a plain monitor no `Down` (§6.5).

### 5.4 Deadlock

When every process waits in a `receive` or a `callForever` that nothing can ever satisfy, the entry process faults with `deadlock`, and the program ends (report §8.6). A process waiting for a timer, a key, a socket, a file, a program it started or a foreign process's answer (§8.5) waits for something that can come. So an idle server is not deadlocked. A process stuck while another can still run or deliver is not found to be deadlocked. Two workers waiting on each other in a server with its listener open go on waiting, as they would on Erlang. `:processes` in the shell shows such a stuck part. The listing names the callee of each call and how long the call has waited, and writes a line for each cycle of calls with no time limit (report §11.2).

The *host* is the Erlang runtime Ernest runs on and the operating system under it. Foreign code, the host's code that a program calls (§8.5), can arrange a delivery after its call has returned. The delivery comes from a timer of the host, or from a host process that the code started and no monitor watches. The runtime does not see that delivery coming. So where a program waits for such a delivery alone, `ern run` and `ern test` fault it with `deadlock` (§8.5).

The fault carries the trace of the entry process. A frame of a process waiting in a `receive` names the `receive`'s line (report Appendix E.21).

Beneath the trace, the fault's report lists the other processes left waiting, one line for each group. The processes of a group have one spawn site, one frame they wait in and one callee. Each line also gives the count of its group. For a process waiting in a call, the line names the callee's spawn site after `on`. A process waiting in a `receive` has no callee. [`examples/philosophers.ern`](../examples/philosophers.ern) writes this line for its five philosophers, each waiting on a fork: `5 processes of Philosophers.seatPhilosopher:98 wait in Philosophers.dine:110 on Philosophers.layFork:77` (report §12.4).

A node started with `--config-dir` detects no deadlock: it goes on waiting where every process waits. Only such a node can wait on a process of another node, and that wait is never found to be a deadlock (report §8.6). Nor does a shell detect one while it holds the terminal. There `C-c` ends an input left waiting. A line then names where the input waited, as the line of waiting processes above does: its frame and, in a call, the callee's spawn site after `on`. Such a line reads `Killed, waiting in Stuck.ask:12 on Stuck.start:9` (§9.3).

### 5.5 A process's addresses

A process has one mailbox, and that mailbox has one type. The process may still be reached through many addresses, each typed by what it accepts. `self()` is one: in a process whose mailbox is `GameMsg`, an `Address(GameMsg)`. `adapted` makes others:

```console
$ ern shell
Ernest 0.16.1, session 1. :help for help.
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

**A protocol apart from the mailbox.** A mailbox type holds what a process tells itself, a tick or a `Down`, beside what others ask of it. Whoever holds the address of the process could send it a message of either kind. A process that is to be sent its protocol alone has two types: the protocol, and its own mailbox type around the protocol. Such a process is reached by an adapted address of the protocol's type:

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

`counter` is an `Address(CounterMsg)`, so `send(counter, Ticked(0))` is refused, as the send of a `String` is in §0. The loop takes each request inside `Request`. `Clock.alarm` puts the tick in the counter's own mailbox. A service offered to other nodes may have the same two types, as the store does in §8.2, under *The program's end*.

**One process behind them all.** Addresses have no equality, since an adapted address holds a function. The process behind an address has equality: `Process.fromAddress(a)` is the same `Process` through every adapted address. A `Process` can key a `Map` or be kept in a `Set`, and nothing can be sent to it.

```ernest
type CountMsg = Counted(Int)

fn oneProcess(me : Address(CountMsg)) : Bool =
    Process.fromAddress(adapted(me, Counted)) == Process.fromAddress(me)
```

`oneProcess(self())` is `true`, and `adapted(me, Counted) == adapted(me, Counted)` does not compile.

**A `self` that receives nothing.** A function that answers the address of its own process receives (§4.1). A function that calls `self` and keeps the address to itself is the exception: it receives nothing where all three of the following hold (report §3.9):

- Nothing fixes the address's message type.
- No parameter of the function holds the address.
- The function's result does not hold the address.

`fn stop() = kill(Process.fromAddress(self()))` is such a function, a `() -> Unit`. Where something fixes the message type, the function receives: `fn ping() = send(self(), 5)` is a `() -> Unit receiving Int`, and `fn ping() : Unit = send(self(), 5)` is refused.

**Addresses travel.** An address is a value: it goes in a message, a field or a list, as `Link(me)` does in [`examples/file_sync.ern`](../examples/file_sync.ern). An adapted address goes to another node too. Its function is applied on the node that made the address, and an address held elsewhere keeps nothing alive on that node (§8.2).

**Where the function runs.** The function is applied on the node that made the adapted address. A `send` from that node applies the function in the sender and returns once the function has returned. Where the message comes from another node, the function is applied as the message arrives (report §6.5). The sender's messages keep their order through it. A wrap has no sender to run in, so the runtime applies it as it delivers the message. For an adapted address and a wrap alike, a fault in the function faults the process the message is for, not the sender, so keep the function to shaping the value:

```ernest
type SplitMsg = Half(Int)

fn halves(target : Address(SplitMsg)) : Address(Int) =
    adapted(target, fn(n) = Half(100 / n))
```

A `0` sent to `halves(t)` faults the process `t` names, with `division by zero`, and the sender goes on.

A function that only makes the message, as `halves`'s does, meets none of what follows. In the function, `self()`, `Process.current()`, the calling process as a `Process` (§5.2), and `monitor` belong to one process, which also owns what the function opens (report §6.5):

- the sender, where the `send` applies the function;
- the target, where the function is applied as the message arrives and the target is on the node that made the address, just as they belong to the recipient in a wrap;
- the process the runtime keeps for the address, where the function is applied as the message arrives and the target is on another node.

**Whatever arrives later is delivered through a wrap too.** Wherever something arrives later, the function that asks for it takes a wrap, which makes the caller's message from what arrives (report Appendix E.0, shape rule 8). `monitor(child, wrap)` is one. `Clock.alarm(ms, wrap)` puts `wrap(time)` in the caller's mailbox after `ms` milliseconds, `time` the moment it fired. `Terminal.subscribe(wrap)` puts every key pressed and every resize in the caller's mailbox. `Process.subscribeFaults(wrap)` takes one too.

A constructor with one positional field is a function value, so `Clock.alarm(100, Ticked)` delivers `Ticked(time)`. A message that needs no value is made by a lambda that ignores its argument, `Clock.alarm(100, fn(_) = Refresh)` for a constructor `Refresh` without fields. The wrap, which makes the message, receives nothing. The function that takes the wrap asks for a delivery into the caller's mailbox, and its type says so: `receiving m` (§4.1).

`Clock.alarm` fires once. A periodic tick is scheduled again after each tick is handled, and only then: a loop that scheduled one on every message would add a timer per key pressed. Two functions separate scheduling the tick from taking the keys:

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

`game` schedules one alarm and hands over to `waitForTick`, which takes the keys typed without touching the alarm. Only a `Ticked` returns to `game`, which schedules the next alarm. `Clock.alarm` answers the alarm it set, a `Clock.Alarm`, which `Clock.cancel` ends. `game` never cancels an alarm, so it drops the answer with `let _` (report Appendix E.15). `step` reads the world's field by selecting it, `world.score`.

`Clock.cancel(alarm)` ends an alarm that has neither fired nor ended, and answers `true`; it leaves any other alarm alone, and answers `false`. A fired alarm's message is on its way or in the mailbox, and no cancel takes it back. So a deadline for a piece of work carries the work's id, `let alarm = Clock.alarm(5000, fn(_) = Expired(job))`. The loop cancels the alarm when the work ends, and still matches every `Expired`: it acts on one whose job is still open and drops the rest. A message that no `receive` takes stays in the mailbox until the process ends or restarts.

A time is the milliseconds since the epoch, which `Clock.now()` answers, and elapsed time is measured by `Clock.monotonic()`, a reading that never goes back (report Appendix E.15). A program that wants a fresh seed takes the time, `Random.seed(Clock.now())`.

**What does not deliver.** `Io.readLine`, `Os.read` (§8.9), `Tcp.read` and `Tcp.readLine` (§8.8) put nothing in the reader's mailbox. Each is a call, answered to the process that made it, which waits for the answer. Where two processes read one socket, each gets the part of the input that answers its own read. A process that must go on taking messages while input may come has a process of its own read the input. That reader hands each line by `Address.callForever` to an address it was given, and that address's process answers once it has taken the line:

```ernest
type ChatMsg = Line(line : String, reply : Reply(Unit)) | InputEnded | Said(String)

fn reader(listener : Address(ChatMsg)) : Unit =
    match Io.readLine() {
        Some(line) -> {
            Address.callForever(listener, fn(reply) = Line(=line, =reply));
            reader(listener)
        }
      | None ->
            send(listener, InputEnded)
    }

fn chat() : Unit receiving ChatMsg = {
    let me = self();
    let _ = spawn(fn() = reader(me));
    talk()
}

fn talk() : Unit receiving ChatMsg =
    receive {
        Line(=line, =reply) -> {
            Io.println("you: \{line}");
            answer(reply, Unit);
            talk()
        }
      | InputEnded ->
            Unit
      | Said(text) -> {
            Io.println("them: \{text}");
            talk()
        }
    }
```

A line sent with `send` would stand in the mailbox. Input that comes faster than `talk` takes it would then all wait in the mailbox, and every `Said` would wait behind that input. Where a call hands each line, the input waits in its stream, and a `Said` waits behind one line at most. `talk` answers after it prints, so a `Said` that arrives meanwhile is taken before the next line.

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

`Process.runEach(texts, count)` runs `count` on each text in a process of its own, all at once. Once every worker has ended, `Process.runEach` answers, in the order of the texts, what each worker ended with: the map, or how the worker ended, as `Process.run` answers it (§5.2). `main` waits in `Process.runEach` and receives nothing. Each worker counts one text, and the map goes to `main`, not to the tally. Messages are ordered per sender only (§5.1), so an `Add` a worker sent to the tally could arrive after the `Top` that `main` sends. When `main` sends both, the `Add`s and the `Top` arrive in order. A worker that faults is reported.

### 5.7 Exercise

**(a)** The ping-pong program prints `ping 3`, `pong 3`, `ping 2`, and so on (§5.1). Move pong's `Io.println` below its `answer`. Is the alternation still guaranteed?

**(b)** Write §5.2's `report` with `spawnMonitored` and a `receive` in place of `Process.run`. Which clauses does the wait need, and what can `jobs.erc` print for job 1 without the one that reads a `Down`'s reason?

## 6. Handle failure

Something goes wrong in one of three ways, and each has its place. A failure the caller can act on is a value. A failure another process must act on is a message. What the program did not expect is a fault. A fault ends the process it happens in, or restarts the process in place. The processes that watch that process decide what follows. Nothing is caught: there is no exception to throw and no handler to catch one, so the path a failure takes is always in the code.

### 6.1 A value

A failure the caller can act on is returned: `Option` when absence is the whole story, `Either` when there is a reason (report §7.1). `<-` passes a `Left` on with no code written for it (§2.7). A statement cannot drop a `Left` (§0).

```ernest
type Config = Config(port : Int, workers : Int)

fn field(text : String, name : String) : Either(String, Int) = {
    let number <- Either.fromOption(String.toInt(text), "\{name} is not a number");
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

Between processes a failure is part of the protocol. A request whose work can fail is answered with an `Either`, and the process that asked handles a `Left` as it handles any answer (report §7.2). `Address.call` adds a case of its own, `None`, for an answer that did not come, in time or at all. An answer does not come at all where the callee ended or restarted (§4.5) or its node went out of reach (§8.2). A deadline bounds how long the caller waits for the answer. `None` says that no answer was obtained, and not whether the callee did the work or will do it.

```ernest
type ParserMsg = Parse(text : String, reply : Reply(Either(String, Int)))

fn parsing() : Unit receiving ParserMsg =
    receive {
        Parse(=text, =reply) -> {
            answer(reply, Either.fromOption(String.toInt(text), "\{text} is not a number"));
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
    let parsed <- Either.fromOption(answered, "no answer");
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

A caller that itself answers an `Either` chains both failures with `<-` (§6.1). `doubled` turns the call's `None` into a `Left`, and its two binds stop at the first `Left`, the call's or the parser's.

### 6.3 A fault

A fault is what the program did not expect: a division by zero, a `Float` result out of range, a `fault("...")` the program calls on an invariant it finds broken. A failure of the runtime is one too, such as a spawn past the host's limit of processes (report §7.4). Running out of memory is no fault: the host ends the whole program (report §10).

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
the process <process.84> of Faults.main:10 faulted: division by zero
    erlang:'div'/2
    Faults.average:4
    Faults.worker:7
the worker spawned at Faults.main:10 faulted: division by zero
```

`average` receives nothing and still faults. Whether or not a function receives, it can fault or run forever: `a / b` with `b = 0` faults although its type is `(Int, Int) -> Int`. `fault("...")` has every type and faults when it is reached. A function of your own that never returns has a type variable for its result, as `fault` has: `fn stop(text : String) : a = fault(text)`. But a call known never to return, such as a call of `fault`, is refused as an argument (report §5.2). `receiving` says only that a function receives, not whether it can fault.

The first four lines are `ern run`'s own: it writes every fault to standard error as it happens, whatever the program does about it. A fault's line names the process as `Io.show` writes it, then its spawn site, as a `Down`'s `site` gives it, and then the cause.

A fault in one process does not affect another, except in the cases below. A fault in the entry process ends the program, and `ern run` exits with status 1, as a fault in an initializer does. A fault in a function applied while a message is on its way is the fault of the process the message is for. Such functions include the function of an adapted address (§5.5) and the wrap given to `monitor`, `Clock.alarm`, `Terminal.subscribe` or `Process.subscribeFaults`. That process meets the fault at a `receive`, or when the function it runs returns (report §6.3). The loss of a peer faults no process, except a process waiting in `Address.callForever` on a process of that peer (§8.2).

A fault in a process that a `callForever` waits on faults the caller with the same cause. After the cause, the caller's line writes `, the fault of the callee` and the callee's spawn site. A callee on another node has an empty site here, so the line names the callee's peer instead, `, on the peer foo`, as a compute's fault is named (§8.1). A `Down` of the caller carries the cause alone (report §6.6).

A process that is killed, or that ends with the program, has not faulted. A deadlock is a fault of the entry process (§5.4).

Beneath a fault's line `ern run` writes the fault's trace: where the fault arose, a frame a line, the innermost first. Here it is the host's division, in `average` at line 4, which `worker` called at line 7. A frame of the program is named as a spawn site is. A lambda's frame is named by the declaration the lambda is written in. The trace goes no deeper than the program's outermost frame. The runtime's own frames are left out, except where the cause names a host error, a failure of the runtime or what a foreign function raised (report Appendix E.21). A function whose last act is a call leaves no frame, since the call takes its place, as a tail call does (§4.1). So the lambda that called `worker` is not in the trace: a trace shows where the process stood, not every call that led there.

A trace keeps twelve lines. The trace of a deeper stack ends with a thirteenth line that counts the frames left out, `... 6 more frames`. A run of identical lines is one line, so a function that calls itself shows one frame, whatever its depth. A frame in the Ernest code of the standard library or of a library names its line in the release's source, as `Process.run:391` does in the trace of §6.4. An installation does not hold that source, and the repository holds it at the release's tag (report Appendix E.21).

Where standard error goes to a file or a pipe, and not to a service manager's journal (§9.5), each line begins with the time of the fault (report §11.2).

### 6.4 Let it crash

A worker need not guard against what it did not expect. It faults, and the process that watches it decides what follows: the watcher tries again, gives up, or ends too. The recovery is written once, in the watcher, and the worker's code holds only the work. The watcher supervises the worker: it runs each job by `Process.run` and reads the answer (§5.2):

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
the process <process.86> of Tasks.supervise:6 faulted: division by zero
    erlang:'div'/2
    Tasks.supervise:6
    Process.run:391
0: failed, division by zero
5: 20
all jobs done
```

Each job runs in a process of its own, and that is the restart: the job that faulted ends its own worker, and the next job starts with a fresh worker. In the program only `supervise` prints, so what became of each job is said in one place. The second line, with the trace beneath it, is `ern run`'s report of the fault (§6.3). The last frame of the trace is in `Process.run`, which called the job's function in the worker. The worker's answer comes back to its supervisor, which knows the job and decides what follows.

What must survive a fault lives in the process that does not fault: here the list of jobs is the watcher's. A long-lived process restarts in place instead (§6.5), and a group of them restarts together under the standard library's `Supervisor` (§6.6). A process that must not outlive another monitors it and returns when it dies.

### 6.5 A service

A *service* is a process the program reaches by name. The name is a top-level binding whose value is the process's address, `counter` below, so a module sends to the process by writing the name. `export` says which modules may do so. The compiler resolves the name in the module's scope, like any other name, and types it by its declaration, so a node keeps no registry of its own processes.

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
the process <process.84> of Counter.start:9 faulted, restarted: a negative amount
    Counter.count:16
None
Some(3)
```

`counter` is evaluated before `main` runs, like every top-level `let` (§2.2). An initializer runs in the entry process, as a body whose mailbox type is `Never`. `Never` is a type with no constructor and so no value, and nothing can be sent to a mailbox of that type (§4.2). An initializer may spawn, send, call and sleep, and a `receive` in its own body is a type error (report §4.6). So a service's `let` starts its process and waits for no message.

`restarting(RestartLimit(restarts = 3, within = 5000), f)` is a function that runs `f`, and runs it again after a fault, in the same process, with the same address. The new run begins with an empty mailbox, and the restart cancels what the process asked the runtime for: an alarm, a monitor, a subscription (report §6.9). Whoever holds the address keeps it, so nothing is handed out again after a restart. What the loop held is gone: the count starts at zero again, as `Some(3)` shows.

A restart also ends what the old run opened and has not given away: a listener, a socket, an open file, a running program. So a server may listen in the function that runs again, as an Erlang `gen_server` listens in its `init`, and the new run takes the port. What the process opened before it called the restarting function lives on, and so does what another process gave it.

After three restarts within five seconds, the next fault ends the process; `restarting(Unlimited, f)` restarts with no limit. The binding then names an ended process for the rest of the run, and an `Address.call` to it answers `None` at once. The program goes on, unless a process that monitors the service acts on its end, by ending the program or by starting a new service. A restart is not an end: no `monitor` hears of it, and the process's `Down` comes only when it ends for good. A restart monitor hears of it, as the end of this section shows.

A client is not told of a restart, but the restart ends a call waiting on the process (§4.5). `Address.call` answers `None`, as it does here for the call that was waiting when the counter faulted. `Address.callForever` would fault the caller with the same cause, `a negative amount` (report §6.6). A caller that must outlive a service's faults calls with a limit. The second line of the output, with the trace beneath it, is `ern run`'s report of the fault (§6.3).

The path that calls `fault` does not answer `reply`: the fault ends the counter's run, and so ends the call waiting on the counter. `start` is exported beside the binding so that a test can start a counter of its own instead of sharing the program's.

A process that keeps something for another process, a lease it lent or a lock it granted, must hear when the other process restarts, since the new run holds nothing of the old one. `monitorRestarts(process, wrap)` is a *restart monitor*: a monitor that is told of each restart too, with the reason `Restarted`. It stands until the process ends or its node is lost (§8.2), and is told of either as `monitor` is (report §6.9):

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
the process <process.84> of Lease.main:21 faulted, restarted: no such lease
    Lease.hold:10
Restarted, taken back: [1, 2]
Killed, taken back: []
```

`main` lends the holder two leases and asks it to use a third, which faults it. The restart monitor tells `main` of the restart, and `main` takes back what the old run held. The monitor stands, so it tells `main` of the `kill` too. A `monitor` in its place would have told only the `Killed`.

The `Restarted` reaches the watcher before anything the new run sends. The restart waits until the wrap of each restart monitor has placed its message, so a wrap that does not finish holds the restart up (report §6.9).

A watcher that also calls the process it watches takes each answer without reading its mailbox. When it then reads a `Restarted`, the restart came before the answer was sent or after it, and nothing in the mailbox says which. So such a watcher does not work out which run answered. At each `Restarted` it asks the new run what stands, and takes the answer in place of what it knew. The `main` of [`examples/services.ern`](../examples/services.ern) asks its store this way (report §6.9).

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

fn add(counter : Address(CounterMsg), amount : Int) : Option(Int) =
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
the process <process.85> of Pair.visits:7 faulted, restarted: a negative amount
    Pair.count:15
None
Some(1) Some(1)
```

`Supervisor.group(strategy, limit)` is the function the supervisor runs, with the mailbox type `Supervisor.GroupMsg`, which the module keeps abstract. `Supervisor.child(group, f)` is the function a child runs. The program spawns the supervisor and each child itself, as it spawns the function that `restarting` gives, so the fault line names the spawn's site. Several children spawned at one site share the site, and the process the line names tells them apart. A child joins the group before `f` runs, and waits until the supervisor has it. After a fault it runs `f` again in place, as under `restarting`.

**Which siblings restart.** The strategy says which siblings restart with the child that faulted:

- `OneForOne` restarts none.
- `OneForAll` restarts every other child, so `sales` starts from zero too.
- `RestForOne` restarts the children spawned after the child that faulted, for services that use the children spawned before them. The order is the order of the `spawn`s, not of the joins, which the scheduler decides.

**How a sibling restarts.** A sibling runs on until it next waits: in a `receive`, in `Clock.sleep`, for the answer to a call or to a `Code.load` (§8.4), or in another wait report §6.9 lists. The sibling restarts there, with the same address, as a fault restarts a process. A sibling that never waits is never restarted (report Appendix E.22). A sibling's restart is not a fault, so `ern run` reports only the fault of `visits`. The child that faulted waits meanwhile, and runs again only once each sibling has restarted, so a sibling busy in a long computation keeps that child waiting. A call to that child waits, and answers `None` where the call's deadline passes before every sibling has reached a wait. The request is still served.

**What a caller sees.** When a sibling restarts, a call waiting on it ends: `Address.call` answers `None`, and `Address.callForever` faults with `callee was restarted` (report §6.6). So for a moment after a fault, a call to a sibling may be answered from the sibling's old state, may end, or may be answered from its new state.

A call to the child that faulted, made after its fault, is answered once the whole group has restarted (report Appendix E.22). `add(visits, 1)` is such a call, and `sales` has restarted before `main` asks it. A request may reach the child before its fault but behind the message that faults it. The restart empties the mailbox, so such a request is lost, and its call answers `None`. A restart keeps the address and loses the state, so a client that relies on a service's state after a fault takes the state as lost and asks again.

**The limit.** The limit is the group's. When its children have faulted `restarts` times within `within` milliseconds, the next fault makes the supervisor give up: it faults, with `supervisor restart limit reached`. The fault that made the supervisor give up is reported `faulted, restarted` as the others are. Yet the child that faulted runs nothing more until the group's end kills it or its supervisor is restarted in place. The next line is the supervisor's own fault, the group's verdict (report Appendix E.22).

A supervisor at the root that gives up dies, and its children are killed after it. The group's bindings then name ended processes for the rest of the run, and a call to one answers `None` at once. The program goes on unless a process that monitors the supervisor acts on its end. A `main` that is to end with its group monitors `Process.fromAddress(group)` and returns at the `Down`.

**A tree of groups.** A supervisor is a child like any other, `spawn(Supervisor.child(parent, Supervisor.group(...)))`, so groups form a tree. A supervisor under a parent restarts in place when it gives up, or when its parent restarts it with a sibling. It then asks each of its children to restart. Every binding keeps its address, and the parent counts the fault. A child that waits to run again is not asked, and runs again once each of the others has restarted or ended. The child whose fault made the supervisor give up is such a child. A supervisor and its children run on one node; between nodes, a process watches another with `monitor` (§8).

**Stopping a group.** When a supervisor dies, because it gave up, was killed or had a defect of its own, its children are killed after it. `kill(Process.fromAddress(group))` therefore stops a group. The last child spawned is killed first, and each child is killed once the one before it has ended. A killed process runs nothing more, so a child that must finish its work, a file to flush, is sent a message of its own protocol first.

**Who is in a group.** A child that returns or is killed leaves the group, and a child may join at any time. So one supervisor also holds the children that a running program starts, such as one per connection.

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
export fn parse(text : String) : Option(Order) =
    match String.words(text) {
        [item, digits] -> Option.map(String.toInt(digits), fn(count) = Order(=item, =count))
      | _ -> None
    }
```

```ernest
// main.ern  (namespace Main)
use Shop.Order

export fn main() : Unit =
    match Order.parse("apples 3") {
        Some(Order.Order(=item, =count)) -> Io.println("\{count} \{item}")
      | None -> Io.println("bad order")
    }
```

`main.ern` stands at the root and names `Shop.Order` at more than one site, so it writes `use Shop.Order` at its head, as [the style guide](style.md) has it. `Order` then names `Shop.Order` throughout the module: `Order.parse` is the function `parse`, and `Order.Order` the constructor.

Compile the whole tree into `build/` and run:

```console
$ ern build --build-root build .         # walks the source tree, writes build/shop/order.erc and build/main.erc
$ ern run build/main.erc                 # build/shop/order.erc is found under main.erc's root, build, which is on the load path
3 apples
```

A module may export several entry points. `ern run` runs `export fn main`, and `--main` names another exported function that takes no arguments and returns `Unit`. Here `main.ern` gains one, `check`:

```ernest
// main.ern, continued
export fn check() : Unit =
    Io.println(Io.show(Order.parse("pears two")))
```

```console
$ ern build --build-root build .
$ ern run --main check build/main.erc
None
```

Directory mode compiles the modules in the order their dependencies need, and a second run compiles again only what changed (§9.1).

A build of one file, `ern build main.ern`, compiles that module alone, so a program of several modules builds its directory. A build reads a module's namespace from the source root and writes its `.erc` beside the source, unless `--build-root` names another directory. In a package (§9.6) the source root is its `src` and the build root its `build`. A library taken from an archive is a package, and a program whose `package.conf` names a package is a package too. A directory of the program's own compiled modules need not be a package, and is added with `--load-path` (§9.1).

**The file's path is its namespace.** A file at `a/b/c.ern` under the source root declares the namespace `A.B.C`. Each directory and the file name is one or more lowercase words joined by `_`, and the namespace capitalizes each word and drops the `_`: `ordered_set.ern` is `OrderedSet`. A directory adds a namespace segment: `shop/order.ern` is `Shop.Order`, a module apart from `shop_order.ern`'s `ShopOrder`.

`--source-root dir` names the source root. Without that option, the source root is the directory `ern build` is given, or for a single file the working directory. No segment of a module's namespace, at any depth, may be a namespace the prelude or the standard library has, nor `Ernest`, the toolchain's own: `io.ern`, `fs/entry.ern`, `shop/io.ern`, `ernest.ern` and `ernest/shell.ern` are refused (report §4.2).

The namespace of a library that ships with the toolchain, such as `Json` (report Appendix G), is not reserved: a program's module of that name hides the library, which stands last on the load path. A module that hides a library is refused where the program depends on another library that depends on the hidden one. `ansi.ern` is refused beside a module that names `Markdown`, since `Markdown` depends on `Ansi`. A node and the shell's `:load` refuse such a module whether or not the program uses that other library. The refusal ends with what to do: `ansi.ern: Ansi hides the library Ansi, which the library Markdown names; give ansi another name` (report §11.1).

**Declarations use local names.** In `shop/order.ern`, `export fn parse(...)` declares `parse`, which the code outside reaches as `Shop.Order.parse`, and the code inside by its plain name.

**A qualified name resolves from the module's place.** Where no `use` names its first segment (below), that segment is looked up under the module itself, then beside it, then beside each namespace the module stands in, and last at the root. The segments after it descend from there. In `shop/cart.ern`, `Order.parse` is its sibling's `Shop.Order.parse`, `Item.price` is `Shop.Cart.Item.price` where `shop/cart/item.ern` stands, and `Io.println` is the standard library's. Where two namespaces hold the first segment, the nearer wins. The farther namespace is reached only by a longer name, whose first segment stands above the nearer one. A farther namespace at the root is out of reach from the module. With `order.ern`, `shop/order.ern` and `shop/store/order.ern`, `Order.name` in `shop/store/cart.ern` is `Shop.Store.Order.name`, `Shop.Order.name` reaches `shop/order.ern`, and the root's `Order` is out of reach.

A name is written in its shortest form: `Shop.Order.parse` in `shop/cart.ern` is an error whose help writes `Order.parse`. A trace and a site print a name whole, from the root (report §4.2); a diagnostic and `ern doc` print a module's own names plain (report §11.4, §11.5).

**A `use` names a module by its last segment.** The `use`s stand at the head of the file, after the module's doc block and before its first declaration. Under `use Shop.Order`, an `Order` that is the first segment of a qualified name names `Shop.Order`, throughout the module. A `use` names the module and none of its names, so `parse` alone names nothing of `Shop.Order`. Under a `use` a name is still written in its shortest form: `Shop.Order.parse` is an error whose help writes `Order.parse`. Two `use`s of one last segment, `use Shop.Order` and `use Billing.Order`, are an error. Report §4.2 has the rest: the module a `use` hides, a directory as a target, and the help that tells two modules of one last segment apart.

**`export` marks the boundary.** A declaration with `export` is visible from other modules, and one without is the module's own. There is no export list. The constructors of an exported type are exported with it; an abstract type's constructors are visible only in its own module (§7.2). An exported declaration's type, and the fields of an exported type that is not abstract, may name only exported types. A function's mailbox type is exempt, so an exported `main` may receive a private message type (report §4.2).

**A module's own name hides the prelude's.** A module may declare its own `Unknown`, and throughout the module `Unknown` then names that declaration. `Prelude.Unknown` still names the prelude's `Unknown`.

**Documenting a module.** A `///` block, on lines of its own, documents the declaration after it. `//!` lines at the head of the file, with nothing but comments before them, document the module. The text is CommonMark. `ern doc` renders the module as a page. The shell's `:doc` shows the section of that page for one declaration, or the head of a module, rendered for the terminal. The block above `parse` says when its `Option` is never `None`, which the type of `parse` cannot say. A module's documentation is a section 3 manual page written for the programmer about to use the module (report Appendix E.0, shape rule 6), and [`docs/module_doc_template.md`](../docs/module_doc_template.md) shows one for an example module.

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

`ern test` runs every test of the module, one at a time in the order the module declares them, each in a process of its own. It prints each as it ends: passed, failed with its text, faulted with its cause, or killed. Last it prints a line that counts the cases and those that did not pass, and names any fault that counted outside a case, `3 cases, 0 failed, 1 fault outside a case`. It exits with status 1 unless every case passed, the doc examples below included, and no process faulted during the run.

No option picks one case. A test is a value, so a test that its module exports runs alone at the shell's prompt once the module is loaded. With `export let addsTwo`, `Checks.addsTwo.run()` runs the test and answers `Test.Passed`.

A process that a test started, directly or through another process it started, is killed as the test's process ends, so a later test never meets it (report §11.2). A fault of such a process does not count, and its line names the test, `, started by the case "adds two"`. A fault of a process that `Test.faults` started does not count either. A fault of a service the module's bindings started does count (report §11.8).

`ern test` then runs the module's doc examples as cases. A doc example is an `ernest` block in a declaration's doc block, the `///` lines above it, and is named by the declaration, `Checks.add example 1`. An example in the module's own doc block is named by the module, `module Checks example 1`. An example whose last line is `// => v`, alone on its line, passes where `Io.show` of its value is `v`. An example whose last line is `// refused: c` passes as `refused` where it is refused with the error code `c`, which report Appendix I lists. An example with neither line is reported `compiled` where it compiles.

An example may hold declarations of the kinds a module holds. Its body begins at its first expression, or at a `fn` or a `let` that ends in a `;` (report §11.2). In this one `twice` is a declaration, and the body begins at the `let`:

```ernest-fragment
/// ```ernest
/// fn twice(n) =
///     Checks.add(n, n)
/// let three = 3;
/// twice(three)
/// // => 6
/// ```
```

An exported declaration's example is compiled in a module of its own at the root, as a caller's code is, so it writes the module's names as a caller does: `Checks.add(1, 2)` above. It has none of the module's `use`s, and writes at its head each `use` it needs. A private declaration's example is compiled inside the module, so it writes the module's names bare, `add(1, 2)`, and other modules' names from the module's place. It has the module's `use`s, and writes none of its own. An example with `// =>` runs as a test does, at the mailbox type its code fixes, or `Never` where it fixes none, so it may send to `self()` and receive (report §11.2).

`Test.faults(run, cause)` tests that a call faults: `Test.Passed` where `run` faults with `cause`, and otherwise `Test.Failed` naming what came instead, `expected the fault division by zero, got a return`. `run` runs in a process of its own, whose fault neither `ern test`, `ern run` nor the shell reports, since the test's answer carries it (report Appendix E.24).

A test that asks a server what it did with a `Down` waits for the `Down` first. The `Down` has no order with the test's own request (§5.2), so the server may answer before it has seen the death. The test kills the worker, waits with `Test.ends(worker, 1000)`, and then asks, `Address.call(server, Count, 1000)`. Once `ends` answers `Test.Passed`, the worker has ended and each `Down` of its end has been placed, so the server has its `Down` before the request (report Appendix E.24). The milliseconds only bound the wait.

A test that asks what a process does once it waits uses `Test.reaches`. `Test.reaches([worker], check, 1000)` gives `check` the status of `worker`, as `Process.status` reads it (§5.2), at the call and each time the worker stops running. It answers `Test.Passed` once `check` answers `true`, so the test waits until the worker waits in its `receive`, and sleeps for no fixed time (report Appendix E.24).

A test of what a function prints captures it. `Test.capture(run)` runs `run` and answers `#(value, Captured(stdout, stderr))`: the value of `run`, and what the test's process and every process it has started wrote while `run` ran. `stdout` and `stderr` are each `Bytes`, and none of the output reaches the terminal (report Appendix E.24).

Given a directory, `ern test build` runs the tests of every module compiled under it, and passes over a module that has neither tests nor examples. It writes each module's name on a line before that module's output.

### 7.2 Abstract types

An abstract type keeps its representation to its module: every definition in the module may name its constructor, and no other module can. A type's operations are functions of its module, so a stack is a module of its own, `stack.ern`. Other modules name its functions `Stack.push` and `Stack.pop`. Only a member is declared with the type's name before the member's own name, as `fn Distance.+` is in report §4.8. A member is one of the six operators, `+`, `-`, `*`, `/`, `%` and `<>`, or `compare` or `negate`. Outside its module a value of the type shows as `<abstract>`, in `Io.show` and at the prompt. Unless its declaration ends in `derives equality` or `derives compare`, it has no equality there: `==`, `Test.equal` and a `Map`'s key refuse it, and refuse any type that holds it (report §3.10, §4.4).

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

Inside `stack.ern` the operations are `push` and the rest, and any definition may take a `Stack` apart, a private helper or a test included. Outside, they are `Stack.push` and the rest, the type is `Stack.Stack`, and `Stack.Stack([])` is an error: another module sees the type and the operations, never the constructor. `ern doc` and `:doc` write a parameter taken apart, `Stack(items)`, as `_`, and `Stack(items) as stack` names it `stack` there.

The representation may change later, a tree for the list, and the modules that use the stack still work, since none of them could name it.

`empty` is a constant (§2.2), a constructor applied to an empty list, so a function run on another node may name it (§8.1).

An abstract type is exported, since an abstract type that its module keeps private would hide its constructors from no module:

```ernest-rejected
abstract type Stack(a) = Stack(List(a))
```

```console
$ ern build hidden.ern
hidden.ern:1:1: [private-abstract-type] Stack is an abstract type the module keeps private, which hides its constructors from no module
1 | abstract type Stack(a) = Stack(List(a))
  | ^^^^^^^^
  | = help: export it, or declare it `type`
```

A declaration that ends in `derives equality` gives the type its equality in other modules, `export abstract type Stack(a) = Stack(List(a)) derives equality`. A declaration that ends in `derives compare` gives the type its order and its equality (report §3.5, §4.4). In another module a failed `Test.equal` of two values says `expected <abstract>, got another value written the same`, so a test there compares through the module's functions. `derives equality` stands only on an abstract type, and is refused over a field that no other module could compare:

```ernest-rejected
export abstract type Ticket = Ticket(id : Int, note : () -> Int) derives equality
```

```console
$ ern build ticket.ern
ticket.ern:1:55: [underivable-member] Ticket cannot derive equality: () -> Int has no equality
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

`Length.add(Length.meters(1.0), Length.feet(3.0))` is refused, `the types differ at Length.Meters and Length.Feet`. `Meters` and `Feet` are *tags*. Each is declared without `=`, as a type with no constructor, of which no program holds a value. The prelude's `Never` is such a type (§4.2; report §3.5). Where a function is given a tag as a value, so that its caller names the type by passing that value, the tag has one constructor, `type Meters = Meters`. A `foreign type` (§8.5) is no tag: it says that foreign code makes its values.

A module that writes another module's type at site after site names it once, with an alias: `type alias Distance = Length.Length(Length.Meters)`. A `Distance` goes to `Length.add` as it is, where a wrapper would be taken apart first. An alias is no type, so `type alias Miles = Float` beside `type alias Kilometers = Float` tells nothing apart: that is the tags' job (report §3.12).

A member is no value. It is reached by its operator or by `compare`, and its name stands in its declaration and in a requirement (§7.3). In an expression it is refused: `Rank.compare(a, b)` is written `compare(a, b)`, and where a function is wanted a lambda passes the operation (report §4.5). A member that an operator in another module reaches is exported as a function is, `export fn Rank.compare`. Without `export` the member belongs to its own module alone (report §4.2).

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

fn largestOf(list : List(a)) : Option(a) needs a.compare =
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

In the body, an operator resolves to the member of whatever type `a` stands for, as it would on a known type. `x > best` in `largest` is `a.compare`, and `compare(x, best)` would answer its `Ordering`. The member's name, `a.compare`, stands only in the requirement. `List.sort` declares `needs a.compare` too, and the call in `sorted` writes nothing for that requirement: the requirement that `sorted` itself declares supplies `a.compare`.

A call writes nothing for the requirement. `largest(3, [8, 5])` is `largest` with `Int.compare`, which the compiler supplies, since the element type is known there. The compiler supplies `String.compare` to the next call. Where the element type is itself a type variable, the calling function declares the requirement too, as `largestOf` does for `largest`, and passes on the member it was given. Without the requirement the call is refused, naming what to add:

```ernest-rejected
fn largest(first : a, rest : List(a)) : a needs a.compare =
    List.foldLeft(rest, first, fn(best, x) = if x > best then x else best)

fn largestOf(list : List(a)) : Option(a) =
    match list {
        [] -> None
      | first :: rest -> Some(largest(first, rest))
    }
```

```console
$ ern build generic.ern
generic.ern:7:31: [undeclared-requirement] largest needs a.compare, which largestOf does not declare
6 |         [] -> None
7 |       | first :: rest -> Some(largest(first, rest))
  |                               ^^^^^^^
  | = help: add `needs a.compare` to largestOf's signature
```

A requirement is always written: the compiler infers none, and a body that uses `>` on an `a` without it is refused the same way. Equality is no requirement: the runtime itself compares the values of every type that has equality, so the compiler infers equality and marks it. `fn same(a, b) = a == b` is `(a=, a=) -> Bool` (§2.5).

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

`Date` gets its order from its declaration. `derives compare` gives the type the member `compare`, which orders two values by constructor in declaration order and then by field from left to right. Each field is ordered by the `compare` of its type, so the dates print by year, then month, then day. A field whose type has no `compare`, a `Set`, is refused at the declaration (report §3.5).

`shown` declares `needs a.show`. `show` is no member a type declares: every type can be shown. `Io.show` writes a value by its type, which a function generic in `a` does not know, so the function declares `needs a.show`. Each call supplies `show` for the type that `a` stands for there. The type tells what the value does not carry: whether a host value is a `String` or a `Bytes`, or a `Char` or an `Int`, since each pair is one host value. `"hi"` and `<<104, 105>>` are one host value, and so are `'a'` and `97` (report §12.2). The type of `Io.show` declares the same requirement: `(a) -> String needs a.show`. Under the requirement, `Io.show` writes `a` and any type built from `a`, `List(a)` as well (report §9.4, Appendix E.1).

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

`OrderedSet.fromList([3, 1, 3])` is `fromList` with `Int.compare`, and `unique`, generic in its element, declares the requirement and passes it on. `map` needs the order of its results, `b.compare`, since the set it makes is in that order. `size`, `toList` and `filter` need no order.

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
mixed.ern:9:66: [type-mismatch] the argument does not fit OrderedSet.union: expected OrderedSet.Set(Int), found OrderedSet.Set(Descending)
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

`Operations` is an *operations record*: the record of the operations `common` uses. Each field's type is written over the record's parameters, `s` for the representation and `a` for the element. The parameter `s` keeps one call to one representation. `intersection : (s, s) -> s` takes two sets of that representation and gives a third. So `common` can pass what `fromList` made to `intersection`, and the result of `intersection` to `toList`, and cannot mix a hashed set with an ordered one.

`Operations(..Set)` fills the record from the namespace `Set`. Each field not written beside `..Set` is the declaration in `Set` that has the field's name, at the field's type. `Operations(..OrderedSet)` fills the record from `OrderedSet`, and the compiler meets the requirement of `fromList` with `Int.compare`, since the record's type fixes `a`. A field the namespace lacks, or one of another type, is refused where the record is built (report §5.6).

`common` is an ordinary function over the record, and `operations.fromList` a field read, which the parameter's annotation makes possible (§3.3). It is written once and called with either record, so the caller chooses the representation at each call. The standard library declares no such record. A program declares the record it needs, three fields here, and reaches what a representation has beyond the record, `OrderedSet.minimum`, through the representation's module.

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

The same form serves the two sets. Here an operation answers another such record: `put` closes over one set and answers a `Bag` over the next set.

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

`ordered` declares the requirement, and is given the member along with the set. The lambdas it makes close over that member.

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

Beyond the Ernest code of its node, a program reaches peers over the network, foreign code on the same node, any machine by bytes over TCP (§8.7, §8.8), and the host's own programs (§8.9).

Two nodes connect over TLS when the first operation needs a connection, and each accepts the other by its listed key alone. They connect only where both stand on one *floor*. A floor is one minor release of `ern`, at any patch, on one major release of OTP, the Erlang release Ernest runs on. Their builds may differ (§8.2). This chapter teaches a program's code. Report §12.5 gives what a node says on its standard error, and §9.2 gives `ern reload` and `ern stop`.

Every example here runs under `ern run` without `--config-dir` too: a program with no configuration has no peers, and `Peer.find`, `Peer.spawn` and `Peer.computeAnywhere` answer `Left(Io.NotListed)`.

### 8.1 Work on a peer

Work runs on a peer by the peer's name, and the runtime chooses no node for it. `Peer.compute(name, f, ms)` runs `f` in a process started on the peer named `name`, and answers its value within `ms` milliseconds, or an `Io.Error` that says why not (report Appendix E.27):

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

With a peer named `foo` in `ernest.conf`, it prints `foo computed 25`. The two nodes here run on one machine, from a new directory with `square.ern` built in it. `square.erc` runs on the node `a`. `foo` is a *bare node*, started from its configuration directory with no program. It holds none of `square`'s code, and the compute sends it `heavy` (report §8.7). Both stand on one floor.

Every running program is a *node*, and one started with `--config-dir` has *peers*, the nodes its `ernest.conf` lists (report §8.3). `ern config` makes the directory once, with `ernest.conf`, the private key and a certificate in it. `ernest.conf` holds the `listen` address `--listen` gives, and no peer or service yet. A peer has a public key, a network address and a name, and the program uses the name. `ern config --peer-dir` adds a peer on the same machine, reading all three from the peer's directory.

A peer needs to hold only the host's part: the Erlang modules that a foreign declaration calls. Ernest definitions are sent to the peer. Each node has a configuration directory of its own, and each lists the other:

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

`a`, made without `--listen`, only dials. `foo` listens on the port `--listen` gives it, chosen by the operator who knows the machine. `--peer-dir` takes three things from the peer's directory: the name from the directory's name, the key from the certificate and the address from the `listen`. In place of `0.0.0.0` it writes `127.0.0.1`, since the peer is on this machine (report §11.3). `a/ernest.conf` then reads:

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

`foo/ernest.conf` lists `a` by its key, with no address, since `a` listens nowhere. `a` dials `foo` to open the connection when an operation first needs one, and `foo` answers over that connection.

What `--peer-dir` does not write is written by hand: a peer on another machine, and `services`. The peer's key is the one `ern config` printed on that machine, as one JSON string with each line break written `\n`. Under `services`, each service's name lists the peers that may offer it, in the order a *find* asks them (report Appendix C). A peer offers a service by holding a process under the service's name for peers to find, and a find looks the service up by that name (§8.2). One key listed under two names is refused, `two peers have one public-key, and two nodes with one key are one node`.

Start `foo` first, in a terminal of its own, with `ern run --config-dir foo`. A node says `listening on 127.0.0.1:8655` as it begins to listen, and a compute that reaches `foo` before then answers `Left(Io.Unreachable)`. Each terminal shows the lines of its own node. The terminal of `foo` shows `the peer a connected` as `a` dials `foo`, and `the peer a ended` when the run of `a` ends. Then, in another terminal:

```console
$ ern run --config-dir a square.erc
the peer foo connected
foo computed 25
$ ern stop --config-dir foo
```

`foo`'s terminal then says `Terminated`, the word a command shell uses for a job that the termination signal ended, with status 143 (the deployment guide's §1.4).

A node started with `--config-dir` reads every module of its load path as it starts, including the modules in every directory beneath the program's root. It refuses to start where an `.erc` on its load path holds a module whose namespace differs from the one the file's path gives. Such an `.erc` was built from another source root (the deployment guide's §1.3), so `square.ern` is built in a new directory. A program laid out as §7.1 lays it out runs from its build root, `ern run --config-dir a build/main.erc`. A node run from an `.erc` built beside its source, with a build root beneath it, is refused.

The compute takes with it the values the lambda captured, and nothing more. Before the process starts, the peer is sent `heavy` and every definition it reaches that the peer lacks. The peer holds each definition by its *hash*, the digest of the definition. Nodes know code by its hash (report §8.7, *The exchange*).

On the peer the function uses the peer's system processes, so an `Io.println` in it prints there. A top-level binding the function names is the peer's binding, so a service binding names the peer's service. The function's value crosses back at the type the compiler found where `compute` is written. That type is known whole there and bound to no node (§8.3).

The compiler must see what the function captures, so a compute or a spawn on a peer runs a function written where the compiler can see it. Such a function is a declaration's name, or, in the same definition, a local `fn` or a lambda written at the compute or bound by a `let`. So is `restarting` applied to one of these. A function that came as a value, a parameter or a message, is refused (report §3.11).

The function runs only where every top-level binding it reaches has its value on the peer, and where the peer holds every module called by a foreign declaration the function reaches. Otherwise the compute answers `Left(Io.NotLoaded(text))`, and the peer says on its standard error what it lacked, in the words `text` holds. Whatever the function's module holds, a binding the function does not reach never keeps the function from running on a peer (report §8.7).

So when a spawned function needs a value from where it was written, the value is a parameter, a local it captures, or a constant. A binding whose initializer is a constant, `let limit = 10` or `let empty = Stack([])`, has its value wherever its code is (§2.2); any other binding is the node's own. The standard library's bindings, such as `Map.empty`, have their values on every node, since every node holds the library from its start. Where a program binds one of them itself, `let index = Map.empty`, that binding is the node's own, so a function spawned on a bare node names `Map.empty` and not `index`.

A computed value, `1024 * 1024`, is written as a function, `fn limit() = 1024 * 1024`, in a module meant for work spawned on peers. A `let` typed at the shell's prompt belongs to the node the session runs on, too (§9.3).

A fault in `heavy` is the caller's, as if `heavy(3, 4)` had faulted here: the caller faults with its cause, unchanged. This node reports the fault once, in a line that names the peer after the cause, `, on the peer foo`. Beneath the line stands the trace that crossed with the fault, followed by the caller's frame where the compute is written. The peer writes nothing of it (report §11.2). A lambda's frame is named by the declaration it is written in (§6.3). So where a lambda written on the compute's line faults on the peer, the lambda's frame reads as the caller's frame on this node, and the two frames are one line (report Appendix E.21).

Where the process on the peer ends before it answers, because it was killed or the peer's program ended, the compute returns `Left(Io.Other(text))`, with the process's reason as `text`. Where the caller stops waiting, because its time ran out or its process ended or restarted, the process on the peer is killed.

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

`Peer.spawn(name, f, ms)` spawns the process on a peer and answers its address within `ms` milliseconds, or the failure. The result comes back as the same message:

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

What the function captures, and where it runs, is as for a compute: `me` crosses, and still names this process. A process spawned so that it never receives needs no annotation: nothing fixes its mailbox type, which is then `Never` (§4.2).

A fault in the spawned function belongs to its process, not to the caller, so a caller that must know of the fault spawns with `Peer.spawnMonitored` and receives a `Down` (§5.2). The `Down`'s `site` is empty for a process of another node, and that node's standard error reports the fault with the site. A process spawned on a peer under `restarting` is watched through its restarts with `monitorRestarts`, as the holder in §6.5 is (§8.2).

**Which peer.** `Peer.computeAnywhere(f, ms)` names no peer: the node picks one, and runs `f` there as `Peer.compute` runs it on the peer named (report Appendix E.27):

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

The node picks by what its peers tell it. A node that lists peers tells each connected peer how busy the node is, every `utilization-interval` milliseconds, or every 5000 where its `ernest.conf` names no interval. Each such message is a *telling*. An attached shell's own node tells none. On a telling's scale, lower is less busy. The number is the processes running or ready to run, divided by the count of the host's schedulers, the threads that run processes, so 1.0 means every scheduler is busy. `Peer.computeAnywhere` draws two of the peers it has heard from, at random, and takes the less busy. Report §12.8 and Appendix E.27 say how the node measures, how old a telling may be and still be used, and what happens when a peer is lost.

Where no peer has told a utilization the node may use, the compute answers `Left(Io.Unreachable)`. Where the node lists no peer, as a node started without `--config-dir` lists none, it answers `Left(Io.NotListed)`. At either answer, `placed.ern` runs the work, `heavy(n)`, on this node, since `compute` takes a peer's name and a node has no name for itself.

`Peer.utilization(name, ms)` asks one peer how busy it is now. A telling opens no connection, so a node holds a peer's utilization only once an operation has connected the two. A program that picks a peer as soon as it starts begins by asking each peer that its configuration lists. `Peer.peers()` gives the names of those peers. The node holds each answer as it holds a telling, so a `Peer.computeAnywhere` that runs right after the program has asked can pick a peer (report Appendix E.27).

A rule of the program's own is a function over `Peer.utilizations()`, the utilizations the node holds. Each entry gives a peer's name, its utilization and the milliseconds since that utilization came. The entries come in the configuration's order, and the list leaves out a peer not heard from. The least busy of them all:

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

The rule takes the utilizations as the node holds them, including one older than `Peer.computeAnywhere` would use. It names the same peer for every compute between two tellings, so a burst sent within one interval lands whole on the first peer the minimum finds. `Peer.computeAnywhere` draws two peers at random for each compute, and so spreads a burst among three peers or more. With two peers the draw takes both each time, and a burst between two tellings goes to the peer that was less busy at the first of those tellings. A rule that spreads a burst draws its peers as `Peer.computeAnywhere` does, or filters the list by the age each entry gives.

Another rule is another function beside the first, and no rule is a line of `ernest.conf`. A process is placed where it is to live, by a deployment's decision, so `Peer.spawn` always names its peer.

A program may know how busy it is, by the depth of a queue or by work it has promised, better than its node measures it. Such a program states how busy it is with `Peer.setUtilization`. `Peer.setUtilization` takes a number at or above 0.0 on the same scale. From then on the node tells its peers that number, and gives it as the answer to a `Peer.utilization`, until the program sets another number or its run ends. A number below 0.0 faults the caller (report Appendix E.27).

**Many at once.** A compute is a call, and its caller waits for it. Work spread over the peers at once is `Process.runEach` with a compute as the work (§5.6). `Process.runEach` runs a process for each piece, all at once, and answers the outcomes in the order of the pieces, with each fault as a `Left`. `Placed.computed` is the work, so a piece that finds no peer runs here:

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

The first parts of this section offer a counter as a service on one node and find it from another. *The program's end* makes its count outlive a stop, and *A service that comes back* shows how a client reaches a service that was stopped and started again. The parts from *A loss* on can be read when a program needs them. They cover what a node does when a peer stands still or is lost, in what order messages arrive, and what a find meets across two builds.

On one node a service is a top-level binding that holds an address (§6.5). A binding names an address on its own node alone, so a service that peers reach is offered as a `Peer.Service`, a name and a message type. `counter.ern` declares one beside the type, for the store and the desk to share:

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

On two nodes the desk finds the store. The store's configuration directory is made with `ern config --config-dir store --listen 127.0.0.1:8655`, and the desk's with `ern config --config-dir desk`, with no `--listen`, since it only dials. `ern config --config-dir desk --peer-dir store` lists the store in the desk's directory, and `ern config --config-dir store --peer-dir desk` lists the desk in the store's directory. `"services": {"counter": ["store"]}` is written by hand into `desk/ernest.conf`, in place of its `"services": {}`. Without it the desk prints `no store: not listed` as it did with no `--config-dir`, since a find of a service that `services` does not list answers `Io.NotListed`. The store runs in a terminal of its own:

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

`Peer.offer(service, address)` lets the store's peers find the address as the service for as long as its process lives. A service has one holder on a node: the offer answers `Right(Unit)` where it took the service, and `Left(holder)` where a living process, `holder`, holds the service already. In the first store nothing else offers the service, so no process holds it; the counter of *The program's end* meets a holder after a `:reload`.

`Peer.find(service, ms)` asks the peers the desk's `ernest.conf` lists under `"counter"`, in that order. It answers the first address offered under the name at the service's message type. A peer out of reach, offering nothing, or offering the name at another type is passed over. Where none offers it, the find answers the last failure met, or `Left(Io.Timeout)`. The configuration says where a service lives, and no find names a node.

The address found is used as any other: `send`, `Address.call`, `monitor` and `kill` reach the store's process as they reach one here. Nothing checks a message on arrival, since the find compared the service's type. The address is as good on a third node it is sent to (report §8.7).

**The program's end.** The first store's count ends when the store stops: started again, the store counts from 0. The grown store changes three things. Its counter is a separate process, which a service binding holds (§6.5), so that a `:reload` at the shell's prompt starts the new version's counter beside the old (§9.3). The counter's mailbox type holds the requests, the message that tells of the end and the `Down` of a holder, so the counter offers an adapted address. Told of the end, the counter keeps its count in a file, which it reads at its next start:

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
            match Option.andThen(String.fromUtf8(bytes), String.toInt) {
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

`store.ern` is replaced by the grown one and built again. The store runs, the desk runs, the store is stopped from the desk's terminal and started again in the store's terminal, and the desk runs again. The file `count` appears in the directory the store runs from. The desk's terminal shows the count kept:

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

The store's terminal shows its two runs. In each, the counter offers before the node listens, since a node listens only once the bindings have their values (report §8.7):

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

`ern stop` is a termination, as a service manager's stop is ([*Running Ernest*, section 1.5](deployment.md#15-under-a-service-manager)), and the counter is told of it. `Os.subscribeTermination(Terminating)` subscribes the calling process. At the end the runtime puts `Terminating(reply)` in its mailbox, waits until the reply is answered, and only then ends the program. Every end tells the subscribers, a return of `main`, an `Os.exit` and a termination among them. The caller of the `Os.exit` that began the end is neither told nor waited for (report §8.6).

While the end waits, every process runs on, and a peer still finds and calls the store. The runtime sets no time on the wait: a second `ern stop` or the interrupt ends the program at once. `ern stop` itself returns once the node has ended, so a script that restarts a node writes `ern stop --config-dir store && ern run --config-dir store store.erc`.

With `--config-dir` or without, the runtime says on standard error whom the end waits for, naming each subscriber by its spawn site. The runtime also names each subscriber when it answers, as the store's terminal shows. Where a second termination, a second `ern stop` for a node, cuts the wait short, the runtime names the subscribers whose answers it had not taken (report §11.2).

At the end the counter writes its total to `count.new` beside the kept file, renames it over `count`, answers, and ends. A rename replaces a file whole, so a reader of `count` sees the old count or the new, never a part (report Appendix E.17). Where the counter cannot keep the count, it says so with `Io.log`. `Io.log` writes a line to standard error as `Io.printlnError` does, with the time first where the lines of `ern` on standard error carry a time.

Neither the write nor the rename waits for the disk, and a power loss may undo either. A count that must survive a power loss takes four steps: a write to a new file beside `count`, `Fs.sync` of that file, `Fs.rename` over the old, and `Fs.sync` of the directory, `Fs.sync(Path("."), 1000)`. Each sync answers once the host has written what it names to the disk (report Appendix E.17).

What the program keeps is its own: the runtime holds no state and reads none back. The program writes a state of several parts in a form it chooses, such as `Json` (report Appendix G.6). Where a new build changes the shape of that state, the program's own code reads the old shape.

No file `count` means the first start, and 0. A file that holds no number was not written by the store, so the counter faults with its cause rather than begin silently at 0.

After a `:reload` the new version's counter finds the service held by the old one, `Left(holder)`. The new counter monitors the holder, waits for the holder's end with the requests left in its mailbox, and offers again. It reads what was kept only once it holds the service, so it reads what the holder wrote last.

The store's `main` offers nothing and subscribes to nothing: it waits for its counter's end, so a fault that ends the counter ends the store too. A program that is to keep running waits the same way for what it serves. Where it waits on nothing else, it waits for the message that tells of the end. A `Clock.sleep` would end the program after a fixed time, not when it has a reason to end.

**A service that comes back.** When the store is stopped and started again, the address the desk found is dead. An address names one start of its node, so no address of the store survives a new start (report §8.7).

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

The board is built beside the desk and runs as the node `desk`, `ern run --config-dir desk board.erc`. `Proxy` is on the load path, as every library of the toolchain is (§9.1), and a node reads its load path at its start, so the board holds the library with no flag.

`Proxy.start(Counter.service, 5000)` answers the proxy's address, an `Address(Counter.Msg)`, and each find the proxy makes may take up to `5000` milliseconds. Behind it the proxy's process finds the service and forwards each message to the service found. When that service ends or its node is lost, the proxy finds the service again at the next message, on whichever listed peer offers it, and runs one find at a time. The proxy's process ends with the process that called `start`. At the shell's prompt that caller is the process of the input, which lives while a name the input bound is in scope (report §11.2).

`Io.OtherType` says that the service is offered at another type (*Two builds*, below). A find that answers `Io.OtherType` faults the proxy's process, and the fault's line names the service. A board of an older build meets that fault against a store whose protocol changed.

While the service is away and the proxy's find fails, a message sent through the proxy goes to the last address the proxy held. There it is lost, as a message to an ended process is, or it reaches the service where its node is back in reach (report Appendix G.7). So a call through the proxy's address answers `None` when its time runs out. That `None` says nothing of whether the request ran, and a client asks again with a request that is harmless when run twice.

The proxy is one more process on a message's way, so a message through the proxy may pass a message sent to the service directly. A program that is to monitor the service holds the address `Peer.find` gives.

A `restarting` loop keeps its address and its offer through its restarts. A restart monitor, `monitorRestarts`, on a process of another node is told of each restart before anything the new run sends, by the runtime's own frames between the nodes. It is told of the process's end and of a loss (*A loss*, below) as `monitor` is (report §6.9, §8.7).

**A loss.** A loss is a connection that breaks or a peer that falls silent. A node that ends in order is no loss to the peers connected then: a monitor on its processes gives `ProgramEnd`, and a `callForever` on one of them faults with `callee ended with its program`. *A node's end waits for neither*, below, says what such an end may drop. A peer that fell silent is found silent in 45 to 75 seconds, and given up when the host closes the connection (the deployment guide's §2.3). One whose connection closed is given up at once.

Each node then ends what it held with the lost peer, and nothing else. Every monitor on the peer's processes gives one `Down` with the reason `Unreachable` and an empty `site`. Every call waiting on one of them answers `None`, and a `callForever` faults with `callee is unreachable`. What waited to be sent is dropped; a later `send` dials again, and vanishes only where the dial fails. No other process of the program dies of it.

When a process restarts while a process on another node monitors or calls it, the restart waits for that node's answer, at the latest until a loss or the peer's end (report §8.7). So a peer that falls silent holds up the restart until the peer is given up, though the fault's line has said `restarted` at once.

The address outlives the loss. Once the nodes connect again, at the next operation that needs a connection, the same address reaches the same process, for as long as the process lives and its node has not been started again. A monitor does not outlive the loss: a program that goes on watching calls `monitor`, or `monitorRestarts`, again, on the process the `Down` named. While the peer stays out of reach, the new monitor answers `Unreachable` once the dial has failed.

`Unreachable` says the process may be alive, and a replacement would make two. Three rules keep that harmless:

- At `Unreachable`, replace only work that may run twice.
- Let a process spawned on a peer watch whoever it works for, and end when told `Unreachable`. The process is told, since both nodes act on the loss.
- Keep on one named node what must exist only once, and find it there as a service. While that node is out of reach, leave it unavailable rather than start it again elsewhere.

**A send that waits.** A `send` to another node places its message in the host's buffer for that peer while less than 1 MB waits there, and places a large message in parts. Once 1 MB waits there, the `send` waits with whatever of its message is not yet placed, until the connection has taken enough from the buffer or the peer is lost. Its process takes nothing from its mailbox meanwhile (report §8.7). A call's deadline bounds the wait for the answer and nothing before it, so a call whose request waits for room in the buffer is held past its deadline.

A process that must go on serving spawns a process to send a large message, or a message to a peer that may stand still. That message then comes from another sender and has no order with what the serving process itself sends (§5.1). Nothing limits how many such senders wait.

**A `Down` that waits.** A process that dies while its message waits to be placed has sent that message. The rest of the message is placed as the wait would have placed it. Watchers on other nodes are told of the death only then, or once a loss has dropped the message. A `Down` for a watcher on another node may itself wait where 1 MB waits for that node, until the connection has taken enough from the buffer or the node is lost. Meanwhile the `Down`s of the same death for other nodes may wait behind it (report §8.7). So a peer that stands still can delay what a third node learns of a death, for a caller there as much as for a watcher. A watcher on the dead process's own node waits on no peer.

**A node's end waits only for its peers' answers.** A node that ends tells each peer of its end, behind what is already placed for that peer. The node waits only for each peer's answer, so a peer that has fallen silent holds the end until that peer is lost. What a `send` or a death has not placed for a peer by then may be dropped, and a watcher on another node whose `Down` is dropped is told `Unreachable` (report §8.7). A process that needs its message across before its program ends waits for an answer to it. A peer that connects while the node stops is told nothing, and says `lost` when the node has stopped.

**Order.** What one process sends another arrives in the order it was sent, through whichever addresses, with two exceptions. A message to an adapted address made on another node is wrapped there in one more step, so a message sent straight after it to the target's own address can arrive first (report §6.5). When foreign code sends a message to an address the program gave it, the message is checked on its way in one more step too (§8.5). A message that the process running the foreign code sends another way, after the checked one, can arrive first. A `receive` with `after 0` straight after the foreign function can find nothing (report §8.4). A protocol that must keep the order sends both through the same address.

**Two builds.** A service holds the hash of its message type beside its name, and a find passes over a peer that offers the name at another type. Where every listed peer does, the find answers `Left(Io.OtherType)`. To a desk of the earlier build, a store built with one more constructor in `Counter.Msg` is a service it cannot find, never one that reads its messages wrongly. The desk is rebuilt and started again.

Nodes of different builds connect, since the *handshake*, the opening of a connection, proves the floor and not the build (report §8.7).

### 8.3 Values bound to their node

A value crosses to another node as a value, and some cannot. A function cannot, nor can a foreign value, a `Foreign.Term` or an `Ets.Table` of §8.5. Nor can a *resource*, a thing of the host that a process opened or set and owns, such as a socket, a listener, a program `Os.start` started or a `Clock.Alarm`. Nor can an address or a reply whose message type holds one of these (report §3.11). Their types are *bound* to the node, and nothing of a bound type leaves it.

Every address of a process on another node that a program holds came from a find, a spawn or a compute, or arrived in a message or a call's answer. The compiler refuses what would let a bound value cross. It refuses a service at a bound type, and a spawn or a compute whose function captures a bound value or a value whose type is not known whole. It refuses a spawn whose mailbox type is bound, and a compute whose result type is bound or not known whole (report §3.11). So a message to another node is of a type that crosses, by construction, and nothing is checked at a `send`.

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
    Either.forEach(Tcp.accept(listener, 60000), Tcp.close)
```

```console
$ ern build bound.ern
bound.ern:4:54: [node-bound-value] the function Peer.spawn starts captures listener, whose type Address(Tcp.ListenerMsg) is bound to its node, since it holds the address of a listener
3 |         Right(listener) -> {
4 |             let _ = Peer.spawn("alice", fn() = serve(listener), 5000);
  |                                                      ^^^^^^^^
  | = help: compute what the process needs of listener before the spawn and capture that, or spawn on this node
```

A program that needs such a thing on another node makes it there: the spawned function captures the address to bind, in place of the listener, and opens the listener on `alice`. State in a table crosses the same way: the table's entries cross, and the peer fills a table of its own from them (§8.6).

### 8.4 A service moved to new code

A process changes its code by a message of its own type that carries the new loop (§4.6). Across a program, `Code.running(f)` lists the processes running a function, where `f` names a top-level `fn`. It is a *primitive*: an operation Ernest code cannot write. At the moment of the call, it lists the addresses of the processes on this node whose stack holds a frame of `f`, or of another version of `f` with the same message type. Only the innermost 64 frames count, the ones the host keeps, and consecutive frames that return to one call count as one. A process whose frame of `f` lies deeper is not listed (report Appendix E.28). `:type Code.running` prints `(a) -> List(Address(m))`, and beneath it the rule, ``a primitive: called where it is named; a is the name of a top-level `fn` and m its mailbox type``.

The move has three limits: the same message type, a frame of `f` among the 64 frames the host keeps, and no `restarting` around the process. A restart of the process runs the old loop (the deployment guide's §6.3). A tool moves every counter by sending each its `Upgrade`:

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

`countAloud` is the new loop, written beside the old. `Code.running(count)` lists the one counter, which waits in the `receive` of `count`. The call to `Get` before `Code.running` makes sure the counter is there and not still starting. `next(total)` carries the total from the old loop to the new. The program orders the moves, and the runtime does not. After the move, a process still on the old loop may spawn other processes on that loop. A later `Code.running(count)` lists them, so the program makes the move again until `Code.running(count)` finds none.

Where the new loop's state has another type, a lambda at `next` makes the new state from the old, `Upgrade(next = fn(total) = countBoth(total, 0))`. A process keeps its mailbox type for life, so a server whose message type changes is a new process of the new build, started from the old one's state. The old process gives up its state by answering a request of its own protocol, or by writing it to a file the new process reads, as the store does in §8.2, *The program's end*. The clients are then given the new process's address, or find it again as a service.

On a peer, the move is made at the peer's own prompt, from a shell attached to it (§9.2). Its inputs run on the peer. `:reload`, or `:load` for a module the peer does not hold, sends the new build's source there as text, which the peer compiles as its own. A function of the new build called at that prompt runs `Code.running` on the peer and sends each counter its `Upgrade` there, so no function value crosses in a message (§8.3). Take a counter of the first build of `examples/upgrade` on the peer `b`, which lists the operator's node `ops`. The second build's `moved` moves the counters of `b` and answers how many. The deployment guide's §6.3 shows the session: `:reload` at `b`'s prompt, and `Counter.moved()` answering `1 : Int` and then `0 : Int`.

`b`'s build holds `Counter`, so `:reload` compiles the second build there as the module's next version, including `countAloud`, which `b` never had. `count`'s message type is the same in both builds, so `Code.running(count)` in `moved` lists the counter `b`'s build started. `Code.running(count)` would list the counter after a fix in `count` or in a function `count` calls, too. After a change to `CounterMsg` it would not, since nothing of the new type can be sent to the counter (report Appendix E.28).

A reload starts a service binding's service a second time, beside the old (§9.3), and the old version's processes run on.

`:processes` and `Process.status` list each process under the site its version gave it. A site from the build is plain, such as `Counter.main:75` for the counter that the tool of `examples/upgrade` spawns. A site from a reload carries the version's number, such as `Counter$2.main:75`. The entry process's site is the entry point's name, with no line (report §6.9). A frame of a trace carries the number of the version whose code it runs, which need not be the version that spawned its process. `:processes` and `Process.status` find the processes where `Code.running` cannot, after a new build changed the message type of the function they run. Each such process is ended by `kill`. It is moved by a message of its own type, as above, only where the program kept an address of that type, since a `Process` takes no message.

A type that carries `Upgrade` holds a function, so it is bound to its node (§8.3). A process reached from another node, a service or a process spawned on a peer, is offered through an adapted address (§5.5) whose type has no `Upgrade`. Its upgrade is sent on its own node.

New code that is not in the program's build comes by `Code.load(path)`. On the running node it loads a compiled module and its *reach*, every definition the module's code names, directly or through others, and evaluates their bindings (report Appendix E.28). Here a counter's program loads the build whose path it reads on standard input, and the build's binding `moved` moves the counter as it is evaluated:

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
    Option.forEach(Io.readLine(),
                   fn(path) = Io.println("loaded: " <> Io.show(Code.load(Path(path)))));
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

The example `examples/upgrade` is the whole move: a counter's two builds, [`v1/counter.ern`](../examples/upgrade/v1/counter.ern) and [`v2/counter.ern`](../examples/upgrade/v2/counter.ern). The second build has `moved`, called at a node's prompt, and a tool that moves the first build's counters here and spawns the move on every peer.

### 8.5 Foreign types and functions

A module reaches Erlang through declarations that give an Erlang function an Ernest type, as `ets.ern` does for `ets`, the host's table:

```ernest
// ets.ern
export foreign type Table(k=, v)

export foreign fn toList(table : Table(k, v)) : List(#(k, v)) =
    "ets:tab2list/1"
```

External callers write `Ets.Table` and `Ets.toList`. `foreign type` declares a type whose values only foreign functions make and read; Ernest cannot construct it or match it. `foreign fn` binds a name to a function on the other side, here Erlang's `ets:tab2list/1`, written as Erlang names a function: module, `:`, name, `/` and the number of arguments.

The `=` in `k=` says the keys need equality, since `ets` compares them: a table keyed by functions is a type error at its first operation, as a `Map` is (report §4.7). Where the Erlang function behind a `foreign fn` compares the values of a type variable, the `foreign fn` marks that variable the same way, once, in its parameters. The `=` is the one mark a program writes (§2.5). `foreign fn member(element : a=, list : List(a)) : Bool = "lists:member/2"` cannot be given a function.

The foreign side promises the declared types. A return value of the wrong shape faults the calling process when the function returns, and the check covers the whole value. A function inside the return value is checked when it is called. An Erlang exception becomes a fault of the calling process. A message of the wrong type that foreign code sends to an address the program gave it faults its receiver on delivery.

Each address given to foreign code costs a process that checks what foreign code sends to that address. The checking process lives until the process the address names ends (report §8.4). Adapted addresses whose functions differ, or whose functions captured different values, are distinct addresses. A server that gives foreign code a fresh `adapted(self(), convert)` for every request therefore keeps a process for each request while the server lives. Give foreign code one address, and let the message carry what tells the requests apart. Or give it the address of a separate process for each request: the check of that address ends when the process ends.

A `foreign fn` declared `receiving M` may deliver into the calling process's mailbox, and is trusted to deliver values of `M` alone. One declared without `receiving` is trusted neither to receive from that mailbox nor to deliver into it. Nothing checks either promise (report §4.7).

In the other direction, Erlang code that monitors an Ernest process reads its end as an Erlang exit reason. The reasons include `normal`, `{ern, killed}`, `{ern, program_end}` and `{ern, fault, Cause, Trace}` for every fault, with its cause and its trace as text. Report §12.2 lists them all.

A value foreign code made and Ernest does not inspect has the foreign type `Foreign.Term`, which `Foreign.toInt` and the rest of Appendix E.12 read (report §3.8). `Io.show` writes a value of a foreign type as the host writes its term, `{ok,1}`.

### 8.6 The shim pattern

A shim is a `foreign fn` over the host. Where the host's function answers the type Ernest wants, the `foreign fn` is exported as it is, as `toList` is in §8.5. Where it does not, the `foreign fn` stays private and an exported Ernest function gives it the type Ernest wants. Erlang's `ets:lookup` returns a list, since a key matches no entry or one:

```ernest
// ets.ern
export foreign type Table(k=, v)

export fn get(table : Table(k, v), key : k) : Option(v) =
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

A helper converts whatever its Erlang function returns to the declared type; Ernest does not. A `foreign fn` that takes a `Foreign.Term` is given one by `Foreign.term(value)`. `Foreign.term` gives the value in the form it takes when it crosses as an argument of its type. So the type must be known where `Foreign.term` is written. `Foreign.atom(name)` makes an Erlang atom, the host's symbol: a name that is its own value. An atom is never freed while its node lives, so `Foreign.atom` is given the names a shim needs, never text a program receives (report Appendix E.12).

**Calling C.** Ernest calls C through Erlang: the `foreign fn` names a function of an Erlang module, and behind that function stands a port program or a NIF. A *port program* is a program of its own, which the Erlang module starts and exchanges bytes with. A *NIF* is a C function that the node loads and runs inside itself. Erlang's [Interoperability Tutorial](https://www.erlang.org/doc/system/tutorial.html) shows how to write both.

Begin with a port program, since a crash in it ends that program alone. A crash in a NIF ends the node. A port program costs some microseconds a call and a copy of the data, where a small NIF costs a fraction of a microsecond. A NIF is for a function whose calls were measured and found too slow through a port. One that may run longer than a millisecond is marked as a long call, a *dirty* NIF in Erlang's words, or other processes may wait for it (report §12).

The Erlang module behind a port program has three things to get right:

- **A process of its own opens the port.** A port sends its answers as messages to the process that opened it. Opened in the calling process, it delivers into an Ernest mailbox, where an answer is taken for a value of the mailbox's type (§8.5).
- **It opens the port with `exit_status`.** The port then reports that the program has ended, and the module raises an exception, which faults the caller. Without the option a crash sends nothing, and the caller waits for an answer that never comes.
- **The program ends with its caller.** The process that opened the port monitors the caller and ends when the caller does, which closes the program's input. A C function that never returns does not notice, and runs on unless a thread of the program watches the input.

[`src/libs/ets`](../src/libs/ets) is a library built on the shim pattern (report Appendix G.1), shown with shorter documentation in Appendix D. A program names it with no flag, since the toolchain's libraries are on the load path already (§9.1).

### 8.7 Bitstrings

A bitstring builds and takes apart a binary format, a segment at a time:

```ernest
fn frame(bodySize : Int, body : Bytes) : Bytes =
    <<bodySize:size(16)-big, body:bytes>>

fn parseFrame(bytes : Bytes) : Option(#(Int, Bytes, Bytes)) =
    match bytes {
        <<bodySize:size(16)-big, body:size(bodySize)-bytes, rest:bytes>> ->
            Some(#(bodySize, body, rest))
      | _ ->
            None
    }
```

A segment's specifiers follow its `:`, joined with `-`. `size(N)` is the segment's width, in bits, or in octets for `bytes`. `int` and `float` are numbers: where no size is given, an `int` is 8 bits wide and a `float` 64. `bytes` is a nested `Bytes` value, of whole bytes. `utf8`, `utf16` and `utf32` are a character in that encoding. `big` and `little` are the byte order, `big` where none is given. A format states its byte order, and data in the host's own order comes through foreign code, which converts it. `signed` and `unsigned` are the sign of an `int`, `unsigned` where none is given.

A segment without specifiers is `int` of size 8, which is why `<<0, 1, 2>>` is three bytes. `int` binds to `Int`, `float` to `Float`, the `utf` forms to `Char`, `bytes` to `Bytes`.

In a pattern, `size(bodySize)` may name a variable bound by an earlier segment. A `match` over bitstrings ends with a clause that takes anything, as `parseFrame` does, since the compiler does not decide whether bitstring patterns cover every `Bytes` value.

A bitstring's total width is a whole number of bytes. A value that does not fit the width of its segment fails to match in a pattern, and faults when it is built. Report §5.11 has the rest of the rules.

A `Bytes` value is read with the `Bytes` module: `Bytes.size`, `Bytes.get` for one octet, `Bytes.slice` for a run of them, and `Bytes.toList` for all of them. `Bytes.slice(bytes, index, end)` answers the octets from `index` up to `end`, which it leaves out. Its third argument is an end index and not a length, so `Bytes.slice(<<1, 2, 3, 4, 5>>, 2, 4)` is `<<3, 4>>`. Text crosses with `String.toUtf8` and `String.fromUtf8`. A frame is taken apart with a pattern, as `parseFrame` does, and not octet by octet with `Bytes.get`.

### 8.8 Sockets

A server is a listener and a process for each connection. `Tcp.listen(host, port)` answers a listener, and `Tcp.accept(listener, ms)` the next connection, a socket, or `Left(Io.Timeout)` when none came within `ms` milliseconds. A server that accepts for as long as it runs has no time to give: `Tcp.acceptForever(listener)` waits without a limit, and answers `Left(Io.Closed)` once the listener has ended, before the call or while it waits.

A socket is read by pulling. `Tcp.read(socket, ms)` answers what has arrived, at least one byte, `Left(Io.Timeout)` when nothing did, and `Left(Io.Closed)` once the connection has closed; nothing the socket receives comes to a mailbox. `Tcp.readForever(socket)` reads without a limit, for a reader that reads for as long as the connection lives. A process waits on one thing at a time, so one that must wait on its socket and on its mailbox gives the socket to a reader of its own, as §5.5 teaches.

One process may read a socket while another writes to it, and a read that waits answers `Left(Io.Closed)` when the socket is closed. The host takes a write whole, whatever its size. A write given while the host holds nothing returns at once. A write given behind earlier bytes returns at once where it and the earlier bytes come to fewer than 8192 bytes. Otherwise it returns, within its milliseconds, once the host holds 4096 or fewer. When the kernel's buffer for sending is full, that wait depends on the far end reading (report Appendix E.18). A write answers `Left(Io.Closed)` once the far end has gone.

A protocol of lines is read with `Tcp.readLine(socket, limit, ms)`, or `Tcp.readLineForever(socket, limit)` for a reader with no time to give. Each answers the bytes through the next line feed, the line feed and any carriage return before it kept. A line longer than `limit` bytes comes in parts of `limit` bytes, its line feed in the last, so the far end cannot make the reader hold more than the limit. The bytes the far end sent after its last line feed, before it closed, come as a line with no line feed. The bytes after a line wait in the socket for the next read, of either kind (report Appendix E.18).

A line is bytes, and `String.fromUtf8` makes it text. A part that the limit cut may end inside a character, and so may a piece that `Tcp.read` answers. `String.fromUtf8Piece` reads text that comes in such parts: it answers a part's text, and the bytes of the character the part ends inside, which go before the next part (report Appendix E.5).

A server that sends each line back, and says it is still there every ten seconds:

```ernest
type Session = Arrived(line : Bytes, reply : Reply(Unit)) | Ended | Ticked(Int)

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
    let _ = spawn(fn() = reader(socket, me));
    let _ = Clock.alarm(10000, Ticked);
    talk(socket)
}

// Hands the session each line the socket gives, and then the connection's
// end. The session answers once it has written the line back. Until the
// session answers, a line waits in the socket, and not in the session's
// mailbox.
fn reader(socket : Address(Tcp.SocketMsg), talker : Address(Session)) : Unit =
    match Tcp.readLineForever(socket, 65536) {
        Right(line) -> {
            Address.callForever(talker, fn(reply) = Arrived(=line, =reply));
            reader(socket, talker)
        }
      | Left(_) ->
            send(talker, Ended)
    }

fn talk(socket : Address(Tcp.SocketMsg)) : Unit receiving Session =
    receive {
        Arrived(=line, =reply) -> {
            writeOrClose(socket, line);
            answer(reply, Unit);
            talk(socket)
        }
      | Ticked(_) -> {
            writeOrClose(socket, String.toUtf8("still here\n"));
            let _ = Clock.alarm(10000, Ticked);
            talk(socket)
        }
      | Ended ->
            Tcp.close(socket)
    }

fn writeOrClose(socket : Address(Tcp.SocketMsg), bytes : Bytes) : Unit =
    match Tcp.write(socket, bytes, 5000) {
        Right(_) -> Unit
      | Left(_) -> Tcp.close(socket)
    }
```

A socket lives until `Tcp.close`, unless a kill, a fault or its owner's death ends it. The session therefore closes the socket when a write answers a `Left`, and when its reader finds the connection gone. A close ends the reader's read too, so the session ends when it takes its reader's `Ended`. The session never ends while its reader waits in `Address.callForever`: that end would fault the reader (§4.5). A socket is owned by the process that accepted it and is killed when its owner dies. So the loop that accepts gives each socket to its session, `Tcp.give`, and a session that faults takes its connection with it. The processes of the socket and of the listener belong to the program. `Process.live` lists them, and a fault in one is reported under the function that opened it, `Tcp.listen` for the listener and `Tcp.acceptForever` for a socket (report Appendix E.18).

A socket `Tcp.connect` opens is owned the same way, by the process that connected. So where a function connects and may give up before it closes, as a block's `<-` gives up at a `Left`, it runs under `Process.run` (§5.2). Its process then ends as the function returns, and closes what the function opened.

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

`Tcp.close` returns once the bytes written are with the kernel, or dropped. The host drops what it still holds once 5 seconds have passed since the close, or since it last gave the kernel any bytes, and resets the connection. Bytes the far end sends as the socket ends reset the connection too, so a program whose far end may send reads until a read answers `Left(Io.Closed)` before it closes (report Appendix E.18). A program learns that the far end took what was written only from what the far end sends back. A process that cannot wait kills the socket, `kill(Process.fromAddress(socket))`. The host then sends the bytes it holds for the socket as it does at a `Tcp.close`, while the program runs.

`Tcp.listenTls` and `Tcp.connectTls` open a listener and a socket over TLS, and a program accepts, reads, writes, gives and closes them with the same functions. A listener takes connections of its address's family alone, so a server for IPv4 and IPv6 opens `"0.0.0.0"` and `"::"` on one port (report Appendix E.18). A program that speaks HTTP opens its connection with `Tcp` and reads and writes it with `http`, one of the [packages](../site/packages.md).

### 8.9 A program of the host

`Os.run` runs a program the host has. It gives the program its input. Once the program has ended, `Os.run` answers the program's exit status and what it wrote, or an `Io.Error` where the program could not start. The program's name is found as the host finds a command, and each argument reaches it as it is, with no shell between:

```ernest
export fn main() : Unit =
    match Os.run(Os.command("echo", ["hi"]), 5000) {
        Right(finished) -> Io.print(String.fromUtf8Lossy(finished.stdout))
      | Left(error) -> Io.printlnError(Io.errorText(error))
    }
```

`Os.command(program, arguments)` is the command of a program and its arguments alone. The command's input is empty, and the program inherits the calling program's environment and runs in the directory the calling program was started in. A command with input, another environment or another directory updates the matching field. `Os.Command(..Os.command("sh", arguments), environment = Os.Inherited([#("LANG", "C")]))` sets a variable over the inherited ones, and each variable is a pair. `String.fromUtf8Lossy` gives the text that the bytes of `finished.stdout` hold, and shows a byte that is not UTF-8 as U+FFFD. The last argument of `Os.run`, `5000`, is how many milliseconds the program may take. After that, `Os.run` kills the program and answers `Left(Io.Timeout)`.

```console
$ ern run echo.erc
hi
```

`Os.start` starts a program to talk with while it runs. `Os.write` feeds it, `Os.read` answers what it wrote, piece by piece, and `Os.signal` sends it the host's termination, hangup or interrupt. The running program is a process, which `kill` ends and `monitor` watches (report Appendix E.23). `Os.startTerminal` starts one under a pseudo-terminal of a given size, for a program that reads and writes a terminal.

### 8.10 Exercise

A service `Registry`, with `type Msg = Register((Int) -> Int)` and a binding `registry` that holds its address, runs on the peer `foo`. A program on another node declares `let service : Peer.Service(Registry.Msg) = Peer.service("registry")`. The program means to find the service through `service` and to send it `Register(fn(x) = x + 1)`. What happens, and how does the function get to the service?

## 9. Tools

The tools are one command, `ern`, and a mode for Emacs. `ern --help` lists the jobs, and `ern build --help` lists a job's options. Report §11 defines each job and each option.

### 9.1 Building

- `ern build hello.ern` compiles one module to `hello.erc`, beside it.
- `ern build --build-root build src` compiles every module under `src` in dependency order, mirroring the tree into `build`. A module is compiled again only where report §11.1 says, as when its source changed, or an *interface* it uses, what a module exports with its types. A `.erc` whose source is gone is removed.
- `--source-root dir` names the directory a module's namespace is read from, as §7.1 describes.
- `--load-path dir` adds compiled modules from outside the tree, such as a build of the program's own modules made elsewhere, and may be given more than once. A library other than the toolchain's libraries is a package (§9.6). The toolchain's libraries, report Appendix G, are on the load path already, after every directory `--load-path` adds.
- `--emit-erl` writes the Erlang the module compiles to, for reading.
- `ern doc file.ern` writes the module's documentation to standard output as CommonMark (report §11.4). It reads the compiled forms of the modules that the module uses, under the build's roots. So after the directory build above, it is given both roots: `ern doc --source-root src --build-root build src/file.ern`. `ern doc src` writes a page for each module under `src` and an `_index.md` that lists them. For the standard library's root, it writes a `prelude.md` as well.
- `ern doc --man` renders a manual page instead. For one module it writes the page to standard output, and for a directory it writes a file for each module into the `man3` of the doc root. `ern doc --man --build-root build src` writes the page of a module `Shapes` as `build/man3/Ernest.Shapes.3ern`, and `man -M build Ernest.Shapes` shows it.
- `ern format file.ern` lays the module out in the one layout report §11.6 states, and `ern format src` every module under `src`. Only line breaks and spaces change, and one spelling changes too: a field given its own name is written as a pun. Every comment stays where it was. `ern format --check src` names each module not laid out and changes none. `ern format - < file.ern` writes the module as `ern format` would lay it out, to standard output, and changes nothing.
- `ern unpack` unpacks each package that the program's manifest names, from the package's archive into `lib`, once the archive's digest matches the package's entry. It reads no network (§9.6).
- `ern install leaf-1.2.0` puts a package from its directory into the installation of Ernest, and builds it there. `ern install leaf-1.2.0.tar.gz` does the same from the package's archive. `ern uninstall leaf` takes it out, and `ern install` alone builds every installed package again (§9.6).

### 9.2 Running

- `ern run hello.erc` runs `main` and exits with status 0 when it returns. It runs the compiled form as it stands and reads no source. Every fault is printed on standard error as it happens, with its spawn site and cause. The status is 1 when the entry process faults (§6.3) or is killed. A killed entry process is reported by its site and `killed`, `Hello.main killed`.

  A termination first tells the processes that subscribed with `Os.subscribeTermination` (§8.2). The runtime says on standard error that it waits for them, and names each subscriber as it answers. It prints nothing of the signal itself. `ern run` ends by the signal, once a foreign function whose native code runs long has returned (report §12). A shell reports its status as 128 plus the signal's number: 143 for a termination.
- `--main name` runs another exported function of the module, of no arguments, instead of `main`.
- `--load-path dir` adds compiled modules and Erlang `.beam` files the program needs (§8.6).
- `--libs-dir dir` adds the `ebin` of each Erlang application under `dir`, so one flag serves a program whose foreign functions call several of them.
- `--package-dir dir` names the program's root package where the program is started from another directory (§9.6).
- `ern test module.erc` runs the module's tests, and `ern test dir` those of every module compiled under the directory. It exits with status 1 unless every case passed and no process faulted during the run, apart from the processes that §7.1 leaves out. The module's top-level bindings are evaluated first, so a service binding starts its service under `ern test` as under `ern run`. `ern test` takes `--load-path`, `--libs-dir` and `--package-dir` as `ern run` does.
- `ern shell`, with or without a file, starts the shell (§1.2). A file's `main`, or the function `--main` names, runs beside it. `--source-root dir` names where `:load` finds a module's source, and `--config-dir dir` the configuration directory. The shell takes `--load-path`, `--libs-dir` and `--package-dir` as `ern run` does.
- `ern shell --config-dir dir --attach name` attaches the shell to the peer `name` that `dir` lists. The session runs on that node, with every module of its build in scope. `:load` and `:reload` send a module's source there as text, or `:load` takes the node's own compiled form where its load path holds one. The terminal and the files stay with the shell's own node, started from `dir`, and `name` lists that node without an address. `:quit` leaves, and what the session started keeps running (§8.4). §5 of the deployment guide shows how an operator uses an attached shell.
- `ern config --config-dir dir` makes the configuration that a node with peers needs, in `dir` (§8). The node listens where `--listen address:port` says, and without it only dials. `--peer-dir other` names the directory of a node on this machine. `ern config --config-dir dir --peer-dir other` lists the node of `other` in the configuration of `dir` (report §11.3). `ern run --config-dir dir` runs the program as the node of `dir`.
- `ern reload --config-dir dir` has the running node read its configuration again. Before it signals the node, it reads the directory as the node would, and refuses a configuration that the node would refuse, with status 1.
- `ern stop --config-dir dir` has the running node end, and returns once it has (§8.2).

### 9.3 The shell

§1.2 teaches inputs and the first commands, `:type`, `:doc` and `:help`. Of the others, `:browse` lists a module's exports, `:load` puts a module in scope and `:reload` brings in what changed. `:bindings` and `:forget` manage what the session has declared and its `use`s. `:processes` shows what runs, and `:faults` what has faulted, a line for each fault without its trace. `:set` sets timing, the rows that show what programs write (`:set rows`), and the depth and the length to which values are printed. `:output` sends what programs write to a terminal or a file, and `:keys` lists the keys the shell binds at a terminal.

An input runs in a process of its own. At a terminal `C-c` abandons the input being typed. It also ends an input that runs, and that input answers `Killed`, the reason a `Down` gives for a process ended from outside (§5.3). Where the input was waiting, `Killed` is followed by the frame it waited in and its callee, as a deadlock's line names them (§5.4). The session and its bindings are kept.

A `let` at the prompt binds a name on the node where the session's inputs run. No peer has that name, so a function that captures it is not started on a peer. After `let below = 2000`, `Peer.compute("foo", fn() = below + 1, 5000)` answers `Left(Io.NotLoaded("the binding $Session1.below has no value here"))`, and the peer writes the reason on its standard error too. A local of a block that the lambda captures crosses with it, as a value: `{ let n = below; Peer.compute("foo", fn() = n + 1, 5000) }` answers `Right(2001)` (§8.1; report §11.2, *Inputs*).

A `use` at the prompt is the session's. After `:load Shop.Order` and `use Shop.Order`, every later input writes `Order.parse`, and `Shop.Order.parse` is refused for its shorter form, as in a module (§7.1). `:bindings` lists the `use`, and `:forget Order` drops it.

A command may be shortened to a prefix of its name that begins no other command's name, such as `:br` for `:browse`. `:b` begins `:bindings` too, and the shell says so.

**Completion.** `Tab` completes a word by its prefix or by its word starts, `S.pS` to `String.padStart`. After a value the session knows and a `.`, it completes the fields the value's type selects: `it.co` to `it.count`. It offers only what may stand there: a type or an alias where a type stands, a constructor in a pattern, and a field inside a named constructor's parentheses. After a leading `:` it offers a command, and then what the command takes.

A name that is the only candidate is completed and shown under the line with its type. A second `Tab`, or a `Tab` with nothing to add, lists the candidates under the line alphabetically, until the next key. With no word begun, as after `f(`, the candidates are the session's names, the last segments of its `use`s, the modules in scope, and the prelude's names other than its constructors. `Tab` offers every other name once its first letters are typed. At the start of a row `Tab` indents instead.

`Shift-Tab` shows a name's declaration, `String.trim(text : String) : String`, what it does, and the release it appeared in. Pressed again, it shows the name's documentation. Inside a call, where the cursor is on no documented name, it shows the callee's signature with the parameter at the cursor marked, and inside a constructor it shows the constructor's fields.

**Loading and reloading.** `:load Words` puts the module `Words` in scope. It compiles `words.ern` under the source root. Where a compiled form beside the source or on the load path was compiled from that source, it takes the form instead. It says which it did: `Words, compiled from words.ern` or `Words, from words.erc`. `ern shell words.erc` starts with the compiled module in scope as it was built, and compiles nothing. Naming a module does not load it, since loading evaluates the module's bindings, which may start processes. The shell answers a name not in scope with the `:load` that would put it there.

`:reload` compiles and loads again each loaded module whose source has changed. It also compiles and loads again each loaded module that depends on a changed interface, or whose code references a changed definition. Where one of them does not compile, `:reload` loads none of them. A declaration made in the session that references what changed is compiled again too. If it no longer compiles, it leaves scope, and the reload goes on (report §11.2).

`:load` and `:reload` both evaluate a module's top-level bindings, so a service the module declares starts. After a reload, a service of the new version runs beside the old one. Where the process of the new version offers a service, as the counter does in §8.2, *The program's end*, it finds the service held by the process of the old version. It waits for that process to end, and then takes the service.

`kill(Process.fromAddress(old))` ends the old process, where `old` is its address, held by a binding made before the reload. The old process also ends at a request of its protocol that makes it first write what it keeps. The service moves to the new process at the old process's `Down`. A `kill` loses what the old process counted since it last wrote, so a service that must lose nothing writes at each change, or on request.

Processes running the old version go on running it, and a binding that holds one of its functions keeps that function: a reload unloads nothing. A binding made before a reload keeps the type it was checked under. Where the reload changed a type, the binding has the previous version's type, which prints as `Counter$1.Msg`. A message of the new version sent to the binding is a type error. A type's name means the current version, so the previous version's types are gone from the session. A process of the previous version is reached only through values bound while that version's types were in the session: its address, and a constructor of its type bound beside the address (report §11.2).

**The terminal.** At a terminal the shell edits the input with Readline's Emacs keys, which `:keys` lists. It stands the cursor for a moment on the bracket that a typed `)`, `]` or `}` closes. It keeps a history across sessions, and `C-r` searches it. An input the parser cannot finish takes another line, and `M-Enter` adds one whatever the parser says. In an input of several lines the up and down arrows move between its lines. From the first line the up arrow walks the history, and from the last line the down arrow does.

What programs write appears in a region at the foot of the screen, apart from the inputs. Unless the environment sets `NO_COLOR`, the shell shows a fault, an error and a refused command in red, dims a result's type and styles documentation. A line wider than the screen wraps as it is typed.

The history is kept in `$HOME/.ernest/history`. When the shell starts it runs the inputs in `$HOME/.ernest/startup`, and then, if `--config-dir` names a configuration directory, those in its `startup`. The shell runs nothing from a directory it only starts in. A startup line may be a command, and one that fails is reported with its file and line.

### 9.4 Emacs

`editors/emacs/ernest-mode.el` highlights Ernest, indents it as `ern format` lays it out, and lets `M-x compile` with `ern build` jump to each error. [`editors/emacs/README.md`](../editors/emacs/README.md) says how to load it and what it leaves to the editor's own configuration.

### 9.5 Running a program as a service

A program meant to keep running is left to the operating system's service manager, which starts it, restarts it and keeps what it writes. A service here is a service of the operating system, not of §6.5. The deployment guide, *Running Ernest*, teaches it in [section 1.5](deployment.md#15-under-a-service-manager): a unit for systemd, the journal that keeps both streams, a stop, a reload and a restart, and the statuses a manager reads.

### 9.6 Packages

A *package* is a directory that holds a *manifest*, the file `package.conf`. The package keeps its Ernest under `src` and its version in the file `VERSION`. `ern install` puts a package into the installation of Ernest once, and a program in any directory then uses it. A *project* is a directory whose manifest names each package it uses, at one version. The project uses those packages alone, and `ern unpack` unpacks each one from its archive under the project's `lib` (report §11.9).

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

The manifest's `ernest` is the least release of Ernest the package is written for, and its `packages` names the packages its modules use, here none. The package `leaf` provides the namespace `Leaf` and what stands under it, and no other namespace: its modules are `src/leaf.ern` and the modules under `src/leaf/`.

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

`ern install` copies the package's directory into the installation and builds it there. It writes the manual pages of the package's modules beside Ernest's pages, and says nothing. A job started where no `package.conf` stands takes the installation's package as its *root package*. The modules of each installed package then stand on the job's load path. `:load Leaf` in `ern shell` finds `Leaf` too. `man Ernest.Leaf` shows its page where the installation's `bin` is on `PATH`, which `man` reads to find its pages; otherwise `man -M` names the `share/man` beneath the installation's prefix, `man -M ~/.local/share/man Ernest.Leaf`.

The installation stands beneath the prefix Ernest was installed under. An installation under `/usr/local` takes `sudo ern install`. Where `sudo`'s own `PATH` finds no `erl`, as with an OTP built by kerl, the command is `sudo env PATH="$PATH" ern install`. An installation that `make install PREFIX=$HOME/.local` made takes no `sudo`. An `ern` that runs from its checkout holds no installation. It refuses `ern install`, and names the `make install PREFIX=dir` that makes one.

`ern install` with no argument builds the installed packages again and names each with its version:

```console
$ ern install
ern install: leaf 1.2.0 is installed
```

An installation holds one version of a package. `ern install` of another version replaces the installed one, and builds again each installed package that uses the package. Where that build fails, the version that stood is put back. `ern uninstall leaf` takes the package out, its pages with it:

```console
$ ern uninstall leaf
$ ern run words.erc
ern run: no module Leaf, which Words names, on the load path
```

When a new Ernest is installed, it keeps the packages but not their builds, since one `ern` refuses a module that another `ern` compiled. Its `make install` says `kept: leaf 1.2.0; ern install builds them`, and `ern install` with no argument builds them.

**An archive.** A package travels as an archive named by the package's name, `-` and its version. The archive holds one directory of that name:

```console
$ tar -czf leaf-1.2.0.tar.gz leaf-1.2.0
$ sha256sum leaf-1.2.0.tar.gz
bbba7f66…  leaf-1.2.0.tar.gz
```

The digest is 64 hexadecimal digits, cut short on this page. Yours differs, since `tar` records each file's time and owner. Here `tar` makes a stand-in for this page's steps, and an archive for others to download is made from a tag (*A release*, below). `ern install leaf-1.2.0.tar.gz` installs the package from its archive as from its directory.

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

An entry's `version` is the version the program is built with. Its `url` says where the archive is downloaded from, and its `sha256` is the archive's digest, written whole. Only `ern unpack` reads `url` and `sha256`. It refuses an entry that it must unpack and that has no `sha256`, and where the archive stands in `lib`, the refusal gives the archive's digest.

A job started in `chart` reads its manifest. `chart` is then the job's root package, in place of the installation's package. `leaf` is a *named package*, which stands under the root package's `lib`. No installed package stands on the job's load path. A job refuses a named package that is not there:

```console
$ cd chart
$ ern build src
ern build: package.conf: leaf 1.2.0 is not under lib; ern unpack puts it there
$ ern unpack
ern unpack: package.conf: leaf 1.2.0 is not under lib; download https://example.org/leaf/leaf-1.2.0.tar.gz to lib/leaf-1.2.0.tar.gz
```

`ern unpack` reads no network: it makes `lib` where there is none, and says what to download and where to put it. Here the archive made above stands in for the download:

```console
$ cp ../leaf-1.2.0.tar.gz lib
$ ern unpack
$ ern build src
$ ern run build/main.erc
to be or not
```

`ern unpack` checks the archive's SHA-256 against its entry's, unpacks it as `lib/leaf`, and says nothing. `ern build` builds each named package into its own `build`, `lib/leaf/build`, and then the program's `src` into `build`. `ern run`, `ern test` and `ern shell` find a named package's modules there.

A package's Erlang (§8.6) stands compiled under its `ebin`, with its `priv` beside it. No job compiles it, and `ern run`, `ern test` and `ern shell` put that `ebin` on the load path.

**Every package is named in the root.** The root package's manifest names every package the program loads, including those a named package uses. In a named package's manifest, an entry names a package at the least version the named package works with. The root package's entry for the same package says that version or a later one. `ern build` refuses a build where it does not: `ern build: package.conf: mid 0.4.0 needs leaf from 1.3.0, and the entry for leaf says 1.2.0`.

**A package that uses another.** `mid`, a package whose modules use `Leaf`, names `leaf` in its own manifest at the least version it works with. It is built and tested where it stands, as a project is, with an archive of `leaf` under its own `lib`. `ern install` then builds it over the installed `leaf`. Until a `leaf` of that version or later is installed, it refuses `mid`: `ern install: mid 0.4.0 needs leaf from 1.3.0, and leaf 1.2.0 is installed; ern install puts a later one there`.

No job chooses a version. To move to a new version of a package, edit its entry. A job then refuses what stands under `lib`: `ern build: package.conf: the entry for leaf says 1.3.0, and lib/leaf holds 1.2.0; remove it, and ern unpack puts 1.3.0 there`.

**What a digest promises.** `ern unpack` unpacks only an archive whose SHA-256 is its entry's, so what it puts under `lib` is what that archive holds. The digest promises nothing of a `lib` filled by hand or changed since. A build reads `lib` as it stands and checks only a named package's `VERSION`. `ern unpack` skips a package that stands at its entry's version.

So a file changed after it was unpacked is built as it stands, and so is a checkout linked as `lib/leaf` (below). Removing `lib/leaf` and running `ern unpack` checks the digest again.

**A package that calls C.** Its NIF or its port program stands in its `priv`, built on the machine that made its archive. No job builds a package's C, so the archive serves only a machine with the same processor and operating system, and system libraries no older. On any other machine, the first call that reaches the C faults, and the host says why it could not load the C (report §11.9, §12.3). Such a package says in its README which machines its archive serves, and how it is built and installed on another.

**Started from another directory.** A job reads the manifest of the directory it is started in, and looks for none in a directory above. Started elsewhere, it takes the installation's package, and the program finds no `leaf`: in *Installed once*, `ern uninstall leaf` took it out of the installation. A job started below a package's own directory, in its `examples` or its `src`, takes the installation's package too. It runs over the installed version of the package, not over the version in the checkout.

```console
$ cd ..
$ ern run chart/build/main.erc
ern run: no module Leaf, which Main names, on the load path; ern run read the installation's package, and --package-dir chart reads the package chart/build/main.erc stands in
$ ern run --package-dir chart chart/build/main.erc
to be or not
```

`--package-dir dir`, of `ern run`, `ern test` and `ern shell`, names the root package in place of the directory the job is started in. A program installed on a machine is started so: its launcher, or its service manager's unit, names the directory that holds its `package.conf` and its `lib` (the deployment guide's [section 1.5](deployment.md#15-under-a-service-manager)).

**A package worked on beside its program.** Its checkout is linked under the project's `lib` at the package's name, in place of the unpacked package. Here a copy of the package made above stands in for the checkout:

```console
$ cd chart
$ cp -r ../leaf-1.2.0 ../leaf
$ rm -r lib/leaf
$ ln -s ../../leaf lib/leaf
$ ern build src
$ ern run build/main.erc
to be or not
```

The entry names the package and the version the checkout's `VERSION` holds, `{"name": "leaf", "version": "1.2.0"}`. It needs no `url` and no `sha256`, since `ern unpack` skips a package that stands at its entry's version. `ern build src` writes the checkout's own `build`, `../leaf/build`, before the program's, so an edit in the checkout is in the program's next build.

When the checkout's `VERSION` moves on, the build refuses the link until the entry follows it:

```console
$ echo 1.3.0 > ../leaf/VERSION
$ ern build src
ern build: package.conf: the entry for leaf says 1.2.0, and lib/leaf holds 1.3.0; change the entry to 1.3.0 to build the link
```

`ern unpack` run meanwhile takes the link away, since `lib` still holds the entry's archive, and unpacks 1.2.0 in its place. Once 1.3.0 is released, the entry gains the `url` and the `sha256` of the 1.3.0 archive. Removing the link then lets `ern unpack` unpack that archive where the link stood.

**A release.** A release of a package is a commit whose `VERSION` says its version, a tag on that commit, and an archive made from the tag. A package's checkout is already a git repository. The checkout linked above is made one here:

```console
$ cd ../leaf
$ git init -q
$ git add package.conf src VERSION
$ git commit -q -m "leaf 1.3.0"
$ git tag v1.3.0
$ git archive --prefix=leaf-1.3.0/ -o leaf-1.3.0.tar.gz v1.3.0
$ sha256sum leaf-1.3.0.tar.gz
b7b07d25…  leaf-1.3.0.tar.gz
```

`git archive` packs the files that git holds at the tag, under the directory that `--prefix` names, and leaves out what a build wrote. The archive that GitHub makes of a tag does not serve as the package's archive. Its directory is named after the repository, and the name of the repository often differs from the name of the package. `ern unpack` refuses such an archive, here one of a repository `ernest-leaf`: `ernest-leaf-1.3.0 stands outside leaf-1.3.0`.

Publish the archive at the address its `url` will give, on GitHub as a file of the tag's release. Never put another archive in its place: other projects' entries hold its digest, so a changed archive is a new version. The package's README gives the entry, with its `url` and its `sha256`, for a reader to copy.

The `ebin` and the `priv` of a package with Erlang or C are built and not held by git, so `git archive` leaves them out. `make release` of [ernest-template](https://github.com/ernest-language/ernest-template) builds them and packs them into the archive. *A package that calls C*, above, says which machines such an archive serves.

## 10. From Erlang

Ernest runs on the Erlang runtime, and an Ernest program is processes that send messages, as in Erlang. What an Erlang programmer knows mostly carries over. What differs is where the types reach.

**What carries over.**

- A process is a function that loops by a tail call and keeps its state in its arguments.
- `receive` selects a message by pattern and leaves the others in the mailbox. `after` gives a timeout in milliseconds.
- Messages from one sender arrive in the order they were sent.
- `monitor` delivers a message when a process dies, whatever the reason. `monitorRestarts` delivers one at each restart in place too (§6.5). `kill` ends a process from outside.
- `Address.call` is `gen_server:call` with a timeout. It answers `None` for a timeout and for the callee's end or restart alike. `Address.callForever` is the call without a timeout. Its fault carries the callee's cause where the callee faulted, and otherwise says how the callee ended (§4.5).
- The shell's `:load` is `c()` and `l()` as needed: it compiles the module's source, but loads the compiled form instead where that form was made from the source. Nothing loads by being named, since loading a module runs its top-level bindings, which Erlang's modules do not have.
- Integers are exact and of arbitrary precision, to the limit of Erlang's integers. On `Int`, `/` is Erlang's `div` and `%` is `rem`.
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
| `erlang:send_after(1000, self(), tick)` | `Clock.alarm(1000, Tick)`, into the caller's own mailbox (§5.5) |
| `receive P -> E after 1000 -> T end` | `receive { p -> e \| after 1000 -> t }` |
| `=:=`, `=/=`, `=<` | `==`, `!=`, `<=` |
| `andalso`, `orelse`, `not` | `&&`, `\|\|`, `!` |
| `#{k => v}`, `maps:get(K, M)` | `Map.fromList([#(k, v)])`, `Map.get(m, k)`, which answers an `Option` (§2.5) |
| `R#person.age`, `R#person{age = 2}` | `r.age`, `Person(..r, age = 2)` (§2.4) |
| `io:format("~p~n", [X])` | `Io.println(Io.show(x))` |
| `-module(m).`, `-export([f/1]).` | the file's path names the module, and `export fn f` exports (§7.1) |

**What differs.**

- A mailbox has a type, so a message not of the mailbox's type is a compile error, not a message that sits in the mailbox forever. A message of the mailbox's type that no clause takes still sits there (§4.4).
- A function says in its type whether it receives, `receiving M`, and one that only sends says nothing (§3.4).
- A wait for a time alone is not written with `receive` (§4.4): `timer:sleep` is `Clock.sleep`, and `erlang:cancel_timer` is `Clock.cancel` (report Appendix E.15).
- A failure is a value, a message, or a fault (§6): there are no exceptions, no `catch` and no `try`.
- `{ok, V}` and `{error, E}` are written `Right(v)` and `Left(e)` of an `Either`, and a result whose failure has nothing to say is an `Option` (§6.1). At a foreign call the two are different terms (§8.6).
- There are no list comprehensions: `List.map`, `List.filter`, `List.filterMap` and `List.flatMap` write them (report Appendix E.2).
- There is no process dictionary: a process keeps its state in its arguments (§4.1).
- There is no `logger`. A program writes to standard error with `Io.printlnError`, or with `Io.log`, which puts the time first where the lines of `ern` on standard error carry a time (§8.2). `ern run` itself reports every fault on standard error (§6.3).
- There is no `hibernate`.
- A process watches another only through a monitor. A process that must die with another monitors the other and returns: there are no links and no exit signals.
- A `Down` may come before or after the last message of the process that ended, while Erlang's `'DOWN'` comes after that message. The runtime sends the `Down` itself, which serves across restarts in place and across nodes alike (§5.2).
- A node keeps no registry of its own processes (§6.5). Code reaches a process through an address the code was given. Where Erlang registers a name for any code to reach the process by, a top-level binding holds its address. Where Erlang registers a name to find the process again after a restart, `restarting` restarts the process in place, so its address stays good across its faults. The binding holds that address for the program's life. Where another node reaches the process by name, the process is offered under a service's name and found there (§8.2). An offer that finds the service held answers with the process that holds it, so a name has one process on a node.

  Addresses cannot be compared, but the processes behind them can: `Process.fromAddress(a)` is a pid without the right to send.
- Constructors are the tags: there are no atoms in the language, and `Foreign.atom` makes one for a foreign call.
- There are no OTP behaviors. A server is a `receive` loop with `Reply`, restarted in place by `restarting` and reached through a service binding (§6.5). A supervision tree is the standard library's `Supervisor`, whose children are restarted in place so that their bindings keep their addresses (§6.6). Nor is there a `gen_statem`: each state is a function with a `receive` of its own, and a state passes to the next by a tail call.
- A running program replaces its code by a message that carries the new function (§4.6). A new version of a module arrives by the shell's `:reload`, by `Code.load` (§8.4), or with a peer's spawn or compute (§8.1).
- `erpc:call(Node, F)` is `Peer.compute(name, f, ms)`, which runs `f` in a process started on the peer named and answers its value or an `Io.Error` (§8.1).
- There is no `net_kernel:monitor_nodes`: when a peer is lost, each monitor on its processes delivers a `Down` with the reason `Unreachable` (§8.2).
- A function value does not travel to another node in a message: the compiler refuses a service or a spawn that would take one. A spawn or a compute names its function by hash and carries to the peer the definitions the peer lacks (§8.1, §8.3).
- ETS is a library outside the standard library, [`src/libs/ets`](../src/libs/ets) (§8.6).
- Nodes talk by Erlang's distribution over TLS, with no port mapper and no mesh. A node accepts a peer whose key it lists. Nodes of different builds connect where they stand on one floor (§8), and name by hash what they share (report §8.7).

## 11. The design

The rules of the guide follow from the five principles of report §0: least surprise decides; one way, one job; nothing invisible; simple to parse; and small. §0 also says how Ernest stands to the runtime beneath it. [Why Ernest](why.md) argues the design the principles give, a claim at a time.

## 12. Answers to the exercises

**§1.5.** (a) compiles, and gives `main` the type `() -> String`: `Io.debug` returns its argument, and inference takes the body's type. It sends to standard error's process, and a function that only sends receives nothing, so its type names no mailbox. `ern run` refuses it, since an entry point is a function of no arguments that returns `Unit` (§7.1). (b) is refused when it is built: `: Unit` declares the result, and the body is a `String`. With `Io.println`, as §1 writes it, both compile to `() -> Unit`, and `ern run` runs both.

**§2.11.** (a) and (d) compile. Every constructor of `Reading` has `unit`, with one type, so `r.unit` reads it whichever constructor built `r`.

(b) is refused: every constructor has `value`, but an `Int` in `Count` and a `Float` in `Ratio`, so the read would have no one type, `Reading has no field value of one type` (§2.4).

(c) is refused: `..r` would copy `value` from a `Ratio`, and `r` may be a `Count`, so `..` is allowed only on a type with one constructor.

(d) asks which constructor built `r`, and each clause binds `value` at its own constructor's type; a pattern may leave out the fields it does not need.

**§3.6.** `map2`'s inferred type is `((a) -> b receiving e, a, a) -> #(b, b) receiving e`. The call binds `a = Int`, `b = Unit`, and `e` to none: the function only sends, so it receives nothing, and nor does the call.

**§4.8.** (a) No. The deadline bounds only the caller's wait. The callee may still be computing, and may answer later; an answer that comes late is dropped, and the work the callee did is not undone.

(b) The counter answers: the relay sends the `Get` on with its reply, and the counter answers it as it answers any `Get`. With `answer(reply, 0)` after the `send` the program still compiles, and the reply is answered twice. The caller gets the answer that comes first, and the other is dropped (§4.3). The first is most likely the relay's `0`, since the counter answers only once it has taken the `Get`. Nothing checks that a reply is answered once, so a relay leaves the answer to the process it hands the reply to.

(c) The type gains `Reset(Reply(Int))`, and `count` gains the clause `Reset(reply) -> { answer(reply, total); count(0) }`. Without the clause the program still compiles. A `receive` takes the messages its clauses match and leaves the others in the mailbox (§4.4), so the `Reset` waits there for a clause that never comes. The `Address.call` that sent the `Reset` answers `None` at its deadline, and the counter goes on serving `Inc` and `Get`. A `match` must cover its type, and a `receive` need not: when a protocol gains a request, giving it a clause is left to the programmer.

**§5.7.** (a) No. As written, pong prints before it answers. `Io.println` returns once standard output has taken the line (report §12.1), so ping, which waits for the answer, cannot print its next line first. With the print below the `answer`, ping is free to print `ping 2` while pong has still to print `pong 3`. Ping and pong are two senders to standard output: the call ordered them, and once the call has returned, nothing does.

(b) `report` then receives, so it has a mailbox type of the result and the `Down`. Its wait has three clauses. The first takes the result. The second takes a `Down` with `Returned` and waits on, since a worker that returned sent its result before it returned. The third takes any other `Down`, which says the worker died. Without the second, job 1 may print `job 1: 1` or that the worker died. The result comes from the worker and the `Down` from the runtime, two senders, so either may be received first (§5.1). Where the `Down` comes first, the wait answers though the worker did its work, and the result arrives afterwards, for the next wait to take. A run seldom shows it; the report promises no order. `Process.run` makes that wait once, and answers with one value.

Without the second clause, job 2 is misreported on nearly every run. Where job 1's result came first, job 1's `Down` still waits in the mailbox, and job 2's wait takes it for its own worker's.

**§6.7.** `main` faults with the cause `first of an empty list`. Since `main` is the entry process, the program ends, and `ern run` prints the fault: `Main.main faulted: first of an empty list` for a `main` in `main.ern`. To give the case to the caller, return `Option(Int)`, as `List.get` does: `[] -> None`.

**§7.4.** (a) Yes. The boundary of an abstract type is its module, so every definition in `stack.ern` may name the constructor, a helper or a test included. `main.ern` writes `Stack.push(Stack.empty, 1)`: another module sees the type and its operations, never the constructor, so `Stack.Stack([1])` is refused.

(b) The two bags. A list's elements have one type. `hashed` is an `Operations(Set(Int), Int)` and `ordered` an `Operations(OrderedSet.Set(Int), Int)`: an operations record keeps the representation in its type, so the two records are of two types, and a list of both is refused. Both bags are a `Bag(Int)`, since a record of closures hides the representation in its functions.

(c) `fn firstTwo(list : List(a)) : List(a) needs a.compare = List.take(sorted(list), 2)`. It calls `sorted` at its own type variable, so it declares the requirement and passes on the member it is given. The call writes nothing: the compiler supplies `Int.compare`.

**§8.10.** The build stops at the service: `Peer.service names a service at Registry.Msg, which is bound to its node, since it holds a function` (§8.3). The registry's address is bound too, so no process on `foo` can be given it. A spawn on `foo` names the service's binding instead, and on `foo` that binding is `foo`'s own: `Peer.spawn("foo", fn() = send(Registry.registry, Registry.Register(fn(x) = x + 1)), 5000)`. The function may be written in any module: the spawn carries to `foo` what `foo` lacks, and the spawned function runs, since `Registry.registry` has its value there (§8.1, report §8.7).

## 13. Reading further

The programs under [`examples/`](../examples/README.md) are complete, each read in one sitting. [`examples/README.md`](../examples/README.md) lists them in two groups, with what each shows and how long it is. *Bread and butter* is work you know, written in Ernest, and the other group is *What Ernest adds*.

Libraries and programs written in Ernest, each in a repository of its own, are listed in [`site/packages.md`](../site/packages.md).

For the language rules themselves, the report is the authority: [`report/language.md`](../report/language.md), the language, [`report/runtime.md`](../report/runtime.md), the runtime, [`report/toolchain.md`](../report/toolchain.md), the toolchain, [`report/shell.md`](../report/shell.md), the shell, and [`report/library.md`](../report/library.md), the standard library. Appendix F glosses every technical term.

[Why Ernest](why.md) argues why Ernest looks as it does, and the [frequently asked questions](faq.md) answer the questions a reader of this guide brings from Gleam, from Erlang or from Unison. Behind both stands [`docs/log/`](../docs/log/README.md), the dated record of the design decisions, with what was tried and rejected.
