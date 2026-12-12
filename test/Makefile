# The tests that span the applications, by area: the programs in six parts
# (the example programs, the signals and the streams, ern_integration_tests,
# with the measuring machine's reach over every function, ern_measure_tests,
# and the bench's comparison of a run with the last and the release's,
# ern_last_run_tests; nodes on one machine, ern_nodes_tests and
# ern_machine_tests; the deployment guide run on them, ern_deployment_tests;
# the tour run on them, ern_tour_tests; the manual pages, ern_manual_tests;
# and the installation and the release, ern_install_tests), the documents,
# the style and the harness's own steps, the calls xref reads, the guide's
# examples, the site's generator over its fixture, the grammar with the
# programs generated from it and §2's lexical rules with the tokens
# generated from them, the well-typed programs generated and run, and
# the shell and the terminal, driven through the pseudo-terminal harness,
# the Ernest program fixtures/pty/pty.ern over Os.startTerminal, which the
# pty target builds and ern_pty runs. Each area runs in a directory and
# under a home of the run's own, run.mk's AREA_RUN. Beside them, the loads,
# the service manager's checks and the bench, which a release runs, and the
# targets that write the catalog, the contents lists, the layout and the
# site's expected pages anew.

EBIN = ebin
# -I finds a header of the toolchain's or the runtime's by -include_lib, with
# no application on a code path.
ERLC_FLAGS = +debug_info -Werror -I ../src -I ../src/toolchain

# The toolchain on a host's code path, as bin/ern gives it (tools/code_path.sh),
# and the modules of the runtime's tests that the tests here call,
# ern_helpers, ern_named and ern_waits.
CODE_PATH := $(shell sh ../tools/code_path.sh ..) -pa ../build/runtime/test

# The suites by area: each area has a target of its own, which the
# repository's Makefile runs as `make test-<area>`, alone for a change that
# touches the area and side by side with the others under `make test-full`.
INTEGRATION = ern_integration_tests
# a launch of its own, which shares no host with the programs' runs
MEASURE = ern_measure_tests
# the bench's comparison of a run with the last and the release's, which
# starts nothing
LAST_RUN_TESTS = ern_last_run_tests
NODES = ern_nodes_tests ern_machine_tests
DEPLOYMENT = ern_deployment_tests
TOUR = ern_tour_tests
MANUAL = ern_manual_tests
INSTALL = ern_install_tests
DOCS = ern_docs_tests ern_style_tests ern_harness_tests
XREF = ern_xref_tests
GUIDE = ern_guide_tests
SITE = ern_site_tests
SITE_SHELL = ern_site_shell_tests
BROWSER = ern_browser_tests
GRAMMAR = ern_grammar_tests ern_grammar_programs_tests ern_lexical_tests
TYPED = ern_typed_programs_tests
SHELL_TESTS = ern_terminal_tests ern_shell_tests
BEAMS = $(patsubst %,$(EBIN)/%.beam,$(INTEGRATION) $(MEASURE) $(LAST_RUN_TESTS) $(NODES) \
	  $(DEPLOYMENT) $(TOUR) $(MANUAL) $(INSTALL) $(DOCS) $(XREF) $(GUIDE) $(SITE) $(SITE_SHELL) \
	  $(BROWSER) $(GRAMMAR) ern_grammar \
	  $(TYPED) \
	  $(SHELL_TESTS) ern_harness ern_pty ern_repository ern_measure) $(ALONE) $(HELPERS) $(WAITS)

# ern_eunit, by which EUNIT_ALONE runs each test alone and EUNIT_SIDE_BY_SIDE
# its tests side by side, ern_helpers, the tests' shared helpers, by which
# a test records the documents' blocks it checks (tools/documents.ern)
# among them, and ern_waits, the tests' shared waits, modules of the
# runtime's tests, each compiled by the repository's one rule where its
# source is newer.
ALONE = ../build/runtime/test/ern_eunit.beam
HELPERS = ../build/runtime/test/ern_helpers.beam
WAITS = ../build/runtime/test/ern_waits.beam
$(ALONE) $(HELPERS) $(WAITS): ../build/runtime/test/%.beam: ../src/runtime/test/%.erl ../VERSION
	@$(MAKE) -s -C .. build/runtime/test/$*.beam

# A host with the toolchain and the modules here on its code path, which
# reads no input: the loads' runs and the bench's.
HOST = erl -noinput $(CODE_PATH) -pa $(EBIN)

