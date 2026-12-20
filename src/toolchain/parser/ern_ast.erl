%% What more than one stage reads of the AST the parser builds, typed or
%% not: a node's span; every node in pre-order; what a pattern binds; the
%% type variables a declaration's signature names; the unqualified names
%% free in an expression; an expression as a help writes it, and a type
%% as a help or a module's page writes it; the words that refuse a mark
%% where none is written; and the help of another language's word. The
%% parser, the formatter, the checker, the
%% reply check, the exhaustiveness check and the emitter each use them
%% rather than a copy of their own, since copies of one rule drift.
-module(ern_ast).

-export([span/1, walk/3, pattern_binders/1, pattern_bindings/1, free_names/2,
         free_uses/2, help_text/1, type_text/2, mark_refusal/2, word_help/1]).

-include_lib("parser/include/ern_ast.hrl").

%% Report §11.5: a node's span, its first field, which a node fresh from
%% its token holds as the token's position until the parser spans it.
-spec span(tuple()) -> ern_diagnostic:span() | ern_diagnostic:position().
span(Node) ->
    element(2, Node).

%% Every node in pre-order, with an accumulator threaded through: every
%% tuple whose first element is an atom, a record or a tagged part of one,
%% such as `{positional, T}` or `{size, E}`.
-spec walk(fun((tuple(), Acc) -> Acc), term(), Acc) -> Acc.
walk(Visit, Node, Acc) when is_tuple(Node), is_atom(element(1, Node)) ->
    Acc1 = Visit(Node, Acc),
    lists:foldl(fun(Child, ChildAcc) -> walk(Visit, Child, ChildAcc) end, Acc1,
                tl(tuple_to_list(Node)));
walk(Visit, Nodes, Acc) when is_list(Nodes) ->
    lists:foldl(fun(Node, NodeAcc) -> walk(Visit, Node, NodeAcc) end, Acc, Nodes);
walk(_, _, Acc) ->
    Acc.

