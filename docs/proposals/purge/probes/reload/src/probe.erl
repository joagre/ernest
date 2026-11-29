-module(probe).
-export([run/0]).
holder(Parent, Handler) ->
    process_flag(error_handler, Handler),
    F = m:mk(1),
    Parent ! {ready, self()},
    receive go ->
        R = try {ok, F(2), erlang:get(reloaded)} catch C:E:St -> {C, E, lists:sublist(St, 2)} end,
        R2 = try nosuch:f() catch C2:E2 -> {C2, E2} end,
        io:format("  a call of nosuch:f/0: ~p~n", [R2]),
        Parent ! {result, R}
    end.
case_(Name, Handler, Bin) ->
    {module, m} = code:load_binary(m, "m.beam", Bin),
    Self = self(),
    P = spawn(fun() -> holder(Self, Handler) end),
    receive {ready, P} -> ok end,
    true = code:delete(m),
    Killed = code:purge(m),
    Loaded = code:is_loaded(m),
    P ! go,
    receive {result, R} -> io:format("~s: purge killed a process: ~p, m loaded after purge: ~p, call: ~p~n", [Name, Killed, Loaded, R]) end,
    code:delete(m), code:purge(m).
run() ->
    {module, eh} = code:ensure_loaded(eh),
    {ok, m, Bin} = compile:file("src/m.erl", [binary]),
    io:format("OTP ~s, erts ~s~n", [erlang:system_info(otp_release), erlang:system_info(version)]),
    case_("default handler", error_handler, Bin),
    persistent_term:put({unit, m}, Bin),
    case_("reloading handler", eh, Bin),
    {ok, m, Bin2} = compile:file("src2/m.erl", [binary]),
    io:format("md5 same code: ~p, md5 with one more function: ~p~n", [beam_lib:md5(Bin), beam_lib:md5(Bin2)]),
    {ok, m, BinDbg} = compile:file("src/m.erl", [binary, debug_info]),
    io:format("md5 of the same code with debug_info: ~p~n", [beam_lib:md5(BinDbg)]),
    persistent_term:put({unit, m}, Bin2),
    case_("reloading a changed unit", eh, Bin),
    persistent_term:put({unit, m}, BinDbg),
    case_("reloading the same code with debug_info", eh, Bin),
    halt().
