%% The canonical form and the hash of report Appendix H and §8.7, held to
%% what the appendix states: what a hash covers, what it leaves out, and
%% the bytes it is taken of. Written with the appendix and before the code
%% that computes a hash; the expected forms and hashes are built here by
%% hand from the appendix's terms, never from the code under test.
-module(ern_canonical_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("checker/include/ern_types.hrl").
-include_lib("checker/include/ern_canonical.hrl").

%% The canonical module of Text as the module T, and its interface with its
%% definitions' hashes, as a dependent is compiled against it.
canonical(Text) ->
    canonical(['T'], Text, []).

canonical(Namespace, Text, Interfaces) ->
    {ok, Declarations} = ern_parser:parse_string(Text),
    {ok, Typed, Interface, Env} = ern_typecheck:check(Namespace, Declarations, Interfaces),
    Module = ern_canonical:module(Namespace, Typed, Env, false),
    {Module, ern_canonical:interface(Interface, Module)}.

definitions(Text) ->
    {#{definitions := Definitions}, _} = canonical(Text),
    Definitions.

%% The definition of Text named by the last segments of its qualified name.
definition(Text, Name) ->
    named(definitions(Text), Name).

named(Definitions, Name) ->
    Names = case Name of
                [_ | _] -> Name;
                _ -> [Name]
            end,
    [Definition] = [Definition || #definition{qualified_name = QualifiedName} = Definition
                                      <- Definitions,
                                  lists:suffix(Names, QualifiedName)],
    Definition.

hash(Text, Name) ->
    (definition(Text, Name))#definition.hash.

form(Text, Name) ->
    (definition(Text, Name))#definition.form.

%% The hash of a term as Appendix H takes it, written out here as the
%% appendix states it.
sha(Term) ->
    crypto:hash(sha256, term_to_binary(Term, [deterministic, {minor_version, 2}])).

applied(Name) ->
    {applied, {named, [Name]}, []}.

%% Every subterm of a form, for asking whether one stands in it.
holds(Part, Part) ->
    true;
holds(Part, Term) when is_tuple(Term) ->
    holds(Part, tuple_to_list(Term));
holds(Part, [Head | Tail]) ->
    holds(Part, Head) orelse holds(Part, Tail);
holds(_, _) ->
    false.

%%
%% The bytes
%%

%% report Appendix H: the bytes are the host's external term format with
%% atoms in UTF-8, each literal's encoding fixed: an integer the host's
%% small integer, a float the host's 64-bit float, a string its UTF-8 as a
%% binary and a character its code point. The bytes are written here from
%% the format's documentation, so a change of encoding fails this test.
literal_bytes_test() ->
    Literal = [104, 3, 119, 7, "literal"],
    ?assertEqual(iolist_to_binary([131, Literal, 119, 3, "int", 97, 42]),
                 ern_canonical:bytes({literal, int, 42})),
    ?assertEqual(iolist_to_binary([131, Literal, 119, 5, "float", 70, <<1.5:64/float>>]),
                 ern_canonical:bytes({literal, float, 1.5})),
    ?assertEqual(iolist_to_binary([131, Literal, 119, 6, "string", 109, <<3:32>>, "h", 195, 169]),
                 ern_canonical:bytes({literal, string, <<"hé"/utf8>>})),
    ?assertEqual(iolist_to_binary([131, Literal, 119, 4, "char", 97, 233]),
                 ern_canonical:bytes({literal, char, 233})).

%% report Appendix H, §8.7: a definition of each literal hashes to the value
%% written here, computed once from the appendix's term; a change of the
%% form, of the encoding or of the version changes it
literal_hashes_test() ->
    Expected = [{"fn f() : Int = 42",
                 "f4425c567e609de37ab01bafac0cc1796207410a90503bab22adfdb3b996e3e2"},
                {"fn f() : Float = 1.5",
                 "4719673ef772601e18e1182b2e8dfad084177e90c33b256ed15801185aa2a2ea"},
                {"fn f() : String = \"hé\"",
                 "164dda3b51be05c799955a77118f9decc6b3674adfc064301289a9bc2ec92884"},
                {"fn f() : Char = 'é'",
                 "0bf30c3e7f5d7fb84d090e43d6ba4b68699e19c2e8001564c3a479625172712b"}],
    [?assertEqual({Text, list_to_binary(Hex)},
                  {Text, binary:encode_hex(hash(Text, f), lowercase)})
     || {Text, Hex} <- Expected],
    ?assertEqual(5, ern_canonical:form_version()).

%% report Appendix H, §8.7: a type's definition, and a service's message type,
%% hash to the values written here, computed once from the appendix's
%% terms, as a literal's do, so that a change of a type's form, of its
%% encoding or of the version changes them; the form's version is part of
%% the floor, so a patch release moves none of them. Written after the code:
%% no type's hash was written out
type_hashes_test() ->
    Shape = "type Shape = Circle(Float) | Rect(w : Float, h : Float)",
    ?assertEqual(<<"b29560734f205c5ea5be1fd4c26bde6798277ea835e5432b3052a0224eaf76c0">>,
                 binary:encode_hex(hash(Shape, 'Shape'), lowercase)),
    {#{services := Services}, _} =
        canonical("let k : Peer.Service(Option(Int)) = Peer.service(\"k\")\n"),
    ?assertEqual(<<"b9362a1277cc4a5f2ee55b2d410f09b41d7df2fe31aa553f1543cd238fa7ac36">>,
                 binary:encode_hex(maps:get({tcon, ['Option'], [{tcon, ['Int'], []}]}, Services),
                                   lowercase)).

%% report Appendix H: the form of a top-level function, as the appendix
%% writes it: its qualified name, its scheme, its parameters, each its
%% pattern, and its body, a local by its number and an operator the
%% runtime applies holding its operand's type
function_form_test() ->
    Int = applied('Int'),
    Expected = {function, ['T', inc], {scheme, [], {arrow, [Int], none, Int}, []},
                [{local, 1}],
                {operator, '+', {var, {local, 1}, []}, {literal, int, 1}, {runtime, Int}}},
    ?assertEqual(Expected, form("fn inc(x : Int) : Int = x + 1", inc)),
    ?assertEqual(sha({ernest_form, 5, Expected}), hash("fn inc(x : Int) : Int = x + 1", inc)).

%% report Appendix H: a type's form, its qualified name, its arity, whether
%% it derives compare, the compare its module declares, none here, and its
%% constructors in declared order with their fields in declared order; one
%% that derives compare names the compare derived for it, with which it is
%% one group
type_form_test() ->
    Float = applied('Float'),
    Text = "type Shape = Circle(Float) | Rect(w : Float, h : Float)",
    Constructors = [{'Circle', {positional, Float}},
                    {'Rect', {named, [{w, Float}, {h, Float}]}}],
    Expected = {type, ['T', 'Shape'], 0, false, none, Constructors},
    ?assertEqual(Expected, form(Text, 'Shape')),
    ?assertEqual(sha({ernest_form, 5, Expected}), hash(Text, 'Shape')),
    Derived = Text ++ " derives compare",
    ?assertEqual({type, ['T', 'Shape'], 0, true, {in_group, 2}, Constructors},
                 form(Derived, 'Shape')),
    ?assertMatch(#definition{group = {_, 2}}, definition(Derived, 'Shape.compare')),
    %% the parameters are the variables 1 to its arity
    ?assertEqual({type, ['T', 'Pair'], 2, false, none,
                  [{'Pair', {positional, {tuple, [{variable, 1}, {variable, 2}]}}}]},
                 form("type Pair(a, b) = Pair(#(a, b))", 'Pair')).

%% report Appendix H, §3.5, §9.3: a type with no constructor holds the
%% empty list, and a type applied to its arguments names the type's
%% reference; the prelude's Never, a declared type, is named by its
%% qualified name, as a built-in type is, so a form that names it is the
%% one it was when Never was built in (mailbox_hash_test)
no_constructor_form_test() ->
    Text = "type Void(a, b)\nfn f(v : Void(Int, Never)) : Int = 1\n",
    Expected = {type, ['T', 'Void'], 2, false, none, []},
    ?assertEqual(Expected, form(Text, 'Void')),
    ?assertEqual(sha({ernest_form, 5, Expected}), hash(Text, 'Void')),
    ?assert(holds({applied, {hash, hash(Text, 'Void')}, [applied('Int'), applied('Never')]},
                  form(Text, f))).

%% report Appendix H, §3.5, §3.10: a derived compare is hashed as the
%% written one Appendix H states, its fields compared by the prelude's
%% `compare` at their types: the two forms are one term. A regression test,
%% written after the change; before it, a field was compared by a node of
%% the derived compare's own, which no written compare had
derived_compare_form_test() ->
    Type = "type Shape = Dot | Rect(w : Int, h : Int)",
    Written = Type ++ "\n"
              "fn Shape.compare(left : Shape, right : Shape) : Ordering =\n"
              "    match #(left, right) {\n"
              "        #(Dot, Dot) -> Equal\n"
              "      | #(Dot, _) -> Less\n"
              "      | #(_, Dot) -> Greater\n"
              "      | #(Rect(w = left1, h = left2), Rect(w = right1, h = right2)) ->\n"
              "            match compare(left1, right1) {\n"
              "                Equal -> compare(left2, right2)\n"
              "              | order -> order\n"
              "            }\n"
              "    }\n",
    ?assertEqual(form(Written, 'Shape.compare'),
                 form(Type ++ " derives compare", 'Shape.compare')).

%% report Appendix H, §8.7, §3.10: a type's hash covers the compare its
%% module declares for it, which gives its order, and no other member: a
%% type with a written compare and one without hash apart; a change to
%% compare's body alone changes the type's hash, the hash of a service at an
%% ordered set of it, and the hash of a function that names it, and a
%% change to its negate changes none; the type and its compare reference
%% each other, and are one group, its form naming the compare by its
%% position. Regression tests, written after the code
type_compare_test() ->
    Coin = fun(Order, Negation) ->
                   "type Coin = Coin(Int)\n"
                   "fn Coin.compare(a : Coin, b : Coin) : Ordering = " ++ Order ++ "\n"
                   "fn Coin.negate(c : Coin) : Coin = " ++ Negation ++ "\n"
                   "let set : Peer.Service(OrderedSet.Set(Coin)) = Peer.service(\"coins\")\n"
                   "fn worth(c : Coin) : Int = match c { Coin(n) -> n }\n"
           end,
    First = Coin("match #(a, b) { #(Coin(x), Coin(y)) -> compare(x, y) }",
                 "match c { Coin(n) -> Coin(-n) }"),
    Reversed = Coin("match #(a, b) { #(Coin(x), Coin(y)) -> compare(y, x) }",
                    "match c { Coin(n) -> Coin(-n) }"),
    Negated = Coin("match #(a, b) { #(Coin(x), Coin(y)) -> compare(x, y) }",
                   "match c { Coin(n) -> Coin(0 - n) }"),
    #definition{form = TypeForm, group = {Group, 1}} = definition(First, 'Coin'),
    #definition{group = {Group, 2}} = definition(First, 'Coin.compare'),
    ?assertMatch({type, ['T', 'Coin'], 0, false, {in_group, 2}, _}, TypeForm),
    ?assertNotEqual(hash("type Coin = Coin(Int)\n", 'Coin'), hash(First, 'Coin')),
    Service = fun(Text) ->
                      {#{services := Services}, _} = canonical(Text),
                      [Hash] = maps:values(Services),
                      Hash
              end,
    [?assertNotEqual(Measure(First), Measure(Reversed))
     || Measure <- [fun(Text) -> hash(Text, 'Coin') end, Service,
                    fun(Text) -> hash(Text, worth) end]],
    [?assertEqual(Measure(First), Measure(Negated))
     || Measure <- [fun(Text) -> hash(Text, 'Coin') end, Service,
                    fun(Text) -> hash(Text, worth) end]],
    ?assertNotEqual(hash(First, 'Coin.negate'), hash(Negated, 'Coin.negate')).

%% report Appendix H, §4.2, §11.5: a member's qualified name is its module's
%% namespace and its name as the unit lists it, its type's name and its own
%% joined by `.`, never collapsed, a prelude type's in its module too; a
%% value's is its module's namespace and its name, so that `compare` of the
%% module of the type's name is no member. A member prints as its type's
%% name and its own. Written with the qualified name
member_qualified_name_test() ->
    Members = [{['Net', 'Http', 'Request'], compare, ['Net', 'Http', 'Request.compare']},
               {['Main', 'Stack'], compare, ['Main', 'Stack.compare']},
               {['Int'], compare, ['Int', 'Int.compare']},
               {['Int'], '+', ['Int', 'Int.+']}],
    [?assertEqual({Type, Member, QualifiedName},
                  {Type, Member, ern_canonical:member_qualified(Type, Member)})
     || {Type, Member, QualifiedName} <- Members],
    [?assertEqual({Type, Member}, ern_canonical:member_of(QualifiedName))
     || {Type, Member, QualifiedName} <- Members],
    ?assertEqual(['Main', 'Stack.compare'], ern_canonical:qualified(['Main'], 'Stack', compare)),
    ?assertEqual(['Main', 'Stack', compare], ern_canonical:qualified(['Main', 'Stack'], undefined,
                                                                     compare)),
    ?assertEqual(none, ern_canonical:member_of(['Main', 'Stack', compare])),
    ?assertEqual(none, ern_canonical:member_of(['Int', compare])),
    ?assertEqual(["Int.compare", "Main.Stack.compare"],
                 [ern_namespace:text(ern_canonical:printed(QualifiedName))
                  || QualifiedName <- [['Int', 'Int.compare'], ['Main', 'Stack.compare']]]).

%% report Appendix H, §4.2, §8.7: a foreign member of a type and a foreign
%% `compare` of the module of the type's name, of one scheme, are two
%% definitions, each named by its own qualified name, so a function that
%% `compare` reaches the member in and one that calls `Main.Stack.compare`
%% hash apart. A regression test: the member's qualified name was the
%% value's, `['Main', 'Stack', compare]`, and the two references one
foreign_member_beside_module_value_test() ->
    {_, Main} = canonical(['Main'], "export type Stack = Stack(Int)\n"
                                    "export foreign fn Stack.compare(left : Stack, right : Stack)"
                                    " : Ordering = \"erlang:max/2\"\n", []),
    {_, Stack} = canonical(['Main', 'Stack'],
                           "export foreign fn compare(left : Main.Stack, right : Main.Stack)"
                           " : Ordering = \"erlang:max/2\"\n", [Main]),
    {#{definitions := Definitions}, _} =
        canonical(['User'], "fn byMember(a : Main.Stack, b : Main.Stack) : Ordering ="
                            " compare(a, b)\n"
                            "fn byValue(a : Main.Stack, b : Main.Stack) : Ordering ="
                            " Main.Stack.compare(a, b)\n", [Main, Stack]),
    #definition{form = MemberForm, hash = MemberHash} = named(Definitions, byMember),
    #definition{form = ValueForm, hash = ValueHash} = named(Definitions, byValue),
    StackType = {applied, {hash, maps:get(['Main', 'Stack'], ern_interface:identities(Main))},
                 []},
    Scheme = {scheme, [], {arrow, [StackType, StackType], none, applied('Ordering')}, []},
    ?assert(holds({foreign, ['Main', 'Stack.compare'], Scheme}, MemberForm)),
    ?assert(holds({foreign, ['Main', 'Stack', compare], Scheme}, ValueForm)),
    ?assertNot(holds({foreign, ['Main', 'Stack', compare], Scheme}, MemberForm)),
    ?assertNotEqual(MemberHash, ValueHash),
    ?assertEqual([foreign, foreign],
                 [maps:get(QualifiedName, ern_interface:identities(Interface))
                  || {QualifiedName, Interface} <- [{['Main', 'Stack.compare'], Main},
                                                    {['Main', 'Stack', compare], Stack}]]).

%% report Appendix H, §8.7: a mutually recursive group is hashed as one, its
%% forms in source order, a reference within it its position, and each
%% member's hash taken of the group's hash and its position
group_form_test() ->
    Int = applied('Int'),
    Bool = applied('Bool'),
    Text = "fn even(n : Int) : Bool = if n == 0 then true else odd(n - 1)\n"
           "fn odd(n : Int) : Bool = if n == 0 then false else even(n - 1)\n",
    Member = fun(Name, Answer, Other) ->
                 {function, ['T', Name], {scheme, [], {arrow, [Int], none, Bool}, []},
                  [{local, 1}],
                  {'if', {operator, '==', {var, {local, 1}, []}, {literal, int, 0}, runtime},
                   {literal, bool, Answer},
                   {call, {var, {in_group, Other}, []},
                    [{operator, '-', {var, {local, 1}, []}, {literal, int, 1}, {runtime, Int}}]}}}
             end,
    Even = Member(even, true, 2),
    Odd = Member(odd, false, 1),
    GroupHash = sha({ernest_form, 5, {group, [Even, Odd]}}),
    #definition{hash = EvenHash, form = EvenForm, group = EvenGroup} = definition(Text, even),
    #definition{hash = OddHash, form = OddForm, group = OddGroup} = definition(Text, odd),
    ?assertEqual({Even, Odd}, {EvenForm, OddForm}),
    ?assertEqual({GroupHash, 1}, EvenGroup),
    ?assertEqual({GroupHash, 2}, OddGroup),
    ?assertEqual(sha({ernest_member, 5, GroupHash, 1}), EvenHash),
    ?assertEqual(sha({ernest_member, 5, GroupHash, 2}), OddHash),
    %% a function that names itself alone is no group: itself is position 1
    #definition{form = Count, group = none} =
        definition("fn count(n : Int) : Int = if n == 0 then 0 else count(n - 1)", count),
    ?assert(holds({var, {in_group, 1}, []}, Count)).

%%
%% What a hash covers, and what it leaves out
%%

%% report §8.7, Appendix H: the same definition hashes the same across a
%% rebuild, though the checker numbers its variables otherwise when other
%% definitions come first
same_definition_same_hash_test() ->
    Text = "fn pick(xs : List(a), d : a) : a = match xs { x :: _ -> x | [] -> d }\n",
    Again = "type Other = Other(Int)\nfn first(x : a, y : b) : a = x\n" ++ Text,
    ?assertEqual(definitions(Text), definitions(Text)),
    ?assertEqual(hash(Text, pick), hash(Again, pick)),
    ?assertEqual(form(Text, pick), form(Again, pick)).

%% report Appendix H, §3.9: an annotation is no part of a form, since a
%% function's scheme and a binding's hold their types and a lambda, a `let`
%% and a `<-` the types the checker gave them: two sources that differ only
%% in an annotation that gives nothing the typed tree lacks are one
%% definition, a function's, a binding's, a local function's, a lambda's,
%% a `let`'s and a `<-`'s; and an annotation that gives a value another
%% type than it has without it gives another definition.
%%
%% Written with the change: the form held each annotation as written, so
%% `fn f(x : Int) : Int` and `fn f(x) : Int` were two hashes. The lambdas no
%% call fixes, whose effect variable an annotation fixes to none or nothing
%% fixes, a regression test written after the fix: the form wrote that
%% variable where the scheme held none; it does not cover a
%% lambda a block `let` binds that receives what its parameter's function
%% receives
annotation_left_out_test() ->
    Same = fun(Name, Annotated, Bare) ->
               ?assertEqual({Annotated, hash(Annotated, Name)}, {Annotated, hash(Bare, Name)})
           end,
    Same(f, "fn f(x : Int) : Int = x + 1", "fn f(x) : Int = x + 1"),
    Same(f, "fn f(x : Int) : Int = x + 1", "fn f(x) = x + 1"),
    Same(n, "let n : Int = 5", "let n = 5"),
    Same(g, "fn g(n : Int) : Int = { fn twice(x : Int) : Int = x * 2; twice(n) }",
         "fn g(n : Int) : Int = { fn twice(x : Int) = x * 2; twice(n) }"),
    Same(g, "fn g(xs : List(Int)) : List(Int) = List.map(xs, fn(x : Int) : Int = x + 1)",
         "fn g(xs : List(Int)) : List(Int) = List.map(xs, fn(x) = x + 1)"),
    Same(g, "fn g(x : Int) : Int = { let y : Int = x + 1; y * 2 }",
         "fn g(x : Int) : Int = { let y = x + 1; y * 2 }"),
    Same(g, "fn g(o : Option(Int)) : Option(Int) = { let v : Int <- o; Some(v + 1) }",
         "fn g(o : Option(Int)) : Option(Int) = { let v <- o; Some(v + 1) }"),
    Same(f, "let f : (Int) -> Int = fn(x : Int) = x + 1", "let f = fn(x : Int) = x + 1"),
    Same(g, "fn g(n : Int) : Int = { let h = fn(x : Int) : Int = x + 1; h(n) }",
         "fn g(n : Int) : Int = { let h = fn(x) = x + 1; h(n) }"),
    Same(make, "fn make() : () -> Unit = fn() = Io.println(\"k\")",
         "fn make() = fn() = Io.println(\"k\")"),
    Empty = fun(Element) ->
                "fn e() : Int = { let xs : List(" ++ Element ++ ") = []; List.size(xs) }"
            end,
    ?assert(holds({bind, {applied, {named, ['List']}, [applied('Int')]}, {list, []}, {local, 1}},
                  form(Empty("Int"), e))),
    ?assertNotEqual(hash(Empty("Int"), e), hash(Empty("String"), e)).

%% report Appendix H, §4.9: a function's requirement is its scheme's, its
%% members in the order its `needs` clause names them, the order its members
%% are taken in, so two clauses that name them in two orders are two
%% definitions. Written with the change that took the `needs` clause out of
%% the form: it stood there beside the scheme's requirement, which held the
%% same
requirement_in_scheme_test() ->
    Needs = fun(Members) -> "fn f(x : a, y : a) : Bool needs " ++ Members ++ " = x < y\n" end,
    {function, _, {scheme, _, _, [{1, compare}, {1, show}]}, _, _} =
        form(Needs("a.compare, a.show"), f),
    ?assertNotEqual(hash(Needs("a.compare, a.show"), f), hash(Needs("a.show, a.compare"), f)).

%% report Appendix H, §6.1: a lambda's form holds the type the checker gave
%% it, its mailbox type among it, so that a spawned lambda whose mailbox
%% type its annotation alone fixes, its body receiving nothing, keeps that
%% type: two that differ in it alone are two definitions, as the addresses
%% they answer are of two types. Written with the change
lambda_mailbox_type_test() ->
    Spawned = fun(Mailbox) ->
                  "fn s() : Unit = {\n"
                  "    let _ = spawn(fn() : Unit receiving " ++ Mailbox ++ " = Unit);\n"
                  "    Unit\n"
                  "}\n"
              end,
    Unit = applied('Unit'),
    ?assert(holds({lambda, [], {arrow, [], applied('Int'), Unit},
                   {construct, {constructor, {named, ['Unit']}, 1}, none}},
                  form(Spawned("Int"), s))),
    ?assertNotEqual(hash(Spawned("Int"), s), hash(Spawned("String"), s)).

%% report §8.7, Appendix H, §3.9: two bodies that differ only in local
%% names, annotation variables' names, layout or comments are one
%% definition; a local function's and a lambda's own annotation variable is
%% no part of the form, whose types are the checker's, so renaming it
%% changes nothing, whether a sibling names its own alike or not. The local
%% functions' and the lambdas' renamings are a regression test, written
%% after the fix: annotation variables were numbered by name across the
%% definition
local_names_and_layout_test() ->
    One = "fn swap(p : #(a, b)) : #(b, a) = { let #(x, y) = p; #(y, x) }\n",
    Two = "// swaps\nfn swap(pair : #(left, right))\n"
          "    : #(right, left) = {\n"
          "    let #(first, second) = pair; // the parts\n"
          "    #(second, first)\n"
          "}\n",
    ?assertEqual(hash(One, swap), hash(Two, swap)),
    Locals = fun(Second) ->
                     "fn f(n : Int) : Int = {\n"
                     "    fn p(x : c) : c = x;\n"
                     "    fn q(y : " ++ Second ++ ") : " ++ Second ++ " = y;\n"
                     "    q(p(n))\n"
                     "}\n"
             end,
    ?assertEqual(hash(Locals("c"), f), hash(Locals("d"), f)),
    Lambdas = fun(Second) ->
                      "fn f(n : Int) : Int = {\n"
                      "    let p = fn(x : c) : c = x;\n"
                      "    let q = fn(y : " ++ Second ++ ") : " ++ Second ++ " = y;\n"
                      "    q(p(n))\n"
                      "}\n"
              end,
    ?assertEqual(hash(Lambdas("c"), f), hash(Lambdas("d"), f)),
    %% a pattern names a constructor's fields in any order
    Shape = "type Shape = Rect(w : Int, h : Int)\n",
    ?assertEqual(hash(Shape ++ "fn area(s : Shape) : Int = match s { Rect(w = a, h = b) -> a * b }",
                      area),
                 hash(Shape ++ "fn area(s : Shape) : Int = match s { Rect(h = b, w = a) -> a * b }",
                      area)),
    %% where a name is bound decides its number, so shadowing differs from
    %% a second name
    ?assertNotEqual(hash("fn f(x : Int) : Int = { let y = x + 1; y }", f),
                    hash("fn f(x : Int) : Int = { let y = x + 1; x }", f)).

%% report §4.2, §8.7, Appendix H: a `use` is gone once the module's names
%% resolve, so a module that writes `Box.seal` under `use Lib.Box` has the
%% forms and the hashes of one that writes `Lib.Box.seal`, a type, a
%% constructor in an expression and in a pattern, and a fill alike
use_left_out_test() ->
    {_, Box} = canonical(['Lib', 'Box'],
                         "export type Key = Key(Int)\n"
                         "export fn seal(key : Key) : Int = match key {\n"
                         "    Key(n) -> n\n"
                         "}\n", []),
    Written = fun(Prefix) ->
                      "type Ops = Ops(seal : (" ++ Prefix ++ ".Key) -> Int)\n"
                      "fn f(key : " ++ Prefix ++ ".Key) : Int = match key {\n"
                      "    " ++ Prefix ++ ".Key(n) -> n + " ++ Prefix ++ ".seal("
                      ++ Prefix ++ ".Key(1))\n"
                      "}\n"
                      "fn g() : Ops = Ops(.." ++ Prefix ++ ")\n"
              end,
    {#{definitions := Whole}, _} = canonical(['User'], Written("Lib.Box"), [Box]),
    {#{definitions := Used}, _} = canonical(['User'], "use Lib.Box\n\n" ++ Written("Box"), [Box]),
    ?assertEqual([{QualifiedName, Form, Hash}
                  || #definition{qualified_name = QualifiedName, form = Form, hash = Hash}
                         <- Whole],
                 [{QualifiedName, Form, Hash}
                  || #definition{qualified_name = QualifiedName, form = Form, hash = Hash}
                         <- Used]),
    ?assertEqual(3, length(Whole)).

%% report Appendix H, §5.10: Appendix H has no term for parentheses, so a
%% pattern in parentheses hashes as the pattern inside, a parameter, a
%% `let`, a clause and their parts alike
parenthesized_pattern_hash_test() ->
    Head = "fn f(xs : List(Option(Int)), #(a, b) : #(Int, Int)) : Int =",
    ?assertEqual(hash(Head ++ " { let c = a; match xs { Some(v) :: _ -> v + b | _ -> c } }",
                      f),
                 hash("fn f((xs) : List(Option(Int)), (#((a), b)) : #(Int, Int)) : Int ="
                      " { let (c) = a; match xs { ((Some(v))) :: (_) -> v + b | (_) -> c } }",
                      f)).

%% report Appendix H, §2.5: an interpolation is the `<>` chain the checker
%% makes of it, joined left to right, each text run a string literal and
%% each hole its value, or the call of its type's `toString` on it, so a
%% definition that writes the chain hashes as the one that writes the
%% interpolation; a hole first and last, two side by side and one of each
%% type among them
interpolation_is_its_chain_test() ->
    ?assertEqual(hash("fn f(count : Int) : String = \"count is \" <> Int.toString(count)\n", f),
                 hash("fn f(count : Int) : String = \"count is \\{count}\"\n", f)),
    Params = "(s : String, c : Char, n : Int, x : Float, b : Bool, p : Path) : String",
    Chain = "fn f" ++ Params ++ " =\n"
            "    s <> Char.toString(c) <> \" \" <> Int.toString(n) <> Float.toString(x)"
            " <> \"\\n\" <> Bool.toString(b) <> \"/\" <> Path.toString(p)\n",
    Holes = "fn f" ++ Params ++ " = \"\\{s}\\{c} \\{n}\\{x}\\n\\{b}/\\{p}\"\n",
    ?assertEqual(hash(Chain, f), hash(Holes, f)),
    %% the chain is left to right, so another grouping is another definition
    ?assertNotEqual(hash("fn f(a : String, b : String) : String = \"<\" <> (a <> b)\n", f),
                    hash("fn f(a : String, b : String) : String = \"<\\{a}\\{b}\"\n", f)).

%% report §2.5, §4.2, Appendix H: in its type's own module a hole is the
%% call of the module's own `toString`, so it hashes as the chain the module
%% writes, which names it unqualified
own_module_hole_is_its_chain_test() ->
    ToString = "export foreign fn toString(int : Int) : String = \"erlang:integer_to_binary/1\"\n",
    Hash = fun(Body) ->
                   {#{definitions := Definitions}, _} =
                       canonical(['Int'], ToString ++ "fn f(n : Int) : String = " ++ Body, []),
                   (named(Definitions, f))#definition.hash
           end,
    ?assertEqual(Hash("\"n is \" <> toString(n)\n"), Hash("\"n is \\{n}\"\n")).

%% report §8.7, Appendix H: a top-level function's qualified name is in its
%% hash, so a renamed function is another definition, and so are its
%% dependents, since a reference is the hash of what it names
renamed_function_test() ->
    Before = "fn f(x : Int) : Int = x + 1\nfn caller() : Int = f(2)\n",
    After = "fn g(x : Int) : Int = x + 1\nfn caller() : Int = g(2)\n",
    ?assertNotEqual(hash(Before, f), hash(After, g)),
    ?assertNotEqual(hash(Before, caller), hash(After, caller)),
    ?assert(holds({var, {hash, hash(Before, f)}, []}, form(Before, caller))),
    %% and its module's name, which is in its qualified name
    {#{definitions := InA}, _} = canonical(['A'], "fn f(x : Int) : Int = x + 1", []),
    {#{definitions := InB}, _} = canonical(['B'], "fn f(x : Int) : Int = x + 1", []),
    ?assertNotEqual((named(InA, f))#definition.hash, (named(InB, f))#definition.hash).

%% report §8.7, Appendix H: a renamed constructor changes its type's hash,
%% and so its users'
renamed_constructor_test() ->
    Before = "type T = A | B\nfn use() : T = A\n",
    After = "type T = C | B\nfn use() : T = C\n",
    ?assertNotEqual(hash(Before, 'T'), hash(After, 'T')),
    ?assertNotEqual(hash(Before, use), hash(After, use)),
    ?assert(holds({construct, {constructor, {hash, hash(Before, 'T')}, 1}, none},
                  form(Before, use))),
    %% a renamed field does too
    ?assertNotEqual(hash("type P = P(x : Int)", 'P'), hash("type P = P(y : Int)", 'P')).

%% report §8.7: a type's hash covers its qualified name, so a renamed type
%% is another type, and its users change with it
renamed_type_test() ->
    ?assertNotEqual(hash("type T = A(Int)", 'T'), hash("type U = A(Int)", 'U')),
    ?assertNotEqual(hash("type T = A(Int)\nfn mk() : T = A(1)", mk),
                    hash("type U = A(Int)\nfn mk() : U = A(1)", mk)),
    %% and its module's name, which is in its qualified name
    {#{definitions := InT}, _} = canonical(['T'], "type T = A(Int)", []),
    {#{definitions := InU}, _} = canonical(['U'], "type T = A(Int)", []),
    ?assertNotEqual((named(InT, 'T'))#definition.hash, (named(InU, 'T'))#definition.hash).

%% report Appendix H, §11.2: a type a shell session declares holds its
%% qualified name under the session's one namespace whatever input declares
%% it, so that one declaration at two inputs is one type, its service's hash
%% one; the checker's namespace, the input's, stays in the type's record.
%% So does every name the session declares that a form writes: a
%% function's own, what a `let` at the prompt bound, whatever holder holds
%% it, and a foreign function an input declares, so that a function over
%% them typed at two counts is one definition with one reach. A regression
%% test, written after the fix: the form held the input's namespace, and
%% then a binding's and a foreign function's held their own; the
%% function's own name written with the change that put it in the form
session_namespace_test() ->
    Text = "type Msg = A(Int)\nlet k : Peer.Service(Msg) = Peer.service(\"k\")\n"
           "foreign fn now() : Int = \"erlang:system_time/0\"\n"
           "fn later() : Int = now() + x\n",
    Session = ['$Session'],
    Canonical = fun(Namespace, Holder) ->
                    {ok, Declarations} = ern_parser:parse_string(Text),
                    X = Holder ++ [x],
                    Bound = #interface{namespace = Holder,
                                       values = #{X => #scheme{type = {tcon, ['Int'], []}}},
                                       lets = [X],
                                       back_end = #{X => #back_end{identity = <<7:256>>}}},
                    {ok, Typed, _, Env} = ern_typecheck:check(Namespace, Declarations, [Bound],
                                                              #{values => #{x => X}},
                                                              ern_typecheck:prelude_env()),
                    ern_canonical:module(Namespace, Typed, Env, false, Session)
                end,
    #{definitions := First, services := FirstServices, reaches := FirstReaches} =
        Canonical(['$Input1'], ['$Bindings1']),
    #{definitions := Third, services := ThirdServices} = Canonical(['$Input3'], ['$Bindings4']),
    ?assertEqual({type, ['$Session', 'Msg'], 0, false, none,
                  [{'A', {positional, applied('Int')}}]},
                 (named(First, 'Msg'))#definition.form),
    ?assertEqual(['$Input1', 'Msg'], (named(First, 'Msg'))#definition.qualified_name),
    ?assertEqual((named(First, 'Msg'))#definition.hash, (named(Third, 'Msg'))#definition.hash),
    ?assertEqual(maps:get({tcon, ['$Input1', 'Msg'], []}, FirstServices),
                 maps:get({tcon, ['$Input3', 'Msg'], []}, ThirdServices)),
    #definition{hash = Later, form = LaterForm} = named(First, later),
    ?assertEqual(Later, (named(Third, later))#definition.hash),
    ?assertEqual(['$Session', later], element(2, LaterForm)),
    ?assert(holds({var, {binding, ['$Session', x], <<7:256>>}, []}, LaterForm)),
    ?assertNot(holds('$Input1', LaterForm)),
    ?assertNot(holds('$Bindings1', LaterForm)),
    ?assertEqual({[{['$Session', x], <<7:256>>}], [['$Session', now]]},
                 maps:get(['$Input1', later], FirstReaches)).

%% report Appendix H, §4.4: derives compare is in a type's hash; whether a
%% type is exported or abstract, and whether it derives equality, is not,
%% and a `show` of it from another module
%% holds the view its site has: two builds that differ only in whether the
%% type is abstract hold one type and two functions that show it, which
%% print `<abstract>` and the representation. The last a regression test,
%% written after the fix: the form held the shown type alone, and the two
%% functions one hash
type_flags_test() ->
    Plain = hash("type T = A(Int)", 'T'),
    ?assertNotEqual(Plain, hash("type T = A(Int) derives compare", 'T')),
    ?assertEqual(Plain, hash("export type T = A(Int)", 'T')),
    ?assertEqual(Plain, hash("export abstract type T = A(Int)", 'T')),
    ?assertEqual(Plain, hash("export abstract type T = A(Int) derives equality", 'T')),
    Built = fun(Declared) ->
                {#{definitions := InA}, Interface} =
                    canonical(['A'], Declared ++ " T = A(Int)\nexport fn make() : T = A(1)\n", []),
                {#{definitions := InMain}, _} =
                    canonical(['Main'], "fn f() : String = Io.show(A.make())\n", [Interface]),
                {(named(InA, 'T'))#definition.hash, (named(InMain, f))#definition.hash}
            end,
    {OpenType, OpenShown} = Built("export type"),
    {AbstractType, AbstractShown} = Built("export abstract type"),
    ?assertEqual(OpenType, AbstractType),
    ?assertNotEqual(OpenShown, AbstractShown).

%% report §8.7, Appendix H: moving a definition within a mutually recursive
%% group changes the group's hash, and so every member's
moved_in_group_test() ->
    Even = "fn even(n : Int) : Bool = if n == 0 then true else odd(n - 1)\n",
    Odd = "fn odd(n : Int) : Bool = if n == 0 then false else even(n - 1)\n",
    #definition{hash = EvenHash, group = {GroupHash, 1}} = definition(Even ++ Odd, even),
    #definition{hash = MovedHash, group = {MovedGroupHash, 2}} = definition(Odd ++ Even, even),
    ?assertNotEqual(GroupHash, MovedGroupHash),
    ?assertNotEqual(EvenHash, MovedHash),
    ?assertNotEqual(hash(Even ++ Odd, odd), hash(Odd ++ Even, odd)).

%% report §8.7, Appendix H: a changed literal changes the hash
changed_literal_test() ->
    ?assertNotEqual(hash("fn f() : Int = 1", f), hash("fn f() : Int = 2", f)),
    ?assertNotEqual(hash("fn f() : String = \"a\"", f), hash("fn f() : String = \"b\"", f)),
    %% a character is not the integer of its code point
    ?assertNotEqual(form("fn f() : Char = 'a'", f), form("fn f() : Int = 97", f)).

%% report §8.7: two hashes for one definition and one hash for two are what
%% the hash guards against: one body under two names is two definitions,
%% in one module and in two (Appendix H), and two bodies are two; one
%% function of one module built beside others is one hash; and one body
%% that shows a value of an abstract type in the type's module, which
%% prints its representation, and outside it, which prints `<abstract>`,
%% holds the view its site has (Appendix H, E.1). The last a regression
%% test, written after the fix: the form held the shown type alone, and
%% the two one hash; the names written with the change that put a
%% function's qualified name in its form, where one body under two names
%% was one hash
one_hash_for_one_definition_test() ->
    Text = "fn f() : Int = 1\nfn g() : Int = 1\nfn h() : Int = 2\n",
    ?assertNotEqual(hash(Text, f), hash(Text, g)),
    ?assertNotEqual(hash(Text, f), hash(Text, h)),
    {#{definitions := InA}, _} = canonical(['A'], "fn f() : Int = 1", []),
    {#{definitions := InB}, _} = canonical(['B'], "fn other() : Int = 1", []),
    {#{definitions := Again}, _} = canonical(['A'], "fn g() : Int = 2\nfn f() : Int = 1", []),
    ?assertNotEqual((named(InA, f))#definition.hash, (named(InB, other))#definition.hash),
    ?assertEqual((named(InA, f))#definition.hash, (named(Again, f))#definition.hash),
    {#{definitions := Shown}, Interface} =
        canonical(['A'], "export abstract type T = T(Int)\n"
                         "export fn shown(x : T) : String = Io.show(x)\n", []),
    {#{definitions := ShownInMain}, _} =
        canonical(['Main'], "fn shown(x : A.T) : String = Io.show(x)\n", [Interface]),
    #definition{hash = InTypeModule, form = Form} = named(Shown, shown),
    #definition{hash = InMain, form = MainForm} = named(ShownInMain, shown),
    ?assertNotEqual(InTypeModule, InMain),
    TypeReference = {hash, (named(Shown, 'T'))#definition.hash},
    ?assert(holds({shown, {applied, TypeReference, []}, []}, Form)),
    ?assert(holds({shown, {applied, TypeReference, []}, [TypeReference]}, MainForm)),
    %% a type variable's name is no part of it; which variables are one is
    ?assertEqual(hash("fn k(x : a, y : b) : a = x", k), hash("fn k(p : t, q : u) : t = p", k)),
    ?assertNotEqual(hash("fn k(x : a, y : b) : a = x", k), hash("fn k(x : a, y : a) : a = x", k)).

%% report §8.7: a binding's identity is its qualified name with its hash, so
%% two bindings with one initializer have one hash and are two things, and
%% a function that names one names the binding
binding_identity_test() ->
    Text = "let a : Int = 5\nlet b : Int = 5\nfn useA() : Int = a\nfn useB() : Int = b\n",
    #definition{qualified_name = ['T', a], kind = binding, hash = Hash} = definition(Text, a),
    #definition{qualified_name = ['T', b], kind = binding, hash = Hash} = definition(Text, b),
    ?assertEqual({var, {binding, ['T', a], Hash}, []},
                 element(5, form(Text, useA))),
    ?assertNotEqual(hash(Text, useA), hash(Text, useB)).

%% report §8.7, Appendix H: a lambda's or a local function's identity is its
%% enclosing definition's hash and its position, counted in the order the
%% walk meets them
lambda_identity_test() ->
    Text = "fn both(xs : List(Int)) : List(Int) = {\n"
           "    fn twice(x : Int) : Int = x * 2;\n"
           "    List.map(List.map(xs, fn(x) = x + 1), fn(x) = twice(x))\n"
           "}\n",
    #definition{hash = Hash, form = Form} = definition(Text, both),
    Functions = ern_canonical:lambdas(Hash, Form),
    ?assertEqual([{Hash, 1}, {Hash, 2}, {Hash, 3}], [Identity || {Identity, _} <- Functions]),
    [{_, {function, _, _, _}}, {_, {lambda, _, _, Inner}}, {_, {lambda, _, _, _}}] = Functions,
    %% xs is 1, twice 2 as the block begins, twice's x 3 and the lambda's x 4
    ?assertEqual({operator, '+', {var, {local, 4}, []}, {literal, int, 1},
                  {runtime, applied('Int')}},
                 Inner),
    %% the same lambda in another definition is another lambda
    Other = Text ++ "fn other(xs : List(Int)) : List(Int) = List.map(xs, fn(x) = x + 1)\n",
    #definition{hash = OtherHash, form = OtherForm} = definition(Other, other),
    ?assertEqual([{OtherHash, 1}],
                 [Identity || {Identity, _} <- ern_canonical:lambdas(OtherHash, OtherForm)]),
    ?assertNotEqual(Hash, OtherHash).

%% report §8.7, Appendix H: a module's definitions are grouped, and a
%% form's lambdas and what it references by hash found, in time that grows
%% with the forms and not with their square: of a module of Count
%% functions and one whose body is a chain of `+` of a call of each and of
%% a lambda called, of 1,000 and of 4,000, the words the host allocates
%% making the module's canonical form, finding the chain's lambdas and
%% gathering what its form references are each under eight times as many
%% at four times the functions. A regression test: each walk joined what a
%% node's parts gave by copying what those before it had, so the work grew
%% about N times.
walks_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      Over = [{Walk, One, Four}
                              || {{Walk, One}, {Walk, Four}}
                                     <- lists:zip(walks_allocated(1000), walks_allocated(4000)),
                                 Four >= 8 * One],
                      ?assertEqual([], Over)
                  end}.

%% The words allocated making the canonical module of Count functions and
%% a chain of a call of each and a lambda called, finding the chain's
%% lambdas, and gathering what its form references by hash.
walks_allocated(Count) ->
    Indexes = [integer_to_list(Index) || Index <- lists:seq(1, Count)],
    Text = [[["fn g", Index, "(n : Int) : Int =\n    n\n\n"] || Index <- Indexes],
            "fn f(n : Int) : Int =\n    0",
            [["\n        + g", Index, "(n)\n        + (fn(x : Int) : Int = x)(n)"]
             || Index <- Indexes], "\n"],
    {ok, Declarations} = ern_parser:parse_string(Text),
    {ok, Typed, _, Env} = ern_typecheck:check(['T'], Declarations, []),
    Module = ern_helpers:allocated(fun() -> ern_canonical:module(['T'], Typed, Env, false) end),
    #{definitions := Definitions} = ern_canonical:module(['T'], Typed, Env, false),
    #definition{hash = Hash, form = Form} = named(Definitions, f),
    Lambdas = ern_helpers:allocated(fun() ->
                                        ?assertEqual(Count,
                                                     length(ern_canonical:lambdas(Hash, Form)))
                                    end),
    References = ern_helpers:allocated(fun() ->
                                           ?assertEqual(Count,
                                                        length(ern_canonical:references([Form])))
                                       end),
    [{module, Module}, {lambdas, Lambdas}, {references, References}].

%% report §8.7, Appendix H: a definition of the standard library or the
%% prelude is referenced by its qualified name
standard_library_by_name_test() ->
    Text = "fn inc(xs : List(Int)) : List(Int) = List.map(xs, fn(x) = x + 1)\n"
           "fn first(xs : List(Int)) : Option(Int) = List.get(xs, 0)\n",
    ?assert(holds({var, {named, ['List', map]}, []}, form(Text, inc))),
    ?assert(holds({applied, {named, ['Option']}, [applied('Int')]}, form(Text, first))),
    ?assert(holds({var, {named, [self]}, []},
                  form("fn me() : Address(Never) receiving Never = self()", me))).

%% report §8.7, Appendix H: a reference to another module's definition is
%% its hash, which the module's interface holds; a change to its body
%% changes the dependent's hash, and so does renaming it, a top-level
%% function's qualified name being in its form
other_module_test() ->
    Dependent = fun(Body, Name) ->
                    {_, Interface} = canonical(['A'], "export fn " ++ Name ++ "() : Int = "
                                                          ++ Body, []),
                    {#{definitions := Definitions, references := References}, _} =
                        canonical(['B'], "fn caller() : Int = A." ++ Name ++ "() + 1",
                                  [Interface]),
                    {(named(Definitions, caller))#definition.hash, References,
                     maps:get(['A', list_to_atom(Name)], ern_interface:identities(Interface))}
                end,
    {Hash, [{['A', f], FHash}], FHash} = Dependent("1", "f"),
    {Renamed, _, _} = Dependent("1", "g"),
    ?assertNotEqual(Hash, Renamed),
    {Changed, _, _} = Dependent("2", "f"),
    ?assertNotEqual(Hash, Changed).

%% report §8.7, Appendix H: a foreign function has no hash and is named by
%% its qualified name and its scheme; a foreign type by its qualified name;
%% the interface marks both
foreign_test() ->
    Text = "foreign type Handle\n"
           "foreign fn now() : Int = \"erlang:monotonic_time/0\"\n"
           "fn later() : Int = now() + 1\n",
    {#{definitions := Definitions}, Interface} = canonical(Text),
    ?assertEqual([later], [lists:last(QualifiedName)
                           || #definition{qualified_name = QualifiedName} <- Definitions]),
    Int = applied('Int'),
    ?assert(holds({var, {foreign, ['T', now], {scheme, [], {arrow, [], none, Int}, []}}, []},
                  form(Text, later))),
    ?assertEqual(foreign, maps:get(['T', now], ern_interface:identities(Interface))),
    ?assertEqual(foreign, maps:get(['T', 'Handle'], ern_interface:identities(Interface))),
    ?assertEqual(hash(Text, later), maps:get(['T', later], ern_interface:identities(Interface))).

%% report Appendix H: a type of the module is referenced by its hash, and
%% the type variable its signature writes by its number in the scheme
type_reference_test() ->
    Text = "type Box(a) = Box(a)\nfn open(b : Box(a)) : a = match b { Box(x) -> x }\n",
    BoxHash = hash(Text, 'Box'),
    Box = {applied, {hash, BoxHash}, [{variable, 1}]},
    {function, ['T', open], {scheme, [{1, _}], {arrow, [Box], none, {variable, 1}}, []},
     [{local, 1}],
     {match, {var, {local, 1}, []},
      [{clause, {construct, {constructor, {hash, BoxHash}, 1}, {positional, {local, 2}}}, none,
        {var, {local, 2}, []}}]}} = form(Text, open).

%% report Appendix H, §3.12: an alias is no definition and has no hash, and
%% a form holds each type as its expansion, so a module that names its
%% types by aliases has the definitions and the hashes of the module that
%% writes the expansions, a type's fields, a function's types and a
%% binding's among them, under version 5 of the form
alias_left_out_test() ->
    Aliased = "type alias Pair(a) = #(a, a)\n"
              "type alias Forest = List(Tree)\n"
              "type Tree = Node(label : String, children : Forest)\n"
              "fn swap(p : Pair(Int)) : Pair(Int) = match p { #(x, y) -> #(y, x) }\n"
              "let origin : Pair(Float) = #(0.0, 0.0)\n",
    Expanded = "type Tree = Node(label : String, children : List(Tree))\n"
               "fn swap(p : #(Int, Int)) : #(Int, Int) = match p { #(x, y) -> #(y, x) }\n"
               "let origin : #(Float, Float) = #(0.0, 0.0)\n",
    Hashed = fun(Text) ->
                     [{QualifiedName, Hash, Form}
                      || #definition{qualified_name = QualifiedName, hash = Hash, form = Form}
                             <- definitions(Text)]
             end,
    ?assertEqual(Hashed(Expanded), Hashed(Aliased)),
    ?assertEqual(sha({ernest_form, 5, form(Expanded, swap)}), hash(Aliased, swap)),
    ?assertEqual(5, ern_canonical:form_version()).

%% report Appendix H: a use of Address.call holds the type of the answer
%% its reply is checked against, and an operator the runtime applies the
%% type of its operand, at the operator. Two definitions whose forms differ
%% in that type alone cannot be written, since the checker refuses an
%% operator whose operand's type nothing else in the definition fixes
%% (§3.9), so the test asks the form for the type where the emitter reads
%% it. A regression test of the operator, written after the code: the test
%% compared two forms that differed in their schemes already
types_the_back_end_reads_test() ->
    Text = "type Msg = Get(Reply(Int))\n"
           "fn ask(a : Address(Msg)) : Option(Int) receiving Never = Address.call(a, Get, 100)\n",
    ?assert(holds({var, {named, ['Address', call]}, [], applied('Int')}, form(Text, ask))),
    Squared = fun(Type) ->
                      {operator, '*', {var, {local, 1}, []}, {var, {local, 1}, []},
                       {runtime, applied(Type)}}
              end,
    ?assert(holds(Squared('Int'), form("fn f(x : Int) : Int = x * x", f))),
    ?assert(holds(Squared('Float'), form("fn f(x : Float) : Float = x * x", f))),
    ?assert(holds({negate, {var, {local, 1}, []}, {runtime, applied('Float')}},
                  form("fn f(x : Float) : Float = -x", f))).

%% report Appendix H: a local function's scheme names its requirement's
%% variable as its type does, though the checker recorded it under another
%% identifier the substitution bound to the enclosing one. A regression
%% test, from a reading of the forms: the identifier was numbered as it
%% stood, a variable no other part of the form named. Not covered: a
%% requirement bound to a type that is not a variable, which the checker
%% never makes
local_requirement_test() ->
    Text = "fn sorted(xs : List(a)) : Bool needs a.compare = {\n"
           "    fn less(p : a, q : a) : Bool needs a.compare = p < q;\n"
           "    match xs { x :: y :: _ -> less(x, y) | _ -> true }\n"
           "}\n",
    {block, [{function, {scheme, [], {arrow, [{variable, 1}, {variable, 1}], none, _},
                         [{1, compare}]},
              _, _} | _]} = element(5, form(Text, sorted)).

%% report Appendix H, §8.7: a service's message type stands in the form of
%% the definition that makes the service as `{service, Type}`, so that a
%% change to the type changes that definition's hash; the type's hash, which
%% the service carries, is that of `{ernest_type, 5, Type}`, a declared type
%% of the program by its hash and a built-in one by its name. A regression
%% test, written after the code
service_type_hash_test() ->
    Text = fun(Msg) ->
               "type Msg = " ++ Msg ++ "\n"
               "let one : Peer.Service(Msg) = Peer.service(\"one\")\n"
               "let maybe : Peer.Service(Option(Msg)) = Peer.service(\"maybe\")\n"
           end,
    First = Text("Add(Int)"),
    {#{services := Services}, _} = canonical(First),
    MsgHash = hash(First, 'Msg'),
    Msg = {applied, {hash, MsgHash}, []},
    ?assert(holds({var, {named, ['Peer', service]}, [{service, Msg}]}, form(First, one))),
    ?assertEqual(sha({ernest_type, 5, Msg}), maps:get({tcon, ['T', 'Msg'], []}, Services)),
    Option = {applied, {named, ['Option']}, [Msg]},
    ?assertEqual(sha({ernest_type, 5, Option}),
                 maps:get({tcon, ['Option'], [{tcon, ['T', 'Msg'], []}]}, Services)),
    Second = Text("Add(Int) | Sub(Int)"),
    ?assertNotEqual(hash(First, one), hash(Second, one)),
    {#{services := Changed}, _} = canonical(Second),
    ?assertNotEqual(maps:get({tcon, ['T', 'Msg'], []}, Services),
                    maps:get({tcon, ['T', 'Msg'], []}, Changed)).

%% Appendix E.28, Appendix H: a function's mailbox type's hash, by which
%% Code.running finds the definitions of a name at it, that of `{ernest_type,
%% 5, Type}` as a service's message type's is; Never's for a function that
%% receives nothing, one that is process-only and one that receives Never;
%% and none for one whose mailbox type holds a type variable. A regression
%% test, written after the code
mailbox_hash_test() ->
    Text = "type Msg = Stop\n"
           "fn stop() : Unit receiving Msg = receive { Stop -> Unit }\n"
           "fn pure(n : Int) : Int = n\n"
           "fn skip() = receive { _ -> Unit }\n"
           "fn never() : Unit receiving Never = Unit\n"
           "fn listed(n : Int) : Unit receiving List(m) = Unit\n",
    Mailbox = fun(Name) ->
                  {function, _, Scheme, _, _} = form(Text, Name),
                  ern_canonical:mailbox_hash(Scheme)
              end,
    Never = sha({ernest_type, 5, applied('Never')}),
    ?assertEqual(sha({ernest_type, 5, {applied, {hash, hash(Text, 'Msg')}, []}}), Mailbox(stop)),
    ?assertEqual([Never, Never, Never], [Mailbox(Name) || Name <- [pure, skip, never]]),
    ?assertEqual(none, Mailbox(listed)).

%% report §8.7, §11.1: a function's reach names each binding and each
%% foreign declaration of a program it references, through every function it
%% calls, its own module's and another's, whose interface holds it; a
%% group's members share one, a binding of the group among it, as a type's
%% compare that reads a binding makes one, so that a function that orders
%% the type reaches the binding; a lambda's and a local function's are their
%% own, with their identities' positions, by their spans. A regression test,
%% written after the code, the group's binding written after the fix: a
%% group's binding was in no reach
reach_test() ->
    {_, Interface} = canonical(['A'], "let note : Int = 1\n"
                                      "foreign fn now() : Int = \"erlang:monotonic_time/0\"\n"
                                      "export fn noted() : Int = note + now()\n"
                                      "export fn plain() : Int = 2\n", []),
    NoteHash = maps:get(['A', note], ern_interface:identities(Interface)),
    Reached = {[{['A', note], NoteHash}], [['A', now]]},
    #{['A', noted] := #back_end{reach = NotedReach},
      ['A', plain] := #back_end{reach = PlainReach}} = Interface#interface.back_end,
    ?assertEqual(Reached, NotedReach),
    ?assertEqual({[], []}, PlainReach),
    Text = "let own : Int = 3\n"
           "fn even(n : Int) : Bool = if n == 0 then true else odd(n - 1)\n"
           "fn odd(n : Int) : Bool = if n == 0 then A.noted() == own else even(n - 1)\n"
           "fn spawns() : Int = {\n"
           "    let quiet = fn() : Int = A.plain();\n"
           "    let loud = fn() : Int = own;\n"
           "    quiet() + loud()\n"
           "}\n",
    {#{reaches := Reaches, functions := Functions, definitions := Definitions}, _} =
        canonical(['B'], Text, [Interface]),
    #definition{hash = OwnHash} = named(Definitions, own),
    Group = {[{['A', note], NoteHash}, {['B', own], OwnHash}], [['A', now]]},
    ?assertEqual(Group, maps:get(['B', even], Reaches)),
    ?assertEqual(Group, maps:get(['B', odd], Reaches)),
    ?assertEqual([{['B', spawns], 1, {[], []}}, {['B', spawns], 2, {[{['B', own], OwnHash}], []}}],
                 lists:sort(maps:values(Functions))),
    Ordered = "type T = T(Int)\n"
              "let zero : T = T(0)\n"
              "fn T.compare(a : T, b : T) : Ordering = if a == zero then Less else Equal\n"
              "fn ordered() : Bool = T(1) < T(2)\n",
    {#{reaches := OrderedReaches, definitions := OrderedDefinitions}, _} =
        canonical(['C'], Ordered, []),
    #definition{hash = ZeroHash, group = {ZeroGroup, _}} = named(OrderedDefinitions, zero),
    #definition{group = {ZeroGroup, _}} = named(OrderedDefinitions, 'T.compare'),
    Zero = {[{['C', zero], ZeroHash}], []},
    ?assertEqual(Zero, maps:get(['C', 'T.compare'], OrderedReaches)),
    ?assertEqual(Zero, maps:get(['C', ordered], OrderedReaches)).

%% report §11.1: the chunk of the canonical forms is written compressed, and
%% reads back as the definitions it was written of; a regression test,
%% written when the chunk was compressed
compressed_chunk_test() ->
    {ok, Bytes} = file:read_file(filename:join(ern_prelude:stdlib_directory(), "list.erc")),
    {ok, {_, [{_, Chunk}]}} = beam_lib:chunks(Bytes, [binary_to_list(ern_canonical:chunk_name())]),
    ?assertMatch(<<131, 80, _/binary>>, Chunk),
    {5, #recorded{definitions = Written} = Recorded} = binary_to_term(Chunk),
    ?assertEqual({ok, Recorded}, ern_canonical:read(Bytes)),
    ?assert(length(Written) > 10).

%% report §11.1, Appendix H: a chunk of another version of the form reads as
%% an error that names the form's version. A regression test, written after
%% the fix: the error named the compiler's version, which the check does
%% not read
other_form_version_test() ->
    Chunk = term_to_binary({ern_canonical:form_version() + 1, []}),
    {ok, _, Beam} = compile:forms([{attribute, 1, module, ern_canonical_other_form}],
                                  [binary, {extra_chunks, [{ern_canonical:chunk_name(), Chunk}]}]),
    ?assertEqual({error, "the canonical forms are of another version of the form"},
                 ern_canonical:read(Beam)).

%% report §11: a `.erc` may come from anywhere, and a chunk of this version
%% of the form whose record holds what this build does not write reads as
%% the error of another version, not as a record a later reader raises on
malformed_recorded_test() ->
    [?assertEqual({error, "the canonical forms are of another version of the form"},
                  ern_canonical:read(crafted_beam(ern_canonical:chunk_name(),
                                                  {ern_canonical:form_version(), Recorded})))
     || Recorded <- [#recorded{definitions = not_a_list}, #recorded{foreign = not_a_list},
                     #recorded{binding_order = not_a_list}, #recorded{definitions = [nothing]},
                     not_a_record]].

%% report §11, §11.1: an interface chunk of this build's format whose
%% interface is of another shape, a field of it no list of pairs, reads as
%% another build's, `compiled by another build of ern`, and raises
%% nothing; the values a field holds are not checked. A regression test: a
%% field that was no list of pairs raised `badarg`
malformed_interface_test() ->
    {ok, _, Written, _} = ern_typecheck:check_string(['M'], "fn f() : Int = 1\n"),
    #{format := Format} = binary_to_term(ern_interface:encode(#{}, Written)),
    Interface = {interface, ['M'], not_a_list, [], [], [], [], [], [], [], []},
    ?assertEqual({error, "compiled by another build of ern"},
                 ern_interface:read(crafted_beam(ern_interface:chunk_name(),
                                                 #{format => Format, interface => Interface}))).

%% A compiled module whose chunk Name holds Term.
crafted_beam(Name, Term) ->
    {ok, _, Beam} = compile:forms([{attribute, 1, module, ern_canonical_crafted}],
                                  [binary, {extra_chunks, [{Name, term_to_binary(Term)}]}]),
    Beam.
