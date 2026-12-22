-module(ern@services).

-dialyzer(no_return).

-export(['$6'/0,
         '$7'/0,
         '$9'/0,
         '$11'/0,
         '$13'/0,
         '$init'/0,
         '$6.init'/0,
         '$7.init'/0,
         '$9.init'/0,
         '$11.init'/0,
         '$spawned'/2]).

%% Services.services
'$6'() -> ern_rt:binding({ern@services, '$6'}).

%% Services.store
'$7'() -> ern_rt:binding({ern@services, '$7'}).

%% Services.storing
'$8'(Stock_1) ->
    begin
        ern_rt:at_receive(),
        receive
            '$ern_restart' -> ern_rt:restart_now();
            {'$ern_fault', Fault_9} -> erlang:throw(Fault_9);
            {'Change', Key_2, By_3, Reply_4} ->
                Held_5 = '$23'(Stock_1, Key_2),
                case Held_5 + By_3 < 0 of
                    true ->
                        Wanted_6 = -By_3,
                        try ern_rt:fault(<<Key_2/binary, ": cannot take ",
                                           (erlang:integer_to_binary(Wanted_6))/binary,
                                           " of ",
                                           (erlang:integer_to_binary(Held_5))/binary>>)
                        after
                            ok
                        end;
                    false ->
                        ern_rt:answer(Reply_4, Held_5 + By_3),
                        '$8'(ern@map:'$4'(Stock_1, Key_2, Held_5 + By_3))
                end;
            {'Get', Key_7, Reply_8} ->
                ern_rt:answer(Reply_8, '$23'(Stock_1, Key_7)),
                '$8'(Stock_1)
        end
    end.

%% Services.ids
'$9'() -> ern_rt:binding({ern@services, '$9'}).

%% Services.counting
'$10'(Next_10) ->
    begin
        ern_rt:at_receive(),
        receive
            '$ern_restart' -> ern_rt:restart_now();
            {'$ern_fault', Fault_12} -> erlang:throw(Fault_12);
            {'NextId', Reply_11} ->
                ern_rt:answer(Reply_11, Next_10),
                '$10'(Next_10 + 1)
        end
    end.

%% Services.audit
'$11'() -> ern_rt:binding({ern@services, '$11'}).

%% Services.recording
'$12'(Entries_13) ->
    begin
        ern_rt:at_receive(),
        receive
            '$ern_restart' -> ern_rt:restart_now();
            {'$ern_fault', Fault_16} -> erlang:throw(Fault_16);
            {'Record', Entry_14} -> '$12'(Entries_13 ++ [Entry_14]);
            {'Entries', Reply_15} ->
                ern_rt:answer(Reply_15, Entries_13),
                '$12'(Entries_13)
        end
    end.

%% Services.main
'$13'() ->
    ern_rt:monitor_restarts(begin
                                Argument_17 = '$7'(),
                                try ern_rt:process_of(Argument_17) catch
                                    Class_18:Error_19:Trace_20 ->
                                        ern_boundary:shim_raised(ern_rt,
                                                                 process_of,
                                                                 1,
                                                                 Class_18,
                                                                 Error_19,
                                                                 Trace_20)
                                end
                            end,
                            fun (Argument_21) -> {'StoreDown', Argument_21}
                            end),
    Me_22 = ern_rt:self(),
    _ = ern_rt:spawn(fun () -> '$15'(Me_22) end,
                     <<"Services.main:143">>),
    '$14'(ern@map:'$1'()).

%% Services.serving
'$14'(Known_23) ->
    begin
        ern_rt:at_receive(),
        receive
            '$ern_restart' -> ern_rt:restart_now();
            {'$ern_fault', Fault_35} -> erlang:throw(Fault_35);
            {'Line', Line_24, Reply_25} ->
                Known_26 = '$16'(Line_24, Known_23),
                ern_rt:answer(Reply_25, 'Unit'),
                '$14'(Known_26);
            'InputEnded' -> 'Unit';
            {'StoreDown', {'Down', _, 'Restarted', _}} ->
                Known_29 = ern@map:'$7'(Known_23,
                                        fun (Key_27, Held_28) ->
                                                ern@option:'$4'('$18'(Key_27),
                                                                Held_28)
                                        end),
                ern@io:'$8'(<<"the store restarted, and holds ",
                              ('$25'(Known_29))/binary>>),
                '$14'(Known_29);
            {'StoreDown', Down_30} ->
                Reason_31 = ern_io:show(erlang:element(3, Down_30),
                                        {con,
                                         none,
                                         [{'Returned', []},
                                          {'Killed', []},
                                          {'ProgramEnd', []},
                                          {'Fault', [string]},
                                          {'Unknown', []},
                                          {'Unreachable', []},
                                          {'Restarted', []}]}),
                ern@io:'$8'(<<"the store has ended, past its group's "
                              "limit: ",
                              Reason_31/binary>>),
                try ern_rt:exit_program(1) catch
                    Class_32:Error_33:Trace_34 ->
                        ern_boundary:shim_raised(ern_rt,
                                                 exit_program,
                                                 1,
                                                 Class_32,
                                                 Error_33,
                                                 Trace_34)
                end
        end
    end.

