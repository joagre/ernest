%% The printer of Appendix E.1, by a type's descriptor and, where there is
%% none, by the runtime's representation (report §12.2).
-module(ern_show_tests).

-include_lib("eunit/include/eunit.hrl").

%% report Appendix E.1, §2.5: a string shows each control character as its
%% escape, one of U+0080 to U+009F among them. A regression test: those
%% were written as they were, U+009B the start of a terminal's command
controls_shown_test() ->
    ?assertEqual(<<"\"a\\u{1B}\\u{9B}b\\n\"">>,
                 ern_show:show(string, <<"a", 16#1B, 16#9B/utf8, "b\n">>)),
    ?assertEqual(<<"a\\u{9B}\\nb">>, ern_show:controls(<<"a", 16#9B/utf8, "\nb">>, line)),
    ?assertEqual(<<"a\\u{9B}\nb">>, ern_show:controls(<<"a", 16#9B/utf8, "\nb">>, lines)).

%% report Appendix E.1, §2.5, §2.1, §11.2: a string shows the quote, `\`,
%% a line feed, a tab and a carriage return as their escapes, a C0 or a C1
%% control character, DEL, a separator and a bidirectional control as
%% `\u{...}`, and every other character as itself, U+00A0 and characters
%% of two, three and four bytes among them; a fault's cause writes the
%% same but the quote and `\` as themselves, and with `lines` a line feed
%% as itself. An escape first, last and beside another, and no escape at
%% all, are written so too
text_classes_shown_test() ->
    Text = <<"\"q\" \\ \n\t\r", 0, 16#1F, 16#7F, 16#80/utf8, 16#9F/utf8, 16#A0/utf8,
             "é日😀"/utf8, 16#2028/utf8, 16#202E/utf8, "z">>,
    Others = <<"\\u{0}\\u{1F}\\u{7F}\\u{80}\\u{9F}", 16#A0/utf8, "é日😀"/utf8,
               "\\u{2028}\\u{202E}z">>,
    Shown = <<"\"\\\"q\\\" \\\\ \\n\\t\\r", Others/binary, "\"">>,
    ?assertEqual(Shown, ern_show:show(string, Text)),
    ?assertEqual(Shown, ern_show:show(any, Text)),
    ?assertEqual(<<"[", Shown/binary, ", \"\"]">>, ern_show:show({list, string}, [Text, <<>>])),
    ?assertEqual(<<"\"q\" \\ \\n\\t\\r", Others/binary>>, ern_show:controls(Text, line)),
    ?assertEqual(<<"\"q\" \\ \n\\t\\r", Others/binary>>, ern_show:controls(Text, lines)),
    ?assertEqual(<<"\"\"">>, ern_show:show(string, <<>>)),
    ?assertEqual(<<>>, ern_show:controls(<<>>, line)),
    ?assertEqual(<<"\"\\n\"">>, ern_show:show(string, <<"\n">>)),
    ?assertEqual(<<"\"\\\"\\\"\"">>, ern_show:show(string, <<"\"\"">>)),
    ?assertEqual(<<"\\n\\n">>, ern_show:controls(<<"\n\n">>, line)),
    ?assertEqual(<<"\"plain\"">>, ern_show:show(string, <<"plain">>)),
    ?assertEqual(<<"plain">>, ern_show:controls(<<"plain">>, lines)).

%% report §11, §11.2: a fault's cause is written in Ernest's escape, a
%% bidirectional control, U+061C, U+200E, U+200F, U+202A to U+202E and
%% U+2066 to U+2069, and a line or a paragraph separator, U+2028 and U+2029,
%% as `\u{...}`, as a control character is: U+202E is written `\u{202E}`.
%% U+00A0 and U+00E9, beside them, are written as themselves
controls_bidirectional_test() ->
    lists:foreach(fun({Char, Written}) ->
                      ?assertEqual({Char, <<"a", Written/binary, "b">>},
                                   {Char, ern_show:controls(<<"a", Char/utf8, "b">>, line)})
                  end,
                  [{16#061C, <<"\\u{61C}">>}, {16#200E, <<"\\u{200E}">>},
                   {16#200F, <<"\\u{200F}">>}, {16#202A, <<"\\u{202A}">>},
                   {16#202B, <<"\\u{202B}">>}, {16#202C, <<"\\u{202C}">>},
                   {16#202D, <<"\\u{202D}">>}, {16#202E, <<"\\u{202E}">>},
                   {16#2066, <<"\\u{2066}">>}, {16#2067, <<"\\u{2067}">>},
                   {16#2068, <<"\\u{2068}">>}, {16#2069, <<"\\u{2069}">>},
                   {16#2028, <<"\\u{2028}">>}, {16#2029, <<"\\u{2029}">>},
                   {16#00A0, <<16#00A0/utf8>>}, {16#00E9, <<16#00E9/utf8>>}]),
    ?assertEqual(<<"a\\u{202E}b">>, ern_show:controls(<<"a", 16#202E/utf8, "b">>, lines)).

%% report §2.1, Appendix E.1: Io.show writes a string and a character as
%% their literals are written, and a literal writes a bidirectional
%% control, U+061C, U+200E, U+200F, U+202A to U+202E and U+2066 to U+2069,
%% and a line or a paragraph separator, U+2028 and U+2029, as `\u{...}`,
%% since no source holds one: `"a\u{202E}b"`, `'\u{200F}'`. U+00A0 and
%% U+00E9, beside them, are written as themselves. A regression test: a
%% string Io.show wrote kept U+202E as itself
show_bidirectional_test() ->
    lists:foreach(fun({Char, Written}) ->
                      ?assertEqual({Char, <<"\"a", Written/binary, "b\"">>},
                                   {Char, ern_show:show(string, <<"a", Char/utf8, "b">>)}),
                      ?assertEqual({Char, <<"'", Written/binary, "'">>},
                                   {Char, ern_show:show(char, Char)}),
                      ?assertEqual({Char, <<"[\"", Written/binary, "\"]">>},
                                   {Char, ern_show:show({list, string}, [<<Char/utf8>>])})
                  end,
                  [{16#061C, <<"\\u{61C}">>}, {16#200E, <<"\\u{200E}">>},
                   {16#200F, <<"\\u{200F}">>}, {16#202A, <<"\\u{202A}">>},
                   {16#202B, <<"\\u{202B}">>}, {16#202C, <<"\\u{202C}">>},
                   {16#202D, <<"\\u{202D}">>}, {16#202E, <<"\\u{202E}">>},
                   {16#2066, <<"\\u{2066}">>}, {16#2067, <<"\\u{2067}">>},
                   {16#2068, <<"\\u{2068}">>}, {16#2069, <<"\\u{2069}">>},
                   {16#2028, <<"\\u{2028}">>}, {16#2029, <<"\\u{2029}">>},
                   {16#00A0, <<16#00A0/utf8>>}, {16#00E9, <<16#00E9/utf8>>}]).

%% report Appendix E.1, §2.1, §11: Io.show writes a format character,
%% Unicode's category Cf, one beyond U+FFFF among them, as its escape in a
%% string and as a character, `"a\u{FEFF}b"`, `'\u{200B}'`, and a fault's
%% cause writes it so too; a no-break space, category Zs, and U+00E9 are
%% written as themselves. A regression test: Io.show wrote each format
%% character but a bidirectional control as itself, which the eye does not
%% see
show_format_test() ->
    lists:foreach(fun({Char, Written}) ->
                      ?assertEqual({Char, <<"\"a", Written/binary, "b\"">>},
                                   {Char, ern_show:show(string, <<"a", Char/utf8, "b">>)}),
                      ?assertEqual({Char, <<"'", Written/binary, "'">>},
                                   {Char, ern_show:show(char, Char)}),
                      ?assertEqual({Char, <<"a", Written/binary, "b">>},
                                   {Char, ern_show:controls(<<"a", Char/utf8, "b">>, line)})
                  end,
                  [{16#FEFF, <<"\\u{FEFF}">>}, {16#200B, <<"\\u{200B}">>},
                   {16#00AD, <<"\\u{AD}">>}, {16#2060, <<"\\u{2060}">>},
                   {16#200D, <<"\\u{200D}">>}, {16#E0001, <<"\\u{E0001}">>},
                   {16#00A0, <<16#00A0/utf8>>}, {16#00E9, <<16#00E9/utf8>>}]),
    ?assertEqual(<<"\"\\u{FEFF}\\u{FEFF}{}\"">>,
                 ern_show:show(string, <<16#FEFF/utf8, 16#FEFF/utf8, "{}">>)).

%% report Appendix E.1: by the descriptor of the argument's type
by_type_test() ->
    ?assertEqual(<<"'a'">>, ern_show:show(char, $a)),
    %% a negative number with `-` before it; a regression test, written after
    %% the code
    ?assertEqual(<<"#(-1, -2.5)">>, ern_show:show({tuple, [int, float]}, {-1, -2.5})),
    %% an Int alone is written by one conversion, by its descriptor and by
    %% its representation, a negative one and one past a machine word among
    %% them, and so at a depth of 0, since a number is no bracket (report
    %% §11.2); written with the change to the conversion
    ?assertEqual(<<"-12">>, ern_show:show(int, -12)),
    ?assertEqual(<<"-12">>, ern_show:show(any, -12)),
    ?assertEqual(<<"#(-1, [2])">>, ern_show:show(any, {-1, [2]})),
    ?assertEqual(<<"-18446744073709551616">>, ern_show:show(int, -(1 bsl 64))),
    ?assertEqual(<<"7">>, ern_show:show(int, 7, 0, 0)),
    ?assertEqual(<<"[1, -2, ...]">>, ern_show:show({list, int}, [1, -2, 3], 2, 2)),
    ?assertEqual(<<"\"hi\"">>, ern_show:show(string, <<"hi">>)),
    ?assertEqual(<<"<<104, 105>>">>, ern_show:show(bytes, <<"hi">>)),
    ?assertEqual(<<"#(1, true)">>, ern_show:show({tuple, [int, bool]}, {1, true})),
    Snap = {con, <<"Probe">>, [{'Snap', [string, int], [dir, seen]}]},
    ?assertEqual(<<"Probe.Snap(dir = \"x\", seen = 2)">>,
                 ern_show:show(Snap, {'Snap', <<"x">>, 2})),
    ?assertEqual(<<"<abstract>">>,
                 ern_show:show({abstract, {con, <<"Probe">>, []}}, {'Stack', []})).

%% report Appendix E.1: a value of a foreign type is written as the host
%% writes its term on one line, `~0tp` of `io_lib:format/2`: a tuple with a
%% binary, a UTF-8 binary as `<<"åäö"/utf8>>`, and a foreign value inside
%% an Ernest value, which its type writes around it; an Ernest value the
%% term holds is the host's term for it (report §12.2)
foreign_term_test() ->
    ?assertEqual(<<"{matrix,2,2,<<0,1,0,2>>}">>,
                 ern_show:show(foreign, {matrix, 2, 2, <<0, 1, 0, 2>>})),
    ?assertEqual(<<"<<\"åäö\"/utf8>>"/utf8>>, ern_show:show(foreign, <<"åäö"/utf8>>)),
    %% the host's printable range is Latin-1, and text beyond it is its bytes
    ?assertEqual(<<"<<230,151,165,230,156,172>>">>, ern_show:show(foreign, <<"日本"/utf8>>)),
    ?assertEqual(<<"[{ok,<<\"x\">>}, 1]">>,
                 ern_show:show({list, foreign}, [{ok, <<"x">>}, 1])),
    ?assertEqual(<<"#(1, {ok,1})">>, ern_show:show({tuple, [int, foreign]}, {1, {ok, 1}})),
    ?assertEqual(<<"{'Some',<<\"x\">>}">>, ern_show:show(foreign, {'Some', <<"x">>})).

%% report Appendix E.1, §2.1, §2.5: a control character, a bidirectional
%% control or a line or a paragraph separator that the host writes as
%% itself in a foreign value's term is written as Ernest's escape for it:
%% the host writes U+202E and U+2028 in an atom as themselves, which are
%% written `\u{202E}` and `\u{2028}`. What the host escapes stays its
%% escape, U+0085 in an atom `\205`, and so does a backslash it writes
foreign_controls_test() ->
    ?assertEqual(<<"'a\\u{202E}b'">>,
                 ern_show:show(foreign, list_to_atom([$a, 16#202E, $b]))),
    ?assertEqual(<<"'\\u{2028}\\205'">>,
                 ern_show:show(foreign, list_to_atom([16#2028, 16#85]))),
    ?assertEqual(<<"<<\"a\\nb\\\\c\">>">>, ern_show:show(foreign, <<"a\nb\\c">>)).

%% report Appendix E.1, §2.1: a format character that the host writes as
%% itself in a foreign value's term is written as Ernest's escape for it:
%% the host writes U+FEFF in an atom, and U+00AD in a binary of text, as
%% themselves, which are written `\u{FEFF}` and `\u{AD}`. A regression
%% test: the term held them as themselves
foreign_format_test() ->
    ?assertEqual(<<"'a\\u{FEFF}b'">>,
                 ern_show:show(foreign, list_to_atom([$a, 16#FEFF, $b]))),
    ?assertEqual(<<"<<\"a\\u{AD}b\"/utf8>>">>,
                 ern_show:show(foreign, <<"a", 16#AD/utf8, "b">>)).

%% report §11.2: with a length, a foreign value's term is cut by the host,
%% as `~0tP` writes it at the depth the length gives, and with none it is
%% written whole; the depth does not cut it
foreign_cut_test() ->
    Large = binary:copy(<<1>>, 200),
    ?assertEqual(<<"<<1,1,1,1,...>>">>, ern_show:show(foreign, Large, unbounded, 5)),
    ?assertEqual(iolist_to_binary(["<<", lists:join(",", lists:duplicate(200, "1")), ">>"]),
                 ern_show:show(foreign, Large)),
    Nested = [{a, {b, {c}}}],
    ?assertEqual(<<"[{a,{...}}]">>, ern_show:show({list, foreign}, Nested, unbounded, 3)),
    ?assertEqual(<<"[{a,{b,{c}}}]">>, ern_show:show({list, foreign}, Nested, 1, unbounded)).

%% report §11.2, Appendix E.1: with a length, bytes are shown to it and
%% `...` last where they hold more: none, fewer than the length, as many,
%% and one more, by their type and, not being UTF-8, by the representation,
%% a length of 0 among them, which shows `...` alone; with no length, as
%% `:set length 0` gives and Io.show writes, every byte, of none and of
%% more than the shell's hundred
bytes_cut_test() ->
    ?assertEqual(<<"<<>>">>, ern_show:show(bytes, <<>>, 10, 3)),
    ?assertEqual(<<"<<>>">>, ern_show:show(bytes, <<>>, 10, 0)),
    ?assertEqual(<<"<<...>>">>, ern_show:show(bytes, <<1>>, 10, 0)),
    ?assertEqual(<<"<<...>>">>, ern_show:show(any, <<255>>, 10, 0)),
    ?assertEqual(<<"<<0, ...>>">>, ern_show:show(bytes, <<0, 255>>, 10, 1)),
    ?assertEqual(<<"<<>>">>, ern_show:show(bytes, <<>>)),
    ?assertEqual(<<"<<0, 22, 255>>">>, ern_show:show(bytes, <<0, 22, 255>>)),
    ?assertEqual(<<"<<1, 2>>">>, ern_show:show(bytes, <<1, 2>>, 10, 3)),
    ?assertEqual(<<"<<1, 2, 3>>">>, ern_show:show(bytes, <<1, 2, 3>>, 10, 3)),
    ?assertEqual(<<"<<1, 2, 3, ...>>">>, ern_show:show(bytes, <<1, 2, 3, 4>>, 10, 3)),
    ?assertEqual(<<"<<255, 2, 3>>">>, ern_show:show(any, <<255, 2, 3>>, 10, 3)),
    ?assertEqual(<<"<<255, 2, 3, ...>>">>, ern_show:show(any, <<255, 2, 3, 4>>, 10, 3)),
    Whole = iolist_to_binary(["<<", lists:join(", ", lists:duplicate(150, "7")), ">>"]),
    ?assertEqual(Whole, ern_show:show(bytes, binary:copy(<<7>>, 150), 10, unbounded)).

%% report §11.2, Appendix E.1: at the shell's depth and length, 10 and 100,
%% bytes of 1 MB are shown as their first hundred and `...`, by their type
%% and, not being UTF-8, by the representation, within a heap of the bytes'
%% size. A regression test: every byte was listed, two of the host's words
%% each, before the length cut the list, and bytes of 10 MB took the
%% shell's prompt past 2 GB
large_bytes_cut_test() ->
    Bytes = binary:copy(<<255>>, 1000000),
    Shown = iolist_to_binary(["<<", lists:join(", ", lists:duplicate(100, "255")), ", ...>>"]),
    [?assertEqual({Descriptor, Shown},
                  {Descriptor, bounded(byte_size(Bytes),
                                       fun() -> ern_show:show(Descriptor, Bytes, 10, 100) end)})
     || Descriptor <- [bytes, any]].

%% report Appendix E.1, §2.5, §11.2: a text of 1 MB is shown whole, by its
%% type and by the representation, and written as a fault's cause, on one
%% line and on its lines, a text of words and one with escapes in every 8
%% bytes, and bytes of 1 MB are shown whole, each within a heap of the
%% input's size. A regression test: each made a list of every character
%% or byte, two of the host's words each, and 10 MB of text peaked at
%% 2.1 GB and 10 MB of bytes at 4.1 GB
large_text_shown_test() ->
    Count = 1000000 div 8,
    Words = binary:copy(<<"Word é "/utf8>>, Count),
    Dense = binary:copy(<<"a\"b\\", 16#202E/utf8, "\n">>, Count),
    Written = [{Words, <<"\"", Words/binary, "\"">>, Words, Words},
               {Dense, <<"\"", (binary:copy(<<"a\\\"b\\\\\\u{202E}\\n">>, Count))/binary, "\"">>,
                binary:copy(<<"a\"b\\\\u{202E}\\n">>, Count),
                binary:copy(<<"a\"b\\\\u{202E}\n">>, Count)}],
    [?assertEqual({Shown, Shown, Line, Lines},
                  {bounded(byte_size(Text), fun() -> ern_show:show(string, Text) end),
                   bounded(byte_size(Text), fun() -> ern_show:show(any, Text) end),
                   bounded(byte_size(Text), fun() -> ern_show:controls(Text, line) end),
                   bounded(byte_size(Text), fun() -> ern_show:controls(Text, lines) end)})
     || {Text, Shown, Line, Lines} <- Written],
    Bytes = binary:copy(<<255>>, 1000000),
    ?assertEqual(<<"<<", (binary:copy(<<"255, ">>, 999999))/binary, "255>>">>,
                 bounded(byte_size(Bytes), fun() -> ern_show:show(bytes, Bytes) end)).

%% What Show answers, run in a process of its own that the host ends where
%% its heap passes Size bytes, or why the process ended otherwise, `killed`
%% where the host ended it. A binary the process refers to is the host's,
%% outside its heap, and is not counted.
bounded(Size, Show) ->
    Limit = #{size => Size div erlang:system_info(wordsize), kill => true, error_logger => false},
    {Pid, Monitor} = spawn_opt(fun() -> exit({answered, Show()}) end,
                               [monitor, {max_heap_size, Limit}]),
    receive
        {'DOWN', Monitor, process, Pid, {answered, Answer}} -> Answer;
        {'DOWN', Monitor, process, Pid, Reason} -> Reason
    end.

%% report Appendix E.1: a `Set` of `Bool` prints its elements ascending,
%% `false` before `true`, by its descriptor, and a `Map` with `Bool` keys
%% its pairs so, by the descriptor and by the representation alone; report
%% §12.2: by the representation alone a set is the host's map from each
%% element to []. A regression test, written after the code; the order of
%% the other types the sentence names is not covered here
bool_ascending_test() ->
    Set = sets:from_list([true, false]),
    ?assertEqual(<<"Set.fromList([false, true])">>, ern_show:show({set, bool}, Set)),
    ?assertEqual(<<"Map.fromList([#(false, []), #(true, [])])">>, ern_show:show(any, Set)),
    Map = #{true => 1, false => 0},
    ?assertEqual(<<"Map.fromList([#(false, 0), #(true, 1)])">>,
                 ern_show:show({map, bool, int}, Map)),
    ?assertEqual(<<"Map.fromList([#(false, 0), #(true, 1)])">>, ern_show:show(any, Map)).

%% report Appendix E.1: a constructor outside the prelude is written as code
%% outside its module writes it, under its module's namespace, at any
%% depth, and the prelude's by its name alone. A regression test, written
%% after the code: every constructor was its name alone, which `Timeout`
%% cannot be typed back as; it does not cover the descriptors the emitter
%% and the shell's describer make, which their own tests read
qualified_constructor_test() ->
    Error = {con, <<"Io">>, [{'Timeout', []}, {'Other', [string]}]},
    Option = {con, none, [{'None', []}, {'Some', [Error]}]},
    ?assertEqual(<<"Io.Timeout">>, ern_show:show(Error, 'Timeout')),
    ?assertEqual(<<"Some(Io.Other(\"x\"))">>,
                 ern_show:show(Option, {'Some', {'Other', <<"x">>}})),
    ?assertEqual(<<"None">>, ern_show:show(Option, 'None')),
    Nested = {con, <<"Net.Http">>, [{'Pair', [Error, Error], [left, right]}]},
    ?assertEqual(<<"Net.Http.Pair(left = Io.Timeout, right = Io.Timeout)">>,
                 ern_show:show(Nested, {'Pair', 'Timeout', 'Timeout'})).

%% report Appendix E.1, E.21: a process of this node by its number on its
%% node after a dot, and an address as the process behind it, through
%% every adapted address
identity_test() ->
    Pid = list_to_pid("<0.84.0>"),
    ?assertEqual(<<"<process.84>">>, ern_show:show(process, Pid)),
    ?assertEqual(<<"<address.84>">>, ern_show:show({address, any, <<>>, none}, Pid)),
    ?assertEqual(<<"<address.84>">>,
                 ern_show:show({address, any, <<>>, none}, ern_rt:adapted(Pid, fun(X) -> X end))),
    %% and where the type is a variable, by the representation. A
    %% regression test: an adapted address read as a tuple,
    %% `#(adapted, <function>, <address 84>)`
    ?assertEqual(<<"<address.84>">>, ern_show:show(any, ern_rt:adapted(Pid, fun(X) -> X end))).

%% report Appendix E.1, §8.3, §8.4: a process of another node by its peer's
%% name before its number, the name as this node's configuration lists it,
%% and an address as the process behind it does: the peer's process's own,
%% one adapted over it, and one foreign code gave, a check of this node
%% held with the process behind it; each by its descriptor and by the
%% representation
peer_identity_test() ->
    Node = ern_carrier:name(<<"the store's key">>),
    Pid = pid_of(Node, 84),
    Adapted = ern_rt:adapted(Pid, fun(X) -> X end),
    Given = {foreign, list_to_pid("<0.90.0>"), Pid, int, #{}},
    listed([{<<"store">>, Node}],
           fun() ->
               ?assertEqual(<<"<process.store.84>">>, ern_show:show(process, Pid)),
               [?assertEqual(<<"<address.store.84>">>, ern_show:show(Descriptor, Address))
                || Descriptor <- [{address, any, <<>>, none}, any],
                   Address <- [Pid, Adapted, Given]]
           end).

%% report Appendix E.1: a peer's name written as it stands in the
%% configuration, a dot, a space or a letter beyond ASCII in it too
name_as_listed_test() ->
    [Dotted, Spaced, Swedish] = [ern_carrier:name(Key) || Key <- [<<"a">>, <<"b">>, <<"c">>]],
    listed([{<<"eu.store">>, Dotted}, {<<"the store">>, Spaced}, {<<"förråd"/utf8>>, Swedish}],
           fun() ->
               ?assertEqual(<<"<process.eu.store.84>">>,
                            ern_show:show(process, pid_of(Dotted, 84))),
               ?assertEqual(<<"<address.the store.7>">>, ern_show:show(any, pid_of(Spaced, 7))),
               ?assertEqual(<<"<process.förråd.84>"/utf8>>,
                            ern_show:show(process, pid_of(Swedish, 84)))
           end).

%% report Appendix E.1, §12.5: a process of a node this node's
%% configuration does not list, a peer a reload removed among them, by the
%% node's key's digest for the name, as a node's lines name such a node,
%% and an address as the process behind it does
unlisted_identity_test() ->
    Key = <<"a removed peer's key">>,
    Pid = pid_of(ern_carrier:name(Key), 84),
    Adapted = ern_rt:adapted(Pid, fun(X) -> X end),
    Digest = binary:encode_hex(crypto:hash(sha256, Key), lowercase),
    listed([],
           fun() ->
               ?assertEqual(<<"<process.", Digest/binary, ".84>">>, ern_show:show(process, Pid)),
               ?assertEqual(<<"<address.", Digest/binary, ".84>">>,
                            ern_show:show({address, any, <<>>, none}, Adapted))
           end).

%% The process numbered Number on Node, as the external term format writes
%% a process of another node (NEW_PID_EXT), its node's name a UTF-8 atom.
pid_of(Node, Number) ->
    Name = atom_to_binary(Node),
    binary_to_term(<<131, 88, 118, (byte_size(Name)):16, Name/binary, Number:32, 0:32, 1:32>>).

%% Test run with this node listing Peers, {Name, Node}, as the carrier lists
%% them (ern_peer:configure/2), and none listed after it, as a node started
%% without `--config-dir` lists none.
listed(Peers, Test) ->
    ok = ern_peer:configure(Peers, #{}),
    try
        Test()
    after
        ok = ern_peer:configure([], #{})
    end.

%% report Appendix E.1: a value reads by the representation, and as the
%% host writes its term where it reads as none of Ernest's forms; an
%% improper list, which only foreign code can make, is one such
representation_test() ->
    ?assertEqual(<<"97">>, ern_show:show(any, $a)),
    ?assertEqual(<<"[1, 2]">>, ern_show:show(any, [1, 2])),
    ?assertEqual(<<"[1|2]">>, ern_show:show(any, [1 | 2])),
    ?assertEqual(<<"#(ok, 1)">>, ern_show:show(any, {ok, 1})),
    ?assertEqual(<<"Ready(1)">>, ern_show:show(any, {'Ready', 1})),
    ?assertEqual(<<"false">>, ern_show:show(any, false)).
