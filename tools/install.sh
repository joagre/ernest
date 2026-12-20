#!/bin/sh
# The installation (docs/design/install.md). Its jobs:
#
#   install.sh stage DIR                    the installation's tree from the checkout
#   install.sh install DIR DESTDIR PREFIX   a staged tree installed
#   install.sh uninstall DESTDIR PREFIX     an installation removed
#   install.sh release DIR VERSION          the release archive, DIR/ern-VERSION.tar.gz
#
# A staged tree is laid out as under the prefix: the toolchain's tree in
# lib/ernest, as the repository lays it out and without the host's debug
# information, bin/ern a relative link to its launcher, and the manual
# pages, the documents, the examples among them, and the Emacs mode under
# share. The README staged is the release's, release/README.md, and a
# document's link into the checkout, to a file that is not installed, is
# staged as a link into the repository at $ref: main from a checkout, the
# release's tag in an archive. The tree's `installed` lists every file
# outside it, a directory with a slash after it, so that uninstall removes
# exactly those. make install stages the checkout and installs what it
# staged; the release archive is a staged tree whose helper is compiled
# where it is installed. Nothing is changed where a directory to be written
# cannot be.
#
# Over an installation, make install removes what the old tree lists
# outside it and everything of the tree but build/package, the
# installation's package, which ern install and ern uninstall write (report
# §11.9). There it removes each installed package's build alone, which no
# new ern reads, and keeps the rest where it stands, so that an interrupted
# run strands no package. It names each package kept on one line, `kept:
# epx 0.3.0, http 0.1.0; ern install builds them`. make uninstall removes
# the packages with the tree, and before it each package's manual pages,
# which ern install wrote into share/man/man3 (report §11.9).

set -eu

job=$1
repo=$(cd "$(dirname "$0")/.." && pwd -P)
repository=https://github.com/ernest-language/ernest
# The paths whose files are for a user of Ernest, a directory with a slash
# after it, each installed where it stands, as the repository tracks it:
# the language's documents, the examples the guide runs, and the note that
# turns the Emacs mode on. The project's own, docs/ and CLAUDE.md, stay out.
documents="report/ guide/ tour/ examples/ editors/emacs/README.md"

fail() {
    echo "make $job: $*" >&2
    exit 1
}

# A directory can be written into where it can be written, or where the
# nearest directory above it that exists can, so that it can be made.
writable() {
    d=$1
    while [ ! -e "$d" ]; do
        d=$(dirname "$d")
    done
    [ -d "$d" ] && [ -w "$d" ] || fail "$d cannot be written; run make $job as a user" \
        "who can write there, or give another PREFIX"
}

