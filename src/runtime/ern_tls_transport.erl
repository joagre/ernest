%% Report Appendix E.18: the transport the host's ssl runs a connection
%% over, which ern_tcp gives it by ssl's `cb_info`. It is gen_tcp in every
%% function but two: its shutdown of both ways and its close drop what has
%% arrived on the host's socket and no read has taken (ern_tcp:emptied/1),
%% so that a close over TLS resets nothing for bytes the program never
%% read, as one over TCP does not. The host's ssl calls both in its own
%% process of the connection, which owns the host's socket: the shutdown at
%% an ordinary end, once the host has taken the record that ends the
%% connection, and the close at the closer's bound, after a fatal alert of
%% its own and at a handshake cut off.
%%
%% The shutdown shuts nothing. The host postpones a shutdown until it holds
%% none of what it has taken, and drops what it holds where a send comes
%% meanwhile, as the closer's waits on the record are sends
%% (ern_tcp:lingering/4); the host's socket closes once the closer closes
%% the connection, as ssl's process of it ends.
%%
%% With a transport that is not gen_tcp the host's ssl closes without its
%% wait for the far end's answer, which its clauses for gen_tcp alone make,
%% at a close and, for up to its `alert_timeout`, after a fatal alert of its
%% own (docs/otp_bugs.md, 10). Over TCP the socket's process and its closer
%% drop what has arrived the same way just before they close the host's
%% socket (ern_tcp:host_closed/2). The log's *The Transport Module and What
%% Has Arrived* says why.
-module(ern_tls_transport).

-export([listen/2, accept/2, connect/4, send/2, shutdown/2, close/1, setopts/2, getopts/2,
         getstat/2, peername/1, sockname/1, port/1, controlling_process/2]).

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
%% end, once the host has taken the record that ends the connection, and
%% what has arrived is dropped then; nothing is shut. No test fails with the
%% host's shutdown put back: it loses the record only where the host still
%% holds it, the kernel's buffers full as the host's queue empties, a moment
%% no test can choose, and the far end's ssl answers a close without the
%% record as one with it.
-spec shutdown(inet:socket(), read | write | read_write) -> ok | {error, term()}.
shutdown(Socket, read_write) ->
    ern_tcp:emptied(Socket);
shutdown(Socket, How) ->
    gen_tcp:shutdown(Socket, How).

%% Report Appendix E.18: the host's ssl closes at the closer's bound, after
%% a fatal alert of its own and at a handshake cut off, after what it
%% writes then, and what has arrived is dropped first. A listener's close
%% comes here too, whose first read answers an error.
-spec close(inet:socket()) -> ok.
close(Socket) ->
    ern_tcp:emptied(Socket),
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
