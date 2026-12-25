# The agents

How a session works with its agents: what a brief holds, where an agent's report goes, what is checked before agents start and after they end, and the model each job gets. What goes to an agent is [`CLAUDE.md`](../CLAUDE.md)'s *The work*, which has a session read this file before it starts its first agent, and that its report is a claim is its *Honest reports*.

## The brief

Code goes to an agent one build at a time, given its goal, the report's sections it builds and the check that proves it done. A build that changes code a family of [`known_issues.md`](known_issues.md) names is given that family's lines. It mends each line it can at a fraction of the build's cost, and says in its report which it mended and which it left. Where the user has said to go on (`CLAUDE.md`, *Who decides*), each item has an agent of its own, started once the item before it is closed and committed.

A diagnosis that needs experiments goes to one agent with the failing case and what is ruled out, never the session's guess, and that agent owns the loop to a passing test. A question about what the host or the code does is no diagnosis (`CLAUDE.md`, *The work*).

A cold reading is given only the sentences, and is asked whether each one decides its cases. It is also asked to mark every sentence it had to read twice, with the rule of [`writing.md`](writing.md) the sentence breaks.

Agents whose work is bound by the processor run one at a time, and each runs its programs one after another. Such work is a race's probe, a run under a sanitizer, a load test or a run whose time is measured. Side by side is for work that waits or reads, a test that fails by running out its deadline among it. The brief sorts the agent's runs into the two kinds and names the kind of each. A session reads the machine's load before it starts an agent bound by the processor. A load another session makes is said to the user, who says whether the agent waits.

An agent follows `CLAUDE.md`, and its brief tells it in one line to leave untracked files alone and says which style document it reads first, as `CLAUDE.md`'s *Read when the job starts* has it. A review's reader follows its brief instead, which stands in place of `CLAUDE.md` as [`reviews/full.md`](reviews/full.md)'s *How it runs* says.

## An agent's report

Its report comes back as the agent's answer: an agent cannot write a file of its report. The session keeps what it needs of it in a file under its scratchpad, which a compaction keeps whole. A step of many commands, a release's, keeps its checklist in such a file too.

An agent drafts its log paragraph in its report and never edits the log: the session places it, so that the log keeps one voice and two agents never edit one file at once.

## Before and after

`git status --short` is read before agents start and compared after they end, untracked files among it.

An agent that dies leaves its processes and its nodes running: they are looked for and killed by their process numbers, never by a pattern.

## The models

An agent is given its model and its effort when it is started.

The coding model runs at the stronger effort for a build in the checker, the emitter, the runtime or the nodes, and for a diagnosis. A review's reader of the code or of what the toolchain does has the stronger effort too. Any other build from a settled brief has the lesser effort. Where that build fails, it is run again once at the stronger effort from a brief naming the failure, and then returned to the session.

The stronger model reads the report, the guide or a document in a review, and report sentences cold. The smallest model runs a search or a digest of long output that asks no judgment. A test run or a probe needs no model: the session runs it.

The models' names and their efforts are the session's memory's, not this repository's.
