# The installation

Status: the installation's design note, which changes when the installation does. It is not a proposal, and not authoritative.

How the installation is built, from a checkout and from the release archive; the README and the archive's own README tell a user how to install. MVP 2.95, [`history.md`](../history.md)'s row, decided it. The log's *`bin/ern` Is a Launcher*, *The Layout Under the Prefix*, *One Archive, Compiled Where It Is Installed* and *The Release Has a README of Its Own* argue it. So do the log's *The Layout Completed*, *The First Start's Schedulers* and *The Packages Stay Across a New `ern`*. `installation_test_` in `test/ern_install_tests.erl` and `working_directory_test_` in `test/ern_integration_tests.erl` test it.

## The layout

`make install` copies this tree under `$DESTDIR$PREFIX`. `PREFIX` is `/usr/local` by default; `DESTDIR`, empty by default, is the staging directory a packager passes.

```
bin/ern                          a relative link, ../lib/ernest/bin/ern
lib/ernest/                      the toolchain's tree, bin/ and build/ as the repository's
    bin/ern                      the launcher
    build/toolchain/<app>/ebin/  the compiler's, the build's and the command line's modules
    build/shared/ebin/           the modules beneath them and the runtime
    build/nodes/ebin/            a node's modules
    build/runtime/ebin/          the runtime's modules
    build/runtime/priv/ern_exec  the helper Os.run runs a program through
    build/stdlib/                the standard library, compiled, one .erc for each module
    build/shell/                 the shell, compiled, and ebin/, its host half
    build/libs/<name>/           each library, compiled, a root of every load path, with
                                 its shim where it has one
    build/package/               the installation's package, its manifest and lib/, which
                                 ern install and ern uninstall write (report §11.9) and
                                 make install keeps
    installed                    every file put outside the tree, and the mark of an
                                 installation, which a checkout lacks (ern_tree:is_installation/0)
share/man/man1/ern.1             §11 of the report
share/man/man3/Ernest.*.3ern     the prelude's page, each module's and each library's (report §11.4),
                                 and each installed package's module's, which ern install and
                                 ern uninstall write and make install keeps (report §11.9)
share/doc/ernest/                the tracked files of report/, guide/, tour/ and examples/, and
                                 editors/emacs/README.md, each where it stands, the release's
                                 README.md, the logo they show under assets/, LICENSE,
                                 THIRD_PARTY_LICENSES, ACKNOWLEDGMENTS.md, CHANGES.md
share/emacs/site-lisp/ernest-mode.el
```

The tree is the repository's `bin/` and `build/`, because the toolchain finds every file it reads relative to its own modules. The Erlang sources, the Ernest sources, the standard library's among them, and the tests are not installed. The examples are the exception, and go in with the documents. A test's module compiles into a `test/` directory the stage does not take. `ern_tree:own_code/0` lists the toolchain's own Erlang, each library's shim among it (report §11.2). A program names no library by its place: `ern_tree:libraries/0` lists `build/libs` under the tree, the installation's as the checkout's, and each library's build ends every job's load path (report §11.1, §11.2). `tools/strip.escript` strips every module of the host's debug information, keeping `ErnI`, the module's interface, `ErnC`, the canonical forms a node ships to a peer (report §12.7), and `Docs`, the host's EEP 48 chunk (report §11.1).

The documents installed are for a reader with no checkout. A file is installed by the path it stands in. Every file the repository tracks under `report/`, `guide/`, `tour/` and `examples/`, and `editors/emacs/README.md`, is for a user of Ernest, and goes in where it stands. A path the repository does not hold is passed over. The examples are the example programs, which their `README.md` lists by topic, and the Emacs README the note that turns on the mode installed with them. `tools/install.sh` asks `git` for the files the repository tracks, so a file of the checkout that it does not track, a draft or an editor's, stays out. `docs/`, the proposals among it, and `CLAUDE.md` are the project's, and stay out too.

The README is `release/README.md`, the release's: it says how to install from the archive and where to begin, names each thing by its place under the prefix, and holds no link into the checkout.

In each `.md` of those paths, as it is staged, a link into the checkout to a file that is not installed is made a link into the repository. Where a checkout is installed, that link is to `main`. In the archive it is to what the archive was made from, the release's tag, `v<version>`, or the commit (§11.7). A link to one of the paths installed, or to the logo under `assets/`, stays a link to the installed copy. The guide's links to the examples and to the Emacs README do so. The guide's other links outside the paths installed, to the log and to `docs/module_doc_template.md`, go to the repository. Every other file is copied as it is. So every link of an installed document names what is installed beside it, or an address.

`tools/install.sh` stages, installs, uninstalls and writes the archive. `make` builds everything installed, the manual pages included. `make install` stages the checkout in a temporary directory outside it and installs from there, so that a `make install` run as another user writes nothing into the checkout. Nothing installed names the prefix, the installation's manifest among it, so a prefix moved whole runs where it is moved to, its packages with it.

## The launcher

`bin/ern` is a POSIX sh script, the same in the repository and in an installation. It follows its own links to the tree it stands in, however many lead to it. Before the host starts, it refuses a working directory whose name `iconv` does not read as UTF-8 (report §11), and, of its own, a `PATH` without `iconv` and one without `erl`. `ern --help` and `ern --version`, which start the host in the root directory, are spared the first two. It exits with status 141 where standard output or standard error is closed, since the host would open `/dev/null` in its place (report §11.8).

