%% What the host's re answers at the edges a shim would pass on: the
%% compiled pattern's own shape, the match limit, \C, and a replacement's
%% template.
%% OTP alone: erlc re_edges.erl && erl -noshell -run re_edges main
-module(re_edges).
-export([main/0]).

main() ->
    {ok, P} = re:compile(<<"(a)(x)?(b)?(y)?">>, [unicode]),
    show("the compiled pattern", P),
    show("groups 0 to 4 asked by number", re:run(<<"za">>, P, [{capture, [0, 1, 2, 3, 4], index}])),
    show("every match, offsets", re:run(<<"za zab">>, P, [global, {capture, all, index}])),
    Subject = <<(binary:copy(<<"a">>, 30))/binary, "b">>,
    {ok, B} = re:compile(<<"(a+)+$">>, [unicode]),
    timed("the limit, run", fun() -> re:run(Subject, B) end),
    timed("the limit, run with report_errors", fun() -> re:run(Subject, B, [report_errors]) end),
    timed("the limit, every match with report_errors",
          fun() -> re:run(Subject, B, [global, report_errors]) end),
    timed("the limit, replace", fun() -> re:replace(Subject, B, <<"x">>, [global, {return, binary}]) end),
    timed("the limit, split", fun() -> re:split(Subject, B, [{return, binary}]) end),
    show("replace with report_errors",
         raised(fun() -> re:replace(Subject, B, <<"x">>, [global, report_errors]) end)),
    show("\\C on é, the text", re:run(<<"é"/utf8>>, <<"\\C">>, [unicode, {capture, all, binary}])),
    show("\\C on é, offsets", re:run(<<"é"/utf8>>, <<"\\C">>, [unicode, global, {capture, all, index}])),
    Replace = fun(Template) ->
                      re:replace(<<"ab ab">>, <<"(a)(b)">>, Template, [global, unicode, {return, binary}])
              end,
    [show("replace by " ++ binary_to_list(Template), Replace(Template))
     || Template <- [<<"[&]">>, <<"[\\&]">>, <<"&lt;">>, <<"[\\2]">>, <<"[\\g{2}]">>, <<"[\\9]">>,
                     <<"[\\0]">>, <<"[\\\\]">>, <<"[\\x]">>, <<"[$1]">>]],
    show("replace by a function",
         re:replace(<<"ab ab">>, <<"(a)(b)">>,
                    fun(Whole, Groups) -> [<<"<">>, Whole, <<"|">>, lists:join(<<",">>, Groups), <<">">>] end,
                    [global, unicode, {return, binary}])),
    show("split by an empty match", re:split(<<"ab">>, <<"x*">>, [unicode, {return, binary}])),
    halt().

timed(What, F) ->
    T0 = erlang:monotonic_time(millisecond),
    Value = F(),
    io:format("~s: ~p (~p ms)~n", [What, Value, erlang:monotonic_time(millisecond) - T0]).

raised(F) ->
    try F() catch Class:Reason -> {Class, Reason} end.

show(What, Value) ->
    io:format("~s: ~p~n", [What, Value]).
