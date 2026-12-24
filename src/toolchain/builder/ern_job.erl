%% What report §11 says of every job, the build's, the runner's, the
%% shell's and a node's alike, which calls nothing of the build: a
%% refusal's words, thrown for the job to write after its name (§11's
%% opening, §11.8); the job's own escape of control characters, and a
%% file as a line names it (§11, §11.5); a path made absolute from the
%% working directory (§11); the files a job reads, a regular file alone,
%% and the walk that finds the modules under a directory (§11, §11.1); a
%% file written whole or not at all (§11); and a shell's access to its
%% source root, which a load's reads go through (§11.2). The build calls
%% it, so it is in the compiler's hash (ern_build:compiler_modules/0).
-module(ern_job).

-export([fail/1, form_fail/1, refused/2, refusal/2, reason/1, path_kind/1, given_refused/2,
         control_free/1, bytes_text/1, shown/1, path_text/1, command_word/1, command_clause/3,
         absolute/1, relative/2, root_of/2, regular_bytes/1, regular_bytes/2, read/1, sources/1,
         found_path/1, compiled_under/1, is_dot_name/1, is_packages/2, write_whole/2,
         write_output/2, write_output/3, make_dirs/1, make_private_dir/1, delete/1,
         read_through/2, source_read/1, is_source/1, source_bytes/1, entries/2,
         is_source_directory/1]).

-include_lib("kernel/include/file.hrl").

%% Report §11.2: the key of the calling process's dictionary that holds the
%% access to a shell's source root while its load works (read_through/2).
-define(SOURCES, '$ern_sources').

%% Report §11, §11.1: a file a walk found, or one it found that reaches no
%% regular file, which no job opens (files_under/2).
-type found() :: file:filename() | {unopened, file:filename()}.
-export_type([found/0]).

%%
%% Refusals (report §11, §11.8)
%%

%% Report §11: a refusal, its text holding no control character
%% (control_free/1).
-spec fail(iodata()) -> no_return().
fail(Message) ->
    throw({cli_error, control_free(Message)}).

%% Report §11: a refusal of the form of a job's command line, which the job
%% writes with its help named after it (ern_cli:job/6).
-spec form_fail(iodata()) -> no_return().
form_fail(Message) ->
    throw({cli_usage, control_free(Message)}).

%% Report §11.5: a file named from the working directory, and a name the
%% host gives as bytes as its bytes.
-spec refused(file:filename_all(), term()) -> no_return().
refused(File, Error) ->
    fail(refusal(File, Error)).

%% The text refused/2 fails with: the file's name, and the words for its
%% reason.
-spec refusal(file:filename_all(), term()) -> string().
refusal(File, Error) when is_list(File) ->
    shown(File) ++ ": " ++ reason(Error);
refusal(File, Error) ->
    bytes_text(File) ++ ": " ++ reason(Error).

%% Report §11: the words for why a file was not read, as a refusal says
%% them after its name: `is no regular file` where its name reaches none
%% (regular_bytes/1), a text of the job's own, or the host's reason.
-spec reason(term()) -> string().
reason(unopened) -> "is no regular file";
reason({text, Text}) -> Text;
reason(Error) -> file:format_error(Error).

