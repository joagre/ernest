# Changes

Each release's note, newest first, from 0.7.0 on. The next release's note stands first while it is written. A note says what the release is, what a program written for the release before changes, and each change in one line naming the section where it is read.

## 0.16.1, 2026-12-25

Ernest 0.16.1 is a patch of 0.16.0, for what the first projects met. A fault's line names its process as `Io.show` writes it, so that the processes of one spawn site are told apart. A package's manual page names the package and its version, and `ern install` names the packages installed. `ern build` says which release a manifest's `ernest` should name.

A program's module that hides a library is refused where a module from `--load-path` uses that library, in a build, a run, a test and the shell. The compiler helps with a conversion, a `use` and `List.flatten`. `Io.show` escapes each format character, U+200B and U+FEFF among them. `Markdown.parse` begins a table under a paragraph's line, as GitHub does. A TLS file holding a block the host cannot decode is refused in words.

A program written for 0.16.0 is built again, since `ern run`, `ern test`, `ern shell` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.16.1 and one of 0.16.0 connect, as two patches of one minor do. A program's module at a library module's namespace takes another name where a module from `--load-path` uses that library. A root package's `ernest` names at least the release that each named package's `ernest` names. A package installed from a directory has each file beneath its top readable by every user. A peer whose name in `ernest.conf` holds a format character takes another name.

A match on `Left(Invalid)` from `Fs`, `Code.load` or `Os.start` for a name too long becomes one on `Left(Other("file name too long"))`. A test of `Io.show`'s text of a string holding a format character, U+200D in an emoji among them, expects its escape. `Json.RepeatedMember`'s `at` and `errorText` name the name's second appearance. `Markdown.parse` answers a table under a paragraph's line where it answered the paragraph. `ern install` with no argument writes a line on standard error with status 0. A test of a fault's line expects the process before its spawn site, `the process <process.84> of Counter.worker:23 faulted`.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.16.0 is the report's diff, `git diff v0.16.0 v0.16.1 -- report/`.

What changed:

### The toolchain and the shell

- A fault's line, `ern run`'s and the shell's, naming the process as `Io.show` writes it before its spawn site, `the process <process.84> of Counter.worker:23 faulted: division by zero`, so that the processes of one spawn site are told apart and the faults of one restarting process show one number, where it read `the process of Counter.worker:23 faulted: division by zero`: §11.2.
- The shell, `ern unpack`, `ern install` and `ern uninstall` writing the host's reason for a file as `Io.errorText` writes it, as every other job does, `file name too long` for a name longer than the host holds, `invalid argument` for a path the host cannot take and `timed out` for a file call past its time, where they wrote `the path is not one the host can take` for the first two and `the file system did not answer` for the third: §11.2, Appendix E.1.
- An unknown `X.toT`, where the namespace `T` exports `fromX`, helped with that conversion, ``help: the conversion from Option to Either is `Either.fromOption` ``, as an unknown `T.fromX` is helped toward `X.toT`, where it had no help or the nearest name's: §11.5.
- An unknown type that is a `use`'s last segment, where the `use`'s target also names a type, `Window` under `use Epx.Window`, helped with ``help: write `Epx.Window`; the `use` names the module``, where it had no help or the nearest name's, `Ordering` for `Order`. The help is given only where the module or the `use`'s target names something else of `Epx`: §11.5.
- A help that writes a `use` naming the module and no name under it, ``write `use Shop.Order`, and `Order` then names it``, where it named the name written, `Order.parse`. It writes no `use` the writer cannot reach, and at the prompt it writes the `:load` first where `:load` would load the module: §11.5.
- A package written for an earlier `ern` whose module does not compile, its line ending with what the program can do, `; name a later release of epx`, where it named nothing to do. An installed package's line ends `; install a later release of http`: §11.9.
- A package's manual page naming the package and its version in its footer, `epx 0.7.0`, where it named Ernest's release, `Ernest 0.16.0`. `ern doc --man` reads the root package's `VERSION` for it, and a named package's `.erc` names its own, `leaf 1.2.0`. A page whose footer would differ is written again, and `ern install` names the version installed: §11.4, §11.9.
- A program's module that hides a library refused where a module from `--load-path` depends on the library's, where `ern build` passed or said `module cycle: Crypto, Leaf`. The refusal names that module, `crypto.ern: Crypto hides the library Crypto, which the module Leaf names; give crypto another name`. `ern run`, `ern test` and the shell refuse such a module so, whatever it exports, where they said `build Leaf again`, which no build mends, or ran it where it exported the library's functions. A run names the first module it takes that depends on the library's, where it could name a package it did not take: §11.1, §11.2.
- `ern install` with no argument naming each installed package and its version in its last line, `ern install: epx 0.7.0 and libsodium 0.2.0 are installed`, where no job named them: §11.9.
- An unknown `List.flatten` or `List.concat` helped with ``help: `List.flatMap(xss, fn(xs) = xs)` joins a list of lists, and `xs <> ys` two lists``, where a job had no help and the shell named `:browse List`: §11.5.
- `ern build` refusing a root package's `ernest` earlier than the latest a named package's names, where it built with no word. One line names the first package of that release, `ern build: package.conf: written for ern from 0.15.0, and matrix 0.4.0 from 0.16.0; write "ernest": "0.16.0"`: §11.9.
- A module found nowhere at or under the namespace of an installed package that the project does not name refused with its cause, where the refusal ended `on the load path`. It ends `; matrix 0.4.0 is installed, and a package reads only what package.conf names`, in `ern build`, `ern doc`, `ern run`, `ern test` and the shell: §11.9, §11.5, §11.2.
- A manifest larger than 1 MiB refused as one fault, `ern build: package.conf: larger than 1 MiB`, by `ern format` too, where a job read it whole. A package's `VERSION` longer than 4 KiB is not of its form, and `ern unpack` and `ern install` read no more of an archive's, where they held it whole: §11.9.
- `ern install dir` refusing a file beneath its top that not every user may read, and a directory it copies that not every user may read and enter, where it published each. The line is `ern install: /home/ada/src/epx/priv/key.pem may not be read by every user`, and a directory's `ern install: /home/ada/src/epx/priv may not be read and entered by every user`: §11.9.
- `ern install dir` refusing a `VERSION` it cannot read, or one neither a directory nor a regular file, in one line, `ern install: /home/ada/src/epx/VERSION: permission denied`, where it also said the file was not of its form: §11.9.
- A module's refusals of first segments found nowhere listing the source root and the load path once, where each refusal listed them. Beside a load path of 1,000 modules, 250 such refusals take 0.28 s, where they took 11.7 s: §11.5.
- A `foreign fn` whose module's name holds a control character or one above U+00FF, or only spaces and soft hyphens, refused at its string as `malformed-implementation`, where `ern build` ended in an internal error. The help is ``the host takes a module's name of Latin-1 characters, and no control character``, or ``the host takes a module's name with a visible character``: §8.4.
- A peer's name in `ernest.conf` holding a format character, U+200B or U+FEFF among them, refused, where only a bidirectional control was, so that a printed process shows the whole name. The line is `ernest.conf: a peer's name holds a format character or a separator: "sto\u200Bre"`: §12.5.
- The shell's `:load`, `:browse`, `:doc` and `:forget` writing a control character or a bidirectional control in the name typed in Ernest's escape, `no documentation for a\u{1B}b`, where each wrote it as it stood: §11, §11.2.

### The library

- A path with a name longer than the host holds, or longer as a whole, answered by `Fs`, `Code.load` and `Os.start` with `Left(Other("file name too long"))`, the host's words, where it was `Left(Invalid)`, and the text `Os.start` and `Tcp.listenTls` answer for such a directory or file ending `file name too long`, where it ended `invalid argument`: Appendix E.1, E.17, E.18, E.23, E.28.
- `Tcp.listenTls` given a key's file whose `ENCRYPTED PRIVATE KEY` block holds no encrypted key answering `Left(Other("key.pem: not a key"))`, where it answered the host's raise, which named no file and could hold the key. A certificate's file holding such a block after its certificate answers `cert.pem: no certificate`: Appendix E.18.
- `Tcp.connectTls` given a file of certificates that holds such a block after its certificate answering `Left(Other("ca.pem: no certificate"))` before the dial, where it answered the host's term, which could hold the key. So does any file of certificates whose text the host cannot decode: Appendix E.18.
- `Json.RepeatedMember`'s `at` placed at the `"` that opens the name's second appearance, and `errorText` writing `the member "port" named again at line 4, column 3`, where both named the object's `{`. A repeat at a text's top level read `named twice in the object at line 1, column 1`: Appendix G.6.
- `List.flatMap`'s page joining a list of lists, `List.flatMap([[1], [2, 3]], fn(xs) = xs)`: `List`'s manual page, §11.4.
- `Markdown.parse` beginning a table at a paragraph's line that a delimiter row follows, the paragraph ending before it, as GitHub draws it, where the table's lines were the paragraph's text. `Markdown.located` gives the table that line's number: Appendix G.2.
- `Io.show` writing each format character, Unicode's category Cf, as its escape, `"a\u{FEFF}b"`, where it wrote U+FEFF, U+200B and U+00AD as themselves, which the eye does not see. `Json.errorText` writes one so, `unexpected '\u{FEFF}' at line 1, column 1`. A path or a value a job's line quotes escapes one too, `a\xEF\xBB\xBFb.ern` and `"\uFEFF"`, and `illegal character` names one by its code point, `illegal character U+FEFF`. The shell's own lines, and a path or a word that `ern unpack`, `ern install` and `ern uninstall` write, hold one that is no bidirectional control as before: §2.1, §11, Appendix E.1.

### The guides

- The style guide saying that an exported declaration's doc example counts only its own sites for a `use`, since it is a module of its own: `guide/style.md`.
- The language guide's §8.7 giving `Bytes.slice`'s arguments, whose third is an end index and not a length, and its §9.2 saying that `ern test` and `ern shell` take `--load-path`, `--libs-dir` and `--package-dir` as `ern run` does: `guide/language.md`.

## 0.16.0, 2026-12-23

Ernest 0.16.0 is the release of `use`. `use Libsodium.SecretBox` before a module's first declaration lets `SecretBox.seal` name `Libsodium.SecretBox.seal` throughout the module, and a `use` at the prompt does the same for the session. `type`, `export`, `abstract` and `foreign` are reserved again, seventeen words in all, and no line break in a module decides what code means. A module's documentation is written `//!`. A `foreign fn` names a host function as Erlang writes it, `'Elixir.String':'valid?'/1` among them.

A TLS listener that cannot read or decode its key or certificate says so in words, where its answer or the host's report could hold the key. The compiler and the shell help with habits brought from other languages, `import`, `pub`, `Nil` and `xs[0]` among them. The site gains a page of packages and a page for each example. Three examples are new: the dining philosophers, the Mandelbrot set computed on peers, and a store sharded over peers that never saw its code.

A program written for 0.15.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote, and `ern build` and `ern doc` a dependency that another build wrote. A node of 0.16.0 and one of 0.15.0 do not connect, as two minor releases never do. A variable, a parameter, a field or a function named `type`, `export`, `abstract` or `foreign` takes another name, `kind` for `type`. A module's doc block is written `//!` where it was `///`, since a `///` block first in its file now documents the first declaration, and is refused where it holds a heading of level two.

A match on `Json.UnexpectedByte(=byte, =at)` becomes one on `Json.UnexpectedCharacter(=char, =at)`, and a `Json.RepeatedMember(name = n)` that a program builds takes the object's position too, `Json.RepeatedMember(name = n, at = p)`. `Io.errorText(Io.NotFound)` reads `no such file or directory`, where it read `not found`. A doc example whose body follows a `fn` or a `let` may take a `;` between them, as `ern test` says where it does. Its modules are formatted again, since `ern format` lays a few forms out anew, a block that opens a call's arguments among them. `ern format --check` now writes what it finds on standard error.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.15.0 is the report's diff, `git diff v0.15.0 v0.16.0 -- report/`.

What changed:

### The language and the report

- `use Libsodium.SecretBox` before a module's first declaration, the target's last segment then naming it throughout the module, `SecretBox.seal` for `Libsodium.SecretBox.seal`, where a module that no namespace around the writer holds was named whole at every site; a `use` that shortens nothing, `use-shortens-nothing`, one whose target is a type, an alias or a constructor, `use-of-declaration`, one whose target another module keeps private, `private-name`, one under `Ernest`, `toolchain-namespace`, and two of one last segment, `duplicate-use`, refused; under a `use` the whole name refused as longer than its shortest form, with the help ``write `SecretBox.seal` ``; and `import`, `open` and `alias` before a nested module's name refused with the help that writes the `use`, ``there is no `import`: write `use Libsodium.SecretBox`, and `SecretBox` then names it``, where `import` and `open` said only that there is none: §4.2, §11.5, Appendix A, Appendix I.
- The helps of a `use`: a target that names a type, an alias or a constructor helped with the name that names it there, ``write `use Libsodium.SecretBox`, and `SecretBox.Key` then names it``, or `` `Box.Key` names it`` under a `use` that gives it; a target whose first segment is another `use`'s last with ``write `use Net.Http.Client` ``; a name unknown under a target with the nearest name the target exports before the way to the module the `use` hides, ``the nearest name Libsodium.Box exports is `Box.opened`; write `Top.Box.open` to reach Top.Box``; and a first segment found nowhere that one module reaches as its last with ``write `use Shop.Order`, and `Order.parse` then names it``: §4.2, §11.5.
- A lowercase name after a module's `use`, `use shop.order`, given the help ``a `use` names a module, whose name begins with an uppercase letter, as in `use Shop.Order` ``, where it had the help of Gleam's `use`, and a string after `use` at the prompt, `use "main.ern"`, the help ``a module is loaded with `:load`, as in `:load Main` ``: §4.2, §11.5.
- `type`, `export`, `abstract` and `foreign` reserved again, seventeen words in all, so that none names a variable, a parameter, a field or a function, a field `type` among them, which takes another name such as `kind`, where each was a name wherever no declaration began: §2.4.
- No line break deciding what code means: the token after a `.` read on any line, `config.` and then `port` selecting `config.port`, where one on a later line was refused, and `type`, `abstract`, `foreign` or `export` after an expression beginning a declaration wherever it stands, where it did only as the first token of its line: §2.1, Appendix A.
- The helps of a closing `.`, a misplaced `use`, a missing `|` and a declaration's word in a block chosen by the tokens, so that `match x { 1 -> 10 2 -> 20 }` on one line has the help of a missing `|`, where it had the help for a call there and the one for clauses on two lines, and a type name after a `.` that follows a call, `Io.println("a").` and then `Io.println("b")`, has the closing `.`'s: §11.5.
- A module's documentation written `//!`, on lines before its first `use` and declaration, and the `///` lines before a declaration one doc block across the blank lines and comments among them, so that a `///` block first in a file documents the first declaration, where a blank line after it gave it to the module and a blank line between a doc block and its declaration was refused; a `//!` anywhere else refused as `detached-doc-block`: §2.2.
- A `//!` in an input at the prompt or a doc example refused with the help ``an input and an example have no module doc block; a comment is written `//` ``; a `///` block first in its file, refused before a `use` or for a heading of level two, given the help ``a module's doc block is written with `//!` ``; and a doc block after `export`, `abstract` or `foreign`, or inside a doc example's declarations or body, refused as `detached-doc-block`, where it was refused as an unexpected token: §2.2, §11.4, §11.5.
- A `foreign fn`'s implementation naming its module and function as Erlang writes an atom, bare or between single quotes with Erlang's escapes, `'Elixir.String':'valid?'/1` and `erlang:'div'/2`, where a name Erlang quotes was refused as `malformed-implementation` however it was written; white space taken only inside quotes, as part of the name; an operator bare only where `erlang` exports it, `erlang:+/2`, where any one to three operator characters were taken, `erlang:+++/2` among them; and the help of `malformed-implementation` saying how each is written, ``write the host's module and function and the arity 1, as `module:function/1`, each as Erlang writes an atom``: §8.4.

### The toolchain and the shell

