# Regular expressions

Status: opened 2026-11-30 with the user, who wants the library, and read against its owners that day. Not yet ready: the reading opened six decisions, listed under *Open*, and the user calls it ready after them. Then the plan gains its item, the report changes and agents build it. Nothing built, and nothing in the plan or the report yet.

## Decided

**A library, not a language feature.** `libs/regex`, namespace `Regex`, a thin shim over the host's `re`, listed in Appendix G as G.13 because the host does its work and the library gives the host's module its types. No regex literal: the log refused one on 2026-09-19 and 2026-10-26, and the user confirmed it on 2026-11-30. One fact is new since then. From OTP 28, a compiled pattern holds a reference valid only on the node that compiled it, so a build cannot write a ready pattern into a module. `re:compile(P, [export])` gives a portable form, but `re:import/1` still has to run it through at run time. A top-level `let` already compiles a pattern once (§8.5), so a literal would save only that one compile.

**A match answers strings, not byte offsets.** The host has both: `{capture, all, index}` gives byte offsets, which is its default, and `{capture, all, binary}` gives the text. E.5 indexes a `String` in graphemes, so a byte offset is a position that no `String` function takes. The text is the host's own form and the only one that works with the rest of the library (principle 1).

**A match has one entry per group.** `find` answers the match and then each group in order, `None` for a group that took no part, so a pattern's matches all have one shape (principle 1). It is a promise beyond the host's, whose list cannot tell an unset group from an empty one and drops unset groups at the end. Ernest reads the offsets and cuts the strings itself, by the group count the compiled pattern carries. Decided 2026-11-30.

**Split follows the host, but on `""`.** Each group's capture is put between the parts, and empty parts at the end are kept, as Python's and JavaScript's splits do and as `String.split` keeps its trailing parts. `""` splits into one part, `""`, as `String.split` gives one part at least, where the host gives none: one meaning of split in a program (principle 1). Decided 2026-11-30.

**A compile error points at a grapheme.** `Error`'s `at` is the index of the grapheme the host's byte offset falls in, as E.5 counts, and the pattern's size where the host points past its end: `ab(c` and `äö(c` both answer `missing closing parenthesis` at 4. `message` is the host's text. It is the position `String.slice` takes, as a match answers strings (principle 1). Decided 2026-11-30.

**MVP 4.5 takes it**, after the item in hand when the item is written, so that it ships in the milestone's one release. It needs nothing of the milestone, and nothing there needs it. Decided 2026-11-30.

## The shape proposed

As the reading left it. The lines an open decision would change carry its number.

```
foreign type Pattern
type Error = Error(message : String, at : Int)
Regex.compile : (String) -> Either(Error, Pattern)
Regex.matches : (Pattern, String) -> Bool // 5, 6
Regex.find : (Pattern, String) -> Optional(List(Optional(String))) // the match, then each group; 4, 5
Regex.findAll : (Pattern, String) -> List(List(Optional(String))) // 4, 5
Regex.replace : (Pattern, String, String) -> String // every match; the host's \N, \g{N} and &; 3, 5
Regex.split : (Pattern, String) -> List(String) // 5
```

- **The type is `Pattern`.** E.0's shape rule 7 names a type for what it is within its module and never for the module, which refuses `Regex.Regex` as it refused `OrderedSet.OrderedSet` (the log, 2026-10-01).
- **The pattern language is PCRE2's, as the host has it**, and the report points to it, not restates it.
- **No options type.** PCRE2's inline settings, `(?i)`, `(?m)`, `(?s)`, `(?x)` and `(*UCP)`, set every option, so there is one way to set one.
- **`unicode` always**, since a `String` is UTF-8 and a pattern without it matches bytes. Not `ucp`: `\d` and `\w` stay ASCII as the host has them, and `(*UCP)` widens them.
- **A `Pattern` stays on its node.** It is a foreign type, which §3.11 binds to its node, so no message carries one to a peer, and no new rule is needed. The probe shows what such a rule prevents: a pattern run on another node raises `badarg`.
- **A pattern written in the program is a top-level `let`** over the language's own form for a failure the program's text rules out, which the page's first example shows:

  ```ernest
  let date = match Regex.compile(`(\d+)-(\d+)`) {
      Right(pattern) -> pattern
    | Left(error) -> fault(error.message)
  }
  ```

  A mistyped pattern ends the program before `main`, under the binding's name and line (§8.5).

