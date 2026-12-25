# Writing

How to write a document that a person reads. CLAUDE.md says which documents are tight and
which are plain. This file says how to make either one easy to read.

## The reader

Ernest's reader is an experienced programmer, most often one who knows Erlang, sometimes one
who knows ML or Haskell. Do not explain a process, a mailbox, pattern matching or type
inference. Do say where Ernest differs from Erlang, since that is what the reader came to
find out.

## Voice

Write as the README and the tour are written: a claim, its evidence and its cost, then a
pointer. No filler ("it is worth noting"), no hedging, no list of three for its rhythm, no
em dash, and no word that only sounds good, such as "seamless", "powerful" or "robust".

## Four kinds of document

Each document does one job, and the job decides its voice.

- **The tour** teaches by doing: a step, its code, and what the step shows.
- **The guide** teaches the language, each rule where a program first needs it, with
  exercises.
- **The deployment guide** shows how to do a job: the task, the commands, and what to watch
  for.
- **The report and the module pages** state the rules, for a reader who looks one up.
- ***Why Ernest*, the FAQ and the log** explain why.

A sentence that belongs to another kind of document goes there, and a link points to it.

## Sentences

- **The actor is the subject and the action is the verb.** Write "the shell takes the lock",
  not "the taking of the lock by the shell".
- **Old information comes first and new information last**, so that each sentence starts
  from the one before it.
- **One idea to a sentence.** Aim for about 20 words on average over a page, and let the
  lengths vary. A sentence past 35 words is read again, and cut where it holds two ideas.
  One that reads clearly in one pass stays, up to 45 words. A reason and its result are one
  idea, and so are a condition and what it limits: cut a long sentence elsewhere, or say the
  reason or the condition again in each part.

  This binds a sentence you write or rewrite. `make sentences` lists those past 35, and a
  test holds the ceiling of 45. Both leave out the report, the log, the proposals and the
  released notes of `CHANGES.md`.
- **A gloss alone is a definition.** A term explained in passing, or a list of examples,
  reads as the whole truth once it stands in a sentence of its own. Check it against the
  section that owns it, or keep "such as".
- **Name the thing again rather than point back to it**, by exactly what the pointer meant,
  no wider and no narrower. A pronoun for the subject of the sentence before stays. Avoid
  "the former", "the latter", "the last two" and "that of".
- **One possessive to a phrase.** Write "the owner of the shell lock", not "the shell's
  lock's owner", and "a process of the operating system", not "one process of the
  operating system's".
- **Keep the verb a verb.** Write "when the process exits", not "on the process's exit".
- **Keep normal word order.** Write "it rewrites each long sentence", not "it says plainly
  each long sentence".

## Pages

- **A section opens with its point.** The details follow.
- **A heading says what its section holds**, in words a reader would search for.
- **In the tour and the guides, the code comes first** and the rule it shows comes after.
- **Parallel items are a list, and a comparison is a table.**

## Rereading

After an edit, reread the whole paragraph as its reader would, not only the sentence that
changed. A paragraph that grew one fact at a time reads well only if someone reads it again
from the start.
