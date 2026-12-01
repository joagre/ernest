# String interpolation

Status: opened 2026-12-01 with the user, who took every decision here that day, each as recommended. Read against its owners that day, and its report sentences read cold once. **Ready**, the user's word of 2026-12-01. It is MVP 4.5's items 191 to 193, taken first (the log's *String Interpolation, Admitted*). Item 191 is built, 2026-12-01, and the report states it (the log's *String Interpolation, Built*); items 192 and 193 are to come.

## Decided

**A hole in the ordinary string.** `"count is \{count} of \{total}"` is `"count is " <> Int.toString(count) <> " of " <> Int.toString(total)`. `\` is special in a string already and `\u{...}` puts braces after it, so the form is the reader's own (principle 1). `\{` is an error today, `unknown escape`, so no string changes its meaning (run at `439f412b`). A raw string takes no escapes, so it holds no hole and a pattern's `\{` stays text (principles 4 and 5).

**A hole holds a name or a field of one.** A name, qualified or not, or a field selected from one, at any depth: `\{count}`, `\{Config.port}`, `\{request.path}`, `\{request.target.authority}`. It holds no call, operator, literal or parenthesis, and any other value is bound first.

- The line stands at the call. A path nests nothing, so the lexer reads it as it reads a name, and no expression grammar stands inside a token (principle 4), the cost the log named on 2026-09-19. An argument can be a string, and a quote inside a hole would end the string around it.
- The set is the report's own: a `receive` guard's operands are a variable, a top-level `let` and a field selected from either, at any depth (§6.3). A hole holds the same, and a qualified name, and no literal (principle 5).
- A field selection calls nothing and cannot fault: a type has a selector only where every constructor has the field (§3.5).
- A first user asks for `\{Config.port}` and then for `\{request.path}`, and a refusal of either has no reason that user accepts. Admitting one and not the other would set two forms that look alike apart (principle 1).

Decided in two steps on 2026-12-01. The first was a name only, with no field, a record's fields bound by a pun first. It was widened the same day, when a hole of one identifier was weighed and the first user's question was put against it.

**A closed list of types.** A `String` gives itself. A `Char`, an `Int`, a `Float`, a `Bool` and a `Path` give what the `toString` of their module writes. Any other type is refused, and the help names what to write. The list widens later without a break.

Two wider rules were weighed and refused.

- Every value through `Io.show`: a `Path` would write `Path("/tmp/x")` and a `String` its quotes, which no reader of a message predicts (principle 1).
- A member `toString` that each type declares: a member is no value (§4.5), so `List.map(xs, Int.toString)` would break, and §4.9 would gain a name (principle 5).

**In a `match` guard and in no `receive` guard.** A `match` guard is any `Bool` expression (§5.9). A `receive` guard compares operands (§6.3), an interpolation is no literal, and `<>` is refused there today with the help to receive the message and `match` it. The host has no guard function that writes an `Int` or a `Float` as text, so admitting it would be a rule by the hole's type. Neither section gains a sentence.

**The words.** A *hole* is `\{...}`, and an *interpolation* is a string between double quotes that holds one at least. The grammar's category is `interpolation`, and the glossary gets both. Neither the report nor the guide uses "hole". "Filled" was weighed and is taken twice, by §5.6's fill and by the pipe, which fills its first-argument slot (§5.7). "Template" suggests a text kept and filled in later.

**No formatting.** Padding and precision stay `String.padStart`, `Float.round` and the like. A format with a pattern language is what E.0 rule 3 refuses.

**No hole in a pattern, a `char` or a foreign declaration's string.**

**A name not in scope is reported at its column inside the string.**

## Principle 2's sentence

Principle 2 as written refuses the form: "one that only shortens stays out", and the first spelling does none of the four things the sentence names. Decided with the user on 2026-12-01: today's sentence with one reason added, second in the list. §0 takes it when the report takes the form.

> A second spelling of what the language already writes enters only where the first would nest where the reader reads a sequence, break a string at each value in it, repeat a body, rebuild what a pattern already holds, or pair a record's field with the declaration of its name in one namespace or with the name in scope that gives or binds it; one that only shortens stays out.

It is 70 words where today's is 62. No other sentence of §0 changes.

- Principle 1: the form enters by this sentence, and not because other languages have it.
- Principle 3: a hole's conversion is no control flow, communication or failure, and cannot fault.
- Principle 5: a program without a hole writes nothing for it. The measures below are a cost and no reason.

**How it was read.** Four readers, none of whom had seen the log, each judged a candidate sentence against 21 pairs of a first and a second spelling: the forms the log admitted, the forms it refused, and a few that are neither. By the text decided, interpolation enters and no verdict of the log moves. `|>`, `<-`, `or`, `as`, the fill and the pun are in. `^x`, `f(_, y)`, function clauses, the one-armed `if`, list spread, `let assert` and comprehensions are out.

**Why these words.**

- "A string", not "a text": principle 3 uses "the text" for a program's source, and a reader took "a text" that way.
- "At each value in it" carries the reason. Without those words the reason lets in two adjacent literals read as one, and a literal over several lines, by the letter.

**What was tried to make the sentence shorter.** Each lost a case.

| Tried | What it lost |
|---|---|
| "nest a sequence", without "where the reader reads" | what the sequence is of: the reader hesitated over a list and a path |
| "name a record's field twice" | it cannot tell the fill from a copy out of another record, `B(x = a.x)` |
| "pair a record's field with the same name in one namespace or in scope" | the pun in a pattern, where the name is not yet in scope |
| "write the name of a record's field twice, for the field and for the declaration or the variable it takes or binds" | "declaration" meets principle 3's "the record's declaration", and `B(x = a.x)` opens again |

A general test in place of the list, "writes a thing twice, or in a shape the reader does not read", lets `^x` and `f(_, y)` in, since each first spelling writes a name twice. It was not read cold.

**What the readers found in today's text.** None is interpolation's, and none is decided here.

- The fifth reason, the fill's and the pun's, is where a reader loses the thread.
- "Enters only where" is followed by "A form enters, too".
- No reader put the update's path, `Pool(..pool, stats.indexed = e)`, under "nest where the reader reads a sequence", where the log put it on 2026-10-02.
- The sentence tests the first spelling and never says that the second cures what it names.

## The errors' texts

Decided with the user on 2026-12-01, in the voice of the texts beside them: the Unicode escape's ``\u{` needs one to six hexadecimal digits followed by `}` `` and the ordering operator's `` `<` needs Score.compare, and Score has no compare``.

| Where | Text | Help |
|---|---|---|
| a hole that holds anything else or does not close, `\{count + 1}`, `\{}`, `\{count` | ``\{` needs a name, or a field of one, followed by `}` `` | ``bind any other value first, `let ... = ...`; a raw string, between backticks, takes `\{` as written`` |
| a hole of another type | `` `\{items}` needs a String, a Char, an Int, a Float, a Bool or a Path, and items is a List(Int)`` | ``write its text first, `let text = Io.show(items)` `` |
| a hole whose type is not determined | ``the type of `\{value}` is not determined`` | §4.8's, which names what to annotate |
| an interpolation in a pattern | `a string in a pattern holds no hole` | `bind the value and compare it in a guard` |

Four cases keep a text the compiler has.

- A name nothing binds is `unknown name count`, at the name's column inside the string, and a field a type lacks is §3.5's text at the selector.
- `\{` in a `char` is `unknown escape`.
- An interpolation as a foreign declaration's implementation is the parser's `expected the implementation name as a string instead of ...`.
- The unknown escape's help stays as it is. It lists the escapes, and a hole is none by the grammar.

The first help names the raw string because a pattern written `"a\{3\}"` meets this text, where it met the unknown escape's help, which led it there (the log's *The Unknown Escape Names the Raw String*).

## One site, one spelling

Decided with the user on 2026-12-01: two sentences in the style guide, held by the style test over the lexer's tokens, where the pun's test stands.

- A name or a field joined to a string literal, bare or through the `toString` of one of the five types, is written in a hole: `"count is \{count}"`, not `"count is " <> Int.toString(count)`. Both operands of `<>` have one type (§4.8), so a bare name or field joined to a string literal is a `String`, and the tokens decide.
- An interpolation holds text beside its holes: `first <> last` and `Int.toString(count)`, not `"\{first}\{last}"` and `"\{count}"`.

The rule has no exception, so `line <> "\n"` is written `"\{line}\n"`.

The sweep is an item of its own after the form is built, as the pun's was. On one line, 437 lines in 83 of the 179 `.ern` files join a string literal to what a hole holds, and a chain that runs over a line break adds to that. The guide's and the report's examples follow in the same item. The other repositories are rewritten too, decided with the user on 2026-12-01: ernest-httpd, ernest-epx and ernest-template. Their sources are what each program says, so each is rewritten by its own session, against the release that carries the form ([`clean_room.md`](../../clean_room.md)). Ernest's session asks for it once that release is out: by a message to an application's session, on the user's word given here, and by an issue on the template's tracker.

## A hole whose type nothing fixes

`fn greet(name) = "hello \{name}"` is a type error, where `fn greet(name) = "hello " <> name` types: the literal fixes `<>`'s operand as a `String` (§4.8), and a hole takes six types. Decided with the user on 2026-12-01: the error stands, as `fn add(a, b) = a + b` is one, with §4.8's help, ``annotate the parameter, `name : String` ``.

- A reader who knows `+` predicts it (principle 1), and §2.5 has no default: "There are no overloaded literals and no default".
- A default of `String` moves the error to the call, `greet(3)` refused where the hole would have taken an `Int`.
- Who meets it: every top-level function of the repository's Ernest annotates its parameters, 2,216 of 2,216 heads on one line, so it is met at the prompt and in a lambda or a local `fn` whose type its context does not fix. The sweep meets it where only the `<>` fixed a name's type, and annotates there.

## The sentences proposed

For the report. Read cold once on 2026-12-01, against the report alone, and rewritten by what that reading found (*The cold reading* below).

**§2.5**, the grammar:

```
interpolation = '"' { character | escape } hole { character | escape | hole } '"' .
hole          = '\{' { typename "." } ident { "." ident } '}' .
```

and its prose:

> A *hole*, `\{count}`, stands in a string between double quotes and makes it an *interpolation*: `"count is \{count} of \{total}"`. A hole holds the name of a value, qualified or not (§2.3), or a field selected from one (§3.5), at any depth: `\{Config.port}`, `\{request.target.authority}`. A hole that holds anything else, or does not close, is an error: `\{count + 1}`, `\{}`, `\{count`. An interpolation is an expression of type `String` and no literal: the text between its holes and each hole's text, joined in order. A hole's text is its value where that is a `String`, and what `Char.toString`, `Int.toString`, `Float.toString`, `Bool.toString` or `Path.toString` gives of it where it is of that function's type (Appendix E.6 to E.9, E.14). A hole of another type is a type error, whose help writes `Io.show`.

§2.5's sentence on a `character` names the interpolation beside the `char` and the `string`, and §2.1's sentence on what a literal writes as an escape names it too.

**§4.8** gains: a hole (§2.5) is resolved in the same way, against its value's type, and no requirement reaches it. Its help paragraph names a hole whose type is not determined beside the operator and the field read.

**§3.9**'s list of where inference asks for an annotation gains: a hole whose type nothing in the definition fixes (§2.5).

**Appendix A**, and §5's copy of the line: `Primary = literal | interpolation | QName | ...`.

**§11.5**: a parse error names an interpolation by its kind alone, `an interpolation`, and an error in a hole is reported at the hole's name or selector, inside the string.

**§11.2**: a closing bracket in an interpolation moves nothing, as one in a string.

**Appendix H** gains: an interpolation is the `<>` chain the checker makes of it, joined left to right: the text between two holes a string literal where it is not empty, and each hole its value, or the call of its type's `toString` on it. No node is new, so the form's version stays.

**E.6, E.8 and E.14** say what their `toString` writes, which they do not today: a `Char` the string of that one character, an `Int` its decimal digits with `-` before a negative, a `Path` its text as written (run: `-5`, `a`, and `a//b/` for `Path("a//b/")`).

**The glossary** gains *hole* and *interpolation*.

**§9.6 does not change.** §9's opening has a rule that names a library function name it as the library's, by its namespace, which §2.5 does.

## What the repository's Ernest shows

At `439f412b`, over the 179 `.ern` files, 1,086 lines hold a string literal and `<>`. What stands after each `<>` on those lines, by its first token:

| After `<>` | Count | Share of the values |
|---|---|---|
| a string literal | 615 | |
| a bare name | 262 | 28% |
| a call | 288 | 30% |
| `Io.show(...)` | 103 | 11% |
| `toString` of a name, of the five types | 69 | 7% |
| `toString` of anything else | 40 | 4% |
| a field, `header.value` | 32 | 3% |
| a qualified name | 5 | 1% |
| anything else, a parenthesis most often | 148 | 16% |

So 368 of the 947 values, two in five, are written as a hole where they stand: the bare names, the `toString` of a name, the fields and the qualified names. The rest stay behind `<>` or take a `let`. A line such as

```
Left("cannot remove " <> Path.toString(path) <> ": " <> Io.errorText(error))
```

becomes `Left("cannot remove \{path}: " <> Io.errorText(error))`, or binds the error's text and holds both.

## What it costs

- **Two spellings in one chain**, where a value is no name and its writer binds nothing.
- **An annotation where `<>` fixed a type**, on a name that nothing else fixes.
- **A `let` where a call stood**, for the three in five a hole does not hold.
- **A long text is one long line.** The formatter splits no literal, and a raw string, which spans lines, holds no hole. A long text is two interpolations joined by `<>`.
- **A `String` in a hole is written bare**, where `Io.show` writes its quotes. A message that quotes a value keeps `Io.show`.
- **`"#{name}"`, `"${name}"` and `"{name}"` stay text**, each a text a program may mean. Issue 5 of the tracker met the first. The guide teaches the form.

## What it reverses

The log refused interpolation under principle 2, as a second way to build a string. The entry that decides this marks each.

- 2026-09-19, *`Io.debug`, and String Interpolation Considered*, and its mark of 2026-10-01. Its three costs are answered: the per-type resolution is §4.8's own, over a closed list; the second way is principle 2's sentence; and a hole holds no expression, a path being none.
- 2026-10-30, *Weighed beside it and left out*, which names it decided.
- 2026-10-31, feedback 180.
- 2026-11-11, item 240. Its other half stands: a `format` with a pattern language is refused by E.0 rule 3.
- 2026-11-29, issue 5, whose reason for no warning stands and whose "interpolation is refused" does not.

## Read against its owners

Read 2026-12-01. What holds as written:

- **§5.10 and §5.11**: a pattern, and a segment pattern, take a `literal`, which an interpolation is not. In a construction a segment's value is any expression, and an interpolation there is a `String` as any other.
- **§6.3**: a `receive` guard's operands name literals, so an interpolation is none, and the refusal has its text and help today.
- **§4.7 and §8.4**: a foreign declaration takes a `string`.
- **§3.5**: a selector exists only where every constructor has the field, so a field in a hole cannot fault. `\{a.compare}` selects nothing and is refused by §3.5's own text.
- **§9.3**: `Path` is the prelude's, `type Path = Path(String)`, so the language names no library's type.
- **E.0 rule 4** keeps `toString` of a number or a `Bool` beside `Io.show`. It stands, and a hole is now what those functions are also for.
- **E.1**: `Io.show` writes a backslash in a string as `\\`, so no string it writes reads back as a hole.
- **§8.5**: a top-level `let` whose initializer is an interpolation depends on each top-level `let` its holes name, as on any it names.
- **§11.6**: the formatter writes every token as it was written and splits none.
- **§11.2**: the shell's bracket matching answers nothing where the lexer cannot read the text before the cursor, a string left open among it, so the `}` of a hole moves nothing. Its completion takes the word before the cursor as text.
- **The Emacs mode**: a string's syntax takes a backslash as an escape, so `\{` opens no bracket and a hole unbalances nothing.

What the item touches when it is built:

- **The report**, as *The sentences proposed* lists.
- **`docs/soundness.md`**, in the commit that changes §4.8: an interpolation is `String.<>` over its text and its holes and so adds no rule, beside the pipe and the operator; a hole is resolved before its definition is generalized, beside the operators and the selections.
- **The lexer**: a token for an interpolation, with its text and each hole's position, and no new name made under `no_new_names`.
- **Every reader of its tokens**: the parser, the formatter, the style test, the shell's three readings, `ern_examples`, `ern_cli`'s one, and `tools/ern_lexemes.erl`, by which the site colors a code block and `tools/clones.ern` reads categories.
- **The checker**: the hole's resolution with §4.8's, and the chain it makes of the interpolation, as it makes a block of an update's path. The emitter reads the chain and does not change.
- **Tests** that cite §2.5, §4.8, Appendix A and Appendix H, one of them holding an interpolation's hash to its chain's, and `docs/diagnostics.md`'s four entries, written by `make diagnostics`.
- **The guide**: its passage on strings, which says "There is no interpolation"; the style guide's two sentences and its word list; the tour's lines.
- **The log**: the entry, and a mark on each entry under *What it reverses*. Feedback 180's verdict is the log's of 2026-10-31, which the mark covers.

## The cold reading

One reader, with the report and the sentences and nothing else, on 2026-12-01. It found the two grammar lines well formed, no overlap with `string`, no earlier program changed, and the paragraph after Appendix A still true. What it found wrong, and what was done:

| Found | Done |
|---|---|
| `fn greet(name) = "hello \{name}"` is a type error where `"hello " <> name` types, since the literal fixes `<>`'s operand and nothing fixes a hole's | decided: *A hole whose type nothing fixes* |
| a malformed hole had no rule in prose | §2.5's third sentence |
| the interpolation's type was not said, and "pieces" is the glossary's word for a stream's read | §2.5's fourth sentence, without the word |
| Appendix H had no node for the form | the chain, with no new node |
| "a name, qualified or not" admitted a constructor, where the grammar ends in an `ident` | "the name of a value" |
| §9.6's listing met E.0's shape rule 7 and §9's opening | §9.6 is left as it is |
| §5 holds a copy of `Primary` | named beside Appendix A |
| E.6, E.8 and E.14 give `toString`'s type and not its text | each gains it |
| §11.5's addition read two ways, and said nothing of where an error in a hole stands | both said |
| three sentences said what the grammar says | dropped |

It also found that the grammar admits `"\{s}"` and `"\{a}\{b}"`, which break no string. The style guide's second sentence refuses them, and the compiler does not.

## Left out

- A hole in a raw string, and so in a text of several lines.
- A call, an operator, a literal or a parenthesis in a hole.
- A format, a width or a precision.
- A type's own text in a hole, beyond the six.
- A warning for another language's form in a string.

## Next

Item 191, the report first. Then item 192, the style rule and the sweep, and item 193, the asks to the other repositories.
