# The diagnostics

Errors the lexer, the parser, the checker and the build give. Each stands with one small program that gives it, or two files where the error needs a second, and what `ern build` prints for it, laid out as report §11.5 says. An error only the shell gives is shown in a session. So is one that needs a second module compiled first, which `ern build` given one file does not compile (report §11.1).

Each entry's heading names first the error code its output's first line gives, and each code of report Appendix I has an entry. `test/ern_guide_tests.erl` holds each output to the compiler's, and `make diagnostics` writes the outputs anew from the compiler, after a change to a message that is meant. A program's control character is written as its picture, `␇` for U+0007, and a byte that begins no UTF-8 character as `�`, as the output shows them. The test writes the character, and the byte 0xFF.

## The lexer (report §2)

### `illegal-character`: A character outside the language (§2.1)

```ernest-rejected
export fn main() : Unit = Io.println(§)
```

```console
$ ern build example.ern
example.ern:1:38: [illegal-character] illegal character `§`
1 | export fn main() : Unit = Io.println(§)
  |                                      ^
```

### `invalid-utf8`: A byte that is not UTF-8 (§2.1)

```ernest-rejected
export fn main() : Unit = Io.println("�")
```

```console
$ ern build example.ern
example.ern:1:39: [invalid-utf8] input is not valid UTF-8
1 | export fn main() : Unit = Io.println("�")
  |                                       ^
```

### `control-character`: A control character (§2.1)

```ernest-rejected
export fn main() : Unit = Io.println("a␇b")
```

```console
$ ern build example.ern
example.ern:1:40: [control-character] control character U+0007
1 | export fn main() : Unit = Io.println("a␇b")
  |                                        ^
  | = help: a string or a character literal writes it `\u{7}`
```

### `name-too-long`: A name longer than 255 characters (§2.3)

```ernest-rejected
export fn main() : Unit = { let aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa = 1; Unit }
```

```console
$ ern build example.ern
example.ern:1:33: [name-too-long] a name is at most 255 characters long
1 | export fn main() : Unit = { let aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa = 1; Unit }
  |                                 ^
```

### `misplaced-underscore`: An underscore that does not stand between two digits (§2.5)

```ernest-rejected
export fn size() : Int = 1_
```

```console
$ ern build example.ern
example.ern:1:27: [misplaced-underscore] `_` must stand between two digits
1 | export fn size() : Int = 1_
  |                           ^
```

### `misplaced-underscore`: An underscore after a base prefix (§2.5)

```ernest-rejected
export fn mask() : Int = 0x_FF
```

```console
$ ern build example.ern
example.ern:1:28: [misplaced-underscore] `_` must stand between two digits
1 | export fn mask() : Int = 0x_FF
  |                            ^
```

### `letter-after-number`: A letter directly after a number (§2.5)

```ernest-rejected
export fn width() : Int = 12px
```

```console
$ ern build example.ern
example.ern:1:29: [letter-after-number] `p` cannot follow a number directly
1 | export fn width() : Int = 12px
  |                             ^
```

### `empty-base-prefix`: A base prefix with no digit (§2.5)

```ernest-rejected
export fn mask() : Int = 0x
```

```console
$ ern build example.ern
example.ern:1:26: [empty-base-prefix] `0x` needs a hexadecimal digit
1 | export fn mask() : Int = 0x
  |                          ^
```

### `digit-outside-base`: A digit outside the base (§2.5)

```ernest-rejected
export fn flags() : Int = 0b102
```

```console
$ ern build example.ern
example.ern:1:31: [digit-outside-base] `2` is not a binary digit
1 | export fn flags() : Int = 0b102
  |                               ^
```

### `uppercase-base-prefix`: An uppercase base prefix (§2.5)

```ernest-rejected
export fn mask() : Int = 0XFF
```

```console
$ ern build example.ern
example.ern:1:26: [uppercase-base-prefix] a base prefix is lowercase: `0x`
1 | export fn mask() : Int = 0XFF
  |                          ^
```

### `float-too-large`: A float beyond the largest finite Float (§2.5)

```ernest-rejected
export fn huge() : Float = 1.0e400
```

```console
$ ern build example.ern
example.ern:1:28: [float-too-large] the float literal is beyond the largest finite Float
1 | export fn huge() : Float = 1.0e400
  |                            ^
```

### `unclosed-delimiter`: A raw string that never closes (§2.5)

```ernest-rejected
export fn pattern() : String = `\d+
```

```console
$ ern build example.ern
example.ern:1:32: [unclosed-delimiter] the raw string never closes
1 | export fn pattern() : String = `\d+
  |                                ^
```

### `line-break-in-literal`: A line break inside a string (§2.5)

```ernest-rejected
export fn greeting() : String = "hello
world"
```

```console
$ ern build example.ern
example.ern:1:39: [line-break-in-literal] a line break in a string literal
1 | export fn greeting() : String = "hello
  |                                       ^
  | = help: use `\n`
```

### `empty-character`: An empty character literal (§2.5)

```ernest-rejected
export fn blank() : Char = ''
```

```console
$ ern build example.ern
example.ern:1:28: [empty-character] empty character literal
1 | export fn blank() : Char = ''
  |                            ^
```

### `line-break-in-literal`: A line break inside a character literal (§2.5)

```ernest-rejected
export fn newline() : Char = '
'
```

```console
$ ern build example.ern
example.ern:1:30: [line-break-in-literal] a line break in a character literal
1 | export fn newline() : Char = '
  |                              ^
  | = help: use `'\n'`
```

### `multi-character-literal`: A character literal of two characters (§2.5)

```ernest-rejected
export fn letter() : Char = 'ab'
```

```console
$ ern build example.ern
example.ern:1:29: [multi-character-literal] a character literal holds one code point
1 | export fn letter() : Char = 'ab'
  |                             ^
  | = help: a string is written between double quotes
```

### `malformed-unicode-escape`: A Unicode escape with no digit (§2.5)

```ernest-rejected
export fn nothing() : String = "\u{}"
```

```console
$ ern build example.ern
example.ern:1:33: [malformed-unicode-escape] `\u{` needs one to six hexadecimal digits
1 | export fn nothing() : String = "\u{}"
  |                                 ^
```

### `non-scalar-escape`: A Unicode escape that names no scalar value (§2.5)

```ernest-rejected
export fn half() : String = "\u{D800}"
```

```console
$ ern build example.ern
example.ern:1:30: [non-scalar-escape] `\u{D800}` is not a Unicode scalar value
1 | export fn half() : String = "\u{D800}"
  |                              ^
```

### `malformed-unicode-escape`: A Unicode escape that does not close (§2.5)

```ernest-rejected
export fn open() : String = "\u{41"
```

```console
$ ern build example.ern
example.ern:1:30: [malformed-unicode-escape] `\u{` needs one to six hexadecimal digits followed by `}`
1 | export fn open() : String = "\u{41"
  |                              ^
```

### `unknown-escape`: An escape the language does not have (§2.5)

```ernest-rejected
export fn bell() : String = "\a"
```

```console
$ ern build example.ern
example.ern:1:30: [unknown-escape] unknown escape `\a`
1 | export fn bell() : String = "\a"
  |                              ^
  | = help: the escapes are `\'`, `\"`, `\\`, `\n`, `\r`, `\t` and `\u{...}`, which writes any code point, a bell as `\u{7}`; a raw string, between backticks, takes a backslash as written
```

### `malformed-hole`: A hole that holds no name (§2.5)

```ernest-rejected
export fn next(count : Int) : String = "next is \{count + 1}"
```

```console
$ ern build example.ern
example.ern:1:49: [malformed-hole] `\{` needs a name, or a field of one, followed by `}`
1 | export fn next(count : Int) : String = "next is \{count + 1}"
  |                                                 ^
  | = help: bind any other value first, `let ... = ...`; a raw string, between backticks, takes `\{` as written
```

### `line-break-in-literal`: A line break after a backslash (§2.5)

```ernest-rejected
export fn cut() : String = "\
```

```console
$ ern build example.ern
example.ern:1:29: [line-break-in-literal] a line break cannot follow `\`
1 | export fn cut() : String = "\
  |                             ^
  | = help: use `\n`
```

### `unclosed-delimiter`: A block comment that never closes (§2.2)

```ernest-rejected
export fn one() : Int = 1 /* the rest is a comment
```

```console
$ ern build example.ern
example.ern:1:27: [unclosed-delimiter] the block comment never closes
1 | export fn one() : Int = 1 /* the rest is a comment
  |                           ^
```

### `trailing-doc-comment`: A doc comment after code (§2.2)

```ernest-rejected
export fn one() : Int = 1 /// the one
```

```console
$ ern build example.ern
example.ern:1:27: [trailing-doc-comment] a doc comment `///` stands on a line of its own; a note after code is written `//`
1 | export fn one() : Int = 1 /// the one
  |                           ^
```

### `trailing-doc-comment`: A module's doc comment after code (§2.2)

```ernest-rejected
export fn one() : Int = 1 //! the one
```

```console
$ ern build example.ern
example.ern:1:27: [trailing-doc-comment] a doc comment `//!` stands on a line of its own; a note after code is written `//`
1 | export fn one() : Int = 1 //! the one
  |                           ^
```

### `detached-doc-block`: A doc block that documents nothing (§2.2)

```ernest-rejected
fn f() : Int = {
    /// stray
    1
}
```

```console
$ ern build example.ern
example.ern:2:5: [detached-doc-block] a doc block documents nothing here
1 | fn f() : Int = {
2 |     /// stray
  |     ^^^^^^^^^
  | = help: a doc block stands directly above a top-level declaration, a constructor or a named field; a comment is written `//`
```

### `detached-doc-block`: A module's doc comment after its head (§2.2)

```ernest-rejected
export fn one() : Int = 1

//! The module.
```

```console
$ ern build example.ern
example.ern:3:1: [detached-doc-block] a doc block documents nothing here
2 |
3 | //! The module.
  | ^^^^^^^^^^^^^^^
  | = help: a `//!` line stands at the head of a module, before its first `use`, declaration and `///`; a comment is written `//`
```

## The parser (report §4, §5, Appendix A)

### `unexpected-token`: Tokens after a whole input at the shell (§11.2)

```console
$ ern shell
Ernest 0.17.0, session 1. :help for help.
> 1 )
input 1:1:3: [unexpected-token] expected end of input instead of `)`
1 | 1 )
  |   ^
```

### `unexpected-token`: An input at the shell that opens with `=` (§11.2)

```console
$ ern shell
Ernest 0.17.0, session 1. :help for help.
> type T
type T
> = A | B
input 2:1:1: [unexpected-token] expected an expression instead of `=`
1 | = A | B
  | ^
  | = help: an input ends with its line; write the `=` at the end of the line before it
```

### `let-beside-declaration`: A `let` after a declaration on one input at the shell (§11.2)

```console
$ ern shell
Ernest 0.17.0, session 1. :help for help.
> fn g() : Int = 1 let x = 1
input 1:1:18: [let-beside-declaration] a `let` at the prompt is an input of its own
1 | fn g() : Int = 1 let x = 1
  |                  ^^^^^^^^^
  | = help: run this `let` on an input of its own, or make it a `let` inside a declaration's body
```

### `shallow-heading`: A heading of level 1 in the module's doc block (§11.4)

```ernest-rejected
//! # Title
//!
//! The text.

export fn one() : Int = 1
```

```console
$ ern build example.ern
example.ern:1:1: [shallow-heading] a heading of level 1 in the module's doc block, which the page's title is
1 | //! # Title
  | ^^^
  | = help: write it `##` or deeper: the module's page has its title at level 1
```

### `unexpected-token`: Something that begins no declaration (§4.1)

```ernest-rejected
type Coin = Coin(Int)

1
```

```console
$ ern build example.ern
example.ern:3:1: [unexpected-token] expected a declaration (`export`, `type`, `abstract`, `fn`, `let`, `foreign`) instead of the integer `1`
2 |
3 | 1
  | ^
```

### `unexpected-token`: `import` where a declaration stands (§4.2)

```ernest-rejected
import List

export fn main() : Unit = Unit
```

```console
$ ern build example.ern
example.ern:1:1: [unexpected-token] expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`, `let`, `foreign`) instead of the name `import`
1 | import List
  | ^^^^^^
  | = help: there is no `import`: a module is named where it is used, as `List.map`
```

### `unexpected-token`: `import` before a nested module's name (§4.2)

```ernest-rejected
import Shop.Order

export fn main() : Unit = Unit
```

```console
$ ern build example.ern
example.ern:1:1: [unexpected-token] expected a `use` or a declaration (`export`, `type`, `abstract`, `fn`, `let`, `foreign`) instead of the name `import`
1 | import Shop.Order
  | ^^^^^^
  | = help: there is no `import`: write `use Shop.Order`, and `Order` then names it
```

### `unexpected-token`: A `use` after the module's first declaration (§4.2)

```ernest-rejected
type Coin = Coin(Int)

use Shop.Order
```

```console
$ ern build example.ern
example.ern:3:1: [unexpected-token] expected a declaration (`export`, `type`, `abstract`, `fn`, `let`, `foreign`) instead of the name `use`
2 |
3 | use Shop.Order
  | ^^^
  | = help: a `use` stands before its module's first declaration
```

### `arrow-result-type`: A `->` after a function's parameters (§4.5, §5.3)

```ernest-rejected
fn double(n : Int) -> Int = n * 2
```

```console
$ ern build example.ern
example.ern:1:20: [arrow-result-type] a function's result type follows `:` and its body `=`, not `->`
1 | fn double(n : Int) -> Int = n * 2
  |                    ^^
  | = help: as in `fn(x) : Int = x + 1`
```

### `unexpected-token`: `abstract` before something other than a type (§3.6, §4.4)

```ernest-rejected
abstract fn hidden() : Int = 1
```

```console
$ ern build example.ern
example.ern:1:10: [unexpected-token] expected `type` after `abstract`
1 | abstract fn hidden() : Int = 1
  |          ^^
```

### `derives-without-constructors`: `derives` after an alias's body (§3.12)

```ernest-rejected
type alias Mat3 = Int derives compare
```

```console
$ ern build example.ern
example.ern:1:23: [derives-without-constructors] `derives` follows a type's constructors, and the alias Mat3 has none
1 | type alias Mat3 = Int derives compare
  |                       ^^^^^^^
```

### `unexpected-token`: A type member without its name (§4.2)

```ernest-rejected
type Coin = Coin(Int)

fn Coin.1() : Int = 1
```

```console
$ ern build example.ern
example.ern:3:9: [unexpected-token] expected `+`, `-`, `*`, `/`, `%`, `<>`, `compare` or `negate` after `.` instead of the integer `1`
2 |
3 | fn Coin.1() : Int = 1
  |         ^
```

### `unexpected-token`: A type's name where a function's name stands (§4.2)

```ernest-rejected
type Coin = Coin(Int)

fn Coin() : Int = 1
```

```console
$ ern build example.ern
example.ern:3:4: [unexpected-token] expected a name instead of the type name `Coin`
2 |
3 | fn Coin() : Int = 1
  |    ^^^^
  | = help: a function's name begins with a lowercase letter
```

### `invalid-member`: A type's other operation declared as a member (§4.5)

```ernest-rejected
type Stack = Stack(List(Int))

fn Stack.push(s : Stack, n : Int) : Stack = s
```

```console
$ ern build example.ern
example.ern:3:10: [invalid-member] push cannot be a member of Stack: a member is `+`, `-`, `*`, `/`, `%`, `<>`, `compare` or `negate`
2 |
3 | fn Stack.push(s : Stack, n : Int) : Stack = s
  |          ^^^^
  | = help: a type's other operations are functions of its module: write `fn push`
```

### `let-member`: A member declared with `let` (§4.5)

```ernest-rejected
type Stack = Stack(List(Int))

let Stack.empty = Stack([])
```

```console
$ ern build example.ern
example.ern:3:5: [let-member] a `let` declares no member of Stack
2 |
3 | let Stack.empty = Stack([])
  |     ^^^^^
  | = help: a type's values are named in its module, as its functions are: write `let empty`
```

### `let-member`: An operator declared with `let` (§4.5)

```ernest-rejected
type Money = Money(Int)

let Money.+ = 1
```

```console
$ ern build example.ern
example.ern:3:5: [let-member] a `let` declares no member of Money
2 |
3 | let Money.+ = 1
  |     ^^^^^
  | = help: a member is declared with `fn`: write `fn Money.+(...)`
```

### `named-member`: An operator's member named in an expression (§4.5)

```ernest-rejected
fn total(list : List(Int)) : Int =
    List.foldLeft(list, 0, Int.+)
```

```console
$ ern build example.ern
example.ern:2:28: [named-member] `Int.+` names a member, which an expression reaches through `+`
1 | fn total(list : List(Int)) : Int =
2 |     List.foldLeft(list, 0, Int.+)
  |                            ^^^^^
  | = help: write `x + y`, or where a function is wanted a lambda, `fn(x, y) = x + y`
```

### `named-member`: An operator after `.` on an expression that is no name (§4.5)

```ernest-rejected
fn f(x : Int) : Int = f(x).+
```

```console
$ ern build example.ern
example.ern:1:23: [named-member] `+` after `.` names a member, which an expression reaches through `+`
1 | fn f(x : Int) : Int = f(x).+
  |                       ^^^^^^
  | = help: write `x + y`, or where a function is wanted a lambda, `fn(x, y) = x + y`
```

### `unexpected-token`: A declaration with no name (§4.5)

```ernest-rejected
fn 1() : Int = 1
```

```console
$ ern build example.ern
example.ern:1:4: [unexpected-token] expected a name instead of the integer `1`
1 | fn 1() : Int = 1
  |    ^
```

### `reserved-word`: A reserved word where a name stands (§2.4)

```ernest-rejected
let after = 1
```

```console
$ ern build example.ern
example.ern:1:5: [reserved-word] `after` is a reserved word, and names nothing
1 | let after = 1
  |     ^^^^^
```

### `bind-outside-block`: `<-` in a top-level `let` (§4.6)

```ernest-rejected
let x <- Some(1)
```

```console
$ ern build example.ern
example.ern:1:7: [bind-outside-block] `<-` is a block form
1 | let x <- Some(1)
  |       ^^
  | = help: a top-level `let` uses `=`
```

### `foreign-without-result`: A foreign function without its result type (§4.7)

```ernest-rejected
foreign fn now() = "erlang:monotonic_time/0"
```

```console
$ ern build example.ern
example.ern:1:18: [foreign-without-result] a foreign function declares its result type
1 | foreign fn now() = "erlang:monotonic_time/0"
  |                  ^
```

### `unexpected-token`: A foreign function whose implementation is not a string (§8.4)

```ernest-rejected
foreign fn now() : Int = erlang
```

```console
$ ern build example.ern
example.ern:1:26: [unexpected-token] expected the implementation name as a string instead of the name `erlang`
1 | foreign fn now() : Int = erlang
  |                          ^^^^^^
```

### `unexpected-token`: `foreign` before something other than `type` or `fn` (§8.4)

```ernest-rejected
foreign let now = 1
```

```console
$ ern build example.ern
example.ern:1:9: [unexpected-token] expected `type` or `fn` after `foreign` instead of the reserved word `let`
1 | foreign let now = 1
  |         ^^^
```

### `unexpected-token`: Empty parentheses where a type stands (§3)

```ernest-rejected
fn f() : () = 1
```

```console
$ ern build example.ern
example.ern:1:10: [unexpected-token] expected a type inside the parentheses, or `->` after them
1 | fn f() : () = 1
  |          ^
  | = help: the type with one value is Unit, and its value is written `Unit`
```

### `unexpected-token`: Parenthesized types that are no function type (§3, §3.2)

```ernest-rejected
fn f(pair : (Int, Int)) : Int = 1
```

```console
$ ern build example.ern
example.ern:1:23: [unexpected-token] expected `->` after a parameter list instead of `)`
1 | fn f(pair : (Int, Int)) : Int = 1
  |                       ^
  | = help: a tuple type is written with `#(`, as `#(Int, Int)`
```

### `misplaced-equality-mark`: An equality mark in parentheses (§3, §4.7)

```ernest-rejected
fn f(x : (a=)) : Int = 1
```

```console
$ ern build example.ern
example.ern:1:10: [misplaced-equality-mark] the equality mark is written in a foreign function's parameters alone
1 | fn f(x : (a=)) : Int = 1
  |          ^^^^
  | = help: write `a`; the compiler infers the mark
```

### `unexpected-token`: A qualified type that ends in a lowercase name (§3)

```ernest-rejected
fn f(xs : List.a) : Int = 1
```

```console
$ ern build example.ern
example.ern:1:11: [unexpected-token] expected a type name; a qualified type ends in an uppercase name
1 | fn f(xs : List.a) : Int = 1
  |           ^^^^^^
  | = help: a type's arguments are written in parentheses, as `List(a)`, and a lowercase name after `.` names a value
```

### `unexpected-token`: Something that is no type where a type stands (§3)

```ernest-rejected
fn f(x : 1) : Int = 1
```

```console
$ ern build example.ern
example.ern:1:10: [unexpected-token] expected a type instead of the integer `1`
1 | fn f(x : 1) : Int = 1
  |          ^
```

### `reserved-word`: A function type written with `fn` (§3.4)

```ernest-rejected
fn apply(g : fn(Int) -> Int) : Int = g(1)
```

```console
$ ern build example.ern
example.ern:1:14: [reserved-word] expected a type instead of the reserved word `fn`
1 | fn apply(g : fn(Int) -> Int) : Int = g(1)
  |              ^^
  | = help: a function type is written without `fn`, as `(Int) -> Int`
```

### `unexpected-token`: A qualified name that ends in no name (§2.3)

```ernest-rejected
fn f() : Int = List.1
```

```console
$ ern build example.ern
example.ern:1:21: [unexpected-token] expected a name after `.` instead of the integer `1`
1 | fn f() : Int = List.1
  |                     ^
```

### `unexpected-token`: Two expressions with nothing between them (§5)

```ernest-rejected
fn f() : Int = 1 2
```

```console
$ ern build example.ern
example.ern:1:18: [unexpected-token] the integer `2` cannot follow an expression
1 | fn f() : Int = 1 2
  |                  ^
  | = help: a call is written `f(x)`, and statements are separated by `;`
```

### `missing-else`: An `if` without its `else` (§5.8)

```ernest-rejected
fn f(b : Bool) : Int = if b then 1
```

```console
$ ern build example.ern
example.ern:1:24: [missing-else] `if` needs an `else`
1 | fn f(b : Bool) : Int = if b then 1
  |                        ^^
  | = help: every `if` is an expression; give the other branch a value
```

### `wildcard-expression`: `_` where an expression stands (§5.10)

```ernest-rejected
fn f() : Int = _
```

```console
$ ern build example.ern
example.ern:1:16: [wildcard-expression] `_` is a pattern, not an expression
1 | fn f() : Int = _
  |                ^
