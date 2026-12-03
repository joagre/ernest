# A module private to its namespace

The plan's MVP 4.5, item 181: issue 13 of Ernest's tracker, ernest-epx's, and feedback 308. Nothing here is authoritative and nothing is built. It asks one decision of the user, at its end.

## What is met

A declaration is exported to every program or private to its module (§4.2). A package of several modules that shares a function among them exports it, and an export costs a package two things that it costs a program nothing:

- `ern doc` writes it on the module's page, with the package's interface (§11.4);
- from 1.0.0 the package keeps the name, at its type and with what it does, or takes another name (§11.9, *Versions*).

So a package copies what it would share. ernest-epx, three modules at 0.3.0, holds `coordinateLimit` and `extent` in all three and `coordinate`, `channels` and `isByte` in two, each copy under a comment that says why. They are one to seven lines each. The rule they hold, the farthest a coordinate goes and the cause of the fault beyond it, is written three times.

What was read with it:

- **The standard library** (feedback 308). `system` stands six times, and each is a `foreign fn` that types one host function, five of them at their own module's message type; one shared declaration would type the address at any message. `callLimited` and `callUnlimited` are foreign declarations too, and what they name stands once, in the runtime. What is left is three small declarations, each twice: `closed`, `timed` and `let global`.
- **ernest-httpd**, a program of fourteen modules. `socketErrorText` and `isControl` stand word for word in two modules, and its tests copy constants and helpers. A program has no user to keep a name from: it exports what its modules share, and the cost is a line on its own page.
- **The toolchain's libraries** are one module each.

So the gap is a package's, and one package has met it.

## The earlier decisions

The log decided this twice, and gave three reasons against a third visibility on a declaration:

- *Two Visibilities Are Enough*, 2026-09-25: it is a concept and a word more (principle 5), a second way to export that each declaration chooses between (principle 2), and a reason a call compiles that the call does not show (principle 3). What would change it: a helper of substance that several modules of one namespace need and programs must not see, and the first question then is whether it is a module of its own, exported.
- *The Window's Three Asks*, 2026-10-21, entry 135: a library is the toolchain's notion and not the language's, and a third visibility would bring it into lookup. ernest-epx's checks were four then. Dropped.

Two things are new since. §11.9 gave a package the promise above, which makes its export dearer than a program's. And §11.9 gave a named package its namespace: every module of `epx` stands at `Epx` or under it, and no module outside the package stands there. So what a package's modules share can be said in the language's own terms, a namespace, with no word of a package.

## The forms weighed

**1. The rule as it is.** Nothing is added. A package writes a module of its own for what it shares, `Epx.Check`, exported, with a page that says it is the package's own, and keeps its names from 1.0.0; or it copies. Principle 5 asks for this, and the two earlier decisions took it. Its cost is the one ernest-epx pays, in every package of more than one module.

**2. A mark that takes a module off the page and out of the promise.** Nothing is checked, as Erlang's `-moduledoc false` checks nothing. A program still names the module, and a job accepts it silently. Not taken: a statement the toolchain reads and does not hold is a comment.

**3. The manifest names the modules a package keeps.** The language stays as it is, and §11.9 gains a field. But `ern build` alone reads a named package's manifest today, so the shell, `ern doc` and a job over the installation's package would each read it too, or a compiled module would carry the mark. Neither a call nor the module called shows that it is kept (principle 3). Not taken: it is the larger mechanism for the same rule.

**4. A third visibility on a declaration**, a word beside `export`. It is the form the earlier decisions refused, and each reason stands: a nineteenth reserved word, a choice at every declaration, an interface that carries the mark, and a rule of three levels for a type in a signature. It does one thing form 5 does not, below. Not taken now.

**5. A module private by its place.** No word of the grammar and no choice at a declaration, and the call shows it. It was written out and read cold, below.

## Form 5, written out

### The rule

A module whose namespace holds the segment `Private` is private to the namespace before that segment. A module names it only where its own namespace is that namespace or stands under it.

```ernest-fragment
// epx/private.ern: Epx.Private, private to Epx
export fn extent(value : Int) : Int =
    ...

// epx.ern and epx/gc.ern
let width = Private.extent(width);

// a program's main.ern
Epx.Private.extent(3)       // an error at the name
```

`Epx`, `Epx.Gc` and `Epx.Private.Check` name `Epx.Private.extent`, and no other module does. A declaration stays what it is today, exported or private to its module. With it, the type of an exported declaration may not name a type of a private module from outside that module's reach, as it may not name a type its own module keeps private (§4.2).

§4.2 has the rule for one namespace already: a name under `Ernest` is named by a module under `Ernest` alone, and the checker holds that in one function called at four places.

Qualified lookup resolves outward, so `Epx` and `Epx.Gc` both write `Private.extent`. The three modules of `probes/mvp45_item181/`, among the session's kept probes, build so today, and the longer `Shapes.Private.extent` is refused inside `Shapes` as any long form is. `main.ern` beside them names `Shapes.Private.extent`, the one line the rule would refuse.

