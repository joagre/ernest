%% Runs on the Ernest host, loaded there by tctl over the host's
%% distribution: a trace session with a local tracer, which forwards a
%% bounded count of trace messages to a collector on the control node, or
%% counts and drops them.
-module(tprobe).
-export([find/1, functions/0, arm/4, disarm/1, mem/1, flood/2, tracer_count/1,
         reload_check/0, tracer_death_check/0]).

%% The processes whose current stack holds a frame of {Module, Function}.
find(MF) ->
    [P || P <- erlang:processes(),
          case erlang:process_info(P, current_stacktrace) of
              {current_stacktrace, S} -> lists:any(fun({M, F, _, _}) -> {M, F} =:= MF end, S);
              _ -> false
          end].

functions() -> 'ern@tr':module_info(functions).

%% Arm a session: Patterns [{MFA, MatchSpec, Flags}], Pids traced with
%% [call] (and timestamp), Mode {forward, Collector, Count} or discard.
arm(Pids, Patterns, Mode, ProcFlags) ->
    Parent = self(),
    Holder = spawn(fun() -> holder(Parent, Pids, Patterns, Mode, ProcFlags) end),
    receive {Holder, armed, N, Tracer} -> {Holder, Tracer, N} end.

holder(Parent, Pids, Patterns, Mode, ProcFlags) ->
    Tracer = spawn(fun() -> tracer(Mode, 0) end),
    S = trace:session_create(tprobe, Tracer, []),
    N = [trace:function(S, MFA, MS, Flags) || {MFA, MS, Flags} <- Patterns],
    _ = [trace:process(S, P, true, [call | ProcFlags]) || P <- Pids],
    Parent ! {self(), armed, N, Tracer},
    receive
        {stop, From} ->
            Info = [{MFA, trace:info(S, MFA, all)} || {MFA, _, _} <- Patterns],
            trace:session_destroy(S),
            exit(Tracer, kill),
            From ! {self(), stopped, Info}
    end.

tracer({forward, Collector, 0}, _) ->
    Collector ! {tprobe, bound_reached},
    ok;
tracer({forward, Collector, K}, N) ->
    receive
        Msg -> Collector ! {tprobe, Msg}, tracer({forward, Collector, K - 1}, N + 1)
    end;
tracer(discard, N) ->
    receive
        {count, From} -> From ! {count, N}, tracer(discard, N);
        _ -> tracer(discard, N + 1)
    end.

tracer_count(Tracer) ->
    Tracer ! {count, self()},
    receive {count, N} -> {N, erlang:process_info(Tracer, message_queue_len)} end.

disarm(Holder) ->
    Holder ! {stop, self()},
    receive {Holder, stopped, Info} -> Info end.

mem(Pid) ->
    erlang:process_info(Pid, [stack_size, heap_size, total_heap_size, memory,
                              message_queue_len]).

%% N ticks to an Ernest process of Tr.loop, then a Report, whose answer
%% says every tick before it was taken; the count the loop answers.
flood(Pid, N) ->
    [Pid ! 'Tick' || _ <- lists:seq(1, N)],
    Alias = erlang:alias(),
    Pid ! {'Report', {Alias, self()}},
    receive {Alias, answered, Count} -> Count end.

%% Report what a module's trace pattern becomes when new code of the same
%% module name is loaded: a scratch module of two versions.
reload_check() ->
    V1 = forms(1),
    {ok, M, B1} = compile:forms(V1, []),
    {module, M} = code:load_binary(M, "tprobe_reload.erl", B1),
    Tracer = spawn(fun() -> receive stop -> ok end end),
    S = trace:session_create(reload, Tracer, []),
    N = trace:function(S, {M, f, 1}, [{'_', [], [{return_trace}]}], [local]),
    Before = trace:info(S, {M, f, 1}, all),
    {ok, M, B2} = compile:forms(forms(2), []),
    {module, M} = code:load_binary(M, "tprobe_reload.erl", B2),
    After = trace:info(S, {M, f, 1}, all),
    OnLoad = trace:info(S, on_load, all),
    trace:session_destroy(S),
    Tracer ! stop,
    LegacyN = erlang:trace_pattern({M, f, 1}, true, [local]),
    LegacyBefore = erlang:trace_info({M, f, 1}, all),
    {ok, M, B3} = compile:forms(forms(3), []),
    code:purge(M),
    {module, M} = code:load_binary(M, "tprobe_reload.erl", B3),
    LegacyAfter = erlang:trace_info({M, f, 1}, all),
    erlang:trace_pattern({M, f, 1}, false, [local]),
    #{session => {N, Before, After, OnLoad},
      legacy => {LegacyN, LegacyBefore, LegacyAfter}}.

forms(V) ->
    [{attribute, 1, module, tprobe_reload},
     {attribute, 1, export, [{f, 1}]},
     {function, 1, f, 1, [{clause, 1, [{var, 1, 'X'}], [],
                           [{op, 1, '+', {var, 1, 'X'}, {integer, 1, V}}]}]}].

%% What a process's trace flags and the function's pattern become when the
%% session's tracer dies.
tracer_death_check() ->
    Tracee = spawn(fun Loop() ->
                       receive
                           {call, From} -> _ = lists:reverse([1, 2]), From ! called, Loop();
                           stop -> ok
                       end
                   end),
    Tracer = spawn(fun() -> receive stop -> ok end end),
    S = trace:session_create(death, Tracer, []),
    1 = trace:process(S, Tracee, true, [call]),
    _ = trace:function(S, {lists, reverse, 1}, true, [local]),
    Before = {trace:info(S, Tracee, flags), trace:info(S, {lists, reverse, 1}, traced)},
    Ref = erlang:monitor(process, Tracer),
    exit(Tracer, kill),
    receive {'DOWN', Ref, process, Tracer, _} -> ok end,
    AfterDeath = {trace:info(S, Tracee, flags), trace:info(S, {lists, reverse, 1}, traced)},
    Tracee ! {call, self()},
    receive called -> ok end,
    AfterCall = {trace:info(S, Tracee, flags), trace:info(S, {lists, reverse, 1}, traced)},
    trace:session_destroy(S),
    Tracee ! stop,
    #{before => Before, after_tracer_died => AfterDeath,
      after_tracee_called => AfterCall}.
