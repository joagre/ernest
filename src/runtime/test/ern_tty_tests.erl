%% Report Appendix E.16: the keys, decoded from what a terminal sends. The
%% reading itself needs a terminal; the decoding does not.
-module(ern_tty_tests).

-include_lib("eunit/include/eunit.hrl").

%% report Appendix E.16, §12.1: a character, Enter's carriage return or line
%% feed among them, the arrows, and Escape
decode_test() ->
    ?assertEqual({[{'Key', $a}, {'Key', $b}], []}, ern_tty:decode("ab")),
    ?assertEqual({[{'Key', $\n}, {'Key', $\r}, {'Key', 127}, {'Key', $\t}], []},
                 ern_tty:decode("\n\r\x7f\t")),
    ?assertEqual({['ArrowUp', 'ArrowDown', 'ArrowRight', 'ArrowLeft'], []},
                 ern_tty:decode("\e[A\e[B\e[C\e[D")),
    ?assertEqual({[{'Key', $x}, 'ArrowUp'], []}, ern_tty:decode("x\e[A")),
    ?assertEqual({['Escape', {'Key', $z}], []}, ern_tty:decode("\ez")),
    ?assertEqual({[{'Key', 16#E9}], []}, ern_tty:decode([16#E9])).

%% report Appendix E.16: an escape that may still grow into an arrow waits for the
%% rest, and the caller passes what is left back in
partial_sequence_test() ->
    ?assertEqual({[], "\e"}, ern_tty:decode("\e")),
    ?assertEqual({[], "\e["}, ern_tty:decode("\e[")),
    {[], Rest} = ern_tty:decode("\e["),
    ?assertEqual({['ArrowUp'], []}, ern_tty:decode(Rest ++ "A")),
    %% report Appendix E.16: a sequence Appendix E.16 does not name is the Escape key and the
    %% characters after it, which is how Meta and the page keys arrive
    ?assertEqual({['Escape', {'Key', $[}, {'Key', $5}, {'Key', $~}], []},
                 ern_tty:decode("\e[5~")).

%% report §12.1: Escape is delivered once no escape sequence can still
%% follow it, so what waits is flushed when the pause passes
flush_test() ->
    ?assertEqual(['Escape'], ern_tty:flush("\e")),
    ?assertEqual(['Escape', {'Key', $[}], ern_tty:flush("\e[")),
    ?assertEqual([], ern_tty:flush("")),
    %% a sequence that did arrive whole is decoded, not flushed
    ?assertEqual({['ArrowUp'], []}, ern_tty:decode("\e[A")).

%% report §12.1, Appendix E.16: the terminal's process delivers each key as an
%% `Event`, a lone Escape after the pause and an arrow at once; ern_rt:send
%% needs a run, so this one has one
escape_pause_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Tty = ern_rt:system_process(terminal),
               %% report §12.1: the subscription is answered once the mode is set
               subscribe(Tty),
               %% as the reader sends them: the arrow whole, the escape alone
               Tty ! {chars, "\e[A"},
               receive Arrow -> Self ! {k1, Arrow} end,
               Tty ! {chars, "\e"},
               receive Escape -> Self ! {k2, Escape} end
           end, <<"main">>, #{stdout => fun(_) -> ok end, keys => fun silent/0}),
    ?assertEqual('ArrowUp', wait(k1)),
    ?assertEqual('Escape', wait(k2)).

%% report §12.1: a process holds one subscription, and a second replaces
%% the first, its wrap from then on. A regression test: each call added the
%% address again, and every key arrived once for each.
second_subscription_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Tty = ern_rt:system_process(terminal),
               subscribe(Tty),
               Wrapped = ern_rt:adapted(ern_rt:self(), fun(Event) -> {again, Event} end),
               ern_rt:call(Tty, fun(Reply) -> {'Subscribe', Wrapped, Reply} end, 5000),
               %% a key delivered twice would come before the second key
               Tty ! {chars, "a"},
               First = receive FirstMessage -> FirstMessage end,
               Tty ! {chars, "b"},
               Second = receive SecondMessage -> SecondMessage end,
               Self ! {got, [First, Second]}
           end, <<"main">>, #{stdout => fun(_) -> ok end, keys => fun silent/0}),
    ?assertEqual([{again, {'Key', $a}}, {again, {'Key', $b}}], wait(got)).

%% report §6.9, Appendix E.16, E.21: the terminal's wrap acts for its
%% subscriber, as every wrap acts for the process it delivers to:
%% Process.current there is the subscriber, and not the courier that
%% applies it. A regression test, written after the code (the log's
%% *Before the Tag, the Last Builds*): the courier was nobody's
wrap_acts_for_its_subscriber_test() ->
    Self = self(),
    Process = ern_named:functions('ern@process'),
    ok = ern_rt:run_main(
           fun() ->
               Tty = ern_rt:system_process(terminal),
               subscribe(Tty, fun(Event) ->
                                  {current, Process(current)(), erlang:self(), Event}
                              end),
               Tty ! {chars, "a"},
               {Current, Applier} = receive {current, C, A, _} -> {C, A} end,
               Self ! {current, {Current =:= erlang:self(), Applier =/= erlang:self()}}
           end, <<"main">>, #{stdout => fun(_) -> ok end, keys => fun silent/0}),
    ?assertEqual({true, true}, wait(current)).

%% report §12.1, §8.6: a subscription ends when its process dies, so the
%% keys stop being a source that can deliver, and a program left waiting
%% on nothing is found deadlocked. A regression test: a dead subscriber
%% stayed in the list, and the program waited for ever.
dead_subscriber_test_() ->
    {timeout, 10, fun dead_subscriber/0}.

dead_subscriber() ->
    Never = fun() -> receive after infinity -> eof end end,
    ?assertMatch({fault, <<"deadlock">>, _},
                 ern_rt:run_main(
                   fun() ->
                       Tty = ern_rt:system_process(terminal),
                       Child = ern_rt:spawn(fun() -> subscribe(Tty) end, <<"c">>),
                       ern_rt:monitor(Child, fun(Down) -> {down, Down} end),
                       receive {down, _} -> ok end,
                       ern_waits:forever()
                   end, <<"main">>, #{stdout => fun(_) -> ok end, keys => Never})).

%% What the program sent the test before it ended: ern_rt:run_main/3 has
%% returned, so the message is in the mailbox already or never comes.
wait(Tag) ->
    receive {Tag, Value} -> Value after 0 -> timeout end.

%% report §12.1: the keys are UTF-8 whatever the host's locale, a
%% character cut across two reads is one key, and keys that are not UTF-8
%% end the program with its entry process's fault
utf8_keys_test() ->
    Self = self(),
    Cut = ern_rt_tests:queued_input([<<195>>, <<169>>], fun silent/0),
    ok = ern_rt:run_main(fun() ->
                             subscribe(ern_rt:system_process(terminal)),
                             receive Key -> Self ! {key, Key} end
                         end, <<"main">>, #{stdout => fun(_) -> ok end, keys => Cut}),
    ?assertEqual({'Key', 16#e9}, wait(key)),
    ?assertMatch({fault, <<"the standard input is not UTF-8">>, _},
                 ern_rt:run_main(fun() ->
                                     subscribe(ern_rt:system_process(terminal)),
                                     receive never -> ok end
                                 end, <<"main">>,
                                 #{stdout => fun(_) -> ok end, keys => fun() -> <<"a", 255>> end})).

%% report §12.1, Appendix E.16: where standard input is not a terminal a
%% subscription is refused with Left(NotATerminal) and claims nothing, so
%% a line can still be read, and the size is still asked of the output
not_a_terminal_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               %% the terminal's process as the runtime starts it where no
               %% keys can come
               Tty = erlang:spawn(fun() -> ern_tty:loop(fun silent/0, false) end),
               Subscribe = fun(Reply) -> {'Subscribe', Self, Reply} end,
               Self ! {answer, ern_rt:call_forever(Tty, Subscribe)},
               ReadLine = fun(Reply) -> {'ReadLine', Reply} end,
               Self ! {line, ern_rt:call_forever(ern_rt:system_process(stdin), ReadLine)},
               exit(Tty, kill)
           end, <<"main">>, #{stdout => fun(_) -> ok end, stdin => fun() -> "line\n" end}),
    ?assertEqual({'Left', 'NotATerminal'}, wait(answer)),
    ?assertEqual({'Some', <<"line">>}, wait(line)).

%% report §8.6, §12.1: keys whose read answers the end of input, or fails,
%% a terminal hung up under the program, end it as a stream that can no
%% longer be written does, with no fault, though its entry process waits
%% for ever. A regression test: before it, the end of input closed the
%% keys and the program was found deadlocked, and a failed read ended it
%% so too; the terminal's harness holds the host's own hangup
%% (ern_terminal_tests).
keys_at_end_of_input_test() ->
    Program = fun() -> subscribe(ern_rt:system_process(terminal)), ern_waits:forever() end,
    ?assertEqual({gone, terminal},
                 ern_rt:run_main(Program, <<"main">>,
                                 #{stdout => fun(_) -> ok end, keys => fun() -> eof end})),
    ?assertEqual({gone, terminal},
                 ern_rt:run_main(Program, <<"main">>,
                                 #{stdout => fun(_) -> ok end,
                                   keys => fun() -> {error, eio} end})).

%% report §12.1, §12.5: a first subscription whose input a full table of
%% ports leaves no room to open answers the host's refusal, and claims
%% nothing, so a line can still be read. The terminal's process is one of
%% the test's, whose input the host always refuses. A regression test,
%% written after the code, which the old code failed: the subscription was
%% granted, and its first read faulted the entry process
first_input_refused_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Tty = erlang:spawn(fun() ->
                                      ern_tty:loop(fun() -> erlang:error(system_limit) end, true)
                                  end),
               Self ! {answer, subscribe(Tty)},
               ReadLine = fun(Reply) -> {'ReadLine', Reply} end,
               Self ! {line, ern_rt:call_forever(ern_rt:system_process(stdin), ReadLine)},
               exit(Tty, kill)
           end, <<"main">>, #{stdout => fun(_) -> ok end, stdin => fun() -> "line\n" end}),
    Refused = {'Left', {'Other', <<"a system limit was hit, probably not enough ports">>}},
    ?assertEqual({'Some', Refused}, wait(answer)),
    ?assertEqual({'Some', <<"line">>}, wait(line)).

%% report §12.1, §12.5: a key a full table of ports leaves no room to read
%% after the subscription faults the entry process: the subscription is
%% granted, the first input, opened at the subscription, giving its key,
%% whose delivery races the end, and the next is refused. A regression
%% test, written after the code, which the old code passed too; the
%% terminal's harness cannot make the host refuse a read after the first,
%% since the first gives its port back as it ends.
%%
%% The fault can end the entry process before it has run on from its call
%% with the answer in its mailbox, as the host may run the reader, the
%% runner and the killer first, and the report orders no answer before the
%% fault; so the answer is taken on its way, by a process of the test's own
%% outside the run (answer_passed_on/2)
key_after_subscription_unreadable_test() ->
    Self = self(),
    Open = fun() ->
               case erlang:put(opened, true) of
                   undefined ->
                       Reader = erlang:self(),
                       erlang:spawn_link(fun() -> Reader ! {erlang:self(), {data, <<"a">>}} end);
                   true ->
                       erlang:error(system_limit)
               end
           end,
    ?assertMatch({fault, <<"the standard input could not be read: system_limit">>, _},
                 ern_rt:run_main(
                   fun() ->
                       Tty = erlang:spawn(fun() -> ern_tty:loop(Open, true) end),
                       Self ! {tty, Tty},
                       _ = subscribe(answer_passed_on(Self, Tty)),
                       ern_waits:forever()
                   end, <<"main">>, #{stdout => fun(_) -> ok end})),
    Answer = receive {answer, Answered} -> Answered end,
    exit(wait(tty), kill),
    ?assertEqual({'Right', 'Unit'}, Answer).

%% A process of the test's own, outside the run, which no end of the run
%% ends: it passes a subscription on to Tty, tells Test Tty's answer, and
%% then gives the answer to the subscriber, whose end may have come first.
answer_passed_on(Test, Tty) ->
    erlang:spawn(fun() ->
                     receive
                         {'Subscribe', Address, Reply} ->
                             Passed = erlang:alias(),
                             Tty ! {'Subscribe', Address, {Passed, erlang:self()}},
                             Answer = receive {Passed, answered, Answered} -> Answered end,
                             Test ! {answer, Answer},
                             ern_rt:answer(Reply, Answer)
                     end
                 end).

%% report §12.1: a terminal whose mode cannot be set, since the host has no
%% stty, refuses the subscription naming why, and keys that come from no
%% terminal need no mode. A regression test, written after the code, under
%% which the subscription was granted with no mode set; it does not cover
%% the subscription's answer, since no test can take the system's stty away
no_stty_test() ->
    ?assertEqual({refused, {'Left', {'Other', <<"the terminal's mode could not be set:"
                                                " no stty at /bin/stty or /usr/bin/stty">>}}},
                 ern_tty:holder(true, false)),
    ?assertEqual({ok, none}, ern_tty:holder(false, false)),
    ?assertEqual(ok, ern_tty:raw_mode(none)).

%% report §12.1: a terminal whose settings stty cannot read refuses the
%% subscription with stty's words of why; the holder is given a stty of
%% the test's own, which reads and sets nothing. A regression test, written
%% after the code, under which the subscription was granted with no mode
%% set
unreadable_settings_test() ->
    Stty = fake_stty(ern_helpers:tmp("ern_tty_unreadable_"),
                     "echo \"stty: 'standard input': Inappropriate ioctl for device\" >&2\n"
                     "exit 1\n"),
    {ok, Holder} = ern_tty:holder(true, Stty),
    ?assertEqual({refused, {'Left', {'Other', <<"the terminal's mode could not be set: stty:"
                                                " 'standard input': Inappropriate ioctl for"
                                                " device">>}}},
                 ern_tty:raw_mode(Holder)).

%% report §12.1: a terminal whose mode stty cannot set refuses the
%% subscription with stty's words of why, and the settings it read are
%% given back first; the test's stty writes down each call. A regression
%% test, written after the code, under which the subscription was granted
unset_mode_given_back_test() ->
    Dir = ern_helpers:tmp("ern_tty_unset_"),
    Calls = filename:join(Dir, "calls"),
    Stty = fake_stty(Dir,
                     ["echo \"$*\" >> '", Calls, "'\n"
                      "case \"$1\" in\n"
                      "  -g) echo saved;;\n"
                      "  raw) echo 'stty: unable to perform all requested operations' >&2;"
                      " exit 1;;\n"
                      "esac\n"]),
    {ok, Holder} = ern_tty:holder(true, Stty),
    ?assertEqual({refused, {'Left', {'Other', <<"the terminal's mode could not be set: stty:"
                                                " unable to perform all requested"
                                                " operations">>}}},
                 ern_tty:raw_mode(Holder)),
    ?assertEqual({ok, <<"-g\nraw -echo opost\nsaved\n">>}, file:read_file(Calls)).

%% report §8.6, §12.1, §12.4: the holder gives the settings back as stty
%% does, and, told `now`, as an end at once tells it, by stty's `-drain`,
%% which waits for nothing written to go out, or as stty does where stty
%% refuses the setting; the test's stty writes down each call. A
%% regression test, written after the code: it does not cover a terminal
%% that takes nothing, which the terminal tests do
holder_gives_back_test_() ->
    [?_assertEqual(<<"-g\nraw -echo opost\nsaved\n">>, given_back(<<"done\n">>, "")),
     ?_assertEqual(<<"-g\nraw -echo opost\n-drain saved\n">>, given_back(<<"now\n">>, "")),
     ?_assertEqual(<<"-g\nraw -echo opost\n-drain saved\nsaved\n">>,
                   given_back(<<"now\n">>, "  -drain) exit 1;;\n"))].

%% The calls a holder made of the test's stty, told to hold and then Word,
%% the stty refusing what Refused says.
given_back(Word, Refused) ->
    Dir = ern_helpers:tmp("ern_tty_given_back_"),
    Calls = filename:join(Dir, "calls"),
    Stty = fake_stty(Dir, ["echo \"$*\" >> '", Calls, "'\n"
                           "case \"$1\" in\n"
                           "  -g) echo saved;;\n", Refused,
                           "esac\n"]),
    {ok, Holder} = ern_tty:holder(true, Stty),
    true = port_command(Holder, <<"hold\n">>),
    held(Holder, <<>>),
    true = port_command(Holder, Word),
    receive {Holder, {exit_status, 0}} -> ok end,
    {ok, Made} = file:read_file(Calls),
    Made.

%% The holder's word that it holds, read to its end.
held(Holder, Said) ->
    case Said of
        <<"held\n">> -> ok;
        _ -> receive {Holder, {data, Bytes}} -> held(Holder, <<Said/binary, Bytes/binary>>) end
    end.

%% A stty of a test's own, a shell script of Body, written in Dir.
fake_stty(Dir, Body) ->
    Path = filename:join(Dir, "stty"),
    ok = file:write_file(Path, ["#!/bin/sh\n", Body]),
    ok = file:change_mode(Path, 8#755),
    Path.

%% report §12.1: the terminal applies each subscriber's wrap itself, in
%% order, so a wrap that does not finish delays that subscriber's keys and
%% no other's
couriers_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Tty = ern_rt:system_process(terminal),
               EntryProcess = self(),
               Endless = fun(Event) -> receive after infinity -> Event end end,
               Stuck = ern_rt:spawn(fun() ->
                                        subscribe(Tty, Endless),
                                        EntryProcess ! stuck_subscribed,
                                        receive never -> ok end
                                    end, <<"stuck">>),
               %% its subscription answered, or its end, a fault in its call
               %% among the ways
               ern_rt:monitor(Stuck, fun(Down) -> {stuck_ended, Down} end),
               receive
                   stuck_subscribed -> ok;
                   {stuck_ended, Down} -> error({stuck_ended, Down})
               end,
               subscribe(Tty, fun(Event) -> {key, Event} end),
               Tty ! {chars, "ab"},
               Keys = [receive {key, FirstKey} -> FirstKey end,
                       receive {key, SecondKey} -> SecondKey end],
               Self ! {keys, Keys},
               ern_rt:kill(Stuck)
           end, <<"main">>, #{stdout => fun(_) -> ok end, keys => fun silent/0}),
    ?assertEqual([{'Key', $a}, {'Key', $b}], wait(keys)).

%% report §6.9, §12.1: a restart ends the process's subscription to the
%% terminal, so a key typed in the new run does not reach it. A regression
%% test: the subscription stood, and the key arrived
restart_ends_subscription_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Tty = ern_rt:system_process(terminal),
               EntryProcess = erlang:self(),
               Restarted = fun() ->
                               case get(ran) of
                                   undefined ->
                                       put(ran, true),
                                       Self ! {subscribed, subscribe(Tty)},
                                       error(crash);
                                   true ->
                                       Tty ! {chars, "a"},
                                       ern_rt:timed(),
                                       Got = receive Key -> Key after 300 -> none end,
                                       ern_rt:untimed(),
                                       EntryProcess ! {got, Got}
                               end
                           end,
               _ = ern_rt:spawn(ern_rt:restarting({'RestartLimit', 1, 60000}, Restarted),
                                <<"worker">>),
               receive {got, Got} -> Self ! {got, Got} end
           end, <<"main">>,
           #{stdout => fun(_) -> ok end, stderr => fun(_) -> ok end, keys => fun silent/0}),
    %% the subscription was granted, so the key it no longer gets is the
    %% restart's doing; a regression test, the answer was not looked at
    ?assertEqual({'Some', {'Right', 'Unit'}}, wait(subscribed)),
    ?assertEqual(none, wait(got)).

%% report §6.9, §12.1: a subscription ends with its process, and so does a
%% call its wrap makes in the courier, the call's records dropped as its
%% own end of the call drops them: the callee's row goes. A regression
%% test, written after the code (the log's *The Sitting on §8.6's
%% Bookkeeping*, where the courier came to be ended through
%% ern_rt:killed/2): ended by the host's kill, the courier left the row for
%% the program's life. It does not cover a subscriber's restart, which ends
%% the subscription the same way (unsubscribe/3), nor the caller's CALL
%% key, which goes with the courier's process
unsubscribe_ends_a_wraps_call_test() ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               Tty = ern_rt:system_process(terminal),
               EntryProcess = erlang:self(),
               %% a callee that keeps the request's reply and never answers
               Callee = ern_rt:spawn(fun() ->
                                         receive {ask, _Reply} -> EntryProcess ! asked end,
                                         receive never -> ok end
                                     end, <<"callee">>),
               Wrap = fun(_Event) ->
                          EntryProcess ! {courier, erlang:self()},
                          ern_rt:call_forever(Callee, fun(Reply) -> {ask, Reply} end)
                      end,
               Subscriber = ern_rt:spawn(fun() ->
                                             subscribe(Tty, Wrap),
                                             EntryProcess ! subscribed,
                                             receive never -> ok end
                                         end, <<"subscriber">>),
               receive subscribed -> ok end,
               Tty ! {chars, "a"},
               Courier = receive {courier, Pid} -> Pid end,
               %% the call is noted before its request is sent
               %% (ern_rt:call_forever/3)
               receive asked -> ok end,
               Row = {ern_rt:process_of(Callee), Courier},
               Noted = ets:member(ern_callees, Row),
               MonitorRef = erlang:monitor(process, Courier),
               ern_rt:kill(Subscriber),
               receive {'DOWN', MonitorRef, process, Courier, _} -> ok end,
               Self ! {rows, {Noted, ets:member(ern_callees, Row)}},
               ern_rt:kill(Callee)
           end, <<"main">>, #{stdout => fun(_) -> ok end, keys => fun silent/0}),
    ?assertEqual({true, false}, wait(rows)).

%% A terminal's key reader that never reads a key, a terminal at which
%% nothing is typed, so that a test's keys are the ones it sends the
%% terminal's process itself.
silent() ->
    receive after infinity -> eof end.

%% Report §12.1: `Subscribe` carries a reply, answered once the terminal is
%% in the mode the keys need.
subscribe(Tty) ->
    Self = ern_rt:self(),
    ern_rt:call(Tty, fun(Reply) -> {'Subscribe', Self, Reply} end, 5000).

subscribe(Tty, Wrap) ->
    Address = ern_rt:adapted(ern_rt:self(), Wrap),
    ern_rt:call(Tty, fun(Reply) -> {'Subscribe', Address, Reply} end, 5000).

%% report §12.1, Appendix E.16: a paste is one event and not the keys of its
%% characters, its line endings are line feeds whichever the terminal
%% sends, and what has arrived of a paste waits for the end the terminal
%% puts after it, however small the pieces the reader hands over
paste_test() ->
    ?assertEqual({[{'Pasted', <<"ab">>}], []}, ern_tty:decode("\e[200~ab\e[201~")),
    ?assertEqual({[{'Pasted', <<"a\nb">>}], []}, ern_tty:decode("\e[200~a\rb\e[201~")),
    ?assertEqual({[{'Pasted', <<"a\nb">>}], []}, ern_tty:decode("\e[200~a\r\nb\e[201~")),
    %% what follows a paste is read as keys again
    ?assertEqual({[{'Pasted', <<"x">>}, {'Key', $\r}], []}, ern_tty:decode("\e[200~x\e[201~\r")),
    %% a read may end anywhere in a paste, so each piece waits, and the
    %% paste is read on from where it stopped, a line ending and its end
    %% split between pieces among them
    Pending = lists:foldl(fun(Char, Buffer) ->
                              {[], Left} = ern_tty:more(Buffer, [Char]),
                              Left
                          end, [], "\e[200~h\r\ni\e[20"),
    ?assertEqual({[{'Pasted', <<"h\ni">>}, {'Key', $x}], []},
                 ern_tty:more(Pending, "1~x")),
    ?assertEqual([{'Pasted', <<"h\ni\e[20">>}], ern_tty:flush(Pending)).

%% report §12.1: a paste whose end does not come ends when no more of it
%% arrives, what came of it being the paste, and an end that comes after it
%% is nothing, a piece of it waiting as the whole of it would. A regression
%% test: the paste waited for its end for good, and took in every key after
%% it
unended_paste_test() ->
    {[], Pending} = ern_tty:more([], "\e[200~hi"),
    ?assertEqual([{'Pasted', <<"hi">>}], ern_tty:flush(Pending)),
    ?assertEqual({[{'Key', $x}], []}, ern_tty:decode("\e[201~x")),
    ?assertEqual({[], "\e[201"}, ern_tty:decode("\e[201")).
