%% `make bench`'s measuring machine, ern_measure: every exported function of
%% the standard library and the libraries is measured, by arguments drawn
%% from its type or by a scenario, or listed with the reason it cannot be,
%% and every call the machine makes runs. Written with the machine; it times
%% nothing, so what the machine reports is not checked here, only that it
%% can report on every function.
-module(ern_measure_tests).

-include_lib("eunit/include/eunit.hrl").

%% report Appendix E.0 rule 1: each function is measured beside the host's,
%% or named with why it is not; at 100, past the 10 at which a function's
%% other arguments are drawn at most, so that a row whose other argument
%% must follow its subject's size fails here as it fails in the bench
every_function_measured_test_() ->
    {timeout, 120, fun every_function_measured/0}.

every_function_measured() ->
    Rows = ern_measure:measured([100], once),
    ?assertEqual(length(ern_measure:entries()), length(Rows)),
    ?assertEqual([], [{iolist_to_binary(Display), Outcome}
                      || #{display := Display, outcome := Outcome} <- Rows,
                         not accounted(Outcome)]).

%% report Appendix E.0 rule 1: the host's side of a pure function is a call
%% compiled in a fun's body, as Ernest's side is compiled code that calls
%% the host, and no export applied, which meets the collector differently
%% where a BIF builds a large result
every_host_compiled_test() ->
    ?assertEqual([], [Display || Display := Host <- ern_measure:hosts(),
                                 erlang:fun_info(Host, type) =/= {type, local}]).

%% A function the machine timed, in a scenario or with another's, or one
%% that is no function or that no measurement can reach.
accounted({timed, _}) -> true;
accounted({system, _, _, _, _}) -> true;
accounted({within, _}) -> true;
accounted({not_measured, Reason}) ->
    lists:member(Reason, [<<"a top-level binding, no function">>, <<"reads standard input">>,
                          <<"reads a terminal">>, <<"ends the program, or faults the caller">>,
                          <<"acts on a peer, which a run of one node cannot reach">>]);
accounted(_) -> false.