# The installation's tree from the checkout, in $1.
stage() {
    stage=$1
    rm -rf "$stage"
    tree=$stage/lib/ernest
    cd "$repo"
    # the code bin/ern puts on the host's path, which holds no test, each
    # library's shim beside its .erc, and the builds in Ernest
    for f in bin/ern build/toolchain/*/ebin/*.beam build/shared/ebin/*.beam \
             build/nodes/ebin/*.beam build/runtime/ebin/*.beam build/runtime/priv/ern_exec \
             build/shell/ebin/*.beam build/libs/*/*.beam build/stdlib/*.erc \
             $(find build/shell build/libs -type f -name '*.erc' | sort)
    do
        mkdir -p "$(dirname "$tree/$f")" && cp "$f" "$tree/$f"
    done
    escript tools/strip.escript "$tree"
    mkdir -p "$stage/bin"
    ln -s ../lib/ernest/bin/ern "$stage/bin/ern"
    echo bin/ern > "$tree/installed"
    shared build/man/ern.1 share/man/man1/ern.1
    for f in build/stdlib/man3/*.3ern build/libs/*/man3/*.3ern; do
        shared "$f" "share/man/man3/$(basename "$f")"
    done
    for f in LICENSE THIRD_PARTY_LICENSES ACKNOWLEDGMENTS.md CHANGES.md \
             assets/ernest-combined-light.svg assets/ernest-combined-dark.svg; do
        shared "$f" "share/doc/ernest/$f"
    done
    # every file the repository tracks under a path of documents, a
    # document as document stages it and any other as it is, so that no
    # draft or editor's file of the checkout goes in; a path the repository
    # does not hold is passed over. Read as whoever installs, root among
    # them, whose checkout it need not be, which git refuses unless told
    # the checkout is safe.
    tracked=$(git -c safe.directory="$repo" ls-files -- $documents) ||
        fail "git cannot list the files the repository tracks in $repo"
    for f in $tracked; do
        case $f in
            *.md) document "$f" ;;
            *) shared "$f" "share/doc/ernest/$f" ;;
        esac
    done
    edited release/README.md share/doc/ernest/README.md "s/@VERSION@/$(cat VERSION)/g"
    # the directories of the installation's own, each before the one that
    # holds it, as uninstall removes them in this order where they are empty
    (cd "$stage" && find share/doc/ernest -depth -type d) | sed 's|$|/|' >> "$tree/installed"
    shared editors/emacs/ernest-mode.el share/emacs/site-lisp/ernest-mode.el
    chmod -R u=rwX,go=rX "$stage"
}

# A file of the checkout staged outside the tree, and listed.
shared() {
    mkdir -p "$(dirname "$stage/$2")"
    cp "$1" "$stage/$2"
    echo "$2" >> "$tree/installed"
}

# A document for a user of Ernest staged under share/doc/ernest where it
# stands in the checkout. A link to a path of documents, or to the logo's
# directory, stays one to the installed copy, and any other link to a
# directory of the checkout goes to the repository at the release, each
# from as many directories up as the document stands down.
document() {
    up=$(echo "$1" | sed 's|[^/]*/|../|g; s|[^/]*$||')
    pattern=$(echo "$up" | sed 's|\.|\\.|g')
    kept=""
    for d in $documents assets/; do
        kept="${kept}s|]($(echo "$up$d" | sed 's|\.|\\.|g')|](@kept@$d|g; "
    done
    linked="s|]($pattern\\([a-z_]*\\)/|]($repository/blob/$ref/\\1/|g"
    restored="s|](@kept@|]($up|g"
    edited "$1" "share/doc/ernest/$1" "$kept$linked; $restored"
}

# A document of the checkout staged outside the tree as sed's $3 edits
# it, and listed.
edited() {
    mkdir -p "$(dirname "$stage/$2")"
    sed "$3" "$1" > "$stage/$2"
    echo "$2" >> "$tree/installed"
}

# A staged tree in $1 installed under root, the files it lists outside
# its tree copied, over any installation already there, whose installation's
# package stays but for each package's build, and the packages kept named.
install() {
    from=$1
    [ -x "$from/lib/ernest/build/runtime/priv/ern_exec" ] ||
        fail "$from holds no helper; make builds it"
    for d in "$tree" "$tree/build" "$root/bin" "$root/share/man/man1" "$root/share/man/man3" \
             "$root/share/doc" "$root/share/emacs/site-lisp"; do
        writable "$d"
    done
    if ! is_ours "$root/bin/ern" && { [ -e "$root/bin/ern" ] || [ -L "$root/bin/ern" ]; }; then
        fail "$root/bin/ern is there already and is not Ernest's"
    fi
    if [ -f "$tree/installed" ]; then
        for b in "$tree"/build/package/lib/*/build; do
            if [ -e "$b" ]; then writable "${b%/build}"; fi
        done
        outside_removed
        # `installed` goes when the new one is copied over it, so that a run
        # ended before then leaves an installation make install takes
        for f in $(entries "$tree"); do
            case $f in
                build/package | installed) ;;
                *) rm -rf "${tree:?}/$f" ;;
            esac
        done
        for b in "$tree"/build/package/lib/*/build; do
            rm -rf "$b"
        done
    elif [ -e "$tree" ]; then
        fail "$tree is there already and is no installation of Ernest"
    fi
    mkdir -p "$tree/build"
    chmod u=rwx,go=rx "$tree" "$tree/build"
    for f in $(entries "$from/lib/ernest"); do
        cp -R "$from/lib/ernest/$f" "$tree/$f"
        chmod -R u=rwX,go=rX "$tree/$f"
    done
    while read -r f; do
        case $f in
            */) ;;
            bin/ern) mkdir -p "$root/bin" && ln -s ../lib/ernest/bin/ern "$root/bin/ern" ;;
            *) mkdir -p "$(dirname "$root/$f")" && cp "$from/$f" "$root/$f" &&
                   chmod u=rw,go=r "$root/$f" ;;
        esac
    done < "$tree/installed"
    kept=$(packages | LC_ALL=C sort | awk '{ printf "%s%s", (NR > 1 ? ", " : ""), $0 }')
    if [ -n "$kept" ]; then
        echo "kept: $kept; ern install builds them"
    fi
}

