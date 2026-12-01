# Regular expressions

Status: opened 2026-11-30 with the user, who wants the library. Read against its owners that day, the decisions the reading opened taken by the user, and read against them once more as decided. **Ready**, the user's word of 2026-11-30. It is MVP 4.5's item 187 (the log's *A Library for Regular Expressions*). Built 2026-11-30, G.13 stating it (the log's *`libs/regex` Built*).

## Decided

**A library, not a language feature.** `libs/regex`, namespace `Regex`, over the host's `re`, which compiles a pattern and finds its matches, listed in Appendix G as G.13 because the host does its work and the library gives the host's module its types. No regex literal: the log refused one on 2026-09-19 and 2026-10-26, and the user confirmed it on 2026-11-30. One fact is new since then. From OTP 28, a compiled pattern holds a reference valid only on the node that compiled it, so a build cannot write a ready pattern into a module. `re:compile(P, [export])` gives a portable form, but `re:import/1` still has to run it through at run time. A top-level `let` already compiles a pattern once (§8.5), so a literal would save only that one compile.

**A match answers strings, not byte offsets.** The host has both: `{capture, all, index}` gives byte offsets, which is its default, and `{capture, all, binary}` gives the text. E.5 indexes a `String` in graphemes, so a byte offset is a position that no `String` function takes. The text is the host's own form and the only one that works with the rest of the library (principle 1).

**A match has one entry per group.** A match's `groups` hold each group in order, `None` for a group that took no part, so a pattern's matches all have one shape (principle 1). It is a promise beyond the host's, whose list cannot tell an unset group from an empty one and drops unset groups at the end. Ernest reads the offsets and cuts the strings itself, by the group count the compiled pattern carries. Decided 2026-11-30.

**`split` answers the parts between the matches, and nothing else.** No group's capture is put among the parts, where the host's `re:split` puts each. `String.split` gives parts alone, and a reader who knows it predicts the same here, where `(,|;)`, grouped only for its alternation, would put each separator among the parts with nothing to say so (principle 1). A program that wants the separators uses `findAll`. Empty parts at the end are kept, as `String.split` keeps them; `""` splits into one part, `""`, where the host gives none; and an empty match with nothing before it splits nothing, as the host has it. It departs from the host, Python and JavaScript, which put the groups among the parts; Go, Rust and Java do not, nor Elixir unless asked. Decided 2026-11-30, in place of the groups among the parts, which was decided earlier that day while `split` was a shim of the host's.

**A compile error points at a grapheme.** `Error`'s `at` is the index of the grapheme the host's byte offset falls in, as E.5 counts, and the pattern's size where the host points past its end: `ab(c` and `äö(c` both answer `missing closing parenthesis` at 4. `message` is the host's text. It is the position `String.slice` takes, as a match answers strings (principle 1). Decided 2026-11-30.

**A match that meets the host's limit faults.** The host answers such a match as no match, a false answer nothing shows, which §0 has met by a check, and §7.4 makes a limit of the host met by the process's own work a fault. Every function runs with `report_errors`, and `{error, match_limit}` and `{error, match_limit_recursion}` fault the caller with `Fault("the match passed the host's limit")`. `re:replace` and `re:split` refuse `report_errors`, so `replace` and `split` are the library's own, over one primitive that answers every match of a text, at the host's cost, whose two are Erlang over the same `re:run`. G.13 writes `split`'s rule out. G.13 states the limit as *What the host answers* has it. Decided 2026-11-30, after the limit was measured.

**A match is a `Match`.** `type Match = Match(text : String, groups : List(Optional(String)))`, `find` answering `Optional(Match)` and `findAll` `List(Match)`; a pattern with no group answers `groups = []`. In a list the first entry is the match and is never `None`, which the type does not say, and the commonest use, every word of a text, has a function take a list apart for it where it is now `fn(found) = found.text`. Set aside: a tuple, which says the same and names neither part. Decided 2026-11-30.

