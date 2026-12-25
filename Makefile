# The repository's build and its checks. `make` builds the toolchain's
# Erlang under src/ into build/, by the one rule below, the runtime's helper
# in C, and the standard library, the shell, the libraries and the tools
# written in Ernest; `make test` runs every test by area; docs/development.md
# names every other target and what it is for.

# The roots of the toolchain's Erlang under src/, each a directory of modules
# beside its include/ and test/, compiled into build/<root>/ebin, which bin/ern
# puts on the host's code path. A library's shim stands beside its Ernest and
# compiles beside its .erc in build/libs/<name>, where the load path finds it
# (report §11.2). The tests of a root compile into build/<root>/test, on no
# code path of a job's.
ROOTS = toolchain/lexer toolchain/parser toolchain/formatter toolchain/checker \
	toolchain/emitter toolchain/builder toolchain/cli shared nodes runtime shell
ROOT_BEAMS = $(foreach Root,$(ROOTS),$(patsubst src/$(Root)/%.erl,build/$(Root)/ebin/%.beam, \
	$(wildcard src/$(Root)/*.erl)))
SHIM_BEAMS = $(patsubst src/%.erl,build/%.beam,$(wildcard src/libs/*/*.erl))
UNIT_TEST_SOURCES = $(wildcard src/*/test/*.erl src/*/*/test/*.erl)
TEST_ROOTS = $(patsubst src/%/test/,%,$(sort $(dir $(UNIT_TEST_SOURCES))))
SHIM_TEST_ROOTS = $(filter libs/%,$(TEST_ROOTS))
# A root by its last part, as `make test-erl APP=checker` names it, and the
# compiled modules of its tests.
root = $(filter %/$(1) $(1),$(TEST_ROOTS))
test_beams = $(patsubst src/%.erl,build/%.beam,$(wildcard src/$(1)/test/*.erl))
# The toolchain on a host's code path, as bin/ern gives it (tools/code_path.sh).
CODE_PATH := $(shell sh tools/code_path.sh $(CURDIR))

# The jobs a make runs side by side, as many as the host has cores.
JOBS := $(shell getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)

# Every Ernest source of the repository, which `make format` lays out and
# the Emacs mode's tests read (report §11.6, docs/design/emacs_mode.md).
ERNEST_SOURCES = src/stdlib/*.ern src/shell/ernest/*.ern src/shell/ernest/shell/*.ern \
		src/shell/ernest/unpack/*.ern \
		examples/*.ern \
		examples/upgrade/*/*.ern \
		test/fixtures/*/*.ern test/fixtures/programs/modules/*.ern \
		test/fixtures/programs/modules/*/*.ern \
		src/libs/*/*.ern tools/*.ern tools/*/*.ern

# The Ernest trees, src/stdlib/, src/libs/, src/shell/ and tools/, are
# built by `ern build` every time, and its own rule decides what in each to
# compile again, by the sources' and the interfaces' hashes (report §11.1):
# make keeps no stamp of its own, whose times would disagree with the
# sources' contents. Each module is one file, its .erc, which ern loads by
# its namespace as it is first called (report §11.2), and the host's code
# path holds none.

# The helper that runs a program for Os.run (report Appendix E.23), written
# in C since the host's ports cannot keep a program's standard error apart,
# end its input while its output is read, kill it, or run it under a
# pseudo-terminal. It is built with the C library's checks of a buffer's
# size and of a descriptor's place in its set, which end it where a call
# would pass either, so that a test meets such a defect where it is made.
EXEC = build/runtime/priv/ern_exec

all: $(EXEC)
	@$(MAKE) $(SIDE_BY_SIDE) -O beams
	@$(MAKE) -s manual

# The toolchain's Erlang, side by side, since no module needs another's
# compiled code to compile: they share headers alone, which each names. One
# make runs them, as many at once as the host has cores, or within the count
# of a make that already runs jobs side by side, as make test-full's phases
# do, since a make started with a -j of its own runs apart from the count.
SIDE_BY_SIDE = $(if $(findstring jobserver,$(MAKEFLAGS)),,-j$(JOBS))
beams: $(ROOT_BEAMS) $(SHIM_BEAMS)

# VERSION at the top of the repository is the toolchain's version; a bump
# rebuilds. The repository's build is no release, which its version text
# marks (ern_release); the release archive compiles that module without
# DEVELOPMENT (tools/install.sh). -I finds a header of the toolchain's or
# the runtime's by -include_lib, with no application on a code path.
ERLC_FLAGS = +debug_info -Werror -I src -I src/toolchain \
	-DVERSION='"$(shell cat VERSION)"' -DDEVELOPMENT

# A module of the toolchain's own and a shim say a -spec for every function
# they export (docs/code_style.md). A test's module cannot, since EUnit
# exports each of its tests, and the style tests hold it instead.
$(ROOT_BEAMS) $(SHIM_BEAMS): ERLC_FLAGS += +warn_missing_spec

# One rule for every module: a root's compiles into its ebin, a shim's beside
# its library's .erc and a test's into its root's test directory. erlc's -MMD
# records the headers each includes, so that a changed .hrl rebuilds its users.
.SECONDEXPANSION:
build/%.beam: src/$$(subst /ebin/,/,$$*).erl VERSION
	@mkdir -p $(@D)
	erlc $(ERLC_FLAGS) -MMD -MP -MF $(@:.beam=.Pbeam) -MT $@ -o $(@D) $<

-include $(wildcard $(patsubst src/%.erl,build/%.Pbeam,$(wildcard src/libs/*/*.erl \
	$(UNIT_TEST_SOURCES))) $(ROOT_BEAMS:.beam=.Pbeam))

$(EXEC): src/runtime/c_src/ern_exec.c
	@mkdir -p $(dir $@)
	$(CC) -std=c99 -pedantic -O2 -D_FORTIFY_SOURCE=2 -Wall -Wextra -Wshadow -Werror -o $@ $<

# The standard library written in Ernest: src/stdlib/ compiled by ern build
# into build/stdlib, where the checker reads its interfaces and a run loads
# its modules (report §11.1). ern build recompiles what a
# changed compiler changes (report §11.1).
stdlib:
	@bin/ern build --verbose --build-root build/stdlib src/stdlib

# The libraries: each src/libs/<name>/ is a source root of
# its own, compiled into build/libs/<name>, which ends every job's load path
# (report §11.1, §11.2), each after the standard library and beside the
# others, but libs/markdown, which writes its styles with libs/ansi (report
# Appendix G.3) and is compiled after it, against it. A job waits on no
# build it does not read, so that a make with nothing to do is as deep as
# the builds' uses and no deeper (the log's *A Make With Nothing to Do*).
# `libs` builds every library and then removes the build of one whose
# directory is gone; `make` runs it among the jobs of `manual`, in the
# make that builds the libraries the pages need, so that none is built
# twice.
LIBS = $(sort $(notdir $(patsubst %/,%,$(wildcard src/libs/*/))))
LIB_BUILDS = $(LIBS:%=lib-%)
libs: $(LIB_BUILDS)
	@for d in build/libs/*/; do [ -d "src/libs/$$(basename $$d)" ] || rm -rf "$$d"; done

lib-markdown: lib-ansi
	@bin/ern build --verbose --source-root src/libs/markdown --build-root build/libs/markdown \
	  src/libs/markdown

$(filter-out lib-markdown,$(LIB_BUILDS)): lib-%: stdlib
	@bin/ern build --verbose --source-root src/libs/$* --build-root build/libs/$* src/libs/$*

# The shell, written in Ernest (report §11.2), and the Ernest of `ern
# unpack`, `ern install` and `ern uninstall` beside it (§11.9): src/shell/
# compiled by ern build into build/shell, where the jobs load them by
# namespace, with libs/ansi and libs/markdown, which the shell renders and
# styles documentation with, libs/ets, whose `ownedCount` it says an
# input's tables by, and libs/crypto, whose `sha256` the jobs check an
# archive by, each compiled against from its build under build/libs.
shell: lib-ansi lib-markdown lib-ets lib-crypto
	@bin/ern build --verbose --build-root build/shell src/shell

# Every page in CommonMark, which the site is generated from (docs/design/site.md
# *The generation*): the pages `ern doc` writes, the prelude's and the
# standard library's in build/stdlib and each library's in
# build/libs/<name>, each with its _index.md, and two indexes beside ern(1)
# in build/man: libs/README.md, each library's pages as its _index.md lists
# them with the library after each, and README.md over the two groups,
# which links the report's §11 for ern itself and names the release. The
# indexes link the pages where `ern doc` wrote them, and each is written
# only where its text would differ, as `ern doc` writes its _index.md.
doc: all
	@$(MAKE) -s $(SIDE_BY_SIDE) -O $(PAGES)
	@mkdir -p build/man/libs
	@{ printf '# Libraries\n\n'; \
	  for n in $(LIBS); do \
	    sed -n "s|^- \[\(.*\)\](\(.*\))\$$|- [\1](../../libs/$$n/\2), \`libs/$$n\`|p" \
	      build/libs/$$n/_index.md; done; \
	} > build/man/libs/README.md.new
	@v=$$(cat VERSION); { \
	  printf '# The manual pages\n\n'; \
	  printf 'A page holds a module'"'"'s doc block, then its declarations, each with its type '; \
	  printf 'and its own doc block (report §11.4). Where Ernest is installed, `man Ernest.List` '; \
	  printf 'shows a module'"'"'s page and `man ern` the toolchain'"'"'s.\n\n'; \
	  printf -- '- [The prelude and the standard library](../stdlib/_index.md)\n'; \
	  printf -- '- [The libraries under `src/libs/`](libs/README.md)\n'; \
	  printf -- '- [`ern`, the toolchain and its shell](../../report/toolchain.md#11-toolchain), '; \
	  printf 'the report'"'"'s §11, whose §11.2 gives the shell'"'"'s commands\n\n'; \
	  printf 'The pages `ern doc` writes for Ernest %s.\n' "$$v"; \
	} > build/man/README.md.new
	@for f in build/man/libs/README.md build/man/README.md; do \
	  if cmp -s $$f.new $$f; then rm $$f.new; else mv $$f.new $$f; fi; done

# The pages in CommonMark (report §11.4), each beside its module's .erc,
# with _index.md listing them: the prelude's and the standard library's in
# build/stdlib, and each library's in build/libs/<name>. `ern doc` reads
# each module from its .erc, which make has built, and compiles nothing.
PAGES = pages-stdlib $(LIBS:%=pages-%)
pages-stdlib:
	@bin/ern doc --build-root build/stdlib src/stdlib

$(LIBS:%=pages-%): pages-%:
	@bin/ern doc --source-root src/libs/$* --build-root build/libs/$* src/libs/$*

# The manual pages (report §11, §11.4): the prelude's and every standard
# library module's, in build/stdlib/man3, each library's in the man3 of
# its own build/libs/<name>, and ern(1), §11 of the report,
# which tools/manual.ern writes into build/man with the standard library's
# pages in its SEE ALSO. make writes them, so that make install, which a
# user may run as another, only copies. What they are made from is built
# first: the trees, and libs/markdown, which lays a page out, and which
# `ern doc --man` loads from build/libs/markdown. The shell and every
# library are built beside the pages, and every job runs side by side with
# those it does not need. `ern doc` writes a page only where none is there
# or the one there is older than what it is made from (report §11.4), and
# make writes ern(1) likewise by its prerequisites, so that a make with
# nothing to do writes none. ern(1) is made by a make of its own, which
# takes the names of the pages in build/stdlib/man3 after `ern doc` has
# written them. A page is written whole or not at all.
MANUALS = manual-stdlib $(LIBS:%=manual-%)
manual:
	@$(MAKE) -s $(SIDE_BY_SIDE) -O libs shell tools $(MANUALS)
	@$(MAKE) -s build/man/ern.1

manual-stdlib: stdlib lib-markdown
	@bin/ern doc --man --build-root build/stdlib src/stdlib

$(LIBS:%=manual-%): manual-%: lib-% lib-markdown
	@bin/ern doc --man --source-root src/libs/$* --build-root build/libs/$* src/libs/$*

# ern(1) is made from the report's §11, the version text, as `ern
# --version` writes it and `ern doc --man` takes it (report §11.4, §11.7),
# the program tools/manual.ern and the names of the pages in
# build/stdlib/man3, which its SEE ALSO names. As `ern doc` makes a page
# (report §11.4), it is made too from the compiled libs/markdown, which
# lays it out, and from the toolchain's own code, the beams `beams` makes.
#
# build/man/ern.1.pages holds the pages' names, sorted, one a line, and no
# installation copies it. FORCE is no file, so the list's rule runs at
# every make that reaches ern(1), and it writes the list only where its
# text would differ from the one there. So a page added or removed writes
# ern(1) again, and a document written in build/stdlib does not.
build/man/ern.1.pages: FORCE
	@mkdir -p build/man && LC_ALL=C ls build/stdlib/man3 | sed -n '/\.3ern$$/p' > $@.new && \
	  if cmp -s $@.new $@; then rm $@.new; else mv $@.new $@; fi
FORCE:

build/man/ern.1: report/toolchain.md report/shell.md VERSION build/tools/manual.erc \
	  build/man/ern.1.pages build/libs/markdown/markdown.erc $(ROOT_BEAMS) $(SHIM_BEAMS)
	@bin/ern run --verbose build/tools/manual.erc report/toolchain.md report/shell.md \
	  "$$(bin/ern --version | sed 's/^ern //')" build/stdlib/man3 > $@.new
	@mv $@.new $@

# The installation (docs/design/install.md): the toolchain's tree under
# $(PREFIX)/lib/ernest, bin/ern a link to its launcher, and the manual
# pages, the documents and the Emacs mode under $(PREFIX)/share, each path
# after $(DESTDIR), which a packager passes. make install stages the tree
# in a directory of its own outside the checkout, so that one run as
# another user writes nothing into it, and installs what it staged; make
# uninstall removes what the installation put there. Neither changes
# anything where a directory it must write cannot be written.
PREFIX = /usr/local
DESTDIR =

install: all
	@stage=$$(mktemp -d) && trap 'rm -rf "$$stage"' EXIT && \
	  sh tools/install.sh stage "$$stage/ernest" && \
	  sh tools/install.sh install "$$stage/ernest" "$(DESTDIR)" "$(PREFIX)"

uninstall:
	@sh tools/install.sh uninstall "$(DESTDIR)" "$(PREFIX)"

# The release archive, build/release/ern-$(VERSION).tar.gz: the tree make
# install stages, the helper as its C source, which the archive's own make
# compiles where it is installed, and a Makefile and a README of its own
# from release/ (docs/design/install.md).
release: all
	@sh tools/install.sh release build/release $$(cat VERSION)

# VERSION, the release the checkout works toward, set to V, x.y.z, with
# every line a test holds to it: tools/version.sh writes the documents'
# start lines and the session fixtures' (docs/reviews/release.md's *The release*).
# The pages name the version text on their last line, and the next make doc
# writes them again, the toolchain's own code having been built anew.
version:
	@sh tools/version.sh "$(V)"

# The website, build/site/, from the release a tag names (docs/design/site.md
# *The generation*): the tag
# exported by git archive into build/site-source/, the toolchain built there
# and its pages written by make doc there, the checkout untouched, and the tag's own
# generator run over the export, writing build/site/ whole and refusing a
# site with a link that leads nowhere. Everything but the packages'
# manifest comes from the tag, so a tag that holds no site/ is refused.
# The version the pages name is the tag's VERSION; a page's date is its
# source's last commit at the tag, which the checkout's history gives.
# TAG may name any commit, HEAD among them, whose links to GitHub then
# name the commit itself.
#
# Where the export holds site/package.conf, HEAD's is written over it, so
# that a package's release reaches the site without a release of Ernest
# wherever the tag's ern takes it: each manifest of a form the tag's
# reader knows, naming no release later than the tag's, and make site
# stops at one that is not. Each package's release HEAD's names is
# downloaded by curl before the generator runs, since ern unpack reads no
# network (report §11.9), into the export's site/lib, where the export's
# ern unpack unpacks it; in each package ern build compiles its build
# anew, which ern doc reads as it stands, and ern doc writes its pages into
# build/projects/<project>/, a project being a package's repository on
# GitHub. The directory keeps its name so that make site still builds a tag
# whose generator reads the pages there.
# tools/downloads.ern writes a line for each release: its url, its
# archive's file, its package's name and its project. A tag whose site/
# holds no package.conf is built without the packages, whose pages its
# generator does not read.
SITE_ERN = $(CURDIR)/build/site-source/bin/ern
SITE_DOWNLOADS = build/site-source/build/downloads.txt
site:
	@test -n "$(TAG)" || { \
	  echo "make site TAG=v0.x.y: TAG names the release the site is built from"; exit 2; }
	@git rev-parse -q --verify "$(TAG)^{commit}" >/dev/null || { \
	  echo "make site: git knows no commit $(TAG)"; exit 2; }
	@git cat-file -e "$(TAG):site/templates" 2>/dev/null || { \
	  echo "make site: $(TAG) holds no site/, and the site's generator and its" \
	    "templates come from the tag the site is built from"; exit 2; }
	@rm -rf build/site-source && mkdir -p build/site-source
	@git archive "$(TAG)" | tar -x -C build/site-source
	@$(MAKE) -s -C build/site-source doc
	@if [ -f build/site-source/site/package.conf ]; then \
	  git show HEAD:site/package.conf > build/site-source/site/package.conf || exit 1; \
	  $(SITE_ERN) run build/site-source/build/tools/downloads.erc build/site-source \
	    > $(SITE_DOWNLOADS) || exit 1; \
	  mkdir -p build/site-source/site/lib || exit 1; \
	  while read -r url file name project; do \
	    curl -fsSL -o "build/site-source/site/lib/$$file" "$$url" || exit 1; \
	  done < $(SITE_DOWNLOADS); \
	  (cd build/site-source/site && $(SITE_ERN) unpack) || exit 1; \
	  while read -r url file name project; do \
	    (cd "build/site-source/site/lib/$$name" && $(SITE_ERN) build src && \
	     $(SITE_ERN) doc src --doc-root "$(CURDIR)/build/site-source/build/projects/$$project") \
	    || exit 1; \
	  done < $(SITE_DOWNLOADS); \
	fi
	@rm -rf build/site
	@named=$$(git rev-parse -q --verify "refs/tags/$(TAG)" >/dev/null && echo "$(TAG)" \
	  || git rev-parse "$(TAG)^{commit}") && \
	  build/site-source/bin/ern run build/site-source/build/tools/site.erc build/site-source \
	  build/site $$(cat build/site-source/VERSION) "$$named"

# The programs of the build written in Ernest, tools/, compiled into
# build/tools against the libraries they use: libs/markdown and libs/ansi,
# which the manual page is written with, libs/crypto, whose digest names
# the site's assets, libs/uri, which reads a link's fragment back, and
# libs/regex, whose patterns find a text's citations, a heading's number
# and a list item's start. The site's generator and the clones' and the
# words' listings reach the toolchain's lexer and the host's scanner
# through the tools' one helper, tools/ern_lexemes.erl, compiled to the
# root of the build, where `ern run` finds it on the load path (report
# §11.2).
tools: lib-ansi lib-markdown lib-crypto lib-uri lib-regex lib-json build/tools/ern_lexemes.beam
	@bin/ern build --verbose --build-root build/tools tools

build/tools/ern_lexemes.beam: tools/ern_lexemes.erl
	@mkdir -p $(@D)
	@erlc +debug_info +warn_missing_spec -Werror -o $(@D) $<

# Terminal.width's table in src/stdlib/terminal.ern, from the Unicode
# data of the version the host's grapheme segmentation follows: UC_SPEC is
# a directory holding EastAsianWidth.txt, emoji-data.txt and
# UnicodeData.txt, as OTP's source tree has in lib/stdlib/uc_spec. The
# table is written by tools/unicode_width.ern, built with the tools.
unicode: tools
	@test -n "$(UC_SPEC)" || { echo "UC_SPEC=dir is required"; exit 1; }
	@bin/ern run build/tools/unicode_width.erc $(UC_SPEC)

# The tests by area, in two runs. `make test` is
# the light run, for every commit: the applications' unit tests, the
# library's examples, the tests of the documents and the style, the
# site's generator over its fixture, and xref's calls.
# `make test-full` is every area, for the commit that closes an item and
# for a release. The light run and the full run's first phase run their
# jobs side by side, as many at once as the host has cores, each job's
# output together as it ends. One make runs each phase, since a make
# started with a -j of its own runs apart from the count, and takes `all`
# as made (-o), since the run made it before the phase. In the full run
# the unit tests run first, with the jobs that start no host: EUnit gives a
# test with no time of its own five seconds, which the load of the areas
# that start hosts would take from them. Make starts those jobs in the
# order given, so the longest come first. The areas that start hosts then
# run one after another, each whatever the one before it ended with: each
# runs its own tests side by side, as many at once as the host has
# schedulers (test/Makefile), which is what the host carries; run side by
# side, each with that many, the areas ran past what the host carries, and
# tests ran past their limits. In both runs the modules under test/ are
# compiled first, once, so that no two parts compile one module at once,
# as the documents' and the site's did where a test module had changed;
# one make runs the roots' tests, each waiting on its modules, so that they
# need no such step. A change runs its own area's target as it is worked on
# (docs/development.md, *Building*).
test: all
	@$(MAKE) -s -C test beams
	@$(MAKE) -s -j$(JOBS) -O -o all $(APP_JOBS) test-library test-docs test-site xref

test-full: all
	@$(MAKE) -s -C test beams
	@$(FULL_FIRST)
	@$(FULL_SECOND)

# make test-full's two phases, which make cover and make slowest run too.
FULL_FIRST = $(MAKE) -s -j$(JOBS) -O -o all test-guide $(EMACS_JOBS) $(APP_JOBS) test-library \
	  test-docs test-site test-grammar test-typed dialyzer xref
FULL_SECOND = $(MAKE) -s -j1 -k -o all test-shell test-site-shell $(PROGRAM_PARTS)

# The unit tests of the roots under src/, side by side, or of one with
# APP=checker. A library's shim's tests run under test-library. Each runs
# from the repository's root, with the runtime's tests on its path, since
# other roots' call their modules, ern_named and ern_waits among them.
APP_TESTS = $(patsubst %,test-app-%,$(notdir $(filter-out libs/%,$(TEST_ROOTS))))
SHIM_TESTS = $(patsubst %,test-app-%,$(notdir $(SHIM_TEST_ROOTS)))
ifdef APP
test-erl: all
	@$(MAKE) test-app-$(APP)
else
test-erl: all
	@$(MAKE) -s -j $(APP_TESTS)
endif

# AREA_RUN, the run's directory and its home, which test/Makefile shares.
include test/run.mk

# The tests of the root $(1), every $(2)nd from the $(3)th, bound to Mine,
# each module's found in its test directory, so that make test can run one
# root's in several hosts at once, and the host they run in. Each test runs
# alone (ern_eunit), so that one ended at its time limit ends no other and
# the next begins in the run's directory. A unit of the
# standard library, the shell or a library the shell is compiled against is
# loaded from its .erc by namespace (ern_code:ensure_loaded/1). The tests run
# in a directory and under a home of the run's own, test/run.mk's AREA_RUN.
UNIT_TESTS = Modules = [list_to_atom(filename:basename(File, ".beam")) \
	           || File <- lists:sort(filelib:wildcard("build/$(1)/test/*_tests.beam"))], \
	Mine = [Test || {Index, Test} <- lists:enumerate(0, ern_eunit:alone(Modules)), \
	                Index rem $(2) =:= $(3)]
UNIT_HOST = erl -noshell $(CODE_PATH) -pa $(CURDIR)/build/runtime/test \
	-pa $(CURDIR)/build/$(1) -pa $(CURDIR)/build/$(1)/test
RUN_UNIT_TESTS = @$(call AREA_RUN,test,$(call UNIT_HOST,$(1)) \
	  -eval '$(call UNIT_TESTS,$(1),$(2),$(3))$(comma) \
	  halt(case $(EUNIT_TEST)(Mine, []) of ok -> 0; _ -> 1 end).')

$(APP_TESTS) $(SHIM_TESTS): test-app-%: $$(call test_beams,$$(call root,$$*)) \
	  $$(call test_beams,runtime)
	$(call RUN_UNIT_TESTS,$(call root,$*),1,0)

# The emitter's, the runtime's and the command line's tests run programs and
# wait on them, so make test runs each in three hosts at once, every third
# test in each.
SPLIT_APPS = emitter runtime cli
APP_PARTS = $(foreach a,$(SPLIT_APPS),$(addprefix test-app-$(a)-,0 1 2))
APP_JOBS = $(APP_PARTS) $(filter-out $(SPLIT_APPS:%=test-app-%),$(APP_TESTS))

$(APP_PARTS): test-app-%: \
	  $$(call test_beams,$$(call root,$$(firstword $$(subst -, ,$$*)))) \
	  $$(call test_beams,runtime)
	$(call RUN_UNIT_TESTS,$(call root,$(firstword $(subst -, ,$*))),3,$(lastword $(subst -, ,$*)))

# The flake hunt, run by hand and in neither review: tools/flakes.ern runs
# the split suites' nine parts side by side, each in one host from the
# hunt's start to its end, round after round of the tests make test gives
# it (ern_flakes), beside LOOPS busy loops, until MINUTES have passed. Each
# test that does not pass goes to build/flakes/<part>.txt with what it
# wrote, and with the host's first cancel that ended a test's process
# where one came before it. What its host writes on standard error, its
# logger's reports among it, goes to build/flakes/<part>.err; the program
# removes the parts' own files there first, and nothing else. Each host's
# command is given to the program word by word, after a -- and the part's
# name.
FLAKES = build/flakes
FLAKE_PARTS = $(APP_PARTS:test-app-%=%)
# The busy loops stand in for the other jobs make test-full's first phase
# runs beside the nine parts, JOBS at once: the processors less the parts,
# and none where that leaves none.
LOOPS = $(shell n=$$(($(JOBS) - $(words $(FLAKE_PARTS)))); [ $$n -gt 0 ] && echo $$n || echo 0)
flake_root = $(call root,$(firstword $(subst -, ,$(1))))
FLAKE_HOST = -- $(1) $(call UNIT_HOST,$(call flake_root,$(1))) \
	  -kernel logger '[{handler, default, logger_std_h, \#{config => \#{type => standard_error}}}]' \
	  -eval '$(call UNIT_TESTS,$(call flake_root,$(1)),3,$(lastword $(subst -, ,$(1)))), \
	  halt(ern_flakes:hunt(Mine)).'

flakes:
	@case "$(MINUTES)" in ''|*[!0-9]*|0*) \
	  echo "make flakes: MINUTES=n, a positive whole number, is required" >&2; exit 2 ;; esac
	@$(MAKE) -s all $(foreach a,$(SPLIT_APPS),$(call test_beams,$(call root,$(a))))
	@bin/ern run build/tools/flakes.erc "$(MINUTES)" "$(LOOPS)" $(FLAKES) \
	  $(foreach p,$(FLAKE_PARTS),$(call FLAKE_HOST,$(p)))

# ern_named, by which a test calls a unit's function by its Ernest name, and
# ern_waits, with the rest of the runtime's tests' modules, which test/Makefile
# puts on the path of the tests that call them.
runtime-test-beams: $(call test_beams,runtime)

# The library's doc examples, the standard library's and the libraries',
# with the libraries' own tests and the tools', each a case `ern test` runs
# over the library's build or build/tools, an example a program of its own
# (report §11.2, Appendix E.0 shape rule 6): one line where every case
# passed and no case's process faulted, and all `ern test` wrote where one
# did not. The shims' tests run beside them.
test-library: all $(SHIM_TESTS)
	@out=$$(mktemp "$${TMPDIR:-/tmp}/ern_library_XXXXXX") || exit 1; \
	  bin/ern test build/stdlib > "$$out" 2>&1; stdlib=$$?; \
	  bin/ern test build/libs >> "$$out" 2>&1; libs=$$?; \
	  bin/ern test build/tools >> "$$out" 2>&1; tools=$$?; \
	  if [ $$stdlib -eq 0 ] && [ $$libs -eq 0 ] && [ $$tools -eq 0 ] \
	    && ! grep -q ' faulted: ' "$$out"; then \
	    echo "  All $$(grep -c ': passed$$' "$$out") cases of build/stdlib, build/libs and" \
	      "build/tools passed."; \
	    status=0; \
	  else cat "$$out"; status=1; fi; \
	  rm -f "$$out"; exit $$status

# The areas under test/: the programs in six parts, the documents and the
# style, the guide's examples, the grammar with the programs generated from
# it, the well-typed programs generated and run, and the shell with the
# terminal. The programs' parts are nodes on one machine, the manual pages,
# the installation with the release archive, the deployment guide run on
# nodes, the tour's programs and sessions run on nodes, and the example
# programs with the signals and the streams;
# test-programs runs them one after another, as the full run does.
# test-manual and test-install both write the manual pages under
# build/stdlib/man3, `ern doc --man` there and make install's `make manual`, so
# test-install runs after test-manual, always: alone it pays the pages'
# test, about 5 s, for a rule with no case.
PROGRAM_PARTS = test-nodes test-manual test-install test-deployment test-tour test-integration
test-programs:
	@$(MAKE) -s -j1 -k $(PROGRAM_PARTS)
test-integration: all
	@$(MAKE) -C test integration
test-nodes: all
	@$(MAKE) -C test nodes
test-deployment: all
	@$(MAKE) -C test deployment
test-tour: all
	@$(MAKE) -C test tour
test-manual: all
	@$(MAKE) -C test manual
test-install: all test-manual
	@$(MAKE) -C test install
# The documents' tests, and the site's below, read the pages make doc
# writes; the site's run its generator over an export of HEAD too, which
# holds no page, with the pages of the build copied in.
test-docs: doc
	@$(MAKE) -C test docs

# The prose paragraphs past about a hundred words, for their writer to read
# again when asked (docs/code_style.md, *Every language*); the style tests hold both at
# 150. comments lists the comment blocks of the Erlang and the Ernest the
# same way (docs/code_style.md), sentences each sentence of the tracked
# documents and of the module pages past 35 words (docs/writing.md), the
# report and the released notes of CHANGES.md left out, which the style
# tests hold at 45, and restated each run of 25 words or more a comment
# block shares with a section of the report, for the reviews' readers
# (docs/reviews/). All four
# are tools/words.ern, the job named first on its command line and a count
# of words after it, 100 where none is given, 35 for sentences and 25 for
# restated.
paragraphs: tools
	@bin/ern run build/tools/words.erc paragraphs
sentences: tools
	@bin/ern run build/tools/words.erc sentences
comments: tools
	@bin/ern run build/tools/words.erc comments
restated: tools
	@bin/ern run build/tools/words.erc restated
test-guide: all
	@$(MAKE) -C test guide
test-site: doc
	@$(MAKE) -C test site
test-site-shell: all
	@$(MAKE) -C test site-shell
# The site's client in a browser: outside make test and make test-full,
# a step of the release review (docs/reviews/release.md). It measures the
# repository's own homepage too, generated from the pages make doc writes.
test-browser: doc
	@$(MAKE) -C test browser
test-grammar: all
	@$(MAKE) -C test grammar
test-typed: all
	@$(MAKE) -C test typed
test-shell: all
	@$(MAKE) -C test shell

# The loads of docs/memory_checks.md, which a release runs (docs/reviews/release.md).
load: all
	@$(MAKE) -C test load

# The service manager's checks, which a release runs (docs/reviews/release.md).
service: all
	@$(MAKE) -C test service

# The benchmark, every part in order: what an Ernest operation costs beside
# the same operation in Erlang (test/bench/ern_bench.erl), every function of the
# library beside the host's (test/bench/ern_measure.erl), and the parts after them
# that test/Makefile names, each table compared with its last run and the
# release's.
bench: all
	@$(MAKE) -C test bench

# Each part of the benchmark alone, its tables alone compared: bench-core,
# bench-library and the rest, as test/Makefile's BENCH_PARTS names them.
# bench-machines runs the bench's two node parts across the machines of
# test/machines/machines.txt (the log's *The Machines*), and bench-pick the
# push's experiment across them (the log's *The Numbers Across Machines*),
# with MEASURING, PEERS, INTERVALS and RUNS as test/Makefile says, each
# machine checked against this checkout first; both are run by hand, on the
# user's machines.
bench-%: all
	@$(MAKE) -C test $@

# The last runs' tables kept as the release's, a table at a time, which every
# later run is compared with too; the release review runs it
# (docs/reviews/release.md), and so does a first run on a new machine.
bench-release:
	@$(MAKE) -C test bench-release

# The Emacs mode's tests (docs/design/emacs_mode.md). It is an editor and not
# part of the toolchain, so a machine without Emacs skips them, and so does
# one whose Emacs is older than the mode's floor, which
# editors/emacs/README.md states; they are the only tests `make test-full`
# will run and not have built. `format` runs `ern format`, so the toolchain
# is built first. EMACS names the Emacs to run them under: `make test-emacs
# EMACS=/opt/emacs-29/bin/emacs`, which fails where that Emacs is missing or
# older than the floor.
EMACS ?= emacs
EMACS_FLOOR = 29
EMACS_TESTS = flatten reindent format lint color editing half_typed
# typing.el costs the square of a file's length, so it runs in four parts,
# the largest files in different parts, the longest jobs first.
TYPING_PARTS = $(addprefix emacs-test-typing-,0 1 2 3)
EMACS_ALL = $(TYPING_PARTS) $(EMACS_TESTS:%=emacs-test-%)
# The tests themselves where the Emacs is there and not older than the
# floor, and otherwise test-emacs, which says why they do not run.
EMACS_JOBS = $(if $(shell v=$$($(EMACS) -Q -batch --eval '(princ emacs-major-version)' \
	  2>/dev/null) && [ "$$v" -ge $(EMACS_FLOOR) ] && echo yes),$(EMACS_ALL),test-emacs)
test-emacs: all
	@if ! command -v $(EMACS) >/dev/null 2>&1; then \
	  if [ "$(origin EMACS)" = file ]; then \
	    echo "  Emacs not installed; the mode's tests were skipped."; exit 0; fi; \
	  echo "  $(EMACS): no such Emacs"; exit 1; fi; \
	version=$$($(EMACS) -Q -batch --eval '(princ emacs-version)'); \
	if [ "$${version%%.*}" -lt $(EMACS_FLOOR) ]; then \
	  older="Emacs $$version is older than $(EMACS_FLOOR), which the mode needs"; \
	  if [ "$(origin EMACS)" = file ]; then \
	    echo "  $$older; the mode's tests were skipped."; exit 0; fi; \
	  echo "  $$older."; exit 1; fi; \
	$(MAKE) -s -j $(EMACS_ALL)

# One Emacs test, each in an Emacs of its own, so they run side by side.
# Each ends its Emacs itself, with its verdict, since a batch Emacs
# visits every file left on its command line once the test has loaded.
$(EMACS_TESTS:%=emacs-test-%): emacs-test-%:
	@cd editors/emacs && $(EMACS) -Q -batch -l test/$*.el $(EMACS_CORPUS)

$(TYPING_PARTS): emacs-test-typing-%:
	@cd editors/emacs && PARTS=4 PART=$* $(EMACS) -Q -batch -l test/typing.el $(EMACS_CORPUS)

clean:
	@$(MAKE) -C test $@
	@# every build product is under build/, which make writes again, but a
	@# compiled module beside its source and a crash dump, which a run writes
	@# where it runs, and which the find removes wherever they are
	@rm -rf build
	@find . -path ./build -prune -o \( -name '*.erc' -o -name 'erl_crash.dump' \) -type f -print0 \
	  | xargs -0 rm -f

# Rewrite test/fixtures/emitted/*.erl, the Erlang source the compiler emits for
# every program of test/fixtures/programs/ and services, after an intended change
# to the emitter.
golden: all $(call test_beams,toolchain/emitter) $(call test_beams,runtime)
	@erl -noshell $(CODE_PATH) -pa $(CURDIR)/build/runtime/test \
	  -pa $(CURDIR)/build/toolchain/emitter/test \
	  -eval 'ern_emitter_tests:write_golden(), halt().'

# Each unit of the standard library, the shell and the libraries, its .erc,
# linked into build/units under its module's name, `ern@` and its path with
# `@` for `/` (report §11.1), since Dialyzer and xref read a module only
# from a file whose name ends in .beam.
UNITS = build/units
units: all
	@rm -rf $(UNITS) && mkdir -p $(UNITS)
	@for d in build/stdlib build/shell build/libs/*; do (cd $$d && find . -name '*.erc') \
	  | while read -r f; do m=$${f#./}; \
	    ln -s $(CURDIR)/$$d/$$m $(UNITS)/ern@$$(echo $${m%.erc} | tr / @).beam; done; done

# Dialyzer over the toolchain's Erlang, which holds no test, and over the
# units of the standard library, the shell and the libraries
# (docs/reviews/release.md). The table of the host's applications the
# toolchain calls is built once, into build/dialyzer.plt, and Dialyzer
# checks it against the host at each run. A function one of those
# applications calls in another the table does not hold, os_mon's alarms
# in sasl, is the host's and not the toolchain's, and is not said as the
# table is built, where it ended the first run with status 2. Beside its
# own warnings, Dialyzer says where a spec admits a return the code never
# gives, and where a function ends only by raising without a spec that
# says so.
DIALYZER_APPS = erts kernel stdlib compiler syntax_tools crypto public_key asn1 parsetools \
		os_mon ssl
dialyzer: units
	@test -f build/dialyzer.plt || dialyzer --build_plt -Wno_unknown \
	  --output_plt build/dialyzer.plt --apps $(DIALYZER_APPS)
	@dialyzer --plt build/dialyzer.plt -Wextra_return -Werror_handling \
	  $(ROOT_BEAMS) $(SHIM_BEAMS) $(UNITS)/*.beam

# The helper in C under Clang's static analyzer and under the address and
# undefined-behavior sanitizers (docs/reviews/release.md): the analyzer
# over its source, which must say nothing; then the helper built with the
# sanitizers where make builds it, the runtime's tests and the programs'
# run with it, each sanitizer writing what it finds into build/sanitize,
# and the helper built again as make builds it, whatever the tests did. It
# passes where nothing was written. Without clang it says so and stops
# with the status 2, as test-browser does without Chrome.
SANITIZE = $(abspath build/sanitize)
sanitize: all
	@command -v clang > /dev/null || { echo "make sanitize: no clang found; the helper's" \
	  "analysis and its sanitizers run under it"; exit 2; }
	@found=$$(clang --analyze -Xclang -analyzer-output=text -std=c99 -o /dev/null \
	  src/runtime/c_src/ern_exec.c 2>&1); test -z "$$found" || { echo "$$found"; exit 1; }
	@rm -rf $(SANITIZE) && mkdir -p $(SANITIZE)
	@trap 'rm -f $(EXEC); $(MAKE) -s $(EXEC)' EXIT; \
	  clang -std=c99 -pedantic -g -O1 -fno-omit-frame-pointer -fsanitize=address,undefined \
	    -fno-sanitize-recover=undefined -o $(EXEC) src/runtime/c_src/ern_exec.c && \
	  export ASAN_OPTIONS=log_path=$(SANITIZE)/address \
	    UBSAN_OPTIONS=log_path=$(SANITIZE)/undefined:print_stacktrace=1 && \
	  $(MAKE) -s test-erl APP=runtime && $(MAKE) -s test-programs
	@if [ -n "$$(ls $(SANITIZE))" ]; then cat $(SANITIZE)/*; exit 1; fi

# The code Dialyzer reads, held by the host's xref (test/ern_xref_tests.erl):
# each call names a function that exists and goes down the applications'
# order, and each export of the toolchain's own is called, the roots' tests,
# compiled first, read among its callers.
xref: units $(patsubst src/%.erl,build/%.beam,$(UNIT_TEST_SOURCES))
	@$(MAKE) -s -C test xref

# Rewrite the outputs of docs/diagnostics.md, the catalog of the front
# end's errors, from what the compiler prints, after a change to a message
# that is meant.
diagnostics: all
	@$(MAKE) -s -C test diagnostics

# Rewrite test/fixtures/site/expected/, the pages the site's generator
# writes from its fixture, after an intended change to the look or to the
# generation; test-site holds them.
site-expected: all
	@$(MAKE) -s -C test site-expected

# Rewrite site/unrunnable.md, the blocks the site's pages offer the shell
# that a bare shell cannot run, which the generator gives Copy alone, after
# a change to the documents that is meant; test-site-shell holds it.
site-unrunnable: all
	@$(MAKE) -s -C test site-unrunnable

# Rewrite the contents lists of the report and the guide from their headings;
# a test in test/ fails while one differs.
contents:
	@$(MAKE) -s -C test contents

# Every Ernest source laid out, and the Ernest blocks of the guide and the
# report (report §11.6); `make test` fails while one is not.
format: all
	@bin/ern format $(ERNEST_SOURCES)
	@$(MAKE) -s -C test format

# The sources whose citations make sections and make coverage count: every
# test module of Erlang, whose test functions each carry a `%% report §x.y`
# line, and the standard library and the libraries, whose Ernest tests carry
# a `// report Appendix G.n` one.
CITING_SOURCES = $(UNIT_TEST_SOURCES) test/*.erl src/stdlib/*.ern src/libs/*/*.ern

# Report sections no test cites: every numbered section
# and every appendix, a chapter cited through its sections, and none whose heading says
# it is unused, a number kept for a section that went.
sections:
	@grep -hE '^#{2,3} ' report/*.md | grep -v ' Unused$$' | \
	  grep -oE '^#{2,3} ([0-9]+(\.[0-9]+)?\.? |Appendix [A-Z](\.[0-9]+)?\.)' | \
	  sed -E 's/^#+ //; s/\.? $$//; s/\.$$//; s/^([0-9])/§\1/' | \
	  while read -r s; do p=$$(printf '%s' "$$s" | sed 's/\./\\./g'); \
	    grep -ohE "(guide )?$$p\b" $(CITING_SOURCES) | \
	    grep -qv '^guide' || echo "$$s"; done

# Every report section with the number of tests citing it and its length in
# words, thinnest first: few citations on a long section is where a rule can
# hide untested. A heuristic, not a proof. A section is a numbered heading,
# a chapter's `## 7.` with its words before its first section, or an
# appendix or one of its sections, which a citation names `Appendix E.17` or
# `E.17`; a part under a level-four heading, §11.2's, is counted with its
# section, and a citation counts for the section it names alone. CITED is a
# citation, the guide's among them, which is left out. A doc block's line,
# `///`, is dropped before the count: its citation is the documentation's,
# and no test citing the section.
CITED = (guide )?§[0-9]+(\.[0-9]+)?|Appendix [A-Z](\.[0-9]+)?|(^|[^A-Za-z0-9.])[A-Z]\.[0-9]+
coverage:
	@cited=$$(cat $(CITING_SOURCES) | grep -vE '^[[:space:]]*///' | grep -oE '$(CITED)' | \
	  grep -v '^guide' | \
	  sed -E 's/^[^A-Z§]//; s/^([A-Z]\.)/Appendix \1/'); \
	awk '/^#{2,3} .* Unused$$/ { s = ""; next } \
	      /^#{2,3} [0-9]+(\.[0-9]+)?\.? / { s = "§" $$2; sub(/\.$$/, "", s); w[s] += 0; next } \
	      /^#{2,3} Appendix [A-Z](\.[0-9]+)?\. / { \
	        s = "Appendix " $$3; sub(/\.$$/, "", s); w[s] += 0; next } \
	      /^#### [0-9]+\.[0-9]+\.[0-9]+ / && s == "" { s = "§" $$2; sub(/\.[0-9]+$$/, "", s) } \
	      /^####/ { if (s != "") w[s] += NF; next } \
	      /^#/ { s = ""; next } \
	      s != "" { w[s] += NF } END { for (s in w) print w[s], s }' report/*.md | \
	  while read w s; do \
	    c=$$(printf '%s\n' "$$cited" | grep -cxF "$$s"); \
	    printf '%3d cites %5d words  %s\n' $$c $$w "$$s"; done | sort -k1,1n -k3,3nr

# The listings a review's readers start from (docs/reviews/full.md,
# release.md), each printing lines and failing nothing. cover and slowest
# run make test-full's two phases with each host's EUnit run through
# ern_recorder (src/runtime/test), which records the lines the toolchain's
# own Erlang ran or each test's time into the listing's directory, beside
# what the phases printed, test-full.txt. Each phase runs whole, -k, and the
# second whatever the first ended with, so that every host records; the
# listing names each EUnit test and each target that failed, and reads what
# the hosts recorded.
# sizes lists each module's lines now and at the last two tags, and clones
# the code repeated. The documents' five, tools/documents.ern, read the
# report, the guide and the tour: lengths the words of each section of the
# guide and the tour, citations each report section with the places that
# cite it, terms each glossary term's count in each, unchecked each fenced
# block no test's record under build/checked/ names, which the tests that
# check blocks write as they run, and edits each section by the commits
# that changed it.
COVER = $(CURDIR)/build/cover
SLOWEST = $(CURDIR)/build/slowest
RECORDED = { $(MAKE) -s -C test beams && { $(FULL_FIRST) -k EUNIT_TEST=ern_recorder:test; \
	  first=$$?; $(FULL_SECOND) EUNIT_TEST=ern_recorder:test && [ $$first = 0 ]; }; } \
	  > $(2)/test-full.txt 2>&1 || { echo "make $(1): what failed of make test-full," \
	    "as $(2)/test-full.txt says; the listing reads what was recorded:"; \
	  grep -E '\.\.\.\*(failed|timed out)\*|^make(\[[0-9]+\])?: \*\*\* ' \
	    $(2)/test-full.txt | sed 's/^/  /'; echo; }
cover: all $(call test_beams,runtime)
	@rm -rf $(COVER) && mkdir -p $(COVER)/runs
	@erl -noshell $(CODE_PATH) -pa $(CURDIR)/build/runtime/test \
	  -eval 'ern_recorder:covered("$(COVER)"), halt().'
	@export ERN_COVER_DIR=$(COVER); $(call RECORDED,cover,$(COVER))
	@erl -noshell $(CODE_PATH) -pa $(CURDIR)/build/runtime/test \
	  -eval 'ern_recorder:uncovered("$(COVER)"), halt().'
slowest: all tools $(call test_beams,runtime)
	@rm -rf $(SLOWEST) && mkdir -p $(SLOWEST)
	@export ERN_TIMES_DIR=$(SLOWEST); $(call RECORDED,slowest,$(SLOWEST))
	@bin/ern run build/tools/slowest.erc $(SLOWEST)
sizes: tools
	@bin/ern run build/tools/sizes.erc
clones: tools
	@bin/ern run build/tools/clones.erc
lengths citations terms unchecked edits: tools
	@bin/ern run build/tools/documents.erc $@

# Emacs backup (foo~), auto-save (#foo#), and lock (.#foo) files, anywhere.
clean-emacs:
	find . -path ./.git -prune -o \( -name '*~' -o -name '#*#' -o -name '.#*' \) -print0 \
	  | xargs -0 rm -f

EMACS_CORPUS = $(ERNEST_SOURCES:%=../../%)

.PHONY: all beams stdlib libs $(LIB_BUILDS) shell tools manual $(MANUALS) FORCE \
        $(PAGES) \
        test test-full test-erl \
        test-programs $(PROGRAM_PARTS) test-library test-docs test-guide test-site test-grammar \
        test-typed test-shell test-site-shell test-browser \
        load service bench bench-release \
        test-emacs $(APP_TESTS) $(SHIM_TESTS) $(APP_PARTS) runtime-test-beams $(EMACS_ALL) \
        clean clean-emacs \
        sections coverage golden xref contents site-expected site-unrunnable format doc install \
        uninstall release \
        version site \
        unicode flakes \
        paragraphs sentences comments restated cover slowest sizes clones lengths citations terms \
        unchecked edits \
        dialyzer units sanitize diagnostics
