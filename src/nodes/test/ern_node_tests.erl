%% A node's configuration directory (report §8.3, §12.5, §11.3, Appendix C):
%% what `ern config` makes and reads, what a node checks, reads and makes
%% of it as it starts, its `ernest.pid`, and the host's measures it starts.
-module(ern_node_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("kernel/include/file.hrl").
-include_lib("public_key/include/public_key.hrl").
-include_lib("nodes/include/ern_node.hrl").

tmp() ->
    ern_helpers:tmp("ern_node_").

%% A directory `ern config` made, listening on a port the host picks, so
%% that no two runs at once share one.
made() ->
    Dir = filename:join(tmp(), "node"),
    _ = create(Dir, "127.0.0.1:0"),
    Dir.

%% `ern config` without `--peer-dir`, saying nothing of a creation.
create(Dir, Listen) ->
    ern_node:create(Dir, Listen, fun(_) -> ok end).

%% `ern config` without `--peer-dir`, its answer and the lines it said,
%% which it says as it runs, in the test's own process.
said_creating(Dir, Listen) ->
    Self = self(),
    Public = ern_node:create(Dir, Listen, fun(Line) -> Self ! {said, Line}, ok end),
    {Public, said_lines()}.

said_lines() ->
    receive
        {said, Line} -> [unicode:characters_to_list(Line) | said_lines()]
    after 0 ->
        []
    end.

%% The refusal `ern_node` throws, as the runner prints it.
refusal(Fun) ->
    try Fun() of
        Result -> {accepted, Result}
    catch
        throw:{cli_error, Message} -> Message
    end.

%% Report §12.5: a host of its own, an operating-system process beside the
%% test's, with the test's code, so that a node started in it holds its
%% ernest.pid until that process has ended, which the test ends; the host's
%% report of the termination that ends it is not written.
node_host() ->
    Own = [Dir || Dir <- code:get_path(), not lists:prefix(code:root_dir(), Dir)],
    {ok, Host, _} = peer:start(#{connection => standard_io,
                                 args => ["-kernel", "logger_level", "notice"
                                          | lists:append([["-pz", Dir] || Dir <- Own])]}),
    Host.

