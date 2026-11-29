%% A unit deleted while a process still runs it. The process goes on in the
%% old code, a call loads the unit again as current code beside it, and a
%% second delete is refused until the old code is purged. A function value
%% made by the old code is called after the reload. OTP alone:
%%   erlc old_code.erl reloader.erl && erl -noshell -run old_code main
-module(old_code).
-export([main/0]).

main() ->
    {module, reloader} = code:ensure_loaded(reloader),
    Forms = [{attribute, 1, module, held},
             {attribute, 1, export, [{f, 0}, {loop, 0}, {value, 0}]},
             {function, 1, f, 0, [{clause, 1, [], [], [{atom, 1, called}]}]},
             {function, 2, loop, 0,
              [{clause, 2, [], [], [{'receive', 2, [{clause, 2, [{atom, 2, stop}], [],
                                                       [{atom, 2, ok}]}]}]}]},
             {function, 3, value, 0,
              [{clause, 3, [], [], [{'fun', 3, {clauses, [{clause, 3, [], [],
                                                            [{atom, 3, lambda}]}]}}]}]}],
    {ok, held, Beam} = compile:forms(Forms, []),
    {module, held} = code:load_binary(held, "held", Beam),
    persistent_term:put({reloader, held}, {"held", Beam}),
    Value = held:value(),
    Runner = spawn(held, loop, []),
    timer:sleep(10),
    true = code:delete(held),
    io:format("deleted; the runner runs the old code: ~p~n",
              [erlang:check_process_code(Runner, held)]),
    io:format("a call through a reloading handler: ~p~n", [call(fun() -> held:f() end)]),
    io:format("the runner: alive ~p; old code beside the current: ~p~n",
              [erlang:is_process_alive(Runner), erlang:check_old_code(held)]),
    io:format("a second delete: ~p~n", [code:delete(held)]),
    io:format("the old code's function value: ~p~n", [call(Value)]),
    Runner ! stop,
    timer:sleep(10),
    io:format("the runner gone, a soft purge: ~p; a delete: ~p~n",
              [code:soft_purge(held), code:delete(held)]),
    io:format("purged: ~p; the function value: ~p~n", [code:purge(held), call(Value)]),
    halt().

call(Function) ->
    Self = self(),
    spawn(fun() ->
                  erlang:process_flag(error_handler, reloader),
                  Self ! {called, try Function() catch Class:Reason -> {Class, Reason} end}
          end),
    receive {called, What} -> What after 5000 -> timeout end.
