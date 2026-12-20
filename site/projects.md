# Projects

These are libraries and programs written in Ernest, and a template to begin a library or a program from. Each is in a repository of its own, and none is installed with Ernest. A project's README says the release of Ernest it builds on. A library is a package: `ern install` puts it into the installation of Ernest, where a program in any directory finds it. A project takes a library by an entry in the project's `package.conf` and by `ern unpack` ([the guide's §9.6](../guide/language.md#96-packages)). The template holds no program, and a project need not begin from it.

- [ernest-epx](https://github.com/joagre/ernest-epx): A 2-D library of pixmaps and their pixels over epx, the pixel library for Erlang, with a window that shows a pixmap on the screen.
- [ernest-http](https://github.com/joagre/ernest-http): A library of HTTP/1.1 messages over `Tcp`, for a server or a client: it reads and writes a head and a body, with a request's target, its cookies and the dates of RFC 9110.
- [ernest-httpd](https://github.com/joagre/ernest-httpd): A web server, which ernest-lang.org runs on: static files over TLS, and a terminal in the browser connected to a program on the server.
- [ernest-libsodium](https://github.com/joagre/ernest-libsodium): A library over libsodium, the cryptography library, through its Erlang binding `libsodium`: a module for each page of libsodium's documentation, among them authenticated encryption, signatures, key exchange and password hashing.
- [ernest-matrix](https://github.com/joagre/ernest-matrix): A typed library of matrices over `matrix`, the matrix library for Erlang: a matrix's type names its two dimensions and element kind, so the compiler refuses a product of matrices that do not fit.
- [ernest-template](https://github.com/ernest-language/ernest-template): The repository an Ernest library or program may begin from, with its layout, its Makefile, its checks and its working rules.