## What the host answers

Read on OTP 29 with PCRE2 10.47, by [`probes/re_forms.erl`](probes/re_forms.erl) and, from the limit on, by [`probes/re_edges.erl`](probes/re_edges.erl).

- **Captures.** A group that took no part in the match is `<<>>`, like an empty one, and unset groups at the end are dropped: `(a)(x)?(b)?(y)?` on `"za"` answers two strings, and on `"zab"` four.
- **Split.** A group's capture is put between the parts: `(,)` splits `"a,b,,"` into `a , b , "" , ""`. Empty parts at the end are kept unless `trim` is passed. `""` splits into no parts, where `String.split` gives one.
- **A compile error** is the host's message and a byte offset into the pattern: `"missing closing parenthesis"` at 4 for `ab(c`, and at 6 for `äö(c`.
- **`\d`** does not match `٣` without `(*UCP)`, and does with it.
- **Empty matches** step by character, not by byte: `x*` finds three empty matches in `"aé"`.
- **A subject that is not UTF-8** raises `badarg`. A `String` is always UTF-8, so no Ernest program meets this.
- **The match limit.** A match that backtracks past the host's limit, 10,000,000 steps, is answered as no match: `(a+)+$` on thirty `a` and a `b` is `nomatch` after 100 ms, `re:replace` answers the text unchanged and `re:split` the text as one part. With `report_errors`, `re:run` answers `{error, match_limit}`, for one match and for every match. `re:replace` and `re:split` refuse the option with `badarg`.
- **`\C`** compiles under `unicode` and matches one byte: on `"é"` the match is the byte 195 alone, which is not UTF-8, at the offsets `{0,1}` and then `{1,1}`.
- **The group count** is the second element of the compiled pattern, `{re_pattern, 4, 1, 0, Ref}`. The host's page promises the tuple's first element alone, and its own `re:split` reads the count there. Offsets drop unset groups at the end as strings do, and groups asked by number are answered each, `{-1,0}` for an unset one.
- **A replacement's template.** `&` is the match and `\&` an `&`, so `&lt;` writes the match and `lt;`. `\2` and `\g{2}` are the second group, a group the pattern has not is empty, `\0` is `0`, and `$1` is itself. A replacement may be a function of the match and its groups, where an unset group is `<<>>` and those at the end are dropped.
- **Split by an empty match.** `x*` splits `"ab"` into `a`, `b` and `""`: an empty match with nothing before it and every group empty splits nothing, and the one at the end does.

## Read against its owners

Read 2026-11-30. What holds as written:

- **Appendix G's opening** lists a library where the host does its work and the library gives the host's module its types. `Regex` joins that list, as G.13.
- **E.0's rule 2** already names a pattern language a library's and no module's vocabulary, and the guide's sentence on the standard library's bounds says the same.
- **§3.11** holds without a new rule. A foreign type is bound, and each operation that would start a bound value toward a peer is refused. A top-level binding is never evaluated on a peer nor carried there (§12.7): a function that names a pattern's binding runs on a peer only where the peer's own program holds the binding with its value, compiled there.
- **§3.10 and E.1**: two patterns compiled from one text are not equal, each holding a reference of its own, and `Io.show` writes `<foreign>`. G.13 says the first.
- **§7.4** makes `compile`'s failure a value with its cause, as proposed.
- **The group count** is read from the compiled pattern as the host's own `re:split` reads it, and a test holds it to the host, since the host's page does not promise it.

