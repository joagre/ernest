# The full review

Eighteen readers, each over the whole of its area. Between them they read the report, the guide, every other document, and all the code: the Erlang and the Ernest, the helper in C, the site's JavaScript, the Emacs mode, the Makefiles and the launcher. It is expensive and runs seldom. What every release runs is [`release.md`](release.md)'s.

## When it runs

- Only when the user says so. It is expensive, and no milestone, plan item or release starts one of itself.

It does not run while the findings of the last one are open.

## How it runs

- [`release.md`](release.md)'s *A fresh clone builds and passes* runs before a reader starts, and `make cover` with it, and the readers read and run that clone.
- Each reader is an agent of its own. It is given its brief and the files it reads, and nothing that argues for them, such as the log or another reader's list.
- A reader is handed `CLAUDE.md` as every agent is. Its brief stands in place of it and says so in one line, and the one rule of it a reader keeps is to leave untracked files alone. A cold reader, K or N, has read nothing but what its brief names: neither the log, the plan, a proposal, the code nor another reader's list.
- What a brief needs of the log, the last counts and the earlier newcomers' programs, the session writes into it.
- Before the briefs are written, the session searches the log since the last full review for what an entry left to it, and gives each a reader.
- A reader edits nothing in the repository. It tries a program in a scratch directory of its own, with the clone's `bin/ern`.
- The readers read one commit, which the findings name, and run side by side.
- An area too large for one reader is read in parts the session cuts, each by a reader of its own with the same brief. A reader has no helpers.
- An area that a release review's reader read whole since the last full review is read again only where it changed since. The release review's findings name the commit that reader read, and `git diff` from that commit says what changed.
- Every reader names, in its area, each thing that exists for a reason an earlier milestone had and a later rule removed. It may be a copy, a helper, a table, a check or a rule, kept because nothing broke. The pattern is a decision made when the toolchain was small and followed by every later rule in the same shape. The reader asks whether anything still needs the thing. When the session sorts the finding, it reads in the log what the thing was for.
- Each reader hands in a numbered list, most serious first. A finding gives its place, a file and line or a section; a short quote; what is wrong; a program or a command that shows it, where there is one; and a one-line fix. Defects stand apart from matters of clarity. Where a reader writes Ernest, the places the language made the work harder stand apart from both.
- A reader hands its list back as text, and the session writes it to a file under its scratchpad, as [`agents.md`](../agents.md)'s *An agent's report* says.
- Where the plan puts the principles review of [`principles.md`](principles.md) inside this one, the two run merged, so that each lens reads the report once. P carries that review's brief as well, in that file's parts, and K its additions over Appendix E. W is added, and the log's reader, its parts named PL so that they are not taken for this review's L. The principles findings stand under a heading of their own, as that file has them.

Once the lists are in, the round:

- The findings are sorted and the `fix` lines made at once, as *The findings* says. An agent owns its files and no other's, the checker's, the runtime's among them.
- No agent runs `make`. Each compiles what it changed into a scratch directory of its own and tests there.
- An agent runs the program or the command a finding gives before it makes the fix, and hands back a line whose program does not show the defect.
- What crosses between agents, a cause text, a frame's form, a glossary word, goes through the session as sentences, the report's sentence first.
- The `decide` lines are a second round, taken with the user one at a time, the argument before the verdict, as CLAUDE.md's *Who decides* says. Before a line is taken up, the log is searched and the program is run. What is decided is then built by agents as the `fix` lines were.
- The order of the `decide` round and the fixes is the plan's to change for a run.
- The session integrates: it builds the tree, runs `make test-full`, closes the seams between the agents' files, and reads every diff back before the commit.
- `git status --short` is read before the readers start and compared after them and after a round, as [`agents.md`](../agents.md)'s *Before and after* says.

## The readers

A reader's letter names its findings: C12 is the code reader's twelfth. The lists of a reader's parts are numbered through, as one list.

- **P, the principles.** Reads the report, the five files of `report/`. It starts from `make terms` and `make citations`.

  "Read §0, then the whole report against its five principles alone. Report every second way to do one job (principle 2), and anything a program does that its text does not show (3). Report grammar that needs backtracking, or lookahead that is unbounded or that the prose does not name (4). Count every concept, primitive and reserved word against the last counts the log records (5). For each finding, write the smallest program that shows it, and say what a reader who knows the rest of Ernest would have predicted (1). Then, for each rule, say what it buys a program and what the language would lose without it, and report every rule whose answer is little and every rule that exists only for another."

  It gives the counts, each with how it counted; the log's entry for the last review that counted, a full review's or a release review's, holds the counts before them.