**`replace` takes a function of the match, and no template.** Its last argument is `(Match) -> String receiving e`, called once for each match in the text's order, and its answer is written as it stands. Which matches are replaced is the host's: every match, an empty one among them. `String.replace` takes its `to` as written, and a reader who knows it predicts the same here, where the host's template has `&lt;` write the match and `lt;`, `\0` write `0` and a group the pattern has not write nothing (principle 1). A replacement that is a value needs no quoting, the function computes where a template cannot, G.13 states no second small language, and a group that took no part is a `None` the program answers. It costs a fixed replacement `fn(_) = " "` and a use of groups a `match` on `found.groups`. Set aside: the template; a text taken as written, which reaches no group, so that a second function follows; and two functions, two ways (principle 2). Decided 2026-11-30.

**The text comes first.** `Regex.find(text, pattern)`, by shape rule 1, whose subject is the container, as the log of 2026-09-14 has it: the text is what is searched, as a list is in `List.contains(list, x)`. It gives `text |> Regex.split(comma)`, stands beside `String.split(text, separator)`, `String.replace` and `String.contains`, whose order a reader predicts here (principle 1), and is the host's order, whose page calls the text the subject. Set aside: the module's type first, as `Ets.put(table, key, value)`. Decided 2026-11-30.

**Found anywhere is `contains`.** `Regex.contains(text, pattern)` answers whether the pattern matches anywhere in the text, as the host's `re:run` does. Shape rule 2 has one verb for an operation and gives a new verb only to an operation none of its verbs does, and found anywhere in a text is `contains`, as `String.contains(text, part)`. `matches` splits what a reader predicts: the whole text in Java and Kotlin, a place in the text in OCaml's `Str.string_match`, and the host has no such word. A match of the whole text is the pattern's own `\A` and `\z`; `$` matches before a line feed that ends the text too. Set aside: `matches`; and `isMatch`, a predicate's form for what is no property of the text alone. Decided 2026-11-30.

**A match that cuts a character faults.** `\C` matches one byte under `unicode`, so a match on `"é"` would be a `String` that is not UTF-8, which no `String` is. The library checks that each match and each group begins and ends between characters, where the byte is no continuation byte, two bytes read for each, and a match that does not faults the caller with `Fault("the pattern matched part of a character")`. It holds whatever construct cuts. Set aside: refusing `\C` at `compile`, which has the library read PCRE2's escapes, quoting and comments to find it and holds only for the constructs it knows; the host's `re` gives no option that refuses it, PCRE2's `NEVER_BACKSLASH_C` being none of its options. Decided 2026-11-30.

**The limit is the host's.** The library passes no limit of its own with a run. At the host's limit a match has held up to 2.5 GB for a quarter of a second, and G.13 states the limit, what meets it and what a match holds. A number of the library's own is a policy, which E.0's admission rule 3 keeps out, and a program that wants less writes `(*LIMIT_MATCH=n)` in its pattern, the one way a setting is set here. Set aside: a lower limit of the library's, which no pattern could raise again, since a pattern only lowers what the run was given; and a limit as an argument, an options type by another name. Decided 2026-11-30.

**MVP 4.5 takes it**, after the item in hand when the item is written, so that it ships in the milestone's one release. It needs nothing of the milestone, and nothing there needs it. Decided 2026-11-30.

## The shape

As the decisions leave it.