# Run the EUnit modules $(1), with the toolchain on the code path, each
# test alone (ern_eunit), so that one ended at its time limit ends no other
# and the next begins in the run's directory. Not EUNIT, EUnit's own
# variable of the environment, which make would pass the host with this
# value where the environment sets it.
EUNIT_ALONE = erl -noshell $(CODE_PATH) -pa $(EBIN) -eval \
	  'halt(case $(EUNIT_TEST)(ern_eunit:alone([$(subst $(space),$(comma) ,$(strip $(1)))])) of \
	  ok -> 0; _ -> 1 end).'
space := $(subst ,, )

# The same, the modules side by side and each module's tests side by side,
# as many at once as the host has schedulers, for the areas whose tests each
# start a host of their own: each test alone, a generator's each in a
# process of its own, and the next in its module's order begun as soon as
# one has ended (ern_eunit:side_by_side/2).
EUNIT_SIDE_BY_SIDE = erl -noshell $(CODE_PATH) -pa $(EBIN) \
	  -eval 'N = erlang:system_info(schedulers_online), \
	  Ms = [$(subst $(space),$(comma) ,$(strip $(1)))], \
	  Tests = [ern_eunit:side_by_side(N, ern_eunit:alone([M])) || M <- Ms], \
	  halt(case $(EUNIT_TEST)({inparallel, Tests}) of ok -> 0; _ -> 1 end).'

# The test modules and the build directory, which make test-full readies
# before it runs the areas side by side.
beams: $(BEAMS) prepare machines pty

# ern_named, by which a test calls a unit's function by its Ernest name, is
# a module of the runtime's tests (src/runtime/test); the measure and the
# typed programs call it too, so their targets build the runtime's tests.
named:
	@$(MAKE) -s -C .. runtime-test-beams

# AREA_RUN, the run's directory and its home, which the repository's Makefile
# shares.
include run.mk

# The modules $(2), each one's tests side by side, in an area's run for
# the part $(1), whose tests start their nodes in the run's directory: each
# whose ernest.pid is still there when the tests end is stopped before the
# directory goes (report §11.2), so that a test that failed or ran out of
# time before it stopped its nodes leaves none running.
NODES_RUN = $(call AREA_RUN,$(1),$(call EUNIT_SIDE_BY_SIDE,$(2)),$(NODES_STOPPED))
NODES_STOPPED = for pid in $$(find "$$dir" -name ernest.pid); do \
	  ../bin/ern stop --config-dir "$$(dirname "$$pid")" > /dev/null 2>&1; done;

# The programs' six parts. The example programs and the test programs, the
# signals and the streams, with the programs `measured` builds, the
# measuring machine's reach over every function, and the bench's comparison
# of a run with the last and the release's.
integration: $(BEAMS) prepare measured named
	@$(call NODES_RUN,integration,$(INTEGRATION))
	@$(call AREA_RUN,measure,$(call EUNIT_ALONE,$(MEASURE) $(LAST_RUN_TESTS)))

# Nodes on one machine, with the machines' tools ern_machine_tests tests.
# A test of a full table takes its certificate from the runtime's tests
# (ern_tcp_tests:pki/0), so the target builds them.
nodes: $(BEAMS) prepare machines pty named
	@$(call NODES_RUN,nodes,$(NODES))

# The deployment guide run on nodes, through the harness, ern_harness.
deployment: $(BEAMS) prepare
	@$(call NODES_RUN,deployment,$(DEPLOYMENT))

# The tour's programs and sessions, tour/1/ to tour/8/, its shell started
# with --config-dir beside two bare nodes, through the harness, ern_harness.
tour: $(BEAMS) prepare
	@$(call NODES_RUN,tour,$(TOUR))

# The manual pages and the installation start no node with --config-dir.
# Both write the manual pages under ../build/stdlib, `ern doc --man` there
# and make install's `make manual`, so the two never run at once (the
# repository's Makefile, test-install).
manual: $(BEAMS) prepare
	@$(call AREA_RUN,manual,$(call EUNIT_ALONE,$(MANUAL)))

install: $(BEAMS) prepare
	@$(call AREA_RUN,install,$(call EUNIT_ALONE,$(INSTALL)))

# The bench's parts, in the order `bench` runs them, and their harnesses:
# core's ern_bench, library's ern_measure and each other part's
# ern_<part>_costs, with the harness the parts share, ern_costs, and the
# memory of their runs, ern_last_run.
BENCH_PARTS = core library nodes code spawn restarting burst foreign call rules language programs
BENCH_BEAMS = $(patsubst %,$(EBIN)/%.beam,ern_bench ern_measure ern_costs ern_last_run \
	  $(patsubst %,ern_%_costs,$(filter-out core library,$(BENCH_PARTS))))