%% Report §11: what a path a job is given reaches, a link followed, read
%% without opening it: a regular file, a directory, what is neither, a
%% named pipe, a device or a socket among them, `other`, or `none` where
%% it names nothing, a link to nothing among them, and a path through a
%% regular file or a loop of links, as `Fs` finds them (Appendix E.17);
%% else the host's reason, where it will not say what the path reaches.
-spec path_kind(file:filename()) -> regular | directory | other | none | {error, term()}.
path_kind(Path) ->
    case file:read_file_info(Path) of
        {ok, #file_info{type = regular}} -> regular;
        {ok, #file_info{type = directory}} -> directory;
        {ok, _} -> other;
        {error, Error} when Error =:= enoent; Error =:= enotdir; Error =:= eloop -> none;
        {error, _} = Error -> Error
    end.

%% Report §11: the refusal of a path a job is given that reaches what the
%% job does not take: nothing, or what is no regular file, a directory
%% given to a job that takes a file alone among it, or what the host will
%% not say, with its reason.
-spec given_refused(file:filename(), directory | other | none | {error, term()}) -> no_return().
given_refused(Path, none) ->
    fail(Path ++ ": " ++ file:format_error(enoent));
given_refused(Path, {error, Error}) ->
    fail(Path ++ ": " ++ file:format_error(Error));
given_refused(Path, _) ->
    fail(Path ++ ": " ++ reason(unopened)).

%%
%% The job's escape, and a file as a line names it (report §11, §11.5, §11.7)
%%

%% Report §11, §2.1: a text as a job writes it on standard output or
%% standard error, in the job's own escape: each control character, each
%% format character and each line or paragraph separator
%% (ern_literal:is_escaped/1) as its bytes in UTF-8, each `\xHH`, and every
%% other character, a backslash among them, as itself; a text that holds
%% none is as it was. A refusal's text is made so where the refusal is
%% made, and a path where a line that is no refusal names it (path_text/1),
%% since the path a job opens is the one shown/1 gives.
-spec control_free(unicode:chardata()) -> string().
control_free(Text) ->
    lists:append([case ern_literal:is_escaped(Char) of
                      true -> lists:append([hex_byte(Byte)
                                            || <<Byte>> <= unicode:characters_to_binary([Char])]);
                      false -> [Char]
                  end || Char <- unicode:characters_to_list(Text)]).

hex_byte(Byte) ->
    lists:flatten(io_lib:format("\\x~2.16.0B", [Byte])).

%% Report §11.1: a name the host could not decode, each byte past ASCII and
%% each control byte as `\xHH`, and one it could as control_free/1 writes
%% it. A directory's name may be either, so a name is any path the host
%% gives.
-spec bytes_text(file:filename_all()) -> string().
bytes_text(Name) when is_list(Name) ->
    control_free(Name);
bytes_text(Name) ->
    lists:append([case Byte >= 16#20 andalso Byte < 16#7F of
                      true -> [Byte];
                      false -> hex_byte(Byte)
                  end || <<Byte>> <= Name]).

%% Report §11.5: a file named from the working directory, the operator's
%% for a shell's load (read_through/2), where it lies under it, and by its
%% absolute path where it lies outside or the working directory is the
%% root, from which a path without its leading `/` would read as relative.
-spec shown(file:filename()) -> file:filename().
shown(File) ->
    Cwd = case get(?SOURCES) of
              #{working_directory := Given} ->
                  Given;
              undefined ->
                  {ok, Own} = file:get_cwd(),
                  Own
          end,
    case absolute(Cwd) =/= "/" andalso relative(File, Cwd) of
        false -> absolute(File);
        outside -> absolute(File);
        Relative -> Relative
    end.

%% Report §11, §11.5: a file as a line a job writes names it, named as
%% shown/1 names it and written as control_free/1 writes a text; what the
%% job opens is the file as shown/1 gives it.
-spec path_text(file:filename()) -> string().
path_text(File) ->
    control_free(shown(File)).

%% Report §11.7: a path as a help writes it into a command, a word that a
%% shell reads back as the path: as it is where it holds no character but
%% an ASCII letter or digit, `/`, `.`, `_`, `-`, `+`, `:`, `@`, `%`, `=`
%% or `,`, and between single quotes otherwise, the empty path among them,
%% each single quote in it written `'\''`. One that begins with `-` has
%% `./` before it, inside the quotes where it stands between them, so that
%% the command does not read it as an option. None where it holds a
%% character the job escapes (control_free/1), whose escape a shell would
%% read as written, so that the help or the clause that would hold the
%% command is left out.
-spec command_word(unicode:chardata()) -> string() | none.
command_word(Path) ->
    Chars = case unicode:characters_to_list(Path) of
                "-" ++ _ = Given -> "./" ++ Given;
                Given -> Given
            end,
    IsWord = Chars =/= [] andalso lists:all(fun is_word_char/1, Chars),
    case lists:any(fun ern_literal:is_escaped/1, Chars) of
        true -> none;
        false when IsWord -> Chars;
        false -> "'" ++ lists:append([quoted_char(Char) || Char <- Chars]) ++ "'"
    end.

%% Report §11.7: the clause of a help that holds the path as a word of a
%% command, Before and After around it, or nothing where the path holds a
%% character the job escapes (command_word/1).
-spec command_clause(string(), unicode:chardata(), string()) -> string().
command_clause(Before, Path, After) ->
    case command_word(Path) of
        none -> "";
        Word -> Before ++ Word ++ After
    end.

is_word_char(Char) when Char >= $a, Char =< $z; Char >= $A, Char =< $Z; Char >= $0, Char =< $9 ->
    true;
is_word_char(Char) ->
    lists:member(Char, "/._-+:@%=,").

quoted_char($') -> "'\\''";
quoted_char(Char) -> [Char].

%%
%% Paths (report §4.2, §11)
%%

%% Report §11: a path absolute from the working directory, the one the host
%% names with no link in it, and its `.` and `..` segments resolved without
%% following a link, a `..` at the root naming the root; so a default root
%% of `.` is a prefix of the files under it.
-spec absolute(file:filename()) -> file:filename().
absolute(Path) ->
    filename:join(normalize(filename:split(filename:absname(Path)), [])).

normalize([], Acc) -> lists:reverse(Acc);
normalize(["." | Rest], Acc) -> normalize(Rest, Acc);
normalize([".." | Rest], ["/"] = Root) -> normalize(Rest, Root);
normalize([".." | Rest], [_ | Acc]) -> normalize(Rest, Acc);
normalize([Segment | Rest], Acc) -> normalize(Rest, [Segment | Acc]).

%% Path relative to Base, or outside.
-spec relative(file:filename(), file:filename()) -> file:filename() | outside.
relative(Path, Base) ->
    PathParts = filename:split(absolute(Path)),
    RootParts = filename:split(absolute(Base)),
    case lists:prefix(RootParts, PathParts) of
        true ->
            case lists:nthtail(length(RootParts), PathParts) of
                [] -> ".";
                Rest -> filename:join(Rest)
            end;
        false -> outside
    end.

%% Report §4.2, §11.1: the root a module's file stands under, a source root
%% or a build root, as many directories up from File as its namespace is
%% deep.
-spec root_of(file:filename(), [atom()]) -> file:filename().
root_of(File, Namespace) ->
    lists:foldl(fun(_, Dir) -> filename:dirname(Dir) end, File, Namespace).

%%
%% Files read (report §11, §11.1)
%%

%% Report §11: a file's bytes, read where its name reaches a regular file,
%% a link followed, and `unopened` where it reaches anything else, a
%% directory, a named pipe, a device or a socket, which no job opens; else
%% the host's reason. The toolchain's jobs read their files here, so that
%% none waits on what no one writes.
-spec regular_bytes(file:filename_all()) -> {ok, binary()} | {error, term()}.
regular_bytes(File) ->
    case file:read_file_info(File) of
        {ok, #file_info{type = regular}} -> file:read_file(File);
        {ok, _} -> {error, unopened};
        {error, _} = Error -> Error
    end.

%% Report §11, §11.9: a file's bytes as regular_bytes/1 gives them, where
%% it holds at most Limit bytes, and `larger` where it holds more, of which
%% no more than one byte past Limit is read: the bound a job holds a
%% package's `VERSION` and a manifest to.
-spec regular_bytes(file:filename_all(), pos_integer()) ->
          {ok, binary()} | larger | {error, term()}.
regular_bytes(File, Limit) ->
    case file:read_file_info(File) of
        {ok, #file_info{type = regular}} ->
            case file:open(File, [read, raw, binary]) of
                {ok, Device} ->
                    try read_up_to(Device, Limit + 1, []) of
                        {ok, Bytes} when byte_size(Bytes) > Limit -> larger;
                        Read -> Read
                    after
                        ok = file:close(Device)
                    end;
                {error, _} = Error ->
                    Error
            end;
        {ok, _} ->
            {error, unopened};
        {error, _} = Error ->
            Error
    end.

%% At most Left more bytes of Device, after those Read holds.
read_up_to(_Device, 0, Read) ->
    {ok, iolist_to_binary(lists:reverse(Read))};
read_up_to(Device, Left, Read) ->
    case file:read(Device, Left) of
        {ok, Bytes} -> read_up_to(Device, Left - byte_size(Bytes), [Bytes | Read]);
        eof -> {ok, iolist_to_binary(lists:reverse(Read))};
        {error, _} = Error -> Error
    end.

%% Report §11.8: a file a job cannot read is refused with the host's
%% reason, status 1. Report §11: one that reaches no regular file is one
%% the job cannot read, and is not opened (regular_bytes/1).
-spec read(file:filename_all()) -> binary().
read(File) ->
    case regular_bytes(File) of
        {ok, Bytes} -> Bytes;
        {error, Error} -> refused(File, Error)
    end.

%% Report §11.1: every `.ern` under a directory, passing over each file and
%% directory whose name begins with a dot, which is no module, each
%% symbolic link to a directory, and a `lib` beside a `package.conf`
%% (§11.9). The host gives a name that is not UTF-8 as its bytes, and one
%% of a `.ern` or of a directory that holds one is an error. A `.ern` that
%% reaches, a link followed, what is neither a regular file nor a
%% directory, a named pipe, a device or a socket, is found as one that
%% reaches no regular file (§11), which no job opens.
-spec sources(file:filename()) -> [found()].
sources(Dir) ->
    files_under(Dir, ".ern").

%% The path of a file a walk found, which a job that reads it reads through
%% regular_bytes/1, as any file it reads.
-spec found_path(found()) -> file:filename().
found_path({unopened, Path}) -> Path;
found_path(Path) -> Path.

%% Report §11.2: every `.erc` under a directory, found as its sources are,
%% in the order of their paths, which `ern test` runs them in and a node's
%% start reads them in (§8.7); one that reaches no regular file is a file
%% the job cannot read, which its read refuses (read/1).
-spec compiled_under(file:filename()) -> [file:filename()].
compiled_under(Dir) ->
    lists:sort([found_path(Found) || Found <- files_under(Dir, ".erc")]).

files_under(Dir, Extension) ->
    Names = case file:list_dir_all(Dir) of
                {ok, Found} -> Found;
                {error, Error} -> refused(Dir, Error)
            end,
    lists:append([file_under(Dir, Name, Extension) || Name <- lists:sort(Names),
                                                      not is_dot_name(Name),
                                                      not is_packages(Name, Names)]).

file_under(Dir, Name, Extension) when is_binary(Name) ->
    Path = filename:join(Dir, Name),
    IsModule = filename:extension(Name) =:= list_to_binary(Extension)
        orelse (filelib:is_dir(Path) andalso not is_link(Path)
                andalso files_under(Path, Extension) =/= []),
    IsModule andalso fail("a name that is not UTF-8: " ++ bytes_text(Path)),
    [];
file_under(Dir, Name, Extension) ->
    Path = filename:join(Dir, Name),
    case file:read_file_info(Path) of
        {ok, #file_info{type = directory}} ->
            case is_link(Path) of
                false -> files_under(Path, Extension);
                true -> []
            end;
        {ok, #file_info{type = Type}} when Type =/= regular ->
            [{unopened, Path} || filename:extension(Name) =:= Extension];
        _ ->
            [Path || filename:extension(Name) =:= Extension]
    end.

%% Report §11.1: whether a name begins with a dot, which a walk passes
%% over.
-spec is_dot_name(file:filename_all()) -> boolean().
is_dot_name(<<$., _/binary>>) -> true;
is_dot_name([$. | _]) -> true;
is_dot_name(_) -> false.

%% Report §11.9: whether Name, among the names of one directory, Names, is
%% the `lib` beside a `package.conf`, which holds the named packages and
%% which every walk of a directory passes over.
-spec is_packages(file:filename_all(), [file:filename_all()]) -> boolean().
is_packages("lib", Names) -> lists:member("package.conf", Names);
is_packages(_, _) -> false.

is_link(Path) ->
    case file:read_link_info(Path) of
        {ok, #file_info{type = symlink}} -> true;
        _ -> false
    end.

%%
%% Files written (report §11, §11.8)
%%

%% Report §11: a file a job writes is written whole or not at all. It is
%% written beside its place, under a name that begins with a dot, which no
%% job reads as a module (§11.1), with the mode the file has, and then
%% renamed into its place, which the host does at once. A link is followed,
%% so that it stays a link to the file written.
-spec write_whole(file:filename(), iodata()) -> ok.
write_whole(File, Data) ->
    write_at(File, followed(File, 0), Data, undefined).

%% Report §11: what a build or `ern doc` writes, whole, as write_whole/2
%% writes it, but in its place: a link there is replaced, not followed, so
%% that a link planted in a build tree names nothing the build writes.
-spec write_output(file:filename(), iodata()) -> ok.
write_output(File, Data) ->
    write_output(File, Data, undefined).

%% Mode is the file's, which it is written with: undefined for the one it
%% has or else the mask's, or a mode.
-spec write_output(file:filename(), iodata(), non_neg_integer() | undefined) -> ok.
write_output(File, Data, Mode) ->
    write_at(File, File, Data, Mode).

%% File's data written at Place, the file itself or where its links lead.
write_at(File, Place, Data, Mode) ->
    Info = file:read_link_info(Place),
    %% report §11: a file its owner may not write is refused, not replaced
    case Info of
        {ok, #file_info{access = Access}} when Access =:= read; Access =:= none ->
            fail(shown(File) ++ ": " ++ file:format_error(eacces));
        _ ->
            ok
    end,
    Kept = case {Mode, Info} of
               {undefined, {ok, #file_info{type = regular, mode = Existing}}} ->
                   Existing band 8#7777;
               {Given, _} -> Given
           end,
    {New, Device} = made_beside(File, Place, 0),
    %% the mode before the data, so that what is private is never readable
    Steps = [fun() -> file:change_mode(New, Kept) end || is_integer(Kept)]
        ++ [fun() -> file:write(Device, Data) end, fun() -> file:close(Device) end,
            fun() -> file:rename(New, Place) end],
    case lists:foldl(fun(Step, ok) -> Step(); (_, Failed) -> Failed end, ok, Steps) of
        ok ->
            ok;
        {error, Error} ->
            _ = file:close(Device),
            _ = file:delete(New),
            fail(shown(File) ++ ": " ++ file:format_error(Error))
    end.

%% The file a path names, its links followed, as the host follows them, up
%% to a depth past which the host would refuse the path.
followed(Path, 40) ->
    Path;
followed(Path, Depth) ->
    case file:read_link_all(Path) of
        {ok, Link} -> followed(filename:absname(Link, filename:dirname(Path)), Depth + 1);
        {error, _} -> Path
    end.

%% A file of this writer's own beside Place, open, under a name of its own,
%% so that two jobs writing one file at once each write theirs whole and
%% the last rename wins (report §11). It is made here or not at all: the
%% host refuses a name that is there, a link among them, so that a name
%% another planted is passed over for the next and is never written
%% through.
made_beside(File, Place, Tries) ->
    New = own_name(Place),
    case file:open(New, [write, exclusive, raw]) of
        {ok, Device} -> {New, Device};
        {error, eexist} when Tries < 16 -> made_beside(File, Place, Tries + 1);
        {error, Error} -> unwritable(File, Place, file:format_error(Error))
    end.

%% A name of this writer's own beside Place, which begins with a dot, so
%% that no job reads it as a module (report §11.1).
own_name(Place) ->
    Own = os:getpid() ++ "." ++ integer_to_list(erlang:unique_integer([positive])),
    filename:join(filename:dirname(Place), "." ++ filename:basename(Place) ++ "." ++ Own ++ ".new").

%% Report §11: the file is written whole by a rename in its directory, so a
%% directory that takes no file is the refusal's, with the host's Reason.
-spec unwritable(file:filename(), file:filename(), string()) -> no_return().
unwritable(File, Place, Reason) ->
    fail(shown(filename:dirname(Place)) ++ ": " ++ Reason ++ ", and " ++ filename:basename(File)
         ++ " is written whole by a rename there").

%% Makes the directories a file is written under. Report §11.8: a directory
%% a job cannot make is refused with the host's reason, status 1.
-spec make_dirs(file:filename()) -> ok.
make_dirs(File) ->
    case filelib:ensure_dir(File) of
        ok -> ok;
        {error, Error} -> refused(filename:dirname(File), Error)
    end.

%% Report §8.3, §11.2: a directory made here or not at all, and its
%% owner's alone before anything is written in it, so that no one else can
%% open a file there or put a link where a job writes; what another put in
%% it before it was its owner's alone would be written through, a link
%% among them, so it must hold nothing then, as ern_fs:private/1 checks
%% for the runtime, which the compiler's modules do not call
%% (ern_build:compiler_modules/0). `exists` where something stands at its
%% path, and otherwise why it was not made.
-spec make_private_dir(file:filename()) -> ok | exists | {error, string()}.
make_private_dir(Dir) ->
    case file:make_dir(Dir) of
        ok ->
            case {file:change_mode(Dir, 8#700), file:list_dir_all(Dir)} of
                {ok, {ok, []}} -> ok;
                {ok, {ok, _}} -> {error, "it was written to by another as it was made"};
                {ok, {error, Error}} -> {error, file:format_error(Error)};
                {{error, Error}, _} -> {error, file:format_error(Error)}
            end;
        {error, eexist} ->
            exists;
        {error, Error} ->
            {error, file:format_error(Error)}
    end.

%% A file removed, where it is there, and else refused with the host's
%% reason (report §11.8).
-spec delete(file:filename()) -> ok.
delete(File) ->
    case file:delete(File) of
        ok -> ok;
        {error, enoent} -> ok;
        {error, Error} -> refused(File, Error)
    end.

%%
%% A shell's source access (report §11.2)
%%

%% Report §11.2: the files of the source root a shell's load reads, which
%% are its operator's: a shell's session reads them through its local half,
%% on the shell's own node, which holds them, by the access the session
%% gives for its load's work, Access reading a file, saying whether a file
%% or a directory is there, listing a directory's entries, each a file or a
%% directory, for the climb (report §4.2), and naming a file from the
%% operator's working directory; every other job reads its own disk.
-spec read_through(#{read := fun((file:filename()) -> {ok, binary()} | {error, term()}),
                     is_regular := fun((file:filename()) -> boolean()),
                     is_directory := fun((file:filename()) -> boolean()),
                     entries := fun((file:filename()) -> [{file:filename(), file | directory}]),
                     working_directory := file:filename()}, fun(() -> Result)) -> Result.
read_through(Access, Work) ->
    Previous = put(?SOURCES, Access),
    try
        Work()
    after
        case Previous of
            undefined -> erase(?SOURCES);
            _ -> put(?SOURCES, Previous)
        end
    end.

%% A source's bytes, or the reason it could not be read: a host's reason,
%% `unopened` where it reaches no regular file, or `{text, Text}`, the
%% shell's own node's. A shell's access reads no file but a regular one,
%% as `Fs.read` reads none (report Appendix E.1), and a job's own disk is
%% read through regular_bytes/1.
-spec source_read(file:filename()) -> {ok, binary()} | {error, term()}.
source_read(File) ->
    case get(?SOURCES) of
        #{read := Read} -> Read(File);
        undefined -> regular_bytes(File)
    end.

%% Whether a source is there, a regular file.
-spec is_source(file:filename()) -> boolean().
is_source(File) ->
    case get(?SOURCES) of
        #{is_regular := IsRegular} -> IsRegular(File);
        undefined -> filelib:is_regular(File)
    end.

%% A source's bytes, or its refusal as read/1 refuses a file.
-spec source_bytes(file:filename()) -> binary().
source_bytes(File) ->
    case source_read(File) of
        {ok, Bytes} -> Bytes;
        {error, Error} -> refused(File, Error)
    end.

%% A directory's files and directories, each by its name, the shell's
%% through its access for a source; none where it is no directory.
-spec entries(file:filename(), source | compiled) -> [{file:filename(), file | directory}].
entries(Dir, source) ->
    case get(?SOURCES) of
        #{entries := Entries} -> Entries(Dir);
        undefined -> local_entries(Dir)
    end;
entries(Dir, compiled) ->
    local_entries(Dir).

local_entries(Dir) ->
    case file:list_dir(Dir) of
        {ok, Names} ->
            [{Name, Kind} || Name <- Names, Path <- [filename:join(Dir, Name)],
                             Kind <- entry_kind(Path)];
        {error, _} ->
            []
    end.

entry_kind(Path) ->
    case {filelib:is_regular(Path), filelib:is_dir(Path)} of
        {true, _} -> [file];
        {_, true} -> [directory || not is_link(Path)];
        _ -> []
    end.

%% Whether a directory of the source root is there, the shell's through
%% its access.
-spec is_source_directory(file:filename()) -> boolean().
is_source_directory(Dir) ->
    case get(?SOURCES) of
        #{is_directory := IsDirectory} -> IsDirectory(Dir);
        undefined -> filelib:is_dir(Dir)
    end.
