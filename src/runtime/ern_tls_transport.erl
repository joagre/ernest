%% Report Appendix E.18: the transport the host's ssl runs a connection
%% over, which ern_tcp gives it by ssl's `cb_info`. It is gen_tcp in every
%% function but two: its shutdown of both ways and its close first drop
%% what has arrived on the host's socket and no read has taken
%% (emptied/1), so that a close over TLS resets nothing for bytes the
%% program never read, as one over TCP does not. The host's ssl calls both
%% in its own process of the connection, which owns the host's socket,
%% once it has written the record that ends the connection: the shutdown
%% at an ordinary end, and the close at the closer's bound, after a fatal
%% alert of its own and at a handshake cut off.
%%
%% With a transport that is not gen_tcp the host's ssl closes without its
%% wait for the far end's answer, which its clauses for gen_tcp alone make
%% (docs/otp_bugs.md, 10). Over TCP the socket's process and its closer
%% drop what has arrived the same way just before they close the host's
%% socket (ern_tcp:host_closed/2). The log's *The Transport Module and What
%% Has Arrived* says why.
-module(ern_tls_transport).

-export([listen/2, accept/2, connect/4, send/2, shutdown/2, close/1, setopts/2, getopts/2,
         getstat/2, peername/1, sockname/1, port/1, controlling_process/2, emptied/1]).

-spec listen(inet:port_number(), [gen_tcp:listen_option()]) ->
          {ok, inet:socket()} | {error, term()}.
listen(Port, Options) ->
    gen_tcp:listen(Port, Options).

-spec accept(inet:socket(), timeout()) -> {ok, inet:socket()} | {error, term()}.
accept(Listening, Timeout) ->
    gen_tcp:accept(Listening, Timeout).

-spec connect(inet:socket_address() | inet:hostname(), inet:port_number(),
              [gen_tcp:connect_option()], timeout()) -> {ok, inet:socket()} | {error, term()}.
connect(Host, Port, Options, Timeout) ->
    gen_tcp:connect(Host, Port, Options, Timeout).

-spec send(inet:socket(), iodata()) -> ok | {error, term()}.
send(Socket, Data) ->
    gen_tcp:send(Socket, Data).

%% Report Appendix E.18: the host's ssl shuts both ways down at an ordinary
%% end, once the record that ends the connection is written, and what has
%% arrived is dropped first.
-spec shutdown(inet:socket(), read | write | read_write) -> ok | {error, term()}.
shutdown(Socket, read_write) ->
    emptied(Socket),
    gen_tcp:shutdown(Socket, read_write);
shutdown(Socket, How) ->
    gen_tcp:shutdown(Socket, How).

%% Report Appendix E.18: the host's ssl closes at the closer's bound, after
%% a fatal alert of its own and at a handshake cut off, after what it
%% writes then, and what has arrived is dropped first. A listener's close
%% comes here too, whose first read answers an error.
-spec close(inet:socket()) -> ok.
close(Socket) ->
    emptied(Socket),
    gen_tcp:close(Socket).

-spec setopts(inet:socket(), [gen_tcp:option()]) -> ok | {error, term()}.
setopts(Socket, Options) ->
    inet:setopts(Socket, Options).

-spec getopts(inet:socket(), [gen_tcp:option_name()]) ->
          {ok, [gen_tcp:option()]} | {error, term()}.
getopts(Socket, Options) ->
    inet:getopts(Socket, Options).

-spec getstat(inet:socket(), [inet:stat_option()]) ->
          {ok, [{inet:stat_option(), integer()}]} | {error, term()}.
getstat(Socket, Options) ->
    inet:getstat(Socket, Options).

-spec peername(inet:socket()) ->
          {ok, {inet:ip_address(), inet:port_number()}} | {error, term()}.
peername(Socket) ->
    inet:peername(Socket).

-spec sockname(inet:socket()) ->
          {ok, {inet:ip_address(), inet:port_number()}} | {error, term()}.
sockname(Socket) ->
    inet:sockname(Socket).

-spec port(inet:socket()) -> {ok, inet:port_number()} | {error, term()}.
port(Socket) ->
    inet:port(Socket).

-spec controlling_process(inet:socket(), pid()) -> ok | {error, term()}.
controlling_process(Socket, Pid) ->
    gen_tcp:controlling_process(Socket, Pid).

%% Report Appendix E.18: what has arrived on the host's socket and no read
%% has taken, dropped: read by reads that do not wait, until one answers
%% none, or until the bytes dropped reach the kernel's buffer for receiving
%% as the drop began, the host's `recbuf`, so that a far end that sends as
%% fast as it can does not hold the close. A listening socket answers the
%% first read with an error, and one whose connection has failed answers
%% the host's `recbuf` with no option or an error, and is not read.
-spec emptied(inet:socket()) -> ok.
emptied(Socket) ->
    case inet:getopts(Socket, [recbuf]) of
        {ok, [{recbuf, Size}]} ->
            _ = inet:setopts(Socket, [{active, false}]),
            emptying(Socket, Size);
        _ ->
            ok
    end.

emptying(Socket, Left) when Left > 0 ->
    case gen_tcp:recv(Socket, 0, 0) of
        {ok, Bytes} -> emptying(Socket, Left - byte_size(Bytes));
        {error, _} -> ok
    end;
emptying(_, _) ->
    ok.
