# A package installed once

What each file here is, and which is current. The plan's MVP 4.5, item 197.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | the proposal: the installation holds a package of its own, a job with no manifest takes it as its root package, a manifest may say that its packages are the installation's, and `ern install` and `ern uninstall` alone write it | current; decided with the user on 2026-12-02, not built, and its build not planned: it waits to be read |

Nothing flows from it into the report until the user says it is ready.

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
- **§11.9, `ern unpack`.** Under the field it unpacks nothing, holds no lock and makes no `lib`, and `--verbose` says where each package stands. The sentences on `lib/.unpack` gain the two jobs, which hold the same name in the installation's `lib` for the whole of their work.
- **§4.2 and §8.7.** Nothing changes: both speak of a named package and of a node's whole load path.
- **Appendix F.** *root package* gains the installation's, *named package* its second place, *manifest* the field, and the installation's package is a term of its own.
- **`docs/design/install.md` and `tools/install.sh`.** The layout gains `build/package`. The stage of a checkout does not take the checkout's own `build/package`. `make install` names the packages it removes by each directory's name and its `VERSION`, since it runs no `ern` and reads no JSON.
- **`docs/development.md`.** A checkout's `build/package` goes at `make clean`, and a toolchain built again refuses each package at load.
- **The guide, the FAQ and the site.** The guide's 9.6 and its list of jobs, the FAQ's three answers on packages, and `site/projects.md`'s sentence that no project is installed with Ernest. The release's README and the first hour name no package today, and gain the step item 179 decides.
- **ernest-template**, asked on its tracker once this is built. Its `make install` in a library says today that there is nothing to install, and becomes `ern install` of the staged tree. Its `make test` builds a dependent whose `lib` links to the checkout's `lib`, which a package under the field does not have. Its `make install` of an application copies the packages from `lib` into the installed tree, and under the field copies none: the launcher's `--package-dir` then names a package whose packages are the installation's.
- **The plan's item 179**, read again against the proposal before it is built.

## The four points of the reading

1. **A job started in a project and given a path outside it.** Decided with the user on 2026-12-02, and in the proposal: it takes the installation's package, as a job started anywhere else does, so that a program runs the same from every directory.
2. **A job started below a package's directory**, `cd src && ern build foo.ern`. No job looks upward for a manifest (the log's entry of 2026-11-14), so it takes the installation's package. Before `foo` is installed it builds, and sees every installed package. After, it is refused at `foo`'s own namespace, and the refusal's advice, to give the module another name, is wrong there. Decided with the user on 2026-12-02, and in the proposal: no job looks upward, the proposal states what follows, and the refusal names both ways out where the manifest is the installation's.
3. **`ern build` given a path under the installation's `lib`.** The refusal ends `which ern build builds`, where `ern install` builds it. Mended in the proposal, the fourth text.
4. **A cycle through the package itself**, under the field: `foo` names `bar`, and the installed `bar` names `foo`. The checkout is told that no entry names `foo`, and an entry for `foo` then refuses `foo`'s own modules. The install refuses the cycle by its own rule. Decided with the user on 2026-12-02: left as it is, with no rule, no text and no line in the known issues. A project with a `lib` of its own is told the same today, each refusal says a true thing, and a rule would need the root package's name, which its manifest does not hold.

## Not read, and not run

- The guide's 9.6 and the FAQ were found by their lines and not read whole.
- Of the field, one probe stands: a job reads another tree's built package as it stands. The least version, a package not named being unseen, and `ern unpack` unpacking nothing are argued and cannot run before the code.
