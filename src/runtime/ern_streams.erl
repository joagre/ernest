%% Report §8.2, §12.1, Appendix E.24: the processes behind standard
%% output's and standard error's references, and Test.capture's collector.
%% A stream gives a program's write to the last capture of its writer's
%% chain where one runs, or else to its session's screen where there is
%% one, before it writes the bytes itself (is_taken/3); a collector writes
%% back through the streams what no capture collected. The captures and
%% the collectors are tables of their own, which ern_rt makes and deletes
%% with a launch's other tables, and which this module alone reads and
%% writes (ern_rt.hrl).
-module(ern_streams).

-export([loop/2, capture_writes/0, captured/1, log_stamp/0, captures_ended/1,
         wait_for_collectors/0]).

-include_lib("runtime/include/ern_rt.hrl").

%% Report §8.6: each receive that can wait, by its kind (docs/code_style.md).
-receives({foreign_wait, [captures_ended/1]}).
-receives({answered_at_once, [captured/1]}).
-receives({own_process, [write_loop/2, stream_loop/2, is_captured/3, dropping/0, collect/3,
                         written_back/3, wait_for_collectors/0]}).

%% Report §12.1: stdout and stderr each write what they receive, as bytes,
%% through the function a run was given, or to a file descriptor through a
%% port of their own, which says when the stream can no longer be written:
%% the program then ends (§8.6), and the stream's process with it. A
%% program's write, Io.OutMsg's Write(bytes, reply), is answered once the
%% bytes are taken, the port holding this process while it is busy, so that
%% the writer waits while the stream is behind; the runtime's own lines, a
%% fault's report and a test's, are bytes alone.
%%
%% The port is busy while it holds a byte it has not written, its limits
%% one byte, and the host holds a writer to a busy port until it is not, so
%% that a write waits until the stream has taken everything before it, and
%% a write of nothing returns once the port has written all it was given
%% (drained/1).
%%
%% Report §8.6, §11: a stream that is stopped writes out what its port holds
%% before it ends, as a flush does, since the job's halt flushes no port: a
%% line the stream took the moment before the stop, one said later or a
%% checker's, is written before the job ends. A stream found gone there
%% changes nothing, the end's outcome being decided.
%%
%% Report §12.1, §11.2: on a node a shell is attached to, a program's write
%% by a process of a session's, or by a process of the runtime's own that
%% acts for one, whom its reply names, goes through the sink of that
%% session's screen instead, answered once the sink has taken it
%% (ern_rt:screen_of/1); the runtime's own lines, which name no writer, are
%% the node's.
-spec loop(fun((binary()) -> term()) | {fd, non_neg_integer()}, stdout | stderr) -> ok.
loop({fd, Fd}, Name) ->
    process_flag(trap_exit, true),
    stream_loop(erlang:open_port({fd, 0, Fd}, [out, binary, {busy_limits_port, {1, 1}}]), Name);
loop(Write, Name) ->
    write_loop(Write, Name).

write_loop(Write, Name) ->
    receive
        {flush, From, Ref} ->
            From ! {Ref, flushed},
            write_loop(Write, Name);
        stop ->
            ok;
        {'Write', Bytes, Reply} ->
            case is_taken(ern_rt:reply_process(Reply), Name, Bytes) of
                false -> Write(Bytes);
                true -> ok
            end,
            ern_rt:answer(Reply, 'Unit'),
            write_loop(Write, Name);
        Bytes when is_binary(Bytes) ->
            Write(Bytes),
            write_loop(Write, Name)
    end.

stream_loop(Stream, Name) ->
    receive
        stop ->
            _ = drained(Stream),
            ok;
        {flush, From, Ref} ->
            case drained(Stream) of
                ok ->
                    From ! {Ref, flushed},
                    stream_loop(Stream, Name);
                gone ->
                    %% report §8.6: the flush is told, so that it neither
                    %% waits nor takes what was lost for written
                    From ! {Ref, gone},
                    gone(Name)
            end;
        {'Write', Bytes, Reply} ->
            case is_taken(ern_rt:reply_process(Reply), Name, Bytes) of
                false ->
                    case written(Stream, Bytes) of
                        ok -> ern_rt:answer(Reply, 'Unit'), stream_loop(Stream, Name);
                        gone -> gone(Name)
                    end;
                true ->
                    ern_rt:answer(Reply, 'Unit'),
                    stream_loop(Stream, Name)
            end;
        Bytes when is_binary(Bytes) ->
            case written(Stream, Bytes) of
                ok -> stream_loop(Stream, Name);
                gone -> gone(Name)
            end;
        {'EXIT', Stream, _} ->
            gone(Name)
    end.

%% Report Appendix E.24, §12.1, §11.2: a program's write taken by the last
%% capture of its writer's chain, or else by the sink of its session's
%% screen, and false where neither is there and the stream writes it. A
%% capture is given the bytes and answers once it holds them, so that the
%% write returns only then; one that has ended meanwhile takes nothing, and
%% the write goes where it would have gone without it. The writer's row is
%% read once, for its root, which heads its chain and holds its screen.
is_taken(Writer, Name, Bytes) ->
    Root = ern_rt:root_of(Writer),
    case is_captured(chain_head(Writer, Root), Name, Bytes) of
        true ->
            true;
        false ->
            case ern_rt:root_screen(Root) of
                none -> false;
                Sink -> Sink(Bytes), true
            end
    end.

