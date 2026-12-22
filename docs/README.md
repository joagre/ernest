# The documents

The project's own documents: what each file and directory here is, the READMEs that stand beside the code, and the documents at the repository's root. What a user of Ernest reads is [`report/`](../report/) and [`guide/`](../guide/), each with a README of its own, and the tour, [`tour/`](../tour/).

- **[`development.md`](development.md)**: where things are, and how to build and test them.
- **[`plan.md`](plan.md)**: where the project stands and what comes next.
- **[`history.md`](history.md)**: what is done, a row for each milestone, release and review.
- **[`log/`](log/README.md)**: the dated rationale for the report and the plan, and what was rejected, a file a day. Not normative.
- **[`architecture.md`](architecture.md)**: how the toolchain is built, from the lexer to the runtime, and what each test runs.
- **[`design/`](design/)**: the design notes of built components, each changing when its component does: [`shell.md`](design/shell.md), how the shell is built; [`install.md`](design/install.md), how a checkout and the release archive are installed; [`emacs_mode.md`](design/emacs_mode.md), what the Emacs major mode does and the tests that judge it; [`runtime.md`](design/runtime.md), what the runtime keeps and where, the look, a launch, a call, a kill, the boundary and the frames, as they stand; [`nodes.md`](design/nodes.md), how a node connects, loses and keeps its peers' frames; [`code.md`](design/code.md), how code is known by its hash, crosses and is held; [`site.md`](design/site.md), what the website's pages are, how they are generated, what the live shell's page side does and how ernest-lang.org is deployed.
- **[`memory_checks.md`](memory_checks.md)**: how the project checks that nothing grows with the work done.
- **[`soundness.md`](soundness.md)**: the argument that a well-typed program does not go wrong, kept with the rules it covers.
- **[`otp_bugs.md`](otp_bugs.md)**: the defects found in OTP, each written as a report for OTP's tracker.
- **[`reviews/release.md`](reviews/release.md)**: what a release runs to be ready.
- **[`reviews/full.md`](reviews/full.md)**: every reader over the whole of its area, run seldom.
- **[`reviews/principles.md`](reviews/principles.md)**: the report and the guide read against §0, and §0 against what it decided.
- **[`code_style.md`](code_style.md)**: the repository's own style for its Erlang, its C and its own Ernest, and how a shim is written; an Ernest program's rules are [`guide/style.md`](../guide/style.md)'s.
- **[`writing.md`](writing.md)**: how a document is written for its reader, from its kind down to its sentences.
- **[`code_glossary.md`](code_glossary.md)**: the names that recur across the toolchain's modules, one for each concept, read when a concept is named.
- **[`module_doc_template.md`](module_doc_template.md)**: a documented module, as `ern doc` renders it.
- **[`diagnostics.md`](diagnostics.md)**: the catalog of the errors the lexer, the parser, the checker and the build give, each with a program that gives it and what `ern build` prints for it, which `make diagnostics` writes and a test holds to the compiler.
- **[`language_feedback.md`](language_feedback.md)**: what writing Ernest has felt against the principles, until the plan decides it.
- **[`known_issues.md`](known_issues.md)**: what is known to be wrong or missing and not planned, a line each under its family's heading, until it leaves by its kind, as the file says.
- **[`clean_room.md`](clean_room.md)**: how an application with a repository of its own is built against Ernest's release archive by a session of its own, and how its findings and the verdicts cross.
- **[`agents.md`](agents.md)**: how a session works with its agents: the brief, an agent's report, what is checked before and after, and the model each job gets.
- **[`proposals/`](proposals/)**: what is designed, a directory for each proposal, whose `README.md` says what its files are and which is current.
- **[`src/shell/README.md`](../src/shell/README.md)**: a guide to the shell's code.
- **[`editors/emacs/README.md`](../editors/emacs/README.md)**: how to install the Emacs mode, and what it leaves to the reader's configuration.
- **[`examples/README.md`](../examples/README.md)**: the example programs in two groups, work you know written in Ernest and what Ernest adds, with what each shows and how long it is, and how to run one.
- **[`release/README.md`](../release/README.md)**: what a reader of the release archive, or of an installation, needs first.
- **[`assets/README.md`](../assets/README.md)**: the logos, and where each is used.
- **[`site/README.md`](../site/README.md)** and **[`site/templates/README.md`](../site/templates/README.md)**: the website's own files, and the tokens each template binds.
- **[`site/deploy/README.md`](../site/deploy/README.md)**: ernest-lang.org's deployment, the operator's steps from a bare machine to the smoke test, beside the files they install.
- **[`README.md`](../README.md)**, **[`CLAUDE.md`](../CLAUDE.md)** and **[`ACKNOWLEDGMENTS.md`](../ACKNOWLEDGMENTS.md)**: what Ernest is and where to begin, the working rules, and the people Ernest stands on.
- **[`CHANGES.md`](../CHANGES.md)**, **[`CONTRIBUTING.md`](../CONTRIBUTING.md)** and **[`SECURITY.md`](../SECURITY.md)**: each release's note, that no contribution is taken before 1.0, and how to report a security hole.
