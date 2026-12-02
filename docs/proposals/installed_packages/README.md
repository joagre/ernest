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

## To read before it is ready

Each owner the proposal touches, and what the reading must settle there.

- §11's opening: the jobs' list, the sentence on what a job reads from the directory it is started in, and the sentence on whom a job trusts.
- §11.1: the source root's and the build root's defaults, which name the root package's `src` and `build`, and `--verbose`'s lines.
- §11.2: the load path, a bare node's, `--package-dir`, and the shell's `--source-root`.
- §11.7 and §11.8: the two jobs' options and exit statuses.
- §11.9, whole. Three cases it must settle: a job started in a project and given a path outside it, which reads no manifest today; `ern unpack` started where there is no manifest, which is refused today and should stay so; and the test of a directory every user may write, which the installation's is not held to.
- §11.9 again, for the manifest's field: the manifest's form, which is an object of two fields today, and the faults of a field's value; the order of a root package's refusals; each rule of **The build**, the one that holds a named package's need to the root package's entry among them, and a cycle that passes through the root package; the load path's sentence, which places a named package under `lib`; a `--package-dir` that names such a root package; and `ern unpack`, its `--verbose` line among it.
- §11.9's sentences on `lib/.unpack`, the lock `ern unpack` holds: the two jobs hold the same file in the installation's `lib` for the whole of their work, and what a link there or a file the job cannot write gives.
- §8.7 and §4.2, to confirm that no sentence changes.
- Appendix F, *root package* and *named package*.
- `docs/design/install.md` and `tools/install.sh`: the layout gains `build/package`, and `make install` names the packages it removes with the old tree.
- `docs/development.md`: a checkout's `build/package`.
- The guide's section on packages, `release/README.md` and the first hour.
- The plan's item 179, and ernest-template's `make install`, asked on its tracker once this is built. Whether a checkout made from the template may say that its packages are the installation's is asked there too.