```
foreign type Pattern
type Error = Error(message : String, at : Int)
type Match = Match(text : String, groups : List(Optional(String)))
Regex.compile : (String) -> Either(Error, Pattern)
Regex.contains : (String, Pattern) -> Bool // whether the pattern matches anywhere in the text
Regex.find : (String, Pattern) -> Optional(Match) // the first match
Regex.findAll : (String, Pattern) -> List(Match) // every match, in the text's order
Regex.replace : (String, Pattern, (Match) -> String receiving e) -> String receiving e // every match
Regex.split : (String, Pattern) -> List(String) // the parts between the matches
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
- **The match limit** is 10,000,000, PCRE2's `MATCH_LIMIT` as OTP 29.1.3 builds it (`erts/emulator/pcre/local_config.h`): the positions a match may record to go back to, counted anew from each place in the text where a match is tried. Measured by [`probes/re_limit.erl`](probes/re_limit.erl): a match that needs 5,242,880 is answered and one that needs 10,485,760 is not. Past it `re:run` answers `nomatch`, `re:replace` the text unchanged and `re:split` the text as one part. With `report_errors`, `re:run` answers `{error, match_limit}`, for one match and for every match, and `re:replace` and `re:split` refuse the option with `badarg`.
- **The limit bounds no match's time.** Each place a match is tried from has the whole count: `(a+)+$` on 20 runs of 21 `a` and a `b` answers a true `nomatch` after 2 seconds.
- **An ordinary pattern meets it on a long text.** A group or an alternation under a repeat records a position each round: `(a|b)*c` and `(?:a|b)*c` match a text of 1,000,000 characters, holding 500 to 600 MB meanwhile, and meet the limit on one of 5,000,000, after 250 ms and 2.3 to 2.5 GB. A class or a dot under a repeat records none: `[ab]*c` and `.*c` match 5,000,000 characters in 9 ms and hold nothing.
- **The depth limit** is the same number, so the match limit is met first. A pattern that sets a lower one, `(*LIMIT_DEPTH=10)`, answers `{error, match_limit_recursion}` with `report_errors` and `nomatch` without.
- **The heap limit** is 20,000,000 KiB, 19 GiB, and the host reports it by no option. A pattern that sets a lower one, `(*LIMIT_HEAP=1)`, is answered `nomatch` where it would match, `report_errors` or not; met after the match has yielded once, it ends the process with `internal_error`, which no `try` catches. Both are report 37 of `docs/otp_bugs.md`.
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

What the item touches when it is built, by `libs/uri`'s: `src/libs/regex/` with `regex.ern` and its shim `ern_regex.erl`; the `Makefile`'s `lib-` target; G.13 and Appendix G's opening; a test that cites G.13; a test that holds `replace`, and `split` by a pattern without a group, to the host's `re:replace` and `re:split` on generated texts, the two being the library's own; a scenario for each function in `test/bench/ern_measure.erl`, which `ern_measure_tests` holds to the library; `docs/architecture.md`'s *The libraries' primitives*; `docs/development.md`'s line on `src/libs/`; the manual's `libs/` index and the site's, which the build writes; the guide's sentence on a pattern language, which names `Regex` then; `CHANGES.md`. The form at a top-level `let` gets its entry in `docs/language_feedback.md` where the library's examples and tests repeat it. The build shows what a run reports of a process that the host ends with `internal_error` inside `re:run`, and the corner gets its line in `docs/known_issues.md`.

## Read once more, as decided

Read 2026-11-30 against Appendix G's opening, E.0's eleven shape rules, §7.1 and §7.4. Nothing decided is contradicted. What the reading adds, each a sentence of G.13 or of the build:

- **`compile` stays.** `Json`, `Uri` and `Markdown` call a text read into a value `parse`, and what they answer is a structure the program takes apart. A `Pattern` is taken apart by nothing, a type alone of its kind names its own verb (shape rule 2), and the word a reader of the operation predicts is the host's, `compile` (shape rule 10).
- **`contains` cuts no string**, so it makes no check for a match that cuts a character, and answers `true` where `find` would fault. Nothing unsound comes of it.
- **The two faults are Ernest's.** A shim that raises faults with the host's class and reason (§12.3), so the primitive answers the limit and the cut as values and the library's Ernest faults with the two texts, as `Ets.size` does for a table that has ended.
- **The examples.** A `Pattern` shows as `<foreign>`, so the page's examples end in what a pattern finds, and `compile`'s in a `Left`.

## Left out

Until a program asks: a group by its name, where a match is in the text, a function that quotes a text for use in a pattern, and a replacement by a template.

## Next

Built. What the build found that this text does not say is the log's *`libs/regex` Built*: three primitives over `re:run` and not one, `split`'s rule against the host's where a group is captured inside an empty match, and a pattern's own depth and heap limits.