%% Services.readLines
'$15'(Main_36) ->
    case ern@io:'$12'() of
        {'Some', Line_37} ->
            ern_rt:call_forever(Main_36,
                                fun (Reply_38) -> {'Line', Line_37, Reply_38}
                                end,
                                {unit, <<"reply does not match Unit">>}),
            '$15'(Main_36);
        'None' -> ern_rt:send(Main_36, 'InputEnded')
    end.

%% Services.obey
'$16'(Line_39, Known_40) ->
    Command_41 = ern@string:'$16'(Line_39),
    case '$21'(Line_39) of
        {'Some', {'Add', Key_42, Count_43}} ->
            '$17'(Known_40,
                  Key_42,
                  '$19'(Key_42, Count_43, Command_41),
                  Command_41);
        {'Some', {'Take', Key_44, Count_45}} ->
            '$17'(Known_40,
                  Key_44,
                  '$19'(Key_44, -Count_45, Command_41),
                  Command_41);
        {'Some', {'Count', Key_46}} ->
            '$17'(Known_40, Key_46, '$18'(Key_46), Command_41);
        {'Some', 'Audit'} ->
            case '$20'('$11'(),
                       fun (Argument_47) -> {'Entries', Argument_47} end)
                of
                {'Some', Entries_48} ->
                    ern@io:'$8'(<<"audit: ", ('$24'(Entries_48))/binary>>);
                'None' ->
                    ern@io:'$8'(<<Command_41/binary, ": no answer">>)
            end,
            Known_40;
        'None' ->
            ern@io:'$8'(<<"commands: add KEY COUNT, take KEY COUNT, "
                          "count KEY, audit">>),
            Known_40
    end.

%% Services.tellHeld
'$17'(Known_49, Key_50, Answered_51, Command_52) ->
    case Answered_51 of
        {'Some', Count_53} ->
            ern@io:'$8'(<<Key_50/binary, ": ",
                          (erlang:integer_to_binary(Count_53))/binary>>),
            ern@map:'$4'(Known_49, Key_50, Count_53);
        'None' ->
            ern@io:'$8'(<<Command_52/binary, ": no answer">>),
            Known_49
    end.

%% Services.stockOf
'$18'(Key_54) ->
    ern_rt:call('$7'(),
                fun (Reply_55) -> {'Get', Key_54, Reply_55} end,
                5000,
                {int, <<"reply does not match Int">>}).

%% Services.change
'$19'(Key_56, By_57, Command_58) ->
    Answered_60 = ern_rt:call('$7'(),
                              fun (Reply_59) ->
                                      {'Change', Key_56, By_57, Reply_59}
                              end,
                              5000,
                              {int, <<"reply does not match Int">>}),
    ern@option:'$7'(Answered_60,
                    fun (_) ->
                            case '$20'('$9'(),
                                       fun (Argument_61) ->
                                               {'NextId', Argument_61}
                                       end)
                                of
                                {'Some', Id_62} ->
                                    ern_rt:send('$11'(),
                                                {'Record',
                                                 <<"#",
                                                   (erlang:integer_to_binary(Id_62))/binary,
                                                   " ", Command_58/binary>>});
                                'None' ->
                                    ern@io:'$8'(<<Command_58/binary,
                                                  ": no answer">>)
                            end
                    end),
    Answered_60.

%% Services.asked
'$20'(Service_63, Request_64) ->
    case ern_rt:call(Service_63, Request_64, 1000, none) of
        {'Some', Value_65} -> {'Some', Value_65};
        'None' ->
            ern_rt:call(Service_63, Request_64, 1000, none)
    end.

