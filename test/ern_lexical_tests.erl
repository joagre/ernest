%% Report §2.3 and §2.5 generated against: texts derived at random from the
%% lexical rules of the two sections' blocks, read from the report as it
%% states them, each a literal, an identifier or a type name, so that the
%% lexer is held to the blocks rather than to the texts someone thought to
%% write. Each text is lexed alone and is one token of its rule's kind, but
%% where §2.5's prose refuses it: an escape that names no Unicode scalar, or
%% a float that rounds beyond the largest finite one. The texts together
%% take every alternative of every rule, every optional part taken and
%% left, and every repetition run no times, once and more.
%%
%% What the blocks leave to the prose is drawn here: `character` and
%% `rawchar` (§2.5), less what §2.1 refuses wherever it stands, and an
%% `ident` is never a reserved word (§2.3, §2.4).
%%
%% The seed is drawn afresh each run and named in a failure, and ERN_SEED
%% runs one again.
-module(ern_lexical_tests).

-include_lib("eunit/include/eunit.hrl").

-define(LANGUAGE, "../report/language.md").

%% The texts derived from each rule the test starts from.
-define(TEXTS, 1000).

%% The rules a text is derived from, and the kind of token each is lexed
%% to.
-define(STARTS, [{int, int}, {float, float}, {char, char}, {string, string}, {bool, bool},
                 {interpolation, interpolation}, {ident, ident}, {typename, typename}]).

%%
%% The test
%%

%% report §2.3, §2.5: every text the lexical blocks derive lexes to one
%% token of its rule's kind, but one the prose refuses, which the lexer
%% refuses, and the texts reach every choice of every rule
derived_tokens_test_() ->
    {timeout, 120, fun derived_tokens/0}.

derived_tokens() ->
    Seed = case os:getenv("ERN_SEED") of
               false -> erlang:phash2({erlang:monotonic_time(), self()});
               Given -> list_to_integer(Given)
           end,
    rand:seed(exsss, Seed),
    Rules = rules(),
    Reserved = ern_grammar:reserved(),
    {Texts, Taken} = lists:foldl(fun({Start, Kind}, {Acc, Coverage}) ->
                                     {Text, Covered} = derived(Start, Rules, Reserved, Coverage),
                                     {[{Start, Kind, Text} | Acc], Covered}
                                 end,
                                 {[], #{}},
                                 [Start || Start <- ?STARTS, _ <- lists:seq(1, ?TEXTS)]),
    Failures = [#{seed => Seed, rule => Start, text => Text, outcome => Outcome}
                || {Start, Kind, Text} <- lists:reverse(Texts),
                   Outcome <- [ern_lexer:tokenize(Text)],
                   not lexed_as(Kind, Text, Outcome)],
    ?assertEqual([], lists:sublist(Failures, 1)),
    Reached = [Start || {Start, _} <- ?STARTS] ++ reached(?STARTS, Rules),
    ?assertEqual([], [Choice || Choice <- choices(Rules, Reached),
                                not is_map_key(Choice, Taken)]).

%% Whether a text derived from a rule of Kind lexed as the prose says: one
%% token of Kind where nothing in it is refused, and an error where it is.
lexed_as(Kind, Text, Outcome) ->
    case {is_refused(Kind, Text), Outcome} of
        {false, {ok, [{Kind, _, _}, {eof, _}]}} -> true;
        {true, {error, _}} -> true;
        _ -> false
    end.

%% Report §2.5: an escape that names a surrogate or a value above U+10FFFF
%% is an error, and so is a float literal whose value rounds beyond the
%% largest finite `Float`, which the host's own reading of the digits
%% refuses as it does.
is_refused(float, Text) ->
    Digits = [Char || Char <- Text, Char =/= $_],
    Read = case lists:member($., Digits) of
               true -> Digits;
               false -> string:replace(string:replace(Digits, "e", ".0e"), "E", ".0E")
           end,
    try list_to_float(lists:flatten(Read)) of
        _ -> false
    catch
        error:badarg -> true
    end;
is_refused(Kind, [_ | Body]) when Kind =:= char; Kind =:= string; Kind =:= interpolation ->
    lists:any(fun(Value) -> Value >= 16#D800 andalso Value =< 16#DFFF orelse Value > 16#10FFFF end,
              escaped(Body));
is_refused(_, _) ->
    false.

%% The values of the `\u{...}` escapes of a text between quotes.
escaped([]) -> [];
escaped([$\\, $u, ${ | Rest]) ->
    {Hex, [$} | After]} = lists:splitwith(fun(Char) -> Char =/= $} end, Rest),
    [list_to_integer(Hex, 16) | escaped(After)];
escaped([$\\, _ | Rest]) -> escaped(Rest);
escaped([_ | Rest]) -> escaped(Rest).

%%
%% The rules
%%