- The shell reading a `use` at the prompt, which names its target in that input's declarations and in every later input, a later `use` of its last segment replacing it; `:bindings` listing the session's `use`s; `:forget SecretBox` forgetting one, and the `:forget` of every declaration forgetting them too, and `:forget` of a name under which the session holds nothing refused as `the session holds nothing under the name Box`, where it said `the session declares no Box`; `:browse`, `:doc` and completion reading a first segment through them; and `:browse Net`, where `Net` is no module's namespace, listing the modules in scope under it, where it answered `no module Net is in scope`: §11.2.
- Under the session's `use`s, a name the shell writes, in a type, the lines of `:browse` given a name, `:doc`'s heading and declaration and the call's brief, written in the session's names, `Box.open` under `use Libsodium.Box`; `:browse` alone leaving out a module a `use` hides; a `use` of a module not in scope refused as `no module Greet is in scope`, with the `:load` that puts it there; that `:load` given before the help of a module a `use` hides, and the help under an input's own `use` a module's, ``drop the `use` to reach the root's Box``; and `:load Box.Sub` under `use Libsodium.Box` ending `; :load takes a name whole, :load Libsodium.Box.Sub`: §11.2.
- `ern format` writing a module's `use`s one to a line, in the order written, with no blank line among them and one after the last, and a private declaration's doc example that writes a `use` refused as ``a `use` stands in no example of a private declaration``, with the help ``an example of a private declaration has its module's `use`s``: §11.6, §11.2.
- The Emacs mode painting `use` as a word before its target, on its line or the next, and as a name elsewhere, `let use = 1`, and keeping in its column the line after a `let` whose value follows a block comment, and the line after an operator that a block comment and then a line comment follow, where a reindent moved each: §2.4, §11.6.
- `ern test` reading a doc example by its tokens, its `use`s and declarations and then its body, which begins at the first statement that begins no declaration, where a blank line ended its declarations; a body that opens with `(` or `-` straight after a `fn` or a `let` takes a `;` after it, an example with no body is refused with the help ``write the body after the declarations, and end a `fn` or a `let` before it with `;` ``, an unfinished body is refused at its own end, a `let` before the body that binds a pattern or binds with `<-` is refused with the help ``end the `let` with `;`, and the example's body begins at it``, and an example that begins `use =` or `use !` has the help that token has at the prompt: §11.2, §11.5.
- A doc example's failed line writing the diagnostic's help after its message and `; ` wherever it has one, where it wrote one only to qualify a name the module exports: §11.2.
- A call given an argument whose callee is a call that answers `Unit`, the shape a missing `;` makes before a line that opens with `(`, and an operator's mismatch where its left operand is of type `Unit`, given the help ``statements are separated by `;` ``, and a field selected of an expression of type `Unit` the help ``nothing ends with `.`, and statements are separated by `;` ``: §11.5.
- Helps for another language's habits: `pub` before a declaration, ``a declaration is exported with `export`, as `export fn` ``, and at the prompt ``there is no `pub`, and a declaration at the prompt is written without it``; `export opaque type`; `type Msg { ... }`; `use Shop.Order as O`; `use Shop.Order.{parse}`; `let #(x, y) = p` at a module's top level; `xs[0]`; a comprehension, `[f(x) || x <- xs]`; `Nil`, ``there is no `Nil`: the value that says nothing is `Unit`, and an empty list is `[]` ``; `panic`, ``a fault is written `fault("...")` ``; an `Address` where a `Process` is expected, ``write `Process.fromAddress(asker)` ``; and `fn(x) -> x`'s help written ``as in `fn(x) : Int = x + 1` ``, where it read as the fix: §11.5.
- A `receive` whose message type is not determined, in an input at the prompt or a doc example's body, naming no function and given the annotation's help, and a requirement no variable can name given the prompt's help in an example's body too, where each named `$input` or the function the example is compiled into: §4.8, §4.9.
- `ern format` taking out the blank lines among a doc block's lines, which now join one block, setting a comment above a doc block one blank line apart from it and one between a doc block and what it documents with no blank line, and laying out a doc example as `ern test` reads one, its `use`s, its declarations and then its body, where it left an example with declarations and a body as written: §11.6, §11.2.
- `ern format` keeping a first item that opens a brace on its bracket's line where the items after it fit after its closing brace, `spawnMonitored(fn() = {`, the block's lines a step in from the statement, then `}, fn(down) = Ended(down))`, where it laid the bracket one item a line and the block a step in from the column after the parenthesis: §11.6.
- The Emacs mode and the site's code painting `type`, `export`, `abstract` and `foreign` as reserved words wherever they stand, and `//!` as a doc comment: §2.4, §2.2.
- `ern install` and `ern uninstall` ending the line of an installed package written for a later release than the running `ern` with the command that removes it, `ern install: leaf 1.0.0 is written for ern from 0.15.0, and this is ern 0.14.2; ern uninstall leaf`, but for the package the job entered, where the line named no way out: §11.9.
- `ern format` started in a directory whose manifest names a later release than the running `ern` refusing it, as the other jobs do, `ern format: package.conf: written for ern from 0.17.0, and this is ern 0.16.0`, whatever paths it is given, where it laid the modules out in the older `ern`'s layout; it reads nothing else of the manifest: §11.9.
- `ern format --check` saying each module not in the layout on standard error with the command that lays it out, `ern format: src/main.ern: not in the layout; ern format src/main.ern lays it out`, and writing nothing to standard output, where it wrote the module's path alone there: §11.6.
- Each message that says a module depends on another saying that it names it, `no module Util, which Main names, on the load path` and `Main is not compiled, since it names Util, which failed`, where each said `which Main uses` and `since it uses Util`, which now read as a `use`; and a build that misses a module only another module's interface names saying `which A names` of that module, where it named the module being built: §11.1, §11.2.
- A qualified name that names nothing under a module, `App.Modles.User.one()` for `App.Models`, refused as the unknown name it is, where the build took the module before it, `App`, for a dependency and said `module cycle: App, App.Handler` and compiled nothing, or that the module was not compiled, since it named one that failed: §11.1, §4.2.
- A named package linked as `lib/leaf` at another version than its entry's refused with the edit that builds it, `the entry for leaf says 1.2.0, and lib/leaf holds 1.3.0; change the entry to 1.3.0 to build the link`, where it named `ern unpack`, which refuses while the link stands: §11.9.
- A compiled module at a named package's namespace, found under a root that only a `--load-path` adds, refused with leaving the option out first, `leave out --load-path /home/ada/src/epx/build, give epx another name, or start the job in a directory that holds a package.conf`, where it named only a rename: §11.9.
- `ern install` given a word that begins with `https://` or `http://`, the scheme in either case, refused as it was given with what to do, `ern install: https://example.org/epx/epx-0.3.0.tar.gz: ern install reads no network; download the archive and name the file`, where it was taken for a path, `https:/example.org/epx/epx-0.3.0.tar.gz: no such file or directory`: §11.9.
- The host's warning of a module whose `on_load` function failed written unless it repeats the last one written of that module, and, where the function raised, the host's report of the process that ran it not written, but where the function raised beneath as many frames as the host keeps, where a run wrote each at the unit's load and at every call: §11, §12.3.
- An attach that no connection answers saying `ern shell: the peer foo is unreachable, or refused this node's key or its floor`, where it named the key alone, though a node on another floor refuses the shell too: §11.2, §12.5.
- A program in a directory `matrix` or `matrix-demo` finding the `priv` of the package `matrix`, where `code:priv_dir(matrix)` answered a `priv` beside the program: a load path directory not named `ebin` gives up its name to an `ebin` that has it, and the root package's own `ebin` to a named package's; and a program's application `json`, `time` or `uri`, each a name of the toolchain's libraries, finding its own `priv`, where Ernest's own tree was looked in: §11.2, §11.9.
- `ern run`, `ern test` and `ern shell` refusing an application that an option, `--libs-dir` or a `--load-path` directory named `ebin`, and a named package both hold, `ern run: erl/epx, under --libs-dir, and the named package lib/epx both hold the application epx, and the host loads one`, where the option's was loaded in the package's place without a word: §11.9.
- `Enter` taking another line after an input whose last token is a `.`, `q.` and `Io.`, as after `1 +`, where it ran the input and the input was refused: §11.2.
- A `let` with `<-` at the prompt giving a spawned function's mailbox type that nothing fixed `Never`, as a `let` with `=` does, `let far <- Peer.spawn("foo", fn() = Unit, 2000)` among them, where it was refused as not determined or as `crossing-type-variable`: §11.2, §6.2.
- A `let` at the prompt whose pattern is not a name, or that has `<-`, refused where its syntax error stands, `let #(x, y) = #(1 2)` at the `2`, where it was refused at the pattern or at the `<-`: §11.2, §11.5.
- `ern test` of a directory heading a module's run by its file's path too, between parentheses after its name, where another `.erc` under the directory holds a module of that name, `Board (build/board.erc)`, where two runs of one name were headed alike: §11.2.
- `ern config --peer-dir` given a peer whose name is listed already saying what to do, `a/ernest.conf: a peer is named "foo" already; edit its entry there, or remove it and list foo again`: §11.3.

### The library

- `Json.UnexpectedCharacter(char : Char, at : Position)`, the whole character the text holds where it cannot stand, where it was `Json.UnexpectedByte(byte : Int, at : Position)`, the character's first byte, and `Json.errorText` writing it as `Io.show` writes a `Char`, `unexpected '“' at line 1, column 2` and `unexpected '<' at line 1, column 1`, where it wrote ``unexpected `<` `` for printable ASCII and `byte 0xE2` for any other byte: Appendix G.6.
- A number the host cannot hold quoted by `Json.parse` as the text writes it, ``unexpected `1e999` at line 1, column 2``, where it was the host's spelling, `1.0e999`: Appendix G.6.
- `Json.errorText` cutting a sequence or a member's name longer than 40 code points to its first 40 and `…`, where it wrote each whole, so that a far end's million digits made a line of a million characters: Appendix G.6.
- `Json.parse` quoting a high surrogate's escape alone where an escape that is no low one's follows it, ``unexpected `\ud800` at line 1, column 2`` for `"\ud800\u0041"`, where it quoted the two, `\ud800\u0041`: Appendix G.6.
- `Json.RepeatedMember(name : String, at : Position)`, the position of the `{` of the object that names the member twice, `the member "p" named twice in the object at line 1, column 23`, where it had no position: Appendix G.6.
- `Json.parse` passing over a byte-order mark at the text's start and counting positions from the character after it, where it refused the text as `unexpected byte 0xEF at line 1, column 1`: Appendix G.6.
- `NotLoaded`'s text writing a host module and function as the host writes them, quoted where the host quotes an atom, `the module 'Elixir.Foo', which M.f calls, is not here` and `has no function 'valid?'/1 here`, as a fault's cause names them, where it wrote each bare: Appendix E.27.
- `Fs.readAt` and `Fs.statOpen` given an address of the caller's own and 0 milliseconds faulting with `callee is the caller`, as `Address.call`, `Tcp` and `Os` do, where they answered `Left(Timeout)`: §6.6.
- `Io.errorText(Io.NotFound)` reading `no such file or directory`, the host's own words and those of the toolchain's refusals, where it read `not found`, which for a file written into a missing directory said that the file had to be there: Appendix E.1.
- A TLS listener whose certificate or key file the host reads again and then cannot read or refuses failing each handshake with what `listenTls` answers for the file, `Left(Other("key.pem: permission denied"))`, a key encrypted with a password and a key of a kind the host does not take among them, `key.pem: not a key`, a read or write of the socket `accept` answered answering it, where each answered `Left(Closed)`, and a key's file never with the host's term, which could hold the key: Appendix E.18.
- The host's reports of its process of a TLS connection not written where a reread key or certificate the host cannot decode ends the process as it begins, where a run wrote them on standard error, an X25519 key's holding the whole key, and the `accept` waiting answering the socket, where it never answered: §11, Appendix E.18.
- The first read or write given after a socket's handshake has failed, where none waited on it, answering the handshake's failure, `Left(Other(text))`, and later ones `Left(Closed)`, where it answered `Left(Closed)` whenever the socket had learned of the failure first: Appendix E.18.
- `listenTls` given a key's file whose key does not decode answering `key.pem: not a key`, where it answered the host's word, `key.pem: wrong_password`; and given a file whose text the host's decoder raises at, a block that says it is encrypted and is not among them, answering `key.pem: not a key` or `cert.pem: no certificate`, where it answered the raise, which held the key and named no file: Appendix E.18.
- `listenTls` writing a file's name that holds a letter beyond ASCII as it was given in the answer for a file the host refuses, `clé.key: not one key`, where it wrote each byte of the name as a letter, `clÃ©.key`: Appendix E.18.
- `listenTls`'s answer for a file it cannot read, and `Os.start`'s for a working directory it cannot enter, writing `Io.errorText`'s words, `cert.pem: no such file or directory` and `build: the wrong kind of file`, where each wrote the constructor, `cert.pem: NotFound`: Appendix E.18, Appendix E.23.
- `Peer.utilization`'s answer held by the node that asked, as a telling is, with the interval the answer carries, before the call answers, so that a `Peer.computeAnywhere` right after asking each peer can pick one, where only a telling was held and a pick made at once could find none and answer `Left(Unreachable)`: Appendix E.27, §12.6.

### The guides

- The language guide's §7.1 teaching `use`, its `main.ern` naming `Shop.Order` through one, and the style guide's rule that a file writes a `use` for a nested module it names at more than one site, and one it names once whole: `guide/language.md`, `guide/style.md`.
- Ernest code on the site linking a qualified name through its block's own `use`s, `SecretBox.seal` under `use Libsodium.SecretBox` to the declaration of `Libsodium.SecretBox.seal`: §4.2, `site/`.
- The language guide naming seventeen reserved words and five read by position, saying that a field for JSON's `type` takes another name, writing a module's documentation `//!`, and saying where a doc example's body begins: `guide/language.md`, `guide/style.md`.
- The language guide's §9.6 saying how a package is worked on beside its program: its checkout linked as `lib/leaf`, its entry the checkout's version with no `url` or `sha256`, and the program's build writing the checkout's `build`: `guide/language.md`.
- The language guide's §9.6 saying how a package is released: its version committed and tagged, its archive made from the tag by `git archive` under the package's own name, since `ern unpack` refuses the archive GitHub makes of a tag, and never replaced once it is published: `guide/language.md`.
- The site's page of projects becomes Packages, at `/packages/` and in the header, where it was reached from the footer: each package with its version, the least Ernest it is written for, the packages it needs, the platform of its compiled C, its license, a link to its archive and a button that copies its entry of `package.conf`, with the steps that take a package into a project and those that begin one of your own; the packages' module pages under `/packages/` too; and the homepage leading to Install after the tour, the guide and the examples: §11.9, `site/packages.md`.
- The site on a phone showing a page's title first, its contents list folded until it is tapped, and no page wider than the screen; and a module's long name breaking after a dot, in the lists of modules and in its page's title: §11.4, `site/`.
- The homepage's session showing a send the compiler refuses, `send(far, "five")`, with the shell's refusal, and Try it standing under the opening's text, where it stood under the session; and the carets under what a diagnostic refuses painted in every session and console on the site: §11.5, `site/`.
- The argument for Ernest in six claims: the check of foreign code part of the mailbox's claim, a distribution that needs no trusted network, a deadlock found fourth, a restart that keeps the address fifth, with its cost, and little else, seventeen reserved words and generic code that names what it needs; and saying that no load of a module ends a process, that the shell is an Ernest program whose code crosses to a node of another patch release, and where the soundness argument stands: `guide/why.md`.
- The site's page of the shell saying how the shell is written, with a link to its code, and the footer saying that Ernest programs build and serve the site: §11.2, `site/`.
- Three examples, `philosophers`, the dining philosophers, which end in the deadlock's report on every run, `mandelbrot`, the Mandelbrot set with its rows computed on peers, and `sharded_store`, a store whose shards `Peer.spawnMonitored` starts on peers that never saw its code; `services`' `main` told of the store's restart by a restart monitor, at which it asks the new run what it holds, and of the store's end past its group's limit, at which it says so and ends with status 1; `remote_counter`, `mandelbrot` and `sharded_store` built into `build/` and run from there, `ern run build/mandelbrot.erc`, since a node refuses a root that holds the builds of `upgrade/`, where each was built beside its source; `snake` cutting its status line to its board's width, so that a narrow terminal keeps the board whole; and `lease_broker` gone, its deadlock now `philosophers`' and its restart monitor `services`': `examples/`, `guide/language.md`, §5.4, §6.5.
- The examples on the site: a list at `/examples/`, from `examples/README.md`, and a page for each program, its module's doc block as its text, each run shown as a console, and then its code, where a link written for GitHub to a program now leads; the homepage's Examples door, "Show me programs.", in the Report door's place, and the footer's link; and a link around code underlined below it, so that `file_sync.ern` keeps its underscore: §2.2, `site/`.
- The process that reads standard input for another in the language guide's §5.5, the one that reads a socket in the language guide's §8.8, and `sharded_store`'s, each handing a read by `Address.callForever`, which the other answers once it has taken the read, so that the input waits in its stream and a message waits behind one read at most, where each sent its reads with `send` and a file piped in stood whole in the mailbox: `guide/language.md`, `examples/sharded_store.ern`.

## 0.15.0, 2026-12-20

Ernest 0.15.0 is the release of error codes. Every diagnostic names its code after its place, `main.ern:4:5: [no-equality] ...`, from the 156 the report's Appendix I lists, and a doc example that ends in `// refused: no-equality` expects the toolchain to refuse it with that code, which `ern test` checks. A block's local `fn`s are inferred a group at a time, as a module's definitions are, so a local function may be used at two types. A call to the caller's own process faults at once, where it waited. `Tcp.readLine` reads a socket a line at a time within a limit, and `Json.errorText` writes a `Json.Error` in words.

A program written for 0.14.2 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote, and `ern build` and `ern doc` now refuse a dependency that another build wrote. A node of 0.15.0 and one of 0.14.2 do not connect, as two minor releases never do. A local `fn` whose uses alone gave its parameter a type takes an annotation, as a top-level one does, and a local `fn` that spawns a local function with no mailbox type, used above its declaration, is refused at the send, as at the top level. `Address.call` and `Address.callForever` to the caller's own process fault with `callee is the caller`, where they waited.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.14.2 is the report's diff, `git diff v0.14.2 v0.15.0 -- report/`.

What changed:

### The language and the report

- A block's local `fn`s inferred a group at a time, as a module's definitions are, each group before the first `let` or expression that names one of its `fn`s, at any depth, where each was inferred where it stood with the `fn`s it names below it of one type: `fn both() = #(same(1), same("x")); fn same(x) = x` builds, and so does a starter written above the loop it spawns, where each was refused; a local `fn` whose uses alone gave its parameter a type, `let a = twice(1); fn twice(x) = x + x`, is refused as at the top level, `` annotate the parameter, `x : ...` ``; and a block of 2,000 local `fn`s each naming the next is checked in 63 ms, where one of 400 took 4.4 s: §5.4, §3.9.
- A local `fn` that spawns a local function with no mailbox type, used above it, `let a = start(); send(a, 5)`, refused at the `send` as at the top level, where it built, and a call refused so, at the top level as in a block, gains the help ``give the spawned function its mailbox type with `receiving`, the type of the messages it takes``: §5.4, §6.2.
- A process killed while its native code runs stated to end when that code returns, and a long native call to hold its scheduler until then, killed or not, where the report said that a killed process runs until the runtime interrupts it and nothing of native code: §12.
- `Address.call` and `Address.callForever` to the caller's own process, by `self()` or an address adapted onto it, faulting the caller with `callee is the caller` before the request is made, and a wrap's call to the process it delivers to faulting that process, where `callForever` waited for ever, past any restart a supervisor asked for, and `call` waited out its time and answered `None`, the request left in the caller's mailbox: §6.6.
- Two `fn` declarations of one name in a row whose counts of parameters differ refused as two declarations of one name, `value f is declared twice`, where they were refused as one function written in two clauses, with a help to write one clause whose body is a `match`: §4.5.

### The toolchain and the shell

- A `.erc` whose records are not of the kinds a build writes taken for one another build wrote, refused by `ern build`, `ern doc`, `ern run`, `ern test` and the shell in that build's words, compiled again where it is a source's own, passed over by a node started with `--config-dir`, and answered `Left(Invalid)` by `Code.load`, where each job ended with status 70 and `Code.load` faulted its caller: §11, §11.1, §8.7, Appendix E.28.
- Every diagnostic's first line naming its error code in brackets after its place, `main.ern:4:5: [no-equality] ...`, at the prompt as in a build, and a doc example that does not compile failing with the code, `Stock.changed example 1: failed: 4:5: [reserved-word] ...`, where the line named the place and the message alone; the report's new Appendix I lists the codes: §11.5, §11.2, Appendix I.
- A doc example whose last line is `// refused: c` passing as `refused` where its first diagnostic has the error code `c`, and failing where it compiles, `expected the refusal no-equality, and it compiled`, or where it is refused with another code, so that an example can show a refusal a type promises, where every example that did not compile failed: §11.2.
- A doc example's last line read without the spaces and tabs it ends with, so that `// => 2` followed by a space expects `2`, where `// => v` and `// refused: c` took them as part of the value or the code: §11.2.
- `ern build` and `ern doc` of a directory under which no `.ern` stands saying so, `ern build: src holds no .ern`, with status 0, and `ern format` and `ern format --check` saying it too, and `ern doc` making no `_index.md` and no doc root there, where all three said nothing and `ern doc` wrote an empty `_index.md`; a build's cleanup still removes the `.erc` of a source that is gone, after the line: §11.1, §11.4, §11.6.
- `ern build` and `ern doc` refusing a dependency whose `.erc` another build of `ern` wrote, `no module Greet, which Main uses: lp/greet.erc: compiled by ern 0.14.2, and this is ern 0.15.0; compile Greet first`, with status 1, where they read its interface and went on, and `ern run` then refused the dependency however often the program was built; the refusal ends `; ern build builds it`, or `; ern install builds it` in the installation, where the dependency is a named package's; `--verbose` writes no `read` line for a module it refuses; and `ern doc` of a directory compiling a module whose `.erc` another build wrote, where it read it: §11, §11.1, §11.4.