```

### `reserved-word-operand`: A reserved word as an operand (§5)

```ernest-rejected
fn f(b : Bool) : Int = 1 + if b then 1 else 2
```

```console
$ ern build example.ern
example.ern:1:28: [reserved-word-operand] `if` is not an operand
1 | fn f(b : Bool) : Int = 1 + if b then 1 else 2
  |                            ^^
  | = help: parenthesize it
```

### `unexpected-token`: Something that is no expression where one stands (§5)

```ernest-rejected
fn f() : Int = )
```

```console
$ ern build example.ern
example.ern:1:16: [unexpected-token] expected an expression instead of `)`
1 | fn f() : Int = )
  |                ^
```

### `unexpected-token`: Empty parentheses where an expression stands (§3.1)

```ernest-rejected
export fn main() : Unit = ()
```

```console
$ ern build example.ern
example.ern:1:28: [unexpected-token] expected an expression instead of `)`
1 | export fn main() : Unit = ()
  |                            ^
  | = help: Unit's one value is written `Unit`
```

### `unexpected-token`: A tuple written in parentheses (§3.2)

```ernest-rejected
fn f() : Int = {
    let pair = (1, 2);
    0
}
```

```console
$ ern build example.ern
example.ern:2:18: [unexpected-token] expected `)` instead of `,`
1 | fn f() : Int = {
2 |     let pair = (1, 2);
  |                  ^
  | = help: a tuple is written `#(a, b)`
```

### `empty-block`: An empty block (§5.4)

```ernest-rejected
fn f() : Int = {}
```

```console
$ ern build example.ern
example.ern:1:17: [empty-block] a block needs at least one expression
1 | fn f() : Int = {}
  |                 ^
```

### `type-mismatch`: Two errors of one block (§11.5)

```ernest-rejected
fn f() : Unit = {
    Io.println(1);
    Io.println(2);
    Unit
}
```

```console
$ ern build example.ern
example.ern:2:16: [type-mismatch] the argument does not fit Io.println: expected String, found Int
1 | fn f() : Unit = {
2 |     Io.println(1);
  |     ---------- Io.println : (String) -> Unit
  |                ^
  | = help: write `Int.toString(...)`

example.ern:3:16: [type-mismatch] the argument does not fit Io.println: expected String, found Int
2 |     Io.println(1);
3 |     Io.println(2);
  |     ---------- Io.println : (String) -> Unit
  |                ^
  | = help: write `Int.toString(...)`
```

### `missing-block-value`: A block that ends with `;` (§5.4)

```ernest-rejected
fn f() : Int = {
    1;
}
```

```console
$ ern build example.ern
example.ern:2:6: [missing-block-value] a block ends with an expression
1 | fn f() : Int = {
2 |     1;
  |      ^
  | = help: remove the trailing `;`
```

### `missing-block-value`: A block that ends with a `let` (§5.4)

```ernest-rejected
fn f() : Int = {
    let x = 1
}
```

```console
$ ern build example.ern
example.ern:3:1: [missing-block-value] a block ends with an expression, not a `let`
2 |     let x = 1
3 | }
  | ^
  | = help: add the expression the block is worth after it
```

### `missing-block-value`: A block that ends with a local function (§5.4)

```ernest-rejected
fn f() : Int = {
    fn g() : Int = 1
}
```

```console
$ ern build example.ern
example.ern:3:1: [missing-block-value] a block ends with an expression, not a `fn`
2 |     fn g() : Int = 1
3 | }
  | ^
  | = help: add the expression the block is worth after it
```

### `unexpected-token`: A statement followed by neither `;` nor `}` (§5.4)

```ernest-rejected
fn f() : Int = {
    let x = 1;
    x )
}
```

```console
$ ern build example.ern
example.ern:3:7: [unexpected-token] expected `;` or `}` instead of `)`
2 |     let x = 1;
3 |     x )
  |       ^
