# A package installed once

Status: written 2026-12-02 from the report, the code and one measurement. **The form and the eight decisions are decided** with the user that day, each by the entry of the log its section names. **It is not ready, and its direction is open again**: the user found the whole too complicated that day, a second mechanism beside the manifest, and asked that the seam of *Beside `ern unpack`* be closed (the log's *Two Mechanisms, Doubted*). Decisions 2, 3, 4 and 8 change with the answer, and nothing here is built from until it is given. The plan's MVP 4.5, item 197.

## The need

A user installs a package once and then uses it with no manifest and no flag: in `ern shell`, and in a file in any directory. Today a package reaches a program only by a manifest with the package under its `lib`, or by `--load-path` and `--libs-dir` at each command (report §11.2, §11.9). Item 179 makes the first hour meet it, once `Http` is a package.

The form taken: one version of a package for each installation, put there by a build against what the installation holds. Another version is the manifest's, and several versions at once are several installations.

## The proposal in short

An *installed package* stands in the toolchain's tree, under `build/packages` at its name, beside the libraries of Appendix G under `build/libs`: `/usr/local/lib/ernest/build/packages/http`. It holds the package's `package.conf` and `VERSION`, its `build`, compiled there, and its `ebin` and `priv`. It holds no source, as the installation holds none.

`ern install dir` puts the package in `dir` there. `ern uninstall name` removes it.

A job that reads no manifest finds an installed package as it finds a library of the toolchain's own: by the namespace at its use, with no word of the command. A job that reads a manifest finds none.

## The eight decisions

### 1. Where it stands

Decided 2026-12-02 (the log's *An Installed Package Stands in the Tree*). **In the toolchain's tree**, `build/packages/<name>`, in an installation and in a checkout alike.

- It is tied to the `ern` that built it by its place. Nothing has to record which `ern` a package belongs to.
- It follows the host, whose applications stand in the `lib` of its own installation (principle 1).
- An installation moved whole still runs, its packages with it (`docs/design/install.md`).
- Several versions are several installations, with no further rule.

Set aside: a directory of the user's, under `HOME`. `HOME` would then decide what a command runs, which is the case `ERL_LIBS` was cleared for (decision 7). It would also need a rule for two installations that share one home.

The cost: an installation under `/usr/local` is root's, so `ern install` is run with `sudo` there. Where `sudo`'s `PATH` holds no `erl`, as with an OTP from kerl, the launcher refuses, and the user gives `sudo` the `PATH` or installs Ernest under a prefix of their own, `make install PREFIX=$HOME/.local`, which the release's README already names. An installation that a system's package manager owns would take no package from its users. There is none yet.

### 2. What installs it

Decided 2026-12-02, with `ern uninstall name` below (the log's *`ern install` and `ern uninstall`*). **A job, `ern install dir`**, which takes a package's directory. The package's own `make install` may call it.

The build must be against what the installation holds, and a build started in the package's own directory reads its manifest and builds against its `lib` (§11.9). So a Makefile cannot do it with the jobs there are, and `ern` would have to say where its tree is. A job needs neither.

It takes a directory, and no archive: a package with a C library is built by its own `make` before it is installed (the log's *A Package and Its Manifest*), and a user's own package is a directory. A released package is `tar xzf http-0.1.0.tar.gz` and `ern install http-0.1.0`. One form (principle 2).

What the job does:

- It reads `dir/package.conf`, `dir/VERSION`, `dir/src`, `dir/ebin` and `dir/priv`, and nothing else: not `dir/lib`, and not `dir/build`.
- The package's name is the one namespace at the top of its `src`: `src/http.ern` and `src/http/` give `http`. A manifest holds no name (§11.9), and a clone's directory may be named anything, `ernest-http`. A `src` that holds two namespaces, or no module, is refused.
- It holds the package to §11.9's rules for a named package: its `ernest` against the running `ern`, its `VERSION`, its namespace against §4.2's and Appendix G's, and its `ebin` against the host's modules, the toolchain's and the other installed packages'.
- For each entry of its manifest, the installation holds that package at the entry's version or a later one: `ern install: package.conf: needs leaf from 1.3.0, and leaf 1.2.0 is installed`, and `and leaf is not installed`. Nothing is installed for it; the user installs `leaf` first.
- It compiles `src` into a directory beside the package's place, against the standard library, the installed packages its manifest names and the toolchain's libraries, as §11.9 builds a named package. A module that does not compile is reported as §11.1 says, and nothing is installed.
- It copies `ebin` and `priv`, refusing under them what `ern unpack` refuses in an archive, a link, a named pipe or a device, and renames the directory to the package's name, under a lock, as `ern unpack` does. A package of that name already there is replaced, whatever its version (decision 3).
- It says nothing but its refusals. Under `--verbose` it says `installed http 0.1.0 as /usr/local/lib/ernest/build/packages/http`.
- A tree it may not write is refused before anything is compiled: `ern install: /usr/local/lib/ernest/build/packages: permission denied`.

**`ern uninstall name`** removes an installed package. It refuses one that another installed package's manifest names: `ern uninstall: mid 0.4.0 uses leaf; uninstall mid first`.

Set aside: no job to remove, the refusal naming the directory to remove by hand, as `ern unpack` does. There the directory may be a clone someone edits; here nothing is the user's work, and a removal by hand in the wrong order leaves a package that every node's start then refuses (decision 6).

No job lists the installed packages. `--verbose` names each one a job put on its load path, `installed package http 0.1.0`, as it names a named package.

### 3. An install that replaces what another installed package uses

Decided 2026-12-02 (the log's *An Install Refuses What Would Leave a Dependent Stale*). **Refused, naming it**: `ern install: mid 0.4.0 uses leaf 1.2.0; uninstall mid, and install it again after leaf`.

It is refused whenever an installed package's manifest names the one replaced, and not only where an interface changed. A module compiled against another interface is refused at load (§11.2), and that test covers no body. But a dependent's forms name each definition by its hash, so §11.1 compiles a dependent again when a body it references changed, and an installed package has no source to compile from.

So the rule every install keeps: each installed package was compiled against the installed packages as they stand. No run meets an installed package that is stale.

Set aside: the installation keeps each package's `src` and builds the dependents again. It is the kinder form, and it needs an install that replaces several directories at once, and a rule for a dependent that no longer compiles. A package that uses another package is rare among the first users' installs, since a program with a manifest sees none of them (decision 5). It can be added when it is met, with no change to what a program sees.

### 4. A new `ern`

Decided 2026-12-02 (the log's *The Packages Go With the Tree*). **The packages go with the installation they stand in.** `make install` over an installation removes the old tree first, as it does today (`tools/install.sh`), and now says each package that went: `removed with the old installation: epx 0.3.0, http 0.1.0; install each again`. `make uninstall` removes them with the tree.

A new `ern` would refuse each at load, `compiled by another build of ern` (§11.2), and a node reads every module of its load path at its start, so a stale package left in place would refuse every node. Removing them leaves the state whole: a program that uses `Http` is then told `no module Http` at its build, by its line.

Set aside: `make install` builds each package again from a kept `src`. It runs `ern` as root, which needs `erl` on root's `PATH` where today's `make install` needs none, and it needs a rule for a package the new `ern` no longer compiles.

In a checkout, `build/packages` is a directory `make clean` removes. A toolchain built again there is another build, and refuses each package at load by its file. That is said in `docs/development.md`.

### 5. A manifest and an installed package

Decided 2026-12-02 (the log's *A Manifest Finds No Installed Package*). **A job that reads a manifest finds no installed package.** So the manifest wins whole, and not name by name.

- A manifest holds an entry for every package its modules use (§11.9), and a build is what the text says on any machine (the log's *A Package and Its Manifest*). Were an installed package found there too, a package's author with `http` installed would leave the entry out and never see it, and the package would build on no other machine.
- A mix has a hole. An installed `mid` was compiled against the installed `leaf`. A manifest that names another `leaf` and uses `Mid` runs `mid` against a `leaf` it was not built with, which the load refuses only where an interface differs.

One rule states both, where name by name would need a refusal for the second and would leave the first (the taste: a narrower promise before a mechanism).

A package with a manifest that names an installed package's namespace is told so: `no module Http under the source root or on the load path; http 0.1.0 is installed, and package.conf names no http`.

`ern install` follows the same rule: a package is built against the installed packages its own manifest names, and no other.

The cost: a project that has a manifest uses no installed package. A new project that wants them has no manifest, as a program over `Json` has none today.

### 6. What it costs a node

Decided 2026-12-02 (the log's *A Node Reads the Installed Packages*). **Its modules are read at each start of a node on that installation**, as each library's are, and the report says so in §8.7's sentence.

Measured on the main machine: a node's start with forty more modules on its load path, thirty definitions each, against the same start without them, fifteen runs each, interleaved. The medians are 578 ms and 538 ms: about 1 ms a module.

A run that is no node loads a module at its first use, and pays for an installed package one listing of `build/packages` at its start.

`ern install` and `ern uninstall` keep every installed package whole (decisions 2 and 3), so no node's start is refused for a package the installation holds.

A bare node holds the installed packages of its own installation, as it holds `Json`. So item 179's last line changes: a node that runs a spawned function over `Http` holds the package by its installation, or by a manifest.

### 7. The argument of *A Libs Flag Instead of the Environment*

That entry held that nothing outside the command may change what runs, and it cleared `ERL_LIBS`: a variable nobody sees. *A Package and Its Manifest* kept its force by three limits.

Decided 2026-12-02 (the log's *The Libs Flag's Argument, Met by the Installation*): the argument is met, with the cost below written into the report's sentences. An installed package meets it as a library of Appendix G does. What a command runs depends on the `ern` its first word names, and on nothing in the environment, the working directory or the user's home. The namespace at the use site names the package (principle 3), and `--verbose` names its version and each file read from it.

What is new, and is the cost: two installations of one release may hold different packages. A program that uses one the installation lacks is refused at its build, at its line. A program built against one version of a package runs, on a second machine, the version that machine holds: refused at load where an interface differs (§11.2), and run where only bodies do, as a program runs with a library of another release. Under a manifest no installed package is found (decision 5).

### 8. The first hour under item 179

Decided 2026-12-02 (the log's *The First Hour Over an Installed Package*). `examples/web_server.ern` stays one file. The first hour gains one step, once:

```
tar xzf http-0.1.0.tar.gz
ern install http-0.1.0
ern build web_server.ern
ern run web_server.erc
```

`web_server.ern` and `fetch.ern` stay one file each and go to the package's repository as its examples, since Ernest's own tests build and run both (`test/ern_integration_tests.erl`) and cannot build a program over a package the repository does not hold. Item 179's bullets say so, and what decision 6 decided of a node. The words of the guide, the site and the first hour are item 179's, when it is read again.

ernest-template's `make install` says `nothing to install` of a library today. Whether it calls `ern install` is that repository's, asked on its tracker once this is built.

## Beside `ern unpack`

No job meets both. `ern unpack` serves a manifest, and a job that reads a manifest finds no installed package (decision 5).

What the two share:

- A package is one directory to both: `package.conf`, `VERSION`, `src`, `ebin` and `priv`. So `ern install lib/http` installs what `ern unpack` unpacked.
- The lock, the directory beside the package's place and the rename.
- The tests of an `ebin`'s names, and the refusal of a link, a named pipe and a device.
- A package's own entry read as the least version, as a named package's is (§11.9).

Where they differ, each for its reason:

| | `ern unpack` | `ern install` |
|---|---|---|
| Takes | an archive under `lib`, held to its entry's digest | a directory; `tar` opens an archive, and no entry gives a digest |
| The name | the entry's | the one namespace of `src`, since no entry names it |
| Builds | nothing: `ern build` builds a named package at each build, from its `src` | once, and keeps no `src`, since no later build reaches an installation |
| What is there already | a directory is refused and left, since it may be a clone someone edits | replaced, since nothing there is the user's work |

The seam: one archive is opened by `ern` under a manifest and by `tar` for an installation, and only the first is held to a digest. An archive given to `ern install` would close it. It is not proposed: a package with a C library runs its own `make` between the two steps, and a digest has no entry to come from.

## What the report gains

- §11: the jobs' list gains `ern install` and `ern uninstall`.
- §11.1 and §11.2: an installed package's build, and under the runner its `ebin`, stands on the load path of a job that reads no manifest, after the directories the options add and before the toolchain's libraries, in the order of the names; `--verbose`'s line.
- §4.2, §11.1, §11.2 and E.28: where a sentence on hiding or on a refusal names a library of the toolchain's own, it names an installed package too. A program's own module hides an installed package's, and is refused only where another installed package uses the hidden one.
- §8.7: a node's start reads the installed packages' modules.
- §11.9: *installed package*, the two jobs and their refusals.
- Appendix F: *installed package*.

No rule of §3 to §9 changes but §4.2's and §8.7's sentences above, which gain a case and change none.

## Not proposed

- A package installed by a link to a checkout, as `lib/epx` may be a link. Its build would be the checkout's, against the checkout's `lib`.
- An archive given to `ern install`, a digest for it, and any network.
- Installed packages kept across a new `ern`, and dependents built again (decisions 3 and 4).
- A job that lists what is installed.