- A package's `ebin` and `priv` stated to stand as they were built, with no job checking that the host can load them, so that a call into a NIF built for another machine faults as §12.3 says, where the report said nothing of which machines a package's native code serves; the guide's §9.6 says that such a package names them in its README: §11.9.
- A `:` between a bitstring segment's specifiers, `<<head:size(31):bytes, last>>`, refused with the help ``specifiers are joined by `-`, as `size(31)-bytes` ``, every specifier of the segment as written, where each part after the `:` is a whole specifier, and where it had none in a pattern and the help of a module's function in an expression; any other token after a segment's specifiers refused with no help, where it had the help of a token after the segment's value, `a call is written ...` for `<<x:bytes y>>`; and an unknown `Int.parse`, `Int.fromString` or `Int.ofString`, or any `T.fromX` or `T.ofX` where `X` exports `toT`, refused with the help ``the conversion from String to Int is `String.toInt` ``, where it had none, and `String.fromInt` the nearest name, `String.fromList`: §11.5.
- `ern install` of a package's directory copying every regular file at its top whose name begins with no dot and that every user may read, but one named `build`, its `LICENSE` and `THIRD_PARTY_LICENSES` among them, beside `src`, `ebin` and `priv`, and passing over a link or any other directory there, an `ebin` or a `priv` that is a regular file refused as no directory, where it was installed as a file, where it copied `package.conf`, `VERSION`, `src`, `ebin` and `priv` alone, and the install of the package's archive kept the notices the directory's left behind; a `package.conf` there that is a directory refused before anything is copied, `ern install: epx/package.conf: is no regular file`, where it was copied and refused at the build's read under the installation's path: §11.9, §11.

### The library

- `Tcp.readLine(socket, limit, ms)` and `Tcp.readLineForever(socket, limit)`, the bytes through the next line feed as they arrived, a line longer than `limit` in parts of `limit` bytes and the last bytes before a close as a line, where a program joined `Tcp.read`'s pieces and found each line feed itself: Appendix E.18.
- `Json.errorText(error)`, a `Json.Error` in words, ``unexpected `<` at line 1, column 1``, and `the member "port" named twice`, the name written as `Io.show` writes it, which stand after a program's own as `Io.errorText`'s do: Appendix G.6.
- `Os.run` keeping no process of its own while it waits, the program owned by its caller as `start`'s is and killed at the caller's restart or death as before, where `Process.live` listed a process of `Os.run`'s beside the program's; a program whose start crosses the caller's restart belongs to the new run, as `start`'s does, and runs on until the caller next restarts or the program ends: Appendix E.23, E.21.

## 0.14.2, 2026-12-15

Ernest 0.14.2 is a patch of 0.14.1, for jobs and functions whose cost grew faster than their input. A build reads the standard library once, and a directory's build, `ern doc` and the shell's `:load` hold one module's parse at a time, so a build of 2,002 modules peaks at 235 MB, where it peaked at 1,044 MB. `ern test` over a directory loads each module once, so a tree of 497 modules tests in 30 s, where it took 48 s.

A long literal of constants is one value, and `ern format` lays out a long line and a long chain of one operator in time linear in them. `Markdown.parse` and the joins and leaves of a `Supervisor` group take time linear in their input, where it grew with the square. `String.words`, `Io.show`, a failing `Test.equal` and `Map`'s and `Set`'s searches make no list of their input first, and `List`'s builders hold no frame for each element. The site shows the manual pages of Ernest's four projects.

A program written for 0.14.1 builds and runs as before once it is built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.14.2 and one of 0.14.1 connect, as two patches of one minor do. `Markdown.parse` closes emphasis at the nearest run of as many of the same mark still open, and reads a code span, an autolink and a link's text before emphasis, as CommonMark 0.31 does, so a text with a stray mark may render otherwise. `ern install` and `ern uninstall` no longer put their change back for an installed package that does not build and does not use the one changed: the job says that package's line, then that the change was made, and its status is 1. `ern uninstall` also keeps the package out where the build refuses.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.14.1 is the report's diff, `git diff v0.14.1 v0.14.2 -- report/`.

What changed:

### The toolchain and the shell

- A build reading the standard library's files once and checking every module against one prelude environment, where it read all 27 files about five times a module and built the environment again for each module it checked: a build of 100 modules that compiles nothing takes 0.29 s, where it took 0.42 s, and one that compiles them 0.58 s, where it took 1.04 s: §11.1.
- The shell listing only the bytes it shows of a `Bytes` value, where it listed every byte before it cut them to its length: a value of 10 MB at the prompt takes the shell 124 MB, where it took 2.2 GB: §11.2.
- The shell editing and painting once the characters that arrive together from a terminal that brackets no paste, where it edited and painted the whole input at each of them: a paste of 10,000 characters at such a terminal takes 0.1 s, where it took 235 s, and one of 100,000 takes 0.9 s: §11.2.
- A directory's build, `ern doc` of a directory and the shell's load of many sources holding one module's parse at a time, where they held every module's parse until they ended: a build of 2,002 modules peaks at 235 MB, where it peaked at 1,044 MB, and `ern doc` of them at 401 MB, where it took 977 MB; a fresh build and `ern doc` of a large tree take 3 to 18% longer, the host's collector's: §11.1, §11.2, §11.4.
- `ern test` over a directory reading, checking and loading each module once, where each module's run read and loaded again every module it reaches, and `--verbose` saying each module once, as it is read: a tree of 497 modules tests in 30 s, where it took 48 s, and one of 2,002 in 522 s, where it did not end in half an hour; `ern run` of a module that reaches 1,992 others starts in 3.4 s, where it took 4.4 s: §11.2.
- A list or a tuple literal of more than 256 constants compiled as the one value it is, where it was built an element at a time, which the host's compiler folds in time that grows with the square of the elements: a list of 10,000 integers in a function builds in 0.47 s, where it took 8.1 s, and one of 30,000 in 0.68 s, where it took 56 s: §11.1.
- `ern format` laying out a line in time that grows with its length, where it cut each token's text by a walk from the line's start, in time that grew with the line's square: a function on one line of 437 KB is laid out in 0.59 s, where it took 25 s, and a module declaring a type of 16,000 constructors, which its page lays out on one line, builds in 0.66 s, where it took 8.0 s: §11.1, §11.6.
- The checks that a `match` covers its type and that no clause of a `match` or a `receive` is redundant taking time that grows with the clauses, where each clause was judged against every clause before it, each constructor of the type against every clause, and a redundant clause's cover found by judging every run of clauses from the first: a `match` with a clause for each of 16,000 constructors builds in 4.1 s, where it took 14.1 s, one of 16,000 integers in 1.6 s, where it took 5.6 s, and one of 16,000 constructors then `_` is refused in 0.9 s, where it took 75 s: §5.9.
- `ern test` checking a module's doc examples in one environment, seeded once with the interfaces of the modules it reaches in time that grows with them, where each example seeded it again and each interface's namespace was found by a walk of those before it: the 21 hubs of a tree of 2,002 modules, each reaching about 1,560, test in 8.1 s, where they took 16 s, and a module of 50,000 lines and 1,099 examples in 9.2 s, where it took 18 s: §11.2.
- `ern format` and `ern build` walking a long chain of one operator once, where they walked it again at each operand: 32,000 operands of `|>` or `+` lay out in under 0.8 s, where they took 25 s, and a chain of 32,000 `<>` of strings builds in 1.3 s, where it took 3.7 s: §11.1, §11.6.
- `ern install` and `ern uninstall` making their change beside an installed package that does not build and does not use the package changed, saying that package's line and then that the change was made, where they put the change back, so that one package written for an earlier release blocked every install and uninstall of the others; and `ern uninstall` keeping the package out where the build refuses the packages left, saying the build's refusals and then that the package was uninstalled, where it put the package back: §11.9.
- `ern install` of a version too early for an installed package saying what stays, `ern install: foo 0.1.0 needs epx from 0.3.0, and the installed epx 0.3.0 stays`, where it said that the version it had just taken out again is installed: §11.9.
- The shell's `:load` reading each module's compiled form and source once, and the standard library's hash once a job, where it decoded a form's interface up to ten times, read a source up to four times and hashed the library's 27 interfaces at each module it took: a module that reaches 1,561 others loads from its compiled forms in 13.5 s, where it took 20.6 s, and one that reaches 422 in 3.4 s, where it took 5.6 s; a source saved while a load reads it is compiled and recorded from one read: §11.2.
- The shell's print of a `String`, a fault's cause and a case's line under `ern test` written by one walk of the text that takes each run needing no escape whole, where each made a list of every character first: with `Test.equal`'s search below, `ern test` of a failing `Test.equal` of two strings of 10 MB takes 0.85 s and 214 MB, where it took 6.5 to 7.0 s and 5.5 to 5.9 GB: §11.2.
- `ern test`, as a case ends, and the shell's `:load` and `:reload` and `Code.load`, as a load is refused, killing the processes it started together, so that none faults with `callee was killed` for a callee the kill took before it, where such a fault was written, ahead of the case's line or the load's answer where it came first: §11.2, Appendix E.28.

### The library

- `Markdown.parse` reading a paragraph's inlines in one pass over its bytes, where it searched to the paragraph's end again from each run of marks, bracket and backtick run that nothing closed: 100 KB of emphasis marks that nothing closes takes 40 ms, where it took 44 s. An ordinary document takes longer: one of 230 KB parses in 60 ms, where it took 32 ms: Appendix G.2.
- `Markdown.parse` closing emphasis at the nearest run of as many of the same mark still open, where it closed the first, so a stray mark no longer takes the emphasis after it; and reading an escaped mark as text, a code span, an autolink and a link's text before emphasis, and no link inside a link, as CommonMark 0.31 has them: Appendix G.2.
- `Markdown.parse` reading a line's indentation and marks by code point, as CommonMark 0.31 does, where it read them by grapheme, and a space and a combining mark after it are one grapheme: a line of the two alone is a paragraph of the mark, where `parse` faulted, and a combining mark after a quote's `>`, a heading's space, a list's marker or a table's `|` no longer hides the mark: Appendix G.2.
- A child joining or leaving a `Supervisor` group at a cost that does not grow with the children in it, where each join was checked against every child and placed by a walk from the oldest, and each leave walked them all: 32,000 children joining one `OneForOne` group, then stopped with it, take 0.72 s, where they took 12.6 s, and 32,000 ending on their own 0.38 s, where they took 12 s: Appendix E.22.
- `String.words` walking the text's graphemes once, each word a part of the text, and `String.toAsciiLower` and `toAsciiUpper` walking its code points, where each made a list of every grapheme or code point first: of 10 MB of English words, `words` takes 1.3 s and 651 MB, where it took 1.7 s and 4,065 MB, `toAsciiLower` 0.2 s and 124 MB, where it took 0.8 s and 1,495 MB, and `toAsciiUpper` 0.4 s and 122 MB, where it took 4.6 s and 3,600 MB; on a short text the two cases take longer, `toAsciiLower` of 10 letters 0.37 µs, where it took 0.16 µs: Appendix E.5.
- A failing `Test.equal` counting graphemes only in the bytes its two texts begin with alike, where it made a list of every grapheme of both texts to find where they part: for two strings of 10 MB, finding where they part takes 17 ms, where it took 2.3 s: Appendix E.24.
- `List.repeat`, `range`, `partition`, `splitWhile` and `tryMap` looping onto an accumulator as the host's `lists` functions do, where each recursed in the body with a frame for each element: at 10 million elements each peaks within 1.1 times the host's counterpart, where they took 1.5 to 5 times, and `tryMap` takes 0.86 s and 1.1 GB, where it took 4.3 s and 5.4 GB; and a raise within the function that `partition`, `splitWhile` or `tryMap` calls no longer reads a frame for each element before it: Appendix E.2.
- `Map.any`, `all` and `find`, and `Set`'s, walking the entries with the host's iterator and stopping at their answer, and `Map.forEach`, `Set.fold` and `Set.forEach` walking with the host's `maps:foreach/2` and `sets:fold/3`, where each made a list of every entry first: of 10 million entries, a search answered by the first entry takes 10 µs, where it took 74 to 88 ms, and holds no list of them, and `Map.forEach` takes 142 ms, where it took 169; `Set.fold` and `Set.forEach` take what the host's `sets:fold/3` does, 292 and 346 ms, where they took 158 and 151: Appendix E.3, E.4.
- `Io.show` of a `String` or of `Bytes` walking its binary and appending to its answer, each run of text needing no escape taken whole, where it made a list of every character or byte first: under `ern run`, 10 MB of text shows in 0.41 s and 124 MB, where it took 1.2 s and 2.3 GB, and 10 MB of bytes in 0.58 s and 154 MB, where they took 1.5 s and 3.6 GB: §9.4, Appendix E.1.

### The guides

- The socket server's line reader searching only the piece just read, where it searched every byte it held at each piece: a line of 1 MB sent in pieces of 1 KB takes 36 ms, where it took 12.6 s; `examples/shout.ern` reads its lines the same way: the guide's §8.8.
- The manual pages of ernest-epx, ernest-http, ernest-httpd and ernest-matrix on the site, each project's under `/projects/<project>/`, written from the release `site/package.conf` names, and linked as Manual pages from its line of Projects; a project's page holds no HTML block, and a link on any page leaves the site only where it begins `https://`, `http://` or `mailto:`, the generator refusing any other: §11.4, `site/`.

## 0.14.1, 2026-12-14

Ernest 0.14.1 is a patch of 0.14.0, for what the first programs on 0.14.0 met. Its errors name their cause where they named another: a type whose field has an error keeps its constructors, a misspelled type or constructor gets the nearest name, a fill from a namespace that does not exist says so, and a compiled form from another build names that build. `Test.reaches` keeps one trace session for the node, so a wait costs about 80 µs where it cost 2 ms, and a process it leaves idle reads `Receiving`. `ern unpack` makes `lib` where there is none. `ern unpack` and `ern install` inflate an archive a piece at a time, so one that holds 400 MB unpacks within 103 MB where it took 2 GB, and a program's input, `Uri`'s decoding, `Markdown.parse` and the shell's screen hold a fraction of what they held.

A program written for 0.14.0 builds and runs as before once it is built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.14.1 and one of 0.14.0 connect, as two patches of one minor do. A `--libs-dir` that names an application's own directory, `--libs-dir erl/epx`, added nothing and is now refused, naming the directory above it, `--libs-dir erl`.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.14.0 is the report's diff, `git diff v0.14.0 v0.14.1 -- report/`.

What changed:

### The language and the report

- A doc block's text being its lines joined by line feeds, each line the text after its `///` without one space directly after it and without a carriage return at its end, where it was unstated: §2.2.
- A foreign function's native code, which the host loads from a shared library, holding its caller's scheduler until it returns, unless its shared library marks the function as a long native call, so that other processes, their alarms and the program's end may wait for it, where §10 said that no process prevents others from running: §10, §12, and `guide/language.md` §9.2 for a signal's end.
- A process's full collection run also when the binaries it refers to outside its heap pass a bound the host keeps, where §10 named the old generation's growth and a count of the others alone: §10.

### The toolchain and the shell

- A constructor's or a field's doc block written whole within its item of `ern doc`'s page and manual page, where each block after its first, a paragraph, a list or a code block, stood outside the list: §11.4.
- A package whose module does not compile, and whose `ernest` names an earlier release than the running `ern`'s, named so in a line of its own, `ern install: http 0.1.0 is written for ern 0.13.0, and this is ern 0.14.0`, and `ern install`'s and `ern uninstall`'s last lines saying `and the installed http 0.1.0 stays`, where neither named the release and a line at one version read as a contradiction: §11.9.
- A build's errors written before the lines of the modules they left uncompiled, where the two stood in the order the build met them: §11.1.
- `ern doc src-dir` making its doc root where every module fails, and ending with the modules' errors alone, where it ended with the refusal of `_index.md`'s write: §11.4.
- The refusal of a module found nowhere, by a job that read no root package of its own, naming `--load-path` with the build of the package the file stands in where the module stands there, `and --load-path http-0.2.0/build finds Http`, and `--package-dir` only where a package its manifest names holds the module, where it named `--package-dir`, which did not find the package's own module; and naming neither where every user may write the directory that holds the manifest and it has the sticky bit, where another user could have put there what it names: §11.2.
- A page `ern doc` writes of a package's module names the package in its since lines, `Since http 0.1.0.`, where it wrote `Since 0.1.0.` as Ernest's own pages do, and the shell's `Shift-Tab` brief follows: §11.4, §11.2's **Documentation**.
- A path a help or a refusal writes into a command is written with `./` before it where it begins with `-`, `--package-dir ./-work/app`, which the command then reads as a path and not an option, and `--package-dir`'s clause names the package a file stands in: §11.7, §11.2.
- `ern unpack` makes `lib` where the manifest names a package and there is none, so that the download its refusal names runs; and refuses a `lib` that is a link, `ern unpack: lib is a link, which ern unpack does not follow`, or is there and no directory, before it locks or writes anything, where it unpacked through the link, outside the project: §11.9.
- `ern unpack` and `ern install` inflating an archive a piece at a time, writing each file as they inflate it and holding none whole but its `VERSION`, and `ern install dir` copying each file of a package's directory, where each held every file in memory: an archive of 388 KB that holds 400 MB of zeros unpacks within 103 MB, where it took 2 GB: §11.9.
- The shell showing a program's write without a copy of it where no character of the last write waits, so that a 100 MB write costs the shell 110 MB, where it cost 200: §11.2.
- A `--libs-dir` under which no directory holds `ebin` refused, `ern run: no directory under erl/epx holds ebin, which --libs-dir names`, with `; --libs-dir takes the directory that holds the application: --libs-dir erl` after it where the directory holds `ebin` itself, where it added nothing and the program faulted at its first foreign call: §11.2.
- A prefix `-` on a type without `negate` refused as negation, `negation is not defined on Distance`, with ``help: `fn Distance.negate` declares it`` for a type the module or the session declares, where it was refused as `` `-` is not defined on Distance `` though the type might define `-`: §11.5.
- A refusal of a value bound to its node that names a foreign type another module keeps private saying so, `a value of the foreign type Matrix.HostMatrix, which Matrix keeps private`, where it named a type no page has; and the type named as §11.5 names one, plain where the module or the session declares it, where it was written `M.Own`, and at the prompt `$Input1_1.Own`: §11.5.
- A type whose field's type has an error keeping its constructors and their fields, the field left open, so that `kind.nmae` is refused as `Kind has no field nmae` and a use draws no error of its own from that field, where each use was refused as `Kind has no field name` or `unknown constructor Kind`; and a field declared twice reported alone, where its type's uses drew the same lines: §11.5.
- A fill's namespace found nowhere refused as a qualified name's is, `R(..Lst)` with `no module Lst under the source root or on the load path` and ``help: the nearest name is `List` ``, where it was refused as `` `R(..Lst)` lacks reverse: Lst has no reverse ``: §11.5.
- An unknown type or constructor written unqualified helped with the nearest of those in scope, the module's, the session's or the prelude's, `unknown type Optional` with ``help: the nearest name is `Option` ``, where it had no help: §11.5.
- A compiled form another build of `ern` wrote refused naming the build it records and what mends it, `ern run: build/app.erc: compiled by ern 0.14.0, and this is ern 0.14.1; ern build compiles it again`, or `another build of ern 0.14.0` where the two versions agree, and `another build of ern` where the form records no version or one that is not three numbers, where it named neither; `ern test`, `ern shell` given a file, `ern doc`, a build's refusal of a dependency and the shell's `:load` name it the same way, a form of another format among them, where `:load` loaded a form with no source beside it: §11, §11.2, and §11.2's **Loading and reloading**.

### The library

