%% Report §11.2, Appendix E.0 shape rule 6: the doc examples of a compiled
%% module as the cases `ern test` runs after its tests, each compiled in a
%% module of its own that uses the documented one, a private declaration's
%% inside the documented one, and each run as a program of its own in a
%% directory of its own.
-module(ern_examples).

-export([cases/5, in_directory/3, unload/1, laid_out/3]).

-export_type([example/0, load/0]).

-include_lib("shared/include/ern_diagnostic.hrl").
-include_lib("checker/include/ern_types.hrl").
-include_lib("parser/include/ern_fence.hrl").
-include_lib("builder/include/ern_build.hrl").
-include_lib("parser/include/ern_ast.hrl").

%% Report §11.2: the functions an example is compiled into, named as no
%% program names one (toolchain_named/1).
-define(EXAMPLE, '$example').
-define(SHOWN, '$shown').

%% Report §11.2: the module an example is compiled in: its namespace,
%% whether it is the documented module, `inside`, or one of its own,
%% `outside`, the text before the example's, the checker's environment
%% seeded with the interfaces it is checked against beside those of the
%% modules it names (compiled/6), the build it is compiled with, its unit
%% the namespace's own outside and one of a fresh name inside
%% (example_module/6, unit_built/3), the units the example's program initializes
%% beside its own and those of the modules it names, as the run loaded
%% them, the top first (§8.5), and the modules the load of a module it
%% names waits on: inside the documented module, that module, so that a
%% module that uses it is a cycle (§4.1); and outside it, the documented
%% module's interface, whose names the example writes as a caller does
%% (qualifying/2), none inside.
-record(example_module, {namespace, where, before = <<>>, env, build, uses, waiting = [],
                         documented = none}).

%% Report §11.2: a doc example found: its case's name, where it is
%% compiled, `inside` the documented module or `outside` it, its block's
%% text, and the lines of the source its lines stand on, from its first,
%% or none.
-record(found_example, {name, where, block, source_lines}).

%% Report §11.2: what names the frames of an example's trace: its case's
%% name, its module's namespace, the lines of the module's text before the
%% example's, and the lines of the source its lines stand on, from its
%% first, or none (frames/2).
-record(framing, {name, namespace, before_lines, source_lines}).

%% Report §11.2: where an example's body begins, the line and the column of
%% its first token in the example, and the columns the head of `docExample`
%% takes before it there (laid_out/3).
-record(seam, {line, column, width}).

%% Report §11.2: an example's case, the units its program initializes and
%% what names the frames of its fault's trace.
-type example() :: #example{}.

%% Report §11.2: the run's load of a module an example names, with those
%% it uses, given the modules its load waits on, the units loaded, the top
%% first, and what the run holds, which it answers with the units it loaded
%% before them and what the run holds then; it throws the run's refusal,
%% `{cli_error, Refusal}`, where the run would refuse the module (ern_cli).
-type load() :: fun(([atom()], [[atom()]], [module()], held()) -> {[module()], held()}).

%% What the run holds, which only its load reads (ern_cli).
-type held() :: term().

%% The doc examples of the module Namespace, which the run has loaded with
%% the modules it uses, Loaded, its own first: each a case as a test is,
%% `{'Case', Name, Run}`, its run answering `'Passed'`, `{'Failed', Text}`,
%% `'Compiled'` or `'Refused'`, with the units its program initializes
%% (report §8.5), the top first: its own, those of the modules it names and those it
%% uses, the documented module's among them or, inside it, the example's
%% unit in its place, so that each is initialized once; none for an
%% example that does not run. Beside them the units their compiling loaded,
%% which unload/1 takes out once they have run, and what the run holds once
%% their loads have loaded what they name, from Held.
%%
%% Report §11.2: an example is named by the declaration it documents and
%% its number among that declaration's, `List.take example 2`, a member's
%% by its heading, `List(a) <> List(a) example 1`, the module's own as
%% `module List example 1` (documented/2); the fenced
%% `ernest` blocks of a type's constructors and fields are the type's,
%% after its own.
%%
%% A module an example names is found on LoadPath, the documented module's
%% root first, and loaded by Load, as the run loads a module the documented
%% one uses (report §11.1). The module's documentation, and the hash of the
%% source it was compiled from, are read from its unit as the run loaded it
%% (ern_code:documented/1), as its examples are checked against its
%% interface as loaded and run on its code as loaded, and never from its
%% `.erc`, which a build may have written again since.
%%
%% The source of the module is read once: a private declaration's example
%% is compiled inside it, and every example's frames name the line of the
%% source that holds it (frames/2). Report §11.2: a module whose source has
%% changed since it was compiled, or is gone, is refused before anything
%% runs, the refusal thrown as the run's, `{cli_error, Refusal}`. Each file
%% is read as every file a job reads is (report §11).
-spec cases([atom()], [module()], ern_build:load_path(), load(), held()) ->
          {[example()], [module()], held()}.
