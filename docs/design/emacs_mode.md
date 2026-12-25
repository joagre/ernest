# The Emacs mode

Status: the Emacs mode's design note, which changes when the mode does. It is not a proposal, and not authoritative.

`ernest-mode` edits `.ern` files. It is `editors/emacs/ernest-mode.el`, the mode's one source file. The lines an init file needs, to load the mode, to lay out each buffer as it is saved and to show a tab or a long line, are in that file's header. They are in [`editors/emacs/README.md`](../../editors/emacs/README.md) beside it too, and a test holds the two equal. Emacs 29 is the first with `font-lock-operator-face`, which the mode uses. Its tests have run on Emacs 30.1 and 31.1, so Emacs 29 is expected to work and is not yet verified; `make test-emacs EMACS=path` runs them under another. MVP 2.9, [`history.md`](../history.md)'s row, built it, and [`log/`](../log/README.md) argues it.

## What it is

Derived from `prog-mode`, not from CC Mode.

- A syntax table for comments, strings and raw strings, and a `syntax-propertize-function` for char literals. Comments are `//` and `/* */`; `///` and `//!` are doc comments with a face of their own, and `////` is an ordinary comment. In a string `\` escapes, so that a hole's `\{` opens no bracket. A raw string stands in backticks and may span lines.
- Font lock from report §2: reserved words, uppercase-initial names as types and constructors, the name a declaration introduces, qualified names, operators, and the numeric literals of §2.5. The words read by their position are painted where they stand, `use` before its target among them (§4.2).
- Indentation to the layout `ern format` writes (report §11.6).
- `imenu`, `beginning-of-defun`, `end-of-defun` and `add-log-current-defun-function`.
- An entry of `compilation-error-regexp-alist` for `file:line:col: message`, which takes a file name with a space in it.
- `auto-mode-alist` for `.ern`.
- `ernest-format-buffer`, which lays out the buffer with `ern format -` (report §11.6). It replaces only the white space that differs, so point, the mark and every window stay on their text.

  A buffer that does not parse is left as it is, and the diagnostic is shown in the buffer `*ern format*`. The formatter names standard input `-`, and the diagnostic shown names the buffer's file in its place, or the buffer where it visits none.

  `ernest-format-on-save-mode` runs it as a buffer is saved and never refuses the save; a formatter that cannot run is reported in `*ern format*` too. `ernest-format-command` names the `ern` it runs, which is otherwise looked for on `exec-path`.

It calls the toolchain only to lay out a buffer; the compiler is `M-x compile`'s.

## What it leaves to the user

A major mode sets buffer-local variables and turns nothing on. `fill-column` is 100 and `indent-tabs-mode` is nil, so the mode's own indentation writes no tab. A tab pasted in, or a line past 100 characters, is shown only by what the user enables, and the README and the header give the lines that show both. `ern format`, which the header's line runs on save, replaces a tab between tokens and keeps one inside a string or a comment. `no_tab_test` and `line_length_test` in `test/ern_style_tests.erl` hold the repository to both rules.

An Emacs started from a desktop menu has the login session's `PATH`, not the one a shell's startup file sets. So the header's line that names `ern` by its path is the sure way to find it.

## How it is judged

Eight tests under `editors/emacs/test/`, which `make test-emacs` runs, or `make test-emacs EMACS=path` under another Emacs. Each prints what it measured, and those that count checks count them by `check.el`.

| Test | What must hold |
| --- | --- |
| `lint.el` | the mode byte-compiles and passes `checkdoc` without a warning |
| `reindent.el` | every Ernest source `make format` lays out, the Makefile's `ERNEST_SOURCES`, and the test's own cases of `ern format`'s layout that no source holds, reindent unchanged |
| `flatten.el` | the same sources, every line outside a string or a comment moved to column zero, reindent to what they were, so no line's place depends on the indentation it has |
| `typing.el` | the same sources, cut every 25 lines (`STEP` sets it), keep every line above the cut, but one whose place is read from what follows the cut: a comment ending the cut, and the contents of a brace in a bracket's first item, which align with the bracket's items or hug them as the code after the item's own bracket or brace says |
| `half_typed.el` over `half_typed/` | each half-typed buffer, written to report §11.6's layout by hand, keeps its indentation, and a fresh line at its end takes the column a person expects |
| `color.el` | one check for each kind of face, and what must not be painted |
| `editing.el` | `imenu`, declaration movement, the diagnostic regexp |
| `format.el` | a buffer is laid out with point on its token; `shell.ern`, every line moved to column zero, comes back as it was, point and mark in place; a buffer that does not parse is left as typed and its diagnostic names it; a formatter's text that differs beyond white space is refused; the header's line lays out a buffer as it is saved, and a buffer that does not parse, or an `ern` that is not there, is saved as typed, and `*ern format*` says why |

The mode restates two of the language's tables, and `test/ern_style_tests.erl` holds each to its source. `emacs_mode_mirrors_the_lexer_test` checks that the reserved words are the lexer's, §2.4's but `true` and `false`, which the mode paints as constants, and that every operator the mode paints is one of the lexer's symbols. `emacs_mode_mirrors_the_parser_test` holds the mode's table of how tightly each binary operator binds (report §2.6), which places a line an operator opens, equal to the parser's.