- `Test.reaches`'s page shows a wait for a process not yet spawned, through its spawner, and says what a held process is in its terms, `Process.Suspended`: Appendix E.24.
- A `Process.status` read, or a second `Test.reaches` given 0 ms, just after `Test.reaches` has passed on idle processes, shows each `Receiving`, where the wait's end signaled every process of the node and a read at times showed one `Running`, and a wait costs about 80 µs, where it cost 2 ms: Appendix E.24.
- `Uri.percentDecode` and `Uri.parseQuery` reading their text once from each `%`, `&` and `+` to the next, where they split it into a list of every part first: 100 MB of `%41` decodes within 230 MB, where it took 7 GB, and a value of 10 MB of `+` within 122 MB, where it took 3.4 GB: Appendix G.12.
- `Os.write` and `Os.run`'s input given the program's helper 64 KiB at a time, each once it has taken the last, where each was given whole: a program given 100 MB in one write runs within 204 MB, where it took 403, and its helper within 2 MB, where it took 66: Appendix E.23.
- `Markdown.parse` and `Markdown.located` letting each line go once its block is read, each gathering its own answer alone, where both held every line and both answers until the text ended: 10 MB of text parses within 513 MB, where it took 755: Appendix G.2.

### The guides

- When a type alias is taken, where it stands and what its comment says, the bar the standard library's aliases meet, where the style guide named none: `guide/style.md`.
- An installed package's page shown by `man` where the installation's `bin` is on `PATH`, and by `man -M` and the prefix's `share/man` otherwise, where the guide promised it everywhere: `guide/language.md`, §9.6.

## 0.14.0, 2026-12-13

Ernest 0.14.0 is the release of three changes to types, and of tests that wait on what they mean. Another module's abstract type has equality only where its declaration derives it, a type may have no constructor, and a type alias names its expansion. `Test.reaches` and `Test.ends` wait on what the host reports, where `Test.until` ran its check again, and `ern test` ends every process a case started as the case ends. A restart ends each listener, socket, open file and program that its run opened and gave to no other process. Only thirteen words are reserved, so a record may have a field named `type`. `Optional` is `Option`. `ern install` installs each package's manual pages, and `Uri` reads a query's pairs. The report stands in five files by concept, and the report, the module pages and the guides are rewritten one rule to a sentence.

A program written for 0.13.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.14.0 and one of 0.13.0 do not connect, as two minor releases never do. Ernest 0.14.0 runs on Erlang/OTP 29, and on Linux a node started with `--config-dir` needs a kernel of 5.3 or later. It is tested on Linux; on macOS the same steps are expected to work, and nothing there is verified.

A top-level `let` whose initializer is no value is no longer generalized where its type holds an abstract type another module declares, so one whose type keeps a variable nothing fixes takes an annotation. With `abstract type Dim(n) = Dim(Int)` and `fn dim(size : Int) : Dim(n)` in the module `Dim`, another module's `let d = Dim.dim(3)` is refused, ``the type of d, Dim.Dim(a), is not determined, and a top-level `let` whose initializer is no value is not generalized where its type holds the abstract type Dim.Dim``, with the help ``annotate it, `let d : Dim.Dim(...) = ...` ``, where `d` was a `Dim.Dim(n)` for every `n`.

So is `let start = #(Random.seed(7), [])`, an abstract type with no parameter stopping the reading too. A name is a value, and `let e = Stack.empty` is generalized as before. The same refusal names an alarm `the abstract type Clock.Alarm`, where it named its representation, `the foreign type Foreign.Term`.

Outside its module an abstract type is without equality unless its declaration ends in `derives equality` or `derives compare`. With `export abstract type Stack(a) = Stack(List(a))` in `stack.ern`, another module's `a == b` on two stacks is refused, `` `==` is not defined on Stack.Stack(Int), an abstract type that derives no equality ``, with the help ``end Stack's declaration in stack.ern with `derives equality` ``, and so are `!=`, `Test.equal`, `List.contains`, a `Map` keyed by stacks and a type that holds one, where each compared the representation. The declaration that ends in `derives equality` builds them as before. `OrderedSet.Set`, `OrderedMap.Map`, `Clock.Alarm`, `Random.Seed` and `Peer.Service` derive it, so a program that compares one is unchanged.

At the prompt, in line mode and in a startup file, `type T` is a whole input, a type with no constructor, and no longer waits for a line that opens with `=`. The line `= A | B` after it is refused, ``expected an expression instead of `=` ``, with the help ``an input ends with its line; write the `=` at the end of the line before it``, where the two lines declared a type of two constructors. A source file reads them as one declaration, as before.

`type Word = String` is refused as before, and its help writes the alias and the wrapper, ``a name for String is written `type alias Word = String`, and a new type that holds one `type Word = Word(String)` ``, where it said there are no type aliases. A dependent that names a private type no exported declaration names, or its constructor, is refused as private, `Plain.Hidden is a type Plain keeps private`, where the type was unknown. `alias` stays an identifier everywhere but after `type`, so no program stops building.

A fill's namespace that names nothing is refused where every field is given beside it, `Ops(..Nope, =compare, toString = Int.toString)` with ``no module Nope under the source root or on the load path``, where it built, and so is one that writes the module's own type qualified, `..Main.Rank` in `main.ern`.

`Test.until` is gone, and a test that ran its check again until it passed waits on what the check means. `Test.reaches(processes, check, ms)` waits until the statuses of the processes pass `check`. `Test.ends(process, ms)` waits until the process has ended and each `Down` of its end has been placed, so a message the test then sends to a watcher arrives after the watcher's `Down`.

`ern test` kills every process a case started as the case ends. A later case that used a server an earlier case started finds none, so a server the cases share is started by a top-level `let`. A process that faulted after its case had ended failed the run, and is now killed before it can.

`Regex.replace` takes the text it writes at every match, and `Regex.replace(text, pattern, fn(found) = ...)` is refused, `the argument does not fit Regex.replace: expected String, found (a) -> String`. Written `Regex.replaceWith`, the call builds as before.

`type`, `export`, `abstract` or `foreign` after an expression on the expression's line is refused, `fn g() : Int = 2 type U = B` with `` the name `type` cannot follow an expression ``, where it began the next declaration. On a line of its own, as `ern format` writes it, the declaration builds as before.

`Optional` is `Option`, and `Either.toOptional` and `Either.fromOptional` are `Either.toOption` and `Either.fromOption`; `Some` and `None` stay. `Optional.map(o, f)` is refused, `no module Optional under the source root or on the load path`, with ``help: the nearest name is `Option` ``, and a type written `Optional(Int)` is refused as `unknown type Optional`.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.13.0 is the report's diff, `git diff --color-moved v0.13.0 v0.14.0 -- report/`, which colors the lines that only moved, into `runtime.md` and `shell.md` among them, apart from the rest.

What changed:

### The language and the report

- A top-level `let` whose initializer is no value not generalized where its type holds an abstract type a module other than its own declares, whose fields are not read: §4.4, §4.6.
- A zero from foreign code being `0.0` where a check reads it as a `Float`, and the foreign side's promise where none does, at a type variable among them: §3.1.
- Foreign code promising to test for equality no value at a type variable without the equality constraint: §4.7.
- A bound type being or holding what §3.10 says a type holds, so that a foreign type that is only an argument of a declared type and stands in no field does not bind it, and a type that holds a resource's message type bound as the glossary has it: §3.11.
- The host's class and reason following `raised` in the cause of a foreign function that raises, `raised error:badarg`: §12.3.
- A node being any running runtime, a run without `--config-dir` among them, and each rule of a node with a configuration directory alone saying so, where a run without one was no node: §8.3.
- Another module's abstract type without equality unless its declaration ends in `derives equality` or `derives compare`, and a type that holds one without it, at `==`, `!=` and the equality constraint, where each compared the representation: §3.10, §4.4.
- `derives equality` on an abstract type, which gives it no member, refused on a type that is not abstract and over a field no other module could compare: §3.5, §4.4.
- A `type` declaration without `=`, a type with no constructor and no value, `type Quiet` and `type Void(a, b)`, which has no selector, derives nothing and takes no `abstract`: §3.5, §4.3, §4.4, Appendix A.
- A type alias, `type alias Pair(a) = #(a, a)`, a name for its expansion, which every rule reads, with no hash, no member and no constructor; a type recursive through one as through its expansion: §3.12, §3.9, §4.5, Appendix A, Appendix H.
- A private alias standing in an exported declaration's type, an exported type's fields and an exported alias's body as its expansion: §4.2.
- The prelude's `Never` declared, `type Never`, where it was built in, and the rules that rested on its having no value holding of every type with no constructor: a `receive` in a body receiving one refused, a call of a name whose result is one known never to return, and the foreign boundary taking no value of one and passing an address at one that foreign code was never given: §3.7, §5.2, §6.8, §8.4, §9.3.
- `type`, `export`, `abstract`, `foreign` and `receiving` read at their places, as `alias`, `needs` and `derives` are, and identifiers everywhere else, so that a record may have a field `type` and a hole may hold `\{type}`, where each was reserved; thirteen words reserved: §2.4.
- A `.` that ends a line refused, the token after it standing on the same line, in a selection and a qualified name alike, so that a function ended with `.` has the help for it where the next line begins a declaration: Appendix A, §11.5.
- The five principles naming no form and no exception, principles 2 to 5 each weighed with the others, and a rule holding as its section states it: §0.
- `==` giving the equality constraint only to the variables its type holds, so that a function generic in `m` compares `Peer.Service(m)` values, `List.contains(list, service)` among them, and a type whose parameter no field holds compares at a function type: §3.10.
- A block's local `fn`s that name one another ending together, as a top-level group does, so that one that spawns the other, which sends, builds and runs: §3.9, §6.2.
- A definition's requirements supplied in the order the report states, its statements in order, a call's before its arguments' and an operator's after its operands', `compare(a, b)` a call: §3.10, §4.9.
- The report stating what the code does in some sixty places where it was silent or promised more, among them a `Process` foreign code gives that names a check's process, an address given back on another node, what an adapted address's function asks for, a removed peer's last frames and a fault standing in a test's entry process: §3 to §8, §11, §12, Appendix E, Appendix G.
- The report's ninety sentences past 70 words written as lists or cut at their own joints, their words kept, and the report stating what the code does in six more places: the third help for a type not determined, the order of the subscribers a program's end names, `:browse`'s order, the stream of `the node foo ended`, a heading in `Markdown.render`'s `Plain`, and a certificate out of its dates failing `Tcp.Verified`'s check: §4.8, §11.2, Appendix E.18, Appendix G.2.
- `String.padStart` and `padEnd` said to come out short only where copies of the pad join each other or the string into one grapheme, and the grammar's later tokens named by the paragraphs after its list too: Appendix A, Appendix E.5.
- A `Process` foreign code gives that names a check's process taken to the process behind the check on the check's node, so that `Io.show`, `==`, `Process.status`, `monitor` and `kill` name the target, where each named the check: §8.4.
- A function value foreign code gave, given back to it and called with an argument that does not match, named in the cause by the host's name for it, `an argument of erlang:abs/1 from foreign code does not match Int`, where it was named by a binding that held it or one equal to it, `Main.given`, and otherwise by the boundary's wrapper: §8.4.
- The program's own process, whose address foreign code was never given, a bad value where a foreign function gives it back as `Address(a)` at a variable of its result that no parameter's type names, where it passed and the caller chose the type of what it sent there: §8.4.
- A watcher that calls the process it watches and reads a `Restarted` after the answer unable to tell which run answered, and the answer sent before any restart it has not read of where no `Restarted` waits: §6.9.
- A restart ending each listener, socket, open file and running program its process opened during the run that ends and gave to no other process, the new run beginning once each has ended, so that a server listens on its port again in the function that runs again, where each lived on with no address that reached it: §6.9, Appendix E.17, E.18, E.23.
- `type`, `export`, `abstract` or `foreign` after an expression beginning a declaration only as the first token of its line at a module's top level, and refused as a name after an expression anywhere else, `let y = f export` as `let y = f count` is: §2.1, Appendix A.
- `abstract` before an alias derived by Appendix A, which §11.5 refuses: Appendix A.
- The form's version 5, every definition's hash moving with it, since `==` at a type whose parameter no field holds changed what a definition hashes to: Appendix H.
- The report stating what the code does in nine more places: the checker reporting the first error of each definition and a block's later errors, a wait in `Peer.find`, `Peer.spawn`, `Peer.spawnMonitored` or `Peer.utilization` waited out at an asked restart, a `Process` read where it crosses the boundary, two values `Foreign.term` took compared as the runtime's terms, `Fs.setMode` setting the file's times, `Test.reaches` answering at its first ask whatever its time, `Regex.replaceWith` faulting before `f` is first called, the packages `ern install` names after a failed build, and a read made in a wrap lost with the wrap's message where its recipient restarts while it waits, an adapted address's function sending its result on: §4.4, §6.9, §8.4, §11.5, §11.9, Appendix E.17, E.24, G.13.
- The report's toolchain in three files by concept, `runtime.md` holding §10, §12 and Appendices C and H, `shell.md` the shell's parts of §11.2, and `toolchain.md` the rest of §11, no section's number changed: §10, §11, §12.

### The toolchain and the shell

- A refusal that names a type whose parameter stands in no value position, of `..` or of an operator on it, written where the compiler failed: §11.5.
- `ern install` writing the manual page of each module of the installed packages into the installation's `share/man/man3`, where `man Ernest.Epx` finds it, `ern uninstall` and `make uninstall` removing a package's pages, a `share/man/man3` the job cannot write refused before it writes anything, as the installation's package is, and a page the job cannot write refused after the package's line with `ern install: epx 0.3.0 is installed; ern install writes its pages`, or `ern uninstall: epx 0.3.0 is uninstalled; ern install writes the pages`: §11.9.
- A module found nowhere with no namespace near refused once in a module or an input at the prompt, at its first use, where it was refused at each use: §11.5.
- Three refusals and the help of `--config-dir` naming the flag where they said a node, `; a node started with --config-dir reads every module of its load path`, `a node started with --config-dir needs pidfd_open`, `--attach needs --config-dir, which lists the peer it names`, and `the run's key and peers`: §8.7, §11.2, §11.7, §12.5.
- Each job that reads the root package's manifest, `ern unpack`, `ern doc`, `ern run`, `ern test` and `ern shell` with `ern build`, refusing an `ern` of a release earlier than the manifest's `ernest` with that line alone, `ern unpack: package.conf: written for ern from 0.15.0, and this is ern 0.14.0`, where `ern build` alone refused it, after the manifest's other refusals: §11.9.
- The installation's package held to no such test, so that `ern install` with no argument, after an earlier release is installed over a later one, builds the installed packages, which it refused: §11.9.
- An abstract type's line in `ern doc` and `:browse` ending in its `derives`, `abstract type Stack(a) derives equality`, where the line of one that derives `compare` did not say so: §11.2, §11.4.
- A type declared again at the prompt with its hash unchanged taking the later declaration's `abstract` and `derives equality`, so that after `abstract type V = V(Int)` and then `type V = V(Int)` the constructor `V(1)` builds, where it was refused: §11.2.
- `derives show` refused as `` `derives` names compare or equality, not the name `show` ``, where it said `compare and nothing else`, and two words after `derives` joined by a comma, `derives compare, equality`, as `` `derives` names one of compare and equality ``, where it said `expected a declaration`: §3.5.
- `:browse Prelude`, `:doc` and the prelude's page writing a built-in type as §9.1 and §9.2 list it, `Int`, `Address(m)` and `Map(k=, v)`, where they wrote `type Int`, and `Never` whole, `type Never`: §11.2, §11.4.
- An input that opens with `=`, at the prompt, in line mode and in a startup file, refused with the help ``an input ends with its line; write the `=` at the end of the line before it``: §11.2.
- A type with no constructor named as a value or as a pattern refused as an unknown constructor with a help, ``Quiet is a type with no constructor; a type of one value is declared `type Quiet = Quiet` `` for the module's or the session's, and `Never is a type with no constructor, and has no value` for any other: §3.5, §11.5.
- The help for two types of a recursive group that take different numbers of parameters writing ``declare `type Forest(a) = ...` ``, where it wrote ``declare `type Forest(a)` ``, which now declares a type of its own: §3.9.
- A printed type writing an alias as its expansion, in a diagnostic, at the prompt and in `ern doc`, and an alias's own declaration whole there, `type alias Pair(a) = #(a, a)`: §11.2, §11.4, §11.5.
- The refusals of an alias, each at its place: one that names itself, `the alias Tree names itself`, a parameter its body does not name, `abstract` on one, `derives` after its body, a member of one, one named as a value, and one as a qualified name's first segment or a fill's namespace, `Money is an alias, which is no namespace`, each with the help that writes the fix, ``write `Int.toString` ``, or before a member's name the member's own, ``write `compare(m, m)` ``: §11.5.
- A private alias, a private type that no exported declaration names, and that type's constructor, named by a dependent or at the prompt, refused as private, `Plain.Mat3 is an alias Plain keeps private`, where the type and the constructor were unknown: §11.5.
- The help of a private `foreign type` that another module or the prompt names, or a field selected of a value of one, writing `` `export foreign type Handle` in Plain exports it ``, where it wrote `` `export type Handle` ``, which declares a type with no constructor: §11.5.
- The help of a constructor named as a type, `type Word = String`, writing the alias and the wrapper, and its rename naming `an alias` for an alias: §3.1.
- A type written with another number of arguments than it takes named plain where the module or the session declares it, `Forest takes 0 type arguments, not 1`, where it was named qualified, and at the prompt by an internal name: §11.5.
- The help for a type variable that is no parameter, in a type's fields or an alias's body, writing ``help: `type Box(a) = ...` declares it``, where it wrote `` `type Box(a)` ``, which now declares a type of its own, and the error standing at the variable: §3.9, §11.5.
- At the prompt, `type alias P = Int` a whole input and `type alias P` none; an alias printed with `type alias` and its name, by `:bindings`, `:browse` and completion; and a reload compiling again an alias of the session whose expansion names a type it changes and a declaration that names an alias whose body it changes or that it compiles again: §11.2.
- `ern format` laying out an alias's body after its `=` as a `let`'s: §11.6.
- `ern test` killing every process a case started, directly or through one it started, as the case's process ends, before the case's line, so that a later case meets none of them, a later deadlock is found where a server a case left listening had hidden it and the run waited for ever, and a fault of a case's processes never counts, its line naming the case alone where `, which had ended` marked one that counted: §11.2, §11.8.
- A refused load killing a process its evaluation's chain was spawning as the refusal came, which could run on: §11.2, Appendix E.28.
- An input that begins with `type`, `export`, `abstract` or `foreign` read as an expression where the word ends the input or the next token can continue an expression that begins with a name, `type` by itself a name that `Enter` runs where it waited for a line, and as a declaration otherwise: §11.2.
- `ern unpack`, and `ern install` of an archive, writing a member whose own name begins with a dot, `ebin/.gitignore`, where `ern install dir` passes it over, said by the report: §11.9.
- `ern unpack`, and `ern install` of an archive, unpacking an archive whose directory's name begins with `/` before one of its files, where the job faulted in the host's `erl_tar`: §11.9.
- `ern install` and `ern uninstall` leaving a current package's build and manual pages as they stand, where each run gave every installed package's `.erc` files the current second and wrote their pages again: §11.4, §11.9.
- `ern run`, `ern test` and `ern shell` given a file, and `ern test` given a directory, started outside any package, ending the refusal of a module found nowhere with what they read and `--package-dir` with the directory above the file that holds `package.conf`, `; started outside any package, ern run read the installation's package, and --package-dir app reads the one app/build/app.erc stands in`, the directory written as a word a shell reads back: §11.2, §11.7.
- A `:load` or a `:reload` that comes while another session's runs, and a session's start or end beside one, going on as that one ends, in the order they came, where each waited up to 8 s more: §11.2.
- A fill's namespace resolved where every field is given beside it, so that `..Nope` is refused as a module found nowhere and `..Main.Rank` in `main.ern` as the module's own type written qualified, and at the prompt a module not loaded with the help ``:load Geo puts it in scope``: §4.2, §5.6.
- `ern test` writing its count and running its doc examples where a fault an initializer's wrap leaves stands in its entry process as the tests end, the fault counted outside a case, where it ended at the fault's line: §11.2.
- A session's own process told to no subscriber of faults, and its `Os.exit` faulting on a node the session is attached to, where it ended the shell there: §11.2, Appendix E.21, E.23.
- A private `compare` or `negate` of the module of a type's name, named qualified beside the type's exported member, refused as private, `Main.Stack.compare is a function Main.Stack keeps private`, where it was refused as naming the member: §4.2, §11.5.
- A member declared at arguments of its own, supplied at a type that holds a signature's variable, refused at the call or at the field of a `derives compare`, `total needs Vec(b).+ : (Vec(b), Vec(b)) -> Vec(b), and the member's type is (Vec(Int), Vec(Int)) -> Vec(Int)`, where the whole declaration was refused as `type variable b in the annotation is used as Int`: §3.5, §4.9.
- Four helps made true: a top-level `let` whose annotation writes the variable left told ``write a type in place of a, `let b : #(Int, (...) -> ...) = ...` ``, a lambda's parameter annotated with the variable told ``declare a `fn` with `needs b.compare` ``, a local `fn` told to annotate its signature only where no name around it holds the variable, and a help's form leaving out an effect variable that is not process-only with its `receiving`, `` `g : () -> List(...)` ``: §4.6, §4.9.
- Inside a type's own module, a `toString` declared after its use giving the helps one declared before gives, ``write `toString(m)` ``: §11.5.
- `:reload` failing a loaded module whose source it cannot read as `:load` fails it, `greet.ern: permission denied`, and reloading nothing, where it said `no source has changed`: §11.2.
- A field or a derived `compare` of a previous version's private type refused as private, `Epx$1.Msg.compare is a member Epx$1 keeps private`, with the help ``Epx$1.Msg is of a previous version of Epx, which a reload replaced`` alone, where the help also said `` `export type Msg` in Epx$1 exports it `` and the compare was refused as `Epx$1.Msg has no compare`: §11.2, §11.5.
- At the prompt the help naming a module that hides a library's left out where another compiled form of it now stands first on the load path, which it named in place of the one loaded: §4.2.
- `type = 1` and `type ! 5` at the prompt, and `export`, `abstract` or `foreign` before `=` or `!`, keeping the declaration's refusal with the help for assignment or for a send that the token has after a name: §11.2.
- `ern test`'s entry process named `the tests of Ini` in a fault's line, a kill's line and a `Down`'s site, where it was `Ini.$tests`: §11.2.
- An attach that no connection answers saying `ern shell: the peer foo is unreachable, or refused this node's key`, since a peer that refuses the shell's key is answered as one nothing answers: §11.2.
- `ern install` and `ern uninstall` refusing an installation on a file system mounted read-only with the host's reason alone, `ern install: /usr/local/lib/ernest/build/package: read-only file system`, where they said `permission denied` and who may write there: §11.9.
- A number past the host's range in `ernest.conf` or `package.conf`, `1e400`, refused as `holds a number too large for the host to read`, where it was `is not JSON`, the manifest held to its `ernest` all the same: §11.9, §12.5.
- A path that holds a character the job escapes, a tab among them, written into no help's command, the help or its clause left out, where the command held the escape inside its quotes, `ern config --config-dir 'tab\x09x' makes it`: §11.7.
- A function that receives, given where the module's own annotation of a parameter, a constructor's field, a `let` or a result fixed one that receives nothing, refused with the help that writes that annotation to take it, ``help: `f : (Int) -> Int receiving e` and `: Int receiving e` in twice's declaration let it take a function that receives``, where it had no help: §11.5.
- `ern unpack`, and `ern install` of an archive, unpacking no member under the archive's `build`, which `ern build` writes from `src`, so that a compiled module or a `.beam` an archive carried there no longer runs in place of the source or hides another package's module: §11.9.
- A type of the session that `:reload` compiles again staying abstract or not, and deriving `equality` or not, as the session last declared it, where it took its first declaration's again: §11.2.
- `:load counter.ern`, `:load ./counter.ern`, `:load net/http_client` and `:load Counter.ern` refused with the help that writes the `:load` of the module whose source stands there, `` `:load Counter` loads counter.ern``: §11.2.
- Helps for habits of other languages, each where there was none or one that misled: `True` and `False` ``a Bool is written `true` or `false` ``, `todo` ``a fault is written `fault("...")` ``, `Process.send` ``a send is written `send(address, message)` ``, `List.length` ``List has no length: `List.size` counts``, `erlang:node()` naming the `foreign fn` that declares a function of Erlang's, `let assert` ``use `match` for a pattern that can fail``, a name after `use` writing a callback as a lambda, and a `<-` after a block's statement writing `let n <- o`: §11.5.
- `type`, `export`, `abstract` or `foreign` beginning a declaration in a block refused with the help ``a block declares a `fn` or a `let`, and `type` stands at the module's top level``, where it had the help for a call: §11.5.
- `Down(_)` refused with the help ``write `Down()` to match any Down``, where the help wrote every field by name: §5.10.
- A statement whose type has no constructor refused with the help ``a function that never returns has a type variable for its result, `: a`, as `fault` has``, where its help discarded a value: §11.5.
- The help for `abstract` on an alias the module keeps private writing `` `export abstract type Mat3 = Mat3(...)` ``, where it wrote a private abstract type, which is refused: §11.5.
- The entry process collecting once before the entry point, so that a node's server that waits from the start holds about 2.9 KB, where it held what the bindings' evaluation dropped, up to 115 KB: `guide/deployment.md`, §5.
- The Emacs mode putting a head's `=` that follows the head's line comment in the head's column, as `ern format` does: §11.6.