# The load programs, the benchmark and the service checks' program, which
# `load`, `bench` and `service` run and no test does, are built with the
# programs, and their harnesses compiled, so that a change that breaks one
# is seen by `make test-full`.
measured: prepare $(EBIN)/ern_load.beam $(BENCH_BEAMS) $(EBIN)/ern_service_tests.beam \
	  $(EBIN)/ern_harness.beam $(EBIN)/ern_pick_costs.beam benched
	@mkdir -p build/load build/service
	@for p in $(LOADS); do \
	  ../bin/ern build --verbose --source-root fixtures/load --build-root build/load \
	    fixtures/load/$$p.ern || exit 1; done
	@../bin/ern build --verbose --source-root fixtures/service --build-root build/service \
	  fixtures/service/service.ern

# What the bench's parts run beside their harnesses: the programs under
# fixtures/bench/, built; the probes the nodes of the code part and of
# bench-pick load, ern_waits among them, and the Erlang twins of the
# language's part and the programs' part, each compiled where its source
# is newer; and the machines' tools the node parts call.
BENCH_PROBES = $(patsubst fixtures/bench/%.erl,build/bench/probe/%.beam, \
	  $(wildcard fixtures/bench/ern_*_probe.erl))
BENCH_TWINS = $(patsubst fixtures/bench/%.erl,build/bench/twins/%.beam, \
	  $(wildcard fixtures/bench/ern_*_twin.erl))
benched: prepare $(BENCH_PROBES) build/bench/probe/ern_waits.beam $(BENCH_TWINS) machines
	@../bin/ern build --verbose --build-root build/bench fixtures/bench

build/bench/probe/%.beam: fixtures/bench/%.erl
	@mkdir -p $(@D)
	@erlc $(ERLC_FLAGS) -o $(@D) $<

# ern_waits, the tests' shared waits, beside the probes: bench-pick's
# measuring program waits through it for its peers' tellings.
build/bench/probe/ern_waits.beam: $(WAITS)
	@mkdir -p $(@D)
	@cp $< $@

build/bench/twins/%.beam: fixtures/bench/%.erl
	@mkdir -p $(@D)
	@erlc $(ERLC_FLAGS) -o $(@D) $<

docs: $(BEAMS)
	@$(call AREA_RUN,docs,$(call EUNIT_ALONE,$(DOCS)))

