%% Report §11.1, §11.4, EEP 48: the documentation chunk "Docs" of a compiled
%% module, which `ern doc`, the shell's `:doc` and the host's own tools
%% read: how it is built from a checked module, and how it is read back.
-module(ern_docs).

-export([chunk_name/0, read/1, build/4, member_form/4, member_heading/3, written_params/1]).

-include_lib("parser/include/ern_ast.hrl").
-include_lib("checker/include/ern_types.hrl").

-spec chunk_name() -> binary().
chunk_name() ->
    <<"Docs">>.

%% A compiled module's documentation. A chunk of another format, from
%% another version of the compiler, reads as an error, and so does a module
%% without the chunk.
-spec read(binary()) -> {ok, tuple()} | {error, string()}.
read(Beam) ->
    case ern_chunk:read(Beam, chunk_name()) of
        {ok, Chunk} ->
            %% data alone, since a `.erc` may come from anywhere (ern_chunk)
            case ern_chunk:term(Chunk) of
                {ok, {docs_v1, _, ernest, _, _, _, _} = Docs} -> {ok, Docs};
                _ -> {error, "the documentation chunk is of another compiler version"}
            end;
        _ ->
            {error, "the module has no documentation chunk"}
    end.

%% Report §11.1, EEP 48: the module's documentation, read by `ern doc`
%% (§11.4) and by the host's own tools. One entry per declaration §11.4
%% renders, in source order: its signature as the page shows it, a
%% member's its form (member_form/4), its doc block verbatim, and, for a
%% type, its constructors and their fields in the metadata, an abstract
%% type's marked private, for a function its parameters' names, and for a
%% member its type as its first operand has it, its name and its heading
%% (member_heading/3), so a reader of the chunk needs no markdown.
%% SourceName is the source file's name.
-spec build([atom()], [tuple()], ern_typecheck:env(), binary()) -> tuple().
build(Namespace, Declarations, Env, SourceName) ->
    ModuleDoc = case [Text || #module_doc{text = Text} <- Declarations] of
                    [Text | _] -> #{<<"en">> => Text};
                    [] -> none
                end,
    {docs_v1, erl_anno:new(0), ernest, <<"text/markdown">>, ModuleDoc, #{source => SourceName},
     [doc_entry(Declaration, Namespace, Env)
      || Declaration <- Declarations, documented(Declaration)]}.

doc_entry(Declaration, Namespace, Env) ->
    {Line, _, _} = ern_diagnostic:span(ern_ast:span(Declaration)),
    {Key, Declared} = doc_key(Declaration, Env),
    {Key, erl_anno:new(Line),
     doc_signature(Declaration, Declared, ern_namespace:text(Namespace) ++ ".", Env),
     case doc_of(Declaration) of
         undefined -> none;
         Doc -> #{<<"en">> => Doc}
     end,
     case doc_exported(Declaration) of
         true -> doc_meta(Declaration, Declared, Env);
         false -> (doc_meta(Declaration, Declared, Env))#{private => true}
     end}.

%% A type declaration is a type entry; everything else is a function entry,
%% under its Ernest name, its qualified name as the checker keys it past
%% the module's namespace, a member's its type's name and its own joined by
%% `.`, `Int.compare` for `fn Int.compare` in int.ern too (Appendix H); and
%% the arity of its unit's function, a requirement's members after its
%% parameters (report §4.9); with the member the checker takes the
%% declaration for, its type's qualified name and its own, or none. The
%% unit names its functions by their position (§11.1); the documentation
%% names them as the program does. The names the host gives every module,
%% `module_info` and `record_info`, get a `$`, as no Ernest name can spell,
%% so that the host's own documentation tools, which read the chunk, do
%% not take one for the host's function.
doc_key(#type_declaration{name = Name, params = Params}, _) ->
    {{type, Name, length(Params)}, none};
doc_key(#abstract_declaration{declaration = #type_declaration{name = Name, params = Params}}, _) ->
    {{type, Name, length(Params)}, none};
doc_key(#foreign_type_declaration{name = Name, params = Params}, _) ->
    {{type, Name, length(Params)}, none};
doc_key(#alias_declaration{name = Name, params = Params}, _) ->
    {{type, Name, length(Params)}, none};
doc_key(#fn_declaration{params = Params, requirement = Requirement} = Declaration, Env) ->
    function_key(Declaration, length(Params) + length(Requirement), Env);
doc_key(#foreign_fn_declaration{params = Params, scheme = #scheme{requirement = Requirement}}
            = Declaration, Env) ->
    function_key(Declaration, length(Params) + length(Requirement), Env);
doc_key(#let_declaration{} = Declaration, Env) ->
    function_key(Declaration, 0, Env).

function_key(Declaration, Arity, Env) ->
    {QualifiedName, Declared} = ern_typecheck:declared_member(Declaration, Env),
    {{function, function_atom(lists:last(QualifiedName)), Arity}, Declared}.

function_atom(module_info) -> 'module_info$';
function_atom(record_info) -> 'record_info$';
function_atom(Name) -> Name.

doc_signature(#fn_declaration{params = Params, scheme = Scheme}, {_, Member}, _, Env) ->
    member_signature(Member, Params, Scheme, Env);
doc_signature(#foreign_fn_declaration{params = Params, scheme = Scheme}, {_, Member}, _,
              Env) ->
    member_signature(Member, Params, Scheme, Env);
doc_signature(Declaration, none, Prefix, Env) ->
    [unicode:characters_to_binary(Line)
     || Line <- string:split(signature(Declaration, Prefix, Env), "\n", all)].

member_signature(Member, Params, Scheme, Env) ->
    {_, Form} = member_form(Member, ern_typecheck:param_names(Params), Scheme,
                            ern_typecheck:type_state(Env)),
    [unicode:characters_to_binary(Form)].

%% Report §11.4: a member's form, as a program writes it at its type, from
%% its scheme and its parameters' names (ern_typecheck:param_names/1): the
%% member applied to the names, then its result type and its requirement,
%% `compare(left, right) : Ordering needs a.compare`, `left + right : Int`,
%% `-int : Int`; and its type as its first parameter has it, `Stack(a)`,
%% which `:browse` names its members under (§11.2). The types are printed
%% under TypeState, each part of the scheme on its own, its variables named
%% as the declaration names them.
-spec member_form(atom(), [atom()], #scheme{}, ern_types:type_state()) -> {string(), string()}.
member_form(Member, Params, #scheme{type = {tfn, [First | _], _, Result}} = Scheme, TypeState) ->
    Type = ern_types:format_scheme(Scheme#scheme{type = First, requirement = []}, TypeState),
    Applied = applied(Member, [atom_to_list(Param) || Param <- Params]),
    {Type, lists:flatten([Applied, " : ", ern_types:format_scheme(Scheme#scheme{type = Result},
                                                                  TypeState)])}.

%% Report §11.4, §11.2: a member's heading, the form a program writes at
%% its type with each operand written as its type, its variables named as
%% the declaration names them, `Int + Int`, `compare(List(a), List(a))`,
%% `-Int`, each name printed under TypeState: a page's as a caller writes
%% it, from the root, `Geo.Vec(Int) + Geo.Vec(Int)`, and `:doc`'s as the
%% session writes it.
-spec member_heading(atom(), #scheme{}, ern_types:type_state()) -> string().
member_heading(Member, #scheme{type = {tfn, Operands, _, _}} = Scheme, TypeState) ->
    Texts = [ern_types:format_scheme(Scheme#scheme{type = Operand, requirement = []}, TypeState)
             || Operand <- Operands],
    lists:flatten(applied(Member, Texts)).

%% Report §11.4: the member Member applied to the texts of its operands, as
%% a program writes it at its type: `compare(left, right)`, `-int`, `left +
%% right`.
applied(compare, [Left, Right]) -> ["compare(", Left, ", ", Right, ")"];
applied(negate, [Operand]) -> ["-", Operand];
applied(Operator, [Left, Right]) -> [Left, " ", atom_to_list(Operator), " ", Right].

%% Report §11.4, §11.2: a function's parameters' names as its page writes
%% them beside their types, for ern_types:format_call/4, one written as a
%% pattern with no `as` as `_`, `_ : Plan`, where format_call/4 writes a
%% `_` as its type alone; the page's head, `:browse`, `:doc` and
%% `Shift-Tab`'s signature write a function's parameters so.
-spec written_params([atom()]) -> [atom() | {written, string()}].
written_params(Names) ->
    [case Named of
         '_' -> {written, "_"};
         _ -> Named
     end || Named <- Names].

%% The parameter list as the module writes it, for the shell's completion,
%% and a type's documented parts, for a reader that renders them itself;
%% `private` marks a declaration the module does not export (report §11.4),
%% and the constructors of an abstract type, which its module keeps
%% (§4.4), whose doc blocks `ern test` runs the examples of (§11.2) and a
%% page leaves out.
doc_meta(#fn_declaration{params = Params, scheme = Scheme}, Declared, Env) ->
    member_meta(ern_typecheck:param_names(Params), Declared, Scheme, Env);
doc_meta(#foreign_fn_declaration{params = Params, scheme = Scheme}, Declared, Env) ->
    member_meta(ern_typecheck:param_names(Params), Declared, Scheme, Env);
doc_meta(#type_declaration{constructors = Constructors}, none, Env) ->
    #{items => [constructor_item(Constructor, Env) || Constructor <- Constructors]};
doc_meta(#abstract_declaration{declaration = #type_declaration{constructors = Constructors}},
         none, Env) ->
    #{items => [(constructor_item(Constructor, Env))#{private => true}
                || Constructor <- Constructors]};
doc_meta(_, none, _) -> #{}.

%% A function's parameters' names, and a member's type's name, which a page
%% groups the members by, its name, which orders them, and its heading as a
%% caller writes it, from the root (report §11.4).
member_meta(Names, none, _, _) ->
    #{params => Names};
member_meta(Names, {TypeQualifiedName, Member}, Scheme, Env) ->
    Heading = member_heading(Member, Scheme,
                             ern_types:from_root(none, ern_typecheck:type_state(Env))),
    #{params => Names,
      member => #{type => lists:last(TypeQualifiedName), name => Member,
                  heading => unicode:characters_to_binary(Heading)}}.

constructor_item(#constructor{doc = Doc, name = Name, fields = Fields}, Env) ->
    #{kind => constructor, name => Name, doc => doc_or_none(Doc),
      fields => [#{name => FieldName, type => text(annotation_text(Annotation, Env)),
                   doc => doc_or_none(FieldDoc)}
                 || #field{doc = FieldDoc, name = FieldName,
                           annotation = Annotation} <- named_fields(Fields)]}.

doc_or_none(undefined) -> none;
doc_or_none(Doc) -> Doc.

named_fields({named, Fields}) -> Fields;
named_fields(_) -> [].

text(IoList) -> unicode:characters_to_binary(IoList).

%% Report §11.4: every exported declaration, and every declaration with a
%% doc block; a `use` is none (§4.2).
documented(#module_doc{}) -> false;
documented(#use{}) -> false;
documented(Declaration) -> doc_exported(Declaration) orelse doc_of(Declaration) =/= undefined.

doc_exported(#type_declaration{export = Export}) -> Export;
doc_exported(#abstract_declaration{export = Export}) -> Export;
doc_exported(#fn_declaration{export = Export}) -> Export;
doc_exported(#let_declaration{export = Export}) -> Export;
doc_exported(#foreign_type_declaration{export = Export}) -> Export;
doc_exported(#alias_declaration{export = Export}) -> Export;
doc_exported(#foreign_fn_declaration{export = Export}) -> Export.

doc_of(#type_declaration{doc = Doc}) -> Doc;
doc_of(#abstract_declaration{doc = Doc}) -> Doc;
doc_of(#fn_declaration{doc = Doc}) -> Doc;
doc_of(#let_declaration{doc = Doc}) -> Doc;
doc_of(#foreign_type_declaration{doc = Doc}) -> Doc;
doc_of(#alias_declaration{doc = Doc}) -> Doc;
doc_of(#foreign_fn_declaration{doc = Doc}) -> Doc.

%% The declaration as its page shows it (report §11.4): a function's head,
%% each parameter named beside its type, and a `let`'s type, from their
%% schemes, with the restrictions and the requirement every printed type
%% shows (§11.5, §9.4); the declaration itself for the type forms, an
%% abstract type without its representation, each alias a type form names
%% written as its expansion, in an alias's own body too (§3.12).
signature(#fn_declaration{name = Name, params = Params, scheme = Scheme}, Prefix, Env) ->
    head(Prefix, Name, Params, Scheme, Env);
signature(#let_declaration{name = Name, scheme = Scheme}, Prefix, Env) ->
    text([Prefix, atom_to_list(Name), " : ",
          ern_types:format_scheme(Scheme, ern_typecheck:type_state(Env))]);
signature(#foreign_fn_declaration{name = Name, params = Params, scheme = Scheme}, Prefix,
          Env) ->
    head(Prefix, Name, Params, Scheme, Env);
signature(#type_declaration{} = Declaration, _, Env) ->
    type_text(Declaration, Env);
signature(#alias_declaration{name = Name, params = Params, body = Body}, _, Env) ->
    laid_out(["type alias ", atom_to_list(Name), params_text(Params), " = ",
              annotation_text(Body, Env)]);
signature(#abstract_declaration{declaration = #type_declaration{name = TypeName, params = Params,
                                                                derives = Derives}},
          _, _) ->
    %% report §11.4: an abstract type's declaration without its
    %% constructors, ending in its `derives`
    text(["abstract type ", atom_to_list(TypeName), params_text(Params), derives_text(Derives)]);
signature(#foreign_type_declaration{name = Name, params = Params, equality = Equality}, _, _) ->
    %% report §4.7: a parameter that requires equality is written `k=`
    text(["foreign type ", atom_to_list(Name),
          params_text([case Written of
                           true -> list_to_atom(atom_to_list(Param) ++ "=");
                           false -> Param
                       end || {Param, Written} <- lists:zip(Params, Equality)])]).

%% Report §11.4: a function's head, `List.take(list : List(a), count : Int)
%% : List(a)`, each parameter named beside its type (written_params/1).
head(Prefix, Name, Params, Scheme, Env) ->
    Names = written_params(ern_typecheck:param_names(Params)),
    {Head, Marked, Rest} = ern_types:format_call(Scheme, Names, length(Names),
                                                 ern_typecheck:type_state(Env)),
    text([Prefix, atom_to_list(Name), Head, Marked, Rest]).

%% Report §11.4, §11.6: the declaration whole, its `derives` among it, as
%% `ern format` lays it out; a type with no constructor ends after its
%% parameters (§3.5).
type_text(#type_declaration{name = Name, params = Params, constructors = Constructors,
                            derives = Derives}, Env) ->
    laid_out(["type ", atom_to_list(Name), params_text(Params),
              [[" = ", lists:join(" | ", [constructor_text(Constructor, Env)
                                          || Constructor <- Constructors])]
               || Constructors =/= []],
              derives_text(Derives)]).

laid_out(Source) ->
    {ok, Laid} = ern_format:format(unicode:characters_to_binary(Source)),
    string:trim(Laid, trailing, "\n").

%% Report §11.4, §3.12: an annotation as a page writes it, each alias it
%% names as its expansion.
annotation_text(Annotation, Env) ->
    ern_ast:type_text(ern_typecheck:expanded(Annotation, Env), resolved).

derives_text(undefined) -> "";
derives_text({Word, _}) -> [" derives ", atom_to_list(Word)].

params_text([]) -> "";
params_text(Params) -> ["(", lists:join(", ", [atom_to_list(Param) || Param <- Params]), ")"].

constructor_text(#constructor{name = Name, fields = none}, _Env) ->
    atom_to_list(Name);
constructor_text(#constructor{name = Name, fields = {positional, Annotation}}, Env) ->
    [atom_to_list(Name), "(", annotation_text(Annotation, Env), ")"];
constructor_text(#constructor{name = Name, fields = {named, Fields}}, Env) ->
    [atom_to_list(Name), "(",
     lists:join(", ",
                [[atom_to_list(FieldName), " : ", annotation_text(Annotation, Env)]
                 || #field{name = FieldName, annotation = Annotation} <- Fields]),
     ")"].