### The library

- `Uri.parseQuery` and `Uri.queryToString`, a query's name and value pairs read and written as the URL Standard's `application/x-www-form-urlencoded` has them: Appendix G.12.
- `OrderedSet.Set`, `OrderedMap.Map`, `Clock.Alarm`, `Random.Seed` and `Peer.Service` deriving equality, so that another module compares each as before: Appendix E.13, E.15, E.25, E.26, E.27.
- `Process.runEach(list, f)`, `f` run on each element in a process of its own, all at once, and what each ended with answered in the list's order once every one has ended, as `Process.run` answers it: Appendix E.21.
- The module pages said plainer, one rule to a sentence, and fourteen places where a page said other than its section saying what the section says, such as `Test.equal` counting graphemes and a fault's trace being cut at twelve lines: Appendix E, Appendix G.
- The module pages rewritten where a first reader read twice and where a sentence passed 35 words, and twenty-eight more places where a page said other than its section mended: Appendix E, Appendix G.
- `Tcp.listen`, `listenTls`, `connect` and `connectTls` answering `Left(Invalid)` for a link-local IPv6 address, `fe80::1`, before a socket's process starts, where each answered by the host system's own refusal, `connectTls` with `Left(Other(text))`: Appendix E.18.
- A connection the host hands an accept while the listener ends by a kill, a fault or its owner's death is closed, where its socket lived on with no address that reached it: Appendix E.18.
- `Markdown.parse` reading an emphasis mark beside a tab as text, so that the tab is kept, where the mark opened emphasis that lost it: Appendix G.2.
- `Code.load` and the shell's `:load` failing where a fault stands in the evaluator once every binding has its value, as the last binding's fault, where they answered `Right(Unit)`, and a fault that comes to the evaluator once the load has answered ending it, reported at the site of the last binding evaluated, where it stood in its mailbox: Appendix E.28.
- A subscription to faults or to the program's end made in an adapted address's function ending with the process kept for the address, where its target is on another node: §6.5, Appendix E.21, E.23.
- A spawn or a compute that calls a foreign function whose module the peer's host refused to load answering `NotLoaded("the module p_other, which Main.other calls, is here and the host refused it")`, and the peer's line saying so, where both said the module is not here: §8.7, Appendix E.1.
- `Test.reaches`, a wait until the statuses of processes pass a check, asked again only once the host stops running one of them, and `Test.ends`, a wait until a process has ended and each `Down` of its end has been placed, the caller `Calling` while either waits; `Test.until` gone: Appendix E.21, E.24, §12.9.
- A socket that ends while the host holds its bytes sending them by at most two processes, which wait on the host: `close` answers as the host comes to hold none, where it answered at the socket's next look up to a second later, and over TLS the far end reads the record that ends the connection and the close straight after the last byte, where it read them at that look: Appendix E.18.
- `Regex.replace(text, pattern, new)` writing `new` at every match as it stands, as `String.replace` writes its own, and the function of the match `Regex.replaceWith(text, pattern, f)`, where `replace` took the function: Appendix G.13.
- `Option.forEach(option, f)` and `Either.forEach(either, f)`, `f` called for its effect on the value of a `Some` or a `Right`, and not at all for `None` or a `Left`: Appendix E.0, E.10, E.11.
- `Optional` renamed `Option`, the name Standard ML, OCaml and Gleam give the type, its module `option.ern`, and `Either.toOptional` and `Either.fromOptional` renamed `Either.toOption` and `Either.fromOption`, each `since 0.14.0`: Appendix E.10, E.11.

### The guides

- A first service on two nodes, a process offered and found, before the store that keeps its count across a stop grows from it: `guide/language.md`, §8.2.
- The word counter and the work spread over the peers waiting on `Process.runEach`, and the library that waits asking every server at once for the first answer: `guide/language.md`, §4.5, §5.6, §8.1.
- The thirteen reserved words, and the words of a declaration and a type that are names everywhere else: `guide/language.md`, §2.2.
- Why Ernest and the questions said plainer, an answer giving its claim, its evidence and its cost and pointing once at the rest, and the wait of a call ending at its callee's restart too: `guide/why.md`, `guide/faq.md`.
- The guide, the deployment guide and the tour said plainer, one rule to a sentence with fewer citations, and eight places saying what the report says, such as a compute's process killed at its caller's restart too and a bare node ended by an `Os.exit`: `guide/language.md`, `guide/deployment.md`, `tour/README.md`.
- Why Ernest, the questions, the guide, the deployment guide, the tour, the README and the site's pages rewritten where a first reader read twice, no sentence past 35 words: `guide/`, `tour/README.md`, `README.md`, `site/`.
- The lease broker's client asking the broker's new run what it holds when it reads a `Restarted`, so that it keeps a lease the new run lent and drops one the old run lent, whichever run answered: `examples/lease_broker.ern`, §6.9.
- The guide and the deployment guide saying what the report says in ten places, such as `Test.capture` taking what every process the test started wrote and a bare node ending at an `Os.exit` too, and a library frame's line naming the release's source: `guide/language.md`, `guide/deployment.md`.
- A test that asks a server what it did with a worker's `Down` waiting with `Test.ends` before it asks, where it asked again with `Test.until`: `guide/language.md`, §7.1.

## 0.13.0, 2026-12-06

Ernest 0.13.0 is the release in which a fault no `receive` reaches is no longer lost, and a package is installed once. A fault that stands in a mailbox is met at a `receive` or as its process's function returns. `ern install` installs a package for every directory, and `Http` is a package now, `http`. About thirty slips of another language's spelling are answered with Ernest's, and a call that never returns is refused where it is given as a value. A file is read through one open, the `Forever` forms answer `Left(Closed)` where they faulted, a call's wait costs the same however many messages wait, and `Regex` matches a text by the host's `re`.

A program written for 0.12.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.13.0 and one of 0.12.0 do not connect, as two minor releases never do. Ernest 0.13.0 runs on Erlang/OTP 29, and on Linux a node needs a kernel of 5.3 or later. It is tested on Linux; on macOS the same steps are expected to work, and nothing there is verified.

`Http` is no longer a library of the toolchain's: it is the package `http`, which a program installs once as the package's README says, and its code is unchanged. `Fs.readRange` is gone: a file read in ranges is opened once by `Fs.open`, read by `Fs.readAt` and closed by `Fs.close`, so that a file renamed over it between two reads is not mixed into what is read. `monitorService` is `monitorRestarts`, `Os.environment` is `Os.getEnv`, and `Uri.encode` and `Uri.decode` are `Uri.percentEncode` and `Uri.percentDecode`, each answering as it did. A compiled module at a named package's namespace found under another root of the load path is refused, `ern run: /home/ada/src/leaf/build/leaf.erc: Leaf is the package leaf's, which package.conf names; give leaf another name`, where it was passed over.

A fault that stood in a mailbox is met at a `receive`, or as the process's function returns, where a sleep, a call's wait or a load's met it too, so a process that comes to no `receive` meets it only as it returns, a `monitor` whose wrap faults among its uses. A `compare` that the module of a type's name exports is no longer taken as the order of a type that declares none, so `compare` and `<` on that type are refused where they ran that function. A lambda that a block's `let` binds has its requirements supplied before it is generalized, so a member declared at one instance of its type is refused where the lambda applies it at another, where the program built and faulted, and a lambda whose `show` or requirement rests on a local that a later statement fixes is refused.

`Tcp.acceptForever`, `Tcp.readForever` and `Os.readForever` answer `Left(Closed)` on a listener, a socket or a program that had ended or ends while they wait, however it ended, where they faulted with `callee was killed`, `callee had ended`, `callee was closed` or the callee's fault, so a loop that calls one again at each `Left` now spins where the fault ended it. An accept whose caller has ended takes no connection, where it took the next one and closed it. `Markdown.parse` reads a tag's and a declaration's first letter as an ASCII letter, as CommonMark does, so `<Ωx>` alone on its line is a paragraph where it was a `Raw` block.

These answers changed. A process waiting in one of the three `Forever` functions when the entry process returns is answered and runs on until the program's end ends it, and a caller of `Address.callForever` on a socket, a listener or an open file that the program closes while it waits faults with `callee returned without answering`. A read or an accept whose caller restarted while it waited, a supervisor's child restarted with a sibling among them, is dropped, where it took the next piece or the next connection for no one, and so is a read of standard input whose caller ended or restarted while it waited. An end of standard input that comes with the bytes before it is the next read's, where on a terminal that read waited for more. `Process.owned` lists each resource once, and none that the process only reads or accepts on.

`Tcp.listen`, `Tcp.listenTls`, `Tcp.connect` and `Tcp.connectTls` answer `Left(Invalid)`, with no lookup, for a host whose last label is digits alone, `999.1.1.1` or `192.0.2.08`, where they looked it up. An empty `workingDirectory` given to `Os.start`, `Os.startTerminal` or `Os.run` answers `Left(NotFound)`, as an empty path does in `Fs`, where it answered `Left(Invalid)`.

A call's wait and a sleep's no longer grow with the messages waiting, and a supervised child whose function runs a `restarting` of its own no longer loses its supervisor's ask at that function's fault, which hung its group. A process restarted while it waits in `Os.run` no longer leaves the program running, which no process could read or end. A node whose program has ended answers a peer's find, spawn and compute with `Unreachable` at once, where it answered once its output was flushed. What arrives unread as a socket ends is dropped before the host's socket closes, and over TLS the reset at that bound comes up to 5 seconds late, where it came up to 10. `String.lines`, `endsWith` and `stripSuffix` cost a fraction of what they did, `lines` about the host's split.

A value of a foreign type is written as the host writes its term, on one line, where it was `<foreign>`, and at the prompt the host cuts it at the session's `length`. An `Other(text)` that holds the host's description stands on one line, so a handshake that fails reads `...Fatal - Bad Certificate selfsigned_peer` where the reason stood on a second line. Under `Test.capture`, `Io.log` writes no time, so a test of a log line passes where standard error is a file or a pipe as it does at a terminal. A failed `Test.equal` whose two values `Io.show` writes the same, two values of an abstract type outside its module among them, says `expected <abstract>, got another value written the same`, where it said `expected <abstract>, got <abstract>`.

These texts of a job changed. About thirty slips of another language's spelling, Erlang's first, have a help that names Ernest's, as do five names the library writes otherwise, `String.take` and a bare `show` among them, and a name that begins one to three names a module exports is told of them. A call that never returns is refused where it is given as an argument, an operand, an element or a field's value, so `spawn(tick(0))` is told to write `spawn(fn() = tick(0))`, and `Optional.withDefault(o, fault("none"))`, which faulted whatever `o` held, is refused. A call given where its lambda was meant is told to write the lambda wherever the lambda fits, for its effect error and for a mismatch too, so `Process.run(serve(0))` reads ``write `Process.run(fn() = serve(0))` ``.

A field selected of a value whose type another module keeps private, and a record update's path through one, are refused, `Epx.Msg is a type Epx keeps private, and its fields are its module's alone`, where each ended the compiler; a path through another module's abstract type says `Random.Seed is abstract, and its fields are its module's alone`, where it named the type's constructor or counted its constructors. A fill of a field named as a member, `Ops(..Int)` or `Ops(..Coin)` with a field `compare`, is refused with one text whose help adds `=compare` beside the namespace, where it was told to write `compare` or that the type had no `compare`.

A top-level `let` that holds a negated number literal beside a function is generalized, `let t = #(fn(x) = x, -1)`, where it was refused or had its function's effect written as none, and a help that names a parameter writes one that is a pattern whole, `` `#(a, b) : ...` ``, where it wrote a name inside it. `()` where a pattern stands, and a `,` after an expression or a pattern in parentheses, `(a, b)`, have a help that writes `Unit` and the tuple.

A constructor pattern that holds more than one pattern naming no field is refused by the constructor's fields, `Down has named fields` or `None takes no fields`, where it said `a constructor has exactly one positional field`. The help of a requirement that no signature can name names the lambda's parameter to annotate, ``annotate the parameter, `xs : List(...)` ``, or the variable of the enclosing signature, where it said `annotate the value where it is bound`. A `receive` with an `after` alone has a help that writes the `after`'s time as written where it is a field's selection, `Clock.sleep(config.wait)`, where it wrote `...`.

`ern test` names a module's own example `module Shapes.Circle example 1`, where it named it as the type's. `ern doc --man` writes every page in the doc root's `man3`, where `man -M` found none. `ern doc` removes no manual page, where it removed the page of a module whose source is gone, which now stays until it is removed. A member's page, its doc example's case and `:doc` name it by its form, `compare(Int, Int)`, where they named `Int.compare`, and `:browse` names each run of members by their operands' type. `:browse`, `:doc` and `ern doc` name each parameter of `OrderedMap`'s and `OrderedSet`'s functions, where they wrote `_` for a map or a set, and `adapted`'s second parameter `convert`, where they named it `wrap`. At the prompt, the keys typed after a `C-c` that abandons a line stand on the new prompt.

`ern doc`, `:browse`, `:doc` and `Shift-Tab`'s signature name a parameter written as a pattern by the name its `as` gives the whole, `Set(list) as set : Set(a)` as `set : Set(a)`, where they wrote `_` or its type alone, and a call short of such a parameter names it in its help, where it said that there is no partial application. `:doc` and `Shift-Tab`'s signature write a parameter written as a pattern with no `as` as `_ : Plan`, as its page does, where they wrote its type alone.

`ern format` writes a head's result type on a line of its own, a step in, where it does not fit beside the parameters' closing parenthesis, so `ern format --check` names a module laid out by 0.12.0 that holds such a head. It measures each line of a doc block's example with the indentation and the `/// ` before it, so `--check` names a module whose example 0.12.0 laid out past 100 columns so measured.