### What a cold reading found

A reader with the report and the rule's sentences, and no sight of this argument, was asked for a way around the rule, a wrong refusal, a case that reads two ways and a place where the report would be silent. The rule does not hold as two sentences. The reader built a program for each point that today's language can show, and the session ran three of them again: the module under a load path root, the mailbox type and the example. What the rule needs:

- **It holds for a named package alone.** §11.9 keeps a named package's namespace to the package. Under a root that `--load-path` names, and under a library of the toolchain's, a program's own `epx/hack.ern` stands under `Epx` and names `Epx.Private`, as `time/zone.ern` stands beside the library's `Time` today (§4.2). So the report would say that the rule keeps a module from a program only where the namespace is a named package's.
- **The field types of an exported type.** The standing sentence names them beside a declaration's type, and the rule's must too: through `export type Window = Window(title : String, extent : Private.Extent)` a program selects the field, takes it apart, and builds a new one by a record update's path.
- **A mailbox type.** §4.2 exempts it, so an exported function may receive a private module's message type, and a program that calls it receives the values, shows them, compares them and sends them on. A type that a module keeps private gets out the same way today. Without the exemption a package's modules could share no message type.
- **A type's members.** §4.2 finds a member in another module where the member and its type are exported, which a private module's are. The sentence gains the boundary, or the report says that a value that gets out is used freely.
- **`Private` at several places.** `Private` twice in a namespace, each segment holding. `Private` as the first segment, which is private to the root and so to no one, a package named `private` among them. A type `Private` that `epx.ern` declares beside `epx/private.ern`, whose namespace the module shares (§4.2), and a fill `Ops(..Epx.Private)` from it (§5.6).
- **An example.** An exported declaration's example is compiled in a module of its own under the root (§11.2). So an example in a private module cannot call the function it documents, or the example's module gets an exception.
- **The shell.** A session's namespace stands under the root (§11.2), so a package's writer cannot try a private module's function at the prompt, though a session is where a source is tried (§11). `:load`'s answer that a module is then in scope, and the help `:load Epx.Private puts it in scope`, would be false of one. `:browse`, `:doc`, `:type` and `Tab` are commands and no module, so each needs its sentence.
- **The pages.** *Private to Epx.* reads as private to the module `Epx`. Whether `index.md` lists the module and `--man` writes its page is to say.
- **The texts.** Two refusals and their helps (§11.5), and which comes first for `Epx.Private.nosuch`, the privacy or the unknown name.
- **What is no module.** `ern run` given a private module's `.erc` runs its `main`, and a program's own Erlang reaches what the unit exports (§11.1).

That is about ten sentences over §3.5, §4.2, §5.6, §11.2, §11.4, §11.5 and §11.9, one of them an exception, the example's.

### What it does not do

- **A helper over the root module's own types.** Modules are acyclic (§4.1). `Epx.Private` cannot name `Epx.Color` while `Epx` calls `Epx.Private`, and `Color` cannot move there, since `Epx`'s exported functions name it. Of ernest-epx's five, four move whole. `channels` takes a `Color`, so it moves as a check of one channel or stays twice.
- **A type closed to a program and open to the package's modules.** An abstract type's constructors stay its module's (§4.4), a function that hands its representation out is refused by the rule's second sentence, and a type declared in the private module can stand in no exported signature. Form 4 would do this. Nothing has met it: ernest-epx declares no abstract type, and the types that cross its modules are three foreign types and `Color`, which is exported whole.
- **The standard library.** Its modules stand flat at the root, so the rule gives them nothing.

## The decision

Form 1 or form 5.

**Recommended: form 1, the rule as it is.** Principle 5 decides. Issue 13 and feedback 308 are dropped, and the log says plainly what a package of several modules writes: a copy under a comment, as ernest-epx has, or a module of its own that it exports and, from 1.0.0, keeps.

The argument for form 5 was that it is small and meets each reason the earlier decisions gave: no word and no choice at a declaration, the place written in every call, a namespace where the log refused a library. The cold reading took the first half away. It is about ten sentences in seven sections, it holds for a named package alone, and a value still gets out through a mailbox. For that it moves four of five small functions in one package.

It is also the wrong half. What form 5 cannot do, a type that a package's modules open and a program does not, is the case that would make a third visibility worth its count, and form 4 alone serves it. Form 5 built now would be taken out the day that case comes, since the two overlap.

Leaving it costs nothing later. A third visibility of either form is additive, so no program breaks when one comes, and a package below 1.0.0 promises nothing by an export (§11.9).

What would change it, for the log: a package that must share a type's representation among its modules and keep it from programs, or one near 1.0.0 that holds helpers it cannot promise. The form to design then is form 4.

The doubt in this recommendation is §11.9's promise. It is Ernest's own, the host makes none, and it is what makes a package's export dear. Under form 1 every package of several modules pays for it in copies. That cost is small today and is stated here so that it is taken knowingly.
