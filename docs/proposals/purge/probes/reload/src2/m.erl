-module(m).
-export([mk/1, other/0]).
mk(X) -> fun(Y) -> X + Y end.
other() -> ok.
