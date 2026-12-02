%% What the host answers of a file held open, beyond host.erl, OTP alone.
%% erlc held.erl && erl -noshell -pa . -run held main DIR
%% DIR is a directory to write in; run it once on each file system.
-module(held).
-export([main/1]).
-include_lib("kernel/include/file.hrl").

main([Dir]) ->
    io:format("OTP ~s, ~s~n", [erlang:system_info(otp_release), Dir]),
    identity(Dir),
    entry_follows(Dir),
    large_count(Dir),
    no_size(),
    halt().

path(Dir, Name) -> filename:join(Dir, Name).

id(File) ->
    {ok, #file_info{inode = I, major_device = D}} = file:read_file_info(File, [raw]),
    {D, I}.

%% a: a replaced file's device and inode while it is held open, and after
identity(Dir) ->
    Runs = [held(Dir) || _ <- lists:seq(1, 100)],
    io:format("a. of 100 runs, a new file took the replaced file's device and inode~n"
              "   while it was held open in ~p, the path's equaled the open file's in ~p,~n"
              "   and a new file took them once it was closed in ~p~n",
              [length([1 || {true, _, _} <- Runs]), length([1 || {_, true, _} <- Runs]),
               length([1 || {_, _, true} <- Runs])]).

held(Dir) ->
    P = path(Dir, "a"), Q = path(Dir, "a2"),
    ok = file:write_file(P, <<"AAAAAAAA">>),
    {ok, F} = file:open(P, [read, raw, binary]),
    Old = id(F),
    ok = file:write_file(Q, <<"BBBBBBBB">>),
    ok = file:rename(Q, P),
    News = [begin N = path(Dir, "n" ++ integer_to_list(K)),
                  ok = file:write_file(N, <<"C">>), N end || K <- lists:seq(1, 50)],
    Taken = lists:any(fun(N) -> id(N) =:= Old end, News),
    Same = id(P) =:= Old,
    [file:delete(N) || N <- News],
    ok = file:close(F),
    After = path(Dir, "after"),
    ok = file:write_file(After, <<"D">>),
    Later = id(After) =:= Old,
    file:delete(After), file:delete(P),
    {Taken, Same, Later}.

%% b: the open file's entry after writes in place
entry_follows(Dir) ->
    P = path(Dir, "b"),
    ok = file:write_file(P, <<"AAAAAAAA">>),
    {ok, F} = file:open(P, [read, raw, binary]),
    Size = fun() -> {ok, #file_info{size = S}} = file:read_file_info(F, [raw]), S end,
    S0 = Size(),
    ok = file:write_file(P, <<"BBBB">>, [raw, append]),
    S1 = Size(),
    ok = file:write_file(P, <<"CC">>, [raw]),
    S2 = Size(),
    io:format("b. the open file's size: ~p, after an append ~p, after a shorter write in place ~p;"
              " a read at 8 then: ~p~n", [S0, S1, S2, file:pread(F, 8, 4)]),
    file:close(F), file:delete(P).

%% c: a count far past the file's end
large_count(Dir) ->
    P = path(Dir, "c"),
    ok = file:write_file(P, <<"AAAAAAAA">>),
    {ok, F} = file:open(P, [read, raw, binary]),
    io:format("c. 8 bytes read with a count of 2^34: ~p, of 2^44: ~p~n",
              [file:pread(F, 0, 1 bsl 34), file:pread(F, 0, 1 bsl 44)]),
    file:close(F), file:delete(P).

%% d: a regular file whose entry has no size
no_size() ->
    P = "/proc/cpuinfo",
    {ok, F} = file:open(P, [read, raw, binary]),
    {ok, #file_info{size = S, type = T}} = file:read_file_info(F, [raw]),
    {ok, Whole} = file:read_file(P, [raw]),
    Read = case file:pread(F, 0, 65536) of {ok, B} -> {ok, byte_size(B)}; X -> X end,
    io:format("d. ~s: type ~p, size ~p by its entry, ~p bytes read whole;"
              " position at its end: ~p; a read of 65536 at 0: ~p~n",
              [P, T, S, byte_size(Whole), file:position(F, eof), Read]),
    file:close(F).
