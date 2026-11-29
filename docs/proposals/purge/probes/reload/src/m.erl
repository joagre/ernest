-module(m).
-export([mk/1]).
mk(X) -> fun(Y) -> X + Y end.