What the item touches when it is built, by `libs/uri`'s: `src/libs/regex/` with `regex.ern` and its shim `ern_regex.erl`; the `Makefile`'s `lib-` target; G.13 and Appendix G's opening; a test that cites G.13; a scenario for each function in `test/bench/ern_measure.erl`, which `ern_measure_tests` holds to the library; `docs/architecture.md`'s *The libraries' primitives*; `docs/development.md`'s line on `src/libs/`; the manual's `libs/` index and the site's, which the build writes; `CHANGES.md`.

## Open

Six decisions, each with the recommendation. They are the user's, taken one at a time.

**1. A match that meets the host's limit.** A shim answers the host's `nomatch`, a false answer nothing shows: `matches` says `false`, `replace` changes nothing. §0 has a silent outcome of the host met by a check, and §7.4 makes a limit of the host met by the process's own work a fault. *Recommended:* every function runs with `report_errors`, and the limit faults the caller, the text to be the user's, `Fault("the match passed the host's limit")`. Set aside: an `Either` from every function, which every call then pays for one pattern's fault; and the host's answer stated as it is, which stays false.

It has a consequence. `re:replace` and `re:split` refuse `report_errors`, so `replace` and `split` cannot be shims of them. They are the library's own, over one primitive that answers every match of a text. It costs what the host's cost, which are Erlang over the same `re:run`. *Split follows the host* stands, by the host's rule written out in G.13: the parts between the matches, each match's groups after its part, and an empty match that has nothing before it and every group empty splits nothing.

**2. A pattern that cuts a character.** `\C` matches one byte, so a match on `"é"` is a `String` that is not UTF-8, which no `String` is: a hole in soundness, and `\C` is the construct that makes it. *Recommended:* the library checks that each match and each group begins and ends between characters, two bytes read for each, and a match that does not faults the caller, `Fault("the pattern matched part of a character")`. It holds whatever construct cuts. Set aside: refusing `\C` at `compile`, which has the library read PCRE2's escapes, quoting and comments to find it and holds only for the constructs it knows.

**3. What `replace` takes.** Once `replace` is the library's own (1), the host's template is the library's to read and to state, `&`, `\&`, `\N`, `\g{N}` and the rest, and `&lt;` as a replacement writes the match. *Recommended:* a function of the match, `fn(found) = ...`, and no template: one way, nothing of a second small language in the report, and no character of a replacement means anything. A fixed replacement is `fn(_) = " "`. Set aside: the template alone, which is shorter for a fixed text and for `\2/\1`, and carries the trap; and both, two ways.

**4. A match's type.** In `List(Optional(String))` the first entry is the match and is never `None`, which the type does not say, so every use writes a clause no value reaches. *Recommended:* `type Match = Match(text : String, groups : List(Optional(String)))`, `find` answering `Optional(Match)` and `findAll` `List(Match)`. One entry for each group stands as decided.

**5. Which argument is first.** Shape rule 1 has the subject first, `x |> f(a)` being `f(x, a)`. The module's type first, as `Ets.put(table, key, value)`, gives `Regex.find(pattern, text)`. The text first gives `text |> Regex.split(comma)`, stands beside `String.split(text, separator)`, `String.replace` and `String.contains`, and is the host's order, whose page calls the text the subject. *Recommended:* the text first.

**6. `matches`.** It answers whether the pattern matches anywhere in the text, as the host's `re:run` does. The word means the whole text in some languages and its start in OCaml's `Str.string_match`. Shape rule 2 has one verb for an operation: found anywhere in a text is `contains`. *Recommended:* `Regex.contains(text, pattern)`. A match of the whole text is the pattern's own `^` and `$`.

Left out until a program asks: a group by its name, where a match is in the text, and a function that quotes a text for use in a pattern.

## Next

The user decides 1 to 6. The proposal is then written as decided and read once more against G's opening, E.0's shape rules and §7.4. Then the user calls it ready, and MVP 4.5 gains its item.
