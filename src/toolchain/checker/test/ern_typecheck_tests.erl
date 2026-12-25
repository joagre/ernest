-module(ern_typecheck_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("parser/include/ern_ast.hrl").
-include_lib("checker/include/ern_types.hrl").
-include_lib("shared/include/ern_diagnostic.hrl").

check(Text) -> ern_typecheck:check_string(['M'], Text).

ok(Text) ->
    case check(Text) of
        {ok, _, _, _} -> ok;
        {error, Diagnostics} ->
            {error, [ern_diagnostic:short("", Diagnostic) || Diagnostic <- Diagnostics]}
    end.

%% The printed type of the declaration named Name.
type_of(Text, Name) ->
    {ok, _, #interface{values = Values}, _} = check(Text),
    Scheme = maps:get(['M', Name], Values),
    ern_types:format_scheme(Scheme, ern_typecheck:type_state(ern_typecheck:prelude_env())).

%% The printed type of the member Name of the type MemberOf.
member_type_of(Text, MemberOf, Name) ->
    {ok, _, #interface{values = Values}, _} = check(Text),
    Scheme = maps:get(ern_canonical:qualified(['M'], MemberOf, Name), Values),
    ern_types:format_scheme(Scheme, ern_typecheck:type_state(ern_typecheck:prelude_env())).

refusal(Text) ->
    {error, [#diagnostic{message = Message} | _]} = check(Text),
    Message.

refusal_and_help(Text) ->
    {error, [#diagnostic{message = Message, help = Help} | _]} = check(Text),
    {Message, Help}.

refusals(Text) ->
    {error, Diagnostics} = check(Text),
    [Message || #diagnostic{message = Message} <- Diagnostics].

%% A module that exports a type and its `toString` (report §11.5).
-define(MONEY, "export type Money = Money(Int)\n"
               "export fn toString(money : Money) : String = {\n"
               "    let Money(cents) = money;\n"
               "    Int.toString(cents)\n"
               "}\n").

%% The first diagnostic's message and help of Text, checked as M against
%% Interfaces.
refusal_and_help_against(Interfaces, Text) ->
    {ok, Declarations} = ern_parser:parse_string(Text),
    {error, [#diagnostic{message = Message, help = Help} | _]} =
        ern_typecheck:check(['M'], Declarations, Interfaces),
    {Message, Help}.

%% The interface of ?MONEY compiled as the module Money.
money_interface() ->
    {ok, _, Interface, _} = ern_typecheck:check_string(['Money'], ?MONEY),
    Interface.

%% The interface of the library Uri, as its build records it.
uri_interface() ->
    {ok, Erc} = file:read_file("build/libs/uri/uri.erc"),
    {ok, #{interface := Interface}} = ern_interface:read(Erc),
    Interface.

%%
%% Inference
%%

%% report §3.9
basic_inference_test() ->
    ?assertEqual("(Int) -> Int", type_of("export fn double(n) = n * 2", double)),
    ?assertEqual("(a) -> a", type_of("export fn id(x) = x", id)),
    ?assertEqual("(a, b) -> a", type_of("export fn first(x, y) = x", first)),
    ?assertEqual("((a) -> b receiving e, a) -> b receiving e",
                 type_of("export fn apply(f, x) = f(x)", apply)),
    ?assertEqual("(Int) -> Int",
                 type_of("export fn fact(n : Int) : Int = if n == 0 then 1 else n * fact(n - 1)",
                         fact)),
    ?assertEqual("((a) -> b receiving e, a, a) -> #(b, b) receiving e",
                 type_of("export fn map2(f, x, y) = #(f(x), f(y))", map2)),
    ?assertEqual("() -> List(a)", type_of("export fn namedEmpty() = { let xs = []; xs }",
                                          namedEmpty)).

%% report §3.9, §11.5: a parameter's function type whose effect variable
%% occurs nowhere else admits a function with any mailbox type, and one
%% with none, and the variable is printed; a result's is none, and is not.
%% A regression test, written after the code: the variable was made none
%% at generalization, and an argument that receives was refused
lone_effect_variable_test() ->
    Ignore = "export fn ignore(f : () -> Unit receiving e) : Int = 5\n"
             "fn receiver() : Unit receiving Int = receive { _ -> Unit }\n",
    ?assertEqual("(() -> Unit receiving e) -> Int", type_of(Ignore, ignore)),
    ?assertEqual(ok, ok(Ignore ++ "fn g() : Int = ignore(receiver)\n"
                                  "fn h() : Int = ignore(fn() = Unit)\n")),
    ?assertEqual("() -> (a) -> #(a, a)", type_of("export fn pair() = fn(x) = #(x, x)", pair)).

%% report §3.9, §11.5
constraints_are_inferred_and_printed_test() ->
    ?assertEqual("(a=, a=) -> Bool", type_of("export fn equal(a, b) = a == b", equal)),
    ?assertEqual("(a) -> a", type_of("export fn identity(x) = x", identity)).

%% report §3.9: a foreign fn whose mailbox type is a variable of its own
%% is process-only; one whose mailbox type is a parameter's callback's is
%% effect-polymorphic
foreign_effect_test() ->
    Own = "foreign fn tick(n : Int) : Int receiving m = \"erlang:abs/1\"\n"
          "export fn plain() : Int = tick(1)\n",
    {error, [#diagnostic{message = Message} | _]} = ern_typecheck:check_string(['M'], Own),
    ?assertEqual("tick needs a mailbox, and plain receives nothing", Message),
    Callback = "foreign fn each(xs : List(a), f : (a) -> Unit receiving e) : Unit receiving e ="
               " \"lists:foreach/2\"\n"
               "export fn plain(xs : List(Int)) : Unit = each(xs, fn(x) = Unit)\n"
               "export fn inProcess(xs : List(Int)) : Unit ="
               " each(xs, fn(x) = Io.println(Int.toString(x)))\n",
    ?assertMatch({ok, _, _, _}, ern_typecheck:check_string(['M'], Callback)).

%% report Appendix E.2, §3.9: `List.mapFold` carries its step's effect: a
%% step that receives makes the call receive, and one that receives
%% nothing leaves its caller without a mailbox. A regression test, written
%% after the code
map_fold_effect_test() ->
    ?assertEqual("(List(Int)) -> #(Int, List(Int))",
                 type_of("export fn sums(list : List(Int)) =\n"
                         "    List.mapFold(list, 0, fn(sum, n) = #(sum + n, sum))\n", sums)),
    ?assertEqual("(List(Int)) -> #(Int, List(Int)) receiving Int",
                 type_of("export fn taken(list : List(Int)) =\n"
                         "    List.mapFold(list, 0,\n"
                         "                 fn(sum, n) = receive { m -> #(sum + m, n * m) })\n",
                         taken)).

%% report §3.9: a type argument is a value position only where its
%% parameter occurs in a value position of the type's fields, so a variable
%% that occurs in H(e) and after `receiving` ranges over the mailbox types
%% and none, and `run` holds a callback that receives nothing and one that
%% receives alike. The argument of a type whose parameter is a field is a
%% value position, and the rule reaches through another type's fields and a
%% type's own. `run` was process-only, and a caller that receives nothing
%% was refused.
effect_only_type_argument_test() ->
    Source = "export type H(e) = H(f : (Int) -> Unit receiving e)\n"
             "export fn run(h : H(e), x : Int) : Unit receiving e = h.f(x)\n",
    ?assertEqual(ok, ok(Source ++ "fn usePlain() : Unit = run(H(f = fn(x) = Unit), 1)\n"
                        "fn useBox(a : Address(Int)) : Unit receiving Int ="
                        " run(H(f = fn(x) = receive { n -> send(a, x + n) }), 1)\n")),
    %% and prints as an effect variable does, in the module's own state
    {ok, _, #interface{values = Values}, Env} =
        check("export type H(e) = H(f : (Int) -> Unit receiving e)\n"
              "export fn run(h, x : Int) = { let H(f = g) = h; g(x) }\n"),
    ?assertEqual("(H(e), Int) -> Unit receiving e",
                 ern_types:format_scheme(maps:get(['M', run], Values),
                                         ern_typecheck:type_state(Env))),
    ?assertEqual(ok, ok(Source ++ "type K(e) = K(h : H(e)) | L(k : K(e))\n"
                        "fn go(k : K(e)) : Unit receiving e ="
                        " match k { K(=h) -> run(h, 1) | L(k = k2) -> go(k2) }\n"
                        "fn usePlain() : Unit = go(L(k = K(h = H(f = fn(x) = Unit))))\n")),
    ?assertEqual("run needs a mailbox, and usePlain receives nothing",
                 refusal("type V(e) = V(f : (Int) -> Unit receiving e, v : e)\n"
                         "fn run(h : V(e), x : Int) : Unit receiving e = h.f(x)\n"
                         "fn usePlain() : Unit = run(V(f = fn(x) = Unit, v = 1), 1)\n")).

%% report §3.9: a type argument whose parameter occurs in no field of its
%% type is a value position, as `m` of `Peer.Service(m)`: a variable that
%% stands there and after `receiving` ranges over types alone, so a call of
%% a function with it is never at none, and it prints as a value variable. A
%% caller written `: T` lets the variable stand where its body neither waits
%% nor has the variable's type (report §4.5), as it lets `self`'s, and is
%% refused where the callback it gives waits. A regression test: the report
%% left such a parameter in no position, and the checker took it for an
%% effect position, accepting usePlain and printing P(e); usePlain is
%% accepted again, at a type and not at none
phantom_type_argument_test() ->
    Source = "type P(e) = P(n : Int)\n"
             "fn run(p : P(e), f : (Int) -> Unit receiving e) : Unit receiving e = f(p.n)\n",
    ?assertEqual(ok, ok(Source ++ "fn usePlain() : Unit = run(P(n = 1), fn(x) = Unit)\n")),
    ?assertEqual("run needs a mailbox, and useWait receives nothing",
                 refusal(Source ++ "fn useWait() : Unit ="
                                   " run(P(n = 1), fn(x) = receive { n -> Unit })\n")),
    ?assertEqual(ok, ok(Source ++ "fn useBox(a : Address(Int)) : Unit receiving Int ="
                        " run(P(n = 1), fn(x) = send(a, x))\n")),
    ?assertEqual("the body does not have the declared result type: expected Int, found P(a)",
                 refusal("type P(e) = P(n : Int)\n"
                         "fn make() : P(e) = P(n = 1)\n"
                         "fn f() : Int = make()\n")).

%% report §5.4, §0 principle 3: `let _ = e` discards a value whatever `e`
%% is, a call's that acts on nothing among them, since the `_` shows it
%% unused, and such a call may still fault; an expression statement not of
%% type Unit is refused. A regression test, written after the code: the
%% toolchain accepted it while the report was silent
discard_whatever_test() ->
    ?assertEqual(ok, ok("fn checked(n : Int) : Int = if n < 0 then fault(\"negative\") else n\n"
                        "fn f(n : Int) : Unit = {\n"
                        "    let _ = 5;\n    let _ = checked(n);\n    let _ = self();\n"
                        "    Unit\n}\n")),
    ?assertEqual("this statement's value is discarded: expected Unit, found Int",
                 refusal("fn f() : Unit = {\n    5;\n    Unit\n}\n")).

%% report §3.9, §11.5: an annotation's effect variable stands for the
%% mailbox type a caller chooses, so a call that would bind it is refused
%% at the call, the annotation labeled, its help giving the function the
%% callee's mailbox type: in a function written `: T`, which receives
%% nothing, in one whose mailbox is another annotation's variable, and in
%% one whose mailbox is a type, either side the variable's. A regression
%% test, written after the code, where the error spanned the declaration
%% and had no help; it does not cover a lambda's annotation, whose
%% variables are the enclosing definition's too
annotation_mailbox_test() ->
    ?assertEqual({"f needs a mailbox, and g receives nothing",
                  "give g its mailbox type, `receiving e`"},
                 refusal_and_help("fn g(f : () -> Unit receiving e) : Unit = f()\n")),
    ?assertEqual("give g its mailbox type, `receiving m`",
                 (diagnostic("fn g(f : () -> Unit receiving m) : Unit = f()\n"))#diagnostic.help),
    ?assertMatch({error, [#diagnostic{span = {1, 43, _}, labels = [_]}]},
                 check("fn g(f : () -> Unit receiving e) : Unit = f()\n")),
    ?assertEqual({"f needs mailbox e, and the mailbox here is m", "declare h `receiving e`"},
                 refusal_and_help("fn h(f : () -> Unit receiving e) : Unit receiving m = f()\n")),
    ?assertMatch({error, [#diagnostic{span = {1, 55, _},
                                      labels = [{_, "h is declared `receiving m` here"}]}]},
                 check("fn h(f : () -> Unit receiving e) : Unit receiving m = f()\n")),
    ?assertEqual({"f needs mailbox e, and the mailbox here is Int", "declare k `receiving e`"},
                 refusal_and_help("fn k(f : () -> Unit receiving e) : Unit receiving Int ="
                                  " f()\n")),
    ?assertEqual({"f needs mailbox Int, and the mailbox here is m",
                  "declare l `receiving Int`"},
                 refusal_and_help("fn l(f : () -> Unit receiving Int) : Unit receiving m ="
                                  " f()\n")),
    ?assertEqual(ok, ok("fn g(f : () -> Unit receiving e) : Unit receiving e = f()\n")),
    ?assertEqual(ok, ok("fn g(f : () -> Unit receiving e) = f()\n")).

%% report §3.9, §6.9, §9.5: `restarting`'s mailbox type is its function's,
%% none for a function that receives nothing, which restarts in any process
%% and is called from a function that receives nothing; one that receives
%% makes its caller receive. A regression test, written after the code: it
%% was process-only, a restart emptying the mailbox, until the mark on every
%% action went (§6.9 restarts the process it runs in)
restarting_takes_the_function_s_mailbox_test() ->
    Limit = "RestartLimit(restarts = 1, within = 1000)",
    ?assertEqual(ok, ok("fn tryIt(n : Int) : Int = {\n"
                        "    let run = restarting(" ++ Limit ++ ", fn() = Unit);\n"
                        "    run();\n    n\n}\n")),
    ?assertEqual(ok, ok("fn tryIt() : Unit = restarting(" ++ Limit ++ ", fn() = Unit)()\n")),
    ?assertEqual("the callee needs a mailbox, and tryIt receives nothing",
                 refusal("fn tryIt() : Unit = restarting(" ++ Limit ++ ","
                         " fn() = receive { _ -> Unit })()\n")),
    %% report §3.9, Appendix E.15: a sleep takes no message, and receives
    %% nothing
    ?assertEqual(ok, ok("fn tryIt() : Unit = restarting(" ++ Limit ++ ","
                        " fn() = Clock.sleep(1))()\n")),
    ?assertEqual(ok, ok("fn serve() : Unit =\n"
                        "    restarting(" ++ Limit ++ ", fn() = Unit)()\n"
                        "fn start() : Unit = {\n"
                        "    let _ = spawn(restarting(" ++ Limit ++ ", fn() = Unit));\n"
                        "    Unit\n}\n")).

%% report §3.9: a function that receives nothing stands where one with a
%% mailbox type is expected, whether it is named, declared, annotated, a
%% parameter, a field, or a call's result, and in either order beside one
%% that receives; one that receives never stands where one that receives
%% nothing is expected. A regression test: a named function that received
%% nothing was refused where the same function written in place was
%% accepted
receiving_nothing_stands_for_a_mailbox_test() ->
    Types = "type Msg = Add(Int) | Up(next : (Int) -> Unit receiving Msg)\n"
            "type Hook = Hook(run : (Int) -> Unit)\n"
            "fn done(n : Int) : Unit = Unit\n"
            "fn quiet(n) = Unit\n"
            "fn later() : (Int) -> Unit = done\n"
            "fn both(f, g) = { f(1); g(2) }\n",
    Main = fun(Body) ->
               Types ++ "fn main() : Unit receiving Msg = { let a = self(); " ++ Body
                   ++ "; Unit }\n"
           end,
    ?assertEqual(ok, ok(Main("let _ = Up(next = done)"))),
    ?assertEqual(ok, ok(Main("let _ = Up(next = quiet)"))),
    ?assertEqual(ok, ok(Main("let _ = Up(next = later())"))),
    ?assertEqual(ok, ok(Main("let h = Hook(run = done); let _ = Up(next = h.run)"))),
    ?assertEqual(ok, ok(Main("both(done, fn(x) = receive { Add(n) -> send(a, Add(x + n)) })"))),
    ?assertEqual(ok, ok(Main("both(fn(x) = receive { Add(n) -> send(a, Add(x + n)) }, done)"))),
    ?assertEqual(ok, ok(Main("let _ = spawn(fn() = done(1))"))),
    ?assertEqual(ok, ok(Types ++ "fn wrap(f : (Int) -> Unit) : Msg = Up(next = f)\n")),
    %% a field selected before its record's type is known, and called in a
    %% process; a regression test: the selection, resolved after the call,
    %% was not opened, and the field that receives nothing was refused
    ?assertEqual(ok, ok(Main("List.forEach([Hook(run = done)],"
                             " fn(h) = { let _ = receive { n -> n }; h.run(1) })"))),
    ?assertEqual("the field run: expected (Int) -> Unit, found (a) -> Unit receiving e+ (a"
                 " function that receives nothing and one that receives do not match)",
                 refusal(Main("let _ = Hook(run = fn(x) = receive { _ -> Unit })"))),
    %% and a function that receives nothing prints without a mailbox type
    ?assertEqual("(Int) -> Unit", type_of("export fn done(n : Int) : Unit = Unit", done)).

%% report §3.9: only an expression's own function type takes a fresh effect
%% variable, so a function that receives nothing stands where one receiving
%% Msg is expected as a list's element, a field's value, a tuple's part, an
%% `if`'s branch and an identity's answer; one inside another type, a
%% list's, an Option's, a tuple's, a record's, a result's or a
%% parameter's, keeps its effect and is refused there. A top-level `let` of
%% a list of one closes the element's effect to none, so its list is
%% refused where a block's, whose element the use fixes, stands
widening_at_the_expression_s_own_type_test() ->
    Head = "type Msg = Add(Int)\ntype Box(a) = Box(item : a)\n"
           "fn done(n : Int) : Unit = Unit\nfn quiet(n : Int) : Unit = Unit\n"
           "fn id(x : a) : a = x\n",
    Receiving = "(Int) -> Unit receiving Msg",
    [?assertEqual({Body, ok}, {Body, ok(Head ++ "fn f(c : Bool) : " ++ Type ++ " = " ++ Body)})
     || {Type, Body} <- [{"List(" ++ Receiving ++ ")", "[done, quiet]"},
                         {"Box(" ++ Receiving ++ ")", "Box(item = done)"},
                         {"#(" ++ Receiving ++ ", Int)", "#(done, 1)"},
                         {"Box(" ++ Receiving ++ ")", "Box(item = if c then done else quiet)"},
                         {"Box(" ++ Receiving ++ ")", "Box(item = id(done))"}]],
    Kept = "(a function that receives nothing and one that receives do not match)",
    [?assertEqual("the body does not have the declared result type: expected " ++ Wanted
                  ++ ", found " ++ Plain ++ " " ++ Kept,
                  refusal(Head ++ "fn f(k : " ++ Plain ++ ") : " ++ Wanted ++ " = k"))
     || {Plain, Wanted} <- [{"List((Int) -> Unit)", "List(" ++ Receiving ++ ")"},
                            {"Option((Int) -> Unit)", "Option(" ++ Receiving ++ ")"},
                            {"#((Int) -> Unit, Int)", "#(" ++ Receiving ++ ", Int)"},
                            {"Box((Int) -> Unit)", "Box(" ++ Receiving ++ ")"},
                            {"() -> (Int) -> Unit", "() -> " ++ Receiving},
                            {"((Int) -> Unit) -> Unit", "(" ++ Receiving ++ ") -> Unit"}]],
    Run = "fn run(hs : List(" ++ Receiving ++ ")) : Unit = Unit\n",
    ?assertEqual(ok, ok(Head ++ Run ++ "fn f() : Unit = { let ds = [done]; run(ds) }\n")),
    ?assertEqual("the argument does not fit run: expected List(" ++ Receiving ++ "), found"
                 " List((Int) -> Unit) " ++ Kept,
                 refusal(Head ++ Run ++ "let ds = [done]\nfn f() : Unit = run(ds)\n")).

%% report §5.9, §6.3: a clause or an alternative that can match nothing
%% the clauses before it leave is an error, in `match` and in `receive`; a
%% guarded clause covers nothing, and a bitstring pattern judged is taken
%% to match anything. The label names the clause that completes the cover.
%% A regression test: every redundant clause was accepted
redundant_clause_test() ->
    Never = "this clause can never match",
    ?assertEqual(Never, refusal("fn f(x : Option(Int)) : Int ="
                                " match x { Some(n) -> n | None -> 0 | Some(1) -> 1 }")),
    ?assertEqual(Never, refusal("fn f(x : Int) : Int = match x { n -> n | 0 -> 1 }")),
    ?assertEqual(Never, refusal("fn f() : Int receiving Int = receive { n -> n | 5 -> 1 }")),
    ?assertEqual(Never,
                 refusal("fn f(b : Bool) : Int = match b { true -> 1 | false -> 2 | _ -> 3 }")),
    ?assertEqual("this alternative can never match",
                 refusal("fn f(x : Option(Int)) : Int ="
                         " match x { Some(_) or Some(1) -> 1 | None -> 0 }")),
    %% a guarded clause may fail, so what follows it is reached
    ?assertEqual(ok, ok("fn f(x : Int) : Int = match x { n when n > 0 -> n | 0 -> 1 | _ -> 2 }")),
    %% a guarded clause is itself redundant when unguarded ones cover it
    ?assertEqual(Never, refusal("fn f(x : Int) : Int = match x { _ -> 1 | n when n > 0 -> n }")),
    %% two bitstring clauses may differ by what their sizes decide
    ?assertEqual(ok, ok("fn f(b : Bytes) : Int ="
                        " match b { <<x>> -> x | <<x, _>> -> x | _ -> 0 }")),
    %% and one after a clause that matches every value can never match
    ?assertEqual(Never, refusal("fn f(b : Bytes) : Int = match b { _ -> 0 | <<x>> -> x }")),
    {error, [CoveredByOne | _]} = check("fn f(x : Int) : Int = match x { n -> n | 0 -> 1 }"),
    ?assertEqual([{{1, 33, {1, 34}}, "this pattern matches every value it would"}],
                 CoveredByOne#diagnostic.labels),
    {error, [CoveredByAll | _]} =
        check("fn f(b : Bool) : Int = match b { true -> 1 | false -> 2 | _ -> 3 }"),
    ?assertEqual([{{1, 46, {1, 51}},
                   "with those before it, this one matches every value it would"}],
                 CoveredByAll#diagnostic.labels),
    %% the label names the earliest clause with which the cover is
    %% complete, where a clause stands between it and the one refused
    {error, [CoveredByOneEarlier | _]} =
        check("fn f(x : Option(Int)) : Int ="
              " match x { Some(_) -> 1 | None -> 0 | Some(1) -> 2 }"),
    ?assertEqual([{{1, 41, {1, 48}}, "this pattern matches every value it would"}],
                 CoveredByOneEarlier#diagnostic.labels),
    {error, [CoveredByEarlier | _]} =
        check("fn f(p : #(Bool, Bool)) : Int = match p {"
              " #(true, true) -> 1 | #(false, true) -> 2 | #(_, false) -> 3 | #(_, true) -> 4 }"),
    ?assertEqual([{{1, 64, {1, 78}},
                   "with those before it, this one matches every value it would"}],
                 CoveredByEarlier#diagnostic.labels).

%% report §5.9: the checks that no clause is redundant and that the clauses
%% cover the scrutinee's type take time that grows with the clauses and not
%% with their square. Each shape is checked at 1,000 clauses and at 4,000,
%% and the host's count of reductions grows under eight times: integer
%% literals then `_`, a clause for each constructor of a type, and integer
%% literals whose last is refused as redundant. A regression test, seen to
%% fail without the mend: each clause was judged against every row before
%% it, each constructor of the type against every row, and the clause that
%% covers a redundant one found by a judgment of every run of rows from the
%% first, so the work grew 12 to 14 times.
clauses_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      Shapes = [{literals, fun literal_clauses/1, ok},
                                {constructors, fun constructor_clauses/1, ok},
                                {covered, fun covered_clauses/1, "this clause can never match"}],
                      Over = [{Name, One, Four}
                              || {Name, Shape, Answer} <- Shapes,
                                 One <- [check_reductions(Shape(1000), Answer)],
                                 Four <- [check_reductions(Shape(4000), Answer)],
                                 Four >= 8 * One],
                      ?assertEqual([], Over)
                  end}.

%% A `match` on Int of Count integer literals, then `_`.
literal_clauses(Count) ->
    ["fn f(x : Int) : Int = match x { ",
     lists:join(" | ", [[integer_to_list(Literal), " -> 1"] || Literal <- lists:seq(1, Count)]),
     " | _ -> 0 }\n"].

%% A type of Count constructors, and a `match` with a clause for each.
constructor_clauses(Count) ->
    Names = ["C" ++ integer_to_list(Index) || Index <- lists:seq(1, Count)],
    ["type T = ", lists:join(" | ", Names), "\n",
     "fn f(x : T) : Int = match x { ", lists:join(" | ", [[Name, " -> 1"] || Name <- Names]),
     " }\n"].

%% A `match` on Int of Count integer literals and the last again, which
%% only the clause before it covers.
covered_clauses(Count) ->
    ["fn f(x : Int) : Int = match x { ",
     lists:join(" | ", [[integer_to_list(Literal), " -> 1"] || Literal <- lists:seq(1, Count)]),
     " | ", integer_to_list(Count), " -> 2 | _ -> 0 }\n"].

%% The host's reductions of checking Text, whose answer is Answer: ok, or
%% its first diagnostic's message.
check_reductions(Text, Answer) ->
    {reductions, Before} = erlang:process_info(self(), reductions),
    Result = check(Text),
    {reductions, After} = erlang:process_info(self(), reductions),
    Answer = case Result of
                 {ok, _, _, _} -> ok;
                 {error, [#diagnostic{message = Message} | _]} -> Message
             end,
    After - Before.

%% report §5.4: a block is checked in time that grows with the names its
%% statements use and not with their square: of a function whose body is
%% a block of a `let` and a chain of `+` of what it binds, of 2,000
%% operands and of 8,000, the words the host allocates checking it are
%% under eight times as many at four times the operands. A regression
%% test: the uses free in a statement, which the check that a local fn is
%% used after the lets it references reads, were gathered by copying those
%% before each, so the work grew about N times.
block_chain_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      One = block_chain_allocated(2000),
                      Four = block_chain_allocated(8000),
                      ?assert(Four < 8 * One)
                  end}.

%% The words allocated checking a function whose body is a block of a
%% `let` and a chain of `+` of what it binds, of Count operands after the
%% first.
block_chain_allocated(Count) ->
    block_allocated(["fn f(x : Int) : Int = {\n    let y = x;\n    y",
                     lists:duplicate(Count, "\n        + y"), "\n}\n"]).

%% report §5.4, §3.9: a block's local fns are read and inferred in time
%% that grows with the block and not with its square: of a block of local
%% fns each naming the next, and of one of `let`s each calling a local fn
%% declared below them, of 500 fns and of 2,000, the words the host
%% allocates checking it are under eight times as many at four times the
%% fns. A regression test: the fns each one reaches were walked for every
%% waiting fn at every declaration, and the `let`s in force were sorted
%% for every fn, so a chain of 400 fns took four seconds, and the `let`s
%% grew eight times at four times the fns
local_fns_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      [?assert(local_fns_allocated(Shape, 2000)
                               < 8 * local_fns_allocated(Shape, 500))
                       || Shape <- [chain, lets_above]]
                  end}.

%% The words allocated checking a function whose body is a block of Count
%% local fns, each naming the next, or each called by a `let` above them.
local_fns_allocated(chain, Count) ->
    Fns = [io_lib:format("    fn g~b() = g~b();\n", [I, I + 1]) || I <- lists:seq(1, Count - 1)],
    block_allocated(["fn f() : Int = {\n", Fns, io_lib:format("    fn g~b() = 1;\n", [Count]),
                     "    g1()\n}\n"]);
local_fns_allocated(lets_above, Count) ->
    Lets = [io_lib:format("    let a~b = h~b(~b);\n", [I, I, I]) || I <- lists:seq(1, Count)],
    Fns = [io_lib:format("    fn h~b(x) = x;\n", [I]) || I <- lists:seq(1, Count)],
    block_allocated(["fn f() : Int = {\n", Lets, Fns, "    0\n}\n"]).

%% The words allocated checking Text, which builds.
block_allocated(Text) ->
    ern_helpers:allocated(fun() -> {ok, _, _, _} = check(Text) end).

%% report §5.9, §6.3: a guard is read neither for redundancy nor for
%% coverage: a clause whose guard is the literal `false` builds, in `match`
%% and in `receive`, as one whose guard is `true`, `!true` or a name bound
%% to `false` does, and a guarded clause still covers nothing
guard_is_not_read_test() ->
    Guarded = ["fn f(x : Int) : Int = match x { x when false -> x | _ -> 0 }",
               "fn f(x : Int) : Int = match x { 0 when (false) -> 1 | _ -> 0 }",
               "fn f(x : Option(Int)) : Int ="
               " match x { Some(1) or Some(2) when false -> 1 | Some(n) -> n | None -> 0 }",
               "fn f() : Unit receiving Int ="
               " receive { _ when false -> Unit | after 100 -> Unit }",
               "fn f(x : Int) : Int = match x { n when true -> n | _ -> 0 }",
               "fn f(b : Bool) : Int = match b { x when x == false -> 1 | _ -> 0 }",
               "fn f(x : Int) : Int = match x { n when !true -> n | _ -> 0 }",
               "let off = false\n"
               "fn f(x : Int) : Int = match x { n when off -> n | _ -> 0 }",
               "fn f() : Unit receiving Bool ="
               " receive { x when x == false -> Unit | after 100 -> Unit }"],
    [?assertEqual({Program, ok}, {Program, ok(Program)}) || Program <- Guarded],
    ?assertEqual("match on Int is not exhaustive; missing _",
                 refusal("fn f(x : Int) : Int = match x { n when true -> n }")),
    %% a guard does not hide a clause or an alternative an earlier one covers
    ?assertEqual("this clause can never match",
                 refusal("fn f(x : Int) : Int = match x { _ -> 0 | n when false -> n }")),
    ?assertEqual("this alternative can never match",
                 refusal("fn f(x : Option(Int)) : Int ="
                         " match x { Some(_) or Some(1) when false -> 1 | Some(n) -> n"
                         " | None -> 0 }")).

%% report §6.3, §5.9, §5.11: a `receive`'s patterns are typed against the
%% mailbox type, a bitstring's making it Bytes, its size seeing an earlier
%% segment; coverage is not required; the alternatives of a clause bind the
%% same variables, and one that can match nothing is refused, as in a
%% `match`; the `after` time is an Int of milliseconds. Written after the
%% code
receive_patterns_test() ->
    Msg = "type Msg = A(Int) | B(Int) | C\n",
    ?assertEqual("the pattern does not fit the value: expected Int, found String",
                 refusal("fn f() : Unit receiving Int = receive { \"s\" -> Unit }\n")),
    ?assertEqual("() -> Int receiving Bytes",
                 type_of("export fn f() = receive { <<n, _:bytes>> -> n }\n", f)),
    ?assertEqual("() -> Bytes receiving Bytes",
                 type_of("export fn f() = receive { <<k, body:size(k)-bytes>> -> body }\n", f)),
    ?assertEqual(ok, ok(Msg ++ "fn f() : Unit receiving Msg = receive { C -> Unit }\n")),
    ?assertEqual(ok, ok(Msg ++ "fn f() : Int receiving Msg = receive { A(n) or B(n) -> n }\n")),
    ?assertEqual("the alternatives of a clause bind different variables: n is bound by the"
                 " first alternative and not by this one",
                 refusal(Msg ++ "fn f() : Int receiving Msg = receive { A(n) or B(m) -> 1 }\n")),
    ?assertEqual("this alternative can never match",
                 refusal(Msg ++ "fn f() : Int receiving Msg = receive { A(_) or A(1) -> 1 }\n")),
    ?assertEqual("the `after` time is in milliseconds: expected Int, found String",
                 refusal("fn f() : Unit receiving Int ="
                         " receive { n -> Unit | after \"x\" -> Unit }\n")).

%% report Appendix A, §5.9: `match` and `receive` are primaries, so each
%% stands as an operand and is typed there, and a pattern's number literal
%% may be negative. Written after the code
match_and_receive_as_operands_test() ->
    ?assertEqual("(Int, Option(Int)) -> Bool",
                 type_of("export fn f(n : Int, x : Option(Int)) ="
                         " n > 0 && match x { Some(_) -> true | None -> false }\n", f)),
    ?assertEqual("() -> Int receiving Int",
                 type_of("export fn f() = 1 + receive { n -> n }\n", f)),
    ?assertEqual("(Int, Float) -> String",
                 type_of("export fn f(n : Int, x : Float) = match #(n, x) {"
                         " #(-1, _) -> \"minus one\" | #(_, -1.5) -> \"below\" | _ -> \"other\""
                         " }\n", f)).

%% report §4.7, §3.10, §9.2: a foreign type's parameter written `k=` puts
%% the equality constraint on its argument wherever the type is written,
%% as Map's key has it. A regression test: a table keyed by functions was
%% accepted, and the host compared the keys
foreign_type_equality_test() ->
    Source = "export foreign type T(k=, v)\n"
             "foreign fn mk() : T(k, v) = \"m:mk/0\"\n"
             "foreign fn put(t : T(k, v), key : k, value : v) : T(k, v) = \"m:put/3\"\n",
    ?assertEqual(ok, ok(Source ++ "fn f() = put(mk(), 1, 2)\n")),
    %% reported at the first place that needs it, `put`'s second argument,
    %% put's type in the label showing the key's restriction (§11.5)
    ?assertEqual("(Int) -> Int, a function type, does not support equality, which put requires"
                 " of its second argument",
                 refusal(Source ++ "fn f() = put(mk(), fn(x : Int) : Int = x, 2)\n")),
    %% a parameter without `=` asks nothing
    ?assertEqual(ok, ok(Source ++ "fn f() = put(mk(), 1, fn(x : Int) : Int = x)\n")),
    %% the constraint shows in a type that names the parameter (report §4.7)
    ?assertEqual("(a=, b) -> M.T(a=, b)",
                 type_of(Source ++ "export fn g(key, value) = put(mk(), key, value)\n", g)).

%% report §4.8: `!` is negation on Bool
not_operator_test() ->
    ?assertEqual("(Bool) -> Bool", type_of("export fn flip(b) = !b", flip)),
    ?assertEqual("(Bool, Bool) -> Bool", type_of("export fn nand(a, b) = !(a && b)", nand)),
    ?assertEqual("the operand of `!`: expected Bool, found Int", refusal("fn f() = !3")).

%% report §4.8, §11.5: the help that asks for an annotation names the
%% local whose annotation fixes the operand's type, the root of a chain of
%% selections, with its kind and its form, and asks for it where no local
%% is
operators_need_a_determined_operand_type_test() ->
    ?assertEqual({"the operand type of `+` is not determined",
                  "annotate the parameter, `n : ...`"},
                 refusal_and_help("fn twice(n) = n + n")),
    ?assertEqual({"the operand type of `/` is not determined",
                  "annotate the parameter, `line : ...`"},
                 refusal_and_help("fn f() : Unit = {\n"
                                  "    let ratio = fn(line) = Int.toString(line.total"
                                  " / line.count);\n"
                                  "    Unit\n}\n")),
    ?assertEqual({"the operand type of `+` is not determined",
                  "annotate the local, `let x : ... = ...`"},
                 refusal_and_help("fn f(g) : Unit = {\n"
                                  "    let x = g();\n"
                                  "    let y = x + x;\n"
                                  "    Unit\n}\n")),
    ?assertEqual({"the operand type of `+` is not determined",
                  "annotate the value where it is bound"},
                 refusal_and_help("fn twice(f) = f() + f()")),
    ?assertEqual("(Int) -> Int", type_of("export fn twice(n : Int) = n + n", twice)),
    ?assertEqual("(Float) -> Float", type_of("export fn f(x : Float) = x + x", f)),
    ?assertEqual("(Float) -> Float", type_of("export fn f(x : Float) = -x * 2.0 / 0.5", f)),
    ?assertEqual("`%` is not defined on Float", refusal("fn f(x : Float) = x % x")),
    %% report §5.1, §11.5: prefix `-` is negate, refused as negation
    ?assertEqual("negation is not defined on String", refusal("fn f(x : String) = -x")),
    %% report §4.8: strings are joined by `<>`, and a number joined to one
    %% is made a string first; report §11.5: the help writes the call on
    %% the number, the right operand or the left
    ?assertEqual({"`+` is not defined on String", "`<>` joins two strings"},
                 refusal_and_help("fn f(s : String) = s + s")),
    ?assertEqual({"both operands of `<>` must have the same type: expected String, found Int",
                  "write `Int.toString(n)`"},
                 refusal_and_help("fn f(s : String, n : Int) = s <> n")),
    ?assertEqual({"both operands of `<>` must have the same type: expected Float, found String",
                  "write `Float.toString(x)`"},
                 refusal_and_help("fn f(s : String, x : Float) = x <> s")),
    ?assertEqual({"`-` is not defined on String", undefined},
                 refusal_and_help("fn f(s : String) = s - s")),
    %% report §4.8: the operand type comes from the operands, not from where
    %% the result goes, since a user operator's result may differ from them
    ?assertEqual({"the operand type of `<>` is not determined",
                  "annotate the parameter, `a : ...`"},
                 refusal_and_help("fn cat(a, b) = a <> b <> \"!\"")),
    ?assertEqual("(String, String) -> String",
                 type_of("export fn cat(a : String, b) = a <> b <> \"!\"", cat)),
    ?assertEqual("`<>` is not defined on Int", refusal("fn f(x : Int) = x <> x")),
    ?assertEqual("(Int, Int) -> Bool", type_of("export fn lt(a : Int, b) = a < b", lt)),
    ?assertEqual("(Bool, Bool) -> Bool", type_of("export fn f(a : Bool, b) = a < b", f)),
    ?assertEqual("`<` needs Set(Int).compare, and Set(Int) has no compare",
                 refusal("fn f(a : Set(Int), b) = a < b")).

%% report §4.8, §3.5, §6.3, §11.5: a value whose type is that of the
%% messages a `receive` takes, or a part of it, which a pattern's variable
%% holds and no annotation reaches, is asked for the mailbox type of the
%% function the `receive` stands in, the `receive` labeled, and a field
%% read on the whole message for a constructor's pattern too. A regression
%% test, written after the code: the request was to annotate the pattern's
%% variable, which takes no annotation. The first line names the function
%% the `receive` stands in, a `fn`, the local a lambda is bound to, or the
%% lambda (§4.8)
undetermined_message_test() ->
    ?assertMatch(#diagnostic{message = "the type whose field at is read is not determined in"
                                       " pick",
                             span = {3, 42, _},
                             labels = [{{3, 23, _}, "this `receive` takes the message"}],
                             help = "give pick its mailbox type, `receiving ...`, or match the"
                                    " message with a constructor's pattern"},
                 diagnostic("type B = B(at : Int)\n"
                            "fn main() : Unit receiving B = {\n"
                            "    let pick = fn() = receive { a when a.at > 1 -> a.at };\n"
                            "    Io.println(Int.toString(pick()))\n}\n")),
    ?assertMatch(#diagnostic{message = "the operand type of `+` is not determined in the lambda",
                             help = "give the lambda its mailbox type, `receiving ...`"},
                 diagnostic("fn f() : Int = { let p = spawn(fn() = receive { a -> a + a }); 1 }")),
    ?assertMatch(#diagnostic{message = "the type whose field at is read is not determined in g",
                             help = "give g its mailbox type, `receiving ...`, or match the"
                                    " message with a constructor's pattern"},
                 diagnostic("fn f() = { fn g() = receive { a -> a.at }; 1 }")),
    ?assertEqual({"the type whose field at is read is not determined in pick",
                  "give pick its mailbox type, `receiving ...`, or match the message with a"
                  " constructor's pattern"},
                 refusal_and_help("fn pick() = receive { a -> a.at }")),
    ?assertEqual({"the type whose field at is read is not determined in pick",
                  "give pick its mailbox type, `receiving ...`"},
                 refusal_and_help("fn pick() = receive { Some(a) -> a.at }")),
    ?assertEqual({"the operand type of `+` is not determined in twice",
                  "give twice its mailbox type, `receiving ...`"},
                 refusal_and_help("fn twice() = receive { a -> a + a }")),
    ?assertEqual({"the operand type of `<` is not determined in first",
                  "give first its mailbox type, `receiving ...`"},
                 refusal_and_help("fn first() = receive { #(a, b) when a < b -> a }")),
    ?assertEqual(ok, ok("type B = B(at : Int)\n"
                        "fn pick() = receive { B(=at) -> at }")),
    ?assertEqual("the type whose field at is read is not determined",
                 refusal("fn pick() = { let read = fn(a) = a.at; 1 }")).

%% report §4.8: an operator's operand type is resolved once the definition
%% is inferred, from either operand; `[]` and a lambda's use determine it as
%% well as a literal; a local fn is a definition of its own, so its
%% operands must be determined inside it, where a lambda's may come from
%% its use in the enclosing definition; and an operator's result does not
%% determine its operands. A regression test: the checker conformed before
%% it was written. It does not cover a mutually recursive group.
operator_operand_sources_test() ->
    ?assertEqual("(Int, Int) -> Int", type_of("export fn f(a, b : Int) = a + b", f)),
    ?assertEqual("(List(a)) -> List(a)", type_of("export fn g(xs) = xs <> []", g)),
    ?assertEqual("the operand type of `+` is not determined",
                 refusal("fn h(n : Int) = { fn dbl(x) = x + x; dbl(n) }")),
    %% report §4.6: a `let` of a lambda is generalized as a local `fn` is,
    %% so its operator's operand type is fixed in the lambda or annotated
    ?assertEqual("the operand type of `+` is not determined",
                 refusal("fn h(n : Int) = { let dbl = fn(x) = x + x; dbl(n) }")),
    ?assertEqual("(Int) -> Int",
                 type_of("export fn h(n : Int) = { let dbl = fn(x : Int) = x + x; dbl(n) }", h)),
    ?assertEqual("the operand type of `+` is not determined",
                 refusal("fn h(a) = { let x = a + a; Int.abs(x) }")).

%% report §4.6, §3.9: a `let` of a lambda to a name is generalized, as a
%% local `fn` is, so it serves two types; a variable its annotation names
%% first is rigid. A regression test, written with the rule: the binding
%% was monomorphic; and one of its own, where a name new in the lambda's
%% annotation was the lambda's and not rigid, so `fn(x : a) : a = x + 1`
%% made `a` an Int
lambda_let_generalized_test() ->
    ?assertEqual(ok, ok("fn f() = { let id = fn(x) = x; #(id(1), id(\"a\")) }")),
    ?assertEqual(ok, ok("fn f() = { let id = fn(x : a) : a = x; #(id(1), id(\"a\")) }")),
    ?assertEqual("both operands of `+` must have the same type: expected a, found Int",
                 refusal("fn f() = { let g = fn(x : a) : a = x + 1; g(2) }")),
    ?assertEqual(ok, ok("export let id = fn(x : a) : a = x")),
    %% any other block binding stays monomorphic
    ?assertMatch("the argument does not fit f" ++ _,
                 refusal("fn g() = { let f = List.reverse; #(f([1]), f([\"a\"])) }")).

%% report §4.8, §3.10: a user type's own operator and its compare resolve
%% against the operand type; the result is the operator's, and an
%% ordering is a Bool; a type without the member has no operator
user_type_operators_test() ->
    Vec = "export type Vec = Vec(Int)\nexport fn Vec.+(Vec(a), Vec(b)) : Vec = Vec(a + b)\n"
          "export fn Vec.*(Vec(a), Vec(b)) : Float = Int.toFloat(a * b)\n"
          "export fn Vec.compare(Vec(a), Vec(b)) : Ordering = compare(a, b)\n",
    ?assertEqual("(M.Vec, M.Vec) -> M.Vec", type_of(Vec ++ "export fn f(a : Vec, b) = a + b", f)),
    ?assertEqual("(M.Vec, M.Vec) -> Float",
                 type_of(Vec ++ "export fn f(a : Vec, b) = (a * b) + 1.0", f)),
    ?assertEqual("(M.Vec, M.Vec) -> Bool",
                 type_of(Vec ++ "export fn f(a : Vec, b) = a < b || a >= b", f)),
    %% the operand type learned later in the definition resolves the operator
    ?assertEqual("(M.Vec, M.Vec) -> Float",
                 type_of(Vec ++ "export fn f(a, b) = { let c = a * b; let d : Vec = a; c }", f)),
    %% a member declared after its user, and one using its own operator on Int
    ?assertEqual("(M.Vec, M.Vec) -> M.Vec",
                 type_of("export fn f(a : Vec, b) = a + b\n" ++ Vec, f)),
    ?assertEqual("`-` is not defined on Vec", refusal(Vec ++ "fn f(a : Vec, b) = a - b")),
    %% report §5.1, §11.5: prefix `-` is negate, refused as negation
    ?assertEqual({"negation is not defined on Vec", "`fn Vec.negate` declares it"},
                 refusal_and_help(Vec ++ "fn f(a : Vec) = -a")),
    %% report §5.1: prefix - is negate in the operand type's namespace
    ?assertEqual("(M.Vec) -> M.Vec",
                 type_of(Vec ++ "export fn Vec.negate(Vec(a)) : Vec = Vec(-a)\n"
                         "export fn f(a : Vec) = -a", f)),
    %% report §8.5: a let is not on a cycle through an operator it does not use
    ?assertEqual(ok, ok("export type Vec = Vec(Int)\nlet scale = 2 + 1\n"
                        "export fn Vec.+(Vec(a), Vec(b)) : Vec = Vec(a + b * scale)\n")).

%% report §11.5, §5.1: a prefix `-` on a type without `negate` is refused
%% as negation, with the help that declares the member on a type the module
%% or, at the prompt, the session declares, and with none on any other,
%% another module's type, `String`, `List(Int)` and a function among them;
%% an operator on a type without its member is refused naming the
%% operator, with no help. A regression test: `-a` on a type with `-` and
%% no `negate` was refused as `` `-` is not defined on Distance ``
negation_named_in_its_refusal_test() ->
    Distance = "export type Distance = Distance(Int)\n"
               "export fn Distance.-(Distance(a), Distance(b)) : Distance = Distance(a - b)\n",
    Declares = "`fn Distance.negate` declares it",
    ?assertEqual({"negation is not defined on Distance", Declares},
                 refusal_and_help(Distance ++ "fn f(d : Distance) : Distance = -d\n")),
    ?assertEqual(ok, ok(Distance ++ "fn f(d : Distance) : Distance = d - d\n")),
    ?assertEqual({"`-` is not defined on Plain", undefined},
                 refusal_and_help("type Plain = Plain(Int)\n"
                                  "fn f(p : Plain) : Plain = p - p\n")),
    ?assertEqual({"negation is not defined on A.Distance", undefined},
                 imported_refusal_and_help(Distance,
                                           "fn f(d : A.Distance) : A.Distance = -d\n")),
    [?assertEqual({Source, Message, undefined},
                  begin
                      {Refused, Help} = refusal_and_help(Source),
                      {Source, Refused, Help}
                  end)
     || {Source, Message} <- [{"fn f(s : String) : String = -s\n",
                               "negation is not defined on String"},
                              {"fn f(list : List(Int)) : List(Int) = -list\n",
                               "negation is not defined on List(Int)"},
                              {"fn f(g : (Int) -> Int) = -g\n",
                               "negation is not defined on (Int) -> Int"}]],
    %% report §11.2: an input at the prompt, on a type an earlier input of
    %% the session declares
    {ok, _, Interface, _} = ern_typecheck:check_string(['Session1'], Distance),
    {ok, [Input]} = ern_parser:parse_string("fn input() = -Distance(1)"),
    Session = #{types => #{'Distance' => ['Session1', 'Distance']},
                constructors => #{'Distance' => ['Session1', 'Distance']}},
    ?assertMatch({error, [#diagnostic{message = "negation is not defined on Distance",
                                      help = Declares}]},
                 ern_typecheck:check(['$Input2'], [Input#fn_declaration{name = '$input'}],
                                     [Interface], Session, ern_typecheck:prelude_env())).

%% report §4.8: a member named by an operator has the type (T, T) -> R for
%% its type T, T.compare the type (T, T) -> Ordering, and T.negate the type
%% (T) -> R, each receiving nothing; another shape is an error at the
%% declaration; the type's arguments may be any, the same in both
%% parameters. A regression test: a wrong arity, a wrong parameter, and a
%% wrong result of compare were reported at a use, the body's own `<`
%% among them, and a member with a mailbox type was accepted.
operator_member_shape_test() ->
    Vec = "export type Vec = Vec(Int)\n",
    ?assertEqual("Vec.negate must have the type (Vec) -> Vec, not (Vec, Vec) -> Vec",
                 refusal(Vec ++ "export fn Vec.negate(Vec(a), Vec(b)) : Vec = Vec(-a)\n")),
    ?assertEqual("Vec.compare must have the type (Vec, Vec) -> Ordering, not (Vec, Vec) -> Int",
                 refusal(Vec ++ "export fn Vec.compare(Vec(a), Vec(b)) : Int = a - b\n")),
    ?assertEqual("Vec.+ must have the type (Vec, Vec) -> Vec, not (Vec, Int) -> Vec",
                 refusal(Vec ++ "export fn Vec.+(Vec(a), b : Int) : Vec = Vec(a + b)\n")),
    ?assertEqual("Vec.* must have the type (Vec, Vec) -> Int, not (Int, Vec) -> Int",
                 refusal(Vec ++ "export fn Vec.*(a : Int, Vec(b)) : Int = a * b\n")),
    ?assertEqual("Vec.- must have the type (Vec, Vec) -> Vec,"
                 " not (Vec, Vec) -> Vec receiving Never",
                 refusal(Vec ++ "export fn Vec.-(Vec(a), Vec(b)) : Vec receiving Never ="
                         " Vec(a - b)\n")),
    ?assertEqual("Vec.<> must have the type (Vec, Vec) -> Vec, not (Vec, Vec) -> Vec receiving m+",
                 refusal(Vec ++ "export fn Vec.<>(Vec(a), Vec(b)) : Vec receiving m ="
                         " { receive { _ -> Unit }; Vec(a + b) }\n")),
    %% a member may send and print, as a guard may (§4.8, §5.9)
    ?assertEqual(ok, ok("export type Note = Note(Int)\n"
                        "export fn Note.+(Note(a), Note(b)) : Note ="
                        " { Io.println(\"added\"); Note(a + b) }\n")),
    {error, [#diagnostic{help = Help} | _]} =
        check(Vec ++ "export fn Vec.compare(Vec(a), Vec(b)) : Int = a - b\n"),
    ?assertEqual("compare takes two values of its type, returns an Ordering, and receives nothing",
                 Help),
    %% the type's arguments are any, one in both parameters
    Box = "export type Box(a) = Box(List(a))\n",
    ?assertEqual(ok, ok(Box ++ "export fn Box.<>(Box(a), Box(b)) = Box(a <> b)\n")),
    ?assertEqual(ok, ok(Box ++ "export fn Box.*(x : Box(Int), y : Box(Int)) : Int = 1\n")),
    ?assertEqual("Box.<> must have the type (Box(a), Box(a)) -> Box(a),"
                 " not (Box(a), Box(b)) -> Box(a)",
                 refusal(Box ++ "export fn Box.<>(x : Box(a), y : Box(b)) : Box(a) = x\n")),
    %% an inferred signature is read as it is inferred
    ?assertEqual(ok, ok(Vec ++ "export fn Vec.negate(Vec(a)) = Vec(-a)\n")).

%% report §4.8, §9.6, Appendix H: the standard library module of a prelude
%% type declares the type's members with its name, of the same shapes as a
%% user type's, each under the module's namespace by the type's name and
%% its own joined by `.`. A regression test for
%% the standard library's modules, which conform; it does not cover a
%% foreign fn member.
builtin_member_shape_test() ->
    Check = fun(Text) ->
                case ern_typecheck:check_string(['Int'], Text) of
                    {ok, _, _, _} -> ok;
                    {error, [#diagnostic{message = Message} | _]} -> Message
                end
            end,
    ?assertEqual(ok, Check("export fn Int.compare(a : Int, b : Int) : Ordering = Equal\n")),
    ?assertEqual("Int.compare must have the type (Int, Int) -> Ordering, not (Int, Int) -> Int",
                 Check("export fn Int.compare(a : Int, b : Int) : Int = 0\n")),
    ?assertEqual("Int.negate must have the type (Int) -> Int, not (Int, Int) -> Int",
                 Check("export fn Int.negate(a : Int, b : Int) : Int = a\n")),
    ?assertEqual("Int.+ must have the type (Int, Int) -> Int, not (Int, Float) -> Int",
                 Check("export fn Int.+(a : Int, b : Float) : Int = a\n")),
    {ok, _, #interface{values = Values}, _} =
        ern_typecheck:check_string(['Int'], "export fn Int.compare(a : Int, b : Int) : Ordering ="
                                            " Equal\nexport fn Int.negate(a : Int) : Int = a\n"),
    ?assertEqual([['Int', 'Int.compare'], ['Int', 'Int.negate']], lists:sort(maps:keys(Values))).

%% report §4.8, §4.2, Appendix H: in a prelude type's module the member
%% `fn Int.compare` is no name a body writes, as any member is: `compare`
%% there is the prelude's, which hides nothing, and `Int.compare` names the
%% member. A `compare` or a `negate` declared unprefixed is an ordinary
%% value of the module, with no member's shape, which hides the prelude's
%% there; exported or not, and beside the member, it is the module's and no
%% member, its qualified name `['Int', compare]` and the member's `['Int',
%% 'Int.compare']`
prelude_type_member_test() ->
    Check = fun(Text) ->
                case ern_typecheck:check_string(['Int'], Text) of
                    {ok, _, _, _} -> ok;
                    {error, [#diagnostic{message = Message, help = Help} | _]} -> {Message, Help}
                end
            end,
    Member = "export fn Int.compare(a : Int, b : Int) : Ordering = Equal\n",
    ?assertEqual(ok, Check(Member ++ "export fn f(a : String, b : String) : Ordering ="
                                     " compare(a, b)\n")),
    ?assertEqual({"Prelude.compare is written only where the module hides the prelude's compare",
                  "write `compare`"},
                 Check(Member ++ "export fn g(a : Int, b : Int) : Ordering ="
                                 " Prelude.compare(a, b)\n")),
    ?assertEqual({"`Int.compare` names a member, which an expression reaches through `compare`",
                  "write `compare(a, b)`"},
                 Check(Member ++ "export fn g(a : Int, b : Int) : Ordering = Int.compare(a, b)\n")),
    ?assertEqual(ok, Check("fn compare(a : Int) : Int = a\n"
                           "export fn f(a : Int) : Int = compare(a)\n")),
    ?assertEqual({"the argument does not fit compare: expected Int, found String", undefined},
                 Check("fn compare(a : Int, b : Int) : Ordering = Equal\n"
                       "export fn f(a : String, b : String) : Ordering = compare(a, b)\n")),
    ?assertEqual(ok, Check("export fn compare(a : Int, b : Int) : Ordering = Equal\n")),
    ?assertEqual(ok, Check("export let negate = 1\n")),
    ?assertEqual(ok, Check(Member ++ "fn compare(a : Int, b : Int) : Ordering = Less\n")),
    {ok, _, #interface{values = Values}, _} =
        ern_typecheck:check_string(['Int'], Member ++ "export fn compare(a : Int, b : Int) :"
                                                      " Ordering = Less\n"),
    ?assertEqual([['Int', 'Int.compare'], ['Int', compare]], lists:sort(maps:keys(Values))).

%% report §4.8, §3.9: an operator's member is checked when first demanded,
%% so a helper both the member and another definition use keeps its
%% polymorphism, a member and a helper may use each other, and a member
%% that fails leaves its users with their own types
operator_member_on_demand_test() ->
    Vec = "export type Vec = Vec(Int)\n",
    %% pair is polymorphic in x; Vec.+ uses it at Vec and f at String
    ?assertEqual("(M.Vec, M.Vec) -> #(String, Int)",
                 type_of(Vec ++ "export fn f(a : Vec, b) = { let _ = a + b; pair(\"s\", 2) }\n"
                         "fn pair(x, n : Int) = #(x, n + 1)\n"
                         "export fn Vec.+(Vec(a), Vec(b)) : Vec = {"
                         " let #(v, _) = pair(Vec(a + b), 1); v }\n", f)),
    %% norm uses Vec.+, and Vec.+ uses norm
    ?assertEqual("(M.Vec) -> M.Vec",
                 type_of(Vec ++ "export fn norm(v : Vec) = v + Vec(1)\n"
                         "export fn Vec.+(Vec(a), Vec(b)) : Vec ="
                         " if a == 0 then norm(Vec(b)) else Vec(a + b)\n", norm)),
    %% one error, in the member; its user keeps its own type
    Messages = refusals(Vec ++ "export fn f(a : Vec, b) = a + b\n"
                        "export fn Vec.+(Vec(a), Vec(b)) : Vec = Vec(a <> b)\n"),
    ?assertEqual(["`<>` is not defined on Int"], Messages).


%% report §4.2, §11.5: an error at a use of a name the module's own
%% declaration hides from the prelude labels that use with the prelude's
%% qualified name; an error elsewhere has no such label
hidden_prelude_name_test() ->
    Text = "type Outcome = Unknown(Int) | Known\n"
           "fn reason() : Reason = Unknown\n",
    {error, [#diagnostic{labels = Labels}]} = ern_typecheck:check_string(['M'], Text),
    ?assertEqual(["Unknown here is this module's constructor, and the prelude's is"
                  " Prelude.Unknown"],
                 [Label || {_, Label} <- Labels, string:find(Label, "Prelude.") =/= nomatch]),
    {error, [#diagnostic{labels = Others}]} =
        ern_typecheck:check_string(['M'], "type Outcome = Unknown(Int)\nfn f() : Int = \"x\"\n"),
    ?assertEqual([], [Label || {_, Label} <- Others, string:find(Label, "Prelude.") =/= nomatch]).

%%
%% What crosses to another node (report §3.11)
%%

%% A module checked with the standard library in scope, Peer among it
%% (Appendix E.27).
typed_peer(Text) ->
    {ok, Typed, _, _} = with_peer(Text),
    {ok, Typed}.

%% The calls in a typed node, every one, outermost first.
calls(#e_call{args = Args} = Call) ->
    [Call | calls(Args)];
calls(Node) when is_tuple(Node) ->
    calls(tl(tuple_to_list(Node)));
calls(Nodes) when is_list(Nodes) ->
    lists:append([calls(Node) || Node <- Nodes]);
calls(_) ->
    [].

with_peer(Text) ->
    {ok, Declarations} = ern_parser:parse_string(Text),
    ern_typecheck:check(['M'], Declarations, []).

peer_ok(Text) ->
    case with_peer(Text) of
        {ok, _, _, _} -> ok;
        {error, [#diagnostic{message = Message} | _]} -> {error, Message}
    end.

peer_refusal(Text) ->
    {error, [#diagnostic{message = Message} | _]} = with_peer(Text),
    Message.

%% Importer, the module M, checked against the interface of Exporter, the
%% module A, as a dependent reads it from the `.erc` (report §11.1): ok, or
%% the first refusal's message.
imported(Exporter, Importer) ->
    case checked_against(Exporter, Importer) of
        {ok, _, _, _} -> ok;
        {error, [#diagnostic{message = Message} | _]} -> Message
    end.

%% The printed type of Importer's declaration Name, checked so.
imported_type_of(Exporter, Importer, Name) ->
    {ok, _, #interface{values = Values}, Env} = checked_against(Exporter, Importer),
    ern_types:format_scheme(maps:get(['M', Name], Values), ern_typecheck:type_state(Env)).

checked_against(Exporter, Importer) ->
    {ok, _, Interface, _} = ern_typecheck:check_string(['A'], Exporter),
    {ok, Declarations} = ern_parser:parse_string(Importer),
    ern_typecheck:check(['M'], Declarations, [ern_interface:written(Interface)]).

%% A function body that spawns Function on the peer `p` and drops what
%% the spawn answers, after the given statements.
spawning(Statements, Function) ->
    "    " ++ Statements ++ "let _ = Peer.spawn(\"p\", " ++ Function ++ ", 5000);\n"
    "    Unit\n"
    "}\n".

%% report §3.11, §3.8, Appendix E.15, E.18, E.23: a type is bound to its
%% node where it holds a function, a foreign type, a resource, an alarm
%% among them, or an address or a reply whose message type is bound; the
%% prelude's own types, which the checker keeps as foreign ones, cross, and
%% so do a declared type's values, an address and a reply of an unbound
%% type, and a Process
bound_type_test() ->
    Env = ern_typecheck:prelude_env(),
    Binds = fun(Type) -> ern_bound:binds(Type, Env) end,
    Int = {tcon, ['Int'], []},
    Function = {tfn, [Int], none, Int},
    ?assertEqual(false, Binds(Int)),
    ?assertEqual(false, Binds({tcon, ['List'], [{tcon, ['String'], []}]})),
    ?assertEqual(false, Binds({tcon, ['Address'], [Int]})),
    ?assertEqual(false, Binds({tcon, ['Reply'], [Int]})),
    ?assertEqual(false, Binds({tcon, ['Process'], []})),
    ?assertEqual(false, Binds({tcon, ['Never'], []})),
    ?assertEqual(false, Binds({tcon, ['Option'], [Int]})),
    ?assertEqual(false, Binds({tcon, ['Down'], []})),
    ?assertEqual("a function", Binds(Function)),
    ?assertEqual("a function", Binds({tcon, ['Option'], [Function]})),
    ?assertEqual("a function", Binds({ttuple, [Int, Function]})),
    ?assertEqual("a value of the foreign type Foreign.Term",
                 Binds({tcon, ['Map'], [Int, {tcon, ['Foreign', 'Term'], []}]})),
    ?assertEqual("the address of a socket",
                 Binds({tcon, ['Address'], [{tcon, ['Tcp', 'SocketMsg'], []}]})),
    ?assertEqual("the address of a listener",
                 Binds({tcon, ['Address'], [{tcon, ['Tcp', 'ListenerMsg'], []}]})),
    ?assertEqual("the address of a running program",
                 Binds({tcon, ['Address'], [{tcon, ['Os', 'ProgramMsg'], []}]})),
    ?assertEqual("the address of an open file",
                 Binds({tcon, ['Address'], [{tcon, ['Fs', 'FileMsg'], []}]})),
    ?assertEqual("an alarm", Binds({tcon, ['Clock', 'Alarm'], []})),
    ?assertEqual("an address whose message type holds a function",
                 Binds({tcon, ['Address'], [Function]})),
    ?assertEqual("a reply whose answer holds the address of a socket",
                 Binds({tcon, ['Reply'], [{tcon, ['Address'],
                                           [{tcon, ['Tcp', 'SocketMsg'], []}]}]})),
    %% an abstract type's private fields, which its interface carries
    ?assertEqual("an address whose message type holds a function",
                 Binds({tcon, ['Address'], [{tcon, ['Supervisor', 'GroupMsg'], []}]})).

%% report §3.11, §3.9: a declared type is read through its fields, a
%% recursive one once, with its arguments in place of its parameters
bound_declared_type_test() ->
    Source = "export type Tree(a) = Leaf | Node(left : Tree(a), value : a, right : Tree(a))\n"
             "export type Job = Job(run : () -> Unit receiving Never)\n",
    ?assertEqual(ok, peer_ok(Source ++ "export let service : Peer.Service(Tree(Int)) ="
                                        " Peer.service(\"tree\")\n")),
    ?assertEqual("Peer.service names a service at Tree(Job), which is bound to its node, since"
                 " it holds a function",
                 peer_refusal(Source ++ "export let service : Peer.Service(Tree(Job)) ="
                                        " Peer.service(\"tree\")\n")).

%% report §3.11, §8.7, Appendix E.27: a service is made at a message type
%% known whole where it is written, which crosses, and the checker supplies
%% the type itself, every name in it qualified, the module's own among
%% them, whose hash the compiler gives the service beside its name
service_test() ->
    Source = "export type Msg = Add(Int) | Get(reply : Reply(Int))\n"
             "export type Box(a) = Box(a)\n",
    {ok, Typed, _, _} =
        with_peer(Source ++ "export let service : Peer.Service(Msg) = Peer.service(\"counter\")\n"
                            "export let boxes : Peer.Service(Box(Option(Int))) ="
                            " Peer.service(\"boxes\")\n"),
    Box = {tcon, ['M', 'Box'], [{tcon, ['Option'], [{tcon, ['Int'], []}]}]},
    ?assertEqual([[#service_type{type = {tcon, ['M', 'Msg'], []}}], [#service_type{type = Box}]],
                 [Supplies || #let_declaration{body = #e_call{callee = #e_var{supplies = Supplies}}}
                                  <- Typed]),
    ?assertEqual("Peer.service names a service at a message type known whole, and here it is a",
                 peer_refusal("export fn serviceOf(name : String) : Peer.Service(a) ="
                              " Peer.service(name)\n")),
    ?assertEqual("Peer.service names a service at (Int) -> Int, which is bound to its node, since"
                 " it holds a function",
                 peer_refusal("export let service : Peer.Service((Int) -> Int) ="
                              " Peer.service(\"f\")\n")),
    ?assertEqual("Peer.service names a service at Address(Tcp.SocketMsg), which is bound to its"
                 " node, since it holds the address of a socket",
                 peer_refusal("export let service : Peer.Service(Address(Tcp.SocketMsg)) ="
                              " Peer.service(\"s\")\n")).

%% report Appendix E.27: an offer is accepted only where the service
%% and the address have one message type, and answers the service's holder
%% or Unit
offer_test() ->
    Source = "export type Msg = Add(Int)\n"
             "export let service : Peer.Service(Msg) = Peer.service(\"counter\")\n",
    ?assertEqual(ok, peer_ok(Source ++ "fn serve(counter : Address(Msg)) :"
                                       " Either(Process, Unit) ="
                                       " Peer.offer(service, counter)\n")),
    ?assertMatch({error, _}, peer_ok(Source ++ "fn serve(counter : Address(Int)) :"
                                               " Either(Process, Unit) ="
                                               " Peer.offer(service, counter)\n")),
    ?assertMatch({error, _}, peer_ok(Source ++ "fn serve(counter : Address(Msg)) : Unit ="
                                               " Peer.offer(service, counter)\n")).

%% report §3.11, §3.8, Appendix G.1: a library's resource is a foreign type,
%% and `Ets.Table`, which the checker names nowhere, is bound by that rule:
%% a service at a table is refused, and so is a spawn whose function captures
%% one
ets_table_bound_test() ->
    {ok, Ets} = file:read_file("src/libs/ets/ets.ern"),
    {ok, _, Interface, _} = ern_typecheck:check_string(['Ets'], Ets),
    Refusal = fun(Text) ->
                      {ok, Declarations} = ern_parser:parse_string(Text),
                      {error, [#diagnostic{message = Message} | _]} =
                          ern_typecheck:check(['M'], Declarations, [Interface]),
                      Message
              end,
    ?assertEqual("Peer.service names a service at Ets.Table(Int, Int), which is bound to its"
                 " node, since it holds a value of the foreign type Ets.Table",
                 Refusal("export let service : Peer.Service(Ets.Table(Int, Int)) ="
                         " Peer.service(\"t\")\n")),
    ?assertEqual("the function Peer.spawn starts captures table, whose type Ets.Table(Int, Int)"
                 " is bound to its node, since it holds a value of the foreign type Ets.Table",
                 Refusal("fn f(table : Ets.Table(Int, Int)) : Unit = {\n"
                         ++ spawning("", "fn() : Unit receiving Never = { let _ = table; Unit }"))).

%% report §3.11, §3.10, Appendix E.15: an alarm is a resource the runtime
%% holds, bound to its node and named as one: a service at a type that
%% holds one is refused, and so is a spawn on a peer whose function
%% captures one, while `==` on two alarms is the runtime's, as on a Process
alarm_bound_test() ->
    ?assertEqual("Peer.service names a service at Option(Clock.Alarm), which is bound to its"
                 " node, since it holds an alarm",
                 peer_refusal("export let service : Peer.Service(Option(Clock.Alarm)) ="
                              " Peer.service(\"a\")\n")),
    ?assertEqual("the function Peer.spawn starts captures alarm, whose type Clock.Alarm is"
                 " bound to its node, since it holds an alarm",
                 peer_refusal("fn f(alarm : Clock.Alarm) : Unit = {\n"
                              ++ spawning("", "fn() : Unit receiving Never ="
                                              " { let _ = Clock.cancel(alarm); Unit }"))),
    ?assertEqual(ok, ok("fn same(alarm : Clock.Alarm, other : Clock.Alarm) : Bool ="
                        " alarm == other\n")).

%% report §3.11, Appendix E.17, E.18, E.23: the message types of a socket,
%% a listener, a running program and an open file are bound themselves, so
%% a service at one, a spawn on a peer of a function that takes one and a
%% value that holds one are refused, the first two naming the type as
%% itself. A regression test: a service at Tcp.SocketMsg built, and on two
%% nodes one found the other's socket and wrote to it; the open file's,
%% written with the code
resource_message_types_bound_test() ->
    Refusal = fun(Source) ->
                  {error, [#diagnostic{message = Message, help = Help} | _]} = with_peer(Source),
                  {Message, Help}
              end,
    Service = fun(Type, Phrase, Held) ->
                  {"Peer.service names a service at " ++ Type ++ ", the message type of " ++ Phrase
                   ++ ", which is bound to its node",
                   "offer a process of the program's own, which holds the " ++ Held
                   ++ " and takes values that cross"}
              end,
    Socket = Service("Tcp.SocketMsg", "a socket", "socket"),
    ?assertEqual(Socket,
                 Refusal("let s : Peer.Service(Tcp.SocketMsg) = Peer.service(\"sock\")\n")),
    ?assertEqual(Service("Tcp.ListenerMsg", "a listener", "listener"),
                 Refusal("let l : Peer.Service(Tcp.ListenerMsg) = Peer.service(\"l\")\n")),
    ?assertEqual(Service("Os.ProgramMsg", "a running program", "program"),
                 Refusal("let p : Peer.Service(Os.ProgramMsg) = Peer.service(\"p\")\n")),
    ?assertEqual(Service("Fs.FileMsg", "an open file", "open file"),
                 Refusal("let f : Peer.Service(Fs.FileMsg) = Peer.service(\"f\")\n")),
    ?assertMatch({"the function Peer.spawn starts captures f, whose type Address(Fs.FileMsg)"
                  " is bound to its node, since it holds the address of an open file", _},
                 Refusal("fn hand(name : String, f : Address(Fs.FileMsg)) ="
                         " Peer.spawn(name, fn() = Fs.close(f), 100)\n")),
    ?assertMatch({"Peer.service names a service at Wrap, which is bound to its node, since it"
                  " holds the address of a socket", _},
                 Refusal("type Wrap = Wrap(Address(Tcp.SocketMsg))\n"
                         "let w : Peer.Service(Wrap) = Peer.service(\"wrap\")\n")),
    ?assertEqual({"Peer.spawn starts a process at Tcp.SocketMsg, the message type of a socket,"
                  " which is bound to its node",
                  "start a process of the program's own, which holds the socket and takes values"
                  " that cross"},
                 Refusal("fn fake() : Unit receiving Tcp.SocketMsg = receive { _ -> Unit }\n"
                         "fn start(name : String) : Either(Io.Error, Address(Tcp.SocketMsg)) ="
                         " Peer.spawn(name, fake, 100)\n")),
    ?assertMatch({"the function Peer.spawn starts captures s, whose type Address(Tcp.SocketMsg)"
                  " is bound to its node, since it holds the address of a socket", _},
                 Refusal("fn hand(name : String, s : Address(Tcp.SocketMsg)) ="
                         " Peer.spawn(name, fn() = Tcp.close(s), 100)\n")),
    %% the two nodes' program: the server's service and the client's find
    Serve = "let sock : Peer.Service(Tcp.SocketMsg) = Peer.service(\"sock\")\n",
    ?assertEqual(Socket,
                 Refusal(Serve ++ "export fn main() : Unit =\n"
                         "    match Peer.find(sock, 5000) {\n"
                         "        Left(e) -> Io.println(\"find \" <> Io.show(e))\n"
                         "      | Right(s) -> Io.println(Io.show(Tcp.write(s, <<104>>, 3000)))\n"
                         "    }\n")).

%% report §3.11: the function a spawn on a peer starts is a lambda written
%% in the definition, at the spawn or bound by a `let` the spawn names, a
%% `fn` declared in the definition, or a declaration's name, and what the
%% lambda or the `fn` captures crosses
spawn_function_test() ->
    Head = "fn work(x : Int) : Unit receiving Never = Unit\n"
           "fn f(x : Int) : Unit = {\n",
    ?assertEqual(ok, peer_ok(Head ++ spawning("", "fn() : Unit receiving Never = work(x)"))),
    ?assertEqual(ok, peer_ok(Head ++ spawning("let job = fn() : Unit receiving Never ="
                                              " work(x);\n    ", "job"))),
    ?assertEqual(ok, peer_ok("fn run() : Unit receiving Never = Unit\n"
                             "fn f() : Unit = {\n" ++ spawning("", "run"))),
    ?assertEqual(ok, peer_ok("type Msg = Died(Down)\n"
                             "fn run() : Unit receiving Never = Unit\n"
                             "fn f() : Unit receiving Msg = {\n"
                             "    let _ = Peer.spawnMonitored(\"p\", run, Died, 5000);\n"
                             "    Unit\n"
                             "}\n")),
    %% a local fn, whose captures are checked as a lambda's. A regression
    %% test: one was refused as a function that came as a value
    ?assertEqual(ok, peer_ok("fn f(x : Int) : Unit = {\n"
                             ++ spawning("fn run() : Unit receiving Never = { let _ = x; Unit };\n"
                                         "    ", "run"))),
    ?assertEqual("the function Peer.spawn starts captures g, a function, which is bound to its"
                 " node",
                 peer_refusal("fn f(g : (Int) -> Int) : Unit = {\n"
                              ++ spawning("fn run() : Unit receiving Never ="
                                          " { let _ = g(1); Unit };\n    ", "run"))),
    %% a function that came as a value: a parameter, a top-level `let`, a
    %% call's result, and a `let` of a lambda that a later binding of the
    %% name hides
    ?assertEqual("Peer.spawn starts job, a function that came as a value, whose captures the"
                 " compiler does not see",
                 peer_refusal("fn f(job : () -> Unit receiving Never) : Unit = {\n"
                              ++ spawning("", "job"))),
    ?assertEqual("Peer.spawn starts run, a top-level `let`, whose value may hold captures the"
                 " compiler does not see",
                 peer_refusal("let run : () -> Unit receiving Never = fn() = Unit\n"
                              "fn f() : Unit = {\n" ++ spawning("", "run"))),
    ?assertEqual("Peer.spawn starts `make()`, a function a call answers, whose captures the"
                 " compiler does not see",
                 peer_refusal("fn make() : () -> Unit receiving Never = fn() = Unit\n"
                              "fn f() : Unit = {\n" ++ spawning("", "make()"))),
    ?assertEqual("Peer.spawn starts job, a function that came as a value, whose captures the"
                 " compiler does not see",
                 peer_refusal("fn f(jobs : List(() -> Unit receiving Never)) : Unit = {\n"
                              ++ spawning("let job = fn() : Unit receiving Never = Unit;\n"
                                          "    let _ = match jobs { [] -> Unit"
                                          " | job :: _ -> { let _ = Peer.spawn(\"p\", job,"
                                          " 5000); Unit } };\n    ", "job"))),
    %% Peer.spawn is called where it is named
    ?assertEqual("Peer.spawn is called where it is named, so that the compiler sees the function"
                 " it starts",
                 peer_refusal("fn f() : Unit = { let s = Peer.spawn; Unit }\n")).

%% report §8.7, §3.11: a lambda that captures a reply is started by
%% Peer.spawn and Peer.spawnMonitored, the reply crossing with its
%% captures, written at the spawn and bound by a `let`. A regression test,
%% written after the code, which refused the lambda with a message that
%% read false of it
peer_spawn_reply_test() ->
    Worker = "fn worker(r : Reply(Int)) : Unit receiving Never = answer(r, 1)\n",
    Head = Worker ++ "fn f(r : Reply(Int)) : Unit = {\n",
    ?assertEqual(ok, peer_ok(Head ++ spawning("", "fn() : Unit receiving Never = worker(r)"))),
    ?assertEqual(ok, peer_ok(Head ++ spawning("let job = fn() : Unit receiving Never = worker(r);\n"
                                              "    ", "job"))),
    ?assertEqual(ok, peer_ok("type Msg = Died(Down)\n" ++ Worker
                             ++ "fn f(r : Reply(Int)) : Unit receiving Msg = {\n"
                                "    let job = fn() : Unit receiving Never = worker(r);\n"
                                "    let _ = Peer.spawnMonitored(\"p\", job, Died, 5000);\n"
                                "    Unit\n"
                                "}\n")).

%% report §3.11, §6.9, §4.9: `restarting` applied to a function a spawn on a
%% peer admits is admitted, its captures checked as that function's, and
%% applied to any other refused; a lambda or a local fn whose body uses a
%% member of the requirement in force, a function the definition was given,
%% is refused, and a member of a requirement of a fn declared in its body is
%% that fn's own. Regression tests, written after the code
spawn_restarting_and_members_test() ->
    Limit = "let limit = RestartLimit(restarts = 1, within = 1000);\n    ",
    ?assertEqual(ok, peer_ok("fn run() : Unit receiving Never = Unit\n"
                             "fn f() : Unit = {\n"
                             ++ spawning(Limit, "restarting(limit, run)"))),
    ?assertEqual(ok, peer_ok("fn f(x : Int) : Unit = {\n"
                             ++ spawning(Limit, "restarting(limit, fn() : Unit receiving Never ="
                                                " { let _ = x; Unit })"))),
    ?assertEqual("the function Peer.spawn starts captures g, a function, which is bound to its"
                 " node",
                 peer_refusal("fn f(g : (Int) -> Int) : Unit = {\n"
                              ++ spawning(Limit, "restarting(limit, fn() : Unit receiving Never ="
                                                 " { let _ = g(1); Unit })"))),
    ?assertEqual("Peer.spawn starts `restarting(...)`, a function a call answers, whose captures"
                 " the compiler does not see",
                 peer_refusal("fn run() : Unit receiving Never = Unit\n"
                              "fn f() : Unit = {\n"
                              ++ spawning(Limit, "restarting(limit, restarting(limit, run))"))),
    ?assertEqual("Peer.spawn starts a function that uses a.show, a member of the requirement in"
                 " force, which is a function bound to its node",
                 peer_refusal("fn f(x : a) : Unit receiving Never needs a.show = {\n"
                              ++ spawning("", "fn() : Unit receiving Never = {"
                                              " let y : a = fault(\"no\");"
                                              " Io.println(Io.show(y)) }"))),
    ?assertEqual(ok, peer_ok("fn f() : Unit = {\n"
                             ++ spawning("", "fn() : Unit receiving Never = {"
                                             " fn shown(v : b) : String needs b.show = Io.show(v);"
                                             " Io.println(shown(1)) }"))).

%% report §3.11, §5.6: the errors the two sections state are the compiler's:
%% a spawn on a peer of a function that came as a value, `Peer.spawn` taken
%% as a value, and a record update with no field. A regression test: §3.11
%% stated its rules and no error, and §5.6 no error for the update
stated_errors_test() ->
    {ok, Report} = file:read_file("report/language.md"),
    [_, AfterSerialization] = binary:split(Report, <<"### 3.11 Serialization">>),
    [Serialization, _] = binary:split(AfterSerialization, <<"\n## 4.">>),
    [_, AfterConstruction] = binary:split(Report, <<"### 5.6 Construction">>),
    [Construction, _] = binary:split(AfterConstruction, <<"\n### 5.7">>),
    Stated = fun(Section, Message) ->
                 ?assertNotEqual({nomatch, Message},
                                 {binary:match(Section, list_to_binary(Message)), Message})
             end,
    Stated(Serialization,
           peer_refusal("fn g(f : () -> Unit receiving Never) : Unit = {\n"
                        ++ spawning("", "f"))),
    Stated(Serialization, peer_refusal("fn g() : Unit = { let start = Peer.spawn; Unit }\n")),
    Stated(Serialization,
           peer_refusal("fn f(x : a) : Unit receiving Never needs a.show = {\n"
                        ++ spawning("", "fn() : Unit receiving Never = {"
                                        " let y : a = fault(\"no\"); Io.println(Io.show(y)) }"))),
    Stated(Construction,
           refusal("type Point = Point(x : Int, y : Int)\n"
                   "fn same(p : Point) : Point = Point(..p)\n")).

%% report §3.11, §3.9: what the lambda a spawn on a peer starts captures is
%% neither bound nor of a type that holds a type variable, and a name its
%% body binds itself, or a top-level name it writes, is no capture
spawn_captures_test() ->
    %% a captured function is named, since its type at the use has the
    %% use's effect (§3.9) and not the one its parameter declares
    ?assertEqual("the function Peer.spawn starts captures g, a function, which is bound to its"
                 " node",
                 peer_refusal("fn f(g : (Int) -> Int) : Unit = {\n"
                              ++ spawning("", "fn() : Unit receiving Never ="
                                              " { let _ = g(1); Unit }"))),
    ?assertEqual("the function Peer.spawn starts captures socket, whose type"
                 " Address(Tcp.SocketMsg) is bound to its node, since it holds the address of a"
                 " socket",
                 peer_refusal("fn f(socket : Address(Tcp.SocketMsg)) : Unit = {\n"
                              ++ spawning("", "fn() : Unit receiving Never = { let _ = socket; Unit"
                                              " }"))),
    ?assertEqual("the function Peer.spawn starts captures x, whose type a holds a type"
                 " variable",
                 peer_refusal("fn f(x : a) : Unit = {\n"
                              ++ spawning("", "fn() : Unit receiving Never ="
                                              " { let _ = [x]; Unit }"))),
    %% a local fn captured by the lambda is a function
    ?assertEqual("the function Peer.spawn starts captures helper, a function, which is bound to"
                 " its node",
                 peer_refusal("fn f() : Unit = {\n"
                              ++ spawning("fn helper() : Unit receiving Never = Unit;\n    ",
                                          "fn() : Unit receiving Never = helper()"))),
    ?assertEqual(ok, peer_ok("fn work(x : Int) : Unit receiving Never = Unit\n"
                             "fn f(n : Int) : Unit = {\n"
                             ++ spawning("", "fn() : Unit receiving Never = {"
                                             " let local = fn(y : Int) : Int = y + n;"
                                             " work(local(1)) }"))).

%% report §3.11, §3.9: a capture's type is read through what it holds, so
%% one is refused where a list, a record, an `Either`, an `Option`, an
%% address or a reply holds a function, a resource or a type variable, the
%% signature's or one a block `let` leaves open, for a spawn, a
%% `Peer.spawnMonitored` and a compute alike; a capture of data, of a
%% `Map`, a `Set`, a `Process`, an address of data and an adapted address
%% crosses, and so does a block `let` an earlier use pins
spawn_captures_inside_values_test() ->
    Lambda = "fn() : Unit receiving Never = { let _ = c; Unit }",
    Types = "type Job = Job(run : (Int) -> Int, n : Int)\ntype Box(a) = Box(item : a)\n"
            "type Point = Point(x : Int, y : Int)\n",
    Spawn = fun(Type) ->
                peer_ok(Types ++ "fn f(c : " ++ Type ++ ") : Unit = {\n" ++ spawning("", Lambda))
            end,
    Bound = fun(Type, Held) ->
                {error, "the function Peer.spawn starts captures c, whose type " ++ Type
                        ++ " is bound to its node, since it holds " ++ Held}
            end,
    Open = fun(Type) ->
               {error, "the function Peer.spawn starts captures c, whose type " ++ Type
                       ++ " holds a type variable"}
           end,
    [?assertEqual({Type, Expected}, {Type, Spawn(Type)})
     || {Type, Expected} <-
            [{"List((Int) -> Int)", Bound("List((Int) -> Int)", "a function")},
             {"Job", Bound("Job", "a function")},
             {"Box(Box((Int) -> Int))", Bound("Box(Box((Int) -> Int))", "a function")},
             {"Either(String, Address(Tcp.SocketMsg))",
              Bound("Either(String, Address(Tcp.SocketMsg))", "the address of a socket")},
             {"Option(Clock.Alarm)", Bound("Option(Clock.Alarm)", "an alarm")},
             {"Address((Int) -> Int)",
              Bound("Address((Int) -> Int)", "an address whose message type holds a function")},
             {"List(a)", Open("List(a)")}, {"Box(a)", Open("Box(a)")},
             {"Either(a, Int)", Open("Either(a, Int)")}, {"Address(m)", Open("Address(m)")},
             {"Reply(a)", Open("Reply(a)")},
             {"List(Int)", ok}, {"Point", ok}, {"Either(String, Int)", ok},
             {"#(Map(String, Int), Set(Int), Process, Address(Int))", ok}]],
    ?assertEqual(Open("List(a)"), peer_ok("fn f() : Unit = {\n" ++ spawning("let c = [];\n    ",
                                                                         Lambda))),
    ?assertEqual(ok, peer_ok("fn f() : Unit = {\n"
                             ++ spawning("let c = [];\n    let _ = 1 :: c;\n    ", Lambda))),
    ?assertEqual(ok, peer_ok("fn f(t : Address(Int)) : Unit = {\n"
                             ++ spawning("let c = adapted(t, fn(s : String) = String.size(s));\n"
                                         "    ", Lambda))),
    ?assertEqual({error, "the function Peer.compute runs captures c, whose type"
                         " List((Int) -> Int) is bound to its node, since it holds a function"},
                 peer_ok("fn f(c : List((Int) -> Int)) : Unit = {\n"
                         ++ computing("Peer.compute", "", "fn() = { let _ = c; 1 }"))),
    ?assertEqual({error, "the function Peer.spawnMonitored starts captures c, whose type Job is"
                         " bound to its node, since it holds a function"},
                 peer_ok(Types ++ "type Msg = Died(Down)\n"
                         "fn f(c : Job) : Unit receiving Msg = {\n"
                         "    let _ = Peer.spawnMonitored(\"p\", " ++ Lambda ++ ", Died, 5000);\n"
                         "    Unit\n}\n")).

%% report §3.11, §3.10: a declared type holds the types of its fields, its
%% arguments in place of its parameters, so a foreign type that is only an
%% argument and stands in no field is not held, and the capture crosses,
%% while one that stands in a field binds the capture to its node
spawn_captures_foreign_argument_test() ->
    ?assertEqual(ok,
                 peer_ok("foreign type Feature\n"
                         "type Tagged(n) = Tagged(Int)\n"
                         "fn size(Tagged(count) : Tagged(n)) : Int =\n"
                         "    count\n"
                         "export fn main() : Unit = {\n"
                         "    let named : Tagged(Feature) = Tagged(3);\n"
                         "    let _ = Peer.spawn(\"other\","
                         " fn() = Io.println(Int.toString(size(named))), 1000);\n"
                         "    Unit\n"
                         "}\n")),
    ?assertEqual("the function Peer.spawn starts captures named, whose type Tagged(Feature) is"
                 " bound to its node, since it holds a value of the foreign type Feature",
                 peer_refusal("foreign type Feature\n"
                              "type Tagged(n) = Tagged(Option(n))\n"
                              "export fn main() : Unit = {\n"
                              "    let named : Tagged(Feature) = Tagged(None);\n"
                              "    let _ = Peer.spawn(\"other\","
                              " fn() = Io.println(Io.show(named == named)), 1000);\n"
                              "    Unit\n"
                              "}\n")).

%% report §11.5, §3.11: a refusal of a value bound to its node that names a
%% foreign type another module keeps private says so, the type held as the
%% representation of that module's abstract type: in a compute's capture
%% and its answer, a spawn's mailbox type and a service's message type,
%% whose help names the type within its sentence and does not say so
%% again. The type exported, and a module's own private foreign type, are
%% named alone, the module's own plain, as §11.5 names a type it declares
private_foreign_type_bound_test() ->
    Private = "foreign type HostMatrix\n"
              "export abstract type Matrix = Matrix(host : HostMatrix)\n"
              "foreign fn blank() : HostMatrix =\n"
              "    \"erlang:make_ref/0\"\n"
              "export fn empty() : Matrix = Matrix(host = blank())\n",
    %% the same module, its foreign type exported
    Exported = "export " ++ Private,
    Refused = fun(Exporter, Importer) ->
                  {error, [#diagnostic{message = Message, help = Help} | _]} =
                      checked_against(Exporter, Importer),
                  {Message, Help}
              end,
    Captures = "fn f(m : A.Matrix) : Unit = {\n"
               ++ computing("Peer.compute", "", "fn() = { let _ = m; 1 }"),
    Kept = "a value of the foreign type A.HostMatrix, which A keeps private",
    Named = "a value of the foreign type A.HostMatrix",
    ?assertEqual("the function Peer.compute runs captures m, whose type A.Matrix is bound to its"
                 " node, since it holds " ++ Kept,
                 imported(Private, Captures)),
    ?assertEqual("Peer.compute answers a value of type A.Matrix, which is bound to its node,"
                 " since it holds " ++ Kept,
                 imported(Private, "fn f() : Unit = {\n"
                                   ++ computing("Peer.compute", "", "A.empty"))),
    Mailbox = "type Msg = Work(A.Matrix)\n"
              "fn loop() : Unit receiving Msg = receive { Work(_) -> loop() }\n"
              "fn f() : Unit = {\n" ++ spawning("", "loop"),
    ?assertEqual({"Peer.spawn starts a process whose mailbox type Msg is bound to its node, since"
                  " it holds " ++ Kept,
                  "start it on the peer from `Peer.compute`, whose function spawns it and"
                  " answers an adapted address of a type that crosses, or keep " ++ Named
                  ++ " on this node and send the process values that cross"},
                 Refused(Private, Mailbox)),
    Service = "export let service : Peer.Service(A.Matrix) = Peer.service(\"m\")\n",
    ?assertEqual({"Peer.service names a service at A.Matrix, which is bound to its node, since it"
                  " holds " ++ Kept,
                  "keep " ++ Named ++ " out of A.Matrix; send a value that crosses, which the"
                  " process acts on"},
                 Refused(Private, Service)),
    ?assertEqual("the function Peer.compute runs captures m, whose type A.Matrix is bound to its"
                 " node, since it holds " ++ Named,
                 imported(Exported, Captures)),
    ?assertEqual("Peer.service names a service at A.Matrix, which is bound to its node, since it"
                 " holds " ++ Named,
                 imported(Exported, Service)),
    ?assertEqual("the function Peer.compute runs captures m, whose type Matrix is bound to its"
                 " node, since it holds a value of the foreign type HostMatrix",
                 peer_refusal("foreign type HostMatrix\n"
                              "type Matrix = Matrix(host : HostMatrix)\n"
                              "fn f(m : Matrix) : Unit = {\n"
                              ++ computing("Peer.compute", "", "fn() = { let _ = m; 1 }"))).

%% report §3.11: a captured value's type is read at the end of the
%% top-level definition the spawn or the compute is written in, so a block `let`
%% that a use after the spawn fixes crosses where the use fixes it to a
%% type that crosses, and is refused, by the type it was fixed to, where
%% the use fixes it to a bound one, for a spawn and a compute alike. One
%% that nothing fixes by the end stays refused, which
%% spawn_captures_inside_values_test holds. A regression test, written
%% after the code
spawn_captures_read_at_definition_end_test() ->
    Then = fun(Start, Use) ->
               peer_ok("fn f() : Unit = {\n    let c = [];\n    let _ = " ++ Start ++ ";\n"
                       "    let _ = " ++ Use ++ ";\n    Unit\n}\n")
           end,
    Spawn = "Peer.spawn(\"p\", fn() : Unit receiving Never = { let _ = c; Unit }, 5000)",
    Functions = "[fn(x : Int) = x] <> c",
    ?assertEqual(ok, Then(Spawn, "1 :: c")),
    ?assertEqual({error, "the function Peer.spawn starts captures c, whose type"
                         " List((Int) -> Int) is bound to its node, since it holds a function"},
                 Then(Spawn, Functions)),
    ?assertEqual({error, "the function Peer.computeAnywhere runs captures c, whose type"
                         " List((Int) -> Int) is bound to its node, since it holds a function"},
                 Then("Peer.computeAnywhere(fn() = { let _ = c; 1 }, 5000)", Functions)).

%% report §3.11, §4.9: the captures are the locals the body names, in a
%% pun, a selection, an update's base, a `<-`, a pipe, a guard and an inner
%% lambda among them, and a let-bound lambda is a function; a function
%% that came in a message is refused, its captures unseen. A member of the
%% requirement in force is a function the definition was given, whether an
%% operator, `<` or a callee's requirement supplied from it uses it, and
%% one supplied at a known type is no capture
spawn_captures_through_forms_test() ->
    Spawn = fun(Parameters, Body) ->
                peer_ok("type Box(a) = Box(item : a)\ntype Holder(a) = Holder(c : a)\n"
                        "type Pair = Pair(item : Int, run : (Int) -> Int)\n"
                        "fn f(" ++ Parameters ++ ") : Unit = {\n"
                        ++ spawning("", "fn() : Unit receiving Never = " ++ Body))
            end,
    Captures = fun(Name, What) ->
                   {error, "the function Peer.spawn starts captures " ++ Name ++ ", " ++ What}
               end,
    Function = "a function, which is bound to its node",
    Held = fun(Type) -> "whose type " ++ Type ++ " is bound to its node, since it holds a function"
           end,
    [?assertEqual({Body, Expected}, {Body, Spawn(Parameters, Body)})
     || {Parameters, Body, Expected} <-
            [{"c : (Int) -> Int", "{ let _ = Holder(=c); Unit }", Captures("c", Function)},
             {"c : Box((Int) -> Int)", "{ let _ = c.item; Unit }",
              Captures("c", Held("Box((Int) -> Int)"))},
             {"c : Pair", "{ let _ = Pair(..c, item = 1); Unit }", Captures("c", Held("Pair"))},
             {"c : Option((Int) -> Int)", "{ let _ = { let g <- c; Some(g(1)) }; Unit }",
              Captures("c", Held("Option((Int) -> Int)"))},
             {"c : (Int) -> Int", "{ let _ = 1 |> c; Unit }", Captures("c", Function)},
             {"g : (Int) -> Int", "{ let k = fn() = g(1); let _ = k(); Unit }",
              Captures("g", Function)},
             {"c : (Int) -> Int", "match 1 { n when c(n) > 0 -> Unit | _ -> Unit }",
              Captures("c", Function)}]],
    ?assertEqual({error, "the function Peer.spawn starts captures limit, whose type a= holds a"
                         " type variable"},
                 peer_ok("fn f(limit : a) : Unit = {\n"
                         ++ spawning("", "fn() = receive { n when n == limit -> Unit }"))),
    ?assertEqual({error, "the function Peer.spawn starts captures h, a function, which is bound to"
                         " its node"},
                 peer_ok("fn f() : Unit = {\n"
                         ++ spawning("let h = fn(x : Int) = x;\n    ",
                                     "fn() : Unit receiving Never = { let _ = h(1); Unit }"))),
    ?assertEqual({error, "Peer.spawn starts job, a function that came as a value, whose captures"
                         " the compiler does not see"},
                 peer_ok("type Msg = Run(() -> Unit receiving Never)\n"
                         "fn f() : Unit receiving Msg = receive {\n"
                         "    Run(job) -> { let _ = Peer.spawn(\"p\", job, 5000); Unit }\n}\n")),
    Member = fun(Need, Body) ->
                 peer_ok("fn f(x : a, y : a) : Unit needs " ++ Need ++ " = {\n"
                         ++ spawning("", "fn() : Unit receiving Never = { let z : a ="
                                         " fault(\"no\"); " ++ Body ++ "; Unit }"))
             end,
    Uses = fun(Need) ->
               {error, "Peer.spawn starts a function that uses " ++ Need ++ ", a member of the"
                       " requirement in force, which is a function bound to its node"}
           end,
    ?assertEqual(Uses("a.compare"), Member("a.compare", "let _ = z < z")),
    ?assertEqual(Uses("a.+"), Member("a.+", "let _ = z + z")),
    ?assertEqual(Uses("a.compare"), Member("a.compare", "let _ = OrderedSet.fromList([z])")),
    ?assertEqual(ok, Member("a.compare", "let _ = OrderedSet.fromList([1]); let _ = 1 < 2")).

%% report §3.11, §8.1: the process a spawn on a peer starts has a mailbox
%% type known whole where it is written, which crosses; one that is a
%% variable nothing fixed is Never, as an entry point's is, and one an
%% annotation names is refused, since an instance could make it bound. A
%% regression test: §6.10's spawn of a lambda with no annotation was
%% refused
spawn_mailbox_test() ->
    ?assertEqual(ok, peer_ok("fn f() : Unit = {\n" ++ spawning("", "fn() = Unit"))),
    {ok, Typed} = typed_peer("fn idle() : Unit receiving m = receive { _ -> Unit }\n"
                             "fn f() : Unit = {\n" ++ spawning("", "idle")),
    ?assertEqual(["Address(Never)"],
                 [ern_types:format(Answer, ern_types:new())
                  || #fn_declaration{name = f, body = Body} <- Typed,
                     #e_call{callee = #e_var{name = spawn}, type = {tcon, ['Either'], [_, Answer]}}
                         <- calls(Body)]),
    ?assertEqual("Peer.spawn starts a process whose mailbox type a is not known whole here",
                 peer_refusal("fn f() : Either(Io.Error, Address(a)) ="
                              " Peer.spawn(\"p\", fn() = Unit, 5000)\n")),
    ?assertEqual("Peer.spawn starts a process whose mailbox type Msg is bound to its node,"
                 " since it holds a function",
                 peer_refusal("type Msg = Up(f : (Int) -> Int)\n"
                              "fn loop() : Unit receiving Msg = receive { Up(f = _) -> loop() }\n"
                              "fn f() : Unit = {\n" ++ spawning("", "loop"))),
    ?assertEqual(ok, peer_ok("type Msg = Add(Int)\n"
                             "fn loop() : Unit receiving Msg = receive { Add(_) -> loop() }\n"
                             "fn f() : Unit = {\n" ++ spawning("", "loop"))).

%% A function body that computes Function by Form, `Peer.compute` on the
%% peer `p` or `Peer.computeAnywhere` on a peer the node picks, and drops
%% what the compute answers, after the given statements.
computing(Form, Statements, Function) ->
    "    " ++ Statements ++ "let _ = " ++ Form ++ "(" ++ peer_name(Form) ++ Function
        ++ ", 5000);\n"
    "    Unit\n"
    "}\n".

peer_name("Peer.compute") -> "\"p\", ";
peer_name("Peer.computeAnywhere") -> "".

%% report §3.11, §8.7, Appendix E.27: the function a compute runs, on a peer
%% named or on one the node picks, is checked as a spawn's, each error
%% naming the form written: its captures, a function that came as a value,
%% a member of a requirement in force, its mailbox type, which is Never
%% where it is a variable nothing fixed, and
%% `restarting` over a function it admits; each form is called where it is
%% named. A regression test, written after the code, of `Peer.compute`,
%% the compute on a named peer, and of `Peer.computeAnywhere`, the one on a
%% peer the node picks
compute_function_test() ->
    lists:foreach(fun compute_function/1, ["Peer.compute", "Peer.computeAnywhere"]).

compute_function(Form) ->
    Head = "fn work(x : Int) : Int = x\n"
           "fn f(x : Int) : Unit = {\n",
    ?assertEqual(ok, peer_ok(Head ++ computing(Form, "", "fn() = work(x)"))),
    ?assertEqual(ok, peer_ok(Head ++ computing(Form, "let job = fn() = work(x);\n    ", "job"))),
    ?assertEqual(ok, peer_ok("fn run() : Int = 42\n"
                             "fn f() : Unit = {\n" ++ computing(Form, "", "run"))),
    ?assertEqual("the function " ++ Form ++ " runs captures g, a function, which is bound to"
                 " its node",
                 peer_refusal("fn f(g : (Int) -> Int) : Unit = {\n"
                              ++ computing(Form, "", "fn() = g(1)"))),
    ?assertEqual("the function " ++ Form ++ " runs captures socket, whose type"
                 " Address(Tcp.SocketMsg) is bound to its node, since it holds the address of a"
                 " socket",
                 peer_refusal("fn f(socket : Address(Tcp.SocketMsg)) : Unit = {\n"
                              ++ computing(Form, "", "fn() = { let _ = socket; 1 }"))),
    ?assertEqual("the function " ++ Form ++ " runs captures x, whose type a holds a type"
                 " variable",
                 peer_refusal("fn f(x : a) : Unit = {\n"
                              ++ computing(Form, "", "fn() = { let _ = [x]; 1 }"))),
    ?assertEqual(Form ++ " runs job, a function that came as a value, whose captures the"
                 " compiler does not see",
                 peer_refusal("fn f(job : () -> Int) : Unit = {\n"
                              ++ computing(Form, "", "job"))),
    ?assertEqual(Form ++ " runs a function that uses a.show, a member of the requirement"
                 " in force, which is a function bound to its node",
                 peer_refusal("fn f(x : a) : Unit receiving Never needs a.show = {\n"
                              ++ computing(Form, "", "fn() = { let y : a = fault(\"no\");"
                                                     " Io.show(y) }"))),
    ?assertEqual(Form ++ " starts a process whose mailbox type Msg is bound to its node,"
                 " since it holds a function",
                 peer_refusal("type Msg = Up(f : (Int) -> Int)\n"
                              "fn loop() : Int receiving Msg = receive { Up(f = _) -> loop() }\n"
                              "fn f() : Unit = {\n" ++ computing(Form, "", "loop"))),
    ?assertEqual(Form ++ " starts a process whose mailbox type a is not known whole here",
                 peer_refusal("fn f(other : Address(a)) : Unit = {\n"
                              ++ computing(Form, "", "fn() = { let me : Address(a) = self();"
                                                     " 1 }"))),
    Limit = "let limit = RestartLimit(restarts = 1, within = 1000);\n    ",
    ?assertEqual(ok, peer_ok("fn run() : Unit receiving Never = Unit\n"
                             "fn f() : Unit = {\n"
                             ++ computing(Form, Limit, "restarting(limit, run)"))),
    ?assertEqual(Form ++ " is called where it is named, so that the compiler sees the"
                 " function it starts",
                 peer_refusal("fn f() : Unit = { let c = " ++ Form ++ "; Unit }\n")).

%% report §3.11, Appendix E.27: the help of a primitive taken as a value writes
%% the call as the primitive takes its arguments, `Peer.computeAnywhere` without a
%% peer's name. A regression test, written after the code
compute_as_value_help_test() ->
    Help = fun(Form) ->
               {error, [#diagnostic{help = Text} | _]} =
                   with_peer("fn f() : Unit = { let c = " ++ Form ++ "; Unit }\n"),
               Text
           end,
    ?assertEqual("call it: `Peer.computeAnywhere(fn() = ..., ms)`",
                 Help("Peer.computeAnywhere")),
    ?assertEqual("call it: `Peer.compute(name, fn() = ..., ms)`",
                 Help("Peer.compute")).

%% report §3.11, §11.5: each help of what crosses names the fix, in the
%% names the program wrote. A regression test (the log's *The Review's
%% Fixes, First Round*), written after the code, where the helps gave the
%% rule's reason, or
%% wrote `Code.running(count)`, a name no program declares; it does not
%% cover each help's compute form beside the spawn form shown
crossing_helps_name_the_fix_test() ->
    Help = fun(Text) ->
               {error, [#diagnostic{help = Found} | _]} = with_peer(Text),
               Found
           end,
    Spawn = fun(Function) ->
                "    let _ = Peer.spawn(\"p\", " ++ Function ++ ", 1000);\n    Unit\n}\n"
            end,
    Serve = "type Msg = Run(Address(Tcp.SocketMsg))\n"
            "fn serve() : Unit receiving Msg = receive { Run(_) -> serve() }\n",
    ?assertEqual("keep a function out of Msg; send a value that crosses, which the process acts on",
                 Help("type Msg = Run(() -> Unit)\n"
                      "let service : Peer.Service(Msg) = Peer.service(\"jobs\")\n")),
    ?assertEqual("capture a value whose type is known whole: compute what the process needs of"
                 " values before the spawn and capture that",
                 Help("fn f(values : List(a)) : Unit = {\n"
                      ++ Spawn("fn() = Io.println(Int.toString(List.size(values)))"))),
    ?assertEqual("compute what the process needs of describe before the spawn and capture that,"
                 " or spawn on this node",
                 Help("fn f(describe : (Int) -> String) : Unit = {\n"
                      ++ Spawn("fn() = Io.println(describe(1))"))),
    ?assertEqual("start it on the peer from `Peer.compute`, whose function spawns it and"
                 " answers an adapted address of a type that crosses, or keep the address of a"
                 " socket on this node and send the process values that cross",
                 Help(Serve ++ "fn f() : Unit = {\n" ++ Spawn("serve"))),
    ?assertEqual("spawn the process in the function the compute runs, which answers an adapted"
                 " address of a type that crosses, or keep the address of a socket on this node"
                 " and send the process values that cross",
                 Help(Serve ++ "fn g() : Int receiving Msg = receive { Run(_) -> g() }\n"
                      "fn f() : Unit = {\n"
                      "    let _ = Peer.compute(\"p\", g, 1000);\n    Unit\n}\n")),
    ?assertEqual("answer a value that crosses, from which this node builds what it needs",
                 Help("fn f() : Unit = {\n"
                      "    let _ = Peer.computeAnywhere(fn() = fn(n : Int) = n + 1, 1000);\n"
                      "    Unit\n}\n")),
    ?assertEqual("give the function its result type, `fn() : List(...) = ...`: the value crosses"
                 " back to this node, and its type is known whole by the end of the definition"
                 " the compute is written in",
                 Help("fn f() : Unit = {\n"
                      "    let _ = Peer.compute(\"p\", fn() = [], 1000);\n    Unit\n}\n")),
    Loop = "type Stop = Stop\nfn loop() : Unit receiving Stop = receive { Stop -> Unit }\n",
    Listed = fun(Argument) ->
                 "fn listed() : Int = List.size(Code.running(" ++ Argument ++ "))\n"
             end,
    %% report §11.5, Appendix E.28: `Code.running`'s rule is E.28's, so its
    %% helps cite nothing, but where it is called where it is named (§3.11)
    Named = "name a top-level `fn` of this program whose result type is Unit or a variable that"
            " stands nowhere else in its type",
    ?assertEqual(Named, Help(Loop ++ "fn f() : Int = {\n    let g = loop;\n"
                             "    List.size(Code.running(g))\n}\n")),
    ?assertEqual(Named, Help(Loop ++ "fn f(g : () -> Unit) : Int = List.size(Code.running(g))\n")),
    ?assertEqual("declare the function with `fn` at the top level and name it",
                 Help(Listed("fn() = Unit"))),
    ?assertEqual("declare loop with `fn` and name it, `Code.running(loop)`",
                 Help("let loop : () -> Unit = fn() = Unit\n" ++ Listed("loop"))),
    ?assertEqual("declare a top-level `fn` that calls waits, and name it",
                 Help("foreign fn waits() : Unit = \"erlang:yield/0\"\n" ++ Listed("waits"))),
    ?assertEqual("name the function the processes run, a top-level `fn` whose result type is"
                 " Unit or a variable that stands nowhere else in its type",
                 Help("fn total() : Int receiving Int = receive { n -> n }\n"
                      ++ Listed("total"))),
    ?assertEqual("give hold its mailbox type, `fn hold(...) : Unit receiving Msg = ...`: every"
                 " process listed has it",
                 Help("fn hold() : Unit receiving List(a) = receive { _ -> Unit }\n"
                      ++ Listed("hold"))),
    ?assertEqual("call it: `Code.running(f)`, `f` a top-level `fn`",
                 Help("fn f() : Unit = { let r = Code.running; Unit }\n")).

%% report §3.11, Appendix E.28: Code.running names a top-level `fn` of any
%% arity whose result type is Unit, or a variable that stands nowhere else
%% in its type (code_running_result_variable_test), and whose mailbox
%% type, read from its declaration, holds no type variable where it has
%% one, and the call is List(Address(m)), m that mailbox type, so a send
%% over the list is checked against it, and Never for a function that
%% receives nothing (code_running_never_test); a local, a lambda, a
%% top-level `let`, a foreign declaration and the prelude's name are
%% refused, so are any other result type and a mailbox type that holds a
%% type variable, and
%% Code.running is called where it is named. A regression test, written
%% after the code; before, a function that receives nothing was refused
code_running_test() ->
    Loop = "type Msg = Stop\n"
           "fn loop(n : Int, name : String) : Unit receiving Msg = receive { Stop -> Unit }\n",
    Listing = fun(Function) ->
                  "fn f() : Unit = {\n    let _ = Code.running(" ++ Function ++ ");\n"
                  "    Unit\n}\n"
              end,
    ?assertEqual(ok, peer_ok(Loop ++ "fn f() : Unit =\n"
                             "    List.forEach(Code.running(loop), fn(p) = send(p, Stop))\n")),
    ?assertEqual(ok, peer_ok(Loop ++ "fn f() : List(Address(Msg)) = Code.running(loop)\n")),
    ?assertMatch({error, _},
                 peer_ok(Loop ++ "fn f() : Unit =\n"
                         "    List.forEach(Code.running(loop), fn(p) = send(p, 1))\n")),
    %% a recursive declaration names itself
    ?assertEqual(ok, peer_ok("fn again() : Unit receiving Int =\n"
                             "    receive { _ -> List.forEach(Code.running(again), fn(p) ="
                             " send(p, 1)) }\n")),
    ?assertEqual("Code.running lists the processes that run a declaration, and g is a local,"
                 " whose function is no declaration",
                 peer_refusal(Loop ++ "fn f() : Unit = {\n    let g = loop;\n"
                              "    let _ = Code.running(g);\n    Unit\n}\n")),
    ?assertEqual("Code.running lists the processes that run a declaration, and a lambda is no"
                 " declaration",
                 peer_refusal(Loop ++ Listing("fn() : Unit receiving Msg = loop(1, \"a\")"))),
    ?assertEqual("Code.running lists the processes that run a declaration, and g is a top-level"
                 " `let`, whose value is no declaration",
                 peer_refusal("let g : (Int) -> Int = fn(n) = n\n" ++ Listing("g"))),
    ?assertEqual("Code.running lists the processes that run a declaration, and outside is a"
                 " foreign declaration, which has no hash",
                 peer_refusal("foreign fn outside() : Unit receiving Int = \"m:f/0\"\n"
                              ++ Listing("outside"))),
    ?assertEqual("Code.running lists the processes that run a declaration, and spawn is the"
                 " prelude's, which no module declares",
                 peer_refusal(Listing("spawn"))),
    ?assertEqual("Code.running lists the processes that run g, whose result type is Int,"
                 " neither Unit nor a type variable",
                 peer_refusal("fn g() : Int receiving Int = receive { n -> n }\n" ++ Listing("g"))),
    ?assertEqual(ok, peer_ok("fn g() : Unit = Io.println(\"g\")\n" ++ Listing("g"))),
    ?assertEqual(ok, peer_ok("fn g() : Unit = Unit\n"
                             "fn f() : Unit = List.forEach(Code.running(g),"
                             " fn(p) = kill(Process.fromAddress(p)))\n")),
    ?assertEqual("Code.running lists the processes that run g, whose mailbox type Msg(a) holds"
                 " a type variable",
                 peer_refusal("type Msg(a) = Msg(a)\n"
                              "fn g() : Unit receiving Msg(a) = receive { _ -> Unit }\n"
                              ++ Listing("g"))),
    ?assertEqual("Code.running is called where it is named, so that the compiler sees the"
                 " declaration it names",
                 peer_refusal("fn f() : Unit = { let r = Code.running; Unit }\n")).

%% report §3.11, Appendix E.28, §6.2: Code.running of a function that
%% receives nothing, or of a process-only one, answers addresses at Never,
%% since the function runs in a process whose mailbox type it does not
%% know: its declaration's, though the function stands at the call for one
%% that receives (§3.9). A send to one is refused, `expected Never`, a send
%% over the list too, and an annotation of another mailbox type; `kill`
%% over it is not. A regression test, written after the fix: the addresses
%% were at a variable nothing fixed, a send of 42 to a process that
%% received another type compiling and breaking its mailbox at run time;
%% the process-only function a regression test of its own, written after
%% the fix: it was refused. It does not run a program
code_running_never_test() ->
    Work = "fn work(n : Int) : Unit = if n == 0 then Unit else work(n - 1)\n",
    Skip = "fn skip() : Unit receiving m = receive { _ -> Unit }\n",
    lists:foreach(
      fun({Name, Function}) ->
              Listed = "Code.running(" ++ Name ++ ")",
              ?assertEqual(ok, peer_ok(Function ++ "fn f() : List(Address(Never)) = "
                                       ++ Listed ++ "\n")),
              ?assertEqual(ok, peer_ok(Function ++ "fn f() : Unit = List.forEach(" ++ Listed
                                       ++ ", fn(p) = kill(Process.fromAddress(p)))\n")),
              ?assertEqual("the argument does not fit send: expected Never, found Int",
                           peer_refusal(Function ++ "fn f() : Unit = match " ++ Listed
                                        ++ " {\n    [p] -> send(p, 42)\n  | _ -> Unit\n}\n")),
              ?assertEqual("the argument does not fit List.forEach: expected"
                           " (Address(Never)) -> Unit, found (Address(Int)) -> Unit",
                           peer_refusal(Function ++ "fn f() : Unit =\n    List.forEach("
                                        ++ Listed ++ ", fn(q) = send(q, 42))\n")),
              ?assertEqual("the body does not have the declared result type: expected"
                           " List(Address(Int)), found List(Address(Never))",
                           peer_refusal(Function ++ "fn f() : List(Address(Int)) = "
                                        ++ Listed ++ "\n"))
      end, [{"work", Work}, {"skip", Skip}]).

%% report §3.11, §6.2: a spawn's mailbox type and a compute's result type
%% are read at the end of the definition the spawn or the compute is
%% written in, a local fn's at that fn's end, and at the end of the
%% definition around it where a local of that one holds what it answers;
%% two top-level definitions that name one another end together; and a
%% compute of a generalized function is read at its instance. Regression
%% tests: the first spawn and the first compute build, the type fixed
%% after them, and the three whose local fn ends before anything fixes it
%% are refused
definition_end_reads_the_spawn_test() ->
    Builds = ["fn main() = {\n"
              "    let r = Peer.spawn(\"b\", fn() = Io.println(\"x\"), 1000);\n"
              "    match r { Right(a) -> send(a, 5) | Left(_) -> Unit }\n}\n",
              "fn main() = {\n"
              "    let r = Peer.compute(\"b\", fn() = [], 1000);\n"
              "    match r { Right(xs) -> Io.println(Io.show(List.size([1] <> xs)))"
              " | Left(_) -> Unit }\n}\n",
              "fn start(n : Int) =\n"
              "    if n > 0 then use(n) else Peer.spawn(\"b\", fn() = Io.println(\"x\"), 1000)\n"
              "fn use(n : Int) = match start(n - 1) {\n"
              "    Right(a) -> { send(a, 5); Right(a) }\n  | Left(e) -> Left(e)\n}\n",
              "fn main() = {\n"
              "    let job = fn() = [];\n"
              "    match Peer.compute(\"b\", job, 1000) {\n"
              "        Right(xs) -> Io.println(Io.show(List.size([1] <> xs)))\n"
              "      | Left(_) -> Unit\n    }\n}\n"],
    [?assertEqual({Source, ok}, {Source, peer_ok(Source)}) || Source <- Builds],
    Never = "the argument does not fit send: expected Never, found Int",
    Refused = [{"fn main() = {\n"
                "    fn go() = Peer.spawn(\"b\", fn() = Io.println(\"x\"), 1000);\n"
                "    match go() { Right(a) -> send(a, 5) | Left(_) -> Unit }\n}\n", Never},
               {"fn main() = {\n"
                "    fn go() = spawn(fn() = Io.println(\"x\"));\n"
                "    send(go(), 5)\n}\n", Never},
               {"fn main() = {\n"
                "    fn go() = Peer.compute(\"b\", fn() = [], 1000);\n"
                "    match go() { Right(xs) -> Io.println(Io.show(List.size([1] <> xs)))"
                " | Left(_) -> Unit }\n}\n",
                "Peer.compute answers a value of type List(a), which holds a type variable,"
                " so whether it crosses is not known here"}],
    [?assertEqual({Source, Expected}, {Source, peer_refusal(Source)})
     || {Source, Expected} <- Refused].

%% report §3.11, §11.5: a spawn on a peer whose mailbox type is a variable
%% the signature writes labels where the signature writes it, and the help
%% writes the type in its place
signature_variable_labeled_test() ->
    #diagnostic{message = Message, labels = Labels, help = Help} =
        diagnostic("fn skip() : Unit receiving m = receive { _ -> Unit }\n"
                   "fn start() : Either(Io.Error, Address(a)) = Peer.spawn(\"w\", skip, 1000)\n"),
    ?assertEqual({"Peer.spawn starts a process whose mailbox type a is not known whole here",
                  [{{2, 39, {2, 40}}, "the signature writes a here"}],
                  "write the mailbox type in place of a"},
                 {Message, Labels, Help}).

%% report §3.11, §11.5: a spawn on a peer whose mailbox type is a variable
%% no annotation writes, beside a signature that names a variable none, is
%% reported with the variable and no label. A regression test: a variable
%% named `none` was read as the name a variable of no annotation has
unwritten_mailbox_variable_test() ->
    #diagnostic{message = Message, labels = Labels, help = Help} =
        diagnostic("fn skip() : Unit receiving m = receive { _ -> Unit }\n"
                   "fn start(k, z : none) : Unit = k(Peer.spawn(\"w\", skip, 1000))\n"),
    ?assertEqual({"Peer.spawn starts a process whose mailbox type a is not known whole here", [],
                  "give the function its mailbox type, `fn() : Unit receiving Msg = ...`: an"
                  " instance of this definition could make the variable a type bound to its"
                  " node"},
                 {Message, Labels, Help}).

%% report §3.11, §8.7, §3.9: the value a compute answers crosses back, so
%% the result type of its function is known whole where the compute is
%% written and is not bound; a function with a mailbox type runs there, as
%% a function with none does, its mailbox type Never where it is a variable
%% the definition's type does not hold; and the call's type is
%% Either(Io.Error, a), a the result type; for both forms, on a peer named
%% and on one the node picks. A regression test, written after the code;
%% the function with a mailbox type a regression of its own: the
%% declaration's effect variable, which occurs once, was taken for none,
%% and the compute refused every function with a mailbox type
compute_result_test() ->
    lists:foreach(fun compute_result/1,
                  [{"Peer.compute", compute, 2}, {"Peer.computeAnywhere", computeAnywhere, 1}]).

compute_result({Form, Name, Position}) ->
    ?assertEqual(Form ++ " answers a value of type (Int) -> Int, which is bound to its"
                 " node, since it holds a function",
                 peer_refusal("fn f() : Unit = {\n"
                              ++ computing(Form, "", "fn() = fn(n : Int) = n + 1"))),
    ?assertEqual(Form ++ " answers a value of type Address(Tcp.SocketMsg), which is bound"
                 " to its node, since it holds the address of a socket",
                 peer_refusal("fn socket() : Address(Tcp.SocketMsg) = fault(\"none\")\n"
                              "fn f() : Unit = {\n"
                              ++ computing(Form, "", "fn() = socket()"))),
    ?assertEqual(Form ++ " answers a value of type List(a), which holds a type variable,"
                 " so whether it crosses is not known here",
                 peer_refusal("fn f() : Unit = {\n" ++ computing(Form, "", "fn() = []"))),
    ?assertEqual(ok, peer_ok("fn f() : Unit = {\n"
                             ++ computing(Form, "",
                                          "fn() : Int receiving Int = receive { n -> n }"))),
    ?assertEqual(ok, peer_ok("fn f() : Unit = {\n"
                             ++ computing(Form, "", "fn() = { Io.println(\"here\"); 42 }"))),
    {ok, Typed} = typed_peer("fn idle() : Int receiving m = receive { _ -> 7 }\n"
                             "fn f() : Unit = {\n" ++ computing(Form, "", "idle")),
    [{Answer, Function}] = [{Answer, lists:nth(Position, Params)}
                            || #fn_declaration{name = f, body = Body} <- Typed,
                               #e_call{callee = #e_var{name = Called, type = CalleeType},
                                       type = Answer} <- calls(Body),
                               Called =:= Name,
                               {tfn, Params, _, _} <- [CalleeType]],
    ?assertEqual("Either(Io.Error, Int)", ern_types:format(Answer, ern_types:new())),
    ?assertMatch({tfn, [], {tcon, ['Never'], []}, {tcon, ['Int'], []}}, Function).

%% report §3.10, §11.1: `==` on another module's abstract type that
%% derives equality and whose fields name a private type reads the private
%% type from the interface. A regression test: the checker stopped on it,
%% and it does not cover the descriptor builder, which had read those types
%% already
equality_reads_private_types_test() ->
    {ok, _, Interface, _} =
        ern_typecheck:check_string(['A'], "export abstract type T = T(Inner) derives equality\n"
                                          "type Inner = Inner(Int)\n"
                                          "export fn make() : T = T(Inner(1))\n"),
    {ok, Declarations} = ern_parser:parse_string("fn f(x : A.T, y : A.T) : Bool = x == y\n"),
    ?assertMatch({ok, _, _, _}, ern_typecheck:check(['M'], Declarations, [Interface])).

%% report §3.10, §4.7, §11.1: an equality constraint crosses a compiled
%% interface, inferred, through a `let`, a foreign function's `a=` and a
%% foreign type's `k=`, and a dependent's `==` reads another module's type
%% through its fields; each is checked at the dependent's instance
equality_across_an_interface_test() ->
    Function = "(Int) -> Int, a function type, does not support equality, which ",
    ?assertEqual(Function ++ "A.equal requires of its first argument",
                 imported("export fn equal(a, b) = a == b\n",
                          "fn g(k : (Int) -> Int) = A.equal(k, k)\n")),
    ?assertEqual(ok, imported("export fn equal(a, b) = a == b\n", "fn g() = A.equal(1, 2)\n")),
    ?assertEqual("Address(Int), the type of an address, does not support equality, which A.same"
                 " requires of its first argument; compare the processes behind addresses,"
                 " `Process.fromAddress(a)`",
                 imported("fn equal(a, b) = a == b\nexport let same = equal\n",
                          "fn g(x : Address(Int)) = A.same(x, x)\n")),
    ?assertEqual(Function ++ "A.member requires of its first argument",
                 imported("export foreign fn member(x : a=, xs : List(a)) : Bool ="
                          " \"lists:member/2\"\n",
                          "fn g(k : (Int) -> Int) = A.member(k, [k])\n")),
    ?assertEqual(Function ++ "A.put requires of its first argument",
                 imported("export foreign type Table(k=, v)\n"
                          "export foreign fn put(t : Table(k, v), key : k, value : v) : Unit ="
                          " \"m:put/3\"\n",
                          "fn g(t : A.Table((Int) -> Int, Int), k : (Int) -> Int) ="
                          " A.put(t, k, 1)\n")),
    ?assertEqual("`==` is not defined on A.Box((Int) -> Int), which contains a function",
                 imported("export type Box(a) = Box(a)\n",
                          "fn g(k : (Int) -> Int) = A.Box(k) == A.Box(k)\n")).

%% The module Stack: an abstract type that derives nothing, and a function
%% that answers it (report §4.4).
abstract_stack() ->
    {['Stack'], "export abstract type Stack(a) = Stack(List(a))\n"
                "export fn of(item : a) : Stack(a) = Stack([item])\n"}.

%% The first diagnostic of Importer, checked against Exporters.
diagnostic_after(Exporters, Importer) ->
    {error, [Diagnostic | _]} = checked_after(Exporters, Importer),
    Diagnostic.

%% report §3.10, §4.4, §11.5: in another module an abstract type that
%% derives neither equality nor compare is without equality: `==` and `!=`
%% on its value are refused in one text, which names the type, and so is
%% the equality constraint instantiated with it, at a call and at a name
%% taken as a value; the refusal carries the declaration the help names,
%% its module and its name, and the checker gives no help of its own
another_modules_abstract_type_without_equality_test() ->
    Itself = "`==` is not defined on Stack.Stack(Int), an abstract type that derives no equality",
    Lacking = "Stack.Stack(Int), an abstract type that derives no equality, does not support"
              " equality, ",
    ?assertEqual({Itself, undefined},
                 refusal_after([abstract_stack()],
                               "fn f(a : Stack.Stack(Int)) : Bool = a == a\n")),
    ?assertEqual({Itself, undefined},
                 refusal_after([abstract_stack()],
                               "fn f(a : Stack.Stack(Int)) : Bool = a != a\n")),
    ?assertEqual({Lacking ++ "which List.contains requires of its first argument", undefined},
                 refusal_after([abstract_stack()],
                               "fn f(a : Stack.Stack(Int)) : Bool = List.contains([a], a)\n")),
    ?assertEqual({Lacking ++ "which List.contains requires: List.contains :"
                  " (List(a=), a=) -> Bool", undefined},
                 refusal_after([abstract_stack()],
                               "fn f(a : Stack.Stack(Int)) : Bool = {\n"
                               "    let contains = List.contains;\n"
                               "    contains([a], a)\n"
                               "}\n")),
    ?assertMatch(#diagnostic{unequal = {['Stack'], 'Stack'}},
                 diagnostic_after([abstract_stack()],
                                  "fn f(a : Stack.Stack(Int)) : Bool = a == a\n")).

%% report §3.10: a comparison is read in the module that writes it, and the
%% constraint in the module that instantiates it: a third module's generic
%% function that compares builds, and compares stacks where Stack's own
%% module calls it, beside a test there that compares two, and is refused
%% at another module's call
comparison_read_where_it_stands_test() ->
    Generic = {['Generic'], "export fn same(a, b) = a == b\n"},
    Own = {['Stack'], "export abstract type Stack(a) = Stack(List(a))\n"
                      "export fn twice(stack : Stack(Int)) : Bool = Generic.same(stack, stack)\n"
                      "let compared =\n"
                      "    Test.Case(name = \"compared\","
                      " run = fn() = Test.equal(Stack([1]), Stack([1])))\n"},
    ?assertEqual({"Stack.Stack(Int), an abstract type that derives no equality, does not support"
                  " equality, which Generic.same requires of its first argument", undefined},
                 refusal_after([Generic, Own],
                               "fn f(a : Stack.Stack(Int)) : Bool = Generic.same(a, a)\n")),
    ?assertMatch({ok, _, _, _},
                 checked_after([Generic, Own], "fn f() : Bool = Generic.same(1, 1)\n")).

%% report §3.10: a type that holds another module's abstract type that
%% derives nothing is without equality, the program's own type in its own
%% module among them: through a declared type's fields, a tuple, a list and
%% a Map's key, each refusal naming the abstract type inside; and a Map
%% keyed by it that its own module made is refused at an operation in
%% another
holding_abstract_type_without_equality_test() ->
    Table = {['Stack'], "export abstract type Stack(a) = Stack(List(a))\n"
                        "export fn table() : Map(Stack(Int), Int) =\n"
                        "    Map.put(Map.empty, Stack([]), 1)\n"},
    ?assertEqual({"Stack.Stack(Int), an abstract type that derives no equality, does not support"
                  " equality, which Map.size requires of a Map's key, in its first argument",
                  undefined},
                 refusal_after([Table], "fn f() : Int = Map.size(Stack.table())\n")),
    Inside = ", which contains Stack.Stack(Int), an abstract type that derives no equality",
    Message = fun(Importer) -> element(1, refusal_after([abstract_stack()], Importer)) end,
    ?assertEqual("`==` is not defined on Box" ++ Inside,
                 Message("type Box = Box(Stack.Stack(Int))\nfn f(b : Box) : Bool = b == b\n")),
    ?assertEqual("`==` is not defined on #(Stack.Stack(Int), Int)" ++ Inside,
                 Message("fn f(a : Stack.Stack(Int)) : Bool = #(a, 1) == #(a, 1)\n")),
    ?assertEqual("`==` is not defined on List(Stack.Stack(Int))" ++ Inside,
                 Message("fn f(a : Stack.Stack(Int)) : Bool = [a] == [a]\n")),
    ?assertEqual("Stack.Stack(Int), an abstract type that derives no equality, does not support"
                 " equality, which Map.size requires of a Map's key, in its first argument",
                 Message("fn f(a : Stack.Stack(Int)) : Int =\n"
                         "    Map.size(Map.put(Map.empty, a, 1))\n")),
    ?assertMatch(#diagnostic{unequal = {['Stack'], 'Stack'}},
                 diagnostic_after([abstract_stack()],
                                  "type Box = Box(Stack.Stack(Int))\n"
                                  "fn f(b : Box) : Bool = b == b\n")).

%% report §4.4, §3.10: in its own module an abstract type that derives
%% nothing is read as any declared type is, compared by `==`, by the
%% constraint and as a Map's key
own_abstract_type_compared_test() ->
    ?assertEqual(ok, ok("export abstract type Stack(a) = Stack(List(a))\n"
                        "fn f(a : Stack(Int)) : Bool = a == a && List.contains([a], a)\n"
                        "fn g(a : Stack(Int)) : Int = Map.size(Map.put(Map.empty, a, 1))\n")).

%% report §4.4, §3.10, §3.5: another module's abstract type that derives
%% equality, or compare, has equality there, by `==`, the constraint and a
%% Map's key; `derives equality` gives the type no member, and a type that
%% derives it may declare a `compare` of its own, which gives the order
derived_equality_compared_test() ->
    Compared = "fn f(a : Stack.Stack(Int)) : Bool =\n"
               "    a == a && List.contains([a], a) && Map.size(Map.put(Map.empty, a, 1)) == 1\n",
    [?assertMatch({ok, _, _, _},
                  checked_after([{['Stack'], "export abstract type Stack(a) = Stack(List(a))"
                                             " derives " ++ Word ++ "\n"}],
                                Compared))
     || Word <- ["equality", "compare"]],
    {ok, _, #interface{values = Values}, _} =
        ern_typecheck:check_string(['Stack'], "export abstract type Stack(a) = Stack(List(a))"
                                              " derives equality\n"),
    ?assertEqual([], maps:keys(Values)),
    ?assertEqual({"`<` needs Stack.Stack(Int).compare, and Stack.Stack(Int) has no compare",
                  "hold it in a type of your own that declares `compare`"},
                 refusal_after([{['Stack'], "export abstract type Stack(a) = Stack(List(a))"
                                            " derives equality\n"}],
                               "fn f(a : Stack.Stack(Int)) : Bool = a < a\n")),
    Name = {['Name'], "export abstract type Name = Name(String) derives equality\n"
                      "export fn Name.compare(Name(a), Name(b)) : Ordering =\n"
                      "    compare(String.toLower(a), String.toLower(b))\n"},
    ?assertMatch({ok, _, _, _},
                 checked_after([Name], "fn f(a : Name.Name) : Bool = a == a && a < a\n")).

%% report §3.10, §4.4, §11.5: another module's abstract type that derives
%% is read as any declared type is, its arguments in place of its
%% parameters, so it is without equality over an argument without it,
%% named as before; and one that derives compare over a field another
%% module's abstract type without equality fills is without equality in
%% its own module and outside, outside named without its fields and with
%% no help, in its own module with the type inside it named and its help
derived_abstract_type_read_through_test() ->
    ?assertEqual({"`==` is not defined on OrderedSet.Set((Int) -> Int), which contains a"
                  " function", undefined},
                 refusal_after([], "fn f(k : (Int) -> Int) : Bool ="
                                   " OrderedSet.fromList([k]) == OrderedSet.fromList([k])\n")),
    Pair = {['Pair'], "export abstract type Pair(a) = Pair(first : a, second : Int)"
                      " derives equality\n"},
    ?assertEqual({"`==` is not defined on Pair.Pair(Stack.Stack(Int)), which contains"
                  " Stack.Stack(Int), an abstract type that derives no equality", undefined},
                 refusal_after([abstract_stack(), Pair],
                               "fn f(p : Pair.Pair(Stack.Stack(Int))) : Bool = p == p\n")),
    Key = {['Key'], "export abstract type Key = Key(String)\n"
                    "export fn make(text : String) : Key = Key(text)\n"
                    "export fn Key.compare(Key(a), Key(b)) : Ordering =\n"
                    "    compare(String.toLower(a), String.toLower(b))\n"},
    Entry = "export abstract type Entry = Entry(key : Key.Key, n : Int) derives compare\n",
    ?assertMatch(#diagnostic{message = "`==` is not defined on Entry.Entry, an abstract type"
                                       " whose fields have no equality",
                             help = undefined, unequal = undefined},
                 diagnostic_after([Key, {['Entry'], Entry}],
                                  "fn f(a : Entry.Entry) : Bool = a == a\n")),
    ?assertMatch({ok, _, _, _},
                 checked_after([Key, {['Entry'], Entry}],
                               "fn f(a : Entry.Entry) : Bool = compare(a, a) == Equal\n")),
    ?assertMatch(#diagnostic{message = "`==` is not defined on Entry, which contains Key.Key, an"
                                       " abstract type that derives no equality",
                             unequal = {['Key'], 'Key'}},
                 diagnostic_after([Key], Entry ++ "fn f(a : Entry) : Bool = a == a\n")).

%% report §4.4, §11.5: `derives equality` on an abstract type is refused
%% over a field whose type is without equality in a module that declares
%% none of the types it names: a function type, with the help that removes
%% the mark; the module's own abstract type that derives nothing, with the
%% help that names its declaration where it may take the mark and none
%% where it may not; another module's, whose declaration the build names;
%% and a library's that holds a reply, with none. The type's parameters, a
%% type that derives equality and the type itself in its own fields have
%% equality there. Each refusal is reported alone
derives_equality_over_a_field_test() ->
    ?assertEqual({"Ticket cannot derive equality: () -> Int has no equality",
                  "remove `derives equality`; no other module can compare a Ticket"},
                 refusal_and_help("export abstract type Ticket = Ticket(id : Int, note : () -> Int)"
                                  " derives equality\n")),
    ?assertEqual({"Entry cannot derive equality: List((Int) -> Int) has no equality",
                  "remove `derives equality`; no other module can compare an Entry"},
                 refusal_and_help("export abstract type Entry = Entry(List((Int) -> Int))"
                                  " derives equality\n")),
    Tree = "export abstract type Tree(a) = Leaf(a) | Node(Forest(a)) derives equality\n",
    ?assertEqual({"Tree cannot derive equality: Forest(a) has no equality",
                  "end Forest's declaration with `derives equality`"},
                 refusal_and_help(Tree ++ "export abstract type Forest(a) ="
                                          " Forest(List(Tree(a)))\n")),
    ?assertEqual({"Tree cannot derive equality: Forest(a) has no equality", undefined},
                 refusal_and_help(Tree ++ "export abstract type Forest(a) ="
                                          " Forest(trees : List(Tree(a)), note : () -> Int)\n")),
    ?assertMatch(#diagnostic{message = "Holder cannot derive equality: Stack.Stack(Int) has no"
                                       " equality",
                             help = undefined, unequal = {['Stack'], 'Stack'}},
                 diagnostic_after([abstract_stack()],
                                  "export abstract type Holder = Holder(Stack.Stack(Int))"
                                  " derives equality\n")),
    ?assertMatch(#diagnostic{message = "Holder cannot derive equality: Tcp.SocketMsg has no"
                                       " equality",
                             help = undefined, unequal = undefined},
                 diagnostic_after([], "export abstract type Holder = Holder(Tcp.SocketMsg)"
                                      " derives equality\n")),
    ?assertEqual(ok, ok("export abstract type Box(a) = Box(items : List(a), inner : Inner)"
                        " derives equality\n"
                        "export abstract type Inner = Inner(Int) derives equality\n"
                        "export abstract type Tree = Leaf | Node(List(Tree)) derives equality\n")),
    ?assertEqual(["Ticket cannot derive equality: () -> Int has no equality"],
                 refusals("export abstract type Ticket = Ticket(() -> Int) derives equality\n"
                          "fn f() : Int = \"s\"\n")).

%% report §4.4, §11.5: `derives equality` on a type that is not abstract is
%% refused, with the help that removes it, whatever its fields hold, before
%% any refusal of the mark over a field, and alone
derives_equality_not_abstract_test() ->
    Refused = {"Point derives equality and is not abstract",
               "remove `derives equality`; only an abstract type takes it"},
    ?assertEqual(Refused, refusal_and_help("type Point = Point(x : Int) derives equality\n")),
    ?assertEqual(Refused, refusal_and_help("type Point = Point(f : () -> Int) derives equality\n")),
    ?assertEqual(["Point derives equality and is not abstract"],
                 refusals("export abstract type Ticket = Ticket(() -> Int) derives equality\n"
                          "type Point = Point(Int) derives equality\n"
                          "fn f() : Int = \"s\"\n")).

%% report §3.10, §4.4: what the rule leaves: a value `Foreign.term` took of
%% another module's abstract type, a `Process`, another module's foreign
%% type, and `Clock.Alarm`, whose representation is foreign, each compared
%% by the runtime's exact equality
equality_the_rule_leaves_test() ->
    ?assertMatch({ok, _, _, _},
                 checked_after([abstract_stack(),
                                {['Handle'], "export foreign type Handle\n"}],
                               "fn f(a : Stack.Stack(Int), p : Process, h : Handle.Handle,"
                               " alarm : Clock.Alarm) : Bool =\n"
                               "    Foreign.term(a) == Foreign.term(a) && p == p && h == h"
                               " && alarm == alarm\n")).

%% report §11.5: an abstract type that derives nothing is named, and
%% nothing its module hides: one that holds a reply, of the library, and
%% one that holds a function, neither with the declaration a help names,
%% since neither may take the mark
refusal_names_nothing_hidden_test() ->
    ?assertMatch(#diagnostic{message = "`==` is not defined on Tcp.SocketMsg, an abstract type"
                                       " that derives no equality",
                             unequal = undefined},
                 diagnostic_after([], "fn f(a : Tcp.SocketMsg) : Bool = a == a\n")),
    ?assertMatch(#diagnostic{message = "`==` is not defined on Ticket.Ticket, an abstract type"
                                       " that derives no equality",
                             unequal = undefined},
                 diagnostic_after([{['Ticket'], "export abstract type Ticket ="
                                                " Ticket(id : Int, note : () -> Int)\n"}],
                                  "fn f(a : Ticket.Ticket) : Bool = a == a\n")).

%% report §4.5, §4.8, §4.9, §3.5, Appendix E.1, §11.1: another module's
%% members reach a dependent through its compiled interface, an operator,
%% `negate`, `compare` and a derived `compare` with its requirement, and a
%% type without the member has no operator; a declaration's requirement is
%% in its interface and supplied at the dependent's call: at a known type,
%% refused where the type lacks the member or it has another shape, at a
%% variable the dependent's own requirement, `show` among them, refused
%% where the dependent declares none; taken as a value it is supplied, and
%% a top-level `let` of it is refused
members_and_requirements_across_an_interface_test() ->
    Distance = "export type Distance = Distance(Int)\n",
    Plus = "export fn Distance.+(Distance(a), Distance(b)) : Distance = Distance(a + b)\n"
           "export fn Distance.negate(Distance(a)) : Distance = Distance(-a)\n"
           "export fn Distance.compare(Distance(a), Distance(b)) : Ordering = compare(a, b)\n",
    ?assertEqual(ok, imported(Distance ++ Plus,
                              "fn g(d : A.Distance) : Bool = d + -d < A.Distance(1)\n")),
    ?assertEqual("`+` is not defined on A.Distance",
                 imported(Distance, "fn g(d : A.Distance) : A.Distance = d + d\n")),
    Pair = "export type Pair(a, b) = Pair(first : a, second : b) derives compare\n",
    ?assertEqual(ok, imported(Pair, "fn g(x : A.Pair(Int, String), y : A.Pair(Int, String)) :"
                                    " Bool = x < y\n")),
    ?assertEqual("`<` needs A.Pair(Int, Map(Int, Int)).compare, and Map(Int, Int) has no compare",
                 imported(Pair, "fn g(x : A.Pair(Int, Map(Int, Int)),"
                                " y : A.Pair(Int, Map(Int, Int))) : Bool = x < y\n")),
    Unique = "export fn unique(list : List(a)) : List(a) needs a.compare ="
             " OrderedSet.toList(OrderedSet.fromList(list))\n",
    Describe = "export fn describe(x : a) : String needs a.show = Io.show(x)\n",
    Total = "export type Vec = Vec(Int)\nexport fn Vec.+(Vec(a), Vec(b)) : Float = 1.0\n"
            "export fn total(list : List(a), zero : a) : a needs a.+ ="
            " List.foldLeft(list, zero, fn(acc, x) = acc + x)\n",
    [?assertEqual({Importer, Expected}, {Importer, imported(Exporter, Importer)})
     || {Exporter, Importer, Expected} <-
            [{Unique, "fn g() : List(Int) = A.unique([3, 1])\n", ok},
             {Unique, "fn g(m : Map(Int, Int)) = A.unique([m])\n",
              "A.unique needs Map(Int, Int).compare, and Map(Int, Int) has no compare"},
             {Unique, "fn g(xs : List(b)) : List(b) = A.unique(xs)\n",
              "A.unique needs b.compare, which g does not declare"},
             {Unique, "fn g(xs : List(b)) : List(b) needs b.compare = A.unique(xs)\n", ok},
             {Unique, "fn g(xss : List(List(Int))) : List(List(Int)) = List.map(xss, A.unique)\n",
              ok},
             {Unique, "let u = A.unique\n",
              "A.unique needs a.compare, which a top-level `let` cannot declare"},
             {Describe, "fn g() : String = A.describe(1)\n", ok},
             {Describe, "fn g(x : b) : String = A.describe(x)\n",
              "A.describe needs b.show, which g does not declare"},
             {Describe, "fn g(x : b) : String needs b.show = A.describe(x)\n", ok},
             {Total, "fn g() : Int = A.total([1, 2], 0)\n", ok},
             {Total, "fn g(v : A.Vec) : A.Vec = A.total([v], v)\n",
              "A.total needs A.Vec.+ : (A.Vec, A.Vec) -> A.Vec, and A.Vec.+ answers Float"}]].

%% report §4.2, §4.9, §11.5: an error over a requirement names the callee
%% as a call's other errors do, another module's function whole, from the
%% root, though the call writes it relative to its namespace, through a
%% compiled interface, and the module's own bare; a function taken as a
%% value and a top-level `let` of one among them. The help names the
%% enclosing declaration, and a type is printed whole. A regression test:
%% every such error named the callee bare
requirement_callee_named_whole_test() ->
    Util = "export fn unique(list : List(a)) : List(a) needs a.compare ="
           " OrderedSet.toList(OrderedSet.fromList(list))\n"
           "export type Vec = Vec(Int)\nexport fn Vec.+(Vec(a), Vec(b)) : Float = 1.0\n"
           "export fn total(list : List(a), zero : a) : a needs a.+ ="
           " List.foldLeft(list, zero, fn(acc, x) = acc + x)\n",
    [?assertEqual({Importer, Expected}, {Importer, nested_refusal(Util, Importer)})
     || {Importer, Expected} <-
            [{"fn g() : List(Int) = Util.unique(1, 2)\n",
              {"App.Util.unique takes 1 argument, not 2", undefined}},
             {"fn g(m : Map(Int, Int)) : List(Map(Int, Int)) = Util.unique([m])\n",
              {"App.Util.unique needs Map(Int, Int).compare, and Map(Int, Int) has no compare",
               "hold it in a type of your own that declares `compare`"}},
             {"fn g(xs : List(b)) : List(b) = Util.unique(xs)\n",
              {"App.Util.unique needs b.compare, which g does not declare",
               "add `needs b.compare` to g's signature"}},
             {"fn g(xss : List(List(b))) : List(List(b)) = List.map(xss, Util.unique)\n",
              {"App.Util.unique needs b.compare, which g does not declare",
               "add `needs b.compare` to g's signature"}},
             {"let u = Util.unique\n",
              {"App.Util.unique needs a.compare, which a top-level `let` cannot declare",
               "declare a `fn` with `needs a.compare`"}},
             {"fn g(v : Util.Vec) : Util.Vec = Util.total([v], v)\n",
              {"App.Util.total needs App.Util.Vec.+ : (App.Util.Vec, App.Util.Vec) ->"
               " App.Util.Vec, and App.Util.Vec.+ answers Float",
               "a requirement names `+` at one type, (a, a) -> a; a function that takes"
               " the operation"
                  " as a parameter takes this one"}},
             {"fn unique(list : List(a)) : List(a) needs a.compare = list\n"
              "fn g(xs : List(b)) : List(b) = unique(xs)\n",
              {"unique needs b.compare, which g does not declare",
               "add `needs b.compare` to g's signature"}},
             {"fn unique(list : List(a)) : List(a) needs a.compare = list\n"
              "fn g(xss : List(List(b))) : List(List(b)) = List.map(xss, unique)\n",
              {"unique needs b.compare, which g does not declare",
               "add `needs b.compare` to g's signature"}}]].

%% report §4.2, §11.2: each qualifier a `.erc` records, with the namespace
%% it resolves to in the tree as it now is, by which the shell's reload
%% finds a module whose name would now resolve elsewhere: `Util` from
%% App.Main is App.Util while that module stands, and the root's once it
%% has gone
qualifiers_resolve_in_the_tree_as_it_is_test() ->
    Namespace = ['App', 'Main'],
    Tree = fun(Namespaces) -> fun(Candidate) -> lists:member(Candidate, Namespaces) end end,
    ?assertEqual([{['Util'], ['App', 'Util']}, {['Util', 'Deep'], ['App', 'Util', 'Deep']}],
                 ern_resolve:qualifiers([['Util'], ['Util', 'Deep']], Namespace,
                                        Tree([['App'], ['App', 'Util']]))),
    ?assertEqual([{['Util'], ['Util']}],
                 ern_resolve:qualifiers([['Util']], Namespace, Tree([['App']]))).

%% report §4.2, §11.1: under `use Lib.Box` in Top.App, `Box` names the
%% target, before a name and a module under it, and the `.erc` records the
%% target with the namespace it resolved to in place of each qualifier the
%% `use` routes, beside `Top.Box`, which reaches the module the `use`
%% hides; the shell's reload, resolving what is recorded in the tree as it
%% is, finds what the build found. The shortest resolving form of a name
%% under the target is the `use`'s, and of the hidden module the one with
%% another first segment
use_resolution_test() ->
    Namespace = ['Top', 'App'],
    Tree = [['Top'], Namespace, ['Top', 'Box'], ['Lib'], ['Lib', 'Box'], ['Lib', 'Box', 'Inner']],
    IsNamespace = fun(Candidate) -> lists:member(Candidate, Tree) end,
    {ok, Parsed} = ern_parser:parse_string("use Lib.Box\n\n"
                                           "fn f() : Int = Box.seal() + Box.Inner.one"
                                           " + Top.Box.open()\n"),
    {Declarations, Resolved, []} = ern_resolve:resolved(Parsed, Namespace, IsNamespace),
    ?assertEqual([['Lib', 'Box'], ['Lib', 'Box', 'Inner'], ['Top', 'Box']],
                 lists:sort(names_namespaces(Declarations))),
    ?assertMatch([#use{namespace = ['Lib', 'Box']} | _], Declarations),
    Recorded = [{{use, ['Lib', 'Box']}, ['Lib', 'Box']}, {['Top', 'Box'], ['Top', 'Box']}],
    ?assertEqual(Recorded, Resolved),
    ?assertEqual(Recorded, ern_resolve:qualifiers([Key || {Key, _} <- Recorded], Namespace,
                                                  IsNamespace)),
    Uses = ern_resolve:uses(Declarations),
    ?assertEqual([['Box'], ['Box', 'Inner'], ['Top', 'Box'], ['Box']],
                 [ern_resolve:shortest(Name, Namespace, Uses, IsNamespace)
                  || Name <- [['Lib', 'Box'], ['Lib', 'Box', 'Inner'], ['Top', 'Box']]]
                 ++ [ern_resolve:shortest(['Top', 'Box'], Namespace, #{}, IsNamespace)]).

%% The namespaces of the qualified values a module's declarations name.
names_namespaces(Declarations) ->
    names_namespaces(Declarations, []).

names_namespaces(#e_var{namespace = [_ | _] = Namespace}, Acc) ->
    [Namespace | Acc];
names_namespaces(Node, Acc) when is_tuple(Node) ->
    names_namespaces(tuple_to_list(Node), Acc);
names_namespaces(Nodes, Acc) when is_list(Nodes) ->
    lists:foldl(fun names_namespaces/2, Acc, Nodes);
names_namespaces(_, Acc) ->
    Acc.

%% report §11.5, §4.2, §5.6: a diagnostic prints another module's type and
%% constructor whole, from the root, and the code it writes, in its message
%% or its help, in its shortest resolving form where the error stands: an
%% annotation, a mailbox type, the form a message asks for, a fill as the
%% source writes it, and the patterns a `match` does not cover; a name
%% nothing declares has the namespace its first segment names whole, and is
%% as written where that names none. A regression test: the code was
%% printed whole and a constructor bare
names_in_diagnostics_test() ->
    Util = "export type Shape = Circle(radius : Int) | Square(side : Int) | Dot\n"
           "export type Box(a) = Box(a)\n"
           "export type Msg = Ping\n"
           "export fn isEmpty(x : Int) : Bool = x == 0\n",
    Main = "fn t1() = Peer.compute(\"p\", fn() = Util.Box([]), 100)\n"
           "fn t2() : Int = receive { Util.Ping -> 1 }\n"
           "fn mk() : Util.Box((a) -> a) = Util.Box(fn(x) = x)\n"
           "let t6 = mk()\n"
           "fn t7(s : Util.Shape) : Int = match s { Util.Square(side = _) -> 2 | Util.Dot -> 3 }\n"
           "fn t8(b : Util.Box(Util.Shape)) : Int = match b { Util.Box(Util.Dot) -> 1 }\n"
           "type Mark = Circle | Spot\n"
           "fn t9(p : #(Mark, Util.Shape)) : Int =\n"
           "    match p { #(Spot, _) -> 1 | #(_, Util.Square(=side)) -> side"
           " | #(_, Util.Dot) -> 0 }\n"
           "fn a15(s : Util.Shape) : Int = s.side\n"
           "fn a16() : Util.Shape = Util.Square(sid = 2)\n"
           "fn c8() : Util.Shape = Util.Square(side = \"a\")\n"
           "fn d1() : Util.Shape = Util.Dot(1)\n"
           "fn d2() : Util.Box(Int) = Util.Box(=x)\n"
           "fn d3() : Util.Shape = Util.Square\n"
           "fn d4(s : Util.Shape) : Int = match s { Util.Square -> 1 | _ -> 2 }\n"
           "type Ops2 = Ops2(isEmpty : (Int) -> Bool, isSubset : (Int) -> Bool)\n"
           "let o = Ops2(..Util)\n"
           "type Ops3 = Ops3(isEmpty : (Int) -> Bool)\n"
           "let p = Ops3(..Util, isEmpty.x = 1)\n"
           "fn n1() : Int = Util.Nope.frob(1)\n"
           "fn n4(x : Nope.Thing) : Int = 1\n"
           "fn n7() : Int = App.Nope.frob(1)\n"
           "fn r1(f : () -> Unit receiving Util.Msg) : Unit = f()\n",
    ?assertEqual(
       [{"Peer.compute answers a value of type App.Util.Box(List(a)), which holds a type"
         " variable, so whether it crosses is not known here",
         "give the function its result type, `fn() : Util.Box(List(...)) = ...`: the value"
         " crosses back to this node, and its type is known whole by the end of the definition"
         " the compute is written in", []},
        {"`receive` needs a mailbox, and t2 receives nothing",
         "give t2 its mailbox type, `receiving Util.Msg`",
         ["`: Int` without `receiving` declares that t2 receives nothing"]},
        {"the type of t6, App.Util.Box((a) -> a), is not determined, and a top-level `let`"
         " whose initializer is no value is not generalized where its type holds a function",
         "annotate it, `let t6 : Util.Box((...) -> ...) = ...`", []},
        {"match on App.Util.Shape is not exhaustive; missing Util.Circle()", undefined, []},
        {"match on App.Util.Box(App.Util.Shape) is not exhaustive; missing"
         " Util.Box(Util.Circle()) and Util.Box(Util.Square())", undefined, []},
        {"match on #(Mark, App.Util.Shape) is not exhaustive; missing #(Circle, Util.Circle())",
         undefined, []},
        {"not every constructor of App.Util.Shape has the field side: App.Util.Circle has none",
         undefined, []},
        {"App.Util.Square has no field sid", undefined, []},
        {"the field side: expected Int, found String", undefined,
         ["App.Util.Square declares side : Int"]},
        {"App.Util.Dot takes no fields", undefined, []},
        {"App.Util.Box has one positional field", "write `Util.Box(x)`", []},
        {"App.Util.Square has named fields", "write `Util.Square(side = ...)`", []},
        {"App.Util.Square has named fields", "write `Util.Square()` to match any App.Util.Square",
         []},
        {"`Ops2(..Util)` lacks isSubset: App.Util has no isSubset", undefined, []},
        {"`isEmpty.x` is a path, which updates a value, and `..Util` names a namespace",
         undefined, []},
        {"unknown name App.Util.Nope.frob", undefined, []},
        {"unknown type Nope.Thing", undefined, []},
        {"unknown name App.Nope.frob", undefined, []},
        {"f needs a mailbox, and r1 receives nothing",
         "give r1 its mailbox type, `receiving Util.Msg`",
         ["`: Unit` without `receiving` declares that r1 receives nothing"]}],
       [{Message, Help, [Text || {_, Text} <- Labels]}
        || #diagnostic{message = Message, help = Help, labels = Labels}
               <- nested_diagnostics(Util, Main)]).

%% report §11.5: a prelude type a type of the module hides prints as
%% `Prelude.x` and the module's own plain, in a message and in a witness,
%% and a prelude function or a module's own a binding hides as
%% `Prelude.x` and whole. A regression test: the module's own printed
%% qualified and the prelude's plain
hidden_names_in_diagnostics_test() ->
    Option = "type Option(a) = Nope | Yep(a)\n",
    ?assertEqual("the body does not have the declared result type: expected Option(Int),"
                 " found Int",
                 refusal(Option ++ "fn c1() : Option(Int) = 3\n")),
    ?assertEqual("the body does not have the declared result type: expected"
                 " Prelude.Option(Int), found Int",
                 refusal(Option ++ "fn c2() : Prelude.Option(Int) = 3\n")),
    ?assertEqual("match on Option(Int) is not exhaustive; missing Nope",
                 refusal(Option ++ "fn c6(o : Option(Int)) : Int = match o { Yep(n) -> n }\n")),
    ?assertEqual("the pattern does not fit the value: expected Prelude.Reason, found Reason",
                 refusal("type Reason = Mine | Unknown\n"
                         "fn g(r : Prelude.Reason) : Int = match r { Unknown -> 1 | _ -> 2 }\n")),
    ?assertEqual("the argument does not fit Prelude.send: expected Address(a), found Int",
                 refusal("fn k5(send : Int) : Unit = Prelude.send(1, 2)\n")),
    ?assertEqual("the argument does not fit M.area: expected Int, found String",
                 refusal("fn area(x : Int) : Int = x\n"
                         "fn k1(area : String) : Int = M.area(\"s\")\n")).

%% Importer's errors, Importer the module App.Main and Exporter App.Util,
%% compiled first, which `Util` names from App.Main (report §4.2).
nested_diagnostics(Exporter, Importer) ->
    {ok, _, Interface, _} = ern_typecheck:check_string(['App', 'Util'], Exporter),
    Namespace = ['App', 'Main'],
    IsNamespace = fun(Candidate) -> lists:member(Candidate, [['App'], ['App', 'Util'], Namespace])
                  end,
    {ok, Parsed} = ern_parser:parse_string(Importer),
    {Declarations, _, TooLong} = ern_resolve:resolved(Parsed, Namespace, IsNamespace),
    Shortest = ern_resolve:shortest(Namespace, Namespace, ern_resolve:uses(Declarations),
                                    IsNamespace),
    {error, Diagnostics} =
        ern_typecheck:check_resolved(Namespace, Declarations, [ern_interface:written(Interface)],
                                     Shortest, TooLong, IsNamespace),
    Diagnostics.

%% Importer's first error and its help, Importer the module App.Main and
%% Exporter App.Util, compiled first, which `Util` names from App.Main
%% (report §4.2).
nested_refusal(Exporter, Importer) ->
    {ok, _, Interface, _} = ern_typecheck:check_string(['App', 'Util'], Exporter),
    Namespace = ['App', 'Main'],
    IsNamespace = fun(Candidate) -> lists:member(Candidate, [['App'], ['App', 'Util'], Namespace])
                  end,
    {ok, Parsed} = ern_parser:parse_string(Importer),
    {Declarations, _, TooLong} = ern_resolve:resolved(Parsed, Namespace, IsNamespace),
    Shortest = ern_resolve:shortest(Namespace, Namespace, ern_resolve:uses(Declarations),
                                    IsNamespace),
    {error, [#diagnostic{message = Message, help = Help} | _]} =
        ern_typecheck:check_resolved(Namespace, Declarations, [ern_interface:written(Interface)],
                                     Shortest, TooLong, IsNamespace),
    {Message, Help}.

%% report §11.1, §4.2: the interface carries each private type an exported
%% signature names wherever an arrow's effect names it, a mailbox type an
%% exported function receives, one a function parameter or result receives
%% and one a function in an exported type's field receives, with those
%% their fields name, beside those an abstract type's fields name, and no
%% other private type; a dependent describes a value of each and cannot
%% name it. A regression test: the interface carried those an abstract
%% type's fields name alone, and a dependent describing an address of a
%% private mailbox type faulted; the descriptors built from them are the
%% shell's tests' and the integration tests'
interface_carries_named_private_types_test() ->
    {ok, _, #interface{private_types = PrivateTypes} = Interface, _} =
        ern_typecheck:check_string(
          ['A'],
          "type Msg = Add(Int) | Get(Reply(Inner))\n"
          "type Inner = Inner(Int)\n"
          "type Job = Job\n"
          "type Done = Done\n"
          "type Step = Step\n"
          "type Field = Field(Int)\n"
          "type Kept = Kept(Int)\n"
          "export abstract type Hidden = Hidden(Field)\n"
          "export type Task = Task(run : () -> Unit receiving Step)\n"
          "export fn count(total : Int) : Unit receiving Msg = receive { _ -> count(total) }\n"
          "export fn run(job : () -> Unit receiving Job) : Unit = Unit\n"
          "export fn later() : () -> Unit receiving Done =\n"
          "    fn() : Unit receiving Done = receive { _ -> Unit }\n"
          "export fn kept() : Int = match Kept(1) { Kept(n) -> n }\n"),
    ?assertEqual([['A', 'Done'], ['A', 'Field'], ['A', 'Inner'], ['A', 'Job'], ['A', 'Msg'],
                  ['A', 'Step']],
                 lists:sort(maps:keys(PrivateTypes))),
    {ok, Spawn} = ern_parser:parse_string("fn f() : Unit = {\n"
                                          "    let p = spawn(fn() = A.count(0));\n"
                                          "    Unit\n"
                                          "}\n"),
    {ok, _, _, Env} = ern_typecheck:check(['M'], Spawn, [Interface]),
    ?assertMatch(#type_info{qualified_name = ['A', 'Msg']},
                 ern_typecheck:described_type(['A', 'Msg'], Env)),
    {ok, Named} = ern_parser:parse_string("fn f(x : A.Msg) : Int = 1\n"),
    ?assertMatch({error, [#diagnostic{message = "A.Msg is a type A keeps private"}]},
                 ern_typecheck:check(['M'], Named, [Interface])).

%% report §11.5, §4.2: a dependent that names a type another module keeps
%% private, which that module's interface carries, is refused as private,
%% on the type as written, with no namespace to load; a qualified type
%% nothing declares stays unknown. A regression test, written after the
%% code: the private type was refused as unknown; it does not cover the
%% prompt, which the shell's tests do
private_type_named_by_a_dependent_test() ->
    {ok, _, Interface, _} =
        ern_typecheck:check_string(['Plain'],
                                   "type Msg = Add(Int)\n"
                                   "export fn count(total : Int) : Unit receiving Msg =\n"
                                   "    receive { Add(amount) -> count(total + amount) }\n"),
    {ok, Named} = ern_parser:parse_string("fn f(x : Address(Plain.Msg)) : Int = 1\n"),
    ?assertMatch({error, [#diagnostic{span = {1, 18, _},
                                      message = "Plain.Msg is a type Plain keeps private",
                                      help = "`export type Msg` in Plain exports it",
                                      unknown_namespace = undefined}]},
                 ern_typecheck:check(['M'], Named, [Interface])),
    {ok, Absent} = ern_parser:parse_string("fn f(x : Plain.Absent) : Int = 1\n"),
    ?assertMatch({error, [#diagnostic{message = "unknown type Plain.Absent",
                                      unknown_namespace = ['Plain']}]},
                 ern_typecheck:check(['M'], Absent, [Interface])).

%% report §11.5, §4.2, §11.1: a dependent that names a function or a binding
%% another module keeps private, whose form its compiled form carries, is
%% refused as private, `a function` or `a binding`, with no namespace to
%% load, a foreign function among the functions; a name nothing declares
%% stays unknown; and a private value changes no hash a dependent records. A
%% regression test, written after the code
%% (the log's *The Claims, the README and the Tour*): the private name was
%% refused as unknown; the prompt is ern_shell_tests'
private_value_named_by_a_dependent_test() ->
    Source = "fn start() : Int = 1\n"
             "let house = 5\n"
             "foreign fn now() : Int = \"erlang:system_time/0\"\n"
             "export fn used() : Int = start() + house + now()\n",
    {ok, _, Interface, _} = ern_typecheck:check_string(['Plain'], Source),
    Refused = fun(Text) ->
                  {ok, Named} = ern_parser:parse_string(Text),
                  {error, [#diagnostic{message = Message, help = Help,
                                       unknown_namespace = Namespace}]} =
                      ern_typecheck:check(['M'], Named, [Interface]),
                  {Message, Help, Namespace}
              end,
    %% report §11.5: the help writes the export in the module that declares
    %% the name
    ?assertEqual({"Plain.start is a function Plain keeps private",
                  "`export fn start` in Plain exports it", undefined},
                 Refused("fn f() : Int = Plain.start()\n")),
    ?assertEqual({"Plain.house is a binding Plain keeps private",
                  "`export let house` in Plain exports it", undefined},
                 Refused("fn f() : Int = Plain.house\n")),
    ?assertEqual({"Plain.now is a function Plain keeps private",
                  "`export fn now` in Plain exports it", undefined},
                 Refused("fn f() : Int = Plain.now()\n")),
    ?assertEqual({"unknown name Plain.absent", undefined, ['Plain']},
                 Refused("fn f() : Int = Plain.absent\n")),
    {ok, _, More, _} = ern_typecheck:check_string(['Plain'],
                                                  Source ++ "fn more() : Int = 2\n"),
    ?assertEqual(ern_interface:hash(Interface), ern_interface:hash(More)).

%% report §11.5, §4.2, §11.1: what resolves to a member that its module
%% declares without `export`, an operator, a compare through `<` and its
%% kin and through `compare(a, b)`, a prefix `-`, a requirement that names
%% the member, and a derived compare that reaches it through a field, is
%% refused in another module as private, with the help that exports it:
%% the compiled form carries a private member as it carries a private
%% function. A type without the member keeps its refusal; a derived member
%% is exported with its type; the type's own module supplies its private
%% member to another module's function; and an exported member is reached.
%% A regression test: the type was said to have no member, `+` to be not
%% defined on it, and a derived compare to be over a field without one
private_member_named_by_a_dependent_test() ->
    Members = "fn Money.+(a : Money, b : Money) : Money = a\n"
              "fn Money.compare(a : Money, b : Money) : Ordering = Equal\n"
              "fn Money.negate(a : Money) : Money = a\n",
    Rest = "export type Money = Money(Int)\n"
           "export type Plain = Plain(Int)\n"
           "export type Dated = Dated(Int) derives compare\n"
           "export fn sortedHere(list : List(Money)) : List(Money) = List.sort(list)\n",
    {ok, _, Private, _} = ern_typecheck:check_string(['Bank'], Members ++ Rest),
    Exported = lists:flatten(string:replace(Members, "fn ", "export fn ", all)),
    {ok, _, Public, _} = ern_typecheck:check_string(['Bank'], Exported ++ Rest),
    Checked = fun(Interface, Text) ->
                  {ok, Named} = ern_parser:parse_string(Text),
                  case ern_typecheck:check(['M'], Named, [Interface]) of
                      {error, [#diagnostic{message = Message, help = Help} | _]} ->
                          {Message, Help};
                      {ok, _, _, _} ->
                          ok
                  end
              end,
    Kept = fun(Member) ->
               {"Bank.Money." ++ Member ++ " is a member Bank keeps private",
                "`export fn Money." ++ Member ++ "` in Bank exports it"}
           end,
    Money = "fn f(a : Bank.Money) : ",
    [?assertEqual({Text, Expected}, {Text, Checked(Private, Money ++ Text)})
     || {Text, Expected} <- [{"Bank.Money = a + a\n", Kept("+")},
                             {"Bool = a < a\n", Kept("compare")},
                             {"Bool = a >= a\n", Kept("compare")},
                             {"Ordering = compare(a, a)\n", Kept("compare")},
                             {"Bank.Money = -a\n", Kept("negate")},
                             {"List(Bank.Money) = List.sort([a])\n", Kept("compare")}]],
    [?assertEqual({Text, ok}, {Text, Checked(Public, Money ++ Text)})
     || Text <- ["Bank.Money = a + a\n", "Bool = a < a\n", "Ordering = compare(a, a)\n",
                 "Bank.Money = -a\n", "List(Bank.Money) = List.sort([a])\n"]],
    ?assertEqual({"`+` is not defined on Bank.Plain", undefined},
                 Checked(Private, "fn f(a : Bank.Plain) : Bank.Plain = a + a\n")),
    ?assertEqual({"`<` needs Bank.Plain.compare, and Bank.Plain has no compare",
                  "hold it in a type of your own that declares `compare`"},
                 Checked(Private, "fn f(a : Bank.Plain) : Bool = a < a\n")),
    ?assertEqual(ok, Checked(Private, "fn f(a : Bank.Dated) : Bool = a < a\n")),
    ?assertEqual(ok, Checked(Private, "fn f(a : Bank.Money) : List(Bank.Money) ="
                                      " Bank.sortedHere([a])\n")),
    [?assertEqual({Text, Kept("compare")}, {Text, Checked(Private, Text)})
     || Text <- ["type W = W(Bank.Money) derives compare\n",
                 "type W = W(List(Bank.Money)) derives compare\n"]],
    ?assertEqual(ok, Checked(Public, "type W = W(Bank.Money) derives compare\n")),
    ?assertEqual({"W.compare cannot be derived: Bank.Plain has no compare",
                  "declare `fn W.compare` yourself, or hold a field whose type has a compare"},
                 Checked(Private, "type W = W(Bank.Plain) derives compare\n")).

%% report §11.5: a mismatch at a call names a variable of the callee's
%% instance as the label's signature names it, by its declaration's name,
%% the prelude's or the module's own. A regression test: `spawnMonitored`'s
%% wrap printed `(Down) -> a` under the label's `(Down) -> m`; it does not
%% cover a callee that is no name, whose label is its inferred type
argument_mismatch_names_variables_as_the_label_test() ->
    Refused = fun(Text) ->
                  {error, [#diagnostic{message = Message, labels = [{_, Label}]} | _]} =
                      check(Text),
                  {Message, Label}
              end,
    ?assertEqual({"the argument does not fit spawnMonitored: expected (Down) -> m,"
                  " found (Int) -> Msg",
                  "spawnMonitored : (() -> Unit receiving n, (Down) -> m) -> Address(n)"
                  " receiving m"},
                 Refused("type Msg = Done(Int)\n"
                         "export fn main() : Unit receiving Msg = {\n"
                         "    let me = self();\n"
                         "    let _ = spawnMonitored(fn() = send(me, Done(1)), Done);\n"
                         "    Unit\n"
                         "}\n")),
    ?assertEqual({"the argument does not fit pick: expected (Int) -> v, found (String) -> String",
                  "pick : (k, (k) -> v) -> v"},
                 Refused("fn pick(key : k, f : (k) -> v) : v = f(key)\n"
                         "fn g() : String = pick(1, fn(text : String) = text)\n")).

%% report §4.2: a name under `Ernest` is the toolchain's own and no
%% program's: a module outside `Ernest` that names a value, a type or a
%% constructor there, or fills from a namespace there, is refused as naming
%% an unknown one, the message saying why, though the module's interface is
%% given, and is offered no module to load; a module under `Ernest`, the
%% shell's, names it. A regression test: a program whose load path held the
%% shell's build named its functions; it does not cover the shell's prompt
toolchains_own_names_test() ->
    {ok, _, Interface, _} =
        ern_typecheck:check_string(['Ernest', 'Shell', 'Style'],
                                   "export type Mode = Quiet | Loud\n"
                                   "export fn quiet() : Int = 1\n"),
    Checked = fun(Namespace, Text) ->
                  {ok, Named} = ern_parser:parse_string(Text),
                  case ern_typecheck:check(Namespace, Named, [Interface]) of
                      {error, [#diagnostic{message = Message, unknown_namespace = Unknown}]} ->
                          {Message, Unknown};
                      {ok, _, _, _} ->
                          ok
                  end
              end,
    Why = ": a name under Ernest is the toolchain's own, and no program's",
    ?assertEqual({"unknown name Ernest.Shell.Style.quiet" ++ Why, undefined},
                 Checked(['Main'], "fn f() : Int = Ernest.Shell.Style.quiet()\n")),
    ?assertEqual({"unknown type Ernest.Shell.Style.Mode" ++ Why, undefined},
                 Checked(['Main'], "fn f(mode : Ernest.Shell.Style.Mode) : Int = 1\n")),
    ?assertEqual({"unknown constructor Ernest.Shell.Style.Loud" ++ Why, undefined},
                 Checked(['Main'], "fn f() = Ernest.Shell.Style.Loud\n")),
    ?assertEqual({"unknown name Ernest.Shell.Style.quiet" ++ Why, undefined},
                 Checked(['Main'], "type P = P(quiet : () -> Int)\n"
                                   "fn f() : P = P(..Ernest.Shell.Style)\n")),
    ?assertEqual(ok, Checked(['Ernest', 'Shell'], "fn f() : Int = Ernest.Shell.Style.quiet()\n")).

%% report §4.2, §11.5: a `use` whose target stands under `Ernest` is
%% refused at its target in the words of a name there, the target named
%% whole, though the module's interface is given; one under `Ernest` names
%% it. Written with the fix
toolchains_own_use_test() ->
    {ok, _, Interface, _} =
        ern_typecheck:check_string(['Ernest', 'Shell', 'Style'], "export fn quiet() : Int = 1\n"),
    Checked = fun(Namespace, Text) ->
                  {ok, Named} = ern_parser:parse_string(Text),
                  case ern_typecheck:check(Namespace, Named, [Interface]) of
                      {error, [#diagnostic{code = Code, message = Message, span = Span}]} ->
                          {Code, Message, Span};
                      {ok, _, _, _} ->
                          ok
                  end
              end,
    Why = ": a name under Ernest is the toolchain's own, and no program's",
    ?assertEqual({'toolchain-namespace', "unknown module Ernest.Shell.Style" ++ Why,
                  {1, 5, {1, 23}}},
                 Checked(['Main'], "use Ernest.Shell.Style\n\nfn f() : Int = Style.quiet()\n")),
    ?assertEqual({'toolchain-namespace', "unknown module Ernest.Nope" ++ Why, {1, 5, {1, 16}}},
                 Checked(['Main'], "use Ernest.Nope\n\nfn f() : Int = 1\n")),
    ?assertEqual(ok, Checked(['Ernest', 'Other'],
                             "use Ernest.Shell.Style\n\nfn f() : Int = Style.quiet()\n")).

%% report §8.7, §11.1, §11.2: an interface given after another of its
%% module, a reload's version, takes the place of what the first held of
%% each of its values, a function's reach among it, which the interface
%% carries only where it names a binding or a foreign declaration, so that
%% a function whose new reach names none names none it named before. A
%% regression test: the old reach was kept, as the module's ground terms
%% once were; it does not cover a build, which reads one interface of each
%% module
interface_replaces_a_reach_test() ->
    Function = #scheme{type = {tfn, [], none, {tcon, ['Unit'], []}}},
    Interface = fun(BackEnd) ->
                    #interface{namespace = ['A'], values = #{['A', f] => Function},
                               back_end = BackEnd}
                end,
    Reach = {[{['A', limit], <<"hash">>}], []},
    First = ern_typecheck:with_interfaces([Interface(#{['A', f] => #back_end{reach = Reach}})],
                                          ern_typecheck:prelude_env()),
    ?assertEqual(Reach, ern_typecheck:reach(['A', f], First)),
    ?assertEqual({[], []},
                 ern_typecheck:reach(['A', f],
                                     ern_typecheck:with_interfaces([Interface(#{})], First))).

%% report §11.5, §4.2: a plain constructor nothing declares has the help
%% that writes it qualified where exactly one type in scope has a
%% constructor of its name, the standard library's or a module's the
%% module names; none where none has, where two have, or where the one is
%% an abstract type's, which only its module writes (§4.4). A regression
%% test: `unknown constructor NotFound` had no help; it does not cover the
%% prompt's previous versions, whose namespaces no source writes
plain_constructor_help_test() ->
    Interface = fun(Namespace, Text) ->
                    {ok, _, Checked, _} = ern_typecheck:check_string([Namespace], Text),
                    Checked
                end,
    A = Interface('A', "export type T = Same | OnlyA\nexport abstract type K = Hidden(Int)\n"),
    B = Interface('B', "export type U = Same\n"),
    Refused = fun(Text) ->
                  {ok, Module} = ern_parser:parse_string(Text),
                  {error, [#diagnostic{message = Message, help = Help} | _]} =
                      ern_typecheck:check(['M'], Module, [A, B]),
                  {Message, Help}
              end,
    ?assertEqual({"unknown constructor NotFound", "write `Io.NotFound`"},
                 Refused("fn f() : Io.Error = NotFound\n")),
    ?assertEqual({"unknown constructor OnlyA", "write `A.OnlyA`"},
                 Refused("fn f() : A.T = OnlyA\n")),
    ?assertEqual({"unknown constructor Same", undefined}, Refused("fn f() : A.T = Same\n")),
    ?assertEqual({"unknown constructor Hidden", undefined},
                 Refused("fn f() : A.K = Hidden(1)\n")),
    ?assertEqual({"unknown constructor Nope", undefined}, Refused("fn f() : Int = Nope\n")),
    ?assertEqual({"unknown constructor NotFound", "write `Io.NotFound`"},
                 Refused("fn f(e : Io.Error) : Int = match e { NotFound -> 1 | _ -> 0 }\n")).

%% report §11.5, §4.2: a dependent that names a constructor of a type
%% another module keeps private, which that module's interface carries, is
%% refused as the private type's, in an expression and a pattern alike,
%% with no namespace to load, and so is one of a private type the interface
%% does not carry; a constructor nothing declares stays unknown. A regression
%% test, written after the code: the constructor was refused as unknown
%% (the tour's spike, the log's *Two Messages, and the Runtime's Frames
%% Weighed Again*); it does not cover the prompt, which the shell's tests do
private_constructor_named_by_a_dependent_test() ->
    {ok, _, Interface, _} =
        ern_typecheck:check_string(['Plain'],
                                   "type Msg = Add(Int)\n"
                                   "type Kept = Kept(Int)\n"
                                   "export fn count(total : Int) : Unit receiving Msg =\n"
                                   "    receive { Add(amount) -> count(total + amount) }\n"
                                   "export fn kept() : Int = match Kept(1) { Kept(n) -> n }\n"),
    Refused = fun(Text) ->
                  {ok, Module} = ern_parser:parse_string(Text),
                  ern_typecheck:check(['M'], Module, [Interface])
              end,
    Private = "Plain.Add is a constructor of Plain.Msg, a type Plain keeps private",
    ?assertMatch({error, [#diagnostic{span = {1, 26, _}, message = Private,
                                      help = "`export type Msg` in Plain exports it",
                                      unknown_namespace = undefined}]},
                 Refused("fn f() : Int = { let _ = Plain.Add(1); 1 }\n")),
    ?assertMatch({error, [#diagnostic{message = Private}]},
                 Refused("fn f(x) : Int = match x { Plain.Add(n) -> n | _ -> 0 }\n")),
    ?assertMatch({error, [#diagnostic{message = "unknown constructor Plain.Absent",
                                      unknown_namespace = ['Plain']}]},
                 Refused("fn f() : Int = { let _ = Plain.Absent; 1 }\n")),
    %% report §11.5: a constructor of a private type the interface does not
    %% carry is refused as private too
    ?assertMatch({error, [#diagnostic{message = "Plain.Kept is a constructor of Plain.Kept, a"
                                                " type Plain keeps private",
                                      help = "`export type Kept` in Plain exports it"}]},
                 Refused("fn f() : Int = { let _ = Plain.Kept(1); 1 }\n")).

%% report §3.5, §5.6, §11.5: outside the module that keeps a type private,
%% whose value its exported function's mailbox brings, the type's fields
%% have no selectors and no path reaches it. A selection, resolved at once
%% or later, in a hole and along a chain, and a path are each refused at the
%% selector or the path, the type printed with its arguments, with the help
%% that exports it, whether or not the type has the field and whatever its
%% constructors; the shell's completion is given none of its fields. Inside
%% its module the selection and the path stand. A regression test: each
%% ended the compiler with an internal error, `{undeclared_type,
%% "Plain.Msg"}`
private_type_fields_outside_its_module_test() ->
    {ok, _, Interface, _} =
        ern_typecheck:check_string(['Plain'],
                                   "type Msg = Tick(count : Int, label : String)\n"
                                   "type Pair(a) = Pair(first : a)\n"
                                   "type Two = One(n : Int) | Other(n : Int)\n"
                                   "type Holder = Holder(msg : Msg)\n"
                                   "export fn arm() : Unit receiving Msg =\n"
                                   "    send(self(), Tick(count = 1, label = \"x\"))\n"
                                   "export fn pairs() : Unit receiving Pair(Int) =\n"
                                   "    receive { _ -> Unit }\n"
                                   "export fn twos() : Unit receiving Two = receive { _ -> Unit }\n"
                                   "export fn bumped() : Int = {\n"
                                   "    let h = Holder(msg = Tick(count = 1, label = \"x\"));\n"
                                   "    Holder(..h, msg.count = 2).msg.count\n"
                                   "}\n"),
    Source = fun(Arm, Body) ->
                 "type Box(a) = Box(inner : a)\n"
                 "fn apply(f, x) = f(x)\n"
                 "fn f() = {\n"
                 "    Plain." ++ Arm ++ "();\n"
                 "    receive { m -> { let box = Box(inner = m); " ++ Body ++ " } }\n"
                 "}\n"
             end,
    %% the column of the selector, or of the path, the body beginning at 48
    Refused = fun(Arm, Body) ->
                  {ok, Module} = ern_parser:parse_string(Source(Arm, Body)),
                  {error, [#diagnostic{span = {5, Column, _}, message = Message,
                                       help = Help}]} =
                      ern_typecheck:check(['M'], Module, [Interface]),
                  {Column, {Message, Help}}
              end,
    Private = fun(Type, Name) ->
                  {Type ++ " is a type Plain keeps private, and its fields are its module's alone",
                   "`export type " ++ Name ++ "` in Plain exports it"}
              end,
    [?assertEqual({Body, {At, Private("Plain.Msg", "Msg")}}, {Body, Refused("arm", Body)})
     || {Body, At} <- [{"m.count", 50}, {"m.nope", 50}, {"\"\\{m.count}\"", 53},
                       {"apply(fn(v) = v.count, m)", 64}, {"box.inner.count", 58},
                       {"Box(..box, inner.count = 7)", 59}, {"Box(..box, inner.nope = 7)", 59}]],
    ?assertEqual({50, Private("Plain.Pair(Int)", "Pair")}, Refused("pairs", "m.first")),
    ?assertEqual({50, Private("Plain.Two", "Two")}, Refused("twos", "m.n")),
    ?assertEqual({59, Private("Plain.Two", "Two")}, Refused("twos", "Box(..box, inner.n = 1)")),
    {ok, Arming} = ern_parser:parse_string("fn f() = Plain.arm()\n"),
    {ok, _, _, Env} = ern_typecheck:check(['M'], Arming, [Interface]),
    ?assertEqual([], ern_typecheck:fields({tcon, ['Plain', 'Msg'], []}, Env)).

%% report §5.6, §3.5, §4.4: outside its module a path reaches no abstract
%% type, and is refused at the path as a selection of the type's field is,
%% before the type's constructors are counted and whether or not it has the
%% field; inside its module the path stands. A regression test: the path
%% was refused as the abstract type's constructor, and for a type of two
%% constructors by their count
abstract_type_path_outside_its_module_test() ->
    {ok, _, Geo, _} =
        ern_typecheck:check_string(['Geo'],
                                   "export abstract type Seed = Seed(value : Int)\n"
                                   "export abstract type Two = One(n : Int) | Other(n : Int)\n"
                                   "export type Holder = Holder(seed : Seed, two : Two)\n"
                                   "export fn bumped(h : Holder) : Holder =\n"
                                   "    Holder(..h, seed.value = 2)\n"),
    Refused = fun(Path) ->
                  {ok, Module} = ern_parser:parse_string(
                                   "fn f(h : Geo.Holder) : Geo.Holder = Geo.Holder(..h, " ++ Path
                                   ++ " = 2)\n"),
                  {error, [#diagnostic{span = {1, Column, _}, message = Message,
                                       help = undefined}]} =
                      ern_typecheck:check(['M'], Module, [Geo]),
                  {Column, Message}
              end,
    Abstract = fun(Type) -> Type ++ " is abstract, and its fields are its module's alone" end,
    ?assertEqual({53, Abstract("Geo.Seed")}, Refused("seed.value")),
    ?assertEqual({53, Abstract("Geo.Seed")}, Refused("seed.nope")),
    ?assertEqual({53, Abstract("Geo.Two")}, Refused("two.n")),
    ?assertEqual(Abstract("Random.Seed"),
                 refusal("type Holder = Holder(seed : Random.Seed)\n"
                         "fn f(h : Holder) : Holder = Holder(..h, seed.value = 1)\n")).

%% report §4.7, §3.10: a foreign function's type variable written `a=` in
%% its parameters carries the equality constraint, as one a body compares
%% does; it is written once, and nowhere but a foreign function's
%% parameters
foreign_fn_equality_mark_test() ->
    Member = "foreign fn member(element : a=, list : List(a)) : Bool = \"lists:member/2\"\n",
    ?assertEqual(ok, ok(Member ++ "fn f() = member(1, [2])\n")),
    ?assertEqual("(Int) -> Int, a function type, does not support equality, which member"
                 " requires of its first argument",
                 refusal(Member ++ "fn f() = member(fn(x : Int) : Int = x, [])\n")),
    %% the mark is the variable's: it holds at the occurrence it is not on
    ?assertEqual("(a=, List(a=)) -> Bool",
                 type_of("export " ++ Member, member)),
    ?assertEqual(type_of("export " ++ Member, member),
                 type_of("export foreign fn member(element : a, list : List(a=)) : Bool ="
                         " \"lists:member/2\"\n", member)),
    ?assertEqual({"a is marked twice", "write `a=` once; it marks every occurrence of a"},
                 refusal_and_help("foreign fn m(list : List(a=), element : a=) : Bool ="
                                  " \"lists:member/2\"\n")),
    ?assertEqual({"a foreign function's result type takes no equality mark",
                  "mark a in the parameters, `a=`"},
                 refusal_and_help("foreign fn m(list : List(a)) : List(a=) = \"m:m/1\"\n")),
    %% report §4.7: an `=` in a foreign function's result is refused with
    %% the help that marks the parameters, a bare `a=` and one in
    %% parentheses too, and any other mark with the help that drops it
    Result = {"a foreign function's result type takes no equality mark",
              "mark a in the parameters, `a=`"},
    ?assertEqual(Result, refusal_and_help("foreign fn m(list : List(a=)) : a= = \"m:m/1\"\n")),
    ?assertEqual(Result, refusal_and_help("foreign fn m(list : List(a=)) : (a=) = \"m:m/1\"\n")),
    Elsewhere = {"the equality mark is written in a foreign function's parameters alone",
                 "write `a`; the compiler infers the mark"},
    [?assertEqual({Source, Elsewhere}, {Source, refusal_and_help(Source)})
     || Source <- ["fn f(x : List(a=)) : Int = 1\n", "type Box(a) = Box(List(a=))\n",
                   "fn f() = { let x : List(a=) = []; 1 }\n", "fn f(x : (a=)) : Int = 1\n",
                   "fn f(x : a) : a= = x\n", "let x : a= = 1\n",
                   "fn f() = { let x : a= = 1; x }\n",
                   "fn f() = { let g = fn(x : a) : a= = x; 1 }\n"]].

%% report §3.10, Appendix E.21: a process has equality and no ordering, and
%% a comparison of addresses is refused with the process behind each named
process_identity_test() ->
    ok("fn same(a : Address(Int), b : Address(Int)) : Bool =\n"
       "    Process.fromAddress(a) == Process.fromAddress(b)"),
    ?assertEqual("`==` is not defined on Address(Int), the type of an address; compare the"
                 " processes behind addresses, `Process.fromAddress(a)`",
                 refusal("fn same(a : Address(Int), b : Address(Int)) = a == b")),
    ?assertEqual("`<` needs Process.compare, and Process has no compare",
                 refusal("fn before(a : Process, b : Process) = a < b")).

%% report §3.10, §11.5: a type that is itself a function, an address or a
%% reply is named as one, and one that holds one is said to; the wording a
%% regression test, where the message listed all three for each
equality_test() ->
    ?assertEqual("`==` is not defined on (Int) -> Int, a function type",
                 refusal("fn f(g : (Int) -> Int) = g == g")),
    ?assertEqual("`==` is not defined on List((Int) -> Int), which contains a function",
                 refusal("fn f(g : List((Int) -> Int)) = g == g")),
    ?assertEqual("Address(Int), the type of an address, does not support equality, which equal"
                 " requires of its first argument; compare the processes behind addresses,"
                 " `Process.fromAddress(a)`",
                 refusal("fn same(a : Address(Int), b) = equal(a, b)\nfn equal(a, b) = a == b")),
    ?assertEqual("Address(Int), the type of an address, does not support equality, which"
                 " Map.put requires of a Map's key, in its second argument; compare the"
                 " processes behind addresses, `Process.fromAddress(a)`",
                 refusal("fn f(a : Address(Int)) = Map.put(Map.empty, a, 1)")),
    ?assertEqual(ok, ok("fn f(a : String) = Map.put(Map.empty, a, 1)")).

%% report §3.10: `==` on a reply, or on a value that holds one, is a type
%% error, as on a function or an address, through the equality constraint as
%% at the operator. A regression test written after the code, when §6.6's
%% obligation, which had refused it first, went
reply_equality_test() ->
    ?assertEqual("`==` is not defined on Reply(Int), the type of a reply",
                 refusal("fn f(r : Reply(Int)) : Bool = r == r")),
    ?assertEqual("`==` is not defined on List(Reply(Int)), which contains a reply",
                 refusal("fn f(rs : List(Reply(Int))) : Bool = rs == rs")),
    ?assertEqual("Reply(Int), the type of a reply, does not support equality, which equal"
                 " requires of its first argument",
                 refusal("fn equal(a, b) = a == b\n"
                         "fn f(r : Reply(Int)) : Bool = equal(r, r)")).

%% report §6.6, §4.7, §11.2: a reply is a value and stands wherever a value
%% stands: dropped by `_` or an omitted field, bound twice by `as`, the
%% operand of a selection and the base of an update, on a path `&&` or a
%% `<-` may skip, captured by a local fn or by a lambda passed on, held at
%% top level, in a map, given to a function that copies or drops it and to
%% `Foreign.term`, and answered twice or never. A regression test written
%% after the code, when the reply's obligation, which refused each, went
reply_is_a_value_test() ->
    Source = "type Ask = Ask(reply : Reply(Int), n : Int)\n"
             "type Req = Get(reply : Reply(Int)) | Stop\n",
    Programs =
        ["fn f(r : Reply(Int)) : Unit = { let _ = r; Unit }",
         "fn f(q : Req) : Int = match q { Get() -> 1 | Stop -> 0 }",
         "fn f(q : Req) : Int = match q { Get(reply = _) as whole -> 1 | Stop -> 0 }",
         "fn f(a : Ask) : Int = a.n",
         "fn f(a : Ask) : Ask = Ask(..a, n = 2)",
         "fn f(r : Reply(Int), c : Bool) : Bool = c && { answer(r, 1); true }",
         "fn f(r : Reply(Int), t : String) : Option(Unit) =\n"
         "    { let n <- String.toInt(t); answer(r, n); Some(Unit) }",
         "fn f(r : Reply(Int)) : Unit = { fn go() : Unit = answer(r, 1); go() }",
         "fn f(r : Reply(Int)) : Unit = List.forEach([1, 2], fn(x) = answer(r, x))",
         "let none : List(Reply(Int)) = []",
         "fn f(r : Reply(Int)) : Map(Int, Reply(Int)) = Map.put(Map.empty, 1, r)",
         "fn f(rs : List(Reply(Int))) : Int = List.size(rs)",
         "fn f(r : Reply(Int)) : Foreign.Term = Foreign.term(r)",
         "fn f(r : Reply(Int)) : Unit = { answer(r, 1); answer(r, 2) }",
         "fn f(r : Reply(Int)) : Unit = Unit"],
    [?assertEqual({Program, ok}, {Program, ok(Source ++ Program)}) || Program <- Programs],
    ?assertEqual("(a) -> #(a, a)", type_of("export fn dup(x) = #(x, x)", dup)).

%% report §3.10: a declared type holds what its fields hold, its arguments
%% in place of its parameters, an abstract type too; a recursive type, one
%% nested in itself at other arguments among them, is read to its end; a
%% parameter no field holds brings nothing. A regression test: the fields
%% were not read, and `Box(f) == Box(f)` compared two functions. It does
%% not cover an abstract type of another module, which reads the same
%% constructors from its interface.
declared_type_equality_test() ->
    ?assertEqual("`==` is not defined on Box, which contains a function",
                 refusal("type Box = Box((Int) -> Int)\nfn f(b : Box) = b == b")),
    ?assertEqual("`==` is not defined on Wrap(Int), which contains a function",
                 refusal("type Wrap(a) = Wrap((a) -> Int)\nfn f(w : Wrap(Int)) = w == w")),
    ?assertEqual("`==` is not defined on Holder((Int) -> Int), which contains a function",
                 refusal("type Holder(a) = Holder(Option(a))\n"
                         "fn f(h : Holder((Int) -> Int)) = h == h")),
    ?assertEqual("`==` is not defined on Tree, which contains a function",
                 refusal("type Tree = Leaf | Node(left : Tree, f : (Int) -> Int)\n"
                         "fn f(t : Tree) = t == t")),
    ?assertEqual("`==` is not defined on Nest((Int) -> Int), which contains a function",
                 refusal("type Nest(a) = Flat(a) | Deeper(List(Nest(a)))\n"
                         "fn f(n : Nest((Int) -> Int)) = n == n")),
    ?assertEqual("`==` is not defined on Hidden, which contains a function",
                 refusal("export abstract type Hidden = Hidden((Int) -> Int)\n"
                         "fn f(h : Hidden) = h == h")),
    ?assertEqual(ok, ok("type Tree(a) = Leaf | Node(left : Tree(a), value : a)\n"
                        "type Nest(a) = Flat(a) | Deeper(List(Nest(a)))\n"
                        "fn f(t : Tree(Int), n : Nest(String)) = t == t && n == n")),
    ?assertEqual(ok, ok("type Tag(a) = Tag(Int)\nfn f(t : Tag((Int) -> Int)) = t == t")).

%% report §3.10: `==` gives the equality constraint to the variables the
%% compared type holds and to no other, and so does a constrained variable
%% instantiated with such a type: a parameter no field holds, through a
%% type recursive through itself or through another of its group, takes
%% none, `m` of `Peer.Service(m)` among them, and an abstract type of
%% another module is read by its fields and the private types they name;
%% a parameter a field holds, directly or through another type, takes it.
%% A regression test: each parameter took the constraint, and a function
%% type was refused where `==` at the type builds
equality_constrains_held_variables_test() ->
    Same = fun(Type) ->
               "fn same(a : " ++ Type ++ "(x), b : " ++ Type ++ "(x)) : Bool = a == b\n"
               "fn use(v : " ++ Type ++ "(() -> Int)) : Bool = same(v, v)\n"
           end,
    ?assertEqual("(M.Phantom(x), M.Phantom(x)) -> Bool",
                 type_of("export type Phantom(a) = Phantom(Int)\n"
                         "export fn same(a : Phantom(x), b : Phantom(x)) = a == b\n", same)),
    ?assertEqual(ok, ok("type Phantom(a) = Phantom(Int)\n" ++ Same("Phantom"))),
    ?assertEqual(ok, ok("type Chain(a) = End | Link(Chain(a))\n" ++ Same("Chain"))),
    ?assertEqual(ok, ok("type Tree(a) = Leaf | Node(Forest(a))\n"
                        "type Forest(a) = Trees(List(Tree(a)))\n" ++ Same("Tree"))),
    Unequal = "() -> Int, a function type, does not support equality, which same requires of"
              " its first argument",
    ?assertEqual(Unequal, refusal("type Box(a) = Box(a)\n" ++ Same("Box"))),
    ?assertEqual(Unequal, refusal("type Nest(a) = Flat(a) | Deeper(List(Nest(a)))\n"
                                  ++ Same("Nest"))),
    ?assertEqual(Unequal, refusal("type Tree(a) = Leaf(a) | Node(Forest(a))\n"
                                  "type Forest(a) = Trees(List(Tree(a)))\n" ++ Same("Forest"))),
    Counter = "type CounterMsg = Get(Reply(Int))\n"
              "fn has(list : List(Peer.Service(m)), service : Peer.Service(m)) : Bool =\n"
              "    List.contains(list, service)\n",
    ?assertEqual(ok, ok(Counter ++ "fn use(counter : Peer.Service(CounterMsg)) : Bool =\n"
                                   "    has([counter], counter)\n")),
    ?assertEqual(ok, ok(Counter ++ "fn use(counter : Peer.Service(CounterMsg)) : Bool =\n"
                                   "    List.contains([counter], counter)\n")),
    Tagged = "type Inner(a) = Inner(Int)\n"
             "export abstract type Tag(a) = Tag(Int) derives equality\n"
             "export abstract type Wrapped(a) = Wrapped(Inner(a)) derives equality\n"
             "export abstract type Held(a) = Held(a) derives equality\n",
    ?assertEqual(ok, imported(Tagged, Same("A.Tag"))),
    ?assertEqual(ok, imported(Tagged, Same("A.Wrapped"))),
    ?assertEqual(Unequal, imported(Tagged, Same("A.Held"))).

%% report §4.9, §9.4, Appendix E.1, §11.5: Io.show needs a.show, which a
%% call supplies: at a type variable of the signature the requirement's, and
%% at a type built from variables the requirement names, the descriptor
%% composed of theirs, for Io.show and for any function that needs show; a
%% variable the requirement does not name is a call that needs it. A
%% regression test: `List(a)` under `needs a.show` was refused
show_under_a_requirement_test() ->
    ?assertEqual(ok, ok("fn wrap(x : a) : String needs a.show = Io.show(x)")),
    ?assertEqual(ok, ok("fn wrap(x : a) : String needs a.show = Io.show(x)\n"
                        "fn f() : String = wrap(1)")),
    ?assertEqual({"Io.show needs a.show, which wrap does not declare",
                  "add `needs a.show` to wrap's signature"},
                 refusal_and_help("fn wrap(x : a) : String = Io.show(x)")),
    ?assertEqual(ok, ok("fn wrap(xs : List(a)) : String needs a.show = Io.show(xs)")),
    ?assertEqual(ok, ok("fn wrap(x : a) : String needs a.show = Io.show(Some(#(x, 1)))")),
    ?assertEqual(ok, ok("fn wrap(x : a) : String needs a.show = Io.show(x)\n"
                        "fn f(xs : List(b)) : String needs b.show = wrap(xs)")),
    ?assertEqual("Io.show needs b.show, which wrap does not declare",
                 refusal("fn wrap(pair : #(a, b)) : String needs a.show = Io.show(pair)")).

%% report Appendix E.1, §4.9, §9, §3.9, §11.5: `Io.debug` is a function of
%% io.ern under `needs a.show`, no primitive, its `show` supplied as any
%% requirement's: at a type known whole, at a type variable the requirement
%% in force names, and at a type built from such variables. A type variable
%% of the signature that no requirement names is a call that needs its
%% `show`; any other type not known whole is refused as a call too, with
%% the help to annotate it and pass the value bound, as every `show` a
%% requirement is supplied with is, `log`'s as `Io.debug`'s. A regression
%% test of the help: the line had none, where `Io.show`'s asked for the
%% annotation
debug_through_a_requirement_test() ->
    ?assertEqual(ok, ok("fn f() : Int = Io.debug(1) + 1")),
    ?assertEqual(ok, ok("fn f(x : a) : a needs a.show = Io.debug(x)")),
    ?assertEqual(ok, ok("fn f(xs : List(a)) : List(a) needs a.show = Io.debug(xs)")),
    ?assertEqual(ok, ok("fn f(xs : List(Int)) : List(Int) = List.map(xs, Io.debug)")),
    ?assertEqual({"Io.debug needs a.show, which f does not declare",
                  "add `needs a.show` to f's signature"},
                 refusal_and_help("fn f(x : a) : a = Io.debug(x)")),
    ?assertEqual("Io.debug needs b.show, which f does not declare",
                 refusal("fn f(pair : #(a, b)) : #(a, b) needs a.show = Io.debug(pair)")),
    Help = fun(Type) ->
                   "bind the value with an annotation, `let value : " ++ Type ++ " = ...`, and"
                   " pass that; at a type variable of the signature, a requirement `needs"
                   " a.show` lets it write the value"
           end,
    ?assertEqual({"Io.debug needs Option(a).show, and Io.show writes a type known whole, or a"
                  " requirement's type variable", Help("Option(...)")},
                 refusal_and_help("fn f() : Unit = { let _ = Io.debug(None); Unit }")),
    ?assertEqual({"log needs List(a).show, and Io.show writes a type known whole, or a"
                  " requirement's type variable", Help("List(...)")},
                 refusal_and_help("fn log(x : a) : Unit needs a.show = Io.println(Io.show(x))
"
                                  "fn f() : Unit = log([])")).

%% report Appendix E.1: `Io.show` writes a value by the type at which the
%% name is used, as a callee or an argument, known whole once the
%% definition is inferred; a type variable in it is a type error, and an
%% effect variable is none, a function being written `<function>`. A
%% regression test: before the rule, a type variable wrote the runtime's
%% representation; and the help binds the value with an annotation, a
%% regression test, where the help asked to annotate a value bound nowhere
show_needs_a_known_type_test() ->
    Help = "bind the value with an annotation, `let value : List(...) = ...`, and show that;"
           " at a type variable of the signature, a requirement `needs a.show` lets it write"
           " the value",
    ?assertEqual({"the type List(a) is not known whole here, and Io.show writes a value by its"
                  " type", Help},
                 refusal_and_help("fn f() : String = Io.show([])")),
    ?assertEqual(ok, ok("fn f() : String = { let xs : List(Int) = []; Io.show(xs) }")),
    ?assertEqual(ok, ok("fn f() : String = Io.show(fn(n : Int) = n)")),
    ?assertEqual(ok, ok("fn f(xs : List(Int)) : List(String) = List.map(xs, Io.show)")).

%% report §8.4: a foreign function's implementation is named
%% module:function/arity, the function as the host names it, an operator
%% among them; a name of another form is refused. A regression test,
%% written after the code: an operator was no name. An operator stands
%% bare only where `erlang` exports it, and quoted as any atom does,
%% written with the code
operator_implementation_test() ->
    ?assertEqual(ok, ok("foreign fn plus(a : Int, b : Int) : Int = \"erlang:+/2\"")),
    ?assertEqual(ok, ok("foreign fn same(a : Int, b : Int) : Bool = \"erlang:=:=/2\"")),
    ?assertEqual(ok, ok("foreign fn over(a : Int, b : Int) : Int = \"erlang://2\"")),
    ?assertEqual(ok, ok("foreign fn plus(a : Int, b : Int) : Int = \"erlang:'+'/2\"")),
    Named = "the implementation of plus is not written `module:function/arity`",
    ?assertEqual(Named, refusal("foreign fn plus(a : Int, b : Int) : Int = \"erlang:+x/2\"")),
    ?assertEqual(Named, refusal("foreign fn plus(a : Int, b : Int) : Int = \"erlang:+++/2\"")),
    ?assertEqual(Named, refusal("foreign fn plus(a : Int, b : Int) : Int = \"erlang:<-/2\"")),
    ?assertEqual("the implementation names arity 3, and plus has 2 parameters",
                 refusal("foreign fn plus(a : Int, b : Int) : Int = \"erlang:+/3\"")).

%% report §8.4: of every one to three of the characters `-+*/=<>!:`, the
%% checker takes exactly the operators `erlang` exports, the names of its exports that Erlang quotes
%% and that are no reserved word. Written with the code
erlang_operators_test() ->
    Characters = "-+*/=<>!:",
    Candidates = [[A] || A <- Characters] ++ [[A, B] || A <- Characters, B <- Characters]
        ++ [[A, B, C] || A <- Characters, B <- Characters, C <- Characters],
    Taken = [Candidate || Candidate <- Candidates,
                          {ok, _} <- [ern_typecheck:foreign_implementation(
                                          list_to_binary("erlang:" ++ Candidate ++ "/2"))]],
    Exported = [atom_to_list(Name) || {Name, _} <- erlang:module_info(exports),
                                      lists:flatten(io_lib:write_atom(Name))
                                          =/= atom_to_list(Name),
                                      not erl_scan:reserved_word(Name)],
    ?assertEqual(lists:usort(Exported), lists:sort(Taken)).

%% report §8.4: an implementation's module and function are each written
%% as Erlang writes an atom, bare or between single quotes with Erlang's
%% escapes, which read as erl_scan reads them, white space inside quotes
%% being part of the name; a reserved word stands bare or quoted; an
%% unterminated quote and a bad escape are refused. Report §11.1: the
%% host's limit is held on the name, its quotes and escapes read, and a
%% longer one is refused. Written with the code
quoted_implementation_test() ->
    Named = "the implementation of valid is not written `module:function/arity`",
    Declared = fun(Implementation) ->
                   "foreign fn valid(text : String) : Bool = `" ++ Implementation ++ "`"
               end,
    ?assertEqual(ok, ok(Declared("'Elixir.String':'valid?'/1"))),
    ?assertEqual(ern_typecheck:foreign_implementation(<<"lists:reverse/1">>),
                 ern_typecheck:foreign_implementation(<<"'lists':'reverse'/1">>)),
    ?assertEqual({ok, {erlang, 'band', 2}},
                 ern_typecheck:foreign_implementation(<<"erlang:band/2">>)),
    ?assertEqual({ok, {erlang, 'band', 2}},
                 ern_typecheck:foreign_implementation(<<"erlang:'band'/2">>)),
    ?assertEqual({ok, {'a b', 'c\nd', 1}},
                 ern_typecheck:foreign_implementation(<<"'a b':'c\nd'/1">>)),
    [begin
         {ok, [{atom, _, Atom}], _} = erl_scan:string(Quoted),
         ?assertEqual({ok, {m, Atom, 1}}, ern_typecheck:foreign_implementation(
                                              unicode:characters_to_binary(
                                                  "m:" ++ Quoted ++ "/1")))
     end
     || Quoted <- ["'a\\nb'", "'\\101\\7\\18'", "'\\x41\\x{1F600}'", "'\\^a\\^?'",
                   "'\\q\\s\\d\\e'", "'\\\\'", "'it\\'s'", "'\\x{000041}'"]],
    [?assertEqual(Named, refusal(Declared(Implementation)))
     || Implementation <- ["'Elixir.String':'valid?/1", "'Elixir.String:valid/1",
                           "m:'\\x{110000}'/1", "m:'\\x{}'/1", "m:'\\xg1'/1", "m:'\\^1'/1",
                           "m:'a''b'/1", "'m'n:f/1"]],
    Escaped = fun(Count) -> "m:'" ++ lists:append(lists:duplicate(Count, "\\x41")) ++ "'/1" end,
    ?assertEqual(ok, ok(Declared(Escaped(255)))),
    ?assertEqual("the implementation's function name is 256 characters long, and the host's"
                 " names are at most 255",
                 refusal(Declared(Escaped(256)))),
    ?assertEqual("the implementation's module name is 256 characters long, and the host's names"
                 " are at most 255",
                 refusal(Declared("'" ++ lists:duplicate(256, $a) ++ "':f/1"))).

%% report §8.4: a module's name is not empty, so an implementation whose
%% module is `''` is written otherwise and refused, where the Erlang the
%% emitter wrote for it failed to compile; a function's `''` is a name
%% §8.4 takes. Written with the fix
empty_module_implementation_test() ->
    ?assertEqual("the implementation of f is not written `module:function/arity`",
                 refusal("foreign fn f(a : Int) : Int = \"'':f/1\"")),
    ?assertEqual(error, ern_typecheck:foreign_implementation(<<"'':''/1">>)),
    ?assertEqual({ok, {lists, '', 1}}, ern_typecheck:foreign_implementation(<<"lists:''/1">>)).

%% report §8.4: once Erlang's escapes are read, each character of a
%% module's name lies from U+0020 to U+007E or from U+00A0 to U+00FF, so an
%% implementation whose module holds a control character, C0's, DEL or
%% C1's, or a character above U+00FF, is refused at the string with the
%% help that says what the host takes; the ends of the two ranges are
%% taken. At least one of them is not U+0020, U+00A0 or U+00AD, so a name
%% of those alone is refused with the help that asks for a visible
%% character. A function's name holds any character. A regression test:
%% the Erlang the emitter wrote for such a module failed to compile, and
%% the build ended in an internal error
module_name_implementation_test() ->
    Declared = fun(Implementation) -> "foreign fn f() : Int = `" ++ Implementation ++ "`" end,
    Message = "the implementation of f is not written `module:function/arity`",
    Untaken = {Message,
               "the host takes a module's name of Latin-1 characters, and no control character"},
    Blank = {Message, "the host takes a module's name with a visible character"},
    [?assertEqual({Implementation, Refused},
                  {Implementation, refusal_and_help(Declared(Implementation))})
     || {Implementation, Refused}
            <- [{"'a\\nb':f/0", Untaken}, {"'a\\tb':f/0", Untaken},
                {"'\\x{1F}':f/0", Untaken}, {"'a\\x{7F}':f/0", Untaken},
                {"'a\\x{80}':f/0", Untaken}, {"'a\\x{9F}':f/0", Untaken},
                {"'a\\x{100}':f/0", Untaken}, {"'中':f/0", Untaken},
                {"'ern@\\x{100}':f/0", Untaken}, {"' \\x{85}':f/0", Untaken},
                {"' ':f/0", Blank}, {"'\\xAD':f/0", Blank}, {"'\\x{A0}\\x{AD}':f/0", Blank},
                {"'  \\x{A0}':f/0", Blank}]],
    [?assertEqual({Implementation, ok}, {Implementation, ok(Declared(Implementation))})
     || Implementation <- ["' ~':f/0", "'\\x{A0}ÿ':f/0", "' a':f/0", "'a b':f/0", "'mödul':f/0",
                           "m:'a\\nb'/0", "m:'a\\x{85}b'/0", "m:'中'/0", "m:' '/0"]],
    ?assertEqual({ok, {m, '中', 0}}, ern_typecheck:foreign_implementation(
                                        unicode:characters_to_binary("m:'中'/0"))).

%% report §11.1: a `foreign fn` whose implementation names a unit, a module
%% `ern@` and a path, is refused at the string, since a unit's functions are
%% named by their position and an Ernest function is called by its name; a
%% module whose name merely holds `ern` is the host's. Written with the
%% code. Report §8.4: a unit quoted is refused as a unit, written with the
%% code that reads quotes
unit_implementation_test() ->
    ?assertEqual("the implementation names ern@util, a unit of Ernest's, whose functions are"
                 " named by their position",
                 refusal("foreign fn twice(n : Int) : Int = \"ern@util:twice/1\"")),
    ?assertEqual("the implementation names ern@net@http, a unit of Ernest's, whose functions"
                 " are named by their position",
                 refusal("foreign fn get(n : Int) : Int = \"ern@net@http:get/1\"")),
    ?assertEqual("the implementation names ern@util, a unit of Ernest's, whose functions are"
                 " named by their position",
                 refusal("foreign fn twice(n : Int) : Int = \"'ern@util':twice/1\"")),
    ?assertEqual(ok, ok("foreign fn time() : Int = \"ern_rt:now/0\"")).

%% report §8.4, Appendix E.12: `Foreign.term` gives its value by the type at
%% which the name is used, which is known whole there: on a type variable,
%% and on a type that holds one, it is refused, as a callee and as a value,
%% and no requirement names it; at a known type it is taken, an effect
%% variable in the type being no matter. A regression test, written after
%% the code: the value crossed as the runtime held it, whatever its type
foreign_from_at_a_known_type_test() ->
    %% at a signature's variable the help is the `foreign fn` alone: a
    %% regression test, the help opened with an annotation, which cannot fix it
    ?assertEqual({"the type a is not known whole here, and Foreign.term gives foreign code a"
                  " value by its type",
                  "a value of a type variable is given by a `foreign fn` whose parameter is of"
                  " that variable"},
                 refusal_and_help("fn give(x : a) : Foreign.Term = Foreign.term(x)")),
    ?assertEqual({"the type List(a) is not known whole here, and Foreign.term gives foreign code"
                  " a value by its type", "annotate the value where it is bound"},
                 refusal_and_help("fn give() : Foreign.Term = Foreign.term([])")),
    ?assertEqual("the type List(a) is not known whole here, and Foreign.term gives foreign code"
                 " a value by its type",
                 refusal("fn give(xs : List(a)) : Foreign.Term needs a.show = Foreign.term(xs)")),
    ?assertEqual("the type a is not known whole here, and Foreign.term gives foreign code a"
                 " value by its type",
                 refusal("fn give(xs : List(a)) : List(Foreign.Term) =\n"
                         "    List.map(xs, Foreign.term)")),
    ?assertEqual(ok, ok("fn give(xs : List(Int)) : List(Foreign.Term) =\n"
                        "    List.map(xs, Foreign.term)")),
    ?assertEqual(ok, ok("fn give(f : (Int) -> Int receiving e) : Foreign.Term = Foreign.term(f)")).

%% report §3.8, §3.10: a `Foreign` value has the runtime's exact equality,
%% directly or inside another value, whatever term foreign code made, a
%% function's among them. A regression test: before the rule, the checker
%% refused `==` on `Foreign`
foreign_has_exact_equality_test() ->
    ?assertEqual(ok, ok("fn f(g : (Int) -> Int) = Foreign.term(g) == Foreign.term(g)")),
    ?assertEqual(ok, ok("fn eq(a, b) = a == b\nfn f() = eq([Foreign.term(1)], [Foreign.term(2)])")),
    ?assertEqual(ok, ok("fn f() = Foreign.toInt(Foreign.term(1)) == Some(1)")).

%% report §3.10: a variable with the equality constraint bound to a type
%% passes the constraint to the variables of that type, so an instance
%% that makes one of them a function is refused where it is made. A
%% regression test: `eq([x], [x])` gave `g` no constraint, and
%% `g(fn(y : Int) = y)` compared two functions.
equality_through_a_binding_test() ->
    Source = "fn eq(a, b) = a == b\nexport fn g(x) = eq([x], [x])\n",
    ?assertEqual("(Int) -> Int, a function type, does not support equality, which g requires"
                 " of its first argument",
                 refusal(Source ++ "fn h() = g(fn(y : Int) = y)")),
    ?assertEqual(ok, ok(Source ++ "fn h() = g(1)")),
    ?assertEqual("(a=) -> Bool", type_of(Source, g)).

%% report §3.10, §3.9: the equality constraint travels with the function
%% value and is checked where it is instantiated: `let f = equal` carries
%% it, a branch carries the union of its branches', and so do a record's
%% field, a top-level record and a list that hold the function, a
%% higher-order function given it and a lambda that calls it; a library
%% function that compares elements, `List.contains`, propagates it
equality_travels_with_the_value_test() ->
    Equal = "fn equal(a, b) = a == b\nfn always(a, b) = true\n",
    Address = "Address(Int), the type of an address, does not support equality, which ",
    Process = "; compare the processes behind addresses, `Process.fromAddress(a)`",
    ?assertEqual(Address ++ "f requires of its first argument" ++ Process,
                 refusal(Equal ++ "let f = equal\nfn g(x : Address(Int)) = f(x, x)\n")),
    ?assertEqual("(Bool) -> (a=, a=) -> Bool",
                 type_of(Equal ++ "export fn pick(flag : Bool) = if flag then equal else always\n",
                         pick)),
    ?assertEqual(Address ++ "equal requires: equal : (a=, a=) -> Bool" ++ Process,
                 refusal(Equal ++ "fn g(flag : Bool, x : Address(Int)) ="
                                  " (if flag then equal else always)(x, x)\n")),
    Function = "(Int) -> Int, a function type, does not support equality, which ",
    Eq = "type Eq(a) = Eq(test : (a, a) -> Bool)\n",
    [?assertEqual({Body, Function ++ Requires}, {Body, refusal(Equal ++ Eq ++ Body)})
     || {Body, Requires} <-
            [{"fn g(k : (Int) -> Int) = Eq(test = equal).test(k, k)\n",
              "equal requires: equal : (a=, a=) -> Bool"},
             {"let eqs = Eq(test = equal)\nfn g(k : (Int) -> Int) = eqs.test(k, k)\n",
              "eqs requires: eqs : Eq(a=)"},
             {"let tests = [equal]\n"
              "fn g(k : (Int) -> Int) = match tests { [t] -> t(k, k) | _ -> false }\n",
              "tests requires: tests : List((a=, a=) -> Bool)"},
             {"fn apply2(f, x, y) = f(x, y)\nfn g(k : (Int) -> Int) = apply2(equal, k, k)\n",
              "equal requires: equal : (a=, a=) -> Bool"},
             {"fn g(k : (Int) -> Int) = { let e = fn(x, y) = equal(x, y); e(k, k) }\n",
              "e requires of its first argument"},
             {"fn g(k : (Int) -> Int) = List.contains([k], k)\n",
              "List.contains requires of its first argument"}]].

%% report §3.10, §4.2 (*Unqualified lookup*), §9.6: a type's ordering is the
%% `compare` in its own namespace, and a module-level `fn compare` is an
%% ordinary function that gives the type no ordering; a bare `compare` in
%% the module's body is looked up among the module's declarations before
%% the prelude, so the module's own hides the prelude's `compare(a, b)`,
%% whatever its type. A regression test: the checker conformed before it
%% was written, and the prelude's `compare` came after it (the log's *A
%% Member Has One Face*). It does not cover a prelude type's namespace.
module_level_compare_gives_no_ordering_test() ->
    Source = "export type D = D(Int)\nfn compare(D(a), D(b)) : Ordering =\n"
             "    if a < b then Less else if a > b then Greater else Equal\n",
    ?assertEqual({"`<` needs D.compare, and D has no compare",
                  "give D a compare, `derives compare` on its declaration or `fn D.compare`"},
                 refusal_and_help(Source ++ "fn f(x : D, y : D) = x < y")),
    %% the module's own, since the prelude's would need D.compare
    ?assertEqual("(M.D, M.D) -> Ordering",
                 type_of(Source ++ "export fn f(x : D, y : D) = compare(x, y)", f)),
    %% the module's own hides the prelude's whatever its type
    ?assertEqual("(Int, Int) -> String",
                 type_of("fn compare(a : Int, b : Int) : String = \"same\"\n"
                         "export fn f(x : Int, y : Int) = compare(x, y)", f)).

%% report §3.10: a Map over a key without equality is refused at its first
%% operation, and the error names the key, not a comparison; a Set's element
%% alike; a type that names such a Map, in an annotation or a field, is no
%% error alone; a variable inside a key is constrained as one that is the
%% key. A regression test, written after the fix; it does not cover a
%% user function's own Map parameter instantiated at such a key, which
%% takes the same path.
map_key_equality_test() ->
    ?assertEqual("(Int) -> Int, a function type, does not support equality, and a Map's key"
                 " needs it",
                 refusal("fn f() = { let m : Map((Int) -> Int, Int) = Map.empty; m }")),
    ?assertEqual("Address(Int), the type of an address, does not support equality, which"
                 " Set.put requires of a Set's element, in its second argument; compare the"
                 " processes behind addresses, `Process.fromAddress(a)`",
                 refusal("fn f(a : Address(Int)) = Set.put(Set.empty, a)")),
    ?assertEqual(ok, ok("type Box = Box(m : Map((Int) -> Int, Int))\n"
                        "fn f(m : Map((Int) -> Int, Int)) : Int = 1\n"
                        "fn g(b : Box) : Box = b")),
    ?assertEqual("(Map(#(k=, Int), v)) -> Map(#(k=, Int), v)",
                 type_of("export fn f(m : Map(#(k, Int), v)) : Map(#(k, Int), v) = m", f)),
    ?assertEqual("Address(Int), the type of an address, does not support equality, which f"
                 " requires of a Map's key, in its first argument; compare the processes"
                 " behind addresses, `Process.fromAddress(a)`",
                 refusal("fn f(m : Map(#(k, Int), Int), key : k) = m\n"
                         "fn g(m : Map(#(Address(Int), Int), Int), a : Address(Int)) = f(m, a)")).

%%
%% Effects (report §3.9, §6.1)
%%

%% report §0, §3.9, §6.1: a function that receives names its mailbox in
%% its type, and one that does not, which may send and print, names none;
%% a callback that receives makes its caller receive
a_function_type_names_its_mailbox_test() ->
    ?assertEqual("() -> Unit", type_of("export fn main() = Io.println(\"x\")", main)),
    ?assertEqual("() -> Unit receiving Never",
                 type_of("export fn main() : Unit receiving Never = Io.println(\"x\")", main)),
    ?assertEqual(ok, ok("fn main() : Unit = Io.println(\"x\")")),
    ?assertEqual("() -> Address(a) receiving a", type_of("export fn me() = self()", me)),
    ?assertEqual("(Address(a), a) -> Unit", type_of("export fn wrap(a, v) = send(a, v)", wrap)),
    ?assertEqual("(Address(Int)) -> Unit",
                 type_of("export fn mark(a) = { kill(Process.fromAddress(spawn(fn() = Unit)));"
                         " send(a, 1) }", mark)),
    %% an effect used nowhere else is none
    ?assertEqual("(List(Int)) -> List(Int)",
                 type_of("export fn inc(xs) = List.map(xs, fn(x) = x + 1)", inc)),
    ?assertEqual("(List(String)) -> Unit",
                 type_of("export fn say(xs) = List.forEach(xs, fn(x) = Io.println(x))", say)),
    ?assertEqual("(List(Int)) -> Unit",
                 type_of("export fn wait(xs) ="
                         " List.forEach(xs, fn(x) = Clock.sleep(x))", wait)),
    ?assertEqual("(List(a)) -> Unit receiving e+",
                 type_of("export fn skip(xs) ="
                         " List.forEach(xs, fn(x) = receive { _ -> Unit })", skip)),
    ?assertEqual(ok, ok("type A = A\ntype B = B\n"
                        "fn ga() : Unit receiving A = receive { A -> Unit }\n"
                        "fn gb() : Unit receiving B = receive { B -> Unit }\n"
                        "fn ha() : Unit receiving A = ga()")),
    ?assertMatch({error, [_]}, ok("type A = A\ntype B = B\n"
                                  "fn ga() : Unit receiving A = receive { A -> Unit }\n"
                                  "fn gb() : Unit receiving B = receive { B -> Unit }\n"
                                  "fn both() = { ga(); gb() }")).

%% report §6.1, §6.3, §6.8, §7.2, §3.9, Appendix E.15: a missing reply is
%% `after` in receive; a sleep takes no message, so its function receives
%% nothing, in any process, and one that receives nothing calls it
receive_and_mailboxes_test() ->
    Counter = "type CounterMsg = Inc(Int) | Get(reply : Reply(Int))\n"
              "export fn counter(n : Int) : Unit receiving CounterMsg = receive {\n"
              "    Inc(k) -> counter(n + k)\n"
              "  | Get(reply = r) -> { answer(r, n); counter(n) }\n}",
    ?assertEqual("(Int) -> Unit receiving M.CounterMsg", type_of(Counter, counter)),
    ?assertEqual(ok, ok("fn f() : Unit = Clock.sleep(1)")),
    ?assertEqual(ok, ok("fn f() : Unit receiving Never = Clock.sleep(1)")),
    ?assertEqual("(Int) -> Unit",
                 type_of("export fn pause(ms : Int) = Clock.sleep(ms)", pause)),
    ?assertEqual("(Int) -> Unit",
                 type_of("export fn pause(ms : Int) : Unit = Clock.sleep(ms)",
                         pause)),
    ?assertEqual(ok, ok("fn pause(ms : Int) = Clock.sleep(ms)\n"
                        "fn p() : Unit = pause(1)\n"
                        "let n : Int = { pause(1); 5 }\n"
                        "fn q(n : Int) : Int =\n"
                        "    match n { k when { pause(1); true } -> k | _ -> 0 }\n"
                        "fn r() : Address(Int) receiving Int ="
                        " adapted(self(), fn(n : Int) = { pause(1); n })\n")),
    %% report §4.5: and so a `receiving m` written over it names nothing
    ?assertEqual("pause receives nothing, and `receiving m` names no parameter's mailbox type",
                 refusal("fn pause(ms : Int) : Unit receiving m = Clock.sleep(ms)")),
    ?assertEqual("skip needs a mailbox, and p receives nothing",
                 refusal("fn skip() = receive { _ -> Unit }\n"
                         "fn p() : Unit = skip()")),
    ?assertEqual("f is declared with mailbox Never and cannot receive",
                 refusal("fn f() : Unit receiving Never = receive { Unit -> Unit }")),
    ?assertEqual("(a) -> Unit receiving e+",
                 type_of("export fn tick(n) = { let m = receive { k -> k }; Unit }", tick)).

%% report §3.9, §6.1: a function that answers, reads or writes a file or a
%% socket, calls through an address or reads the clock, calling only
%% functions that receive nothing, names no mailbox, and one written `: T`
%% does all of it; one that asks for a wrap's message to be delivered into
%% its mailbox, as `spawnMonitored` does, receives the wrap's type, and one
%% written `: T` is refused. A function has one mailbox type, so two calls
%% that give out its address unify theirs
the_world_carries_no_mark_test() ->
    Msg = "export type Msg = Get(Reply(Int)) | Died(Down)\n",
    [?assertEqual({Body, Type}, {Body, type_of(Msg ++ "export fn f" ++ Body ++ "\n", f)})
     || {Body, Type} <-
            [{"(r : Reply(Int)) = answer(r, 1)", "(Reply(Int)) -> Unit"},
             {"(a : Address(Msg)) = Address.call(a, Get, 100)",
              "(Address(M.Msg)) -> Option(Int)"},
             {"(a : Address(Msg)) = Address.callForever(a, Get)", "(Address(M.Msg)) -> Int"},
             {"(p : Path) = Fs.read(p, 1000)", "(Path) -> Either(Io.Error, Bytes)"},
             {"(p : Path) = Fs.write(p, <<1>>, 1000)", "(Path) -> Either(Io.Error, Unit)"},
             {"(s : Address(Tcp.SocketMsg)) = Tcp.write(s, <<1>>, 100)",
              "(Address(Tcp.SocketMsg)) -> Either(Io.Error, Unit)"},
             {"() = Clock.now()", "() -> Int"}]],
    ?assertEqual(ok, ok(Msg ++ "fn all(r : Reply(Int), a : Address(Msg), p : Path) : Unit = {\n"
                        "    answer(r, 1);\n    let _ = Address.call(a, Get, 100);\n"
                        "    let _ = Fs.read(p, 1000);\n    let _ = Clock.now();\n    Unit\n}\n")),
    ?assertEqual("(() -> Unit) -> Address(Never) receiving M.Msg",
                 type_of(Msg ++ "export fn start(f : () -> Unit) = spawnMonitored(f, Died)\n",
                         start)),
    ?assertEqual("spawnMonitored needs a mailbox, and start receives nothing",
                 refusal(Msg ++ "fn start(f : () -> Unit) : Address(Never) ="
                                " spawnMonitored(f, Died)\n")),
    ?assertEqual("() -> #(Address(a), Address(a)) receiving a",
                 type_of("fn me() = self()\nexport fn both() = #(me(), me())\n", both)).

%% report §6.8, §4.6, §6.3: a `receive` in a body receiving Never is a type
%% error whatever its clauses, an `after` beside them among them, in a
%% function declared so and in a top-level initializer, and the help names
%% the wait for a time, which such a body makes with `Clock.sleep`
%% (Appendix E.15). A regression test, written after the checker, which
%% refused so already; the parser's refusal of a `receive` with an `after`
%% clause alone is ern_parser_tests'
never_refuses_every_receive_test() ->
    Waits = "fn f() : Unit receiving Never = receive { _ -> Unit | after 1 -> Unit }\n",
    ?assertEqual({"f is declared with mailbox Never and cannot receive",
                  "give f another mailbox type with `receiving`; to wait a time, write"
                  " `Clock.sleep(ms)`"},
                 refusal_and_help(Waits)),
    ?assertEqual({"a top-level initializer runs with mailbox Never and cannot receive",
                  "receive in a process the initializer spawns"},
                 refusal_and_help("let n : Int = receive { _ -> 1 | after 0 -> 2 }\n")),
    ?assertEqual(ok, ok("fn f() : Unit receiving Never = Clock.sleep(1)\n"
                        "let n : Int = { Clock.sleep(1); 2 }\n")).

%% report §3.9: a `receive` whose patterns fix no type, a wildcard or a
%% variable nothing fixes, reads its process's mailbox at no type, so its
%% function is process-only, printed `+`, and stands neither as `adapted`'s
%% function nor in a guard, where a function receiving nothing is expected;
%% one whose pattern fixes the type is not, and a function receiving
%% nothing stands there. A regression test, written after the checker,
%% which did so before §3.9 named it; process_only_travels_test covers a
%% variable that the clause's body fixes, whose function receives at that
%% type
receive_fixing_no_type_test() ->
    ?assertEqual("() -> Unit receiving e+", type_of("export fn f() = receive { _ -> Unit }", f)),
    ?assertEqual("(Int) -> Int receiving e+",
                 type_of("export fn wait(n : Int) = receive { _ -> n }", wait)),
    ?assertEqual("() -> Unit receiving Int", type_of("export fn f() = receive { 1 -> Unit }", f)),
    Adapted = "export fn g() : Address(Int) receiving Int = adapted(self(), wait)\n",
    ?assertEqual("the argument does not fit adapted: expected (a) -> Int, found (Int) -> Int"
                 " receiving e+ (a function that receives nothing and one that receives do not"
                 " match)",
                 refusal("fn wait(n : Int) = receive { _ -> n }\n" ++ Adapted)),
    ?assertEqual(ok, ok("fn wait(n : Int) = n\n" ++ Adapted)),
    ?assertEqual({"ready needs a mailbox, and a guard receives nothing",
                  "compute the value before the match"},
                 refusal_and_help("fn ready() = receive { _ -> true }\n"
                                  "fn g() : Unit receiving Int ="
                                  " receive { n when ready() -> Unit }")).

%% report §3.9, §11.5: a `receive` that fixes no type makes a function
%% process-only, through a call too, one whose variable is a value's among
%% them, and a sleep and a call of `self` or `monitor` do not: where
%% the function's type holds the address nowhere, its effect variable
%% stands in no value position, which a call binds to none, so the type
%% prints without it and a function that receives nothing calls it, a guard
%% and `adapted`'s function among them. `: T` lets it stand and `receiving
%% m` over such a body is refused (report §4.5,
%% standing_over_a_body_that_calls_self_test, needless_effect_test).
%%
%% A regression test, written after the code: `self` and `monitor` made
%% their function process-only, `fn f() = kill(Process.fromAddress(self()))`
%% printing `receiving e+`; the runtime's tests run such a function in a
%% wrap and in an adapted address's function on arrival. The sleep's case is
%% the log's *The Pun's Opening Round* and *A `receive` Always Receives*,
%% written after the code too
process_only_marks_a_receive_of_anything_test() ->
    Kill = "fn f() = kill(Process.fromAddress(self()))\n",
    ?assertEqual("() -> Unit", type_of("export " ++ Kill, f)),
    ?assertEqual("(Process) -> Unit",
                 type_of("export fn watch(p) = monitor(p, fn(d) = fault(\"down\"))", watch)),
    ?assertEqual(ok, ok(Kill ++ "fn g() : Unit = f()\n"
                        "fn h(n : Int) : Int = match n { k when f() == Unit -> k | _ -> 0 }\n"
                        "fn k() : Address(Int) receiving Int ="
                        " adapted(self(), fn(n : Int) = { f(); n })\n")),
    ?assertEqual("() -> Unit",
                 type_of("export fn f() = { kill(Process.fromAddress(self())); Clock.sleep(1)"
                         " }", f)),
    ?assertEqual("() -> Unit receiving e+",
                 type_of("export fn f() = { kill(Process.fromAddress(self())); receive { _ ->"
                         " Unit } }", f)),
    ?assertEqual("() -> Unit receiving e+",
                 type_of("fn w() = receive { x -> x }\n"
                         "export fn f() = { let _ = w(); Unit }\n", f)).

%% report §3.9: process-only is part of a scheme and travels with the
%% function value, through a block `let`, a top-level `let`, one written
%% `receiving m` among them, a branch, a list, a field, a function a call
%% answers and a higher-order function of the module or of the standard
%% library, each refused where a function that receives nothing calls it;
%% a function written `receiving e` over a call of one is one too, checked
%% at its callers and not at itself. A call at a mailbox type or at Never
%% stands. A `receive` whose variable its clause's body fixes receives at
%% that type and is no process-only one
process_only_travels_test() ->
    Skip = "fn skip() = receive { _ -> Unit }\n",
    [?assertEqual({Body, Callee ++ " needs a mailbox, and p receives nothing"},
                  {Body, refusal(Skip ++ Body)})
     || {Callee, Body} <-
            [{"h", "fn h() : Unit receiving e = skip()\nfn p() : Unit = h()\n"},
             {"s", "fn p() : Unit = { let s = skip; s() }\n"},
             {"s", "let s = skip\nfn p() : Unit = s()\n"},
             {"s", "let s : () -> Unit receiving m = skip\nfn p() : Unit = s()\n"},
             {"the callee",
              "fn quiet() = Unit\nfn p(c : Bool) : Unit = (if c then skip else quiet)()\n"},
             {"List.forEach",
              "fn p() : Unit = { let fs = [skip]; List.forEach(fs, fn(f) = f()) }\n"},
             {"the callee", "type J(e) = J(run : () -> Unit receiving e)\n"
                            "fn p() : Unit = J(run = skip).run()\n"},
             {"the callee", "fn make() = fn() = receive { _ -> Unit }\nfn p() : Unit = make()()\n"},
             {"apply", "fn apply(f) = f()\nfn p() : Unit = apply(skip)\n"},
             {"List.forEach", "fn p() : Unit = List.forEach([1], fn(x) = skip())\n"}]],
    [?assertEqual({Declaration, Type}, {Declaration, type_of(Skip ++ Declaration, Name)})
     || {Name, Declaration, Type} <-
            [{h, "export fn h() : Unit receiving e = skip()\n", "() -> Unit receiving e+"},
             {s, "export let s : () -> Unit receiving m = skip\n", "() -> Unit receiving m+"},
             {p, "fn quiet() = Unit\nexport fn p(c : Bool) = if c then skip else quiet\n",
              "(Bool) -> () -> Unit receiving e+"},
             {fs, "export let fs = [skip]\n", "List(() -> Unit receiving e+)"}]],
    ?assertEqual(ok, ok(Skip ++ "fn g() : Unit receiving Int = skip()\n"
                                "fn n() : Unit receiving Never = skip()\n")),
    ?assertEqual("(Address(Int)) -> Unit receiving Int",
                 type_of("export fn f(a : Address(Int)) = receive { x -> send(a, x) }\n", f)).

%% report §3.9, §11.1: a restriction travels through a compiled interface:
%% another module's process-only function, its `let` and its list of one,
%% its function written `receiving e` over one, its foreign function whose
%% mailbox type is its own, and its higher-order function given a `receive`
%% of anything, are refused where a function that receives nothing calls
%% them and stand at a mailbox type; its function whose `self` stands in
%% no value position of its type receives nothing, and one whose address a
%% send fixes gives its caller that type
process_only_through_an_interface_test() ->
    Skip = "fn skip() = receive { _ -> Unit }\n",
    [?assertEqual({Importer, Callee ++ " needs a mailbox, and p receives nothing"},
                  {Importer, imported(Exporter, Importer)})
     || {Callee, Exporter, Importer} <-
            [{"A.skip", "export " ++ Skip, "fn p() : Unit = A.skip()\n"},
             {"A.s", Skip ++ "export let s = skip\n", "fn p() : Unit = A.s()\n"},
             {"List.forEach", Skip ++ "export let fs = [skip]\n",
              "fn p() : Unit = List.forEach(A.fs, fn(f) = f())\n"},
             {"A.h", Skip ++ "export fn h() : Unit receiving e = skip()\n",
              "fn p() : Unit = A.h()\n"},
             {"A.tick", "export foreign fn tick(n : Int) : Int receiving m = \"erlang:abs/1\"\n",
              "fn p() : Int = A.tick(1)\n"},
             {"A.apply", "export fn apply(f) = f()\n",
              "fn p() : Unit = A.apply(fn() = receive { _ -> Unit })\n"},
             {"A.me", "export fn me() = self()\n", "fn p() : Unit = send(A.me(), 1)\n"}]],
    [?assertEqual({Importer, ok}, {Importer, imported(Exporter, Importer)})
     || {Exporter, Importer} <-
            [{"export " ++ Skip, "fn p() : Unit receiving Int = A.skip()\n"},
             {"export fn apply(f) = f()\n", "fn p() : Unit = A.apply(fn() = Unit)\n"},
             {"export fn quit() = kill(Process.fromAddress(self()))\n",
              "fn p() : Unit = A.quit()\n"},
             {"export fn me() = self()\n", "fn p() : Unit = { let _ = A.me(); Unit }\n"}]],
    ?assertEqual("() -> Unit receiving e+",
                 imported_type_of("export " ++ Skip, "export fn q() = A.skip()\n", q)),
    ?assertEqual("() -> Unit receiving Int",
                 imported_type_of("export fn me() = self()\n", "export fn q() = send(A.me(), 1)\n",
                                  q)).

%% report §4.5, §3.9, §11.5: `: T` stands over a body that calls `self` or
%% `monitor`, or a function whose type holds their variable, where the
%% body neither waits nor has the variable in a value position of the
%% signature, so that the type the shell prints can be written, a `fn`'s
%% and a lambda's alike. The variable is read as the function ends, and is
%% refused in the words and at the place a call that receives is refused
%% at once: where a parameter holds it, through a tuple, a record's field
%% or a callback; where the result does; where the body fixes it, through
%% a block `let`, a returned lambda or a wrap's result; and where an
%% enclosing definition holds it, a local fn's.
%%
%% A wait and a process-only callee are refused at once, as before, and a
%% parameter the body calls still receives nothing. A regression test: the
%% lambda's `: T` was refused; the rest was written after the checker. It
%% does not cover a recursive group whose other member fixes the variable
%% (group_member_written_none_test covers one whose member calls `self`),
%% nor the shell's prompt, whose inputs are typed as a block's statements
%% are
standing_over_a_body_that_calls_self_test() ->
    ?assertEqual("() -> Unit", type_of("export fn k() : Unit ="
                                       " kill(Process.fromAddress(self()))", k)),
    ?assertEqual("() -> Unit",
                 type_of("fn me() = self()\nexport fn k() : Unit = { let _ = me(); Unit }\n",
                         k)),
    ?assertEqual("(Process) -> Unit",
                 type_of("export fn watch(p : Process) : Unit ="
                         " monitor(p, fn(d) = fault(\"down\"))", watch)),
    ?assertEqual("() -> Unit",
                 type_of("export fn f() : Unit = { fn g() = self();"
                         " kill(Process.fromAddress(g())) }", f)),
    ?assertEqual("() -> Unit",
                 type_of("export fn f() : Unit = (fn() = kill(Process.fromAddress(self())))()", f)),
    ?assertEqual("() -> () -> Unit",
                 type_of("export fn f() : (() -> Unit) = { let a = self(); fn() ="
                         " kill(Process.fromAddress(a)) }",
                         f)),
    %% a spawned function's mailbox type nothing fixed is Never after the
    %% variable is read, as it is without the annotation
    ?assertEqual("() -> Unit",
                 type_of("export fn f() : Unit = {"
                         " let p = spawn(fn() = Unit); kill(Process.fromAddress(if true then p"
                         " else self())) }", f)),
    Refused = "self needs a mailbox, and f receives nothing",
    ?assertEqual(Refused, refusal("fn f(x) : Unit = send(self(), x)")),
    ?assertEqual(Refused, refusal("fn f(t) : Unit = match t { #(x, _) -> send(self(), x) }")),
    ?assertEqual(Refused, refusal("type Box(a) = Box(a : a)\n"
                                  "fn f(b) : Unit = match b { Box(a = x) -> send(self(), x) }")),
    ?assertEqual(Refused, refusal("fn f(cb) : Unit = cb(self())")),
    ?assertEqual(Refused, refusal("fn f() : Address(m) = self()")),
    ?assertEqual(Refused, refusal("fn f() : Unit = send(self(), 5)")),
    ?assertEqual(Refused, refusal("fn f() : Unit = { let a = self(); send(a, 5) }")),
    ?assertEqual(Refused, refusal("fn f() : (() -> Address(Int)) = { let a = self(); fn() = a }")),
    ?assertEqual(Refused, refusal("fn f() : Unit = {"
                                  " let a = self(); fn g(x) : Unit = send(a, x); g(5) }")),
    ?assertEqual("monitor needs a mailbox, and f receives nothing",
                 refusal("fn f(p : Process) : Unit = monitor(p, fn(d) = 5)")),
    ?assertEqual("self needs a mailbox, and inner receives nothing",
                 refusal("fn outer(x) = { fn inner() : Unit = send(self(), x); inner() }")),
    %% the refusal stands at the call, the annotation labeled
    Late = diagnostic("fn f() : Unit = { let a = self(); send(a, 5) }\n"),
    ?assertEqual({1, 27, {1, 33}}, Late#diagnostic.span),
    ?assertEqual([{{1, 10, {1, 14}},
                   "`: Unit` without `receiving` declares that f receives nothing"}],
                 Late#diagnostic.labels),
    ?assertEqual("give f its mailbox type, `receiving Int`", Late#diagnostic.help),
    ?assertEqual("`receive` needs a mailbox, and f receives nothing",
                 refusal("fn f() : Unit = { kill(Process.fromAddress(self())); receive { _ ->"
                         " Unit } }")),
    ?assertEqual("() -> Unit",
                 type_of("export fn f() : Unit = { kill(Process.fromAddress(self()));"
                         " Clock.sleep(1) }",
                         f)),
    ?assertEqual("w needs a mailbox, and f receives nothing",
                 refusal("fn w() = receive { x -> x }\nfn f() : Unit = { let _ = w(); Unit }")),
    ?assertEqual("((a) -> Int, a) -> Int", type_of("export fn apply(f, x) : Int = f(x)", apply)),
    %% a lambda's `: T` stands over its body as a `fn`'s does, and is read
    %% as the lambda ends; a guard is no function's
    ?assertEqual("() -> Unit", type_of("export fn f() = (fn() : Unit ="
                                       " kill(Process.fromAddress(self())))()", f)),
    ?assertEqual("self needs a mailbox, and the lambda receives nothing",
                 refusal("fn f() = (fn() : Unit = send(self(), 5))()")),
    ?assertEqual("self needs a mailbox, and a guard receives nothing",
                 refusal("fn f(n : Int) : Int receiving Int ="
                         " match n { k when kill(Process.fromAddress(self())) == Unit -> k | _"
                         " -> 0 }")).

%% report §4.5, §3.9: a lambda whose body calls `self` or `monitor` without
%% the address standing in a value position of its type receives nothing
%% as it ends, as a `fn` with that body does, and stands where a function
%% that receives nothing is expected, a parameter's, a field's and a
%% type variable's whose binding is annotated so among them; its body
%% keeps the variable.
%%
%% One whose variable is fixed, waits, stands in its result, is held by a
%% name around it, a capture or the enclosing function's parameter, or by a
%% selection the enclosing definition resolves as it ends, keeps it, and is
%% refused there; so is a call under a lambda's `: T` whose variable such a
%% selection holds. A regression test: the lambda was refused where the
%% same body as a `fn` or a `let`-bound lambda was accepted; it does not
%% cover the prompt
lambda_calling_self_receives_nothing_test() ->
    Run = "fn run(f : () -> Unit) : Unit = f()\n",
    ?assertEqual("() -> Unit", type_of(Run ++ "export fn g() : Unit = run(fn() ="
                                              " kill(Process.fromAddress(self())))",
                                       g)),
    ?assertEqual(ok, ok("export type Job = Job(run : () -> Unit)\n"
                        "export fn job() : Job = Job(run = fn() ="
                        " kill(Process.fromAddress(self())))\n")),
    Id = "fn id(x : a) : a = x\n",
    ?assertEqual("() -> Unit", type_of(Id ++ "export let k = id(fn() ="
                                             " kill(Process.fromAddress(self())))", k)),
    ?assertEqual("() -> Unit",
                 type_of(Id ++ "export let k : () -> Unit = id(fn() ="
                               " kill(Process.fromAddress(self())))", k)),
    ?assertEqual("(Process) -> Unit receiving M.Msg",
                 type_of("export type Msg = Done\n"
                         "export fn lambda(p : Process) : Unit receiving Msg = {\n"
                         "    monitor(p, fn(d) = { kill(Process.fromAddress(self())); Done });\n"
                         "    receive { Done -> Unit }\n"
                         "}\n", lambda)),
    Refused = "the argument does not fit run: expected () -> Unit, found () -> Unit receiving e"
              " (a function that receives nothing and one that receives do not match)",
    ?assertEqual(Refused, refusal(Run ++ "fn f(out) = run(fn() = send(out, self()))")),
    ?assertEqual(Refused, refusal(Run ++ "fn f() : Unit = { let me = self();"
                                  " run(fn() = send(me, self())) }")),
    ?assertEqual("the argument does not fit run: expected () -> Unit, found () -> Unit"
                 " receiving e+ (a function that receives nothing and one that receives do not"
                 " match)",
                 refusal(Run ++ "fn f() : Unit ="
                         " run(fn() = { kill(Process.fromAddress(self())); receive { _"
                         " -> Unit } })")),
    ?assertEqual(ok, ok(Run ++ "fn f() : Unit ="
                        " run(fn() = { kill(Process.fromAddress(self())); Clock.sleep(1) })")),
    ?assertEqual("the argument does not fit run: expected () -> Address(m), found () ->"
                 " Address(a) receiving a (a function that receives nothing and one that receives"
                 " do not match)",
                 refusal("fn run(f : () -> Address(m)) : Unit = { let _ = f(); Unit }\n"
                         "fn f() : Unit = run(fn() = self())")),
    ?assertEqual("the argument does not fit run: expected () -> Unit, found () -> Unit receiving"
                 " Int (a function that receives nothing and one that receives do not match)",
                 refusal(Run ++ "fn f(out : Address(Address(Int))) : Unit ="
                         " run(fn() = send(out, self()))")),
    Late = fun(Lambda) ->
               refusal("type R = R(f : Address(Address(Int)))\n" ++ Run
                       ++ "fn h(x) : Unit = {\n    run(" ++ Lambda ++ " = {"
                       " let me = self(); send(x.f, me) });\n"
                       "    let R(f = _) = x;\n    Unit\n}\n")
           end,
    ?assertEqual(Refused, Late("fn()")),
    ?assertEqual("self needs a mailbox, and the lambda receives nothing", Late("fn() : Unit")).

%% report §6.5, §3.9: a `monitor` in an adapted address's function, which
%% receives nothing, builds where its wrap faults, and is refused where its
%% wrap answers a value, which fixes the monitor's mailbox type. A
%% regression test, written after the checker, which built and refused so
%% already; it does not cover a wrap that does not finish, nor what a run
%% does with the wrap's fault
monitor_in_an_adapted_function_test() ->
    Front = fun(Wrap) ->
                "type Msg = Got(Int) | Ended(Down)\n"
                "fn front(target : Address(Msg), process : Process) : Address(Int) =\n"
                "    adapted(target, fn(n : Int) = { monitor(process, " ++ Wrap ++ "); Got(n) })\n"
            end,
    ?assertEqual(ok, ok(Front("fn(d) = fault(\"down\")"))),
    ?assertEqual("the argument does not fit adapted: expected (a) -> Msg, found (Int) -> Msg"
                 " receiving Msg (a function that receives nothing and one that receives do not"
                 " match)",
                 refusal(Front("Ended"))).

%% report §6.9, §3.9: a `monitor` in a monitor's wrap, which receives
%% nothing, builds where its own wrap faults, and is refused where its own
%% wrap answers a value, which fixes the inner monitor's mailbox type. A
%% regression test, written after the checker, which built and refused so
%% already; it does not cover a wrap that does not finish, a wrap of
%% another call that takes one, nor what a run does with the wrap's fault
monitor_in_a_wrap_test() ->
    Watch = fun(Wrap) ->
                "type Msg = Ended(Down)\n"
                "fn watch(first : Process, second : Process) : Unit receiving Msg =\n"
                "    monitor(first, fn(d) = { monitor(second, " ++ Wrap ++ "); Ended(d) })\n"
            end,
    ?assertEqual(ok, ok(Watch("fn(e) = fault(\"down\")"))),
    ?assertEqual("the argument does not fit monitor: expected (Down) -> m, found (Down) -> Msg"
                 " receiving Msg (a function that receives nothing and one that receives do not"
                 " match)",
                 refusal(Watch("Ended"))).

%% report §4.5, §3.9: a recursive group whose member written `: T` calls
%% one that calls `self` checks, in either order of declaration, since the
%% members written `: T` are checked after the others, each group's members
%% in the order of their declarations; one whose other member waits is
%% refused at the call. A regression test: the verdict changed with the
%% order the host's graph gave the members, which changed from one start of
%% the host to the next; within one start of the host the test cannot show
%% that order, only each order of declaration
group_member_written_none_test() ->
    A = "export fn a(n : Int) = { kill(Process.fromAddress(self())); b(n) }\n",
    B = "fn b(n : Int) : Unit = a(n)\n",
    ?assertEqual("(Int) -> Unit", type_of(A ++ B, a)),
    ?assertEqual("(Int) -> Unit", type_of(B ++ A, a)),
    Waits = "fn a(n : Int) = { receive { _ -> Unit }; b(n) }\n",
    ?assertEqual("a needs a mailbox, and b receives nothing", refusal(Waits ++ B)),
    ?assertEqual("a needs a mailbox, and b receives nothing", refusal(B ++ Waits)).

%% report §3.9: generalization quantifies a variable no name around the
%% definition holds, and so writes a function's lone effect variable as
%% none only where it quantifies it: a lambda or a local `fn` that calls
%% the enclosing function's callback keeps the callback's mailbox type,
%% and is refused where a function that receives nothing is expected. A
%% regression test: the variable was written as none, a process started by
%% a function that receives nothing reading an `Int` as a `String`; it
%% does not cover the prompt
generalization_keeps_a_held_effect_test() ->
    Run = "fn run(f : () -> Unit) : Address(Int) = spawn(f)\n",
    Refused = "the argument does not fit run: expected () -> Unit, found () -> Unit receiving e"
              " (a function that receives nothing and one that receives do not match)",
    ?assertEqual(Refused, refusal(Run ++ "fn outer(g : () -> Unit receiving e) : Address(Int)"
                                  " receiving e = { let k = fn() = g(); run(k) }\n")),
    ?assertEqual(Refused, refusal(Run ++ "fn outer(g : () -> Unit receiving e) : Address(Int)"
                                  " receiving e = { fn k() = g(); run(k) }\n")),
    ?assertEqual("(() -> Unit) -> Address(Int)",
                 type_of(Run ++ "export fn outer(g) = { let k = fn() = g(); run(k) }\n", outer)).

%% report §11.5: a use of a definition whose own check failed draws no
%% error of its own from what the definition's signature leaves open, in a
%% call's value that `Io.debug` writes, an operator's operand, a selection,
%% a `<-` or a top-level `let` that the call gives its type, so that the
%% definition's error is the one reported; an error of the user's own is
%% still reported. A regression test: `the type a is not known whole here`
%% was reported after the error it followed from
failed_definition_draws_no_second_error_test() ->
    Failed = "type Shape = Dot(name : String) | Circle(name : String, radius : Int)\n"
             "fn f(s : Shape) = s.radius\n",
    Radius = "not every constructor of Shape has the field radius: Dot has none",
    ?assertEqual([Radius],
                 refusals(Failed ++ "fn main() : Unit = {\n"
                          "    let _ = Io.debug(f(Dot(name = \"x\")));\n    Unit\n}\n")),
    ?assertEqual([Radius],
                 refusals(Failed ++ "fn g(s : Shape) = {\n"
                          "    let a = f(s) + f(s);\n    let b = f(s).size;\n"
                          "    let _ = Io.debug(a);\n    let _ = Io.debug(b);\n    Unit\n}\n"
                          "let k = f(Dot(name = \"x\"))\n"
                          "fn r(s : Shape) : Either(String, Int) = { let v <- f(s); Right(v) }\n")),
    ?assertEqual([Radius, "both operands of `+` must have the same type: expected Int, found"
                          " String"],
                 refusals(Failed ++ "fn h(s : Shape) : Int = { let _ = Io.debug(f(s));"
                          " 1 + \"a\" }\n")).

%% report §6.2, §4.6: `spawn` takes a function that receives nothing
spawn_of_a_function_that_receives_nothing_test() ->
    ?assertEqual(ok, ok("fn work() : Unit = Unit\n"
                        "fn main() : Unit = { let _ = spawn(fn() = work());"
                        " Unit }")),
    %% a callback written without `receiving` is spawned as any function
    %% that receives nothing is (report §3.9)
    ?assertEqual(ok, ok("fn main() : Unit = {"
                        " let _ = spawn(fn() : Unit = Unit); Unit }")),
    %% an address nothing sends to keeps its mailbox type open (report §4.6)
    ?assertEqual(ok, ok("fn work() = Unit\n"
                        "fn main() : Unit = { let a = spawn(fn() = work());"
                        " Unit }")).

%% report §4.5, §3.9, §11.5: a result annotation without `receiving` on an
%% effect-polymorphic function makes its callback one that receives
%% nothing, and the error prints both types, an annotation's mailbox type
%% among them: a function that receives passed where one that receives
%% nothing is needed, and in a parameter's parameter the two swapped, since
%% there the callee hands the function over. One that receives nothing
%% passed where one that receives is needed is no error. A regression
%% test, written after the fix; it does not cover a result's function, nor
%% the shell's rendering of the message.
effect_mismatch_direction_test() ->
    ?assertEqual("the argument does not fit apply: expected (a) -> Int, found (b) -> b"
                 " receiving e+ (a function that receives nothing and one that receives do not"
                 " match)",
                 refusal("fn apply(f, x) : Int = f(x)\n"
                         "fn g() : Int receiving m ="
                         " apply(fn(y) = receive { _ -> y }, 1)")),
    ?assertEqual("the value does not have the declared type: expected (Int) -> Int, found (a)"
                 " -> a receiving e+ (a function that receives nothing and one that receives do"
                 " not match)",
                 refusal("fn g() : Int receiving m = {"
                         " let k : (Int) -> Int = fn(y) = receive { _ -> y }; k(1) }")),
    %% h hands k a function that receives, and k's parameter must receive
    %% nothing
    ?assertEqual("the argument does not fit h: expected ((Int) -> Int receiving m+) -> Int,"
                 " found ((Int) -> Int) -> Int (a function that receives nothing and one that"
                 " receives do not match)",
                 refusal("fn h(k : ((Int) -> Int receiving m) -> Int) : Int receiving m ="
                         " { receive { _ -> Unit }; k(fn(x) = x) }\n"
                         "fn g() : Int receiving n = h(fn(f : (Int) -> Int) : Int = f(1))")),
    ?assertEqual(ok, ok("fn apply(f, x) : Int = f(x)\nfn g() : Int = apply(fn(y) = y + 1, 1)")).

%% report §3.9, §6.1: a function has one mailbox type or none. A callback
%% that receives nothing stands beside one that receives, whose mailbox
%% type the function inherits, and not where the signature says it
%% receives nothing; two callbacks whose mailbox types are variables unify
%% to one, and two of different types are refused, as arguments, in a list
%% and in a record. A callback's mailbox type becomes its caller's through
%% a higher-order function, the module's, one over another, or another
%% module's: the caller's own at `self`, none at an addition and the type
%% a `receive` fixes, refused in a caller written `: T` or receiving
%% another type
callbacks_share_one_mailbox_test() ->
    CallBoth = "export fn callBoth(p : (Int) -> Int, e : (Int) -> Unit receiving n) :"
               " Unit receiving n = { let _ = p(1); e(2) }\n",
    ?assertEqual("((Int) -> Int, (Int) -> Unit receiving n) -> Unit receiving n",
                 type_of(CallBoth, callBoth)),
    ?assertEqual(ok, ok(CallBoth ++ "fn g() : Unit receiving Int ="
                                    " callBoth(fn(x) = x, fn(y) = receive { k -> Unit })\n")),
    ?assertEqual("the argument does not fit callBoth: expected (Int) -> Int, found (a) -> b"
                 " receiving b (a function that receives nothing and one that receives do not"
                 " match)",
                 refusal(CallBoth ++ "fn g() : Unit receiving Int ="
                                     " callBoth(fn(x) = receive { k -> k }, fn(y) = Unit)\n")),
    Both = "export fn both(f, g) = { f(1); g(2) }\n",
    ?assertEqual("((Int) -> Unit receiving e, (Int) -> a receiving e) -> a receiving e",
                 type_of(Both, both)),
    ?assertEqual("the argument does not fit both: expected (Int) -> a receiving Int, found (b) ->"
                 " Unit receiving String",
                 refusal(Both ++ "fn h() = both(fn(x) = receive { 1 -> Unit },"
                                 " fn(y) = receive { \"s\" -> Unit })\n")),
    Receivers = "fn a(x : Int) : Unit receiving Int = receive { k -> Unit }\n"
                "fn b(x : Int) : Unit receiving String = receive { k -> Unit }\n",
    ?assertEqual("the argument does not fit both: expected (Int) -> a receiving Int, found (Int) ->"
                 " Unit receiving String", refusal(Both ++ Receivers ++ "fn h() = both(a, b)\n")),
    ?assertEqual("list elements must have one type: expected (Int) -> Unit receiving Int, found"
                 " (Int) -> Unit receiving String", refusal(Receivers ++ "fn h() = [a, b]\n")),
    ?assertEqual("the field g: expected () -> Unit receiving Int, found () -> Unit"
                 " receiving String",
                 refusal("type Pair(e) = Pair(f : () -> Unit receiving e,"
                         " g : () -> Unit receiving e)\n"
                         "fn h() = Pair(f = fn() = receive { 1 -> Unit },"
                         " g = fn() = receive { \"s\" -> Unit })\n")),
    Apply = "fn apply(f, x) = f(x)\n",
    Receive = "fn(x) = receive { n -> n + x }",
    [?assertEqual({Body, Type}, {Body, type_of(Apply ++ "export fn g() = " ++ Body ++ "\n", g)})
     || {Body, Type} <- [{"apply(fn(x) = self(), 5)", "() -> Address(a) receiving a"},
                         {"apply(fn(x) = x + 1, 5)", "() -> Int"},
                         {"apply(" ++ Receive ++ ", 5)", "() -> Int receiving Int"}]],
    ?assertEqual("() -> Int receiving Int",
                 type_of(Apply ++ "fn twice(f) = apply(f, apply(f, 1))\n"
                                  "export fn g() = twice(" ++ Receive ++ ")\n", g)),
    ?assertEqual("apply needs a mailbox, and g receives nothing",
                 refusal(Apply ++ "fn g() : Int = apply(" ++ Receive ++ ", 5)\n")),
    ?assertEqual("apply needs mailbox Int, and the mailbox here is String",
                 refusal(Apply ++ "fn g() : Int receiving String = apply(" ++ Receive ++ ", 5)\n")),
    ?assertEqual("() -> Int receiving Int",
                 imported_type_of("export " ++ Apply,
                                  "export fn g() = A.apply(" ++ Receive ++ ", 5)\n", g)),
    ?assertEqual("the argument does not fit A.both: expected (Int) -> a receiving Int, found (b) ->"
                 " Unit receiving String",
                 imported(Both, "fn h() = A.both(fn(x) = receive { 1 -> Unit },"
                                " fn(y) = receive { \"s\" -> Unit })\n")).

%% report §5.9: a guard receives nothing, and may send and print
guards_receive_nothing_test() ->
    ?assertEqual(ok, ok("fn f(n : Int) = match n { k when k > 0 -> 1 | _ -> 0 }")),
    ?assertMatch("the guard: " ++ _,
                 refusal("fn f(n : Int) = match n { k when k -> 1 | _ -> 0 }")),
    ?assertEqual(ok, ok("fn f(n : Int) : Int = match n {"
                        " k when Io.println(\"x\") == Unit -> 1 | _ -> 0 }")),
    ?assertEqual("wait needs a mailbox, and a guard receives nothing",
                 refusal("fn wait() : Bool receiving m = receive { _ -> true }\n"
                         "fn f(n : Int) : Int receiving Never = match n {"
                         " k when wait() -> 1 | _ -> 0 }")).

%%
%% Patterns and blocks
%%

%% report §5.10, §11.5: a name after `as` binds as a variable does, so one
%% bound twice through it is refused at the second. A regression test: the
%% checker crashed looking for two variables
as_binds_twice_test() ->
    ?assertEqual("variable x appears twice in the pattern", refusal("fn f(x as x) : Int = x")),
    ?assertEqual("variable a appears twice in the pattern",
                 refusal("fn g(p : #(Int, Int)) : Int = match p { #(a, b) as a -> a }")).

%% report §5.10, §11.5: a name bound twice, the first time after `as`, is
%% refused at the second and labels the first. A regression test, found by
%% an independent read: the name after `as` kept its token's position where
%% every other node keeps a span, so the two sorted the wrong way, and the
%% error stood at the first `b` labeling the second
as_binds_first_test() ->
    Diagnostic = diagnostic("fn f(p : #(Int, Int)) : Int = match p { #(a as b, b) -> a }"),
    ?assertMatch(#diagnostic{span = {1, 51, {1, 52}}, labels = [{{1, 48, {1, 49}}, _}]},
                 Diagnostic).

%% report §3.4, §11.5: a function of the wrong arity is named with its own
%% count first and the expected one after. A regression test, found by an
%% independent read: the two counts were printed the other way round, a
%% function of one argument passed where two were expected reading "a
%% function of 2 arguments where one of 1 was expected"
arity_mismatch_named_test() ->
    Diagnostic = diagnostic("fn apply2(f : (Int, Int) -> Int) : Int = f(1, 2)\n"
                            "fn one(x : Int) : Int = x\n"
                            "fn main() : Int = apply2(one)\n"),
    ?assertNotEqual(nomatch, string:find(Diagnostic#diagnostic.message,
                                         "a function of 1 argument where one of 2 was expected")).

%% report §4.5: each name appears at most once among a function's
%% parameters, a lambda's and a foreign fn's alike, refused at the second
%% with the first labeled; a foreign fn so written compiled before, and
%% bound the later
parameter_appears_once_test() ->
    Twice = "parameter x appears twice",
    ?assertEqual(Twice, refusal("fn f(x : Int, x : Int) : Int = x")),
    ?assertEqual(Twice, refusal("fn f() = { let g = fn(x : Int, x : Int) = x; g(1, 2) }")),
    ?assertEqual(Twice, refusal("fn f() = {\n    fn g(x : Int, #(x, y) : #(Int, Int)) = y;\n"
                                "    g(1, #(2, 3))\n}")),
    ?assertEqual(Twice, refusal("foreign fn ff(x : Int, x : Int) : Int = \"erlang:+/2\"")),
    #diagnostic{span = Span, labels = Labels} = diagnostic("fn f(x : Int, x : Int) : Int = x"),
    ?assertEqual({{1, 15, {1, 16}}, [{{1, 6, {1, 7}}, "first bound here"}]}, {Span, Labels}),
    ?assertEqual("variable x appears twice in the pattern",
                 refusal("fn f(#(x, x) : #(Int, Int)) : Int = x")).

%% report §4.5, §11.5: where one parameter's pattern repeats several
%% names, the first repeated as written is reported. A regression test: the
%% alphabetically first was
first_repeated_parameter_test() ->
    #diagnostic{message = Message, span = Span, labels = Labels} =
        diagnostic("fn f(a : Int, b : Int, #(b, a) : #(Int, Int)) : Int = a"),
    ?assertEqual({"parameter b appears twice", {1, 26, {1, 27}},
                  [{{1, 15, {1, 16}}, "first bound here"}]},
                 {Message, Span, Labels}).

%% report §5.10: a variable appears once in a pattern
pattern_variable_appears_once_test() ->
    ?assertEqual("variable x appears twice in the pattern",
                 refusal("fn f(p) = match p { #(x, x) -> x }")).

%% report §5.10: a `let`'s pattern and a parameter's are irrefutable, a
%% field pattern of a type with one constructor among them, and a field
%% pattern names a field of its constructor
let_and_parameter_patterns_are_irrefutable_test() ->
    ?assertEqual("a `let` pattern must be irrefutable",
                 refusal("fn f(o) = { let Some(x) = o; x }")),
    ?assertEqual(ok, ok("type P = P(x : Int, y : Int)\nfn f(p) = { let P(x = a) = p; a }")),
    ?assertEqual("a parameter pattern must be irrefutable", refusal("fn f(Some(x)) = x")),
    ?assertEqual("(M.P) -> Int",
                 type_of("export type P = P(x : Int, y : Int)\n"
                         "export fn getX(P(x = v) : P) = v", getX)),
    ?assertEqual("Get has no field bogus",
                 refusal("type R = Get(reply : Int)\nfn f(r) = match r { Get(bogus = b) -> b }")).

%% report §4.6, §5.4: a block binding's variable that nothing pins stays
%% free; List.size does not pin the element type, and :: does. A
%% regression test: such a binding was refused
block_binding_nothing_pins_stays_free_test() ->
    ?assertEqual("() -> Int", type_of("export fn f() = { let xs = []; 1 }", f)),
    ?assertEqual("() -> Int", type_of("export fn f() = { let xs = []; List.size(xs) + 1 }", f)),
    ?assertEqual(ok, ok("fn f() = { let m = Map.empty; let o = None; Map.size(m) }")),
    ?assertEqual(ok, ok("fn f() = { let xs = []; List.size(1 :: xs) + 1 }")),
    ?assertEqual(ok, ok("fn f() = { let m : Map(String, Int) = Map.empty; m }")),
    ?assertEqual(ok, ok("fn f() = { let _ = []; 1 }")).

%% report §5.4, §3.9: a local fn sees the block's earlier lets and its
%% other local fns, serves more than one type, and a later `let` does not
%% reach it
local_fn_sees_earlier_lets_and_its_siblings_test() ->
    ?assertEqual("(Int) -> Int",
                 type_of("export fn f(n : Int) = { let k = 2; fn g(x) = x * k; fn h(x) = g(x) + 1;"
                         " h(n) }", f)),
    ?assertEqual("(a) -> a",
                 type_of("export fn f(v) = { fn id(x) = x; let a = id(1); let b = id(\"s\");"
                         " id(v) }", f)),
    ?assertEqual("unknown name k",
                 refusal("fn f(n : Int) = { fn g(x) = x * k; let k = 2; g(n) }")).

%% report §4.5, §4.6, §5: a binding does not see its own name, so a lambda
%% bound by `let` does not call itself, its initializer depending on itself,
%% and a local `fn` does. A regression test, written when §4.6 said so
let_lambda_does_not_recur_test() ->
    ?assertEqual("the initializer of count depends on itself",
                 refusal("fn f() : Int = { let count = fn(n : Int) : Int ="
                         " if n == 0 then 0 else count(n - 1); count(3) }")),
    ?assertEqual(ok, ok("fn f() : Int = { fn count(n : Int) : Int ="
                        " if n == 0 then 0 else count(n - 1); count(3) }")).

%% report §4.5, §11.5: a local fn's name is plain, and a local member is
%% refused at its declaration's statement, after the errors of the
%% statements before it, or, where a statement before reaches it, before
%% its body is inferred. A regression test for the order: it was refused as
%% the block was entered, and an error before it went unreported
local_fn_names_are_plain_test() ->
    Member = "a member, `fn T.compare`, is a top-level form; a local function has a plain name",
    ?assertEqual(Member, refusal("type T = T\nfn f() = {"
                                 " fn T.compare(a : T, b : T) : Ordering = Equal; 2 }")),
    ?assertEqual(["the value does not have the declared type: expected Int, found String",
                  Member],
                 refusals("type T = T\nfn f() : Int = { let x : Int = \"s\";"
                          " fn T.compare(a : T, b : T) : Ordering = Equal; 2 }")),
    ?assertEqual(["the value does not have the declared type: expected Int, found String",
                  Member],
                 refusals("type T = T\nfn f() : Int = { let x : Int = \"s\";"
                          " let y : Int = compare(T, T);"
                          " fn T.compare(a : T, b : T) : Ordering = 1; 2 }")).

%% report §5.4, §11.5: an expression that is not a block's last statement
%% has type Unit, so an Either an error would ride on is not dropped unseen;
%% `let _ =` discards on purpose, and a statement of any Unit type passes
statement_is_unit_test() ->
    Check = "fn check(n : Int) : Either(String, Int) =\n"
            "    if n > 0 then Right(n) else Left(\"neg\")\n",
    ?assertEqual("this statement's value is discarded: expected Unit,"
                 " found Either(String, Int)",
                 refusal(Check ++ "fn f() = { check(-1); 1 }")),
    {error, [#diagnostic{help = Help} | _]} = check(Check ++ "fn f() = { check(-1); 1 }"),
    ?assertEqual("`let _ = ...` discards it on purpose", Help),
    ?assertEqual(ok, ok(Check ++ "fn f() = { let _ = check(-1); 1 }")),
    ?assertEqual(ok, ok("fn f(a : Address(Int)) : Int = { send(a, 1); 2 }")),
    %% a statement whose type is still open is settled at Unit
    ?assertEqual(ok, ok("fn f() : Int = { fault(\"later\"); 1 }")).

%% report §11.5, §3.5, §5.2: a statement whose type has no constructor, the
%% module's own or the prelude's Never, has in place of the help that
%% discards a value the help that writes a function that never returns
%% with a type variable for its result; such a function so written passes
no_constructor_statement_test() ->
    Never = "a function that never returns has a type variable for its result, `: a`, as"
            " `fault` has",
    ?assertEqual({"this statement's value is discarded: expected Unit, found Quiet", Never},
                 refusal_and_help("type Quiet\nfn stop() : Quiet = fault(\"x\")\n"
                                  "fn f() : Int = { stop(); 1 }\n")),
    ?assertEqual({"this statement's value is discarded: expected Unit, found Never", Never},
                 refusal_and_help("fn stop() : Never = fault(\"x\")\n"
                                  "fn f() : Int = { stop(); 1 }\n")),
    ?assertEqual({"this statement's value is discarded: expected Unit, found Int",
                  "`let _ = ...` discards it on purpose"},
                 refusal_and_help("fn f() : Int = { 2; 1 }\n")),
    ?assertEqual(ok, ok("fn stop() : a = fault(\"x\")\nfn f() : Int = { stop(); 1 }\n")).

%% report §5.4
local_fn_forward_reference_test() ->
    %% a is generalized only after b, which it references, is checked
    ?assertEqual("the argument does not fit a: expected Int, found String",
                 refusal("fn f() = { fn a(x) = b(x); fn b(x) = x + 1; a(\"s\") }")),
    ?assertEqual("() -> Int", type_of("export fn f() = { fn a(x) = b(x); fn b(x) = x + 1; a(1) }",
                                      f)),
    %% and is polymorphic afterwards when b is
    ?assertEqual("() -> Int",
                 type_of("export fn f() = { fn a(x) = b(x); fn b(x) = x; let s = a(\"s\");"
                         " a(1) }", f)),
    %% mutual recursion between local fns
    ?assertEqual("(Int) -> Bool",
                 type_of("export fn f(n : Int) = { fn even(k) = if k == 0 then true"
                         " else odd(k - 1); fn odd(k) = if k == 0 then false else even(k - 1);"
                         " even(n) }", f)).

%% report §5.4
local_fn_used_before_let_test() ->
    %% report §5.4: a local fn is visible throughout the block but usable
    %% only after the lets it references
    ?assertEqual("local function g is used before `let k`, which it references",
                 refusal("fn f(n : Int) = { let a = g(n); let k = 2; fn g(x) = x * k; a }")),
    ?assertEqual("local function h is used before `let k`, which it references",
                 refusal("fn f(n : Int) = { fn h(x) = g(x); let a = h(n); let k = 2;"
                         " fn g(x) = x * k; a }")),
    ?assertEqual("local function g is used before `let k`, which it references",
                 refusal("fn f(n : Int) = { let a = List.map([n], g); let k = 2; fn g(x) = x * k;"
                         " a }")),
    ?assertEqual(ok, ok("fn f(n : Int) = { let k = 2; let a = g(n); fn g(x) = x * k; a }")),
    ?assertEqual(ok, ok("fn f(n : Int) = { fn g(x) = x * 2; let a = g(n); let k = 2; a + k }")),
    %% a use is of the name free where it stands: a lambda's parameter, a
    %% clause's variable and an inner block's local fn named like the local
    %% fn are other values. A regression test: each was read as a use of f
    %% before `let c`, and the block refused
    ?assertEqual(ok, ok("fn main() : Int = { let g = fn(f : Int) = f + 1; let c = 2;"
                        " fn f() : Int = c; g(f()) }")),
    ?assertEqual(ok, ok("fn main() : Int = { let a = match Some(1) { Some(f) -> f | None -> 0 };"
                        " let c = 2; fn f() : Int = c; a + f() }")),
    ?assertEqual(ok, ok("fn main() : Int = { let a = { fn f() : Int = 1; f() }; let c = 2;"
                        " fn f() : Int = c; a + f() }")),
    %% report §5.4, §11.5: the refusal stands at the statement that uses the
    %% fn, after the errors of the statements before it and before anything
    %% after it is inferred. A regression test: it was read at the
    %% definition's end, so a type error anywhere in it hid the refusal
    ?assertEqual(["local function g is used before `let k`, which it references"],
                 refusals("fn f(n : Int) = { let a = g(n); let k = 2; fn g(x) = x * k;"
                          " a <> \"s\" }")),
    ?assertEqual(["both operands of `<>` must have the same type: expected Int, found String",
                  "local function g is used before `let k`, which it references"],
                 refusals("fn f(n : Int) = { let _ = 1 <> \"s\"; let a = g(n); let k = 2;"
                          " fn g(x) = x * k; a }")).

%% report §5.4, §11.5: a local fn used before two `let`s it references,
%% directly or through another local fn, is refused naming the later, so
%% that the use moved after it builds; of two one pattern binds, the first
%% by name. A regression test: the first by name was named, `let b`, after
%% which the use was refused again for `let z`
used_before_let_names_the_latest_test() ->
    Refused = fun(Lets) ->
                  refusal_and_help("fn f() : Int = { let a = g(); " ++ Lets
                                   ++ " fn g() = h() + b; fn h() = z; a }")
              end,
    ?assertEqual({"local function g is used before `let z`, which it references",
                  "use g after `let z`"},
                 Refused("let b = 1; let z = 2;")),
    ?assertEqual({"local function g is used before `let b`, which it references",
                  "use g after `let b`"},
                 Refused("let z = 2; let b = 1;")),
    ?assertEqual({"local function g is used before `let b`, which it references",
                  "use g after `let b`"},
                 Refused("let #(z, b) = #(2, 1);")),
    ?assertEqual(ok, ok("fn f() : Int = { let b = 1; let z = 2; let a = g();"
                        " fn g() = h() + b; fn h() = z; a }")).

%% report §5.4, §3.9: a block's local fns are inferred a group at a time,
%% as a module's definitions are, the `let`s and expressions in order, and
%% each group at the latest point after the groups it names and before
%% every `let` or expression that names one of its fns, at any depth. So a
%% use outside a group reads the fn's scheme, from another fn, from a `let`
%% above the fn or below it, or from a lambda, and a fn is inferred after a
%% `let` before its first use that fixes what it reads. A regression test:
%% each fn was inferred where it stood, the fns it named below it
%% placeholders of one type, and the first seven were refused
local_fns_inferred_by_group_test() ->
    ?assertEqual("() -> #(Int, String)",
                 type_of("export fn f() = { fn both() = #(same(1), same(\"x\"));"
                         " fn same(x) = x; both() }", f)),
    ?assertEqual("() -> #(Int, String)",
                 type_of("export fn f() = { let a = same(1); let b = same(\"x\");"
                         " fn same(x) = x; #(a, b) }", f)),
    ?assertEqual("() -> #(Int, String)",
                 type_of("export fn f() = { let a = same(1); fn same(x) = x;"
                         " let b = same(\"x\"); #(a, b) }", f)),
    ?assertEqual("() -> #(#(Int, Int), #(String, Int))",
                 type_of("export fn f() = { fn both() = #(same(1), same(\"x\")); let k = 5;"
                         " fn same(x) = #(x, k); both() }", f)),
    ?assertEqual("() -> #(String, Int)",
                 type_of("export fn f() = { let g = fn(y) = #(same(y), same(1));"
                         " fn same(x) = x; g(\"s\") }", f)),
    %% a starter above the loop it spawns; the starter ended first, and the
    %% loop was refused as a function of mailbox type Never that receives
    ?assertEqual(ok, ok("fn main() : Unit = { fn starter() = spawn(fn() = loop());"
                        " fn loop() = receive { x -> loop() }; let _ = starter(); Unit }")),
    ?assertEqual("(Int) -> Int",
                 type_of("export fn outer(p) = { fn double() = p + p; let n = p + 1;"
                         " double() + n }", outer)),
    %% a `let` that names the fn before the one that fixes what it reads
    ?assertEqual({"the operand type of `+` is not determined",
                  "annotate the parameter, `p : ...`"},
                 refusal_and_help("fn outer(p) = { fn double() = p + p; let m = double();"
                                  " let n = p + 1; m + n }")),
    %% a use outside the fn's group fixes none of its types, so the fn is
    %% refused as at the top level. A regression test: the use fixed `x`,
    %% and each built
    Undetermined = {"the operand type of `+` is not determined",
                    "annotate the parameter, `x : ...`"},
    ?assertEqual(Undetermined,
                 refusal_and_help("fn twice(x) = x + x\n"
                                  "fn main() : Unit = Io.println(Io.show(twice(1)))\n")),
    ?assertEqual(Undetermined,
                 refusal_and_help("fn main() : Unit = { let a = twice(1); fn twice(x) = x + x;"
                                  " Io.println(Io.show(a)) }")),
    ?assertEqual(Undetermined,
                 refusal_and_help("fn main() : Unit = { fn go() = twice(1); fn twice(x) = x + x;"
                                  " Io.println(Io.show(go())) }")),
    %% a call within a group is at the called fn's own type
    ?assertEqual("the argument of a recursive call does not fit g at its own type:"
                 " expected Int, found String",
                 refusal("fn main() : Unit = { fn f(x) = { let _ = g(1); g(\"s\") };"
                         " fn g(y) = f(y); Io.println(Io.show(f(1))) }")),
    %% a fn's body reads the bindings in force at its declaration, wherever
    %% it is inferred
    ?assertEqual("() -> Int",
                 type_of("export fn m() = { let x = 1; fn f() = x; let x = \"s\"; f() }", m)).

%% report §5.5
bind_arrow_test() ->
    Opt = "export fn parseAndAdd(a : String, b : String) : Option(Int) = {\n"
          "    let x <- String.toInt(a);\n    let y <- String.toInt(b);\n    Some(x + y)\n}",
    ?assertEqual("(String, String) -> Option(Int)", type_of(Opt, parseAndAdd)),
    Either = "export fn positiveInt(text : String) : Either(String, Int) = {\n"
             "    let n <- Either.fromOption(String.toInt(text), \"not an integer\");\n"
             "    if n > 0 then Right(n) else Left(\"not positive\")\n}",
    ?assertEqual("(String) -> Either(String, Int)", type_of(Either, positiveInt)),
    %% inferred from the block's type when e is not yet known
    ?assertEqual("(a) -> Either(String, Int)",
                 type_of("export fn f(n) : Either(String, Int) = { let x <- g(n); Right(x + 1) }\n"
                         "fn g(n) = f(n)", f)),
    ?assertMatch("the value of `<-` must have the block's sum type: expected Either(a, Int),"
                 " found Option(Int)",
                 refusal("fn f(a : String) = { let x <- String.toInt(a); Right(x) }")),
    ?assertMatch("`<-` needs an Either or an Option, not Int",
                 refusal("fn f() = { let x <- 1; x }")).

%% report §5.5: all `<-` bindings in one block resolve to the same sum
%% type, so an Option and an Either are refused in one block, and so are
%% two Eithers whose error types differ. Written after the code
bind_arrow_one_sum_test() ->
    ?assertEqual("the value of `<-` must have the block's sum type: expected Option(Int),"
                 " found Either(String, Int)",
                 refusal("fn f(a : String) : Option(Int) = {\n    let x <- String.toInt(a);\n"
                         "    let y <- Either.fromOption(String.toInt(a), \"no\");\n"
                         "    Some(x + y)\n}\n")),
    ?assertEqual("the value of `<-` must have the block's sum type: expected Either(Int, Int),"
                 " found Either(String, Int)",
                 refusal("fn f(a : Either(Int, Int), b : Either(String, Int)) : Either(Int, Int) ="
                         " { let x <- a; let y <- b; Right(x + y) }\n")).

%% report §11.5: a callee's type in the label at its call is printed as its
%% declaration writes it, under its own variable names, and a field's in a
%% fill's label under its type's parameter names. A regression test: each
%% label printed a fresh instance, `t` as `a` and `m` as `e`
declared_names_in_labels_test() ->
    #diagnostic{labels = CallLabels} =
        diagnostic("fn g(x : Int, y : t) : t receiving m = {\n"
                   "    receive { _ -> Unit };\n    y\n}\n"
                   "fn f() : Unit receiving Int = g(\"x\", Unit)\n"),
    ?assertMatch([{_, "g : (Int, t) -> t receiving m+"}], CallLabels),
    #diagnostic{labels = FillLabels} =
        diagnostic("type Ops(s) = Ops(size : (s) -> Bool)\n"
                   "fn f() : Ops(Set(Int)) = Ops(..Set)\n"),
    ?assertMatch([{_, "Ops declares size : (s) -> Bool"}], FillLabels).

%% report §11.5, §3.5, §4.8: a deferred mismatch labels the later use that
%% fixed the operand type, beside the annotation. A regression test: the
%% found type had no visible source; it does not cover a type fixed by a
%% unification that cannot fail, as a first branch's
settled_operand_labeled_test() ->
    #diagnostic{labels = SelectionLabels} =
        diagnostic("type Point = Point(x : Int)\n"
                   "fn f(p) : String = {\n    let s : String = p.x;\n    let q : Point = p;\n"
                   "    s\n}\n"),
    ?assertMatch([{_, "declared String here"},
                  {{4, 21, _}, "this fixes the value whose x is read as Point"}],
                 SelectionLabels),
    #diagnostic{labels = OperatorLabels} =
        diagnostic("fn g(a, b) : Int = {\n    let s : String = a + b;\n    let n : Int = b;\n"
                   "    n\n}\n"),
    ?assertMatch([{_, "declared String here"}, {{3, 19, _}, "this fixes `+`'s operands as Int"}],
                 OperatorLabels).

%% report §11.5, §5.5: a `<-` whose value's sum type is known where it
%% stands is checked there, so that its error stops the block, before a
%% later statement's error hides it or a later use settles the types it
%% prints. A regression test: a later error was reported alone, and the
%% pattern's mismatch printed a type a later line had settled. It does not
%% cover a `<-` whose sum type is open, which waits for the end of the
%% definition as before
bind_arrow_checked_where_it_stands_test() ->
    ?assertEqual(["`<-` needs an Either or an Option, not Int"],
                 refusals("fn f() : Option(Int) = {\n    let x <- 1;\n"
                          "    let z : String = 2;\n    Some(x)\n}")),
    ?assertEqual(["the pattern does not fit the value inside the sum type: expected Int,"
                  " found #(c, d)"],
                 refusals("fn f(o : Option(Int)) : Option(Int) = {\n    let #(a, b) <- o;\n"
                          "    let z : String = a;\n    Some(1)\n}")).

%% report §5.5: `<-` over a value whose sum type nothing decides asks for an
%% annotation; its pattern is irrefutable, as `let`'s is, so a constructor
%% pattern is refused and a tuple accepted. A regression test: the checker
%% conformed before it was written. It does not cover an Either.
bind_arrow_open_sum_and_pattern_test() ->
    ?assertEqual({"`<-` needs to know whether the value is an Either or an Option",
                  "annotate the parameter, `x : ...`"},
                 refusal_and_help("fn g(x) = { let a <- x; x }")),
    ?assertEqual({"`<-` needs to know whether the value is an Either or an Option",
                  "annotate the value where it is bound"},
                 refusal_and_help("fn g(f) = { let a <- f(); f() }")),
    ?assertEqual("a `let` pattern must be irrefutable",
                 refusal("fn f(x : Option(Option(Int))) : Option(Int) ="
                         " { let Some(y) <- x; y }")),
    ?assertEqual(ok, ok("fn f(x : Option(#(Int, Int))) : Option(Int) ="
                        " { let #(a, b) <- x; Some(a + b) }")).

%%
%% Types and declarations
%%

%% report §4.5, §11.5: two fns of one name in a row are told they are one
%% function written as clauses, at the second with the first labeled, at the
%% top and in a block; moved from the parser's tests when the parser came to
%% read them as Appendix A does
two_clause_function_test() ->
    ?assertEqual({"a function has one clause", "write one clause whose body is a `match`"},
                 refusal_and_help("fn f(0) = 1\nfn f(n) = n")),
    ?assertEqual("a function has one clause",
                 refusal("fn g() : Int = { fn f(0) = 1; fn f(n) = n; f(1) }")),
    %% apart, they are one name declared twice
    ?assertEqual("value f is declared twice", refusal("fn f() = 1\nlet x = 2\nfn f() = 3")).

%% report §4.5, §4.2, §11.5: two fns of one name in a row whose parameters
%% are annotated with types that differ are no clauses of one `match`, and
%% are declared twice as two apart are, a member as a function, at the top
%% and in a block; with patterns, with no annotations or with the same
%% annotations they are told one function's clauses. Written with the code:
%% each was told it has one clause, whose help no `match` can follow
annotated_twice_test() ->
    Vec = "type Vec(a) = Vec(List(a))\n",
    ?assertEqual({"value Vec.+ is declared twice", undefined},
                 refusal_and_help(Vec ++ "fn Vec.+(l : Vec(Int), r : Vec(Int)) : Vec(Int) = l\n"
                                  "fn Vec.+(l : Vec(Float), r : Vec(Float)) : Vec(Float) = l\n")),
    ?assertEqual({"value f is declared twice", undefined},
                 refusal_and_help("fn f(x : Int) : Int = x\nfn f(x : String) : Int = 1\n")),
    ?assertMatch({error, [#diagnostic{span = {2, 1, _}, labels = [{{1, 1, _},
                                                                    "first declared here"}]}]},
                 check("fn f(x : Int) : Int = x\nfn f(x : String) : Int = 1\n")),
    ?assertEqual("local function f is declared twice in the block",
                 refusal("fn g() : Int = { fn f(x : Int) = x; fn f(x : String) = 1; f(1) }")),
    Clause = {"a function has one clause", "write one clause whose body is a `match`"},
    ?assertEqual(Clause, refusal_and_help("fn f(x : Int) : Int = x\nfn f(y : Int) : Int = 1\n")),
    ?assertEqual(Clause, refusal_and_help("fn f(x) = x\nfn f(y) = 1\n")),
    ?assertEqual(Clause, refusal_and_help("fn f(0 : Int) : Int = 1\nfn f(n) : Int = n\n")),
    ?assertEqual(Clause,
                 refusal_and_help(Vec ++ "fn Vec.+(l : Vec(Int), r : Vec(Int)) : Vec(Int) = l\n"
                                  "fn Vec.+(l : Vec(Int), r : Vec(Int)) : Vec(Int) = r\n")).

%% report §4.5, §4.2, §11.5: two fns of one name in a row whose counts of
%% parameters differ are no clauses of one `match`, and are declared twice
%% as two apart are, with or without annotations, a doc block or `export`
%% between, a member as a function, at the top and in a block. A
%% regression test: each was told it has one clause, whose help no `match`
%% can follow
counted_twice_test() ->
    Refused = fun(Text) ->
                      {error, [#diagnostic{code = Code, message = Message, help = Help} | _]} =
                          check(Text),
                      {Code, Message, Help}
              end,
    Twice = {'duplicate-declaration', "value f is declared twice", undefined},
    ?assertEqual(Twice, Refused("fn f(x : Int) : Int = x\nfn f(x : Int, y : Int) : Int = x + y\n")),
    ?assertMatch({error, [#diagnostic{span = {3, 1, _}, labels = [{{1, 1, _},
                                                                    "first declared here"}]}]},
                 check("fn f(x : Int) : Int = x\n/// doc of the second\n"
                       "fn f(x : Int, y : Int) : Int = x + y\n")),
    ?assertEqual(Twice, Refused("fn f(x) = x\nfn f(x, y) = x\n")),
    ?assertEqual(Twice, Refused("fn f(x : Int, y : Int) : Int = x\nexport fn f() : Int = 1\n")),
    ?assertEqual({'duplicate-declaration', "value Vec.+ is declared twice", undefined},
                 Refused("type Vec(a) = Vec(List(a))\n"
                         "fn Vec.+(l : Vec(Int), r : Vec(Int)) : Vec(Int) = l\n"
                         "fn Vec.+(l : Vec(Int)) : Vec(Int) = l\n")),
    ?assertEqual({'duplicate-declaration', "local function f is declared twice in the block",
                  undefined},
                 Refused("fn g() : Int = { fn f(x : Int) = x; fn f(x : Int, y : Int) = x + y;"
                         " f(1) }")).

%% report §11.5: of several errors in what a module declares, of one kind
%% or of two, the checker reports one, and nothing of the rest of the
%% module
one_declaration_error_test() ->
    ?assertEqual(["value f is declared twice"],
                 refusals("fn f() = 1\nlet x = 2\nfn f() = 3\n"
                          "fn g() = 1\nlet y = 2\nfn g() = 3\n")),
    ?assertEqual(["the alias A names itself"],
                 refusals("type alias A = List(A)\ntype alias B = List(B)\n"
                          "fn h() : Int = \"x\"\n")),
    ?assertEqual(["value f is declared twice"],
                 refusals("type alias A = List(A)\nfn f() = 1\nlet x = 2\nfn f() = 3\n")).

%% report §5.6, Appendix A: a constructor's empty parentheses are a call of
%% its value, which is no function where it has no fields, and two arguments
%% are one too many for a positional field; moved from the parser's tests
constructor_called_test() ->
    ?assertEqual({"empty parentheses after None",
                  "a constructor without fields is written without parentheses, `None`"},
                 refusal_and_help("fn f() : Option(Int) = None()")),
    ?assertEqual("Some takes 1 argument, not 2", refusal("fn f() : Option(Int) = Some(1, 2)")),
    ?assertEqual({"Snap has named fields", "write `Snap(a = ...)`"},
                 refusal_and_help("type Snap = Snap(a : Int)\nfn f() : Snap = Snap()")).

%% report §4.9, §4.5, §3.5: a declaration with a requirement may bind a name
%% that is one of its type variables, a parameter, a pattern's, a let's, a
%% local fn's, in a lambda too, as any declaration may; `a.compare` on a
%% local `a` is a field selection on it, as anywhere, and where no local
%% hides the variable it names the member, which no expression names. A
%% regression test, written after the code, where the binding was refused;
%% it does not cover a local that hides the variable from a lambda's body
requirement_binds_a_type_variable_name_test() ->
    ?assertEqual(ok, ok("fn f(a : a) : a needs a.compare = a")),
    ?assertEqual(ok, ok("fn f(x : a) : a needs a.compare = { let a = x; a }")),
    ?assertEqual(ok, ok("fn f(x : a) : a needs a.compare = match x { a -> a }")),
    ?assertEqual(ok, ok("fn f(x : a) : a needs a.compare = (fn(a) = a)(x)")),
    ?assertEqual(ok, ok("fn f(x : a) : a needs a.compare = { fn a() = x; a() }")),
    ?assertEqual("(a, M.R) -> Int needs a.compare",
                 type_of("export type R = R(compare : Int)\n"
                         "export fn f(x : a, r : R) : Int needs a.compare = {\n"
                         "    let a = r;\n    a.compare\n}\n", f)),
    ?assertEqual("`a.compare` names a member, which an expression reaches through `compare`",
                 refusal("fn f(x : a, y : a) : Ordering needs a.compare = a.compare(x, y)")).

%% report §4.3, §4.7: a type's parameters are distinct, a foreign type's too
type_parameters_distinct_test() ->
    ?assertEqual("type variable a appears twice among the parameters of Pair",
                 refusal("type Pair(a, a) = Pair(a)")),
    ?assertEqual("type variable a appears twice among the parameters of Stack",
                 refusal("abstract type Stack(a, a) = Stack(List(a))")),
    ?assertEqual("type variable k appears twice among the parameters of Table",
                 refusal("foreign type Table(k=, k)")),
    %% the second underlined, the first labeled: a regression test, the
    %% declaration was underlined whole
    ?assertMatch(#diagnostic{span = {1, 14, _}, labels = [{{1, 11, _}, "first written here"}]},
                 diagnostic("type Pair(a, a) = Pair(a)")).

%% report §3.5, §3.9, §4.2, §4.3; §11.5 for a type variable no parameter
%% names, whose help writes the declaration's head with it
type_declarations_test() ->
    ?assertEqual("type T is declared twice", refusal("type T = A\ntype T = B")),
    ?assertEqual("constructor A is declared twice", refusal("type T = A\ntype U = A")),
    ?assertEqual("value f is declared twice", refusal("fn f() = 1\nlet f = 2")),
    ?assertEqual({"type variable b is not a parameter of T", "`type T(a, b) = ...` declares it"},
                 refusal_and_help("type T(a) = T(b)")),
    ?assertEqual("unknown type Nope", refusal("fn f(x : Nope) = x")),
    ?assertEqual("List takes 1 type argument, not 2", refusal("fn f(x : List(Int, Int)) = x")),
    %% prelude names may be shadowed (report §4.2)
    ?assertEqual("(M.Key) -> Bool",
                 type_of("export type Key = Up | Less\nexport fn isLess(k) = match k"
                         " { Less -> true"
                         " | Up -> false }", isLess)),
    ?assertEqual("field a is declared twice",
                 refusal("type T = T(a : Int, a : Int)")).

%% report §3.1: a type whose one constructor is named as a type in scope
%% other than its own is refused at the constructor, a prelude type, one
%% the module declares, one of the session's at the prompt (§11.2), and
%% one with a field alike; a constructor named as its own type is not, nor
%% one of a type of more constructors, as §4.2 lets a module take a
%% prelude name. A regression test: `type Word = String` declared a
%% constructor `String` and was accepted.
%%
%% The help writes the two fixes, the alias and the wrapper, with the
%% declared type's head and what is written (§3.12), where what is written
%% reads as that type, its positional fields as many as the type's
%% parameters; elsewhere it renames the constructor, naming where the type
%% is declared. The four lone constructors, `type Word = String` to `type
%% Config = Map(k : String)`, are regression tests; the test does not
%% cover a type of the session whose interface the checker lacks, whose
%% constructor is renamed
constructor_named_as_type_test() ->
    Alias = fun(Held, Type) ->
                "a name for " ++ Held ++ " is written `type alias " ++ Type ++ " = " ++ Held
                    ++ "`, and a new type that holds one `type " ++ Type ++ " = " ++ Type ++ "("
                    ++ Held ++ ")`"
            end,
    Prelude = fun(Name) -> "rename the constructor; " ++ Name ++ " is the prelude's type" end,
    Refused = [{"type Word = String", "String", Alias("String", "Word")},
               {"type Names = List(String)", "List", Alias("List(String)", "Names")},
               {"type Failure = Down(String)", "Down", Prelude("Down")},
               {"type Config = Map(k : String)", "Map", Prelude("Map")},
               {"type Count = Int", "Int", Alias("Int", "Count")},
               {"type Words = List", "List", Prelude("List")},
               {"type Pairs = Option(#(Int, (Int) -> Int))", "Option",
                Alias("Option(#(Int, (Int) -> Int))", "Pairs")},
               {"type Shape = Circle(Float)\ntype Drawing = Shape(Int)", "Shape",
                "rename the constructor; Shape is a type this module declares"},
               {"type Thing = Point\nforeign type Point", "Point",
                Alias("Point", "Thing")}],
    [?assertEqual({Source, "constructor " ++ Name ++ " is named as the type " ++ Name, Help},
                  begin
                      {Message, Given} = refusal_and_help(Source),
                      {Source, Message, Given}
                  end)
     || {Source, Name, Help} <- Refused],
    ?assertMatch({error, [#diagnostic{span = {1, 13, _}}]}, check("type Word = String")),
    Built = ["type Path = Path(String)\ntype Word = Word(String)",
             "type Heading = Up | Down | Idle",
             "type Event = Tick | Down(Down)",
             "type Pair = Option(Int) | Other",
             "type Shape = Circle(Float) | String",
             "export type Command = Set(key : String, value : String) | Get(key : String)"],
    [?assertMatch({_, {ok, _, _, _}}, {Source, check(Source)}) || Source <- Built],
    {ok, _, Interface, _} = ern_typecheck:check_string(['Session1'],
                                                       "export type Shape = Circle(Float)"),
    {ok, Declarations} = ern_parser:parse_string("type Drawing = Shape(Int)"),
    Session = #{types => #{'Shape' => ['Session1', 'Shape']}},
    ?assertMatch({error, [#diagnostic{message = "constructor Shape is named as the type Shape",
                                      help = "rename the constructor; Shape is a type the"
                                             " session declares"}]},
                 ern_typecheck:check(['M'], Declarations, [Interface], Session,
                                     ern_typecheck:prelude_env())).

%% report §3.1, §3.5: a constructor of several positional fields that reads
%% as a type applied, as many fields as the type's parameters, is refused
%% as named as the type, and the help writes the alias and the wrapper
%% (§3.12); one that is no alias is refused at its first `,`, with the two
%% ways to write it, in a type of one constructor and in a type of
%% several. A regression test: `type Alias = Either(String, Int)` was told
%% only of the fields
several_positional_fields_test() ->
    ?assertEqual({"constructor Either is named as the type Either",
                  "a name for Either(String, Int) is written `type alias Alias = Either(String,"
                  " Int)`, and a new type that holds one `type Alias = Alias(Either(String,"
                  " Int))`"},
                 refusal_and_help("type Alias = Either(String, Int)")),
    ?assertMatch({error, [#diagnostic{span = {1, 21, _},
                                      message = "a constructor has exactly one positional field",
                                      help = "name the fields, `Vec(x : ..., y : ...)`, or hold"
                                             " a tuple, `Vec(#(..., ...))`"}]},
                 check("type Vec = Vec(Float, Float)")),
    ?assertEqual({"a constructor has exactly one positional field",
                  "name the fields, `Box(x : ..., y : ...)`, or hold a tuple, `Box(#(..., ...))`"},
                 refusal_and_help("type Shape = Dot | Box(Int, Int)")).

%% report §4.2, §5.4: a module declares each top-level name once, private or
%% exported, and a block each local fn name once; two adjacent ones are the
%% parser's "one clause" error (ern_parser_tests). The top-level half is a
%% regression test, written after the checker conformed; the local half
%% was fixed with it, since two local fns of one name apart in a block were
%% accepted. It does not cover a local fn and a `let` of one name.
declared_once_test() ->
    ?assertEqual("value f is declared twice", refusal("fn f() = 1\nfn g() = 3\nfn f() = 2")),
    ?assertEqual("local function g is declared twice in the block",
                 refusal("fn h() = { fn g() = 1; let x = 1; fn g() = 2; g() + x }")),
    ?assertEqual(ok, ok("fn h() = { fn g() = 1; let x = { fn g() = 2; g() }; g() + x }")).

%% report §5.4: a local fn may not take the name of a parameter or a
%% variable in scope where it is declared, nor of a `let` of its block:
%% the enclosing fn's parameter, a `let` or a pattern's variable bound
%% before it, a `let` after it in its block, a lambda's parameter. Each was
%% accepted, the checker taking the name for the fn and the emitter for
%% the variable, and the program faulted with badfun. A local fn of an
%% enclosing block, and a top-level function, are no variables.
local_fn_takes_no_variables_name_test() ->
    Scope = "local function g has the name of a variable in scope where it is declared",
    ?assertEqual(Scope, refusal("fn f(g : Int) : Int = { fn g() : Int = 1; g() }")),
    ?assertEqual(Scope, refusal("fn f() : Int = { let g = 1; fn g() : Int = 2; g() }")),
    ?assertEqual(Scope,
                 refusal("fn f(x : Int) : Int = match x { g -> { fn g() : Int = 2; g() } }")),
    ?assertEqual(Scope, refusal("fn f(p : #(Int, Int)) : Int = {"
                                " let #(a, g) = p; fn g() : Int = a; g() }")),
    ?assertEqual(Scope, refusal("fn f() : Int ="
                                " { let h = fn(g : Int) : Int = { fn g() : Int = 2; g() };"
                                " h(1) }")),
    ?assertEqual(Scope, refusal("let k = fn(g : Int) : Int = { fn g() : Int = 2; g() }")),
    ?assertEqual(Scope, refusal("fn f(g : Int) : Int = { fn h() : Int = { fn g() : Int = 1; g() };"
                                " h() }")),
    ?assertEqual("local function g has the name of a `let` of its block",
                 refusal("fn f() : Int = { fn g() : Int = 2; let g = 1; g }")),
    Diagnostic = diagnostic("fn f(g : Int) : Int = { fn g() : Int = 1; g() }"),
    ?assertEqual([{{1, 6, {1, 7}}, "g is bound here"}], Diagnostic#diagnostic.labels),
    ?assertEqual("rename the function or the variable", Diagnostic#diagnostic.help),
    ?assertEqual(ok, ok("fn g() : Int = 1\nfn f() : Int = { fn g() : Int = 2; g() }")),
    ?assertEqual(ok, ok("fn f() : Int ="
                        " { let x = { let g = 1; g }; fn g() : Int = 2; g() + x }")),
    ?assertEqual(ok, ok("fn f(x : Int) : Int = { fn g(g : Int) : Int = g; g(x) }")).

%% report §3.9
annotations_are_rigid_test() ->
    ?assertEqual("the body does not have the declared result type: expected a, found Int",
                 refusal("fn f(x : a) : a = 1")),
    ?assertEqual("the body does not have the declared result type: expected a, found b",
                 refusal("fn f(x : a, y : b) : a = y")),
    ?assertEqual("(a) -> a", type_of("export fn id(x : a) : a = x", id)),
    ?assertMatch("the body does not have the declared result type: " ++ _,
                 refusal("fn f(x : Int) : String = x")).

%% report §3.9: a local fn's signature shares the enclosing signature's
%% variables, rigid there; a variable named only in it is the local fn's
%% own, rigid and generalized with it. The local fn's `a` was its own, so
%% `inner(1)` was accepted where the enclosing `a` is not Int.
local_fn_signature_shares_variables_test() ->
    ?assertEqual("(a) -> a",
                 type_of("export fn outer(x : a) : a = { fn inner(y : a) : a = y; inner(x) }",
                         outer)),
    ?assertEqual("the argument does not fit inner: expected a, found Int",
                 refusal("fn outer(x : a) : a = { fn inner(y : a) : a = y; inner(1) }")),
    ?assertEqual("the argument does not fit inner: expected a, found Int",
                 refusal("fn outer(x : a) : Int = { fn inner(y : a) : a = y; inner(1) }")),
    ?assertEqual("(a) -> a",
                 type_of("export fn outer(x : a) : a ="
                         " { fn id(y : b) : b = y; let _ = id(1); id(x) }", outer)),
    ?assertEqual("the body does not have the declared result type: expected b, found a",
                 refusal("fn outer(x : a) : a = { fn g(y : b) : b = x; x }")),
    ?assertEqual("the body does not have the declared result type: expected b, found Int",
                 refusal("fn outer(x : a) : a = { fn g(y : b) : b = 1; x }")).

%% report §5.2, §11.5: a function applied to itself is refused at the call,
%% whose rule the message names
self_application_test() ->
    ?assertEqual({"the call of g: a type that would contain itself (a against (a) -> b)",
                  undefined},
                 refusal_and_help("fn f(g) = g(g)")).

%% report §3.9: polymorphic recursion is refused, even under a full
%% signature, the message naming the rule and §11.5's help line the fix, a
%% second function, at a top-level and a local definition's recursive call
%% alike, and at no other call. A regression test: the checker conformed
%% before it was written; the help line is its own.
%% polymorphic_recursion_through_a_group_test covers a mutually recursive
%% group.
polymorphic_recursion_is_refused_test() ->
    Help = "declare a second function for the call at another type",
    %% report §11.5: at the recursive call's argument, as any call is;
    %% §3.9's rule for a recursive group refuses the type that once
    %% exercised this, so a list does
    ?assertEqual({"the argument of a recursive call does not fit depth at its own type:"
                  " a type that would contain itself (a against List(a))", Help},
                 refusal_and_help("fn depth(x : a) : Int = 1 + depth([x])")),
    ?assertEqual({"the argument of a recursive call does not fit both at its own type:"
                  " expected a, found Bool", Help},
                 refusal_and_help("fn f() : Int = {\n"
                                  "    fn both(x : a, n : Int) : Int ="
                                  " if n == 0 then 0 else both(true, n - 1);\n"
                                  "    both(1, 1)\n}")),
    ?assertEqual({"the argument does not fit g: expected Int, found Bool", undefined},
                 refusal_and_help("fn twice(g, n : Int) = { let _ = g(n); g(true) }")).

%% report §3.9: a group of definitions that name one another is inferred
%% together, each call within it at the called definition's own type, so a
%% call of a member at another type is refused as polymorphic recursion, at
%% the top level and in a block, under signatures too; once inferred the
%% group is generalized, and a definition that names none of its callers
%% is generalized before them and serves two types
polymorphic_recursion_through_a_group_test() ->
    Refused = "the argument of a recursive call does not fit b at its own type: expected Int,"
              " found Bool",
    Group = "fn a(x) = { let _ = b(1); b(true) }\nfn b(y) = { let _ = a(y); y }\n",
    ?assertEqual(Refused, refusal(Group)),
    ?assertEqual(Refused, refusal("fn f() : Int = {\n    fn a(x) = { let _ = b(1); b(true) };\n"
                                  "    fn b(y) = { let _ = a(y); y };\n    0\n}\n")),
    ?assertEqual(Refused, refusal("fn a(x : t) : Int = b(1) + b(true)\n"
                                  "fn b(y : u) : Int = a(y)\n")),
    ?assertEqual(ok, ok("fn a(x) = { let _ = b(1); b(true) }\nfn b(y) = y\n")),
    ?assertEqual("() -> #(Int, String)",
                 type_of("fn a(x) = b(x)\nfn b(y) = if true then y else a(y)\n"
                         "export fn c() = #(a(1), a(\"s\"))\n", c)).

%% report §3.9, §4.6: a signature's type variables reach a block `let`'s
%% annotation, `=` and `<-` alike, and stay rigid there; a variable named
%% only in a block `let` means every type, which a binding that is not
%% generalized cannot hold; a `let` of a lambda is generalized, and its
%% lambda's variables are rigid and reach the lambda's body. A regression
%% test; it does not cover a local `fn`'s own signature, which starts a
%% definition of its own.
block_let_annotation_variables_test() ->
    ?assertEqual("the value does not have the declared type: expected a, found Int",
                 refusal("fn f(x : a) : Int = { let y : a = 1; y }")),
    ?assertEqual("the pattern does not fit the value inside the sum type: expected Int, found a",
                 refusal("fn f(x : Option(a), n : Int) : Option(Int) ="
                         " { let y : a <- Some(n); Some(y) }")),
    ?assertEqual("(a) -> a", type_of("export fn f(x : a) : a = { let y : a = x; y }", f)),
    ?assertEqual("type variable a in the annotation means every type, and a `let` in a block"
                 " is generalized only over a lambda",
                 refusal("fn f(x : Int) : Int = { let y : a = x; y }")),
    %% the lambda's own b is rigid, and the one the inner `let` names
    ?assertEqual(ok, ok("fn f(x : Int) : Int ="
                        " { let g = fn(y : b) : b = { let z : b = y; z }; g(x) }")),
    ?assertEqual("the value does not have the declared type: expected b, found String",
                 refusal("fn f(x : Int) : Int ="
                         " { let g = fn(y : b) : b = { let z : b = \"s\"; z }; g(x) }")).

%% report §3.4
receiving_binds_to_the_nearest_arrow_test() ->
    ?assertEqual("(Int) -> (Int) -> Int receiving Never",
                 type_of("export fn f(a : Int) : (Int) -> Int receiving Never = fn(b) = a + b", f)),
    ?assertEqual("(Int) -> ((Int) -> Int) receiving Never",
                 type_of("export fn f(a : Int) : ((Int) -> Int) receiving Never = fn(b) = a + b",
                         f)).

%% report §5.9: the alternatives of a clause bind the same variables at the
%% same types, and coverage counts each alternative
or_pattern_test() ->
    Shape = "export type Shape = Circle(Int) | Square(Int) | Dot\n",
    ?assertEqual("(M.Shape) -> Int",
                 type_of(Shape ++ "export fn area(s : Shape) = match s {"
                         " Circle(n) or Square(n) -> n | Dot -> 0 }", area)),
    ?assertEqual("the alternatives of a clause bind different variables: n is bound by the"
                 " first alternative and not by this one",
                 refusal(Shape ++ "fn f(s : Shape) ="
                         " match s { Circle(n) or Dot -> n | Square(_) -> 0 }")),
    ?assertEqual("the alternatives of a clause bind different variables: m is bound by this"
                 " alternative and not by the first",
                 refusal(Shape ++ "fn f(s : Shape) ="
                         " match s { Dot or Square(m) -> 1 | Circle(_) -> 0 }")),
    [TypeError | _] =
        refusals("fn f(e : Either(Int, String)) = match e { Left(x) or Right(x) -> 1 }"),
    ?assertMatch({match, _}, re:run(TypeError, "the alternatives must bind x at one type")),
    ?assertEqual(ok, ok("fn f(e : Either(Int, Int)) = match e { Left(n) or Right(n) -> n }")),
    [Cover | _] = refusals("fn f(o : Option(Int)) = match o { Some(1) or Some(2) -> 1 }"),
    ?assertMatch({match, _}, re:run(Cover, "^match on Option")).

%% report §5.9, §5.10: `or` stands between a clause's whole patterns and
%% `as` names what one of them matches, so each alternative names the value
%% itself, which the refusal's help says. A regression test, written when
%% §5.10 was made to agree with Appendix A
as_in_each_alternative_test() ->
    ?assertEqual(ok, ok("fn f(o : Option(Int)) : Option(Int) ="
                        " match o { Some(1) as x or Some(2) as x -> x | _ -> None }")),
    {error, [#diagnostic{message = Message, help = Help} | _]} =
        check("fn f(o : Option(Int)) : Option(Int) ="
              " match o { Some(1) or Some(2) as x -> x | _ -> None }"),
    ?assertEqual("the alternatives of a clause bind different variables: x is bound by this"
                 " alternative and not by the first", Message),
    ?assertEqual("bind each name in every alternative, as `Some(1) as x or Some(2) as x`", Help).

%% report §8.5
let_cycle_test() ->
    ?assertEqual("the initializer of a depends on itself, through b",
                 refusal("let a : Int = b\nlet b : Int = a")),
    ?assertEqual("the initializer of a depends on itself, through f",
                 refusal("let a : Int = f()\nfn f() : Int = a")),
    ?assertEqual("the initializer of a depends on itself", refusal("let a : Int = a")),
    ?assertEqual(ok, ok("let a : Int = b + 1\nlet b : Int = 1")),
    %% through an operator's member (report §4.8)
    ?assertEqual("the initializer of x depends on itself, through Vec.+, y",
                 refusal("export type Vec = Vec(Int)\nlet x = Vec(1) + Vec(2)\nlet y = x\n"
                         "export fn Vec.+(Vec(a), Vec(b)) : Vec ="
                         " { let Vec(c) = y; Vec(a + b + c) }")),
    %% two independent cycles are two errors
    ?assertEqual(["the initializer of a depends on itself",
                  "the initializer of b depends on itself"],
                 refusals("let a : Int = a\nlet b : Int = b")).

%% report §8.5: a binding depends on what every function it names depends
%% on, called or not, and a lambda's body is part of its initializer. A
%% regression test: the checker conformed before it was written.
let_cycle_through_a_named_function_test() ->
    ?assertEqual("the initializer of handlers depends on itself, through f",
                 refusal("let handlers = [f]\nfn f() : Int = List.size(handlers)\n")),
    ?assertEqual(["the initializer of a depends on itself"], refusals("let a = fn() = a\n")),
    ?assertEqual(["the initializer of a depends on itself"],
                 refusals("let a : () -> Int = fn() : Int = a()\n")).

%% report §5: a block's `let` whose initializer names a name its own
%% pattern binds, with no earlier binding of the name in scope, depends on
%% itself, reported as a top-level `let`'s is (§8.5), its whole `let` the
%% span; one an earlier binding answers sees that binding. A regression
%% test: the use was an unknown name; it does not cover a use inside a
%% local `fn`'s body that names the `let`, nor a doc example's help
block_let_depends_on_itself_test() ->
    {error, [#diagnostic{message = Message, help = Help, span = Span}]} =
        check("export fn main() : Unit = {\n    let c = fn() = c;\n    Unit\n}\n"),
    ?assertEqual("the initializer of c depends on itself", Message),
    ?assertEqual("a recursive function is declared with `fn c(...) = ...`", Help),
    ?assertEqual({2, 5, {2, 21}}, Span),
    ?assertEqual(["the initializer of a depends on itself"],
                 refusals("fn f() = {\n    let #(a, b) = #(fn() = a, 1);\n    b\n}\n")),
    ?assertEqual(["the initializer of g depends on itself"],
                 refusals("fn f() : Option(Int) = {\n    let g <- Some(fn() = g);\n"
                          "    Some(1)\n}\n")),
    ?assertEqual(["the initializer of h depends on itself"],
                 refusals("fn f() = {\n    let h : () -> Int = fn() = h();\n    h()\n}\n")),
    ?assertEqual(ok, ok("fn f() : Int = {\n    let x = 1;\n    let x = x + 1;\n    x\n}\n")).

%% report §11.5: a declaration whose check failed is used at the type its
%% signature states, so that no error at a use follows from its own. A
%% regression test: `Io.show` of its result was refused as not known whole;
%% it does not cover a signature itself in error
failed_declaration_keeps_its_signature_test() ->
    ?assertEqual(["OrderedSet.fromList needs a.compare, which unique does not declare"],
                 refusals("fn unique(list : List(a)) : List(a) =\n"
                          "    OrderedSet.toList(OrderedSet.fromList(list))\n"
                          "fn f() : String = Io.show(unique([\"b\", \"a\"]))\n")).

%% report §11.5: a use of a definition whose signature a use of a failed
%% definition left open draws no error of its own from it, a definition
%% one step further among them; the failed definition's error stands
%% alone. A regression test: `outer(...)` was refused as never returning,
%% written with the fix
open_through_a_failed_use_test() ->
    Inner = "fn inner(list) =\n    List.reverse(Io.debug(list))\n",
    Refused = ["Io.debug needs List(a).show, and Io.show writes a type known whole, or a"
               " requirement's type variable"],
    ?assertEqual(Refused, refusals(Inner ++ "fn outer(list) =\n    inner(list)\n"
                                   "export fn main() : Unit =\n"
                                   "    Io.println(Io.show(outer([3, 1, 2])))\n")),
    ?assertEqual(Refused, refusals(Inner ++ "fn middle(list) = inner(list)\n"
                                   "fn outer(list) = middle(list)\n"
                                   "export fn main() : Unit = Io.println(Io.show(outer([1])))\n")).

%% report §3.9, §11.5: an unannotated fn's body is checked against the
%% result type its uses gave it, a group member's, a local one's among them,
%% or the body's own recursive one, and a body that disagrees is a mismatch;
%% a use outside the fn's group reads its scheme (§5.4), and the use is the
%% mismatch. A regression test: each crashed the checker, which took the
%% result type for a fresh variable
unannotated_result_fixed_by_use_test() ->
    Rule = "the body does not have the result type ",
    ?assertEqual(Rule ++ "h's uses give it: expected Int, found String",
                 refusal("fn main() : Int = {\n    fn g() = h() + 1;\n"
                         "    fn h() = { let _ = g(); \"a\" };\n    g()\n}\n")),
    ?assertEqual("both operands of `+` must have the same type: expected String, found Int",
                 refusal("fn main() : Int = {\n    let x = h() + 1;\n    fn h() = \"a\";\n"
                         "    x\n}\n")),
    %% in a group, whichever member is checked first fixes the type the
    %% other is refused against
    Group = refusal("fn g(n : Int) = f(n) + 1\n"
                    "fn f(n : Int) =\n"
                    "    if n == 0 then \"a\" else { let _ = g(n - 1); \"b\" }\n"),
    ?assert(lists:member(Group, [Rule ++ "f's uses give it: expected Int, found String",
                                 "both operands of `+` must have the same type: expected String,"
                                 " found Int"])),
    ?assertEqual(Rule ++ "f's uses give it: a type that would contain itself"
                 " (a against List(a))",
                 refusal("fn f() = [f()]\n")).

%% report §5.11, §8.5: a size expression names an earlier segment's
%% variable, which no top-level `let` of the same name is. A regression
%% test: the name was taken for the let's, and a false cycle refused
size_names_no_let_test() ->
    ?assertEqual(ok, ok("let n : Int = parse(<<2, 7, 8>>)\n"
                        "fn parse(bytes : Bytes) : Int =\n"
                        "    match bytes {\n"
                        "        <<n, body:size(n)-bytes>> -> Bytes.size(body)\n"
                        "      | _ -> 0\n"
                        "    }\n")).

%% report §11.5: an unnamed variable past `z` is named `a1`, `b1`, ...,
%% avoiding a name an annotation took. A regression test: the 26th was
%% named `a1` beside the annotation's own
variable_names_past_z_test() ->
    Params = string:join(["x : a1" | ["y" ++ integer_to_list(N) || N <- lists:seq(1, 26)]],
                         ", "),
    Printed = type_of("export fn f(" ++ Params ++ ") : a1 = x\n", f),
    ?assertMatch({match, _}, re:run(Printed, ", z, b1\\) -> a1$")).

%% report §11.5, §4.8: of the operators whose operand type nothing fixes,
%% the first in the source is reported, after a selection a later use
%% resolved. A regression test: the second was named
unresolved_operator_first_test() ->
    #diagnostic{span = Span} =
        diagnostic("type Point = Point(x : Int, y : Int)\n"
                   "fn f(p, a, b, c, d) = {\n    let s = p.x;\n    let u = a + b;\n"
                   "    let v = c + d;\n    let q : Point = p;\n    Unit\n}\n"),
    ?assertMatch({4, 13, _}, Span).

%% report §11.1, §2.3: a member whose Erlang name passes the host's 255
%% characters is refused, a foreign member and a derived `compare` among
%% them, with the type's name that fits; so is a foreign fn's
%% implementation whose module or function name passes it; a type name of
%% §2.3's length is otherwise taken. A regression test: the emitter
%% crashed making the name, and the checker making a foreign fn's; and
%% the message named no member, the caret under `derives compare` alone
%% showing which
host_name_limit_test() ->
    Long = "T" ++ lists:duplicate(254, $a),
    Refused = fun(Kind, Length) ->
                  "the Erlang name of the " ++ Kind ++ ", its type's name and its own joined by"
                      " `.`, is " ++ integer_to_list(Length)
                      ++ " characters long, and the host's names are at most 255"
              end,
    ?assertEqual({Refused("derived member compare", 263),
                  "shorten the type's name to at most 247 characters"},
                 refusal_and_help("type " ++ Long ++ " = A(Int) derives compare\n")),
    ?assertEqual({Refused("member +", 257), "shorten the type's name to at most 253 characters"},
                 refusal_and_help("type " ++ Long ++ " = A(Int)\n"
                                  "fn " ++ Long ++ ".+(x : " ++ Long ++ ", y : " ++ Long
                                  ++ ") : " ++ Long ++ " = x\n")),
    ?assertEqual(Refused("member compare", 263),
                 refusal("type " ++ Long ++ " = A(Int)\n"
                         "foreign fn " ++ Long ++ ".compare(x : " ++ Long ++ ", y : " ++ Long
                         ++ ") : Ordering = \"erlang:max/2\"\n")),
    LongName = lists:duplicate(256, $m),
    ?assertEqual("the implementation's module name is 256 characters long, and the host's names"
                 " are at most 255",
                 refusal("foreign fn f(x : Int) : Int = \"" ++ LongName ++ ":g/1\"\n")),
    ?assertEqual("the implementation's function name is 256 characters long, and the host's"
                 " names are at most 255",
                 refusal("foreign fn f(x : Int) : Int = \"m:" ++ LongName ++ "/1\"\n")),
    ?assertEqual(ok, ok("type " ++ Long ++ " = A(Int)\n")).

%% report §6.3, §4.8: a `receive` guard's ordering is checked once its
%% operand type is known, a later use fixing it as well as an earlier one.
%% A regression test: it was refused before a later `send` fixed it
guard_order_fixed_later_test() ->
    ?assertEqual(ok, ok("fn g() = {\n    let me = self();\n"
                        "    receive { #(x, y) when x < y -> Unit };\n"
                        "    send(me, #(1, 2))\n}\n")),
    ?assertEqual("a `receive` guard orders only Int, Float, String, Char, and Bool, not Money",
                 refusal("type Money = Money(Int)\n"
                         "fn Money.compare(a : Money, b : Money) : Ordering = Equal\n"
                         "fn g() = {\n    let me = self();\n"
                         "    receive { #(x, y) when x < y -> Unit };\n"
                         "    send(me, #(Money(1), Money(2)))\n}\n")).

%% report §6.3, §4.9: a `receive` guard that orders a type variable of the
%% signature orders a type the runtime may not order, under a requirement
%% that names its compare as without one, and is refused as §6.3 refuses
%% another type. A regression test: it was told that the operand type of
%% `<` is not determined, with a help to add a `receiving` already written
%% or to annotate a parameter already annotated
guard_order_of_a_signature_variable_test() ->
    Refusal = {"a `receive` guard orders only Int, Float, String, Char, and Bool, not a",
               "receive the message and `match` it"},
    ?assertEqual(Refusal,
                 refusal_and_help("fn smaller(x : a) : Bool receiving a needs a.compare =\n"
                                  "    receive { y when y < x -> true | _ -> false }\n")),
    ?assertEqual(Refusal,
                 refusal_and_help("fn smaller(x : a) : Bool receiving a =\n"
                                  "    receive { y when y < x -> true | _ -> false }\n")),
    ?assertEqual(Refusal,
                 refusal_and_help("type Box(a) = Box(item : a)\n"
                                  "fn f(n : a) : Int receiving Box(a) needs a.compare =\n"
                                  "    receive { b when b.item < n -> 1 }\n")).

%% report §8.5, §11.5: a let whose initializer uses it at another type than
%% its own is refused for the cycle alone, the mismatch following from it.
%% A regression test; it does not cover a mismatch at a
%% use of the let inside a function of its cycle, which is reported there
let_named_by_itself_one_error_test() ->
    ?assertEqual(["the initializer of f depends on itself"],
                 refusals("let f = fn(x) = if x then f(1) else 2\n")).

%% report §8.5, §11.5: a cycle through a function says that the function
%% reads the value when called and that a `fn` builds it when asked; one
%% through lets alone has no help. A regression test, written with the
%% help; it does not cover a cycle through a function of another module,
%% which a module cycle refuses first (§4.2)
let_cycle_help_test() ->
    {error, [#diagnostic{help = Help} | _]} =
        check("let handlers = [f]\nfn f() : Int = List.size(handlers)\n"),
    ?assertEqual("f reads handlers when it is called; a `fn handlers() = ...` builds the"
                 " value when it is asked for", Help),
    {error, [#diagnostic{help = None} | _]} = check("let a : Int = b\nlet b : Int = a\n"),
    ?assertEqual(undefined, None),
    %% the function the help names is the one that reads the value, the last
    %% on the cycle, which is listed in its order; a lambda on a longer cycle
    %% is a recursive function still; and a member let is named with its
    %% type. A regression test: the help named the first function, the
    %% cycle was listed sorted, a lambda was told to take no parameters, and
    %% a member was named bare
    {error, [#diagnostic{message = Order, help = Reads} | _]} =
        check("let a : Int = g()\nfn g() : Int = f()\nfn f() : Int = a\n"),
    ?assertEqual("the initializer of a depends on itself, through g, f", Order),
    ?assertEqual("f reads a when it is called; a `fn a() = ...` builds the value when it is"
                 " asked for", Reads),
    {error, [#diagnostic{help = Lambda} | _]} =
        check("let h = fn(n : Int) : Int = g(n)\nfn g(n : Int) : Int = h(n)\n"),
    ?assertEqual("a recursive function is declared with `fn h(...) = ...`", Lambda).

%% report §4.6
toplevel_let_test() ->
    ?assertEqual("Int", type_of("export let port : Int = 8080", port)),
    ?assertEqual("List(a)", type_of("export let empty = []", empty)),
    ?assertEqual("the value does not have the declared type: expected Float, found Int",
                 refusal("let pi : Float = 3")),
    %% report §4.6, §6.8: an initializer is a body of mailbox type Never,
    %% which may print, spawn and send, and receives no message
    ?assertEqual("Unit", type_of("export let x = Io.println(\"a\")", x)),
    ?assertEqual("Address(Int)",
                 type_of("export let s : Address(Int) =\n"
                         "    spawn(fn() : Unit receiving Int = receive { n -> Unit })", s)),
    ?assertEqual("a top-level initializer runs with mailbox Never and cannot receive",
                 refusal("let x = receive { n -> n }")),
    %% report §3.9, §4.6: one whose initializer is a call has the type the
    %% call gives, generalized where that type is data, so a variable left
    %% in a type that holds an address is an error, where a value generalizes
    ?assertEqual({"the type of s, Address(Option(a)), is not determined, and a top-level"
                  " `let` whose initializer is no value is not generalized where its type holds"
                  " an address", "annotate it, `let s : Address(Option(...)) = ...`"},
                 refusal_and_help("fn hold(value : a) : Unit receiving a ="
                                  " receive { next -> hold(next) }\n"
                                  "export let s = spawn(fn() = hold(None))")),
    ?assertEqual("List(a)", type_of("export let empty = List.reverse([])", empty)),
    ?assertEqual("List(Int)", type_of("export let some = List.reverse([1])", some)),
    %% a constructor applied to values, a tuple and a list of them are values
    ?assertEqual("Option(List(a))", type_of("export let none = Some([])", none)),
    ?assertEqual("#(List(a), Option(b))", type_of("export let pair = #([], None)", pair)),
    ?assertEqual("List(Option(a))", type_of("export let nones = [None, None]", nones)).

%% report §3.9, §4.6: an initializer that is or holds a call whose type
%% holds an address is not generalized, a spawn through a helper that calls
%% what it is given, through a function a call returns, and through a
%% function passed by name among them; a lambda it builds and does not call
%% is generalized. Regression tests, written with the type system's
%% argument, which rests on them: a process generalized over its mailbox
%% type would answer one caller with another's value. Kept for the value
%% restriction
initializer_call_not_generalized_test() ->
    Cell = "type Cell(a) = Put(a) | Get(reply : Reply(a))\n"
           "fn cell(v : a) : Unit receiving Cell(a) = receive {\n"
           "    Put(x) -> cell(x)\n  | Get(reply = r) -> { answer(r, v); cell(v) } }\n"
           "fn apply(f) = f()\n"
           "fn make() = fn() = spawn(fn() = cell(None))\n"
           "fn start() = spawn(fn() = cell(None))\n",
    Refused = "the type of shared, Address(Cell(Option(a))), is not determined, and a"
              " top-level `let` whose initializer is no value is not generalized where its type"
              " holds an address",
    ?assertEqual(Refused, refusal(Cell ++ "let shared = spawn(fn() = cell(None))")),
    ?assertEqual(Refused, refusal(Cell ++ "let shared = apply(fn() = spawn(fn() = cell(None)))")),
    ?assertEqual(Refused, refusal(Cell ++ "let shared = make()()")),
    ?assertEqual(Refused, refusal(Cell ++ "let shared = apply(start)")),
    ?assertEqual("() -> Address(a) receiving a", type_of("export let me = fn() = self()", me)).

%% report §3.9, §4.6: a binding is generalized over the variables no name
%% around it holds, so a block's lambda keeps the variable of a name it
%% captures and generalizes its own parameter's; a block `let` of a name
%% is not generalized, and a top-level one, whose initializer is a value,
%% is. A top-level `let` of a call closes an open effect to none, and a
%% `fn` with the same body keeps its variable, §4.6's `makeApplier`
generalization_by_the_value_rule_test() ->
    ?assertEqual("the value does not have the declared type: expected String, found Int",
                 refusal("fn f(x) = {\n    let g = fn() = x;\n    let a : Int = g();\n"
                         "    let b : String = g();\n    Unit\n}\n")),
    ?assertEqual(ok, ok("fn f(x) = {\n    let g = fn(y) = #(x, y);\n    let _ = g(1);\n"
                        "    let _ = g(\"a\");\n    Unit\n}\n")),
    ?assertEqual("the argument does not fit m: expected Int, found String",
                 refusal("fn f() = { let k = fn(x) = x; let m = k; #(m(1), m(\"s\")) }\n")),
    Alias = "fn id(x) = x\nexport let alias = id\n",
    ?assertEqual("(a) -> a", type_of(Alias, alias)),
    ?assertEqual("() -> #(Int, String)",
                 type_of(Alias ++ "export fn c() = #(alias(1), alias(\"s\"))\n", c)),
    Applier = "fn makeApplier() = fn(f) = f() + 1\n",
    ?assertEqual("(() -> Int) -> Int", type_of(Applier ++ "export let h = makeApplier()\n", h)),
    ?assertEqual("() -> (() -> Int receiving e) -> Int receiving e",
                 type_of(Applier ++ "export fn h2() = makeApplier()\n", h2)),
    ?assertEqual("the argument does not fit h: expected () -> Int, found () -> a receiving a (a"
                 " function that receives nothing and one that receives do not match)",
                 refusal(Applier ++ "let h = makeApplier()\n"
                                    "fn g() : Int receiving Int = h(fn() = receive { n -> n })\n")).

%% report §4.6: a negated number literal is a value, so a top-level `let`
%% that holds one beside a lambda is generalized as with the literal alone:
%% its function is used at Int and at String, a type whose constructor
%% holds a function keeps its variable, and the lambda's effect variable is
%% the caller's mailbox type. An Int's, a Float's and a hexadecimal one's
%% are values, and so is one in parentheses, around the literal or the
%% negation. A negated name, a constant's among them, a negated negation,
%% `!` and an arithmetic operator stay no value
negated_number_literal_is_a_value_test() ->
    Used = fun(Negated) ->
               "let t = #(fn(x) = x, " ++ Negated ++ ")\nfn first(#(f, _)) = f\n"
               "fn u() = #(first(t)(1), first(t)(\"s\"))\n"
           end,
    [?assertEqual({Negated, ok}, {Negated, ok(Used(Negated))})
     || Negated <- ["1", "-1", "-1.5", "-0x10", "-(1)", "(-1)"]],
    ?assertEqual("#((a) -> a, Int)", type_of("export let t = #(fn(x) = x, -1)\n", t)),
    Holds = "export type T(a) = A | B((a) -> a)\n",
    ?assertEqual("#(Int, M.T(a))", type_of(Holds ++ "export let pos = #(1, A)\n", pos)),
    ?assertEqual("#(Int, M.T(a))", type_of(Holds ++ "export let neg = #(-1, A)\n", neg)),
    Asked = fun(Literal) ->
                "fn ask() : Int receiving Int = receive { n -> n }\nfn second(#(_, f)) = f\n"
                "let pair = #(" ++ Literal ++ ", fn(f) = f() + 1)\n"
                "fn via() : Int receiving Int = second(pair)(ask)\n"
            end,
    ?assertEqual(ok, ok(Asked("1"))),
    ?assertEqual(ok, ok(Asked("-1"))),
    Refused = fun(Type) ->
                  "the type of t, #((a) -> a, " ++ Type ++ "), is not determined, and a top-level"
                  " `let` whose initializer is no value is not generalized where its type holds"
                  " a function"
              end,
    [?assertEqual({Initializer, Refused(Type)},
                  {Initializer, refusal("let one = 1\nlet t = #(fn(x) = x, " ++ Initializer
                                        ++ ")\n")})
     || {Initializer, Type} <- [{"-one", "Int"}, {"-(-1)", "Int"}, {"!true", "Bool"},
                                {"2 * 60", "Int"}]].

%% report §6.8, §6.2, §8.1, §11.5: a `receive` whose mailbox type the
%% definition's end makes Never is refused at the receive, as one in a body
%% declared `receiving Never` is: in a spawned function whose mailbox
%% nothing fixed, and in the entry point whose mailbox type is a variable;
%% a spawned function and an entry point that sleep, which
%% receive nothing, a spawned function its patterns give a type, a generic
%% function spawned at Never, which waits for a deadlock (§8.6), and an
%% entry point a send gives its type stand. A regression test, written
%% after the code, where both programs compiled and the first waited for
%% good, the second for a deadlock; it does not cover a compute, whose
%% function is read the same way.
%%
%% A `receive` whose mailbox type became Never as the body was inferred,
%% from the type a parameter expects or an annotation, which the end does
%% not make so, is refused as one at Never is, naming no spawned function:
%% a regression test, where it was named one, written after the code
pattern_receive_at_never_test() ->
    Refused = fun(What) ->
                  {What ++ " runs with mailbox Never and cannot receive",
                   "the wait can never end, since nothing has the type Never; give the mailbox"
                   " the messages' type, in a pattern or with `receiving`"}
              end,
    ?assertEqual(Refused("a spawned function"),
                 refusal_and_help("export fn main() : Unit = {\n"
                                  "    let p = spawn(fn() = receive { x -> Unit });\n"
                                  "    Unit\n}\n")),
    ?assertMatch({error, [#diagnostic{span = {2, 26, {2, 47}}, labels = []}]},
                 check("export fn main() : Unit = {\n"
                       "    let p = spawn(fn() = receive { x -> Unit });\n"
                       "    Unit\n}\n")),
    %% report §6.8, §11.5: what gave a lambda mailbox Never is labeled where
    %% the lambda stands, and the help is the wait for a time alone
    AtNever = "a function with mailbox Never cannot receive",
    Wait = "to wait a time, write `Clock.sleep(ms)`",
    ?assertMatch(#diagnostic{message = AtNever, span = {2, 33, _}, help = Wait,
                             labels = [{{2, 24, _}, "h : (() -> Unit receiving Never) -> Unit"}]},
                 diagnostic("fn h(f : () -> Unit receiving Never) : Unit = { let _ = f; Unit }\n"
                            "export fn g() : Unit = h(fn() = receive { x -> Unit })\n")),
    ?assertEqual({AtNever, Wait},
                 refusal_and_help("export fn f() : Unit = {\n"
                                  "    let p : Address(Never) = spawn(fn() = receive"
                                  " { x -> Unit });\n"
                                  "    Unit\n}\n")),
    ?assertEqual(Refused("main"),
                 refusal_and_help("export fn main() = receive { x -> Io.println(\"got\") }\n")),
    ?assertEqual(Refused("main"),
                 refusal_and_help("export fn main() : Unit receiving m ="
                                  " receive { _ -> Unit }\n")),
    ?assertEqual(ok, ok("export fn main() : Unit = {\n"
                        "    let p = spawn(fn() = Clock.sleep(5));\n"
                        "    Unit\n}\n")),
    ?assertEqual(ok, ok("export fn main() = Clock.sleep(5)\n")),
    ?assertEqual(ok, ok("fn f() = receive { x -> Unit }\n"
                        "export fn main() : Unit = { let _ = spawn(f); Unit }\n")),
    ?assertEqual(ok, ok("export fn main() : Unit = {\n"
                        "    let p = spawn(fn() = receive { n -> Io.println(Int.toString(n)) });\n"
                        "    send(p, 1)\n}\n")),
    ?assertEqual(ok, ok("export fn main() = {\n    let me = self();\n"
                        "    let _ = spawn(fn() = send(me, 1));\n"
                        "    receive { x -> Unit }\n}\n")).

%% report Appendix E.21, E.24, §6.2, §6.8: the function `Process.run` runs,
%% and so the one `Test.faults` runs, has the mailbox type a spawned
%% function has, Never where nothing fixed it by the end of the definition
%% the call is written in, so a `receive` with a pattern clause in it is
%% refused as a spawned function's is, the message naming the function it
%% is, and the address `self()` answers in it is an `Address(Never)`.
%%
%% One a send to `self()` fixes, one an annotation fixes through the value
%% the function returns, one a parameter's type holds, and one that is the
%% definition's own mailbox type keep, whose `receive` stands, and a
%% function that receives nothing runs at Never. The program of the first
%% refusal compiled, and deadlocked when run
run_mailbox_is_never_test() ->
    Refused = fun(What) ->
                  {What ++ " runs with mailbox Never and cannot receive",
                   "the wait can never end, since nothing has the type Never; give the mailbox"
                   " the messages' type, in a pattern or with `receiving`"}
              end,
    Run = "export fn main() : Unit = {\n"
          "    let r : Either(Reason, Int) = Process.run(fn() = receive { x -> 0 });\n"
          "    Io.println(Io.show(r))\n}\n",
    ?assertEqual(Refused("the function given to Process.run"), refusal_and_help(Run)),
    ?assertMatch({error, [#diagnostic{span = {2, 54, {2, 72}}, labels = []}]}, check(Run)),
    ?assertEqual(Refused("the function given to Test.faults"),
                 refusal_and_help("export fn t() : Test.Result =\n"
                                  "    Test.faults(fn() = receive { x -> Unit }, \"x\")\n")),
    ?assertEqual("() -> Either(Reason, Address(Never))",
                 type_of("export fn f() = Process.run(fn() = self())", f)),
    ?assertEqual(ok, ok("export fn f() : Either(Reason, Int) =\n"
                        "    Process.run(fn() = { send(self(), 1); receive { n -> n } })\n")),
    ?assertEqual(ok, ok("export fn f() : Either(Reason, Int) =\n"
                        "    Process.run(fn() = receive { n -> n })\n")),
    ?assertEqual(ok, ok("fn f(g : () -> Unit receiving m) : Test.Result = Test.faults(g, \"x\")\n"
                        "export fn t() : Test.Result =\n"
                        "    f(fn() = { send(self(), 1); receive { n -> Unit } })\n")),
    ?assertEqual("() -> Unit receiving e+",
                 type_of("export fn echo() = match Process.run(fn() = receive { n -> n }) {\n"
                         "    Right(v) -> send(self(), v)\n"
                         "  | Left(_) -> Unit\n"
                         "}\n", echo)),
    ?assertEqual("() -> Either(Reason, Int)", type_of("export fn f() = Process.run(fn() = 5)", f)).

%% report Appendix E.21, §6.2, §6.8: the function `Process.runEach` runs on
%% each element has the mailbox type `Process.run`'s has, Never where
%% nothing fixed it, so a `receive` with a pattern clause in it is refused,
%% the message naming the function it is; one a pattern fixes keeps, and a
%% function that receives nothing runs at Never
run_each_mailbox_is_never_test() ->
    Run = "export fn main() : Unit = {\n"
          "    let r : List(Either(Reason, Int)) =\n"
          "        Process.runEach([1], fn(n) = receive { x -> n });\n"
          "    Io.println(Io.show(r))\n}\n",
    ?assertEqual({"the function given to Process.runEach runs with mailbox Never and cannot"
                  " receive",
                  "the wait can never end, since nothing has the type Never; give the mailbox"
                  " the messages' type, in a pattern or with `receiving`"},
                 refusal_and_help(Run)),
    ?assertEqual("() -> List(Either(Reason, Address(Never)))",
                 type_of("export fn f() = Process.runEach([1], fn(_) = self())", f)),
    ?assertEqual(ok, ok("export fn f() : List(Either(Reason, Int)) =\n"
                        "    Process.runEach([1], fn(_) = receive { n -> n })\n")).

%% report §6.2, §3.11, §4.6: a spawned function's mailbox type that nothing
%% fixed by the end of the definition, which no parameter's type holds and
%% which is not the definition's own mailbox type, is Never: a top-level
%% `let` of a spawn, and of a `Peer.spawn` with no mark; a `fn`, whose type
%% then holds it, a process-only one among them, and a local `fn` as a
%% top-level one; nothing can be sent to such an address.
%%
%% One a send fixes, one an annotation names, one a parameter's type holds,
%% of the definition or of the function it answers, one that is the
%% definition's own mailbox type, whose `receive` stands, and one an
%% enclosing definition fixes after a local fn's end are kept, and a
%% variable inside a mailbox type is still §4.6's refusal. A regression
%% test, written after the code; it does not cover the shell's input, which
%% ern_shell_tests does, nor a group of definitions
unfixed_mailbox_is_never_test() ->
    ?assertEqual("Address(Never)", type_of("export let p = spawn(fn() = Io.println(\"x\"))", p)),
    ?assertEqual("Either(Io.Error, Address(Never))",
                 type_of("export let q = Peer.spawn(\"p\", fn() = Unit, 5000)", q)),
    ?assertEqual("() -> Address(Never)",
                 type_of("export fn make() = spawn(fn() = Io.println(\"x\"))", make)),
    ?assertEqual("() -> Address(Never)",
                 type_of("export fn start() = spawn(fn() = Clock.sleep(5))", start)),
    ?assertEqual("(() -> Unit receiving a) -> Address(a)",
                 type_of("export fn start(f) = spawn(f)", start)),
    ?assertEqual(ok, ok("fn start(f) = spawn(f)\n"
                        "fn g() : Unit = {\n"
                        "    let p = start(fn() = receive { n -> Io.println(Int.toString(n)) });\n"
                        "    send(p, 1)\n"
                        "}\n")),
    ?assertEqual("() -> (() -> Unit receiving a) -> Address(a)",
                 type_of("export fn make() = fn(f) = spawn(f)", make)),
    ?assertEqual("(Address(a)) -> Address(a)",
                 type_of("export fn relay(other) = { let p = spawn(fn() = Unit);"
                         " if true then p else other }", relay)),
    ?assertEqual("() -> Unit receiving e+",
                 type_of("export fn loop() = { let p = spawn(fn() = Unit);"
                         " receive { m -> send(p, m) } }", loop)),
    ?assertEqual("the argument does not fit send: expected Never, found Int",
                 refusal("let p = spawn(fn() = Unit)\nfn f() : Unit = send(p, 1)")),
    ?assertEqual("the argument does not fit send: expected Never, found Int",
                 refusal("fn f() : Unit = { fn start() = spawn(fn() = Unit); send(start(), 1) }")),
    ?assertEqual("the argument does not fit send: expected Never, found Int",
                 refusal("fn f() : Unit = { let start = fn() = spawn(fn() = Unit);"
                         " send(start(), 1) }")),
    ?assertEqual("() -> Address(Int)",
                 type_of("export fn start() = { let p = spawn(fn() = Unit); send(p, 1); p }",
                         start)),
    ?assertEqual("(() -> Unit receiving m) -> Address(m)",
                 type_of("export fn start(f : () -> Unit receiving m) : Address(m) = spawn(f)",
                         start)),
    ?assertEqual(ok, ok("fn f() : Unit = { let p = spawn(fn() = Unit); fn g() = p;"
                        " send(g(), 1) }")),
    ?assertEqual("the type of shared, Address(Option(a)), is not determined, and a top-level"
                 " `let` whose initializer is no value is not generalized where its type holds"
                 " an address",
                 refusal("fn hold(value : a) : Unit receiving a = receive { next -> hold(next) }\n"
                         "let shared = spawn(fn() = hold(None))")).

%% report §6.2, §11.5: an argument refused where its parameter's type is
%% the mailbox type Never of an address another argument gives, as §6.2
%% makes a spawned function's that nothing fixed, has the help that gives
%% the spawned function its mailbox type: a send to a process a local fn
%% spawned, used above its declaration, to one a top-level function
%% spawned, to one a top-level `let` spawned, and through a function of
%% the module's own over any mailbox type. An argument refused at an
%% address of another mailbox type has none. A regression test: the
%% refusal had no help
unfixed_mailbox_send_help_test() ->
    Help = "give the spawned function its mailbox type with `receiving`, the type of the"
           " messages it takes",
    Never = "the argument does not fit send: expected Never, found Int",
    Worker = "fn worker() = receive { _ -> Io.println(\"got\") }",
    ?assertEqual({Never, Help},
                 refusal_and_help("fn f() : Unit = {\n    let a = start();\n    send(a, 5);\n"
                                  "    fn start() = spawn(worker);\n    " ++ Worker
                                  ++ ";\n    Unit\n}\n")),
    ?assertEqual({Never, Help},
                 refusal_and_help("fn start() = spawn(worker)\n" ++ Worker ++ "\n"
                                  "fn f() : Unit = send(start(), 5)\n")),
    ?assertEqual({Never, Help},
                 refusal_and_help("let p = spawn(fn() = Unit)\nfn f() : Unit = send(p, 1)")),
    ?assertEqual({"the argument does not fit tell: expected Never, found Int", Help},
                 refusal_and_help("fn tell(to : Address(m), message : m) : Unit ="
                                  " send(to, message)\nlet p = spawn(fn() = Unit)\n"
                                  "fn f() : Unit = tell(p, 1)")),
    ?assertEqual({"the argument does not fit send: expected Int, found String", undefined},
                 refusal_and_help("fn f(a : Address(Int)) : Unit = send(a, \"s\")")).

%% report §6.2, §3.9: definitions that name one another end together, a
%% block's local fns as a top-level group: a spawn's mailbox type a later
%% member fixes is kept, so the pair builds and has its top-level twin's
%% type, and so does a member that names only a later one; a group's
%% mailbox type nothing fixes is Never at the group's end, as the twin's
%% is. A lone local fn ends as it is checked (unfixed_mailbox_is_never_test).
%% A regression test: each member ended alone as it was checked, and the
%% pair was refused, the mailbox type Never at the first member's end
local_group_ends_together_test() ->
    Msg = "export type Msg = Ping(Int)\n",
    Spawner = "fn spawner(n : Int) = spawn(fn() = worker(n))",
    Sends = "fn worker(n : Int) : Unit = if n > 3 then Unit else send(spawner(n + 1), Ping(n))",
    Drops = "fn worker(n : Int) : Unit = if n > 3 then Unit else { let _ = spawner(n + 1); Unit }",
    Local = fun(Worker) ->
                Msg ++ "export fn top() = {\n    " ++ Spawner ++ ";\n    " ++ Worker ++ ";\n"
                "    spawner(0)\n}\n"
            end,
    Top = fun(Worker) -> Msg ++ "export " ++ Spawner ++ "\n" ++ Worker ++ "\n" end,
    ?assertEqual("() -> Address(M.Msg)", type_of(Local(Sends), top)),
    ?assertEqual("(Int) -> Address(M.Msg)", type_of(Top(Sends), spawner)),
    ?assertEqual("() -> Address(Never)", type_of(Local(Drops), top)),
    ?assertEqual("(Int) -> Address(Never)", type_of(Top(Drops), spawner)),
    ?assertEqual(ok, ok(Msg ++ "fn top() : Unit = {\n"
                              "    fn starter() = spawn(fn() = loop());\n"
                              "    fn loop() = receive { Ping(_) -> loop() };\n"
                              "    send(starter(), Ping(1))\n}\n")).

%% report §4.6, §3.9, §6.2: a call's binding that is not generalized has
%% each effect variable left in its type that stands in no value position
%% and is not process-only none where it stands as a function type's
%% effect: of a function a call returns that receives nothing, of two
%% function types, `twice`, and within a parameter's function type,
%% `make`, which then takes a function that receives nothing alone;
%% and Never where it stands as a type argument, a test case a helper
%% builds, its annotation's variable among them, and one beside a function
%% type that holds it.
%%
%% A process-only one is refused at the binding, `mkWaiter` and a function a
%% call returns that waits, its help writing `...` where the writer chooses;
%% a variable in a value position beside one is still refused. A spawned
%% function's unfixed mailbox type is Never (unfixed_mailbox_is_never_test).
%% A regression test, written after the code: `let t = case("x")` was
%% refused, "annotate it" (the log's *The Release Review Before 0.4.0* and
%% *The Review's Decisions*); it does not cover a group of bindings
not_generalized_effect_variable_is_none_test() ->
    Case = "fn case(name : String) : Test.Case(m) =\n"
           "    Test.Case(=name, run = fn() = Test.Passed)\n",
    ?assertEqual("Test.Case(Never)", type_of(Case ++ "export let t = case(\"x\")", t)),
    ?assertEqual("Test.Case(Never)",
                 type_of(Case ++ "export let u : Test.Case(m) = case(\"y\")", u)),
    ?assertEqual("#(Test.Case(Never), () -> Test.Result receiving Never)",
                 type_of(Case ++ "fn both() : #(Test.Case(m), () -> Test.Result receiving m) =\n"
                                 "    #(case(\"z\"), fn() = Test.Passed)\n"
                                 "export let v = both()", v)),
    ?assertEqual("() -> Unit",
                 type_of("fn make() = fn() = Io.println(\"k\")\nexport let k = make()", k)),
    ?assertEqual(ok, ok("fn make() = fn() = Io.println(\"k\")\nlet k = make()\n"
                        "fn main() : Unit = k()\n")),
    Twice = "fn twice(f) = #(f, f)\nexport let p = twice(fn(x : Int) = x)\n",
    ?assertEqual("#((Int) -> Int, (Int) -> Int)", type_of(Twice, p)),
    ?assertEqual(ok, ok(Twice ++ "fn main() : Unit = {\n"
                                 "    let #(f, _) = p;\n"
                                 "    Io.println(Int.toString(f(1)))\n"
                                 "}\n")),
    Make = "fn make() : ((() -> Unit receiving e) -> Unit) = fn(g) = Unit\n"
           "export let k = make()\n",
    ?assertEqual("(() -> Unit) -> Unit", type_of(Make, k)),
    ?assertEqual(ok, ok(Make ++ "fn main() : Unit = k(fn() = Io.println(\"x\"))\n")),
    ?assertEqual("the argument does not fit k: expected () -> Unit, found () -> Unit receiving"
                 " e+ (a function that receives nothing and one that receives do not match)",
                 refusal(Make ++ "fn main() : Unit receiving Int ="
                                 " k(fn() = receive { n -> Unit })\n")),
    ?assertEqual({"the type of w, () -> Unit receiving e+, is not determined, and a top-level"
                  " `let` whose initializer is no value is not generalized where its type holds"
                  " a function", "annotate it, `let w : () -> Unit receiving ... = ...`"},
                 refusal_and_help("fn mkSkipper(n : Int) = fn() = receive { _ -> Unit }\n"
                                  "let w = mkSkipper(10)")),
    ?assertEqual(ok, ok("fn mkSkipper(n : Int) = fn() = receive { _ -> Unit }\n"
                        "let w : () -> Unit receiving Int = mkSkipper(10)\n")),
    %% report §3.9, Appendix E.15: a sleep receives nothing, and its type
    %% settles
    ?assertEqual("() -> Unit",
                 type_of("fn mkWaiter(ms : Int) = fn() = Clock.sleep(ms)\n"
                         "export let w = mkWaiter(10)", w)),
    ?assertEqual({"the type of f, () -> Unit receiving e+, is not determined, and a top-level"
                  " `let` whose initializer is no value is not generalized where its type holds"
                  " a function", "annotate it, `let f : () -> Unit receiving ... = ...`"},
                 refusal_and_help("fn make() : () -> Unit receiving m ="
                                  " fn() = receive { _ -> Unit }\n"
                                  "let f = make()")),
    ?assertEqual({"the type of g, (a) -> a receiving e+, is not determined, and a top-level"
                  " `let` whose initializer is no value is not generalized where its type holds"
                  " a function", "annotate it, `let g : (...) -> ... receiving ... = ...`"},
                 refusal_and_help("fn make() : (a) -> a receiving m = fn(x) = receive { _ -> x }\n"
                         "let g = make()")).

%% report §4.6: a call's binding whose type, read through the fields of the
%% declared types it names, holds a function type, a foreign type, an
%% address or a reply is not generalized, the refusal naming what it holds:
%% a function a call returns, a declared type that holds an address through
%% its field, the module's own foreign type, a reply, and an address inside
%% a declared type met again inside its own fields, whose argument is read;
%% the help writes the annotation, `...` where the writer chooses.
%% Regression tests, written after the code; they do not cover a type of
%% another module that keeps its constructors (§4.4), whose fields the walk
%% reads as it reads the module's own
call_holding_no_data_not_generalized_test() ->
    Refused = fun(Name, Type, Held) ->
                  "the type of " ++ Name ++ ", " ++ Type ++ ", is not determined, and a"
                  " top-level `let` whose initializer is no value is not generalized where its"
                  " type holds " ++ Held
              end,
    ?assertEqual({Refused("id", "(a) -> a", "a function"),
                  "annotate it, `let id : (...) -> ... = ...`"},
                 refusal_and_help("fn make() = fn(x) = x\nlet id = make()")),
    ?assertEqual(Refused("box", "Box(a)", "an address"),
                 refusal("type Box(a) = Box(Address(a))\n"
                         "fn boxed() : Box(a) = Box(spawn(fn() = Unit))\nlet box = boxed()")),
    ?assertEqual(Refused("handle", "Handle(a)", "the foreign type Handle(a)"),
                 refusal("foreign type Handle(a)\n"
                         "foreign fn open() : Handle(a) = \"m:open/0\"\nlet handle = open()")),
    ?assertEqual(Refused("asked", "Option(Reply(a))", "a reply"),
                 refusal("foreign fn asking() : Option(Reply(a)) = \"m:asking/0\"\n"
                         "let asked = asking()")),
    ?assertEqual(Refused("doubly", "Wrap(Wrap(Address(a)))", "an address"),
                 refusal("type Wrap(a) = Wrap(a)\n"
                         "foreign fn wrapped() : Wrap(Wrap(Address(a))) = \"m:wrapped/0\"\n"
                         "let doubly = wrapped()")).

%% report §4.6: where the binding's annotation writes a variable the type
%% leaves, the help asks for a type in its place, the first the type holds,
%% the report's example among them; an annotation that writes none, or no
%% annotation, is asked for. A regression test: the help asked for the
%% annotation the binding had
annotated_let_not_generalized_test() ->
    Refused = "the type of b, #(Int, (a) -> a), is not determined, and a top-level `let`"
              " whose initializer is no value is not generalized where its type holds a"
              " function",
    ?assertEqual({Refused, "write a type in place of a, `let b : #(Int, (...) -> ...) = ...`"},
                 refusal_and_help("let b : #(Int, (a) -> a) = #(2 * 60, fn(x) = x)")),
    ?assertEqual({Refused, "annotate it, `let b : #(Int, (...) -> ...) = ...`"},
                 refusal_and_help("let b = #(2 * 60, fn(x) = x)")),
    ?assertEqual("write a type in place of c, `let p : #((...) -> ..., (...) -> ...) = ...`",
                 element(2, refusal_and_help("fn make() = fn(x) = x\n"
                                             "let p : #((c) -> c, (d) -> d) ="
                                             " #(make(), make())"))).

%% report §4.6: a call's binding whose type holds none of the four is
%% generalized, and is used at two types in its module: a list a foreign
%% function answers, a declared type over data, and a recursive one, whose
%% walk ends at the type met again. Regression tests, written after the
%% code; Map.empty and Set.empty, which the standard library's build
%% checks, are the case the rule was relaxed for
call_holding_data_generalized_test() ->
    Empty = "foreign fn nothing() : List(a) = \"m:nothing/0\"\n"
            "export let empty = nothing()\n"
            "export fn sizes() : Int = List.size(1 :: empty) + List.size(\"a\" :: empty)\n",
    ?assertEqual("List(a)", type_of(Empty, empty)),
    Pair = "export type Pair(a) = Pair(items : List(a), first : Option(a))\n"
           "foreign fn paired() : Pair(a) = \"m:paired/0\"\n"
           "export let pair = paired()\n"
           "export fn sizes() : Int =\n"
           "    List.size(1 :: pair.items) + List.size(\"a\" :: pair.items)\n",
    ?assertEqual("M.Pair(a)", type_of(Pair, pair)),
    Tree = "export type Tree(a) = Leaf | Node(left : Tree(a), value : a, right : Tree(a))\n"
           "foreign fn planted() : Tree(a) = \"m:planted/0\"\n"
           "export let tree = planted()\n"
           "export fn trees() : #(Tree(Int), Tree(String)) = #(tree, tree)\n",
    ?assertEqual("M.Tree(a)", type_of(Tree, tree)).

%% Importer, the module M, checked against the interfaces of Exporters,
%% each a namespace and its source checked against those before it, as a
%% dependent reads them from the `.erc` (report §11.1).
checked_after(Exporters, Importer) ->
    Interfaces = lists:foldl(fun({Namespace, Text}, Acc) ->
                                     {ok, Parsed} = ern_parser:parse_string(Text),
                                     {ok, _, Interface, _} = ern_typecheck:check(Namespace, Parsed,
                                                                                 Acc),
                                     Acc ++ [ern_interface:written(Interface)]
                             end, [], Exporters),
    {ok, Declarations} = ern_parser:parse_string(Importer),
    ern_typecheck:check(['M'], Declarations, Interfaces).

%% The first refusal's message and help, checked so.
refusal_after(Exporters, Importer) ->
    {error, [#diagnostic{message = Message, help = Help} | _]} =
        checked_after(Exporters, Importer),
    {Message, Help}.

%% The printed type of M's declaration Name, checked so.
type_after(Exporters, Importer, Name) ->
    {ok, _, #interface{values = Values}, Env} = checked_after(Exporters, Importer),
    ern_types:format_scheme(maps:get(['M', Name], Values), ern_typecheck:type_state(Env)).

%% The module Dim of the issue's program: an abstract type whose parameter
%% no field holds, a call that answers it at any argument, and a value.
dim_module() ->
    {['Dim'], "export abstract type Dim(n) = Dim(Int)\n"
              "export fn dim(size : Int) : Dim(n) = Dim(size)\n"
              "export let origin : Dim(n) = Dim(0)\n"}.

%% §4.6's refusal of a call's binding whose type holds Held.
not_generalized(Name, Type, Held) ->
    "the type of " ++ Name ++ ", " ++ Type ++ ", is not determined, and a top-level `let` whose"
    " initializer is no value is not generalized where its type holds " ++ Held.

%% report §4.6: a call's binding whose type holds an abstract type that a
%% module other than the binding's declares is not generalized, its fields
%% not read, and a variable nothing fixes in its type is refused, the text
%% naming the abstract type as the program writes it with the help to
%% annotate; the annotation builds, and so does a type nothing is left open
%% in. A regression test: another module's `let d = Dim.dim(3)` was
%% `Dim.Dim(n)` for every `n`, its field `Int` read
another_modules_abstract_type_not_generalized_test() ->
    ?assertEqual({not_generalized("d", "Dim.Dim(a)", "the abstract type Dim.Dim"),
                  "annotate it, `let d : Dim.Dim(...) = ...`"},
                 refusal_after([dim_module()], "let d = Dim.dim(3)\n")),
    ?assertEqual("Dim.Dim(Feature)",
                 type_after([dim_module()],
                            "export type Feature = Feature\n"
                            "export let feature : Dim.Dim(Feature) = Dim.dim(100)\n", feature)),
    ?assertEqual("Random.Seed", type_of("export let seed = Random.seed(7)\n", seed)).

%% report §4.6: what holds another module's abstract type holds it, read
%% through as §3.10 reads: the program's own type over it, a tuple, a
%% block's result, another module's type that is not abstract over the
%% abstract type declared beside it and over a third module's, and the
%% module's own abstract type over it; each call's binding is refused
another_modules_abstract_type_held_not_generalized_test() ->
    Dim = "the abstract type Dim.Dim",
    Message = fun(Exporters, Importer) -> element(1, refusal_after(Exporters, Importer)) end,
    ?assertEqual(not_generalized("s", "Shape(a)", Dim),
                 Message([dim_module()], "type Shape(n) = Shape(Dim.Dim(n))\n"
                                         "let s = Shape(Dim.dim(3))\n")),
    ?assertEqual(not_generalized("pair", "#(Dim.Dim(a), Int)", Dim),
                 Message([dim_module()], "let pair = #(Dim.dim(3), 1)\n")),
    ?assertEqual(not_generalized("d", "Dim.Dim(a)", Dim),
                 Message([dim_module()], "let d = { let x = Dim.dim(3); x }\n")),
    Slot = "export abstract type Slot(a) = Slot(Int)\nexport fn fresh() : Slot(a) = Slot(0)\n",
    ?assertEqual(not_generalized("b", "Slot.Box(a)", "the abstract type Slot.Slot"),
                 Message([{['Slot'], Slot ++ "export type Box(a) = Box(slot : Slot(a))\n"
                                             "export fn boxed() : Box(a) = Box(slot = fresh())\n"}],
                         "let b = Slot.boxed()\n")),
    ?assertEqual(not_generalized("b", "Holder.Box(a)", "the abstract type Slot.Slot"),
                 Message([{['Slot'], Slot},
                          {['Holder'], "export type Box(a) = Box(slot : Slot.Slot(a))\n"
                                       "export fn boxed() : Box(a) = Box(slot = Slot.fresh())\n"}],
                         "let b = Holder.boxed()\n")),
    ?assertEqual(not_generalized("w", "Wrap(a)", Dim),
                 Message([dim_module()], "export abstract type Wrap(n) = Wrap(Dim.Dim(n))\n"
                                         "export fn wrap() : Wrap(n) = Wrap(Dim.dim(3))\n"
                                         "let w = wrap()\n")).

%% report §4.6, Appendix E.13, E.15: an abstract type of the standard
%% library's stops the reading as any other module's does, one with no
%% parameter as a foreign type with none does: a seed beside an empty
%% list, and an alarm beside one. A regression test for the alarm, whose
%% refusal named its representation, `the foreign type Foreign.Term`
library_abstract_type_not_generalized_test() ->
    ?assertEqual(not_generalized("start", "#(Random.Seed, List(a))",
                                 "the abstract type Random.Seed"),
                 refusal("let start = #(Random.seed(7), [])\n")),
    ?assertEqual(not_generalized("pair", "#(List(a), Option(Clock.Alarm))",
                                 "the abstract type Clock.Alarm"),
                 refusal("fn none() : #(List(a), Option(Clock.Alarm)) = #([], None)\n"
                         "let pair = none()\n")).

%% report §4.6, §4.4: an abstract type is read through in the module that
%% declares it, whose call's binding is generalized and used at two types;
%% elsewhere an argument that no field of the type holds is not held, and a
%% name is a value, which is generalized
generalized_without_another_modules_abstract_type_test() ->
    Own = "export abstract type Dim(n) = Dim(Int)\n"
          "export fn dim(size : Int) : Dim(n) = Dim(size)\n"
          "export let d = dim(3)\n",
    ?assertEqual("M.Dim(a)", type_of(Own, d)),
    ?assertEqual(ok, ok(Own ++ "export fn both() : #(Dim(Int), Dim(String)) = #(d, d)\n")),
    ?assertEqual("Tagged(Dim.Dim(a))",
                 type_after([dim_module()],
                            "export type Tagged(t) = Tagged(Int)\n"
                            "export fn tag(d : Dim.Dim(n)) : Tagged(Dim.Dim(n)) = Tagged(0)\n"
                            "export let t = tag(Dim.dim(3))\n", t)),
    ?assertEqual("Dim.Dim(a)", type_after([dim_module()], "export let e = Dim.origin\n", e)).

%% report §3.9, §4.6: §3.9 reads a value position through another module's
%% abstract type's fields as before, so a call's binding whose one field is
%% a function receiving the type's argument closes it to Never, and builds
abstract_type_value_positions_read_through_test() ->
    Handler = {['Handler'],
               "export abstract type Handler(e) = Handler(run : () -> Unit receiving e)\n"
               "export fn make(f : () -> Unit receiving e) : Handler(e) = Handler(run = f)\n"},
    ?assertEqual("Handler.Handler(Never)",
                 type_after([Handler], "export let h = Handler.make(fn() = Io.println(\"x\"))\n",
                            h)).

%% report §8.7, §4.6: an unannotated service keeps §8.7's refusal alone,
%% which names the annotation, though its type holds an abstract type of
%% another module
unannotated_service_refused_once_test() ->
    ?assertEqual(["Peer.service names a service at a message type known whole, and here it is a"],
                 refusals("let counter = Peer.service(\"counter\")\n")).

%% report §4.6: the hole another module's abstract type closes, a slot that
%% a call makes anew and that foreign code keeps a value in at the slot's
%% argument: bound at top level by a call, it is refused at the binding,
%% and a `String` put in cannot be read back as an `Int`. A regression
%% test: the program built and faulted with `badarith`
abstract_type_slot_hole_refused_test() ->
    Slot = {['Slot'], "export abstract type Slot(a) = Slot(Int)\n"
                      "foreign fn store(slot : Slot(a), value : a) : Foreign.Term ="
                      " \"erlang:put/2\"\n"
                      "foreign fn load(slot : Slot(a)) : a = \"erlang:get/1\"\n"
                      "foreign fn unique() : Int = \"erlang:unique_integer/0\"\n"
                      "export fn fresh() : Slot(a) = Slot(unique())\n"
                      "export fn put(slot : Slot(a), value : a) : Unit = {\n"
                      "    let _ = store(slot, value);\n"
                      "    Unit\n"
                      "}\n"
                      "export fn get(slot : Slot(a)) : a = load(slot)\n"},
    Refused = not_generalized("s", "Slot.Slot(a)", "the abstract type Slot.Slot"),
    ?assertMatch({error, [#diagnostic{span = {1, 1, _}, message = Refused}]},
                 checked_after([Slot], "let s = Slot.fresh()\n"
                                       "export fn main() : Unit = {\n"
                                       "    Slot.put(s, \"text\");\n"
                                       "    Io.println(Int.toString(Slot.get(s) + 1))\n"
                                       "}\n")).

%% report §11.5, §5.6, §4.8: a message prints a type's name alone, the name
%% of one whose parameter stands in no value position among them. A
%% regression test: the checker failed printing it
type_name_alone_printed_test() ->
    ?assertEqual("`..` is allowed only on a type with one constructor, and Tag has 2",
                 refusal("type Tag(e) = A(x : () -> Unit receiving e)"
                         " | B(x : () -> Unit receiving e)\n"
                         "fn f(v : Tag(e)) : Tag(e) = A(..v)\n")),
    ?assertEqual("`+` is not defined on Len(e)",
                 refusal("type Len(e) = Len(() -> Unit receiving e)\n"
                         "fn f(a : Len(e), b : Len(e)) = a + b\n")).

%% report §3.5, §4.8, §11.5: a field is selected where every constructor has
%% it, of one type; a type found later in the definition serves, one never
%% found is an error, and an abstract type's fields are its module's
field_selection_test() ->
    Shape = "export type Point = Point(x : Int, y : Int)\n"
            "export type Shape = Dot(at : Point) | Circle(at : Point, radius : Int)\n",
    ?assertEqual("(M.Shape) -> Int", type_of(Shape ++ "export fn f(s : Shape) = s.at.x", f)),
    ?assertEqual("(M.Point) -> Int",
                 type_of(Shape ++ "export fn g(p) = { let n = p.x; n + norm(p) }\n"
                         "fn norm(p : Point) : Int = p.y", g)),
    ?assertEqual("not every constructor of Shape has the field radius: Dot has none",
                 refusal(Shape ++ "fn f(s : Shape) = s.radius")),
    ?assertEqual("Point has no field z", refusal(Shape ++ "fn f(p : Point) = p.z")),
    ?assertEqual("#(Int, Int) has no field x", refusal("fn f() = #(1, 2).x")),
    ?assertEqual({"the type whose field x is read is not determined",
                  "annotate the parameter, `p : ...`"},
                 refusal_and_help(Shape ++ "fn f(p) = p.x")),
    ?assertEqual("T has no field name of one type: name is Int in A and String in B",
                 refusal("type T = A(name : Int) | B(name : String)\nfn f(t : T) = t.name")),
    ?assertEqual(ok, ok("export abstract type Box = Box(n : Int)\nfn f(b : Box) = b.n")).

%% report §5.6: a single-positional constructor is a function value
constructor_is_a_function_value_test() ->
    ?assertEqual("(Int) -> List(Option(Int))",
                 type_of("export fn f(x : Int) = List.map([x], Some)", f)).

%% report §5.6: a constructor is applied with each of its fields once and
%% no other, a record update with the fields it changes, and a name no
%% type declares is refused
constructor_application_gives_its_fields_test() ->
    ?assertEqual("missing field age", refusal("type P = P(name : String, age : Int)\n"
                                              "fn f() = P(name = \"a\")")),
    ?assertEqual("P has no field foo", refusal("type P = P(name : String, age : Int)\n"
                                               "fn f() = P(name = \"a\", age = 1, foo = 2)")),
    ?assertEqual(ok, ok("type P = P(name : String, age : Int)\n"
                        "fn f(p : P) = P(..p, age = 31)")),
    ?assertEqual("None takes no fields", refusal("fn f() = None(1)")),
    ?assertEqual("unknown constructor Nope", refusal("fn f() = Nope")).

%% report §11.5: a block goes on after an error in a statement that binds
%% nothing, or in a `let` whose annotation fixes its name's type, and
%% reports every error of its own; it stops at any other binding's error,
%% whose name the rest may use. A regression test: a definition's first
%% error was its only one
errors_of_a_block_test() ->
    ?assertEqual(["the argument does not fit Io.println: expected String, found Int",
                  "the argument does not fit Io.println: expected String, found Int"],
                 refusals("fn f() : Unit receiving Never ="
                          " { Io.println(1); Io.println(2); Unit }")),
    ?assertEqual(["the value does not have the declared type: expected Int, found String",
                  "the value does not have the declared type: expected Int, found String"],
                 refusals("fn f() : Int = { let a : Int = \"x\"; let b : Int = \"y\"; a + b }")),
    ?assertEqual(["both operands of `+` must have the same type: expected String, found Int"],
                 refusals("fn f() : Int = { let c = \"z\" + 1; c * 2 }")).

%% report §11.5: a `let` whose pattern binds no name, `let _ = e` and
%% `let #(_, _) = e`, is a statement that binds nothing, and its block goes
%% on after its error. A regression test: the block stopped there, and the
%% error after it was not reported
errors_after_a_let_that_binds_nothing_test() ->
    Twice = ["the argument does not fit Io.println: expected String, found Int",
             "the argument does not fit Io.println: expected String, found Int"],
    ?assertEqual(Twice, refusals("fn f() : Unit receiving Never ="
                                 " { let _ = Io.println(3); let _ = Io.println(4); Unit }")),
    ?assertEqual(Twice, refusals("fn f() : Unit receiving Never ="
                                 " { let #(_, _) = #(Io.println(5), 0); Io.println(6); Unit }")).

%% report §5.10: each constructor is matched in one form: a nullary one
%% bare, a single-positional one with one pattern, and one with named
%% fields with its parentheses, `C()` matching any of its values. A
%% regression test: a bare `Circle` matched as `Circle()` did
constructor_pattern_forms_test() ->
    Shape = "type Shape = Circle(r : Int) | Square(side : Int) | Dot\n",
    ?assertEqual(ok, ok(Shape ++ "fn f(s : Shape) : Int ="
                        " match s { Circle() -> 1 | Square(side = n) -> n | Dot -> 0 }")),
    ?assertEqual(ok, ok(Shape ++ "fn f(s : Shape) : Int ="
                        " match s { Circle() or Square() -> 1 | Dot -> 0 }")),
    ?assertEqual({"Circle has named fields", "write `Circle()` to match any Circle"},
                 refusal_and_help(Shape ++ "fn f(s : Shape) : Int ="
                                  " match s { Circle -> 1 | _ -> 0 }")),
    ?assertEqual("Dot takes no fields",
                 refusal(Shape ++ "fn f(s : Shape) : Int = match s { Dot() -> 1 | _ -> 0 }")),
    ?assertEqual({"Some has one positional field", "write `Some(_)` to match any Some"},
                 refusal_and_help("fn f(o : Option(Int)) : Int ="
                                  " match o { Some() -> 1 | _ -> 0 }")).

%% report §5.6, §5.10, §11.5: a constructor with named fields written with
%% positional ones is told its fields by name, as a construction and as a
%% pattern, each field's value written `...`. A regression test: the help
%% said `field = value`, naming none
named_fields_named_test() ->
    Point = "type Point = Point(x : Int, y : Int)\n",
    Help = "write `Point(x = ..., y = ...)`",
    ?assertEqual({"Point has named fields", Help},
                 refusal_and_help(Point ++ "fn f() : Point = Point(1)")),
    ?assertEqual({"Point has named fields", Help},
                 refusal_and_help(Point ++ "fn f(q : Point) : Int = match q { Point(a) -> a }")).

%% report §5.10: a `Down(_)`, a constructor with named fields matched by one
%% `_`, has the help of a bare `Down`, which writes `Down()`, the
%% prelude's and the module's own alike. A regression test: the help wrote
%% the fields by name, as for `Down(p)`
named_fields_wildcard_test() ->
    ?assertEqual({"Down has named fields", "write `Down()` to match any Down"},
                 refusal_and_help("fn f(d : Down) : Int = match d { Down(_) -> 1 }")),
    ?assertEqual({"Alive has named fields", "write `Alive()` to match any Alive"},
                 refusal_and_help("type Msg = Alive(from : Int) | Quit\n"
                                  "fn f(m : Msg) : Int = match m { Alive(_) -> 1 | Quit -> 0 }")),
    ?assertEqual({"Alive has named fields", "write `Alive(from = ...)`"},
                 refusal_and_help("type Msg = Alive(from : Int) | Quit\n"
                                  "fn f(m : Msg) : Int = match m { Alive(a) -> a | Quit -> 0 }")).

%% report §5.10: a constructor pattern that holds more than one pattern
%% naming no field is refused at the pattern, by the constructor's fields:
%% one of named fields as `Down(p)` is, its fields in declared order, in a
%% `receive` clause; a single-positional one with the tuple where its
%% field's declared type is a type variable, an `...` for each pattern
%% written, or a tuple, one for each element, and elsewhere with the
%% pattern of any value; a nullary one as `None()` is; in a `match`, a
%% `let` and a parameter alike. A regression test: the parser refused it
%% with a help naming the fields `x` and `y`, which `Down` has not
several_positional_patterns_test() ->
    ?assertMatch({error, [#diagnostic{span = {1, 42, {1, 52}},
                                      message = "Down has named fields",
                                      help = "write `Down(process = ..., reason = ...,"
                                             " site = ...)`"}]},
                 check("fn f() : Unit receiving Down = receive { Down(p, q) -> Unit }")),
    Option = "fn f(o : Option(#(Int, Int, Int))) : Int = match o { ",
    ?assertEqual({"Some has one positional field", "match a tuple, `Some(#(..., ...))`"},
                 refusal_and_help(Option ++ "Some(a, b) -> a | None -> 0 }")),
    ?assertEqual({"Some has one positional field", "match a tuple, `Some(#(..., ..., ...))`"},
                 refusal_and_help(Option ++ "Some(a, b, c) -> a | None -> 0 }")),
    ?assertEqual("None takes no fields", refusal(Option ++ "None(a, b) -> a | _ -> 0 }")),
    Pair = "type Pair = Pair(#(Int, Int))\n",
    PairRefusal = {"Pair has one positional field", "match a tuple, `Pair(#(..., ...))`"},
    ?assertEqual(PairRefusal,
                 refusal_and_help(Pair ++ "fn f(p : Pair) : Int = match p { Pair(a, b, c) -> a }")),
    ?assertEqual(PairRefusal,
                 refusal_and_help(Pair ++ "fn f(p : Pair) : Int = { let Pair(a, b) = p; a }")),
    Meters = "type Meters = Meters(Int)\n",
    MetersRefusal = {"Meters has one positional field", "write `Meters(_)` to match any Meters"},
    ?assertEqual(MetersRefusal,
                 refusal_and_help(Meters ++ "fn f(m : Meters) : Int ="
                                  " match m { Meters(a, b) -> a }")),
    ?assertEqual(MetersRefusal, refusal_and_help(Meters ++ "fn f(Meters(a, b)) : Int = a")).

%% report §5.10, §4.2, §4.4: a constructor pattern of more than one pattern
%% naming no field, of another module's constructor, is named in its text
%% and its help as the same constructor is with one pattern; one the
%% pattern may not name, an unknown one, a private one and an abstract
%% type's outside its module, is refused as it is with one. A regression
%% test, as several_positional_patterns_test is
several_positional_patterns_of_another_module_test() ->
    {ok, _, Geo, _} =
        ern_typecheck:check_string(['Geo'],
                                   "export type Shape = Circle(radius : Int, center : Int) | Dot\n"
                                   "export abstract type Stack = Stack(List(Int))\n"
                                   "type Msg = Add(Int)\n"
                                   "export fn count(total : Int) : Unit receiving Msg =\n"
                                   "    receive { Add(amount) -> count(total + amount) }\n"),
    Refused = fun(Pattern) ->
                  {ok, Module} = ern_parser:parse_string("fn f(s) : Int = match s { " ++ Pattern
                                                         ++ " -> 1 | _ -> 0 }\n"),
                  {error, [#diagnostic{message = Message, help = Help} | _]} =
                      ern_typecheck:check(['M'], Module, [Geo]),
                  {Message, Help}
              end,
    Circle = {"Geo.Circle has named fields", "write `Geo.Circle(radius = ..., center = ...)`"},
    ?assertEqual(Circle, Refused("Geo.Circle(a)")),
    ?assertEqual(Circle, Refused("Geo.Circle(a, b)")),
    [?assertEqual(Refused(Pattern ++ "(a)"), Refused(Pattern ++ "(a, b)"))
     || Pattern <- ["Nope", "Geo.Nope", "Geo.Stack", "Geo.Add"]],
    ?assertEqual({"unknown constructor Nope", undefined}, Refused("Nope(a, b)")),
    ?assertEqual({"Geo.Stack is the constructor of an abstract type and is not visible outside"
                  " its module", undefined},
                 Refused("Geo.Stack(a, b)")),
    ?assertMatch({"Geo.Add is a constructor of Geo.Msg, a type Geo keeps private", _},
                 Refused("Geo.Add(a, b)")).

%% report §5.6, §11.5: a constructor with named fields where a function that
%% takes its fields is wanted, as Os.subscribeTermination's wrap, is told
%% the lambda that constructs it; where any other value is wanted, the
%% construction. A regression test, written after the fix: the help named a
%% construction where a function was wanted
named_constructor_as_function_test() ->
    ?assertEqual({"Stop has named fields", "write `fn(reply) = Stop(=reply)`"},
                 refusal_and_help("type Stop = Stop(reply : Reply(Unit))\n"
                                  "fn f() : Unit receiving Stop ="
                                  " Os.subscribeTermination(Stop)\n")),
    Point = "type Point = Point(x : Int, y : Int)\n"
            "fn made(make : (Int, Int) -> Point) : Point = make(1, 2)\n",
    ?assertEqual({"Point has named fields", "write `fn(x, y) = Point(=x, =y)`"},
                 refusal_and_help(Point ++ "fn f() : Point = made(Point)\n")),
    ?assertEqual("Point has named fields",
                 refusal(Point ++ "fn f() : (Int) -> Point = Point\n")),
    ?assertEqual({"Point has named fields", "write `Point(x = ..., y = ...)`"},
                 refusal_and_help(Point ++ "fn f() : Point = Point\n")).

%% report §5.6: a construction gives each field once. A regression test,
%% written after the code
field_given_once_test() ->
    ?assertEqual("field x is given twice",
                 refusal("type P = P(x : Int, y : Int)\n"
                         "fn f() : P = P(x = 1, x = 2, y = 3)")).

%% report §5.6: a pun, `=f`, is `f = f` read textually, so it gives what
%% its name names where the construction stands, a parameter, a local and
%% a top-level function among them, alone, beside a plain field, in a
%% record update and in a fill, a field the namespace lacks among them; in
%% a pattern it binds the field's variable (§5.10). Written after the code
pun_test() ->
    Snapshot = "export type Snapshot = Snapshot(directory : String, seen : Int)\n",
    ?assertEqual(ok, ok(Snapshot ++ "fn f(directory : String, seen : Int) : Snapshot ="
                        " Snapshot(=directory, =seen)")),
    ?assertEqual(ok, ok(Snapshot ++ "fn f(seen : Int) : Snapshot ="
                        " Snapshot(directory = \"d\", =seen)")),
    ?assertEqual(ok, ok(Snapshot ++ "fn f(p : Snapshot) : Snapshot ="
                        " { let seen = 2; Snapshot(..p, =seen) }")),
    ?assertEqual(ok, ok("type Step = Step(next : (Int) -> Int)\n"
                        "fn next(n : Int) : Int = n + 1\n"
                        "fn f() : Step = Step(=next)")),
    ?assertEqual(ok, ok("type Ops(s, a) = Ops(fromList : (List(a)) -> s, tally : (s) -> Int)\n"
                        "fn tally(set : Set(Int)) : Int = Set.size(set)\n"
                        "let mine : Ops(Set(Int), Int) = Ops(..Set, =tally)\n")),
    ?assertEqual("(M.Snapshot) -> Int",
                 type_of(Snapshot ++ "export fn seenOf(s : Snapshot) ="
                         " match s { Snapshot(=seen) -> seen }", seenOf)).

%% report §5.6, §11.5: a pun's name that names nothing, or names a value of
%% another type than its field's, is reported at the name, as the plain
%% form's value is; one given twice at the second field, the pun whole.
%% Written after the code
pun_errors_test() ->
    Snapshot = "type Snapshot = Snapshot(directory : String, seen : Int)\n",
    ?assertMatch(#diagnostic{message = "unknown name seen", span = {2, 48, {2, 52}}},
                 diagnostic(Snapshot ++ "fn f() : Snapshot = Snapshot(directory = \"d\", =seen)")),
    ?assertMatch(#diagnostic{message = "the field seen: expected Int, found String",
                             span = {2, 61, {2, 65}}},
                 diagnostic(Snapshot ++ "fn f(seen : String) : Snapshot ="
                            " Snapshot(directory = \"d\", =seen)")),
    ?assertMatch(#diagnostic{message = "field seen is given twice", span = {2, 64, {2, 69}}},
                 diagnostic(Snapshot ++ "fn f(seen : Int) : Snapshot ="
                            " Snapshot(directory = \"d\", =seen, =seen)")).

%% report §5.6, §5.10: a pun names a field, so a single-positional
%% constructor takes none, in a construction and in a pattern, and
%% `Some(x = x)`, which the pun is, is told the same; a nullary constructor
%% takes no fields, a pun among them. Written after the code
positional_pun_test() ->
    Refusal = {"Some has one positional field", "write `Some(x)`"},
    ?assertEqual(Refusal, refusal_and_help("fn f(x : Int) : Option(Int) = Some(=x)")),
    ?assertEqual(Refusal, refusal_and_help("fn f(x : Int) : Option(Int) = Some(x = x)")),
    ?assertEqual(Refusal,
                 refusal_and_help("fn f(o : Option(Int)) : Int ="
                                  " match o { Some(=x) -> x | None -> 0 }")),
    ?assertEqual("None takes no fields", refusal("fn f(x : Int) : Option(Int) = None(=x)")),
    ?assertEqual("None takes no fields",
                 refusal("fn f(o : Option(Int)) : Int = match o { None(=x) -> x | _ -> 0 }")).

%% report §5.6: `..` is allowed only on a type with one constructor. It was
%% accepted on a type of two, and the program faulted with badmatch where
%% the value was the other constructor.
update_needs_one_constructor_test() ->
    Source = "type T = A(x : Int, y : Int) | B(x : Int, y : Int)\n",
    Diagnostic = diagnostic(Source ++ "fn f(t : T) : T = A(..t, x = 1)\n"),
    ?assertEqual("`..` is allowed only on a type with one constructor, and T has 2",
                 Diagnostic#diagnostic.message),
    ?assertEqual("give every field of A", Diagnostic#diagnostic.help),
    ?assertEqual(ok, ok(Source ++ "fn f(t : T) : T = A(x = 1, y = t.y)\n")),
    ?assertEqual(ok, ok("type P(a) = P(x : a, y : Int)\n"
                        "fn f(p : P(String)) : P(String) = P(..p, y = 2)\n")).

%% report §5.2: a call gives its callee as many arguments as it takes, and
%% a callee is a function, a name in scope, or a call that gives one
call_checks_its_callee_test() ->
    ?assertEqual("f takes 2 arguments, not 1",
                 refusal("fn f(a, b) = a\nfn g() = f(1)")),
    ?assertEqual("x is not a function; it has type Int", refusal("let x = 1\nfn g() = x(1)")),
    ?assertEqual("unknown name nope", refusal("fn g() = nope(1)")),
    ?assertEqual("(Int) -> Int", type_of("export fn add3(x) = makeAdder(3)(x)\n"
                                         "fn makeAdder(n : Int) = fn(m) = n + m", add3)).

%%
%% Exhaustiveness (report §5.9)
%%

%% report §5.9
exhaustiveness_test() ->
    ?assertEqual("match on Option(a) is not exhaustive; missing None",
                 refusal("fn f(o) = match o { Some(x) -> x }")),
    ?assertEqual("match on Bool is not exhaustive; missing false",
                 refusal("fn f(b : Bool) = match b { true -> 1 }")),
    ?assertEqual("match on List(a) is not exhaustive; missing _ :: _",
                 refusal("fn f(xs) = match xs { [] -> 0 }")),
    ?assertEqual("match on List(Int) is not exhaustive; missing _ :: _ :: _",
                 refusal("fn f(xs : List(Int)) = match xs { [] -> 0 | [x] -> x }")),
    ?assertEqual("match on Int is not exhaustive; missing _",
                 refusal("fn f(n : Int) = match n { 0 -> 1 | 1 -> 2 }")),
    %% guards do not count
    ?assertEqual("match on Int is not exhaustive; missing _",
                 refusal("fn f(n : Int) = match n { k when k > 0 -> 1 | k when k <= 0 -> 0 }")),
    ?assertEqual("match on #(Option(a), Bool) is not exhaustive; missing #(Some(_), false)",
                 refusal("fn f(p) = match p { #(None, _) -> 0 | #(Some(_), true) -> 1 }")),
    ?assertEqual(ok, ok("fn f(o) = match o { Some(x) -> x | None -> 0 }")),
    ?assertEqual(ok, ok("fn f(xs) = match xs { [] -> 0 | _ :: _ -> 1 }")),
    ?assertEqual(ok, ok("type R = Get(reply : Int) | Stop\n"
                        "fn f(r) = match r { Get(reply = n) -> n | Stop -> 0 }")),
    %% a named-field constructor with no field shown is written as §5.10's
    %% pattern for any value of it: a regression test, it was shown bare
    ?assertEqual("match on R is not exhaustive; missing Get()",
                 refusal("type R = Get(reply : Int) | Stop\nfn f(r) = match r { Stop -> 0 }")),
    %% up to three patterns, in declared order, two joined by `and`, and a
    %% line that leaves some out ends `and more`
    Shape = "type Shape = Dot | Circle(Float) | Blob(Int) | Square(side : Float) | Line\n",
    ?assertEqual("match on Shape is not exhaustive; missing Dot, Circle(_) and Blob(_)",
                 refusal(Shape ++ "fn f(s : Shape) : Int = match s { Square() -> 1 | Line -> 2 }")),
    ?assertEqual("match on Shape is not exhaustive; missing Circle(_) and Square()",
                 refusal(Shape ++ "fn f(s : Shape) : Int ="
                         " match s { Dot -> 1 | Blob(_) -> 2 | Line -> 3 }")),
    ?assertEqual("match on Shape is not exhaustive; missing Dot, Circle(_), Blob(_) and more",
                 refusal(Shape ++ "fn f(s : Shape) : Int = match s { Line -> 1 }")),
    ?assertEqual("match on List(Int) is not exhaustive; missing [] and _ :: _ :: _",
                 refusal("fn f(xs : List(Int)) : Int = match xs { [x] -> x }")),
    ?assertEqual("match on Option(Option(Int)) is not exhaustive; missing None and"
                 " Some(None)",
                 refusal("fn f(o : Option(Option(Int))) : Int ="
                         " match o { Some(Some(n)) -> n }")).

%%
%% Names, forms and the built-in types
%%

%% report §4.5, §11.5: a member's name stands in no expression, a member
%% of the type's own within a member too, a prelude type's, past `Prelude.`
%% too, and another module's type's; it is refused naming what reaches the
%% member, the help writing the call with the arguments it can write, or
%% where the name is a value, `compare` or a lambda; `compare` and prefix
%% `-` reach the member. Written with the rule
member_written_qualified_test() ->
    Box = "type Box = Box(Int)\nfn Box.compare(a : Box, b : Box) : Ordering = Equal\n"
          "fn Box.negate(b : Box) : Box = b\n",
    Negate = fun(Written) ->
                     "`" ++ Written ++ "` names a member, which an expression reaches through"
                         " prefix `-`"
             end,
    Compare = fun(Written) ->
                      "`" ++ Written ++ "` names a member, which an expression reaches through"
                          " `compare`"
              end,
    ?assertEqual("unknown name negate",
                 refusal(Box ++ "fn Box.+(a : Box, b : Box) : Box = negate(a)")),
    ?assertEqual({Negate("Box.negate"), "write `-a`"},
                 refusal_and_help(Box ++ "fn Box.+(a : Box, b : Box) : Box = Box.negate(a)")),
    ?assertEqual({Compare("M.Box.compare"), "write `compare(a, b)`"},
                 refusal_and_help(Box ++ "fn f(a : Box, b : Box) : Ordering ="
                                         " M.Box.compare(a, b)")),
    ?assertEqual(ok, ok(Box ++ "fn Box.+(a : Box, b : Box) : Box = -a")),
    ?assertEqual(ok, ok(Box ++ "fn Box.+(a : Box, b : Box) : Box ="
                        " match compare(a, b) { _ -> a }")),
    %% a prelude type's, called, as a value and piped, the help writing
    %% `...` for an argument it cannot write
    ?assertEqual({Compare("Int.compare"), "write `compare(a, b)`"},
                 refusal_and_help("fn f(a : Int, b : Int) : Ordering = Int.compare(a, b)")),
    ?assertEqual({Negate("Int.negate"), "write `-x`"},
                 refusal_and_help("fn f(x : Int) : Int = Int.negate(x)")),
    ?assertEqual({Compare("String.compare"), "write `compare`"},
                 refusal_and_help("fn f() : (String, String) -> Ordering = String.compare")),
    ?assertEqual({Negate("Float.negate"), "where a function is wanted, write a lambda,"
                                          " `fn(x) = -x`"},
                 refusal_and_help("fn f(xs : List(Float)) : List(Float) ="
                                  " List.map(xs, Float.negate)")),
    ?assertEqual({Negate("Int.negate"), "write `-x`"},
                 refusal_and_help("fn f(x : Int) : Int = x |> Int.negate")),
    ?assertEqual({Negate("Int.negate"), "write `-(...)`"},
                 refusal_and_help("fn f(x : Int) : Int = Int.negate(x + 1)")),
    ?assertEqual({Compare("Prelude.List.compare"), "write `compare(..., p.x)`"},
                 refusal_and_help("type P = P(x : List(Int))\n"
                                  "fn f(p : P) : Ordering = Prelude.List.compare([1], p.x)")),
    %% a type's member another module exports, and that module's value
    {ok, _, Interface, _} =
        ern_typecheck:check_string(['Coins'], "export type Coin = Coin(Int)\n"
                                              "export fn Coin.negate(c : Coin) : Coin = c\n"
                                              "export fn value(c : Coin) : Int = 1\n"),
    Checked = fun(Text) ->
                      {ok, Declarations} = ern_parser:parse_string(Text),
                      ern_typecheck:check(['M'], Declarations, [Interface])
              end,
    ?assertMatch({error, [#diagnostic{message = "`Coins.Coin.negate` names a member, which an"
                                                " expression reaches through prefix `-`",
                                      help = "write `-c`"}]},
                 Checked("fn f(c : Coins.Coin) : Coins.Coin = Coins.Coin.negate(c)")),
    ?assertMatch({ok, _, _, _}, Checked("fn f(c : Coins.Coin) : Coins.Coin = -c")),
    ?assertMatch({ok, _, _, _}, Checked("fn f(c : Coins.Coin) : Int = Coins.value(c)")).

%% report §4.2, §4.5: a dotted name's first segment is a namespace, since
%% a member stands in no expression, and a module's own type hides none:
%% in a module whose own type `List` declares `<>`, `List.reverse` is the
%% standard library's, `<>` on the module's own `List` is its member, and
%% the standard library's `List.compare` names a member still. `Prelude.`
%% takes one prelude name and no namespace, so `Prelude.List.reverse` is
%% refused there as everywhere, the help writing `List.reverse`. A
%% regression test, written with the rule: the standard library's
%% `List.size` was out of reach there, and its `Io.println` before
first_segment_test() ->
    Own = "type List = Nil | Cons(Int)\nfn List.<>(a : List, b : List) : List = a\n",
    ?assertEqual(ok, ok(Own ++ "fn f() : List = Nil <> Nil")),
    ?assertEqual(ok, ok(Own ++ "fn f() : Prelude.List(Int) = [1] <> [2]")),
    ?assertEqual(ok, ok(Own ++ "fn f() : Prelude.List(Int) = List.reverse([1])")),
    ?assertEqual("`List.compare` names a member, which an expression reaches through `compare`",
                 refusal(Own ++ "fn f() : Ordering = List.compare([1], [2])")),
    ?assertEqual("`List.<>` names a member, which an expression reaches through `<>`",
                 refusal(Own ++ "fn f() : List = List.<>(Nil, Nil)")),
    Refused = {"Prelude.List.reverse: Prelude takes one name the prelude declares, as"
               " `Prelude.Some`", "write `List.reverse`"},
    ?assertEqual(Refused, refusal_and_help(Own ++ "fn f() : Prelude.List(Int) ="
                                                  " Prelude.List.reverse([1])")),
    ?assertEqual(Refused, refusal_and_help("fn f() : List(Int) = Prelude.List.reverse([1])")).

%% report §5.5: in `let p : T <- e`, `T` is the type of `p`, the value
%% inside. A regression test, written after the report said so
let_arrow_annotation_test() ->
    ?assertEqual(ok, ok("fn f(o : Option(Int)) : Option(Int) ="
                        " { let x : Int <- o; Some(x + 1) }")),
    ?assertEqual("the pattern does not fit the value inside the sum type: expected Int,"
                 " found Option(Int)",
                 refusal("fn f(o : Option(Int)) : Option(Int) ="
                         " { let x : Option(Int) <- o; Some(1) }")).

%% report §5.11: a segment names each kind of specifier once, and a
%% negative literal is a segment pattern. A regression test, written after
%% the report said what the compiler did
bitstring_specifiers_test() ->
    ?assertEqual("conflicting bitstring specifiers `big` and `little`",
                 refusal("fn f(x : Int) : Bytes = <<x:big-little>>")),
    ?assertEqual("conflicting bitstring specifiers `size(8)` and `size(16)`",
                 refusal("fn f(x : Int) : Bytes = <<x:size(8)-size(16)>>")),
    ?assertEqual("conflicting bitstring specifiers `big` and `big`",
                 refusal("fn f(x : Int) : Bytes = <<x:big-big>>")),
    ?assertEqual(ok, ok("fn f(b : Bytes) : Bool = match b { <<-1:signed>> -> true | _ -> false }")).

%% report §5.9: `true` and `false` cover `Bool`. A regression test,
%% written after the report said what the checker did
bool_covered_test() ->
    ?assertEqual(ok, ok("fn f(b : Bool) : Int = match b { true -> 1 | false -> 0 }")).

%% report §5.7: a pipe's right-hand side is any operand, a selected function
%% among them, and one that is no function is a type error. A regression
%% test, written after the report said what the checker did
pipe_operand_test() ->
    ?assertEqual(ok, ok("type S = S(f : (Int) -> Int)\nfn g(s : S) : Int = 1 |> s.f")),
    ?assertEqual("the callee is not a function; it has type List((Int) -> Int)",
                 refusal("fn g(f : (Int) -> Int) = 1 |> [f]")).

%% report §3.5: a selector over a type with parameters has one type once
%% the arguments stand for them. A regression test, written after the
%% report said what the checker did
selector_at_the_arguments_test() ->
    Source = "type P(a) = A(x : a) | B(x : Int)\n",
    ?assertEqual(ok, ok(Source ++ "fn g(p : P(Int)) : Int = p.x")),
    ?assertEqual("P(String) has no field x of one type: x is String in A and Int in B",
                 refusal(Source ++ "fn g(p : P(String)) = p.x")).

%% report §5.10: a pattern matches each field once
field_matched_twice_test() ->
    ?assertEqual("field reply is matched twice",
                 refusal("type Req = Get(reply : Reply(Int)) | Stop\n"
                         "fn f(r) = match r { Get(reply = a, reply = b) -> Unit | Stop -> Unit }")).

%% report §4.7, §3.9: a foreign function whose mailbox type is a variable
%% of its own is process-only, and a function that receives nothing cannot
%% call it
foreign_effect_process_only_test() ->
    ?assertEqual("tick needs a mailbox, and f receives nothing",
                 refusal("foreign fn tick() : Unit receiving m = \"m:tick/0\"\n"
                         "fn f() : Unit = tick()")),
    ?assertEqual(ok, ok("foreign fn tick() : Unit receiving m = \"m:tick/0\"\n"
                        "fn f() : Unit receiving Never = tick()")).

%% report §3.9: a lambda's annotation variables: the definition's are in
%% scope and rigid, and a new one means every type, which only a lambda
%% that is generalized may name. A regression test for the new one: it
%% belonged to the lambda and became Int
lambda_annotation_variables_test() ->
    ?assertEqual("(a) -> a", type_of("export fn f(x : a) : a = (fn(y : a) : a = y)(x)", f)),
    ?assertEqual("the lambda body does not have the declared type: expected a, found Int",
                 refusal("fn f(x : a) : a = { let g = fn(y : a) : a = 1; g(x) }")),
    ?assertEqual("type variable b in the lambda's annotation means every type, and the lambda"
                 " is not generalized",
                 refusal("fn f(x : Int) = (fn(y : b) : b = y)(x)")),
    ?assertEqual("(Int) -> Int",
                 type_of("export fn f(x : Int) = { let g = fn(y : b) : b = y; g(x) }", f)).

%% report §8.4: a foreign fn's implementation is named module:function/arity,
%% and the arity is its parameter count; either mistake is a compile error.
%% A regression test: the checker conformed before it was written. It does
%% not cover a module or function missing at run time. The help says each
%% is written as Erlang writes an atom, its words written with the fix;
%% white space outside quotes is refused and the arity is decimal digits
%% alone, written with the code that reads quotes
foreign_implementation_name_test() ->
    Named = "the implementation of tick is not written `module:function/arity`",
    %% the help gives the arity to write: a regression test
    ?assertEqual({Named, "write the host's module and function and the arity 1, as"
                         " `module:function/1`, each as Erlang writes an atom"},
                 refusal_and_help("foreign fn tick(n : Int) : Int = \"erlang:abs\"")),
    ?assertEqual(Named, refusal("foreign fn tick(n : Int) : Int = \"abs/1\"")),
    ?assertEqual(Named, refusal("foreign fn tick(n : Int) : Int = \"erlang:abs/x\"")),
    [?assertEqual(Named, refusal("foreign fn tick(n : Int) : Int = \"" ++ Implementation ++ "\""))
     || Implementation <- ["erlang:abs/16#1", "erlang:abs/1_0", "erlang: abs/1", " erlang:abs/1",
                           "erlang :abs/1", "erlang:abs /1", "erlang:abs/ 1", "erlang:abs/1 "]],
    ?assertEqual("the implementation names arity 2, and tick has 1 parameter",
                 refusal("foreign fn tick(n : Int) : Int = \"erlang:abs/2\"")),
    %% a line feed after the arity is no part of the form; a regression
    %% test: `$` matched before it
    ?assertEqual(Named, refusal("foreign fn tick(n : Int) : Int = \"erlang:abs/1\\n\"")),
    ?assertEqual(ok, ok("foreign fn tick(n : Int) : Int = \"erlang:abs/1\"")).

%% report §3.1
base_types_test() ->
    ?assertEqual("() -> #(Int, Float, Char, String, Bool)",
                 type_of("export fn f() = #(1, 1.5, 'c', \"s\", true)", f)),
    ?assertEqual("() -> Unit", type_of("export fn f() = Unit", f)).

%% report §3.6
abstract_types_as_types_test() ->
    Stack = "export abstract type Stack(a) = Stack(List(a))\n"
            "export let empty = Stack([])\n"
            "export fn push(x, Stack(xs)) = Stack(x :: xs)\n",
    ?assertEqual("(M.Stack(Int)) -> M.Stack(Int)",
                 type_of(Stack ++ "export fn f(s : Stack(Int)) = push(1, s)", f)),
    ?assertEqual("() -> M.Stack(String)",
                 type_of(Stack ++ "export fn f() = push(\"a\", empty)", f)),
    ?assertMatch("the argument does not fit push: " ++ _,
                 refusal(Stack ++ "fn f(s : Stack(Int)) = push(\"a\", s)")),
    %% a sum type like any other: structural equality applies
    ?assertEqual("(M.Stack(Int), M.Stack(Int)) -> Bool",
                 type_of(Stack ++ "export fn same(a : Stack(Int), b) = a == b", same)).

%% report §3.8
foreign_types_test() ->
    Table = "export foreign type Table(k, v)\n"
            "foreign fn rawNew(name : String) : Table(k, v) = \"ets:new/1\"\n",
    ?assertEqual("(M.Table(Int, String)) -> M.Table(Int, String)",
                 type_of(Table ++ "export fn id(t : Table(Int, String)) = t", id)),
    ?assertEqual("() -> M.Table(a, b)",
                 type_of(Table ++ "export fn new() = rawNew(\"t\")", new)),
    %% no constructors: nothing to construct or match on
    ?assertEqual("unknown constructor Table", refusal(Table ++ "fn f() = Table(1)")),
    ?assertEqual("unknown constructor Table",
                 refusal(Table ++ "fn f(t : Table(Int, Int)) = match t { Table(x) -> x }")),
    %% equality is identity, so it is allowed
    ?assertEqual("(M.Table(Int, Int), M.Table(Int, Int)) -> Bool",
                 type_of(Table ++ "export fn same(a : Table(Int, Int), b) = a == b", same)),
    %% held, passed, and sent
    ?assertEqual(ok, ok(Table ++ "fn send1(a : Address(Table(Int, Int)), t) = send(a, t)")).

%% report §3.7: Never is an ordinary type, which unifies with itself alone,
%% and a function that may stand at any type has a variable as its result,
%% as fault has. A regression test: the rule was stated and untested
never_is_ordinary_test() ->
    ?assertEqual("the body does not have the declared result type: expected Int, found Never",
                 refusal("fn f(x : Never) : Int = x")),
    ?assertEqual(ok, ok("fn f(x : Never) : Never = x")),
    ?assertEqual(ok, ok("fn f() : Int = fault(\"no\")")).

%% report §3.7, §9.1, §9.2, §9.3: every built-in and declared type is usable
%% as a type, and every declared type's constructors cover it
prelude_types_test() ->
    ?assertEqual(ok, ok("fn f(a : Address(Int), n : Never, x : Foreign.Term, l : List(Int),"
                        " m : Map(String, Int), s : Set(Char), r : Reply(Int)) = Unit")),
    ?assertEqual(ok, ok("fn f(x : Unit) = match x { Unit -> 1 }")),
    ?assertEqual(ok, ok("fn f(x : Option(Int)) = match x { None -> 0 | Some(v) -> v }")),
    ?assertEqual(ok, ok("fn f(x : Either(String, Int)) = match x { Left(_) -> 0"
                        " | Right(v) -> v }")),
    ?assertEqual(ok, ok("fn f(x : Ordering) = match x { Less -> 0 | Equal -> 1 | Greater -> 2 }")),
    ?assertEqual(ok, ok("fn f(x : Down) = match x { Down(reason = r, site = _) -> r }")),
    ?assertEqual(ok, ok("fn f(x : Reason) = match x { Returned -> 0 | Killed -> 1 | ProgramEnd -> 2"
                        " | Fault(_) -> 3 | Unknown -> 4 | Unreachable -> 5 | Restarted -> 6 }")),
    ?assertEqual(ok, ok("fn f(x : RestartLimit) = match x {"
                        " RestartLimit(restarts = n, within = _) -> n | Unlimited -> -1 }")).

%% report §9.4, §9.5 and §9.6, and Appendix E: every prelude and stdlib
%% signature parses, and every name resolves to a value
prelude_values_test() ->
    lists:foreach(fun({QualifiedName, Text, _, _}) ->
                      {TypeText, Requirement} = ern_prelude:signature(Text),
                      ?assertMatch({ok, _}, ern_parser:parse_type(TypeText)),
                      Name = ern_namespace:text(ern_canonical:printed(QualifiedName)),
                      %% report §4.9: a name with a requirement resolves, and
                      %% a top-level let cannot declare what it needs; report
                      %% §4.5: a member's name stands in no expression
                      case {member_reached(QualifiedName), Requirement} of
                          {{ok, Reaching}, _} ->
                              ?assertEqual("`" ++ Name ++ "` names a member, which an expression"
                                           " reaches through " ++ Reaching,
                                           refusal("export let v = " ++ Name));
                          {none, []} ->
                              ?assertEqual(ok, ok("export let v = " ++ Name));
                          {none, [{Variable, Member} | _]} ->
                              ?assertEqual(Name ++ " needs " ++ atom_to_list(Variable) ++ "."
                                           ++ atom_to_list(Member)
                                           ++ ", which a top-level `let` cannot declare",
                                           refusal("export let v = " ++ Name))
                      end
                  end, ern_prelude:values()),
    %% the process primitives that receive name the caller's mailbox, those
    %% that act on another process and the stdlib combinators do not
    ?assertEqual(ok, ok("fn f(a : Address(Int)) : Unit = send(a, 1)")),
    ?assertEqual("self needs a mailbox, and f receives nothing",
                 refusal("fn f() : Unit = { let a = self(); send(a, 1) }")),
    ?assertEqual("(List(Int)) -> List(Int)",
                 type_of("export fn f(xs) = List.map(xs, fn(x : Int) = x)", f)),
    %% report §8.2, §9: the prelude binds no system reference
    ?assertEqual("unknown name Sys.stdout", refusal("let out = Sys.stdout")),
    %% report §9.6: the prelude faults by `fault`, and names no `todo`
    ?assertEqual("unknown name todo", refusal("fn later() : Int = todo(\"x\")")).

%% What reaches a prelude type's member, `compare`, prefix `-` or its
%% operator, or none for a name that is no member.
member_reached(QualifiedName) ->
    case ern_canonical:member_of(QualifiedName) of
        {_, compare} -> {ok, "`compare`"};
        {_, negate} -> {ok, "prefix `-`"};
        {_, Operator} -> {ok, "`" ++ atom_to_list(Operator) ++ "`"};
        none -> none
    end.

%%
%% Abstract types and interfaces
%%

%% report §4.4
abstract_type_test() ->
    Stack = "export abstract type Stack(a) = Stack(List(a))\n"
            "export let empty = Stack([])\n"
            "export fn push(x, Stack(xs)) = Stack(x :: xs)\n"
            "export fn pop(Stack(xs)) = match xs { [] -> None | x :: rest ->"
            " Some(#(x, Stack(rest))) }\n",
    ?assertEqual(ok, ok(Stack)),
    %% report §3.9, §6.6: push places its element in a list once, so a reply may
    %% be pushed
    ?assertEqual("(a, M.Stack(a)) -> M.Stack(a)",
                 type_of(Stack ++ "export fn use(x, s) = push(x, s)", use)),
    %% an abstract type the module keeps private hides from no module
    ?assertEqual("Stack is an abstract type the module keeps private, which hides its"
                 " constructors from no module",
                 refusal("abstract type Stack(a) = Stack(List(a))")),
    ?assertEqual("Nope is not a type declared in this module", refusal("fn Nope.negate(n) = n")).

%% report §4.2: a module may name its own declaration by its qualified name
%% where a binding hides the plain one, in any order; report §4.5: its own
%% member's name stands in no expression
self_qualified_test() ->
    ?assertEqual("() -> Int", type_of("export fn f() = { let g = 0; M.g() + g }\nfn g() = 1\n",
                                      f)),
    ?assertEqual({"`M.T.negate` names a member, which an expression reaches through prefix `-`",
                  "write `-t`"},
                 refusal_and_help("export type T = T(Int)\nexport fn f(t : T) : T ="
                                  " M.T.negate(t)\nfn T.negate(t : T) : T = t\n")).

%% report §4.2, §8.5: a local binding does not hide the module's own
%% qualified name, so the initializer depends on it as on the plain name.
%% A regression test: before the fix the cycle went unseen, and `M.b` was
%% unknown whenever the groups ran `a` first. It does not cover a
%% multi-segment namespace
self_qualified_under_a_local_test() ->
    ?assertEqual("the initializer of a depends on itself, through b",
                 refusal("let a = { let b = 1; M.b + b }\nlet b = a\n")),
    ?assertEqual("Int", type_of("export let four = { let two = 1; M.two - two }\nlet two = 5\n",
                                four)).

%% report §4.4: every definition of the module that declares an abstract
%% type may use its constructors, a private one and a local fn among them;
%% another module may not (ern_cli_tests)
ownership_test() ->
    Stack = "export abstract type Stack(a) = Stack(List(a))\n"
            "export let empty = Stack([])\n"
            "export fn push(x, Stack(xs)) = Stack(x :: xs)\n",
    ?assertEqual(ok, ok(Stack ++ "fn peek(Stack(xs)) = xs")),
    ?assertEqual(ok, ok(Stack ++ "fn size(s) = match s { Stack(xs) -> List.size(xs) }")),
    ?assertEqual(ok, ok(Stack ++ "fn wrap(xs : List(List(Int))) = List.map(xs, Stack)")),
    ?assertEqual(ok, ok(Stack ++ "fn use() = { fn wrap(y) = Stack([y]); wrap(1) }")).

%% report §4.2, §11.1
%% report §4.8: the standard library module of a built-in type declares that
%% type's operators as a user type's module does; no other module may
builtin_type_operators_test() ->
    Float = "export foreign fn Float.+(a : Float, b : Float) : Float = \"ern_float:add/2\"\n",
    {ok, _, Interface, _} = ern_typecheck:check_string(['Float'], Float),
    ?assertEqual([['Float', 'Float.+']], maps:keys(Interface#interface.values)),
    ?assertEqual("Float is not a type declared in this module",
                 refusal("export fn Float.+(a : Float, b : Float) : Float = a")),
    ?assertMatch({error, _},
                 ern_typecheck:check_string(['Float'],
                                            "export fn Float.abs(x : Float) : Float = x")).

%% report §4.1, §4.2, §11.5: a module's interface holds its exports under
%% its namespace, and another module reaches them by the qualified name; a
%% private one is refused as private
exports_reached_by_qualified_name_test() ->
    Http = "export type Request = Request(method : String, path : String)\n"
           "export fn parse(s : String) : Option(Request) =\n"
           "    if s == \"GET /\" then Some(Request(method = \"GET\", path = \"/\")) else None\n"
           "fn private() = 1",
    {ok, _, Interface, _} = ern_typecheck:check_string(['Net', 'Http'], Http),
    ?assertMatch(#interface{namespace = ['Net', 'Http']}, Interface),
    ?assertEqual([['Net', 'Http', parse]], maps:keys(Interface#interface.values)),
    ?assertEqual([['Net', 'Http', 'Request']], maps:keys(Interface#interface.types)),
    Main = "export fn main() : Unit = match Net.Http.parse(\"GET /\") {\n"
           "    Some(Net.Http.Request(=method, =path)) ->"
           " Io.println(method <> \" \" <> path)\n"
           "  | None -> Io.println(\"bad request\")\n}",
    {ok, MainDeclarations} = ern_parser:parse_string(Main),
    ?assertMatch({ok, _, _, _}, ern_typecheck:check(['Main'], MainDeclarations, [Interface])),
    ?assertMatch({error, [#diagnostic{span = {1, 33, _}, message = "unknown name Net.Http.parse"}]},
                 ern_typecheck:check(['Main'], MainDeclarations, [])),
    Private = "fn f() = Net.Http.private()",
    {ok, PrivateDeclarations} = ern_parser:parse_string(Private),
    ?assertMatch({error, [#diagnostic{span = {1, 10, _},
                                      message = "Net.Http.private is a function Net.Http"
                                                " keeps private"}]},
                 ern_typecheck:check(['Main'], PrivateDeclarations, [Interface])).

%% report §11.1: every type the interfaces given name has a declaration
%% among them; the checker fails as the toolchain's own defect where one
%% has none, rather than read it as a built-in type with no fields. A
%% regression test: `==` on such a type was accepted (the log's *A Type
%% Reached Through Another Module's Interface*)
undeclared_type_in_interface_test() ->
    {ok, _, Boxes, _} = ern_typecheck:check_string(['Boxes'],
                                                   "export type Box = Box(f : (Int) -> Int)\n"),
    {ok, MakerDeclarations} = ern_parser:parse_string(
                                "export fn make() : Boxes.Box = Boxes.Box(f = fn(n) = n + 1)\n"),
    {ok, _, Maker, _} = ern_typecheck:check(['Maker'], MakerDeclarations, [Boxes]),
    {ok, MainDeclarations} =
        ern_parser:parse_string("fn same() : Bool = Maker.make() == Maker.make()\n"),
    ?assertMatch({error, [#diagnostic{message = "`==` is not defined on Boxes.Box, which"
                                                " contains a function"}]},
                 ern_typecheck:check(['Main'], MainDeclarations, [Maker, Boxes])),
    ?assertError({interface_names_undeclared_type, "Boxes.Box"},
                 ern_typecheck:check(['Main'], MainDeclarations, [Maker])).

%% report §11.1
errors_are_collected_test() ->
    ?assertEqual(["unknown name a", "unknown name b"],
                 refusals("fn f() = a\nfn g() = b")).

%% report §3.9, §11.1: every expression of the checked AST carries its type
checked_expressions_carry_their_types_test() ->
    {ok, [#fn_declaration{body = #e_binop{type = Type, left = #e_var{type = LeftType}}}], _, _} =
        check("fn double(n : Int) = n * 2"),
    ?assertEqual({tcon, ['Int'], []}, Type),
    ?assertEqual({tcon, ['Int'], []}, LeftType).

%%
%% The example programs
%%

%% report §4.2: an exported declaration is made of the types that cross the
%% boundary with it; a private type in its signature is refused, and an
%% abstract type, whose values cross and whose constructors do not, is not
exported_types_test() ->
    ?assertEqual("start is exported and its type names Msg, which this module keeps private",
                 refusal("type Msg = Ping\nexport fn start() : Address(Msg) ="
                         " spawn(fn() = Unit)")),
    ?assertEqual("Holder is exported and its type names Hidden, which this module keeps private",
                 refusal("type Hidden = Hidden(Int)\nexport type Holder = Holder(Hidden)")),
    ?assertEqual(ok, ok("export type Msg = Ping\nexport fn start() : Address(Msg) ="
                        " spawn(fn() = Unit)")),
    %% an abstract type is how a value crosses without its constructors, and
    %% its fields may name a private type, since they do not cross
    ?assertEqual(ok, ok("export abstract type Box = B(Int)\nexport fn box(n) = B(n)")),
    ?assertEqual(ok, ok("type Hidden = Hidden(Int)\nexport abstract type Box = B(Hidden)\n"
                        "export fn box(n) = B(Hidden(n))")),
    %% the effect names no value: an entry point's mailbox type may be private
    ?assertEqual(ok, ok("type Msg = Ping\nexport fn main() : Unit receiving Msg ="
                        " receive { Ping -> Unit }")).

%% report §4.2
modules_example_test() ->
    Dir = "test/fixtures/programs/modules/",
    {ok, Http} = file:read_file(Dir ++ "net/http.ern"),
    {ok, _, Interface, _} = ern_typecheck:check_string(['Net', 'Http'], Http),
    {ok, MainSource} = file:read_file(Dir ++ "main.ern"),
    {ok, Declarations} = ern_parser:parse_string(MainSource),
    ?assertMatch({ok, _, _, _}, ern_typecheck:check(['Main'], Declarations, [Interface])).

%% report Appendix B, examples/ and test/fixtures/programs/
examples_test_() ->
    Files = [File || File <- filelib:wildcard("examples/**/*.ern")
                                 ++ filelib:wildcard("test/fixtures/programs/*.ern"),
                     hd(filename:basename(File)) =/= $.], % editor artifacts, report §11.1
    %% report §11.1, Appendix G: the libraries' interfaces, as an example
    %% has them on its load path; snake writes with libs/ansi
    LibraryInterfaces = [Interface
                         || Path <- filelib:wildcard("build/libs/*/*.erc"),
                            {ok, Bytes} <- [file:read_file(Path)],
                            {ok, #{interface := Interface}} <- [ern_interface:read(Bytes)]],
    ?assertNotEqual([], LibraryInterfaces),
    [{File, fun() ->
                {ok, Source} = file:read_file(File),
                {ok, Segment} = ern_namespace:segment(filename:basename(File, ".ern")),
                Namespace = [list_to_atom(Segment)],
                {ok, Declarations} = ern_parser:parse_string(Source),
                ?assertMatch({ok, _, _, _},
                             ern_typecheck:check(Namespace, Declarations, LibraryInterfaces))
            end} || File <- Files].

%% report §5.4, §4.6: a local fn sees the bindings in force at its
%% declaration, so a use before the binding it sees is an error even when
%% an earlier binding of the same name exists
local_fn_shadowed_binding_test() ->
    ?assertMatch({error, [#diagnostic{message = "local function f is used before `let x`" ++ _}]},
                 check("fn m() : Int = { let x = 1; let y = f(); let x = 2;"
                       " fn f() : Int = x; y }\n")),
    ?assertMatch({error, [#diagnostic{message = "local function f is used before `let x`" ++ _}]},
                 check("fn m() : Int = { let x = 1; let y = f(); fn f() : Int = g();"
                       " let x = 2; fn g() : Int = x; y }\n")),
    ?assertMatch({ok, _, _, _},
                 check("fn m() : Int = { let x = 1; fn f() : Int = x; let x = 2; f() + x }\n")),
    %% a parameter or inner binding of the same name is not a reference
    ?assertMatch({ok, _, _, _},
                 check("fn m() : Int = { let y = f(3); let x = 2; fn f(x : Int) : Int = x;"
                       " y + x }\n")).

%% report §5.4, §3.4: a local fn's annotation shapes its type before any
%% use, so a local fn that receives nothing may be used before its
%% declaration in a process body
local_fn_annotation_before_use_test() ->
    ?assertMatch({ok, _, _, _},
                 check("fn m() : Int receiving Never = { let b = 5; let early = k();"
                       " fn k() : Int = b + 1; early }\n")).

%% report §4.2: `Prelude.X` is the prelude's X past a module's own X, as a
%% constructor, a pattern, a type, and a value; a match on the prelude's
%% type is checked against the prelude's constructors; `Prelude.` takes one
%% name, and no type takes the name
prelude_namespace_test() ->
    Shadow = "type Last = Fault | Tabbed\n"
             "type RestartLimit = RestartLimit(name : String)\n"
             "fn send(n : Int) : Int = n\n",
    ?assertEqual("(Reason) -> String",
                 type_of(Shadow ++ "export fn describe(e : Reason) = match e {"
                         " Prelude.Fault(t) -> t | _ -> \"here\" }", describe)),
    ?assertEqual("(RestartLimit) -> Int",
                 type_of(Shadow ++ "export fn size(e : Prelude.RestartLimit) ="
                         " match e { Prelude.RestartLimit(restarts = n) -> n | Unlimited -> 0 }",
                         size)),
    ?assertEqual("() -> Reason",
                 type_of(Shadow ++ "export fn other() = Prelude.Fault(\"x\")", other)),
    ?assertEqual(ok, ok(Shadow ++ "fn f(a : Address(String)) : Unit ="
                        " Prelude.send(a, \"x\")")),
    %% the module's own names are untouched
    ?assertEqual(ok, ok(Shadow ++ "fn g() : Int = send(1)\nfn h() : Last = Fault")),
    ?assertEqual("Prelude.Io.println: Prelude takes one name the prelude declares, as"
                 " `Prelude.Some`",
                 refusal("fn f() : Unit = Prelude.Io.println(\"x\")")),
    ?assertEqual("Prelude.Stack.other: Prelude takes one name the prelude declares, as"
                 " `Prelude.Some`",
                 refusal("fn f() : Int = Prelude.Stack.other()")),
    ?assertEqual("unknown constructor Prelude.Nope", refusal("fn f() = Prelude.Nope")),
    ?assertEqual("Prelude names the prelude, and a type may not take it",
                 refusal("type Prelude = P")).

%% report §4.2: `Prelude.X` is written only where the module hides the
%% prelude's X, by a declaration or a binding; elsewhere `X` is the one way
%% to write it. A regression test: `Prelude.Some` was accepted anywhere
prelude_only_where_hidden_test() ->
    Refused = fun(Name) ->
                  "Prelude." ++ Name ++ " is written only where the module hides the prelude's "
                      ++ Name
              end,
    ?assertEqual(Refused("Some"), refusal("fn f() : Option(Int) = Prelude.Some(1)")),
    ?assertEqual(Refused("Reason"), refusal("fn f(w : Prelude.Reason) : Int = 0")),
    ?assertEqual(Refused("send"),
                 refusal("fn f(a : Address(Int)) : Unit = Prelude.send(a, 1)")),
    %% a parameter hides a prelude value as a declaration does
    ?assertEqual(ok, ok("fn f(send : Int, a : Address(Int)) : Unit ="
                        " Prelude.send(a, send)")).

%% report §11.5, §4.2: a type prints plain where the module or the prelude
%% declares it, another module's whole, from the root, and a prelude type a
%% type of the module hides as `Prelude.x`, its own plain
type_names_in_messages_test() ->
    ?assertMatch({error, [#diagnostic{message =
                                  "the argument does not fit f: expected Shape,"
                                  " found Option(Shape)"}]},
                 check("type Shape = Dot\nfn f(s : Shape) : Int = 1\n"
                       "fn g() : Int = f(Some(Dot))\n")),
    ?assertMatch({error, [#diagnostic{message =
                                  "the argument does not fit f: expected Option,"
                                  " found Prelude.Option(Int)"}]},
                 check("type Option = Nothing\nfn f(o : Option) : Int = 1\n"
                       "fn g() : Int = f(List.get([1], 0))\n")),
    {ok, Http} = file:read_file("test/fixtures/programs/modules/net/http.ern"),
    {ok, _, Interface, _} = ern_typecheck:check_string(['Net', 'Http'], Http),
    {ok, Declarations} = ern_parser:parse_string("fn f(r : Net.Http.Request) : Int = 1\n"
                                                 "fn g() : Int = f(1)\n"),
    ?assertMatch({error, [#diagnostic{message =
                                  "the argument does not fit f: expected Net.Http.Request,"
                                  " found Int"}]},
                 ern_typecheck:check(['Main'], Declarations, [Interface])).

%% report §11.5: an unnamed type variable takes no name an annotation's
%% variable keeps, in the type printed and in the signature around the
%% error. A regression test: the signature's `a` printed as `b`, the
%% lambda's variable taking `a`
unnamed_variable_avoids_names_in_use_test() ->
    ?assertEqual("the body does not have the declared result type: expected Int,"
                 " found (b) -> #(b, a)",
                 refusal("fn f2(x : a) : Int = { let g = fn(y) = #(y, x); g }")),
    ?assertEqual("OrderedSet.fromList needs b.compare, at the b of List(b), a type variable no"
                 " requirement can name",
                 refusal("fn f4(xs : List(a)) : List(a) needs a.compare = {\n"
                         "    let build = fn(ys) = OrderedSet.fromList(ys);\n    xs\n}")).

%% report §11.5: an unnamed type variable takes no name the signature
%% around the error writes, where the type printed holds none of the
%% signature's variables, in a mismatch, a capture and a mailbox type. A
%% regression test: each took the signature's `a`
unnamed_variable_avoids_signature_names_test() ->
    ?assertEqual("the body does not have the declared result type: expected Int,"
                 " found (b) -> #(b, c)",
                 refusal("fn f(x : a, ys) : Int = { let g = fn(y) = #(y, ys); g }")),
    ?assertEqual("the function Peer.spawn starts captures x, whose type b= holds a type"
                 " variable",
                 refusal("fn start(x, z : a) : Unit = {\n"
                         "    let _ = Peer.spawn(\"w\", fn() = receive {\n"
                         "        y -> if y == x then Unit else Unit\n    }, 1000);\n"
                         "    Unit\n}\n")),
    ?assertEqual("Peer.spawn starts a process whose mailbox type b is not known whole here",
                 refusal("fn skip() : Unit receiving m = receive { _ -> Unit }\n"
                         "fn start(k, z : a) : Unit = k(Peer.spawn(\"w\", skip, 1000))\n")).

%% report §11.5, §3.9: a type variable prints under its annotation's name;
%% an unnamed one gets a fresh name that avoids the names in use; a use
%% of a value does not inherit the names of its declaration
variable_names_test() ->
    ?assertEqual("(Map(k=, v), k=) -> Option(v)",
                 type_of("export fn get(m : Map(k, v), key : k) : Option(v) = Map.get(m, key)",
                         get)),
    ?assertEqual("(a=, a=) -> Bool",
                 type_of("export fn eq(x : a, y : a) : Bool = x == y", eq)),
    ?assertEqual("() -> Map(a=, b)", type_of("export fn empty() = Map.empty", empty)),
    ?assertEqual("(b, (b) -> a receiving e) -> a receiving e",
                 type_of("export fn ap(x : b, f) = f(x)", ap)),
    ?assertEqual("((a) -> a receiving e, a) -> a receiving e",
                 type_of("export fn twice(f : (a) -> a receiving e, x : a) : a receiving e ="
                         " f(f(x))", twice)).

%% report §4.5, §3.9, §11.5: a `fn` or a lambda whose result annotation
%% writes an effect variable that §3.9 makes none is refused, the signature
%% without `receiving` being the one spelling, a body that sends among them
%% and one that calls `self` without showing the address, which `: T` and no
%% annotation give `() -> Unit`; a variable a parameter's mailbox type or
%% the result names, one the body makes process-only, or one a definition
%% around a local fn or a lambda holds, stands; a restriction the body
%% breaks is named first. Regression tests, written after the code; the
%% restriction's case replaced the reply's, which went with §6.6's
%% obligation
needless_effect_test() ->
    ?assertEqual({"k receives nothing, and `receiving m` names no parameter's mailbox type",
                  "write k's type without `receiving`"},
                 refusal_and_help("fn k() : Int receiving m = 5")),
    ?assertEqual("tell receives nothing, and `receiving m` names no parameter's mailbox type",
                 refusal("fn tell(a : Address(Int)) : Unit receiving m = send(a, 1)\n")),
    ?assertEqual({"f receives nothing, and `receiving m` names no parameter's mailbox type",
                  "write f's type without `receiving`"},
                 refusal_and_help("fn f() : Unit receiving m = kill(Process.fromAddress(self()))")),
    ?assertEqual("w receives nothing, and `receiving m` names no parameter's mailbox type",
                 refusal("fn w(p : Process) : Unit receiving m ="
                         " monitor(p, fn(d) = fault(\"down\"))")),
    ?assertEqual("() -> Unit", type_of("export fn f() : Unit ="
                                       " kill(Process.fromAddress(self()))", f)),
    ?assertEqual("() -> Unit", type_of("export fn f() = kill(Process.fromAddress(self()))", f)),
    ?assertEqual("inner receives nothing, and `receiving m` names no parameter's mailbox type",
                 refusal("fn f() : Int = { fn inner() : Unit receiving m ="
                         " kill(Process.fromAddress(self()));"
                         " inner(); 5 }")),
    ?assertEqual("() -> Address(m) receiving m",
                 type_of("export fn f() : Address(m) receiving m ="
                         " { fn inner() : Unit receiving m = kill(Process.fromAddress(self()));"
                         " inner(); self() }",
                         f)),
    ?assertEqual({"the lambda receives nothing, and `receiving m` names no parameter's"
                  " mailbox type", "write the lambda's type without `receiving`"},
                 refusal_and_help("let f = fn() : Int receiving m = 5")),
    ?assertEqual("the lambda receives nothing, and `receiving m` names no parameter's"
                 " mailbox type",
                 refusal("fn f() : Unit ="
                         " { let k = fn() : Unit receiving m ="
                         " kill(Process.fromAddress(self())); k() }")),
    ?assertEqual("() -> Address(m) receiving m",
                 type_of("export fn f() : Address(m) receiving m ="
                         " { let k = fn() : Unit receiving m ="
                         " kill(Process.fromAddress(self())); k(); self() }", f)),
    ?assertEqual("() -> Address(m) receiving m",
                 type_of("export let me = fn() : Address(m) receiving m = self()", me)),
    ?assertEqual(ok, ok("fn apply(f : () -> Unit receiving m) : Unit receiving m = f()\n"
                        "fn skip() : Unit receiving m = receive { _ -> Unit }\n"
                        "fn me() : Address(m) receiving m = self()\n"
                        "fn k() : Int = 5\n")),
    ?assertEqual("(Int) -> Int, a function type, does not support equality, which equal"
                 " requires of its first argument",
                 refusal("fn equal(a, b) = a == b\n"
                         "fn k(f : (Int) -> Int) : Bool receiving m = equal(f, f)")).

%% report §4.8: an operator is resolved in its definition, and a local fn
%% and a lambda a block `let` binds are definitions of their own, since
%% each is generalized; a lambda passed on belongs to the definition it
%% stands in. A regression test of what the report states
local_helper_over_an_operator_test() ->
    Undetermined = "the operand type of `+` is not determined",
    ?assertEqual(Undetermined,
                 refusal("fn f(x : Int) : Int = { fn add(a, b) = a + b; add(x, 1) }")),
    ?assertEqual(Undetermined,
                 refusal("fn f(x : Int) : Int = { let add = fn(a, b) = a + b; add(x, 1) }")),
    ?assertEqual(ok, ok("fn f(x : Int) : Int ="
                        " { fn add(a : Int, b : Int) = a + b; add(x, 1) }")),
    ?assertEqual(ok, ok("fn f(x : Int) : Int = List.foldLeft([x, 1], 0, fn(acc, n) = acc + n)")).

%% report §3.9, §4.8: a lambda a block `let` binds is a definition, whose
%% operators, negations, orderings, selections and `<-`s are resolved as
%% it ends, before it is generalized, so that a variable one of them still
%% constrains is never quantified: a lambda that applies an operator in an
%% inner lambda whose parameter a later call types gives the type the
%% operator gives, `List(Int)` where `List(String)` is declared, refused as
%% the top-level `let`, the top-level `fn`, the member written out and the
%% annotated parameter always were, and an operand the lambda leaves open
%% is refused at its `let`, whatever calls it later. A regression test:
%% the result was quantified, an `Int` reaching `String.toUpper` and the
%% shell's printer; it does not cover the prompt, whose inputs are typed as
%% a block's statements are
lambda_let_resolves_before_it_generalizes_test() ->
    Declared = fun(Type, Found, Body) ->
                   ?assertEqual("the body does not have the declared result type: expected "
                                ++ Type ++ ", found " ++ Found,
                                refusal("type R = R(x : Int)\n"
                                        "fn apply(f : (Int) -> b, x : Int) : b = f(x)\n"
                                        "fn strings() : " ++ Type ++ " = " ++ Body ++ "\n"))
               end,
    Strings = "List(String)",
    Declared(Strings, "List(Int)", "{ let f = fn(n) = List.map([1], fn(d) = d + n); f(6) }"),
    Declared("String", "Int", "{ let f = fn(n) = apply(fn(d) = n + d, 1); f(6) }"),
    Declared(Strings, "List(Int)", "{ let f = fn(n) = List.map([1, 2], fn(d) = n / d); f(6) }"),
    Declared(Strings, "List(Int)", "{ let f = fn(n) = List.map([1], fn(d) = -d); f(6) }"),
    Declared(Strings, "List(Bool)", "{ let f = fn(n) = List.map([1], fn(d) = d < n); f(6) }"),
    Declared(Strings, "List(Int)",
             "{ let f = fn(n) = List.map([R(x = 1)], fn(d) = d.x); f(6) }"),
    Declared("List(Either(Int, String))", "List(Either(a, Int))",
             "{ let f = fn(n) = List.map([Right(1)], fn(d) = { let x <- d; Right(x) }); f(6) }"),
    Declared(Strings, "List(Ordering)",
             "{ let f = fn(n) = List.map([1], fn(d) = compare(n, d)); f(6) }"),
    Declared("String", "Int", "{ let f = fn(n) = { let g = fn(d : Int) = n + d; g(1) }; f(6) }"),
    Declared(Strings, "List(Int)", "g(6)\nfn g(n) = List.map([1], fn(d) = n + d)"),
    Declared(Strings, "List(Int)", "h(6)\nlet h = fn(n) = List.map([1], fn(d) = n + d)"),
    ?assertEqual("(Int) -> List(Int)",
                 type_of("export fn f(n : Int) = { let g = fn(m) = List.map([1], fn(d) = d + m);"
                         " g(n) }", f)),
    ?assertEqual("the type whose field x is read is not determined",
                 refusal("type R = R(x : Int)\n"
                         "fn f() = { let g = fn(n) = List.map([n], fn(d) = d.x); g(R(x = 1)) }")).

%% A member declared at one instance of its type, whose supply fixes the
%% argument a use leaves open (report §4.8), and a function that needs it.
-define(VEC, "export type Vec(a) = Vec(List(a))\n"
             "fn Vec.compare(Vec(l) : Vec(Int), Vec(r) : Vec(Int)) : Ordering = compare(l, r)\n"
             "fn Vec.+(Vec(l) : Vec(Int), Vec(r) : Vec(Int)) : Vec(Int) = Vec(l <> r)\n"
             "fn total(x : c, y : c) : c needs c.+ = x + y\n").

%% report §4.9, §4.8, §4.6, §5.6, §3.9: a lambda a block's `let` binds is a
%% definition of its own, whose requirements are supplied before it is
%% generalized, so that a member at one instance fixes the lambda's
%% argument there and a call at another type is refused: a requirement of
%% a call, of a member an operator resolves to through a tuple, a list, an
%% `Option` or a derived compare, of a name taken as a value and of a
%% fill; the lambda in parentheses; at a diagonal, which carries the
%% member's equality; and nested in a lambda, a local fn or a top-level
%% `let`. A variable a lambda's annotation names is still every type
%% there, and a member that fixes it is refused at its use (§4.9). A
%% regression test: each built and faulted, the requirement supplied at the
%% enclosing definition's end, after the lambda was generalized over the
%% argument
lambda_let_supplies_before_it_generalizes_test() ->
    Called = fun(Statement) ->
                 ?assertEqual("the argument does not fit mk: expected Int, found String",
                              refusal(?VEC ++ "type Pair(a, b) = Pair(first : a, second : b)"
                                      " derives compare\n"
                                      "type Ops(s) = Ops(sort : (List(s)) -> List(s))\n"
                                      "fn f() : Vec(String) = {\n"
                                      "    let mk = fn(x) = { let v = Vec([x]); " ++ Statement
                                      ++ "; v };\n    mk(\"s\")\n}\n"))
             end,
    Called("let s = List.sort([v, v])"),
    Called("let s = total(v, v)"),
    Called("let s = compare(v, v)"),
    Called("let s = #(v, 1) < #(v, 1)"),
    Called("let s = [v] < [v]"),
    Called("let s = Some(v) < Some(v)"),
    Called("let p = Pair(first = v, second = 1); let s = p < p"),
    Called("let srt = List.sort; let s = srt([v, v])"),
    Called("let s = List.map([[v, v]], List.sort)"),
    Called("let o = Ops(..List); let s = o.sort([v, v])"),
    ?assertEqual("() -> (Int) -> M.Vec(Int)",
                 type_of(?VEC ++ "export fn f() = {\n"
                         "    let mk = (fn(x) = {\n"
                         "        let v = Vec([x]); let s = List.sort([v, v]); v\n"
                         "    });\n"
                         "    mk\n}\n", f)),
    Rigid = "List.sort needs Vec(b).compare : (Vec(b), Vec(b)) -> Ordering, and the member's"
            " type is (Vec(Int), Vec(Int)) -> Ordering",
    ?assertEqual(Rigid, refusal(?VEC ++ "fn f() : Vec(String) = {\n"
                                "    let mk : (b) -> Vec(b) ="
                                " fn(x) = { let v = Vec([x]); let s = List.sort([v, v]); v };\n"
                                "    mk(\"s\")\n}\n")),
    ?assertEqual(Rigid, refusal(?VEC ++ "fn f() : Vec(String) = {\n"
                                "    let mk = fn(x : b) = { let v = Vec([x]); let s = List.sort([v,"
                                " v]); v };\n"
                                "    mk(\"s\")\n}\n")),
    Two = "type Two(a, b) = Two(first : a, second : b)\n"
          "fn Two.compare(l : Two(a, a), r : Two(a, a)) : Ordering =\n"
          "    if l.first == r.second then Equal else Less\n",
    Diagonal = "let mk = fn(x, y) = { let p = Two(first = x, second = y);"
               " let s = List.sort([p, p]); 1 };\n",
    ?assertEqual("the argument does not fit mk: expected Int, found String",
                 refusal(Two ++ "fn f() : Int = {\n    " ++ Diagonal ++ "    mk(1, \"s\")\n}\n")),
    ?assertEqual("() -> Int, a function type, does not support equality, which mk requires of"
                 " its first argument",
                 refusal(Two ++ "fn f() : Int = {\n    " ++ Diagonal
                         ++ "    mk(fn() = 1, fn() = 2)\n}\n")),
    Nested = fun(Name, Body) ->
                 ?assertEqual("the argument does not fit " ++ Name ++ ": expected Int, found"
                              " String",
                              refusal(?VEC ++ Body))
             end,
    Sorted = "{ let v = Vec([x]); List.sort([v, v]) }",
    Nested("outer", "fn f() : List(Vec(String)) = {\n"
                    "    let outer = fn(x) = { let inner = fn() = " ++ Sorted ++ "; inner() };\n"
                    "    outer(\"s\")\n}\n"),
    Nested("outer", "fn f() : List(List(Vec(String))) = {\n"
                    "    let outer = fn(x) = List.map([1], fn(i) = " ++ Sorted ++ ");\n"
                    "    outer(\"s\")\n}\n"),
    Nested("outer", "fn f() : List(Vec(String)) = {\n"
                    "    fn outer(y) = { let mk = fn(x) = " ++ Sorted ++ "; mk(y) };\n"
                    "    outer(\"s\")\n}\n"),
    Nested("mk", "let top : List(Vec(String)) = {\n"
                 "    let mk = fn(x) = " ++ Sorted ++ ";\n"
                 "    mk(\"s\")\n}\n"),
    ?assertEqual("the argument does not fit List.map: expected (String) -> b, found (Int) ->"
                 " List(Vec(Int))",
                 refusal(?VEC ++ "fn f() : List(List(Vec(String))) ="
                         " List.map([\"s\"], fn(y) = { let mk = fn(x) = " ++ Sorted
                         ++ "; mk(y) })\n")).

%% report §4.9, Appendix E.1, E.12, §8.7: a `show`, an `Io.debug`, a
%% `Foreign.term` and a `Peer.spawn` in a lambda a block's `let` binds read
%% their type as the lambda ends, after a requirement before them has fixed
%% it, so the lambda's type is fixed and a call at another type is refused.
%% A regression test: each built, a `String` shown as an `Int` and read at
%% `Int` as a term
lambda_let_shows_before_it_generalizes_test() ->
    Called = fun(Name, Read) ->
                 ?assertEqual("the argument does not fit " ++ Name ++ ": expected Int, found"
                              " String",
                              refusal(?VEC ++ "fn f() : Unit = {\n"
                                      "    let " ++ Name ++ " = fn(x) = { let v = Vec([x]);"
                                      " let s = List.sort([v]); " ++ Read ++ " };\n"
                                      "    let r = " ++ Name ++ "(\"s\");\n    Unit\n}\n"))
             end,
    Called("mk", "Io.show(#(x, v))"),
    Called("mk", "Io.debug(x)"),
    Called("mk", "Foreign.term(x)"),
    Called("go", "Peer.spawn(\"p\", fn() = Io.println(Io.show(x)), 100)"),
    ?assertEqual("the argument does not fit g: expected Int, found String",
                 refusal(?VEC ++ "fn sh(y : b) : String needs b.show = {\n"
                         "    let g = fn(x) = { let v = Vec([x]); let s = List.sort([v]);"
                         " Io.show(#(x, y)) };\n    g(\"s\")\n}\n")).

%% report §4.9, §3.9, Appendix E.1, E.12: a requirement, a `show` or a
%% `Foreign.term` in a lambda a block's `let` binds, at a local it captures
%% that a later statement of the block fixes, is refused as the lambda
%% ends, as in a local fn named before that statement; a local fn that
%% nothing names is inferred after the block's last expression (§5.4), and
%% builds. A lambda whose parameter's annotation fixes the requirement's
%% variable, one used at two types that needs nothing, and an operator on
%% the member's type itself build. Written with the code: each lambda
%% built, the supply read at the enclosing definition's end
lambda_let_captured_local_test() ->
    Captured = fun(Use, Later) ->
                   Lambda = refusal_and_help("fn f() : Unit = {\n    let xs = [];\n"
                                             "    let th = fn() = " ++ Use ++ ";\n"
                                             "    let ys = " ++ Later ++ " :: xs;\n    Unit\n}\n"),
                   Local = refusal_and_help("fn f() : Unit = {\n    let xs = [];\n"
                                            "    fn th() = " ++ Use ++ ";\n    let _ = th;\n"
                                            "    let ys = " ++ Later ++ " :: xs;\n    Unit\n}\n"),
                   ?assertEqual(element(1, Local), element(1, Lambda)),
                   ?assertEqual(ok, ok("fn f() : Unit = {\n    let xs = [];\n"
                                       "    fn th() = " ++ Use ++ ";\n"
                                       "    let ys = " ++ Later ++ " :: xs;\n    Unit\n}\n")),
                   Lambda
               end,
    ?assertMatch({"the type List(a) is not known whole here, and Io.show writes a value by its"
                  " type", _},
                 Captured("Io.show(xs)", "1")),
    ?assertMatch({"Io.debug needs List(a).show, and Io.show writes a type known whole, or a"
                  " requirement's type variable", _},
                 Captured("Io.debug(xs)", "1")),
    ?assertEqual({"List.sort needs a.compare, at the a of List(a), a type variable no"
                  " requirement can name",
                  "annotate the value where it is bound"},
                 Captured("List.sort(xs)", "1")),
    ?assertMatch({"the type List(a) is not known whole here, and Foreign.term gives foreign code"
                  " a value by its type", _},
                 Captured("Foreign.term(xs)", "1")),
    ?assertEqual(ok, ok(?VEC ++ "fn f() : List(Vec(Int)) = {\n"
                        "    let mk = fn(x : Int) = { let v = Vec([x]); List.sort([v, v]) };\n"
                        "    mk(1)\n}\n")),
    ?assertEqual(ok, ok("fn f() : #(Int, String) = { let id = fn(x) = x; #(id(1), id(\"s\")) }\n")),
    ?assertEqual("() -> (Int) -> Bool",
                 type_of(?VEC ++ "export fn f() = { let lt = fn(x) = Vec([x]) < Vec([x]); lt }\n",
                         f)).

%% report §5.7, Appendix A: a construction is a value and no call, so the
%% pipe applies a bare constructor and does not fill a construction. A
%% regression test: the refusals named the callee or a missing field and
%% not the pipe
pipe_into_construction_test() ->
    Source = "type W = W(a : Int, b : Int)\n",
    ?assertEqual(ok, ok("fn f() : Option(Int) = 1 |> Some")),
    Refused = "a construction is a value, not a call, and `|>` does not fill it",
    ?assertEqual(Refused, refusal("fn f() : Option(Int) = 1 |> Some(2)")),
    ?assertEqual(Refused, refusal(Source ++ "fn f() : W = 1 |> W(b = 2)")).

%% report §5.7: a lambda, an `if` and a pipe in parentheses, and an
%% expression with a binary operator, are values the pipe applies; a pipe
%% in parentheses is typed as the call it is before it is applied. A
%% regression test, of the fill of a parenthesized pipe
pipe_into_value_test() ->
    Source = "fn h(a : Int) : (Int) -> Int = fn(b) = a - b\n"
             "fn g(a : Int, b : Int) : Int = a - b\n"
             "type D = D(Int)\n"
             "fn D.+(D(a), D(b)) : (Int) -> Int = fn(c) = a + b + c\n",
    ?assertEqual(ok, ok(Source ++ "fn f() : Int = 10 |> (3 |> h)")),
    ?assertEqual(ok, ok(Source ++ "fn f(c : Bool) : Int = 10 |> (if c then h(1) else h(2))")),
    ?assertEqual(ok, ok(Source ++ "fn f() : Int = 10 |> D(1) + D(2)")),
    ?assertEqual("g takes 2 arguments, not 1", refusal(Source ++ "fn f() : Int = 10 |> (3 |> g)")).

%% report §5.7: the piped value must fit the target's first argument
pipe_type_test() ->
    ?assertEqual("(String) -> Int",
                 type_of("export fn n(s : String) = s |> String.trim |> String.size", n)),
    ?assertMatch("the argument does not fit String.size: expected String, found Int",
                 refusal("fn n() = 1 |> String.size")).

%% report §6.8: a `receiving Never` root is called only where the mailbox
%% is Never; a helper that receives nothing is called from either
never_root_test() ->
    Root = "fn root() : Unit receiving Never = Io.println(\"x\")\n",
    ?assertEqual("root needs mailbox Never, and the mailbox here is Msg",
                 refusal("type Msg = Go\n" ++ Root ++ "fn p() : Unit receiving Msg = root()")),
    ?assertEqual(ok, ok(Root ++ "fn q() : Unit receiving Never = root()")),
    ?assertEqual("() -> Unit receiving Never", type_of(Root ++ "export fn r() = root()", r)),
    ?assertEqual(ok, ok("type Msg = Go\nfn helper() : Unit = Io.println(\"x\")\n"
                        "fn p() : Unit receiving Msg = helper()\n"
                        "fn q() : Unit receiving Never = helper()")).

%%
%% Holes (report §2.5)
%%

%% report §2.5: an interpolation is a String, and a hole takes a String, a
%% Char, an Int, a Float, a Bool and a Path, a field selected from a record
%% at any depth, and a qualified name
hole_types_test() ->
    [?assertEqual({Type, "(" ++ Type ++ ") -> String"},
                  {Type, type_of("export fn f(x : " ++ Type ++ ") = \"x is \\{x}\"", f)})
     || Type <- ["String", "Char", "Int", "Float", "Bool", "Path"]],
    ?assertEqual(ok, ok("type Inner = Inner(port : Int)\n"
                        "type Outer = Outer(inner : Inner, name : String)\n"
                        "fn f(o : Outer) : String =\n"
                        "    \"\\{o.name}:\\{o.inner.port}/\\{Float.pi}\"\n")),
    ?assertEqual(ok, ok("let count = 3\nlet text = \"count is \\{count}\"\n")).

%% report §4.8, §2.5: a hole whose type a later use in its definition
%% fixes is resolved at the definition's end, a field's among them, and so
%% is one in a lambda, which belongs to the definition it stands in
hole_resolved_at_the_end_test() ->
    ?assertEqual(ok, ok("fn f(x) : String = { let s = \"x is \\{x}\"; let n : Int = x; s }\n")),
    ?assertEqual(ok, ok("type Line = Line(total : Int)\n"
                        "fn f(line) : String = {\n"
                        "    let s = \"total \\{line.total}\";\n"
                        "    let l : Line = line;\n"
                        "    s\n"
                        "}\n")),
    ?assertEqual(ok, ok("fn f(n : Int) : List(String) = List.map([n], fn(x) = \"\\{x}!\")\n")).

%% report §2.5, §11.5: a hole of another type is a type error at its name,
%% or at its selector, naming the six types and the hole's type, whose help
%% writes Io.show
hole_of_another_type_test() ->
    ?assertEqual({"`\\{items}` needs a String, a Char, an Int, a Float, a Bool or a Path, and"
                  " items is a List(Int)",
                  "write its text first, `let text = Io.show(items)`"},
                 refusal_and_help("fn f(items : List(Int)) : String = \"items \\{items}\"")),
    ?assertEqual("`\\{o}` needs a String, a Char, an Int, a Float, a Bool or a Path, and o is an"
                 " Option(Int)",
                 refusal("fn f(o : Option(Int)) : String = \"\\{o}\"")),
    #diagnostic{span = {1, 45, {1, 50}}} =
        diagnostic("fn f(items : List(Int)) : String = \"items \\{items}\""),
    Selected = "type Line = Line(parts : List(Int))\n"
               "fn f(line : Line) : String = \"\\{line.parts}!\"\n",
    #diagnostic{span = {2, 38, {2, 43}}, message = Message} = diagnostic(Selected),
    ?assertEqual("`\\{line.parts}` needs a String, a Char, an Int, a Float, a Bool or a Path, and"
                 " line.parts is a List(Int)", Message),
    %% a type the definition fixes later is refused at its end
    ?assertEqual("`\\{x}` needs a String, a Char, an Int, a Float, a Bool or a Path, and x is a"
                 " tuple, #(Int, Int)",
                 refusal("fn f(x) : String = { let s = \"\\{x}\"; let t : #(Int, Int) = x; s }")).

%% report §2.5, §11.5: a hole of a function or a tuple names its kind
%% before its type, a function's effect printed as its type is, and a
%% named type keeps its article
hole_of_another_kind_test() ->
    Needs = "needs a String, a Char, an Int, a Float, a Bool or a Path, and ",
    ?assertEqual({"`\\{g}` " ++ Needs ++ "g is a function, () -> Unit",
                  "write its text first, `let text = Io.show(g)`"},
                 refusal_and_help("fn f(g : () -> Unit) : String = \"\\{g}\"")),
    ?assertEqual("`\\{g}` " ++ Needs ++ "g is a function, (Int) -> Unit receiving Msg",
                 refusal("type Msg = Go\n"
                         "fn f(g : (Int) -> Unit receiving Msg) : String = \"\\{g}\"")),
    ?assertEqual("`\\{pair}` " ++ Needs ++ "pair is a tuple, #(Int, String)",
                 refusal("fn f(pair : #(Int, String)) : String = \"\\{pair}\"")),
    ?assertEqual("`\\{items}` " ++ Needs ++ "items is a List(Int)",
                 refusal("fn f(items : List(Int)) : String = \"\\{items}\"")).

%% report §2.5, §11.5: a hole of a type whose own module's `toString`
%% takes it and answers a String has the help that writes that call on the
%% hole's text, the module in its shortest form where the error stands: a
%% library's type, another module's and the module's own, a field's and a
%% type its definition fixes later among them; the message is a hole's
hole_of_a_type_with_to_string_test() ->
    Needs = "needs a String, a Char, an Int, a Float, a Bool or a Path, and ",
    ?assertEqual({"`\\{reference}` " ++ Needs ++ "reference is a Uri.Reference",
                  "write its text first, `let text = Uri.toString(reference)`"},
                 refusal_and_help_against([uri_interface()],
                                          "fn f(reference : Uri.Reference) : String ="
                                          " \"at \\{reference}\"\n")),
    ?assertEqual({"`\\{money}` " ++ Needs ++ "money is a Money.Money",
                  "write its text first, `let text = Money.toString(money)`"},
                 refusal_and_help_against([money_interface()],
                                          "fn f(money : Money.Money) : String ="
                                          " \"costs \\{money}\"\n")),
    ?assertEqual({"`\\{money}` " ++ Needs ++ "money is a Money",
                  "write its text first, `let text = toString(money)`"},
                 refusal_and_help(?MONEY "fn f(money : Money) : String = \"\\{money}\"\n")),
    ?assertEqual({"`\\{item.price}` " ++ Needs ++ "item.price is a Money",
                  "write its text first, `let text = toString(item.price)`"},
                 refusal_and_help(?MONEY "type Item = Item(price : Money)\n"
                                  "fn f(item : Item) : String = \"\\{item.price}\"\n")),
    ?assertEqual({"`\\{x}` " ++ Needs ++ "x is a Money",
                  "write its text first, `let text = toString(x)`"},
                 refusal_and_help(?MONEY "fn f(x) : String = {\n"
                                  "    let s = \"\\{x}\";\n"
                                  "    let m : Money = x;\n"
                                  "    s\n}\n")).

%% report §2.5: a hole takes its type's toString by its qualified name at
%% the type §2.5 fixes, with no module named, which is the type the
%% standard library's interface gives the function
hole_to_string_scheme_test() ->
    Env = ern_typecheck:prelude_env(),
    [?assertEqual({Name, ern_typecheck:global_scheme([Name, toString], Env)},
                  {Name, ern_typecheck:to_string_scheme(Name)})
     || Name <- ['Char', 'Int', 'Float', 'Bool', 'Path']].

%% report §4.8, §3.9, §11.5: a hole whose type nothing in its definition
%% fixes asks for an annotation, at its name, with §4.8's help: the
%% parameter's, the local's, and otherwise the request to annotate the
%% value where it is bound
hole_not_determined_test() ->
    ?assertEqual({"the type of `\\{name}` is not determined",
                  "annotate the parameter, `name : ...`"},
                 refusal_and_help("fn greet(name) = \"hello \\{name}\"")),
    #diagnostic{span = {1, 27, {1, 31}}} = diagnostic("fn greet(name) = \"hello \\{name}\""),
    ?assertEqual({"the type of `\\{name}` is not determined",
                  "annotate the local, `let name : ... = ...`"},
                 refusal_and_help("fn greet() : String =\n"
                                  "    { let name = fault(\"x\"); \"\\{name}\" }")),
    ?assertEqual({"the type of `\\{x}` is not determined", "annotate the value where it is bound"},
                 refusal_and_help("fn f(g) : String = match g() { x -> \"\\{x}\" }")),
    %% a local function's hole is its own, whatever calls it
    ?assertEqual({"the type of `\\{y}` is not determined", "annotate the parameter, `y : ...`"},
                 refusal_and_help("fn f(x : Int) : String = { fn g(y) = \"\\{y}\"; g(x) }")).

%% report §4.8, §4.9, §2.5: no requirement reaches a hole, so a value of a
%% type variable of the signature is refused, `needs a.show` or not; the
%% help writes its text with Io.show under that requirement
hole_of_signature_variable_test() ->
    Expected = {"`\\{x}` needs a String, a Char, an Int, a Float, a Bool or a Path, and x is a"
                " value of a, a type variable of f's signature",
                "under `needs a.show`, write its text first, `let text = Io.show(x)`"},
    ?assertEqual(Expected, refusal_and_help("fn f(x : a) : String = \"x is \\{x}\"")),
    ?assertEqual(Expected,
                 refusal_and_help("fn f(x : a) : String needs a.show = \"x is \\{x}\"")).

%% report §2.5, §11.5: a name in a hole nothing binds is unknown at its
%% column inside the string, and a field the type lacks is §3.5's error
%% at the selector
hole_errors_inside_the_string_test() ->
    #diagnostic{span = {1, 24, {1, 29}}, message = "unknown name count"} =
        diagnostic("fn f() : String = \"a \\{count}\""),
    #diagnostic{span = {2, 29, {2, 30}}, message = "R has no field b"} =
        diagnostic("type R = R(a : Int)\nfn f(r : R) : String = \"\\{r.b}\""),
    #diagnostic{span = {1, 22, {1, 31}}, message = "unknown name Prelude.x"} =
        diagnostic("fn f() : String = \"\\{Prelude.x}\"").

%% report §11.5: a hole of a type a failed definition left open is that
%% definition's error alone
hole_of_failed_definition_test() ->
    ?assertMatch([_], refusals("let bad = 1 + \"a\"\nfn f() : String = \"\\{bad}\"\n")).

%% report §6.3, §2.5: an interpolation is no operand of a `receive`
%% guard, refused as `<>` is; a `match` guard takes it
interpolation_in_guards_test() ->
    Refused = {"a comparison in a `receive` guard compares variables, top-level lets, their"
               " fields, literals, and nullary constructors", "receive the message and `match` it"},
    ?assertEqual(Refused,
                 refusal_and_help("fn f(s : String) : Unit receiving String =\n"
                                  "    receive { m when m == \"a\\{s}\" -> Unit }\n")),
    ?assertEqual(Refused,
                 refusal_and_help("fn f(s : String) : Unit receiving String =\n"
                                  "    receive { m when m == \"a\" <> s -> Unit }\n")),
    ?assertEqual(ok, ok("fn f(s : String, m : String) : Bool =\n"
                        "    match m { x when x == \"a\\{s}\" -> true | _ -> false }\n")).

%%
%% Error placement (report §11.5)
%%

%% The first diagnostic, whole.
diagnostic(Text) ->
    {error, [Diagnostic | _]} = check(Text),
    Diagnostic.

%% report §11.5: a mismatch is reported at the leaf that has the wrong
%% type, not at the enclosing expression, and the label names the
%% declaration that fixed the expectation
leaf_placement_test() ->
    Cases =
        [%% the else branch of an `if` in a declared body: the span is the
         %% literal
         {"fn f(b : Bool) : Int =\n    if b then 1 else \"x\"\n",
          "the body does not have the declared result type: expected Int, found String",
          {2, 22, {2, 25}}, [{{1, 18, {1, 21}}, "result type Int declared here"}]},
         %% the last statement of a block
         {"fn f() : Int = { let x = 1; \"x\" }\n",
          "the body does not have the declared result type: expected Int, found String",
          {1, 29, {1, 32}}, [{{1, 10, {1, 13}}, "result type Int declared here"}]},
         %% a match clause: the second clause against the first
         {"fn f(n : Int) = match n { 0 -> 1 | _ -> \"x\" }\n",
          "the clauses must have one type: expected Int, found String",
          {1, 41, {1, 44}}, [{{1, 32, {1, 33}}, "the first clause has type Int"}]},
         %% the else branch against the then branch when nothing outside
         %% fixed the type
         {"fn f(b : Bool) = if b then 1 else \"x\"\n",
          "the branches of `if` must have one type: expected Int, found String",
          {1, 35, {1, 38}}, [{{1, 28, {1, 29}}, "the then branch has type Int"}]},
         %% a call argument, at the argument, labeled with the callee's type
         {"fn f(x : Int) = x\nfn g() = f(\"x\")\n",
          "the argument does not fit f: expected Int, found String",
          {2, 12, {2, 15}}, [{{2, 10, {2, 11}}, "f : (Int) -> Int"}]},
         %% a binary operator: the right operand, labeled with the left's type
         {"fn f() = 1 + \"x\"\n",
          "both operands of `+` must have the same type: expected Int, found String",
          {1, 14, {1, 17}}, [{{1, 10, {1, 11}}, "the left operand has type Int"}]},
         %% a list element against the first
         {"fn f() = [1, \"x\"]\n",
          "list elements must have one type: expected Int, found String",
          {1, 14, {1, 17}}, [{{1, 11, {1, 12}}, "the first element has type Int"}]},
         %% an annotated `let` in a block: the value, labeled with the
         %% annotation
         {"fn f() = { let x : Int = \"x\"; x }\n",
          "the value does not have the declared type: expected Int, found String",
          {1, 26, {1, 29}}, [{{1, 20, {1, 23}}, "declared Int here"}]},
         %% a pattern against the value matched
         {"fn f(n : Int) = match n { Some(x) -> x }\n",
          "the pattern does not fit the value: expected Int, found Option(a)",
          {1, 27, {1, 34}}, [{{1, 23, {1, 24}}, "the value matched has type Int"}]},
         %% a `let` pattern against its value, the value's type expected; a
         %% regression test, the two having been printed the other way
         %% round, and another, the type found having been named with the
         %% pattern's own names
         {"fn f() : Int = {\n    let #(a, b) = 1;\n    a\n}\n",
          "the pattern does not fit the value: expected Int, found #(c, d)",
          {2, 9, {2, 16}}, [{{2, 19, {2, 20}}, "the value has type Int"}]},
         %% a `<-` pattern against the value inside, at the pattern and
         %% labeled at the value; a regression test too, the error having
         %% stood at the `let`, unlabeled and turned round
         {"fn f(o : Option(Int)) : Option(Int) = {\n    let #(a, b) <- o;\n"
          "    Some(a)\n}\n",
          "the pattern does not fit the value inside the sum type: expected Int, found #(c, d)",
          {2, 9, {2, 16}}, [{{2, 20, {2, 21}}, "the value inside has type Int"}]}],
    [?assertEqual({Source, Message, Span, Labels},
                  {Source, Diagnostic#diagnostic.message, Diagnostic#diagnostic.span,
                   Diagnostic#diagnostic.labels})
     || {Source, Message, Span, Labels} <- Cases, Diagnostic <- [diagnostic(Source)]].

%% report §11.5, Appendix A's ParenType: an annotation in parentheses is
%% labeled whole, its parentheses with it, nested ones too. A regression
%% test: the label began at the type inside, a column late
parenthesized_annotation_labeled_whole_test() ->
    ?assertEqual("example.ern:2:31: [type-mismatch] the body does not have the declared result"
                 " type: expected (Int) -> Msg, found (Int) -> Int\n"
                 "1 | type Msg = Got(Int)\n"
                 "2 | fn maker() : ((Int) -> Msg) = fn(n : Int) = n\n"
                 "  |              -------------- result type (Int) -> Msg declared here\n"
                 "  |                               ^^^^^^^^^^^^^^^\n"
                 "  | = help: the types differ at Msg and Int\n",
                 printed("type Msg = Got(Int)\n"
                         "fn maker() : ((Int) -> Msg) = fn(n : Int) = n\n")),
    Annotated = diagnostic("fn f() = { let x : ((Int)) = \"x\"; x }\n"),
    ?assertEqual([{{1, 20, {1, 27}}, "declared Int here"}], Annotated#diagnostic.labels).

%% report §11.5: the message shows the whole types; when they differ
%% inside, the help line names the differing part
differing_part_test() ->
    Diagnostic = diagnostic("fn f(xs : List(Int)) = xs\nfn g() = f([\"x\"])\n"),
    ?assertEqual("the argument does not fit f: expected List(Int), found List(String)",
                 Diagnostic#diagnostic.message),
    ?assertEqual("the types differ at Int and String", Diagnostic#diagnostic.help),
    ?assertEqual(undefined, (diagnostic("fn f() = 1 + \"x\"\n"))#diagnostic.help).

%% report §11.5: where the whole types differ, and the expected type has
%% one constructor, visible there, whose one positional field is of the
%% found type, the help line writes the constructor, at each site a
%% mismatch has: an argument, an annotation, a result, a field, a pattern,
%% an element and an operand. It writes the constructor as the site
%% would, the prelude's one the module hides as `Prelude.`, and a
%% parameter of the type is of the type expected. None where the type has
%% several constructors or a named field, where the field is of another
%% type, where an annotation's variable would stand for one type, or where
%% the types differ inside, whose part the help names
constructor_mends_a_mismatch_test() ->
    Help = fun(Text) -> element(2, refusal_and_help(Text)) end,
    Path = "write `Path(...)`",
    ?assertEqual({"the argument does not fit Fs.write: expected Path, found String", Path},
                 refusal_and_help("fn f() : Either(Io.Error, Unit) = {\n"
                                  "    let path = \"out.txt\";\n"
                                  "    Fs.write(path, <<>>, 1000)\n}\n")),
    [?assertEqual({Source, Path}, {Source, Help(Source)})
     || Source <- ["fn takes(p : Path) : Int = 1\nfn f() : Int = takes(\"x\")\n",
                   "fn f() : Int = { let p : Path = \"x\"; 1 }\n",
                   "fn f() : Path = \"x\"\n",
                   "type Request = Request(path : Path)\n"
                   "fn f() : Request = Request(path = \"x\")\n",
                   "fn f(p : Path) : Int = match p { \"x\" -> 1 | _ -> 2 }\n",
                   "fn f() : List(Path) = [Path(\"a\"), \"b\"]\n",
                   "fn f() : Path = Path(\"a\") <> \"b\"\n",
                   "fn f(p : Path) : Bool = p == \"x\"\n"]],
    ?assertEqual("write `Meters(...)`",
                 Help("type Meters = Meters(Float)\nfn f() : Meters = 1.5\n")),
    ?assertEqual("write `Box(...)`",
                 Help("type Box(a) = Box(a)\nfn f() : Box(Int) = 1\n")),
    ?assertEqual("write `Prelude.Path(...)`",
                 Help("type Path = Path(Int)\nfn f() : Prelude.Path = \"x\"\n")),
    [?assertEqual({Source, undefined}, {Source, Help(Source)})
     || Source <- ["fn f() : Option(Int) = 1\n",
                   "type Meters = Meters(value : Float)\nfn f() : Meters = 1.5\n",
                   "type Box(a) = Box(a)\nfn f() : Box(Int) = \"x\"\n",
                   "type Box(a) = Box(a)\nfn f(x : Int) : Box(a) = x\n",
                   "fn f(x : Int) : Path = x\n"]],
    ?assertEqual("the types differ at Path and String",
                 Help("fn many(ps : List(Path)) : Int = 1\nfn f() : Int = many([\"x\"])\n")).

%% report §11.5, §4.4: the constructor the help writes is visible at the
%% site: another module's in its qualified name, and an abstract type's
%% from no module but its own
constructor_help_of_another_module_test() ->
    Checked = fun(Units) ->
                  {ok, _, Interface, _} =
                      ern_typecheck:check_string(['Units'],
                                                 Units ++ "export fn size(m : Meters) : Int = 1\n"),
                  {ok, Named} = ern_parser:parse_string("fn f() : Int = Units.size(1.5)\n"),
                  {error, [#diagnostic{help = Help}]} =
                      ern_typecheck:check(['M'], Named, [Interface]),
                  Help
              end,
    ?assertEqual("write `Units.Meters(...)`", Checked("export type Meters = Meters(Float)\n")),
    ?assertEqual(undefined, Checked("export abstract type Meters = Meters(Float)\n")),
    ?assertEqual("write `Meters(...)`",
                 element(2, refusal_and_help("export abstract type Meters = Meters(Float)\n"
                                             "fn f() : Meters = 1.5\n"))).

%% report §11.5: where the whole types differ, and the found type is an
%% `Either` whose second argument, or an `Option` whose argument, is the
%% expected type by unification, the help line says where the value is, at
%% an argument, an operand, a `let`'s annotation, a result and a field.
%% None where the expected type is an `Either` or an `Option`, where the
%% argument is a variable alone, as `None`'s is, where it would bind an
%% annotation's variable, and at a pattern, whose type is no value's
the_value_in_its_either_or_its_option_test() ->
    Help = fun(Text) -> element(2, refusal_and_help(Text)) end,
    Right = "the value is in the `Right`: take it out with a `match`, or with `<-` in a function"
            " that answers an `Either`",
    Some = "the value is in the `Some`: take it out with a `match`, or with `<-` in a function"
           " that answers an `Option`",
    ?assertEqual({"the argument does not fit send: expected Address(a), found"
                  " Either(Io.Error, Address(Int))", Right},
                 refusal_and_help("fn f(far : Either(Io.Error, Address(Int))) : Unit ="
                                  " send(far, 1)\n")),
    [?assertEqual({Source, Some}, {Source, Help(Source)})
     || Source <- ["fn f(o : Option(Int)) : Int = 1 + o\n",
                   "fn f(o : Option(Int)) : Int = { let n : Int = o; n }\n",
                   "fn f(o : Option(Int)) : Int = o\n",
                   "type R = R(n : Int)\nfn f(o : Option(Int)) : R = R(n = o)\n",
                   "fn f(o : Option(List(Int))) : Int = List.size(o)\n"]],
    ?assertEqual(Right, Help("fn f(e : Either(String, Int)) : Int = e\n")),
    [?assertEqual({Source, undefined}, {Source, Help(Source)})
     || Source <- ["fn f(e : Either(String, Option(Int))) : Option(Int) = e\n",
                   "fn f(o : Option(Either(String, Int))) : Either(String, Int) = o\n",
                   "fn f() : Int = None\n",
                   "fn f() : Int = Left(\"no\")\n",
                   "fn f(o : Option(List(Int)), g : (List(a)) -> Unit) : Unit = g(o)\n",
                   "fn f(n : Int) : Int = match n { Some(0) -> 1 | _ -> 2 }\n",
                   "type Box = Box(Int)\n"
                   "fn f(b : Box) : Int = match b { Box(Right(0)) -> 1 | _ -> 2 }\n",
                   "fn f() : Option(Int) = 1\n"]].

%% report §11.5: a help names the fix, and the span covers the error
%% alone. A regression test (the log's *The Review's Fixes, First Round*),
%% written after the code, where a help led back to the error it came
%% from, gave the reason, or fitted another case, a label was missing, and
%% spans covered a declaration or a construction whole; it does not cover a
%% member whose shape breaks by its `receiving`, nor the help for an
%% operator, not `compare`, that a type lacks
helps_and_spans_test() ->
    ?assertEqual("export Box, or export it as `export abstract type Box` so that its"
                 " constructors stay private",
                 (diagnostic("type Box = Box(Int)\nexport fn f() : Box = Box(1)\n"))
                     #diagnostic.help),
    ?assertEqual("export Handle",
                 (diagnostic("foreign type Handle\nforeign fn open() : Handle = \"m:o/0\"\n"
                             "export fn f() : Handle = open()\n"))#diagnostic.help),
    Body = diagnostic("fn main() : Int = {\n    fn g() = {\n        let y = h();\n"
                      "        let x = h() + 1;\n        x\n    };\n"
                      "    fn h() = { let _ = g(); \"a\" };\n    g()\n}\n"),
    ?assertEqual([{{4, 17, {4, 20}}, "this use gives h's result as Int"}],
                 Body#diagnostic.labels),
    %% report §11.5: the parameter the call lacks, as its declaration
    %% names it (a_call_short_of_arguments_test)
    ?assertEqual("a call supplies all the arguments; this one lacks `b : Int`",
                 (diagnostic("fn g(a : Int, b : Int) : Int = a\nfn f() : Int = g(1)\n"))
                     #diagnostic.help),
    ?assertEqual(undefined,
                 (diagnostic("fn g(a : Int) : Int = a\nfn f() : Int = g(1, 2)\n"))
                     #diagnostic.help),
    ?assertEqual("pass the values as one tuple, `g(#(..., ...))`",
                 (diagnostic("fn g(p : #(Int, Int)) : Int = 1\nfn f() : Int = g(1, 2)\n"))
                     #diagnostic.help),
    ?assertEqual({3, 31, {3, 36}},
                 (diagnostic("type Point = Point(x : Int)\n\n"
                             "fn f() : Point = Point(x = 1, y = 2)\n"))#diagnostic.span),
    ?assertEqual({1, 18, {1, 19}}, (diagnostic("fn f() : Bool = !1\n"))#diagnostic.span),
    ?assertEqual({3, 23, {3, 30}},
                 (diagnostic("type Money = Money(Int)\n\n"
                             "fn Money.+(a : Money, b : Int) : Money = a\n"))#diagnostic.span),
    ?assertEqual({1, 4, {1, 16}},
                 (diagnostic("fn Color.negate(n : Int) : Int = n\n"))#diagnostic.span),
    ?assertEqual({1, 6, {1, 13}}, (diagnostic("type Prelude = Prelude\n"))#diagnostic.span),
    ?assertEqual("hold it in a type of your own that declares `compare`",
                 (diagnostic("fn f(m : Map(Int, Int)) : Int =\n"
                             "    OrderedSet.size(OrderedSet.fromList([m]))\n"))
                     #diagnostic.help),
    ?assertEqual("give Color a compare, `derives compare` on its declaration or"
                 " `fn Color.compare`",
                 (diagnostic("type Color = Red | Green\n"
                             "fn f() : Int = OrderedSet.size(OrderedSet.fromList([Red]))\n"))
                     #diagnostic.help),
    ?assertEqual("declare `fn Date.compare` yourself, or hold a field whose type has a compare",
                 (diagnostic("type Date = Date(year : Int, notes : Set(String)) derives"
                             " compare\n"))#diagnostic.help),
    ?assertEqual("bind two names and compare them in a guard, `when x == y`",
                 (diagnostic("fn f(p : #(Int, Int)) : Int = match p { #(x, x) -> x }\n"))
                     #diagnostic.help).

%% report §11.5, §3.4: an effect error names the `receive`, the `self` or
%% the callee that receives, and the function or the guard whose type names
%% no mailbox, labels the annotation that made it so, and says what to do:
%% the help gives the mailbox type where it is known, `e` where it is not,
%% an entry point's among them, and the messages' type where a `receive`'s
%% clauses take them. The helps' types are a regression test, written after
%% the code, where the help named none; it does not cover an entry point
%% `--main` names
effect_placement_test() ->
    Self = diagnostic("fn main() : Unit = { let a = self(); send(a, 1) }\n"),
    ?assertEqual("self needs a mailbox, and main receives nothing", Self#diagnostic.message),
    ?assertEqual({1, 30, {1, 36}}, Self#diagnostic.span),
    ?assertEqual([{{1, 13, {1, 17}},
                   "`: Unit` without `receiving` declares that main receives nothing"}],
                 Self#diagnostic.labels),
    ?assertEqual("give main its mailbox type, `receiving Int`", Self#diagnostic.help),
    Guard = diagnostic("fn wait() : Bool receiving m = receive { _ -> true }\n"
                       "fn f(n : Int) : Int receiving Never = match n {"
                       " k when wait() -> 1 | _ -> 0 }\n"),
    ?assertEqual("wait needs a mailbox, and a guard receives nothing", Guard#diagnostic.message),
    ?assertEqual([], Guard#diagnostic.labels),
    ?assertEqual("compute the value before the match", Guard#diagnostic.help),
    Receive = diagnostic("fn skip() = receive { _ -> Unit }\nfn f() : Unit = skip()\n"),
    ?assertEqual("skip needs a mailbox, and f receives nothing", Receive#diagnostic.message),
    ?assertEqual("give f its mailbox type, `receiving e`", Receive#diagnostic.help),
    Entry = diagnostic("fn skip() = receive { _ -> Unit }\n"
                       "export fn main() : Unit = skip()\n"),
    ?assertEqual("give main its mailbox type, `receiving e`", Entry#diagnostic.help),
    %% a `receive` whose patterns fix the type names it, and one whose
    %% patterns leave it open names the type of the messages it takes
    Clauses = diagnostic("type Msg = Go\nfn f() : Unit = receive { Go -> Unit }\n"),
    ?assertEqual("give f its mailbox type, `receiving Msg`", Clauses#diagnostic.help),
    ?assertEqual("give f its mailbox type, `receiving Int`",
                 (diagnostic("fn f() : Int = receive { 1 -> 1 | n -> n }\n"))#diagnostic.help),
    Open = diagnostic("fn f() : Int = receive { _ -> 1 }\n"),
    ?assertEqual("give f its mailbox type with `receiving`, the type of the messages it takes",
                 Open#diagnostic.help),
    Callee = diagnostic("type Msg = Go\nfn g() : Unit receiving Msg = receive { Go -> Unit }\n"
                        "fn f() : Unit = g()\n"),
    ?assertEqual("give f its mailbox type, `receiving Msg`", Callee#diagnostic.help),
    Declared = diagnostic("type Msg = Go\n"
                          "fn root() : Unit receiving Never = Clock.sleep(1)\n"
                          "fn p() : Unit receiving Msg = root()\n"),
    ?assertEqual([{{3, 25, {3, 28}}, "p is declared `receiving Msg` here"}],
                 Declared#diagnostic.labels),
    ?assertEqual(undefined, Declared#diagnostic.help),
    %% a lambda's own annotation is the origin inside it
    Lambda = diagnostic("fn skip() = receive { _ -> Unit }\nfn f() : Unit receiving Never ="
                        " { let g = fn() : Unit = skip(); g() }\n"),
    ?assertEqual("skip needs a mailbox, and the lambda receives nothing",
                 Lambda#diagnostic.message),
    ?assertEqual("give the lambda its mailbox type, `receiving e`", Lambda#diagnostic.help).

%% report §6.2, §11.5: a call written as a spawn's whole argument, which
%% wants the function, has for its effect error the spawn's help that
%% writes the lambda, where the lambda fits; a call in no place keeps the
%% mailbox type's help
spawned_call_help_test() ->
    Loop = "type Msg = Inc\n"
           "fn loop(n : Int) : Unit receiving Msg = receive { Inc -> loop(n + 1) }\n",
    ?assertEqual({"loop needs a mailbox, and main receives nothing",
                  "to start loop in a process of its own, write `spawn(fn() = loop(0))`"},
                 refusal_and_help(Loop ++ "export fn main() : Unit = {\n"
                                  "    let p = spawn(loop(0));\n    Unit\n}\n")),
    ?assertEqual({"loop needs mailbox Msg, and the mailbox here is Int",
                  "to start loop in a process of its own, write `spawn(fn() = loop(...))`"},
                 refusal_and_help(Loop ++ "fn g() : Unit receiving Int = {\n"
                                  "    let p = spawn(loop(1 + 1));\n    Unit\n}\n")),
    ?assertEqual({"loop needs a mailbox, and main receives nothing",
                  "to start loop in a process of its own, write"
                  " `spawnMonitored(fn() = loop(0), ...)`"},
                 refusal_and_help(Loop ++ "type Watch = Gone(Down)\n"
                                  "export fn main() : Unit = {\n"
                                  "    let p = spawnMonitored(loop(0), Gone);\n    Unit\n}\n")),
    ?assertEqual({"loop needs mailbox Msg, and the mailbox here is Never",
                  "to start loop in a process of its own, write `spawn(fn() = loop(0))`"},
                 refusal_and_help(Loop ++ "let p : Address(Msg) = spawn(loop(0))\n")),
    ?assertEqual({"loop needs a mailbox, and main receives nothing",
                  "give main its mailbox type, `receiving Msg`"},
                 refusal_and_help(Loop ++ "export fn main() : Unit = loop(0)\n")).

%% report §11.5, §3.4: a regression test. After a local fn or an annotated
%% lambda, an effect error in the enclosing function names that function
%% and labels its own annotation, not the nested definition's. Not
%% covered: the other scopes that set the origin, a guard and a size
%% expression, which effect_placement_test and the bitstring tests reach.
effect_origin_is_restored_after_a_nested_definition_test() ->
    AfterFn = diagnostic("fn f() : Unit = { fn g() : Int = 1; receive { _ -> Unit } }\n"),
    ?assertEqual("`receive` needs a mailbox, and f receives nothing", AfterFn#diagnostic.message),
    ?assertEqual([{{1, 10, {1, 14}},
                   "`: Unit` without `receiving` declares that f receives nothing"}],
                 AfterFn#diagnostic.labels),
    AfterLambda = diagnostic("fn f() : Unit ="
                             " { let g = fn(x : Int) : Int = x; let a = self(); send(a, 1) }\n"),
    ?assertEqual("self needs a mailbox, and f receives nothing", AfterLambda#diagnostic.message),
    ?assertEqual("give f its mailbox type, `receiving Int`", AfterLambda#diagnostic.help).

%% report §11.5: an unannotated lambda's mailbox is its own, so an effect
%% error inside it labels no annotation, not the enclosing definition's.
%% A regression test: the label named `main is declared with Never`, or
%% `run` pure, where neither annotation had fixed the lambda's mailbox.
effect_origin_of_an_unannotated_lambda_test() ->
    Helpers = "fn g() : Unit receiving String = Unit\nfn h() : Unit receiving Int = Unit\n",
    InNever = diagnostic(Helpers ++ "fn main() : Unit ="
                         " { let k = fn() = { g(); h() }; Unit }\n"),
    ?assertEqual("h needs mailbox Int, and the mailbox here is String", InNever#diagnostic.message),
    ?assertEqual([], InNever#diagnostic.labels),
    InPure = diagnostic(Helpers ++ "fn run() : Int = { let k = fn() = { g(); h() }; 1 }\n"),
    ?assertEqual([], InPure#diagnostic.labels).

%% A function that receives, and a top-level `fn` maker over Body whose
%% result annotation is Annotation.
maker(Annotation, Body) ->
    "type Msg = Got(Int)\nfn take() : Int receiving Msg = receive { Got(k) -> k }\n"
    "fn maker() : " ++ Annotation ++ " = " ++ Body ++ "\n".

%% report §11.5, Appendix A: a result annotation that is a function type
%% ending in a `receiving`, in parentheses or not, a lambda's too, gives
%% that `receiving` to the result type, and the label says so. A
%% regression test: the label said the annotation was without `receiving`,
%% and the help asked for the `receiving` it holds
result_type_receiving_labeled_test() ->
    ?assertEqual("example.ern:4:17: [no-mailbox] take needs a mailbox, and maker receives nothing\n"
                 "2 | fn take() : Int receiving Msg = receive { Got(k) -> k }\n"
                 "3 | fn maker() : () -> Int receiving Msg = {\n"
                 "  |              ----------------------- the `receiving` here is the result"
                 " type's, and maker receives nothing\n"
                 "4 |     let first = take();\n"
                 "  |                 ^^^^^^\n"
                 "  | = help: write maker's mailbox type after its result type in parentheses,"
                 " `: (() -> Int) receiving Msg`\n",
                 printed(maker("() -> Int receiving Msg",
                               "{\n    let first = take();\n    fn() = first\n}"))),
    Parenthesized = diagnostic(maker("(() -> Int receiving Msg)",
                                     "{ let first = take(); fn() = first }")),
    ?assertEqual([{{3, 14, {3, 39}},
                   "the `receiving` here is the result type's, and maker receives nothing"}],
                 Parenthesized#diagnostic.labels),
    Lambda = diagnostic(maker("Unit receiving Msg",
                              "{ let g = fn() : () -> Int receiving Msg ="
                              " { let first = take(); fn() = first }; Unit }")),
    ?assertEqual("take needs a mailbox, and the lambda receives nothing",
                 Lambda#diagnostic.message),
    ?assertEqual([{{3, 52, {3, 75}},
                   "the `receiving` here is the result type's, and the lambda receives nothing"}],
                 Lambda#diagnostic.labels).

%% report §11.5, Appendix A: a function type ends in a `receiving` through
%% the results of function types that have none of their own, an inner
%% one in parentheses or not, and the label is the same; the help writes
%% the result type without that one `receiving`, the first the chain meets
result_type_ending_in_receiving_test() ->
    Label = "the `receiving` here is the result type's, and maker receives nothing",
    Help = fun(Result) ->
               "write maker's mailbox type after its result type in parentheses, `: ("
                   ++ Result ++ ") receiving Msg`"
           end,
    Two = diagnostic(maker("() -> () -> Int receiving Msg",
                           "{ let first = take(); fn() = fn() = first }")),
    ?assertEqual("take needs a mailbox, and maker receives nothing", Two#diagnostic.message),
    ?assertEqual([{{3, 14, {3, 43}}, Label}], Two#diagnostic.labels),
    ?assertEqual(Help("() -> () -> Int"), Two#diagnostic.help),
    Three = diagnostic(maker("() -> () -> () -> Int receiving Msg",
                             "{ let first = take(); fn() = fn() = fn() = first }")),
    ?assertEqual([{{3, 14, {3, 49}}, Label}], Three#diagnostic.labels),
    ?assertEqual(Help("() -> () -> () -> Int"), Three#diagnostic.help),
    Inner = diagnostic(maker("() -> (() -> Int receiving Msg)",
                             "{ let first = take(); fn() = fn() = first }")),
    ?assertEqual([{{3, 14, {3, 45}}, Label}], Inner#diagnostic.labels),
    ?assertEqual(Help("() -> () -> Int"), Inner#diagnostic.help).

%% report §11.5: where that annotation is a function type that ends in a
%% `receiving`, the help writes the result type in parentheses without
%% it, and after it the mailbox type the error knows, a lambda's as a
%% `fn`'s
result_type_receiving_names_mailbox_test() ->
    ?assertEqual({"take needs a mailbox, and maker receives nothing",
                  "write maker's mailbox type after its result type in parentheses,"
                  " `: ((Int) -> Int) receiving Msg`"},
                 refusal_and_help(maker("(Int) -> Int receiving Msg",
                                        "{ let first = take(); fn(n : Int) = n + first }"))),
    ?assertEqual("write the lambda's mailbox type after its result type in parentheses,"
                 " `: (() -> Int) receiving Msg`",
                 (diagnostic(maker("Unit receiving Msg",
                                   "{ let g = fn() : (() -> Int receiving Msg) ="
                                   " { let first = take(); fn() = first }; Unit }")))
                     #diagnostic.help).

%% report §11.5: where any mailbox will do, the mailbox type after the
%% result type in parentheses is `e`, for a callee whose mailbox is its
%% own variable and for one whose is the annotation's, and after a result
%% type that ends in a `receiving` through another arrow
result_type_receiving_names_any_mailbox_test() ->
    Help = "write maker's mailbox type after its result type in parentheses,"
           " `: (() -> Int) receiving e`",
    ?assertEqual({"skip needs a mailbox, and maker receives nothing", Help},
                 refusal_and_help("type Msg = Got(Int)\nfn skip() = receive { _ -> Unit }\n"
                                  "fn maker() : () -> Int receiving Msg = { skip(); fn() = 1 }\n")),
    ?assertEqual({"f needs a mailbox, and maker receives nothing", Help},
                 refusal_and_help("type Msg = Got(Int)\n"
                                  "fn maker(f : () -> Int receiving e) : () -> Int receiving Msg ="
                                  " { let first = f(); fn() = first }\n")),
    ?assertEqual("write maker's mailbox type after its result type in parentheses,"
                 " `: (() -> () -> Int) receiving e`",
                 (diagnostic("type Msg = Got(Int)\nfn skip() = receive { _ -> Unit }\n"
                             "fn maker() : () -> () -> Int receiving Msg ="
                             " { skip(); fn() = fn() = 1 }\n"))#diagnostic.help).

%% report §11.5: where a `receive`'s clauses fix the mailbox, the help
%% writes its type after the result type in parentheses, and where they
%% will fix it, the type of the messages they take, one that ends in a
%% `receiving` through another arrow too
result_type_receiving_names_messages_test() ->
    ?assertEqual({"`receive` needs a mailbox, and maker receives nothing",
                  "write maker's mailbox type after its result type in parentheses,"
                  " `: (() -> Int) receiving Msg`"},
                 refusal_and_help("type Msg = Got(Int)\nfn maker() : () -> Int receiving Msg ="
                                  " receive { Got(k) -> fn() = k }\n")),
    ?assertEqual("write maker's mailbox type, the type of the messages it takes, after its"
                 " result type in parentheses, `: (() -> () -> Int) receiving ...`",
                 (diagnostic("fn maker() : () -> () -> Int receiving Int ="
                             " receive { k -> fn() = fn() = k }\n"))#diagnostic.help).

%% report §11.5, Appendix A: a function type inside another type, an
%% argument's or a parameter's, at any depth of the chain of results, is
%% not where the result type ends, and an annotation of no function type
%% ends in no `receiving`, so each keeps the label and the help of an
%% annotation without `receiving`
inner_receiving_keeps_label_and_help_test() ->
    Help = "give maker its mailbox type, `receiving Msg`",
    Inner = diagnostic(maker("List(() -> Int receiving Msg)",
                             "{ let first = take(); [fn() = first] }")),
    ?assertEqual([{{3, 14, {3, 43}}, "`: List(() -> Int receiving Msg)` without `receiving`"
                                     " declares that maker receives nothing"}],
                 Inner#diagnostic.labels),
    ?assertEqual(Help, Inner#diagnostic.help),
    Deeper = diagnostic(maker("() -> List(() -> Int receiving Msg)",
                              "{ let first = take(); fn() = [fn() = first] }")),
    ?assertEqual([{{3, 14, {3, 49}}, "`: () -> List(() -> Int receiving Msg)` without"
                                     " `receiving` declares that maker receives nothing"}],
                 Deeper#diagnostic.labels),
    ?assertEqual(Help, Deeper#diagnostic.help),
    Parameter = diagnostic(maker("(() -> Int receiving Msg) -> Int",
                                 "{ let first = take();"
                                 " fn(g : () -> Int receiving Msg) = first }")),
    ?assertEqual([{{3, 14, {3, 46}}, "`: (() -> Int receiving Msg) -> Int` without"
                                     " `receiving` declares that maker receives nothing"}],
                 Parameter#diagnostic.labels),
    ?assertEqual(Help, Parameter#diagnostic.help),
    Plain = diagnostic(maker("Unit", "{ let first = take(); Unit }")),
    ?assertEqual([{{3, 14, {3, 18}},
                   "`: Unit` without `receiving` declares that maker receives nothing"}],
                 Plain#diagnostic.labels),
    ?assertEqual(Help, Plain#diagnostic.help).

%% The first diagnostic as `ern build` prints it, the source named
%% example.ern.
printed(Text) ->
    ern_diagnostic:format("example.ern", Text, diagnostic(Text)).

%% A lambda given to adapted, the first line of its body Use and the rest
%% Rest.
adapted_lambda(Use, Rest) ->
    "type Msg = Got(Int) | Ended(Down) | Own(Address(Msg))\n"
    "fn take(me : Address(Msg)) : Int receiving Msg = receive { Got(k) -> k }\n"
    "fn front(target : Address(Msg), process : Process, me : Address(Msg)) : Address(Int) =\n"
    "    adapted(target, fn(n : Int) = {\n" ++ Use ++ Rest ++ "    })\n".

%% Its refusal, the lines after the lambda's first one Shown.
adapted_lambda_refused(Shown) ->
    "example.ern:4:21: [type-mismatch] the argument does not fit adapted: expected (a) -> Msg,"
    " found (Int) -> Msg receiving Msg (a function that receives nothing and one that receives do"
    " not match)\n"
    "3 | fn front(target : Address(Msg), process : Process, me : Address(Msg)) :"
    " Address(Int) =\n"
    "4 |     adapted(target, fn(n : Int) = {\n"
    "  |     ------- adapted : (Address(b), (a) -> b) -> Address(a)\n"
    "  |                     ^^^^^^^^^^^^^^^\n" ++ Shown.

%% report §11.5: a lambda that receives, where a function that receives
%% nothing is expected, has a use labeled beside the origin: a `receive`,
%% `self`, a call that takes a wrap and a call of a function that receives,
%% each the lambda's one use
receiving_lambda_labels_its_use_test() ->
    Last = "        Got(m + n)\n",
    Receive = "        let m = receive { Got(k) -> k };\n",
    ?assertEqual(adapted_lambda_refused("5 | " ++ Receive ++ "  |                 "
                                        "----------------------- this makes the lambda receive\n"),
                 printed(adapted_lambda(Receive, Last))),
    Self = "        send(me, Own(self()));\n",
    ?assertEqual(adapted_lambda_refused("5 | " ++ Self ++ "  |                      ------"
                                        " this makes the lambda receive\n"),
                 printed(adapted_lambda(Self, "        Got(n)\n"))),
    Wrap = "        monitor(process, Ended);\n",
    ?assertEqual(adapted_lambda_refused("5 | " ++ Wrap ++ "  |         "
                                        "----------------------- this makes the lambda receive\n"),
                 printed(adapted_lambda(Wrap, "        Got(n)\n"))),
    Call = "        let m = take(me);\n",
    ?assertEqual(adapted_lambda_refused("5 | " ++ Call ++ "  |                 --------"
                                        " this makes the lambda receive\n"),
                 printed(adapted_lambda(Call, Last))).

%% report §11.5, §3.9: the use labeled is the first in the source after
%% which the lambda's mailbox can no longer be none: a call of a function
%% that receives after a `self` that leaves it open, and of two such the
%% first, a statement's call before a later `receive` and a call before the
%% `receive` in its argument. Where each use leaves it open, the first of
%% them is labeled, a `self` whose address a later statement sends.
%%
%% A regression test, written after the code: it does not cover a lambda
%% whose uses all leave its mailbox open and whose first use is not the one
%% that makes it receive.
receiving_lambda_labels_its_first_use_test() ->
    Label = " this makes the lambda receive\n",
    ?assertEqual(adapted_lambda_refused("...\n"
                                        "6 |         let m = take(me);\n"
                                        "  |                 --------" ++ Label),
                 printed(adapted_lambda("        send(me, Own(self()));\n",
                                        "        let m = take(me);\n"
                                        "        Got(m + n)\n"))),
    Twice = "        let m = take(me);\n",
    ?assertEqual(adapted_lambda_refused("5 | " ++ Twice ++ "  |                 --------"
                                        ++ Label),
                 printed(adapted_lambda(Twice, "        let k = receive { Got(j) -> j };\n"
                                               "        Got(m + k + n)\n"))),
    Nested = "        let m = take(receive { Own(a) -> a });\n",
    ?assertEqual(adapted_lambda_refused("5 | " ++ Nested ++ "  |                 "
                                        "-----------------------------" ++ Label),
                 printed(adapted_lambda(Nested, "        Got(m + n)\n"))),
    Open = "        let here = self();\n",
    ?assertEqual(adapted_lambda_refused("5 | " ++ Open ++ "  |                    ------"
                                        ++ Label),
                 printed(adapted_lambda(Open, "        send(me, Own(here));\n"
                                              "        Got(n)\n"))).

%% report §11.5: the mismatch at a lambda given as a wrap, at one that is
%% a body's last expression, at one whose mailbox is a variable that none
%% does not bind, at one given as a named field, and at one that is the
%% body to which a use gave its result type, has the use labeled as at an
%% argument
receiving_lambda_labeled_where_it_stands_test() ->
    ?assertEqual("example.ern:3:20: [type-mismatch] the argument does not fit monitor: expected"
                 " (Down) -> m, found (Down) -> Msg receiving Msg (a function that receives nothing"
                 " and one that receives do not match)\n"
                 "2 | fn watch(first : Process, second : Process) : Unit receiving Msg =\n"
                 "3 |     monitor(first, fn(d) = {\n"
                 "  |     ------- monitor : (Process, (Down) -> m) -> Unit receiving m\n"
                 "  |                    ^^^^^^^^^\n"
                 "4 |         monitor(second, Ended);\n"
                 "  |         ---------------------- this makes the lambda receive\n",
                 printed("type Msg = Ended(Down)\n"
                         "fn watch(first : Process, second : Process) : Unit receiving Msg =\n"
                         "    monitor(first, fn(d) = {\n"
                         "        monitor(second, Ended);\n"
                         "        Ended(d)\n"
                         "    })\n")),
    ?assertEqual("example.ern:3:31: [type-mismatch] the body does not have the declared result"
                 " type: expected (Int) -> Msg, found (Int) -> Msg receiving Msg (a function that"
                 " receives nothing and one that receives do not match)\n"
                 "2 | fn take() : Int receiving Msg = receive { Got(k) -> k }\n"
                 "3 | fn adapter() : (Int) -> Msg = fn(n : Int) = Got(take() + n)\n"
                 "  |                ------------ result type (Int) -> Msg declared here\n"
                 "  |                               ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^\n"
                 "  |                                                 ------"
                 " this makes the lambda receive\n"
                 "  | = help: `: (Int) -> Msg receiving Msg` in adapter's declaration lets it"
                 " answer a function that receives\n",
                 printed("type Msg = Got(Int)\n"
                         "fn take() : Int receiving Msg = receive { Got(k) -> k }\n"
                         "fn adapter() : (Int) -> Msg = fn(n : Int) = Got(take() + n)\n")),
    ?assertEqual("example.ern:2:21: [type-mismatch] the argument does not fit adapted: expected (a)"
                 " -> b, found (c) -> d receiving e (a function that receives nothing and one that"
                 " receives do not match)\n"
                 "1 | fn front(target, process, wrap, make) =\n"
                 "2 |     adapted(target, fn(n) = {\n"
                 "  |     ------- adapted : (Address(b), (a) -> b) -> Address(a)\n"
                 "  |                     ^^^^^^^^^\n"
                 "3 |         monitor(process, wrap);\n"
                 "  |         ---------------------- this makes the lambda receive\n",
                 printed("fn front(target, process, wrap, make) =\n"
                         "    adapted(target, fn(n) = {\n"
                         "        monitor(process, wrap);\n"
                         "        make(n)\n"
                         "    })\n")),
    Take = "type Msg = Got(Int)\nfn take() : Int receiving Msg = receive { Got(k) -> k }\n",
    ?assertEqual("example.ern:4:28: [type-mismatch] the field run: expected () -> Int, found () ->"
                 " Int receiving Msg"
                 " (a function that receives nothing and one that receives do not match)\n"
                 "3 | type Job = Job(run : () -> Int)\n"
                 "4 | fn job() : Job = Job(run = fn() = take())\n"
                 "  |                  --- Job declares run : () -> Int\n"
                 "  |                            ^^^^^^^^^^^^^\n"
                 "  |                                   ------ this makes the lambda receive\n"
                 "  | = help: `type Job(e) = Job(run : () -> Int receiving e)` lets it hold a"
                 " function that receives\n",
                 printed(Take ++ "type Job = Job(run : () -> Int)\n"
                         "fn job() : Job = Job(run = fn() = take())\n")),
    ?assertEqual("example.ern:7:15: [type-mismatch] the body does not have the result type second's"
                 " uses give it: expected (Int) -> Msg, found (Int) -> Msg receiving Msg (a"
                 " function that receives nothing and one that receives do not match)\n"
                 "3 | fn first() = {\n"
                 "4 |     let f : (Int) -> Msg = second();\n"
                 "  |                            --------"
                 " this use gives second's result as (Int) -> Msg\n"
                 "...\n"
                 "7 | fn second() = fn(n : Int) = {\n"
                 "  |               ^^^^^^^^^^^^^^^\n"
                 "...\n"
                 "9 |     Got(take() + n)\n"
                 "  |         ------ this makes the lambda receive\n",
                 printed(Take ++ "fn first() = {\n"
                         "    let f : (Int) -> Msg = second();\n"
                         "    Unit\n"
                         "}\n"
                         "fn second() = fn(n : Int) = {\n"
                         "    first();\n"
                         "    Got(take() + n)\n"
                         "}\n")).

%% report §11.5: no use is labeled where the mismatch is at a name, a
%% function's or a `let`-bound lambda's, nor where the function expected
%% receives
receiving_lambda_unlabeled_test() ->
    Take = "type Msg = Got(Int)\nfn take() : Int receiving Msg = receive { Got(k) -> k }\n",
    ?assertEqual("example.ern:4:66: [type-mismatch] the argument does not fit adapted: expected (a)"
                 " -> Msg, found (Int) -> Msg receiving Msg (a function that receives nothing and"
                 " one that receives do not match)\n"
                 "3 | fn adapt(n : Int) = Got(take() + n)\n"
                 "4 | fn front(target : Address(Msg)) : Address(Int) = adapted(target, adapt)\n"
                 "  |                                                  -------"
                 " adapted : (Address(b), (a) -> b) -> Address(a)\n"
                 "  |                                                                  ^^^^^\n",
                 printed(Take ++ "fn adapt(n : Int) = Got(take() + n)\n"
                         "fn front(target : Address(Msg)) : Address(Int) ="
                         " adapted(target, adapt)\n")),
    ?assertEqual("example.ern:5:21: [type-mismatch] the argument does not fit adapted: expected (a)"
                 " -> Msg, found (Int) -> Msg receiving Msg (a function that receives nothing and"
                 " one that receives do not match)\n"
                 "4 |     let adapt = fn(n : Int) = Got(take() + n);\n"
                 "5 |     adapted(target, adapt)\n"
                 "  |     ------- adapted : (Address(b), (a) -> b) -> Address(a)\n"
                 "  |                     ^^^^^\n",
                 printed(Take ++ "fn front(target : Address(Msg)) : Address(Int) = {\n"
                         "    let adapt = fn(n : Int) = Got(take() + n);\n"
                         "    adapted(target, adapt)\n"
                         "}\n")),
    ?assertEqual("example.ern:4:39: [type-mismatch] the argument does not fit apply: expected (Int)"
                 " -> Int receiving String, found (Int) -> Int receiving Msg\n"
                 "3 | fn apply(f : (Int) -> Int receiving String) : Int receiving String = f(1)\n"
                 "4 | fn g() : Int receiving String = apply(fn(n : Int) = take() + n)\n"
                 "  |                                 -----"
                 " apply : ((Int) -> Int receiving String) -> Int receiving String\n"
                 "  |                                       ^^^^^^^^^^^^^^^^^^^^^^^^\n"
                 "  | = help: the types differ at String and Msg\n",
                 printed(Take ++ "fn apply(f : (Int) -> Int receiving String) : Int receiving"
                         " String = f(1)\n"
                         "fn g() : Int receiving String = apply(fn(n : Int) = take() + n)\n")).

%% report §4.8, §3.4: an operator resolved at the end of its definition,
%% once its operand type is known, calls its member, which receives
%% nothing, in a process body and in one that receives nothing alike, for a
%% top-level and a local fn. It was written against a member with a
%% mailbox effect, which §4.8 now refuses at its declaration
%% (operator_member_shape_test). Not covered: `negate`, which takes the
%% same path.
deferred_operator_calls_its_member_test() ->
    Source = "type V = V(Int)\nfn V.+(V(a), V(b)) : V = V(a + b)\n",
    ?assertEqual(ok,
                 ok(Source ++ "fn f(x, y) : V receiving Never ="
                    " { let z = x + y; let V(_) = x; z }\n")),
    ?assertEqual(ok, ok(Source ++ "fn f() : V receiving Never = {\n"
                        "    fn g(x, y) = { let z = x + y; let V(_) = x; z };\n"
                        "    g(V(1), V(2))\n"
                        "}\n")),
    ?assertEqual(ok, ok(Source ++ "fn f(x, y) : V = { let z = x + y; let V(_) = x; z }\n")).

%% report §3.10, §11.5: a comparison on a value a later use makes a function
%% is reported at the comparison, which needed the equality. A regression
%% test: it was reported at the later call, saying it was compared there
comparison_reported_where_it_stands_test() ->
    {error, [#diagnostic{span = Span, message = Message} | _]} =
        check("fn k(g) = {\n    let _ = g == g;\n    g(1)\n}\n"),
    ?assertMatch({2, 13, _}, ern_diagnostic:span(Span)),
    ?assertMatch("(Int) -> a" ++ _, Message),
    ?assertNotEqual(nomatch, string:find(Message, "but it is compared here")).

%% report §3.10, §11.5: an instance a `let` binds to a local, whose
%% equality a later use breaks, is reported where it stands, the first use
%% of the local labeled at the type the local holds, a call whole
later_use_labeled_test() ->
    Same = "fn same(a, b) = a == b\n",
    ?assertMatch(#diagnostic{message = "(Int) -> Int, a function type, does not support"
                                       " equality, which same requires: same : (a=, a=) -> Bool",
                             span = {3, 14, _},
                             labels = [{{4, 5, {4, 33}},
                                        "this use takes eq at ((Int) -> Int receiving e, (Int)"
                                        " -> Int receiving e) -> Bool"}]},
                 diagnostic(Same ++ "fn f() : Bool = {\n    let eq = same;\n"
                            "    eq(Int.abs, fn(x : Int) = x)\n}\n")),
    Twice = "fn twice(g, x) = g(x, x)\n",
    ?assertMatch(#diagnostic{span = {4, 14, _},
                             labels = [{{5, 11, {5, 13}}, "this use takes eq at" ++ _}]},
                 diagnostic(Same ++ Twice ++ "fn f() : Bool = {\n    let eq = same;\n"
                            "    twice(eq, Int.abs)\n}\n")),
    ?assertMatch(#diagnostic{labels = []},
                 diagnostic(Same ++ Twice ++ "fn f() : Bool = twice(same, Int.abs)\n")).

%% report §11.5: the use labeled is the local's own, after the `let`, and
%% no use of a parameter of its name before it or of a lambda's parameter
%% that shadows it. A regression test: the first use of the name anywhere
%% in the body was labeled
later_use_is_the_locals_test() ->
    Same = "fn same(a, b) = a == b\n",
    ?assertMatch(#diagnostic{span = {4, 14, _},
                             labels = [{{5, 5, {5, 33}}, "this use takes eq at" ++ _}]},
                 diagnostic(Same ++ "fn f(eq : Int) : Bool = {\n    let n = eq + 1;\n"
                            "    let eq = same;\n    eq(Int.abs, fn(x : Int) = x) && n > 0\n}\n")),
    ?assertMatch(#diagnostic{span = {3, 14, _},
                             labels = [{{5, 5, {5, 33}}, "this use takes eq at" ++ _}]},
                 diagnostic(Same ++ "fn f() : Bool = {\n    let eq = same;\n"
                            "    let g = fn(eq : Int) = eq + 1;\n"
                            "    eq(Int.abs, fn(x : Int) = x) && g(1) > 0\n}\n")).

%% report §3.10, §11.5: a map keyed by addresses is an error at its first
%% operation, at the argument that gives the key, as the guide teaches it.
%% A regression test: the error stood at the map's last operation, a
%% `Map.size` after the `Map.put` that gave it the key
address_key_at_first_operation_test() ->
    {error, [#diagnostic{span = Span} | _]} =
        check("type Msg = Go\n"
              "fn main() : Unit receiving Msg = {\n"
              "    let m = Map.put(Map.empty, self(), 1);\n"
              "    Io.println(Int.toString(Map.size(m)))\n"
              "}\n"),
    ?assertMatch({3, 32, _}, ern_diagnostic:span(Span)).

%% report §3.10, §4.8: a regression test. An operator resolved at the end
%% of its definition keeps its member's equality constraint, as one
%% resolved at once does.
deferred_operator_keeps_its_members_equality_test() ->
    Source = "type Box(a) = Box(a)\n"
             "fn Box.+(Box(x), Box(y)) : Box(a) = if x == y then Box(x) else Box(y)\n",
    Message = "(Int) -> Int, a function type, does not support equality, but it is compared"
              " here",
    ?assertEqual(Message,
                 refusal(Source ++ "fn f(p : Box((Int) -> Int), q) : Box((Int) -> Int) = p + q\n")),
    ?assertEqual(Message, refusal(Source ++ "fn f(p, q) : Box((Int) -> Int) = {\n"
                                  "    let z = p + q;\n"
                                  "    let _ : Box((Int) -> Int) = p;\n"
                                  "    z\n"
                                  "}\n")).

%%
%% Bitstrings (report §5.11)
%%

%% report §5.11: a number literal that does not fit a segment of constant
%% width is a compile-time error, in a construction and in a pattern; one
%% that fits, and a computed value, are not refused. A regression test: a
%% literal faulted at construction and never matched
literal_does_not_fit_test() ->
    Byte = "the literal does not fit an unsigned segment of 8 bits, which holds 0 to 255",
    ?assertEqual(Byte, refusal("fn f() : Bytes = <<256>>")),
    ?assertEqual(Byte, refusal("fn f() : Bytes = <<-1>>")),
    ?assertEqual("the literal does not fit a signed segment of 8 bits, which holds -128 to 127",
                 refusal("fn f() : Bytes = <<-129:signed>>")),
    ?assertEqual("the literal does not fit a float segment of 16 bits, whose largest finite"
                 " value is 65504.0", refusal("fn f() : Bytes = <<70000.0:size(16)-float>>")),
    ?assertEqual(Byte, refusal("fn f(b : Bytes) : Int = match b { <<256>> -> 1 | _ -> 0 }")),
    ?assertEqual(ok, ok("fn f() : Bytes = <<255, -1:signed, 65504.0:size(16)-float>>")),
    ?assertEqual(ok, ok("fn f(n : Int) : Bytes = <<n + 256>>")).

%% report §5.11: a construction is Bytes; each segment's value has its
%% specifier's type; the specifiers have their defaults and cannot
%% conflict; a constant bit count is a multiple of 8
bitstring_construction_test() ->
    ?assertEqual("(Int, Bytes) -> Bytes",
                 type_of("export fn frame(len : Int, body : Bytes) : Bytes ="
                         " <<len:size(16)-big, body:bytes>>", frame)),
    ?assertEqual("(Float, Char, Bytes) -> Bytes",
                 type_of("export fn f(x, c, b) = <<x:float, c:utf8, b:size(2)-bytes, 1:size(4),"
                         " 2:size(4)>>", f)),
    ?assertEqual("() -> Bytes", type_of("export fn f() = <<>>", f)),
    %% a sizeless `bytes` segment is its whole value, wherever it stands
    ?assertEqual("(Bytes) -> Bytes", type_of("export fn f(b : Bytes) = <<b:bytes, 1>>", f)),
    ?assertEqual("an `int` segment: expected Int, found String", refusal("fn f() = <<\"a\">>")),
    ?assertEqual("a `bytes` segment: expected Bytes, found Int", refusal("fn f() = <<1:bytes>>")),
    ?assertEqual("the size of a segment: expected Int, found Bool",
                 refusal("fn f() = <<1:size(true)>>")),
    ?assertEqual("the bitstring is 12 bits, not a multiple of 8",
                 refusal("fn f() = <<1, 2:size(4)>>")),
    ?assertEqual(ok, ok("fn f(n : Int) = <<1:size(4), 2:size(n)>>")),
    ?assertEqual("conflicting bitstring specifiers `int` and `float`",
                 refusal("fn f() = <<1:int-float>>")),
    ?assertEqual("conflicting bitstring specifiers `big` and `little`",
                 refusal("fn f() = <<1:big-little>>")),
    ?assertEqual("a utf segment has no size", refusal("fn f() = <<'a':utf8-size(8)>>")),
    ?assertEqual("a float segment is 16, 32, or 64 bits",
                 refusal("fn f() = <<1.0:size(8)-float>>")).

%% report §5.11: `signed` and `unsigned` apply to an `int` segment only;
%% `big` and `little` to an `int`, `float`, `utf16` or `utf32` segment
%% only; in a construction and in a pattern alike. The defaults the checker
%% hands the emitter are big and unsigned. A regression test, written after
%% the fix; the defaults' bytes at run time (`<<258:size(16)>>` is
%% `<<1, 2>>`, `<<x>>` over 255 binds 255) are not covered here.
bitstring_specifier_kinds_test() ->
    ?assertEqual("`signed` applies to an `int` segment only, not a `float` one",
                 refusal("fn f(x : Float) = <<x:float-signed>>")),
    ?assertEqual("`unsigned` applies to an `int` segment only, not a `bytes` one",
                 refusal("fn f(x : Bytes) = <<x:unsigned-bytes>>")),
    ?assertEqual("`signed` applies to an `int` segment only, not a `utf8` one",
                 refusal("fn f(c : Char) = <<c:utf8-signed>>")),
    ?assertEqual("`little` applies to an `int`, `float`, `utf16` or `utf32` segment, not a"
                 " `utf8` one", refusal("fn f(c : Char) = <<c:utf8-little>>")),
    ?assertEqual("`little` applies to an `int`, `float`, `utf16` or `utf32` segment, not a"
                 " `bytes` one", refusal("fn f(x : Bytes) = <<x:bytes-little>>")),
    ?assertEqual("`big` applies to an `int`, `float`, `utf16` or `utf32` segment, not a"
                 " `bytes` one",
                 refusal("fn f(b : Bytes) : Int = match b { <<n, _:bytes-big>> -> n | _ -> 0 }")),
    ?assertEqual(ok, ok("fn f(x : Int, y : Float, c : Char) = <<x:signed-little, x:unsigned,"
                        " y:float-little, c:utf16-little, c:utf32-big, c:utf8>>")),
    ?assertEqual(ok, ok("fn f(b : Bytes) : Int = match b {"
                        " <<n:size(16)-signed-little, _:bytes>> -> n | _ -> 0 }")),
    ?assertMatch({ok, #{kind := int, size := {const, 8}, endian := big, sign := unsigned}},
                 ern_bitspec:spec([])).

%% report §5.11: a pattern binds each segment at its type; a size sees the
%% earlier segments and receives nothing; a segment pattern is a variable, `_`, or
%% a literal of the segment's type; a sizeless rest is last; a match needs a
%% final wildcard
bitstring_pattern_test() ->
    ?assertEqual("(Bytes) -> Option(#(Int, Bytes, Bytes))",
                 type_of("export fn parse(b : Bytes) = match b {"
                         " <<len:size(16)-big, body:size(len)-bytes, rest:bytes>> ->"
                         " Some(#(len, body, rest)) | _ -> None }", parse)),
    ?assertEqual("(Bytes) -> Option(#(Char, Float))",
                 type_of("export fn f(b) = match b { <<c:utf8, x:size(32)-float, _:bytes>> ->"
                         " Some(#(c, x)) | _ -> None }", f)),
    ?assertEqual("the size of a segment: expected Int, found Bytes",
                 refusal("fn f(b : Bytes) = match b { <<n:bytes, x:size(n)>> -> x | _ -> 0 }")),
    ?assertEqual("`receive` needs a mailbox, and a size expression receives nothing",
                 refusal("fn f(b : Bytes) : Int receiving Never = match b {"
                         " <<x:size(receive { _ -> 8 })>> -> x | _ -> 0 }")),
    ?assertEqual("a segment pattern is a variable, `_`, or a literal",
                 refusal("fn f(b : Bytes) = match b { <<Some(x)>> -> x | _ -> 0 }")),
    ?assertEqual("an `int` segment: expected Int, found String",
                 refusal("fn f(b : Bytes) : Int = match b { <<\"a\">> -> 1 | _ -> 0 }")),
    ?assertEqual("an `int` segment: expected Int, found Float",
                 refusal("fn f(b : Bytes) : Int = match b { <<1.5>> -> 1 | _ -> 0 }")),
    ?assertEqual(ok, ok("fn f(b : Bytes) : Int ="
                        " match b { <<'a':utf8, 0.0:float, -1:signed, _:bytes>> -> 1 | _ -> 0 }")),
    ?assertEqual("a `bytes` segment without a size takes the rest, so it is the last segment",
                 refusal("fn f(b : Bytes) = match b { <<a:bytes, c:bytes>> -> a | _ -> b }")),
    ?assertEqual("the pattern is 4 bits, not a multiple of 8",
                 refusal("fn f(b : Bytes) = match b { <<x:size(4)>> -> x | _ -> 0 }")),
    ?assertMatch("match on Bytes is not exhaustive; missing _",
                 refusal("fn f(b : Bytes) = match b { <<>> -> 0 | <<_, r:bytes>> -> 1 }")),
    ?assertEqual("a `let` pattern must be irrefutable",
                 refusal("fn f(b : Bytes) = { let <<x>> = b; x }")).

%% report §6.3: a receive guard is a guard expression, and calls nothing;
%% a match guard is any Bool expression. The help offers a `let` before
%% the `receive` first, which keeps the message in the mailbox. A
%% regression test: the help offered `match` alone, which takes the message
%% out
receive_guard_test() ->
    Source = "type Msg = N(Int) | Stop\n",
    ?assertEqual(ok, ok(Source ++ "fn big(k : Int) : Bool = k > 100\n"
                        "fn loop(limit : Int, go : Bool) : Unit receiving Msg = receive {"
                        " N(k) when (k > limit || k == -1) && go && k != 7 -> loop(limit, go)"
                        " | Stop -> Unit | N(_) -> Unit }")),
    ?assertEqual(ok, ok(Source ++ "fn big(k : Int) : Bool = k > 100\n"
                        "fn f(m : Msg) : Unit ="
                        " match m { N(k) when big(k) -> Unit | _ -> Unit }")),
    Diagnostic = diagnostic(Source ++ "fn big(k : Int) : Bool = k > 100\n"
                            "fn loop() : Unit receiving Msg ="
                            " receive { N(k) when big(k) -> Unit | _ -> Unit }"),
    ?assertEqual("a `receive` guard combines `true`, `false`, Bool variables, and comparisons"
                 " with `!`, `&&`, and `||`, and calls nothing", Diagnostic#diagnostic.message),
    ?assertEqual("bind what the guard needs that does not come from the message with a `let`"
                 " before the `receive` and compare that; or receive the message and `match`"
                 " it, which takes it out of the mailbox", Diagnostic#diagnostic.help).

%% report §6.3, §5.9: each form of a guard expression: `true`, `false`, a
%% Bool operand, `!` before a guard expression, and a comparison whose
%% operands are negative number literals and nullary constructors as well
%% as variables and literals; a guard that is `false` alone is a guard
%% expression, its clause not read for redundancy (§5.9)
receive_guard_forms_test() ->
    Head = "type Msg = N(Int) | F(Float) | O(Ordering)\n"
           "fn loop(flag : Bool) : Unit receiving Msg = receive { ",
    Tail = " -> Unit | _ -> Unit }",
    Accepted = ["N(_) when true", "N(_) when false", "N(_) when false || flag", "N(_) when flag",
                "N(_) when !flag", "N(k) when !(k > 1)",
                "N(k) when !(!(k == 1)) && !flag || !false", "N(k) when k > -1",
                "F(y) when y < -1.5", "F(y) when -1.5 != y", "O(o) when o == Less"],
    [?assertEqual({Guard, ok}, {Guard, ok(Head ++ Guard ++ Tail)}) || Guard <- Accepted].

%% report §6.3: an operand, and a guard expression, may stand in
%% parentheses: a variable, a literal, a negative literal, a nullary
%% constructor, a top-level `let` and a field on either side of a
%% comparison, a Bool operand alone, and a comparison, a negation and a
%% joined guard expression, nested and beside bare ones. A regression
%% test, written after the code; what the guard then selects is the
%% emitter's tests'
receive_guard_parentheses_test() ->
    Head = "type Msg = N(Int) | O(Ordering)\ntype State = State(at : Int)\nlet limit = 5\n"
           "fn loop(flag : Bool, s : State) : Unit receiving Msg = receive { ",
    Tail = " -> Unit | _ -> Unit }",
    Accepted = ["N(k) when (k) > 1", "N(k) when 1 < (k)", "N(k) when ((k)) >= (-1)",
                "N(k) when (k) == (limit)", "N(k) when (s.at) != k", "O(o) when (o) == (Less)",
                "N(_) when (flag)", "N(_) when (true)", "N(k) when (k > 1)",
                "N(k) when ((k > 1))", "N(k) when (k > 1) && (flag)",
                "N(k) when !((k) > 1) || (flag && k != limit)",
                "N(k) when (!flag || (k <= (s.at)))"],
    [?assertEqual({Guard, ok}, {Guard, ok(Head ++ Guard ++ Tail)}) || Guard <- Accepted].

%% report §6.3: a comparison's operands are operands, so a comparison, a
%% negation, arithmetic, or a negated variable is not one; a top-level `let`
%% is one, which the `receive` reads before it waits. The top-level half is
%% a regression test: such a binding was refused, the host's guard showing
%% through
receive_guard_refused_test() ->
    Head = "type Msg = N(Int)\nlet limit = 5\nlet ready = true\n"
           "fn loop(flag : Bool, go : Bool, m : Int) : Unit receiving Msg = receive { ",
    Tail = " -> Unit | _ -> Unit }",
    Operand = "a comparison in a `receive` guard compares variables, top-level lets, their"
              " fields, literals, and nullary constructors",
    Refused = [{"N(_) when !flag == true", Operand},
               {"N(_) when flag == go == true", Operand},
               {"N(k) when k + 1 > 2", Operand},
               {"N(k) when k > -m", Operand},
               {"N(k) when compare(k, m) == Less", Operand}],
    [?assertEqual({Guard, Expected}, {Guard, refusal(Head ++ Guard ++ Tail)})
     || {Guard, Expected} <- Refused],
    [?assertEqual({Guard, ok}, {Guard, ok(Head ++ Guard ++ Tail)})
     || Guard <- ["N(k) when k > limit", "N(_) when !ready", "N(k) when k > limit && ready"]].

%% report §11.1, §4.2: a call of a standard library's foreign declaration
%% calls the host's function it names directly, its shim, which the
%% library's interface holds; one that another module's interface claims
%% is not honored, and its declaration's own function, which checks what
%% the host returns, is called. Written before the fix: a crafted `.erc`
%% on the load path made a dependent call any host function unchecked
shims_of_the_library_alone_test() ->
    Prelude = ern_typecheck:prelude_env(),
    ?assertEqual({erlang, byte_size}, ern_typecheck:shim(['Bytes', size], Prelude)),
    Crafted = #interface{namespace = ['Crafted'],
                         values = #{['Crafted', size] =>
                                        #scheme{type = {tfn, [{tcon, ['Bytes'], []}],
                                                        {tcon, ['Int'], []}, none}}},
                         back_end = #{['Crafted', size] =>
                                          #back_end{shim = {erlang, byte_size}}}},
    ?assertEqual(none, ern_typecheck:shim(['Crafted', size],
                                          ern_typecheck:seeded([Crafted], Prelude))).

%% report §11.2: a session's environment without an interface it was
%% seeded with is the environment before it, its names, types,
%% constructors and what its compiled form carries gone with it, as the
%% shell lets an input go that no name reaches any more
without_interface_test() ->
    Prelude = ern_typecheck:prelude_env(),
    {ok, _, Interface, _} =
        ern_typecheck:check_string(['Held'],
                                   "export type Shape = Dot | Circle(Int)\n"
                                   "type Inner = Inner(Int)\n"
                                   "type Msg = Put(Inner)\n"
                                   "export let origin = Circle(0)\n"
                                   "export fn area(s : Shape) : Int ="
                                   " match s { Dot -> 0 | Circle(r) -> r * r }\n"
                                   "export fn take() : Unit receiving Msg = receive { _ -> Unit }\n"
                                   "export foreign fn size(b : Bytes) : Int ="
                                   " \"erlang:byte_size/1\"\n"
                                   "fn helper() = 1\n"),
    Seeded = ern_typecheck:seeded([Interface], Prelude),
    ?assertNotEqual(Prelude, Seeded),
    ?assertEqual(Prelude, ern_typecheck:without_interface(Interface, Seeded)).

%% report §11.2: the checker's environment is seeded with the interfaces
%% given in time that grows with them and not with their square, as `ern
%% test` seeds one for a module's doc examples and the shell one for its
%% inputs: seeded with 1,000 interfaces and with 4,000, each of a type and
%% a function that names it, the host's count of reductions grows under
%% eight times. A regression test, seen to fail without the mend: each
%% interface's namespace was taken out of the list of those before it by a
%% walk, so the work grew 13 times.
seeded_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      Prelude = ern_typecheck:held_prelude_env(),
                      One = seeded_reductions(1000, Prelude),
                      Four = seeded_reductions(4000, Prelude),
                      ?assert(Four < 8 * One)
                  end}.

%% The host's reductions of seeding Prelude with Count interfaces.
seeded_reductions(Count, Prelude) ->
    Interfaces = [seeded_interface(Index) || Index <- lists:seq(1, Count)],
    {reductions, Before} = erlang:process_info(self(), reductions),
    _ = ern_typecheck:seeded(Interfaces, Prelude),
    {reductions, After} = erlang:process_info(self(), reductions),
    After - Before.

%% The interface of a module `SeededN`, a type of one constructor and a
%% function from it to Int.
seeded_interface(Index) ->
    Namespace = [list_to_atom("Seeded" ++ integer_to_list(Index))],
    Type = Namespace ++ ['T'],
    Result = {tcon, Type, []},
    Constructor = #constructor_info{name = 'C', qualified_name = Namespace ++ ['C'],
                                    type_qualified_name = Type, fields = none, tag_arity = 0,
                                    scheme = #scheme{type = Result}},
    #interface{namespace = Namespace,
               types = #{Type => #type_info{qualified_name = Type, constructors = [Constructor]}},
               values = #{Namespace ++ [f] => #scheme{type = {tfn, [Result], {tcon, ['Int'], []},
                                                              none}}}}.

%% report §6.3, §3.5: a field selected from a variable in scope, a
%% pattern's, a parameter's or a lambda's capture, from a top-level `let`,
%% or from such a selection, `s.at`, `s.lot.at`, is an operand of a
%% `receive` guard, and a Bool one a guard expression; one selected through
%% a call, a function's or a lambda's a field holds, is not, the guard
%% calling nothing. A regression test: a field read from a state was
%% refused
receive_guard_field_test() ->
    Head = "type Msg = At(at : Int)\ntype Lot = Lot(at : Int, open : Bool)\n"
           "type State = State(at : Int, lot : Lot, next : () -> State)\n"
           "let start = Lot(at = 1, open = true)\n"
           "fn later(s : State) : State = s\n"
           "fn loop(s : State) : Unit receiving Msg = receive { ",
    Tail = " -> Unit | _ -> Unit }",
    Accepted = ["At(at = n) when n == s.at", "At(at = n) when s.lot.at > n",
                "At(at = n) when n == start.at", "At(at = n) when s.lot.open",
                "At(at = n) when !start.open && n <= s.lot.at",
                "At(at = n) when n != s.lot.at || s.at == start.at"],
    [?assertEqual({Guard, ok}, {Guard, ok(Head ++ Guard ++ Tail)}) || Guard <- Accepted],
    ?assertEqual(ok, ok("type Msg = At(at : Int)\ntype State = State(at : Int)\n"
                        "fn loop(s : State) : Unit receiving Msg ="
                        " (fn() = receive { At(at = n) when n == s.at -> Unit })()\n")),
    Calls = {"a `receive` guard selects a field from a variable, a top-level `let`, or a"
             " field of one, and calls nothing",
             "bind what the guard needs that does not come from the message with a `let`"
             " before the `receive` and compare that; or receive the message and `match` it,"
             " which takes it out of the mailbox"},
    [?assertEqual({Guard, Calls}, {Guard, refusal_and_help(Head ++ Guard ++ Tail)})
     || Guard <- ["At(at = n) when n == later(s).at", "At(at = n) when n == s.next().at",
                  "At(at = n) when later(s).lot.at == n"]].

%% report §6.3, Appendix I: a guard's selection from a call is refused as a
%% call, `receive-guard-call`, and one from any other expression that is no
%% operand, a `match` among them, as an operand, `receive-guard-operand`,
%% with one message and one help. A regression test: a selection from a
%% `match` was coded as a call
receive_guard_selection_code_test() ->
    Head = "type P = P(x : Int)\nfn next(p : P) : P = p\n"
           "fn wait(p : P) : Int receiving Int = receive { n when n == ",
    Code = fun(Selection) ->
               {error, [#diagnostic{code = ErrorCode, message = Message} | _]} =
                   check(Head ++ Selection ++ " -> n }"),
               {ErrorCode, Message}
           end,
    Message = "a `receive` guard selects a field from a variable, a top-level `let`, or a field"
              " of one, and calls nothing",
    ?assertEqual({'receive-guard-call', Message}, Code("next(p).x")),
    ?assertEqual({'receive-guard-call', Message}, Code("(p |> next).x")),
    ?assertEqual({'receive-guard-operand', Message},
                 Code("(match p { P(x = v) -> p }).x")),
    ?assertEqual({'receive-guard-operand', Message}, Code("P(x = 1).x")).

%% report §6.3, §3.10: `<`, `<=`, `>`, and `>=` in a receive guard order
%% Int, Float, String, Char, and Bool only, not a user type with its own
%% compare
receive_guard_ordering_test() ->
    ?assertEqual(ok, ok("type M = Go(#(Bool, Bool))\n"
                        "fn loop() : Unit receiving M = receive { Go(#(a, b)) when a < b -> Unit"
                        " | _ -> Unit }")),
    ?assertEqual("a `receive` guard orders only Int, Float, String, Char, and Bool, not Vec",
                 refusal("export type Vec = Vec(Int)\n"
                         "export fn Vec.compare(Vec(a), Vec(b)) : Ordering = compare(a, b)\n"
                         "type M = Go(Vec)\n"
                         "fn loop() : Unit receiving M = receive { Go(v) when v < Vec(0) -> Unit"
                         " | _ -> Unit }")).

%% report §5.11: a size in a pattern is a variable, a literal, or +, -, *
%% of them
bitstring_size_shape_test() ->
    ?assertEqual(ok, ok("fn f(b : Bytes, n : Int) = match b {"
                        " <<k, rest:size(k * 8 + n - 1)-bytes>> -> rest | _ -> b }")),
    ?assertEqual("a size in a pattern is a variable, a top-level `let`, an Int literal, or `+`,"
                 " `-`, `*` of them",
                 refusal("fn f(b : Bytes) = match b {"
                         " <<n, rest:size(List.size([n]))-bytes>> -> rest | _ -> b }")),
    ?assertEqual("a size in a pattern is a variable, a top-level `let`, an Int literal, or `+`,"
                 " `-`, `*` of them",
                 refusal("fn f(b : Bytes) = match b { <<n, rest:size(n / 2)-bytes>> -> rest"
                         " | _ -> b }")).

%% report §5.11: a pattern's size may name a block `let`'s variable or one a
%% lambda captures, as a parameter, and a top-level `let`, of this module or
%% another; one bound elsewhere in the same pattern, outside the bitstring,
%% is not in scope, and the error says so. A regression test for the
%% variables: the checker conformed before it was written. It does not
%% cover a receive clause's pattern, which the emitter's test runs.
bitstring_size_variables_test() ->
    ?assertEqual(ok, ok("fn f(n : Int, b : Bytes) : Int ="
                        " { let k = n; match b { <<x:size(k)>> -> x | _ -> 0 } }")),
    ?assertEqual(ok, ok("fn f(n : Int) : (Bytes) -> Int ="
                        " fn(b) = match b { <<x:size(n)>> -> x | _ -> 0 }")),
    ?assertEqual(ok, ok("let k = 8\nfn f(b : Bytes) : Int ="
                        " match b { <<x:size(k)>> -> x | _ -> 0 }")),
    ?assertEqual(ok, ok("let k = 8\nfn f(b : Bytes) : Int ="
                        " match b { <<x:size(k * 2 - -k)>> -> x | _ -> 0 }")),
    ?assertEqual("k is bound in the same pattern, and a size names a variable an earlier segment"
                 " of its bitstring binds, or one bound before the pattern",
                 refusal("fn f(p : #(Int, Bytes)) : Int ="
                         " match p { #(k, <<x:size(k)-bytes>>) -> k | _ -> 0 }")).

%% report §5.9, §5.11: a bitstring nested in a constructor or a tuple
%% covers nothing, as one at the top does not; a wildcard at its place
%% completes the match. A regression test: the checker conformed before it
%% was written.
nested_bitstring_coverage_test() ->
    ?assertEqual("match on Option(Bytes) is not exhaustive; missing Some(_)",
                 refusal("fn f(x : Option(Bytes)) : Int ="
                         " match x { Some(<<n>>) -> n | None -> 0 }")),
    ?assertEqual(ok, ok("fn f(x : Option(Bytes)) : Int ="
                        " match x { Some(<<n>>) -> n | None -> 0 | Some(_) -> 1 }")),
    ?assertEqual("match on #(Bytes, Int) is not exhaustive; missing #(_, _)",
                 refusal("fn f(p : #(Bytes, Int)) : Int = match p { #(<<x>>, n) -> n }")),
    ?assertEqual(ok, ok("fn f(p : #(Bytes, Int)) : Int ="
                        " match p { #(<<x>>, n) -> n | #(_, n) -> n }")).

%% report §5.11: a specifier's name is an ordinary identifier outside a
%% specifier list, so a value, a parameter and a pattern's variable may be
%% named `size`, `int` or `little`. A regression test: the checker
%% conformed before it was written; the parser's half is in
%% ern_parser_tests.
specifier_names_are_identifiers_test() ->
    ?assertEqual("(Int, Int) -> Bytes",
                 type_of("export fn build(size : Int, int : Int) : Bytes ="
                         " <<size:size(int)-big>>", build)),
    ?assertEqual("(Bytes) -> Int",
                 type_of("export fn parse(b : Bytes) : Int = match b {"
                         " <<size:size(16), little:bytes>> -> size | _ -> 0 }", parse)).

%% report §8.5, §4.2: a name bound inside a body — a pattern's variable,
%% a lambda's parameter, a block's binding — shadows a top-level one, so
%% it is no reference to it and makes no cycle. A `let` that calls such a
%% function was reported as depending on itself.
shadowed_name_is_no_reference_test() ->
    ?assertMatch({ok, _, _, _},
                 check("let one = pick([1])\n"
                       "fn pick(xs : List(Int)) : Int ="
                       " match xs { [one] -> one | _ -> 0 }\n")),
    ?assertMatch({ok, _, _, _},
                 check("let twice = apply(fn(n) = n * 2)\n"
                       "fn apply(f : (Int) -> Int) : Int = f(21)\n"
                       "fn other() : Int = { let twice = 2; twice }\n")),
    %% a real cycle is still a cycle
    ?assertEqual("the initializer of a depends on itself, through b",
                 refusal("let a = b()\nfn b() : Int = a\n")).

%%
%% Requirements (report §4.9), derived members (§3.5) and the fill (§5.6)
%%

%% report §4.9: a requirement names members of the signature's type
%% variables, which an operator on the variable, `compare` and a call
%% that needs them resolve to; it ends the declaration's printed type
%% (§11.5); written after the code
requirement_in_the_body_test() ->
    ?assertEqual("(List(a)) -> List(a) needs a.compare",
                 type_of("export fn f(list : List(a)) : List(a) needs a.compare =\n"
                         "    List.sort(list)\n", f)),
    ?assertEqual("(a, a) -> Bool needs a.compare",
                 type_of("export fn f(x : a, y : a) : Bool needs a.compare = x < y\n", f)),
    ?assertEqual("(a) -> a needs a.negate",
                 type_of("export fn f(x : a) : a needs a.negate = -x\n", f)),
    ?assertEqual("(a, a) -> a needs a.+, a.*",
                 type_of("export fn f(x : a, y : a) : a needs a.+, a.* = x * y + (x + y)\n", f)).

%% report §4.9: a requirement's variable stands in a value position of the
%% signature; written after the code
requirement_variable_test() ->
    ?assertEqual("b is no type variable of the signature",
                 refusal("fn f(x : a) : a needs b.compare = x")),
    %% an effect variable's own message: a regression test
    ?assertEqual({"e is an effect variable, and a requirement names a type variable in a value"
                  " position", undefined},
                 refusal_and_help("fn f(x : a) : a receiving e needs e.compare = x")),
    ?assertEqual(ok, ok("fn f() : List(a) needs a.compare = []")).

%% report §4.9, §11.5: a requirement names a variable's member once, the
%% second naming refused and the first labeled, an operator's and a local
%% fn's alike; one member on two variables is no repetition. Written with
%% the rule, which the report had been silent on
requirement_named_twice_test() ->
    #diagnostic{message = Message, span = Span, labels = Labels} =
        diagnostic("fn largest(list : List(a)) : Option(a) needs a.compare, a.compare =\n"
                   "    List.last(list)\n"),
    ?assertEqual("the requirement names a.compare twice", Message),
    ?assertMatch({1, 57, _}, Span),
    ?assertMatch([{{1, 46, _}, "first named here"}], Labels),
    ?assertEqual("the requirement names a.+ twice",
                 refusal("fn sum(x : a, y : a) : a needs a.+, a.+ = x + y\n")),
    ?assertEqual("the requirement names a.compare twice",
                 refusal("fn f() : Int = {\n"
                         "    fn same(x : a) : a needs a.compare, a.compare = x;\n"
                         "    same(1)\n"
                         "}\n")),
    ?assertEqual(ok, ok("fn f(x : a, y : b) : a needs a.compare, b.compare = x\n")).

%% report §4.9, §4.8: a member the requirement does not name is a type
%% error, by an operator beside another the requirement names, or by an
%% operator without a requirement; report §4.5: written by its name, it is
%% refused before; written after the code
member_not_declared_test() ->
    ?assertEqual({"`+` needs a.+, which f does not declare", "add `needs a.+` to f's signature"},
                 refusal_and_help("fn f(x : a, y : a) : a needs a.compare = x + y")),
    ?assertEqual({"`<` needs a.compare, which f does not declare",
                  "add `needs a.compare` to f's signature"},
                 refusal_and_help("fn f(x : a, y : a) : Bool = x < y")),
    ?assertEqual("`-` needs a.negate, which f does not declare",
                 refusal("fn f(x : a) : a = -x")),
    ?assertEqual({"`a.compare` names a member, which an expression reaches through `compare`",
                  "write `compare(x, y)`"},
                 refusal_and_help("fn f(x : a, y : a) : Ordering = a.compare(x, y)")).

%% report §4.9, §4.5: in the body, a member the requirement names is
%% reached as on a known type, by `compare`, prefix `-` and the operators,
%% and its name `a.compare` stands in no expression, called or as a
%% value, the help writing what reaches it. Written with the rule
member_named_under_a_requirement_test() ->
    ?assertEqual({"`a.compare` names a member, which an expression reaches through `compare`",
                  "write `compare(x, y)`"},
                 refusal_and_help("fn f(x : a, y : a) : Ordering needs a.compare ="
                                  " a.compare(x, y)")),
    ?assertEqual({"`a.compare` names a member, which an expression reaches through `compare`",
                  "write `compare`"},
                 refusal_and_help("fn f(x : a) : (a, a) -> Ordering needs a.compare ="
                                  " a.compare")),
    ?assertEqual({"`a.negate` names a member, which an expression reaches through prefix `-`",
                  "write `-x`"},
                 refusal_and_help("fn f(x : a) : a needs a.negate = a.negate(x)")),
    ?assertEqual("(a, a) -> #(Ordering, Bool, a) needs a.compare, a.negate",
                 type_of("export fn f(x : a, y : a) : #(Ordering, Bool, a)"
                         " needs a.compare, a.negate = #(compare(x, y), x < y, -x)", f)),
    %% the requirement's member as a value is the prelude's `compare`, or a lambda
    ?assertEqual("(List(a)) -> List(Ordering) needs a.compare",
                 type_of("export fn f(list : List(a)) : List(Ordering) needs a.compare ="
                         " List.map(list, fn(x) = compare(x, x))", f)),
    ?assertEqual(ok, ok("fn f(list : List(a)) : List(a) needs a.negate ="
                        " List.map(list, fn(x) = -x)")).

%% report §4.9: `a.show` names nothing in a body, and the help for it names
%% `Io.show`, which writes the value under `needs a.show`. A regression
%% test: the help named `a.compare`, a member, where the declaration already
%% wrote `needs a.show`
show_named_in_body_test() ->
    ?assertEqual({"unknown name a",
                  "`a.show` names nothing in a body; under `needs a.show`, write the value"
                  " with `Io.show`"},
                 refusal_and_help("fn describe(x : a) : String needs a.show = a.show(x)")),
    ?assertEqual(ok, ok("fn describe(x : a) : String needs a.show = Io.show(x)")).

%% report §3.5: `a.member`, where `a` is a type variable of the signature
%% and no value named `a` is in scope, selects nothing and is refused; where
%% a value named `a` is in scope, it is a selection on that value, which a
%% parameter's type decides
type_variable_selects_nothing_test() ->
    ?assertEqual({"`a.compare` names a member, which an expression reaches through `compare`",
                  "write `compare(x, y)`"},
                 refusal_and_help("fn f(x : a, y : a) : Ordering needs a.compare ="
                                  " a.compare(x, y)")),
    ?assertEqual({"unknown name a",
                  "a is a type variable of the signature, which names a type and no value"},
                 refusal_and_help("fn f(x : a) : Int = a.size(x)")),
    ?assertEqual(ok, ok("type Ops = Ops(compare : (Int, Int) -> Ordering)\n"
                        "fn f(a : Ops, x : b) : Ordering = a.compare(1, 2)")).

%% report §11.5, §4.9, §4.8: a field read on a value of a type variable of
%% the signature names the variable, whose values have no field, and the
%% declaration whose signature writes it; where the requirement names the
%% member at the variable, the help writes what reaches it, `compare` or
%% prefix `-` (§4.5), and where it names none of the field's name, or the
%% field is `show`, which is no member, there is none. A regression test,
%% written after the code: the read asked for an annotation, which does not
%% help (the tour's spike, the log's *Two Messages, and the Runtime's
%% Frames Weighed Again*); it does not cover the prompt
member_read_on_a_value_test() ->
    Tally = "export abstract type Tally(k) = Tally(Map(k, Int))\n"
            "export fn report(Tally(counts)) : List(#(k, Int)) needs k.compare =\n",
    ?assertEqual({"a value of k, a type variable of report's signature, has no field compare",
                  "under `needs k.compare`, write `compare(..., ...)`"},
                 refusal_and_help(Tally ++ "    List.filter(Map.toList(counts),"
                                           " fn(#(a, _)) = a.compare(a) == Equal)\n")),
    ?assertEqual(ok, ok(Tally ++ "    List.sortBy(Map.toList(counts), fn(#(key, _)) = key)\n")),
    ?assertEqual({"a value of a, a type variable of f's signature, has no field negate",
                  "under `needs a.negate`, write `-(...)`"},
                 refusal_and_help("fn f(x : a) : a needs a.negate = x.negate()")),
    %% a local fn's own requirement, and the enclosing one's in force in it
    ?assertEqual("under `needs b.compare`, write `compare(..., ...)`",
                 element(2, refusal_and_help("fn f(list : List(a)) : Int = {\n"
                                             "    fn g(x : b, y : b) : Ordering needs b.compare ="
                                             " x.compare(y);\n"
                                             "    0\n"
                                             "}\n"))),
    ?assertEqual({"a value of a, a type variable of f's signature, has no field compare",
                  "under `needs a.compare`, write `compare(..., ...)`"},
                 refusal_and_help("fn f(list : List(a)) : List(a) needs a.compare = {\n"
                                  "    fn g(x : a, y : a) : Ordering = x.compare(y);\n"
                                  "    List.filter(list, fn(x) = g(x, x) == Equal)\n"
                                  "}\n")),
    ?assertEqual({"a value of a, a type variable of f's signature, has no field compare",
                  undefined},
                 refusal_and_help("fn f(x : a, y : a) : Ordering needs a.+ = x.compare(y)")),
    ?assertEqual({"a value of a, a type variable of f's signature, has no field show",
                  undefined},
                 refusal_and_help("fn f(x : a) : String needs a.show = x.show()")),
    ?assertEqual({"a value of a, a type variable of f's signature, has no field x", undefined},
                 refusal_and_help("fn f(p : a) : Int = p.x")).

%% report §4.9: a call writes nothing for a requirement: at a known type
%% the compiler supplies the type's member, at a type variable the
%% enclosing requirement does, and otherwise the call is refused; written
%% after the code
requirement_supplied_test() ->
    ?assertEqual(ok, ok("fn f() : List(Int) = OrderedSet.toList(OrderedSet.fromList([3, 1]))")),
    ?assertEqual(ok, ok("fn unique(list : List(a)) : List(a) needs a.compare =\n"
                        "    OrderedSet.toList(OrderedSet.fromList(list))")),
    ?assertEqual({"OrderedSet.fromList needs a.compare, which unique does not declare",
                  "add `needs a.compare` to unique's signature"},
                 refusal_and_help("fn unique(list : List(a)) : List(a) =\n"
                         "    OrderedSet.toList(OrderedSet.fromList(list))")),
    ?assertEqual("OrderedSet.fromList needs Map(Int, Int).compare, and Map(Int, Int) has no"
                 " compare",
                 refusal("fn f(m : Map(Int, Int)) : Int =\n"
                         "    OrderedSet.size(OrderedSet.fromList([m]))")),
    %% the member's shape, its result the type itself
    ?assertEqual({"total needs Vec.+ : (Vec, Vec) -> Vec, and Vec.+ answers Float",
                  "a requirement names `+` at one type, (a, a) -> a; a function that takes"
                  " the operation"
                  " as a parameter takes this one"},
                 refusal_and_help("type Vec = Vec(Float)\n"
                                  "fn Vec.+(Vec(a) : Vec, Vec(b) : Vec) : Float = a + b\n"
                                  "fn total(list : List(a), zero : a) : a needs a.+ =\n"
                                  "    List.foldLeft(list, zero, fn(acc, x) = acc + x)\n"
                                  "fn f() : Vec = total([Vec(1.0)], Vec(0.0))")),
    %% a top-level let declares no requirement
    ?assertEqual({"OrderedSet.fromList needs a.compare, which a top-level `let` cannot declare",
                  "declare a `fn` with `needs a.compare`"},
                 refusal_and_help("let f = OrderedSet.fromList")).

%% report §4.9: the requirement in force is the enclosing `fn` declaration's,
%% in a lambda and in a block fn that shares its variables; a let-bound
%% lambda's own variable is generalized before a call ties it to the
%% signature's, and a block fn declares its own; written after the code
requirement_reach_test() ->
    ?assertEqual(ok, ok("fn f(list : List(a)) : List(List(a)) needs a.compare =\n"
                        "    List.map(list, fn(x) = OrderedSet.toList(OrderedSet.fromList([x])))")),
    ?assertEqual(ok, ok("fn f(list : List(a)) : Option(a) needs a.compare = {\n"
                        "    fn larger(x : a, y : a) : a = if x < y then y else x;\n"
                        "    List.find(list, fn(x) = larger(x, x) == x)\n}")),
    ?assertEqual(ok, ok("fn f(list : List(a)) : List(a) needs a.compare = {\n"
                        "    fn sorted(xs : List(b)) : List(b) needs b.compare =\n"
                        "        OrderedSet.toList(OrderedSet.fromList(xs));\n"
                        "    sorted(list)\n}")),
    %% report §11.5: the variable is build's own, which f's type does not
    %% hold, so that an annotation of build's parameter fixes it and no
    %% requirement of f's can name it (the log's *One Name for Every Order*)
    ?assertEqual({"OrderedSet.fromList needs a.compare, at the a of List(a), a type variable"
                  " no requirement can name",
                  "annotate the parameter, `xs : List(...)`"},
                 refusal_and_help("fn f(list : List(Int)) : Int = {\n"
                                  "    let build = fn(xs) = OrderedSet.fromList(xs);\n"
                                  "    OrderedSet.size(build(list))\n}")).

%% report §4.9: a declaration with a requirement taken as a value is the
%% function with its members supplied; written after the code
requirement_as_a_value_test() ->
    ?assertEqual(ok, ok("fn putAll(list : List(a)) : OrderedSet.Set(a) needs a.compare =\n"
                        "    List.foldLeft(list, OrderedSet.empty, OrderedSet.put)")),
    ?assertEqual(ok, ok("fn f() : (OrderedSet.Set(Int), Int) -> OrderedSet.Set(Int) ="
                        " OrderedSet.put")).

%% report §3.5, §4.9: a type that derives compare gains the member, ordered by
%% constructor then field, with the requirement its comparison reaches; an
%% operator on it resolves to it, and members supply members; written after
%% the code
derives_test() ->
    Types = "export type Date = Date(year : Int, month : Int, day : Int) derives compare\n"
            "export type Pair(a, b) = Pair(first : a, second : b) derives compare\n"
            "export type Tree(a) = Leaf | Node(left : Tree(a), value : a, right : Tree(a))"
            " derives compare\n",
    ?assertEqual("(M.Date, M.Date) -> Ordering", member_type_of(Types, 'Date', compare)),
    ?assertEqual("(M.Pair(a, b), M.Pair(a, b)) -> Ordering needs a.compare, b.compare",
                 member_type_of(Types, 'Pair', compare)),
    ?assertEqual("(M.Tree(a), M.Tree(a)) -> Ordering needs a.compare",
                 member_type_of(Types, 'Tree', compare)),
    ?assertEqual(ok, ok(Types ++ "fn earlier(x : Date, y : Date) : Bool = x < y\n"
                        "fn f(x : Pair(Int, String)) : Bool = x > x\n"
                        "fn g(x : Pair(a, b)) : Bool needs a.compare, b.compare = x <= x\n")),
    ?assertEqual("(M.Task, M.Task) -> Ordering",
                 member_type_of("export type Task = Task(due : Int, done : Bool)"
                                " derives compare\n", 'Task', compare)),
    ?assertEqual("OrderedSet.fromList needs Pair(Set(Int), Int).compare, and Set(Int) has no"
                 " compare",
                 refusal(Types ++ "fn f(x : Pair(Set(Int), Int)) : Int =\n"
                         "    OrderedSet.size(OrderedSet.fromList([x]))\n")),
    %% a parameter the comparison does not reach is not required
    ?assertEqual("(M.Holder(a), M.Holder(a)) -> Ordering",
                 member_type_of("export type Wrap(a) = Wrap(Int)\n"
                                "export fn Wrap.compare(Wrap(x) : Wrap(a), Wrap(y) : Wrap(a))"
                                " : Ordering =\n"
                                "    compare(x, y)\n"
                                "export type Holder(a) = Holder(Wrap(a)) derives compare\n",
                                'Holder', compare)).

%% report §3.10, §9.3, §9.6, §4.9, §3.5: a tuple and a list are ordered
%% where every component type is, component by component, and Option and
%% Either where their elements are: `<` on each, a requirement at each
%% supplied from its elements' and reaching through to the enclosing
%% requirement, `List.compare`, `Option.compare` and `Either.compare`
%% with their requirements, a derived compare over fields of all four, and
%% the refusals naming the component without one. Written with the rule
%% (the log's *The Review's Decisions*)
structural_compare_test() ->
    ?assertEqual(ok, ok("fn a(x : #(Int, String)) : Bool = x < #(1, \"b\")\n"
                        "fn b(x : List(List(Int))) : Bool = x >= [[1]]\n"
                        "fn c(x : Option(String)) : Bool = x > None\n"
                        "fn d(x : Either(Int, Char)) : Bool = x <= Right('a')\n"
                        "fn e(x : #(a, List(a))) : Bool needs a.compare = x < x\n"
                        "fn f(x : List(#(a, Option(a)))) : Int needs a.compare =\n"
                        "    OrderedSet.size(OrderedSet.fromList(x))\n"
                        "fn g(x : #(Int, Bool)) : Bool = x < x\n"
                        "fn h(x : List(Bool)) : Int =\n"
                        "    OrderedSet.size(OrderedSet.fromList([x]))\n")),
    ?assertEqual(ok, ok("fn a(x : List(Int)) : Ordering = compare(x, [2])\n"
                        "fn b(x : Option(a)) : Ordering needs a.compare = compare(x, None)\n"
                        "fn c(x : List(Either(Int, String))) : List(Either(Int, String)) =\n"
                        "    List.sort(x)\n")),
    ?assertEqual("(M.Row(a), M.Row(a)) -> Ordering needs a.compare",
                 member_type_of("export type Row(a) = Row(key : #(Int, a), tags : List(String),"
                                " at : Option(a), why : Either(String, Int)) derives compare\n",
                                'Row', compare)),
    ?assertEqual("`<` needs #(Int, Path).compare, and Path has no compare",
                 refusal("fn f(x : #(Int, Path)) : Bool = x < x")),
    ?assertEqual("OrderedSet.fromList needs List(Map(Int, Int)).compare, and Map(Int, Int) has"
                 " no compare",
                 refusal("fn f(x : List(Map(Int, Int))) : Int =\n"
                         "    OrderedSet.size(OrderedSet.fromList([x]))")),
    ?assertEqual({"OrderedSet.fromList needs a.compare, which f does not declare",
                  "add `needs a.compare` to f's signature"},
                 refusal_and_help("fn f(x : Option(a)) : Int =\n"
                                  "    OrderedSet.size(OrderedSet.fromList([x]))")).

%% report §3.10, §9.6, §4.9: the prelude's `compare(a, b)` is the operand
%% type's compare, resolved as `<` is: a known type's member, a tuple's
%% order, a list's and a derived one, the requirement's member at a type
%% variable of the signature, and as a value; and refused where `<` is, on
%% a type without an order, on an open type and on a type variable no
%% requirement names. Written with the rule (the log's *One Name for Every
%% Order*)
prelude_compare_test() ->
    ?assertEqual(ok, ok("type Day = Mon | Tue derives compare\n"
                        "fn a() : Ordering = compare(1, 2)\n"
                        "fn b() : Ordering = compare(\"b\", \"a\")\n"
                        "fn c() : Ordering = compare(#(1, \"a\"), #(1, \"b\"))\n"
                        "fn d() : Ordering = compare([Tue], [Mon, Tue])\n"
                        "fn e(pairs : List(#(String, Int))) : List(#(String, Int)) =\n"
                        "    List.sort(pairs)\n"
                        "fn g() : (#(Int, Char), #(Int, Char)) -> Ordering = compare\n")),
    ?assertEqual("(a, a) -> Ordering needs a.compare",
                 type_of("export fn f(x : a, y : a) : Ordering needs a.compare = compare(x, y)",
                         f)),
    ?assertEqual("() -> Ordering", type_of("export fn f() = compare(true, false)", f)),
    ?assertEqual({"compare needs Set(Int).compare, and Set(Int) has no compare",
                  "hold it in a type of your own that declares `compare`"},
                 refusal_and_help("fn f(a : Set(Int), b : Set(Int)) : Ordering = compare(a, b)")),
    ?assertEqual({"`<` needs Set(Int).compare, and Set(Int) has no compare",
                  "hold it in a type of your own that declares `compare`"},
                 refusal_and_help("fn f(a : Set(Int), b : Set(Int)) : Bool = a < b")),
    ?assertEqual("compare needs a.compare, at the a of Either(a, Int), a type variable no"
                 " requirement can name",
                 refusal("fn f() : Ordering = compare(Right(2), Right(1))")),
    ?assertEqual("`<` needs a.compare, at the a of Either(a, Int), a type variable no"
                 " requirement can name",
                 refusal("fn f() : Bool = Right(2) < Right(1)")),
    ?assertEqual({"compare needs a.compare, which f does not declare",
                  "add `needs a.compare` to f's signature"},
                 refusal_and_help("fn f(x : a, y : a) : Ordering = compare(x, y)")).

%% report §11.5, §3.5, §4.7: a member a known type lacks is named with the
%% help that fits: a foreign type of the module takes its compare by a `fn`
%% alone, since it derives nothing, `give Handle a compare` without its
%% `derives compare`; a function type's member is named apart
%% from the type, which would read as a function whose result is the
%% member, and has no help; and a fill whose variable is the enclosing
%% signature's takes the requirement there (§5.6, §4.9). A regression
%% test, written after the code, where `derives compare` was offered to a
%% foreign type, the message read `(Int) -> Int.compare`, and the fill
%% asked for an annotation; it does not cover a foreign type of another
%% module, which takes the help of any type of another's
member_helps_test() ->
    ?assertEqual({"compare needs Handle.compare, and Handle has no compare",
                  "give Handle a compare, `fn Handle.compare`"},
                 refusal_and_help("foreign type Handle\nforeign fn make() : Handle = \"m:f/0\"\n"
                                  "fn f() : Ordering = compare(make(), make())\n")),
    ?assertMatch({error, [#diagnostic{message = "List.sort needs the compare of (Int) -> Int,"
                                                " and (Int) -> Int has no compare",
                                      help = undefined}]},
                 check("fn f() : List((Int) -> Int) = List.sort([fn(x : Int) = x])\n")),
    ?assertEqual({"OrderedSet.fromList needs a.compare, which sorted does not declare",
                  "add `needs a.compare` to sorted's signature"},
                 refusal_and_help("type Ops(s, a) = Ops(fromList : (List(a)) -> s,"
                                  " toList : (s) -> List(a))\n"
                                  "fn sorted(list : List(a)) : List(a) = {\n"
                                  "    let ops : Ops(OrderedSet.Set(a), a) = Ops(..OrderedSet);\n"
                                  "    ops.toList(ops.fromList(list))\n}\n")).

%% report §11.5, §4.9: the help of a comparison or a call at a type
%% variable no requirement names fits where the variable stands: one a
%% signature writes takes the requirement there; one the definition's type
%% holds, written by none, is annotated with a variable of the signature;
%% and one nothing fixes, a type argument no operand determines, is fixed
%% by an annotation where the value is bound, the type written with `...`
%% for the open part. Written with the rule (the log's *One Name for Every
%% Order*)
open_comparison_help_test() ->
    ?assertEqual({"`<` needs a.compare, which f does not declare",
                  "add `needs a.compare` to f's signature"},
                 refusal_and_help("fn f(x : List(a)) : Bool = x < x")),
    ?assertEqual({"compare needs a.compare, at a type variable no requirement can name",
                  "annotate it with a type variable of f's signature, and add the requirement"
                  " there"},
                 refusal_and_help("fn f(x, y) = compare(x, y)")),
    ?assertEqual({"`<` needs a.compare, at the a of Either(a, Int), a type variable no"
                  " requirement can name",
                  "annotate the value where it is bound, `let value : Either(..., Int) = ...`"},
                 refusal_and_help("fn f() : Bool = Right(2) < Right(1)")),
    ?assertEqual({"`<` needs a.compare, at the a of List(a), a type variable no requirement"
                  " can name",
                  "annotate the value where it is bound, `let value : List(...) = ...`"},
                 refusal_and_help("fn f() : Bool = [] < []")),
    ?assertEqual({"compare needs a.compare, at the a of #(Option(a), Int), a type variable"
                  " no requirement can name",
                  "annotate the value where it is bound, `let value : #(Option(...), Int) ="
                  " ...`"},
                 refusal_and_help("fn f() : Ordering = compare(#(None, 1), #(None, 2))")),
    %% report §4.9: a call names the first of the callee's parameter types
    %% that holds the variable, as the call instantiates them, or else its
    %% result type, and a type that is the variable alone is not named
    Both = "fn both(x : List(t), y : Option(t)) : Bool needs t.compare = true\n",
    ?assertEqual({"both needs a.compare, at the a of List(a), a type variable no requirement"
                  " can name",
                  "annotate the value where it is bound"},
                 refusal_and_help(Both ++ "fn f() : Bool = both([], None)")),
    ?assertEqual({"both needs a.compare, at the a of List(Either(a, Int)), a type variable no"
                  " requirement can name",
                  "annotate the value where it is bound, `let value : Either(..., Int) = ...`"},
                 refusal_and_help(Both ++ "fn f() : Bool = both([Right(1)], None)")),
    ?assertEqual({"none needs a.compare, at the a of List(a), a type variable no requirement"
                  " can name",
                  "annotate the value where it is bound"},
                 refusal_and_help("fn none(n : Int) : List(t) needs t.compare = []\n"
                                  "fn f() : Int = List.size(none(1))")),
    ?assertEqual({"one needs a.compare, at a type variable no requirement can name",
                  "annotate the value where it is bound"},
                 refusal_and_help("fn one(x : t) : Int needs t.compare = 1\n"
                                  "fn first(xs : List(t)) : t = first(xs)\n"
                                  "fn f() : Int = one(first([]))")),
    %% a name taken as a value is no call, and names no type
    ?assertEqual({"OrderedSet.fromList needs b.compare, at a type variable no requirement can"
                  " name",
                  "annotate the value where it is bound"},
                 refusal_and_help("fn f(x : a) : a = { let _ = OrderedSet.fromList; x }")),
    ?assertEqual(ok, ok("fn f() : Bool = {\n"
                        "    let e : Either(String, Int) = Right(2);\n"
                        "    e < Right(1)\n}")).

%% report §4.9, §11.5: where the type of a lambda's parameter in scope at
%% the use holds the variable no requirement can name, the help names that
%% parameter, the nearest lambda's first and the first of its parameters,
%% and writes its type with `...` for the open parts, whether the variable
%% reaches the use through the parameter or through a local, and whether
%% the lambda is bound by a `let` or passed; where none holds it, the value
%% is annotated where it is bound. The helps of a variable the definition's
%% type holds, of a top-level `let` and of an input at the prompt stand.
%% Written with the code
lambda_parameter_help_test() ->
    Line = fun(Needer, At) ->
                   Needer ++ " needs a.compare, " ++ At ++ "a type variable no requirement can name"
           end,
    List = "at the a of List(a), ",
    ?assertEqual({Line("OrderedSet.fromList", List), "annotate the parameter, `xs : List(...)`"},
                 refusal_and_help("fn f(list : List(Int)) : Int = {\n"
                                  "    let build = fn(xs) = OrderedSet.fromList(xs);\n"
                                  "    OrderedSet.size(build(list))\n}")),
    ?assertEqual({Line("largest", "at "), "annotate the parameter, `p : ...`"},
                 refusal_and_help("fn largest(x : a, y : a) : a needs a.compare ="
                                  " if x < y then y else x\n"
                                  "fn f() : Int = {\n"
                                  "    let pick = fn(p, q) = largest(p, q);\n"
                                  "    pick(1, 2)\n}")),
    ?assertEqual({Line("compare", "at "), "annotate the parameter, `x : ...`"},
                 refusal_and_help("fn f() : Ordering = {\n"
                                  "    let order = fn(x, y) = compare(x, y);\n"
                                  "    order(1, 2)\n}")),
    ?assertEqual({Line("OrderedSet.fromList", List), "annotate the parameter, `xs : List(...)`"},
                 refusal_and_help("fn f(list : List(Int)) : Int = {\n"
                                  "    let build = fn(xs) = {\n"
                                  "        let ys = List.reverse(xs);\n"
                                  "        OrderedSet.fromList(ys)\n"
                                  "    };\n"
                                  "    OrderedSet.size(build(list))\n}")),
    ?assertEqual({Line("OrderedSet.fromList", List), "annotate the parameter, `xs : List(...)`"},
                 refusal_and_help("fn g(list : List(List(Int))) : Int = {\n"
                                  "    let f = fn(xss) = List.map(xss, fn(xs) ="
                                  " OrderedSet.fromList(xs));\n"
                                  "    List.size(f(list))\n}")),
    ?assertEqual({Line("`<`", List), "annotate the parameter, `xs : List(...)`"},
                 refusal_and_help("fn f() : Bool = {\n"
                                  "    let lt = fn(xs) = xs < [];\n"
                                  "    lt([1])\n}")),
    ?assertEqual({Line("OrderedSet.fromList", List), "annotate the parameter, `xs : List(...)`"},
                 refusal_and_help("fn f() : Int = {\n"
                                  "    let xss = [];\n"
                                  "    List.size(List.map(xss, fn(xs) ="
                                  " OrderedSet.fromList(xs)))\n}")),
    ?assertEqual({Line("OrderedSet.fromList", List), "annotate the value where it is bound"},
                 refusal_and_help("fn f() : Int = {\n"
                                  "    let build = fn() = OrderedSet.fromList([]);\n"
                                  "    OrderedSet.size(build())\n}")),
    Held = "annotate it with a type variable of build's signature, and add the requirement"
           " there",
    ?assertEqual({Line("OrderedSet.fromList", List), Held},
                 refusal_and_help("fn build(xs) = OrderedSet.fromList(xs)")),
    ?assertEqual({Line("OrderedSet.fromList", List), Held},
                 refusal_and_help("fn f(list : List(Int)) : Int = {\n"
                                  "    fn build(xs) = OrderedSet.fromList(xs);\n"
                                  "    OrderedSet.size(build(list))\n}")),
    ?assertEqual({"OrderedSet.fromList needs a.compare, which a top-level `let` cannot declare",
                  "declare a `fn` with `needs a.compare`"},
                 refusal_and_help("let build = fn(xs) = OrderedSet.fromList(xs)")),
    %% report §11.2: an input at the prompt, which the shell checks as the
    %% body of `fn '$input'()`
    {ok, [Input]} = ern_parser:parse_string("fn input() = fn(xs) = OrderedSet.fromList(xs)"),
    Prompt = Line("OrderedSet.fromList", List),
    ?assertMatch({error, [#diagnostic{message = Prompt,
                                      help = "apply it at a known type, or declare a `fn` with"
                                             " the requirement"}]},
                 ern_typecheck:check(['$Input1'], [Input#fn_declaration{name = '$input'}], [],
                                     #{}, ern_typecheck:prelude_env())).

%% report §4.9, §11.5: where the annotation of the lambda's parameter the
%% help names writes the variable, the help declares a `fn` with the
%% requirement, which keeps the program generic; a regression test: it
%% asked for the parameter's annotation, which it had
annotated_lambda_parameter_help_test() ->
    ?assertEqual({"OrderedSet.fromList needs b.compare, at the b of List(b), a type variable no"
                  " requirement can name",
                  "declare a `fn` with `needs b.compare`"},
                 refusal_and_help("fn f() : Unit = {\n"
                                  "    let build = fn(xs : List(b)) = OrderedSet.fromList(xs);\n"
                                  "    let _ = build([1, 2]);\n"
                                  "    Unit\n}")),
    ?assertEqual(ok, ok("fn f() : Unit = {\n"
                        "    fn build(xs : List(b)) : OrderedSet.Set(b) needs b.compare ="
                        " OrderedSet.fromList(xs);\n"
                        "    let _ = build([1, 2]);\n"
                        "    Unit\n}")).

%% report §4.9, Appendix E.1: a help's form leaves out a function type's
%% effect variable that is not process-only, with its `receiving`: a
%% parameter's form and `Io.show`'s `let value` form; a process-only one
%% keeps `receiving ...` (not_generalized_effect_variable_is_none_test). A
%% regression test: each wrote `receiving ...`, where the form without it
%% builds
open_effect_left_out_of_form_test() ->
    ?assertEqual({"OrderedSet.fromList needs a.compare, at the a of List(a), a type variable no"
                  " requirement can name",
                  "annotate the parameter, `g : () -> List(...)`"},
                 refusal_and_help("fn f() : Unit = {\n"
                                  "    let build = fn(g) = OrderedSet.fromList(g());\n"
                                  "    let _ = build(fn() = [1, 2]);\n"
                                  "    Unit\n}")),
    ?assertEqual(ok, ok("fn f() : Unit = {\n"
                        "    let build = fn(g : () -> List(Int)) = OrderedSet.fromList(g());\n"
                        "    let _ = build(fn() = [1, 2]);\n"
                        "    Unit\n}")),
    ?assertEqual("bind the value with an annotation, `let value : #(..., () -> ...) = ...`, and"
                 " show that; at a type variable of the signature, a requirement `needs a.show`"
                 " lets it write the value",
                 element(2, refusal_and_help("fn f() : Unit = {\n"
                                             "    let s = fn(g) = Io.show(#(g(), g));\n"
                                             "    Io.println(s(fn() = 1))\n}"))).

%% report §4.9, §11.5: the help that annotates with a type variable of the
%% nearest enclosing `fn`'s signature is given only where no type around
%% that `fn` holds the variable, which its signature could not name: a
%% lambda's parameter that holds it is named, and a top-level `fn`'s
%% parameter that holds it leaves the value to annotate where it is bound;
%% where the `fn` is the one whose parameter holds it, the help stands. A
%% regression test: a local `fn` was told to annotate its signature
local_fn_signature_help_test() ->
    Line = "OrderedSet.fromList needs a.compare, at the a of List(a), a type variable no"
           " requirement can name",
    ?assertEqual({Line, "annotate the parameter, `xs : List(...)`"},
                 refusal_and_help("fn f() : Unit = {\n"
                                  "    let build = fn(xs) = {\n"
                                  "        fn g() = OrderedSet.fromList(xs);\n"
                                  "        g()\n"
                                  "    };\n"
                                  "    let _ = build([1, 2]);\n"
                                  "    Unit\n}")),
    ?assertEqual({Line, "annotate the value where it is bound"},
                 refusal_and_help("fn top(xs) = {\n"
                                  "    fn g() = OrderedSet.fromList(xs);\n"
                                  "    g()\n}")),
    ?assertEqual({Line, "annotate it with a type variable of top's signature, and add the"
                        " requirement there"},
                 refusal_and_help("fn top(xs) = {\n"
                                  "    let build = fn() = OrderedSet.fromList(xs);\n"
                                  "    build()\n}")),
    ?assertEqual({Line, "annotate it with a type variable of g's signature, and add the"
                        " requirement there"},
                 refusal_and_help("fn top() = {\n"
                                  "    fn g(ys) = {\n"
                                  "        let build = fn() = OrderedSet.fromList(ys);\n"
                                  "        build()\n"
                                  "    };\n"
                                  "    g([1])\n}")).

%% report §4.8, §4.9, §11.5: the help that annotates a parameter that is a
%% pattern, of a `fn` or of a lambda, writes the whole parameter as the
%% program wrote it, since a name a pattern binds takes no annotation:
%% §4.8's form stays `...`, for an operator's operand, a field read and a
%% hole, and §4.9's writes the parameter's type with `...` for its open
%% parts. A constructor's pattern, its fields named or punned, a nested
%% tuple, a wildcard and an `as` are written as written, and each program
%% annotated so builds. A regression test, written with the fix: §4.8's
%% help wrote `a : ...` for `fn add(#(a, b)) = a + b`, which no parameter
%% takes
pattern_parameter_help_test() ->
    Operand = "the operand type of `+` is not determined",
    Parameter = fun(Form) -> "annotate the parameter, `" ++ Form ++ "`" end,
    ?assertEqual({Operand, Parameter("#(a, b) : ...")},
                 refusal_and_help("fn add(#(a, b)) = a + b")),
    ?assertEqual(ok, ok("fn add(#(a, b) : #(Int, Int)) = a + b")),
    P = "type P = P(x : Int, y : Int)\n",
    ?assertEqual({Operand, Parameter("#(p, n) : ...")},
                 refusal_and_help(P ++ "fn sum(pairs) = List.map(pairs, fn(#(p, n)) = p.x + n)")),
    ?assertEqual({"the type whose field x is read is not determined",
                  Parameter("#(p, n) : ...")},
                 refusal_and_help(P ++ "fn firsts(pairs) = List.map(pairs, fn(#(p, n)) = p.x)")),
    ?assertEqual(ok, ok(P ++ "fn sum(pairs) = List.map(pairs, fn(#(p, n) : #(P, Int)) = p.x + n)")),
    Box = "type Box(a) = Box(a)\n",
    ?assertEqual({Operand, Parameter("Box(v) : ...")},
                 refusal_and_help(Box ++ "fn twice(Box(v)) = v + v")),
    ?assertEqual(ok, ok(Box ++ "fn twice(Box(v) : Box(Int)) = v + v")),
    Pt = "type Pt(a) = Pt(x : a, y : a)\n",
    ?assertEqual({Operand, Parameter("Pt(x = a, y = b) : ...")},
                 refusal_and_help(Pt ++ "fn sum(Pt(x = a, y = b)) = a + b")),
    ?assertEqual({Operand, Parameter("Pt(=x, =y) : ...")},
                 refusal_and_help(Pt ++ "fn sum(Pt(=x, =y)) = x + y")),
    ?assertEqual(ok, ok(Pt ++ "fn sum(Pt(=x, =y) : Pt(Int)) = x + y")),
    ?assertEqual({Operand, Parameter("#(#(a, b), c) : ...")},
                 refusal_and_help("fn add(#(#(a, b), c)) = a + c")),
    ?assertEqual(ok, ok("fn add(#(#(a, b), c) : #(#(Int, Int), Int)) = a + c")),
    ?assertEqual({Operand, Parameter("#(a, _) : ...")},
                 refusal_and_help("fn add(#(a, _)) = a + a")),
    ?assertEqual({Operand, Parameter("#(a, b) as pair : ...")},
                 refusal_and_help("fn add(#(a, b) as pair) = a + b")),
    ?assertEqual(ok, ok("fn add(#(a, b) as pair : #(Int, Int)) = a + b")),
    ?assertEqual({"the type of `\\{a}` is not determined", Parameter("#(a, b) : ...")},
                 refusal_and_help("fn label(#(a, b)) = \"\\{a}\"")),
    %% report §4.9: the requirement's help, the parameter's type written
    Build = fun(Param) ->
                    "fn f() : Int = {\n"
                    "    let build = fn(" ++ Param ++ ") ="
                    " OrderedSet.size(OrderedSet.fromList(xs)) + n;\n"
                    "    build(#([1], 2))\n}"
            end,
    Line = "OrderedSet.fromList needs a.compare, at the a of List(a), a type variable no"
           " requirement can name",
    ?assertEqual({Line, Parameter("#(xs, n) : #(List(...), Int)")},
                 refusal_and_help(Build("#(xs, n)"))),
    ?assertEqual(ok, ok(Build("#(xs, n) : #(List(Int), Int)"))),
    ?assertEqual({Line, Parameter("#(xs, n) as pair : #(List(...), Int)")},
                 refusal_and_help(Build("#(xs, n) as pair"))),
    ?assertEqual({Line, Parameter("#(xs, n) : #(List(...), ...)")},
                 refusal_and_help("fn f() : Int = {\n"
                                  "    let build = fn(#(xs, n)) = OrderedSet.fromList(xs);\n"
                                  "    0\n}")).

%% report §5.10, §5.9, §6.3: a pattern in parentheses is the pattern inside
%% to the checker, at either side of `::`, inside `as`, in a field, a
%% segment, a `receive`'s clause and a block's `let`: it binds and is typed
%% as that pattern, covers and is covered as it, and the missing pattern
%% of a list of lists is written with the parentheses it needs
parenthesized_pattern_checked_test() ->
    ?assertEqual(ok, ok("fn first(items : List(Option(Int))) : Option(Int) =\n"
                        "    match items { (Some(v) as head) :: rest -> head | _ -> None }\n")),
    ?assertEqual(ok, ok("fn heads(items : List(List(Int))) : Int =\n"
                        "    match items { (x :: _) :: _ -> x | ([]) :: _ -> 0 | [] -> 0 }\n")),
    ?assertEqual("match on List(List(Int)) is not exhaustive; missing (_ :: _) :: _",
                 refusal("fn f(items : List(List(Int))) : Int =\n"
                         "    match items { [] -> 0 | ([]) :: _ -> 1 }\n")),
    ?assertEqual("this clause can never match",
                 refusal("fn f(x : Option(Int)) : Int = match x { (_) -> 0 | (Some(1)) -> 1 }")),
    ?assertEqual("the pattern does not fit the value: expected Int, found String",
                 refusal("fn f(x : Int) : Int = match x { (\"s\") -> 0 | _ -> 1 }")),
    ?assertEqual(ok, ok("type S = S(seen : Int)\n"
                        "fn f(s : S) : Int = match s { S(seen = (seen)) -> seen }\n")),
    ?assertEqual("(Bytes) -> Int",
                 type_of("export fn byte(b) =\n"
                         "    match b { <<(x) : size(8), _ : bytes>> -> x | _ -> 0 }\n", byte)),
    ?assertEqual("() -> Int receiving List(Int)",
                 type_of("export fn f() : Int receiving List(Int) ="
                         " receive { (x :: _) -> x | [] -> 0 }\n", f)),
    ?assertEqual(ok, ok("fn f(p : #(Int, Int)) : Int = { let (#(a, (b))) = p; a + b }\n")).

%% report §3.9, §4.6, §4.8, §4.9, §11.5: a name in parentheses is a name: a
%% block's `let` of a lambda to one is generalized, and a parameter written
%% so is named by the help that annotates it, a `fn`'s and a lambda's
parenthesized_name_test() ->
    ?assertEqual(ok, ok("fn f() = { let (id) = fn(x) = x; #(id(1), id(\"a\")) }")),
    ?assertEqual({"the operand type of `+` is not determined",
                  "annotate the parameter, `n : ...`"},
                 refusal_and_help("fn twice((n)) = n + n")),
    ?assertEqual("(Int) -> Int", type_of("export fn twice((n) : Int) = n + n", twice)),
    ?assertEqual("annotate the parameter, `xs : List(...)`",
                 element(2, refusal_and_help("fn f(list : List(Int)) : Int = {\n"
                                             "    let build = fn((xs)) = OrderedSet.fromList(xs);\n"
                                             "    OrderedSet.size(build(list))\n}"))),
    ?assertEqual({"the operand type of `+` is not determined",
                  "annotate the parameter, `#(x, y) as p : ...`"},
                 refusal_and_help("fn f(((#((x), y)) as p)) = x + y")).

%% report §4.8, §4.9: a member whose declaration writes arguments of its
%% own is used at a type its own fits, an argument the use leaves open
%% being the member's; at any other type, a known one or a variable of the
%% signature, the operator is refused naming the type of the use and the
%% member's type, and a requirement supplied at it names both, whatever
%% the member answers. Written after the code, with the report's sentences
own_argument_member_test() ->
    Vec = "type Vec(a) = Vec(x : a, y : a)\n"
          "fn Vec.+(left : Vec(Int), right : Vec(Int)) : Vec(Int) =\n"
          "    Vec(x = left.x + right.x, y = left.y + right.y)\n",
    ?assertEqual(ok, ok(Vec ++ "fn f() : Vec(Int) = Vec(x = 1, y = 2) + Vec(x = 3, y = 4)\n")),
    ?assertEqual("Vec.+ does not fit two operands of Vec(Float): expected (Vec(Float),"
                 " Vec(Float)) -> a, found (Vec(Int), Vec(Int)) -> Vec(Int)",
                 refusal(Vec ++ "fn f() = Vec(x = 1.0, y = 2.0) + Vec(x = 3.0, y = 4.0)\n")),
    ?assertEqual("Vec.+ does not fit two operands of Vec(a): expected (Vec(a), Vec(a)) -> b,"
                 " found (Vec(Int), Vec(Int)) -> Vec(Int)",
                 refusal(Vec ++ "fn twice(v : Vec(a)) : Vec(a) = v + v\n")),
    ?assertEqual("Vec.negate does not fit an operand of Vec(Float): expected (Vec(Float)) -> a,"
                 " found (Vec(Int)) -> Vec(Int)",
                 refusal("type Vec(a) = Vec(x : a, y : a)\n"
                         "fn Vec.negate(v : Vec(Int)) : Vec(Int) = Vec(x = -v.x, y = -v.y)\n"
                         "fn f() = -Vec(x = 1.0, y = 2.0)\n")),
    ?assertEqual(ok, ok("type Box(a) = Box(List(a))\n"
                        "fn Box.<>(Box(left) : Box(Int), Box(right) : Box(Int)) : Box(Int) =\n"
                        "    Box(left <> right)\n"
                        "fn f() : Box(Int) = { let empty = Box([]); empty <> empty }\n")),
    Total = "fn total(items : List(a), zero : a) : a needs a.+ =\n"
            "    List.foldLeft(items, zero, fn(sum, item) = sum + item)\n"
            "fn f() = total([Vec(x = 1.0, y = 2.0)], Vec(x = 0.0, y = 0.0))\n",
    ?assertEqual("total needs Vec(Float).+ : (Vec(Float), Vec(Float)) -> Vec(Float), and the"
                 " member's type is (Vec(Int), Vec(Int)) -> Vec(Int)",
                 refusal(Vec ++ Total)),
    ?assertEqual("total needs Vec(Float).+ : (Vec(Float), Vec(Float)) -> Vec(Float), and the"
                 " member's type is (Vec(Int), Vec(Int)) -> Float",
                 refusal("type Vec(a) = Vec(x : a, y : a)\n"
                         "fn Vec.+(left : Vec(Int), right : Vec(Int)) : Float =\n"
                         "    Int.toFloat(left.x + right.x)\n" ++ Total)).

%% report §4.9, §3.5: a member whose declaration writes arguments of its
%% own, supplied at a type that holds a variable of the signature, does not
%% fit, and is refused where it is needed, naming the type of the use and
%% the member's type: at the call, a requirement's and `List.sort`'s alike,
%% and at the field of a `derives compare`. A regression test: each was
%% refused over the whole declaration as `type variable b in the annotation
%% is used as Int`, of an annotation nobody wrote
rigid_variable_at_own_argument_member_test() ->
    Vec = "type Vec(a) = Vec(List(a))\n",
    Plus = "fn Vec.+(left : Vec(Int), right : Vec(Int)) : Vec(Int) = left\n",
    Compare = "fn Vec.compare(left : Vec(Int), right : Vec(Int)) : Ordering = Equal\n",
    ?assertMatch(#diagnostic{message = "total needs Vec(b).+ : (Vec(b), Vec(b)) -> Vec(b), and"
                                       " the member's type is (Vec(Int), Vec(Int)) -> Vec(Int)",
                             span = {4, 29, {4, 34}}},
                 diagnostic(Vec ++ Plus ++ "fn total(x : c, y : c) : c needs c.+ = x + y\n"
                            "fn g(v : Vec(b)) : Vec(b) = total(v, v)\n")),
    ?assertMatch(#diagnostic{message = "List.sort needs Vec(b).compare : (Vec(b), Vec(b)) ->"
                                       " Ordering, and the member's type is (Vec(Int), Vec(Int))"
                                       " -> Ordering",
                             span = {3, 35, {3, 44}}},
                 diagnostic(Vec ++ Compare
                            ++ "fn g(v : Vec(b)) : List(Vec(b)) = List.sort([v])\n")),
    ?assertMatch(#diagnostic{message = "compare needs Vec(a).compare : (Vec(a), Vec(a)) ->"
                                       " Ordering, and the member's type is (Vec(Int), Vec(Int))"
                                       " -> Ordering",
                             span = {3, 29, {3, 35}}},
                 diagnostic(Vec ++ Compare
                            ++ "type Pair(a) = Pair(first : Vec(a)) derives compare\n")).

%% report §3.5: a field whose type has no compare is an error at the
%% declaration, the section's own example among them, and a type derives no
%% compare it declares; written after the code
derives_refused_test() ->
    ?assertEqual("Task.compare cannot be derived: Set(String) has no compare",
                 refusal("type Date = Date(year : Int, month : Int, day : Int) derives compare\n"
                         "type Task = Task(due : Date, tags : Set(String)) derives compare")),
    ?assertEqual("T.compare cannot be derived: Path has no compare",
                 refusal("type T = T(#(Int, Path)) derives compare")),
    ?assertEqual("T.compare cannot be derived: Map(Int, Int) has no compare",
                 refusal("type T = T(List(Map(Int, Int))) derives compare")),
    ?assertEqual("T derives compare and declares it too",
                 refusal("type T = T(Int) derives compare\n"
                         "fn T.compare(x : T, y : T) : Ordering = Equal")).

%% report §11.5, §3.5: an error in a field's type of a type that derives
%% compare is reported with the others, none lost, the derivation skipped
%% and the check going on, and a use of the member, or another type's field
%% of the type, is no error of its own. A regression test of the reader's
%% program (the log's *Leg 4's Answers*): `unknown type Nowhere` was
%% reported alone
derives_over_an_unknown_field_test() ->
    Date = "type Date = Date(year : Int, notes : Nowhere) derives compare\n",
    Result = "the body does not have the declared result type: expected Int, found String",
    ?assertEqual(["unknown type Nowhere", Result],
                 refusals(Date ++ "fn f() : Int = \"one\"\n")),
    ?assertEqual(["Set takes 1 type argument, not 2", Result],
                 refusals("type Date = Date(notes : Set(Int, Int)) derives compare\n"
                          "fn f() : Int = \"one\"\n")),
    ?assertEqual(["unknown type Nowhere", Result],
                 refusals(Date ++ "type Held = Held(Date) derives compare\n"
                          "fn f() : Int = \"one\"\n"
                          "fn g(a : Held, b : Date) : Bool = a < Held(b) && b < b\n")).

%% report §5.6: a record is filled from a namespace, each field not given
%% the declaration of its name there at the field's type, a requirement's
%% members supplied where the record's type fixes them; written after the
%% code
fill_test() ->
    Ops = "type Ops(s, a) = Ops(fromList : (List(a)) -> s, toList : (s) -> List(a))\n",
    ?assertEqual(ok, ok(Ops ++ "let hashed : Ops(Set(Int), Int) = Ops(..Set)\n"
                        "let ordered : Ops(OrderedSet.Set(Int), Int) = Ops(..OrderedSet)\n"
                        "let mine : Ops(Set(Int), Int) = Ops(..Set, toList = Set.toList)\n")),
    ?assertEqual(ok, ok(Ops ++ "fn f(list : List(a)) : List(a) needs a.compare = {\n"
                        "    let ops : Ops(OrderedSet.Set(a), a) = Ops(..OrderedSet);\n"
                        "    ops.toList(ops.fromList(list))\n}\n")),
    ?assertEqual("`Ops(..Set)` lacks min: Set has no min",
                 refusal("type Ops(s, a) = Ops(min : (s) -> Option(a))\n"
                         "let hashed : Ops(Set(Int), Int) = Ops(..Set)")),
    %% report §5.6: the error names the declaration the fill names, whole,
    %% and its help asks for the binding the record initializes to be
    %% annotated, at top level as in a block, or for the value to be bound
    %% with an annotation where no binding holds it
    Undetermined = "OrderedSet.fromList needs a.compare, and the record's type leaves the"
                   " variable a undetermined",
    ?assertEqual({Undetermined, "annotate the binding, `let ops : ... = ...`"},
                 refusal_and_help(Ops ++ "fn f() : Int = { let ops = Ops(..OrderedSet); 1 }")),
    ?assertEqual({Undetermined, "annotate the binding, `let ordered : ... = ...`"},
                 refusal_and_help(Ops ++ "let ordered = Ops(..OrderedSet)")),
    ?assertEqual({Undetermined, "bind the value with an annotation, `let value : ... = ...`"},
                 refusal_and_help(Ops ++ "fn size(ops : Ops(s, a)) : Int = 1\n"
                                         "fn f() : Int = size(Ops(..OrderedSet))")),
    %% the help names the part that differs, past a variable on either
    %% side; a regression: it said "the types differ at a=! and a=!". The
    %% two types are named as one, so two variables are `a` and `b`; a
    %% regression test too, both printed as `a`
    ?assertEqual({"`Ops(..Set)` fills size with Set.size: expected (a) -> Bool, found"
                  " (Set(b=)) -> Int", "the types differ at Bool and Int"},
                 refusal_and_help("type Ops(s) = Ops(size : (s) -> Bool)\n"
                                  "fn f() : Int = { let o = Ops(..Set); 1 }")),
    %% a type expected of the record fixes its fields before they are
    %% filled, so the field's type is told as the record has it, and the help
    %% passes parts that unify; a regression test, written after the code,
    %% where the field's type was told over a variable the program never
    %% writes, and then the help named `Set(Int)` against `Set(a=)`
    ?assertEqual({"`Ops(..Set)` fills size with Set.size: expected (Set(Int)) -> Bool, found"
                  " (Set(a=)) -> Int", "the types differ at Bool and Int"},
                 refusal_and_help("type Ops(s) = Ops(size : (s) -> Bool)\n"
                                  "fn f() : Ops(Set(Int)) = Ops(..Set)")),
    %% an expression after `..` keeps the record update's rule
    ?assertEqual("a record update gives at least one field after its `..`",
                 refusal(Ops ++ "fn f(o : Ops(Set(Int), Int)) : Ops(Set(Int), Int) = Ops(..o)")).

%% report §5.6, §4.2: after `..`, a name of type names alone is a namespace,
%% a constructor of the same name notwithstanding, and `..Prelude.N` is
%% refused, naming the namespace to write. A regression test: a constructor
%% `Set` took the fill from `Set` away, and `..Prelude.Set` read as a
%% namespace that holds nothing. A constructor `Set` is refused (§3.1), so
%% the constructor beside the fill is `OrderedSet`, a namespace and no type
fill_beside_a_constructor_test() ->
    Ops = "type Mode = OrderedSet | Plain\n"
          "type Ops(s, a) = Ops(fromList : (List(a)) -> s, toList : (s) -> List(a))\n",
    ?assertEqual(ok, ok(Ops ++ "let ordered : Ops(OrderedSet.Set(Int), Int) = Ops(..OrderedSet)\n"
                        "let mode : Mode = OrderedSet\n")),
    ?assertEqual({"`Prelude.Set` names no namespace: `Prelude.` reaches one of the prelude's"
                  " names", "write the namespace after `..` as it is, `..Set`"},
                 refusal_and_help(Ops ++ "let hashed : Ops(Set(Int), Int) = Ops(..Prelude.Set)\n")).

%% report §5.6, §4.2, §11.5: a fill's namespace is resolved as a qualified
%% name's is, every field given beside it too: the module's own type
%% written qualified is refused as the type so written is, and a namespace
%% that names no module and no type as the type of its name, its whole
%% namespace the one a build names by its first segment found nowhere and
%% the shell offers to load; the module's own type and namespace, the
%% standard library's modules, a prelude type, and a module given and its
%% type build, a module that exports nothing among them. A regression test:
%% each refused one built, nothing of its namespace read
fill_namespace_resolved_test() ->
    Ops = "type Rank = Rank(Int) derives compare\n"
          "type Ops = Ops(compare : (Int, Int) -> Ordering, toString : (Int) -> String)\n"
          "type RankOps = RankOps(compare : (Rank, Rank) -> Ordering)\n",
    Given = fun(Namespace) ->
                "fn f() : Ops = Ops(.." ++ Namespace ++ ", =compare, toString = Int.toString)\n"
            end,
    Refused = fun(Text) ->
                  {error, [#diagnostic{message = Message, help = Help,
                                       unknown_namespace = Unknown} | _]} = check(Ops ++ Text),
                  {Message, Help, Unknown}
              end,
    ?assertEqual({"M.Rank is the module's own Rank, which no binding hides", "write `Rank`",
                  undefined},
                 Refused("fn f() : RankOps = RankOps(..M.Rank, =compare)\n")),
    ?assertEqual({"unknown type Nope", undefined, ['Nope']}, Refused(Given("Nope"))),
    ?assertEqual({"unknown type M.Nope", undefined, ['M', 'Nope']}, Refused(Given("M.Nope"))),
    ?assertEqual({"unknown type Nope.Deeper", undefined, ['Nope', 'Deeper']},
                 Refused(Given("Nope.Deeper"))),
    ?assertEqual(ok, ok(Ops ++ "fn f() : RankOps = RankOps(..Rank, =compare)\n")),
    [?assertEqual({Namespace, ok}, {Namespace, ok(Ops ++ Given(Namespace))})
     || Namespace <- ["M", "Int", "List", "OrderedSet"]],
    Exporter = "export type Point = Point(x : Int)\n",
    ?assertEqual(ok, imported(Exporter, Ops ++ Given("A"))),
    ?assertEqual(ok, imported(Exporter, Ops ++ Given("A.Point"))),
    ?assertEqual(ok, imported("fn quiet() : Int = quiet()\n", Ops ++ Given("A"))),
    ?assertEqual("unknown type A.Nope", imported(Exporter, Ops ++ Given("A.Nope"))).

%% report §11.5, §5.6: a fill's namespace that names nothing is refused at
%% each use as the type of its name is, whether a field is filled from it
%% or every field is given beside it, the namespace kept for the build and
%% the prompt, which name a first segment found nowhere as a module, with
%% its near name or once in a module, as they name a qualified name's
%% (ern_build:found_nowhere/4); under a first segment found it is unknown
%% as such a type is. A namespace that is there, a type, a module of the
%% library's or a module given, and lacks the field keeps §5.6's refusal.
%% A regression test: a field filled from a namespace that names nothing
%% was refused as lacking it, `Lst has no reverse`, with no namespace kept
fill_namespace_found_nowhere_test() ->
    Record = "type R = R(reverse : (List(Int)) -> List(Int))\n",
    Refused = fun(Text) ->
                  {error, Diagnostics} = check(Record ++ Text),
                  [{Message, Help, Unknown}
                   || #diagnostic{message = Message, help = Help,
                                  unknown_namespace = Unknown} <- Diagnostics]
              end,
    Nowhere = fun(Segment) -> {"unknown type " ++ Segment, undefined, [list_to_atom(Segment)]}
              end,
    ?assertEqual([Nowhere("Lst")], Refused("fn f() : R = R(..Lst)\n")),
    ?assertEqual([Nowhere("Lst")], Refused("fn f() : R = R(..Lst, reverse = List.reverse)\n")),
    ?assertMatch({error, [#diagnostic{span = {2, 18, {2, 21}}}]},
                 check(Record ++ "fn f() : R = R(..Lst)\n")),
    ?assertEqual([Nowhere("Zzqx"), {"unknown name Zzqx.reverse", undefined, ['Zzqx']},
                  Nowhere("Zzqx")],
                 Refused("fn f() : R = R(..Zzqx)\n"
                         "fn g() : List(Int) = Zzqx.reverse([1])\n"
                         "fn h() : R = R(..Zzqx)\n")),
    ?assertMatch([{"unknown type List.Foo", _, ['List', 'Foo']}],
                 Refused("fn f() : R = R(..List.Foo)\n")),
    ?assertMatch([{"unknown type List.Foo", _, ['List', 'Foo']}],
                 Refused("fn f() : R = R(..List.Foo, reverse = List.reverse)\n")),
    ?assertEqual([{"`R(..Option)` lacks reverse: Option has no reverse", undefined, undefined}],
                 Refused("fn f() : R = R(..Option)\n")),
    ?assertEqual([{"`R(..Set)` lacks reverse: Set has no reverse", undefined, undefined}],
                 Refused("fn f() : R = R(..Set)\n")),
    ?assertEqual("`R(..A)` lacks reverse: A has no reverse",
                 imported("export fn other() : Int = 1\n", Record ++ "fn f() : R = R(..A)\n")).

%% report §3.12, §5.6, §11.5: an alias is no namespace, so a fill's
%% namespace that names one, the module's or another module's, is refused
%% at the namespace, whether every field is given beside it or one is
%% filled from it, the module's own alias named plain and another's whole,
%% with the help that writes the expansion in its place where the expansion
%% is a type's name alone, and none otherwise. A regression test: the first
%% built, filling nothing, and the second was refused as a namespace that
%% lacks the field
alias_is_no_namespace_test() ->
    Ops = "type Ops = Ops(compare : (Int, Int) -> Ordering, toString : (Int) -> String)\n",
    Given = fun(Namespace) ->
                "fn f() : Ops = Ops(.." ++ Namespace ++ ", =compare, toString = Int.toString)\n"
            end,
    Ints = "type alias Ints = Int\n",
    ?assertMatch({error, [#diagnostic{span = {3, 22, _}, help = "write `..Int`",
                                      message = "Ints is an alias, which is no namespace"}]},
                 check(Ints ++ Ops ++ Given("Ints"))),
    ?assertEqual({"Ints is an alias, which is no namespace", "write `..Int`"},
                 refusal_and_help(Ints ++ Ops ++ "fn f() : Ops = Ops(..Ints)\n")),
    ?assertEqual({"A.Ints is an alias, which is no namespace", "write `..Int`"},
                 refusal_and_help_against([checked_interface(['A'], "export type alias Ints ="
                                                                    " Int\n")],
                                          Ops ++ Given("A.Ints"))),
    ?assertEqual({"Many is an alias, which is no namespace", undefined},
                 refusal_and_help("type alias Many = List(Int)\n" ++ Ops ++ Given("Many"))).

%% report §3.12, §4.2, §11.5: an alias as the first segment of a qualified
%% name is no namespace, and is refused at the name, a value's, a type's or
%% a constructor's, with the help that writes the expansion in its place
%% where the expansion is a type's name alone, an alias's expansion through
%% another among them, and none otherwise; the module's own namespace and a
%% module whose interface was given are namespaces, whatever alias the
%% module declares. A regression test: the build refused it as a module
%% found nowhere
alias_is_no_qualifier_test() ->
    Money = "type alias Money = Int\n",
    ?assertMatch({error, [#diagnostic{span = {2, 28, {2, 42}}, help = "write `Int.toString`",
                                      message = "Money is an alias, which is no namespace"}]},
                 check(Money ++ "fn f(m : Money) : String = Money.toString(m)\n")),
    ?assertEqual({"Money is an alias, which is no namespace", "write `Int.Nope`"},
                 refusal_and_help(Money ++ "fn f(m : Money.Nope) : Int = 1\n")),
    ?assertEqual({"Deep is an alias, which is no namespace", "write `Float.toString`"},
                 refusal_and_help("type alias Deep = Cents\ntype alias Cents = Float\n"
                                  "fn f() : String = Deep.toString(1.0)\n")),
    ?assertEqual({"Pair is an alias, which is no namespace", undefined},
                 refusal_and_help("type alias Pair = #(Int, Int)\n"
                                  "fn f() : String = Pair.toString(1)\n")),
    ?assertEqual({"unknown name A.nope", undefined},
                 refusal_and_help_against([checked_interface(['A'], "export fn size(n : Int) :"
                                                                    " Int = n\n")],
                                          "type alias A = Int\nfn f() : Int = A.nope(1)\n")),
    ?assertMatch({error, [#diagnostic{message = "unknown name M.nope"}]},
                 check("type alias M = Int\nfn f() : Int = M.nope(1)\n")).

%% report §3.12, §4.5, §11.5: an alias as the first segment of a name that
%% with the expansion in its place names a member is refused at the name as
%% no namespace, with the help the name with the expansion draws: called,
%% `compare(m, m)` and `-m`, and as a value `compare`, of a prelude type's
%% member and of the module's own type's. A name that names no member so
%% keeps the help that writes it. A regression test: the help wrote
%% `Int.compare`, which is refused in turn
alias_before_member_test() ->
    Money = "type alias Money = Int\n",
    ?assertMatch({error, [#diagnostic{span = {2, 28, {2, 41}}, help = "write `compare(m, m)`",
                                      message = "Money is an alias, which is no namespace"}]},
                 check(Money ++ "fn f(m : Int) : Ordering = Money.compare(m, m)\n")),
    ?assertEqual({"Money is an alias, which is no namespace", "write `-m`"},
                 refusal_and_help(Money ++ "fn f(m : Int) : Int = Money.negate(m)\n")),
    ?assertEqual({"Money is an alias, which is no namespace", "write `compare`"},
                 refusal_and_help(Money ++ "fn f() : (Int, Int) -> Ordering = Money.compare\n")),
    ?assertEqual({"Money is an alias, which is no namespace", "write `Int.toString`"},
                 refusal_and_help(Money ++ "fn f() : String = Money.toString(3)\n")),
    ?assertEqual({"Cash is an alias, which is no namespace", "write `compare(c, c)`"},
                 refusal_and_help("type Coin = Coin(Int)\n"
                                  "fn Coin.compare(left : Coin, right : Coin) : Ordering = Equal\n"
                                  "type alias Cash = Coin\n"
                                  "fn f(c : Coin) : Ordering = Cash.compare(c, c)\n")).

%% report §5.6, §4.5: a fill takes no member, so a field whose name in the
%% namespace names one, as `Int.compare` and `Coin.compare` written in an
%% expression do, is refused at the namespace, which the message and the
%% help write as the source does, the help giving the field beside it: the
%% pun for `compare`, and a lambda over prefix `-` for `negate`. Given
%% beside the namespace, the field builds; a field of no declaration in the
%% namespace keeps its text. Report §4.2: where the module of the type's
%% name exports a value of the field's name, the fill takes the value
fill_takes_no_member_test() ->
    Ops = "type Ops(a) = Ops(compare : (a, a) -> Ordering, toString : (a) -> String)\n",
    Coin = "type Coin = Coin(Int)\n"
           "fn Coin.compare(left : Coin, right : Coin) : Ordering = Equal\n"
           "fn coinText(coin : Coin) : String = \"coin\"\n",
    Taken = fun(Fill, Member) ->
                "`" ++ Fill ++ "` lacks " ++ lists:last(string:split(Member, ".", trailing))
                    ++ ": " ++ Member ++ " is a member, which a fill does not take"
            end,
    ?assertEqual({Taken("Ops(..Int)", "Int.compare"), "add `=compare` beside `..Int`"},
                 refusal_and_help(Ops ++ "let ops : Ops(Int) = Ops(..Int)\n")),
    ?assertMatch({error, [#diagnostic{span = {2, 28, {2, 31}}}]},
                 check(Ops ++ "let ops : Ops(Int) = Ops(..Int)\n")),
    ?assertEqual({Taken("Ops(..Coin)", "Coin.compare"), "add `=compare` beside `..Coin`"},
                 refusal_and_help(Ops ++ Coin ++ "let ops : Ops(Coin) = Ops(..Coin)\n")),
    ?assertEqual({Taken("Neg(..Int)", "Int.negate"), "add `negate = fn(x) = -x` beside `..Int`"},
                 refusal_and_help("type Neg(a) = Neg(negate : (a) -> a)\n"
                                  "let neg : Neg(Int) = Neg(..Int)\n")),
    ?assertEqual(ok, ok(Ops ++ Coin ++ "let ops : Ops(Int) = Ops(..Int, =compare)\n"
                        "let all : Ops(Int) = Ops(..Int, =compare, toString = Int.toString)\n"
                        "let coins : Ops(Coin) = Ops(..Coin, =compare, toString = coinText)\n")),
    ?assertEqual({"`Ops(..Set)` lacks compare: Set has no compare", undefined},
                 refusal_and_help(Ops ++ "let ops : Ops(Set(Int)) = Ops(..Set)\n")),
    %% another module's type, its namespace qualified
    {ok, _, Shapes, _} =
        ern_typecheck:check_string(['Shapes'],
                                   "export type Stack = Stack(List(Int))\n"
                                   "export fn Stack.compare(left : Stack, right : Stack) :"
                                   " Ordering = Equal\n"),
    {ok, Main} = ern_parser:parse_string(Ops ++ "let ops : Ops(Shapes.Stack) ="
                                                " Ops(..Shapes.Stack)\n"),
    ?assertMatch({error, [#diagnostic{help = "add `=compare` beside `..Shapes.Stack`"}]},
                 ern_typecheck:check(['Main'], Main, [Shapes])),
    {error, [#diagnostic{message = Message}]} = ern_typecheck:check(['Main'], Main, [Shapes]),
    ?assertEqual(Taken("Ops(..Shapes.Stack)", "Shapes.Stack.compare"), Message),
    %% report §4.2: where the module of the type's name exports a compare,
    %% the fill takes that module's, the member staying the type's
    {ok, StackModule} = ern_parser:parse_string("export fn compare(left : Shapes.Stack,"
                                                " right : Shapes.Stack) : Ordering = Less\n"
                                                "export fn toString(stack : Shapes.Stack) :"
                                                " String = \"stack\"\n"),
    {ok, _, ShapesStack, _} = ern_typecheck:check(['Shapes', 'Stack'], StackModule, [Shapes]),
    ?assertMatch({ok, _, _, _}, ern_typecheck:check(['Main'], Main, [Shapes, ShapesStack])),
    %% a namespace written relative, `Util.Vec` in App.Main for App.Util's
    %% Vec: the quote and the help as written, the member as §11.5 names
    %% another module's, from the root
    ?assertEqual({Taken("Ops(..Util.Vec)", "App.Util.Vec.compare"),
                  "add `=compare` beside `..Util.Vec`"},
                 nested_refusal("export type Vec = Vec(Int)\n"
                                "export fn Vec.compare(left : Vec, right : Vec) : Ordering ="
                                " Equal\n",
                                Ops ++ "let ops : Ops(Util.Vec) = Ops(..Util.Vec)\n")).

%% report §11.5: a selected field called is named as written where its
%% argument does not fit; written after the code
selected_callee_named_test() ->
    ?assertEqual("the argument does not fit ops.toList: expected Set(Int), found Int",
                 refusal("type Ops = Ops(toList : (Set(Int)) -> List(Int))\n"
                         "fn f(ops : Ops) : List(Int) = ops.toList(1)")).

%% report §5.6, §5.1: a path in a record update is the nested update, each
%% type along it one constructor with the named field, two paths sharing
%% a prefix and none covering another; written after the code
update_path_test() ->
    Types = "export type Stats = Stats(indexed : Int, hits : Int)\n"
            "export type Pool = Pool(name : String, stats : Stats)\n"
            "export type Site = Site(pool : Pool, visits : Int)\n",
    ?assertEqual("(M.Pool) -> M.Pool",
                 type_of(Types ++ "export fn f(p : Pool) : Pool =\n"
                         "    Pool(..p, stats.indexed = 1, name = \"q\", stats.hits = 2)\n", f)),
    ?assertEqual("(M.Site) -> M.Site",
                 type_of(Types ++ "export fn f(s : Site) : Site =\n"
                         "    Site(..s, pool.stats.hits = 5, visits = 1, pool.name = \"q\")\n", f)),
    ?assertEqual(ok, ok("type Box(a) = Box(inner : a)\n"
                        "type Point = Point(x : Int)\n"
                        "fn f(b : Box(Point)) : Box(Point) = Box(..b, inner.x = 1)")),
    %% a value of another type is the inner field's error
    ?assertEqual("the field indexed: expected Int, found String",
                 refusal(Types ++ "fn f(p : Pool) : Pool = Pool(..p, stats.indexed = \"x\")")),
    ?assertEqual("`shape.at` reaches Shape, which has 2 constructors, and a path goes through a"
                 " type with one",
                 refusal("type Shape = Dot | Circle(at : Int)\n"
                         "type Holder = Holder(shape : Shape)\n"
                         "fn f(h : Holder) : Holder = Holder(..h, shape.at = 1)")),
    ?assertEqual("`size.x` reaches Int, which has no fields",
                 refusal("type Holder = Holder(size : Int)\n"
                         "fn f(h : Holder) : Holder = Holder(..h, size.x = 1)")),
    ?assertEqual("Stats has no field misses",
                 refusal(Types ++ "fn f(p : Pool) : Pool = Pool(..p, stats.misses = 1)")),
    ?assertEqual("Pool has no field stat",
                 refusal(Types ++ "fn f(p : Pool) : Pool = Pool(..p, stat.hits = 1)")),
    ?assertEqual({"`stats.hits` and `stats` update one field",
                  "give the field once, or paths into it that do not overlap"},
                 refusal_and_help(Types ++ "fn f(p : Pool) : Pool =\n"
                                  "    Pool(..p, stats = Stats(indexed = 0, hits = 0),"
                                  " stats.hits = 2)")),
    ?assertEqual("field stats.hits is given twice",
                 refusal(Types ++ "fn f(p : Pool) : Pool =\n"
                         "    Pool(..p, stats.hits = 2, stats.hits = 3)")),
    ?assertEqual({"the type of inner under `inner.x` is not determined",
                  "annotate the parameter, `b : ...`"},
                 refusal_and_help("type Box(a) = Box(inner : a)\n"
                                  "fn f(b) = Box(..b, inner.x = 1)")),
    ?assertEqual("`size.x` is a path, which updates a value, and `..Set` names a namespace",
                 refusal("type Ops(s) = Ops(size : (s) -> Int)\n"
                         "let hashed : Ops(Set(Int)) = Ops(..Set, size.x = 1)")).

%% report §3.9, §11.5: within a recursive group a type of the group is
%% named in the group's fields at the declaring type's parameters alone,
%% refused at the declaration, self-recursive and mutually recursive alike;
%% a reference outside the group, and the group's types under another,
%% stand; written after the code
recursive_group_at_parameters_test() ->
    %% the help names the fix
    ?assertEqual({"Nest is named at List(a) in its own fields, and a type of a recursive group"
                  " is named in its fields at the declaring type's parameters alone",
                  "write `Nest(a)`, or `List(Nest(a))` to hold it in a List"},
                 refusal_and_help("type Nest(a) = Flat(a) | Deeper(Nest(List(a)))")),
    ?assertEqual("Nest is named at Int in its own fields, and a type of a recursive group is"
                 " named in its fields at the declaring type's parameters alone",
                 refusal("type Nest(a) = Flat(a) | Deeper(Nest(Int))")),
    ?assertEqual("Forest is named at List(a) in the fields of Tree, and a type of a recursive"
                 " group is named in its fields at the declaring type's parameters alone",
                 refusal("type Tree(a) = Node(value : a, children : Forest(List(a)))\n"
                         "type Forest(a) = Forest(List(Tree(a)))")),
    %% each parameter in its place: named in another order, or one twice, a
    %% walk would call itself at another type; found when a derived compare
    %% of such a type failed with a message about an annotation; the
    %% arguments named alone, as Nest's are, a regression test, where the
    %% message wrote the type whole
    ?assertEqual({"Flip is named at (b, a) in its own fields, and a type of a recursive group"
                  " is named in its fields at the declaring type's parameters, each in its"
                  " place, (a, b)", "write `Flip(a, b)`"},
                 refusal_and_help("type Flip(a, b) = End(a) | Turn(Flip(b, a))")),
    ?assertEqual("Twin is named at (a, a) in its own fields, and a type of a recursive group"
                 " is named in its fields at the declaring type's parameters, each in its place,"
                 " (a, b)",
                 refusal("type Twin(a, b) = One(first : a, second : b) | Both(Twin(a, a))")),
    ?assertEqual("B is named at b in the fields of A, and a type of a recursive group is"
                 " named in its fields at the declaring type's parameters, each in its place,"
                 " (a, b)",
                 refusal("type A(a, b) = A(first : a, rest : B(b))\n"
                         "type B(b) = Nil | B(A(b, b))")),
    ?assertEqual(ok, ok("type Tree(a) = Node(value : a, children : Forest(a))\n"
                        "type Forest(a) = Forest(List(Tree(a)))\n"
                        "type Rose(a) = Rose(value : a, children : List(Rose(a)))\n"
                        "type Chain(a) = End | Link(head : a, tail : Option(Chain(a)))\n"
                        "type Pair(a, b) = Pair(first : a, second : b)\n"
                        "type Deep(a) = Deep(Pair(List(a), Deep(a)))\n"
                        "type Boxed = Boxed(List(Boxed))")).

%% report §6.9, §9.5: monitor takes a Process, the identity of a process,
%% which Process.fromAddress gives for an address; an address is refused,
%% since watching needs no permission to send. Written after the code
monitor_takes_a_process_test() ->
    Source = "type M = Died(Down)\n",
    ?assertEqual(ok, ok(Source ++ "fn f(a : Address(Int)) : Unit receiving M ="
                        " monitor(Process.fromAddress(a), Died)")),
    ?assertEqual(ok, ok(Source ++ "fn f(p : Process) : Unit receiving M = monitor(p, Died)")),
    ?assertEqual("the argument does not fit monitor: expected Process, found Address(Int)",
                 refusal(Source ++ "fn f(a : Address(Int)) : Unit receiving M = monitor(a, Died)")).

%% report §6.9, §9.5: monitorRestarts has monitor's type, a Process and a
%% wrap whose result is the caller's message, so an address is refused and
%% a caller that receives nothing is too; and §9.3: Reason has the
%% constructor Restarted, which a `match` on a Reason covers as any other
monitor_restarts_types_test() ->
    Source = "type M = Told(Down)\n",
    ?assertEqual(ok, ok(Source ++ "fn f(a : Address(Int)) : Unit receiving M ="
                        " monitorRestarts(Process.fromAddress(a), Told)")),
    ?assertEqual("(Process) -> Unit",
                 type_of("export fn watch(p) = monitorRestarts(p, fn(d) = fault(\"down\"))",
                         watch)),
    ?assertEqual("the argument does not fit monitorRestarts: expected Process, found Address(Int)",
                 refusal(Source ++ "fn f(a : Address(Int)) : Unit receiving M ="
                         " monitorRestarts(a, Told)")),
    ?assertEqual("monitorRestarts needs a mailbox, and f receives nothing",
                 refusal("fn f(p : Process) : Unit = monitorRestarts(p, fn(d) = 5)")),
    Reasons = "fn f(r : Reason) : Int = match r {\n"
              "    Returned -> 1 | Killed -> 2 | ProgramEnd -> 3 | Fault(_) -> 4\n"
              "  | Unknown -> 5 | Unreachable -> 6",
    ?assertEqual(ok, ok(Reasons ++ " | Restarted -> 7 }")),
    ?assertEqual("match on Reason is not exhaustive; missing Restarted", refusal(Reasons ++ " }")).

%% report Appendix E.24, §11.2: a test's run has the mailbox type of the
%% test's process, so one that receives infers Test.Case of its message
%% type, one that does not leaves it open, and the type takes an
%% argument. Written after the code
test_case_mailbox_test() ->
    ?assertEqual(ok, ok("type Go = Go\n"
                        "let waits = Test.Case(name = \"waits\", run = fn() = {\n"
                        "    let me = self();\n"
                        "    let _ = spawn(fn() : Unit receiving Never = send(me, Go));\n"
                        "    receive { Go -> Test.Passed }\n"
                        "})\n"
                        "fn f(t : Test.Case(Go)) : String = t.name\n"
                        "let name = f(waits)\n")),
    ?assertEqual(ok, ok("let quiet = Test.Case(name = \"quiet\", run = fn() = Test.Passed)\n"
                        "fn f(t : Test.Case(Int)) : String = t.name\n"
                        "fn g(t : Test.Case(Never)) : String = t.name\n"
                        "let both = f(quiet) <> g(quiet)\n")),
    ?assertMatch("Test.Case" ++ _,
                 refusal("let t : Test.Case = Test.Case(name = \"t\", run = fn() = Test.Passed)")).

%% report §11.5, Appendix E.21: where the call of a function that receives
%% stands in a top-level `let`'s initializer, the help is the one that names
%% `Process.run`, and no other effect error names it: in a function's body
%% the caller's mailbox type alone, and a call that takes a wrap at a
%% top-level `let`, a `receive`, a `self`, a callee whose mailbox type is
%% left open, the refusal of two mailbox types in a body, a guard and a size
%% expression keep their help. A regression test: a body's help named
%% `Process.run`, which deadlocks for a callee that takes what others send
process_run_named_test() ->
    Inbox = "type Inbox = Item(Int) | Done\n"
            "fn gatherHere(total : Int) : Int receiving Inbox = receive {\n"
            "    Item(n) -> gatherHere(total + n)\n  | Done -> total\n}\n",
    ?assertEqual({"gatherHere needs a mailbox, and main receives nothing",
                  "give main its mailbox type, `receiving Inbox`"},
                 refusal_and_help(Inbox ++ "export fn main() : Unit = {\n"
                                  "    let n = gatherHere(0);\n"
                                  "    Io.println(Int.toString(n))\n}\n")),
    Taken = "fn taken() : Int receiving Int = receive { n -> n }\n",
    ?assertEqual({"taken needs a mailbox, and main receives nothing",
                  "give main its mailbox type, `receiving Int`"},
                 refusal_and_help(Taken ++ "export fn main() : Unit = {\n"
                                  "    let n = taken();\n"
                                  "    Io.println(Int.toString(n))\n}\n")),
    ?assertEqual({"taken needs mailbox Int, and the mailbox here is Never",
                  "run taken in a process of its own with `Process.run`"},
                 refusal_and_help(Taken ++ "let first : Int = taken()\n")),
    Gather = "type Part = Part(Int)\n"
             "fn gather() : Int receiving Part = {\n"
             "    let me = self();\n"
             "    let _ = spawn(fn() = send(me, Part(20)));\n"
             "    let _ = spawn(fn() = send(me, Part(22)));\n"
             "    let Part(a) = receive { part -> part };\n"
             "    let Part(b) = receive { part -> part };\n"
             "    a + b\n}\n",
    ?assertEqual({"gather needs mailbox Part, and the mailbox here is Never",
                  "run gather in a process of its own with `Process.run`"},
                 refusal_and_help(Gather ++ "let total : Int = gather()\n")),
    %% the help followed builds
    ?assertEqual(ok, ok(Gather ++ "let total : Either(Reason, Int) ="
                        " Process.run(fn() = gather())\n")),
    ?assertEqual({"monitor needs mailbox Msg, and the mailbox here is Never", undefined},
                 refusal_and_help("type Msg = Died(Down)\n"
                                  "let watched : Unit = monitor(Process.current(), Died)\n")),
    ?assertEqual({"`receive` needs a mailbox, and main receives nothing",
                  "give main its mailbox type with `receiving`, the type of the messages it takes"},
                 refusal_and_help("export fn main() : Unit ="
                                  " { let x = receive { y -> y }; Unit }\n")),
    ?assertEqual({"self needs a mailbox, and tell receives nothing",
                  "give tell its mailbox type, `receiving e`"},
                 refusal_and_help("fn tell() : Address(a) = self()\n")),
    ?assertEqual({"skip needs a mailbox, and f receives nothing",
                  "give f its mailbox type, `receiving e`"},
                 refusal_and_help("fn skip() = receive { _ -> Unit }\nfn f() : Unit = skip()\n")),
    ?assertEqual({"monitor needs a mailbox, and watch receives nothing",
                  "give watch its mailbox type, `receiving Msg`"},
                 refusal_and_help("type Msg = Died(Down)\n"
                                  "fn watch(p : Process) : Unit = monitor(p, Died)\n")),
    ?assertEqual({"watchAll needs a mailbox, and watch receives nothing",
                  "give watch its mailbox type, `receiving Msg`"},
                 refusal_and_help("type Msg = Died(Down)\n"
                                  "fn watchAll(p : Process, wrap : (Down) -> m) : Unit receiving m"
                                  " = monitor(p, wrap)\n"
                                  "fn watch(p : Process) : Unit = watchAll(p, Died)\n")),
    ?assertEqual({"gatherHere needs mailbox Inbox, and the mailbox here is Other", undefined},
                 refusal_and_help(Inbox ++ "type Other = Other\n"
                                  "fn f() : Unit receiving Other ="
                                  " { let n = gatherHere(0); Unit }\n")),
    ?assertEqual({"gatherHere needs a mailbox, and a guard receives nothing",
                  "compute the value before the match"},
                 refusal_and_help(Inbox ++ "fn f(n : Int) : Int receiving Inbox =\n"
                                  "    match n { k when gatherHere(k) > 0 -> k | _ -> 0 }\n")),
    ?assertEqual({"gatherHere needs a mailbox, and a size expression receives nothing",
                  "compute the size before the match"},
                 refusal_and_help(Inbox ++ "fn f(b : Bytes) : Int receiving Inbox =\n"
                                  "    match b { <<x:size(gatherHere(0))>> -> x | _ -> 0 }\n")).

%% report §11.5: an unknown qualified name keeps the help that names the
%% nearest name of its kind that its namespace exports, by
%% `string:jaro_similarity/2` of the two in lower case with each `_` left
%% out, at 0.85 or above, and of two as similar the later by code point,
%% written as it is declared, in its shortest form where the error stands, a
%% name, a type and a constructor alike, the module's own exported names
%% declared after the use among them; a private name, an abstract type's
%% constructor and a member are none, in the module's own namespace too, a
%% namespace no source writes has none, and a name none is near to has
%% none. The help is the build's (ern_build:nearest_hinted/1). A regression
%% test: the measure took the names as written, above 0.85, and the module's
%% own names were those checked before the use, of a lower-case letter first
nearest_name_test() ->
    Util = "export type Shape = Circle(Float) | Square(Float)\n"
           "export abstract type Handle = Handle(Int) | Handles(Int)\n"
           "type Secret = Secret(Int)\n"
           "export fn area(s : Shape) : Float = 1.0\n"
           "fn areas(s : Shape) : Float = 2.0\n"
           "export fn handle() : Handle = Handle(1)\n"
           "export fn _scale() : Int = 1\n"
           "export fn Shape.compare(a : Shape, b : Shape) : Ordering = Equal\n",
    Main = "fn a() : Util.Shape = Util.Circel(1.0)\n"
           "fn b() : Float = Util.areaa(Util.Circle(1.0))\n"
           "fn c(x : Util.Shap) : Unit = Unit\n"
           "fn d() : Util.Handle = Util.Handlex(1)\n"
           "fn e() : Float = Util.aresa(Util.Circle(1.0))\n"
           "fn f(x : Util.Secrte) : Unit = Unit\n"
           "fn g() : Float = Util.zzz(Util.Circle(1.0))\n"
           "export fn local() : Int = 1\n"
           "fn h() : Int = App.Main.locla()\n"
           "fn helper() : Int = 1\n"
           "fn k() : Int = App.Main.helpr()\n"
           "fn m() : Int = Util._scael()\n"
           "fn n() : Ordering = Util.Shape.compre(Util.Circle(1.0), Util.Circle(2.0))\n"
           "fn p(local : Int) : Int = App.Main.locla()\n"
           "fn q() : Int = App.Main.latre()\n"
           "export type Pair = Pair(left : Util.Shap)\n"
           "export fn later() : Int = 1\n",
    Near = fun(Name) -> "the nearest name App.Util exports is `Util." ++ Name ++ "`" end,
    OwnNear = fun(Name) -> "the nearest name App.Main exports is `" ++ Name ++ "`" end,
    ?assertEqual([{"unknown constructor App.Util.Circel", Near("Circle")},
                  {"unknown name App.Util.areaa", Near("area")},
                  {"unknown type App.Util.Shap", Near("Shape")},
                  {"unknown constructor App.Util.Handlex", undefined},
                  {"unknown name App.Util.aresa", Near("area")},
                  {"unknown type App.Util.Secrte", undefined},
                  {"unknown name App.Util.zzz", undefined},
                  {"unknown name App.Main.locla", OwnNear("local")},
                  {"unknown name App.Main.helpr", undefined},
                  {"unknown name App.Util._scael", Near("_scale")},
                  {"unknown name App.Util.Shape.compre", undefined},
                  {"unknown name App.Main.locla", OwnNear("Main.local")},
                  {"unknown name App.Main.latre", OwnNear("later")},
                  {"unknown type App.Util.Shap", Near("Shape")}],
                 [{Message, NearestHelp}
                  || #diagnostic{message = Message, nearest_help = NearestHelp, help = undefined}
                         <- nested_diagnostics(Util, Main), lists:prefix("unknown", Message)]),
    NearestHelp = fun(Text) ->
                      {error, [#diagnostic{nearest_help = Found} | _]} = check(Text),
                      Found
                  end,
    %% at the bar or above, normalized: 1.0, 0.95, 0.944, 0.917, 0.905, 0.875,
    %% 1.0, 1.0, 0.869 for a wrong name, 0.85 for a type, and 0.917 for a
    %% member's namespace's module
    ?assertEqual("the nearest name List exports is `List.foldLeft`",
                 NearestHelp("fn f() : Int = List.fold_left([1], 0, fn(s, x) = s + x)\n")),
    ?assertEqual("the nearest name List exports is `List.forEach`",
                 NearestHelp("fn f() : Unit = List.foreach([1], fn(x) = Unit)\n")),
    ?assertEqual("the nearest name List exports is `List.filter`",
                 NearestHelp("fn f() : List(Int) = List.fitler([1], fn(x) = x > 0)\n")),
    ?assertEqual("the nearest name Address exports is `Address.call`",
                 NearestHelp("fn f() : Unit = Address.cal()\n")),
    ?assertEqual("the nearest name Int exports is `Int.toString`",
                 NearestHelp("fn f() : String = Int.toStr(1)\n")),
    ?assertEqual("the nearest name List exports is `List.foldLeft`",
                 NearestHelp("fn f() : Int = List.foldl([1], 0, fn(s, x) = s + x)\n")),
    ?assertEqual("the nearest name List exports is `List.sortBy`",
                 NearestHelp("fn f() : List(Int) = List.sort_by([1], fn(a, b) = Equal)\n")),
    ?assertEqual("the nearest name String exports is `String.toInt`",
                 NearestHelp("fn f() : Int = String.to_int(\"1\")\n")),
    ?assertEqual("the nearest name String exports is `String.fromList`",
                 NearestHelp("fn f() : String = String.from_int(1)\n")),
    ?assertEqual("the nearest name Io exports is `Io.Error`",
                 NearestHelp("fn f(e : Io.Eror) : Int = 1\n")),
    %% below it: `fold` is 0.833 like `foldLeft`, `toSt` 0.833 like
    %% `toString`, `length` 0.667 like `get`, `int` 0.651 like `nextInt`,
    %% and `each` 0 like `forEach`; `Int.compare` is a member, at 0.952;
    %% `fold` and `toSt` begin names, which the help names instead
    %% (names_that_begin_test)
    ?assertEqual("the names List exports that begin with `fold` are `List.foldLeft` and"
                 " `List.foldRight`",
                 NearestHelp("fn f() : Int = List.fold([1], 0, fn(s, x) = s + x)\n")),
    ?assertEqual("the names Int exports that begin with `toSt` are `Int.toString` and"
                 " `Int.toStringBase`", NearestHelp("fn f() : String = Int.toSt(1)\n")),
    ?assertEqual(undefined, NearestHelp("fn f() : Int = List.length([1])\n")),
    ?assertEqual(undefined, NearestHelp("fn f() : Int = Random.int(3)\n")),
    ?assertEqual(undefined, NearestHelp("fn f() : Unit = List.each([1], fn(x) = Unit)\n")),
    ?assertEqual(undefined, NearestHelp("fn f() : Ordering = Int.compre(1, 2)\n")),
    %% two as similar, 0.889, the later by code point
    ?assertMatch([#diagnostic{nearest_help = "the nearest name App.Util exports is `Util.totalb`"}],
                 nested_diagnostics("export fn totala() : Int = 1\nexport fn totalb() : Int = 2\n",
                                    "fn f() : Int = Util.totalx()\n")),
    %% a namespace that holds a `$`, which the shell's own modules' names do
    %% and no source writes, has none (§11.2)
    {ok, _, Hidden, _} = ern_typecheck:check_string(['$Util'], "export fn area() : Int = 1\n"),
    {ok, Parsed} = ern_parser:parse_string("fn f() : Int = Util.aera()\n"),
    ?assertMatch({error, [#diagnostic{message = "unknown name $Util.aera",
                                      nearest_help = undefined}]},
                 ern_typecheck:check(['M'], renamed(['Util'], ['$Util'], Parsed), [Hidden])).

%% Term with every From in it made To.
renamed(From, To, From) -> To;
renamed(From, To, Term) when is_tuple(Term) ->
    list_to_tuple(renamed(From, To, tuple_to_list(Term)));
renamed(From, To, Term) when is_list(Term) -> [renamed(From, To, Each) || Each <- Term];
renamed(_From, _To, Term) -> Term.

%% report §11.5, §4.2: a name under `Prelude` that names nothing is refused
%% as any namespace's, `unknown name`, `unknown type` and `unknown
%% constructor` by its kind, with the help that names the prelude's
%% nearest name of that kind, plain where nothing hides it and `Prelude.`
%% where the module does. A regression test: it was `the prelude declares
%% no zz`, with no help, and the shell's helps did not reach it
prelude_unknown_name_test() ->
    Refused = fun(Text) ->
                  {error, [#diagnostic{message = Message, nearest_help = NearestHelp,
                                       unknown_namespace = Namespace} | _]} = check(Text),
                  {Message, NearestHelp, Namespace}
              end,
    Near = fun(Name) -> "the nearest name Prelude exports is `" ++ Name ++ "`" end,
    ?assertEqual({"unknown name Prelude.zz", undefined, ['Prelude']},
                 Refused("fn f() : Int = Prelude.zz\n")),
    ?assertEqual({"unknown name Prelude.spwan", Near("spawn"), ['Prelude']},
                 Refused("fn f() : Unit = { let _ = Prelude.spwan(fn() = Unit); Unit }\n")),
    ?assertEqual({"unknown name Prelude.sned", Near("Prelude.send"), ['Prelude']},
                 Refused("fn send(n : Int) : Int = n\n"
                         "fn f(a : Address(Int)) : Unit = Prelude.sned(a, 1)\n")),
    ?assertEqual({"unknown type Prelude.Strng", Near("String"), ['Prelude']},
                 Refused("fn f(x : Prelude.Strng) : Int = 1\n")),
    ?assertEqual({"unknown type Prelude.Strng", Near("Prelude.String"), ['Prelude']},
                 Refused("type String = Text(Int)\nfn f(x : Prelude.Strng) : Int = 1\n")),
    ?assertEqual({"unknown constructor Prelude.Smoe", Near("Some"), ['Prelude']},
                 Refused("fn f() : Option(Int) = Prelude.Smoe(1)\n")),
    ?assertEqual({"unknown constructor Prelude.Nope", undefined, ['Prelude']},
                 Refused("fn f() = Prelude.Nope\n")).

%% report §4.2, §11.5: a type or a constructor written qualified by the
%% module's own namespace is refused as the module's own, with its plain
%% name, where the module declares it of that kind, and as unknown, with
%% the nearest name, where it does not. A regression test: a type nothing
%% declared was the module's own, with a help to write a name that names
%% nothing, and then unknown at the same span
own_qualified_undeclared_test() ->
    Refused = fun(Text) ->
                  {error, Diagnostics} = ern_typecheck:check_string(['M'], Text),
                  [{Message, Help, NearestHelp}
                   || #diagnostic{message = Message, help = Help,
                                  nearest_help = NearestHelp} <- Diagnostics]
              end,
    Shape = "export type Shape = Circle(Float)\n",
    Own = fun(Name) ->
              {"M." ++ Name ++ " is the module's own " ++ Name ++ ", which no binding hides",
               "write `" ++ Name ++ "`", undefined}
          end,
    Near = fun(What, Written, Name) ->
               {"unknown " ++ What ++ " M." ++ Written, undefined,
                "the nearest name M exports is `" ++ Name ++ "`"}
           end,
    ?assertEqual([Near("type", "Shap", "Shape")],
                 Refused(Shape ++ "type Pair = Pair(left : M.Shap)\n")),
    ?assertEqual([Own("Shape")], Refused(Shape ++ "type Pair = Pair(left : M.Shape)\n")),
    ?assertEqual([Near("constructor", "Circel", "Circle")],
                 Refused(Shape ++ "fn f() : Shape = M.Circel(1.0)\n")),
    ?assertEqual([Own("Circle")], Refused(Shape ++ "fn f() : Shape = M.Circle(1.0)\n")),
    ?assertEqual([Own("Circle")],
                 Refused(Shape ++ "fn f(s : Shape) : Float = match s { M.Circle(r) -> r }\n")),
    ?assertMatch([{"unknown constructor M.Shape", undefined, _}],
                 Refused(Shape ++ "fn f() : Shape = M.Shape(1.0)\n")).

%% report §11.5: an unknown type or constructor written unqualified has
%% the help that names the nearest, by the measure of the nearest name a
%% namespace exports, of the types, aliases among them, or the
%% constructors the module declares, one declared after the use among
%% them, and the prelude's, in an annotation, an expression and a pattern
%% alike: of two as similar the later by code point, whichever declares
%% it, and else the more similar; none where none is near, and none for an
%% unknown name written unqualified. A help that stands in place of any
%% other keeps its place where a constructor near the one written is
%% declared
plain_nearest_name_test() ->
    Help = fun(Text) -> element(2, refusal_and_help(Text)) end,
    Nearest = fun(Name) -> "the nearest name is `" ++ Name ++ "`" end,
    ?assertEqual({"unknown type Optional", Nearest("Option")},
                 refusal_and_help("fn f(x : Optional(Int)) : Int = 1\n")),
    ?assertEqual({"unknown constructor Sme", Nearest("Some")},
                 refusal_and_help("fn f() : Option(Int) = Sme(1)\n")),
    ?assertEqual({"unknown constructor Sme", Nearest("Some")},
                 refusal_and_help("fn f(o : Option(Int)) : Int ="
                                  " match o { Sme(x) -> x | None -> 0 }\n")),
    Shape = "type Shape = Circle(Float) | Square(Float)\ntype alias Point = #(Int, Int)\n",
    ?assertEqual({"unknown type Shap", Nearest("Shape")},
                 refusal_and_help("fn f(s : Shap) : Int = 1\n" ++ Shape)),
    ?assertEqual(Nearest("Point"), Help(Shape ++ "fn f(p : Pont) : Int = 1\n")),
    ?assertEqual(Nearest("Circle"), Help(Shape ++ "fn f() : Shape = Circel(1.0)\n")),
    ?assertEqual(Nearest("Circle"),
                 Help(Shape ++ "fn f(s : Shape) : Float ="
                               " match s { Circel(r) -> r | _ -> 0.0 }\n")),
    %% `Optiox` is 0.889 to `Option` and to each of the module's types, and
    %% `Optionn` 0.952 to `Option` and 0.905 to `Optionx`
    ?assertEqual(Nearest("Optioo"), Help("type Optioo = Optioo\nfn f(x : Optiox) : Int = 1\n")),
    ?assertEqual(Nearest("Option"), Help("type Optiom = Optiom\nfn f(x : Optiox) : Int = 1\n")),
    ?assertEqual(Nearest("Option"),
                 Help("type Optionx = Optionx\nfn f(x : Optionn) : Int = 1\n")),
    ?assertEqual({"unknown type Zzzz", undefined}, refusal_and_help("fn f(x : Zzzz) : Int = 1\n")),
    ?assertEqual({"unknown constructor Zzzz", undefined},
                 refusal_and_help("fn f() : Int = Zzzz(1)\n")),
    ?assertEqual({"unknown name lenght", undefined},
                 refusal_and_help("fn f(length : Int) : Int = lenght\n")),
    Near = "type Near = Okk(Int) | Truee | Totals(Int) | Quieter | Points | Timeouts\n"
           "type Quiet\ntype alias Point = #(Int, Int)\n",
    ?assertEqual("Either's constructors are `Right` for a result and `Left` for an error",
                 Help(Near ++ "fn f() : Either(String, Int) = Ok(1)\n")),
    ?assertEqual("a Bool is written `true` or `false`",
                 Help(Near ++ "fn f() : Bool = True\n")),
    ?assertEqual("a value's name begins with a lowercase letter, `total`",
                 Help(Near ++ "fn f() : Int = {\n    let Total = 5;\n    1\n}\n")),
    ?assertEqual("write `Io.Timeout`", Help(Near ++ "fn f() : Int = Timeout + 1\n")),
    ?assertEqual("Quiet is a type with no constructor; a type of one value is declared"
                 " `type Quiet = Quiet`", Help(Near ++ "fn f() : Int = { let q = Quiet; 1 }\n")),
    ?assertEqual("Point is an alias of #(Int, Int), and has no constructor",
                 Help(Near ++ "fn f() : Point = Point(#(0, 0))\n")).

%% report §11.5, §4.2: an unknown type written unqualified that is the
%% last segment of a `use` whose target also names a type another module
%% exports has the help that writes that type in its shortest form there,
%% in a function's annotation and in a type declaration's: `Shop.Order`,
%% and `Shop.Order` for Foo.Shop.Order where a `use` names Foo.Shop. A
%% type the module keeps private, though its interface carries it for a
%% mailbox, an alias, which §11.5 names apart from the types, and a
%% target that names no type keep the help of the nearest name. A
%% regression test, written after the code: the help named the nearest
%% name, `Ordering`
use_shares_a_type_name_test() ->
    Interface = fun(Namespace, Text) ->
                    {ok, _, Checked, _} = ern_typecheck:check_string(Namespace, Text),
                    Checked
                end,
    Order = Interface(['Shop', 'Order'], "export fn parse(text : String) : Int = 1\n"),
    Helped = fun(Shop, Text) ->
                 refusal_and_help_against([Interface(['Shop'], Shop), Order], Text)
             end,
    Written = {"unknown type Order", "write `Shop.Order`; the `use` names the module"},
    Nearest = {"unknown type Order", "the nearest name is `Ordering`"},
    Exported = "export type Order = Order(id : Int)\n",
    ?assertEqual(Written, Helped(Exported, "use Shop.Order\n\nfn f(order : Order) : Int = 1\n")),
    ?assertEqual(Written, Helped(Exported, "use Shop.Order\n\ntype Line = Line(order : Order)\n")),
    ?assertEqual(Nearest, Helped("type Order = Order(id : Int)\n"
                                 "export fn loop() : Unit receiving Order ="
                                 " receive { Order(id = _) -> loop() }\n",
                                 "use Shop.Order\n\nfn f(order : Order) : Int = 1\n")),
    ?assertEqual(Nearest, Helped("export fn size() : Int = 1\n",
                                 "use Shop.Order\n\nfn f(order : Order) : Int = 1\n")),
    ?assertEqual(Nearest, Helped("export type alias Order = #(Int, Int)\n",
                                 "use Shop.Order\n\nfn f(order : Order) : Int = 1\n")),
    ?assertEqual(Written,
                 refusal_and_help_against(
                   [Interface(['Foo', 'Shop'], Exported),
                    Interface(['Foo', 'Shop', 'Order'], "export fn parse() : Int = 1\n")],
                   "use Foo.Shop\nuse Foo.Shop.Order\n\nfn f(order : Order) : Int = 1\n")).

%% report §4.8: an operator's help reads its left operand, and its right
%% where the left is read from neither a parameter nor a local a `let`
%% binds
right_operand_annotated_test() ->
    First = "fn first(pair : #(a, b)) : a = { let #(x, _) = pair; x }\n",
    ?assertEqual({"the operand type of `+` is not determined", "annotate the parameter, `n : ...`"},
                 refusal_and_help(First ++ "fn scale(n) = fn(pair) = first(pair) + n\n")),
    ?assertEqual({"the operand type of `+` is not determined", "annotate the parameter, `x : ...`"},
                 refusal_and_help("fn adder(n) = fn(x) = x + n\n")),
    ?assertEqual({"the operand type of `+` is not determined",
                  "annotate the local, `let k : ... = ...`"},
                 refusal_and_help(First ++ "fn f(p) = {"
                                  " let k = first(p); fn(q) = first(q) + k }\n")),
    ?assertEqual({"the operand type of `+` is not determined",
                  "annotate the value where it is bound"},
                 refusal_and_help(First ++ "fn g(p, q) = first(p) + first(q)\n")),
    ?assertEqual({"the operand type of `+` is not determined", "annotate the parameter, `n : ...`"},
                 refusal_and_help("fn h(n) = fn(pair) = match pair { #(a, _) -> a + n }\n")).

%% report §4.8: the help names the `let`'s form for a local a `let` binds
%% by its name, and asks a local a pattern binds, a clause's or a `let`'s
%% of a pattern, to annotate the value where it is bound, since no
%% annotation stands at its name. A regression test: a clause's variable
%% was asked for a `let` that does not exist
pattern_local_annotated_test() ->
    Local = "annotate the local, `let x : ... = ...`",
    Bound = "annotate the value where it is bound",
    ?assertEqual({"the operand type of `+` is not determined", Local},
                 refusal_and_help("fn a() : Int = { let x = fault(\"q\"); x + x }\n")),
    ?assertEqual({"the operand type of `+` is not determined", Bound},
                 refusal_and_help("fn a() : Int = match fault(\"q\") { #(a, b) -> a + b }\n")),
    ?assertEqual({"the operand type of `+` is not determined", Bound},
                 refusal_and_help("fn a() : Int = { let #(x, y) = fault(\"q\"); x + y }\n")),
    ?assertEqual({"the operand type of `+` is not determined", Bound},
                 refusal_and_help("fn a() : Int = match fault(\"q\") { x as y -> x + y }\n")),
    %% the help followed builds
    ?assertEqual(ok, ok("fn a() : Int = { let #(x, y) : #(Int, Int) = fault(\"q\"); x + y }\n")).

%% report §11.5, §5.4: a lambda that writes no result type, where a
%% function whose result is Unit is expected, mismatched at the result
%% alone, has the help that writes the block that discards the value, a
%% result that is the parameter's type variable among them; a function
%% passed by name keeps the types' help, and so do a lambda that writes its
%% result type, whose annotation would refuse the block, a lambda whose
%% parameters or mailbox differ too, and one whose block would bind an
%% annotation's variable. A regression test: `fn(x) = x` got no help, and
%% `fn(x) : Int = x + 1` the discard help, whose block its `: Int` refuses
discarded_lambda_value_test() ->
    Discards = "`{ let _ = ...; Unit }` discards the value on purpose",
    Ride = "fn ride(trip : Int) : Unit = Unit\n",
    ?assertEqual({"the argument does not fit List.forEach: expected (Int) -> Unit,"
                  " found (Int) -> Address(a)", Discards},
                 refusal_and_help(Ride ++ "export fn main() : Unit ="
                                  " List.forEach([1, 2, 3],"
                                  " fn(trip) = spawn(fn() = ride(trip)))\n")),
    ?assertEqual({"the argument does not fit List.forEach: expected (Int) -> Unit,"
                  " found (Int) -> Int", Discards},
                 refusal_and_help("fn f() : Unit = List.forEach([1], fn(x) = x + 1)\n")),
    ?assertEqual({"the argument does not fit List.forEach: expected (Int) -> Unit,"
                  " found (a) -> a", Discards},
                 refusal_and_help("fn f() : Unit = List.forEach([1, 2], fn(x) = x)\n")),
    ?assertEqual({"the argument does not fit List.forEach: expected (Int) -> Unit,"
                  " found (a) -> a", Discards},
                 refusal_and_help("fn f() : Unit = List.forEach([1, 2],"
                                  " fn(x) = { Io.println(Io.show(x)); x })\n")),
    %% the help followed builds
    ?assertEqual(ok, ok("fn f() : Unit ="
                        " List.forEach([1, 2], fn(x) = { let _ = x; Unit })\n")),
    ?assertEqual("the types differ at Unit and Int",
                 element(2, refusal_and_help(
                              "fn f() : Unit = List.forEach([1, 2], fn(x) : Int = x + 1)\n"))),
    ?assertEqual("the types differ at Unit and Address(a)",
                 element(2, refusal_and_help(
                              "fn start(trip : Int) : Address(a) = spawn(fn() = Unit)\n"
                              "export fn main() : Unit = List.forEach([1, 2, 3], start)\n"))),
    ?assertEqual("the types differ at Int and String",
                 element(2, refusal_and_help(
                              "fn f() : Unit = List.forEach([1], fn(x : String) = 1)\n"))),
    ?assertEqual(undefined,
                 element(2, refusal_and_help("fn g(h : (Int) -> Unit) : Unit = h(1)\n"
                                             "fn f() : Unit = g(fn(x) = receive { 1 -> 2 })\n"))),
    ?assertEqual("the types differ at Unit and Int",
                 element(2, refusal_and_help("fn g(x : a) : Unit ="
                                             " List.forEach([x], fn(y : Int) = 1)\n"))).

%% report §11.5: an unknown name `not`, `return`, `catch` or `try` has the
%% help the table gives a token after it; another unknown name has none,
%% and a local of one of those names is a name like any other
an_unknown_word_test() ->
    Help = fun(Text) -> element(2, refusal_and_help(Text)) end,
    Catches = "nothing catches a fault: a failure a program expects is a value, an `Either`",
    ?assertEqual({"unknown name not", "negation is written `!b`"},
                 refusal_and_help("fn f(b : Bool) : Bool = not(b)\n")),
    ?assertEqual("there is no `return`: a block's value is its last expression's",
                 Help("fn f() : Int = return(1)\n")),
    ?assertEqual(Catches, Help("fn f() : Int = catch(1)\n")),
    ?assertEqual(Catches, Help("fn f() : Int = try(1)\n")),
    ?assertEqual(undefined, Help("fn f() : Int = rturn(1)\n")),
    ?assertEqual(ok, ok("fn f(try : Int) : Int = try\n")).

%% report §11.5, §2.3: an unknown constructor, unqualified and without
%% arguments, that is the whole pattern of a block's `let`, of a `<-` or of
%% a parameter, or that stands in an expression where a local of its name
%% in lowercase is in scope, has the help that writes the name in
%% lowercase, but where that is a reserved word, in place of §4.2's help
%% that writes a library's constructor of its name qualified, which stands
%% elsewhere; one with an argument, one inside a larger pattern and one
%% whose lowercase name names nothing in scope have none
a_capital_local_test() ->
    Help = fun(Text) -> element(2, refusal_and_help(Text)) end,
    Lower = "a value's name begins with a lowercase letter, `total`",
    ?assertEqual({"unknown constructor Total", Lower},
                 refusal_and_help("fn f() : Int = {\n    let Total = 5;\n    1\n}\n")),
    ?assertEqual(Lower, Help("fn f() : Option(Int) = {\n    let Total <- Some(5);\n"
                             "    Some(1)\n}\n")),
    ?assertEqual(Lower, Help("fn f(Total : Int) : Int = 1\n")),
    ?assertEqual(Lower, Help("fn f(total : Int) : Int = Total + 1\n")),
    ?assertEqual(undefined, Help("fn f() : Int = Total + 1\n")),
    ?assertEqual(undefined, Help("fn f(total : Int) : Int = Total(1)\n")),
    ?assertEqual(undefined, Help("fn f(x : Option(Int)) : Int ="
                                 " match x { Some(Total) -> 1 | None -> 0 }\n")),
    ?assertEqual(undefined, Help("fn f(When : Int) : Int = 1\n")),
    %% report §2.4: `type` is a reserved word, and names nothing
    ?assertEqual(undefined, Help("fn f(Type : Int) : Int = 1\n")),
    ?assertEqual("a value's name begins with a lowercase letter, `size`",
                 Help("fn f(Size : Int) : Int = 1\n")),
    ?assertEqual("a value's name begins with a lowercase letter, `timeout`",
                 Help("fn f() : Int = {\n    let Timeout = 1;\n    1\n}\n")),
    ?assertEqual("a value's name begins with a lowercase letter, `timeout`",
                 Help("fn f(timeout : Int) : Int = Timeout + 1\n")),
    ?assertEqual("write `Io.Timeout`", Help("fn f() : Int = Timeout + 1\n")).

%% report §11.5, §9.3: an unknown constructor `Ok` or `Error`, unqualified,
%% with an argument or without, has the help that names Either's, in place
%% of any other; another unknown constructor has none
ok_and_error_test() ->
    Either = "Either's constructors are `Right` for a result and `Left` for an error",
    ?assertEqual({"unknown constructor Ok", Either},
                 refusal_and_help("fn f() : Either(String, Int) = Ok(1)\n")),
    ?assertEqual({"unknown constructor Error", Either},
                 refusal_and_help("fn f() : Either(String, Int) = Error(\"no\")\n")),
    ?assertEqual({"unknown constructor Ok", Either},
                 refusal_and_help("fn f(e : Either(String, Int)) : Int ="
                                  " match e { Ok(n) -> n | _ -> 0 }\n")),
    ?assertEqual({"unknown constructor Ok", Either},
                 refusal_and_help("fn f() : Int = {\n    let Ok = 1;\n    1\n}\n")),
    ?assertEqual({"unknown constructor Okay", undefined},
                 refusal_and_help("fn f() : Int = Okay(1)\n")).

%% report §11.5, Appendix E.5: an unknown name `String.take` has the help
%% that writes `String.slice`, in place of any other
string_take_test() ->
    ?assertEqual({"unknown name String.take",
                  "String has no take: `String.slice(text, 0, count)` is the first count"
                  " graphemes"},
                 refusal_and_help("fn f(text : String) : String = String.take(text, 2)\n")).

%% report §11.5, Appendix E.20: an unknown name `Bytes.take` has the help
%% that writes `Bytes.slice`, in place of any other
bytes_take_test() ->
    ?assertEqual({"unknown name Bytes.take",
                  "Bytes has no take: `Bytes.slice(bytes, 0, count)` is the first count octets"},
                 refusal_and_help("fn f(bytes : Bytes) : Bytes = Bytes.take(bytes, 2)\n")).

%% report §11.5, Appendix E.2: an unknown name `List.takeWhile` has the
%% help that writes `List.splitWhile`, in place of any other
list_take_while_test() ->
    ?assertEqual({"unknown name List.takeWhile",
                  "List has no takeWhile: `List.splitWhile(list, test)` answers the prefix and"
                  " the rest"},
                 refusal_and_help("fn f(list : List(Int)) : List(Int) ="
                                  " List.takeWhile(list, fn(x) = x < 2)\n")).

%% report §11.5, Appendix E.2: an unknown name `List.dropWhile` has the
%% help that writes `List.splitWhile`, in place of any other
list_drop_while_test() ->
    ?assertEqual({"unknown name List.dropWhile",
                  "List has no dropWhile: `List.splitWhile(list, test)` answers the prefix and"
                  " the rest"},
                 refusal_and_help("fn f(list : List(Int)) : List(Int) ="
                                  " List.dropWhile(list, fn(x) = x < 2)\n")).

%% report §11.5, Appendix E.0: an unknown name `List.flatten` or
%% `List.concat` has the help that writes `List.flatMap` and `<>`, in place
%% of any other; an unqualified `flatten` or `concat` has none
list_flatten_and_concat_test() ->
    Joined = "`List.flatMap(xss, fn(xs) = xs)` joins a list of lists, and `xs <> ys` two lists",
    ?assertEqual({"unknown name List.flatten", Joined},
                 refusal_and_help("fn f(xss : List(List(Int))) : List(Int) ="
                                  " List.flatten(xss)\n")),
    ?assertEqual({"unknown name List.concat", Joined},
                 refusal_and_help("fn f(xss : List(List(Int))) : List(Int) ="
                                  " List.concat(xss)\n")),
    ?assertEqual({"unknown name flatten", undefined},
                 refusal_and_help("fn f(xss : List(List(Int))) : List(Int) = flatten(xss)\n")),
    ?assertEqual({"unknown name concat", undefined},
                 refusal_and_help("fn f(xss : List(List(Int))) : List(Int) = concat(xss)\n")).

%% report §11.5, Appendix E.1: an unknown name `show`, unqualified, has the
%% help that names `Io.show`, in place of any other, a type variable's of
%% the signature among them
a_bare_show_test() ->
    Show = "a value as Ernest writes it is `Io.show`",
    ?assertEqual({"unknown name show", Show},
                 refusal_and_help("fn f(n : Int) : String = show(n)\n")),
    ?assertEqual({"unknown name show", Show},
                 refusal_and_help("fn f(x : show) : String = show\n")).

%% report §11.5, §4.2: `Io.show`, a local `show` and the module's own
%% `show` are names that name something, which the help of an unknown
%% `show` leaves alone
show_named_test() ->
    ?assertEqual(ok, ok("fn f(n : Int) : String = Io.show(n)\n")),
    ?assertEqual(ok, ok("fn f(show : (Int) -> String, n : Int) : String = show(n)\n")),
    ?assertEqual(ok, ok("fn show(n : Int) : String = Int.toString(n)\n"
                        "fn f(n : Int) : String = show(n)\n")).

%% report §11.5, §3.1: an unknown constructor `True` or `False`,
%% unqualified, has the help that writes a Bool, in place of any other, as
%% a value and as a pattern; a module's own `True` is a constructor
true_and_false_test() ->
    Bool = "a Bool is written `true` or `false`",
    ?assertEqual({"unknown constructor True", Bool},
                 refusal_and_help("fn f() : String = if True then \"a\" else \"b\"\n")),
    ?assertEqual({"unknown constructor False", Bool}, refusal_and_help("fn f() : Bool = False\n")),
    ?assertEqual({"unknown constructor True", Bool},
                 refusal_and_help("fn f(b : Bool) : Int = match b { True -> 1 | _ -> 0 }\n")),
    ?assertEqual(ok, ok("type Answer = True | False | Unknown\nfn f() : Answer = True\n")).

%% report §11.5, §7.3: an unknown name `todo`, unqualified, has the help
%% that writes a fault, in place of any other
todo_test() ->
    Fault = "a fault is written `fault(\"...\")`",
    ?assertEqual({"unknown name todo", Fault}, refusal_and_help("fn f(x : Int) : Int = todo\n")),
    ?assertEqual({"unknown name todo", Fault},
                 refusal_and_help("fn f(x : Int) : Int = todo(\"later\")\n")).

%% report §11.5, §7.3: an unknown name `panic`, unqualified, has `todo`'s
%% help, in place of any other; where a constructor `Panic` is visible,
%% the help that writes it stands. Written with the fix
panic_test() ->
    Fault = "a fault is written `fault(\"...\")`",
    ?assertEqual({"unknown name panic", Fault},
                 refusal_and_help("fn f(x : Int) : Int = panic(\"no\")\n")),
    ?assertEqual({"unknown name panic", Fault}, refusal_and_help("fn f(x : Int) : Int = panic\n")),
    ?assertEqual({"unknown name panic", "the constructor is `Panic`"},
                 refusal_and_help("type Mood = Panic | Calm\nfn f() : Mood = panic\n")).

%% report §11.5, §3.1, §3.2: an unknown constructor `Nil`, unqualified, has
%% the help that names `Unit` and `[]`, in place of any other, as a value
%% and as a pattern; a module's own `Nil` is a constructor. Written with
%% the fix
nil_test() ->
    Nil = "there is no `Nil`: the value that says nothing is `Unit`, and an empty list is `[]`",
    ?assertEqual({"unknown constructor Nil", Nil}, refusal_and_help("fn f() : Unit = Nil\n")),
    ?assertEqual({"unknown constructor Nil", Nil},
                 refusal_and_help("fn f(xs : List(Int)) : Int = match xs { Nil -> 0 | _ -> 1 }\n")),
    ?assertEqual({"unknown constructor Nil", Nil},
                 refusal_and_help("fn f() : Unit = { let nil = 1; Nil }\n")),
    ?assertEqual(ok, ok("type L = Nil | Leaf(Int)\nfn f() : L = Nil\n")).

%% report §11.5, §6.2: an unknown name `Process.send` or `process.send` has
%% the help that writes a send, in place of any other
a_send_named_test() ->
    Send = "a send is written `send(address, message)`",
    ?assertEqual({"unknown name Process.send", Send},
                 refusal_and_help("fn f() : Unit = Process.send(self(), 1)\n")),
    ?assertEqual({"unknown name process", Send},
                 refusal_and_help("fn f() : Unit = process.send(self(), 1)\n")).

%% report §11.5, Appendix E.0's shape rule 2: an unknown name `length`
%% under a namespace that exports `size` has the help that names `size`, in
%% place of any other, the namespace as the source writes it, the standard
%% library's and another module's alike; a namespace without `size` has no
%% such help
length_named_test() ->
    ?assertEqual({"unknown name List.length", "List has no length: `List.size` counts"},
                 refusal_and_help("fn f() : Int = List.length([1, 2])\n")),
    ?assertEqual({"unknown name Set.length", "Set has no length: `Set.size` counts"},
                 refusal_and_help("fn f() : Int = Set.length(Set.fromList([1]))\n")),
    Bag = "export fn size(n : Int) : Int = n\n",
    ?assertEqual({"unknown name A.length", "A has no length: `A.size` counts"},
                 refusal_and_help_against([checked_interface(['A'], Bag)],
                                          "fn f() : Int = A.length(1)\n")),
    ?assertEqual({"unknown name A.length", undefined},
                 refusal_and_help_against([checked_interface(['A'], "export fn count(n : Int) :"
                                                                    " Int = n\n")],
                                          "fn f() : Int = A.length(1)\n")).

%% The interface of the module Namespace of Text, as a dependent reads it
%% from the `.erc` (report §11.1).
checked_interface(Namespace, Text) ->
    {ok, _, Interface, _} = ern_typecheck:check_string(Namespace, Text),
    ern_interface:written(Interface).

%% report §11.5, §6.6: a call of a `Reply` with one argument has the help
%% that writes `answer`, the callee and the argument as written; one with
%% none has none
a_reply_called_test() ->
    ?assertEqual({"reply is not a function; it has type Reply(Int)", "write `answer(reply, n)`"},
                 refusal_and_help("fn serve(reply : Reply(Int), n : Int) : Unit = reply(n)\n")),
    ?assertEqual({"from is not a function; it has type Reply(Int)", "write `answer(from, 1)`"},
                 refusal_and_help("fn serve(from : Reply(Int)) : Unit = from(1)\n")),
    ?assertEqual({"reply is not a function; it has type Reply(Int)", undefined},
                 refusal_and_help("fn serve(reply : Reply(Int)) : Unit = reply()\n")).

%% report §11.5, §5.2, §5.4: a call given an argument, whose callee is a
%% call that answers Unit, has the help that says statements are separated
%% by `;`, as where a statement's `;` is left out before a parenthesized
%% expression; a callee of type Unit that is no call has none, and neither
%% has a callee of another type that is no function
a_unit_callee_test() ->
    Help = "statements are separated by `;`",
    ?assertEqual({"the callee is not a function; it has type Unit", Help},
                 refusal_and_help("fn f() : Int = {\n  Io.println(\"a\")\n  (1 + 2) * 3\n}\n")),
    ?assertEqual({"the callee is not a function; it has type Unit", Help},
                 refusal_and_help("fn greet() : Unit = Io.println(\"hi\")\n"
                                  "fn f() : Unit = {\n  Io.println(\"a\")\n  (greet())\n}\n")),
    ?assertEqual({"u is not a function; it has type Unit", undefined},
                 refusal_and_help("fn f(u : Unit) : Int = u(1)\n")),
    ?assertEqual({"n is not a function; it has type Int", undefined},
                 refusal_and_help("fn f(n : Int) : Int = n(1)\n")).

%% report §11.5, §5.4: an operator whose left operand is of type Unit has
%% the help that separates statements, at a mismatch of its operands and of
%% a left operand that is no Bool alike; a field selected of an expression
%% of type Unit has the help of the token after a `.`. A left operand of
%% another type has neither. Written with the fix
a_unit_operand_test() ->
    Separated = "statements are separated by `;`",
    ?assertEqual({"both operands of `-` must have the same type: expected Unit, found Int",
                  Separated},
                 refusal_and_help("fn f(k : Int) : Unit = {\n  Io.println(\"k\")\n  -k\n}\n")),
    ?assertEqual({"the left operand of `&&`: expected Bool, found Unit", Separated},
                 refusal_and_help("fn f(b : Bool) : Bool = Io.println(\"k\") && b\n")),
    ?assertEqual({"both operands of `-` must have the same type: expected Float, found Int",
                  undefined},
                 refusal_and_help("fn f(x : Float, k : Int) : Float = x - k\n")),
    Ended = "nothing ends with `.`, and statements are separated by `;`",
    ?assertEqual({"Unit has no field count", Ended},
                 refusal_and_help("fn count() : Int = 1\n"
                                  "fn f() : Int = {\n  Io.println(\"a\").\n  count()\n}\n")),
    ?assertEqual({"Unit has no field size", Ended},
                 refusal_and_help("fn f(u : Unit) : Int = u.size\n")),
    ?assertEqual({"Int has no field size", undefined},
                 refusal_and_help("fn f(n : Int) : Int = n.size\n")).

%% report §11.5, §4.5, §6.6: a help writes an argument as §11.5's call
%% writes one: a name, a constructor of no fields, a field's selection or
%% `[]` as written, a literal of any kind as its value is written, a `-`
%% before it or not, and any other as `...`; a negated argument of a
%% negation stands in parentheses, `-(-1)`. Written with the code: but
%% §5.2's message and its helps, each wrote a literal other than an Int,
%% `[]`, a constructor and a negation `...`, and §5.2's message wrote a
%% field's selection `...`
help_writes_an_argument_test() ->
    Member = fun(Written, Through) ->
                     "`" ++ Written ++ "` names a member, which an expression reaches through "
                         ++ Through
             end,
    ?assertEqual({Member("Int.negate", "prefix `-`"), "write `-(-1)`"},
                 refusal_and_help("fn f() : Int = Int.negate(-1)")),
    ?assertEqual({Member("Int.negate", "prefix `-`"), "write `-(-x)`"},
                 refusal_and_help("fn f(x : Int) : Int = Int.negate(-x)")),
    ?assertEqual({Member("Int.negate", "prefix `-`"), "write `-(...)`"},
                 refusal_and_help("fn f() : Int = Int.negate(-(-1))")),
    ?assertEqual({Member("Float.negate", "prefix `-`"), "write `-2.5`"},
                 refusal_and_help("fn f() : Float = Float.negate(2.5)")),
    ?assertEqual({Member("String.compare", "`compare`"), "write `compare(\"a\\n\", s)`"},
                 refusal_and_help("fn f(s : String) : Ordering = String.compare(\"a\\n\", s)")),
    ?assertEqual({Member("Char.compare", "`compare`"), "write `compare('\\t', c)`"},
                 refusal_and_help("fn f(c : Char) : Ordering = Char.compare('\\t', c)")),
    ?assertEqual({Member("Int.compare", "`compare`"), "write `compare(-1, ...)`"},
                 refusal_and_help("fn f(a : Int) : Ordering = Int.compare(-1, a + 1)")),
    ?assertEqual({Member("Prelude.List.compare", "`compare`"), "write `compare([], p.x)`"},
                 refusal_and_help("type P = P(x : List(Int))\n"
                                  "fn f(p : P) : Ordering = Prelude.List.compare([], p.x)")),
    Reply = fun(Type) -> "reply is not a function; it has type Reply(" ++ Type ++ ")" end,
    ?assertEqual({Reply("Bool"), "write `answer(reply, true)`"},
                 refusal_and_help("fn serve(reply : Reply(Bool)) : Unit = reply(true)\n")),
    ?assertEqual({Reply("Option(Int)"), "write `answer(reply, None)`"},
                 refusal_and_help("fn serve(reply : Reply(Option(Int))) : Unit = reply(None)\n")),
    ?assertEqual({Reply("Int"), "write `answer(reply, -p.x)`"},
                 refusal_and_help("type P = P(x : Int)\n"
                                  "fn serve(reply : Reply(Int), p : P) : Unit = reply(-p.x)\n")),
    ?assertEqual({Reply("Int"), "write `answer(reply, ...)`"},
                 refusal_and_help("type P = P(x : Int)\n"
                                  "fn serve(reply : Reply(Int), p : P) : Unit = reply(p.x + 1)\n")),
    ?assertEqual({"missing field reply", "write `fn(reply) = Hold(amount = 1.5, =reply)`"},
                 refusal_and_help("type Msg = Hold(amount : Float, reply : Reply(Int))\n"
                                  "fn f(server : Address(Msg)) : Option(Int) =\n"
                                  "    Address.call(server, Hold(amount = 1.5), 100)\n")),
    ?assertEqual({"missing field reply", "write `fn(reply) = Hold(amount = p.x, =reply)`"},
                 refusal_and_help("type P = P(x : Float)\n"
                                  "type Msg = Hold(amount : Float, reply : Reply(Int))\n"
                                  "fn f(server : Address(Msg), p : P) : Option(Int) =\n"
                                  "    Address.call(server, Hold(amount = p.x), 100)\n")).

%% report §11.5, §6.6: a construction that lacks only its one field of type
%% `Reply`, where a function from a `Reply` is expected, has the help that
%% writes that function, its parameter the field's name, and a positional
%% field's constructor called with no argument the constructor alone, as
%% code there writes it; a construction that lacks another field too, and
%% one where no such function is expected, have none, and the function the
%% help writes builds
a_construction_without_its_reply_test() ->
    Msg = "type Msg = Hold(amount : Int, reply : Reply(Int))"
          " | Take(amount : Int, from : Reply(Int)) | Get(Reply(Int))"
          " | Two(amount : Int, size : Int, reply : Reply(Int))\n",
    Call = fun(Request) ->
               refusal_and_help(Msg ++ "fn f(server : Address(Msg), amount : Int) :"
                                " Option(Int) =\n    Address.call(server, " ++ Request
                                ++ ", 100)\n")
           end,
    ?assertEqual({"missing field reply", "write `fn(reply) = Hold(amount = 1, =reply)`"},
                 Call("Hold(amount = 1)")),
    ?assertEqual({"missing field reply", "write `fn(reply) = Hold(=amount, =reply)`"},
                 Call("Hold(=amount)")),
    ?assertEqual({"missing field from", "write `fn(from) = Take(amount = 1, =from)`"},
                 Call("Take(amount = 1)")),
    ?assertEqual({"Get takes 1 argument, not 0", "write `Get`"}, Call("Get()")),
    ?assertEqual({"missing fields size, reply", undefined}, Call("Two(amount = 1)")),
    ?assertEqual({"missing field reply", undefined},
                 refusal_and_help(Msg ++ "fn f() : Msg = Hold(amount = 1)\n")),
    ?assertEqual(ok, ok(Msg ++ "fn f(server : Address(Msg)) : Option(Int) =\n"
                        "    Address.call(server, fn(reply) = Hold(amount = 1, =reply), 100)\n")),
    ?assertEqual(ok, ok(Msg ++ "fn f(server : Address(Msg)) : Option(Int) =\n"
                        "    Address.call(server, Get, 100)\n")),
    {ok, _, Interface, _} = ern_typecheck:check_string(['Counter'], "export " ++ Msg),
    {ok, Declarations} =
        ern_parser:parse_string("fn f(server : Address(Counter.Msg)) : Option(Int) =\n"
                                "    Address.call(server, Counter.Get(), 100)\n"),
    ?assertMatch({error, [#diagnostic{message = "Counter.Get takes 1 argument, not 0",
                                      help = "write `Counter.Get`"}]},
                 ern_typecheck:check(['M'], Declarations, [Interface])).

%% report §11.5, §5.2: a call short of arguments names the parameters it
%% lacks as the function's declaration names them, beside the types it
%% declares, the module's own, another module's, the prelude's and a local
%% fn's, where the arguments given fit the parameters before them; a call
%% whose arguments do not fit, a call of a value, a lambda's among them, a
%% call of a name that shadows a local fn and one that lacks a parameter
%% that is a pattern keep the help that there is no partial application
a_call_short_of_arguments_test() ->
    Help = fun(Text) -> (diagnostic(Text))#diagnostic.help end,
    Lacks = fun(Params) -> "a call supplies all the arguments; this one lacks " ++ Params end,
    Partial = "a call supplies all the arguments; there is no partial application",
    Four = "fn add(a : Int, b : Int, c : Int, d : Int) : Int = a\n",
    ?assertEqual(Lacks("`d : Int`"), Help(Four ++ "fn f() : Int = add(1, 2, 3)\n")),
    ?assertEqual(Lacks("`c : Int` and `d : Int`"), Help(Four ++ "fn f() : Int = add(1, 2)\n")),
    ?assertEqual(Lacks("`b : Int`, `c : Int` and `d : Int`"),
                 Help(Four ++ "fn f() : Int = add(1)\n")),
    ?assertEqual(Lacks("`step : (b, a) -> b receiving e`"),
                 Help("fn f(xs : List(Int)) : Int = List.foldLeft(xs, 0)\n")),
    ?assertEqual(Lacks("`step : (b, a) -> b receiving e`"),
                 Help("fn f(xs : List(Int)) : Int = xs |> List.foldLeft(0)\n")),
    ?assertEqual(Lacks("`message : a`"),
                 Help("fn f(server : Address(Int)) : Unit = send(server)\n")),
    ?assertEqual(Lacks("`ms : Int`"),
                 Help("type Msg = Get(Reply(Int))\nfn f(server : Address(Msg)) : Option(Int) ="
                      " Address.call(server, Get)\n")),
    ?assertEqual(Lacks("`c : Int`"),
                 Help("fn add(#(a, b) : #(Int, Int), c : Int) : Int = a\n"
                      "fn f() : Int = add(#(1, 2))\n")),
    {ok, _, Interface, _} = ern_typecheck:check_string(['A'], "export fn total(xs : List(Int),"
                                                              " start : Int) : Int = start\n"),
    {ok, Declarations} = ern_parser:parse_string("fn f() : Int = A.total([1])\n"),
    ?assertMatch({error, [#diagnostic{help = "a call supplies all the arguments; this one lacks"
                                             " `start : Int`"}]},
                 ern_typecheck:check(['M'], Declarations, [ern_interface:written(Interface)])),
    ?assertEqual(Partial, Help("fn f() : Int = List.foldLeft(0, fn(a, b) = a + b)\n")),
    ?assertEqual(Partial, Help("fn f(g : (Int, Int) -> Int) : Int = g(1)\n")),
    ?assertEqual(Partial, Help("fn add(a : Int, #(b, c) : #(Int, Int)) : Int = a\n"
                               "fn f() : Int = add(1)\n")),
    Local = "fn f() : Int = {\n    fn add(a : Int, b : Int) : Int = a + b;\n",
    ?assertEqual(Lacks("`b : Int`"), Help(Local ++ "    add(1)\n}\n")),
    ?assertEqual(Lacks("`b : Int`"), Help(Local ++ "    fn twice(n : Int) : Int = add(n);\n"
                                          "    twice(1)\n}\n")),
    ?assertEqual(Lacks("`z : Int`"), Help(Local ++ "    { fn add(x : Int, y : Int, z : Int) : Int ="
                                          " x; add(1, 2) }\n}\n")),
    ?assertEqual(Lacks("`acc : Int`"),
                 Help("fn f() : Int = {\n    fn count(n : Int, acc : Int) : Int =\n"
                      "        if n == 0 then acc else count(n - 1);\n    count(3, 0)\n}\n")),
    ?assertEqual(Partial, Help("fn f() : Int = {\n    let add = fn(a : Int, b : Int) = a + b;\n"
                               "    add(1)\n}\n")),
    ?assertEqual(Partial, Help(Local ++ "    let g = fn(add : (Int, Int) -> Int) = add(1);\n"
                                        "    1\n}\n")),
    ?assertEqual(Partial, Help("fn f(x : Option((Int, Int) -> Int)) : Int = {\n"
                               "    fn add(a : Int, b : Int) : Int = a;\n"
                               "    match x { Some(add) -> add(1) | None -> 0 }\n}\n")).

%% report §11.5, §11.4, §5.10: a call short of arguments names a parameter
%% written as a pattern by the name its `as` gives the whole, in
%% parentheses or not, the module's own, another module's and a local
%% fn's; one with no `as` still keeps the help that there is no partial
%% application
a_call_short_of_an_as_parameter_test() ->
    Help = fun(Text) -> (diagnostic(Text))#diagnostic.help end,
    Lacks = fun(Params) -> "a call supplies all the arguments; this one lacks " ++ Params end,
    Partial = "a call supplies all the arguments; there is no partial application",
    ?assertEqual(Lacks("`pair : #(Int, Int)`"),
                 Help("fn add(n : Int, #(a, b) as pair : #(Int, Int)) : Int = n + a\n"
                      "fn f() : Int = add(1)\n")),
    ?assertEqual(Lacks("`pair : #(Int, Int)`"),
                 Help("fn add(n : Int, (#(a, b) as pair) : #(Int, Int)) : Int = n + a\n"
                      "fn f() : Int = add(1)\n")),
    ?assertEqual(Lacks("`pair : #(Int, Int)` and `n : Int`"),
                 Help("fn add(#(a, b) as pair : #(Int, Int), n : Int) : Int = n + a\n"
                      "fn f() : Int = add()\n")),
    ?assertEqual(Partial, Help("fn add(n : Int, #(a, b) : #(Int, Int)) : Int = n + a\n"
                               "fn f() : Int = add(1)\n")),
    ?assertEqual(Lacks("`pair : #(Int, Int)`"),
                 Help("fn f() : Int = {\n"
                      "    fn add(n : Int, #(a, b) as pair : #(Int, Int)) : Int = n + a;\n"
                      "    add(1)\n}\n")),
    {ok, _, Interface, _} =
        ern_typecheck:check_string(['A'], "export type Bag = Bag(List(Int))\n"
                                          "export fn size(Bag(items) as bag : Bag) : Int ="
                                          " List.size(items)\n"
                                          "export fn first(Bag(items) : Bag) : Int = 0\n"),
    Remote = fun(Text) ->
                     {ok, Declarations} = ern_parser:parse_string(Text),
                     {error, [#diagnostic{help = Found}]} =
                         ern_typecheck:check(['M'], Declarations,
                                             [ern_interface:written(Interface)]),
                     Found
             end,
    ?assertEqual(Lacks("`bag : A.Bag`"), Remote("fn f() : Int = A.size()\n")),
    ?assertEqual(Partial, Remote("fn f() : Int = A.first()\n")).

%% report §11.5, Appendix E.2: a call that gives `List.sort` two arguments,
%% piped or not, whatever the second is, has the help that names
%% `List.sortBy`; one of three has none, and so has a call of two to
%% another `sort`, the module's own or another module's, the namespace
%% `List` being the standard library's alone (§4.2)
list_sort_given_two_arguments_test() ->
    Sort = "`List.sort` orders by the elements' own `compare`; `List.sortBy` orders by a key",
    ?assertEqual({"List.sort takes 1 argument, not 2", Sort},
                 refusal_and_help("fn f() : List(Int) = List.sort([3, 1, 2], Int.compare)\n")),
    ?assertEqual({"List.sort takes 1 argument, not 2", Sort},
                 refusal_and_help("fn f() : List(Int) = [3, 1, 2] |> List.sort(Int.compare)\n")),
    ?assertEqual({"List.sort takes 1 argument, not 2", Sort},
                 refusal_and_help("fn f() : List(Int) = List.sort([3, 1, 2], 1)\n")),
    ?assertEqual({"List.sort takes 1 argument, not 3", undefined},
                 refusal_and_help("fn f() : List(Int) = List.sort([3], Int.compare, 1)\n")),
    ?assertEqual({"sort takes 1 argument, not 2", undefined},
                 refusal_and_help("fn sort(xs : List(Int)) : List(Int) = xs\n"
                                  "fn f() : List(Int) = sort([3, 1, 2], Int.compare)\n")),
    {ok, _, Interface, _} =
        ern_typecheck:check_string(['Util'], "export fn sort(xs : List(Int)) : List(Int) = xs\n"),
    {ok, Declarations} =
        ern_parser:parse_string("fn f() : List(Int) = Util.sort([3, 1, 2], Int.compare)\n"),
    ?assertMatch({error, [#diagnostic{message = "Util.sort takes 1 argument, not 2",
                                      help = undefined}]},
                 ern_typecheck:check(['M'], Declarations, [Interface])).

%% report §11.5, §4.2: an unknown name before a field's selection, which
%% with its first letter in uppercase makes a qualified name that names
%% something, has the help that writes that name; one whose qualified name
%% names nothing has none
a_lowercase_module_test() ->
    ?assertEqual({"unknown name io", "a module's name begins with an uppercase letter,"
                                     " `Io.println`"},
                 refusal_and_help("fn f() : Unit = io.println(\"a\")\n")),
    ?assertEqual({"unknown name list", "a module's name begins with an uppercase letter,"
                                       " `List.size`"},
                 refusal_and_help("fn f() : Int = list.size([1])\n")),
    ?assertEqual({"unknown name io", undefined},
                 refusal_and_help("fn f() : Unit = io.printline(\"a\")\n")),
    ?assertEqual({"unknown name geo", undefined}, refusal_and_help("fn f() : Int = geo.area()\n")).

%% report §11.5: an unknown name that with its first letter in uppercase is
%% a constructor visible there has the help that writes the constructor as
%% code there writes it, another module's qualified, the module's own and
%% the prelude's plain, in place of any other: the nearest name's, which
%% the build would give, and a name's own help. None where that is a type
%% and no constructor, an abstract type's constructor outside its module,
%% or a name before a field's selection, which keeps the help that writes a
%% module's name, `path.join` beside the prelude's `Path`
a_constructor_in_lowercase_test() ->
    Counter = "export type CounterMsg = Inc(Int) | Get(Reply(Int))\n"
              "export fn incr(n : Int) : Int = n + 1\n",
    Remote = fun(Units, Text) ->
                 {ok, _, Interface, _} = ern_typecheck:check_string(['Counter'], Units),
                 {ok, Declarations} = ern_parser:parse_string(Text),
                 {error, [#diagnostic{message = Message, help = Help} | _]} =
                     ern_typecheck:check(['M'], Declarations, [Interface]),
                 {Message, Help}
             end,
    Send = "fn f(counter : Address(Counter.CounterMsg)) : Unit = send(counter, Counter.inc(5))\n",
    ?assertEqual({"unknown name Counter.inc", "the constructor is `Counter.Inc`"},
                 Remote(Counter, Send)),
    ?assertEqual({"unknown name Counter.inc", undefined},
                 Remote("export abstract type CounterMsg = Inc(Int)\n", Send)),
    ?assertEqual({"unknown name Counter.counterMsg", undefined},
                 Remote(Counter, "fn f() : Int = Counter.counterMsg\n")),
    ?assertMatch({error, [#diagnostic{message = "unknown name Counter.inc",
                                      help = "the constructor is `Inc`"}]},
                 ern_typecheck:check_string(['Counter'], Counter ++ "fn f() : CounterMsg ="
                                                         " Counter.inc(5)\n")),
    ?assertEqual({"unknown name inc", "the constructor is `Inc`"},
                 refusal_and_help("type Msg = Inc(Int)\nfn f() : Msg = inc(5)\n")),
    ?assertEqual({"unknown name some", "the constructor is `Some`"},
                 refusal_and_help("fn f() : Option(Int) = some(1)\n")),
    ?assertEqual({"unknown name show", "the constructor is `Show`"},
                 refusal_and_help("type Shown = Show | Hide\nfn f() : Shown = show\n")),
    ?assertEqual({"unknown name msg", undefined},
                 refusal_and_help("type Msg = Inc(Int)\nfn f() : Int = msg\n")),
    ?assertEqual({"unknown name path", "a module's name begins with an uppercase letter,"
                                       " `Path.join`"},
                 refusal_and_help("fn f() : Path = path.join([\"a\"])\n")),
    ?assertEqual({"unknown name path", undefined},
                 refusal_and_help("fn f() : Path = path.zz([\"a\"])\n")).

%% report §11.5: where a String is expected of an expression of another
%% type whose own module's `toString` takes it and answers a String, the
%% help writes that call on the expression where it is a name and on `...`
%% otherwise; a type whose module has no `toString`, and a mismatch where
%% the String is found and not expected, have none
a_to_string_test() ->
    Help = fun(Text) -> element(2, refusal_and_help(Text)) end,
    ?assertEqual({"the argument does not fit Io.println: expected String, found Int",
                  "write `Int.toString(total)`"},
                 refusal_and_help("fn f(total : Int) : Unit = Io.println(total)\n")),
    ?assertEqual("write `Int.toString(...)`", Help("fn f(n : Int) : Unit = Io.println(n + 1)\n")),
    ?assertEqual("write `Float.toString(x)`", Help("fn f(x : Float) : String = x\n")),
    ?assertEqual("write `Bool.toString(b)`", Help("fn f(b : Bool) : String = b\n")),
    ?assertEqual(undefined, Help("type T = T(Int)\nfn f(t : T) : String = t\n")),
    ?assertEqual(undefined, Help("fn f(t : Foreign.Term) : String = t\n")),
    ?assertEqual(undefined, Help("fn f(s : String) : Int = s\n")).

%% report §11.5, Appendix E.21: where the expected type is `Process` and
%% the found type an `Address`, the help writes `Process.fromAddress` on
%% the expression where it is a name and on `...` otherwise; a mismatch
%% the other way has none. Written with the fix
a_process_from_an_address_test() ->
    Help = fun(Text) -> element(2, refusal_and_help(Text)) end,
    ?assertEqual({"the argument does not fit kill: expected Process, found Address(Int)",
                  "write `Process.fromAddress(asker)`"},
                 refusal_and_help("fn f(asker : Address(Int)) : Unit = kill(asker)\n")),
    ?assertEqual("write `Process.fromAddress(...)`",
                 Help("fn f() : Unit = kill(spawn(fn() : Unit receiving Int = Unit))\n")),
    ?assertEqual("write `Process.fromAddress(asker)`",
                 Help("fn f(asker : Address(Int)) : Process = asker\n")),
    ?assertEqual(undefined, Help("fn f(p : Process) : Address(Int) = p\n")).

%% report §11.5: the left operand of `<>` whose right operand is a String
%% has the help that writes its type's `toString` on it, on the operand
%% where it is a name and on `...` otherwise, a library's type and another
%% module's among them; where the mismatch has a help of its own, the
%% constructor's, that help stands; a type with no `toString` has none,
%% and neither has another operator's left operand
a_to_string_on_the_left_of_concat_test() ->
    Both = fun(Left) ->
               "both operands of `<>` must have the same type: expected " ++ Left
               ++ ", found String"
           end,
    ?assertEqual({Both("Int"), "write `Int.toString(n)`"},
                 refusal_and_help("fn f(n : Int) : String = n <> \"a\"\n")),
    ?assertEqual({Both("Int"), "write `Int.toString(...)`"},
                 refusal_and_help("fn f(n : Int) : String = n + 1 <> \"a\"\n")),
    ?assertEqual({Both("Char"), "write `Char.toString(c)`"},
                 refusal_and_help("fn f(c : Char) : String = c <> \"a\"\n")),
    ?assertEqual({Both("Uri.Reference"), "write `Uri.toString(reference)`"},
                 refusal_and_help_against([uri_interface()],
                                          "fn f(reference : Uri.Reference) : String ="
                                          " reference <> \"a\"\n")),
    ?assertEqual({Both("Money.Money"), "write `Money.toString(money)`"},
                 refusal_and_help_against([money_interface()],
                                          "fn f(money : Money.Money) : String = money <> \"a\"\n")),
    ?assertEqual({Both("Money"), "write `toString(money)`"},
                 refusal_and_help(?MONEY "fn f(money : Money) : String = money <> \"a\"\n")),
    ?assertEqual({Both("Path"), "write `Path(...)`"},
                 refusal_and_help("fn f(path : Path) : String = path <> \"a\"\n")),
    ?assertEqual({Both("List(Int)"), undefined},
                 refusal_and_help("fn f(items : List(Int)) : String = items <> \"a\"\n")),
    ?assertEqual({"both operands of `<>` must have the same type: expected String, found Int",
                  "write `Int.toString(n)`"},
                 refusal_and_help("fn f(n : Int) : String = \"a\" <> n\n")),
    ?assertEqual({"both operands of `==` must have the same type: expected Int, found String",
                  undefined},
                 refusal_and_help("fn f(n : Int) : Bool = n == \"a\"\n")).

%% report §11.5, §2.5: inside a type's own module, a `toString` declared
%% after its use gives the helps one declared before gives: for an
%% expected String, for `<>`'s operand and for a hole; a fault in
%% `toString` itself is reported in its own place, once. A regression
%% test: the module's own `toString` was read only once its group had run
to_string_declared_after_its_use_test() ->
    Money = "export type Money = Money(Int)\n",
    ToString = "export fn toString(m : Money) : String = match m { Money(n) -> Int.toString(n) }\n",
    Help = fun(Use) -> element(2, refusal_and_help(Money ++ Use ++ ToString)) end,
    ?assertEqual("write `toString(m)`", Help("fn a(m : Money) : String = m\n")),
    ?assertEqual("write `toString(m)`", Help("fn b(m : Money) : String = m <> \"x\"\n")),
    ?assertEqual("write its text first, `let text = toString(m)`",
                 Help("fn c(m : Money) : String = \"\\{m}\"\n")),
    ?assertEqual(["the body does not have the declared result type: expected String, found"
                  " Money",
                  "the body does not have the declared result type: expected String, found Int"],
                 refusals(Money ++ "fn a(m : Money) : String = m\n"
                          "export fn toString(m : Money) : String = match m { Money(n) -> n }\n")).

%% report §11.5, §3.9: where the types differ inside another type only at a
%% function type's mailbox, which the expected type gives and the found
%% one does not, the help names that function type as expected; types that
%% differ elsewhere too have the help that names where
an_effect_inside_another_type_test() ->
    Each = "fn each(fs : List((Int) -> Unit receiving Int)) : Unit receiving Int =\n"
           "    receive { n -> List.forEach(fs, fn(f) = f(n)) }\n",
    Keeps = "a function inside another type keeps its effect: give it the type (Int) -> Unit"
            " receiving Int",
    ?assertEqual({"the argument does not fit each: expected List((Int) -> Unit receiving Int),"
                  " found List((Int) -> Unit) (a function that receives nothing and one that"
                  " receives do not match)", Keeps},
                 refusal_and_help(Each ++ "fn use(fs : List((Int) -> Unit)) : Unit receiving Int"
                                  " = each(fs)\n")),
    ?assertEqual(Keeps,
                 element(2, refusal_and_help(
                              "fn pairs(ps : List(#(Int, (Int) -> Unit receiving Int))) : Unit"
                              " receiving Int = receive { n -> Unit }\n"
                              "fn use(ps : List(#(Int, (Int) -> Unit))) : Unit receiving Int ="
                              " pairs(ps)\n"))),
    ?assertEqual("the types differ at Int and String",
                 element(2, refusal_and_help(Each ++ "fn use(fs : List((String) -> Unit)) : Unit"
                                             " receiving Int = each(fs)\n"))).

%% A function that receives, and its caller, which gives it where a
%% function that receives nothing is expected.
-define(WAITING, "type Msg = Tick\n"
                 "fn waiting(x : Int) : Int receiving Msg = receive { Tick -> x + 1 }\n").

%% report §11.5, §4.5, §8.4: a function that receives given a parameter
%% whose annotation fixed one that receives nothing has the help that
%% writes the parameter's function type, where it is annotated, and the
%% result, where it names no mailbox, with the function's mailbox type or
%% `receiving e`; a lambda that receives has the help a named function
%% has, and a local fn's parameter and a foreign fn's the help a top-level
%% fn's has
a_function_that_receives_given_a_parameter_test() ->
    Refused = "the argument does not fit twice: expected (Int) -> Int, found (Int) -> Int"
              " receiving Msg (a function that receives nothing and one that receives do not"
              " match)",
    Both = "`f : (Int) -> Int receiving e` and `: Int receiving e` in twice's declaration let"
           " it take a function that receives",
    Given = fun(Twice, Argument) ->
                refusal_and_help(?WAITING ++ Twice ++ "fn go() : Int receiving Msg = twice("
                                 ++ Argument ++ ", 1)\n")
            end,
    ?assertEqual({Refused, Both},
                 Given("fn twice(f : (Int) -> Int, x : Int) : Int = f(f(x))\n", "waiting")),
    ?assertEqual({Refused, "`: Int receiving e` in twice's declaration lets it take a function"
                           " that receives"},
                 Given("fn twice(f, x : Int) : Int = f(f(x))\n", "waiting")),
    ?assertEqual({Refused, "`f : (Int) -> Int receiving Msg` in twice's declaration lets it"
                           " take a function that receives"},
                 Given("fn twice(f : (Int) -> Int, x : Int) : Int receiving Msg = f(f(x))\n",
                       "waiting")),
    ?assertEqual({Refused, Both},
                 Given("fn twice(f : (Int) -> Int, x : Int) : Int = f(f(x))\n",
                       "fn(x : Int) : Int receiving Msg = receive { Tick -> x }")),
    ?assertEqual({Refused, Both},
                 refusal_and_help(?WAITING ++ "fn go() : Int receiving Msg = {\n"
                                  "    fn twice(f : (Int) -> Int, x : Int) : Int = f(f(x));\n"
                                  "    twice(waiting, 1)\n}\n")),
    ?assertEqual({"the argument does not fit twice: expected (Int) -> Int, found (Int) -> Int"
                  " receiving Msg (a function that receives nothing and one that receives do"
                  " not match)", Both},
                 refusal_and_help(?WAITING ++ "foreign fn twice(f : (Int) -> Int, x : Int) : Int"
                                  " = \"m:twice/2\"\n"
                                  "fn go() : Int receiving Msg = twice(waiting, 1)\n")).

%% report §11.5, §3.9: the help writes a mailbox type the function's
%% declaration does not name as `e`, or as the first letter after it that
%% neither the declaration nor one around it names, its own name, a type
%% variable's or a parameter's; a type's mailbox parameter is named so
%% after its parameters and its fields
a_function_that_receives_given_a_parameter_letter_test() ->
    Given = fun(Declarations, Call) ->
                element(2, refusal_and_help(?WAITING ++ Declarations
                                            ++ "fn go() : Int receiving Msg = " ++ Call ++ "\n"))
            end,
    ?assertEqual("`f : (e) -> e receiving g` and `: e receiving g` in twice's declaration let it"
                 " take a function that receives",
                 Given("fn twice(f : (e) -> e, x : e) : e = f(f(x))\n", "twice(waiting, 1)")),
    ?assertEqual("`e : (Int) -> Int receiving f` and `: Int receiving f` in apply's declaration"
                 " let it take a function that receives",
                 Given("fn apply(e : (Int) -> Int, x : Int) : Int = e(x)\n",
                       "apply(waiting, 1)")),
    ?assertEqual("`g : (Int) -> Int receiving f` and `: Int receiving f` in e's declaration let"
                 " it take a function that receives",
                 Given("fn e(g : (Int) -> Int, x : Int) : Int = g(x)\n", "e(waiting, 1)")),
    ?assertEqual("`f : (Int) -> Int receiving g` and `: Int receiving g` in twice's declaration"
                 " let it take a function that receives",
                 element(2, refusal_and_help(?WAITING ++ "fn e(y : Int) : Int receiving Msg ="
                                             " {\n"
                                             "    fn twice(f : (Int) -> Int, x : Int) : Int ="
                                             " f(f(x));\n"
                                             "    twice(waiting, y)\n}\n"))),
    ?assertEqual("`f : (Int) -> Int receiving h` and `: Int receiving h` in twice's declaration"
                 " let it take a function that receives",
                 element(2, refusal_and_help(?WAITING ++ "fn go(g : (e) -> Int, y : e) : Int"
                                             " receiving Msg = {\n"
                                             "    fn twice(f : (Int) -> Int, x : Int) : Int ="
                                             " f(f(x));\n"
                                             "    twice(waiting, g(y))\n}\n"))),
    ?assertEqual("`type Handler(e, f) = Handler(run : (e) -> Int receiving f)` lets it hold a"
                 " function that receives",
                 element(2, refusal_and_help(?WAITING ++ "type Handler(e) = Handler(run : (e) ->"
                                             " Int)\n"
                                             "fn go() : Handler(Int) = Handler(run ="
                                             " waiting)\n"))),
    ?assertEqual("`type Handler(f) = Handler(e : Int, run : (Int) -> Int receiving f)` lets it"
                 " hold a function that receives",
                 element(2, refusal_and_help(?WAITING ++ "type Handler = Handler(e : Int,"
                                             " run : (Int) -> Int)\n"
                                             "fn go() : Handler = Handler(e = 1, run ="
                                             " waiting)\n"))).

%% report §11.5, §3.5: a function that receives given a constructor's field
%% that fixed one that receives nothing has the help that gives the type a
%% parameter for the mailbox type, after the type's own
a_function_that_receives_given_a_field_test() ->
    ?assertEqual({"the field run: expected (Int) -> Int, found (Int) -> Int receiving Msg (a"
                  " function that receives nothing and one that receives do not match)",
                  "`type Handler(e) = Handler(run : (Int) -> Int receiving e)` lets it hold a"
                  " function that receives"},
                 refusal_and_help(?WAITING ++ "type Handler = Handler(run : (Int) -> Int)\n"
                                  "fn go() : Handler = Handler(run = waiting)\n")),
    ?assertEqual("`type Shape(a, e) = Circle(Float) | Custom((a) -> Int receiving e)` lets it"
                 " hold a function that receives",
                 element(2, refusal_and_help(?WAITING ++ "type Shape(a) = Circle(Float)"
                                             " | Custom((a) -> Int)\n"
                                             "fn go() : Shape(Int) = Custom(waiting)\n"))).

%% report §11.5: the help for a field of a constructor of the module's
%% own type writes the type's declaration with its own `export` and
%% `abstract`. A regression test: the help wrote `type` alone, which an
%% exported function that answers the type then refused
a_function_that_receives_given_a_declared_field_test() ->
    Helped = fun(Namespace, Words) ->
                 {error, Diagnostics} =
                     ern_typecheck:check_string(Namespace,
                                                ?WAITING ++ Words ++ "type Handler ="
                                                " Handler(run : (Int) -> Int)\n"
                                                "fn go() : Handler = Handler(run = waiting)\n"),
                 [Help] = [Help || #diagnostic{message = "the field run" ++ _, help = Help}
                                       <- Diagnostics],
                 Help
             end,
    Help = fun(Words) ->
               "`" ++ Words ++ "type Handler(e) = Handler(run : (Int) -> Int receiving e)` lets"
                   " it hold a function that receives"
           end,
    ?assertEqual(Help("export abstract "), Helped(['M'], "export abstract ")),
    ?assertEqual(Help("export "), Helped(['M'], "export ")),
    ?assertEqual(Help("abstract "), Helped(['M'], "abstract ")),
    ?assertEqual(Help(""), Helped(['M'], "")).

%% report §11.5, §5.6: a field an update reaches through a path has the
%% help a field given plainly has
a_function_that_receives_given_a_field_through_a_path_test() ->
    ?assertEqual({"the field run: expected (Int) -> Int, found (Int) -> Int receiving Msg (a"
                  " function that receives nothing and one that receives do not match)",
                  "`type Handler(e) = Handler(count : Int, run : (Int) -> Int receiving e)` lets"
                  " it hold a function that receives"},
                 refusal_and_help(?WAITING ++ "type Handler = Handler(count : Int,"
                                  " run : (Int) -> Int)\n"
                                  "type Pool = Pool(name : String, handler : Handler)\n"
                                  "fn go(pool : Pool) : Pool = Pool(..pool, handler.run ="
                                  " waiting)\n")).

%% report §11.5, §4.6: a function that receives given a `let` whose
%% annotation fixed one that receives nothing has the help that writes the
%% annotation with the found mailbox type, in a block and at top level
a_function_that_receives_given_a_let_test() ->
    Refused = "the value does not have the declared type: expected (Int) -> Int, found (Int) ->"
              " Int receiving Msg (a function that receives nothing and one that receives do"
              " not match)",
    Help = "`handler : (Int) -> Int receiving Msg` lets it hold a function that receives",
    ?assertEqual({Refused, Help},
                 refusal_and_help(?WAITING ++ "fn go() : Int receiving Msg = {\n"
                                  "    let handler : (Int) -> Int = waiting;\n"
                                  "    handler(1)\n}\n")),
    ?assertEqual({Refused, Help},
                 refusal_and_help(?WAITING ++ "let handler : (Int) -> Int = waiting\n")).

%% report §11.5, §4.5: a function that receives answered by a body whose
%% result annotation fixed one that receives nothing has the help that
%% writes the result with the found mailbox type, a `fn`'s and a lambda's,
%% and with the function's own mailbox type after it where it names one
a_function_that_receives_answered_by_a_body_test() ->
    Take = "type Msg = Got(Int)\n"
           "fn take() : Int receiving Msg = receive { Got(n) -> n }\n",
    ?assertEqual({"the body does not have the declared result type: expected (Int) -> Msg, found"
                  " (Int) -> Msg receiving Msg (a function that receives nothing and one that"
                  " receives do not match)",
                  "`: (Int) -> Msg receiving Msg` in adapter's declaration lets it answer a"
                  " function that receives"},
                 refusal_and_help(Take ++ "fn adapter() : (Int) -> Msg = fn(n : Int) ="
                                  " Got(take() + n)\n")),
    ?assertEqual("`: ((Int) -> Msg receiving Msg) receiving Msg` in adapter's declaration lets"
                 " it answer a function that receives",
                 element(2, refusal_and_help(Take ++ "fn adapter() : ((Int) -> Msg) receiving"
                                             " Msg = fn(n : Int) = Got(take() + n)\n"))),
    ?assertEqual({"the lambda body does not have the declared type: expected (Int) -> Msg, found"
                  " (Int) -> Msg receiving Msg (a function that receives nothing and one that"
                  " receives do not match)",
                  "`: (Int) -> Msg receiving Msg` in the lambda lets it answer a function that"
                  " receives"},
                 refusal_and_help(Take ++ "fn go() : Int = {\n"
                                  "    let adapter = fn() : (Int) -> Msg = fn(n : Int) ="
                                  " Got(take() + n);\n"
                                  "    1\n}\n")).

%% report §11.5, §3.12: a function that receives given a lambda's parameter,
%% and given where an alias's expansion fixed one that receives nothing,
%% has no help
a_function_that_receives_given_no_declaration_test() ->
    ?assertEqual(undefined,
                 element(2, refusal_and_help(?WAITING ++ "fn go() : Int receiving Msg = {\n"
                                             "    let twice = fn(f : (Int) -> Int, x : Int) :"
                                             " Int = f(f(x));\n"
                                             "    twice(waiting, 1)\n}\n"))),
    ?assertEqual(undefined,
                 element(2, refusal_and_help(?WAITING ++ "type alias Callback = (Int) -> Int\n"
                                             "fn twice(f : Callback, x : Int) : Int ="
                                             " f(f(x))\n"
                                             "fn go() : Int receiving Msg = twice(waiting,"
                                             " 1)\n"))).

%% report §11.5: a function that receives given where an annotation of
%% another module fixed one that receives nothing, a library's, has no
%% help, since the annotation is not in the module the check reads
a_function_that_receives_given_a_library_function_test() ->
    ?assertEqual({"the argument does not fit Clock.alarm: expected (Int) -> m, found (Int) -> Msg"
                  " receiving Msg (a function that receives nothing and one that receives do"
                  " not match)", undefined},
                 refusal_and_help("type Msg = Tick | Rang(Int)\n"
                                  "fn ringing(x : Int) : Msg receiving Msg = receive"
                                  " { Tick -> Rang(x) }\n"
                                  "fn go() : Clock.Alarm receiving Msg ="
                                  " Clock.alarm(10, ringing)\n")).

%% report §11.5, §6.2: a call written as a spawn's whole argument, where
%% the call answers Unit, has for its mismatch the help that writes the
%% lambda; one that answers Int, which the lambda does not fit, has none
a_spawned_call_answering_unit_test() ->
    Spawned = fun(Result) ->
                  refusal_and_help("fn work(n : Int) : " ++ Result ++ " = n\n"
                                   "fn f() : Unit = {\n    let _ = spawn(work(0));\n"
                                   "    Unit\n}\n")
              end,
    ?assertEqual({"the argument does not fit spawn: expected () -> Unit receiving n, found Unit",
                  "to start work in a process of its own, write `spawn(fn() = work(0))`"},
                 refusal_and_help("fn work(n : Int) : Unit = Unit\n"
                                  "fn f() : Unit = {\n    let _ = spawn(work(0));\n"
                                  "    Unit\n}\n")),
    ?assertEqual({"the argument does not fit spawn: expected () -> Unit receiving n, found Int",
                  undefined}, Spawned("Int")).

%%
%% A call that never returns, given in a place (report §5.2, §11.5)
%%

-define(TICK, "fn tick(n : Int) = tick(n + 1)\n").

%% report §5.2: a call of a name whose type is generalized over its result,
%% a type variable that stands nowhere else in that type, is refused as an
%% argument of a call, whatever the parameter's type: of a declaration, the
%% prelude's, a library's and a foreign one's, through a wrapper and an
%% alias a block binds, a pipe's call and a call piped, and with the
%% variable in a requirement, which is no part of the type (§4.9)
a_call_that_never_returns_as_an_argument_test() ->
    ?assertEqual("`tick(0)` never returns, so spawn is never called",
                 refusal(?TICK "fn f() = spawn(tick(0))\n")),
    ?assertEqual("`tick(0)` never returns, so Process.run is never called",
                 refusal(?TICK "fn f() = Process.run(tick(0))\n")),
    ?assertEqual("`tick(0)` never returns, so start is never called",
                 refusal(?TICK "fn start(f : () -> Unit) = spawn(f)\n"
                         "fn g() = start(tick(0))\n")),
    ?assertEqual("`tick(0)` never returns, so t is never called",
                 refusal(?TICK "fn f() = { let t = spawn; t(tick(0)) }\n")),
    ?assertEqual("`fault(\"none\")` never returns, so Option.withDefault is never called",
                 refusal("fn f(o : Option(Int)) : Int ="
                         " Option.withDefault(o, fault(\"none\"))\n")),
    ?assertEqual("`Os.exit(1)` never returns, so Some is never made",
                 refusal("fn f() = Some(Os.exit(1))\n")),
    ?assertEqual("`stop(0)` never returns, so Some is never made",
                 refusal("foreign fn stop(n : Int) : a = \"erlang:halt/1\"\n"
                         "fn f() = Some(stop(0))\n")),
    ?assertEqual("`tick(0)` never returns, so spawn is never called",
                 refusal(?TICK "fn f() = spawn(0 |> tick)\n")),
    ?assertEqual("`tick(0)` never returns, so Int.abs is never called",
                 refusal(?TICK "fn f() : Int = tick(0) |> Int.abs\n")),
    ?assertEqual("`spin()` never returns, so spawn is never called",
                 refusal("fn spin() : t needs t.compare = spin()\nfn f() = spawn(spin())\n")).

%% report §5.2, §5.7, §11.5: a pipe into a constructor is the construction
%% it writes, `x |> Some` being `Some(x)`, so a call piped into one is
%% refused as a constructor's argument, in parentheses or not; a call piped
%% into a function is refused as the function's argument
a_call_that_never_returns_piped_into_a_constructor_test() ->
    ?assertEqual("`tick(0)` never returns, so Some is never made",
                 refusal(?TICK "fn f() = 0 |> tick |> Some\n")),
    ?assertEqual("`tick(0)` never returns, so Some is never made",
                 refusal(?TICK "fn f() = 0 |> tick |> (Some)\n")),
    ?assertEqual("`tick(0)` never returns, so Box is never made",
                 refusal(?TICK "type Box = Box(Int)\nfn f() = 0 |> tick |> Box\n")),
    ?assertEqual("`tick(0)` never returns, so spawn is never called",
                 refusal(?TICK "fn f() = 0 |> tick |> spawn\n")).

%% report §5.7, §11.5: the value piped into a constructor is the
%% construction's field, its mismatch told as the field's with no label and
%% the lambda's help written in the construction, as the construction
%% written out tells them, and so is the refusal's help; a value piped into
%% a function is the function's argument
a_pipe_into_a_constructor_is_a_construction_test() ->
    Told = fun(Text) ->
                   #diagnostic{message = Message, help = Help, labels = Labels} = diagnostic(Text),
                   {Message, Help, Labels}
           end,
    Box = "type Box = Box(() -> Unit)\nfn tick(n : Int) : Unit = Unit\n",
    ?assertEqual({"the field of Box: expected () -> Unit, found Unit",
                  "write `Box(fn() = tick(0))`", []},
                 Told(Box ++ "fn f() : Box = 0 |> tick |> Box\n")),
    ?assertEqual(Told(Box ++ "fn f() : Box = Box(0 |> tick)\n"),
                 Told(Box ++ "fn f() : Box = 0 |> tick |> Box\n")),
    Meters = "type Meters = Meters(Float)\n",
    ?assertEqual({"the field of Meters: expected Float, found Int", undefined, []},
                 Told(Meters ++ "fn f() : Meters = 1 |> Meters\n")),
    ?assertEqual(Told(Meters ++ "fn f() : Meters = Meters(1)\n"),
                 Told(Meters ++ "fn f() : Meters = 1 |> Meters\n")),
    ?assertEqual({"`tick(0)` never returns, so Box is never made", "write `Box(fn() = tick(0))`"},
                 refusal_and_help(?TICK "type Box = Box(() -> Unit)\nfn f() = 0 |> tick |> Box\n")),
    ?assertMatch({"the argument does not fit g: expected Int, found String", undefined, [_]},
                 Told("fn g(n : Int) : Int = n\nfn f() : Int = \"a\" |> g\n")).

%% report §5.2, §11.5: it is refused as an argument of a constructor, a
%% field's value, an element of a tuple, a list or a bitstring, a callee, an
%% operand of an operator but the right one of `&&` and `||`, and the base
%% of a construction or an update, and the message says what is never done
a_call_that_never_returns_in_each_place_test() ->
    Refusal = fun(Body) ->
                      refusal(?TICK "type P = P(x : Int, y : Int)\n"
                              "type Q = Q(p : P, z : Int)\n"
                              "type H = H(start : (() -> Unit) -> Unit)\n"
                              "fn twice() = fn(x : Int) = x\n"
                              "fn f(n : Int, p : P, q : Q, h : H, valid : Bool) = " ++ Body
                              ++ "\n")
              end,
    ?assertEqual("`tick(0)` never returns, so Some is never made", Refusal("Some(tick(0))")),
    ?assertEqual("`tick(0)` never returns, so P is never made", Refusal("P(x = tick(0), y = 1)")),
    ?assertEqual("`tick(0)` never returns, so P is never made", Refusal("P(..p, x = tick(0))")),
    ?assertEqual("`tick(0)` never returns, so Q is never made", Refusal("Q(..q, p.x = tick(0))")),
    ?assertEqual("`fault(\"x\")` never returns, so P is never made",
                 Refusal("P(..fault(\"x\"), x = 1)")),
    ?assertEqual("`tick(0)` never returns, so the tuple is never made",
                 Refusal("#(1, tick(0))")),
    ?assertEqual("`tick(0)` never returns, so the list is never made", Refusal("[tick(0)]")),
    ?assertEqual("`tick(0)` never returns, so the bitstring is never made",
                 Refusal("<<tick(0)>>")),
    ?assertEqual("`tick(0)` never returns, so nothing is called", Refusal("tick(0)(5)")),
    ?assertEqual("`tick(0)` never returns, so the callee is never called",
                 Refusal("twice()(tick(0))")),
    ?assertEqual("`tick(0)` never returns, so h.start is never called",
                 Refusal("h.start(tick(0))")),
    ?assertEqual("`tick(0)` never returns, so + is never applied", Refusal("n + tick(0)")),
    ?assertEqual("`tick(0)` never returns, so + is never applied", Refusal("tick(0) + n")),
    ?assertEqual("`tick(0)` never returns, so :: is never applied", Refusal("tick(0) :: []")),
    ?assertEqual("`tick(0)` never returns, so - is never applied", Refusal("-tick(0)")),
    ?assertEqual("`fault(\"x\")` never returns, so ! is never applied",
                 Refusal("!fault(\"x\")")),
    ?assertEqual("`fault(\"x\")` never returns, so && is never applied",
                 Refusal("fault(\"x\") && valid")),
    ?assertEqual("`fault(\"x\")` never returns, so || is never applied",
                 Refusal("fault(\"x\") || valid")).

%% report §5.2: a call of a generalized name whose result is Never is
%% refused as one whose result is a variable is
a_call_whose_result_is_never_test() ->
    ?assertEqual({"`never(0)` never returns, so Some is never made", undefined},
                 refusal_and_help("fn never(n : Int) : Never = never(n + 1)\n"
                                  "fn f() = Some(never(0))\n")),
    ?assertEqual("`stop(\"x\")` never returns, so Some is never made",
                 refusal("fn f() = {\n    fn stop(s : String) : Never = stop(s);\n"
                         "    Some(stop(\"x\"))\n}\n")).

%% report §5.2, §3.9, §4.6: a top-level `let` of a name or a lambda, a
%% local `fn` and a block's `let` of a lambda are generalized, and a call of
%% each is refused; a block's `let` of a name is not, nor a local `fn` that
%% a pattern's binding shadows, nor a parameter, nor a local whose result
%% is the enclosing function's own variable
a_call_of_a_generalized_local_test() ->
    ?assertEqual("`die(\"x\")` never returns, so Some is never made",
                 refusal("let die = fault\nfn f() = Some(die(\"x\"))\n")),
    ?assertEqual("`die(\"x\")` never returns, so Some is never made",
                 refusal("let die = fn(s : String) = fault(s)\nfn f() = Some(die(\"x\"))\n")),
    ?assertEqual("`stop(\"x\")` never returns, so Some is never made",
                 refusal("fn f() = {\n    fn stop(s : String) = stop(s);\n"
                         "    Some(stop(\"x\"))\n}\n")),
    ?assertEqual("`stop(\"x\")` never returns, so Some is never made",
                 refusal("fn f() = {\n    let stop = fn(s : String) = fault(s);\n"
                         "    Some(stop(\"x\"))\n}\n")),
    ?assertEqual(ok, ok("fn f() = {\n    let stop = fault;\n    Some(stop(\"x\"))\n}\n")),
    ?assertEqual(ok, ok("fn f(o : Option((String) -> Int)) = {\n"
                        "    fn stop(s : String) = stop(s);\n"
                        "    match o { Some(stop) -> Some(stop(\"x\")) | None -> None }\n}\n")),
    ?assertEqual(ok, ok("fn run(stop) = Some(stop(\"x\"))\n")),
    ?assertEqual(ok, ok("fn run(stop : (String) -> Never) = Some(stop(\"x\"))\n")),
    ?assertEqual(ok, ok("fn outer(x) = {\n    fn get() = x;\n    spawn(get())\n}\n")),
    ?assertEqual(ok, ok("fn outer(x) = {\n    let get = fn() = x;\n    spawn(get())\n}\n")).

%% report §5.2: a call whose result stands elsewhere in its type, its
%% mailbox type among them, is not refused, nor a call of a name of the
%% recursive group being inferred, nor one whose definition failed, where
%% its signature leaves the result open (§11.5); nor a call in no place:
%% the right operand of `&&` and `||`, a branch, a scrutinee, an `if`'s
%% condition, a guard, the time of an `after`, a segment's `size`, a `let`'s
%% initializer, a statement, a lambda's body and a block's end
a_call_that_never_returns_kept_test() ->
    ?assertEqual(ok, ok("fn wait() = receive { x -> x }\nfn f() = spawn(wait())\n")),
    ?assertEqual(ok, ok("fn forever(x : a) : a = forever(x)\nfn worker() : Unit = Unit\n"
                        "fn f() = spawn(forever(worker))\n")),
    ?assertEqual(ok, ok("fn handle(n : Int) = handle(n + 1)\n"
                        "fn acceptor(n : Int) = {\n    let _ = spawn(acceptor(n + 1));\n"
                        "    handle(n)\n}\n")),
    ?assertEqual(ok, ok("fn loop(n : Int) : Never = {\n    let _ = Some(loop(n + 1));\n"
                        "    loop(n)\n}\n")),
    ?assertEqual(["unknown name helper"],
                 refusals("fn failed(n : Int) = {\n    helper(n);\n    fault(\"x\")\n}\n"
                          "fn f() = Some(failed(1))\n")),
    ?assertEqual(ok, ok(?TICK "fn f(o : Option(Int), x : Int, valid : Bool, c : Bool) = {\n"
                        "    let a : Bool = valid && fault(\"bad\");\n"
                        "    let b : Bool = valid || fault(\"bad\");\n"
                        "    let d : Int = match o { Some(y) -> y | None -> fault(\"none\") };\n"
                        "    let e : Int = if c then 1 else tick(0);\n"
                        "    let g : Int = match tick(0) { 1 -> 1 | _ -> 2 };\n"
                        "    let h : Bool = if tick(0) then true else false;\n"
                        "    let i : Int = tick(0);\n"
                        "    let j = Process.run(fn() = tick(0));\n"
                        "    let k = spawn({ tick(0) });\n"
                        "    let l = spawn(if c then tick(0) else tick(1));\n"
                        "    let m : Int = match x { y when tick(0) -> y | _ -> 0 };\n"
                        "    let s = <<1:size(tick(0))>>;\n"
                        "    tick(0);\n"
                        "    Option.withDefault(o, x)\n}\n")),
    ?assertEqual(ok, ok(?TICK "type Msg = Go\n"
                        "fn f() : Int receiving Msg = receive { Go -> 1 | after tick(0) -> 2 }\n")).

%% report §3.7, §7.4: a call of `fault` stands at any type outside §5.2's
%% places: a `match` arm, a `let`'s initializer, a lambda's body and the
%% right operand of `||`
a_fault_stands_at_any_type_outside_the_places_test() ->
    ?assertEqual(ok, ok("fn f(o : Option(Int)) : Int ="
                        " match o { Some(x) -> x | None -> fault(\"none\") }\n")),
    ?assertEqual(ok, ok("fn f() : String = { let s : String = fault(\"x\"); s }\n")),
    ?assertEqual(ok, ok("fn f() : (Int) -> Bool = fn(n) = fault(\"x\")\n")),
    ?assertEqual(ok, ok("fn f(valid : Bool) : Bool = valid || fault(\"bad\")\n")).

%% report §11.5: the refusal stands at the call, the name in it labeled with
%% its type, its requirement and its mailbox type written
a_call_that_never_returns_is_placed_at_the_call_test() ->
    Tick = diagnostic(?TICK "fn f() = spawn(tick(0))\n"),
    ?assertEqual({2, 16, {2, 23}}, Tick#diagnostic.span),
    ?assertEqual([{{2, 16, {2, 20}}, "tick : (Int) -> a"}], Tick#diagnostic.labels),
    Exit = diagnostic("fn f() = Some(Os.exit(1))\n"),
    ?assertEqual([{{1, 15, {1, 22}}, "Os.exit : (Int) -> a"}], Exit#diagnostic.labels),
    Spin = diagnostic("fn spin() : t needs t.compare = spin()\nfn f() = spawn(spin())\n"),
    ?assertEqual([{{2, 16, {2, 20}}, "spin : () -> t needs t.compare"}], Spin#diagnostic.labels),
    Loop = diagnostic("fn loop(n : Int) = receive { x -> loop(n + x) }\n"
                      "fn f() = spawn(loop(0))\n"),
    ?assertEqual([{{2, 16, {2, 20}}, "loop : (Int) -> a receiving Int"}],
                 Loop#diagnostic.labels).

%% report §11.5: the refusal stands in place of the call's effect error, of
%% an error that asks for an annotation of a type the call left open, of
%% §3.11's and of E.28's refusals, and of a mismatch of the call's Never
a_call_that_never_returns_replaces_other_errors_test() ->
    ?assertEqual(["`loop(0)` never returns, so spawn is never called"],
                 refusals("fn loop(n : Int) = receive { x -> loop(n + x) }\n"
                          "export fn main() : Unit = { let _ = spawn(loop(0)); Unit }\n")),
    ?assertEqual(["`spin()` never returns, so the list is never made"],
                 refusals("fn spin() : t needs t.compare = spin()\n"
                          "fn f() : Int = List.size([spin()])\n")),
    ?assertEqual(["`tick(0)` never returns, so Peer.spawn is never called"],
                 refusals(?TICK "fn f() = Peer.spawn(\"p\", tick(0), 100)\n")),
    ?assertEqual(["`tick(0)` never returns, so Code.running is never called"],
                 refusals(?TICK "fn f() = Code.running(tick(0))\n")),
    ?assertEqual(["`never(0)` never returns, so spawn is never called"],
                 refusals("fn never(n : Int) : Never = never(n + 1)\n"
                          "fn f() = spawn(never(0))\n")).

%% report §11.5: a call with an error in its own arguments or in their
%% number has that error alone, and of a call's refused arguments the first
%% stands alone
a_call_that_never_returns_after_its_own_errors_test() ->
    Arity = "fn arity(n : Int) = arity(n)\n",
    ?assertEqual(["arity takes 1 argument, not 0"],
                 refusals(Arity ++ "fn f() = spawn(arity())\n")),
    ?assertEqual(["the argument does not fit arity: expected Int, found String"],
                 refusals(Arity ++ "fn f() = spawn(arity(\"x\"))\n")),
    ?assertEqual(["`tick(0)` never returns, so g is never called"],
                 refusals(?TICK "fn g(a : Int, b : Int) = a\nfn f() = g(tick(0), tick(1))\n")).

%% report §11.5: the refusal's help writes the lambda where a function of
%% no parameter is expected and the lambda fits, but at a callee, the
%% spawn's help at the whole `f` of `spawn` and `spawnMonitored`, an
%% update's base that is a name as written and any other as `...`; gives
%% the function itself or a lambda where a function of parameters is
%% expected, and the function itself as the argument of `Code.running`;
%% calls it in a branch where no function is expected; and has none at a
%% callee of no argument, where a function of no parameter is expected that
%% the lambda does not fit, nor at a field's value in an update that names
%% a path
a_call_that_never_returns_has_its_help_test() ->
    Help = fun(Text) -> element(2, refusal_and_help(?TICK "type Box = Box(() -> Unit)\n"
                                                    "type Job = Job(run : () -> Unit, size : Int)\n"
                                                    ++ Text))
           end,
    ?assertEqual("to start tick in a process of its own, write `spawn(fn() = tick(0))`",
                 Help("fn f() = spawn(tick(0))\n")),
    ?assertEqual("to start tick in a process of its own, write"
                 " `spawnMonitored(fn() = tick(0), ...)`",
                 Help("type Watch = Gone(Down)\n"
                      "fn f() : Unit receiving Watch = {\n"
                      "    let _ = spawnMonitored(tick(0), Gone);\n    Unit\n}\n")),
    ?assertEqual("write `Process.run(fn() = tick(0))`", Help("fn f() = Process.run(tick(0))\n")),
    ?assertEqual("write `Peer.spawn(..., fn() = tick(0), ...)`",
                 Help("fn f() = Peer.spawn(\"p\", tick(0), 100)\n")),
    ?assertEqual("write `t(fn() = tick(0))`", Help("fn f() = { let t = spawn; t(tick(0)) }\n")),
    ?assertEqual("write `Box(fn() = tick(0))`", Help("fn f() = Box(tick(0))\n")),
    ?assertEqual("write `Job(..., run = fn() = tick(0))`",
                 Help("fn f() = Job(size = 1, run = tick(0))\n")),
    ?assertEqual("write `Job(..j, run = fn() = tick(0))`",
                 Help("fn f(j : Job) = Job(..j, run = tick(0))\n")),
    ?assertEqual("write `Job(..., run = fn() = tick(0))`",
                 Help("fn f() = Job(..Job(run = fn() = Unit, size = 1), run = tick(0))\n")),
    ?assertEqual("write `T(..String, run = fn() = tick(0))`",
                 Help("type T = T(size : (String) -> Int, run : () -> Int)\n"
                      "fn f() = T(..String, run = tick(0))\n")),
    ?assertEqual("write `[..., fn() = tick(0)]`", Help("fn f() = [fn() = Unit, tick(0)]\n")),
    ?assertEqual("give the function itself, `tick`, or a lambda that calls it",
                 Help("fn f(xs : List(Int)) = List.map(xs, tick(0))\n")),
    ?assertEqual("give the function itself, `loud`, or a lambda that calls it",
                 Help("type Msg = Upgrade(next : (Int) -> Unit)\n"
                      "fn loud(n : Int) = loud(n)\nfn f() = Upgrade(next = loud(0))\n")),
    ?assertEqual("give the function itself, `tick`, or a lambda that calls it",
                 Help("fn f() = tick(0)(5)\n")),
    ?assertEqual("give the function itself, `tick`", Help("fn f() = Code.running(tick(0))\n")),
    Branch = "call it in a branch of its own, as a `match` or an `if` has",
    ?assertEqual(Branch, Help("fn f(o : Option(Int)) : Int ="
                              " Option.withDefault(o, fault(\"none\"))\n")),
    ?assertEqual(Branch, Help("fn f(n : Int) = n + tick(0)\n")),
    ?assertEqual(undefined, Help("type Outer = Outer(inner : Job, z : Int)\n"
                                 "fn f(o : Outer) = Outer(..o, z = tick(0), inner.size = 1)\n")),
    ?assertEqual(undefined, Help("type Outer = Outer(inner : Job, z : Int)\n"
                                 "fn f(o : Outer) = Outer(..o, z = 1, inner.run = tick(0))\n")),
    ?assertEqual(undefined, Help("fn f() = tick(0)()\n")),
    ?assertEqual(undefined, Help("type Msg = Go\n"
                                 "fn loop(n : Int) = receive { Go -> loop(n + 1) }\n"
                                 "fn f() = Job(run = loop(0), size = 1)\n")),
    ?assertEqual(undefined, Help("fn loop(n : Int) = receive { x -> loop(n + x) }\n"
                                 "fn takes(f : () -> Int) : Int = 1\n"
                                 "fn f() = takes(loop(1))\n")).

%% report §11.5: the refusal of a call whose result is Never has the help
%% that writes the lambda, where the lambda fits, and no other
a_call_whose_result_is_never_has_its_help_test() ->
    Never = "fn never(n : Int) : Never = never(n + 1)\n",
    ?assertEqual("write `Process.run(fn() = never(0))`",
                 element(2, refusal_and_help(Never ++ "fn f() = Process.run(never(0))\n"))),
    ?assertEqual(undefined, element(2, refusal_and_help(Never ++ "fn f() = spawn(never(0))\n"))),
    ?assertEqual(undefined,
                 element(2, refusal_and_help(Never ++ "fn f(xs : List(Int)) : List(Int) ="
                                             " List.map(xs, never(0))\n"))),
    ?assertEqual(undefined, element(2, refusal_and_help(Never ++ "fn f() = Some(never(0))\n"))),
    ?assertEqual(undefined,
                 element(2, refusal_and_help(Never ++ "fn f() = Code.running(never(0))\n"))).

%% report §11.5: a call that answers Unit or Never, given in one of §5.2's
%% places but a callee, where a function of no parameter is expected, has
%% for its mismatch the help that writes the lambda, where the lambda fits;
%% at a callee, outside the places, or where the lambda does not fit, it
%% has none: a callee given no argument has no Unit callee's help either
%% (§5.2, §5.4)
a_call_answering_unit_where_a_function_is_expected_test() ->
    Unit = "fn unitLoop(n : Int) : Unit = unitLoop(n + 1)\n"
           "type Box = Box(() -> Unit)\n"
           "type Job = Job(run : () -> Unit, size : Int)\n",
    ?assertEqual({"the argument does not fit Process.run: expected () -> a, found Unit",
                  "write `Process.run(fn() = unitLoop(0))`"},
                 refusal_and_help(Unit ++ "fn f() = Process.run(unitLoop(0))\n")),
    ?assertEqual({"the argument does not fit Process.run: expected () -> a, found Never",
                  "write `Process.run(fn() = loop(0))`"},
                 refusal_and_help("fn loop(n : Int) : Never = {\n"
                                  "    let _ = Process.run(loop(0));\n    loop(n)\n}\n")),
    ?assertEqual({"the field run: expected () -> Unit, found Unit",
                  "write `Job(run = fn() = unitLoop(0), ...)`"},
                 refusal_and_help(Unit ++ "fn f() = Job(run = unitLoop(0), size = 1)\n")),
    ?assertEqual({"the field of Box: expected () -> Unit, found Unit",
                  "write `Box(fn() = unitLoop(0))`"},
                 refusal_and_help(Unit ++ "fn f() = Box(unitLoop(0))\n")),
    ?assertEqual({"list elements must have one type: expected () -> Unit, found Unit",
                  "write `[..., fn() = unitLoop(0)]`"},
                 refusal_and_help(Unit ++ "fn f() = [fn() = Unit, unitLoop(0)]\n")),
    ?assertEqual({"the argument does not fit Process.run: expected () -> a, found Unit",
                  "write `Process.run(fn() = Io.debug(Unit))`"},
                 refusal_and_help("fn f() = Process.run(Unit |> Io.debug)\n")),
    ?assertEqual({"the callee is not a function; it has type Unit", undefined},
                 refusal_and_help(Unit ++ "fn f() = unitLoop(0)()\n")),
    ?assertEqual({"the field run: expected () -> Unit, found Unit", undefined},
                 refusal_and_help("type Msg = Go\n"
                                  "type Job = Job(run : () -> Unit, size : Int)\n"
                                  "fn loop(n : Int) : Unit receiving Msg ="
                                  " receive { Go -> loop(n) }\n"
                                  "fn f() = Job(run = loop(0), size = 1)\n")),
    ?assertEqual({"the value does not have the declared type: expected () -> Unit, found Unit",
                  undefined},
                 refusal_and_help(Unit ++ "fn f() : Unit = {\n"
                                  "    let g : () -> Unit = unitLoop(0);\n    g()\n}\n")).

%% report §11.5: a call given in one of §5.2's places that answers no
%% function, where a function of no parameter is expected and the lambda
%% that calls it fits, has for its mismatch the help that writes the
%% lambda, whatever it answers, a type variable of an annotation among
%% them; a call that answers a function has none
a_call_answering_no_function_where_a_function_is_expected_test() ->
    Compute = "fn compute(n : Int) : Int = n + 1\n"
              "fn adder() : (Int) -> Int = fn(n : Int) = n + 1\n"
              "fn identity(x : a) : a = x\n"
              "type Job = Job(run : () -> Int, size : Int)\n",
    ?assertEqual({"the argument does not fit Process.run: expected () -> a, found Int",
                  "write `Process.run(fn() = compute(0))`"},
                 refusal_and_help(Compute ++ "fn f() = Process.run(compute(0))\n")),
    ?assertEqual({"the argument does not fit Test.faults: expected () -> a, found Int",
                  "write `Test.faults(fn() = compute(1), ...)`"},
                 refusal_and_help(Compute ++ "fn f() = Test.faults(compute(1), \"x\")\n")),
    ?assertEqual({"the field run: expected () -> Int, found Int",
                  "write `Job(run = fn() = compute(2), ...)`"},
                 refusal_and_help(Compute ++ "fn f() = Job(run = compute(2), size = 1)\n")),
    ?assertEqual({"the argument does not fit Process.run: expected () -> a, found b",
                  "write `Process.run(fn() = identity(x))`"},
                 refusal_and_help(Compute ++ "fn f(x : a) = Process.run(identity(x))\n")),
    ?assertEqual({"the argument does not fit Process.run: a function of 1 argument where one of 0"
                  " was expected (() -> a against (Int) -> Int)", undefined},
                 refusal_and_help(Compute ++ "fn f() = Process.run(adder())\n")),
    %% the helps followed build
    ?assertEqual(ok, ok(Compute ++ "fn f(x : a) = {\n"
                        "    let _ = Process.run(fn() = compute(0));\n"
                        "    let _ = Test.faults(fn() = compute(1), \"x\");\n"
                        "    let _ = Job(run = fn() = compute(2), size = 1);\n"
                        "    Process.run(fn() = identity(x))\n}\n")).

%% report §11.5: a call given in one of §5.2's places that answers no
%% function, where a function of no parameter is expected and the lambda
%% that calls it fits, has for its effect error the help that writes the
%% lambda: in a body that receives nothing, in one of another mailbox type,
%% in one whose mailbox type is an annotation's variable, and in a
%% top-level `let`'s initializer in place of the help that names
%% `Process.run`, a call that takes a wrap among them; as the whole `f` of
%% `spawn` it is the spawn's own
a_call_given_where_its_lambda_is_meant_test() ->
    Serve = "fn serve(n : Int) : Unit receiving Int = receive { x -> serve(n + x) }\n",
    Main = fun(Statement) ->
                   refusal_and_help(Serve ++ "export fn main() : Unit = {\n    let _ = "
                                    ++ Statement ++ ";\n    Unit\n}\n")
           end,
    Nothing = "serve needs a mailbox, and main receives nothing",
    ?assertEqual({"serve needs mailbox Int, and the mailbox here is Never",
                  "write `Process.run(fn() = serve(0))`"},
                 refusal_and_help(Serve ++ "let served = Process.run(serve(0))\n")),
    ?assertEqual({Nothing, "write `Process.run(fn() = serve(1))`"}, Main("Process.run(serve(1))")),
    ?assertEqual({Nothing, "write `restarting(..., fn() = serve(1))`"},
                 Main("spawn(restarting(RestartLimit(restarts = 3, within = 5000), serve(1)))")),
    ?assertEqual({Nothing, "write `Peer.spawn(..., fn() = serve(7), ...)`"},
                 Main("Peer.spawn(\"b\", serve(7), 1000)")),
    ?assertEqual({Nothing, "write `Test.faults(fn() = serve(9), ...)`"},
                 Main("Test.faults(serve(9), \"x\")")),
    ?assertEqual({Nothing,
                  "to start serve in a process of its own, write `spawn(fn() = serve(5))`"},
                 Main("spawn(serve(5))")),
    ?assertEqual({"serve needs mailbox Int, and the mailbox here is String",
                  "write `Process.run(fn() = serve(1))`"},
                 refusal_and_help(Serve ++ "fn other() : Unit receiving String = {\n"
                                  "    let _ = Process.run(serve(1));\n    Unit\n}\n")),
    ?assertEqual({"serve needs mailbox Int, and the mailbox here is e",
                  "write `Process.run(fn() = serve(1))`"},
                 refusal_and_help(Serve ++ "fn other(g : () -> Unit receiving e) : Unit"
                                  " receiving e = {\n"
                                  "    let _ = Process.run(serve(1));\n    g()\n}\n")),
    ?assertEqual({"g needs a mailbox, and other receives nothing",
                  "write `Process.run(fn() = g())`"},
                 refusal_and_help("fn other(g : () -> Unit receiving e) : Unit = {\n"
                                  "    let _ = Process.run(g());\n    Unit\n}\n")),
    Died = "type Msg = Died(Down)\n",
    ?assertEqual({"monitor needs mailbox Msg, and the mailbox here is Never",
                  "write `Process.run(fn() = monitor(..., Died))`"},
                 refusal_and_help(Died ++ "let watched = Process.run(monitor(Process.current(),"
                                  " Died))\n")),
    %% the helps followed build
    ?assertEqual(ok, ok(Serve ++ Died ++ "let served = Process.run(fn() = serve(0))\n"
                        "let watched = Process.run(fn() = monitor(Process.current(), Died))\n"
                        "export fn main() : Unit = {\n"
                        "    let _ = Process.run(fn() = serve(1));\n"
                        "    let _ = spawn(restarting(RestartLimit(restarts = 3, within = 5000),"
                        " fn() = serve(1)));\n"
                        "    let _ = Peer.spawn(\"b\", fn() = serve(7), 1000);\n"
                        "    let _ = Test.faults(fn() = serve(9), \"x\");\n    Unit\n}\n"
                        "fn other(g : () -> Unit receiving e) : Unit receiving e = {\n"
                        "    let _ = Process.run(fn() = serve(1));\n    g()\n}\n"
                        "fn another(g : () -> Unit receiving e) : Unit = {\n"
                        "    let _ = Process.run(fn() = g());\n    Unit\n}\n")).

%% report §11.5: a call that the lambda does not fit, a call that answers a
%% function and a call in no place keep their effect error's own help, at
%% the whole `f` of `spawn` as anywhere
a_call_given_where_its_lambda_is_not_meant_test() ->
    Main = fun(Statement) ->
                   refusal_and_help("type Msg = Inc\n"
                                    "fn count(n : Int) : Int receiving Msg = receive { Inc -> n }\n"
                                    "fn make(n : Int) : (() -> Unit) receiving Msg ="
                                    " receive { Inc -> fn() = Unit }\n"
                                    "fn takes(f : () -> Int) : Int = 1\n"
                                    "export fn main() : Unit = {\n    let _ = " ++ Statement
                                    ++ ";\n    Unit\n}\n")
           end,
    Own = fun(Name) ->
                  {Name ++ " needs a mailbox, and main receives nothing",
                   "give main its mailbox type, `receiving Msg`"}
          end,
    ?assertEqual(Own("count"), Main("spawn(count(0))")),
    ?assertEqual(Own("make"), Main("spawn(make(0))")),
    ?assertEqual(Own("make"), Main("Process.run(make(0))")),
    ?assertEqual(Own("count"), Main("takes(count(0))")),
    ?assertEqual(Own("count"), Main("count(0)")),
    ?assertEqual(Own("count"), Main("spawn({ count(0) })")),
    ?assertEqual(Own("count"), Main("Process.run(if true then count(0) else count(1))")).

%% report §11.5: a message or a help writes a call as its callee and its
%% arguments, none in parentheses and a pipe as the call it is: an argument
%% that is a name, a constructor of no fields among them, a field's
%% selection or `[]` as written, a literal as its value is written, a `-`
%% before it or not, and any other as `...`
a_call_as_a_message_writes_it_test() ->
    Refusal = fun(Body) ->
                      refusal(?TICK "fn apply(f : (Int) -> Int) = apply(f)\n"
                              "fn tock(c : Char, x : Float, b : Bool, s : String) ="
                              " tock(c, x, b, s)\n"
                              "fn tack(o : Option(Int), u : Unit, xs : List(Int),"
                              " e : Io.Error) = tack(o, u, xs, e)\n"
                              "fn f(n : Int) = " ++ Body ++ "\n")
              end,
    ?assertEqual("`tock('c', 1.5, true, \"a\\nb\")` never returns, so Some is never made",
                 Refusal("Some(tock('c', 1.5, true, \"a\\nb\"))")),
    ?assertEqual("`tick(-n)` never returns, so Some is never made", Refusal("Some(tick(-n))")),
    ?assertEqual("`tick(-1)` never returns, so Some is never made", Refusal("Some(tick(-1))")),
    ?assertEqual("`tick(...)` never returns, so Some is never made",
                 Refusal("Some(tick(n + 1))")),
    ?assertEqual("`apply(Int.abs)` never returns, so Some is never made",
                 Refusal("Some(apply(Int.abs))")),
    ?assertEqual("`tack(None, Unit, [], Io.Timeout)` never returns, so Some is never made",
                 Refusal("Some(tack(None, Unit, [], Io.Timeout))")),
    ?assertEqual("`tack(..., Unit, ..., Io.Timeout)` never returns, so Some is never made",
                 Refusal("Some(tack(Some(1), Unit, [1], Io.Timeout))")),
    ?assertEqual("`tock(..., -1.5, ..., \"s\")` never returns, so Some is never made",
                 Refusal("Some(tock('c' |> Char.toUpper, -1.5, !true, \"s\"))")),
    ?assertEqual("`tick(0)` never returns, so Some is never made", Refusal("Some((tick(0)))")),
    ?assertEqual("`tick(n)` never returns, so Some is never made", Refusal("Some(n |> tick)")),
    Selected = fun(Body) ->
                       refusal(?TICK "type P = P(q : Q)\ntype Q = Q(n : Int)\n"
                               "fn f(p : P) = " ++ Body ++ "\n")
               end,
    ?assertEqual("`tick(p.q.n)` never returns, so Some is never made",
                 Selected("Some(tick(p.q.n))")),
    ?assertEqual("`tick(-p.q.n)` never returns, so Some is never made",
                 Selected("Some(tick(-p.q.n))")),
    ?assertEqual("to start tick in a process of its own, write `spawn(fn() = tick(...))`",
                 element(2, refusal_and_help(?TICK "fn f(n : Int) = spawn(tick(n + 1))\n"))),
    ?assertEqual("to start loop in a process of its own, write `spawn(fn() = loop([]))`",
                 element(2, refusal_and_help("fn loop(xs : List(Int)) = loop(xs)\n"
                                             "fn f() = spawn(loop([]))\n"))).

%% report §3.9: where a type of a recursive group named in the group's
%% fields and the type declaring it take different numbers of parameters,
%% that error, and the error of a type of the group named with another
%% number of arguments than it takes, have the help that declares the one
%% that takes fewer, its own parameters and after them the other's from
%% the first it lacks, its `=` written so that it is no declaration of a
%% type with no constructor (§3.5), and where that would name a parameter
%% twice, the two counts; types that take as many keep the help that names
%% the type at the parameters, and a type named so outside a group has none.
%% Report §11.5: the type is named plain, as the module declares it
a_group_of_two_counts_test() ->
    Forest = "the types of a group take the same parameters: declare `type Forest(a) = ...`",
    {error, Diagnostics} = check("type Tree(a) = Leaf(a) | Node(Forest)\n"
                                 "type Forest = Trees(List(Tree(Int)))\n"),
    ?assertEqual([Forest, Forest], [Help || #diagnostic{help = Help} <- Diagnostics]),
    ?assertEqual({"Forest takes 0 type arguments, not 1", Forest},
                 refusal_and_help("type Tree(a) = Leaf(a) | Node(Forest(a))\n"
                                  "type Forest = Trees(List(Tree(Int)))\n")),
    ?assertEqual("the types of a group take the same parameters: declare `type Thin(x, b) = ...`",
                 element(2, refusal_and_help("type Thin(x) = Thin(Wide(x, x)) | End(x)\n"
                                             "type Wide(a, b) = Stop(#(a, b)) | Go(Thin(a))\n"))),
    %% the declaration would name `b` twice, so the help names the counts
    Counts = "the types of a group take the same parameters: Thin takes 1 and Wide 2",
    {error, Twice} = check("type Thin(b) = Thin(Wide(b, b)) | End(b)\n"
                           "type Wide(a, b) = Stop(#(a, b)) | Go(Thin(a))\n"),
    ?assertEqual([Counts, Counts], [Help || #diagnostic{help = Help} <- Twice]),
    ?assertEqual(Counts, element(2, refusal_and_help("type Thin(b) = Thin(Wide(b, b)) | End(b)\n"
                                                     "type Wide(a, b) = Stop(#(a, b))"
                                                     " | Go(Thin(a, a))\n"))),
    ?assertEqual("write `Tree(a)`",
                 element(2, refusal_and_help("type Tree(a) = Leaf(a) | Node(Forest(a))\n"
                                             "type Forest(a) = Trees(List(Tree(Int)))\n"))),
    ?assertEqual({"Box takes 1 type argument, not 0", undefined},
                 refusal_and_help("type Box(a) = Box(a)\ntype U = U(Box)\n")).

%% report Appendix E.28: Code.running names a function whose result type
%% is a type variable that stands nowhere else in its type, one that never
%% returns, and refuses one whose result variable stands in a parameter
code_running_result_variable_test() ->
    ?assertEqual(ok, peer_ok("type Msg = Inc(Int)\n"
                             "fn loop(n : Int) = receive { Inc(k) -> loop(n + k) }\n"
                             "fn f() : Int = List.size(Code.running(loop))\n")),
    ?assertEqual(ok, peer_ok("fn spin(n : Int) = spin(n + 1)\n"
                             "fn f() : Int = List.size(Code.running(spin))\n")),
    ?assertEqual("Code.running lists the processes that run id, whose result type is a, which"
                 " stands elsewhere in its type",
                 peer_refusal("fn id(x : a) : a = x\n"
                              "fn f() : Int = List.size(Code.running(id))\n")).

%% report §11.5: where no name is near, the one to three names of its kind
%% that the namespace exports that begin with the one written, so
%% compared, are named in order by code point, one, two or three; more
%% than three, or none, give none, and a near name is named first
names_that_begin_test() ->
    NearestHelp = fun(Text) ->
                      {error, [#diagnostic{nearest_help = Help} | _]} = check(Text),
                      Help
                  end,
    ?assertEqual("the name String exports that begins with `ends` is `String.endsWith`",
                 NearestHelp("fn f() : Bool = String.ends(\"a\", \"b\")\n")),
    ?assertEqual("the names List exports that begin with `so` are `List.sort` and `List.sortBy`",
                 NearestHelp("fn f() : List(Int) = List.so([1])\n")),
    ?assertEqual("the names List exports that begin with `try` are `List.tryFold`,"
                 " `List.tryForEach` and `List.tryMap`",
                 NearestHelp("fn f() : Int = List.try([1])\n")),
    ?assertEqual(undefined, NearestHelp("fn f() : Int = String.to(\"1\")\n")),
    ?assertEqual(undefined, NearestHelp("fn f() : Int = List.zz([1])\n")),
    ?assertEqual("the nearest name List exports is `List.map`",
                 NearestHelp("fn f() : List(Int) = List.map2([1], [2], fn(a, b) = a + b)\n")).

%% report §11.5, Appendix E.0's shape rule 3: an unknown name `T.fromX` or
%% `T.ofX`, where the namespace X exports `toT`, and `T.parse`, where
%% `String` does, is helped with that conversion in place of the nearest
%% name, `String.fromList` at 0.869 for `String.fromInt`, and of the names
%% that begin with it; an unknown `X.toT`, where T exports `fromX`, with
%% that one, `Either.fromOption` for `Option.toEither`. The namespace is
%% looked for among the standard library's and those the module names, the
%% module's own not among them, X and T are written as the name writes
%% them, `App.Main` written so though it is longer than its shortest form,
%% and `toT` takes T's last segment, `fromX` X's. Where the namespace
%% exports none, Float no `toInt` and Int no `fromFloat`, there is none. A
%% regression test: `Option.toEither(Some(1), "none")` was refused with no
%% help
conversion_help_test() ->
    NearestHelp = fun(Text) ->
                      {error, [#diagnostic{help = undefined, nearest_help = Help} | _]} =
                          check(Text),
                      Help
                  end,
    ToInt = "the conversion from String to Int is `String.toInt`",
    ?assertEqual(ToInt, NearestHelp("fn f(text : String) : Option(Int) = Int.parse(text)\n")),
    ?assertEqual(ToInt, NearestHelp("fn f(text : String) : Option(Int) = Int.fromString(text)\n")),
    ?assertEqual(ToInt, NearestHelp("fn f(text : String) : Option(Int) = Int.ofString(text)\n")),
    ?assertEqual("the conversion from Int to String is `Int.toString`",
                 NearestHelp("fn f() : String = String.fromInt(1)\n")),
    ?assertEqual("the conversion from String to Float is `String.toFloat`",
                 NearestHelp("fn f(text : String) : Option(Float) = Float.fromString(text)\n")),
    ?assertEqual(undefined, NearestHelp("fn f() : Int = Int.fromFloat(1.0)\n")),
    ?assertEqual("the conversion from Option to Either is `Either.fromOption`",
                 NearestHelp("fn f() : Either(String, Int) ="
                             " Option.toEither(Some(1), \"none\")\n")),
    ?assertEqual("the conversion from List to Map is `Map.fromList`",
                 NearestHelp("fn f() : Map(Int, Int) = List.toMap([#(1, 2)])\n")),
    ?assertEqual(undefined, NearestHelp("fn f() : Int = Float.toInt(1.0)\n")),
    ?assertEqual([{"unknown name App.Util.fromMain", undefined},
                  {"unknown name App.Main.fromUtil",
                   "the conversion from Util to Main is `Util.toMain`"},
                  {"unknown name App.Main.fromUtil",
                   "the conversion from Util to App.Main is `Util.toMain`"}],
                 [{Message, Help} || #diagnostic{message = Message, nearest_help = Help}
                                         <- nested_diagnostics(
                                              "export fn toMain(n : Int) : Int = n\n",
                                              "export fn toUtil(n : Int) : Int = n\n"
                                              "fn f() : Int = Util.fromMain(1)\n"
                                              "fn g() : Int = Main.fromUtil(1)\n"
                                              "fn h() : Int = App.Main.fromUtil(1)\n"),
                                     lists:prefix("unknown", Message)]),
    ?assertEqual([{"unknown name App.Util.toMain", undefined},
                  {"unknown name App.Main.toUtil",
                   "the conversion from Main to Util is `Util.fromMain`"},
                  {"unknown name App.Main.toUtil",
                   "the conversion from App.Main to Util is `Util.fromMain`"}],
                 [{Message, Help} || #diagnostic{message = Message, nearest_help = Help}
                                         <- nested_diagnostics(
                                              "export fn fromMain(n : Int) : Int = n\n",
                                              "export fn fromUtil(n : Int) : Int = n\n"
                                              "fn f() : Int = Util.toMain(1)\n"
                                              "fn g() : Int = Main.toUtil(1)\n"
                                              "fn h() : Int = App.Main.toUtil(1)\n"),
                                     lists:prefix("unknown", Message)]).

%% report §11.5, §4.2: a member another module keeps private is refused
%% with the help that exports it, a derived `compare` with its type's,
%% since it is exported with the type
private_derived_compare_test() ->
    {ok, _, Interface, _} = ern_typecheck:check_string(
                              ['A'], "type Msg = Tick(Int) derives compare\n"
                                     "export fn loop() : Unit receiving Msg ="
                                     " receive { Tick(_) -> loop() }\n"),
    {ok, Declarations} = ern_parser:parse_string("fn h() = {\n"
                                                 "    let m = receive { x -> x };\n"
                                                 "    A.loop();\n    m < m\n}\n"),
    ?assertMatch({error, [#diagnostic{message = "A.Msg.compare is a member A keeps private",
                                      help = "`export type Msg` in A exports it"}]},
                 ern_typecheck:check(['M'], Declarations, [ern_interface:written(Interface)])).

%% report §11.5, §3.10: an order a component lacks, a tuple's, a list's,
%% an `Option`'s or an `Either`'s, is helped at the component's type, a
%% foreign one's without `derives compare`, and a type of no module's own
%% is held in a type that declares it
a_component_without_compare_test() ->
    Stack = "type Stack = Stack(List(Int))\nfn f(a : ",
    Give = "give Stack a compare, `derives compare` on its declaration or `fn Stack.compare`",
    [?assertEqual({"`<` needs " ++ Type ++ ".compare, and Stack has no compare", Give},
                  refusal_and_help(Stack ++ Type ++ ") : Bool = a < a\n"))
     || Type <- ["#(Stack, Int)", "List(Stack)", "Option(Stack)", "Either(Stack, Int)"]],
    ?assertEqual("give Handle a compare, `fn Handle.compare`",
                 element(2, refusal_and_help("foreign type Handle\n"
                                             "fn f(a : #(Handle, Int)) : Bool = a < a\n"))),
    ?assertEqual("hold it in a type of your own that declares `compare`",
                 element(2, refusal_and_help("fn f(a : #(Foreign.Term, Int)) : Bool = a < a\n"))).

%%
%% A type with no constructor (report §3.5)
%%

%% The first diagnostic's message and help of Importer, the module M,
%% checked against the interface of Exporter, the module A, as a dependent
%% reads it from the `.erc` (report §11.1).
imported_refusal_and_help(Exporter, Importer) ->
    {error, [#diagnostic{message = Message, help = Help} | _]} =
        checked_against(Exporter, Importer),
    {Message, Help}.

%% report §3.5, §4.3, Appendix A: `type` without `=` declares a type with
%% no constructor, with parameters or without, exported or not, which an
%% annotation names and another module names through the interface; its
%% interface's type holds no constructor
no_constructor_declared_test() ->
    ?assertEqual(ok, ok("type Quiet\nexport type Void(a, b)\n"
                        "fn f(q : Quiet, v : Void(Int, Quiet)) : Int = 1\n")),
    {ok, _, #interface{types = Types}, _} =
        ern_typecheck:check_string(['A'], "export type Void(a, b)\n"),
    ?assertMatch(#{['A', 'Void'] := #type_info{params = [_, _], constructors = [],
                                              foreign = false, abstract = false}}, Types),
    ?assertEqual(ok, imported("export type Quiet\n", "fn f(q : A.Quiet) : Int = 1\n")).

%% report §6.8, §11.5: a `receive` in a body receiving a type with no
%% constructor is refused, where `receiving` writes it, where the type
%% expected of a lambda gives it, and where the body made a mailbox it
%% left open so, another module's type among them, each text naming the
%% type and what it is; `Clock.sleep` waits there, and a type whose
%% constructor holds Never is read by its declaration and receives
no_constructor_receives_nothing_test() ->
    Quiet = "type Quiet\n",
    Wait = "to wait a time, write `Clock.sleep(ms)`",
    Unnamed = "a function with mailbox Quiet, a type with no constructor, cannot receive",
    ?assertEqual({"wait is declared with mailbox Quiet, a type with no constructor, and cannot"
                  " receive",
                  "give wait another mailbox type with `receiving`; to wait a time, write"
                  " `Clock.sleep(ms)`"},
                 refusal_and_help(Quiet ++ "fn wait() : Unit receiving Quiet ="
                                           " receive { _ -> Unit }\n")),
    ?assertMatch(#diagnostic{labels = [{{2, 28, _}, "wait is declared `receiving Quiet` here"}]},
                 diagnostic(Quiet ++ "fn wait() : Unit receiving Quiet = receive { _ -> Unit }\n")),
    ?assertEqual({Unnamed, Wait},
                 refusal_and_help(Quiet ++ "export fn f() : Unit = {\n"
                                           "    let a : Address(Quiet) ="
                                           " spawn(fn() = receive { x -> Unit });\n"
                                           "    Unit\n}\n")),
    ?assertEqual({Unnamed, Wait},
                 refusal_and_help(Quiet ++ "fn wait() = {\n"
                                           "    receive { _ -> Unit };\n"
                                           "    let me : Address(Quiet) = self();\n"
                                           "    Unit\n}\n")),
    ?assertEqual({"wait is declared with mailbox A.Quiet, a type with no constructor, and cannot"
                  " receive",
                  "give wait another mailbox type with `receiving`; to wait a time, write"
                  " `Clock.sleep(ms)`"},
                 imported_refusal_and_help("export type Quiet\n",
                                           "fn wait() : Unit receiving A.Quiet ="
                                           " receive { _ -> Unit }\n")),
    ?assertEqual(ok, ok(Quiet ++ "fn pause() : Unit receiving Quiet = Clock.sleep(1)\n")),
    ?assertEqual(ok, ok("type Feature = Feature(Never)\n"
                        "fn wait() : Unit receiving Feature = receive { _ -> Unit }\n")).

%% report §5.2, §11.5: a call of a name whose result is a type with no
%% constructor is known never to return, another module's among them,
%% labeled with the name's type; one whose result is a type whose
%% constructor holds Never is not
no_constructor_never_returns_test() ->
    ?assertMatch(#diagnostic{message = "`halt()` never returns, so the list is never made",
                             labels = [{_, "halt : () -> Quiet"}]},
                 diagnostic("type Quiet\nfn halt() : Quiet = halt()\n"
                            "fn f() : Int = List.size([halt()])\n")),
    ?assertEqual("`A.halt()` never returns, so the list is never made",
                 imported("export type Quiet\nexport fn halt() : Quiet = halt()\n",
                          "fn f() : Int = List.size([A.halt()])\n")),
    ?assertEqual(ok, ok("type Feature = Feature(Never)\nfn halt() : Feature = halt()\n"
                        "fn f() : Int = List.size([halt()])\n")).

%% report §4.4, §11.5: `abstract` on a type with no constructor is refused,
%% the help the declaration without the word, an error of what the module
%% declares, reported alone and before the refusal of an abstract type the
%% module keeps private
no_constructor_abstract_test() ->
    ?assertEqual({"Quiet has no constructor for `abstract` to hide", "write `type Quiet`"},
                 refusal_and_help("abstract type Quiet\n")),
    ?assertEqual({"Void has no constructor for `abstract` to hide",
                  "write `export type Void(a, b)`"},
                 refusal_and_help("export abstract type Void(a, b)\n")),
    Hides = "Quiet has no constructor for `abstract` to hide",
    ?assertMatch({error, [#diagnostic{span = {2, 8, {2, 16}}, message = Hides}]},
                 check("abstract type Stack(a) = Stack(List(a))\n"
                       "export abstract type Quiet\n"
                       "fn f() : Int = \"one\"\n")).

%% report §3.5, §11.5: a type with no constructor named as a value or as a
%% pattern is an unknown constructor, with the help that writes a type of
%% one value for a type the module declares, its own `Never` among them,
%% and the help that it has no value for any other, the prelude's Never
%% and another module's type; a type with constructors keeps today's text
no_constructor_named_as_a_value_test() ->
    Declared = "Quiet is a type with no constructor; a type of one value is declared"
               " `type Quiet = Quiet`",
    ?assertEqual({"unknown constructor Quiet", Declared},
                 refusal_and_help("type Quiet\nfn f() = { let q = Quiet; Unit }\n")),
    ?assertEqual({"unknown constructor Quiet", Declared},
                 refusal_and_help("type Quiet\nfn f(n : Int) : Int ="
                                  " match n { Quiet -> 1 | _ -> 2 }\n")),
    ?assertEqual({"unknown constructor Never",
                  "Never is a type with no constructor; a type of one value is declared"
                  " `type Never = Never`"},
                 refusal_and_help("type Never\nfn f() = { let q = Never; Unit }\n")),
    Prelude = "Never is a type with no constructor, and has no value",
    ?assertEqual({"unknown constructor Never", Prelude},
                 refusal_and_help("fn f() = { let q = Never; Unit }\n")),
    ?assertEqual({"unknown constructor Never", Prelude},
                 refusal_and_help("fn f(n : Int) : Int = match n { Never -> 1 | _ -> 2 }\n")),
    ?assertEqual({"unknown constructor Prelude.Never",
                  "Prelude.Never is a type with no constructor, and has no value"},
                 refusal_and_help("fn f() = { let q = Prelude.Never; Unit }\n")),
    ?assertEqual({"unknown constructor A.Quiet", "A.Quiet is a type with no constructor, and has"
                                                 " no value"},
                 imported_refusal_and_help("export type Quiet\n",
                                           "fn f() = { let q = A.Quiet; Unit }\n")),
    ?assertEqual({"unknown constructor Shape", undefined},
                 refusal_and_help("type Shape = Circle | Square\n"
                                  "fn f() = { let s = Shape; Unit }\n")).

%% report §3.5: a type with no constructor has no selector
no_constructor_has_no_selector_test() ->
    ?assertEqual("Quiet has no field x", refusal("type Quiet\nfn f(q : Quiet) = q.x\n")).

%% report §3.10, §3.11, §4.6: a type with no constructor holds nothing at
%% any arguments, so it has equality, crosses to another node and leaves
%% a top-level `let` generalized, where a type whose field holds the same
%% argument has none and does neither
no_constructor_holds_nothing_test() ->
    Function = "(Int) -> Int",
    ?assertEqual(ok, ok("type Void(a)\nfn eq(a : Void(" ++ Function ++ "), b : Void("
                        ++ Function ++ ")) : Bool = a == b\n")),
    ?assertEqual("`==` is not defined on Box((Int) -> Int), which contains a function",
                 refusal("type Box(a) = Box(a)\nfn eq(a : Box(" ++ Function ++ "), b : Box("
                         ++ Function ++ ")) : Bool = a == b\n")),
    ?assertEqual(ok, peer_ok("export type Void(a)\n"
                             "export let service : Peer.Service(Void(" ++ Function ++ ")) ="
                             " Peer.service(\"void\")\n")),
    Env = ern_typecheck:prelude_env(),
    ?assertEqual(false, ern_bound:binds({tcon, ['Never'], []}, Env)),
    ?assertEqual(ok, ok("type Void(a)\nfn voids() : List(Void(Address(Int))) = []\n"
                        "let start = #(voids(), [])\n")),
    ?assertEqual("the type of start, #(List(Option(Address(Int))), List(a)), is not determined,"
                 " and a top-level `let` whose initializer is no value is not generalized where its"
                 " type holds an address",
                 refusal("fn somes() : List(Option(Address(Int))) = []\n"
                         "let start = #(somes(), [])\n")).

%% report §3.5, §11.5: a type with no constructor derives nothing, so the
%% help for an order it lacks names its member alone, which may be
%% declared; an exported signature that names it private has the help that
%% exports it, and does not offer `abstract`
no_constructor_helps_test() ->
    ?assertEqual({"`<` needs Quiet.compare, and Quiet has no compare",
                  "give Quiet a compare, `fn Quiet.compare`"},
                 refusal_and_help("type Quiet\nfn f(a : Quiet, b : Quiet) : Bool = a < b\n")),
    ?assertEqual(ok, ok("type Quiet\nfn Quiet.compare(a : Quiet, b : Quiet) : Ordering = Equal\n"
                        "fn f(a : Quiet, b : Quiet) : Bool = a < b\n")),
    ?assertEqual({"f is exported and its type names Quiet, which this module keeps private",
                  "export Quiet"},
                 refusal_and_help("type Quiet\nexport fn f(q : Quiet) : Int = 1\n")).

%% report §5.9: a position of a type with no constructor is taken to hold
%% a value, so a match on an Either(Never, Int) or an Either(Quiet, Int)
%% without Left(_) is missing it, one with it builds, its clause no
%% redundant one, and `_` or a variable alone covers such a type
no_constructor_coverage_test() ->
    [?assertEqual("match on Either(" ++ Text ++ ", Int) is not exhaustive; missing Left(_)",
                  refusal("type Quiet\nfn f(e : Either(" ++ Type ++ ", Int)) : Int ="
                          " match e { Right(n) -> n }\n"))
     || {Type, Text} <- [{"Never", "Never"}, {"Quiet", "Quiet"}]],
    ?assertEqual(ok, ok("type Quiet\nfn f(e : Either(Quiet, Int)) : Int ="
                        " match e { Right(n) -> n | Left(_) -> 0 }\n"
                        "fn g(q : Quiet) : Int = match q { _ -> 1 }\n"
                        "fn h(q : Quiet) : Int = match q { x -> 1 }\n")).

%% report §4.2, §9.3: the prelude's Never is a declared type, which a
%% module may declare its own of, its own then receiving, and the
%% prelude's is printed `Prelude.Never`, the mailbox type of a spawn
%% nothing fixed (§6.2)
own_never_test() ->
    Own = "type Never = Never(Int)\n"
          "let p = spawn(fn() = Io.println(\"x\"))\n"
          "fn wait() : Unit receiving Never =\n"
          "    receive { Never(n) -> Io.println(Int.toString(n)) }\n",
    ?assertEqual(ok, ok(Own)),
    ?assertEqual("the value does not have the declared type: expected Int, found"
                 " Address(Prelude.Never)",
                 refusal(Own ++ "fn f() : Unit = { let q : Int = p; Unit }\n")).

%%
%% Type aliases, report §3.12
%%

%% report §3.12, §0: wherever an alias is written as a type it is its
%% expansion, the arguments in place of the parameters, a second spelling
%% of one type, an alias its body names expanded too, one declared after
%% its use among them, and a printed type writes the expansion (§11.5)
alias_expansion_test() ->
    Text = "type alias Pair(a) = #(a, a)\n"
           "type alias Twice(a) = Pair(Pair(a))\n"
           "type alias Step = (Int) -> Int\n"
           "export fn swap(p : Pair(Int)) : Pair(Int) = p\n"
           "export fn t(x : Twice(Int)) : List(Pair(String)) = []\n"
           "export fn s(f : Step) : Step = f\n"
           "export fn early(l : Later) : Later = l\n"
           "type alias Later = List(Int)\n",
    ?assertEqual("(#(Int, Int)) -> #(Int, Int)", type_of(Text, swap)),
    ?assertEqual("(#(#(Int, Int), #(Int, Int))) -> List(#(String, String))", type_of(Text, t)),
    ?assertEqual("((Int) -> Int) -> (Int) -> Int", type_of(Text, s)),
    ?assertEqual("(List(Int)) -> List(Int)", type_of(Text, early)),
    %% an alias's value is its expansion's: a tuple
    ?assertEqual(ok, ok("type alias Pair(a) = #(a, a)\n"
                        "fn first(p : Pair(Int)) : Int = { let #(x, _) = p; x }\n"
                        "fn make() : Pair(Int) = #(1, 2)\n")).

%% report §3.12, §3.4: the expansion stands as a type in parentheses does,
%% so a `receiving` after an alias of a function type is the declared
%% function's (type_of/2 prints in the prelude's names, `M.Msg`)
alias_stands_as_one_type_test() ->
    ?assertEqual("() -> ((Int) -> Int) receiving M.Msg",
                 type_of("type Msg = Go\n"
                         "type alias Handler = (Int) -> Int\n"
                         "export fn f() : Handler receiving Msg ="
                         " receive { Go -> fn(n : Int) = n }\n", f)).

%% report §3.12, §4.7: a mark on an alias's argument marks its variable
%% once, whatever the body writes
alias_mark_once_test() ->
    ?assertEqual("(#(a=, a=)) -> M.Box(a=)",
                 type_of("type alias Pair(a) = #(a, a)\n"
                         "export foreign type Box(k=)\n"
                         "export foreign fn mk(p : Pair(a=)) : Box(a) = \"m:f/1\"\n", mk)).

%% report §3.12, §11.5: an alias's parameter that its body does not name is
%% refused at the parameter, with the help that writes a type whose one
%% constructor holds its body; reported alone (§11.5)
alias_unnamed_parameter_test() ->
    ?assertMatch({error, [#diagnostic{message = "the parameter t of Tagged occurs nowhere in its"
                                                " body",
                                      help = "a parameter that only tells two types apart is a"
                                             " type's, `type Tagged(t) = Tagged(Float)`",
                                      span = {1, 19, _}}]},
                 check("type alias Tagged(t) = Float\nfn f() : Int = \"x\"\n")).

%% report §3.12, §11.5: an alias that names itself is refused at the name in
%% its body that leads into the cycle, at the first of the cycle's aliases
%% in source order, the others in the cycle's order, with the help that
%% writes a type whose one constructor holds its body; reported alone
alias_cycle_test() ->
    ?assertMatch({error, [#diagnostic{message = "the alias Tree names itself",
                                      help = "a type that holds itself has a constructor,"
                                             " `type Tree = Tree(List(Tree))`",
                                      span = {1, 24, _}}]},
                 check("type alias Tree = List(Tree)\nfn f() : Int = \"x\"\n")),
    ?assertMatch({error, [#diagnostic{message = "the alias B names itself through C and A",
                                      help = "a type that holds itself has a constructor,"
                                             " `type B = B(C)`",
                                      span = {1, 16, _}}]},
                 check("type alias B = C\ntype alias A = B\ntype alias C = A\n")),
    %% report §3.12: a type is recursive through an alias as through its
    %% expansion
    ?assertEqual(ok, ok("type Tree = Node(label : String, children : Forest)\n"
                        "type alias Forest = List(Tree)\n"
                        "fn size(tree : Tree) : Int = List.size(tree.children)\n")).

%% report §3.12, §11.5: a type variable in an alias's body that is no
%% parameter has the help that writes the alias's head with it, at the
%% variable; a mark in the body is refused as in an annotation (§4.7)
alias_body_variables_test() ->
    ?assertMatch({error, [#diagnostic{message = "type variable a is not a parameter of Items",
                                      help = "`type alias Items(a) = ...` declares it",
                                      span = {1, 25, _}}]},
                 check("type alias Items = List(a)\n")),
    ?assertMatch({error, [#diagnostic{message = "the equality mark is written in a foreign"
                                                " function's parameters alone",
                                      span = {1, 23, _}}]},
                 check("type alias P(a) = Map(a=, Int)\n")).

%% report §3.12, §11.5: an error in an expansion that the body shows is
%% reported in the body, and a use of the alias draws no error of its own
alias_failed_body_test() ->
    ?assertMatch({error, [#diagnostic{message = "unknown type Nope", span = {2, 23, _}}]},
                 check("type alias Pair(a) = #(a, a)\n"
                       "type alias Bad = Pair(Nope)\n"
                       "fn f(x : Bad) : Bad = x\n"
                       "fn g(y : Bad) : Int = 1\n")).

%% A type whose field `check` has an unknown type (report §11.5).
-define(KIND, "type Kind = Kind(name : String, check : (Int) -> Optional(String))\n").

%% report §11.5: a field whose type has an error is left open, and its type
%% keeps its constructors and their fields, so that a use is checked
%% against the declaration and draws no error of its own from that field:
%% the field's error stands alone, and a mistake at a use is named truly. A
%% regression test: the type lost its constructors and fields, and each
%% use was refused as `Kind has no field name` or `unknown constructor Kind`
field_with_an_error_keeps_its_type_test() ->
    ?assertMatch({error, [#diagnostic{message = "unknown type Optional", span = {1, 50, _}}]},
                 check(?KIND
                       ++ "fn named(kind : Kind) : String = kind.name\n"
                          "export fn main() : Unit ="
                          " Io.println(named(Kind(name = \"int8\", check = fn(_) = None)))\n")),
    ?assertEqual(["unknown type Optional", "Kind has no field nmae"],
                 refusals(?KIND ++ "fn named(kind : Kind) : String = kind.nmae\n")),
    ?assertEqual(["unknown type Optional", "the field name: expected String, found Int"],
                 refusals(?KIND ++ "fn made() : Kind = Kind(name = 5, check = fn(_) = None)\n")).

%% report §11.5, §5.6, §5.9: a constructor whose field is left open is
%% matched, named in a `let` and updated as declared, the open field
%% matching any pattern and reached by any path, and each use's open field
%% its own; a mistake in another field is named truly
field_left_open_at_its_uses_test() ->
    ?assertEqual(["unknown type Optional"],
                 refusals(?KIND
                          ++ "fn a(kind : Kind) : String = match kind { Kind(name = n, check = _)"
                             " -> n }\n"
                             "fn b(kind : Kind) : Int = { let Kind(check = c) = kind; c(1) }\n"
                             "fn c(kind : Kind) : Int ="
                             " match kind { Kind(check = 5) -> 1 | _ -> 2 }\n"
                             "fn d() : Kind = Kind(name = \"d\", check = 5)\n"
                             "fn e() : Kind = Kind(name = \"e\", check = \"s\")\n"
                             "fn f(kind : Kind) : Kind = Kind(..kind, check.limit = 1)\n"
                             "fn g(kind : Kind) : Int = kind.check(1).size + 1\n")),
    ?assertEqual(["unknown type Optional", "the field name: expected String, found Int"],
                 refusals(?KIND ++ "fn a(kind : Kind) : Int = match kind { Kind(name = 3) -> 1"
                                   " | _ -> 2 }\n")).

%% report §11.5, §5.9: of a type of two constructors, the one whose field is
%% left open keeps it, and the other its own: a field one constructor lacks
%% is named so, and a `match` that leaves one out is not exhaustive
field_left_open_in_one_constructor_test() ->
    Shape = "type Shape = Dot(name : String) | Circle(name : String, radius : Nope)\n",
    ?assertEqual(["unknown type Nope"],
                 refusals(Shape ++ "fn a(s : Shape) : String = s.name\n"
                                   "fn b(s : Shape) : Int = match s { Dot(name = _) -> 0"
                                   " | Circle(radius = r) -> r }\n"
                                   "fn c() : Shape = Circle(name = \"c\", radius = 2.5)\n")),
    ?assertEqual(["unknown type Nope",
                  "not every constructor of Shape has the field radius: Dot has none",
                  "match on Shape is not exhaustive; missing Circle()"],
                 refusals(Shape ++ "fn a(s : Shape) = s.radius\n"
                                   "fn b(s : Shape) : Int = match s { Dot(name = _) -> 0 }\n")).

%% report §11.5, §4.7: a field is left open by each error its type can
%% have: another number of arguments than a type takes, a type another
%% module keeps private, the equality mark, a type variable that is no
%% parameter, and a positional field's
field_errors_leave_it_open_test() ->
    Uses = "fn a(kind : Kind) : String = kind.name\n"
           "fn b() : Kind = Kind(name = \"b\", check = 1)\n"
           "fn c() : Kind = Kind(name = \"c\", check = \"s\")\n",
    ?assertEqual(["List takes 1 type argument, not 2"],
                 refusals("type Kind = Kind(name : String, check : List(Int, Int))\n" ++ Uses)),
    ?assertEqual(["the equality mark is written in a foreign function's parameters alone"],
                 refusals("type Kind = Kind(name : String, check : Map(k=, Int))\n" ++ Uses)),
    ?assertEqual(["type variable b is not a parameter of Kind"],
                 refusals("type Kind = Kind(name : String, check : b)\n" ++ Uses)),
    ?assertEqual(["unknown type Nope"],
                 refusals("type W = W(Nope)\n"
                          "fn a(w : W) : Int = match w { W(n) -> n }\n"
                          "fn b() : List(W) = List.map([1, 2], W)\n")),
    {ok, _, Interface, _} =
        ern_typecheck:check_string(['Plain'],
                                   "type Msg = Add(Int)\n"
                                   "export fn count(total : Int) : Unit receiving Msg =\n"
                                   "    receive { Add(amount) -> count(total + amount) }\n"),
    {ok, Private} = ern_parser:parse_string("type Kind = Kind(name : String, check : Plain.Msg)\n"
                                            ++ Uses),
    ?assertMatch({error, [#diagnostic{message = "Plain.Msg is a type Plain keeps private"}]},
                 ern_typecheck:check(['M'], Private, [Interface])).

%% report §3.12, §11.5: a field that names an alias whose declaration has
%% an error is left open, each use its own. A regression test: the uses
%% shared one type, and a use at another type than the first was refused
field_naming_a_failed_alias_test() ->
    ?assertEqual(["unknown type Nope"],
                 refusals("type alias Bad = List(Nope)\n"
                          "type Kind = Kind(name : String, check : Bad)\n"
                          "fn b() : Kind = Kind(name = \"b\", check = 1)\n"
                          "fn c() : Kind = Kind(name = \"c\", check = \"s\")\n")).

%% report §11.5, §3.5, §4.4, §3.9: a type whose field is left open has its
%% error once: its derivation is skipped, as is the check of its recursive
%% group, and the module's other errors stand
field_left_open_reported_once_test() ->
    Uses = "fn b(x : Kind) : String = x.name\n"
           "fn c() : Int = \"c\"\n",
    Found = ["unknown type Nope",
             "the body does not have the declared result type: expected Int, found String"],
    ?assertEqual(Found, refusals("type Kind = Kind(name : String, check : Nope) derives compare\n"
                                 "fn a(x : Kind, y : Kind) : Bool = x < y\n" ++ Uses)),
    ?assertEqual(Found, refusals("export abstract type Kind = Kind(name : String, check : Nope)"
                                 " derives equality\n"
                                 "fn a(x : Kind, y : Kind) : Bool = x == y\n" ++ Uses)),
    ?assertEqual(["unknown type Nope"],
                 refusals("type Tree = Node(children : List(Tree), bad : Nope)\n"
                          "fn f(tree : Tree) : Int = List.size(tree.children)\n")).

%% report §11.5, §3.5: a field declared twice in a constructor is a name
%% declared twice, which ends the module's check and is reported alone, at
%% the second, the first labeled. A regression test: it was reported with
%% the uses of its type, refused as `T has no field x` and `unknown
%% constructor A`
field_declared_twice_reported_alone_test() ->
    ?assertMatch({error, [#diagnostic{message = "field x is declared twice", span = {1, 21, _},
                                      labels = [{{1, 12, _}, "first declared here"}]}]},
                 check("type T = A(x : Int, x : Int)\n"
                       "fn f(t : T) : Int = t.x\n"
                       "fn g() : T = A(x = 1)\n")).

%% report §11.5: a parameterized type whose field is left open keeps its
%% parameters in the fields that hold them
field_left_open_in_a_parameterized_type_test() ->
    Box = "type Box(a) = Box(item : a, check : (a) -> Optional(a))\n",
    ?assertEqual(["unknown type Optional"],
                 refusals(Box ++ "fn a(box : Box(Int)) : Int = box.item\n"
                                 "fn b() : Box(String) ="
                                 " Box(item = \"s\", check = fn(_) = None)\n")),
    ?assertEqual(["unknown type Optional",
                  "the body does not have the declared result type: expected Box(String), found"
                  " Box(Int)"],
                 refusals(Box ++ "fn b() : Box(String) = Box(item = 1, check = fn(_) = None)\n")).

%% report §3.12, §11.5: an alias written with another number of arguments
%% than it has parameters is refused at its name
alias_arity_test() ->
    ?assertMatch({error, [#diagnostic{message = "Pair takes 1 type argument, not 0",
                                      span = {2, 10, {2, 14}}}]},
                 check("type alias Pair(a) = #(a, a)\nfn f(x : Pair) : Int = 1\n")),
    ?assertEqual("Pair takes 1 type argument, not 2",
                 refusal("type alias Pair(a) = #(a, a)\nfn f(x : Pair(Int, Int)) : Int = 1\n")).

%% report §3.12, §4.4, §11.5: `abstract` on an alias is refused at the
%% word, its help writing the type that hides what it holds, exported
%% whether the alias is or not, and at the prompt without `export`;
%% `derives` after an alias's body is refused by the parser
%% (ern_parser_tests). A regression test: the help for an alias the module
%% keeps private wrote no `export`, and the type it wrote was refused as an
%% abstract type that hides its constructors from no module
abstract_alias_test() ->
    Refused = "Mat3 is an alias, which has no constructor for `abstract` to hide",
    Help = "a type that hides what it holds has a constructor,"
           " `export abstract type Mat3 = Mat3(...)`",
    ?assertMatch({error, [#diagnostic{message = Refused, help = Help, span = {1, 8, {1, 16}}}]},
                 check("export abstract type alias Mat3 = Int\n")),
    ?assertMatch({error, [#diagnostic{message = Refused, help = Help, span = {1, 1, {1, 9}}}]},
                 check("abstract type alias Mat3 = Int\n")),
    ?assertMatch({error, [#diagnostic{message = Refused,
                                      help = "a type that hides what it holds has a constructor,"
                                             " `abstract type Mat3 = Mat3(...)`"}]},
                 ern_typecheck:check_string(['$Input1'], "abstract type alias Mat3 = Int\n")).

%% report §3.12, §4.5, §11.5: an alias has no member: one declared on it is
%% refused at its declared name, with the help that declares it on the type
%% where the expansion is a type the module declares, and with none
%% elsewhere
alias_member_test() ->
    ?assertMatch({error, [#diagnostic{message = "V is an alias, and takes no member",
                                      help = "declare it on the type, `fn Vec.+`",
                                      span = {3, 4, {3, 7}}}]},
                 check("type Vec = Vec(Int)\ntype alias V = Vec\n"
                       "fn V.+(a : V, b : V) : V = a\n")),
    ?assertMatch({error, [#diagnostic{message = "Pair is an alias, and takes no member",
                                      help = undefined}]},
                 check("type alias Pair(a) = #(a, a)\n"
                       "fn Pair.+(a : Pair(Int), b : Pair(Int)) : Pair(Int) = a\n")).

%% report §3.12, §11.5: an alias's name is no constructor: named as a value
%% or as a pattern it is an unknown constructor, with the help that names
%% its expansion
alias_is_no_constructor_test() ->
    Help = "Point is an alias of #(Int, Int), and has no constructor",
    ?assertEqual({"unknown constructor Point", Help},
                 refusal_and_help("type alias Point = #(Int, Int)\n"
                                  "fn f() : Int = { let _ = Point; 1 }\n")),
    ?assertEqual({"unknown constructor Point", Help},
                 refusal_and_help("type alias Point = #(Int, Int)\n"
                                  "fn f(x : Point) : Int = match x { Point(a) -> a }\n")).

%% report §3.1, §3.12: a constructor named as an alias is refused, with the
%% alias and the wrapper where what is written reads as the alias, and the
%% rename elsewhere, `an alias` for an alias
constructor_named_as_an_alias_test() ->
    ?assertEqual({"constructor P is named as the alias P",
                  "a name for P is written `type alias T = P`, and a new type that holds one"
                  " `type T = T(P)`"},
                 refusal_and_help("type alias P = Int\ntype T = P\n")),
    ?assertEqual({"constructor Down is named as the alias Down",
                  "rename the constructor; Down is an alias this module declares"},
                 refusal_and_help("type alias Down = Int\ntype T = Down(String)\n")),
    %% the help writes the type as written, the head's parameters among it
    ?assertEqual({"constructor List is named as the type List",
                  "a name for List(a) is written `type alias Names(a) = List(a)`, and a new type"
                  " that holds one `type Names(a) = Names(List(a))`"},
                 refusal_and_help("type Names(a) = List(a)\n")).

%% report §4.2, §11.5: an alias's name is a type's: one named `Prelude` is
%% refused, and an alias and a type of one name are declared twice; report
%% §4.3: an alias's parameters are distinct type variables
alias_names_test() ->
    ?assertEqual("Prelude names the prelude, and an alias may not take it",
                 refusal("type alias Prelude = Int\n")),
    ?assertEqual("type P is declared twice", refusal("type alias P = Int\ntype P = Q(Int)\n")),
    ?assertEqual("type variable a appears twice among the parameters of P",
                 refusal("type alias P(a, a) = #(a, a)\n")).

%% report §3.9, §3.12, §11.5: a type of a recursive group named at other
%% parameters through an alias is reported at the alias as written, and
%% labels the name in the alias's body
group_through_an_alias_test() ->
    {error, [#diagnostic{span = Span, help = Help, labels = Labels}]} =
        check("type Tree(a) = Leaf(a) | Node(Forest)\n"
              "type alias Forest = List(Tree(Int))\n"),
    ?assertEqual({{1, 31, {1, 37}}, "write `Tree(a)`"}, {Span, Help}),
    ?assertEqual([{{2, 26, {2, 35}}, "named here, in the body of Forest"}], Labels).

%% report §3.12, §11.5: where the `receiving` stands in an alias's
%% expansion, the label says that it is the alias's, and the help writes the
%% alias with the mailbox type after, and in parentheses where the alias is
%% the result of a function type the annotation writes
alias_receiving_label_test() ->
    Label = "the `receiving` is Handler's, and f receives nothing",
    {error, [#diagnostic{help = Whole, labels = [{_, WholeLabel}]}]} =
        check("type Msg = Go\n"
              "type alias Handler = (Int) -> Int receiving Msg\n"
              "fn f() : Handler = receive { Go -> fn(n : Int) = n }\n"),
    ?assertEqual({Label, "write `: Handler receiving Msg`"}, {WholeLabel, Whole}),
    {error, [#diagnostic{help = Within, labels = [{_, WithinLabel}]}]} =
        check("type Msg = Go\n"
              "type alias Handler = (Int) -> Int receiving Msg\n"
              "fn f() : (Bool) -> Handler ="
              " receive { Go -> fn(b : Bool) = fn(n : Int) = n }\n"),
    ?assertEqual({Label, "write f's mailbox type after its result type in parentheses,"
                         " `: ((Bool) -> Handler) receiving Msg`"},
                 {WithinLabel, Within}).

%% report §4.2, §3.12: a private alias may stand in an exported
%% declaration's type, in an exported type's fields and in an exported
%% alias's body, as its expansion; an exported alias whose body names a
%% private type is refused as an exported declaration's type is
private_alias_in_exports_test() ->
    ?assertEqual(ok, ok("type alias Row = List(Int)\n"
                        "export fn first(r : Row) : Int = 0\n"
                        "export type Grid = Grid(rows : List(Row))\n"
                        "export type alias Rows = List(Row)\n")),
    ?assertEqual({"Row is exported and its type names Cell, which this module keeps private",
                  "export Cell, or export it as `export abstract type Cell` so that its"
                  " constructors stay private"},
                 refusal_and_help("type Cell = Cell(Int)\nexport type alias Row = List(Cell)\n")).

%% report §11.1, §11.5, §4.2: the interface carries each exported alias, its
%% body with each alias it names expanded, and the names of the private
%% aliases and types and of the constructors of each private type it does
%% not carry, by which a dependent refuses them as private, with the help
%% that exports each; an exported alias is used as its expansion
private_alias_named_by_a_dependent_test() ->
    {ok, _, Interface, _} =
        ern_typecheck:check_string(['Plain'],
                                   "type alias Mat3 = List(Int)\n"
                                   "type alias Hidden = Int\n"
                                   "type Secret = Secret(Int)\n"
                                   "foreign type Handle\n"
                                   "export type alias Pair(a) = #(a, a)\n"
                                   "export type alias Rows = List(Pair(Mat3))\n"
                                   "export fn size(rows : Mat3) : Int = List.size(rows)\n"),
    #interface{aliases = #{['Plain', 'Rows'] := #alias_info{body = Rows}} = Aliases,
               private_names = PrivateNames} = Interface,
    ?assertEqual([['Plain', 'Pair'], ['Plain', 'Rows']], lists:sort(maps:keys(Aliases))),
    ?assertEqual({tcon, ['List'], [{ttuple, [{tcon, ['List'], [{tcon, ['Int'], []}]},
                                             {tcon, ['List'], [{tcon, ['Int'], []}]}]}]},
                 Rows),
    ?assertEqual(#{{type, ['Plain', 'Mat3']} => alias, {type, ['Plain', 'Hidden']} => alias,
                   {type, ['Plain', 'Secret']} => type, {type, ['Plain', 'Handle']} => foreign,
                   {constructor, ['Plain', 'Secret']} => ['Plain', 'Secret']},
                 PrivateNames),
    Against = fun(Text) -> refusal_and_help_against([Interface], Text) end,
    ?assertEqual({"Plain.Mat3 is an alias Plain keeps private",
                  "`export type alias Mat3` in Plain exports it"},
                 Against("fn f(m : Plain.Mat3) : Int = 1\n")),
    ?assertEqual({"Plain.Secret is a type Plain keeps private",
                  "`export type Secret` in Plain exports it"},
                 Against("fn f(s : Plain.Secret) : Int = 1\n")),
    %% report §11.5: a private foreign type's help writes `export foreign
    %% type`, carried by its name alone and carried whole alike, and so does
    %% the refusal of a field selected of a value of one
    ?assertEqual({"Plain.Handle is a type Plain keeps private",
                  "`export foreign type Handle` in Plain exports it"},
                 Against("fn f(h : Plain.Handle) : Int = 1\n")),
    {ok, _, Carrying, _} =
        ern_typecheck:check_string(['Plain'],
                                   "foreign type Handle\n"
                                   "export fn wait() : Unit receiving Handle ="
                                   " receive { _ -> Unit }\n"),
    ?assertMatch(#interface{private_types = #{['Plain', 'Handle'] := _}}, Carrying),
    ?assertEqual({"Plain.Handle is a type Plain keeps private",
                  "`export foreign type Handle` in Plain exports it"},
                 refusal_and_help_against([Carrying], "fn f(h : Plain.Handle) : Int = 1\n")),
    ?assertEqual({"Plain.Handle is a type Plain keeps private, and its fields are its module's"
                  " alone", "`export foreign type Handle` in Plain exports it"},
                 refusal_and_help_against([Carrying],
                                          "fn f() = { Plain.wait(); receive { h -> h.x } }\n")),
    ?assertEqual({"Plain.Secret is a constructor of Plain.Secret, a type Plain keeps private",
                  "`export type Secret` in Plain exports it"},
                 Against("fn f() : Int = { let _ = Plain.Secret(1); 1 }\n")),
    {ok, Declarations} = ern_parser:parse_string("export fn g(p : Plain.Pair(String)) :"
                                                 " Plain.Rows = []\n"),
    {ok, _, #interface{values = #{['M', g] := Scheme}}, Env} =
        ern_typecheck:check(['M'], Declarations, [Interface]),
    ?assertEqual("(#(String, String)) -> List(#(List(Int), List(Int)))",
                 ern_types:format_scheme(Scheme, ern_typecheck:type_state(Env))).
