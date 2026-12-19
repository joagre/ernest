# The report

The definition of Ernest, in five files, and the only normative document: where another document and the report differ, the report holds. It is for whoever builds or checks a toolchain, writes a library against the language's exact rules, or wants to know what a sentence of the guide rests on. It states each rule once, in the register of a language report, with no rationale; the reasons are the log's, [`docs/log/`](../docs/log/README.md), dated.

| File | What it holds |
|---|---|
| [`language.md`](language.md) | §0, the five principles that decide what goes in; §1 to §9, the language, from its lexical elements through types, declarations, expressions, processes, errors and programs to the prelude; Appendix A, the grammar; Appendix B, examples; Appendix F, the glossary of the report's terms |
| [`runtime.md`](runtime.md) | §10, what every runtime must give; §12, the runtime, how this one gives it: its system processes, the host binding, the causes it raises, termination, the carrier, the frames, the exchange, the utilization measure and the processes that pay; Appendix C, the configuration file; Appendix H, the canonical form by which code is known across nodes |
| [`toolchain.md`](toolchain.md) | §11, the toolchain: `ern`'s jobs, what a node holds, the configuration directory, documentation, diagnostics, the formatter, options, exit status and packages; Appendix I, the error codes |
| [`shell.md`](shell.md) | §11.2's parts on the shell: the shell at its prompt, its inputs, commands, printing and color, its scope and faults, loading and reloading, its editing, completion, documentation, rendering and signatures, its startup and history, and the attached shell |
| [`library.md`](library.md) | Appendix D, a foreign library; Appendix E, the standard library, module by module, with E.0's rules of admission and shape; Appendix G, the libraries beside it |

How to read it. §0 first, since it decides every question the rest leaves open; then the section a question names, since the report is written to be read by section and cited by number, `§6.5`, `E.27`, and its numbers never change. Appendix A, the grammar, wins over the prose where the two conflict, and §0's principles are the tiebreaker where the grammar is silent. Each file's third line names the release of Ernest it describes. The five together are a long day read through, which no reader needs to do: the guide, [`guide/`](../guide/), teaches the language in order and names the section for each rule.

What holds it to the code: every section has a test that cites it, and `make sections` names one that has none. Where the toolchain is known to depart from the report, [`docs/known_issues.md`](../docs/known_issues.md) lists the departure, a line each.