It then starts `erl` with the tree's own Erlang on its code path: `build/toolchain/*/ebin` and the `ebin` of `build/shared`, `build/nodes`, `build/runtime` and `build/shell`. The path holds no compiled Ernest module, since `ern` loads each from its `.erc` at its first call. A job that makes a node starts the host twice, the first start running no program (report §12.5). The host is given:

- `+B`: the interrupt ends it, and opens no break menu (report §8.6);
- `+S n:n` and `+SDcpu n:n`, `n` the processors it may run on: a scheduler and a dirty CPU scheduler for each. The host by itself would make one of each for every processor the machine could have (report §12). The launcher takes `n` from `nproc`, or from `getconf` where there is no `nproc`, and gives neither flag where neither answers a number. The first of a node's two starts is given `+S 1:1 +SDcpu 1:1 +SDio 1` in their place, one scheduler of each kind;
- `-boot no_dot_erlang`: `~/.erlang` is not read;
- `-noshell -noinput`, in that order, since the host takes the last of the two: the host reads no input, and standard input is the runtime's alone (report §12.1);
- `-run ern_signals install`, first: the host's termination and hangup are `ern`'s before the entry's module is loaded, since until then the host's own handler ends a program with status 0 (report §12.4);
- `-run ern_cli start -extra` and the command line: `ern_cli:start/0` runs the job, and a failure of the toolchain itself exits with status 70 instead of writing a crash dump (report §11).

Before the host starts, the launcher changes the environment, in this order:

1. It keeps each variable it is about to clear or set, and `PATH`, `BINDIR`, `EMU`, `PROGNAME` and `ROOTDIR`, which the host's own start sets or changes. It keeps each as `ERN_GIVEN_<NAME>`, with `ERN_GIVEN` to say so.
2. It clears the host's flags, `ERL_AFLAGS`, `ERL_FLAGS`, `ERL_ZFLAGS` and `ERL_OTP29_FLAGS`, its installation, `ERL_ROOTDIR`, its code path, `ERL_LIBS`, and its limit of ports, `ERL_MAX_PORTS`.
3. It sets `ERL_CRASH_DUMP_SECONDS=0`, so that the host writes no crash dump (report §11.8). The `ERL_CRASH_DUMP_SECONDS` given before is among the variables kept.

The runtime's helper puts each kept variable back, so that a program's environment is the one `ern` was started in (report Appendix E.23).

The launcher needs `sh`, `readlink`, `dirname` and `iconv`, and uses `nproc` or `getconf` where either is there.

## The release archive

`make release` writes `build/release/ern-<version>.tar.gz`, and its checksum beside it, `ern-<version>.tar.gz.sha256`. Under `ern-<version>/` the archive holds the staged tree without the compiled helper, and beside the tree:

- the helper's source, `ern_exec.c`;
- `install.sh`;
- the `Makefile` of `release/`;
- the `README.md` it installs, and the logo that README shows, under `assets/`.

The archive's `make` compiles the helper with `cc`, or the `CC` given; its `make install` and `make uninstall` take `PREFIX` and `DESTDIR` as the checkout's do. Its version text says what it was made from (§11.7). At the release's tag with no uncommitted change it is the version alone. Else it is the version, `+` and the commit, with `.dirty` after it where the tree had changes. `ern_release` is compiled into the archive with that mark.

## Removing it

The tree's `installed` lists every file put outside it, one a line, relative to the prefix. It also lists each directory of the installation's own, `share/doc/ernest/` and each beneath it, with a slash after it. Each directory is listed before the one that holds it.

`make uninstall` removes, in this order:

1. the files listed;
2. the directories listed, in the order of the list, where they are empty;
3. each installed package's pages in `share/man/man3`, named `Ernest.`, a namespace at its package's or under it, and `.3ern`;
4. the tree, the installed packages with it.

A file of the user's in `share/man/man3` stays, and so does every directory the prefix shares.

`make install` over an installation already in the prefix removes the files and directories the old tree lists the same way, and everything of the tree but `build/package`. There it removes each package's `build`, `lib/<name>/build`, which a new `ern` refuses, and keeps the rest where it stands: the manifest, each package's directory, the archives, the lock and any leftover of an install. The new tree is copied in entry by entry, so that neither the copy nor its modes reach `build/package`. Nothing is moved aside, and `installed` goes only as the new one is copied over it, so an interrupted run leaves an installation that the next `make install` takes, its packages in place.

Where `make install` keeps a package, it writes one line to standard output: `kept: epx 0.3.0, http 0.1.0; ern install builds them`. The line names each directory of `build/package/lib` whose name begins with no dot, in the C locale's order. It gives each by its name and the first line of its `VERSION`, or by its name alone where it has no `VERSION` to read. `ern install` with no argument builds them (report §11.9).

Neither target changes anything where it cannot write. Each first checks every directory it must write. For one that is not there yet, it checks the nearest one above it that is. Each package's directory whose `build` `make install` removes is among those checked. Where one cannot be written, the target stops with that directory's name and the two ways out: to run as a user who can write there, or to give another `PREFIX`. `make install` refuses a `lib/ernest` or a `bin/ern` that is not an installation of Ernest, and `make uninstall` a prefix that holds none.
