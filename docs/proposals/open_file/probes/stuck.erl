%% A process ended while the host reads for it, OTP alone: a read of a named
%% pipe that nothing writes to stands in for a read a device does not answer.
%% erlc stuck.erl && erl -noshell -pa . -run stuck main DIR
-module(stuck).
-export([main/1]).

main([Dir]) ->
    P = filename:join(Dir, "pipe"),
    file:delete(P),
    [] = os:cmd("mkfifo " ++ P),
    Self = self(),
    Pid = spawn(fun() ->
                        {ok, F} = file:open(P, [read, write, raw, binary]),
                        Self ! opened,
                        Self ! {read, file:read(F, 4)}
                end),
    receive opened -> ok end,
    timer:sleep(200),
    io:format("descriptors on the pipe while the read waits: ~p~n", [fds(P)]),
    Ref = monitor(process, Pid),
    T0 = erlang:monotonic_time(microsecond),
    exit(Pid, kill),
    Told = receive {'DOWN', Ref, _, _, Why} -> {Why, erlang:monotonic_time(microsecond) - T0}
           after 2000 -> not_told_in_2s end,
    io:format("the kill told: ~p~n", [Told]),
    AsTold = fds(P),
    timer:sleep(1000),
    io:format("descriptors as it is told: ~p, a second on: ~p~n", [AsTold, fds(P)]),
    {ok, W} = file:open(P, [read, write, raw, binary]),
    ok = file:write(W, <<"xxxx">>),
    timer:sleep(200),
    ok = file:close(W),
    io:format("descriptors once the read has bytes: ~p~n", [fds(P)]),
    file:delete(P),
    halt().

fds(Path) ->
    {ok, Names} = file:list_dir("/proc/self/fd"),
    length([N || N <- Names, file:read_link("/proc/self/fd/" ++ N) =:= {ok, Path}]).
