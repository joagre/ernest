%% Runs on a host of its own beside the Ernest host, connected by the
%% host's distribution: loads tprobe there and drives each probe.
-module(tctl).
-export([main/1]).

-define(M, 'ern@tr').

main([NodeText, "memory"]) ->
    Node = list_to_atom(NodeText),
    true = net_kernel:connect_node(Node),
    {tprobe, Bin, File} = code:get_object_code(tprobe),
    {module, tprobe} = erpc:call(Node, code, load_binary, [tprobe, File, Bin]),
    [Looper] = erpc:call(Node, tprobe, find, [{?M, '$7'}]),
    io:format("== looper ~p, fresh host, never traced before~n", [Looper]),
    loop_memory(Node, Looper, [{'_', [], [{return_trace}]}]);
main([NodeText]) ->
    Node = list_to_atom(NodeText),
    true = net_kernel:connect_node(Node),
    {tprobe, Bin, File} = code:get_object_code(tprobe),
    {module, tprobe} = erpc:call(Node, code, load_binary, [tprobe, File, Bin]),
    Funs = erpc:call(Node, tprobe, functions, []),
    io:format("== functions of ~p: ~p~n", [?M, Funs]),
    [Driver] = erpc:call(Node, tprobe, find, [{?M, '$8'}]),
    [Looper] = erpc:call(Node, tprobe, find, [{?M, '$7'}]),
    io:format("== driver ~p, looper ~p~n", [Driver, Looper]),
    Ret = [{'_', [], [{return_trace}]}],
    Exc = [{'_', [], [{exception_trace}]}],
    %% (a) global pattern on a local call: expect nothing
    probe(Node, "(a0) Tr.add '$2'/2, global pattern, return_trace", [Driver],
          [{{?M, '$2', 2}, Ret, [global]}], 2, 1200, []),
    %% (a) local
    probe(Node, "(a) Tr.add '$2'/2, local, return_trace", [Driver],
          [{{?M, '$2', 2}, Ret, [local]}], 4, 2000, []),
    probe(Node, "(a') Tr.add '$2'/2, local, exception_trace, arity and timestamp flags",
          [Driver], [{{?M, '$2', 2}, Exc, [local]}], 2, 2000, [arity, timestamp]),
    %% (b) generic with a requirement
    probe(Node, "(b) Tr.describe '$3'/2, local, return_trace", [Driver],
          [{{?M, '$3', 2}, Ret, [local]}], 8, 2000, []),
    %% (c) local fn and lambda
    Fun = hd([F || {F, 1} <- Funs, lists:prefix("-'$4'", atom_to_list(F))]
             ++ [F || {F, 1} <- Funs, lists:prefix("-$4", atom_to_list(F))]),
    probe(Node, "(c) Tr.twice '$4'/1, its local fn '$4.1'/2 and its lambda, local, return_trace",
          [Driver],
          [{{?M, '$4', 1}, Ret, [local]}, {{?M, '$4.1', 2}, Ret, [local]},
           {{?M, Fun, 1}, Ret, [local]}], 6, 2000, []),
    %% records, lists, tuples
    probe(Node, "(e) Tr.norm '$6'/3, local, return_trace", [Driver],
          [{{?M, '$6', 3}, Ret, [local]}], 2, 2000, []),
    %% (d) the loop: what a call and return trace deliver
    probe(Node, "(d) Tr.loop '$7'/1, local, return_trace, looper", [Looper],
          [{{?M, '$7', 1}, Ret, [local]}], 3, 2000, []),
    %% (d) memory under return_trace
    loop_memory(Node, Looper, Ret),
    io:format("== reload_check ~p~n", [erpc:call(Node, tprobe, reload_check, [])]),
    io:format("== tracer_death_check ~p~n", [erpc:call(Node, tprobe, tracer_death_check, [])]),
    ok.

probe(Node, Title, Pids, Patterns, Count, Wait, ProcFlags) ->
    io:format("~n== ~s~n", [Title]),
    {Holder, _Tracer, N} = erpc:call(Node, tprobe, arm,
                                     [Pids, Patterns, {forward, self(), Count}, ProcFlags]),
    io:format("   functions matched per pattern: ~p~n", [N]),
    Got = collect(Count, Wait, []),
    [io:format("   ~p~n", [M]) || M <- Got],
    io:format("   (~p messages in ~p ms at most)~n", [length(Got), Wait]),
    erpc:call(Node, tprobe, disarm, [Holder]),
    flush().

collect(0, _, Acc) -> lists:reverse(Acc);
collect(K, Wait, Acc) ->
    receive
        {tprobe, bound_reached} -> lists:reverse(Acc);
        {tprobe, Msg} -> collect(K - 1, Wait, [Msg | Acc])
    after Wait -> lists:reverse(Acc)
    end.

flush() ->
    receive {tprobe, _} -> flush() after 0 -> ok end.

loop_memory(Node, Looper, Ret) ->
    io:format("~n== (d) memory of the looper, Tr.loop receiving, 100000 ticks a step~n"),
    Mem = fun(Label) ->
                  io:format("   ~-44s ~p~n", [Label, erpc:call(Node, tprobe, mem, [Looper])])
          end,
    Flood = fun() -> erpc:call(Node, tprobe, flood, [Looper, 100000], 120000) end,
    Mem("before any trace"),
    _ = Flood(),
    Mem("after 100000 ticks, untraced"),
    {H1, T1, _} = erpc:call(Node, tprobe, arm,
                            [[Looper], [{{?M, '$7', 1}, Ret, [local]}], discard, []]),
    Mem("armed with return_trace"),
    C1 = Flood(),
    Mem("after 100000 ticks under return_trace"),
    io:format("   loop's count ~p, tracer ~p~n", [C1, erpc:call(Node, tprobe, tracer_count, [T1])]),
    C2 = Flood(),
    Mem("after 200000 ticks under return_trace"),
    io:format("   loop's count ~p, tracer ~p~n", [C2, erpc:call(Node, tprobe, tracer_count, [T1])]),
    erpc:call(Node, tprobe, disarm, [H1]),
    Mem("session destroyed"),
    _ = Flood(),
    Mem("after 100000 more ticks, session destroyed"),
    {H2, T2, _} = erpc:call(Node, tprobe, arm,
                            [[Looper], [{{?M, '$7', 1}, true, [local]}], discard, []]),
    _ = Flood(),
    Mem("after 100000 ticks, call trace alone"),
    io:format("   tracer ~p~n", [erpc:call(Node, tprobe, tracer_count, [T2])]),
    erpc:call(Node, tprobe, disarm, [H2]),
    {H3, T3, _} = erpc:call(Node, tprobe, arm,
                            [[Looper], [{{?M, '$7', 1}, Ret, [local]}], discard, [silent]]),
    _ = Flood(),
    Mem("after 100000 ticks, return_trace, silent"),
    io:format("   tracer ~p~n", [erpc:call(Node, tprobe, tracer_count, [T3])]),
    erpc:call(Node, tprobe, disarm, [H3]),
    ok.