%% Services.parsed
'$21'(Line_66) ->
    case try ern_string:words(Line_66) catch
             Class_67:Error_68:Trace_69 ->
                 ern_boundary:shim_raised(ern_string,
                                          words,
                                          1,
                                          Class_67,
                                          Error_68,
                                          Trace_69)
         end
        of
        [<<"add">>, Key_70, Count_71] ->
            ern@option:'$5'('$22'(Count_71),
                            fun (N_72) -> {'Add', Key_70, N_72} end);
        [<<"take">>, Key_73, Count_74] ->
            ern@option:'$5'('$22'(Count_74),
                            fun (N_75) -> {'Take', Key_73, N_75} end);
        [<<"count">>, Key_76] -> {'Some', {'Count', Key_76}};
        [<<"audit">>] -> {'Some', 'Audit'};
        _ -> 'None'
    end.

%% Services.counted
'$22'(Text_77) ->
    case ern@list:'$15'(try ern_string:to_list(Text_77)
                        catch
                            Class_78:Error_79:Trace_80 ->
                                ern_boundary:shim_raised(ern_string,
                                                         to_list,
                                                         1,
                                                         Class_78,
                                                         Error_79,
                                                         Trace_80)
                        end,
                        fun ern@char:'$1'/1)
        of
        true -> ern@string:'$29'(Text_77);
        false -> 'None'
    end.

%% Services.inStock
'$23'(Stock_81, Key_82) ->
    ern@option:'$4'(try ern_map:get(Stock_81, Key_82) catch
                        Class_83:Error_84:Trace_85 ->
                            ern_boundary:shim_raised(ern_map,
                                                     get,
                                                     2,
                                                     Class_83,
                                                     Error_84,
                                                     Trace_85)
                    end,
                    0).

%% Services.audited
'$24'(Entries_86) ->
    case ern@list:'$3'(Entries_86) of
        true -> <<"none">>;
        false -> ern@string:'$28'(Entries_86, <<", ">>)
    end.

%% Services.stockText
'$25'(Known_87) ->
    case ern@map:'$2'(Known_87) of
        true -> <<"nothing">>;
        false ->
            ern@string:'$28'(ern@list:'$7'(try
                                               maps:to_list(Known_87)
                                           catch
                                               Class_88:Error_89:Trace_90 ->
                                                   ern_boundary:shim_raised(maps,
                                                                            to_list,
                                                                            1,
                                                                            Class_88,
                                                                            Error_89,
                                                                            Trace_90)
                                           end,
                                           fun ({Key_91, Held_92}) ->
                                                   <<Key_91/binary, " ",
                                                     (erlang:integer_to_binary(Held_92))/binary>>
                                           end),
                             <<", ">>)
    end.

'$init'() ->
    ern@services:'$6.init'(),
    ern@services:'$7.init'(),
    ern@services:'$9.init'(),
    ern@services:'$11.init'(),
    ok.

%% the initializer of Services.services
'$6.init'() ->
    ern_rt:initializing(<<"Services.services:89">>),
    persistent_term:put({ern@services, '$6'},
                        ern_rt:spawn(ern@supervisor:'$10'('RestForOne',
                                                          {'RestartLimit',
                                                           3,
                                                           10000}),
                                     <<"Services.services:90">>)).

%% the initializer of Services.store
'$7.init'() ->
    ern_rt:initializing(<<"Services.store:92">>),
    persistent_term:put({ern@services, '$7'},
                        ern_rt:spawn(ern@supervisor:'$28'('$6'(),
                                                          fun () ->
                                                                  '$8'(ern@map:'$1'())
                                                          end),
                                     <<"Services.store:92">>)).

%% the initializer of Services.ids
'$9.init'() ->
    ern_rt:initializing(<<"Services.ids:114">>),
    persistent_term:put({ern@services, '$9'},
                        ern_rt:spawn(ern@supervisor:'$28'('$6'(),
                                                          fun () -> '$10'(1)
                                                          end),
                                     <<"Services.ids:114">>)).

%% the initializer of Services.audit
'$11.init'() ->
    ern_rt:initializing(<<"Services.audit:124">>),
    persistent_term:put({ern@services, '$11'},
                        ern_rt:spawn(ern@supervisor:'$28'('$6'(),
                                                          fun () -> '$12'([])
                                                          end),
                                     <<"Services.audit:124">>)).

'$spawned'('$13', []) -> '$13'().
