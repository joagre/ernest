# Defects found in OTP

The defects of OTP that building Ernest has found, each written as a report for OTP's tracker, [github.com/erlang/otp/issues](https://github.com/erlang/otp/issues), and reproduced with OTP alone. A report stays here until OTP has fixed its defect in a release Ernest requires, and one OTP will not fix stays. The release review reads OTP's release notes and the issues' states against the reports ([`reviews/release.md`](reviews/release.md)'s *OTP's release notes and the issues' states*). Where a defect still shows in Ernest, the code's comment at the place says how, and the decisions log why Ernest meets it as it does.

Filing is the user's own. OTP takes an issue only from a person who has reviewed its contents (its `CONTRIBUTING.md`, since 2026-10-30; the log's *OTP Takes an Issue From a Person*). So the user reads a report and creates its issue by hand (the log's *The User Files at OTP by Hand*). A session writes nothing on OTP's tracker, no issue, no comment and no reaction (the log's *Every Word at OTP Is the User's Hand*). What Ernest needs of OTP and OTP lacks is a request, an item of the plan until the user files it.

The interrupt handed to Erlang code is another's request there, [erlang/otp#4583](https://github.com/erlang/otp/issues/4583), open since 2021, to which Ernest adds nothing (the log's *The Interrupt's Request Is Left With OTP*). So are two costs of a process that holds part of a large binary, [erlang/otp#11841](https://github.com/erlang/otp/issues/11841) and [#11840](https://github.com/erlang/otp/issues/11840), open since 2026-10-16, which a line of `known_issues.md` names and which goes when OTP mends them.

A report is filed where a realistic program meets its defect in Ernest's hot path and Ernest has no fix of its own. On any other, no action is planned from us (the log's *OTP Is Sent Only What a Program Meets*). The reports stand in three sections, those filed with OTP, those to be filed, and last those on which no action is planned, and a report moves when its state changes.

A report to be filed is put to the user at once where something is lost or wrong. Any other waits in the queue below, one a month, so that no burst wears on OTP's maintainers (the log's *OTP's Reports Go One a Month*). A session that opens on or after a day whose report is not filed says so, and hands the user the report's title and its body. Once the user has filed it, the session writes the issue's number into the report's first line.

The queue holds no report.

An answer of OTP's gets a thumbs-up and a question an answer, each by the user's hand. A session reads the issues, says which answer or question waits, and drafts a reply for the user to post.

## Filed with OTP

### 1. `erl_child_setup` prints a line when the emulator ends while a port starts

