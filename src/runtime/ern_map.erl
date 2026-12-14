%% The shims behind Map.get, Map.forEach and the walks of a Map and a Set
%% (report Appendix E.3, E.4, E.0 rule 1). The host's `maps:find/2`,
%% `maps:foreach/2` and `maps:next/1` answer `{ok, Value}` or `error`,
%% `ok`, and `{Key, Value, Iterator}` or `none`, no value of Ernest's; the
%% rest of Map's primitives are the `maps` module's own functions.
-module(ern_map).

-export([get/2, foreach/2, next/1]).

-spec get(map(), term()) -> {'Some', term()} | 'None'.
get(Map, Key) ->
    case Map of
        #{Key := Value} -> {'Some', Value};
        _ -> 'None'
    end.

%% The host's `maps:foreach/2`, which answers `ok`, answering Unit, since
%% the standard library's returns are not checked at the boundary that
%% turns a foreign function's `ok` into Unit (report §12.2, §8.4).
-spec foreach(fun((term(), term()) -> term()), map()) -> 'Unit'.
foreach(Function, Map) ->
    ok = maps:foreach(Function, Map),
    'Unit'.

%% The entry a host iterator of a map is at and the iterator past it, as an
%% Option, a Set's walk among it, a set being a map (report §12.2).
-spec next(maps:iterator()) -> {'Some', {term(), term(), maps:iterator()}} | 'None'.
next(Iterator) ->
    case maps:next(Iterator) of
        {Key, Value, Next} -> {'Some', {Key, Value, Next}};
        none -> 'None'
    end.
