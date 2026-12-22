# The soundness argument

What this document argues is held to the code by three machines of `make test-full`, [`test/ern_grammar_programs_tests.erl`](../test/ern_grammar_programs_tests.erl), [`src/runtime/test/ern_laws_tests.erl`](../src/runtime/test/ern_laws_tests.erl) and [`test/ern_typed_programs_tests.erl`](../test/ern_typed_programs_tests.erl), and by the checker's tests in [`src/toolchain/checker/test/ern_typecheck_tests.erl`](../src/toolchain/checker/test/ern_typecheck_tests.erl), which cite the sections cited here.

An argument that a well-typed program does not go wrong, over the rules of the report, [`report/language.md`](../report/language.md), [`report/runtime.md`](../report/runtime.md), [`report/toolchain.md`](../report/toolchain.md), [`report/shell.md`](../report/shell.md) and [`report/library.md`](../report/library.md), as they stand. It is prose and no machine checks it. It states a small calculus, the invariants a running program keeps, why each step keeps them, and then each place where two rules meet. The report owns the rules and the log their reasons. This document owns the argument alone: a change to a rule it covers rewrites the paragraph for that rule in the same commit (CLAUDE.md, *Who decides*).

## 1. What is argued

For a program the checker accepts, compiled whole and run on one node:

1. **No step is undefined.** At each moment a process has returned, waits, has faulted with a cause §7.4, §12.3 or a standard library function's section gives, or takes a step the report defines. It never calls what is no function, calls with another count of arguments than the function takes, selects a field its value lacks, finds no clause in a `match`, reads a binding that has no value, or gives a primitive a value of another type.
2. **Every message fits its mailbox.** The mailbox of a process whose mailbox type is `M` holds values of type `M` alone, and a `receive` binds no variable to a value of another type than the variable's.
3. **Every function that receives runs where its type says.** A function whose type has `receiving M` runs only in a process whose mailbox type is `M`, so what it receives is of its process's mailbox type; a function whose type has no `receiving` receives nothing, and runs in any process.
4. **Every answer fits its call.** A reply `r : Reply(τ)` is answered, where it is answered, with a value of type `τ`, which the process that waits for it takes as `Some(w)`, or as `w` for `Address.callForever`. The first answer ends the call and every later one is dropped (§6.6).

Section 7 carries the four to a program on several nodes, and argues two claims more:

5. **A process's code stands while it runs.** No process loses the code it runs or a function it holds, though a session and `ern test` let go units they loaded (§11.2).
6. **No process of the node runs after its end** (§8.6).

It does not argue the following.

- **That a program ends, or that a reply is answered.** A reply is a value, held, copied, stored or dropped as any value is (§6.6): its holder may drop it, keep it, fault, be killed, wait for ever, or lie in a mailbox no `receive` matches. §6.6 covers the caller: a deadline, the end of the process the request was sent to, or, for `Address.callForever` on a callee that lives on, a wait for as long as it lives.
- **That a program does not deadlock.** The runtime detects it (§8.6).
- **Foreign code**, past the checks of §8.4, which section 2 lists.
- **The shell's sessions** (§11.2), where a type is declared anew, but for what section 7 says of a session, its reload and the units it lets go. Section 7 extends the argument to a program on several nodes and across the shell's reload.
- **That the toolchain implements the rules.** That is the tests' to hold.

## 2. What is assumed

- **The runtime** gives the functions of §9.4 and §9.5, `fault` (§9.6), and the operations §9.6 says are the runtime's own, their types and their meaning, and meets §10 and §12: a value never changes, a message is a copy, processes share no memory, and a mailbox holds what was sent to it, in §6.4's order. The steps below rest on §12's mechanism as the report states it, its terms (§12.2), the host's alias and its frames (§12.6) and its verification of what crosses (§12.7), which this section assumes.
- **The standard library's foreign functions and the system processes** deliver their declared types and keep what their sections of Appendix E say. §8.4 does not check them, and a call of such a function, compiled to the host's function itself (§11.1), rests on the same promise as a call through its declaration.
- **Other foreign code** is checked where it crosses (§8.4). Foreign code that keeps its declaration meets every rule of the report, and one that breaks it is caught only where §8.4 has a check meet the value. The argument rests on seven promises that no check can see (§4.7, §8.4).

  The first is of a type variable a parameter's type names, where a check matches any value, and has three parts. A value it gives at such a variable is one the program gave it at the type the variable stands for there. An address or a function that crossed at a type that holds one it gives back only at the type the program held it at. A value it was given at one it gives at such a variable alone, sends nothing to an address in it and calls no function in it.

  Without `receiving` it neither receives from the calling process's mailbox nor delivers into it. Where its mailbox type is a variable a parameter's function type names, it receives and delivers through that parameter alone. What it delivers into a mailbox, through `receiving M` or through a process's host identity it holds, is of that mailbox's type, which no check on delivery could see, a host send reaching the mailbox straight.

  It answers a `Reply` only with a value of the type the `Reply` crossed at, which the call's check sees but at a type variable in the call's answer type. It calls a function it was given, whose type has `receiving`, only in the process that gave it, and, where it was given as an argument, before the foreign function returns. On another node than that of a process of the program's, it gives no address of that process that it was never given, which no check there can tell from a foreign one.

  The second carries claim 3 for a foreign function typed without `receiving`: like a body that receives nothing, it reads no mailbox, so it runs in any process (6.2). That it delivers nothing into its caller's mailbox carries no claim that the fourth does not. The third carries claim 3 through a foreign function typed by its callback's mailbox type, 6.3, and the sixth through a function that receives which foreign code calls; the first, the fourth and the seventh carry claim 2 for every mailbox foreign code can reach, and a broken one is outside the argument, as what a faulty peer sends is (section 7).

  A reply foreign code is given it may answer, and the answer is checked against the reply's type as a return value is (§8.4), and is of it at a type variable by the fifth promise, so claim 4 holds of it; a second answer is discarded (§6.6). A return declared `Unit`, a function value's result among them, that is the host's `ok` is made `Unit` by the check, and nothing else takes `ok` (§8.4), so a value Ernest code holds at `Unit` is the type's one value.

  Two promises the report names are none of the seven. The first is §3.1's: a zero that no check reads as a `Float` is `0.0`. Three of the seven hold it, since a negative zero is no value of `Float`. No check reads a `Float` in three places (§8.4). At a type variable that a parameter's type names, the first promise gives only a value the program gave, and has foreign code call no function that crossed there. In a message that a host send delivers, the fourth promise gives a value of the mailbox's type. In an answer at a type variable of the call's answer type, the fifth promise gives a value of the reply's type. No check looks into a value of a foreign type either: the program reads a `Float` out of one only through a foreign function, whose return crosses as any return does.

  The second is §4.7's: foreign code tests for equality no value at a type variable without the equality constraint. No claim rests on it (6.10).