%% Whether the last capture of the chain Head heads took the bytes.
is_captured(Head, Name, Bytes) ->
    case capture_of(Head) of
        {_, Collector, _} = Capture ->
            Alias = erlang:monitor(process, Collector, [{alias, demonitor}]),
            Collector ! {written, Alias, Name, Bytes},
            receive
                {Alias, taken} ->
                    erlang:demonitor(Alias, [flush]),
                    true;
                {'DOWN', Alias, process, _, _} ->
                    _ = ets:delete_object(?CAPTURES, Capture),
                    is_captured(Head, Name, Bytes)
            end;
        none ->
            false
    end.

written(Stream, Bytes) ->
    try erlang:port_command(Stream, Bytes) of
        true -> ok
    catch
        error:badarg -> gone
    end.

%% What the port was given is written, or the stream has gone: a write of
%% nothing returns once the port is not busy, which it is while it holds
%% anything (loop/2), and fails where the port has ended.
drained(Stream) ->
    written(Stream, <<>>).

gone(Name) ->
    _ = ern_rt:told_runner(gone, Name),
    dropping().

%% Report §11: a stream that has gone writes nothing more, and the program
%% ends at once. Until it has, what is written to the stream is dropped and
%% its writer goes on, so that no writer faults for a stream that ended.
dropping() ->
    receive
        stop -> ok;
        {flush, From, Ref} -> From ! {Ref, gone}, dropping();
        {'Write', _, Reply} -> ern_rt:answer(Reply, 'Unit'), dropping();
        _ -> dropping()
    end.

%% Report Appendix E.24: what the caller's chain writes taken from now on by
%% a collector, a process of the runtime's own and of no chain's, so that no
%% kill of the chain's ends it before its capture does. The collector
%% watches the caller, and where the caller ends or restarts before its
%% capture ends, it lets the chain's writes go and writes what it took where
%% it would have gone: through the streams again as the head of the
%% chain's, which the chain's earlier capture or its session's screen then
%% takes. The run's end waits for the collector (wait_for_collectors/0), so
%% that what it writes back is not lost to the streams' stop.
-spec capture_writes() -> {'Writes', pid()}.
capture_writes() ->
    Caller = erlang:self(),
    Key = {chain_head(Caller), erlang:unique_integer([monotonic])},
    Collector = erlang:spawn(fun() -> collect(erlang:monitor(process, Caller), Key, []) end),
    true = ets:insert(?COLLECTORS, {Collector}),
    true = ets:insert(?CAPTURES, {Key, Collector, Caller}),
    {'Writes', Collector}.

%% Report Appendix E.24: the capture ended, and what its collector took, by
%% stream, in the order it was written. Report §7.4: a collector that has
%% ended without answering, which foreign code can kill, is the runtime's
%% own failure, which faults the caller.
-spec captured({'Writes', pid()}) -> {'Captured', binary(), binary()}.
captured({'Writes', Collector}) ->
    Alias = erlang:monitor(process, Collector, [{alias, demonitor}]),
    Collector ! {collect, Alias},
    receive
        {Alias, Captured} ->
            erlang:demonitor(Alias, [flush]),
            Captured;
        {'DOWN', Alias, process, _, _} ->
            ern_rt:fault(<<"the capture's collector has ended">>)
    end.

%% Report Appendix E.1, E.24, §11.2: what a line of `Io.log` begins with:
%% the time now where the job's own lines carry one and no capture of the
%% caller's chain runs, and nothing otherwise, so that a captured line is
%% one text wherever standard error goes. The caller is the process its
%% write's reply names (ern_rt:current/0), whose chain the stream reads.
%%
%% The check is made here and the stream finds the capture again as it
%% writes (is_taken/3). For the caller that began the capture the two
%% agree: the capture ends by the caller's own act, or at its end or
%% restart, after which the line goes where it would have gone as the
%% capture took it; for another process of the chain, a capture begun or
%% ended between them is a race of which capture takes the line anyway.
-spec log_stamp() -> binary().
log_stamp() ->
    Stamped = ern_job_line:is_stamped() andalso capture_of(chain_head(ern_rt:current())) =:= none,
    iolist_to_binary(ern_job_line:stamp(Stamped)).

collect(Monitor, Key, Taken) ->
    receive
        {written, Alias, Name, Bytes} ->
            Alias ! {Alias, taken},
            collect(Monitor, Key, [{Name, Bytes} | Taken]);
        {collect, Alias} ->
            true = ets:delete(?CAPTURES, Key),
            Alias ! {Alias, {'Captured', taken(stdout, Taken), taken(stderr, Taken)}},
            true = ets:delete(?COLLECTORS, erlang:self());
        {'DOWN', Monitor, process, _, _} ->
            uncollected(Key, Taken);
        %% report §6.9: the caller restarts, which ends the captures its run
        %% began as its end does (captures_ended/1)
        restarted ->
            uncollected(Key, Taken);
        %% report §8.6: the run ends, which stops its streams once every
        %% collector has ended (wait_for_collectors/0)
        ending ->
            uncollected(Key, Taken)
    end.

