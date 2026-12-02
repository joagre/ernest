# A package installed once

What each file here is, and which is current. The plan's MVP 4.5, item 197.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | the proposal: the installation holds a package of its own, a job with no manifest takes it as its root package, a manifest may say that its packages are the installation's, and `ern install` and `ern uninstall` alone write it | current and ready, the user's word of 2026-12-02: decided, read against its owners and read cold. In the report since 2026-12-02, which now holds where they differ; no code built, and the plan's item holds the steps |

The report's sentences are written from it (the log's *A Package Installed Once in the Report*), and the code is built from the report, as the plan's item says.

## Where its history is

The proposal stands alone and names no form that was left. The log's entries of 2026-12-02 hold them, from *A Package Installed Once* to *The Proposal Stands Alone*: a first form, a package installed by a mechanism of its own, was decided point by point and then found too complicated, and its proposal stands at `c40a6f55`. Two entries of that day came after: *A Package Built Over the Installation*, for a manifest whose packages are the installation's, and *One Install at a Time*. The notes that came before the proposal stood here as `notes.md` until that day, and what they held is in the proposal.

## Set aside, and not in the proposal

Forms weighed for a manifest whose packages are the installation's, and for two installs at once, that only the design's own reader asks about. The proposal holds the others.

- **No `lib` as the sign** that a manifest's packages are the installation's. A project that names exact versions, cloned and not yet unpacked, would build over the installation without a word.
- **The installation's packages as what every manifest means**, a `lib` of its own being the one marked. A project that names exact versions and lost its mark would build over the installation, where a forgotten field is now a refusal.
- **Another spelling of the field.** `"installed": true` reads as if the package itself were installed. A second list in place of `packages` would give a named package's manifest two spellings of one thing. `lib` is the report's word for where a named package stands, and the value says whose.
- **The directory's manifest left unread**, the job run as where there is none. A package's own modules stand at its namespace, which is an installed package's once it is installed, and would be refused.
- **An exact version where the packages are the installation's.** Each new version of a package would be an edit to the manifest of every package that uses it, and a build over an installation is the same on no two machines.
- **A link from `lib` to the installation's copy.** It holds only while every linked package is current, by the proposal's probe 8, and where the user may write that tree, §11.9 has the project's build compile there.
- **`ern install` as the build while a package is written.** It runs under `sudo` at each compile, reports an error at the copy's path, and runs no test before the package is installed.
- **Two installs at once left as a limit.** Each writes the manifest whole, so one would report success and lose its entry. The lock is the one an archive's unpacking holds already.

## Read against its owners

Read on 2026-12-02, the report's sections, `ern_cli:root_package/3`, `ern_package`, `docs/design/install.md` and ernest-template's Makefile. Each owner the proposal touches, and what it gains or loses when the report is written. The design did not move. Four points came of the reading, each decided with the user that day, and stand last. The log's *A Package Installed Once, Read Against Its Owners* argues them.

