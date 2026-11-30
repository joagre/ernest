# Regular expressions

Status: opened 2026-11-30 with the user, who wants the library, and every decision made that day. Not yet ready: it is read against each owner it touches first, then the plan gains its item, then the report changes and agents build it. Nothing built, and nothing in the plan or the report yet.

## Decided

**A library, not a language feature.** `libs/regex`, namespace `Regex`, a thin shim over the host's `re`, listed in Appendix G as G.13 because the host does its work and the library gives the host's module its types. No regex literal: the log refused one on 2026-09-19 and 2026-10-26, and the user confirmed it on 2026-11-30. One fact is new since then. From OTP 28, a compiled pattern holds a reference valid only on the node that compiled it, so a build cannot write a ready pattern into a module. `re:compile(P, [export])` gives a portable form, but `re:import/1` still has to run it through at run time. A top-level `let` already compiles a pattern once (§8.5), so a literal would save only that one compile.

**A match answers strings, not byte offsets.** The host has both: `{capture, all, index}` gives byte offsets, which is its default, and `{capture, all, binary}` gives the text. E.5 indexes a `String` in graphemes, so a byte offset is a position that no `String` function takes. The text is the host's own form and the only one that works with the rest of the library (principle 1).

**A match has one entry per group.** `find` answers the match and then each group in order, `None` for a group that took no part, so a pattern's matches all have one shape (principle 1). It is a promise beyond the host's, whose list cannot tell an unset group from an empty one and drops unset groups at the end. Ernest reads the offsets and cuts the strings itself, by the group count the compiled pattern carries. Decided 2026-11-30.

**Split follows the host, but on `""`.** Each group's capture is put between the parts, and empty parts at the end are kept, as Python's and JavaScript's splits do and as `String.split` keeps its trailing parts. `""` splits into one part, `""`, as `String.split` gives one part at least, where the host gives none: one meaning of split in a program (principle 1). Decided 2026-11-30.

**A compile error points at a grapheme.** `Error`'s `at` is the index of the grapheme the host's byte offset falls in, as E.5 counts, and the pattern's size where the host points past its end: `ab(c` and `äö(c` both answer `missing closing parenthesis` at 4. `message` is the host's text. It is the position `String.slice` takes, as a match answers strings (principle 1). Decided 2026-11-30.

**MVP 4.5 takes it**, after the item in hand when the item is written, so that it ships in the milestone's one release. It needs nothing of the milestone, and nothing there needs it. Decided 2026-11-30.

## The shape proposed

```
foreign type Regex
type Error = Error(message : String, at : Int)
Regex.compile : (String) -> Either(Error, Regex)
Regex.matches : (Regex, String) -> Bool
Regex.find : (Regex, String) -> Optional(List(Optional(String))) // the match, then each group
Regex.findAll : (Regex, String) -> List(List(Optional(String)))
Regex.replace : (Regex, String, String) -> String // every match; the host's \N, \g{N} and &
Regex.split : (Regex, String) -> List(String)
```

- **The pattern language is PCRE2's, as the host has it**, and the report points to it, not restates it.
- **No options type.** PCRE2's inline settings, `(?i)`, `(?m)`, `(?s)`, `(?x)` and `(*UCP)`, set every option, so there is one way to set one.
- **`unicode` always**, since a `String` is UTF-8 and a pattern without it matches bytes. Not `ucp`: `\d` and `\w` stay ASCII as the host has them, and `(*UCP)` widens them.
- **A `Regex` stays on its node.** It is a foreign type, which §3.11 binds to its node, so no message carries one to a peer, and no new rule is needed. The probe shows what such a rule prevents: a pattern run on another node raises `badarg`.

## What the host answers

Read on OTP 29 with PCRE2 10.47, by [`probes/re_forms.erl`](probes/re_forms.erl).

- **Captures.** A group that took no part in the match is `<<>>`, like an empty one, and unset groups at the end are dropped: `(a)(x)?(b)?(y)?` on `"za"` answers two strings, and on `"zab"` four.
- **Split.** A group's capture is put between the parts: `(,)` splits `"a,b,,"` into `a , b , "" , ""`. Empty parts at the end are kept unless `trim` is passed. `""` splits into no parts, where `String.split` gives one.
- **A compile error** is the host's message and a byte offset into the pattern: `"missing closing parenthesis"` at 4 for `ab(c`, and at 6 for `äö(c`.
- **`\d`** does not match `٣` without `(*UCP)`, and does with it.
- **Empty matches** step by character, not by byte: `x*` finds three empty matches in `"aé"`.
- **A subject that is not UTF-8** raises `badarg`. A `String` is always UTF-8, so no Ernest program meets this.

## Next

Read the proposal against each owner it touches: Appendix G's opening, which lists the libraries the host does the work of; E.0's rule 1; §3.11; the guide's §7.1, which names the libraries of the toolchain's; the installed `/man/libs/` pages and the site's; and `src/libs/`'s layout, by `libs/uri`'s, the nearest library. Then the user calls it ready, and MVP 4.5 gains its item.
