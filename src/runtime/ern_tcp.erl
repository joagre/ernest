%% Report §8.2, Appendix E.18: the process behind Tcp's reference, and the
%% processes behind a listener and a socket. A socket is a process: it owns
%% the host's socket and lives until Close, answering each read from the
%% bytes it holds, then, over TLS, the failure of a handshake that failed,
%% and then `Left(Closed)` once its connection has closed, and its address
%% can be monitored, killed, and adapted like any other.
%%
%% Each request that waits carries its milliseconds, and the process that
%% owns the stream decides whether time ran out, so that a request that
%% timed out has taken nothing; an accept or a read without a time carries
%% none, and waits with no deadline and no timer. Such a request, a
%% connect, an accept, a read or a write, is a source (report §8.6),
%% counted from its arrival until answered or dropped, with a time or
%% without. A listen waits on the host alone, and its caller's call to this
%% process, which the reaper reads, covers it.
%%
%% A socket splits lines itself, from the bytes it holds, since the host's
%% line mode cuts a long line at its own size and drops the last bytes
%% before a close (the log's *A Socket Reads Lines*).
%%
%% A listener and a socket over TLS are the same processes over the host's
%% ssl, whose functions mirror gen_tcp's and inet's: the host's socket is
%% gen_tcp's or ssl's, and its Transport, `gen_tcp` or `ssl`, names the
%% module that carries it out (docs/design/runtime.md).
-module(ern_tcp).

-export([loop/0, emptied/1, strict_address/1, is_lax_address/1]).

-include_lib("kernel/include/file.hrl").
-include_lib("public_key/include/public_key.hrl").

%% Report Appendix E.18: the host's process of a connection over TLS
%% hibernates after a millisecond's wait, the host's shortest timer.
-define(TLS_HIBERNATION, [{hibernate_after, 1}]).

%% Report Appendix E.18: the transport the host's ssl runs a connection
%% over, gen_tcp but that its shutdown of both ways drops what has arrived
%% unread and shuts nothing, and its close drops it first
%% (ern_tls_transport), with gen_tcp's tags.
-define(TLS_TRANSPORT,
        [{cb_info, {ern_tls_transport, tcp, tcp_closed, tcp_error, tcp_passive}}]).

%% Report Appendix E.18: a listener's backlog, the largest the host keeps,
%% which the kernel lowers to its own limit. The host keeps a backlog's
%% low 16 bits, so that 65536 listens with none (docs/otp_bugs.md, 20).
-define(BACKLOG, 65535).

%% Report Appendix E.18: a listener's and a socket's loops end only in an
%% exit, however they end, so the fun `opened` spawns never returns, which
%% Dialyzer would report.
-dialyzer({nowarn_function, opened/6}).

%% Report Appendix E.18: the host's handshake answers a key's file it
%% cannot decode as the connection begins as `{keyfile, Reason}`, a reason
%% its specification leaves out (docs/otp_bugs.md, 47), which Dialyzer
%% would report.
-dialyzer({no_match, handshake/2}).

%% Report §8.6: each receive that can wait, by its kind (docs/code_style.md).
-receives({own_process, [serve/2, counted_request/2, watched_request/3, opened/6, listener_loop/1,
                         listener_closed/1, socket_process/6, writing/3, handshake_failed/2,
                         socket_loop/1, closer/1, waited/4, waiter/3]}).

%% A listener's process: the TCP process, its transport, the host's socket,
%% over TLS the files of its certificate and its key, `{CertificateFile,
%% KeyFile}`, which a handshake that fails over one names, `none` over
%% TCP, its owner's monitor, and each accept it has taken and whose worker
%% it has not yet seen end, by the accept's reply.
-record(listener, {tcp, transport, socket, files = none, monitor_ref, accepts = #{}}).

%% An accept a listener holds: its worker, and its caller's monitor,
%% `dropped` once the accept is dropped and its worker killed.
-record(accept, {worker, caller}).

%% A socket's process: its transport, the host's socket, the writer that
%% writes to it, its owner and the owner's monitor, the reads waiting,
%% oldest first, the writes the writer holds, oldest first, the bytes no
%% read has taken, how many of their first bytes are searched and hold no
%% line feed, whether the connection is open or closed, or, for a socket
%% over TLS that accept answered, `{handshaking, Files}` until its
%% handshake ends, Files the listener's, and the failure of a
%% handshake that failed with no read or write waiting, until a read or
%% write answers it, `none` where there is none. The host's socket is asked
%% for bytes only while the oldest read waits, so a program that stops
%% reading holds the far end back.
-record(connection, {transport, socket, writer, owner, monitor_ref, waiting = [],
                     writes = [], buffer = <<>>, searched = 0, state = open,
                     failure = none}).

%% A read waiting: its kind, `piece` for a read or a readForever and
%% `{line, Limit}` for a line read, its reply, the reference of its
%% caller's monitor, which names the read to its timer too, its deadline
%% and its timer, each `none` for a read without a time.
-record(read, {kind, reply, monitor_ref, deadline, timer}).

%% A write the writer holds, oldest first in the connection: its reply, its
%% deadline, and its timer, `expired` once it has answered `Left(Timeout)`.
-record(write, {reply, deadline, timer}).

%% A socket's closer: its transport, the host's socket, what it does once
%% the host holds none of the socket's bytes (ending/2), its waiter, made
%% at its first ask, and the moment the socket ended.
-record(closing, {transport, socket, ending, waiter = none, ended}).

%% Report Appendix E.18: how long the host's socket may send what the far
%% end has not taken once the socket has ended: until 5 seconds pass with
%% nothing given the kernel, and 3 minutes in all. The closer waits on the
%% host's watermarks until the first of the two bounds it meets
%% (lingering/4).
-define(LINGER_IDLE, 5000).
-define(LINGER_LIMIT, 180000).

%% Report Appendix E.18: the host's largest watermark, a signed 32-bit
%% integer, under which the host holds back no send a closer meets.
-define(UNHELD, 16#7fffffff).

%% Report §8.6: every listener and socket is linked to this process, which
%% the runtime kills when the program ends, so none outlives it; this
%% process traps the exits, so that one ending takes nothing else with it,
%% and forgets what the runtime recorded of the one that ended.
-spec loop() -> no_return().
loop() ->
    process_flag(trap_exit, true),
    serve(erlang:self(), unstarted).

%% Ssl is whether the host's ssl is started, which the first request over
%% TLS does (with_ssl/3). E.0 shape rule 8: a connect given no time, 0 or
%% below, has run out as it begins, and the host is asked nothing.
serve(Tcp, Ssl) ->
    receive
        {'Connect', _, _, Ms, _, Reply} when Ms =< 0 ->
            ern_rt:answer(Reply, {'Left', 'Timeout'}),
            serve(Tcp, Ssl);
        {'ConnectTls', _, _, _, Ms, _, Reply} when Ms =< 0 ->
            ern_rt:answer(Reply, {'Left', 'Timeout'}),
            serve(Tcp, Ssl);
        {'Listen', Host, Port, Owner, Reply} ->
            requested(fun() -> listen(Tcp, Host, Port, plain, Owner, Reply) end, Reply),
            serve(Tcp, Ssl);
        {'ListenTls', Host, Port, Certificate, Key, Owner, Reply} ->
            Kind = {tls, Certificate, Key},
            serve(Tcp, with_ssl(Ssl, Reply,
                                fun() ->
                                    requested(fun() -> listen(Tcp, Host, Port, Kind, Owner, Reply)
                                              end, Reply)
                                end));
        {'Connect', Host, Port, Ms, Owner, Reply} ->
            counted_request(fun() ->
                                connect(Tcp, Host, Port, plain, ern_rt:deadline(Ms), Owner, Reply)
                            end, Reply),
            serve(Tcp, Ssl);
        {'ConnectTls', Host, Port, Verification, Ms, Owner, Reply} ->
            Kind = {tls, Verification},
            serve(Tcp, with_ssl(Ssl, Reply,
                                fun() ->
                                    counted_request(fun() ->
                                                        connect(Tcp, Host, Port, Kind,
                                                                ern_rt:deadline(Ms), Owner, Reply)
                                                    end, Reply)
                                end));
        {'EXIT', Pid, _} ->
            ern_rt:forget_opened(Pid),
            serve(Tcp, Ssl)
    end.

%% Report Appendix E.18, §12: a request over TLS, made once the host's ssl
%% is started, which the first such request of a launch does where nothing
%% has, a node's carrier among them, whose distribution runs without it;
%% the host loads its modules each at its first call. A start that fails
%% answers the request with the host's reason, and the next request tries
%% again. At a full table of processes the host's start may end the run or
%% never answer (docs/otp_bugs.md, 17).
%%
%% Report Appendix E.18: over TLS the host takes one piece ahead of the
%% reads, its ssl's `internal_active_n` set to 1 where its own is a
%% hundred. The host reads it as each connection starts, a listener's and
%% a connect's alike; it is kept should a later start load the
%% application again, and set with no limit of time, as the start's own
%% calls are made (the log's *What One Read Answers*).
with_ssl(started, _, Request) ->
    Request(),
    started;
with_ssl(unstarted, Reply, Request) ->
    ok = application:set_env(ssl, internal_active_n, 1, [{persistent, true}, {timeout, infinity}]),
    case application:ensure_all_started(ssl) of
        {ok, _} ->
            with_ssl(started, Reply, Request);
        {error, Error} ->
            ern_rt:answer(Reply, {'Left', ern_io:other(Error, fun ssl:format_error/1)}),
            unstarted
    end.

%% A worker of its own for a request, which Work carries out and answers.
%% Report §7.4, §12.5: where the host's table of processes is full, it
%% cannot be made, and the request answers `Left(Other("error:system_limit"))`,
%% the process that took the request living on.
requested(Work, Reply) ->
    try erlang:spawn(Work)
    catch error:system_limit -> ern_rt:answer(Reply, {'Left', ern_io:limited()})
    end.

%% The same for a request that waits, its worker counted as a source before
%% it starts, so that its answer cannot come before its count; it ends the
%% count itself.
counted_request(Work, Reply) ->
    try erlang:spawn(fun() -> receive go -> Work() end end) of
        Worker ->
            ern_rt:source_begin(Worker),
            Worker ! go
    catch
        error:system_limit -> ern_rt:answer(Reply, {'Left', ern_io:limited()})
    end.

%% The same for an accept, its worker watched by the listener, whose close
%% waits for each to end (listener_closed/1), and its caller watched, so
%% that an accept whose caller has ended is dropped (dropped_accept/2):
%% Accepts with it, by its reply, which each monitor's `DOWN` carries.
watched_request(Work, Reply, Accepts) ->
    try erlang:spawn_opt(fun() -> receive go -> Work() end end,
                         [{monitor, [{tag, {worker, Reply}}]}]) of
        {Worker, _} ->
            ern_rt:source_begin(Worker),
            Caller = erlang:monitor(process, ern_rt:reply_process(Reply),
                                    [{tag, {caller, Reply}}]),
            Worker ! go,
            Accepts#{Reply => #accept{worker = Worker, caller = Caller}}
    catch
        error:system_limit ->
            ern_rt:answer(Reply, {'Left', ern_io:limited()}),
            Accepts
    end.

%% A listener or a socket, linked to the TCP process and recorded as opened
%% before its address is given out (report §8.6), by Record, under the
%% function that opened it, and as started by its owner (Appendix E.18),
%% whom it watches from before then too, so that what an owner holds is
%% what watches it (ern_rt:evaluate/3). Handover gives the process the
%% host's socket, and Loop is given the monitor, what Made made in the
%% process before its address is given out, a socket's writer, and what
%% Handover answered, what the process starts from, once it has answered
%% (handed_over/4). Report §7.4,
%% §12.5: where the host's table of processes is full, so that the process
%% or what Made makes cannot be made, the host's error is raised here,
%% before the address is given out (held_open/3).
%%
%% Report §6.9: it opens once it is recorded and before its address is
%% given out, so that a run its owner begins once the open has answered is
%% not the run that opened it, however late the process runs then
%% (ern_rt:opened_now/1).
%%
%% It traps exits from its start, so that however it ends, by a kill, with
%% the program or with the TCP process, a socket closes its host's socket
%% itself (close_socket/3), while a listener ends with its own open, which
%% the host closes as the process it is connected to dies (listener_loop/1).
%%
%% Report Appendix E.18, §6.9: it watches its opener until the opener has
%% handed it the host's socket, or, over TLS, has met the host's refusal of
%% the handover (handed_over/4), and ends where the opener ends first, the
%% worker of an accept the listener drops as it opens the accept's socket,
%% which the listener kills (dropped_accept/2): what Made made ends with
%% it, and the host closes the host's socket with the process that held it
%% last.
opened(Tcp, Handover, Made, Loop, Record, Owner) ->
    Opener = erlang:self(),
    Pid = erlang:spawn(fun() ->
                           process_flag(trap_exit, true),
                           link(Tcp),
                           OpenerRef = erlang:monitor(process, Opener),
                           MonitorRef = erlang:monitor(process, Owner),
                           try Made() of
                               Held ->
                                   Opener ! {erlang:self(), watching},
                                   receive
                                       {go, Start} ->
                                           erlang:demonitor(OpenerRef, [flush]),
                                           Loop(MonitorRef, Held, Start);
                                       {'DOWN', OpenerRef, process, _, _} ->
                                           exit({ern, killed})
                                   end
                           catch
                               error:system_limit -> Opener ! {erlang:self(), system_limit}
                           end
                       end),
    receive
        {Pid, watching} -> ok;
        {Pid, system_limit} -> erlang:error(system_limit)
    end,
    Record(Pid),
    ern_rt:opened_now(Pid),
    Pid ! {go, Handover(Pid)},
    Pid.

%% Report Appendix E.18: a listener on the interface the host's name or
%% address names, over TCP or over TLS, whose certificate and key the
%% host's ssl reads as it listens, each found a file first (regular_file/1),
%% and the key refused where it is found not the certificate's
%% (is_another_key/2).
%% Every request is answered: a port out of range, and what the host
%% refuses by raising, are errors as much as what it answers. The port is
%% checked first, then the host, and the kind's files last, so that a
%% request one of the first refuses reads no file.
listen(Tcp, Host, Port, Kind, Owner, Reply) ->
    Answer = case in_range(Port) of
                 false -> {'Left', 'Invalid'};
                 true -> listened(Tcp, ip_address(Host), Port, Kind, Owner)
             end,
    ern_rt:answer(Reply, Answer).

listened(_, {error, Error}, _, _, _) ->
    {'Left', io_error(gen_tcp, Error)};
listened(_, invalid, _, _, _) ->
    {'Left', 'Invalid'};
listened(Tcp, {ok, IpAddress}, Port, Kind, Owner) ->
    case listening(Kind) of
        {error, Error} ->
            {'Left', Error};
        {Transport, Site, KindOptions} ->
            Options = [binary, {active, false}, {reuseaddr, true}, {packet, raw},
                       {backlog, ?BACKLOG}, {ip, IpAddress}]
                ++ family(IpAddress) ++ family_alone(IpAddress) ++ KindOptions,
            case listened_socket(Transport, Port, Options) of
                {ok, Socket} ->
                    %% report §6.9, Appendix E.18: owned by the process that
                    %% opened it, with which it ends
                    Loop = fun(MonitorRef, none, none) ->
                               listener_loop(#listener{tcp = Tcp, transport = Transport,
                                                       socket = Socket,
                                                       files = tls_files(KindOptions),
                                                       monitor_ref = MonitorRef})
                           end,
                    Record = fun(Pid) -> ern_rt:opened_listener(Pid, Site, Owner) end,
                    Open = fun(Listening) ->
                               Handover = fun(Pid) ->
                                              handed_over(Transport, Listening, Pid, none)
                                          end,
                               opened(Tcp, Handover, fun() -> none end, Loop, Record, Owner)
                           end,
                    held_open(Open, Transport, Socket);
                {error, Error} ->
                    failed(Transport, Error);
                {undecoded, Undecoded} ->
                    {'Left', Undecoded}
            end
    end.

%% Report Appendix E.18: the host's listen. Over TLS the host's ssl decodes
%% the certificate's file and then the key's with no try around either, and
%% raises where one does not decode: `{badmatch, [Line]}` for a block that
%% says it is encrypted and holds none of an encrypted block's lines, the
%% next line its base64, and `{badmatch, {error, {asn1, _}}}` for a block
%% that says it holds a key encrypted in PKCS #8 and holds none, its bytes
%% in the raise. Every raise but the full table's (is_limited/1) is
%% answered for the file it concerns in Ernest's words (undecoded/1), and
%% never with the host's term, which may hold the key.
listened_socket(gen_tcp, Port, Options) ->
    guarded(fun() -> gen_tcp:listen(Port, Options) end);
listened_socket(ssl, Port, Options) ->
    try ssl:listen(Port, Options)
    catch
        _:Error ->
            case is_limited(Error) of
                true -> {error, Error};
                false -> {undecoded, undecoded(tls_files(Options))}
            end
    end.

%% The files of a listener's certificate and key a kind's options name,
%% `{CertificateFile, KeyFile}`, `none` where they name none.
tls_files(Options) ->
    case {lists:keyfind(certfile, 1, Options), lists:keyfind(keyfile, 1, Options)} of
        {{certfile, CertificateFile}, {keyfile, KeyFile}} -> {CertificateFile, KeyFile};
        _ -> none
    end.

%% Report Appendix E.18: of a listener's two files, where the host could
%% not decode one, the one it concerns in Ernest's words: the
%% certificate's where its text does not decode, `cert.pem: no
%% certificate`, and else the key's, `key.pem: not a key`, as the host
%% decodes them in that order.
undecoded({CertificateFile, KeyFile}) ->
    case is_decoded(CertificateFile) of
        true -> file_other(KeyFile, "not a key");
        false -> file_other(CertificateFile, "no certificate")
    end.

%% Whether the text of a file in PEM decodes, as the host decodes it.
is_decoded(File) ->
    try
        {ok, Pem} = file:read_file(File, [raw]),
        is_list(public_key:pem_decode(Pem))
    catch
        _:_ -> false
    end.

%% What Open answers with the listener or the socket it opens over the
%% host's Socket. Report §7.4, §12.5: where the host's table of processes
%% is full, so that its process cannot be made (opened/6), the host's
%% socket is closed, and the request answers as at a full table
%% (ern_io:limited/0).
held_open(Open, Transport, Socket) ->
    try {'Right', Open(Socket)}
    catch
        error:system_limit ->
            Transport:close(Socket),
            {'Left', ern_io:limited()}
    end.

%% Report Appendix E.18: what a listener's kind adds, its transport, its
%% site and, over TLS, the server's certificate, its chain after it, and
%% its key, the refusal of a renegotiation a client asks for over TLS 1.2,
%% so that a connection's parameters are its handshake's over both
%% versions, and the transport the host's ssl runs each connection over.
%% A key that is not the certificate's is refused before the host is given
%% the two (is_another_key/2).
listening(plain) ->
    {gen_tcp, <<"Tcp.listen">>, []};
listening({tls, {'Path', Certificate}, {'Path', Key}}) ->
    case {regular_file(Certificate), regular_file(Key)} of
        {{error, Error}, _} -> {error, Error};
        {_, {error, Error}} -> {error, Error};
        {{ok, CertificateFile}, {ok, KeyFile}} ->
            case is_another_key(CertificateFile, KeyFile) of
                true ->
                    {error, file_error(KeyFile, another_key)};
                false ->
                    {ssl, <<"Tcp.listenTls">>,
                     [{certfile, CertificateFile}, {keyfile, KeyFile},
                      {client_renegotiation, false} | ?TLS_HIBERNATION ++ ?TLS_TRANSPORT]}
            end
    end.

%% Report Appendix E.18: whether the key is not the certificate's, found by
%% a signature made with it that the public key of the file's first
%% certificate does not verify. The key is the one entry of its file that
%% the host's ssl reads a key from (is_key_entry/1).
%%
%% Only a signature that fails to verify refuses. A file that cannot be
%% read or decoded, one that holds no certificate or not one key, and a key
%% the host cannot sign with are passed, and the host's ssl answers for each
%% as it listens, so that its refusals come first and no pair it takes is
%% refused here. Every error of the check passes the key, and its reason,
%% which may hold the key, is dropped; so is the term of a raise of the
%% host's where a file does not decode, which is answered in Ernest's words
%% (listened_socket/3). The key is read in the worker that answers the
%% listen, which sends none of it, and is garbage once the worker ends.
is_another_key(CertificateFile, KeyFile) ->
    try
        {CertificatePem, KeyPem} = pems(CertificateFile, KeyFile),
        {'Certificate', Der, not_encrypted} =
            lists:keyfind('Certificate', 1, public_key:pem_decode(CertificatePem)),
        [KeyEntry] = [Entry || Entry <- public_key:pem_decode(KeyPem), is_key_entry(Entry)],
        Signed = <<"Tcp.listenTls">>,
        Signature = public_key:sign(Signed, sha256, public_key:pem_entry_decode(KeyEntry)),
        not public_key:verify(Signed, sha256, Signature, public_key_of(Der))
    catch
        _:_ -> false
    end.

%% The texts of the certificate's file and of the key's.
pems(CertificateFile, KeyFile) ->
    {ok, CertificatePem} = file:read_file(CertificateFile, [raw]),
    {ok, KeyPem} = file:read_file(KeyFile, [raw]),
    {CertificatePem, KeyPem}.

%% Whether an entry in PEM is one the host's ssl reads a key from, so that
%% the key checked is the one it takes and a file of none or two is its to
%% refuse.
is_key_entry({Type, _, _}) ->
    lists:member(Type, ['RSAPrivateKey', 'DSAPrivateKey', 'ECPrivateKey', 'PrivateKeyInfo']).

%% The public key of a certificate in DER, as the host decodes one in PEM,
%% which public_key:verify/4 takes.
public_key_of(Der) ->
    #'Certificate'{tbsCertificate = #'TBSCertificate'{subjectPublicKeyInfo = Info}} =
        public_key:pkix_decode_cert(Der, plain),
    public_key:pem_entry_decode({'SubjectPublicKeyInfo',
                                 public_key:der_encode('SubjectPublicKeyInfo', Info),
                                 not_encrypted}).

%% Report Appendix E.18, E.17: a file of a listener's or a check's, by the
%% name the host's ssl takes, found a regular file as Fs finds the file it
%% reads: `Invalid` where its path holds U+0000, which names no file, and
%% where the host cannot reach it or it is no regular file, the file's name
%% and Io.errorText of what Fs answers for the path, `cert.pem: the wrong
%% kind of file` for a directory among them (file_error/2).
regular_file(Path) ->
    case binary:match(Path, <<0>>) of
        nomatch -> regular(unicode:characters_to_list(Path));
        _ -> {error, 'Invalid'}
    end.

regular(File) ->
    case file:read_file_info(File, [raw]) of
        {ok, #file_info{type = regular}} -> {ok, File};
        {ok, _} -> {error, ern_io:path_error(File, 'NotAFile')};
        {error, Error} -> {error, file_error(File, Error)}
    end.

in_range(Port) ->
    Port >= 0 andalso Port =< 65535.

%% The IP address the host's name or address stands for, IPv4's first.
%% Report Appendix E.18: a host that holds U+0000 names none. A host here
%% is an address `Tcp.ipAddress` reads, which the host's reader of
%% addresses reads as it does, other than a link-local IPv6 one, or a name,
%% a text that reader takes for no address, that holds no `:` or `%` and
%% whose last label is not digits alone: tcp.ern answers any other
%% `Invalid` before it asks.
ip_address(Host) ->
    case binary:match(Host, <<0>>) of
        nomatch -> named(unicode:characters_to_list(Host));
        _ -> invalid
    end.

named(Name) ->
    case inet:parse_address(Name) of
        {ok, IpAddress} ->
            {ok, IpAddress};
        {error, _} ->
            case guarded(fun() -> inet:getaddr(Name, inet) end) of
                {ok, IpAddress} -> {ok, IpAddress};
                {error, _} -> guarded(fun() -> inet:getaddr(Name, inet6) end)
            end
    end.

family({_, _, _, _, _, _, _, _}) -> [inet6];
family(_) -> [].

%% Report Appendix E.18: a listener takes connections of its address's
%% family alone, the host's IPV6_V6ONLY, so that one on "::" takes no IPv4
%% connection as ::ffff:a.b.c.d and one on "0.0.0.0" stands beside it on
%% its port. An IPv4 address written as IPv6's, ::ffff:a.b.c.d, is then
%% one no listener can take a connection at, which the host refuses as
%% invalid.
family_alone({_, _, _, _, _, _, _, _}) -> [{ipv6_v6only, true}];
family_alone(_) -> [].

%% What the host raises for an input it refuses, as the error it would be,
%% whatever the class it raises: a worker that dies of one answers nothing.
guarded(Call) ->
    try Call()
    catch _:Error -> {error, Error}
    end.

%% Report Appendix E.18: a connect that times out takes no connection, since
%% the host closes one it completes after its own time limit. A limit past
%% the host's longest timer is waited in slices, each a new attempt; over
%% TLS, each attempt's limit holds its handshake too. A port out of range
%% is answered first, and over TLS the file of the check's certificates is
%% read before the dial, so that what is wrong with it is answered
%% whatever the far end does.
connect(Tcp, Host, Port, Kind, Deadline, Owner, Reply) ->
    Connecting = case in_range(Port) of
                     true -> connecting(Kind, Host);
                     false -> {error, 'Invalid'}
                 end,
    case Connecting of
        {error, Error} ->
            ern_rt:end_source(Reply, {'Left', Error});
        {Transport, Site, KindOptions} ->
            Options = [binary, {active, false}, {packet, raw} | KindOptions],
            Try = fun() ->
                      case ip_address(Host) of
                          {ok, IpAddress} ->
                              %% report Appendix E.18: the address the host
                              %% names, of its own family, IPv6's included
                              guarded(fun() ->
                                          Transport:connect(IpAddress, Port,
                                                            Options ++ family(IpAddress),
                                                            ern_rt:remaining(Deadline))
                                      end);
                          Failed ->
                              Failed
                      end
                  end,
            Open = fun(Socket) -> socket_process(Tcp, Transport, Socket, open, Owner, Site) end,
            ern_rt:end_source(Reply, attempt(Transport, Try, Open, Deadline))
    end.

%% Report Appendix E.18: what a connect's kind adds, its transport, its site
%% and, over TLS, the check of the far end's certificate, the host's name
%% the far end is told and the transport the host's ssl runs the
%% connection over, or the error of the file of the check's certificates.
connecting(plain, _) ->
    {gen_tcp, <<"Tcp.connect">>, []};
connecting({tls, Verification}, Host) ->
    Reference = reference(Host),
    case verification(Verification, Reference) of
        {error, Error} -> {error, Error};
        Checked ->
            {ssl, <<"Tcp.connectTls">>,
             Checked ++ server_name(Reference) ++ ?TLS_HIBERNATION ++ ?TLS_TRANSPORT}
    end.

%% Report Appendix E.18: `Verified(caFile)` checks the far end's certificate
%% against the file's certificates, and for naming the host, which the
%% host's ssl checks under verify_peer by the name server_name/1 gives it,
%% or, for a host that is an address, by the address it connects to; a
%% certificate names a host through a wildcard, `*.example.test` naming
%% `www.example.test`, as the host's match for HTTPS reads one, where the
%% host's own match takes a name only as written. `Unverified` checks
%% nothing. The host's ssl reads the file again as it checks, from its
%% own cache of the file, which costs a handshake nothing once read. A
%% file rewritten while a connection holds it, so that it no longer
%% decodes, ends the host's ssl_manager as the cache reads it again, and
%% the host's reports print the file (docs/otp_bugs.md, 48).
verification({'Verified', {'Path', Certificates}}, Reference) ->
    case authorities(Certificates) of
        {ok, File} ->
            [{verify, verify_peer}, {cacertfile, File},
             {verify_fun, {fun verify/4, {File, Reference, held}}},
             {partial_chain, fun(Chain) -> pinned(Chain, File, Reference) end},
             {customize_hostname_check, [{match_fun, wildcards()}]}];
        Error ->
            Error
    end;
verification('Unverified', _) ->
    [{verify, verify_none}].

%% Report Appendix E.18, E.17: the file of a check's certificates, found a
%% regular file as listenTls's files are, and read: one the host's decoder
%% raises on, or from which no certificate decodes, is refused, `ca.pem: no
%% certificate`, as listenTls refuses a certificate's file that does not
%% decode or holds none (undecoded/1), and never with the raise, which may
%% hold a key the file holds. The host decodes the whole file as it
%% connects, where it does not hold it already, so the whole file is
%% decoded here, before the dial; of its certificates the first that
%% decodes is enough, so that a check over the host's whole list of
%% authorities decodes one of them.
authorities(Path) ->
    case regular_file(Path) of
        {ok, File} ->
            case file:read_file(File, [raw]) of
                {ok, Pem} ->
                    case holds_a_certificate(Pem) of
                        true -> {ok, File};
                        false -> {error, file_other(File, "no certificate")}
                    end;
                {error, Error} ->
                    {error, file_error(File, Error)}
            end;
        Error ->
            Error
    end.

%% Whether text in PEM decodes as the host decodes it, and holds a
%% certificate that decodes.
holds_a_certificate(Pem) ->
    try public_key:pem_decode(Pem) of
        Entries -> lists:any(fun is_certificate/1, Entries)
    catch
        error:_ -> false
    end.

is_certificate({'Certificate', Der, not_encrypted}) ->
    try is_tuple(public_key:pkix_decode_cert(Der, otp))
    catch
        error:_ -> false
    end;
is_certificate(_) ->
    false.

%% Report Appendix E.18: the check of each certificate of the far end's
%% chain, the host's own under verify_peer but where the host finds no
%% authority of the file's for the chain and refuses it before it looks
%% in the file for the far end's own certificate or the chain's: a far end
%% that sends one certificate, self-signed or one whose issuer the file
%% lacks, and a chain whose first, self-signed, the file lacks. The file
%% is read here on that path alone, and in pinned/3 on the path that
%% fails otherwise, so that the ordinary path costs nothing more.
%%
%% A far end's own certificate, sent alone, is taken where the file holds
%% it as sent and it names the host connected to, as the host's own check
%% reads a name, which the host leaves unchecked once it is taken. A
%% chain's first that is self-signed is no far end's own: one the file
%% holds is the chain's authority, and one it lacks is taken in its place
%% until the chain meets a certificate the file holds, the host checking
%% the chain beneath it and the far end's name; a chain that meets none is
%% refused at the far end's own. State is the file, the host, and whether
%% the chain has met a certificate the file holds: `held`, or `{unheld,
%% Held}`, the file's certificates, once an authority it lacks is taken.
verify(OtpCert, Der, {bad_cert, Reason}, {File, Reference, held} = State)
  when Reason =:= selfsigned_peer; Reason =:= unknown_ca; Reason =:= invalid_issuer ->
    Held = certificates_of(File),
    IsOwn = Reason =:= selfsigned_peer orelse not public_key:pkix_is_self_signed(OtpCert),
    case {lists:member(Der, Held), IsOwn} of
        {true, true} ->
            case names(OtpCert, Reference) of
                true -> {valid, State};
                false -> {fail, {bad_cert, hostname_check_failed}}
            end;
        {true, false} ->
            {valid, State};
        {false, true} ->
            {fail, {bad_cert, Reason}};
        {false, false} ->
            {valid, {File, Reference, {unheld, Held}}}
    end;
verify(_, _, {bad_cert, _} = Reason, _) ->
    {fail, Reason};
verify(_, _, {extension, _}, State) ->
    {unknown, State};
verify(_, Der, valid, {File, Reference, {unheld, Held}} = State) ->
    case lists:member(Der, Held) of
        true -> {valid, {File, Reference, held}};
        false -> {valid, State}
    end;
verify(_, Der, valid_peer, {_, _, {unheld, Held}} = State) ->
    case lists:member(Der, Held) of
        true -> {valid, State};
        false -> {fail, {bad_cert, unknown_ca}}
    end;
verify(_, _, valid, State) ->
    {valid, State};
verify(_, _, valid_peer, State) ->
    {valid, State}.

%% Report Appendix E.18: a chain of more than one certificate, Chain from
%% the one nearest an authority to the far end's own, which the host offers
%% before it checks it, so that the chain leads to a certificate the file
%% holds where it holds one of the chain's, as sent, and not only its
%% authority. Where the chain's first is self-signed, the host has found
%% it in the file or verify/4 reads the file as the host refuses it, so
%% the ordinary path reads no file. Else the host refuses the chain but
%% here: the file's certificate nearest the authority is the chain's
%% anchor, the host checking the rest and the far end's name; where that
%% is the far end's own, the host checks nothing more, so its name is
%% checked here, as verify/4 checks it.
pinned([First | _] = Chain, File, Reference) ->
    case public_key:pkix_is_self_signed(First) of
        true ->
            unknown_ca;
        false ->
            Held = certificates_of(File),
            case lists:dropwhile(fun(Der) -> not lists:member(Der, Held) end, Chain) of
                [] ->
                    unknown_ca;
                [Own] ->
                    case names(public_key:pkix_decode_cert(Own, otp), Reference) of
                        true -> {trusted_ca, Own};
                        false -> unknown_ca
                    end;
                [Anchor | _] ->
                    {trusted_ca, Anchor}
            end
    end.

%% Whether a certificate names the host connected to, as the host's own
%% check reads a name, through a wildcard among the ways.
names(OtpCert, Reference) ->
    public_key:pkix_verify_hostname(OtpCert, Reference, [{match_fun, wildcards()}]).

%% Report Appendix E.18: the host connected to, as a certificate is
%% checked for naming it and the far end is told it, the name as given,
%% its trailing dots left out, as the host's ssl takes it from a name it
%% connects to, or the address, which a certificate names as one. It is
%% read as ip_address/1 reads it, by the host's reader of addresses.
reference(Host) ->
    Name = unicode:characters_to_list(Host),
    case inet:parse_address(Name) of
        {ok, IpAddress} -> [{ip, IpAddress}];
        {error, _} -> [{dns_id, string:trim(Name, trailing, ".")}]
    end.

%% Report Appendix E.18: the host's name the far end is told; none for an
%% address, since connect/7 connects to the address the name stands for.
server_name(Reference) ->
    [{server_name_indication, Name} || {dns_id, Name} <- Reference].

%% A certificate's wildcard read as the host's match for HTTPS reads one.
wildcards() ->
    public_key:pkix_verify_hostname_match_fun(https).

%% The certificates of the file, as sent, none where it can no longer be
%% read or decoded.
certificates_of(File) ->
    try file:read_file(File, [raw]) of
        {ok, Pem} -> [Der || {'Certificate', Der, not_encrypted} <- public_key:pem_decode(Pem)];
        {error, _} -> []
    catch
        error:_ -> []
    end.

%% Report Appendix E.18: a connect or an accept, tried again after the
%% host's timeout until the deadline has passed, and its answer: the
%% socket's process, which Open starts, owned by the process that asked,
%% Timeout, or why it failed. An accept without a time has no deadline,
%% and the host waits for it without one.
attempt(Transport, Try, Open, Deadline) ->
    Answer = case Try() of
                 {ok, Socket} ->
                     held_open(Open, Transport, Socket);
                 {error, timeout} when Deadline =/= none ->
                     case ern_rt:remaining(Deadline) of
                         0 -> {'Left', 'Timeout'};
                         _ -> again
                     end;
                 {error, Error} ->
                     failed(Transport, Error);
                 invalid ->
                     {'Left', 'Invalid'}
             end,
    case Answer of
        again -> attempt(Transport, Try, Open, Deadline);
        _ -> Answer
    end.

%% Report §7.4, §12.5: a request's failure, its `Io.Error`, which is the
%% full table's (ern_io:limited/0) where the host's TLS could not start a
%% process of its own for the full table of processes (is_limited/1).
failed(ssl, Error) ->
    case is_limited(Error) of
        true -> {'Left', ern_io:limited()};
        false -> {'Left', io_error(ssl, Error)}
    end;
failed(Transport, Error) ->
    {'Left', io_error(Transport, Error)}.

%% Report §7.4, §12.5: whether the host's TLS raised Error where it could
%% not start a process of its own for the full table of processes: a
%% listener's trackers, or a connection's supervisor or one of its two
%% children. The host raises a failed match of the start's answer for it,
%% which guarded/1 gives as the error (docs/otp_bugs.md, 15).
is_limited({badmatch, {error, {'EXIT', {system_limit, _}}}}) ->
    true;
is_limited({badmatch, {error, {shutdown, {failed_to_start_child, _,
                                          {'EXIT', {system_limit, _}}}}}}) ->
    true;
is_limited(_) ->
    false.

%% A listener answers each Accept by a worker of its own, so that a slow
%% accept does not hold up the next request, and watches the worker until
%% it ends. E.0 shape rule 8: an accept given no time has run out as it
%% begins, and takes no connection the host holds. Report Appendix E.18: an
%% AcceptForever is an accept without a time, its worker counted as a
%% timed one's is, and the socket it opens has its own site, the function
%% that opened it.
%%
%% Report Appendix E.18, §8.6: a kill, a fault, the owner's death and the
%% program's end end the listener at once, with its host's socket open,
%% which the host closes as the listener dies, each accept it holds left
%% unanswered and a connection one has taken closed (accept_closed/2,
%% accept_opened/3), so that its caller meets the listener's end as a call
%% of it does, `Left(Closed)`, and at the program's end ends with the
%% program. Report §6.5, §8.4: a fault sent to the listener, which
%% has no wait of Ernest's, ends it as a kill does, with the fault's end
%% (ern_rt:fault_ended/1).
%%
%% Report Appendix E.18, §6.9: an accept whose caller has ended or
%% restarted before it is answered is dropped, by the caller's `DOWN` or by
%% the message its restart sends (ern_rt:until_answered/4), and its worker
%% killed, here and while the listener closes (dropped_accept/2).
listener_loop(#listener{transport = Transport, socket = Socket, monitor_ref = MonitorRef,
                        accepts = Accepts} = Listener) ->
    receive
        {'Accept', Ms, _, Reply} when Ms =< 0 ->
            ern_rt:answer(Reply, {'Left', 'Timeout'}),
            listener_loop(Listener);
        {'Accept', Ms, Owner, Reply} ->
            listener_loop(accepting(Listener, ern_rt:deadline(Ms), <<"Tcp.accept">>, Owner,
                                    Reply));
        {'AcceptForever', Owner, Reply} ->
            listener_loop(accepting(Listener, none, <<"Tcp.acceptForever">>, Owner, Reply));
        {'Port', Reply} ->
            ern_rt:answer(Reply, case port(Transport, Socket) of
                                     {ok, Port} -> {'Right', Port};
                                     {error, Error} -> {'Left', io_error(Transport, Error)}
                                 end),
            listener_loop(Listener);
        %% an accept's worker has ended, its accept answered or dropped
        {{worker, Reply}, _, process, _, _} ->
            listener_loop(Listener#listener{accepts = worker_ended(Reply, Accepts)});
        {{caller, Reply}, _, process, _, _} ->
            listener_loop(Listener#listener{accepts = dropped_accept(Reply, Accepts)});
        {'$ern_left', Reply} ->
            listener_loop(Listener#listener{accepts = dropped_accept(Reply, Accepts)});
        %% report Appendix E.18: its owner has died, and it is killed
        {'DOWN', MonitorRef, process, _, _} ->
            exit({ern, killed});
        {'CloseListener', _} ->
            close_listener(Listener);
        %% the host's socket's own exit, which ends nothing
        {'EXIT', _, normal} ->
            listener_loop(Listener);
        %% report Appendix E.18: killed, or ended with the program
        {'EXIT', _, ExitReason} ->
            exit(ExitReason);
        %% report §6.5, §8.4, Appendix E.18: a fault in an adapted address's
        %% function, or a bad message's
        {'$ern_fault', Thrown} ->
            exit(ern_rt:fault_ended(Thrown))
    end.

%% The listener with an accept's worker started, which answers Reply. The
%% worker is given the listener without its accepts, so that its start
%% copies none of them.
accepting(#listener{accepts = Accepts} = Listener, Deadline, Site, Owner, Reply) ->
    Self = erlang:self(),
    Accepting = Listener#listener{accepts = #{}},
    Work = fun() -> accept(Self, Accepting, Deadline, Site, Owner, Reply) end,
    Listener#listener{accepts = watched_request(Work, Reply, Accepts)}.

%% The accepts once the worker of Reply's has ended, its caller no longer
%% watched, a `DOWN` on its way among it.
worker_ended(Reply, Accepts) ->
    case maps:take(Reply, Accepts) of
        {#accept{caller = dropped}, Rest} -> Rest;
        {#accept{caller = Caller}, Rest} -> erlang:demonitor(Caller, [flush]), Rest
    end.

%% Report Appendix E.18, §6.9: an accept whose caller has ended or
%% restarted before it is answered is dropped as one that times out is,
%% having taken nothing: its worker is killed, a kill in the host's accept
%% taking no connection, and is no source from then on, its count
%% ended at once, so that a listener that ends before the worker's `DOWN`
%% leaves none (ern_rt:source_dropped/1). A connection the worker took as
%% the drop came is closed with it, or, where the worker has opened its
%% socket, the socket is its caller's, as one opened for that caller is
%% (opened/6). The worker stays among the accepts until it has ended, so
%% that a close waits for it. One answered first, or dropped already, is
%% not dropped again.
dropped_accept(Reply, Accepts) ->
    case Accepts of
        #{Reply := #accept{caller = dropped}} ->
            Accepts;
        #{Reply := #accept{worker = Worker, caller = Caller} = Accept} ->
            erlang:demonitor(Caller, [flush]),
            exit(Worker, kill),
            ern_rt:source_dropped(Worker),
            Accepts#{Reply := Accept#accept{caller = dropped}};
        #{} ->
            Accepts
    end.

%% Report Appendix E.18: `closeListener` answers each accept the listener
%% holds `Left(Closed)`, and answers once the listener has ended and its
%% host socket has closed, which the listener does once each accept's worker
%% has ended. The listener closes its host's socket and lives on, so that
%% each worker its host's accept answers `closed` finds it living
%% (accept_closed/2); one that has taken a connection as the close comes
%% answers its socket, which its caller owns, and the close waits for it
%% too. The request's reply is never answered: closeListener's call answers
%% at the listener's end (ern_rt:call_until_ended/2).
close_listener(#listener{transport = Transport, socket = Socket} = Listener) ->
    Transport:close(Socket),
    listener_closed(Listener).

%% Report Appendix E.18: a closed listener ends once its last worker has,
%% and at once where it is killed, a fault ends it, its owner dies or the
%% program ends meanwhile, a worker that finds it ended so answering nothing
%% (accept_closed/2). A request that comes meanwhile stays in its mailbox,
%% and is answered at the end as one that comes as a close ends a listener
%% is, `Left(Closed)`; a second close answers then. An accept whose caller
%% ends or restarts meanwhile is dropped, its worker killed (dropped_accept/2).
listener_closed(#listener{accepts = Accepts}) when map_size(Accepts) =:= 0 ->
    exit({ern, closed});
listener_closed(#listener{monitor_ref = MonitorRef, accepts = Accepts} = Listener) ->
    receive
        {{worker, Reply}, _, process, _, _} ->
            listener_closed(Listener#listener{accepts = worker_ended(Reply, Accepts)});
        {{caller, Reply}, _, process, _, _} ->
            listener_closed(Listener#listener{accepts = dropped_accept(Reply, Accepts)});
        {'$ern_left', Reply} ->
            listener_closed(Listener#listener{accepts = dropped_accept(Reply, Accepts)});
        {'DOWN', MonitorRef, process, _, _} ->
            exit({ern, killed});
        {'EXIT', _, normal} ->
            listener_closed(Listener);
        {'EXIT', _, ExitReason} ->
            exit(ExitReason);
        {'$ern_fault', Thrown} ->
            exit(ern_rt:fault_ended(Thrown))
    end.

port(gen_tcp, Socket) ->
    inet:port(Socket);
port(ssl, Socket) ->
    case ssl:sockname(Socket) of
        {ok, {_, Port}} -> {ok, Port};
        {error, Error} -> {error, Error}
    end.

%% The worker owns what it accepts, and hands it to the socket process,
%% which is the only legal chain: only an owner may pass a socket on. An
%% accept that times out has taken no connection. Report Appendix E.18:
%% over TLS, the accept is the host's ssl's before the handshake, which
%% the socket runs (writer/4), so that a client slow to shake hands holds
%% up no accept; where the host refuses the handover, the worker keeps the
%% host's socket and asks the handshake for its failure itself
%% (handed_over/4). The host's accept starts the connection's processes,
%% and raises where it cannot (failed/2). The socket is opened under Site,
%% the function that opened it (§6.9), by the worker of the listener
%% Listener.
accept(Listener, #listener{tcp = Tcp, transport = gen_tcp, socket = Socket}, Deadline, Site,
       Owner, Reply) ->
    Open = fun(Accepted) -> socket_process(Tcp, gen_tcp, Accepted, open, Owner, Site) end,
    Try = fun() -> accepted(gen_tcp:accept(Socket, host_wait(Deadline))) end,
    answer_accept(Listener, Reply, attempt(gen_tcp, Try, Open, Deadline));
accept(Listener, #listener{tcp = Tcp, transport = ssl, socket = Socket, files = Files},
       Deadline, Site, Owner, Reply) ->
    Open = fun(Accepted) ->
               socket_process(Tcp, ssl, Accepted, {handshaking, Files}, Owner, Site)
           end,
    Try = fun() ->
              accepted(guarded(fun() -> ssl:transport_accept(Socket, host_wait(Deadline)) end))
          end,
    answer_accept(Listener, Reply, attempt(ssl, Try, Open, Deadline)).

answer_accept(Listener, Reply, {'Left', 'Closed'}) ->
    accept_closed(Listener, Reply);
answer_accept(Listener, Reply, {'Right', Socket}) ->
    accept_opened(Listener, Reply, Socket);
answer_accept(_, Reply, Answer) ->
    ern_rt:end_source(Reply, Answer).

%% Report Appendix E.18, §6.6, §6.9: an accept the host answers `closed`
%% has met its listener's host socket closed (accepted/1). It answers
%% `Left(Closed)` where the listener lives, and nothing where the
%% listener's end has begun, so that its caller meets that end as a call
%% does whose callee ended so: an accept and an acceptForever answer
%% `Left(Closed)`, and at the program's end the caller ends with the
%% program. The host answers whether the listener lives once, and
%% for a process whose end has begun answers once that end is done
%% (erlang:is_process_alive/1). The answer is right however the socket
%% closed:
%%
%% - a close: the listener closes the socket and lives until each worker
%%   has ended (listener_closed/1), so it lives;
%% - a trapped end, a kill, its owner's death, the program's end or the TCP
%%   process's, or a fault sent it (ern_rt:fault_ended/1): the listener ends
%%   with the socket open, and the host closes it as the listener dies, the
%%   listener's end begun;
%% - an end no process traps, the host's kill by foreign code, or a fault
%%   in the listener's own code: the same;
%% - foreign code that closes the socket while the listener lives: it
%%   lives, and the accept answers as at a close, rather than wait for an
%%   end that may never come.
%%
%% A kill during a close's wait ends the listener at once: a worker that
%% asks before then answers `Left(Closed)`, one that asks after answers
%% nothing, and each accept has one outcome.
accept_closed(Listener, Reply) ->
    case erlang:is_process_alive(Listener) of
        true -> ern_rt:end_source(Reply, {'Left', 'Closed'});
        false -> ern_rt:source_end()
    end.

%% Report Appendix E.18, §6.9: an accept that has opened its socket answers
%% it where the listener lives, a closing one among them, which lives until
%% each worker has ended (listener_closed/1). Where the listener's end has
%% begun, its caller has met that end as accept_closed/2 has it, and the
%% socket, which its caller owns, would live on with no address that
%% reaches it: the socket is ended as at its owner's death, closing the
%% connection, and the accept answers nothing.
accept_opened(Listener, Reply, Socket) ->
    case erlang:is_process_alive(Listener) of
        true ->
            ern_rt:end_source(Reply, {'Right', Socket});
        false ->
            exit(Socket, {ern, killed}),
            ern_rt:source_end()
    end.

%% The host's next wait towards the deadline, and for a request without a
%% time the host's wait without a limit.
host_wait(none) ->
    infinity;
host_wait(Deadline) ->
    ern_rt:remaining(Deadline).

%% Report Appendix E.18: an accept the listener's close answers is
%% `Closed`. The host answers `closed` to an accept waiting when the socket
%% closes, and `einval` to one that meets it closed or closing; the socket
%% listens from its start until it closes, so `einval` is that close. Any
%% other failure of the host's accept comes as its own error.
accepted({error, einval}) ->
    {error, closed};
accepted(Result) ->
    Result.

%% Report Appendix E.18: a socket is its owner's, the process that opened
%% it until one is given it, and is killed when its owner dies; a monitor of
%% an owner that has already ended fires at once. Its writer is made with
%% it, before its address is given out, and starts from what the handover
%% answers (handed_over/4), and its closer is made at its end
%% (close_socket/3).
socket_process(Tcp, Transport, Socket, State, Owner, Site) ->
    Made = fun() ->
               Self = erlang:self(),
               erlang:spawn_link(fun() ->
                                     receive
                                         {go, Start} -> writer(Transport, Socket, Self, Start)
                                     end
                                 end)
           end,
    Loop = fun(MonitorRef, Writer, Start) ->
               ern_rt:writes_through(Writer),
               Writer ! {go, Start},
               socket_loop(#connection{transport = Transport, socket = Socket, writer = Writer,
                                       owner = Owner, monitor_ref = MonitorRef, state = State})
           end,
    Record = fun(Pid) -> ern_rt:opened(Pid, Site, Owner) end,
    Handover = fun(Pid) -> handed_over(Transport, Socket, Pid, State) end,
    opened(Tcp, Handover, Made, Loop, Record, Owner).

%% Report Appendix E.18: the host's socket handed to the process Pid of a
%% listener or a socket, and what the process starts from, a socket's
%% writer: the State it is given, or, over TLS where accept answered the
%% socket and the host refuses the handover, the handshake's answer,
%% `{shaken, Answer}`, which the worker that accepted the socket asks for,
%% the host's socket its own still. The host's ssl refuses the handover
%% only where its process of the connection could not read or refused a
%% listener's file as it started, and holds the reason, or where that
%% process has ended; in both it answers a handshake at once, whoever
%% asks, with the reason or `closed`. Asked by the writer, the handshake
%% would meet the connection the host ends as the worker ends, and answer
%% `closed`, the reason lost (the log's *A TLS Listener's Refused File Is
%% Said*).
%%
%% Report Appendix E.18, §11: a file the host cannot decode, a key of a kind
%% it does not take among them, ends its process of the connection as the
%% process starts, with a raise. Where that process ends as the handover
%% asks, ssl raises its reason; where it has ended before, the handover is
%% refused and the handshake answers `closed`, which a far end's close
%% before the handover does not make, since the process reads nothing of
%% the connection until the handshake begins. In both the handshake has
%% failed over the file, and fails with what `listenTls` answers for it
%% (undecoded/1), never with the reason, which holds the key.
handed_over(ssl, Socket, Pid, {handshaking, Files} = State) ->
    try ssl:controlling_process(Socket, Pid) of
        {error, closed} ->
            case ssl:handshake(Socket, infinity) of
                {error, closed} -> {shaken, {failed, undecoded(Files)}};
                Answer -> {shaken, handshake(Answer, Files)}
            end;
        _ ->
            State
    catch
        exit:_ -> {shaken, {failed, undecoded(Files)}}
    end;
handed_over(Transport, Socket, Pid, State) ->
    _ = Transport:controlling_process(Socket, Pid),
    State.

%% Report Appendix E.18: the host's answer to the handshake of a socket
%% over TLS that accept answered, `ok` or its failure in words. A bare
%% `{keyfile, Reason}`, the host's reason for a key it could not decode as
%% the connection began, which names no file, is answered as `listenTls`
%% answers for the listener's key's file, `key.pem: not a key`, and any
%% other failure as io_error/2 writes it.
handshake({ok, _}, _) ->
    ok;
handshake({error, {keyfile, _}}, {_, KeyFile}) ->
    {failed, file_other(KeyFile, "not a key")};
handshake({error, Error}, _) ->
    {failed, io_error(ssl, Error)}.

%% Report Appendix E.18: a socket's writes, one after another in the order
%% they came, in a process of their own, so that a write the far end holds
%% back holds up no read and no read's time limit. A write is counted as a
%% source by the socket, which the writer tells when it has answered, and
%% whether the connection had gone. Report Appendix E.18: the answer says
%% whether the socket took the bytes, and why not.
%%
%% Report Appendix E.18: a socket over TLS that accept answered shakes
%% hands here first, so that the writes given meanwhile wait for the
%% handshake and the socket's process answers reads, a close and the rest
%% while it runs; the writer tells the socket's process how it ended. A
%% handshake the accept's worker asked for comes with its answer
%% (handed_over/4).
writer(ssl, Socket, SocketProcess, {handshaking, Files}) ->
    shaken(handshake(ssl:handshake(Socket, infinity), Files), Socket, SocketProcess);
writer(ssl, Socket, SocketProcess, {shaken, Answer}) ->
    shaken(Answer, Socket, SocketProcess);
writer(Transport, Socket, SocketProcess, open) ->
    writing(Transport, Socket, SocketProcess).

shaken(ok, Socket, SocketProcess) ->
    SocketProcess ! {handshaken, ok},
    writing(ssl, Socket, SocketProcess);
shaken({failed, Failure}, _, SocketProcess) ->
    SocketProcess ! {handshaken, Failure},
    handshake_failed(Failure, SocketProcess).

writing(Transport, Socket, SocketProcess) ->
    receive
        {write, Bytes, Reply} ->
            sending(Transport, Socket, SocketProcess, Bytes, Reply)
    end.

%% Report Appendix E.18: "Once the host's send has answered every write the
%% socket holds, the socket holds none of their bytes." The writer still
%% references the binaries it has sent until it is next collected, which a
%% writer that waits is not; so once its mailbox holds no write, it is
%% collected before it waits.
sending(Transport, Socket, SocketProcess, Bytes, Reply) ->
    Sent = Transport:send(Socket, Bytes),
    ern_rt:answer(Reply, case Sent of
                             ok -> {'Right', 'Unit'};
                             {error, Error} -> {'Left', io_error(Transport, Error)}
                         end),
    SocketProcess ! {written, Sent},
    receive
        {write, Next, NextReply} ->
            sending(Transport, Socket, SocketProcess, Next, NextReply)
    after 0 ->
        erlang:garbage_collect(),
        writing(Transport, Socket, SocketProcess)
    end.

%% Report Appendix E.18: a write given before the socket's process knew that
%% the handshake had failed answers the handshake's failure.
handshake_failed(Failure, SocketProcess) ->
    receive
        {write, _, Reply} ->
            ern_rt:answer(Reply, {'Left', Failure}),
            SocketProcess ! {written, {error, Failure}},
            handshake_failed(Failure, SocketProcess)
    end.

socket_loop(#connection{transport = Transport, socket = Socket, writer = Writer,
                        monitor_ref = MonitorRef, state = State} = Connection) ->
    receive
        %% E.0 shape rule 8: a read given no time has run out as it begins,
        %% whatever has arrived, and takes nothing, a line read whatever its
        %% limit
        {'Read', Ms, Reply} when Ms =< 0 ->
            ern_rt:answer(Reply, {'Left', 'Timeout'}),
            socket_loop(Connection);
        {'ReadLine', _, Ms, Reply} when Ms =< 0 ->
            ern_rt:answer(Reply, {'Left', 'Timeout'}),
            socket_loop(Connection);
        {'Read', Ms, Reply} ->
            socket_loop(read(piece, ern_rt:deadline(Ms), Reply, Connection));
        %% report Appendix E.18: a line read of at most Limit bytes, which
        %% tcp.ern sends with a Limit of 1 or more
        {'ReadLine', Limit, Ms, Reply} ->
            socket_loop(read({line, Limit}, ern_rt:deadline(Ms), Reply, Connection));
        %% report Appendix E.18: a read and a line read without a time,
        %% which wait with no deadline
        {'ReadForever', Reply} ->
            socket_loop(read(piece, none, Reply, Connection));
        {'ReadLineForever', Limit, Reply} ->
            socket_loop(read({line, Limit}, none, Reply, Connection));
        %% E.0 shape rule 8: a write given no time has run out as it
        %% begins, and gives the host nothing
        {'Write', _, Ms, Reply} when Ms =< 0 ->
            ern_rt:answer(Reply, {'Left', 'Timeout'}),
            socket_loop(Connection);
        %% report Appendix E.18: a write after the connection has closed
        {'Write', _, _, Reply} when State =:= closed ->
            socket_loop(answered_closed(Reply, Connection));
        {'Write', Bytes, Ms, Reply} ->
            socket_loop(send(Writer, Bytes, Ms, Reply, Connection));
        {deadline, {write, Reply}} ->
            socket_loop(write_timed_out(Reply, Connection));
        {written, Sent} ->
            ern_rt:source_end(),
            Written = written(Connection),
            case Sent of
                {error, _} -> socket_loop(closed('Closed', Written));
                ok -> socket_loop(Written)
            end;
        {handshaken, ok} ->
            socket_loop(handshaken(Connection));
        %% report Appendix E.18: a handshake that fails closes the
        %% connection, and the reads and writes waiting answer its failure,
        %% or where none waits the first given after
        {handshaken, Failure} ->
            socket_loop(failed_handshake(Failure, Connection));
        {'Give', Owner} ->
            socket_loop(given_to(Owner, Connection));
        %% report §6.9: the restart of the process that opened it, in the
        %% run that ends, which kills it where no give took it from the run
        %% (ern_rt:run_kept/2)
        {'$ern_run_ended', Restarting, RestartRef} ->
            case ern_rt:run_kept(Restarting, RestartRef) of
                true -> socket_loop(Connection);
                false -> die_with(Connection, {ern, killed})
            end;
        %% report Appendix E.18: its owner has died, and it is killed
        {'DOWN', MonitorRef, process, _, _} ->
            die_with(Connection, {ern, killed});
        %% report Appendix E.18, §6.9: a read whose caller has ended or
        %% restarted before it was answered, by the caller's `DOWN` or by
        %% the message its restart sends (ern_rt:until_answered/4); the read
        %% after it may be answered then
        {'DOWN', ReadRef, process, _, _} ->
            socket_loop(served(dropped(ReadRef, Connection)));
        {'$ern_left', Reply} ->
            socket_loop(served(left_read(Reply, Connection)));
        %% report Appendix E.18: `close` answers once the socket's bytes
        %% and, over TLS, the record that ends the connection are with the
        %% kernel, or the bytes are dropped: as the socket ends where it
        %% closed the host's socket itself, and else once the closer it made
        %% has ended (ern_rt:call_until_ended/2). Over TLS where the
        %% handshake has not ended, nothing was sent and no record can be,
        %% and it answers as the socket ends.
        {'Close', Closing} ->
            #connection{writes = Writes} = ended_reads('Closed', Connection),
            ern_rt:stop(Writer),
            %% report Appendix E.18: each write it holds answers `Left(Closed)`,
            %% and one the writer answered first keeps its answer
            lists:foreach(fun(#write{reply = Reply}) ->
                              ern_rt:answer(Reply, {'Left', 'Closed'})
                          end, Writes),
            case close_socket(Transport, Socket, ending(Transport, State)) of
                none -> ok;
                Closer -> ern_rt:finished_by(Closing, Closer)
            end,
            %% report Appendix E.18, §12.2: a call after the close answers
            %% as one on an ended socket does
            exit({ern, closed});
        %% the writer's exit, or the host's socket's when the far end has
        %% closed it, which end nothing
        {'EXIT', _, normal} ->
            socket_loop(Connection);
        %% report Appendix E.18: killed, or ended with the program
        {'EXIT', _, ExitReason} ->
            die_with(Connection, ExitReason);
        %% report §6.5, §8.4, Appendix E.18: a fault in an adapted address's
        %% function, or a bad message's, which ends the socket as a kill does
        {'$ern_fault', Thrown} ->
            die_with(Connection, ern_rt:fault_ended(Thrown));
        {'Remote', Reply} ->
            Inet = inet_module(Transport),
            ern_rt:answer(Reply, endpoint(State, fun() -> Inet:peername(Socket) end)),
            socket_loop(Connection);
        {'Local', Reply} ->
            Inet = inet_module(Transport),
            ern_rt:answer(Reply, endpoint(State, fun() -> Inet:sockname(Socket) end)),
            socket_loop(Connection);
        {deadline, {read, Ref}} ->
            socket_loop(read_timed_out(Ref, Connection));
        {tcp, Socket, Bytes} ->
            socket_loop(arrived(Bytes, Connection));
        {ssl, Socket, Bytes} ->
            socket_loop(arrived(Bytes, Connection));
        {tcp_closed, Socket} ->
            socket_loop(closed('Closed', Connection));
        {ssl_closed, Socket} ->
            socket_loop(closed('Closed', Connection));
        {tcp_error, Socket, _} ->
            socket_loop(closed('Closed', Connection));
        {ssl_error, Socket, _} ->
            socket_loop(closed('Closed', Connection))
    end.

%% Report Appendix E.18, §6.9: the socket's owner from now on, watched in
%% place of the one before, which its row in the runtime's table names and
%% marks given (Appendix E.21, ern_rt:given_owner/1); a give to its own
%% owner changes nothing.
given_to(Owner, #connection{owner = Owner} = Connection) ->
    Connection;
given_to(Owner, #connection{monitor_ref = MonitorRef} = Connection) ->
    erlang:demonitor(MonitorRef, [flush]),
    MonitorRef1 = erlang:monitor(process, Owner),
    ern_rt:given_owner(Owner),
    Connection#connection{owner = Owner, monitor_ref = MonitorRef1}.

%% Report Appendix E.18: the socket's end with ExitReason, where it is
%% killed, its owner dies, the program ends or a fault ends it (§6.5). Here
%% and at a close, the writer is ended before the host's socket closes, so
%% that it gives the host no more bytes; a write the host was holding back,
%% the connection being behind, has given none.
-spec die_with(#connection{}, term()) -> no_return().
die_with(#connection{transport = Transport, socket = Socket, writer = Writer, state = State},
         ExitReason) ->
    ern_rt:stop(Writer),
    close_socket(Transport, Socket, ending(Transport, State)),
    exit(ExitReason).

%% The module of a host socket's options, statistics and ends: inet for
%% gen_tcp's, and ssl for its own, whose functions of these mirror inet's.
inet_module(gen_tcp) -> inet;
inet_module(ssl) -> ssl.

%% Report Appendix E.18: how the socket ends the host's socket. Over TCP,
%% `close`, its closer makes the host's close once the host holds none of
%% the socket's bytes. Over TLS once the handshake has ended, `record`, the
%% closer has the host write the record that ends the connection first, by
%% its shutdown of both ways, after which the host's close waits for
%% nothing the far end does. Over TLS where the handshake has not ended,
%% `shaking`, the host ends the connection itself (close_socket/3). Read
%% once the writer, which shakes hands, has ended, its word that the
%% handshake ended then in the mailbox already.
ending(gen_tcp, _) ->
    close;
ending(ssl, {handshaking, _}) ->
    receive
        {handshaken, _} -> record
    after 0 ->
        shaking
    end;
ending(ssl, _) ->
    record.

%% Report Appendix E.18: the host's socket closed, the bytes the far end has
%% not taken sent while it takes them. The host's own close leaves its
%% socket open, with its descriptor, for as long as the far end takes
%% nothing, and once the socket's owner has ended no process can stop that;
%% so a socket with bytes waiting is handed to a closer. A socket over TLS
%% is too, since the record that ends the connection waits in the host's
%% queue as the socket's bytes do. Where the host can no longer read the
%% socket's statistics, or give it to the closer, its connection has gone,
%% and it is closed here; the closer then ends with the socket's process
%% (closer/1).
%%
%% Under the runtime's transport ssl's close waits for no answer of the far
%% end's (ern_tls_transport); the wait left is the host's sender's,
%% to write the record behind bytes the far end has not taken, which a
%% close meets only at the closer's bound or a full table, up to 5 seconds
%% of its own whatever time it is given (docs/otp_bugs.md, 10).
%%
%% Report Appendix E.18: a far end that takes the bytes reads the
%% connection's close straight after the last of them, over TLS with the
%% record that ends the connection: the closer waits on the host as it
%% gives the kernel bytes, and the host's socket closes as the host holds
%% none (lingering/4). The host's socket is not shut down first: the host
%% postpones a shutdown until it holds none, and drops what it holds where
%% a send comes meanwhile, as the closer's waits do.
%%
%% The closer is made now, once the writer has ended (ern_rt:stop/1), so
%% that it takes the writer's room in the host's table of processes.
%% Report Appendix E.18, §12.5: where the table has no room for it, the
%% socket closes with a linger of no time, what the far end has not taken
%% dropped and the connection reset (reset/2).
%%
%% It answers the closer given the host's socket, whose end a close waits
%% for, or `none` where the host's socket closed here. Ending is what the
%% closer does once the host holds none of the socket's bytes (ending/2).
%%
%% Report Appendix E.18: over TLS where the handshake has not ended the
%% socket asks the host nothing, since the host's process of the
%% connection may then answer only once it has ended the connection with
%% an alert and waited for the far end, 5 seconds over TLS 1.3. Nothing was
%% sent that a closer could send on, and as the socket's process, its
%% owner, ends, the host's process ends the connection itself, with the
%% alerts that cancel the handshake and close the connection and no wait.
close_socket(ssl, _, shaking) ->
    none;
close_socket(Transport, Socket, Ending) ->
    case held(Transport, Socket) of
        {held, Held, Given} when Held > 0; Transport =:= ssl ->
            Ended = erlang:monotonic_time(millisecond),
            Inet = inet_module(Transport),
            _ = Inet:setopts(Socket, [{active, false}]),
            Self = erlang:self(),
            try erlang:spawn(fun() -> closer(Self) end) of
                Closer ->
                    case Transport:controlling_process(Socket, Closer) of
                        ok ->
                            Closing = #closing{transport = Transport, socket = Socket,
                                               ending = Ending, ended = Ended},
                            Closer ! {close, Closing, Given},
                            Closer;
                        {error, _} ->
                            closed_here(Transport, Socket)
                    end
            catch
                error:system_limit ->
                    reset(Transport, Socket),
                    none
            end;
        _ ->
            closed_here(Transport, Socket)
    end.

%% The host's socket closed by the socket's process, which no closer
%% finishes.
closed_here(Transport, Socket) ->
    host_closed(Transport, Socket),
    none.

%% Report Appendix E.18: the host's socket closed, what has arrived and no
%% read has taken dropped just before, so that it resets nothing: over TCP
%% here, and over TLS by the transport the host's ssl writes the record
%% that ends the connection through, as the host takes the record, or
%% closes through (ern_tls_transport). Over TCP a close with a linger of no
%% time drops nothing first, since it resets the connection; over TLS the
%% transport drops before that close too.
host_closed(gen_tcp, Socket) ->
    emptied(Socket),
    gen_tcp:close(Socket);
host_closed(ssl, Socket) ->
    ssl:close(Socket).

%% Report Appendix E.18: what the host holds is dropped and the connection
%% reset, by the host's close with a linger of no time. Over TLS where the
%% record that ends the connection is still to be written, ssl's close
%% first waits for its sender to write it, up to 5 seconds of its own
%% (docs/otp_bugs.md, 10); where the record is written, ssl's close leaves
%% the host's socket to close as ssl's process of the connection ends, and
%% the linger of no time holds then too.
reset(Transport, Socket) ->
    Inet = inet_module(Transport),
    _ = Inet:setopts(Socket, [{linger, {true, 0}}]),
    _ = Transport:close(Socket),
    ok.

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

%% What the host holds of the socket's bytes, its `send_pend`, and the
%% bytes it has given the kernel: those it has taken, its `send_oct`, which
%% it counts as it takes them, less those it holds.
held(Transport, Socket) ->
    Inet = inet_module(Transport),
    case Inet:getstat(Socket, [send_pend, send_oct]) of
        {ok, Stats} ->
            {send_pend, Held} = lists:keyfind(send_pend, 1, Stats),
            {send_oct, Taken} = lists:keyfind(send_oct, 1, Stats),
            {held, Held, Taken - Held};
        {error, _} = Error ->
            Error
    end.

%% Report Appendix E.18: a socket's closer, waiting for the host's socket,
%% which the socket's process gives it with the bytes the host had given
%% the kernel then (close_socket/3), or for that process's end, after which
%% it holds nothing to close. It ends its waiter, where it made one, as it
%% ends, so that the closer's end, which a close waits for, leaves nothing.
closer(SocketProcess) ->
    MonitorRef = erlang:monitor(process, SocketProcess),
    receive
        {close, #closing{transport = Transport, ended = Ended} = Closing, Given} ->
            erlang:demonitor(MonitorRef, [flush]),
            case lingering(Closing, Given, Ended, first_asking(Transport)) of
                #closing{waiter = none} -> ok;
                #closing{waiter = Waiter} -> ern_rt:stop(Waiter)
            end;
        {'DOWN', MonitorRef, process, _, _} ->
            ok
    end.

%% Over TLS the closer first asks its waiter under the host's largest
%% watermarks, since ssl's sender, which the waiter's send waits behind,
%% may still hold a write it took before the writer ended: under them the
%% host takes it once it next gives the kernel bytes, and every send after
%% it at once, and the closer reads what it holds once the sender has
%% passed the host all of it (waiter_asked/5).
first_asking(gen_tcp) -> under;
first_asking(ssl) -> largest.

%% Report Appendix E.18: the closer reads what the host holds and the bytes
%% it has given the kernel, Given at the last reading: more is a step, and
%% the idle bound counts from the reading that shows one, Moved. None held
%% ends the stage (drained/3). Else the closer asks its waiter where the
%% reading shows a step, or where Asking, at the start of a stage, says to
%% (waiter_asked/5), and waits for the answer until the bound
%% (waited/4). An answer that shows no step asks nothing more, and the
%% closer then waits for the bound alone: where ssl answers the waiter's
%% send at once, as it would were its sender to stop passing the host a
%% send of nothing (waiter/3), the closer waits rather than runs without
%% end, and over TLS a close whose host holds bytes resets at the bound,
%% though the far end takes every byte.
lingering(#closing{transport = Transport, socket = Socket} = Closing, Given, Moved, Asking) ->
    case held(Transport, Socket) of
        {held, Held, Given1} ->
            Stepped = Given1 > Given,
            Moved1 = case Stepped of
                         true -> erlang:monotonic_time(millisecond);
                         false -> Moved
                     end,
            case {Held, Stepped orelse Asking =/= on_step} of
                {0, _} -> drained(Closing, Given1, Moved1);
                {_, true} -> waiter_asked(Closing, Held, Given1, Moved1, Asking);
                {_, false} -> waited(Closing, Given1, Moved1, on_step)
            end;
        {error, _} ->
            %% the far end has reset the connection, and the host's socket
            %% has closed with it, or, after the host's shutdown over TLS,
            %% the shutdown has failed and ended the connection
            Closing
    end.

%% The closer's waiter asked to send nothing, under watermarks Asking sets:
%% the host's largest at the start over TLS (first_asking/1), and else
%% just under the Held bytes the host holds, under which the host answers
%% the send once it holds fewer, as it next gives the kernel bytes. The
%% reading after the answer asks again only where it shows a step, but
%% after the first ask over TLS, whose answer says only that ssl's sender
%% has passed the host every write. The waiter is made at the first ask.
%% Report Appendix E.18, §12.5: where the table has no room for it, the
%% connection is reset (reset/2).
waiter_asked(#closing{transport = Transport, socket = Socket} = Closing, Held, Given, Moved,
             Asking) ->
    case with_waiter(Closing) of
        #closing{waiter = Waiter} = Closing1 ->
            Inet = inet_module(Transport),
            _ = Inet:setopts(Socket, marks(Asking, Held)),
            Waiter ! send,
            Next = case Asking of
                       largest -> under;
                       _ -> on_step
                   end,
            waited(Closing1, Given, Moved, Next);
        limited ->
            reset(Transport, Socket),
            Closing
    end.

%% The host's watermarks for an ask: its largest, or the low one just under
%% what it holds and the high one at it, so that a send of nothing finds
%% the host busy and is answered as the host comes to hold fewer.
marks(largest, _) ->
    marks(largest);
marks(_, Held) ->
    [{low_watermark, Held - 1}, {high_watermark, Held}].

marks(largest) ->
    [{low_watermark, ?UNHELD}, {high_watermark, ?UNHELD}].

%% The closer with its waiter, which it makes at its first ask, linked so
%% that a closer that fails takes it along; or `limited`, where the host's
%% table of processes has no room for it.
with_waiter(#closing{transport = Transport, socket = Socket, waiter = none} = Closing) ->
    Closer = erlang:self(),
    try erlang:spawn_link(fun() -> waiter(Transport, Socket, Closer) end) of
        Waiter -> Closing#closing{waiter = Waiter}
    catch
        error:system_limit -> limited
    end;
with_waiter(Closing) ->
    Closing.

%% Report Appendix E.18: the closer waits for its waiter's answer until 5
%% seconds after the reading that last showed a step, or the socket's end,
%% Moved, or 3 minutes after the end, whichever comes first. At that bound
%% what the host holds is dropped and the connection reset (reset/2).
waited(#closing{transport = Transport, socket = Socket, waiter = Waiter, ended = Ended} = Closing,
       Given, Moved, Asking) ->
    Deadline = min(Moved + ?LINGER_IDLE, Ended + ?LINGER_LIMIT),
    receive
        {sent, Waiter, _} ->
            lingering(Closing, Given, Moved, Asking)
    after max(0, Deadline - erlang:monotonic_time(millisecond)) ->
        reset(Transport, Socket),
        Closing
    end.

%% Report Appendix E.18: the host holds none of the socket's bytes. Over
%% TLS where the record that ends the connection is still to be written,
%% the closer has the host write it, by its shutdown of both ways, under
%% its largest watermarks, so that nothing holds back ssl's sender, whose
%% answer the shutdown waits for up to 5 seconds (docs/otp_bugs.md, 10).
%% The transport drops what has arrived as the host takes the record and
%% shuts nothing (ern_tls_transport), and the closer waits on the record
%% as on the bytes, a stage of its own. Else the host's socket closes,
%% what has arrived unread dropped first over TCP (host_closed/2), and the
%% far end reads the close straight after the last byte, over TLS after the
%% record; over TLS ssl's close leaves the host's socket to close as ssl's
%% process of the connection ends.
drained(#closing{ending = record, socket = Socket} = Closing, Given, Moved) ->
    _ = ssl:setopts(Socket, marks(largest)),
    _ = ssl:shutdown(Socket, read_write),
    lingering(Closing#closing{ending = close}, Given, Moved, under);
drained(#closing{transport = Transport, socket = Socket} = Closing, _, _) ->
    host_closed(Transport, Socket),
    Closing.

%% Report Appendix E.18: a closer's waiter, which sends the host nothing at
%% each ask of its closer's and tells the closer how the host answered.
%% Over TLS ssl's sender passes the host the send of nothing after every
%% write it took before, which ssl does not document; were it to stop, ssl
%% would answer the send at once, as it does over its own transport, and a
%% close whose host holds bytes would end at the closer's bound with a
%% reset (lingering/4); tls_closed_socket_sends_what_it_took_test_ then
%% fails.
waiter(Transport, Socket, Closer) ->
    receive
        send ->
            Closer ! {sent, erlang:self(), Transport:send(Socket, <<>>)},
            waiter(Transport, Socket, Closer)
    end.

%% Report Appendix E.18: a write is answered when the host's send answers,
%% by the writer, which gen_tcp holds while it holds bytes past its high
%% watermark, or `Left(Timeout)` when the milliseconds pass first, which does
%% not undo the write: the writer's later answer is dropped as a second
%% answer is (E.0 shape rule 8). A write given while the handshake runs
%% waits for it so.
send(Writer, Bytes, Ms, Reply, #connection{writes = Writes} = Connection) ->
    ern_rt:source_begin(),
    Writer ! {write, Bytes, Reply},
    Deadline = ern_rt:deadline(Ms),
    Write = #write{reply = Reply, deadline = Deadline, timer = arm({write, Reply}, Deadline)},
    Connection#connection{writes = Writes ++ [Write]}.

%% A write's time has passed: answered `Left(Timeout)`, its place kept for
%% the writer's word, or armed again where the deadline is past the host's
%% longest timer; one the writer answered as its timer fired is gone.
write_timed_out(Reply, #connection{writes = Writes} = Connection) ->
    case lists:keyfind(Reply, #write.reply, Writes) of
        #write{deadline = Deadline} = Write ->
            Timer = case ern_rt:remaining(Deadline) of
                        0 ->
                            ern_rt:answer(Reply, {'Left', 'Timeout'}),
                            expired;
                        _ ->
                            arm({write, Reply}, Deadline)
                    end,
            Later = lists:keystore(Reply, #write.reply, Writes, Write#write{timer = Timer}),
            Connection#connection{writes = Later};
        false ->
            Connection
    end.

%% Report Appendix E.18: the writer has answered its oldest write, which
%% lets go of its timer.
written(#connection{writes = [#write{timer = Timer} | Rest]} = Connection) ->
    Timer =:= expired orelse ern_rt:let_go(Timer),
    Connection#connection{writes = Rest}.

%% Report Appendix E.18: a read of Kind is answered from the bytes no read
%% has taken where they answer it (taken_count/4), or once the connection
%% has closed and they are read `Left(Closed)` or a failed handshake's
%% failure (answered_closed/2), or else waits until its
%% deadline, or without one, the host's socket asked for bytes where it is
%% the oldest to wait on an open connection. A read behind one that waits
%% waits too, so that the reads are answered in the order they came. One
%% that waits for a handshake waits within its own milliseconds, or
%% without a limit, and a `Left(Timeout)` leaves the handshake under way.
read(Kind, Deadline, Reply, #connection{waiting = [], buffer = Buffer, searched = Searched,
                                        state = State} = Connection) ->
    case taken_count(Kind, Buffer, Searched, State) of
        {none, _} when State =:= closed ->
            answered_closed(Reply, Connection);
        {none, Searched1} ->
            asked(waiting(Kind, Deadline, Reply, Connection#connection{searched = Searched1}));
        {Count, Searched1} ->
            {Taken, Connection1} = taken(Count, Searched1, Connection),
            ern_rt:answer(Reply, {'Right', Taken}),
            Connection1
    end;
read(Kind, Deadline, Reply, Connection) ->
    waiting(Kind, Deadline, Reply, Connection).

%% The connection with a read of Kind waiting last, counted as a source,
%% its caller watched.
waiting(Kind, Deadline, Reply, #connection{waiting = Waiting} = Connection) ->
    ern_rt:source_begin(),
    MonitorRef = erlang:monitor(process, ern_rt:reply_process(Reply)),
    Read = #read{kind = Kind, reply = Reply, monitor_ref = MonitorRef, deadline = Deadline,
                 timer = arm({read, MonitorRef}, Deadline)},
    Connection#connection{waiting = Waiting ++ [Read]}.

%% Report Appendix E.18: how many of the first bytes of Buffer a read of
%% Kind takes, or `none` where it waits for more, and how many of Buffer's
%% first bytes are searched and hold no line feed once it has looked,
%% Searched of them before, so that no byte is searched twice. A piece read
%% takes every byte. A line read takes the bytes through the first line
%% feed among its first Limit, Limit bytes where none is among them, and
%% once the connection has closed, the bytes it holds where they are fewer
%% and hold none.
taken_count(piece, <<>>, Searched, _) ->
    {none, Searched};
taken_count(piece, Buffer, Searched, _) ->
    {byte_size(Buffer), Searched};
taken_count({line, Limit}, Buffer, Searched, State) ->
    Size = byte_size(Buffer),
    Scope = min(Size, Limit),
    case Searched < Scope andalso
             binary:match(Buffer, <<$\n>>, [{scope, {Searched, Scope - Searched}}]) of
        {Index, _} -> {Index + 1, Index};
        _ when Size >= Limit -> {Limit, max(Searched, Limit)};
        _ when State =:= closed, Size > 0 -> {Size, Size};
        _ -> {none, Size}
    end.

%% The first Count bytes of the buffer, and the connection holding the rest,
%% of whose first bytes Searched less Count are searched and hold no line
%% feed. A read that takes every byte leaves the buffer empty, holding no
%% reference to the bytes it answered.
taken(Count, _, #connection{buffer = Buffer} = Connection) when Count =:= byte_size(Buffer) ->
    {unshared(Buffer), Connection#connection{buffer = <<>>, searched = 0}};
taken(Count, Searched, #connection{buffer = Buffer} = Connection) ->
    <<Taken:Count/binary, Rest/binary>> = Buffer,
    {unshared(Taken), Connection#connection{buffer = Rest, searched = max(0, Searched - Count)}}.

%% Bytes answered, copied where they keep referenced more than twice their
%% size, a line of the host's piece, so that a program that keeps a line
%% keeps no more than twice its bytes, where a line of the host's line mode
%% keeps its own.
unshared(Bytes) ->
    case binary:referenced_byte_size(Bytes) > 2 * byte_size(Bytes) of
        true -> binary:copy(Bytes);
        false -> Bytes
    end.

%% Report Appendix E.18: the handshake is done, and a read that waits for
%% bytes asks the host's socket for them; a connection that closed while it
%% ran stays closed.
handshaken(#connection{state = {handshaking, _}} = Connection) ->
    asked(Connection#connection{state = open});
handshaken(Connection) ->
    Connection.

%% The host's socket asked for bytes once, where a read waits on an open
%% connection.
asked(#connection{transport = Transport, socket = Socket, waiting = [_ | _],
                  state = open} = Connection) ->
    _ = (inet_module(Transport)):setopts(Socket, [{active, once}]),
    Connection;
asked(Connection) ->
    Connection.

%% A read's time has passed: answered `Left(Timeout)`, having taken
%% nothing, the read after it served (served/1), or armed again where the
%% deadline is past the host's longest timer; one answered as it came is
%% gone.
read_timed_out(MonitorRef, #connection{waiting = Waiting} = Connection) ->
    case lists:keytake(MonitorRef, #read.monitor_ref, Waiting) of
        {value, #read{deadline = Deadline} = Read, Rest} ->
            case ern_rt:remaining(Deadline) of
                0 ->
                    answered_read(Read, {'Left', 'Timeout'}),
                    served(Connection#connection{waiting = Rest});
                _ ->
                    Again = Read#read{timer = arm({read, MonitorRef}, Deadline)},
                    Later = lists:keystore(MonitorRef, #read.monitor_ref, Waiting, Again),
                    Connection#connection{waiting = Later}
            end;
        false ->
            Connection
    end.

%% Bytes that came join the bytes no read has taken, the reads waiting are
%% served from them (served/1), and the host's socket is asked again while
%% one still waits; where none waits, its read timed out or was dropped as
%% they came, and they wait for the next. Bytes that come to none held are
%% held as the host gave them, since a join to nothing copies them, so a
%% read answers the host's piece itself.
arrived(Bytes, #connection{buffer = <<>>} = Connection) ->
    asked(served(Connection#connection{buffer = Bytes}));
arrived(Bytes, #connection{buffer = Buffer} = Connection) ->
    asked(served(Connection#connection{buffer = <<Buffer/binary, Bytes/binary>>})).

%% Report Appendix E.18: the reads waiting answered from the bytes no read
%% has taken, oldest first, while the oldest can be answered (taken_count/4).
%%
%% Report Appendix E.18: the bytes go to a read whose caller lives as it is
%% answered. A caller's `DOWN` comes after its end, ordered with nothing
%% the host's socket sends, so the host is asked first, of a caller of this
%% node, since the socket's address is bound to it (report §3.11); a read
%% whose caller has ended is dropped as its `DOWN` would drop it, and the
%% bytes go to the next. Bytes that come before a restart's message are
%% answered to the read its caller left, and are dropped with the answer.
served(#connection{waiting = [#read{kind = Kind, reply = Reply, monitor_ref = MonitorRef} = Read
                              | Rest],
                   buffer = Buffer, searched = Searched, state = State} = Connection) ->
    case taken_count(Kind, Buffer, Searched, State) of
        {none, Searched1} ->
            Connection#connection{searched = Searched1};
        {Count, Searched1} ->
            case erlang:is_process_alive(ern_rt:reply_process(Reply)) of
                true ->
                    {Taken, Connection1} =
                        taken(Count, Searched1, Connection#connection{waiting = Rest}),
                    answered_read(Read, {'Right', Taken}),
                    served(Connection1);
                false ->
                    served(dropped(MonitorRef, Connection#connection{searched = Searched1}))
            end
    end;
served(Connection) ->
    Connection.

%% A read answered: its timer let go, its caller no longer watched, and its
%% count as a source ended once it has its answer.
answered_read(#read{reply = Reply, monitor_ref = MonitorRef, timer = Timer}, Answer) ->
    ern_rt:let_go(Timer),
    erlang:demonitor(MonitorRef, [flush]),
    ern_rt:end_source(Reply, Answer).

%% Report Appendix E.18, §6.9: a read whose caller has ended or restarted
%% before it was answered is dropped as one that times out is: it has taken
%% nothing, and the bytes the socket holds and those that arrive later wait
%% for the next read. Its caller is no longer watched, a `DOWN` on its way
%% among it.
dropped(MonitorRef, #connection{waiting = Waiting} = Connection) ->
    {value, #read{timer = Timer}, Rest} = lists:keytake(MonitorRef, #read.monitor_ref, Waiting),
    ern_rt:let_go(Timer),
    erlang:demonitor(MonitorRef, [flush]),
    ern_rt:source_end(),
    Connection#connection{waiting = Rest}.

%% Report Appendix E.18, §6.9: the read of Reply, whose caller has
%% restarted, dropped where it still waits; one answered or timed out
%% first is gone, and nothing is dropped.
left_read(Reply, #connection{waiting = Waiting} = Connection) ->
    case lists:keyfind(Reply, #read.reply, Waiting) of
        #read{monitor_ref = MonitorRef} -> dropped(MonitorRef, Connection);
        false -> Connection
    end.

%% A request's timer, a read's by its caller's monitor and a write's by its
%% reply, armed again until its deadline has passed (report §6.3); a read
%% without a time has none.
arm(_, none) ->
    none;
arm(Kind, Deadline) ->
    erlang:send_after(ern_rt:remaining(Deadline), erlang:self(), {deadline, Kind}).

%% Report Appendix E.18: once the connection has closed, from either end or
%% by a failure, the reads waiting are served from the bytes the socket
%% holds, a line read answered those with no line feed as its line
%% (served/1); each read left answers `Left(Closed)`, or a failed
%% handshake's `Left`, and each read after is answered from the bytes and
%% then as answered_closed/2 says, the socket living on until Close. Report
%% Appendix E.28: the socket is spent once its connection has closed, marked
%% so the first time alone, since a write's failure can close it again.
closed(Error, #connection{owner = Owner, state = State} = Connection) ->
    Ended = ended_reads(Error, served(Connection#connection{state = closed})),
    State =:= closed orelse ern_rt:spent(Owner),
    Ended.

%% Report Appendix E.18: a handshake that fails closes the connection, the
%% reads waiting answering its failure (closed/2) and each write the
%% writer holds answered it by the writer (handshake_failed/2). Where none
%% waits, a write that has answered `Left(Timeout)` waiting no longer, the
%% failure is kept for the first read or write given after, so that it is
%% answered whichever reaches the socket's process first, the request or
%% the writer's word of the failure.
failed_handshake(Failure, #connection{waiting = Waiting, writes = Writes} = Connection) ->
    Closed = closed(Failure, Connection),
    IsWaited = Waiting =/= [] orelse
        lists:any(fun(#write{timer = Timer}) -> Timer =/= expired end, Writes),
    case IsWaited of
        true -> Closed;
        false -> Closed#connection{failure = Failure}
    end.

%% Report Appendix E.18: a read given once the connection has closed and
%% the bytes the socket held are read, or a write given once it has closed,
%% answered the failure of a failed handshake that no read or write has
%% answered, which it answers once, and else `Left(Closed)`.
answered_closed(Reply, #connection{failure = none} = Connection) ->
    ern_rt:answer(Reply, {'Left', 'Closed'}),
    Connection;
answered_closed(Reply, #connection{failure = Failure} = Connection) ->
    ern_rt:answer(Reply, {'Left', Failure}),
    Connection#connection{failure = none}.

%% Each read waiting answered `Left(Error)`, and the connection closed.
ended_reads(Error, #connection{waiting = Waiting} = Connection) ->
    lists:foreach(fun(Read) -> answered_read(Read, {'Left', Error}) end, Waiting),
    Connection#connection{waiting = [], state = closed}.

endpoint(closed, _) ->
    {'Left', 'Closed'};
endpoint(_, Ask) ->
    case Ask() of
        {ok, {IpAddress, Port}} ->
            {'Right', {'Endpoint', unicode:characters_to_binary(inet:ntoa(IpAddress)), Port}};
        {error, _} ->
            {'Left', 'Closed'}
    end.

%% Report Appendix E.18: the primitive beneath `Tcp.ipAddress`, the host's
%% inet:parse_strict_address/1 exactly, which reads what endpoint/2 writes,
%% the host's inet:ntoa/1: the bytes of the address Text writes, and `None`
%% for a text the host refuses. `Tcp.ipAddress` refuses a sign, a zone and
%% a leading zero by its own check before it asks, since the host takes
%% the first two and its documentation leaves the third unstated. The host
%% takes a list of characters and answers a tuple of four numbers or of
%% eight, which no Ernest type describes (E.0 rule 1).
-spec strict_address(binary()) -> {'Some', binary()} | 'None'.
strict_address(Text) ->
    case inet:parse_strict_address(unicode:characters_to_list(Text)) of
        {ok, IpAddress} -> {'Some', address_bytes(IpAddress)};
        {error, einval} -> 'None'
    end.

%% An IP address as the host holds one as its bytes in network order:
%% IPv4's four numbers a byte each, and IPv6's eight two bytes each.
address_bytes({_, _, _, _} = IpAddress) -> list_to_binary(tuple_to_list(IpAddress));
address_bytes(IpAddress) -> << <<Part:16>> || Part <- tuple_to_list(IpAddress) >>.

%% Report Appendix E.18: the primitive beneath the four openers' reading of
%% a host, whether the host's own reader of addresses, inet:parse_address/1
%% exactly, takes Text for one, an IPv4 address in fewer than four numbers
%% or in octal or hexadecimal among them. The host answers the address's
%% tuple, which no Ernest type describes, and an opener asks only whether
%% there is one (E.0 rule 1).
-spec is_lax_address(binary()) -> boolean().
is_lax_address(Text) ->
    case inet:parse_address(unicode:characters_to_list(Text)) of
        {ok, _} -> true;
        {error, einval} -> false
    end.

%% Report Appendix E.1, E.18: Io.Error for what the host's sockets answer, a
%% code by its constructor or in the host's words, and for what the host's
%% ssl answers of its own, a file it cannot read, an option it refuses or
%% an alert, in its words. A certificate, a key or a CA file the host
%% cannot read or refuses is read from the option the host names, since
%% its words for it are the term (refused_file/3, docs/otp_bugs.md, 9). An
%% alert's words end in a line feed, which ends the host's report of it
%% and no part of the reason, so the white space that ends ssl's text is
%% left out; a line feed within it, `Bad Certificate\n selfsigned_peer`,
%% is one space with the white space around it, as in every description of
%% the host's (ern_io:folded/1).
%%
%% A reason ssl's own words do not name, and that is no atom, its
%% format_error raises on (docs/otp_bugs.md, 16), so it is written as the
%% host prints it.
io_error(_, closed) -> 'Closed';
io_error(_, etimedout) -> 'Timeout';
io_error(gen_tcp, Error) -> ern_io:host_error(Error, fun inet:format_error/1);
io_error(ssl, Error) when is_atom(Error) -> ern_io:host_error(Error, fun inet:format_error/1);
io_error(ssl, {options, {Option, {File, Reason}}})
  when Option =:= certfile; Option =:= keyfile; Option =:= cacertfile ->
    refused_file(Option, file_name(File), Reason);
io_error(ssl, {options, {Option, File, Reason}})
  when Option =:= certfile; Option =:= keyfile; Option =:= cacertfile ->
    refused_file(Option, file_name(File), Reason);
io_error(ssl, Error) ->
    try ssl:format_error(Error) of
        Text -> {'Other', ern_io:folded(unicode:characters_to_binary(string:trim(Text, trailing)))}
    catch
        error:badarg -> ern_io:other(Error, fun ssl:format_error/1)
    end.

%% Report Appendix E.1, E.18: a certificate's, a key's or a CA file's
%% failure as the host names it at a listen, a connect or a handshake,
%% which is what `listenTls` answers for the file. For a key the host
%% cannot decode, its `wrong_password`, `not a key`. For a certificate's
%% the host finds no certificate in, `no certificate` where listenTls can
%% read the file, since at a handshake the host reads only the file's
%% information and answers so for one it cannot read too. For one the host
%% could not read, by its code, bare or in its `error`, what Fs answers for
%% the path as listenTls finds the file (unread/2).
%%
%% Report Appendix E.18: for a key's file that holds none or two, `not one
%% key`, by the keys the host read at a handshake, its entries, and for any
%% other reason of a key's `not a key`, the lines of a block the host could
%% not decode among them, which a raise of its decoder holds, never the
%% host's reason, which may hold the key.
%%
%% Report Appendix E.18: for a CA file the host could not decode, `no
%% certificate`, never the host's reason, which may hold a key the file
%% holds. The host reads the file again after the dial, where it does not
%% hold it already, so a file rewritten between authorities/1's read and
%% the host's answers as authorities/1 answers it. Else as file_error/2
%% writes it.
refused_file(keyfile, File, wrong_password) ->
    file_other(File, "not a key");
refused_file(_, File, no_certs) ->
    case readable(File) of
        ok -> file_other(File, "no certificate");
        {error, Error} -> Error
    end;
refused_file(_, File, {error, Code}) when is_atom(Code) ->
    unread(File, Code);
refused_file(_, File, Code) when is_atom(Code) ->
    unread(File, Code);
refused_file(keyfile, File, Keys) when is_list(Keys) ->
    case lists:all(fun is_tuple/1, Keys) of
        true -> file_other(File, "not one key");
        false -> file_other(File, "not a key")
    end;
refused_file(keyfile, File, {unexpected_content, {missing_single_key, _}}) ->
    file_other(File, "not one key");
refused_file(keyfile, File, _) ->
    file_other(File, "not a key");
refused_file(cacertfile, File, _) ->
    file_other(File, "no certificate");
refused_file(_, File, Reason) ->
    file_error(File, Reason).

%% Report Appendix E.18: the name of a file the host names, which it gives
%% as the bytes of the name in the encoding of the host's file names, read
%% back as the name's characters, as listenTls writes the name.
file_name(File) ->
    unicode:characters_to_list(list_to_binary(File), file:native_name_encoding()).

%% Report Appendix E.18: what listenTls answers for a file the host could
%% not read for Code: what Fs answers for the path where it is no regular
%% file the host can reach (regular/1), and else for Code.
unread(File, Code) ->
    case regular(File) of
        {ok, _} -> file_error(File, Code);
        {error, Error} -> Error
    end.

%% Report Appendix E.18: whether a file is one listenTls can read, a regular
%% file the host may open, and else what listenTls answers for it.
readable(File) ->
    case regular(File) of
        {ok, _} ->
            case file:open(File, [read, raw]) of
                {ok, Opened} -> file:close(Opened);
                {error, Code} -> {error, file_error(File, Code)}
            end;
        Error ->
            Error
    end.

%% Report Appendix E.1, E.18: a certificate's, a key's or a CA file's
%% failure, Other(text), the file's name and what is wrong on one line: for
%% a file the host cannot read, Io.errorText of the answer Fs gives for the
%% path, by the host's code, `cert.pem: permission denied`, so that it is
%% told from the port's (ern_io:path_error/2); for a key that is not the
%% certificate's, which the host takes and listening/1 refuses
%% (`another_key`), Ernest's words; and else the host's reason as it writes
%% it.
file_error(File, another_key) ->
    file_other(File, "not the certificate's key");
file_error(File, Reason) when is_atom(Reason) ->
    ern_io:path_error(File, ern_io:host_error(Reason, fun file:format_error/1));
file_error(File, Reason) ->
    file_other(File, ern_rt:host_term(Reason)).

file_other(File, Text) ->
    ern_io:path_error(File, {'Other', Text}).
