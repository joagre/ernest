<picture>
  <source media="(prefers-color-scheme: dark)"
          srcset="assets/ernest-combined-dark.svg">
  <source media="(prefers-color-scheme: light)"
          srcset="assets/ernest-combined-light.svg">
  <img src="assets/ernest-combined-light.svg" alt="Ernest" width="256">
</picture>

# Ernest

*The Importance of Being Ernest, a Trivial Comedy for Serious People*

[Ernest](https://ernest-lang.org) is a small language on the BEAM, the Erlang runtime, built around code that travels. It exists for two things Erlang does not quite give:

- A process started on another node brings its Ernest code along, even where that node has none of the program installed. Code is known by its hash, much as in [Unison](https://www.unison-lang.org/).
- A module is not limited to two versions: a new version loads without disturbing the processes that run older versions, where Erlang kills the processes still running the oldest version.

Mailboxes have types as well. The mailbox type of a process is part of the type of the function it runs, so the compiler checks every send against the mailbox the send reaches. A message that is not of the mailbox's type is a compile error, and not, as in Erlang, a message that sits in the mailbox forever. The types are Hindley-Milner, as in ML.

A counter, whose loop names its mailbox type, `CounterMsg`:

```ernest
export type CounterMsg = Inc(Int) | Get(Reply(Int))

export fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) ->
            count(total + amount)
      | Get(reply) -> {
            answer(reply, total);
            count(total)
        }
    }
```

A `Reply(Int)` carries one answer, an `Int`, back to the process that asked, and `answer` sends it. And a shell talking to a bare node `foo`, which holds only Ernest's standard library:

```console
$ ern shell --config-dir a
Ernest 0.16.0, session 1. :help for help.
> :load Counter
Counter, compiled from counter.ern
> let far <- Peer.spawn("foo", fn() = Counter.count(0), 5000)
the peer foo connected
far : Address(Counter.CounterMsg)
> send(far, Counter.Inc(5))
> Address.call(far, Counter.Get, 1000)
Some(5) : Option(Int)
```

`Peer.spawn` waits up to `5000` milliseconds for `foo` and returns the address in a `Right`, or the reason it could not in a `Left`, and `let far <-` binds the address. `foo` compiled `count` and its type before the process started. `Address.call` makes a `Reply`, gives it to `Counter.Get`, sends the request and waits up to `1000` milliseconds for the answer, a `Some`, or `None` where none comes. Each input runs in a process of its own, so nothing promises that the `Inc` reaches the counter before the `Get`. The two nodes are two configuration directories, `a` for the shell and `foo` for the bare node. Each names the other's public key. They share one TLS connection: no shared secret, no port mapper, no mesh. [The tour](tour/README.md#2-two-bare-nodes)'s chapter 2 makes the directories and starts `foo`.

You can run this in your browser. The front page of [ernest-lang.org](https://ernest-lang.org) has the same counter with a Try it button, and each visitor gets a shell and a bare `foo` of their own. The site and its shell are served by [a web server written in Ernest](https://github.com/joagre/ernest-httpd).

The compiler checks more than sends. `count` receives from the mailbox of the process that runs it, so a call from a `main` with another mailbox is refused before the program runs. A Gleam `Subject` lets the same mistake through: a receive on a subject that another process made compiles, and panics at run time. [Why Ernest](guide/why.md#the-mailbox-in-the-functions-type) shows Gleam's call and the refused program, `other.ern`, whole. [The soundness argument](docs/soundness.md) says what a checked program never does, in prose that no machine checks.

```console
$ ern build other.ern
other.ern:6:5: [wrong-mailbox] count needs mailbox CounterMsg, and the mailbox here is OtherMsg
4 |
5 | export fn main() : Unit receiving OtherMsg =
  |                                   -------- main is declared `receiving OtherMsg` here
6 |     count(0)
  |     ^^^^^^^^
```

[The tour](tour/README.md) ends by moving this running counter to new code on the remote node, its state intact.

What Ernest adds, which [Why Ernest](guide/why.md) argues:

- [Code travels](guide/why.md#code-travels)
- [The mailbox in the function's type](guide/why.md#the-mailbox-in-the-functions-type)
- [Distribution needs no trusted network](guide/why.md#distribution-needs-no-trusted-network)
- [A deadlock of the whole program is found](guide/why.md#a-deadlock-of-the-whole-program-is-found)
- [A restart keeps the address](guide/why.md#a-restart-keeps-the-address)
- [Little else](guide/why.md#little-else)

Ernest runs on the BEAM without OTP's behaviors: a server is a `receive` loop, a supervision tree is the library's `Supervisor`, and a process's end arrives as a message from a monitor. [The questions](guide/faq.md) say what stands in place of the behaviors, and how Ernest differs from Gleam and Unison. A program calls Erlang through a `foreign fn`. A plain Erlang node cannot be a peer.

## Where to begin

Read the tour first, then the guide.

- **[The tour](tour/README.md)**: one program grown through eight chapters, in an evening.
- **[The guide](guide/language.md)**, *Programming in Ernest*: the language, each rule taught where a program first needs it.
- **[The report](report/README.md)**: the definition, which everything else defers to.
- **[`examples/`](examples/)**: complete programs, from `hello.ern` to a game at a terminal.
- **[`ernest-template`](https://github.com/ernest-language/ernest-template)**: where an application in Ernest begins.
- **[The packages](site/packages.md)**: libraries and programs written in Ernest, each in a repository of its own.

[`guide/README.md`](guide/README.md) lists the other guides: style, and running nodes.

## Where it stands

Ernest is young. The [releases page](https://github.com/ernest-language/ernest/releases) names the latest release, and until 1.0 a release may refuse a program that the previous release accepted. What is known to be wrong or missing is [listed](docs/known_issues.md).

## Installing

The front page of [ernest-lang.org](https://ernest-lang.org) runs a shell in the browser, where you can try Ernest before installing anything.

Ernest is tested on Linux, where a node started with `--config-dir` needs a kernel of 5.3 or later. On macOS the steps below are expected to work. Ernest needs:

- Erlang/OTP 29 on your `PATH`. On Ubuntu 26.10 and Debian unstable it is `sudo apt install erlang`. Debian 13 and earlier Ubuntus ship an older OTP, and there OTP 29 is built from its source as below.
- GNU make and a C compiler, the packages `make` and `gcc` on Debian and Ubuntu.

To install the newest release, 0.16.0, check its archive, unpack it, build it and install it:

```
curl -LO https://github.com/ernest-language/ernest/releases/download/v0.16.0/ern-0.16.0.tar.gz
curl -LO https://github.com/ernest-language/ernest/releases/download/v0.16.0/ern-0.16.0.tar.gz.sha256
sha256sum -c ern-0.16.0.tar.gz.sha256
tar xzf ern-0.16.0.tar.gz
cd ern-0.16.0
make
sudo make install           # into /usr/local
cp /usr/local/share/doc/ernest/examples/hello.ern .
ern build hello.ern
ern run hello.erc           # hello, world
ern shell                   # :quit to leave
man ern                     # the toolchain
man Ernest.List             # a module
```

The archive holds the source and a README that says where to begin. `make` compiles the source with OTP 29. Every release is on the [releases page](https://github.com/ernest-language/ernest/releases). [`CHANGES.md`](CHANGES.md) says what each release changes, and what a program written for the previous release must change.

Where a distribution's own packages hold an older OTP, build OTP 29 from its source: download the source archive from [erlang.org/downloads](https://www.erlang.org/downloads), unpack it, and run these commands in the directory the archive unpacks to:

```
./configure
make
sudo make install           # into /usr/local
```

OTP's `configure` wants the headers of ncurses and of OpenSSL, on Debian and Ubuntu the packages `libncurses-dev` and `libssl-dev`. Without OpenSSL's headers, OTP builds no `crypto` and no `ssl`, and Ernest needs both. A version manager such as kerl is the other way to get OTP 29. `erl -noshell -eval 'io:format("~s~n", [erlang:system_info(otp_release)]), halt().'` prints the release of the OTP on `PATH`.

From a clone, to work on Ernest itself:

```
git clone https://github.com/ernest-language/ernest.git
cd ernest
make
sudo make install           # into /usr/local
```

A clone is a development build, which connects only to nodes of the same build. For nodes on several machines, install a release (the deployment guide's [§2.2](guide/deployment.md#22-the-connection)). A clone's `bin/ern` runs in place, with nothing installed.

Two nodes on one machine take four more forms of `ern`. `ern config --config-dir` makes a node's directory with its key, and takes `--listen address:port` for a node that is dialed, as `foo` above is. `ern config --peer-dir` lists the other node in the file of the node that `--config-dir` names. `ern run --config-dir` starts a node that is no shell, such as `foo` above. `ern stop --config-dir` ends the node that `ern run --config-dir` started from the same directory. [The deployment guide](guide/deployment.md) walks through them.

`make install PREFIX=$HOME/.local` installs Ernest for you alone, with no `sudo`, provided `~/.local/bin` is on your `PATH`. `make uninstall`, with the same `PREFIX`, removes it. The Emacs mode is installed with the rest, as `share/emacs/site-lisp/ernest-mode.el`, and [`editors/emacs/README.md`](editors/emacs/README.md) says how to turn it on. There is no language server, so Ernest has no mode for another editor.

## License

Ernest is released under the Zero-Clause BSD license, 0BSD, the terms in [`LICENSE`](LICENSE). Third-party components are listed, with their licenses, in [`THIRD_PARTY_LICENSES`](THIRD_PARTY_LICENSES).
