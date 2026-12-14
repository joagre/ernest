-module(ern@services).

-dialyzer(no_return).

-export(['$5'/0,
         '$6'/0,
         '$8'/0,
         '$10'/0,
         '$12'/0,
         '$init'/0,
         '$5.init'/0,
         '$6.init'/0,
         '$8.init'/0,
         '$10.init'/0,
         '$spawned'/2]).

%% Services.services
'$5'() -> ern_rt:binding({ern@services, '$5'}).

%% Services.store
'$6'() -> ern_rt:binding({ern@services, '$6'}).

%% Services.storing
'$7'(Stock_1) ->
    begin
        ern_rt:at_receive(),
        receive
            '$ern_restart' -> ern_rt:restart_now();
            {'$ern_fault', Fault_9} -> erlang:throw(Fault_9);
            {'Change', Key_2, By_3, Reply_4} ->
                Held_5 = '$18'(Stock_1, Key_2),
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
                        '$7'(ern@map:'$4'(Stock_1, Key_2, Held_5 + By_3))
                end;
            {'Get', Key_7, Reply_8} ->
                ern_rt:answer(Reply_8, '$18'(Stock_1, Key_7)),
                '$7'(Stock_1)
        end
    end.

%% Services.ids
'$8'() -> ern_rt:binding({ern@services, '$8'}).

%% Services.counting
'$9'(Next_10) ->
    begin
        ern_rt:at_receive(),
        receive
            '$ern_restart' -> ern_rt:restart_now();
            {'$ern_fault', Fault_12} -> erlang:throw(Fault_12);
            {'NextId', Reply_11} ->
                ern_rt:answer(Reply_11, Next_10),
                '$9'(Next_10 + 1)
        end
    end.

%% Services.audit
'$10'() -> ern_rt:binding({ern@services, '$10'}).

%% Services.recording
'$11'(Entries_13) ->
    begin
        ern_rt:at_receive(),
        receive
            '$ern_restart' -> ern_rt:restart_now();
            {'$ern_fault', Fault_16} -> erlang:throw(Fault_16);
            {'Record', Entry_14} -> '$11'(Entries_13 ++ [Entry_14]);
            {'Entries', Reply_15} ->
                ern_rt:answer(Reply_15, Entries_13),
                '$11'(Entries_13)
        end
    end.

%% Services.main
'$12'() ->
    case ern@io:'$12'() of
        'None' -> 'Unit';
        {'Some', Line_17} ->
            case '$16'(Line_17) of
                {'Some', Command_18} ->
                    '$13'(Command_18, ern@string:'$16'(Line_17));
                'None' ->
                    ern@io:'$8'(<<"commands: add KEY COUNT, take KEY COUNT, "
                                  "count KEY, audit">>)
            end,
            '$12'()
    end.

%% Services.obey
'$13'(Command_19, Line_20) ->
    case Command_19 of
        {'Add', Key_21, Count_22} ->
            '$14'(Key_21, Count_22, Line_20);
        {'Take', Key_23, Count_24} ->
            '$14'(Key_23, -Count_24, Line_20);
        {'Count', Key_25} ->
            case ern_rt:call('$6'(),
                             fun (Reply_26) -> {'Get', Key_25, Reply_26} end,
                             5000,
                             {int, <<"reply does not match Int">>})
                of
                {'Some', Held_27} ->
                    ern@io:'$8'(<<Key_25/binary, ": ",
                                  (erlang:integer_to_binary(Held_27))/binary>>);
                'None' -> ern@io:'$8'(<<Line_20/binary, ": no answer">>)
            end;
        'Audit' ->
            case '$15'('$10'(),
                       fun (Argument_28) -> {'Entries', Argument_28} end)
                of
                {'Some', Entries_29} ->
                    ern@io:'$8'(<<"audit: ", ('$19'(Entries_29))/binary>>);
                'None' -> ern@io:'$8'(<<Line_20/binary, ": no answer">>)
            end
    end.

%% Services.change
'$14'(Key_30, By_31, Line_32) ->
    case ern_rt:call('$6'(),
                     fun (Reply_33) -> {'Change', Key_30, By_31, Reply_33}
                     end,
                     5000,
                     {int, <<"reply does not match Int">>})
        of
        {'Some', Held_34} ->
            case '$15'('$8'(),
                       fun (Argument_35) -> {'NextId', Argument_35} end)
                of
                {'Some', Id_36} ->
                    ern_rt:send('$10'(),
                                {'Record',
                                 <<"#",
                                   (erlang:integer_to_binary(Id_36))/binary,
                                   " ", Line_32/binary>>});
                'None' -> ern@io:'$8'(<<Line_32/binary, ": no answer">>)
            end,
            ern@io:'$8'(<<Key_30/binary, ": ",
                          (erlang:integer_to_binary(Held_34))/binary>>);
        'None' -> ern@io:'$8'(<<Line_32/binary, ": no answer">>)
    end.