`ern config` that creates a directory says so on standard error, `created n`, and `ern unpack` that replaces a link at a package's name says `removed the link lib/epx` there, with `--verbose` or without, where each wrote nothing, so a script that reads its standard error reads that line. `ern doc` given a file refuses `--doc-root`, and given a `.erc` refuses `--source-root`, `--build-root` and `--load-path`, where it took each and did nothing with it, so a script that gives it one drops it. `ern doc` of a directory writes its listing of the modules as `_index.md`, where it wrote `index.md`, and documents a root module `Index` as `index.md`, where it refused it. A doc root an earlier release wrote keeps its `index.md` until it is removed, and a link or a script that names the listing names `_index.md`.

`ern shell --attach` refuses a file, `--main`, `--load-path`, `--libs-dir` and `--package-dir` with `is not taken with --attach`, where it said `is not given with --attach`. A `--config-dir` of `ern run`, `ern shell` or `ern test` that names nothing is refused with `; ern config --config-dir nodir makes it` after its text. A host's term in a cause or an `Other(text)` writes text beyond ASCII as text, `{<<"åäö"/utf8>>}`, where it wrote `{<<"Ã¥Ã¤Ã¶">>}`. A given `.erc` at a named package's namespace is refused as `ern run: build/epx.erc: Epx is the package epx's, which package.conf names; give epx another name`, where it said `build/epx.erc holds Epx, the package epx's, which package.conf names`.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.12.0 is the report's diff, `git diff v0.12.0 v0.13.0 -- report/`.

What changed:

### The language and the report

- The three cases in which a second spelling may enter: §0.
- The fourteen characters a refusal escapes refused wherever they stand in a source, and a literal as Ernest writes it writing each as `\u{...}`: §2.1.
- A character that begins no token, `§` among them, and a `#` that no `(` follows refused outside a comment, a doc block, a literal and an interpolation: §2.1.
- A hole in a string, `"count is \{count}"`, holding a name or a field of a `String`, a `Char`, an `Int`, a `Float`, a `Bool` or a `Path`: §2.5.
- A type's fields having no selectors outside the module that keeps it private, and no path reaching such a type or an abstract one: §3.5, §5.6.
- A `derives compare` over a field whose type has its `compare` at other arguments than the field's refused at the field: §3.5.
- A tuple ordered by the language's `compare` where each component is, holding its components for an equality, and a known type at a requirement: §3.10, §4.9.
- The module of a type's name declaring a `compare` or a `negate` beside the type's member: §4.2.
- A child module that names its parent's type in a signature depending on its parent, so that the parent naming any of its declarations makes a cycle: §4.2.
- A negated number literal a value, and a value, a constant or a lambda in parentheses that value, constant or lambda: §4.6.
- A prelude type's members declared with the type's name, and what a member whose declaration writes arguments of its own is used at: §4.8, §4.9.
- A requirement in a lambda that a block's `let` binds supplied before the lambda is generalized, as a local `fn`'s is, so a member declared at one instance of its type is no longer applied at another, and a lambda whose `show` or requirement rests on a local fixed later refused: §4.8, §4.9.
- A call that never returns refused where it is given as an argument, a callee, an operand, an element, a field's value or a base: §5.2.
- A fill taking no field from a member: §5.6.
- A pattern in parentheses, and a pattern a diagnostic writes holding the parentheses it needs and no others: §5.10, §11.5, Appendix A.
- A fault that stands in a mailbox met at the `receive` that reaches it or as its process's function returns, and a call's wait and a sleep's cost the same whatever waits: §6.3, §10.
- A fault the runtime gives the entry process ending it at once, under a `restarting` too, and a fault's trace and time those of where it arose: §6.9, §7.3, Appendix E.21.
- A call on a resource the program closes faulting with `callee returned without answering`: §6.6.
- A process waiting in a `Forever` function as the entry process returns running on until the program's end: §8.6.
- A node whose program has ended answering a peer at once, and telling no peer how busy it is: §8.7, Appendix E.27.
- A node keeping its connections through its output's flush and stopping once it is over, and a termination during its stop ending the node at once: §8.7.
- `monitorRestarts` and the restart monitor in place of `monitorService` and the service monitor: §6.9, §8.7, §9.3, §9.5, Appendix E.21.

### The toolchain and the shell

- The fourteen characters escaped in a fault's cause, at the prompt and in a value quoted from `ernest.conf` or a manifest: §11.
- The host's report of a foreign function's module whose file it refuses written, which holds its reason, `module name in object code is p_real`, at the unit's load, at each call and as the call's cause is worded, none written of a `.erc` whose code the host will not load, and a report the emulator makes as the job ends perhaps unwritten: §11, §12.3.
- A source a `.erc` records that is gone written as one `which is not there`: §11.1, §11.2.
- A foreign value cut at the prompt, a module's own example named `module` and a member's by its heading, one `C-c` ending the running input and abandoning the line, what a line `C-c` abandons shows, and a line typed while an input runs drawn with no prompt: §11.2.
- `Enter` running an input whose last token is a `.`: §11.2.
- `ern shell --attach` refusing a file, `--main`, `--load-path`, `--libs-dir` and `--package-dir` with `is not taken with --attach`: §11.2.
- A host's term in a cause or an `Other(text)` written as `~0tp` writes it, text beyond ASCII as text: §11.2.
- A fault's line naming the peer whose compute started its process, `spawned by the peer desk`, as it names a spawn's: §11.2.
- `ern test` writing a case whose process returns with a fault standing `faulted`, the shell reporting such a process, and `ern run`'s status 0 only where no fault stands: §11.2, §11.8.
- `:browse` writing each type as its page's code block writes it, whole, with its constructors and their fields, but for its own name, which is the session's: §11.2.
- `ern config` saying a creation, `created n`, and its refusal of `--listen` for a directory that exists naming the file to edit: §11.3.
- `ern doc` refusing `--doc-root` given a file, and `--source-root`, `--build-root` and `--load-path` given a `.erc`: §11.4, §11.7.
- Every manual page in the doc root's `man3`, and a member headed by its form: §11.2, §11.4.
- `ern doc` removing no manual page, and a doc root holding the documents of one source root, a run removing the document of a module of another: §11.4.
- The listing of a directory's documents named `_index.md`, and a root module `Index` documented as any other: §11.4.
- A parameter written as a pattern named by its `as` in a signature and in the help of a call short of it, and `:doc` and `Shift-Tab` writing one with no `as` as its page does: §11.2, §11.4, §11.5.
- The helps of a first slip, of `String.take`, `Bytes.take`, `List.takeWhile`, `List.dropWhile` and a bare `show`, the lambda's help wherever the lambda fits, and the refusals of a field of a private type and of a fill of a member: §5.6, §11.5.
- The helps of a value wanted as a `String`, of a `Reply` called, of a request without its `Reply`, of a call short of arguments naming what it lacks, of a module found nowhere naming the nearest name, of a type with no order, of a private foreign function or derived `compare`, and of an unknown escape naming the raw string: §11.5.
- The help of a recursive group whose types take different numbers of parameters, naming the declaration to write: §3.9.
- The help of a requirement no signature can name naming the lambda's parameter to annotate, the variable of the enclosing signature, or at the prompt a known type: §4.9.
- The help of a `receive` with an `after` alone writing a time that is a field's selection as written: §6.3.
- The helps of a clause without its `|`, of a `<>` in a pattern, of `p.0`, of a constructor written in lowercase, of a value still in its `Either` or its `Optional`, of `List.sort` given a second argument and of a request whose only field is its `Reply`: §11.5.
- A hole's help writing its type's `toString`, the left operand of `<>` beside a `String` having that help, and a reserved word in a hole told so: §2.5, §11.5.
- A doc example that does not compile saying its line and column: §11.2.
- `:processes` writing a comma before the bytes, `Counter.serve receiving, 3120 bytes`: §11.2.
- A path in a command a help gives, or after an option a refusal names, written as a shell word, `ern config --config-dir 'no such dir'` and `--source-root 'My Projects'`: §11.1, §11.7.
- A `--config-dir` of `ern run`, `ern shell` or `ern test` that names nothing refused with the `ern config` that makes it: §11.7.
- The help of an `import` or an `open` written after an operator, `1 + import List`, and a nearest name's help offering no namespace of the session's, `$Input1_1`: §11.5.
- `ern format` writing a field given or matched by its own name as a pun, and a head's result type on a line of its own where it does not fit beside its parameters: §11.6.
- `ern format` measuring each line of a doc block's example with its indentation and `/// `, and counting no comment that ends a line in its width: §11.6.
- A package installed once by `ern install`, used in any directory with no manifest: §11.9.
- `ern install` with no argument saying that no package is installed, its copy of a directory passing over a name that begins with a dot, a run's refusal of a module of a package not built ending as the build's, and a build removing a stale `.erc` at a named package's namespace: §11.9.
- A compiled module at a named package's namespace under another root of the load path refused, and each refusal at a named package's namespace ending `give leaf another name`: §11.2, §11.9.
- `ern unpack` saying a link it removes, `removed the link lib/epx`, an entry it refuses stopping no other, and its lines said before its refusals: §11.9.
- A read of standard input whose caller ended or restarted dropped: §12.1.
- A peer's name holding none of the fourteen characters, and a node whose carrier cannot start saying `the node did not start`: §12.5.
- A member's qualified name in a form, and the form's version: Appendix H.

### The library

- A declaration's own `since` later than its module's: Appendix E.0.
- A foreign value written as its term, an `Other(text)` on one line, and a log line under `Test.capture` with no time: Appendix E.1, Appendix E.24.
- `Io.log`, a line to standard error with the time first where the job's lines carry one, and `Io.errorText`, an `Io.Error` in words: Appendix E.1.
- `String.lines` splitting by the bytes, and `endsWith` and `stripSuffix` reading from the text's end: Appendix E.5.
- `Char.isAsciiLetter`: Appendix E.6.
- `Fs.open`, `Fs.readAt`, `Fs.statOpen` and `Fs.close` in place of `Fs.readRange`, and `Fs.sync`: Appendix E.17.
- An empty path answering `Left(NotFound)` in each function of `Fs`, and an empty `workingDirectory` in `Os.start`, `Os.startTerminal` and `Os.run`, where it answered `Left(Invalid)`: Appendix E.17, Appendix E.23.
- The `Forever` forms answering `Left(Closed)`, a read or an accept whose caller ended or restarted dropped, and `Os.run` killing its program at its caller's restart: Appendix E.18, Appendix E.23.
- `Os.run` answering `Left(Other("error:system_limit"))` at a full table of processes, where it faulted its caller: §12.5, Appendix E.23.
- `Tcp.listenTls` refusing a key that is not the certificate's, and what arrives unread as a socket ends: Appendix E.18.
- A listener over TLS serving a certificate and a key written over its files within 2 minutes, with no restart: Appendix E.18.
- `Tcp.write` answering as the host's send does, its milliseconds able to wait on the far end's taking of its own bytes, the watermarks counting the bytes of TLS's records, and a write of no bytes sending nothing: Appendix E.18.
- A host text whose last label is digits alone, `999.1.1.1`, answering `Left(Invalid)` from `Tcp.listen`, `listenTls`, `connect` and `connectTls`, where it was looked up: Appendix E.18.
- A socket's buffer for receiving grown by the kernel to match the rate at which the program reads, and kept at its start by a program that reads slower than the far end writes, where it was said to grow as the socket is read: Appendix E.18.
- `Process.owned` listing each resource once: Appendix E.21.
- `Process.status`'s `queued` counting a standing fault and a restart asked for, and its `memory` leaving out a waiting message's binary: Appendix E.21.
- The frame a compute's caller adds joining a run it continues, so a function written on the compute's line and its caller have one line: Appendix E.21.
- A supervised child's `restarting` keeping its supervisor's ask: Appendix E.22.
- `Os.getEnv` in place of `Os.environment`: Appendix E.23.
- `Os.workingDirectory` naming no symbolic link, whichever path reached the directory: Appendix E.23.
- A started program killed with its helper on Linux where the helper is killed from outside the run: Appendix E.23.
- `Fs` looking at a path before it opens it, `Invalid` answered before any other, and an open file, a socket or a program started for a caller that restarted before the answer living on: Appendix E.17, Appendix E.18, Appendix E.23.
- `Os.run` killing the process it keeps, either still listed as it answers: Appendix E.23.
- `Test.equal`'s failure where the two texts are the same, `got another value written the same`: Appendix E.24.
- `Code.running` taking a `fn` whose result is a type variable found nowhere else in its type, a loop's: Appendix E.28.
- `Http` leaving the toolchain's libraries for the package `http`: Appendix G, Appendix G.11.
- `Json.format` and `Json.encode` writing U+007F to U+009F and §2.1's other refused characters as themselves: Appendix G.6.
- `Markdown.located`, a tag's first letter an ASCII letter, and `parse` taking time that grows with a list's items and not with their square: Appendix G.2.
- `Markdown.text`, the inlines' plain text: Appendix G.2.
- `Uri.percentEncode` and `Uri.percentDecode` in place of `Uri.encode` and `Uri.decode`: Appendix G.12.
- `Regex`, a library over the host's `re`, whose pattern matches code points, an empty match stepping past a CR LF as the host does: Appendix G.13.

### The guides

- A name or a field joined to a string literal written in a hole, a chain of `<>` that joins a literal to a name one interpolation, and a long string's split: `guide/style.md`.
- What an address given to foreign code costs, and two ways to give one that ends: `guide/language.md`, §8.5.

## 0.12.0, 2026-11-29

Ernest 0.12.0 is the release of what a first program meets, and of a server's edges. A mistake a first program makes is answered with what to write: an unknown qualified name with the nearest name its namespace exports, and an `=` after an expression, a `->` after a function's parameters, an `after` outside its clause and the name `import` each with a help line. `Tcp` reads a host one way, as `Tcp.ipAddress` reads an address. A fault sent to a listener, a socket or a started program ends it, a close answers once its bytes are with the kernel, and a foreign module that does not load is named in the fault.

A program written for 0.11.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.12.0 and one of 0.11.0 do not connect, as two minor releases never do. Ernest 0.12.0 runs on Erlang/OTP 29, and on Linux a node needs a kernel of 5.3 or later. It is tested on Linux; on macOS the same steps are expected to work, and nothing there is verified.

No name and no type of the library changed, and the language refuses nothing it accepted.

These answers changed. `Tcp.listen`, `Tcp.listenTls`, `Tcp.connect` and `Tcp.connectTls` answer `Left(Invalid)`, with no lookup, for a host that `Tcp.ipAddress` does not read and that the host's own reader of addresses takes for one, `127.1`, `0177.0.0.1`, `0x7f.0.0.1`, `127.0.0.010` or `0`, or that holds `:` or `%`, `::1%1`: such a text was read as an address, or looked up.

A fault sent to a listener, a socket or a started program, by a fault in an adapted address's function or by a message foreign code sent it that fails its check, ends it as a `kill` does, with the reason `Fault(cause)`, where the fault stood unread and the resource lived on; a process waiting in `Tcp.acceptForever`, `Tcp.readForever` or `Os.readForever` on it faults with the fault's cause.

`Tcp.close` over TCP answers once its bytes are with the kernel, where it answered up to a second later, and a close or a kill of a socket whose TLS handshake failed answers at once, where it took 5 seconds. A foreign call into a module that the load path holds and the host cannot load faults with `foreign function m:f/n: m's on_load function failed` or `foreign function m:f/n: the host cannot load m.beam`, where it faulted with `raised error:undef`.

On a node, an `Os.exit` that an adapted address's function calls once the end's wait is over gives the node its status, where the node ended with 0. A fault in the wrap of a `monitor` that such a function made, its target on another node, is the target's, where it ended the process kept for the address or was lost.

These texts of a job changed. An operator, a `compare`, a prefix `-` or a requirement that resolves to another module's member declared without `export` is refused as `Bank.Money.+ is a member Bank keeps private`, with the help that names `export fn Money.+`, where it was told that the type has no such member; so is a `derives compare` over one. A name under `Prelude` that names nothing is `unknown name Prelude.sned`, `unknown type` or `unknown constructor`, where it was `the prelude declares no sned`.

A `->` after a function's parameters is ``a function's result type follows `:` and its body `=`, not `->` ``, where it was ``a function's result is annotated with `:`, not `->` ``. `#(x = 1, y = 2)` and `if c then x = 1 else x` are refused at the `=`, with ``expected `,` or `)` instead of `=` `` and ``expected `else` instead of `=` ``, where the first was a tuple of one component and the second an `if` without an `else`.

A `receive` guard that orders a type variable of the function's signature is refused as §6.3 has it, where it was told that the operand type is not determined. A qualified name of the module's own that it does not declare is `unknown type` alone, where a second error told it to write the name bare. The help of an operand bound by a pattern is `annotate the value where it is bound`, and the first of two `after` clauses has no help.

At the prompt, `:browse` writes a parameter given as a pattern as `_ : T`, as `ern doc` does; an unknown name under a loaded module is no longer answered with the `:load` of the module above it; `#(1` and Enter takes another line; and two errors of one input or command are parted by an empty line.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.11.0 is the report's diff, `git diff v0.11.0 v0.12.0 -- report/`.

What changed:

### The language and the report

- A member taking `export` as a function does, a derived member exported with its type, and where an operator and a requirement find a member: §4.2, §4.8.
- The help of an operator whose operand type nothing fixes reading its right operand, and the `let` form for a local a `let` binds by its name: §4.8.
- What an adapted address's function opens, spawns or asks of the runtime, the process a node keeps for the address, and a fault that process meets: §6.5.
- A fault in an adapted address's function ending a resource's process, and reaching a foreign process as an exit signal or a message: §6.5, §8.4.
- A wrap's fault and a delivery's reaching a recipient with no wait of Ernest's, and a wait in a function the runtime applies: §6.9, §7.4.
- The process a fault is for: §7.3, Appendix F.
- A termination that cuts short an end taking the status of an `Os.exit` since the end began, and the host's interrupt ending the program by its signal: §8.6, §11.8.

### The toolchain and the shell

- The nearest name a namespace exports as the help of an unknown qualified name, type or constructor, a name under `Prelude` among them, and `:browse`'s line at the prompt where none is near: §11.5.
- The help of an `=` after an expression and after a call's argument, of a `->` after a function's parameters, of a refused `after`, and of the name `import`: §11.5.
- The help that names `Process.run` at a top-level `let`, a `receive`'s help there, the help that writes the lambda for a call given whole to `spawn`, and the block that discards a lambda's value where `Unit` is expected: §11.5.
- The refusal of a member its module does not export, a `derives` over one among its uses: §11.5, §4.2.
- An empty line after each error but an input's last at the prompt: §11.5.
- The `:load` that answers an unknown name, for the longest module the session has not loaded: §11.2.
- The host's reports of a failed `on_load` function written: §11.
- When a foreign module's `on_load` function runs, and the causes of a module the host cannot load: §12.3.
- The form's version moving with the release in which what a definition hashes to changed: Appendix H.

### The library

- A host read as `Tcp.ipAddress` reads an address, and the texts the four that open a socket refuse: Appendix E.18.
- `Tcp.ipAddress` answering `None` for a decimal number with a leading zero: Appendix E.18.
- A fault ending a listener, a socket and a started program, and what a call waiting on one answers: Appendix E.18, Appendix E.23.
- When a close answers, the closer's looks, and the host's wait after its own alert: Appendix E.18.
- A fault met at a `Clock.sleep`: Appendix E.15.
- `Http.target` reading an absolute form's and a `CONNECT` request's authority as written: Appendix G.11.
- Which libraries the toolchain holds, any other being a package: Appendix G.
- The draw of `Peer.computeAnywhere` named beside the generator among the choices a section states whole: Appendix E.0.