Filed 2026-11-15 as [erlang/otp#12203](https://github.com/erlang/otp/issues/12203). Found on 2026-10-01; the log's *A Port Lost While It Starts*.

**Title:** erl_child_setup: "failed with error 32 on line 284" when the emulator dies while a port is starting

**Describe the bug**

When the emulator ends abruptly while it starts a port, by `SIGKILL` or by `SIGINT` under `+B`, the line `erl_child_setup: failed with error 32 on line 284` can appear on standard error. The forked child reads the port's command from the emulator, then waits for the emulator's acknowledgment; an emulator that is gone leaves the child with a broken pipe, which it reports. The helper itself exits silently when it loses the emulator, and the child does not. A program whose output is read by another, or that is meant to end quietly when it is killed, gets a line it did not write.

**To Reproduce**

A loop that starts ports, killed after a second, forty times:

```sh
for i in $(seq 1 40); do
    erl +B -noshell -eval 'L = fun F() ->
        P = open_port({spawn_executable, "/bin/true"}, [exit_status]),
        receive {P, {exit_status, _}} -> ok end,
        F() end, L().' 2> err$i.txt &
    pid=$!; sleep 1; kill -INT $pid; wait $pid
done
grep -l erl_child_setup err*.txt | wc -l
```

On an idle machine 7 of the 40 runs printed:

```
erl_child_setup: failed with error 32 on line 284
```

With `kill -KILL` in place of `kill -INT`, and without `+B`, 9 runs of 30 printed it.

**Expected behavior**

Nothing on standard error: the child exits silently when the emulator is gone, as `erl_child_setup` itself does.

**Affected versions**

OTP 29, erts 17.1, on Linux x86_64.

**Additional context**

Every emulator that looks up its host name at start, as the kernel application does on Linux when no domain is set, starts a port before any user code runs. So a program killed early can print the line though it starts no port of its own.

### 2. A termination signal sent while the emulator starts is lost

Filed 2026-11-15 as [erlang/otp#12204](https://github.com/erlang/otp/issues/12204). Found on 2026-10-02; the log's *MVP 2.99b's Questions, One by One*, item 6's second question.

**Title:** SIGTERM sent in the emulator's first ~250 ms is silently ignored

**Describe the bug**

`erl` ends on `SIGTERM` once its signal server runs, with `SIGTERM received - shutting down` and status 0. A `SIGTERM` that arrives earlier is dropped, after the first few milliseconds in which it still kills the process: the node runs on as if nothing came. A service manager that stops a service just after starting it, or a test that does, waits for a program that will never end by the signal.

**To Reproduce**

```sh
for delay in 0.02 0.05 0.1 0.15 0.2 0.3 0.5; do
    erl -noshell -eval 'timer:sleep(3000), io:format("ran to the end~n"), halt(0).' &
    pid=$!; sleep $delay; kill -TERM $pid; wait $pid; echo "delay $delay: status $?"
done
```

On an idle machine:

| Delay | What happened |
|---|---|
| 0.02 s | killed by the signal, status 143 |
| 0.05 to 0.2 s | the signal lost: `ran to the end` after 3 s, status 0 |
| 0.3 s and later | `SIGTERM received - shutting down`, status 0 at once |

**Expected behavior**

A `SIGTERM` sent at any moment ends the node: one that arrives before the signal server runs is held, and handled when it starts.

**Affected versions**

OTP 29, erts 17.1, on Linux x86_64.

**Additional context**

Blocking `SIGTERM` in the parent before it starts `erl` does not help: the emulator never unblocks it, and a signal sent at 1.5 s is lost too.

**A reply, the cause.** Found on 2026-12-06 and not posted; the log's *A Termination in the Host's First Moments, Decided Before*:

> The signal is dropped in two places, both before the kernel application can take it. `signal_notify_requested` in `erts/emulator/sys/unix/sys.c` sends `{notify, sigterm}` only where a process is registered as `erl_signal_server`, and does nothing otherwise. Once `kernel_sup` has started `erl_signal_server`, a `gen_event`, it has no handler until `kernel:start/2` calls `erl_signal_handler:start()` after `supervisor:start_link/3` returns (`lib/kernel/src/kernel.erl`, line 41 in 29.1.2), and an event sent to it before then reaches no handler. In a node that has booted, deleting that handler or unregistering the name makes a later `SIGTERM` lost the same way. A signal that finds no server or no handler, held and delivered once the first handler is added, would close the window.

### 3. The compiler's validator refuses what its type pass made, through `rem`

Filed 2026-11-15 as [erlang/otp#12205](https://github.com/erlang/otp/issues/12205). Closed on 2026-11-16 as fixed in OTP's `master`, for OTP 30, and not in OTP 29: "The fix is too complex to backport to OTP 29." The report stays until Ernest requires a release that holds the fix. The answer was acknowledged with a thumbs-up on 2026-11-17. A contributor's fix for OTP 29, [#12326](https://github.com/erlang/otp/pull/12326), against `maint`, is open on 2026-12-03: a change to `beam_bounds` alone, its writer having shown the report's program to fail on OTP 27 and 28 too. Found on 2026-10-05; the log's *OTP's Compiler, Worked Around*.

**A second symptom, not filed.** Found on 2026-11-30 (the log's *The Type Pass's Crash, Compiled Again*). On OTP 29.1.3, compiler 10.0.8, the same range of `rem` crashes the type pass, where in the report below the validator refuses:

```erlang
-module(rem_crash).
-export([f/2]).

f(X, L) -> {g(-2, L), g(X, L)}.

g(X, L) -> case length(L) rem X of -1 -> h(X); _ -> 0 end.

h(_) -> 1.
```

```
$ erlc rem_crash.erl
Sub pass ssa_opt_type_continue
Function: h/1
rem_crash.erl: internal error in pass beam_ssa_opt:
exception error: no function clause matching beam_types:join([])
```

`+no_type_opt` compiles it, and `rem_crash:f(3, [a])` answers `{0,0}`. `beam_bounds:bounds('rem', {0,'+inf'}, {-2,-2})` answers `{-1,1}` and, for an unknown divisor, `{0,'+inf'}`: the known divisor gives the wider range, so the pass keeps `h/1`, which no call then reaches. OTP's answer above covers it, so nothing is filed. The fix on `master` is the commit *Fix bound calculation for the rem operator* of 2026-08-13, for [erlang/otp#11400](https://github.com/erlang/otp/issues/11400): with its `rem_bounds` put into the installed `beam_bounds`, this module and the one above compile. `master` also removes a function the pass no longer reaches ([#11645](https://github.com/erlang/otp/pull/11645), for #11415 and #7509). Ernest compiles such a module again with `no_type_opt` too.

**Title:** Internal consistency check failed: bad_arg_type after `rem` in a recursive call

**Describe the bug**

A tail call whose argument is `X rem (X - 3)` makes the compiler fail its own consistency check: `beam_validator` refuses the code the type optimization made. Compiling with `+no_type_opt` succeeds, and the module computes the right answer.

**To Reproduce**

`rem_bug.erl`:

```erlang
-module(rem_bug).
-export([main/0]).

main() -> h([10, -1], 0).

h([], Acc) -> Acc;
h([X | Rest], _) -> h(Rest, X rem (X - 3)).
```

```
$ erlc rem_bug.erl
rem_bug:1: function h/2+14:
  Internal consistency check failed - please report this bug.
  Instruction: {call_only,2,{f,4}}
  Error:       {bad_arg_type,{x,1},{t_integer,{-6,6}},{t_integer,{-1,10}}}:

$ erlc +no_type_opt rem_bug.erl && erl -noshell -eval 'io:format("~p~n", [rem_bug:main()]), halt().'
-1
```

The list needs two elements: with `[5]` alone the module compiles. A constant divisor, `X rem 7`, compiles too, and so does `X div (X - 3)`.

**Expected behavior**

The module compiles, and `rem_bug:main()` returns `-1`.

**Affected versions**

OTP 29, erts 17.1, compiler 10.0.5, on Linux x86_64.

**Additional context**

Found by a generator of random well-typed programs in a compiler that emits Erlang, which compiles a module the validator refuses again with `no_type_opt` until this is fixed.

### 4. `string`'s searches match from inside a grapheme cluster

Filed 2026-11-15 as [erlang/otp#12206](https://github.com/erlang/otp/issues/12206). Closed on 2026-12-21 as fixed in OTP's `master` by [#12312](https://github.com/erlang/otp/pull/12312), for OTP 30, in no release yet; the report stays until Ernest requires a release that holds the fix. The fix names this report and 21: `string`'s searches match on a grapheme cluster's boundaries alone, and by its own word `"\n"` no longer matches the `"\n"` of `"\r\n"`. Found on 2026-10-05; the log's *String Stands on the Host*.

**Title:** string:find/split/replace/trim can match inside a grapheme cluster

**Describe the bug**

The `string` module's documentation says it operates on grapheme clusters, and names one exception: clusters of `prepend` code points and of non-modern or decomposed Hangul are not handled in `find/3`, `replace/3`, `split/2`, `split/3` and `trim/3`. But those functions also find a match that begins inside an ordinary grapheme cluster, so long as it ends where a cluster ends. `"\r\n"`, which the documentation of `trim/3` and `lexemes/2` itself calls one grapheme cluster, is cut by a search for `"\n"`; a combining mark is found apart from the letter it belongs to. A search that would end inside a cluster is refused, so the check is made at a match's end and not at its start.

**To Reproduce**

```erlang
1> string:length(<<"a\r\nb">>).
3
2> string:next_grapheme(<<"\r\nb">>).
["\r\n"|<<"b">>]
3> string:find(<<"a\r\nb">>, <<"\n">>).
<<"\nb">>
4> string:split(<<"a\r\nb">>, <<"\n">>, all).
[<<"a\r">>,<<"b">>]
5> string:split("a\r\nb", "\n", all).
["a\r","b"]
6> string:replace(<<"a\r\nb">>, <<"\n">>, <<"-">>, all).
[<<"a\r">>,<<"-">>,<<"b">>]
7> string:trim(<<"a\r\n">>, trailing, [$\n]).
<<"a\r">>
8> string:find(<<"a\x{301}"/utf8>>, <<"\x{301}"/utf8>>).
<<204,129>>
9> string:find(<<"e\x{301}x"/utf8>>, <<"e">>).
nomatch
```

Lines 1 and 2 count and step `"\r\n"` as one grapheme cluster; lines 3 to 7 cut it. Line 8 finds a combining mark apart from its letter, where line 9 refuses a match that would end before one.

**Expected behavior**

Either the functions match whole grapheme clusters, as the module's documentation says. Line 3 then answers `nomatch`, line 4 `[<<"a\r\nb">>]`, and line 7 `<<"a\r\n">>`. Or the documentation states that a match may begin inside a grapheme cluster.

**Affected versions**

OTP 29, erts 17.1, on Linux x86_64.

**Additional context**

The same holds of a list argument, line 5. Splitting text at `"\n"` that has Windows line ends is where a program meets it: the parts keep a trailing `"\r"`, or lose it, by whether the cluster is cut.

### 5. `memsup` closes its port while a collection is under way

Filed 2026-11-15 as [erlang/otp#12207](https://github.com/erlang/otp/issues/12207). A contributor's fix, [#12269](https://github.com/erlang/otp/pull/12269), against `maint`, is open on 2026-11-28, and was acknowledged with a thumbs-up that day. Found on 2026-10-09; `src/nodes/test/ern_node_tests.erl`'s `collected/0` says how Ernest meets it.

**Title:** memsup: "Error writing to pipe: Broken pipe" when os_mon is stopped during a memory collection

**Describe the bug**

When `memsup` is stopped while its port program is answering a request for memory data, the line `Error writing to pipe: Broken pipe` appears on standard error. On a stop, the process that owns the port sends the program `EXIT` and closes the port at once, whatever the program is doing. It does so by `port_shutdown/1` in `memsup.erl`, called from `get_memory_usage/3` and the other waiting loops on `close`. A program that is writing its answer then writes to a pipe whose other end is gone, and `send` and `send_tag` in `memsup.c` report the failed `write` with `perror` and exit. `memsup` asks for a collection as soon as it starts, so stopping `os_mon` just after starting it meets this nearly every time. A program that starts and stops its measures, or reloads their parameters, gets a line it did not write.

**To Reproduce**

`os_mon` started with `memsup` alone and stopped at once, twenty times in one emulator:

```sh
erl -noshell -eval '
    application:load(os_mon),
    ok = application:set_env(os_mon, start_cpu_sup, false),
    ok = application:set_env(os_mon, start_disksup, false),
    Run = fun() ->
        {ok, _} = application:ensure_all_started(os_mon),
        ok = application:stop(os_mon)
    end,
    [Run() || _ <- lists:seq(1, 20)],
    halt().' > /dev/null
```

On an idle machine three runs printed the line 20, 19 and 20 times:

```
Error writing to pipe: Broken pipe
```

With `_ = memsup:get_system_memory_data()` between the start and the stop, so that the stop comes once a collection has ended, three runs printed nothing.

**Expected behavior**

Nothing on standard error: a stop during a collection waits for the program's answer, or tells the program to end without the program reporting the closed pipe as an error.

**Affected versions**

OTP 29.1, erts 17.1, os_mon 2.12, on Linux x86_64.

**Additional context**

The line comes from the port program, not from the emulator, so no logger filter removes it. A program that stops `os_mon` can avoid it only by finishing a collection first, `memsup:get_system_memory_data/0` among the ways, which costs a collection at every stop.

### 6. `erl_lint`'s check of unused functions costs the square of the module

Filed 2026-11-15 as [erlang/otp#12208](https://github.com/erlang/otp/issues/12208). Closed on 2026-11-23 as one OTP will not fix: "we don't see a concrete use-case for this to be concerning". OTP named `+nowarn_unused_function` as the way around it, and would have the issue opened again for "a real project that has a module with ~7000 unused functions". A contributor's fix, [#12268](https://github.com/erlang/otp/pull/12268), was closed unmerged the same day. The report stays. The answer and the contributor's fix were acknowledged with a thumbs-up on 2026-11-28. Found on 2026-10-26; the log's *The Build's Cost per Function*.

**Title:** erl_lint: check_unused_functions is quadratic in the number of unused functions

**Describe the bug**

A module of N functions that are not exported and not called compiles in time that grows with N squared: `check_unused_functions` in `erl_lint.erl` (stdlib 8.1, line 1772) costs unused × functions. With `+nowarn_unused_function` the same module compiles in linear time.

**To Reproduce**

A module of N functions none of which is exported or called:

```
$ python3 -c "n=8000; print('-module(unused_%d).' % n); print('-export([main/0]).'); print('main() -> ok.')
for i in range(n): print('f%d(X) -> X + %d.' % (i, i))" > unused_8000.erl
```

```
$ time erlc unused_2000.erl    # 2.3 s
$ time erlc unused_4000.erl    # 9.1 s
$ time erlc unused_8000.erl    # 41.2 s
$ time erlc unused_16000.erl   # 198.7 s
$ time erlc +nowarn_unused_function unused_8000.erl    # 0.8 s
```

**Expected behavior**

The check costs what the module's size costs: 8,000 functions in well under a second, as with the warning off.

**Affected versions**

OTP 29, erts 17.1, stdlib 8.1, on Linux x86_64.

**Additional context**

Found by measuring a compiler that emits Erlang. Its test module of 7,000 unexported functions compiles through the host in 3.3 s where the warning is off. A module that is linted with the warning on pays the square.

### 7. The type pass types a function again after each local function it calls

Filed 2026-11-15 as [erlang/otp#12209](https://github.com/erlang/otp/issues/12209). Closed on 2026-11-16 as one OTP will not fix: "This is well-known, and is how success typing works." The report stays. The answer was acknowledged with a thumbs-up on 2026-11-17. Found on 2026-10-26, measured on 2026-10-30; the log's *The Build's Cost per Function* and *One Function per Initializer*.

**Title:** beam_ssa_type: signatures/2 is quadratic in the number of distinct local functions one function calls in sequence

**Describe the bug**

A function that calls N distinct local functions one after another compiles in time that grows with N squared. The signature pass in `beam_ssa_type.erl` (compiler 10.0.5) takes a local function it has not yet typed for one that never returns. `sig_local_return/4` (line 365) finds no success types, `return_type/2` (line 1947) answers `none`, and the code after the call is unreachable. The caller is typed up to the first such call, the callee is typed, and its new return type puts the caller back on the work list (`do_sig_function/4`, line 197). Each of the N callees costs one more pass over the caller.

**To Reproduce**

A module whose `main/0` calls `f0/0` to `fN-1/0` in turn, each a function of its own, and the same module with each call written `?MODULE:fK()`, every function exported:

```
$ python3 -c "
import sys
n=int(sys.argv[1])
print('-module(calls_%d).' % n)
print('-export([main/0]).')
print('main() ->')
for i in range(n): print('    f%d(),' % i)
print('    ok.')
for i in range(n): print('f%d() -> erlang:put(%d, %d).' % (i, i, i))
" 4000 > calls_4000.erl
```

```
$ time erlc calls_1000.erl     # 2.8 s
$ time erlc calls_2000.erl     # 9.2 s
$ time erlc calls_4000.erl     # 41.4 s
$ time erlc +no_type_opt calls_4000.erl    # 2.0 s
$ time erlc remote_4000.erl    # 2.4 s, each call ?MODULE:fK()
```

**Expected behavior**

The pass costs what the module's size costs, as with remote calls or with `no_type_opt`. Typing each callee before going on with the caller, or going on past a callee not yet typed instead of taking its call as one that never returns, would make each callee cost one pass.

**Affected versions**

OTP 29, erts 17.1, compiler 10.0.5, on Linux x86_64.

**Additional context**

Found by a compiler that emits Erlang, whose module initialization calls one function for each top-level binding. There 2,000 bindings took 11.3 s to build called locally and 4.05 s called by the module's name. The compiler writes the call by the module's name until this is fixed.

### 8. A module's purge costs the process limit, not the processes alive

Filed 2026-11-15 as [erlang/otp#12210](https://github.com/erlang/otp/issues/12210), and a misfeature rather than a bug: nothing in OTP's documentation promises otherwise, and a fixed process table is the emulator's design. Found on 2026-10-30; the log's *A Line-Mode Input's Cost*.

**Title:** code:purge/1 walks the whole process table, so its cost follows +P and not the number of live processes

**Describe the misfeature**

Purging a module costs time proportional to the emulator's process limit, `+P`, whatever the number of processes alive. The code purger's check of each process for the old code, and the literal area collector's, walk every slot of the process table. A program that loads, deletes and purges small modules often, such as a shell compiling each input to a module of its own, pays this at each cycle. With the same 43 processes alive, a cycle costs 5 ms at the default limit and 270 ms at the largest.

**To Reproduce**

A module of one function, loaded from its binary, deleted and purged a hundred times, the cycle timed, at three process limits:

```erlang
-module(run).
-export([main/0]).
main() ->
    {ok, Bin} = file:read_file("one.beam"),
    Cycle = fun() -> {module, one} = code:load_binary(one, "one.beam", Bin),
                     true = code:delete(one), false = code:purge(one) end,
    Cycle(), Cycle(),
    {T, _} = timer:tc(fun() -> [Cycle() || _ <- lists:seq(1, 100)] end),
    io:format("~p processes allowed, ~p alive: ~.2f ms a cycle~n",
              [erlang:system_info(process_limit), erlang:system_info(process_count), T / 100000]),
    halt().
```

```
$ erl +P 1024 -noshell -s run main
1024 processes allowed, 43 alive: 0.92 ms a cycle
$ erl +P 1048576 -noshell -s run main
1048576 processes allowed, 43 alive: 5.47 ms a cycle
$ erl +P 134217727 -noshell -s run main
134217727 processes allowed, 43 alive: 274.27 ms a cycle
```

**Expected behavior**

A purge costs what the processes alive cost, a fraction of a millisecond with 43 of them, at any limit.

**Affected versions**

OTP 29, erts 17.1, on Linux x86_64.

**Additional context**

Found by measuring a shell that compiles each input to a module of its own and purges it afterward. The purge was a third of an input's cost there, and the shell's answer was to purge less.

### 9. `ssl:format_error` does not describe the file errors `ssl:listen` returns

Filed 2026-11-15 as [erlang/otp#12211](https://github.com/erlang/otp/issues/12211). Answered on 2026-11-16: the function is little used at OTP, a pull request is welcome, and OTP will not give it time now. The answer was acknowledged with a thumbs-up on 2026-11-17. Found on 2026-11-01, building TLS in `Tcp` (the log's *TLS in `Tcp` and a Terminal in `Os`*); `src/runtime/ern_tcp.erl`'s `file_error/2` reads the file and the reason from the term instead (the log's *Two Lines on TLS*). Closed on 2026-12-11 by [#12335](https://github.com/erlang/otp/pull/12335), merged into `maint` the same day and in no release yet; `file_error/2` goes once Ernest requires the release that holds it.

**Title:** ssl:format_error/1 gives "Invalid TLS option" for a certfile or keyfile ssl:listen cannot read

**Describe the bug**

`ssl:listen/2` reads its certificate and key files as it listens, and for a file it cannot read answers `{error, {options, {keyfile, {File, Reason}}}}`, `Reason` a POSIX code (`validate_cert_keys_pems/2` in `ssl_config.erl`, ssl 11.7.6). `ssl:format_error/1` describes a file error only in the form the connection's own reading raises, `{options, {FileType, File, {error, Reason}}}`, which `ssl:connect/4` answers for a CA file it cannot read. The listen's form falls to the clause for any option, so its text names no file error. The text prints the term, path and code as Erlang writes them, pretty-printed across lines where the path is long.

**To Reproduce**

```sh
touch unreadable.key && chmod 000 unreadable.key
erl -noshell -eval '
    {ok, _} = application:ensure_all_started(ssl),
    Show = fun(R) -> io:format("~p~n~s~n~n", [R, ssl:format_error(R)]) end,
    {error, A} = ssl:listen(0, [{certfile, "missing.pem"}, {keyfile, "missing.key"}]), Show(A),
    {error, B} = ssl:listen(0, [{certfile, "cert.pem"}, {keyfile, "unreadable.key"}]), Show(B),
    {ok, L} = gen_tcp:listen(0, []), {ok, P} = inet:port(L),
    {error, C} = ssl:connect("localhost", P, [{verify, verify_peer},
                                              {cacertfile, "missing_ca.pem"}], 1000), Show(C),
    halt().'
```

`cert.pem` is any certificate in PEM. The output, the CA file's path shortened:

```
{options,{certfile,{"missing.pem",enoent}}}
Invalid TLS option: {certfile,{"missing.pem",enoent}}

{options,{keyfile,{"unreadable.key",eacces}}}
Invalid TLS option: {keyfile,{"unreadable.key",eacces}}

{options,{cacertfile,"/tmp/missing_ca.pem",{error,enoent}}}
Invalid CA certificate file /tmp/missing_ca.pem: no such file or directory
```

**Expected behavior**

The listen's errors are described as the connect's is: `Invalid certificate file missing.pem: no such file or directory` and `Invalid key file unreadable.key: permission denied`. Either `ssl:listen` answers the form `format_error/1` describes, or `format_error/1` describes both.

**Affected versions**

OTP 29, erts 17.1, ssl 11.7.6, on Linux x86_64.

**Additional context**

`format_error/1`'s file clause would not describe the listen's code alone either: given `{options, {keyfile, "missing.key", enoent}}` it answers `Invalid key file missing.key: decoding error`, since `file_error_format/1` takes `{error, Reason}`.

### 10. `ssl:close/2` ignores the time it is given

Filed 2026-11-15 as [erlang/otp#12212](https://github.com/erlang/otp/issues/12212). Answered on 2026-11-16: the two waits come of "a very old work around", and OTP will look at whether it can be removed. The answer was acknowledged with a thumbs-up on 2026-11-17. Answered again on 2026-11-18: the workaround is needed on no supported platform, and OTP proposes [#12237](https://github.com/erlang/otp/pull/12237), against `maint` and open on 2026-11-26. By #12237 a close no longer waits for the peer's close. The alert's wait takes the time `close/2` is given, or 5000 ms under `close/1`, and `alert_timeout` defaults to 0. The second answer was acknowledged with a thumbs-up on 2026-11-22.

A comment of 2026-11-28 gives #12237 a second symptom of the alert's wait: a call to a connection whose handshake failed was held 5,000 ms. The symptom is gone with `alert_timeout` 0. The comment also says that the setting leaves this report's two waits as they are: its reproduction still printed 10002 ms. Ernest set `alert_timeout` 0 from that day (the log's *The Host's Wait After Its Alert Goes*) until 2026-12-09. The setting was then found to reach no connection over the runtime's own transport (the log's *The Report States What the Code Does, Built*).

Found on 2026-11-01, building TLS in `Tcp` (the log's *TLS in `Tcp` and a Terminal in `Os`*), and measured on 2026-11-02. `src/runtime/ern_tcp.erl`'s `close_socket/3` hands a socket over TLS to its closer. Appendix E.18 states the host's bound, up to 5 seconds past the one it states for a plain socket. The bound is no more than that because the runtime's transport under `ssl`, `src/runtime/ern_tls_transport.erl`, takes the close off its wait for the peer's close.

**Title:** ssl:close/2 closes a TLS connection in its own two 5-second waits whatever Timeout it is given

**Describe the bug**

`ssl:close(SslSocket, Timeout)` accepts a timeout for a connection (`close/2` in `ssl.erl`, ssl 11.7.6, the clause guarded by `?IS_TIMEOUT(Timeout)`), and `ssl_gen_statem:close/2` carries it as `{close, Timeout}`. The connection's `handle_call({close, _} = Close, ...)` calls `terminate(Close, StateName, State)`, and `terminate/3`'s clause for the `connection` state reads nothing of its reason. That clause first sends the close alert through `tls_sender:send_and_ack_alert/2`, a `gen_statem:call` with `?DEFAULT_TIMEOUT`, 5000 ms, whose failure a `catch` swallows. It then calls `Connection:close({close, ?DEFAULT_TIMEOUT}, ...)`, which shuts the socket's write side and waits in `Transport:recv(Socket, 0, 5000)` for the far end.

Where the far end takes nothing, the sender is behind the full socket and cannot write the alert, and the far end answers no close. A close then takes 10 seconds, the same with `ssl:close/1`, with a timeout of 1000 and with one of 100. Only the downgrade form, `{NewController, Timeout}`, and the `{shutdown, own_alert}` path, which reads the application's `alert_timeout`, honor a time.

**To Reproduce**

```sh
erl -noshell -eval '
    {ok, _} = application:ensure_all_started(ssl),
    Key = [{key, {rsa, 2048, 65537}}],
    #{server_config := S, client_config := C} =
        public_key:pkix_test_data(#{server_chain => #{root => Key, intermediates => [], peer => Key},
                                    client_chain => #{root => Key, intermediates => [], peer => Key}}),
    Run = fun(How) ->
        {ok, L} = ssl:listen(0, [binary, {active, false} | S]),
        {ok, {_, Port}} = ssl:sockname(L),
        Self = self(),
        spawn(fun() -> {ok, Cl} = ssl:connect("localhost", Port,
                                              [binary, {active, false}, {verify, verify_none} | C], 5000),
                       Self ! connected, receive done -> ssl:close(Cl) end end),
        {ok, T} = ssl:transport_accept(L, 5000), {ok, Srv} = ssl:handshake(T, 5000),
        receive connected -> ok end,
        %% fill the far end, which reads nothing, until a write hangs
        Fill = fun Fill() -> P = self(),
                             W = spawn(fun() -> P ! {sent, ssl:send(Srv, binary:copy(<<0>>, 65536))} end),
                             receive {sent, ok} -> Fill() after 2000 -> exit(W, kill) end end,
        Fill(),
        T0 = erlang:monotonic_time(millisecond),
        R = case How of none -> ssl:close(Srv); Ms -> ssl:close(Srv, Ms) end,
        io:format("close ~p: ~p in ~p ms~n", [How, R, erlang:monotonic_time(millisecond) - T0]),
        ssl:close(L)
    end,
    [Run(How) || How <- [none, 1000, 100]],
    halt().'
```

The output:

```
close none: ok in 10002 ms
close 1000: ok in 10002 ms
close 100: ok in 10002 ms
```

**Expected behavior**

Either a close given a timeout returns within it, as `close/2`'s type promises, the alert's write and the wait for the far end's close bounded by it together. Or the documentation of `close/2` says that the timeout bounds the downgrade alone and a plain close waits up to 10 seconds.

**Affected versions**

OTP 29, erts 17.1, ssl 11.7.6, on Linux x86_64.

**Additional context**

The two waits are `?DEFAULT_TIMEOUT` of `ssl_internal.hrl`. A program that closes a connection whose far end has stopped reading, such as a server dropping a stalled client, holds the closing process for 10 seconds per connection. It can escape this only by closing from another process, or by `ssl:shutdown/2` and a close of the transport socket behind ssl's back.

### 11. `json:decode` answers a broken literal by the count of bytes after it, not by the byte that differs

Filed 2026-11-15 as [erlang/otp#12213](https://github.com/erlang/otp/issues/12213). Found on 2026-11-02 by the release review before 0.9.0 (the log's *The Release Review Before 0.9.0*); `src/libs/json/json.ern`'s `firstBroken` reads the text for the byte that differs instead.

**Title:** json:decode/1,3: a broken `true`, `false` or `null` raises unexpected_end, or invalid_byte at the byte after its first, whichever byte differs

**Describe the bug**

A value that begins with `t`, `f` or `n` but is not the literal is answered by how many bytes follow its first byte, not by which byte differs. Where fewer bytes follow than the rest of the literal has, `true/6`, `false/6` and `null/6` hand `unexpected/8` the literal's length. It then answers as if the input were cut short, which `decode/1` and `decode/3` raise as `unexpected_end` though the input holds the byte that differs. Where more follow, it raises `{invalid_byte, Byte}` at the byte after the literal's first, which may be a byte of the literal itself. The position is wrong in the second case and missing in the first, and a program that reports where a document is broken points at the wrong place.

**To Reproduce**

```sh
erl -noshell -eval '
    Show = fun(Text) ->
        try json:decode(Text) of Value -> io:format("~s: ~p~n", [Text, Value])
        catch error:Error:Stack ->
            [{json, _, _, Info} | _] = Stack,
            Where = case proplists:get_value(error_info, Info) of
                        #{cause := #{position := Position}} -> [{position, Position}];
                        undefined -> []
                    end,
            io:format("~s: ~p ~p~n", [Text, Error, Where])
        end
    end,
    [Show(Text) || Text <- [<<"[t]">>, <<"[nul]">>, <<"trux">>, <<"[tru, 1]">>, <<"[falsy]">>,
                            <<"[true]">>]],
    halt().'
```

The output:

```
[t]: unexpected_end []
[nul]: unexpected_end []
trux: unexpected_end []
[tru, 1]: {invalid_byte,114} [{position,2}]
[falsy]: {invalid_byte,97} [{position,2}]
[true]: [true]
```

**Expected behavior**

The first byte that differs from the literal is the invalid one, at its own position:

- `[t]`: `{invalid_byte, $]}` at 2
- `[nul]`: `{invalid_byte, $]}` at 4
- `trux`: `{invalid_byte, $x}` at 3
- `[tru, 1]`: `{invalid_byte, $,}` at 4
- `[falsy]`: `{invalid_byte, $y}` at 5

`unexpected_end` is raised only where the input ends inside the literal, `[tru` or `fals`. `decode_start/3` may still answer `continue` where the bytes it has match the literal so far.

**Affected versions**

OTP 29, erts 17.1, stdlib 8.1, on Linux x86_64.

**Additional context**

An escape meets the same rule. `["\u12"]` raises `{unexpected_sequence, <<"\\u12\"]">>}`, the six bytes from the backslash, past the string's end, and `["\u1"]` raises `unexpected_end`. In each, the escape's first byte that is no hexadecimal digit is the one that cannot stand.

### 12. A connection accepted or dialed at a full table of processes ends the distribution

Filed 2026-11-15 as [erlang/otp#12214](https://github.com/erlang/otp/issues/12214). Found on 2026-11-08 (the log's *A Node's Own Processes at a Full Table*), the dial on the same day (the log's *The Carrier's Acceptor at a Full Table*). A node's own acceptor over `inet_tls_dist` closes a connection it cannot serve (`ern_tls_dist`). Report §12.5 states that the dial, which no distribution module reaches, ends the node (the log's *A Full Table's Answers, Built*).

**Title:** net_kernel terminates, and with it the emulator, when a connection is accepted or dialed while the process table is full

**Describe the bug**

When a node's process table is full and another node connects, `net_kernel:handle_info({accept, ...})` calls `inet_tcp_dist:gen_accept_connection/6`, whose `spawn_opt` raises `system_limit`. Nothing catches it, so `net_kernel` terminates, `kernel` shuts down and the emulator halts with a crash dump. A full table is a condition a node recovers from once processes end; here the node is gone.

Over `inet_tls_dist` the acceptor's loop dies on its `spawn_link` instead, printing its own error report, and the node never accepts a connection again. Where processes are being spawned beside it, `net_kernel`'s handling of the acceptor's exit raises within `catch`, `handle_info/2` returns the `{'EXIT', ...}` term, and `net_kernel` terminates with `bad_return_value`.

A node whose table is full and that dials another, by a send to a process there, meets the same in `net_kernel:setup_check/5`. The function's `spawn_link` of the check raises in `handle_info({auto_connect, ...})`, before any distribution module is called.

**To Reproduce**

A node whose table holds 1024 processes, filled, and a second node that pings it:

```sh
erl -sname full_a -setcookie c +P 1024 -noshell -eval '
    Fill = fun F(N) -> try spawn(fun() -> receive _ -> ok end end) of
                           _ -> F(N + 1)
                       catch error:system_limit -> N end end,
    io:format("filled ~p~n", [Fill(0)]),
    timer:sleep(4000),
    halt().' > a.txt 2>&1 &
sleep 1
erl -sname dial_b -setcookie c -noshell -eval '
    {ok, H} = inet:gethostname(),
    io:format("ping ~p~n", [net_adm:ping(list_to_atom("full_a@" ++ H))]),
    halt().'
wait
cat a.txt
```

The dialing node prints `ping pang`, and the full node:

```
** Generic server net_kernel terminating
** Last message in was {accept,<0.67.0>,#Port<0.5>,inet,tcp}
** Reason for termination ==
** {system_limit,[{erlang,spawn_opt,
                          [inet_tcp_dist,do_accept, ...],
                          [link,{priority,max}]], ...},
                  {inet_tcp_dist,gen_accept_connection,6,
                                 [{file,"inet_tcp_dist.erl"},{line,339}]},
                  {net_kernel,handle_info,2,
                              [{file,"net_kernel.erl"},{line,1430}]}, ...]}
Kernel pid terminated (application_controller) ("{application_terminated,kernel,shutdown}")
```

The dial, from a node whose table is full to one that waits:

```sh
erl -sname dial_b -setcookie c -noshell -eval 'receive after 6000 -> halt() end.' &
sleep 1
erl -sname full_a -setcookie c +P 1024 -noshell -eval '
    Fill = fun F(N) -> try spawn(fun() -> receive _ -> ok end end) of
                           _ -> F(N + 1)
                       catch error:system_limit -> N end end,
    io:format("filled ~p~n", [Fill(0)]),
    {ok, H} = inet:gethostname(),
    {x, list_to_atom("dial_b@" ++ H)} ! hi,
    receive after 1000 -> ok end,
    halt().'
wait
```

The full node prints:

```
** Generic server net_kernel terminating
** Last message in was {auto_connect,dial_b@nike, ...}
** Reason for termination ==
** {system_limit,[{erlang,spawn_link, ...},
                  {erlang,spawn_link,1,[]},
                  {net_kernel,setup_check,5,
                              [{file,"net_kernel.erl"},{line,2348}]},
                  {net_kernel,do_auto_connect_2,5,
                              [{file,"net_kernel.erl"},{line,1100}]}, ...]}
```

**Expected behavior**

A connection the node has no room to serve is closed, its refusal logged once, and `net_kernel` and the acceptor live on. The node then accepts again once processes have ended, as `gen_tcp:accept` answers `{error, system_limit}` and its caller decides. A dial the node has no room for fails as a refused one does, `net_kernel` living on, as `do_spawn/3` already catches its own spawn.

**Affected versions**

OTP 29, erts 17.1.1, kernel 11.0.4, ssl 11.7.8, on Linux x86_64.

**Additional context**

The emulator's own `Too many processes` report is printed for each refused spawn as well. A node can refuse an accepted connection itself only where its distribution module catches the limit in `accept_connection`, which the stock modules leave to `net_kernel`; the dial's check is `net_kernel`'s alone.

### 13. At the limit of open files the code server answers `nofile`, and the application controller "no such file or directory"

Filed 2026-11-15 as [erlang/otp#12215](https://github.com/erlang/otp/issues/12215). Found on 2026-11-08 (the log's *The Runtime at the Limit of Open Files*). Ernest loads what its runtime calls at a run's start (report §12), and the host's TLS as the host loads it. So a handshake at the limit fails (report E.18; the log's *Lean at the Limits*).

**Title:** code:ensure_loaded/1 answers {error,nofile} and application:load/1 "no such file or directory" when the process has no file descriptor left

**Describe the bug**

When the process holds as many files as the operating system lets it, `file:read_file/1` answers `{error, emfile}`. But `code:ensure_loaded/1` of a module on the code path answers `{error, nofile}`, as for a module that does not exist. The code server then lists every directory of the code path again, each listing failing with `emfile` and each logged as its own error report. `application:load/1` answers `{error, {"no such file or directory", "ssl.app"}}` where `erl_posix_msg` is loaded, and `{error, {undef, [{erl_posix_msg, message, [enoent], []} | _]}}` where it is not. So the reason it gives is neither the right one nor its own. A caller cannot tell a missing module from a full table of descriptors, and cannot tell its own caller why the load failed.

**To Reproduce**

A shell whose limit of open files is 64, listeners opened until the limit, then a load:

```sh
(ulimit -n 64; erl -noshell -eval '
    Fill = fun F(Held) -> case gen_tcp:listen(0, []) of
                              {ok, S} -> F([S | Held]);
                              {error, Why} -> {Why, Held}
                          end end,
    {Why, Held} = Fill([]),
    Loaded = code:ensure_loaded(calendar),
    App = application:load(ssl),
    Read = file:read_file("/etc/hostname"),
    [gen_tcp:close(S) || S <- Held],
    io:format("listen: ~p~nensure_loaded: ~p~napplication:load: ~p~nread_file: ~p~n",
              [Why, Loaded, App, Read]),
    halt().')
```

It prints an error report for `calendar.beam`, one for each directory of the code path, `File operation error: emfile. Target: .../lib/ssl-11.7.8/ebin. Function: list_dir. Process: code_server.`, and one for `erl_posix_msg.beam` from the application controller, and then:

```
listen: emfile
ensure_loaded: {error,nofile}
application:load: {error,
                      {undef,
                          [{erl_posix_msg,message,[enoent],[]},
                           {application_controller,make_appl,1, ...}, ...]}}
read_file: {error,emfile}
```

**Expected behavior**

`code:ensure_loaded/1` answers `{error, emfile}`, as `file:read_file/1` does, and does not list the code path again for a read that failed for a reason other than a missing file. `application:load/1` answers the read's reason, `emfile`, without describing it as `enoent`.

**Affected versions**

OTP 29, erts 17.1.1, kernel 11.0.4, stdlib 8.1.1, on Linux x86_64.

**Additional context**

`erl_prim_loader:check_file_result/3` logs the read's reason and answers `error`, which the code server turns into `nofile`, and the application controller's `make_appl/1` describes any failed read of an `.app` file as `enoent`.

### 14. `net_kernel` spins while a connection waits at the limit of open files

Filed 2026-11-15 as [erlang/otp#12216](https://github.com/erlang/otp/issues/12216). Found on 2026-11-08 (the log's *The Runtime at the Limit of Open Files*). `inet_tls_dist`'s acceptor does the same, and a node's own acceptor waits a dial's time instead (`ern_tls_dist`; the log's *The Carrier's Acceptor at a Full Table*).

**Title:** net_kernel restarts the acceptor at once after an accept fails with emfile, and spins on a scheduler while the connection waits

**Describe the bug**

When a node holds as many files as the operating system lets it and another node connects, the acceptor's `inet_tcp:accept/1` answers `{error, emfile}`. `inet_tcp_dist:accept_loop/3` exits with it, and `net_kernel`'s `accept_exit/3` starts a new acceptor at once, which meets the same error. The connection stays in the listener's queue, so the loop runs until a descriptor is free, on a scheduler of its own. The node spends most of a processor doing nothing, and nothing says why.

**To Reproduce**

A node whose limit of open files is 64, listeners opened until the limit and held for three seconds, and a second node that pings it:

```sh
(ulimit -n 64; erl -sname spin_a -setcookie c -noshell -eval '
    Fill = fun F(Held) -> case gen_tcp:listen(0, []) of
                              {ok, S} -> F([S | Held]);
                              {error, _} -> Held
                          end end,
    Held = Fill([]),
    {_, _} = erlang:statistics(runtime),
    receive after 3000 -> ok end,
    {_, Busy} = erlang:statistics(runtime),
    [gen_tcp:close(S) || S <- Held],
    io:format("cpu over 3 s at the limit: ~p ms~n", [Busy]),
    halt().' > a.txt 2>&1) &
sleep 1
erl -sname spin_b -setcookie c -noshell -eval '
    {ok, H} = inet:gethostname(),
    io:format("ping ~p~n", [net_adm:ping(list_to_atom("spin_a@" ++ H))]),
    halt().'
wait
cat a.txt
```

The full node prints `cpu over 3 s at the limit: 1935 ms`; without the second node it prints `4 ms`. The ping answers `pong` once the listeners are closed.

**Expected behavior**

An accept that fails for want of a descriptor is retried after a wait, or once a descriptor is freed, and the failure is logged once. A node at its limit then stays idle while the connection waits.

**Affected versions**

OTP 29, erts 17.1.1, kernel 11.0.4, on Linux x86_64.

**Additional context**

`inet_tls_dist`'s acceptor exits on the same error, and `net_kernel` restarts it the same way.

### 15. `ssl` raises a failed match, or answers `{dtls_upgrade, notsup}`, when the process table is full

Filed 2026-11-15 as [erlang/otp#12217](https://github.com/erlang/otp/issues/12217), labeled `stalled` by OTP on 2026-12-01. Found on 2026-11-08 (the log's *The Carrier's Acceptor at a Full Table*), the raises on 2026-11-09 (the log's *A Program's TLS at a Full Table*). A node's acceptor reads the handshake's answer as the full table (`ern_tls_dist`). A program's TLS reads the raise so, and answers the full table as a value (`ern_tcp`, the log's *The Shell at a Full Table*).

**Title:** ssl:connect/4, ssl:listen/2 and ssl:transport_accept/2 raise badmatch, and ssl:handshake/3 answers {error,{dtls_upgrade,notsup}}, when the process table is full

**Describe the bug**

`ssl` matches `{ok, _}` on each start of a process of its own. A connection's processes are started by `{ok, DynSup} = start_connection_tree(...)` in `tls_gen_connection:start_fsm/6,7`, and a listener's trackers by `{ok, _} = session_tickets_tracker(...)`, `session_id_tracker(...)` and `inherit_tracker(...)` in `tls_socket:listen/3`. Where the process table is full, the start answers `{error, Reason}`, `Reason` holding the refused spawn's `system_limit`, and the match fails.

`ssl:connect/4`, `ssl:listen/2` and `ssl:transport_accept/2` let `error:{badmatch, {error, Reason}}` out to their caller, which none of their specs gives. `ssl:handshake/3` given a `gen_tcp` socket catches every `error:{badmatch, _}` in `tls_socket:upgrade/4` and answers `{error, {dtls_upgrade, notsup}}`, which the caller never asked for; `ssl:connect/3` on a socket does the same. Either way the caller cannot tell a full table from another failed match but by the form of `Reason`.

**To Reproduce**

A certificate, a node whose table holds 1024 processes, a TCP connection accepted, a TLS listener with a TCP connection waiting on it, the table filled, then each call:

```sh
openssl req -x509 -newkey rsa:2048 -nodes -keyout key.pem -out cert.pem -days 1 -subj /CN=x
erl +P 1024 -noshell -eval '
    {ok, _} = application:ensure_all_started(ssl),
    [code:ensure_loaded(M) || A <- [ssl, crypto, public_key, asn1],
                              {ok, Ms} <- [application:get_key(A, modules)], M <- Ms],
    Files = [{certfile, "cert.pem"}, {keyfile, "key.pem"}],
    {ok, L} = gen_tcp:listen(0, [{active, false}]),
    {ok, Port} = inet:port(L),
    {ok, _C} = gen_tcp:connect({127, 0, 0, 1}, Port, []),
    {ok, S} = gen_tcp:accept(L),
    {ok, TL} = ssl:listen(0, Files),
    {ok, {_, TlsPort}} = ssl:sockname(TL),
    {ok, _T} = gen_tcp:connect({127, 0, 0, 1}, TlsPort, []),
    Fill = fun F(N) -> try spawn(fun() -> receive _ -> ok end end) of
                           _ -> F(N + 1)
                       catch error:system_limit -> N end end,
    Fill(0),
    Show = fun(Name, Call) ->
               Answer = try Call() catch error:Reason -> {raised, Reason} end,
               io:format("~s: ~P~n", [Name, Answer, 7])
           end,
    Show("handshake", fun() -> ssl:handshake(S, [{versions, ['\''tlsv1.3'\'']} | Files], 1000) end),
    Show("connect", fun() -> ssl:connect({127, 0, 0, 1}, Port, [{verify, verify_none}], 1000) end),
    Show("transport_accept", fun() -> ssl:transport_accept(TL, 1000) end),
    Show("listen", fun() -> ssl:listen(0, Files) end),
    halt().'
```

It prints:

```
handshake: {error,{dtls_upgrade,notsup}}
connect: {raised,{badmatch,{error,{...}}}}
transport_accept: {raised,{badmatch,{error,{...}}}}
listen: {raised,{badmatch,{error,{...}}}}
```

The modules are loaded first, since a load at the full table fails before the calls do.

**Expected behavior**

Each call answers the start's own reason, `{error, system_limit}` or the supervisor's `{error, {system_limit, _}}`, and `{dtls_upgrade, notsup}` only where a DTLS socket was given.

**Affected versions**

OTP 29, erts 17.1.1, ssl 11.7.8, on Linux x86_64.

**Additional context**

Where the connection's supervisor is started but one of its children is not, the supervisor also writes a `start_error` report for the child. Under TLS 1.2 the session tracker's start fails first and raises a `case_clause` out of `ssl:handshake/3` instead.

### 16. `ssl:format_error/1` raises `badarg` for a reason it does not name

Filed 2026-11-15 as [erlang/otp#12218](https://github.com/erlang/otp/issues/12218). A contributor's fix, [#12270](https://github.com/erlang/otp/pull/12270), against `maint`, is open on 2026-11-28, and was acknowledged with a thumbs-up that day. Found on 2026-11-09 (the log's *A Program's TLS at a Full Table*); a program's TLS writes such a reason as the host prints it (`ern_tcp`). Closed on 2026-12-17 by #12270, merged into `maint` the same day and in no release yet; `ern_tcp:io_error/2`'s catch of `badarg` goes once Ernest requires the release that holds it.

**Title:** ssl:format_error/1 raises badarg for a reason that is neither an atom nor a form it names

**Describe the bug**

`ssl:format_error/1` takes any `reason()`, which its spec gives as `term()`. A reason none of its clauses names falls to `do_format_error/1`'s last clause, which calls `inet:format_error/1`, and that takes an atom alone: `erl_posix_msg:message/1` raises `badarg` on any other term. So the function meant to describe an error raises for a tuple, where its own `unexpected_format/1`, "Unexpected error: ~p", is reached only for an atom.

**To Reproduce**

```sh
erl -noshell -eval 'io:format("~p~n", [catch ssl:format_error({a, b})]), halt().'
```

It prints `{'EXIT',{badarg,[{erlang,atom_to_binary,[{a,b}],...`.

**Expected behavior**

`"Unexpected error: {a,b}"`, as for an atom it does not name.

**Affected versions**

OTP 29, erts 17.1.1, ssl 11.7.8, on Linux x86_64.

**Additional context**

The reasons `ssl:connect/4` and its kin give a caller who catches their raise (#12217) are such terms.

### 17. An application started at a full process table ends the emulator, or never answers

Filed 2026-11-15 as [erlang/otp#12219](https://github.com/erlang/otp/issues/12219). Found on 2026-11-09 (the log's *A Program's TLS at a Full Table*). A program's first request over TLS starts the host's TLS, and report E.18 states that the start may end the run or never answer (the log's *Lean at the Limits*).

**Title:** application:ensure_all_started/1 at a full process table terminates the application controller or the logger, or hangs

**Describe the bug**

Starting an application spawns its application master from the application controller, the master spawns its own loop, and `ssl`'s start adds a logger handler, whose call the logger server answers through a process it spawns. None of the three spawns is caught. So a start where the table has room for no process, or for one or two, ends differently each time:

- With no process free, the application controller's `spawn_link` of the master raises, the controller terminates, and the emulator halts: `Kernel pid terminated (application_controller) ({system_limit,...})`.
- With one free, the master is made and its spawn of its loop raises. The master dies, the controller never learns of it, and `application:ensure_all_started/1` never answers.
- With two free, the logger server's spawn in `logger_server:call_h_async/4` raises as `ssl_app:start_logger/0` adds its handler, the logger terminates, and the emulator halts: `Kernel pid terminated (logger) ({system_limit,...})`.
- With three free, the start answers `{error, {ssl, {{shutdown, {failed_to_start_child, ...}}, ...}}}`, as expected.

A full table is a condition a node recovers from once processes end; here the node is gone, or the caller waits for ever.

**To Reproduce**

```sh
for free in 0 1 2 3; do
    timeout 10 erl +P 1024 -noshell -eval '
        Room = fun() -> erlang:system_info(process_limit) - erlang:system_info(process_count) end,
        [spawn(fun() -> receive _ -> ok end end) || _ <- lists:seq(1, Room() - '$free')],
        Free = Room(),
        io:format("~p free: ~P~n", [Free, application:ensure_all_started(ssl), 6]),
        halt().'
    echo "status $?"
done
```

It prints `Kernel pid terminated (application_controller)` and `status 1`, then `status 124` from the timeout, then `Kernel pid terminated (logger)` and `status 1`, then `3 free: {error,{ssl,{{...},...}}}` and `status 0`.

**Expected behavior**

Each start answers `{error, Reason}`, `Reason` holding the refused spawn's `system_limit`, and the application controller, the logger and the caller live on.

**Affected versions**

OTP 29, erts 17.1.1, kernel 11.0.4, ssl 11.7.8, on Linux x86_64.

### 18. `beam_lib:chunks/2,3` raises, and `beam_lib:md5/1` answers `{'EXIT', _}`, for a module whose atom chunk it cannot read

Filed 2026-11-15 as [erlang/otp#12220](https://github.com/erlang/otp/issues/12220). A contributor's fix, [#12299](https://github.com/erlang/otp/pull/12299), against `maint`, is open on 2026-11-28, and was acknowledged with a thumbs-up that day. Found on 2026-11-09 (the log's *A Compiled Module the Host Cannot Read*); Ernest reads a chunk and a digest through `ern_chunk`, which takes both answers as the error.

**Title:** beam_lib:chunks/2,3 raises badmatch, and beam_lib:md5/1 returns {'EXIT', ...}, for a malformed atom chunk

**Describe the bug**

`beam_lib:chunks/2,3` and `beam_lib:md5/1` are specified to answer `{ok, _}` or `{error, beam_lib, Reason}`. For bytes whose atom chunk does not parse, `extract_module/2` raises: an `AtU8` chunk of no bytes, a name in it that is not UTF-8, or a name longer than the chunk. `scan_beam1/2` catches the raise with `catch` and passes on only a tuple tagged `error`, so it returns the `'EXIT'` tuple as a result. `read_chunk_data/3`'s match `{ok, Module, Chunks} = scan_beam(...)` then raises `badmatch`. `read_chunk_data/2` catches throws alone, so `chunks/2` raises, and `md5/1`, which calls under `catch`, returns the `'EXIT'` tuple.

**To Reproduce**

```sh
erl -noshell -eval '
    Bad = <<"FOR1", 12:32, "BEAM", "AtU8", 0:32>>,
    io:format("~P~n", [try beam_lib:chunks(Bad, [atoms]) catch C:R -> {raised, C, R} end, 7]),
    io:format("~P~n", [beam_lib:md5(Bad), 7]),
    halt().'
```

It prints `{raised,error,{badmatch,{'EXIT',...}}}` and `{'EXIT',{{badmatch,{'EXIT',...}},[...]}}`.

**Expected behavior**

Both answer `{error, beam_lib, {invalid_chunk, File, "AtU8"}}`, a reason the spec names.

**Affected versions**

OTP 29, erts 17.1.1, stdlib 8.1.1, on Linux x86_64.

**Additional context**

A file cut short at any length is answered with an error. Of the 10,384 copies of a compiled module of 2,596 bytes with one byte set to 0, 127, 128 or 255, 19 raised, each in the atom chunk.

### 19. A load past the module, export or fun table's limit ends the emulator, and the system limits page names none of the three

Filed 2026-11-15 as [erlang/otp#12221](https://github.com/erlang/otp/issues/12221). Found on 2026-11-10 (the log's *A Load Past the Host's Limits*); Ernest's report states the end (§11.2), and the runtime says a limit's four fifths before it.

**Title:** Loading code past the module, export or fun table's limit terminates the emulator, and the system limits page names none of the three limits

**Describe the bug**

The emulator holds at most 65,536 module names, 524,288 export entries and 524,288 fun entries, and gives none back. A load that would pass one of them terminates the emulator with status 1, `no more index entries in module_code (max=65536)`, `export_staged_index (max=524288)` or `fun_staged_index (max=524288)`. `erlang:load_module/2` and `code:load_binary/3` do not answer an error.

The Efficiency Guide's *System Limits* names neither the three limits nor the termination. The atom table's limit is named there, and *Common Caveats* says the emulator terminates when it is reached, so a reader is warned of the atoms alone.

**To Reproduce**

```sh
erl +S 1 -noshell -eval '
    {ok, m0000000, Beam} = compile:forms([{attribute, 1, module, m0000000}], [binary]),
    Load = fun Load(N) ->
                   Name = iolist_to_binary(io_lib:format("m~7..0B", [N])),
                   Module = binary_to_atom(Name),
                   {module, Module} =
                       erlang:load_module(Module, binary:replace(Beam, <<"m0000000">>, Name)),
                   Load(N + 1)
           end,
    Load(1).'
echo "status $?"
```

After about two minutes it prints `no more index entries in module_code (max=65536)` and `status 1`.

**Expected behavior**

A load that would pass a table's limit answers `{error, system_limit}`, as `spawn` raises `system_limit` at the process limit. Failing that, *System Limits* names the three limits and says the emulator terminates past each, as *Common Caveats* says of the atoms.

**Affected versions**

OTP 29, erts 17.1.1, on Linux x86_64.

**Additional context**

Modules of 2,000 exported functions each, loaded one after another, end it at the export table, and modules of 2,000 funs each at the fun table, each with its own line above and status 1.

### 20. `gen_tcp:listen/2` keeps a backlog's low 16 bits

Filed 2026-11-15 as [erlang/otp#12222](https://github.com/erlang/otp/issues/12222). Found on 2026-11-10 (the log's *A Listener's Backlog*); Ernest gives the host 65535, the largest it keeps whole (E.18).

**Title:** gen_tcp:listen/2 silently takes the {backlog, N} option modulo 65536, so 65536 listens with a backlog of 0

**Describe the bug**

The `backlog` option is documented as a non-negative integer. A value past 65535 is not refused and not lowered to the system's limit: its low 16 bits are passed to `listen(2)`. On Linux, which lowers a larger backlog to `net.core.somaxconn` itself, `{backlog, 65536}` listens with a backlog of 0 and `{backlog, 65541}` with 5, where `{backlog, 65535}` listens with the system's 4096.

**To Reproduce**

```sh
erl -noshell -eval '
    [begin
         {ok, L} = gen_tcp:listen(0, [{backlog, B}, {ip, {127,0,0,1}}]),
         {ok, P} = inet:port(L),
         io:format("~p -> ~s", [B, os:cmd("ss -Hltn sport = :" ++ integer_to_list(P))]),
         gen_tcp:close(L)
     end || B <- [65535, 65536, 65541]],
    halt().'
```

It prints the listening sockets' backlogs, `ss`'s third column: 4096, 0 and 5.

**Expected behavior**

A backlog past what the option can carry is refused with `{error, einval}`, or passed whole for the system to lower, as `listen(2)` does with any larger value.

**Affected versions**

OTP 29, erts 17.1.1, on Linux x86_64.

### 21. `string:prefix/2` disagrees with `string:to_graphemes/1` on where a prefix may end

Filed 2026-11-15 as [erlang/otp#12223](https://github.com/erlang/otp/issues/12223). Closed on 2026-12-21 as fixed in OTP's `master` by [#12312](https://github.com/erlang/otp/pull/12312), with report 4, for OTP 30, in no release yet; the report stays until Ernest requires a release that holds the fix. Found on 2026-11-10 by the release review's bench (the log's *The Release Review Before 0.10.0*); Ernest keeps `String.stripPrefix` in Ernest over its own graphemes (E.5).

**Title:** string:prefix/2 answers nomatch for a prefix that is a whole grapheme cluster, and matches a prefix that ends inside one

**Describe the bug**

`string:prefix/2` is documented as grapheme-aware: it matches the prefix against the string's grapheme clusters, as `string:to_graphemes/1` splits them. It disagrees with `to_graphemes/1` both ways. A pair of regional indicators is one cluster to `to_graphemes/1`, and `prefix/2` answers `nomatch` for a prefix that is exactly that pair. A consonant, a virama and a consonant are one cluster to `to_graphemes/1`, and `prefix/2` matches a prefix that ends after the virama, inside the cluster. Over 1,000,000 random texts and prefixes from an alphabet of combining marks, ZWJ, regional indicators, Hangul jamo and Devanagari, the two disagreed on 135.

**To Reproduce**

```sh
erl -noshell -eval '
    io:format("~p ~p~n", [string:prefix(<<"\x{1F1EA}\x{1F1EA}\x{1F1F8}"/utf8>>, <<"\x{1F1EA}\x{1F1EA}"/utf8>>),
                          string:to_graphemes(<<"\x{1F1EA}\x{1F1EA}\x{1F1F8}"/utf8>>)]),
    io:format("~p ~p~n", [string:prefix(<<"\x{915}\x{94D}\x{915}"/utf8>>, <<"\x{915}\x{94D}"/utf8>>),
                          string:to_graphemes(<<"\x{915}\x{94D}\x{915}"/utf8>>)]),
    halt().'
```

It prints `nomatch [[127466,127466],127480]`, where the prefix is the first cluster whole, and `<<224,164,149>> [[2325,2381,2325]]`, where the prefix ends inside the one cluster.

**Expected behavior**

`prefix/2` matches a prefix exactly where it is a run of the string's leading grapheme clusters as `to_graphemes/1` gives them: the first case answers `<<"\x{1F1F8}"/utf8>>`, and the second `nomatch`.

**Affected versions**

OTP 29, erts 17.1.1, on Linux x86_64.

### 22. A termination signal sent to a port's program before it runs is lost

Filed 2026-11-17 as [erlang/otp#12234](https://github.com/erlang/otp/issues/12234). Found on 2026-11-15 by the flake hunt of MVP 4.16's item 62; the log's *A Program Named Before It Runs*. `src/toolchain/cli/test/ern_cli_tests.erl`'s `signal_jobs_take_any_mode_test` says how Ernest's tests meet it.

**Title:** SIGTERM sent to a port program's os_pid right after open_port/2 returns is silently discarded

**Describe the bug**

`erl_child_setup` ignores `SIGTERM`, and the process it forks for a port's program ignores it too until its first act sets it back to the default. The forker writes the child's number to the emulator as soon as `fork()` returns, and `open_port/2` returns once the emulator has read it. So `erlang:port_info(Port, os_pid)` can answer before the child has run. A `SIGTERM` sent to that number in between is discarded, as an ignored signal is, and the program runs on with nothing pending. A supervisor or a test that stops a program it has just started waits for an end that never comes.

**To Reproduce**

```sh
erl -noshell -eval '
    process_flag(trap_exit, true),
    Kill = open_port({spawn_executable, "/bin/sh"},
                     [{args, ["-c", "while read n; do kill -TERM $n; echo; done"]}]),
    Round = fun() ->
        Cat = open_port({spawn_executable, "/bin/cat"}, [exit_status]),
        {os_pid, N} = erlang:port_info(Cat, os_pid),
        port_command(Kill, integer_to_list(N) ++ "\n"),
        receive {Kill, {data, _}} -> ok end,
        try port_command(Cat, "alive") catch error:badarg -> ok end,
        receive
            {Cat, {data, _}} -> port_close(Cat), lived;
            {Cat, {exit_status, 143}} -> ended;
            {'\''EXIT'\'', Cat, epipe} -> ended
        end
    end,
    Lived = length([x || _ <- lists:seq(1, 1000), Round() =:= lived]),
    io:format("~b of 1000 lived on after SIGTERM~n", [Lived]),
    halt().'
```

A shell reads each `cat`'s number, sends it `kill -TERM` and answers once `kill` has returned. The `cat` is then written to, and one that echoes ran past the signal. A `cat` the signal ended reports status 143, or ends its port with `epipe` where the write finds it gone before its status arrives (#12233).

On an idle machine of 24 hardware threads, 20 runs printed between 199 and 932. Pinned to one processor with `taskset -c 5`, 3 runs printed 11, 24 and 60. Beside 24 busy loops, 5 runs printed between 102 and 397. With the number taken once the `cat` has echoed, by a `port_command(Cat, "running")` and its `{data, _}` before `port_info/2`, none of 5,000 lived on idle, and none of 2,000 beside the loops.

Each `cat` that lived on held no pending signal, by `SigPnd` and `ShdPnd` in `/proc/N/status`, no longer ignored `SIGTERM`, and ended with status 143 at a second `SIGTERM`.

**Expected behavior**

A `SIGTERM` sent to the number `port_info/2` gives ends the program, however soon it is sent. The forker could keep `SIGTERM` blocked across `fork()`, as it already keeps `SIGCHLD`, and the child unblock it once it has set the default: one sent in between then stays pending, and ends the child.

**Affected versions**

OTP 29, erts 17.1.1, on Linux x86_64.

**Additional context**

The lines are the same at OTP-29.1.2 and at master (c25c17d). In `erl_child_setup.c`, `main` ignores `SIGTERM` (lines 520 to 527), forks (line 588) and writes the child's number to the port's pipe at once (line 599). The child's `start_new_child` sets the default as its first act (lines 200 to 208). In `sys_drivers.c`, `ready_input` reads the number, sets `os_pid` and acknowledges the open (lines 1296 to 1332). The forker blocks `SIGCHLD` across the fork at line 584, and the child releases it at line 359. `erl_child_setup` has ignored `SIGTERM` since #1730, which fixed #3574.

POSIX leaves it to the system whether a signal that is blocked and ignored stays pending. Linux 6.12 keeps it: a copy of the forker's pattern in C lost between 9,970 and 9,999 of each 10,000 signals without the block, and none of 30,000 with it.

Under load the window can outlast a `kill` that forks a shell. With `os:cmd("kill -TERM " ++ integer_to_list(N))` in place of the shell that reads the numbers, 2 runs beside 24 busy loops printed 3 and 13, and 3 runs on an idle machine printed 0.

### 23. A write to a port whose program has ended loses the program's exit status

Filed 2026-11-17 as [erlang/otp#12233](https://github.com/erlang/otp/issues/12233). Found on 2026-11-17 by the probe of MVP 4.16's item 69, beside 22; the log's *A Termination Lost With OTP Alone*. Nothing of Ernest's meets it, since the runtime's helper keeps its input open until the runtime closes it (the log's *The Hangup's Order*).

**Title:** A port opened with exit_status closes with epipe and never sends {exit_status, N} when a write finds its program gone

**Describe the bug**

`open_port/2`'s `exit_status` option sends `{Port, {exit_status, Status}}` when the external program exits. Where the program has exited and the port is written to before the status has arrived, the write fails with `EPIPE`, the port closes with `{'EXIT', Port, epipe}`, and the status is never sent. The documentation of `open_port/2` says that errors arising when sending to such a port are reported as `{'EXIT', Port, PosixCode}`, and nothing says that the error takes the status with it. A program that asks for the status and writes to its program cannot tell one that exited 0 from one that failed, and one that waits for the status waits for ever.

**To Reproduce**

```sh
erl -noshell -eval '
    process_flag(trap_exit, true),
    Round = fun() ->
        P = open_port({spawn_executable, "/bin/sh"},
                      [exit_status, {args, ["-c", "echo; exit 3"]}]),
        receive {P, {data, _}} -> ok end,
        try port_command(P, "x") of
            true -> receive
                        {P, {exit_status, 3}} -> status;
                        {'\''EXIT'\'', P, epipe} -> {epipe, P}
                    end
        catch error:badarg -> closed
        end
    end,
    Rounds = [Round() || _ <- lists:seq(1, 1000)],
    True = open_port({spawn_executable, "/bin/true"}, [exit_status]),
    receive {True, {exit_status, 0}} -> ok end,
    Lost = [P || {epipe, P} <- Rounds,
                 receive {P, {exit_status, _}} -> false after 0 -> true end],
    io:format("~b of 1000 never sent exit_status~n", [length(Lost)]),
    halt().'
```

Each round's `sh` writes a line and exits with status 3, and the port is written to once the line has come. A write that comes before the program has exited is taken, and the status follows. One that comes after fails with `epipe`. Once the rounds are done, a `/bin/true` port's status is awaited: it takes the same path through `erl_child_setup` behind every status of the rounds, so a status still on its way has come by then.

On a machine of 24 hardware threads, at a load average near 1.3, 10 runs printed between 190 and 511. Pinned to one processor with `taskset -c 5`, 3 runs printed 686, 753 and 741. In no run did a status come after an `epipe`. The same rounds without the write sent every status, in 4 runs of 1,000. Each program whose status was lost had been reaped by the end of its run, none left in `/proc`.

**Expected behavior**

`{Port, {exit_status, 3}}` is sent in every round. A port opened with `exit_status` whose write fails could wait for the status before it closes, as it already waits at the end of the program's output, and then close with `epipe`. Failing that, the documentation of `exit_status` says that a write's error closes the port without the status.

**Affected versions**

OTP 29, erts 17.1.1, on Linux x86_64.

**Additional context**

The lines are the same at OTP-29.1.2 and at master (c25c17d). In `sys_drivers.c`, `output` writes to the program at once, and on an error other than `EINTR` and `EAGAIN` calls `driver_failure_posix` (lines 1177 to 1185), which closes the port. `ready_output` does the same for a write it had queued (lines 1482 to 1490).

The status is reported in one place, `port_inp_failure`, at the end of the program's output (lines 1242 to 1252). There the port waits where the status has not come (line 1233), until `spawn_control` has it from `erl_child_setup` (lines 743 to 753). A write's error does not wait. `erl_child_setup` reaps the program and sends its status (lines 612 to 634), and `forker_sigchld` hands it to the port as a control (lines 1713 to 1726). `erts_port_task_schedule` aborts that control once the port is gone (`erl_port_task.c`, lines 1472 and 1624 to 1639). This reading of the code was not traced.

A program ended by a signal meets the same. A `cat` was sent a `kill -TERM` once it had echoed, so that a `SIGTERM` sent before the program runs is not what is seen (#12234). The `cat` was written to once the `kill -TERM` had returned. Of the 6,375 writes that found the port open, over 10 runs of 1,000 rounds, 1,406 lost the status.

The tracker's other reports of a lost `exit_status`, #11278 (fixed by #11285 and #11298) and #10411, involve no write.

### 24. A TLS distribution connection given up by the tick goes down 10 s later while its socket is full

Filed 2026-11-17 as [erlang/otp#12235](https://github.com/erlang/otp/issues/12235). Found on 2026-11-17 by the diagnosis of MVP 4.16's item 98; the log's *A Connection That Cannot Drain*. Ernest's nodes meet it: §12.6 says that the loss is run once the host has closed the connection, and `docs/design/nodes.md`'s *A loss* says when the host does.

Answered on 2026-11-18 as a likely duplicate of #12212, with #12237 as its fix, and the answer acknowledged with a thumbs-up on 2026-11-22. It is half of one: the receiver stops with `{shutdown, net_tick_timeout}`, which #12237's `close_timeout/1` answers with 5000, so the alert's wait stays and only the wait for the peer's close goes. With #12237's source changes applied to ssl 11.7.8, this report's `sh repro.sh tls full 8` printed `nodedown` 5.001 s after the owner's end, and 10.002 s without them, on 2026-11-21. Replied so on the issue the same day, asking whether the distribution's close can take a timeout of 0.

**Title:** nodedown comes 10 s after net_tick_timeout on a TLS distribution connection whose socket is full

**Describe the bug**

With `-proto_dist inet_tls`, a connection whose peer has fallen silent is given up on time: its owner, the ticker, exits with `net_tick_timeout`. The node is told only when the connection's controller, its `tls_sender`, ends. Where the socket's queue is full, that is 10 s later, and `net_kernel:monitor_nodes/2`'s `nodedown` comes then.

The sender is linked to the ticker and traps exits, so the ticker's end reaches it as an `'EXIT'` message. With the socket's queue full, the sender is in `gen_tcp:send/2`, in `prim_inet:send/4`'s receive for the port's reply, and reads no other message.

The ssl receiver monitors the ticker and stops at its end. Its `terminate/3` first asks the sender for a close alert by `tls_sender:send_and_ack_alert/2`, which the sender cannot answer, and which gives up after 5 s. It then shuts the socket's write side and waits 5 s in `gen_tcp:recv/3` for the peer's close, which a silent peer never sends. Only the receiver's end closes the socket's port. The sender's send then returns, the sender reads the `'EXIT'` and stops, and `nodedown` follows.

The 10 s are the same at a `net_ticktime` of 8 and of 60. Over plain TCP with the socket as full, and over TLS with nothing queued, `nodedown` comes within 1 ms of the ticker's end. The two waits are those of #12212, reached here from the ticker's end instead of from `ssl:close/2`.

**To Reproduce**

```sh
#!/bin/sh
# Usage: sh repro.sh tls|tcp full|idle [net_ticktime]
PROTO=$1 FILL=$2 TICK=$3
D=$(mktemp -d)
cd "$D" || exit 1
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=repro \
    -keyout key.pem -out cert.pem 2>/dev/null
cat > dist.conf <<EOF
[{server, [{certfile, "$D/cert.pem"}, {keyfile, "$D/key.pem"}]},
 {client, [{verify, verify_none}]}].
EOF
cat > a.erl <<'EOF'
-module(a).
-export([main/1]).

main([Fill]) ->
    [_, Host] = string:split(atom_to_list(node()), "@"),
    B = list_to_atom("repro_b@" ++ Host),
    connect(B),
    ok = global:sync(),
    BPid = erpc:call(B, os, getpid, []),
    ok = net_kernel:monitor_nodes(true, [nodedown_reason]),
    {ok, Info} = net_kernel:node_info(B),
    monitor(process, proplists:get_value(owner, Info)),
    Ctrl = proplists:get_value(B, erlang:system_info(dist_ctrl)),
    os:cmd("kill -STOP " ++ BPid),
    T0 = erlang:monotonic_time(millisecond),
    S = fun() -> (erlang:monotonic_time(millisecond) - T0) / 1000 end,
    Fill =:= "full" andalso
        spawn(fun() -> fill({nobody, B}, binary:copy(<<0>>, 1 bsl 20)) end),
    receive {'DOWN', _, process, _, R1} ->
        io:format("~6.3f s  the connection's owner ended: ~p~n", [S(), R1]),
        io:format("          its controller: ~p~n", [info(Ctrl)])
    end,
    receive {nodedown, B, R2} ->
        io:format("~6.3f s  nodedown: ~p~n", [S(), R2])
    end,
    os:cmd("kill -KILL " ++ BPid),
    halt().

connect(B) ->
    case net_kernel:connect_node(B) of
        true -> ok;
        false -> receive after 100 -> connect(B) end
    end.

fill(To, Bin) ->
    case erlang:send(To, Bin, [noconnect]) of
        noconnect -> ok;
        _ -> fill(To, Bin)
    end.

info(Pid) when is_pid(Pid) ->
    erlang:process_info(Pid, [status, current_function]);
info(Port) ->
    erlang:port_info(Port, queue_size).
EOF
erlc a.erl || exit 1
[ "$PROTO" = tls ] && DIST="-proto_dist inet_tls -ssl_dist_optfile $D/dist.conf"
FLAGS="$DIST -setcookie repro ${TICK:+-kernel net_ticktime $TICK} -noshell"
erl -sname repro_b $FLAGS &
B=$!
erl -sname repro_a $FLAGS -run a main "$FILL"
kill -KILL $B 2>/dev/null
wait
```

The script makes a certificate and starts two nodes on one machine. Node a connects to b and lets `global` finish with it. It then stops b with `SIGSTOP`, and with `full` sends it 1 MB messages until the connection is lost. It prints when the connection's owner ends and when `nodedown` comes, in seconds after the stop, with the controller's state at the owner's end. a kills b before it halts, since a halt flushes the socket's queue, which a stopped b never takes.

On a machine of 24 hardware threads, `sh repro.sh tls full 8` printed this, the node's own "not responding" report left out:

```
 9.601 s  the connection's owner ended: net_tick_timeout
          its controller: [{status,waiting},
                           {current_function,{prim_inet,send,4}}]
19.604 s  nodedown: [{nodedown_reason,net_tick_timeout}]
```

- Three runs printed `nodedown` 10.003, 10.002 and 10.002 s after the owner's end, with the controller in `prim_inet:send/4` in each.
- With `net_ticktime` left at its default of 60, a run printed 74.621 s and 84.623 s.
- `sh repro.sh tls idle 8` printed 9.621 s for both.
- `sh repro.sh tcp full 8` printed 9.748 s and 9.749 s, the controller port holding 66,541 bytes.

A call trace in one run, of a fuller version of the script, showed the waits:

- The receiver called `tls_sender:send_and_ack_alert/2` at the owner's end, 9.565 s.
- It called `tls_gen_connection:close/4` at 14.566 s, then `gen_tcp:shutdown/2` and `gen_tcp:recv/3`.
- `recv` returned `{error,timeout}` at 19.567 s, and `nodedown` came at 19.568 s.

**Expected behavior**

`nodedown` comes at the ticker's end, as it does over plain TCP. Where the owner ended with `net_tick_timeout`, the peer has answered nothing for the tick's whole time, so neither the alert nor the peer's close can be expected. The receiver could close the socket at once. The sender's send would then return at once, and the sender would stop on the owner's reason.

**Affected versions**

OTP 29.1.2, erts 17.1.1, ssl 11.7.8, on Linux x86_64.

**Additional context**

The lines are the same at OTP-29.1.2 and at master (1d0578e). Master's line numbers are given in parentheses where they differ.

- In `inet_tls_dist.erl`, `hs_data_ssl/2` links the ticker to the sender, the connection's controller (line 120).
- In `tls_sender.erl`, an `'EXIT'` from a linked process stops the sender with `{shutdown, Reason}` (lines 522 to 535; 526 to 539). Its distribution data goes through `tls_socket:send/4` to `gen_tcp:send/2` (`tls_socket.erl`, lines 84 and 85), and so to `prim_inet:send/4`'s selective receive (`prim_inet.erl`, lines 587 to 619).
- In `ssl_gen_statem.erl`, the receiver stops at its user's `'DOWN'` under `erl_dist` (lines 900 to 903; 904 to 907). `terminate/3`'s clause for the `connection` state sends the close alert, then calls `close({close, ?DEFAULT_TIMEOUT}, ...)` (lines 1240 to 1251; 1244 to 1255).
- In `tls_gen_connection.erl`, `send_sync_alert/2` calls `tls_sender:send_and_ack_alert/2` (lines 522 to 529; 526 to 533). That is a `gen_statem:call` with `?DEFAULT_TIMEOUT`, 5000 (`tls_sender.erl`, lines 156 and 157; `ssl_internal.hrl`, line 58). `close/4` shuts the write side and calls `recv(Socket, 0, Timeout)` (lines 532 to 544; 536 to 548).
- Over plain TCP the socket's port is the controller. `erts_deliver_port_exit` takes the connection down at the owner's exit signal, before it flushes the port (`io.c`, line 3915; 3921).

#11730 also stopped a TLS distribution peer mid-send, on the 27 branch. It reported a crash of `tls_sender`, fixed in 27.3.4.19, and nothing of a delay.

### 25. A `'DOWN'` overtakes the message its process was sending to another node, where the exit's reason is an immediate term

Filed 2026-11-22 as [erlang/otp#12265](https://github.com/erlang/otp/issues/12265). Found on 2026-11-18 by the probe of MVP 4.16's item 121; the log's *A Down Follows the Send*. Nothing of Ernest's runtime meets it, since every end it gives a program's process has a tuple for its reason but a return's `normal`, and a process that returns waits in no send. Foreign code that ends an Ernest process with the host's own exit and an immediate reason meets it, and such an end is the host's (§6.9, §12.2).

**Title:** A process killed while its send to another node waits at a busy buffer has its 'DOWN' arrive before the message, when the exit reason is an immediate term

**Describe the bug**

A process whose send to another node waits at a busy distribution buffer can be ended by an exit signal before the send is done. Where the exit's reason is an immediate term, a process on that node that monitors the sender receives the `'DOWN'` before the message. The immediate terms include `kill`, `shutdown`, any other atom, a small integer, `[]` and a local pid. Where the reason is a tuple, a big integer or a binary, the monitoring process receives the message first. The message arrives in both cases.

The message and the `'DOWN'` are signals from the same process to the same process, and the message is sent first. The Reference Manual's *Processes* (`system/doc/reference_manual/ref_man_processes.md`, *Delivery of Signals*) says: "The only signal ordering guarantee given is the following: if an entity sends multiple signals to the same destination entity, the order is preserved". The sentence goes on: "that is, if `A` sends a signal `S1` to `B`, and later sends signal `S2` to `B`, `S1` is guaranteed not to arrive after `S2`." The same page says that the `down` signal is "Sent by a monitored process or port that terminates".

A `gen_server:call` from another node meets it where the reply waits so. A server ended by `exit(Pid, kill)`, or by a supervisor's `shutdown` while it does not trap exits, makes the call exit with `killed` or `shutdown` though the reply was sent, and the reply is dropped. A server that traps exits ends only once its send is done, so a supervisor's `shutdown` keeps the order until its time runs out and the supervisor kills the child.

**To Reproduce**

```sh
#!/bin/sh
# Usage: sh repro.sh large|small|call REASON, where REASON is tuple or an atom
KIND=$1 WHY=$2
D=$(mktemp -d)
cd "$D" || exit 1
cat > a.erl <<'EOF'
-module(a).
-export([main/1, sink/0, caller/2, init/1, handle_call/3, handle_cast/2]).

main([Kind, Why]) ->
    [_, Host] = string:split(atom_to_list(node()), "@"),
    B = list_to_atom("repro_b@" ++ Host),
    connect(B),
    BPid = erpc:call(B, os, getpid, []),
    erlang:system_monitor(self(), [busy_dist_port]),
    Reason = case Why of "tuple" -> {shutdown, repro}; _ -> list_to_atom(Why) end,
    Big = binary:copy(<<0>>, 64 bsl 20),
    Sender = held(Kind, B, BPid, Big),
    io:format("sender at its end: ~p~n",
              [erlang:process_info(Sender, [status, current_function])]),
    Ref = monitor(process, Sender),
    exit(Sender, Reason),
    receive {'DOWN', Ref, process, Sender, _} -> ok end,
    os:cmd("kill -CONT " ++ BPid),
    receive {seen, Seen} -> io:format("on b: ~p~n", [Seen]) end,
    halt().

%% The sender, held at the busy buffer in its send to b, which is stopped.
held("large", B, BPid, Big) ->
    Sender = sender(B),
    os:cmd("kill -STOP " ++ BPid),
    Sender ! {send, {message, Big}},
    busy(Sender),
    Sender;
held("small", B, BPid, Big) ->
    Sender = sender(B),
    os:cmd("kill -STOP " ++ BPid),
    Ctrl = proplists:get_value(B, erlang:system_info(dist_ctrl)),
    {ok, [{high_watermark, High}]} = inet:getopts(Ctrl, [high_watermark]),
    Filler = spawn(fun() -> {nobody, B} ! Big end),
    full(Filler, Ctrl, High),
    Second = spawn(fun() -> {nobody, B} ! Big end),
    busy(Second),
    Sender ! {send, {message, <<"small">>}},
    receive
        {monitor, Sender, busy_dist_port, _} -> Sender;
        {sent, Sender} ->
            os:cmd("kill -CONT " ++ BPid),
            io:format("not held: the queue took it~n"),
            halt()
    end;
held("call", B, BPid, Big) ->
    {ok, Server} = gen_server:start(?MODULE, {self(), Big}, []),
    spawn(B, ?MODULE, caller, [Server, self()]),
    receive {called, Server} -> ok end,
    os:cmd("kill -STOP " ++ BPid),
    Server ! reply,
    busy(Server),
    Server.

sender(B) ->
    Sink = spawn(B, ?MODULE, sink, []),
    Main = self(),
    Sender = spawn(fun() -> receive {send, M} -> Sink ! M end,
                            Main ! {sent, self()},
                            receive after infinity -> ok end end),
    Sink ! {watch, Sender, self()},
    receive {watching, Sink} -> Sender end.

busy(Pid) ->
    receive {monitor, Pid, busy_dist_port, _} -> ok end.

%% The connection's port holds what the socket refuses, and b, stopped,
%% takes nothing, so a port past its high watermark stays busy.
full(Filler, Ctrl, High) ->
    busy(Filler),
    case erlang:port_info(Ctrl, queue_size) of
        {queue_size, N} when N >= High -> ok;
        _ -> full(Filler, Ctrl, High)
    end.

%% b may not be up yet.
connect(B) ->
    case net_kernel:connect_node(B) of
        true -> ok;
        false -> receive after 100 -> connect(B) end
    end.

%% On b: what comes from the sender, in the order it comes.
sink() ->
    receive {watch, Pid, From} -> monitor(process, Pid), From ! {watching, self()} end,
    From ! {seen, [receive {message, Bin} -> {message, byte_size(Bin)};
                           {'DOWN', _, process, _, R} -> {'DOWN', R} end
                   || _ <- [1, 2]]}.

%% On b: a call to the server on a.
caller(Server, Driver) ->
    Driver ! {seen, try gen_server:call(Server, get, infinity) of
                        Reply -> {reply, byte_size(Reply)}
                    catch exit:{R, _} -> {exit, R}
                    end}.

init(State) -> {ok, State}.
handle_call(get, _From, {Driver, Big} = State) ->
    Driver ! {called, self()},
    receive reply -> ok end,
    {reply, Big, State}.
handle_cast(_, State) -> {noreply, State}.
EOF
erlc a.erl || exit 1
FLAGS="-setcookie repro -noshell -pa $D"
erl -sname repro_b $FLAGS &
B=$!
erl -sname repro_a $FLAGS -run a main "$KIND" "$WHY"
kill -KILL $B 2>/dev/null
wait
```

The script starts two nodes on one machine. Node a connects to b, starts a sender and a process on b that monitors it, and stops b with `SIGSTOP`. It ends the sender with `exit(Sender, Reason)` once the system monitor has reported `busy_dist_port` for it, waits for its own monitor's `'DOWN'`, and runs b again with `SIGCONT`. It prints what b's process received, in the order it came.

- With `large`, the sender sends b's process 64 MB.
- With `small`, the sender sends 5 bytes, below a fragment's 64 KB. Two other processes first send 64 MB each to b. The first fills the socket until the connection's port holds its high watermark. The second then fills the queue to its busy limit, so that the 5 bytes are not queued when the sender is held.
- With `call`, a `gen_server` on a answers a call from a process on b with 64 MB, and is ended while the reply waits. The caller's result is printed.

On a machine of 24 hardware threads, `sh repro.sh large kill` printed:

```
sender at its end: [{status,running},
                    {current_function,{erts_internal,dsend_continue_trap,1}}]
on b: [{'DOWN',killed},{message,67108864}]
```

- `large` and `small` each printed the `'DOWN'` first in 5 runs of 5 with `kill` and in 5 of 5 with `repro_stop`, an atom of the script's own. With `tuple` each printed the message first, `[{message,67108864},{'DOWN',{shutdown,repro}}]`, in 5 of 5.
- `call shutdown` printed `on b: {exit,shutdown}` and `call kill` printed `on b: {exit,killed}`, each in 3 runs of 3. `call tuple` printed `on b: {reply,67108864}` in 3 of 3.
- With `small`'s first filler alone, the 5 bytes were queued at once and arrived before the `'DOWN'` with `kill`, in 10 runs of 10. The sender was in `erlang:bif_return_trap/2` at its end.

**Expected behavior**

The `'DOWN'` arrives after the whole message, whatever the exit's reason, as it does with a tuple. The exit could tell the monitors on other nodes once it has finished the send it took over, for an immediate reason as it does for any other.

**Affected versions**

OTP 29.1.2, erts 17.1.1, on Linux x86_64.

**Additional context**

The lines are the same at OTP-29.1.2 and at master (6324707). Master's line numbers are given in parentheses.

- In `erl_process.c`, `erts_proc_exit_handle_monitor` (line 13798; 13795) runs in the exit's phase `ERTS_CONTINUE_EXIT_MONITORS` (line 14560; 14557). Where `is_immed(reason)`, it sends the `'DOWN'` of a monitor from another node at once (line 13847; 13844), through `erts_dsig_prepare` with no process, which ignores the busy state (`dist.c`, line 3274; 3296). Otherwise it puts the monitor in `dist_monitors` (line 13881; 13878).
- A process ended in a fragmented send has `F_FRAGMENTED_SEND`, and the exit takes over the send's state (lines 14522 to 14532; 14519 to 14529). The phase `ERTS_CONTINUE_EXIT_DIST_SEND` finishes the send (lines 14601 to 14637; 14598 to 14634), and only then does `ERTS_CONTINUE_EXIT_DIST_MONITORS` tell the monitors in `dist_monitors` (lines 14657 to 14671; 14654 to 14668).
- In `dist.c`, `erts_dsig_send` queues a message's fragments only while the queue holds less than the busy limit, 1 MB by default (lines 3625 to 3644; 3647 to 3666). Where fragments remain it sets `F_FRAGMENTED_SEND` and yields with them held (lines 3743 to 3750; 3765 to 3772). A message of one fragment sent while the queue holds its limit is held whole so. One sent below the limit is queued before its sender is suspended (lines 3673 to 3693; 3695 to 3715), and keeps its order.
- `erts_proc_exit_handle_link` takes the same branch on `is_immed(reason)` (line 14115; 14112), so an exit signal through a link to another node can overtake the message too. This was read and not shown.

No earlier report of this was found on the tracker.

### 26. `erlang:disconnect_node/1` holds `net_kernel`, and every connection's tick, while the connection's controller cannot take its exit

Filed 2026-11-22 as [erlang/otp#12266](https://github.com/erlang/otp/issues/12266). Found on 2026-11-19 by the reading of MVP 4.16's item 108; the log's *What a Peer's Worker Waits On*. Ernest's nodes no longer meet it. A reload that removes a peer, a frame a node cannot read and the gateway's refusal at a full table of processes end the connection by `net_kernel:async_disconnect/1`, which does not wait (§12.5, §12.6). The code's comment at each says why.

**Title:** erlang:disconnect_node/1 blocks net_kernel, and every tick and connection with it, until the connection's controller handles its exit

**Describe the bug**

`erlang:disconnect_node/1` calls `net_kernel:disconnect/1`, a `gen_server` call with no timeout. `net_kernel` sends the connection's controller the exit signal `disconnect`, and then waits in a selective receive for the controller's `'EXIT'`, with no timeout. While it waits it handles no other message.

A controller that traps exits takes the signal as a message, and ends only once it reads it. Over TLS the controller is ssl's `tls_sender`, which traps exits. Where the peer reads nothing and the socket's queue is full, the sender waits in `prim_inet:send/4`'s receive for the port's reply, and reads no other message (#12235). The disconnect then lasts until the peer reads again.

Meanwhile:

- `net_kernel` passes no `tick` to the connections. No peer is ticked, and none is given up for its silence: not the one whose connection is being ended, so that nothing ends the wait but that peer reading again. Every other peer that hears nothing else from the node gives the node up after `net_ticktime`.
- Every call to `net_kernel` waits, `connect_node/1`, `get_net_ticktime/0`, another `disconnect_node/1` and another node's `net_adm:ping/1` among them. A new connection's setup waits in `dist_util`, which asks `net_kernel` to mark it pending.
- The caller of `erlang:disconnect_node/1` waits too.

`net_kernel:async_disconnect/1`, which `global` uses, sends the same signal and returns at once; `net_kernel` handles the `'EXIT'` when it comes. Its documentation is hidden.

**To Reproduce**

```sh
#!/bin/sh
# Usage: sh repro.sh sync|async [net_ticktime]
MODE=$1 TICK=${2:-8}
D=$(mktemp -d)
cd "$D" || exit 1
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=repro \
    -keyout key.pem -out cert.pem 2>/dev/null
cat > dist.conf <<EOF
[{server, [{certfile, "$D/cert.pem"}, {keyfile, "$D/key.pem"}]},
 {client, [{verify, verify_none}]}].
EOF
cat > a.erl <<'EOF'
-module(a).
-export([main/1, c/0]).

main([Mode, Tick]) ->
    [_, Host] = string:split(atom_to_list(node()), "@"),
    [B, C] = [list_to_atom(Name ++ "@" ++ Host) || Name <- ["repro_b", "repro_c"]],
    connect(B),
    connect(C),
    BPid = erpc:call(B, os, getpid, []),
    Ctrl = proplists:get_value(B, erlang:system_info(dist_ctrl)),
    os:cmd("kill -STOP " ++ BPid),
    spawn(fun() -> fill({nobody, B}, binary:copy(<<0>>, 1 bsl 20)) end),
    sending(Ctrl),
    Wait = 3 * list_to_integer(Tick) * 1000,
    T0 = erlang:monotonic_time(millisecond),
    S = fun() -> (erlang:monotonic_time(millisecond) - T0) / 1000 end,
    {repro_c, C} ! {t0, self(), erlang:system_time(millisecond)},
    Self = self(),
    Disconnecting = spawn(fun() ->
                              R = case Mode of
                                      "sync" -> erlang:disconnect_node(B);
                                      "async" -> net_kernel:async_disconnect(B)
                                  end,
                              Self ! {disconnected, R}
                          end),
    io:format("~6.3f s  ~s disconnect of b sent; b's controller: ~p~n",
              [S(), Mode, erlang:process_info(Ctrl, [status, current_function])]),
    Asking = spawn(fun() -> Self ! {ticktime, net_kernel:get_net_ticktime()} end),
    receive
        {disconnected, R1} -> io:format("~6.3f s  the disconnect returned ~p~n", [S(), R1])
    after 1000 -> ok
    end,
    receive
        {ticktime, T1} -> io:format("~6.3f s  get_net_ticktime/0 returned ~p~n", [S(), T1])
    after 1000 -> ok
    end,
    receive after Wait -> ok end,
    io:format("~6.3f s  connected: ~p~n", [S(), nodes(connected)]),
    io:format("          net_kernel: ~p~n", [info(whereis(net_kernel))]),
    io:format("          the disconnect's caller: ~p~n", [info(Disconnecting)]),
    io:format("          get_net_ticktime/0's caller: ~p~n", [info(Asking)]),
    os:cmd("kill -CONT " ++ BPid),
    io:format("~6.3f s  b continued~n", [S()]),
    receive
        {disconnected, R2} -> io:format("~6.3f s  the disconnect returned ~p~n", [S(), R2])
    after 5000 -> ok
    end,
    os:cmd("kill -KILL " ++ BPid),
    halt().

%% Run on c: when a's connection goes down, in seconds after a's disconnect.
c() ->
    register(repro_c, self()),
    ok = net_kernel:monitor_nodes(true, [nodedown_reason]),
    receive {t0, A, T0} ->
        receive {nodedown, Node, Why} when Node =:= node(A) ->
            io:format("~6.3f s  on c, nodedown of a: ~p~n",
                      [(erlang:system_time(millisecond) - T0) / 1000, Why])
        end
    end,
    receive after infinity -> ok end.

connect(Node) ->
    case net_kernel:connect_node(Node) of
        true -> ok;
        false -> receive after 100 -> connect(Node) end
    end.

fill(To, Bin) ->
    case erlang:send(To, Bin, [noconnect]) of
        noconnect -> ok;
        _ -> fill(To, Bin)
    end.

%% Until the controller waits in its send to the socket, whose queue is full.
sending(Ctrl) ->
    case info(Ctrl) of
        [{status, waiting}, {current_function, {prim_inet, send, 4}}, _] -> ok;
        _ -> receive after 10 -> sending(Ctrl) end
    end.

info(Pid) ->
    erlang:process_info(Pid, [status, current_function, messages]).
EOF
erlc a.erl || exit 1
FLAGS="-proto_dist inet_tls -ssl_dist_optfile $D/dist.conf -setcookie repro -connect_all false
       -kernel net_ticktime $TICK -noshell"
erl -sname repro_b $FLAGS &
B=$!
erl -sname repro_c $FLAGS -s a c &
C=$!
erl -sname repro_a $FLAGS -run a main "$MODE" "$TICK"
kill -KILL $B $C 2>/dev/null
wait
```

The script makes a certificate and starts three nodes on one machine, with `net_ticktime` 8 and `global`'s mesh off. Node a connects to b and c. It stops b with `SIGSTOP`, sends it 1 MB messages until b's controller waits in its send, and then ends b's connection with `erlang:disconnect_node/1`, or with `net_kernel:async_disconnect/1` given `async`. It asks `net_kernel:get_net_ticktime/0` once. Three ticktimes later it prints the nodes it is connected to and the state of `net_kernel` and of the two callers, continues b, and prints when the disconnect returns. Node c prints when its connection to a goes down. Times are in seconds after the disconnect.

On a machine of 24 hardware threads, `sh repro.sh sync` printed this, c's own "not responding" report left out:

```
 0.000 s  sync disconnect of b sent; b's controller: [{status,waiting},
                                                      {current_function,
                                                       {prim_inet,send,4}}]
 9.671 s  on c, nodedown of a: [{nodedown_reason,net_tick_timeout}]
26.006 s  connected: [repro_b@nike]
          net_kernel: [{status,waiting},
                       {current_function,{net_kernel,disconnect_ctrlr,3}},
                       {messages,
                           [{'$gen_call',
                                {<0.118.0>,#Ref<0.769519162.3919052808.11084>},
                                ticktime},
                            tick,tick,tick,tick,tick,
                            {'EXIT',<0.114.0>,shutdown},
                            {'EXIT',<0.111.0>,shutdown},
                            tick,tick,tick,tick,tick,tick,tick,tick]}]
          the disconnect's caller: [{status,waiting},
                                    {current_function,{gen,do_call,4}},
                                    {messages,[]}]
          get_net_ticktime/0's caller: [{status,waiting},
                                        {current_function,{gen,do_call,4}},
                                        {messages,[]}]
26.009 s  b continued
26.016 s  the disconnect returned true
```

- Three runs of `sync` printed c's `nodedown` of a at 9.671, 9.694 and 9.661 s, a sound connection given up for the ticks a held back. The disconnect returned 7, 2 and 4 ms after b continued, 26 s after it was sent. `get_net_ticktime/0` returned in none of them while b was stopped.
- Three runs of `async` printed the disconnect returning at 0.003, 0.004 and 0.004 s and `get_net_ticktime/0` returning 8 at the same moment. By 24 s a was connected to c alone, the tick having given b up, and c's connection to a went down only at a's halt, with `shutdown`.
- That a dial and another node's ping wait too was read, and not shown here.

**Expected behavior**

`erlang:disconnect_node/1` does not hold `net_kernel` while the controller has not ended. Either `net_kernel` handles the controller's `'EXIT'` when it comes, as it does for `async_disconnect/1`, and replies to the caller then, or the caller waits outside `net_kernel`. A connection that cannot take its exit then holds no other, and the tick gives it up as it gives up any silent peer.

**Affected versions**

OTP 29.1.2, erts 17.1.1, kernel 11.0.4, ssl 11.7.8, on Linux x86_64.

**Additional context**

The lines are the same at OTP-29.1.2 and at master (c81e92f). Master's line numbers are given in parentheses.

- In `erlang.erl`, `disconnect_node/1` calls `net_kernel:disconnect/1` (line 11658; 11879).
- In `net_kernel.erl`, `disconnect/1` is `request({disconnect, Node})` (line 696; 697), a `gen_server:call` with `infinity` (line 745; 746). `handle_call({disconnect, Node}, ...)` calls `do_disconnect(Node, State, false)` (lines 1186 to 1189; 1187 to 1190). `disconnect_ctrlr/3` sends `exit(Ctrlr, disconnect)` and, where it is not asked to be asynchronous, receives `{'EXIT', Ctrlr, Reason}` with no `after` (lines 2135 to 2147; 2136 to 2148).
- `handle_info(tick, State)` sends `{self(), tick}` to each connection's owner (lines 1638 to 1644; 1639 to 1645), whose loop in `dist_util.erl` checks the peer's silence and ticks it at that message (line 651; 653).
- `async_disconnect/1` casts `{async_disconnect, Node}` (lines 699 and 700; 700 and 701), which calls `do_disconnect(Node, State, true)` (lines 1355 to 1358; 1356 to 1359). `global.erl` calls it (lines 1115, 1521 and 1568; 1117, 1523 and 1570).

#5708 met the same wait from another side: a `tls_sender` that ignored the exit while its handshake was not done held `net_kernel` until the connection closed. Its fix, #5711, has the sender assert the distribution's mode by another reference, and leaves `net_kernel`'s wait without a limit. #4931 met another of `net_kernel`'s waits for an `'EXIT'` with no limit, at an `accept_pending` whose old owner had ended already; its fix, #4934, skips that wait for an owner `net_kernel` no longer holds.

### 27. The destructive update pass appends in place to a literal binary

Filed 2026-11-22 as [erlang/otp#12267](https://github.com/erlang/otp/issues/12267). Found on 2026-11-20 by `make test-typed`; the log's *A Literal Binary Grown in Place*. Ernest no longer meets it: the emitter compiles every module with `no_ssa_opt_destructive_update`, and the code's comment at `ern_compile:compiled/2` says why. Closed on 2026-12-09, the pass turned off in every release since 27: OTP 29.2, released that day, holds the fix (its compiler note OTP-20589, CVE-2026-133560). The option goes once Ernest requires 29.2; `literal_grown_in_place_test` asks the host whether its pass runs, and passes on 29.1 and 29.2.

**Title:** Segfault: an append rewritten to `private_append` on a literal `<<>>` taken from a literal tuple

**Describe the bug**

The destructive update pass rewrites a `bs_create_bin` `append` to `private_append` when its first fragment is a unique, appendable variable that dies with the instruction. It then tracks that variable back to where it was made, to replace a literal there by a writable binary. Where the variable is `get_tuple_element` of a literal tuple, the tracking stops without patching anything, and the append stays rewritten. The emulator then runs `private_append` on the literal `<<>>`, reads it as a sub-binary of a writable binary, and ends with a segmentation fault.

**To Reproduce**

`t.erl`:

```erlang
-module(t).
-export([f/1]).

f(B) ->
    <<(element(1, case B of true -> {<<>>} end))/binary>>.
```

```
$ erlc t.erl && erl -noshell -eval 'io:format("~p~n", [t:f(true)]), halt().'
Segmentation fault
$ erlc +no_ssa_opt_destructive_update t.erl && erl -noshell -eval 'io:format("~p~n", [t:f(true)]), halt().'
<<>>
```

`erlc -S t.erl` shows the literal given to `private_append`:

```
{bs_create_bin,{f,0},0,0,256,{x,0},
               {list,[{atom,private_append},1,8,nil,{literal,<<>>},{atom,all}]}}.
```

The `case` is needed: without it `sys_core_fold` turns the fragment into the literal `<<>>` itself, which the pass replaces by a `bs_init_writable`, and the module runs. The binary must be empty: `{<<"a">>}` compiles to `append`, since only an empty binary's type is appendable. A second segment is not needed, and with one the module still faults.

**Expected behavior**

`t:f(true)` returns `<<>>`.

**Affected versions**

OTP 29.1.2, erts 17.1.1, compiler 10.0.7, on Linux x86_64. The clauses named below are the same in OTP 27.3.4.19 and 28.5.0.8, and on `maint` and `master`, which were read and not run.

**Additional context**

In `beam_ssa_destructive_update.erl`, `fai_i/4` accepts the append: its first fragment, `_3 = get_tuple_element {<<>>}, 0`, is unique and dies with it, and its type is appendable. `fiv_track_value_in_fun/6` then follows `_3`, but its `get_tuple_element` clause matches a variable tuple only, `[#b_var{}=Tuple,#b_literal{val=Idx}]`. The literal tuple falls to the catch-all clause, whose comment holds such a path unreachable for an appendable bitstring, so no literal is patched, and `patch_is/5` rewrites the append all the same.

In the emulator, `erts_bs_private_append_checked` (`erl_bits.c`) checks that its binary is a sub-binary of a writable one by `ASSERT` alone, and reads the `BinRef` from the words that follow the literal. What ends the emulator therefore depends on those words: a larger module with the same instruction ended with `binary_alloc: Cannot allocate 21050432664586 bytes of memory (of type "binary")` instead.

The same shape through a list's head makes the compiler fail instead, since the `get_hd` clause matches the literal list and finds no type annotation:

```erlang
f(B) -> <<(hd(case B of true -> [<<>>] end))/binary>>.
```

```
Sub pass ssa_opt_destructive_update
t.erl: internal error in pass beam_ssa_opt:
exception error: no match of right hand side value #{location => {"t.erl",4},arg_types => #{}}
  in function  beam_ssa_destructive_update:fiv_track_value_in_fun/6 (beam_ssa_destructive_update.erl:390)
```

#6851 met the same rewrite by another path, a fragment that could be other than a bitstring. Its fix has the pass rewrite only a fragment typed as a bitstring alone, which an empty literal is. #12249, open, is another fault of the pass at a literal tuple, which the compiler meets in `patch_literal_tuple/6` for a tuple a function returns. The module here compiles, and faults when it runs.

Found by a generator of random well-typed programs in a compiler that emits Erlang. A field selected from a record that a conditional builds became `element/2` of a `case` the compiler reduced to one literal tuple.

### 29. `file:read_file_info/1,2` gives an inode's low 32 bits

Filed 2026-11-28 as [erlang/otp#12301](https://github.com/erlang/otp/issues/12301). Found on 2026-11-22 (the log's *A Copy Onto Itself*), read in erts and shown with OTP alone on 2026-11-28; the log's *Four More Reports for OTP*. A search of OTP's tracker on 2026-11-28 found no earlier issue. Ernest meets it where it tells that two paths name one file by their device and inode: the shell's two startup files (`ern_shell:is_same_file/2`, a line of [`known_issues.md`](known_issues.md)) and a job's standard error against `JOURNAL_STREAM` (`ern_cli:is_journal/0`).

**Title:** file:read_file_info/1,2 returns the low 32 bits of an inode number

**Describe the bug**

The `inode` of a `#file_info{}` is documented as the inode number, a non-negative integer. The NIF keeps it in 32 bits: `efile_fileinfo_t` declares `Uint32 inode` (`erts/emulator/nifs/common/prim_file_nif.h`, line 88), `unix_prim_file.c` assigns `st_ino` to it (line 733), and `prim_file_nif.c` builds the term with `enif_make_uint` (line 1013). Where `ino_t` is 64 bits, a file whose inode number is 2^32 or more is given its low 32 bits, and two files of one device whose numbers agree there are given one number. XFS, CephFS, NFS and an overlay with `xino` give such numbers.

A program that tells whether two names are one file by `major_device` and `inode` then takes two files for one. A program that compares the number with what another program printed takes one file for two. `logger_std_h` compares a file's inode with the one it opened to learn that its log was replaced.

**To Reproduce**

On Linux, as any user where user namespaces are allowed, an overlay whose lower layer is another file system than its upper:

```sh
mkdir low up work mnt
unshare -Urm sh -c '
    mount -t tmpfs tmpfs low && echo hello > low/a &&
    mount -t overlay overlay -o lowerdir=low,upperdir=up,workdir=work,xino=on,userxattr mnt &&
    stat -c "stat(1): %i" mnt/a &&
    erl -noshell -eval "
        {ok, Info} = file:read_file_info(\"mnt/a\"),
        io:format(\"file:read_file_info/1: ~p~n\", [element(12, Info)]),
        halt()."'
```

It prints:

```
stat(1): 9223372036854775810
file:read_file_info/1: 2
```

**Expected behavior**

The inode number whole, as `stat(2)` gives it: 9223372036854775810.

**Affected versions**

OTP 29.1.3, erts 17.1.2, on Linux x86_64.

### 31. `ssl:shutdown/2` of the writing side sends no `close_notify`

Filed 2026-11-28 as [erlang/otp#12302](https://github.com/erlang/otp/issues/12302). Found on 2026-11-21 by the build of MVP 4.16's item 100 (the log's *The Close Follows the Last Byte*), and shown with OTP alone on 2026-11-28; the log's *Four More Reports for OTP*. A search of OTP's tracker on 2026-11-28 found no earlier issue. Nothing of Ernest's calls it: a socket over TLS ends by `ssl:shutdown/2` of both ways, which sends the alert, and `ssl:close/1` (`ern_tcp:lingering/6`; E.18).

**Title:** ssl:shutdown(Socket, write) shuts the TCP connection's writing side without sending close_notify, so the peer reads a truncated stream

**Describe the bug**

`ssl:shutdown(Socket, write)` is documented to close the socket for writing while reading from it is still possible. It calls the transport's `shutdown` alone: in `ssl_gen_statem:handle_call/4` the clause for `read_write` sends a `close_notify` alert first, and the clause every other `How` takes does not. The peer then reads the end of the TCP stream with no `close_notify` before it, which TLS has it take for a truncation. RFC 8446, section 6.1, says: "Each party MUST send a "close_notify" alert before closing its write side of the connection, unless it has already sent some error alert." Once the writing side is shut, a later `ssl:close/1` cannot send the alert either.

A client that reads a response to the end of the stream reports an error for a response that arrived whole. Python's `ssl` raises "EOF occurred in violation of protocol", and curl exits with status 56.

**To Reproduce**

The certificate and its key are in `cert.pem` and `key.pem`, as `openssl req -x509 -newkey rsa:2048 -nodes -keyout key.pem -out cert.pem -days 2 -subj /CN=localhost` writes them. `shut.erl` sends `hello` through a relay that prints the type and the length of the last two TLS records the server sent before its side of the stream ended:

```erlang
-module(shut).
-export([main/0]).

main() ->
    {ok, _} = application:ensure_all_started(ssl),
    [run(Version, Stop) || Version <- ['tlsv1.3', 'tlsv1.2'], Stop <- [shutdown, close]],
    halt().

run(Version, Stop) ->
    {ok, Listener} = ssl:listen(0, [{certfile, "cert.pem"}, {keyfile, "key.pem"},
                                    {active, false}, {versions, [Version]}]),
    {ok, {_, ServerPort}} = ssl:sockname(Listener),
    Port = relay(ServerPort, self()),
    spawn(fun() ->
              {ok, Client} = ssl:connect("localhost", Port, [{verify, verify_none}, {active, false}]),
              ssl:recv(Client, 0), ssl:recv(Client, 0)
          end),
    {ok, Accepted} = ssl:transport_accept(Listener),
    {ok, Socket} = ssl:handshake(Accepted),
    ok = ssl:send(Socket, "hello"),
    ok = case Stop of
             shutdown -> ssl:shutdown(Socket, write);
             close -> ssl:close(Socket)
         end,
    receive {records, Records} -> io:format("~s ~-8s ~w~n", [Version, Stop, Records]) end,
    ssl:close(Listener).

relay(ServerPort, Owner) ->
    {ok, Listener} = gen_tcp:listen(0, [binary, {active, false}]),
    {ok, Port} = inet:port(Listener),
    spawn(fun() ->
              {ok, Client} = gen_tcp:accept(Listener),
              {ok, Server} = gen_tcp:connect("localhost", ServerPort, [binary]),
              ok = inet:setopts(Client, [{active, true}]),
              relay(Client, Server, <<>>, Owner)
          end),
    Port.

relay(Client, Server, Sent, Owner) ->
    receive
        {tcp, Client, Bytes} ->
            gen_tcp:send(Server, Bytes),
            relay(Client, Server, Sent, Owner);
        {tcp, Server, Bytes} ->
            gen_tcp:send(Client, Bytes),
            relay(Client, Server, <<Sent/binary, Bytes/binary>>, Owner);
        {tcp_closed, Server} ->
            All = records(Sent),
            Owner ! {records, lists:nthtail(length(All) - 2, All)},
            gen_tcp:close(Client);
        {tcp_closed, Client} ->
            relay(Client, Server, Sent, Owner)
    end.

records(<<Type, _:16, Size:16, _:Size/binary, Rest/binary>>) -> [{Type, Size} | records(Rest)];
records(<<>>) -> [].
```

`erlc shut.erl && erl -noshell -s shut main` prints:

```
tlsv1.3 shutdown [{23,69},{23,22}]
tlsv1.3 close    [{23,22},{23,19}]
tlsv1.2 shutdown [{22,40},{23,29}]
tlsv1.2 close    [{23,29},{21,26}]
```

After `ssl:close/1` the server's last record is the alert, 19 bytes of type 23 over TLS 1.3 and a record of type 21 over TLS 1.2, after the record that holds `hello`. After `ssl:shutdown(Socket, write)` the last record is the one that holds `hello`.

**Expected behavior**

`ssl:shutdown(Socket, write)` sends `close_notify` before it shuts the transport's writing side, as `ssl:shutdown(Socket, read_write)` does, so that the peer reads an orderly end.

**Affected versions**

OTP 29.1.3, erts 17.1.2, ssl 11.7.9, on Linux x86_64.

### 35. A process suspended just before its `receive ... after` timeout is due never wakes

Filed 2026-11-28 as [erlang/otp#12300](https://github.com/erlang/otp/issues/12300). Found on 2026-11-28 by a probe for MVP 4.18's item 1, a closer that looks at its socket a millisecond after the look before (the log's *The Closer Looks Sooner*). Under it, four tests that hold the closer by `erlang:suspend_process/1` never ended. A search of OTP's tracker on 2026-11-28 found no earlier issue. Nothing of Ernest's meets it but a test, since the runtime suspends only a process it is killing. The exit ends that process, or, for one that traps exits, reaches it as a message once it is let go. The processes a kill suspends that trap exits, a socket's, a listener's and a running program's, wait in no `after`.

Labeled `stalled` by OTP. On 2026-12-17 another user, who met it in a test suite, posted its cause. The paused process timer of OTP 28.0 (#8670) resumes a timeout due within the tick by a flag that a waiting process never reads. The timeout was lost in 187 of 1,000 suspends on 29.2 and in none on 27.3, and the comment gives two candidate fixes in `erts_resume_paused_proc_timer()`.

**Title:** A process suspended in the last half millisecond before its receive timeout is due stays waiting forever after erlang:resume_process/1

**Describe the bug**

A process waits in `receive after 20 -> ... end`. Another process suspends it with `erlang:suspend_process/1`, sleeps 50 ms and resumes it. Suspended 19.0 ms into the wait or earlier, it wakes once resumed, though its timeout passed while it was suspended. Suspended from about 19.5 ms into the wait until the timeout fires, it never runs again. `process_info/2` then shows it `waiting` in the `receive`, and a message that matches no clause, sent after the resume, does not wake it either.

So a suspension at a moment not chosen can lose a process in a loop of short waits. It is lost in about half of the runs at a wait of 1 ms, and in a sixth at 5 ms. `erlang:suspend_process/1` is documented for debugging only, and a process that a debugger or a test suspended is then lost for good, with nothing to say so.

**To Reproduce**

`lost_at.erl`:

```erlang
-module(lost_at).
-export([main/1]).

main([After, At]) ->
    T = list_to_integer(After),
    A = list_to_integer(At),
    Lost = length([x || _ <- lists:seq(1, 40), once(T, A) =/= woke]),
    io:format("a wait of ~p ms, suspended ~p us into it: ~p of 40 never woke~n", [T, A, Lost]),
    halt().

once(T, A) ->
    Self = self(),
    P = spawn(fun() -> Self ! {waiting, self()}, receive after T -> Self ! {woke, self()} end end),
    receive {waiting, P} -> ok end,
    Start = erlang:monotonic_time(microsecond),
    spin(Start + A),
    true = erlang:suspend_process(P),
    timer:sleep(50),
    true = erlang:resume_process(P),
    Outcome = receive {woke, P} -> woke after T + 500 -> lost end,
    exit(P, kill),
    Outcome.

spin(Until) ->
    case erlang:monotonic_time(microsecond) >= Until of
        true -> ok;
        false -> spin(Until)
    end.
```

```sh
erlc lost_at.erl
for at in 5000 19000 19500 19900 20000 20300; do erl -noshell -run lost_at main 20 $at; done
```

The six runs printed 0, 0, 10, 39, 40 and 40 of 40. At 20600 the process had ended before the suspension, which raised `badarg`. A wait of 200 ms suspended 150 ms into it lost none of 40.

A process looped over `receive stop -> ok after 1 -> Parent ! {tick, self()}, tick(Parent, 1) end`. It was suspended a random 1 to 20 ms after its start and resumed 50 ms later. It sent no further tick in 106 of 200 runs, in 98 of 200 with `+S 1`, and in 33 of 200 at a wait of 5 ms.

**Expected behavior**

A resumed process whose timeout has passed runs again.

**Affected versions**

OTP 29.1.3, erts 17.1.2, on Linux x86_64.

### 36. A passive `ssl:recv/2,3` after a `close_notify` that came between two reads waits for the transport's close

Not filed as an issue of its own: it is part of [erlang/otp#12296](https://github.com/erlang/otp/issues/12296), another's, open since 2026-11-27, which names the clause, and a [comment of 2026-11-28](https://github.com/erlang/otp/issues/12296#issuecomment-7244237114) gives it the reproduction below. Found on 2026-11-28 by a test that failed 2 runs of 100, `close_sends_its_record_before_the_run_ends`, whose far end read by `ssl:recv/3`; the log's *A Far End's Read Missed the Record*. Nothing of Ernest's meets it but a test's far end, which reads by `{active, once}` since that day: a socket's process reads so too, and `ssl_gen_statem:handle_active_option/5` heeds the alert (`ern_tcp_tests:tls_taken/2`).

**Describe the bug**

Where a `close_notify` comes to a passive socket while no `ssl:recv` waits, `tls_gen_connection:handle_alerts/2` keeps the connection and notes the alert as `socket_tls_closed = true`. `ssl_gen_statem:passive_receive/3` has a clause for that field where it holds an alert, and none for `true`. So the next `ssl:recv` waits for the transport, and answers `{error, closed}` only when the peer closes it. The connection's process then ends with `{shutdown, transport_closed}`. A read that waited as the alert came answers at once, and the process ends with `{shutdown, peer_close}`. The reader sends no `close_notify` of its own while the `ssl:recv` waits, so a peer that keeps the TCP connection, as `ssl:close/2` with a new controller does, waits out its time.

**To Reproduce**

A server sends `hello` and hands its socket back with `ssl:close(Socket, {self(), 2000})`. A passive client reads `hello` and then reads again, at once or 200 ms later:

```erlang
-module(late_close).
-export([main/0]).

main() ->
    {ok, _} = application:ensure_all_started(ssl),
    Chain = #{root => [{digest, sha256}, {key, {namedCurve, secp256r1}}], intermediates => [],
              peer => [{digest, sha256}, {key, {namedCurve, secp256r1}}]},
    #{server_config := Config} =
        public_key:pkix_test_data(#{server_chain => Chain, client_chain => Chain}),
    Keys = [Option || {Name, _} = Option <- Config, lists:member(Name, [cert, key])],
    [io:format("~p~n", [run(Keys, Wait)]) || Wait <- [0, 200]],
    halt().

run(Keys, Wait) ->
    {ok, Listener} = ssl:listen(0, [binary, {active, false} | Keys]),
    {ok, {_, Port}} = ssl:sockname(Listener),
    Self = self(),
    spawn(fun() ->
              {ok, Accepted} = ssl:transport_accept(Listener),
              {ok, Server} = ssl:handshake(Accepted),
              ok = ssl:send(Server, <<"hello">>),
              Self ! closing,
              Self ! {downgraded, ssl:close(Server, {self(), 2000})}
          end),
    {ok, Client} = ssl:connect("localhost", Port, [binary, {active, false},
                                                  {verify, verify_none}]),
    receive closing -> ok end,
    timer:sleep(Wait),
    {ok, <<"hello">>} = ssl:recv(Client, 0),
    Before = erlang:monotonic_time(millisecond),
    Closed = ssl:recv(Client, 0),
    Ms = erlang:monotonic_time(millisecond) - Before,
    Downgraded = receive {downgraded, Answer} -> Answer end,
    ssl:close(Listener),
    {Wait, Closed, Ms, Downgraded}.
```

`erlc late_close.erl && erl -noshell -s late_close main` prints the client's delay, what its second read answered, the milliseconds that read took, and what the server's `ssl:close/2` answered:

```
{0,{error,closed},41,{ok,#Port<0.7>}}
{200,{error,closed},1799,{error,timeout}}
```

With `{versions, ['tlsv1.2']}` in the client's options both lines wait, 1960 and 1800 ms, each with `{error,timeout}`. After a peer's `ssl:shutdown(Socket, read_write)` behind 4 MB, a passive reader's process of the connection ended with `{shutdown, transport_closed}` in 100 runs of 100.

**Expected behavior**

A read after the alert answers `{error, closed}` at once, as a read that waited does, and the connection ends as the peer's close.

**Affected versions**

OTP 29.1.3, erts 17.1.2, ssl 11.7.9, on Linux x86_64.

## To be filed

No report waits to be filed.

## No action planned from us

### 28. A caught error reads a run of frames of one call site whole, whatever the backtrace depth

Not filed, and no action is planned from us: on 2026-12-20 the user decided not to put it to OTP (the log's *Report 28 Not Filed, and Item 167 Waits*).

Found on 2026-11-01 as a cost of `Json.parse` that grew with the caller's stack (the log's *The Four Libraries*), read in erts and measured on 2026-11-22; the log's *The Raise's Walk Reported*. A search of OTP's tracker on 2026-11-22 found no earlier issue. On 2026-12-18 `gather_stacktrace` read the same in OTP-29.2 and on `maint`, and a second search found no earlier issue. The report was then written around a reader of JSON Lines, since `json:decode` has no form that answers a bad line without a raise (the log's *OTP Is Sent Only What a Program Meets*). Ernest meets it wherever a primitive takes the host's raise beneath a recursion: `Json.parse` in `List.map` or in a program's own recursion, and `String.toInt` in `List.map`, which item 167 weighs.

On 2026-12-20 a reader who knows the BEAM well judged it worth fixing, a wart more than a bug, whose reason OTP's maintainers should give. So the report opens with one raise's cost by the stack's shape and asks why the walk reads the run whole.

**Title:** A caught error's cost grows with the depth of a body recursion below it

**Describe the bug**

A caught error costs time in proportion to the frames of a body recursion below it, with the default `backtrace_depth` of 8 and a catch that never asks for the stack trace. One raise beneath a million frames that return to one call site costs 631 µs. Beneath a million frames that alternate between two call sites it costs 0.05 µs, as it does with no frames at all.

The time goes to the stack trace that is saved when the error is raised, through `save_stacktrace` and `gather_stacktrace` ([beam_common.c#L782](https://github.com/erlang/otp/blob/OTP-29.2/erts/emulator/beam/beam_common.c#L782)). `gather_stacktrace` stops once it has `backtrace_depth` entries, but it only records an entry when the return address differs from the previous one ([L817](https://github.com/erlang/otp/blob/OTP-29.2/erts/emulator/beam/beam_common.c#L817)). Frames that return to one place count as one entry, so the loop goes on to the bottom of the run, a little over half a nanosecond per frame here.

A program meets this wherever it catches an error inside a body recursion. `json:decode/1` raises on input that isn't JSON, and there is no form of it that returns an error instead. So reading JSON Lines, where a line may be cut short, looks like this:

```erlang
[try json:decode(Line) catch error:_ -> invalid end || Line <- Lines]
```

A list comprehension is a body recursion, so line K is decoded on top of K frames, and the time grows with the square of the lines. With one line in a hundred broken, 320,000 lines take 0.5 s against 62 ms when none is, and with one in ten they take 4.5 s. `lists:map/2` behaves the same, and so does `process_info(Pid, current_stacktrace)`, which uses the same walk (`erts_save_stacktrace`).

**To Reproduce**

`walk.erl`, with the default `backtrace_depth` of 8:

```erlang
-module(walk).
-export([main/0]).

%% Each line decoded, and a line that is not JSON answered as invalid.
decoded(Lines) ->
    [try json:decode(Line) catch error:_ -> invalid end || Line <- Lines].

%% Depth frames that return to one call site, then Fun.
same(0, Fun) -> Fun();
same(Depth, Fun) -> 1 + same(Depth - 1, Fun).

%% Depth frames that return to two call sites in turn, then Fun.
one(0, Fun) -> Fun();
one(Depth, Fun) -> 1 + two(Depth - 1, Fun).
two(0, Fun) -> Fun();
two(Depth, Fun) -> 1 + one(Depth - 1, Fun).

raises(0) -> ok;
raises(Count) -> try json:decode(<<"{">>) catch error:_ -> ok end, raises(Count - 1).

%% What Fun answers, run in a process of its own.
in_process(Fun) ->
    {Pid, Ref} = spawn_monitor(fun() -> exit({answer, Fun()}) end),
    receive {'DOWN', Ref, process, Pid, {answer, Answer}} -> Answer end.

micros(Fun) ->
    Start = erlang:monotonic_time(microsecond),
    Fun(),
    erlang:monotonic_time(microsecond) - Start.

%% The milliseconds decoded/1 takes over Count lines, where every Every-th
%% line is cut short.
lines(Count, Every) ->
    Lines = [case N rem Every of
                 0 -> <<"{\"id\": 1,">>;
                 _ -> <<"{\"id\": 1}">>
             end || N <- lists:seq(1, Count)],
    in_process(fun() -> micros(fun() -> decoded(Lines) end) / 1000 end).

%% The microseconds one caught error costs beneath Depth frames of Shape.
raise(Shape, Depth) ->
    in_process(fun() ->
        Self = self(),
        Shape(Depth, fun() -> Self ! micros(fun() -> raises(1000) end), 0 end),
        receive Micros -> Micros / 1000 end
    end).

main() ->
    io:format("decoded/1 over N lines, milliseconds~n~10s ~12s ~12s ~12s~n",
              ["lines", "none bad", "1 in 100 bad", "1 in 10 bad"]),
    [io:format("~10B ~12.1f ~12.1f ~12.1f~n",
               [Count, lines(Count, Count + 1), lines(Count, 100), lines(Count, 10)])
     || Count <- [20000, 40000, 80000, 160000, 320000]],
    io:format("one caught error, microseconds~n~10s ~14s ~15s~n",
              ["frames", "one call site", "two call sites"]),
    [io:format("~10B ~14.2f ~15.2f~n", [Depth, raise(fun same/2, Depth), raise(fun one/2, Depth)])
     || Depth <- [0, 1000, 10000, 100000, 1000000]],
    halt().
```

```
$ erlc walk.erl && erl -noshell -pa . -run walk main
decoded/1 over N lines, milliseconds
     lines     none bad 1 in 100 bad  1 in 10 bad
     20000          9.2          9.4         31.0
     40000         12.9         21.4         96.6
     80000         19.6         50.1        295.0
    160000         34.1        142.6       1120.7
    320000         62.3        502.1       4454.8
one caught error, microseconds
    frames  one call site  two call sites
         0           0.07            0.06
      1000           0.71            0.09
     10000           6.23            0.07
    100000          61.41            0.09
   1000000         631.18            0.05
```

**Expected behavior**

I'd expect a caught error to cost about the same however deep the stack below it is, as it already does when the frames alternate between two return addresses.

Is there a reason the walk reads a run of one return address to its bottom, when `backtrace_depth` already bounds what it keeps? If not, a bound on the frames it looks at would keep the cost flat, and the trace would stop partway through a very long run instead of showing what lies below it. There may be a better way.

**Affected versions**

Measured on OTP 29.1.3 (erts 17.1.2, JIT) on Linux x86_64. `gather_stacktrace` is the same in OTP-29.2 and on `maint`.

**Additional context**

Only the entries above the run can stop the walk early, so a lower `backtrace_depth` hides the problem and a higher one doesn't help. With `erlang:system_flag(backtrace_depth, D)`, 80,000 lines with one in ten broken take about 15 ms for D up to 3, and about 290 ms for D from 4 to 64.

### 30. `inet:parse_strict_address/1` takes a sign in an IPv4 field

Not filed, and no action is planned from us: Ernest's `Tcp.ipAddress` answers `None` for a text that holds `+` or `-` before it asks the host (`src/stdlib/tcp.ern`; E.18). Found on 2026-11-26 by the build of `Tcp.address`, now `Tcp.ipAddress` (the log's *The Applications' Lines Built*), and shown again on 2026-11-28; the log's *Four More Reports for OTP*. A search of OTP's tracker on 2026-11-28 found no earlier issue.

**Title:** inet:parse_strict_address/1,2 and inet:parse_ipv4strict_address/1 accept a sign in an IPv4 field: "+1.2.3.4", "-0.0.0.0"

**Describe the bug**

The strict parsers take an IPv4 address as four decimal fields, with no short form and no leading zero: `inet_parse.erl` heads the code "Parse IPv4 strict dotted decimal address, no leading zeros". A field is not held to digits. `inet_parse:ipv4_field/4` gathers up to three characters, whatever they are, and gives them to `list_to_integer/2`, which reads a sign; a value below 0 is refused after it. So `"+1.2.3.4"` and `"1.+2.3.4"` are `{1,2,3,4}`, and `"-0.0.0.0"` is `{0,0,0,0}`, where a leading zero, `"01.2.3.4"`, is refused. `inet:parse_address/1` and `inet:parse_ipv4_address/1` take the same texts.

A program that asks for the strict form to hold one text for one address, a list of allowed addresses or a count by address, is given one address under several texts.

**To Reproduce**

```sh
erl -noshell -eval '
    [io:format("~-10s ~p~n", [Text, inet:parse_strict_address(Text)])
     || Text <- ["1.2.3.4", "+1.2.3.4", "1.+2.3.4", "-0.0.0.0", "01.2.3.4"]],
    halt().'
```

It prints:

```
1.2.3.4    {ok,{1,2,3,4}}
+1.2.3.4   {ok,{1,2,3,4}}
1.+2.3.4   {ok,{1,2,3,4}}
-0.0.0.0   {ok,{0,0,0,0}}
01.2.3.4   {error,einval}
```

**Expected behavior**

`{error, einval}` for a field that holds a character that is no decimal digit, as for a field with a leading zero.

**Affected versions**

OTP 29.1.3, erts 17.1.2, kernel 11.0.4, on Linux x86_64.

### 32. `dialyzer --raw` ends with `function_clause` on a warning of a module that names no file

Not filed, and no action is planned from us: only `make dialyzer` over Ernest's compiled units meets it, which name no source file (a line of [`known_issues.md`](known_issues.md)). Found on 2026-11-22 by `make dialyzer` over the compiled units (the log's *A Result Never Empty, Counted*), and shown with OTP alone on 2026-11-28; the log's *Four More Reports for OTP*. A search of OTP's tracker on 2026-11-28 found no earlier issue.

**Title:** dialyzer --raw crashes with function_clause in dialyzer_cl:set_warning_id/2 on a warning from a module whose abstract code has no file attribute

**Describe the bug**

A module compiled from forms that hold no `file` attribute is analyzed, and a warning of it carries `[]` for its file and no function. A compiler that writes Erlang's abstract format may make such a module. The plain output prints such a warning with an empty file name, `:3: Function f/0 has no local return`. Under `--raw`, `dialyzer_cl:set_warning_id/2` matches every warning's place as `{File, Location, MorMFA}` (`dialyzer_cl.erl`, line 708), and this one's is `{[], 3}`. So the run ends with `function_clause` and a crash dump where it would have printed the warnings.

**To Reproduce**

```sh
erl -noshell -eval '
    Forms = [{attribute, 1, module, nofile},
             {attribute, 2, export, [{f, 0}]},
             {function, 3, f, 0, [{clause, 3, [], [], [{match, 4, {integer, 4, 1}, {integer, 4, 2}}]}]}],
    {ok, nofile, Beam, _} = compile:forms(Forms, [debug_info, return]),
    ok = file:write_file("nofile.beam", Beam),
    halt().'
dialyzer --build_plt --apps erts --output_plt erts.plt
dialyzer --plt erts.plt nofile.beam
dialyzer --raw --plt erts.plt nofile.beam
```

The plain run prints two warnings, `:3: Function f/0 has no local return` and `:4: The pattern 1 can never match the type 2`. The raw run prints:

```
  Proceeding with analysis...{error,function_clause,[{dialyzer_cl,'-set_warning_id/2-inlined-0-',[{warn_return_no_exit,{[],3},{no_return,[only_normal,f,0]}}],[{file,"dialyzer_cl.erl"},{line,708}]},{lists,map,2,[{file,"lists.erl"},{line,2384}]},{dialyzer_cl,print_warnings,1,[{file,"dialyzer_cl.erl"},{line,835}]},...
```

**Expected behavior**

The raw run prints the two warnings as terms, each with the file it has, an empty one here, and the plain run names the module where a warning has no file.

**Affected versions**

OTP 29.1.3, erts 17.1.2, dialyzer 6.0.4, on Linux x86_64.

### 33. `net_kernel:setopts(new, Options)` answers `{error, enotsup}` under TLS distribution

Not filed, and no action is planned from us: nothing of Ernest's calls it, since `ern` gives the host a connection's options as it boots, by `inet_dist_connect_options` and `inet_dist_listen_options`. Found on 2026-11-17 by the build of MVP 4.16's item 98 (the log's *A Connection That Cannot Drain*), and shown again with OTP alone on 2026-11-28; the log's *Four More Reports for OTP*. A search of OTP's tracker on 2026-11-28 found no earlier issue.

**Title:** net_kernel:setopts(new, Options) returns {error, enotsup} under -proto_dist inet_tls

**Describe the bug**

`net_kernel:setopts/2` is documented to take `new` for "the distribution sockets of all future connected nodes", and to return what `inet:setopts/2` returns. For `new` it first sets the options on each listening socket through the distribution module, `Mod:setopts(LSocket, Opts)`, and answers `{error, enotsup}` where the module exports no such function (`net_kernel:setopts_on_listen/2`). `inet_tcp_dist` exports `setopts/2` and `getopts/2`, and `inet_tls_dist` exports neither. So on a node started with `-proto_dist inet_tls` the call sets nothing and answers `{error, enotsup}`, which the documentation does not name.

**To Reproduce**

With a certificate and its key in `cert.pem` and `key.pem`, and `dist.conf` holding `[{server, [{certfile, "cert.pem"}, {keyfile, "key.pem"}]}, {client, [{verify, verify_none}]}].`:

```sh
erl -noshell -sname plain \
    -eval 'io:format("~p~n", [net_kernel:setopts(new, [{nodelay, true}])]), halt().'
erl -noshell -sname tls -proto_dist inet_tls -ssl_dist_optfile dist.conf \
    -eval 'io:format("~p~n", [net_kernel:setopts(new, [{nodelay, true}])]), halt().'
```

The first prints `ok` and the second `{error,enotsup}`.

**Expected behavior**

`ok` under TLS distribution too, the options set on the listening socket and kept for the connections to come, or a sentence in the documentation that the call is not supported there.

**Affected versions**

OTP 29.1.3, erts 17.1.2, kernel 11.0.4, ssl 11.7.9, on Linux x86_64.

### 34. `net_kernel:setopts/2` answers `{error, noconnection}` for a node that `nodeup` has just named

Not filed, and no action is planned from us: nothing of Ernest's calls it now. Found on 2026-11-17 by the build of MVP 4.16's item 98 (the log's *A Connection That Cannot Drain*). That build set a linger at the gateway's `nodeup`, and a node hung where the call lost its race with the host. Shown again with OTP alone on 2026-11-28; the log's *Four More Reports for OTP*. A search of OTP's tracker on 2026-11-28 found no earlier issue.

**Title:** net_kernel:setopts(Node, Options) can return {error, noconnection} right after {nodeup, Node}, while nodes() lists Node

**Describe the bug**

`net_kernel:setopts/2` is documented to return `{error, noconnection}` "if `Node` is not a connected node". A process that subscribes with `net_kernel:monitor_nodes(true)` and sets an option on a connection as soon as it is told `{nodeup, Node}` is sometimes answered `{error, noconnection}`, with `Node` in `nodes()`. `net_kernel` answers from its own table, where a connection is `up` only once its owner has told `net_kernel` so, and the `nodeup` is sent before that. On the node that dials, 1, 4, 5 and 34 calls of 1,000 lost in four runs.

A program that sets a socket option on each new connection therefore leaves some connections without it, and is told that a node it was just told of is not connected.

**To Reproduce**

`up.erl`:

```erlang
-module(up).
-export([dial/2]).

dial(Node, Count) ->
    ok = net_kernel:monitor_nodes(true),
    Self = self(),
    Answers = lists:foldl(
        fun(_, Counted) ->
            spawn_link(fun() -> true = net_kernel:connect_node(Node), Self ! connected end),
            receive {nodeup, Node} -> ok end,
            Answer = {net_kernel:setopts(Node, [{nodelay, true}]), lists:member(Node, nodes())},
            receive connected -> ok end,
            true = erlang:disconnect_node(Node),
            receive {nodedown, Node} -> ok end,
            maps:update_with(Answer, fun(N) -> N + 1 end, 1, Counted)
        end, #{}, lists:seq(1, Count)),
    io:format("~p~n", [Answers]),
    halt().
```

```sh
erlc up.erl
erl -noshell -sname listener &
erl -noshell -sname dialer -eval "up:dial('listener@$(hostname -s)', 1000)."
```

One run printed `#{{ok,true} => 996,{{error,noconnection},true} => 4}`.

**Expected behavior**

`ok` for a node that `nodeup` has named and `nodes()` lists: the `nodeup` sent once `net_kernel` holds the connection as up, or the call answered once it does.

**Affected versions**

OTP 29.1.3, erts 17.1.2, kernel 11.0.4, on Linux x86_64.

### 37. `re:run/3` at PCRE2's heap limit answers `nomatch`, and ends the process where the match had yielded

Not filed, and no action is planned from us: no Ernest program meets it unless its pattern sets `(*LIMIT_HEAP=n)`. `Regex` passes no limit of its own, and the host's default is 20,000,000 KiB (Appendix G.13; `docs/known_issues.md`). Found on 2026-11-30 by the proposal for `libs/regex`, and shown again that day with the program below; the log's *The Heap Limit's Two Finds, One Report*. A search of OTP's tracker on 2026-11-30 found no earlier issue.

**Title:** re:run/3 with report_errors answers nomatch at PCRE2's heap limit, and raises an uncatchable internal_error where the limit is met after the match has yielded

**Describe the bug**

A match that passes PCRE2's match limit or its depth limit is answered `{error, match_limit}` or `{error, match_limit_recursion}` where `report_errors` is given. A match that passes the heap limit, `PCRE2_ERROR_HEAPLIMIT`, is answered in two other ways, by where the limit is met.

Met in the first slice of the match, it is answered `nomatch`, `report_errors` or not. `build_exec_return` in `erl_bif_re.c` names `PCRE2_ERROR_MATCHLIMIT` and `PCRE2_ERROR_RECURSIONLIMIT` and answers every other result `nomatch`. So a program is told that a text does not match where it does, and the option that reports a limit reports the other two alone.

Met after the match has yielded, it ends the process with `internal_error`, which no `try` catches. `re_run` lists `PCRE2_ERROR_HEAPLIMIT` among the results that are no match. `re_match_trap`, which resumes a match as `erlang:re_run_trap/3`, lists `PCRE2_ERROR_NOMATCH`, `PCRE2_ERROR_MATCHLIMIT` and `PCRE2_ERROR_RECURSIONLIMIT`, so the heap limit falls to its `default`, `BIF_ERROR(BIF_P, EXC_INTERNAL_ERROR)`.

The limit is PCRE2's default unless a pattern lowers it, `(*LIMIT_HEAP=n)`, which a program that takes its patterns from outside cannot rule out.

**To Reproduce**

```sh
erl -noshell -eval '
    Text = fun(N) -> <<(binary:copy(<<"ab">>, N div 2))/binary, "c">> end,
    Run = fun(Size, Pattern) ->
              {Pid, Ref} = spawn_monitor(fun() ->
                  exit(try re:run(Text(Size), Pattern, [{capture, none}, report_errors])
                       catch Class:Reason -> {caught, Class, Reason} end)
              end),
              receive
                  {_, Ref, process, Pid, {Why, [{erlang, F, _, _} | _]}} -> {Why, F};
                  {_, Ref, process, Pid, Answer} -> Answer
              end
          end,
    [io:format("~-26s on ~6w bytes: ~p~n", [Pattern, Size + 1, Run(Size, Pattern)])
     || {Size, Pattern} <- [{10000, "(a|b)*c"},
                            {10000, "(*LIMIT_MATCH=10)(a|b)*c"},
                            {10000, "(*LIMIT_DEPTH=10)(a|b)*c"},
                            {10000, "(*LIMIT_HEAP=1)(a|b)*c"},
                            {400000, "(*LIMIT_HEAP=100)(a|b)*c"}]],
    halt().'
```

It prints:

```
(a|b)*c                    on  10001 bytes: match
(*LIMIT_MATCH=10)(a|b)*c   on  10001 bytes: {error,match_limit}
(*LIMIT_DEPTH=10)(a|b)*c   on  10001 bytes: {error,match_limit_recursion}
(*LIMIT_HEAP=1)(a|b)*c     on  10001 bytes: nomatch
(*LIMIT_HEAP=100)(a|b)*c   on 400001 bytes: {internal_error,re_run_trap}
```

**Expected behavior**

The heap limit answered as the other two are: `nomatch` without `report_errors`, and an error with it, `{error, match_limit}` or a reason of its own, whether or not the match had yielded. `re:run/3`'s page names `match_limit` and `match_limit_recursion` and says nothing of the heap limit.

**Affected versions**

OTP 29.1.3, erts 17.1.2, stdlib 8.1.2, on Linux x86_64.

### 38. `uri_string:dissect_query/1` raises on a value that decodes to `&#` without a number and `;`, and decodes `&#N;` in a UTF-8 query

Not filed, and no action is planned from us: no Ernest program meets it, since `Uri.parseQuery` is Ernest's own and does not call `dissect_query`. Found on 2026-12-07 by item 232's reading of the host; the log's *A Query's Pairs Read by Ernest*. OTP's master holds the same code on that day.

**Title:** uri_string:dissect_query/1 raises function_clause on a value that decodes to "&#" not followed by digits and ";", and decodes "&#N;" in UTF-8 query strings

**Describe the bug**

After percent-decoding a name or a value, `form_urldecode/2` passes it to `base10_decode/1`, which reads each `&#` as the start of an HTML numeric character reference. `base10_decode_unicode/3` has no clause for the end of the binary, so a value that decodes to `&#` or `&#65` raises `function_clause`, and a number past Unicode's raises `badarg`. The function's spec answers `{error, Atom, Rest}` for bad input, and a server that dissects a form body sent by a client crashes on `note=%26%23`.

The decoding itself is applied to every query, UTF-8 or not. A form field holding the text `&#65;`, sent by a browser as `%26%2365%3B`, reads back as `A`. HTML 5.2 and the WHATWG URL Standard's `application/x-www-form-urlencoded` parser, which the function's documentation cites, read it back as `&#65;`.

**To Reproduce**

```sh
erl -noshell -eval '
    [io:format("~s -> ~P~n", [Q, catch uri_string:dissect_query(Q), 5])
     || Q <- ["a=%26%2365%3B", "a&#65;=1", "a=%26%23", "a=%26%2365",
              "a=%26%2399999999%3B", "a=%26%23%3B"]],
    halt().'
```

It prints:

```
a=%26%2365%3B -> [{"a","A"}]
a&#65;=1 -> [{"aA","1"}]
a=%26%23 -> {'EXIT',{function_clause,[...]}}
a=%26%2365 -> {'EXIT',{function_clause,[...]}}
a=%26%2399999999%3B -> {'EXIT',{badarg,[...]}}
a=%26%23%3B -> [{"a",[0]}]
```

**Expected behavior**

Either `[{"a","&#65;"}]`, `[{"a",[]},{"#65;","1"}]`, `[{"a","&#"}]`, `[{"a","&#65"}]`, `[{"a","&#99999999;"}]` and `[{"a","&#;"}]`, as the URL Standard's parser reads them. Or, if character references are to be decoded for a non-UTF-8 query, an `{error, ...}` answer and no raise where one does not decode.

**Affected versions**

OTP 29.1.3, erts 17.1.2, stdlib 8.1.2, on Linux x86_64.

### 39. An fd port on a descriptor that cannot be read sends nothing

Not filed, and no action is planned from us: a program meets it only where its standard input is a directory or a descriptor open for writing alone. There `Io.readLine()` and `Io.read()` wait without end, which report §12.1 states (`src/runtime/ern_stdin.erl`'s `open_input/0`). Found on 2026-11-20 (the log's *A Node's End Waits for No Send*), and reproduced with OTP alone on 2026-12-09 by item 251's reading, the log's *The Report States What the Code Does, Built*.

**Title:** An {fd, 0, 1} port on a directory or a write-only descriptor sends no data, no eof and no exit

**Describe the bug**

`open_port({fd, 0, 1}, [in, binary, eof, stream])` never sends the owner a message on a standard input that is a directory, or a descriptor open for writing only. The owner gets no data, no `eof`, and no exit with the read's error, `eisdir` or `ebadf`. The port stays open and connected. A closed descriptor and an empty file each give `eof` at once. A program that reads its standard input this way waits without end where a read of the descriptor fails, and cannot tell the wait from an input that has not come yet.

**To Reproduce**

```sh
probe='P = erlang:open_port({fd, 0, 1}, [in, binary, eof, stream]),
       R = receive M -> M after 5000 -> no_message_in_5000_ms end,
       io:format("~p ~p~n", [R, erlang:port_info(P, connected)]), halt().'
erl -noinput -eval "$probe" < /tmp         # a directory
erl -noinput -eval "$probe" 0>/dev/null    # open for writing only
erl -noinput -eval "$probe" 0<&-           # closed
erl -noinput -eval "$probe" < /dev/null    # empty
```

It prints:

```
no_message_in_5000_ms {connected,<0.10.0>}
no_message_in_5000_ms {connected,<0.10.0>}
{#Port<0.3>,eof} {connected,<0.10.0>}
{#Port<0.3>,eof} {connected,<0.10.0>}
```

**Expected behavior**

The port exits with the read's error, `{posix, eisdir}` and `{posix, ebadf}`, or sends `eof`, so that the owner learns that no input will come.

**Affected versions**

OTP 29.1.3, erts 17.1.2, on Linux x86_64.

### 40. A send that a busy distribution port suspends is not traced

Not filed, and no action is planned from us: Ernest traces no send, and the build met it only while it looked for a sign that a held sender had run. Found on 2026-12-11 by item 268's build (the log's *A Held Process in `Test.reaches`*), and reproduced with OTP alone the same day.

**Title:** A remote send that suspends the sender on a busy distribution port produces no `send` trace event

**Describe the bug**

A process traced with `send` sends 20 messages to a process on another node, with the distribution buffer busy limit at its lowest. All 20 arrive, and the sender is suspended on the busy port 10 times. The trace shows the 10 sends that did not suspend the sender, and nothing of the 10 that did. The same holds for `erlang:trace/3` and for a session of the `trace` module. A tool that traces sends, `dbg` or `recon_trace`, then shows half of what a process sent to a node whose connection is busy.

**To Reproduce**

```sh
probe='{ok, Peer, Node} = peer:start_link(#{name => peer:random_name(sink)}),
       Sink = erlang:spawn(Node, fun() -> F = fun F(Got) -> receive
                                     {report, To} -> To ! {arrived, lists:reverse(Got)};
                                     {N, _} -> F([N | Got]) end end, F([]) end),
       erlang:system_monitor(self(), [busy_dist_port]),
       Big = binary:copy(<<1>>, 600),
       Sender = spawn(fun() -> receive go -> ok end,
                               [Sink ! {N, Big} || N <- lists:seq(1, 20)],
                               receive stop -> ok end end),
       1 = erlang:trace(Sender, true, [send]),
       Sender ! go,
       timer:sleep(1000),
       Ref = erlang:trace_delivered(Sender),
       receive {trace_delivered, Sender, Ref} -> ok end,
       Sink ! {report, self()},
       Arrived = receive {arrived, A} -> A end,
       Ms = fun G() -> receive M -> [M | G()] after 0 -> [] end end(),
       io:format("arrived ~w~ntraced  ~w~nbusy_dist_port ~w~n",
                 [Arrived, [N || {trace, _, send, {N, _}, _} <- Ms],
                  length([x || {monitor, _, busy_dist_port, _} <- Ms])]),
       peer:stop(Peer), halt().'
erl -noshell -sname origin +zdbbl 1 -eval "$probe"
```

It prints:

```
arrived [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20]
traced  [1,3,5,7,9,11,13,15,17,19]
busy_dist_port 10
```

**Expected behavior**

Each of the 20 sends gives a `send` trace event, whether or not the busy port suspended the sender first.

**Affected versions**

OTP 29.1.3, erts 17.1.2, on Linux x86_64.

### 41. `erl_tar:extract/2` in memory fails after a member that is not a file and whose name begins with `/`

Not filed, and no action is planned from us: where `ern unpack` and `ern install` read a package's archive in memory (`src/shell/ern_unpack.erl`'s `files/1`), Ernest extracts the regular members alone. Found on 2026-12-12 by the release review before 0.14.0, and reproduced with OTP alone the same day.

**Title:** erl_tar:extract/2 with [memory] raises case_clause, or answers ok, after a directory member whose name begins with /

**Describe the bug**

`erl_tar:extract({binary, Bin}, [memory])` answers `{ok, [{Name, Bin}]}`, one pair for each regular member. A member that is not a regular file, such as a directory, and whose name begins with `/` turns the accumulator into the atom `leading_slash` (`extract2/4`, `erl_tar.erl` line 452). That drops what was gathered before it. A regular member after it then raises `case_clause` from the clause `{ok, NameBin} when is_list(Acc)`. Where no regular member follows, the call answers a bare `ok`, in place of `{ok, Files}`.

**To Reproduce**

```sh
cd "$(mktemp -d)" && mkdir d && echo a > d/a.txt
tar -cPf first.tar --no-recursion "$PWD/d" && tar -rf first.tar d/a.txt
tar -cf last.tar d/a.txt && tar -rPf last.tar --no-recursion "$PWD/d"
cat > probe.erl <<'EOF'
-module(probe).
-export([main/0]).
main() ->
    [io:format("~s: ~p~n", [F, extracted(F)]) || F <- ["first.tar", "last.tar"]],
    halt().
extracted(F) ->
    {ok, Bin} = file:read_file(F),
    try erl_tar:extract({binary, Bin}, [memory]) of
        {ok, Files} -> {ok, [Name || {Name, _} <- Files]};
        Other -> Other
    catch
        error:Reason -> {error, Reason}
    end.
EOF
erlc probe.erl && erl -noshell -s probe main
```

It prints, beside the info report `erl_tar: removed leading '/' from member names`:

```
first.tar: {error,{case_clause,{ok,{"d/a.txt",<<"a\n">>}}}}
last.tar: ok
```

**Expected behavior**

Both answer `{ok, ["d/a.txt"]}`: the directory member is left out, as one whose name does not begin with `/` is.

**Affected versions**

OTP 29.1.3, stdlib 8.1.2, on Linux x86_64.

### 42. `file:change_mode/2` sets a file's times, and a write of its times alone clears its setuid bit

Not filed, and no action is planned from us: on 2026-12-20 the user decided not to put it to OTP (the log's *Report 42 Not Filed*).

Found on 2026-12-12 by the release review before 0.14.0, in `ern install`, which wrote every installed package's manual pages again, and reproduced with OTP alone the same day and again on 2026-12-18. Ernest meets it in `Fs.setMode`, whose section states the times (Appendix E.17), in `Fs.setModified`, and where a job gives a file its mode, which it now does only where the mode differs (`ern_installation:given_mode/3`).

**Title:** file:write_file_info/2 sets atime and mtime when given a mode alone, and clears setuid when given times alone

**Describe the bug**

`file:write_file_info/2` is documented to write the fields of the record that are set. But `prim_file:write_file_info_1/3` fills an `undefined` `atime` with the current local time and an `undefined` `mtime` from `atime`, and it always calls `set_owner`, `set_permissions` and `set_time`.

So `file:change_mode/2`, which only sets the mode, also sets both times to now, where `chmod` leaves them alone. Anything that compares modification times then sees the file as changed: a sync or install tool that fixes a file's mode finds it modified on its next run.

The other way round, a call that sets only `atime` and `mtime` changes the owner to itself, `chown(path, -1, -1)`, and on Linux that clears the setuid bit of a regular file.

**To Reproduce**

```sh
cd "$(mktemp -d)" && echo a > f && touch -d '2026-01-02 03:04:05' f && stat -c '%y %a' f
erl -noshell -eval 'ok = file:change_mode("f", 8#600), halt().' && stat -c '%y %a' f
chmod 4755 f && stat -c '%a' f
erl -noshell -eval '{ok, I} = file:read_file_info("f", [raw, {time, posix}]), ok = file:write_file_info("f", {file_info, undefined, undefined, undefined, element(5, I), element(6, I), undefined, undefined, undefined, undefined, undefined, undefined, undefined, undefined}, [raw, {time, posix}]), halt().' && stat -c '%a' f
```

The second line prints the current second where the first printed `2026-01-02 03:04:05`, and the last prints `755` where the line before printed `4755`.

**Expected behavior**

A field left `undefined` is not written: `change_mode/2` leaves the times as they were, and a write of the times leaves the owner and the mode.

**Affected versions**

OTP 29.1.3, kernel and erts as that release has them, on Linux x86_64.

### 43. `re:run/3` checks a unicode subject's UTF-8 whole at each call from an offset, and its global search keeps a frame per match

Not filed, and no action is planned from us: its cost is memory in proportion to the text. A program meets that cost only where it holds a large text whole and works on it at once. Found on 2026-12-14 by the release review before 0.14.1, reader W, in `Regex.replace`, `Regex.split` and `Regex.findAll` (Appendix G.13), and reproduced with OTP alone the same day. The three peak at about 9.5 times their input and answer over a text with many matches. Ernest compiles every pattern with `unicode`, so it cannot loop from an offset in place of `global`.

**Title:** re:run/3: a loop of matches from an offset is quadratic under unicode, and global keeps a stack frame per match

**Describe the bug**

With a pattern compiled with `unicode`, each `re:run/3` call checks the whole subject's UTF-8, from its start, whatever `{offset, N}` says. So a caller that finds each match from where the last ended, to keep only what it needs, takes time quadratic in the subject's length. `re`'s own `global` search avoids the check after its first call, through `re:internal_run/4`'s `FirstCall`, which no public option gives. But `loopexec/8` is body recursive, so the search keeps a frame for each match until the last, on top of the answer.

**To Reproduce**

```sh
cd "$(mktemp -d)" && head -c 750000 /dev/urandom | base64 -w 76 > in.txt
cat > t.erl <<'END'
-module(t).
-export([main/1]).
main([U]) ->
    {ok, Bin} = file:read_file("in.txt"),
    {ok, P} = re:compile(<<"\n">>, case U of "u" -> [unicode]; _ -> [] end),
    T0 = erlang:monotonic_time(millisecond),
    N = loop(Bin, P, 0, 0),
    io:format("~s: ~p matches in ~p ms~n", [U, N, erlang:monotonic_time(millisecond) - T0]),
    halt().
loop(Bin, _, X, N) when X > byte_size(Bin) -> N;
loop(Bin, P, X, N) ->
    case re:run(Bin, P, [{offset, X}, {capture, first, index}]) of
        {match, [{A, B}]} -> loop(Bin, P, A + B, N + 1);
        nomatch -> N
    end.
END
erlc t.erl && erl -noshell -run t main n && erl -noshell -run t main u
```

The first prints 13158 matches in a few milliseconds, the second the same matches in about 4000. With a subject of 10 MB, `re:run(Bin, P, [global, {capture, all, index}])` peaks at 192 MB of resident memory against 72 for a bare node. The loop without `unicode` peaks at 137 for the same answer, 7 MB flat. With a subject of 100 MB, the `global` search peaks at 1,509 and the loop without `unicode` at 613.

**Expected behavior**

A call with `{offset, N}` checks no more of the subject than it reads, or an option lets a caller say the subject was checked; and `global` keeps no frame per match.

**Affected versions**

OTP 29.1.3, stdlib 8.1.2, on Linux x86_64.

### 44. `string:lowercase/1`, `uppercase/1` and `casefold/1` of a binary keep a stack frame and a list cell for each character

Not filed, and no action is planned from us: its cost is memory in proportion to the text. A program meets that cost only where it holds a large text whole and works on it at once. Found on 2026-12-14 by W's run after the release of 0.14.1, in `String.toLower` and `String.toUpper` (Appendix E.5), which are the host's functions exactly, and reproduced with OTP alone on 2026-12-15. No other function of the host's maps case.

**Title:** string:lowercase/1 of a binary peaks at about 170 times the binary's size

**Describe the bug**

`string:lowercase/1`, `uppercase/1` and `casefold/1` of a binary peak at about 170 bytes of memory for each byte of the binary. `lowercase_bin/3` in `string.erl` is body recursive: it keeps a stack frame and a list cell for each character until the last, and `unicode:characters_to_binary/1` then converts the list. Lowercasing a 10 MB file takes 1.8 GB, and 100 MB took 23 GB.

**To Reproduce**

```sh
cd "$(mktemp -d)" && cat > t.erl <<'END'
-module(t).
-export([main/1]).
main([F]) ->
    Text = binary:copy(<<"Some English Words ">>, 526315),
    T0 = erlang:monotonic_time(millisecond),
    Result = case F of
                 "none" -> Text;
                 _ -> string:(list_to_atom(F))(Text)
             end,
    io:format("~s: ~p bytes in ~p ms, ~s",
              [F, byte_size(Result), erlang:monotonic_time(millisecond) - T0,
               os:cmd("grep VmHWM /proc/" ++ os:getpid() ++ "/status")]),
    halt().
END
erlc t.erl && for f in none lowercase uppercase casefold; do erl -noshell -run t main $f; done
```

On a machine at rest, `none` peaks at 88 MB, and each of the three at 1,798 MB, in 0.6 to 0.7 s.

**Expected behavior**

A case mapping of a binary holds about its input and its answer.

**Affected versions**

OTP 29.1.3, stdlib 8.1.2, on Linux x86_64. `lowercase_bin/3` is the same on `master` on 2026-12-15.

### 45. The compiler takes time quadratic in a long chain of bindings and in a deep nesting of calls

Not filed, and no action is planned from us: only a generated function meets it. Found on 2026-12-14 by W's run after the release of 0.14.1, and reproduced with OTP alone on 2026-12-15. The run met it in `ern build` of a block of thousands of `let`s, a long list literal with an element to evaluate and a long pipe. The emitter writes these as a chain of bindings and as nested calls.

**Title:** Compile time quadratic in a long chain of bindings (erl_lint, v3_core, sys_core_fold) and in deeply nested calls (v3_core, beam_ssa_pre_codegen)

**Describe the bug**

A function body of n bindings, each consing onto the one before, `L1 = [1 | L0], L2 = [2 | L1], ...`, takes time that grows with n² in `erl_lint`, `v3_core` and `sys_core_fold`. An expression of n nested calls, `inc(inc(...inc(N, 0)..., 8), 9)`, takes time that grows with n² in `v3_core` and `beam_ssa_pre_codegen`. At n = 16,000 the two compile in 9.0 and 6.5 seconds. At n = 4,000, `ordsets:union/2` takes 19 million calls for the chain and 32 million for the nesting, and `orddict:find/2` and `orddict:merge/3` 16 and 14 million for the chain. A code generator meets it, where it writes a table or a long pipeline as one function.

**To Reproduce**

```sh
cd "$(mktemp -d)" && for n in 1000 4000 16000; do
  awk -v n=$n 'BEGIN { print "-module(chain_" n ").\n-export([t/0]).\nt() ->\n    L0 = [],"
                       for (i = 1; i <= n; i++) print "    L" i " = [" i " | L" i-1 "],"
                       print "    lists:reverse(L" n ")." }' > chain_$n.erl
  awk -v n=$n 'BEGIN { print "-module(nested_" n ").\n-export([t/1]).\ninc(N, By) -> N + By.\nt(N) ->"
                       printf "    "; for (i = 0; i < n; i++) printf "inc("
                       printf "N"; for (i = 0; i < n; i++) printf ", %d)", i % 10
                       print "." }' > nested_$n.erl
done
for f in chain_1000 chain_4000 chain_16000 nested_1000 nested_4000 nested_16000; do
  echo "$f"; erlc +time "$f.erl" 2>&1 | grep -E '^ (lint_module|core|sys_core_fold|beam_ssa_pre_codegen) '
done
```

Each fourfold n takes nine to seventeen times as long in those passes:

| n | Chain: `lint_module` | Chain: `core` | Chain: `sys_core_fold` | Nesting: `core` | Nesting: `beam_ssa_pre_codegen` |
|---|---|---|---|---|---|
| 1,000 | 0.04 s | 0.02 s | 0.01 s | 0.02 s | 0.01 s |
| 4,000 | 0.37 s | 0.19 s | 0.13 s | 0.25 s | 0.11 s |
| 16,000 | 4.30 s | 3.00 s | 1.72 s | 3.90 s | 1.05 s |

**Expected behavior**

Each pass takes time about linear in the length of the chain, as the compiler's other passes do on the same input.

**Affected versions**

OTP 29.1.3, compiler 10.0.8, stdlib 8.1.2, on Linux x86_64.

### 46. The assembler searches its whole string pool for each new string literal

Not filed, and no action is planned from us: only a generated module meets it. Found on 2026-12-15 by W, the release review's reader of costs before Ernest 0.14.2, and reproduced with OTP alone the same day. W met it in `ern build` of a module of tens of thousands of distinct string literals joined to a value, `"start" <> name <> "part 0" <> name <> ...`. The emitter writes such a chain as one binary construction.

**Title:** beam_asm time quadratic in the number of distinct string literals: beam_dict:old_string/2 searches the whole pool for each

**Describe the bug**

`beam_dict:string/2` calls `old_string/2`, which runs `binary:match(Pool, Str)` over the whole string pool before it appends a new string. A module with n distinct string literals, as the segments of a binary construction, so scans the pool n times, and the assembler's time grows with n². At n = 32,000 the searches scan 4.8 GB for a pool of 309 KB.

**To Reproduce**

```sh
cd "$(mktemp -d)" && for n in 1000 4000 16000 64000; do
  awk -v n=$n 'BEGIN { print "-module(strs_" n ").\n-export([t/1]).\nt(X) ->"
                       printf "    <<\"start\""; for (i = 0; i < n; i++) printf ", X/binary, \"part %d\"", i
                       print ">>." }' > strs_$n.erl
done
for f in strs_1000 strs_4000 strs_16000 strs_64000; do
  echo "$f"; erlc +time "$f.erl" 2>&1 | grep -E '^ beam_asm '
done
```

Each fourfold n takes nine to fourteen times as long in `beam_asm`:

| n | `beam_asm` |
|---|---|
| 1,000 | 0.006 s |
| 4,000 | 0.054 s |
| 16,000 | 0.617 s |
| 64,000 | 8.569 s |

**Expected behavior**

The assembler's time is about linear in the number of string literals, as its other tables are. A map from each string to its offset, looked up before the substring search, would find an equal string at once and leave the search to a string that is part of another.

**Affected versions**

OTP 29.2, compiler 10.0.8, on Linux x86_64.

### 47. `ssl:handshake/2` answers `{error, {keyfile, Reason}}`, a reason its specification leaves out

Not filed, and no action is planned from us: only `make dialyzer` meets it. It takes `ern_tcp`'s clause for the reason as one that can never match, and Ernest answers the reason as `listenTls` answers for the key's file. Found on 2026-12-22 by `make test-full` in the release review before 0.16.0, after the log's *The Review's Fixes in the Runtime and the Library* added the clause, and reproduced with OTP alone the same day. A search of OTP's tracker on 2026-12-22 found no earlier issue; #12336, open, is another answer of `ssl:handshake/3` that its specification does not give.

**Title:** ssl:handshake/2 returns {error, {keyfile, Reason}}, which its spec does not list, for a key file it cannot decode as the connection starts

**Describe the bug**

The spec of `ssl:handshake/2` gives `Reason :: closed | timeout | error_alert()` (`ssl.erl`, line 2484). A server's connection reads its key file through the PEM cache as it starts, and `ssl_config:init_private_key/3` throws `{keyfile, Reason}` for a key it cannot decode, which the handshake returns as `{error, {keyfile, Reason}}`. A listener whose key file is replaced, after `ssl:listen/2` read it, by the same key encrypted with a password meets it once the cache reads the file again, here at `ssl:clear_pem_cache/0`. Dialyzer, going by the spec, reports a clause that matches the reason as one that can never match.

**To Reproduce**

```sh
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes \
    -keyout key.pem -out cert.pem -subj /CN=localhost -days 30
openssl pkey -in key.pem -aes128 -passout pass:password -out encrypted.pem
cp key.pem server.pem
erl -noshell -eval '
    {ok, _} = application:ensure_all_started(ssl),
    {ok, L} = ssl:listen(0, [{certfile, "cert.pem"}, {keyfile, "server.pem"}]),
    {ok, _} = file:copy("encrypted.pem", "server.pem"),
    ok = ssl:clear_pem_cache(),
    {ok, {_, Port}} = ssl:sockname(L),
    spawn(fun() -> ssl:connect("localhost", Port, [{verify, verify_none}], 5000) end),
    {ok, S} = ssl:transport_accept(L),
    io:format("~p~n", [ssl:handshake(S, 5000)]),
    halt().'
```

It prints `{error,{keyfile,badarg}}`.

**Expected behavior**

The spec of `ssl:handshake/2,3` admits the reason, as `ssl:listen/2`'s admits any term, or the handshake returns a reason the spec gives.

**Affected versions**

OTP 29.1.3, ssl 11.7.9, public_key 1.21.9, on Linux x86_64.

### 48. `ssl_manager` ends on a file of certificates that no longer decodes, and its reports print the file's text

Not filed, and no action is planned from us: no realistic program meets it. It needs a file of certificates rewritten, while a connection holds it, with a block the host cannot decode, and Ernest refuses such a file at its next `connectTls`. Found on 2026-12-25 by the release review of 0.16.1, its S2, and reproduced with OTP alone the same day. The review met it in a reading of every path by which a file a program names reaches the host's words. A search of OTP's tracker on 2026-12-25 found #9638, closed on 2025-07-14, the same crash for a file deleted between two reads. OTP mended that one by taking a file it cannot read as one with no certificates; a file that does not decode still raises.

**Title:** ssl_manager crashes when the PEM cache refreshes a cacertfile that no longer decodes, and its crash reports print the file's contents

**Describe the bug**

A client's `cacertfile` stays in `ssl_manager`'s database while a connection uses it. When the PEM cache finds the file modified, at its periodic validation or at `ssl:clear_pem_cache/0`, `ssl_manager` refreshes it in `ssl_pkix_db:refresh_trusted_certs/3`, through `ssl_manager:cache_pem_file/2` and `ssl_pkix_db:decode_pem_file/1`. `public_key:pem_decode/1` raises on a block it cannot decode, here a private key's block whose `Proc-Type: 4,ENCRYPTED` line has no `DEK-Info` line after it, and nothing catches the raise. `ssl_manager` ends, and `ssl_pem_cache`, whose call it was serving, ends with it. Their error, crash and supervisor reports hold the raise, which holds the block's first line of base64, part of the private key.

**To Reproduce**

```sh
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes \
    -keyout key.pem -out cert.pem -subj /CN=localhost -days 30
cp cert.pem ca.pem
{ cat cert.pem; sed '1a Proc-Type: 4,ENCRYPTED' key.pem; } > broken.pem
erl -noshell -eval '
    {ok, _} = application:ensure_all_started(ssl),
    {ok, L} = ssl:listen(0, [{certfile, "cert.pem"}, {keyfile, "key.pem"}]),
    {ok, {_, Port}} = ssl:sockname(L),
    spawn(fun() ->
              {ok, S} = ssl:transport_accept(L),
              {ok, _} = ssl:handshake(S),
              receive after infinity -> ok end
          end),
    {ok, C} = ssl:connect("localhost", Port,
                          [{verify, verify_peer}, {cacertfile, "ca.pem"},
                           {verify_fun, {fun(_, _, U) -> {valid, U} end, []}}], 5000),
    {ok, _} = file:copy("broken.pem", "ca.pem"),
    io:format("~p~n", [element(1, catch ssl:clear_pem_cache())]),
    io:format("~p~n", [ssl:send(C, <<"hi">>)]),
    halt().'
```

It prints an error report, a crash report and a supervisor report for each of `ssl_manager` and `ssl_pem_cache`, then `'EXIT'` for the call and `ok` for the send. The first begins:

```
=ERROR REPORT==== 25-Dec-2026::02:07:53.729863 ===
** Generic server ssl_manager terminating
** Last message in was {refresh_trusted_db,<0.90.0>}
```

Its reason, and each report after it, holds `{badmatch,["MIGHAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBG0wawIBAQQg..."]}`, the key block's first line, whose last 16 characters, left out here, are the first 12 bytes of the private key. With `ssl_pem_cache_clean` set to 1000 in place of the call, the cache's own validation ends both servers so a second after the copy.

**Expected behavior**

`ssl_manager` survives a cached file that no longer decodes, refreshing it as one with no certificates, as it has refreshed one it cannot read since #9638, and no report prints a file's contents.

**Affected versions**

OTP 29.1.3, ssl 11.7.9, public_key 1.21.9, on Linux x86_64.