%% Report §12.5, §11.2: a node started from Dir in a host of its own, Run
%% applied there while it runs, and the node then ended as `ern stop` ends
%% it, which returns once the node's process has ended and its ernest.pid
%% is gone. Answers what Run answers.
in_host(Dir, Run) ->
    Host = node_host(),
    ?assertMatch(#configuration{}, peer:call(Host, ern_node, start, [Dir])),
    Answer = peer:call(Host, erlang, apply, [Run, []]),
    ok = ern_node:stopped(Dir),
    ?assertNot(filelib:is_file(filename:join(Dir, "ernest.pid"))),
    Answer.

%% ernest.conf of the directory written as Text, its mode kept.
conf(Dir, Text) ->
    ok = file:write_file(filename:join(Dir, "ernest.conf"), Text).

%% The public key of the directory, as `ern config` prints it.
public(Dir) ->
    create(Dir, none).

%% A peer's public key, another directory's.
other_key() ->
    public(made()).

%% ernest.conf of Dir with the fields given, laid out as JSON writes it.
with(Dir, Fields) ->
    conf(Dir, json:encode(Fields)).

%% The file of Dir, its mode and what it holds.
held(Dir, File) ->
    Path = filename:join(Dir, File),
    {ok, #file_info{mode = Mode}} = file:read_file_info(Path),
    {ok, Text} = file:read_file(Path),
    {Mode band 8#7777, Text}.

%% What each file of Dir holds, by name, its mode with it.
holdings(Dir) ->
    {ok, Files} = file:list_dir(Dir),
    maps:from_list([{File, held(Dir, File)} || File <- Files]).

ends(Message, Suffix) ->
    lists:suffix(Suffix, Message).

%% report §11.3, Appendix C: `ern config` makes the directory, its owner's
%% alone, with an ed25519 key readable by its owner alone, the certificate
%% the node signs itself, its name a constant and its validity the longest,
%% and `ernest.conf` with its `listen`, no peer and no service, and no
%% public key, the two readable by all and writable by their owner alone,
%% 0644 whatever the umask; it answers the key's public half, and says the
%% creation, `created n`, the directory written as §11.5 writes a path
create_test() ->
    Dir = filename:join(tmp(), "node"),
    {Public, Said} = said_creating(Dir, "0.0.0.0:8654"),
    ?assertEqual(["created " ++ ern_job:shown(Dir)], Said),
    {ok, #file_info{mode = DirMode}} = file:read_file_info(Dir),
    ?assertEqual(8#700, DirMode band 8#777),
    {ok, #file_info{mode = KeyMode}} = file:read_file_info(filename:join(Dir, "private-key.pem")),
    ?assertEqual(8#600, KeyMode band 8#777),
    [begin
         {ok, #file_info{mode = Mode}} = file:read_file_info(filename:join(Dir, File)),
         ?assertEqual({File, 8#644}, {File, Mode band 8#777})
     end || File <- ["ernest.conf", "certificate.pem"]],
    {ok, Conf} = file:read_file(filename:join(Dir, "ernest.conf")),
    ?assertEqual(<<"{\n  \"listen\": \"0.0.0.0:8654\",\n  \"peers\": [],\n"
                   "  \"services\": {}\n}\n">>,
                 Conf),
    ?assertMatch(<<"-----BEGIN PUBLIC KEY-----\n", _/binary>>, Public),
    ?assertEqual($\n, binary:last(Public)),
    ?assertNotEqual(<<"\n\n">>, binary:part(Public, byte_size(Public), -2)),
    {ok, KeyPem} = file:read_file(filename:join(Dir, "private-key.pem")),
    [KeyEntry] = public_key:pem_decode(KeyPem),
    ?assertMatch({'ECPrivateKey', _, _, {namedCurve, ?'id-Ed25519'}, _, _},
                 public_key:pem_entry_decode(KeyEntry)),
    {'ECPrivateKey', _, Private, _, _, _} = public_key:pem_entry_decode(KeyEntry),
    {Point, _} = crypto:generate_key(eddsa, ed25519, Private),
    [{'SubjectPublicKeyInfo', Answered, not_encrypted}] = public_key:pem_decode(Public),
    ?assertMatch(#'SubjectPublicKeyInfo'{subjectPublicKey = Point},
                 public_key:der_decode('SubjectPublicKeyInfo', Answered)),
    {ok, CertificatePem} = file:read_file(filename:join(Dir, "certificate.pem")),
    [{'Certificate', Der, not_encrypted}] = public_key:pem_decode(CertificatePem),
    #'OTPCertificate'{tbsCertificate = Tbs} = Certificate = public_key:pkix_decode_cert(Der, otp),
    ?assertEqual(Tbs#'OTPTBSCertificate'.issuer, Tbs#'OTPTBSCertificate'.subject),
    ?assertMatch({rdnSequence, [[#'AttributeTypeAndValue'{type = ?'id-at-commonName',
                                                          value = {utf8String, <<"ernest">>}}]]},
                 Tbs#'OTPTBSCertificate'.subject),
    ?assertEqual(#'Validity'{notBefore = {utcTime, "700101000000Z"},
                             notAfter = {generalTime, "99991231235959Z"}},
                 Tbs#'OTPTBSCertificate'.validity),
    %% report §12.5: naming as its one alternative name the host its key
    %% gives
    [{_, SpkiDer, _}] = public_key:pem_decode(Public),
    ?assertEqual([#'Extension'{extnID = ?'id-ce-subjectAltName', critical = false,
                               extnValue = [{dNSName, ern_carrier:host(SpkiDer)}]}],
                 Tbs#'OTPTBSCertificate'.extensions),
    %% signed by the node's own key
    [SpkiEntry] = public_key:pem_decode(Public),
    ?assert(public_key:pkix_verify(Der, public_key:pem_entry_decode(SpkiEntry))),
    ?assert(public_key:pkix_is_self_signed(Certificate)),
    %% what it makes, a node reads, its tellings every 5000 ms and the
    %% host's own limits, its key the key's
    ?assertMatch({configuration, _, {{0, 0, 0, 0}, 8654}, Answered, [], #{}, #{}, 5000, #{}},
                 ern_node:read(Dir)).

%% report §11.3: `ern config` given a directory that exists and holds
%% `private-key.pem` prints its public key, says nothing of a creation and
%% changes nothing, the key read as a node reads it; and refuses `--listen`
%% there, with the file to edit, one that holds no key, and anything at the
%% path that is no directory, a link to nothing among it, each with its
%% text and nothing made
existing_directory_test() ->
    Dir = made(),
    Public = public(Dir),
    Before = holdings(Dir),
    ?assertEqual({Public, []}, said_creating(Dir, none)),
    ?assertEqual({Public, []}, said_creating(Dir ++ "/", none)),
    ?assertEqual(Before, holdings(Dir)),
    ?assertEqual("--listen is not taken for a directory that exists: ern config changes nothing"
                 " in " ++ Dir ++ "; edit listen in " ++ Dir ++ "/ernest.conf",
                 refusal(fun() -> create(Dir, "127.0.0.1:0") end)),
    ?assertEqual(Before, holdings(Dir)),
    %% the key read as a node reads its own
    Key = filename:join(Dir, "private-key.pem"),
    ok = file:change_mode(Key, 8#640),
    ?assertEqual(Key ++ " may be read or written by others than its owner; chmod go-rw " ++ Key,
                 refusal(fun() -> create(Dir, none) end)),
    ok = file:change_mode(Key, 8#600),
    %% a directory without its key, the configuration directory's or any
    Empty = filename:join(tmp(), "empty"),
    ok = file:make_dir(Empty),
    ?assertEqual(Empty ++ " exists and holds no private-key.pem",
                 refusal(fun() -> create(Empty, none) end)),
    ?assertEqual(Empty ++ " exists and holds no private-key.pem",
                 refusal(fun() -> create(Empty, "127.0.0.1:0") end)),
    ?assertEqual({ok, []}, file:list_dir(Empty)),
    ok = file:rename(Key, Key ++ ".kept"),
    ?assertEqual(Dir ++ " exists and holds no private-key.pem",
                 refusal(fun() -> create(Dir, none) end)),
    ok = file:rename(Key ++ ".kept", Key),
    %% a file, and a link that leads nowhere
    File = filename:join(tmp(), "file"),
    ok = file:write_file(File, <<>>),
    Dangling = filename:join(tmp(), "dangling"),
    ok = file:make_symlink("nowhere", Dangling),
    [?assertEqual(Path ++ ": not a directory, which --config-dir names",
                  refusal(fun() -> create(Path, none) end))
     || Path <- [File, Dangling]],
    ?assertEqual({ok, <<>>}, file:read_file(File)),
    ?assertEqual({error, enoent}, file:read_file_info(filename:join(tmp(), "nowhere"))).

%% report §11, §11.3: `ern config` makes one directory, its parent there
%% before it, a parent that is not there named in the host's words, and one
%% that is a file with the host's reason
missing_parent_test() ->
    Base = tmp(),
    ?assertEqual(filename:join(Base, "no/such") ++ ": no such file or directory",
                 refusal(fun() -> create(filename:join(Base, "no/such/node"), none) end)),
    ?assertEqual({ok, []}, file:list_dir(Base)),
    File = filename:join(Base, "file"),
    ok = file:write_file(File, <<>>),
    ?assertEqual(File ++ ": not a directory",
                 refusal(fun() -> create(filename:join(File, "node"), none) end)).

%% report §8.3, §11.2: a directory made whose listing then fails is
%% refused with the host's reason, and not taken for one another wrote to
%% (ern_job:make_private_dir/1): here in a host of its own that has no
%% file descriptor left to list it with, its limit set low so that the host
%% reaches it at once, and given them back to print the answer. A
%% regression test, written after the code
listing_failed_test() ->
    Dir = filename:join(tmp(), "node"),
    Eval = "{module, _} = code:ensure_loaded(ern_job),"
           " {module, _} = code:ensure_loaded(erl_posix_msg),"
           " [Made] = init:get_plain_arguments(),"
           " Open = fun Open(Fds) ->"
           " case file:open(\"/dev/null\", [read, raw]) of"
           " {ok, Fd} -> Open([Fd | Fds]); {error, emfile} -> Fds end end,"
           " Fds = Open([]),"
           " Answer = ern_job:make_private_dir(Made),"
           " [file:close(Fd) || Fd <- Fds],"
           " io:format(\"~p~n\", [Answer]),"
           " halt().",
    Script = "ulimit -n 256 && exec erl -noshell -pa \"$1\" -eval \"$2\" -extra \"$3\"",
    Port = open_port({spawn_executable, "/bin/sh"},
                     [{args, ["-c", Script, "sh", filename:dirname(code:which(ern_job)), Eval,
                              Dir]},
                      {env, [{"ERL_CRASH_DUMP_SECONDS", "0"}]}, exit_status, stderr_to_stdout,
                      binary]),
    ?assertEqual({0, <<"{error,\"too many open files\"}\n">>}, port_output(Port, <<>>)),
    ?assert(filelib:is_dir(Dir)).

%% A port's status as it exits, and all it wrote before.
port_output(Port, Output) ->
    receive
        {Port, {data, Data}} -> port_output(Port, <<Output/binary, Data/binary>>);
        {Port, {exit_status, Status}} -> {Status, Output}
    end.

%% report §8.7, §12.5, Appendix C: what ernest.conf may say, read whole: a
%% listener of IPv6, peers with an address, a name, or none, services
%% naming them in the order a find asks them, the host's measures, and the
%% interval of the node's tellings of how busy it is, 5000 ms where the
%% entry is absent
read_test() ->
    Dir = made(),
    One = other_key(),
    Two = other_key(),
    with(Dir, #{<<"listen">> => <<"[::]:0">>,
                <<"peers">> => [#{<<"name">> => <<"store">>, <<"public-key">> => One,
                                  <<"network-address">> => <<"[::1]:8654">>},
                                #{<<"name">> => <<"desk">>, <<"public-key">> => Two}],
                <<"services">> => #{<<"counter">> => [<<"desk">>, <<"store">>]},
                <<"measures">> => #{<<"cpu">> => #{},
                                    <<"memory">> => #{<<"check-interval">> => 120000,
                                                      <<"almost-full">> => 0.9},
                                    <<"disk">> => #{<<"check-interval">> => 500}},
                <<"utilization-interval">> => 2000}),
    {configuration, _, Listen, _, Peers, Services, Measures, Interval, _} = ern_node:read(Dir),
    ?assertEqual(2000, Interval),
    ?assertEqual({{0, 0, 0, 0, 0, 0, 0, 0}, 0}, Listen),
    ?assertMatch([{peer, <<"store">>, _, {{0, 0, 0, 0, 0, 0, 0, 1}, 8654}},
                  {peer, <<"desk">>, _, none}], Peers),
    ?assertEqual(#{<<"counter">> => [<<"desk">>, <<"store">>]}, Services),
    ?assertEqual(#{cpu => #{}, memory => #{check_interval => 120000, almost_full => 0.9},
                   disk => #{check_interval => 500}}, Measures),
    %% a node without a listener runs over IPv4, and a peer's name is
    %% kept for the dial, which resolves it
    with(Dir, #{<<"peers">> => [#{<<"name">> => <<"store">>, <<"public-key">> => One,
                                  <<"network-address">> => <<"localhost:8654">>}]}),
    ?assertMatch({configuration, _, none, _, [{peer, <<"store">>, _, {"localhost", 8654}}], _, _,
                  5000, _},
                 ern_node:read(Dir)),
    with(Dir, #{<<"utilization-interval">> => 1}),
    ?assertMatch({configuration, _, _, _, _, _, _, 1, _}, ern_node:read(Dir)).

%% report §12.5, Appendix C: `limits` read, each field the number given,
%% 1024 and 67108864 among them, a field left out absent, and none where
%% the section is absent, the host's own; the power of two the node holds
%% is ern_carrier_tests' and ern_nodes_tests'. A regression test, written
%% after the code
limits_test() ->
    Dir = made(),
    Limits = fun(Fields) ->
                 with(Dir, Fields),
                 (ern_node:read(Dir))#configuration.limits
             end,
    ?assertEqual(#{}, Limits(#{})),
    ?assertEqual(#{}, Limits(#{<<"limits">> => #{}})),
    ?assertEqual(#{processes => 65536, ports => 4096},
                 Limits(#{<<"limits">> => #{<<"processes">> => 65536, <<"ports">> => 4096}})),
    ?assertEqual(#{processes => 1024}, Limits(#{<<"limits">> => #{<<"processes">> => 1024}})),
    ?assertEqual(#{ports => 67108864}, Limits(#{<<"limits">> => #{<<"ports">> => 67108864}})).

%% report §12.5, Appendix C: what ernest.conf may not say, each refused when
%% the file is read, naming the file and why
read_refusals_test() ->
    Dir = made(),
    Own = public(Dir),
    One = other_key(),
    Peer = fun(Fields) -> maps:merge(#{<<"name">> => <<"store">>, <<"public-key">> => One},
                                     Fields)
           end,
    Refused = fun(Fields) ->
                  with(Dir, Fields),
                  refusal(fun() -> ern_node:read(Dir) end)
              end,
    Cases =
        [{fun() -> conf(Dir, <<"{">>) end, "is not JSON"},
         {fun() -> conf(Dir, <<"{} {}">>) end, "holds more than one JSON value"},
         {fun() -> conf(Dir, <<"[]">>) end, "the file is not a JSON object"},
         {fun() -> conf(Dir, <<"{\"peers\": [], \"peers\": []}">>) end,
          "the file gives peers twice"},
         {#{<<"port">> => 1}, "the file has the unknown field port"},
         {#{<<"drain">> => 60000}, "the file has the unknown field drain"},
         {#{<<"listen">> => <<"8654">>}, "listen is not address:port: \"8654\""},
         {#{<<"listen">> => <<"node.example:8654">>},
          "listen names no address: \"node.example:8654\""},
         {#{<<"listen">> => <<"0.0.0.0:65536">>}, "listen is not address:port: \"0.0.0.0:65536\""},
         %% an IPv4-mapped address, named as a listen address is written
         {#{<<"listen">> => <<"[::FFFF:7f00:1]:8654">>},
          "listen names an IPv4-mapped address, [::ffff:127.0.0.1]:8654, which no listener takes"},
         %% the node's key is private-key.pem's, and the file names none
         {#{<<"public-key">> => Own}, "the file has the unknown field public-key"},
         {#{<<"peers">> => #{}}, "peers is not a JSON array"},
         {#{<<"peers">> => [#{<<"public-key">> => One}]}, "a peer has no name"},
         {#{<<"peers">> => [Peer(#{<<"coordinator">> => true})]},
          "a peer has the unknown field coordinator"},
         {#{<<"peers">> => [#{<<"name">> => <<"store">>}]}, "peer \"store\" has no public-key"},
         {#{<<"peers">> => [Peer(#{}), Peer(#{<<"public-key">> => other_key()})]},
          "two peers are named \"store\""},
         {#{<<"peers">> => [Peer(#{}), Peer(#{<<"name">> => <<"desk">>})]},
          "two peers have one public-key, and two nodes with one key are one node"},
         {#{<<"peers">> => [Peer(#{<<"public-key">> => Own})]},
          "a peer has this node's own key, and a node is no peer of itself"},
         {#{<<"peers">> => [Peer(#{<<"network-address">> => <<"store:0">>})]},
          "peer \"store\"'s network-address is not host:port with a port from 1 to 65535:"
          " \"store:0\""},
         {#{<<"peers">> => [Peer(#{<<"network-address">> => <<"[::1]:8654">>})]},
          "peer \"store\"'s network-address \"[::1]:8654\" is IPv6, and this node runs over IPv4,"
          " since it has no listener"},
         {#{<<"listen">> => <<"[::]:8654">>,
            <<"peers">> => [Peer(#{<<"network-address">> => <<"127.0.0.1:8654">>})]},
          "peer \"store\"'s network-address \"127.0.0.1:8654\" is IPv4, and this node runs over"
          " IPv6, its listener's family"},
         {#{<<"services">> => []}, "services is not a JSON object"},
         {#{<<"services">> => #{<<"counter">> => [<<"store">>]}},
          "service \"counter\" names \"store\", which is no peer's name"},
         {#{<<"peers">> => [Peer(#{})],
            <<"services">> => #{<<"counter">> => [<<"store">>, <<"store">>]}},
          "service \"counter\" names a peer twice"},
         {#{<<"measures">> => []}, "measures is not a JSON object"},
         {#{<<"measures">> => #{<<"network">> => #{}}}, "measures has the unknown field network"},
         {#{<<"measures">> => #{<<"cpu">> => #{<<"check-interval">> => 60000}}},
          "measures' cpu has the unknown field check-interval"},
         {#{<<"measures">> => #{<<"memory">> => #{<<"check-interval">> => 1000}}},
          "measures' memory's check-interval is not a whole number of minutes, which the host's"
          " memory measure counts"},
         {#{<<"measures">> => #{<<"disk">> => #{<<"check-interval">> => 0}}},
          "measures' disk's check-interval is not a count of milliseconds above 0"},
         {#{<<"measures">> => #{<<"disk">> => #{<<"almost-full">> => 2}}},
          "measures' disk's almost-full is not a fraction from 0 to 1"},
         %% the node measures the run queue alone (§12.8), and the file
         %% names no measure
         {#{<<"utilization">> => <<"run-queue">>}, "the file has the unknown field utilization"},
         {#{<<"utilization">> => <<"schedulers">>}, "the file has the unknown field utilization"},
         {#{<<"utilization-interval">> => 0},
          "utilization-interval is not a count of milliseconds above 0"},
         {#{<<"utilization-interval">> => -5000},
          "utilization-interval is not a count of milliseconds above 0"},
         {#{<<"utilization-interval">> => 2500.5},
          "utilization-interval is not a count of milliseconds above 0"},
         {#{<<"utilization-interval">> => <<"5000">>},
          "utilization-interval is not a count of milliseconds above 0"},
         %% `limits`, a regression test written after the code
         {#{<<"limits">> => []}, "limits is not a JSON object"},
         {#{<<"limits">> => 65536}, "limits is not a JSON object"},
         {#{<<"limits">> => #{<<"atoms">> => 1048576}}, "limits has the unknown field atoms"},
         {fun() -> conf(Dir, <<"{\"limits\": {\"ports\": 4096, \"ports\": 8192}}">>) end,
          "limits gives ports twice"},
         {#{<<"limits">> => #{<<"processes">> => 1023}},
          "limits' processes is not a whole number from 1024 to 67108864"},
         {#{<<"limits">> => #{<<"processes">> => 67108865}},
          "limits' processes is not a whole number from 1024 to 67108864"},
         {#{<<"limits">> => #{<<"ports">> => 134217728}},
          "limits' ports is not a whole number from 1024 to 67108864"},
         {#{<<"limits">> => #{<<"ports">> => 4096.0}},
          "limits' ports is not a whole number from 1024 to 67108864"},
         {#{<<"limits">> => #{<<"ports">> => <<"4096">>}},
          "limits' ports is not a whole number from 1024 to 67108864"},
         {#{<<"limits">> => #{<<"ports">> => -4096}},
          "limits' ports is not a whole number from 1024 to 67108864"}],
    Ends = fun(Message, Expected) ->
               case is_list(Message) andalso ends(Message, Expected) of
                   true -> ok;
                   false -> ?assertEqual(Expected, Message)
               end
           end,
    lists:foreach(fun({Fields, Expected}) when is_map(Fields) ->
                          Ends(Refused(Fields), Expected);
                     ({Write, Expected}) ->
                          Write(),
                          Ends(refusal(fun() -> ern_node:read(Dir) end), Expected)
                  end, Cases),
    %% the refusal names the file
    conf(Dir, <<"{">>),
    ?assertEqual(filename:join(Dir, "ernest.conf") ++ ": is not JSON",
                 refusal(fun() -> ern_node:read(Dir) end)).

%% report §12.5, Appendix C: a refusal names a field and quotes a value past
%% ASCII as the file gives them, each a character, the same way a
%% package's manifest is refused (ern_conf). A regression test, written
%% after the code: each byte of the text's UTF-8 was a character of its
%% own, `"Ã©"` for `"é"`
read_refusals_not_ascii_test() ->
    Dir = made(),
    Peer = #{<<"name">> => <<"é"/utf8>>, <<"public-key">> => other_key()},
    with(Dir, #{<<"peers">> => [Peer, Peer#{<<"public-key">> => other_key()}]}),
    ?assert(ends(refusal(fun() -> ern_node:read(Dir) end), "two peers are named \"é\"")),
    with(Dir, #{<<"é"/utf8>> => 1}),
    ?assert(ends(refusal(fun() -> ern_node:read(Dir) end), "the file has the unknown field é")).

%% report §12.5, §2.1: a peer's name holds no control character, an escape, a
%% tab, DEL or U+009B, and the read refuses one, the name quoted as JSON
%% writes it (§11)
peer_name_control_test() ->
    Dir = made(),
    Peer = other_key(),
    lists:foreach(fun({Name, Quoted}) ->
                      with(Dir, #{<<"peers">> => [#{<<"name">> => Name,
                                                    <<"public-key">> => Peer}]}),
                      ?assertEqual(filename:join(Dir, "ernest.conf")
                                   ++ ": a peer's name holds a control character: " ++ Quoted,
                                   refusal(fun() -> ern_node:read(Dir) end))
                  end,
                  [{<<"a\eb">>, "\"a\\u001Bb\""}, {<<"a\tb">>, "\"a\\tb\""},
                   {<<"a", 16#7F, "b">>, "\"a\\u007Fb\""},
                   {<<"a", 16#9B/utf8, "b">>, "\"a\\u009Bb\""}]).

%% report §12.5, §2.1, §11: a peer's name holds no format character, a
%% bidirectional control among them, U+061C, U+200E, U+200F, U+202A to
%% U+202E and U+2066 to U+2069, and U+200B, U+200D and U+FEFF, and no line
%% or paragraph separator, U+2028 and U+2029, and the read refuses one,
%% the name quoted as JSON writes it, `\u202E`; U+00E9 is a name's. Written
%% before the code for U+200B, U+200D and U+FEFF, which a name held
peer_name_format_test() ->
    Dir = made(),
    Peer = other_key(),
    Read = fun(Char) ->
               with(Dir, #{<<"peers">> => [#{<<"name">> => <<"a", Char/utf8, "b">>,
                                             <<"public-key">> => Peer}]}),
               refusal(fun() -> ern_node:read(Dir) end)
           end,
    lists:foreach(fun({Char, Written}) ->
                      ?assertEqual({Char, filename:join(Dir, "ernest.conf")
                                          ++ ": a peer's name holds a format character or a"
                                             " separator: \"a" ++ Written ++ "b\""},
                                   {Char, Read(Char)})
                  end,
                  [{16#061C, "\\u061C"}, {16#200E, "\\u200E"}, {16#200F, "\\u200F"},
                   {16#202A, "\\u202A"}, {16#202B, "\\u202B"}, {16#202C, "\\u202C"},
                   {16#202D, "\\u202D"}, {16#202E, "\\u202E"}, {16#2066, "\\u2066"},
                   {16#2067, "\\u2067"}, {16#2068, "\\u2068"}, {16#2069, "\\u2069"},
                   {16#2028, "\\u2028"}, {16#2029, "\\u2029"}, {16#200B, "\\u200B"},
                   {16#200D, "\\u200D"}, {16#FEFF, "\\uFEFF"}]),
    Name = <<"a", 16#00E9/utf8, "b">>,
    ?assertMatch({accepted, #configuration{peers = [#peer{name = Name}]}}, Read(16#00E9)).

%% report §11, §12.5, §2.1: a value a refusal quotes from ernest.conf is
%% written as JSON writes it, each control character as its escape there,
%% DEL and U+009B among them, in the capitals of `\u001B`, and a
%% bidirectional control and a line separator so too, `\u202E` and
%% `\u2028`. A regression test: the value held their bytes, each `\xHH`,
%% inside the quotes
read_refusal_quoted_control_test() ->
    Dir = made(),
    with(Dir, #{<<"listen">> => <<"a", 16#7F, "b", 16#9B/utf8, "c\ed", 16#202E/utf8, "e",
                                  16#2028/utf8, "f">>}),
    ?assertEqual(filename:join(Dir, "ernest.conf")
                 ++ ": listen is not address:port:"
                    " \"a\\u007Fb\\u009Bc\\u001Bd\\u202Ee\\u2028f\"",
                 refusal(fun() -> ern_node:read(Dir) end)).

%% report §11: a value quoted as JSON writes it escapes a bidirectional
%% control, U+061C, U+200E, U+200F, U+202A to U+202E and U+2066 to U+2069,
%% and a line or a paragraph separator, U+2028 and U+2029, as it escapes a
%% control character, `\uXXXX` in capitals; U+00A0 and U+00E9, beside them,
%% are written as themselves (ern_conf:quoted/1, which a manifest's refusal
%% quotes with too)
quoted_bidirectional_test() ->
    lists:foreach(fun({Char, Written}) ->
                      ?assertEqual({Char, "\"a" ++ Written ++ "b\""},
                                   {Char, ern_conf:quoted(<<"a", Char/utf8, "b">>)})
                  end,
                  [{16#061C, "\\u061C"}, {16#200E, "\\u200E"}, {16#200F, "\\u200F"},
                   {16#202A, "\\u202A"}, {16#202B, "\\u202B"}, {16#202C, "\\u202C"},
                   {16#202D, "\\u202D"}, {16#202E, "\\u202E"}, {16#2066, "\\u2066"},
                   {16#2067, "\\u2067"}, {16#2068, "\\u2068"}, {16#2069, "\\u2069"},
                   {16#2028, "\\u2028"}, {16#2029, "\\u2029"},
                   {16#00A0, [16#00A0]}, {16#00E9, [16#00E9]}]).

%% report §11, §12.5, §2.1: a value a refusal quotes from ernest.conf is
%% written as JSON writes it, each format character as its escape there,
%% `\uFEFF`, `\u200D`, and one beyond U+FFFF as its pair of surrogates,
%% `\uDB40\uDC01`. A regression test: the value held each as itself
read_refusal_quoted_format_test() ->
    Dir = made(),
    with(Dir, #{<<"listen">> => <<"a", 16#FEFF/utf8, "b", 16#200D/utf8, "c", 16#AD/utf8, "d",
                                  16#E0001/utf8, "e">>}),
    ?assertEqual(filename:join(Dir, "ernest.conf")
                 ++ ": listen is not address:port:"
                    " \"a\\uFEFFb\\u200Dc\\u00ADd\\uDB40\\uDC01e\"",
                 refusal(fun() -> ern_node:read(Dir) end)).

%% report §12.5: a peer's name is not resolved when the configuration is
%% read: a name that resolves to nothing, and one that resolves only to the
%% other family, are kept for the dial, which resolves them and checks the
%% family. A regression test: the reader resolved each name, so that a
%% reload waited on the resolver, and refused a name of the other family
%% alone. The host's own table of hosts gives the second name, for the
%% test's run alone
name_not_resolved_test() ->
    Dir = made(),
    Lookup = inet_db:res_option(lookup),
    ok = inet_db:add_host({0, 0, 0, 0, 0, 0, 0, 1}, ["only6.ernest.invalid"]),
    ok = inet_db:set_lookup([file | Lookup]),
    try
        ?assertMatch({ok, _}, inet:getaddr("only6.ernest.invalid", inet6)),
        ?assertMatch({error, _}, inet:getaddr("only6.ernest.invalid", inet)),
        with(Dir, #{<<"peers">> => [#{<<"name">> => <<"store">>, <<"public-key">> => other_key(),
                                      <<"network-address">> => <<"no.such.host.invalid:8654">>},
                                    #{<<"name">> => <<"desk">>, <<"public-key">> => other_key(),
                                      <<"network-address">> => <<"only6.ernest.invalid:8654">>}]}),
        ?assertMatch({configuration, _, _, _,
                      [{peer, <<"store">>, _, {"no.such.host.invalid", 8654}},
                       {peer, <<"desk">>, _, {"only6.ernest.invalid", 8654}}], _, _, _, _},
                     ern_node:read(Dir))
    after
        ok = inet_db:set_lookup(Lookup),
        ok = inet_db:del_host({0, 0, 0, 0, 0, 0, 0, 1})
    end.

%% report §12.5: the node's key is private-key.pem's, and a certificate.pem
%% that certifies another key, or that names another host than its key
%% gives, is refused with the file and the rule, and the advice to remove
%% it, which the node then makes from its key. A regression test: a
%% certificate of the node's key named no host, which every peer then
%% refused, and the node started
certificate_refusals_test() ->
    Dir = made(),
    Certificate = filename:join(Dir, "certificate.pem"),
    {ok, Own} = file:read_file(Certificate),
    ok = file:write_file(Certificate, other_certificate()),
    ?assertEqual(Certificate ++ ": certifies another key than private-key.pem; remove it, and the"
                 " node makes one from its key",
                 refusal(fun() -> ern_node:read(Dir) end)),
    ok = file:write_file(Certificate, named(Dir, "a.b")),
    ?assertEqual(Certificate ++ ": names another host than its key gives, and a peer refuses it;"
                 " remove it, and the node makes one from its key",
                 refusal(fun() -> ern_node:read(Dir) end)),
    ok = file:delete(Certificate),
    ?assertMatch({accepted, _}, refusal(fun() -> ern_node:read(Dir) end)),
    ?assert(ern_carrier:names_own_host(public_key:pkix_decode_cert(
                                          certificate_der(Certificate), otp))),
    ok = file:write_file(Certificate, Own),
    ?assertMatch({accepted, _}, refusal(fun() -> ern_node:read(Dir) end)).

%% report §12.5, §11.2, §11.3: where the directory holds no certificate.pem
%% the node makes it from its key as it starts and at a reload, readable by
%% all and writable by its owner alone whatever the umask, self-signed,
%% certifying the key and naming the host it gives; a reading that is
%% refused makes none, and `ern reload`'s own reading and `ern config
%% --peer-dir`'s, of either directory, make none
certificate_made_test() ->
    Dir = made(),
    Certificate = filename:join(Dir, "certificate.pem"),
    Public = public(Dir),
    ok = file:delete(Certificate),
    ?assertMatch(#configuration{}, ern_node:read(Dir, left)),
    ?assertNot(filelib:is_file(Certificate)),
    with(Dir, #{<<"port">> => 1}),
    ?assertEqual(filename:join(Dir, "ernest.conf") ++ ": the file has the unknown field port",
                 refusal(fun() -> ern_node:read(Dir) end)),
    ?assertNot(filelib:is_file(Certificate)),
    with(Dir, #{}),
    ?assertMatch(#configuration{}, ern_node:read(Dir)),
    {Mode, Pem} = held(Dir, "certificate.pem"),
    ?assertEqual(8#644, Mode),
    [{'Certificate', Der, not_encrypted}] = public_key:pem_decode(Pem),
    Made = public_key:pkix_decode_cert(Der, otp),
    ?assert(public_key:pkix_is_self_signed(Made)),
    [Spki] = public_key:pem_decode(Public),
    ?assert(public_key:pkix_verify(Der, public_key:pem_entry_decode(Spki))),
    ?assert(ern_carrier:names_own_host(Made)),
    %% and a node reads what it made
    ?assertMatch({accepted, _}, refusal(fun() -> ern_node:read(Dir) end)),
    ?assertEqual({Mode, Pem}, held(Dir, "certificate.pem")),
    %% `ern config --peer-dir`, the configuration directory without one,
    %% each peer one that only dials, which `--peer-dir` lists without an
    %% address
    Dialing = fun(Name) ->
                  Path = filename:join(tmp(), Name),
                  _ = create(Path, none),
                  Path
              end,
    ok = file:delete(Certificate),
    ok = ern_node:add_peer(Dir, Dialing("peer")),
    ?assertNot(filelib:is_file(Certificate)),
    %% and the peer's without one, which is no configuration directory
    Other = Dialing("other"),
    ok = file:delete(filename:join(Other, "certificate.pem")),
    ?assertEqual(Other ++ ": no configuration directory, which --peer-dir names",
                 refusal(fun() -> ern_node:add_peer(Dir, Other) end)),
    ?assertNot(filelib:is_file(filename:join(Other, "certificate.pem"))).

%% report §11.3, §12.5: `ern config --peer-dir` reads the peer's certificate as
%% a node reads its own, and one that names another host than its key
%% gives is refused, naming the peer's certificate, with the advice to
%% remove it, which the peer's node makes at its start; nothing is written
peer_certificate_test() ->
    Dir = made(),
    Peer = filename:join(tmp(), "peer"),
    _ = create(Peer, "0.0.0.0:8654"),
    Certificate = filename:join(Peer, "certificate.pem"),
    ok = file:write_file(Certificate, named(Peer, "a.b")),
    Conf = filename:join(Dir, "ernest.conf"),
    {ok, Before} = file:read_file(Conf),
    ?assertEqual(Certificate ++ ": names another host than its key gives, and a peer refuses it;"
                 " remove it, and its node makes one from its key at its start",
                 refusal(fun() -> ern_node:add_peer(Dir, Peer) end)),
    ?assertEqual({ok, Before}, file:read_file(Conf)).

%% The certificate a PEM file holds, in DER.
certificate_der(File) ->
    {ok, Pem} = file:read_file(File),
    [{'Certificate', Der, not_encrypted}] = public_key:pem_decode(Pem),
    Der.

%% Another directory's certificate.
other_certificate() ->
    {ok, Pem} = file:read_file(filename:join(made(), "certificate.pem")),
    Pem.

%% A certificate in PEM of the key in Dir that names the host given.
named(Dir, Host) ->
    public_key:pem_encode([{'Certificate', ern_helpers:forged_certificate(Dir, Host),
                            not_encrypted}]).

%% report §12.5: a key in PEM whose body is no key the host's decoder reads,
%% a peer's public key or the node's own in private-key.pem, is refused with
%% the file and the rule. A regression test: the decoder's failure escaped
%% the check, and `ern` failed with an internal error at the start, and the
%% signal handler at a reload
undecodable_key_test() ->
    Dir = made(),
    %% the body's first bytes, the key's algorithm, made another DER's
    [Head, Body] = binary:split(other_key(), <<"\n">>),
    Broken = <<Head/binary, "\nAAAAAAAAAAAA",
               (binary:part(Body, 12, byte_size(Body) - 12))/binary>>,
    ?assertMatch([{'SubjectPublicKeyInfo', _, not_encrypted}], public_key:pem_decode(Broken)),
    Conf = filename:join(Dir, "ernest.conf"),
    with(Dir, #{<<"peers">> => [#{<<"name">> => <<"store">>, <<"public-key">> => Broken}]}),
    ?assertEqual(Conf ++ ": peer \"store\"'s public-key is not one public key in PEM",
                 refusal(fun() -> ern_node:read(Dir) end)),
    with(Dir, #{}),
    Key = filename:join(Dir, "private-key.pem"),
    {ok, Pem} = file:read_file(Key),
    [{'PrivateKeyInfo', Der, not_encrypted}] = public_key:pem_decode(Pem),
    ok = file:write_file(Key, public_key:pem_encode([{'PrivateKeyInfo',
                                                      binary:copy(<<0>>, byte_size(Der)),
                                                      not_encrypted}])),
    ?assertEqual(Key ++ ": is not one key in PEM", refusal(fun() -> ern_node:read(Dir) end)),
    ok = file:write_file(Key, Pem),
    ?assertMatch({accepted, _}, refusal(fun() -> ern_node:read(Dir) end)).

%% report §12.5, §11.9: a number of ernest.conf too large for the host to
%% hold, a whole number of more than a million digits or one with an
%% exponent past the host's range, `1e400`, is refused with the file and
%% the rule, and one too small for the range, `1e-400`, is read as `0.0`,
%% which the field's rule refuses. A regression test: the host's failure to
%% read either large one was taken as a file that is not JSON
large_number_test() ->
    Dir = made(),
    TooLarge = filename:join(Dir, "ernest.conf") ++ ": holds a number too large for the host"
               " to read",
    Interval = fun(Numeral) ->
                   conf(Dir, <<"{\"measures\": {\"disk\": {\"check-interval\": ",
                               Numeral/binary, "}}}">>),
                   refusal(fun() -> ern_node:read(Dir) end)
               end,
    ?assertEqual(TooLarge, Interval(binary:copy(<<"9">>, 1300000))),
    ?assertEqual(TooLarge, Interval(<<"1e400">>)),
    ?assertEqual(TooLarge, Interval(<<"-2.5e400">>)),
    ?assertEqual(Interval(<<"0.0">>), Interval(<<"1e-400">>)).

%% report §12.5: a configuration directory the host cannot read as one,
%% a path through a file, is refused naming the path and the host's
%% reason. A regression test: `ern_job:refused/2` was not exported, so
%% this path made `ern` fail with an internal error. Not covered: a
%% directory the host refuses for another reason than its shape
unreadable_directory_test() ->
    Through = filename:join(tmp(), "plain"),
    ok = file:write_file(Through, <<"x">>),
    Message = refusal(fun() -> ern_node:read(filename:join(Through, "node")) end),
    ?assertNotMatch({accepted, _}, Message),
    ?assertNotEqual(nomatch, string:find(Message, "not a directory")).

%% report §12.5, §11: a node refuses to start where its configuration
%% directory or its `ernest.conf` may be written by any but its owner, its
%% group among them, by the bits the key's test reads for writing, each
%% with the cause and then the fix, and takes one others may only read or
%% run; `certificate.pem`, and the owner of each, it holds to no mode. Not
%% covered: a directory or a file of another user's, which a test run as
%% one user cannot make
modes_test() ->
    Dir = made(),
    Conf = filename:join(Dir, "ernest.conf"),
    Moded = fun(Path, Mode) ->
                {ok, #file_info{mode = Was}} = file:read_file_info(Path),
                ok = file:change_mode(Path, Mode),
                try refusal(fun() -> ern_node:read(Dir) end)
                after ok = file:change_mode(Path, Was band 8#7777)
                end
            end,
    [?assertEqual(Dir ++ " may be written by others than its owner; chmod go-w " ++ Dir,
                  Moded(Dir, Mode))
     || Mode <- [8#777, 8#770, 8#720, 8#702, 8#1777]],
    [?assertMatch({accepted, _}, Moded(Dir, Mode)) || Mode <- [8#700, 8#755, 8#711]],
    [?assertEqual(Conf ++ " may be written by others than its owner; chmod go-w " ++ Conf,
                  Moded(Conf, Mode))
     || Mode <- [8#666, 8#664, 8#646, 8#620, 8#602]],
    [?assertMatch({accepted, _}, Moded(Conf, Mode)) || Mode <- [8#644, 8#600, 8#444, 8#655]],
    %% the directory first, and the start refused as the reading is
    ok = file:change_mode(Conf, 8#666),
    ?assertEqual(Dir ++ " may be written by others than its owner; chmod go-w " ++ Dir,
                 Moded(Dir, 8#777)),
    ?assertEqual(Conf ++ " may be written by others than its owner; chmod go-w " ++ Conf,
                 refusal(fun() -> ern_node:start(Dir) end)),
    ok = file:change_mode(Conf, 8#644),
    ok = file:change_mode(filename:join(Dir, "certificate.pem"), 8#666),
    in_host(Dir, fun() -> ok end).

%% report §11.7, §12.5: the path in the `chmod` of a refused mode stands
%% between single quotes where it holds a character a shell would read
%% otherwise, a space or a single quote, each single quote written `'\''`,
%% and the path the message begins with stays as it is; a key's refusal
%% writes its path so too. Written before the code, which wrote the path as
%% it is
modes_quote_the_path_test() ->
    Dir = filename:join(tmp(), "it's here"),
    _ = create(Dir, "127.0.0.1:0"),
    Conf = filename:join(Dir, "ernest.conf"),
    Key = filename:join(Dir, "private-key.pem"),
    Quoted = fun(Path) -> "'" ++ lists:flatten(string:replace(Path, "'", "'\\''", all)) ++ "'" end,
    ok = file:change_mode(Dir, 8#777),
    ?assertEqual(Dir ++ " may be written by others than its owner; chmod go-w " ++ Quoted(Dir),
                 refusal(fun() -> ern_node:read(Dir) end)),
    ok = file:change_mode(Dir, 8#700),
    ok = file:change_mode(Conf, 8#666),
    ?assertEqual(Conf ++ " may be written by others than its owner; chmod go-w " ++ Quoted(Conf),
                 refusal(fun() -> ern_node:read(Dir) end)),
    ok = file:change_mode(Conf, 8#644),
    ok = file:change_mode(Key, 8#644),
    ?assertEqual(Key ++ " may be read or written by others than its owner; chmod go-rw "
                 ++ Quoted(Key),
                 refusal(fun() -> create(Dir, none) end)).

%% report §12.5: a node's directory without `ernest.conf` is no
%% configuration directory, and one without the key names the key in the
%% host's words, each refused at the start; a directory that is not there
%% in the host's words
missing_files_test() ->
    Dir = made(),
    Conf = filename:join(Dir, "ernest.conf"),
    Key = filename:join(Dir, "private-key.pem"),
    Missing = fun(Path) ->
                  ok = file:rename(Path, Path ++ ".kept"),
                  try refusal(fun() -> ern_node:read(Dir) end)
                  after ok = file:rename(Path ++ ".kept", Path)
                  end
              end,
    ?assertEqual(Dir ++ ": no configuration directory, which --config-dir names", Missing(Conf)),
    ?assertEqual(Key ++ ": no such file or directory", Missing(Key)),
    Gone = filename:join(tmp(), "gone"),
    ?assertEqual(Gone ++ ": no such file or directory", refusal(fun() -> ern_node:read(Gone) end)).

%% report §12.5: a node refuses a key whose mode lets any but its owner
%% read or write it, its group among them, with the cause and then the fix,
%% and takes one its owner alone may read, and one others may only run; a
%% file it cannot read is refused with the host's reason, a regression:
%% such a file made `ern` fail with an internal error. A regression test of
%% the key, written after the code
key_mode_test() ->
    Dir = made(),
    Read = fun(Path, Mode) ->
               {ok, #file_info{mode = Was}} = file:read_file_info(Path),
               ok = file:change_mode(Path, Mode),
               try refusal(fun() -> ern_node:read(Dir) end)
               after ok = file:change_mode(Path, Was band 8#7777)
               end
           end,
    Conf = filename:join(Dir, "ernest.conf"),
    Key = filename:join(Dir, "private-key.pem"),
    Certificate = filename:join(Dir, "certificate.pem"),
    [?assertEqual(Key ++ " may be read or written by others than its owner; chmod go-rw " ++ Key,
                  Read(Key, Mode))
     || Mode <- [8#640, 8#660, 8#620, 8#604, 8#602]],
    [?assertMatch({accepted, _}, Read(Key, Mode)) || Mode <- [8#600, 8#400, 8#611]],
    [?assertEqual(File ++ ": permission denied", Read(File, 8#000))
     || File <- [Conf, Key, Certificate]].

%% report §12.5, §11: a node's start follows a link in its configuration
%% directory, and the directory given as a link, and tests no directory a
%% link reaches through: `ernest.conf` a link to a file in a directory every
%% user may write, or through a chain of two links whose middle directory
%% every user may write, and the configuration directory given as a link to
%% one in a directory every user may write, each start a node. The modes of
%% `ernest.conf` and of the key are read where their links lead.
%%
%% A regression test, written after the code: the directory that held what
%% each link reached was tested for who may write it. Not covered: a
%% directory of another user's in the chain, which a test run as one user
%% cannot make
links_test() ->
    Dir = made(),
    Base = filename:dirname(Dir),
    Open = fun(Name) ->
               Made = filename:join(Base, Name),
               ok = file:make_dir(Made),
               ok = file:change_mode(Made, 8#777),
               Made
           end,
    Read = fun() -> refusal(fun() -> ern_node:read(Dir) end) end,
    Conf = filename:join(Dir, "ernest.conf"),
    {ok, Text} = file:read_file(Conf),
    Far = Open("far"),
    Middle = Open("middle"),
    FarConf = filename:join(Far, "ernest.conf"),
    ok = file:write_file(FarConf, Text),
    ok = file:change_mode(FarConf, 8#644),
    Linked = fun(Target) ->
                 ok = file:delete(Conf),
                 ok = file:make_symlink(Target, Conf),
                 Read()
             end,
    ?assertMatch({accepted, _}, Linked("../far/ernest.conf")),
    ok = file:change_mode(FarConf, 8#664),
    ?assertEqual(Conf ++ " may be written by others than its owner; chmod go-w " ++ Conf, Read()),
    ok = file:change_mode(FarConf, 8#644),
    ok = file:make_symlink("../far/ernest.conf", filename:join(Middle, "ernest.conf")),
    ?assertMatch({accepted, _}, Linked("../middle/ernest.conf")),
    %% the key a link to its owner's alone to read, in a directory every
    %% user may write, and then to one its group may read
    Key = filename:join(Dir, "private-key.pem"),
    FarKey = filename:join(Far, "private-key.pem"),
    ok = file:rename(Key, FarKey),
    ok = file:make_symlink("../far/private-key.pem", Key),
    ?assertMatch({accepted, _}, Read()),
    ok = file:change_mode(FarKey, 8#640),
    ?assertEqual(Key ++ " may be read or written by others than its owner; chmod go-rw " ++ Key,
                 Read()),
    %% the configuration directory itself a link, into a directory every
    %% user may write
    Elsewhere = Open("elsewhere"),
    _ = create(filename:join(Elsewhere, "node"), "0.0.0.0:8654"),
    Given = filename:join(Base, "given"),
    ok = file:make_symlink("elsewhere/node", Given),
    in_host(Given, fun() -> ok end).

%% report §12.5: a node writes its process number to ernest.pid as it
%% starts, holds the file locked until its process has ended, and the file
%% is removed then; a file a living node holds refuses the start, and one
%% no node holds is overwritten, whatever number it names, a living
%% process's among them. A regression test of the lock, written after the
%% code: a file that named a living process refused the start, the process
%% another than a node. A file put in place of the node's is
%% src/runtime/test/ern_os_tests.erl's replaced_file_kept_test
pid_test() ->
    Dir = made(),
    Pid = filename:join(Dir, "ernest.pid"),
    Running = fun() ->
                  Own = os:getpid(),
                  ?assertEqual({ok, list_to_binary(Own ++ "\n")}, file:read_file(Pid)),
                  Own
              end,
    Host = node_host(),
    ?assertMatch(#configuration{}, peer:call(Host, ern_node, start, [Dir])),
    Number = peer:call(Host, erlang, apply, [Running, []]),
    ?assertEqual(Dir ++ " is the configuration directory of the running node " ++ Number
                 ++ ", which ernest.pid names",
                 refusal(fun() -> ern_node:start(Dir) end)),
    ok = ern_node:stopped(Dir),
    ?assertNot(filelib:is_file(Pid)),
    lists:foreach(fun(Left) ->
                      ok = file:write_file(Pid, Left),
                      _ = in_host(Dir, Running)
                  end, [<<"999999\n">>, <<"not a process\n">>, <<"0\n">>, <<"1\n">>,
                        list_to_binary(os:getpid() ++ "\n")]).

%% report §12.5: a node follows no link at ernest.pid, and one that starts
%% and finds a link there refuses to start, with the host's reason, whether
%% or not the link leads to a file. A regression test, written after the
%% code
pid_link_test() ->
    Dir = made(),
    Pid = filename:join(Dir, "ernest.pid"),
    ok = file:make_symlink("elsewhere.pid", Pid),
    Refused = fun() -> refusal(fun() -> ern_node:start(Dir) end) end,
    ?assertEqual(Pid ++ ": too many levels of symbolic links", Refused()),
    ok = file:write_file(filename:join(Dir, "elsewhere.pid"), <<"1\n">>),
    ?assertEqual(Pid ++ ": too many levels of symbolic links", Refused()),
    ?assertEqual({ok, <<"1\n">>}, file:read_file(filename:join(Dir, "elsewhere.pid"))).

%% report §12.5, §11: a node's start refuses a file of its configuration
%% directory that reaches no regular file, `ernest.conf`, the key or the
%% certificate a named pipe, a socket or a directory, naming the file, and
%% opens none: the read ends. A regression test, written after the code;
%% it does not cover a device
other_kind_test() ->
    Dir = made(),
    Other = fun(Name, Make, Remove) ->
                Path = filename:join(Dir, Name),
                ok = file:rename(Path, Path ++ ".kept"),
                Made = Make(Path),
                try refusal(fun() -> ern_node:read(Dir) end)
                after
                    Remove(Path, Made),
                    ok = file:rename(Path ++ ".kept", Path)
                end
            end,
    Pipe = fun(Path) -> "" = os:cmd("mkfifo " ++ Path) end,
    Socket = fun ern_helpers:bound/1,
    Closed = fun(Path, Made) ->
                 is_port(Made) andalso gen_udp:close(Made),
                 ok = file:delete(Path)
             end,
    Directory = fun(Path) -> ok = file:make_dir(Path) end,
    [?assertEqual(filename:join(Dir, Name) ++ ": is no regular file",
                  Other(Name, Make, Remove))
     || Name <- ["ernest.conf", "private-key.pem", "certificate.pem"],
        {Make, Remove} <- [{Pipe, Closed}, {Socket, Closed},
                           {Directory, fun(Path, _) -> ok = file:del_dir(Path) end}]].

%% report §11, §12.5, §11.2: a node opens no `ernest.pid` that reaches no
%% regular file, a named pipe, a socket or a directory: its start refuses
%% it, and so do `ern reload` and `ern stop`, as a file they cannot read,
%% `is no regular file`, and each ends. It does not cover a device
pid_unopened_test() ->
    Dir = made(),
    Pid = filename:join(Dir, "ernest.pid"),
    Refused = fun() ->
                  [?assertEqual(Pid ++ ": is no regular file", refusal(Job))
                   || Job <- [fun() -> ern_node:start(Dir) end,
                              fun() -> ern_node:signaled(Dir, 0) end,
                              fun() -> ern_node:stopped(Dir) end]]
              end,
    "" = os:cmd("mkfifo " ++ Pid),
    Refused(),
    ok = file:delete(Pid),
    Socket = ern_helpers:bound(Pid),
    Refused(),
    ok = gen_udp:close(Socket),
    ok = file:delete(Pid),
    ok = file:make_dir(Pid),
    Refused(),
    ?assert(filelib:is_dir(Pid)).

%% report §11.2, §12.5: `ern reload` and `ern stop` signal only the node that
%% holds ernest.pid, and fail where there is no file or no node holds it,
%% a living process the file names among the ways, which is sent nothing.
%% A regression test, written after the code: the file's number was signaled
%% where it named a living process, a node or not; it does not cover a node
%% whose end waits, which the nodes' tests do
signaled_test() ->
    Dir = made(),
    Pid = filename:join(Dir, "ernest.pid"),
    Host = node_host(),
    ?assertMatch(#configuration{}, peer:call(Host, ern_node, start, [Dir])),
    %% the signal 0 sends nothing, and asks whether the node lives
    ?assertEqual(ok, ern_node:signaled(Dir, 0)),
    ok = ern_node:stopped(Dir),
    ?assertEqual(Pid ++ ": no such file or directory: no node runs from the directory",
                 refusal(fun() -> ern_node:signaled(Dir, 0) end)),
    Waiting = erlang:open_port({spawn_executable, os:find_executable("cat")}, [binary]),
    %% named once it has echoed: until it first runs, the process the host
    %% forks ignores the termination, and one sent it then would not show
    %% (docs/otp_bugs.md, 22)
    true = port_command(Waiting, <<"running">>),
    ?assertEqual(<<"running">>, receive {Waiting, {data, Ran}} -> Ran end),
    {os_pid, Living} = erlang:port_info(Waiting, os_pid),
    ok = file:write_file(Pid, integer_to_list(Living) ++ "\n"),
    [?assertEqual(Pid ++ ": no node holds it: no node runs from the directory",
                  refusal(fun() -> Job(Dir) end))
     || Job <- [fun(Given) -> ern_node:signaled(Given, 1) end, fun ern_node:stopped/1]],
    %% the process lives, and reads its input still
    true = port_command(Waiting, <<"alive">>),
    ?assertEqual(<<"alive">>, receive {Waiting, {data, Echoed}} -> Echoed end),
    port_close(Waiting).

%% report §12.5: the host's measures `measures` names start with the node,
%% and none where the section is absent; they stop at the node's end, each
%% program the host runs for them ended before the host ends, a
%% regression: the host ended them as it ended, and one said so on the
%% node's standard error
measures_test() ->
    Dir = made(),
    Stopped = fun() ->
                  ok = ern_node:stop(),
                  ?assertEqual(false, lists:keymember(os_mon, 1, application:which_applications())),
                  ?assertEqual([], measure_programs())
              end,
    in_host(Dir, Stopped),
    with(Dir, #{<<"measures">> => #{<<"cpu">> => #{},
                                    <<"disk">> => #{<<"check-interval">> => 60000,
                                                    <<"almost-full">> => 0.95}}}),
    in_host(Dir, fun() ->
                     ?assert(is_pid(whereis(cpu_sup))),
                     ?assert(is_pid(whereis(disksup))),
                     ?assertEqual(undefined, whereis(memsup)),
                     ?assertEqual(60000, disksup:get_check_interval()),
                     ?assertEqual(95, disksup:get_almost_full_threshold()),
                     %% the CPU measure's program runs once the measure has
                     %% answered, which it does through the program; asked
                     %% here so that the test waits on that and not on the
                     %% host's start of it, which a loaded machine delays (a
                     %% regression: the test raced the start)
                     _ = cpu_sup:util(),
                     ?assertNotEqual([], measure_programs()),
                     Stopped()
                 end).

%% Until the host's memory measure has collected once, its program then
%% waiting for the next request: the host closes the program's port with a
%% collection under way, as it starts, and the program then says on
%% standard error that its pipe broke.
collected() ->
    _ = memsup:get_system_memory_data(),
    ok.

%% The ports of the programs the host runs for its measures.
measure_programs() ->
    Programs = filename:join(code:priv_dir(os_mon), "bin"),
    [Port || Port <- erlang:ports(), {name, Name} <- [erlang:port_info(Port, name)],
             string:find(Name, Programs) =/= nomatch].

%% report §12.5: a reload's measures take their parameters from the new file
%% and the host's defaults alone, a parameter the file before it gave and
%% the new one leaves out back at the host's default. A regression test:
%% the earlier file's parameters stayed, the application never unloaded
measures_reloaded_test() ->
    Dir = made(),
    Measures = #{memory => #{check_interval => 120000}},
    with(Dir, #{<<"measures">> => #{<<"memory">> => #{<<"check-interval">> => 120000}}}),
    in_host(Dir, fun() ->
                     ?assertEqual(120000, memsup:get_check_interval()),
                     collected(),
                     ok = ern_node:measures_changed(Dir, Measures, #{memory => #{}}),
                     ?assertEqual(60000, memsup:get_check_interval()),
                     collected()
                 end).
