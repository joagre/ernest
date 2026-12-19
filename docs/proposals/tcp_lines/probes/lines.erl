%% Item 311: what the host's {packet, line} answers, over gen_tcp and ssl,
%% read as Ernest's socket reads, {active, once} for each read.
%% Run beside a certificate and its key:
%%   openssl req -x509 -newkey rsa:2048 -nodes -keyout key.pem -out cert.pem \
%%     -days 30 -subj /CN=localhost
%%   erlc lines.erl && erl -noshell -s lines main
-module(lines).
-export([main/0]).

main() ->
    ok = ssl:start(),
    [run(T) || T <- [gen_tcp, ssl]],
    halt().

run(T) ->
    io:format("=== ~p~n", [T]),
    case_(T, "two lines in one write", [], [<<"a\nbb\n">>], 2, keep),
    case_(T, "crlf", [], [<<"a\r\nb\n">>], 2, keep),
    case_(T, "20000-byte line, no packet_size", [], [line(20000)], 4, keep),
    case_(T, "20000-byte line, packet_size 100000", [{packet_size, 100000}], [line(20000)], 4, keep),
    case_(T, "20000-byte line, packet_size 1000", [{packet_size, 1000}], [line(20000)], 2, keep),
    case_(T, "1 MB line in 1 KB writes, no packet_size", [], pieces(line(1000000), 1000), 200, keep),
    case_(T, "partial line then close", [], [<<"done\nabc">>], 3, close),
    case_(T, "buffer option 100000, 20000-byte line", [{buffer, 100000}], [line(20000)], 3, keep),
    switch(T),
    ok.

line(N) -> <<(binary:copy(<<"x">>, N - 1))/binary, "\n">>.

pieces(<<>>, _) -> [];
pieces(B, N) when byte_size(B) =< N -> [B];
pieces(B, N) -> <<P:N/binary, R/binary>> = B, [P | pieces(R, N)].

pair(gen_tcp, Opts) ->
    {ok, L} = gen_tcp:listen(0, [binary, {active, false}, {reuseaddr, true}, {packet, raw}]),
    {ok, Port} = inet:port(L),
    {ok, C} = gen_tcp:connect("127.0.0.1", Port, [binary, {active, false}, {packet, raw}]),
    {ok, S} = gen_tcp:accept(L),
    ok = inet:setopts(S, [{packet, line} | Opts]),
    {C, S, L};
pair(ssl, Opts) ->
    {ok, L} = ssl:listen(0, [binary, {active, false}, {reuseaddr, true}, {packet, raw},
                             {certfile, "cert.pem"}, {keyfile, "key.pem"}]),
    {ok, {_, Port}} = ssl:sockname(L),
    Self = self(),
    spawn(fun() ->
              {ok, C} = ssl:connect("127.0.0.1", Port, [binary, {active, false}, {packet, raw},
                                                        {verify, verify_none}]),
              ok = ssl:controlling_process(C, Self),
              Self ! {client, C}
          end),
    {ok, T0} = ssl:transport_accept(L),
    {ok, S} = ssl:handshake(T0),
    C = receive {client, C0} -> C0 end,
    ok = ssl:setopts(S, [{packet, line} | Opts]),
    {C, S, L}.

send(gen_tcp, C, B) -> gen_tcp:send(C, B);
send(ssl, C, B) -> ssl:send(C, B).

close(gen_tcp, X) -> gen_tcp:close(X);
close(ssl, X) -> ssl:close(X).

once(gen_tcp, S) -> inet:setopts(S, [{active, once}]);
once(ssl, S) -> ssl:setopts(S, [{active, once}]).

case_(T, Name, Opts, Writes, Max, Then) ->
    {C, S, L} = pair(T, Opts),
    [ok = send(T, C, W) || W <- Writes],
    Then =:= close andalso begin timer:sleep(50), close(T, C) end,
    Got = take(T, S, Max, []),
    io:format("~s: ~s~n", [Name, show(Got)]),
    _ = close(T, C), _ = close(T, S), close(T, L).

take(_, _, 0, Acc) -> lists:reverse(Acc);
take(T, S, N, Acc) ->
    once(T, S),
    receive
        {tcp, S, B} -> take(T, S, N - 1, [{data, B} | Acc]);
        {ssl, S, B} -> take(T, S, N - 1, [{data, B} | Acc]);
        {tcp_closed, S} -> lists:reverse([closed | Acc]);
        {ssl_closed, S} -> lists:reverse([closed | Acc]);
        {tcp_error, S, E} -> lists:reverse([{error, short(E)} | Acc]);
        {ssl_error, S, E} -> lists:reverse([{error, short(E)} | Acc])
    after 1000 -> lists:reverse([timeout | Acc])
    end.

short({invalid_packet, B}) -> {invalid_packet, byte_size(B), bytes};
short(E) -> E.

show(Got) ->
    Sizes = [case G of
                 {data, B} when byte_size(B) > 20 ->
                     io_lib:format("~p bytes~s", [byte_size(B), ends(B)]);
                 {data, B} -> io_lib:format("~p", [B]);
                 Other -> io_lib:format("~p", [Other])
             end || G <- Got],
    summarize(Sizes).

ends(B) ->
    case binary:last(B) of $\n -> " LF"; _ -> "" end.

summarize(Sizes) when length(Sizes) > 8 ->
    string:join(lists:sublist(Sizes, 4), ", ") ++ io_lib:format(", ... (~p in all), ", [length(Sizes)])
        ++ string:join(lists:nthtail(length(Sizes) - 2, Sizes), ", ");
summarize(Sizes) -> string:join(Sizes, ", ").

%% A line in line mode, then raw for the rest: what the raw read gets.
switch(T) ->
    {C, S, L} = pair(T, []),
    ok = send(T, C, <<"head\nRAW\nmore">>),
    timer:sleep(50),
    First = take(T, S, 1, []),
    ok = case T of gen_tcp -> inet:setopts(S, [{packet, raw}]); ssl -> ssl:setopts(S, [{packet, raw}]) end,
    Second = take(T, S, 1, []),
    io:format("switch to raw after a line: ~s then ~s~n", [show(First), show(Second)]),
    %% raw first, then line
    ok = send(T, C, <<"x\ny\n">>),
    timer:sleep(50),
    Third = take(T, S, 1, []),
    io:format("raw read of two lines: ~s~n", [show(Third)]),
    close(T, C), close(T, S), close(T, L).