%% The rules of §2.3's block and §2.5's first, each its name and its
%% expression, the blocks recorded as blocks this test checks, which
%% tools/documents.ern's listing reads (ern_helpers:record_checked/3).
rules() ->
    [{Identifiers, First} | _] = ern_grammar:blocks("### 2.3 Identifiers", "### 2.4"),
    [{Literals, Second} | _] = ern_grammar:blocks("### 2.5 Literals", "### 2.6"),
    ok = ern_helpers:record_checked(?MODULE, ?LANGUAGE, [Identifiers, Literals]),
    maps:from_list(parse(tokens(First ++ Second))).

%% Wirth's EBNF as the lexical blocks write it: a terminal between double
%% or single quotes, a name, `...` between two terminals for the characters
%% from one to the other, and the punctuation.
tokens([]) -> [];
tokens([Char | Rest]) when Char =:= $\s; Char =:= $\n -> tokens(Rest);
tokens([Quote | Rest]) when Quote =:= $"; Quote =:= $' ->
    {Quoted, [Quote | After]} = lists:splitwith(fun(Char) -> Char =/= Quote end, Rest),
    [{terminal, Quoted} | tokens(After)];
tokens("..." ++ Rest) -> [ellipsis | tokens(Rest)];
tokens([Letter | Rest]) when Letter >= $a, Letter =< $z ->
    {Word, After} = lists:splitwith(fun(Char) -> Char >= $a andalso Char =< $z end,
                                    [Letter | Rest]),
    [{name, list_to_atom(Word)} | tokens(After)];
tokens([Char | Rest]) -> [{punct, Char} | tokens(Rest)].

parse([]) -> [];
parse([{name, Name}, {punct, $=} | Rest]) ->
    {Expression, [{punct, $.} | After]} = expr(Rest),
    [{Name, Expression} | parse(After)].

expr(Tokens) ->
    {Term, Rest} = term(Tokens),
    alternatives(Rest, [Term]).

alternatives([{punct, $|}, ellipsis, {punct, $|} | Tokens], [{terminal, [From]} | Terms]) ->
    {{terminal, [To]}, Rest} = term(Tokens),
    alternatives(Rest, [{range, From, To} | Terms]);
alternatives([{punct, $|} | Tokens], Terms) ->
    {Term, Rest} = term(Tokens),
    alternatives(Rest, [Term | Terms]);
alternatives(Tokens, [One]) -> {One, Tokens};
alternatives(Tokens, Terms) -> {{alternatives, lists:reverse(Terms)}, Tokens}.

term(Tokens) -> term(Tokens, []).

term([{punct, Char} | _] = Tokens, Factors)
  when Char =:= $|; Char =:= $.; Char =:= $); Char =:= $]; Char =:= $} ->
    {sequence(lists:reverse(Factors)), Tokens};
term(Tokens, Factors) ->
    {Factor, Rest} = factor(Tokens),
    term(Rest, [Factor | Factors]).

sequence([One]) -> One;
sequence(Items) -> {sequence, Items}.

factor([{terminal, Text} | Rest]) -> {{terminal, Text}, Rest};
factor([{name, Name} | Rest]) -> {{nonterminal, Name}, Rest};
factor([{punct, $(} | Rest]) -> close(expr(Rest), $), fun(Expression) -> Expression end);
factor([{punct, $[} | Rest]) ->
    close(expr(Rest), $], fun(Expression) -> {optional, Expression} end);
factor([{punct, ${} | Rest]) ->
    close(expr(Rest), $}, fun(Expression) -> {repetition, Expression} end).

close({Expression, [{punct, Closer} | Rest]}, Closer, Wrap) -> {Wrap(Expression), Rest}.

%%
%% The derivation
%%

%% A text derived from Start, and the choices taken added to Coverage: each
%% {Rule, Expression, Branch}, the branch an alternative's number, an
%% optional part's `taken` or `left`, or a repetition's `none`, `once` or
%% `more`. The quote that encloses a `character` is the one Start opens
%% with.
derived(Start, Rules, Reserved, Coverage) ->
    Quote = case Start of char -> $'; _ -> $" end,
    Context = #{rules => Rules, reserved => Reserved, quote => Quote},
    {Text, Covered} = derive({nonterminal, Start}, Start, Context, Coverage),
    {lists:flatten(Text), Covered}.

derive({terminal, Text}, _, _, Coverage) ->
    {Text, Coverage};
derive({range, From, To}, _, _, Coverage) ->
    {[From + rand:uniform(To - From + 1) - 1], Coverage};
