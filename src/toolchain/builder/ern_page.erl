%% Report §11.4: the documentation a compiled module carries, rendered as
%% CommonMark. `ern doc` writes a whole module page and the shell's
%% `:doc` one declaration of it (§11.2); both read the EEP 48 documentation
%% chunk of the `.erc` (§11.1), which is the only source: a page is never
%% rendered from a source file. A manual page is the same page in roff,
%% which libs/markdown writes from the CommonMark (Appendix G.2). Which
%% pages of a directory's modules are written, and from what, is here too,
%% so that `ern doc` and `ern install` write a page by one set of rules
%% (§11.4, §11.9).
-module(ern_page).

-export([page/2, prelude_page/0, module_head/1, manual/3, footer_of/1, member_order/1,
         declaration/3, declaration/4, session_declaration/3, prelude_declaration/1, appeared/2,
         pages/7, code_modified/1, read_compiled/3, outdated/2]).

-export_type([package_version/0, footer/0]).

-include_lib("checker/include/ern_types.hrl").
-include_lib("kernel/include/file.hrl").
-include_lib("builder/include/ern_build.hrl").
-include_lib("builder/include/ern_page.hrl").

%% Report §11.2: a declaration's signature as the shell gives it: the
%% entry's own, its lines, or a member's heading and its lines.
-type signature() :: entry | [string()] | {string(), [string()]}.

%% Report §11.4, §11.9: the `VERSION` of the package whose modules' manual
%% pages a job writes and the version it holds, which a page's footer
%% names, or none where the job reads no version: the root package's under
%% `ern doc --man`, and each installed package's under `ern install` and
%% `ern uninstall`.
-type package_version() :: none | {file:filename(), string()}.

%% Report §11.4: what a manual page's footer names: the toolchain's version
%% text, `none`; the package the module's `since` line names and the
%% version its root package's or installed package's `VERSION` holds,
%% `{since, Version}`; or a named package and the version its own `VERSION`
%% holds, `{package, Name, Version}`.
-type footer() :: none | {since, string()} | {package, string(), string()}.

