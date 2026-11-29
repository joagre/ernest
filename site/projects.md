# Projects

These are libraries and programs written in Ernest, and a template to begin one from, each in a repository of its own, and none is installed with Ernest. A project's README says the release of Ernest it builds on. A program takes a library as a package, by an entry in its `package.conf` and `ern unpack` ([the guide's §9.6](../guide/language.md#96-packages)). The template holds no program, and a project need not begin from it.

- [ernest-epx](https://github.com/joagre/ernest-epx): A 2-D library of pixmaps and their pixels over epx, the pixel library for Erlang, with a window that shows a pixmap on the screen.
- [ernest-httpd](https://github.com/joagre/ernest-httpd): The web server of ernest-lang.org, which serves its pages and connects a terminal in each visitor's browser to a shell on the server.
- [ernest-template](https://github.com/joagre/ernest-template): The repository an Ernest library or program may begin from, with its layout, its Makefile, its checks and its working rules.
