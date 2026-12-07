# Projects

These are libraries and programs written in Ernest, and a template to begin one from, each in a repository of its own, and none is installed with Ernest. A project's README says the release of Ernest it builds on. A library is a package: `ern install` puts it into the installation of Ernest, where a program in any directory finds it, and a project takes it by an entry in its `package.conf` and `ern unpack` ([the guide's §9.6](../guide/language.md#96-packages)). The template holds no program, and a project need not begin from it.

- [ernest-epx](https://github.com/joagre/ernest-epx): A 2-D library of pixmaps and their pixels over epx, the pixel library for Erlang, with a window that shows a pixmap on the screen.
- [ernest-http](https://github.com/joagre/ernest-http): A library of HTTP/1.1's messages over `Tcp`, for a server or a client: a head and a body read and written, with a request's target, its cookies and RFC 9110's dates.
- [ernest-httpd](https://github.com/joagre/ernest-httpd): A web server, which ernest-lang.org runs on: static files over TLS, and a terminal in the browser connected to a program on the server.
- [ernest-matrix](https://github.com/joagre/ernest-matrix): A typed library of matrices over matrix, the matrix library for Erlang: a matrix's type names its two dimensions and its element kind, so a product of two that do not fit is refused when the program is compiled.
- [ernest-template](https://github.com/joagre/ernest-template): The repository an Ernest library or program may begin from, with its layout, its Makefile, its checks and its working rules.