# The entries of the toolchain's tree at $1, each by its path there, a
# line each: those at its top but build, and those in build, the
# installation's package among them. The stage names none with a space.
entries() {
    for f in "$1"/* "$1"/build/*; do
        if [ "$f" != "$1/build" ] && [ -e "$f" ]; then
            echo "${f#"$1"/}"
        fi
    done
}

# The packages of the installation's package, a line each: each directory
# of its lib whose name begins with no dot, by its name and the first line
# of its VERSION, or by its name alone where it has no VERSION to read.
packages() {
    for d in "$tree"/build/package/lib/*/; do
        if [ -d "$d" ]; then
            d=${d%/}
            version=$(head -n 1 "$d/VERSION" 2>/dev/null) || version=
            echo "${d##*/}${version:+ $version}"
        fi
    done
}

# Whether the path is the link an installation makes, to the launcher in
# its tree.
is_ours() {
    [ -L "$1" ] && [ "$(readlink "$1")" = ../lib/ernest/bin/ern ]
}

# The installation removed: what its tree lists outside it, then each
# installed package's manual pages, then the tree.
uninstall() {
    [ -f "$tree/installed" ] || fail "no installation of Ernest in $root"
    writable "$root/lib"
    if [ -d "$root/share/man/man3" ]; then writable "$root/share/man/man3"; fi
    outside_removed
    package_pages_removed
    rm -rf "$tree"
}

# The manual pages of each installed package, each directory of the
# installation's package's lib whose name begins with no dot: in
# share/man/man3, `Ernest.`, a namespace at the package's or under it and
# `.3ern`, the namespace the package's name gives, split at `_` and each
# word's first letter uppercased, `PixelMap` of pixel_map (report §4.2,
# §11.9). A page of another name stays.
package_pages_removed() {
    for d in "$tree"/build/package/lib/*/; do
        if [ -d "$d" ]; then
            d=${d%/}
            namespace=$(echo "${d##*/}" | awk -F_ '{
                for (i = 1; i <= NF; i++) printf "%s%s", toupper(substr($i, 1, 1)), substr($i, 2)
            }')
            for p in "$root/share/man/man3/Ernest.$namespace.3ern" \
                     "$root/share/man/man3/Ernest.$namespace".*.3ern; do
                if [ -f "$p" ] || [ -L "$p" ]; then rm -f "$p"; fi
            done
        fi
    done
}

# The files the tree lists outside it, `bin/ern` where it is still the
# installation's link, then the directories it lists where they are empty,
# each directory a file is removed from checked first.
outside_removed() {
    while read -r f; do
        writable "$(dirname "$root/${f%/}")"
    done < "$tree/installed"
    while read -r f; do
        case $f in
            */) ;;
            bin/ern) if is_ours "$root/bin/ern"; then rm -f "$root/bin/ern"; fi ;;
            *) rm -f "$root/$f" ;;
        esac
    done < "$tree/installed"
    while read -r f; do
        case $f in
            */) rmdir "$root/$f" 2>/dev/null || true ;;
        esac
    done < "$tree/installed"
}

