%% The interface chunk "ErnI" of a compiled module, report §11.1: its name,
%% its format, how it is written and read, and the hash a dependent
%% records. The emitter writes it, and the compiler, the shell, the page
%% writer and the prelude's reading of the standard library read it, all
%% through here, so that the format has one owner.
-module(ern_interface).

-export([chunk_name/0, encode/2, read/1, recorded_build/1, written/1, identities/1, hash/1]).

-export_type([chunk/0]).

-include_lib("checker/include/ern_types.hrl").

-define(CHUNK, <<"ErnI">>).
-define(FORMAT, 16).

-type chunk() :: #{format := pos_integer(), interface := #interface{}, source_hash := binary(),
                   deps := [{[atom()], binary()}], references => [{[atom()], binary()}],
                   compiler => binary(), stdlib => binary() | none,
                   source_path => binary(), resolved => [ern_resolve:resolution()],
                   builds_functions => boolean()}.

-spec chunk_name() -> binary().
chunk_name() ->
    ?CHUNK.

%% The chunk's bytes: the build's facts beside the interface in canonical
%% form, and the format they are written in.
-spec encode(map(), #interface{}) -> binary().
encode(Facts, Interface) ->
    term_to_binary(Facts#{format => ?FORMAT, interface => canonical(Interface, keep)}).

%% A chunk of another format, from another version of the compiler, reads
%% as an error, which makes the module stale (report §11.1) and which a
%% run refuses in §11.2's words, naming the build it records
%% (recorded_build/1), as it refuses a form another build of `ern` wrote in
%% this format (ern_cli).
-spec read(binary()) -> {ok, chunk()} | {error, string()}.
read(Beam) ->
    case ern_chunk:read(Beam, ?CHUNK) of
        {ok, Chunk} ->
            %% data alone, since a `.erc` may come from anywhere (ern_chunk),
            %% and a chunk of another format, or an interface of another
            %% shape, a field of it no list of pairs, is another build's;
            %% the values the fields hold are not checked
            try
                {ok, #{format := ?FORMAT,
                       interface := {interface, _, _, _, _, _, _, _, _, _, _} = Written}
                     = Read} = ern_chunk:term(Chunk),
                {ok, Read#{interface => interface(Written)}}
            catch _:_ ->
                {error, "compiled by another build of ern"}
            end;
        _ ->
            {error, "not a compiled module"}
    end.

%% Report §11.2: the build of `ern` a chunk of this format or of another
%% records, which a run names where it refuses the form; none where it
%% records none, and error where Beam holds no chunk, as read/1 says. The
%% chunk is read as data alone, as read/1 reads it, and nothing of it is
%% trusted but a binary in a map's `compiler` field.
-spec recorded_build(binary()) -> {ok, binary() | none} | error.
recorded_build(Beam) ->
    case ern_chunk:read(Beam, ?CHUNK) of
        {ok, Chunk} ->
            case ern_chunk:term(Chunk) of
                {ok, #{compiler := Build}} when is_binary(Build) -> {ok, Build};
                _ -> {ok, none}
            end;
        _ ->
            error
    end.

%% Report §11.1: an interface as its chunk holds it and a read gives it
%% back, its variables numbered as the chunk numbers them, which is what
%% a dependent is checked against whether the build reads it from the
%% `.erc` or has it from the module's check (ern_build).
-spec written(#interface{}) -> #interface{}.
written(Interface) ->
    interface(canonical(Interface, keep)).

interface({interface, Namespace, Types, Values, Lets, PrivateTypes, BackEnd, PrivateValues,
           Params, Aliases, PrivateNames}) ->
    #interface{namespace = Namespace, types = maps:from_list(Types),
               values = maps:from_list(Values), lets = Lets,
               private_types = maps:from_list(PrivateTypes),
               back_end = maps:from_list(BackEnd),
               private_values = maps:from_list(PrivateValues),
               params = maps:from_list(Params), aliases = maps:from_list(Aliases),
               private_names = maps:from_list(PrivateNames)}.

%% Report §11.1, Appendix H: the hash of each of an interface's definitions,
%% `foreign` for a foreign declaration, by qualified name.
-spec identities(#interface{}) -> #{[atom()] => binary() | foreign}.
identities(#interface{back_end = BackEnd}) ->
    #{QualifiedName => Identity
      || QualifiedName := #back_end{identity = Identity} <- BackEnd, Identity =/= undefined}.

%% The hash a dependent records, which leaves the definitions' hashes out,
%% and their reaches, which follow from them: a change to a dependency's
%% bodies recompiles a dependent only where it changes a hash the
%% dependent's forms reference, which the build compares (report §11.1).
%% It holds the number of each value a dependent may name, since a
%% dependent's code calls the function of that number, and the numbers of
%% the module's private functions, which no dependent calls, it leaves out;
%% the value of each binding compiled to its value, which a dependent's
%% code holds (§11.1); and the host's function each exported foreign
%% declaration of the standard library's names, which a dependent's code
%% calls (§11.1).
%%
%% It leaves out the module's private functions and bindings, the names of
%% its private types and aliases, and its parameters' names, which a
%% dependent names only in a refusal (§11.5), so that a change to them
%% recompiles no dependent. An exported alias's body is in it, since a
%% dependent's types are its expansion (§3.12).
-spec hash(#interface{}) -> binary().
hash(#interface{values = Values, back_end = BackEnd} = Interface) ->
    Called = fun(QualifiedName, Position) ->
                     case is_map_key(QualifiedName, Values) of
                         true -> Position;
                         false -> undefined
                     end
             end,
    Held = #{QualifiedName => Kept
             || QualifiedName := #back_end{position = Position} = Facts <- BackEnd,
                Kept <- [Facts#back_end{identity = undefined, reach = {[], []},
                                        position = Called(QualifiedName, Position)}],
                Kept =/= #back_end{}},
    Bodiless = Interface#interface{back_end = Held, private_values = #{}, params = #{},
                                   private_names = #{}},
    crypto:hash(sha256, term_to_binary(canonical(Bodiless, strip))).

%% Quantified variables renumbered and maps as sorted lists, so that equal
%% interfaces have equal bytes (report §11.1). VariableNames, keep or
%% strip: the hash leaves the variables' names out, since a renamed
%% annotation changes no dependent.
canonical(#interface{namespace = Namespace, types = Types, values = Values, lets = Lets,
                     private_types = PrivateTypes, back_end = BackEnd,
                     private_values = PrivateValues, params = Params, aliases = Aliases,
                     private_names = PrivateNames},
          VariableNames) ->
    {interface, Namespace,
     lists:sort([{QualifiedName, canonical_type(TypeInfo, VariableNames)}
                 || {QualifiedName, TypeInfo} <- maps:to_list(Types)]),
     lists:sort([{QualifiedName, canonical_scheme(Scheme, #{}, VariableNames)}
                 || {QualifiedName, Scheme} <- maps:to_list(Values)]),
     lists:sort(Lets),
     %% report §11.1: a change to a private type an exported declaration
     %% names changes how a dependent describes a value of it, so it is in
     %% the hash
     lists:sort([{QualifiedName, canonical_type(TypeInfo, VariableNames)}
                 || {QualifiedName, TypeInfo} <- maps:to_list(PrivateTypes)]),
     lists:sort(maps:to_list(BackEnd)),
     lists:sort(maps:to_list(PrivateValues)),
     lists:sort(maps:to_list(Params)),
     lists:sort([{QualifiedName, canonical_alias(AliasInfo, VariableNames)}
                 || {QualifiedName, AliasInfo} <- maps:to_list(Aliases)]),
     lists:sort(maps:to_list(PrivateNames))}.

%% Report §3.12: an alias's parameters numbered by place, and its body over
%% the same numbers, the names its declaration writes left out of the hash.
canonical_alias(#alias_info{params = Params, param_names = ParamNames, body = Body} = AliasInfo,
                VariableNames) ->
    Numbers = maps:from_list([{Id, Number} || {Number, {tvar, Id}} <- lists:enumerate(Params)]),
    AliasInfo#alias_info{params = [{tvar, maps:get(Id, Numbers)} || {tvar, Id} <- Params],
                         param_names = case VariableNames of
                                           keep -> ParamNames;
                                           strip -> []
                                       end,
                         body = renumber(Body, Numbers)}.

%% A type's parameters numbered by place, and its constructors' schemes
%% over the same numbers; the names its declaration writes are left out of
%% the hash, as a value's variables' are.
canonical_type(#type_info{params = Params, param_names = ParamNames,
                          constructors = Constructors} = TypeInfo, VariableNames) ->
    Numbers = maps:from_list([{Id, Number} || {Number, {tvar, Id}} <- lists:enumerate(Params)]),
    TypeInfo#type_info{
      params = [{tvar, maps:get(Id, Numbers)} || {tvar, Id} <- Params],
      param_names = case VariableNames of
                        keep -> ParamNames;
                        strip -> []
                    end,
      constructors = [Constructor#constructor_info{
                        scheme = canonical_scheme(Scheme, Numbers, VariableNames)}
                      || #constructor_info{scheme = Scheme} = Constructor <- Constructors]}.

%% Given: the numbers some quantified variables have already, a type's
%% parameters; the rest are numbered after them in the order quantified.
canonical_scheme(#scheme{quantified = Quantified, type = Type, names = Names,
                         requirement = Requirement}, Given, VariableNames) ->
    Rest = [Id || {Id, _} <- Quantified, not is_map_key(Id, Given)],
    Numbers = maps:merge(Given, maps:from_list([{Id, maps:size(Given) + Number}
                                                || {Number, Id} <- lists:enumerate(Rest)])),
    #scheme{quantified = [{maps:get(Id, Numbers), Restrictions}
                          || {Id, Restrictions} <- Quantified],
            type = renumber(Type, Numbers),
            %% report §4.9, §11.1: a declaration's requirement is in its
            %% interface, over the scheme's own variables
            requirement = [{maps:get(Id, Numbers), Member} || {Id, Member} <- Requirement],
            names = case VariableNames of
                        keep -> maps:from_list([{maps:get(Id, Numbers), Name}
                                                || {Id, Name} <- maps:to_list(Names)]);
                        strip -> #{}
                    end}.

renumber({tvar, Id}, Numbers) ->
    {tvar, maps:get(Id, Numbers, Id)};
renumber({tcon, QualifiedName, Args}, Numbers) ->
    {tcon, QualifiedName, [renumber(Arg, Numbers) || Arg <- Args]};
renumber({ttuple, Elements}, Numbers) ->
    {ttuple, [renumber(Element, Numbers) || Element <- Elements]};
renumber({tfn, Params, Effect, Result}, Numbers) ->
    {tfn, [renumber(Param, Numbers) || Param <- Params], renumber(Effect, Numbers),
     renumber(Result, Numbers)};
renumber(Type, _) ->
    Type.
