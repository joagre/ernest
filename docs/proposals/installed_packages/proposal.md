# A package installed once

Status: ready, the user's word of 2026-12-02, and written into the report that day, which holds where the two differ. No code of it is built. The plan's MVP 4.5, item 197, holds the steps that follow.

## The question

A package's author runs `make install` in the package, once. Can the package then be used with no manifest, no `lib` and no flag, in `ern shell` and in a program of one file in any directory, as `erl` finds an application in the host's `lib`?

And can a package that uses an installed one be built, tested and installed where it stands, with no `lib`, as an application under development uses those in the host's `lib`?

Today neither can. A package reaches a program by a manifest in the program's directory with the package under its `lib`, or by `--load-path` and `--libs-dir` at each command, which add directories as the host's `-pa` and `ERL_LIBS` do (report §11.2, §11.9).

## What one types

This section is all that a package's author needs. The rest is the design, for whoever builds it.

**Once.** A package is installed into the tree of the `ern` that builds it, as `<prefix>/lib/ernest/build/package/lib/epx`, and whoever may write that tree installs packages. Ernest installed for one user, by `make install PREFIX=$HOME/.local` in Ernest, takes a package with no `sudo`. Under `/usr/local` a package's `make install` runs under `sudo`.

**In a package**, here `epx`, made from ernest-template:

```
make              # builds, as today
make test         # as today
make install      # runs ern install on the package
make uninstall    # runs ern uninstall epx
```

`make install` takes no `PREFIX`. Today it says that a library has nothing to install.

**Then in any directory**, with no manifest, no `lib` and no flag:

```
ern shell                                 # :load Epx puts it in scope
ern build prog.ern && ern run prog.erc    # prog.ern uses Epx
```

**A package `foo` that uses `epx`** names it in its `package.conf`, and says there that its packages are the installation's. The version is the least that `foo` works with:

```json
{
  "ernest": "0.13.0",
  "lib": "installation",
  "packages": [{"name": "epx", "version": "0.3.0"}]
}
```

Then `make`, `make test` and `make install` as above, with no `lib` and no `ern unpack`. In its checkout, `ern shell` and `:load Foo` take the checkout's `Foo` over the installed `Epx`.

**A program that names exact versions** is as today: a `package.conf` without the field, a `lib`, and `ern unpack`. It sees no installed package.

**The two jobs**, which the make targets call:

```
ern install dir                    # a package's directory
ern install name-version.tar.gz    # or its archive
ern uninstall name
ern install                        # after a new Ernest: builds them all again
```

`--verbose` names the `package.conf` a job read.

**Three things to know.**

- An installation holds one version of a package. Installing another replaces it and compiles the packages that use it again. Where that build fails, the old one is put back: a package that no longer builds over the new version is uninstalled first.
- A new `ern` keeps the packages and builds them again, since a compiled module belongs to the `ern` that built it. After a new Ernest is installed, `ern install` with no argument does it, once, in their order.
- A job is started at the top of a package's checkout. A directory below it, `examples` among them, holds no manifest, so a job started there takes the installed `epx` and not the checkout's.

