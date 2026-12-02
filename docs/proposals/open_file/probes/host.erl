%% What the host gives of a file kept open, OTP alone.
%% erlc host.erl && erl -noshell -pa . -run host main DIR
%% DIR is a directory to write in; run it once on each file system.
-module(host).
-export([main/1]).
-include_lib("kernel/include/file.hrl").

main([Dir]) ->
    io:format("OTP ~s, ~s~n", [erlang:system_info(otp_release), Dir]),
    other_process(Dir),
    owner_dies(Dir),
    handle_info(Dir),
    renamed_over(Dir),
    removed(Dir),
    written_in_place(Dir),
    inode_again(Dir),
    halt().

path(Dir, Name) -> filename:join(Dir, Name).

fds(Path) ->
    {ok, Names} = file:list_dir("/proc/self/fd"),
    length([N || N <- Names,
                 file:read_link("/proc/self/fd/" ++ N) =:= {ok, Path}]).

%% a: a raw file read by a process that did not open it
other_process(Dir) ->
    P = path(Dir, "a"),
    ok = file:write_file(P, <<"AAAAAAAA">>),
    {ok, F} = file:open(P, [read, raw, binary]),
    Self = self(),
    spawn(fun() -> Self ! {other, try file:pread(F, 0, 4) catch error:E -> {error_raised, E} end} end),
    receive {other, R} -> io:format("a. pread by another process: ~p~n", [R]) end,
    io:format("a. pread by the opener: ~p~n", [file:pread(F, 0, 4)]),
    file:close(F).

%% b: the opener dies with the file open
owner_dies(Dir) ->
    P = path(Dir, "b"),
    ok = file:write_file(P, <<"BBBBBBBB">>),
    Self = self(),
    Pid = spawn(fun() -> {ok, _F} = file:open(P, [read, raw, binary]),
                         Self ! opened, receive never -> ok end end),
    receive opened -> ok end,
    Before = fds(P),
    Ref = monitor(process, Pid),
    exit(Pid, kill),
    receive {'DOWN', Ref, _, _, _} -> ok end,
    At = fds(P),
    timer:sleep(100),
    io:format("b. descriptors on the file: ~p open, ~p as its opener's death is told, ~p 100 ms on~n",
              [Before, At, fds(P)]).

%% c: the entry of an open file
handle_info(Dir) ->
    P = path(Dir, "c"),
    ok = file:write_file(P, <<"CCCCCCCC">>),
    {ok, F} = file:open(P, [read, raw, binary]),
    R = file:read_file_info(F, [raw, {time, posix}]),
    io:format("c. file:read_file_info of the open file: ~p~n",
              [case R of {ok, #file_info{size = S, type = T, inode = I}} -> {ok, S, T, I}; X -> X end]),
    file:close(F).

%% d: another file renamed over the open one
renamed_over(Dir) ->
    P = path(Dir, "d"), Q = path(Dir, "d2"),
    ok = file:write_file(P, <<"AAAAAAAA">>),
    ok = file:write_file(Q, <<"BBBBBBBBBBBB">>),
    {ok, F} = file:open(P, [read, raw, binary]),
    First = file:pread(F, 0, 4),
    ok = file:rename(Q, P),
    Second = file:pread(F, 4, 4),
    {ok, #file_info{size = Size}} = file:read_file_info(F, [raw]),
    {ok, #file_info{size = PathSize}} = file:read_file_info(P, [raw]),
    io:format("d. renamed over: ~p then ~p, size by the open file ~p, by the path ~p~n",
              [First, Second, Size, PathSize]),
    file:close(F).

%% e: the open file removed
removed(Dir) ->
    P = path(Dir, "e"),
    ok = file:write_file(P, <<"AAAAAAAA">>),
    {ok, F} = file:open(P, [read, raw, binary]),
    ok = file:delete(P),
    io:format("e. removed: ~p, its entry ~p~n",
              [file:pread(F, 4, 4),
               case file:read_file_info(F, [raw]) of
                   {ok, #file_info{size = S, links = L}} -> {size, S, links, L}; X -> X end]),
    file:close(F).

%% f: the open file written in place by its path
written_in_place(Dir) ->
    P = path(Dir, "f"),
    ok = file:write_file(P, <<"AAAAAAAA">>),
    {ok, F} = file:open(P, [read, raw, binary]),
    First = file:pread(F, 0, 4),
    ok = file:write_file(P, <<"BBBBBB">>, [raw]),
    io:format("f. written in place: ~p then ~p then ~p~n",
              [First, file:pread(F, 4, 4), file:pread(F, 6, 4)]),
    file:close(F).

inode(P) -> {ok, #file_info{inode = I, major_device = D}} = file:read_file_info(P, [raw]), {D, I}.

%% g: a file's device and inode, after the file is gone
inode_again(Dir) ->
    Again = lists:sum([again(Dir) || _ <- lists:seq(1, 100)]),
    io:format("g. a new file took the replaced file's device and inode in ~p of 100~n", [Again]).

again(Dir) ->
    P = path(Dir, "g"), Q = path(Dir, "g2"), R = path(Dir, "g3"),
    ok = file:write_file(P, <<"AAAAAAAA">>),
    Old = inode(P),
    ok = file:write_file(Q, <<"BBBBBBBB">>),
    ok = file:rename(Q, P),
    ok = file:write_file(R, <<"CCCCCCCC">>),
    New = inode(R),
    file:delete(P), file:delete(R),
    case New of Old -> 1; _ -> 0 end.
