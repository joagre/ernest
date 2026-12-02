# A package installed once

Status: rewritten 2026-12-02. The direction is decided with the user that day: one mechanism, the manifest, with one held by the installation (the log's *Two Mechanisms, Doubted* and *The Installation Holds a Manifest*). Decided since: `ern install`, now, over a directory and an archive (*`ern install`, a Hand Over the Manifest*), and a program's own module at an installed package's namespace refused (*A Package's Namespace Is the Package's, Installed Too*), and a failed install puts back what stood there (*An Install That Fails Changes Nothing*). **The rest is not decided**, and *What is to decide* lists it. The first form, an installed package with a mechanism of its own, stands at `c40a6f55` and in the log's eight entries of that day. The plan's MVP 4.5, item 197.

## The need

The first user's case. A package's author runs `make install` in the package, once. After that the package is used with no manifest, no `lib` and no flag: in `ern shell`, and in a file of one module in any directory.

Today a package reaches a program only by a manifest in the program's directory with the package under its `lib`, or by `--load-path` and `--libs-dir` at each command (report §11.2, §11.9).

## The proposal

**The installation holds a package of its own**, in the toolchain's tree at `build/package`: a `package.conf` and a `lib`, as a project has. `/usr/local/lib/ernest/build/package/lib/epx` is `epx`.

**A job started where there is no manifest takes it as its root package**, where the job is given no `--package-dir`. Everything §11.9 says of a root package's named packages then holds: the load path, the namespaces, a node's start, `--verbose`'s lines. A job started in a project reads the project's manifest and no other, as today.

Such a job builds none of the installation's packages. It reads their builds as they stand, as `ern doc` reads a project's (§11.9). They are built when they are installed.

**`ern install dir` enters a package into the installation's**, and the package's own `make install` calls it. It is a hand over what §11.9 has, and no mechanism of its own. `dir` is a package as §11.9 has one, with `ebin` and `priv` at its top; how a checkout becomes that is its Makefile's, as ernest-template's `make release` stages one.

1. It takes the package's name from the one namespace at the top of its `src`, and its version from its `VERSION`.
2. It copies `package.conf`, `VERSION`, `src`, `ebin` and `priv` to the installation's `lib` at that name, where `ern unpack` would put them, and holds the `ebin` to `ern unpack`'s tests.
3. It writes the entry, the name and the version, into the installation's `package.conf`, in place of an entry of that name.
4. It builds the installation's named packages as `ern build` builds a project's (§11.9), each after those its manifest names. So the build's rules are held, and a package that uses the one replaced is compiled again.
5. Where a package then does not compile, or a rule is broken, it says so as `ern build` does, puts back what stood there, and builds again. Nothing is installed.

**`ern install name-version.tar.gz` enters a package from its archive.** It copies the archive to the installation's `lib`, writes the entry with the archive's SHA-256, and unpacks it as `ern unpack` does, then steps 4 and 5. So `ern` alone opens an archive, by one set of rules, and the text says what was installed.

It says nothing but its refusals. Under `--verbose` it writes what `ern build` writes, and `installed epx 0.3.0 as /usr/local/lib/ernest/build/package/lib/epx`.

## What the first user does

```
cd ~/src/epx && make install        # which runs: ern install .
cd ~/anywhere && ern shell          # Epx is there
```

And the first hour under item 179:

```
ern install http-0.1.0.tar.gz
ern build web_server.ern
ern run web_server.erc
```

## What was run

On the main machine, medians of fifteen runs, interleaved.

- A directory that holds only a `package.conf` and a `lib` served a program from another directory through `--package-dir`, under `ern run` and `ern shell`. So the default is `--package-dir`'s, given where the command gives none. `ern build` takes no such option today.
- A one-file build under a manifest that names a package of forty modules, all current: 490 ms against 290 ms with no manifest. That is the test that a named package is current, which is why a job outside a project builds none.
- A run under that manifest: 235 ms against 238 ms. A run pays nothing for it.
- A node's start with forty more modules on its load path: 578 ms against 538 ms, about 1 ms a module.

## What stands of the first form

- The package stands in the toolchain's tree, tied to the `ern` that built it by its place. A directory under `HOME` is set aside.
- A new `ern` keeps none: `make install` removes the old tree, the packages with it, and names each. The author runs `make install` in the package again.
- A project with a manifest uses none of the installation's packages. That is no longer a rule of its own: a job has one root package.
- A node reads the modules of the installation's packages at its start, and a bare node holds them.
- The argument of *A Libs Flag Instead of the Environment* is met by the `ern` the command names. `--verbose` names the manifest read, `manifest /usr/local/lib/ernest/build/package/package.conf`.
- `web_server.ern` and `fetch.ern` stay one file each and go to the package's repository.

## What goes

- An installed package as a thing of its own, found and hidden as a library of Appendix G is. It is a named package.
- `ern uninstall`. A package is removed as from a project: its entry and its directory, by hand.
- The refusal of an install that replaces what another package uses. The other is compiled again.
- `tar` before an install.

## What is to decide

Each has the form above as its recommendation.

1. Decided 2026-12-02: `ern install`, now, over a directory and an archive.
2. Decided 2026-12-02: a program's own module at an installed package's namespace is refused, as a project's is at a named package's (§11.9), where the first form let it hide the package. Two texts are mended with it, for a project too. The build's says what to write: `util.ern: Util is the package util's, which /usr/local/lib/ernest/build/package/package.conf names; give util another name`. The run's names the file passed over, where it says `no module Big, which Main uses, on the load path` today with `big.erc` beside it. A directory that keeps its own module gives it another name, or holds a manifest of its own.
3. Decided 2026-12-02: a failed install puts back what stood there, the directory and the entry, and builds again, so an install that completes leaves the installation whole, whether it succeeded or was refused. Two limits are stated with it. While an install runs, a job started elsewhere may be refused for a moment, between the package standing there and its dependents being compiled. An install that is killed leaves what it had written, and the next `ern install` builds again.
4. **No job removes a package.**

## What the report gains

- §11: `ern install` in the jobs' list, and the installation's package in the sentence on what a job reads from the directory it is started in.
- §11.9: the installation's package, the default, that such a job builds none of its packages, and `ern install`.
- Appendix F: *root package* gains the installation's.

No sentence of §3 to §9 changes: §4.2 and §8.7 speak of a named package already.

## Not proposed

- `--package-dir` for `ern build`. The default makes it unneeded for this.
- A package entered by a link to its checkout, as a project's `lib/epx` may be one.
- A network, and a digest the user gives.
- A job that fetches what a package names, or chooses a version. A package that names another is refused until that one is installed, by the build's rule (§11.9).