- A message foreign code sends that fails the check does not enter the mailbox as a value: for a process of the program's its fault stands in the mailbox in its stead, and the receiver faults where it meets it, at the `receive` that reaches it, no clause tried on it, or as its function returns (§6.3, §8.4), so I1's mailbox holds only values of its type. A message foreign code sends through a check that has ended is dropped (§8.4), as a send to an ended process is, and enters no mailbox. A receiver that is a resource's process ends at the fault, and one that is a foreign process is foreign code's (§6.5, §8.4): neither has a mailbox I1 speaks of.
- A function value foreign code gave is a foreign function (§12.3): each argument the program calls it with crosses into foreign code as a foreign function's does, an address in it behind its check and a function in it wrapped, so a message foreign code sends to such an address is checked on delivery (§8.4).
- What a function that crossed returns to foreign code crosses into foreign code as a foreign function's argument does, an address in it behind its check and a function in it wrapped, so a message foreign code sends to an address a function returned to it is checked on delivery (§8.4). At a type variable a parameter's type names it crosses as it is, under the first promise.
- A message sent to a foreign address, and an answer given to a `Reply` foreign code gave, cross into foreign code at the type foreign code gave the address or the `Reply` at, its message or its answer type (§8.4), as a foreign function's argument crosses at its declared type: an address in it is behind its check at its type in that one, whatever type a generic `send` read the message at.
- An address of the program's that foreign code gives back is the program's own at a type whose hash is that of the type it crossed at, on the node where it crossed (§8.4, §8.7), and foreign at any other type or node, where what is sent to it is checked as a message foreign code sends (§8.4). Where the type it crossed at holds no type variable, that type is its process's, or a type an adapted address's function takes, and the check is against it; where it holds one, the first promise has the address come back only at the type the program held it at, which is one of those.

  A process of the program's whose address foreign code was never given is a bad value where foreign code gives it as an address on the process's node, except as an `Address(m)` whose `m` is a type with no constructor (§3.5), through which no message passes (§8.4). No type variable is such a type, not even one that no parameter's type names, since a caller chooses its type (§8.4 **Type variables**). By the seventh promise foreign code gives none on another node, so no address Ernest code holds lets a message of another type reach a mailbox.

## 3. The calculus

The calculus is the language without its conveniences. The pipe is a call (§5.7), an operator on a known type is a call of its member (§4.8), an interpolation is `String.<>` over its text and its holes, each hole a `String` or the call of its type's `toString` (§2.5, Appendix H), a bitstring is a primitive whose failures are faults or failed matches (§5.11), and a type alias is its expansion (§3.12); none adds a rule.

**Types and effects.**

```
τ ::= B | α | T(τ, …) | #(τ, τ, …) | (τ, …) -> τ receiving ε | Address(τ) | Reply(τ)
ε ::= none | τ
σ ::= ∀ α, … . τ
```

`B` is a base type of §3.1. `T` is a declared, a built-in or a foreign type, `List` among them. A type with no constructor (§3.5), the prelude's `Never` among them, has no value: no construction makes one, the boundary's check takes none (§8.4), and where no check stands, what section 2 assumes of the runtime, of the standard library and of other foreign code gives none. An effect is none or a type, the mailbox type; none is no type (§3.9), and `(τ) -> τ receiving none` is what the report writes without `receiving`. A type variable `α` may stand in an effect position. A scheme `σ` gives each of its variables a set of restrictions among *equality* and *process-only* (§3.9), and an instance must meet them. A requirement (§4.9) is no part of a scheme.

**Expressions and values.**

```
e ::= x | k | fn(p, …) = e | e(e, …) | C | C(e) | C(f = e, …) | C(..e, f = e, …) | e.f
    | #(e, e, …) | [e, …] | e :: e | if e then e else e | { s; …; e }
    | match e { p when e -> e | … }
    | receive { p when e -> e | … [ | after e -> e ] }
s ::= let p = e | let p <- e | fn f(p, …) = e | e
v ::= k | C | C(v) | C(f = v, …) | #(v, v, …) | [v, …] | ⟨fn(p, …) = e; η⟩ | a | adapted(a, v) | r
```

`k` is a literal or a primitive, `p` a pattern (§5.10), `C` a constructor. A function value is a closure, a lambda with the values `η` of the names it captured. `a` is the address of a process, `adapted(a, v)` an adapted address (§6.5), and `r` a reply (§6.6). A value of a foreign type is opaque.

**Configurations.** A running program is a set of processes and a set of replies not yet answered. A process `a` has a mailbox type `M`, an expression `E` it evaluates, and a mailbox `Q`, a queue of values. An unanswered reply `r` has the process that waits for it, and the runtime's record of the call that made it: the caller's watch on the callee (§6.6) and, where the callee is on another node, what that node holds of the call, which the frames that a call waits and that it is over tell it (§12.6).

**Typing.** `Γ ⊢ e : τ ! ε` reads: under the names `Γ`, `e` has the type `τ` and receives from a process of mailbox type `ε`, or receives nothing where `ε` is none. The rules that matter here:

```
(name)     Γ(x) = ∀ᾱ.τ and the restrictions of ᾱ hold of τ̄        gives  Γ ⊢ x : τ[τ̄/ᾱ] ! none
(lambda)   Γ, p̄ : τ̄ ⊢ e : τ ! ε′                                   gives  Γ ⊢ fn(p̄) = e : (τ̄) -> τ receiving ε′ ! none
(call)     Γ ⊢ e₀ : (τ̄) -> τ receiving ε′ ! ε,  Γ ⊢ ē : τ̄ ! ε,  ε′ is none or ε   gives  Γ ⊢ e₀(ē) : τ ! ε
(anywhere) Γ ⊢ e : τ ! none                                         gives  Γ ⊢ e : τ ! ε
(stands)   Γ ⊢ e : (τ̄) -> τ receiving none ! ε                      gives  Γ ⊢ e : (τ̄) -> τ receiving ε″ ! ε
(let)      Γ ⊢ e₁ : τ₁ ! ε,  p : τ₁ binds Γ₁,  Γ, Γ₁ ⊢ e₂ : τ ! ε   gives  Γ ⊢ { let p = e₁; e₂ } : τ ! ε
(match)    Γ ⊢ e : τ₀ ! ε,  each pᵢ : τ₀ binds Γᵢ,  Γ, Γᵢ ⊢ gᵢ : Bool ! none,
           Γ, Γᵢ ⊢ eᵢ : τ ! ε,  the unguarded pᵢ cover τ₀            gives  Γ ⊢ match e { pᵢ when gᵢ -> eᵢ } : τ ! ε
(receive)  each pᵢ : M binds Γᵢ,  Γ, Γᵢ ⊢ gᵢ : Bool ! none,  Γ, Γᵢ ⊢ eᵢ : τ ! M,
           Γ ⊢ t : Int ! M,  Γ ⊢ e′ : τ ! M where an after clause stands   gives  Γ ⊢ receive { pᵢ when gᵢ -> eᵢ | after t -> e′ } : τ ! M
```

A `fn` definition, a top-level `let`, and a block's `let` of a lambda are given the scheme that quantifies the variables of their type which `Γ` does not hold, each with its restrictions (§3.9, §4.6); section 6.1 gives the one exception.

A block's local `fn`s are typed a group at a time, as a module's definitions are. A group is typed at the latest point of its block that stands after the groups it names and before every `let` or expression of the block that uses one of its `fn`s, directly or through another local `fn`, a use in a nested block's `fn` among them (§5.4). So each use outside a group reads the scheme of the `fn` it names.

Every `let` that a group's `fn`s read, directly or through another `fn`, stands before that point, or the program is refused (§5.4), so it is typed before the group. Each `fn` of the group is typed under the bindings in force at its declaration and the block's local `fn`s. The group's scheme quantifies no type variable of a variable its `fn`s read, a parameter's and a pattern's among them, so a later `let` that shadows that name changes nothing (§5.4).

Before it is generalized, a definition's type has none written for each effect variable that nothing in the definition has fixed to a type, that `Γ` does not hold, that is not process-only, and that stands in the type once and outside every parameter's type, the rule (none) of §3.9; a lambda is read so at its own end (§4.5). The body keeps its derivation, in which the variable stays.

