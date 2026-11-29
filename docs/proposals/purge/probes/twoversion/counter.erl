%% Erlang's two-version limit: a process in a loop of this module lives
%% through a second load, running the old version, and the third load's
%% purge kills it. OTP alone, from this directory; it prints true, then
%% false:
%%   erl -noshell -eval '{ok,counter}=c:c(counter), P=counter:start(), {ok,counter}=c:c(counter), io:format("~p~n",[is_process_alive(P)]), {ok,counter}=c:c(counter), io:format("~p~n",[is_process_alive(P)]), halt().'
-module(counter).
-export([start/0, loop/1]).
start() -> spawn(fun() -> loop(0) end).
loop(N) ->
    receive
        {inc, K} -> loop(N + K);
        {get, From} -> From ! {count, N}, loop(N)
    end.