# The release archive: a staged tree without the helper, whose C source
# it carries instead with the Makefile of release/, the README it
# installs with the logo that README shows, and this script, packed as
# ern-VERSION.tar.gz beside its checksum, ern-VERSION.tar.gz.sha256, which
# `sha256sum -c` reads. Its version text says what it was made from (report
# §11.7, §12.5): VERSION's alone where the checkout stands at the
# release's tag with no uncommitted change, which marks it a release, and
# else VERSION's, `+` and the commit, `.dirty` after it where the tree had
# uncommitted changes; a document's links into the repository go to the
# same tag or commit. ern_release is compiled again into it with the mark
# given and without the repository's DEVELOPMENT, and stripped as the
# stage strips it, and its module pages and ern(1) are written again with
# its version text before the helper goes.
release() {
    dir=$1
    version=$2
    name=ern-$version
    commit=$(git -C "$repo" rev-parse --short=8 HEAD)
    if [ -n "$(git -C "$repo" status --porcelain --untracked-files=no)" ]; then
        mark=+$commit.dirty && ref=$commit
    elif git -C "$repo" tag --points-at HEAD | grep -qx "v$version"; then
        mark= && ref=v$version
    else
        mark=+$commit && ref=$commit
    fi
    stage "$dir/$name"
    cd "$repo"
    erlc -Werror -DVERSION="\"$version\"" -DMARK="\"$mark\"" \
        -o "$dir/$name/lib/ernest/build/toolchain/builder/ebin" \
        src/toolchain/builder/ern_release.erl
    escript tools/strip.escript "$dir/$name/lib/ernest/build/toolchain/builder/ebin"
    pages "$dir/$name"
    text=$("$dir/$name/lib/ernest/bin/ern" --version | sed 's/^ern //')
    bin/ern run build/tools/manual.erc report/toolchain.md report/shell.md "$text" \
        build/stdlib/man3 > "$dir/$name/share/man/man1/ern.1"
    rm "$dir/$name/lib/ernest/build/runtime/priv/ern_exec"
    cp src/runtime/c_src/ern_exec.c tools/install.sh "$dir/$name/"
    cp "$dir/$name/share/doc/ernest/README.md" "$dir/$name/README.md"
    cp -R "$dir/$name/share/doc/ernest/assets" "$dir/$name/assets"
    sed "s/@VERSION@/$version/g" release/Makefile > "$dir/$name/Makefile"
    chmod -R u=rwX,go=rX "$dir/$name"
    rm -f "$dir/$name.tar.gz" "$dir/$name.tar.gz.sha256"
    (cd "$dir" && tar -czf "$name.tar.gz" "$name" &&
         sha256sum "$name.tar.gz" > "$name.tar.gz.sha256")
}

# The module pages of the archive at $1 written again by its own ern, so
# that each names the release's version text in the comment at the head
# of its source and in its title's source, as the toolchain that wrote it
# (report §11.4). That ern
# takes src/stdlib in its own tree for the standard library's source root,
# so the sources are copied there and the pages written from that tree, as
# make writes them from the checkout's, each from the archive's own build
# root, which `ern doc` reads a current .erc from, into its doc root under
# $1.pages, so that nothing is written in the archive's builds (report
# §11.4). The sources and the pages go after.
pages() {
    own=$(cd "$1/lib/ernest" && pwd -P)
    written=$(cd "$1/.." && pwd -P)/$(basename "$1").pages
    rm -rf "$written" "$own/src"
    mkdir -p "$own/src"
    cp -Rp src/stdlib src/libs "$own/src/"
    for root in build/stdlib build/libs/*; do
        source=src/${root#build/}
        (cd "$own" && bin/ern doc --man --source-root "$source" --build-root "$root" \
             --doc-root "$written/$root" "$source" > /dev/null)
    done
    for f in "$written"/build/stdlib/man3/*.3ern "$written"/build/libs/*/man3/*.3ern; do
        cp "$f" "$1/share/man/man3/$(basename "$f")"
    done
    rm -rf "$written" "$own/src"
}

case $job in
    # make install's first half, whose name its messages give
    stage) job=install && ref=main && stage "$2" ;;
    install) root=$3$4 && tree=$root/lib/ernest && install "$2" ;;
    uninstall) root=$2$3 && tree=$root/lib/ernest && uninstall ;;
    release) release "$2" "$3" ;;
    *) fail "no job $job" ;;
esac
