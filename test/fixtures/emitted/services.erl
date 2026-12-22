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
                        Asked_6 = -By_3,
                        try ern_rt:fault(<<Key_2/binary, ": cannot take ",
                                           (erlang:integer_to_binary(Asked_6))/binary,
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
                            fun (Argument_21) -> {'Watched', Argument_21} end),
    Me_22 = ern_rt:self(),
    _ = ern_rt:spawn(fun () -> '$15'(Me_22) end,
                     <<"Services.main:138">>),
    '$14'(ern@map:'$1'()).

%% Services.serving
'$14'(Known_23) ->
    begin
        ern_rt:at_receive(),
        receive
            '$ern_restart' -> ern_rt:restart_now();
            {'$ern_fault', Fault_30} -> erlang:throw(Fault_30);
            {'Line', Line_24, Reply_25} ->
                Known_26 = '$16'(Line_24, Known_23),
                ern_rt:answer(Reply_25, 'Unit'),
                '$14'(Known_26);
            'InputEnded' -> 'Unit';
            {'Watched', {'Down', _, 'Restarted', _}} ->
                Known_29 = ern@map:'$7'(Known_23,
                                        fun (Key_27, Held_28) ->
                                                ern@option:'$4'('$18'(Key_27),
                                                                Held_28)
                                        end),
                ern@io:'$8'(<<"the store restarted, and holds ",
                              ('$25'(Known_29))/binary>>),
                '$14'(Known_29)
        end
    end.

%% Services.readLines
'$15'(Main_31) ->
    case ern@io:'$12'() of
        {'Some', Line_32} ->
            ern_rt:call_forever(Main_31,
                                fun (Reply_33) -> {'Line', Line_32, Reply_33}
                                end,
                                {unit, <<"reply does not match Unit">>}),
            '$15'(Main_31);
        'None' -> ern_rt:send(Main_31, 'InputEnded')
    end.

%% Services.obeyed
'$16'(Line_34, Known_35) ->
    Command_36 = ern@string:'$16'(Line_34),
    case '$21'(Line_34) of
        {'Some', {'Add', Key_37, Count_38}} ->
            '$17'(Known_35,
                  Key_37,
                  '$19'(Key_37, Count_38, Command_36),
                  Command_36);
        {'Some', {'Take', Key_39, Count_40}} ->
            '$17'(Known_35,
                  Key_39,
                  '$19'(Key_39, -Count_40, Command_36),
                  Command_36);
        {'Some', {'Count', Key_41}} ->
            '$17'(Known_35, Key_41, '$18'(Key_41), Command_36);
        {'Some', 'Audit'} ->
            case '$20'('$11'(),
                       fun (Argument_42) -> {'Entries', Argument_42} end)
                of
                {'Some', Entries_43} ->
                    ern@io:'$8'(<<"audit: ", ('$24'(Entries_43))/binary>>);
                'None' ->
                    ern@io:'$8'(<<Command_36/binary, ": no answer">>)
            end,
            Known_35;
        'None' ->
            ern@io:'$8'(<<"commands: add KEY COUNT, take KEY COUNT, "
                          "count KEY, audit">>),
            Known_35
    end.

%% Services.told
'$17'(Known_44, Key_45, Held_46, Command_47) ->
    case Held_46 of
        {'Some', Count_48} ->
            ern@io:'$8'(<<Key_45/binary, ": ",
                          (erlang:integer_to_binary(Count_48))/binary>>),
            ern@map:'$4'(Known_44, Key_45, Count_48);
        'None' ->
            ern@io:'$8'(<<Command_47/binary, ": no answer">>),
            Known_44
    end.

%% Services.stockOf
'$18'(Key_49) ->
    ern_rt:call('$7'(),
                fun (Reply_50) -> {'Get', Key_49, Reply_50} end,
                5000,
                {int, <<"reply does not match Int">>}).

%% Services.change
'$19'(Key_51, By_52, Command_53) ->
    Held_55 = ern_rt:call('$7'(),
                          fun (Reply_54) -> {'Change', Key_51, By_52, Reply_54}
                          end,
                          5000,
                          {int, <<"reply does not match Int">>}),
    ern@option:'$7'(Held_55,
                    fun (_) ->
                            case '$20'('$9'(),
                                       fun (Argument_56) ->
                                               {'NextId', Argument_56}
                                       end)
                                of
                                {'Some', Id_57} ->
                                    ern_rt:send('$11'(),
                                                {'Record',
                                                 <<"#",
                                                   (erlang:integer_to_binary(Id_57))/binary,
                                                   " ", Command_53/binary>>});
                                'None' ->
                                    ern@io:'$8'(<<Command_53/binary,
                                                  ": no answer">>)
                            end
                    end),
    Held_55.