cases(Namespace, [ErlangModule | _] = Loaded, LoadPath, Load, Held) ->
    Erc = code:which(ErlangModule),
    {ok, Documented} = ern_code:documented(ErlangModule),
    Declarations = documented(Namespace, Documented),
    Source = module_source(Namespace, Erc, Documented),
    Examples = [#found_example{name = iolist_to_binary([Declaration, " example ",
                                                        integer_to_list(Number)]),
                               where = Where, block = Block, source_lines = SourceLines}
                || {Declaration, Docs} <- lined(Declarations, Source),
                   {Number, {Where, Block, SourceLines}}
                       <- lists:enumerate([{Where, Block, example_lines(DocLines, Offset)}
                                           || {Where, Doc, DocLines} <- Docs,
                                              {Offset, Block} <- fences(Doc)])],
    {Compiled, Held1} = compiled(Examples, Namespace, Source, Loaded, LoadPath, {Load, Held}),
    {[Example || {Example, _} <- Compiled], [Unit || {_, Unit} <- Compiled, Unit =/= none],
     Held1}.

%% Each example compiled, with the unit its compiling loaded, or none, and
%% beside them what the run holds once Load has loaded what they name, from
%% Held; the interfaces of the loaded units are taken only where there is
%% one.
%%
%% Report §11.2: the checker's environment is seeded once for the module's
%% examples, as the shell keeps one between its inputs: with the interfaces
%% of the modules it uses, which an example inside it is checked against,
%% and with the module's own added last, which one outside it is checked
%% against, beside that interface, which its help reads (qualifying/2).
%% Each example's check adds to it only the interfaces of the modules it
%% names beyond them (checked/4), so that each sees what it would see
%% seeded alone, and its check is its own.
compiled([], _Namespace, _Source, _Loaded, _LoadPath, {_Load, Held}) ->
    {[], Held};
