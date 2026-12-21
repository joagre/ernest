# Packages

These are libraries and programs written in Ernest, each a package in a repository of its own, and none is installed with Ernest. `ern install` puts a package into the installation of Ernest, where a program in any directory finds it. A project takes a package by an entry in the project's own `package.conf` and by `ern unpack` ([the guide's §9.6](../guide/language.md#96-packages)).

- [ernest-epx](https://github.com/joagre/ernest-epx), 0BSD: A 2-D library of pixmaps and their pixels over epx, the pixel library for Erlang, with a window that shows a pixmap on the screen.
- [ernest-http](https://github.com/joagre/ernest-http), 0BSD: A library of HTTP/1.1 messages over `Tcp`, for a server or a client: it reads and writes a head and a body, with a request's target, its cookies and the dates of RFC 9110.
- [ernest-httpd](https://github.com/joagre/ernest-httpd), 0BSD: A web server, which ernest-lang.org runs on: static files over TLS, and a terminal in the browser connected to a program on the server.
- [ernest-libsodium](https://github.com/joagre/ernest-libsodium), 0BSD: A library over libsodium, the cryptography library, through its Erlang binding `libsodium`: a module for each page of libsodium's documentation, among them authenticated encryption, signatures, key exchange and password hashing.
- [ernest-matrix](https://github.com/joagre/ernest-matrix), 0BSD: A typed library of matrices over `matrix`, the matrix library for Erlang: a matrix's type names its two dimensions and element kind, so the compiler refuses a product of matrices that do not fit.

To write a package and release it, read [the guide's §9.6](../guide/language.md#96-packages), and begin from [ernest-template](https://github.com/ernest-language/ernest-template) if you want a repository with its layout, its Makefile and its checks in place. To have your package listed here, open an issue in [Ernest's repository](https://github.com/ernest-language/ernest/issues) that names the package's repository.
