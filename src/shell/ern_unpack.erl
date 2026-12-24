%% Report §11.9: the host half of `ern unpack`, the foreign functions of
%% `Ernest.Unpack` (src/shell/ernest/unpack.ern), the job's Ernest, and of
%% `Ernest.Unpack.Rules` (src/shell/ernest/unpack/rules.ern), the rules it
%% shares with `ern install`, which do the rest over `Fs` and `Crypto`: the
%% root package's entries, which the command read (ern_cli:unpack/3); an
%% archive's members, a regular file's bytes and its regular files written
%% under a directory, as the host's `erl_tar` reads them, a piece at a time
%% (read/2); the job's lock on `lib/.unpack`, held by the helper
%% (ern_os:job_locked/1); whether a `.beam` is named as a module §11.2 finds
%% first; and a `VERSION`'s form, by the one test `ern build` holds a named
%% package to (ern_package).
-module(ern_unpack).

-export([given/2, entries/0, is_verbose/0, members/1, files/2, extracted/3, hold/1,
         is_found_first/1, held_version/1, version_of/1]).

-include_lib("builder/include/ern_build.hrl").

%% Report §11.9: an archive as `erl_tar` reads it through read/2's reader:
%% the stream that inflates it, the inflated bytes read and not yet given,
%% where the first of them stands in the inflated archive, which is where
%% the reader stands, whether the stream has given all it will, and whether
%% it broke. The calling process's dictionary holds it under ?INFLATING
%% while read/2 runs, since `erl_tar` gives its reader the same handle at
%% each call.
-record(inflating, {stream :: zlib:zstream(),
                    pending = <<>> :: binary(),
                    at = 0 :: non_neg_integer(),
                    ended = false :: boolean(),
                    broken = false :: boolean()}).

-define(INFLATING, {?MODULE, inflating}).

%% Report §11.9: the root package's entries, each of its form and the first
%% of its name, in the manifest's order, and whether the job was given
%% `--verbose`, which the job reads once its run has begun. Set once a job,
%% as every persistent term is set at a launch (docs/design/runtime.md).
-spec given([ern_package:entry()], boolean()) -> ok.
given(Entries, IsVerbose) ->
    persistent_term:put({?MODULE, given}, {Entries, IsVerbose}).

%% Report §11.9: the entries as `Ernest.Unpack.Rules.Entry` values, each its name,
%% its version, and its `url` and its `sha256` where it has them.
-spec entries() -> [{'Entry', binary(), binary(), ern_rt:option(binary()),
                     ern_rt:option(binary())}].
