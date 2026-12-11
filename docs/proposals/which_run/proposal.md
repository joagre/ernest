# Which run answered

Status: way 1 decided with the user, 2026-12-11, the plan's item 262, and built that day.

## The question

A caller watches a process that restarts in place, and calls it. The answer comes, and a `Restarted` waits in the caller's mailbox. Did the run that answered end at that restart, or begin after it?

The caller cannot tell. The answer comes outside the mailbox (report §6.6). The `Restarted` stands in the mailbox before the new run begins (report §6.9). So both orders leave the caller with the same answer and the same mailbox:

| What happened | What the caller holds |
|---|---|
| The old run answered, and then faulted | an answer, and a `Restarted` waiting |
| The process restarted, and the new run answered | an answer, and a `Restarted` waiting |

In Erlang a restarted process has a new pid, so a caller that calls the pid it monitors knows the run. `restarting` keeps the address across faults (report §6.5), and the run's identity went with the pid.

The other direction has no hole. A process that watches its callers takes their requests from its mailbox, where each stands after the `Restarted` of the run before it. The broker of `examples/lease_broker.ern` watches its clients so, and the guide's §6.5 teaches that direction.

## What the example does today

The example's client watches the broker, and after each answer reads a waiting `Restarted` with `after 0`. It drops what it held and keeps the lease just answered. That is right in the second order and wrong in the first, where the lease is the old run's.

A probe holds the client between the answer and its next read, and forces each order. With the client as it stands, the report of each fault left out:

```
old run answers, the broker restarts, the client reads on:
  answered
  the broker: Restarted
  ann drops none: the broker Restarted
  ann holds 1
  ann believes 1
ledger: none
the broker restarts, its new run answers, the Restarted unread:
  holding
  the broker: Restarted
  bob drops none: the broker Restarted
  bob holds 1
  bob believes 1
ledger: bob 1
```

Ann counts a lease that the restart voided.

## Four ways

### 1. The watcher asks the new run

Nothing enters the language. At a `Restarted` the watcher asks the process what stands, and takes the answer in place of what it held. It reads no mailbox after a call.

A request sent once the `Restarted` is read is the new run's, since the restart empties the mailbox before it tells its watchers (report §6.9). Where the process restarts again, another `Restarted` follows and the watcher asks again. So once no `Restarted` waits unread, the watcher holds what the running run says, whichever run gave each earlier answer.

The broker gains one request, `Held(Reply(List(Int)))`, answered with the leases lent to the caller's process. The client loses `unvoided`. The same probe, with that client:

```
old run answers, the broker restarts, the client reads on:
  answered
  the broker: Restarted
  ann holds 1
  ann drops 1: the broker Restarted
  ann believes none
ledger: none
the broker restarts, its new run answers, the Restarted unread:
  holding
  the broker: Restarted
  bob holds 1
  bob believes 1
ledger: bob 1
```

The example's three tests pass with it, and its output is unchanged.

It costs a request in the callee's protocol and a call at each restart. It asks that the callee can say what it holds for a caller. A callee that hands out what only its run gives meaning to, a handle or a number in a sequence, keeps who holds each, by `Process.fromReply`, as the broker does.

### 2. A run's number

The runtime counts the restarts of a process. `Down` gains a field `run`, and a function of `Process` gives a process its own number. The callee puts the number in each answer, and the caller compares it with the number of the last `Restarted` it read. The caller then knows which run answered, with no call more.

It costs a field of a prelude type that 35 tracked files name, and a function. The frame that tells a restart between nodes gains the number, which moves the protocol's version (report §12.5). The runtime records the number for the `Down` of a death. Each answer of such a service carries the number, and each of its callers compares it, at site after site.

A variant keeps the protocol clean: the runtime carries the number with every answer, and a third call hands it to the caller. That call stands beside `call` and `callForever` with their job (principle 2), the overlap that the log's *`Address.ask` Is Taken Out* refused.

### 3. The answer in the mailbox

The request carries an address in place of a `Reply`, and the callee answers with `send`. The log's *`Address.ask` Is Taken Out* names this form for a program that needs an answer's order.

It gives the order with the callee's other messages and not with the `Restarted`. The old run sends the answer, and a process of the runtime's own places the `Restarted` (report §6.9). The host orders the messages of one sender alone. To hold the order, every delivery to a process would pass through one sender, a mailbox of the runtime's own. *A `Down` Keeps No Order with the Dead Process's Messages* refused that mailbox for what each `receive` would pay.

The caller also loses the call. No wait ends when the callee ends, and a request that a restart emptied is lost without a word.

### 4. An address for each run

The host's own way. The service is not `restarting`. A keeper spawns the process again at each end and hands its address to whoever asks. A call then names one run by its address, and a call to a run that has ended answers `None`.

A program can write this today. It gives up the service binding whose address outlives a fault (report §6.5), and each client asks the keeper again after each end, which is way 1's request with a process more.

## Recommended: way 1, and a sentence in §6.9

Principle 5 decides: nothing enters the prelude for what a request written over it gives. The probe shows that the request closes the hole in both orders.

Way 1 is also the narrower promise. The report promises that a `Restarted` reaches its watcher before anything the new run sends, and the promise holds. What the reader predicts beyond it, that an answer shows its run, the report never said, and principle 1 asks that it now say so. §6.9 gains, after the sentence that orders the `Restarted`, as two cold readings left it:

> A watcher that calls the process it watches (§6.6) and reads a `Restarted` after the answer cannot tell whether the run before that restart answered or the run after it. Where no `Restarted` waits in its mailbox once it has the answer, the answer was sent before any restart whose `Restarted` it has not read.

No rule changes, so no paragraph of `docs/soundness.md` does.

Way 2 is what would be built if a program shows that it cannot ask. None does today: a callee that voids what it lent at a restart holds, by that fact, the record of what still stands.

## What follows a yes

- The sentence takes its cold reading and enters §6.9.
- `examples/lease_broker.ern`: the broker answers `Held`, the client asks it at a `Restarted`, `unvoided` goes, the header says why, and a test holds the new request.
- The guide's §6.5 gains the other direction: a watcher that calls the process it watches asks the new run at a `Restarted`.
- The line of `docs/known_issues.md` on the example goes.

## What no way closes

A caller acts on what it knew until it reads the `Restarted`. A request made on old knowledge can reach the new run, as in any system where messages take time, and the new run answers it by its protocol.

The example's broker faults on a lease that is not lent to its caller. So a `Release` that waits ahead of the `Restarted` in a client's mailbox faults the new run, which restarts again, and the client's call faults with it. A program must be built on purpose to meet it, and it gets its line in `docs/known_issues.md`. Way 2 alone could refuse such a request, by its number, and only where every request carries one.

## The probe

`/home/jocke/.claude/projects/-home-jocke-src-ernest/probes/item262/`, outside the repository: `patch.py` makes the two programs from the example as it stood on 2026-12-11, `today/` and `ask/` hold them, and `run.log` is what each printed. `notes.md` says how to run it.