The primitives are names with schemes (§9.4, §9.5), among them:

```
self         : ∀m. () -> Address(m) receiving m
send         : ∀a. (Address(a), a) -> Unit
spawn        : ∀n. (() -> Unit receiving n) -> Address(n)
adapted      : ∀a b. (Address(b), (a) -> b) -> Address(a)
Address.call : ∀m a. (Address(m), (Reply(a)) -> m, Int) -> Option(a)
answer       : ∀a. (Reply(a), a) -> Unit
monitor      : ∀m. (Process, (Down) -> m) -> Unit receiving m
```

No primitive has an effect of its own. `self` and `monitor` have the mailbox type of the process that calls them, in a value position, the address answered or the wrap's result, so it is never none. `Clock.sleep`, `(Int) -> Unit`, is a library function that section 2's promise covers (E.15): it takes no message and names no mailbox, and its step is (sleep) below.

A function, a `fn` or a lambda, that calls `self`, `monitor` or another function whose type holds its mailbox type in a value position, `spawnMonitored` or `Clock.alarm` among them (§4.5), and whose own type holds their variable `α` in no value position, `fn f() = kill(Process.fromAddress(self()))`, is given by (none) the type of one that receives nothing, `() -> Unit` (§3.9). None is no type, and the body is not typed at it: its derivation is at `α`, which stays free there, so putting any type `M` for `α` gives a derivation at `M`, as substitution does in Hindley-Milner's calculus. A process of mailbox type `M` that runs the body runs that instance.

**Lemma.** No value of the type `α` itself arises in such a body. No parameter and no capture brings one, since `α` stands in no parameter's type and `Γ` holds it nowhere; a lambda's parameter that foreign code calls brings none, since section 2's first promise has foreign code call a function with only values it was given at `α`. No `receive` at the mailbox type `α` stands in it, since such a `receive` either fixes `α`, by its patterns, its guards or its bodies, or makes it process-only, whichever function holds the `receive`, the restriction being the variable's (§3.9), and (none) applies to neither.

A `receive` at another mailbox type, a spawned lambda's, may bind a variable at `α` out of a message of a type that holds `α`; such a message holds a value of `α` only where its sender had one, so by induction on the run's steps none is sent, and the clause never runs. A call answers no value of `α`, alone or inside another value, that it was not given at `α`, the callee's scheme being quantified over the variable in its result, which section 2's first promise carries for foreign code, and the body gives it none.

An address `self` answers there is an address at `α`, and nothing is sent through it, since a `send` needs a value of `α`, which by the lemma the body has none of; the wrap the body gives `monitor` answers no value of `α`, by the lemma, and so faults or runs for ever. Whichever process runs the body, it reads no mailbox and puts no value in one.

In a process of the program's of mailbox type `M`, and in a wrap or an adapted address's function the runtime runs for it, where `self` answers that process's address and a `monitor` is that process's (§6.5, §6.9), the call at none runs as the instance at `M` does, so I2 holds of that address. In the process a node keeps for an adapted address whose target is on another node, where `self` answers the kept process's address (§6.5), that address is at the variable too, nothing is sent through it, and I2 asks nothing of it. Where the process a wrap or such a function is applied for is a resource's (§6.9), `self` answers that process's address at the variable, nothing the program wrote receives there, and I2 asks nothing of it either.

**Steps.** Within a process an expression steps as in any strict language, left to right (§5.1): a call of a closure puts the arguments for its parameters, a `match` takes the first clause whose pattern matches and whose guard holds, a block evaluates its statements in order. The steps that reach outside the expression are these.

```
(send)     a: E[send(b, v)]              a goes on with Unit; v joins the mailbox of b, or of b′ as f(v)
                                         where b is adapted(b′, f), a fault in f being b′'s while a goes
                                         on (section 5); nothing where the process has ended
(spawn)    a: E[spawn(v)]                a goes on with b, a new process of mailbox type N running v(),
                                         for v : () -> Unit receiving N
(self)     a: E[self()]                  a goes on with a
(receive)  a: E[receive { … }]           the first message a clause matches leaves the mailbox and its
                                         clause is evaluated; where the time passes first, the after clause;
                                         a fault the match reaches first faults a, and a restart asked of
                                         it reaches it (section 5, a fault met at a receive or a return,
                                         a restart at a wait)
(sleep)    a: E[Clock.sleep(t)]          a goes on with Unit once t has passed; a restart asked of it
                                         reaches it first (section 5, a fault met at a receive or a return, a restart at a wait)
(call)     a: E[Address.call(b, v, t)]   where b names a, a faults (fault); otherwise a fresh r; v(r) is
                                         sent to b; a waits for r, for t at most; a restart asked of it
                                         reaches it, as at (sleep)
(answer)   c: E[answer(r, w)]            c goes on with Unit; the process that waits for r goes on with
                                         Some(w), and r is answered; nothing where none waits
(fault)    a: E[a faulting step]         a ends with Fault(cause), or runs its restarting function again;
                                         a fault made for another process, in a function a's send
                                         applies or one the runtime applies for a delivery, is that
                                         process's, and a goes on (section 5)
(return)   a: Unit, a fault standing     a ends with Fault(cause), no restarting function run again
                                         (section 5)
```

## 4. The invariants

Every configuration a program reaches keeps these.

- **I1, processes.** For each process `a` with mailbox type `M`: its expression has type `Unit` at mailbox type `M`, none or `M`, and each value in its mailbox has type `M`. The entry process before `main` runs is the one exception, which 6.4 covers.
- **I2, addresses.** Each address of `a` that is not adapted has the type `Address(M)` for the mailbox type `M` of `a`, or `Address(m)` for an `m` with no constructor, through which no value reaches the mailbox (§8.4). Each `adapted(b, f)` has the type `Address(τ)` with `f : (τ) -> M′` receiving nothing and `b : Address(M′)`, an address this invariant covers.
- **I3, replies.** Each reply `r` that is not yet answered has the type `Reply(τ)` of the call that made it, wherever it occurs and however many times, and the process that waits for it, while one does, will take `Option(τ)`, or `τ` for `Address.callForever`. The runtime's record of the call holds `r` only to end the call, and answers nothing.

Claims 1 and 2 follow from I1 with the rules of section 3, claim 3 from the shape of the call and receive rules, and claim 4 from I3.

## 5. Each step keeps them

**The functional steps.** These are the steps of Hindley-Milner's calculus with sum types, and the usual argument holds: a step replaces an expression by one of the same type. The count of arguments is part of a function's type (§3.4), so a call has as many as the closure takes (§5.2). A pattern in a parameter or a `let` is irrefutable (§5.10), so its binding cannot fail. The unguarded clauses of a `match` cover its type (§5.9), so a clause matches whatever the guards answer. A selection `e.f` is typed only where every constructor of the type has the field (§3.5), and a record update only on a type with one constructor (§5.6).

An operator is a call of a member chosen when the program is compiled (6.6). `==` takes two values of one type and is defined on every pair of them (6.10). Division by zero, a float out of range, a bitstring that does not fit and `fault` are faults, which claim 1 counts as defined (§7.4).

A name is read only after its binding has a value: top-level bindings are evaluated in dependency order, a member counting as named where it is supplied, and a cycle is refused (§8.5), and a local `fn` is not used before the `let`s it references (§5.4).