# The calls of the toolchain's own Erlang, the shims and the units, which
# the repository's `make units` links under ../build/units before its
# `make xref` runs these, with every module here compiled, the bench's and
# the loads' harnesses among them, since xref reads each as a caller of the
# toolchain's exports.
xref: $(BEAMS) $(patsubst %.erl,$(EBIN)/%.beam,$(notdir $(wildcard *.erl bench/*.erl)))
	@$(call AREA_RUN,xref,$(call EUNIT_ALONE,$(XREF)))

guide: $(BEAMS) prepare
	@$(call AREA_RUN,guide,$(call EUNIT_ALONE,$(GUIDE)))

# The site's generator, built by `make` into ../build/tools, run over the
# fixture's tree under build/site, which starts no node with --config-dir.
site: $(BEAMS) prepare
	@$(call AREA_RUN,site,$(call EUNIT_ALONE,$(SITE)))

# The blocks the site offers the shell, each pasted into a bare `ern
# shell` through the pseudo-terminal harness, and site/unrunnable.md held
# to those it cannot run.
site-shell: $(BEAMS) prepare pty
	@$(call AREA_RUN,site_shell,$(call EUNIT_ALONE,$(SITE_SHELL)))

# The site's client in a headless Chrome over its DevTools protocol, the
# fixture's pages served by OTP's httpd with a stub of the server's client;
# it says so and stops where no Chrome is found.
browser: $(BEAMS) prepare
	@$(call AREA_RUN,browser,erl -noshell $(CODE_PATH) -pa $(EBIN) \
	    -eval 'ern_browser_tests:run().')

# Appendix A read as data, and the programs generated from it, whose seed
# ERN_SEED gives again.
grammar: $(BEAMS)
	@$(call AREA_RUN,grammar,$(call EUNIT_ALONE,$(GRAMMAR)))

# Well-typed programs generated, checked, compiled and run in one host,
# whose seed ERN_SEED gives again. Core dumps are on, so that a fault of
# the host leaves its core in this directory.
typed: $(BEAMS) named
	@ulimit -c unlimited; $(call AREA_RUN,typed,$(call EUNIT_ALONE,$(TYPED)))

# The shell's sessions and the terminal's keys, through the pseudo-terminal
# harness, each module's tests side by side.
shell: $(BEAMS) prepare pty
	@$(call AREA_RUN,shell,$(call EUNIT_SIDE_BY_SIDE,$(SHELL_TESTS)))

# The programs compiled here stay between runs: ern build recompiles what a
# changed compiler changes (report §11.1).
prepare:
	@mkdir -p build

# The pseudo-terminal harness, built once a target before the tests that
# run it (ern_pty:run/3); a build that finds nothing changed does nothing
# (report §11.1).
pty: prepare
	@../bin/ern build --source-root fixtures/pty --build-root build/pty fixtures/pty/pty.ern

diagnostics: $(EBIN)/ern_guide_tests.beam $(EBIN)/ern_pty.beam
	erl -noshell $(CODE_PATH) -pa $(EBIN) -eval \
	  'ern_guide_tests:write_diagnostics(), halt().'

contents: $(EBIN)/ern_docs_tests.beam
	erl -noshell -pa $(EBIN) -eval 'ern_docs_tests:write_contents(), halt().'

site-expected: $(BEAMS) prepare
	erl -noshell $(CODE_PATH) -pa $(EBIN) -eval 'ern_site_tests:write_expected(), halt().'

site-unrunnable: $(BEAMS) prepare pty
	@$(call AREA_RUN,site_shell,erl -noshell $(CODE_PATH) -pa $(EBIN) \
	    -eval 'ern_site_shell_tests:write_unrunnable()$(comma) halt().')

format: $(EBIN)/ern_style_tests.beam
	erl -noshell $(CODE_PATH) -pa $(EBIN) -eval 'ern_style_tests:write_formatted(), halt().'

# The load programs under fixtures/load/ and the shell under a long
# session, each in a node of its own, as docs/memory_checks.md says; not part of
# `make test-full`, and run before every release (docs/reviews/release.md).
# Each prints its samples and whether it stayed flat, into build/load/ as
# well.
LOADS = processes supervisors sockets programs files alarms
load: $(EBIN)/ern_load.beam measured named
	@mkdir -p build/load/home
	@$(HOST) -eval 'ern_load:main(["inputs", "build/load/shell.in"])'
	@status=0; \
	for p in $(LOADS); do $(HOST) -eval "ern_load:main([\"$$p\"])" 2>/dev/null || status=1; done; \
	HOME=$(abspath build/load/home) $(HOST) \
	  -eval 'ern_load:main(["shell"])' < build/load/shell.in > build/load/shell.out 2>&1 \
	  || status=1; \
	cat build/load/shell.txt; exit $$status

# The service manager's checks: the program of fixtures/service/ run under
# the user's systemd on Linux and launchd on macOS (ern_service_tests.erl);
# not part of `make test-full`, which a host without a service manager runs
# too, and run before every release (docs/reviews/release.md).
service: measured $(ALONE)
	$(call EUNIT_ALONE,ern_service_tests)

# The benchmark, in parts, each run alone by a target of its own,
# bench-<part>, in this order by `bench`.
# core: fixtures/bench/bench.ern built and run as a user runs a program,
# and its times printed beside the same operations in Erlang by ern_bench,
# in build/bench/bench.txt, the modules it read and the faults its raises
# measure reported into build/bench/faults.txt.
# library: every function of the library measured against the host's by
# ern_measure, its whole table in build/bench/library.txt.
# nodes and code: the costs between two nodes, ern_nodes_costs, and those
# of code that crosses, ern_code_costs, on nodes it starts, in
# build/bench/nodes.txt and code.txt.
# spawn: a spawn, a spawnMonitored and a monitor beside the host's, on
# every scheduler and on one, ern_spawn_costs, in build/bench/spawn.txt,
# spawn_monitored.txt and monitor.txt.
# restarting: entering restarting beside the host's try,
# ern_restarting_costs, in build/bench/restarting.txt.
# burst: four bursts against their size, and a call's wait and a sleep's
# against the messages waiting, ern_burst_costs, in build/bench/burst.txt.
# foreign: the pieces of a foreign call, and the host's call, the foreign
# fn and the look's key by one process, by eight at once and by one on each
# of the host's schedulers, ern_foreign_costs, in build/bench/foreign.txt.
# call: the pieces of a call with one caller, eight pairs, eight callers of
# one callee, and those two again at the host's schedulers, ern_call_costs,
# in build/bench/call.txt.
# rules: the rows the cost rules ask for that no other part has, a
# top-level let's read, a timed receive, a message to a system process, a
# bare launch and an input at the shell's prompt, ern_rules_costs, in
# build/bench/rules.txt.
# language: each construct the compiler writes code for beside the plain
# Erlang for the same thing, ern_language_costs, in
# build/bench/language.txt.
# programs: three programs written twice, in Ernest and in Erlang by hand,
# ern_programs_costs, in build/bench/programs.txt, the Erlang twins of the
# three under fixtures/bench/ and compiled into build/bench/twins/.
# The memory is kept a table at a time, ern_last_run. As a run begins,
# each of its tables the run before wrote moves to build/bench/last/, in
# place of the one there, and the rest of last/ stays; at its end every
# row of its tables that moved by more than a fifth against last/, and
# against the release's run that bench-release keeps in
# build/bench/release/, is named in build/bench/moved.txt, the last run's
# comparison, the whole's or a part's, with the rows on either side that
# match none of the other's: a table with a ratio by its ratios, any other
# by its numbers. A part that failed leaves no table, so the next run is
# compared with the one before it. Every table is compared but
# the library's, whose numbers are each the fastest of three timings of a
# millisecond, its ratios to the host's among them, and move by more than
# a fifth from run to run with nothing changed (the log's *`make bench`
# Read Against the Cost Rules*, *The Sitting on §8.6's Bookkeeping*), so
# bench-library keeps and compares nothing. `bench` runs every part and
# compares every table. Not part of `make test-full`, since it measures
# and asserts nothing.
COMPARED_PARTS = $(filter-out library,$(BENCH_PARTS))
BENCH_TABLES = $(foreach Part,$(COMPARED_PARTS),$(TABLES_$(Part)))
BENCH_RUN = $(HOST) -eval
# The memory of the runs, ern_last_run's step $(1), keep, release or
# compare, over the tables $(2).
LAST_RUN = $(BENCH_RUN) \
	  'ern_last_run:main(["$(1)", "build/bench"$(foreach Table,$(2),$(comma) "$(Table)")])'
# A part that prints its table, which goes to build/bench/$(2) and is
# printed, whatever the part's outcome, and is removed where the part
# failed, a table it did not finish.
PRINTED = $(BENCH_RUN) '$(1)' > build/bench/$(2); status=$$?; cat build/bench/$(2); \
	  [ $$status = 0 ] || rm build/bench/$(2); exit $$status
# A part, ern_$(1)_costs, that writes its tables in build/bench/.
COSTS = @$(BENCH_RUN) 'ern_$(1)_costs:main(["build/bench"])'

# Each part's tables, those the comparison reads, and its run.
TABLES_core = bench.txt
define RUN_core
@../bin/ern run --verbose build/bench/bench.erc > build/bench/ernest.txt \
  2> build/bench/faults.txt || { tail -20 build/bench/faults.txt >&2; exit 1; }
@$(call PRINTED,ern_bench:main(["build/bench/ernest.txt"]),bench.txt)
endef
RUN_library = @$(BENCH_RUN) 'ern_measure:main(["build/bench/library.txt"])'
TABLES_nodes = nodes.txt
RUN_nodes = @$(call PRINTED,ern_nodes_costs:main(["build/bench/nodes"]),nodes.txt)
TABLES_code = code.txt
RUN_code = @$(call PRINTED,ern_code_costs:main(["build/bench/code"]),code.txt)
TABLES_spawn = spawn.txt spawn_monitored.txt monitor.txt
RUN_spawn = $(call COSTS,spawn)
TABLES_restarting = restarting.txt
RUN_restarting = $(call COSTS,restarting)
TABLES_burst = burst.txt
RUN_burst = $(call COSTS,burst)
TABLES_foreign = foreign.txt
RUN_foreign = $(call COSTS,foreign)
TABLES_call = call.txt
RUN_call = $(call COSTS,call)
TABLES_rules = rules.txt
RUN_rules = $(call COSTS,rules)
TABLES_language = language.txt
RUN_language = $(call COSTS,language)
TABLES_programs = programs.txt
RUN_programs = $(call COSTS,programs)

bench: $(BENCH_BEAMS) benched named
	@$(call LAST_RUN,keep,$(BENCH_TABLES))
	$(RUN_core)
	$(RUN_library)
	$(RUN_nodes)
	$(RUN_code)
	$(RUN_spawn)
	$(RUN_restarting)
	$(RUN_burst)
	$(RUN_foreign)
	$(RUN_call)
	$(RUN_rules)
	$(RUN_language)
	$(RUN_programs)
	@$(call LAST_RUN,compare,$(BENCH_TABLES))

$(addprefix bench-,$(COMPARED_PARTS)): bench-%: $(BENCH_BEAMS) benched named
	@$(call LAST_RUN,keep,$(TABLES_$*))
	$(RUN_$*)
	@$(call LAST_RUN,compare,$(TABLES_$*))

bench-library: $(EBIN)/ern_measure.beam named
	$(RUN_library)

# The tables in build/bench/ kept in build/bench/release/ as the release's
# run, which every later run is compared with too (docs/reviews/release.md),
# a table at a time, each in place of the one there, and named.
bench-release: $(EBIN)/ern_last_run.beam
	@$(call LAST_RUN,release,$(BENCH_TABLES))

# The bench's two node parts across the machines of machines/machines.txt
# (the log's *The Machines*): ern_nodes_costs's store on the first machine
# after this one and its desk here, and ern_code_costs's nodes over the
# machines after this one in turn, its measuring node here, each machine
# checked first (ern_machines). Each table is written to
# build/bench/<part>-machines.txt and printed. Not part of `make
# test-full`, which runs on any checkout and these on the user's machines
# alone.
bench-machines: measured named
	@$(call ACROSS,nodes)
	@$(call ACROSS,code)

# The part ern_$(1)_costs run across the machines, its table written to
# build/bench/$(1)-machines.txt and printed, as a part's on this machine,
# and its arguments, its directory and the machines' file.
ACROSS = $(call PRINTED,ern_$(1)_costs:main($(call ACROSS_ARGUMENTS,$(1))),$(1)-machines.txt)
ACROSS_ARGUMENTS = ["build/bench/$(1)-machines", "machines/machines.txt"]

# The push's experiment across the machines of machines/machines.txt (the
# log's *The Numbers Across Machines*, ern_pick_costs): a burst and a
# stream of computes from a measuring node, falling over bare nodes under
# `Peer.computeAnywhere`'s pick and under the least busy, with the packets and the
# processors' time beside them. MEASURING names the machine the measuring node runs
# on, this one by default; PEERS the peers, machine:count,..., in place of
# the two arrangements of the default; INTERVALS the utilization-intervals
# the last arrangement's stream runs at again, 1000,500 by default; and RUNS
# the bursts and the streams, 7,3. Its table is written to
# build/bench/pick-machines.txt and printed, each run's lines kept in
# build/bench/pick-machines-raw/. Not part of `make test-full`.
bench-pick: measured named
	@$(call PRINTED,$(PICKED),pick-machines.txt)

PICKED = ern_pick_costs:main(["build/bench/pick-machines", "machines/machines.txt", $(PICK)])
PICK = "$(MEASURING)", "$(PEERS)", "$(INTERVALS)", "$(RUNS)"

# The machines' tools, which test/machines/nodes.sh runs and the bench's
# node parts call (ern_machines), with the harness whose steps and time for
# one wait ern_machine takes.
machines: $(EBIN)/ern_machine.beam $(EBIN)/ern_machine_node.beam $(EBIN)/ern_machines.beam \
	  $(EBIN)/ern_harness.beam

clean:
	rm -rf $(EBIN) build

# The bench's modules stand in bench/ and compile with the rest.
vpath %.erl bench

# erlc's -MMD records the headers each module includes, so that a changed
# record rebuilds the tests that match it, as the repository's Makefile does
# for the toolchain.
$(EBIN)/%.beam: %.erl | $(EBIN)
	erlc $(ERLC_FLAGS) -MMD -MP -MF $(EBIN)/$*.Pbeam -MT $@ -o $(EBIN) $<

-include $(wildcard $(EBIN)/*.Pbeam)

$(EBIN):
	mkdir -p $(EBIN)

.PHONY: integration nodes deployment tour manual install docs xref guide site site-shell browser \
	site-expected site-unrunnable grammar \
	typed shell prepare \
	pty named measured benched load service bench $(addprefix bench-,$(BENCH_PARTS)) \
	bench-release bench-machines bench-pick machines clean
