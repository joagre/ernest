%% Report §4.7, §8.4, §12.3: the foreign boundary. A foreign function is
%% called in place, in the code the compiler writes, inside a catch whose
%% exception raised/6 turns into a fault; its return is checked against the
%% declared type on first observation, as an answer foreign code gives is
%% (ern_rt). What crosses into foreign code, a foreign function's argument,
%% a message sent to a foreign address, an answer given to a Reply foreign
%% code gave, or what a function that crossed returns to it, is exposed:
%% every Ernest address in it is replaced by a checker that checks each
%% message foreign code sends against the address's mailbox type on
%% delivery and forwards it, or faults the target. The checker is a
%% process of the runtime's own that acts for the target, as a process kept
%% for an adapted address does (ern_rt:checker_for/3), and stands through a
%% loss of the target's node (checker_loop/5).
%%
%% An address that comes from foreign code and names no process of the
%% program is held as foreign, {foreign, Pid, Process, Descriptor, Bound},
%% Process the process behind it and Descriptor its messages' descriptor,
%% so that what is sent to it is exposed, and a Reply as {foreign_reply,
%% Reply, Descriptor, Bound},
%% Descriptor its answer's descriptor, so that its answer is exposed, given
%% in foreign code's form, and checked.
%%
%% The compiler describes a type as ern_descriptor's descriptor() says, and
%% builds the form this module interprets, descriptor() below, the same but
%% for a function's: {'fun', Arity, R, Cause, Make, Exposer}, R describing
%% its result and Make wrapping a function value, given R closed over the
%% recursive types around it and those types, so that each argument a call
%% gives it is exposed as a foreign function's (§8.4) and each call's
%% result is checked against R, faulting with Cause (§12.3), and Exposer
%% wrapping one that crosses into foreign code, wherever it stands in what
%% crosses, so that each argument it is called with is checked and its
%% result exposed (§8.4), given the same types. A cause of either names the
%% function, which is known only here: the two parts of Cause and of each
%% argument's, ern_descriptor's named_cause(), are the text before the
%% function's name and the text after it.
-module(ern_boundary).

-export([raised/6, shim_raised/6, raised/4, called_raised/3, expose/2, check/3, value/3,
         returned/3, returned_cause/3, result/4, argument/5, expose/3]).

-export_type([descriptor/0]).

-include_lib("runtime/include/ern_rt.hrl").

%% Report §8.6: each receive that can wait, by its kind (docs/code_style.md).
-receives({own_process, [checker_loop/5, lookout_loop/4]}).

-type descriptor() :: any | int | float | bool | char | string | bytes | process | never | unnamed
                    | unit | foreign
                    | {ref, pos_integer()}
                    | {tuple, [descriptor()]} | {list, descriptor()} | {set, descriptor()}
                    | {map, descriptor(), descriptor()}
                    | {address, descriptor(), binary(), binary()}
                    | {reply, descriptor(), binary()}
                    | {'fun', non_neg_integer(), descriptor(), ern_descriptor:named_cause(), fun(),
                       fun()}
                    | {con, binary() | none,
                       [{atom(), [descriptor()]} | {atom(), [descriptor()], [atom()]}]}
                    | {mu, pos_integer(), descriptor()} | {abstract, descriptor()}.

%% Report §12.3: an exception foreign function HostModule:HostFunction/Arity
%% raised, a fault of the calling process that names the implementation,
%% its trace a failure's, which keeps the runtime's frames where the raise
%% was met in the runtime's own code (Appendix E.21); an Ernest fault
%% raised inside foreign code, by a function it was given, passes through
%% as itself, and so does one the runtime raised there, a shim's of the
%% standard library's among them, `float arithmetic error`. Appendix E.21:
%% each is raised again with the stack it was raised with, so that its
%% trace, read where it is met, keeps the line of the frame that called
%% the foreign function, as a host function's raise keeps it.
-spec raised(module(), atom(), arity(), error | exit | throw, term(), list()) -> no_return().
raised(_, _, _, throw, {ern, _, _} = Passing, Stack) ->
    erlang:raise(throw, Passing, Stack);