- **K, the cold reader.** Reads the report, the five files of `report/`, and then [`soundness.md`](../soundness.md), the one document that argues from the report, and nothing else. It starts from `make unchecked` and `make edits`.

  "You know Erlang, Haskell or ML, Rust and Go, but not Ernest. Report two sections that disagree, prose that disagrees with Appendix A, a signature that disagrees with its prose, and a rule another makes unreachable. Report every place one who builds a conforming toolchain must guess, and every case the rules leave silent. Report every example that would not compile under the rules as written, every name used before it is defined, and every reference that points at the wrong section. Then read the argument against the rules it cites, and report every step that does not follow from them, each with the program that shows it where there is one."
- **G, the register.** Reads the report, the five files of `report/`, and CLAUDE.md's *Writing*. "Read every section of the report over 600 words for sentences that argue rather than state, for every sentence that states more than one rule, and for restating, against CLAUDE.md's *Writing*." It lists the sections it read, each with its count of words. It starts from `make edits`, with `make coverage`'s words.
- **U, the guide.** Reads `guide/` whole, the language guide, *Why Ernest*, the questions and the deployment guide, with the report and `src/stdlib/`, and runs `bin/ern`. "Read each guide against the report and the code it describes. Report every statement that is false or stale, every fact restated outside its owner or owned by no document (CLAUDE.md's *Where a fact lives*), and every job it teaches two ways." It starts from `make citations`, `make terms` and `make unchecked`.
- **N, the newcomer.** Reads `README.md`, then `guide/language.md` alone, then `guide/why.md` and `guide/faq.md`, and uses `bin/ern`. It starts from `make lengths` and `make terms`.

  "You know another language and not Ernest. Read the README, then the guide alone, doing its exercises as it says, then the argument and the questions, then write a program with only what it taught you. Report what on the README put you off or told you too little to go on. Report every place you were lost, every message you did not understand, and everything you wanted and could not find. Report every word of Ernest's or piece of code relied on before the text said what it is, and every count given without what it counts. Report every claim that opens on what another system lacks before saying what Ernest does."

  "Apart, report every place the language itself, not the guide, made your program harder to write than you expected. Apart again, report every name of the prelude and of the standard library you met whose word you could not have predicted from the thing it names, with the word you expected."

  The program is one no earlier newcomer wrote; the log's entries for each full review and each release review name them. The newcomer hands in the program's source and whether it ran.
- **L, the Erlang programmer.** Reads `README.md`, `guide/why.md`, the tour and `guide/faq.md`, in that order, then the guide's chapters that changed since the last review. At the readers' first run it reads the language guide and the deployment guide whole in place of those chapters. It uses `bin/ern`. It starts from `make lengths` and `make unchecked`.

  "You have written Erlang/OTP for years: gen_server, supervisors, hot code loading, distribution with cookies, epmd, global and pg. You have seen typed Erlangs fail and you are in a hurry. Read each document as that person. Report where you would close the page and why, and the first question you asked that the document does not answer. Report every place it shows you something Erlang cannot do, and every place it only restates what you have. Report every sentence you suspect of a trick, a demo arranged to work, and, in the guide, every sentence you tripped on or did not believe. End with what convinced you, if anything, and whether you would try Ernest."

  It argues the documents' claims nowhere and proposes no change to the language.
- **M, the Gleam programmer.** Reads what L reads, in L's order, starts where L starts, and uses `bin/ern`.

  "You write Gleam: typed processes through `Subject`, no type classes, no distribution and no reload, and you chose that. Read each document as that person, and report chapter by chapter. Say what it shows you that Gleam lacks and where it only asserts it. Say whether the mailbox in the function's type buys anything over a `Subject` that you can see on the page, and whether a requirement is convincing as not a type class. Say where it is too long for what it shows, and, in the guide, report every sentence you tripped on or did not believe. Check each line of Gleam the documents show against Gleam's own documentation as it stands, and report one that is not Gleam's. End with what convinced you, if anything, and whether you would try Ernest."

  The same two closing rules as L's.
- **R, the editor.** Reads the guide and the tour in three parts, `guide/language.md`; `guide/why.md`, `guide/faq.md` and `guide/deployment.md`; and `tour/README.md`, with CLAUDE.md's *Writing* and [`writing.md`](../writing.md). It starts from `make lengths` and `make edits`.

  "Read the part from start to end as its editor, and report no defect. For each chapter, say whether its order is the one a reader needs or the one its parts were written in. Say which part is long or short for what it carries, where two parts say one thing, and where the voice changes. Mark every paragraph you would skim, with what you were looking for. Hand in an outline of each chapter you would recut: its parts in the order you would give them, and what moves, joins or goes, with no sentence's content changed."

  An outline that moves a numbered section of the guide says so, since the guide's numbers are cited. Each recut is `decide`, a chapter at a time.
