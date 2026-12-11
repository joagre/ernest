%% Once a test has its own Down of a worker, does a wait for the
%% deliveries to a server (ern_waits:delivered/1) put the server's Down of
%% the same worker ahead of the test's next call? 3,000 rounds of each way.
%% Run from the repository's root, the toolchain and its tests built:
%%   erlc -o $D down_order.erl
%%   erl -noshell -pa build/*/ebin build/toolchain/*/ebin build/runtime/test \
%%       -pa $D -eval 'down_order:main()'
%% and `down_order:loaded()` for the third way beside a busy loop on each
%% scheduler.
-module(down_order).
-export([main/0, loaded/0]).

program(Mode) ->
    "type CounterMsg = Count(Reply(Int)) | Ended(Down)\n"
    "type MainMsg = Gone(Down)\n"
    "type Work = Work\n"
    "foreign fn delivered(process : Process) : Foreign.Term = \"ern_waits:delivered/1\"\n"
    "fn counting(count : Int) : Unit receiving CounterMsg =\n"
    "    receive {\n"
    "        Count(reply) -> { answer(reply, count); counting(count) }\n"
    "      | Ended(_) -> counting(count + 1)\n"
    "    }\n"
    "fn round() : Bool receiving MainMsg = {\n"
    "    let worker = spawn(fn() = receive { Work -> Unit });\n"
    "    let server = spawn(fn() = {\n"
    "        monitor(Process.fromAddress(worker), Ended);\n"
    "        counting(0)\n"
    "    });\n"
    "    let _ = Address.call(server, Count, 1000);\n"
    "    monitor(Process.fromAddress(worker), Gone);\n"
    "    kill(Process.fromAddress(worker));\n"
    ++ case Mode of
           own_and_delivered ->
               "    receive { Gone(_) -> Unit };\n"
               "    let _ = delivered(Process.fromAddress(server));\n";
           own_only ->
               "    receive { Gone(_) -> Unit };\n";
           delivered_only ->
               "    let _ = delivered(Process.fromAddress(server));\n"
       end ++
    "    let seen = Address.call(server, Count, 1000) == Some(1);\n"
    ++ case Mode of
           delivered_only -> "    receive { Gone(_) -> Unit };\n";
           _ -> ""
       end ++
    "    kill(Process.fromAddress(server));\n"
    "    seen\n"
    "}\n"
    "fn rounds(left : Int, missed : Int) : Int receiving MainMsg =\n"
    "    if left == 0 then missed\n"
    "    else rounds(left - 1, if round() then missed else missed + 1)\n"
    "export fn main() : Unit receiving MainMsg =\n"
    "    Io.println(Int.toString(rounds(3000, 0)))\n".

main() ->
    [begin
         {Outcome, Output} = ern_program:run(program(Mode)),
         io:format("~p: ~p misses of 3000 (~p)~n", [Mode, string:trim(Output), Outcome])
     end || Mode <- [own_only, delivered_only, own_and_delivered]],
    halt(0).

%% The same third mode, with a busy loop on each scheduler beside it.
loaded() ->
    Spin = fun Spin() -> Spin() end,
    Spinners = [spawn(Spin) || _ <- lists:seq(1, erlang:system_info(schedulers_online))],
    {Outcome, Output} = ern_program:run(program(own_and_delivered)),
    [exit(P, kill) || P <- Spinners],
    io:format("own_and_delivered under load: ~p misses of 3000 (~p)~n",
              [string:trim(Output), Outcome]),
    halt(0).
