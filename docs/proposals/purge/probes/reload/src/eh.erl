-module(eh).
-export([undefined_function/3, undefined_lambda/3]).
%% An error handler that loads a unit again from its kept binary.
undefined_function(M, F, A) -> io:format("  eh: undefined_function ~p ~p ~p~n", [M, F, A]), error_handler:undefined_function(M, F, A).
undefined_lambda(M, Fun, Args) ->
    io:format("  eh: undefined_lambda ~p ~p~n", [M, Args]),
    case persistent_term:get({unit, M}, none) of
        none -> error_handler:undefined_lambda(M, Fun, Args);
        Bin ->
            {module, M} = code:load_binary(M, "m.beam", Bin),
            erlang:put(reloaded, M),
            io:format("  eh: reloaded ~p, fun info ~p~n", [M, erlang:fun_info(Fun, module)]),
            try apply(Fun, Args) catch C:E:St -> io:format("  eh: apply after reload: ~p:~p ~p~n", [C, E, hd(St)]), erlang:raise(C, E, St) end
    end.
