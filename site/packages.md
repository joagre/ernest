# Packages

These are libraries and programs written in Ernest. They do not come with Ernest: you [download the ones you want](#use-a-package). You can also [write your own](#write-a-package).

## The packages

- [ernest-epx](https://github.com/joagre/ernest-epx), 0BSD, Linux on x86-64: A 2-D library of pixmaps and their pixels over epx, the pixel library for Erlang, with a window that shows a pixmap on the screen.
- [ernest-http](https://github.com/joagre/ernest-http), 0BSD: A library of HTTP/1.1 over `Tcp`, for a server or client: it reads and writes requests and responses, with their URLs, cookies and dates.
- [ernest-httpd](https://github.com/joagre/ernest-httpd), 0BSD: A web server, which ernest-lang.org runs on: static files over TLS, and a terminal in the browser connected to a program on the server.
- [ernest-libsodium](https://github.com/joagre/ernest-libsodium), 0BSD, Linux on x86-64: A library over libsodium, the cryptography library, reached through its Erlang binding `libsodium`. It has a module for each page of libsodium's documentation, such as the pages on authenticated encryption, signatures and password hashing.
- [ernest-matrix](https://github.com/joagre/ernest-matrix), 0BSD, Linux on x86-64: A typed library of matrices over `matrix`, Erlang's matrix library: a matrix's type names its dimensions and element kind, so the compiler refuses a product that does not fit.

## Use a package

The package in this example is called `leaf`.

**1. Name it.** The button on the package's line copies its entry. Paste the entry into the list `packages` of the file `package.conf`, in your program's directory. If there is no such file, create it like this, with your version of Ernest, which `ern --version` prints:

```json
{
  "ernest": "0.16.0",
  "packages": [
    {"name": "leaf", "version": "1.2.0", "url": "…", "sha256": "…"}
  ]
}
```

**2. Download it.** `ern unpack` makes the directory `lib` and says what to download to it. Download that, and run `ern unpack` again:

```console
$ ern unpack
ern unpack: package.conf: leaf 1.2.0 is not under lib; download https://example.org/leaf/leaf-1.2.0.tar.gz to lib/leaf-1.2.0.tar.gz
$ curl -fLo lib/leaf-1.2.0.tar.gz https://example.org/leaf/leaf-1.2.0.tar.gz
$ ern unpack
```

**3. Call it.** The package's manual pages show its functions. This is `src/main.ern`, which `ern build src` builds and `ern run build/main.erc` runs:

```ernest
export fn main() : Unit =
    Io.println(String.join(Leaf.words("to be or not to be"), " "))
```

Good to know:

- A package that needs another says so on its line. Take the steps for both.
- A package that says Linux on x86-64 holds C compiled for that system. For another system, see its README.
- A listing here is not a review. A package's code can do anything your user account can.
- If you use git, add `lib/` to `.gitignore`.
- For small programs without a `package.conf`, press Download on the package's line and run `ern install leaf-1.2.0.tar.gz` once. Every such program then finds the package.

[The guide's §9.6](../guide/language.md#96-packages) explains packages in full.

## Write a package

Start from [ernest-template](https://github.com/ernest-language/ernest-template), a repository with a layout, a Makefile and checks in place. Press *Use this template* on its GitHub page, or clone it:

```console
$ git clone https://github.com/ernest-language/ernest-template ernest-leaf
$ cd ernest-leaf
$ rm -rf .git
$ git init
```

Then follow [the last section of its README](https://github.com/ernest-language/ernest-template#beginning-from-the-template). [The guide's §9.6](../guide/language.md#96-packages) shows how to start from an empty directory instead, and how to release a package.

To have your package listed here, [open an issue](https://github.com/ernest-language/ernest/issues/new?template=package.yml) with the address of its repository.
