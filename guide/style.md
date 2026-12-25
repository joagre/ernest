# Style

What a program written in Ernest looks like: what a tool writes, what the report asks of a library's names, what the standard library does beyond that, and the names that recur in every program. It assumes [*Programming in Ernest*](language.md), whose words it uses, and cites the report, Ernest's definition under `report/`, by section, Appendix E being the standard library's. The first is written for the writer by `ern format`, and the second binds a library, a set of modules a program uses beside the standard library's (report Appendix E.0). The rest is what the standard library does, and a program that does the same reads like the library it calls.

## What a tool writes

`ern format` writes one layout, which has no options (report §11.6):

- A step of indentation is four spaces.
- A line fits within 100 columns where the layout can make it.
- A function's body begins on the line after its head's `=`.
- A `match`, a `receive` and a block run over lines.
- A bracket that does not fit holds one item a line.
- A field whose value or pattern is its own name is a pun, `Desk(=local, size = s)`, not `Desk(local = local, size = s)` (report §5.6, §5.10).

`ern format src` lays every module under `src` out so, and `ern format --check src` names one that is not. A file's name is lowercase words joined by `_` (report §11.1), and the module's name is read from it, `kv_parser.ern` for `KvParser` (report §4.2).

## What the report asks of a library's names

Appendix E.0 has four admission rules, which decide whether an operation is the standard library's, and eleven *shape rules*, which give an operation its name and its arguments.

The eleven shape rules bind a library outside the standard library too:

- **Rule 1.** The *subject*, the value an operation acts on, comes first and its *callbacks*, the functions passed to it, last, so that `x |> f(a)` is `f(x, a)`.
- **Rule 2.** One verb per operation on each kind of type.
- **Rule 3.** A conversion is named by the other type, `toInt`, `fromList`.
- **Rule 4.** A partial operation, one with no answer for some inputs, answers `Option`, and one with a cause `Either`.
- **Rule 5.** A function's type names a mailbox only where the function's own process's mailbox is involved.
- **Rule 6.** A module is documented as a manual page for the programmer about to use it, which `ern doc` writes as a page and the shell's `:doc` shows.
- **Rule 7.** An exported type is listed as the functions are, and named for what it is, never for its module.
- **Rule 8.** A function that waits on what is outside the runtime takes the milliseconds that bound the wait, last, and answers `Left(Timeout)` when they pass; named `Forever` it takes none.
- **Rule 9.** No `Bool` chooses between two behaviors.
- **Rule 10.** A name is the word a reader who knows the operation predicts.
- **Rule 11.** A library whose error wraps `Io.Error` reads and writes the resource for the program, so that a program meets `Io.Error` only where it opens the resource.

## What the standard library does

A value's name is camelCase and a type's PascalCase, `parseHeader`, `OrderedSet`, and a yes-or-no reads as the question, `isEmpty`. A name says what its value is or what its function does, in the words of the domain. A function that does something is a verb whatever it answers, as `Fs.read` and `Tcp.connect` are. One that only computes its value is that value, a noun or an adjective, `size`, `sorted`, or the verb E.0 shape rule 2 gives its operation, `sort`, `parse`. A receive loop is named for the state it serves, as a counter's `count` is. A type or a constructor names what it holds, a type as a noun, `Line(String)`, not `L`.

A number's or a `Bool`'s text is its type's `toString`, `Int.toString(count)`, which has an inverse, `String.toInt`. Any other value's text is `Io.show`'s, the value as its source would write it, an `Option`, a list or a `Reason` among them (the language guide's §1.1). An `Io.Error` in words is `Io.errorText`'s, and a `Json.Error` in words is `Json.errorText`'s.

A chain of `<>` that joins a string literal to a name or a field is one interpolation (report §2.5). The name or the field may stand bare, or through the `toString` of a `Char`, an `Int`, a `Float`, a `Bool` or a `Path`. Each such value stands in a hole, and any other value is bound first and its name held:

- `"count is \{count}"`, not `"count is " <> Int.toString(count)`;
- `let errorText = Io.errorText(error)` before `"cannot read \{path}: \{errorText}"`, not `"cannot read \{path}: " <> Io.errorText(error)`.

