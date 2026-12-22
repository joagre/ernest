%% The shim behind Io.show (report Appendix E.1): the value is written by
%% the descriptor of its type at the call, which the compiler passes, and
%% by the runtime's representation where the call has no type to give. And
%% Io.Error for a reason of the host's, which the system modules answer,
%% the one mapping of the host's errors to it.
-module(ern_io).

-export([show/1, show/2, host_error/2, helper_error/1, helper_error/2, helper_reason/1,
         path_error/2, other/2, folded/1, limited/0]).

-spec show(term()) -> binary().
show(Value) -> show(Value, any).

-spec show(term(), ern_descriptor:descriptor()) -> binary().
show(Value, Descriptor) -> ern_show:show(Descriptor, Value).

%% Report Appendix E.1: Io.Error for a reason of the host's, the constructor
%% that names it, or Other.
-spec host_error(term(), fun((atom()) -> string())) -> term().
host_error(enoent, _) -> 'NotFound';
%% Report Appendix E.17, E.23: a path through what is no directory, or
%% through a loop of links, leads to nothing; a name longer than the host
%% holds names nothing, as one with U+0000 does.
host_error(enotdir, _) -> 'NotFound';
host_error(eloop, _) -> 'NotFound';
host_error(enametoolong, _) -> 'Invalid';
host_error(eacces, _) -> 'Denied';
host_error(eperm, _) -> 'Denied';
host_error(econnrefused, _) -> 'Refused';
host_error(eexist, _) -> 'Exists';
%% an argument the host cannot take, a time it cannot hold among them, by
%% Erlang's word or the kernel's
host_error(badarg, _) -> 'Invalid';
host_error(einval, _) -> 'Invalid';
host_error(Error, Describe) -> other(Error, Describe).

%% Report Appendix E.1: Io.Error for an error the runtime's helper names,
%% by Erlang's name for it, described as the file module's errors are, and
%% by the host's own words where Erlang has no name. A name is one of the
%% helper's table (c_src/ern_exec.c, posix_name), which bounds the atoms
%% made of them; the host's words have a space or a capital, and are its
%% description, on one line (folded/1).
-spec helper_error(binary()) -> term().
helper_error(Name) ->
    helper_error(Name, fun host_error/2).

%% The same, Io.Error for Erlang's name given by Mapped, host_error/2 or
%% other/2, with the file module's descriptions.
-spec helper_error(binary(), fun((atom(), fun((atom()) -> string())) -> term())) -> term().
helper_error(Name, Mapped) ->
    case helper_reason(Name) of
        Error when is_atom(Error) -> Mapped(Error, fun file:format_error/1);
        Words -> {'Other', folded(Words)}
    end.

%% The reason an error the helper names stands for: Erlang's name for it,
%% or the host's own words where Erlang has none (above).
-spec helper_reason(binary()) -> atom() | binary().
helper_reason(Name) ->
    case is_posix_name(Name) of
        true -> binary_to_atom(Name);
        false -> Name
    end.

is_posix_name(<<$e, Rest/binary>>) when Rest =/= <<>> ->
    lists:all(fun(Char) -> (Char >= $a andalso Char =< $z) orelse (Char >= $0 andalso Char =< $9)
              end, binary_to_list(Rest));
is_posix_name(_) ->
    false.

%% Report Appendix E.1, E.18, E.23: a file or a directory a primitive could
%% not use beside its own work, Other(text), the path and what is wrong on
%% one line, Io.errorText of the Io.Error, `cert.pem: permission denied`,
%% so that it is told from the primitive's own answer. A constructor's
%% words are the library's, its compiled Io.errorText's
%% (ern_code:function/2), whose unit a run loads at its start
%% (ern_rt:stdlib_modules/0), so that the call opens no file at the limit
%% of open files (report §12); an Other's are its text, as Io.errorText
%% answers.
-spec path_error(unicode:chardata(), atom() | {'Other', unicode:chardata()}) ->
          {'Other', binary()}.
path_error(Path, {'Other', Text}) ->
    {'Other', unicode:characters_to_binary([Path, ": ", Text])};
path_error(Path, Error) when is_atom(Error) ->
    {Function, 1} = ern_code:function('ern@io', ['Io', errorText]),
    {'Other', unicode:characters_to_binary([Path, ": ", 'ern@io':Function(Error)])}.

%% Report Appendix E.1: Io.Error's Other for a reason of the host's that no
%% constructor names. It is the host's description, which Describe, the
%% module's format_error, gives for a POSIX code, "address already in use",
%% on one line (folded/1); and the reason as the host prints it where there
%% is none, which stands on one line already (report §11.2).
-spec other(term(), fun((atom()) -> string())) -> {'Other', binary()}.
other(Error, Describe) when is_atom(Error) ->
    case Describe(Error) of
        "unknown POSIX error" ++ _ -> printed(Error);
        Text -> {'Other', folded(unicode:characters_to_binary(Text))}
    end;
other(Error, _) ->
    printed(Error).

%% Report Appendix E.1: the host's description on one line, a run of
%% ASCII white space that holds a line feed one space, read as bytes: the
%% lines between its line feeds, each trimmed of that white space where it
%% meets another, those it leaves empty between two dropped, joined by a
%% space.
-spec folded(binary()) -> binary().
folded(Text) ->
    case binary:split(Text, <<"\n">>, [global]) of
        [Line] ->
            Line;
        [First | Rest] ->
            [Last | Between] = lists:reverse(Rest),
            Kept = [Line || Line <- [leading(trailing(Part)) || Part <- lists:reverse(Between)],
                            Line =/= <<>>],
            iolist_to_binary(lists:join(<<" ">>, [trailing(First)] ++ Kept ++ [leading(Last)]))
    end.

%% A line without the ASCII white space before its first other byte, and
%% without that after its last (folded/1).
leading(<<Byte, Rest/binary>> = Line) ->
    case is_space(Byte) of
        true -> leading(Rest);
        false -> Line
    end;
leading(<<>>) ->
    <<>>.

trailing(<<>>) ->
    <<>>;
trailing(Line) ->
    case is_space(binary:last(Line)) of
        true -> trailing(binary:part(Line, 0, byte_size(Line) - 1));
        false -> Line
    end.

%% ASCII white space but the line feed, at which folded/1 splits.
is_space(Byte) ->
    lists:member(Byte, " \t\r\v\f").

%% Report §12.5, Appendix E.1: Io.Error for a request of Fs, Tcp, Os or
%% Terminal that the host's table of processes leaves no room to serve,
%% `Other("error:system_limit")`, the host's class and reason.
-spec limited() -> {'Other', binary()}.
limited() ->
    {'Other', ern_rt:host_cause(error, system_limit)}.

printed(Error) ->
    {'Other', ern_rt:host_term(Error)}.