- **F, the first reader.** Reads `README.md`, `guide/README.md`, `guide/why.md`, `guide/faq.md`, the tour, `guide/language.md`, `guide/deployment.md`, the front page's text in `site/templates/home.html` and `site/example.md`, `site/packages.md` and `site/unrunnable.md`, with [`writing.md`](../writing.md).

  "You have written Erlang for years and meet Ernest for the first time. Read each page as that person, and mark every sentence you had to read twice, with what stopped you. It may be a phrase that points back, a chain of possessives, a verb hidden in a noun, or words out of their usual order. It may be more than one idea in a sentence, or filler and words that only sound good. Give each the rule of `writing.md` it breaks and the sentence rewritten. Report no error of fact and no recut."
- **D, the documents.** Reads every tracked Markdown file but the report's five files, the guide, the log, the proposals under `docs/proposals/` and the fixtures under `test/`. Those it reads are `README.md`, `CLAUDE.md`, `CHANGES.md`, `CONTRIBUTING.md`, `SECURITY.md`, `ACKNOWLEDGMENTS.md`, `report/README.md`, `tour/README.md`, `examples/README.md`, `src/shell/README.md`, `editors/emacs/README.md`, `release/README.md`, `assets/README.md`, and the Markdown under `site/` and `docs/`. It reads `LICENSE` and `THIRD_PARTY_LICENSES` too.

  "Read each document against the report and the code it describes. Report every statement that is false or stale, and every fact restated outside its owner or owned by no document (CLAUDE.md's *Where a fact lives*). List every list that lives in two places, with the test that holds it equal, or none. Hold `THIRD_PARTY_LICENSES` to the tree: report a component it names that the tree no longer includes, and one the tree includes under another license that it does not name."
- **C, the toolchain's code.** Reads, in seven parts, the Erlang under `src/`, the Erlang and the scripts of `test/` and of `tools/`, the site's code, the Makefiles, `bin/ern` and `editors/emacs/`. In `test/` it reads the pseudo-terminal's harness `test/fixtures/pty/pty.ern` too. The site's code is its client, its stylesheet and its templates under `site/`, but the files `THIRD_PARTY_LICENSES` lists.

  The parts are:
  - the front end, the lexer, the parser and the formatter, with the Emacs mode, whose indentation follows the formatter's;
  - the checker;
  - the emitter;
  - the runtime with its helper in C;
  - the shell's Erlang, `ern_shell` with its tests and the terminal's tests;
  - the command line with the builder, `src/nodes/` and `src/shared/`;
  - `test/`, `tools/`, `site/`, the Makefiles and `bin/ern`.

  The session checks the cut against `make sizes` before the readers start. Each part's reader starts from its part's lines of `make cover`, `make sizes`, `make clones` and `make restated`.

  "Read the part whole, the sources and their tests, against `docs/code_style.md`, `docs/code_glossary.md` and the report sections its comments cite. Report defects, comments that no longer hold, code that could be shorter and clearer, and every name that does not say what its value or its work is, or that names one thing two ways."
- **E, the Ernest code.** Reads `src/stdlib/`, `src/shell/`, `src/libs/`, `examples/`, the programs of `tour/` and `tools/` in three parts, `src/stdlib/`, `src/shell/` and the rest, with the page `ern doc` writes of each module. Each part's reader starts from its part's lines of `make sizes`, `make clones` and `make restated`.

  "Read the part whole against the report sections it implements, Appendix E.0, the principles, `guide/style.md` and `docs/code_style.md`, and read each module's page as a programmer would. Report defects, code that could be shorter and clearer, and every name that does not say what its value or its work is. Report what a reader who knows the rest of Ernest would not predict, and what a page leaves a programmer unable to use. Report every `foreign fn` whose work Ernest could do given the layers beneath it (Appendix E.0 rule 1)."

  "Apart, report every place the language made the code harder than it should be. It may be a workaround that should not be needed, a second way, something invisible, or a function the standard library lacks. It may be a private function whose type names no type of its program's own, or a form the code repeats at site after site. Give each of these two kinds with its count over the sources."
