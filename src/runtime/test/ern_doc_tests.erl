%% The documentation rules of report §2.2 and Appendix E.0 shape rule 6, checked
%% over every standard library module written in Ernest, every library
%% under src/libs/, which keeps the standard library's discipline (Appendix
%% E.0), and the fictive module that docs/module_doc_template.md shows. The
%% examples are run by `ern test` alone (report §11.2): the library's by
%% `make test-library`, and the template's and the prelude's page's here,
%% which no build of the library holds.
-module(ern_doc_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("parser/include/ern_ast.hrl").
-include_lib("checker/include/ern_types.hrl").

%% The sources checked: the template, every file under src/stdlib/, and
%% every library's top module under src/libs/, each with its namespace.
sources() ->
    [{['Template'], "test/fixtures/programs/template.ern"}
     | [{ern_namespace:namespace([filename:basename(File, ".ern")]), File}
        || File <- filelib:wildcard("src/stdlib/*.ern")
               ++ filelib:wildcard("src/libs/*/*.ern"),
           %% an editor's lock file beside a source, `.#name.ern`, is no module
           not lists:prefix(".#", filename:basename(File))]].

%% The modules checked, each source with its declarations, read and parsed
%% once for every rule doc_rules_test_ holds it to.
modules() ->
    [{Namespace, File, parsed(File)} || {Namespace, File} <- sources()].

parsed(File) ->
    {ok, Source} = file:read_file(File),
    {ok, Declarations} = ern_parser:parse_string(Source),
    Declarations.

%% Appendix E.0 shape rule 6: the standard library is checked, not only the template
stdlib_present_test() ->
    ?assert(length(sources()) >= 2).

%% report §9, Appendix E.0 shape rule 6: the prelude's page is documented as a
%% module's is, so it holds examples, and every function it documents is
%% called by one of them
prelude_called_test() ->
    Fences = iolist_to_binary([Block || Doc <- prelude_docs(), Block <- fences(Doc)]),
    ?assertNotEqual(<<>>, Fences),
    Functions = [ern_namespace:text(QualifiedName)
                 || {QualifiedName, Text, _, ValueDoc} <- ern_prelude:values(), is_binary(ValueDoc),
                    hd(QualifiedName) =/= 'Sys',
                    lists:prefix("(", Text)],
    ?assertEqual([], uncalled(Functions, Fences)).

%% The functions, each by its qualified name's text, that no call in the
%% examples' text names.
uncalled(Functions, Examples) ->
    [Function || Function <- Functions,
                 binary:match(Examples, iolist_to_binary([Function, "("])) =:= nomatch].

prelude_docs() ->
    {docs_v1, _, _, _, #{<<"en">> := ModuleDoc}, _, Entries} = ern_prelude:docs(),
    [ModuleDoc | [Doc || {_, _, _, #{<<"en">> := Doc}, _} <- Entries]].

%% report §11.2, Appendix E.0 shape rule 6: the template's examples run under
%% `ern test`, the one checker of the examples, the private declaration's
%% inside the module, and each passes. A regression test, written after the
%% code: this module ran every example itself until `ern test` was their
%% one checker; it does not cover an example that fails, which the CLI's
%% tests of `ern test` do
template_examples_test_() ->
    {timeout, 60, fun template_examples/0}.

template_examples() ->
    in_tmp(fun template_examples/1).

template_examples(Dir) ->
    Programs = "test/fixtures/programs",
    Template = filename:join(Programs, "template.ern"),
    ?assertEqual(0, ern_cli:ern(["build", "--source-root", Programs, "--build-root", Dir,
                                 Template])),
    passed(filename:join(Dir, "template.erc"),
           [Block || Doc <- docs(parsed(Template)), Block <- fences(Doc)]).

%% report §11.2, §9, §11.4, Appendix E.0 shape rule 6: the prelude's page's
%% examples, which no module's `.erc` holds, run under `ern test` as the
%% examples of a module's own doc block, each a program of its own, and
%% each passes. A regression test, written after the code, as the
%% template's; a case is named by its number on the page and not by the
%% declaration it documents, and the blocks are read from the prelude's
%% documentation, not from the page `ern doc` writes of it
prelude_examples_test_() ->
    {timeout, 60, fun prelude_examples/0}.

prelude_examples() ->
    in_tmp(fun prelude_examples/1).

prelude_examples(Dir) ->
    Blocks = [Block || Doc <- prelude_docs(), Block <- fences(Doc)],
    Fenced = [["//!\n//! ```ernest\n",
               [["//!", [[" ", Line] || Line =/= <<>>], "\n"]
                || Line <- binary:split(Block, <<"\n">>, [global])],
               "//! ```\n"]
              || Block <- Blocks],
    Page = filename:join([Dir, "src", "prelude_page.ern"]),
    ok = filelib:ensure_dir(Page),
    ok = file:write_file(Page, ["//! The prelude's page's examples, in its order.\n", Fenced,
                                "\nlet page = Unit\n"]),
    ?assertEqual(0, ern_cli:ern(["build", "--build-root", Dir ++ "/build", Dir ++ "/src"])),
    passed(Dir ++ "/build/prelude_page.erc", Blocks).

%% Test run in a directory of its own, under the run's, which `make`
%% removes when the run ends (RUN_UNIT_TESTS), or under the host's temporary
%% directory where no run's is given; the directory goes when Test ends,
%% whatever its outcome.
in_tmp(Test) ->
    ern_helpers:tmp("ern_doc_", Test).

%% Report §11.2, §11.8: `ern test` of the compiled module passes, a case for
%% each of the examples, Blocks, as the lines it writes say, which EUnit
%% captures: `passed` for one that ends in `// => v`, which is run, and
%% `compiled` for one without it, which is compiled and not run.
passed(Erc, Blocks) ->
    ?assertNotEqual([], Blocks),
    ?assertEqual(0, ern_cli:ern(["test", Erc])),
    Output = iolist_to_binary(?capturedOutput),
    Run = length([Block || Block <- Blocks, is_run(Block)]),
    ?assertEqual({Run, length(Blocks) - Run},
                 {length(binary:matches(Output, <<": passed\n">>)),
                  length(binary:matches(Output, <<": compiled\n">>))}).

%% Report §11.2: whether an example's last line is `// => v`.
is_run(Block) ->
    Lines = [Line || Line <- binary:split(Block, <<"\n">>, [global]), Line =/= <<>>],
    string:prefix(lists:last(Lines), <<"// =>">>) =/= nomatch.

%% Appendix E, Appendix G, report §11.5, §3.9: every listed function's type
%% is the type its module's interface prints, its inferred restrictions
%% marked and the module's own types written without its namespace, so that
%% the report states each function's whole contract
%%
%% A listing's `type` lines are held to the modules' declarations by
%% ern_prelude_tests' stdlib_types_test and libraries_test.
listings_are_the_interfaces_test() ->
    Printed = maps:from_list(
                [{ern_namespace:text(QualifiedName),
                  ern_types:format_scheme(Scheme, ern_types:new())}
                 || #interface{values = Values} <- ern_prelude:stdlib_interfaces() ++ libraries(),
                    {QualifiedName, Scheme} <- maps:to_list(Values)]),
    {ok, Report} = file:read_file("report/library.md"),
    Listed = listed(binary:split(Report, <<"\n">>, [global]), outside, []),
    ?assert(length(Listed) > 300),
    Differing = [{Name, Written, Expected}
                 || {Name, Written} <- Listed,
                    Expected <- [own_plain(Name, maps:get(Name, Printed, missing))],
                    Written =/= Expected],
    ?assertEqual([], Differing).

%% The `Name.function : type` lines of the plain fenced blocks, each with its
%% type as written, a comment after `//` left out.
listed([<<"```", Language/binary>> | Lines], outside, Acc) ->
    listed(Lines, {inside, Language =:= <<>>}, Acc);
listed([<<"```", _/binary>> | Lines], {inside, _}, Acc) ->
    listed(Lines, outside, Acc);
listed([Line | Lines], {inside, true} = State, Acc) ->
    case re:run(Line, "^([A-Z]\\w*(?:\\.\\w+)*\\.(?:\\w+|[-+*/%<>]+)) : (.*?)(?: //.*)?$",
                [{capture, all_but_first, list}, unicode]) of
        {match, [Name, Type]} -> listed(Lines, State, [{Name, Type} | Acc]);
        nomatch -> listed(Lines, State, Acc)
    end;
listed([_ | Lines], State, Acc) ->
    listed(Lines, State, Acc);
listed([], _, Acc) ->
    lists:reverse(Acc).

%% A printed type as its module's section writes it, its own types plain.
own_plain(_, missing) ->
    missing;
own_plain(Name, Type) ->
    [Module | _] = string:split(Name, "."),
    re:replace(Type, "\\b" ++ Module ++ "\\.(?=[A-Z])", "", [global, {return, list}, unicode]).

%% Report §11.1, Appendix G: the interfaces of the libraries' modules, as
%% their builds under build/libs hold them, whose types Appendix G lists.
libraries() ->
    [Interface || File <- filelib:wildcard("build/libs/*/*.erc"),
                  {ok, Bytes} <- [file:read_file(File)],
                  {ok, #{interface := Interface}} <- [ern_interface:read(Bytes)]].

%% Appendix E.0 shape rule 6, docs/reviews/release.md step 5: each module's
%% documentation, read and parsed once, held to four rules, a test each: its
%% releases (since/2), a doc block on every exported declaration
%% (documented/1), every exported function called by an example
%% (coverage/2) and every name under `See also` known (see_also/2).
doc_rules_test_() ->
    Modules = modules(),
    Libraries = [hd(Namespace) || {Namespace, File, _} <- Modules,
                                  lists:prefix("src/libs/", File)],
    [{atom_to_list(hd(Namespace)),
      [{"since", fun() -> since(Namespace, File, Declarations) end},
       {"documented", fun() -> documented(Declarations) end},
       {"coverage", fun() -> coverage(Namespace, Declarations) end},
       {"see also", fun() -> see_also(Declarations, Libraries) end}]}
     || {Namespace, File, Declarations} <- Modules].

%% Appendix E.0 shape rule 6, docs/reviews/release.md step 5: the module's
%% doc block ends with `since v`, and a declaration may state its own, a
%% later one, so that one no later than its module's is refused. A
%% module, and an exported declaration, says the release that first
%% shipped it, the first tag that holds it, a declaration without a line of
%% its own saying its module's; one no tag holds says a release after the
%% last tag, its next patch, minor or major. A tag holds a declaration of
%% that kind and qualified name (held/2). A regression test (the log's
%% *The Full Review's Questions, One by One*)
since(Namespace, File, Declarations) ->
    Tags = tags(),
    ?assertNotEqual([], Tags),
    Shipped = [{Version, case shipped(Tag, File) of
                             none -> none;
                             Keys -> [held(Namespace, Key) || Key <- Keys]
                         end} || {Version, Tag} <- Tags],
    ModuleDocs = [Text || #module_doc{text = Text} <- Declarations],
    ?assertMatch([_], ModuleDocs),
    ModuleSince = since_of(hd(ModuleDocs)),
    ?assertNotEqual(none, ModuleSince),
    First = [Version || {Version, Keys} <- Shipped, Keys =/= none],
    ?assertEqual([], [{module, ModuleSince} || not is_release(ModuleSince, First, Tags)]),
    ?assertEqual([], [{declaration_key(Declaration), Since}
                      || Declaration <- Declarations,
                         export_of(Declaration) =/= none,
                         Doc <- [doc_of(Declaration)], is_binary(Doc),
                         Since <- [since_of(Doc)], Since =/= none,
                         version(Since) =< version(ModuleSince)]),
    Wrong = [{Key, Since} || Declaration <- Declarations,
                             export_of(Declaration) =:= true,
                             Key <- [held(Namespace, declaration_key(Declaration))],
                             Since <- [own_since(Declaration, ModuleSince)],
                             not is_release(Since, [Version || {Version, Keys} <- Shipped,
                                                               Keys =/= none,
                                                               lists:member(Key, Keys)],
                                            Tags)],
    ?assertEqual([], Wrong).

%% Appendix E.0 shape rule 6: a declaration says that an `Option` it
%% answers is never `None` for the arguments it names, and a cost its name
%% does not suggest. Held here are the declarations whose `None` programs
%% were found handling where their arguments ruled it out, and those whose
%% refusal is the host's raise answered, which costs as a raise does
%% (report §10). Written with the sentences
stated_test() ->
    Docs = maps:from_list(
             [{{ern_namespace:text(Namespace), atom_to_list(Name)},
               re:replace(Doc, "\\s+", " ", [global, {return, binary}])}
              || {Namespace, _, Declarations} <- modules(),
                 Declaration <- Declarations,
                 {Name, Doc} <- [named_doc(Declaration)],
                 is_binary(Doc)]),
    NeverNone = [{"List", "get"}, {"List", "last"}, {"List", "minimum"}, {"List", "maximum"},
                 {"List", "minimumBy"}, {"List", "maximumBy"}, {"Map", "get"},
                 {"Bytes", "fromList"}, {"Path", "parent"}, {"Path", "name"},
                 {"Path", "extension"}, {"Float", "sqrt"}, {"Float", "pow"},
                 {"String", "fromUtf8"}, {"String", "indexOf"}, {"Char", "fromCodePoint"},
                 {"Time", "fromCivil"}, {"Time", "weekday"}, {"Ets", "get"},
                 {"Template", "pop"}, {"OrderedSet", "minimum"}, {"OrderedSet", "maximum"},
                 {"OrderedMap", "minimum"}, {"OrderedMap", "maximum"}],
    Raising = [{"String", "toInt"}, {"String", "toIntBase"}, {"String", "toFloat"},
               {"Bytes", "fromHex"}, {"Float", "div"}, {"Json", "parse"}],
    Unstated = [{Key, Phrase}
                || {Keys, Phrase} <- [{NeverNone, <<"It is never `None` ">>},
                                      {Raising, <<"beneath a recursion whose call is not in"
                                                  " tail position, the raise costs time in"
                                                  " proportion to the depth of the recursion"
                                                  " (report §10)"/utf8>>}],
                   Key <- Keys,
                   binary:match(maps:get(Key, Docs, <<>>), Phrase) =:= nomatch],
    ?assertEqual([], Unstated).

%% A top-level function's name and doc block, none for any other declaration.
named_doc(#fn_declaration{member_of = undefined, name = Name, doc = Doc}) -> {Name, Doc};
named_doc(#foreign_fn_declaration{member_of = undefined, name = Name, doc = Doc}) -> {Name, Doc};
named_doc(_) -> {none, none}.

%% docs/reviews/release.md's *The release*, report §12.5, Appendix H: a patch release
%% adds nothing and stands on its minor's floor: where VERSION names a
%% release no tag holds yet, a patch of the last tag's minor, the library's
%% listings, the form's version and the protocol's version are the last
%% tag's. Between releases VERSION names the next minor, which `make
%% version` sets once the last release is tagged, and nothing is compared.
%% A tag's are read from its source's lines, since the code of
%% today need not read it, and today's the same way. Written after the code;
%% it compares the listings' lines and not what they mean, and a patch that
%% moves a listing's comment alone fails it
patch_floor_test() ->
    {ok, VersionText} = file:read_file("VERSION"),
    [Major, Minor, Patch] = version(VersionText),
    {[LastMajor, LastMinor, LastPatch], Tag} = lists:last(tags()),
    case {Major, Minor} =:= {LastMajor, LastMinor} andalso Patch > LastPatch of
        true ->
            Tagged = fun(Path) -> unicode:characters_to_binary(os:cmd("git show " ++ Tag
                                                                      ++ ":" ++ Path
                                                                      ++ " 2>/dev/null")) end,
            Today = fun(Path) ->
                        case file:read_file(Path) of
                            {ok, Text} -> Text;
                            {error, enoent} -> <<>>
                        end
                    end,
            ?assertEqual(patch_kept(Tagged), patch_kept(Today));
        false ->
            ok
    end.

%% What a patch keeps of a release, as Read reads each file: the listings'
%% lines, and the lines that define the form's version and the protocol's.
patch_kept(Read) ->
    Lines = fun(Path) -> binary:split(Read(Path), <<"\n">>, [global]) end,
    Defined = fun(Path, Prefix) ->
                  [Line || Line <- Lines(Path), binary:longest_common_prefix([Line, Prefix])
                                                    =:= byte_size(Prefix)]
              end,
    {listed(Lines("report/library.md"), outside, []),
     Defined("src/toolchain/checker/ern_canonical.erl", <<"-define(FORM_VERSION,">>),
     Defined("src/nodes/ern_carrier.erl", <<"-define(PROTOCOL,">>)}.

%% The repository's release tags, `v0.2.0`, oldest first, each with its
%% version.
tags() ->
    Output = os:cmd("git tag --list 'v*'"),
    lists:sort([{version(Version), Tag}
                || Tag <- string:lexemes(Output, "\n"), "v" ++ Version <- [Tag]]).

%% The exported declarations of the module at the tag, each its kind and
%% its name as the source writes them, or none where the tag has no such
%% file, at its path today or where the releases before the move held it.
%% A tag's source is read by its lines, since the parser of today need not
%% read it.
shipped(Tag, Relative) ->
    Show = fun(Path) -> os:cmd("git show " ++ Tag ++ ":" ++ Path
                               ++ " 2>/dev/null")
           end,
    case lists:dropwhile(fun(Text) -> Text =:= "" end,
                         [Show(Relative), Show(released(Relative))]) of
        [] -> none;
        [Text | _] ->
            Pattern = "^export\\s+(?:foreign\\s+|abstract\\s+)?(fn|let|type)\\s+([^\\s(:=]+)",
            Options = [global, multiline, unicode, {capture, all_but_first, list}],
            case re:run(unicode:characters_to_binary(Text), Pattern, Options) of
                {match, Keys} -> [{Kind, Name} || [Kind, Name] <- Keys];
                nomatch -> []
            end
    end.

%% Where the releases held a module that has moved since: the template
%% was examples/template.ern until it went among the programs kept for the
%% tests, and the standard library and the libraries stood at the top,
%% stdlib/ and libs/, until they went under src/ after 0.3.1.
released("test/fixtures/programs/template.ern") -> "examples/template.ern";
released("src/" ++ Relative) -> Relative;
released(Relative) -> Relative.

%% A declaration's kind and its name, a function's as its qualified name
%% has it past its module's, a member's its type's name and its own
%% (Appendix H), so that a tag holds one whatever its spelling: a tag's
%% `fn compare` in int.ern, written when a prelude type's module declared
%% its members without the type's name, is `fn Int.compare`, which the
%% module now writes (report §4.8).
held(Namespace, {"fn", Written}) ->
    {MemberOf, Name} = case string:split(Written, ".") of
                           [Plain] -> {written_member(Namespace, Plain), Plain};
                           [Type, Member] -> {list_to_atom(Type), Member}
                       end,
    Qualified = ern_canonical:qualified(Namespace, MemberOf, list_to_atom(Name)),
    {"fn", ern_namespace:text(lists:nthtail(length(Namespace), Qualified))};
held(_, Key) ->
    Key.

%% The type a plain name of a member's form is a member of in a prelude
%% type's module, as the releases before the type's name wrote them;
%% undefined for any other name.
written_member([TypeName] = Namespace, Plain) ->
    IsMember = lists:member(Plain, ["compare", "negate"])
        orelse not lists:member(hd(Plain), lists:seq($a, $z) ++ lists:seq($A, $Z) ++ "_"),
    case IsMember andalso ern_prelude:is_type_module(Namespace) of
        true -> TypeName;
        false -> undefined
    end;
written_member(_, _) ->
    undefined.

declaration_key(#fn_declaration{} = Declaration) -> {"fn", hd(declaration_names(Declaration))};
declaration_key(#foreign_fn_declaration{} = Declaration) ->
    {"fn", hd(declaration_names(Declaration))};
declaration_key(#let_declaration{} = Declaration) -> {"let", hd(declaration_names(Declaration))};
declaration_key(Declaration) -> {"type", hd(declaration_names(Declaration))}.

%% A declaration's own `since`, or its module's where it states none.
own_since(Declaration, ModuleSince) ->
    case doc_of(Declaration) of
        Doc when is_binary(Doc) ->
            case since_of(Doc) of
                none -> ModuleSince;
                Since -> Since
            end;
        _ -> ModuleSince
    end.

%% Whether a `since` names the release that first shipped what it is on,
%% the first of the versions that hold it, or, where none does, a release
%% after the last tag.
is_release(Since, [First | _], _Tags) ->
    version(Since) =:= First;
is_release(Since, [], Tags) ->
    {[Major, Minor, Patch], _} = lists:last(Tags),
    lists:member(version(Since), [[Major, Minor, Patch + 1], [Major, Minor + 1, 0],
                                  [Major + 1, 0, 0]]).

since_of(Doc) ->
    case re:run(Doc, "(?m)^since ([0-9][0-9.]*)\\s*$", [{capture, all_but_first, binary}]) of
        {match, [Since]} -> Since;
        nomatch -> none
    end.

version(Text) ->
    Trimmed = string:trim(unicode:characters_to_list(Text)),
    [list_to_integer(Part) || Part <- string:split(Trimmed, ".", all)].

%% Appendix E.0 shape rule 6: every exported declaration has a doc block
documented(Declarations) ->
    ?assertEqual([], [declaration_names(Declaration) || Declaration <- Declarations,
                                                        export_of(Declaration) =:= true,
                                                        doc_of(Declaration) =:= undefined]).

%% Appendix E.0 shape rule 6: a module's page holds examples, and every
%% exported function is called by one, the module's or its own; a member,
%% `fn Int.compare`, which an operator, prefix `-` or `compare` reaches and
%% no example names (report §4.5, §4.8), is not looked for
coverage(Namespace, Declarations) ->
    Examples = iolist_to_binary([Block || Doc <- docs(Declarations), Block <- fences(Doc)]),
    ?assertNotEqual(<<>>, Examples),
    Prefix = ern_namespace:text(Namespace),
    Fns = [atom_to_list(Name) || #fn_declaration{export = true, member_of = undefined,
                                                 name = Name} <- Declarations]
        ++ [atom_to_list(Name) || #foreign_fn_declaration{export = true, member_of = undefined,
                                                          name = Name} <- Declarations],
    %% a module exports something: `Test`, Appendix E.24, declares types alone
    Types = [Name || #type_declaration{export = true, name = Name} <- Declarations],
    ?assertNotEqual([], Fns ++ Types),
    ?assertEqual([], uncalled([[Prefix, ".", Function] || Function <- Fns], Examples)).

%% Appendix E.0 shape rule 6: every backticked name under `See also` is a
%% declaration of the module, a prelude or standard library namespace or
%% value, a prelude type, or a library's namespace (Appendix G), one of
%% Libraries, which stands on every job's load path
see_also(Declarations, Libraries) ->
    Known = lists:append([declaration_names(Declaration) || Declaration <- Declarations])
        ++ [atom_to_list(hd(QualifiedName)) || {QualifiedName, _, _, _} <- ern_prelude:values(),
                                               length(QualifiedName) > 1]
        ++ [atom_to_list(hd(Interface#interface.namespace))
            || Interface <- ern_prelude:stdlib_interfaces()]
        ++ [atom_to_list(Name) || {Name, _, _} <- ern_prelude:builtin_types()]
        ++ [ern_namespace:text(QualifiedName) || {QualifiedName, _, _, _} <- ern_prelude:values()]
        ++ [ern_namespace:text(QualifiedName) || Interface <- ern_prelude:stdlib_interfaces(),
                                        QualifiedName <- maps:keys(Interface#interface.values)]
        ++ [ern_namespace:text(QualifiedName) || Interface <- ern_prelude:stdlib_interfaces(),
                                        QualifiedName <- maps:keys(Interface#interface.types)]
        ++ [atom_to_list(Library) || Library <- Libraries],
    Named = [Name || Doc <- docs(Declarations),
                     {match, Sections}
                         <- [re:run(Doc, "#+ See also\\n\\n(.*?)(?=\\n#|$)",
                                    [global, dotall, {capture, all_but_first, list}])],
                     [Section] <- Sections,
                     {match, Matches} <- [re:run(Section, "`([^`]+)`",
                                                 [global, {capture, all_but_first, list}])],
                     [Name] <- Matches],
    ?assertEqual([], [Name || Name <- Named, not lists:member(Name, Known)]).

declaration_names(#type_declaration{name = Name}) -> [atom_to_list(Name)];
declaration_names(#abstract_declaration{declaration = #type_declaration{name = Name}}) ->
    [atom_to_list(Name)];
declaration_names(#fn_declaration{member_of = MemberOf, name = Name}) ->
    [local_name(MemberOf, Name)];
declaration_names(#let_declaration{name = Name}) -> [atom_to_list(Name)];
declaration_names(#foreign_fn_declaration{member_of = MemberOf, name = Name}) ->
    [local_name(MemberOf, Name)];
declaration_names(#foreign_type_declaration{name = Name}) -> [atom_to_list(Name)];
declaration_names(_) -> [].

local_name(undefined, Name) -> atom_to_list(Name);
local_name(MemberOf, Name) -> atom_to_list(MemberOf) ++ "." ++ atom_to_list(Name).

%% Whether a top-level declaration is exported; none for anything else.
export_of(#type_declaration{export = Export}) -> Export;
export_of(#abstract_declaration{export = Export}) -> Export;
export_of(#fn_declaration{export = Export}) -> Export;
export_of(#let_declaration{export = Export}) -> Export;
export_of(#foreign_type_declaration{export = Export}) -> Export;
export_of(#foreign_fn_declaration{export = Export}) -> Export;
export_of(_) -> none.

%% A node's doc block: undefined for a declaration without one, which
%% documented/1 looks for, and none for a node that carries no doc.
doc_of(#module_doc{text = Doc}) -> Doc;
doc_of(#type_declaration{doc = Doc}) -> Doc;
doc_of(#abstract_declaration{doc = Doc}) -> Doc;
doc_of(#fn_declaration{doc = Doc}) -> Doc;
doc_of(#let_declaration{doc = Doc}) -> Doc;
doc_of(#foreign_type_declaration{doc = Doc}) -> Doc;
doc_of(#foreign_fn_declaration{doc = Doc}) -> Doc;
doc_of(#constructor{doc = Doc}) -> Doc;
doc_of(#field{doc = Doc}) -> Doc;
doc_of(_) -> none.

%% Every doc text in an AST.
docs(Node) when is_tuple(Node) ->
    Own = case doc_of(Node) of
              Doc when is_binary(Doc) -> [Doc];
              _ -> []
          end,
    Own ++ docs(tuple_to_list(Node));
docs(Nodes) when is_list(Nodes) ->
    lists:append([docs(Child) || Child <- Nodes]);
docs(_) ->
    [].

fences(Doc) ->
    case re:run(Doc, "```ernest\\n(.*?)\\n```",
                [global, dotall, {capture, all_but_first, binary}]) of
        {match, Matches} -> [Block || [Block] <- Matches];
        nomatch -> []
    end.

%% Appendix E, report §4.9, §11.1: every value a compiled standard library interface
%% declares is exported by its module with the arity of its type and its
%% requirement (report §4.9), and the site of a caller-sited one (report
%% §6.9, Appendix E.21), as the function of the number the interface gives
%% it (report §11.1)
stdlib_targets_test() ->
    Missing = [{QualifiedName, Arity}
               || #interface{namespace = Namespace, values = Values,
                             back_end = BackEnd} <- ern_prelude:stdlib_interfaces(),
                  {QualifiedName, Scheme} <- maps:to_list(Values),
                  Arity <- [arity(Scheme) + ern_emitter:site_arity(QualifiedName)],
                  ErlangModule <- [ern_namespace:erlang_module(Namespace)],
                  Position <- [(maps:get(QualifiedName, BackEnd, #back_end{}))#back_end.position],
                  ern_code:ensure_loaded(ErlangModule) =/= {module, ErlangModule}
                      orelse Position =:= undefined
                      orelse not erlang:function_exported(
                                   ErlangModule, ern_emitter:function_name(Position), Arity)],
    ?assertEqual([], Missing),
    ?assertNotEqual([], ern_prelude:stdlib_interfaces()).

%% Report §4.9: a function's arity, and a parameter for each member its
%% requirement names.
arity(#scheme{type = {tfn, Params, _, _}, requirement = Requirement}) ->
    length(Params) + length(Requirement);
arity(_) -> 0.
