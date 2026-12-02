%% `make bench`'s part `library` (docs/development.md): every exported
%% function of the standard library and the libraries measured beside the
%% host's, so that what Ernest adds to the host's work shows (Appendix E.0
%% rule 1, CLAUDE.md's cost rule). A function that needs no process is
%% called with arguments drawn from its type, at 10, 100 and 10,000
%% elements, graphemes or bytes, and timed beside the host's function that
%% does the same work, where one does (hosts/0), and by its own growth. A
%% function that needs a process is timed in a scenario of its own beside
%% the host's operation it stands on (scenarios/1), by what Ernest adds. All
%% of it runs in one launch, so the system processes and the modules'
%% bindings are those a program has.
%%
%% Each measurement, a side's time or its allocation at a size, runs in an
%% Ernest process made for it alone, which answers and ends before the next
%% starts (measurement/1), so that no measurement meets a heap another
%% left. The launch's entry process holds the entries and measures
%% nothing. A pure row's process is given the function and the arguments
%% drawn, and nothing else, and a scenario's makes what its one call needs,
%% which ends with it.
%%
%% Beside the time, what each call allocates, against the host's, with no
%% line of its own yet (counter/0). Time is the wall clock's, which holds
%% what a call waits for as well as what it computes; the load average
%% before the run says whether the machine was idle. The part prints what
%% is past the line, and the whole table into the file given, and asserts
%% nothing: a function past the line is the user's decision.
%% ern_measure_tests holds that every function is measured or listed with
%% the reason it is not, and that each call made here runs.
-module(ern_measure).

-export([main/1, entries/0, measured/2, hosts/0]).

-include_lib("kernel/include/file.hrl").
-include_lib("checker/include/ern_types.hrl").
-include_lib("checker/include/ern_canonical.hrl").

%% The machine's line, E.0 rule 1's for an operation on a value the
%% language owns that a host function almost does: past it, the Ernest form
%% costs more than three times the host's at the sizes a program meets, or
%% grows with what the host's does not. Growth is judged from 100 to
%% 10,000: at least tenfold, and more than three times the host's own where
%% hosts/0 names one, since at 10,000 the host's memory makes a linear
%% operation grow by several hundred; where none does, above what a sort
%% with that grows by, and near the line between.
-define(HOST_LINE, 3.0).
-define(HOST_GROWTH_LINE, 3.0).
%% growth below this is no growth with the input: a constant cost's noise
-define(GROWTH_FLOOR, 10.0).
-define(GROWTH_LINE, 1000.0).
-define(GROWTH_NEAR, 300.0).
%% The prelude's line (CLAUDE.md), which a system module's function is held
%% to by what Ernest adds to the host's work.
-define(SYSTEM_LINE, 2.0).
-define(SIZES, [10, 100, 10000]).
%% A timing runs its call until this many nanoseconds have passed, the
%% fastest of three such runs kept.
-define(RUN_NS, 1000000).
-define(SLOW_NS, 500000000).
%% The heap, in words, a call's allocation is counted in, which grows
%% eightfold where a collection still runs, up to the last.
-define(FIRST_HEAP, 1048576).
-define(LAST_HEAP, 67108864).

%% Prints the summary, and writes the whole table into File, making its
%% directory where none is there, as after `make clean`.
-spec main([string()]) -> no_return().
main([File]) ->
    Load = load(),
    Rows = measured(?SIZES, timed),
    ok = filelib:ensure_dir(File),
    ok = file:write_file(File, [load_text(Load), [row_text(Row) || Row <- Rows]]),
    io:put_chars([load_text(Load), summary(Rows)]),
    io:format("The whole table is in ~s.~n", [File]),
    halt(0).

%% Every exported function, each as the interface of its module states it:
%% #{module, name, display, scheme, kind}, kind being `none`, `process`
%% for a function whose effect is process-only or a mailbox type, and
%% `value` for a top-level binding, which is no function and is left out.
-spec entries() -> [map()].
entries() ->
    lists:sort(fun(A, B) -> maps:get(display, A) =< maps:get(display, B) end,
               [Entry || Interface <- interfaces(), Entry <- entries(Interface)]).

entries(#interface{namespace = Namespace, values = Values, lets = Lets}) ->
    [#{module => ern_namespace:erlang_module(Namespace),
       name => lists:last(QualifiedName),
       display => display(QualifiedName),
       scheme => Scheme,
       kind => kind(QualifiedName, Scheme, Lets)}
     || {QualifiedName, Scheme} <- maps:to_list(Values)].

kind(QualifiedName, #scheme{quantified = Quantified, type = {tfn, _, Effect, _}}, Lets) ->
    case lists:member(QualifiedName, Lets) of
        true -> value;
        false -> effect_kind(Effect, Quantified)
    end;
kind(_, _, _) ->
    value.

%% Report §3.9: an effect variable that is process-only, and a mailbox
%% type, need a process; an effect variable a callback brings does not.
effect_kind(none, _) -> none;
effect_kind({tvar, Id}, Quantified) ->
    case lists:member(process_only, proplists:get_value(Id, Quantified, [])) of
        true -> process;
        false -> none
    end;
effect_kind(_, _) -> process.

display(QualifiedName) ->
    lists:join(".", [atom_to_list(Part) || Part <- QualifiedName]).

%% The standard library's interfaces and the libraries', each library's
%% module loaded from its .erc and its shim on the code path, as a program's
%% load path would give them.
interfaces() ->
    ok = code:add_pathsz(ern_tree:libraries()),
    ern_prelude:stdlib_interfaces() ++ [library(Erc) || Erc <- library_files()].

library_files() ->
    lists:sort(filelib:wildcard(filename:join(ern_tree:build("libs"), "*/*.erc"))).

library(Erc) ->
    {ok, Bytes} = file:read_file(Erc),
    {ok, #{interface := #interface{namespace = Namespace} = Interface}} = ern_interface:read(Bytes),
    Module = ern_namespace:erlang_module(Namespace),
    {module, Module} = code:load_binary(Module, Erc, Bytes),
    Interface.

%%
%% Measuring
%%

%% Each function's row at Sizes, in one launch: a pure function's by its
%% generated arguments, a process's by its scenario, each with the host's
%% where there is one, each measurement in a process of its own
%% (measurement/1). Mode `timed` times them; `once` makes each call once at
%% the first size, for ern_measure_tests.
-spec measured([pos_integer()], timed | once) -> [map()].
measured(Sizes, Mode) ->
    Self = self(),
    Entries = entries(),
    Dir = scratch(),
    ok = filelib:ensure_path(Dir),
    Options = #{stdout => fun(_) -> ok end, stderr => fun(_) -> ok end, exit => fault},
    try
        ok = ern_rt:run_main(fun() -> Self ! {rows, rows(Entries, Sizes, Mode, Dir)} end,
                             <<"ern_measure">>, Options),
        receive {rows, Rows} -> Rows after 0 -> error(no_rows) end
    after
        file:del_dir_r(Dir)
    end.

%% The harness's process, the launch's entry process: it holds the
%% entries, the types and the scenarios' rows, and starts one measurement
%% at a time, measuring nothing itself.
rows(Entries, Sizes, Mode, Dir) ->
    ern_rt:init_modules([Module || Module <- library_modules()]),
    Types = types(),
    Scenarios = scenarios(Dir),
    {Counter, Stop} = counter(),
    try [row(Entry, Sizes, Mode, Types, Scenarios, Counter) || Entry <- Entries]
    after Stop()
    end.

library_modules() ->
    [begin
         {ok, Bytes} = file:read_file(Erc),
         {ok, #{interface := #interface{namespace = Namespace}}} = ern_interface:read(Bytes),
         ern_namespace:erlang_module(Namespace)
     end || Erc <- library_files()].

row(#{kind := value} = Entry, _, _, _, _, _) ->
    Entry#{outcome => {not_measured, <<"a top-level binding, no function">>}};
row(#{display := Display} = Entry, Sizes, Mode, Types, Scenarios, Counter) ->
    Name = iolist_to_binary(Display),
    case {maps:get(kind, Entry), lists:keyfind(Name, 1, Scenarios)} of
        {_, {Name, Scenario}} -> Entry#{outcome => scenario(Scenario, Mode, Counter)};
        {process, false} -> Entry#{outcome => not_listed};
        {none, false} -> Entry#{outcome => pure_row(Entry, Sizes, Mode, Types, Counter)}
    end.

%% A pure function at each size: its time, the host's where hosts/0 names
%% one, and whether either faulted on the arguments drawn.
pure_row(#{module := Module, name := Name, scheme := Scheme, display := Display}, Sizes,
         Mode, Types, Counter) ->
    Host = maps:get(iolist_to_binary(Display), hosts(), none),
    try
        {timed, [sized(Module, Name, Scheme, Size, Mode, Types, Host, Counter)
                 || Size <- sizes(iolist_to_binary(Display), Sizes, Mode)]}
    catch
        throw:{no_value, Type} ->
            {not_measured, iolist_to_binary(io_lib:format("no argument drawn for ~p", [Type]))};
        Class:Reason ->
            {failed, iolist_to_binary(io_lib:format("~p:~p", [Class, Reason]))}
    end.

%% The sizes a function is timed at: Sizes, and for a few the sizes a
%% decision was measured at beside them.
sizes(Display, Sizes, timed) ->
    lists:usort(Sizes ++ maps:get(Display, extra_sizes(), []));
sizes(_, Sizes, once) ->
    Sizes.

%% Report §9.6, Appendix E.0 rule 1: `List.<>`, the host's `++`, at a
%% thousand elements as well, where speed was weighed.
extra_sizes() ->
    #{<<"List.<>">> => [1000]}.

%% The arguments are drawn here, in the harness's process, and each
%% measurement's process is given the function and its arguments alone,
%% since a large live term on the measured heap changes what a collection
%% costs.
sized(Module, Name, Scheme, Size, Mode, Types, Host, Counter) ->
    Arguments = arguments(Module, Name, Scheme, Size, Types),
    Function = ern_named:function(Module, Name),
    %% the largest size once where one call takes SLOW_NS, which a function
    %% that grows fast makes long
    Timing = case {Mode, Size} of
                 {timed, 10000} -> large;
                 _ -> Mode
             end,
    Timed = fun(Call) -> time(Call, Timing) end,
    %% Each side's count comes before its time, so that both times follow a
    %% process that held the counter's large heap and ended: a process of
    %% its own does not part two measurements in the host's allocator, and
    %% the first timing after such a process reads about a tenth more at
    %% 10,000 elements.
    Allocated = applied(Function, Arguments, Counter),
    Ernest = applied(Function, Arguments, Timed),
    Of = applied(Host, Arguments, Counter),
    {Size, Ernest, applied(Host, Arguments, Timed), Allocated, Of}.

%% What Measure gives of Function applied to Arguments, in a process of its
%% own.
applied(none, _, _) ->
    none;
applied(Function, Arguments, Measure) ->
    measurement(fun() -> Measure(fun() -> erlang:apply(Function, Arguments) end) end).

%% One measurement, in an Ernest process made for it alone, which answers
%% this process and ends; this process waits for its end too, so that the
%% next measurement starts only once it has ended, which ends what it owned
%% (report Appendix E.18, E.23). A raise in it is raised here again, so
%% that it is the row's, and an end with no answer is the row's failure.
%%
%% The answer is sent before the end, and a local send is in the
%% receiver's queue as it returns, so where the end comes first, for a
%% process that ended before the monitor was made, its answer is already
%% here.
measurement(Measure) ->
    Harness = erlang:self(),
    Ref = erlang:make_ref(),
    Pid = ern_rt:spawn(fun() -> Harness ! {Ref, answered(Measure)} end,
                       <<"ern_measure:measurement">>),
    MonitorRef = erlang:monitor(process, Pid),
    receive
        {Ref, Answer} ->
            receive {'DOWN', MonitorRef, process, Pid, _} -> raised(Answer) end;
        {'DOWN', MonitorRef, process, Pid, ExitReason} ->
            receive {Ref, Answer} -> raised(Answer)
            after 0 -> erlang:error({ended, ExitReason})
            end
    end.

answered(Measure) ->
    try {value, Measure()}
    catch Class:Reason:Stack -> {raised, Class, Reason, Stack}
    end.

raised({value, Value}) -> Value;
raised({raised, Class, Reason, Stack}) -> erlang:raise(Class, Reason, Stack).

time(none, _) -> none;
time(Call, once) -> _ = Call(), 0;
time(Call, timed) -> lists:min([run(Call) || _ <- [1, 2, 3]]);
time(Call, large) ->
    case run(Call) of
        Slow when Slow >= ?SLOW_NS -> Slow;
        First -> lists:min([First, run(Call), run(Call)])
    end.

%% The nanoseconds a call takes, over as many calls as fill RUN_NS, or one
%% call where one takes longer.
run(Call) ->
    Start = erlang:monotonic_time(nanosecond),
    _ = Call(),
    First = erlang:monotonic_time(nanosecond) - Start,
    case First >= ?RUN_NS of
        true -> First;
        false -> run(Call, 1, Start)
    end.

run(Call, Count, Start) ->
    Elapsed = erlang:monotonic_time(nanosecond) - Start,
    case Elapsed >= ?RUN_NS of
        true ->
            Elapsed / Count;
        false ->
            _ = Call(),
            run(Call, Count + 1, Start)
    end.

%% The bytes a call allocates, counted in the process that makes it, since
%% a port's or a socket's answers come to the process that opened it. The
%% process is traced by the collector's events, its heap made too large for
%% a collection to start during the call, and collected before and after
%% it: what the heap holds as the second collection starts, its fragments
%% and the binaries it holds off the heap among it, beside what the first
%% left, is what was allocated, less what an empty call's measurement
%% allocates. A collection that runs during the call all the same counts
%% the call again in a heap eight times larger, and past the last the
%% allocation is `{more_than, Bytes}`.
%%
%% A counter of allocations, with its tracer and its baseline, the empty
%% call's, counted in a process of its own as each call is, and the
%% function that stops the tracer.
counter() ->
    Tracer = erlang:spawn(fun() -> tracer([]) end),
    Baseline = measurement(fun() -> counted(fun() -> ok end, Tracer, ?FIRST_HEAP) end),
    Count = fun(Call) ->
                    case counted(Call, Tracer, ?FIRST_HEAP) of
                        {more_than, _} = Bound -> Bound;
                        Bytes -> max(Bytes - Baseline, 0)
                    end
            end,
    {Count, fun() -> exit(Tracer, kill) end}.

counted(Call, Tracer, Heap) ->
    MinHeap = erlang:process_flag(min_heap_size, Heap),
    MinBinHeap = erlang:process_flag(min_bin_vheap_size, Heap),
    _ = erlang:trace(erlang:self(), true, [garbage_collection, {tracer, Tracer}]),
    erlang:garbage_collect(),
    _ = Call(),
    erlang:garbage_collect(),
    _ = erlang:trace(erlang:self(), false, [garbage_collection]),
    erlang:process_flag(min_heap_size, MinHeap),
    erlang:process_flag(min_bin_vheap_size, MinBinHeap),
    Events = events(Tracer),
    erlang:garbage_collect(),
    case {Events, Heap < ?LAST_HEAP} of
        {[{gc_major_start, _}, {gc_major_end, Left}, {gc_major_start, Holds}, {gc_major_end, _}],
         _} ->
            (words(Holds) - words(Left)) * erlang:system_info(wordsize);
        {_, true} ->
            counted(Call, Tracer, Heap * 8);
        {_, false} ->
            {more_than, Heap * erlang:system_info(wordsize)}
    end.

words(Info) ->
    lists:sum([proplists:get_value(Key, Info, 0) || Key <- [heap_size, mbuf_size, bin_vheap_size]]).

%% The collector's events since the last asking, each delivered first.
events(Tracer) ->
    Ref = erlang:trace_delivered(erlang:self()),
    receive {trace_delivered, _, Ref} -> ok end,
    Tracer ! {events, erlang:self()},
    receive {events, Tracer, Events} -> Events end.

tracer(Events) ->
    receive
        {trace, _, Event, Info} -> tracer([{Event, Info} | Events]);
        {events, Asker} -> Asker ! {events, erlang:self(), lists:reverse(Events)}, tracer([])
    end.

%% A scenario at its one size: the Ernest operation and the host's, each
%% side's time and allocation in a process of its own. A process that
%% waits in a receive of this module's waits in the host's code to the
%% look, which reads no deadlock in it (report §8.6).
scenario({within, Other}, _, _) ->
    {within, Other};
scenario({not_measured, Reason}, _, _) ->
    {not_measured, Reason};
scenario({Ernest, Host}, Mode, Counter) ->
    Timed = fun(Call) -> time(Call, Mode) end,
    try
        %% each side's count before its time, as sized/8 has it
        Allocated = side(Ernest, Counter),
        Time = side(Ernest, Timed),
        Of = side(Host, Counter),
        {system, Time, side(Host, Timed), Allocated, Of}
    catch
        Class:Reason ->
            {failed, iolist_to_binary(io_lib:format("~p:~p", [Class, Reason]))}
    end.

%% What Measure gives of a scenario's side, in a process of its own: a
%% side that needs something made, `{made, Make}`, is made there and given
%% Measure to apply to its call, and any other is its call.
side(none, _) ->
    none;
side({made, Make}, Measure) ->
    measurement(fun() -> Make(Measure) end);
side(Call, Measure) ->
    measurement(fun() -> Measure(Call) end).

%%
%% Arguments drawn from a type
%%

types() ->
    lists:foldl(fun(#interface{types = Types}, Acc) -> maps:merge(Acc, Types) end, #{},
                interfaces()).

%% The arguments the function's type asks for, then a member for each its
%% requirement names (report §4.9). The first, the function's subject, is
%% drawn at Size, and the rest at 10 at most, as a separator, a part or a
%% second set is, or at Size where they must match it (matched/2). Every
%% type variable is an `Int`, so `compare` is
%% `Int.compare`, and `show` the descriptor that shows any value.
arguments(Module, Name, #scheme{type = {tfn, Params, _, _}, requirement = Requirement},
          Size0, Types) ->
    Size = case small(Module, Name) of
               true -> min(Size0, 10);
               false -> Size0
           end,
    OtherSize = case matched(Module, Name) of
                    true -> Size;
                    false -> min(Size, 10)
                end,
    Drawn = case {scaled(Module, Name), Params} of
                {_, []} -> [];
                {true, [_ | Rest]} -> [digits(Size) | others(Rest, OtherSize, Types)];
                {false, [Subject | Rest]} ->
                    [value(Subject, Size, Types) | others(Rest, OtherSize, Types)]
            end,
    Drawn ++ [member(Member) || {_, Member} <- Requirement].

others(Params, Size, Types) ->
    [value(Param, Size, Types) || Param <- Params].

%% A function whose subject cannot grow: an atom holds 255 characters.
small('ern@foreign', atom) -> true;
small(_, _) -> false.

%% A function whose other arguments are drawn at its subject's size: two
%% byte strings of one size, which Appendix G.9's bitXor faults without.
matched('ern@crypto', bitXor) -> true;
matched(_, _) -> false.

member(compare) -> ern_named:function('ern@int', compare);
member(show) -> any.

%% The functions whose cost is their integer's length, measured on one of
%% Size digits; every other `Int` is a small count or index.
scaled('ern@int', toString) -> true;
scaled('ern@int', toStringBase) -> true;
scaled(_, _) -> false.

digits(Size) ->
    binary_to_integer(binary:copy(<<"7">>, Size)).

value({tvar, _}, _, _) -> 7;
value({tcon, ['Int'], []}, _, _) -> 7;
value({tcon, ['Float'], []}, _, _) -> 1.5;
value({tcon, ['String'], []}, Size, _) -> text(Size);
value({tcon, ['Bytes'], []}, Size, _) -> binary:copy(<<"x">>, Size);
value({tcon, ['Char'], []}, _, _) -> $a;
value({tcon, ['Bool'], []}, _, _) -> true;
value({tcon, ['Unit'], []}, _, _) -> 'Unit';
value({tcon, ['Ordering'], []}, _, _) -> 'Less';
value({tcon, ['Path'], []}, Size, _) -> {'Path', path(Size)};
value({tcon, ['List'], [Element]}, Size, Types) -> elements(Element, Size, Types);
value({tcon, ['Optional'], [Element]}, Size, Types) -> {'Some', value(Element, Size, Types)};
value({tcon, ['Either'], [_, Element]}, Size, Types) -> {'Right', value(Element, Size, Types)};
value({tcon, ['Map'], [Key, Element]}, Size, Types) ->
    maps:from_list(pairs(Key, Element, Size, Types));
value({tcon, ['Set'], [Element]}, Size, Types) ->
    (ern_named:function('ern@set', fromList))(elements(Element, Size, Types));
value({tcon, ['OrderedSet', 'Set'], [Element]}, Size, Types) ->
    FromList = ern_named:function('ern@ordered_set', fromList),
    FromList(elements(Element, Size, Types), ern_named:function('ern@int', compare));
value({tcon, ['OrderedMap', 'Map'], [Key, Element]}, Size, Types) ->
    FromList = ern_named:function('ern@ordered_map', fromList),
    FromList(pairs(Key, Element, Size, Types), ern_named:function('ern@int', compare));
value({tcon, ['Random', 'Seed'], []}, _, _) -> (ern_named:function('ern@random', seed))(1);
value({tcon, ['Foreign', 'Term'], []}, Size, _) -> lists:seq(1, Size);
value({ttuple, Elements}, Size, Types) ->
    list_to_tuple([value(Element, Size, Types) || Element <- Elements]);
value({tfn, [_, _], _, {tcon, ['Ordering'], []}}, _, _) ->
    fun ordered/2;
value({tfn, Params, _, {tcon, ['Bool'], []}}, _, _) ->
    half(length(Params));
value({tfn, Params, _, Result}, _, Types) ->
    callback(length(Params), value(Result, 1, Types));
value({tcon, QualifiedName, _} = Type, Size, Types) ->
    constructed(maps:get(QualifiedName, Types, none), Type, Size, Types).

%% A value of a declared type: its first constructor, its fields drawn
%% from their types in declared order.
constructed(#type_info{constructors = [#constructor_info{} = Constructor | _]}, _, Size, Types) ->
    case Constructor of
        #constructor_info{name = Name, scheme = #scheme{type = {tfn, Fields, _, _}}} ->
            list_to_tuple([Name | [value(Field, Size, Types) || Field <- Fields]]);
        #constructor_info{name = Name} ->
            Name
    end;
constructed(_, Type, _, _) ->
    throw({no_value, Type}).

%% Size elements, distinct where the type lets them be, so that a set or a
%% map's keys are Size of them, and in an order of their hashes, the same
%% each run, so that a sort meets no run the host's would read as sorted.
elements({tvar, _}, Size, _) -> shuffled(lists:seq(1, Size));
elements({tcon, ['Int'], []}, Size, _) -> shuffled(lists:seq(1, Size));
elements({tcon, ['String'], []}, Size, _) ->
    [integer_to_binary(I) || I <- shuffled(lists:seq(1, Size))];
elements({tcon, ['Char'], []}, Size, _) -> [$a + I rem 26 || I <- shuffled(lists:seq(1, Size))];
elements(Type, Size, Types) -> lists:duplicate(Size, value(Type, 1, Types)).

shuffled(List) ->
    [Element || {_, Element} <- lists:sort([{erlang:phash2(Element), Element} || Element <- List])].

pairs(Key, Element, Size, Types) ->
    lists:zip(elements(Key, Size, Types), lists:duplicate(Size, value(Element, 1, Types))).

%% An order on any value drawn, the host's order of terms, which for the
%% values drawn is each type's own: a comparison that is no order measures a
%% sort that need not do its work (report §3.10).
ordered(Left, Right) when Left < Right -> 'Less';
ordered(Left, Right) when Left > Right -> 'Greater';
ordered(_, _) -> 'Equal'.

%% A test that holds for about half of what it is given, by its first
%% argument's hash, so that a filter keeps some and drops some.
half(1) -> fun(Value) -> erlang:phash2(Value) rem 2 =:= 0 end;
half(2) -> fun(Value, _) -> erlang:phash2(Value) rem 2 =:= 0 end;
half(3) -> fun(_, Value, _) -> erlang:phash2(Value) rem 2 =:= 0 end.

callback(0, Result) -> fun() -> Result end;
callback(1, Result) -> fun(_) -> Result end;
callback(2, Result) -> fun(_, _) -> Result end;
callback(3, Result) -> fun(_, _, _) -> Result end.

%% Size graphemes of plain words, a space between.
text(Size) ->
    Words = binary:copy(<<"words ">>, Size div 6 + 1),
    binary:part(Words, 0, Size).

%% A relative path of about Size bytes, in segments.
path(Size) ->
    Segments = binary:copy(<<"seg/">>, max(Size div 4, 1)),
    <<Segments/binary, "name.txt">>.

%%
%% Hosts: the host's function that does the same work as a pure function,
%% given the same arguments. A function absent here is judged by its growth
%% alone.
%%

%% Each is a fun whose body calls the host's function, and none an export
%% applied, `fun erlang:binary_to_list/1`: a BIF that builds a large result
%% meets the collector differently when its export is applied than when
%% compiled code calls it, as Ernest's compiled code does, so only a
%% compiled call is the host's side of one (Appendix E.0 rule 1).
-spec hosts() -> #{binary() => function()}.
hosts() ->
    #{<<"List.size">> => fun(List) -> length(List) end,
      <<"List.<>">> => fun(List, Other) -> List ++ Other end,
      <<"List.isEmpty">> => fun(List) -> List =:= [] end,
      <<"List.contains">> => fun(List, X) -> lists:member(X, List) end,
      <<"List.get">> => fun(List, Index) -> lists:nth(min(Index + 1, length(List)), List) end,
      <<"List.map">> => fun(List, F) -> lists:map(F, List) end,
      <<"List.filter">> => fun(List, Keep) -> lists:filter(Keep, List) end,
      <<"List.filterMap">> => fun(List, F) -> lists:filtermap(fun(X) -> some(F(X)) end, List) end,
      <<"List.foldLeft">> => fun(List, Acc, Step) -> lists:foldl(fun(X, A) -> Step(A, X) end,
                                                                 Acc, List) end,
      <<"List.foldRight">> => fun(List, Acc, Step) -> lists:foldr(fun(X, A) -> Step(A, X) end,
                                                                  Acc, List) end,
      <<"List.forEach">> => fun(List, F) -> lists:foreach(F, List) end,
      <<"List.any">> => fun(List, Test) -> lists:any(Test, List) end,
      <<"List.all">> => fun(List, Test) -> lists:all(Test, List) end,
      <<"List.find">> => fun(List, Test) -> lists:search(Test, List) end,
      <<"List.last">> => fun(List) -> lists:last(List) end,
      <<"List.take">> => fun(List, Count) -> lists:sublist(List, Count) end,
      <<"List.drop">> => fun(List, Count) -> lists:nthtail(min(Count, length(List)), List) end,
      <<"List.takeLast">> => fun(List, Count) ->
                                     lists:nthtail(max(length(List) - max(Count, 0), 0), List)
                             end,
      <<"List.splitWhile">> => fun(List, Test) -> lists:splitwith(Test, List) end,
      <<"List.partition">> => fun(List, Test) -> lists:partition(Test, List) end,
      <<"List.removeAt">> => fun(List, Index) when Index >= 0, Index < length(List) ->
                                     {Before, [_ | After]} = lists:split(Index, List),
                                     Before ++ After;
                                (List, _) -> List
                             end,
      <<"List.reverse">> => fun(List) -> lists:reverse(List) end,
      <<"List.sort">> => fun(List, Compare) ->
                                 lists:sort(fun(A, B) -> Compare(A, B) =/= 'Greater' end, List)
                         end,
      <<"List.zip">> => fun(List, Other) -> lists:zip(List, Other, trim) end,
      <<"List.unzip">> => fun(List) -> lists:unzip(List) end,
      <<"List.flatMap">> => fun(List, F) -> lists:flatmap(F, List) end,
      <<"List.range">> => fun(From, To) -> lists:seq(From, To) end,
      <<"List.repeat">> => fun(X, Count) -> lists:duplicate(Count, X) end,
      <<"List.indexed">> => fun(List) -> lists:enumerate(0, List) end,
      <<"String.size">> => fun(Text) -> string:length(Text) end,
      <<"String.isEmpty">> => fun(Text) -> Text =:= <<>> end,
      <<"String.toUpper">> => fun(Text) -> string:uppercase(Text) end,
      <<"String.toLower">> => fun(Text) -> string:lowercase(Text) end,
      <<"String.reverse">> => fun(Text) -> string:reverse(Text) end,
      <<"String.trim">> => fun(Text) -> string:trim(Text) end,
      <<"String.trimStart">> => fun(Text) -> string:trim(Text, leading) end,
      <<"String.trimEnd">> => fun(Text) -> string:trim(Text, trailing) end,
      <<"String.split">> => fun(Text, Separator) -> string:split(Text, Separator, all) end,
      <<"String.splitOnce">> => fun(Text, Separator) -> string:split(Text, Separator) end,
      <<"String.join">> => fun(Parts, Separator) -> iolist_to_binary(lists:join(Separator, Parts))
                           end,
      <<"String.contains">> => fun(Text, Part) -> string:find(Text, Part) =/= nomatch end,
      <<"String.startsWith">> => fun(Text, Prefix) -> string:prefix(Text, Prefix) =/= nomatch end,
      <<"String.stripPrefix">> => fun(Text, Prefix) -> string:prefix(Text, Prefix) end,
      <<"String.replace">> => fun(Text, Old, New) -> string:replace(Text, Old, New, all) end,
      <<"String.toList">> => fun(Text) -> unicode:characters_to_list(Text) end,
      <<"String.graphemes">> => fun(Text) -> string:to_graphemes(Text) end,
      <<"String.lines">> => fun(Text) -> string:split(Text, <<"\n">>, all) end,
      <<"String.toInt">> => fun(Text) -> try binary_to_integer(Text) catch _:_ -> none end end,
      <<"String.toFloat">> => fun(Text) -> try binary_to_float(Text) catch _:_ -> none end end,
      <<"String.fromUtf8">> => fun(Bytes) -> unicode:characters_to_binary(Bytes) end,
      <<"String.fromUtf8Lossy">> => fun(Bytes) -> unicode:characters_to_binary(Bytes) end,
      <<"String.fromUtf8Piece">> => fun(Bytes) -> unicode:characters_to_binary(Bytes) end,
      <<"String.toUtf8">> => fun(Text) -> Text end,
      <<"Map.size">> => fun(Map) -> maps:size(Map) end,
      <<"Map.isEmpty">> => fun(Map) -> map_size(Map) =:= 0 end,
      <<"Map.contains">> => fun(Map, Key) -> maps:is_key(Key, Map) end,
      <<"Map.get">> => fun(Map, Key) -> maps:find(Key, Map) end,
      <<"Map.put">> => fun(Map, Key, Value) -> maps:put(Key, Value, Map) end,
      <<"Map.remove">> => fun(Map, Key) -> maps:remove(Key, Map) end,
      <<"Map.keys">> => fun(Map) -> maps:keys(Map) end,
      <<"Map.values">> => fun(Map) -> maps:values(Map) end,
      <<"Map.toList">> => fun(Map) -> maps:to_list(Map) end,
      <<"Map.fromList">> => fun(Pairs) -> maps:from_list(Pairs) end,
      <<"Map.map">> => fun(Map, F) -> maps:map(F, Map) end,
      <<"Map.filter">> => fun(Map, Keep) -> maps:filter(Keep, Map) end,
      <<"Map.fold">> => fun(Map, Acc, Step) -> maps:fold(fun(K, V, A) -> Step(A, K, V) end,
                                                          Acc, Map) end,
      <<"Map.merge">> => fun(Map, Other) -> maps:merge(Map, Other) end,
      <<"Set.size">> => fun(Set) -> map_size(set_map(Set)) end,
      <<"Bytes.size">> => fun(Bytes) -> byte_size(Bytes) end,
      <<"Bytes.isEmpty">> => fun(Bytes) -> Bytes =:= <<>> end,
      <<"Bytes.toList">> => fun(Bytes) -> binary_to_list(Bytes) end,
      <<"Bytes.slice">> => fun(Bytes, Index, End) ->
                                   From = min(Index, byte_size(Bytes)),
                                   To = min(End, byte_size(Bytes)),
                                   binary:part(Bytes, From, max(To - From, 0))
                           end,
      <<"Bytes.drop">> => fun(Bytes, Count) ->
                                  From = min(max(Count, 0), byte_size(Bytes)),
                                  binary:part(Bytes, From, byte_size(Bytes) - From)
                          end,
      <<"Bytes.split">> => fun(Bytes, Separator) -> binary:split(Bytes, Separator, [global]) end,
      <<"Bytes.splitOnce">> => fun(Bytes, Separator) -> binary:split(Bytes, Separator) end,
      <<"Bytes.contains">> => fun(Bytes, Part) -> binary:match(Bytes, Part) =/= nomatch end,
      <<"Bytes.join">> => fun(Parts, Separator) -> iolist_to_binary(lists:join(Separator, Parts))
                          end,
      <<"Bytes.repeat">> => fun(Bytes, Count) -> binary:copy(Bytes, max(Count, 0)) end,
      <<"Int.toString">> => fun(Int) -> integer_to_binary(Int) end,
      <<"Int.toStringBase">> => fun(Int, Base) -> integer_to_binary(Int, Base) end,
      <<"Int.abs">> => fun(Int) -> abs(Int) end,
      <<"Int.max">> => fun(Int, Other) -> max(Int, Other) end,
      <<"Int.min">> => fun(Int, Other) -> min(Int, Other) end,
      <<"Int.toFloat">> => fun(Int) -> float(Int) end,
      <<"Float.abs">> => fun(Float) -> abs(Float) end,
      <<"Float.sqrt">> => fun(Float) -> math:sqrt(Float) end,
      <<"Float.floor">> => fun(Float) -> floor(Float) end,
      <<"Float.ceil">> => fun(Float) -> ceil(Float) end,
      <<"Float.round">> => fun(Float) -> round(Float) end,
      <<"Float.toString">> => fun(Float) -> float_to_binary(Float) end,
      <<"Char.toUpper">> => fun(Char) -> hd(string:uppercase([Char])) end,
      <<"Char.toLower">> => fun(Char) -> hd(string:lowercase([Char])) end,
      <<"Char.toCodePoint">> => fun(Char) -> Char end,
      <<"Path.toString">> => fun({'Path', Text}) -> Text end,
      <<"Path.name">> => fun({'Path', Text}) -> filename:basename(Text) end,
      <<"Path.parent">> => fun({'Path', Text}) -> filename:dirname(Text) end,
      <<"Path.extension">> => fun({'Path', Text}) -> filename:extension(Text) end,
      <<"Path.segments">> => fun({'Path', Text}) -> filename:split(Text) end}.

some({'Some', Value}) -> {true, Value};
some('None') -> false.

%% A Set is the host's map, its elements the keys (report Appendix E.0,
%% Appendix E.9).
set_map(Set) when is_map(Set) -> Set;
set_map({_, Map}) when is_map(Map) -> Map.

%%
%% Scenarios: a function that needs a process, as {Ernest, Host}, each side
%% its call, or made/2's `{made, Make}` where the call needs something made
%% first, Host `none` where no one operation of the host's does the same
%% work; {within, Other} where another's scenario measures it; and
%% {not_measured, Reason}. Nothing is made as the rows are listed: a side's
%% program, listener, socket, table, file or open /dev/null is made in its
%% measurement's process, which owns it, so that it ends with it (report
%% Appendix E.18, E.23, the Ets library's section), and what it makes is
%% what its one call needs.
%%

-define(SIZE, 100).
-define(LOOPBACK, <<"127.0.0.1">>).

scenarios(Dir) ->
    Bytes = binary:copy(<<"x">>, ?SIZE),
    lists:append([clock_scenarios(), fs_scenarios(Dir, Bytes), io_scenarios(Bytes),
                  os_scenarios(Bytes), process_scenarios(), supervisor_scenarios(),
                  tcp_scenarios(Bytes), terminal_scenarios(), ets_scenarios(),
                  peer_scenarios(), code_scenarios(), utilization_scenarios(), proxy_scenarios(),
                  http_scenarios(), uri_scenarios(), regex_scenarios()]).

%% A side whose call needs what Make makes, made in the measurement's
%% process, Side giving the call from it.
made(Make, Side) ->
    {made, fun(Measure) -> Measure(Side(Make())) end}.

dev_null() ->
    {ok, Fd} = file:open("/dev/null", [write, raw, binary]),
    Fd.

clock_scenarios() ->
    Wrap = fun(Time) -> Time end,
    Clock = ern_named:functions('ern@clock'),
    ClockAlarm = Clock(alarm),
    ClockAlarmAt = Clock(alarmAt),
    ClockCancel = Clock(cancel),
    ClockSleep = Clock(sleep),
    [{<<"Clock.now">>, {Clock(now), fun() -> erlang:system_time(millisecond) end}},
     {<<"Clock.monotonic">>,
      {Clock(monotonic), fun() -> erlang:monotonic_time(millisecond) end}},
     {<<"Clock.monotonicMicros">>,
      {Clock(monotonicMicros), fun() -> erlang:monotonic_time(microsecond) end}},
     {<<"Clock.alarm">>, {fun() -> ClockAlarm(3600000, Wrap) end,
                          fun() -> erlang:send_after(3600000, erlang:self(), alarm) end}},
     {<<"Clock.alarmAt">>,
      {fun() -> ClockAlarmAt(erlang:system_time(millisecond) + 3600000, Wrap) end,
       fun() -> erlang:send_after(3600000, erlang:self(), alarm) end}},
     %% an alarm set and canceled, beside a timer started and canceled
     {<<"Clock.cancel">>,
      {fun() -> ClockCancel(ClockAlarm(3600000, Wrap)) end,
       fun() -> erlang:cancel_timer(erlang:send_after(3600000, erlang:self(), alarm)) end}},
     %% a sleep that ends at once, beside the host's receive that does
     {<<"Clock.sleep">>, {fun() -> ClockSleep(0) end, fun() -> receive after 0 -> ok end end}}].

%% Each measurement works in a directory of its own under Dir, which holds
%% what its row needs (fs_made/3), so that the next one's is made again.
fs_scenarios(Dir, Bytes) ->
    Holding = fun(Needs) -> fun() -> fs_made(Dir, Needs, Bytes) end end,
    Fs = ern_named:functions('ern@fs'),
    FsRead = Fs(read),
    FsOpen = Fs(open),
    FsReadAt = Fs(readAt),
    FsStatOpen = Fs(statOpen),
    FsClose = Fs(close),
    FsWrite = Fs(write),
    FsAppend = Fs(append),
    FsList = Fs(list),
    FsStat = Fs(stat),
    FsMakeDir = Fs(makeDir),
    FsRemove = Fs(remove),
    FsRename = Fs(rename),
    FsCopy = Fs(copy),
    FsMakeSymlink = Fs(makeSymlink),
    FsMakeHardLink = Fs(makeHardLink),
    FsReadLink = Fs(readLink),
    FsMakeFile = Fs(makeFile),
    FsMakeTempDir = Fs(makeTempDir),
    FsSetModified = Fs(setModified),
    FsSetMode = Fs(setMode),
    FsSync = Fs(sync),
    [{<<"Fs.read">>,
      {made(Holding([file]), fun({_, P}) -> fun() -> FsRead(P("file"), 5000) end end),
       made(Holding([file]), fun({In, _}) -> fun() -> file:read_file(In("file"), [raw]) end end)}},
     %% an open file opened and closed, beside the host's raw file
     {<<"Fs.open">>,
      {made(Holding([file]),
            fun({_, P}) ->
                    fun() -> {'Right', File} = FsOpen(P("file"), 5000), FsClose(File) end
            end),
       made(Holding([file]),
            fun({In, _}) ->
                    fun() ->
                            {ok, Fd} = file:open(In("file"), [read, raw, binary]),
                            file:close(Fd)
                    end
            end)}},
     {<<"Fs.close">>, {within, <<"Fs.open">>}},
     %% a read of an open file, beside the host's read of its raw file
     {<<"Fs.readAt">>,
      {made(fs_opened(Holding, FsOpen),
            fun(File) -> fun() -> FsReadAt(File, 0, ?SIZE, 5000) end end),
       made(fs_opened_raw(Holding),
            fun(Fd) -> fun() -> {ok, _} = file:pread(Fd, 0, ?SIZE) end end)}},
     {<<"Fs.statOpen">>,
      {made(fs_opened(Holding, FsOpen), fun(File) -> fun() -> FsStatOpen(File, 5000) end end),
       made(fs_opened_raw(Holding),
            fun(Fd) -> fun() -> file:read_file_info(Fd, [raw, {time, posix}]) end end)}},
     {<<"Fs.write">>,
      {made(Holding([]), fun({_, P}) -> fun() -> FsWrite(P("written"), Bytes, 5000) end end),
       made(Holding([]),
            fun({In, _}) -> fun() -> file:write_file(In("written"), Bytes, [raw]) end end)}},
     {<<"Fs.append">>,
      {made(Holding([]), fun({_, P}) -> fun() -> FsAppend(P("appended"), Bytes, 5000) end end),
       made(Holding([]),
            fun({In, _}) -> fun() -> file:write_file(In("appended"), Bytes, [append, raw]) end
            end)}},
     {<<"Fs.list">>,
      {made(Holding([dir]), fun({_, P}) -> fun() -> FsList(P("dir"), 5000) end end),
       made(Holding([dir]),
            fun({In, _}) ->
                    fun() ->
                            {ok, Names} = file:list_dir(In("dir")),
                            [file:read_link_info(filename:join(In("dir"), Name), [raw])
                             || Name <- Names]
                    end
            end)}},
     {<<"Fs.stat">>,
      {made(Holding([file]), fun({_, P}) -> fun() -> FsStat(P("file"), 5000) end end),
       made(Holding([file]),
            fun({In, _}) -> fun() -> file:read_link_info(In("file"), [raw]) end end)}},
     {<<"Fs.makeDir">>,
      {made(Holding([]),
            fun({In, P}) -> fun() -> FsMakeDir(P("made"), 5000), file:del_dir(In("made")) end end),
       made(Holding([]),
            fun({In, _}) -> fun() -> file:make_dir(In("made")), file:del_dir(In("made")) end
            end)}},
     {<<"Fs.remove">>,
      {made(Holding([]),
            fun({In, P}) ->
                    fun() -> file:write_file(In("removed"), <<>>), FsRemove(P("removed"), 5000) end
            end),
       made(Holding([]),
            fun({In, _}) ->
                    fun() ->
                            file:write_file(In("removed"), <<>>),
                            file:delete(In("removed"), [raw])
                    end
            end)}},
     {<<"Fs.rename">>,
      {made(Holding([file]),
            fun({_, P}) ->
                    fun() ->
                            FsRename(P("file"), P("renamed"), 5000),
                            FsRename(P("renamed"), P("file"), 5000)
                    end
            end),
       made(Holding([file]),
            fun({In, _}) ->
                    fun() ->
                            file:rename(In("file"), In("renamed")),
                            file:rename(In("renamed"), In("file"))
                    end
            end)}},
     {<<"Fs.copy">>,
      {made(Holding([file]), fun({_, P}) -> fun() -> FsCopy(P("file"), P("copied"), 5000) end end),
       made(Holding([file]),
            fun({In, _}) -> fun() -> file:copy(In("file"), In("copied")) end end)}},
     {<<"Fs.makeSymlink">>,
      {made(Holding([file]),
            fun({In, P}) ->
                    fun() -> FsMakeSymlink(P("linked"), P("file"), 5000), file:delete(In("linked"))
                    end
            end),
       made(Holding([file]),
            fun({In, _}) ->
                    fun() -> file:make_symlink(In("file"), In("linked")), file:delete(In("linked"))
                    end
            end)}},
     {<<"Fs.makeHardLink">>,
      {made(Holding([file]),
            fun({In, P}) ->
                    fun() -> FsMakeHardLink(P("hard"), P("file"), 5000), file:delete(In("hard")) end
            end),
       made(Holding([file]),
            fun({In, _}) ->
                    fun() -> file:make_link(In("file"), In("hard")), file:delete(In("hard")) end
            end)}},
     {<<"Fs.readLink">>,
      {made(Holding([file, link]), fun({_, P}) -> fun() -> FsReadLink(P("link"), 5000) end end),
       made(Holding([file, link]),
            fun({In, _}) -> fun() -> file:read_link_all(In("link")) end end)}},
     {<<"Fs.makeFile">>,
      {made(Holding([]),
            fun({In, P}) -> fun() -> FsMakeFile(P("new"), Bytes, 5000), file:delete(In("new")) end
            end),
       made(Holding([]),
            fun({In, _}) ->
                    fun() ->
                            {ok, Fd} = file:open(In("new"), [write, exclusive, raw, binary]),
                            ok = file:write(Fd, Bytes),
                            ok = file:close(Fd),
                            file:delete(In("new"))
                    end
            end)}},
     %% a directory of a random name made in TMPDIR's or /tmp, its mode set
     %% and then removed, beside the host's three steps
     {<<"Fs.makeTempDir">>,
      {fun() ->
               {'Right', {'Path', Made}} = FsMakeTempDir(5000),
               file:del_dir(Made)
       end,
       fun() ->
               Parent = case os:getenv("TMPDIR") of
                            Set when Set =/= false, Set =/= "" -> Set;
                            _ -> "/tmp"
                        end,
               Name = <<"ern-", (binary:encode_hex(rand:bytes(8), lowercase))/binary>>,
               Made = filename:join(Parent, Name),
               ok = file:make_dir(Made),
               ok = file:change_mode(Made, 8#700),
               file:del_dir(Made)
       end}},
     {<<"Fs.setModified">>,
      {made(Holding([file]),
            fun({_, P}) -> fun() -> FsSetModified(P("file"), 86400000, 5000) end end),
       made(Holding([file]),
            fun({In, _}) ->
                    fun() ->
                            file:write_file_info(In("file"), #file_info{mtime = 86400},
                                                 [{time, posix}, raw])
                    end
            end)}},
     {<<"Fs.setMode">>,
      {made(Holding([file]), fun({_, P}) -> fun() -> FsSetMode(P("file"), 8#644, 5000) end end),
       made(Holding([file]),
            fun({In, _}) -> fun() -> file:change_mode(In("file"), 8#644) end end)}},
     %% a file just written synced, beside the host's open, sync and close of
     %% it: both wait for the disk, so the row is the disk's time and what Ernest
     %% adds to it, the stat that keeps a named pipe from being opened among it
     {<<"Fs.sync">>,
      {made(Holding([file]), fun({_, P}) -> fun() -> FsSync(P("file"), 5000) end end),
       made(Holding([file]),
            fun({In, _}) ->
                    fun() ->
                            {ok, Fd} = file:open(In("file"), [read, raw]),
                            ok = file:sync(Fd),
                            file:close(Fd)
                    end
            end)}}].

%% The file of a directory Holding makes, opened by `Fs.open`, which the
%% measurement's process owns, and by the host's raw open, whose file is
%% that process's.
fs_opened(Holding, FsOpen) ->
    fun() ->
            {_, P} = (Holding([file]))(),
            {'Right', File} = FsOpen(P("file"), 5000),
            File
    end.

fs_opened_raw(Holding) ->
    fun() ->
            {In, _} = (Holding([file]))(),
            {ok, Fd} = file:open(In("file"), [read, raw, binary]),
            Fd
    end.

%% A directory of its own under Dir, holding each of Needs: `file`, Bytes;
%% `dir`, a directory of SIZE empty files; `link`, a link to the file. The
%% functions that name a file in it, the host's path and the Path.
fs_made(Dir, Needs, Bytes) ->
    Own = filename:join(Dir, "fs_" ++ integer_to_list(erlang:unique_integer([positive]))),
    ok = filelib:ensure_path(Own),
    In = fun(Name) -> filename:join(Own, Name) end,
    [ok = fs_need(Need, In, Bytes) || Need <- Needs],
    {In, fun(Name) -> {'Path', list_to_binary(In(Name))} end}.

fs_need(file, In, Bytes) ->
    file:write_file(In("file"), Bytes);
fs_need(dir, In, _) ->
    ok = filelib:ensure_path(In("dir")),
    [ok = file:write_file(filename:join(In("dir"), integer_to_list(I)), <<>>)
     || I <- lists:seq(1, ?SIZE)],
    ok;
fs_need(link, In, _) ->
    file:make_symlink(In("file"), In("link")).

%% The host's side writes to /dev/null, opened in the measurement's
%% process, whose file it is. Io.log's is the text alone, so that its row
%% shows what the stamp adds (Appendix E.1).
io_scenarios(Bytes) ->
    Text = text(?SIZE),
    Io = ern_named:functions('ern@io'),
    IoPrint = Io(print),
    IoPrintln = Io(println),
    IoPrintError = Io(printError),
    IoPrintlnError = Io(printlnError),
    IoLog = Io(log),
    IoWrite = Io(write),
    IoWriteError = Io(writeError),
    IoDebug = Io(debug),
    Written = fun(Data) ->
                      made(fun dev_null/0,
                           fun(DevNull) -> fun() -> file:write(DevNull, Data) end end)
              end,
    [{<<"Io.print">>, {fun() -> IoPrint(Text) end, Written(Text)}},
     {<<"Io.println">>, {fun() -> IoPrintln(Text) end, Written(Text)}},
     {<<"Io.printError">>, {fun() -> IoPrintError(Text) end, Written(Text)}},
     {<<"Io.printlnError">>, {fun() -> IoPrintlnError(Text) end, Written(Text)}},
     {<<"Io.log">>, {fun() -> IoLog(Text) end, Written(Text)}},
     {<<"Io.write">>, {fun() -> IoWrite(Bytes) end, Written(Bytes)}},
     {<<"Io.writeError">>, {fun() -> IoWriteError(Bytes) end, Written(Bytes)}},
     %% the descriptor the compiler passes for the value's type (Appendix E.1)
     {<<"Io.debug">>,
      {fun() -> IoDebug(lists:seq(1, ?SIZE), any) end,
       made(fun dev_null/0,
            fun(DevNull) ->
                    fun() -> file:write(DevNull, io_lib:format("~p~n", [lists:seq(1, ?SIZE)])) end
            end)}},
     {<<"Io.readLine">>, {not_measured, <<"reads standard input">>}},
     {<<"Io.read">>, {not_measured, <<"reads standard input">>}}].

os_scenarios(Bytes) ->
    Os = ern_named:functions('ern@os'),
    OsRead = Os(read),
    OsReadForever = Os(readForever),
    OsStart = Os(start),
    OsStartTerminal = Os(startTerminal),
    OsResize = Os(resize),
    OsRun = Os(run),
    OsWrite = Os(write),
    OsCloseInput = Os(closeInput),
    OsGive = Os(give),
    OsSignal = Os(signal),
    FromAddress = ern_named:function('ern@process', fromAddress),
    OsSubscribeTermination = Os(subscribeTermination),
    %% report Appendix E.23: commands that inherit the environment and the
    %% working directory
    Here = {'Path', ern_os:working_directory()},
    Inherited = {'Inherited', []},
    True = {'Command', <<"true">>, [], <<>>, Inherited, Here},
    Cat = {'Command', <<"cat">>, [], <<>>, Inherited, Here},
    Deaf = {'Command', <<"sh">>, [<<"-c">>, <<"trap '' HUP; echo ready; exec cat">>], <<>>,
            Inherited, Here},
    %% report Appendix E.23: a program read to its exit status, and its
    %% process, which lives on after the exit, then killed, as Os.run kills
    %% the one it ran, so that the rows' runs leave none behind
    Exited = fun Exited(Program) ->
                     case OsRead(Program, 5000) of
                         {'Right', {'Exited', _}} -> ern_rt:kill(Program);
                         {'Right', _} -> Exited(Program)
                     end
             end,
    %% the host's program Name started on Arguments, and its exit status
    %% waited for
    HostRun = fun(Name, Arguments) ->
                      fun() ->
                              Port = erlang:open_port({spawn_executable, os:find_executable(Name)},
                                                      [{args, Arguments}, exit_status, binary]),
                              receive {Port, {exit_status, _}} -> ok end
                      end
              end,
    %% the programs a row's side starts, in the measurement's process, which
    %% owns them: cat to echo what it is written, a program that ignores the
    %% hangup once it says so, and cat under a terminal; and the host's cat
    Echo = fun() -> {'Right', Program} = OsStart(Cat), Program end,
    Ignoring = fun() ->
                       {'Right', Program} = OsStart(Deaf),
                       {'Right', {'Stdout', <<"ready\n">>}} = OsRead(Program, 5000),
                       Program
               end,
    TerminalSize = {'Size', 24, 80},
    Sized = fun() -> {'Right', Program} = OsStartTerminal(Cat, TerminalSize), Program end,
    HostEcho = fun() ->
                       erlang:open_port({spawn_executable, os:find_executable("cat")},
                                        [binary, stream])
               end,
    Size = byte_size(Bytes),
    HostWritten = fun(Port) ->
                          fun() -> erlang:port_command(Port, Bytes), port_echoed(Port, Size) end
                  end,
    [{<<"Os.run">>, {fun() -> {'Right', _} = OsRun(True, 5000) end, HostRun("true", [])}},
     {<<"Os.start">>, {fun() -> {'Right', Program} = OsStart(True), Exited(Program) end,
                       HostRun("true", [])}},
     %% the host has no terminal to start a program under, so its side
     %% starts the program as Os.start's does
     {<<"Os.startTerminal">>,
      {fun() -> {'Right', Program} = OsStartTerminal(True, TerminalSize), Exited(Program) end,
       HostRun("true", [])}},
     %% the host has no terminal to resize, and the program's process
     %% answers without waiting on its helper
     {<<"Os.resize">>,
      {made(Sized, fun(Program) -> fun() -> {'Right', 'Unit'} = OsResize(Program, TerminalSize) end
                   end),
       none}},
     {<<"Os.write">>,
      {made(Echo,
            fun(Program) ->
                    fun() ->
                            OsWrite(Program, Bytes, 5000),
                            echoed(fun() -> OsRead(Program, 5000) end, Size)
                    end
            end),
       made(HostEcho, HostWritten)}},
     {<<"Os.read">>, {within, <<"Os.write">>}},
     {<<"Os.readForever">>,
      {made(Echo,
            fun(Program) ->
                    fun() ->
                            OsWrite(Program, Bytes, 5000),
                            echoed(fun() -> OsReadForever(Program) end, Size)
                    end
            end),
       made(HostEcho, HostWritten)}},
     %% the host cannot close a program's input alone, so its side starts the
     %% same program on an input that has ended and waits for its end
     {<<"Os.closeInput">>,
      {fun() -> {'Right', Program} = OsStart(Cat), OsCloseInput(Program), Exited(Program) end,
       HostRun("cat", ["/dev/null"])}},
     %% the host has no way to send a program a signal, which the helper
     %% sends for Ernest
     {<<"Os.signal">>,
      {made(Ignoring, fun(Program) -> fun() -> {'Right', 'Unit'} = OsSignal(Program, 'Hangup') end
                      end),
       none}},
     {<<"Os.give">>,
      {made(Echo, fun(Program) -> fun() -> OsGive(Program, FromAddress(ern_rt:self())) end end),
       made(HostEcho, fun(Port) -> fun() -> erlang:port_connect(Port, erlang:self()) end end)}},
     {<<"Os.exit">>, {not_measured, <<"ends the program, or faults the caller">>}},
     %% a row of the runtime's, as Process.subscribeFaults's is, which the
     %% host has no counterpart of
     {<<"Os.subscribeTermination">>,
      {fun() -> OsSubscribeTermination(fun(Reply) -> Reply end) end, none}}].

%% Reads what a program or a socket gives back until Size bytes are in.
echoed(Read, Size) ->
    echoed(Read, Size, 0).

echoed(_, Size, Count) when Count >= Size -> ok;
echoed(Read, Size, Count) ->
    {'Right', Piece} = Read(),
    echoed(Read, Size, Count + piece_size(Piece)).

piece_size({'Stdout', Bytes}) -> byte_size(Bytes);
piece_size(Bytes) when is_binary(Bytes) -> byte_size(Bytes).

port_echoed(Port, Size) ->
    port_echoed(Port, Size, 0).

port_echoed(_, Size, Count) when Count >= Size -> ok;
port_echoed(Port, Size, Count) ->
    receive {Port, {data, Bytes}} -> port_echoed(Port, Size, Count + byte_size(Bytes)) end.

%% A row that reads a process reads the measurement's own.
process_scenarios() ->
    Process = ern_named:functions('ern@process'),
    ProcessFromAddress = Process(fromAddress),
    ProcessStatus = Process(status),
    ProcessLive = Process(live),
    ProcessFromReply = Process(fromReply),
    ProcessSubscribeFaults = Process(subscribeFaults),
    ProcessOwned = Process(owned),
    ProcessPeer = Process(peer),
    ProcessRun = Process(run),
    Me = fun() -> ProcessFromAddress(ern_rt:self()) end,
    %% a call's reply as the runtime makes it, a reference and the caller
    %% (report §12.2)
    Reply = fun() -> {erlang:make_ref(), erlang:self()} end,
    Waiting = fun() -> receive _ -> ok end end,
    [{<<"Process.fromAddress">>,
      {fun() -> ProcessFromAddress(ern_rt:self()) end, fun() -> erlang:self() end}},
     %% the host's own part of the read, the caller beside the reference
     {<<"Process.fromReply">>,
      {made(Reply, fun(Made) -> fun() -> ProcessFromReply(Made) end end),
       made(Reply, fun(Made) -> fun() -> element(2, Made) end end)}},
     {<<"Process.status">>, {made(Me, fun(Mine) -> fun() -> ProcessStatus(Mine) end end),
                             fun() -> erlang:process_info(erlang:self(),
                                                          [message_queue_len, status, memory,
                                                           garbage_collection_info])
                             end}},
     {<<"Process.live">>, {fun() -> ProcessLive() end, fun() -> erlang:processes() end}},
     %% each side kills a process of the host's spawned for it, whose spawn
     %% both pay
     {<<"kill">>, {fun() -> ern_rt:kill(spawn(Waiting)) end,
                   fun() -> exit(spawn(Waiting), kill) end}},
     %% what watches the process, the host's own part of the read
     {<<"Process.owned">>, {made(Me, fun(Mine) -> fun() -> ProcessOwned(Mine) end end),
                            fun() -> erlang:process_info(erlang:self(), monitored_by) end}},
     %% the host's own part of the read, the node the process is on
     {<<"Process.peer">>, {made(Me, fun(Mine) -> fun() -> ProcessPeer(Mine) end end),
                           fun() -> node(erlang:self()) =:= node() end}},
     {<<"Process.subscribeFaults">>,
      {fun() -> ProcessSubscribeFaults(fun(Report) -> Report end) end, none}},
     %% the site the compiler passes as the last argument (E.21); the
     %% host's one message for a value or an end, a monitored process whose
     %% exit carries its value
     {<<"Process.run">>,
      {fun() -> ProcessRun(fun() -> 'Unit' end, <<"ern_measure:run">>) end,
       fun() ->
               {_, Ref} = spawn_monitor(fun() -> exit({value, 'Unit'}) end),
               receive {'DOWN', Ref, _, _, {value, Value}} -> Value end
       end}}].

%% Supervisor.child's group, which nothing owns, is killed before its
%% measurement answers.
supervisor_scenarios() ->
    Supervisor = ern_named:functions('ern@supervisor'),
    SupervisorGroup = Supervisor(group),
    SupervisorChild = Supervisor(child),
    Waits = fun() -> receive stop -> 'Unit' end end,
    HostSpawned = fun() -> exit(erlang:spawn(Waits), kill) end,
    [{<<"Supervisor.group">>,
      {fun() ->
               ern_rt:kill(ern_rt:spawn(SupervisorGroup('OneForOne', 'Unlimited'),
                                        <<"ern_measure:group">>))
       end,
       HostSpawned}},
     {<<"Supervisor.child">>,
      {{made, fun(Measure) ->
                      Group = ern_rt:spawn(SupervisorGroup('OneForOne', 'Unlimited'),
                                           <<"ern_measure:group">>),
                      try
                          Measure(fun() ->
                                          ern_rt:kill(ern_rt:spawn(SupervisorChild(Group, Waits),
                                                                   <<"ern_measure:child">>))
                                  end)
                      after
                          ern_rt:kill(Group)
                      end
              end},
       HostSpawned}}].

tcp_scenarios(Bytes) ->
    Tcp = ern_named:functions('ern@tcp'),
    TcpListen = Tcp(listen),
    TcpPort = Tcp(port),
    TcpConnect = Tcp(connect),
    TcpAccept = Tcp(accept),
    TcpAcceptForever = Tcp(acceptForever),
    TcpCloseListener = Tcp(closeListener),
    TcpClose = Tcp(close),
    TcpWrite = Tcp(write),
    TcpRead = Tcp(read),
    TcpReadForever = Tcp(readForever),
    TcpGive = Tcp(give),
    FromAddress = ern_named:function('ern@process', fromAddress),
    TcpRemote = Tcp(remote),
    TcpLocal = Tcp(local),
    Options = host_listening(),
    Size = byte_size(Bytes),
    [{<<"Tcp.listen">>,
      {fun() -> {'Right', Other} = TcpListen(?LOOPBACK, 0), TcpCloseListener(Other) end,
       fun() -> {ok, Other} = gen_tcp:listen(0, Options), gen_tcp:close(Other) end}},
     {<<"Tcp.closeListener">>, {within, <<"Tcp.listen">>}},
     {<<"Tcp.port">>,
      {made(fun tcp_listened/0, fun({Listener, _}) -> fun() -> TcpPort(Listener) end end),
       made(fun host_listened/0, fun({Listener, _}) -> fun() -> inet:port(Listener) end end)}},
     {<<"Tcp.connect">>,
      {made(fun tcp_listened/0,
            fun({Listener, Port}) ->
                    fun() ->
                            {'Right', Near} = TcpConnect(?LOOPBACK, Port, 1000),
                            {'Right', Far} = TcpAccept(Listener, 1000),
                            TcpClose(Near),
                            TcpClose(Far)
                    end
            end),
       made(fun host_listened/0, fun({Listener, Port}) -> host_connect(Listener, Port) end)}},
     {<<"Tcp.accept">>, {within, <<"Tcp.connect">>}},
     {<<"Tcp.acceptForever">>,
      {made(fun tcp_listened/0,
            fun({Listener, Port}) ->
                    fun() ->
                            {'Right', Near} = TcpConnect(?LOOPBACK, Port, 1000),
                            {'Right', Far} = TcpAcceptForever(Listener),
                            TcpClose(Near),
                            TcpClose(Far)
                    end
            end),
       made(fun host_listened/0, fun({Listener, Port}) -> host_connect(Listener, Port) end)}},
     {<<"Tcp.close">>, {within, <<"Tcp.connect">>}},
     {<<"Tcp.write">>,
      {made(fun tcp_paired/0,
            fun({Client, Server}) ->
                    fun() ->
                            TcpWrite(Client, Bytes, 1000),
                            echoed(fun() -> TcpRead(Server, 1000) end, Size)
                    end
            end),
       made(fun host_paired/0, fun({Client, Server}) -> host_sent(Client, Server, Bytes) end)}},
     {<<"Tcp.read">>, {within, <<"Tcp.write">>}},
     {<<"Tcp.readForever">>,
      {made(fun tcp_paired/0,
            fun({Client, Server}) ->
                    fun() ->
                            TcpWrite(Client, Bytes, 1000),
                            echoed(fun() -> TcpReadForever(Server) end, Size)
                    end
            end),
       made(fun host_paired/0, fun({Client, Server}) -> host_sent(Client, Server, Bytes) end)}},
     {<<"Tcp.give">>,
      {made(fun tcp_connected/0,
            fun({_, Client}) -> fun() -> TcpGive(Client, FromAddress(ern_rt:self())) end end),
       made(fun host_connected/0,
            fun({_, Client}) -> fun() -> gen_tcp:controlling_process(Client, erlang:self()) end
            end)}},
     {<<"Tcp.remote">>,
      {made(fun tcp_connected/0, fun({_, Client}) -> fun() -> TcpRemote(Client) end end),
       made(fun host_connected/0, fun({_, Client}) -> fun() -> inet:peername(Client) end end)}},
     {<<"Tcp.local">>,
      {made(fun tcp_connected/0, fun({_, Client}) -> fun() -> TcpLocal(Client) end end),
       made(fun host_connected/0, fun({_, Client}) -> fun() -> inet:sockname(Client) end end)}}].

%% The host's connect, its accept and both sockets closed, as Tcp.connect's
%% and Tcp.acceptForever's are.
host_connect(Listener, Port) ->
    fun() ->
            {ok, Near} = gen_tcp:connect({127, 0, 0, 1}, Port, [binary, {active, false}]),
            {ok, Far} = gen_tcp:accept(Listener),
            gen_tcp:close(Near),
            gen_tcp:close(Far)
    end.

%% The host's send of Bytes from the client, which the server receives.
host_sent(Client, Server, Bytes) ->
    fun() ->
            ok = gen_tcp:send(Client, Bytes),
            {ok, _} = gen_tcp:recv(Server, byte_size(Bytes))
    end.

%% Report Appendix E.18: a listener on the loopback and its port, a client
%% connected to it beside the listener, and a client with the socket the
%% listener accepted for it, each made in the measurement's process, which
%% owns them; and the same of the host's.
tcp_listened() ->
    Tcp = ern_named:functions('ern@tcp'),
    {'Right', Listener} = (Tcp(listen))(?LOOPBACK, 0),
    {'Right', Port} = (Tcp(port))(Listener),
    {Listener, Port}.

tcp_connected() ->
    {Listener, Port} = tcp_listened(),
    {'Right', Client} = (ern_named:function('ern@tcp', connect))(?LOOPBACK, Port, 1000),
    {Listener, Client}.

tcp_paired() ->
    {Listener, Client} = tcp_connected(),
    {'Right', Server} = (ern_named:function('ern@tcp', accept))(Listener, 1000),
    {Client, Server}.

host_listening() ->
    [binary, {active, false}, {ip, {127, 0, 0, 1}}].

host_listened() ->
    {ok, Listener} = gen_tcp:listen(0, host_listening()),
    {ok, Port} = inet:port(Listener),
    {Listener, Port}.

host_connected() ->
    {Listener, Port} = host_listened(),
    {ok, Client} = gen_tcp:connect({127, 0, 0, 1}, Port, [binary, {active, false}]),
    {Listener, Client}.

host_paired() ->
    {Listener, Client} = host_connected(),
    {ok, Server} = gen_tcp:accept(Listener),
    {Client, Server}.

%% Appendix G.11: the four readers over a loopback pair of the measurement's
%% own, the client writing a head or a body of 5 bytes and the server
%% reading it, beside the host's send and receive of the same bytes over a
%% pair of the host's own and, for a head, the host's decode_packet reading
%% it a line at a time, which the primitive stands on. The four writers
%% write a head with its body, a chunk, or a body's bytes as they are, from
%% the client, which the server reads whole, beside the host's send and
%% receive of the same bytes.
http_scenarios() ->
    Http = ern_named:functions('ern@http'),
    HttpReadRequest = Http(readRequest),
    HttpReadRequestBody = Http(readRequestBody),
    HttpReadResponse = Http(readResponse),
    HttpReadResponseBody = Http(readResponseBody),
    HttpRenderRequest = Http(renderRequest),
    HttpRenderResponse = Http(renderResponse),
    HttpWriteRequest = Http(writeRequest),
    HttpWriteResponse = Http(writeResponse),
    HttpWriteChunk = Http(writeChunk),
    HttpWriteBody = Http(writeBody),
    Tcp = ern_named:functions('ern@tcp'),
    TcpWrite = Tcp(write),
    TcpRead = Tcp(read),
    Limits = {'Limits', 8192, 65536},
    Sized = [{'Header', <<"Content-Length">>, <<"5">>}],
    RequestText = <<"GET /hello.txt HTTP/1.1\r\nHost: www.example.com\r\n"
                    "Content-Length: 5\r\n\r\n">>,
    ResponseText = <<"HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\n">>,
    Request = {'Request', <<"GET">>, <<"/hello.txt">>, {'Version', 1, 1}, Sized},
    Response = {'Response', {'Version', 1, 1}, 200, Sized},
    Body = <<"hello">>,
    Read = fun(Text, Reader) ->
                   made(fun tcp_paired/0,
                        fun({Client, Server}) ->
                                fun() ->
                                        {'Right', 'Unit'} = TcpWrite(Client, Text, 1000),
                                        {'Right', _} = Reader(Server)
                                end
                        end)
           end,
    Written = fun(Write, Text) ->
                      made(fun tcp_paired/0,
                           fun({Client, Server}) ->
                                   fun() ->
                                           {'Right', 'Unit'} = Write(Client),
                                           echoed(fun() -> TcpRead(Server, 1000) end,
                                                  byte_size(Text))
                                   end
                           end)
              end,
    HostWritten = fun(Text) ->
                          made(fun host_paired/0,
                               fun({Client, Server}) -> host_sent(Client, Server, Text) end)
                  end,
    RequestWritten = iolist_to_binary(HttpRenderRequest(Request, Body)),
    ResponseWritten = iolist_to_binary(HttpRenderResponse(Response, Body)),
    Chunk = <<"5\r\nhello\r\n">>,
    HostRead = fun(Text, Parse) ->
                       made(fun host_paired/0,
                            fun({Client, Server}) ->
                                    fun() ->
                                            ok = gen_tcp:send(Client, Text),
                                            {ok, Received} = gen_tcp:recv(Server, byte_size(Text)),
                                            Parse(Received)
                                    end
                            end)
               end,
    [{<<"Http.readRequest">>,
      {Read(RequestText, fun(Server) -> HttpReadRequest(Server, <<>>, Limits, 1000) end),
       HostRead(RequestText, fun host_head/1)}},
     {<<"Http.readResponse">>,
      {Read(ResponseText, fun(Server) -> HttpReadResponse(Server, <<>>, Limits, 1000) end),
       HostRead(ResponseText, fun host_head/1)}},
     {<<"Http.readRequestBody">>,
      {Read(Body, fun(Server) -> HttpReadRequestBody(Server, <<>>, Request, 1000, 1000) end),
       HostRead(Body, fun(Received) -> Received end)}},
     {<<"Http.readResponseBody">>,
      {Read(Body, fun(Server) -> HttpReadResponseBody(Server, <<>>, Response, 1000, 1000) end),
       HostRead(Body, fun(Received) -> Received end)}},
     %% a head rendered from a request or a response that is whole, since a
     %% drawn method or target is empty, which the renderer faults on (G.11)
     {<<"Http.renderRequest">>,
      {fun() -> HttpRenderRequest(Request, Body) end,
       fun() -> iolist_to_binary([RequestText, Body]) end}},
     {<<"Http.renderResponse">>,
      {fun() -> HttpRenderResponse(Response, Body) end,
       fun() -> iolist_to_binary([ResponseText, Body]) end}},
     {<<"Http.writeRequest">>,
      {Written(fun(Client) -> HttpWriteRequest(Client, Request, Body, 1000) end, RequestWritten),
       HostWritten(RequestWritten)}},
     {<<"Http.writeResponse">>,
      {Written(fun(Client) -> HttpWriteResponse(Client, Response, Body, 1000) end,
               ResponseWritten),
       HostWritten(ResponseWritten)}},
     {<<"Http.writeChunk">>,
      {Written(fun(Client) -> HttpWriteChunk(Client, Body, 1000) end, Chunk),
       HostWritten(Chunk)}},
     {<<"Http.writeBody">>,
      {Written(fun(Client) -> HttpWriteBody(Client, Body, 1000) end, Body),
       HostWritten(Body)}}].

%% A head read by the host's decode_packet, its first line and then its
%% header lines to the empty one.
host_head(Bytes) ->
    {ok, _, Rest} = erlang:decode_packet(http_bin, Bytes, [{packet_size, 8192}]),
    host_headers(Rest).

host_headers(Bytes) ->
    case erlang:decode_packet(httph_bin, Bytes, [{packet_size, 8192}]) of
        {ok, http_eoh, Rest} -> Rest;
        {ok, {http_header, _, _, _, _}, Rest} -> host_headers(Rest)
    end.

terminal_scenarios() ->
    [{<<"Terminal.subscribe">>, {not_measured, <<"reads a terminal">>}},
     {<<"Terminal.size">>, {not_measured, <<"reads a terminal">>}}].

%% Appendix E.27: a service as the compiler makes it, with its type's
%% hash; an offer and its withdrawal beside the host's two tables written
%% and emptied; the peers' names, and the utilizations held of them, none
%% in a run of one node, beside the host's read of the names; a
%% utilization set beside the host's row written. A find, a spawn, a
%% compute on a peer named or picked and a utilization act on a peer,
%% which a run of one node cannot reach; `make bench`'s node parts measure
%% them, the pick among them, on real nodes.
peer_scenarios() ->
    Peer = ern_named:functions('ern@peer'),
    PeerOffer = Peer(offer),
    PeerPeers = Peer(peers),
    PeerUtilizations = Peer(utilizations),
    PeerSetUtilization = Peer(setUtilization),
    {Name, Hash} = {<<"measured">>, <<0:256>>},
    Withdrawn = fun(Me) ->
                    ets:delete(ern_offers, {Name, Hash}),
                    ets:delete_object(ern_offered, {Me, {Name, Hash}})
                end,
    %% the host's two tables, made in the measurement's process, which owns
    %% them, with the address offered
    HostTables = fun() ->
                         {ets:new(ern_measure_offers, [ordered_set, public]),
                          ets:new(ern_measure_offered, [bag, public]), ern_rt:self()}
                 end,
    AcrossNodes = {not_measured, <<"acts on a peer, which a run of one node cannot reach">>},
    [{<<"Peer.service">>, {fun() -> ern_peer:service(Name, Hash) end,
                           fun() -> {'Service', Name, Hash} end}},
     {<<"Peer.offer">>,
      {made(fun() -> ern_rt:self() end,
            fun(Me) -> fun() -> PeerOffer(ern_peer:service(Name, Hash), Me), Withdrawn(Me) end end),
       made(HostTables,
            fun({Offers, Offered, Me}) ->
                    fun() ->
                            ets:insert_new(Offers, {{Name, Hash}, Me, Me}),
                            ets:insert(Offered, {Me, {Name, Hash}}),
                            ets:delete(Offers, {Name, Hash}),
                            ets:delete_object(Offered, {Me, {Name, Hash}})
                    end
            end)}},
     {<<"Peer.find">>, AcrossNodes},
     {<<"Peer.spawn">>, AcrossNodes},
     {<<"Peer.spawnMonitored">>, AcrossNodes},
     {<<"Peer.computeAnywhere">>, AcrossNodes},
     {<<"Peer.compute">>, AcrossNodes},
     {<<"Peer.utilization">>, AcrossNodes},
     {<<"Peer.peers">>, {fun() -> PeerPeers() end,
                         fun() -> persistent_term:get({ern_peer, names}, []) end}},
     {<<"Peer.utilizations">>, {fun() -> PeerUtilizations() end,
                                fun() -> persistent_term:get({ern_peer, names}, []) end}},
     {<<"Peer.setUtilization">>,
      {fun() -> PeerSetUtilization(0.5) end,
       made(fun() -> ets:new(ern_measure_launch, [set, public]) end,
            fun(Launch) -> fun() -> ets:insert(Launch, {utilization, 0.5}) end end)}}].

%% Appendix E.28: a compiled module's hashes beside the host's read of its
%% forms' chunk; a load of a module the node holds already, its file read,
%% its forms verified and nothing loaded or evaluated, beside the host's
%% read of the file and its code's digest; and the processes that run a
%% function, its hash read from the module's file, beside the host's read
%% of each process's stack.
code_scenarios() ->
    Code = ern_named:functions('ern@code'),
    CodeHashes = Code(hashes),
    CodeLoad = Code(load),
    CodeRunning = Code(running),
    File = filename:join(ern_prelude:stdlib_directory(), "bool.erc"),
    Path = {'Path', list_to_binary(File)},
    Hashed = fun() ->
                     {ok, Bytes} = file:read_file(File),
                     {ok, #recorded{definitions = [#definition{hash = Hash} | _]}} =
                         ern_canonical:read(Bytes),
                     Hash
             end,
    [{<<"Code.hashes">>, {fun() -> CodeHashes(Path) end,
                          fun() ->
                              {ok, Read} = file:read_file(File),
                              beam_lib:chunks(Read, ["ErnC"])
                          end}},
     {<<"Code.load">>, {fun() -> CodeLoad(Path) end,
                        fun() ->
                            {ok, Read} = file:read_file(File),
                            beam_lib:md5(Read)
                        end}},
     {<<"Code.running">>,
      {made(Hashed, fun(Hash) -> fun() -> CodeRunning(Hash) end end),
       fun() -> [erlang:process_info(Pid, current_stacktrace) || Pid <- ern_rt:processes()] end}}].

%% Appendix G.4: the runtime's two measures beside the host's statistics,
%% and the host's services' three, which answer None where the service does
%% not run, as in this launch, beside the host's look for the service.
utilization_scenarios() ->
    Utilization = ern_named:functions('ern@utilization'),
    UtilizationRunQueue = Utilization(runQueue),
    UtilizationSchedulers = Utilization(schedulers),
    UtilizationCpu = Utilization(cpu),
    UtilizationMemory = Utilization(memory),
    UtilizationDisk = Utilization(disk),
    WallTime = fun() ->
                   erlang:system_flag(scheduler_wall_time, true),
                   erlang:statistics(scheduler_wall_time),
                   erlang:statistics(scheduler_wall_time)
               end,
    [{<<"Utilization.runQueue">>, {fun() -> UtilizationRunQueue() end,
                                   fun() -> erlang:statistics(total_run_queue_lengths) end}},
     {<<"Utilization.schedulers">>, {fun() -> UtilizationSchedulers(0) end, WallTime}},
     {<<"Utilization.cpu">>, {fun() -> UtilizationCpu() end,
                              fun() -> erlang:whereis(cpu_sup) end}},
     {<<"Utilization.memory">>, {fun() -> UtilizationMemory() end,
                                 fun() -> erlang:whereis(memsup) end}},
     {<<"Utilization.disk">>, {fun() -> UtilizationDisk() end,
                               fun() -> erlang:whereis(disksup) end}}].

%% Appendix G.7: a proxy started and ended, its find answering
%% at once in a launch that is no node, beside a process spawned and
%% ended; the service's hash is no type's, since nothing finds it.
proxy_scenarios() ->
    Proxy = ern_named:functions('ern@proxy'),
    ProxyStart = Proxy(start),
    Service = {'Service', <<"measured">>, <<0:256>>},
    [{<<"Proxy.start">>,
      {fun() -> ern_rt:kill(ern_rt:process_of(ProxyStart(Service, 1000))) end,
       fun() -> exit(spawn(fun() -> receive _ -> ok end end), kill) end}}].

%% Appendix G.12: a reference written whole, since one drawn from its type
%% holds a space, which no text writes and `Uri.toString` faults on, beside
%% the host's recomposition of the same components.
uri_scenarios() ->
    UriToString = (ern_named:functions('ern@uri'))(toString),
    Reference = {'Reference', {'Some', <<"https">>},
                 {'Some', {'Authority', 'None', <<"example.com">>, {'Some', 8443}}},
                 <<"/docs/index.html">>, {'Some', <<"lang=en">>}, {'Some', <<"top">>}},
    Components = #{scheme => <<"https">>, host => <<"example.com">>, port => 8443,
                   path => <<"/docs/index.html">>, query => <<"lang=en">>, fragment => <<"top">>},
    [{<<"Uri.toString">>,
      {fun() -> UriToString(Reference) end, fun() -> uri_string:recompose(Components) end}}].

%% Appendix G.13: a pattern of two groups and a text of SIZE bytes that
%% holds seven of its matches, since a pattern is drawn from no type, each
%% function beside the host's `re` doing the same work: the compile, a
%% match anywhere with nothing captured, the first match and every match
%% as binaries, every match replaced by a function of it, and the parts
%% between the matches. The pattern is compiled once, a value no process
%% owns.
regex_scenarios() ->
    Regex = ern_named:functions('ern@regex'),
    RegexCompile = Regex(compile),
    RegexContains = Regex(contains),
    RegexFind = Regex(find),
    RegexFindAll = Regex(findAll),
    RegexReplace = Regex(replace),
    RegexSplit = Regex(split),
    Source = <<"(\\d+)-(\\d+)">>,
    {ok, Pattern} = re:compile(Source, [unicode]),
    Text = binary:part(binary:copy(<<"due 2026-11, paid 2026-12; ">>, 4), 0, ?SIZE),
    [{<<"Regex.compile">>,
      {fun() -> RegexCompile(Source) end, fun() -> re:compile(Source, [unicode]) end}},
     {<<"Regex.contains">>,
      {fun() -> RegexContains(Text, Pattern) end,
       fun() -> re:run(Text, Pattern, [{capture, none}]) end}},
     {<<"Regex.find">>,
      {fun() -> RegexFind(Text, Pattern) end,
       fun() -> re:run(Text, Pattern, [{capture, all, binary}]) end}},
     {<<"Regex.findAll">>,
      {fun() -> RegexFindAll(Text, Pattern) end,
       fun() -> re:run(Text, Pattern, [global, {capture, all, binary}]) end}},
     {<<"Regex.replace">>,
      {fun() -> RegexReplace(Text, Pattern, fun(_) -> <<"#">> end) end,
       fun() ->
               re:replace(Text, Pattern, fun(_, _) -> <<"#">> end, [global, {return, binary}])
       end}},
     {<<"Regex.split">>,
      {fun() -> RegexSplit(Text, Pattern) end,
       fun() -> re:split(Text, Pattern, [{return, binary}]) end}}].

%% A table of SIZE rows, Ernest's and the host's, made in the
%% measurement's process, which owns it (the Ets library's section).
ets_scenarios() ->
    Ets = ern_named:functions('ern@ets'),
    EtsNew = Ets(new),
    EtsPut = Ets(put),
    EtsClose = Ets(close),
    EtsGet = Ets(get),
    EtsContains = Ets(contains),
    EtsRemove = Ets(remove),
    EtsSize = Ets(size),
    EtsClear = Ets(clear),
    EtsToList = Ets(toList),
    EtsOwnedCount = Ets(ownedCount),
    Filled = fun() ->
                     Table = EtsNew(),
                     [EtsPut(Table, Key, Key) || Key <- lists:seq(1, ?SIZE)],
                     Table
             end,
    HostFilled = fun() ->
                         Table = ets:new(ern_measure, [set, public]),
                         [ets:insert(Table, {Key, Key}) || Key <- lists:seq(1, ?SIZE)],
                         Table
                 end,
    Sides = fun(Ernest, Host) -> {made(Filled, Ernest), made(HostFilled, Host)} end,
    [{<<"Ets.new">>, {fun() -> EtsClose(EtsNew()) end,
                      fun() -> ets:delete(ets:new(ern_measure, [set, public])) end}},
     {<<"Ets.close">>, {within, <<"Ets.new">>}},
     {<<"Ets.put">>, Sides(fun(Table) -> fun() -> EtsPut(Table, 7, 7) end end,
                           fun(Table) -> fun() -> ets:insert(Table, {7, 7}) end end)},
     {<<"Ets.get">>, Sides(fun(Table) -> fun() -> EtsGet(Table, 7) end end,
                           fun(Table) -> fun() -> ets:lookup(Table, 7) end end)},
     {<<"Ets.contains">>, Sides(fun(Table) -> fun() -> EtsContains(Table, 7) end end,
                                fun(Table) -> fun() -> ets:member(Table, 7) end end)},
     {<<"Ets.remove">>, Sides(fun(Table) -> fun() -> EtsRemove(Table, 0) end end,
                              fun(Table) -> fun() -> ets:delete(Table, 0) end end)},
     {<<"Ets.size">>, Sides(fun(Table) -> fun() -> EtsSize(Table) end end,
                            fun(Table) -> fun() -> ets:info(Table, size) end end)},
     {<<"Ets.clear">>,
      Sides(fun(Table) -> fun() -> EtsClear(Table), EtsPut(Table, 7, 7) end end,
            fun(Table) ->
                    fun() -> ets:delete_all_objects(Table), ets:insert(Table, {7, 7}) end
            end)},
     {<<"Ets.toList">>, Sides(fun(Table) -> fun() -> EtsToList(Table) end end,
                              fun(Table) -> fun() -> ets:tab2list(Table) end end)},
     %% the host knows a process's tables only by every table's owner
     {<<"Ets.ownedCount">>, {fun() -> EtsOwnedCount(erlang:self()) end,
                             fun() -> length([Owned || Owned <- ets:all(),
                                                       ets:info(Owned, owner) =:= erlang:self()])
                             end}}].

%%
%% The report
%%

%% A row's line in the whole table.
row_text(#{display := Display, outcome := Outcome}) ->
    [Display, "\t", outcome_text(Outcome), "\n"].

outcome_text({timed, Sizes}) ->
    lists:join("  ", [io_lib:format("~B: ~s ~s~s", [Size, ns(Ernest), bytes(Allocated),
                                                    host_text(Ernest, Host, Allocated, Of)])
                      || {Size, Ernest, Host, Allocated, Of} <- Sizes])
        ++ growth_text(Sizes);
outcome_text({system, Ernest, Host, Allocated, Of}) ->
    io_lib:format("~s ~s~s", [ns(Ernest), bytes(Allocated),
                              host_text(Ernest, Host, Allocated, Of)]);
outcome_text({within, Other}) -> ["measured with ", Other];
outcome_text({not_measured, Reason}) -> ["not measured: ", Reason];
outcome_text({failed, Reason}) -> ["FAILED: ", Reason];
outcome_text(not_listed) -> "NOT LISTED: needs a process, and has no scenario".

host_text(_, none, _, _) -> "";
host_text(Ernest, Host, Allocated, Of) ->
    io_lib:format(" (host ~s ~s, ~.1fx~s)", [ns(Host), bytes(Of), ratio(Ernest, Host),
                                              allocation_ratio(Allocated, Of)]).

%% Bytes allocated, as a person reads them.
bytes({more_than, Bytes}) -> ["more than ", bytes(Bytes)];
bytes(none) -> "";
bytes(Bytes) when Bytes >= 1048576 -> io_lib:format("~.1f MB", [Bytes / 1048576]);
bytes(Bytes) when Bytes >= 1024 -> io_lib:format("~.1f KB", [Bytes / 1024]);
bytes(Bytes) -> io_lib:format("~B B", [Bytes]).

allocation_ratio(Allocated, Of) when is_integer(Allocated), is_integer(Of), Of > 0 ->
    io_lib:format(", ~.1fx the bytes", [Allocated / Of]);
allocation_ratio(_, _) -> "".

growth_text(Sizes) ->
    case {growth(Sizes), host_growth(Sizes)} of
        {none, _} -> "";
        {Growth, none} -> io_lib:format("  growth ~Bx", [round(Growth)]);
        {Growth, Host} -> io_lib:format("  growth ~Bx (host ~Bx)", [round(Growth), round(Host)])
    end.

ns(Ns) when Ns < 0 -> ["-", ns(-Ns)];
ns(Ns) when Ns >= 1000000 -> io_lib:format("~.1f ms", [Ns / 1000000]);
ns(Ns) when Ns >= 1000 -> io_lib:format("~.1f us", [Ns / 1000]);
ns(Ns) -> io_lib:format("~B ns", [round(Ns)]).

ratio(_, Host) when Host == 0 -> 0.0;
ratio(Ernest, Host) -> Ernest / Host.

growth(Sizes) ->
    case {lists:keyfind(100, 1, Sizes), lists:keyfind(10000, 1, Sizes)} of
        {{100, Small, _, _, _}, {10000, Large, _, _, _}} when Small > 0 -> Large / Small;
        _ -> none
    end.

host_growth(Sizes) ->
    case {lists:keyfind(100, 1, Sizes), lists:keyfind(10000, 1, Sizes)} of
        {{100, _, Small, _, _}, {10000, _, Large, _, _}} when is_number(Small), Small > 0,
                                                             is_number(Large) ->
            Large / Small;
        _ ->
            none
    end.

%% past, near or under the growth line
growth_judged(Sizes) ->
    case {growth(Sizes), host_growth(Sizes)} of
        {none, _} -> under;
        {Growth, _} when Growth < ?GROWTH_FLOOR -> under;
        {Growth, none} when Growth > ?GROWTH_LINE -> past;
        {Growth, none} when Growth > ?GROWTH_NEAR -> near;
        {_, none} -> under;
        {Growth, Host} when Growth > ?HOST_GROWTH_LINE * Host -> past;
        {_, _} -> under
    end.

%% What is past the line, then the counts.
summary(Rows) ->
    Host = [{Row, Worst} || #{outcome := {timed, Sizes}} = Row <- Rows,
                            Worst <- [worst(Sizes)], Worst > ?HOST_LINE],
    Grows = [{Row, growth_text(Sizes)} || #{outcome := {timed, Sizes}} = Row <- Rows,
                                          growth_judged(Sizes) =:= past],
    Near = [{Row, growth_text(Sizes)} || #{outcome := {timed, Sizes}} = Row <- Rows,
                                         growth_judged(Sizes) =:= near],
    System = [{Row, io_lib:format("~.1fx, ~s added", [ratio(Ernest, Of), ns(Ernest - Of)])}
              || #{outcome := {system, Ernest, Of, _, _}} = Row <- Rows,
                 Of =/= none, ratio(Ernest, Of) > ?SYSTEM_LINE],
    Allocates = [{Row, Worst} || #{outcome := {timed, Sizes}} = Row <- Rows,
                                 Worst <- [allocation_worst(Sizes)], Worst > ?HOST_LINE],
    Unmeasured = [Row || #{outcome := Outcome} = Row <- Rows, unmeasured(Outcome)],
    Count = fun(Test) -> length([Row || #{outcome := Outcome} = Row <- Rows, Test(Outcome)]) end,
    [io_lib:format("~nEvery function of the library, measured (MVP 2.99d item 1)~n", []),
     section(io_lib:format("Past the line: more than ~B times the host's", [round(?HOST_LINE)]),
             [{Row, io_lib:format("~.1fx", [Worst])} || {Row, Worst} <- Host]),
     section(io_lib:format("Past the line: growing from 100 to 10,000 at least ~B times, and "
                           "more than ~B times the host's growth, or ~B times where no host "
                           "does the work",
                           [round(?GROWTH_FLOOR), round(?HOST_GROWTH_LINE), round(?GROWTH_LINE)]),
             Grows),
     section(io_lib:format("Near the line, for a thorough measurement: growing ~B to ~B times, "
                           "no host", [round(?GROWTH_NEAR), round(?GROWTH_LINE)]),
             Near),
     section(io_lib:format("A system module's function past ~B times the host's operation, "
                           "and what Ernest adds", [round(?SYSTEM_LINE)]),
             System),
     section(io_lib:format("Allocating more than ~B times the host's, at any size: no line yet, "
                           "for the user to weigh", [round(?HOST_LINE)]),
             [{Row, io_lib:format("~.1fx", [Worst])} || {Row, Worst} <- Allocates]),
     section("Not measured, or failing", [{Row, outcome_text(maps:get(outcome, Row))}
                                          || Row <- Unmeasured]),
     io_lib:format("~nTimed by drawn arguments: ~B, of which with a host: ~B. By scenario: ~B, "
                   "and measured with another's: ~B. Not measured: ~B, values left out: ~B.~n",
                   [Count(fun({timed, _}) -> true; (_) -> false end),
                    length([Row || #{outcome := {timed, Sizes}} = Row <- Rows,
                                   [Host1 || {_, _, Host1, _, _} <- Sizes, Host1 =/= none]
                                       =/= []]),
                    Count(fun({system, _, _, _, _}) -> true; (_) -> false end),
                    Count(fun({within, _}) -> true; (_) -> false end),
                    Count(fun({not_measured, Reason}) ->
                                  Reason =/= <<"a top-level binding, no function">>;
                             (_) -> false end),
                    Count(fun({not_measured, <<"a top-level binding, no function">>}) -> true;
                             (_) -> false end)])].

worst(Sizes) ->
    lists:max([0.0 | [ratio(Ernest, Host) || {Size, Ernest, Host, _, _} <- Sizes,
                                              Size =< 100, Host =/= none]]).

%% The most a call allocates beside the host's call at any size, where
%% both are counted.
allocation_worst(Sizes) ->
    lists:max([0.0 | [Allocated / Of || {_, _, _, Allocated, Of} <- Sizes,
                                        is_integer(Allocated), is_integer(Of), Of > 0]]).

unmeasured({not_measured, <<"a top-level binding, no function">>}) -> false;
unmeasured({not_measured, _}) -> true;
unmeasured({failed, _}) -> true;
unmeasured(not_listed) -> true;
unmeasured(_) -> false.

section(_, []) -> [];
section(Title, Lines) ->
    [io_lib:format("~n~s:~n", [Title])
     | [io_lib:format("  ~-28s ~s~n", [Display, Text]) || {#{display := Display}, Text} <- Lines]].

%% The host's load average over the last minute, and its processors, read
%% before the run: a machine busy with more than half of them gives times
%% that read high (the log's *The Release Review Before 0.3.1*).
load() ->
    Average = case file:read_file("/proc/loadavg") of
                  {ok, Text} -> number(hd(string:lexemes(Text, " ")));
                  _ -> number(hd(string:lexemes(os:cmd("sysctl -n vm.loadavg"), "{ ")))
              end,
    {Average, erlang:system_info(logical_processors_available)}.

number(Text) ->
    try binary_to_float(iolist_to_binary(Text))
    catch error:badarg -> unknown
    end.

load_text({unknown, _}) ->
    "The load average could not be read; the times hold only on an idle machine.\n";
load_text({Average, Processors}) when is_number(Processors), Average > Processors / 2 ->
    io_lib:format("NOT IDLE: load average ~.2f on ~B processors; the times read high. Run it "
                  "again when the machine has rested.~n", [Average, Processors]);
load_text({Average, Processors}) ->
    io_lib:format("Load average ~.2f on ~p processors.~n", [Average, Processors]).

%% A scratch directory of the run's own, which measured/2 removes.
scratch() ->
    filename:join(ern_helpers:run_dir(), "ern_measure_" ++ os:getpid() ++ "_"
                                         ++ integer_to_list(erlang:unique_integer([positive]))).
