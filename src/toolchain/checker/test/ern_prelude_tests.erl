%% The tables of ern_prelude are report section 9 and Appendix E as data.
%% A list that lives in the code and in a document has a test keeping them
%% equal (docs/development.md, *Lists in two places*); these read the report
%% and are that test.
-module(ern_prelude_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("parser/include/ern_ast.hrl").
-include_lib("checker/include/ern_types.hrl").

%% The report, in its five files (report §0), read as one text.
-define(REPORT, ["report/language.md", "report/runtime.md", "report/toolchain.md",
                 "report/shell.md", "report/library.md"]).

%% report §9.4 to §9.6, Appendix E: every signature the report prints is a
%% value of the tables with the same type text, and nothing else is
report_signatures_are_the_tables_test() ->
    ok = checked("## 9. Prelude", "## Appendix A. "),
    ok = checked("## Appendix E.", "## Appendix G"),
    Lines = code_lines(section("## 9. Prelude", "## Appendix A. ")) ++
        code_lines(section("## Appendix E.", "## Appendix G")),
    Report = lists:sort(lists:append([signature(Line) || Line <- Lines])),
    %% a module written in Ernest gives its signatures by its interface; the
    %% marks of the restrictions the compiler infers, `a=` and `m+`,
    %% are left out of the comparison on both sides, §9's being held to the
    %% compiler's by marked_prelude_test below, and Appendix E's listings by
    %% ern_doc_tests' listings_are_the_interfaces_test (report §3.9, §11.5);
    %% a module's section writes its own types unqualified (§4.2)
    TypeState = ern_typecheck:type_state(ern_typecheck:prelude_env()),
    Compiled = [{text(QualifiedName), printed(QualifiedName, Scheme, TypeState)}
                || #interface{values = Values} <- ern_prelude:stdlib_interfaces(),
                   {QualifiedName, Scheme} <- maps:to_list(Values)],
    %% a §9.6 operation is in the table, which types it before any module is
    %% installed, and in its module's interface: it counts once when the two
    %% agree, twice and so unequal to the report when they do not
    Tables = lists:usort([{text(QualifiedName), normalize(Text)}
                          || {QualifiedName, Text, _, _} <- ern_prelude:values()]
                         ++ Compiled),
    same(Report, Tables).

%% report §9.4, §9.5, §9.6, §3.9, §11.5: each type §9 lists is the type the
%% compiler prints, its inferred restrictions marked, as the shell's `:type`
%% prints it. A regression test: `send`, `spawn`, `answer`, `Address.call`,
%% `Address.callForever`, `kill`, `restarting` and `Io.debug` were listed
%% without the `+` the compiler prints. §6.2 and §6.6 point at §9 and list
%% none (report §6.2, §6.6), so that §9's is the one copy
marked_prelude_test() ->
    ok = checked("### 9.4", "### 9.7"),
    Lines = code_lines(section("### 9.4", "### 9.7")),
    ?assertEqual([], code_lines(section("### 6.2", "### 6.3"))
                     ++ [Line || Line <- code_lines(section("### 6.6", "### 6.7")),
                                 written_signature(Line) =/= []]),
    Env = ern_typecheck:prelude_env(),
    TypeState = ern_typecheck:type_state(Env),
    Schemes = maps:from_list(
                [{text(QualifiedName), Scheme}
                 || #interface{values = Values} <- ern_prelude:stdlib_interfaces(),
                    {QualifiedName, Scheme} <- maps:to_list(Values)]
                ++ [{text(QualifiedName), Scheme}
                    || {QualifiedName, Scheme} <- ern_typecheck:prelude_values(Env)]),
    Listed = lists:append([written_signature(Line) || Line <- Lines]),
    ?assert(length(Listed) > 30),
    Printed = [{Name, normalize(ern_types:format_scheme(maps:get(Name, Schemes), TypeState))}
               || {Name, _} <- Listed],
    same(Listed, Printed).

%% report Appendix E.0 rule 9: no exported function of the standard library
%% takes a `Bool` that chooses a behavior; `Bool`'s own module takes the
%% value it operates on. A regression test: the library complied when the
%% rule was written
no_bool_choice_test() ->
    Choosing = [QualifiedName
                || #interface{namespace = Namespace, values = Values}
                       <- ern_prelude:stdlib_interfaces(),
                   Namespace =/= ['Bool'],
                   {QualifiedName, #scheme{type = {tfn, ParamTypes, _, _}}} <- maps:to_list(Values),
                   lists:member({tcon, ['Bool'], []}, ParamTypes)],
    ?assertEqual([], Choosing).

%% report §9, Appendix E.0 shape rule 6: every prelude name is documented, a type
%% and a value beside its entry, and an operation marked `module` by its
%% type's module, whose documentation chunk has the entry
prelude_documented_test() ->
    [?assert(is_binary(Doc) andalso byte_size(Doc) > 0)
     || {_, _, Doc} <- ern_prelude:builtin_types()],
    {ok, Declarations} = ern_parser:parse_string(ern_prelude:declared_types()),
    Undocumented = [Name || #type_declaration{doc = undefined, name = Name} <- Declarations],
    ?assertEqual([], Undocumented),
    Own = [QualifiedName || {QualifiedName, _, _, Doc} <- ern_prelude:values(), is_binary(Doc)],
    ?assert(length(Own) >= 12),
    ModuleOnly = [QualifiedName || {QualifiedName, _, _, module} <- ern_prelude:values()],
    Missing = [QualifiedName || [Namespace, Name] = QualifiedName <- ModuleOnly,
                                not in_module_docs(Namespace, Name)],
    ?assertEqual([], Missing),
    %% one entry of the page for every type and every value documented here
    {docs_v1, _, ernest, _, _, _, Entries} = ern_prelude:docs(),
    ?assertEqual(length(ern_prelude:builtin_types()) + length(Declarations) + length(Own),
                 length(Entries)).

%% report §6.6: `Address.callForever`'s page names the seven causes §6.6
%% gives its fault and no other, and `Address.call`'s says that a call
%% answers `None` where the callee's node goes out of reach, and names the
%% one cause its fault has, a call of the caller's own process. A
%% regression test: the pages named six of the eight causes and left the
%% node out of reach out; and the page named `callee was closed` after §6.6
%% lost it
call_pages_test() ->
    Section = lists:append(section("### 6.6", "### 6.7")),
    Causes = [Cause || [Cause] <- element(2, re:run(Section, "`Fault\\(\"([^\"]*)\"\\)`",
                                                     [global, {capture, all_but_first, list},
                                                      unicode]))],
    ?assertEqual(7, length(Causes)),
    Doc = fun(QualifiedName) ->
                  {_, _, _, Text} = lists:keyfind(QualifiedName, 1, ern_prelude:values()),
                  unicode:characters_to_list(Text)
          end,
    Forever = Doc(['Address', callForever]),
    Named = [Cause || [Cause] <- element(2, re:run(Forever, "^\\s*- `([^`]*)`",
                                                    [global, multiline,
                                                     {capture, all_but_first, list}, unicode]))],
    ?assertEqual(lists:sort(Causes), lists:sort(Named)),
    ?assertNotEqual(nomatch, string:find(Doc(['Address', call]),
                                         "and so it does when the process's node goes out of"
                                         " reach")),
    ?assertNotEqual(nomatch, string:find(Doc(['Address', call]),
                                         "Faults with `callee is the caller`")).

in_module_docs(Namespace, Name) ->
    File = filename:join(ern_prelude:stdlib_directory(),
                         ern_namespace:module_path([Namespace]) ++ ".erc"),
    case file:read_file(File) of
        {ok, Beam} ->
            {ok, {_, [{"Docs", Chunk}]}} = beam_lib:chunks(Beam, ["Docs"]),
            {docs_v1, _, _, _, _, _, Entries} = binary_to_term(Chunk),
            lists:any(fun({{_, EntryName, _}, _, _, _, _}) -> EntryName =:= Name end, Entries);
        {error, _} ->
            false
    end.

%% report Appendix E.0 rule 1, E.1, E.2, E.3, E.4, E.5, E.14, E.16, E.20,
%% E.22: the primitives a module's section names are the module's `foreign
%% fn`s. An exported one is named as itself; a private one by the exported
%% declaration that alone calls it, `slice` for String's `sliced`, once for
%% all that stand beneath it, as `sort` for List's three, and by each of
%% the exported functions that alone call it, `indexOf` and `splitOnce` for
%% Bytes' `firstSplit`; one that only system references call, a system
%% module's (§8.2), by the exported functions that reach them, since in a
%% system module a function that reaches its process is a primitive.
%%
%% A section names no function a program cannot name, so any other private
%% primitive, String's `around` or Tcp's `callLimited`, is named by no
%% name: its sentence says in words what it does, and a section that
%% names one by its own name fails.
primitives_test() ->
    [begin
         {ok, Source} = file:read_file(stdlib_file(Namespace)),
         {ok, Declarations} = ern_parser:parse_string(Source),
         ?assertEqual({Namespace, []},
                      {Namespace, [Name || #foreign_fn_declaration{name = Name,
                                                                   export = false}
                                               <- Declarations,
                                           lists:member(Name, Named)]}),
         ?assertEqual({Namespace, lists:usort(Named)},
                      {Namespace, lists:usort(foreign_names(Declarations))})
     end || {Namespace, Body} <- namespaces(section("## Appendix E.", "## Appendix G")),
            Named <- [primitives(Body)], Named =/= []].

%% The functions' names in backticks of a section's sentence "The
%% primitives are ... (E.0 rule 1).", or, where the section lists them, of
%% the items under its lead-in "The primitives are (E.0 rule 1):", up to
%% the blank line that ends the list; a type's name either gives, E.21's
%% `Reply`, being no primitive's.
primitives(Body) ->
    case string:find(lists:append(Body), "The primitives are") of
        nomatch -> [];
        "The primitives are (E.0 rule 1):" ++ _ ->
            IsLeadIn = fun(Line) -> lists:suffix("The primitives are (E.0 rule 1):", Line) end,
            [_, "" | Items] = lists:dropwhile(fun(Line) -> not IsLeadIn(Line) end, Body),
            backticked(lists:append(lists:takewhile(fun(Line) -> Line =/= "" end, Items)));
        Found ->
            [Sentence | _] = string:split(Found, "(E.0 rule 1)"),
            backticked(Sentence)
    end.

backticked(Text) ->
    {match, Names} = re:run(Text, "`([a-z]\\w*)`", [global, {capture, [1], list}]),
    [list_to_atom(Name) || [Name] <- Names].

stdlib_file(Namespace) ->
    filename:join("src/stdlib", ern_namespace:module_path(Namespace) ++ ".ern").

%% Each foreign fn under the names the report gives it, none for a private
%% one that no exported declaration alone calls.
foreign_names(Declarations) ->
    Callers = fun(Name) ->
                  [Declaration || Declaration <- Declarations,
                                  not is_record(Declaration, foreign_fn_declaration),
                                  lists:member(Name, free_names(Declaration))]
              end,
    lists:append(
      [case {Export, Callers(Name)} of
           {true, _} -> [Name];
           {false, [#fn_declaration{export = true, name = Caller}]} -> [Caller];
           {false, [#let_declaration{export = true, name = Caller}]} -> [Caller];
           {false, [_ | _] = References} -> shared_names(References, Declarations);
           {false, []} -> []
       end || #foreign_fn_declaration{name = Name, export = Export} <- Declarations]).

%% A private foreign fn that several declarations call: by the exported
%% declarations that reach it where private bindings alone call it, by each
%% exported function that calls it where they alone do, and by none where a
%% private function calls it.
shared_names(References, Declarations) ->
    LetNames = [LetName || #let_declaration{export = false, name = LetName} <- References],
    Exported = [Caller || #fn_declaration{export = true, name = Caller} <- References],
    if
        length(LetNames) =:= length(References) -> reaching(LetNames, Declarations);
        length(Exported) =:= length(References) -> Exported;
        true -> []
    end.

%% The exported declarations that reach one of the names, directly or
%% through private ones.
reaching(Names, Declarations) ->
    Reach = [Declaration || Declaration <- Declarations,
                            not is_record(Declaration, foreign_fn_declaration),
                            lists:any(fun(Name) -> lists:member(Name, free_names(Declaration)) end,
                                      Names)],
    Exported = [Name || Declaration <- Reach, {true, Name} <- [export_name(Declaration)]],
    case [Name || Declaration <- Reach, {false, Name} <- [export_name(Declaration)]] -- Names of
        [] -> lists:usort(Exported);
        Private -> lists:usort(Exported ++ reaching(Names ++ Private, Declarations))
    end.

export_name(#fn_declaration{export = Export, name = Name}) -> {Export, Name};
export_name(#let_declaration{export = Export, name = Name}) -> {Export, Name}.

%% The names a function's parameters bind, which are not calls.
params(#fn_declaration{params = Params}) ->
    [Name || #param{pattern = Pattern} <- Params, {Name, _} <- ern_ast:pattern_bindings(Pattern)];
params(_) -> [].

body(#fn_declaration{body = Body}) -> Body;
body(#let_declaration{body = Body}) -> Body;
body(_) -> [].

%% The names a declaration's body refers to, outside its parameters.
free_names(Declaration) ->
    ern_ast:free_names(body(Declaration), params(Declaration)).

%% report §9.3: the declared types
declared_types_test() ->
    ok = checked("### 9.3", "### 9.4"),
    Report = declarations(code_lines(section("### 9.3", "### 9.4"))),
    Tables = declarations(string:split(ern_prelude:declared_types(), "\n", all)),
    same(Report, Tables).

%% report Appendix E: the types the standard library declares, by
%% namespace, read from the modules' compiled interfaces, whose parameters
%% are variables: both sides are compared with the parameters renamed in
%% order
stdlib_types_test() ->
    ok = checked("## Appendix E.", "## Appendix G"),
    Sections = namespaces(section("## Appendix E.", "## Appendix G")),
    Report = lists:sort(lists:append(
                          [[{Namespace, Declaration}
                            || Declaration <- declarations(code_lines(Body))]
                           || {Namespace, Body} <- Sections])),
    Compiled = [{Namespace, rename(compiled_declaration(TypeInfo, stdlib_file(Namespace)))}
                || #interface{namespace = Namespace, types = Types}
                       <- ern_prelude:stdlib_interfaces(),
                   TypeInfo <- maps:values(Types)],
    same(lists:sort([{Namespace, rename(Declaration)} || {Namespace, Declaration} <- Report]),
         lists:sort(Compiled)).

%% report Appendix E.0 rule 2: the words rule 2 gives a set and a map are
%% functions of `Set` and `Map`, which rule 4 admits as the vocabulary. A
%% regression test, written when rule 2 named them
set_and_map_words_test() ->
    Rules = lists:flatten(lists:join(" ", section("Four *admission rules*",
                                                   "Eleven *shape rules*"))),
    Exported = lists:append([maps:keys(Values)
                             || #interface{values = Values} <- ern_prelude:stdlib_interfaces()]),
    lists:foreach(
      fun({Kind, Module}) ->
          {match, [Sentence]} = re:run(Rules, "A " ++ Kind ++ " adds ([^.]*)\\.",
                                       [unicode, {capture, all_but_first, list}]),
          {match, Words} = re:run(Sentence, "`([a-zA-Z]+)`",
                                  [unicode, global, {capture, all_but_first, list}]),
          ?assertNotEqual([], Words),
          [?assert(lists:member([Module, list_to_atom(Word)], Exported)) || [Word] <- Words]
      end, [{"set", 'Set'}, {"map", 'Map'}]).

%% report Appendix G: every library under src/libs/ has a section, and each
%% section's signatures and types are the library's compiled interface,
%% as Appendix E's are the standard library's
libraries_test() ->
    %% Appendix G is the report's last, so its section runs to the report's
    %% end
    ok = checked("## Appendix G.", none),
    Sections = libraries(section("## Appendix G.", none)),
    Dirs = [filename:basename(Dir) || Dir <- filelib:wildcard("src/libs/*"),
                                      filelib:is_dir(Dir)],
    ?assertEqual(lists:sort(Dirs), lists:sort([Library || {Library, _, _} <- Sections])),
    TypeState = ern_typecheck:type_state(ern_typecheck:prelude_env()),
    lists:foreach(
      fun({Library, Namespace, Body}) ->
          SourceFile = filename:join(["src/libs", Library, Library ++ ".ern"]),
          {ok, Erc} = file:read_file(filename:join(["build/libs", Library,
                                                    Library ++ ".erc"])),
          {ok, #{interface := #interface{namespace = Namespace, types = Types,
                                         values = Values}}} = ern_interface:read(Erc),
          same(lists:sort(lists:append([signature(Line) || Line <- code_lines(Body)])),
               lists:sort([{ern_namespace:text(QualifiedName),
                            printed(QualifiedName, Scheme, TypeState)}
                           || {QualifiedName, Scheme} <- maps:to_list(Values)])),
          same(lists:sort([rename(unmarked(Declaration))
                           || Declaration <- declarations(code_lines(Body))]),
               lists:sort([rename(compiled_declaration(TypeInfo, SourceFile))
                           || TypeInfo <- maps:values(Types)]))
      end, Sections).

%% A qualified name as the report writes it, a prelude type's member
%% `Int.compare` (report §11.5).
text(QualifiedName) ->
    ern_namespace:text(ern_canonical:printed(QualifiedName)).

%% A value's type as the report writes it: without the marks of the
%% inferred restrictions, and its own module's types unqualified.
printed(QualifiedName, Scheme, TypeState) ->
    normalize(own(QualifiedName, unmarked(ern_types:format_scheme(Scheme, TypeState)))).

%% A printed type without the marks of the inferred restrictions.
unmarked(Text) ->
    re:replace(Text, "\\b([a-z][a-z0-9]*)[=+]+", "\\1", [global, {return, list}]).

%% A type text with the names of the value's own module unqualified.
own(QualifiedName, Text) ->
    Prefix = ern_namespace:text(lists:droplast(QualifiedName)),
    re:replace(Text, "\\b" ++ Prefix ++ "\\.(?=[A-Z])", "", [global, {return, list}]).

%% `type T(p, q) = ...` with its parameters renamed a, b, ... in order.
rename(Declaration) ->
    case re:run(Declaration, "^(?:foreign |abstract )?type \\w+\\(([^)]*)\\)",
                [{capture, all_but_first, list}]) of
        {match, [ParamsText]} ->
            Params = [string:trim(Param) || Param <- string:split(ParamsText, ",", all)],
            Fresh = [[Char] || Char <- lists:seq($a, $a + length(Params) - 1)],
            lists:foldl(fun({Param, FreshName}, Acc) ->
                            re:replace(Acc, "\\b" ++ Param ++ "\\b", FreshName,
                                       [global, {return, list}])
                        end, Declaration, lists:zip(Params, Fresh));
        nomatch ->
            Declaration
    end.

%% A compiled type's declaration, as the appendix writes it, the field
%% order read from the module's source.
compiled_declaration(#type_info{foreign = true, qualified_name = QualifiedName,
                                param_names = ParamNames},
                     _SourceFile) ->
    %% report §3.8: a foreign type has no constructors, and its parameters
    %% are written by the names its declaration gives them
    Head = case ParamNames of
               [] -> "";
               _ -> "(" ++ lists:join(", ", [atom_to_list(Name) || Name <- ParamNames]) ++ ")"
           end,
    normalize(lists:flatten(["foreign type ", atom_to_list(lists:last(QualifiedName)), Head]));
compiled_declaration(#type_info{abstract = true, qualified_name = QualifiedName, params = Params,
                                derives = Derives},
                     _SourceFile) ->
    %% report §4.4, §11.4: an abstract type is listed without its
    %% constructors, its parameters named in order, and ending in its
    %% `derives`
    Letters = [[Char] || Char <- lists:seq($a, $a + length(Params) - 1)],
    Head = case Params of
               [] -> "";
               _ -> "(" ++ lists:join(", ", Letters) ++ ")"
           end,
    lists:flatten(["abstract type ", atom_to_list(lists:last(QualifiedName)), Head,
                   [" derives " ++ atom_to_list(Derives) || Derives =/= undefined]]);
compiled_declaration(#type_info{qualified_name = QualifiedName, params = Params,
                                constructors = Constructors},
                     SourceFile) ->
    Namespace = lists:droplast(QualifiedName),
    Names = maps:from_list(lists:zip([Id || {tvar, Id} <- Params],
                                     [[Char] || Char <- lists:seq($a, $a + length(Params) - 1)])),
    Head = case Params of
               [] -> "";
               _ -> "(" ++ lists:join(", ", [maps:get(Id, Names) || {tvar, Id} <- Params]) ++ ")"
           end,
    Order = declared_fields(SourceFile),
    ConstructorTexts = [constructor_text(ConstructorInfo, Namespace, Names, Order)
                        || ConstructorInfo <- Constructors],
    normalize(lists:flatten(["type ", atom_to_list(lists:last(QualifiedName)), Head, " = ",
                             lists:join(" | ", ConstructorTexts)])).

%% The field names of each constructor of a module's source, in the order
%% declared, which the interface does not keep (its fields are canonical).
declared_fields(File) ->
    {ok, Source} = file:read_file(File),
    {ok, Declarations} = ern_parser:parse_string(Source),
    Types = [TypeDeclaration || #type_declaration{} = TypeDeclaration <- Declarations]
        ++ [TypeDeclaration
            || #abstract_declaration{declaration = TypeDeclaration} <- Declarations],
    maps:from_list([{Constructor, [Field || #field{name = Field} <- Fields]}
                    || #type_declaration{constructors = Constructors} <- Types,
                       #constructor{name = Constructor, fields = {named, Fields}} <- Constructors]).

constructor_text(#constructor_info{name = Constructor, fields = Fields, scheme = Scheme},
                 Namespace, Names, Order) ->
    Name = atom_to_list(Constructor),
    FieldTypes = case Scheme of
                     #scheme{type = {tfn, ParamTypes, _, _}} -> ParamTypes;
                     _ -> []
                 end,
    case {Fields, FieldTypes} of
        {none, _} -> Name;
        {positional, [Type]} -> Name ++ "(" ++ type_text(Type, Namespace, Names) ++ ")";
        {{named, FieldNames}, Types} ->
            Typed = lists:zip(FieldNames, Types),
            Declared = maps:get(Constructor, Order),
            FieldText = fun(Field) ->
                            atom_to_list(Field) ++ " : "
                                ++ type_text(proplists:get_value(Field, Typed), Namespace, Names)
                        end,
            Name ++ "(" ++ lists:join(", ", [FieldText(Field) || Field <- Declared]) ++ ")"
    end.

type_text({tvar, Id}, _, Names) -> maps:get(Id, Names);
type_text({tcon, QualifiedName, Args}, Namespace, Names) ->
    Text = case lists:droplast(QualifiedName) of
               Namespace -> atom_to_list(lists:last(QualifiedName));
               _ -> ern_namespace:text(QualifiedName)
           end,
    case Args of
        [] -> Text;
        _ ->
            Text ++ "(" ++ lists:join(", ", [type_text(Arg, Namespace, Names) || Arg <- Args])
                ++ ")"
    end;
type_text({ttuple, Elements}, Namespace, Names) ->
    "#(" ++ lists:join(", ", [type_text(Element, Namespace, Names) || Element <- Elements]) ++ ")";
type_text({tfn, Params, Effect, Result}, Namespace, Names) ->
    ParamsText = [type_text(Param, Namespace, Names) || Param <- Params],
    Arrow = "(" ++ lists:join(", ", ParamsText) ++ ") -> " ++ type_text(Result, Namespace, Names),
    case Effect of
        none -> Arrow;
        _ -> Arrow ++ " receiving " ++ type_text(Effect, Namespace, Names)
    end.

%% report §3.1, §9.1, §9.2: the built-in types and their arities
builtin_types_test() ->
    ok = checked("### 9.1", "### 9.3"),
    Base = [{list_to_atom(Name), 0}
            || Line <- section("### 3.1", "**Integer arithmetic"),
               [Name] <- [captures(Line, "^\\| `([A-Z]\\w*)`")]],
    Named = [{list_to_atom(Name), arity(ParamsText)}
             || Line <- code_lines(section("### 9.1", "### 9.3")),
                [Name, ParamsText] <- [captures(Line, "^([A-Z]\\w*)(\\([^)]*\\)|) ")]],
    same(lists:sort(Base ++ Named),
         lists:sort([{Name, Arity} || {Name, Arity, _} <- ern_prelude:builtin_types()])).

%% report §11.1: the standard library's interfaces are its files as the
%% host first read them in the directory set, and the prelude's
%% environment the host holds is built from those: a file changed or
%% removed after is not seen, the directory set again, the same one, is
%% read again, and a library a test names gives its own environment, never
%% another's. A regression test: the host read every file at each ask, and
%% held the environment it first built for its life, whatever directory
%% was set after
stdlib_read_in_the_directory_set_test() ->
    Installed = ern_prelude:stdlib_directory(),
    Dir = filename:join(ern_helpers:tmp("ern_prelude_"), "stdlib"),
    ok = filelib:ensure_path(Dir),
    Copy = fun(Name, As) ->
                   {ok, _} = file:copy(filename:join(Installed, Name), filename:join(Dir, As))
           end,
    Copy("int.erc", "int.erc"),
    Copy("list.erc", "list.erc"),
    %% the library's namespaces, and whether the environment holds List's
    Read = fun() ->
                   Env = ern_typecheck:held_prelude_env(),
                   {[Namespace || #interface{namespace = Namespace}
                                      <- ern_prelude:stdlib_interfaces()],
                    ern_typecheck:global_scheme(['List', size], Env) =/= undefined}
           end,
    Installed = ern_prelude:set_stdlib_directory(Dir),
    try
        ?assertEqual({[['Int'], ['List']], true}, Read()),
        Copy("char.erc", "int.erc"),
        ok = file:delete(filename:join(Dir, "list.erc")),
        ?assertEqual({[['Int'], ['List']], true}, Read()),
        Dir = ern_prelude:set_stdlib_directory(Dir),
        ?assertEqual({[['Char']], false}, Read())
    after
        ern_prelude:set_stdlib_directory(Installed)
    end,
    {Namespaces, HasList} = Read(),
    ?assertEqual({length(ern_prelude:stdlib_files()), true}, {length(Namespaces), HasList}).

%% report §11.1: what the host holds of the standard library, its
%% interfaces and the prelude's environment built from them, is read
%% again where its directory was set since it was read, however late it
%% was put. A check that read the directory, then built the environment
%% while a test set the library aside and back, puts what it built, without
%% the library, after the second set; the next ask builds it again. The put
%% is made here as that check makes it, with what it read before the sets,
%% since no test can stop a check between its read and its put. A
%% regression test: the environment put so was held until the next set, and
%% every name of the library was unknown to each check meanwhile
stdlib_hold_put_late_test() ->
    Read = fun() ->
                   Env = ern_typecheck:held_prelude_env(),
                   {length(ern_prelude:stdlib_interfaces()) > 0,
                    ern_typecheck:global_scheme(['List', size], Env) =/= undefined}
           end,
    Keys = [{ern_prelude, stdlib_interfaces}, {ern_typecheck, prelude_env}],
    ?assertEqual({true, true}, Read()),
    %% what the check read before the sets, its tag among it
    Before = [persistent_term:get(Key) || Key <- Keys],
    Installed = ern_prelude:set_stdlib_directory(none),
    try
        ?assertEqual({false, false}, Read()),
        Aside = [persistent_term:get(Key) || Key <- Keys],
        none = ern_prelude:set_stdlib_directory(Installed),
        %% the check's late puts: built without the library, tagged as read
        %% before the sets
        [persistent_term:put(Key, setelement(1, Built, element(1, Read0)))
         || {Key, Built, Read0} <- lists:zip3(Keys, Aside, Before)],
        ?assertEqual({true, true}, Read())
    after
        ern_prelude:set_stdlib_directory(Installed)
    end.

%% The report's list and the code's equal, in order; where they are not, the
%% failure shows first what each has that the other lacks.
same(Report, Code) ->
    ?assertEqual({[], []}, {Report -- Code, Code -- Report}),
    ?assertEqual(Report, Code).

%%
%% Reading the report
%%

%% The lines from the first line starting with From up to the next line
%% starting with To, or to the end with To none. A marker the report no
%% longer has fails here by its name: a sweep to the end in its place hid a
%% stale marker for three days, until a character past Latin-1 reached a
%% regex.
section(From, To) ->
    [Line || {_, _, Line} <- numbered_section(From, To)].

%% The same, each line with its file and its number there.
numbered_section(From, To) ->
    Lines = lists:append([[{File, Number, Line}
                           || {Number, Line} <- lists:enumerate(report_lines(File))]
                          || File <- ?REPORT]),
    Rest = lists:dropwhile(fun({_, _, Line}) -> not lists:prefix(From, Line) end, Lines),
    Rest =/= [] orelse error({not_in_report, From}),
    Inside = fun({_, _, Line}) -> To =:= none orelse not lists:prefix(To, Line) end,
    {Section, After} = lists:splitwith(Inside, tl(Rest)),
    To =:= none orelse After =/= [] orelse error({not_in_report, To}),
    Section.

%% A file of the report's lines, the empty one after its last line feed
%% left out but in the last file, as the five read as one text have them.
report_lines(File) ->
    {ok, Text} = file:read_file(File),
    Lines = string:split(unicode:characters_to_list(Text), "\n", all),
    case {lists:last(?REPORT), lists:last(Lines)} of
        {File, _} -> Lines;
        {_, ""} -> lists:droplast(Lines);
        _ -> Lines
    end.

%% The blocks whose fences open in the section from From to To, as
%% section/2 bounds it, recorded as blocks this test checks, which
%% tools/documents.ern's listing reads (ern_helpers:record_checked/3).
checked(From, To) ->
    Section = numbered_section(From, To),
    Opening = opening([{File, Number} || {File, Number, "```" ++ _} <- Section], false),
    [ok = ern_helpers:record_checked(?MODULE, File, [Number || {Each, Number} <- Opening,
                                                               Each =:= File])
     || File <- lists:usort([File || {File, _, _} <- Section])],
    ok.

%% The fences that open a block, each other one closing it.
opening([], _) -> [];
opening([Fence | Fences], false) -> [Fence | opening(Fences, true)];
opening([_ | Fences], true) -> opening(Fences, false).

%% The lines inside ``` fences.
code_lines(Lines) -> code_lines(Lines, false).

code_lines([], _) -> [];
code_lines(["```" ++ _ | Lines], InFence) -> code_lines(Lines, not InFence);
code_lines([Line | Lines], true) -> [Line | code_lines(Lines, true)];
code_lines([_ | Lines], false) -> code_lines(Lines, false).

%% Appendix E's sections, each with its namespace from the heading.
namespaces([]) -> [];
namespaces([Heading | Lines]) ->
    case captures(Heading, "^### Appendix E\\.\\d+\\. `\\w+\\.ern` \\(namespace `(\\w+)`\\)") of
        [Namespace] ->
            {Body, Rest} = lists:splitwith(fun(Line) -> not lists:prefix("### ", Line) end, Lines),
            [{[list_to_atom(Namespace)], Body} | namespaces(Rest)];
        _ -> namespaces(Lines)
    end.

%% Appendix G's sections, each with its library's directory and namespace
%% from the heading; an unused section's heading names no library.
libraries([]) -> [];
libraries([Heading | Lines]) ->
    case captures(Heading, "^### Appendix G\\.\\d+\\. `libs/(\\w+)` \\(namespace `(\\w+)`\\)") of
        [Library, Namespace] ->
            {Body, Rest} = lists:splitwith(fun(Line) -> not lists:prefix("### ", Line) end, Lines),
            [{Library, [list_to_atom(Namespace)], Body} | libraries(Rest)];
        _ -> libraries(Lines)
    end.

%% A signature line, `Name, Name : Type // comment`, as {name, type} pairs,
%% the type without its marks; any other line as [].
signature(Line) ->
    [{Name, normalize(unmarked(Type))} || {Name, Type} <- written_signature(Line)].

%% The same, the type as written, its marks kept.
written_signature([First | _] = Line) when First =/= $\s, First =/= $= , First =/= $| ->
    case re:split(Line, "\\s+:\\s+", [unicode, {return, list}, {parts, 2}]) of
        [Names, TypeAndComment] ->
            NamePattern = "[A-Za-z][\\w.]*(\\.[-+*/%<>]+)?",
            case re:run(Names, "^" ++ NamePattern ++ "(,\\s*" ++ NamePattern ++ ")*$", [unicode]) of
                {match, _} ->
                    Type = normalize(hd(string:split(TypeAndComment, "//"))),
                    [{string:trim(Name), Type} || Name <- string:split(Names, ",", all)];
                nomatch -> []
            end;
        _ -> []
    end;
written_signature(_) -> [].

%% Type declarations in the lines, comments stripped, one string each: a
%% declaration starts at a `type` line and continues over indented lines.
declarations(Lines) ->
    Stripped = [string:trim(hd(string:split(Line, "//")), trailing) || Line <- Lines],
    lists:sort([normalize(Declaration) || Declaration <- group(Stripped)]).

group([]) -> [];
group([Line | Lines]) ->
    case is_declaration(Line) of
        true ->
            {Continued, Rest} = lists:splitwith(fun continuation/1, Lines),
            [lists:flatten(lists:join(" ", [Line | Continued])) | group(Rest)];
        false -> group(Lines)
    end.

is_declaration("type " ++ _) -> true;
is_declaration("foreign type " ++ _) -> true;
is_declaration("abstract type " ++ _) -> true;
is_declaration(_) -> false.

continuation(" " ++ _) -> true;
continuation(_) -> false.

captures(Line, Pattern) ->
    case re:run(Line, Pattern, [unicode, {capture, all_but_first, list}]) of
        {match, Captured} -> Captured;
        nomatch -> nomatch
    end.

arity("") -> 0;
arity(Params) -> length(string:split(Params, ",", all)).

normalize(Text) -> re:replace(string:trim(Text), "\\s+", " ", [global, unicode, {return, list}]).