%% Services.asked
'$20'(Service_58, Request_59) ->
    case ern_rt:call(Service_58, Request_59, 1000, none) of
        {'Some', Value_60} -> {'Some', Value_60};
        'None' ->
            ern_rt:call(Service_58, Request_59, 1000, none)
    end.

%% Services.parsed
'$21'(Line_61) ->
    case try ern_string:words(Line_61) catch
             Class_62:Error_63:Trace_64 ->
                 ern_boundary:shim_raised(ern_string,
                                          words,
                                          1,
                                          Class_62,
                                          Error_63,
                                          Trace_64)
         end
        of
        [<<"add">>, Key_65, Count_66] ->
            ern@option:'$5'('$22'(Count_66),
                            fun (N_67) -> {'Add', Key_65, N_67} end);
        [<<"take">>, Key_68, Count_69] ->
            ern@option:'$5'('$22'(Count_69),
                            fun (N_70) -> {'Take', Key_68, N_70} end);
        [<<"count">>, Key_71] -> {'Some', {'Count', Key_71}};
        [<<"audit">>] -> {'Some', 'Audit'};
        _ -> 'None'
    end.

%% Services.counted
'$22'(Text_72) ->
    case ern@list:'$15'(try ern_string:to_list(Text_72)
                        catch
                            Class_73:Error_74:Trace_75 ->
                                ern_boundary:shim_raised(ern_string,
                                                         to_list,
                                                         1,
                                                         Class_73,
                                                         Error_74,
                                                         Trace_75)
                        end,
                        fun ern@char:'$1'/1)
        of
        true -> ern@string:'$29'(Text_72);
        false -> 'None'
    end.

%% Services.inStock
'$23'(Stock_76, Key_77) ->
    ern@option:'$4'(try ern_map:get(Stock_76, Key_77) catch
                        Class_78:Error_79:Trace_80 ->
                            ern_boundary:shim_raised(ern_map,
                                                     get,
                                                     2,
                                                     Class_78,
                                                     Error_79,
                                                     Trace_80)
                    end,
                    0).

%% Services.audited
'$24'(Entries_81) ->
    case ern@list:'$3'(Entries_81) of
        true -> <<"none">>;
        false -> ern@string:'$28'(Entries_81, <<", ">>)
    end.

%% Services.stocked
'$25'(Known_82) ->
    ern@string:'$28'(ern@list:'$7'(try
                                       maps:to_list(Known_82)
                                   catch
                                       Class_83:Error_84:Trace_85 ->
                                           ern_boundary:shim_raised(maps,
                                                                    to_list,
                                                                    1,
                                                                    Class_83,
                                                                    Error_84,
                                                                    Trace_85)
                                   end,
                                   fun ({Key_86, Held_87}) ->
                                           <<Key_86/binary, " ",
                                             (erlang:integer_to_binary(Held_87))/binary>>
                                   end),
                     <<", ">>).

'$init'() ->
    ern@services:'$6.init'(),
    ern@services:'$7.init'(),
    ern@services:'$9.init'(),
    ern@services:'$11.init'(),
    ok.

%% the initializer of Services.services
'$6.init'() ->
    ern_rt:initializing(<<"Services.services:84">>),
    persistent_term:put({ern@services, '$6'},
                        ern_rt:spawn(ern@supervisor:'$10'('RestForOne',
                                                          {'RestartLimit',
                                                           3,
                                                           10000}),
                                     <<"Services.services:85">>)).

%% the initializer of Services.store
'$7.init'() ->
    ern_rt:initializing(<<"Services.store:87">>),
    persistent_term:put({ern@services, '$7'},
                        ern_rt:spawn(ern@supervisor:'$28'('$6'(),
                                                          fun () ->
                                                                  '$8'(ern@map:'$1'())
                                                          end),
                                     <<"Services.store:87">>)).

%% the initializer of Services.ids
'$9.init'() ->
    ern_rt:initializing(<<"Services.ids:109">>),
    persistent_term:put({ern@services, '$9'},
                        ern_rt:spawn(ern@supervisor:'$28'('$6'(),
                                                          fun () -> '$10'(1)
                                                          end),
                                     <<"Services.ids:109">>)).

%% the initializer of Services.audit
'$11.init'() ->
    ern_rt:initializing(<<"Services.audit:119">>),
    persistent_term:put({ern@services, '$11'},
                        ern_rt:spawn(ern@supervisor:'$28'('$6'(),
                                                          fun () -> '$12'([])
                                                          end),
                                     <<"Services.audit:119">>)).

'$spawned'('$13', []) -> '$13'().
