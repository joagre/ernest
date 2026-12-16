%% What a call of C costs by a NIF, by a long NIF, by a port, and by a port
%% that a process of its own holds, as a socket's does; what the start of a C
%% process costs; and whether one that never returns ends with its owner.
%% run.sh builds and runs it.
-module(native).
-export([main/0, sum/1, long_sum/1]).
-on_load(load/0).

load() -> erlang:load_nif("./sum_nif", 0).
sum(_Bytes) -> erlang:nif_error(not_loaded).
long_sum(_Bytes) -> erlang:nif_error(not_loaded).

main() ->
    Port = opened([]),
    Holder = spawn_link(fun() -> held(opened([])) end),
    io:format("~10s ~10s ~10s ~10s ~10s~n", ["bytes", "nif", "long nif", "port", "held port"]),
    lists:foreach(fun(Size) -> row(Size, Port, Holder) end, [8, 3000, 100000, 1000000]),
    Start = microseconds(fun() ->
                                 P = opened([]),
                                 _ = port_sum(P, <<1>>),
                                 port_close(P)
                         end, 300),
    io:format("a C process started, called once and closed: ~.1f us~n", [Start]),
    io:format("looping when its owner is killed, alive after 300 ms: ~p~n", [outlives(["loop"])]),
    io:format("the same with the watching thread: ~p~n", [outlives(["loop", "watch"])]),
    halt().

row(Size, Port, Holder) ->
    Bytes = binary:copy(<<7>>, Size),
    Count = if Size < 10000 -> 20000; true -> 1000 end,
    Times = [microseconds(Call, Count)
             || Call <- [fun() -> sum(Bytes) end, fun() -> long_sum(Bytes) end,
                         fun() -> port_sum(Port, Bytes) end,
                         fun() -> held_sum(Holder, Bytes) end]],
    io:format("~10w ~10.2f ~10.2f ~10.2f ~10.2f~n", [Size | Times]).

opened(Args) ->
    open_port({spawn_executable, "./sum_port"}, [{packet, 4}, binary, {args, Args}]).

port_sum(Port, Bytes) ->
    port_command(Port, Bytes),
    receive {Port, {data, <<Total:64>>}} -> Total end.

held(Port) ->
    receive {From, Ref, Bytes} -> From ! {Ref, port_sum(Port, Bytes)} end,
    held(Port).

held_sum(Holder, Bytes) ->
    Ref = monitor(process, Holder),
    Holder ! {self(), Ref, Bytes},
    receive {Ref, Total} -> demonitor(Ref, [flush]), Total end.

outlives(Args) ->
    Me = self(),
    Owner = spawn(fun() ->
                          Port = opened(Args),
                          receive {Port, {data, _}} -> ok end,
                          {os_pid, Pid} = erlang:port_info(Port, os_pid),
                          Me ! {started, Pid},
                          receive never -> ok end
                  end),
    receive {started, Pid} -> ok end,
    exit(Owner, kill),
    timer:sleep(300),
    Number = integer_to_list(Pid),
    Alive = os:cmd("kill -0 " ++ Number ++ " 2>/dev/null && echo yes") =:= "yes\n",
    _ = Alive andalso os:cmd("kill -9 " ++ Number),
    Alive.

microseconds(Call, Count) ->
    Call(),
    {Time, ok} = timer:tc(fun() -> repeated(Call, Count) end),
    Time / Count.

repeated(_Call, 0) -> ok;
repeated(Call, Count) -> _ = Call(), repeated(Call, Count - 1).
