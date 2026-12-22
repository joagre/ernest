# Examples

Complete Ernest programs, each read in one sitting. *Bread and butter* is work you know, written in Ernest; *What Ernest adds* shows what a program on the Erlang runtime gains from it. Each group begins with its shortest program. The column *Lines* counts a program's lines below its doc block, comments and blank lines among them. Each file opens with its module's doc block, which says what the program does, what to look at in it, and how to run it, with what the run prints.

## Bread and butter

| Program | What it is | What it shows | Lines |
|---|---|---|---|
| [`hello.ern`](hello.ern) | the smallest program | `main`, and a mailbox that receives nothing | 2 |
| [`shout.ern`](shout.ern) | a TCP server that answers each line in capitals; it serves until stopped | a socket as a process, a process for each connection, a line read at a time with a limit | 58 |
| [`wc.ern`](wc.ern) | lines, words and bytes of the files named, as `wc` counts them | the command line, files, errors as values, `<-`, a record with an operator of its own, an exit status | 62 |
| [`word_frequency.ern`](word_frequency.ern) | the words of the file named, counted by one function over two kinds of map | an operations record filled from a module, a requirement the fill supplies, a sort by a key | 69 |
| [`file_sync.ern`](file_sync.ern) | each new or changed file of two directories copied to the other; it runs until stopped | two processes that learn each other's address from a message, the file system, a program's own tests | 184 |
| [`snake.ern`](snake.ern) | a snake game at a terminal | a world that is one value, ticks kept to a deadline, keys as messages, randomness passed as a seed | 327 |
| [`interpreter.ern`](interpreter.ern) | an interpreter of a small language, an expression a line | a lexer, a parser and an evaluator as pure functions; a process that bounds an evaluation, killed when it runs too long | 348 |

## What Ernest adds

| Program | What it is | What it shows | Lines |
|---|---|---|---|
| [`remote_counter.ern`](remote_counter.ern) | a counter on a node of its own, found from another | a service that carries its message type, a call across nodes | 42 |
| [`mandelbrot.ern`](mandelbrot.ern) | the Mandelbrot set as text, its rows computed on peers | a compute on a peer that never saw the program, its code crossing by hash; a process for each row | 64 |
| [`philosophers.ern`](philosophers.ern) | the dining philosophers, who end in a deadlock on every run | the deadlock found, and the processes left waiting listed by spawn site, frame and callee | 76 |
| [`upgrade/`](upgrade/v1/counter.ern) | a counter's two builds, the second moving the first's running counters to new code, here and on every peer, or at a node's prompt from a shell attached to it | one module built twice, its unchanged definitions one hash in both; the processes that run a function, listed by `Code.running`, each sent its `Upgrade`; a spawn that carries the code a peer lacks | 98 |
| [`sharded_store.ern`](sharded_store.ern) | a store of keys and their values, a shard on each peer, told what to do on standard input | a spawn on a peer that never saw the program, a process that keeps state there, the loss of a peer, said when it comes | 132 |
| [`services.ern`](services.ern) | a stock kept by three services under one supervisor, told what to do on standard input | services reached by name, a fault the input causes, a restart that keeps the address and loses the state, a restart monitor | 216 |

## Run one

The commands assume `ern` on your `PATH`, the repository's `bin/` or an installation's, and are run from `examples/`. Two commands run most programs here: `ern build` compiles a program to a file beside it, and `ern run` runs that file, with the program's arguments after it.

```console
$ ern build hello.ern
$ ern run hello.erc
hello, world
```

A program that reads standard input reads what you type, or a file or a pipe. `ern run snake.erc` plays at your terminal, `ern run shout.erc` serves until you stop it, and `ern test file_sync.erc` runs a program's own tests. The tests of the repository run each program by the commands of its doc block, and compare what it prints with what the doc block shows.

`remote_counter.ern`, `mandelbrot.ern`, `sharded_store.ern` and [`upgrade/`](upgrade/v1/counter.ern) run as nodes too, with the configuration directories their doc blocks make. `upgrade/` is one module, `Counter`, in two directories, and each is built as a directory, `ern build upgrade/v1`. The other three build into `build/`, `ern build --build-root build mandelbrot.ern`, and run from there. A node reads every compiled module under its program's root as it starts. It refuses one that holds a module its path does not name, as `upgrade/v1/counter.erc` holds `Counter` and not `Upgrade.V1.Counter` (report §8.7, §11.2).

An installation holds `examples/` as `share/doc/ernest/examples/` under its prefix. `ern build` writes the compiled module beside its source or under `build/`, so copy the directory to one of your own first.

One program uses a library of the toolchain, which is on the load path already: `snake.ern` draws with `libs/ansi`. The others need the standard library alone. A web server and a fetch over HTTPS are the examples of `http`, one of the [packages](../site/packages.md), in its own repository.