derive({nonterminal, character}, _, #{quote := Quote}, Coverage) ->
    {[drawn([Quote, $\\, $\n, $\r])], Coverage};
derive({nonterminal, rawchar}, _, _, Coverage) ->
    {[drawn([$`])], Coverage};
derive({nonterminal, ident} = Ident, _, #{rules := Rules, reserved := Reserved} = Context,
       Coverage) ->
    {Text, Covered} = derive(maps:get(ident, Rules), ident, Context, Coverage),
    case lists:member(lists:flatten(Text), Reserved) of
        true -> derive(Ident, ident, Context, Covered);
        false -> {Text, Covered}
    end;
derive({nonterminal, Name}, _, #{rules := Rules} = Context, Coverage) ->
    derive(maps:get(Name, Rules), Name, Context, Coverage);
derive({sequence, Items}, Rule, Context, Coverage) ->
    lists:mapfoldl(fun(Item, Acc) -> derive(Item, Rule, Context, Acc) end, Coverage, Items);
derive({alternatives, Branches} = Expression, Rule, Context, Coverage) ->
    Branch = rand:uniform(length(Branches)),
    derive(lists:nth(Branch, Branches), Rule, Context,
           Coverage#{{Rule, Expression, Branch} => true});
derive({optional, Inner} = Expression, Rule, Context, Coverage) ->
    case rand:uniform(2) of
        1 -> derive(Inner, Rule, Context, Coverage#{{Rule, Expression, taken} => true});
        2 -> {[], Coverage#{{Rule, Expression, left} => true}}
    end;
derive({repetition, Inner} = Expression, Rule, Context, Coverage) ->
    Count = repeated(0),
    Branch = case Count of 0 -> none; 1 -> once; _ -> more end,
    lists:mapfoldl(fun(_, Acc) -> derive(Inner, Rule, Context, Acc) end,
                   Coverage#{{Rule, Expression, Branch} => true}, lists:seq(1, Count)).

%% How many times a repetition runs: once more at even odds, so that a
%% text stays short.
repeated(Count) ->
    case rand:uniform(2) of
        1 -> Count;
        2 -> repeated(Count + 1)
    end.

%% A code point but those of Excluded and those §2.1 refuses wherever they
%% stand: half of them ASCII, a quarter of the Basic Multilingual Plane and
%% a quarter above it.
drawn(Excluded) ->
    Char = case rand:uniform(4) of
               1 -> rand:uniform(16#7F) - 1;
               2 -> rand:uniform(16#7F) - 1;
               3 -> rand:uniform(16#10000) - 1;
               4 -> 16#10000 + rand:uniform(16#100000) - 1
           end,
    case lists:member(Char, Excluded) orelse is_refused_anywhere(Char)
        orelse Char >= 16#D800 andalso Char =< 16#DFFF of
        true -> drawn(Excluded);
        false -> Char
    end.

%% Report §2.1: a control character but the whitespace, a bidirectional
%% control, and a line or a paragraph separator.
is_refused_anywhere(Char) ->
    Char < 16#20 andalso not lists:member(Char, [$\t, $\n, $\r])
        orelse Char >= 16#7F andalso Char =< 16#9F
        orelse lists:member(Char, [16#061C, 16#200E, 16#200F, 16#2028, 16#2029])
        orelse Char >= 16#202A andalso Char =< 16#202E
        orelse Char >= 16#2066 andalso Char =< 16#2069.

%%
%% The choices
%%

%% The rules the starts reach through the nonterminals they name, the
%% starts left out.
reached(Starts, Rules) ->
    Names = ern_grammar:fix(fun(Names) ->
                                lists:usort(Names ++ [Name || Each <- Names,
                                                             Name <- named(maps:get(Each, Rules,
                                                                                    none))])
                            end,
                            [Start || {Start, _} <- Starts]),
    Names -- [Start || {Start, _} <- Starts].

named(none) -> [];
named({nonterminal, Name}) -> [Name];
named({Kind, Items}) when Kind =:= sequence; Kind =:= alternatives ->
    lists:append([named(Item) || Item <- Items]);
named({Kind, Inner}) when Kind =:= optional; Kind =:= repetition -> named(Inner);
named(_) -> [].

%% Every choice of the rules Names, as derive/4 notes one taken.
choices(Rules, Names) ->
    lists:usort([Choice || Name <- Names, is_map_key(Name, Rules),
                           Choice <- choices_of(maps:get(Name, Rules), Name)]).

choices_of({alternatives, Branches} = Expression, Rule) ->
    [{Rule, Expression, Branch} || Branch <- lists:seq(1, length(Branches))]
        ++ lists:append([choices_of(Branch, Rule) || Branch <- Branches]);
choices_of({sequence, Items}, Rule) ->
    lists:append([choices_of(Item, Rule) || Item <- Items]);
choices_of({optional, Inner} = Expression, Rule) ->
    [{Rule, Expression, taken}, {Rule, Expression, left} | choices_of(Inner, Rule)];
choices_of({repetition, Inner} = Expression, Rule) ->
    [{Rule, Expression, Branch} || Branch <- [none, once, more]] ++ choices_of(Inner, Rule);
choices_of(_, _) ->
    [].