Once `Http` is a package (the plan's item 179), its examples stay one file each:

```
ern install http-0.1.0.tar.gz
ern build web_server.ern
ern run web_server.erc
```

## What there is today

- A *package* is a directory: `package.conf`, `VERSION`, its Ernest under `src`, and an application's `ebin` and `priv`.
- A project's `package.conf`, its *manifest*, names each package the project uses at one exact version, as a `.rel` does. A package's own manifest names the least version of each package it needs, as an `.app`'s `runtime_dependencies` do.
- The packages a manifest names stand under the project's `lib`, each at its name. `ern unpack` puts one there from its archive, held to the SHA-256 its entry gives. `ern build` compiles each from its `src`, after those it needs, before the project's own modules.
- The directory a job is started in is its *root package* where it holds a manifest. `--package-dir dir` names another.

## The proposal

One mechanism, the manifest, with one more place for it and one more place for a manifest's packages.

**The installation holds a package of its own**, in the toolchain's tree at `build/package`: a `package.conf` and a `lib`, as a project has. `epx` installed is `/usr/local/lib/ernest/build/package/lib/epx`: the installed tree is laid out as a checkout's, hence `build`. The first `ern install` makes the package, and its `ernest` names that `ern`'s release. Where there is none, a job has no root package, as today. A checkout of Ernest holds none: `ern install` is refused there, `ern install: this ern runs from its checkout, which holds no package; make install PREFIX=dir installs one that does`.

**`ern build`, `ern doc`, `ern run`, `ern test` and `ern shell` started where there is no manifest take it as their root package**, where the command gives no `--package-dir`. So does one started in a package and given a path outside it, which reads no manifest today: a program of no package runs the same from every directory that holds no manifest. What the report says of a project's packages then holds of the installation's. An attached shell reads no manifest, as today, and `ern unpack` started where there is none stays refused.

**Such a job builds none of them**, and holds none of the build's rules. It reads their compiled modules as they stand, as `ern doc` reads a project's. `ern install` built them and held the rules.

**A job refuses a compiled module at a named package's namespace that stands under another root of its load path**, where today it passes it over and takes the package's (§11.9). The rule is every root package's, a project's too. Without it, an install would change what a program already built runs, with no word: a program with a `leaf.erc` of its own, or one given a checkout's build by `--load-path`, would run the installed `Leaf` wherever the two interfaces agree.

**A manifest may say that its packages are the installation's**, by a field of its own, `"lib": "installation"`. In the host's terms, the package finds the others in the installation's `lib`, as an application under development finds those in the host's, but sees only those it names. Its entries name what it uses, as an `.app`'s `applications` does, each at the least version, as `runtime_dependencies` writes one and not as a `.rel` does, and `ern build` holds each. For a job whose root package's manifest holds the field, started there or under `--package-dir`:

1. Each package the manifest names is found under the installation's `lib`. The package's own `lib` is not read.
2. An entry's version is the least the package works with. `ern build` refuses where the installation holds an earlier one.
3. The job builds none of them, and reads their compiled modules as they stand.
4. The job sees the packages the manifest names, and no other installed package.
5. Where an installed package needs another, the manifest names that one too, as §11.9 asks of every manifest. That entry is held to the installed version, as each entry is. An installed package's own need is held to no entry: `ern install` held it.
6. Every job that reads the manifest refuses a named package that is not installed. `ern unpack` unpacks nothing there, and refuses nothing else.

A manifest without the field reads as it does today. In the manifest of a package that another uses, the field says nothing, as `url` and `sha256` say nothing there.

**`ern install dir` enters a package**, and the package's own `make install` calls it. `dir` holds `package.conf`, `VERSION` and `src` at its top, and `ebin` and `priv` there where the package has them.

1. The name is the one namespace at the top of `src`: `src/epx.ern` and `src/epx/` give `epx`. A `src` that holds none there, or two, is refused. The version is `VERSION`'s.
2. `package.conf`, `VERSION`, `src`, `ebin` and `priv` are copied into the installation's `lib`, under another name and renamed to the package's once whole, as `ern unpack` writes a package. The directory that stood there, and its archive, are kept aside until the build has passed. The `ebin` is held to `ern unpack`'s tests: no `.beam` named as a module of the host's, of the toolchain's or of another package's.
3. The entry, the name and the version and no `sha256`, is written into the installation's manifest, in place of an entry of that name.
4. The installation's packages are built as `ern build` builds a project's. So a package that needs one that is not there, or a later version of it, is refused, and a package that uses the one replaced is compiled again where it is no longer current.
5. Where the build fails, what the job copied is removed, the directory, the archive and the entry that stood there are put back, and the build runs again. Nothing is installed, and the job's last line says what stays and the way out.

**`ern install name-version.tar.gz` enters a package from its archive.** The archive, named as `ern unpack` reads one, is copied to the installation's `lib`, its SHA-256 is written into the entry, and it is unpacked by `ern unpack`'s rules, in the place of the directory that stood there, which is kept aside as in step 2. Then steps 4 and 5. So `ern` alone opens an archive, by one set of rules, and the entry holds the digest of the archive opened.

**`ern install` with no argument builds what the installation holds.** It is step 4 alone, with nothing to put back, for the packages a new `ern` kept.

**`ern uninstall name` takes a package out**: its directory, its archive and its entry. A package that another still needs is refused before anything is removed, a line for each that needs it: `ern uninstall: mid 1.0.0 needs leaf; ern uninstall mid first`. The rest is steps 4 and 5 with nothing in the package's place.

The two jobs' own refusals get their texts with the report's sentences: a `dir` that lacks one of the three, a `src` with no one namespace at its top, an archive not named as one, a name that is not installed, and a tree the user may not write.

**The two jobs alone write the installation's package.** Each of the five jobs outside a project reads its manifest, so no one edits it by hand. A job writes it whole, in its own layout, as `ern config --peer-dir` writes `ernest.conf`.

**One job writes at a time.** The two hold `.unpack` in the installation's `lib` locked for the whole of their work, as `ern unpack` holds a project's (§11.9). A second job waits for the lock.

Each job says nothing but its refusals. `--verbose` adds what `ern build` writes, and `installed epx 0.3.0 as /usr/local/lib/ernest/build/package/lib/epx`.

## What follows

- **A package's place ties it to its installation.** An installation moved whole keeps its packages.
- **One version of a package for each installation.** The manifest has one entry for a name. Another version at the same time is a project with a manifest, or a second installation under a prefix of its own.
- **A project sees none of the installation's packages unless its manifest says so**, and then those it names and no other. A job has one root package, and its packages stand in one place. So a project's text says all that it builds with, and installing a package for one program changes nothing that a project with a `lib` of its own runs.
- **A package builds where it stands over what `ern install` will let it see**, the installed packages its manifest names. One it uses and does not name is refused at the line that uses it. Its own modules are held to the package's namespace only at the install.
- **A package's checkout builds while a version of it is installed**, by a job started at the checkout's top. Its manifest does not name the package itself, so that job sees the checkout's modules and not the installed ones.
- **A version reads two ways**, exact under a project's own `lib` and the least over the installation, and the field says which. A field that is forgotten is a refusal, and so is the field under an `ern` from before it.
- **A package owns its namespace.** A program's own module at an installed package's namespace is refused, as a project's is: `util.ern: Util is the package util's, which /usr/local/lib/ernest/build/package/package.conf names; give util another name, or start the job in a directory that holds a package.conf`. A program built before the install is refused at its run, by the same text at its `.erc`. So an install can stop an unrelated program on that machine from building, and one already built from running. That program gives its module another name, or holds a manifest of its own. So can a program's module that hides a library of the toolchain's own which an installed package uses: a session and a node, which take every installed package, refuse it, where `ern run` does not.
- **A job started below a package's directory reads no manifest**, since no job looks upward for one, and takes the installation's package: `cd src && ern build foo.ern`. Before `foo` is installed it builds, and sees every installed package. After, it is refused at `foo`'s own namespace, and the refusal says where to start the job. A job started in `examples` there runs its program over the installed `foo` and not the checkout's, and `--verbose` names the manifest it read. Given the checkout's build by `--load-path`, it is refused, and the refusal says where to start the job.
- **A node reads the packages' modules at its start**, as it reads every module of its load path (§8.7), and a bare node holds them.
- **A new `ern` keeps the packages and not their builds.** It refuses a module another build of `ern` compiled. `make install` of a new Ernest leaves `build/package` as it stands but for each package's `build`, which it removes, and names each package: `kept: epx 0.3.0, http 0.1.0; ern install builds them`. Until that job has run, no module of theirs stands on a load path, so every node starts, and a program over one is told that it is not built. A kept package that the new `ern` does not compile fails that build by its error, and each install after it, until a version that compiles is installed or the package is uninstalled: steps 4 and 5 give that with no rule of its own. `make uninstall` removes the packages with the tree. A checkout's `make` builds a new `ern` each time its compiler changes, which is why a checkout holds no package.
- **No variable of the environment decides what runs.** `ern` clears `ERL_LIBS` and reads nothing under `HOME` for this. What a command loads depends on the `ern` its first word names, and `--verbose` names the manifest read, `manifest /usr/local/lib/ernest/build/package/package.conf`.
- **Two installations of one release may hold different packages.** A program over a package the installation lacks is refused at its build, at its line. A program built against one version runs, on a second machine, the version that machine holds: refused at load where an interface differs, and run where only bodies do.
- **An installation under `/usr/local` is root's**, so `ern install` runs under `sudo` there. Where `sudo`'s `PATH` holds no `erl`, as with an OTP from kerl, the user gives `sudo` the `PATH`, or installs Ernest under a prefix of their own, `make install PREFIX=$HOME/.local`. An installation that a system's package manager owns would take no package from its users; there is none yet.
- **It fetches nothing and chooses no version.** A package that needs another is refused until that one is installed. No package takes a namespace of the standard library's or of a library of the toolchain's own (§11.9).
- **A checkout made from ernest-template keeps its Erlang under `erl/`.** Only the tree its `make release` stages has `ebin` and `priv` at its top, so its `make install` stages first. Its `make install` and `make uninstall` in a library are that repository's, and follow once the two jobs are built. Its `make` runs `ern unpack` before it builds, hence point 6 of the field.

## What an install promises

An install or an uninstall that completes leaves the installation whole, whether it succeeded or was refused. Two started at once run one after the other. Three limits:

- While one runs, a job started elsewhere that only reads the installation's package may be refused for a moment, between the package standing there and the packages that use it being compiled.
- One that is killed leaves what it had written, and the entry and the directory may then say two versions. An install of that package puts it right.
- A node that runs meanwhile keeps the modules it read at its start. Where it spawns on a peer a definition of a package replaced since, the spawn fails with `Other` (§11.1).

## What the code shows

- A dependent needs only the `.erc` of a module it uses (§11.1). It is a `.beam` with the interface in a chunk of its own, `ErnI`.
- A module is refused at load where a module it uses has another interface than it was compiled against (§11.2; `same_interface/4` in `ern_cli`). The interface's hash covers the exported types and each exported function's position, and no body (`ern_interface:hash/1`). So a version that only adds an export refuses every module compiled against the one before.
- A dependent's forms name each definition they reference by its hash, so `ern build` compiles a dependent again when a body it references changed (§11.1). That is why the installation keeps each package's `src`.
- A module compiled by another build of `ern` is refused at load, `compiled by another build of ern` (`same_build/2`).
- A program loads the modules of its load path on demand. A node reads every one at its start (§8.7).

## What was run

On the main machine, OTP 29, ERTS 17.1.2. Each time is a median of fifteen runs, the two cases interleaved.

1. **The default is `--package-dir`'s.** A directory that holds only a `package.conf` and a `lib` served a program from another directory through `--package-dir`, under `ern run` and `ern shell`, so the design can be tried under those two today. `ern build` takes no such option.
2. **A build pays for a manifest.** A one-file build under a manifest that names a package of forty modules, all current, took 490 ms against 290 ms with none: the test that each is current. So a job outside a project builds none.
3. **A run pays nothing.** Under that manifest, 235 ms against 238 ms.
4. **A node pays about 1 ms a module.** Its start with forty more modules on its load path, thirty definitions each, took 578 ms against 538 ms.
5. **A failed build in a project.** A `leaf` and a `mid` that uses it, and `leaf` replaced by a version whose function takes another type. The build reports the error at `mid`'s source and leaves `mid`'s old module. A program over `Mid` is then refused, `Mid was compiled against another Leaf; build Mid again`, and so is the start of a node that uses neither. Hence step 5.
6. **A removal by hand.** The directory removed with its entry left refuses every job that reads the manifest, a program that uses no package among them: `package.conf: leaf 1.0.0 is not under lib; ern unpack puts it there`. The entry removed too, while `mid` still needs `leaf`, lets a plain run through and refuses a node's start. One comma lost in the JSON refuses every job, `is not JSON`. Hence `ern uninstall`.
7. **A module at a taken namespace.** A program's `json.ern` hides the toolchain's library `Json`, and builds and runs. A project's `big.ern` beside an entry for `big` is refused. A program built earlier with its own `Big`, run once a package `big` is named, says `no module Big, which Main uses, on the load path`, with `big.erc` beside it, where the package's build holds no `Big`. Where it holds one of the same interface, the run takes it and says nothing: a program whose own `Leaf.one()` gives 100 printed 1, with status 0, and so did one given its checkout's build by `--load-path`. Hence the refusal at the run.
8. **A package in a tree the user may not write.** A project whose `lib/leaf` is a link to a built package in a directory the user may not write, as an installation under `/usr/local` is. With `leaf` current, the build passes and writes nothing there. With `leaf`'s compiled module removed, it is refused, `ern build: lib/leaf/build: permission denied, and leaf.erc is written whole by a rename there`. So a job reads a package of another tree as it stands today.

## The texts

The two jobs speak of packages and not of a manifest's entries, and each refusal ends with the command that leads out.

- A package another needs: `ern uninstall: mid 1.0.0 needs leaf; ern uninstall mid first`.
- A need that is not installed: `ern install: foo 0.1.0 needs epx from 0.3.0, and no epx is installed; ern install puts it there`.
- A need installed too early: `ern install: foo 0.1.0 needs epx from 0.4.0, and epx 0.3.0 is installed; ern install puts a later one there`.
- An installed package that does not build over the new version, after the error at its source: `ern install: foo 0.1.0 does not build over epx 0.4.0, and epx 0.3.0 stays; ern uninstall foo first`.
- A checkout of Ernest: `ern install: this ern runs from its checkout, which holds no package; make install PREFIX=dir installs one that does`.

Five more are new, the first four for a manifest whose packages are the installation's.

- A package that is not installed: `ern build: package.conf: needs epx from 0.3.0, and no epx is installed; ern install puts it there`.
- An installed version that is too early: `ern build: package.conf: needs epx from 0.4.0, and epx 0.3.0 is installed; ern install puts a later one there`.
- A value of the field that is not the one it takes: `ern build: package.conf: lib is not "installation": "../deps"`.
- A module of an installed package that the manifest does not name gains an ending: `main.ern:2:16: no module Http under the source root or on the load path; http 0.1.0 is installed, and package.conf names no http`. A manifest without the field gains none.
- A module of an installed package that is not built gains an ending, under the field and with no manifest alike: `main.ern:2:16: no module Epx under the source root or on the load path; epx 0.3.0 is installed and not built; ern install builds it`.

Five are mended, for a project too where the text is a project's.

- The build's refusal of a module at a package's namespace gains what to write, `; give util another name`. Where the manifest is the installation's it names both ways out, `; give util another name, or start the job in a directory that holds a package.conf`.
- The refusal of a path given under the installation's `lib` ends `which ern install builds`, where a project's ends `which ern build builds`.
- A compiled module at a named package's namespace under another root is refused where it was passed over, in the build's words at the file found: `ern run: ../build/leaf.erc: Leaf is the package leaf's, which package.conf names; give leaf another name`, with both ways out where the manifest is the installation's. Probe 7's run is then told so, and not `no module Big`.
- Where the installation's package names a package that is not under its `lib`, the refusal ends `; ern install puts it there`, where a project's ends `; ern unpack puts it there`.
- A manifest without the field that names a package the installation holds is told of the field: `ern build: package.conf: epx 0.3.0 is not under lib; ern unpack puts it there, or "lib": "installation" takes the installed epx`. The job reads the installation's manifest for it on that failure alone.

## Set aside

- **The highest of several installed versions, by default**, as the host's code path takes an application's. Which version a program calls would be decided without a word, which Ernest meets with a refusal: `--libs-dir` refuses two versions of one name. And a compiled module is held to the interface it was built against, so "the latest" could hold only while a program is built.
- **The installation alone, with no manifest for a project.** Installing a package for one program would change what another runs, with nothing in that program's text or command.
- **No field**, the installation's packages found by name beside those under `lib`, or wherever a project holds no `lib`. An entry left out would go unseen, an installed package would run against one under `lib` that it was not built with, and a project that names exact versions, cloned and not yet unpacked, would build over the installation without a word.
- **An option at each command, in place of the field.** It would be typed at each `ern shell`, and one manifest's versions would read two ways by the command.
- **A directory under `HOME`.** `HOME` would decide what a command runs, the case `ERL_LIBS` is cleared for, and two installations that share a home would need a rule.
- **A second kind of package**, standing in the installation by rules of its own. Two ways for a package to reach a program, each with its place, its jobs and its way to open an archive.
- **The installation's packages named by what stands under its `lib`**, with no manifest there. A root package would name its packages in two ways.
- **A program's module hiding an installed package**, as it hides a library of the toolchain's own. The installation's packages would be a kind of their own.
- **Entering and removing by hand.** A Makefile writes no JSON and is not told where the installation's package is, so `make install` could not do it; and probe 6.
- **A directory alone, with `tar` before it.** What `tar` opens is held to none of `ern unpack`'s rules, and the manifest would hold no digest of what went in. **An archive alone**: a package's `make install` would have to make one first.
- **Leaving a failed install as it is**, as a project's build does. One failed install would stop every node on the machine (probe 5), and the old version may be gone.
- **Building in a copy of the whole package, swapped in by one rename.** It closes the two limits, and every install would copy every package.
- **Packages removed with the old tree**, each installed again by hand. That is every package, in the order they need each other, at each release.
- **A new `ern` that builds the kept packages in its own `make install`.** Ernest's `make install` would then need `erl` on root's `PATH`, which it does not today.
- **A compiled package kept across a new `ern`**, loaded where the compiled form did not change. A module is held to the compiler's own code and to the standard library's interfaces, and every release changes both.
- **A job that builds a kept package when it first meets it.** A job outside a project builds nothing, and a tree under `/usr/local` is not its user's to write.
- **An install that copies a built package and compiles nothing**, as an application is copied into the host's `lib`. A compiled module is held to the `ern` that built it and to the interface of each module it uses, so a copy is refused at load wherever either differs, and a package that uses the one replaced would stand stale.
- **A node that holds only the packages its program uses.** A bare node has no program to read that from.

The directory's README holds the forms set aside that only the design's own reader asks about.

## What the report gains

- §11: `ern install` and `ern uninstall` in the jobs' list, and the installation's package in the sentence on what a job reads from the directory it is started in.
- §11.1: the sentence that `ern build` builds a named package's modules first holds of a project with a `lib` of its own.
- §11.7: `--verbose` gains the two jobs.
- §11.9: under *The namespaces*, a compiled module at a named package's namespace under another root is refused, where it is passed over.
- §11.9: the installation's package, the default, that such a job builds none of its packages, the two jobs, `ern install` with no argument, and the texts.
- §11.9: the manifest's third field, and under it the place of the named packages, the version's reading, the build's rules, the load path and `ern unpack`.
- Appendix F: *root package* gains the installation's, *named package* its second place, and *manifest* the field.

No sentence of §3 to §9 changes: §4.2 and §8.7 speak of a named package already.

## Not proposed

- `--package-dir` for `ern build`. The default makes it unneeded for this.
- A package entered by a link to its checkout, as a project's `lib/epx` may be one.
- A network, and a digest the user gives.
- A job that lists what is installed. The manifest is a file, and `--verbose` names it.