entries() ->
    {Entries, _} = persistent_term:get({?MODULE, given}, {[], false}),
    [{'Entry', list_to_binary(Name), list_to_binary(Version), ern_rt:option(Url),
      ern_rt:option(Sha256)}
     || #package_entry{name = Name, version = Version, url = Url, sha256 = Sha256} <- Entries].

%% Report §11.9: whether the job says each named package unpacked or that
%% stood at its entry's version, `--verbose`.
-spec is_verbose() -> boolean().
is_verbose() ->
    {_, IsVerbose} = persistent_term:get({?MODULE, given}, {[], false}),
    IsVerbose.

%% Report §11.9: the members of the archive Bytes, a tar archive compressed
%% by gzip, as `erl_tar` lists them, in the archive's order, each its name,
%% its kind, its mode and the bytes its header says it holds: a directory, a
%% regular file, tar's contiguous file among them, one of a kind the host
%% does not know, a pax global header among them, and any other. An archive
%% the host cannot read is answered with the host's reason, and so is one
%% that holds a name the host could not decode, a pax record's that is not
%% UTF-8, in the words of the header's that the host refuses
%% (erl_tar:format_error/1).
-spec members(binary()) ->
          {'Right', [{'Member', binary(), 'Directory' | 'Regular' | 'Unknown' | 'Other',
                      integer(), non_neg_integer()}]}
              | {'Left', binary()}.
members(Bytes) ->
    case read(Bytes, fun(Archive) -> erl_tar:table(Archive, [verbose]) end) of
        {ok, Listed} ->
            named(2, [{'Member', Name, kind(Kind), Mode, Size}
                      || {Name, Kind, Size, _MTime, Mode, _Uid, _Gid} <- Listed]);
        {error, Reason} ->
            {'Left', reason(Reason)}
    end.

kind(directory) -> 'Directory';
kind(regular) -> 'Regular';
kind(unknown) -> 'Unknown';
kind(_) -> 'Other'.

%% Report §11.9: the names and the bytes of the archive's regular files,
%% Names, which members/1 listed, as `erl_tar` extracts them into memory, in
%% the archive's order, a name given twice given twice; a reason as
%% members/1 answers one. Each file is held whole, and the job asks for its
%% `VERSION` alone, where no member of its name is longer than 4 KiB. No
%% other member is extracted, since in memory `erl_tar` faults on a regular
%% file after one whose name begins with `/`, a name §11.9 reads as any
%% other.
-spec files(binary(), [binary()]) -> {'Right', [{binary(), binary()}]} | {'Left', binary()}.
files(Bytes, Names) ->
    Files = [unicode:characters_to_list(Name) || Name <- Names],
    case read(Bytes, fun(Archive) -> erl_tar:extract(Archive, [memory, {files, Files}]) end) of
        {ok, Extracted} -> named(1, Extracted);
        {error, Reason} -> {'Left', reason(Reason)}
    end.

%% Report §11.9: the archive's regular files Names, which members/1 listed,
%% written by `erl_tar` under the directory Dir, each at its name there, in
%% the archive's order, a name given twice written twice, each in pieces as
%% the archive is read; Io.Error for the host's reason, a file it could not
%% write among them, in `erl_tar`'s words. `erl_tar` gives each file its
%% member's mode and time, a set-user-ID bit among it, so Dir is one no
%% other user may reach until the job has set each file's mode.
-spec extracted(binary(), [binary()], {'Path', binary()}) -> {'Right', 'Unit'} | {'Left', term()}.
extracted(Bytes, Names, {'Path', Dir}) ->
    Options = [{cwd, filename:absname(unicode:characters_to_list(Dir))},
               {files, [unicode:characters_to_list(Name) || Name <- Names]}],
    case read(Bytes, fun(Archive) -> erl_tar:extract(Archive, Options) end) of
        ok -> {'Right', 'Unit'};
        {error, Reason} when is_atom(Reason) ->
            {'Left', ern_io:host_error(Reason, fun erl_tar:format_error/1)};
        {error, Reason} -> {'Left', {'Other', reason(Reason)}}
    end.

%% Report §11.9: what Read answers of the archive Bytes, a tar archive
%% compressed by gzip, read as `erl_tar` reads one it is given whole with
%% `compressed` (open1/4): inflated where the whole of it inflates, and
%% else as it stands. Read is given a reader (erl_tar:init/3) that inflates
%% the archive a piece at a time as `erl_tar` reads on, so that no more of
%% it is held than the piece `erl_tar` asks for; what `erl_tar` leaves
%% unread is inflated after it and let go, to learn whether the whole
%% inflates. Where it does not, Read is given the bytes as they stand.
read(Bytes, Read) ->
    Stream = zlib:open(),
    try
        ok = zlib:inflateInit(Stream, 31, cut),
        put(?INFLATING, more(#inflating{stream = Stream}, Bytes)),
        {ok, Reader} = erl_tar:init(?INFLATING, read, fun inflating/2),
        Answer = Read(Reader),
        case inflates_whole(get(?INFLATING)) of
            true -> Answer;
            false -> Read({binary, Bytes})
        end
    after
        erase(?INFLATING),
        zlib:close(Stream)
    end.

%% Report §11.9: each call `erl_tar` makes of read/2's reader, answered as
%% the host's file of the inflated archive answers it (file:read/2,
%% file:position/2), a position past its end among them, after which a read
%% is at its end. `erl_tar` asks where the reader stands and for a position
%% after it, which the reader reaches by reading on, and for none before it
%% (skip_file/1, skip_unread/1), which is refused. A stream that breaks
%% answers an error, and `erl_tar` reads no further.
inflating(position, {?INFLATING, {cur, 0}}) ->
    {ok, (get(?INFLATING))#inflating.at};
inflating(position, {?INFLATING, To}) when is_integer(To) ->
    case get(?INFLATING) of
        #inflating{at = At} when To < At ->
            {error, einval};
        #inflating{at = At} = Inflating ->
            case passed(Inflating, To - At) of
                #inflating{broken = true} = Passed -> put(?INFLATING, Passed), {error, eio};
                Passed -> put(?INFLATING, Passed), {ok, To}
            end
    end;
inflating(position, {?INFLATING, _}) ->
    {error, einval};
inflating(read2, {?INFLATING, Count}) ->
    case holding(get(?INFLATING), Count) of
        #inflating{broken = true} = Held ->
            put(?INFLATING, Held),
            {error, eio};
        #inflating{pending = <<>>} = Held when Count > 0 ->
            put(?INFLATING, Held),
            eof;
        #inflating{pending = Pending, at = At} = Held ->
            Given = min(Count, byte_size(Pending)),
            <<Bytes:Given/binary, Rest/binary>> = Pending,
            put(?INFLATING, Held#inflating{pending = Rest, at = At + Given}),
            {ok, Bytes}
    end;
inflating(close, ?INFLATING) ->
    ok.

%% Inflating holding Count bytes of the inflated archive not yet given, or
%% all that is left of it where it ends first.
holding(#inflating{pending = Pending, ended = Ended} = Inflating, Count)
  when byte_size(Pending) >= Count; Ended ->
    Inflating;
holding(Inflating, Count) ->
    holding(more(Inflating, []), Count).

%% Inflating with Count bytes of the inflated archive passed over, each
%% piece let go as it is passed, its place past the end where it ends first.
passed(#inflating{pending = Pending, at = At} = Inflating, Count)
  when byte_size(Pending) >= Count ->
    <<_:Count/binary, Rest/binary>> = Pending,
    Inflating#inflating{pending = Rest, at = At + Count};
passed(#inflating{ended = true, at = At} = Inflating, Count) ->
    Inflating#inflating{pending = <<>>, at = At + Count};
passed(#inflating{pending = Pending, at = At} = Inflating, Count) ->
    Size = byte_size(Pending),
    passed(more(Inflating#inflating{pending = <<>>, at = At + Size}, []), Count - Size).

%% Inflating with the next piece the stream gives after what it holds,
%% Input the bytes the stream is given first, its end where the stream has
%% given all it will, and broken where it breaks (zlib:safeInflate/2).
more(#inflating{stream = Stream, pending = Pending} = Inflating, Input) ->
    try zlib:safeInflate(Stream, Input) of
        {continue, Piece} ->
            Inflating#inflating{pending = <<Pending/binary, (iolist_to_binary(Piece))/binary>>};
        {finished, Piece} ->
            Inflating#inflating{pending = <<Pending/binary, (iolist_to_binary(Piece))/binary>>,
                                ended = true};
        {need_dictionary, _, _} ->
            Inflating#inflating{ended = true, broken = true}
    catch
        error:_ -> Inflating#inflating{ended = true, broken = true}
    end.

%% Whether the whole of the archive inflates, as erl_tar's open1/4 asks:
%% what `erl_tar` left unread inflated and let go, and the stream ended
%% where its gzip says it ends (zlib:inflateEnd/1).
inflates_whole(#inflating{broken = true}) ->
    false;
inflates_whole(#inflating{ended = false} = Inflating) ->
    inflates_whole(more(Inflating#inflating{pending = <<>>}, []));
inflates_whole(#inflating{stream = Stream}) ->
    try zlib:inflateEnd(Stream) of
        ok -> true
    catch
        error:_ -> false
    end.

%% Items, each a tuple whose element at Position is a name as `erl_tar`
%% gives one, with each name as UTF-8; where the host could not decode a
%% name it gives what it decoded and the rest, and the answer is the reason
%% a header's name gives.
named(Position, Items) ->
    case lists:any(fun(Item) -> is_tuple(element(Position, Item)) end, Items) of
        true ->
            {'Left', reason({bad_header, invalid_string})};
        false ->
            {'Right', [setelement(Position, Item,
                                  unicode:characters_to_binary(element(Position, Item)))
                       || Item <- Items]}
    end.

reason(Reason) ->
    unicode:characters_to_binary(erl_tar:format_error(Reason)).

%% Report §11.9, §11: the job's lock on the file at Path, held by the
%% calling process, which the job's own is, until it ends
%% (ern_os:job_locked/1); a name that reaches no regular file, which is not
%% opened, in §11's words, and any other failure in the host's, a link at
%% Path among them, which is refused and not followed.
-spec hold({'Path', binary()}) -> {'Right', 'Unit'} | {'Left', binary()}.
hold({'Path', Path}) ->
    case ern_os:job_locked(Path) of
        locked -> {'Right', 'Unit'};
        unopened -> {'Left', <<"is no regular file">>};
        {failed, Text} -> {'Left', unicode:characters_to_binary(Text)}
    end.

%% Report §11.9, §11.2: whether the `.beam` File names a module the host
%% finds before a package's: one of the host's own, preloaded or of an
%% application its installation holds, or of the toolchain's own Erlang or
%% a library's shim, each a module on the host's code path, which the run
%% has given the libraries' directories (ern_code:load_runtime/0). No atom
%% is made of the name.
-spec is_found_first(binary()) -> boolean().
is_found_first(File) ->
    Name = unicode:characters_to_list(File),
    lists:member(filename:rootname(Name), [atom_to_list(Module) || Module <- erlang:pre_loaded()])
        orelse code:where_is_file(Name) =/= non_existing.

%% Report §11.9: what the package's directory Package under `lib` holds of
%% its `VERSION` (ern_package:version_held/1), as `Ernest.Unpack.Rules.Held`.
-spec held_version({'Path', binary()}) -> 'NoVersion' | 'NotOfForm' | {'Version', binary()}.
held_version({'Path', Package}) ->
    case ern_package:version_held(unicode:characters_to_list(Package)) of
        absent -> 'NoVersion';
        not_of_form -> 'NotOfForm';
        {version, Version} -> {'Version', list_to_binary(Version)}
    end.

%% Report §11.9: the version an archive's `VERSION`, Bytes, holds, where it
%% is of its form (ern_package:version_of/1).
-spec version_of(binary()) -> ern_rt:option(binary()).
version_of(Bytes) ->
    case ern_package:version_of(Bytes) of
        {version, Version} -> {'Some', list_to_binary(Version)};
        not_of_form -> 'None'
    end.