**Generalization.** A top-level `let` is generalized where its initializer is a value, a literal, a negated number literal, a name, a lambda, a tuple or a list of values, a list built with `::` from values, or a constructor applied to values (§4.6). Such a value holds no value of the types its variables stand for, so it is a value of each instance, which is why `let empty = []` is generalized though it is no lambda. A negated number literal is the one of them that applies a member: a member of the prelude's that makes no process, `Int.negate` or `Float.negate`, applied to a literal, and it is an `Int` or a `Float`, a type that holds no variable. Section 6.1 gives the initializer that is no value.

A definition is generalized over no variable that anything outside it constrains: none a name in scope around it holds (§3.9), and none a check of its own still constrains, since its operators, negations, orderings, selections, holes and `<-`s are resolved and its requirements supplied before it is generalized (§4.8, §4.9, §5.5, 6.7), a block `let` that binds a lambda being a definition of its own.

An operator is resolved once, to the member of one type, and what it computes is of that member's result type, which until then is a variable of its own, a member's type being `(T, T) -> R` and an operator's result determining nothing of its operands (§4.8); a binding generalized over that variable would let each use read at a type of its own a value the member computed at one: `{ let f = fn(n) = List.map([1], fn(d) = d + n); f(6) }` read at `List(String)` would hold an `Int` where a `String` is typed, so `f` is `(Int) -> List(Int)` and the read is refused.

Generalization writes as none only an effect variable it quantifies; one a name around the definition holds, a parameter's callback's, stays that name's, so `fn outer(g : () -> Unit receiving e) = { let k = fn() = g(); run(k) }` is refused where `run` takes a function that receives nothing.

**`receive`.** This is the one claim about processes the argument cannot do without, so it is made whole. The clauses' patterns are typed against the mailbox type `M` of the function around them, and by claim 3 that function runs in a process of mailbox type `M`; by I1 each message there has type `M`, so each variable is bound at its type and the clause's body keeps I1.

I1 holds of the mailbox because every address to the process is made in one of seven ways, each checked or assumed: by `self`, whose type is the function's own `receiving m`; by `spawn`, whose `Address(n)` is the started function's `receiving n`; by `spawnMonitored`, whose address is so too (§9.4); by `Code.running`, whose `Address(m)` is the listed function's `receiving m`, or `Address(Never)` (section 7); by `adapted`, which maps into one of these through a function that receives nothing; by a system module, whose address of a system process or of a resource is at the message type its module declares, which section 2 assumes (§8.2, Appendix E.17, E.18, E.23); or by foreign code, whose address is foreign, the program's own at the type it crossed at, or the program's own at a type with no constructor, through which no value arrives (section 2, §8.4).

`send` checks its value against the address (I2); a wrap's result unifies with the mailbox type of the function that asks for it, which is its `receiving m`; a call of a function receiving `M` unifies `M` with the caller's; and a message from foreign code is checked on delivery (§8.4), at a type variable by section 2's first promise.

No coverage is asked: a message no clause matches stays, and the process waits.

**`send`.** `send(b, v)` is typed with `b : Address(τ)` and `v : τ`. By I2 one of three holds. `b` is an address of a process with mailbox type `τ`, and the message keeps I1 there. Or `τ` has no constructor, so no value `v` is ever made and the step is never taken. Or `b` is `adapted(b′, f)` with `b′ : Address(M′)`, and `f(v) : M′` goes on to `b′` by this step. Where `M′` has no constructor, `f(v)` never returns and nothing goes on; a fault in `f` reaches the process `b′` ends at as a fault, which is no message (§6.5). `f` receives nothing, so it may run in the sender or on delivery (6.3).

**`spawn`.** `spawn(v)` with `v : () -> Unit receiving N` makes a process of mailbox type `N` whose expression `v()` has type `Unit` at mailbox type `N`, which is I1, and its address has type `Address(N)`, which is I2. Where `v` receives nothing, `N` is what the context makes it; any type serves, since the body reads no mailbox, and what is sent to the address waits unread. `Process.run`, `Process.runEach` and `Test.faults` are Ernest over a monitored spawn of a function of type `Unit`, which sends the value of their `f` as a message, so this step is theirs too ([`src/stdlib/process.ern`](../src/stdlib/process.ern), [`src/stdlib/test.ern`](../src/stdlib/test.ern)).

**`self`.** `self` has the effect `m` and answers `Address(m)`. By claim 3 it runs in a process of mailbox type `m`, so I2 holds of what it answers.

**`Address.call` and `answer`.** A call whose address names the caller faults it before `request(r)` is evaluated (§6.6), so it makes no reply and sends nothing. Any other call makes a fresh `r : Reply(τ)` and sends `request(r)`, of the callee's mailbox type, so I1 holds, and `r` has the call's type, so I3 holds. From there `r` is a value: copied into a list or a map, stored in a process's state, sent on in a message, captured by a lambda, or dropped. Every copy has the type `Reply(τ)`, since a copy has its value's type, so I3 holds of each.

`answer(r, w)` is typed with `w : τ`, so the caller goes on with a value of the type its step expects; a second `answer` finds a call that has ended and does nothing (§6.6), as does one after the deadline. A reply every holder drops is never answered, and the call ends by its deadline or by the callee's end, which the runtime watches at the process the request was sent to (§6.6). An answer travels by `r` and not through the caller's mailbox (§6.6), so it cannot break I1.

**Messages the runtime delivers.** A `monitor`, a `spawnMonitored`, an alarm and a subscription each take a function from what they deliver to the caller's mailbox type (Appendix E.0 shape rule 8). The function receives nothing, and its result has the mailbox type of the process it delivers to, which is the `receiving m` of the function that asked, so I1 holds. A message from foreign code is checked on delivery (§8.4), and the check's fault, as a fault in an adapted address's function (§6.5), is no value in the mailbox but the fault the receiver takes (below), so I1 holds of what the mailbox holds. A message to an adapted address is checked against the type the address crossed at before its function is applied (§8.4), so the function meets a value of that type, at a type variable by section 2's first promise.

**Faults, kills and restarts.** A process that ends takes no further step. What it held is gone, a reply among it; a call whose request that process was sent to ends with the process (§6.6), and one whose reply the process held by another way ends by its deadline or by an answer from another holder, of the call's type by I3. A restart runs the same function again in the same process (§6.9), at the same mailbox type, with an empty mailbox, so I1 holds. What the restart ends of what the old run opened (§6.9) is a process a kill or a close ends, which takes no further step.

**A fault met at a receive or a return, a restart at a wait.** A fault another step makes for a process holds no value: a foreign message's that failed its check (§8.4), an adapted address's function's (§6.5), a wrap's (§6.9), and that of a delivery the runtime had no room to make (§7.4). It stands in the mailbox, and a process of the program's meets it at the `receive` that reaches it, no clause tried on it, and it is then the process's own, by which (fault) ends or restarts it, or, where one still stands as its function returns, there, by which (return) ends it; a sleep, a call's wait, a load's and the waits of `Test.reaches` and `Test.ends` take no message and meet none (§6.3, Appendix E.24).

A restart a supervisor asks for (§6.9) is met at any of the waits §6.9 names. A fault the runtime gives the entry process, or the process §8.6 names in its place (§8.6, §12.1), ends it at once, at no wait, and restarts no restarting function (§6.9, §7.3).

A wrap's fault or a delivery's that is given the process a node keeps for an adapted address is the target's, as a fault in the function is, while the function runs on (§6.5). A receiver with no wait of Ernest's, a resource's process or a foreign process the runtime did not start, ends at the fault or is sent it (§6.5, §8.4), and has no mailbox of the program's. None of these binds anything, so no value of another type enters a derivation, and the restart's empty mailbox keeps I1 as above.

## 6. Where rules meet

