# A package installed once: notes

Begun 2026-12-02. Notes, not a proposal: what is known before the proposal is written. The plan's MVP 4.5, item 197.

## The need

A user installs a package once and then uses it with no ceremony: in `ern shell`, in a file in any directory, in a new project. Today a package reaches a program only by a manifest in the program's directory with the package under its `lib`, or by `--load-path` and `--libs-dir` at each command (report §11.2, §11.9). The host's habit is an application in `lib` that `erl` finds.

Item 179 makes the first hour meet it: `examples/web_server.ern`, one file today, becomes a directory with a manifest and `ern unpack` once `Http` is a package.

## The form taken

- One version of a package for each installation, as each library of Appendix G has one.
- It is put there by a build against what the installation already holds.
- A program that wants another version names it in its manifest, as today.
- Several versions at once are several installations.

## Set aside

- **The highest of several installed versions, by default.** The host's code path takes the highest version of an application without a word. §0 meets a host rule whose outcome is silent with a refusal, and `--libs-dir` refuses two versions of one name for that reason (the log's *A Libs Flag Instead of the Environment*). A "latest" could also hold only while a program is built, as below.
- **Packages per project alone, as today.** It leaves the need unmet.

## What the code shows

- A dependent needs only the `.erc` of a module it uses (§11.1). The `.erc` is a host `.beam` with the interface in a chunk of its own, `ErnI`, beside `Docs`.
- A module is refused at load where a module it uses has another interface than it was compiled against (§11.2; `same_interface/4` in `src/toolchain/cli/ern_cli.erl`). The interface's hash covers the exported types and each exported function's position, and no body (`hash/1` in `src/toolchain/checker/ern_interface.erl`). So a later version that only adds an export refuses every module compiled against the one before, and a fix inside bodies refuses none.
- A module compiled by another build of `ern` is refused at load, `compiled by another build of ern` (`same_build/2`). So an installed package is built again from its source at each new `ern`.
- A program loads the modules of its load path on demand. A node reads every one at its start, and is refused where one uses a module the load path lacks (§8.7).
- A manifest's entry may not name a namespace that a library of the toolchain's own provides (§11.9).
- A trial needs no change to `ern`: a script that adds each installed package's `build` by `--load-path`, and the directory that holds them by `--libs-dir`, shows how it feels.

## What the proposal decides

The plan's item 197 names them: where an installed package stands, what installs it, an install that replaces a package another depends on, a new `ern`, a named package and an installed one of the same name, a node's start, the argument of *A Libs Flag Instead of the Environment*, and the first hour under item 179.