### The guides

- Erlang's forms beside Ernest's, a table: `guide/language.md`, §10.
- An exported member, and an abstract value shown outside its module: `guide/language.md`, §7.2.

## 0.11.0, 2026-11-26

Ernest 0.11.0 is the release of packages, and of the language, the library and the toolchain held against each other. A package is a directory with a manifest, `package.conf`, which names the packages its modules use, and `ern unpack` puts each under `lib` from its archive. In the library a function that subscribes says so in its name, one that waits without a limit is named `Forever`, and a socket, a listener or a started program that has ended answers `Left(Closed)`. `Bool` has an order. Foreign code's messages are checked at the type their address crossed at. A fault's line names its process, and a deadlock's report and `:processes` say who waits on whom. The shell edits an input of several lines, and every job says a refusal in one form. With it come the sentences of the report that were silent.

A program written for 0.10.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.11.0 and one of 0.10.0 do not connect, as two minor releases never do. Ernest 0.11.0 runs on Erlang/OTP 29, and on Linux a node needs a kernel of 5.3 or later. It is tested on Linux; on macOS the same steps are expected to work, and nothing there is verified.

These names of the library changed. `Peer.computeAt(name, f, ms)` is `Peer.compute(name, f, ms)`, and what was `Peer.compute(f, ms)` is `Peer.computeAnywhere(f, ms)`. `Process.faults` is `Process.subscribeFaults`, `Os.termination` is `Os.subscribeTermination`, `Reply.process` is `Process.fromReply`, `List.span` is `List.splitWhile`, `OrderedSet.min` and `OrderedSet.max` are `OrderedSet.minimum` and `OrderedSet.maximum`, and `Ets.owned` is `Ets.ownedCount`.

These types changed. `Random.nextInt` and `Random.nextFloat` answer the seed first, `#(Seed, Int)` and `#(Seed, Float)`, and `nextInt` draws from 0 to below its second argument, so `Random.nextInt(seed, 5)` is written `Random.nextInt(seed, 6)`; a bound below 1 faults. `Int.toStringBase` answers a `String`, and faults for a base outside 2 to 36. A command's `environment` is an `Os.Environment`: `Os.Inherited(variables)` where it was a list, or `Os.Only(variables)` for those variables alone. A pattern writes `Io.NotLoaded(_)` for `Io.NotLoaded` and `Process.Calling()` for `Process.Calling`. A `match` that covers `Process.Activity` names `Suspended`, and one that covers `Json.Error` names `RepeatedMember`. A `FaultReport`'s `callee` is an `Optional(Process.Callee)`, `Faulted(site)` or `Ended(site)`.

These answers changed. `Bytes.toHex` writes lower-case letters. `Io.show` writes a process as `<process.84>` and an address as `<address.84>`. `Json.parse` answers `RepeatedMember` for an object that names a member twice, where it kept the last. A function of `Tcp` or `Os` that answers an `Either` answers `Left(Closed)` for a socket, a listener or a started program whose process has ended, where it faulted its caller. `Http.writeRequest` and `Http.writeResponse` answer `Left(Protocol(Malformed))` for a header's value that holds a carriage return, a line feed or U+0000, where they faulted. `Tcp.close` answers once the socket's bytes are with the kernel or dropped, where it answered as it was called. `Os.run` given 0 milliseconds answers `Left(Timeout)` and starts nothing, where it started the program.

A failed read of standard input faults the process that asked, where it faulted the entry process. Foreign code gives and takes a `Set` as a set of Erlang's `sets` in its version 2, with no `{set, S}` around it, and a foreign function whose module the host lacks faults with `foreign function m:f/n: no module m on the load path`.

The language refuses three things it accepted. A name twice among a function's parameters, `fn f(x : Int, x : Int)`, is refused. A module at the namespace of a library's module that another library's module uses, a program's `time.ern` beside `Http`, is refused where it is compiled or loaded, and at a node's start whether or not the program uses `Http`: the module is renamed. A spawn or a compute on a peer whose function receives a socket's, a listener's or a started program's messages is refused, the three message types being bound to their node.

These options and texts of a job changed. `--main` takes the function's name alone, `--main check`, and refuses `--main Tools.check`. A refusal of a command line ends by naming `ern <job> --help`, and the job's usage is not written after it. A path that names nothing is `no such file or directory`, where it was `no such file` or `no such directory`. A fault's line reads `the process of Counter.worker:23 faulted: division by zero`, where it began with the site; the entry process's line is as it was. `ern test` writes a last line that counts its cases, `14 cases, 2 failed`, and refuses a module whose source has changed since it was compiled. `ern build file.ern` fails where a module the file uses has a source changed since its `.erc` was compiled. `ern build` writes each `removed build/old.erc` without `--verbose` too.

`ern config --config-dir dir` on a directory that exists prints its public key and exits with status 0, where it failed. Under `--libs-dir` an application is its directory's name up to its first `-`, so `foo-bar` and `foo-1.0` are one application, and the two together are refused. `ern build`, `ern doc`, `ern run`, `ern test` and `ern shell` started in a directory that holds a `package.conf` read it as a manifest, and a job that walks a directory passes over a `lib` beside one.

A node's `ernest.conf` holds no `public-key` and no `utilization`, and a node refuses a file that holds either, `the file has the unknown field public-key`: remove both fields. The node's key is `private-key.pem`'s, and `ern config --config-dir dir` prints its public key for another node's configuration to list. A node measures how busy it is by its run queue, and a program that wants another measure sets it with `Peer.setUtilization`.

A script that points inside an installation finds another tree than 0.9.0's. The toolchain's modules stand under `lib/ernest/build`, `build/toolchain/<part>/ebin`, `build/shared/ebin`, `build/nodes/ebin` and `build/runtime/ebin`, where they stood under `lib/ernest/erl/<part>/ebin`, and the helper that runs a program is `lib/ernest/build/runtime/priv/ern_exec`. The standard library, the shell and the libraries stand under `lib/ernest/build` as before. Since 0.10.0 the build's own modules moved from `build/toolchain/cli/ebin` to `build/toolchain/builder/ebin`.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.10.0 is the report's diff, `git diff v0.10.0 v0.11.0 -- report/`.

What changed:

### The language and the report

- Principle 1 overriding where a rule would make what is written mean other than predicted, and what principles 2, 3 and 5 say of a second way, of what a call supplies unwritten and of a constructor a covering `match` names: §0.
- The toolchain held to principles 1 to 3, and a rule of Ernest's own holding at the host's limits: §0.
- A wait of the runtime's own on a party outside the program ending without that party: §0.
- `Bool` ordered, `false` before `true`, in `<`, in a derived `compare` and in a `receive` guard: §3.10, §3.5, §6.3, §9.6.
- A type of several constructors taking a type's name for one of them, and the help where a type's one constructor is named as a type: §3.1.
- `==` on a value of an abstract type outside its module, and what makes a type hold a function, an address or a reply: §3.10, §4.4.
- A socket's, a listener's and a started program's message types bound to their node, and a peer's mailbox type, result type and captured types read at their definition's end: §3.11, §3.9.
- A program's module that hides a library's module another module uses refused, the root one namespace, and the help where a module hides the one a name meant: §4.2, §11.1.
- A name appearing once among a function's parameters: §4.5.
- A top-level binding generalized where its initializer is a tuple, a list, a record update or a fill of values: §4.6.
- What foreign code promises of a function it was given and of a value at a type variable: §4.7, §8.4.
- The helps of a requirement's errors, of a mark written where none is, of an operand whose type nothing fixes and of a `receive` with an `after` alone: §4.9, §4.7, §4.8, §6.3.
- An operations record stated with the fill that makes it: §5.6.
- A guard read neither for redundancy nor for coverage, and the patterns a `match` that does not cover its type is told it lacks: §5.9.
- A `send`, a call and a `Down` to another node waiting where 1 MB waits to be sent there, and what a death and a node's end do with what is not yet placed: §6.2, §6.6, §8.7.
- An adapted address keeping nothing alive on the node that made it, and a fault in its function passing a message sent before it: §6.5.
- A process found through `Code.running` of the function it runs, and what an exported function `Code.running` takes grants: §6.5, §6.10.
- No `Restarted` after the `Down` of a death, two deaths' `Down`s in no order, and a `demonitor` ending the monitors whichever function asked for them: §6.9.
- A fault's cause stated with its rule, a failed read of standard input faulting the process that asked, and what a function answers for an argument outside its domain: §7.4, §12.1.
- What foreign code sends to an address checked at the type the address crossed at, in a process of the check's own, and what a function that crossed returns to foreign code crossing as an argument does: §8.4, §6.4.
- A deadlock found within 100 milliseconds or a second, `Process.run`, `Test.faults` and `Code.load` among its waits, and none found while a shell holds the terminal: §8.6.
- A termination ending the end's flush of pending output: §8.6, §12.4.
- A node that stops in order: what its peers are told, what reaches it meanwhile, and a `Down` its end drops read as `Unreachable`: §8.7, §6.9.
- A top-level function's qualified name in its hash, the hash of the type an address crossed at, and the form's version 3: §8.7, Appendix H.
- What enters the prelude, `Io.debug` the standard library's, and `<>` on a list the runtime's own: §9, §9.4, §9.6.
- What the runtime adds where it keeps a promise the host does not make, the cost of a raise, of a fault, of a record update and of foreign code's checks, and which process pays: §10, §12.9.
- The glossary's terms of a package, of foreign code, of a wrap and of a process a session started: Appendix F.

### The toolchain and the shell

- A package, its manifest `package.conf`, the root package and its named packages under `lib`, their place on the load path, their namespaces, what `ern build` holds them to, and what a version promises from 1.0.0: §11.9.
- `ern unpack`, which puts each named package under `lib` from its archive, checked against its `sha256`: §11.9, §11.
- `--package-dir` of `ern run`, `ern test` and `ern shell`: §11.9, §11.7.
- A refusal written after its job's name, one cause one text in every job, and a refusal of a command line's form naming the job's `--help`: §11.
- A path that names nothing refused as `no such file or directory`, and a name that reaches no regular file never opened as one: §11, §11.7.
- A path of the command line made absolute and resolved once, and a control character in a refusal written as its escape: §11, §11.5.
- What a job trusts, holding what it reads to no owner and no mode but for three tests: §11, §12.5.
- The host started without `ERL_OTP29_FLAGS`, `ERL_ROOTDIR` and `ERL_MAX_PORTS` too, and what it logs written with its time: §11.
- A single-file build compiling the source it is given and no other, and failing where a module it uses has a source changed since its `.erc` was compiled: §11.1.
- A stale `.erc`'s removal said with `--verbose` or without, the advice where a `.erc` holds another namespace, and a file whose name does not end in `.ern`: §11.1.
- A file refused for a taken segment of its namespace, by the first such segment and the part of its path to rename: §11.1, §4.2.
- `--main` taking the function's name alone: §8.1, §11.2, §11.7.
- `ern test` refusing a module whose source has changed since it was compiled, counting its cases on its last line, and naming the case that started a process that faults: §11.2, §11.8.
- A fault's line naming `the process of` its spawn site, the callee where the cause says how it ended, and the peer of a callee on another node: §11.2, §6.6.
- `ern run --verbose` saying how many processes the end ended, and `--verbose` naming the manifest and each named package a job read: §11.2, §11.1.
- An application under `--libs-dir` named up to its first `-`, and where the host finds an application's `priv`: §11.2.
- The runner's section in seventeen numbered parts, `ern reload` and `ern stop` the last: §11.2.
- `:keys`, `:browse` alone, and `:processes` saying each call's callee, whether a time ends it and its age, and each cycle of calls without limit: §11.2.
- An input of several lines edited by its lines, `Home`, `End`, `Delete` and `C-g`, the history's walk and its search, and an input taller than the screen: §11.2.
- What `:load` and `:reload` answer, a line for each module and each failure once, the interrupt killing the evaluator that runs, and a source that appears for a module loaded compiled: §11.2.
- A shell given a file saying which of its modules' sources have changed, and where it finds a source without `--source-root`: §11.2.
- `Os.exit` on a shell's own node, and a killed input's waiting frame: §11.2, Appendix E.23.
- The history's and the startup files' refusals, each with its text, held to a mode and no owner: §11.2.
- `ern reload` and `ern stop` refusing an `ernest.pid` that is not their user's own or is a link: §11.2, §12.5.
- `ern config` printing the public key of a directory that exists, and changing nothing there: §11.3, §11.7.
- `--doc-root` of `ern doc`, a module that fails stopping no other, a parameter written as a pattern shown as `_`, and a module `Index` refused where its document would be the listing: §11.4, §11.7.
- How a diagnostic prints a name, and the code it writes with each name in its shortest resolving form: §11.5.
- A parse error naming the token it found by its kind, the errors that end a module's check, and the helps at `++`, at a private name and at a lambda that receives: §11.5.
- `--verbose` of `ern format`, and a file it cannot read left as it is: §11.6, §11.7.
- A comment that ends its line before a bracket's first item putting that item on a line of its own: §11.6.
- `ern test` ending by the signal that cut short a run's end: §11.8.
- `public-key` and `utilization` gone from `ernest.conf`, and a certificate made from the key where the directory holds none: §12.5, Appendix C.
- A node's refusals of a mode, each with the `chmod` that mends it, of a link at `ernest.pid`, and of a Linux without `pidfd_open`: §12.5.
- A reload refused where the key or `listen` changed, each with its text, and a removed peer served until the host has closed its connection: §12.5, §8.7.

### The library

- The names held against each other: `Process.subscribeFaults`, `Os.subscribeTermination`, `Process.fromReply`, `List.splitWhile`, `OrderedSet.minimum` and `maximum`, `Ets.ownedCount`, and `Peer.compute` on a named peer beside `Peer.computeAnywhere`: Appendix E.2, E.21, E.23, E.25, E.27, Appendix G.1, §9.5.
- A function that waits on what is outside the runtime taking the milliseconds that bound its wait, or named `Forever` and taking none: Appendix E.0 shape rule 8.
- What makes a module the standard library's, a choice stated whole only where the language, the toolchain or the host makes it, the two names kept beside a composition, and the shape rules holding in every library: Appendix E.0.
- `NotLoaded(text)`, and the constructors of `Io.Error` that each system module answers: Appendix E.1, §8.7.
- `Io.show` writing a process as `<process.84>`, with its peer's name where it is of another node, and `Io.debug` listed with its module: Appendix E.1.
- `List.findIndex`, `List.minimum`, `List.maximum`, `List.tryForEach`, and the order in which a list's functions call theirs: Appendix E.2.
- `String.toAsciiLower` and `toAsciiUpper`, `Char`'s too, and `Char.isMark`, `isNumber`, `isPunctuation`, `isSymbol`, `isSeparator` and `isControl`: Appendix E.5, E.6.
- `Int.toStringBase` answering a `String` and faulting for a base outside 2 to 36: Appendix E.8.
- `Random.nextInt` and `nextFloat` answering the seed first, `nextInt` below its bound, and the generator's draws stated: Appendix E.13.
- `Path.from`, and `parent` and `name` of `Path("")`: Appendix E.14.
- `Terminal.width` over the tables of Unicode 17.0: Appendix E.16, §10.
- A file copied onto itself keeping its content, `Fs.remove` answering `Left(Exists)` for a directory that is not empty, and `Fs.makeTempDir`'s directory holding nothing as its path is answered: Appendix E.17.
- `Tcp.acceptForever`, `Tcp.readForever` and `Os.readForever`: Appendix E.18, E.23.
- A socket, a listener or a started program that has ended answering `Left(Closed)`, and a `Forever` form faulting: Appendix E.18, E.23, §7.4.
- `Tcp.close` answering once the socket's bytes are with the kernel or dropped, and `Tcp.closeListener` and `Os.closeInput` once the close is made: Appendix E.18, E.23.
- `Tcp.read` answering one piece, what an unread socket holds, a failed write losing what had arrived, and `accept` at the limit of open files: Appendix E.18.
- `Tcp.ipAddress`, the form of the host `Tcp.remote` answers, and a renegotiation over TLS 1.2 refused: Appendix E.18.
- `Bytes.splitOnce`, and `Bytes.toHex` in lower case: Appendix E.20.
- `Process.Calling` with its callee, whether a time ends its wait and its moment, `Suspended`, `Process.peer`, and `status` of a process the runtime did not start: Appendix E.21.
- A `FaultReport`'s `callee` a `Callee`, `Faulted` or `Ended`, a cut trace's last line, and what the host says of a raise on a trace's first: Appendix E.21, §12.3.
- A supervisor's child that waits to run again, and a group no process runs: Appendix E.22.
- `Os.Environment`, `Inherited` or `Only`, as a command's `environment`: Appendix E.23.
- A started program killed by the host's kill signal with its process group, what a write that timed out leaves, an echo under a terminal, and `resize` on a program whose process has ended: Appendix E.23.
- `Test.faults` carrying the trace of another fault beneath its case's line: Appendix E.24.
- `OrderedMap.minimum` and `maximum`: Appendix E.26.
- A telling opening no connection, and a find, a spawn, a compute and a utilization waiting as a `send` waits: Appendix E.27.
- `Code.load` answering `Left(NotAFile)` for a named pipe, a device or a socket, and `Left(Invalid)` for a module at a named package's namespace and for one that hides a library's: Appendix E.28.
- A library written elsewhere used as a package, and the four libraries the toolchain's own jobs call: Appendix G.
- `Markdown.parse` answering no empty block, and `roff` one line at least: Appendix G.2.
- `Ansi.clearRow`, and `Utilization.cpu` answering `None` where the host's service does not answer in time: Appendix G.3, G.4.
- `Json.RepeatedMember`, an object that names a member twice an error: Appendix G.6.
- `Crypto.sha256` and `Crypto.bitXor`: Appendix G.9.
- `Http.filePath`, `Http.elements`, a target's path and query percent-encoded as it is read, the chunked coding's lines, and `Protocol(Malformed)` from a write: Appendix G.11.
- `Http.reason` by IANA's registry, `Http.date` faulting outside the years 0 to 9999, and a header's name compared in ASCII case: Appendix G.11.
- `Uri.encode` and `Uri.toString`: Appendix G.12.

### The runtime

- A `Set` crossing to foreign code as a set of `sets` in its version 2 with nothing around it, a `Process` as its pid, and how foreign code sends to an address and calls a function: §12.2.
- A foreign function whose module or function the host lacks faulting with a cause of its own, and a return's mismatch naming the part that fails: §12.3, §8.4.
- A deadlock's report naming each group's callee, and the faulting process's: §12.4.
- A frame of a process that waits in a `receive` naming the `receive`'s own line: Appendix E.21.
- `Escape` delivered after 50 milliseconds, a paste ended after 200, a paste bracketed only where standard output is the terminal too, and `C-c` delivered as `Interrupt`: §12.1.
- A loss run once the host has closed the connection, and a node's end telling one peer after another: §12.6, §10, §8.7.
- The run queue the one measure of how busy a node is: §12.8, Appendix E.27.

## 0.10.0, 2026-11-10

Ernest 0.10.0 is the release of what building and running ernest-httpd taught. A node lives at the host's limits, of processes, of ports and of open files, each request past a limit answered with the host's refusal. A qualified name resolves from the writer's namespace outward and is written in its shortest form. `kill` takes a `Process`. `Process.run` answers a worker's value or the reason it ended, and `Test.capture` what a run wrote. A program is started with its environment and its working directory, and sent a signal. Text is read from bytes that are not all UTF-8. `libs/uri` reads a URI reference, and `Http` reads a target and cookies and writes to a socket. A listener takes the largest backlog the host keeps. What the host logs goes to standard error. With it come the sentences of the report that were silent, and what was decided before the release.