### 6.1 Generalization and the value restriction

A process is the one thing in the language that holds a state. Were its address generalized, the state would be read at two types:

```ernest-fragment
type Cell(a) = Put(a) | Get(Reply(a))

fn cell(v : a) : Unit receiving Cell(a) = …

let shared = spawn(fn() = cell(None))       // refused
```

Generalized, `shared` would have the type `Address(Cell(Option(a)))` for every `a`: one process could be sent `Put(Some(1))` and then asked, at `Option(String)`, for what it holds. So a top-level `let` is generalized only where its initializer is a value, a literal, a negated number literal, a name, a lambda, a tuple or a list of values, a list built with `::` from values, or a constructor applied to values, and one whose initializer is no value, a call of `spawn` or any other expression, has the type the initializer gives (§4.6).

One exception: such a binding whose type holds no function type, no foreign type, no address, no reply and no abstract type of another module is generalized all the same (§4.6). Such a value is data, a list, a tuple, a map, a set, a bitstring or a constructor over these, and refers to nothing outside itself: to no process, which an address, a reply or a function's capture would name, and to no state of the host's, which a foreign type names, `Ets.Table(k, v)` among them, but by a key that foreign code of its own module keeps a state under (below).

A variable of its type stands for a component the initializer put nowhere, a standard library primitive being trusted here as everywhere and another foreign function's return checked for it (§8.4), so an instance at any type reads nothing written at another, and `Map.empty : Map(k, v)` is generalized as `[]` is.

An abstract type of another module is not read through, since its fields say what its values are made of and not what they name. With `abstract type Slot(a) = Slot(Int)`, the `Int` may be a key that a foreign function of its module makes anew at each call, and under which two others keep a value of type `a` in the host. Each keeps the first promise (section 2) while a key is held at one type. Were another module's `let s = Slot.fresh()` generalized, a `String` kept at `Slot(String)` would be read at `Slot(Int)`. Not generalized, the value a call gives another module is held there at one type, and no constructor of the type is written there (§4.4).

In its own module an abstract type's fields are read, and those of a type that is not abstract are read in every module. A module that binds its own key so, or declares the type with its constructors shown, leaves the first promise to its foreign code (section 2), which keeps it where it names the host's state by a foreign type, and otherwise breaks it, outside the argument.

A `Process` does refer outside itself, and is generalized all the same: it has no type parameter through which a component could be read at two types. A `Clock.Alarm` is not generalized, in another module since it is abstract, and in `Clock` since its representation is a foreign type (§4.6, Appendix E.15).

Where the type is not generalized, a variable left in it is none, `Never`, or an error. An effect variable that stands in no value position and is not process-only is none where it stands as a function type's effect alone, one's or several's (§3.9, §4.6). Each function whose type carries it keeps its derivation at the variable, which holds at every type put for it, and by section 3's lemma for `self` and `monitor` and by 6.2 for a body that names no mailbox it reads no mailbox at the variable and puts no value in one, so it runs as one that receives nothing; where the variable stands within a parameter's function type, none restricts the caller to a function that receives nothing, which stands wherever one that receives is expected.

Where such a variable stands as a type argument, alone or beside a function type's effect, it is `Never` throughout (§4.6), a type with no values: a function whose type then receives `Never` runs only where the mailbox type is `Never`, in a process of that type or in an initializer (6.4), and binds nothing it receives. A spawned function's unfixed mailbox type is `Never` (§6.2), a mailbox type with no values: nothing is sent through the address, and the function runs in a process whose mailbox no message of its type reaches (6.4). Any other is an error, a process-only effect variable among them, since its function waits in a mailbox nobody named, and `shared` above, since each instance would read the one process at a type of its own.

Nothing in a type says whether a call spawned, since sending and spawning carry no mark, so the form of the initializer decides, as ML's value restriction decides; a spawn reached through a helper or through a function a call returns is a call all the same, and a call in the body of a lambda the initializer only builds is the lambda's. A block's `let` is generalized only where it binds a lambda, which evaluates nothing.

A `fn` is generalized over the variables of its type that no name in scope around it holds (§3.9): each call makes its processes anew, so two instances share none of those, and a process it captures is held by a name around it, whose variables it is not generalized over. A local `fn` that sends to a block's `let c = spawn(fn() = cell(None))` has `c`'s variable in its type, held by `c`, so every call of it is at the one type `c` has.

### 6.2 A function that receives nothing where one that receives is expected

The rule (stands) of section 3 is §3.9's: an expression whose type is a function type without `receiving` takes a fresh effect variable in its place. It is sound because a body that receives nothing takes no (receive) step and asks for no delivery, so it reads no mailbox at a type that is not its process's; it may send, spawn, answer and print, and each of these is checked against the address it names and not against the mailbox of the process that runs it, so it keeps I1 to I3 in whatever process runs it.

The rule applies to the expression's own type and to no type inside another: `List(() -> Unit)` is not `List(() -> Unit receiving M)`. That is a restriction, and needs no argument. The converse is refused, and 6.3 says why it must be.

A spawned function's mailbox type that nothing has fixed by the end of the definition the spawn is written in or of its group (§3.9), a local `fn` and a lambda a `let` binds among them, or, where a name in scope around that definition holds it, by the end of the definition around it, held by no parameter's type of the definition or of a function it answers, at any depth, and not the definition's own mailbox type, which each call fixes, is `Never` (§6.2, §3.11). `Never` has no values, so no message is ever sent through such an address and none reaches the process, so I1 holds of it with nothing to check, whatever its function reads; no use of the address at another type can come later, since the inference of every definition that holds the variable has ended and the type is fixed in it.

### 6.3 Process-only

An effect variable that stands in no value position may be instantiated with none (§3.9). A function that waits in a `receive` that fixes no type for the message it takes (§3.9) has such a variable and must not be taken for one that receives nothing: it reads its process's mailbox and takes any message its guards admit from it, so claim 3 holds of it as of a `receive` that binds. The variable carries the process-only restriction, and none does not instantiate it. `Clock.sleep` (E.15) takes no message and binds nothing, so a function that waits in it runs in any process: its (sleep) step takes nothing from the mailbox and meets an asked restart alone (section 5); an initializer may sleep (6.4).

Claim 2 rests on this where the language runs functions outside the process they were written for. The function of an adapted address runs in the sender or, on delivery, in a process of the address's own, in no process of the target's (§6.5). A wrap is applied by the runtime (§6.9). A guard is evaluated while a message is selected (§6.3), and a member is called at an operator (§4.8). Each is typed as receiving nothing, so none reads a mailbox for a message; a wrap or an adapted address's function may send, print or sleep, which reaches no mailbox but the address's, a sleep there being the applying process's wait, which no restart asked of the recipient reaches (§6.9); a guard calls nothing. Were a function that receives accepted there, its `receive` would read one process's mailbox at another's type.

A foreign function whose mailbox type is a callback's, `receiving e` with a parameter `(a) -> b receiving e`, is typed by the callback's and runs in the caller, so the type says nothing of what the function itself reads; §4.7's promise, section 2's third, says it reads and delivers through the callback alone, which is typed as the caller's own, so claim 3 holds of the call as of a call of the callback. The standard library's seven such functions, the private ones beneath `Set.map` and `Set.filter` (Appendix E.4), `List.sort` (Appendix E.2) and `Map.map`, `Map.filter`, `Map.fold` and `Map.mergeWith` (Appendix E.3), call their function and touch no mailbox; the private function beneath `Test.faults` (Appendix E.24) answers a function of its argument's type, which runs the argument and touches no mailbox; `Peer.compute` and `Peer.computeAnywhere` run theirs in a process the peer starts, as a spawn does (section 7).