raised(_, _, _, throw, {ern, #fault{}} = Passing, Stack) ->
    erlang:raise(throw, Passing, Stack);
%% report §6.9: a restart asked for inside it is a restart
raised(_, _, _, throw, '$ern_restart', _) ->
    throw('$ern_restart');
raised(HostModule, HostFunction, Arity, Class, Error, Stack) ->
    Named = ern_namespace:host_function_text(HostModule, HostFunction, Arity),
    ern_rt:fault(unicode:characters_to_binary(
                   [<<"foreign function ">>, Named,
                    lacked(HostModule, HostFunction, Arity, Class, Error, Stack)]),
                 ern_rt:failure_trace(Error, Stack)).

%% Report §12.3, §8.4: what follows the function's name in a raise's cause:
%% where the host lacked the function itself as the call was made, its
%% undef met in the call's own frame, that the module does not export the
%% function, or why the host holds no code of the module (unloaded_text/1);
%% else the raise, so that an undef met deeper, in a function the foreign
%% function called, stays one. Read only once the call has failed.
lacked(HostModule, HostFunction, Arity, error, undef, [{HostModule, HostFunction, Args, _} | _])
  when length(Args) =:= Arity ->
    case erlang:module_loaded(HostModule) of
        true ->
            case erlang:function_exported(HostModule, HostFunction, Arity) of
                false ->
                    io_lib:format(": ~tw exports no ~tw/~B", [HostModule, HostFunction, Arity]);
                true -> raise_text(error, undef)
            end;
        false ->
            unloaded_text(HostModule)
    end;
lacked(_, _, _, Class, Error, _) ->
    raise_text(Class, Error).

%% Report §12.3: why the host holds no code of a module the call could not
%% load, as the host's loader answers again by preparing the module's
%% code, which loads nothing and runs no on_load function, so that the
%% cause is worded without a further load: no module on the load path, an
%% on_load function, which failed as the call loaded the module, or a file
%% the host refuses, whose reason only the emulator's report of it holds,
%% which a job writes, one more for this wording (§11); any other answer
%% is the raise's. The module is written as the host writes it, quoted
%% where the host quotes it, and the file as the load path holds it, the
%% module's name unquoted and `.beam`, `Elixir.Foo.beam`.
unloaded_text(HostModule) ->
    case code:prepare_loading([HostModule]) of
        {error, [{HostModule, nofile}]} ->
            io_lib:format(": no module ~tw on the load path", [HostModule]);
        {error, [{HostModule, on_load_not_allowed}]} ->
            io_lib:format(": ~tw's on_load function failed", [HostModule]);
        {error, [{HostModule, badfile}]} ->
            io_lib:format(": the host cannot load ~ts.beam", [atom_to_list(HostModule)]);
        _ ->
            raise_text(error, undef)
    end.

raise_text(Class, Error) ->
    [" raised ", ern_rt:host_cause(Class, Error)].

%% Report §12.3: an exception a shim of the standard library's raised
%% (ern_emitter:shim_call/4), the foreign function's as raised/6 makes it,
%% but for a host error met in Ernest code the host function called, a
%% function the shim gave the host as it is (ern_emitter:exposed/2): that
%% is the fault it would be anywhere, as called_raised/3 makes it, told by
%% the stack the raise kept (is_met_in_ernest/4), so that nothing is added
%% to the call. A throw met there is the runtime's, a fault or a restart
%% passing, and passes as raised/6 passes it. A foreign function of the
%% program's reads no stack: every function it gives the host is wrapped
%% (ern_emitter:called/1), so a raise it catches is the foreign function's.
-spec shim_raised(module(), atom(), arity(), error | exit | throw, term(), list()) ->
          no_return().
shim_raised(HostModule, HostFunction, Arity, throw, Error, Stack) ->
    raised(HostModule, HostFunction, Arity, throw, Error, Stack);
shim_raised(HostModule, HostFunction, Arity, Class, Error, Stack) ->
    case is_met_in_ernest(HostModule, HostFunction, Arity, Stack) of
        true -> called_raised(Class, Error, Stack);
        false -> raised(HostModule, HostFunction, Arity, Class, Error, Stack)
    end.

%% Report §12.3: whether an exception a shim caught was met in Ernest code
%% the host function called, or in the runtime that code called, by the
%% stack the raise kept, its innermost frame first. Past the frame of an
%% operator of Ernest code that failed, the host's `erlang:'div'/2`, which
%% ern_rt:met/3 reads (ern_rt:arithmetic_cause/1), the innermost frame is
%% Ernest's own code (ern_rt:is_ernest/1): a frame of a unit, the function
%% given or one it called, or of the runtime, where the function's call of
%% it was its last. A frame of the host's there is the host function's
%% work, and so is one of its own module where the runtime implements it,
%% and of the operator where the operator is the host function itself.
%%
%% The test rests on the host function's raise having a frame of its own,
%% so that the frame of the shim's call site is never the innermost: no
%% host function a shim of the standard library's names raises in its
%% caller's frame, as `erlang:error/1` does, which `ern_emitter_tests`
%% holds to every shim.
is_met_in_ernest(HostModule, HostFunction, Arity, [{erlang, Operator, [_, _], _} | Stack])
  when Operator =:= '+'; Operator =:= '-'; Operator =:= '*'; Operator =:= '/';
       Operator =:= 'div'; Operator =:= 'rem' ->
    {HostModule, HostFunction, Arity} =/= {erlang, Operator, 2}
        andalso is_ernest_frame(HostModule, Stack);
is_met_in_ernest(HostModule, _, _, Stack) ->
    is_ernest_frame(HostModule, Stack).

is_ernest_frame(HostModule, [{Module, _, _, _} | _]) ->
    Module =/= HostModule andalso ern_rt:is_ernest(Module);
is_ernest_frame(_, []) ->
    false.

%% Report §12.3: an exception a function value foreign code gave raised
%% where the program called it, as a foreign function's (raised/6), named
%% as the host names the function.
-spec raised(fun(), error | exit | throw, term(), list()) -> no_return().
raised(Function, Class, Error, Stack) ->
    {Module, Name, Arity} = named_by_host(Function),
    raised(Module, Name, Arity, Class, Error, Stack).

%% Report §12.3: an exception a function of the program's raised where
%% foreign code called it is the fault it would be anywhere, raised again
%% as that fault, so that it passes through the foreign function as
%% itself; a restart asked for there stays one (§6.9).
-spec called_raised(error | exit | throw, term(), list()) -> no_return().
called_raised(throw, '$ern_restart', _) ->
    throw('$ern_restart');
called_raised(Class, Error, Stack) ->
    throw({ern, ern_rt:met(Class, Error, Stack)}).

%% An argument given to foreign code (report §8.4): every address inside it
%% replaced by the checker that checks what foreign code sends it, and a
%% function wrapped to check the arguments foreign code calls it with.
-spec expose(descriptor(), term()) -> term().
expose(Descriptor, Value) ->
    expose(Descriptor, Value, #{}).

%% A foreign function's return, or the fault Cause with the part that fails
%% (returned_cause/3, report §12.3), where the descriptor holds no
%% function, no address, no Reply and no float, so that the checked value
%% is the value itself.
-spec check(descriptor(), term(), binary()) -> term().
check(Descriptor, Value, Cause) ->
    case matches(Descriptor, Value, #{}) of
        true -> Value;
        false -> ern_rt:fault(returned_cause(Cause, Descriptor, Value))
    end.

%% The value as the program holds it, or the fault Cause (report §12.3): an
%% answer to a Reply foreign code gave.
-spec value(descriptor(), term(), binary()) -> term().
value(Descriptor, Value, Cause) ->
    case conformed(Descriptor, Value, #{}) of
        {ok, Checked} -> Checked;
        error -> ern_rt:fault(Cause)
    end.

%% A foreign function's return as the program holds it, or the fault Cause
%% with the part that fails (returned_cause/3, report §12.3).
-spec returned(descriptor(), term(), binary()) -> term().
returned(Descriptor, Value, Cause) ->
    case conformed(Descriptor, Value, #{}) of
        {ok, Checked} -> Checked;
        error -> ern_rt:fault(returned_cause(Cause, Descriptor, Value))
    end.

%% Report §12.3: the cause of a return that does not match, Cause, then the
%% first part of the return that fails, read as the check reads it, and
%% the host's term there, `: element 3, field 2, is three`, or `: is foo`
%% where the return itself fails; each term written on one line as the
%% host writes it, its length bounded (ern_rt:host_term/2). Read only once
%% the check has failed, on the return with each negative zero made the
%% language's, as the check made it (conformed/3).
-spec returned_cause(binary(), descriptor(), term()) -> binary().
returned_cause(Cause, Descriptor, Value) ->
    {Steps, Term} = part(Descriptor, zero(Descriptor, Value, #{}), #{}),
    unicode:characters_to_binary([Cause, ": ", [[Step, ", "] || Step <- Steps], "is ",
                                  ern_rt:host_term(Term, 80)]).

%% The steps to the first part of Value, which Descriptor does not describe
%% inside the mu bindings Bound, and the term there: a list's element by
%% its place from 1, a tuple's or a constructor's field by its place from
%% 1, a map's key, the value of a map's key, and a set's member; Value
%% itself where it is not of the descriptor's shape, an improper list
%% among them.
part({list, ElementDescriptor}, Value, Bound) when is_list(Value) ->
    elements_part(ElementDescriptor, Value, 1, Value, Bound);
part({tuple, ElementDescriptors}, Value, Bound)
  when is_tuple(Value), tuple_size(Value) =:= length(ElementDescriptors) ->
    fields_part(ElementDescriptors, tuple_to_list(Value), 1, Value, Bound);
part({map, KeyDescriptor, ValueDescriptor}, Value, Bound) when is_map(Value) ->
    entries_part(KeyDescriptor, ValueDescriptor, maps:to_list(Value), Value, Bound);
part({set, ElementDescriptor}, Value, Bound) when is_map(Value) ->
    members_part(ElementDescriptor, maps:to_list(Value), Value, Bound);
part({con, _, Constructors}, Value, Bound)
  when is_tuple(Value), tuple_size(Value) > 1, is_atom(element(1, Value)) ->
    [Tag | Fields] = tuple_to_list(Value),
    case constructor_fields(Tag, Constructors) of
        Descriptors when is_list(Descriptors), length(Descriptors) =:= length(Fields) ->
            fields_part(Descriptors, Fields, 1, Value, Bound);
        _ ->
            {[], Value}
    end;
part({abstract, Descriptor}, Value, Bound) -> part(Descriptor, Value, Bound);
part({mu, Id, Descriptor}, Value, Bound) -> part(Descriptor, Value, Bound#{Id => Descriptor});
part({ref, Id}, Value, Bound) -> part(maps:get(Id, Bound), Value, Bound);
part(_, Value, _) -> {[], Value}.

elements_part(Descriptor, [Item | Items], Place, Whole, Bound) ->
    case matches(Descriptor, Item, Bound) of
        true -> elements_part(Descriptor, Items, Place + 1, Whole, Bound);
        false -> step(["element ", integer_to_list(Place)], part(Descriptor, Item, Bound))
    end;
elements_part(_, _, _, Whole, _) ->
    {[], Whole}.

fields_part([Descriptor | Descriptors], [Field | Fields], Place, Whole, Bound) ->
    case matches(Descriptor, Field, Bound) of
        true -> fields_part(Descriptors, Fields, Place + 1, Whole, Bound);
        false -> step(["field ", integer_to_list(Place)], part(Descriptor, Field, Bound))
    end;
fields_part([], [], _, Whole, _) ->
    {[], Whole}.

entries_part(KeyDescriptor, ValueDescriptor, [{Key, Item} | Entries], Whole, Bound) ->
    case {matches(KeyDescriptor, Key, Bound), matches(ValueDescriptor, Item, Bound)} of
        {false, _} ->
            step("a key", part(KeyDescriptor, Key, Bound));
        {true, false} ->
            step(["the value of key ", ern_rt:host_term(Key, 80)],
                 part(ValueDescriptor, Item, Bound));
        {true, true} ->
            entries_part(KeyDescriptor, ValueDescriptor, Entries, Whole, Bound)
    end;
entries_part(_, _, [], Whole, _) ->
    {[], Whole}.

members_part(ElementDescriptor, [{Item, []} | Members], Whole, Bound) ->
    case matches(ElementDescriptor, Item, Bound) of
        true -> members_part(ElementDescriptor, Members, Whole, Bound);
        false -> step("a member", part(ElementDescriptor, Item, Bound))
    end;
members_part(_, _, Whole, _) ->
    {[], Whole}.

step(Step, {Steps, Term}) ->
    {[Step | Steps], Term}.

%% Report §12.3, §8.4: the result of Function, a function value foreign
%% code gave, as the program holds it, or the fault Cause, which names the
%% function as the host does: a result declared the prelude's Unit that is
%% the host's `ok` is `Unit`, at its top alone, as a foreign function's
%% return is.
-spec result(descriptor(), term(), fun(), ern_descriptor:named_cause()) -> term().
result(unit, ok, _, _) ->
    'Unit';
result(Descriptor, Value, Function, Cause) ->
    case conformed(Descriptor, Value, #{}) of
        {ok, Checked} -> Checked;
        error -> ern_rt:fault(returned_cause(named(Cause, host_name(Function)), Descriptor, Value))
    end.

%% Report §8.4: an argument foreign code calls Function, a function of the
%% program's, with, where the function stood inside what crossed, the
%% recursive types around it in Bound: the value as the program holds it,
%% or the fault Cause, which names the function as the program does, or,
%% where foreign code gave it, as the host names what foreign code gave.
-spec argument(descriptor(), term(), fun(), ern_descriptor:named_cause(), map()) -> term().
argument(Descriptor, Value, Function, Cause, Bound) ->
    case conformed(Descriptor, Value, Bound) of
        {ok, Checked} -> Checked;
        error -> ern_rt:fault(named(Cause, program_name(Function)))
    end.

%% A cause with the function's name written in.
named({Before, After}, Name) ->
    unicode:characters_to_binary([Before, Name, After]).

%% Report §12.3: a function value as the host names it, `lists:duplicate/2`,
%% as a foreign function's cause names it.
host_name(Function) ->
    {Module, Name, Arity} = named_by_host(Function),
    ern_namespace:host_function_text(Module, Name, Arity).

%% Report §8.4, Appendix E.21: a function of the program's by the name a
%% caller writes, `Main.handler`, or a lambda's or a local fn's the
%% top-level declaration's it is written in, `Main.main`, as a spawn in it
%% counts as written there (§6.9) and a trace names its frame
%% (ern_code:value_text/1); one foreign code gave, which the program holds
%% in the boundary's wrapper, by the host's name for what foreign code
%% gave (§12.3), `erlang:abs/1`, which for a function of the program's that
%% came back is the boundary's own fun around it; any other as the host
%% names it.
program_name(Function) ->
    case ern_code:value_text(Function) of
        none -> host_name(wrapped(Function));
        Text -> Text
    end.

%% The function a fun of the boundary's wraps, one a unit's descriptor
%% function '$type_K' makes (ern_emitter:built_descriptor/1), the wrapper
%% of one foreign code gave among them, where its environment holds one
%% fun; any other as it is. The environment is read through the host's
%% fun_info/2, which host_name/1 reads a fun's name by, since the wrapper
%% is code the emitter writes, it is read only once a check has failed,
%% and no other way reaches the function without a protocol foreign code,
%% which calls the boundary's funs, could call too.
wrapped(Function) ->
    {module, Module} = erlang:fun_info(Function, module),
    {name, Name} = erlang:fun_info(Function, name),
    IsBoundary = is_atom(Name) andalso lists:prefix("-$type_", atom_to_list(Name))
                     andalso erlang:function_exported(Module, '$code', 0),
    case IsBoundary andalso element(2, erlang:fun_info(Function, env)) of
        Env when is_list(Env) ->
            case [Item || Item <- Env, is_function(Item)] of
                [Wrapped] -> Wrapped;
                _ -> Function
            end;
        false ->
            Function
    end.

%% The module, the name and the arity the host gives a function value; a
%% fun's name is the one the host's compiler made for it, `'-main/0-fun-0-'`,
%% or `[]` where the host holds no code for it, which a cause leaves out.
named_by_host(Function) ->
    [{module, Module}, {name, Name}, {arity, Arity}] =
        [erlang:fun_info(Function, Item) || Item <- [module, name, arity]],
    {Module, Name, Arity}.

%% Report §3.1, §12.3, §8.4: Value as the program holds it, armed, where it is
%% one Descriptor describes inside the mu bindings Bound. A float matches
%% only where it is no negative zero, which the language has not, so a value
%% that holds one fails the first match; it is made again with 0.0 for each
%% and matched again. Only such a value, and one that faults, is walked
%% more than once.
conformed(Descriptor, Value, Bound) ->
    case matches(Descriptor, Value, Bound) of
        true -> {ok, armed(Descriptor, Value, Bound)};
        false ->
            Zeroed = zero(Descriptor, Value, Bound),
            case matches(Descriptor, Zeroed, Bound) of
                true -> {ok, armed(Descriptor, Zeroed, Bound)};
                false -> error
            end
    end.

%% Report §12.3, §8.4: a checked value from foreign code as the program
%% holds it: every function value in it wrapped so that each argument it is
%% called with crosses into foreign code, exposed inside the mu bindings
%% around it, and its result is checked at each call, every address in it
%% that names no process of the program, and every Reply, held as foreign,
%% and every `Process` that names a check's process taken to the process
%% behind the check.
armed(Descriptor, Value, Bound) ->
    case lists:any(fun needs_arming/1, [Descriptor | maps:values(Bound)]) of
        true -> arm(Descriptor, Value, Bound);
        false -> Value
    end.

needs_arming({'fun', _, _, _, _, _}) -> true;
needs_arming({address, _, _, _}) -> true;
needs_arming({reply, _, _}) -> true;
needs_arming(process) -> true;
needs_arming(Part) when is_tuple(Part) -> lists:any(fun needs_arming/1, tuple_to_list(Part));
needs_arming(Parts) when is_list(Parts) -> lists:any(fun needs_arming/1, Parts);
needs_arming(_) -> false.

arm({'fun', _, ResultDescriptor, _, Make, _}, Value, Bound) ->
    Make(Value, closed(ResultDescriptor, Bound), Bound);
arm({address, MessageDescriptor, _, Hash}, Value, Bound) when is_pid(Value) ->
    ern_rt:held(Value, MessageDescriptor, Bound, Hash);
%% report §8.4: "A `Process` foreign code gives that names a check's process
%% (§10) is the process behind the check on the check's node, and the
%% check's process on any other", where no row leads to it; one lookup
arm(process, Value, _) ->
    ern_rt:process_of(Value);
arm({reply, AnswerDescriptor, _}, {Alias, Pid} = Value, Bound)
  when is_reference(Alias), is_pid(Pid) ->
    {foreign_reply, Value, AnswerDescriptor, Bound};
arm({list, ElementDescriptor}, Value, Bound) ->
    [arm(ElementDescriptor, Item, Bound) || Item <- Value];
arm({tuple, ElementDescriptors}, Value, Bound) ->
    list_to_tuple([arm(ElementDescriptor, Item, Bound)
                   || {ElementDescriptor, Item}
                          <- lists:zip(ElementDescriptors, tuple_to_list(Value))]);
arm({map, _, ValueDescriptor}, Value, Bound) ->
    maps:map(fun(_, Item) -> arm(ValueDescriptor, Item, Bound) end, Value);
arm({con, _, Constructors}, Value, Bound) when is_tuple(Value) ->
    [Tag | Fields] = tuple_to_list(Value),
    Descriptors = constructor_fields(Tag, Constructors),
    list_to_tuple([Tag | [arm(FieldDescriptor, Item, Bound)
                          || {FieldDescriptor, Item} <- lists:zip(Descriptors, Fields)]]);
arm({abstract, Descriptor}, Value, Bound) -> arm(Descriptor, Value, Bound);
arm({mu, Id, Descriptor}, Value, Bound) -> arm(Descriptor, Value, Bound#{Id => Descriptor});
arm({ref, Id}, Value, Bound) -> arm(maps:get(Id, Bound), Value, Bound);
arm(_, Value, _) -> Value.

%% Report §12.3: a function value's result descriptor where no mu around it
%% binds its refs any more: each ref free in it is its mu again, closed in
%% turn, since a type's recursion may pass through a type around it, so
%% that its result is checked at each call outside the value it came in.
-spec closed(descriptor(), map()) -> descriptor().
closed({ref, Id} = Descriptor, Bound) ->
    case Bound of
        #{Id := Body} -> closed({mu, Id, Body}, Bound);
        _ -> Descriptor
    end;
closed({mu, Id, Descriptor}, Bound) -> {mu, Id, closed(Descriptor, maps:remove(Id, Bound))};
closed(Part, Bound) when is_tuple(Part) ->
    list_to_tuple([closed(Inner, Bound) || Inner <- tuple_to_list(Part)]);
closed(Parts, Bound) when is_list(Parts) -> [closed(Inner, Bound) || Inner <- Parts];
closed(Other, _) -> Other.

%% Report §3.1: Value with each negative zero where Descriptor has a float
%% made the language's 0.0, X + 0.0 being 0.0 for either zero and X
%% otherwise. A part of another shape than its descriptor's is left as it
%% is, for the match that follows to refuse.
zero(float, Value, _) when is_float(Value) -> Value + 0.0;
zero({list, ElementDescriptor}, Value, Bound) when is_list(Value) ->
    zero_elements(ElementDescriptor, Value, Bound);
zero({tuple, ElementDescriptors}, Value, Bound)
  when is_tuple(Value), tuple_size(Value) =:= length(ElementDescriptors) ->
    list_to_tuple(zero_fields(ElementDescriptors, tuple_to_list(Value), Bound));
zero({map, KeyDescriptor, ValueDescriptor}, Value, Bound) when is_map(Value) ->
    maps:from_list([{zero(KeyDescriptor, Key, Bound), zero(ValueDescriptor, Item, Bound)}
                    || {Key, Item} <- maps:to_list(Value)]);
zero({set, ElementDescriptor}, Value, Bound) when is_map(Value) ->
    maps:from_list([{zero(ElementDescriptor, Item, Bound), Mark} || Item := Mark <- Value]);
zero({con, _, Constructors}, Value, Bound) when is_tuple(Value), tuple_size(Value) > 1 ->
    [Tag | Fields] = tuple_to_list(Value),
    case constructor_fields(Tag, Constructors) of
        Descriptors when is_list(Descriptors), length(Descriptors) =:= length(Fields) ->
            list_to_tuple([Tag | zero_fields(Descriptors, Fields, Bound)]);
        _ ->
            Value
    end;
zero({abstract, Descriptor}, Value, Bound) -> zero(Descriptor, Value, Bound);
zero({mu, Id, Descriptor}, Value, Bound) -> zero(Descriptor, Value, Bound#{Id => Descriptor});
zero({ref, Id}, Value, Bound) -> zero(maps:get(Id, Bound), Value, Bound);
zero(_, Value, _) -> Value.

%% A list's elements zeroed, an improper tail left as it is.
zero_elements(ElementDescriptor, [Item | Items], Bound) ->
    [zero(ElementDescriptor, Item, Bound) | zero_elements(ElementDescriptor, Items, Bound)];
zero_elements(_, Tail, _) ->
    Tail.

zero_fields([Descriptor | Descriptors], [Value | Values], Bound) ->
    [zero(Descriptor, Value, Bound) | zero_fields(Descriptors, Values, Bound)];
zero_fields([], [], _) ->
    [].

%% Whether Value is one Descriptor describes, inside the mu bindings Bound.
matches(any, _, _) -> true;
matches(foreign, _, _) -> true;
matches(int, Value, _) -> is_integer(Value);
%% a negative zero is no float of the language's (report §3.1), which
%% conformed/3 makes 0.0
matches(float, Value, _) -> is_float(Value) andalso Value =/= -0.0;
matches(bool, Value, _) -> is_boolean(Value);
matches(char, Value, _) ->
    is_integer(Value) andalso Value >= 0 andalso Value =< 16#10FFFF
        andalso (Value < 16#D800 orelse Value > 16#DFFF);
matches(string, Value, _) -> is_binary(Value) andalso ern_fs:is_utf8(Value);
matches(bytes, Value, _) -> is_binary(Value);
%% report §8.4: the host's `ok` is `Unit` at a return's top alone (result/4)
matches(unit, Value, _) -> Value =:= 'Unit';
%% an answer checked because its Reply crossed may be Ernest's own, which
%% holds an address in any of its forms; a process of the program's whose
%% address foreign code was never given is no address it may give, but at
%% a type with no constructor, `Address(Never)`, through which no message
%% passes, and not at a type variable that no parameter names, `unnamed`,
%% whose type the caller chooses
matches({address, never, _, _}, Value, _) ->
    ern_rt:is_address(Value);
matches({address, _, _, _}, Value, _) ->
    ern_rt:is_address(Value) andalso not ern_rt:is_never_given(Value);
matches({reply, _, _}, {foreign_reply, Value, _, _}, _) -> ern_rt:is_reply(Value);
matches({reply, _, _}, Value, _) -> ern_rt:is_reply(Value);
matches(process, Value, _) -> is_pid(Value);
matches({'fun', Arity, _, _, _, _}, Value, _) -> is_function(Value, Arity);
matches(never, _, _) -> false;
%% report §8.4: a type variable of a foreign function's result that no
%% parameter names matches no value
matches(unnamed, _, _) -> false;
matches({list, ElementDescriptor}, Value, Bound) ->
    is_list(Value) andalso elements_match(ElementDescriptor, Value, Bound);
matches({tuple, ElementDescriptors}, Value, Bound) ->
    is_tuple(Value) andalso tuple_size(Value) =:= length(ElementDescriptors)
        andalso pairwise_match(ElementDescriptors, tuple_to_list(Value), Bound);
%% a type variable a parameter names matches any value (report §8.4), so a
%% map of such keys and values is checked alone, and a put costs what the
%% host's does
matches({map, any, any}, Value, _) -> is_map(Value);
matches({map, KeyDescriptor, ValueDescriptor}, Value, Bound) ->
    is_map(Value) andalso maps:fold(fun(Key, Item, Acc) ->
                                        Acc andalso matches(KeyDescriptor, Key, Bound)
                                            andalso matches(ValueDescriptor, Item, Bound)
                                    end, true, Value);
matches({set, ElementDescriptor}, Value, Bound) ->
    %% report §12.2: a version 2 set is a map from each element to []
    is_map(Value) andalso maps:fold(fun(Item, Mark, Acc) ->
                                        Acc andalso Mark =:= []
                                            andalso matches(ElementDescriptor, Item, Bound)
                                    end, true, Value);
matches({con, _, Constructors}, Value, _) when is_atom(Value) ->
    constructor_fields(Value, Constructors) =:= [];
matches({con, _, Constructors}, Value, Bound)
  when is_tuple(Value), tuple_size(Value) > 1, is_atom(element(1, Value)) ->
    [Tag | Fields] = tuple_to_list(Value),
    case constructor_fields(Tag, Constructors) of
        Descriptors when is_list(Descriptors), length(Descriptors) =:= length(Fields) ->
            pairwise_match(Descriptors, Fields, Bound);
        _ ->
            false
    end;
matches({con, _, _}, _, _) -> false;
matches({abstract, Descriptor}, Value, Bound) -> matches(Descriptor, Value, Bound);
matches({mu, Id, Descriptor}, Value, Bound) -> matches(Descriptor, Value, Bound#{Id => Descriptor});
matches({ref, Id}, Value, Bound) -> matches(maps:get(Id, Bound), Value, Bound).

%% The field descriptors of constructor Tag, or false.
-spec constructor_fields(atom(), list()) -> [term()] | false.
constructor_fields(Tag, Constructors) ->
    case lists:keyfind(Tag, 1, Constructors) of
        {_, Descriptors} -> Descriptors;
        {_, Descriptors, _} -> Descriptors;
        false -> false
    end.

pairwise_match([], [], _) -> true;
pairwise_match([Descriptor | Descriptors], [Value | Values], Bound) ->
    matches(Descriptor, Value, Bound) andalso pairwise_match(Descriptors, Values, Bound).

%% Every element of a list checked against ElementDescriptor, the list proper
%% (report §12.2: a List is a list); an improper one does not match. A list
%% of values a parameter's type variable names is only walked.
elements_match(_, [], _) -> true;
elements_match(ElementDescriptor, [_ | Items], Bound)
  when ElementDescriptor =:= any; ElementDescriptor =:= foreign ->
    elements_match(ElementDescriptor, Items, Bound);
elements_match(ElementDescriptor, [Item | Items], Bound) ->
    matches(ElementDescriptor, Item, Bound) andalso elements_match(ElementDescriptor, Items, Bound);
elements_match(_, _, _) -> false.

%% What crosses into foreign code, exposed where mu bindings Bound are in
%% scope: a foreign function's argument, a message sent to a foreign
%% address, an answer given to a Reply foreign code gave, and what a
%% function that crossed returns to foreign code, whose descriptor was read
%% inside them.
-spec expose(descriptor(), term(), map()) -> term().
%% report §8.4: a function given to foreign code checks the arguments it is
%% called with and exposes what it returns, whether it is the argument or
%% stands in one, in a message, in an answer or in what such a function
%% returns
expose({'fun', _, _, _, _, Exposer}, Value, Bound) when is_function(Value) ->
    Exposer(Value, Bound);
expose({address, MessageDescriptor, Cause, Hash}, Value, Bound) when is_pid(Value) ->
    checker(Value, Hash, MessageDescriptor, Bound, Cause);
%% report §6.5: an address seen through a function is an address too, and
%% foreign code must reach it through the same checker
expose({address, MessageDescriptor, Cause, Hash}, {adapted, _, _, _, _} = Value, Bound) ->
    checker(Value, Hash, MessageDescriptor, Bound, Cause);
%% an address foreign code gave goes back to it as it came
expose({address, _, _, _}, {foreign, Pid, _, _, _}, _) -> Pid;
%% a Reply foreign code gave goes back to it as it came
expose({reply, _, _}, {foreign_reply, Reply, _, _}, _) -> Reply;
expose({list, ElementDescriptor}, Value, Bound) when is_list(Value) ->
    [expose(ElementDescriptor, Item, Bound) || Item <- Value];
expose({tuple, ElementDescriptors}, Value, Bound)
  when is_tuple(Value), tuple_size(Value) =:= length(ElementDescriptors) ->
    list_to_tuple([expose(ElementDescriptor, Item, Bound)
                   || {ElementDescriptor, Item}
                          <- lists:zip(ElementDescriptors, tuple_to_list(Value))]);
expose({map, _, ValueDescriptor}, Value, Bound) when is_map(Value) ->
    maps:map(fun(_, Item) -> expose(ValueDescriptor, Item, Bound) end, Value);
expose({con, _, Constructors}, Value, Bound) when is_tuple(Value), tuple_size(Value) > 1 ->
    [Tag | Fields] = tuple_to_list(Value),
    case constructor_fields(Tag, Constructors) of
        Descriptors when is_list(Descriptors), length(Descriptors) =:= length(Fields) ->
            list_to_tuple([Tag | [expose(FieldDescriptor, Item, Bound)
                                  || {FieldDescriptor, Item} <- lists:zip(Descriptors, Fields)]]);
        _ ->
            Value
    end;
expose({abstract, Descriptor}, Value, Bound) -> expose(Descriptor, Value, Bound);
expose({mu, Id, Descriptor}, Value, Bound) -> expose(Descriptor, Value, Bound#{Id => Descriptor});
expose({ref, Id}, Value, Bound) -> expose(maps:get(Id, Bound), Value, Bound);
expose(_, Value, _) -> Value.

%% Report §8.4: "That check lasts until the process the address names ends,
%% and there is one for each distinct address that has crossed, at each
%% type it crossed at": one checker per address and Hash, the hash of the
%% type it crosses at (§8.7), however often and from whatever module the
%% address is exposed (ern_rt:checker_for/3), so that foreign code is given
%% one address for each check. It checks against the descriptor, the
%% bindings and the cause of the crossing that made it, as §12.3 prints
%% the type.
%%
%% The checker watches the process behind the address by the host's
%% monitor. A message that does not match is that process's fault, sent as
%% a fault in an adapted address's function is (ern_rt:faulted/3). A
%% message that matches is sent on as a send of this node's sends it: an
%% adapted address made on this node has its function applied here, as on
%% arrival (§6.5), the checker acting for the target, and one made on
%% another node is carried to that node.
checker(Behind, Hash, MessageDescriptor, Bound, Cause) ->
    ern_rt:checker_for({Behind, Hash}, Behind,
                       fun(Target) ->
                           MonitorRef = erlang:monitor(process, Target),
                           checker_loop(Behind, MonitorRef, MessageDescriptor, Bound, Cause)
                       end).

%% Report §6.5: a function that runs as the target ends runs on, and the
%% checker takes its messages in turn until the target's end, at which it
%% ends, the reaper taking its rows.
%%
%% Report §8.7: "a loss does not end it", the address, and so it ends no
%% check either. The host ends its monitor of a process of another node with
%% `noconnection` at a loss, and where a dial is given up. The checker then
%% checks and sends on as before, and learns from a lookout (lookout/1) when
%% its target's node connects, since a monitor made again at once would
%% dial, and "a connection is opened again when an operation needs it,
%% never in the background". At the lookout's word it monitors its target
%% again: `noproc`, for a process that ended meanwhile or a node started
%% anew, ends it as any end does, and another `noconnection` waits again.
%%
%% Heard is the reference the checker hears of its target by: its monitor's,
%% or, while the target's node is out of reach, its lookout's.
checker_loop(Behind, Heard, Descriptor, Bound, Cause) ->
    receive
        %% a process of this node that ended with that reason has ended
        {'DOWN', Heard, process, Target, noconnection} when node(Target) =/= node() ->
            checker_loop(Behind, lookout(node(Target)), Descriptor, Bound, Cause);
        {'DOWN', Heard, process, _, _} ->
            ok;
        {Heard, connected} ->
            MonitorRef = erlang:monitor(process, ern_rt:process_of(Behind)),
            checker_loop(Behind, MonitorRef, Descriptor, Bound, Cause);
        Message ->
            case conformed(Descriptor, Message, Bound) of
                {ok, Checked} ->
                    ern_rt:send(Behind, Checked);
                %% report §8.4: the fault takes the message's place, but
                %% that it goes straight to the receiver and can pass a
                %% message that takes §6.5's one step more, and the
                %% receiver faults at the `receive` that reaches it, as at
                %% a fault of its own, which `restarting` restarts (§6.9),
                %% its trace the receiver's stack there (§6.3, §7.3)
                %%
                %% Report §8.4, §6.5: a receiver that is a resource's
                %% process, or a foreign process the runtime did not start,
                %% takes it as a fault in an adapted address's function
                %% (ern_rt:faulted/3, ern_rt:fault_ended/1). It is met at
                %% no wait, and this is the runtime's own code, whose frames
                %% a trace leaves out (Appendix E.21), so the trace of its
                %% end is empty.
                error ->
                    ern_rt:faulted(ern_rt:process_of(Behind), {ern, fault, Cause},
                                   {ern, fault, Cause, <<>>})
            end,
            checker_loop(Behind, Heard, Descriptor, Bound, Cause)
    end.

%% Report §8.7, §10: "A check of a process whose node is out of reach is
%% kept at least until that node connects again. While it waits so it costs
%% a second process", the lookout, made only then, whose reference the
%% checker answers. Report §12.9: the lookout asks the host, is told of
%% each connection that opens or closes, and tells the checker of that
%% node's.
%%
%% The host tells a process that asks of each node that connects, by a
%% message with no reference, and the checker's mailbox holds any term
%% foreign code sends. So the lookout asks, and gives the checker a
%% reference only the two know: no term foreign code sends is read as the
%% host's word, and none of the host's as a message.
%%
%% The host's word comes once a connection's handshake has ended, Ernest's
%% check of the peer's key and its cookie inside it, and before anything
%% the peer sends over it, so a monitor made at it goes over the connection
%% the word is of. The lookout looks at the connected nodes once it has
%% asked, and the host lists a node before its word, so no connection made
%% before the asking is missed.
%%
%% The lookout ends at its word, or at the checker's end however that
%% comes, and holds nothing after either.
%%
%% Report §7.4, §12.5: where the host's table of processes is full, no
%% lookout can be made, and the check stands until the program ends, as one
%% of a node that never connects again does, checking and sending on.
lookout(Node) ->
    Checker = self(),
    Ref = make_ref(),
    _ = try spawn(fun() ->
                      MonitorRef = erlang:monitor(process, Checker),
                      ok = net_kernel:monitor_nodes(true, [{node_type, all}]),
                      case lists:member(Node, nodes(connected)) of
                          true -> Checker ! {Ref, connected};
                          false -> lookout_loop(Checker, Ref, Node, MonitorRef)
                      end
                  end)
        catch
            error:system_limit -> none
        end,
    Ref.

%% Report §10, §12.9: each connection that opens or closes costs the
%% lookout a message, the host's word of it; the one of Node's connection
%% is the lookout's last, and costs the one more, to the checker.
lookout_loop(Checker, Ref, Node, MonitorRef) ->
    receive
        {nodeup, Node, _} -> Checker ! {Ref, connected};
        {'DOWN', MonitorRef, process, _, _} -> ok;
        _ -> lookout_loop(Checker, Ref, Node, MonitorRef)
    end.