compiled(Examples, Namespace, Source, [Unit | Used] = Loaded, LoadPath, {Load, Held}) ->
    UsedEnv = ern_typecheck:seeded(interfaces(Used), ern_typecheck:held_prelude_env()),
    Own = interfaces([Unit]),
    Seeds = {UsedEnv, ern_typecheck:seeded(Own, UsedEnv),
             lists:keyfind(Namespace, #interface.namespace, Own)},
    Naming = {ern_build:compiled_dependencies(LoadPath), Load, LoadPath},
    lists:mapfoldl(fun({Index, #found_example{name = Name, where = Where, block = Block,
                                              source_lines = SourceLines}}, HeldAcc) ->
                           example(Name, Block, SourceLines,
                                   example_module(Where, Index, Namespace, Seeds, Source,
                                                  Loaded),
                                   Naming, HeldAcc)
                   end, Held, lists:enumerate(Examples)).

%% The interfaces of loaded units, those they use before them, each as its
%% load read it from the `.erc` the unit was loaded from (report §11.1,
%% ern_code:chunk/1).
interfaces(Units) ->
    [Interface || Unit <- lists:reverse(Units),
                  {ok, #{interface := Interface}} <- [ern_code:chunk(Unit)]].

%% Report §11.2: an example run by Run, its program, in an empty directory
%% of its own, made for it under the host's directory for temporary files,
%% `TMPDIR` or `/tmp`, and removed after it, whether it passed, failed or
%% faulted. The host's working directory is the node's and not a
%% process's, so it is the example's directory while its program runs,
%% where the program's start initializes the modules it uses and
%% `Os.workingDirectory` names it (Appendix E.23), and the run's again
%% after it. Where the run's directory cannot be read, or the example's
%% cannot be made, the case fails with the reason, and its program
%% initializes nothing; a directory the example left that cannot be removed
%% is said on ErrorDevice, the job's standard error, as the job says its
%% own lines, since the example's launch has ended then.
-spec in_directory(example(), fun((example()) -> Outcome), io:device()) -> Outcome.
in_directory(#example{test_case = {'Case', Name, _}} = Example, Run, ErrorDevice) ->
    %% an empty `TMPDIR` is none, as mktemp(1) takes it
    Base = case os:getenv("TMPDIR", "") of
               "" -> "/tmp";
               Given -> Given
           end,
    case file:get_cwd() of
        {ok, Working} ->
            case made_directory(Base) of
                {ok, Dir} ->
                    ok = file:set_cwd(Dir),
                    try
                        Run(Example)
                    after
                        ok = file:set_cwd(Working),
                        remove(Name, Dir, ErrorDevice)
                    end;
                {error, Why} ->
                    Run(failed(Name, ["its directory cannot be made under ",
                                      ern_job:control_free(Base), ": ", Why]))
            end;
        {error, Error} ->
            Run(failed(Name, ["the working directory cannot be read: ",
                              file:format_error(Error)]))
    end.

%% An example that fails with Text, its program initializing nothing.
failed(Name, Text) ->
    unrun(Name, {'Failed', unicode:characters_to_binary(Text)}).

%% A directory of a name no other holds, made under Base, which others
%% share, its owner's alone before the example writes in it, as the
%% configuration directory is made (ern_job:make_private_dir/1); or why
%% it cannot be made.
made_directory(Base) ->
    Dir = filename:join(Base, "ern_example_" ++ os:getpid() ++ "_"
                              ++ integer_to_list(erlang:unique_integer([positive]))),
    case ern_job:make_private_dir(Dir) of
        ok -> {ok, Dir};
        exists -> made_directory(Base);
        {error, _} = Error -> Error
    end.

remove(Name, Dir, ErrorDevice) ->
    case file:del_dir_r(Dir) of
        ok ->
            ok;
        {error, Error} ->
            io:put_chars(ErrorDevice,
                         unicode:characters_to_binary(
                           ["ern test: the directory of ", ern_show:controls(Name, line), ", ",
                            ern_job:control_free(Dir), ", cannot be removed: ",
                            file:format_error(Error), "\n"]))
    end.

%% The units the examples' compiling loaded, the values their bindings
%% stored gone (report §8.5), deleted, out of the code table, and purged, as
%% the shell takes out a module of its own (ern_shell).
-spec unload([module()]) -> ok.
unload(Units) ->
    lists:foreach(fun(Unit) ->
                      lists:foreach(fun persistent_term:erase/1, ern_code:binding_keys(Unit)),
                      code:delete(Unit),
                      ern_code:unloaded(Unit),
                      code:purge(Unit)
                  end, Units).

%% Each declaration the module's documentation holds, as the program names
%% it, with its doc blocks, the module's own first, in the order the module
%% writes them (report §11.1, §11.4), each with where its examples are
%% compiled: outside the module, or inside it for what the module keeps
%% private, a declaration or an abstract type's constructors (report
%% §11.2, §4.4). Report §11.2: the module's own is named `module` and the
%% module's name, `module Shapes.Circle`, so that its examples' cases are
%% not named as those of the type of its name that the module above it
%% declares, `Shapes.Circle`; a member by its heading (§11.4), `List(a) <>
%% List(a)`, which its documentation holds (ern_docs:member_heading/3).
documented(Namespace, Beam) ->
    Module = ern_namespace:text(Namespace),
    case ern_docs:read(Beam) of
        {ok, {docs_v1, _, _, _, ModuleDoc, _, Entries}} ->
            [{["module ", Module], [{outside, Doc} || Doc <- texts([ModuleDoc])]}
             | [{entry_name(Module, Name, Meta),
                 [{where(Meta), Text} || Text <- texts([Doc])] ++ item_docs(Meta)}
                || {{_Kind, Name, _Arity}, _, _, Doc, Meta} <- Entries]];
        {error, _} ->
            []
    end.

entry_name(_Module, _Name, #{member := #{heading := Heading}}) -> Heading;
entry_name(Module, Name, _Meta) -> [Module, ".", atom_to_binary(Name)].

where(#{private := true}) -> inside;
where(_) -> outside.

%% The documented declarations, Declarations, with the lines in the
%% module's source, Source, that each doc block's lines stand on, as the
%% source's doc blocks give them, in the order both write them; a blank
%% line or a comment among a block's lines stands on none (report §2.2).
lined(Declarations, {source, Source, _}) ->
    {ok, Tokens} = ern_lexer:tokenize(Source),
    Blocks = [{[Line || {Line, _, _} <- DocTokens], ern_lexer:doc_text(DocTokens)}
              || {Kind, _, DocTokens} <- Tokens, Kind =:= doc orelse Kind =:= module_doc],
    {Lined, _} = lists:mapfoldl(fun({Declaration, Docs}, Left) ->
                                     {Own, Rest} = lists:mapfoldl(fun doc_lines/2, Left, Docs),
                                     {{Declaration, Own}, Rest}
                                 end, Blocks, Declarations),
    Lined.

%% A doc block with the lines its lines stand on, the first of the
%% source's doc blocks left, Left, that holds its text, and those after
%% that one.
doc_lines({Where, Doc}, [{Lines, Doc} | Rest]) -> {{Where, Doc, Lines}, Rest};
doc_lines(Documented, [_ | Rest]) -> doc_lines(Documented, Rest);
doc_lines({Where, Doc}, []) -> {{Where, Doc, none}, []}.

%% The lines of the source an example's lines stand on, from its first,
%% Offset lines into a doc block whose lines stand on DocLines, or none;
%% none too where its fence opens on the block's last line, and no line
%% of the block holds the example.
example_lines(none, _Offset) -> none;
example_lines(DocLines, Offset) ->
    case lists:nthtail(Offset, DocLines) of
        [] -> none;
        SourceLines -> SourceLines
    end.

%% Report §11.2: the source of the module, Namespace, that its `.erc`, Erc,
%% was compiled from, as its unit as loaded, Documented, records it, and
%% whether it is the standard library's own; refused where no source holds
%% the module as it was compiled: gone, or changed since, which the unit's
%% hash of it tells, in the texts every job gives them
%% (ern_build:changed_since/3). A source that reaches what is no regular
%% file is not opened (§11.1), and is gone as a build finds it gone
%% (ern_build:gone/3).
module_source(Namespace, Erc, Documented) ->
    {ok, #{source_path := SourcePath, source_hash := Hash}} = ern_interface:read(Documented),
    BuildRoot = ern_job:root_of(Erc, Namespace),
    File = filename:join(BuildRoot, unicode:characters_to_list(SourcePath)),
    case ern_job:regular_bytes(File) of
        {ok, Source} ->
            case crypto:hash(sha256, Source) of
                Hash ->
                    {source, Source,
                     ern_build:is_stdlib_root(ern_job:root_of(File, Namespace))};
                _ ->
                    throw({cli_error, ern_build:changed_since(Erc, File, Namespace)})
            end;
        {error, _} ->
            throw({cli_error, ern_build:gone_since(Erc, File)})
    end.

%% Report §11.2: the module an example is compiled in. An exported
%% declaration's, and the module's own, is a module of its own,
%% `$Example3`, which uses the documented one, and whose program
%% initializes every module the run loaded; a private declaration's is the
%% module, its source with the example after it, under its namespace and
%% in a unit of its own, `ern@main$2`, so that the module's unit, which the
%% tests ran, is as it was, and whose program initializes that unit in the
%% module's place, so that the module's bindings are evaluated once in it
%% (§8.5), and a module it names that uses the module is a cycle (§4.1).
%% Each program initializes the modules its example names too. Seeds are
%% what compiled/6 seeded: the environment inside the module, the one
%% outside it, and the module's interface, false where its unit has none.
example_module(outside, Index, _Namespace, {_UsedEnv, OwnEnv, Interface}, _Source, Loaded) ->
    #example_module{namespace = [list_to_atom("$Example" ++ integer_to_list(Index))],
                    where = outside, env = OwnEnv, build = #{source_hash => <<>>, deps => []},
                    uses = Loaded, documented = Interface};
example_module(inside, _Index, Namespace, {UsedEnv, _OwnEnv, _Interface},
               {source, Source, Standard}, [_Documented | Used]) ->
    #example_module{namespace = Namespace, where = inside, before = <<Source/binary, "\n">>,
                    env = UsedEnv,
                    build = #{source_hash => <<>>, deps => [], standard => Standard},
                    uses = Used, waiting = [Namespace]}.

texts(Docs) ->
    [Text || #{<<"en">> := Text} <- Docs].

%% A type's constructors' and their fields' doc blocks, in declared order,
%% each with where its examples are compiled: inside the module where the
%% type is private or the constructor is, as an abstract type's is.
item_docs(#{items := Items} = Meta) ->
    lists:append([[{Where, Doc} || is_binary(Doc)]
                  ++ [{Where, FieldDoc} || #{doc := FieldDoc} <- Fields, is_binary(FieldDoc)]
                  || #{doc := Doc, fields := Fields} = Item <- Items,
                     Where <- [item_where(Meta, Item)]]);
item_docs(_) ->
    [].

item_where(Meta, Item) ->
    case {where(Meta), where(Item)} of
        {outside, outside} -> outside;
        _ -> inside
    end.

%% Report §2.2, §11.2: a doc block's fenced `ernest` blocks, its examples,
%% as CommonMark finds them (ern_parser:fenced/1), each with the number of
%% the doc block's lines before its content.
fences(Doc) ->
    Parts = ern_parser:fenced(binary:split(Doc, <<"\n">>, [global])),
    {Blocks, _} = lists:mapfoldl(fun(Part, Offset) -> {{Offset, Part}, Offset + taken(Part)} end,
                                 0, Parts),
    [{Offset + 1, iolist_to_binary(lists:join(<<"\n">>, Content))}
     || {Offset, #fence{language = <<"ernest">>, content = Content}} <- Blocks].

%% The lines a part of a doc block takes, a fenced block's or a line's.
taken(#fence{lines = Lines, closing = Closing}) ->
    1 + length(Lines) + length([Closing || Closing =/= none]);
taken(_Line) ->
    1.

%% One example, its case and the units its program initializes, and the
%% unit its compiling loaded, or none, compiled in its module, the modules
%% it names found and loaded by Naming, the finding on the load path, the
%% run's load and the load path its names resolve on (named/4, checked/4),
%% beside what the run holds then, from Held; SourceLines are the lines of
%% the module's source its lines stand on, from its first, or none.
%%
%% Report §11.2, Appendix E.0 shape rule 6: an example that does not
%% compile fails with the first of its errors (diagnosed/3), or with the
%% refusal of a module it names that the run would refuse; one whose last
%% line is `// => v`, standing alone, runs, and fails where `Io.show` of
%% its value is not `v`; one whose last line is `// refused: c`, standing
%% alone, is `refused` where its first error has the error code `c`, and
%% fails otherwise, and before it is compiled where `c` is no error code
%% (promised/1); any other is `compiled` where it compiles. Neither of the
%% last two runs anything (laid_out/3).
%%
%% Report §11.2: an example whose declarations or body are refused, read
%% alone, fails with that refusal, placed in the example's own lines.
example(Name, Block, SourceLines,
        #example_module{namespace = Namespace, before = Before} = Module, Naming, Held) ->
    {Laid, Last} = laid_out(Namespace, Before, Block),
    case {promised(Last), Laid} of
        {{unknown, Failure}, _} ->
            {{failed(Name, Failure), none}, Held};
        {Promised, {error, Diagnostic}} ->
            {concluded(Name, {error, [Diagnostic]}, Promised, {none, 0, SourceLines}, Module),
             Held};
        {Promised, {Text, Seam}} ->
            {Checked, Held1} = checked(iolist_to_binary(Text), Module, Naming, Held),
            {concluded(Name, Checked, Promised, {Seam, lines(Before), SourceLines}, Module),
             Held1}
    end.

%% Report §11.2, §11.5: what an example's last line, Last, promises, its
%% value, the refusal of an error code of Appendix I, or none; or the
%% failure of an error code the appendix does not list, which names the
%% nearest code by the measure for a near name (ern_typecheck:nearest/2)
%% where one is near.
promised({refused, Written}) ->
    ErrorCodes = ern_error_code:all(),
    case [ErrorCode || ErrorCode <- ErrorCodes, atom_to_binary(ErrorCode) =:= Written] of
        [ErrorCode] ->
            {refusal, ErrorCode};
        [] ->
            Nearest = case ern_typecheck:nearest(Written, ErrorCodes) of
                          none -> [];
                          Near -> ["; the nearest is ", atom_to_list(Near)]
                      end,
            {unknown, [Written, " is no error code" | Nearest]}
    end;
promised(Last) ->
    Last.

%% An example's case and the unit its compiling loaded, or none, from what
%% its check came to, Checked, and what its last line promised, Promised;
%% Origin is the example's seam, or none where its text was its own, the
%% lines of the text before the example's, and the lines of the source its
%% lines stand on, or none (placed/4).
concluded(Name, {error, [#diagnostic{code = ErrorCode} | _]}, {refusal, ErrorCode}, _Origin,
          _Module) ->
    {unrun(Name, 'Refused'), none};
concluded(Name, {error, [Diagnostic | _]}, {refusal, ErrorCode}, Origin, Module) ->
    {failed(Name, ["expected the refusal ", atom_to_list(ErrorCode), ", got "
                   | diagnosed(Diagnostic, Origin, Module)]),
     none};
concluded(Name, {error, [Diagnostic | _]}, _Promised, Origin, Module) ->
    {failed(Name, diagnosed(Diagnostic, Origin, Module)), none};
concluded(Name, {refused, Refusal}, _Promised, _Origin, _Module) ->
    {failed(Name, Refusal), none};
concluded(Name, {ok, _, _, _, _}, {refusal, ErrorCode}, _Origin, _Module) ->
    {failed(Name, ["expected the refusal ", atom_to_list(ErrorCode), ", and it compiled"]),
     none};
concluded(Name, {ok, _, _, _, _}, none, _Origin, _Module) ->
    {unrun(Name, 'Compiled'), none};
concluded(Name, {ok, Typed, Interface, Env, Uses}, {value, Expected}, {_Seam, _, SourceLines},
       #example_module{namespace = Namespace, where = Where, before = Before, build = Build}) ->
    case unit_built(Namespace, Where, Build) of
        {ok, Built} ->
            {Case, Loaded} = loaded(Name, Namespace, Typed, Interface, Env, Built, Expected),
            Named = #framing{name = Name, namespace = Namespace, before_lines = lines(Before),
                             source_lines = SourceLines},
            {#example{test_case = Case, initialized = [Loaded | Uses],
                      frames = fun(Trace) -> frames(Trace, Named) end},
             Loaded};
        {error, Refusal} ->
            {failed(Name, Refusal), none}
    end.

%% An example that runs nothing, its case answering Outcome, its program
%% initializing nothing.
unrun(Name, Outcome) ->
    #example{test_case = {'Case', Name, fun() -> Outcome end}, frames = fun(Trace) -> Trace end}.

%% Report §11.2, §11.5: an error of an example as its case's line writes
%% it: where it stands in the example (placed/4), its error code, its
%% message (example_message/2) and the help of an example, if it has one
%% (example_help/2).
diagnosed(#diagnostic{code = ErrorCode} = Diagnostic, {Seam, BeforeLines, SourceLines},
          Module) ->
    [placed(Diagnostic, Seam, BeforeLines, SourceLines), "[", atom_to_list(ErrorCode), "] ",
     example_message(Diagnostic, Module) | example_help(Diagnostic, Module)].

%% Report §11.2: an example compiled inside its module has the module's
%% `use`s, so a `use` it writes anywhere, which the parser refuses as one
%% after the module's first declaration, is refused in words of its own.
example_message(#diagnostic{misplaced_use = true}, #example_module{where = inside}) ->
    "a `use` stands in no example of a private declaration";
example_message(#diagnostic{message = Message}, _Module) ->
    Message.

%% Report §11.2, §4.2: the case's line writes a diagnostic's help, where
%% it has one: for a `use` in an example compiled inside its module, the
%% help that says it has the module's in place of the parser's; and in an
%% example outside it, for an unknown name the documented module exports,
%% the help that qualifies it in place of any other (qualifying/2).
example_help(#diagnostic{misplaced_use = true}, #example_module{where = inside}) ->
    ["; an example of a private declaration has its module's `use`s"];
example_help(#diagnostic{help = Help} = Diagnostic, Module) ->
    case {qualifying(Diagnostic, Module), Help} of
        {[], undefined} -> [];
        {[], _} -> ["; ", Help];
        {Qualifying, _} -> Qualifying
    end.

%% Report §11.2: where a diagnostic stands in its example, `2:14: `, the
%% line of the module's source that holds it, counted as a frame's line is
%% (source_line/3), and its column in the example's own line (own_column/3).
%% A diagnostic with no place, one in the module's text before the
%% example's, BeforeLines lines, and one of an example whose first line has
%% no line of the source, SourceLines none, are written without it, as a
%% frame there names the case alone.
placed(#diagnostic{span = {Line, Column, _}}, Seam, BeforeLines, SourceLines)
  when Line > BeforeLines, SourceLines =/= none ->
    [integer_to_list(source_line(Line, BeforeLines, SourceLines)), ":",
     integer_to_list(own_column(Line - BeforeLines, Column, Seam)), ": "];
placed(_Diagnostic, _Seam, _BeforeLines, _SourceLines) ->
    [].

%% Report §11.2: the column Column of the example's line Line as the
%% example has it: on the line of its seam, from its body's first token on,
%% the columns of `docExample`'s head taken off, and a place in the head
%% the body's first token's; elsewhere, or where the text was the example's
%% own, Seam none, as it is.
own_column(Line, Column, #seam{line = Line, column = SeamColumn, width = Width})
  when Column >= SeamColumn ->
    max(Column - Width, SeamColumn);
own_column(_Line, Column, _Seam) ->
    Column.

%% Report §11.2, §11.5: an example of an exported declaration, or of the
%% module, stands outside the documented module and names its declarations
%% as a caller does, qualified, so an unknown name that the module exports
%% is given the help that writes it so after the message, as `Checks.add`;
%% none for any other failure.
qualifying(#diagnostic{unknown_name = Unknown},
           #example_module{documented = #interface{namespace = Namespace, values = Values}})
  when is_atom(Unknown), Unknown =/= undefined ->
    case is_map_key(Namespace ++ [Unknown], Values) of
        true -> ["; write `", ern_namespace:text(Namespace ++ [Unknown]), "`"];
        false -> []
    end;
qualifying(_Diagnostic, _Module) ->
    [].

%% How many lines a text takes before what follows it, which begins on the
%% line after its last line feed.
lines(Text) ->
    length(binary:matches(Text, <<"\n">>)).

%% Report §11.2, Appendix E.21: the trace of an example's fault with its
%% frames named as its case is. A frame of the example's own code, which
%% its module, of the namespace Namespace, holds past the lines BeforeLines
%% counts, names the case and the line of the module's source that holds
%% it, `Adds.f example 1:12`, the example's lines standing in its module
%% as they stand in its doc block (laid_out/3), or the case alone where
%% SourceLines, the lines its lines stand on, are none. Every other frame
%% is as the runtime wrote it, the module's own beside a private
%% declaration's example among them; `docShown` leaves none, since it calls
%% the example last.
frames(Trace, #framing{namespace = Namespace} = Named) ->
    Prefix = unicode:characters_to_binary([ern_namespace:text(Namespace), "."]),
    iolist_to_binary([[framed(Line, Prefix, Named), "\n"]
                      || Line <- binary:split(Trace, <<"\n">>, [global, trim_all])]).

%% A frame as the runtime wrote it, `Name:Line` or `Name` (§6.9), as an
%% example's trace writes it.
framed(Line, Prefix, Named) ->
    case string:prefix(Line, Prefix) of
        nomatch ->
            Line;
        Rest ->
            case string:split(Rest, ":", trailing) of
                [_, Number] -> framed_at(Line, binary_to_integer(Number), Named);
                [_] -> Line
            end
    end.

%% A frame of the example's module at the line Number: the case's where
%% the line is past the BeforeLines lines before the example's, at the line
%% of the source that holds it.
framed_at(Line, Number, #framing{before_lines = BeforeLines}) when Number =< BeforeLines ->
    Line;
framed_at(_Line, _Number, #framing{name = Name, source_lines = none}) ->
    Name;
framed_at(_Line, Number,
          #framing{name = Name, before_lines = BeforeLines, source_lines = SourceLines}) ->
    ern_namespace:site_text([Name], source_line(Number, BeforeLines, SourceLines)).

%% Report §11.2: the line of the module's source that holds the line Number
%% of an example's module, past the BeforeLines lines before the example's,
%% the example's lines standing on the source's SourceLines, and a line
%% after them as far past the last.
source_line(Number, BeforeLines, SourceLines) ->
    Index = Number - BeforeLines,
    case Index =< length(SourceLines) of
        true -> lists:nth(Index, SourceLines);
        false -> lists:last(SourceLines) + Index - length(SourceLines)
    end.

%% Report §11.2, Appendix E.0 shape rule 6: the text of the module, of the
%% namespace Namespace, that an example, Block, is compiled in, after
%% Before, with its seam, or the refusal of its declarations or body; and
%% beside it what the example's last line promises (split_result/1). The
%% parser reads the example's `use`s and declarations, and where its body
%% begins, by its tokens alone (ern_parser:example_parts/1). The body is
%% the body of `docExample`, whose head stands on the body's first line,
%% before its first token and after a space, so that it joins no token
%% before it, and so that each line of the example stands on the line
%% after Before's that is its line in the doc block, and a diagnostic and
%% a trace name the example's line (placed/4, frames/2).
%%
%% An example with a value runs: `docExample` gives its value to `Io.show`
%% as the module writes it (shown/1), so that the example's last call
%% leaves its frame, and `docShown` calls it. One without a value, a
%% refused one among them, is called by nothing. Neither function is
%% annotated, so `docShown` receives what the example receives, and the
%% case's process, spawned as a test's is (ern_cli:run_test/3), has that
%% mailbox type, an open one being Never.
-spec laid_out([atom()], binary(), binary()) ->
          {{iodata(), #seam{}} | {error, #diagnostic{}},
           {value, binary()} | {refused, binary()} | none}.
laid_out(Namespace, Before, Block) ->
    {Body, Last} = split_result(Block),
    {Head, Close} = case Last of
                        {value, _} -> {[" fn docExample() = ", shown(Namespace), "({ "],
                                       "\n})\n\n" "export fn docShown() = docExample()\n"};
                        _ -> {" fn docExample() = { ", "\n}\n"}
                    end,
    case ern_parser:example_parts(Body) of
        {ok, {Declared, Rest}} ->
            {Line, Column} = place(Declared),
            {{[Before, Declared, Head, Rest, Close],
              #seam{line = Line, column = Column, width = iolist_size(Head)}},
             Last};
        {error, Diagnostic} ->
            {{error, Diagnostic}, Last}
    end.

%% Where the body begins that follows Declared: the line after its last
%% line break, and the column after its last line, counted in code points,
%% as the lexer counts it (ern_lexer).
place(Declared) ->
    Lines = binary:split(Declared, <<"\n">>, [global]),
    {length(Lines), length(unicode:characters_to_list(lists:last(Lines))) + 1}.

%% Report §4.2: `Io.show` as the example's module writes it, plain within
%% Io itself, which writes its own declaration qualified only where a
%% binding hides it.
shown(['Io']) -> "show";
shown(_) -> "Io.show".

%% The build an example is compiled with: outside its module, its own
%% namespace's unit; inside it, the module's unit named as a version is,
%% the first name with `$` and a number the host holds no code of
%% (ern_code:fresh_unit/1), or the refusal of a name past the host's limit.
unit_built(_Namespace, outside, Build) ->
    {ok, Build};
unit_built(Namespace, inside, Build) ->
    case ern_code:fresh_unit(Namespace) of
        {ok, Unit} -> {ok, Build#{units => #{Namespace => Unit}}};
        {error, _} = Error -> Error
    end.

%% The example compiled and loaded, and its case, which runs it.
loaded(Name, Namespace, Typed, Interface, Env, Build, Expected) ->
    {ok, Unit, Beam} = ern_compile:compile(Namespace, Typed, Interface, Env, Build),
    {module, Unit} = code:load_binary(Unit, "doc example", Beam),
    {ok, Recorded} = ern_canonical:read(Beam),
    ok = ern_code:loaded(Unit, Beam, Recorded),
    %% report §11.1: the unit names its functions by their position
    {Shown, 0} = ern_code:function(Unit, Namespace ++ [?SHOWN]),
    {{'Case', Name, fun() -> compared(Unit, Shown, Expected) end}, Unit}.

%% The example's value as `Io.show` writes it, against the one its last
%% line promises; its program's start has initialized its unit (report
%% §8.5).
compared(Unit, Shown, Expected) ->
    case Unit:Shown() of
        Expected ->
            'Passed';
        Got ->
            {'Failed', <<"expected ", Expected/binary, ", got ", Got/binary,
                         (parting(Expected, Got))/binary>>}
    end.

%% Report §11.2, Appendix E.24: where the two texts begin alike and then
%% differ, the grapheme, counted from 1, that differs first, or the one past
%% the shorter's end, as Test.equal's failure says it.
parting(Expected, Got) ->
    case parts_at(Expected, Got, 1) of
        At when is_integer(At), At > 1 ->
            <<", differing at character ", (integer_to_binary(At))/binary>>;
        _ ->
            <<>>
    end.

parts_at(Expected, Got, At) ->
    case {string:next_grapheme(Expected), string:next_grapheme(Got)} of
        {[], []} -> none;
        {[Grapheme | ExpectedRest], [Grapheme | GotRest]} ->
            parts_at(ExpectedRest, GotRest, At + 1);
        _ -> At
    end.

%% The example's module, Text, checked in the environment seeded with the
%% module's interfaces, those of the modules it names added, with the units
%% its program initializes, the top first (named/4); beside it what the run
%% holds then, from Held. Report §2.2: an example has no page, so a `//!`
%% in it is refused; one outside the module begins its module's text, and
%% one inside follows the module's own, whose `//!` lines stand before it.
checked(Text, #example_module{namespace = Namespace, where = Where, env = Seeded} = Module,
        {_, _, LoadPath} = Naming, Held) ->
    Options = case Where of
                  outside -> [example];
                  inside -> []
              end,
    case ern_parser:parse_string(Text, Options) of
        {ok, Laid} ->
            Parsed = toolchain_named(Laid),
            %% report §4.2: each qualified name resolved from the module's
            %% place, the documented module's inside it and the root outside
            #build_module{declarations = Declarations} = Resolved =
                ern_build:resolved_module(#build_module{namespace = Namespace}, Parsed,
                                          ern_build:namespace_test(hd(Namespace), none, LoadPath)),
            case named(Declarations, Module, Naming, Held) of
                {{ok, Uses, Named}, Held1} ->
                    case ern_build:checked(Resolved, Named, Seeded, none, LoadPath) of
                        {ok, Typed, Interface, Env} -> {{ok, Typed, Interface, Env, Uses}, Held1};
                        {error, _} = Error -> {Error, Held1}
                    end;
                {{error, Refusal}, Held1} ->
                    {{refused, Refusal}, Held1}
            end;
        {error, Diagnostic} ->
            {{error, [Diagnostic]}, Held}
    end.

%% Report §11.2, §4.8: the declarations of an example's module, Laid, with
%% the functions its layout declares last (laid_out/3), `docExample` and
%% `docShown`, named as no program names a function, as the prompt names an
%% input's, so that the checker knows them for the toolchain's and names
%% neither (ern_typecheck).
toolchain_named(Laid) ->
    case lists:reverse(Laid) of
        [#fn_declaration{name = docShown, body = #e_call{callee = Callee} = Call} = Shown,
         #fn_declaration{name = docExample} = Example | Declared] ->
            Called = Call#e_call{callee = Callee#e_var{name = ?EXAMPLE}},
            lists:reverse(Declared, [Example#fn_declaration{name = ?EXAMPLE},
                                     Shown#fn_declaration{name = ?SHOWN, body = Called}]);
        [#fn_declaration{name = docExample} = Example | Declared] ->
            lists:reverse(Declared, [Example#fn_declaration{name = ?EXAMPLE}])
    end.

%% Report §11.2, §11.1: the modules an example's module, Declarations,
%% names that a root of the load path holds, but for the prelude's and the
%% standard library's, which every check is given, and for the example's
%% own module, each loaded by the run's load with those it uses beside the
%% units the example's program initializes, Uses: the units then, the top
%% first, and the interfaces of those the loads added; or the refusal of a
%% module the run would refuse, a cycle through the documented module
%% among them. Beside it what the run holds once the loads are done, from
%% Held, and Held where one was refused.
named(Declarations, #example_module{namespace = Namespace, uses = Uses, waiting = Waiting},
      {Find, Load, _LoadPath}, Held) ->
    Named = Find(Namespace, Declarations),
    try lists:foldl(fun(Module, {Acc, HeldAcc}) -> Load(Module, Waiting, Acc, HeldAcc) end,
                    {Uses, Held}, Named) of
        {Loaded, Held1} -> {{ok, Loaded, interfaces(Loaded -- Uses)}, Held1}
    catch
        throw:{cli_error, Refusal} -> {{error, Refusal}, Held}
    end.

%% Report §11.2: an example's body and what its last line promises, the
%% line standing alone and read without the spaces and tabs it ends with,
%% which `ern format` keeps in a doc comment: `// => v` the value v,
%% `{value, V}`, and `// refused: c` the refusal with the error code c,
%% as written, `{refused, Written}`; none where the last line is neither.
split_result(Block) ->
    Lines = binary:split(Block, <<"\n">>, [global]),
    Body = iolist_to_binary(lists:join(<<"\n">>, lists:droplast(Lines))),
    case string:trim(lists:last(Lines), trailing, " \t") of
        <<"// => ", Value/binary>> -> {Body, {value, Value}};
        <<"// refused: ", Written/binary>> -> {Body, {refused, Written}};
        _ -> {Block, none}
    end.
