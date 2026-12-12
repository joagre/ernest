%% Report §8.2, §12.1: the process behind standard input's reference, which
%% reads standard input as UTF-8 whatever the host's locale, as lines and as
%% bytes from one stream, each request taking up where the one before it
%% stopped; the reads of an input that the terminal's keys share with it
%% (ern_tty); and the causes of a read that fails, which end a shell as
%% they end a run (by_input/1).
-module(ern_stdin).

-export([loop/1, input_not_utf8/0, input_unreadable/1, by_input/1, read_input/1, input_opened/1,
         input_taken/1, input/2]).

%% Report §8.6: each receive that can wait, by its kind (docs/code_style.md).
-receives({own_process, [loop/2, input_taken/1, first_arrival/3]}).

%% Report §12.1: Open is the input (open_input/0, or fed/1 in a test),
%% opened for a request and closed once it is answered, so that no more is
%% read than a request needs and a program slower than what writes to it
%% holds the writer back. Report §7.4, §12.1: a read that fails faults the
%% process that asked for the line or the bytes with a cause that names it,
%% and a request whose input cannot be opened, the host's table of ports
%% full, faults its asker with the host's class and reason,
%% `Fault("error:system_limit")` (§12.5), this process living on with what
%% it holds in both.
%%
%% Unread is what arrived that no read has taken, its bytes and whether
%% the end of input came after them, which the next read meets. Report
%% §12.1, §6.9: a read whose caller has ended or restarted before it is
%% answered is dropped, and what arrived for it is unread.
-spec loop(fun(() -> port() | pid())) -> no_return().
loop(Open) ->
    erlang:process_flag(trap_exit, true),
    loop(Open, {<<>>, false}).

loop(Open, Unread) ->
    receive
        {'ReadLine', Reply} ->
            loop(Open, requested(Reply, Open, Unread, fun read_line/3));
        {'Read', Reply} ->
            loop(Open, requested(Reply, Open, Unread, fun read_bytes/3));
        %% report §12.1, §6.9: a restart's word of a read answered before it
        %% came, or dropped at its caller's end
        {'$ern_left', _} ->
            loop(Open, Unread);
        {'EXIT', _, _} ->
            %% an input closed after its answer came
            loop(Open, Unread)
    end.

%% Report §12.1: a request read by Read, and what is unread after it. A
%% claim the terminal refuses faults the process that asked, and nothing
%% is read for it; report §6.9: a read whose caller has left it (is_left/1)
%% is dropped, and nothing is read for it either.
requested(Reply, Open, Unread, Read) ->
    case read_by(Reply) of
        {taken, Cause} ->
            ern_rt:refuse(Reply, Cause),
            Unread;
        ok ->
            case is_left(Reply) of
                true -> Unread;
                false -> Read(Reply, Open, Unread)
            end
    end.

%% Report §12.1, §6.9: whether the caller Reply names has left its read
%% before standard input takes it, so that the input is not opened for it:
%% its restart's word stands behind the read (ern_rt:left/3), or it has ended. The
%% caller is of this node, standard input's address being private to Io,
%% whose functions read it where they run.
is_left(Reply) ->
    receive
        {'$ern_left', Reply} -> true
    after 0 ->
        not erlang:is_process_alive(ern_rt:reply_process(Reply))
    end.

%% Report §11.2, §12.1: a read asked by the process Reply names, the one a
%% process of the runtime's own acts for among them, ok where it may read:
%% one kept from the terminal (ern_rt:is_kept_from_terminal/1) is refused with
%% ern_rt:shell_holds/0, and claims nothing, and the first read claims the
%% terminal as lines (ern_rt:own_terminal/1).
read_by(Reply) ->
    case ern_rt:is_kept_from_terminal(ern_rt:reply_process(Reply)) of
        true -> {taken, ern_rt:shell_holds()};
        false -> ern_rt:own_terminal(lines)
    end.

%% Report §12.1: the next line answered, a source while it is read, and
%% what is unread after it; report §6.9: a read dropped answers nothing.
read_line(Reply, Open, Unread) ->
    ern_rt:source_begin(),
    Rest = case line(Reply, Open, Unread, 0) of
               {eof, Left} -> ern_rt:answer(Reply, 'None'), Left;
               {{line, Line}, Left} -> answer_line(Reply, without_return(Line)), Left;
               {{last, Line}, Left} -> answer_line(Reply, Line), Left;
               {{error, Error}, Left} -> ern_rt:refuse(Reply, unreadable(Error)), Left;
               {limited, Left} -> refused_limited(Reply), Left;
               {dropped, Left} -> Left
           end,
    ern_rt:source_end(),
    Rest.

%% Report §12.1: the bytes that have arrived answered, a source while they
%% are read, and what is unread after them: none, or the end that came
%% after them. Report §6.9: a read dropped leaves what arrived for it
%% unread.
read_bytes(Reply, Open, Unread) ->
    ern_rt:source_begin(),
    Rest = case Unread of
               {<<>>, false} -> bytes(Reply, watched_input(Reply, Open));
               {<<>>, true} -> ern_rt:answer(Reply, 'None'), {<<>>, false};
               {Buffer, Ended} -> ern_rt:answer(Reply, {'Some', Buffer}), {<<>>, Ended}
           end,
    ern_rt:source_end(),
    Rest.

