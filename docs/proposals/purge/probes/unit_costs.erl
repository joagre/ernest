%% For each unit, what its code takes loaded, what its compiled form takes
%% kept (whole, stripped to what the host loads, and that compressed), what
%% its recorded forms take as a term, and what a let-go and a reload pay:
%% the delete and the purge, a load from the kept form, and a make from the
%% forms with its load. Run from the repository's root, as remade_md5 is:
%%
%%   erl -noshell -pa build/*/ebin build/toolchain/*/ebin -pa $D \
%%       -eval 'unit_costs:main(["build/stdlib", "build/libs", ...])' -s init stop
-module(unit_costs).
-export([main/1]).

-include_lib("checker/include/ern_canonical.hrl").

main(Dirs) ->
    %% a handler must be loaded before a process takes it
    {module, reloader} = code:ensure_loaded(reloader),
    Files = lists:append([filelib:wildcard(filename:join(Dir, "**/*.erc")) || Dir <- Dirs]),
    Beams = [{File, element(2, file:read_file(File))} || File <- Files],
    Interfaces = lists:usort(
                   [Interface || {_, Beam} <- Beams,
                                 {ok, #{interface := Interface}} <- [ern_interface:read(Beam)]]
                   ++ ern_prelude:stdlib_interfaces()),
    Prelude = ern_typecheck:held_prelude_env(),
    io:format("~-28s ~9s ~9s ~9s ~9s ~9s ~8s ~8s ~8s ~9s~n",
              ["unit", "code", "erc", "stripped", "gzipped", "forms", "load_us", "purge_us",
               "call_us", "remake_us"]),
    Rows = [row(File, Beam, Interfaces, Prelude) || {File, Beam} <- Beams],
    Sum = fun(N) -> lists:sum([element(N, Row) || Row <- Rows]) end,
    io:format("~-28s ~9w ~9w ~9w ~9w ~9w~n", ["total", Sum(2), Sum(3), Sum(4), Sum(5), Sum(6)]),
    ok.

row(File, Beam, Interfaces, Prelude) ->
    {ok, {Unit, _}} = beam_lib:md5(Beam),
    {ok, {Unit, Stripped}} = beam_lib:strip(Beam),
    Gzipped = zlib:gzip(Stripped),
    Forms = case ern_canonical:read(Beam) of
                {ok, Recorded} -> erts_debug:flat_size(Recorded) * erlang:system_info(wordsize);
                _ -> 0
            end,
    erlang:garbage_collect(),
    Before = erlang:memory(code),
    {LoadUs, {module, Unit}} = timer:tc(fun() -> code:load_binary(Unit, File, Stripped) end),
    Code = erlang:memory(code) - Before,
    %% a let-go: the delete, then the purge, which no process runs
    {PurgeUs, _} = timer:tc(fun() -> true = erlang:delete_module(Unit),
                                     true = code:purge(Unit) orelse true
                            end),
    %% a reload at the first call, through a handler that loads the kept
    %% form: the call of an export of the unit from a fresh process
    CallUs = first_call(Unit, File, Stripped),
    true = erlang:delete_module(Unit),
    _ = code:purge(Unit),
    %% the make from the forms and its load
    {RemakeUs, _} = timer:tc(
                      fun() ->
                              try
                                  {ok, Chunk} = ern_interface:read(Beam),
                                  {ok, Record} = ern_canonical:read(Beam),
                                  ern_compile:from_compiled(Beam, Chunk, Record, Unit,
                                                            Interfaces, Prelude, #{})
                              of
                                  {ok, Made} -> code:load_binary(Unit, File, Made)
                              catch _:_ -> failed
                              end
                      end),
    true = erlang:delete_module(Unit),
    _ = code:purge(Unit),
    Name = lists:last(filename:split(filename:rootname(File))),
    io:format("~-28s ~9w ~9w ~9w ~9w ~9w ~8w ~8w ~8w ~9w~n",
              [Name, Code, byte_size(Beam), byte_size(Stripped), byte_size(Gzipped), Forms,
               LoadUs, PurgeUs, CallUs, RemakeUs]),
    {Name, Code, byte_size(Beam), byte_size(Stripped), byte_size(Gzipped), Forms}.

%% The time from a call of the unit's module_info/1, its code let go, to
%% its return, the process's error handler loading the kept form: what the
%% first call after a let-go pays, less what the function itself does.
first_call(Unit, File, Stripped) ->
    persistent_term:put({reloader, Unit}, {File, Stripped}),
    Self = self(),
    Pid = spawn(fun() ->
                        erlang:process_flag(error_handler, reloader),
                        receive go -> ok end,
                        {Us, _} = timer:tc(fun() -> Unit:module_info(md5) end),
                        Self ! {took, Us}
                end),
    Pid ! go,
    receive {took, Us} -> Us after 5000 -> timeout end.
