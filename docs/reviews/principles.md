# The principles review

The report's rules and the guide judged on §0, and §0 on what it decided. It runs alone, apart from the release review of [`release.md`](release.md), or inside the full review where the plan says so, merged as [`full.md`](full.md)'s *How it runs* says. Its readers read the report and the guide, L the log too, and the code only as *How it runs* allows, to see what a rule means. It changes no rule; its findings do, in the milestone the plan gives them. It judges rules and not defects, so it may run while another review's findings are open.

## When it runs

- When the user asks.
- Before a milestone that adds to the type system or to Appendix E.0's rules, which the plan names.

## How it runs

As the full review's readers run ([`full.md`](full.md), *How it runs*), with three differences. The readers read a clone of one revision of the report, and no check runs before them, since they run nothing. L is given the log's entries its brief names. A reader in doubt of what a rule means reads the code that implements it, `src/`, as what is built and never as what is right.

## The readers

Four readers, in five agents where L reads in one part.

- **P, the principles**, with the full review's brief, in two parts: §0 to §12 with Appendices A to D and H, and Appendix E with F and G. Beside the report it reads what the plan proposes to add, told that it is proposed and not decided, so that the addition is judged with what is there.

  For each rule it also says whether the principles as written would admit the opposite rule as well. Where they would, the principles do not decide the rule, and the reader proposes the sentence for §0 or E.0 that would.
- **K, the cold reader**, with the full review's brief, over the whole report: what "consistent" means, a rule another rule contradicts or makes unreachable, and a builder made to guess. In Appendix E it also reads every function against E.0's rules and every rule against its functions. It reports every list of exceptions inside a rule, which is a rule stated at the wrong level. With each it restates the rule so that the list falls out and only the exception the report must keep remains.
- **W, where the guide works hard.** Reads `guide/language.md` and the report. "Read the guide as one who knows the report. Report every place the guide explains why a rule is as it is, warns, or says 'note that', with the rule that made the sentence necessary. Report every place it teaches a way around a rule, and every job it must teach two ways. Report every example whose shape a reader of the report would not have predicted. Apart, list every rule of the report the guide never teaches and never uses."
- **L, the log.** Reads the report and, of `docs/log/`, the entries since the last principles review, which the log's index dates, and the families those entries fall into. The earlier families are closed (*The findings*). The log whole grows with every decision, so it is never read whole again. Where the entries since that review are more than 40,000 words, L reads them in parts by date, each a reader of its own and at most 40,000 words, and the brief says so.

  "Read the log's entries since the last principles review as a set. Group them into families, a family being the decisions one sentence would decide. Among the families you find are what the host's semantics decide, what is refused when a program is compiled and what faults when it runs, and what is a member and what a module function. What waits and what answers at once is another, and so is what the standard library admits. For each family, list its entries and the principle each cites, and say whether the principle as written implies the verdict or would have implied the opposite as well. Where it would, the family lacks a deciding sentence, and you propose it. Apart, report every entry decided on cost, on time or for now, with whether its reason still holds. Report too every two entries that decided alike cases differently."

  It hands in the families, the one with the most undecided entries first.

## The models

Every reader runs as [`full.md`](full.md)'s *The models* says, none of them a reader of the code. The session makes the decisions with the user, the sentences they add to §0, E.0 or a section, and the edits that carry a decision through the report and the guide. Its agents make the edits that carry it through the code.

## The findings

- They go to `findings.md` under a heading of their own, by family, each line naming its reader's letter and number, the readers' lists below, as the full review's.
- A line's decision is one of these:
  - `sentence`, a rule added to §0 or E.0;
  - `report`, a rule changed or removed, or a disagreement between two sections that needs a choice;
  - `kept`, with the principle that keeps it;
  - `guide`, the guide changed where its rule stays;
  - `fix`, a defect or a disagreement between two sections the readers met on the way that nobody would argue about, made at once as [`full.md`](full.md)'s *The findings* says;
  - `log`, an entry of the log marked superseded or its reason restated;
  - a milestone's number, an item planned there;
  - `dropped`, with the reason.
- The decisions are taken with the user one at a time, in prose, in two rounds. First come the sentences, since they are the measure: P's and L's proposals are compared, one both make being the strongest, and each is accepted into §0 or E.0 or refused. A sentence enters §0 only where it would stand whatever forms the language has. One that names a form, lists cases or states an exception is its section's rule or the log's verdict on the family (the log's *§0 Cut to Its Measure*).

  Then comes each family, under the principles as they then read. A rule goes only where the smallest program that shows it reads better without it, never for being a rule (principle 1). It never goes where a program under `examples/` or one a newcomer wrote gets harder without it.
- A family decided is closed: the log records the principle that decided it, and it is not reopened before 1.0 but by a program that shows a case the decision did not.

## Its cost

Five agents and one for each further part of L, half a day; the decisions at the user's pace; then the milestone the plan gives the edits.
