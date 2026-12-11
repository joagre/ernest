%% The memory checks (docs/memory_checks.md): the load programs under
%% fixtures/load/, each run by `ern run` in a node of its own, as `make load`
%% does, and the shell under a long session. A load does the same work
%% round after round and calls `mark(round)` after each, which collects
%% every process's garbage and samples the node. After the warm-up rounds
%% nothing may grow: not the atoms, the processes, the ports, the rows of
%% the runtime's tables or the persistent terms, which only a defect keeps,
%% and not the memory beyond the noise below. `make load` runs it (docs/reviews/release.md).
-module(ern_load).

-export([main/1, mark/1]).

-include_lib("runtime/include/ern_rt.hrl").

%% The rounds before the first sample compared, in which caches and
%% process heaps settle.
-define(WARM, 6).

%% The noise within which memory counts as flat, between the mean of the
%% three samples after the warm-up and the mean of the last three:
%% measured at about 15 KB either way on loads that leak nothing, and
%% small enough that a load of a few thousand operations after its warm-up
%% shows a leak of a hundred bytes an operation.
-define(NOISE_BYTES, 128 * 1024).

%% Runs one load, `Name` a program under fixtures/load/ or `shell`, and halts with
%% status 0 if nothing grew and 1 otherwise, after printing its samples.
%% `inputs File` writes the shell's session, which `make load` gives it as
%% its standard input.
-spec main([string()]) -> no_return().
main(["inputs", File]) ->
    ok = file:write_file(File, inputs()),
    halt(0);
main([Name]) ->
    ets:new(ern_load_samples, [named_table, public, ordered_set]),
    Status = launch(Name),
    Samples = [Sample || {_, Sample} <- ets:tab2list(ern_load_samples)],
    Grown = verdict(Samples),
    IsFlat = {Status, Grown} =:= {0, []},
    Verdict = case IsFlat of
                  true -> [Name, ": flat\n"];
                  false -> io_lib:format("~s: status ~p, grew: ~p~n", [Name, Status, Grown])
              end,
    %% the shell's session writes to standard output too, so the table is
    %% also a file of its own
    Report = [table(Name, Samples), Verdict],
    ok = file:write_file("build/load/" ++ Name ++ ".txt", Report),
    io:put_chars(Report),
    halt(case IsFlat of true -> 0; false -> 1 end).

launch("shell") ->
    ern_cli:ern(["shell"]);
launch("sockets") ->
    %% The host's inet driver keeps up to 14 released receive buffers of
    %% 9,216 bytes on each scheduler for its next reads, and fills a
    %% scheduler's stack once the host gives that scheduler a socket's work,
    %% which it may do in any round: on 24 schedulers the memory stepped by
    %% buffers as late as the last rounds of 42, in plain Erlang as in
    %% Ernest. On one scheduler the one stack holds what a round has
    %% outstanding at once, the same in every round (the log's *The Sockets
    %% Load on One Scheduler*).
    _ = erlang:system_flag(schedulers_online, 1),
    ern_cli:ern(["run", "build/load/sockets.erc"]);
launch(Name) ->
    ern_cli:ern(["run", "build/load/" ++ Name ++ ".erc"]).

%% The shell's session: fourteen rounds of a hundred inputs, the same each
%% round, expressions, bindings, a function taken as a value, a program's
%% output, a process spawned, and the commands that read the session and
%% the documentation, each round ending in a mark. What the rounds use is
%% declared once, before the first, since an input that declares, or that
%% builds a function value, keeps its code while the session runs (report
%% §11.2): the code the user wrote, and no growth for nothing.
inputs() ->
    ["foreign fn mark(round : Int) : Unit = \"ern_load:mark/1\"\n",
     "fn f(n : Int) : Int = n * 2\n",
     "type Shape = Circle(Int) | Square(Int)\n",
     "fn spawned() : Unit = Io.println(\"spawned\")\n",
     [[[[[Input, "\n"] || Input <- round_inputs(integer_to_list(Step))]
        || Step <- lists:seq(1, 12)],
       ":type f\n:bindings\n:doc List.map\n:faults\n",
       "mark(", integer_to_list(Round), ")\n"]
      || Round <- lists:seq(1, 14)]].