%% The chain's writes let go, and what the collector took, which no capture
%% collected, written where it would have gone, the collector's last act.
uncollected({Head, _} = Key, Taken) ->
    true = ets:delete(?CAPTURES, Key),
    written_back(Head, lists:reverse(Taken)),
    true = ets:delete(?COLLECTORS, erlang:self()).

%% Report Appendix E.24, §6.9: a restart of a capture's caller ends the
%% captures its run began, those begun after Begun, as the caller's end
%% does: the fault, or the ask, that restarts the run has left each before
%% it could collect what it took. A capture begun before the run, around a
%% restarting function the caller calls, stands. Each collector is told,
%% the one begun last first, so that what it took is written into the
%% capture begun before it, and waited for, so that the old run's writes
%% come before the new run's.
-spec captures_ended(integer()) -> ok.
captures_ended(Begun) ->
    Self = erlang:self(),
    Head = chain_head(Self),
    Ended = [{{{Head, '$2'}, '$1', Self}, [{'>', '$2', Begun}], ['$1']}],
    Collectors = try ets:select(?CAPTURES, Ended)
                 catch error:badarg -> []
                 end,
    %% report §8.6: a collector writes back through the streams, which the
    %% look cannot see deliver, so the wait is under the FOREIGN key. Its
    %% one caller, the restart (ern_rt:fresh_run/2), holds the key already,
    %% and the wait enters it again since the style test holds a wait's
    %% key to the wait's own module (ern_style_tests:receives_test/0)
    ern_rt:entered_foreign(),
    try
        lists:foreach(fun(Collector) ->
                          MonitorRef = erlang:monitor(process, Collector),
                          Collector ! restarted,
                          receive {'DOWN', MonitorRef, process, _, _} -> ok end
                      end, lists:reverse(Collectors))
    after
        ern_rt:left_foreign()
    end.

taken(Name, Taken) ->
    iolist_to_binary(lists:reverse([Bytes || {Stream, Bytes} <- Taken, Stream =:= Name])).

%% What a collector took written again, each piece answered before the
%% next goes; a write a stream gave it meanwhile, which it began before
%% the capture ended, is taken and written after them, since the stream
%% waits on the collector as the collector waits on the stream. A stream
%% whose process has ended takes nothing more, and the rest goes with it,
%% so that the run's end, which waits for the collector, is not held
%% (ern_rt:sink_flushed/1).
written_back(_Head, []) ->
    ok;
written_back(Head, [{Name, Bytes} | Rest]) ->
    Stream = ern_rt:system_process(Name),
    Alias = erlang:monitor(process, Stream, [{alias, demonitor}]),
    Stream ! {'Write', Bytes, {Alias, Head}},
    written_back(Head, Alias, Rest).

written_back(Head, Alias, Rest) ->
    receive
        {Alias, answered, _} ->
            erlang:demonitor(Alias, [flush]),
            written_back(Head, Rest);
        {'DOWN', Alias, process, _, _} ->
            ok;
        {written, Taker, Name, Bytes} ->
            Taker ! {Taker, taken},
            written_back(Head, Alias, Rest ++ [{Name, Bytes}])
    end.

%% Report Appendix E.24: the row of the last capture that runs of the chain
%% Head heads, or none: the chain's keys sort before {Head, []}, since a
%% number sorts before a list, the last just before it. A row its collector
%% deleted between the two reads leaves the one before it the last.
capture_of(Head) ->
    try ets:prev(?CAPTURES, {Head, []}) of
        {Head, _} = Key ->
            case ets:lookup(?CAPTURES, Key) of
                [Capture] -> Capture;
                [] -> capture_of(Head)
            end;
        _ ->
            none
    catch
        error:badarg -> none
    end.

%% The head of Pid's chain, or Pid where the runtime did not start it.
chain_head(Pid) ->
    chain_head(Pid, ern_rt:root_of(Pid)).

%% The same, of Pid whose root is Root.
chain_head(Pid, none) -> Pid;
chain_head(_Pid, Root) -> Root.

%% Report Appendix E.24, §8.6: each collector that has not ended told that
%% the run ends, and waited for. It writes back what it took, as at its
%% caller's end, through the streams, which run until the end stops them
%% (collect/3). Its caller may outlive the run's processes: a process kept
%% for an adapted address a peer sends to runs the address's function,
%% its target's end does not end it, and it ends only as the reaper is
%% stopped, after the streams (ern_rt:kept/1).
-spec wait_for_collectors() -> ok.
wait_for_collectors() ->
    lists:foreach(fun({Collector}) ->
                      MonitorRef = erlang:monitor(process, Collector),
                      Collector ! ending,
                      receive {'DOWN', MonitorRef, process, _, _} -> ok end
                  end, ets:tab2list(?COLLECTORS)).
