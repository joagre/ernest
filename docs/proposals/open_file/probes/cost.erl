%% What a file kept open costs beside a range read by its path, OTP alone.
%% erlc cost.erl && erl -noshell -pa . -run cost main DIR
%% A 20 MB file read in pieces of 64 KiB, each way 20 times, the median.
-module(cost).
-export([main/1]).
-include_lib("kernel/include/file.hrl").

-define(PIECE, 65536).
-define(SIZE, 20000000).

main([Dir]) ->
    P = filename:join(Dir, "big"),
    ok = file:write_file(P, binary:copy(<<0>>, ?SIZE)),
    Pieces = (?SIZE + ?PIECE - 1) div ?PIECE,
    io:format("~s, ~p pieces of ~p bytes~n", [Dir, Pieces, ?PIECE]),
    ByPath = median([time(fun() -> by_path(P, 0) end) || _ <- lists:seq(1, 20)]),
    Open = median([time(fun() -> open_file(P) end) || _ <- lists:seq(1, 20)]),
    Bare = median([time(fun() -> bare(P) end) || _ <- lists:seq(1, 20)]),
    io:format("by the path, a process, a stat, an open and a close each piece: ~.1f us a piece~n",
              [ByPath / Pieces]),
    io:format("through a process that holds the file open:                    ~.1f us a piece~n",
              [Open / Pieces]),
    io:format("the host's pread alone, in the process that opened:            ~.1f us a piece~n",
              [Bare / Pieces]),
    OpenClose = median([time(fun() -> F = opened(P), closed(F) end) || _ <- lists:seq(1, 200)]),
    io:format("an open and a close, the process made and ended: ~.1f us~n", [OpenClose + 0.0]),
    held(P),
    file:delete(P),
    halt().

time(F) -> {T, _} = timer:tc(F), T.
median(L) -> lists:nth((length(L) + 1) div 2, lists:sort(L)).

%% as ern_fs serves ReadRange today: a process for the request, the path's
%% entry read, the file opened, its size found, the range read, the file closed
by_path(_P, Offset) when Offset >= ?SIZE -> ok;
by_path(P, Offset) ->
    Self = self(), Ref = make_ref(),
    spawn(fun() ->
                  {ok, #file_info{type = regular}} = file:read_file_info(P, [raw]),
                  {ok, F} = file:open(P, [read, raw, binary]),
                  {ok, Size} = file:position(F, eof),
                  R = file:pread(F, Offset, min(?PIECE, Size - Offset)),
                  ok = file:close(F),
                  Self ! {Ref, R}
          end),
    receive {Ref, {ok, _}} -> by_path(P, Offset + ?PIECE) end.

%% a process that holds the file, a request and an answer each piece
opened(P) ->
    Self = self(), Ref = make_ref(),
    Pid = spawn(fun() ->
                        {ok, F} = file:open(P, [read, raw, binary]),
                        Self ! {Ref, ok},
                        serve(F)
                end),
    receive {Ref, ok} -> Pid end.

serve(F) ->
    receive
        {read, From, Ref, Offset, Count} ->
            From ! {Ref, file:pread(F, Offset, Count)},
            serve(F);
        {close, From, Ref} ->
            ok = file:close(F),
            From ! {Ref, ok}
    end.

closed(Pid) ->
    Ref = make_ref(),
    Pid ! {close, self(), Ref},
    receive {Ref, ok} -> ok end.

open_file(P) ->
    Pid = opened(P),
    pieces(Pid, 0),
    closed(Pid).

pieces(_Pid, Offset) when Offset >= ?SIZE -> ok;
pieces(Pid, Offset) ->
    Ref = make_ref(),
    Pid ! {read, self(), Ref, Offset, ?PIECE},
    receive {Ref, {ok, _}} -> pieces(Pid, Offset + ?PIECE) end.

bare(P) ->
    {ok, F} = file:open(P, [read, raw, binary]),
    bare(F, 0),
    file:close(F).

bare(_F, Offset) when Offset >= ?SIZE -> ok;
bare(F, Offset) ->
    {ok, _} = file:pread(F, Offset, ?PIECE),
    bare(F, Offset + ?PIECE).

%% what 1,000 open files hold
held(P) ->
    erlang:garbage_collect(),
    Before = erlang:memory(total),
    Pids = [opened(P) || _ <- lists:seq(1, 1000)],
    After = erlang:memory(total),
    {memory, Own} = process_info(hd(Pids), memory),
    io:format("1,000 files held open: ~p bytes each of the node's total, ~p the process's own~n",
              [(After - Before) div 1000, Own]),
    [closed(Pid) || Pid <- Pids].