%% Report §5.10: the name a pattern node binds itself, a variable's or the
%% name after `as`, with where the name stands and the type the node holds.
-spec binder(#p_var{} | #p_as{}) -> {atom(), term(), term()}.
binder(#p_var{span = Span, name = Name, type = Type}) -> {Name, Span, Type};
binder(#p_as{name_span = Span, name = Name, type = Type}) -> {Name, Span, Type}.

%% Report §5.10: the names a pattern binds, in the order written, each with
%% where it stands and the type its node holds, undefined before the
%% pattern is checked. The alternatives of a clause bind the same names
%% (§5.9), so the first says.
-spec pattern_binders(tuple()) -> [{atom(), term(), term()}].
pattern_binders(#p_var{} = Pattern) ->
    [binder(Pattern)];
pattern_binders(#p_as{pattern = Pattern} = As) ->
    pattern_binders(Pattern) ++ [binder(As)];
pattern_binders(#p_constructor{args = {positional, Pattern}}) ->
    pattern_binders(Pattern);
pattern_binders(#p_constructor{args = {positionals, Patterns}}) ->
    lists:append([pattern_binders(Pattern) || Pattern <- Patterns]);
pattern_binders(#p_constructor{args = {named, FieldPatterns}}) ->
    lists:append([pattern_binders(Pattern) || #field_pattern{pattern = Pattern} <- FieldPatterns]);
pattern_binders(#p_tuple{elements = Elements}) ->
    lists:append([pattern_binders(Element) || Element <- Elements]);
pattern_binders(#p_list{elements = Elements}) ->
    lists:append([pattern_binders(Element) || Element <- Elements]);
pattern_binders(#p_cons{head = Head, tail = Tail}) ->
    pattern_binders(Head) ++ pattern_binders(Tail);
pattern_binders(#p_or{alternatives = [First | _]}) ->
    pattern_binders(First);
pattern_binders(#p_bitstring{segments = Segments}) ->
    %% report §5.11: a segment's value is a variable, a literal or `_`
    lists:append([pattern_binders(Value) || #bit_segment{value = Value} <- Segments]);
pattern_binders(_) ->
    [].

%% The names a pattern binds, as pattern_binders/1 gives them, each with its
%% type.
-spec pattern_bindings(tuple()) -> [{atom(), term()}].
pattern_bindings(Pattern) ->
    [{Name, Type} || {Name, _, Type} <- pattern_binders(Pattern)].

%% Report §5.4: the unqualified names free in an expression, outside the
%% names Bound around it, once for each use.
-spec free_names(term(), [atom()]) -> [atom()].
free_names(Node, Bound) ->
    [Name || #e_var{name = Name} <- free_uses(Node, Bound)].

%% Report §5.4, §3.11: the uses of the unqualified names free in an
%% expression, outside the names Bound around it, each a name node with
%% what the checker set on it, once for each use. A lambda's parameters, a
%% clause's pattern, a block's bindings from the statement after them and
%% a local fn's name throughout its block bind. A pattern's bitstring size
%% expressions read names too (§5.11).
-spec free_uses(term(), [atom()]) -> [#e_var{}].
free_uses(Node, Bound) ->
    lists:reverse(free_uses(Node, Bound, [])).

%% The uses free in a node, last first, before Met, those of what comes
%% before it, so that a long chain's are gathered once.
free_uses(#e_var{namespace = [], name = Name} = Use, Bound, Met) ->
    case lists:member(Name, Bound) of true -> Met; false -> [Use | Met] end;
free_uses(#e_lambda{params = Params, body = Body}, Bound, Met) ->
    free_uses(Body, param_names(Params) ++ Bound, Met);
free_uses(#e_block{statements = Statements}, Bound, Met) ->
    Fns = [Name || #fn_declaration{name = Name} <- Statements],
    {_, Met1} = lists:foldl(fun statement_free_uses/2, {Fns ++ Bound, Met}, Statements),
    Met1;
free_uses(#clause{pattern = Pattern, guard = Guard, body = Body}, Bound, Met) ->
    Bound1 = bound_names(Pattern) ++ Bound,
    Met1 = lists:reverse(pattern_free_uses(Pattern, Bound), Met),
    free_uses(Body, Bound1, free_uses(Guard, Bound1, Met1));
free_uses(Node, Bound, Met) when is_tuple(Node) ->
    free_uses(tl(tuple_to_list(Node)), Bound, Met);
free_uses(Nodes, Bound, Met) when is_list(Nodes) ->
    lists:foldl(fun(Node, Acc) -> free_uses(Node, Bound, Acc) end, Met, Nodes);
free_uses(_, _, Met) ->
    Met.

%% A block's statement: the names bound from the next statement on, and
%% its free uses before Met.
statement_free_uses(#binding{pattern = Pattern, expr = Expr}, {Bound, Met}) ->
    {bound_names(Pattern) ++ Bound,
     lists:reverse(pattern_free_uses(Pattern, Bound), free_uses(Expr, Bound, Met))};
statement_free_uses(#fn_declaration{params = Params, body = Body}, {Bound, Met}) ->
    {Bound, free_uses(Body, param_names(Params) ++ Bound, Met)};
statement_free_uses(Statement, {Bound, Met}) ->
    {Bound, free_uses(Statement, Bound, Met)}.

bound_names(Pattern) -> [Name || {Name, _} <- pattern_bindings(Pattern)].

%% Report §5.11: the uses a pattern's bitstrings read, each size expression
%% in the scope of its bitstring's earlier segments.
pattern_free_uses(Pattern, Bound) ->
    walk(fun(#p_bitstring{segments = Segments}, Acc) -> Acc ++ segments_free_uses(Segments, Bound);
            (_, Acc) -> Acc
         end, Pattern, []).

segments_free_uses(Segments, Bound) ->
    {Free, _} = lists:mapfoldl(fun(#bit_segment{value = Value, specs = Specs}, Earlier) ->
                                   {free_uses([Size || {size, Size} <- Specs], Earlier),
                                    bound_names(Value) ++ Earlier}
                               end, Bound, Segments),
    lists:append(Free).

param_names(Params) -> lists:append([bound_names(Pattern) || #param{pattern = Pattern} <- Params]).

%% Report §11.5, §6.3: an argument or a callee as a help writes it in the
%% fix for the text at hand: a name, a constructor of no fields among them,
%% a field's selection or `[]` as the source writes it, a name in its
%% shortest form (§4.2), a literal as its value is written (Appendix E.1),
%% a `-` before it or not, and `...` for any other. A callee that reaches a
%% help is a function, so a name or a field's selection, and a hole holds
%% one of the two (§2.5).
-spec help_text(tuple()) -> string().
help_text(#e_negation{expr = Operand}) ->
    case unsigned_text(Operand) of
        "..." -> "...";
        Text -> "-" ++ Text
    end;
help_text(Expr) ->
    unsigned_text(Expr).

unsigned_text(#e_constructor{written = Written, name = Name, base = undefined, args = none}) ->
    ern_namespace:text(Written ++ [Name]);
unsigned_text(#e_list{elements = []}) ->
    "[]";
unsigned_text(#e_literal{kind = int, value = Value}) ->
    integer_to_list(Value);
unsigned_text(#e_literal{kind = float, value = Value}) ->
    ern_literal:float_text(Value);
unsigned_text(#e_literal{kind = bool, value = Value}) ->
    atom_to_list(Value);
unsigned_text(#e_literal{kind = char, value = Value}) ->
    unicode:characters_to_list(ern_literal:char_text(Value));
unsigned_text(#e_literal{kind = string, value = Value}) ->
    unicode:characters_to_list(ern_literal:string_text(Value));
unsigned_text(Expr) ->
    selected_text(Expr).

selected_text(#e_var{written = Written, name = Name}) ->
    ern_namespace:text(Written ++ [Name]);
selected_text(#e_selection{expr = Expr, field = Field}) ->
    case selected_text(Expr) of
        "..." -> "...";
        Text -> Text ++ "." ++ atom_to_list(Field)
    end;
selected_text(_) ->
    "...".

%% Report §11.5, §11.4: a type as the source writes it, each name under the
%% namespace Shown says: `written`, as a help writes it, which is its
%% shortest form (§4.2), or `resolved`, the one it resolves to, as a
%% module's page writes a constructor's field; and a function-typed result
%% under an outer `receiving` in parentheses, so that the `receiving` is
%% the outer arrow's (§3.4).
-spec type_text(tuple(), written | resolved) -> string().
type_text(#t_named{name = Name, args = Args} = Type, Shown) ->
    Text = ern_namespace:text(shown_namespace(Type, Shown) ++ [Name]),
    case Args of
        [] -> Text;
        _ -> Text ++ "(" ++ types_text(Args, Shown) ++ ")"
    end;
type_text(#t_var{name = Name, equality = false}, _) ->
    atom_to_list(Name);
type_text(#t_var{name = Name, equality = true}, _) ->
    atom_to_list(Name) ++ "=";
type_text(#t_tuple{elements = Elements}, Shown) ->
    "#(" ++ types_text(Elements, Shown) ++ ")";
type_text(#t_fn{params = Params, result_type = Result, effect = Effect}, Shown) ->
    ResultText = case {Result, Effect} of
                     {#t_fn{}, Outer} when Outer =/= undefined ->
                         "(" ++ type_text(Result, Shown) ++ ")";
                     _ ->
                         type_text(Result, Shown)
                 end,
    "(" ++ types_text(Params, Shown) ++ ") -> " ++ ResultText
        ++ case Effect of
               undefined -> "";
               _ -> " receiving " ++ type_text(Effect, Shown)
           end.

types_text(Types, Shown) ->
    lists:append(lists:join(", ", [type_text(Type, Shown) || Type <- Types])).

%% The namespace a named type is written under: as the source writes it,
%% or the one it resolves to (report §4.2).
shown_namespace(#t_named{written = Written}, written) -> Written;
shown_namespace(#t_named{namespace = Namespace}, resolved) -> Namespace.

%% Report §4.7, §11.5: the error code, the message and the help that refuse
%% a mark of the variable Name where none is written, by where it stands:
%% an `=` in a foreign function's result, `result`; an `=` in any
%% annotation outside a foreign declaration, `plain`; and an `e+` anywhere,
%% `process_only`. The parser refuses the marks Appendix A derives in no
%% type, and the checker the rest.
-spec mark_refusal(result | plain | process_only, atom()) ->
          {ern_error_code:code(), string(), string()}.
mark_refusal(result, Name) ->
    Text = atom_to_list(Name),
    {'misplaced-equality-mark', "a foreign function's result type takes no equality mark",
     "mark " ++ Text ++ " in the parameters, `" ++ Text ++ "=`"};
mark_refusal(plain, Name) ->
    {'misplaced-equality-mark',
     "the equality mark is written in a foreign function's parameters alone",
     inferred_mark_help(Name)};
mark_refusal(process_only, Name) ->
    {'process-only-mark', "the process-only mark is never written", inferred_mark_help(Name)}.

inferred_mark_help(Name) ->
    "write `" ++ atom_to_list(Name) ++ "`; the compiler infers the mark".

%% Report §11.5, §4.8, §7.1, §7.3, §5.4: the help of a token after the name
%% `not`, `catch`, `try` or `return`, which another language writes where
%% Ernest writes another form, and of the name itself where it names
%% nothing; undefined for any other name. The parser gives it the token,
%% and the checker the name.
-spec word_help(atom()) -> string() | undefined.
word_help('not') ->
    "negation is written `!b`";
word_help(Name) when Name =:= 'catch'; Name =:= 'try' ->
    "nothing catches a fault: a failure a program expects is a value, an `Either`";
word_help(return) ->
    "there is no `return`: a block's value is its last expression's";
word_help(_) ->
    undefined.
