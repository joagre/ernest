%% Report Appendix E.1: a value as Ernest writes it, by the descriptor of
%% its type (ern_boundary); where the type is a variable, the descriptor is
%% `any` and the value is read by its runtime representation (§12.2). A
%% value of a foreign type, and a term that reads as none of Ernest's
%% forms, is the host's term as the host writes it (host_term/2).
%%
%% Report §11.2: the shell prints to a depth and a length and shows what it
%% cut as `...`, and the host cuts a foreign value's term at the length;
%% `Io.show` writes the value whole, which is show/2, the same printer with
%% neither bound.
-module(ern_show).

-export([show/2, show/4, controls/2, indented_trace/1]).

%% The depth left, and how many elements of a list, map, or set are
%% printed, the length being also the depth the host cuts a foreign
%% value's term at; `unbounded` is neither.
-record(limits, {depth = unbounded, length = unbounded}).

-spec show(ern_descriptor:descriptor(), term()) -> binary().
show(Descriptor, Value) ->
    show(Descriptor, Value, unbounded, unbounded).

-spec show(ern_descriptor:descriptor(), term(), non_neg_integer() | unbounded,
           non_neg_integer() | unbounded) -> binary().
show(Descriptor, Value, Depth, Length) ->
    Limits = #limits{depth = Depth, length = Length},
    text(by_type(Descriptor, Value, #{}, Limits)).

%% What by_type/4 wrote, as one binary. An `Int`, a `String` or `Bytes`
%% alone is a binary already, written by one conversion or by one walk
%% that appends to it; anything else is characters, converted once.
text(Text) when is_binary(Text) -> Text;
text(Characters) -> unicode:characters_to_binary(Characters).

%% Report §11.2: below the depth a value is `...`, whatever it is but a
%% foreign type's, which the host cuts (host_term/2). A value written
%% without nesting, a number or a string, is not below it: depth counts the
%% brackets a reader would have to open, and a depth of 0 is where
%% by_type/4 and represented/2 stop at the first bracket.
deeper(#limits{depth = unbounded} = Limits) -> Limits;
deeper(#limits{depth = Depth} = Limits) -> Limits#limits{depth = Depth - 1}.

%% The items the length allows, and whether any were left.
limited(Items, #limits{length = unbounded}) -> {Items, false};
limited(Items, #limits{length = Length}) ->
    case length(Items) > Length of
        true -> {lists:sublist(Items, Length), true};
        false -> {Items, false}
    end.

%% The items each shown, with `...` last when something was cut.
parts(Items, Limits, Show) ->
    {Kept, Cut} = limited(Items, Limits),
    [Show(Item) || Item <- Kept] ++ ["..." || Cut].

by_type(any, Value, _, Limits) -> represented(Value, Limits);
%% report Appendix E.1, §11.2: a foreign type's value is the host's own
%% term, which the session's depth does not cut
by_type(foreign, Value, _, Limits) -> host_term(Value, Limits);
%% report Appendix E.1: a negative number with `-` before it, as the host
%% writes one
by_type(int, Value, _, _) -> integer_to_binary(Value);
by_type(float, Value, _, _) -> ern_literal:float_text(Value);
by_type(bool, Value, _, _) -> atom_to_list(Value);
by_type(char, Value, _, _) -> ern_literal:char_text(Value);
by_type(string, Value, _, _) -> ern_literal:string_text(Value);
by_type(bytes, Value, _, Limits) -> bytes(Value, Limits);
by_type(unit, Value, _, _) -> atom_to_list(Value);
by_type({address, _, _, _}, Value, _, _) -> address(Value);
by_type(process, Value, _, _) -> identity("process", Value);
by_type({reply, _, _}, _, _, _) -> "<reply>";
by_type({function, _, _, _, _, _}, _, _, _) -> "<function>";
by_type({abstract, _}, _, _, _) -> "<abstract>";
by_type({mu, Id, Descriptor}, Value, Bound, Limits) ->
    by_type(Descriptor, Value, Bound#{Id => Descriptor}, Limits);
by_type({ref, Id}, Value, Bound, Limits) -> by_type(maps:get(Id, Bound), Value, Bound, Limits);
by_type({con, Namespace, _}, Value, _, _) when is_atom(Value) -> constructor(Namespace, Value);
by_type(_, _, _, #limits{depth = 0}) -> "...";
by_type({list, ElementDescriptor}, Value, Bound, Limits) ->
    Show = fun(Item) -> by_type(ElementDescriptor, Item, Bound, deeper(Limits)) end,
    ["[", join(parts(Value, Limits, Show)), "]"];
by_type({tuple, ElementDescriptors}, Value, Bound, Limits) ->
    Shown = [by_type(ElementDescriptor, Item, Bound, deeper(Limits))
             || {ElementDescriptor, Item} <- lists:zip(ElementDescriptors, tuple_to_list(Value))],
    ["#(", join(Shown), ")"];
by_type({map, KeyDescriptor, ValueDescriptor}, Value, Bound, Limits) ->
    Pair = fun({Key, Item}) ->
               ["#(", by_type(KeyDescriptor, Key, Bound, deeper(Limits)), ", ",
                by_type(ValueDescriptor, Item, Bound, deeper(Limits)), ")"]
           end,
    ["Map.fromList([", join(parts(lists:sort(maps:to_list(Value)), Limits, Pair)), "])"];
by_type({set, ElementDescriptor}, Value, Bound, Limits) ->
    Show = fun(Item) -> by_type(ElementDescriptor, Item, Bound, deeper(Limits)) end,
    ["Set.fromList([", join(parts(lists:sort(sets:to_list(Value)), Limits, Show)), "])"];
by_type({con, Namespace, Constructors}, Value, Bound, Limits) when is_tuple(Value) ->
    [Tag | Fields] = tuple_to_list(Value),
    Parts = case lists:keyfind(Tag, 1, Constructors) of
                {_, Descriptors} ->
                    [by_type(FieldDescriptor, Item, Bound, deeper(Limits))
                     || {FieldDescriptor, Item} <- lists:zip(Descriptors, Fields)];
                {_, Descriptors, Names} ->
                    [[atom_to_list(Name), " = ",
                      by_type(FieldDescriptor, Item, Bound, deeper(Limits))]
                     || {Name, FieldDescriptor, Item} <- lists:zip3(Names, Descriptors, Fields)]
            end,
    [constructor(Namespace, Tag), "(", join(Parts), ")"].

%% Report Appendix E.1: a constructor as code outside its module writes it,
%% under its module's namespace, `Io.Timeout`, the one form that reads back
%% as the same constructor from any module, since a value shown has no
%% module of its own to resolve a shorter name from; the prelude's, and a
%% shell session's own, by its name alone, as the descriptor's none says
%% (ern_descriptor).
constructor(none, Tag) -> atom_to_list(Tag);
constructor(Namespace, Tag) -> [Namespace, ".", atom_to_list(Tag)].

%% Report Appendix E.1: an address as the process behind it prints, which
%% grants nothing.
address(Address) ->
    identity("address", ern_rt:process_of(Address)).

%% Report Appendix E.1: a process by the number the host gives it on its
%% node, after the name of its node where that is another: the name this
%% node's configuration lists the peer under, as it stands there (§8.3), or
%% the digest of the node's key where it lists none, a peer a reload
%% removed among them (§12.5). A node started without `--config-dir` lists
%% none.
identity(Kind, Pid) ->
    ["<", Kind, ".", node_named(node(Pid)), number(Pid), ">"].

node_named(Node) when Node =:= node() ->
    "";
node_named(Node) ->
    case ern_peer:name(Node) of
        {'Some', Name} -> [Name, "."];
        'None' -> [ern_peer:digest(ern_peer:host_of(Node)), "."]
    end.

number(Pid) ->
    [_, Number, _] = string:split(string:trim(pid_to_list(Pid), both, "<>"), ".", all),
    Number.

%% By the runtime's representation alone.
represented(Value, _) when is_integer(Value) -> integer_to_binary(Value);
represented(Value, _) when is_float(Value) -> ern_literal:float_text(Value);
represented(Value, _) when is_atom(Value) -> atom_to_list(Value);
represented(Value, Limits) when is_binary(Value) ->
    case ern_fs:is_utf8(Value) of
        true -> ern_literal:string_text(Value);
        false -> bytes(Value, Limits)
    end;
represented(Pid, _) when is_pid(Pid) -> address(Pid);
%% a Reply and an address foreign code gave (ern_rt), the Reply checked
%% for its shape before it was armed (ern_boundary)
represented({foreign_reply, _, _, _}, _) -> "<reply>";
represented({foreign, Pid, Process, _, _} = Address, _) when is_pid(Pid), is_pid(Process) ->
    address(Address);
represented(Function, _) when is_function(Function) -> "<function>";
represented(Value, #limits{depth = 0}) when is_list(Value); is_tuple(Value); is_map(Value) ->
    "...";
represented(List, Limits) when is_list(List) ->
    %% a foreign value may be an improper list, which Ernest has no form
    %% for, and is the host's term
    case proper(List) of
        true ->
            Show = fun(Item) -> represented(Item, deeper(Limits)) end,
            ["[", join(parts(List, Limits, Show)), "]"];
        false ->
            host_term(List, Limits)
    end;
%% an adapted address is the runtime's own term (report §6.5),
%% and is written as every address is, by the process behind it
represented({adapted, Function, _, _, _} = Address, _) when is_function(Function, 1) ->
    address(Address);
represented(Tuple, Limits) when is_tuple(Tuple) ->
    Shown = fun(Items) -> join([represented(Item, deeper(Limits)) || Item <- Items]) end,
    case tuple_to_list(Tuple) of
        [Tag | Fields] = Items ->
            case is_constructor(Tag) of
                true -> [atom_to_list(Tag), "(", Shown(Fields), ")"];
                false -> ["#(", Shown(Items), ")"]
            end;
        [] ->
            ["#(", ")"]
    end;
represented(Map, Limits) when is_map(Map) ->
    Pair = fun({Key, Item}) ->
               ["#(", represented(Key, deeper(Limits)), ", ",
                represented(Item, deeper(Limits)), ")"]
           end,
    ["Map.fromList([", join(parts(lists:sort(maps:to_list(Map)), Limits, Pair)), "])"];
%% a reference, a port or a bitstring that is no binary, none of them one
%% of Ernest's forms
represented(Value, Limits) -> host_term(Value, Limits).

%% Report Appendix E.1: a term as the host writes it on one line, `~0tp`
%% of `io_lib:format/2`, each control character, bidirectional control and
%% line or paragraph separator the host writes as itself in Ernest's escape,
%% as controls/2 writes a cause; report §11.2: where there is a length, as
%% `~0tP` writes it at that depth, the host cutting what it leaves out.
host_term(Value, #limits{length = unbounded}) ->
    escaped(io_lib:format("~0tp", [Value]));
host_term(Value, #limits{length = Length}) ->
    escaped(io_lib:format("~0tP", [Value, Length])).

escaped(Characters) -> [control(Char, line) || Char <- lists:flatten(Characters)].

%% Report §12.2: a constructor's atom is its source spelling, capitalized;
%% any other first atom, `true` among them, begins a tuple.
is_constructor(Tag) when is_atom(Tag) ->
    case atom_to_list(Tag) of
        [First | _] -> First >= $A andalso First =< $Z;
        [] -> false
    end;
is_constructor(_) ->
    false.

proper([]) -> true;
proper([_ | Tail]) -> proper(Tail);
proper(_) -> false.

%% Report Appendix E.1: bytes as their numbers, `<<1, 22>>`, each appended
%% to the answer as the walk reaches its byte, so that no list of the bytes
%% is made; report §11.2: `...` last where the length cut some.
bytes(Bytes, Limits) ->
    {Shown, Cut} = shortened(Bytes, Limits),
    numbers(Shown, Cut, <<"<<">>, <<>>).

%% Report §11.2: where there is a length, a binary that holds more is
%% shown to the length, and cut, so that printing one costs what is
%% printed of it, not its size.
shortened(Bytes, #limits{length = Length}) when is_integer(Length), byte_size(Bytes) > Length ->
    {binary:part(Bytes, 0, Length), true};
shortened(Bytes, _) ->
    {Bytes, false}.

%% The numbers appended to Acc, each after Separator, which is none before
%% the first.
numbers(<<Byte, Rest/binary>>, Cut, Acc, Separator) ->
    numbers(Rest, Cut, <<Acc/binary, Separator/binary, (integer_to_binary(Byte))/binary>>,
            <<", ">>);
numbers(<<>>, true, Acc, Separator) ->
    <<Acc/binary, Separator/binary, "...>>">>;
numbers(<<>>, false, Acc, _) ->
    <<Acc/binary, ">>">>.

%% Report §11.2, §11: a text the toolchain writes on a line of its own, a
%% fault's cause, in Ernest's escape: each control character, bidirectional
%% control and line or paragraph separator (§2.1) as the escape a literal
%% writes for it, `\u{202E}`, so that none of a program's reaches the
%% terminal as itself, and every other character, a backslash among them,
%% as itself. With `lines`, a line feed stays, for the host's stack; with
%% `line`, it is `\n`, so that a fault is one line. The text is walked as
%% a literal's is (ern_literal:escaped/3), and a large cause costs its
%% bytes and no list of its characters.
-spec controls(unicode:unicode_binary(), line | lines) -> unicode:unicode_binary().
controls(Text, Keep) ->
    ern_literal:escaped(Text, fun(Char) -> control(Char, Keep) end, <<>>).

control($\n, lines) -> "\n";
control($\\, _) -> "\\";
control(Char, _) -> ern_literal:escape(Char, none).

join(Parts) -> lists:join(", ", Parts).

%% Report §11.2, Appendix E.21: a fault's trace as it is printed beneath
%% the fault's line, `ern run`'s and the shell's `:load`'s alike, a frame
%% a line, each indented by four spaces, each written as controls/2 writes
%% a cause.
-spec indented_trace(binary()) -> iolist().
indented_trace(Trace) ->
    [["    ", controls(Frame, line), "\n"]
     || Frame <- binary:split(Trace, <<"\n">>, [global, trim_all])].