An interpolation holds text beside its holes: `first <> last` and `Int.toString(count)`, not `"\{first}\{last}"` and `"\{count}"`.

The strings between double quotes side by side in a chain of `<>`, whatever stands before or after them, are one text. A text too long for its line is split into strings joined by `<>`. It is split after each run of line ends, `\n` or `\r\n`, that more text follows. Where a line of its text still does not fit, that line is split after the last space that fits, the space ending its string. A word too long for its line stands alone on it. No string holds holes alone, and a line end beside a hole is text. A text that fits its line is one string.

A value that changes through a function is bound again under its name where the earlier value is never used again, `let #(seed, draw) = splitMix(seed)`, which the language guide's §2.2 provides. Where the earlier value is used again, the later value has a name of its own. No variable's name ends in a number: `seed1` is a second name for the one seed. A function's name is no exception: a loop's successor is named for what changed, `countAloud` beside `count`, not `count2`. A name whose number is the thing it names keeps it, `Crypto.sha256` for SHA-256, and so does a name the host writes, `utf8`.

No abbreviation a reader must guess: a well-known acronym is fine, `TCP`, `URL`, `UTF-8`, `JSON`, and so is one the host, the Erlang runtime Ernest runs on, writes, `Pid`, `Ref`, `Fd`. One letter only where the whole scope is one line that shows what it is, `fn(x) = x + 1`, and `xs` and `f` only where nothing more can be said. One concept, one name, in every module.

An exported function's parameters are named for their role, as the glossary below names them, since the shell and `ern doc` show the signature: `List.filter(list, keep)`, `Fs.read(path, ms)`. One taken apart in the head names the whole with `as`, `size(Set(list) as set : Set(a))`, which the signature shows as `set : Set(a)` (report §11.4).

A type variable is `a`, `b` for a value, `k` and `v` for a map's, `e` for an effect, what a function receives, and `m` for a mailbox type (the language guide's §3.4 and §4.1). Where the error of an `Either(e, a)` takes `e`, the effect is `x`, `Either.map : (Either(e, a), (a) -> b receiving x) -> Either(e, b) receiving x` (report Appendix E.11). An exported function's type variables are annotated too, since an inferred one prints as `a`, `b`, `c` whatever its role. The spelling is American English in names and messages alike, `color`, `initialize`; a name of the host's keeps its own.