%% Report §11.4: the page of one compiled module, built from its
%% documentation chunk and the namespace in its interface chunk (§11.1),
%% its last line naming Source, the module's source as the job names a
%% path, from the working directory (§11.5).
-spec page(binary(), file:filename()) -> unicode:chardata().
page(Beam, Source) ->
    {ok, #{interface := #interface{namespace = Namespace}}} = ern_interface:read(Beam),
    {ok, Docs} = ern_docs:read(Beam),
    render(["Ernest module ", ern_namespace:text(Namespace)], Namespace, Docs, Source).

%% Report §9, §11.4: the prelude's page, from the documentation its table
%% carries, its source the one the table names. A prelude name is written
%% without a module's name before it.
-spec prelude_page() -> unicode:chardata().
prelude_page() ->
    Docs = ern_prelude:docs(),
    render("Ernest prelude", [], Docs, prelude_source(Docs)).

%% Report §11.2: a module's documentation as `:doc` shows it, the head of
%% its page: the title, the version, and the module's doc block. What the
%% module declares is `:browse`'s to list.
-spec module_head(binary()) -> unicode:chardata().
module_head(Beam) ->
    {ok, #{interface := #interface{namespace = Namespace}}} = ern_interface:read(Beam),
    {ok, {docs_v1, _, ernest, _, ModuleDoc, _, _}} = ern_docs:read(Beam),
    head(["Ernest module ", ern_namespace:text(Namespace)], ModuleDoc, package_name(Namespace)).

%% Report §11.4: the page of one compiled module as a manual page,
%% `Ernest.Net.Http` in section 3ern, naming Source as page/2 does, its
%% footer what Footer names (footer_text/3).
-spec manual(binary(), file:filename(), footer()) -> unicode:chardata().
manual(Beam, Source, Footer) ->
    {ok, #{interface := #interface{namespace = Namespace}}} = ern_interface:read(Beam),
    {ok, Docs} = ern_docs:read(Beam),
    Name = ern_namespace:text(Namespace),
    roff("Ernest." ++ Name, ["Ernest module ", Name], Namespace, Docs, Source,
         footer_text(Namespace, Footer, ern_package:segments_taken())).

%% Report §9, §11.4: the prelude's page as a manual page, `Ernest.Prelude`,
%% its footer the toolchain's version text.
-spec prelude_manual() -> unicode:chardata().
prelude_manual() ->
    Docs = ern_prelude:docs(),
    roff("Ernest.Prelude", "Ernest prelude", [], Docs, prelude_source(Docs),
         footer_text([], none, [])).

%% Report §11.4: what the footer of a page names where the job read the
%% package's `VERSION`, Held: the package the module's `since` line names
%% and the version Held gives, and the toolchain's version text where it
%% gives none.
-spec footer_of(package_version()) -> none | {since, string()}.
footer_of(none) -> none;
footer_of({_, Version}) -> {since, Version}.

%% Report §11.4: a manual page's footer, Footer, as the page writes it, of
%% the module at Namespace: a named package and its version, `leaf 1.2.0`;
%% the package of the module as its `since` lines name it, no package's
%% name taking a namespace of Taken (package_name/2), and the version,
%% `epx 0.7.0`; and the toolchain's version text (§11.7), `Ernest 0.16.0`,
%% where the module is no package's or its package holds no version.
footer_text(_Namespace, {package, Name, Version}, _Taken) ->
    unicode:characters_to_binary([Name, " ", Version]);
footer_text(Namespace, {since, Version}, Taken) ->
    case package_name(Namespace, Taken) of
        none -> footer_text(Namespace, none, Taken);
        PackageName -> unicode:characters_to_binary([PackageName, " ", Version])
    end;
footer_text(_Namespace, none, _Taken) ->
    unicode:characters_to_binary(["Ernest ", ern_release:version_text()]).

%% Report §11.4, Appendix G.2: a manual page's `.TH` line as libs/markdown
%% writes it, the page named Name in section 3ern, its footer Footer and
%% its manual `Ernest Manual`, each field quoted and each character roff
%% escapes escaped as libs/markdown escapes it (Markdown.roff), so that a
%% page that holds another footer is told apart without laying it out
%% (outdated/2).
title_line(Name, Footer) ->
    unicode:characters_to_binary(
      [".TH ", lists:join(" ", [["\"", roff_escaped(Field), "\""]
                                || Field <- [Name, "3ern", "", Footer, "Ernest Manual"]])]).

roff_escaped(Text) ->
    [roff_escaped_char(Char) || Char <- unicode:characters_to_list(Text)].

roff_escaped_char($\\) -> "\\(rs";
roff_escaped_char($-) -> "\\-";
roff_escaped_char($') -> "\\(aq";
roff_escaped_char($`) -> "\\(ga";
roff_escaped_char($") -> "\\(dq";
roff_escaped_char($~) -> "\\(ti";
roff_escaped_char($^) -> "\\(ha";
roff_escaped_char($\n) -> " ";
roff_escaped_char(Char) -> Char.

%% The prelude's source as its documentation names it, the report's
%% section.
prelude_source({docs_v1, _, ernest, _, _, #{source := Source}, _}) ->
    Source.

%% Appendix E.0 shape rule 6: a doc block's text is the page's as written,
%% an example's declarations before its expression among it, where the call
%% needs one, a `fn` that `Code.running` names (Appendix E.28).
render(Title, Namespace, {docs_v1, _, ernest, _, ModuleDoc, _, Entries}, Source) ->
    PackageName = package_name(Namespace),
    [head(Title, ModuleDoc, PackageName), laid_out(Entries, Namespace, PackageName), "---\n\n",
     generated(Source), "\n"].

%% Report §11.4: a module's entries as its page lays them out: each
%% declaration but a member in the order the module writes it, and after
%% them the members, each type's together, the types in the order of their
%% first members, a type's in member_order/1's order, each headed by the
%% heading its documentation holds, its form with each operand written as
%% its type (ern_docs:member_heading/3), its code block's line the form its
%% documentation holds as its signature (ern_docs:member_form/4).
laid_out(Entries, Namespace, PackageName) ->
    Prefix = prefix(Namespace),
    Types = lists:foldl(fun({_, _, _, _, #{member := #{type := Type}}}, Acc) ->
                                case lists:member(Type, Acc) of
                                    true -> Acc;
                                    false -> Acc ++ [Type]
                                end;
                           (_, Acc) ->
                                Acc
                        end, [], Entries),
    [[entry(Entry, Prefix, PackageName)
      || {_, _, _, _, Meta} = Entry <- Entries, not is_map_key(member, Meta)],
     [[entry(Entry, Prefix, PackageName)
       || {_, Entry} <- lists:sort([{member_order(atom_to_list(Member)), Entry}
                                    || {_, _, _, _, #{member := #{type := Of, name := Member}}}
                                           = Entry <- Entries,
                                       Of =:= Type])]
      || Type <- Types]].

prefix([]) -> "";
prefix(Namespace) -> ern_namespace:text(Namespace) ++ ".".

%% Report §11.4: the name of the package whose release a module's `since`
%% lines count, which its page writes before each version: the first
%% segment of the module's path (§11.9), `net` of `Net.Http`. The prelude,
%% the standard library's modules and a library's of the toolchain's own
%% (Appendix G) count Ernest's release and have none: theirs are the
%% namespaces no package's name may take (ern_package:segments_taken/0),
%% Taken, which a job that names many pages takes once.
package_name(Namespace) ->
    package_name(Namespace, ern_package:segments_taken()).

package_name([], _Taken) ->
    none;
package_name([First | _], Taken) ->
    PackageName = ern_namespace:module_path([First]),
    {ok, Segment} = ern_namespace:segment(PackageName),
    case lists:member(Segment, Taken) of
        false -> PackageName;
        true -> none
    end.

%% Report §11.4: the order a type's members stand in: `compare`, then the
%% infix operators by their text, then the prefix `-`, negate.
-spec member_order(string()) -> {0 | 1 | 2, string()}.
member_order("compare") -> {0, ""};
member_order("negate") -> {2, ""};
member_order(Operator) -> {1, Operator}.

%% Report §11.4: the page after its title, under the manual page's header,
%% which names the page and `Ernest Manual`, and over its footer, Footer.
%% The NAME line is the first sentence of the module's doc block, its
%% `since` line apart, or the page's title where the block has no
%% paragraph, and the line that ends a document is a comment at the head
%% of the source. libs/markdown takes the header as a `Manual`, a named
%% constructor, whose fields stand in their declared order.
roff(Name, Title, Namespace, {docs_v1, _, ernest, _, ModuleDoc, _, Entries}, Source, Footer) ->
    PackageName = package_name(Namespace),
    Body = [module_text(ModuleDoc, PackageName), laid_out(Entries, Namespace, PackageName)],
    {Prose, _} = case ModuleDoc of
                     none -> {<<>>, undefined};
                     #{<<"en">> := DocText} -> split_since(DocText)
                 end,
    Summary = case markdown_call(firstSentence, [markdown(Prose)]) of
                  [] -> markdown_call(firstSentence, [markdown(Title)]);
                  Sentence -> Sentence
              end,
    Manual = {'Manual', list_to_binary(Name), <<"3ern">>, Summary, Footer, <<"Ernest Manual">>},
    Lines = markdown_call(roff, [markdown(Body), Manual]),
    [".\\\" ", generated(Source), "\n", lists:join("\n", Lines), "\n"].

markdown(Text) ->
    markdown_call(parse, [unicode:characters_to_binary(Text)]).

%% Report §11.1: a function of libs/markdown by its name, which its unit
%% names by its position (ern_code:function/2).
markdown_call(Name, Arguments) ->
    {Function, _} = ern_code:function('ern@markdown', ['Markdown', Name]),
    apply('ern@markdown', Function, Arguments).

%% Report §11.4: the line that ends a document, which names `ern`'s
%% version, its version text as `ern --version` prints it (ern_release),
%% and the module's source as §11.5 writes a path, each control character
%% as its bytes in UTF-8, each `\xHH` (ern_job:control_free/1), so that
%% none ends the comment line a manual page keeps it on.
generated(Source) ->
    ["Generated by ern ", ern_release:version_text(), " from ", ern_job:control_free(Source),
     "."].

head(Title, ModuleDoc, PackageName) ->
    ["# ", Title, "\n\n", module_text(ModuleDoc, PackageName)].

module_text(none, _) ->
    [];
module_text(#{<<"en">> := DocText}, PackageName) ->
    {Text, Since} = split_since(DocText),
    [since_line(Since, PackageName), Text, "\n\n"].

entry({_, _, Signature, Doc, #{member := #{heading := Heading}} = Meta}, _, PackageName) ->
    section(Heading, Signature, Doc, Meta, PackageName);
entry({{_, Name, _}, _, Signature, Doc, Meta}, Prefix, PackageName) ->
    section([Prefix, atom_to_list(Name)], Signature, Doc, Meta, PackageName).

%% A declaration's section under its heading: its signature, its `since`
%% line, whether it is private (report §11.4), its text, and its items.
section(Heading, Signature, Doc, Meta, PackageName) ->
    {Text, Since} = case Doc of
                        none -> {undefined, undefined};
                        #{<<"en">> := DocText} -> split_since(DocText)
                    end,
    ["## ", Heading, "\n\n```ernest\n",
     lists:join("\n", [binary_to_list(Line) || Line <- Signature]), "\n```\n\n",
     since_line(Since, PackageName),
     case Meta of
         #{private := true} -> "*Private to the module.*\n\n";
         _ -> []
     end,
     case Text of
         undefined -> [];
         <<>> -> [];
         _ -> [Text, "\n\n"]
     end,
     items(Meta)].

%% The documented constructors and fields as a list; an abstract type's,
%% which its module keeps (report §4.4, §11.4), are left out.
items(#{items := Items}) -> list([item(Item) || Item <- Items]);
items(_) -> [].

item(#{private := true}) ->
    [];
item(#{kind := constructor, name := Name, doc := Doc, fields := Fields}) ->
    FieldItems = [["  - `", atom_to_list(Field), " : ", Type, "`: ",
                   within_item(FieldDoc, "    "), "\n"]
                  || #{name := Field, type := Type, doc := FieldDoc} <- Fields, FieldDoc =/= none],
    case {Doc, FieldItems} of
        {none, []} -> [];
        {none, _} -> [["- `", atom_to_list(Name), "`\n"], FieldItems];
        _ -> [["- `", atom_to_list(Name), "`: ", within_item(Doc, "  "), "\n"], FieldItems]
    end.

%% Report §11.4: a constructor's or a field's doc block whole within its
%% item, each line after its first at the item's content column, Indent,
%% since CommonMark keeps a later block in a list item only there; a blank
%% line stays empty.
within_item(Doc, Indent) ->
    [First | Rest] = binary:split(Doc, <<"\n">>, [global]),
    [First | [["\n", case Line of
                         <<>> -> [];
                         _ -> [Indent, Line]
                     end]
              || Line <- Rest]].

list(Items) ->
    case lists:flatten(Items) of
        [] -> [];
        _ -> [Items, "\n"]
    end.

%% Appendix E.0 shape rule 6: a doc block's last line `since v` names the version
%% the declaration appeared in; it is rendered after the synopsis.
split_since(Doc) ->
    Lines = binary:split(string:trim(Doc, trailing), <<"\n">>, [global]),
    case lists:last(Lines) of
        <<"since ", Version/binary>> ->
            case is_since_version(Version) of
                true ->
                    Text = iolist_to_binary(lists:join(<<"\n">>, lists:droplast(Lines))),
                    {string:trim(Text, trailing), Version};
                false ->
                    {Doc, undefined}
            end;
        _ ->
            {Doc, undefined}
    end.

%% A version as a `since` line writes it: a digit, then digits, letters,
%% `.`, `+` and `-`.
is_since_version(<<First, Rest/binary>>) when First >= $0, First =< $9 ->
    lists:all(fun(Char) ->
                  (Char >= $0 andalso Char =< $9) orelse (Char >= $a andalso Char =< $z)
                      orelse (Char >= $A andalso Char =< $Z)
                      orelse Char =:= $. orelse Char =:= $+ orelse Char =:= $-
              end, binary_to_list(Rest));
is_since_version(_) ->
    false.

%% Report §11.4: a `since` line as the page writes it, the package's name
%% before the version where the module is a package's (package_name/1).
since_line(undefined, _) -> [];
since_line(Version, PackageName) -> ["*Since ", since_text(Version, PackageName), ".*\n\n"].

since_text(Version, none) -> Version;
since_text(Version, PackageName) -> unicode:characters_to_binary([PackageName, " ", Version]).

%% Report §11.2: one declaration's documentation, as `:doc` prints it. The
%% name is the unqualified one the entry carries, `map` or `Stack.compare`,
%% as it is written, so that no name is made of what a person typed. The
%% signature is the one given, as the shell prints it, a member's in its
%% form with the heading given, its form in the session's names
%% (ern_docs:member_heading/3), or with `entry` the entry's own, in the
%% module's names.
-spec declaration(binary(), binary(), signature()) -> {ok, unicode:chardata()} | none.
declaration(Beam, Name, Signature) ->
    declaration(Beam, Name, Signature, fun ern_namespace:text/1).

%% Report §11.2's **Printing**: the same, headed by the module's namespace
%% as Written writes it, the shell's in the session's names.
-spec declaration(binary(), binary(), signature(), fun(([atom(), ...]) -> string())) ->
          {ok, unicode:chardata()} | none.
declaration(Beam, Name, Signature, Written) ->
    {ok, #{interface := #interface{namespace = Namespace}}} = ern_interface:read(Beam),
    {ok, {docs_v1, _, ernest, _, _, _, Entries}} = ern_docs:read(Beam),
    case find(Name, Entries) of
        {ok, Entry} ->
            {ok, with_signature(Entry, Written(Namespace) ++ ".", Signature,
                                package_name(Namespace))};
        none ->
            none
    end.

with_signature(Entry, Prefix, entry, PackageName) ->
    entry(Entry, Prefix, PackageName);
with_signature({_, _, _, Doc, Meta}, _, {Heading, Signature}, PackageName) ->
    section(Heading, lines(Signature), Doc, Meta, PackageName);
with_signature({KindNameArity, Anno, _, Doc, Meta}, Prefix, Signature, PackageName) ->
    entry({KindNameArity, Anno, lines(Signature), Doc, Meta}, Prefix, PackageName).

%% The entry of a name as it is written.
find(Name, Entries) ->
    case [Entry || {{_, EntryName, _}, _, _, _, _} = Entry <- Entries,
                   atom_to_binary(EntryName) =:= Name] of
        [Entry | _] -> {ok, Entry};
        [] -> none
    end.

%% Report §11.2: a declaration the session made, under the name the session
%% writes and with the signature given, the type as the shell prints it,
%% since a value's entry is written under the input's namespace, which is
%% not the session's; `entry` keeps the entry's own, which a type's is.
%% A name with no entry, one a `let` at the prompt bound, is its name and
%% type alone.
-spec session_declaration(binary() | none, binary(), signature()) -> unicode:chardata().
session_declaration(Beam, Name, Signature) ->
    Entries = case Beam of
                  none ->
                      [];
                  _ ->
                      {ok, {docs_v1, _, ernest, _, _, _, Found}} = ern_docs:read(Beam),
                      Found
              end,
    case find(Name, Entries) of
        none -> section(Name, lines(Signature), none, #{}, none);
        {ok, Entry} -> with_signature(Entry, "", Signature, none)
    end.

lines(Signature) -> [unicode:characters_to_binary(Line) || Line <- Signature].

%% Report §9, §11.2: one prelude name's documentation, `send`,
%% `Address.call`, or `Option`, as `:doc` prints it.
-spec prelude_declaration(binary()) -> {ok, unicode:chardata()} | none.
prelude_declaration(Name) ->
    {docs_v1, _, ernest, _, _, _, Entries} = ern_prelude:docs(),
    case find(Name, Entries) of
        {ok, Entry} -> {ok, entry(Entry, "", none)};
        none -> none
    end.

%% Report §11.2's **Documentation**, Appendix E.0 shape rule 6: the version the declaration
%% Name of a module, or of the prelude, appeared in, as its page's *Since*
%% line writes it (since_line/2): its own `since` or, without one, its
%% module's, with the package's name before it where the module is a
%% package's (package_name/1); undefined where neither has one. Whether it
%% has one is its documentation entry's to say, not its text's.
-spec appeared(binary() | prelude, binary()) -> binary() | undefined.
appeared(Documented, Name) ->
    {Docs, PackageName} =
        case Documented of
            prelude ->
                {ern_prelude:docs(), none};
            Beam ->
                {ok, #{interface := #interface{namespace = Namespace}}} = ern_interface:read(Beam),
                {ok, Read} = ern_docs:read(Beam),
                {Read, package_name(Namespace)}
        end,
    case {declared_since(Docs, Name), module_since(Docs)} of
        {undefined, undefined} -> undefined;
        {undefined, Since} -> since_text(Since, PackageName);
        {Since, _} -> since_text(Since, PackageName)
    end.

%% Appendix E.0 shape rule 6: the `since` a declaration's own doc block ends
%% with, or undefined for one that has none and so has its module's.
declared_since({docs_v1, _, _, _, _, _, Entries}, Name) ->
    case find(Name, Entries) of
        {ok, {_, _, _, #{<<"en">> := DocText}, _}} -> element(2, split_since(DocText));
        _ -> undefined
    end.

%% Appendix E.0 shape rule 6: the version a module, or the prelude, appeared
%% in, which a declaration without a `since` of its own shares.
module_since({docs_v1, _, _, _, #{<<"en">> := DocText}, _, _}) ->
    {_, Since} = split_since(DocText),
    Since;
module_since(_) ->
    undefined.

%%
%% What is written, report §11.4
%%

%% Report §11.4: each module's page, a #page{} whose times are its source's
%% and its .erc's in BuildRoot: under DocRoot, in CommonMark at the place
%% `ern build` writes its .erc under BuildRoot, with `.md` for `.erc`, or a
%% manual page in `man3` in a file named as `man` finds it,
%% `man3/Ernest.Net.Http.3ern`. The standard library's own source root also
%% has the prelude's page, `prelude.md` at the top of DocRoot, first in the
%% index, or `man3/Ernest.Prelude.3ern`. The line that ends a document, a
%% manual page's comment at the head of its source, names its module's
%% source as SourceOf names it: from the working directory for `ern doc`,
%% and from the package's directory for `ern install` (§11.9).
%%
%% A manual page's footer names its module's package and the version that
%% Held, its package's `VERSION`, holds (footer_text/3), and where it does
%% the page is made from that `VERSION` too, whose time its #page{} then
%% gives, and holds the `.TH` line with that footer, which its #page{}
%% gives too (title_line/2). The namespaces no package takes and the
%% `VERSION`'s time are taken once for every page. A document has no
%% footer, and Held is none for it.
-spec pages(markdown | man, [#build_module{}], boolean(), file:filename(), file:filename(),
            fun((#build_module{}) -> file:filename()), package_version()) -> [#page{}].
pages(markdown, Modules, IsStdlib, BuildRoot, DocRoot, SourceOf, none) ->
    [#page{file = filename:join(DocRoot, "prelude.md"), make = fun(_) -> prelude_page() end,
           modified = [], namespace = prelude}
     || IsStdlib]
        ++ [#page{file = filename:join(DocRoot, ern_namespace:module_path(Namespace) ++ ".md"),
                  make = fun(Compiled) ->
                             page(maps:get(Namespace, Compiled), SourceOf(Module))
                         end,
                  modified = module_modified(Module, BuildRoot), namespace = Namespace}
            || #build_module{namespace = Namespace} = Module <- Modules];
pages(man, Modules, IsStdlib, BuildRoot, DocRoot, SourceOf, Held) ->
    Footer = footer_of(Held),
    Taken = ern_package:segments_taken(),
    VersionModified = version_modified(Held),
    [#page{file = man_page(DocRoot, Namespace),
           make = fun(Compiled) ->
                      manual(maps:get(Namespace, Compiled), SourceOf(Module), Footer)
                  end,
           modified = module_modified(Module, BuildRoot)
               ++ [Time || package_name(Namespace, Taken) =/= none, Time <- VersionModified],
           namespace = Namespace,
           title_line = title_line("Ernest." ++ ern_namespace:text(Namespace),
                                   footer_text(Namespace, Footer, Taken))}
     || #build_module{namespace = Namespace} = Module <- Modules]
        ++ [#page{file = man_page(DocRoot, ['Prelude']), make = fun(_) -> prelude_manual() end,
                  modified = [], namespace = prelude,
                  title_line = title_line("Ernest.Prelude", footer_text([], none, Taken))}
            || IsStdlib].

%% Report §11.4: a module's manual page, in the one directory of every
%% page, `man3` under DocRoot, where `man -M DocRoot` finds it, named by
%% the module's whole name, so that no two are alike.
man_page(DocRoot, Namespace) ->
    filename:join([DocRoot, "man3", "Ernest." ++ ern_namespace:text(Namespace) ++ ".3ern"]).

%% Report §11.4: the times of the code that makes every page: the
%% toolchain's own, and for a manual page libs/markdown's, which lays it
%% out.
-spec code_modified(markdown | man) -> [integer()].
code_modified(markdown) -> [toolchain_modified()];
code_modified(man) -> [toolchain_modified() | markdown_modified()].

%% Report §11.4: the modules read from their .erc in BuildRoot, each the
%% module's own, compiled from its source by this build of `ern`, and as
%% new as it, by namespace. A .erc this toolchain does not read, or that
%% another build wrote, is none: its module is compiled, as `ern build`
%% compiles again a module another build of `ern` compiled (§11.1), whose
%% records are not read. Say says each module read.
-spec read_compiled([#build_module{}], file:filename(), fun((iodata()) -> term())) ->
          #{[atom()] => binary()}.
read_compiled(Modules, BuildRoot, Say) ->
    Read = [{Namespace, Erc, Beam}
            || #build_module{namespace = Namespace, file = File} = Module <- Modules,
               Erc <- [erc_of(Module, BuildRoot)],
               {ok, Time} <- [modified(File)],
               is_current(Erc, [Time]),
               Beam <- [ern_job:read(Erc)],
               is_compiled_from(Beam, Namespace, File, BuildRoot)],
    [Say(["read ", ern_namespace:text(Namespace), " from ", ern_job:shown(Erc)])
     || {Namespace, Erc, _} <- Read],
    maps:from_list([{Namespace, Beam} || {Namespace, _, Beam} <- Read]).

is_compiled_from(Beam, Namespace, File, BuildRoot) ->
    Build = ern_build:compiler_build(),
    case {ern_interface:read(Beam), ern_docs:read(Beam)} of
        {{ok, #{interface := #interface{namespace = Namespace}, compiler := Build,
                source_path := SourcePath}},
         {ok, _}} when is_binary(SourcePath) ->
            case unicode:characters_to_list(SourcePath) of
                Recorded when is_list(Recorded) ->
                    ern_job:absolute(filename:join(BuildRoot, Recorded))
                        =:= ern_job:absolute(File);
                _ ->
                    false
            end;
        _ ->
            false
    end.

%% Report §11.4: each page of Pages that is not current. A page is current
%% where its file is there and is as new as all it is made from, its
%% module's own files, whose times its #page{} gives, and the code that
%% makes every page, whose times Code gives; and where a manual page holds
%% the footer it would be written with, in the `.TH` line its #page{} gives,
%% read from the file's head alone (holds_title/2). A link or anything else
%% at the file's place is no page, and is replaced, as
%% ern_job:write_output/2 replaces it. The times are compared as make
%% compares them, to the second the host gives.
-spec outdated([#page{}], [integer()]) -> [#page{}].
outdated(Pages, Code) ->
    [Page || #page{file = File, modified = Times, title_line = Title} = Page <- Pages,
             not (is_current(File, Code ++ Times) andalso holds_title(File, Title))].

is_current(Page, Times) ->
    case file:read_link_info(Page, [{time, posix}]) of
        {ok, #file_info{type = regular, mtime = Written}} ->
            lists:all(fun(Time) -> Time =< Written end, Times);
        _ ->
            false
    end.

%% Report §11.4: the times of what a module's page is made from of its
%% own: its source, and its .erc where `ern build` has written one in
%% BuildRoot.
module_modified(#build_module{file = File} = Module, BuildRoot) ->
    [Time || Input <- [File, erc_of(Module, BuildRoot)], {ok, Time} <- [modified(Input)]].

%% Report §11.4: whether the manual page at Page holds the `.TH` line
%% Title, its second line, after the comment that names its source; true
%% of a document, which has none. The page's head alone is read.
holds_title(_Page, none) ->
    true;
holds_title(Page, Title) ->
    case file:open(Page, [read, raw, binary, {read_ahead, 4096}]) of
        {ok, Device} ->
            try {file:read_line(Device), file:read_line(Device)} of
                {{ok, _}, {ok, Line}} -> Line =:= <<Title/binary, "\n">>;
                _ -> false
            after
                ok = file:close(Device)
            end;
        {error, _} ->
            false
    end.

%% Report §11.4: the time of the `VERSION`, Held, whose version a manual
%% page's footer names where its module is a package's, and none where the
%% job read no version.
version_modified(none) ->
    [];
version_modified({File, _}) ->
    [Time || {ok, Time} <- [modified(File)]].

%% Report §11.1: where `ern build` writes a module's .erc in BuildRoot.
erc_of(#build_module{relative = Relative}, BuildRoot) ->
    filename:join(BuildRoot, filename:rootname(Relative)) ++ ".erc".

%% Report §11.4: the newest time of the toolchain's own code, of the tree it
%% runs from, the checkout or an installation (ern_tree:own_code/0).
toolchain_modified() ->
    lists:max([Time || Beam <- ern_tree:own_code(), {ok, Time} <- [modified(Beam)]]).

%% Report §11.4: the time of libs/markdown's compiled code, which lays a
%% manual page out: the file the host holds it from, or else the one the
%% runtime loads it from at its first call; none where there is none, and
%% laying a page out then fails in the runtime.
markdown_modified() ->
    Found = case code:is_loaded('ern@markdown') of
                {file, File} -> {ok, File};
                false -> ern_code:own_file('ern@markdown')
            end,
    [Time || {ok, File} <- [Found], {ok, Time} <- [modified(File)]].

%% A file's last modification, in seconds, as the host gives it.
modified(File) ->
    case file:read_file_info(File, [{time, posix}]) of
        {ok, #file_info{mtime = Time}} -> {ok, Time};
        {error, _} -> error
    end.
