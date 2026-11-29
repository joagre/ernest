%% The error handler unit_costs's first call and old_code run under: a
%% unit's module not loaded is loaded from the form kept for it in a
%% persistent term, and the call goes on; anything else is the host's
%% handler's.
-module(reloader).
-export([undefined_function/3, undefined_lambda/3]).

undefined_function(Module, Function, Arguments) ->
    reload(Module),
    error_handler:undefined_function(Module, Function, Arguments).

undefined_lambda(Module, Function, Arguments) ->
    reload(Module),
    error_handler:undefined_lambda(Module, Function, Arguments).

reload(Module) ->
    case persistent_term:get({reloader, Module}, none) of
        {File, Beam} -> _ = code:load_binary(Module, File, Beam), ok;
        none -> ok
    end.