%% Services.asked
'$15'(Service_37, Request_38) ->
    case ern_rt:call(Service_37, Request_38, 1000, none) of
        {'Some', Value_39} -> {'Some', Value_39};
        'None' ->
            ern_rt:call(Service_37, Request_38, 1000, none)
    end.

%% Services.parsed
'$16'(Line_40) ->
    case try ern_string:words(Line_40) catch
             Class_41:Error_42:Trace_43 ->
                 ern_boundary:shim_raised(ern_string,
                                          words,
                                          1,
                                          Class_41,
                                          Error_42,
                                          Trace_43)
         end
        of
        [<<"add">>, Key_44, Count_45] ->
            ern@option:'$5'('$17'(Count_45),
                            fun (N_46) -> {'Add', Key_44, N_46} end);
        [<<"take">>, Key_47, Count_48] ->
            ern@option:'$5'('$17'(Count_48),
                            fun (N_49) -> {'Take', Key_47, N_49} end);
        [<<"count">>, Key_50] -> {'Some', {'Count', Key_50}};
        [<<"audit">>] -> {'Some', 'Audit'};
        _ -> 'None'
    end.

%% Services.counted
'$17'(Text_51) ->
    case ern@list:'$15'(try ern_string:to_list(Text_51)
                        catch
                            Class_52:Error_53:Trace_54 ->
                                ern_boundary:shim_raised(ern_string,
                                                         to_list,
                                                         1,
                                                         Class_52,
                                                         Error_53,
                                                         Trace_54)
                        end,
                        fun ern@char:'$1'/1)
        of
        true -> ern@string:'$29'(Text_51);
        false -> 'None'
    end.

%% Services.inStock
'$18'(Stock_55, Key_56) ->
    ern@option:'$4'(try ern_map:get(Stock_55, Key_56) catch
                        Class_57:Error_58:Trace_59 ->
                            ern_boundary:shim_raised(ern_map,
                                                     get,
                                                     2,
                                                     Class_57,
                                                     Error_58,
                                                     Trace_59)
                    end,
                    0).

%% Services.audited
'$19'(Entries_60) ->
    case ern@list:'$3'(Entries_60) of
        true -> <<"none">>;
        false -> ern@string:'$28'(Entries_60, <<", ">>)
    end.

'$init'() ->
    ern@services:'$5.init'(),
    ern@services:'$6.init'(),
    ern@services:'$8.init'(),
    ern@services:'$10.init'(),
    ok.

%% the initializer of Services.services
'$5.init'() ->
    ern_rt:initializing(<<"Services.services:62">>),
    persistent_term:put({ern@services, '$5'},
                        ern_rt:spawn(ern@supervisor:'$10'('RestForOne',
                                                          {'RestartLimit',
                                                           3,
                                                           10000}),
                                     <<"Services.services:63">>)).

%% the initializer of Services.store
'$6.init'() ->
    ern_rt:initializing(<<"Services.store:65">>),
    persistent_term:put({ern@services, '$6'},
                        ern_rt:spawn(ern@supervisor:'$28'('$5'(),
                                                          fun () ->
                                                                  '$7'(ern@map:'$1'())
                                                          end),
                                     <<"Services.store:65">>)).

%% the initializer of Services.ids
'$8.init'() ->
    ern_rt:initializing(<<"Services.ids:87">>),
    persistent_term:put({ern@services, '$8'},
                        ern_rt:spawn(ern@supervisor:'$28'('$5'(),
                                                          fun () -> '$9'(1)
                                                          end),
                                     <<"Services.ids:87">>)).

%% the initializer of Services.audit
'$10.init'() ->
    ern_rt:initializing(<<"Services.audit:97">>),
    persistent_term:put({ern@services, '$10'},
                        ern_rt:spawn(ern@supervisor:'$28'('$5'(),
                                                          fun () -> '$11'([])
                                                          end),
                                     <<"Services.audit:97">>)).

'$spawned'('$12', []) -> '$12'().
