%% Report §8.6, §12.4: the host's termination and hangup end the program as the
%% end of its entry process does, and the runtime prints nothing of its own
%% about them; report §8.7: for a node started with `--config-dir`, hangup is a
%% reload. A callback module of OTP's erl_signal_server, in place of its default
%% handler, which stops the host's node with status 0 on a termination and
%% ignores a hangup; not a process of the toolchain's own (docs/code_style.md).
-module(ern_signals).
-behaviour(gen_event).

-export([install/0, status/1, taken/0, ended/0, ended/1, die/2, init/1, handle_event/2,
         handle_call/2, handle_info/2]).

%% Report §8.6: each receive that can wait, by its kind (docs/code_style.md).
-receives({own_process, [die/2]}).

%% Handle the two signals here from now on (report §11). The launcher has
%% the host run this first, before the entry's module is loaded, and the
%% entry installs it before its work, since the host's own handler would
%% stop the host only once that work had returned. A launch installs it
%% again, which changes nothing where it is in place and matters where a
%% test runs the job. A termination the host's handler took as the host
%% started has asked the host to stop, which it would do only after the
%% work, so `ern` ends by that signal here, before this handler is asked:
%% the stopping host may have ended it. A hangup that came then the host's
%% handler ignored. A signal that came before the host could take signals
%% at all the host itself drops. The host's interrupt cannot be handled,
%% and ends the host at once (report §8.6).
-spec install() -> ok.
install() ->
    case init:get_status() of
        {stopping, _} -> die(sigterm, status(sigterm));
        _ -> ok
    end,
    case lists:member(?MODULE, gen_event:which_handlers(erl_signal_server)) of
        true ->
            ok;
        false ->
            ok = gen_event:swap_handler(erl_signal_server, {erl_signal_handler, []},
                                        {?MODULE, []}),
            ok = os:set_signal(sigterm, handle),
            ok = os:set_signal(sighup, handle),
            ok
    end.

%% Report §8.6, §11.2: the host's number for a signal `ern` takes, as
%% POSIX fixes it (ern_os:signal_number/1).
-spec number(sigterm | sighup) -> pos_integer().
number(sigterm) -> ern_os:signal_number('Termination');
number(sighup) -> ern_os:signal_number('Hangup').

%% Report §11.2: the status a signal ends `ern` with, 128 plus its number.
-spec status(sigterm | sighup) -> pos_integer().
status(Signal) -> 128 + number(Signal).

%% Report §11.8: the signal the job took during a launch, which cut short
%% the launch's end where it did not end the program, or none. A test's
%% launch reads it as it ends, since `ern test` ends by it whatever the
%% outcome says (ern_cli:cases_launch/6).
-spec taken() -> sigterm | sighup | none.
taken() ->
    persistent_term:get({?MODULE, taken}, none).

%% The signal that ended the running program, or none.
-spec ended() -> sigterm | sighup | none.
ended() ->
    persistent_term:get({?MODULE, ended}, none).

%% Report §8.6, §11.2: the signal ended the running program, the runner's
%% outcome says, and `ern` ends by it once its output is flushed; the
%% status that stands for it. A signal that came while an end begun
%% otherwise waited ended nothing, and is not recorded: what began the end
%% stands, an Os.exit's status, main's return's 0, or a stream's, 141 or
%% the hangup's where the stream was a terminal (ern_out:is_terminal/1).
-spec ended(sigterm | sighup) -> pos_integer().
ended(Signal) ->
    persistent_term:put({?MODULE, ended}, Signal),
    status(Signal).

%% Report §11.2: `ern` ends by the signal itself, once its output is
%% flushed, so that a service manager counts a stop it asked for as clean,
%% and a shell reports 128 plus its number either way. The signal's own
%% action is restored and the signal sent again, and `ern` waits for the end
%% it brings; where it could not be sent, the status stands in for it, the
%% helper that sends it not started among it, the host's table of ports
%% full (ern_os:signal/2).
-spec die(sigterm | sighup, integer()) -> no_return().
die(Signal, Status) ->
    ok = os:set_signal(Signal, default),
    try ern_os:signal(number(Signal), list_to_integer(os:getpid())) of
        sent -> receive after infinity -> ok end;
        _ -> erlang:halt(Status, [{flush, false}])
    catch
        error:_ -> erlang:halt(Status, [{flush, false}])
    end.

-spec init(term()) -> {ok, []}.
init(_) ->
    {ok, []}.

%% A running program ends as §8.6 says and its runner returns the signal,
%% or the outcome of what began an end the signal cut short, the signal
%% recorded either way (end_run/1); outside one there is nothing to end,
%% and `ern` ends by it at once.
%% Report §8.7: a node started with `--config-dir` takes hangup as a
%% reload, and goes on.
-spec handle_event(term(), []) -> {ok, []}.
handle_event(sighup, State) ->
    case ern_carrier:has_config_dir() of
        true -> ern_carrier:reload();
        false -> end_run(sighup)
    end,
    {ok, State};
handle_event(sigterm, State) ->
    end_run(sigterm),
    {ok, State};
handle_event(_, State) ->
    {ok, State}.

%% Report §11.8: the signal recorded before the runtime is told of it, so
%% that a launch the signal reached finds it recorded once its runner has
%% returned (taken/0); outside a launch `ern` ends by it at once.
end_run(Signal) ->
    persistent_term:put({?MODULE, taken}, Signal),
    case ern_rt:signal(Signal) of
        ok -> ok;
        none -> die(Signal, status(Signal))
    end.

-spec handle_call(term(), []) -> {ok, ok, []}.
handle_call(_, State) ->
    {ok, ok, State}.

%% Report §12.5: a reload runs in the host's signal server, which traps
%% exits, so that the end of each port the reload opens, the runtime's
%% helper's (ern_os), comes here as a message; it is taken and nothing is
%% said, since the host's reports of its own are not written. Nothing else
%% is sent to the signal server.
-spec handle_info(term(), []) -> {ok, []}.
handle_info(_, State) ->
    {ok, State}.