- **§11's opening.** The jobs' list gains `ern install` and `ern uninstall`, the first taking one path and the second one name. The sentence on what a job reads from the directory it is started in gains the installation's package, read where the job reads no manifest of a directory, and the installation's `lib`, read where a manifest says so. The sentence on whom a job trusts gains that the installation's package is trusted as the toolchain's own tree is. The sentence on two jobs that write one file at once stands: the lock keeps two installs apart.
- **§11.1.** Nothing changes in the defaults. They name the root package's `src` and `build`, and the installation's package has neither, so a file elsewhere takes the working directory as before. `--verbose` writes the manifest it read by its path, and each package's line gains its place where the packages are the installation's.
- **§11.2.** The load path's sentence stands, since it leaves a named package's place to §11.9. So do a bare node's and the shell's `--source-root`, whose default falls through to the working directory. A `--package-dir` that names a package whose manifest holds the field takes that package's packages from the installation, with no rule of its own.
- **§11.7 and §11.8.** `--verbose` gains the two jobs. No option is new, and a refused install exits with status 1 as any refusal does.
- **§11.9, the manifest.** An object of three fields, the third one optional, and a value of it that is not `"installation"` is a fault of form in a named package's manifest too.
- **§11.9, the root package.** A job that reads no manifest of a directory takes the installation's. `ern unpack` started where there is none stays refused. The test of a directory every user may write is held of the working directory as today and not of the installation's package. The order of a root package's refusals keeps its places: a package not installed, or installed too early, stands where one not under `lib` stands.
- **§11.9, the load path and the build.** A named package's build and `ebin` are placed under the installation's `lib` where the manifest says so. The rule that holds a named package's need to the root package's entry keeps its half on the name and drops its half on the version there. `ern build` builds no named package there, as `ern doc` builds none anywhere.
- **§11.9, the namespaces.** The sentence that an `.erc` at a named package's namespace under any other root is passed over becomes a refusal, for every root package. `:reload` passing over a source there stands, since the build fails that file alone.
- **§11.9, `ern unpack`.** Under the field it unpacks nothing, holds no lock and makes no `lib`, and `--verbose` says where each package stands. The sentences on `lib/.unpack` gain the two jobs, which hold the same name in the installation's `lib` for the whole of their work.
- **§4.2 and §8.7.** Nothing changes: both speak of a named package and of a node's whole load path. The cold reading asks that §8.7's and Appendix F's sentence that a bare node holds no definition of a program's be read beside the proposal's, that a bare node holds the installed packages: it is as true as today, and every bare node outside a project now holds packages.
- **Appendix F.** *root package* gains the installation's, *named package* its second place, *manifest* the field, and the installation's package is a term of its own.
- **`docs/design/install.md` and `tools/install.sh`.** The layout gains `build/package`, which an installation alone holds: `ern install` tells one from a checkout by the tree's `installed`, which `make install` alone writes. `make install` over an installation removes the tree but for `build/package`, and there each package's `build`. It names each package kept by its directory's name and its `VERSION`, since it runs no `ern` and reads no JSON. `make uninstall` removes them with the tree.
- **`docs/development.md`.** A checkout holds no package, so no test reads one, and the tests of the two jobs run against a staged installation, as the installation's tests do.
- **The guide.** 9.1's list of jobs gains `ern install` and `ern uninstall`. 9.6 opens with a package installed once and used from any directory, then a package built over the installation, with the field, then the project that names exact versions, decided with the user when the report was written. Its sentence that a program that uses a package names it in its own manifest then holds of a project alone.
- **The FAQ.** The answer on a package manager says that three things hold of every program and that its files show each, the first being that the program's manifest names every package it loads. Outside a project the manifest is the installation's, so the answer says which manifest a program is held to, and its last sentence, that no package is loaded unnamed, stands. Its sentences that nothing chooses a version and that no job runs a package's code while it unpacks or builds stand, an install among them. The answers on Gleam and on the host's libraries stand as they are.
- **The site.** `site/projects.md` says that a program takes a library by an entry in its `package.conf` and `ern unpack`, and gains `ern install`. Its sentence that no project is installed with Ernest stands. The release's README and the first hour name no package today, and gain the step item 179 decides.
- **ernest-template**, asked on its tracker once this is built. Its `make install` in a library says today that there is nothing to install, and becomes `ern install` of the staged tree, and its `make uninstall` there `ern uninstall`. Its `make test` builds a dependent whose `lib` links to the checkout's `lib`, which a package under the field does not have. Its `make install` of an application copies the packages from `lib` into the installed tree, and under the field copies none: the launcher's `--package-dir` then names a package whose packages are the installation's.
- **The known issues.** `ern build` started in the installation's package's own directory builds there as in any project, which must be done on purpose: a line when the item is built.
- **The plan's item 179**, read again against the proposal before it is built.

## The four points of the reading

1. **A job started in a project and given a path outside it.** Decided with the user on 2026-12-02, and in the proposal: it takes the installation's package, as a job started anywhere else does, so that a program runs the same from every directory.
2. **A job started below a package's directory**, `cd src && ern build foo.ern`. No job looks upward for a manifest (the log's entry of 2026-11-14), so it takes the installation's package. Before `foo` is installed it builds, and sees every installed package. After, it is refused at `foo`'s own namespace, and the refusal's advice, to give the module another name, is wrong there. Decided with the user on 2026-12-02, and in the proposal: no job looks upward, the proposal states what follows, and the refusal names both ways out where the manifest is the installation's.
3. **`ern build` given a path under the installation's `lib`.** The refusal ends `which ern build builds`, where `ern install` builds it. Mended in the proposal, the fourth text.
4. **A cycle through the package itself**, under the field: `foo` names `bar`, and the installed `bar` names `foo`. The checkout is told that no entry names `foo`, and an entry for `foo` then refuses `foo`'s own modules. The install refuses the cycle by its own rule. Decided with the user on 2026-12-02: left as it is, with no rule, no text and no line in the known issues. A project with a `lib` of its own is told the same today, each refusal says a true thing, and a rule would need the root package's name, which its manifest does not hold.

## Read cold

Read on 2026-12-02 by one reader with the proposal and the report's sections alone. The log's *A Package Installed Once, Read Cold* holds what was mended and what was left, and *A Compiled Module at a Named Package's Namespace Is Refused* and *A Checkout Holds No Package* the decisions that came of it. The proposal's first section, what a package's author types, was written that day too (*The Proposal Says What Its Author Types*).

## Not run

- Of the field, one probe stands: a job reads another tree's built package as it stands. The least version, a package not named being unseen, and `ern unpack` unpacking nothing are argued and cannot run before the code.