round_inputs(Step) ->
    ["1 + " ++ Step,
     "let x = [" ++ Step ++ ", " ++ Step ++ " + 1]",
     "f(" ++ Step ++ ")",
     "List.map(x, f)",
     "match Circle(" ++ Step ++ ") { Circle(n) -> n | Square(n) -> n }",
     "Circle(" ++ Step ++ ")",
     "Io.println(\"line " ++ Step ++ "\")",
     "let _ = spawn(spawned)"].

%% Called by a load after each round, through a `foreign fn`. What the
%% round set ending ends before the node is sampled: each process the
%% runtime still lists and that is no longer alive, killed by the caller,
%% whose kills `is_process_alive` is ordered after; then the reaper, once
%% idle, has taken their ends; and then every delivery it started, of a
%% `Down` among them, has ended. The caller then waits while a process of
%% the harness's own samples the node: sampled by itself, the caller would
%% be mid-work.
-spec mark(integer()) -> 'Unit'.
mark(Round) ->
    Ending = [Pid || #process_row{pid = Pid} <- ets:tab2list(ern_processes),
                     not erlang:is_process_alive(Pid)],
    [begin
         MonitorRef = erlang:monitor(process, Pid),
         receive {'DOWN', MonitorRef, process, Pid, _} -> ok end
     end || Pid <- Ending],
    Reaper = ern_rt:launch_reaper(),
    ok = ern_waits:until(Reaper, fun(Status) ->
                                     Status =:= waiting
                                         andalso erlang:process_info(Reaper, message_queue_len)
                                                     =:= {message_queue_len, 0}
                                 end),
    [begin
         MonitorRef = erlang:monitor(process, Delivery),
         receive {'DOWN', MonitorRef, process, Delivery, _} -> ok end
     end || {{_, _, _, Delivery}} <- ets:tab2list(ern_deliveries)],
    Caller = self(),
    Sampler = spawn(fun() -> Caller ! {self(), sample(Round)} end),
    receive
        {Sampler, Sample} -> ets:insert(ern_load_samples, {Round, Sample})
    end,
    'Unit'.

%% The node, every process but the sampler collected first, and the host
%% given the time to count the heaps the collections freed. The memory is
%% what is in use: it leaves out the structures the host keeps for
%% processes to come, which it trims when it likes, the samples' own
%% table, the sampler, and the words of every heap that hold nothing.
sample(Round) ->
    Sampler = self(),
    Others = [Pid || Pid <- erlang:processes(), Pid =/= Sampler],
    [erlang:garbage_collect(Pid) || Pid <- Others],
    %% The host frees a collected heap's blocks later, on the scheduler that
    %% made them, once the scheduler that collected the heap has gone idle
    %% or run half a time slice more, and tells nothing when it has, so no
    %% event shows it. This wait lets the schedulers go idle, nothing else
    %% running while the load's caller waits for the sampler, and its time
    %% is the least the host's timer waits, its one millisecond. Measured:
    %% the shell's load varied by 2.2 MB from round to round without the
    %% wait, and by about 30 KB with it, as with the 100 ms it waited before
    %% (the log's *The Tests Wait on What They Mean*).
    receive after 1 -> ok end,
    ReaperMemory = reaper_memory(),
    Unused = lists:sum([unused(Pid) || Pid <- Others]),
    {memory, SamplerMemory} = erlang:process_info(Sampler, memory),
    Own = ets:info(ern_load_samples, memory) * erlang:system_info(wordsize) + SamplerMemory,
    [{processes_used, ProcessesMemory}, {system, SystemMemory}] =
        erlang:memory([processes_used, system]),
    #{round => Round,
      memory => ProcessesMemory + SystemMemory - Own - Unused,
      code => erlang:memory(code),
      reaper => ReaperMemory,
      atoms => erlang:system_info(atom_count),
      processes => erlang:system_info(process_count),
      ports => erlang:system_info(port_count),
      rows => lists:sum([rows(Table) || Table <- [ern_code | ern_rt:tables()]]),
      terms => maps:get(count, persistent_term:info())}.