`restarting` needs no restriction: a function that receives nothing may restart, and a restart empties the mailbox of whichever process runs the function, the one it was spawned in or, for an adapted address's function, the sender's, and ends every call waiting on it (§6.9), so no mailbox is read at another's type, since emptying binds nothing. Where the runtime applies a function for another process, a wrap or an adapted address's function on delivery, a restart is refused (§6.9), so the runtime's own process is never emptied in a program's name and no message waiting for an adapted address is lost.

### 6.4 An initializer runs at `Never`

A top-level initializer is typed receiving `Never` and run in the entry process, whose mailbox type may be another (§4.6, §8.5). It is the one body that runs in a process of another mailbox type than its own, and `Never` is what makes it safe. `Never` has no value. So `self()` in an initializer is an `Address(Never)`, to which nothing can be sent; a wrap `(Down) -> Never` cannot return a message; and a `receive` there is a type error (§6.8). A function that receives, called there with its mailbox type at `Never`, a process-only one among them, waits for a message that cannot come; where nothing else can run, the runtime faults the entry process with `Fault("deadlock")`, and otherwise it waits (§6.8, §8.6). No value therefore reaches the entry process's mailbox before `main` runs, and `main` begins with I1 holding at its own mailbox type.

A wrap into `Never` an initializer gave `monitor`, `spawnMonitored`, `Clock.alarm` or a subscription is applied when its process ends or its time comes, which may be once `main` has begun: it returns no message, since `Never` has no value, and a fault in it is the fault of the process it delivers to, `main` (§6.9), so it puts no value in `main`'s mailbox; the fault is met at the `receive` of `main`'s that reaches it, or as `main` returns where none has, and binds nothing (section 5).

`Code.load` evaluates a module's bindings at `Never` too, in an evaluator of its own and not in the calling process (Appendix E.28), so the one body that runs at another process's mailbox type is still the initializer in the entry process: a function that receives, called in a load's binding, waits in the evaluator for a message that cannot come, which the runtime faults as a deadlock once no progress is possible, and the load refuses (§8.6), and the caller's mailbox is read by nothing.

### 6.5 A reply is a value

§6.6 puts no rule on where a reply may stand or how often it is used: a `Reply(τ)` is a value as an `Int` is, held in a list or a map, sent on, captured or dropped, and compared by no `==`, as an address is not (§3.10), since it names a call and not a value. The argument needs no discipline, because what the type promises is what the runtime keeps. The type promises the answer's type, and `answer : (Reply(a), a) -> Unit` checks it.

The runtime promises one answer: the reply is the host's alias for the call, which takes the first answer and deactivates (§6.6, §12.2, §12.6), so a second holder's answer, a late one or a foreign one is dropped, and I3 asks nothing of how many hold it. §6.6 gives the caller a deadline, the end of the callee, or, for `callForever`, the callee's life.

### 6.6 An operator

`a + b` is the call `T.+(a, b)` for the type `T` of its operands, chosen once the enclosing definition is inferred (§4.8). The member is a function, its type `(T, T) -> R` is checked at its declaration, and nothing is chosen while the program runs, so an operator adds no step to section 5. Where the operand's type is a type variable of the signature, the member is the requirement's (6.7), and on any other type variable the operator is refused. An operator carries nothing the program did not declare. The prelude's `compare(a, b)` is the call `T.compare(a, b)` chosen the same way (§3.10), and this paragraph is its argument. A member stands in no expression (§4.5), so every call of one is such a resolution, and no member reaches a program as a value but through a requirement (6.7).

A tuple has no member: its `compare` is the language's, its components' compares in order, each chosen as the paragraph above chooses a member or, for a component that is a tuple, by this sentence again, so by induction on the type it is typed as a member is (§3.10, Appendix H).

The call is typed against the member's declared type as any call is, so a member whose declaration writes `Vec(Int)` is refused on operands of `Vec(String)` (§4.8).

The member is the one declared with the prefix `T.` in the module that declares `T`, or for a prelude type in the standard library module of its name (§4.2, §4.8), and no other function is taken for it: an unprefixed `compare` of the module of `T`'s name, or of a module that a `use` names by `T`'s name, is not `T`'s, whether or not `T` has one. A member's qualified name is no value's (Appendix H), so a form names the member and that function apart.

### 6.7 A requirement and what supplies it

`needs a.compare` is a parameter the program does not write: the member, of type `(a, a) -> Ordering`. The argument is that every use of a declaration with a requirement is given the member, of the right type, when the program is compiled (§4.9).

- **At a known type** the type's member is supplied, and its whole type is checked against the member's shape at that type, so a member declared for `Vec(Int)` alone does not serve `Vec(String)`.
- **At a tuple type**, which has no member, the language's `compare` is supplied, each component's `compare` supplied by these rules, by induction on the type (§3.10, §4.9, Appendix H).
- **At a type variable of the enclosing signature** the enclosing requirement supplies it, and a variable the enclosing declaration's requirement does not name is refused.
- **`show` at a type built from type variables** the enclosing requirement names `show` for is the type's descriptor with each variable's descriptor, which came in as that requirement's member, in the variable's place (Appendix E.1). A descriptor passed in describes every value of the type its caller instantiated the variable to, by induction on the calls that supplied it, so the composed one describes every value of the instance. A descriptor passed in binds each recursive reference inside it, so it stands in a variable's place whatever recursive type encloses it.
- **Anywhere else it is refused**: at a variable nothing fixes, and in a top-level `let`, which declares no requirement.

A requirement is never inferred from a body and is no part of a scheme, so no function value carries one unmet: a declaration taken as a value is taken with its members supplied. A type has one member of each name, and a tuple type the one `compare`, so the type alone decides what is supplied.

A requirement is supplied before its definition is generalized (§4.9), as an operator is resolved (§4.8), so an argument that a supply fixes as the member's (§4.8) is fixed in the definition's type, and no instance of a block's lambda or of a local `fn` holds it at another. A fill's members and a name taken as a value are supplied so too (§4.9, §5.6), and a `show` is supplied then at a type known whole, so no instance is shown at another type. A member receives nothing, so supplying one changes no mailbox type.

### 6.8 A derived `compare`

`derives compare` makes a `fn T.compare` that is checked as any member is (§3.5), so it needs no rule of its own. Its requirement names the members of the parameters the comparison reaches, found as a least fixed point over the type's recursive group; a field whose type has no `compare`, or has it at other arguments than the field's, is refused at the declaration. It compares two finite values by constructor and then by field, and by 6.9 it calls itself at its own type alone.

### 6.9 The rule for a recursive group's types

Within a recursive group, a type of the group is named at the parameters of the type declared, each in its place, so the types of a group take the same parameters (§3.9). Two things rest on it. Unfolding a type reaches the group's types at the same arguments only, so the properties a type has through its fields, that it has equality, which parameters stand in value positions, what a derived `compare` requires, are least fixed points over finitely many types. And a function over the type calls itself at its own type, as §3.9 requires of every recursive call, so a function can walk every type that is declared.

### 6.10 Equality

`==` on two values of one type is defined, so it cannot go wrong. On a value of an abstract type it compares the representation, whose equality the type's own covers. Outside the type's module it is refused where the type derives neither `equality` nor `compare` (§3.10, §4.4), which narrows what builds and changes no answer. The equality constraint (§3.10) keeps it from a function type, the type of an address or of a reply, and a type that holds one, where the host's answer would not be the language's; on a value of a foreign type the host's exact equality is the language's answer (§3.10).