A program written for 0.9.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.10.0 and one of 0.9.0 do not connect, as two minor releases never do. `kill` takes a `Process` and `Process.kill` went, so a site that holds an address writes `kill(Process.fromAddress(worker))`. A qualified name is written in its shortest resolving form from its module's place: one written longer is refused, and its help writes the short one. No segment of a module's namespace is a taken one at any depth, so a module at `fides/io.ern` is renamed. `Os.Command` has `environment` and `workingDirectory`, so a command written whole names them, and `Os.command(program, arguments)` writes one with the defaults, updated with `..` for a field it sets.

`Http.ReadError` is `SocketError`. A pipe into a parenthesized pipe is a value applied, `x |> (a |> f)` being `f(a)(x)`, so a program that meant `f(x, a)` writes `x |> f(a)`. An `or` inside a pattern is refused, and the clause's alternatives are written out whole. A `receive` in the function given to `Test.faults`, where nothing fixed its mailbox type, is refused as a spawned function's is. `Terminal.subscribe` answers `Left(Other(text))` where the terminal's mode cannot be set, and a request of `Fs`, `Tcp`, `Os` or `Terminal` at a full table of processes answers `Left(Other("error:system_limit"))`. A job the hangup ends exits with 129, and one whose standard output or standard error can no longer be written with 141.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.9.0 is the report's diff, `git diff v0.9.0 v0.10.0 -- report/`.

What changed:

### The language and the report

- A qualified name resolved from the writer's namespace outward, written in its shortest resolving form, and no segment of a module namespace a taken one at any depth: §4.2, §11.1, §11.5, Appendix F.
- `kill` taking a `Process`, and a `Process` the identity `kill` ends: §6.5, §6.9, §9.5, Appendix E.21.
- A pipe's right-hand side, and a lambda, an `if` or a pipe in parentheses a value applied: §5.7, §5.1, Appendix H.
- An `or` standing between a clause's whole patterns: §5.10, §11.5.
- A restart going on without a wrap the runtime has no room to apply: §6.9.
- A request a rule refuses faulting its process, a failure no request stands behind faulting the entry process, and a failure in the runtime faulting with the host's class and reason: §7.4.
- A refused load's values taken back, and a read of one faulting: §7.4, §11.2, Appendix E.28.
- The shell's code crossing to the node it attaches to as a program's does, and a top-level binding staying the node's: §4.6, §8.7, §11.2, §12.7.
- A value reclaimed in two generations, a waiting process collected where the host lets go a value it references, and what a `kill`, a wrap's delivery and a raise cost: §10.
- A wait of the node's own on what the host does not signal a time the report states: §0.
- A use site's qualified name in its shortest resolving form, and the root tie by the load path: §4.2.
- A patch release's floor stated once: §8.7, §12.5.
- The report's glossary: `authority`, `interrupt`, `percent-encoding`, `termination`, `URI reference`, and `segment` with TCP's: Appendix F.

### The toolchain and the shell

- A word of the command line that is not UTF-8 refused, and a `.erc` whose code the host will not load no compiled module, compiled again by a build and refused by a run: §11, §11.1, §11.2, Appendix E.28.
- What the host logs as a warning or worse written on standard error, and which of its reports are not written: §11, §11.2, §12.1.
- The cases a module is recompiled in, a qualified name that would resolve elsewhere among them: §11.1.
- `--verbose` of `ern run` and `ern test`: §11.2.
- An example's declarations the longest run of its first paragraphs that parses: §11.2.
- A node holding the shell of its own build from its start, and the shell's start line: §11.2.
- A load or an arrival past the host's limits ending the node with status 1: §11.2, §11.8.
- A reloaded module's two versions, and a peer finding a definition in the latest version whose bindings have their values: §11.2.
- `:processes` listing each process's memory: §11.2, Appendix E.21.
- The help lines for a name written longer than its shortest form, and for a root module a nearer one hides: §11.5.
- A type name printed plain where it is the module's own or the prelude's: §11.5.
- The formatter's rules for a line opening with a bracket or `else`, and for an item that opens a brace: §11.6.
- The statuses: the hangup's 129, a stream that is gone's 141, the shell's and an attached shell's: §11.8.
- The runtime's schedulers, the limit of open files, and what a run loads at its start: §12.
- Keys the host can no longer read ending the program by the hangup's signal, a subscription claiming the terminal as it is made and giving the claim back where it is refused, and the host's log handler writing through the job's standard output: §12.1.
- `limits` in `ernest.conf`, the node's limits of processes and ports, what a full table answers, a node that dials from a full table, the carrier's acceptor at the limit of open files, and what a node says: §12.5, Appendix C.
- The cookie on the node's command line: §12.5.
- A code frame carrying the host's module and function of each foreign declaration: §12.7.
- A `Segment`'s form, and a pipe's callee the right-hand side's head: Appendix H.

### The library

- `String.stripPrefix`, `String.stripSuffix`, `String.drop`, `Bytes.drop`: Appendix E.5, E.20.
- `String.fromUtf8Lossy` and `String.fromUtf8Piece`: Appendix E.5.
- `Process.run`, `Process.status`'s `memory`, `Process.live`'s processes, a waiting frame's line, and what `Process.faults` delivers: Appendix E.21.
- `Test.capture`, and `Test.faults` running its function as `Process.run` does, marked: Appendix E.24.
- `Os.command`, `Os.signal`, `Os.Command`'s `environment` and `workingDirectory`, a program found in the environment it starts with, a write after an exit no read has taken, and an empty `workingDirectory` `Invalid`: Appendix E.23.
- `Fs.makeTempDir`: Appendix E.17.
- `Json.encode`, and `format`'s order of an object's members: Appendix G.6.
- `libs/uri`, `Uri.parse`, `Uri.parseAuthority` and `Uri.decode`: Appendix G.12.
- `Http.target`, `Http.cookies`, `Http.cookie`, `Http.chunk`, `Http.writeRequest`, `Http.writeResponse`, `Http.writeChunk`, `Http.http11`, `Http.defaultLimits`, `SocketError`, and a head read on from the line under way: Appendix G.11, E.0 shape rule 11.
- `Code.running` finding the processes of a definition of `f`'s name whose mailbox type is `f`'s, on any version: Appendix E.28.
- `Code.load` answering `Left(Invalid)` for a `.erc` the host will not load: Appendix E.28.
- A listener's backlog, and what the kernel does past it: Appendix E.18.
- A socket's end at a full table, the host's TLS loaded as the host loads it, and a run's first request over TLS at a full table: Appendix E.18.
- `Float.atan2` at the origin: Appendix E.9.
- `Terminal.subscribe` where the host cannot serve it: Appendix E.16, §12.1.
- `Foreign.atom` past the host's atoms: Appendix E.12.
- `Supervisor`'s restart limit counted as `restarting` counts: Appendix E.22.
- A value the host gives once as the program starts a value, `Os.arguments`: Appendix E.0 shape rule 2.
- `Other(text)` holding a file of the host's own as the host writes it: Appendix E.1, E.18.
- The eleventh shape rule, a library's error that wraps `Io.Error`: Appendix E.0.

### The runtime

- A program's process group killed as the host reports its exit, before its outputs end: Appendix E.23.
- A restart ending the captures its run began, as the caller's end does, and a capture written back at the run's end: Appendix E.24, §8.6.
- A `receive` without an `after` the host's own, its waiting frame naming the last call before the wait: Appendix E.21.
- A socket's closer made with the socket, the gateway's worker as the connection opens, and a peer's restart waited for in the worker: §12.5, Appendix E.18.
- A stream that can no longer be written ending the program, by the hangup's signal where it was a terminal: §12.1, §11.8.

## 0.9.0, 2026-11-03

Ernest 0.9.0 is the release of the first program built against an installed Ernest by a repository of its own: ernest-httpd, which serves ernest-lang.org over TLS, and what it asked of Ernest on its way, TLS in `Tcp`, a program under a pseudo-terminal in `Os`, and four libraries, `base64`, `crypto`, `time` and `http`. With it come a constructor shown with its module's name, a read given no time that has run out as it begins, and sentences of the report where it was silent.

A program written for 0.8.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.9.0 and one of 0.8.0 do not connect, as two minor releases never do. `Io.show` writes a constructor outside the prelude with its module's name, `Io.Timeout` for what was `Timeout`, so a program that reads `show`'s text, or a test that compares against it, sees the name. `Tcp.read` and `Os.read` given no time answer `Left(Timeout)` whatever has arrived, as every wait does; a poll gives them a millisecond.

`Json.parse`'s `UnexpectedByte` and `UnexpectedSequence` carry where they begin, `at = Position(line, column)`, and the sequence is a `String`. `Http.render` is `Http.renderResponse`, `Time.civil` is `Time.toCivil`, and `Time.weekday` takes a `Civil`. A module named `ernest.ern`, or under `ernest/`, is refused, the namespace being the toolchain's own. A clause whose guard is the literal `false` is refused as a redundant clause.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.8.0 is the report's diff, `git diff v0.8.0 v0.9.0 -- report/`.

What changed:

### The language and the report

- `Ernest` a taken namespace, the shell standing under it as `Ernest.Shell`: §4.2, §11.1, §12.7.
- A clause whose guard is the literal `false` redundant: §5.9.
- The caller of `Os.exit` neither told nor waited for, a termination once the end has begun cutting the wait short, and a program under a terminal counting as a computation: §8.6.
- A value reclaimed by its process's collection, in the host's two generations: §10.
- An archive's version text naming its commit: §11.7.
- A listener's family, and a node's: §12.5, Appendix E.18.
- The toolchain's own units listed, and an attach refused by a node that could not load them: §11.2, §12.7.

### The toolchain and the shell

- An IPv4-mapped `listen` refused by `ern config` and the node: §12.5.
- `ernest.pid` made for its owner alone, and `ern stop` and `ern reload` checking the directory as the node does: §12.5.
- The shell's modules under `src/shell/ernest/`, `Ernest.Shell`: §11.2.

### The library

- `Tcp.listenTls` and `Tcp.connectTls`, one socket over TLS or not, `Verified(caFile)` and `Unverified`: Appendix E.18.
- `Os.startTerminal`, `Os.resize`, `closeInput` as a hangup, a program's process living on after its exit, `Os.user`, `Os.exit`'s caller: Appendix E.23.
- `Tcp.write` as the host's send, the endpoints of a closed connection, a read or an accept whose caller ended: Appendix E.18.
- `libs/base64`, `libs/crypto`, `libs/time` and `libs/http`: Appendix G.8 to G.11.
- `Json`'s errors carrying a `Position`, a broken literal or escape named at the byte that breaks it, and a too-long number found in one pass: Appendix G.6.
- `Io.show` writing a constructor outside the prelude with its module's name: Appendix E.1.
- A read given no time having run out as it begins, in `Tcp` and `Os` as everywhere: Appendix E.0 shape rule 8, E.18.
- `Fs.setMode`, a path through a file, a loop of links and a long name: Appendix E.17.
- `Io.writeError`, `Terminal.width`, `Supervisor.child`, `Random.nextFloat`'s bounds: Appendix E.1, E.19, E.21, E.12.
- `Path.join` writing its segments as given: Appendix E.14.
- `Http`'s response readers reading a fold and a body to the close as RFC 9112 has a client read them, its renderers faulting on a value that would break the message, a status of three digits, one empty line before a request skipped: Appendix G.11.

### The runtime

- A program's process group killed when the program is reaped, a pinned certificate taken sent alone or at a chain's end, and a CA file read before the dial: Appendix E.23, E.18.
- A fault's trace keeping its callers' frames, which the host's type pass had cut: §7.3, Appendix E.21.
- `ernest.pid` made for its owner alone, and a termination once the end has begun cutting the wait short: §12.5, §8.6.
- `resize` answering `Closed` after the exit or the hangup: Appendix E.23.
- A load's evaluator counting a running program and an open connection only: Appendix E.28.

## 0.8.0, 2026-11-01

Ernest 0.8.0 is the release of the pun: a field given or matched by the variable of its own name is written once, `Desk(=local)`. With it come a `receive` that always receives, with `Clock.sleep` as the one wait for a time, an alarm that can be canceled, a `receive` guard that reads a field, and a doc example run at its own mailbox type.

A program written for 0.7.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.8.0 and one of 0.7.0 do not connect, as two minor releases never do. A `receive` with an `after` clause alone is refused and is written `Clock.sleep(ms)`; a function that waited so receives nothing now, and a `receiving e` written on it is refused. `Clock.alarm` and `Clock.alarmAt` answer an `Alarm`, so a site that drops it writes `let _ =`. A request whose only field is its reply is declared positional and passed to `Address.call` bare, which the style asks for and the style test holds, as it holds the pun.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.7.0 is the report's diff, `git diff v0.7.0 v0.8.0 -- report/`.

What changed:

### The language and the report

- The pun, `=f` for `f = f`, in a construction, an update, a fill and a pattern: §5.6, §5.10, Appendix A.
- Principle 2's sentence admitting a field paired with the name that gives or binds it: §0.
- A `receive` always receives, `Clock.sleep` the one wait for a time, a `Never` body sleeping: §3.9, §4.6, §6.3, §6.8, Appendix A.
- A guard reading a field selected from a variable in scope or a top-level `let`: §6.3.
- `Alarm` bound to its node, with the runtime's equality, a resource: §3.10, §3.11.
- A restart and a foreign fault reaching a sleep and a load's wait: §6.9, §8.4.
- A wait in a function the runtime applies being the applying process's own: §6.5, §6.9.
- A sleep's cost growing with the messages waiting: §10.
- What a load's undoing kills having ended before the load answers: Appendix E.28.
- Appendix D written whole, with `made`, `owned` and `contains`: Appendix D.

### The toolchain and the shell

- A doc example running at the mailbox type of its function, and shape rule 6's one test for one that stays compiled: §11.2, Appendix E.0.
- The help for a `receive` with an `after` clause alone naming `Clock.sleep`: §6.3, §11.5.
- The shell's line at a binding's end naming the site alone: §11.2.
- The style test refusing `f = f` and a one-field request with a named reply: `guide/style.md`.

### The library

- `Clock.sleep`: Appendix E.15.
- `Clock.Alarm` and `Clock.cancel`, `alarm` and `alarmAt` answering an `Alarm`: Appendix E.15.
- `Utilization.schedulers` receiving nothing: Appendix G.4.
- `Receiving` covering a process in `Clock.sleep`: Appendix E.21.
- Nine examples of the library showing their values, the clock's among them: Appendix E.0.

### The runtime

- `Clock.sleep` holding the timed mark, a restart asked for and a fault in the mailbox reaching it: §6.9, Appendix E.15.
- An alarm canceled by any process of its node, and ending with its setter's restart: Appendix E.15.

## 0.7.0, 2026-10-31

Ernest 0.7.0 is the release of a shell attached to a running node: `ern shell --config-dir dir --attach name` runs each input on a listed peer, lists its processes and loads and reloads its modules, while the operator's machine keeps the terminal and the files. It also brings the report pared to the language, with the runtime's mechanism a chapter of its own.

A program written for 0.6.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.7.0 and one of 0.6.0 do not connect, as two minor releases never do; a configuration directory 0.6.0 made serves as it is, but `ern config` now writes a `listen` only with `--listen`, so a directory that peers must reach is made with it.

`ern test` exits with status 1 where a process faulted during the run, a service binding starting under it as under `ern run`. A node whose carrier cannot start ends as a job that cannot start, with status 1 and no fault. In a shell, `Os.exit` faults a process an input started, a site carries its session's namespace, `let p <- e` is taken at the prompt, and `:quit` leaves an attached shell with its node running on. `restarting` called in a function the runtime applies faults, and a foreign function typed by its callback receives through it alone. Four library functions are new, each marked `since 0.7.0`.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.6.0 is the report's diff, `git diff v0.6.0 v0.7.0 -- report/`.

What changed:

### The language and the report

- The runtime's mechanism in chapter 12, §10 in `toolchain.md`: §10, §12.
- The `Peer` functions' contracts under E.27: Appendix E.27.
- §12.1's keys and §12.3's causes binding every runtime: §12.
- A restart in a function the runtime applies refused: §6.9, §7.4.
- A foreign function typed by its callback receiving through it alone: §4.7.
- A deadlock while a load's evaluator waits faulting the evaluator: §8.6.
- A session's namespace carrying its number, and on a node the node's key: Appendix H.
- An address the permission to send, a `Process` what `Process.kill` ends: §6.5.

### The toolchain and the shell

- The attached shell, `ern shell --attach name`: §11.2 *The attached shell*, §11.7, §11.8.
- The attach waiting twice a dial's time: §11.2.
- Sessions numbered, a site carrying its session's namespace: §11.2 *Faults*, *Startup and history*.
- A reload said at every session's prompt: §11.2 *The attached shell*.
- `:quit` leaving every shell, `:detach` none: §11.2 *Commands*.
- `:processes` with each process's activity: §11.2 *Commands*.
- A binding input's process living while its name is in scope, and what it owned said at its end: §11.2 *Inputs*.
- `let p <- e` at the prompt, and `it` after a `Left`: §11.2 *Inputs*.
- A prompt's binding read on the session's node: §11.2 *Inputs*.
- An expression's input one unit, an input's cost flat in the session: §11.2 *Inputs*.
- A load evaluating in an evaluator that ends with its work: §11.2 *Loading and reloading*.
- A compiled form taken by `:load` judged by its source's digest: §11.2 *Loading and reloading*.
- `:doc` documenting the code the node loaded: §11.2 *Commands*.
- `Os.exit` by session, and from the shell's own code ending the shell: §11.2, Appendix E.23.
- `ern config` without `--listen` writing no `listen`: §11.3.
- A carrier that cannot start refusing the job, an end of the program with its subscribers told: §12.5, §8.6, §11.8.
- The protocol's version moving at a release whose frames differ: §12.5.
- `ern test` red where a process faulted, and a service binding started under it: §11.2, §11.8.
- `ern run` and `ern test` refusing a compiled form another build wrote: §11.2.
- A private function or binding refused as private: §11.5.
- A field read in a `receive` guard answered with a help naming the `let` before the `receive`: §6.3.
- A block's `let` whose initializer names its own name reported as a cycle: §4.6.
- A standard library shim called as the host's function at the call site: §11.1.
- Each initializer a function of its own, and the build's cost linear in its functions: §11.1.

### The library

- `Process.kill`: Appendix E.21.
- `Process.owned` and `Ets.owned`: Appendix E.21, G.1.
- `Test.until`, yielding between its runs: Appendix E.24, E.0 shape rule 8.
- `Code.load` evaluating in an evaluator, the load undone where its caller ends while it waits: Appendix E.28.
- `Process.live` and `Process.faults` leaving sessions' own processes, evaluators and a process that has ended out: Appendix E.21.
- A shim's raise traced from the caller's line: Appendix E.21.
- `Peer.compute` never drawing an attached shell's own node: Appendix E.27.

### The runtime

- A session's screen, a write going to its writer's session: §12.1.
- The toolchain's own units loaded from the node's tree, the frame saying whose a unit is: §12.6, §12.7.
- An attached shell's own node telling no utilization and saying nothing of its session's node: §12.5, E.27.
- A detached session's units that declare a function kept for the node's life: §11.2 *What a node holds*.
- An attached shell's last lines on rows of their own, and a shell's end losing none: §11.2.