A function that takes an operations record (the language guide's §7.3) takes it directly after the subjects, before an accumulator and the callbacks: `common(list, other, operations)`.

A type alias (report §3.12) names a compound type that a module writes whole at site after site. The sites mean one thing, which the name says, and the name is shorter than the type: `Fs` writes `IoReply(a)` for `Reply(Either(Io.Error, a))` at each reply of its mailbox type. A short type gets none, `List(String)`, and neither does a qualified name alone, `Fs.Entry`. An alias stands among the module's types under a comment that says what its values are, such as `// A request's reply: the error, or what it asked for.` for `IoReply(a)`. It is private unless another module writes the type it names.

A module reads top-down: its types, then its service bindings, then `main` or the exported functions, each followed directly by its helpers. A service binding is a top-level `let` that holds a process's address (the language guide's §6.5). A helper several share goes with its first user or in a section at the bottom. A module has one job, which its doc block, the `//!` lines at the head of the file (report §2.2), or its first comment states. A function reads on one screen; a longer one is split into steps whose names say what they do, and a construct that no longer reads within the line becomes a function.

A `use` (report §4.2) names a nested module that the file names at more than one site, and one named once is written whole. An exported declaration's doc example is a module of its own (report §11.2), so it counts only its own sites.

A block holds more than one statement; one expression is written bare. A blank line groups, where the writer chooses, and a comment or doc block stands directly above its declaration. A part of a long expression is named where the formatter's split reads worse than a name. A section's banner is a line `//`, lines `// text`, and a line `//`, with a blank line before and after. A module with a doc block has no banner for the file, since its `//!` lines are its header (report §2.2). A comment that would take its line past 100 columns stands on the line above, since `ern format` moves no comment (report §11.6). A comment says why; the names say what.

A case the value's shape rules out is not given a value. The site asks in a form where every case can come, `String.splitOnce` for a first part; where there is none, the clause faults, and its cause says why the case cannot come.

## Glossary

The names that recur in a program, one for each concept, in every module. The report is the authority: a concept it names takes its name, and a citation such as E.5 names a section of its Appendix E, and E.0's admission and shape rules their number. A name not here is the writer's.

- A function's **subject** is named for what it is, `list`, `text`, `map`, `set`, `bytes`, `path`, `table`, `process`. Not `xs`, `s`, `m`, `b`, `r`, `t`, `p`.
- A **callback** is named for its role, `f` only where nothing more can be said. Not `p`, `g`. The roles that recur are:
  - `keep`, a predicate that keeps;
  - `test`, a predicate asked of each element, as `any`, `all`, `find`, `splitWhile` and `partition` ask it;
  - `step`, what a fold or a `try` function, `List.tryMap`, runs over each element (E.0 rule 2);
  - `wrap`, the function a caller gives to make its own message from what arrives later, a `Down`, an alarm (E.0 shape rule 8).
- **acc**: what a fold or a recursion carries. Not `done`.
- **reply**: a `Reply`. Not `r`.
- **index**: a place in a sequence, counted from 0 (E.2, E.5); a place in a file is an `offset` (E.17). Not `i`, `from`, `start`.
- **position**: a line and a column, counted from 1 as report §11.5 counts them (report Appendix G.6), and `at` the field that holds one, `at : Position`. Not `pos`, `location`.
- **end**: the index a slice stops before, which it leaves out, `String.slice(text, index, end)` (E.5, E.20). Not `to`, `stop`.
- **count**: how many. Not `n`, `length`.
- **ms**: milliseconds (E.0 shape rule 8); a moment is a `time`, and the moment a wait began, beside what waits, is `since` (E.21). Not `wait`, `t`.
- **old, new**: what `replace` takes, in every module, `Regex.replace` taking a `pattern` in `old`'s place. Not `from`, `to`.
- **cause**: a fault's cause (report §7.3). Not `why`, `c`, `text`.
- **error**: an error a function answers, an `Io.Error` among them. Not `e`, `why`.
- **errorText**: an `Io.Error` or a `Json.Error` in words, `Io.errorText(error)` (E.1) or `Json.errorText(error)` (G.6). Not `reason`, which is a `Reason`, nor `cause`.
- **user**: the host's number for a user, the one a file belongs to, an `Fs.Entry`'s `user`, and the one the program runs as, `Os.user` (E.17, E.23). Not `owner`, which is the process a resource, a file, a socket or a table, belongs to, nor `uid`.
- **char**: a `Char`. Not `c`, `ch`.
- A mailbox type's constructors are requests, what the process is asked to do, and events, what it is told happened.

  A **request** constructor is the function it serves, `Read` for `read`. Where that name is a prelude name or a type the module declares (report §3.1), the constructor is what the request asks for, `ListEntries` for `list`, `AlarmAfter` for `alarm`. A prelude name is one every module uses unqualified (the language guide's §2.9). An **event** is in the past tense, `Resized`. Not `Recv`, `Measure`, `FarEnd` for a request, nor `Resize` for an event.

  A request whose only field is its reply declares it positional, `Get(Reply(Int))`, and is passed to `Address.call` bare, `Address.call(counter, Get, ms)`. One of more fields names its reply `reply`, `Add(amount : Int, reply : Reply(Int))` (the language guide's §4.5).
- A **mailbox type**, the type of the messages a process takes (the language guide's §4.1), is named for its process, with `Msg`: `CounterMsg`, `Os.ProgramMsg`.
- A prelude name, `Down`, `answer`, `kill`, means the prelude's thing in every module: the library binds it to nothing else.
- **hole**: `\{count}`, a name or a field selected from one, standing in a string between double quotes, which makes it an **interpolation** (report §2.5).
- **pun**: `=f` for `f = f`, in a construction the field `f` given what `f` names in scope, in a pattern the field `f` binding a variable `f` (report §5.6, §5.10).