The constraint travels with the scheme: a definition generalized over a type variable is read with that variable taken for a type without equality, and where the reading meets `==` the variable takes the constraint (§3.9); it is checked at each instance, and where a constrained variable is bound to a type, it passes into the variables that type holds (§3.10), since the two are one where the value is passed alone and where it is passed inside another value the reading finds the type where the constraint forbids it. A variable that type does not hold, a parameter no field holds, takes none: no value compared holds a value of it, so the host's comparison never meets one.

A foreign function has no `==` to infer it from: the mark its signature writes (§4.7) puts it on the scheme as the inference would, and from there it travels and is checked as an inferred one is. Foreign code that tests values for equality at a variable without the constraint breaks its promise (§4.7) and no claim. The test is the host's, on values that crossed as they are (§8.4), and it changes no value and no mailbox. What the function returns crosses as any return does. The standard library's functions keep Appendix E, which names the ones that require equality.

## 7. Across nodes, a reload and the end

A program runs on several nodes (§8.3, §8.7), and the four claims hold on each node as they hold on one. Four things are added for it: which two types are one, where a remote address comes from, what crosses a node, and the code that crosses. The section then argues the two claims section 1 names beyond the four.

**Which two types are one.** Every definition has a hash, the SHA-256 of its canonical form, and a type's hash covers its name, its parameters, the `compare` its module declares or derives for it and its constructors with their fields' types' hashes (§8.7, §11.1, Appendix H). Two nodes that hold one hash hold one function or one type. A type's hash covers its order, so two types of one hash order their values alike, and a value of an ordered container, built under one `compare`, never crosses into code that reads it under another. The one exception is a `compare` that rests on a foreign function of the program's own, which the hash holds by its name and type alone (below): a set built under a foreign `compare` whose host code changed is read under the new (Appendix E.25), which is foreign code's doing, outside the argument (section 1).

The form holds whatever the back end reads of a definition, every name resolved to the identity of what it names and every inferred type the emitted code depends on (Appendix H). It holds a top-level function's qualified name, and leaves out a binding's name, the definition's positions, whether it is exported and whether a type is abstract (Appendix H). A spawn's site shows the name and the positions as a `String` the runtime never compares, and a program that reads a site from a `Down` computes with what the hash leaves out (§8.7). The one place abstractness shows at run time, a `show`, carries its view in the showing function's form, so two bodies that print differently hash differently. So two definitions of one form compute alike. That two forms never share a hash is SHA-256's, assumed.

What the hashes leave out, the runtime's functions, the standard library and every foreign declaration over a module of OTP's or of `ern`'s, is assumed the same on every node by the floor (§8.7), which *What is not argued* states. A foreign declaration over a module of the program's own is in the hashes by its name and type alone. What its module does is foreign code, outside the argument (section 1).

**Across a reload.** On one node, across the shell's reload, two versions of a type are two types by hash. A binding made before the reload keeps the type it was checked under, and the checker refuses a message of one version to an address of the other (§11.2). So I2 holds on one node as the hashes hold it between nodes, and the host's one representation of the two versions' constructors is never reached by a message of the wrong one.

A binding of a reloaded module whose evaluation a fault cut short keeps its previous version's value only where the previous version has the binding of one hash. A binding's hash writes its type out, so the value is of the binding's type, and I1 holds of it. A constant (§4.6), compiled to its value (§11.1), has that value whatever faulted before it, and the value is its own text's, of its type by §3's typing of a literal and a constructor, so I1 holds of it too.

`Code.running(f)` gives addresses that no spawn and no find gave, of type `Address(m)`, `m` the mailbox type `f` names. Each is the address of a process whose stack holds a frame of the definition `f` reaches, whose form, and so whose mailbox type, is `f`'s (Appendix H); or a frame of a definition of `f`'s name (Appendix E.28), whose mailbox type has `m`'s hash, of whichever version. Such a process runs that definition or a function it called, in a process of that definition's mailbox type by claim 3. Two types of one hash are one (*Which two types are one*), so the process's mailbox type is `m` and I2 holds of each address.

For an `f` that receives nothing, or that is process-only, which runs in a process of any mailbox type, the addresses are of `Address(Never)` (Appendix E.28): no `send` is typed to one, so nothing reaches the process through them, and I2 holds of them as of any address of `Never`.

**Where a remote address comes from.** A `Peer.Service(m)` holds the hash of its message type beside its name, and a find answers an address only where the offering node holds the same hash (§8.7, Appendix E.27). So an address a find gives has the type `Address(m)` of the service, which is the mailbox type of the process it names, and I2 holds of it whatever builds the two nodes are of.

A spawn's function is named by its identity. The peer starts it only where its code table holds that identity and every binding its reach names has its value there, a constant having it wherever its form is, made from the form and evaluated nowhere (§8.7). A definition's reach is hashed into it, so the function runs on the peer over the definitions it was compiled with, which is I1 there. The spawn answers `Address(N)` for `f : () -> Unit receiving N`, which is I2.

No other operation gives a program a remote address. Every one it holds came from a find, from a spawn or a compute, inside a message whose type was agreed by one of them, inside a call's answer, which travels by the host's alias at its `Reply`'s type, agreed as the message that carried the reply was (§6.6, §12.6), or among the values a function spawned on a peer captured, which the spawn's check admits as it admits a message's.

**What crosses.** A value crosses as a value, in the host's external term format, and a type is bound to its node where a value of it could not: one that holds a function type, a foreign type, a resource, a socket's, a listener's, a program's or an open file's message type, or an address or a reply of a bound type (§3.11). That no bound value is used on another node is by the four refusals, and by the one way a bound value crosses, as the payload of an adapted address, which no operation on another node reaches. A service is refused at a bound type, so no remote address of a bound type comes from a find.

A spawn is refused where its function's mailbox type is bound or holds a type variable, which a later instance could make bound. The exception is a mailbox type that is itself an unfixed variable (§6.2), which no instance reaches and which is `Never`, so that no message reaches the process. So no remote address of a bound type comes from a spawn.

A spawn's function is a top-level declaration's name, which captures nothing, or a lambda or a `fn` written in the definition, whose captures are the locals its body names. The spawn is refused where one of them, its type read at the end of the top-level definition, is bound or holds a type variable and so might be bound, and where the body uses a member of a requirement in force, a function the definition was given. So no bound value crosses with a function. `restarting` applied to one of these captures the limit, of the prelude's `RestartLimit`, which crosses, and that function, and nothing else. A function that came by any other way is refused, since its captures are not in its type, and `Peer.spawn` is never a value, so no call escapes the check.

A compute's function is checked as a spawn's is, so no bound value crosses with it either. Its value crosses back at the type `a` the compiler checked at the compute, read at the end §3.11 gives it, known whole and unbound there, for `Peer.compute` as for `Peer.computeAnywhere` (§3.11, §8.7). The process on the peer is the runtime's: it applies `f` over the definitions it was compiled with, whose form writes its result type out (Appendix H), of which `a` is an instance, and sends the caller its value. So by the functional steps there the value it answers is of `a`, and the caller's `Right(v)` holds a value of its type, which is I1 of the caller.

What crosses instead of a value is a fault's cause and trace, text, delivered as a fault of the caller (section 5), or a `Reason`'s text in `Other`. A utilization crosses a `Float`.

Every remote address a program holds is therefore of an unbound type, so every message sent to one is of an unbound type, and so is everything inside it.