%% Report §7.4, §12.5: a read whose input the host's full table of ports
%% kept from being opened, its asker faulted.
refused_limited(Reply) ->
    ern_rt:refuse(Reply, ern_rt:host_cause(error, system_limit)).

%% The next line, for the read Reply names, and what is unread after it:
%% the bytes before the first line feed at or after Offset, reading more
%% while there is none and the end has not come. A last line without a
%% line feed is a line, `last`, which meets the end.
line(Reply, Open, {Buffer, Ended}, Offset) ->
    case binary:match(Buffer, <<"\n">>, [{scope, {Offset, byte_size(Buffer) - Offset}}]) of
        {Index, 1} ->
            <<Line:Index/binary, $\n, Rest/binary>> = Buffer,
            {{line, Line}, {Rest, Ended}};
        nomatch when Ended, Buffer =:= <<>> ->
            {eof, {<<>>, false}};
        nomatch when Ended ->
            {{last, Buffer}, {<<>>, false}};
        nomatch ->
            case watched_input(Reply, Open) of
                {arrived, Bytes, Ended1} ->
                    line(Reply, Open, {<<Buffer/binary, Bytes/binary>>, Ended1}, byte_size(Buffer));
                {dropped, Bytes, Ended1} ->
                    {dropped, {<<Buffer/binary, Bytes/binary>>, Ended1}};
                {error, Error} ->
                    {{error, Error}, {Buffer, false}};
                limited ->
                    {limited, {Buffer, false}}
            end
    end.

%% Report §12.1: a line that a line feed ended, without one carriage return
%% before the line feed; a last line keeps its own.
without_return(Line) ->
    case Line of
        <<Head:(byte_size(Line) - 1)/binary, $\r>> -> Head;
        _ -> Line
    end.

%% Report §12.1: the line, or the fault of the process that asked,
%% when it is not UTF-8.
answer_line(Reply, Text) ->
    case ern_fs:is_utf8(Text) of
        true -> ern_rt:answer(Reply, {'Some', Text});
        false -> ern_rt:refuse(Reply, not_utf8())
    end.

%% Report §12.1: what has arrived, at least one byte, or None at the end,
%% and what is unread after it; report §6.9: a read dropped leaves what
%% arrived for it unread, and answers nothing.
bytes(Reply, {arrived, <<>>, true}) -> ern_rt:answer(Reply, 'None'), {<<>>, false};
bytes(Reply, {arrived, Bytes, Ended}) -> ern_rt:answer(Reply, {'Some', Bytes}), {<<>>, Ended};
bytes(_Reply, {dropped, Bytes, Ended}) -> {Bytes, Ended};
bytes(Reply, {error, Error}) -> ern_rt:refuse(Reply, unreadable(Error)), {<<>>, false};
bytes(Reply, limited) -> refused_limited(Reply), {<<>>, false}.

%% Report §12.1: the cause of a read of standard input that
%% failed, Error the host's reason.
unreadable(Error) ->
    <<(unreadable())/binary, (ern_rt:host_term(Error))/binary>>.

unreadable() ->
    <<"the standard input could not be read: ">>.

not_utf8() ->
    <<"the standard input is not UTF-8">>.

%% Report §7.3, §12.1: a system process ends the program with a fault of
%% the entry process, the runner's to report; none where no run is in
%% progress, which the keys' reader can meet (ern_rt:terminal_gone/0).
end_with_fault(Cause) ->
    ern_rt:told_runner(fault, Cause).

%% Report §12.1, §7.4: keys that are not UTF-8 end the program with the
%% fault of its entry process, since no process asked for them.
-spec input_not_utf8() -> ok | none.
input_not_utf8() ->
    end_with_fault(not_utf8()).

%% Report §12.1, §7.4: keys whose input cannot be opened, the host's table
%% of ports full, end the program with the fault of its entry process,
%% Error the host's reason, `system_limit` (read_input/1), since no process
%% asked for them.
-spec input_unreadable(term()) -> ok | none.
input_unreadable(Error) ->
    end_with_fault(unreadable(Error)).

%% Report §12.1, §11.8: whether a fault's cause is one of standard input's,
%% which ends a shell as it ends a run, by its input and not by a defect.
-spec by_input(binary()) -> boolean().
by_input(Cause) ->
    Prefix = unreadable(),
    case Cause of
        <<Prefix:(byte_size(Prefix))/binary, _/binary>> -> true;
        _ -> Cause =:= not_utf8()
    end.

%% The input as it arrives, for one request: at least one byte, eof, or
%% {error, Error}. The input is open from the request to its first answer,
%% and what arrived with that answer is taken with it. An exit from a link
%% other than the input's own is the end of the process that reads. Report
%% §7.4, §12.5: `limited` where the host's table of ports, or of processes
%% for a test's input, is full, so that the input cannot be opened.
-spec read_input(fun(() -> port() | pid())) ->
          {data, binary()} | eof | {error, term()} | limited.
