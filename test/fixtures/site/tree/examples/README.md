# Examples

The fixture the site's generator renders as the examples' list, a document of one page whose headings have their GitHub anchors. Its tables link each program to its page, and the site writes a page for each program it holds.

## Bread and butter

| Program | What it is | What it shows | Lines |
|---|---|---|---|
| [`hello.ern`](hello.ern) | the smallest program | `main`, and `List.size` linked | 3 |

## What Ernest adds

| Program | What it is | What it shows | Lines |
|---|---|---|---|
| [`upgrade/`](upgrade/v1/counter.ern) | a counter's two builds, which link each other | a program in a directory, a page for each build | 17 |

## Run one

A block of commands has Copy alone:

```console
$ ern build hello.ern
$ ern run hello.erc
2
```

The directory [`upgrade/`](upgrade/) has no page of its own, and a link to it leads to GitHub.