- **T, the tools.** Has read the guide, and uses `bin/ern`'s jobs, options and messages and the shell's commands, with `ern(1)` and the report's §0. "Report every job done two ways (principle 2), everything the toolchain does that its user does not see (3), and every behavior a user who knows the rest would not predict (1)." A finding gives the command, what it did and what was expected.
- **X, the diagnostics.** Reads `docs/diagnostics.md` and the report, and not the toolchain's code. "For each program of the catalog, read the message it gives against §11.5, and say whether, having made that mistake, you would know the fix." It says how many entries it judged clear.
- **S, security.** Reads the runtime, its helper, `ern config`, the shell, the standard library, the libraries under `src/libs/` and the site's script, `site/root/assets/js/site.js`, against the report's §8.4, §11.2, §11.3, E.17, E.18 and E.23. "Read the foreign boundary's checks, the configuration directory and its key, a path from the network, and a socket's input. Read a program's arguments and environment, the host programs `Os` starts and what they write back, and the shell's history file. Report each place where untrusted input reaches something it should not, with an input that shows it." Real exposures stand apart from hardening.
- **W, the costs.** Runs `bin/ern`'s jobs and the functions of `src/stdlib/` and `src/libs/`, each alone, and reads the code they run, as [`memory_checks.md`](../memory_checks.md)'s *A job's peak against its input* measures.

  "Take each job and function that takes an input whose size a user, a far end or another program chooses. Measure its peak memory and its time at 10 MB and at 100 MB, against the node at rest. Measure the compiler's jobs at a module of thousands of lines and a tree of hundreds of modules. Report each that holds more than its input, its answer and the copies the host's collector makes of the answer, and each whose time grows faster than its input. Give with each the input that shows it, the place in the code, and what the host alone does with the same work."

  A cost is judged against the host's best way of doing the same work, since Ernest never tries to cost less than the host. A cause that is the host's is shown with OTP alone and stands apart, and no fix of Ernest's own is proposed for it.
- **H, the shell's guide.** Knows Ernest and not the shell's code. Reads `src/shell/README.md` alone, then `src/shell/`. "Find in the shell's code what the README says is there. Report every place you were lost or it led you wrong."
- **B, the broken program.** Has read the guide, and uses `bin/ern`. "Write a small program against each area: a process and a call, a file, a socket, a test, a peer. Break each on purpose: a fault deep in a chain of calls, a fault in a lambda, a division by zero, a deadlock, a foreign raise, a fault carried from a peer. Run each under `ern run`, under `ern test` and in the shell, and judge the output by one question: could a developer who did not write the program pinpoint the fault from it alone?" A finding gives the program, the output and what could not be found.

## The models

[`agents.md`](../agents.md) gives the models. C, E, S, W, H, T and B, the readers of the code and of what the toolchain does, run on the coding model at the stronger effort, each part alike. Every other reader runs on the stronger model.

Who works a finding is *The findings*'s. An agent that makes a fix runs at the efforts `agents.md` gives a build.

## The findings

- The lists become one document, the findings file, `findings.md` in `docs/`, beside the plan while they are open: a line per finding, by area, each naming its reader's letter and number.
- A line carries its decision, which is one of these:
  - `fix`;
  - `decide`;
  - `felt`, an entry of [`language_feedback.md`](../language_feedback.md) with its number;
  - `known`, a line of [`known_issues.md`](../known_issues.md), the one it meets or a new one, for a corner that must be built on purpose to be met;
  - a milestone's number, the finding planned there;
  - `dropped`, with the reason.

  Once the line's change is made, the line carries `done` too, with the date.
- Each reader's whole list is kept below the lines, since a line is too short to fix from.
- The lines are sorted before anything is built, and the sorting is read first. A line nobody would argue about once the finding is read is `fix`. It is made at once, and the line says what was done. The session writes a sentence, a soundness paragraph or prose. Agents write code or a test, each from a brief that names the lines in its files and the shape of each fix (CLAUDE.md, *The work*; [`agents.md`](../agents.md), *The brief*).

  Every other line is `decide`: a rule, a sentence of §0 or E.0, what an error text means, a fix that could go two ways, a departure from a proposal. Each is discussed with the user one at a time, the argument before the verdict, with a recommendation that weighs the candidate rule against §0's five principles and names the one that decided (CLAUDE.md, *Authority*).

  A finding against a sentence of the report names the builder who would build another reading and the user who would meet the difference. One that names neither is `dropped`.

  A milestone's read (the log's *MVP 3.0 Read Without a Release*) sorts its lines the same way.
- The plan gives the list a milestone.
- The document goes when every line is done, dropped or carried to `language_feedback.md` or `known_issues.md`, or stands in the plan as an item of its own.
- The log gains an entry for the review: its date and commit, the principles reader's counts, the newcomer's program, and how many findings took each decision.

## Its cost

Twenty-eight agents, counting the parts of C, E and R, for most of a day; the run of 2026-11-23, with the principles review inside it, took 36. At most 20 agents run at once, so the later readers wait for a slot. Then the milestone the plan gives the findings.