read_input(Open) ->
    case input_opened(Open) of
        limited -> limited;
        Input -> input_taken(Input)
    end.

%% The input opened for one request, which the keys' reader opens before
%% the terminal's mode is set (ern_tty:claimed/2), or `limited`.
-spec input_opened(fun(() -> port() | pid())) -> port() | pid() | limited.
input_opened(Open) ->
    try Open() catch error:system_limit -> limited end.

%% What arrived on an input opened for one request, as read_input/1
%% answers it, the input closed.
-spec input_taken(port() | pid()) -> {data, binary()} | eof | {error, term()}.
input_taken(Input) ->
    First = receive
                {Input, {data, Bytes}} -> {data, Bytes};
                {Input, eof} -> eof;
                {Input, {error, Error}} -> {error, Error};
                {'EXIT', Input, Error} -> {error, Error};
                {'EXIT', _, ExitReason} -> close_input(Input), exit(ExitReason)
            end,
    close_input(Input),
    case First of
        {data, Head} -> {data, arrived(Input, Head)};
        _ -> First
    end.

arrived(Input, Acc) ->
    receive
        {Input, {data, Bytes}} -> arrived(Input, <<Acc/binary, Bytes/binary>>)
    after 0 ->
        Acc
    end.

%% Report §12.1, §6.9: what arrived on the input, opened for one read of
%% the caller Reply names, as read_input/1 answers it but for the end that
%% came after the bytes, which is taken with them, {arrived, Bytes, Ended},
%% an end alone being no bytes; or the read dropped, where the caller's end
%% or its restart's word (ern_rt:left/3) comes first, {dropped, Bytes, Ended}, what
%% the input delivered before it closed taken for the next read. The
%% caller is watched while the input is open, and the watch goes with its
%% messages, so that neither stays in this process's mailbox.
watched_input(Reply, Open) ->
    case input_opened(Open) of
        limited ->
            limited;
        Input ->
            MonitorRef = erlang:monitor(process, ern_rt:reply_process(Reply)),
            Taken = first_arrival(Input, Reply, MonitorRef),
            erlang:demonitor(MonitorRef, [flush]),
            Taken
    end.

first_arrival(Input, Reply, MonitorRef) ->
    receive
        {Input, {data, Bytes}} -> input_closed(Input, arrived, Bytes);
        {Input, eof} -> close_input(Input), {arrived, <<>>, true};
        {Input, {error, Error}} -> close_input(Input), {error, Error};
        {'EXIT', Input, Error} -> close_input(Input), {error, Error};
        {'EXIT', _, ExitReason} -> close_input(Input), exit(ExitReason);
        {'DOWN', MonitorRef, process, _, _} -> input_closed(Input, dropped, <<>>);
        {'$ern_left', Reply} -> input_closed(Input, dropped, <<>>)
    end.

%% What the input delivered after Acc before it closed, taken: its bytes,
%% and whether its end came after them; How is whether they are the read's
%% or the next read's.
input_closed(Input, How, Acc) ->
    close_input(Input),
    still_arrived(Input, How, Acc).

still_arrived(Input, How, Acc) ->
    receive
        {Input, {data, Bytes}} -> still_arrived(Input, How, <<Acc/binary, Bytes/binary>>);
        {Input, eof} -> {How, Acc, true}
    after 0 ->
        {How, Acc, false}
    end.

close_input(Input) when is_port(Input) ->
    erlang:unlink(Input),
    try erlang:port_close(Input) catch error:badarg -> true end,
    flush_exit(Input);
close_input(Input) ->
    erlang:unlink(Input),
    exit(Input, kill),
    flush_exit(Input).

flush_exit(Input) ->
    receive {'EXIT', Input, _} -> ok after 0 -> ok end.

%% Report §12.1: the input standard input or the terminal's keys read, Key
%% naming which: a test's, which the run's options give (fed/1), or the
%% host's standard input.
-spec input(stdin | keys, map()) -> fun(() -> port() | pid()).
input(Key, Options) ->
    case maps:find(Key, Options) of
        {ok, Next} -> fed(Next);
        error -> fun open_input/0
    end.

%% The host's standard input, a port on its descriptor. `bin/ern` starts
%% the host with -noinput, so that the descriptor is the runtime's alone.
%% Report §12.1: on a directory or a descriptor open for writing alone the
%% host's port sends nothing, and a read waits without end
%% (docs/otp_bugs.md, 39).
open_input() ->
    erlang:open_port({fd, 0, 1}, [in, binary, eof, stream]).

%% A test's input: Next is called once for each opening and answers what
%% arrives then, characters, bytes as they are, eof, or {error, Error}.
fed(Next) ->
    fun() ->
        Owner = erlang:self(),
        erlang:spawn_link(fun() -> Owner ! {erlang:self(), fed_message(Next())} end)
    end.

fed_message(eof) -> eof;
fed_message({error, Error}) -> {error, Error};
fed_message(Bytes) when is_binary(Bytes) -> {data, Bytes};
fed_message(Chars) -> {data, unicode:characters_to_binary(Chars)}.