An adapted address crosses with its captured values as payload: its function receives nothing (6.3) and runs only on the node that made it, where those values are at home, and the message it makes is of its target's mailbox type (I2), sent on from there (§6.5).

An adapted address held on another node keeps none of its captured values alive on the node that made it (§6.5). An address or a resource among them whose process has ended when the function runs is a value of its type, as it is on one node. A value of a foreign type is one whatever the host still holds for it, since no check looks into one (§8.4). What a foreign function does with it is foreign code's: its raise is a fault of §12.3, a defined step (section 1), and its return is checked (section 2, §8.4). A fault in the function is the target's (section 5), and puts no value in a mailbox.

A reply crosses inside a message as any value, at the type the message's hash agreed, and is answered through the host's alias, which takes one answer (§6.6, §12.6). So I3 holds with the processes of every node as one configuration. What a callee's node holds of the call is part of the runtime's record of the call, which answers nothing (section 4).

A reply a spawned function captured crosses with the spawn as any value does, and the spawner keeps its copy, a message being a copy (§10, Appendix E.27). Where the spawn fails and no process starts, the call ends by its deadline or by the spawner's answer (Appendix E.27), of the call's type by I3, as a call whose reply an ended process held does (*Faults, kills and restarts*).

A `Down` with `Unreachable`, and one with `Restarted` that a restart of a process of another node gives a restart monitor, are made by the watcher's node and reach the watcher through its wrap, at its mailbox type, as every message the runtime delivers does (section 5). The restart waits for each node's answer, which comes through a host's alias of its own that takes one answer and is let go when the wait ends (§12.6), so nothing of the wait is left in the new run's mailbox, and I1 holds there as at a restart on one node (§6.9, §8.7).

A `send` to a process of a node out of reach, and a `kill`, do nothing (§6.2). A send to an adapted address an earlier start of its node made, or an earlier run of `ern test` over a directory (§11.2), is dropped, its function not applied (§8.7). A message that waits in a process kept for an adapted address when that process is killed is dropped with it (§6.2, §6.5). Each keeps I1 as a send to an ended process does.

**Code that crosses.** A spawn carries to a peer the definitions of its function's reach that the peer lacks, each as its canonical form, and the peer verifies each against its hash and compiles the reach from the forms (§8.7, Appendix H).

The form holds the definition as the checker typed it, every name resolved to an identity and every inferred type the emitted code depends on (Appendix H), so the code the peer compiles is the code the sender's checker accepted, typed by the same rules, and I1 to I3 hold in a process on the peer as they hold in one on the sender.

A form that does not match its hash is refused before anything of it runs, and nothing of a reach runs before all of it is loaded, so no process runs a definition whose references are not there. A member of a mutually recursive group is hashed with its group and crosses with it (Appendix H), so no definition is compiled apart from those it was typed with.

A foreign declaration that crosses is called on the peer through §8.4's check against the type the reach carries, which is the type the sender's checker gave every call of it, so the boundary holds there as on the sender.

What a definition names beyond the spawned function's reach is linked as its reach is.

A binding the peer holds without its value is linked to its holder, which a later spawn's check reads where the code reads it, valued or not (§11.2). So a process takes its value only where it has one. In the window between a spawn's check and a refused load that takes the value back, the read ends in §7.4's fault and no value stands in for it (§11.2).

A binding held in no unit, or a foreign function whose module, or the function in it, the peer lacks, is linked to a fault that names it. No process reaches that fault, since every spawn's reach is checked before its process starts and the spawned function's body names nothing beyond its reach (§12.7).

A foreign type a definition names is linked by its name, with no declaration of it on the peer. No value of it crosses but as an adapted address's payload, which nothing on the peer touches (§3.11). So every value of it there is foreign code's on the peer, whose promise is outside the argument (section 1), and §8.4's check looks into none (§8.4, *Type variables*).

The peer is trusted as a peer is (§8.7): what a faulty peer sends is outside the argument (section 2, *What is not argued*).

**A process's code stands while it runs.** A unit once loaded is held for the node's life, but for a session's own and `ern test`'s. A session lets go an input's unit that declared nothing and built no function value once its answer is in and its process has ended, and an expression's once a later expression binds `it` and no input the session keeps reads the value its getter gives (§11.2, *Inputs*). At the session's end every unit of its own goes but one a process still runs, kept while it does, and one that declares a function or builds a function value, kept for the node's life with every unit of the session its code reads (§11.2, *The attached shell*), so that a kept function reads no getter of a unit that went.

A unit of a run of `ern test` over a directory is held for its run, whose processes have all ended with it (§8.6) and whose adapted addresses are dead after it, so that no message applies a function of it (§11.2). So no process loses the code it runs or a function it holds, and a process's typed body stands while it runs.

**No process of the node runs after its end.** The runtime delivers `wrap(reply)` to each subscriber of `Os.subscribeTermination` at its own mailbox type, as every message the runtime delivers (section 5), so I1 holds. The reply is fresh, of the type the wrap takes, and answered through the alias, so I3 holds.

The end waits for the answer, the subscriber's end or its restart, or its delivery killed. A telling the runtime cannot make for want of room is waited for no longer, its subscriber given the fault (§7.4, §8.6). Each of these ends the wait as the callee's end ends a call (§6.6, §8.6).

The restart ends the wait however late the end's delivery to the subscriber begins, since a restart cancels the subscription with what is on its way to it (§6.9) and a run is told once (Appendix E.23). So a delivery that finds the subscription gone delivers nothing to the new run. A restarted run that subscribes again where the end still waits is a new subscriber, told and waited for as one made while the end waits.

So no process of the node runs after its end, which is §8.6's claim as it was.

An `Os.exit`, a termination once the end has begun or the interrupt cuts the wait short, and the end is as it was, every process ending with `ProgramEnd`. The caller of an `Os.exit` that began the end is told nothing, its subscription ended at the call, and waits in the call, which does not return, until it dies, killed or with `ProgramEnd` as the rest do (§8.6). No answer is owed by a process that cannot give one, so the end waits on no reply of the caller's. A subscriber that waits on the caller waits as any process waits on a call that is never answered (§6.6), which §8.6 holds to be no deadlock.

A process that faults while the end waits dies of its fault, its monitors reading `Fault`, and one that faults once the kills have begun, or after the entry process's death where nothing waits, dies with `ProgramEnd` (§8.6): each is a `Reason`, delivered as section 5 delivers a `Down`. A process that waits while the end waits is no deadlock, since the end's own answers are in flight.

**What is not argued.** That a peer keeps the rules: a peer is trusted whole (§8.7), and a value of another type it sends on purpose is outside the argument, as a breach of one of section 2's seven promises is.

That a message arrives: a loss drops what was in flight, and the argument is of the values that do arrive.

That every node stands on the floor it proves, one major and minor release of `ern` on one major release of OTP: `ern`'s major and minor name the runtime's functions and the standard library's interface, which the hashes leave out, and a patch release changes no type of the standard library's, no foreign declaration's type and no form's version (§8.7, §12.5), so that two patch levels compute alike up to the fix.

## 8. What it leaves

- **The standard results it leans on** are not argued again: that Hindley-Milner inference gives each expression a type the rules of section 3 derive, and that the coverage check of §5.9 refuses a `match` that some value escapes.
- **The checker against the rules.** The argument is of the report. The checker's tests hold each paragraph of section 6 as a case that is refused or accepted.
- **Sessions.** A session declares a type anew (§11.2), a question of which two types are one, which section 7 answers by the hash: two declarations are one type where their hashes are equal, across nodes of different builds and across a reload in one session alike.