%% The bytes of a process's heaps that hold nothing. The host sizes a heap
%% by what the process held before its collection, garbage included, and
%% grows it a size at the next when what lives fills most of it, so the
%% same data sits in a heap of one size at one sample and of the next at
%% another, a step of over a hundred kilobytes in the shell's own process.
unused(Pid) ->
    case erlang:process_info(Pid, garbage_collection_info) of
        undefined -> 0;
        {garbage_collection_info, Info} -> unused_bytes(Info)
    end.

unused_bytes(Info) ->
    #{heap_block_size := Heap, heap_size := Used, stack_size := Stack,
      old_heap_block_size := Old, old_heap_size := OldUsed} = maps:from_list(Info),
    (Heap - Used - Stack + Old - OldUsed) * erlang:system_info(wordsize).

%% The memory the runtime's reaper holds, which holds every wait on a
%% process (report §6.9), read just after a collection of its own: a
%% message it took after the collection of every process leaves words in
%% its heap that the next collection frees. The reaper also wakes ten times
%% a second to look for a deadlock (report §8.6). A look that falls between
%% the collection and the reading leaves 184 words that count as held, and
%% one the collection falls into holds its own work; that was one reading
%% in twenty, and a load failed where its last was one. So the reaper is
%% read until two readings in a row agree: the looks are a tenth of a
%% second apart, and no two of them disturb two readings alike.
reaper_memory() ->
    case ern_rt:launch_reaper() of
        none -> 0;
        Pid -> settled(Pid, collected(Pid), 8)
    end.

settled(Pid, Reading, Tries) ->
    case collected(Pid) of
        Reading -> Reading;
        Other when Tries > 0 -> settled(Pid, Other, Tries - 1);
        Other -> min(Reading, Other)
    end.

%% What a process holds once collected, its memory and its heaps' unused
%% words read as one, so that nothing it does comes between them.
collected(Pid) ->
    erlang:garbage_collect(Pid),
    [{memory, Memory}, {garbage_collection_info, Info}] =
        erlang:process_info(Pid, [memory, garbage_collection_info]),
    Memory - unused_bytes(Info).

rows(Table) ->
    case ets:info(Table, size) of
        undefined -> 0;
        Size -> Size
    end.

%% What grew between the samples after the warm-up and the last ones:
%% a count, exactly, and the memory beyond the noise.
verdict(Samples) when length(Samples) < ?WARM + 6 ->
    [too_few_rounds];
verdict(Samples) ->
    Settled = lists:nthtail(?WARM, Samples),
    First = hd(Settled),
    Last = lists:last(Samples),
    Counts = [{Key, maps:get(Key, Last) - maps:get(Key, First)}
              || Key <- [code, atoms, processes, ports, rows, terms, reaper],
                 maps:get(Key, Last) > maps:get(Key, First)],
    Grown = mean(lists:nthtail(length(Settled) - 3, Settled)) - mean(lists:sublist(Settled, 3)),
    Counts ++ [{memory, Grown} || Grown > ?NOISE_BYTES].

mean(Samples) ->
    lists:sum([Memory || #{memory := Memory} <- Samples]) div length(Samples).

table(Name, Samples) ->
    [io_lib:format("~s~n~6s ~10s ~10s ~7s ~7s ~6s ~5s ~5s ~6s~n",
                   [Name, "round", "memory", "code", "reaper", "atoms", "procs", "ports", "rows",
                    "terms"])
     | [io_lib:format("~6B ~10B ~10B ~7B ~7B ~6B ~5B ~5B ~6B~n",
                      [Round, Memory, Code, Reaper, Atoms, Processes, Ports, Rows, Terms])
        || #{round := Round, memory := Memory, code := Code, reaper := Reaper, atoms := Atoms,
             processes := Processes, ports := Ports, rows := Rows, terms := Terms} <- Samples]].