```

### `unexpected-token`: An `=` after an expression (§5.4, §4.8)

```ernest-rejected
fn f(total : Int) : Int = {
    total = total + 1;
    total
}
```

```console
$ ern build example.ern
example.ern:2:11: [unexpected-token] expected `;` or `}` instead of `=`
1 | fn f(total : Int) : Int = {
2 |     total = total + 1;
  |           ^
  | = help: there is no assignment: `let` binds a name, and equality is written `==`
```

### `unexpected-token`: An `=` after a call's argument (§5.2)

```ernest-rejected
fn area(width : Int, height : Int) : Int = width * height

fn f() : Int = area(width = 2, height = 3)
```

```console
$ ern build example.ern
example.ern:3:27: [unexpected-token] expected `,` or `)` instead of `=`
2 |
3 | fn f() : Int = area(width = 2, height = 3)
  |                           ^
  | = help: an argument is given by its position, and equality is written `==`
```

### `unexpected-token`: A `let` without `=` or `<-` (§5.4)

```ernest-rejected
fn f() : Int = {
    let x 1;
    x
}
```

```console
$ ern build example.ern
example.ern:2:11: [unexpected-token] expected `:`, `=` or `<-` instead of the integer `1`
1 | fn f() : Int = {
2 |     let x 1;
  |           ^
```

### `unexpected-token`: `as` without a name (§5.10)

```ernest-rejected
fn f(x : Int) : Int =
    match x {
        1 as 2 -> 1
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:14: [unexpected-token] expected a name after `as` instead of the integer `2`
2 |     match x {
3 |         1 as 2 -> 1
  |              ^
```

### `unexpected-token`: A negative pattern that is no number (§5.10)

```ernest-rejected
fn f(x : Int) : Int =
    match x {
        -a -> 1
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:10: [unexpected-token] expected a number after `-` in a pattern instead of the name `a`
2 |     match x {
3 |         -a -> 1
  |          ^
```

### `unexpected-token`: A function's name where a pattern's constructor stands (§5.10)

```ernest-rejected
fn f(xs : List(Int)) : Int =
    match xs {
        List.map -> 1
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:9: [unexpected-token] expected a constructor; a pattern cannot name a function or value
2 |     match xs {
3 |         List.map -> 1
  |         ^^^^^^^^
```

### `unexpected-token`: Something that is no pattern where one stands (§5.10)

```ernest-rejected
fn f(x : Int) : Int =
    match x {
        ) -> 1
    }
```

```console
$ ern build example.ern
example.ern:3:9: [unexpected-token] expected a pattern instead of `)`
2 |     match x {
3 |         ) -> 1
  |         ^
```

### `unexpected-token`: Empty parentheses where a pattern stands (§3.1)

```ernest-rejected
fn f(x : Unit) : Int =
    match x {
        () -> 1
    }
```

```console
$ ern build example.ern
example.ern:3:10: [unexpected-token] expected a pattern instead of `)`
2 |     match x {
3 |         () -> 1
  |          ^
  | = help: Unit's one value is written `Unit`
```

### `pattern-hole`: A hole in a pattern (§5.10, §2.5)

```ernest-rejected
fn greeted(name : String, line : String) : Bool =
    match line {
        "hello \{name}" -> true
      | _ -> false
    }
```

```console
$ ern build example.ern
example.ern:3:9: [pattern-hole] a string in a pattern holds no hole
2 |     match line {
3 |         "hello \{name}" -> true
  |         ^^^^^^^^^^^^^^^
  | = help: bind the value and compare it in a guard
```

### `unexpected-token`: A constructor pattern the input ends inside (§5.10)

```ernest-rejected
fn f(x : Option(Int)) : Int =
    match x {
        Some(
```

```console
$ ern build example.ern
example.ern:4:1: [unexpected-token] expected a pattern instead of the end of input
3 |         Some(
4 |
  | ^
```

### `unit-specifier`: `unit`, which a size does not take (§5.11)

```ernest-rejected
fn f(n : Int) : Bytes = <<n:size(2)-unit(8)>>
```

```console
$ ern build example.ern
example.ern:1:37: [unit-specifier] there is no `unit` specifier
1 | fn f(n : Int) : Bytes = <<n:size(2)-unit(8)>>
  |                                     ^^^^
  | = help: a size counts bits, and octets for `bytes`: write `size(2 * 8)`
```

### `unknown-specifier`: A bitstring specifier the language does not have (§5.11)

```ernest-rejected
fn f(b : Bytes) : Bytes = <<b:wide>>
```

```console
$ ern build example.ern
example.ern:1:31: [unknown-specifier] unknown bitstring specifier `wide`
1 | fn f(b : Bytes) : Bytes = <<b:wide>>
  |                               ^^^^
  | = help: a specifier is `size(N)`, `bytes`, `int`, `float`, `utf8`, `utf16`, `utf32`, `big`, `little`, `signed` or `unsigned`
```

### `unexpected-token`: Something that is no bitstring specifier (§5.11)

```ernest-rejected
fn f(b : Bytes) : Bytes = <<b:1>>
```

```console
$ ern build example.ern
example.ern:1:31: [unexpected-token] expected a bitstring specifier instead of the integer `1`
1 | fn f(b : Bytes) : Bytes = <<b:1>>
  |                               ^
  | = help: a size is written `size(1)`
```

### `unexpected-token`: A missing parenthesis (§4.5)

```ernest-rejected
fn f(x : Int -> Int = x
```

```console
$ ern build example.ern
example.ern:1:14: [unexpected-token] expected `,` or `)` instead of `->`
1 | fn f(x : Int -> Int = x
  |              ^^
```

### `unexpected-token`: `<-` where a comparison with a negative number was meant (§2.6)

```ernest-rejected
fn f(a : Int) : Bool = if a<-1 then true else false
```

```console
$ ern build example.ern
example.ern:1:28: [unexpected-token] expected `then` instead of `<-`
1 | fn f(a : Int) : Bool = if a<-1 then true else false
  |                            ^^
  | = help: `<-` is one token; write `a < -1` to compare with a negative number
```

### `unexpected-token`: `++` where a concatenation was meant (§4.8)

```ernest-rejected
export fn main() : Unit = Io.println("a" ++ "b")
```

```console
$ ern build example.ern
example.ern:1:43: [unexpected-token] expected an expression instead of `+`
1 | export fn main() : Unit = Io.println("a" ++ "b")
  |                                           ^
  | = help: write `<>` to concatenate
```

### `unexpected-token`: A lowercase name where a type's name stands (§2.3, §4.3)

```ernest-rejected
type point = Point(Int)
```

```console
$ ern build example.ern
example.ern:1:6: [unexpected-token] expected a type name instead of the name `point`
1 | type point = Point(Int)
  |      ^^^^^
  | = help: a type name begins with an uppercase letter: `Point`
```

### `after-only-receive`: A `receive` with an `after` clause alone (§6.3)

```ernest-rejected
fn pause(ms : Int) : Unit =
    receive {
        after ms -> Unit
    }
```

```console
$ ern build example.ern
example.ern:3:9: [after-only-receive] a `receive` takes a message
2 |     receive {
3 |         after ms -> Unit
  |         ^^^^^
  | = help: to wait a time, write `Clock.sleep(ms)`
```

### `misplaced-after`: An `after` clause before another clause (§6.3)

```ernest-rejected
fn take() : Int receiving Int =
    receive {
        after 1000 -> 0
      | n -> n
    }
```

```console
$ ern build example.ern
example.ern:3:9: [misplaced-after] the `after` clause of a `receive` comes last
2 |     receive {
3 |         after 1000 -> 0
  |         ^^^^^
  | = help: move it after the pattern clauses
```

## Types (report §3)

### `type-argument-count`: A type given the wrong number of arguments (§3.9)

```ernest-rejected
fn f(x : Option(Int, Int)) : Int = 0
```

```console
$ ern build example.ern
example.ern:1:10: [type-argument-count] Option takes 1 type argument, not 2
1 | fn f(x : Option(Int, Int)) : Int = 0
  |          ^^^^^^^^^^^^^^^^
```

### `type-argument-count`: An alias given the wrong number of arguments (§3.12)

```ernest-rejected
type alias Pair(a) = #(a, a)

fn f(p : Pair) : Int = 0
```

```console
$ ern build example.ern
example.ern:3:10: [type-argument-count] Pair takes 1 type argument, not 0
2 |
3 | fn f(p : Pair) : Int = 0
  |          ^^^^
```

### `one-component-tuple`: A tuple type of one component (§3.2)

```ernest-rejected
fn f() : #(Int) = 1
```

```console
$ ern build example.ern
example.ern:1:10: [one-component-tuple] a tuple has two components or more
1 | fn f() : #(Int) = 1
  |          ^^
  | = help: write the component itself, or add another
```

### `second-receiving`: A second `receiving` after a function type's own (§3.4)

```ernest-rejected
fn f() : (Int) -> Int receiving String receiving Int = fn(x) = x
```

```console
$ ern build example.ern
example.ern:1:40: [second-receiving] a second `receiving` after a function type's own
1 | fn f() : (Int) -> Int receiving String receiving Int = fn(x) = x
  |                                        ^^^^^^^^^
  | = help: write the function's mailbox type after the type in parentheses, `: ((A) -> B receiving M) receiving N`
```

### `unknown-name`: A type nothing declares (§3)

```ernest-rejected
fn f(x : Color) : Int = 0
```

```console
$ ern build example.ern
example.ern:1:10: [unknown-name] unknown type Color
1 | fn f(x : Color) : Int = 0
  |          ^^^^^
```

### `unknown-name`: A type near one in scope (§11.5)

```ernest-rejected
fn f(x : Optional(Int)) : Int = 0
```

```console
$ ern build example.ern
example.ern:1:10: [unknown-name] unknown type Optional
1 | fn f(x : Optional(Int)) : Int = 0
  |          ^^^^^^^^^^^^^
  | = help: the nearest name is `Option`
```

### `unknown-name`: A qualified type nothing declares (§4.2)

```ernest-rejected
fn f(x : Io.Color) : Int = 0
```

```console
$ ern build example.ern
example.ern:1:10: [unknown-name] unknown type Io.Color
1 | fn f(x : Io.Color) : Int = 0
  |          ^^^^^^^^
```

### `private-name`: A type another module keeps private (§4.2, §11.5)

```ernest-rejected
fn f(x : Supervisor.WatcherMsg) : Int = 0
```

```console
$ ern build example.ern
example.ern:1:10: [private-name] Supervisor.WatcherMsg is a type Supervisor keeps private
1 | fn f(x : Supervisor.WatcherMsg) : Int = 0
  |          ^^^^^^^^^^^^^^^^^^^^^
  | = help: `export type WatcherMsg` in Supervisor exports it
```

### `private-name`: An alias another module keeps private (§3.12, §11.5)

```ernest
// plain.ern
type alias Mat3 = List(Int)

export fn size(rows : Mat3) : Int = List.size(rows)
```

```console
$ ern build plain.ern
$ ern shell plain.erc
Ernest 0.17.0, session 1. :help for help.
> fn f(m : Plain.Mat3) : Int = 0
input 1:1:10: [private-name] Plain.Mat3 is an alias Plain keeps private
1 | fn f(m : Plain.Mat3) : Int = 0
  |          ^^^^^^^^^^
  | = help: `export type alias Mat3` in Plain exports it
```

### `private-name`: A constructor of a private type that no export names (§4.2, §11.5)

```ernest
// plain.ern
type Secret = Secret(Int)

export fn one() : Int = 1
```

```console
$ ern build plain.ern
$ ern shell plain.erc
Ernest 0.17.0, session 1. :help for help.
> Plain.Secret(1)
input 1:1:1: [private-name] Plain.Secret is a constructor of Plain.Secret, a type Plain keeps private
1 | Plain.Secret(1)
  | ^^^^^^^^^^^^^^^
  | = help: `export type Secret` in Plain exports it
```

### `private-name`: A function another module keeps private (§4.2, §11.5)

```ernest-rejected
fn f() : Bool = Supervisor.isRestarting()
```

```console
$ ern build example.ern
example.ern:1:17: [private-name] Supervisor.isRestarting is a function Supervisor keeps private
1 | fn f() : Bool = Supervisor.isRestarting()
  |                 ^^^^^^^^^^^^^^^^^^^^^^^
  | = help: `export foreign fn isRestarting` in Supervisor exports it
```

### `private-name`: A binding another module keeps private (§4.2, §11.5)

```ernest-rejected
fn f() : Int = Clock.year10000
```

```console
$ ern build example.ern
example.ern:1:16: [private-name] Clock.year10000 is a binding Clock keeps private
1 | fn f() : Int = Clock.year10000
  |                ^^^^^^^^^^^^^^^
  | = help: `export let year10000` in Clock exports it
```

### `unknown-name`: `Prelude.` before a type the prelude lacks (§4.2, §11.5)

```ernest-rejected
fn f(x : Prelude.Color) : Int = 0
```

```console
$ ern build example.ern
example.ern:1:10: [unknown-name] unknown type Prelude.Color
1 | fn f(x : Prelude.Color) : Int = 0
  |          ^^^^^^^^^^^^^
```

### `prelude-as-name`: A type named `Prelude` (§4.2)

```ernest-rejected
type Prelude = Prelude
```

```console
$ ern build example.ern
example.ern:1:6: [prelude-as-name] Prelude names the prelude, and a type may not take it
1 | type Prelude = Prelude
  |      ^^^^^^^
```

### `prelude-as-name`: An alias named `Prelude` (§4.2, §3.12)

```ernest-rejected
type alias Prelude = Int
```

```console
$ ern build example.ern
example.ern:1:12: [prelude-as-name] Prelude names the prelude, and an alias may not take it
1 | type alias Prelude = Int
  |            ^^^^^^^
```

### `duplicate-declaration`: A type declared twice (§4.3)

```ernest-rejected
type Color = Red
type Color = Blue
```

```console
$ ern build example.ern
example.ern:2:1: [duplicate-declaration] type Color is declared twice
1 | type Color = Red
  | ---------------- first declared here
2 | type Color = Blue
  | ^^^^^^^^^^^^^^^^^
```

### `duplicate-declaration`: A constructor declared twice (§3.5)

```ernest-rejected
type Color = Red | Red
```

```console
$ ern build example.ern
example.ern:1:20: [duplicate-declaration] constructor Red is declared twice
1 | type Color = Red | Red
  |              --- first declared here
  |                    ^^^
```

### `constructor-named-as-type`: A constructor named as a type (§3.1)

```ernest-rejected
type Word = String
```

```console
$ ern build example.ern
example.ern:1:13: [constructor-named-as-type] constructor String is named as the type String
1 | type Word = String
  |             ^^^^^^
  | = help: a name for String is written `type alias Word = String`, and a new type that holds one `type Word = Word(String)`
```

### `constructor-named-as-type`: A type that holds a prelude type (§3.1)

```ernest-rejected
type Names = List(String)
```

```console
$ ern build example.ern
example.ern:1:14: [constructor-named-as-type] constructor List is named as the type List
1 | type Names = List(String)
  |              ^^^^^^^^^^^^
  | = help: a name for List(String) is written `type alias Names = List(String)`, and a new type that holds one `type Names = Names(List(String))`
```

### `constructor-named-as-type`: A constructor named as the prelude's type (§3.1, §2.3)

```ernest-rejected
type Failure = Down(String)
```

```console
$ ern build example.ern
example.ern:1:16: [constructor-named-as-type] constructor Down is named as the type Down
1 | type Failure = Down(String)
  |                ^^^^^^^^^^^^
  | = help: rename the constructor; Down is the prelude's type
```

### `constructor-named-as-type`: A constructor named as an alias (§3.1, §3.12)

```ernest-rejected
type alias Names = List(String)

type Wrap = Names
```

```console
$ ern build example.ern
example.ern:3:13: [constructor-named-as-type] constructor Names is named as the alias Names
2 |
3 | type Wrap = Names
  |             ^^^^^
  | = help: a name for Names is written `type alias Wrap = Names`, and a new type that holds one `type Wrap = Wrap(Names)`
```

### `constructor-named-as-type`: A constructor named as another type of the module (§3.1)

```ernest-rejected
type Size = Small | Large

type Shape = Size(Int)
```

```console
$ ern build example.ern
example.ern:3:14: [constructor-named-as-type] constructor Size is named as the type Size
2 |
3 | type Shape = Size(Int)
  |              ^^^^^^^^^
  | = help: rename the constructor; Size is a type this module declares
```

### `constructor-named-as-type`: A constructor named as a type of the session (§3.1, §11.2)

```console
$ ern shell
Ernest 0.17.0, session 1. :help for help.
> type Size = Small | Large
type Size
> type Shape = Size(Int)
input 2:1:14: [constructor-named-as-type] constructor Size is named as the type Size
1 | type Shape = Size(Int)
  |              ^^^^^^^^^
  | = help: rename the constructor; Size is a type the session declares
```

### `duplicate-declaration`: A field named twice in a constructor (§3.5)

```ernest-rejected
type Point = Point(x : Int, x : Int)
```

```console
$ ern build example.ern
example.ern:1:29: [duplicate-declaration] field x is declared twice
1 | type Point = Point(x : Int, x : Int)
  |                    ------- first declared here
  |                             ^^^^^^^
```

### `several-positional-fields`: A constructor with two positional fields (§3.5)

```ernest-rejected
type Vec = Vec(Float, Float)
```

```console
$ ern build example.ern
example.ern:1:21: [several-positional-fields] a constructor has exactly one positional field
1 | type Vec = Vec(Float, Float)
  |                     ^
  | = help: name the fields, `Vec(x : ..., y : ...)`, or hold a tuple, `Vec(#(..., ...))`
```

### `duplicate-variable`: A type parameter written twice (§4.3)

```ernest-rejected
type Pair(a, a) = Pair(a)
```

```console
$ ern build example.ern
example.ern:1:14: [duplicate-variable] type variable a appears twice among the parameters of Pair
1 | type Pair(a, a) = Pair(a)
  |           - first written here
  |              ^
```

### `unbound-type-variable`: A type variable that is no parameter (§3.9)

```ernest-rejected
type Box = Box(a)
```

```console
$ ern build example.ern
example.ern:1:16: [unbound-type-variable] type variable a is not a parameter of Box
1 | type Box = Box(a)
  |                ^
  | = help: `type Box(a) = ...` declares it
```

### `unbound-type-variable`: A type variable that is no parameter of an alias (§3.12)

```ernest-rejected
type alias Items = List(a)
```

```console
$ ern build example.ern
example.ern:1:25: [unbound-type-variable] type variable a is not a parameter of Items
1 | type alias Items = List(a)
  |                         ^
  | = help: `type alias Items(a) = ...` declares it
```

### `rigid-type-variable`: A type variable of an annotation used as one type (§3.9)

```ernest-rejected
fn f(x : Either(a, Int)) : Either(String, Int) = { let y <- x; Right(y) }
```

```console
$ ern build example.ern
example.ern:1:1: [rigid-type-variable] type variable a in the annotation is used as String
1 | fn f(x : Either(a, Int)) : Either(String, Int) = { let y <- x; Right(y) }
  | ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
```

### `ungeneralized-type-variable`: A type variable in the annotation of a block's `let` (§3.9)

```ernest-rejected
fn f() : Int = { let y : List(b) = []; 1 }
```

```console
$ ern build example.ern
example.ern:1:18: [ungeneralized-type-variable] type variable b in the annotation means every type, and a `let` in a block is generalized only over a lambda
1 | fn f() : Int = { let y : List(b) = []; 1 }
  |                  ^^^^^^^^^^^^^^^^^^^^
  | = help: write the type, or leave the annotation out
```

### `recursive-alias`: An alias that names itself (§3.12)

```ernest-rejected
type alias Tree = List(Tree)
```

```console
$ ern build example.ern
example.ern:1:24: [recursive-alias] the alias Tree names itself
1 | type alias Tree = List(Tree)
  |                        ^^^^
  | = help: a type that holds itself has a constructor, `type Tree = Tree(List(Tree))`
```

### `recursive-alias`: Aliases that name one another (§3.12)

```ernest-rejected
type alias A = List(B)

type alias B = C

type alias C = A
```

```console
$ ern build example.ern
example.ern:1:21: [recursive-alias] the alias A names itself through B and C
1 | type alias A = List(B)
  |                     ^
  | = help: a type that holds itself has a constructor, `type A = A(List(B))`
```

### `unused-alias-parameter`: An alias's parameter that its body does not name (§3.12)

```ernest-rejected
type alias Tagged(t) = Float
```

```console
$ ern build example.ern
example.ern:1:19: [unused-alias-parameter] the parameter t of Tagged occurs nowhere in its body
1 | type alias Tagged(t) = Float
  |                   ^
  | = help: a parameter that only tells two types apart is a type's, `type Tagged(t) = Tagged(Float)`
```

### `type-mismatch`: A value of a type's previous version at the prompt (§11.2, §8.7)

```console
$ ern shell
Ernest 0.17.0, session 1. :help for help.
> Fs.write(Path("counter.ern"), String.toUtf8("export type Msg = Inc(Int)\n"), 1000)
Right(Unit) : Either(Io.Error, Unit)
> :load Counter
Counter, compiled from counter.ern
> let inc = Counter.Inc
inc : (Int) -> Counter.Msg
> Fs.write(Path("counter.ern"), String.toUtf8("export type Msg = Inc(Int) | Reset\n"), 1000)
Right(Unit) : Either(Io.Error, Unit)
> :reload
Counter, compiled again
Counter.Msg changed: the binding inc is of its previous version, Counter$1.Msg
> let m : Counter.Msg = inc(1)
input 6:1:23: [type-mismatch] the value does not have the declared type: expected Counter.Msg, found Counter$1.Msg
1 | let m : Counter.Msg = inc(1)
  |         ----------- declared Counter.Msg here
  |                       ^^^^^^
  | = help: Counter$1.Msg is of a previous version of Counter, which a reload replaced
```

### `unsettled-binding`: A binding at the prompt whose type the input leaves open (§11.2)

```console
$ ern shell
Ernest 0.17.0, session 1. :help for help.
> let xs = []
input 1:1:1: [unsettled-binding] the type of xs is not determined by this input; it is List(a)
1 | let xs = []
  | ^^^^^^^^^^^
  | = help: bind it with an annotation that settles the variable, as in `let xs : List(Int) = []`, or declare a function with `fn`
```

### `nonuniform-recursion`: A recursive type named at other than its parameters (§3.9)

```ernest-rejected
type Nest(a) = Flat(a) | Deeper(Nest(List(a)))
```

```console
$ ern build example.ern
example.ern:1:33: [nonuniform-recursion] Nest is named at List(a) in its own fields, and a type of a recursive group is named in its fields at the declaring type's parameters alone
1 | type Nest(a) = Flat(a) | Deeper(Nest(List(a)))
  |                                 ^^^^^^^^^^^^^
  | = help: write `Nest(a)`, or `List(Nest(a))` to hold it in a List
```

### `nonuniform-recursion`: A recursive type named at its parameters in another order (§3.9)

```ernest-rejected
type Flip(a, b) = End(a) | Turn(Flip(b, a))
```

```console
$ ern build example.ern
example.ern:1:33: [nonuniform-recursion] Flip is named at (b, a) in its own fields, and a type of a recursive group is named in its fields at the declaring type's parameters, each in its place, (a, b)
1 | type Flip(a, b) = End(a) | Turn(Flip(b, a))
  |                                 ^^^^^^^^^^
  | = help: write `Flip(a, b)`
```

### `nonuniform-recursion`: A recursive type named at other than its parameters through an alias (§3.9, §3.12)

```ernest-rejected
type Tree(a) = Leaf(a) | Node(Forest)

type alias Forest = List(Tree(Int))
```

```console
$ ern build example.ern
example.ern:1:31: [nonuniform-recursion] Tree is named at Int in its own fields, and a type of a recursive group is named in its fields at the declaring type's parameters alone
1 | type Tree(a) = Leaf(a) | Node(Forest)
  |                               ^^^^^^
...
3 | type alias Forest = List(Tree(Int))
  |                          --------- named here, in the body of Forest
  | = help: write `Tree(a)`
```

## Declarations (report §4)

### `misplaced-equality-mark`: An equality mark outside a foreign function (§4.7)

```ernest-rejected
fn f(xs : List(a=)) : Int = 1
```

```console
$ ern build example.ern
example.ern:1:16: [misplaced-equality-mark] the equality mark is written in a foreign function's parameters alone
1 | fn f(xs : List(a=)) : Int = 1
  |                ^^
  | = help: write `a`; the compiler infers the mark
```

### `duplicate-mark`: A foreign function's equality mark written twice (§4.7)

```ernest-rejected
foreign fn member(list : List(a=), element : a=) : Bool =
    "lists:member/2"
```

```console
$ ern build example.ern
example.ern:1:46: [duplicate-mark] a is marked twice
1 | foreign fn member(list : List(a=), element : a=) : Bool =
  |                               -- first here
  |                                              ^^
  | = help: write `a=` once; it marks every occurrence of a
```

### `misplaced-equality-mark`: An equality mark in a foreign function's result type (§4.7)

```ernest-rejected
foreign fn first(list : List(a)) : List(a=) =
    "erlang:hd/1"
```

```console
$ ern build example.ern
example.ern:1:41: [misplaced-equality-mark] a foreign function's result type takes no equality mark
1 | foreign fn first(list : List(a)) : List(a=) =
  |                                         ^^
  | = help: mark a in the parameters, `a=`
```

### `process-only-mark`: The process-only mark written in a type (§4.7)

```ernest-rejected
fn f(x : a+) : Int = 1
```

```console
$ ern build example.ern
example.ern:1:10: [process-only-mark] the process-only mark is never written
1 | fn f(x : a+) : Int = 1
  |          ^^
  | = help: write `a`; the compiler infers the mark
```

### `duplicate-declaration`: A value declared twice (§4.6)

```ernest-rejected
let n = 1

let n = 2
```

```console
$ ern build example.ern
example.ern:3:1: [duplicate-declaration] value n is declared twice
1 | let n = 1
  | --------- first declared here
...
3 | let n = 2
  | ^^^^^^^^^
```

### `multiple-clauses`: A function written in two clauses (§4.5)

```ernest-rejected
fn size(xs : List(Int)) : Int = 0

fn size(xs : List(Int)) : Int = List.size(xs)
```

```console
$ ern build example.ern
example.ern:3:1: [multiple-clauses] a function has one clause
1 | fn size(xs : List(Int)) : Int = 0
  | --------------------------------- first clause
...
3 | fn size(xs : List(Int)) : Int = List.size(xs)
  | ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  | = help: write one clause whose body is a `match`
```

### `member-of-undeclared-type`: A member of a type the module does not declare (§4.2)

```ernest-rejected
fn Color.negate(n : Int) : Int = n
```

```console
$ ern build example.ern
example.ern:1:4: [member-of-undeclared-type] Color is not a type declared in this module
1 | fn Color.negate(n : Int) : Int = n
  |    ^^^^^^^^^^^^
```

### `alias-member`: A member of an alias (§3.12, §4.5)

```ernest-rejected
type Vec = Vec(Int)

type alias V = Vec

fn V.+(a : V, b : V) : V = a
```

```console
$ ern build example.ern
example.ern:5:4: [alias-member] V is an alias, and takes no member
4 |
5 | fn V.+(a : V, b : V) : V = a
  |    ^^^
  | = help: declare it on the type, `fn Vec.+`
```

### `host-name-too-long`: A member whose Erlang name the host cannot hold (§11.1)

```ernest-rejected
type Vxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx = Point(x : Int, y : Int) derives compare
```

```console
$ ern build example.ern
example.ern:1:281: [host-name-too-long] the Erlang name of the derived member compare, its type's name and its own joined by `.`, is 256 characters long, and the host's names are at most 255
1 | type Vxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx = Point(x : Int, y : Int) derives compare
  |                                                                                                                                                                                                                                                                                         ^^^^^^^^^^^^^^^
  | = help: shorten the type's name to at most 247 characters
```

### `member-signature`: An operator member of the wrong shape (§4.8)

```ernest-rejected
type Money = Money(Int)

fn Money.+(a : Money, b : Int) : Money = a
```

```console
$ ern build example.ern
example.ern:3:23: [member-signature] Money.+ must have the type (Money, Money) -> Money, not (Money, Int) -> Money
2 |
3 | fn Money.+(a : Money, b : Int) : Money = a
  |                       ^^^^^^^
  | = help: a member named by an operator takes two values of its type and receives nothing
```

### `ungeneralized-let`: A top-level `let` whose initializer is no value and whose type is not determined (§4.6)

```ernest-rejected
fn hold(value : a) : Unit receiving a =
    receive {
        next -> hold(next)
    }

let inbox = spawn(fn() = hold(None))
```

```console
$ ern build example.ern
example.ern:6:1: [ungeneralized-let] the type of inbox, Address(Option(a)), is not determined, and a top-level `let` whose initializer is no value is not generalized where its type holds an address
5 |
6 | let inbox = spawn(fn() = hold(None))
  | ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  | = help: annotate it, `let inbox : Address(Option(...)) = ...`
```

### `ungeneralized-let`: A top-level `let` whose initializer is no value and whose type holds another module's abstract type (§4.6)

```ernest-rejected
let start = #(Random.seed(7), [])
```

```console
$ ern build example.ern
example.ern:1:1: [ungeneralized-let] the type of start, #(Random.Seed, List(a)), is not determined, and a top-level `let` whose initializer is no value is not generalized where its type holds the abstract type Random.Seed
1 | let start = #(Random.seed(7), [])
  | ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  | = help: annotate it, `let start : #(Random.Seed, List(...)) = ...`
```

### `implementation-arity`: A foreign implementation of the wrong arity (§8.4)

```ernest-rejected
foreign fn size(t : Foreign.Term) : Int =
    "erlang:tuple_size/2"
```

```console
$ ern build example.ern
example.ern:2:5: [implementation-arity] the implementation names arity 2, and size has 1 parameter
1 | foreign fn size(t : Foreign.Term) : Int =
2 |     "erlang:tuple_size/2"
  |     ^^^^^^^^^^^^^^^^^^^^^
```

### `malformed-implementation`: A foreign implementation that is no `module:function/arity` (§8.4)

```ernest-rejected
foreign fn size(t : Foreign.Term) : Int =
    "tuple_size"
```

```console
$ ern build example.ern
example.ern:2:5: [malformed-implementation] the implementation of size is not written `module:function/arity`
1 | foreign fn size(t : Foreign.Term) : Int =
2 |     "tuple_size"
  |     ^^^^^^^^^^^^
  | = help: write the host's module and function and the arity 1, as `module:function/1`, each as Erlang writes an atom
```

### `malformed-implementation`: A foreign implementation whose module's name the host does not take (§8.4)

```ernest-rejected
foreign fn info() : Foreign.Term =
    "'a\\nb':module_info/0"
```

```console
$ ern build example.ern
example.ern:2:5: [malformed-implementation] the implementation of info is not written `module:function/arity`
1 | foreign fn info() : Foreign.Term =
2 |     "'a\\nb':module_info/0"
  |     ^^^^^^^^^^^^^^^^^^^^^^^
  | = help: the host takes a module's name of Latin-1 characters, and no control character
```

### `malformed-implementation`: A foreign implementation whose module's name has no visible character (§8.4)

```ernest-rejected
foreign fn info() : Foreign.Term =
    "' ':module_info/0"
```

```console
$ ern build example.ern
example.ern:2:5: [malformed-implementation] the implementation of info is not written `module:function/arity`
1 | foreign fn info() : Foreign.Term =
2 |     "' ':module_info/0"
  |     ^^^^^^^^^^^^^^^^^^^
  | = help: the host takes a module's name with a visible character
```

### `implementation-names-unit`: A foreign implementation that names a unit (§11.1)

```ernest-rejected
foreign fn twice(n : Int) : Int =
    "ern@util:twice/1"
```

```console
$ ern build example.ern
example.ern:2:5: [implementation-names-unit] the implementation names ern@util, a unit of Ernest's, whose functions are named by their position
1 | foreign fn twice(n : Int) : Int =
2 |     "ern@util:twice/1"
  |     ^^^^^^^^^^^^^^^^^^
  | = help: call an Ernest function by its name, and name the host's own module here
```

### `type-not-known-whole`: `Foreign.term` on a type variable (§8.4, Appendix E.12)

```ernest-rejected
fn give(x : a) : Foreign.Term =
    Foreign.term(x)
```

```console
$ ern build example.ern
example.ern:2:5: [type-not-known-whole] the type a is not known whole here, and Foreign.term gives foreign code a value by its type
1 | fn give(x : a) : Foreign.Term =
2 |     Foreign.term(x)
  |     ^^^^^^^^^^^^
  | = help: a value of a type variable is given by a `foreign fn` whose parameter is of that variable
```

### `refutable-parameter`: A refutable parameter pattern (§4.5)

```ernest-rejected
fn f(Some(x)) : Int = x
```

```console
$ ern build example.ern
example.ern:1:6: [refutable-parameter] a parameter pattern must be irrefutable
1 | fn f(Some(x)) : Int = x
  |      ^^^^^^^
  | = help: take the value whole, and match on it in the body
```

### `type-mismatch`: A parameter pattern that does not fit its annotation (§4.5)

```ernest-rejected
fn f(#(a, b) : Int) : Int = a
```

```console
$ ern build example.ern
example.ern:1:6: [type-mismatch] the parameter pattern does not fit its annotation: expected Int, found #(c, d)
1 | fn f(#(a, b) : Int) : Int = a
  |      ^^^^^^^
  |                --- declared Int here
```

### `type-mismatch`: A body that does not have the declared result type (§4.5)

```ernest-rejected
fn f() : Int = "one"
```

```console
$ ern build example.ern
example.ern:1:16: [type-mismatch] the body does not have the declared result type: expected Int, found String
1 | fn f() : Int = "one"
  |          --- result type Int declared here
  |                ^^^^^
```

### `unused-receiving`: `receiving m` on a body that receives nothing (§4.5)

```ernest-rejected
fn k() : Int receiving m = 5
```

```console
$ ern build example.ern
example.ern:1:24: [unused-receiving] k receives nothing, and `receiving m` names no parameter's mailbox type
1 | fn k() : Int receiving m = 5
  |                        ^
  | = help: write k's type without `receiving`
```

### `no-mailbox`: A `receiving` in an alias's expansion (§3.12, §11.5)

```ernest-rejected
type Msg = Go

type alias Handler = (Int) -> Int receiving Msg

fn f() : Handler =
    receive { Go -> fn(n : Int) = n }
```

```console
$ ern build example.ern
example.ern:6:5: [no-mailbox] `receive` needs a mailbox, and f receives nothing
4 |
5 | fn f() : Handler =
  |          ------- the `receiving` is Handler's, and f receives nothing
6 |     receive { Go -> fn(n : Int) = n }
  |     ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  | = help: write `: Handler receiving Msg`
```

### `unused-receiving`: `receiving m` on a lambda that receives nothing (§4.5)

```ernest-rejected
let f = fn() : Int receiving m = 5
```

```console
$ ern build example.ern
example.ern:1:30: [unused-receiving] the lambda receives nothing, and `receiving m` names no parameter's mailbox type
1 | let f = fn() : Int receiving m = 5
  |                              ^
  | = help: write the lambda's type without `receiving`
```

### `type-mismatch`: A value that does not have the declared type (§4.6)

```ernest-rejected
let n : Int = "one"
```

```console
$ ern build example.ern
example.ern:1:15: [type-mismatch] the value does not have the declared type: expected Int, found String
1 | let n : Int = "one"
  |         --- declared Int here
  |               ^^^^^
```

### `refutable-let`: A refutable `let` pattern (§4.6)

```ernest-rejected
fn f(o : Option(Int)) : Int = {
    let Some(x) = o;
    x
}
```

```console
$ ern build example.ern
example.ern:2:5: [refutable-let] a `let` pattern must be irrefutable
1 | fn f(o : Option(Int)) : Int = {
2 |     let Some(x) = o;
  |     ^^^^^^^^^^^^^^^
  | = help: use `match` for a pattern that can fail
```

### `type-mismatch`: A `let` pattern that does not fit the value (§4.6)

```ernest-rejected
fn f() : Int = {
    let #(a, b) = 1;
    a
}
```

```console
$ ern build example.ern
example.ern:2:9: [type-mismatch] the pattern does not fit the value: expected Int, found #(c, d)
1 | fn f() : Int = {
2 |     let #(a, b) = 1;
  |         ^^^^^^^
  |                   - the value has type Int
```

### `cyclic-initializer`: A top-level `let` that depends on itself through a function (§8.5)

```ernest-rejected
let handlers = [f]

fn f() : Int = List.size(handlers)
```

```console
$ ern build example.ern
example.ern:1:1: [cyclic-initializer] the initializer of handlers depends on itself, through f
1 | let handlers = [f]
  | ^^^^^^^^^^^^^^^^^^
  | = help: f reads handlers when it is called; a `fn handlers() = ...` builds the value when it is asked for
```

## Names (report §4.2)

### `unknown-name`: A name nothing binds (§4.2)

```ernest-rejected
fn f() : Int = count
```

```console
$ ern build example.ern
example.ern:1:16: [unknown-name] unknown name count
1 | fn f() : Int = count
  |                ^^^^^
```

### `unknown-name`: A qualified name nothing declares (§4.2)

```ernest-rejected
fn f() : Int = List.count([1])
```

```console
$ ern build example.ern
example.ern:1:16: [unknown-name] unknown name List.count
1 | fn f() : Int = List.count([1])
  |                ^^^^^^^^^^
```

### `unknown-name`: A qualified name near one its namespace exports (§4.2, §11.5)

```ernest-rejected
fn f(xs : List(Int)) : Unit = List.foreach(xs, fn(x) = Io.println(Int.toString(x)))
```

```console
$ ern build example.ern
example.ern:1:31: [unknown-name] unknown name List.foreach
1 | fn f(xs : List(Int)) : Unit = List.foreach(xs, fn(x) = Io.println(Int.toString(x)))
  |                               ^^^^^^^^^^^^
  | = help: the nearest name List exports is `List.forEach`
```

### `unknown-module`: A module found nowhere (§4.2, §11.5)

```ernest-rejected
fn f() : Int = Geo.origin()
```

```console
$ ern build example.ern
example.ern:1:16: [unknown-module] no module Geo under the source root or on the load path
1 | fn f() : Int = Geo.origin()
  |                ^^^^^^^^^^
```

### `unknown-name`: A root module a nearer namespace hides (§4.2, §11.5)

```ernest
// top/shell/json/pretty.ern
export fn pretty() : String = "pretty"
```

```ernest-rejected
// top/shell.ern
export fn valued(value : Json.Value) : Int = 0
```

```console
$ ern build top/shell.ern
top/shell.ern:2:26: [unknown-name] unknown type Top.Shell.Json.Value
1 | // top/shell.ern
2 | export fn valued(value : Json.Value) : Int = 0
  |                          ^^^^^^^^^^
  | = help: Json here is Top.Shell.Json, which hides the root's Json from Top.Shell; give it another name to reach the root's
```

### `toolchain-namespace`: A name under `Ernest`, the toolchain's own (§4.2)

```ernest-rejected
export fn main() : Unit = Ernest.Shell.main()
```

```console
$ ern build example.ern
example.ern:1:27: [toolchain-namespace] unknown name Ernest.Shell.main: a name under Ernest is the toolchain's own, and no program's
1 | export fn main() : Unit = Ernest.Shell.main()
  |                           ^^^^^^^^^^^^^^^^^
```

### `named-member`: A member's name called (§4.5)

```ernest-rejected
fn later(a : Int, b : Int) : Bool =
    Int.compare(a, b) == Greater
```

```console
$ ern build example.ern
example.ern:2:5: [named-member] `Int.compare` names a member, which an expression reaches through `compare`
1 | fn later(a : Int, b : Int) : Bool =
2 |     Int.compare(a, b) == Greater
  |     ^^^^^^^^^^^
  | = help: write `compare(a, b)`
```

### `named-member`: A member's name as a value (§4.5)

```ernest-rejected
fn opposites(list : List(Int)) : List(Int) =
    List.map(list, Int.negate)
```

```console
$ ern build example.ern
example.ern:2:20: [named-member] `Int.negate` names a member, which an expression reaches through prefix `-`
1 | fn opposites(list : List(Int)) : List(Int) =
2 |     List.map(list, Int.negate)
  |                    ^^^^^^^^^^
  | = help: where a function is wanted, write a lambda, `fn(x) = -x`
```

### `prelude-namespace`: `Prelude.` before a namespace (§4.2)

```ernest-rejected
fn f() : Unit = Prelude.Io.println("x")
```

```console
$ ern build example.ern
example.ern:1:17: [prelude-namespace] Prelude.Io.println: Prelude takes one name the prelude declares, as `Prelude.Some`
1 | fn f() : Unit = Prelude.Io.println("x")
  |                 ^^^^^^^^^^^^^^^^^^
  | = help: write `Io.println`
```

### `unknown-name`: A constructor nothing declares (§4.2)

```ernest-rejected
fn f() : Int = {
    let c = Red;
    1
}
```

```console
$ ern build example.ern
example.ern:2:13: [unknown-name] unknown constructor Red
1 | fn f() : Int = {
2 |     let c = Red;
  |             ^^^
```

### `unknown-name`: A constructor near one in scope (§11.5)

```ernest-rejected
fn f() : Option(Int) = Sme(1)
```

```console
$ ern build example.ern
example.ern:1:24: [unknown-name] unknown constructor Sme
1 | fn f() : Option(Int) = Sme(1)
  |                        ^^^^^^
  | = help: the nearest name is `Some`
```

### `unknown-name`: A type with no constructor named as a value (§3.5)

```ernest-rejected
type Quiet

fn f() : Unit = {
    let q = Quiet;
    Unit
}
```

```console
$ ern build example.ern
example.ern:4:13: [unknown-name] unknown constructor Quiet
3 | fn f() : Unit = {
4 |     let q = Quiet;
  |             ^^^^^
  | = help: Quiet is a type with no constructor; a type of one value is declared `type Quiet = Quiet`
```

### `unknown-name`: An alias named as a value (§3.12)

```ernest-rejected
type alias Point = #(Int, Int)

fn origin() : Point = Point(#(0, 0))
```

```console
$ ern build example.ern
example.ern:3:23: [unknown-name] unknown constructor Point
2 |
3 | fn origin() : Point = Point(#(0, 0))
  |                       ^^^^^^^^^^^^^^
  | = help: Point is an alias of #(Int, Int), and has no constructor
```

### `alias-namespace`: An alias as a namespace (§3.12, §11.5)

```ernest-rejected
type alias Money = Int

fn shown(m : Money) : String = Money.toString(m)
```

```console
$ ern build example.ern
example.ern:3:32: [alias-namespace] Money is an alias, which is no namespace
2 |
3 | fn shown(m : Money) : String = Money.toString(m)
  |                                ^^^^^^^^^^^^^^
  | = help: write `Int.toString`
```

### `unknown-name`: The prelude's `Never` named as a pattern (§3.5)

```ernest-rejected
fn f(n : Int) : Int =
    match n {
        Never -> 1
      | _ -> 2
    }
```

```console
$ ern build example.ern
example.ern:3:9: [unknown-name] unknown constructor Never
2 |     match n {
3 |         Never -> 1
  |         ^^^^^
  | = help: Never is a type with no constructor, and has no value
```

### `unknown-name`: A constructor of another module's type written plain (§4.2, §11.5)

```ernest-rejected
fn missing(error : Io.Error) : Bool =
    match error {
        NotFound -> True
      | _ -> False
    }
```

```console
$ ern build example.ern
example.ern:3:9: [unknown-name] unknown constructor NotFound
2 |     match error {
3 |         NotFound -> True
  |         ^^^^^^^^
  | = help: write `Io.NotFound`
```

### `type-mismatch`: A shadowed prelude constructor where the prelude's is wanted (§4.2)

```ernest-rejected
type Outcome = Unknown(Int) | Known

fn reason() : Reason =
    Unknown
```

```console
$ ern build example.ern
example.ern:4:5: [type-mismatch] the body does not have the declared result type: expected Reason, found (Int) -> Outcome
2 |
3 | fn reason() : Reason =
  |               ------ result type Reason declared here
4 |     Unknown
  |     ------- Unknown here is this module's constructor, and the prelude's is Prelude.Unknown
  |     ^^^^^^^
```

### `overqualified-name`: `Prelude.` where nothing hides the name (§4.2)

```ernest-rejected
fn f() : Option(Int) = Prelude.Some(1)
```

```console
$ ern build example.ern
example.ern:1:24: [overqualified-name] Prelude.Some is written only where the module hides the prelude's Some
1 | fn f() : Option(Int) = Prelude.Some(1)
  |                        ^^^^^^^^^^^^
  | = help: write `Some`
```

### `unknown-name`: `Prelude.` before a constructor the prelude lacks (§4.2, §11.5)

```ernest-rejected
fn f() : Int = {
    let c = Prelude.Red;
    1
}
```

```console
$ ern build example.ern
example.ern:2:13: [unknown-name] unknown constructor Prelude.Red
1 | fn f() : Int = {
2 |     let c = Prelude.Red;
  |             ^^^^^^^^^^^
```

### `unknown-name`: A qualified constructor nothing declares (§4.2)

```ernest-rejected
fn f() : Int = {
    let c = Io.Red;
    1
}
```

```console
$ ern build example.ern
example.ern:2:13: [unknown-name] unknown constructor Io.Red
1 | fn f() : Int = {
2 |     let c = Io.Red;
  |             ^^^^^^
```

### `private-name`: A constructor of a type another module keeps private (§4.2, §11.5)

```ernest-rejected
fn f() : Int = {
    let c = Supervisor.SupervisorDied;
    1
}
```

```console
$ ern build example.ern
example.ern:2:13: [private-name] Supervisor.SupervisorDied is a constructor of Supervisor.WatcherMsg, a type Supervisor keeps private
1 | fn f() : Int = {
2 |     let c = Supervisor.SupervisorDied;
  |             ^^^^^^^^^^^^^^^^^^^^^^^^^
  | = help: `export type WatcherMsg` in Supervisor exports it
```

### `abstract-constructor`: Another module's abstract constructor (§4.4)

```ernest-rejected
fn f() : Random.Seed = Random.Seed(1)
```

```console
$ ern build example.ern
example.ern:1:24: [abstract-constructor] Random.Seed is the constructor of an abstract type and is not visible outside its module
1 | fn f() : Random.Seed = Random.Seed(1)
  |                        ^^^^^^^^^^^^^^
```

### `abstract-constructor`: An abstract constructor of an earlier input (§4.4, §11.2)

```console
$ ern shell
Ernest 0.17.0, session 1. :help for help.
> export abstract type Box = Box(Int)
abstract type Box
> Box(1)
input 2:1:1: [abstract-constructor] Box is the constructor of an abstract type and is not visible outside the input that declared it
1 | Box(1)
  | ^^^^^^
```

### `private-abstract-type`: A private abstract type (§4.4)

```ernest-rejected
abstract type Box = Box(Int)
```

```console
$ ern build example.ern
example.ern:1:1: [private-abstract-type] Box is an abstract type the module keeps private, which hides its constructors from no module
1 | abstract type Box = Box(Int)
  | ^^^^^^^^
  | = help: export it, or declare it `type`
```

### `abstract-hides-nothing`: An abstract type with no constructor (§4.4, §3.5)

```ernest-rejected
export abstract type Quiet
```

```console
$ ern build example.ern
example.ern:1:8: [abstract-hides-nothing] Quiet has no constructor for `abstract` to hide
1 | export abstract type Quiet
  |        ^^^^^^^^
  | = help: write `export type Quiet`
```

### `abstract-hides-nothing`: An abstract alias (§3.12, §4.4)

```ernest-rejected
export abstract type alias Mat3 = Int
```

```console
$ ern build example.ern
example.ern:1:8: [abstract-hides-nothing] Mat3 is an alias, which has no constructor for `abstract` to hide
1 | export abstract type alias Mat3 = Int
  |        ^^^^^^^^
  | = help: a type that hides what it holds has a constructor, `export abstract type Mat3 = Mat3(...)`
```

### `exposed-private-type`: A private type in an exported signature (§4.2)

```ernest-rejected
type Box = Box(Int)

export fn f() : Box = Box(1)
```

```console
$ ern build example.ern
example.ern:3:8: [exposed-private-type] f is exported and its type names Box, which this module keeps private
2 |
3 | export fn f() : Box = Box(1)
  |        ^^^^^^^^^^^^^^^^^^^^^
  | = help: export Box, or export it as `export abstract type Box` so that its constructors stay private
```

### `exposed-private-type`: A private type with no constructor in an exported signature (§4.2, §3.5)

```ernest-rejected
type Quiet

export fn f(q : Quiet) : Int = 1
```

```console
$ ern build example.ern
example.ern:3:8: [exposed-private-type] f is exported and its type names Quiet, which this module keeps private
2 |
3 | export fn f(q : Quiet) : Int = 1
  |        ^^^^^^^^^^^^^^^^^^^^^^^^^
  | = help: export Quiet
```

### `exposed-private-type`: An exported alias that names a private type (§4.2, §3.12)

```ernest-rejected
type Cell = Cell(Int)

export type alias Row = List(Cell)
```

```console
$ ern build example.ern
example.ern:3:8: [exposed-private-type] Row is exported and its type names Cell, which this module keeps private
2 |
3 | export type alias Row = List(Cell)
  |        ^^^^^^^^^^^^^^^^^^^^^^^^^^^
  | = help: export Cell, or export it as `export abstract type Cell` so that its constructors stay private
```

### `overqualified-name`: A module's own name written qualified where nothing hides it (§4.2)

```ernest-rejected
fn helper() : Int = 1

export fn main() : Unit = Io.println(Int.toString(Example.helper()))
```

```console
$ ern build example.ern
example.ern:3:51: [overqualified-name] Example.helper is written only where a binding hides helper
2 |
3 | export fn main() : Unit = Io.println(Int.toString(Example.helper()))
  |                                                   ^^^^^^^^^^^^^^
  | = help: write `helper`
```

### `overqualified-name`: A module's own constructor written qualified (§4.2)

```ernest-rejected
type Box = Box(Int)

fn f() : Box = Example.Box(1)
```

```console
$ ern build example.ern
example.ern:3:16: [overqualified-name] Example.Box is the module's own Box, which no binding hides
2 |
3 | fn f() : Box = Example.Box(1)
  |                ^^^^^^^^^^^
  | = help: write `Box`
```

### `overqualified-name`: A name written longer than its shortest resolving form (§4.2, §11.5)

```ernest-rejected
// shop/cart.ern
fn count() : Int = 1

export fn twice(count : Int) : Int = count + Shop.Cart.count()
```

```console
$ ern build shop/cart.ern
shop/cart.ern:4:46: [overqualified-name] Shop.Cart.count is written longer than its shortest resolving form
3 |
4 | export fn twice(count : Int) : Int = count + Shop.Cart.count()
  |                                              ^^^^^^^^^^^^^^^
  | = help: write `Cart.count`
```

### `use-shortens-nothing`: A `use` that shortens nothing (§4.2, §11.5)

```ernest-rejected
use Io

export fn main() : Unit = Io.println("hi")
```

```console
$ ern build example.ern
example.ern:1:5: [use-shortens-nothing] a `use` of Io shortens nothing
1 | use Io
  |     ^^
  | = help: `Io` names it already
```

### `use-of-declaration`: A `use` of a type (§4.2, §11.5)

```ernest-rejected
use OrderedSet.Set

fn empty() : Set(Int) = OrderedSet.empty()
```

```console
$ ern build example.ern
example.ern:1:5: [use-of-declaration] OrderedSet.Set is a type, which no `use` names
1 | use OrderedSet.Set
  |     ^^^^^^^^^^^^^^
  | = help: `OrderedSet.Set` names it without a `use`
```

### `duplicate-use`: Two `use`s of one last segment (§4.2, §11.5)

```ernest
// shop/order/line.ern
export fn total() : Int = 1
```

```ernest
// billing/order/line.ern
export fn total() : Int = 2
```

```ernest-rejected
// main.ern
use Shop.Order
use Billing.Order

export fn main() : Unit = Unit
```

```console
$ ern build main.ern
main.ern:3:5: [duplicate-use] the `use`s of Shop.Order and Billing.Order both give the name Order
1 | // main.ern
2 | use Shop.Order
  |     ---------- first written here
3 | use Billing.Order
  |     ^^^^^^^^^^^^^
  | = help: name them `Shop.Order` and `Billing.Order`
```

## Fields and construction (report §3.5, §5.6)

### `empty-parentheses`: Empty parentheses after a nullary constructor (§5.6)

```ernest-rejected
fn f() : Option(Int) = None()
```

```console
$ ern build example.ern
example.ern:1:24: [empty-parentheses] empty parentheses after None
1 | fn f() : Option(Int) = None()
  |                        ^^^^^^
  | = help: a constructor without fields is written without parentheses, `None`
```

### `unknown-field`: A field of a type that has none (§3.5)

```ernest-rejected
fn f(n : Int) : Int = n.size
```

```console
$ ern build example.ern
example.ern:1:25: [unknown-field] Int has no field size
1 | fn f(n : Int) : Int = n.size
  |                         ^^^^
```

### `unknown-field`: A field of a tuple (§3.5)

```ernest-rejected
fn f(t : #(Int, Int)) : Int = t.size
```

```console
$ ern build example.ern
example.ern:1:33: [unknown-field] #(Int, Int) has no field size
1 | fn f(t : #(Int, Int)) : Int = t.size
  |                                 ^^^^
```

### `unknown-field`: A field the type lacks (§3.5)

```ernest-rejected
type Point = Point(x : Int)

fn f(p : Point) : Int = p.y
```

```console
$ ern build example.ern
example.ern:3:27: [unknown-field] Point has no field y
2 |
3 | fn f(p : Point) : Int = p.y
  |                           ^
```

### `partial-field`: A field one constructor lacks (§3.5)

```ernest-rejected
type Shape = Circle(r : Int) | Dot

fn f(s : Shape) : Int = s.r
```

```console
$ ern build example.ern
example.ern:3:27: [partial-field] not every constructor of Shape has the field r: Dot has none
2 |
3 | fn f(s : Shape) : Int = s.r
  |                           ^
```

### `inconsistent-field-type`: A field of two types (§3.5)

```ernest-rejected
type Shape = Circle(r : Int) | Square(r : Float)

fn f(s : Shape) : Int = s.r
```

```console
$ ern build example.ern
example.ern:3:27: [inconsistent-field-type] Shape has no field r of one type: r is Int in Circle and Float in Square
2 |
3 | fn f(s : Shape) : Int = s.r
  |                           ^
```

### `abstract-fields`: A field of another module's abstract type (§4.4)

```ernest-rejected
fn f(s : Random.Seed) : Int = s.value
```

```console
$ ern build example.ern
example.ern:1:33: [abstract-fields] Random.Seed is abstract, and its fields are its module's alone
1 | fn f(s : Random.Seed) : Int = s.value
  |                                 ^^^^^
```

### `private-name`: A field of a type another module keeps private (§3.5, §11.5)

```ernest
// plain.ern
type Msg = Add(amount : Int)

export fn arm() : Unit receiving Msg =
    send(self(), Add(amount = 1))
```

```console
$ ern build plain.ern
$ ern shell plain.erc
Ernest 0.17.0, session 1. :help for help.
> let message = { Plain.arm(); receive { message -> message } }
message : Plain.Msg
> message.amount
input 2:1:9: [private-name] Plain.Msg is a type Plain keeps private, and its fields are its module's alone
1 | message.amount
  |         ^^^^^^
  | = help: `export type Msg` in Plain exports it
```

### `undetermined-type`: A field of a value whose type is not determined (§4.8)

```ernest-rejected
fn f(p) = p.x
```

```console
$ ern build example.ern
example.ern:1:13: [undetermined-type] the type whose field x is read is not determined
1 | fn f(p) = p.x
  |             ^
  | = help: annotate the parameter, `p : ...`
```

### `undetermined-type`: A field of a message whose type is not determined (§4.8, §6.3)

```ernest-rejected
fn take() =
    receive {
        message -> message.x
    }
```

```console
$ ern build example.ern
example.ern:3:28: [undetermined-type] the type whose field x is read is not determined in take
1 | fn take() =
2 |     receive {
  |     --------- this `receive` takes the message
3 |         message -> message.x
  |                            ^
  | = help: give take its mailbox type, `receiving ...`, or match the message with a constructor's pattern
```

### `field-of-type-variable`: A field of a value of a type variable of the signature (§4.9, §11.5)

```ernest-rejected
fn smaller(x : a, y : a) : a needs a.compare =
    if x.compare(y) == Less then x else y
```

```console
$ ern build example.ern
example.ern:2:10: [field-of-type-variable] a value of a, a type variable of smaller's signature, has no field compare
1 | fn smaller(x : a, y : a) : a needs a.compare =
2 |     if x.compare(y) == Less then x else y
  |          ^^^^^^^
  | = help: under `needs a.compare`, write `compare(..., ...)`
```

### `type-mismatch`: A field read at another type than its own (§3.5)

```ernest-rejected
type Point = Point(x : Int)

fn f(p) : String = {
    let s : String = p.x;
    let q : Point = p;
    s
}
```

```console
$ ern build example.ern
example.ern:4:24: [type-mismatch] the field x: expected String, found Int
3 | fn f(p) : String = {
4 |     let s : String = p.x;
  |             ------ declared String here
  |                        ^
5 |     let q : Point = p;
  |                     - this fixes the value whose x is read as Point
```

### `no-fields`: Fields given to a constructor that has none (§5.6)

```ernest-rejected
fn f() : Unit = Unit(1)
```

```console
$ ern build example.ern
example.ern:1:17: [no-fields] Unit takes no fields
1 | fn f() : Unit = Unit(1)
  |                 ^^^^^^^
```

### `one-positional-field`: Named fields given to a positional constructor (§5.6)

```ernest-rejected
fn f() : Option(Int) = Some(value = 1)
```

```console
$ ern build example.ern
example.ern:1:24: [one-positional-field] Some has one positional field, not named fields
1 | fn f() : Option(Int) = Some(value = 1)
  |                        ^^^^^^^^^^^^^^^
```

### `one-positional-field`: A pun given to a positional constructor (§5.6)

```ernest-rejected
fn f(x : Int) : Option(Int) = Some(=x)
```

```console
$ ern build example.ern
example.ern:1:31: [one-positional-field] Some has one positional field
1 | fn f(x : Int) : Option(Int) = Some(=x)
  |                               ^^^^^^^^
  | = help: write `Some(x)`
```

### `named-fields`: A positional field given to a constructor of named fields (§5.6)

```ernest-rejected
type Point = Point(x : Int)

fn f() : Point = Point(1)
```

```console
$ ern build example.ern
example.ern:3:18: [named-fields] Point has named fields
2 |
3 | fn f() : Point = Point(1)
  |                  ^^^^^^^^
  | = help: write `Point(x = ...)`
```

### `duplicate-field`: A field given twice (§5.6)

```ernest-rejected
type Point = Point(x : Int)

fn f() : Point = Point(x = 1, x = 2)
```

```console
$ ern build example.ern
example.ern:3:31: [duplicate-field] field x is given twice
2 |
3 | fn f() : Point = Point(x = 1, x = 2)
  |                        ----- first given here
  |                               ^^^^^
```

### `unknown-field`: A field the constructor lacks (§5.6)

```ernest-rejected
type Point = Point(x : Int)

fn f() : Point = Point(x = 1, y = 2)
```

```console
$ ern build example.ern
example.ern:3:31: [unknown-field] Point has no field y
2 |
3 | fn f() : Point = Point(x = 1, y = 2)
  |                               ^^^^^
```

### `missing-field`: A field left out (§5.6)

```ernest-rejected
type Point = Point(x : Int, y : Int)

fn f() : Point = Point(x = 1)
```

```console
$ ern build example.ern
example.ern:3:18: [missing-field] missing field y
2 |
3 | fn f() : Point = Point(x = 1)
  |                  ^^^^^^^^^^^^
```

### `type-mismatch`: A field of the wrong type (§5.6)

```ernest-rejected
type Point = Point(x : Int)

fn f() : Point = Point(x = "one")
```

```console
$ ern build example.ern
example.ern:3:28: [type-mismatch] the field x: expected Int, found String
2 |
3 | fn f() : Point = Point(x = "one")
  |                  ----- Point declares x : Int
  |                            ^^^^^
```

### `piped-construction`: A construction after `|>` (§5.6, §5.7)

```ernest-rejected
type P = P(x : Int)
fn f(n : Int) : P = n |> P(x = 1)
```

```console
$ ern build example.ern
example.ern:2:26: [piped-construction] a construction is a value, not a call, and `|>` does not fill it
1 | type P = P(x : Int)
2 | fn f(n : Int) : P = n |> P(x = 1)
  |                          ^^^^^^^^
  | = help: put the piped value in the construction itself
```

### `type-mismatch`: `..` from a value of another type (§5.6)

```ernest-rejected
type Point = Point(x : Int, y : Int)

fn f() : Point = Point(..5, x = 1)
```

```console
$ ern build example.ern
example.ern:3:26: [type-mismatch] the base of `..` must have the constructor's type: expected Point, found Int
2 |
3 | fn f() : Point = Point(..5, x = 1)
  |                  ----- a constructor of Point
  |                          ^
```

### `several-constructors`: `..` on a type of two constructors (§5.6)

```ernest-rejected
type Shape = Circle(r : Int, x : Int) | Dot

fn f(s : Shape) : Shape = Circle(..s, r = 1)
```

```console
$ ern build example.ern
example.ern:3:27: [several-constructors] `..` is allowed only on a type with one constructor, and Shape has 2
2 |
3 | fn f(s : Shape) : Shape = Circle(..s, r = 1)
  |                           ^^^^^^^^^^^^^^^^^^
  | = help: give every field of Circle
```

### `fill-lacks-field`: A fill that lacks a field (§5.6)

```ernest-rejected
type Ops(s, a) = Ops(fromList : (List(a)) -> s, min : (s) -> Option(a))

let hashed : Ops(Set(Int), Int) = Ops(..Set)
```

```console
$ ern build example.ern
example.ern:3:41: [fill-lacks-field] `Ops(..Set)` lacks min: Set has no min
2 |
3 | let hashed : Ops(Set(Int), Int) = Ops(..Set)
  |                                         ^^^
```

### `fill-lacks-field`: A fill of a field that names a member (§5.6, §4.5)

```ernest-rejected
type Ops(a) = Ops(compare : (a, a) -> Ordering, toString : (a) -> String)

let ops : Ops(Int) = Ops(..Int)
```

```console
$ ern build example.ern
example.ern:3:28: [fill-lacks-field] `Ops(..Int)` lacks compare: Int.compare is a member, which a fill does not take
2 |
3 | let ops : Ops(Int) = Ops(..Int)
  |                            ^^^
  | = help: add `=compare` beside `..Int`
```

### `prelude-namespace`: A fill from `Prelude.` (§5.6, §4.2)

```ernest-rejected
type Ops(s, a) = Ops(fromList : (List(a)) -> s, toList : (s) -> List(a))

let hashed : Ops(Set(Int), Int) = Ops(..Prelude.Set)
```

```console
$ ern build example.ern
example.ern:3:41: [prelude-namespace] `Prelude.Set` names no namespace: `Prelude.` reaches one of the prelude's names
2 |
3 | let hashed : Ops(Set(Int), Int) = Ops(..Prelude.Set)
  |                                         ^^^^^^^^^^^
  | = help: write the namespace after `..` as it is, `..Set`
```

### `type-mismatch`: A filled field of another type (§5.6)

```ernest-rejected
type Ops(s) = Ops(size : (s) -> Bool)

let hashed : Ops(Set(Int)) = Ops(..Set)
```

```console
$ ern build example.ern
example.ern:3:36: [type-mismatch] `Ops(..Set)` fills size with Set.size: expected (Set(Int)) -> Bool, found (Set(a=)) -> Int
2 |
3 | let hashed : Ops(Set(Int)) = Ops(..Set)
  |                              --- Ops declares size : (s) -> Bool
  |                                    ^^^
  | = help: the types differ at Bool and Int
```

### `unnameable-requirement`: A fill whose record type leaves a requirement's variable undetermined (§5.6, §4.9)

```ernest-rejected
type Ops(s, a) = Ops(fromList : (List(a)) -> s)

fn f() : Int = {
    let ops = Ops(..OrderedSet);
    1
}
```

```console
$ ern build example.ern
example.ern:4:21: [unnameable-requirement] OrderedSet.fromList needs a.compare, and the record's type leaves the variable a undetermined
3 | fn f() : Int = {
4 |     let ops = Ops(..OrderedSet);
  |                     ^^^^^^^^^^
  | = help: annotate the binding, `let ops : ... = ...`
```

### `undeclared-requirement`: A fill that needs a requirement the declaration does not declare (§5.6, §4.9)

```ernest-rejected
type Ops(s, a) = Ops(fromList : (List(a)) -> s)

fn ordered() : Ops(OrderedSet.Set(a), a) =
    Ops(..OrderedSet)
```

```console
$ ern build example.ern
example.ern:4:11: [undeclared-requirement] OrderedSet.fromList needs a.compare, which ordered does not declare
3 | fn ordered() : Ops(OrderedSet.Set(a), a) =
4 |     Ops(..OrderedSet)
  |           ^^^^^^^^^^
  | = help: add `needs a.compare` to ordered's signature
```

### `misplaced-path`: A path where a construction gives a field (§5.6)

```ernest-rejected
type Stats = Stats(indexed : Int, hits : Int)

type Pool = Pool(name : String, stats : Stats)

fn fresh() : Pool =
    Pool(name = "p", stats.indexed = 1)
```

```console
$ ern build example.ern
example.ern:6:27: [misplaced-path] a path stands in a record update only
5 | fn fresh() : Pool =
6 |     Pool(name = "p", stats.indexed = 1)
  |                           ^
  | = help: write the field's value as a construction, or update a value with `..`
```

### `misplaced-path`: A path in a pattern (§5.6)

```ernest-rejected
type Stats = Stats(indexed : Int, hits : Int)

type Pool = Pool(name : String, stats : Stats)

fn indexed(p : Pool) : Int =
    match p {
        Pool(stats.indexed = n) -> n
    }
```

```console
$ ern build example.ern
example.ern:7:19: [misplaced-path] a path stands in a record update only, not in a pattern
6 |     match p {
7 |         Pool(stats.indexed = n) -> n
  |                   ^
  | = help: match the field with a constructor pattern of its own
```

### `misplaced-path`: A path in a fill (§5.6)

```ernest-rejected
type Ops(s) = Ops(size : (s) -> Int)

let hashed : Ops(Set(Int)) = Ops(..Set, size.x = 1)
```

```console
$ ern build example.ern
example.ern:3:41: [misplaced-path] `size.x` is a path, which updates a value, and `..Set` names a namespace
2 |
3 | let hashed : Ops(Set(Int)) = Ops(..Set, size.x = 1)
  |                                         ^^^^^^^^^^
```

### `several-constructors`: A path through a type with several constructors (§5.6)

```ernest-rejected
type Shape = Dot | Circle(at : Int)

type Holder = Holder(shape : Shape, size : Int)

fn moved(h : Holder) : Holder =
    Holder(..h, shape.at = 1)
```

```console
$ ern build example.ern
example.ern:6:17: [several-constructors] `shape.at` reaches Shape, which has 2 constructors, and a path goes through a type with one
5 | fn moved(h : Holder) : Holder =
6 |     Holder(..h, shape.at = 1)
  |                 ^^^^^^^^^^^^
```

### `fieldless-path`: A path through a type without fields (§5.6)

```ernest-rejected
type Holder = Holder(size : Int)

fn grown(h : Holder) : Holder =
    Holder(..h, size.x = 1)
```

```console
$ ern build example.ern
example.ern:4:17: [fieldless-path] `size.x` reaches Int, which has no fields
3 | fn grown(h : Holder) : Holder =
4 |     Holder(..h, size.x = 1)
  |                 ^^^^^^^^^^
```

### `abstract-fields`: A path through another module's abstract type (§5.6, §4.4)

```ernest-rejected
type Holder = Holder(seed : Random.Seed)

fn reseeded(h : Holder) : Holder =
    Holder(..h, seed.value = 1)
```

```console
$ ern build example.ern
example.ern:4:17: [abstract-fields] Random.Seed is abstract, and its fields are its module's alone
3 | fn reseeded(h : Holder) : Holder =
4 |     Holder(..h, seed.value = 1)
  |                 ^^^^^^^^^^^^^^
```

### `private-name`: A path through a type another module keeps private (§5.6, §11.5)

```ernest
// plain.ern
type Msg = Add(amount : Int)

export fn arm() : Unit receiving Msg =
    send(self(), Add(amount = 1))
```

```console
$ ern build plain.ern
$ ern shell plain.erc
Ernest 0.17.0, session 1. :help for help.
> let message = { Plain.arm(); receive { message -> message } }
message : Plain.Msg
> type Box(a) = Box(inner : a)
type Box
> Box(..Box(inner = message), inner.amount = 2)
input 3:1:29: [private-name] Plain.Msg is a type Plain keeps private, and its fields are its module's alone
1 | Box(..Box(inner = message), inner.amount = 2)
  |                             ^^^^^^^^^^^^^^^^
  | = help: `export type Msg` in Plain exports it
```

### `overlapping-paths`: A path that updates what a field updates (§5.6)

```ernest-rejected
type Stats = Stats(indexed : Int, hits : Int)

type Pool = Pool(name : String, stats : Stats)

fn reset(p : Pool) : Pool =
    Pool(..p, stats = Stats(indexed = 0, hits = 0), stats.hits = 2)
```

```console
$ ern build example.ern
example.ern:6:53: [overlapping-paths] `stats.hits` and `stats` update one field
5 | fn reset(p : Pool) : Pool =
6 |     Pool(..p, stats = Stats(indexed = 0, hits = 0), stats.hits = 2)
  |               ------------------------------------ given here
  |                                                     ^^^^^^^^^^^^^^
  | = help: give the field once, or paths into it that do not overlap
```

### `duplicate-field`: A path given twice (§5.6)

```ernest-rejected
type Stats = Stats(indexed : Int, hits : Int)

type Pool = Pool(name : String, stats : Stats)

fn hit(p : Pool) : Pool =
    Pool(..p, stats.hits = 2, stats.hits = 3)
```

```console
$ ern build example.ern
example.ern:6:31: [duplicate-field] field stats.hits is given twice
5 | fn hit(p : Pool) : Pool =
6 |     Pool(..p, stats.hits = 2, stats.hits = 3)
  |               -------------- first given here
  |                               ^^^^^^^^^^^^^^
```

### `undetermined-type`: A path through a field whose type is not determined (§5.6)

```ernest-rejected
type Box(a) = Box(inner : a)

fn f(b) =
    Box(..b, inner.x = 1)
```

```console
$ ern build example.ern
example.ern:4:14: [undetermined-type] the type of inner under `inner.x` is not determined
3 | fn f(b) =
4 |     Box(..b, inner.x = 1)
  |              ^^^^^^^^^^^
  | = help: annotate the parameter, `b : ...`
```

### `empty-update`: A record update that gives no field (§5.6)

```ernest-rejected
type Point = Point(x : Int, y : Int)

fn same(p : Point) : Point =
    Point(..p)
```

```console
$ ern build example.ern
example.ern:4:5: [empty-update] a record update gives at least one field after its `..`
3 | fn same(p : Point) : Point =
4 |     Point(..p)
  |     ^^^^^^^^^^
  | = help: give the fields that change; with none, the value after `..` is the record
```

## Operators (report §4.8)

### `undetermined-type`: An operator on operands whose type is not determined (§4.8)

```ernest-rejected
fn f(a, b) = a + b
```

```console
$ ern build example.ern
example.ern:1:14: [undetermined-type] the operand type of `+` is not determined
1 | fn f(a, b) = a + b
  |              ^^^^^
  | = help: annotate the parameter, `a : ...`
```

### `undetermined-type`: An operator on a name a parameter's pattern binds (§4.8)

```ernest-rejected
fn add(#(a, b)) = a + b
```

```console
$ ern build example.ern
example.ern:1:19: [undetermined-type] the operand type of `+` is not determined
1 | fn add(#(a, b)) = a + b
  |                   ^^^^^
  | = help: annotate the parameter, `#(a, b) : ...`
```

### `type-mismatch`: An operator whose result is used at another type (§4.8)

```ernest-rejected
fn f(a, b) : Int = {
    let s : String = a + b;
    let n : Int = a;
    n
}
```

```console
$ ern build example.ern
example.ern:2:22: [type-mismatch] the result of `+`: expected String, found Int
1 | fn f(a, b) : Int = {
2 |     let s : String = a + b;
  |             ------ declared String here
  |                      ^^^^^
3 |     let n : Int = a;
  |                   - this fixes `+`'s operands as Int
```

### `undefined-operator`: An operator the type does not define (§4.8)

```ernest-rejected
fn f(a : Bool, b : Bool) : Bool = a + b
```

```console
$ ern build example.ern
example.ern:1:35: [undefined-operator] `+` is not defined on Bool
1 | fn f(a : Bool, b : Bool) : Bool = a + b
  |                                   ^^^^^
```

### `undefined-operator`: A negation the type does not define (§5.1)

```ernest-rejected
type Distance = Distance(Int)
fn f(d : Distance) : Distance = -d
```

```console
$ ern build example.ern
example.ern:2:33: [undefined-operator] negation is not defined on Distance
1 | type Distance = Distance(Int)
2 | fn f(d : Distance) : Distance = -d
  |                                 ^^
  | = help: `fn Distance.negate` declares it
```

### `hole-type`: A hole of a type it does not take (§2.5)

```ernest-rejected
fn report(items : List(Int)) : String = "items \{items}"
```

```console
$ ern build example.ern
example.ern:1:50: [hole-type] `\{items}` needs a String, a Char, an Int, a Float, a Bool or a Path, and items is a List(Int)
1 | fn report(items : List(Int)) : String = "items \{items}"
  |                                                  ^^^^^
  | = help: write its text first, `let text = Io.show(items)`
```

### `undetermined-type`: A hole whose type is not determined (§2.5, §4.8)

```ernest-rejected
fn greet(name) = "hello \{name}"
```

```console
$ ern build example.ern
example.ern:1:27: [undetermined-type] the type of `\{name}` is not determined
1 | fn greet(name) = "hello \{name}"
  |                           ^^^^
  | = help: annotate the parameter, `name : ...`
```

### `missing-member`: An ordering operator on a type of the program's without compare (§3.10, §4.8)

```ernest-rejected
type Score = Score(Int)

fn lower() : Bool =
    Score(1) < Score(2)
```

```console
$ ern build example.ern
example.ern:4:5: [missing-member] `<` needs Score.compare, and Score has no compare
3 | fn lower() : Bool =
4 |     Score(1) < Score(2)
  |     ^^^^^^^^^^^^^^^^^^^
  | = help: give Score a compare, `derives compare` on its declaration or `fn Score.compare`
```

### `missing-member`: An ordering operator on a type of the prelude's without compare (§3.10, §4.8)

```ernest-rejected
fn less(a : Set(Int), b : Set(Int)) : Bool =
    a < b
```

```console
$ ern build example.ern
example.ern:2:5: [missing-member] `<` needs Set(Int).compare, and Set(Int) has no compare
1 | fn less(a : Set(Int), b : Set(Int)) : Bool =
2 |     a < b
  |     ^^^^^
  | = help: hold it in a type of your own that declares `compare`
```

### `missing-member`: An ordering operator on a type with no constructor (§3.10, §3.5)

```ernest-rejected
type Quiet

fn less(a : Quiet, b : Quiet) : Bool =
    a < b
```

```console
$ ern build example.ern
example.ern:4:5: [missing-member] `<` needs Quiet.compare, and Quiet has no compare
3 | fn less(a : Quiet, b : Quiet) : Bool =
4 |     a < b
  |     ^^^^^
  | = help: give Quiet a compare, `fn Quiet.compare`
```

### `type-mismatch`: Operands of two types (§4.8)

```ernest-rejected
fn f() : Int = 1 + "two"
```

```console
$ ern build example.ern
example.ern:1:20: [type-mismatch] both operands of `+` must have the same type: expected Int, found String
1 | fn f() : Int = 1 + "two"
  |                - the left operand has type Int
  |                    ^^^^^
```

### `type-mismatch`: An operator member used at a type it was not declared for (§4.8)

```ernest-rejected
type Vec(a) = Vec(List(a))

fn Vec.+(a : Vec(Int), b : Vec(Int)) : Vec(Int) = a

fn f(v : Vec(String)) : Vec(String) = v + v
```

```console
$ ern build example.ern
example.ern:5:39: [type-mismatch] Vec.+ does not fit two operands of Vec(String): expected (Vec(String), Vec(String)) -> a, found (Vec(Int), Vec(Int)) -> Vec(Int)
2 |
3 | fn Vec.+(a : Vec(Int), b : Vec(Int)) : Vec(Int) = a
  | ----------------------------------------------- Vec.+ : (Vec(Int), Vec(Int)) -> Vec(Int)
...
5 | fn f(v : Vec(String)) : Vec(String) = v + v
  |                                       ^^^^^
  | = help: the types differ at String and Int
```

### `member-signature`: A `compare` that returns no Ordering (§4.8)

```ernest-rejected
type Money = Money(Int)

fn Money.compare(a : Money, b : Money) : Int = if a < b then 1 else 2
```

```console
$ ern build example.ern
example.ern:3:42: [member-signature] Money.compare must have the type (Money, Money) -> Ordering, not (Money, Money) -> Int
2 |
3 | fn Money.compare(a : Money, b : Money) : Int = if a < b then 1 else 2
  |                                          ^^^
  | = help: compare takes two values of its type, returns an Ordering, and receives nothing
```

### `type-mismatch`: `&&` on a value that is no Bool (§4.8)

```ernest-rejected
fn f(b : Bool) : Bool = 1 && b
```

```console
$ ern build example.ern
example.ern:1:25: [type-mismatch] the left operand of `&&`: expected Bool, found Int
1 | fn f(b : Bool) : Bool = 1 && b
  |                         ^
```

### `type-mismatch`: `||` on a value that is no Bool (§4.8)

```ernest-rejected
fn f(b : Bool) : Bool = b || 1
```

```console
$ ern build example.ern
example.ern:1:30: [type-mismatch] the right operand of `||`: expected Bool, found Int
1 | fn f(b : Bool) : Bool = b || 1
  |                              ^
```

### `type-mismatch`: `!` on a value that is no Bool (§4.8)

```ernest-rejected
fn f() : Bool = !1
```

```console
$ ern build example.ern
example.ern:1:18: [type-mismatch] the operand of `!`: expected Bool, found Int
1 | fn f() : Bool = !1
  |                  ^
```

### `type-mismatch`: `::` onto a list of another type (§3.3)

```ernest-rejected
fn f() : List(Int) = 1 :: ["two"]
```

```console
$ ern build example.ern
example.ern:1:27: [type-mismatch] the right operand of `::` must be a list of the left operand's type: expected List(Int), found List(String)
1 | fn f() : List(Int) = 1 :: ["two"]
  |                      - the left operand has type Int
  |                           ^^^^^^^
  | = help: the types differ at Int and String
```

### `no-equality`: `==` on functions (§3.10)

```ernest-rejected
fn f(g : () -> Int) : Bool = g == g
```

```console
$ ern build example.ern
example.ern:1:30: [no-equality] `==` is not defined on () -> Int, a function type
1 | fn f(g : () -> Int) : Bool = g == g
  |                              ^^^^^^
```

### `no-equality`: `==` reached through a function's type variable (§3.10)

```ernest-rejected
fn same(a, b) = a == b

fn f() : Bool = same(fn() = 1, fn() = 1)
```

```console
$ ern build example.ern
example.ern:3:22: [no-equality] () -> Int, a function type, does not support equality, which same requires of its first argument
2 |
3 | fn f() : Bool = same(fn() = 1, fn() = 1)
  |                 ---- same : (a=, a=) -> Bool
  |                      ^^^^^^^^
```

### `no-equality`: `==` reached through a function a call answers (§3.10, §11.5)

```ernest-rejected
fn equalizer() = fn(x, y) = x == y

fn f() : Bool = equalizer()(fn() = 1, fn() = 1)
```

```console
$ ern build example.ern
example.ern:3:17: [no-equality] () -> Int, a function type, does not support equality, which equalizer requires: equalizer : () -> (a=, a=) -> Bool
2 |
3 | fn f() : Bool = equalizer()(fn() = 1, fn() = 1)
  |                 ^^^^^^^^^
```

### `no-equality`: `==` reached through a later use of a function (§3.10, §11.5)

```ernest-rejected
fn same(a, b) = a == b

fn f() : Bool = {
    let eq = same;
    eq(fn() = 1, fn() = 1)
}
```

```console
$ ern build example.ern
example.ern:4:14: [no-equality] () -> Int, a function type, does not support equality, which same requires: same : (a=, a=) -> Bool
3 | fn f() : Bool = {
4 |     let eq = same;
  |              ^^^^
5 |     eq(fn() = 1, fn() = 1)
  |     ---------------------- this use takes eq at (() -> Int receiving e, () -> Int receiving e) -> Bool
```

### `no-equality`: `==` on another module's abstract type (§3.10, §4.4, §11.2)

```console
$ ern shell
Ernest 0.17.0, session 1. :help for help.
> export abstract type Box = Box(Int)
abstract type Box
> fn same(a : Box, b : Box) : Bool = a == b
input 2:1:36: [no-equality] `==` is not defined on Box, an abstract type that derives no equality
1 | fn same(a : Box, b : Box) : Bool = a == b
  |                                    ^^^^^^
  | = help: declare Box again with `derives equality`
```

### `no-equality`: `==` on a library's abstract type that derives no equality (§3.10, §4.4, §11.5)

```ernest-rejected
fn same(a : Tcp.SocketMsg, b : Tcp.SocketMsg) : Bool = a == b
```

```console
$ ern build example.ern
example.ern:1:56: [no-equality] `==` is not defined on Tcp.SocketMsg, an abstract type that derives no equality
1 | fn same(a : Tcp.SocketMsg, b : Tcp.SocketMsg) : Bool = a == b
  |                                                        ^^^^^^
```

### `no-equality`: `==` on a type that holds another module's abstract type (§3.10)

```ernest-rejected
type Holder = Holder(Tcp.SocketMsg)

fn same(a : Holder, b : Holder) : Bool = a == b
```

```console
$ ern build example.ern
example.ern:3:42: [no-equality] `==` is not defined on Holder, which contains Tcp.SocketMsg, an abstract type that derives no equality
2 |
3 | fn same(a : Holder, b : Holder) : Bool = a == b
  |                                          ^^^^^^
```

### `no-equality`: Equality reached at another module's abstract type (§3.10)

```ernest-rejected
fn held(message : Tcp.SocketMsg) : Bool = List.contains([message], message)
```

```console
$ ern build example.ern
example.ern:1:57: [no-equality] Tcp.SocketMsg, an abstract type that derives no equality, does not support equality, which List.contains requires of its first argument
1 | fn held(message : Tcp.SocketMsg) : Bool = List.contains([message], message)
  |                                           ------------- List.contains : (List(a=), a=) -> Bool
  |                                                         ^^^^^^^^^
```

### `no-equality`: `==` on another module's abstract type whose fields have no equality (§3.10, §11.5)

```ernest
// key.ern
export abstract type Key = Key(String)

export fn Key.compare(Key(a) : Key, Key(b) : Key) : Ordering =
    compare(String.toLower(a), String.toLower(b))
```

```ernest
// entry.ern
export abstract type Entry = Entry(key : Key.Key, count : Int) derives compare
```

```console
$ ern build .
$ ern shell entry.erc
Ernest 0.17.0, session 1. :help for help.
> fn same(a : Entry.Entry, b : Entry.Entry) : Bool = a == b
input 1:1:52: [no-equality] `==` is not defined on Entry.Entry, an abstract type whose fields have no equality
1 | fn same(a : Entry.Entry, b : Entry.Entry) : Bool = a == b
  |                                                    ^^^^^^
```

## Requirements and derived members (report §4.9, §3.5)

### `undeclared-requirement`: A call that needs a member the function does not declare (§4.9)

```ernest-rejected
fn unique(list : List(a)) : List(a) =
    OrderedSet.toList(OrderedSet.fromList(list))
```

```console
$ ern build example.ern
example.ern:2:23: [undeclared-requirement] OrderedSet.fromList needs a.compare, which unique does not declare
1 | fn unique(list : List(a)) : List(a) =
2 |     OrderedSet.toList(OrderedSet.fromList(list))
  |                       ^^^^^^^^^^^^^^^^^^^
  | = help: add `needs a.compare` to unique's signature
```

### `undeclared-requirement`: An operator on a type variable no requirement names (§4.8, §4.9)

```ernest-rejected
fn smaller(x : a, y : a) : a =
    if x < y then x else y
```

```console
$ ern build example.ern
example.ern:2:8: [undeclared-requirement] `<` needs a.compare, which smaller does not declare
1 | fn smaller(x : a, y : a) : a =
2 |     if x < y then x else y
  |        ^^^^^
  | = help: add `needs a.compare` to smaller's signature
```

### `hole-type`: A hole of a type variable of the signature (§2.5, §4.8, §4.9)

```ernest-rejected
fn labeled(value : a) : String needs a.show = "value \{value}"
```

```console
$ ern build example.ern
example.ern:1:56: [hole-type] `\{value}` needs a String, a Char, an Int, a Float, a Bool or a Path, and value is a value of a, a type variable of labeled's signature
1 | fn labeled(value : a) : String needs a.show = "value \{value}"
  |                                                        ^^^^^
  | = help: under `needs a.show`, write its text first, `let text = Io.show(value)`
```

### `unnameable-requirement`: An operator on a type no operand fixes (§3.10, §4.9)

```ernest-rejected
fn later() : Bool = Right(2) < Right(1)
```

```console
$ ern build example.ern
example.ern:1:21: [unnameable-requirement] `<` needs a.compare, at the a of Either(a, Int), a type variable no requirement can name
1 | fn later() : Bool = Right(2) < Right(1)
  |                     ^^^^^^^^^^^^^^^^^^^
  | = help: annotate the value where it is bound, `let value : Either(..., Int) = ...`
```

### `unnameable-requirement`: A requirement in a `let`-bound lambda (§4.9, §4.6)

```ernest-rejected
fn distinct(list : List(Int)) : Int = {
    let build = fn(xs) = OrderedSet.fromList(xs);
    OrderedSet.size(build(list))
}
```

```console
$ ern build example.ern
example.ern:2:26: [unnameable-requirement] OrderedSet.fromList needs a.compare, at the a of List(a), a type variable no requirement can name
1 | fn distinct(list : List(Int)) : Int = {
2 |     let build = fn(xs) = OrderedSet.fromList(xs);
  |                          ^^^^^^^^^^^^^^^^^^^
  | = help: annotate the parameter, `xs : List(...)`
```

### `named-member`: A requirement's member named in a body (§4.9, §4.5)

```ernest-rejected
fn smaller(x : a, y : a) : a needs a.compare =
    if a.compare(x, y) == Less then x else y
```

```console
$ ern build example.ern
example.ern:2:8: [named-member] `a.compare` names a member, which an expression reaches through `compare`
1 | fn smaller(x : a, y : a) : a needs a.compare =
2 |     if a.compare(x, y) == Less then x else y
  |        ^^^^^^^^^
  | = help: write `compare(x, y)`
```

### `requirement-in-let`: A top-level `let` that would need a requirement (§4.9)

```ernest-rejected
let build = OrderedSet.fromList
```

```console
$ ern build example.ern
example.ern:1:13: [requirement-in-let] OrderedSet.fromList needs a.compare, which a top-level `let` cannot declare
1 | let build = OrderedSet.fromList
  |             ^^^^^^^^^^^^^^^^^^^
  | = help: declare a `fn` with `needs a.compare`
```

### `missing-member`: A known type without the member (§4.9)

```ernest-rejected
fn f(counts : Map(Int, Int)) : Int =
    OrderedSet.size(OrderedSet.fromList([counts]))
```

```console
$ ern build example.ern
example.ern:2:21: [missing-member] OrderedSet.fromList needs Map(Int, Int).compare, and Map(Int, Int) has no compare
1 | fn f(counts : Map(Int, Int)) : Int =
2 |     OrderedSet.size(OrderedSet.fromList([counts]))
  |                     ^^^^^^^^^^^^^^^^^^^
  | = help: hold it in a type of your own that declares `compare`
```

### `missing-member`: `compare` on a foreign type without one (§3.10, §4.9)

```ernest-rejected
foreign type Handle

foreign fn make() : Handle =
    "erlang:make_ref/0"

fn order() : Ordering =
    compare(make(), make())
```

```console
$ ern build example.ern
example.ern:7:5: [missing-member] compare needs Handle.compare, and Handle has no compare
6 | fn order() : Ordering =
7 |     compare(make(), make())
  |     ^^^^^^^
  | = help: give Handle a compare, `fn Handle.compare`
```

### `missing-member`: A function type without the member (§4.9)

```ernest-rejected
fn sorted() : List((Int) -> Int) =
    List.sort([fn(x : Int) = x])
```

```console
$ ern build example.ern
example.ern:2:5: [missing-member] List.sort needs the compare of (Int) -> Int, and (Int) -> Int has no compare
1 | fn sorted() : List((Int) -> Int) =
2 |     List.sort([fn(x : Int) = x])
  |     ^^^^^^^^^
```

### `member-misfit`: A member of another result type (§4.9)

```ernest-rejected
type Vec = Vec(Float)

fn Vec.+(Vec(a) : Vec, Vec(b) : Vec) : Float =
    a + b

fn total(list : List(a), zero : a) : a needs a.+ =
    List.foldLeft(list, zero, fn(sum, x) = sum + x)

fn f() : Vec =
    total([Vec(1.0)], Vec(0.0))
```

```console
$ ern build example.ern
example.ern:10:5: [member-misfit] total needs Vec.+ : (Vec, Vec) -> Vec, and Vec.+ answers Float
 9 | fn f() : Vec =
10 |     total([Vec(1.0)], Vec(0.0))
   |     ^^^^^
   | = help: a requirement names `+` at one type, (a, a) -> a; a function that takes the operation as a parameter takes this one
```

### `member-misfit`: A requirement at a type the member's own does not fit (§4.9)

```ernest-rejected
type Vec(a) = Vec(x : a, y : a)

fn Vec.+(left : Vec(Int), right : Vec(Int)) : Vec(Int) =
    Vec(x = left.x + right.x, y = left.y + right.y)

fn total(list : List(a), zero : a) : a needs a.+ =
    List.foldLeft(list, zero, fn(sum, x) = sum + x)

fn f() : Vec(Float) =
    total([Vec(x = 1.0, y = 2.0)], Vec(x = 0.0, y = 0.0))
```

```console
$ ern build example.ern
example.ern:10:5: [member-misfit] total needs Vec(Float).+ : (Vec(Float), Vec(Float)) -> Vec(Float), and the member's type is (Vec(Int), Vec(Int)) -> Vec(Int)
 9 | fn f() : Vec(Float) =
10 |     total([Vec(x = 1.0, y = 2.0)], Vec(x = 0.0, y = 0.0))
   |     ^^^^^
```

### `member-misfit`: A derived compare at a field the member's own does not fit (§3.5, §4.9)

```ernest-rejected
type Vec(a) = Vec(List(a))

fn Vec.compare(left : Vec(Int), right : Vec(Int)) : Ordering = Equal

type Pair(a) = Pair(first : Vec(a)) derives compare
```

```console
$ ern build example.ern
example.ern:5:29: [member-misfit] compare needs Vec(a).compare : (Vec(a), Vec(a)) -> Ordering, and the member's type is (Vec(Int), Vec(Int)) -> Ordering
4 |
5 | type Pair(a) = Pair(first : Vec(a)) derives compare
  |                             ^^^^^^
```

### `invalid-member`: A requirement that names no member (§4.9)

```ernest-rejected
fn sum(list : List(a)) : a needs a.zero, a.+ =
    List.foldLeft(list, a.zero, fn(total, x) = total + x)
```

```console
$ ern build example.ern
example.ern:1:34: [invalid-member] `zero` is not what a requirement names: `+`, `-`, `*`, `/`, `%`, `<>`, `compare`, `negate` or `show`
1 | fn sum(list : List(a)) : a needs a.zero, a.+ =
  |                                  ^^^^^^
```

### `unknown-requirement-variable`: A requirement on no type variable of the signature (§4.9)

```ernest-rejected
fn f(x : a) : a needs b.compare =
    x
```

```console
$ ern build example.ern
example.ern:1:23: [unknown-requirement-variable] b is no type variable of the signature
1 | fn f(x : a) : a needs b.compare =
  |                       ^^^^^^^^^
```

### `duplicate-requirement`: A requirement that names a member twice (§4.9)

```ernest-rejected
fn largest(list : List(a)) : Option(a) needs a.compare, a.compare =
    List.last(list)
```

```console
$ ern build example.ern
example.ern:1:57: [duplicate-requirement] the requirement names a.compare twice
1 | fn largest(list : List(a)) : Option(a) needs a.compare, a.compare =
  |                                              --------- first named here
  |                                                         ^^^^^^^^^
```

### `effect-variable-requirement`: A requirement on an effect variable (§4.9)

```ernest-rejected
fn f(x : a) : a receiving e needs e.compare =
    x
```

```console
$ ern build example.ern
example.ern:1:35: [effect-variable-requirement] e is an effect variable, and a requirement names a type variable in a value position
1 | fn f(x : a) : a receiving e needs e.compare =
  |                                   ^^^^^^^^^
```

### `lambda-requirement`: A lambda with a requirement (§4.9)

```ernest-rejected
let f = fn(x : a) : a needs a.compare = x
```

```console
$ ern build example.ern
example.ern:1:23: [lambda-requirement] a lambda declares no requirement
1 | let f = fn(x : a) : a needs a.compare = x
  |                       ^^^^^
  | = help: declare a `fn` with the requirement and pass it
```

### `undeclared-requirement`: `Io.show` at a type variable no requirement names (Appendix E.1, §4.9)

```ernest-rejected
fn shown(x : a) : String =
    Io.show(x)
```

```console
$ ern build example.ern
example.ern:2:5: [undeclared-requirement] Io.show needs a.show, which shown does not declare
1 | fn shown(x : a) : String =
2 |     Io.show(x)
  |     ^^^^^^^
  | = help: add `needs a.show` to shown's signature
```

### `type-not-known-whole`: `Io.show` at a type not known whole (Appendix E.1, §11.5)

```ernest-rejected
fn f() : String =
    Io.show([])
```

```console
$ ern build example.ern
example.ern:2:5: [type-not-known-whole] the type List(a) is not known whole here, and Io.show writes a value by its type
1 | fn f() : String =
2 |     Io.show([])
  |     ^^^^^^^
  | = help: bind the value with an annotation, `let value : List(...) = ...`, and show that; at a type variable of the signature, a requirement `needs a.show` lets it write the value
```

### `unnameable-requirement`: A declaration with a requirement as a value at the prompt (§4.9, §11.2)

```console
$ ern shell
Ernest 0.17.0, session 1. :help for help.
> OrderedSet.fromList
input 1:1:1: [unnameable-requirement] OrderedSet.fromList needs a.compare, at a type variable no requirement can name
1 | OrderedSet.fromList
  | ^^^^^^^^^^^^^^^^^^^
  | = help: apply it at a known type, or declare a `fn` with the requirement
```

### `underivable-member`: A derived compare over a field without one (§3.5)

```ernest-rejected
type Date = Date(year : Int, notes : Set(String)) derives compare
```

```console
$ ern build example.ern
example.ern:1:38: [underivable-member] Date.compare cannot be derived: Set(String) has no compare
1 | type Date = Date(year : Int, notes : Set(String)) derives compare
  |                                      ^^^^^^^^^^^
  | = help: declare `fn Date.compare` yourself, or hold a field whose type has a compare
```

### `derived-and-declared`: A type that derives compare and declares it (§3.5)

```ernest-rejected
type Coin = Coin(Int) derives compare

fn Coin.compare(Coin(a) : Coin, Coin(b) : Coin) : Ordering =
    compare(a, b)
```

```console
$ ern build example.ern
example.ern:1:23: [derived-and-declared] Coin derives compare and declares it too
1 | type Coin = Coin(Int) derives compare
  |                       ^^^^^^^^^^^^^^^
...
3 | fn Coin.compare(Coin(a) : Coin, Coin(b) : Coin) : Ordering =
  | ------------------------------------------------------------ declared here
  | = help: keep the declaration, or `derives compare`
```

### `unknown-derivation`: `derives` of what is neither compare nor equality (§3.5)

```ernest-rejected
type Coin = Coin(Int) derives show
```

```console
$ ern build example.ern
example.ern:1:31: [unknown-derivation] `derives` names compare or equality, not the name `show`
1 | type Coin = Coin(Int) derives show
  |                               ^^^^
```

### `derives-both`: `derives` of two words (§3.5, §4.4)

```ernest-rejected
export abstract type Coin = Coin(Int) derives compare, equality
```

```console
$ ern build example.ern
example.ern:1:54: [derives-both] `derives` names one of compare and equality
1 | export abstract type Coin = Coin(Int) derives compare, equality
  |                                                      ^
  | = help: `derives compare` gives an abstract type its equality too
```

### `derives-without-constructors`: `derives` after a type with no constructor (§3.5)

```ernest-rejected
type Quiet derives compare
```

```console
$ ern build example.ern
example.ern:1:12: [derives-without-constructors] `derives` follows a type's constructors, and Quiet has none
1 | type Quiet derives compare
  |            ^^^^^^^
```

### `non-abstract-equality`: `derives equality` on a type that is not abstract (§4.4)

```ernest-rejected
type Point = Point(x : Int, y : Int) derives equality
```

```console
$ ern build example.ern
example.ern:1:38: [non-abstract-equality] Point derives equality and is not abstract
1 | type Point = Point(x : Int, y : Int) derives equality
  |                                      ^^^^^^^^^^^^^^^^
  | = help: remove `derives equality`; only an abstract type takes it
```

### `underivable-member`: `derives equality` over a field without equality (§4.4)

```ernest-rejected
export abstract type Ticket = Ticket(id : Int, note : () -> Int) derives equality
```

```console
$ ern build example.ern
example.ern:1:55: [underivable-member] Ticket cannot derive equality: () -> Int has no equality
1 | export abstract type Ticket = Ticket(id : Int, note : () -> Int) derives equality
  |                                                       ^^^^^^^^^
  | = help: remove `derives equality`; no other module can compare a Ticket
```

### `underivable-member`: `derives equality` over an abstract type of the module's that derives none (§4.4, §11.5)

```ernest-rejected
export abstract type Tree(a) = Leaf(a) | Node(Forest(a)) derives equality

export abstract type Forest(a) = Forest(List(Tree(a)))
```

```console
$ ern build example.ern
example.ern:1:47: [underivable-member] Tree cannot derive equality: Forest(a) has no equality
1 | export abstract type Tree(a) = Leaf(a) | Node(Forest(a)) derives equality
  |                                               ^^^^^^^^^
  | = help: end Forest's declaration with `derives equality`
```

## Expressions (report §5)

### `argument-count`: A call with the wrong number of arguments (§5.2)

```ernest-rejected
fn g(a : Int) : Int = a

fn f() : Int = g(1, 2)
```

```console
$ ern build example.ern
example.ern:3:16: [argument-count] g takes 1 argument, not 2
2 |
3 | fn f() : Int = g(1, 2)
  |                ^^^^^^^
```

### `argument-count`: A call of a callee that is no name (§5.2, §11.5)

```ernest-rejected
fn f() : Int =
    (fn(x : Int) : Int = x)(1, 2)
```

```console
$ ern build example.ern
example.ern:2:5: [argument-count] the callee takes 1 argument, not 2
1 | fn f() : Int =
2 |     (fn(x : Int) : Int = x)(1, 2)
  |     ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
```

### `argument-count`: A call of a selected field (§5.2, §11.5)

```ernest-rejected
type Ops = Ops(size : (Int) -> Int)

fn f(ops : Ops) : Int =
    ops.size(1, 2)
```

```console
$ ern build example.ern
example.ern:4:5: [argument-count] ops.size takes 1 argument, not 2
3 | fn f(ops : Ops) : Int =
4 |     ops.size(1, 2)
  |     ^^^^^^^^^^^^^^
```

### `type-mismatch`: An argument of the wrong type (§5.2)

```ernest-rejected
fn g(a : Int) : Int = a

fn f() : Int = g("one")
```

```console
$ ern build example.ern
example.ern:3:18: [type-mismatch] the argument does not fit g: expected Int, found String
2 |
3 | fn f() : Int = g("one")
  |                - g : (Int) -> Int
  |                  ^^^^^
```

### `type-mismatch`: An argument a constructor mends (§5.2, §11.5)

```ernest-rejected
fn f(name : String) : Either(Io.Error, Bytes) = Fs.read(name, 1000)
```

```console
$ ern build example.ern
example.ern:1:57: [type-mismatch] the argument does not fit Fs.read: expected Path, found String
1 | fn f(name : String) : Either(Io.Error, Bytes) = Fs.read(name, 1000)
  |                                                 ------- Fs.read : (Path, Int) -> Either(Io.Error, Bytes)
  |                                                         ^^^^
  | = help: write `Path(...)`
```

### `type-mismatch`: A lambda whose value is discarded where `Unit` is expected (§5.2, §5.4, §11.5)

```ernest-rejected
fn f() : Unit = List.forEach([1, 2, 3], fn(x) = x + 1)
```

```console
$ ern build example.ern
example.ern:1:41: [type-mismatch] the argument does not fit List.forEach: expected (Int) -> Unit, found (Int) -> Int
1 | fn f() : Unit = List.forEach([1, 2, 3], fn(x) = x + 1)
  |                 ------------ List.forEach : (List(a), (a) -> Unit receiving e) -> Unit receiving e
  |                                         ^^^^^^^^^^^^^
  | = help: `{ let _ = ...; Unit }` discards the value on purpose
```

### `not-a-function`: A call of a value that is no function (§5.2)

```ernest-rejected
fn f(n : Int) : Int = n(1)
```

```console
$ ern build example.ern
example.ern:1:23: [not-a-function] n is not a function; it has type Int
1 | fn f(n : Int) : Int = n(1)
  |                       ^^^^
```

### `not-a-function`: A statement whose `;` is left out (§5.2, §5.4)

```ernest-rejected
fn f() : Int = {
  Io.println("a")
  (1 + 2) * 3
}
```

```console
$ ern build example.ern
example.ern:2:3: [not-a-function] the callee is not a function; it has type Unit
1 | fn f() : Int = {
2 |   Io.println("a")
  |   ^^^^^^^^^^^^^^^
  | = help: statements are separated by `;`
```

### `infinite-type`: A function applied to itself (§5.2)

```ernest-rejected
fn f(g) = g(g)
```

```console
$ ern build example.ern
example.ern:1:11: [infinite-type] the call of g: a type that would contain itself (a against (a) -> b)
1 | fn f(g) = g(g)
  |           ^^^^
```

### `never-returns`: A call that never returns, given as an argument (§5.2, §11.5)

```ernest-rejected
fn tick(n : Int) = tick(n + 1)

fn f() = spawn(tick(0))
```

```console
$ ern build example.ern
example.ern:3:16: [never-returns] `tick(0)` never returns, so spawn is never called
2 |
3 | fn f() = spawn(tick(0))
  |                ---- tick : (Int) -> a
  |                ^^^^^^^
  | = help: to start tick in a process of its own, write `spawn(fn() = tick(0))`
```

### `type-mismatch`: A lambda body that does not have the declared type (§5.3)

```ernest-rejected
fn f() : () -> Int = fn() : Int = "one"
```

```console
$ ern build example.ern
example.ern:1:35: [type-mismatch] the lambda body does not have the declared type: expected Int, found String
1 | fn f() : () -> Int = fn() : Int = "one"
  |                             --- result type Int declared here
  |                                   ^^^^^
```

### `type-mismatch`: A condition that is no Bool (§5.8)

```ernest-rejected
fn f() : Int = if 1 then 2 else 3
```

```console
$ ern build example.ern
example.ern:1:19: [type-mismatch] the condition of `if`: expected Bool, found Int
1 | fn f() : Int = if 1 then 2 else 3
  |                   ^
```

### `type-mismatch`: Branches of two types (§5.8)

```ernest-rejected
fn f(b : Bool) = if b then 1 else "two"
```

```console
$ ern build example.ern
example.ern:1:35: [type-mismatch] the branches of `if` must have one type: expected Int, found String
1 | fn f(b : Bool) = if b then 1 else "two"
  |                            - the then branch has type Int
  |                                   ^^^^^
```

### `type-mismatch`: A list of two types (§3.3)

```ernest-rejected
fn f() = [1, "two"]
```

```console
$ ern build example.ern
example.ern:1:14: [type-mismatch] list elements must have one type: expected Int, found String
1 | fn f() = [1, "two"]
  |           - the first element has type Int
  |              ^^^^^
```

### `type-mismatch`: A body at another type than its uses gave its result (§3.9)

```ernest-rejected
fn main() : Int = {
    fn g() = h() + 1;
    fn h() = { let _ = g(); "a" };
    g()
}
```

```console
$ ern build example.ern
example.ern:3:14: [type-mismatch] the body does not have the result type h's uses give it: expected Int, found String
1 | fn main() : Int = {
2 |     fn g() = h() + 1;
  |              --- this use gives h's result as Int
3 |     fn h() = { let _ = g(); "a" };
  |              ^^^^^^^^^^^^^^^^^^^^
```

### `type-mismatch`: A recursive call at another type than the definition's (§4.5)

```ernest-rejected
fn f(x) = if x then f(1) else 2
```

```console
$ ern build example.ern
example.ern:1:23: [type-mismatch] the argument of a recursive call does not fit f at its own type: expected Bool, found Int
1 | fn f(x) = if x then f(1) else 2
  |                     - f : (Bool) -> a
  |                       ^
  | = help: declare a second function for the call at another type
```

### `cyclic-initializer`: A top-level `let` that names itself (§8.5)

```ernest-rejected
let f = fn(x) = if x then f(1) else 2
```

```console
$ ern build example.ern
example.ern:1:1: [cyclic-initializer] the initializer of f depends on itself
1 | let f = fn(x) = if x then f(1) else 2
  | ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  | = help: a recursive function is declared with `fn f(...) = ...`
```

### `type-mismatch`: A type variable of an annotation used as a type (§3.9)

```ernest-rejected
fn id(x : a) : a = 1
```

```console
$ ern build example.ern
example.ern:1:20: [type-mismatch] the body does not have the declared result type: expected a, found Int
1 | fn id(x : a) : a = 1
  |                - result type a declared here
  |                    ^
  | = help: type variable a stands for every type a caller may choose, not for Int alone
```

### `type-mismatch`: Two type variables of an annotation used as one (§3.9)

```ernest-rejected
fn f(x : a, y : b) : a = y
```

```console
$ ern build example.ern
example.ern:1:26: [type-mismatch] the body does not have the declared result type: expected a, found b
1 | fn f(x : a, y : b) : a = y
  |                      - result type a declared here
  |                          ^
  | = help: type variables a and b stand for types a caller chooses apart, which may differ
```

## Blocks (report §5.4)

### `discarded-value`: A statement whose value is dropped (§5.4)

```ernest-rejected
fn f() : Int = {
    1;
    2
}
```

```console
$ ern build example.ern
example.ern:2:5: [discarded-value] this statement's value is discarded: expected Unit, found Int
1 | fn f() : Int = {
2 |     1;
  |     ^
  | = help: `let _ = ...` discards it on purpose
```

### `duplicate-declaration`: A local function declared twice (§5.4)

```ernest-rejected
fn f() : Int = {
    fn g() : Int = 1;
    let n = 1;
    fn g() : Int = 2;
    g()
}
```

```console
$ ern build example.ern
example.ern:4:5: [duplicate-declaration] local function g is declared twice in the block
1 | fn f() : Int = {
2 |     fn g() : Int = 1;
  |     ---------------- first declared here
...
4 |     fn g() : Int = 2;
  |     ^^^^^^^^^^^^^^^^
```

### `local-member`: A type-member name on a local function (§4.5)

```ernest-rejected
fn f() : Int = {
    fn Int.negate(n : Int) : Int = n;
    1
}
```

```console
$ ern build example.ern
example.ern:2:5: [local-member] a member, `fn Int.negate`, is a top-level form; a local function has a plain name
1 | fn f() : Int = {
2 |     fn Int.negate(n : Int) : Int = n;
  |     ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
```

### `local-function-shadows`: A local function with a variable's name (§5.4)

```ernest-rejected
fn f() : Int = {
    let g = 1;
    fn g() : Int = 2;
    g()
}
```

```console
$ ern build example.ern
example.ern:3:5: [local-function-shadows] local function g has the name of a variable in scope where it is declared
1 | fn f() : Int = {
2 |     let g = 1;
  |         - g is bound here
3 |     fn g() : Int = 2;
  |     ^^^^^^^^^^^^^^^^
  | = help: rename the function or the variable
```

### `used-before-let`: A local function used before the `let` it reads (§5.4)

```ernest-rejected
fn f() : Int = {
    let y = g();
    let x = 1;
    fn g() : Int = x;
    y
}
```

```console
$ ern build example.ern
example.ern:2:13: [used-before-let] local function g is used before `let x`, which it references
1 | fn f() : Int = {
2 |     let y = g();
  |             ^
3 |     let x = 1;
  |         - `let x` is evaluated here
  | = help: use g after `let x`
```

## Binding with `<-` (report §5.5)

### `undetermined-type`: `<-` on a value whose sum type is not determined (§5.5)

```ernest-rejected
fn g(x) = {
    let a <- x;
    x
}
```

```console
$ ern build example.ern
example.ern:2:5: [undetermined-type] `<-` needs to know whether the value is an Either or an Option
1 | fn g(x) = {
2 |     let a <- x;
  |     ^^^^^^^^^^
  | = help: annotate the parameter, `x : ...`
```

### `not-either-or-option`: `<-` on a value that is no sum type (§5.5)

```ernest-rejected
fn f() : Option(Int) = {
    let x <- 1;
    Some(x)
}
```

```console
$ ern build example.ern
example.ern:2:5: [not-either-or-option] `<-` needs an Either or an Option, not Int
1 | fn f() : Option(Int) = {
2 |     let x <- 1;
  |     ^^^^^^^^^^
```

### `type-mismatch`: A `<-` pattern that does not fit the value inside (§5.5)

```ernest-rejected
fn f(o : Option(Int)) : Option(Int) = {
    let #(a, b) <- o;
    Some(a)
}
```

```console
$ ern build example.ern
example.ern:2:9: [type-mismatch] the pattern does not fit the value inside the sum type: expected Int, found #(c, d)
1 | fn f(o : Option(Int)) : Option(Int) = {
2 |     let #(a, b) <- o;
  |         ^^^^^^^
  |                    - the value inside has type Int
```

### `type-mismatch`: A block after `<-` of another sum type (§5.5)

```ernest-rejected
fn f(o : Option(Int)) : Either(String, Int) = {
    let x <- o;
    Right(x)
}
```

```console
$ ern build example.ern
example.ern:2:14: [type-mismatch] the value of `<-` must have the block's sum type: expected Either(String, Int), found Option(Int)
1 | fn f(o : Option(Int)) : Either(String, Int) = {
  |                         ------------------- result type Either(String, Int) declared here
2 |     let x <- o;
  |              ^
```

### `infinite-type`: `<-` on an Option that would contain itself (§5.5)

```ernest-rejected
fn f(o) = {
    let y <- o;
    if true then Some(o) else Some(y)
}
```

```console
$ ern build example.ern
example.ern:2:14: [infinite-type] `<-` on an Option: a type that would contain itself (Option(a) against a)
1 | fn f(o) = {
2 |     let y <- o;
  |              ^
3 |     if true then Some(o) else Some(y)
  |                  ------- the block's value has type Option(a) here
  |                               ------- and here
```

### `infinite-type`: `<-` on an Either that would contain itself (§5.5)

```ernest-rejected
fn f(o) = {
    let y <- o;
    if true then Right(o) else Right(y)
}
```

```console
$ ern build example.ern
example.ern:2:14: [infinite-type] `<-` on an Either: a type that would contain itself (Either(a, b) against a)
1 | fn f(o) = {
2 |     let y <- o;
  |              ^
3 |     if true then Right(o) else Right(y)
  |                  -------- the block's value has type Either(a, b) here
  |                                -------- and here
```

## Clauses and patterns (report §5.9, §5.10)

### `type-mismatch`: A pattern that does not fit the value matched (§5.9)

```ernest-rejected
fn f(n : Int) : Int =
    match n {
        "one" -> 1
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:9: [type-mismatch] the pattern does not fit the value: expected Int, found String
1 | fn f(n : Int) : Int =
2 |     match n {
  |           - the value matched has type Int
3 |         "one" -> 1
  |         ^^^^^
```

### `type-mismatch`: Clauses of two types (§5.9)

```ernest-rejected
fn f(n : Int) =
    match n {
        1 -> "one"
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:4:14: [type-mismatch] the clauses must have one type: expected String, found Int
2 |     match n {
3 |         1 -> "one"
  |              ----- the first clause has type String
4 |       | _ -> 0
  |              ^
  | = help: write `Int.toString(...)`
```

### `no-mailbox`: A function that receives, called in a guard (§5.9)

```ernest-rejected
fn wait() : Bool receiving m =
    receive {
        _ -> true
    }

fn f(n : Int) : Int receiving Never =
    match n {
        k when wait() -> k
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:8:16: [no-mailbox] wait needs a mailbox, and a guard receives nothing
7 |     match n {
8 |         k when wait() -> k
  |                ^^^^^^
  | = help: compute the value before the match
```

### `type-mismatch`: A guard that is no Bool (§5.9)

```ernest-rejected
fn f(n : Int) : Int =
    match n {
        x when x -> 1
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:16: [type-mismatch] the guard: expected Bool, found Int
2 |     match n {
3 |         x when x -> 1
  |                ^
```

### `no-fields`: Fields matched on a constructor that has none (§5.10)

```ernest-rejected
fn f(o : Option(Int)) : Int =
    match o {
        None(x) -> x
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:9: [no-fields] None takes no fields
2 |     match o {
3 |         None(x) -> x
  |         ^^^^^^^
```

### `one-positional-field`: A positional constructor matched without its field (§5.10)

```ernest-rejected
fn f(o : Option(Int)) : Int =
    match o {
        Some -> 1
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:9: [one-positional-field] Some has one positional field
2 |     match o {
3 |         Some -> 1
  |         ^^^^
  | = help: write `Some(_)` to match any Some
```

### `one-positional-field`: A pun matched in a positional constructor (§5.10)

```ernest-rejected
fn f(o : Option(Int)) : Int =
    match o {
        Some(=x) -> x
      | None -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:9: [one-positional-field] Some has one positional field
2 |     match o {
3 |         Some(=x) -> x
  |         ^^^^^^^^
  | = help: write `Some(x)`
```

### `duplicate-field`: A field matched twice (§5.10)

```ernest-rejected
type Point = Point(x : Int)

fn f(p : Point) : Int =
    match p {
        Point(x = a, x = b) -> a
    }
```

```console
$ ern build example.ern
example.ern:5:22: [duplicate-field] field x is matched twice
4 |     match p {
5 |         Point(x = a, x = b) -> a
  |               ----- first matched here
  |                      ^^^^^
```

### `unknown-field`: A field the constructor lacks, matched (§5.10)

```ernest-rejected
type Point = Point(x : Int)

fn f(p : Point) : Int =
    match p {
        Point(z = a) -> a
    }
```

```console
$ ern build example.ern
example.ern:5:15: [unknown-field] Point has no field z
4 |     match p {
5 |         Point(z = a) -> a
  |               ^^^^^
```

### `named-fields`: A constructor of named fields matched by position (§5.10)

```ernest-rejected
type Point = Point(x : Int)

fn f(p : Point) : Int =
    match p {
        Point(a) -> a
    }
```

```console
$ ern build example.ern
example.ern:5:9: [named-fields] Point has named fields
4 |     match p {
5 |         Point(a) -> a
  |         ^^^^^^^^
  | = help: write `Point(x = ...)`
```

### `named-fields`: A constructor pattern with two positional fields (§5.10)

```ernest-rejected
fn watch() : Unit receiving Down =
    receive {
        Down(_, _) -> Unit
    }
```

```console
$ ern build example.ern
example.ern:3:9: [named-fields] Down has named fields
2 |     receive {
3 |         Down(_, _) -> Unit
  |         ^^^^^^^^^^
  | = help: write `Down(process = ..., reason = ..., site = ...)`
```

### `named-fields`: A constructor of named fields matched by one `_` (§5.10)

```ernest-rejected
fn watch() : Unit receiving Down =
    receive {
        Down(_) -> Unit
    }
```

```console
$ ern build example.ern
example.ern:3:9: [named-fields] Down has named fields
2 |     receive {
3 |         Down(_) -> Unit
  |         ^^^^^^^
  | = help: write `Down()` to match any Down
```

### `one-positional-field`: A single-positional constructor matched with two positional fields (§5.10)

```ernest-rejected
fn first(o : Option(#(Int, Int))) : Int =
    match o {
        Some(a, b) -> a
      | None -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:9: [one-positional-field] Some has one positional field
2 |     match o {
3 |         Some(a, b) -> a
  |         ^^^^^^^^^^
  | = help: match a tuple, `Some(#(..., ...))`
```

### `named-fields`: A constructor of named fields matched bare (§5.10)

```ernest-rejected
type Shape = Circle(r : Int) | Dot

fn f(s : Shape) : Int =
    match s {
        Circle -> 1
      | Dot -> 0
    }
```

```console
$ ern build example.ern
example.ern:5:9: [named-fields] Circle has named fields
4 |     match s {
5 |         Circle -> 1
  |         ^^^^^^
  | = help: write `Circle()` to match any Circle
```

### `duplicate-variable`: A variable twice in one pattern (§5.10)

```ernest-rejected
fn f(p : #(Int, Int)) : Int =
    match p {
        #(x, x) -> x
    }
```

```console
$ ern build example.ern
example.ern:3:14: [duplicate-variable] variable x appears twice in the pattern
2 |     match p {
3 |         #(x, x) -> x
  |           - first bound here
  |              ^
  | = help: bind two names and compare them in a guard, `when x == y`
```

### `type-mismatch`: A list pattern of two types (§5.10)

```ernest-rejected
fn f(xs : List(Int)) : Int =
    match xs {
        [1, "two"] -> 1
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:13: [type-mismatch] list elements must have one type: expected Int, found String
2 |     match xs {
3 |         [1, "two"] -> 1
  |          - the first element has type Int
  |             ^^^^^
```

### `type-mismatch`: A `::` pattern whose tail is no list of the head's type (§5.10)

```ernest-rejected
fn f(xs : List(Int)) : Int =
    match xs {
        x :: 1 -> x
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:14: [type-mismatch] the tail of `::` must be a list of the head's type: expected List(a), found Int
2 |     match xs {
3 |         x :: 1 -> x
  |         - the head has type a
  |              ^
```

### `type-mismatch`: Alternatives of two types (§5.10)

```ernest-rejected
fn f(n : Int) : Int =
    match n {
        1 or "one" -> 1
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:14: [type-mismatch] the alternatives of a clause must match one type: expected Int, found String
2 |     match n {
3 |         1 or "one" -> 1
  |         - the first alternative has type Int
  |              ^^^^^
```

### `type-mismatch`: Alternatives that bind a variable at two types (§5.10)

```ernest-rejected
fn f(e : Either(Int, String)) : Int =
    match e {
        Left(x) or Right(x) -> 1
    }
```

```console
$ ern build example.ern
example.ern:3:26: [type-mismatch] the alternatives must bind x at one type: expected Int, found String
2 |     match e {
3 |         Left(x) or Right(x) -> 1
  |              - x is bound here at Int
  |                          ^
```

### `mismatched-alternatives`: Alternatives that bind different variables (§5.10)

```ernest-rejected
fn f(e : Either(Int, Int)) : Int =
    match e {
        Left(x) or Right(y) -> 1
    }
```

```console
$ ern build example.ern
example.ern:3:20: [mismatched-alternatives] the alternatives of a clause bind different variables: x is bound by the first alternative and not by this one
2 |     match e {
3 |         Left(x) or Right(y) -> 1
  |                    ^^^^^^^^
  | = help: bind each name in every alternative, as `Some(1) as x or Some(2) as x`
```

### `nested-or`: An `or` inside a pattern (§5.10)

```ernest-rejected
fn f(pair : #(Int, Int)) : Int = match pair {
    #(1 or 2, _) -> 1
  | _ -> 0
}
```

```console
$ ern build example.ern
example.ern:2:7: [nested-or] an `or` stands between a clause's whole patterns
1 | fn f(pair : #(Int, Int)) : Int = match pair {
2 |     #(1 or 2, _) -> 1
  |       ^^^^^^
  | = help: write the clause's alternatives out: `#(1, _) or #(2, _)`
```

### `non-exhaustive-match`: A `match` that misses a constructor (§5.9)

```ernest-rejected
fn get(o : Option(Int)) : Int =
    match o {
        Some(x) -> x
    }
```

```console
$ ern build example.ern
example.ern:2:5: [non-exhaustive-match] match on Option(Int) is not exhaustive; missing None
1 | fn get(o : Option(Int)) : Int =
2 |     match o {
  |     ^^^^^^^^^
```

### `unreachable-clause`: A clause that can never match (§5.9)

```ernest-rejected
fn get(o : Option(Int)) : Int =
    match o {
        _ -> 0
      | None -> 1
    }
```

```console
$ ern build example.ern
example.ern:4:9: [unreachable-clause] this clause can never match
2 |     match o {
3 |         _ -> 0
  |         - this pattern matches every value it would
4 |       | None -> 1
  |         ^^^^
  | = help: remove it, or move it above the patterns that cover it
```

## Bitstrings (report §5.11)

### `misplaced-specifier`: A sign on a segment that is no integer (§5.11)

```ernest-rejected
fn f(b : Bytes) : Bytes = <<b:bytes-signed>>
```

```console
$ ern build example.ern
example.ern:1:29: [misplaced-specifier] `signed` applies to an `int` segment only, not a `bytes` one
1 | fn f(b : Bytes) : Bytes = <<b:bytes-signed>>
  |                             ^^^^^^^^^^^^^^
```

### `misplaced-specifier`: A byte order on a `bytes` segment (§5.11)

```ernest-rejected
fn f(b : Bytes) : Bytes = <<b:bytes-big>>
```

```console
$ ern build example.ern
example.ern:1:29: [misplaced-specifier] `big` applies to an `int`, `float`, `utf16` or `utf32` segment, not a `bytes` one
1 | fn f(b : Bytes) : Bytes = <<b:bytes-big>>
  |                             ^^^^^^^^^^^
```

### `misplaced-specifier`: A size on a UTF segment (§5.11)

```ernest-rejected
fn f(c : Char) : Bytes = <<c:utf8-size(8)>>
```

```console
$ ern build example.ern
example.ern:1:28: [misplaced-specifier] a utf segment has no size
1 | fn f(c : Char) : Bytes = <<c:utf8-size(8)>>
  |                            ^^^^^^^^^^^^^^
```

### `float-segment-size`: A float of a size the runtime lacks (§5.11)

```ernest-rejected
fn f(x : Float) : Bytes = <<x:float-size(8)>>
```

```console
$ ern build example.ern
example.ern:1:29: [float-segment-size] a float segment is 16, 32, or 64 bits
1 | fn f(x : Float) : Bytes = <<x:float-size(8)>>
  |                             ^^^^^^^^^^^^^^^
```

### `conflicting-specifiers`: Two byte orders on one segment (§5.11)

```ernest-rejected
fn f(n : Int) : Bytes = <<n:size(16)-big-little>>
```

```console
$ ern build example.ern
example.ern:1:27: [conflicting-specifiers] conflicting bitstring specifiers `big` and `little`
1 | fn f(n : Int) : Bytes = <<n:size(16)-big-little>>
  |                           ^^^^^^^^^^^^^^^^^^^^^
```

### `literal-overflows-segment`: A literal too large for its segment (§5.11)

```ernest-rejected
fn f() : Bytes = <<300:size(8)>>
```

```console
$ ern build example.ern
example.ern:1:20: [literal-overflows-segment] the literal does not fit an unsigned segment of 8 bits, which holds 0 to 255
1 | fn f() : Bytes = <<300:size(8)>>
  |                    ^^^
```

### `unaligned-bitstring`: A bitstring that is no whole number of bytes (§5.11)

```ernest-rejected
fn f() : Bytes = <<1:size(3)>>
```

```console
$ ern build example.ern
example.ern:1:18: [unaligned-bitstring] the bitstring is 3 bits, not a multiple of 8
1 | fn f() : Bytes = <<1:size(3)>>
  |                  ^^^^^^^^^^^^^
```

### `unaligned-bitstring`: A bitstring pattern that is no whole number of bytes (§5.11)

```ernest-rejected
fn f(b : Bytes) : Int =
    match b {
        <<x:size(3)>> -> x
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:9: [unaligned-bitstring] the pattern is 3 bits, not a multiple of 8
2 |     match b {
3 |         <<x:size(3)>> -> x
  |         ^^^^^^^^^^^^^
```

### `complex-segment-pattern`: A segment pattern that is no variable or literal (§5.11)

```ernest-rejected
fn f(b : Bytes) : Int =
    match b {
        <<[x]:size(8)>> -> x
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:11: [complex-segment-pattern] a segment pattern is a variable, `_`, or a literal
2 |     match b {
3 |         <<[x]:size(8)>> -> x
  |           ^^^
```

### `type-mismatch`: A size that is no Int (§5.11)

```ernest-rejected
fn f(b : Bytes) : Int =
    match b {
        <<x:size("eight")>> -> x
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:18: [type-mismatch] the size of a segment: expected Int, found String
2 |     match b {
3 |         <<x:size("eight")>> -> x
  |                  ^^^^^^^
```

### `uncomputable-size`: A size in a pattern that the match cannot compute (§5.11)

```ernest-rejected
fn f(n : Int, b : Bytes) : Int =
    match b {
        <<x:size(n / 2), _:bytes>> -> x
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:18: [uncomputable-size] a size in a pattern is a variable, a top-level `let`, an Int literal, or `+`, `-`, `*` of them
2 |     match b {
3 |         <<x:size(n / 2), _:bytes>> -> x
  |                  ^^^^^
```

### `size-before-binding`: A size that names a variable bound elsewhere in the same pattern (§5.11)

```ernest-rejected
fn f(p : #(Int, Bytes)) : Int =
    match p {
        #(n, <<x:size(n), _:bytes>>) -> x
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:23: [size-before-binding] n is bound in the same pattern, and a size names a variable an earlier segment of its bitstring binds, or one bound before the pattern
2 |     match p {
3 |         #(n, <<x:size(n), _:bytes>>) -> x
  |           - n is bound here
  |                       ^
  | = help: match the bitstring in a `match` of its own, once n is bound
```

### `rest-segment-not-last`: A `bytes` segment without a size before another segment (§5.11)

```ernest-rejected
fn f(b : Bytes) : Int =
    match b {
        <<rest:bytes, x:size(8)>> -> x
      | _ -> 0
    }
```

```console
$ ern build example.ern
example.ern:3:11: [rest-segment-not-last] a `bytes` segment without a size takes the rest, so it is the last segment
2 |     match b {
3 |         <<rest:bytes, x:size(8)>> -> x
  |           ^^^^^^^^^^
```

## Mailboxes (report §6)

### `wrong-mailbox`: A call that needs another mailbox (§6.1)

```ernest-rejected
fn g() : Unit receiving String =
    receive {
        _ -> Unit
    }

fn f() : Unit receiving Int = g()
```

```console
$ ern build example.ern
example.ern:6:31: [wrong-mailbox] g needs mailbox String, and the mailbox here is Int
5 |
6 | fn f() : Unit receiving Int = g()
  |                         --- f is declared `receiving Int` here
  |                               ^^^
```

### `no-mailbox`: A call of a function that receives, from one that receives nothing (§6.1)

```ernest-rejected
fn g() : Unit receiving String =
    receive {
        _ -> Unit
    }

fn f() : Unit = g()
```

```console
$ ern build example.ern
example.ern:6:17: [no-mailbox] g needs a mailbox, and f receives nothing
5 |
6 | fn f() : Unit = g()
  |          ---- `: Unit` without `receiving` declares that f receives nothing
  |                 ^^^
  | = help: give f its mailbox type, `receiving String`
```

### `no-mailbox`: A call of a function that receives, from one whose `receiving` is its result type's (§6.1, §11.5, Appendix A)

```ernest-rejected
type Msg = Got(Int)

fn take() : Int receiving Msg =
    receive {
        Got(k) -> k
    }

fn maker() : () -> Int receiving Msg = {
    let first = take();
    fn() = first
}
```

```console
$ ern build example.ern
example.ern:9:17: [no-mailbox] take needs a mailbox, and maker receives nothing
7 |
8 | fn maker() : () -> Int receiving Msg = {
  |              ----------------------- the `receiving` here is the result type's, and maker receives nothing
9 |     let first = take();
  |                 ^^^^^^
  | = help: write maker's mailbox type after its result type in parentheses, `: (() -> Int) receiving Msg`
```

### `no-mailbox`: A call of a parameter whose mailbox the caller chooses, from a function that receives nothing (§4.5, §6.1)

```ernest-rejected
fn g(f : () -> Unit receiving e) : Unit =
    f()
```

```console
$ ern build example.ern
example.ern:2:5: [no-mailbox] f needs a mailbox, and g receives nothing
1 | fn g(f : () -> Unit receiving e) : Unit =
  |                                    ---- `: Unit` without `receiving` declares that g receives nothing
2 |     f()
  |     ^^^
  | = help: give g its mailbox type, `receiving e`
```

### `wrong-mailbox`: A call of a parameter whose mailbox the caller chooses, from a function of another mailbox (§4.5, §6.1)

```ernest-rejected
fn h(f : () -> Unit receiving e) : Unit receiving m =
    f()
```

```console
$ ern build example.ern
example.ern:2:5: [wrong-mailbox] f needs mailbox e, and the mailbox here is m
1 | fn h(f : () -> Unit receiving e) : Unit receiving m =
  |                                                   - h is declared `receiving m` here
2 |     f()
  |     ^^^
  | = help: declare h `receiving e`
```

### `type-mismatch`: A function that receives where one that receives nothing is expected (§3.9, §6.1)

```ernest-rejected
fn skip() : Unit receiving m =
    receive {
        _ -> Unit
    }

fn apply(f : () -> Unit) : Unit = f()

fn main() : Unit receiving Never = apply(skip)
```

```console
$ ern build example.ern
example.ern:8:42: [type-mismatch] the argument does not fit apply: expected () -> Unit, found () -> Unit receiving e+ (a function that receives nothing and one that receives do not match)
7 |
8 | fn main() : Unit receiving Never = apply(skip)
  |                                    ----- apply : (() -> Unit) -> Unit
  |                                          ^^^^
  | = help: `f : () -> Unit receiving e` and `: Unit receiving e` in apply's declaration let it take a function that receives
```

### `type-mismatch`: A lambda that receives where a function that receives nothing is expected (§3.9, §6.1, §11.5)

```ernest-rejected
type Msg = Got(Int)

fn take() : Int receiving Msg =
    receive {
        Got(k) -> k
    }

fn apply(f : (Int) -> Int) : Int = f(1)

fn main() : Int receiving Msg = apply(fn(n) = take() + n)
```

```console
$ ern build example.ern
example.ern:10:39: [type-mismatch] the argument does not fit apply: expected (Int) -> Int, found (Int) -> Int receiving Msg (a function that receives nothing and one that receives do not match)
 9 |
10 | fn main() : Int receiving Msg = apply(fn(n) = take() + n)
   |                                 ----- apply : ((Int) -> Int) -> Int
   |                                       ^^^^^^^^^^^^^^^^^^
   |                                               ------ this makes the lambda receive
   | = help: `f : (Int) -> Int receiving e` and `: Int receiving e` in apply's declaration let it take a function that receives
```

### `no-mailbox`: `self` in a function that receives nothing (§6.1, §11.5)

```ernest-rejected
fn tell() : Unit = {
    let me = self();
    send(me, 1)
}
```

```console
$ ern build example.ern
example.ern:2:14: [no-mailbox] self needs a mailbox, and tell receives nothing
1 | fn tell() : Unit = {
  |             ---- `: Unit` without `receiving` declares that tell receives nothing
2 |     let me = self();
  |              ^^^^^^
  | = help: give tell its mailbox type, `receiving Int`
```

### `no-mailbox`: A wrap in a function that receives nothing (§6.9, §11.5)

```ernest-rejected
type Msg = Died(Down)

fn watch(p : Process) : Unit = monitor(p, Died)
```

```console
$ ern build example.ern
example.ern:3:32: [no-mailbox] monitor needs a mailbox, and watch receives nothing
2 |
3 | fn watch(p : Process) : Unit = monitor(p, Died)
  |                         ---- `: Unit` without `receiving` declares that watch receives nothing
  |                                ^^^^^^^^^^^^^^^^
  | = help: give watch its mailbox type, `receiving Msg`
```

### `no-mailbox`: `receive` in a function that receives nothing (§6.3)

```ernest-rejected
fn f() : Int =
    receive {
        _ -> 1
    }
```

```console
$ ern build example.ern
example.ern:2:5: [no-mailbox] `receive` needs a mailbox, and f receives nothing
1 | fn f() : Int =
  |          --- `: Int` without `receiving` declares that f receives nothing
2 |     receive {
  |     ^^^^^^^^^
  | = help: give f its mailbox type with `receiving`, the type of the messages it takes
```

### `cannot-receive`: `receive` in a function of mailbox Never (§6.8)

```ernest-rejected
fn f() : Int receiving Never =
    receive {
        n -> n
    }
```

```console
$ ern build example.ern
example.ern:2:5: [cannot-receive] f is declared with mailbox Never and cannot receive
1 | fn f() : Int receiving Never =
  |                        ----- f is declared `receiving Never` here
2 |     receive {
  |     ^^^^^^^^^
  | = help: give f another mailbox type with `receiving`; to wait a time, write `Clock.sleep(ms)`
```

### `cannot-receive`: `receive` in a function whose mailbox is a type with no constructor (§6.8, §3.5)

```ernest-rejected
type Quiet

fn wait() : Unit receiving Quiet =
    receive {
        _ -> Unit
    }
```

```console
$ ern build example.ern
example.ern:4:5: [cannot-receive] wait is declared with mailbox Quiet, a type with no constructor, and cannot receive
2 |
3 | fn wait() : Unit receiving Quiet =
  |                            ----- wait is declared `receiving Quiet` here
4 |     receive {
  |     ^^^^^^^^^
  | = help: give wait another mailbox type with `receiving`; to wait a time, write `Clock.sleep(ms)`
```

### `cannot-receive`: `receive` in a spawned function whose mailbox nothing fixes (§6.8, §6.2)

```ernest-rejected
let p = spawn(fn() = receive {
    x -> Unit
})
```

```console
$ ern build example.ern
example.ern:1:22: [cannot-receive] a spawned function runs with mailbox Never and cannot receive
1 | let p = spawn(fn() = receive {
  |                      ^^^^^^^^^
  | = help: the wait can never end, since nothing has the type Never; give the mailbox the messages' type, in a pattern or with `receiving`
```

### `cannot-receive`: `receive` in the function given to `Process.run` or `Process.runEach` whose mailbox nothing fixes (§6.8, Appendix E.21)

```ernest-rejected
export fn main() : Unit = {
    let r : Either(Reason, Int) = Process.run(fn() = receive { x -> 0 });
    Io.println(Io.show(r))
}
```

```console
$ ern build example.ern
example.ern:2:54: [cannot-receive] the function given to Process.run runs with mailbox Never and cannot receive
1 | export fn main() : Unit = {
2 |     let r : Either(Reason, Int) = Process.run(fn() = receive { x -> 0 });
  |                                                      ^^^^^^^^^^^^^^^^^^
  | = help: the wait can never end, since nothing has the type Never; give the mailbox the messages' type, in a pattern or with `receiving`
```

### `cannot-receive`: `receive` in a function whose mailbox is `Never` as it stands (§6.8)

```ernest-rejected
fn h(f : () -> Unit receiving Never) : Unit = { let _ = f; Unit }
export fn g() : Unit = h(fn() = receive { x -> Unit })
```

```console
$ ern build example.ern
example.ern:2:33: [cannot-receive] a function with mailbox Never cannot receive
1 | fn h(f : () -> Unit receiving Never) : Unit = { let _ = f; Unit }
2 | export fn g() : Unit = h(fn() = receive { x -> Unit })
  |                        - h : (() -> Unit receiving Never) -> Unit
  |                                 ^^^^^^^^^^^^^^^^^^^^^
  | = help: to wait a time, write `Clock.sleep(ms)`
```

### `cannot-receive`: `receive` in an entry point whose mailbox nothing fixes (§6.8, §6.2)

```ernest-rejected
export fn main() =
    receive {
        x -> Unit
    }
```

```console
$ ern build example.ern
example.ern:2:5: [cannot-receive] main runs with mailbox Never and cannot receive
1 | export fn main() =
2 |     receive {
  |     ^^^^^^^^^
  | = help: the wait can never end, since nothing has the type Never; give the mailbox the messages' type, in a pattern or with `receiving`
```

### `cannot-receive`: `receive` in a top-level initializer (§4.6, §6.8)

```ernest-rejected
let n : Int =
    receive {
        n -> n
    }
```

```console
$ ern build example.ern
example.ern:2:5: [cannot-receive] a top-level initializer runs with mailbox Never and cannot receive
1 | let n : Int =
  | ------------- the initializer of n runs as a body of mailbox type Never
2 |     receive {
  |     ^^^^^^^^^
  | = help: receive in a process the initializer spawns
```

### `wrong-mailbox`: A call of a function that receives, in a top-level initializer (§11.5, Appendix E.21)

```ernest-rejected
fn taken() : Int receiving Int =
    receive {
        n -> n
    }

let first : Int = taken()
```

```console
$ ern build example.ern
example.ern:6:19: [wrong-mailbox] taken needs mailbox Int, and the mailbox here is Never
5 |
6 | let first : Int = taken()
  | ------------------------- the initializer of first runs as a body of mailbox type Never
  |                   ^^^^^^^
  | = help: run taken in a process of its own with `Process.run`
```

### `type-mismatch`: An `after` time that is no Int (§6.3)

```ernest-rejected
fn f() : Int receiving Int =
    receive {
        n -> n
      | after "soon" -> 1
    }
```

```console
$ ern build example.ern
example.ern:4:15: [type-mismatch] the `after` time is in milliseconds: expected Int, found String
3 |         n -> n
4 |       | after "soon" -> 1
  |               ^^^^^^
```

### `type-mismatch`: An `after` body of another type than the clauses' (§6.3)

```ernest-rejected
fn f() =
    receive {
        n -> 1
      | after 10 -> "none"
    }
```

```console
$ ern build example.ern
example.ern:4:21: [type-mismatch] the `after` body must have the clauses' type: expected Int, found String
2 |     receive {
3 |         n -> 1
  |              - the first clause has type Int
4 |       | after 10 -> "none"
  |                     ^^^^^^
```

### `receive-guard-order`: A `receive` guard that orders a type of its own (§6.3)

```ernest-rejected
type Money = Money(Int)

fn Money.compare(a : Money, b : Money) : Ordering = Equal

fn f(limit : Money) : Int receiving Money =
    receive {
        m when m < limit -> 1
    }
```

```console
$ ern build example.ern
example.ern:7:16: [receive-guard-order] a `receive` guard orders only Int, Float, String, Char, and Bool, not Money
6 |     receive {
7 |         m when m < limit -> 1
  |                ^^^^^^^^^
  | = help: receive the message and `match` it
```

### `receive-guard-call`: A `receive` guard that calls a function (§6.3)

```ernest-rejected
fn f() : Int receiving String =
    receive {
        text when String.isEmpty(text) -> 1
    }
```

```console
$ ern build example.ern
example.ern:3:19: [receive-guard-call] a `receive` guard combines `true`, `false`, Bool variables, and comparisons with `!`, `&&`, and `||`, and calls nothing
2 |     receive {
3 |         text when String.isEmpty(text) -> 1
  |                   ^^^^^^^^^^^^^^^^^^^^
  | = help: bind what the guard needs that does not come from the message with a `let` before the `receive` and compare that; or receive the message and `match` it, which takes it out of the mailbox
```

### `receive-guard-call`: A `receive` guard that selects a field through a call (§6.3)

```ernest-rejected
type State = State(at : Int)

fn next(s : State) : State = s

fn f(s : State) : Int receiving Int =
    receive {
        n when n == next(s).at -> 1
    }
```

```console
$ ern build example.ern
example.ern:7:21: [receive-guard-call] a `receive` guard selects a field from a variable, a top-level `let`, or a field of one, and calls nothing
6 |     receive {
7 |         n when n == next(s).at -> 1
  |                     ^^^^^^^^^^
  | = help: bind what the guard needs that does not come from the message with a `let` before the `receive` and compare that; or receive the message and `match` it, which takes it out of the mailbox
```

### `receive-guard-operand`: A `receive` guard that compares a computed value (§6.3)

```ernest-rejected
fn f() : Int receiving Int =
    receive {
        n when n + 1 > 2 -> 1
    }
```

```console
$ ern build example.ern
example.ern:3:16: [receive-guard-operand] a comparison in a `receive` guard compares variables, top-level lets, their fields, literals, and nullary constructors
2 |     receive {
3 |         n when n + 1 > 2 -> 1
  |                ^^^^^
  | = help: receive the message and `match` it
```

## What crosses to another node (report §3.11)

### `crossing-type-variable`: A service at a message type not known where it is made (§3.11)

```ernest-rejected
fn serviceOf(name : String) : Peer.Service(m) = Peer.service(name)
```

```console
$ ern build example.ern
example.ern:1:49: [crossing-type-variable] Peer.service names a service at a message type known whole, and here it is m
1 | fn serviceOf(name : String) : Peer.Service(m) = Peer.service(name)
  |                                                 ^^^^^^^^^^^^
  | = help: annotate the service where it is bound, `let service : Peer.Service(Msg) = Peer.service("name")`
```

### `node-bound-value`: A service at a type bound to its node (§3.11)

```ernest-rejected
type Msg = Run(() -> Unit)

let service : Peer.Service(Msg) = Peer.service("jobs")
```

```console
$ ern build example.ern
example.ern:3:35: [node-bound-value] Peer.service names a service at Msg, which is bound to its node, since it holds a function
2 |
3 | let service : Peer.Service(Msg) = Peer.service("jobs")
  |                                   ^^^^^^^^^^^^
  | = help: keep a function out of Msg; send a value that crosses, which the process acts on
```

### `uncalled-primitive`: `Peer.spawn` taken as a value (§3.11)

```ernest-rejected
fn starter() : Unit = {
    let start = Peer.spawn;
    Unit
}
```

```console
$ ern build example.ern
example.ern:2:17: [uncalled-primitive] Peer.spawn is called where it is named, so that the compiler sees the function it starts
1 | fn starter() : Unit = {
2 |     let start = Peer.spawn;
  |                 ^^^^^^^^^^
  | = help: call it: `Peer.spawn(name, fn() = ..., ms)`
```

### `unseen-captures`: A spawn on a peer of a function that came as a value (§3.11)

```ernest-rejected
fn startOn(name : String, f : () -> Unit) : Unit = {
    let _ = Peer.spawn(name, f, 1000);
    Unit
}
```

```console
$ ern build example.ern
example.ern:2:30: [unseen-captures] Peer.spawn starts f, a function that came as a value, whose captures the compiler does not see
1 | fn startOn(name : String, f : () -> Unit) : Unit = {
2 |     let _ = Peer.spawn(name, f, 1000);
  |                              ^
  | = help: write the lambda at the spawn, bind it with `let`, or declare it with `fn`, in this definition
```

### `unseen-captures`: A spawn on a peer of a top-level `let` (§3.11)

```ernest-rejected
let job : () -> Unit = fn() = Unit

fn start() : Unit = {
    let _ = Peer.spawn("worker", job, 1000);
    Unit
}
```

```console
$ ern build example.ern
example.ern:4:34: [unseen-captures] Peer.spawn starts job, a top-level `let`, whose value may hold captures the compiler does not see
3 | fn start() : Unit = {
4 |     let _ = Peer.spawn("worker", job, 1000);
  |                                  ^^^
  | = help: declare it with `fn`, or write a lambda at the spawn
```

### `unseen-captures`: A spawn on a peer of a function a call answers (§3.11)

```ernest-rejected
fn job() : () -> Unit = fn() = Unit

fn start() : Unit = {
    let _ = Peer.spawn("worker", job(), 1000);
    Unit
}
```

```console
$ ern build example.ern
example.ern:4:34: [unseen-captures] Peer.spawn starts `job()`, a function a call answers, whose captures the compiler does not see
3 | fn start() : Unit = {
4 |     let _ = Peer.spawn("worker", job(), 1000);
  |                                  ^^^^^
  | = help: write the lambda at the spawn, bind it with `let`, or declare it with `fn`, in this definition
```

### `crossing-type-variable`: A capture whose type holds a type variable (§3.11, §3.9)

```ernest-rejected
fn startWith(name : String, values : List(a)) : Unit = {
    let _ = Peer.spawn(name, fn() = Io.println(Int.toString(List.size(values))),
                       1000);
    Unit
}
```

```console
$ ern build example.ern
example.ern:2:71: [crossing-type-variable] the function Peer.spawn starts captures values, whose type List(a) holds a type variable
1 | fn startWith(name : String, values : List(a)) : Unit = {
2 |     let _ = Peer.spawn(name, fn() = Io.println(Int.toString(List.size(values))),
  |                                                                       ^^^^^^
  | = help: capture a value whose type is known whole: compute what the process needs of values before the spawn and capture that
```

### `node-bound-value`: A capture of a type bound to its node (§3.11)

```ernest-rejected
fn startWith(name : String, describe : (Int) -> String) : Unit = {
    let _ = Peer.spawn(name, fn() = Io.println(describe(1)), 1000);
    Unit
}
```

```console
$ ern build example.ern
example.ern:2:48: [node-bound-value] the function Peer.spawn starts captures describe, a function, which is bound to its node
1 | fn startWith(name : String, describe : (Int) -> String) : Unit = {
2 |     let _ = Peer.spawn(name, fn() = Io.println(describe(1)), 1000);
  |                                                ^^^^^^^^
  | = help: compute what the process needs of describe before the spawn and capture that, or spawn on this node
```

### `node-bound-value`: A spawned function that uses a member of the requirement in force (§3.11)

```ernest-rejected
fn startWith(name : String, sample : a) : Unit needs a.show = {
    let _ = Peer.spawn(name, fn() = {
        let shown : a = fault("never");
        Io.println(Io.show(shown))
    }, 1000);
    Unit
}
```

```console
$ ern build example.ern
example.ern:2:30: [node-bound-value] Peer.spawn starts a function that uses a.show, a member of the requirement in force, which is a function bound to its node
1 | fn startWith(name : String, sample : a) : Unit needs a.show = {
2 |     let _ = Peer.spawn(name, fn() = {
  |                              ^^^^^^^^
  | = help: give the process what it needs as a value it captures, or spawn on this node
```

### `crossing-type-variable`: A spawned process whose mailbox type is not known whole (§3.11)

```ernest-rejected
fn skip() : Unit receiving m =
    receive {
        _ -> Unit
    }

fn start() : Either(Io.Error, Address(a)) =
    Peer.spawn("worker", skip, 1000)
```

```console
$ ern build example.ern
example.ern:7:26: [crossing-type-variable] Peer.spawn starts a process whose mailbox type a is not known whole here
5 |
6 | fn start() : Either(Io.Error, Address(a)) =
  |                                       - the signature writes a here
7 |     Peer.spawn("worker", skip, 1000)
  |                          ^^^^
  | = help: write the mailbox type in place of a
```

### `node-bound-value`: A spawned process whose mailbox type is bound to its node (§3.11)

```ernest-rejected
type Msg = Run(Address(Tcp.SocketMsg))

fn serve() : Unit receiving Msg =
    receive {
        Run(_) -> serve()
    }

fn start() : Unit = {
    let _ = Peer.spawn("worker", serve, 1000);
    Unit
}
```

```console
$ ern build example.ern
example.ern:9:34: [node-bound-value] Peer.spawn starts a process whose mailbox type Msg is bound to its node, since it holds the address of a socket
8 | fn start() : Unit = {
9 |     let _ = Peer.spawn("worker", serve, 1000);
  |                                  ^^^^^
  | = help: start it on the peer from `Peer.compute`, whose function spawns it and answers an adapted address of a type that crosses, or keep the address of a socket on this node and send the process values that cross
```

### `node-bound-value`: A compute whose function answers a value bound to its node (§3.11)

```ernest-rejected
fn adder() : Unit = {
    let _ = Peer.computeAnywhere(fn() = fn(n : Int) = n + 1, 1000);
    Unit
}
```

```console
$ ern build example.ern
example.ern:2:34: [node-bound-value] Peer.computeAnywhere answers a value of type (Int) -> Int, which is bound to its node, since it holds a function
1 | fn adder() : Unit = {
2 |     let _ = Peer.computeAnywhere(fn() = fn(n : Int) = n + 1, 1000);
  |                                  ^^^^^^^^^^^^^^^^^^^^^^^^^^
  | = help: answer a value that crosses, from which this node builds what it needs
```

### `crossing-type-variable`: A compute whose function's result type holds a type variable (§3.11, §3.9)

```ernest-rejected
fn empties() : Unit = {
    let _ = Peer.compute("worker", fn() = [], 1000);
    Unit
}
```

```console
$ ern build example.ern
example.ern:2:36: [crossing-type-variable] Peer.compute answers a value of type List(a), which holds a type variable, so whether it crosses is not known here
1 | fn empties() : Unit = {
2 |     let _ = Peer.compute("worker", fn() = [], 1000);
  |                                    ^^^^^^^^^
  | = help: give the function its result type, `fn() : List(...) = ...`: the value crosses back to this node, and its type is known whole by the end of the definition the compute is written in
```

### `node-bound-value`: A compute's process whose mailbox type is bound to its node (§3.11)

```ernest-rejected
type Msg = Run(Address(Tcp.SocketMsg))

fn serve() : Int receiving Msg =
    receive {
        Run(_) -> serve()
    }

fn start() : Unit = {
    let _ = Peer.compute("worker", serve, 1000);
    Unit
}
```

```console
$ ern build example.ern
example.ern:9:36: [node-bound-value] Peer.compute starts a process whose mailbox type Msg is bound to its node, since it holds the address of a socket
8 | fn start() : Unit = {
9 |     let _ = Peer.compute("worker", serve, 1000);
  |                                    ^^^^^
  | = help: spawn the process in the function the compute runs, which answers an adapted address of a type that crosses, or keep the address of a socket on this node and send the process values that cross
```

### `uncalled-primitive`: `Peer.computeAnywhere` taken as a value (§3.11)

```ernest-rejected
fn computer() : Unit = {
    let run = Peer.computeAnywhere;
    Unit
}
```

```console
$ ern build example.ern
example.ern:2:15: [uncalled-primitive] Peer.computeAnywhere is called where it is named, so that the compiler sees the function it starts
1 | fn computer() : Unit = {
2 |     let run = Peer.computeAnywhere;
  |               ^^^^^^^^^^^^^^^^^^^^
  | = help: call it: `Peer.computeAnywhere(fn() = ..., ms)`
```

### `uncalled-primitive`: `Code.running` taken as a value (§3.11)

```ernest-rejected
fn lister() : Unit = {
    let list = Code.running;
    Unit
}
```

```console
$ ern build example.ern
example.ern:2:16: [uncalled-primitive] Code.running is called where it is named, so that the compiler sees the declaration it names
1 | fn lister() : Unit = {
2 |     let list = Code.running;
  |                ^^^^^^^^^^^^
  | = help: call it: `Code.running(f)`, `f` a top-level `fn`
```

## The processes running a function (report Appendix E.28)

### `running-non-declaration`: `Code.running` of a local (Appendix E.28)

```ernest-rejected
type Msg = Stop

fn loop() : Unit receiving Msg =
    receive {
        Stop -> Unit
    }

fn stopAll() : Unit = {
    let f = loop;
    List.forEach(Code.running(f), fn(process) = send(process, Stop))
}
```

```console
$ ern build example.ern
example.ern:10:31: [running-non-declaration] Code.running lists the processes that run a declaration, and f is a local, whose function is no declaration
 9 |     let f = loop;
10 |     List.forEach(Code.running(f), fn(process) = send(process, Stop))
   |                               ^
   | = help: name a top-level `fn` of this program whose result type is Unit or a variable that stands nowhere else in its type
```

### `running-non-declaration`: `Code.running` of a lambda (Appendix E.28)

```ernest-rejected
fn listed() : Int =
    List.size(Code.running(fn() = Unit))
```

```console
$ ern build example.ern
example.ern:2:28: [running-non-declaration] Code.running lists the processes that run a declaration, and a lambda is no declaration
1 | fn listed() : Int =
2 |     List.size(Code.running(fn() = Unit))
  |                            ^^^^^^^^^^^
  | = help: declare the function with `fn` at the top level and name it
```

### `running-non-declaration`: `Code.running` of a top-level `let` (Appendix E.28)

```ernest-rejected
let loop : () -> Unit = fn() = Unit

fn listed() : Int =
    List.size(Code.running(loop))
```

```console
$ ern build example.ern
example.ern:4:28: [running-non-declaration] Code.running lists the processes that run a declaration, and loop is a top-level `let`, whose value is no declaration
3 | fn listed() : Int =
4 |     List.size(Code.running(loop))
  |                            ^^^^
  | = help: declare loop with `fn` and name it, `Code.running(loop)`
```

### `running-non-declaration`: `Code.running` of a foreign declaration (Appendix E.28)

```ernest-rejected
foreign fn waits() : Unit = "erlang:yield/0"

fn listed() : Int =
    List.size(Code.running(waits))
```

```console
$ ern build example.ern
example.ern:4:28: [running-non-declaration] Code.running lists the processes that run a declaration, and waits is a foreign declaration, which has no hash
3 | fn listed() : Int =
4 |     List.size(Code.running(waits))
  |                            ^^^^^
  | = help: declare a top-level `fn` that calls waits, and name it
```

### `running-non-declaration`: `Code.running` of the prelude's function (Appendix E.28)

```ernest-rejected
fn listed() : Int =
    List.size(Code.running(spawn))
```

```console
$ ern build example.ern
example.ern:2:28: [running-non-declaration] Code.running lists the processes that run a declaration, and spawn is the prelude's, which no module declares
1 | fn listed() : Int =
2 |     List.size(Code.running(spawn))
  |                            ^^^^^
  | = help: name a top-level `fn` of this program whose result type is Unit or a variable that stands nowhere else in its type
```

### `running-result-type`: `Code.running` of a function whose result type is not `Unit` (Appendix E.28)

```ernest-rejected
fn total() : Int receiving Int =
    receive {
        n -> n
    }

fn listed() : Int =
    List.size(Code.running(total))
```

```console
$ ern build example.ern
example.ern:7:28: [running-result-type] Code.running lists the processes that run total, whose result type is Int, neither Unit nor a type variable
6 | fn listed() : Int =
7 |     List.size(Code.running(total))
  |                            ^^^^^
  | = help: name the function the processes run, a top-level `fn` whose result type is Unit or a variable that stands nowhere else in its type
```

### `running-mailbox-variable`: `Code.running` of a function whose mailbox type holds a type variable (Appendix E.28)

```ernest-rejected
fn hold(value : a) : Unit receiving List(a) =
    receive {
        _ -> Unit
    }

fn listed() : Int =
    List.size(Code.running(hold))
```

```console
$ ern build example.ern
example.ern:7:28: [running-mailbox-variable] Code.running lists the processes that run hold, whose mailbox type List(a) holds a type variable
6 | fn listed() : Int =
7 |     List.size(Code.running(hold))
  |                            ^^^^
  | = help: give hold its mailbox type, `fn hold(...) : Unit receiving Msg = ...`: every process listed has it
```
