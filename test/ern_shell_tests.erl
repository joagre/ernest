%% The shell (report §11.2): sessions in line mode, a file of inputs against
%% a file of expected output, which is what the design note calls a session
%% golden test, and the keys, the region, completion and documentation
%% driven through the pseudo-terminal harness, `test/ern_pty.erl`.
-module(ern_shell_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("kernel/include/file.hrl").
-include_lib("builder/include/ern_build.hrl").

%% report §11.2, §11.5: an expression prints its value and its type, one of
%% type Unit prints nothing, an input that does not check shows the error
%% `ern build` shows, and a fault is reported without ending the session; a
%% `let` binds for the inputs after it and `it` is the last value; an input
%% declares what a module may, a later declaration of a name shadowing the
%% one before it, and what it declared is printed a line for each; and
%% report §4.4, an abstract type's constructor is the input's that declared
%% it.
%%
%% The commands are here too: `:type`, `:browse`, `:doc`, `:help`,
%% `:forget`, `:bindings`, `:set` with the depth and the length a value is
%% printed to, a prefix of any of them, a prefix that begins two names
%% refused with both, and `:help` in alphabetical order; `:load` refusing a
%% name that is not a module's and one it cannot find, each on a line of its
%% own, and answering a standard library module as in scope already
session_test_() ->
    ern_harness:counted_test({waits, 1}, fun session/0).

session() ->
    {0, Output} = ern_pty:sh(alone("../bin/ern shell") ++ " < fixtures/session/basic.in"),
    {ok, Expected} = file:read_file("fixtures/session/basic.out"),
    ?assertEqual(Expected, Output).

%% report §11.2: `:type` shows an expression's type and refuses a `let` and a
%% declaration, whatever the `let` binds. A regression test: `:type let _ =
%% 1`, which declares no name, was answered as an expression
type_refuses_a_let_test_() ->
    ern_harness:counted_test({waits, 1}, fun type_refuses_a_let/0).

type_refuses_a_let() ->
    {0, Output} = line_session(":type let _ = 1\n:type let x = 1\n:type type T = T\n:type 1\n"),
    ?assertEqual(3, ern_pty:count(
        Output, <<":type takes an expression, and a `let`, a declaration or a `use`"
                  " is not one">>)),
    has(Output, <<"1 : Int">>).

%% report §11.5, §5.2, §5.4: at the prompt as in a module, a call whose
%% callee has the type Unit has the help that says statements are
%% separated by `;`, as where a statement's `;` is left out before a
%% parenthesized expression
unit_callee_test_() ->
    ern_harness:counted_test({waits, 1}, fun unit_callee/0).

unit_callee() ->
    {0, Output} = line_session("{ Io.println(\"a\") (1 + 2) * 3 }\n"),
    has(Output, <<"input 1:1:3: [not-a-function] the callee is not a function; it has type"
                  " Unit">>),
    has(Output, <<"= help: statements are separated by `;`">>).

%% report §4.8, §11.2: a `receive` in an input, whose message type is not
%% determined, names no function, and has the annotation's help, while
%% one in a `fn` the input declares names that `fn`. A regression test:
%% the input's named the function the shell compiles it into
receive_in_an_input_test_() ->
    ern_harness:counted_test({waits, 1}, fun receive_in_an_input/0).

receive_in_an_input() ->
    {0, Output} = line_session("{ let m = receive { x -> x }; m.field }\n"
                               "fn get() = { let m = receive { x -> x }; m.field }\n"),
    has(Output, <<"input 1:1:33: [undetermined-type] the type whose field field is read is not"
                  " determined\n">>),
    has(Output, <<"= help: annotate the local, `let m : ... = ...`, or match the message with a"
                  " constructor's pattern">>),
    has(Output, <<"input 2:1:44: [undetermined-type] the type whose field field is read is not"
                  " determined in get\n">>),
    has(Output, <<"= help: give get its mailbox type, `receiving ...`, or match the message"
                  " with a constructor's pattern">>),
    ?assertEqual(nomatch, binary:match(Output, <<"$input">>)).

%% report §11.2's **Inputs**, **Printing** and **Scope**, §4.2: a `use` at the
%% prompt is the session's and prints as `use` and its target; a later
%% input, a declaration among them, names the target by its last segment,
%% and a name written whole where the `use` names it shorter is refused as
%% a module's is. A later `use` of that segment replaces the earlier, and a
%% declaration made under the earlier keeps what it named. An input that
%% begins with a `use` holds no `let` and no expression, so the refusal of
%% what follows its `use`s, or a declaration after them, names no `let`;
%% and `use` alone is an expression. And **Loading and reloading**: a `use`
%% whose target names no module in scope is refused as `:browse` refuses
%% it, with the `:load` that would put it there; written with the fix,
%% where it said the module was not under the source root
use_inputs_test_() ->
    ern_harness:counted_test({waits, 1}, fun use_inputs/0).

use_inputs() ->
    {0, Output} = source_root_session(use_root(), [":load Lib.Box\n:load Other.Box\n",
                                                   "use Lib.Box\n",
                                                   "Box.seal(1)\n",
                                                   "fn g() : Int = Box.seal(2)\n",
                                                   "Lib.Box.seal(1)\n",
                                                   "use Other.Box\n",
                                                   "Box.seal(1)\n",
                                                   "g()\n",
                                                   "use Lib.Box let x = 1\n",
                                                   "use Lib.Box 1 + 1\n",
                                                   "use\n",
                                                   "use Far.Away\n",
                                                   "use Lib.Box type T = A 1\n"]),
    has(Output, <<"> use Lib.Box\n> 2 : Int\n> g : () -> Int\n">>),
    has(Output, <<"[overqualified-name] Lib.Box.seal is written longer than its shortest"
                  " resolving form">>),
    has(Output, <<"= help: write `Box.seal`">>),
    has(Output, <<"> use Other.Box\n> 101 : Int\n> 3 : Int\n">>),
    has(Output, <<"input 10:1:13: [let-beside-declaration]">>),
    %% the log's *The Head's Refusal Names `use`*: after an input's `use`s a
    %% `use` may stand, and the refusal names it, and no `let`
    has(Output, <<"input 11:1:13: [unexpected-token] expected a `use` or a declaration (`export`,"
                  " `type`, `abstract`, `fn`, `foreign`) instead of the integer `1`">>),
    has(Output, <<"input 14:1:24: [unexpected-token] expected a declaration (`export`, `type`,"
                  " `abstract`, `fn`, `foreign`) instead of the integer `1`">>),
    has(Output, <<"input 12:1:1: [unknown-name] unknown name use">>),
    has(Output, <<"[unknown-module] no module Far.Away is in scope\n">>),
    has(Output, <<"= help: :load Far.Away puts it in scope">>).

%% report §11.2's **Commands**: `:bindings` lists the session's `use`s, as an
%% input prints one, before what it declares; `:type` reads a name through
%% them and refuses a `use`; `:forget` of a `use`'s last segment forgets
%% the `use`, after which the segment names what it named before, and
%% `:forget *` every `use`
use_commands_test_() ->
    ern_harness:counted_test({waits, 1}, fun use_commands/0).

use_commands() ->
    {0, Output} = source_root_session(use_root(), [":load Lib.Box\n:load Net.Http\n",
                                                   "use Net.Http\n",
                                                   "use Lib.Box\n",
                                                   "fn g() : Int = 1\n",
                                                   ":bindings\n",
                                                   ":type Box.seal\n",
                                                   ":type use Lib.Box\n",
                                                   ":forget Box\n",
                                                   ":bindings\n",
                                                   "Box.seal(1)\n",
                                                   ":forget *\n",
                                                   ":bindings\n"]),
    has(Output, <<"> use Lib.Box\nuse Net.Http\ng : () -> Int\n">>),
    has(Output, <<"> Box.seal : (Int) -> Int\n">>),
    has(Output, <<":type takes an expression, and a `let`, a declaration or a `use` is not one">>),
    has(Output, <<"> use Net.Http\ng : () -> Int\n">>),
    has(Output, <<"[unknown-name] unknown name Box.seal">>),
    has(Output, <<"> the session declares nothing yet\n">>).

%% report §11.2's **Commands**, **Scope** and **Printing**: `:browse` and
%% `:doc` read a first segment through the session's `use`s, and write
%% each name in the session's names, which a `use` shortens: `:browse`'s
%% lines, `:doc`'s heading and declaration, a type, and what `:doc` of a
%% namespace lists, where a doc block's text stays as written; and
%% `:browse` of a namespace that is no module's lists the modules under it,
%% each by its name in the session. Written with the fix, where the names
%% were written whole
use_browse_and_doc_test_() ->
    ern_harness:counted_test({waits, 1}, fun use_browse_and_doc/0).

use_browse_and_doc() ->
    {0, Output} = source_root_session(use_root(), [":load Lib.Box\n:load Net.Http\n",
                                                   ":browse Net\n",
                                                   "use Lib.Box\n",
                                                   ":browse Box\n",
                                                   ":doc Box.seal\n",
                                                   ":doc Box\n",
                                                   ":doc Box.Key\n",
                                                   "Box.Key(n = 1)\n",
                                                   ":doc Lib\n",
                                                   "use Net.Http\n",
                                                   ":browse Net\n"]),
    has(Output, <<"> Net.Http\n">>),
    has(Output, <<"> type Box.Key = Key(n : Int)\nBox.seal(x : Int) : Int\n">>),
    has(Output, <<"> Box.seal\n\n    Box.seal(x : Int) : Int\n\nSeals it.\n">>),
    has(Output, <<"A box under Lib.">>),
    has(Output, <<"> Box.Key\n\n">>),
    has(Output, <<" : Box.Key\n">>),
    has(Output, <<"> namespace Lib\n\n">>),
    has(Output, <<"`Box.seal : (Int) -> Int`">>),
    has(Output, <<"> Http\n">>),
    lacks(Output, <<"Lib.Box.seal(">>).

%% report §11.2's **Scope**, §4.2: a `use` of the session's hides the root's
%% module of its last segment, and a name unknown under its target, in an
%% input and in a command, has the help that names `:forget`, after which
%% the root's module is reached again
use_hides_test_() ->
    ern_harness:counted_test({waits, 1}, fun use_hides/0).

use_hides() ->
    {0, Output} = source_root_session(use_root(), [":load Lib.Box\n:load Box\n",
                                                   "use Lib.Box\n",
                                                   "Box.open(1)\n",
                                                   ":doc Box.open\n",
                                                   ":forget Box\n",
                                                   "Box.open(1)\n"]),
    Help = <<"Box here is Lib.Box, which the session's `use` names; :forget Box reaches the"
             " root's Box">>,
    has(Output, <<"[unknown-name] unknown name Lib.Box.open">>),
    has(Output, <<"= help: ", Help/binary>>),
    has(Output, <<"> no documentation for Box.open; ", Help/binary, "\n">>),
    has(Output, <<"> 2 : Int\n">>).

%% report §11.2's **Scope**, **Loading and reloading** and **Commands**,
%% written with the fix: under an input's own `use` that hides the root's
%% module, the help is a module's, where it named the session's `use` and
%% `:forget`; under the session's, the `:load` that puts a name in scope
%% stands in place of the hiding help, in an input, `:doc` and `:browse`;
%% `:load` of a name under a `use`'s last segment names the name whole;
%% `:browse` alone leaves out the module the `use` hides; and `:forget` of
%% a name under which the session holds nothing is refused so
use_load_help_first_test_() ->
    ern_harness:counted_test({waits, 1}, fun use_load_help_first/0).

use_load_help_first() ->
    {0, Output} = source_root_session(use_root(), [":load Lib.Box\n:load Other.Box\n",
                                                   ":load Box\n",
                                                   "use Other.Box fn h() : Int ="
                                                   " Box.open(1)\n",
                                                   "use Lib.Box\n",
                                                   "Box.Sub.f()\n",
                                                   ":doc Box.Sub.f\n",
                                                   ":browse Box.Sub\n",
                                                   ":load Box.Sub\n",
                                                   ":browse\n",
                                                   ":forget Box\n",
                                                   ":forget Box\n"]),
    has(Output, <<"= help: Box here is Other.Box, which this input's `use` names; drop the"
                  " `use` to reach the root's Box\n">>),
    has(Output, <<"[unknown-name] unknown name Lib.Box.Sub.f">>),
    has(Output, <<"= help: :load Lib.Box.Sub puts it in scope\n">>),
    has(Output, <<"> no documentation for Box.Sub.f; :load Lib.Box.Sub puts it in scope\n">>),
    has(Output, <<"> no module Box.Sub is in scope; :load Lib.Box.Sub puts it in scope\n">>),
    has(Output, <<" or on the load path; :load takes a name whole, :load Lib.Box.Sub\n">>),
    has(Output, <<"\nBool\nBytes\n">>),
    has(Output, <<"> the session holds nothing under the name Box\n">>).

%% report §11.5, §11.2's **Scope**: a `use` whose target names a type, under
%% a `use` of the session's that gives that name already, has the help that
%% writes the name the session's `use` gives it. Written with the fix
use_of_a_type_under_the_sessions_test_() ->
    ern_harness:counted_test({waits, 1}, fun use_of_a_type_under_the_sessions/0).

use_of_a_type_under_the_sessions() ->
    {0, Output} = source_root_session(use_root(), [":load Lib.Box\n",
                                                   "use Lib.Box\n",
                                                   "use Lib.Box.Key\n"]),
    has(Output, <<"[use-of-declaration] Lib.Box.Key is a type, which no `use` names\n">>),
    has(Output, <<"= help: `Box.Key` names it\n">>).

%% report §11.5, §11.2's **Scope**: an unknown type that is the last
%% segment of a `use` of the session's, whose target names a type another
%% module exports too, has the help that writes that type
use_shares_a_type_name_test_() ->
    ern_harness:counted_test({waits, 1}, fun use_shares_a_type_name/0).

use_shares_a_type_name() ->
    Dir = ern_helpers:tmp("ern_use_"),
    Files = [{"shop.ern", "export type Order = Order(id : Int)\n"},
             {"shop/order.ern", "export fn parse(text : String) : Shop.Order ="
                                " Shop.Order(id = String.size(text))\n"}],
    lists:foreach(fun({File, Text}) ->
                          Path = filename:join(Dir, File),
                          ok = filelib:ensure_dir(Path),
                          ok = file:write_file(Path, Text)
                  end, Files),
    {0, Output} = source_root_session(Dir, [":load Shop.Order\n", "use Shop.Order\n",
                                            "let order : Order = Order.parse(\"x\")\n"]),
    has(Output, <<"input 3:1:13: [unknown-name] unknown type Order\n">>),
    has(Output, <<"= help: write `Shop.Order`; the `use` names the module\n">>).

%% report §11.2's **Commands** and **Scope**: `:doc` of a type the session
%% declares beside a `use` of its name shows the type and the head of the
%% module the `use` names, and not the root's module of that name, which
%% the `use` hides. A regression test: the root's head was shown
use_doc_of_a_session_type_test_() ->
    ern_harness:counted_test({waits, 1}, fun use_doc_of_a_session_type/0).

use_doc_of_a_session_type() ->
    {0, Output} = source_root_session(use_root(), [":load Lib.Box\n:load Box\n",
                                                   "use Lib.Box\n",
                                                   "type Box = Box(Int)\n",
                                                   ":doc Box\n"]),
    has(Output, <<"    type Box = Box(Int)\n\nErnest module Lib.Box\n\nA box under Lib.\n">>),
    lacks(Output, <<"Ernest module Box\n">>).

%% report §11.2's **Loading and reloading**: `:reload` compiles a declaration
%% of the session's again under the session's `use`s as they stood at its
%% input, though a later `use` replaced the one it was written under
use_reload_test_() ->
    ern_harness:counted_test({waits, 1}, fun use_reload/0).

use_reload() ->
    Dir = use_root(),
    {0, Output} = source_root_session(Dir, [":load Lib.Box\n:load Other.Box\n",
                                            "use Lib.Box\n",
                                            "fn g() : Int = Box.seal(1)\n",
                                            "use Other.Box\n",
                                            write_source(Dir, "lib/box.ern",
                                                         "export fn seal(x : Int) : Int ="
                                                         " x + 10\n"),
                                            ":reload\n",
                                            "g()\n",
                                            "Box.seal(1)\n"]),
    has(Output, <<"Lib.Box, compiled again\ninput 4, compiled again\n> 11 : Int\n"
                  "> 101 : Int\n">>).

%% report §11.2's **Completion** and **Scope**: after a `use`'s last segment
%% and its dot the names under its target complete; `:forget` and
%% `:browse` complete the last segments of the session's `use`s, whole and
%% listed as the `use` prints; and `Shift-Tab` inside a call reads the
%% callee through the `use`, its signature shown as the call writes it
use_completion_test_() ->
    ern_harness:counted_test({waits, 9}, fun use_completion/0).

use_completion() ->
    Bytes = pty(alone("../bin/ern shell --source-root " ++ use_root()),
                [{expect, "> "},
                 {send, hex(":load Lib.Box\r")},
                 {expect, "compiled from"},
                 {send, hex("use Lib.Box\r")},
                 %% inputs run in order: the answer to `2` comes once the
                 %% `use` is the session's
                 {send, hex("2\r")},
                 {expect, "2 : Int"},
                 {expect, "> "},
                 {send, hex("Box.se") ++ "09"},
                 {expect, "Box.seal : (Int) -> Int"},
                 {send, "03"},
                 {send, hex(":forget B") ++ "09"},
                 {expect, "> :forget Box"},
                 {send, "03"},
                 {send, hex(":browse Bo") ++ "09"},
                 {expect, "Bool"},
                 {send, "03"},
                 {send, hex("Box.seal(") ++ "1b5b5a"},
                 {expect, "Box.seal(x : Int) : Int"},
                 {send, "03"},
                 {send, "04"}],
                {40, 100}),
    has(Bytes, <<"> :forget Box\r\nuse Lib.Box">>),
    has(Bytes, <<"\r\nBool\r\nuse Lib.Box">>).

%% A source root for the tests of `use` at the prompt (report §11.2):
%% `Lib.Box` and `Other.Box`, which a `use` names by `Box`, a module `Box`
%% at the root, which such a `use` hides, `Net.Http`, above which no module
%% `Net` stands, and `Far.Away` and `Lib.Box.Sub`, which no test loads.
use_root() ->
    Dir = ern_helpers:tmp("ern_use_"),
    Files = [{"lib/box.ern", "//! A box under Lib.\n\n/// Seals it.\n"
                             "export fn seal(x : Int) : Int = x + 1\n\n"
                             "export type Key = Key(n : Int)\n"},
             {"other/box.ern", "export fn seal(x : Int) : Int = x + 100\n"},
             {"box.ern", "export fn open(x : Int) : Int = x * 2\n"},
             {"net/http.ern", "export fn parse(s : String) : String = s\n"},
             {"far/away.ern", "export fn f() : Int = 7\n"},
             {"lib/box/sub.ern", "export fn f() : Int = 3\n"}],
    lists:foreach(fun({File, Text}) ->
                          Path = filename:join(Dir, File),
                          ok = filelib:ensure_dir(Path),
                          ok = file:write_file(Path, Text)
                  end, Files),
    Dir.

%% report §11.2, §2.3: `:type` checks its expression as an input is and
%% takes no input's number, so that it makes no name of the host's: the
%% declaring input after three of them is the session's second module,
%% `ern@$input1_2`, the first being the foreign function's that asks.
%% Written before the fix, each `:type` having taken a number and made
%% its module's name
type_takes_no_number_test_() ->
    ern_harness:counted_test({waits, 1}, fun type_takes_no_number/0).

type_takes_no_number() ->
    {0, Output} = line_session(["foreign fn held(name : Foreign.Term) : Bool =",
                                " \"erlang:module_loaded/1\"\n",
                                ":type 1 + 1\n:type [2]\n:type Fs.stat\n", "fn f() : Int = 1\n",
                                "held(Foreign.term(Foreign.atom(\"ern@$input1_2\")))\n"]),
    has(Output, <<"> true : Bool\n">>).

%% report §11.2, §5: a `let` at the prompt binds as a block's `let` does, so
%% an initializer that names its own name, which no earlier input bound,
%% depends on itself, the help naming the `fn` that recurs, with `=` and
%% with `<-`; one an earlier input bound sees that binding. A regression
%% test: the use was an unknown name; it does not cover a startup file's
%% `let`, nor a name a reload forgot
prompt_let_depends_on_itself_test_() ->
    ern_harness:counted_test({waits, 1}, fun prompt_let_depends_on_itself/0).

prompt_let_depends_on_itself() ->
    {0, Output} = line_session("let f = fn(n : Int) = f(n)\n"
                               "let g <- Some(fn() = g)\n"
                               "let x = 1\nlet x = x + 1\nx\n"),
    has(Output, <<"input 1:1:1: [cyclic-initializer] the initializer of f depends on"
                  " itself\n1 | let f = fn(n : Int) = f(n)\n"
                  "  | ^^^^^^^^^^^^^^^^^^^^^^^^^^\n"
                  "  | = help: a recursive function is declared"
                  " with `fn f(...) = ...`">>),
    has(Output, <<"input 2:1:1: [cyclic-initializer] the initializer of g depends on"
                  " itself">>),
    has(Output, <<"> x : Int\n> x : Int\n> 2 : Int\n">>).

%% report §11.2: `:bindings`, `:browse` and completion write a foreign type
%% as its declaration does, and a built-in type with no keyword. A
%% regression test: a foreign type was written `type`
foreign_type_listed_test_() ->
    ern_harness:counted_test({waits, 8}, fun foreign_type_listed/0).

foreign_type_listed() ->
    {0, Output} = line_session("foreign type Handle\n:bindings\n"),
    has(Output, <<"> foreign type Handle\n"
                  "> foreign type Handle\n">>),
    %% each step waits for what only the answer holds, the listing among them
    Bytes = pty(alone("../bin/ern shell"),
                [{expect, "> "},
                 {send, hex("foreign type Handle\r")},
                 %% inputs run in order: the answer to `1` comes once the
                 %% declaration has run, which its echo does not show
                 {send, hex("1\r")},
                 {expect, "1 : Int"},
                 {expect, "> "},
                 {send, hex("let x : H") ++ "09"},
                 {expect, "foreign type Handle"},
                 {send, "03"},
                 {expect, "> "},
                 {send, hex("let x : In") ++ "09"},
                 {expect, "type Int"},
                 {send, "03"},
                 {send, "04"}],
                {60, 90}),
    lacks(Bytes, <<"foreign type Int">>).

%% report §3.12, §11.2: an alias at the prompt. `type alias P` is no whole
%% input, and the line after it finishes it. A declared alias is printed
%% with `type alias` and its name, in `:bindings` too, and a printed type
%% writes the expansion (§11.5). An alias the session declares again
%% stands for its new body in later inputs, and an earlier input keeps the
%% type it had; a type a later input declares again leaves an alias naming
%% the one it named. `abstract` on an alias is refused, its help without
%% `export`; an alias named as a value is an unknown constructor with the
%% alias's help; an alias takes no member; and `:doc` writes the alias
%% whole (§11.4)
alias_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun alias_at_the_prompt/0).

alias_at_the_prompt() ->
    {0, Output} = line_session(["type alias Pair(a) = #(a, a)\n",
                                "type alias P\n= Int\n",
                                "let x : Pair(Int) = #(1, 2)\n",
                                "fn f(p : Pair(String)) : P = 1\n",
                                ":bindings\n",
                                "type alias P = String\n",
                                "fn g(s : P) : P = s\n",
                                ":type f\n",
                                "type T = A | B\n",
                                "type alias U = T\n",
                                "type T = C\n",
                                "fn h(u : U) : U = u\n",
                                "abstract type alias Q = Int\n",
                                "P(1)\n",
                                "fn Pair.+(a : Pair(Int), b : Pair(Int)) : Pair(Int) = a\n",
                                "/// Two of one.\n", "type alias Two(a) = #(a, a)\n",
                                ":doc Two\n"]),
    has(Output, <<"> type alias Pair\n"
                  "> ... type alias P\n"
                  "> x : #(Int, Int)\n"
                  "> f : (#(String, String)) -> Int\n"
                  "> type alias P\ntype alias Pair\nf : (#(String, String)) -> Int\n"
                  "x : #(Int, Int)\n">>),
    has(Output, <<"> g : (String) -> String\n"
                  "> f : (#(String, String)) -> Int\n">>),
    has(Output, <<"> h : ($Input9.T) -> $Input9.T\n">>),
    has(Output, <<"input 13:1:1: [abstract-hides-nothing] Q is an alias, which has no constructor"
                  " for `abstract` to hide\n">>),
    has(Output, <<"  | = help: a type that hides what it holds has a constructor,"
                  " `abstract type Q = Q(...)`\n">>),
    has(Output, <<"input 14:1:1: [unknown-name] unknown constructor P\n">>),
    has(Output, <<"  | = help: P is an alias of String, and has no constructor\n">>),
    has(Output, <<"input 15:1:4: [alias-member] Pair is an alias, and takes no member\n">>),
    has(Output, <<"\n    type alias Two(a) = #(a, a)\n\nTwo of one.\n">>).

%% report §11.2: completion offers an alias where a type stands, and lists
%% a lone one with `type alias`
alias_listed_test_() ->
    ern_harness:counted_test({waits, 5}, fun alias_listed/0).

alias_listed() ->
    Bytes = pty(alone("../bin/ern shell"),
                [{expect, "> "},
                 {send, hex("type alias Pairing(a) = #(a, a)\r")},
                 %% inputs run in order: the answer to `1` comes once the
                 %% declaration has run, which its echo does not show
                 {send, hex("1\r")},
                 {expect, "1 : Int"},
                 {expect, "> "},
                 {send, hex("let x : Pairi") ++ "09"},
                 {expect, "type alias Pairing"},
                 {send, "03"},
                 {send, "04"}],
                {60, 90}),
    has(Bytes, <<"let x : Pairing">>).

%% report §3.12, §11.2, §11.5: at the prompt, an alias a loaded module
%% keeps private is refused as private, with the help that exports it, and
%% so are a private type that no exported declaration names, which the
%% interface does not carry, and its constructor; an exported alias over
%% the module's exported type stands for its expansion
private_alias_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun private_alias_at_the_prompt/0).

private_alias_at_the_prompt() ->
    Dir = ern_helpers:tmp("ern_private_alias_"),
    ok = file:write_file(filename:join(Dir, "plain.ern"),
                         ["type alias Mat3 = List(Int)\n", "type Secret = Secret(Int)\n",
                          "export type Msg = Inc | Get\n",
                          "export type alias Msgs = List(Msg)\n",
                          "export fn size(rows : Mat3) : Int = List.size(rows)\n"]),
    {0, Output} = source_root_session(Dir, [":load Plain\n", "fn a(m : Plain.Mat3) : Int = 1\n",
                                            "fn b(s : Plain.Secret) : Int = 1\n",
                                            "Plain.Secret(1)\n",
                                            "let ms : Plain.Msgs = [Plain.Inc]\n",
                                            ":type Plain.size\n"]),
    has(Output, <<":1:10: [private-name] Plain.Mat3 is an alias Plain keeps private\n">>),
    has(Output, <<"  | = help: `export type alias Mat3` in Plain exports it\n">>),
    has(Output, <<":1:10: [private-name] Plain.Secret is a type Plain keeps private\n">>),
    has(Output, <<"  | = help: `export type Secret` in Plain exports it\n">>),
    has(Output, <<":1:1: [private-name] Plain.Secret is a constructor of Plain.Secret, a type Plain"
                  " keeps private\n">>),
    has(Output, <<"> ms : List(Plain.Msg)\n">>),
    has(Output, <<"> Plain.size : (List(Int)) -> Int\n">>).

%% report §11.5, §11.2, §3.11: at the prompt, a refusal of a value bound to
%% its node that names a foreign type a loaded module keeps private, held
%% as the representation of its abstract type, says so; one that names a
%% foreign type the session declares, which is the session's own, does not,
%% and names it plain, as §11.5 names a type the session declares. A
%% regression test of the name: it was written in the input's internal
%% namespace, `$Input1_1.Own`
private_foreign_type_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun private_foreign_type_at_the_prompt/0).

private_foreign_type_at_the_prompt() ->
    Dir = ern_helpers:tmp("ern_private_foreign_"),
    ok = file:write_file(filename:join(Dir, "plain.ern"),
                         ["foreign type HostMatrix\n",
                          "export abstract type Matrix = Matrix(host : HostMatrix)\n"]),
    Computes = fun(Name, Type) ->
                   "fn " ++ Name ++ "(m : " ++ Type ++ ") : Unit ="
                   " { let _ = Peer.compute(\"p\", fn() = { let _ = m; 1 }, 5000); Unit }\n"
               end,
    {0, Output} = source_root_session(Dir, [":load Plain\n", Computes("f", "Plain.Matrix"),
                                            "foreign type Own\n",
                                            "type Box = Box(own : Own)\n",
                                            Computes("g", "Box")]),
    has(Output, <<":1:78: [node-bound-value] the function Peer.compute runs captures m, whose type"
                  " Plain.Matrix is bound to its node, since it holds a value of the foreign type"
                  " Plain.HostMatrix, which Plain keeps private\n">>),
    has(Output, <<":1:69: [node-bound-value] the function Peer.compute runs captures m, whose type"
                  " Box is bound to its node, since it holds a value of the foreign type Own\n">>).

%% report §3.12, §11.2: `:reload` compiles again an alias of the session
%% whose expansion names a type the reload changes, a declaration that
%% names an alias whose body the reload changes, an alias and a
%% declaration that name an alias the reload compiles again, and an alias
%% that names a type of the session the reload compiles again, each against
%% the new versions; a declaration that names none of them is not
reload_through_aliases_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_through_aliases/0).

reload_through_aliases() ->
    Dir = ern_helpers:tmp("ern_reload_aliases_"),
    Counter = fun(Changed) ->
                      ["export type Msg = Inc | Get", [" | Reset" || Changed], "\n",
                       "export type alias Pair = #(Int, ", [case Changed of
                                                                 true -> "String";
                                                                 false -> "Int"
                                                             end], ")\n"]
              end,
    ok = file:write_file(filename:join(Dir, "counter.ern"), Counter(false)),
    {0, Output} = source_root_session(Dir, [":load Counter\n",
                                            "type alias M = Counter.Msg\n",
                                            "fn two(p : Counter.Pair) : Int = 2\n",
                                            "type alias W = M\n",
                                            "fn use(w : W) : Int = 1\n",
                                            "fn plain(n : Int) : Int = n\n",
                                            "type S = S(Counter.Msg)\n",
                                            "type alias A = S\n",
                                            "fn mk() : A = S(Counter.Inc)\n",
                                            write_source(Dir, "counter.ern", Counter(true)),
                                            ":reload\n",
                                            ":type two\n",
                                            ":type use\n",
                                            "use(Counter.Reset)\n",
                                            "mk()\n"]),
    has(Output, <<"Counter, compiled again\ninput 2, compiled again\ninput 3, compiled again\n"
                  "input 4, compiled again\ninput 5, compiled again\ninput 7, compiled again\n"
                  "input 8, compiled again\ninput 9, compiled again\n">>),
    lacks(Output, <<"input 6, compiled again">>),
    has(Output, <<"> two : (#(Int, String)) -> Int\n"
                  "> use : (Counter.Msg) -> Int\n"
                  "> 1 : Int\n"
                  "> S(Counter.Inc) : S\n">>).

%% report §11.2, §2.3: inside a call of a function whose name begins with
%% `_`, `Shift-Tab` shows its signature; only a capital begins a
%% constructor's name. A regression test: the callee was taken for a
%% constructor, and nothing was shown
underscore_signature_test_() ->
    ern_harness:counted_test({waits, 4}, fun underscore_signature/0).

underscore_signature() ->
    Bytes = pty(alone("../bin/ern shell"),
                [{expect, "> "},
                 {send, hex("fn _twice(n : Int) : Int = n * 2\r")},
                 {expect, "_twice : (Int) -> Int"},
                 {send, hex("_twice(") ++ "1b5b5a"},
                 {expect, "_twice(n : Int) : Int"},
                 {send, "03"},
                 {send, "04"}],
                {60, 90}),
    has(Bytes, <<"_twice(n : Int) : Int">>).

%% report §11.2's **Documentation**, Appendix E.0 shape rule 6: the brief of a
%% declaration without a `since` of its own shows its module's version, a
%% member of a module's type among them, whatever its text says, as its
%% page's *Since* line writes it, a package's module's with the package's
%% name before it and a standard library module's without (§11.4); and its
%% page pressed again is the one `:doc` shows, with no version added. A
%% regression test: a member `Shape.Point.compare` showed none, its module
%% sought one segment back, a declaration whose text held `*Since ` showed
%% none, the page searched for the words, the page pressed again had the
%% module's version appended, and a package's module's brief wrote its
%% version as Ernest's own, `Since 0.4.0.`
brief_module_version_test_() ->
    ern_harness:counted_test({waits, 7}, fun brief_module_version/0).

brief_module_version() ->
    Dir = ern_helpers:tmp("ern_brief_version_"),
    ok = file:write_file(filename:join(Dir, "shape.ern"),
                         ["//! Shapes.\n//!\n//! since 0.4.0\n\n",
                          "/// A point.\n",
                          "export type Point = Point(x : Int)\n\n",
                          "/// Orders points by their x.\n",
                          "export fn Point.compare(a : Point, b : Point) : Ordering =\n",
                          "    compare(a.x, b.x)\n\n",
                          "/// Quotes *Since 9.9.* in its text.\n",
                          "export fn quoted() : Int = 1\n"]),
    ShiftTab = "1b5b5a",
    Bytes = pty(alone("../bin/ern shell --source-root " ++ Dir),
                [{expect, "> "},
                 {send, hex(":load Shape\r")},
                 {expect, "compiled from"},
                 {send, hex("Shape.Point.compare") ++ ShiftTab},
                 {expect, "Orders points"},
                 {send, "03"},
                 {send, hex("Shape.quoted") ++ ShiftTab},
                 {expect, "in its text."},
                 {send, ShiftTab},                        % again: the page
                 {expect, "    Shape.quoted() : Int"},
                 {send, "03"},
                 {send, hex("List.map") ++ ShiftTab},
                 {expect, "for each element x, in order."},
                 {send, "03"},
                 {send, "04"}],
                {60, 90}),
    has(Bytes, <<"Orders points by their x.\r\nSince shape 0.4.0.">>),
    has(Bytes, <<"in its text.\r\nSince shape 0.4.0.">>),
    has(Bytes, <<"for each element x, in order.\r\nSince 0.1.0.">>),
    lacks(Bytes, <<"Since 0.4.0.">>),
    [_, Page] = binary:split(Bytes, <<"    Shape.quoted() : Int">>),
    has(Page, <<"in its text.">>),
    lacks(Page, <<"Since shape 0.4.0.">>).

%% report §11.2: `:doc` shows a module's value with the type `:type`
%% prints, its module's types qualified, and a type with its declaration as
%% written. A regression test: `:doc Fs.stat` printed the page's `Entry`
%% where `:type Fs.stat` printed `Fs.Entry`
doc_types_as_the_shell_prints_test_() ->
    ern_harness:counted_test({waits, 1}, fun doc_types_as_the_shell_prints/0).

doc_types_as_the_shell_prints() ->
    {0, Output} = line_session(":doc Fs.stat\n:type Fs.stat\n:doc Fs.Entry\n"),
    has(Output, <<"    Fs.stat(path : Path, ms : Int) :"
                  " Either(Io.Error, Fs.Entry)\n">>),
    has(Output, <<"> Fs.stat : (Path, Int) ->"
                  " Either(Io.Error, Fs.Entry)\n">>),
    has(Output, <<"    type Entry = Entry(path : Path,">>).

%% report §11.2, §11.4: `:browse` writes a function as its page's code
%% block does, each parameter's name beside its type, in the session's
%% names, each qualified where the page writes `Entry` and `list`, as
%% `:doc` and `:type` write them; and a type as its page's code block
%% does, whole, but for its own name, which is the session's
browse_in_the_session_names_test_() ->
    ern_harness:counted_test({waits, 1}, fun browse_in_the_session_names/0).

browse_in_the_session_names() ->
    {0, Output} = line_session(":browse Fs\n"),
    has(Output, <<"> type Fs.Entry = Entry(path : Path,"
                  " modified : Int, size : Int, kind : Kind,"
                  " mode : Int, user : Int)\n"
                  "abstract type Fs.FileMsg\n"
                  "type Fs.Kind = File | Directory | Link"
                  " | Other\n">>),
    has(Output, <<"\nFs.list(path : Path, ms : Int) :"
                  " Either(Io.Error, List(Fs.Entry))\n">>),
    lacks(Output, <<"\nlist(path">>).

%% report §11.2, §11.4: `:browse` writes each type of a module as its
%% page's code block writes it, whole, but for its own name, which is the
%% session's: one of constructors with named and positional fields, one
%% that derives compare, one its page lays out over two lines, an abstract
%% type and a foreign type by their heads, an abstract type's ending in its
%% `derives` (report §4.4), and a type with no constructor whole, with its
%% parameters and without (report §3.5), and an alias whole, an alias its
%% body names written as its expansion (§3.12); and `:browse Prelude` the
%% prelude's as its page writes them, `Option`, `Down` and `Never` whole
%% and a built-in type as §9.1 and §9.2 list it, `Int` and `Map(k=, v)`. A
%% regression test: each type was its name alone, `type Shapes.Shape`
browse_type_whole_test_() ->
    ern_harness:counted_test({waits, 1}, fun browse_type_whole/0).

browse_type_whole() ->
    Dir = ern_helpers:tmp("ern_browse_whole_"),
    ok = file:write_file(filename:join(Dir, "shapes.ern"),
                         "export type Shape = Dot | Circle(Float) | Box(width : Float,"
                         " height : Float)\n"
                         "export type Point = Point(x : Int, y : Int) derives compare\n"
                         "export type Drawing(a) = Drawing(shapes : List(Shape),"
                         " origin : Point, label : a, scale : Float, hidden : Bool)\n"
                         "export abstract type Stack(a) = Stack(List(a))\n"
                         "export abstract type Pile(a) = Pile(List(a)) derives equality\n"
                         "export foreign type Handle(k=, v)\n"
                         "export type Quiet\n"
                         "export type Void(a, b)\n"
                         "export type alias Pair(a) = #(a, a)\n"
                         "export type alias Points = List(Pair(Point))\n"),
    {0, Output} = source_root_session(Dir, ":load Shapes\n:browse Shapes\n:browse Prelude\n"),
    [has(Output, Said)
     || Said <- [<<"> type Shapes.Drawing(a) =\n"
                   "    Drawing(shapes : List(Shape), origin : Point, label : a, scale : Float,"
                   " hidden : Bool)\n"
                   "foreign type Shapes.Handle(k=, v)\n"
                   "type alias Shapes.Pair(a) = #(a, a)\n"
                   "abstract type Shapes.Pile(a) derives equality\n"
                   "type Shapes.Point = Point(x : Int, y : Int) derives compare\n"
                   "type alias Shapes.Points = List(#(Point, Point))\n"
                   "type Shapes.Quiet\n"
                   "type Shapes.Shape = Dot | Circle(Float) | Box(width : Float,"
                   " height : Float)\n"
                   "abstract type Shapes.Stack(a)\n"
                   "type Shapes.Void(a, b)\n">>,
                 <<"\ntype Down = Down(process : Process, reason : Reason, site : String)\n">>,
                 <<"\nInt\n">>,
                 <<"\nMap(k=, v)\n">>,
                 <<"\ntype Never\n">>,
                 <<"\ntype Option(a) = None | Some(a)\n">>]],
    lacks(Output, <<"type Int">>).

%% report §11.2, §11.4: `:browse` writes a parameter written as a pattern as
%% its page's code block does, `_ : Money`, beside one written by its name.
%% A regression test: it wrote the type alone, `toCents(Bank.Money)`
browse_pattern_parameter_test_() ->
    ern_harness:counted_test({waits, 1}, fun browse_pattern_parameter/0).

browse_pattern_parameter() ->
    Dir = ern_helpers:tmp("ern_browse_pattern_"),
    ok = file:write_file(filename:join(Dir, "bank.ern"),
                         "export type Money = Money(Int)\n"
                         "export fn toCents(Money(cents)) : Int = cents\n"
                         "export fn scaled(Money(cents), factor : Int) : Money ="
                         " Money(cents * factor)\n"),
    {0, Output} = source_root_session(Dir, ":load Bank\n:browse Bank\n"),
    [has(Output, Said)
     || Said <- [<<"\nBank.toCents(_ : Bank.Money) : Int\n">>,
                 <<"\nBank.scaled(_ : Bank.Money, factor : Int) : Bank.Money\n">>]].

%% report §11.2, §11.4, §5.10: `:browse` and `:doc` write a parameter written
%% as a pattern as its page's code block does, by the name its `as` gives
%% the whole, `money : Bank.Money`, and `_ : Bank.Money` where it has none, a
%% module's function and one the session declares alike. A regression test:
%% `:doc` wrote the type alone, `Bank.scaled(Bank.Money, factor : Int)`
doc_as_parameter_test_() ->
    ern_harness:counted_test({waits, 1}, fun doc_as_parameter/0).

doc_as_parameter() ->
    Dir = ern_helpers:tmp("ern_doc_as_"),
    ok = file:write_file(filename:join(Dir, "bank.ern"),
                         "export type Money = Money(Int)\n"
                         "export fn toCents(Money(cents) as money : Money) : Int = cents\n"
                         "export fn scaled(Money(cents) : Money, factor : Int) : Money ="
                         " Money(cents * factor)\n"),
    {0, Output} = source_root_session(Dir, ":load Bank\n:browse Bank\n"
                                           ":doc Bank.toCents\n:doc Bank.scaled\n"
                                           "fn cents(Bank.Money(c) as money : Bank.Money)"
                                           " : Int = c\n"
                                           "fn times(Bank.Money(c) : Bank.Money, n : Int)"
                                           " : Int = c * n\n"
                                           ":doc cents\n:doc times\n"),
    [has(Output, Said)
     || Said <- [<<"\nBank.toCents(money : Bank.Money) : Int\n">>,
                 <<"\n    Bank.toCents(money : Bank.Money) : Int\n">>,
                 <<"\n    Bank.scaled(_ : Bank.Money, factor : Int) : Bank.Money\n">>,
                 <<"\n    cents(money : Bank.Money) : Int\n">>,
                 <<"\n    times(_ : Bank.Money, n : Int) : Int\n">>]].

%% report §11.2: a `let` of the name `it` or `declarations` binds that name
%% as any `let` does. A regression test: the input's binding was the bare
%% name, so `let it = 5` printed as an expression, `:type let it = 5` was
%% answered, and `let declarations = 5` put the input's module into
%% `:bindings`
let_of_a_tag_name_test_() ->
    ern_harness:counted_test({waits, 1}, fun let_of_a_tag_name/0).

let_of_a_tag_name() ->
    {0, Output} = line_session("let it = 5\nit\n:type let it = 5\n"
                               "let declarations = 5\n:bindings\n"),
    has(Output, <<"> it : Int\n> 5 : Int\n">>),
    has(Output, <<"> :type takes an expression">>),
    has(Output, <<"> declarations : Int\n> declarations : Int\n"
                  "it : Int\n">>),
    lacks(Output, <<"$input">>).

%% report §11.2, §11.5, §4.8: a member declared at the prompt that is no
%% member shows the error `ern build` shows. A regression test: `fn` before
%% a type name was read as a lambda, and the prompt showed the expression
%% parser's `expected (`
member_declaration_error_test_() ->
    ern_harness:counted_test({waits, 1}, fun member_declaration_error/0).

member_declaration_error() ->
    {0, Output} = line_session("type Pt = Pt(Int)\nfn Pt.push(Pt(a), x : Int) : Pt = Pt(x)\n"),
    has(Output, <<"push cannot be a member of Pt">>),
    lacks(Output, <<"expected `(`">>).

%% report §4.9, §11.2: a `let` at the prompt that binds a lambda is a
%% definition of its own, as a block's is, whose requirements are supplied
%% before it is generalized, so that a member declared at one instance
%% fixes the lambda's argument and a call at another type is refused. A
%% regression test: the lambda was `(a) -> Vec(a)`, and the call faulted
prompt_lambda_supplied_test_() ->
    ern_harness:counted_test({waits, 1}, fun prompt_lambda_supplied/0).

prompt_lambda_supplied() ->
    {0, Output} = line_session("type Vec(a) = Vec(List(a))\n"
                               "fn Vec.compare(Vec(l) : Vec(Int), Vec(r) : Vec(Int)) : Ordering ="
                               " compare(l, r)\n"
                               "let mk = fn(x) = { let v = Vec([x]); let s = List.sort([v, v]);"
                               " v }\n"
                               "mk(\"s\")\n"),
    has(Output, <<"> mk : (Int) -> Vec(Int)\n">>),
    has(Output, <<"the argument does not fit mk: expected Int, found String">>).

%% report §11.2, §8.1, §6.9: with a file the shell is the entry point and
%% the file's entry point is spawned beside it; the loaded modules are in
%% scope, by their qualified names; every process that faults is reported
%% at the prompt with its spawn site, the program's own and one spawned at
%% the prompt alike, without ending the session; `:processes` lists what is
%% live and leaves the shell's own out, and `:faults` what has faulted
program_test_() ->
    ern_harness:counted_test({waits, 10}, fun program/0).

%% The session waits on the events it asserts, not on the clock (the log's
%% *A Test Waits for the Screen*): the program's own fault is awaited on the
%% screen before the first input, since nothing at the prompt holds the
%% entry point's address to monitor it, and each input waits for its
%% answer. It ran on two waits of 400 ms before, and once failed under load.
program() ->
    {0, _} = ern_pty:sh(
        "../bin/ern build --source-root fixtures/session --build-root build/session"
        " fixtures/session/counter.ern"),
    Screen = screen(alone("../bin/ern shell build/session/counter.erc"),
                    [{expect, "Counter.main faulted: division by zero"},
                     {send, hex("let c = Counter.start()\r")},
                     {expect, "c : Address(Counter.Msg)"},
                     %% the second is typed while the first may still run,
                     %% and waits for it (report §11.2)
                     {send, hex("send(c, Counter.Add(7))\r")},
                     {send, hex("Address.call(c, Counter.Get, 1000)\r")},
                     {expect, "Some(7) : Option(Int)"},
                     {send, hex(":browse Counter\r")},
                     {expect, "Counter.start() : Address(Counter.Msg)"},
                     {send, hex("spawn(fn() = Counter.boom())\r")},
                     %% the line from after the process's number, which is
                     %% the host's count
                     {expect, "> of $Session1.input 5:1 faulted: division by zero"},
                     {send, hex(":processes\r")},
                     {expect, "Counter.start:11"},
                     {send, hex(":faults\r")},
                     {expect, "Counter.main faulted: division by zero"},
                     {expect, "> of $Session1.input 5:1 faulted: division by zero"},
                     {send, "04"}],
                    {60, 100}),
    %% what the program printed reached the screen
    has(Screen, <<"worker here">>),
    %% the program's entry point and a process spawned at the prompt, each
    %% reported once as it faults and once by `:faults`; the entry point's
    %% line names its site alone, as `ern run`'s does (report §11.2), from
    %% its first column at the prompt and after its moment in `:faults`
    ?assertEqual(2, ern_pty:count(Screen, <<"Counter.main faulted: division by zero">>)),
    ?assertEqual(1, ern_pty:count(Screen, <<"\nCounter.main faulted: division by zero">>)),
    ?assertEqual(1, ern_pty:count(Screen, <<"Z Counter.main faulted: division by zero">>)),
    %% (report §11.2: a site in an input's own expression is the input,
    %% named by its count, `$Session1.input 5:1`, the fifth thing entered)
    ?assertEqual(2, ern_pty:count(ern_helpers:unnumbered(Screen),
                                  <<"the process <process.N> of $Session1.input 5:1 faulted:"
                                    " division by zero">>)),
    %% `:processes` leaves the shell's own out
    lacks(Screen, <<"Ernest.Shell.main">>).

%% report §11.2: at start the shell runs the inputs of the person's
%% startup file and then the node's, a line an input, a command among them;
%% a value is not printed, a later file's binding shadows an earlier one's,
%% and an input that fails is reported with the file and the line it came
%% from, and the session goes on
startup_test_() ->
    ern_harness:counted_test({waits, 1}, fun startup/0).

startup() ->
    Home = ern_helpers:tmp("ern_home_"),
    Node = ern_helpers:tmp("ern_node_"),
    ok = filelib:ensure_path(filename:join(Home, ".ernest")),
    %% report §8.3, §11.2: `--config-dir` gives the shell its key and peers,
    %% so it names a configuration directory `ern config` made
    node_dir(filename:join(Node, ".ernest")),
    startup_file(filename:join([Home, ".ernest", "startup"]),
                 "let greeting = \"from the user file\"\nlet shared = 1\n"),
    %% the node's file binds the same name, holds a line that does not
    %% parse, which a blank line ends as it would at a terminal, and a
    %% command, which runs as a typed one does, indented, which line mode
    %% trims; a regression test, written after the code, for an indented
    %% command, which went to the checker
    startup_file(filename:join([Node, ".ernest", "startup"]),
                 "let shared = 2\n1 +\n\n  :set depth 1\n"),
    {0, Output} = line_session(Home, " --config-dir " ++ filename:join(Node, ".ernest"),
                               "greeting\nshared\n[[1]]\n"),
    has(Output, <<"\"from the user file\" : String">>),
    %% the node's file ran after the person's, so its binding is the one
    has(Output, <<"2 : Int">>),
    %% a failing input names its own line of the file, quoted from the file
    %% with the line before it; a regression test for a finding of the
    %% shell's review, where every one said line 1 and `:set` was refused
    has(Output, <<"startup:2:4: [unexpected-token] expected an expression">>),
    has(Output, <<"1 | let shared = 2\n2 | 1 +">>),
    has(Output, <<"[...] : List(List(Int))">>),
    %% what a startup input answered was not printed
    lacks(Output, <<"1 : Int">>).

%% report §11.2, §3.5: `type T` is a whole input, so the line after it that
%% opens with `=` is an input of its own, refused with the help that writes
%% the `=` at the end of the line before, in line mode and in a startup file
%% alike, and `T` is the session's type with no constructor, named as a
%% value with the help that writes a type of one value; report §4.4:
%% `abstract` on one is refused, its help written without `export`, which
%% adds nothing at the prompt, and report §11.4: `:doc` writes it whole
an_input_ends_with_its_line_test_() ->
    ern_harness:counted_test({waits, 1}, fun an_input_ends_with_its_line/0).

an_input_ends_with_its_line() ->
    Home = fresh_home(),
    startup_file(filename:join([Home, ".ernest", "startup"]), "type U\n= C | D\n"),
    {0, Output} = line_session(Home, "", "type T\n= A | B\nT\nU\nabstract type Q\n:doc T\n"),
    Help = <<"  | = help: an input ends with its line; write the `=` at the end of the line"
             " before it\n">>,
    has(Output, <<"startup:2:1: [unexpected-token] expected an expression instead of `=`\n">>),
    has(Output, <<"> input 2:1:1: [unexpected-token] expected an expression instead of `=`\n">>),
    ?assertEqual(2, ern_pty:count(Output, Help)),
    has(Output, <<"> input 3:1:1: [unknown-name] unknown constructor T\n">>),
    has(Output, <<"  | = help: T is a type with no constructor; a type of one value is declared"
                  " `type T = T`\n">>),
    has(Output, <<"  | = help: U is a type with no constructor; a type of one value is declared"
                  " `type U = U`\n">>),
    has(Output, <<"> input 5:1:1: [abstract-hides-nothing] Q has no constructor for `abstract` to"
                  " hide\n">>),
    has(Output, <<"  | = help: write `type Q`\n">>),
    has(Output, <<"\n    type T\n">>).

%% report §11.2: a startup input's refusal and fault are named by its file
%% and line, as its diagnostic is, and so is the spawn site of a process it
%% starts, under the session's namespace (*Faults*); a file that is not
%% UTF-8 is said and not run. A regression test: each was printed bare, and
%% the file was read as empty; `:type`'s diagnostic was named as though
%% typed at the prompt, and `:load`'s refusal bare, and `:type`'s excerpt
%% now places its argument after the command; the startup file is the
%% configuration directory's, whose `:load` is any shell's. The site a
%% regression test (the log's *Sites, Sessions and Their Names*)
startup_failures_named_test_() ->
    ern_harness:counted_test({waits, 2}, fun startup_failures_named/0).

startup_failures_named() ->
    ConfigDir = filename:join(fresh_home(), ".ernest"),
    node_dir(ConfigDir),
    Startup = filename:join(ConfigDir, "startup"),
    startup_file(Startup, ":set depth x\n:bogus\n1 / 0\nlet k = 2\n:type  1 + \"a\"\n"
                          ":load Nope\n"
                          "let w : Address(Int) = spawn(fn() = receive { _ -> Unit })\n"
                          "   :type  1 + \"a\"\n"),
    Session = fun() -> line_session(" --config-dir " ++ ConfigDir, "k\n:processes\n") end,
    {0, Output} = Session(),
    [has(Output, list_to_binary(Startup ++ Line))
     || Line <- [":1: :set depth takes a number", ":2: no command :bogus",
                 ":3: fault: division by zero", ":5:12: [type-mismatch] both operands of `+`",
                 %% an indented command's argument is placed in the file's
                 %% columns
                 ":8:15: [type-mismatch] both operands of `+`",
                 ":6: no module Nope under the source root . or on the load path"]],
    has(Output, <<"5 | :type  1 + \"a\"\n  |        -">>),
    has(Output, <<"2 : Int">>),
    listed(Output, list_to_binary(["$Session1.", Startup, ":7 receiving\n"])),
    ok = file:write_file(Startup, <<255, 254, "\n">>),
    {0, Bad} = Session(),
    has(Bad, list_to_binary(Startup ++ " is not UTF-8, and is not run")).

%% report §11.2: the interrupt ends a running startup input as it ends a
%% typed one, its line named by the file and the line the input came from,
%% as a startup input's fault is, and the session goes on to its prompt. A
%% regression test: the reader took no key before the first prompt, so a
%% startup input that waited held the shell's start for ever
interrupted_startup_test_() ->
    ern_harness:counted_test({waits, 5}, fun interrupted_startup/0).

interrupted_startup() ->
    Home = fresh_home(),
    Dir = ern_helpers:tmp("ern_stuck_"),
    stuck_module(Dir),
    startup_file(filename:join([Home, ".ernest", "startup"]), ":load Stuck\nStuck.wait()\n"),
    Screen = pty("HOME=" ++ Home ++ " ../bin/ern shell --source-root " ++ Dir,
                 [{expect, "waiting"},
                  {send, "03"},
                  {expect, ".ernest/startup:2: Killed, waiting in Stuck.wait:27"},
                  {expect, "> "},
                  {send, hex("1 + 1\r")},
                  {expect, "2 : Int"},
                  {send, "04"}]),
    has(Screen, <<"2 : Int">>).

%% report §11.2: a startup file's `:quit` ends the session before any
%% prompt, so in line mode it ends no line and writes no line feed of its
%% own, and the session reads none of its input. A regression test: it
%% wrote an empty line
startup_quit_in_line_mode_test_() ->
    ern_harness:counted_test({waits, 1}, fun startup_quit_in_line_mode/0).

startup_quit_in_line_mode() ->
    Home = fresh_home(),
    startup_file(filename:join([Home, ".ernest", "startup"]), ":quit\n"),
    {0, Output} = line_session(Home, "", "1 + 1\n"),
    ?assertMatch({match, _}, re:run(Output, "\\AErnest [^\n]*:help for help\\.\n\\z")).

%% report §11.2, §11.5: `:reload` names a loaded module whose source the
%% source root does not hold, and a module's diagnostic names its file from
%% the working directory. A regression test: `:reload` said only that no
%% source had changed, and the file was named by its absolute path
reload_sources_named_test_() ->
    ern_harness:counted_test({waits, 3}, fun reload_sources_named/0).

reload_sources_named() ->
    Dir = fresh_home(),
    ok = file:write_file(filename:join(Dir, "main.ern"),
                         "export fn main() : Unit =\n    Io.println(\"hi\")\n"),
    ok = file:write_file(filename:join(Dir, "bad.ern"), "export fn two() : Int =\n    \"x\"\n"),
    Ern = filename:absname("../bin/ern"),
    {0, _} = ern_pty:sh("cd " ++ Dir ++ " && " ++ Ern ++ " build --build-root build main.ern"),
    {0, Output} = line_session_in(Dir ++ "/build", " main.erc", ":reload\n"),
    has(Output, <<"no source has changed\nthe source root . holds no"
                  " source of Main">>),
    {0, Load} = line_session_in(Dir, " build/main.erc", ":load Bad\n"),
    has(Load, <<"bad.ern:2:5: [type-mismatch] the body">>),
    lacks(Load, list_to_binary(Dir)).

%% report §11: `ern` starts the host without the flags, the installation
%% and the code path the environment would give it. A regression test:
%% ERL_AFLAGS could run code with -eval before any job, and so could the
%% flags variable named for the host's major release, and ERL_ROOTDIR
%% chose the host
host_flags_cleared_test_() ->
    ern_harness:counted_test({waits, 1}, fun host_flags_cleared/0).

host_flags_cleared() ->
    {0, Output} = ern_pty:sh(
        "ERL_AFLAGS=\"-eval io:format(leaked)\" ERL_FLAGS=\"-eval x\""
        " ERL_ZFLAGS=\"-eval io:format(leaked)\" ERL_OTP29_FLAGS=\"-eval io:format(leaked)\""
        " ERL_ROOTDIR=/nonexistent ERL_LIBS=/nonexistent ../bin/ern --version"),
    lacks(Output, <<"leaked">>),
    has(Output, <<"ern ">>).

%% report §11.2: the person's startup file is held to no owner and no
%% mode, nor is its directory: one its group may write, as a umask of 0002
%% makes it, one that every user may write, one in a directory every user
%% may write, and one of both, is run; the person's directory is its
%% owner's alone after the session, in line mode too.
%%
%% A regression test, written after the code: each was said and not run,
%% as `may be written by every user`, and later as `may be written by
%% others than its owner`. Not covered: a file or a directory of another
%% user's, which a test cannot make
startup_any_mode_test_() ->
    ern_harness:counted_test({waits, 4}, fun startup_any_mode/0).

startup_any_mode() ->
    Run = fun(Changes) ->
              Home = fresh_home(),
              Dir = filename:join(Home, ".ernest"),
              File = filename:join(Dir, "startup"),
              startup_file(File, "Io.println(\"planted\")\n"),
              [ok = file:change_mode(Path, Given) || {Path, Given} <- Changes(Dir, File)],
              {0, Output} = ern_pty:sh("echo 1 | HOME=" ++ Home ++ " ../bin/ern shell"),
              has(Output, <<"planted\n">>),
              lacks(Output, <<"may be written by others">>),
              has(Output, <<"1 : Int">>),
              {ok, #file_info{mode = Mode}} = file:read_file_info(Dir),
              ?assertEqual(8#700, Mode band 8#777)
          end,
    Run(fun(_Dir, File) -> [{File, 8#664}] end),
    Run(fun(_Dir, File) -> [{File, 8#666}] end),
    Run(fun(Dir, _File) -> [{Dir, 8#777}] end),
    Run(fun(Dir, File) -> [{File, 8#666}, {Dir, 8#777}] end).

%% report §11.2: a configuration directory's `startup` whose mode lets any
%% but its owner write it, its group among them, is reported and not run,
%% with the cause and then the fix, a link followed to the file, and so is
%% the file both paths name, the person's own `startup` and the
%% directory's, once; the person's own runs whatever its mode, and so does
%% one others may only read; one that is no regular file, a directory every
%% user may write, is said as such, a regression test written after the
%% code, before which it was said as one others may write.
%%
%% Report §11.7: the path in the fix's `chmod` stands between single quotes
%% where it holds a single quote, written `'\''`, and the path the line
%% begins with as it is, the quotes written before the code; and the fix is
%% left out where the path holds a character the job escapes, a tab, a
%% regression test written with the code, before which the `chmod` held its
%% escape
config_startup_mode_test_() ->
    ern_harness:counted_test({waits, 7}, fun config_startup_mode/0).

config_startup_mode() ->
    Home = fresh_home(),
    Own = filename:join([Home, ".ernest", "startup"]),
    startup_file(Own, "Io.println(\"own ran\")\n"),
    ok = file:change_mode(Own, 8#666),
    ConfigDir = filename:join(Home, "conf"),
    node_dir(ConfigDir),
    Startup = filename:join(ConfigDir, "startup"),
    startup_file(Startup, "Io.println(\"configured ran\")\n"),
    Refused = list_to_binary(Startup ++ " may be written by others than its owner, and is not"
                             " run; chmod go-w " ++ Startup ++ "\n"),
    Session = fun() -> line_session(Home, " --config-dir " ++ ConfigDir, "1\n") end,
    [begin
         ok = file:change_mode(Startup, Mode),
         {0, Output} = Session(),
         has(Output, Refused),
         lacks(Output, <<"configured ran">>),
         has(Output, <<"own ran\n">>),
         has(Output, <<"1 : Int">>)
     end || Mode <- [8#664, 8#646]],
    ok = file:change_mode(Startup, 8#444),
    {0, Read} = Session(),
    has(Read, <<"configured ran\n">>),
    %% a person's own directory given as the configuration directory, its
    %% one `startup` the directory's
    Second = fresh_home(),
    Both = filename:join(Second, ".ernest"),
    node_dir(Both),
    BothStartup = filename:join(Both, "startup"),
    startup_file(BothStartup, "Io.println(\"both ran\")\n"),
    ok = file:change_mode(BothStartup, 8#664),
    {0, Once} = line_session(Second, " --config-dir " ++ Both, "1\n"),
    ?assertMatch([_], binary:matches(Once, list_to_binary(BothStartup ++ " may be written by others"
                                                         " than its owner, and is not run;"
                                                         " chmod go-w " ++ BothStartup))),
    lacks(Once, <<"both ran">>),
    QuotedDir = filename:join(Home, "it's conf"),
    node_dir(QuotedDir),
    QuotedStartup = filename:join(QuotedDir, "startup"),
    startup_file(QuotedStartup, "Io.println(\"quoted ran\")\n"),
    ok = file:change_mode(QuotedStartup, 8#664),
    Word = "'" ++ Home ++ "/it'\\''s conf",
    {0, Quoted} = line_session(Home, " --config-dir " ++ Word ++ "'", "1\n"),
    has(Quoted, list_to_binary(QuotedStartup ++ " may be written by others than its owner, and"
                               " is not run; chmod go-w " ++ Word ++ "/startup'\n")),
    lacks(Quoted, <<"quoted ran">>),
    TabbedDir = filename:join(Home, "tab\tconf"),
    node_dir(TabbedDir),
    TabbedStartup = filename:join(TabbedDir, "startup"),
    startup_file(TabbedStartup, "Io.println(\"tabbed ran\")\n"),
    ok = file:change_mode(TabbedStartup, 8#664),
    {0, Tabbed} = line_session(Home, " --config-dir '" ++ TabbedDir ++ "'", "1\n"),
    has(Tabbed, list_to_binary(Home ++ "/tab\\x09conf/startup may be written by others than its"
                               " owner, and is not run\n")),
    lacks(Tabbed, <<"tabbed ran">>),
    DirDir = filename:join(Home, "dirconf"),
    node_dir(DirDir),
    DirStartup = filename:join(DirDir, "startup"),
    ok = filelib:ensure_path(DirStartup),
    ok = file:change_mode(DirStartup, 8#777),
    {0, NoFile} = line_session(Home, " --config-dir " ++ DirDir, "1\n"),
    has(NoFile, list_to_binary(DirStartup ++ " is no regular file\n")),
    lacks(NoFile, <<"may be written by others">>),
    has(NoFile, <<"1 : Int">>).

%% report §11.2: no link from a startup file or from its directory is
%% read, and no directory a link reaches through is tested: the startup
%% file a link to a file in a directory every user may write, through a
%% chain of two links whose middle directory every user may write, or
%% through a link whose target is not UTF-8, and the person's directory a
%% link to one every user may write, each is run.
%%
%% A regression test, written after the code: the directory that held what
%% each link reached was tested, and a target that was not UTF-8 refused
%% the file. Not covered: a directory of another user's in the chain, which
%% a test cannot make
startup_through_links_test_() ->
    ern_harness:counted_test({waits, 4}, fun startup_through_links/0).

startup_through_links() ->
    Run = fun(Link) ->
              Home = fresh_home(),
              Dir = filename:join(Home, ".ernest"),
              %% a directory of Home's every user may write, holding a
              %% startup file of its own
              Open = fun(Name) ->
                         Made = filename:join(Home, Name),
                         startup_file(filename:join(Made, "startup"), "Io.println(\"planted\")\n"),
                         ok = file:change_mode(Made, 8#777),
                         Made
                     end,
              ok = Link(Open, Dir),
              {0, Output} = ern_pty:sh("echo 1 | HOME=" ++ Home ++ " ../bin/ern shell"),
              has(Output, <<"planted\n">>),
              has(Output, <<"1 : Int">>)
          end,
    %% the person's directory made, its startup file a link to Target
    Linked = fun(Dir, Target) ->
                 ok = filelib:ensure_path(Dir),
                 file:make_symlink(Target, filename:join(Dir, "startup"))
             end,
    Run(fun(Open, Dir) ->
            _ = Open("far"),
            Linked(Dir, "../far/startup")
        end),
    Run(fun(Open, Dir) ->
            _ = Open("far"),
            Middle = Open("middle"),
            ok = file:make_symlink("../far/startup", filename:join(Middle, "link")),
            Linked(Dir, "../middle/link")
        end),
    Run(fun(Open, Dir) ->
            _ = Open(<<"x", 16#FF>>),
            Linked(Dir, <<"../x", 16#FF, "/startup">>)
        end),
    Run(fun(Open, Dir) ->
            _ = Open("far"),
            file:make_symlink("far", Dir)
        end).

%% report §11.2: at a terminal too, a startup file in a directory every
%% user may write is run, and the person's directory is then its owner's
%% alone. A regression test, written after the code: such a file was said
%% and not run
startup_at_a_terminal_test_() ->
    ern_harness:counted_test({waits, 4}, fun startup_at_a_terminal/0).

startup_at_a_terminal() ->
    Home = fresh_home(),
    Dir = filename:join(Home, ".ernest"),
    startup_file(filename:join(Dir, "startup"), "let planted = \"ran\"\n"),
    ok = file:change_mode(Dir, 8#777),
    _ = pty("HOME=" ++ Home ++ " ../bin/ern shell",
            [{expect, "> "}, {send, hex("planted\r")}, {expect, "\"ran\" : String"},
             {expect, "> "}, {send, "04"}]),
    {ok, #file_info{mode = Mode}} = file:read_file_info(Dir),
    ?assertEqual(8#700, Mode band 8#777).

%% report §11.2: a HOME that is no absolute path names no startup file and
%% no history, since each would be under wherever the shell was started. A
%% regression test: `HOME=.` ran a startup file the working directory held
relative_home_test_() ->
    ern_harness:counted_test({waits, 1}, fun relative_home/0).

relative_home() ->
    Dir = fresh_home(),
    ok = filelib:ensure_path(filename:join(Dir, ".ernest")),
    ok = file:write_file(filename:join(Dir, ".ernest/startup"), "Io.println(\"planted\")\n"),
    Ern = filename:absname("../bin/ern"),
    {0, Output} = ern_pty:sh("cd " ++ Dir ++ " && echo 1 | HOME=. " ++ Ern ++ " shell"),
    lacks(Output, <<"planted">>),
    has(Output, <<"1 : Int">>),
    ?assertNot(filelib:is_regular(filename:join(Dir, ".ernest/history"))).

%% report §11.2, §4.2: `:browse Prelude` lists the prelude's types and
%% values, `:doc Prelude` shows its page, and `:doc Prelude.name` the
%% prelude's one name; `Prelude.` takes no namespace, so `:doc
%% Prelude.List.size` is refused in the checker's words. A regression
%% test: no module Prelude was in scope, and the namespace's name was
%% documented
prelude_shown_test_() ->
    ern_harness:counted_test({waits, 1}, fun prelude_shown/0).

prelude_shown() ->
    {0, Output} = line_session(":browse Prelude\n:doc Prelude\n:doc Prelude.spawn\n"
                               ":doc Prelude.List.size\n"),
    has(Output, <<"> Prelude.List.size: Prelude takes one name the"
                  " prelude declares, as `Prelude.Some`; write"
                  " `List.size`\n">>),
    lacks(Output, <<"List.size(list : List(a)) : Int">>),
    [has(Output, Text)
     || Text <- [<<"\ntype Reason = Returned | Killed | ProgramEnd | Fault(String) | Unknown"
                   " | Unreachable | Restarted\n">>,
                 <<"spawn(f : () -> Unit receiving n) : Address(n)">>,
                 <<"Ernest prelude">>, <<"Starts a process that runs">>,
                 %% report §9.4, §9.6: every prelude function, `Io.show`
                 %% and `String.compare` among them; a regression test, the
                 %% listing left them out
                 <<"\nIo.show(value : a) : String needs a.show\n">>,
                 %% report §11.4, §11.2: a member is listed under its type
                 %% after the functions, in the form a program writes
                 <<"\nString\n    compare(left, right) : Ordering\n    left <> right : String\n">>,
                 <<"\nInt\n    compare(left, right) : Ordering\n    dividend % divisor : Int\n">>,
                 <<"    dividend / divisor : Int\n    -int : Int\n">>]],
    lacks(Output, <<"\nString.compare">>),
    %% report §9, Appendix E.1: `Io.debug` is `io.ern`'s, no prelude name
    lacks(Output, <<"Io.debug">>),
    lacks(Output, <<"type Fs.Entry">>),
    lacks(Output, <<"no module Prelude">>),
    lacks(Output, <<"no documentation">>).

%% report §11.2, Appendix E.1: the prompt prints a value as `Io.show`
%% writes it at its type, below the depth and the length it prints to, and
%% then the type: each kind of value, a number, a negative zero, a Bool, a
%% Char, a string and bytes with their escapes, a tuple, a list, a Set, a
%% Map, Option and Either, a constructor of no field, of a positional and
%% of named fields, a recursive type, a function, an address, a process, a
%% foreign term, a prelude type, an abstract type and a value of nested
%% kinds. The prompt's describer reads the checker's type and `Io.show`'s
%% the form's (ern_descriptor), so that this holds the two to one text. A
%% Reply, which no prompt holds, is not covered
prompt_shows_as_io_show_test_() ->
    ern_harness:counted_test({waits, 1}, fun prompt_shows_as_io_show/0).

prompt_shows_as_io_show() ->
    Declarations = ["type Shape = Circle(Int) | Rect(width : Int, height : Int) | Dot",
                    "type Tree = Leaf | Node(left : Tree, item : Int, right : Tree)",
                    "type Msg = Ping", "let a : Address(Msg) = self()",
                    "let none : Option(Int) = None", "let empty : List(Int) = []",
                    "let either : Either(String, Int) = Left(\"e\")"],
    Values = ["42", "-7", "1.5", "-0.0", "1.0e100", "true", "'a'", "'\\n'", "\"a\\\"b\\n\"",
              "<<1, 2, 255>>", "#(1, \"a\", 'c')", "[1, 2, 3]", "empty",
              "Set.fromList([3, 1, 2])", "Map.fromList([#(1, \"a\"), #(2, \"b\")])", "Some(1)",
              "none", "either", "Circle(3)", "Rect(width = 2, height = 3)", "Dot",
              "Node(left = Leaf, item = 1, right = Node(left = Leaf, item = 2, right = Leaf))",
              "fn(x : Int) = x + 1", "a", "Process.fromAddress(a)", "Foreign.term(1)",
              "Path(\"a/b\")", "Less", "OrderedSet.fromList([2, 1])",
              "#(Some([Circle(1)]), Map.fromList([#(\"k\", Set.fromList(['x']))]))"],
    Inputs = [[Line, "\n"] || Line <- Declarations]
        ++ [[Value, "\nIo.println(Io.show(", Value, "))\n"] || Value <- Values],
    {0, Output} = line_session(Inputs),
    %% the banner, a line for each declaration, two for each value, and the
    %% prompt at the input's end
    [_ | Lines] = binary:split(Output, <<"\n">>, [global]),
    {Declared, Printed} = lists:split(length(Declarations), Lines),
    ?assertEqual(length(Declarations), length([Line || <<"> ", Line/binary>> <- Declared])),
    ?assertEqual({2 * length(Values) + 2, [<<"> ">>, <<>>]},
                 {length(Printed), lists:nthtail(2 * length(Values), Printed)}),
    lists:foreach(fun({Value, [<<"> ", Prompt/binary>>, <<"> ", Shown/binary>>]}) ->
                          [Prompted, _Type] = string:split(Prompt, <<" : ">>, trailing),
                          ?assertEqual({Value, Shown}, {Value, Prompted})
                  end, lists:zip(Values, pairs(lists:sublist(Printed, 2 * length(Values))))).

%% The lines of a session two to a value: what the prompt printed of it and
%% what `Io.show` wrote.
pairs([First, Second | Rest]) -> [[First, Second] | pairs(Rest)];
pairs([]) -> [].

%% report §11.2, Appendix E.1: the prompt prints a value of a foreign type
%% as the host writes its term, with its type, and an Ernest value the term
%% holds as the host's term for it (report §12.2); the host cuts the term
%% as `~0tP` does at the depth the session's length gives, and writes it
%% whole where the length is 0, and the session's depth does not cut it
foreign_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun foreign_at_the_prompt/0).

foreign_at_the_prompt() ->
    {0, Output} = line_session(["Foreign.term(#(1, Some(\"x\")))\n",
                                ":set length 3\n", "Foreign.term([1, 2, 3, 4, 5])\n",
                                ":set length 0\n", "Foreign.term([1, 2, 3, 4, 5])\n",
                                ":set depth 1\n", "[Foreign.term(#(1, #(2, 3)))]\n"]),
    [has(Output, Text)
     || Text <- [<<"> {1,{'Some',<<\"x\">>}} : Foreign.Term\n">>,
                 <<"> [1,2|...] : Foreign.Term\n">>,
                 <<"> [1,2,3,4,5] : Foreign.Term\n">>,
                 <<"> [{1,{2,3}}] : List(Foreign.Term)\n">>]].

%% report §11.2, §9: `:browse Address` lists the prelude's functions under
%% `Address`, each with its type, as `:browse Prelude` lists them, though
%% no module is named so; a name that names no module nor such a namespace
%% is still refused. A regression test, written after the fix (the release
%% review found `:browse Address` answering that no module
%% Address is in scope, where `:doc Address` answered)
browse_address_test_() ->
    ern_harness:counted_test({waits, 1}, fun browse_address/0).

browse_address() ->
    {0, Output} = line_session(":browse Address\n:browse Nowhere\n"),
    [has(Output, Text)
     || Text <- [<<"Address.call(address : Address(m), request : (Reply(a)) -> m, ms : Int)"
                   " : Option(a)\n">>,
                 <<"Address.callForever(address : Address(m), request : (Reply(a)) -> m) : a\n">>,
                 <<"no module Nowhere is in scope">>]],
    lacks(Output, <<"no module Address">>).

%% report §11.2: `:browse` alone lists what it takes, a name a line in the
%% order of the names by code point: the modules in scope, the standard
%% library's and the loaded ones, `Prelude` and `Address`; a module the
%% session made, or the shell's own, is none of them. A regression test:
%% `:browse` alone answered that it takes a module
browse_alone_test_() ->
    ern_harness:counted_test({waits, 1}, fun browse_alone/0).

browse_alone() ->
    Dir = ern_helpers:tmp("ern_browse_alone_"),
    ok = filelib:ensure_path(filename:join(Dir, "net")),
    ok = file:write_file(filename:join(Dir, "greet.ern"), "export fn hello() : String = \"hi\"\n"),
    ok = file:write_file(filename:join([Dir, "net", "near.ern"]), "export let one : Int = 1\n"),
    {0, Output} = source_root_session(Dir, "1 + 1\n:load Greet\n:load Net.Near\n:browse\n"),
    [_, Listing] = binary:split(Output, <<"compiled from ", (shown(Dir, "net/near.ern"))/binary,
                                          "\n> ">>),
    Listed = binary:split(Listing, <<"\n">>, [global, trim_all]),
    Names = [Name || Name <- Listed, Name =/= <<"> ">>],
    ?assertEqual(lists:usort(Names), Names),
    [?assert(lists:member(Name, Names))
     || Name <- [<<"Address">>, <<"Greet">>, <<"List">>, <<"Net.Near">>, <<"Prelude">>,
                 <<"Test">>]],
    ?assertEqual([], [Name || Name <- Names,
                              binary:match(Name, [<<" ">>, <<"Ernest">>]) =/= nomatch]).

%% report §11.2 *Startup and history*: a shell given a file says once, at
%% start, each module of its program whose source has changed since its
%% compiled form, a line each, and compiles nothing, the entry point
%% running from the form given; of a module whose source is no longer
%% there, or has not changed, it says nothing
changed_at_start_test_() ->
    ern_harness:counted_test({waits, 2}, fun changed_at_start/0).

changed_at_start() ->
    Dir = ern_helpers:tmp("ern_changed_at_start_"),
    Write = fun(File, Text) -> ok = file:write_file(filename:join(Dir, File), Text) end,
    Write("main.ern", "export fn main() : Unit = Io.println(Cs.word() <> Gone.word())\n"),
    Write("cs.ern", "export fn word() : String = \"old\"\n"),
    Write("gone.ern", "export fn word() : String = \"!\"\n"),
    {0, _} = ern_pty:sh("cd " ++ Dir ++ " && " ++ filename:absname("../bin/ern") ++ " build ."),
    ok = file:delete(filename:join(Dir, "gone.ern")),
    Write("cs.ern", "export fn word() : String = \"new\"\n"),
    {0, Output} = line_session_in(Dir, " main.erc", ":reload\n"),
    has(Output, <<":help for help.\ncs.erc was compiled from cs.ern,"
                  " which has changed since;"
                  " :reload compiles it again\n">>),
    has(Output, <<"old!\n">>),
    has(Output, <<"Cs, compiled again\n">>),
    ?assertEqual(1, length(binary:matches(Output, <<"has changed since">>))).

%% report §8.5, §11.2: a file whose top-level binding faults does not start
%% the shell, and the binding is named with its line. A regression test:
%% the shell printed a bare `fault:`
faulting_binding_named_test_() ->
    ern_harness:counted_test({waits, 4}, fun faulting_binding_named/0).

faulting_binding_named() ->
    Dir = fresh_home(),
    ok = file:write_file(filename:join(Dir, "init.ern"),
                         "fn zero() : Int = List.size([])\n\nlet bad : Int = 1 / zero()\n"),
    Ern = filename:absname("../bin/ern"),
    {0, _} = ern_pty:sh("cd " ++ Dir ++ " && " ++ Ern ++ " build init.ern"),
    {1, Output} = ern_pty:sh("cd " ++ Dir ++ " && " ++ alone(Ern ++ " shell init.erc")
                             ++ " < /dev/null"),
    has(Output, <<"Init.bad:3 faulted: division by zero">>),
    %% a foreign function's raise, its stack beneath; a regression test, it
    %% was reported as the shell's own fault
    ok = file:write_file(filename:join(Dir, "raise.ern"),
                         "foreign fn boom(x : Int) : Int = \"erlang:error/1\"\n\n"
                         "let bad : Int = boom(7)\n"),
    {0, _} = ern_pty:sh("cd " ++ Dir ++ " && " ++ Ern ++ " build raise.ern"),
    {1, Raised} = ern_pty:sh("cd " ++ Dir ++ " && " ++ alone(Ern ++ " shell raise.erc")
                             ++ " < /dev/null"),
    has(Raised, <<"Raise.bad:3 faulted: foreign function"
                  " erlang:error/1 raised error:7\n    ">>).

%% report §3.1, §7.4, §11.2: the float fault at the prompt is the input's
%% own, and a file whose top-level binding meets it does not start the
%% shell, the binding named with its line, as the runtime reads the fault
%% anywhere. A regression test, written after the code (the log's *The
%% Float chain*)
float_fault_at_prompt_test_() ->
    ern_harness:counted_test({waits, 3}, fun float_fault_at_prompt/0).

float_fault_at_prompt() ->
    Dir = fresh_home(),
    {0, Output} = line_session("1.0e300 * 1.0e300\n"),
    has(Output, <<"fault: float arithmetic error">>),
    ok = file:write_file(filename:join(Dir, "init.ern"),
                         "fn big() : Float = Float.max(1.0e300, 0.0)\n\n"
                         "let bad : Float = big() * big()\n"),
    Ern = filename:absname("../bin/ern"),
    {0, _} = ern_pty:sh("cd " ++ Dir ++ " && " ++ Ern ++ " build init.ern"),
    {1, Loaded} = ern_pty:sh("cd " ++ Dir ++ " && " ++ alone(Ern ++ " shell init.erc")
                             ++ " < /dev/null"),
    has(Loaded, <<"Init.bad:3 faulted: float arithmetic error">>).

%% report §5.9, §11.2, Appendix E.21: a `match` at the prompt whose guard
%% is no Erlang guard falls through to the clauses after it, which read
%% what an earlier input bound, and a fault there is traced by the input's
%% name and its own line, as a frame of the input's code is. Written with
%% the clauses after a guard made a function of the unit (the log's *A
%% Guard's Fallthrough Is a Function*)
guard_fallthrough_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun guard_fallthrough_at_the_prompt/0).

guard_fallthrough_at_the_prompt() ->
    {0, Output} = line_session("fn small(n : Int) : Bool = n < 3\n"
                               "let label = \"n\"\n"
                               "match 7 { k when small(k) -> \"small\""
                               " | k -> label <> Int.toString(k) }\n"
                               "match 4 { k when small(k) -> 0 | k ->\n"
                               "    10 / (k - 4) }\n"),
    has(Output, <<"> \"n7\" : String\n">>),
    has(Output, <<"fault: division by zero\n"
                  "    erlang:'div'/2\n"
                  "    $Session1.input 4:2\n">>).

%% report §11.2, §11.1: `:load` compiles from its source a module the
%% loaded one uses that the session has not loaded, and compiles it against
%% the session's modules; `:reload` compiles again, with a changed module,
%% each loaded module that `ern build` would compile again for it, one that
%% uses it where its interface changed, and a type error there reloads
%% nothing, or one whose forms reference a definition whose hash it
%% changed, so that `Main` calls the new `area`; and report §11.5: each
%% source is named from the working directory, as a diagnostic names it. A
%% regression test: `:load Main` sought `geo/shape.erc`, and a reload left
%% `Main` running against the previous interface, to fault; and, written
%% after the code, each source was named from the source root,
%% `geo/shape.ern`, which names nothing from the working directory
load_and_reload_dependents_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_and_reload_dependents/0).

load_and_reload_dependents() ->
    Dir = fresh_home(),
    ok = filelib:ensure_path(filename:join(Dir, "src/geo")),
    ok = file:write_file(filename:join(Dir, "src/geo/shape.ern"),
                         "export fn area(n : Int) : Int = n * n\n"),
    ok = file:write_file(filename:join(Dir, "src/main.ern"),
                         "export fn main() : Unit =\n"
                         "    Io.println(Int.toString(Geo.Shape.area(3)))\n"),
    Write = fun(Text) ->
                ["let _ = Fs.write(Path(\"src/geo/shape.ern\"), String.toUtf8(\"", Text,
                 "\\n\"), 1000)\n"]
            end,
    {0, Output} = line_session_in(Dir, " --source-root src",
                                  [":load Main\nMain.main()\n",
                                   Write("export fn area(n : Int) : String = \\\"big\\\""),
                                   ":reload\n",
                                   Write("export fn area(n : Int) : Int = n * 10"),
                                   ":reload\nMain.main()\n"]),
    has(Output, <<"Geo.Shape, compiled from src/geo/shape.ern\n"
                  "Main, compiled from src/main.ern\n> 9\n">>),
    has(Output, <<"the argument does not fit Int.toString">>),
    has(Output, <<"nothing was reloaded">>),
    has(Output, <<"Geo.Shape, compiled again\n"
                  "Main, compiled again\n> 30\n">>).

%% report §11.2, §4.2, §11.1: `:load` resolves a module's names from its
%% place, as `ern build` does, and an input's at the root: `Top.Shell.User`
%% writes `Util.name`, `Top.Util`'s, and the prompt names it whole. Once
%% `Top.Shell.Util` is written beside it, `:reload` loads that module and
%% compiles `Top.Shell.User` again, though its source is as it was, and a
%% second finds nothing to do. A regression test, written after the code
load_resolves_from_its_place_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_resolves_from_its_place/0).

load_resolves_from_its_place() ->
    Dir = fresh_home(),
    ok = filelib:ensure_path(filename:join(Dir, "src/top/shell")),
    ok = file:write_file(filename:join(Dir, "src/top/util.ern"),
                         "export fn name() : String = \"top\"\n"),
    ok = file:write_file(filename:join(Dir, "src/top/shell/user.ern"),
                         "export fn both() : String = Util.name()\n"),
    {0, Output} =
        line_session_in(Dir, " --source-root src",
                        [":load Top.Shell.User\nTop.Shell.User.both()\n",
                         "let _ = Fs.write(Path(\"src/top/shell/util.ern\"), String.toUtf8(\"",
                         "export fn name() : String = \\\"shell\\\"\\n\"), 1000)\n",
                         ":reload\nTop.Shell.User.both()\n:reload\n"]),
    has(Output, <<"Top.Util, compiled from src/top/util.ern\n"
                  "Top.Shell.User, compiled from"
                  " src/top/shell/user.ern\n"
                  "> \"top\" : String\n">>),
    has(Output, <<"Top.Shell.Util, compiled from"
                  " src/top/shell/util.ern\n"
                  "Top.Shell.User, compiled again\n"
                  "> \"shell\" : String\n"
                  "> no source has changed\n">>).

%% report §11.2, §11.1: `:reload` reads what a loaded module's compiled form
%% records as it was loaded, never its file again: the shell over a built
%% program, `Main` using `Shape` and `Other`, `other.erc` taken away once
%% the shell has started and `Shape`'s source changed, reloads `Shape` and
%% `Main`, which uses it, and the session goes on. Written before the fix:
%% the reload read every loaded module's chunk from its file, and the file
%% gone ended the shell, status 70
reload_reads_no_file_test_() ->
    ern_harness:counted_test({waits, 2}, fun reload_reads_no_file/0).

reload_reads_no_file() ->
    Dir = fresh_home(),
    Source = filename:join(Dir, "src"),
    Build = filename:join(Dir, "build"),
    ok = filelib:ensure_path(Source),
    ok = file:write_file(filename:join(Source, "shape.ern"),
                         "export fn area(n : Int) : Int = n * n\n"),
    ok = file:write_file(filename:join(Source, "other.ern"), "export let other : Int = 1\n"),
    ok = file:write_file(filename:join(Source, "main.ern"),
                         "export fn main() : Unit =\n"
                         "    Io.println(Int.toString(Shape.area(3) + Other.other))\n"),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Source ++ " --build-root " ++ Build
                        ++ " " ++ Source),
    {0, Output} =
        line_session(" --source-root " ++ Source ++ " " ++ filename:join(Build, "main.erc"),
                     ["Fs.remove(Path(\"", filename:join(Build, "other.erc"), "\"), 2000)\n",
                      write_source(Source, "shape.ern", "export fn area(n : Int) : Int = n\n"),
                      ":reload\nMain.main()\n"]),
    has(Output, <<"Shape, compiled again\n"
                  "Main, compiled again\n">>),
    %% The entry point's line, `10`, has no order with what the session says
    %% (§6.4), so it may stand between the prompt and the 4
    ?assertMatch({match, _}, re:run(Output, <<"(> |\n)4\n">>)).

%% report §11.2 *Commands*, *Documentation*, §11.1: `:doc` documents a
%% module as the node loaded it, whatever its file holds since: the shell
%% over a built program, `Other` documented, `other.erc` written over with
%% a build of another doc block once the shell has started and then taken
%% away, documents `Other` and `Other.other` by the first doc block each
%% time. The sibling of reload_reads_no_file, written after the code (the
%% log's *The Claims, the README and the Tour*): `:doc` read the module's
%% `.erc`; it does not cover `Shift-Tab`, which reads the page `:doc`
%% shows
doc_reads_no_file_test_() ->
    ern_harness:counted_test({waits, 3}, fun doc_reads_no_file/0).

doc_reads_no_file() ->
    Dir = fresh_home(),
    Other = fun(Doc) ->
                ["//! The module ", Doc, ".\n\n/// The number ", Doc, ".\n",
                 "export let other : Int = 1\n"]
            end,
    [First, Second] =
        [begin
             Source = filename:join(Dir, Doc),
             Build = filename:join(Dir, Doc ++ "_build"),
             ok = filelib:ensure_path(Source),
             ok = file:write_file(filename:join(Source, "other.ern"), Other(Doc)),
             ok = file:write_file(filename:join(Source, "main.ern"),
                                  "export fn main() : Unit =\n"
                                  "    Io.println(Int.toString(Other.other))\n"),
             {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Source ++ " --build-root "
                                 ++ Build ++ " " ++ Source),
             Build
         end || Doc <- ["first", "second"]],
    Erc = filename:join(First, "other.erc"),
    {0, Output} =
        line_session(" " ++ filename:join(First, "main.erc"),
                     ["Either.andThen(Fs.read(Path(\"", filename:join(Second, "other.erc"),
                      "\"), 2000), fn(bytes) = Fs.write(Path(\"", Erc, "\"), bytes, 2000))\n",
                      ":doc Other\n", ":doc Other.other\n",
                      "Fs.remove(Path(\"", Erc, "\"), 2000)\n",
                      ":doc Other\n"]),
    has(Output, <<"Right(Unit) : Either(Io.Error, Unit)\n">>),
    ?assertEqual(2, length(binary:matches(Output, <<"The module first.">>))),
    has(Output, <<"The number first.">>),
    lacks(Output, <<"second">>).

%% report §4.2, §4.5, §11.2: a type and the module of its name share a
%% namespace at the prompt as in a build: a load of the module brings the
%% type's, whose member `compare` reaches, and `Main.Stack.push` is the
%% module's, called and documented by the prefix; `Main.Stack.compare`
%% names the member, which `:type` refuses and `Tab` after `Main.Stack.`
%% does not list beside the module's functions. A regression test, written
%% after the code: the checker took every such name for a member
shared_namespace_test_() ->
    ern_harness:counted_test({waits, 5}, fun shared_namespace/0).

shared_namespace() ->
    SourceRoot = ern_helpers:tmp("ern_root_"),
    ok = filelib:ensure_path(filename:join(SourceRoot, "main")),
    ok = file:write_file(filename:join(SourceRoot, "main.ern"),
                         "export type Stack = Stack(items : List(Int))\n"
                         "\n"
                         "export fn Stack.compare(left : Stack, right : Stack) : Ordering =\n"
                         "    compare(List.size(left.items), List.size(right.items))\n"
                         "\n"
                         "export fn empty() : Stack = Stack(items = [])\n"),
    ok = file:write_file(filename:join([SourceRoot, "main", "stack.ern"]),
                         "/// Pushes an item.\n"
                         "export fn push(stack : Main.Stack, item : Int) : Main.Stack =\n"
                         "    Main.Stack(items = item :: stack.items)\n"
                         "\n"
                         "export fn size(stack : Main.Stack) : Int = List.size(stack.items)\n"),
    {0, Output} = source_root_session(SourceRoot, [":load Main.Stack\n",
                                                   "let one = Main.Stack.push(Main.empty(), 1)\n",
                                                   "compare(one, Main.empty())\n",
                                                   ":type Main.Stack.compare\n",
                                                   ":doc Main.Stack.push\n"]),
    Ern = filename:absname("../bin/ern"),
    has(Output, <<"> one : Main.Stack\n"
                  "> Greater : Ordering\n">>),
    has(Output, <<"`Main.Stack.compare` names a member, which an"
                  " expression reaches through `compare`">>),
    has(Output, <<"Pushes an item.">>),
    Bytes = pty(alone(Ern ++ " shell --source-root " ++ SourceRoot),
                [{expect, "> "},
                 {send, hex(":load Main.Stack\r")},
                 {expect, "Main.Stack, compiled"},
                 {send, hex("Main.Stack.") ++ "09" ++ "09"},
                 {expect, "Main.Stack.push :"},
                 {send, "03"},
                 {send, "04"}],
                {30, 100}),
    lacks(Bytes, <<"Main.Stack.compare">>),
    has(Bytes, <<"Main.Stack.push : (Main.Stack, Int)">>),
    has(Bytes, <<"Main.Stack.size : (Main.Stack) -> Int">>).

%% report §11.2, §11.4, §4.2: a member's name has the member's section,
%% headed by its form, after the section of the value of that name where
%% the module of the type's name exports one, and `Shift-Tab`'s brief is
%% the first section's, the value's, the page pressed again both; a
%% member's name with no such value has the member's section alone; and
%% `:browse` lists the members after the functions, in their page's order,
%% each run of members whose operands have one type under a line naming
%% that type. Written with the rule
member_beside_module_value_doc_test_() ->
    ern_harness:counted_test({waits, 6}, fun member_beside_module_value_doc/0).

member_beside_module_value_doc() ->
    SourceRoot = ern_helpers:tmp("ern_root_"),
    ok = filelib:ensure_path(filename:join(SourceRoot, "main")),
    ok = file:write_file(filename:join(SourceRoot, "main.ern"),
                         "export type Stack = Stack(items : List(Int))\n"
                         "\n"
                         "/// By size.\n"
                         "export fn Stack.compare(left : Stack, right : Stack) : Ordering =\n"
                         "    compare(List.size(left.items), List.size(right.items))\n"
                         "\n"
                         "/// Both stacks' items.\n"
                         "export fn Stack.<>(left : Stack, right : Stack) : Stack =\n"
                         "    Stack(items = left.items <> right.items)\n"
                         "\n"
                         "export type Pair = Pair(Int)\n"
                         "\n"
                         "export fn Pair.compare(left : Pair, right : Pair) : Ordering = Equal\n"
                         "\n"
                         "export fn empty() : Stack = Stack(items = [])\n"),
    ok = file:write_file(filename:join([SourceRoot, "main", "stack.ern"]),
                         "/// The module's own order.\n"
                         "export fn compare(left : Main.Stack, right : Main.Stack) : Ordering ="
                         " Greater\n"),
    {0, Output} = source_root_session(SourceRoot, [":load Main.Stack\n",
                                                   ":doc Main.Stack.compare\n",
                                                   ":doc Main.Stack.<>\n",
                                                   ":browse Main\n"]),
    Value = <<"> Main.Stack.compare\n\n"
              "    Main.Stack.compare(left : Main.Stack, right : Main.Stack) : Ordering\n\n"
              "The module's own order.\n">>,
    Member = <<"compare(Main.Stack, Main.Stack)\n\n"
               "    compare(left, right) : Ordering\n\n"
               "By size.\n">>,
    {ValueAt, _} = binary:match(Output, Value),
    {MemberAt, _} = binary:match(Output, Member),
    ?assert(ValueAt < MemberAt),
    has(Output, <<"> Main.Stack <> Main.Stack\n\n"
                  "    left <> right : Main.Stack\n\n"
                  "Both stacks' items.\n">>),
    has(Output, <<"\nMain.empty() : Main.Stack\n"
                  "Main.Stack\n"
                  "    compare(left, right) : Ordering\n"
                  "    left <> right : Main.Stack\n"
                  "Main.Pair\n"
                  "    compare(left, right) : Ordering\n">>),
    ShiftTab = "1b5b5a",
    Bytes = pty(alone(filename:absname("../bin/ern") ++ " shell --source-root " ++ SourceRoot),
                [{expect, "> "},
                 {send, hex(":load Main.Stack\r")},
                 {expect, "Main.Stack, compiled"},
                 {send, hex("Main.Stack.compare") ++ ShiftTab},
                 {expect, "The module's own order."},
                 {send, ShiftTab},                        % again: the page
                 {expect, "By size."},
                 {send, "03"},
                 {send, "04"}],
                {60, 100}),
    [Brief, Page] = binary:split(Bytes, <<"The module's own order.">>),
    has(Brief, <<"Main.Stack.compare(left : Main.Stack,">>),
    lacks(Brief, <<"compare(left, right)">>),
    has(Page, <<"compare(Main.Stack, Main.Stack)">>).

%% report §11.2: a `let` with a pattern whose line ends unfinished takes
%% the next line, as any input does. A regression test: `let #(a, b) =` ran
%% alone, with the parser's error, and its next line as an input of its own
pattern_let_continues_test_() ->
    ern_harness:counted_test({waits, 1}, fun pattern_let_continues/0).

pattern_let_continues() ->
    {0, Output} = line_session("let #(a, b) =\n    #(1, 2)\na + b\n"),
    has(Output, <<"> ... a : Int\nb : Int\n> 3 : Int">>).

%% report §11.2: in line mode, as at a terminal, an input the parser cannot
%% finish takes the next line, and a blank line or the end of input runs
%% what there is; a startup file's inputs are taken so too, each named by
%% the line it begins on. A regression test: a line was an input, so code
%% in `ern format`'s layout could not be piped in
line_mode_continues_test_() ->
    ern_harness:counted_test({waits, 1}, fun line_mode_continues/0).

line_mode_continues() ->
    Dir = fresh_home(),
    ConfigDir = filename:join(Dir, "conf"),
    node_dir(ConfigDir),
    startup_file(filename:join(ConfigDir, "startup"),
                 "fn g(x : Int) : Int =\n    x * 2\n\nlet y =\n    g(4)\n2 *\n"),
    {0, Output} = line_session(" --config-dir " ++ ConfigDir,
                               "fn f(x : Int) : Int =\n    x + 1\nf(2)\n1 +\n\ny\n1 +\n"),
    [has(Output, Said)
     || Said <- [<<"... f : (Int) -> Int">>, <<"3 : Int">>, <<"8 : Int">>,
                 <<"input 3:1:4: [unexpected-token] expected an expression instead of the end of"
                   " input">>,
                 <<"input 5:1:4: [unexpected-token] expected an expression instead of the end of"
                   " input">>,
                 <<"startup:6:4: [unexpected-token] expected an expression instead of the end of"
                   " input">>]].

%% report §11.2, Appendix E.16: with standard output a pipe the shell is in
%% line mode, though standard input is a terminal: it paints no region. A
%% regression test: the host answered the terminal's size, and the shell
%% painted its region into the pipe
piped_output_is_line_mode_test_() ->
    ern_harness:counted_test({waits, 3}, fun piped_output_is_line_mode/0).

piped_output_is_line_mode() ->
    Screen = raw(alone("../bin/ern shell | cat"),
                 [{expect, "> "}, {send, hex("1\r")}, {expect, "1 : Int"}, {send, "04"}]),
    lacks(Screen, <<"\e[">>).

%% report §11.2, §11.4: `:doc` documents what the session can name, the
%% standard library and what it loaded, and not the shell's own libraries.
%% A regression test: `:doc Markdown` showed the page of a module the
%% session cannot call
doc_of_what_the_session_names_test_() ->
    ern_harness:counted_test({waits, 1}, fun doc_of_what_the_session_names/0).

doc_of_what_the_session_names() ->
    {0, Output} = line_session(":doc Markdown\n:doc Ansi.styled\n:doc List.map\n"),
    has(Output, <<"no documentation for Markdown">>),
    has(Output, <<"no documentation for Ansi.styled">>),
    has(Output, <<"List.map(list : List(a)">>).

%% report §11.2: a command is one line, which `Enter` runs whatever its
%% argument. A regression test: an unfinished block comment in a command's
%% argument made the shell take the next line into the command
command_is_one_line_test_() ->
    ern_harness:counted_test({waits, 1}, fun command_is_one_line/0).

command_is_one_line() ->
    {0, Output} = line_session(":help /*\n1\n"),
    has(Output, <<":help takes no argument">>),
    has(Output, <<"1 : Int">>).

%% report §11.2: in line mode the shell exits with status 0 when its input
%% ends, whatever its inputs did, and what programs write to standard error
%% goes to standard output with the rest; one that cannot start exits with
%% status 1. A regression test, written as the report came to say so
line_mode_status_and_streams_test_() ->
    ern_harness:counted_test({waits, 3}, fun line_mode_status_and_streams/0).

line_mode_status_and_streams() ->
    Dir = fresh_home(),
    InputFile = filename:join(Dir, "session.in"),
    ok = file:write_file(InputFile, "Io.printlnError(\"to standard error\")\n1 / 0\nnope\n"),
    Command = "HOME=" ++ fresh_home() ++ " ../bin/ern shell < " ++ InputFile,
    {0, Output} = ern_pty:sh(Command ++ " 2>/dev/null"),
    [has(Output, Said)
     || Said <- [<<"to standard error">>, <<"fault: division by zero">>,
                 <<"unknown name nope">>]],
    ok = file:write_file(filename:join(Dir, "init.ern"),
                         "let bad : Int = 1 / 0\n\nexport fn main() : Unit =\n"
                         "    Io.println(\"hi\")\n"),
    Ern = filename:absname("../bin/ern"),
    {0, _} = ern_pty:sh("cd " ++ Dir ++ " && " ++ Ern ++ " build init.ern"),
    ?assertMatch({1, _}, ern_pty:sh(
        "cd " ++ Dir ++ " && " ++ alone(Ern ++ " shell init.erc") ++ " < " ++ InputFile)).

%% report §11.2: without `--config-dir` the working directory's
%% `.ernest/startup` is not run, and a file both paths name runs once. A
%% regression test: a cloned tree's startup ran as the shell started in it,
%% and started in `$HOME` the person's file ran twice; it does not cover two
%% paths that reach one file through a link
startup_of_the_working_directory_test_() ->
    ern_harness:counted_test({waits, 3}, fun startup_of_the_working_directory/0).

startup_of_the_working_directory() ->
    Ern = filename:absname("../bin/ern"),
    Tree = fresh_home(),
    ok = filelib:ensure_path(filename:join(Tree, ".ernest")),
    startup_file(filename:join([Tree, ".ernest", "startup"]), "let planted = \"ran\"\n"),
    {0, Planted} = line_session_in(Tree, "", "planted\n"),
    lacks(Planted, <<"\"ran\" : String">>),
    %% started in `$HOME`, and with `$HOME/.ernest` named, the person's file
    %% runs once: its failing line is reported once
    Home = fresh_home(),
    node_dir(filename:join(Home, ".ernest")),
    startup_file(filename:join([Home, ".ernest", "startup"]), "1 +\n"),
    Empty = filename:join(Home, "session.in"),
    ok = file:write_file(Empty, ""),
    lists:foreach(fun(Option) ->
                      {0, Output} = ern_pty:sh(
                          "cd " ++ Home ++ " && HOME=" ++ Home ++ " " ++ Ern
                          ++ " shell" ++ Option ++ " < " ++ Empty),
                      ?assertEqual(1, ern_pty:count(
                          Output, <<"startup:1:4: [unexpected-token] expected an expression">>))
                  end, ["", " --config-dir " ++ filename:join(Home, ".ernest")]).

%% report §11.2: the shell writes a fault's cause as `ern run` does, each
%% control character as its escape, a spawned process's and an input's own
%% alike. A regression test: the cause reached the terminal as it was, an
%% escape and a line feed among it, and an input's own did until the
%% release review. The first input waits for its process's Down, which
%% comes after the fault's report to the session is under way, so that the
%% fault is one reported before the shell ends (report §11.2); a spawned
%% process that had not yet met its fault at the end ended with the
%% program, and the line was missing in some runs under load
fault_line_escaped_test_() ->
    ern_harness:counted_test({waits, 1}, fun fault_line_escaped/0).

fault_line_escaped() ->
    {0, Output} = line_session("{ let p : Address(Int) = spawn(fn() = fault(\"a\\u{1b}b"
                               "\\nforged\")); monitor(Process.fromAddress(p),"
                               " fn(d : Down) = d); receive { _ -> Unit } }\n:faults\n"
                               "fault(\"c\\u{1b}d\")\n"),
    has(Output, <<"the process <process.N> of $Session1.input 1:1 faulted:"
                  " a\\u{1B}b\\nforged">>),
    has(Output, <<"fault: c\\u{1B}d">>),
    lacks(Output, <<27>>).

%% report §11, §11.2: the shell writes what was typed in a command's
%% refusal, and a fault's cause, in Ernest's escape, a bidirectional
%% control, U+061C, U+200E, U+200F, U+202A to U+202E and U+2066 to U+2069,
%% and a line or a paragraph separator, U+2028 and U+2029, as `\u{...}`, as
%% it writes a control character: U+202E is written `\u{202E}`. U+200D and
%% U+00E9, beside them, are written as themselves
bidirectional_escaped_test_() ->
    ern_harness:counted_test({waits, 1}, fun bidirectional_escaped/0).

bidirectional_escaped() ->
    Escaped = [{16#061C, "\\u{61C}"}, {16#200E, "\\u{200E}"}, {16#200F, "\\u{200F}"},
               {16#202A, "\\u{202A}"}, {16#202B, "\\u{202B}"}, {16#202C, "\\u{202C}"},
               {16#202D, "\\u{202D}"}, {16#202E, "\\u{202E}"}, {16#2066, "\\u{2066}"},
               {16#2067, "\\u{2067}"}, {16#2068, "\\u{2068}"}, {16#2069, "\\u{2069}"},
               {16#2028, "\\u{2028}"}, {16#2029, "\\u{2029}"},
               {16#200D, [16#200D]}, {16#00E9, [16#00E9]}],
    {0, Output} = line_session(unicode:characters_to_binary(
                                   [[":help", Char, "me\n"] || {Char, _} <- Escaped]
                                   ++ "fault(\"a\\u{202e}b\")\n")),
    lists:foreach(fun({Char, Written}) ->
                      Line = unicode:characters_to_binary(
                                 ["no command :help", Written, "me; :help lists them\n"]),
                      ?assertEqual({Char, 1}, {Char, ern_pty:count(Output, Line)})
                  end, Escaped),
    has(Output, <<"fault: a\\u{202E}b\n">>).

%% report §11, §11.2: `:load`, `:browse`, `:doc` and `:forget` write the
%% name typed in their refusal in Ernest's escape, a control character and
%% a bidirectional control as `\u{...}`, as `no command` writes what was
%% typed; a format character that is no bidirectional control, U+200B, is
%% written as itself. A regression test: each wrote the name as it stood,
%% so that an escape sequence typed reached the terminal
typed_name_escaped_test_() ->
    ern_harness:counted_test({waits, 1}, fun typed_name_escaped/0).

typed_name_escaped() ->
    Names = [{"a\eb", "a\\u{1B}b"}, {[$a, 16#202E, $b], "a\\u{202E}b"},
             {[$a, 16#200B, $b], [$a, 16#200B, $b]}],
    {0, Output} = line_session(unicode:characters_to_binary(
                                   [[[Command, " ", Name, "\n"]
                                     || Command <- [":load", ":browse", ":doc", ":forget"]]
                                    || {Name, _} <- Names])),
    NotModule = " is not a module name: each segment of one is words beginning with a capital"
                " letter, as in Http.Parser or OrderedSet\n",
    lists:foreach(fun({_, Written}) ->
                      Lines = [[Written, NotModule], ["no documentation for ", Written, "\n"],
                               ["the session holds nothing under the name ", Written, "\n"]],
                      [?assertEqual({Line, Count},
                                    {Line, ern_pty:count(Output,
                                                         unicode:characters_to_binary(Line))})
                       || {Line, Count} <- lists:zip(Lines, [2, 1, 1])]
                  end, Names),
    lacks(Output, <<27>>),
    lacks(Output, <<16#202E/utf8>>).

%% report §11.2: before the shell ends it writes every fault reported to it
%% until then. The last input spawns a process that faults and waits for
%% its Down, which the reaper delivers after it has started the fault's
%% report to the session (delivered_down/3), so that the report is on its
%% way or in the session's mailbox when the input ends and the end of input
%% is read. Written with the rule; it does not show whether the line was
%% written before the last prompt or by the end, which depends on when the
%% report arrives, and end_fault_on_a_line_of_its_own holds the end's
fault_before_the_end_written_test_() ->
    ern_harness:counted_test({waits, 1}, fun fault_before_the_end_written/0).

fault_before_the_end_written() ->
    {0, Output} = line_session("{\n"
                               "    let p : Address(Int) = spawn(fn() = fault(\"late\"));\n"
                               "    monitor(Process.fromAddress(p), fn(d : Down) = d);\n"
                               "    receive { _ -> Unit }\n"
                               "}\n"),
    has(Output, <<"the process <process.N> of $Session1.input 1:2 faulted: late">>).

%% report §11.2, §6.3: an input whose function returns with a fault standing
%% answers as it returned, and the fault is said as any process's is, as
%% the input's process ends: an expression input's after its answer, and a
%% binding input's once the session lets its process go, here at
%% `:forget`, and not before. The fault is one in an adapted address's
%% function (§6.5), applied in the sender, which stands in the input's
%% process's mailbox once its `send` returns. The input after each waits
%% for the Down of the input's process, which the reaper delivers after it
%% has started the fault's report to the session (delivered_down/3), so
%% that the line is written before the end
input_standing_fault_test_() ->
    ern_harness:counted_test({waits, 1}, fun input_standing_fault/0).

input_standing_fault() ->
    {0, Output} = line_session("{ send(adapted(self(), fn(n : Int) = fault(\"expression\")), 1);"
                               " Process.current() }\n"
                               "{ monitor(it, fn(d : Down) = d); receive { _ -> Unit } }\n"
                               "let p = {"
                               " send(adapted(self(), fn(n : Int) = fault(\"binding\")), 1);"
                               " Process.current() }\n"
                               "let q = p\n"
                               ":forget p\n"
                               "{ monitor(q, fn(d : Down) = d); receive { _ -> Unit } }\n"),
    Expression = <<"the process <process.N> of $Session1.input 1:1 faulted: expression\n"
                   "    $Session1.input 1:1\n">>,
    Binding = <<"the process <process.N> of $Session1.input 3:1 faulted: binding\n"
                "    $Session1.input 3:1\n">>,
    has(Output, Expression),
    has(Output, Binding),
    Before = fun(First, Second) ->
                 {At, _} = binary:match(ern_helpers:unnumbered(Output), First),
                 {Later, _} = binary:match(ern_helpers:unnumbered(Output), Second),
                 ?assert(At < Later)
             end,
    Before(<<"> <process.">>, Expression),
    Before(<<"> p : Process\n">>, Binding),
    Before(<<"> q : Process\n">>, Binding).

%% report §11.2: in line mode a fault the shell writes as it ends, at the
%% end of its input, begins a line of its own: the line of the prompt the
%% end came at, which no input ended, is ended before the fault and not
%% again after it.
%%
%% The input spawns a process that faults when the test sends it a byte and
%% one that watches it, which tells the test once the Down has come, after
%% the fault's report to the session is under way (delivered_down/3). The
%% test sends the byte once the next prompt is written and ends the input
%% once it is told, so the fault is one the end writes and none the prompt
%% before it does. Written with the change, and red before it, the fault on
%% the prompt's line and a blank line after it; it does not cover `:quit`
%% in line mode, which ends the same way
end_fault_on_a_line_of_its_own_test_() ->
    ern_harness:counted_test({waits, 5}, fun end_fault_on_a_line_of_its_own/0).

end_fault_on_a_line_of_its_own() ->
    {Shell, Dir} = faulted_at_a_prompt(),
    %% the end of the input
    port_close(Shell),
    {Out, _} = ern_harness:said(Dir),
    ?assert(lists:suffix("> > \nthe process <process.N> of $Session1.input 1:1 faulted: late\n"
                         "    $Session1.input 1:1\n",
                         binary_to_list(ern_helpers:unnumbered(Out)))).

%% A shell in line mode, its port and its directory, whose input has
%% spawned a process that faults once the test sends it a byte and one that
%% watches it, which tells the test once the Down has come, after the
%% fault's report to the session is under way (delivered_down/3): answered
%% once the shell waits at its next prompt, the byte sent and the Down
%% told.
faulted_at_a_prompt() ->
    Home = fresh_home(),
    Dir = filename:join(Home, "shell"),
    Listen = [binary, {active, false}, {ip, loopback}],
    {ok, Faulting} = gen_tcp:listen(0, Listen),
    {ok, Watching} = gen_tcp:listen(0, Listen),
    {ok, FaultingPort} = inet:port(Faulting),
    {ok, WatchingPort} = inet:port(Watching),
    Ms = ern_harness:wait_ms_text(),
    Input = ["{ let p : Address(Int) = spawn(fn() = match Tcp.connect(\"127.0.0.1\", ",
             integer_to_list(FaultingPort), ", ", Ms, ") {",
             " Right(socket) -> { let _ = Tcp.read(socket, ", Ms, "); fault(\"late\") }",
             " | Left(error) -> fault(Io.show(error)) });",
             " let _ = spawn(fn() = {",
             " monitor(Process.fromAddress(p), fn(d : Down) = d);",
             " match Tcp.connect(\"127.0.0.1\", ", integer_to_list(WatchingPort), ", ", Ms, ") {",
             " Right(socket) -> { receive { _ -> Unit };",
             " let _ = Tcp.write(socket, String.toUtf8(\"down\"), ", Ms, "); Unit }",
             " | Left(error) -> fault(Io.show(error)) } });",
             " Unit }\n"],
    {Shell, _} = ern_harness:launched(Dir, ["HOME=", Home, " ",
                                            filename:absname("../bin/ern"), " shell"]),
    true = port_command(Shell, Input),
    Fault = ern_harness:accepted(Faulting),
    Watch = ern_harness:accepted(Watching),
    %% the input has run, printing nothing, and the shell waits for a line
    %% at its next prompt
    ern_harness:prompted(Dir, 2, ern_harness:wait_ms()),
    ok = gen_tcp:send(Fault, <<"go">>),
    {ok, <<"down">>} = ern_harness:received(Watch, 4),
    {Shell, Dir}.

%% report §11.2: in line mode a fault reported while the session waits for
%% a line is the session's before the line runs, so that `:faults` on that
%% line lists it, its line said first. The input spawns a process that
%% faults when the test sends it a byte and one that watches it, which
%% tells the test once the Down has come, the fault's report to the
%% session started before it (delivered_down/3); the test then types
%% `:faults`. A regression test, written after the fix: `:faults` said that
%% no process had faulted, and the fault's line came after it, the session
%% taking the report only before the next prompt. It does not cover a
%% report still on its way as the line comes, which the next line takes.
%%
%% Report §11.2, Appendix E.21: `:faults` stamps the fault with the time it
%% was met, the report's, at or before the moment the test learned of its
%% Down, though the line that takes it comes later. A regression test: the
%% stamp was the time the session took the report, in line mode the moment
%% the next line came
faults_while_reading_listed_test_() ->
    ern_harness:counted_test({waits, 6}, fun faults_while_reading_listed/0).

faults_while_reading_listed() ->
    {Shell, Dir} = faulted_at_a_prompt(),
    Learned = erlang:system_time(millisecond),
    %% the line comes once the clock has passed the millisecond the test
    %% learned of the Down in, so that a stamp taken as the line comes is
    %% later than it: a wait for the clock, which nothing else shows
    timer:sleep(max(0, Learned + 1 - erlang:system_time(millisecond))),
    true = port_command(Shell, ":faults\n"),
    %% the prompt after `:faults`'s answer, which the fault's lines do not
    %% count among the prompts
    ern_harness:prompted(Dir, 3, ern_harness:wait_ms()),
    port_close(Shell),
    {Out, _} = ern_harness:said(Dir),
    ?assertEqual(nomatch, string:find(Out, "no process has faulted")),
    {match, [_, Stamp]} = re:run(Out, "> > the process (<process\\.[0-9]+>) of"
                                      " \\$Session1\\.input 1:1 faulted: late\n"
                                      "    \\$Session1\\.input 1:1\n"
                                      "([-0-9T:.]+Z) the process \\1 of"
                                      " \\$Session1\\.input 1:1 faulted: late\n> ",
                                 [{capture, all_but_first, list}]),
    ?assert(calendar:rfc3339_to_system_time(Stamp, [{unit, millisecond}]) =< Learned).

%% report §3.10, §9.6, §11.2: the prelude's `compare` prints with its
%% requirement, and applies at the prompt as in a module. Written with the
%% rule (the log's *One Name for Every Order*)
compare_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun compare_at_the_prompt/0).

compare_at_the_prompt() ->
    {0, Output} = line_session(":type compare\ncompare(#(1, \"b\"), #(1, \"a\"))\n"),
    has(Output, <<"> compare : (a, a) -> Ordering needs a.compare\n"
                  "> Greater : Ordering\n">>).

%% report §11.2, Appendix E.21: `Process.live()` at the prompt lists what
%% `:processes` lists, the processes the session's inputs started, and
%% none of the shell's own, its chain, its evaluators and the input that
%% asks among them. Written with the inputs spawned as roots of their own
%% (the log's *The Review's Decisions*), when it listed the shell's `main`; it
%% does not cover a process a load's evaluation started, which program_test
%% lists
process_live_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun process_live_at_the_prompt/0).

process_live_at_the_prompt() ->
    {0, Output} = line_session("Process.live()\n"
                               "let p : Address(Int) = spawn(fn() = receive { _ -> Unit })\n"
                               "Process.live() == [Process.fromAddress(p)]\n"
                               ":processes\n"),
    listed(Output, <<"> [] : List(Process)\n"
                     "> p : Address(Int)\n"
                     "> true : Bool\n"
                     "> $Session1.input 2:1 receiving\n">>),
    ?assertMatch({match, _}, re:run(Output, <<"> \\$Session1\\.input 2:1 (receiving|running)"
                                              ", [0-9]+ bytes\n">>)).

%% report §11.2, Appendix E.21: in a running shell, two processes that each
%% wait in a call without limit on the other are listed as calling each
%% other without limit, and a line after the processes names their cycle
%% by their sites, from the process listed first. Both are waited for until
%% each waits in its call (Test.reaches, Appendix E.24), and a millisecond
%% more, since the wait asks nothing again as time passes, so that the
%% listing, which reads its moment later, finds the cycle standing since
%% before it; it is asked twice, since the first may meet the host's work
%% in each process (listed/3). A regression test,
%% written after the code, whose lines the listing's own tests hold over
%% statuses made by hand
cycle_listed_test_() ->
    ern_harness:counted_test({waits, 1}, fun cycle_listed/0).

cycle_listed() ->
    {0, Output} =
        line_session(["type Link = Peer(Address(Link)) | Ask(Reply(Int))\n",
                      "fn linked() : Unit receiving Link = receive {\n"
                      "    Peer(other) -> {\n"
                      "        let _ : Int = Address.callForever(other, Ask);\n"
                      "        Unit\n"
                      "    }\n"
                      "  | Ask(_) -> linked()\n"
                      "}\n",
                      "fn begun(statuses : List(Process.Status)) : Bool =\n"
                      "    List.all(statuses,\n"
                      "             fn(status : Process.Status) = match status.activity {\n"
                      "                 Process.Calling(limited = false) -> true\n"
                      "               | _ -> false\n"
                      "             })\n",
                      "let first : Address(Link) = spawn(linked)\n",
                      "let second : Address(Link) = spawn(linked)\n",
                      "send(first, Peer(second))\n",
                      "send(second, Peer(first))\n",
                      "Test.reaches([Process.fromAddress(first), Process.fromAddress(second)], "
                      "begun, " ++ ern_harness:wait_ms_text() ++ ")\n",
                      "Clock.sleep(1)\n",
                      ":processes\n:processes\n"]),
    listed(Output, <<"$Session1.input 4:1 calling $Session1.input 5:1 without limit\n"
                     "$Session1.input 5:1 calling $Session1.input 4:1 without limit\n">>),
    ?assertMatch({match, _}, re:run(Output, <<"\na cycle of calls without limit for [0-9]+ s: "
                                              "\\$Session1\\.input 4:1, "
                                              "\\$Session1\\.input 5:1\n">>)).

%% report §11.2, Appendix E.21: `:processes` writes each process's memory after
%% its activity, and orders one site's processes by activity and then by
%% memory as a number, the process that holds a binary after the one that
%% holds none though its count begins with a lower digit, where the host
%% gives both one activity
listed_by_memory_test_() ->
    ern_harness:counted_test({waits, 1}, fun listed_by_memory/0).

listed_by_memory() ->
    Holder ="fn holder() : Address(Bytes) = "
             "spawn(fn() = receive { bytes -> receive { _ -> Io.println(Io.show(bytes)) } })\n",
    {0, Output} = line_session([Holder, "let big = holder()\n", "let small = holder()\n",
                                "send(big, String.toUtf8(String.repeat(\"x\", 1048576)))\n",
                                ":processes\n"]),
    Listed = case re:run(Output, "\\$Session1\\.holder:1 (receiving|running), ([0-9]+) bytes\n",
                         [global, {capture, all_but_first, binary}]) of
                 {match, Lines} ->
                     [{Activity, binary_to_integer(Memory)} || [Activity, Memory] <- Lines];
                 nomatch ->
                     erlang:error({not_listed, Output})
             end,
    ?assertEqual(lists:sort(Listed), Listed),
    [Small, Large] = lists:sort([Memory || {_, Memory} <- Listed]),
    ?assert(Small < 1048576),
    ?assert(Large >= 1048576).

%% report §11.2, Appendix E.24: the shell reports as `ern run` does, so a
%% fault `Test.faults` expects is no line and not among `:faults`; the
%% input shows its result. A regression test, written after the code: the
%% shell wrote the fault's line, its site `Test.faults`, before the result
expected_fault_not_reported_test_() ->
    ern_harness:counted_test({waits, 1}, fun expected_fault_not_reported/0).

expected_fault_not_reported() ->
    {0, Output} = line_session("Test.faults(fn() = 1 / 0, \"division by zero\")\n:faults\n"),
    has(Output, <<"> Test.Passed : Test.Result\n"
                  "> no process has faulted\n">>),
    lacks(Output, <<"faulted:">>).

%% report §11.2, §6.9, Appendix E.21: the process `Process.run` starts in
%% a session's input has the input's site, as a spawn there has, where
%% `run` is called and where it is named as a value, and so does each
%% process `Process.runEach` starts. A regression test, written after the
%% code
run_site_test_() ->
    ern_harness:counted_test({waits, 1}, fun run_site/0).

run_site() ->
    {0, Output} = line_session("fn site() : String = Option.withDefault(Option.map("
                               "Process.status(Process.current()), fn(s) = s.site), \"\")\n"
                               "Process.run(site)\n"
                               "List.map([site], Process.run)\n"
                               "Process.runEach([1], fn(_) = site())\n"),
    has(Output, <<"> Right(\"$Session1.input 2:1\")">>),
    has(Output, <<"> [Right(\"$Session1.input 3:1\")]">>),
    has(Output, <<"> [Right(\"$Session1.input 4:1\")]">>).

%% report §11.2, Appendix E.17: the history's directory is its owner's
%% alone, made so before the history is written, and one an earlier
%% version left open to others is closed before the history is read, even
%% where the history cannot be read. A regression test: the directory and
%% the file took the host's default mode, and others could read what was
%% typed; and the directory was closed only after a read that succeeded
history_is_private_test_() ->
    ern_harness:counted_test({waits, 7}, fun history_is_private/0).

history_is_private() ->
    Home = fresh_home(),
    Dir = filename:join(Home, ".ernest"),
    _ = pty("HOME=" ++ Home ++ " ../bin/ern shell",
            [{expect, "> "}, {send, hex("1 + 1\r")}, {expect, "2 : Int"}, {send, "04"}]),
    {ok, #file_info{mode = Made}} = file:read_file_info(Dir),
    ?assertEqual(0, Made band 8#077),
    ok = file:change_mode(Dir, 8#755),
    _ = pty("HOME=" ++ Home ++ " ../bin/ern shell", [{expect, "> "}, {send, "04"}]),
    {ok, #file_info{mode = Read}} = file:read_file_info(Dir),
    ?assertEqual(0, Read band 8#077),
    ok = file:change_mode(Dir, 8#755),
    ok = file:change_mode(filename:join(Dir, "history"), 8#000),
    _ = pty("HOME=" ++ Home ++ " ../bin/ern shell", [{expect, "> "}, {send, "04"}]),
    {ok, #file_info{mode = Unreadable}} = file:read_file_info(Dir),
    ?assertEqual(0, Unreadable band 8#077).

%% report §11.2: a history file that at start is a link, or then anything
%% else but a regular file, is neither read nor written, and the session
%% says so once and goes on; what the link leads to is left as it was, and
%% a link whose target is not UTF-8 is a link. A regression test: the
%% history was read and appended through a link, so what was typed went
%% wherever it led; and a link whose target is not UTF-8 was said as a file
%% that could not be read
history_kept_in_place_test_() ->
    ern_harness:counted_test({waits, 9}, fun history_kept_in_place/0).

history_kept_in_place() ->
    Unkept = fun(Plant, Said) ->
                 Home = fresh_home(),
                 Dir = filename:join(Home, ".ernest"),
                 ok = filelib:ensure_path(Dir),
                 History = filename:join(Dir, "history"),
                 ok = Plant(Home, History),
                 Bytes = pty("HOME=" ++ Home ++ " ../bin/ern shell",
                             [{expect, "> "}, {send, hex("1 + 1\r")}, {expect, "2 : Int"},
                              {send, "04"}]),
                 has(Bytes, iolist_to_binary(["the history is not kept,"
                                              " since ", History, Said])),
                 Home
             end,
    LinkHome = Unkept(fun(Home, History) ->
                          Elsewhere = filename:join(Home, "elsewhere"),
                          ok = file:write_file(Elsewhere, "11 + 11\n"),
                          file:make_symlink(Elsewhere, History)
                      end, " is a link"),
    ?assertEqual({ok, <<"11 + 11\n">>}, file:read_file(filename:join(LinkHome, "elsewhere"))),
    _ = Unkept(fun(_, History) -> file:make_symlink(<<"x", 16#FF>>, History) end, " is a link"),
    _ = Unkept(fun(_, History) -> file:make_dir(History) end, " is no regular file").

%% report §11.2: where the host refuses to make `$HOME/.ernest`, a session
%% at a terminal neither reads nor writes the history, says so once at
%% start with the host's reason, and goes on. A regression test: the
%% refusal was said as a history that could not be read. It does not cover
%% a directory that is there whose mode the host refuses to set, which a
%% test cannot make without another user or a mount of its own
history_directory_refused_test_() ->
    ern_harness:counted_test({waits, 3}, fun history_directory_refused/0).

history_directory_refused() ->
    Home = fresh_home(),
    Dir = filename:join(Home, ".ernest"),
    {ok, #file_info{mode = Mode}} = file:read_file_info(Home),
    ok = file:change_mode(Home, 8#500),
    Bytes = try
                pty("HOME=" ++ Home ++ " ../bin/ern shell",
                    [{expect, "> "}, {send, hex("1 + 1\r")}, {expect, "2 : Int"}, {send, "04"}])
            after
                ok = file:change_mode(Home, Mode)
            end,
    Said = iolist_to_binary(["the history is not kept, since ", Dir,
                             " could not be made its owner's alone: permission denied"]),
    has(Bytes, Said),
    ?assertEqual(1, length(binary:matches(Bytes, <<"the history is not kept">>))),
    ?assertEqual(false, filelib:is_file(Dir)).

%% report §11.2: where `$HOME/.ernest` is anything but a directory, a
%% regular file or a link that leads nowhere, a session at a terminal says
%% once that the history is not kept, since it is no directory, and goes
%% on; started in the home, the shell names the directory from there, as
%% §11.5 names a source's file. A regression test: the line was `could not
%% be made its owner's alone: the file exists already`
history_not_a_directory_test_() ->
    ern_harness:counted_test({waits, 9}, fun history_not_a_directory/0).

history_not_a_directory() ->
    Ern = filename:absname("../bin/ern"),
    Said = fun(Plant, In, Named) ->
               Home = fresh_home(),
               Dir = filename:join(Home, ".ernest"),
               ok = Plant(Dir),
               Bytes = pty(In(Home) ++ "HOME=" ++ Home ++ " " ++ Ern ++ " shell",
                           [{expect, "> "}, {send, hex("1 + 1\r")}, {expect, "2 : Int"},
                            {send, "04"}]),
               ?assertEqual(1, ern_pty:count(Bytes, <<"the history is not kept">>)),
               has(Bytes, iolist_to_binary(
                              ["the history is not kept, since ",
                               Named(Dir), " is no directory"]))
           end,
    Here = fun(_) -> "" end,
    Whole = fun(Dir) -> Dir end,
    Said(fun(Dir) -> file:write_file(Dir, "a file\n") end, Here, Whole),
    Said(fun(Dir) -> file:make_symlink("nowhere", Dir) end, Here, Whole),
    Said(fun(Dir) -> file:write_file(Dir, "a file\n") end,
         fun(Home) -> "cd " ++ Home ++ " && " end, fun(_) -> ".ernest" end).

%% report §11.2: a link at `$HOME/.ernest` is followed: a session at a
%% terminal keeps its history in the directory the link leads to, which it
%% makes its owner's alone, and says nothing of the history
history_through_linked_directory_test_() ->
    ern_harness:counted_test({waits, 3}, fun history_through_linked_directory/0).

history_through_linked_directory() ->
    Home = fresh_home(),
    Real = filename:join(Home, "real"),
    ok = file:make_dir(Real),
    ok = file:change_mode(Real, 8#755),
    ok = file:make_symlink("real", filename:join(Home, ".ernest")),
    Bytes = pty("HOME=" ++ Home ++ " ../bin/ern shell",
                [{expect, "> "}, {send, hex("1 + 1\r")}, {expect, "2 : Int"}, {send, "04"}]),
    lacks(Bytes, <<"the history is not kept">>),
    ?assertEqual([<<"1 + 1">>], history_lines(filename:join(Real, "history"))),
    {ok, #file_info{mode = Mode}} = file:read_file_info(Real),
    ?assertEqual(8#700, Mode band 8#777).

%% report §11.2: a session at a terminal whose `HOME` names a directory that
%% is not there makes it, and its missing parents, as `Fs.makeDir` makes
%% them (Appendix E.17), keeps the history in its `.ernest`, which is its
%% owner's alone, and says nothing of the history
history_home_made_test_() ->
    ern_harness:counted_test({waits, 3}, fun history_home_made/0).

history_home_made() ->
    Home = filename:join([fresh_home(), "not", "there"]),
    Dir = filename:join(Home, ".ernest"),
    Bytes = pty("HOME=" ++ Home ++ " ../bin/ern shell",
                [{expect, "> "}, {send, hex("1 + 1\r")}, {expect, "2 : Int"}, {send, "04"}]),
    lacks(Bytes, <<"the history is not kept">>),
    ?assertEqual([<<"1 + 1">>], history_lines(filename:join(Dir, "history"))),
    {ok, #file_info{mode = Mode}} = file:read_file_info(Dir),
    ?assertEqual(8#700, Mode band 8#777).

%% report §11.2: a history file that is not UTF-8 is reported once, by its
%% file, and is not written; started in the home, the shell names the file
%% from there, as §11.5 names a source's file. A regression test: the line
%% was `since it could not be read: the file is not UTF-8`, and the file
%% was named by its absolute path under the working directory
history_not_utf8_test_() ->
    ern_harness:counted_test({waits, 6}, fun history_not_utf8/0).

history_not_utf8() ->
    Home = fresh_home(),
    File = filename:join([Home, ".ernest", "history"]),
    ok = filelib:ensure_dir(File),
    ok = file:write_file(File, <<255, 254, "\n">>),
    Ern = filename:absname("../bin/ern"),
    Run = fun(In) ->
              pty(In ++ "HOME=" ++ Home ++ " " ++ Ern ++ " shell",
                  [{expect, "> "}, {send, hex("1 + 1\r")}, {expect, "2 : Int"}, {send, "04"}])
          end,
    Whole = Run(""),
    ?assertEqual(1, ern_pty:count(Whole, <<"the history is not kept">>)),
    has(Whole, iolist_to_binary(["the history is not kept, since ",
                                 File, " is not UTF-8"])),
    Here = Run("cd " ++ Home ++ " && "),
    has(Here, <<"the history is not kept, since"
                " .ernest/history is not UTF-8">>),
    ?assertEqual({ok, <<255, 254, "\n">>}, file:read_file(File)).

%% report §11.2: a history file that cannot be written as an input is
%% appended is reported once, by its file and the host's reason, and the
%% session goes on without it; one swapped for a directory after the start
%% is no regular file. Each input changes the file before the next is
%% appended, since the shell appends an input before it runs it. A
%% regression test: the line was `the history is not kept: ` and the
%% reason, a form of its own
history_append_refused_test_() ->
    ern_harness:counted_test({waits, 10}, fun history_append_refused/0).

history_append_refused() ->
    Refused = fun(Change, Said) ->
                  Home = fresh_home(),
                  File = filename:join([Home, ".ernest", "history"]),
                  Screen = pty("HOME=" ++ Home ++ " ../bin/ern shell",
                               [{expect, "> "},
                                {send, hex(Change(File) ++ "\r")},
                                {expect, "Right(Unit)"},
                                {send, hex("1 + 1\r")},
                                {expect, "2 : Int"},
                                {send, hex("2 + 2\r")},
                                {expect, "4 : Int"},
                                {send, "04"}]),
                  ?assertEqual(1, ern_pty:count(Screen, <<"the history is not kept">>)),
                  has(Screen, iolist_to_binary(["the history is not kept,"
                                                " since ", File, Said]))
              end,
    Refused(fun(File) -> "Fs.setMode(Path(\"" ++ File ++ "\"), 0o400, 5000)" end,
            " could not be written: permission denied"),
    Refused(fun(File) ->
                "{ let _ = Fs.remove(Path(\"" ++ File ++ "\"), 5000);"
                " Fs.makeDir(Path(\"" ++ File ++ "\"), 5000) }"
            end, " is no regular file").

%% report §11.2: a startup file that is no regular file, or that the shell
%% cannot read, is reported with its file, and the host's reason for the
%% second, and is not run; started in the home, the shell names the file
%% from there, as §11.5 names a source's file. A regression test: a
%% directory was said as `could not be read: the path names something that
%% is not a file`, and a refusal as `permission was denied`
startup_not_run_test_() ->
    ern_harness:counted_test({waits, 3}, fun startup_not_run/0).

startup_not_run() ->
    Ern = filename:absname("../bin/ern"),
    Run = fun(Plant, In, Said) ->
              Home = fresh_home(),
              File = filename:join([Home, ".ernest", "startup"]),
              ok = Plant(File),
              {0, Output} = fed(In(Home) ++ "HOME=" ++ Home ++ " " ++ Ern ++ " shell", "1\n"),
              _ = file:change_mode(File, 8#600),
              has(Output, iolist_to_binary(Said(File))),
              has(Output, <<"1 : Int">>)
          end,
    Here = fun(_) -> "" end,
    Run(fun(File) -> filelib:ensure_path(File) end, Here,
        fun(File) -> [File, " is no regular file\n"] end),
    Run(fun(File) ->
            startup_file(File, "Io.println(\"planted\")\n"),
            file:change_mode(File, 8#000)
        end, Here, fun(File) -> [File, " could not be read: permission denied\n"] end),
    Run(fun(File) -> filelib:ensure_path(File) end, fun(Home) -> "cd " ++ Home ++ " && " end,
        fun(_) -> ".ernest/startup is no regular file\n" end).

%% report §11, §11.2, §2.1: at a terminal the line that says the history is
%% not kept writes each control character of its file as its bytes in
%% UTF-8, each `\xHH`
history_control_written_test_() ->
    ern_harness:counted_test({waits, 3}, fun history_control_written/0).

history_control_written() ->
    Home = filename:join(fresh_home(), "h\eh"),
    ok = filelib:ensure_path(filename:join([Home, ".ernest", "history"])),
    Bytes = pty("HOME='" ++ Home ++ "' ../bin/ern shell",
                [{expect, "> "}, {send, hex("1 + 1\r")}, {expect, "2 : Int"}, {send, "04"}]),
    Written = string:replace(Home, "\e", "\\x1B"),
    Said = iolist_to_binary(["the history is not kept, since ", Written,
                             "/.ernest/history is no regular file\r\n"]),
    has(Bytes, Said).

%% report §11, §11.2, §2.1: the shell writes each control character of a
%% path it names as its bytes in UTF-8, each `\xHH`: `:load`'s note, its
%% refusal, which a later name of the module is answered with too, and a
%% diagnostic's first line, and `:output`'s answers and its refusal. The
%% refusal gives no advice, which is the build's (§11.1, §11.2)
load_and_output_control_written_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_and_output_control_written/0).

load_and_output_control_written() ->
    Dir = fresh_home(),
    Source = filename:join(Dir, "s\es"),
    Library = filename:join(Dir, "l\el"),
    ok = filelib:ensure_path(Source),
    ok = filelib:ensure_path(Library),
    ok = file:write_file(filename:join(Source, "ok.ern"), "export fn h() : Int = 1\n"),
    ok = file:write_file(filename:join(Source, "bad.ern"), "export let x = = 1\n"),
    ok = file:write_file(filename:join(Source, "m.ern"), "export fn f() : Int = Lib.g()\n"),
    ok = file:write_file(filename:join(Library, "lib.erc"), "not a module"),
    InputFile = filename:join(Dir, "session.in"),
    ok = file:write_file(InputFile, ":load Ok\n:load Bad\n:load M\nM.f()\n:output s\es/o.txt\n"
                                    ":output\n:output -\n:output s\es/no/x\n:output o\tk\n"),
    Ern = filename:absname("../bin/ern"),
    {0, Output} = ern_pty:sh("cd " ++ Dir ++ " && HOME=" ++ Dir ++ " " ++ Ern
                             ++ " shell --source-root 's\es' --load-path 'l\el' < " ++ InputFile),
    Refused = <<"l\\x1Bl/lib.erc: not a compiled module\n">>,
    has(Output, <<"> Ok, compiled from s\\x1Bs/ok.ern\n"
                  "> s\\x1Bs/bad.ern:1:16: [unexpected-token] expected an expression instead"
                  " of `=`\n1 | export let x = = 1\n  |                ^\n"
                  "> ", Refused/binary,
                  "M is not loaded, since it names Lib, which failed\n"
                  "> input 4:1:1: [unknown-name] unknown name M.f\n"
                  "1 | M.f()\n  | ^^^\n  | = help: :load M was refused: ",
                  Refused/binary,
                  "> output goes to s\\x1Bs/o.txt\n"
                  "> output goes to s\\x1Bs/o.txt\n"
                  "> output goes to standard output\n"
                  "> cannot write to s\\x1Bs/no/x: its directory is not"
                  " there\n"
                  "> output goes to o\\x09k\n">>),
    lacks(Output, <<27>>).

%% report §11, §11.2, §2.1: a startup file's lines write each control
%% character of its path as its bytes in UTF-8, each `\xHH`, an escape and
%% U+009B among them: a refusal and a fault named by its line, a
%% diagnostic's first line, the site of a spawn in it, which a fault's line
%% and a trace name as the diagnostics name the file, and the file that is
%% not UTF-8. The third input waits for its process's Down, which comes
%% once the fault's report to the session is under way, so that the fault
%% is reported before the shell ends; it may be written after the fourth
%% input's diagnostic, so the two are held apart. The U+009B a regression
%% test: the front end read the file's name as Latin-1, and wrote its
%% bytes past ASCII twice encoded
startup_control_written_test_() ->
    ern_harness:counted_test({waits, 2}, fun startup_control_written/0).

startup_control_written() ->
    Dir = fresh_home(),
    ConfigDir = filename:join(Dir, "c\ed\x{9B}"),
    node_dir(ConfigDir),
    Startup = filename:join(ConfigDir, "startup"),
    startup_file(Startup, ":load Nope\n1 / 0\n"
                          "{ let p : Address(Int) = spawn(fn() = fault(\"bang\"));"
                          " monitor(Process.fromAddress(p), fn(d : Down) = d);"
                          " receive { _ -> Unit } }\n1 +\n"),
    Session = fun() -> line_session_in(Dir, " --config-dir 'c\ed\x{9B}'", "") end,
    {0, Output} = Session(),
    File = <<"c\\x1Bd\\xC2\\x9B/startup">>,
    has(Output, <<File/binary, ":1: no module Nope under the source root"
                  " . or on the load path\n",
                  File/binary, ":2: fault: division by zero\n"
                  "    erlang:'div'/2\n"
                  "    $Session1.", File/binary, ":2\n">>),
    has(Output, <<File/binary, ":4:4: [unexpected-token] expected an expression"
                  " instead of the end of input\n">>),
    has(Output, <<"$Session1.", File/binary, ":3 faulted: bang\n"
                  "    $Session1.", File/binary, ":3\n">>),
    lacks(Output, [<<27>>, <<16#C2, 16#9B>>]),
    ok = file:write_file(Startup, <<255, 254, "\n">>),
    {0, Bad} = Session(),
    has(Bad, <<File/binary, " is not UTF-8, and is not run\n">>).

%% report §11.2: on a terminal the shell commits its transcript to the
%% terminal and paints only the live region, the tail of what programs
%% write and the line being typed under it. What a program writes is
%% never mixed into the line being typed, and the transcript reads in the
%% order the lines were written
live_region_test_() ->
    ern_harness:counted_test({waits, 5}, fun live_region/0).

live_region() ->
    Print = "spawn(fn() = List.forEach(List.range(1, 12),"
            " fn(n) = Io.println(\"line \" <> Int.toString(n))))\r",
    Screen = screen(alone("../bin/ern shell"),
                    [{expect, "> "},
                     {send, hex("1 + 1\r")},
                     {expect, "2 : Int"},
                     {send, hex(Print)},
                     {expect, "line 12"},
                     {send, hex("2 + 2\r")},
                     {expect, "4 : Int"},
                     {send, "04"}],
                    {30, 60}),
    Lines = [Line || Line <- binary:split(Screen, <<"\n">>, [global]), Line =/= <<>>],
    Text = iolist_to_binary(Lines),
    %% every line the program wrote reached the terminal, and in order
    has(Text, <<"line 1">>),
    has(Text, <<"line 12">>),
    {At12, _} = binary:match(Text, <<"line 12">>),
    {AtFour, _} = binary:match(Text, <<"4 : Int">>),
    ?assert(At12 < AtFour),
    %% the shell's own is there too, and the region is left as one prompt
    has(Text, <<"2 : Int">>),
    ?assertEqual(<<">">>, lists:last(Lines)).

%% report §11.2: a fault reported while a line is typed stands above the
%% region, and the line goes on under its prompt. A regression test: the
%% fault line was glued onto the prompt, and the line went on with none.
%% The process faults once `cat` has read a named pipe to its end, which
%% the test opens once the line shows
fault_while_typing_test_() ->
    ern_harness:counted_test({waits, 7}, fun fault_while_typing/0).

fault_while_typing() ->
    Pipe = scratch_name("ern_typing_"),
    [] = os:cmd("mkfifo " ++ Pipe),
    Late = "spawn(fn() = { let _ = Os.run(Os.command(\"cat\", [\"" ++ Pipe ++ "\"]), 60000);"
           " let _ = 1 / 0; Unit })\r",
    Screen = screen(alone("../bin/ern shell"),
                    [{expect, "> "},
                     {send, hex(Late)},
                     {expect, "Address(Never)"},
                     {expect, "> "},
                     {send, hex("abc")},
                     {expect, "abc"},
                     {put, Pipe},
                     {expect, "division by zero"},
                     {send, hex("\r")},
                     {expect, "unknown name abc"},
                     {send, "04"}],
                    {30, 80}),
    Lines = binary:split(Screen, <<"\n">>, [global]),
    ?assert(lists:member(<<"> abc">>, Lines)),
    [Fault] = [Line || Line <- Lines, binary:match(Line, <<"division by zero">>) =/= nomatch],
    ?assertNotMatch(<<">", _/binary>>, Fault).

%% report §11.2: the reader's end while an input runs kills the input and
%% ends the session, since no key can interrupt it any more; the screen's
%% end faults the session, a failure of the shell's own (§11.8). Each is
%% ended by a host function a session declares, called by the input
%% itself, which runs while it calls it and then waits for a message
%% nothing sends, so that the end comes while it runs, whenever the
%% session takes it.
%%
%% Regression tests: the session waited for the input, and wrote to a
%% screen that had ended. The end came first from a process the input
%% spawned after a fixed 300 ms, which waited for nothing the input does
%% not already show, and the 300 ms went; and each session's bound on a
%% failure was 10 seconds, which a shell started under load outlasted
%% before its first prompt, and each of its waits is one wait's now
%% (ern_pty:run/3)
reader_and_screen_ends_test_() ->
    ern_harness:counted_test({waits, 10}, fun reader_and_screen_ends/0).

reader_and_screen_ends() ->
    Stop = "foreign fn stop(process : Process, reason : Foreign.Term) : Bool ="
           " \"erlang:exit/2\"\r",
    %% the host's processes, since Process.live() at the prompt lists none of
    %% the shell's own (report §11.2)
    Processes = "foreign fn processes() : List(Process) = \"erlang:processes/0\"\r",
    Ending = fun(Site) ->
                 "{ let found = List.filter(processes(), fn(p) = match Process.status(p) {"
                 " Some(status) -> String.startsWith(status.site, \"" ++ Site ++ "\")"
                 " | None -> false });"
                 " List.forEach(found, fn(p) = { let _ = stop(p, Foreign.atom(\"kill\")); Unit });"
                 " receive { _ -> 1 } }\r"
             end,
    {0, ReaderEnded} = ern_pty:run(alone("../bin/ern shell"),
                                   [{expect, "> "},
                                    {send, hex(Stop)},
                                    {expect, "stop : "},
                                    {send, hex(Processes)},
                                    {expect, "processes : "},
                                    {send, hex(Ending("Ernest.Shell.startReader"))},
                                    {expect, "stopped reading the keyboard"}],
                                   [{size, 30, 120}]),
    has(ReaderEnded, <<"Ernest.Shell.startReader">>),
    {70, ScreenEnded} = ern_pty:run(alone("../bin/ern shell"),
                                    [{expect, "> "},
                                     {send, hex(Stop)},
                                     {expect, "stop : "},
                                     {send, hex(Processes)},
                                     {expect, "processes : "},
                                     {send, hex(Ending("Ernest.Shell.session:"))},
                                     {expect, "screen ended"}],
                                    [{size, 30, 120}]),
    has(ScreenEnded, <<"fault: the shell's screen ended">>).

%% report §11.2, §9.3: the pure parts of the shell test themselves, the
%% editor's function from a line and an event to what the reader must do,
%% the history file's escaping, the region's geometry, completion's
%% matching, and the colors, run by `ern test` over the directory the
%% shell is built into, so that a module's tests run from the day it is
%% written
editor_test_() ->
    ern_harness:counted_test({waits, 1}, fun editor/0).

editor() ->
    %% the shell renders documentation with libs/markdown and styles it with
    %% libs/ansi, which the load path holds as it holds every library of the
    %% toolchain's own (report §11.2)
    {Status, Output} = ern_pty:sh("../bin/ern test ../build/shell"),
    Lines = [Line || Line <- binary:split(Output, <<"\n">>, [global]), Line =/= <<>>],
    Passed = [Line || Line <- Lines, binary:match(Line, <<": passed">>) =/= nomatch],
    %% a module with tests is named before them, and one without is passed
    %% over, and the job's one count of its cases is its last line (report
    %% §11.2)
    ?assertEqual([<<"Ernest.Shell.Command">>, <<"Ernest.Shell.Complete">>,
                  <<"Ernest.Shell.Editor">>, <<"Ernest.Shell.History">>,
                  <<"Ernest.Shell.Listing">>, <<"Ernest.Shell.Refusal">>,
                  <<"Ernest.Shell.Region">>, <<"Ernest.Shell.Style">>,
                  iolist_to_binary([integer_to_list(length(Passed)), " cases, 0 failed"])],
                 Lines -- Passed),
    ?assert(length(Passed) >= 100),
    ?assertEqual(0, Status).

%% report §11.2: the editor through the terminal, which is the wiring the
%% pure tests cannot reach: `C-w` kills the word before the cursor, `C-a`
%% and `C-e` go to the ends of the cursor's line, and what is typed goes in
%% at the cursor rather than at the end
editing_test_() ->
    ern_harness:counted_test({waits, 7}, fun editing/0).

editing() ->
    Screen = pty(alone("../bin/ern shell"),
                 [{expect, "> "},
                  {send, hex("1 + 22222")},
                  {expect, "22222"},
                  {send, hex([23])},                    % C-w kills the word
                  {send, hex("2\r")},
                  {expect, "3 : Int"},
                  {send, hex("0 + 2")},
                  {expect, "0 + 2"},
                  {send, hex([1]) ++ hex("4")},         % C-a, then a digit
                  {expect, "40 + 2"},
                  {send, hex([5]) ++ hex(" + 0\r")},    % C-e, then the rest
                  {expect, "42 : Int"},
                  {send, "04"}]),
    has(Screen, <<"3 : Int">>),
    has(Screen, <<"42 : Int">>),
    %% the word was killed rather than the line: `1 + ` stayed
    lacks(Screen, <<"1 + 22222\r\n">>).

%% report §11.2: an input of several lines is edited by its lines, through
%% the terminal and the runtime to the editor: the up arrow recalls an
%% input of three lines, the down arrow moves into its second line, and the
%% input changed there runs, the history keeping it beside the one
%% recalled; `Home`, `End` and `Delete`, sent as the sequences a terminal
%% sends, do as `C-a`, `C-e` and `C-d`; and `Enter` with the cursor on the
%% input's first line runs what there is where its last line is blank
lines_edited_test_() ->
    ern_harness:counted_test({waits, 11}, fun lines_edited/0).

lines_edited() ->
    Home = fresh_home(),
    Screen = screen("HOME=" ++ Home ++ " ../bin/ern shell",
                    [{expect, "> "},
                     {send, hex("[1,\r")},
                     {expect, "... "},
                     {send, hex("2,\r")},
                     {expect, "... "},
                     {send, hex("3]\r")},
                     {expect, "[1, 2, 3] : List(Int)"},
                     {send, "1b5b41"},                    % ArrowUp: the input back
                     {expect, "3]"},
                     %% ArrowDown to the end of `2,`, ArrowLeft, Backspace and
                     %% a 5 in the 2's place
                     {send, "1b5b42" ++ "1b5b44" ++ "7f" ++ hex("5")},
                     {expect, "5,"},
                     {send, hex("\r")},
                     {expect, "[1, 5, 3] : List(Int)"},
                     %% Home, Delete and End: `1234` becomes `2340`
                     {send, hex("1234") ++ "1b5b48" ++ "1b5b337e" ++ "1b5b46" ++ hex("0\r")},
                     {expect, "2340 : Int"},
                     {send, hex("fn f(\r")},
                     {expect, "... "},
                     %% ArrowUp to the first line, and Enter there
                     {send, "1b5b41" ++ hex("\r")},
                     {expect, "expected a pattern"},
                     {send, "04"}],
                    {24, 60}),
    Text = iolist_to_binary(screen_lines(Screen)),
    ?assertEqual(1, ern_pty:count(Text, <<"[1, 5, 3] : List(Int)">>)),
    ?assertEqual(1, ern_pty:count(Text, <<"2340 : Int">>)),
    %% the edit changed the input recalled and not the history, which holds
    %% both
    ?assertEqual([<<"[1,\\n2,\\n3]">>, <<"[1,\\n5,\\n3]">>, <<"2340">>, <<"fn f(\\n">>],
                 history_lines(filename:join([Home, ".ernest", "history"]))).

%% report §11.2: `C-l` gives a clean screen and keeps the line being
%% typed; what was committed before it is the terminal's scrollback and
%% not on the screen any more
clear_test_() ->
    ern_harness:counted_test({waits, 6}, fun clear/0).

clear() ->
    Screen = screen(alone("../bin/ern shell"),
                    [{expect, "> "},
                     {send, hex("111 + 111\r")},
                     {expect, "222 : Int"},
                     {send, hex("7 + 7")},
                     {expect, "7 + 7"},
                     {send, "0c"},                      % C-l
                     {expect, "7 + 7"},                 % the line painted again
                     {send, hex("\r")},
                     {expect, "14 : Int"},
                     {send, "04"}],
                    {10, 40}),
    %% the line being typed survived the clear and ran
    has(Screen, <<"14 : Int">>),
    %% what was on the screen before it is gone
    lacks(Screen, <<"222 : Int">>).

%% report §11.2: the inputs of a session are kept in the person's history
%% file, one a line, and the session after it walks them with the arrows
%% and searches them with `C-r`; a blank input and one repeated are not
%% kept, and a session whose input is not a terminal leaves the file alone
history_test_() ->
    ern_harness:counted_test({waits, 12}, fun history/0).

history() ->
    Home = fresh_home(),
    File = filename:join([Home, ".ernest", "history"]),
    _ = pty("HOME=" ++ Home ++ " ../bin/ern shell",
            [{expect, "> "},
             {send, hex("11 + 11\r")},
             {expect, "22 : Int"},
             {send, hex("33 + 33\r")},
             {expect, "66 : Int"},
             %% a blank input and the same input again are not kept
             {send, hex("\r")},
             {send, hex("33 + 33\r")},
             {expect, "66 : Int"},
             {send, "04"}]),
    ?assertEqual([<<"11 + 11">>, <<"33 + 33">>], history_lines(File)),
    %% the session after it: the arrow recalls the last input, and `C-r`
    %% searches back for an older one
    Screen = pty("HOME=" ++ Home ++ " ../bin/ern shell",
                 [{expect, "> "},
                  {send, "1b5b41"},                 % ArrowUp
                  {expect, "33 + 33"},
                  {send, hex("\r")},
                  {expect, "66 : Int"},
                  {send, "12"},                     % C-r
                  {send, hex("11")},
                  {expect, "11 + 11"},
                  {send, hex("\r")},
                  {expect, "22 : Int"},
                  {send, "04"}]),
    has(Screen, <<"reverse-i-search">>),
    %% what the second session took is appended, and the input it repeated
    %% is not
    ?assertEqual([<<"11 + 11">>, <<"33 + 33">>, <<"11 + 11">>], history_lines(File)),
    %% a session that is not a terminal neither reads the file nor writes it
    {0, _} = ern_pty:sh("HOME=" ++ Home ++ " ../bin/ern shell < fixtures/session/basic.in"),
    ?assertEqual([<<"11 + 11">>, <<"33 + 33">>, <<"11 + 11">>], history_lines(File)).

%% report §11.2, §11: the history file is trimmed at start to the last
%% thousand inputs, written whole under a name of the session's own and
%% renamed over the history, so that a file another session was writing,
%% or one a killed session left, is not written over and does not stop the
%% trim. A regression test: every session wrote `history.new`, two at once
%% into one file
history_trimmed_beside_test_() ->
    ern_harness:counted_test({waits, 2}, fun history_trimmed_beside/0).

history_trimmed_beside() ->
    Home = fresh_home(),
    Dir = filename:join(Home, ".ernest"),
    ok = filelib:ensure_path(Dir),
    ok = file:change_mode(Dir, 8#700),
    File = filename:join(Dir, "history"),
    ok = file:write_file(File, [[integer_to_list(Number), "\n"] || Number <- lists:seq(1, 1005)]),
    ok = file:change_mode(File, 8#600),
    Left = filename:join(Dir, "history.new1"),
    ok = file:write_file(Left, <<"a session's own\n">>),
    _ = pty("HOME=" ++ Home ++ " ../bin/ern shell",
            [{expect, "> "}, {send, "04"}]),
    Lines = history_lines(File),
    ?assertEqual({1000, <<"6">>, <<"1005">>}, {length(Lines), hd(Lines), lists:last(Lines)}),
    ?assertEqual({ok, <<"a session's own\n">>}, file:read_file(Left)),
    ?assertEqual({ok, ["history", "history.new1"]},
                 case file:list_dir(Dir) of
                     {ok, Names} -> {ok, lists:sort(Names)};
                     Error -> Error
                 end).

%% report §11.2: a history file that cannot be read is reported once, with
%% the file and the host's reason, and the session goes on without one. A
%% regression test: a second report came at the first input, as the session
%% tried to write it, and the line named no file
history_unreadable_test_() ->
    ern_harness:counted_test({waits, 4}, fun history_unreadable/0).

history_unreadable() ->
    Home = fresh_home(),
    File = filename:join([Home, ".ernest", "history"]),
    ok = filelib:ensure_dir(File),
    ok = file:write_file(File, "11 + 11\n"),
    ok = file:change_mode(File, 8#000),
    Screen = pty("HOME=" ++ Home ++ " ../bin/ern shell",
                 [{expect, "> "},
                  {send, hex("1 + 1\r")},
                  {expect, "2 : Int"},
                  {send, hex("2 + 2\r")},
                  {expect, "4 : Int"},
                  {send, "04"}]),
    ok = file:change_mode(File, 8#600),
    ?assertEqual(1, ern_pty:count(Screen, <<"the history is not kept">>)),
    has(Screen, iolist_to_binary(["the history is not kept, since ",
                                   File, " could not be read:"
                                   " permission denied"])).

history_lines(File) ->
    {ok, Text} = file:read_file(File),
    [Line || Line <- binary:split(Text, <<"\n">>, [global]), Line =/= <<>>].

%% report §11.2: at a terminal an input may span lines. `Enter` takes
%% another line where the parser cannot finish the input and runs it
%% where it can, `M-Enter` takes one whatever the parser says, and
%% `Enter` runs what there is where the input's last line is blank, error
%% and all. The first
%% such input of a session says how it is run, once, above the region.
%% The rows after the first are prompted `... `, `Tab` indents where
%% there is nothing to complete, and a multi-line input comes back from
%% the history whole
multiline_test_() ->
    ern_harness:counted_test({waits, 10}, fun multiline/0).

multiline() ->
    Home = fresh_home(),
    Screen = screen("HOME=" ++ Home ++ " ../bin/ern shell",
                    [{expect, "> "},
                     {send, hex("1 +\r")},                % the parser wants more
                     {expect, "... "},
                     %% nothing before the cursor to complete, so Tab indents
                     {send, "09" ++ hex("2\r")},
                     {expect, "3 : Int"},
                     {send, hex("40 + 2")},
                     {expect, "40 + 2"},
                     {send, "1b0d"},                      % M-Enter on a complete input
                     {expect, "... "},
                     {send, hex("    + 0\r")},
                     {expect, "42 : Int"},
                     {send, hex("fn f(\r")},              % cannot parse, and unfinished
                     {expect, "... "},
                     {send, hex("\r")},                   % the blank line runs it
                     {expect, "expected a pattern"},
                     {send, "1b5b41"},                    % ArrowUp: the input back, whole
                     {expect, "fn f("},
                     %% C-d leaves only on an empty input: C-c cancels the
                     %% input brought back, so the session ends rather than
                     %% waiting out the harness's timeout
                     {send, "03"},
                     {send, "04"}],
                    {30, 60}),
    Lines = [Line || Line <- binary:split(Screen, <<"\n">>, [global]), Line =/= <<>>],
    Text = iolist_to_binary(Lines),
    %% the hint is above the region and the prompt it was typed under stays
    ?assertEqual(1, ern_pty:count(Text, <<"Enter runs a finished input, M-Enter adds a line.">>)),
    has(Text, <<"> 1 +">>),
    has(Text, <<"...     2">>),
    %% `M-Enter` took a line the parser would have run
    has(Text, <<"42 : Int">>),
    %% the blank line ran an input that cannot parse, and its error names
    %% the line the input was typed on
    has(Text, <<"expected a pattern">>),
    %% the history brought the multi-line input back whole
    ?assertEqual([<<"1 +\\n    2">>, <<"40 + 2\\n    + 0">>, <<"fn f(\\n">>],
                 history_lines(filename:join([Home, ".ernest", "history"]))),
    %% the screen is rendered without the spaces at a row's end: the input
    %% brought back shows its empty second row as `...` alone
    ?assert(lists:member(<<"...">>, Lines)).

%% report §11.2: a line `C-c` abandons runs nothing and is kept in the
%% history, where `C-p` recalls it. A regression test of what the shell
%% did and the report came to say
abandoned_line_kept_test_() ->
    ern_harness:counted_test({waits, 5}, fun abandoned_line_kept/0).

abandoned_line_kept() ->
    Home = fresh_home(),
    Screen = screen("HOME=" ++ Home ++ " ../bin/ern shell",
                    [{expect, "> "},
                     {send, hex("40 + 1")},
                     {expect, "40 + 1"},
                     {send, "03"},                        % C-c abandons it
                     {expect, "> "},
                     {send, "10"},                        % C-p recalls it
                     {send, hex("\r")},
                     {expect, "41 : Int"},
                     {send, "04"}],
                    {30, 46}),
    has(Screen, <<"41 : Int">>),
    ?assertEqual(1, ern_pty:count(Screen, <<"41 : Int">>)),
    ?assertEqual([<<"40 + 1">>], history_lines(filename:join([Home, ".ernest", "history"]))).

%% report §11.2, §12.1: a paste goes into the line at the cursor and its
%% line feeds add lines, so a pasted two-line input is one input and runs
%% when `Enter` is pressed after it
paste_test_() ->
    ern_harness:counted_test({waits, 5}, fun paste/0).

paste() ->
    Screen = screen(alone("../bin/ern shell"),
                    [{expect, "> "},
                     %% \e[200~ 1 + <CR> 2 \e[201~
                     {send, "1b5b3230307e" ++ hex("1 +") ++ "0d" ++ hex("2") ++ "1b5b3230317e"},
                     {expect, "... 2"},
                     {send, hex("\r")},
                     {expect, "3 : Int"},
                     {expect, "> "},
                     {send, "04"}],
                    {12, 40}),
    Lines = [Line || Line <- binary:split(Screen, <<"\n">>, [global]), Line =/= <<>>],
    Text = iolist_to_binary(Lines),
    %% the paste took a row for its second line rather than running the first
    has(Text, <<"> 1 +">>),
    has(Text, <<"... 2">>),
    ?assertEqual(1, ern_pty:count(Text, <<"3 : Int">>)),
    %% nothing ran before the paste was whole: `1 +` alone is an error
    lacks(Text, <<"expected an expression">>).

%% report §11.2 *Editing*: what a terminal that brackets no paste sends is
%% typed (§12.1), and the keys that came together are edited and painted
%% once rather than once a key, so the reader's and the screen's work grows
%% with the keys, not with their square, 16 times at four times the keys.
%% An input of the session puts 2,000 and then 8,000 keys in the reader's
%% mailbox while the host holds the reader, as one read of the terminal
%% delivers them, and reads the two processes' reductions from rest to
%% rest. A regression test: each key edited and painted the whole input,
%% and 10,000 characters took four minutes.
keys_at_once_test_() ->
    ern_harness:counted_test({waits, 14}, fun keys_at_once/0).

keys_at_once() ->
    Declarations =
        ["foreign fn processes() : List(Process) = \"erlang:processes/0\"",
         "foreign fn hold(process : Process) : Bool = \"erlang:suspend_process/1\"",
         "foreign fn release(process : Process) : Bool = \"erlang:resume_process/1\"",
         "foreign fn post(process : Process, message : Foreign.Term) : Foreign.Term ="
         " \"erlang:send/2\"",
         "foreign fn info(process : Process, item : Foreign.Term) : #(Foreign.Term, Int) ="
         " \"erlang:process_info/2\"",
         %% the reader's message for a key, which the host sees as the
         %% reader's own (report §12.2)
         "type Keyed = Key(Terminal.Event)",
         %% one of the shell's own processes by its spawn site, since
         %% Process.live() at the prompt lists none of them (report §11.2)
         "fn own(site : String) : Process = match List.filter(processes(), fn(p) ="
         " match Process.status(p) { Some(status) -> String.startsWith(status.site, site)"
         " | None -> false }) { [p] -> p | _ -> fault(\"not one \" <> site) }",
         "fn atRest(processes : List(Process)) : Unit = match Test.reaches(processes,"
         " fn(statuses) = List.all(statuses, fn(status) = status.queued == 0"
         " && status.activity == Process.Receiving), 20000) { Test.Passed -> Unit"
         " | Test.Failed(cause) -> fault(cause) }",
         "fn work(process : Process) : Int = { let #(_, count) ="
         " info(process, Foreign.atom(\"reductions\")); count }",
         "fn burst(count : Int) : #(Int, Int) = { let reader = own(\"Ernest.Shell.startReader\");"
         " let screen = own(\"Ernest.Shell.session:\"); atRest([reader, screen]);"
         " let before = work(reader) + work(screen); let _ = hold(reader);"
         " List.forEach(List.range(1, count), fn(_) = {"
         " let _ = post(reader, Foreign.term(Key(Terminal.Key('a')))); Unit });"
         " let _ = release(reader); atRest([reader, screen]);"
         " #(count, work(reader) + work(screen) - before) }"],
    Declared = lists:append([[{send, hex(Line ++ "\r")}, {expect, Said}]
                             || {Line, Said} <- lists:zip(Declarations,
                                                          ["processes : ", "hold : ",
                                                           "release : ", "post : ", "info : ",
                                                           "type Keyed", "own : ",
                                                           "atRest : ", "work : ",
                                                           "burst : "])]),
    Output = pty(alone("../bin/ern shell"),
                 [{expect, "> "}] ++ Declared
                 ++ [{send, hex("burst(2000)\r")},
                     {expect, "#(2000, "},
                     {send, hex([21] ++ "burst(8000)\r")},     % C-u, then the next
                     {expect, "#(8000, "},
                     {send, hex([21])},
                     {send, "04"}],
                 {24, 80}),
    [Small, Large] = [binary_to_integer(Work)
                      || [Work] <- element(2, re:run(Output, "#\\((?:2000|8000), (\\d+)\\)",
                                                     [global, {capture, all_but_first,
                                                               binary}]))],
    ?assert(Large < 8 * Small).

%% report §11.2: keys and a paste that arrive before the first prompt are
%% kept, and read after it as if typed there: the start line comes first,
%% then the prompt with the keys on it, and a two-line paste's hint stands
%% under the start line rather than above it. The keys are sent as the
%% shell starts, before it claims the terminal, which echoes them as it
%% echoes any keys it is sent unclaimed; the shell's first line paints over
%% that. A regression test, written after the fix, whose cause was the
%% reader taking keys before the session had drawn its prompt.
early_keys_test_() ->
    ern_harness:counted_test({waits, 3}, fun early_keys/0).

early_keys() ->
    Screen = screen(alone("../bin/ern shell"),
                    [{send, hex("1 + 1")},
                     {expect, "> 1 + 1"},
                     {send, hex("\r")},
                     {expect, "2 : Int"},
                     {send, "04"}],
                    {12, 60}),
    [Start, Typed | _] = screen_lines(Screen),
    ?assert(is_start(Start)),
    ?assertEqual(<<"> 1 + 1">>, Typed),
    ?assertEqual(1, ern_pty:count(Screen, <<"2 : Int">>)).

%% report §11.2, §12.1: a bracketed paste the terminal delivers before the
%% session has drawn its prompt arrives as one input, its brackets no
%% control characters.
early_paste_test_() ->
    ern_harness:counted_test({waits, 3}, fun early_paste/0).

early_paste() ->
    %% \e[200~ type T = A <CR> <CR> fn f() : T = A \e[201~
    Paste = "1b5b3230307e" ++ hex("type T = A\r\rfn f() : T = A") ++ "1b5b3230317e",
    Screen = screen(alone("../bin/ern shell"),
                    [{send, Paste},
                     {expect, "... fn f() : T = A"},
                     {send, hex("\r")},
                     {expect, "f : () -> T"},
                     {send, "04"}],
                    {12, 60}),
    %% the terminal echoed the paste's first line feeds unclaimed, above
    %% the start line, which no shell can keep from showing
    [_, Hint, Pasted | _] = lists:dropwhile(fun(Line) -> not is_start(Line) end,
                                             screen_lines(Screen)),
    ?assertEqual(<<"Enter runs a finished input, M-Enter adds a line.">>, Hint),
    ?assertEqual(<<"> type T = A">>, Pasted),
    %% the paste is one input, its brackets no control characters
    lacks(Screen, <<"control character">>).

is_start(Line) ->
    binary:match(Line, <<", session 1. :help for help.">>) =/= nomatch.

%% The screen's rows that hold anything, their trailing spaces dropped.
screen_lines(Screen) ->
    [string:trim(Line, trailing) || Line <- binary:split(Screen, <<"\n">>, [global]),
                                    string:trim(Line, trailing) =/= <<>>].

%% report §11.2: a tab is painted as the spaces to the next stop, so
%% that the cursor is placed by the columns the row takes and not by the
%% characters in it; what is committed keeps the tab the person typed
tabs_test_() ->
    ern_harness:counted_test({waits, 4}, fun tabs/0).

tabs() ->
    Screen = pty(alone("../bin/ern shell"),
                 [{expect, "> "},
                  %% \e[200~ a <TAB> b \e[201~, which no key could send
                  {send, "1b5b3230307e" ++ hex("a\tb") ++ "1b5b3230317e"},
                  {expect, "a     b"},
                  {send, "03"},                       % abandon the line
                  {expect, "> "},
                  {send, "04"}]),
    %% "> " is two columns and "a" a third, so the tab paints five spaces
    has(Screen, <<"> a     b">>),
    %% the line that joined the transcript holds the tab itself
    has(Screen, <<"> a\tb">>).

%% report §11.2: `Tab` completes the word before the cursor to what the
%% names in scope share, matching by prefix and by abbreviation, and a
%% second `Tab` lists the candidates with their types under the line
%% being typed, until the next key; a completed name runs like any other
completion_test_() ->
    ern_harness:counted_test({waits, 14}, fun completion/0).

completion() ->
    Steps = [{expect, "> "},
             {send, hex("List.rev") ++ "09"},         % Tab: one candidate
             {expect, "List.reverse"},
             {send, hex("([1, 2])\r")},
             {expect, "[2, 1] : List(Int)"},
             {send, hex("List.fil") ++ "09"},         % Tab: what they share
             {expect, "> List.filter"},
             {send, "09"},                            % Tab again: the listing
             {expect, "List.filterMap :"},
             {send, "03"},                            % the next key
             {expect, "> "},
             {send, "04"}],
    Screen = screen(alone("../bin/ern shell"), Steps, {16, 74}),
    Lines = [Line || Line <- binary:split(Screen, <<"\n">>, [global]), Line =/= <<>>],
    Text = iolist_to_binary(Lines),
    %% the completed name ran
    has(Text, <<"[2, 1] : List(Int)">>),
    %% the line being typed is still there, completed to what they share
    ?assert(lists:any(fun(Line) -> binary:match(Line, <<"> List.filter">>) =/= nomatch end, Lines)),
    %% and the listing went with the next key, leaving the transcript
    %% without it
    lacks(Text, <<"List.filterMap :">>),
    %% it was painted under the line, the candidates with their types
    Bytes = pty(alone("../bin/ern shell"), Steps, {16, 74}),
    has(Bytes, <<"> List.filter\r\nList.filter : (List(a)">>),
    has(Bytes, <<"\r\nList.filterMap : (List(a)">>).

%% report §11.2, §3.5: a field that two constructors give two types is no
%% selector, and `.` completes to no field of it; the session goes on. A
%% regression test: the completion crashed the shell
field_of_two_types_test_() ->
    ern_harness:counted_test({waits, 7}, fun field_of_two_types/0).

field_of_two_types() ->
    Steps = [{expect, "> "},
             {send, hex("type T = A(x : Int, n : Int) | B(x : String, n : Int)\r")},
             {expect, "type T"},
             {send, hex("let t = A(x = 1, n = 2)\r")},
             {expect, "t : T"},
             {send, hex("t.") ++ "09" ++ "09"},
             {expect, "t.n"},
             {send, "15"},
             {send, hex("40 + 2\r")},
             {expect, "42 : Int"},
             {expect, "> "},
             {send, "04"}],
    Bytes = pty(alone("../bin/ern shell"), Steps, {16, 74}),
    has(Bytes, <<"t.n">>),
    lacks(Bytes, <<"t.x">>),
    has(Bytes, <<"42 : Int">>).

%% report §11.2, §3.5: after a name the session binds and a `.`, `Tab`
%% completes the fields its type selects, along a chain, and lists them
%% with their types. A regression test: a field was not completed; it does
%% not cover a module's exported value
field_completion_test_() ->
    ern_harness:counted_test({waits, 9}, fun field_completion/0).

field_completion() ->
    Steps = [{expect, "> "},
             {send, hex("type P = P(count : Int, name : String)\r")},
             {expect, "type P"},
             {send, hex("type Q = Q(p : P)\r")},
             {expect, "type Q"},
             {send, hex("let q = Q(p = P(count = 2, name = \"a\"))\r")},
             {expect, "q : Q"},
             {send, hex("q.p.na") ++ "09"},            % Tab: along the chain
             {expect, "q.p.name"},
             {send, hex("\r")},
             {expect, "\"a\" : String"},
             {send, hex("q.p.") ++ "09" ++ "09"},      % Tab twice: the listing
             {expect, "q.p.count : Int"},
             {send, "03"},
             {expect, "> "},
             {send, "04"}],
    Bytes = pty(alone("../bin/ern shell"), Steps, {16, 74}),
    has(Bytes, <<"\"a\" : String">>),
    has(Bytes, <<"q.p.count : Int">>),
    has(Bytes, <<"q.p.name : String">>).

%% report §5.6, §11.2: after the `.` of a path in a record update, `Tab`
%% lists the fields of the type the path has reached; written after the code
path_completion_test_() ->
    ern_harness:counted_test({waits, 7}, fun path_completion/0).

path_completion() ->
    Steps = [{expect, "> "},
             {send, hex("type Stats = Stats(indexed : Int, hits : Int)\r")},
             {expect, "type Stats"},
             {send, hex("type Pool = Pool(name : String, stats : Stats)\r")},
             {expect, "type Pool"},
             {send, hex("let pool = Pool(name = \"p\", stats = Stats(indexed = 0, hits = 0))\r")},
             {expect, "pool : Pool"},
             {send, hex("Pool(..pool, stats.") ++ "09" ++ "09"},   % Tab twice: the listing
             {expect, "indexed : Int"},
             {send, "03"},
             {expect, "> "},
             {send, "04"}],
    Bytes = pty(alone("../bin/ern shell"), Steps, {16, 74}),
    has(Bytes, <<"indexed : Int">>),
    has(Bytes, <<"hits : Int">>).

%% report §11.2: a `Tab` that adds nothing to the line lists the
%% candidates at once, as a second `Tab` does. A regression test for a
%% finding of the session of real use: every command begins with `:`, so
%% the first `Tab` after one did nothing that could be seen. What does
%% not fit the screen is counted on the last row
listing_at_once_test_() ->
    ern_harness:counted_test({waits, 3}, fun listing_at_once/0).

listing_at_once() ->
    Bytes = pty(alone("../bin/ern shell"),
                [{expect, "> "},
                 {send, hex(":") ++ "09"},                % one Tab
                 {expect, " more"},
                 {send, "03"},
                 {send, "04"}],
                {8, 80}),
    %% under the line, cut to the eight rows with the count last
    has(Bytes, <<"> :\r\n:bindings ">>),
    has(Bytes, <<"\r\nand 9 more">>).

%% report §11.2, Appendix E.0 shape rule 6: `Shift-Tab` on a name shows its type,
%% its first sentence, and the version it appeared in, and its page when
%% pressed again; inside a call, the callee's signature with the
%% parameters as declared; and a command completes as a word of the
%% shell's own, a `Tab` that adds nothing listing every command. Each is
%% shown under the line and goes at the next key. Each step waits for
%% text only the answer holds, never for what the input echoes, which is
%% how the first test of these keys raced its own output
shift_tab_test_() ->
    ern_harness:counted_test({waits, 8}, fun shift_tab/0).

shift_tab() ->
    ShiftTab = "1b5b5a",
    Bytes = pty(alone("../bin/ern shell"),
                [{expect, "> "},
                 {send, hex("List.map") ++ ShiftTab},
                 {expect, "for each element x, in order."},
                 {send, ShiftTab},                        % again: the page
                 {expect, "    List.map(list : List(a)"},
                 {send, "03"},
                 {send, hex("List.map([1], ") ++ ShiftTab},
                 {expect, "list : List(a)"},
                 {send, "03"},
                 %% the whole name the cursor stands in, two to its left
                 {send, hex("List.map") ++ "1b5b441b5b44" ++ ShiftTab},
                 {expect, "for each element x"},
                 {send, "03"},
                 {send, hex(":br") ++ "09"},              % a command completes
                 {expect, ":browse"},
                 {send, "03"},
                 {send, hex(":") ++ "09"},                % every command
                 {expect, ":processes      the live processes"},
                 {send, "03"},
                 {send, "04"}],
                {60, 90}),
    %% the brief under the line: the declaration, the sentence, the version
    has(Bytes, <<"> List.map\r\nList.map(list : List(a),"
                 " f : (a) -> b receiving e) :"
                 " List(b) receiving e\r\n"
                 "The list of f(x) for each element x, in order.\r\n"
                 "Since 0.1.0.">>),
    %% then the page, under the line in its place, rendered: the heading as
    %% its text and the declaration's code block without its fences
    has(Bytes, <<"> List.map\r\nList.map\r\n\r\n"
                 "    List.map(list : List(a)">>),
    lacks(Bytes, <<"```">>),
    has(Bytes, <<"> List.map([1], \r\n"
                 "List.map(list : List(a), f : (a) -> b receiving e)"
                 " : List(b) receiving e">>),
    has(Bytes, <<"> :browse">>),
    has(Bytes, <<"\r\n:faults         the faults reported since"
                 " the session began\r\n">>).

%% report §11.2, §11.1: `:load` completes a namespace of two words by its
%% directory, `KvParser.` from `kv_parser/`. A regression test: the
%% shell lowered the segment to `kvparser/` and listed nothing
load_completion_of_two_words_test_() ->
    ern_harness:counted_test({waits, 3}, fun load_completion_of_two_words/0).

load_completion_of_two_words() ->
    SourceRoot = ern_helpers:tmp("ern_root_"),
    ok = filelib:ensure_path(filename:join(SourceRoot, "kv_parser")),
    ok = file:write_file(filename:join([SourceRoot, "kv_parser", "lexer.ern"]),
                         "export let one = 1\n"),
    Bytes = pty(alone("../bin/ern shell --source-root " ++ SourceRoot),
                [{expect, "> "},
                 {send, hex(":load KvParser.") ++ "09"},
                 {expect, "KvParser.Lexer"},
                 {send, "03"},
                 {send, "04"}],
                {30, 80}),
    has(Bytes, <<"> :load KvParser.Lexer">>).

%% report §11.2: a command that takes an argument, completed whole, is
%% followed by a space, and what completes after it is what it takes: what
%% `:browse` alone lists for `:browse`, `Address` among it, each listed by
%% its name alone; a setting for `:set`; a
%% module under the source root for `:load`, a directory at a time; and
%% nothing after `:output`, where `Tab` neither lists nor indents. A
%% lone candidate is completed as far as it goes, a setting with the space
%% before its value as a command with its argument, and is listed with its
%% line whenever `Tab` reaches it. A regression test for findings of the
%% session of real use: `:browse` and `Tab` did nothing, `:browse ` and
%% `Tab` indented, `:browse B` listed `module Bool`, and `:bindings` and
%% `Tab` showed nothing.
%%
%% After `C-c` the session says a new prompt, which may reach the screen
%% after the next keys typed, the line then painted without it and again
%% with it when it comes, its listing with it; so a step whose bytes the
%% test reads with the prompt waits for the completed line with the
%% prompt, which the screen paints only with the listing under it, and not
%% for the listing alone, which an earlier paint without the prompt holds.
%% A regression test for a run under load, where the prompt came after the
%% keys of the next line and its listing
command_argument_test_() ->
    ern_harness:counted_test({waits, 17}, fun command_argument/0).

command_argument() ->
    SourceRoot = ern_helpers:tmp("ern_root_"),
    ok = filelib:ensure_path(filename:join(SourceRoot, "http")),
    ok = file:write_file(filename:join([SourceRoot, "http", "parser.ern"]), "export let one = 1\n"),
    ok = file:write_file(filename:join(SourceRoot, "demo.ern"), "export let two = 2\n"),
    ok = filelib:ensure_path(filename:join(SourceRoot, "Bad")),
    Bytes = pty(alone("../bin/ern shell --source-root " ++ SourceRoot),
                [{expect, "> "},
                 {send, hex(":bindings") ++ "09"},        % whole, and takes nothing
                 {expect, "what the session declares"},
                 {send, "03"},
                 {send, hex(":bro") ++ "09"},
                 %% the listing, which is painted after the completed line
                 {expect, "> :browse "},
                 {expect, ":browse Module"},
                 {send, hex("B") ++ "09"},
                 {expect, "Bytes"},
                 {send, "03"},
                 {send, hex(":set ") ++ "09"},
                 {expect, "timing on or off"},
                 {send, "03"},
                 {send, hex(":set dep") ++ "09"},          % a lone setting, and its value
                 %% the listing before holds `depth n` too, and a repaint of it
                 %% could meet a wait for that alone: the completed line comes first
                 {expect, "> :set depth "},
                 {expect, "depth n"},
                 {send, "03"},
                 {send, hex(":set timing of") ++ "09"},    % timing's value is a word
                 {expect, "> :set timing off"},
                 {send, "03"},
                 %% entered once the prompt stands before it, which the line
                 %% joins the transcript with
                 {send, hex(":load Http.Parser")},
                 {expect, "> :load Http.Parser"},
                 {send, "0d"},
                 {expect, "compiled from"},
                 {send, hex(":browse Ht") ++ "09"},          % a nested module's namespace
                 {expect, "namespace Http"},
                 {send, "03"},
                 {send, hex(":browse Ad") ++ "09"},          % the prelude's namespace
                 {expect, "> :browse Address"},
                 {send, "03"},
                 {send, hex(":load ") ++ "09"},
                 {expect, "Http."},
                 {send, hex("Http.") ++ "09"},
                 {expect, "Http.Parser"},
                 {send, "03"},
                 {send, hex(":output ") ++ "09"},          % lists nothing, indents nothing
                 %% nothing marks that the Tab did nothing, so a key typed after
                 %% it shows the line as the Tab left it
                 {send, hex("x")},
                 {expect, "> :output x"},
                 {send, "03"},
                 {send, "04"}],
                {30, 80}),
    has(Bytes, <<"> :bindings\r\n:bindings       what the session"
                 " declares, with their types">>),
    has(Bytes, <<"> :browse \r\n:browse Module  the exports">>),
    has(Bytes, <<"> :set depth \r\ndepth n">>),
    has(Bytes, <<"> :set timing off\r\noff">>),
    has(Bytes, <<"> :browse B\r\nBool\r\nBytes">>),
    lacks(Bytes, <<"module Bool">>),
    has(Bytes, <<"\r\ndepth n\r\nlength n\r\n">>),
    has(Bytes, <<"\r\nDemo">>),
    %% a directory that breaks the path shape is no namespace
    lacks(Bytes, <<"Bad">>),
    has(Bytes, <<"> :load Http.Parser">>),
    has(Bytes, <<"> :output ">>),
    lacks(Bytes, <<"> :output     ">>).

%% report §11.2: the parameter at the cursor is written in the terminal's
%% cyan, and the color ends where the parameter does; a brief's name is
%% bold, a function's before its parameters and a type's after its keyword.
%% The brief's half is a regression test: it bolded up to the first ` : `
shift_tab_color_test_() ->
    ern_harness:counted_test({waits, 11}, fun shift_tab_color/0).

shift_tab_color() ->
    Raw = raw(alone("../bin/ern shell"),
              [{expect, "> "},
               {send, hex("List.map([1], ") ++ "1b5b5a"},
               {expect, "list : List(a)"},
               {send, "03"},
               %% report §11.2: the call is found in a `let`, a declaration's
               %% body, and a command's argument, and a constructor shows its
               %% fields, the one whose value is at the cursor marked. A
               %% regression test for findings of the shell's review
               {send, hex("type Point = Point(x : Int, yval : Int)\r")},
               %% inputs run in order, so `:bindings`' answer comes after the
               %% declaration's; the echo alone may be repainted before it
               {send, hex(":bindings\r")},
               {expect, ":bindings"},
               {expect, "type Point"},
               {send, hex("let s = List.foldLeft(") ++ "1b5b5a"},
               {expect, "acc : b"},
               {send, "03"},
               {send, hex("fn g(n : Int) : Int = List.foldLeft([n], ") ++ "1b5b5a"},
               {expect, "acc : b"},
               {send, "03"},
               {send, hex(":type List.foldLeft(") ++ "1b5b5a"},
               {expect, "acc : b"},
               {send, "03"},
               {send, hex("Point(x = 1, yval = ") ++ "1b5b5a"},
               {expect, ": Point"},
               {send, "03"},
               {send, hex("List.map") ++ "1b5b5a"},
               {expect, "in order."},
               {send, "03"},
               {send, hex("Down") ++ "1b5b5a"},
               {expect, "Since"},
               {send, "03"},
               {send, "04"}]),
    has(Raw, <<"list : List(a), \e[36mf : (a) -> b receiving e\e[39m)">>),
    %% the first argument marked after `let` and `:type`, the second in the
    %% declaration's body; a repaint may write a row twice, so each is looked
    %% for, not counted
    has(Raw, <<"List.foldLeft(\e[36mlist : List(a)\e[39m, acc : b">>),
    has(Raw, <<"List.foldLeft(list : List(a), \e[36macc : b\e[39m">>),
    has(Raw, <<"Point(x : Int, \e[36myval : Int\e[39m) : Point">>),
    has(Raw, <<"\e[1mList.map\e[22m(list : List(a), f :">>),
    has(Raw, <<"type \e[1mDown\e[22m = Down(">>).

%% report §11.2: `Tab` indents only where spaces alone stand before the
%% cursor on its row; after `(`, with nothing to complete, it lists what may
%% stand there, and with nothing typed that is the session's names, the
%% modules, and the prelude's names but its constructors, alphabetically.
%% A regression test for findings of the session of real use: `List.map(`
%% and `Tab` put four spaces inside the call, and then listed every prelude
%% constructor first. The screen holds the whole list, the session's
%% name last, which a row fewer than the names would cut short
tab_mid_row_test_() ->
    ern_harness:counted_test({waits, 5}, fun tab_mid_row/0).

tab_mid_row() ->
    Bytes = pty(alone("../bin/ern shell"),
                [{expect, "> "},
                 {send, hex("let zeta = 1\r")},
                 {expect, "zeta : Int"},
                 {send, hex("List.map(") ++ "09"},
                 {expect, "module Bool"},
                 {send, hex("[1], fn(n) = n)\r")},
                 {expect, "[1] : List(Int)"},
                 {send, "04"}],
                {50, 80}),
    lacks(Bytes, <<"List.map(    ">>),
    lacks(Bytes, <<"ArrowDown">>),
    has(Bytes, <<"module Bool\r\nmodule Bytes\r\n">>),
    has(Bytes, <<"\r\nzeta : Int">>),
    has(Bytes, <<"\r\nspawn : (() -> Unit">>),
    has(Bytes, <<"> List.map(\r\n">>).

%% report §11.2: with nothing typed, the candidates are the names the
%% session declares, its constructors among them. A regression test, found
%% by a read of the front end: the session's constructors were read under a
%% key it does not have, and left out
session_constructors_listed_test_() ->
    ern_harness:counted_test({waits, 4}, fun session_constructors_listed/0).

session_constructors_listed() ->
    Bytes = pty(alone("../bin/ern shell"),
                [{expect, "> "},
                 {send, hex("type Coin = Heads | Tails\r")},
                 %% the declaration's answer is its own echo, so the next
                 %% input's answer says that it was made
                 {send, hex("1\r")},
                 {expect, "1 : Int"},
                 {send, hex("List.map(") ++ "09"},
                 {expect, "module Bool"},
                 {send, "03"},
                 {send, "04"}],
                {40, 80}),
    has(Bytes, <<"\r\nHeads : Coin">>).

%% report §11.2: after `:forget`, what completes is a name the session
%% declares. A regression test: make untested found that no test reached
%% the session's names for it. The keys go once the next prompt is
%% painted: keys typed ahead of it are painted without it and again with
%% it, and the second painting counted the listing twice, one run in four
%% under load.
forget_completion_test_() ->
    ern_harness:counted_test({waits, 5}, fun forget_completion/0).

forget_completion() ->
    Bytes = pty(alone("../bin/ern shell"),
                [{expect, "> "},
                 {send, hex("let zebra = 1\r")},
                 {expect, "zebra : Int"},
                 {expect, "> "},
                 {send, hex(":forget ze") ++ "09"},
                 {expect, "bra"},
                 {send, "03"},
                 {send, "04"}],
                {60, 100}),
    ?assertEqual(2, ern_pty:count(Bytes, <<"zebra : Int">>)).

%% report §11.2, §5.6: a constructor's fields complete with their types in
%% an expression and in a pattern alike. A regression test for a finding
%% of the shell's review: a pattern was offered no fields
completion_fields_test_() ->
    ern_harness:counted_test({waits, 7}, fun completion_fields/0).

completion_fields() ->
    pty(alone("../bin/ern shell"),
        [{expect, "> "},
         {send, hex("type Point = Point(x : Int, yval : Int)\r")},
         %% inputs run in order, so the answer to `1` comes after the
         %% declaration has run, which its echo does not show
         {send, hex("1\r")},
         {expect, "1 : Int"},
         {expect, "> "},
         {send, hex("Point(x = 1, y") ++ "09"},
         {expect, "yval : Int"},
         {send, "03"},
         {expect, "> "},
         {send, hex("match 1 { Point(x = a, y") ++ "09"},
         {expect, "Point(x = a, yval"},
         {send, "03"},
         {send, "04"}],
        {60, 100}).

%% report §11.2: a constructor that alone completes what is typed is
%% listed with its type, as a value is. A regression test for a finding of
%% the shell's review: it was listed bare
completion_lone_constructor_test_() ->
    ern_harness:counted_test({waits, 3}, fun completion_lone_constructor/0).

completion_lone_constructor() ->
    pty(alone("../bin/ern shell"),
        [{expect, "> "},
         {send, hex("match 1 { So") ++ "09"},
         {expect, "Some : (a) -> Option(a)"},
         {send, "03"},
         {send, "04"}],
        {60, 100}).

%% report §11.2: a name `:forget` removed no longer completes. A regression
%% test for a finding of the shell's review: it was offered after
completion_after_forget_test_() ->
    ern_harness:counted_test({waits, 7}, fun completion_after_forget/0).

completion_after_forget() ->
    Bytes = pty(alone("../bin/ern shell"),
                [{expect, "> "},
                 {send, hex("let zz = 1\r")},
                 {expect, "zz : Int"},
                 {expect, "> "},
                 {send, hex(":forget zz\r")},
                 %% inputs run in order: the answer to `2` comes once
                 %% `:forget` has been taken
                 {send, hex("2\r")},
                 {expect, "2 : Int"},
                 {expect, "> "},
                 {send, hex("zz") ++ "09"},
                 %% nothing marks that the Tab offered nothing, so a key typed
                 %% after it shows the line as the Tab left it, as with :output
                 {send, hex("!")},
                 {expect, "zz!"},
                 {send, "03"},
                 {send, "04"}],
                {60, 100}),
    ?assertEqual(1, ern_pty:count(Bytes, <<"zz : Int">>)).

%% report §11.2: an input's module, which no program names, is not
%% offered. A regression test for a finding of the shell's review
completion_no_input_module_test_() ->
    ern_harness:counted_test({waits, 5}, fun completion_no_input_module/0).

completion_no_input_module() ->
    Bytes = pty(alone("../bin/ern shell"),
                [{expect, "> "},
                 {send, hex("1 + 1\r")},
                 {expect, "2 : Int"},
                 {expect, "> "},
                 {send, hex("1 + In") ++ "09"},
                 {expect, "1 + Int"},
                 {send, "03"},
                 {send, "04"}],
                {60, 100}),
    lacks(Bytes, <<"Input">>).

%% report §11.2, §4.8: an operator member, used infix, is not offered after
%% its module's name. A regression test for a finding of the shell's review
completion_no_operator_test_() ->
    ern_harness:counted_test({waits, 3}, fun completion_no_operator/0).

completion_no_operator() ->
    Bytes = pty(alone("../bin/ern shell"),
                [{expect, "> "},
                 {send, hex("String.") ++ "09"},
                 {expect, "String.toUpper"},
                 {send, "03"},
                 {send, "04"}],
                {60, 100}),
    lacks(Bytes, <<"String.<>">>).

%% report §11.2: a line wider than the screen wraps onto the rows below it
%% as it is typed, and the cursor follows it there. A regression test for a
%% finding of the shell's review, where the line was cut at the edge and the
%% cursor stood still
wide_input_test_() ->
    ern_harness:counted_test({waits, 4}, fun wide_input/0).

wide_input() ->
    Screen = screen(alone("../bin/ern shell"),
                    [{expect, "> "},
                     {send, hex("let longname = \"abcdefghijklmnopqrstuvwxyz0123456789\"")},
                     {expect, "0123456789"},
                     {send, hex("X")},
                     {expect, "789\"X"},
                     {send, "03"},
                     {send, "04"}],
                    {12, 40}),
    Lines = [Line || Line <- binary:split(Screen, <<"\n">>, [global]), Line =/= <<>>],
    ?assert(lists:member(<<"> let longname = \"abcdefghijklmnopqrstuv">>, Lines)).

%% report §11.2: `:load` of a source that does not lex or parse reports its
%% diagnostic and the session goes on, and so does `:load` of a source that
%% is not UTF-8 or cannot be read (§11.8). A regression test: the error was
%% raised out of the front end, and the shell ended with it; the release
%% review found the same of the last two
load_unreadable_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_unreadable/0).

load_unreadable() ->
    Dir = ern_helpers:tmp("ern_bad_"),
    ok = file:write_file(filename:join(Dir, "bad.ern"), "export fn f() : Int = 1 \\ 2\n"),
    ok = file:write_file(filename:join(Dir, "garbled.ern"), <<"export let x : Int = ", 16#FF>>),
    Closed = filename:join(Dir, "closed.ern"),
    ok = file:write_file(Closed, "export let y : Int = 1\n"),
    ok = file:change_mode(Closed, 8#000),
    {0, Output} = source_root_session(Dir, ":load Bad\n:load Garbled\n:load Closed\n1\n"),
    ok = file:change_mode(Closed, 8#600),
    has(Output, <<"bad.ern:1:25: [illegal-character] illegal character">>),
    has(Output, <<"garbled.ern:1:22: [invalid-utf8] input is not valid UTF-8">>),
    has(Output, <<"closed.ern: permission denied">>),
    has(Output, <<"1 : Int">>).

%% report §11.2: `:reload` fails a loaded module whose source it cannot
%% read as `:load` fails it, and nothing is reloaded. A regression test:
%% the reload passed the module over, as one whose source had not changed
reload_unreadable_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_unreadable/0).

reload_unreadable() ->
    Dir = ern_helpers:tmp("ern_reload_unreadable_"),
    Greet = filename:join(Dir, "greet.ern"),
    ok = file:write_file(Greet, "export fn hello() : String = \"hi\"\n"),
    {0, Output} =
        source_root_session(Dir,
                            [":load Greet\n",
                             write_source(Dir, "greet.ern",
                                          "export fn hello() : String = \"changed\"\n"),
                             "Fs.setMode(Path(\"", Greet, "\"), 0o000, 2000)\n",
                             ":reload\nGreet.hello()\n"]),
    ok = file:change_mode(Greet, 8#600),
    has(Output, <<"> ", (shown(Dir, "greet.ern"))/binary, ": permission denied\n"
                  "nothing was reloaded\n> \"hi\" : String\n">>).

%% report §11.8, §12.1: a line of standard input that is not UTF-8 faults
%% the shell, which reads it, and the shell ends with status 1, as a run
%% does whose entry process faults, saying so as its end. A regression
%% test of the status, the shell's own faults now being failures of ern,
%% and of the line, which was an input's `fault:`: that a fault by a defect
%% exits with status 70 is not covered, since no input gives the shell one
input_fault_status_test_() ->
    ern_harness:counted_test({waits, 1}, fun input_fault_status/0).

input_fault_status() ->
    {1, Output} = ern_pty:sh("printf \"1 + 1\\n\\377\\n2 + 2\\n\" | "
                             ++ alone("../bin/ern shell")),
    has(Output, <<"the shell ends: its standard input is not"
                  " UTF-8">>),
    lacks(Output, <<"fault:">>),
    lacks(Output, <<"4 : Int">>).

%% report §11.2, §7.4, §12.5: at a full table of processes, which a node's
%% `limits` makes small, an input the table leaves no room to compile or
%% to bind answers its fault, `fault: error:system_limit`, with no trace,
%% and the session goes on to its next prompt and ends with status 0. The
%% first run fills the table from a `let`, whose holder the session then
%% cannot compile, so that the name is not bound.
%%
%% The second fills it from
%% a process the input asks, which fills it again once the input has ended,
%% its call on the input ending then, and says so, and faults, restarted,
%% its report given to the session at the full table through its
%% subscription's courier (Appendix E.21). The next input is typed after
%% that: its append to the history answers the full table's value, and the
%% shell says once that the history file could not be written, and its
%% compiler cannot start. A `:load` then says that its source could not be read.
%%
%% A regression test, written after the fix: the shell faulted, a failure
%% of `ern` itself, at each. The report, the history and the load after the
%% code too, which faulted the session or its local half, and said a
%% source it could not stat was no module. It does not cover a full table
%% as the input's own process is spawned, which the compiler's process,
%% ended just before, leaves room for
input_at_a_full_table_test_() ->
    ern_harness:counted_test({waits, 14}, fun input_at_a_full_table/0).

input_at_a_full_table() ->
    ConfigDir = filename:join(fresh_home(), ".ernest"),
    node_dir(ConfigDir),
    ern_harness:edit(ConfigDir, fun(Conf) ->
                                    Conf#{<<"limits">> => #{<<"processes">> => 1024}}
                                end),
    Sources = filename:join(filename:dirname(ConfigDir), "src"),
    ok = filelib:ensure_path(Sources),
    ok = file:write_file(filename:join(Sources, "present.ern"), "export fn f() : Int = 1\n"),
    Shell = "../bin/ern shell --config-dir " ++ ConfigDir ++ " --source-root " ++ Sources,
    Declared = ["foreign fn systemInfo(item : Foreign.Term) : Int = \"erlang:system_info/1\"",
                "fn room() : Int = systemInfo(Foreign.atom(\"process_limit\"))"
                " - systemInfo(Foreign.atom(\"process_count\"))",
                "fn waited() : Unit receiving Int = receive { _ -> Unit }",
                "fn filled(count : Int) : Unit ="
                " if count > 0 then { let _ = spawn(fn() = waited()); filled(count - 1) }"
                " else Unit"],
    InputFile = filename:join(ConfigDir, "session.in"),
    ok = file:write_file(InputFile, lists:join("\n", Declared ++ ["let held = filled(room())",
                                                                  "held", ""])),
    {0, Bound} = ern_pty:sh(alone(Shell ++ " < " ++ InputFile)),
    has(Bound, <<"\n> fault: error:system_limit\n> ">>),
    has(Bound, <<"unknown name held">>),
    lacks(Bound, <<"foreign function">>),
    %% the filler's call on the input ends at the input's end, the test's
    %% time for one wait its bound
    Filling = ["type FillMsg = Fill(reply : Reply(Unit), asker : Address(Reply(Unit)))",
               "fn filling() : Unit receiving FillMsg = receive {"
               " Fill(=reply, =asker) -> {"
               " filled(room()); answer(reply, Unit);"
               " let _ = Address.call(asker, fn(r) = r, "
               ++ integer_to_list(ern_harness:wait_ms()) ++ ");"
               " filled(room()); Io.println(\"the table is \" <> \"full\");"
               " fault(\"the filler \" <> \"faults\") } }"],
    Steps = lists:append([[{send, hex(Input ++ "\r")}, {expect, "> "}]
                          || Input <- Declared ++ Filling])
        ++ [{send, hex("{ let me = self(); Address.callForever(spawn(restarting("
                       "RestartLimit(restarts = 1, within = 60000), fn() = filling())),"
                       " fn(reply) = Fill(=reply, asker = me)) }\r")},
            {expect, "the table is full"},
            {expect, "the filler faults"},
            {send, hex("1 + 1\r")},
            {expect, "fault: error:system_limit"},
            {expect, "> "},
            {send, hex(":load Present\r")},
            {expect, "present.ern: error:system_limit"},
            {send, hex(":quit\r")}],
    Compiled = pty("HOME=" ++ filename:dirname(ConfigDir) ++ " " ++ Shell,
                   [{expect, "> "} | Steps], {30, 200}),
    lacks(Compiled, <<"2 : Int">>),
    Unwritten = iolist_to_binary(["the history is not kept, since ", ConfigDir,
                                  "/history could not be written: error:system_limit"]),
    ?assertEqual(1, ern_pty:count(Compiled, Unwritten)),
    lacks(Compiled, <<"foreign function">>).

%% report §2.3, §11.2, §7.4: an input a full table of processes leaves no
%% room to compile gives its number back, so that the inputs after the
%% table has room again take the numbers they took before it was full.
%%
%% A filler fills the table once the input that asks it has ended, with
%% processes that end with an anchor, a name's binder, which `:forget`
%% lets go. The session's units are listed before the table is full, the
%% second listing's unit holding `it` and the first's number given again,
%% and after it has room again, and are the same: the inputs between them
%% took that number and gave it back.
%%
%% A regression test, written after the fix: each such input took a number
%% of its own, two atoms no collection reclaims. It does not cover an input
%% whose own process the table leaves no room for, after its compile, which
%% no test can arrange
compile_at_a_full_table_test_() ->
    ern_harness:counted_test({waits, 27}, fun compile_at_a_full_table/0).

compile_at_a_full_table() ->
    ConfigDir = filename:join(fresh_home(), ".ernest"),
    node_dir(ConfigDir),
    ern_harness:edit(ConfigDir, fun(Conf) ->
                                    Conf#{<<"limits">> => #{<<"processes">> => 1024}}
                                end),
    Shell = "../bin/ern shell --config-dir " ++ ConfigDir,
    Declared =
        ["foreign fn systemInfo(item : Foreign.Term) : Int = \"erlang:system_info/1\"",
         "fn room() : Int = systemInfo(Foreign.atom(\"process_limit\"))"
         " - systemInfo(Foreign.atom(\"process_count\"))",
         "foreign fn loaded() : List(Foreign.Term) = \"code:all_loaded/0\"",
         "foreign fn element(index : Int, tuple : Foreign.Term) : Foreign.Term ="
         " \"erlang:element/2\"",
         "foreign fn atomText(atom : Foreign.Term) : String = \"erlang:atom_to_binary/1\"",
         "fn units() : List(String) = List.sort(List.filter(List.map(loaded(),"
         " fn(module) = atomText(element(1, module))),"
         " fn(name) = String.startsWith(name, \"ern@$\")))",
         "type FillMsg = Fill(reply : Reply(Unit), asker : Address(Reply(Unit)),"
         " anchor : Process) | Ended(Down)",
         "fn waitedOn(anchor : Process) : Unit receiving Down ="
         " { monitor(anchor, fn(down) = down); receive { _ -> Unit } }",
         "fn filledOn(count : Int, anchor : Process) : Unit receiving FillMsg ="
         " if count > 0 then {"
         " monitor(Process.fromAddress(spawn(fn() = waitedOn(anchor))), Ended);"
         " filledOn(count - 1, anchor) } else Unit",
         "fn drained(count : Int) : Unit receiving FillMsg ="
         " if count > 0 then receive { Ended(_) -> drained(count - 1) | _ -> drained(count) }"
         " else Unit",
         "fn filling() : Unit receiving FillMsg = receive {"
         " Fill(=reply, =asker, =anchor) -> {"
         " answer(reply, Unit);"
         " let _ = Address.call(asker, fn(r) = r, "
         ++ integer_to_list(ern_harness:wait_ms()) ++ ");"
         " let count = room(); filledOn(count, anchor);"
         " Io.println(\"the table is \" <> \"full\"); drained(count);"
         " Io.println(\"the table has \" <> \"room\") }"
         " | _ -> filling() }",
         "fn asked(filler : Address(FillMsg), anchor : Process) : Unit receiving Reply(Unit) ="
         " { let me = self(); Address.callForever(filler, fn(reply) = Fill(=reply, asker = me,"
         " =anchor)) }",
         "let filler = spawn(fn() = filling())"],
    Steps = lists:append([[{send, hex(Input ++ "\r")}, {expect, "> "}] || Input <- Declared])
        ++ [{send, hex("units()\r")},
            {expect, "> "},
            {send, hex("units()\r")},
            {expect, "> "},
            {send, hex("let anchor = Process.fromAddress(self())\r")},
            {expect, "> "},
            {send, hex("asked(filler, anchor)\r")},
            {expect, "the table is full"}]
        ++ lists:append(lists:duplicate(3, [{send, hex("1 + 1\r")},
                                            {expect, "fault: error:system_limit"},
                                            {expect, "> "}]))
        ++ [{send, hex(":forget anchor\r")},
            {expect, "the table has room"},
            {send, hex("units()\r")},
            {expect, "> "},
            {send, hex(":quit\r")}],
    Output = pty("HOME=" ++ filename:dirname(ConfigDir) ++ " " ++ Shell,
                 [{expect, "> "} | Steps], {30, 200}),
    {match, [_, Before, After]} = re:run(Output, "\\[\"ern@[^]]*\\] : List\\(String\\)",
                                      [global, {capture, first, binary}]),
    ?assertEqual(Before, After).

%% report §11.2: `:load` refuses a module whose dependency has no source
%% and a compiled form it cannot read: the form is refused, named, and the
%% module that uses it is left, in a line of its own. A regression test of
%% compile_source's refusal, which the shell had told apart from
%% diagnostics by the shape of a list, and, since the release review, of
%% the refusal's text, which quoted the file's bytes. The refusal gives no
%% advice, which is the build's (§11.1, §11.2)
load_unreadable_dependency_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_unreadable_dependency/0).

load_unreadable_dependency() ->
    Dir = ern_helpers:tmp("ern_dep_"),
    ok = file:write_file(filename:join(Dir, "top.ern"), "export fn g() : Int = Dep.f()\n"),
    ok = file:write_file(filename:join(Dir, "dep.erc"), "not a module\n"),
    {0, Output} = source_root_session(Dir, ":load Top\n1\n"),
    has(Output, <<"> ", (shown(Dir, "dep.erc"))/binary,
                  ": not a compiled module\n"
                  "Top is not loaded, since it names Dep,"
                  " which failed\n">>),
    has(Output, <<"1 : Int">>).

%% report §11.2: a compiled form on the load path whose atom chunk is empty
%% is no compiled module to the shell: a name of its module is unknown with
%% no `:load` proposed, and `:load` of a module that uses it refuses it as
%% it refuses any file that is no module. A regression test: the help and
%% the load each faulted the shell, which ended with status 70. The
%% refusal gives no advice, which is the build's (§11.1, §11.2)
load_empty_atoms_dependency_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_empty_atoms_dependency/0).

load_empty_atoms_dependency() ->
    Dir = ern_helpers:tmp("ern_dep_"),
    ok = file:write_file(filename:join(Dir, "top.ern"), "export fn g() : Int = Empty.f()\n"),
    ok = file:write_file(filename:join(Dir, "empty.erc"), <<"FOR1", 12:32, "BEAM", "AtU8", 0:32>>),
    {0, Output} = source_root_session(Dir, "Empty.f()\n:load Top\n1\n"),
    has(Output, <<"unknown name Empty.f">>),
    lacks(Output, <<":load Empty">>),
    has(Output, <<"> ", (shown(Dir, "empty.erc"))/binary,
                  ": not a compiled module\n"
                  "Top is not loaded, since it names Empty,"
                  " which failed\n">>),
    lacks(Output, <<"fault">>),
    has(Output, <<"1 : Int">>).

%% report §11, §11.2: a compiled form whose code the host will not load,
%% its code chunk gone, is no compiled module to the shell: beside its
%% source, `:load` compiles the source; with none, a name of its module is
%% unknown with no `:load` proposed, and `:load` refuses it by its file,
%% the session going on. A regression test: each `:load` faulted the
%% shell, which ended with status 70
load_code_not_loadable_test_() ->
    ern_harness:counted_test({waits, 2}, fun load_code_not_loadable/0).

load_code_not_loadable() ->
    Dir = ern_helpers:tmp("ern_gone_"),
    ok = file:write_file(filename:join(Dir, "top.ern"), "export fn f() : Int = 41\n"),
    ok = file:write_file(filename:join(Dir, "gone.ern"), "export fn g() : Int = 42\n"),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Dir ++ " --build-root " ++ Dir
                        ++ " " ++ Dir),
    ok = file:delete(filename:join(Dir, "gone.ern")),
    lists:foreach(fun(Leaf) ->
                      Erc = filename:join(Dir, Leaf),
                      {ok, Beam} = file:read_file(Erc),
                      {ok, _, Chunks} = beam_lib:all_chunks(Beam),
                      {ok, Gone} = beam_lib:build_module([Chunk || {Id, _} = Chunk <- Chunks,
                                                                   Id =/= "Code"]),
                      ok = file:write_file(Erc, Gone)
                  end, ["top.erc", "gone.erc"]),
    {0, Output} = source_root_session(Dir, ":load Top\nTop.f()\nGone.g()\n:load Gone\n1\n"),
    has(Output, <<"41 : Int">>),
    has(Output, <<"unknown name Gone.g">>),
    lacks(Output, <<":load Gone puts">>),
    has(Output, <<"gone.erc: not a compiled module">>),
    lacks(Output, <<"fault">>),
    has(Output, <<"1 : Int">>).

%% report §11.2: one `:load` decodes each module's interface chunk and its
%% canonical chunk once, reads each source once and lexes it once, and
%% computes the standard library's hash once, counted in the shell's node
%% by the host's call trace (test/fixtures/counts/ern_load_counts.erl).
%% The tree has a diamond, Left and Right over Base, over a chain of three
%% compiled forms with no source, High, Mid and Low; Left, Right and Base
%% are taken from their current compiled forms, and Top, whose form is
%% gone, is compiled, which lexes its source a second time from the bytes
%% the load read, as a build parses a module again at its turn.
%%
%% Each form read from a file is prepared for loading twice, by the check
%% that the host will load it and by the host's own load. A regression
%% test, seen to fail without the change: an interface chunk was decoded
%% up to ten times, a canonical chunk twice, a source read up to four
%% times and lexed up to three, and the standard library hashed seven
%% times.
load_reads_each_module_once_test_() ->
    ern_harness:counted_test({waits, 2}, fun load_reads_each_module_once/0).

load_reads_each_module_once() ->
    Dir = ern_helpers:tmp("ern_load_once_"),
    Ebin = filename:join([Dir, "lib", "counts-1.0", "ebin"]),
    ok = filelib:ensure_path(Ebin),
    {ok, _} = compile:file("fixtures/counts/ern_load_counts.erl",
                           [{outdir, Ebin}, {i, "../src/toolchain"}]),
    Source = filename:join(Dir, "src"),
    ok = filelib:ensure_path(Source),
    Modules = [{"low", "export fn low() : Int = 1\n"},
               {"mid", "export fn mid() : Int = Low.low() + 1\n"},
               {"high", "export fn high() : Int = Mid.mid() + 1\n"},
               {"base", "export fn base() : Int = High.high() + 1\n"},
               {"left", "export fn left() : Int = Base.base() + 1\n"},
               {"right", "export fn right() : Int = Base.base() + 2\n"},
               {"top", "export fn top() : Int = Left.left() + Right.right()\n"}],
    [ok = file:write_file(filename:join(Source, Name ++ ".ern"), Text) || {Name, Text} <- Modules],
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Source ++ " --build-root " ++ Source
                        ++ " " ++ Source),
    [ok = file:delete(filename:join(Source, File))
     || File <- ["low.ern", "mid.ern", "high.ern", "top.erc"]],
    {0, Output} =
        line_session_in(Source, " --libs-dir " ++ filename:join(Dir, "lib"),
                        ["foreign fn counting(root : String) : Unit ="
                         " \"ern_load_counts:counting/1\"\n"
                         "foreign fn counted() : String = \"ern_load_counts:counted/0\"\n"
                         "counting(\"", Source, "\")\n"
                         ":load Top\n"
                         "Io.print(counted())\n"
                         "Top.top()\n"]),
    has(Output, <<"Base, from base.erc\nRight, from right.erc\nLeft, from left.erc\n"
                  "Top, compiled from top.ern\n">>),
    has(Output, <<"> 11 : Int\n">>),
    Units = [atom_to_binary(ern_namespace:erlang_module([list_to_atom(string:titlecase(Name))]))
             || {Name, _} <- Modules],
    Files = [list_to_binary(Name ++ ".ern") || Name <- ["base", "left", "right", "top"]],
    Counted = [Line || [Kind, Name, _] = Line
                           <- re_lines("^(?:> )?count (\\S+) (\\S+) (\\d+)$", Output),
                       lists:member(Name, Units ++ Files ++ [<<"stdlib">>]),
                       Kind =/= <<"prepared">> orelse lists:member(Name, Units)],
    Expected = [[<<"decoded_canonical">>, Unit, <<"1">>] || Unit <- Units]
               ++ [[<<"decoded_interface">>, Unit, <<"1">>] || Unit <- Units]
               ++ [[<<"hashed">>, <<"stdlib">>, <<"1">>]]
               ++ [[<<"lexed">>, File, lexes(File)] || File <- Files]
               ++ [[<<"prepared">>, Unit, prepares(Unit)] || Unit <- Units]
               ++ [[<<"read">>, File, <<"1">>] || File <- Files],
    ?assertEqual(lists:sort(Expected), lists:sort(Counted)).

%% report §11.2: a load reads each module's source once, one it reads
%% before the module's turn among them: `Bank.Money.compare` in Top, where
%% the module Bank.Money stands, has the load read Bank.Money's source for
%% whether it declares a `compare` (§4.2) as it finds what Top uses, and
%% Bank.Money's turn takes what that read; Top is compiled against what
%% the load found it uses, and reads no other source again. A regression
%% test: Bank.Money's source was read three times, for Top's names, at
%% its own turn and as Top was compiled
load_reads_a_named_source_once_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_reads_a_named_source_once/0).

load_reads_a_named_source_once() ->
    Dir = ern_helpers:tmp("ern_load_named_once_"),
    Ebin = filename:join([Dir, "lib", "counts-1.0", "ebin"]),
    ok = filelib:ensure_path(Ebin),
    {ok, _} = compile:file("fixtures/counts/ern_load_counts.erl",
                           [{outdir, Ebin}, {i, "../src/toolchain"}]),
    Source = filename:join(Dir, "src"),
    ok = filelib:ensure_path(filename:join(Source, "bank")),
    ok = file:write_file(filename:join(Source, "bank/money.ern"),
                         "export fn compare(a : Int, b : Int) : Ordering = Less\n"),
    ok = file:write_file(filename:join(Source, "top.ern"),
                         "export fn top() : Int = match Bank.Money.compare(1, 2) {\n"
                         "    Less -> 1\n"
                         "  | _ -> 2\n"
                         "}\n"),
    {0, Output} =
        line_session_in(Source, " --libs-dir " ++ filename:join(Dir, "lib"),
                        ["foreign fn counting(root : String) : Unit ="
                         " \"ern_load_counts:counting/1\"\n"
                         "foreign fn counted() : String = \"ern_load_counts:counted/0\"\n"
                         "counting(\"", Source, "\")\n"
                         ":load Top\n"
                         "Io.print(counted())\n"
                         "Top.top()\n"]),
    has(Output, <<"Bank.Money, compiled from bank/money.ern\nTop, compiled from top.ern\n">>),
    has(Output, <<"> 1 : Int\n">>),
    ?assertEqual([[<<"read">>, <<"money.ern">>, <<"1">>], [<<"read">>, <<"top.ern">>, <<"1">>]],
                 lists:sort([Line || [<<"read">>, Name, _] = Line
                                         <- re_lines("^(?:> )?count (\\S+) (\\S+) (\\d+)$", Output),
                                     lists:member(Name, [<<"money.ern">>, <<"top.ern">>])])).

%% How many times the load lexes a source of load_reads_each_module_once's
%% tree, and prepares a unit of it for loading.
lexes(<<"top.ern">>) -> <<"2">>;
lexes(_) -> <<"1">>.

prepares(<<"ern@top">>) -> <<"1">>;
prepares(_) -> <<"2">>.

%% The captures of Pattern at each line of Output it matches.
re_lines(Pattern, Output) ->
    case re:run(Output, Pattern, [multiline, global, {capture, all_but_first, binary}]) of
        {match, Lines} -> Lines;
        nomatch -> []
    end.

%% report §11.2's **Loading and reloading**, §11.2: a compiled form with no source beside it that
%% another build of `ern` wrote is refused by `:load` as `ern run` refuses
%% it, in its words, whether `:load` names its module or a module `:load`
%% compiles uses it, a form of another format among them; nothing of it is
%% loaded, and the session goes on. A regression test: `:load` took the
%% form and loaded it
load_another_build_test_() ->
    ern_harness:counted_test({waits, 2}, fun load_another_build/0).

load_another_build() ->
    Dir = ern_helpers:tmp("ern_other_"),
    ok = file:write_file(filename:join(Dir, "greet.ern"), "export fn hi() : Int = 41\n"),
    ok = file:write_file(filename:join(Dir, "gone.ern"), "export fn g() : Int = 42\n"),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Dir ++ " --build-root " ++ Dir
                        ++ " " ++ Dir),
    Forge = fun(Leaf, Change) ->
                Erc = filename:join(Dir, Leaf),
                {ok, Beam} = file:read_file(Erc),
                ok = file:write_file(Erc, ern_helpers:forge(Beam, Change)),
                ok = file:delete(filename:rootname(Erc) ++ ".ern")
            end,
    Forge("greet.erc", fun(Chunk) -> Chunk#{compiler => <<"0.14.0+0a1b">>} end),
    Forge("gone.erc", fun(Chunk) -> Chunk#{format => 0, compiler => <<"0.13.0+0a1b">>} end),
    ok = file:write_file(filename:join(Dir, "top.ern"), "export fn f() : Int = Greet.hi()\n"),
    {ok, Version} = file:read_file("../VERSION"),
    Running = string:trim(Version),
    Refused = fun(Leaf, Recorded) ->
                  <<(shown(Dir, Leaf))/binary, ": compiled by ern ", Recorded/binary,
                    ", and this is ern ", Running/binary, "; ern build compiles it again\n">>
              end,
    {0, Output} = source_root_session(Dir, ":load Greet\nGreet.hi()\n:load Top\n:load Gone\n1\n"),
    has(Output, <<"> ", (Refused("greet.erc", <<"0.14.0">>))/binary, "> ">>),
    has(Output, <<"unknown name Greet.hi">>),
    has(Output, <<"> ", (Refused("greet.erc", <<"0.14.0">>))/binary,
                  "Top is not loaded, since it names Greet, which failed\n">>),
    has(Output, <<"> ", (Refused("gone.erc", <<"0.13.0">>))/binary>>),
    lacks(Output, <<"41 : Int">>),
    lacks(Output, <<"fault">>),
    has(Output, <<"1 : Int">>).

%% report §11.2's **Loading and reloading**, §11.1: a compiled form this
%% build of `ern` marks as its own whose records are not of the kinds a
%% build writes is taken for one another build wrote: with no source
%% beside it `:load` refuses it as `ern run` does, in its words, whether
%% `:load` names its module or a module `:load` compiles uses it, and with
%% its source beside it the module is compiled from its source; a shell
%% given it refuses it as `ern run` does. A regression test: each such
%% form ended `:load` with a fault, and the shell given it with an
%% internal error
load_records_not_of_kind_test_() ->
    ern_harness:counted_test({waits, 3}, fun load_records_not_of_kind/0).

load_records_not_of_kind() ->
    Dir = ern_helpers:tmp("ern_kind_"),
    ok = file:write_file(filename:join(Dir, "greet.ern"), "export fn hi() : Int = 41\n"),
    ok = file:write_file(filename:join(Dir, "kept.ern"), "export fn k() : Int = 43\n"),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Dir ++ " --build-root " ++ Dir
                        ++ " " ++ Dir),
    Forge = fun(Leaf, Change) ->
                Erc = filename:join(Dir, Leaf),
                {ok, Beam} = file:read_file(Erc),
                ok = file:write_file(Erc, ern_helpers:forge(Beam, Change))
            end,
    Forge("greet.erc", fun(Chunk) -> Chunk#{source_path => 42} end),
    ok = file:delete(filename:join(Dir, "greet.ern")),
    Forge("kept.erc", fun(Chunk) -> Chunk#{deps => 42} end),
    ok = file:write_file(filename:join(Dir, "top.ern"), "export fn f() : Int = Greet.hi()\n"),
    {ok, Version} = file:read_file("../VERSION"),
    Refused = <<(shown(Dir, "greet.erc"))/binary, ": compiled by another build of ern ",
                (string:trim(Version))/binary, "; ern build compiles it again\n">>,
    {0, Output} = source_root_session(Dir, ":load Greet\n:load Top\n:load Kept\nKept.k()\n"),
    has(Output, <<"> ", Refused/binary, "> ">>),
    has(Output, <<"> ", Refused/binary,
                  "Top is not loaded, since it names Greet, which failed\n">>),
    has(Output, <<"Kept, compiled from ", (shown(Dir, "kept.ern"))/binary, "\n">>),
    has(Output, <<"43 : Int">>),
    lacks(Output, <<"fault">>),
    Greet = filename:join(Dir, "greet.erc"),
    ?assertEqual({1, <<"ern shell: ", (list_to_binary(Greet))/binary, ": compiled by another"
                       " build of ern ", (string:trim(Version))/binary,
                       "; ern build compiles it again\n">>},
                 line_session(" " ++ Greet, "")).

%% report §11.2: `:load` of a module whose dependency does not compile
%% gives the dependency's diagnostic and says the module is not loaded, in
%% the build's words (§11.1). A regression test: it gave the build's advice,
%% "compile Dep first", with an absolute path, which does not apply in the
%% shell
load_failed_dependency_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_failed_dependency/0).

load_failed_dependency() ->
    Dir = ern_helpers:tmp("ern_dep_"),
    ok = file:write_file(filename:join(Dir, "top.ern"), "export fn g() : Int = Dep.f()\n"),
    ok = file:write_file(filename:join(Dir, "dep.ern"), "export fn f() : Int = \"x\"\n"),
    {0, Output} = source_root_session(Dir, ":load Top\n1\n"),
    has(Output, <<"expected Int, found String">>),
    has(Output, <<"Top is not loaded, since it names Dep, which"
                  " failed">>),
    lacks(Output, <<"first">>),
    has(Output, <<"1 : Int">>).

%% report §4.2, §8.4, §11.2, §11.5: a module may keep private the mailbox
%% type its exported function receives, and a spawn of the function at the
%% prompt binds an address of it, which prints with its type, the session
%% going on; the type stays private to names, and an input that writes it
%% or its constructor is refused as private.
%%
%% A regression test: the binding faulted the shell, which ended with status
%% 70, since the interface carried nothing of the type for its descriptor,
%% and the next input faulted the checker on the type the session's scope
%% named; and an input that wrote the type was refused as
%% `unknown type Plain.Msg`, which the last assertion, written after the
%% code, holds to §11.5's text; and its constructor was refused as unknown,
%% which the assertion before it, written after the code, holds to §11.5's
%% text for a constructor of a type a module keeps private (the log's *What
%% the Skeptics Found*). It does not cover a message checked at such an
%% address, which the integration tests' exposed program does
private_mailbox_type_test_() ->
    ern_harness:counted_test({waits, 1}, fun private_mailbox_type/0).

private_mailbox_type() ->
    Dir = ern_helpers:tmp("ern_private_mailbox_"),
    ok = file:write_file(filename:join(Dir, "plain.ern"),
                         ["type Msg = Add(Int)\n",
                          "export fn count(total : Int) : Unit receiving Msg =\n",
                          "    receive { Add(amount) -> count(total + amount) }\n"]),
    {0, Output} =
        source_root_session(Dir, [":load Plain\n", "let p = spawn(fn() = Plain.count(0))\n",
                                  "p\n", "Plain.Add(1)\n",
                                  "let q : Address(Plain.Msg) = p\n"]),
    has(Output, <<"> p : Address(Plain.Msg)\n">>),
    ?assertMatch({match, _}, re:run(Output, "^> <address\\.[0-9]+> : Address\\(Plain\\.Msg\\)$",
                                    [multiline])),
    has(Output, <<":1:1: [private-name] Plain.Add is a constructor of Plain.Msg,"
                  " a type Plain keeps private\n">>),
    has(Output, <<":1:17: [private-name] Plain.Msg is a type Plain keeps private\n"
                  "1 | let q : Address(Plain.Msg) = p\n"
                  "  |                 ^^^^^^^^^\n">>).

%% report §3.5, §5.6, §11.5, §11.2: at the prompt, a field selected of a
%% value whose type a loaded module keeps private, and a record update's
%% path through it, are refused at the selector and at the path, in an
%% input and under `:type`, in a hole, in a lambda and along a chain, with
%% the help that exports the type, the session going on; a type an earlier
%% input declared keeps its selector and its path, also after a later input
%% declares the type again. A regression test: the selection faulted the
%% shell's check, `{undeclared_type,"Epx.Msg"}`
private_fields_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun private_fields_at_the_prompt/0).

private_fields_at_the_prompt() ->
    Dir = ern_helpers:tmp("ern_private_fields_"),
    ok = file:write_file(filename:join(Dir, "epx.ern"),
                         ["type Msg = Tick(count : Int, label : String)\n",
                          "export fn arm() : Unit receiving Msg =\n",
                          "    send(self(), Tick(count = 1, label = \"x\"))\n"]),
    {0, Output} =
        source_root_session(Dir, [":load Epx\n", "let m = { Epx.arm(); receive { m -> m } }\n",
                                  "m.count\n", ":type m.count\n", "m.nope\n",
                                  "\"\\{m.count}\"\n", "List.map([m], fn(v) = v.count)\n",
                                  "type Box(a) = Box(inner : a)\n", "let box = Box(inner = m)\n",
                                  "box.inner.count\n", "Box(..box, inner.count = 7)\n",
                                  "type T = T(x : Int)\n", "let t = T(x = 1)\n", "t.x\n",
                                  "type H = H(t : T)\n", "let h = H(=t)\n", "H(..h, t.x = 2)\n",
                                  "type T = T(x : Int, y : Int)\n", "t.x + 1\n",
                                  "H(..h, t.x = 3)\n"]),
    Refused = <<" [private-name] Epx.Msg is a type Epx keeps private, and its fields are its"
                " module's alone\n">>,
    ?assertEqual([<<"3:1:3:">>, <<"4:1:3:">>, <<"5:1:3:">>, <<"6:1:6:">>, <<"7:1:25:">>,
                  <<"10:1:11:">>, <<"11:1:12:">>],
                 [lists:last(binary:split(binary:part(Output, 0, Start), <<"input ">>, [global]))
                  || {Start, _} <- binary:matches(Output, Refused)]),
    Help = <<"  | = help: `export type Msg` in Epx exports it\n">>,
    has(Output, <<"1 | m.count\n"
                  "  |   ^^^^^\n", Help/binary>>),
    has(Output, <<"1 | Box(..box, inner.count = 7)\n"
                  "  |            ^^^^^^^^^^^^^^^\n",
                  Help/binary>>),
    [has(Output, Said)
     || Said <- [<<"> 1 : Int\n">>, <<"> H(t = T(x = 2)) : H\n">>, <<"> 2 : Int\n">>,
                 <<"> H(t = T(x = 3)) : H\n">>]].

%% report §11.5, §11.2, §11.1: a function or a binding a module keeps
%% private is refused as private at the prompt, `a function` or `a binding`,
%% of a module `:load` compiled and of one the shell's runner loaded from
%% its compiled form alike, and a name nothing declares stays unknown. A
%% regression test, written after the code (the log's *The Claims, the
%% README and the Tour*): the attached prompt said
%% `unknown name Auction.house`
private_value_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 3}, fun private_value_at_the_prompt/0).

private_value_at_the_prompt() ->
    Dir = ern_helpers:tmp("ern_private_value_"),
    ok = file:write_file(filename:join(Dir, "plain.ern"),
                         ["fn start() : Int = 1\n", "let house = 5\n",
                          "export fn used() : Int = start() + house\n"]),
    ok = file:write_file(filename:join(Dir, "main.ern"),
                         "export fn main() : Unit = Io.println(Int.toString(Plain.used()))\n"),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Dir ++ " --build-root " ++ Dir
                        ++ " " ++ Dir),
    Refusals = [<<":1:1: [private-name] Plain.start is a function Plain keeps private\n">>,
                <<":1:1: [private-name] Plain.house is a binding Plain keeps private\n">>,
                <<":1:1: [unknown-name] unknown name Plain.absent\n">>],
    {0, Loaded} = line_session(" " ++ filename:join(Dir, "main.erc"),
                               ["Plain.start()\n", "Plain.house\n", "Plain.absent\n"]),
    [has(Loaded, Refusal) || Refusal <- Refusals],
    {0, Compiled} = source_root_session(Dir, [":load Plain\n", "Plain.start()\n", "Plain.house\n",
                                              "Plain.absent\n"]),
    [has(Compiled, Refusal) || Refusal <- Refusals].

%% report §11.5, §4.2: at the prompt, what resolves to a member that a
%% loaded module declares without `export`, an operator, a compare and a
%% prefix `-`, and a derived compare whose field's type holds it, is
%% refused as private, with the help that exports it. A regression test:
%% the prompt said `` `+` is not defined on Bank.Money ``, and that the
%% derived compare's field had no compare
private_member_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun private_member_at_the_prompt/0).

private_member_at_the_prompt() ->
    Dir = ern_helpers:tmp("ern_private_member_"),
    ok = file:write_file(filename:join(Dir, "bank.ern"),
                         ["export type Money = Money(Int)\n",
                          "fn Money.+(a : Money, b : Money) : Money = a\n",
                          "fn Money.compare(a : Money, b : Money) : Ordering = Equal\n",
                          "fn Money.negate(a : Money) : Money = a\n"]),
    {0, Output} = source_root_session(Dir, [":load Bank\n", "Bank.Money(1) + Bank.Money(2)\n",
                                            "Bank.Money(1) < Bank.Money(2)\n", "-Bank.Money(1)\n",
                                            "type W = W(Bank.Money) derives compare\n"]),
    [has(Output, Said)
     || Said <- [<<":1:1: [private-name] Bank.Money.+ is a member Bank keeps private\n">>,
                 <<"  | = help: `export fn Money.+` in Bank exports it\n">>,
                 <<":1:1: [private-name] Bank.Money.compare is a member Bank keeps private\n">>,
                 <<"  | = help: `export fn Money.compare` in Bank exports it\n">>,
                 <<":1:1: [private-name] Bank.Money.negate is a member Bank keeps private\n">>,
                 <<"  | = help: `export fn Money.negate` in Bank exports it\n">>,
                 <<":1:12: [private-name] Bank.Money.compare is a member Bank keeps private\n"
                   "1 | type W = W(Bank.Money) derives compare\n"
                   "  |            ^^^^^^^^^^\n"
                   "  | = help: `export fn Money.compare` in Bank exports it\n">>]].

%% report §11.2: a binding and a function may take the names the host gives
%% every module, and a later input reaches them. A regression test: a
%% `let module_info` faulted inside the shell, and a later input calling
%% `record_info` reached the host's function.
host_reserved_names_test_() ->
    ern_harness:counted_test({waits, 1}, fun host_reserved_names/0).

host_reserved_names() ->
    {0, Output} = line_session(["let module_info = 1\n", "fn record_info(x : Int) : Int = x\n",
                                "module_info + record_info(2)\n", "let f = record_info\n",
                                "f(5)\n"]),
    has(Output, <<"3 : Int">>),
    has(Output, <<"5 : Int">>),
    lacks(Output, <<"fault">>).

%% report §11.2: an input that declares nothing is done with its module once
%% it has its answer, an expression once a later expression binds `it`: the
%% module is unloaded, unless what the input bound holds one of its
%% functions, and a process the input spawned keeps it
%% until that process ends, and a value holding one of its functions still
%% calls it. A regression test: every input's module stayed loaded for the
%% rest of the session, and then each holder of `it` beside it; the bound
%% allows a few modules the session loads on its own.
input_module_unloaded_test_() ->
    ern_harness:counted_test({waits, 1}, fun input_module_unloaded/0).

input_module_unloaded() ->
    CountLoaded = "List.size(loadedModules())\n",
    {0, Output} = line_session([
        "foreign fn loadedModules() : List(Foreign.Term) = \"code:all_loaded/0\"\n",
        CountLoaded, [["1 + ", integer_to_list(Index), "\n"] || Index <- lists:seq(1, 50)],
        CountLoaded,
        "fn(x : Int) : Int = x + 1\n",
        "it(41)\n",
        "let late = spawn(fn() : Unit receiving Unit = {"
        " let _ = receive { _ -> Unit }; Io.println(\"late\") })\n",
        "{ monitor(Process.fromAddress(late), fn(d) = d); send(late, Unit);"
        " receive { _ -> Unit } }\n"]),
    [Before, After] = [Answer || Answer <- answers(Output, 1), Answer > 100],
    %% an expression leaves one module loaded, its own, which holds `it`
    ?assert(After - Before =< 5),
    has(Output, <<"> 42 : Int">>),
    has(Output, <<"late">>).

%% report §2.3, §11.2: an input whose module was unloaded gives its number,
%% and so its name's atoms, to the next input, so expressions cost no atoms
%% of their own. A regression test: each input took a new number, and the
%% host never collects an atom, and then each holder of `it` took two. The
%% bound allows the few the session makes on its own, about thirty, and an
%% input that took a new number breaks it.
input_numbers_reused_test_() ->
    ern_harness:counted_test({waits, 1}, fun input_numbers_reused/0).

input_numbers_reused() ->
    Info = "info(Foreign.atom(\"atom_count\"))\n",
    {0, Output} = line_session(["foreign fn info(k : Foreign.Term) : Int ="
                                " \"erlang:system_info/1\"\n", Info,
                                [["1 + ", integer_to_list(Index), "\n"]
                                 || Index <- lists:seq(1, 200)],
                                Info]),
    [Before, After] = answers(Output, 5),
    ?assert(After - Before =< 60).

%% report §11.2 *Inputs*: an expression makes one unit, which holds the
%% value `it` names, and the session lets it go once a later expression
%% binds `it`. A function of the session lists its units, the declaring
%% inputs that made it and, beside them, two: the unit of the expression
%% before, which holds `it`, and the asking input's own. Asked again after
%% three more expressions, two reading the `it` before them, it lists the same
%% two numbers: the earlier units let go, their numbers given again, an
%% expression's unit needing no unit its code read once its answer is in,
%% and no holder of `it` stands among them. Written before the change,
%% which a holder of `it` beside each expression's unit failed.
expression_holds_it_test_() ->
    ern_harness:counted_test({waits, 1}, fun expression_holds_it/0).

expression_holds_it() ->
    Units = <<"[\"ern@$input1_1\", \"ern@$input1_2\", \"ern@$input1_3\", \"ern@$input1_4\","
              " \"ern@$input1_5\", \"ern@$input1_6\"] : List(String)\n">>,
    {0, Output} = line_session([
        "foreign fn loaded() : List(Foreign.Term) = \"code:all_loaded/0\"\n",
        "foreign fn element(index : Int, tuple : Foreign.Term) : Foreign.Term ="
        " \"erlang:element/2\"\n",
        "foreign fn atomText(atom : Foreign.Term) : String = \"erlang:atom_to_binary/1\"\n",
        "fn units() : List(String) =\n"
        "    List.sort(List.filter(List.map(loaded(), fn(module) = atomText(element(1, module))),\n"
        "                          fn(name) = String.startsWith(name, \"ern@$\")))\n",
        "1\n", "units()\n", "2\n", "it + 1\n", "it + 1\n", "units()\n"]),
    has(Output, <<"> 1 : Int\n> ", Units/binary,
                  "> 2 : Int\n> 3 : Int\n> 4 : Int\n> ",
                  Units/binary>>).

%% report §11.2's **Completion** and **Scope**: what completion reaches, and
%% an input, costs about the same under the session's `use`s as under
%% none. One session loads 400 modules and counts the node's reductions of
%% the names completion reaches and of fifty inputs of `1`, then again
%% after a `use` of each module. Written with the fix: completion matched
%% each name against every `use`, which made its count 5.3 times, and each
%% input resolved every `use` of the session again, 1.29 times; they are
%% 1.2 and 1.0 times now
use_cost_flat_test_() ->
    ern_harness:counted_test({waits, 1}, fun use_cost_flat/0).

use_cost_flat() ->
    Dir = ern_helpers:tmp("ern_use_cost_"),
    Indices = [integer_to_list(Index) || Index <- lists:seq(1, 400)],
    lists:foreach(fun(Index) ->
                          Path = filename:join(Dir, "lib/m" ++ Index ++ ".ern"),
                          ok = filelib:ensure_dir(Path),
                          ok = file:write_file(Path, "export fn f() : Int = " ++ Index ++ "\n")
                  end, Indices),
    Read = "reductions()\n",
    Ones = lists:duplicate(50, "1\n"),
    {0, Output} =
        source_root_session(Dir, [
            "foreign fn statistics(item : Foreign.Term) : #(Int, Int) = \"erlang:statistics/1\"\n",
            "fn reductions() : Int = {"
            " let #(total, _) = statistics(Foreign.atom(\"exact_reductions\")); total }\n",
            "foreign fn names() : Foreign.Term = \"ern_shell:names/0\"\n",
            "fn named() : Int = {"
            " let before = reductions(); let _ = names(); reductions() - before }\n",
            [[":load Lib.M", Index, "\n"] || Index <- Indices],
            "named()\n", Read, Ones, Read,
            [["use Lib.M", Index, "\n"] || Index <- Indices],
            "named()\n", Read, Ones, Read]),
    [NamedBefore, FirstStart, FirstEnd, NamedAfter, SecondStart, SecondEnd] = answers(Output, 5),
    ?assert(NamedAfter < 2 * NamedBefore),
    ?assert(SecondEnd - SecondStart < 1.1 * (FirstEnd - FirstStart)).

%% docs/known_issues.md, its line on a shell input's time: an input's
%% work, counted in the host's reductions, does not grow with the session,
%% though its time does; the report states neither. One session answers
%% two hundred inputs of `1` at its start, then again after a thousand
%% declarations, and reads the host's count of the node's
%% reductions before and after each two hundred. The count is of work and
%% not of time, so a load on the machine leaves the ratio as it is, where
%% it moved a ratio of two times past any bound that still showed growth.
%%
%% The count is of every process of the node, its collections of garbage
%% and the reading's own input among it, which is one of the 201 inputs
%% between two readings; a node at rest adds nothing. The host counts
%% little of its scan of each heap at a purge, so growth there is not
%% this test's.
%%
%% The second two hundred take 1.03 times the first, beside a load too,
%% and the bound is 1.05: one walk of the session's names at each input
%% makes it 1.06, and one of its units 1.13. The session's 1,400 inputs
%% are six steps of the harness, since beside three busy loops for each
%% processor they take close to four.
input_cost_flat_test_() ->
    ern_harness:counted_test({waits, 6}, fun input_cost_flat/0).

input_cost_flat() ->
    InputFile = scratch_file("ern_input_cost_"),
    Ones = [["1\n"] || _ <- lists:seq(1, 200)],
    Read = "reductions()\n",
    ok = file:write_file(InputFile, [
        "foreign fn statistics(item : Foreign.Term) : #(Int, Int) = \"erlang:statistics/1\"\n",
        "fn reductions() : Int = {"
        " let #(total, _) = statistics(Foreign.atom(\"exact_reductions\")); total }\n",
        Read, Ones, Read,
        [["fn f", integer_to_list(Index), "() : Int = ", integer_to_list(Index), "\n"]
         || Index <- lists:seq(1, 1000)],
        Read, Ones, Read]),
    Command = alone("../bin/ern shell") ++ " < " ++ InputFile,
    Shell = open_port({spawn_executable, "/bin/sh"},
                      [{args, ["-c", Command]}, exit_status, stderr_to_stdout, binary]),
    {0, Output} = ern_harness:collected(Shell, 6),
    [FreshStart, FreshEnd, GrownStart, GrownEnd] = answers(Output, 5),
    ?assert(GrownEnd - GrownStart < 1.05 * (FreshEnd - FreshStart)).

%% report §11.2: an input that builds a function value keeps its code while
%% the session runs, the function may be held anywhere: here a lambda sent
%% to a server, which calls it after many inputs more. A regression test,
%% written after the fix (the log's *MVP 3.1 Read*): the input's module was let go once
%% its answer was in, the value it answered holding no function of it, and
%% the server's call faulted with the host's `undef`
lambda_sent_kept_test_() ->
    ern_harness:counted_test({waits, 1}, fun lambda_sent_kept/0).

lambda_sent_kept() ->
    {0, Output} =
        line_session(["type Msg = Keep(f : (Int) -> Int) | Call(n : Int, reply : Reply(Int))\n",
                      "fn server(f : (Int) -> Int) : Unit receiving Msg =\n",
                      "    receive {\n",
                      "        Keep(f = g) -> server(g)\n",
                      "      | Call(=n, reply = r) -> { answer(r, f(n)); server(f) }\n",
                      "    }\n",
                      "let s : Address(Msg) =\n",
                      "    spawn(fn() : Unit receiving Msg = server(fn(n) = n))\n",
                      "send(s, Keep(f = fn(n) = n * 10))\n",
                      [["1 + ", integer_to_list(Index), "\n"] || Index <- lists:seq(1, 30)],
                      "Address.callForever(s, fn(r) = Call(n = 4, reply = r))\n"]),
    has(Output, <<"> 40 : Int\n">>),
    lacks(Output, <<"fault">>).

%% report §11.2, §6.10: an input that declares keeps its code while the
%% session runs, though a later declaration shadows what it declared and
%% nothing names it: a process holding the shadowed function runs it, and
%% the new declaration answers at the prompt. A regression test, written
%% after the fix (the log's *MVP 3.1 Read*): the shadowed inputs were let go once nothing
%% named them, the host's check of running code missing the function the
%% process held, and its call faulted with `undef`
redeclared_function_kept_test_() ->
    ern_harness:counted_test({waits, 1}, fun redeclared_function_kept/0).

redeclared_function_kept() ->
    Served = "fn served() : Unit receiving Msg = serve(f)\n",
    {0, Output} =
        line_session(["fn f(n : Int) : Int = n + 1\n",
                      "type Msg = Apply(n : Int, reply : Reply(Int))\n",
                      "fn serve(g : (Int) -> Int) : Unit receiving Msg =\n",
                      "    receive {\n",
                      "        Apply(=n, reply = r) -> { answer(r, g(n)); serve(g) }\n",
                      "    }\n",
                      Served,
                      "let s : Address(Msg) = spawn(served)\n",
                      "fn f(n : Int) : Int = n * 100\n",
                      Served,
                      [["1 + ", integer_to_list(Index), "\n"] || Index <- lists:seq(1, 30)],
                      "Address.callForever(s, fn(r) = Apply(n = 3, reply = r))\n",
                      "f(3)\n"]),
    has(Output, <<"> 4 : Int\n> 300 : Int\n">>),
    lacks(Output, <<"fault">>).

%% report §2.3, §11.2: an expression at the prompt leaves no code behind,
%% however many distinct ones there are. A regression test, written after
%% the code: each input's module answered its entry function as a value,
%% and the host keeps an entry for every such function of every version of
%% a module it loads, 176 bytes each for as long as the node lives.
expressions_leave_no_code_test_() ->
    ern_harness:counted_test({waits, 1}, fun expressions_leave_no_code/0).

expressions_leave_no_code() ->
    Code = "memory(Foreign.atom(\"code\"))\n",
    {0, Output} = line_session(["foreign fn memory(k : Foreign.Term) : Int ="
                                " \"erlang:memory/1\"\n",
                                [["1 + ", integer_to_list(Index), "\n"]
                                 || Index <- lists:seq(1, 50)],
                                Code,
                                [["1 + ", integer_to_list(Index), "\n"]
                                 || Index <- lists:seq(51, 250)],
                                Code]),
    [Before, After] = answers(Output, 7),
    ?assert(After - Before < 2000).

%% report §11.2, §4.4: an `abstract type` at the prompt keeps its
%% constructors to the input that declares it, each input being a module
%% of its own. A regression test, written after the report said so
abstract_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun abstract_at_the_prompt/0).

abstract_at_the_prompt() ->
    {0, Output} = line_session(["abstract type T = T(Int)\n", "T(1)\n"]),
    has(Output, <<"T is the constructor of an abstract type and is not"
                  " visible outside the input that declared it">>).

%% report §11.2, §4.4: a type declared again with its hash unchanged takes
%% the later declaration's `abstract`: after `abstract type V` and then
%% `type V`, `V(1)` builds, and after `type W` and then `abstract type W`
%% it is refused. The first a regression test: `V(1)` was refused, the
%% first declaration's `abstract` staying
redeclared_abstract_test_() ->
    ern_harness:counted_test({waits, 1}, fun redeclared_abstract/0).

redeclared_abstract() ->
    {0, Output} = line_session(["abstract type V = V(Int)\n", "type V = V(Int)\n", "V(1)\n",
                                "type W = W(Int)\n", "abstract type W = W(Int)\n", "W(1)\n"]),
    has(Output, <<"> V(1) : V\n">>),
    lacks(Output, <<"V is the constructor">>),
    has(Output, <<"W is the constructor of an abstract type and is not visible outside the"
                  " input that declared it">>).

%% report §11.2: a type that `:reload` compiles again stays abstract or
%% not, and deriving `equality` or not, as the session last declared it:
%% `T` declared plain and then abstract keeps its constructor refused, `U`
%% declared abstract and then plain keeps it given, and `S` declared again
%% with `derives equality` keeps `same` compiling. A regression test: each
%% took its first declaration's flags again, and `same` went
reload_keeps_redeclared_flags_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_keeps_redeclared_flags/0).

reload_keeps_redeclared_flags() ->
    Dir = ern_helpers:tmp("ern_reload_flags_"),
    ok = file:write_file(filename:join(Dir, "shapes.ern"), "export type Msg = Inc | Get\n"),
    {0, Output} = source_root_session(Dir, [":load Shapes\n",
                                            "type T = A(Shapes.Msg)\n",
                                            "abstract type T = A(Shapes.Msg)\n",
                                            "abstract type U = U(Shapes.Msg)\n",
                                            "type U = U(Shapes.Msg)\n",
                                            "abstract type S = S(Shapes.Msg)\n",
                                            "abstract type S = S(Shapes.Msg) derives equality\n",
                                            "fn same(a : S, b : S) = a == b\n",
                                            write_source(Dir, "shapes.ern",
                                                         "export type Msg = Inc | Get | Put\n"),
                                            ":reload\n",
                                            "A(Shapes.Inc)\n",
                                            "U(Shapes.Get)\n"]),
    has(Output, <<"Shapes, compiled again\ninput 2, compiled again\ninput 4, compiled again\n"
                  "input 6, compiled again\ninput 8, compiled again\n> ">>),
    has(Output, <<"> input 11:1:1: [abstract-constructor] A is the constructor of an abstract type"
                  " and is not visible outside the input that declared it\n">>),
    has(Output, <<"> U(Shapes.Get) : U\n">>),
    lacks(Output, <<"went:">>).

%% report §11.5, §11.2, §4.4, §3.10: at the prompt `==` on an abstract type
%% an input declared that derives no equality is refused, helped with the
%% declaration to type again where it may take the mark, and with none
%% where it holds a function; the type declared again with the mark, its
%% hash unchanged, takes it, and the comparison builds; and `==` on a
%% module's the session compiled from its source is helped with that
%% source
equality_helps_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun equality_helps_at_the_prompt/0).

equality_helps_at_the_prompt() ->
    Dir = ern_helpers:tmp("ern_equality_helps_"),
    ok = file:write_file(filename:join(Dir, "stack.ern"),
                         "export abstract type Stack(a) = Stack(List(a))\n"),
    {0, Output} = source_root_session(Dir, ["abstract type S = S(List(Int))\n",
                                            "fn same(a : S, b : S) = a == b\n",
                                            "abstract type T = T(() -> Int)\n",
                                            "fn t(a : T) = a == a\n",
                                            "abstract type S = S(List(Int)) derives equality\n",
                                            "fn same(a : S, b : S) = a == b\n",
                                            ":load Stack\n",
                                            "fn u(a : Stack.Stack(Int)) = a == a\n"]),
    Help = <<"  | = help: declare S again with `derives equality`\n">>,
    [has(Output, Said)
     || Said <- [<<"`==` is not defined on S, an abstract type that derives no equality\n">>,
                 Help,
                 <<"`==` is not defined on T, an abstract type that derives no equality\n">>,
                 <<"> abstract type S\n> same : (S, S) -> Bool\n">>,
                 <<"`==` is not defined on Stack.Stack(Int), an abstract type that derives no"
                   " equality\n">>,
                 <<"  | = help: end Stack's declaration in ", (shown(Dir, "stack.ern"))/binary,
                   " with `derives equality`\n">>]],
    ?assertEqual(1, ern_pty:count(Output, Help)),
    ?assertEqual(2, ern_pty:count(Output, <<"= help: ">>)).

%% report §6.9, §11.2: an input typed again, with a spawn, leaves no code
%% behind, though its spawn site names it by its count. A regression test,
%% written after the code: the site's `input N` was compiled into the
%% input's module, so each count made a version of its own, and the host's
%% entry for its lambda, which `make load` found. The spawn starts a
%% declared function, since an input that builds a function value, a
%% lambda among them, keeps its code (the log's *MVP 3.1 Read*). The first three hundred
%% are the warm-up, in which the reading of the memory, typed again, takes
%% a version for each number it lands on
expressions_again_leave_no_code_test_() ->
    ern_harness:counted_test({waits, 1}, fun expressions_again_leave_no_code/0).

expressions_again_leave_no_code() ->
    Code = "memory(Foreign.atom(\"code\"))\n",
    Spawn = "spawn(idle)\n",
    {0, Output} = line_session(["foreign fn memory(k : Foreign.Term) : Int ="
                                " \"erlang:memory/1\"\n",
                                "fn idle() : Unit = Unit\n",
                                [[lists:duplicate(100, Spawn), Code] || _ <- lists:seq(1, 3)],
                                lists:duplicate(200, Spawn), Code]),
    [_, _, Before, After] = answers(Output, 7),
    ?assert(After - Before < 2000).

%% report §11.2, §6.10: a declaration made again keeps its code while the
%% session runs: a function declared after it still calls it, a binding
%% holding its function or a value of its type works, and a process
%% running its code runs on. Written with the code that let it go once
%% nothing reached it, which an input that declares no longer is
%% (the log's *MVP 3.1 Read*).
declarations_kept_while_reached_test_() ->
    ern_harness:counted_test({waits, 1}, fun declarations_kept_while_reached/0).

declarations_kept_while_reached() ->
    {0, Output} = line_session(["fn f(n : Int) : Int = n\n",
                                "fn g(n : Int) : Int = f(n) + 1\n",
                                "let h = f\n",
                                "type T = A(Int) | B\n",
                                "let a = A(7)\n",
                                "fn later() : Unit receiving Unit = {"
                                " receive { _ -> Unit };"
                                " Io.println(\"old code ran\") }\n",
                                "let old = spawn(later)\n",
                                "fn f(n : Int) : Int = n * 100\n",
                                "type T = C\n",
                                "fn later() : Unit = Unit\n",
                                [["1 + ", integer_to_list(Index), "\n"]
                                 || Index <- lists:seq(1, 30)],
                                "g(1)\n", "h(3)\n", "a\n", "f(1)\n",
                                "{ monitor(Process.fromAddress(old), fn(d) = d);"
                                " send(old, Unit); receive { _ -> Unit } }\n"]),
    has(Output, <<"> 2 : Int">>),
    has(Output, <<"> 3 : Int">>),
    ?assertMatch({match, _}, re:run(Output, "A\\(7\\) : \\$Input[0-9]+\\.T")),
    has(Output, <<"> 100 : Int">>),
    has(Output, <<"old code ran">>).

%% report §11.2: a session type a later input shadows prints under the
%% input that declared it, by the count its diagnostics give it, a command
%% counted as an input is, and a startup input's by its place among the
%% inputs checked from the startup files. A regression test: the type
%% printed under its module's own name, a slot that counts neither
shadowed_type_by_input_test_() ->
    ern_harness:counted_test({waits, 1}, fun shadowed_type_by_input/0).

shadowed_type_by_input() ->
    Home = ern_helpers:tmp("ern_home_"),
    ok = filelib:ensure_path(filename:join(Home, ".ernest")),
    startup_file(filename:join([Home, ".ernest", "startup"]),
                 "1 + 1\ntype S = P\nlet s = P\n"),
    {0, Output} = line_session(Home, "", ":bindings\n:bindings\ntype T = A\nlet x = A\n"
                                         "type T = B\ntype S = Q\nx\ns\n"),
    has(Output, <<"> A : $Input3.T\n">>),
    has(Output, <<"> P : $Startup2.S\n">>).

%% report §11.2: `:type` prints a shadowed session type under the input
%% that declared it, as the value, `:bindings` and a diagnostic print it,
%% though a later input took its module's slot. A regression test, written
%% after the fix: `:type` printed the slot, `$Input1.T`
shadowed_type_by_type_test_() ->
    ern_harness:counted_test({waits, 1}, fun shadowed_type_by_type/0).

shadowed_type_by_type() ->
    {0, Output} = line_session("1 + 1\ntype T = T(Int)\nlet v = T(1)\n"
                               "type T = T(String)\n:type v\nv\n"),
    has(Output, <<"> v : $Input2.T\n> T(1) : $Input2.T\n">>).

%% report §11.2: a module the session reaches by a constructor alone is
%% kept, the constructors of a type declared again staying in scope for the
%% earlier type. A regression test, found by a read of the front end: the
%% collection read the session's constructors under a key it does not have,
%% let the earlier input's module go, and the checker failed on the
%% constructor's next use
shadowed_constructor_kept_test_() ->
    ern_harness:counted_test({waits, 1}, fun shadowed_constructor_kept/0).

shadowed_constructor_kept() ->
    {0, Output} = line_session("type A = X | Y\ntype A = Z\nX\n"),
    ?assertMatch({match, _}, re:run(Output, "> X : \\$Input1\\.A\n")),
    lacks(Output, <<"fault">>).

%% report §11.2: every refusal of a command is red, as a diagnostic's first
%% line is, and an answer is plain. A regression test for a finding of the
%% session of real use: `:load`'s refusal was red and `:set`'s was not, the
%% color following the code path and not the meaning; the release review
%% found `:load` of a standard library module answered as a success
refusal_color_test_() ->
    ern_harness:counted_test({waits, 8}, fun refusal_color/0).

refusal_color() ->
    Raw = raw(alone("../bin/ern shell"),
              [{expect, "> "},
               {send, hex(":sreload\r")},
               {expect, "no command"},
               {send, hex(":set depth a\r")},
               {expect, "takes a number"},
               {send, hex(":reload hhhh\r")},
               {expect, "takes no argument"},
               {send, hex(":load hhhh\r")},
               {expect, "not a module name"},
               {send, hex(":load List\r")},
               {expect, "in scope from the start"},
               {send, hex(":bindings\r")},
               {expect, "declares nothing yet"},
               {send, "04"}]),
    Red = fun(Text) -> binary:match(Raw, <<"\e[31m", Text/binary>>) =/= nomatch end,
    ?assert(Red(<<"no command :sreload">>)),
    ?assert(Red(<<":set depth takes a number">>)),
    ?assert(Red(<<":reload takes no argument">>)),
    ?assert(Red(<<"hhhh is not a module name">>)),
    ?assert(Red(<<"List is the standard library's">>)),
    ?assertNot(Red(<<"the session declares nothing yet">>)).

%% report §11.2: each error's first line is red, a `:load`'s of a source
%% with two errors and a `:reload`'s across two sources, and no other line
%% of theirs. A regression test, found by the release review: the first
%% line of the whole text was red, and every error after the first plain
diagnostic_color_test_() ->
    ern_harness:counted_test({waits, 6}, fun diagnostic_color/0).

diagnostic_color() ->
    Dir = ern_helpers:tmp("ern_diagnostic_color_"),
    Two = "export fn a() : Int = List.zz1()\n\nexport fn b() : Int = List.zz2()\n",
    ok = file:write_file(filename:join(Dir, "two.ern"), Two),
    ok = file:write_file(filename:join(Dir, "one.ern"), answer(1)),
    ok = file:write_file(filename:join(Dir, "uno.ern"), answer(1)),
    Typed = fun(Input) -> {send, hex(lists:flatten(string:replace(Input, "\n", "\r")))} end,
    Raw = raw(alone("../bin/ern shell --source-root " ++ Dir),
              [{expect, "> "},
               Typed(":load Two\n"),
               {expect, "zz2()"},
               Typed(":load One\n"),
               {expect, "One, compiled from"},
               Typed(":load Uno\n"),
               {expect, "Uno, compiled from"},
               Typed(write_source(Dir, "one.ern", Two)),
               Typed(write_source(Dir, "uno.ern", "export fn c() : Int = List.zz3()\n")),
               Typed(":reload\n"),
               {expect, "nothing was reloaded"},
               {send, "04"}]),
    {match, Red} = re:run(Raw, "\e\\[31m(.*?)\e\\[39m",
                          [global, {capture, all_but_first, binary}]),
    First = fun(File, At, Name) ->
                [<<(shown(Dir, File))/binary, At/binary, ": [unknown-name] unknown name List.",
                   Name/binary>>]
            end,
    ?assertEqual([First("two.ern", <<":1:23">>, <<"zz1">>),
                  First("two.ern", <<":3:23">>, <<"zz2">>),
                  First("one.ern", <<":1:23">>, <<"zz1">>),
                  First("one.ern", <<":3:23">>, <<"zz2">>),
                  First("uno.ern", <<":1:23">>, <<"zz3">>)],
                 Red).

%% report §11.2: what may stand at the cursor decides what completes,
%% and the parser is what knows: after `:` a type, inside a named
%% constructor its fields, and everywhere else the values,
%% constructors and modules in scope
slot_test_() ->
    ern_harness:counted_test({waits, 8}, fun slot/0).

slot() ->
    Screen = screen(alone("../bin/ern shell"),
                    [{expect, "> "},
                     {send, hex("type Zebra = Zebra(width : Int, height : Int)\r")},
                     %% the echo of a declaration holds its own name, so an
                     %% input after it marks that it has run, the session
                     %% taking its inputs in order
                     {send, hex("0\r")},
                     {expect, "0 : Int"},
                     {send, hex("let z : Ze") ++ "09"},          % a type position
                     {expect, "let z : Zebra"},
                     {send, hex(" = Zebra(w") ++ "09"},          % a field position
                     {expect, "Zebra(width"},
                     {send, hex(" = 1, hei") ++ "09"},           % the other field
                     {expect, "height"},
                     {send, hex(" = 2)\r")},
                     {expect, "z : Zebra"},
                     {expect, "> "},
                     {send, "04"}],
                    {16, 70}),
    Lines = [Line || Line <- binary:split(Screen, <<"\n">>, [global]), Line =/= <<>>],
    Text = iolist_to_binary(Lines),
    %% the input the completions built ran and bound
    has(Text, <<"z : Zebra">>),
    %% a type position offered the type, not the constructor's value
    has(Text, <<"let z : Zebra = Zebra(width = 1, height = 2)">>).

%% report §11.2: the parser says when more input could finish what was
%% typed, and the shell asks it for each reading it would try
needs_more_test() ->
    ?assert(ern_shell:needs_more(<<"1 +">>)),
    ?assert(ern_shell:needs_more(<<"fn f() =">>)),
    ?assert(ern_shell:needs_more(<<"type Shape = Dot |">>)),
    %% report §3.12, §11.2: an alias's head alone is no whole input, as a
    %% type's is (§3.5)
    ?assert(ern_shell:needs_more(<<"type alias P">>)),
    ?assertNot(ern_shell:needs_more(<<"type alias P = Int">>)),
    ?assert(ern_shell:needs_more(<<"`a raw string">>)),
    ?assertNot(ern_shell:needs_more(<<"1 + 2">>)),
    ?assertNot(ern_shell:needs_more(<<"fn f() = 1">>)),
    ?assertNot(ern_shell:needs_more(<<"1 + * 2">>)),
    ?assertNot(ern_shell:needs_more(<<"\"a string">>)).

%% report §11.2's **Inputs**, §2.4: an input that begins with `use` is an
%% expression where the word ends the input or the next token can continue
%% an expression that begins with a name, which runs at once when it is
%% whole, and a `use` otherwise; `type`, `export`, `abstract` and
%% `foreign`, which are reserved, always begin a declaration, which takes
%% another line while it is unfinished, the word by itself among them; a
%% comment after the word is no token
words_read_by_position_need_more_test() ->
    [?assertNot(ern_shell:needs_more(Text))
     || Text <- [<<"use">>, <<"use + 1">>, <<"use // a comment">>, <<"use.size">>,
                 <<"use(1)">>, <<"receiving">>, <<"use Lib.Box">>, <<"type + 1">>,
                 <<"type.size">>, <<"export 1">>, <<"foreign 1">>, <<"type point = P">>]],
    [?assert(ern_shell:needs_more(Text))
     || Text <- [<<"type">>, <<"export">>, <<"abstract">>, <<"foreign">>, <<"type Point(a">>,
                 <<"type Point =">>, <<"type alias">>, <<"export type">>, <<"export fn f() =">>,
                 <<"abstract type">>, <<"foreign fn">>, <<"foreign type">>,
                 <<"type /* a */ Point(a">>, <<"use(">>]].

%% report §2.2, §11.2: an input has no page, so a `//!` in it is refused,
%% and no further line makes one the module's: an input that holds one is
%% never incomplete, where one that ends in a `///` is, since the
%% declaration it documents may follow
module_doc_comment_needs_no_more_test() ->
    [?assertNot(ern_shell:needs_more(Text))
     || Text <- [<<"//! M.">>, <<"//! M.\nfn f() =">>, <<"fn f() =\n//! M.">>,
                 <<"//! M.\nuse Lib.Box">>, <<"1 +\n//! M.">>]],
    ?assert(ern_shell:needs_more(<<"/// F.">>)).

%% report §2.2, §11.2, §11.5: a `//!` at the prompt is refused with the
%% help that says an input has none, and a `///` block, a blank line after
%% it, documents the declaration after it
module_doc_comment_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun module_doc_comment_at_the_prompt/0).

module_doc_comment_at_the_prompt() ->
    {0, Output} = line_session("//! M.\n/// Doubles.\n\nfn double(n : Int) : Int =\n"
                               "    n * 2\n:doc double\n"),
    [has(Output, Said)
     || Said <- [<<"> input 1:1:1: [detached-doc-block] a doc block documents nothing here\n">>,
                 <<"= help: an input and an example have no module doc block; a comment is"
                   " written `//`\n">>,
                 <<"Doubles.">>]].

%% report §11.2's **Inputs**, §2.4: at the prompt `use` by itself is a
%% name, unknown until a `let` binds one, and so before a token that
%% continues an expression that begins with a name; `type`, `export`,
%% `abstract` and `foreign` begin a declaration, and an input that begins
%% with one and is no declaration is refused as one, `type` before a
%% lowercase name or `export 1` among them; a `let` that binds one is
%% refused at the reserved word
words_read_by_position_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun words_read_by_position_at_the_prompt/0).

words_read_by_position_at_the_prompt() ->
    {0, Output} = line_session("use\nlet use = 1\nuse\ntype Point = Point(Int)\n"
                               "export fn f() : Int = use\nabstract type Q = Q(Int)\n"
                               "foreign type Pid\nforeign fn h() : Pid = \"erlang:self/0\"\n"
                               "type point = P\nexport 1\nforeign 1\nuse.size\n"
                               "let type = 1\ntype.size\n"),
    [has(Output, Said)
     || Said <- [<<"> input 1:1:1: [unknown-name] unknown name use\n">>, <<"> use : Int\n">>,
                 <<"> 1 : Int\n">>, <<"> type Point\n">>, <<"> f : () -> Int\n">>,
                 <<"> abstract type Q\n">>, <<"> foreign type Pid\n">>,
                 <<"> h : () -> Pid\n">>,
                 <<"> input 9:1:6: [unexpected-token] expected a type name instead of the name"
                   " `point`\n">>,
                 <<"= help: a type name begins with an uppercase letter: `Point`\n">>,
                 <<"> input 10:1:8: [unexpected-token] expected a declaration (`type`, `abstract`,"
                   " `fn`, `let`, `foreign`) instead of the integer `1`\n">>,
                 <<"> input 11:1:9: [unexpected-token] expected `type` or `fn` after `foreign`"
                   " instead of the integer `1`\n">>,
                 <<"> input 12:1:5: [unknown-field] Int has no field size\n">>,
                 <<"> input 13:1:5: [reserved-word] `type` is a reserved word, and names"
                   " nothing\n">>,
                 <<"> input 14:1:5: [unexpected-token] expected a type name instead of `.`\n">>]],
    lacks(Output, <<"cannot follow an expression">>).

%% report §11.2's **Inputs**, §11.5: `use` read as a `use` and followed by
%% `=` or `!` keeps the refusal of a `use`, with the help that token has
%% after a name; a reserved word followed by one keeps the declaration's
%% refusal alone. A regression test: the help was left out, the
%% expression's refusal that gave it not being the one reported
words_read_by_position_operator_help_test_() ->
    ern_harness:counted_test({waits, 1}, fun words_read_by_position_operator_help/0).

words_read_by_position_operator_help() ->
    {0, Output} = line_session("use = 1\nuse ! 5\nexport = 1\ntype = 1\n"),
    Assignment = <<"  | = help: there is no assignment: `let` binds a name, and equality is"
                   " written `==`\n">>,
    has(Output, <<"> input 1:1:5: [unexpected-token] expected a type name instead of `=`\n"
                  "1 | use = 1\n"
                  "  |     ^\n", Assignment/binary>>),
    has(Output, <<"> input 2:1:5: [unexpected-token] expected a type name instead of `!`\n"
                  "1 | use ! 5\n"
                  "  |     ^\n  | = help: a send is written `send(address, message)`\n">>),
    has(Output, <<"> input 3:1:8: [unexpected-token] expected a declaration (`type`, `abstract`,"
                  " `fn`, `let`, `foreign`) instead of `=`\n1 | export = 1\n  |        ^\n>">>),
    has(Output, <<"> input 4:1:6: [unexpected-token] expected a type name instead of `=`\n"
                  "1 | type = 1\n  |      ^\n>">>).

%% report §8.4, §11.2: a foreign function declared at the prompt whose
%% result holds a type variable inside a constructor, `Address(a)`,
%% compiles, its return of the input's own process faults as a program's
%% does, and the session goes on. A regression test: the link placed no
%% Never, and the session's compile stopped; and the own process passed
foreign_result_variable_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun foreign_result_variable_at_the_prompt/0).

foreign_result_variable_at_the_prompt() ->
    {0, Output} = line_session("foreign fn g() : Address(a) = \"erlang:self/0\"\n"
                               "let c : Address(String) = g()\n1 + 1\n"),
    lacks(Output, <<"the link places no">>),
    has(Output, <<"> fault: the return of foreign function erlang:self/0 does not match"
                  " Address(a): is <">>),
    has(Output, <<"> 2 : Int\n">>).

%% report §11.2: a `)`, `]` or `}` typed shows the bracket it closes, the
%% `(` of a `#(` among them, as the compiler's lexer reads the input, in
%% graphemes as the editor counts; one that closes another kind, or none,
%% or that stands in a string, a character or a comment, shows nothing
opening_test() ->
    ?assertEqual({'Some', 1}, ern_shell:opening(<<"f(x)">>)),
    ?assertEqual({'Some', 1}, ern_shell:opening(<<"#(1, [2, {3}])">>)),
    ?assertEqual({'Some', 5}, ern_shell:opening(<<"#(1, [2, {3}]">>)),
    ?assertEqual({'Some', 9}, ern_shell:opening(<<"let a = f(\n  1,\n  2)">>)),
    ?assertEqual({'Some', 2}, ern_shell:opening(<<") (x)">>)),
    ?assertEqual({'Some', 4}, ern_shell:opening(<<"\"\x{301}é\" (x)"/utf8>>)),
    ?assertEqual('None', ern_shell:opening(<<"f(x]">>)),
    ?assertEqual('None', ern_shell:opening(<<"(x))">>)),
    ?assertEqual('None', ern_shell:opening(<<"\"(\" )">>)),
    ?assertEqual('None', ern_shell:opening(<<"\"a)">>)),
    ?assertEqual('None', ern_shell:opening(<<"')'">>)),
    ?assertEqual('None', ern_shell:opening(<<"g(1) // )">>)),
    ?assertEqual('None', ern_shell:opening(<<"/* ( */ )">>)).

%% report §11.2, §2.5: a bracket in an interpolation moves nothing, the
%% `}` that closes a hole among them, and one after it shows the bracket
%% it closes outside the string
interpolation_bracket_test() ->
    ?assertEqual('None', ern_shell:opening(<<"\"a \\{x}">>)),
    ?assertEqual('None', ern_shell:opening(<<"\"(\\{x})">>)),
    ?assertEqual('None', ern_shell:opening(<<"\"(\\{x}\" )">>)),
    ?assertEqual({'Some', 1}, ern_shell:opening(<<"f(\"\\{x} (\")">>)).

%% report §11.2: the cursor stands on the `(` a typed `)` closes, and
%% then returns to the end of the line
bracket_shown_test_() ->
    ern_harness:counted_test({waits, 4}, fun bracket_shown/0).

bracket_shown() ->
    Bytes = pty(alone("../bin/ern shell"),
                [{expect, "> "},
                 {send, hex("f(x)")},
                 %% the cursor on the `(`, then back at the line's end
                 {expect, "\e[3C"},
                 {expect, "\e[6C"},
                 {send, "03"},
                 {send, "04"}]),
    %% the prompt and `f` are three columns, so the `(` is the fourth
    {Shown, _} = binary:match(Bytes, <<"> f(x)\r\e[3C">>),
    {Back, _} = binary:match(Bytes, <<"> f(x)\r\e[6C">>),
    ?assert(Shown < Back).

%% report §11.2, §6.9: a `let` at the prompt carries its annotation, so
%% a binding whose type its input cannot settle is settled by one; and
%% an input that binds a name whose type is still open is refused with
%% the annotation that would settle it, rather than entering the session
%% and breaking every input after it
open_binding_test_() ->
    ern_harness:counted_test({waits, 1}, fun open_binding/0).

open_binding() ->
    {0, Output} = line_session("fn kept(f : () -> Unit receiving m) : Address(m) = spawn(f)\n"
                               "let p = kept(fn() = receive { _ -> Unit })\n"
                               "let q : Address(Int) = spawn(fn() = receive { _ -> Unit })\n"
                               "send(q, 1)\n"
                               "kill(Process.fromAddress(q))\n"
                               "1 + 1\n"),
    %% the open binding is refused, and says what would settle it
    has(Output, <<"the type of p is not determined">>),
    has(Output, <<"annotate the binding, `let p : Address(T)">>),
    %% the annotated one is taken, and `kill` reaches it
    has(Output, <<"q : Address(Int)">>),
    %% and the session goes on, which it did not before: a scheme with a
    %% free variable used to break every input after it
    has(Output, <<"2 : Int">>),
    lacks(Output, <<"badkey">>).

%% report §6.2, §3.11, §4.6, §11.2: an input at the prompt is a definition,
%% so the mailbox type of a process it spawns that nothing fixed is Never,
%% and a send to its address is refused. A regression test, written after
%% the code; a `Peer.spawn` at the prompt is node_shell_test's
unfixed_mailbox_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun unfixed_mailbox_at_the_prompt/0).

unfixed_mailbox_at_the_prompt() ->
    {0, Output} = line_session("let p = spawn(fn() = Io.println(\"x\"))\nsend(p, 1)\n"),
    has(Output, <<"p : Address(Never)">>),
    has(Output, <<"the argument does not fit send: expected Never,"
                  " found Int">>).

%% report §11.2, §11.5: a `let` at the prompt binds as a `let` in a block
%% does, so a value that is not of its annotation's type is told so as a
%% block's `let` is. A regression test: it was told of a declared return
%% type, since the annotation was the input's result
annotated_let_test_() ->
    ern_harness:counted_test({waits, 1}, fun annotated_let/0).

annotated_let() ->
    {0, Output} = line_session("let w : Int = \"x\"\nlet n : Int = 2\nn + 1\n"),
    has(Output, <<"the value does not have the declared type:"
                  " expected Int, found String">>),
    has(Output, <<"declared Int here">>),
    lacks(Output, <<"return type">>),
    has(Output, <<"3 : Int">>).

%% report §11.2: a later input may declare a member of a type the session
%% declares, and an operator finds it; a type declared again starts with no
%% members. Written with the change, and it does not cover an abstract type,
%% whose constructor stays its own input's (§4.4)
later_member_test_() ->
    ern_harness:counted_test({waits, 1}, fun later_member/0).

later_member() ->
    {0, Output} = line_session("type Coin = Coin(Int)\n"
                               "fn Coin.+(Coin(a), Coin(b)) = Coin(a + b)\n"
                               "Coin(1) + Coin(2)\n"
                               "fn Coin.compare(Coin(a), Coin(b)) = compare(a, b)\n"
                               "Coin(1) < Coin(2)\n"
                               "compare(Coin(3), Coin(2))\n"
                               "type Coin = Coin(Float)\n"
                               "Coin(1.0) + Coin(2.0)\n"),
    has(Output, <<"Coin(3) : Coin">>),
    has(Output, <<"true : Bool">>),
    has(Output, <<"Greater : Ordering">>),
    has(Output, <<"`+` is not defined on Coin">>),
    lacks(Output, <<"not a type declared">>).

%% report §11.2: the terminal is the shell's, so an input that reads a
%% line faults with the cause §11.2 gives and the shell goes on. A
%% regression test: in line mode the input took the shell's next line, and
%% at a terminal it ended the program, shell and all
input_reads_line_test_() ->
    ern_harness:counted_test({waits, 5}, fun input_reads_line/0).

input_reads_line() ->
    {0, Output} = line_session("Io.readLine()\n1 + 1\n"),
    has(Output, <<"the shell holds the terminal; run the program with"
                  " ern run to give it the keyboard">>),
    has(Output, <<"2 : Int">>),
    lacks(Output, <<"Some(\"1 + 1\")">>),
    Screen = pty(alone("../bin/ern shell"),
                 [{expect, "> "},
                  {send, hex("Io.readLine()\r")},
                  {expect, "shell holds the terminal"},
                  {send, hex("1 + 1\r")},
                  {expect, "2 : Int"},
                  {send, "04"}]),
    has(Screen, <<"2 : Int">>),
    lacks(Screen, <<"already read as">>).

%% report §6.6, §11.2: an input whose value holds a reply is printed, and a
%% `let` of one binds, as any other input. A regression test written after
%% the code: the shell refused both while a reply was an obligation; it does
%% not cover a reply that reaches the prompt unanswered
reply_input_test_() ->
    ern_harness:counted_test({waits, 1}, fun reply_input/0).

reply_input() ->
    Take = "receive { Get(reply = r) -> Get(reply = r) | Stop -> Stop | after 0 -> Stop }",
    {0, Output} = line_session(["type Req = Get(reply : Reply(Int)) | Stop\n",
                                Take, "\n",
                                "let x = ", Take, "\n",
                                "1 + 1\n"]),
    has(Output, <<"Stop : Req">>),
    has(Output, <<"x : Req">>),
    has(Output, <<"2 : Int">>).

%% report §11.2, §5.4: a `let` at the prompt is a block `let`, so its
%% pattern binds each name it holds, in the order written, `let _ = e`
%% binds none, and a refutable pattern is refused as in a block. A
%% regression test: the prompt took a name alone, as a top-level `let` does
pattern_let_test_() ->
    ern_harness:counted_test({waits, 1}, fun pattern_let/0).

pattern_let() ->
    {0, Output} = line_session("let #(a, b) = #(1, \"two\")\n"
                               "a + 1\n"
                               "type P = P(name : String, age : Int)\n"
                               "let P(name = n, age = g) as p = P(name = \"Ada\", age = 36)\n"
                               "g\n"
                               "let _ = 5\n"
                               "let Some(y) = Some(1)\n"
                               "let #(e, f) = #([], [])\n"),
    has(Output, <<"> a : Int\nb : String\n> 2 : Int\n">>),
    has(Output, <<"n : String\ng : Int\np : P\n> 36 : Int\n">>),
    %% `let _ = 5` prints nothing and binds nothing
    has(Output, <<"36 : Int\n> > ">>),
    has(Output, <<"a `let` pattern must be irrefutable">>),
    has(Output, <<"the types of e, f are not determined">>).

%% report §11.2 *Inputs*, Appendix E.17, E.21, G.1, G.7: where a later
%% input or `:forget` ends the process of an input that bound a name, the
%% session says each listener, socket, running program, open file, table
%% and process started to end with it that the process owned, by its site
%% alone, with the names the input bound: a listener another name still
%% holds ends as its input's name is bound again, a table at `:forget`, and
%% at `:forget *` the process `Proxy.start` started, a table, a running
%% program, a socket and its listener, and an open file; a name still in
%% scope keeps its input's process. Written with the code (the log's *The
%% Input's Process*), the open file's with the code; it does not cover the
%% shell at a terminal, which says a line as line mode does, nor a
%% session's end, which says nothing of what ends
owned_said_test_() ->
    ern_harness:counted_test({waits, 1}, fun owned_said/0).

owned_said() ->
    {0, Output} =
        line_session(":load Ets\n:load Proxy\n"
                     "let l <- Tcp.listen(\"127.0.0.1\", 0)\n"
                     "let l2 = l\n"
                     "let l = 5\n"
                     "let t : Ets.Table(Int, Int) = Ets.new()\n"
                     ":forget t\n"
                     "let s : Peer.Service(Int) = Peer.service(\"x\")\n"
                     "let #(a, b) : #(Ets.Table(Int, Int), Address(Int)) =\n"
                     "    #(Ets.new(), Proxy.start(s, 100))\n"
                     "let a = 1\n"
                     "Io.println(\"a rebound\")\n"
                     "let p <- Os.start(Os.command(\"cat\", []))\n"
                     "let l3 <- Tcp.listen(\"127.0.0.1\", 0)\n"
                     "let #(c, d) <- Either.map(Either.andThen(Tcp.port(l3), fn(port) ="
                     " Tcp.connect(\"127.0.0.1\", port, 1000)), fn(c) = #(1, c))\n"
                     "let f <- Fs.open(Path(\"/proc/cpuinfo\"), 1000)\n"
                     ":forget *\n"),
    has(Output, <<"> l : Int\nTcp.listen ended with l\n"
                  "> t : Ets.Table(Int, Int)\n"
                  "> Ets.new ended with t\n">>),
    has(Output, <<"> a : Int\n> a rebound\n">>),
    %% each line as said, without the prompt line mode writes before it, and
    %% the proxy's site without its line
    Ended = lists:sort([re:replace(Line, "^> |(?<=Proxy\\.start):[0-9]+", "",
                                   [global, {return, binary}])
                        || Line <- binary:split(Output, <<"\n">>, [global]),
                           binary:match(Line, <<" ended with ">>) =/= nomatch]),
    ?assertEqual(lists:sort([<<"Tcp.listen ended with l">>,
                             <<"Ets.new ended with t">>,
                             <<"Proxy.start ended with a, b">>,
                             <<"Ets.new ended with a, b">>,
                             <<"Os.start ended with p">>,
                             <<"Tcp.listen ended with l3">>,
                             <<"Tcp.connect ended with c, d">>,
                             <<"Fs.open ended with f">>]),
                 Ended).

%% report §11.2 *Inputs*, §5.5: a `let` with `<-` at the prompt takes its
%% value apart as in a block, the session standing for the block's rest: a
%% `Some` or a `Right` binds what it holds, a tuple pattern each of its
%% names and `_` none; a `None` or a `Left` binds no name, an earlier
%% binding of the name unchanged, and is shown as an expression's value
%% with its type and bound to `it` at the whole `Option` or `Either`
%% type, but where the input does not settle that type, which leaves `it`
%% as it was, as an expression's does.
%% A value of another type is refused with the checker's own error, a
%% refutable pattern as a block refuses it, and a binding whose type the
%% input does not settle as a `let`'s is, with the annotation's help
%% written with `<-`.
%%
%% A regression test written after the code, and `it` after a `Left`
%% (the log's *The Input's Process*); it does not cover the shell at a
%% terminal, which shows a result as line mode does, nor a `Left` that a
%% spawn on a peer answers, which the tour's chapter 2 meets only as a
%% `Right`
arrow_let_test_() ->
    ern_harness:counted_test({waits, 1}, fun arrow_let/0).

arrow_let() ->
    {0, Output} = line_session("let x <- Some(1)\n"
                               "x + 1\n"
                               "let y <- Right(\"two\")\n"
                               "y\n"
                               "42\n"
                               "let z : Int <- None\n"
                               "it\n"
                               "let x : Int <- Left(\"no\")\n"
                               "it\n"
                               "x\n"
                               "let k : Int <- Left([])\n"
                               "it\n"
                               "let #(a, b) <- Some(#(1, \"b\"))\n"
                               "b\n"
                               "let _ <- Some(3)\n"
                               "let q <- 5\n"
                               "let Some(s) <- Some(Some(1))\n"
                               "let r <- Some([])\n"
                               "let p <- Some(self())\n"
                               "let w <- Some(spawn(fn() = Clock.sleep(1)))\n"
                               "z\n"),
    has(Output, <<"> x : Int\n> 2 : Int\n">>),
    has(Output, <<"> y : String\n> \"two\" : String\n">>),
    %% no name bound on None or Left, which `it` names, and x stays 1
    has(Output, <<"> 42 : Int\n> None : Option(Int)\n"
                  "> None : Option(Int)\n">>),
    has(Output, <<"> Left(\"no\") : Either(String, Int)\n"
                  "> Left(\"no\") : Either(String, Int)\n"
                  "> 1 : Int\n">>),
    %% a `Left` whose type the input does not settle leaves `it`
    has(Output, <<"> Left([]) : Either(List(a), Int)\n"
                  "`it` is unchanged: this input did not"
                  " determine the type of its value\n"
                  "> 1 : Int\n">>),
    has(Output, <<"> a : Int\nb : String\n> \"b\" : String\n">>),
    %% `let _ <- Some(3)` binds none and prints nothing
    has(Output, <<"\"b\" : String\n> > ">>),
    has(Output, <<"`<-` needs an Either or an Option, not Int">>),
    has(Output, <<"a `let` pattern must be irrefutable">>),
    has(Output, <<"the type of r is not determined by this input;"
                  " it is List(a)">>),
    has(Output, <<"annotate the binding,"
                  " `let p : Address(T) <- ...`">>),
    %% report §6.2: a spawned function's mailbox type that nothing fixed is
    %% `Never`, as a `let` with `=` gives it; changed with the fix, where it
    %% was refused as not settled
    has(Output, <<"> w : Address(Never)\n">>),
    has(Output, <<"unknown name z">>).

%% report §11.2, §3.9, §4.6, §8.6: a `let` at the prompt is a block `let`, so
%% a lambda it binds is generalized, its effect variable with it, and runs,
%% and a sleep and a timed receive are no deadlock in line mode, first input
%% or not; a lambda that sleeps receives nothing. A declared name
%% prints its own scheme after inputs whose type state numbers other
%% variables alike. A regression test for three defects: the effect
%% variable entered the session unbound and crashed the next input's check,
%% the first input's timed wait was a deadlock, and the scheme printed
%% through the later input's substitution
effect_variable_test_() ->
    ern_harness:counted_test({waits, 1}, fun effect_variable/0).

effect_variable() ->
    %% The first input sleeps through a look for a deadlock, which nothing
    %% the session shows can tell has come: the reaper looks 100 ms after
    %% its last message (ern_rt's LOOK_SOON), and 300 ms is three of those
    %% waits, so that a look comes while the input sleeps under the full
    %% run's load too.
    {0, Output} = line_session("{ Clock.sleep(300); 5 }\n"
                               "let h = fn() = receive {"
                               " _ -> Io.println(\"y\") | after 1 -> Io.println(\"x\") }\n"
                               "h()\n"
                               "let w = fn() = { Clock.sleep(1); Io.println(\"w\") }\n"
                               "w()\n"
                               "let f = fn(x : Int) = x + 1\n"
                               "f(2)\n"
                               "fn g() : Int receiving e = receive { _ -> 4 | after 5 -> 5 }\n"
                               ":type g\n"),
    has(Output, <<"> 5 : Int\n">>),
    has(Output, <<"> h : () -> Unit receiving e+\n> x\n">>),
    has(Output, <<"> w : () -> Unit\n> w\n">>),
    has(Output, <<"> f : (Int) -> Int\n> 3 : Int\n">>),
    has(Output, <<"> g : () -> Int receiving e+\n"
                  "> g : () -> Int receiving e+\n">>).

%% report §11.2, §11.5: an input whose binding's type it does not settle is
%% refused at the whole binding, and an address with its annotation, and
%% with the mailbox its spawned function may declare where the binding's
%% right side is a spawn. A regression test: column 1 alone was underlined,
%% and the help showed a list
unsettled_binding_test_() ->
    ern_harness:counted_test({waits, 1}, fun unsettled_binding/0).

unsettled_binding() ->
    {0, Output} = line_session("fn kept(f : () -> Unit receiving m) : Address(m) = spawn(f)\n"
                               "let p = kept(fn() : Unit = Unit)\n"
                               "let q = spawn(fn() = receive { Some(_) -> Unit })\n"),
    [has(Output, Text)
     || Text <- [<<"  | ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^\n">>,
                 <<"annotate the binding, `let p : Address(T) = ...`\n">>,
                 <<"annotate the binding, `let q : Address(T) = ...`, or give the spawned"
                   " function its mailbox type, `fn() : Unit receiving T = ...`">>]].

%% report §4.6, §11.2: a lambda bound by `let` at the prompt is generalized
%% as in a block, its restrictions with it, and another value bound by `let`
%% is not, so an open variable in its type is refused. A regression test of
%% the rule, before which the shell refused the lambda as undetermined
lambda_let_test_() ->
    ern_harness:counted_test({waits, 1}, fun lambda_let/0).

lambda_let() ->
    {0, Output} = line_session("let id = fn(x) = x\n"
                               "#(id(1), id(\"a\"))\n"
                               "let same = fn(a, b) = a == b\n"
                               "same(1, 1)\n"
                               "same(fn() = 1, fn() = 2)\n"
                               "let xs = []\n"),
    [has(Output, Text)
     || Text <- [<<"> id : (a) -> a\n> #(1, \"a\") : #(Int, String)\n">>,
                 <<"> same : (a=, a=) -> Bool\n> true : Bool\n">>,
                 <<"does not support equality">>,
                 <<"the type of xs is not determined by this input; it is List(a)">>]].

%% report §11.2: a file without an entry point is loaded by the shell and
%% nothing is spawned, so a library module is put in scope to be tried. A
%% regression test: the shell refused a module without `main`
library_file_test_() ->
    ern_harness:counted_test({waits, 2}, fun library_file/0).

library_file() ->
    Dir = ern_helpers:tmp("ern_lib_"),
    ok = file:write_file(filename:join(Dir, "twice.ern"), "export fn of(n : Int) : Int = 2 * n\n"),
    {0, _} = ern_pty:sh(
        "../bin/ern build --source-root " ++ Dir ++ " --build-root " ++ Dir ++ " "
        ++ filename:join(Dir, "twice.ern")),
    {0, Output} = line_session(Dir, " " ++ filename:join(Dir, "twice.erc"), "Twice.of(21)\n"),
    has(Output, <<"42 : Int">>).

%% report §11.2, Appendix E.23: in the shell Os.arguments is the empty list,
%% and Os.exit faults the input that calls it, and a process an input
%% started through one it started, and ends neither the input after it nor
%% the shell; its environment is the host's. A regression test, written
%% after the code, the started process's later (the log's *The Library's
%% Lines*); the shell's own processes ending the shell by Os.exit are
%% ern_nodes_tests' attached shell's ends, attach_refused and
%% attached_shell_ends among them.
shell_os_test_() ->
    ern_harness:counted_test({waits, 1}, fun shell_os/0).

shell_os() ->
    Dir = ern_helpers:tmp("ern_os_"),
    ok = file:write_file(filename:join(Dir, "in"),
                         "Os.arguments\nOs.exit(2)\n"
                         "let _ = spawn(fn() = { let _ = spawn(fn() = Os.exit(4)); Unit })\n"
                         "Os.getEnv(\"ERN_SEEN\")\n"),
    {0, Output} = ern_pty:sh(
        "HOME=" ++ Dir ++ " ERN_SEEN=yes ../bin/ern shell < "
        ++ filename:join(Dir, "in")),
    has(Output, <<"[] : List(String)">>),
    has(Output, <<"fault: exited with status 2">>),
    has(Output, <<"faulted: exited with status 4">>),
    has(Output, <<"Some(\"yes\") : Option(String)">>).

%% report §11.2, §8.1: a `main` that is not an entry point leaves the file
%% without one, so it is loaded and nothing is spawned; `--main` naming it
%% is refused. Written with the change: the shell spawned any exported
%% `main` that takes no arguments. A `let main` is not covered here, as
%% ern_cli_tests covers its refusal.
non_entry_main_test_() ->
    ern_harness:counted_test({waits, 3}, fun non_entry_main/0).

non_entry_main() ->
    Dir = ern_helpers:tmp("ern_main_"),
    ok = file:write_file(filename:join(Dir, "main.ern"),
                         "export fn main() : Int = { Io.println(\"spawned\"); 3 }\n"),
    {0, _} = ern_pty:sh(
        "../bin/ern build --source-root " ++ Dir ++ " --build-root " ++ Dir ++ " "
        ++ filename:join(Dir, "main.ern")),
    Erc = filename:join(Dir, "main.erc"),
    {0, Output} = line_session(Dir, " " ++ Erc, "1 + 1\n"),
    has(Output, <<"2 : Int">>),
    lacks(Output, <<"spawned">>),
    {1, Refused} = line_session(Dir, " --main main " ++ Erc, "1 + 1\n"),
    has(Refused, <<"Main.main is not an entry point: its type is"
                   " () -> Int">>).

%% report §11.2: a holder of what an input bound is freed once nothing
%% reads it, and kept while a declared function reads it; the names it
%% held go on meaning what they meant. A regression test for the holders
%% of `it`, which the session kept for ever; the memory it saves is
%% measured by hand (the log's *The Closing of Step 10*), not here
holders_freed_test_() ->
    ern_harness:counted_test({waits, 1}, fun holders_freed/0).

holders_freed() ->
    {0, Output} = line_session(["40 + 2\n", "fn f() : Int = it + 1\n", "let x = 7\n",
                                [[integer_to_list(Index), "\n"] || Index <- lists:seq(1, 30)],
                                "f()\n", "x\n", "it\n"]),
    has(Output, <<"> 43 : Int\n> 7 : Int\n> 7 : Int">>).

%% report §11.2, §6.10: a reload brings a version of a module as a unit of
%% its own and unloads nothing, so a process of a previous version runs on
%% through two further reloads of its module, reachable through the
%% addresses of its version, and nothing faults; `:processes` tells the
%% three versions' processes apart, a site of a reload's version carrying
%% its number. A regression test: the second reload once ended the first
%% version's process with `its code was unloaded`; and the sites, written
%% after the fix (the log's *MVP 3.1 Read*): the three shared one site
reload_keeps_previous_versions_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_keeps_previous_versions/0).

reload_keeps_previous_versions() ->
    Dir = ern_helpers:tmp("ern_reload_versions_"),
    Counter = fun(Start) ->
                  ["export type Msg = Get(reply : Reply(Int))\n",
                   "fn serve(n : Int) : Unit receiving Msg =\n",
                   "    receive { Get(reply = r) -> { answer(r, n); serve(n) } }\n",
                   "export let service : Address(Msg) =\n",
                   "    spawn(fn() : Unit receiving Msg = serve(", integer_to_list(Start), "))\n"]
              end,
    ok = file:write_file(filename:join(Dir, "counter.ern"), Counter(1)),
    Get = fun(Address) -> ["Address.callForever(", Address, ", fn(r) = Counter.Get(reply = r))\n"]
          end,
    {0, Output} =
        source_root_session(Dir, [":load Counter\n", "let first = Counter.service\n",
                                  write_source(Dir, "counter.ern", Counter(2)), ":reload\n",
                                  write_source(Dir, "counter.ern", Counter(3)), ":reload\n",
                                  Get("first"), Get("Counter.service"), ":processes\n",
                                  ":faults\n"]),
    has(Output, <<"> 1 : Int\n> 3 : Int\n">>),
    listed(Output, <<"Counter$2.service:5 receiving\n"
                     "Counter$3.service:5 receiving\n"
                     "Counter.service:5 receiving\n">>),
    has(Output, <<"no process has faulted">>),
    lacks(Output, <<"previous version is">>).

%% Appendix E.28, report §11.2: after a reload whose fix in a loop's callee
%% gives the loop a hash of its own, Code.running of the loop at the prompt
%% finds a process of the previous version, its message type standing,
%% and after a reload that changes the message type it finds none. A
%% regression test, written after the code; it does not cover a reload at
%% an attached prompt, which compiles the version as this one does
reload_running_by_name_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_running_by_name/0).

reload_running_by_name() ->
    Dir = ern_helpers:tmp("ern_reload_running_"),
    Counter = fun(Type, Step, Reset) ->
                  ["export type Msg = Get(Reply(Int))", Type, "\n\n"
                   "fn step(n : Int) : Int = n + ", Step, "\n\n"
                   "export fn count(n : Int) : Unit receiving Msg =\n"
                   "    receive {\n"
                   "        Get(reply) -> {\n"
                   "            answer(reply, n);\n"
                   "            count(step(n))\n"
                   "        }\n", Reset,
                   "    }\n"]
              end,
    ok = file:write_file(filename:join(Dir, "counter.ern"), Counter("", "1", "")),
    Running = "List.size(Code.running(Counter.count))\n",
    {0, Output} =
        source_root_session(Dir,
                            [":load Counter\n", "let first = spawn(fn() = Counter.count(0))\n",
                             "Address.call(first, Counter.Get, 1000)\n",
                             write_source(Dir, "counter.ern", Counter("", "2", "")), ":reload\n",
                             Running,
                             write_source(Dir, "counter.ern",
                                          Counter(" | Reset", "2", "      | Reset -> count(0)\n")),
                             ":reload\n", Running]),
    has(Output, <<"> Some(0) : Option(Int)\n">>),
    ?assertEqual([1, 0], answers(Output, 1)).

%% report §11.2, §6.10: a reload reaches the session's declarations as it
%% reaches a dependent module: a function declared at the prompt that calls
%% a changed function is compiled again as a new version of its input, and
%% so is one that calls it in turn, and the prompt uses the new versions,
%% while a process spawned before the reload runs the version it was
%% spawned with; a shadowed declaration is not compiled again; one the new
%% version breaks is reported with its diagnostic, which names its input,
%% and goes from scope, and the reload goes on. A regression test, written
%% after the fix (the log's *MVP 3.1 Read*): the session's declarations kept calling the
%% previous version, and the reload said nothing of them
reload_reaches_session_declarations_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_reaches_session_declarations/0).

reload_reaches_session_declarations() ->
    Dir = ern_helpers:tmp("ern_reload_declarations_"),
    ok = filelib:ensure_path(filename:join(Dir, "net")),
    Shape = fun(Answer, Gone) ->
                ["export fn answer() : Int = ", integer_to_list(Answer), "\n",
                 ["export fn gone() : Int = 0\n" || Gone]]
            end,
    ok = file:write_file(filename:join([Dir, "net", "shape.ern"]), Shape(1, true)),
    {0, Output} =
        source_root_session(Dir,
                            [":load Net.Shape\n",
                             "fn viaFn() : Int = Net.Shape.answer()\n",
                             "fn shadowed() : Int = Net.Shape.answer()\n",
                             "fn shadowed() : Int = 7\n",
                             "fn broken() : Int = Net.Shape.gone()\n",
                             "type Msg = Ask(reply : Reply(Int))\n",
                             "fn loop() : Unit receiving Msg =\n",
                             "    receive { Ask(reply = r) -> { answer(r, viaFn()); loop() } }\n",
                             "let p : Address(Msg) = spawn(loop)\n",
                             "viaFn()\n",
                             write_source(Dir, "net/shape.ern", Shape(2, false)),
                             ":reload\n",
                             "viaFn()\n",
                             "Address.callForever(p, fn(r) = Ask(reply = r))\n",
                             "shadowed()\n",
                             "broken()\n"]),
    has(Output, <<"> 1 : Int\n">>),
    has(Output, <<"> Net.Shape, compiled again\n"
                  "input 2, compiled again\n">>),
    ?assertMatch({match, _}, re:run(Output, "input 5:1:[0-9]+: [^\n]*gone")),
    has(Output, <<"broken went: input 5 no longer compiles\n"
                  "input 7, compiled again\n">>),
    lacks(Output, <<"input 3, compiled again">>),
    lacks(Output, <<"input 4, compiled again">>),
    %% the new versions at the prompt, the process on its own, and the
    %% shadowing declaration as it was
    has(Output, <<"> 2 : Int\n> 1 : Int\n> 7 : Int\n">>),
    ?assertMatch({match, _}, re:run(Output, "input 15:1:1: [^\n]*broken")).

%% report §11.2, §2.5: a declaring input compiled again by a reload reads
%% the session's names as they stood at it, a name it writes only in a
%% hole among them, so a later declaration of that name changes nothing
%% the input meant
reload_reads_names_in_holes_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_reads_names_in_holes/0).

reload_reads_names_in_holes() ->
    Dir = ern_helpers:tmp("ern_reload_holes_"),
    Shape = fun(Answer) -> ["export fn answer() : Int = ", integer_to_list(Answer), "\n"] end,
    ok = file:write_file(filename:join(Dir, "shape.ern"), Shape(1)),
    {0, Output} =
        source_root_session(Dir,
                            [":load Shape\n",
                             "let label = \"count\"\n",
                             "fn told() : String =\n",
                             "    { let n = Shape.answer(); \"\\{label} \\{n}\" }\n",
                             "let label = 5\n",
                             write_source(Dir, "shape.ern", Shape(2)),
                             ":reload\n",
                             "told()\n"]),
    has(Output, <<"input 3, compiled again\n">>),
    has(Output, <<"> \"count 2\" : String\n">>).

%% report §11.2, §6.9, §8.6: a spawn site of a reload's version carries the
%% version's number, as its unit is named, so that `:processes` and the
%% end's lines tell two versions' processes apart; the first version's
%% site is the module's. A regression test, written after the fix
%% (the log's *MVP 3.1 Read*): the two shared one site. Each version's
%% service is called before the end, since a spawned process subscribes
%% after its spawn returns and the end counts the subscribers it finds
%% (under load the second was once found not yet subscribed).
reload_version_sites_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_version_sites/0).

reload_version_sites() ->
    Dir = ern_helpers:tmp("ern_reload_sites_"),
    Counter = fun(Start) ->
                  ["export type Msg = Get(reply : Reply(Int)) | Terminating(Reply(Unit))\n",
                   "fn serve(n : Int) : Unit receiving Msg =\n",
                   "    receive { Get(reply = r) -> { answer(r, n); serve(n) }",
                   " | Terminating(reply) -> answer(reply, Unit) }\n",
                   "export let service : Address(Msg) =\n",
                   "    spawn(fn() : Unit receiving Msg = {"
                   " Os.subscribeTermination(Terminating); serve(",
                   integer_to_list(Start), ") })\n"]
              end,
    ok = file:write_file(filename:join(Dir, "counter.ern"), Counter(1)),
    Asked = "Address.call(Counter.service, fn(reply) = Counter.Get(=reply), 1000)\n",
    {0, Output} = source_root_session(Dir, [":load Counter\n", Asked,
                                            write_source(Dir, "counter.ern", Counter(2)),
                                            ":reload\n:processes\n", Asked, ":quit\n"]),
    listed(Output, <<"> Counter$2.service:5 receiving\n"
                     "Counter.service:5 receiving\n">>),
    [has(Output, Line)
     || Line <- [<<"the end waits for 2 subscribers: Counter.service:5,"
                   " Counter$2.service:5\n">>,
                 <<"the subscriber Counter.service:5 answered\n">>,
                 <<"the subscriber Counter$2.service:5 answered\n">>]].

%% Report §11.2, Appendix E.21: that the listing `:processes` wrote in Output
%% holds Lines, in their order, Count times or at least once, the age and the
%% memory taken off each line (listing/1). A process Lines lists `receiving`
%% or `calling`, with what follows `calling`, may be listed `running`, as the
%% host says of a process that waits while it works in it, which it does when
%% the session has let an input's code go. A failure carries Output whole, as
%% printed/2's does.
listed(Output, Lines) ->
    listed(Output, Lines, any).

listed(Output, Lines, Count) ->
    Waits = re:replace(Lines, <<" (receiving|calling[^\n]*)\n">>,
                       fun(_, [Activity]) ->
                           [<<"\\E (?:\\Q">>, Activity, <<"\\E|running)\n\\Q">>]
                       end,
                       [global, {return, binary}]),
    case re:run(listing(Output), <<"\\Q", Waits/binary, "\\E">>, [global]) of
        {match, Matches} when Count =:= any; length(Matches) =:= Count -> ok;
        _ -> erlang:error({not_listed, Lines, Count, Output})
    end.

%% The session's Output with the age of a wait and the memory taken off each
%% line `:processes` wrote, counts that differ from run to run (report
%% §11.2).
listing(Output) ->
    re:replace(Output, "( for [0-9]+ s)?, [0-9]+ bytes\n", "\n", [global, {return, binary}]).

%% report §11.2, §8.7: a type in the session is its hash, so a binding made
%% before a reload that changed `Counter.Msg` keeps the type it was checked
%% under, the previous version's, which prints as `Counter$1.Msg`: the
%% reload names the bindings it so leaves, a message of the new version to
%% an address of the previous one is a type error whose help says which is
%% the previous version's, and one of its own version, made by a function
%% of that version, is taken.
%%
%% A session type over the changed type is compiled again over the new
%% version, a binding of it made before being of its previous version, a
%% binding of another type stays as it was, a binding made again is of the
%% current version, and a reload that changes no type leaves the binding's
%% type alone.
%%
%% A regression test: the reload once forgot every such binding, and
%% before that `send(c, Counter.Reset)` to an address of the previous
%% version was accepted, and `Reset` sat in the old process's mailbox
%% unmatched; the session type's new version written after the fix
%% (the log's *MVP 3.1 Read*), where it stayed over the previous version
%% and refused the new version's address
reload_keeps_the_type_checked_under_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_keeps_the_type_checked_under/0).

reload_keeps_the_type_checked_under() ->
    Dir = ern_helpers:tmp("ern_reload_types_"),
    Counter = fun(Reset, Start) ->
                  ["export type Msg = Inc(Int) | Get(reply : Reply(Int))",
                   [" | Reset" || Reset], "\n",
                   "fn serve(n : Int) : Unit receiving Msg =\n",
                   "    receive {\n",
                   "        Inc(by) -> serve(n + by)\n",
                   "      | Get(reply = r) -> { answer(r, n); serve(n) }\n",
                   ["      | Reset -> serve(0)\n" || Reset],
                   "    }\n",
                   "export let service : Address(Msg) =\n",
                   "    spawn(fn() : Unit receiving Msg = serve(", integer_to_list(Start), "))\n"]
              end,
    ok = file:write_file(filename:join(Dir, "counter.ern"), Counter(false, 1)),
    {0, Output} = source_root_session(Dir, [":load Counter\n",
                                            "let c = Counter.service\n",
                                            "let inc = Counter.Inc\n",
                                            "let get = fn(r) = Counter.Get(reply = r)\n",
                                            "type Box = Box(Address(Counter.Msg))\n",
                                            "let b = Box(c)\n",
                                            "let n = 1\n",
                                            write_source(Dir, "counter.ern", Counter(true, 1)),
                                            ":reload\n",
                                            ":bindings\n",
                                            "send(c, Counter.Reset)\n",
                                            "send(c, inc(5))\n",
                                            "Address.callForever(c, get)\n",
                                            "Box(Counter.service)\n",
                                            "let z : Address(Counter.Msg) = c\n",
                                            "n\n",
                                            "let c = Counter.service\n",
                                            "{ send(c, Counter.Reset); 2 + 2 }\n",
                                            write_source(Dir, "counter.ern", Counter(true, 2)),
                                            ":reload\n",
                                            "{ send(c, Counter.Reset); 2 + 2 }\n"]),
    has(Output, <<"Counter, compiled again\ninput 5, compiled again\n"
                  "Box changed: the binding b is of its previous version, $Input5$1.Box\n"
                  "Counter.Msg changed: the bindings c, get and inc are"
                  " of its previous version, Counter$1.Msg\n">>),
    has(Output, <<"c : Address(Counter$1.Msg)\n">>),
    has(Output, <<"inc : (Int) -> Counter$1.Msg\n">>),
    has(Output, <<"n : Int\n">>),
    has(Output, <<"expected Counter$1.Msg, found Counter.Msg">>),
    has(Output, <<"b : $Input5$1.Box\n">>),
    ?assertMatch({match, _}, re:run(Output, "> Box\\(<address\\.[0-9]+>\\) : Box\n")),
    Help = <<"Counter$1.Msg is of a previous version of Counter, which a reload replaced">>,
    ?assertEqual(2, length(binary:matches(Output, Help))),
    %% after the help the checker gave, where it gave one
    has(Output, <<"= help: the types differ at Counter.Msg and Counter$1.Msg; ", Help/binary>>),
    has(Output, <<"> > 6 : Int\n">>),
    has(Output, <<"> 1 : Int">>),
    ?assertEqual(2, length(binary:matches(Output, <<"4 : Int">>))),
    ?assertEqual(2, length(binary:matches(Output, <<"changed: the binding">>))).

%% report §11.2: the help that names a previous version's type names the
%% type the diagnostic names, whole: with `M` and `Msg` both changed, an
%% error about `C$1.Msg` names `C$1.Msg` and not `C$1.M`. A regression test,
%% written after the fix: the help found the type by a part of its name
previous_type_named_whole_test_() ->
    ern_harness:counted_test({waits, 1}, fun previous_type_named_whole/0).

previous_type_named_whole() ->
    Dir = ern_helpers:tmp("ern_previous_whole_"),
    Types = fun(MoreM, MoreMsg) ->
                    ["export type M = M(Int)", MoreM, "\n\nexport type Msg = Msg(Int)", MoreMsg,
                     "\n"]
            end,
    ok = file:write_file(filename:join(Dir, "c.ern"), Types("", "")),
    {0, Output} = source_root_session(Dir, [":load C\nlet x = C.Msg(1)\nlet y = C.M(1)\n",
                                            write_source(Dir, "c.ern", Types(" | N", " | Nm")),
                                            ":reload\nlet z : C.Msg = x\n"]),
    has(Output, <<"expected C.Msg, found C$1.Msg">>),
    has(Output, <<"C$1.Msg is of a previous version of C, which a"
                  " reload replaced">>),
    lacks(Output, <<"C$1.M is of">>).

%% report §11.5, §11.2: a field and a derived compare of a previous
%% version's private type are refused as private, the type's and the
%% member's as the current version's are, with §11.2's help instead of
%% the help that exports it, which no source declares. A regression test:
%% the help named `export type Msg` in Epx$1, and the compare was refused
%% as `Epx$1.Msg has no compare`
previous_private_type_test_() ->
    ern_harness:counted_test({waits, 1}, fun previous_private_type/0).

previous_private_type() ->
    Dir = ern_helpers:tmp("ern_previous_private_"),
    Epx = fun(More) ->
                  ["type Msg = Add(amount : Int)", More, " derives compare\n\n"
                   "export fn arm() : Unit receiving Msg =\n    send(self(), Add(amount = 1))\n"]
          end,
    ok = file:write_file(filename:join(Dir, "epx.ern"), Epx("")),
    {0, Output} =
        source_root_session(Dir, [":load Epx\n",
                                  "let message = { Epx.arm(); receive { message -> message } }\n",
                                  write_source(Dir, "epx.ern", Epx(" | Reset")),
                                  ":reload\nmessage.amount\nmessage < message\n"]),
    Help = <<"  | = help: Epx$1.Msg is of a previous version of Epx, which a reload replaced\n">>,
    has(Output, <<"Epx$1.Msg is a type Epx$1 keeps private, and its fields are its module's"
                  " alone\n1 | message.amount\n  |         ^^^^^^\n", Help/binary>>),
    has(Output, <<"Epx$1.Msg.compare is a member Epx$1 keeps private\n1 | message < message\n"
                  "  | ^^^^^^^^^^^^^^^^^\n", Help/binary>>).

%% report §11.2: a reload that changes a type names the bindings of its
%% previous version under `changed`, and one that no longer declares a type
%% names them under `went`. A regression test, written after the fix: a
%% type that went was said to have changed
previous_type_went_test_() ->
    ern_harness:counted_test({waits, 1}, fun previous_type_went/0).

previous_type_went() ->
    Dir = ern_helpers:tmp("ern_previous_went_"),
    ok = file:write_file(filename:join(Dir, "shape.ern"),
                         "export type Vec = Vec(x : Int)\n\nexport type Gone = Gone(Int)\n"),
    {0, Output} =
        source_root_session(Dir, [":load Shape\nlet v = Shape.Vec(x = 1)\n"
                                  "let g = Shape.Gone(7)\n",
                                  write_source(Dir, "shape.ern",
                                               "export type Vec = Vec(x : Int, y : Int)\n"),
                                  ":reload\n"]),
    has(Output, <<"Shape.Gone went: the binding g is of its previous"
                  " version, Shape$1.Gone\n">>),
    has(Output, <<"Shape.Vec changed: the binding v is of its"
                  " previous version, Shape$1.Vec\n">>).

%% report §11.2, §8.7: a previous version's type whose hash a later reload
%% declares again is the current version's again wherever the session held
%% it. The first version, a second that adds a constructor, and the first's
%% text again: after the second reload a binding made under the first is
%% refused a message of the current version, with the help that names the
%% previous version; after the third it is of `Counter.Msg` again, the
%% message is taken by the first version's process, which reads it as its
%% own, and nothing names `Counter$1` or says a reload replaced it; a
%% binding made under the second is now of the second version's type,
%% `Counter$2.Msg`. A regression test, written after the fix
%% (the log's *MVP 3.1 Read*): the binding kept `Counter$1.Msg`, and the
%% send was refused with a help that had become false
reload_brings_a_type_back_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_brings_a_type_back/0).

reload_brings_a_type_back() ->
    Dir = ern_helpers:tmp("ern_reload_back_"),
    Counter = fun(Reset) ->
                  ["export type Msg = Inc(Int) | Get(reply : Reply(Int))",
                   [" | Reset" || Reset], "\n",
                   "fn serve(n : Int) : Unit receiving Msg =\n",
                   "    receive {\n",
                   "        Inc(by) -> serve(n + by)\n",
                   "      | Get(reply = r) -> { answer(r, n); serve(n) }\n",
                   ["      | Reset -> serve(0)\n" || Reset],
                   "    }\n",
                   "export let service : Address(Msg) =\n",
                   "    spawn(fn() : Unit receiving Msg = serve(1))\n"]
              end,
    ok = file:write_file(filename:join(Dir, "counter.ern"), Counter(false)),
    {0, Output} =
        source_root_session(Dir, [":load Counter\n",
                                  "let c = Counter.service\n",
                                  write_source(Dir, "counter.ern", Counter(true)),
                                  ":reload\n",
                                  "send(c, Counter.Inc(5))\n",
                                  "let d = Counter.service\n",
                                  write_source(Dir, "counter.ern", Counter(false)),
                                  ":reload\n",
                                  ":type c\n",
                                  "send(c, Counter.Inc(5))\n",
                                  "Address.callForever(c, fn(r) = Counter.Get(reply = r))\n",
                                  ":type d\n"]),
    Again = <<"Counter, compiled again\n">>,
    [_, Second, Third] = binary:split(Output, Again, [global]),
    Help = <<"Counter$1.Msg is of a previous version of Counter, which a reload replaced">>,
    has(Second, <<"expected Counter$1.Msg, found Counter.Msg">>),
    has(Second, Help),
    has(Third, <<"Counter.Msg changed: the binding d is of its"
                 " previous version, Counter$2.Msg\n">>),
    has(Third, <<"> c : Address(Counter.Msg)\n">>),
    has(Third, <<"> > 6 : Int\n">>),
    has(Third, <<"> d : Address(Counter$2.Msg)\n">>),
    lacks(Third, <<"Counter$1">>),
    lacks(Third, <<"which a reload replaced">>).

%% report §11.2, Appendix H: a type declared again at the prompt with its
%% hash unchanged is the type it was: a binding of the first declaration's
%% type takes a constructor the second puts in scope, and `:type` prints
%% one type, by its name; a declaration that changes the type shadows, and
%% the binding is refused the new type's constructor, its type printed as
%% the input that declared it. A regression test, written after the fix
%% (the log's *MVP 3.1 Read*): each input's type was another, by its input's namespace
type_declared_again_test_() ->
    ern_harness:counted_test({waits, 1}, fun type_declared_again/0).

type_declared_again() ->
    {0, Output} = line_session("type Msg = A | B\n"
                               "let p : Address(Msg) = spawn(fn() : Unit receiving Msg =\n"
                               "    receive { B -> Io.println(\"got B\") | A -> Unit })\n"
                               "type Msg = A | B\n"
                               "send(p, B)\n"
                               ":type p\n"
                               "type Msg = A | B | C\n"
                               "send(p, C)\n"
                               ":type p\n"),
    [_, _, Same, Changed] = binary:split(Output, <<"> type Msg\n">>, [global]),
    has(Same, <<"> p : Address(Msg)\n">>),
    lacks(Same, <<"input 5">>),
    has(Output, <<"got B\n">>),
    has(Changed, <<"expected $Input1.Msg, found Msg">>),
    has(Changed, <<"> p : Address($Input1.Msg)\n">>).

%% report §11.2: `:reload` names a module whose source the source root no
%% longer holds where the session compiled it from that source, and never
%% a library it loaded from its compiled form on the load path, whose
%% source is elsewhere; the program the shell was started over is
%% reload_sources_named_test_'s. A regression test, written after the fix:
%% every reload in a session that used a library named the library's
%% source as missing
reload_names_no_library_test_() ->
    ern_harness:counted_test({waits, 2}, fun reload_names_no_library/0).

reload_names_no_library() ->
    Dir = ern_helpers:tmp("ern_reload_library_"),
    Library = filename:join(Dir, "lib"),
    Source = filename:join(Dir, "src"),
    ok = filelib:ensure_path(Library),
    ok = filelib:ensure_path(Source),
    ok = file:write_file(filename:join(Library, "lib.ern"), "export fn one() : Int = 1\n"),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Library ++ " " ++ Library),
    ok = file:delete(filename:join(Library, "lib.ern")),
    User = fun(Body) -> ["export fn two() : Int = ", Body, "\n"] end,
    ok = file:write_file(filename:join(Source, "user.ern"), User("Lib.one() + 1")),
    ok = file:write_file(filename:join(Source, "other.ern"), "export fn three() : Int = 3\n"),
    {0, Output} =
        source_root_session(Source, [Library],
                            [":load User\n:load Other\n",
                             write_source(Source, "user.ern", User("Lib.one() * 2")),
                             ":reload\nUser.two()\n",
                             "Fs.remove(Path(\"", filename:join(Source, "other.ern"),
                             "\"), 2000)\n:reload\n"]),
    has(Output, <<"User, compiled again\n> 2 : Int\n">>),
    lacks(Output, <<"holds no source of Lib">>),
    ?assertMatch({match, _}, re:run(Output, "no source has changed\nthe source root [^\n]* holds"
                                            " no source of Other\n")).

%% report §11.2, §4.2: a source that appears under the source root at the
%% namespace of a module the session loaded from its compiled form on a
%% `--load-path` root is that module's source from then on: `:reload`
%% compiles it, and the module hides the load path's. Written after the
%% code, so a regression test
reload_takes_a_source_that_appears_test_() ->
    ern_harness:counted_test({waits, 2}, fun reload_takes_a_source_that_appears/0).

reload_takes_a_source_that_appears() ->
    Dir = ern_helpers:tmp("ern_reload_appears_"),
    [Source, Library] = [filename:join(Dir, Leaf) || Leaf <- ["src", "lib"]],
    [ok = filelib:ensure_path(Root) || Root <- [Source, Library]],
    Greet = filename:join(Library, "greet.ern"),
    ok = file:write_file(Greet, "export let greeting : String = \"the load path's\"\n"),
    {0, _} = ern_pty:sh("../bin/ern build " ++ Library),
    ok = file:delete(Greet),
    {0, Output} =
        source_root_session(Source, [Library],
                            [":load Greet\nGreet.greeting\n",
                             write_source(Source, "greet.ern",
                                          "export let greeting : String = \"the source root's\"\n"),
                             ":reload\nGreet.greeting\n"]),
    has(Output, <<"Greet, from ",
                  (shown(Library, "greet.erc"))/binary,
                  "\n> \"the load path's\" : String\n">>),
    has(Output, <<"Greet, compiled again\n"
                  "> \"the source root's\" : String\n">>).

%% report §11.2: a loaded module that uses what a reload changes, and has
%% no source under the source root to be compiled again from, refuses the
%% reload, and nothing is reloaded: User, loaded from its compiled form on
%% a `--load-path` root, uses Dep, whose source changes its interface.
%% Written after the code, so a regression test
reload_refused_for_a_sourceless_user_test_() ->
    ern_harness:counted_test({waits, 3}, fun reload_refused_for_a_sourceless_user/0).

reload_refused_for_a_sourceless_user() ->
    Dir = ern_helpers:tmp("ern_reload_sourceless_"),
    [Source, Library] = [filename:join(Dir, Leaf) || Leaf <- ["src", "lib"]],
    [ok = filelib:ensure_path(Root) || Root <- [Source, Library]],
    ok = file:write_file(filename:join(Source, "dep.ern"), answer(5)),
    {0, _} = ern_pty:sh("../bin/ern build " ++ Source),
    User = filename:join(Library, "user.ern"),
    ok = file:write_file(User, "export fn twice() : Int = Dep.answer() * 2\n"),
    {0, _} = ern_pty:sh("../bin/ern build --load-path " ++ Source ++ " " ++ Library),
    ok = file:delete(User),
    {0, Output} =
        source_root_session(Source, [Library],
                            [":load Dep\n:load User\nUser.twice()\n",
                             write_source(Source, "dep.ern",
                                          "export fn answer() : String = \"five\"\n"),
                             ":reload\nUser.twice()\n"]),
    has(Output, <<"User, from ", (shown(Library, "user.erc"))/binary,
                  "\n> 10 : Int\n">>),
    has(Output, <<"User names what the reload changes, and the source"
                  " root holds no source of it\n"
                  "nothing was reloaded\n> 10 : Int\n">>).

%% report §11.2, §4.2: a file at a taken namespace is no module's source,
%% and `:reload` passes it over: a `list.ern` that appears under the source
%% root is not compiled, and Greet's `List.size` stays the standard
%% library's. Written after the code, so a regression test
reload_passes_over_a_taken_namespace_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_passes_over_a_taken_namespace/0).

reload_passes_over_a_taken_namespace() ->
    Dir = ern_helpers:tmp("ern_reload_taken_"),
    ok = file:write_file(filename:join(Dir, "greet.ern"),
                         "export fn count() : Int = List.size([1, 2, 3])\n"),
    {0, Output} =
        source_root_session(Dir, [":load Greet\nGreet.count()\n",
                                  write_source(Dir, "list.ern",
                                               "export fn size(list : List(Int)) : Int = 0\n"),
                                  ":reload\nGreet.count()\n"]),
    has(Output, <<"> no source has changed\n> 3 : Int\n">>),
    ?assertEqual(2, length(binary:matches(Output, <<"> 3 : Int\n">>))),
    lacks(Output, <<"list.ern">>).

%% report §11, §11.2: a job that looks for a module's source passes over a
%% `.ern` under the source root that reaches a named pipe, so `:load` of
%% its module, which has no compiled form, finds no module, and the session
%% goes on, the pipe not opened. A regression test, written after the
%% code; it does not cover a device or a socket
load_passes_over_a_pipe_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_passes_over_a_pipe/0).

load_passes_over_a_pipe() ->
    Dir = ern_helpers:tmp("ern_load_pipe_"),
    ok = filelib:ensure_path(filename:join(Dir, "src")),
    [] = os:cmd("mkfifo " ++ filename:join(Dir, "src/fifo.ern")),
    {0, Output} = line_session_in(Dir, " --source-root src", ":load Fifo\n1 + 1\n"),
    has(Output, <<"> no module Fifo under the source root src or on"
                  " the load path\n> 2 : Int\n">>).

%% report §11, §11.2: where a module's source has become a named pipe,
%% which a module's source looked for passes over, `:load` loads the
%% compiled form beside it as a module's whose source the source root does
%% not hold, and the pipe is not opened. A regression test, written after
%% the code; it does not cover a device or a socket, nor a compiled form on
%% the load path
load_compiled_beside_a_pipe_test_() ->
    ern_harness:counted_test({waits, 2}, fun load_compiled_beside_a_pipe/0).

load_compiled_beside_a_pipe() ->
    Dir = ern_helpers:tmp("ern_load_beside_pipe_"),
    Source = filename:join(Dir, "src/has.ern"),
    ok = filelib:ensure_dir(Source),
    ok = file:write_file(Source, "export fn one() : Int = 1\n"),
    {0, _} = ern_pty:sh("cd " ++ Dir ++ " && " ++ filename:absname("../bin/ern") ++ " build src"),
    ok = file:delete(Source),
    [] = os:cmd("mkfifo " ++ Source),
    {0, Output} = line_session_in(Dir, " --source-root src", ":load Has\nHas.one()\n"),
    has(Output, <<"> Has, from src/has.erc\n> 1 : Int\n">>).

%% report §11, §11.2: a module the session compiled from its source,
%% whose source the session then makes a named pipe, has no source under
%% the source root, so `:reload` compiles nothing, names the module as one
%% whose source the source root does not hold, and leaves it loaded; the
%% pipe is not opened. A regression test, written after the code; it does
%% not cover a device or a socket
reload_passes_over_a_pipe_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_passes_over_a_pipe/0).

reload_passes_over_a_pipe() ->
    Dir = ern_helpers:tmp("ern_reload_pipe_"),
    Source = filename:join(Dir, "src/good.ern"),
    ok = filelib:ensure_dir(Source),
    ok = file:write_file(Source, "export fn one() : Int = 1\n"),
    {0, Output} =
        line_session_in(Dir, " --source-root src",
                        [":load Good\n",
                         "Fs.remove(Path(\"src/good.ern\"), 2000)\n",
                         "Os.run(Os.command(\"mkfifo\", [\"src/good.ern\"]), 2000)\n",
                         ":reload\nGood.one()\n"]),
    ?assertMatch({ok, #file_info{type = other}}, file:read_file_info(Source)),
    has(Output, <<"> Good, compiled from src/good.ern\n">>),
    has(Output, <<"> no source has changed\n"
                  "the source root src holds no source of Good\n"
                  "> 1 : Int\n">>).

%% report §11.9, §11.2: the shell started in a root package finds a named
%% package's namespace under that package's build, and a source under the
%% source root at it, which is no module's source, is neither compiled by
%% `:load` nor by `:reload`; the package's build provides no other
%% namespace; and `:load` refuses a source under the source root at the
%% package's namespace that the package's build does not hold, which lies
%% outside the named packages. Report §11.5: a help that writes the
%% `use` of such a module writes no `:load`, which would refuse it. A
%% regression test: `:load` refused the package's module for the source
%% beside it, and `:reload` compiled that source
package_load_test_() ->
    ern_harness:counted_test({waits, 3}, fun package_load/0).

package_load() ->
    Dir = ern_helpers:tmp("ern_package_load_"),
    [Pkg, Elsewhere] = [filename:join(Dir, Leaf) || Leaf <- ["pkg", "elsewhere"]],
    Package = filename:join(Pkg, "lib/sl_leaf"),
    [Src, Build] = [filename:join(Package, Sub) || Sub <- ["src", "build"]],
    Write = fun(Root, File, Text) ->
                Path = filename:join(Root, File),
                ok = filelib:ensure_dir(Path),
                ok = file:write_file(Path, Text)
            end,
    Write(Src, "sl_leaf.ern", "export fn hello() : String = \"package\"\n"),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Src ++ " --build-root " ++ Build
                        ++ " " ++ Src),
    Write(Pkg, "package.conf",
          "{\"ernest\": \"0.11.0\",\n"
          " \"packages\": [{\"name\": \"sl_leaf\", \"version\": \"1.0.0\"}]}\n"),
    Write(Pkg, "src/sl_leaf/extra.ern", "export fn one() : Int = 1\n"),
    Write(Pkg, "src/sl_leaf.ern", "export fn hello() : String = \"stray\"\n"),
    Write(Elsewhere, "sl_other.ern", "export fn word() : String = \"other\"\n"),
    {0, _} = ern_pty:sh("../bin/ern build " ++ Elsewhere),
    {ok, _} = file:copy(filename:join(Elsewhere, "sl_other.erc"),
                        filename:join(Build, "sl_other.erc")),
    {0, Output} = line_session(" --package-dir " ++ Pkg ++ " --source-root "
                               ++ filename:join(Pkg, "src"),
                               ":load SlLeaf\nSlLeaf.hello()\n:reload\n:load SlOther\n"
                               ":load SlLeaf.Extra\nExtra.one()\n"),
    has(Output, <<"SlLeaf, from ",
                  (shown(Build, "sl_leaf.erc"))/binary,
                  "\n> \"package\" : String\n"
                  "> no source has changed\n">>),
    lacks(Output, <<"stray">>),
    has(Output, <<"> no module SlOther under the source root ",
                  (shown(Pkg, "src"))/binary,
                  " or on the load path\n">>),
    has(Output, <<"> ", (shown(Pkg, "src/sl_leaf/extra.ern"))/binary,
                  ": SlLeaf.Extra is the package sl_leaf's, which ",
                  (shown(Pkg, "package.conf"))/binary,
                  " names; give sl_leaf another name\n">>),
    has(Output, <<"  | = help: write `use SlLeaf.Extra`, and `Extra` then names it\n">>).

%% report §11.9, §11.2: the shell started in a root package refuses a
%% compiled module at a named package's namespace, or under it, under a
%% root of its load path other than that package's build, though the
%% package's build holds the module too: `:load` of that module, under a
%% `--load-path` root and under the source root, where `:load` finds a
%% compiled form first, and a module `:load` compiles that uses it, which
%% the session finds as `:load` finds the module it names and does not
%% load, in the words of the build's refusal at the file found; under the
%% `--load-path` root, which that option alone puts there, the refusal
%% first names leaving it out, the root written as §11.5 writes a path
package_load_found_elsewhere_test_() ->
    ern_harness:counted_test({waits, 3}, fun package_load_found_elsewhere/0).

package_load_found_elsewhere() ->
    Dir = ern_helpers:tmp("ern_package_found_"),
    [Pkg, Elsewhere, Decoy] = [filename:join(Dir, Leaf) || Leaf <- ["pkg", "elsewhere", "decoy"]],
    Package = filename:join(Pkg, "lib/sf_leaf"),
    [Src, Build] = [filename:join(Package, Sub) || Sub <- ["src", "build"]],
    Write = fun(Root, File, Text) ->
                Path = filename:join(Root, File),
                ok = filelib:ensure_dir(Path),
                ok = file:write_file(Path, Text)
            end,
    Write(Src, "sf_leaf.ern", "export fn hello() : String = \"package\"\n"),
    Write(Src, "sf_leaf/inner.ern", "export fn word() : String = \"inner\"\n"),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Src ++ " --build-root " ++ Build
                        ++ " " ++ Src),
    Write(Pkg, "package.conf",
          "{\"ernest\": \"0.11.0\",\n"
          " \"packages\": [{\"name\": \"sf_leaf\", \"version\": \"1.0.0\"}]}\n"),
    Write(Pkg, "src/sf_user.ern", "export fn both() : String = SfLeaf.hello()\n"),
    Write(Elsewhere, "sf_leaf.ern", "export fn hello() : String = \"decoy\"\n"),
    Write(Elsewhere, "sf_leaf/inner.ern", "export fn word() : String = \"decoy\"\n"),
    {0, _} = ern_pty:sh("../bin/ern build " ++ Elsewhere),
    Placed = [{Decoy, "sf_leaf.erc"}, {filename:join(Pkg, "src"), "sf_leaf/inner.erc"}],
    [begin
         ok = filelib:ensure_dir(filename:join(Root, File)),
         {ok, _} = file:copy(filename:join(Elsewhere, File), filename:join(Root, File))
     end || {Root, File} <- Placed],
    {0, Output} = line_session(" --package-dir " ++ Pkg ++ " --source-root "
                               ++ filename:join(Pkg, "src") ++ " --load-path " ++ Decoy,
                               ":load SfLeaf\n:load SfLeaf.Inner\n:load SfUser\n"),
    Refused = fun(Root, File, Name, WayOut) ->
                  <<(shown(Root, File))/binary, ": ", Name/binary, " is the package sf_leaf's,"
                    " which ", (shown(Pkg, "package.conf"))/binary,
                    " names; ", WayOut/binary, "give sf_leaf another name\n">>
              end,
    LeaveOut = <<"leave out --load-path ", (shown(Decoy, "."))/binary, ", or ">>,
    Leaf = Refused(Decoy, "sf_leaf.erc", <<"SfLeaf">>, LeaveOut),
    has(Output, <<"> ", Leaf/binary, "> ",
                  (Refused(filename:join(Pkg, "src"),
                           "sf_leaf/inner.erc",
                           <<"SfLeaf.Inner">>, <<>>))/binary,
                  "> ", Leaf/binary,
                  "SfUser is not loaded, since it names SfLeaf,"
                  " which failed\n">>).

%% report §11.9, §11.2, §11.5: the shell started where the working
%% directory holds no manifest takes the installation's package: `:load` of
%% its named package's module loads it from the package's build, and
%% `:load` of a source at the package's namespace names both ways out; where
%% the package's build is not there, `:load` of its module and of a module
%% compiled with no source that uses it refuse it with the ending that names
%% `ern install`, and so does the build's refusal of a source `:load`
%% compiles, once though it names the module twice (§11.5), and of an
%% input that names it
installation_package_load_test_() ->
    ern_harness:counted_test({waits, 4}, fun installation_package_load/0).

installation_package_load() ->
    Dir = ern_helpers:tmp("ern_installation_load_"),
    Tree = ern_helpers:installation(
             filename:join(Dir, "install"),
             "{\"ernest\": \"0.11.0\",\n"
             " \"packages\": [{\"name\": \"si_epx\", \"version\": \"0.3.0\"}]}\n"),
    Package = filename:join(Tree, "build/package"),
    Installed = filename:join(Package, "lib/si_epx"),
    [Src, Build, Work] = [filename:join(Root, Sub)
                          || {Root, Sub} <- [{Installed, "src"}, {Installed, "build"},
                                             {Dir, "work"}]],
    ern_helpers:write(Installed, "package.conf", "{\"ernest\": \"0.11.0\", \"packages\": []}\n"),
    ern_helpers:write(Installed, "VERSION", "0.3.0\n"),
    ern_helpers:write(Src, "si_epx.ern", "export fn hello() : String = \"epx\"\n"),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Src ++ " --build-root " ++ Build
                        ++ " " ++ Src),
    Uses = "export fn word() : String = SiEpx.hello()\n",
    User = ern_helpers:write(Work, "si_user.ern", Uses),
    {0, _} = ern_pty:sh("cd " ++ Work ++ " && " ++ Tree ++ "/bin/ern build si_user.ern"),
    ok = file:delete(User),
    ern_helpers:write(Work, "si_caller.ern",
                      Uses ++ "\nexport fn again() : String = SiEpx.hello()\n"),
    ern_helpers:write(Work, "si_epx/inner.ern", "export fn one() : Int = 1\n"),
    Session = fun(Inputs) ->
                  fed("cd " ++ Work ++ " && " ++ alone(Tree ++ "/bin/ern shell"), Inputs)
              end,
    {0, Loaded} = Session(":load SiEpx\nSiEpx.hello()\n:load SiEpx.Inner\n"),
    has(Loaded, <<"> SiEpx, from ", (list_to_binary(Build))/binary,
                  "/si_epx.erc\n> \"epx\" : String\n">>),
    has(Loaded, <<"> si_epx/inner.ern: SiEpx.Inner is the package"
                  " si_epx's, which ",
                  (list_to_binary(Package))/binary,
                  "/package.conf names; give si_epx another name,"
                  " or start the job in a directory that holds a"
                  " package.conf\n">>),
    ok = file:del_dir_r(Build),
    {0, Refused} = Session(":load SiEpx\n:load SiUser\n:load SiCaller\nSiEpx.hello()\n"),
    Ending = <<"; si_epx 0.3.0 is installed and not built; ern install builds it\n">>,
    Built = <<"no module SiEpx under the source root or on the load path">>,
    [has(Refused, <<"> ", Line/binary, Ending/binary>>)
     || Line <- [<<"no module SiEpx under the source root . or on the load path">>,
                 <<"no module SiEpx, which SiUser names, under the source root . or on the load"
                   " path">>,
                 <<"si_caller.ern:1:29: [unknown-module] ", Built/binary>>,
                 <<"input 4:1:1: [unknown-module] ", Built/binary>>]],
    ?assertEqual(4, ern_pty:count(Refused, Ending)).

%% report §11.2, §11.9: a shell given a file compiled in a root package,
%% whose named package's build lies under the file's root, does not name
%% the package's module, loaded from its compiled form, as a module whose
%% source the source root no longer holds. A regression test: every
%% `:reload` said that the source root held no source of it
package_reload_test_() ->
    ern_harness:counted_test({waits, 2}, fun package_reload/0).

package_reload() ->
    Dir = ern_helpers:tmp("ern_package_reload_"),
    Write = fun(File, Text) ->
                Path = filename:join(Dir, File),
                ok = filelib:ensure_dir(Path),
                ok = file:write_file(Path, Text)
            end,
    Write("package.conf", "{\"ernest\": \"0.11.0\",\n"
                          " \"packages\": [{\"name\": \"sl_leaf\", \"version\": \"1.0.0\"}]}\n"),
    Write("lib/sl_leaf/package.conf", "{\"ernest\": \"0.11.0\", \"packages\": []}\n"),
    Write("lib/sl_leaf/VERSION", "1.0.0\n"),
    Write("lib/sl_leaf/src/sl_leaf.ern", "export fn hello() : String = \"package\"\n"),
    Write("sl_main.ern", "export fn main() : Unit = Io.println(SlLeaf.hello())\n"),
    {0, _} = ern_pty:sh("cd " ++ Dir ++ " && " ++ filename:absname("../bin/ern")
                        ++ " build sl_main.ern"),
    {0, Output} = line_session_in(Dir, " sl_main.erc", ":reload\n:reload\n"),
    ?assertEqual(2, ern_pty:count(Output, <<"no source has changed\n">>)),
    lacks(Output, <<"holds no source">>).

%% report §11.2, §11.9: the shell started in a root package with no
%% `--source-root` takes the package's `src` as its source root, whether the
%% package is the working directory or named by `--package-dir`, and the
%% working directory where the package has no `src`
package_source_root_test_() ->
    ern_harness:counted_test({waits, 3}, fun package_source_root/0).

package_source_root() ->
    Dir = ern_helpers:tmp("ern_package_source_root_"),
    [Pkg, Bare] = [filename:join(Dir, Leaf) || Leaf <- ["pkg", "bare"]],
    Manifest = "{\"ernest\": \"0.11.0\", \"packages\": []}\n",
    Write = fun(Root, File, Text) ->
                Path = filename:join(Root, File),
                ok = filelib:ensure_dir(Path),
                ok = file:write_file(Path, Text)
            end,
    Write(Pkg, "package.conf", Manifest),
    Write(Pkg, "src/ss_main.ern", "export fn word() : String = Inner.word()\n"),
    Write(Pkg, "src/ss_main/inner.ern", "export fn word() : String = \"inner\"\n"),
    Write(Bare, "package.conf", Manifest),
    Write(Bare, "ss_top.ern", "export fn word() : String = \"top\"\n"),
    Inputs = ":load SsMain\nSsMain.word()\n",
    Loaded = <<"SsMain.Inner, compiled from src/ss_main/inner.ern\n"
               "SsMain, compiled from src/ss_main.ern\n> \"inner\" : String\n">>,
    {0, Inside} = line_session_in(Pkg, "", Inputs),
    has(Inside, Loaded),
    {0, Named} = line_session_in(Dir, " --package-dir pkg", Inputs),
    has(Named, <<"SsMain.Inner, compiled from"
                 " pkg/src/ss_main/inner.ern\n"
                 "SsMain, compiled from pkg/src/ss_main.ern\n"
                 "> \"inner\" : String\n">>),
    {0, Top} = line_session_in(Bare, "", ":load SsTop\nSsTop.word()\n"),
    has(Top, <<"SsTop, compiled from ss_top.ern\n"
               "> \"top\" : String\n">>).

%% report §11.2, §11.9: a shell given a file with no `--source-root` takes
%% as its source root the root package's `src` where it reads a manifest
%% and the package has one; else the root the file's namespace gives, where
%% that root holds the source the file records; and the working directory
%% otherwise, where `:reload` then finds no source
file_source_root_test_() ->
    ern_harness:counted_test({waits, 5}, fun file_source_root/0).

file_source_root() ->
    Dir = ern_helpers:tmp("ern_file_source_root_"),
    [Pkg, Bare] = [filename:join(Dir, Leaf) || Leaf <- ["pkg", "bare"]],
    Write = fun(Root, File, Text) ->
                Path = filename:join(Root, File),
                ok = filelib:ensure_dir(Path),
                ok = file:write_file(Path, Text)
            end,
    Ern = filename:absname("../bin/ern"),
    Write(Pkg, "package.conf", "{\"ernest\": \"0.11.0\", \"packages\": []}\n"),
    Write(Pkg, "src/fr_main.ern", "export let one : Int = 1\n"),
    {0, _} = ern_pty:sh("cd " ++ Pkg ++ " && " ++ Ern ++ " build --build-root build src"),
    Write(Bare, "src/fr_main.ern", "export let one : Int = 1\n"),
    {0, _} = ern_pty:sh("cd " ++ Bare ++ " && " ++ Ern ++ " build src"),
    Write(Bare, "elsewhere/fr_main.erc", ""),
    {ok, _} = file:copy(filename:join(Bare, "src/fr_main.erc"),
                        filename:join(Bare, "elsewhere/fr_main.erc")),
    Inputs = ":reload\n:load Zz\n",
    Root = fun(Shown) -> <<"> no module Zz under the source root ", Shown/binary,
                           " or on the load path\n">> end,
    {0, Package} = line_session_in(Pkg, " build/fr_main.erc", Inputs),
    has(Package, <<"> no source has changed\n">>),
    has(Package, Root(<<"src">>)),
    {0, Namespace} = line_session_in(Bare, " src/fr_main.erc", Inputs),
    has(Namespace, <<"> no source has changed\n">>),
    has(Namespace, Root(<<"src">>)),
    {0, Working} = line_session_in(Bare, " elsewhere/fr_main.erc", Inputs),
    has(Working, <<"> no source has changed\n"
                  "the source root . holds no source of FrMain\n">>),
    has(Working, Root(<<".">>)).

%% The refusal of a program's module of the library Ansi's namespace, its
%% source or its compiled form File under Dir, which the library Markdown
%% uses (Appendix G.3), the file named as the shell names it.
hides_ansi(Dir, File) ->
    <<(shown(Dir, File))/binary, ": Ansi hides the library Ansi, which the library Markdown"
      " names; give ansi another name">>.

%% A program's compiled form of Ansi under Dir, written as a build of the
%% toolchain that held no module to the refusal of one that hides a
%% library's would have left it (forms/2).
ansi_form(Dir) ->
    ok = file:write_file(filename:join(Dir, "ansi.ern"), "export fn mine() : String = \"mine\"\n"),
    forms(Dir, ["ansi.ern"]).

%% The compiled forms of the sources Files under Dir, compiled in memory as
%% `ern build` compiles a module (ern_build:compiled_in_order/3), the
%% refusal of one that hides a library's being the job's and no part of the
%% compile. The sources are removed.
forms(Dir, Files) ->
    SourceRoot = ern_job:absolute(Dir),
    Sources = [ern_job:absolute(filename:join(Dir, File)) || File <- Files],
    {Parsed, []} = ern_build:parse_all([ern_build:module_of(Source, SourceRoot)
                                        || Source <- Sources],
                                       SourceRoot, ern_build:load_path_of([SourceRoot])),
    Order = ern_build:order(Parsed),
    {[], Beams} = ern_build:compiled_in_order(Order, SourceRoot, SourceRoot),
    [ok = file:write_file(filename:rootname(File) ++ ".erc", maps:get(Namespace, Beams))
     || #build_module{namespace = Namespace, file = File} <- Order],
    [ok = file:delete(Source) || Source <- Sources],
    ok.

%% report §11.1, §11.2, §4.2: `:load` refuses a module whose source under
%% the source root is at the namespace of a library's module another
%% library depends on, `ansi.ern`, which the library Markdown uses, before
%% it is parsed, and a name of it is answered with the refusal; a module at
%% the namespace of a library's module no library uses, `json.ern`, and one
%% under a library's namespace, `ansi/palette.ern`, load. A regression test,
%% written after the code and run against the code before it, where it fails
load_hiding_a_library_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_hiding_a_library/0).

load_hiding_a_library() ->
    Dir = ern_helpers:tmp("ern_load_hiding_"),
    ok = file:write_file(filename:join(Dir, "ansi.ern"), "export fn mine( = 1\n"),
    ok = file:write_file(filename:join(Dir, "json.ern"),
                         "export fn parse(text : String) : Int = String.size(text)\n"),
    ok = filelib:ensure_path(filename:join(Dir, "ansi")),
    ok = file:write_file(filename:join(Dir, "ansi/palette.ern"),
                         "export fn name() : String = \"plain\"\n"),
    {0, Output} =
        source_root_session(Dir, "Ansi.mine()\n:load Ansi\n:load Json\nJson.parse(\"seven\")\n"
                                 ":load Ansi.Palette\nAnsi.Palette.name()\n"),
    Refusal = hides_ansi(Dir, "ansi.ern"),
    has(Output, <<"unknown name Ansi.mine\n1 | Ansi.mine()\n"
                  "  | ^^^^^^^^^\n  | = help: ", Refusal/binary,
                  "\n">>),
    has(Output, <<"> ", Refusal/binary, "\n> ">>),
    lacks(Output, <<"expected">>),
    has(Output, <<"Json, compiled from ",
                  (shown(Dir, "json.ern"))/binary,
                  "\n> 5 : Int\n">>),
    has(Output, <<"Ansi.Palette, compiled from ",
                  (shown(Dir, "ansi/palette.ern"))/binary,
                  "\n> \"plain\" : String\n">>).

%% report §11.1, §11.2: `:load` refuses a compiled form under the source
%% root at such a namespace, with no source beside it, by its file, taken
%% for itself or for Markdown, which uses it, and a name of it is answered with
%% the refusal. A regression test, written after
%% the code and run against the code before it, where it fails
load_form_hiding_a_library_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_form_hiding_a_library/0).

load_form_hiding_a_library() ->
    Dir = ern_helpers:tmp("ern_load_form_hiding_"),
    ansi_form(Dir),
    {0, Output} = source_root_session(Dir, "Ansi.mine()\n:load Ansi\n1\n:load Markdown\n"),
    Refusal = hides_ansi(Dir, "ansi.erc"),
    has(Output, <<"  | = help: ", Refusal/binary, "\n">>),
    has(Output, <<"> ", Refusal/binary, "\n> 1 : Int\n> ",
                  Refusal/binary, "\n">>).

%% report §11.2, §11.1: a source that appears under the source root at the
%% namespace of a module the session loaded from a library's build, `Ansi`,
%% which the library Markdown uses, is refused by `:reload`, and nothing is
%% reloaded: the library's module, which the session loaded from its
%% compiled form, is not refused. A regression test, written after the code
%% and run against the code before it, where it fails
reload_hiding_a_library_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_hiding_a_library/0).

reload_hiding_a_library() ->
    Dir = ern_helpers:tmp("ern_reload_hiding_"),
    {0, Output} =
        source_root_session(Dir,
                            [":load Ansi\nString.size(Ansi.up(2))\n",
                             write_source(Dir, "ansi.ern",
                                          "export fn mine() : String = \"mine\"\n"),
                             ":reload\nString.size(Ansi.up(2))\n"]),
    Library = ern_tree:build("libs/ansi"),
    has(Output, <<"Ansi, from ", (shown(Library, "ansi.erc"))/binary,
                  "\n> 4 : Int\n">>),
    has(Output, <<"> ", (hides_ansi(Dir, "ansi.ern"))/binary,
                  "\nnothing was reloaded\n> 4 : Int\n">>).

%% Under Dir, the root package `pkg`, which names the package `hs_server`,
%% whose module, built, uses the library Base64, which no library uses; the
%% root package's directory.
base64_package(Dir) ->
    Pkg = filename:join(Dir, "pkg"),
    [Src, Build] = [filename:join([Pkg, "lib/hs_server", Sub]) || Sub <- ["src", "build"]],
    ok = filelib:ensure_path(Src),
    ok = file:write_file(filename:join(Src, "hs_server.ern"),
                         "export fn decoded(text : String) : Option(Bytes) =\n"
                         "    Base64.decode(text)\n"),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Src ++ " --build-root " ++ Build
                        ++ " " ++ Src),
    ok = file:write_file(filename:join(Pkg, "package.conf"),
                         "{\"ernest\": \"0.11.0\",\n"
                         " \"packages\": [{\"name\": \"hs_server\", \"version\": \"1.0.0\"}]}\n"),
    ok = filelib:ensure_path(filename:join(Pkg, "src")),
    Pkg.

%% The refusal of a module of the root package Pkg, its source `src/base64.ern`,
%% which hides the library Base64 that the package `hs_server` uses, the file
%% named as the shell names it.
hides_base64(Pkg) ->
    <<(shown(Pkg, "src/base64.ern"))/binary, ": Base64 hides the library Base64, which the"
      " package hs_server names; give base64 another name">>.

%% The shell started in the root package Pkg, its source root the package's
%% `src`, given the inputs Inputs: its status and what it wrote.
package_session(Pkg, Inputs) ->
    line_session(" --package-dir " ++ Pkg ++ " --source-root " ++ filename:join(Pkg, "src"),
                 Inputs).

%% report §11.1, §11.2, §11.9: `:load` refuses a module of the root package
%% at the namespace of a library's module on which a named package's module
%% depends, naming the package, and the session goes on. A regression test,
%% written after the code
package_load_hiding_test_() ->
    ern_harness:counted_test({waits, 2}, fun package_load_hiding/0).

package_load_hiding() ->
    Pkg = base64_package(ern_helpers:tmp("ern_package_load_hiding_")),
    ok = file:write_file(filename:join(Pkg, "src/base64.ern"),
                         "export fn mine() : String = \"mine\"\n"),
    {0, Output} = package_session(Pkg, ":load Base64\n1\n"),
    has(Output, <<"> ", (hides_base64(Pkg))/binary,
                  "\n> 1 : Int\n">>).

%% report §11.2, §11.1, §11.9: a source that appears under the source root
%% at the namespace of a module the session loaded from the library
%% Base64's build, which a named package's module uses, is refused by
%% `:reload`, naming the package, and nothing is reloaded. A regression
%% test, written after the code
package_reload_hiding_test_() ->
    ern_harness:counted_test({waits, 2}, fun package_reload_hiding/0).

package_reload_hiding() ->
    Pkg = base64_package(ern_helpers:tmp("ern_package_reload_hiding_")),
    Encoded = "Base64.encode(String.toUtf8(\"hi\"))\n",
    {0, Output} = package_session(Pkg, [":load Base64\n", Encoded,
                                        write_source(Pkg, "src/base64.ern",
                                                     "export fn mine() : String = \"mine\"\n"),
                                        ":reload\n", Encoded]),
    Library = ern_tree:build("libs/base64"),
    has(Output, <<"Base64, from ",
                  (shown(Library, "base64.erc"))/binary,
                  "\n> \"aGk=\" : String\n">>),
    has(Output, <<"> ", (hides_base64(Pkg))/binary,
                  "\nnothing was reloaded\n> \"aGk=\" : String\n">>).

%% report §11.2: `ern shell` given a program that uses Markdown, whose root
%% holds a compiled form of a program's Ansi, refuses it before the prompt,
%% naming the file found as §11.1 names the module that hides the
%% library's, where it said Markdown was compiled against another Ansi. A
%% regression test, written after the code and run against the code before it
shell_finding_a_module_hiding_a_library_test_() ->
    ern_harness:counted_test({waits, 2}, fun shell_finding_a_module_hiding_a_library/0).

shell_finding_a_module_hiding_a_library() ->
    Dir = ern_helpers:tmp("ern_shell_hiding_"),
    ok = file:write_file(filename:join(Dir, "main.ern"),
                         "export fn main() : Unit =\n"
                         "    Io.println(Int.toString(List.size(Markdown.parse(\"x\"))))\n"),
    {0, _} = ern_pty:sh("../bin/ern build " ++ Dir),
    ansi_form(Dir),
    {Status, Output} = line_session(" " ++ filename:join(Dir, "main.erc"), "1\n"),
    ?assertEqual({1, <<"ern shell: ", (hides_ansi(Dir, "ansi.erc"))/binary, "\n">>},
                 {Status, Output}).

%% report §11.2: `:load` of a library's module, Markdown, compiled against
%% the library's Ansi, in a session that holds a program's Ansi, which the
%% file given to `ern shell` uses, refuses it, naming the form the session
%% holds as §11.1 names a module that hides the library's, where it said
%% Markdown was compiled against another Ansi. A regression test, written
%% after the code and run against the code before it.
%%
%% The file has no entry point, so that nothing is spawned beside the
%% session (§11.2 *The shell*): what a program writes has no order with
%% what the session says (§6.4), and the line of an entry point written
%% after the first prompt failed the test. Changed after the code, the test
%% does not cover a load beside a running program.
load_beside_a_module_hiding_a_library_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_beside_a_module_hiding_a_library/0).

load_beside_a_module_hiding_a_library() ->
    Dir = ern_helpers:tmp("ern_load_beside_hiding_"),
    ok = file:write_file(filename:join(Dir, "ansi.ern"), "export fn mine() : String = \"mine\"\n"),
    ok = file:write_file(filename:join(Dir, "main.ern"),
                         "export fn mine() : String = Ansi.mine()\n"),
    forms(Dir, ["ansi.ern", "main.ern"]),
    {0, Output} = line_session(" " ++ filename:join(Dir, "main.erc"),
                               "Ansi.mine()\n:load Markdown\n"),
    has(Output, <<"> \"mine\" : String\n> ",
                  (hides_ansi(Dir, "ansi.erc"))/binary, "\n">>).

%% Under Base, `leaf/leaf.ern`, built where it stands, whose `Leaf` uses
%% the library Crypto, and `app/`, where a program's modules are written:
%% the two directories.
crypto_leaf(Base) ->
    [Leaf, App] = [filename:join(Base, Name) || Name <- ["leaf", "app"]],
    ok = filelib:ensure_path(Leaf),
    ok = filelib:ensure_path(App),
    ok = file:write_file(filename:join(Leaf, "leaf.ern"),
                         "export fn digest(text : String) : Bytes ="
                         " Crypto.sha256(String.toUtf8(text))\n"),
    {0, _} = ern_pty:sh("../bin/ern build " ++ Leaf),
    {Leaf, App}.

%% The refusal of a program's module of the library Crypto's namespace, its
%% source or its compiled form File under Dir, on which the module `Leaf`
%% of a `--load-path` root depends, the file named as the shell names it.
hides_crypto(Dir, File) ->
    <<(shown(Dir, File))/binary, ": Crypto hides the library Crypto, which the module Leaf"
      " names; give crypto another name">>.

%% report §11.2, §11.1: `ern shell` given a program built a file at a time,
%% whose `main.ern` uses `Leaf` from a `--load-path` root, which uses the
%% library Crypto, and whose root holds the program's own `crypto.erc`,
%% refuses it before the prompt, naming the file found as §11.1 names a
%% module that hides the library's, where it said Leaf was compiled against
%% another Crypto, which no build mends. Written with the code
shell_finding_a_load_path_module_hiding_test_() ->
    ern_harness:counted_test({waits, 4}, fun shell_finding_a_load_path_module_hiding/0).

shell_finding_a_load_path_module_hiding() ->
    {Leaf, App} = crypto_leaf(ern_helpers:tmp("ern_shell_leaf_hiding_")),
    ok = file:write_file(filename:join(App, "crypto.ern"),
                         "export fn rot13(text : String) : String = text\n"),
    ok = file:write_file(filename:join(App, "main.ern"),
                         "export fn digested() : Int =\n"
                         "    Bytes.size(Leaf.digest(Crypto.rot13(\"abc\")))\n"),
    [{0, _} = ern_pty:sh("../bin/ern build --source-root " ++ App ++ " --load-path " ++ Leaf
                         ++ " " ++ filename:join(App, File))
     || File <- ["crypto.ern", "main.ern"]],
    ?assertEqual({1, <<"ern shell: ", (hides_crypto(App, "crypto.erc"))/binary, "\n">>},
                 line_session(" --load-path " ++ Leaf ++ " " ++ filename:join(App, "main.erc"),
                              "1\n")).

%% report §11.1, §11.2: `:load` refuses a program's module at the namespace
%% of a library's module on which a compiled module the load takes from a
%% `--load-path` root depends, naming that module by itself: a source
%% `crypto.ern` that uses `Leaf`, which uses the library Crypto, before it
%% is compiled, and a name of it is answered with the refusal, where the
%% load said `module cycle: Crypto, Leaf`. Written with the code
load_hiding_beside_a_load_path_module_test_() ->
    ern_harness:counted_test({waits, 2}, fun load_hiding_beside_a_load_path_module/0).

load_hiding_beside_a_load_path_module() ->
    {Leaf, App} = crypto_leaf(ern_helpers:tmp("ern_load_leaf_hiding_")),
    ok = file:write_file(filename:join(App, "crypto.ern"),
                         "export fn size() : Int = Bytes.size(Leaf.digest(\"a\"))\n"),
    {0, Output} = source_root_session(App, [Leaf], "Crypto.size()\n:load Crypto\n1\n"),
    Refusal = hides_crypto(App, "crypto.ern"),
    has(Output, <<"  | = help: ", Refusal/binary, "\n">>),
    has(Output, <<"> ", Refusal/binary, "\n> 1 : Int\n">>),
    lacks(Output, <<"cycle">>).

%% report §11.2: `:load` of `Leaf`, from a `--load-path` root, compiled
%% against the library's Crypto, in a session that holds a program's
%% Crypto, refuses it, naming the module the session holds as §11.1 names
%% a module that hides the library's, where it said Leaf was compiled
%% against another Crypto: its compiled form, which the file given to `ern
%% shell` uses, and its source, which an earlier `:load` compiled. Written
%% with the code
load_load_path_module_beside_hiding_test_() ->
    ern_harness:counted_test({waits, 4}, fun load_load_path_module_beside_hiding/0).

load_load_path_module_beside_hiding() ->
    {Leaf, App} = crypto_leaf(ern_helpers:tmp("ern_load_beside_leaf_")),
    ok = file:write_file(filename:join(App, "crypto.ern"),
                         "export fn rot13(text : String) : String = text\n"),
    ok = file:write_file(filename:join(App, "main.ern"),
                         "export fn rotated() : String = Crypto.rot13(\"abc\")\n"),
    {0, _} = ern_pty:sh("../bin/ern build " ++ App),
    {0, Given} = line_session(" --load-path " ++ Leaf ++ " " ++ filename:join(App, "main.erc"),
                              "Main.rotated()\n:load Leaf\n"),
    has(Given, <<"> \"abc\" : String\n> ", (hides_crypto(App, "crypto.erc"))/binary, "\n">>),
    [ok = file:delete(filename:join(App, Erc)) || Erc <- ["crypto.erc", "main.erc"]],
    {0, Compiled} = source_root_session(App, [Leaf], ":load Crypto\n:load Leaf\n"),
    has(Compiled, <<"> Crypto, compiled from ", (shown(App, "crypto.ern"))/binary, "\n> ",
                    (hides_crypto(App, "crypto.ern"))/binary, "\n">>).

%% A program's `crypto.ern` that exports the library Crypto's signatures
%% (Appendix G.9), so that a module compiled against the library's
%% interface finds it the same.
crypto_signatures() ->
    "export fn sha1(bytes : Bytes) : Bytes = bytes\n"
    "export fn sha256(bytes : Bytes) : Bytes = bytes\n"
    "export fn randomBytes(count : Int) : Bytes = <<>>\n"
    "export fn bitXor(left : Bytes, right : Bytes) : Bytes = left\n".

%% report §11.2, §11.1: a program's Crypto that exports the library
%% Crypto's signatures is refused all the same, whatever its interface:
%% `ern shell` given a program built a file at a time whose `main.ern` uses
%% `Leaf`, before the prompt, and `:load Leaf` in a session that holds the
%% program's Crypto, its compiled form, which the file given to `ern shell`
%% uses, and its source, which an earlier `:load` compiled. Written before
%% the code, where the shell started and each `:load` took `Leaf`
load_beside_a_module_hiding_whatever_its_interface_test_() ->
    ern_harness:counted_test({waits, 7},
                             fun load_beside_a_module_hiding_whatever_its_interface/0).

load_beside_a_module_hiding_whatever_its_interface() ->
    {Leaf, App} = crypto_leaf(ern_helpers:tmp("ern_load_leaf_signatures_")),
    ok = file:write_file(filename:join(App, "crypto.ern"), crypto_signatures()),
    ok = file:write_file(filename:join(App, "main.ern"),
                         "export fn digested() : Int =\n"
                         "    Bytes.size(Leaf.digest(\"abc\"))\n"),
    ok = file:write_file(filename:join(App, "sized.ern"),
                         "export fn sized() : Int = Bytes.size(Crypto.sha1(<<1>>))\n"),
    [{0, _} = ern_pty:sh("../bin/ern build --source-root " ++ App ++ " --load-path " ++ Leaf
                         ++ " " ++ filename:join(App, File))
     || File <- ["crypto.ern", "main.ern", "sized.ern"]],
    Given = fun(File, Inputs) ->
                    line_session(" --load-path " ++ Leaf ++ " " ++ filename:join(App, File), Inputs)
            end,
    ?assertEqual({1, <<"ern shell: ", (hides_crypto(App, "crypto.erc"))/binary, "\n">>},
                 Given("main.erc", "1\n")),
    {0, Sized} = Given("sized.erc", "Sized.sized()\n:load Leaf\n"),
    has(Sized, <<"> 1 : Int\n> ", (hides_crypto(App, "crypto.erc"))/binary, "\n">>),
    [ok = file:delete(filename:join(App, Erc)) || Erc <- ["crypto.erc", "main.erc", "sized.erc"]],
    {0, Compiled} = source_root_session(App, [Leaf], ":load Crypto\n:load Leaf\n"),
    has(Compiled, <<"> Crypto, compiled from ", (shown(App, "crypto.ern"))/binary, "\n> ",
                    (hides_crypto(App, "crypto.ern"))/binary, "\n">>).

%% report §11.2, §11.1: `:load` of `Leaf` in a session that holds a
%% program's Crypto that an earlier `:load` took from its compiled form on
%% the load path refuses it by the form's file, as `ern run` refuses it.
%% Written before the code, where the load said Leaf was compiled against
%% another Crypto, which no build mends
load_beside_a_form_hiding_a_library_test_() ->
    ern_harness:counted_test({waits, 3}, fun load_beside_a_form_hiding_a_library/0).

load_beside_a_form_hiding_a_library() ->
    Base = ern_helpers:tmp("ern_load_beside_form_"),
    {Leaf, App} = crypto_leaf(Base),
    Other = filename:join(Base, "other"),
    ok = filelib:ensure_path(Other),
    ok = file:write_file(filename:join(Other, "crypto.ern"),
                         "export fn rot13(text : String) : String = text\n"),
    {0, _} = ern_pty:sh("../bin/ern build " ++ Other),
    {0, Output} = source_root_session(App, [Other, Leaf],
                                      ":load Crypto\nCrypto.rot13(\"x\")\n:load Leaf\n"),
    has(Output, <<"> Crypto, from ", (shown(Other, "crypto.erc"))/binary, "\n> \"x\" : String\n> ",
                  (hides_crypto(Other, "crypto.erc"))/binary, "\n">>),
    lacks(Output, <<"build Leaf again">>).

%% report §4.2, §11.1: `:load Main` in a session whose `--load-path` root,
%% built where it stands, holds its own `crypto.erc` beside a `leaf.erc`
%% that uses it, loads, and `Main.main()` runs, since `Leaf` was compiled
%% against its root's Crypto and not the library's; the session's source
%% root holds `main.ern`, which uses `Leaf` alone. Written before the code,
%% where the load was refused, saying that `Leaf` names the library's
load_load_path_root_hiding_its_own_test_() ->
    ern_harness:counted_test({waits, 2}, fun load_load_path_root_hiding_its_own/0).

load_load_path_root_hiding_its_own() ->
    Base = ern_helpers:tmp("ern_load_root_own_"),
    [Root, App] = [filename:join(Base, Name) || Name <- ["lp", "app"]],
    [ok = filelib:ensure_path(Dir) || Dir <- [Root, App]],
    ok = file:write_file(filename:join(Root, "crypto.ern"),
                         "export fn mine(bytes : Bytes) : Bytes = bytes\n"),
    ok = file:write_file(filename:join(Root, "leaf.ern"),
                         "export fn digest(bytes : Bytes) : Bytes = Crypto.mine(bytes)\n"),
    {0, _} = ern_pty:sh("../bin/ern build " ++ Root),
    ok = file:write_file(filename:join(App, "main.ern"),
                         "export fn main() : Unit = Io.println(Io.show(Leaf.digest(<<1>>)))\n"),
    {0, Output} = source_root_session(App, [Root], ":load Main\nMain.main()\n"),
    has(Output, <<"> <<1>>\n">>),
    lacks(Output, <<"hides the library">>).

%% report §11.1, §11.2: in a session that holds a program's
%% Crypto, `:load` of `Top`, which uses `Zz` and `Bb` from two `--load-path`
%% roots, each compiled against the library Crypto, refuses Crypto once,
%% naming `Zz`, the first in the load path's order; and the help for `Zz`,
%% not loaded, is that refusal, since `:load Zz` would give it. Written
%% before the code, where the load said the refusal once for each form,
%% `Bb` first, and the help said `:load Zz puts it in scope`
load_hiding_named_once_test_() ->
    ern_harness:counted_test({waits, 3}, fun load_hiding_named_once/0).

load_hiding_named_once() ->
    Base = ern_helpers:tmp("ern_load_hiding_once_"),
    [R1, R2, App] = [filename:join(Base, Name) || Name <- ["r1", "r2", "app"]],
    [begin
         ok = filelib:ensure_path(Root),
         ok = file:write_file(filename:join(Root, File),
                              "export fn z(text : String) : Bytes ="
                              " Crypto.sha256(String.toUtf8(text))\n"),
         {0, _} = ern_pty:sh("../bin/ern build " ++ Root)
     end || {Root, File} <- [{R1, "zz.ern"}, {R2, "bb.ern"}]],
    ok = filelib:ensure_path(App),
    ok = file:write_file(filename:join(App, "crypto.ern"),
                         "export fn rot13(text : String) : String = text\n"),
    ok = file:write_file(filename:join(App, "top.ern"),
                         "export fn top() : Int =\n"
                         "    Bytes.size(Zz.z(\"a\")) + Bytes.size(Bb.z(\"b\"))\n"),
    {0, Output} = source_root_session(App, [R1, R2],
                                      ":load Crypto\nZz.z(\"y\")\n:load Top\n"),
    Refusal = <<(shown(App, "crypto.ern"))/binary, ": Crypto hides the library Crypto, which the"
                " module Zz names; give crypto another name\n">>,
    has(Output, <<"  | = help: ", Refusal/binary>>),
    has(Output, <<"> ", Refusal/binary, "> ">>),
    ?assertEqual(2, ern_pty:count(Output, Refusal)),
    lacks(Output, <<"module Bb names">>),
    lacks(Output, <<":load Zz puts it in scope">>).

%% Under Dir, the compiled forms of the sources Sources, each a file and its
%% text, compiled together (forms/2); the sources of Kept are then written
%% again beside them, and their compiled forms removed, so that a module of
%% Kept has its source alone.
forms_and_sources(Dir, Sources, Kept) ->
    [ok = file:write_file(filename:join(Dir, File), Text) || {File, Text} <- Sources],
    forms(Dir, [File || {File, _} <- Sources]),
    [ok = file:write_file(filename:join(Dir, File), Text)
     || {File, Text} <- Sources, lists:member(File, Kept)],
    [ok = file:delete(filename:join(Dir, filename:rootname(File) ++ ".erc")) || File <- Kept],
    ok.

%% report §11.2, §11.1: `:load` of a module with no source, Main, loads each
%% module its compiled form uses that the session has not loaded as it
%% loads the module it names, its source first: Util's source is compiled,
%% and Main's form placed after it. Where the source gives another
%% interface than the form was compiled against, the form is refused as one
%% compiled against another, and nothing is loaded. Written before the code
%% and run against the code before it, where it failed: Util was looked for
%% on the load path alone
load_a_forms_source_test_() ->
    ern_harness:counted_test({waits, 2}, fun load_a_forms_source/0).

load_a_forms_source() ->
    Dir = ern_helpers:tmp("ern_load_forms_source_"),
    Util = "export fn name() : String = \"util\"\n",
    forms_and_sources(Dir, [{"util.ern", Util},
                            {"main.ern", "export fn greet() : String = Util.name()\n"}],
                      ["util.ern"]),
    {0, Output} = source_root_session(Dir, ":load Main\nMain.greet()\n"),
    has(Output, <<"> Util, compiled from ",
                  (shown(Dir, "util.ern"))/binary,
                  "\nMain, from ", (shown(Dir, "main.erc"))/binary,
                  "\n> \"util\" : String\n">>),
    ok = file:write_file(filename:join(Dir, "util.ern"),
                         [Util, "\nexport fn other() : Int = 1\n"]),
    {0, Other} = source_root_session(Dir, ":load Main\nUtil.other()\n"),
    has(Other, <<"> Main was compiled against another Util; build"
                 " Main again\n> ">>),
    has(Other, <<"unknown name Util.other">>).

%% report §11.1, §11.2: a source under the source root at the namespace of
%% a library's module another library depends on is refused where `:load`
%% reaches it through a compiled form, as where the module loaded uses it:
%% Ansi, which the library Markdown uses, for `:load Markdown`, and for a
%% module that uses Markdown and not Ansi. The refusal is the load's only
%% answer, and nothing is loaded. Written before the code and run against
%% the code before it, where it failed: the library's module was loaded
load_hiding_through_a_form_test_() ->
    ern_harness:counted_test({waits, 2}, fun load_hiding_through_a_form/0).

load_hiding_through_a_form() ->
    Mine = "export fn mine() : String = \"mine\"\n",
    Library = ern_helpers:tmp("ern_load_hiding_library_"),
    ok = file:write_file(filename:join(Library, "ansi.ern"), Mine),
    {0, LibraryOutput} = source_root_session(Library, ":load Markdown\nMarkdown.parse(\"x\")\n"),
    has(LibraryOutput, <<"> ", (hides_ansi(Library, "ansi.ern"))/binary,
                         "\n> input 2:1:1: [unknown-name] unknown name Markdown.parse\n">>),
    Markdown = ern_helpers:tmp("ern_load_hiding_markdown_"),
    ok = file:write_file(filename:join(Markdown, "ansi.ern"), Mine),
    ok = file:write_file(filename:join(Markdown, "main.ern"),
                         "export fn count(text : String) : Int =\n"
                         "    List.size(Markdown.parse(text))\n"),
    {0, MarkdownOutput} = source_root_session(Markdown, ":load Main\nMain.count(\"x\")\n"),
    has(MarkdownOutput, <<"> ", (hides_ansi(Markdown, "ansi.ern"))/binary, "\n"
                          "> input 2:1:1: [unknown-name] unknown name Main.count\n">>).

%% report §11.2, §11.5: a source that `:load` finds through a compiled form
%% and that does not compile fails the load with the texts it fails its
%% own `:load` with, a module that does not check and one that does not
%% parse, followed by the line of the form that uses it, and nothing is
%% loaded. Written before the code and run against the code before it,
%% where it failed: Util was looked for on the load path alone. The form's
%% line was added to the test before the code that writes it
load_a_forms_source_that_fails_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_a_forms_source_that_fails/0).

load_a_forms_source_that_fails() ->
    Dir = ern_helpers:tmp("ern_load_forms_failing_"),
    forms_and_sources(Dir, [{"util.ern", "export fn name() : String = \"util\"\n"},
                            {"main.ern", "export fn greet() : String = Util.name()\n"}],
                      ["util.ern"]),
    ok = file:write_file(filename:join(Dir, "util.ern"), "export fn name() : String = 1\n"),
    {0, Output} = source_root_session(Dir, [":load Main\n:load Util\n",
                                            write_source(Dir, "util.ern",
                                                         "export fn name( : String = 1\n"),
                                            ":load Main\n:load Util\nMain.greet()\n"]),
    [_Banner, Unchecked, UncheckedAlone, _Written, Unparsed, UnparsedAlone, Unknown | _] =
        binary:split(Output, <<"\n> ">>, [global]),
    Line = <<"\nMain is not loaded, since it names Util, which failed">>,
    has(Unchecked, shown(Dir, "util.ern")),
    ?assertEqual(<<UncheckedAlone/binary, Line/binary>>, Unchecked),
    has(Unparsed, shown(Dir, "util.ern")),
    ?assertNotEqual(Unchecked, Unparsed),
    ?assertEqual(<<UnparsedAlone/binary, Line/binary>>, Unparsed),
    has(Unknown, <<"unknown name Main.greet">>).

%% report §11.2, §11.1: a source that `:load` finds through a compiled form
%% is loaded by the same rule as the module it names, what it uses found
%% so to any depth: Main's form uses Util's source, which uses Deep's form,
%% which uses Deeper's source. A cycle through a form and a source, Main's
%% form using Util's source, which uses Main, is refused as `ern build`
%% refuses one, and nothing is loaded. Written before the code and run
%% against the code before it, where it failed: Util was looked for on the
%% load path alone
load_forms_sources_to_any_depth_test_() ->
    ern_harness:counted_test({waits, 2}, fun load_forms_sources_to_any_depth/0).

load_forms_sources_to_any_depth() ->
    Dir = ern_helpers:tmp("ern_load_forms_depth_"),
    forms_and_sources(Dir, [{"deeper.ern", "export fn word() : String = \"deeper\"\n"},
                            {"deep.ern", "export fn word() : String = Deeper.word()\n"},
                            {"util.ern", "export fn name() : String = Deep.word()\n"},
                            {"main.ern", "export fn greet() : String = Util.name()\n"}],
                      ["deeper.ern", "util.ern"]),
    {0, Output} = source_root_session(Dir, ":load Main\nMain.greet()\n"),
    has(Output, <<"> Deeper, compiled from ",
                  (shown(Dir, "deeper.ern"))/binary,
                  "\nUtil, compiled from ",
                  (shown(Dir, "util.ern"))/binary,
                  "\nMain, from ", (shown(Dir, "main.erc"))/binary,
                  "\n> \"deeper\" : String\n">>),
    Cycle = ern_helpers:tmp("ern_load_forms_cycle_"),
    Util = "export fn name() : String = \"util\"\n",
    forms_and_sources(Cycle, [{"util.ern", Util},
                              {"main.ern", "export fn greet() : String = Util.name()\n"}],
                      ["util.ern"]),
    ok = file:write_file(filename:join(Cycle, "util.ern"),
                         [Util, "\nexport fn again() : String = Main.greet()\n"]),
    {0, CycleOutput} = source_root_session(Cycle, ":load Main\nMain.greet()\n"),
    has(CycleOutput, <<"> module cycle: Main, Util\n"
                       "> input 2:1:1: [unknown-name] unknown name Main.greet\n">>).

%% report §11.2, §11.1: a module a reload loads for the first time through
%% a compiled form is loaded as `:load` loads it, its source first: A's
%% changed source uses B's form, which uses C's source, and the reload
%% compiles C and A. A regression test, written after the code and run
%% against the code before it, where it failed: C was looked for on the
%% load path alone. The answer there was A's own diagnostic, that B's form
%% is stale (§11.1), which a load that places B does not give; with B's
%% form under a load path root it was `no module C on the load path`. It
%% does not cover a reload whose new module's form is refused
reload_a_forms_source_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_a_forms_source/0).

reload_a_forms_source() ->
    Dir = ern_helpers:tmp("ern_reload_forms_source_"),
    forms_and_sources(Dir, [{"c.ern", "export fn c() : String = \"c\"\n"},
                            {"b.ern", "export fn b() : String = C.c()\n"}],
                      ["c.ern"]),
    ok = file:write_file(filename:join(Dir, "a.ern"), "export fn a() : String = \"a\"\n"),
    {0, Output} = source_root_session(Dir, [":load A\nA.a()\n",
                                            write_source(Dir, "a.ern",
                                                         "export fn a() : String = B.b()\n"),
                                            ":reload\nA.a()\n"]),
    has(Output, <<"> C, compiled from ",
                  (shown(Dir, "c.ern"))/binary,
                  "\nA, compiled again\n> \"c\" : String\n">>).

%% report §11.1, §11.2: a source under the source root at the namespace of
%% a library's module another library depends on is refused where
%% `:reload` reaches it through a compiled form: Main's changed source uses
%% Markdown, whose form uses Ansi, beside a program's `ansi.ern`. The
%% refusal is the reload's only answer, nothing is reloaded, and Main
%% answers as before. A regression test, written after the code and run
%% against the code before it, where it failed: Main was compiled again
%% against the library's Ansi. It does not cover a compiled form that hides
%% a library's module
reload_hiding_through_a_form_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_hiding_through_a_form/0).

reload_hiding_through_a_form() ->
    Dir = ern_helpers:tmp("ern_reload_hiding_form_"),
    ok = file:write_file(filename:join(Dir, "ansi.ern"), "export fn mine() : String = \"mine\"\n"),
    ok = file:write_file(filename:join(Dir, "main.ern"),
                         "export fn count(text : String) : Int = 0\n"),
    {0, Output} = source_root_session(Dir, [":load Main\nMain.count(\"x\")\n",
                                            write_source(Dir, "main.ern",
                                                         "export fn count(text : String) : Int =\n"
                                                         "    List.size(Markdown.parse(text))\n"),
                                            ":reload\nMain.count(\"x\")\n"]),
    has(Output, <<"> ", (shown(Dir, "ansi.ern"))/binary,
                  ": Ansi hides the library Ansi, which the library"
                  " Markdown names; give ansi another name\n"
                  "nothing was reloaded\n"
                  "> 0 : Int\n">>).

%% report §11.2, §11.1: a module that fails does not stop the others, and
%% each module the load could not load for a module that failed is named
%% in a line of its own, as `ern build` names one, with the module it uses
%% directly: A uses B, D and E, B and D use C, C fails its check and E its
%% parse. Every failure is reported once, the parse's first, and nothing is
%% loaded; A's line says that B, which it names, is not loaded, since B was
%% itself left. Written before the code and run against the code before it,
%% where it failed: the parse's failure was the load's only answer; and its
%% check of A's line, written later, was run against the code before that,
%% where it failed too: A's line said that B failed
load_names_each_user_of_a_failed_module_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_names_each_user_of_a_failed_module/0).

load_names_each_user_of_a_failed_module() ->
    Dir = ern_helpers:tmp("ern_load_users_failed_"),
    [ok = file:write_file(filename:join(Dir, File), Text)
     || {File, Text} <- [{"a.ern", "export fn a() : Int = B.b() + D.d() + E.e()\n"},
                         {"b.ern", "export fn b() : Int = C.c()\n"},
                         {"c.ern", "export fn c() : Int = \"c\"\n"},
                         {"d.ern", "export fn d() : Int = C.c() + 1\n"},
                         {"e.ern", "export fn e( : Int = 1\n"}]],
    {0, Output} = source_root_session(Dir, ":load A\nA.a()\n"),
    [_Banner, Answer, Unknown | _] = binary:split(Output, <<"\n> ">>, [global]),
    [Parse, Check] = [binary:match(Answer, <<(shown(Dir, File))/binary, ":1:">>)
                      || File <- ["e.ern", "c.ern"]],
    ?assertMatch({0, _}, Parse),
    ?assert(Parse < Check),
    ?assertEqual(1, length(binary:matches(Answer, <<(shown(Dir, "c.ern"))/binary, ":1:">>))),
    has(Answer, <<"\nB is not loaded, since it names C, which failed"
                  "\nD is not loaded, since it names C, which failed"
                  "\nA is not loaded, since it names B, which"
                  " is not loaded">>),
    lacks(Answer, <<"compiled from">>),
    has(Unknown, <<"unknown name A.a">>).

%% report §11.2: a compiled form that uses a source that failed is not
%% loaded, and a source that uses that form is not either, each named in a
%% line of its own: Top uses Main, whose form uses Util, whose source fails
%% its check. Top's line says that Main is not loaded, since Main was itself
%% left, as `ern build` says that one is not compiled (§11.1). Written
%% before the code and run against the code before it, where it failed:
%% neither was named; and its check of Top's line, written later, was run
%% against the code before that, where it failed too: Top's line said that
%% Main failed
load_names_users_through_a_form_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_names_users_through_a_form/0).

load_names_users_through_a_form() ->
    Dir = ern_helpers:tmp("ern_load_users_form_"),
    forms_and_sources(Dir, [{"util.ern", "export fn name() : String = \"util\"\n"},
                            {"main.ern", "export fn greet() : String = Util.name()\n"}],
                      ["util.ern"]),
    ok = file:write_file(filename:join(Dir, "util.ern"), "export fn name() : String = 1\n"),
    ok = file:write_file(filename:join(Dir, "top.ern"),
                         "export fn top() : String = Main.greet()\n"),
    {0, Output} = source_root_session(Dir, ":load Top\nTop.top()\n"),
    [_Banner, Answer, Unknown | _] = binary:split(Output, <<"\n> ">>, [global]),
    ?assertMatch({0, _}, binary:match(Answer, <<(shown(Dir, "util.ern"))/binary, ":1:">>)),
    has(Answer, <<"\nMain is not loaded, since it names Util, which"
                  " failed\nTop is not loaded, since it names Main,"
                  " which is not loaded">>),
    has(Unknown, <<"unknown name Top.top">>).

%% report §11.2: where a module that a source uses is found and cannot be
%% loaded, the cause's text answers, and the source has its line: A uses
%% B, whose form stands beside no source and uses C, which is found
%% nowhere. `:load B` answers as much. Written before the code and run
%% against the code before it, where it failed: A was compiled alone, and
%% its own diagnostic, that B's form is stale (§11.1), answered
load_answers_the_cause_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_answers_the_cause/0).

load_answers_the_cause() ->
    Dir = ern_helpers:tmp("ern_load_cause_"),
    ok = file:write_file(filename:join(Dir, "c.ern"), "export fn c() : String = \"c\"\n"),
    ok = file:write_file(filename:join(Dir, "b.ern"), "export fn b() : String = C.c()\n"),
    forms(Dir, ["c.ern", "b.ern"]),
    ok = file:delete(filename:join(Dir, "c.erc")),
    ok = file:write_file(filename:join(Dir, "a.ern"), "export fn a() : String = B.b()\n"),
    {0, Output} = source_root_session(Dir, ":load A\n:load B\n"),
    Nowhere = <<"no module C, which B names, under the source root ", (shown(Dir, ""))/binary,
                " or on the load path\n">>,
    has(Output, <<"> ", Nowhere/binary,
                  "A is not loaded, since it names B, which failed\n"
                  "> ", Nowhere/binary, "> ">>),
    lacks(Output, <<"which is not there">>).

%% report §11.2, §11.5: where a source itself names a module found
%% nowhere, its own diagnostic answers, which names the module, and not
%% the line of a compiled form's module found nowhere. A regression test,
%% written after the code; it does not cover a source that also uses a
%% module that failed
load_a_source_naming_a_module_found_nowhere_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_a_source_naming_a_module_found_nowhere/0).

load_a_source_naming_a_module_found_nowhere() ->
    Dir = ern_helpers:tmp("ern_load_nowhere_"),
    ok = file:write_file(filename:join(Dir, "a.ern"), "export fn a() : String = Zed.z()\n"),
    {0, Output} = source_root_session(Dir, ":load A\n"),
    has(Output, <<"> ", (shown(Dir, "a.ern"))/binary,
                  ":1:26: [unknown-module] no module Zed under the source root or"
                  " on the load path\n">>),
    lacks(Output, <<"no module Zed, which A names">>),
    lacks(Output, <<"is not loaded">>).

%% report §11.2, §11.1: a compiled form at the namespace of a library's
%% module another library depends on is refused with the sources, before
%% any module is compiled, and its refusal is the load's only answer: a
%% program's Ansi on the load path, used by a source that has a diagnostic
%% of its own, and the same form beside the source, its own source gone.
%% Each such refusal is reported, a source's and a form's: in a root package
%% whose named package `hs_server` uses the library Base64, Main uses
%% HsServer, whose form uses Base64, beside the root package's `base64.ern`,
%% and the program's Ansi on the load path. Written before the code and run
%% against the code before it, where it failed: the source's diagnostic came
%% first, and beside the source the form was said to be stale
load_refuses_a_hiding_form_first_test_() ->
    ern_harness:counted_test({waits, 4}, fun load_refuses_a_hiding_form_first/0).

load_refuses_a_hiding_form_first() ->
    Uses = "export fn mine() : String = Ansi.mine()\nexport fn bad() : Int = \"x\"\n",
    Dir = ern_helpers:tmp("ern_load_hiding_form_"),
    [Source, Library] = [filename:join(Dir, Leaf) || Leaf <- ["src", "lib"]],
    [ok = filelib:ensure_path(Path) || Path <- [Source, Library]],
    ansi_form(Library),
    ok = file:write_file(filename:join(Source, "main.ern"), Uses),
    {0, Output} = source_root_session(Source, [Library], ":load Main\n1\n"),
    has(Output, <<"> ", (hides_ansi(Library, "ansi.erc"))/binary,
                  "\n> 1 : Int\n">>),
    Beside = ern_helpers:tmp("ern_load_hiding_form_beside_"),
    ansi_form(Beside),
    ok = file:write_file(filename:join(Beside, "main.ern"), Uses),
    {0, BesideOutput} = source_root_session(Beside, ":load Main\n1\n"),
    has(BesideOutput, <<"> ", (hides_ansi(Beside, "ansi.erc"))/binary,
                        "\n> 1 : Int\n">>),
    Pkg = base64_package(filename:join(Dir, "both")),
    ok = file:write_file(filename:join(Pkg, "src/base64.ern"),
                         "export fn mine() : String = \"mine\"\n"),
    ok = file:write_file(filename:join(Pkg, "src/main.ern"),
                         [Uses, "export fn decoded(text : String) : Option(Bytes) =\n"
                                "    HsServer.decoded(text)\n"]),
    {0, BothOutput} = line_session(" --package-dir " ++ Pkg ++ " --source-root "
                                   ++ filename:join(Pkg, "src") ++ " --load-path " ++ Library,
                                   ":load Main\n1\n"),
    has(BothOutput, <<"> ", (hides_base64(Pkg))/binary, "\n",
                      (hides_ansi(Library, "ansi.erc"))/binary,
                      "\n> 1 : Int\n">>).

%% report §11.2: a compiled form refused as one compiled against another
%% interface fails, and a source that uses it is named in a line of its
%% own: Top uses Main, whose form was compiled against another Util than
%% Util's source gives. Written before the code and run against the code
%% before it, where it failed: Top was compiled, and the refusal was the
%% load's only answer
load_names_users_of_a_refused_form_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_names_users_of_a_refused_form/0).

load_names_users_of_a_refused_form() ->
    Dir = ern_helpers:tmp("ern_load_users_refused_"),
    Util = "export fn name() : String = \"util\"\n",
    forms_and_sources(Dir, [{"util.ern", Util},
                            {"main.ern", "export fn greet() : String = Util.name()\n"}],
                      ["util.ern"]),
    ok = file:write_file(filename:join(Dir, "util.ern"),
                         [Util, "\nexport fn other() : Int = 1\n"]),
    ok = file:write_file(filename:join(Dir, "top.ern"),
                         "export fn top() : String = Main.greet()\n"),
    {0, Output} = source_root_session(Dir, ":load Top\nTop.top()\n"),
    has(Output, <<"> Main was compiled against another Util; build"
                  " Main again\nTop is not loaded, since it names"
                  " Main, which failed\n> ">>),
    has(Output, <<"unknown name Top.top">>).

%% report §11.2: a module a reload loads for the first time from its
%% compiled form is refused as `:load` refuses it, compiled against
%% another interface of a module it uses than the session holds, and the
%% module that uses it is named in a line of its own: A's changed source
%% uses Main, whose form was compiled against another Util than Util's
%% source gives. Nothing is reloaded, and A answers as before. A
%% regression test, written after the code and run against the code
%% before it, where it failed: the reload installed Main's form. It does
%% not cover a form refused for another standard library
reload_names_users_of_a_refused_form_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_names_users_of_a_refused_form/0).

reload_names_users_of_a_refused_form() ->
    Dir = ern_helpers:tmp("ern_reload_users_refused_"),
    Util = "export fn name() : String = \"util\"\n",
    forms_and_sources(Dir, [{"util.ern", Util},
                            {"main.ern", "export fn greet() : String = Util.name()\n"}],
                      ["util.ern"]),
    ok = file:write_file(filename:join(Dir, "util.ern"),
                         [Util, "\nexport fn other() : Int = 1\n"]),
    ok = file:write_file(filename:join(Dir, "a.ern"), "export fn a() : String = \"a\"\n"),
    {0, Output} = source_root_session(Dir, [":load A\n",
                                            write_source(Dir, "a.ern",
                                                         "export fn a() : String ="
                                                         " Main.greet()\n"),
                                            ":reload\nA.a()\n"]),
    has(Output, <<"> Main was compiled against another Util; build"
                  " Main again\nA is not loaded, since it names"
                  " Main, which failed\nnothing was reloaded\n"
                  "> \"a\" : String\n">>).

%% report §11.2, §11.1: a cycle is the failure of the modules in it,
%% reported once, and a module that uses one of them is named in a line of
%% its own: Top uses Util, whose source uses Main, whose form uses Util.
%% Written before the code and run against the code before it, where it
%% failed: Top's line said that Util does not compile
load_names_users_of_a_cycle_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_names_users_of_a_cycle/0).

load_names_users_of_a_cycle() ->
    Dir = ern_helpers:tmp("ern_load_users_cycle_"),
    Util = "export fn name() : String = \"util\"\n",
    forms_and_sources(Dir, [{"util.ern", Util},
                            {"main.ern", "export fn greet() : String = Util.name()\n"}],
                      ["util.ern"]),
    ok = file:write_file(filename:join(Dir, "util.ern"),
                         [Util, "\nexport fn again() : String = Main.greet()\n"]),
    ok = file:write_file(filename:join(Dir, "top.ern"), "export fn top() : String = Util.name()\n"),
    {0, Output} = source_root_session(Dir, ":load Top\nTop.top()\n"),
    has(Output, <<"> module cycle: Main, Util\n"
                  "Top is not loaded, since it names Util, which"
                  " failed\n> input 2:1:1: [unknown-name] unknown name"
                  " Top.top\n">>).

%% report §11.2: a reload reports a module that fails, and one that uses a
%% module not loaded, as `:load` reports it: A's changed source uses B, a
%% module new to the session, which uses C, whose source fails its check,
%% and A's line says that B is not loaded. Nothing is reloaded. Written
%% before the code and run against the code before it, where it failed:
%% the lines said that C and B do not compile; and its check of A's line,
%% written later, was run against the code before that, where it failed
%% too: A's line said that B failed
reload_names_users_of_a_failed_module_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_names_users_of_a_failed_module/0).

reload_names_users_of_a_failed_module() ->
    Dir = ern_helpers:tmp("ern_reload_users_failed_"),
    ok = file:write_file(filename:join(Dir, "a.ern"), "export fn a() : Int = 1\n"),
    ok = file:write_file(filename:join(Dir, "b.ern"), "export fn b() : Int = C.c()\n"),
    ok = file:write_file(filename:join(Dir, "c.ern"), "export fn c() : Int = \"c\"\n"),
    {0, Output} = source_root_session(Dir, [":load A\n",
                                            write_source(Dir, "a.ern",
                                                         "export fn a() : Int = B.b()\n"),
                                            ":reload\nA.a()\n"]),
    has(Output, <<"\nB is not loaded, since it names C, which failed\n"
                  "A is not loaded, since it names B, which is not loaded\n"
                  "nothing was reloaded\n> 1 : Int\n">>),
    ?assertEqual(1, length(binary:matches(Output, <<(shown(Dir, "c.ern"))/binary, ":1:">>))).

%% report §11.2: `:load` answers a line for the module it names and for
%% each module it took whose source the source root holds, and none for a
%% compiled form one of them uses whose source it does not hold: C uses
%% Lib's form on the load path. `:reload` answers a line for each module it
%% compiled again, the line `:load` gives a module it loads for the first
%% time, B, and none for one it takes from a compiled form, Other. A
%% regression test, written after the code; it does not cover a reload
%% whose new module's form is beside its source
load_and_reload_answer_lines_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_and_reload_answer_lines/0).

load_and_reload_answer_lines() ->
    Dir = ern_helpers:tmp("ern_answer_lines_"),
    [Source, Library] = [filename:join(Dir, Leaf) || Leaf <- ["src", "lib"]],
    [ok = filelib:ensure_path(Path) || Path <- [Source, Library]],
    ok = file:write_file(filename:join(Library, "lib.ern"), "export fn lib() : Int = 1\n"),
    ok = file:write_file(filename:join(Library, "other.ern"), "export fn other() : Int = 2\n"),
    forms(Library, ["lib.ern", "other.ern"]),
    ok = file:write_file(filename:join(Source, "c.ern"), "export fn c() : Int = Lib.lib()\n"),
    ok = file:write_file(filename:join(Source, "a.ern"), "export fn a() : Int = 3\n"),
    ok = file:write_file(filename:join(Source, "b.ern"), "export fn b() : Int = 4\n"),
    {0, Output} = source_root_session(Source, [Library],
                                      [":load C\n:load A\n",
                                       write_source(Source, "a.ern",
                                                    "export fn a() : Int ="
                                                    " B.b() + Other.other()\n"),
                                       ":reload\nA.a()\n"]),
    has(Output, <<"> C, compiled from ",
                  (shown(Source, "c.ern"))/binary,
                  "\n> A, compiled from ">>),
    has(Output, <<"> B, compiled from ",
                  (shown(Source, "b.ern"))/binary,
                  "\nA, compiled again\n> 6 : Int\n">>).

%% report §11.1, §11.2: a module that uses, through the load path, a module
%% that uses it is a cycle, which `:load` refuses as `ern build` refuses
%% one, naming the two, and loads nothing: the module from its source, and
%% the other from its compiled form alone. A regression test, written after
%% the fix: the first was loaded, and the second never ended. B is compiled
%% against a form of A that does not use it, since `ern build` refuses the
%% cycle where it reads A's that does
load_path_cycle_test_() ->
    ern_harness:counted_test({waits, 5}, fun load_path_cycle/0).

load_path_cycle() ->
    Dir = ern_helpers:tmp("ern_load_path_cycle_"),
    [Library, Source, Build, Earlier] =
        [filename:join(Dir, Leaf) || Leaf <- ["lib", "src", "build", "earlier"]],
    [ok = filelib:ensure_path(Path) || Path <- [Library, Source, Build, Earlier]],
    Twice = "export fn twice(x : Int) : Int = x * 2\n",
    ok = file:write_file(filename:join(Library, "b.ern"), Twice),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Library ++ " " ++ Library),
    ok = file:write_file(filename:join(Source, "a.ern"), "export fn four() : Int = B.twice(2)\n"),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Source ++ " --build-root " ++ Build
                        ++ " --load-path " ++ Library ++ " " ++ Source),
    %% B compiled again, against an earlier A, which the A of the build
    %% uses in turn
    ok = file:write_file(filename:join(Earlier, "a.ern"), "export fn four() : Int = 4\n"),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Earlier ++ " " ++ Earlier),
    ok = file:write_file(filename:join(Library, "b.ern"),
                         [Twice, "\nexport fn eight() : Int = A.four() * 2\n"]),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Library ++ " --load-path " ++ Earlier
                        ++ " " ++ Library),
    {0, Output} = source_root_session(Source, [Library, Build],
                                      ":load A\nA.four()\n:load B\nB.eight()\n1 + 1\n"),
    ?assertEqual(2, length(binary:matches(Output, <<"> module cycle: A, B\n">>))),
    [has(Output, Text)
     || Text <- [<<"unknown name A.four">>, <<"unknown name B.eight">>, <<"> 2 : Int">>]].

%% report §11.2, §8.4: `ern shell --libs-dir dir` adds the `ebin` of each
%% application under `dir`, so that a `foreign fn` declared at the prompt
%% finds its module there; a shell with no file, whose load path the
%% options alone give, as a file's is given by ern_cli_tests' libs_dir
libs_dir_in_the_shell_test_() ->
    ern_harness:counted_test({waits, 1}, fun libs_dir_in_the_shell/0).

libs_dir_in_the_shell() ->
    Dir = ern_helpers:tmp("ern_libs_dir_"),
    Erlang = filename:join(Dir, "ern_shell_libs_helper.erl"),
    ok = file:write_file(Erlang, "-module(ern_shell_libs_helper).\n-export([twice/1]).\n"
                                 "twice(N) -> 2 * N.\n"),
    Ebin = filename:join([Dir, "lib", "helper-1.0", "ebin"]),
    ok = filelib:ensure_path(Ebin),
    {ok, _} = compile:file(Erlang, [{outdir, Ebin}]),
    {0, Output} = line_session(" --libs-dir " ++ filename:join(Dir, "lib"),
                               "foreign fn twice(n : Int) : Int ="
                               " \"ern_shell_libs_helper:twice/1\"\ntwice(21)\n"),
    has(Output, <<"> 42 : Int\n">>).

%% report §11.2, Appendix G: a shell's load path ends with the build of
%% each library of the toolchain's own, so that `:load Json`, a library
%% the shell itself does not use, loads it with no `--load-path`. Written
%% after the code, so a regression test
libraries_in_the_shell_test_() ->
    ern_harness:counted_test({waits, 1}, fun libraries_in_the_shell/0).

libraries_in_the_shell() ->
    Dir = ern_helpers:tmp("ern_libraries_"),
    {0, Output} = line_session_in(Dir, "",
                                  ":load Json\nJson.format(Json.Array([Json.Integer(1)]))\n"),
    has(Output, <<"> Json, from ">>),
    has(Output, <<"build/libs/json/json.erc\n">>),
    has(Output, <<"> \"[1]\\n\" : String\n">>).

%% report §4.4, §11.4: the shell's two mailbox types its entry points
%% receive, `ShellMsg` and `LocalMsg`, are exported as abstract types, so
%% that the module's page names each with what it is and shows no
%% constructor
mailbox_types_documented_test_() ->
    ern_harness:counted_test({waits, 1}, fun mailbox_types_documented/0).

mailbox_types_documented() ->
    {0, Page} = ern_pty:sh("../bin/ern doc ../src/shell/ernest/shell.ern"),
    [has(Page, <<"## Ernest.Shell.", Name/binary, "\n\n```ernest\n"
                 "abstract type ", Name/binary, "\n```\n\n",
                 About/binary>>)
     || {Name, About} <- [{<<"ShellMsg">>, <<"What the session is told (report ">>},
                          {<<"LocalMsg">>, <<"What the local half is told,">>}]],
    lacks(Page, [<<"Typed(">>, <<"Attached(">>]).

%% report §11.2: the commands the list of its part *Commands* names are the
%% shell's own list, `Ernest.Shell.Command.commands`, each once; a mirror, a
%% list that lives in the code and in the report (docs/development.md,
%% *Lists in two places*)
commands_mirror_test() ->
    {ok, Report} = file:read_file("../report/shell.md"),
    [_, Rest] = binary:split(Report, <<"\n#### 11.2.3 Commands\n">>),
    [Paragraph | _] = binary:split(Rest, <<"\n#### ">>),
    {match, Listed} = re:run(Paragraph, "^- `:([a-z]+)", [multiline, global,
                                                         {capture, all_but_first, binary}]),
    {ok, Source} = file:read_file("../src/shell/ernest/shell/command.ern"),
    [_, AfterList] = binary:split(Source, <<"export fn commands() : List(Command) =">>),
    [List | _] = binary:split(AfterList, <<")]\n">>),
    {match, Named} = re:run(List, "Command\\(name = \"([a-z]+)\"",
                            [global, {capture, all_but_first, binary}]),
    ?assertEqual(lists:sort(lists:append(Named)), lists:sort(lists:append(Listed))).

%% report §11.2, Appendix E.21, §6.5: the shell is a subscriber of
%% Process.subscribeFaults. An input that faults at its `receive`, an
%% adapted address's function having faulted on the message it waits for,
%% answers with the fault rather than waiting for a `Done` that never comes;
%% a restart is reported as one, and the end after it; `:faults` keeps both,
%% each line its time first as `ern run` stamps a line (the log's *The
%% Review's Decisions*, written with the time); a binding `:load` evaluates
%% is reported by `:load` alone. A regression test for the move off the
%% front end's watcher; it does not cover a process `:reload` ends. The
%% input that spawns the restarting process waits for its end, so that
%% `:faults` comes after both faults: sent at once, it came first under the
%% host's modified timing
fault_subscriber_test_() ->
    ern_harness:counted_test({waits, 1}, fun fault_subscriber/0).

fault_subscriber() ->
    Dir = ern_helpers:tmp("ern_fault_subscriber_"),
    ok = file:write_file(filename:join(Dir, "bad.ern"),
                         "export let zero = List.size([])\nexport let boom = 1 / zero\n"),
    {0, Output} = source_root_session(Dir, ["{ send(adapted(self(), fn(x) = x / List.size([])), 1);"
                                            " receive { n -> n } }\n",
                                            "1 + 1\n",
                                            "let r = restarting(RestartLimit(restarts = 1,"
                                            " within = 60000),"
                                            " fn() = Io.println(Int.toString("
                                            "1 / List.size([]))))\n",
                                            "{ let _ = spawnMonitored(r, fn(d) = d);"
                                            " receive { d -> d } }\n",
                                            ":faults\n",
                                            ":load Bad\n"]),
    %% the input's fault, its trace beneath it, a frame a line
    ?assertMatch({match, _}, re:run(Output, "> fault: division by zero\n(    [^\n]*\n)*> 2 : Int")),
    %% the process is spawned by the fourth input; each fault is reported
    %% with its trace beneath it and listed by `:faults` without it
    Unnumbered = ern_helpers:unnumbered(Output),
    [?assertEqual({2, 1}, {ern_pty:count(Unnumbered, <<Line/binary, "\n">>),
                           ern_pty:count(Unnumbered, <<Line/binary, "\n    ">>)})
     || Line <- [<<"the process <process.N> of $Session1.input 4:1 faulted, restarted: division"
                   " by zero">>,
                 <<"the process <process.N> of $Session1.input 4:1 faulted: division by zero">>]],
    Stamp = "^(?:> )?[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\\.[0-9]{3}Z ",
    [?assertMatch({match, _}, re:run(Unnumbered, Stamp ++ Line ++ "$", [multiline]))
     || Line <- ["the process <process\\.N> of \\$Session1\\.input 4:1 faulted, restarted:"
                 " division by zero",
                 "the process <process\\.N> of \\$Session1\\.input 4:1 faulted: division by"
                 " zero"]],
    has(Output, <<"Bad.boom:2 faulted">>),
    lacks(Output, <<"Ernest.Shell.load">>).

%% report §11.2, §7.3, Appendix E.21: an input that faults answers with
%% `fault:` and its cause, and beneath them its trace, a frame a line
%% indented by four spaces, as `ern run` prints a fault's: the host's
%% frame, the function the session declares, by its name and line, and the
%% input's own expression, by its count. A regression test, written after
%% the code: the input's fault came with its cause alone. It does not cover
%% a binding a `:load` evaluates, whose refusal names its cause alone
input_fault_trace_test_() ->
    ern_harness:counted_test({waits, 1}, fun input_fault_trace/0).

input_fault_trace() ->
    {0, Output} = line_session("fn f(n : Int) : Int = 1 + 10 / n\nf(0) + 1\n1 + 1\n"),
    ?assertMatch({match, _}, re:run(Output, "^> fault: division by zero\n    [^\n]*div[^\n]*\n"
                                            "    \\$Session1\\.f:1\n"
                                            "    \\$Session1\\.input 2:1\n> 2 : Int$",
                                    [multiline])).

%% report §11.2, §7.3: a fault's line writes its spawn site as its cause is
%% written, each control character as the escape a literal writes for it,
%% so that a site a peer's spawn frame carries cannot forge a line; the
%% site here is given through the runtime's own spawn, which a peer's spawn
%% reaches. A regression test, written after the code: a peer's site went
%% into the line as it came. It does not cover the line a node writes of
%% such a fault, which is the runtime's
site_escaped_test_() ->
    ern_harness:counted_test({waits, 1}, fun site_escaped/0).

site_escaped() ->
    {0, Output} =
        line_session(["foreign fn spawnAt(f : () -> Unit, site : String) : Address(Never) =",
                      " \"ern_rt:spawn/2\"\n",
                      "{ let forged = spawnAt(fn() = fault(\"boom\"), \"a\\nb\");",
                      " monitor(Process.fromAddress(forged), fn(down) = down);",
                      " receive { down -> down.site } }\n",
                      "1 + 1\n"]),
    has(Output, <<"a\\nb faulted: boom">>),
    lacks(Output, <<"a\nb faulted">>).

%% report §11.2: `:set rows n` gives the live region n rows, which `:set`
%% shows among the settings, and `output` names no setting, `:output`
%% being where programs write. A regression test, written after the code:
%% the setting was `:set output n`. It covers line mode, where the rows
%% are shown and not used; the region's rows at a terminal are
%% `Ernest.Shell.Region`'s tests'
set_rows_test_() ->
    ern_harness:counted_test({waits, 1}, fun set_rows/0).

set_rows() ->
    {0, Output} = line_session(":set rows 3\n:set\n:set output 3\n"),
    has(Output, <<"length 100\nrows 3\ntiming off\n">>),
    has(Output, <<":set takes depth, length, rows or timing">>).

%% report §4.2, §11.2: at the prompt a qualified name unknown under the
%% namespace of a loaded module that hides a library's has the help that
%% names the two, the module by the file it was loaded from, its compiled
%% form or the source that form was compiled from, a nested name among
%% them; where no such module is loaded, `:load` is the answer, as §11.2
%% gives it. Written before the code, which gave the `:load` answer alone
library_hidden_help_test_() ->
    ern_harness:counted_test({waits, 4}, fun library_hidden_help/0).

library_hidden_help() ->
    Dir = ern_helpers:tmp("ern_library_hidden_"),
    Lib = filename:join(Dir, "lib"),
    ok = filelib:ensure_path(Lib),
    ok = file:write_file(filename:join(Lib, "json.ern"), "export fn mine() : Int = 1\n"),
    {0, _} = ern_pty:sh("cd " ++ Lib ++ " && " ++ filename:absname("../bin/ern")
                        ++ " build json.ern"),
    Help = fun(File) ->
               iolist_to_binary(["  | = help: Json here is ", File, ", which hides the library"
                                 " Json; give it another name to reach the library's\n"])
           end,
    {0, Unloaded} = line_session_in(Lib, "", "Json.Pretty.nosuch\n"),
    has(Unloaded, <<"  | = help: :load Json puts it in scope\n">>),
    {0, Loaded} = line_session_in(Lib, "", ":load Json\nJson.encode\nJson.Pretty.nosuch\n"),
    ?assertEqual(2, length(binary:matches(Loaded, Help("json.ern")))),
    ok = file:delete(filename:join(Lib, "json.ern")),
    {0, Compiled} = line_session_in(Dir, " --load-path lib", ":load Json\nJson.encode\n"),
    has(Compiled, Help("lib/json.erc")).

%% report §4.2, §11.2: at the prompt the help that names a module hiding a
%% library's is left out where the session loaded the module from a
%% compiled form and another compiled form of it now stands first on the
%% load path, which the help would name in place of the one loaded. A
%% regression test: the help named the form written since
library_hidden_help_left_out_test_() ->
    ern_harness:counted_test({waits, 3}, fun library_hidden_help_left_out/0).

library_hidden_help_left_out() ->
    Dir = ern_helpers:tmp("ern_library_hidden_left_out_"),
    [First, Lib, Other] = [filename:join(Dir, Leaf) || Leaf <- ["first", "lib", "other"]],
    [ok = filelib:ensure_path(Root) || Root <- [First, Lib, Other]],
    [begin
         ok = file:write_file(filename:join(Root, "json.ern"),
                              ["export fn mine() : Int = ", Value, "\n"]),
         {0, _} = ern_pty:sh("cd " ++ Root ++ " && " ++ filename:absname("../bin/ern")
                             ++ " build json.ern"),
         ok = file:delete(filename:join(Root, "json.ern"))
     end || {Root, Value} <- [{Lib, "1"}, {Other, "2"}]],
    Later = filename:join(Other, "json.erc"),
    {0, Output} =
        line_session_in(Dir, " --load-path first --load-path lib",
                        [":load Json\nJson.encode\n",
                         "Fs.copy(Path(\"", Later, "\"), Path(\"",
                         filename:join(First, "json.erc"), "\"), 2000)\n",
                         "Json.encode\nJson.mine()\n"]),
    ?assertEqual(1, length(binary:matches(Output, <<"which hides the library Json">>))),
    has(Output, <<"lib/json.erc, which hides the library Json">>),
    lacks(Output, <<"first/json.erc">>),
    has(Output, <<"> 1 : Int">>).

%% report §11.2: `:load` refuses a compiled form on the load path that
%% holds another module than its path names as `ern run` refuses it,
%% naming the file from the working directory and the module it holds, and
%% loads nothing. A regression test, written after the fix (the integration
%% of the full review's fixes found the shell's refusal in words of its
%% own); it does not cover such a file beside a module's source, which is
%% passed over for the source.
held_another_test_() ->
    ern_harness:counted_test({waits, 2}, fun held_another/0).

held_another() ->
    Dir = ern_helpers:tmp("ern_held_another_"),
    Misplaced = held_another_on(Dir),
    {0, Output} = line_session(" --load-path " ++ Dir ++ "/lp",
                               ":load Geo.Shape\n:browse Geo.Shape\n"),
    Refusal = list_to_binary(ern_job:shown(Misplaced) ++ " holds Extra.Thing, not Geo.Shape;"
                             " remove it, and build Geo.Shape from its source root\n"),
    has(Output, <<"> ", Refusal/binary>>),
    lacks(Output, <<"double">>).

%% Under Dir, a load path lp/ whose geo/shape.erc, answered, is the
%% compiled form of Extra.Thing, built from Dir's src/.
held_another_on(Dir) ->
    ok = filelib:ensure_path(filename:join([Dir, "src", "extra"])),
    ok = file:write_file(filename:join([Dir, "src", "extra", "thing.ern"]),
                         "export fn double(n : Int) : Int = n * 2\n"),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Dir ++ "/src --build-root "
                        ++ Dir ++ "/build " ++ Dir ++ "/src"),
    Misplaced = filename:join([Dir, "lp", "geo", "shape.erc"]),
    ok = filelib:ensure_dir(Misplaced),
    {ok, _} = file:copy(filename:join([Dir, "build", "extra", "thing.erc"]), Misplaced),
    Misplaced.

%% report §11.2: a name of a module whose compiled form on the load path
%% holds another module is answered with no `:load` that puts it in scope,
%% since `:load` refuses that form. A regression test, written after the
%% fix: the help said `:load Geo.Shape puts it in scope`, which `:load`
%% then refused. It does not cover a form the host will not load, which
%% the same check answers.
held_another_help_test_() ->
    ern_harness:counted_test({waits, 2}, fun held_another_help/0).

held_another_help() ->
    Dir = ern_helpers:tmp("ern_held_another_help_"),
    _ = held_another_on(Dir),
    {0, Output} = line_session(" --load-path " ++ Dir ++ "/lp",
                               "Geo.Shape.double(1)\n:doc Geo.Shape.double\n"),
    has(Output, <<"Geo.Shape.double">>),
    lacks(Output, <<"puts it in scope">>).

%% report §11.2, §11.4, §4.5: `:doc` of a member of a module's type shows it
%% as the module's page shows it, headed by its form with each operand
%% written as its type, in the form a program writes, its parameters named.
%% A regression test, written after the code: the member's parameters were
%% sought in the compiled module of `Shape.Point`, which is none, and its
%% declaration was shown by its type alone; and the member was shown as a
%% call of its qualified name, which the language refuses. It does not
%% cover `Shift-Tab`, which reads the same page
member_doc_test_() ->
    ern_harness:counted_test({waits, 1}, fun member_doc/0).

member_doc() ->
    Dir = ern_helpers:tmp("ern_member_doc_"),
    ok = file:write_file(filename:join(Dir, "shape.ern"),
                         ["export type Point = Point(x : Int, y : Int)\n\n",
                          "/// Orders two points by x.\n",
                          "export fn Point.compare(left : Point, right : Point) : Ordering =\n",
                          "    compare(left.x, right.x)\n"]),
    {0, Output} = source_root_session(Dir, ":load Shape\n:doc Shape.Point.compare\n"),
    has(Output, <<"> compare(Shape.Point, Shape.Point)\n\n"
                  "    compare(left, right) : Ordering\n\n"
                  "Orders two points by x.">>).

%% report §11.2: what a `let` at the prompt binds is documented by its name
%% and its type, a function value having no parameters a declaration
%% names, though it shadows a prelude function. A regression test, written
%% after the code: it took the prelude function's parameter names,
%% `kill(process : Int) : Int`. It does not cover `Shift-Tab`, which reads
%% the same names
shadowing_let_documented_test_() ->
    ern_harness:counted_test({waits, 1}, fun shadowing_let_documented/0).

shadowing_let_documented() ->
    {0, Output} = line_session("let kill = fn(x : Int) = x + 1\n:doc kill\n"),
    has(Output, <<"> kill\n\n    kill : (Int) -> Int\n">>),
    lacks(Output, <<"process">>).

%% report §11.2: a name of a module whose `:load` was refused is answered
%% with the refusal's first line, and not with the `:load` just refused,
%% until a `:load` of it is not refused. A regression test, written after
%% the code: the help proposed `:load Settings puts it in scope`, the
%% command that had just failed
refused_load_help_test_() ->
    ern_harness:counted_test({waits, 1}, fun refused_load_help/0).

refused_load_help() ->
    Dir = ern_helpers:tmp("ern_refused_load_help_"),
    ok = file:write_file(filename:join(Dir, "settings.ern"),
                         "export let limit : Int = 1 / List.size([])\n"),
    {0, Output} = source_root_session(Dir, [":load Settings\nSettings.limit\n",
                                            write_source(Dir, "settings.ern",
                                                         "export let limit : Int = 3\n"),
                                            ":load Settings\nSettings.limit\n"]),
    has(Output, <<"help: :load Settings was refused:"
                  " Settings.limit:1 faulted: division by zero;"
                  " nothing was loaded\n">>),
    lacks(Output, <<"puts it in scope">>),
    has(Output, <<"> 3 : Int\n">>).

%% report §11.2, §12.1: the shell shows each byte a program writes that is
%% not UTF-8 as U+FFFD, a character cut across two writes whole, and text
%% as UTF-8 whatever the host's locale
shown_bytes_test_() ->
    ern_harness:counted_test({waits, 1}, fun shown_bytes/0).

shown_bytes() ->
    {0, Output} = fed(alone("LANG=C ../bin/ern shell"),
                      "Io.write(<<104, 255, 105, 10>>)\nIo.write(<<195>>)\n"
                      "Io.write(<<169, 10>>)\nIo.println(\"h\\u{e9}\")\n"),
    has(Output, <<"h", 16#fffd/utf8, "i\n">>),
    has(Output, <<"> ", 16#e9/utf8, "\n">>),
    has(Output, <<"h", 16#e9/utf8, "\n">>).

%% report §11.2: line mode passes a program's write through, so where no
%% character of the last write waits the screen shows the write as it came:
%% the host's high-water mark, read before a write of 20 MB and after it,
%% grows by the write and not by a copy, held under one and a half times
%% the write. A regression test: the screen joined every write to the
%% bytes of a cut character, none among them, a copy of the write, and the
%% mark grew by twice the write
write_shown_uncopied_test_() ->
    ern_harness:counted_test({waits, 1}, fun write_shown_uncopied/0).

write_shown_uncopied() ->
    Size = 20000000,
    Mark = "match Fs.read(Path(\"/proc/self/status\"), 1000) {"
           " Right(bytes) -> Io.write(bytes) | Left(_) -> Unit }\n",
    {0, Output} = line_session([Mark, "Io.write(Bytes.repeat(<<65>>, ",
                                integer_to_list(Size), "))\n", Mark]),
    {match, [[Before], [After]]} = re:run(Output, <<"VmHWM:\\s+([0-9]+) kB">>,
                                          [global, {capture, all_but_first, binary}]),
    Grown = (binary_to_integer(After) - binary_to_integer(Before)) * 1024,
    ?assertMatch(Small when Small < Size * 3 div 2, Grown).

%% report §9, §11.2: `:doc` finds a prelude name's documentation, a
%% function, a type, and a value, and still finds an operation
%% in its type's module. A regression test: the prelude had none, and `:doc
%% monitor` said "no documentation". Report §11.4: a member's page shows it
%% in the form a program writes, headed by its form with each operand
%% written as its type; a regression test: the page showed a call of
%% `Int.compare`, which the language refuses
prelude_doc_test_() ->
    ern_harness:counted_test({waits, 1}, fun prelude_doc/0).

prelude_doc() ->
    {0, Output} = line_session(":doc monitor\n:doc Down\n:doc restarting\n:doc Int.compare\n"),
    has(Output, <<"> monitor\n\n    monitor(process : Process, wrap : ">>),
    has(Output, <<"type Down = Down(process : Process, reason : Reason">>),
    has(Output, <<"> restarting\n">>),
    has(Output, <<"> compare(Int, Int)\n\n"
                  "    compare(left, right) : Ordering\n">>),
    lacks(Output, <<"Int.compare(">>),
    lacks(Output, <<"no documentation">>).

%% report §11.2, §11.5: an input that is one name has its type printed as
%% the declaration writes it, under the declaration's variable names, asked
%% for with `:type` or evaluated; any other expression prints its own type.
%% A regression test: `:type Io.readLine` printed `with e` where `:browse Io`
%% printed `with m`
one_name_type_test_() ->
    ern_harness:counted_test({waits, 1}, fun one_name_type/0).

one_name_type() ->
    {0, Output} = line_session(":type Io.readLine\n:type spawn\nIo.readLine\n"
                               ":type List.map([1], fn(x) = x)\n"),
    has(Output, <<"Io.readLine : () -> Option(String)\n">>),
    has(Output, <<"spawn : (() -> Unit receiving n) -> Address(n)\n">>),
    has(Output, <<"<function> : () -> Option(String)\n">>),
    has(Output, <<"List.map([1], fn(x) = x) : List(Int)\n">>).

%% report §11.5, §11.2: a prelude type a session's type hides prints as
%% `Prelude.x`, in a diagnostic and in `:type`, and the session's plain. A
%% regression test: the two printed alike
session_hides_a_prelude_type_test_() ->
    ern_harness:counted_test({waits, 1}, fun session_hides_a_prelude_type/0).

session_hides_a_prelude_type() ->
    {0, Output} = line_session("type Option(a) = Nothing | Some(a)\n"
                               "let x : Int = Prelude.Some(1)\n"
                               "fn f(o : Prelude.Option(Int)) : Option(Int) = Nothing\n"
                               ":type f\n"),
    has(Output, <<"expected Int, found Prelude.Option(Int)\n">>),
    has(Output, <<"f : (Prelude.Option(Int)) -> Option(Int)\n">>).

%% report §11.2, §3.11: `:type` of one of the five primitives prints
%% `a primitive: called where it is named` on a second line, and of
%% `Code.running` what its variables are; of another name, and of a call of
%% a primitive, whose value is no primitive, it prints the type alone
primitive_type_test_() ->
    ern_harness:counted_test({waits, 1}, fun primitive_type/0).

primitive_type() ->
    {0, Output} = line_session(":type Peer.spawn\n:type Peer.spawnMonitored\n"
                               ":type Peer.compute\n:type Peer.computeAnywhere\n"
                               ":type Code.running\n:type spawn\n"
                               "fn f() : Unit = Unit\n:type Peer.spawn(\"p\", f, 10)\n"),
    ?assertEqual(4, ern_pty:count(Output, <<"\na primitive: called where it is named\n">>)),
    has(Output, <<"Code.running : (a) -> List(Address(m))\n"
                  "a primitive: called where it is named; a is the name"
                  " of a top-level `fn` and m its mailbox type\n">>),
    has(Output, <<"spawn : (() -> Unit receiving n) -> Address(n)\n> ">>),
    has(Output, <<"Peer.spawn(\"p\", f, 10) : Either(Io.Error,"
                  " Address(Never))\n> ">>).

%% report §11.2, §11.4: every name that completes after `:doc` has
%% documentation. A constructor's is its type's, the prelude's, the
%% session's, and a loaded module's alike; a module's is the head of its
%% page; a name the session declares is shown as the session writes it,
%% never under the input's namespace, a function by its declaration as a
%% module's page shows it; and a `let` at the prompt has its name and
%% type. A regression test for findings of the session of real
%% use: `:doc Accept` and `:doc Some` answered no documentation, a session
%% declaration was headed `Input1.sz`, and `:doc` found nothing in a
%% module `:load` had compiled, which is loaded from memory
doc_every_name_test_() ->
    ern_harness:counted_test({waits, 1}, fun doc_every_name/0).

doc_every_name() ->
    SourceRoot = ern_helpers:tmp("ern_root_"),
    ok = file:write_file(filename:join(SourceRoot, "m.ern"),
                         "//! A little module.\n//!\n//! since 0.1.0\n\n"
                         "/// A color.\nexport type Color = Red | Green\n"),
    ok = filelib:ensure_path(filename:join(SourceRoot, "net")),
    ok = file:write_file(filename:join([SourceRoot, "net", "http.ern"]),
                         "export fn get() : Int = 1\n"),
    {0, Output} =
        source_root_session(SourceRoot,
                            ["let zeta = 1\n", "fn sz(count : Int) : Int = count\n",
                             "type Tree = Leaf | Node(left : Tree, right : Tree)\n",
                             ":doc zeta\n", ":doc sz\n", ":doc Leaf\n",
                             ":doc Tcp.ListenerMsg\n",
                             ":doc Some\n", ":doc Fs\n", ":load M\n", ":doc M.Red\n",
                             ":doc M\n", ":load Net.Http\n", ":doc Net\n", ":doc List\n"]),
    lacks(Output, <<"no documentation">>),
    lacks(Output, <<"Input">>),
    has(Output, <<"> zeta\n\n    zeta : Int\n">>),
    has(Output, <<"> sz\n\n    sz(count : Int) : Int\n">>),
    has(Output, <<"> Tree\n\n    type Tree = Leaf">>),
    has(Output, <<"> Tcp.ListenerMsg\n">>),
    has(Output, <<"> Option\n">>),
    has(Output, <<"> Ernest module Fs\n">>),
    has(Output, <<"> M.Color\n\n    type Color = Red | Green"
                  "\n\nA color.">>),
    has(Output, <<"> Ernest module M\n\n*Since m 0.1.0.*\n\n"
                  "A little module.">>),
    %% a namespace lists what it holds, and a type that is a module too
    %% shows both, a built-in type as §9.1 lists it (report §11.4)
    has(Output, <<"> namespace Net\n\n">>),
    has(Output, <<"`Net.Http.get : () -> Int`">>),
    has(Output, <<"> List\n\n    List(a)\n">>),
    has(Output, <<"\nErnest module List\n">>).

%% report §11.2, §6.9: a spawn site in the session is written as the
%% session writes names, under its namespace, `$Session1.input 5:1` in an
%% input's own expression and `$Session1.start:1` in a function an input
%% declares (§11.2 *Faults*), and the input's own wrapper
%% shadows no name the session declares. A regression test for findings
%% of the session of real use: `:processes` showed `Input2.main:1`, a name
%% the session shows only for a shadowed type, and `main()` after `fn main` called the
%% wrapper, which was named `main`, forever
session_names_test_() ->
    ern_harness:counted_test({waits, 1}, fun session_names/0).

session_names() ->
    Wait = "receive { n -> Io.println(Int.toString(n)) }",
    {0, Output} = line_session(["fn main() : Int = 1\n", "main()\n",
                                "fn start() : Address(Int) = spawn(fn() = ", Wait,
                                ")\n", "start()\n", "spawn(fn() = ", Wait, ")\n",
                                ":processes\n"]),
    has(Output, <<"> 1 : Int\n">>),
    listed(Output, <<"$Session1.input 5:1 receiving\n"
                     "$Session1.start:1 receiving\n">>),
    lacks(Output, <<"Input">>).

%% report §11.2: text that is typed and not run makes no name the host
%% keeps: a `Tab`, a `.` before one, a `Shift-Tab`, and a command given a
%% name of nothing make none, and answer as for any name of nothing; and a
%% `Shift-Tab` on a function makes no name of a module named for it. A
%% regression test: each made a name of every word, and the last of the
%% whole name, `ern@list@filter`, which the host keeps for ever. Written
%% after the code; an input that is run makes its names, as it must
typing_makes_no_names_test_() ->
    ern_harness:counted_test({waits, 1}, fun typing_makes_no_names/0).

%% In a host of its own, since the count of names is the host's, and other
%% tests make names beside this one.
typing_makes_no_names() ->
    Paths = ern_tree:code_path(),
    Script = filename:join(fresh_home(), "names.escript"),
    ok = file:write_file(
           Script,
           ["#!/usr/bin/env escript\n"
            "main(_) ->\n"
            "    code:add_pathsa(", io_lib:format("~p", [Paths]), "),\n"
            "    Typed = fun(Word, Function) ->\n"
            "        [ern_shell:slot(<<Word/binary, \"a(\", Word/binary, \"b, \">>),\n"
            "         ern_shell:slot(<<\"Zqx\", Word/binary, \"C.Zqx\", Word/binary, \"D(\">>),\n"
            "         ern_shell:signature(<<\"Zqx\", Word/binary, \"E.\", Word/binary,"
            " \"f(1, \">>),\n"
            "         ern_shell:documentation(<<\"Zqx\", Word/binary, \"G.\", Word/binary,"
            " \"h\">>),\n"
            "         ern_shell:fields(<<Word/binary, \"i.\">>),\n"
            "         ern_shell:documentation(<<\"List.\", Function/binary>>) =/= 'None']\n"
            "    end,\n"
            %% once for what reading loads, and again with other names
            "    Typed(<<\"zqxFirst\">>, <<\"map\">>),\n"
            "    Before = erlang:system_info(atom_count),\n"
            "    Answers = Typed(<<\"zqxSecond\">>, <<\"filter\">>),\n"
            "    io:format(\"~p ~p\", [erlang:system_info(atom_count) - Before, Answers]).\n"]),
    {0, Output} = ern_pty:sh("escript " ++ Script),
    ?assertEqual(<<"0 ['Expression','Expression','None','None',[],true]">>, Output).

%% report §11.2: `:output` takes a terminal, another device or a file, and
%% a path that names none of them is refused, the session going on. A
%% regression test: a pipe with no reader held the session where it was
%% opened, and the refusal named no device; a command given a name of no
%% module answers as before
output_to_a_pipe_test_() ->
    ern_harness:counted_test({waits, 2}, fun output_to_a_pipe/0).

output_to_a_pipe() ->
    Home = fresh_home(),
    Pipe = filename:join(Home, "pipe"),
    {0, _} = ern_pty:sh("mkfifo " ++ Pipe),
    {0, Output} = line_session(Home, "", [":output ", Pipe, "\n:output ", Home, "\n",
                                         ":output /dev/null\n:output -\n",
                                         ":browse Zqxunmet\n:load Zqxunmet\n1 + 1\n"]),
    Refusal = fun(Path) -> list_to_binary(["cannot write to ", Path,
                                           ": it is neither a device nor a file"]) end,
    has(Output, Refusal(Pipe)),
    has(Output, Refusal(Home)),
    has(Output, <<"output goes to /dev/null">>),
    has(Output, <<"no module Zqxunmet is in scope">>),
    has(Output, <<"no module Zqxunmet under the source root . or"
                  " on the load path">>),
    has(Output, <<"2 : Int">>).

%% report §11.2, Appendix E.1, E.17: `:output` refuses a path with a name
%% longer than the host holds in Io.errorText's words, the host's, as every
%% job writes one cause. A regression test: the shell wrote its own words,
%% `the path is not one the host can take`
output_name_too_long_test_() ->
    ern_harness:counted_test({waits, 1}, fun output_name_too_long/0).

output_name_too_long() ->
    Home = fresh_home(),
    Long = filename:join(Home, lists:duplicate(256, $a)),
    {0, Output} = line_session(Home, "", [":output ", Long, "\n1 + 1\n"]),
    has(Output, list_to_binary(["cannot write to ", Long, ": file name too long\n"])),
    has(Output, <<"2 : Int">>).

%% report §11.2: a qualified name of a module the session has not loaded
%% but the source root holds, in an input and given to `:browse` and
%% `:doc`, is answered with the `:load` that puts it in scope, and a name
%% of no module there, or of one loaded, is answered without one. Report
%% §11.5: an input's name whose first segment is found nowhere is refused
%% by naming the module, as the build refuses it. A regression test: the
%% answer said the name was unknown and no more
load_help_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_help/0).

load_help() ->
    Dir = ern_helpers:tmp("ern_load_help_"),
    ok = file:write_file(filename:join(Dir, "greet.ern"), "export fn hello() : String = \"hi\"\n"),
    {0, Output} =
        source_root_session(Dir, "Greet.hello()\n:browse Greet\n:doc Greet.hello\n"
                                 "let x : Greet.T = 1\nZz.f()\n:load Greet\nGreet.nope()\n"),
    Help = <<":load Greet puts it in scope">>,
    has(Output, <<"unknown name Greet.hello\n1 | Greet.hello()\n"
                  "  | ^^^^^^^^^^^\n  | = help: ", Help/binary>>),
    has(Output, <<"no module Greet is in scope; ", Help/binary>>),
    has(Output, <<"no documentation for Greet.hello; ",
                  Help/binary>>),
    has(Output, <<"unknown type Greet.T">>),
    has(Output, <<":1:1: [unknown-module] no module Zz under the source root or on"
                  " the load path\n1 | Zz.f()\n  | ^^^^\n">>),
    ?assertEqual(4, length(binary:matches(Output, Help))).

%% report §11.5, §11.2: an input refuses a first segment found nowhere with
%% no namespace near once, at its first use, and one with a namespace near
%% at each use with its help; a module `:load` compiles refuses it once, as
%% a job does
found_nowhere_once_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun found_nowhere_once_at_the_prompt/0).

found_nowhere_once_at_the_prompt() ->
    Dir = ern_helpers:tmp("ern_found_nowhere_once_"),
    ok = file:write_file(filename:join(Dir, "user.ern"),
                         "export fn a() : Unit = {\n    Io.println(Zz.a());\n"
                         "    Io.println(Zz.b())\n}\n"),
    {0, Output} =
        source_root_session(Dir, "fn g() : Unit = { Io.println(Zz.a()); Io.println(Zz.b());"
                                 " Io.println(Lsit.size([1])); Io.println(Lsit.size([2])) }\n"
                                 ":load User\n"),
    Zz = <<" no module Zz under the source root or on the load path\n">>,
    has(Output, <<"input 1:1:30: [unknown-module]", Zz/binary>>),
    has(Output, <<"user.ern:2:16: [unknown-module]", Zz/binary>>),
    ?assertEqual([2, 2, 2],
                 [ern_pty:count(Output, Zz),
                  ern_pty:count(Output, <<"no module Lsit under the source root or on the load"
                                          " path\n">>),
                  ern_pty:count(Output, <<"help: the nearest name is `List`\n">>)]).

%% report §11.5, §11.2: at the prompt a help that writes the `use` of a
%% module the session has not loaded, where `:load` would load it, writes
%% that `:load` first: the help for a first segment found nowhere, and the
%% parser's after a `use`'s type names and after `import`; once the module
%% is loaded, each writes the `use` alone. A regression test of issue 124:
%% the help wrote the `use` alone, which the prompt then refused with the
%% module's `:load`
use_help_loads_first_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun use_help_loads_first_at_the_prompt/0).

use_help_loads_first_at_the_prompt() ->
    Dir = ern_helpers:tmp("ern_use_help_load_"),
    ok = file:make_dir(filename:join(Dir, "shop")),
    ok = file:write_file(filename:join([Dir, "shop", "order.ern"]),
                         "export fn parse(text : String) : Int = String.size(text)\n"),
    {0, Output} =
        source_root_session(Dir, "Order.parse(\"x\")\nuse Shop.Order.parse\nimport Shop.Order\n"
                                 ":load Shop.Order\nOrder.parse(\"x\")\nuse Shop.Order.parse\n"),
    Use = <<"write `use Shop.Order`, and `Order` then names it\n">>,
    Loaded = <<":load Shop.Order, then ", Use/binary>>,
    [has(Output, Said)
     || Said <- [<<"input 1:1:1: [unknown-module] no module Order under the source root or on"
                   " the load path\n1 | Order.parse(\"x\")\n  | ^^^^^^^^^^^\n  | = help: ",
                   Loaded/binary>>,
                 <<"  | = help: there is no `import`: ", Loaded/binary>>,
                 <<"input 5:1:1: [unknown-module] no module Order under the source root or on"
                   " the load path\n1 | Order.parse(\"x\")\n  | ^^^^^^^^^^^\n  | = help: ",
                   Use/binary>>]],
    ?assertEqual([3, 2], [ern_pty:count(Output, Loaded),
                          ern_pty:count(Output, <<"= help: ", Use/binary>>)]).

%% report §11.5, §11.2: after a refused `:load`, the help that writes a
%% module's `use` writes it alone, since `:load` would not load the module,
%% and the `:load` help names the refusal. Written before the code, where
%% the help still wrote the `:load` first
use_help_after_a_refused_load_test_() ->
    ern_harness:counted_test({waits, 1}, fun use_help_after_a_refused_load/0).

use_help_after_a_refused_load() ->
    Dir = ern_helpers:tmp("ern_use_help_refused_"),
    ok = file:make_dir(filename:join(Dir, "shop")),
    ok = file:write_file(filename:join([Dir, "shop", "order.ern"]),
                         "export fn parse(text : String) : Int = nope\n"),
    {0, Output} =
        source_root_session(Dir, ":load Shop.Order\nOrder.parse(\"x\")\nuse Shop.Order.parse\n"
                                 "Shop.Order.parse(\"x\")\n"),
    Use = <<"write `use Shop.Order`, and `Order` then names it\n">>,
    ?assertEqual(2, ern_pty:count(Output, <<"= help: ", Use/binary>>)),
    has(Output, <<"= help: :load Shop.Order was refused: ">>),
    lacks(Output, <<":load Shop.Order, then">>).

%% report §11.5, §5.6, §11.2: at the prompt a fill's namespace that a field
%% is filled from is refused as a qualified name's is: one whose first
%% segment is found nowhere by naming the module, with the nearest
%% namespace where one is near, and one of a module the session could load
%% with the `:load` that puts it in scope; once loaded, a field the module
%% lacks is §5.6's refusal. A regression test: each was refused as a
%% namespace that lacks the field
fill_namespace_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun fill_namespace_at_the_prompt/0).

fill_namespace_at_the_prompt() ->
    Dir = ern_helpers:tmp("ern_fill_namespace_"),
    ok = file:write_file(filename:join(Dir, "greet.ern"), "export fn hello() : String = \"hi\"\n"),
    {0, Output} =
        source_root_session(Dir, "type R = R(reverse : (List(Int)) -> List(Int))\n"
                                 "R(..Lst)\nR(..Greet)\n:load Greet\nR(..Greet)\n"),
    [has(Output, Said)
     || Said <- [<<"input 2:1:5: [unknown-module] no module Lst under the source root or on the"
                   " load path\n"
                   "1 | R(..Lst)\n  |     ^^^\n  | = help: the nearest name is `List`\n">>,
                 <<"input 3:1:5: [unknown-name] unknown type Greet\n1 | R(..Greet)\n  |     ^^^^^\n"
                   "  | = help: :load Greet puts it in scope\n">>,
                 <<"input 5:1:5: [fill-lacks-field] `R(..Greet)` lacks reverse: Greet has no"
                   " reverse\n">>]].

%% report §11.5, §11.2: at the prompt an unknown qualified name is helped
%% with the nearest name its namespace exports, where no name is near
%% (`fold`, 0.833 to `foldLeft`) with the names it exports that begin with
%% the one written, and where none does and `:browse` takes the namespace,
%% with the `:browse` that lists its names, the prelude's under `Prelude`
%% among them; a conversion named as another language names it,
%% `String.fromInt`, is helped with the conversion in place of the nearest
%% name, `String.fromList`; the `:load` that puts an unloaded module in
%% scope stands in their place, the longest the name names or begins, where
%% no longer one is loaded. A regression test: with `Greet.Extra` loaded,
%% `Greet.Extra.helo` was offered `:load Greet`, and a name under `Prelude`
%% had no help
nearest_name_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun nearest_name_at_the_prompt/0).

nearest_name_at_the_prompt() ->
    Dir = ern_helpers:tmp("ern_nearest_name_"),
    ok = file:write_file(filename:join(Dir, "greet.ern"), "export fn hello() : String = \"hi\"\n"),
    ok = file:make_dir(filename:join(Dir, "greet")),
    ok = file:write_file(filename:join([Dir, "greet", "extra.ern"]),
                         "export fn hello() : String = \"hey\"\n"),
    {0, Output} =
        source_root_session(Dir, "List.foreach\nList.fold([1], 0, fn(s, x) = s + x)\n"
                                 "Address.cal\n:load Greet.Extra\nGreet.Extra.helo()\n"
                                 "Greet.helo()\n:load Greet\nGreet.helo()\nGreet.zz()\n"
                                 "Prelude.zz\nPrelude.spwan\nString.fromInt(1)\n"),
    [has(Output, Said)
     || Said <- [<<"unknown name List.foreach\n1 | List.foreach\n  | ^^^^^^^^^^^^\n"
                   "  | = help: the nearest name List exports is `List.forEach`\n">>,
                 <<"unknown name List.fold\n1 | List.fold([1], 0, fn(s, x) = s + x)\n"
                   "  | ^^^^^^^^^\n  | = help: the names List exports that begin with `fold` are"
                   " `List.foldLeft` and `List.foldRight`\n">>,
                 <<"unknown name Address.cal\n1 | Address.cal\n  | ^^^^^^^^^^^\n"
                   "  | = help: the nearest name Address exports is `Address.call`\n">>,
                 <<"unknown name Greet.Extra.helo\n1 | Greet.Extra.helo()\n"
                   "  | ^^^^^^^^^^^^^^^^\n"
                   "  | = help: the nearest name Greet.Extra exports is `Greet.Extra.hello`\n">>,
                 <<"unknown name Greet.helo\n1 | Greet.helo()\n  | ^^^^^^^^^^\n"
                   "  | = help: :load Greet puts it in scope\n">>,
                 <<"unknown name Greet.helo\n1 | Greet.helo()\n  | ^^^^^^^^^^\n"
                   "  | = help: the nearest name Greet exports is `Greet.hello`\n">>,
                 <<"unknown name Greet.zz\n1 | Greet.zz()\n  | ^^^^^^^^\n"
                   "  | = help: :browse Greet lists Greet's names\n">>,
                 <<"unknown name Prelude.zz\n1 | Prelude.zz\n  | ^^^^^^^^^^\n"
                   "  | = help: :browse Prelude lists Prelude's names\n">>,
                 <<"unknown name Prelude.spwan\n1 | Prelude.spwan\n  | ^^^^^^^^^^^^^\n"
                   "  | = help: the nearest name Prelude exports is `spawn`\n">>,
                 <<"unknown name String.fromInt\n1 | String.fromInt(1)\n  | ^^^^^^^^^^^^^^\n"
                   "  | = help: the conversion from Int to String is `Int.toString`\n">>]],
    lacks(Output, <<":load Greet.Extra puts">>).

%% report §11.5, §11.2: a declaring input that a reload compiles again and
%% that no longer compiles is helped as at the prompt, with the nearest name
%% the namespace exports, and where none is near with the `:browse` that
%% lists its names
nearest_name_in_a_reload_test_() ->
    ern_harness:counted_test({waits, 1}, fun nearest_name_in_a_reload/0).

nearest_name_in_a_reload() ->
    Dir = ern_helpers:tmp("ern_nearest_reload_"),
    ok = file:write_file(filename:join(Dir, "greet.ern"),
                         "export fn hello() : String = \"hello\"\n"
                         "export fn bye() : String = \"bye\"\n"),
    {0, Output} =
        source_root_session(Dir, [":load Greet\nfn f() : String = Greet.hello()\n"
                                  "fn g() : String = Greet.bye()\n",
                                  write_source(Dir, "greet.ern",
                                               "export fn helloo() : String = \"hello\"\n"),
                                  ":reload\n"]),
    [has(Output, Said)
     || Said <- [<<"input 2:1:19: [unknown-name] unknown name Greet.hello\n"
                   "1 | fn f() : String = Greet.hello()\n"
                   "  |                   ^^^^^^^^^^^\n"
                   "  | = help: the nearest name Greet exports is `Greet.helloo`\n"
                   "f went: input 2 no longer compiles\n">>,
                 <<"input 3:1:19: [unknown-name] unknown name Greet.bye\n"
                   "1 | fn g() : String = Greet.bye()\n"
                   "  |                   ^^^^^^^^^\n"
                   "  | = help: :browse Greet lists Greet's names\n"
                   "g went: input 3 no longer compiles\n">>]].

%% report §11.5, §11.2: at the prompt an unknown type under a namespace is
%% helped as a name is, with the nearest type the namespace exports, and
%% where none is near with the `:browse` that lists its names
nearest_type_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun nearest_type_at_the_prompt/0).

nearest_type_at_the_prompt() ->
    {0, Output} = line_session("fn f(socket : Address(Tcp.SocketMs)) : Int = 1\n"
                               "fn g(map : Map.Zz(Int, Int)) : Int = 1\n"),
    [has(Output, Said)
     || Said <- [<<"unknown type Tcp.SocketMs\n1 | fn f(socket : Address(Tcp.SocketMs)) : Int = 1\n"
                   "  |                       ^^^^^^^^^^^^\n"
                   "  | = help: the nearest name Tcp exports is `Tcp.SocketMsg`\n">>,
                 <<"unknown type Map.Zz\n1 | fn g(map : Map.Zz(Int, Int)) : Int = 1\n"
                   "  |            ^^^^^^^^^^^^^^^^\n"
                   "  | = help: :browse Map lists Map's names\n">>]].

%% report §11.5, §11.2: at the prompt an unknown type or constructor
%% written unqualified has the help that names the nearest of the types or
%% the constructors the session declares and the prelude's
plain_nearest_name_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun plain_nearest_name_at_the_prompt/0).

plain_nearest_name_at_the_prompt() ->
    {0, Output} = line_session("type Season = Summer | Winter\nfn f(s : Seasn) : Int = 1\n"
                               "fn g(x : Optional(Int)) : Int = 1\nWintr\nSme(1)\n"),
    [has(Output, Said)
     || Said <- [<<"unknown type Seasn\n1 | fn f(s : Seasn) : Int = 1\n"
                   "  |          ^^^^^\n  | = help: the nearest name is `Season`\n">>,
                 <<"unknown type Optional\n1 | fn g(x : Optional(Int)) : Int = 1\n"
                   "  |          ^^^^^^^^^^^^^\n  | = help: the nearest name is `Option`\n">>,
                 <<"unknown constructor Wintr\n1 | Wintr\n  | ^^^^^\n"
                   "  | = help: the nearest name is `Winter`\n">>,
                 <<"unknown constructor Sme\n1 | Sme(1)\n  | ^^^^^^\n"
                   "  | = help: the nearest name is `Some`\n">>]].

%% report §11.5, §11.2: a module's source that `:load` compiles is refused
%% as the build refuses it, an unknown name with the nearest name its
%% namespace exports, and where none is near with no help: the `:browse`
%% is the prompt's alone
no_browse_in_a_loaded_source_test_() ->
    ern_harness:counted_test({waits, 1}, fun no_browse_in_a_loaded_source/0).

no_browse_in_a_loaded_source() ->
    Dir = ern_helpers:tmp("ern_no_browse_"),
    ok = file:write_file(filename:join(Dir, "bad.ern"),
                         "export fn a() : Unit = List.foreach([1], fn(x) = Unit)\n"
                         "export fn b() : Int = List.zz([1])\n"),
    {0, Output} = source_root_session(Dir, ":load Bad\n"),
    Source = shown(Dir, "bad.ern"),
    [has(Output, Said)
     || Said <- [<<Source/binary, ":1:24: [unknown-name] unknown name List.foreach\n"
                   "1 | export fn a() : Unit = List.foreach([1], fn(x) = Unit)\n"
                   "  |                        ^^^^^^^^^^^^\n"
                   "  | = help: the nearest name List exports is `List.forEach`\n">>,
                 %% the next prompt follows the excerpt, which no help line ends
                 <<Source/binary, ":2:23: [unknown-name] unknown name List.zz\n"
                   "1 | export fn a() : Unit = List.foreach([1], fn(x) = Unit)\n"
                   "2 | export fn b() : Int = List.zz([1])\n"
                   "  |                       ^^^^^^^\n> ">>]],
    lacks(Output, <<":browse">>).

%% report §11.5, §11.2: a startup file's input is helped as a typed one is,
%% with the nearest name the namespace exports, and where none is near with
%% the `:browse` that lists its names
nearest_name_in_a_startup_file_test_() ->
    ern_harness:counted_test({waits, 1}, fun nearest_name_in_a_startup_file/0).

nearest_name_in_a_startup_file() ->
    Home = fresh_home(),
    Startup = filename:join([Home, ".ernest", "startup"]),
    startup_file(Startup, "List.foreach\nList.zz([1])\n"),
    {0, Output} = line_session(Home, "", "1\n"),
    [has(Output, Said)
     || Said <- [<<"startup:1:1: [unknown-name] unknown name List.foreach\n1 | List.foreach\n"
                   "  | ^^^^^^^^^^^^\n"
                   "  | = help: the nearest name List exports is `List.forEach`\n">>,
                 <<"startup:2:1: [unknown-name] unknown name List.zz\n1 | List.foreach\n"
                   "2 | List.zz([1])\n  | ^^^^^^^\n"
                   "  | = help: :browse List lists List's names\n">>]].

%% report §11.5, §11.2: two errors of one input at the prompt have one
%% empty line between them and none after the last, of an input a startup
%% file holds and of one typed, of a `:load`, and of a `:reload` across two
%% sources, whose line follows its last error. A regression test: the two
%% printed back to back
errors_of_one_input_test_() ->
    ern_harness:counted_test({waits, 1}, fun errors_of_one_input/0).

errors_of_one_input() ->
    Dir = ern_helpers:tmp("ern_errors_of_one_"),
    Home = fresh_home(),
    Startup = filename:join([Home, ".ernest", "startup"]),
    Declared = <<"fn a() : Int = List.zz1() fn b() : Int = List.zz2()">>,
    Two = "export fn a() : Int = List.zz1()\n\nexport fn b() : Int = List.zz2()\n",
    startup_file(Startup, [Declared, "\n"]),
    ok = file:write_file(filename:join(Dir, "two.ern"), Two),
    ok = file:write_file(filename:join(Dir, "one.ern"), answer(1)),
    ok = file:write_file(filename:join(Dir, "uno.ern"), answer(1)),
    {0, Output} = line_session(Home, " --source-root " ++ Dir,
                               [Declared, "\n", ":load Two\n", ":load One\n", ":load Uno\n",
                                write_source(Dir, "one.ern", Two),
                                write_source(Dir, "uno.ern", "export fn c() : Int = List.zz3()\n"),
                                ":reload\n"]),
    Input = fun(Name) ->
                <<Name/binary, ":1:16: [unknown-name] unknown name List.zz1\n1 | ",
                  Declared/binary, "\n"
                  "  |                ^^^^^^^^\n"
                  "  | = help: :browse List lists List's names\n\n",
                  Name/binary, ":1:42: [unknown-name] unknown name List.zz2\n1 | ",
                  Declared/binary, "\n"
                  "  |                                          ^^^^^^^^\n"
                  "  | = help: :browse List lists List's names\n> ">>
            end,
    Module = fun(File, After) ->
                 Source = shown(Dir, File),
                 <<"> ", Source/binary, ":1:23: [unknown-name] unknown name List.zz1\n"
                   "1 | export fn a() : Int = List.zz1()\n"
                   "  |                       ^^^^^^^^\n\n",
                   Source/binary, ":3:23: [unknown-name] unknown name List.zz2\n2 |\n"
                   "3 | export fn b() : Int = List.zz2()\n"
                   "  |                       ^^^^^^^^\n", After/binary>>
             end,
    Uno = <<"\n", (shown(Dir, "uno.ern"))/binary, ":1:23: [unknown-name] unknown name List.zz3\n"
            "1 | export fn c() : Int = List.zz3()\n"
            "  |                       ^^^^^^^^\nnothing was reloaded\n> ">>,
    [has(Output, Said)
     || Said <- [Input(list_to_binary(Startup)), Input(<<"input 1">>),
                 Module("two.ern", <<"> ">>), Module("one.ern", Uno)]].

%% report §11.5, §4.2, §11.2: an input at the prompt that begins with the
%% name `import` has the help that there is no `import`, whatever follows
%% the name, and one that uses a name `import` the session binds runs. A
%% regression test: `import counter` and `import gleam/io` had the help for
%% a call
import_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun import_at_the_prompt/0).

import_at_the_prompt() ->
    {0, Output} = line_session(["import counter\n", "import gleam/io\n", "import Counter\n",
                                "let import = fn(x : Int) = x + 1\n", "import(1)\n"]),
    ?assertEqual(3, ern_pty:count(Output, <<"  | = help: there is no `import`: a module is named"
                                            " where it is used, as `List.map`\n> ">>)),
    has(Output, <<"> 2 : Int\n">>).

%% report §11.5, §11.2: an input that is `quit`, `exit`, `q` or `halt`,
%% alone or called with no argument, and with a `.` after it, which a blank
%% line runs, has the help that names `:quit` for the error it meets, and
%% none where the session binds the name or the input holds more
quit_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun quit_at_the_prompt/0).

quit_at_the_prompt() ->
    {0, Output} = line_session(["quit\n", "exit()\n", "q().\n", "\n", "halt\n", "quit(1)\n",
                                "quit + 1\n", "let q = 1\n", "q()\n"]),
    ?assertEqual(4, ern_pty:count(Output, <<"  | = help: :quit ends the shell\n">>)),
    has(Output, <<"1 | q().\n  |     ^\n"
                 "  | = help: :quit ends the shell\n">>),
    has(Output, <<"q is not a function; it has type Int\n"
                 "1 | q()\n  | ^^^\n> ">>).

%% report §11.5, §11.2: at the prompt an unknown name `List.takeWhile` has
%% the help that writes `List.splitWhile` in place of any other, the
%% `:browse` that lists List's names among them
take_while_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun take_while_at_the_prompt/0).

take_while_at_the_prompt() ->
    {0, Output} = line_session("List.takeWhile([1, 2], fn(x) = x < 2)\n"),
    has(Output, <<"unknown name List.takeWhile\n"
                 "1 | List.takeWhile([1, 2], fn(x) = x < 2)\n"
                 "  | ^^^^^^^^^^^^^^\n"
                 "  | = help: List has no takeWhile:"
                 " `List.splitWhile(list, test)` answers the"
                 " prefix and the rest\n> ">>),
    lacks(Output, <<":browse">>).

%% report §11.5, §11.2: at the prompt an unknown name `List.flatten` has
%% the help that writes `List.flatMap` in place of any other, the
%% `:browse` that lists List's names among them
flatten_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun flatten_at_the_prompt/0).

flatten_at_the_prompt() ->
    {0, Output} = line_session("List.flatten([[1], [2]])\n"),
    has(Output, <<"unknown name List.flatten\n"
                 "1 | List.flatten([[1], [2]])\n"
                 "  | ^^^^^^^^^^^^\n"
                 "  | = help: `List.flatMap(xss, fn(xs) = xs)` joins a list of lists,"
                 " and `xs <> ys` two lists\n> ">>),
    lacks(Output, <<":browse">>).

%% report §11.5, §11.2: at the prompt an unknown name that with its first
%% letter in uppercase is a constructor has the help that writes the
%% constructor in place of any other, the `:browse` that lists its
%% namespace's names among them, qualified and plain
constructor_in_lowercase_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun constructor_in_lowercase_at_the_prompt/0).

constructor_in_lowercase_at_the_prompt() ->
    {0, Output} = line_session(["Io.notFound\n", "some(1)\n"]),
    has(Output, <<"unknown name Io.notFound\n1 | Io.notFound\n  | ^^^^^^^^^^^\n"
                 "  | = help: the constructor is `Io.NotFound`\n">>),
    has(Output, <<"unknown name some\n1 | some(1)\n  | ^^^^\n"
                 "  | = help: the constructor is `Some`\n">>),
    lacks(Output, <<":browse">>).

%% report §11.2, §11.5: in line mode an input whose last token is a `.`
%% takes the next line, as one that ends where the grammar expects more
%% does, and a blank line runs it, refused with the help of a closing `.`.
%% Changed with the fix, where such an input ran at once
closing_dot_in_line_mode_test_() ->
    ern_harness:counted_test({waits, 1}, fun closing_dot_in_line_mode/0).

closing_dot_in_line_mode() ->
    {0, Output} = line_session(["let x = 1\n", "x.\n", "\n", "2\n", "1 + 2.\n", "\n",
                                "{ x.\n", "\n", "1 +\n", "3\n", "use Lib.\n", "\n", "42.\n",
                                "\n"]),
    Help = <<"  | = help: nothing ends with `.`, and statements are separated by `;`\n">>,
    [has(Output, Said)
     || Said <- [<<"input 2:1:3: [unexpected-token] expected a field's name instead of the end of"
                   " input\n1 | x.\n"
                   "  |   ^\n", Help/binary, "> 2 : Int\n">>,
                 <<"input 4:1:7: [unexpected-token] expected a field's name instead of the end of"
                   " input\n"
                   "1 | 1 + 2.\n  |       ^\n", Help/binary>>,
                 <<"input 5:1:5: [unexpected-token] expected a field's name instead of the end of"
                   " input\n"
                   "1 | { x.\n  |     ^\n", Help/binary>>,
                 <<"> ... 4 : Int\n">>,
                 <<"input 7:1:9: [unexpected-token] expected a type name instead of the end of"
                   " input\n1 | use Lib.\n  |         ^\n", Help/binary>>,
                 <<"input 8:1:4: [unexpected-token] expected a field's name instead of the end of"
                   " input\n1 | 42.\n  |    ^\n", Help/binary>>]],
    ?assertEqual(6, ern_pty:count(Output, <<"... ">>)).

%% report §11.2, §11.5: at a terminal `Enter` takes another line after an
%% input whose last token is a `.`, the hint said once, and `Enter` on the
%% blank line runs it, refused with the help of a closing `.`. Changed with
%% the fix, where `Enter` ran it, no line taken and no hint said
closing_dot_at_a_terminal_test_() ->
    ern_harness:counted_test({waits, 6}, fun closing_dot_at_a_terminal/0).

closing_dot_at_a_terminal() ->
    Home = fresh_home(),
    Screen = screen("HOME=" ++ Home ++ " ../bin/ern shell",
                    [{expect, "> "},
                     {send, hex("1 + 2.\r")},
                     {expect, "Enter runs a finished input"},
                     {send, hex("\r")},
                     {expect, "input 1:1:7"},
                     {send, hex("let x = 1\r")},
                     {expect, "x : Int"},
                     {send, hex("x.\r")},
                     {send, hex("\r")},
                     {expect, "input 3:1:3"},
                     {send, "04"}],
                    {30, 100}),
    ?assertEqual(2, ern_pty:count(Screen, <<"= help: nothing ends with `.`, and statements are"
                                            " separated by `;`">>)),
    ?assertEqual(1, ern_pty:count(Screen, <<"Enter runs a finished input">>)).

%% report §11.5, §4.2, §11.2: an unknown name before a field's selection,
%% which with its first letter in uppercase names a module under the source
%% root that exports the field, though no input names it qualified and the
%% session has not loaded it, has the help that writes it qualified, at the
%% prompt and in a source `:load` compiles; a field the module does not
%% export has none
lowercase_module_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun lowercase_module_at_the_prompt/0).

lowercase_module_at_the_prompt() ->
    Dir = ern_helpers:tmp("ern_lowercase_module_"),
    ok = file:write_file(filename:join(Dir, "shapes.ern"), "export fn area() : Int = 1\n"),
    ok = file:write_file(filename:join(Dir, "user.ern"),
                         "export fn total() : Int = shapes.area()\n"),
    {0, Output} = source_root_session(Dir, ["shapes.area()\n", "shapes.zz()\n", ":load User\n"]),
    Help = <<"  | = help: a module's name begins with an uppercase letter, `Shapes.area`\n">>,
    [has(Output, Said)
     || Said <- [<<"input 1:1:1: [unknown-name] unknown name shapes\n1 | shapes.area()\n"
                   "  | ^^^^^^\n",
                   Help/binary>>,
                 <<"input 2:1:1: [unknown-name] unknown name shapes\n1 | shapes.zz()\n  | ^^^^^^\n"
                   "> ">>,
                 <<(shown(Dir, "user.ern"))/binary,
                   ":1:27: [unknown-name] unknown name shapes\n">>]],
    ?assertEqual(2, ern_pty:count(Output, Help)).

%% report §11.5, §4.2, §11.2: at the prompt a first segment found nowhere
%% is helped with the nearest namespace a name may begin with, and an
%% order a type lacks of a module the session compiled from its source is
%% given in that source
module_helps_at_the_prompt_test_() ->
    ern_harness:counted_test({waits, 1}, fun module_helps_at_the_prompt/0).

module_helps_at_the_prompt() ->
    Dir = ern_helpers:tmp("ern_module_helps_"),
    ok = file:write_file(filename:join(Dir, "shapes.ern"),
                         "export type Stack = Stack(List(Int))\n"),
    {0, Output} = source_root_session(Dir, ["Adress.call(1)\n", ":load Shapes\n",
                                            "Shapes.Stack([1]) < Shapes.Stack([2])\n"]),
    [has(Output, Said)
     || Said <- [<<"  | = help: the nearest name is `Address`\n">>,
                 <<"  | = help: give Stack a compare in ", (shown(Dir, "shapes.ern"))/binary,
                   ", `derives compare` on its declaration or `export fn Stack.compare`\n">>]].

%% report §11.5, §11.2: the namespaces a qualified name may begin with at
%% the prompt are none the session made for its inputs and its holders,
%% `$Input1_1` or `$Bindings1_1`, which no name begins with. A regression
%% test: the help named them once an input had been typed
module_help_names_no_session_namespace_test_() ->
    ern_harness:counted_test({waits, 1}, fun module_help_names_no_session_namespace/0).

module_help_names_no_session_namespace() ->
    Dir = ern_helpers:tmp("ern_module_help_session_"),
    {0, Output} = source_root_session(Dir, ["1 + 1\n", "let a = 2\n", "Input1_2.x\n",
                                            "Bindings1_1.x\n", "Input.x\n"]),
    [?assertMatch({Said, {_, _}}, {Said, binary:match(Output, Said)})
     || Said <- [<<"no module ", Module/binary, " under the source root or on the load path">>
                 || Module <- [<<"Input1_2">>, <<"Bindings1_1">>, <<"Input">>]]],
    ?assertEqual(nomatch, binary:match(Output, <<"the nearest name is `$">>)).

%% report §4.2, §11.1, §11.2: `:load` refuses a module one of whose
%% namespace's segments is taken as the build refuses its file, and the
%% session goes on; a name under that module is answered with the
%% refusal, and after the refused `:load` with the refusal that `:load`
%% gave. A regression test: the refusal ended the session with the host's
%% stack, and the answer named the `:load`
load_taken_segment_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_taken_segment/0).

load_taken_segment() ->
    Dir = ern_helpers:tmp("ern_load_taken_"),
    ok = filelib:ensure_path(filename:join(Dir, "app")),
    ok = file:write_file(filename:join([Dir, "app", "io.ern"]), "export fn mine() : Int = 1\n"),
    {0, Output} = source_root_session(Dir, "App.Io.mine()\n:load App.Io\n:doc App.Io.mine\n"
                                           "1 + 1\n"),
    Refusal = <<(shown(Dir, "app/io.ern"))/binary, ": Io is the standard library's namespace,"
                " and no segment of a module's; give io another name">>,
    has(Output, <<"  | = help: ", Refusal/binary, "\n">>),
    has(Output, <<"\n> ", Refusal/binary, "\n">>),
    has(Output, <<"> no documentation for App.Io.mine;"
                  " :load App.Io was refused: ",
                  Refusal/binary, "\n> 2 : Int\n">>),
    lacks(Output, <<"puts it in scope">>).

%% report §11, §11.2: `:load` of a module whose compiled form holds no
%% interface the toolchain reads refuses the file as `ern run` refuses
%% such a dependency, named from the working directory. A regression test:
%% the shell answered that there was no such module
load_no_compiled_module_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_no_compiled_module/0).

load_no_compiled_module() ->
    Dir = ern_helpers:tmp("ern_load_garbage_"),
    ok = file:write_file(filename:join(Dir, "foo.erc"), "garbage\n"),
    {0, Output} = source_root_session(Dir, ":load Foo\n1 + 1\n"),
    has(Output, <<"> ", (shown(Dir, "foo.erc"))/binary,
                  ": not a compiled module\n> 2 : Int\n">>).

%% report §11.2, §4.2: `:doc` of a name that is no module's shows no
%% module's page, a namespace being a module's only where each segment
%% begins with a capital letter: `list` names no module `List`, and a
%% `let`-bound `list` is shown by its name and its type alone. A
%% regression test: both showed the page of `List`
doc_lowercase_name_test_() ->
    ern_harness:counted_test({waits, 1}, fun doc_lowercase_name/0).

doc_lowercase_name() ->
    {0, Output} = line_session(":doc list\n:doc list.map\nlet list = [1, 2]\n:doc list\n"),
    has(Output, <<"> no documentation for list\n"
                  "> no documentation for list.map\n"
                  "> list : List(Int)\n> list\n\n"
                  "    list : List(Int)\n">>),
    lacks(Output, <<"module List">>).

%% report §11.2, §8.7: `:load` and `:reload` work in a shell started with
%% `--config-dir` as in any, and a name of a module it has not loaded is
%% answered with the `:load` that puts it in scope; a function typed at it
%% is the shell's own, which a peer the node does not list answers
%% NotListed; and a service at a type the session declares, among a type's
%% arguments too, is made. A regression test of the refusals the shell once
%% made of them; NotLoaded on a peer, and a service at a session type that
%% names it by its hash, so that another shell node finds it, are the real
%% nodes' (test/ern_nodes_tests.erl, shell_node and shell_service)
node_shell_test_() ->
    ern_harness:counted_test({waits, 1}, fun node_shell/0).

node_shell() ->
    Dir = ern_helpers:tmp("ern_node_shell_"),
    node_dir(filename:join(Dir, ".ernest")),
    ok = file:write_file(filename:join(Dir, "greet.ern"), "export fn hello() : String = \"hi\"\n"),
    ok = file:write_file(filename:join(Dir, "other.ern"), "export let x : Int = 1\n"),
    {0, Output} =
        line_session(" --config-dir " ++ filename:join(Dir, ".ernest") ++ " --source-root " ++ Dir,
                     [":load Greet\nGreet.hello()\n",
                      write_source(Dir, "greet.ern",
                                   "export fn hello() : String = \"hello\"\n"),
                      ":reload\nGreet.hello()\nOther.x\nPeer.peers()\n"
                      "Peer.spawn(\"far\", fn() = Unit, 100)\n"
                      "type T = T(Int)\n"
                      "let service : Peer.Service(T) = Peer.service(\"t\")\n"
                      "let boxed : Peer.Service(List(Option(T))) ="
                      " Peer.service(\"b\")\n"
                      "let plain : Peer.Service(List(Int)) ="
                      " Peer.service(\"p\")\n"]),
    [has(Output, Part)
     || Part <- [<<"Greet, compiled from ", (shown(Dir, "greet.ern"))/binary,
                   "\n> \"hi\" : String\n">>,
                 <<"Greet, compiled again\n> \"hello\" : String\n">>,
                 <<"help: :load Other puts it in scope">>,
                 <<"[] : List(String)">>,
                 <<"Left(Io.NotListed) : Either(Io.Error, Address(Never))">>,
                 <<"service : Peer.Service(T)\n">>,
                 <<"boxed : Peer.Service(List(Option(T)))\n">>,
                 <<"plain : Peer.Service(List(Int))">>]],
    lacks(Output, <<"MVP 3.1">>).

%% report §11.2, Appendix E.17: what programs write goes to the file
%% `:output` names, appended as the live region would show it, and not to
%% the session; `:output` alone says where it goes, and where a write there
%% fails, here since its directory was removed, the session says why and
%% what programs write comes back to the screen's own place for it, in line
%% mode standard output. A regression test of `:output` written in Ernest
%% over `Fs.append`, and, written after the code, of line mode's answers,
%% which named the live region, a terminal's alone; it covers no terminal,
%% since a test has none
output_to_a_file_test_() ->
    ern_harness:counted_test({waits, 1}, fun output_to_a_file/0).

output_to_a_file() ->
    Home = fresh_home(),
    Dir = filename:join(Home, "logs"),
    ok = filelib:ensure_path(Dir),
    Log = filename:join(Dir, "out.log"),
    {0, Output} = line_session(Home, "", [":output ", Log, "\n",
                                         "Io.println(\"zqx one\")\n",
                                         "Io.print(\"zqx two\")\n",
                                         ":output\n",
                                         "let _ = Fs.remove(Path(\"", Log, "\"), 5000)\n",
                                         "let _ = Fs.remove(Path(\"", Dir, "\"), 5000)\n",
                                         "Io.println(\"zqx three\")\n",
                                         ":output\n"]),
    Goes = fun(Where) -> iolist_to_binary(["output goes to ", Where]) end,
    has(Output, Goes(Log)),
    lacks(Output, <<"zqx one">>),
    lacks(Output, <<"zqx two">>),
    has(Output, iolist_to_binary(
                  ["cannot write to ", Log, ": its directory is not",
                   " there, and output goes to standard output"])),
    has(Output, <<"zqx three">>),
    has(Output, Goes("standard output")),
    lacks(Output, <<"live region">>),
    ?assertEqual({error, enoent}, file:read_file(Log)),
    file:del_dir_r(Home).

%% report §11.2, Appendix E.17: the file `:output` names holds what was
%% written there, the text of each write in order
output_appends_test_() ->
    ern_harness:counted_test({waits, 1}, fun output_appends/0).

output_appends() ->
    Home = fresh_home(),
    Log = filename:join(Home, "out.log"),
    ok = file:write_file(Log, <<"before\n">>),
    {0, Output} = line_session(Home, "", [":output ", Log, "\n",
                                         "Io.println(\"one\")\n",
                                         "Io.print(\"two\")\n",
                                         ":output -\n",
                                         "Io.println(\"zqx three\")\n"]),
    ?assertEqual({ok, <<"before\none\ntwo">>}, file:read_file(Log)),
    has(Output, <<"zqx three">>),
    file:del_dir_r(Home).

%% report §11.2: the tests that call the front end in this host, which
%% keeps one session for all of it: they run one after the other, where the
%% module's tests run side by side.
front_end_test_() ->
    {inorder, [{"signature", fun signature/0},
               {"fields by module", fun fields_by_module/0},
               {"path fields reached", fun path_fields_reached/0},
               {"browse an effect parameter", fun browse_effect_parameter/0},
               {"not a name", fun not_a_name/0},
               {"load words segment", fun load_words_segment/0},
               {"load a module's file", fun load_module_file/0}]}.

%% report §11.2, Appendix E.0 shape rule 6: `Shift-Tab`'s two answers from the
%% front end. Inside a call, the callee's signature with its parameters as
%% declared, each named as §11.4 names it, in three parts around the one at
%% the cursor, which the shell colors; the prelude's too, its parameters
%% named for their roles; nothing outside a call. On a name, its page and
%% beside it the version it appeared in, its own or its module's
signature() ->
    ?assertEqual({'Some', {<<"List.map(list : List(a), ">>, <<"f : (a) -> b receiving e">>,
                           <<") : List(b) receiving e">>}},
                 ern_shell:signature(<<"List.map([1], ">>)),
    ?assertEqual({'Some', {<<"send(address : Address(a), ">>, <<"message : a">>,
                           <<") : Unit">>}},
                 ern_shell:signature(<<"send(a, ">>)),
    %% report §11.4, §5.10: a parameter written as a pattern by its `as`
    ?assertEqual({'Some', {<<"OrderedSet.union(set : OrderedSet.Set(a), ">>,
                           <<"other : OrderedSet.Set(a)">>,
                           <<") : OrderedSet.Set(a) needs a.compare">>}},
                 ern_shell:signature(<<"OrderedSet.union(s, ">>)),
    ?assertEqual('None', ern_shell:signature(<<"1 + ">>)),
    %% a callee that is no function has no signature; a regression test,
    %% where a system reference's showed its type glued to its name
    ?assertEqual('None', ern_shell:signature(<<"Map.empty(">>)),
    {'Some', {MapPage, MapVersion}} = ern_shell:documentation(<<"List.map">>),
    has(MapPage, <<"## List.map">>),
    ?assertEqual({'Some', <<"0.1.0">>}, MapVersion),
    ?assertMatch({'Some', {_, {'Some', <<"0.1.0">>}}}, ern_shell:documentation(<<"send">>)),
    %% report §11.2, §11.4: a parameter written as a pattern with no `as` is
    %% named `_` beside its type, as the page names it, and marked whole
    Dir = ern_helpers:tmp("ern_signature_"),
    ok = file:write_file(filename:join(Dir, "bank.ern"),
                         "export type Money = Money(Int)\n"
                         "export fn scaled(Money(cents) : Money, factor : Int) : Money ="
                         " Money(cents * factor)\n"),
    with_loaded(Dir, [<<"Bank">>],
                fun(_) ->
                    ?assertEqual({'Some', {<<"Bank.scaled(">>, <<"_ : Bank.Money">>,
                                           <<", factor : Int) : Bank.Money">>}},
                                 ern_shell:signature(<<"Bank.scaled(">>)),
                    ?assertEqual({'Some', {<<"Bank.scaled(_ : Bank.Money, ">>,
                                           <<"factor : Int">>, <<") : Bank.Money">>}},
                                 ern_shell:signature(<<"Bank.scaled(m, ">>))
                end).

%% report §11.2: an input entered while another runs waits, and runs after
%% it, in the order entered. A regression test: the session took such an
%% input out of its mailbox while it awaited the first, and dropped it, so
%% the second was echoed and never answered
typing_ahead_test_() ->
    ern_harness:counted_test({waits, 4}, fun typing_ahead/0).

%% The first input runs for 500 ms so that the second line, which the
%% harness sends at once after it, comes while it runs, a time the line's
%% way from the harness to the shell, one write and one read, takes a small
%% part of; nothing the session shows tells when a line has come.
typing_ahead() ->
    Screen = screen(alone("../bin/ern shell"),
                    [{expect, "> "},
                     {send, hex("{ Clock.sleep(500); 1 }\r")},
                     {send, hex("2 + 2\r")},             % typed while the first runs
                     {expect, "1 : Int"},
                     {expect, "4 : Int"},
                     {send, "04"}],
                    {20, 60}),
    Lines = [Line || Line <- binary:split(Screen, <<"\n">>, [global]), Line =/= <<>>],
    Answers = [Line || Line <- Lines, Line =:= <<"1 : Int">> orelse Line =:= <<"4 : Int">>],
    ?assertEqual([<<"1 : Int">>, <<"4 : Int">>], Answers).

%% report §11.2, §6.10: `:load` compiles a module from its source under
%% the source root and puts it in scope; `:reload` compiles again what has
%% changed as a unit of its own beside the previous version, which a
%% process still running it and a binding holding a function of it keep,
%% through every later reload. The session rewrites the source itself, with
%% `Fs.write`, so the test needs no second process. A regression test of
%% the purging reload, which once named what held the previous version and
%% ended it at the next
reload_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload/0).

reload() ->
    Dir = ern_helpers:tmp("ern_reload_"),
    ok = file:write_file(filename:join(Dir, "demo.ern"), demo(1)),
    {0, Output} =
        source_root_session(Dir, [Dir],
                            [":load Demo\n",
                             "Demo.answer()\n",
                             "let g = Demo.answer\n",
                             "spawn(fn() = Demo.tick())\n",
                             write_demo(Dir, 2),
                             ":reload\n",
                             "Demo.answer()\n",
                             "g()\n",
                             write_demo(Dir, 3),
                             ":reload\n",
                             "Demo.answer()\n",
                             "g()\n",
                             ":processes\n"]),
    has(Output, <<"Demo, compiled from ",
                  (shown(Dir, "demo.ern"))/binary>>),
    has(Output, <<"1 : Int">>),
    %% a binding holding a function of the module keeps the version it was
    %% taken from: the new answer, then the old one, after each reload
    has(Output, <<"Demo, compiled again\n> 2 : Int\n> 1 : Int">>),
    has(Output, <<"Demo, compiled again\n> 3 : Int\n> 1 : Int">>),
    %% the process of the first version runs on
    listed(Output, <<"> $Session1.input 4:1 receiving\n">>),
    lacks(Output, <<"previous version">>).

%% report §11.2: `:reload` of a module that has come to use one the session
%% has not loaded compiles that one from its source, as `:load` does. A
%% regression test: the reload was refused, "compile Helper first", and
%% nothing was reloaded
reload_new_dependency_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_new_dependency/0).

reload_new_dependency() ->
    Dir = ern_helpers:tmp("ern_reload_dependency_"),
    ok = file:write_file(filename:join(Dir, "a.ern"), "export let y : Int = 1\n"),
    ok = file:write_file(filename:join(Dir, "helper.ern"), "export let x : Int = 40\n"),
    {0, Output} = source_root_session(Dir, [":load A\n",
                                            write_source(Dir, "a.ern",
                                                         "export let y : Int = Helper.x + 2\n"),
                                            ":reload\n",
                                            "A.y\n"]),
    has(Output, <<"Helper, compiled from ",
                  (shown(Dir, "helper.ern"))/binary, "\n"
                  "A, compiled again\n> 42 : Int">>).

%% report §11.2, §8.5: the values a module's bindings stored go with it
%% where its load is refused, and a failed `:load` leaves none; a reload,
%% which unloads nothing, stores its new version's values beside the
%% previous version's, which that version's code may read for the session's
%% life. Counted by the host's persistent terms, which hold the values, from
%% the session's own inputs: each count holds the binding that takes it,
%% and the shell's start has put the toolchain's own modules, which the
%% failed load's trace reads (ern_code:own_modules/0). A regression test: a
%% failed load's were kept for the life of the node
stored_values_go_test_() ->
    ern_harness:counted_test({waits, 1}, fun stored_values_go/0).

stored_values_go() ->
    Dir = ern_helpers:tmp("ern_stored_values_"),
    ok = file:write_file(filename:join(Dir, "bad.ern"),
                         "export let a : Int = 1\nexport let b : Int = 1 / List.size([])\n"),
    ok = file:write_file(filename:join(Dir, "demo.ern"),
                         "export let kept : Int = 1\nexport let dropped : Int = 2\n"),
    {0, Output} =
        source_root_session(Dir,
                            ["foreign fn info() : Foreign.Term = \"persistent_term:info/0\"\n",
                             "foreign fn get(key : Foreign.Term, map : Foreign.Term) : Int ="
                             " \"maps:get/2\"\n",
                             "fn terms() : Int ="
                             " get(Foreign.term(Foreign.atom(\"count\")), info())\n",
                             "let before = terms()\n:load Bad\nterms() - before\n",
                             ":load Demo\nlet loaded = terms()\n",
                             write_source(Dir, "demo.ern", "export let kept : Int = 1\n"),
                             ":reload\nterms() - loaded\n",
                             write_source(Dir, "demo.ern", "export let kept : Int = 3\n"),
                             ":reload\nterms() - loaded\n"]),
    has(Output, <<"nothing was loaded\n    erlang:'div'/2\n"
                  "    Bad.b:2\n> 1 : Int">>),
    %% the binding `loaded` and each new version's one value
    has(Output, <<"Demo, compiled again\n> 2 : Int\n">>),
    has(Output, <<"Demo, compiled again\n> 3 : Int\n">>).

%% report §11.2, Appendix E.28: a unit a refused `:load` brought stays
%% loaded, out of scope: a process running before the load, the holder of
%% a module loaded first, was handed a function of it by a binding before
%% the fault, and calls it after; the module refused again, unchanged,
%% makes no unit, under its Erlang name and beside it alike, where a changed
%% source of it was refused once and then again. Counted by the host's
%% loaded modules, from the session's own inputs. A regression test,
%% written after the code: the refusal deleted and purged the unit, and the
%% holder faulted at the call
refused_load_keeps_its_unit_test_() ->
    ern_harness:counted_test({waits, 1}, fun refused_load_keeps_its_unit/0).

refused_load_keeps_its_unit() ->
    Dir = ern_helpers:tmp("ern_refused_unit_"),
    ok = file:write_file(filename:join(Dir, "hold.ern"),
                         "export type Msg = Keep(() -> Int) | Run(Reply(Int))\n\n"
                         "fn hold(kept : () -> Int) : Unit receiving Msg =\n"
                         "    receive {\n"
                         "        Keep(given) -> hold(given)\n"
                         "      | Run(reply) -> {\n"
                         "            answer(reply, kept());\n"
                         "            hold(kept)\n"
                         "        }\n"
                         "    }\n\n"
                         "export let holder : Address(Msg) ="
                         " spawn(fn() : Unit receiving Msg = hold(fn() = 0))\n"),
    Giver = fun(Value) ->
                ["fn given() : Int = ", integer_to_list(Value), "\n\n"
                 "let handed : Unit = send(Hold.holder, Hold.Keep(given))\n\n"
                 "let broken : Int = 1 / List.size([])\n"]
            end,
    ok = file:write_file(filename:join(Dir, "giver.ern"), Giver(42)),
    {0, Output} =
        source_root_session(Dir,
                            [":load Hold\n:load Giver\n",
                             "Address.callForever(Hold.holder, Hold.Run)\n",
                             "foreign fn loaded(name : Foreign.Term) : Bool ="
                             " \"erlang:module_loaded/1\"\n",
                             "fn unit(name : String) : Bool ="
                             " loaded(Foreign.term(Foreign.atom(name)))\n",
                             ":load Giver\nunit(\"ern@giver$2\")\n",
                             write_source(Dir, "giver.ern", Giver(43)),
                             ":load Giver\n:load Giver\n",
                             "unit(\"ern@giver\")\nunit(\"ern@giver$2\")\nunit(\"ern@giver$3\")\n",
                             "Address.callForever(Hold.holder, Hold.Run)\n"]),
    %% report §11.2, Appendix E.21: the binding's trace beneath the
    %% refusal's line, as `ern run` writes a fault's
    Refused = <<"> Giver.broken:5 faulted: division by zero; nothing was loaded\n"
                "    erlang:'div'/2\n    Giver.broken:5\n">>,
    has(Output, <<Refused/binary, "> 42 : Int\n">>),
    has(Output, <<Refused/binary, "> false : Bool\n">>),
    has(Output, <<Refused/binary, Refused/binary,
                  "> true : Bool\n> true : Bool\n"
                  "> false : Bool\n> 43 : Int\n">>),
    lacks(Output, <<"> fault:">>).

%% report §11.2, §8.7: a module of the load path whose compiled form is
%% replaced between a refused `:load` that brought it and the next is a
%% unit of its own beside the one the refusal left loaded, and the module
%% that uses it, compiled again, calls that unit: here the replaced
%% `Lib.Value` divides by 2 where the first divided by 0. A regression
%% test, written after the code: with the refused load's units kept, the
%% module was compiled to call the library under its Erlang name before
%% the library was placed, which ran the kept unit's code and faulted again
refused_load_links_a_replaced_library_test_() ->
    ern_harness:counted_test({waits, 3}, fun refused_load_links_a_replaced_library/0).

refused_load_links_a_replaced_library() ->
    Dir = ern_helpers:tmp("ern_replaced_library_"),
    [First, Second, LoadPath, Source] = [filename:join(Dir, Name)
                                         || Name <- ["first", "second", "path", "app"]],
    Value = fun(Root, Divisor) ->
                ok = filelib:ensure_dir(filename:join(Root, "lib/value.ern")),
                ok = file:write_file(filename:join(Root, "lib/value.ern"),
                                     ["export fn divisor() : Int = ", Divisor, "\n"]),
                {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Root ++ " " ++ Root)
            end,
    Value(First, "0"),
    Value(Second, "2"),
    ok = filelib:ensure_dir(filename:join(LoadPath, "lib/value.erc")),
    {ok, _} = file:copy(filename:join(First, "lib/value.erc"),
                        filename:join(LoadPath, "lib/value.erc")),
    ok = filelib:ensure_dir(filename:join(Source, "app.ern")),
    ok = file:write_file(filename:join(Source, "app.ern"),
                         "export let checked : Int = 10 / Lib.Value.divisor()\n"),
    {0, Output} =
        source_root_session(Source, [LoadPath],
                            [":load App\n",
                             "Fs.copy(Path(\"", filename:join(Second, "lib/value.erc"),
                             "\"), Path(\"", filename:join(LoadPath, "lib/value.erc"),
                             "\"), 2000)\n",
                             ":load App\nApp.checked\n"]),
    has(Output, <<"> App.checked:1 faulted: division by zero;"
                  " nothing was loaded\n">>),
    has(Output, <<"> App, compiled from ",
                  (shown(Source, "app.ern"))/binary,
                  "\n> 5 : Int\n">>).

%% report §11.2, §6.10: a binding runs the version it was taken from, and
%% so does one that captures it or calls it, through every later reload,
%% since a reload unloads nothing. A regression test: a closure capturing a
%% function of the module, and one calling such a binding, faulted with the
%% host's `badfun` once the version was purged, and the reload that
%% purged a version once forgot them
reload_bindings_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_bindings/0).

reload_bindings() ->
    Dir = ern_helpers:tmp("ern_reload_bindings_"),
    ok = file:write_file(filename:join(Dir, "demo.ern"), demo(1)),
    {0, Output} =
        source_root_session(Dir, [Dir],
                            [":load Demo\n",
                             "let g = Demo.answer\n",
                             "let captures = { let f = Demo.answer; fn() = f() }\n",
                             "let calls = fn() = g()\n",
                             write_demo(Dir, 2),
                             ":reload\n",
                             "let h = Demo.answer\n",
                             write_demo(Dir, 3),
                             ":reload\n",
                             "g()\ncaptures()\ncalls()\nh()\nDemo.answer()\n"]),
    has(Output, <<"> 1 : Int\n> 1 : Int\n> 1 : Int\n> 2 : Int\n"
                  "> 3 : Int\n">>),
    lacks(Output, <<"badfun">>),
    lacks(Output, <<"previous version">>).

%% report §11.2, §8.5: a reloaded module's binding that faults, and the
%% bindings after it, keep the values the previous version gave them where
%% the previous version has the binding of one hash; one whose hash changed
%% is then without a value, as the reload's line says, and one the previous
%% version did not have is load_evaluates_bindings_test_'s. A reloaded
%% module's dependent is compiled again where its forms reference a
%% definition whose hash the reload changed, as `ern build` would compile
%% it: the reload changes the body of the function the dependent calls and
%% keeps the module's interface.
%%
%% Written after the code (the log's *The Shell's Reload by Hash, Built*);
%% the line and the change kept to a body a regression test, written after
%% the fix: the line said every binding after the fault kept its value, and
%% the change added an export, which compiled the dependent by the rule of
%% interfaces. The binding is named by its site in the new version, which
%% carries the version's number (the log's *MVP 3.1 Read*)
reload_keeps_unchanged_values_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_keeps_unchanged_values/0).

reload_keeps_unchanged_values() ->
    Dir = ern_helpers:tmp("ern_reload_values_"),
    Values = fun(Step, Base) ->
                 ["export fn step(n : Int, k : Int) : Int = ", Step, "\n\n",
                  "export let base : Int = ", Base, "\n\n",
                  "export let other : Int = 20\n"]
             end,
    ok = file:write_file(filename:join(Dir, "counter.ern"), Values("n + k", "10")),
    ok = file:write_file(filename:join(Dir, "user.ern"),
                         "export fn twice(n : Int) : Int = Counter.step(n, n)\n"),
    {0, Output} =
        source_root_session(Dir, [":load User\nCounter.base\n",
                                  write_source(Dir, "counter.ern",
                                               Values("k + n", "10 / List.size([])")),
                                  ":reload\nCounter.base\nCounter.other\nUser.twice(3)\n"]),
    has(Output, <<"Counter, compiled again\nUser, compiled again\n"
                  "Counter$2.base:3 faulted: division by zero; it and"
                  " the bindings after it whose hash changed, or"
                  " which are new, are without a value, but one"
                  " compiled to its value has it, and the rest keep"
                  " the values of the previous version\n">>),
    %% the input's fault, its trace beneath it, a frame a line
    NoValue = <<"fault: the binding has no value, since its load did not finish">>,
    ?assertMatch({match, _}, re:run(Output, ["> ", NoValue,
                                             "\n(    [^\n]*\n)*> 20 : Int\n> 6 : Int\n"])).

%% report §11.2, §11.1: a `:load`ed module whose binding's initializer is a
%% ground term reads its value; a reload whose binding faults leaves such a
%% binding after the fault its value, one whose hash the reload changed and
%% one the previous version did not have, as the reload's line says, the
%% new version's function reading the new value, while a computed binding
%% after the fault is without one. Written after the code, so a regression
%% test
reload_keeps_ground_values_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_keeps_ground_values/0).

reload_keeps_ground_values() ->
    Dir = ern_helpers:tmp("ern_reload_ground_"),
    Counter = fun(Base, Limit, Fresh) ->
                  ["export let base : Int = ", Base, "\n\n",
                   "export let limit = ", Limit, "\n\n", Fresh,
                   "export let later : Int = base + ", Limit, "\n\n",
                   "export fn twice() : Int = limit + limit\n"]
              end,
    ok = file:write_file(filename:join(Dir, "counter.ern"), Counter("10", "5", "")),
    {0, Output} =
        source_root_session(Dir, [":load Counter\nCounter.limit\nCounter.twice()\n",
                                  write_source(Dir, "counter.ern",
                                               Counter("10 / List.size([])", "6",
                                                       "export let fresh = \"new\"\n\n")),
                                  ":reload\nCounter.limit\nCounter.fresh\nCounter.twice()\n"
                                  "Counter.later\n"]),
    has(Output, <<"> 5 : Int\n> 10 : Int\n">>),
    has(Output, <<"Counter$2.base:1 faulted: division by zero; it"
                  " and the bindings after it whose hash changed,"
                  " or which are new, are without a value, but one"
                  " compiled to its value has it, and the rest keep"
                  " the values of the previous version\n">>),
    NoValue = <<"fault: the binding has no value, since its load did not finish">>,
    has(Output, <<"> 6 : Int\n> \"new\" : String\n> 12 : Int\n> ",
                  NoValue/binary>>).

%% report §11.2 *Loading and reloading*, Appendix E.21: a reloaded binding
%% that faults is reported with its cause and its trace beneath, a frame a
%% line, as `:load` writes a faulting binding's: where the bindings before
%% it keep their values, and where a module the reload loads for the first
%% time faults and nothing is reloaded. A regression test: the reload wrote
%% the cause alone
reload_writes_the_trace_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_writes_the_trace/0).

reload_writes_the_trace() ->
    Dir = ern_helpers:tmp("ern_reload_trace_"),
    ok = file:write_file(filename:join(Dir, "demo.ern"),
                         "export let a : Int = 1\nexport let b : Int = 2\n"),
    ok = file:write_file(filename:join(Dir, "top.ern"), "export let y : Int = 1\n"),
    {0, Output} =
        source_root_session(Dir, [":load Demo\n:load Top\n",
                                  write_source(Dir, "demo.ern",
                                               "export let a : Int = 5\n"
                                               "export let b : Int = 1 / List.size([])\n"),
                                  ":reload\nDemo.a\n",
                                  write_source(Dir, "top.ern", "export let y : Int = Fresh.z\n"),
                                  write_source(Dir, "fresh.ern",
                                               "export let z : Int = 1 / List.size([])\n"),
                                  ":reload\nTop.y\n"]),
    has(Output, <<"Demo$2.b:2 faulted: division by zero; it and"
                  " the bindings after it whose hash changed, or"
                  " which are new, are without a value, but one"
                  " compiled to its value has it, and the rest keep"
                  " the values of the previous version\n"
                  "    erlang:'div'/2\n    Demo$2.b:2\n"
                  "> 5 : Int\n">>),
    has(Output, <<"> Fresh.z:1 faulted: division by zero;"
                  " nothing was reloaded\n"
                  "    erlang:'div'/2\n    Fresh.z:1\n"
                  "> 1 : Int\n">>).

%% report §11.2, §6.9: a `:load` whose binding's process is killed loads
%% nothing, and says the binding was killed, by its site, a kill being no
%% fault; the process a binding before it started is killed and named. A
%% regression test, written after the fix: the module was named in place of
%% the binding, and the kill called a fault
killed_binding_test_() ->
    ern_harness:counted_test({waits, 1}, fun killed_binding/0).

killed_binding() ->
    Dir = ern_helpers:tmp("ern_killed_binding_"),
    ok = file:write_file(filename:join(Dir, "k.ern"),
                         "export let w : Address(Int) = spawn(fn() : Unit receiving Int =\n"
                         "    receive { _ -> Unit })\n"
                         "export let x : Unit = kill(Process.fromAddress(self()))\n"),
    {0, Output} = source_root_session(Dir, ":load K\n:processes\n"),
    has(Output, <<"K.x:3 was killed; nothing was loaded, and the"
                  " process spawned at K.w:1 was killed\n"
                  "> no process of the session's is running\n">>).

%% report §11.2, §8.5, Appendix E.18: `:load` evaluates a module's bindings
%% in a process of the shell's own that lives while the session runs, as
%% the entry process lives through a program, so that a listener a binding
%% opens stays open: a later input connects to it and the acceptor a
%% binding spawned answers; the process is the shell's, which `:processes`
%% leaves out. A regression test, written after the fix (the feedback's
%% entry 91): the process ended once the bindings had their values, and
%% the listener with it, before the first input
load_keeps_what_bindings_open_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_keeps_what_bindings_open/0).

load_keeps_what_bindings_open() ->
    Dir = ern_helpers:tmp("ern_load_open_"),
    ok = file:write_file(filename:join(Dir, "greeter.ern"),
                         ["export let listener : Address(Tcp.ListenerMsg) =\n",
                          "    match Tcp.listen(\"127.0.0.1\", 0) {\n",
                          "        Right(opened) -> opened\n",
                          "      | Left(error) -> fault(Io.show(error))\n",
                          "    }\n\n",
                          "export let port : Int = match Tcp.port(listener) {\n",
                          "    Right(number) -> number\n",
                          "  | Left(error) -> fault(Io.show(error))\n",
                          "}\n\n",
                          "fn serve() : Unit = match Tcp.accept(listener, 60000) {\n",
                          "    Right(socket) -> {\n",
                          "        let _ = Tcp.write(socket, String.toUtf8(\"hello\"), 1000);\n",
                          "        Tcp.close(socket);\n",
                          "        serve()\n",
                          "    }\n",
                          "  | Left(_) -> Unit\n",
                          "}\n\n",
                          "let acceptor : Address(Never) = spawn(serve)\n"]),
    {0, Output} =
        source_root_session(Dir,
                            [":load Greeter\n",
                             "1 + 1\n",
                             "{\n",
                             "    let client <- Tcp.connect(\"127.0.0.1\", Greeter.port, 1000);\n",
                             "    let greeting = Tcp.read(client, 1000);\n",
                             "    Tcp.close(client);\n",
                             "    Either.map(greeting, String.fromUtf8)\n",
                             "}\n",
                             ":processes\n"]),
    has(Output, <<"Right(Some(\"hello\"))">>),
    listed(Output, <<"Greeter.acceptor:21 calling Tcp.listen\n">>),
    lacks(Output, <<"Ernest.Shell.load">>).

%% report §11.2, §6.9: a `:load` whose binding faults loads nothing: the
%% process a binding before it started is killed, the refusal names it by
%% its spawn site, and the module loads once its source is mended. Written
%% after the code (the log's *The Shell's Reload by Hash, Built*), where the
%% process ended with
%% `its code was unloaded`, a fault the report no longer has
refused_load_kills_test_() ->
    ern_harness:counted_test({waits, 1}, fun refused_load_kills/0).

refused_load_kills() ->
    Dir = ern_helpers:tmp("ern_refused_load_"),
    Server = fun(Broken) ->
                 ["let worker : Address(Int) =\n",
                  "    spawn(fn() : Unit receiving Int =\n",
                  "        receive { n -> Io.println(Int.toString(n)) })\n",
                  "\nexport let broken : Int = ", Broken, "\n"]
             end,
    ok = file:write_file(filename:join(Dir, "server.ern"), Server("1 / List.size([])")),
    {0, Output} = source_root_session(Dir, [":load Server\n:processes\n",
                                            write_source(Dir, "server.ern", Server("2")),
                                            ":load Server\nServer.broken\n:faults\n"]),
    has(Output, <<"Server.broken:5 faulted: division by zero; nothing"
                  " was loaded, and the process spawned at"
                  " Server.worker:2 was killed\n"
                  "    erlang:'div'/2\n    Server.broken:5\n"
                  "> no process of the session's is running\n">>),
    has(Output, <<"Server, compiled from ",
                  (shown(Dir, "server.ern"))/binary,
                  "\n> 2 : Int\n">>),
    has(Output, <<"no process has faulted">>).

%% report §11.2, §6.9: a refused `:load` kills every process its evaluation
%% started, whatever code it runs: here one started through a function of
%% a module the session loaded before, which runs that module's code and
%% holds a function of the refused module in its state. The refusal names
%% it by its spawn site; `:processes` lists the process the earlier load
%% started alone, which runs on; and a message that would have the killed
%% process call the function reaches nothing. A regression test, written
%% after the fix (the log's *MVP 3.1 Read*): the host's check of a process's code,
%% which sees the code a process runs and not the functions it holds, did
%% not find it, so it ran on unnamed after its function's module was
%% purged, and faulted with the host's `badfun` once it called it
refused_load_kills_holder_test_() ->
    ern_harness:counted_test({waits, 1}, fun refused_load_kills_holder/0).

refused_load_kills_holder() ->
    Dir = ern_helpers:tmp("ern_refused_holder_"),
    ok = file:write_file(filename:join(Dir, "runner.ern"),
                         ["// A hub that steps every runner started with it.\n\n",
                          "export type Msg = Tick\n\n",
                          "type HubMsg = Join(Address(Msg)) | Each\n\n",
                          "let hub : Address(HubMsg) = spawn(fn() = hubbed([]))\n\n",
                          "fn hubbed(runners : List(Address(Msg))) : Unit receiving HubMsg =\n",
                          "    receive {\n",
                          "        Join(runner) -> hubbed(runner :: runners)\n",
                          "      | Each -> {\n",
                          "            List.forEach(runners, fn(runner) = send(runner, Tick));\n",
                          "            hubbed(runners)\n",
                          "        }\n",
                          "    }\n\n",
                          "export fn start(step : (Int) -> Int) : Unit =\n",
                          "    send(hub, Join(spawn(fn() = stepping(step, 0))))\n\n",
                          "export fn tick() : Unit =\n",
                          "    send(hub, Each)\n\n",
                          "fn stepping(step : (Int) -> Int, count : Int) : Unit receiving Msg =\n",
                          "    receive {\n",
                          "        Tick -> {\n",
                          "            Io.println(\"stepped to \" <> Int.toString(step(count)));\n",
                          "            stepping(step, step(count))\n",
                          "        }\n",
                          "    }\n"]),
    ok = file:write_file(filename:join(Dir, "bad.ern"),
                         ["fn next(count : Int) : Int = count + 1\n\n",
                          "export let started : Unit = Runner.start(next)\n\n",
                          "export let broken : Int = 1 / List.size([])\n"]),
    {0, Output} = source_root_session(Dir, [":load Runner\n:load Bad\n:processes\n",
                                            "Runner.tick()\n:processes\n"]),
    listed(Output, <<"Bad.broken:5 faulted: division by zero; nothing"
                     " was loaded, and the process spawned at"
                     " Runner.start:19 was killed\n"
                     "    erlang:'div'/2\n    Bad.broken:5\n"
                     "> Runner.hub:7 receiving\n">>),
    listed(Output, <<"> Runner.hub:7 receiving\n">>, 2),
    [lacks(Output, Text)
     || Text <- [<<"stepped">>, <<"badfun">>, <<"undef">>, <<"Runner.start:19 faulted">>]].

%% report §11.2, §6.10: a function of a previous version that a process
%% holds in its state, and not in its code, keeps running that version
%% through further reloads, since a reload unloads nothing. A regression
%% test of the experiment (the log's *The Nodes' Reasons, Kept*), where the
%% host's check of a process's code did not see such a function, and the
%% reload that purged its version left it to fail at its next call
held_function_keeps_its_version_test_() ->
    ern_harness:counted_test({waits, 1}, fun held_function_keeps_its_version/0).

held_function_keeps_its_version() ->
    Dir = ern_helpers:tmp("ern_held_function_"),
    ok = file:write_file(filename:join(Dir, "runner.ern"),
                         ["export type Msg = Step(Int) | Total(reply : Reply(Int))\n\n",
                          "export fn start(step : (Int, Int) -> Int) : Address(Msg) =\n",
                          "    spawn(fn() = loop(step, 0))\n\n",
                          "fn loop(step : (Int, Int) -> Int, n : Int) : Unit receiving Msg =\n",
                          "    receive {\n",
                          "        Step(k) -> loop(step, step(n, k))\n",
                          "      | Total(=reply) -> {\n",
                          "            answer(reply, n);\n",
                          "            loop(step, n)\n",
                          "        }\n",
                          "    }\n"]),
    Step = fun(Body) -> ["export fn step(n : Int, k : Int) : Int = ", Body, "\n"] end,
    ok = file:write_file(filename:join(Dir, "counter.ern"), Step("n + k")),
    {0, Output} =
        source_root_session(Dir, [":load Runner\n:load Counter\n",
                                  "let r = Runner.start(Counter.step)\nsend(r, Runner.Step(2))\n",
                                  write_source(Dir, "counter.ern", Step("n * k")), ":reload\n",
                                  write_source(Dir, "counter.ern", Step("n - k")), ":reload\n",
                                  write_source(Dir, "counter.ern", Step("0")), ":reload\n",
                                  "send(r, Runner.Step(10))\n",
                                  "Address.callForever(r, fn(x) = Runner.Total(reply = x))\n",
                                  "Counter.step(5, 5)\n:faults\n"]),
    has(Output, <<"> > 12 : Int\n> 0 : Int\n">>),
    has(Output, <<"no process has faulted">>).

%% report §11.2: a module a reload loads for the first time is loaded as
%% `:load` loads it, and where its binding faults nothing is reloaded: the
%% module that came to use it keeps its previous version. Written after
%% the code (the log's *The Shell's Reload by Hash, Built*)
reload_refused_by_a_new_module_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_refused_by_a_new_module/0).

reload_refused_by_a_new_module() ->
    Dir = ern_helpers:tmp("ern_reload_new_fault_"),
    ok = file:write_file(filename:join(Dir, "a.ern"), "export let y : Int = 1\n"),
    ok = file:write_file(filename:join(Dir, "helper.ern"),
                         "export let x : Int = 40 / List.size([])\n"),
    {0, Output} = source_root_session(Dir, [":load A\n",
                                            write_source(Dir, "a.ern",
                                                         "export let y : Int = Helper.x + 2\n"),
                                            ":reload\nA.y\n"]),
    has(Output, <<"Helper.x:1 faulted: division by zero; nothing was"
                  " reloaded\n    erlang:'div'/2\n    Helper.x:1\n"
                  "> 1 : Int">>).

%% report §11.2, §11.1, §6.9: on a node, a module loaded from its compiled
%% form whose unit the node holds with other code, here since the build
%% directory was changed under the running node, is made a unit of its own
%% from its compiled form's forms, `ern@greet$2`, and runs the code it
%% compiled to, the lines of its source the compiled form records giving a
%% process it spawns its site, the module's own; one that holds the same
%% code is the node's own unit. Written after the code, which lifted the
%% refusal the shell's reload by hash had made of the first
compiled_beside_another_test_() ->
    ern_harness:counted_test({waits, 3}, fun compiled_beside_another/0).

compiled_beside_another() ->
    Dir = ern_helpers:tmp("ern_compiled_beside_"),
    node_dir(filename:join(Dir, ".ernest")),
    [begin
         Build = filename:join(Dir, Name),
         ok = filelib:ensure_path(Build),
         ok = file:write_file(filename:join(Build, "greet.ern"),
                              ["export fn hello() : String = \"", Name, "\"\n"
                               "\n"
                               "export fn crash() : Unit = {\n"
                               "    let _ = spawn(fn() = fault(\"crashed\"));\n"
                               "    Unit\n"
                               "}\n"]),
         ok = file:write_file(filename:join(Build, "other.ern"), "export let x : Int = 1\n"),
         {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Build ++ " " ++ Build)
     end || Name <- ["one", "two"]],
    One = filename:join([Dir, "one", "greet.erc"]),
    %% the source root, Dir, holds no source of either module
    {0, Output} =
        line_session(" --config-dir " ++ filename:join(Dir, ".ernest") ++ " --source-root " ++ Dir
                     ++ " --load-path " ++ filename:join(Dir, "one"),
                     ["foreign fn held(name : Foreign.Term) : Bool =\n"
                      "    \"erlang:module_loaded/1\"\n",
                      "match Fs.read(Path(\"", filename:join([Dir, "two", "greet.erc"]),
                      "\"), 2000) {\n",
                      "    Right(bytes) -> Fs.write(Path(\"", One, "\"), bytes, 2000)\n",
                      "  | Left(error) -> Left(error)\n}\n",
                      ":load Greet\nGreet.hello()\nGreet.crash()\n",
                      "held(Foreign.term(Foreign.atom(\"ern@greet$2\")))\n",
                      ":load Other\nOther.x\n"]),
    has(Output, <<"Greet, from ",
                  (shown(Dir, "one/greet.erc"))/binary, "\n"
                  "> \"two\" : String">>),
    has(Output, <<"the process <process.N> of Greet.crash:4 faulted: crashed">>),
    %% the crash's line may come after the next prompt, written as it
    %% arrives while the next input runs (report §11.2)
    has(Output, <<"true : Bool\n">>),
    %% and so may come between the load's line and the value after it:
    %% the two are matched apart, the value after the line
    {LoadedAt, _} = binary:match(Output, <<"Other, from ", (shown(Dir, "one/other.erc"))/binary,
                                           "\n">>),
    {ValueAt, _} = binary:match(Output, <<"1 : Int\n">>),
    ?assert(LoadedAt < ValueAt).

%% report §11.2: in a shell started without `--config-dir`, a module loaded
%% from its compiled form whose unit the session holds with other code, a
%% module of the shell's own, is made a unit of its own from its forms, as
%% in one started with it.
%% Written after the code, which lifted the refusal
compiled_beside_the_shells_own_test_() ->
    ern_harness:counted_test({waits, 2}, fun compiled_beside_the_shells_own/0).

compiled_beside_the_shells_own() ->
    Dir = ern_helpers:tmp("ern_beside_own_"),
    Library = filename:join(Dir, "lib"),
    ok = filelib:ensure_path(Library),
    ok = file:write_file(filename:join(Library, "markdown.ern"),
                         "export fn hello() : String = \"hello\"\n"),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Library ++ " " ++ Library),
    ok = file:delete(filename:join(Library, "markdown.ern")),
    {0, Output} = source_root_session(Dir, [Library],
                                      ":doc List.map\n:load Markdown\nMarkdown.hello()\n"),
    has(Output, <<"Markdown, from ",
                  (shown(Library, "markdown.erc"))/binary, "\n"
                  "> \"hello\" : String">>).

%% report §11.2, §8.7: on a node, `:load` of a module whose source compiles
%% to the code the node holds of it from its build takes that unit as it
%% is, and makes no second one; and so does `:load` of a module whose
%% current compiled form it takes, which compiles nothing. Hello's source
%% is given a comment after its build, which changes its digest and not its
%% code, so that it is compiled. Written after the code (the log's *The
%% Shell's Reload by Hash, Built*); the taken form's half a regression
%% test, written after the code
node_takes_its_build_unit_test_() ->
    ern_harness:counted_test({waits, 2}, fun node_takes_its_build_unit/0).

node_takes_its_build_unit() ->
    Dir = ern_helpers:tmp("ern_build_unit_"),
    node_dir(filename:join(Dir, ".ernest")),
    Build = filename:join(Dir, "b"),
    ok = filelib:ensure_path(Build),
    ok = file:write_file(filename:join(Build, "greet.ern"),
                         "export let greeting : String = \"hi\"\n"),
    Hello = filename:join(Build, "hello.ern"),
    ok = file:write_file(Hello, "export let hello : String = \"hello\"\n"),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Build ++ " " ++ Build),
    ok = file:write_file(Hello, "export let hello : String = \"hello\"\n// Hello's, again.\n"),
    {0, Output} =
        line_session(" --config-dir " ++ filename:join(Dir, ".ernest") ++ " --source-root "
                     ++ Build ++ " --load-path " ++ Build,
                     ["foreign fn held(name : Foreign.Term) : Bool =\n"
                      "    \"erlang:module_loaded/1\"\n"
                      ":load Greet\nGreet.greeting\n"
                      "held(Foreign.term(Foreign.atom(\"ern@greet$2\")))\n"
                      ":load Hello\nHello.hello\n"
                      "held(Foreign.term(Foreign.atom(\"ern@hello$2\")))\n"]),
    has(Output, <<"Greet, from ",
                  (shown(Build, "greet.erc"))/binary, "\n"
                  "> \"hi\" : String\n> false : Bool\n">>),
    has(Output, <<"Hello, compiled from ",
                  (shown(Build, "hello.ern"))/binary, "\n"
                  "> \"hello\" : String\n> false : Bool\n">>).

%% report §11.2: `:load` takes no compiled form compiled from another
%% source: with a deployed build on the load path, whose greet.erc is newer
%% than the source root's greet.ern but was compiled from the build's own,
%% the source root's is compiled; and a form on the load path compiled from
%% the source root's source, other.erc, is taken, whatever the times. A
%% regression test for the other source, written after the code: the
%% sentence first written would have loaded the deployed greet.erc
load_takes_no_form_of_another_source_test_() ->
    ern_harness:counted_test({waits, 3}, fun load_takes_no_form_of_another_source/0).

load_takes_no_form_of_another_source() ->
    Dir = ern_helpers:tmp("ern_load_other_source_"),
    Source = filename:join(Dir, "src"),
    Build = filename:join(Dir, "build"),
    [ok = filelib:ensure_path(Root) || Root <- [Source, Build]],
    Fix = filename:join(Source, "greet.ern"),
    ok = file:write_file(Fix, "export let greeting : String = \"the fix\"\n"),
    ok = file:write_file(filename:join(Build, "greet.ern"),
                         "export let greeting : String = \"deployed\"\n"),
    Other = filename:join(Source, "other.ern"),
    ok = file:write_file(Other, "export let other : String = \"built from the source root\"\n"),
    {0, _} = ern_pty:sh("../bin/ern build " ++ Build),
    {0, _} = ern_pty:sh("../bin/ern build --source-root " ++ Source ++ " --build-root " ++ Build
                        ++ " " ++ Other),
    Past = os:system_time(second) - 60,
    [ok = file:write_file_info(File, #file_info{mtime = Past}, [{time, posix}])
     || File <- [Fix, Other]],
    {0, Output} = source_root_session(Source, [Build],
                                      [":load Greet\nGreet.greeting\n:load Other\nOther.other\n"]),
    has(Output, <<"Greet, compiled from ",
                  (shown(Source, "greet.ern"))/binary, "\n"
                  "> \"the fix\" : String\n">>),
    has(Output, <<"Other, from ",
                  (shown(Build, "other.erc"))/binary, "\n"
                  "> \"built from the source root\" : String\n">>).

%% report §11.2, §4.2: `:load` of a module whose source the source root
%% does not hold takes its compiled form under the source root before one
%% on a `--load-path` root, as `ern build` and `ern run` in the same tree
%% take it. Written before the code, which tried the source root last
load_takes_the_source_roots_form_first_test_() ->
    ern_harness:counted_test({waits, 3}, fun load_takes_the_source_roots_form_first/0).

load_takes_the_source_roots_form_first() ->
    Dir = ern_helpers:tmp("ern_load_source_root_first_"),
    [Source, Library] = [filename:join(Dir, Leaf) || Leaf <- ["src", "lib"]],
    [begin
         ok = filelib:ensure_path(Root),
         Greet = filename:join(Root, "greet.ern"),
         ok = file:write_file(Greet, ["export let greeting : String = \"", Whose, "\"\n"]),
         {0, _} = ern_pty:sh("../bin/ern build " ++ Root),
         ok = file:delete(Greet)
     end || {Root, Whose} <- [{Source, "the source root's"}, {Library, "the load path's"}]],
    {0, Output} = source_root_session(Source, [Library], ":load Greet\nGreet.greeting\n"),
    has(Output, <<"Greet, from ", (shown(Source, "greet.erc"))/binary,
                  "\n> \"the source root's\" : String\n">>).

%% report §11.2: `:load` takes no compiled form that calls a module the
%% session holds at a reload's version: D's form is taken, a comment added
%% to its source and D reloaded, which changes no hash M's form references,
%% and M, whose form beside its source is compiled from it and against
%% D's interface, is compiled, so that it reads D's binding from D's second
%% version, as the session does; the form would read the first's. A
%% regression test for the reloaded module, written after the code
load_takes_no_form_calling_a_reloaded_module_test_() ->
    ern_harness:counted_test({waits, 2}, fun load_takes_no_form_calling_a_reloaded_module/0).

load_takes_no_form_calling_a_reloaded_module() ->
    Dir = ern_helpers:tmp("ern_load_reloaded_"),
    Stamp = "export let stamp : Int = Clock.monotonicMicros()\n",
    ok = file:write_file(filename:join(Dir, "d.ern"), ["// D's stamp.\n", Stamp]),
    ok = file:write_file(filename:join(Dir, "m.ern"), "export fn stamp() : Int = D.stamp\n"),
    {0, _} = ern_pty:sh("../bin/ern build " ++ Dir),
    {0, Output} = source_root_session(Dir, [":load D\n",
                                            write_source(Dir, "d.ern",
                                                         ["// D's stamp, of a second version.\n",
                                                          Stamp]),
                                            ":reload\n",
                                            ":load M\n",
                                            "M.stamp() == D.stamp\n"]),
    has(Output, <<"D, from ", (shown(Dir, "d.erc"))/binary,
                  "\n">>),
    has(Output, <<"D, compiled again\n">>),
    has(Output, <<"M, compiled from ", (shown(Dir, "m.ern"))/binary,
                  "\n> true : Bool\n">>).

%% report §11.2: `:load` takes a compiled form whose recorded source digest
%% is that of the source the session reads, whatever the two files' times:
%% Same's source, touched after its build and unchanged, is taken from its
%% form, and Changed's, changed and given a time before its build's, is
%% compiled, its new value read. Written before the fix: `:load` compared
%% the times, of files that an attached shell's two machines may keep by
%% two clocks
load_judges_by_digest_test_() ->
    ern_harness:counted_test({waits, 2}, fun load_judges_by_digest/0).

load_judges_by_digest() ->
    Dir = ern_helpers:tmp("ern_load_digest_"),
    Same = filename:join(Dir, "same.ern"),
    Changed = filename:join(Dir, "changed.ern"),
    ok = file:write_file(Same, "export let same : Int = 1\n"),
    ok = file:write_file(Changed, "export let changed : Int = 1\n"),
    {0, _} = ern_pty:sh("../bin/ern build " ++ Dir),
    Now = os:system_time(second),
    ok = file:write_file_info(Same, #file_info{mtime = Now + 60}, [{time, posix}]),
    ok = file:write_file(Changed, "export let changed : Int = 2\n"),
    ok = file:write_file_info(Changed, #file_info{mtime = Now - 60}, [{time, posix}]),
    {0, Output} =
        source_root_session(Dir, ":load Same\nSame.same\n:load Changed\nChanged.changed\n"),
    has(Output, <<"Same, from ", (shown(Dir, "same.erc"))/binary,
                  "\n> 1 : Int\n">>),
    has(Output, <<"Changed, compiled from ",
                  (shown(Dir, "changed.ern"))/binary,
                  "\n> 2 : Int\n">>).

%% report §11.2: `:load` takes no compiled form another build of `ern`
%% wrote: greet.erc, beside its source and compiled from it, its chunk
%% naming another build of this version, is compiled afresh, and other.erc,
%% as this build wrote it, is taken. A regression test, written after the
%% code: the shell compared the source, the interfaces and the standard
%% library but not the build, and a form an older build wrote kept alive a
%% defect this build had fixed, until the file was deleted. It does not
%% cover a compiled form with no source, which `:load` loads as `ern run`
%% does
load_takes_no_form_of_another_build_test_() ->
    ern_harness:counted_test({waits, 2}, fun load_takes_no_form_of_another_build/0).

load_takes_no_form_of_another_build() ->
    Dir = ern_helpers:tmp("ern_load_other_build_"),
    ok = file:write_file(filename:join(Dir, "greet.ern"),
                         "export let greeting : String = \"hi\"\n"),
    ok = file:write_file(filename:join(Dir, "other.ern"), "export let other : Int = 1\n"),
    {0, _} = ern_pty:sh("../bin/ern build " ++ Dir),
    Erc = filename:join(Dir, "greet.erc"),
    {ok, Built} = file:read_file(Erc),
    {ok, _, Chunks} = beam_lib:all_chunks(Built),
    Forged = [case Id of
                  "ErnI" ->
                      #{compiler := Compiler} = Facts = binary_to_term(Chunk),
                      [Version | _] = binary:split(Compiler, <<"+">>),
                      {Id, term_to_binary(Facts#{compiler := <<Version/binary, "+another">>})};
                  _ ->
                      {Id, Chunk}
              end || {Id, Chunk} <- Chunks],
    {ok, Beam} = beam_lib:build_module(Forged),
    ok = file:write_file(Erc, Beam),
    {0, Output} =
        source_root_session(Dir, ":load Greet\nGreet.greeting\n:load Other\nOther.other\n"),
    has(Output, <<"Greet, compiled from ",
                  (shown(Dir, "greet.ern"))/binary, "\n"
                  "> \"hi\" : String\n">>),
    has(Output, <<"Other, from ", (shown(Dir, "other.erc"))/binary,
                  "\n> 1 : Int\n">>).

%% report §8.6, §11.2, Appendix E.23: in the shell a program is told of its
%% end as one `ern run` runs is: a subscriber an input spawned is told when
%% the session ends, and what it prints and the end's lines are shown
%% before `ern` ends. Written after the code (the log's *Termination Told,
%% Built*).
%%
%% The input that spawns the subscriber ends once the subscriber has said
%% it has subscribed, and only then is the shell told to quit, since
%% nothing orders a spawned process's acts before its spawner's next
%% (§6.2): an end begun as the input ends can find no subscription. So the
%% test no longer covers an end that races a subscription
shell_told_of_the_end_test_() ->
    ern_harness:counted_test({waits, 1}, fun shell_told_of_the_end/0).

shell_told_of_the_end() ->
    {0, Output} =
        line_session(["type Msg = Ready | Terminating(Reply(Unit))\n",
                      "fn keeper(spawner : Address(Msg)) : Unit receiving Msg = {"
                      " Os.subscribeTermination(Terminating); send(spawner, Ready); receive {",
                      " Terminating(reply) -> { Io.println(\"told\"); answer(reply, Unit) }",
                      " } }\n",
                      "{ let me = self(); let _ = spawn(fn() = keeper(me));"
                      " receive { Ready -> Unit } }\n",
                      ":quit\n"]),
    %% what the subscriber prints and what the runtime says come by two
    %% streams, which nothing orders one against the other (§11.2)
    has(Output, <<"told\n">>),
    has(Output, <<"the end waits for 1 subscriber: $Session1.input 3:1\n">>),
    has(Output, <<"the subscriber $Session1.input 3:1 answered\n">>).

%% report §8.6, §11.2, §12.4: in the shell, as in `ern run`, a termination
%% during the end's flush ends the shell without it, at once, with the
%% status of what began the end, though what the session wrote waits for
%% a standard output that takes nothing: the screen and the shell's
%% writes wait on it, and the end waits on the screen no longer.
%%
%% Here standard output is a named pipe whose reading end is held open and
%% never read. An input spawns a subscriber that, told, says so on a
%% connection of the test's and never answers; another writes a megabyte
%% and a byte, and then connects. A termination begins the end, and the
%% subscriber is told; a hangup and a termination follow, one cutting the
%% wait and the other ending the flush, in whichever order the host
%% delivers them, since two different signals are never merged into one.
%% The shell ends sooner than one of the screen's drains could end, after
%% which the shell went on before; it is a timing test.
stalled_flush_ends_at_once_test_() ->
    ern_harness:counted_test({waits, 4}, fun stalled_flush_ends_at_once/0).

stalled_flush_ends_at_once() ->
    Pipe = scratch_name("ern_stalled_"),
    [] = os:cmd("mkfifo " ++ Pipe),
    {ok, Listener} = gen_tcp:listen(0, [binary, {active, false}, {ip, {127, 0, 0, 1}}]),
    {ok, Port} = inet:port(Listener),
    Holder = open_port({spawn_executable, "/bin/sh"},
                       [{args, ["-c", "exec 3< " ++ Pipe ++ "; read line"]}, exit_status, binary]),
    Shell = open_port({spawn_executable, "/bin/sh"},
                      [{args, ["-c", alone("exec ../bin/ern shell 2>&1 > " ++ Pipe)]},
                       exit_status, binary]),
    Connect = "Tcp.connect(\"127.0.0.1\", " ++ integer_to_list(Port) ++ ", "
        ++ ern_harness:wait_ms_text() ++ ")",
    try
        true = port_command(Shell, ["spawn(fn() : Unit receiving Reply(Unit) = {"
                                    " Os.subscribeTermination(fn(reply) = reply);"
                                    " let c = ", Connect,
                                    "; receive { _ -> match c { Right(socket) -> {"
                                    " let _ = Tcp.write(socket, String.toUtf8(\"told\\n\"), ",
                                    ern_harness:wait_ms_text(), "); receive { _ -> Unit } }"
                                    " | Left(_) -> Unit } } })\n"]),
        Told = ern_harness:accepted(Listener),
        true = port_command(Shell, [stalled_write(), " let _ = ", Connect, "; Unit }\n"]),
        _ = ern_harness:accepted(Listener),
        true = ern_harness:run_signaled(Shell, "TERM"),
        ?assertEqual({ok, <<"told\n">>}, ern_harness:received(Told, 5)),
        Sent = erlang:monotonic_time(millisecond),
        true = ern_harness:run_signaled(Shell, "HUP"),
        true = ern_harness:run_signaled(Shell, "TERM"),
        ?assertMatch({143, _}, ern_harness:collected(Shell, 1)),
        ?assertMatch({Ms, Drain} when Ms < Drain,
                     {erlang:monotonic_time(millisecond) - Sent, screen_ms()})
    after
        ok = gen_tcp:close(Listener),
        ern_harness:closed(Holder),
        ern_harness:closed(Shell)
    end.

%% report §8.6, §12.1, §12.4: the same at a terminal whose reader has
%% stopped, the harness reading nothing once the megabyte's first bytes
%% have come, so that a write of the shell's waits on the terminal: the
%% shell ends, what it had still to write lost, the end of the paste mode
%% among it, and the terminal's settings given back.
%%
%% The subscriber and the write each say where they stand by a named pipe
%% of the test's that `cat` reads, and the shell's end while the terminal
%% is not read is told by a watcher that the command starts before the
%% shell, which reads a named pipe the shell holds open for writing to its
%% end, then reads the terminal's settings as the shell left them and opens
%% a third pipe. Then the harness reads again, and the shell's status is
%% the termination's.
stalled_terminal_ends_at_once_test_() ->
    ern_harness:counted_test({waits, 5}, fun stalled_terminal_ends_at_once/0).

stalled_terminal_ends_at_once() ->
    [Subscribed, Told, Written, Watched, Ended] =
        [scratch_name("ern_" ++ Name ++ "_")
         || Name <- ["subscribed", "told", "written", "watched", "ended"]],
    lists:foreach(fun(Pipe) -> [] = os:cmd("mkfifo " ++ Pipe) end,
                  [Subscribed, Told, Written, Watched, Ended]),
    Watcher = ern_pty:watcher(),
    Read = fun(Pipe) -> "let _ = Os.run(Os.command(\"cat\", [\"" ++ Pipe ++ "\"]), "
                            ++ ern_harness:wait_ms_text() ++ ");" end,
    Subscriber = "spawn(fn() : Unit receiving Reply(Unit) = {"
        " Os.subscribeTermination(fn(reply) = reply); "
        ++ Read(Subscribed) ++ " receive { _ -> { " ++ Read(Told)
        ++ " receive { _ -> Unit } } } })\r",
    Write = stalled_write() ++ " " ++ Read(Written) ++ " Unit }\r",
    {Status, Data} = ern_pty:watched(Watcher, Watched, Ended, alone("exec ../bin/ern shell"),
                                     [{expect, "> "},
                                      {send, hex(Subscriber)},
                                      {put, Subscribed},
                                      {expect, "Address("},
                                      {expect, "> "},
                                      {send, hex(Write)},
                                      {expect, "xxxxxxxxxxxxxxxx"},
                                      stall,
                                      {put, Written},
                                      {signal, "termination"},
                                      {put, Told},
                                      {signal, "hangup"},
                                      {signal, "termination"},
                                      {put, Ended},
                                      release]),
    ?assertEqual(143, Status),
    ?assertEqual(ern_pty:settings(Watcher, found), ern_pty:settings(Watcher, left)),
    lacks(Data, ern_pty:paste_off()),
    ?assert(ern_pty:count(Data, <<"x">>) < 1048576).

%% report §12.1, §11.2: where nothing stalls, the shell's end at a terminal
%% ends the paste mode it began, once, after all it wrote, and gives the
%% terminal's settings back. A regression test, written beside the tests
%% above, of the end's write of the paste mode's end: it does not cover a
%% session that `C-d` ends, nor an attached shell.
shell_end_gives_the_terminal_back_test_() ->
    ern_harness:counted_test({waits, 3}, fun shell_end_gives_the_terminal_back/0).

shell_end_gives_the_terminal_back() ->
    [Watched, Ended] = [scratch_name("ern_" ++ Name ++ "_") || Name <- ["watched", "ended"]],
    lists:foreach(fun(Pipe) -> [] = os:cmd("mkfifo " ++ Pipe) end, [Watched, Ended]),
    Watcher = ern_pty:watcher(),
    {0, Data} = ern_pty:watched(Watcher, Watched, Ended, alone("exec ../bin/ern shell"),
                                [{expect, "> "},
                                 {send, hex("1 + 1\r")},
                                 {expect, "2 : Int"},
                                 {send, hex(":quit\r")},
                                 {put, Ended}]),
    ?assertEqual(ern_pty:settings(Watcher, found), ern_pty:settings(Watcher, left)),
    PasteOff = ern_pty:paste_off(),
    ?assertEqual(1, ern_pty:count(Data, PasteOff)),
    ?assertEqual(PasteOff, binary:part(Data, byte_size(Data), -byte_size(PasteOff))).

%% An input that writes a megabyte and then a byte to standard output, a
%% block whose end the caller writes: the screen writes the megabyte, and
%% the byte waits behind it where standard output takes nothing.
stalled_write() ->
    "{ Io.write(Bytes.repeat(<<120>>, 1048576)); Io.write(<<121>>);".

%% Report §11.2, §8.6: the milliseconds the screen waits for the local
%% half to write what it was sent, which a drain of the end's waited
%% before it went on without, as the shell's source states them.
screen_ms() ->
    {ok, Source} = file:read_file("../src/shell/ernest/shell.ern"),
    {match, [Ms]} = re:run(Source, "^let screenMs = ([0-9]+)$",
                           [multiline, {capture, all_but_first, binary}]),
    binary_to_integer(Ms).

demo(Value) ->
    ["export fn answer() : Int = ", integer_to_list(Value), "\n\n",
     %% a wait with no alarm, so that `:processes` finds it receiving at
     %% any moment, where a tick every 50 ms ran for a moment each time
     "export fn tick() : Unit receiving Unit = receive { _ -> Unit }\n"].

write_demo(Dir, Value) ->
    write_source(Dir, "demo.ern", demo(Value)).

%% An input that writes a module's source, so that the session is what
%% changes it (E.17).
write_source(Dir, File, Source) ->
    Text = lists:flatten(Source),
    Escaped = lists:flatten([case Char of $\n -> "\\n"; $" -> "\\\""; _ -> Char end
                             || Char <- Text]),
    ["Fs.write(Path(\"", filename:join(Dir, File), "\"), String.toUtf8(\"", Escaped,
     "\"), 2000)\n"].

%% report §11.2: a `:reload` in which a changed module does not compile
%% reloads none of them, so the session goes on with every module as it
%% was, and the next `:reload` that compiles them all reloads them all. A
%% regression test: the modules before the one that failed were loaded
%% again while the session kept their previous interfaces, so the session
%% ran code its checker had not seen
reload_all_or_nothing_test_() ->
    ern_harness:counted_test({waits, 1}, fun reload_all_or_nothing/0).

reload_all_or_nothing() ->
    Dir = ern_helpers:tmp("ern_reload_all_"),
    ok = file:write_file(filename:join(Dir, "alpha.ern"), answer(1)),
    ok = file:write_file(filename:join(Dir, "beta.ern"), answer(1)),
    {0, Output} = source_root_session(Dir, [":load Alpha\n", ":load Beta\n",
                                            write_source(Dir, "alpha.ern", answer(2)),
                                            write_source(Dir, "beta.ern",
                                                         "export fn answer() : Int = \"no\"\n"),
                                            ":reload\n",
                                            "Alpha.answer() + 10\n",
                                            write_source(Dir, "beta.ern", answer(3)),
                                            ":reload\n",
                                            "Alpha.answer() + 20\n",
                                            "Beta.answer() + 30\n"]),
    has(Output, <<"beta.ern:1:">>),
    has(Output, <<"nothing was reloaded">>),
    has(Output, <<"> 11 : Int">>),
    has(Output, <<"Alpha, compiled again">>),
    has(Output, <<"Beta, compiled again">>),
    has(Output, <<"> 22 : Int">>),
    has(Output, <<"> 33 : Int">>).

answer(Value) ->
    ["export fn answer() : Int = ", integer_to_list(Value), "\n"].

%% report §11.2, §8.5: `:load` evaluates a module's top-level bindings, a
%% service among them, before the module is in scope, and one that faults
%% loads nothing; `:reload` evaluates them again, a service of the new
%% version starting, and one that faults keeps, with those after it, what
%% the previous version gave, but for a binding the previous version did
%% not have, which is without a value, as the reload's line says. A
%% regression test: `:load` evaluated none, so a loaded module's value
%% faulted with `error:badarg` when it was used; and the line said that
%% every binding after the fault kept its value
load_evaluates_bindings_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_evaluates_bindings/0).

load_evaluates_bindings() ->
    Dir = ern_helpers:tmp("ern_load_bindings_"),
    Counter = fun(Start) ->
                  ["export type Msg = Get(reply : Reply(Int))\n",
                   "fn serve(n : Int) : Unit receiving Msg =\n",
                   "    receive { Get(reply = r) -> { answer(r, n); serve(n) } }\n",
                   "export let service : Address(Msg) =\n",
                   "    spawn(fn() : Unit receiving Msg = serve(", integer_to_list(Start), "))\n",
                   "export let base = ", integer_to_list(Start), " * 10\n"]
              end,
    Ask = "Address.callForever(Counter.service, fn(r) = Counter.Get(reply = r))\n",
    ok = file:write_file(filename:join(Dir, "counter.ern"), Counter(1)),
    ok = file:write_file(filename:join(Dir, "bad.ern"),
                         "export let zero = List.size([])\nexport let boom = 1 / zero\n"),
    {0, Output} = source_root_session(Dir, [":load Counter\n",
                                            "Counter.base\n",
                                            Ask,
                                            ":load Bad\n",
                                            "Bad.zero\n",
                                            write_source(Dir, "counter.ern", Counter(2)),
                                            ":reload\n",
                                            "Counter.base\n",
                                            Ask,
                                            write_source(Dir, "counter.ern",
                                                         [Counter(3),
                                                          "export let late = 1 / List.size([])\n"]),
                                            ":reload\n",
                                            "Counter.base\n",
                                            "Counter.late\n"]),
    has(Output, <<"> 10 : Int\n> 1 : Int">>),
    has(Output, <<"Bad.boom:2 faulted: division by zero;"
                  " nothing was loaded">>),
    has(Output, <<"unknown name Bad.zero">>),
    has(Output, <<"> 20 : Int\n> 2 : Int">>),
    %% the bindings before the one that faults take the new version's values;
    %% the binding is named by its site in the third version (the log's *MVP
    %% 3.1 Read*)
    ?assertMatch({match, _}, re:run(Output, "Counter\\$3\\.late:[0-9]+ faulted: division by zero;"
                                            " it and"
                                            " the bindings after it whose hash changed, or which"
                                            " are new, are without a value")),
    has(Output, <<"> 30 : Int">>),
    %% one the previous version did not have has no value
    has(Output, <<"the binding has no value, since its load did"
                  " not finish">>).

%% The integers a session answered with, `> n : Int`, each of at least
%% Digits digits, in the order it answered them.
answers(Output, Digits) ->
    Pattern = "^> ([0-9]{" ++ integer_to_list(Digits) ++ ",}) : Int$",
    [binary_to_integer(Number)
     || Line <- binary:split(Output, <<"\n">>, [global]),
        {match, [Number]} <- [re:run(Line, Pattern, [{capture, all_but_first, binary}])]].

%% A file of its own under the run's, for a session's inputs.
scratch_file(Prefix) ->
    scratch_name(Prefix) ++ ".in".

scratch_name(Prefix) ->
    filename:join(ern_helpers:run_dir(), Prefix ++ os:getpid() ++ "_"
                                         ++ integer_to_list(erlang:unique_integer([positive]))).

%% Report §11.2, §11.5: a file under Dir as the shell names it, from the
%% working directory, which a session started here shares with the test,
%% or by its absolute path where it lies outside it (ern_job:shown/1).
shown(Dir, File) ->
    unicode:characters_to_binary(ern_job:shown(filename:join(Dir, File))).

%% report §11.2: `:load` of a module the session has loaded is refused and
%% names `:reload`, which is what compiles a loaded module again; a process
%% running it goes on. A regression test: a second `:load` loaded the
%% module over itself, and a third purged the version a process ran and
%% killed the process, which nothing reported
load_loaded_test_() ->
    ern_harness:counted_test({waits, 1}, fun load_loaded/0).

load_loaded() ->
    Dir = ern_helpers:tmp("ern_load_twice_"),
    ok = file:write_file(filename:join(Dir, "demo.ern"), demo(1)),
    {0, Output} = source_root_session(Dir, [":load Demo\n", "spawn(fn() = Demo.tick())\n",
                                            ":load Demo\n", ":load Demo\n", ":processes\n"]),
    ?assertEqual(2, ern_pty:count(Output, <<"Demo is loaded already; :reload compiles it again">>)),
    listed(Output, <<"$Session1.input 2:1 receiving\n">>),
    lacks(Output, <<"no process of the session's is running">>).

%% report §8.5, §11.2: `:reload` evaluates the changed modules' bindings in
%% dependency order. A regression test: it took them in the order of their
%% names, so a module read the value its dependency's previous version gave
reload_in_dependency_order_test_() ->
    ern_harness:counted_test({waits, 2}, fun reload_in_dependency_order/0).

reload_in_dependency_order() ->
    Dir = ern_helpers:tmp("ern_reload_order_"),
    ModuleA = fun(Value) -> ["export let y : Int = B.x + ", integer_to_list(Value), "\n"] end,
    ModuleB = fun(Value) -> ["export let x : Int = ", integer_to_list(Value), "\n"] end,
    ok = file:write_file(filename:join(Dir, "a.ern"), ModuleA(100)),
    ok = file:write_file(filename:join(Dir, "b.ern"), ModuleB(1)),
    {0, _} = ern_pty:sh("../bin/ern build " ++ Dir),
    {0, Output} = source_root_session(Dir, [Dir],
                                      [":load A\n", "A.y\n",
                                       write_source(Dir, "a.ern", ModuleA(200)),
                                       write_source(Dir, "b.ern", ModuleB(2)),
                                       ":reload\n", "A.y\n"]),
    has(Output, <<"101 : Int">>),
    has(Output, <<"202 : Int">>).

%% report §11.2, §11.8: `:load` of a compiled module under a path that is
%% not ASCII says where it came from, and one whose compiled form cannot be
%% read is refused with the file and the host's reason, the session going
%% on. A regression test: the first ended the shell with a badarg, the
%% second with a badmatch, each with status 70
load_compiled_test_() ->
    ern_harness:counted_test({waits, 2}, fun load_compiled/0).

load_compiled() ->
    Dir = ern_helpers:tmp("ern_load_compiled_"),
    Build = filename:join(Dir, "łódź"),
    Sources = filename:join(Dir, "src"),
    Empty = filename:join(Dir, "empty"),
    ok = filelib:ensure_path(Sources),
    ok = filelib:ensure_path(Empty),
    ok = file:write_file(filename:join(Sources, "m.ern"), "export let x : Int = 1\n"),
    ok = file:write_file(filename:join(Sources, "n.ern"), "export let y : Int = 2\n"),
    {0, _} = ern_pty:sh("../bin/ern build --build-root " ++ Build ++ " " ++ Sources),
    ok = file:change_mode(filename:join(Build, "n.erc"), 8#000),
    {0, Output} = source_root_session(Empty, [Build], ":load M\nM.x\n:load N\n2\n"),
    ok = file:change_mode(filename:join(Build, "n.erc"), 8#600),
    has(Output, unicode:characters_to_binary(
                  ["> M, from ", shown(Build, "m.erc"),
                   "\n> 1 : Int"])),
    has(Output, <<"/n.erc: permission denied\n> 2 : Int">>).

%% report §11.2: a `:load` whose binding faults leaves nothing of the
%% module, the processes its bindings started among it. A regression test:
%% such a process ran on in the code that was not loaded
failed_load_leaves_nothing_test_() ->
    ern_harness:counted_test({waits, 1}, fun failed_load_leaves_nothing/0).

failed_load_leaves_nothing() ->
    Dir = ern_helpers:tmp("ern_failed_load_"),
    ok = file:write_file(filename:join(Dir, "bad.ern"),
                         ["let worker : Address(Unit) = spawn(fn() = loop())\n",
                          "fn loop() : Unit receiving Unit = receive { _ -> loop() }\n",
                          "export let late : Int = 1 / List.size([])\n"]),
    {0, Output} = source_root_session(Dir, ":load Bad\n:processes\n"),
    has(Output, <<"nothing was loaded">>),
    has(Output, <<"no process of the session's is running">>).

%% report §11.2, §4.2: the module an input becomes, and the one that holds
%% what a `let` binds, have names no program writes, so a module of the
%% same spelling is a module like any other and the session's declarations
%% stand beside it. A regression test: the first input was the module
%% `Input1`, and `:load Input1` put a module in its place, taking the
%% session's `f` with it
input_namespace_test_() ->
    ern_harness:counted_test({waits, 1}, fun input_namespace/0).

input_namespace() ->
    Dir = ern_helpers:tmp("ern_inputs_"),
    ok = file:write_file(filename:join(Dir, "input1.ern"), answer(7)),
    ok = file:write_file(filename:join(Dir, "bindings2.ern"), answer(8)),
    {0, Output} = source_root_session(Dir, ["fn f() : Int = 1\n", "let x = 2\n", ":load Input1\n",
                                            ":load Bindings2\n", "f() + x\n", "Input1.answer()\n",
                                            "Bindings2.answer()\n"]),
    has(Output, <<"> 3 : Int">>),
    has(Output, <<"> 7 : Int">>),
    has(Output, <<"> 8 : Int">>).

%% report §11.2, §11.1: `:load` finds what the module uses as `ern build`
%% finds it, on every root of the load path. A regression test: the
%% compiler the shell calls read the dependencies' interfaces from the
%% first root alone, and did not look on the load path for a dependency
load_path_dependency_test_() ->
    ern_harness:counted_test({waits, 2}, fun load_path_dependency/0).

load_path_dependency() ->
    Dir = ern_helpers:tmp("ern_load_deps_"),
    Library = filename:join(Dir, "lib"),
    SourceRoot = filename:join(Dir, "src"),
    First = filename:join(Dir, "first"),
    Second = filename:join(Dir, "second"),
    [ok = filelib:ensure_path(Path) || Path <- [Library, SourceRoot, First]],
    ok = file:write_file(filename:join(Library, "dep.ern"), answer(5)),
    ok = file:write_file(filename:join(SourceRoot, "user.ern"),
                         "export fn twice() : Int = Dep.answer() * 2\n"),
    {0, _} = ern_pty:sh(
        "../bin/ern build --source-root " ++ Library ++ " --build-root " ++ Second ++ " "
        ++ filename:join(Library, "dep.ern")),
    {0, Output} = source_root_session(SourceRoot, [First, Second],
                                      [":load User\n", "User.twice()\n"]),
    has(Output, <<"User, compiled from ",
                  (shown(SourceRoot, "user.ern"))/binary>>),
    has(Output, <<"> 10 : Int">>).

%% report §11.2: `:load` refuses a compiled module as `ern run` does, one
%% compiled against another interface of a module it uses than the session
%% holds, and loads nothing. A regression test: `:load` took such a module
%% and it faulted where the two differed
load_refuses_stale_compiled_test_() ->
    ern_harness:counted_test({waits, 3}, fun load_refuses_stale_compiled/0).

load_refuses_stale_compiled() ->
    Dir = ern_helpers:tmp("ern_load_stale_"),
    Library = filename:join(Dir, "lib"),
    Build = filename:join(Dir, "build"),
    Empty = filename:join(Dir, "empty"),
    [ok = filelib:ensure_path(Path) || Path <- [Library, Build, Empty]],
    ok = file:write_file(filename:join(Library, "dep.ern"), answer(5)),
    ok = file:write_file(filename:join(Library, "user.ern"),
                         "export fn twice() : Int = Dep.answer() * 2\n"),
    BuildPath = fun(Path) ->
                    {0, _} = ern_pty:sh(
                        "../bin/ern build --source-root " ++ Library ++ " --build-root "
                        ++ Build ++ " " ++ Path)
                end,
    BuildPath(Library),
    %% Dep's interface changes, and Dep alone is built again
    ok = file:write_file(filename:join(Library, "dep.ern"),
                         "export fn answer() : String = \"five\"\n"),
    BuildPath(filename:join(Library, "dep.ern")),
    {0, Output} = source_root_session(Empty, [Build], [":load User\n", "User.twice()\n"]),
    has(Output, <<"User was compiled against another Dep; build User"
                  " again">>),
    has(Output, <<"unknown name User.twice">>).

%% report §11.2: the fields completion offers inside a constructor are
%% those of the constructor written there, found as the checker finds it:
%% a qualified one in its module, in an expression and in a pattern alike.
%% A regression test: the fields were looked up by the constructor's bare
%% name, so a constructor another module also declares offered the fields
%% of whichever module came first
fields_by_module() ->
    Dir = ern_helpers:tmp("ern_fields_"),
    ok = file:write_file(filename:join(Dir, "circles.ern"),
                         "export type Shape = Round(radius : Int)\n"),
    ok = file:write_file(filename:join(Dir, "discs.ern"),
                         "export type Shape = Round(diameter : Int, hole : Bool)\n"),
    Texts = fun({'Fields', Names}) -> [Text || {'Name', Text, _, _} <- Names];
               (Other) -> Other
            end,
    with_loaded(Dir, [<<"Circles">>, <<"Discs">>],
                fun(_) ->
                    ?assertEqual([<<"diameter">>, <<"hole">>],
                                 Texts(ern_shell:slot(<<"Discs.Round(">>))),
                    ?assertEqual([<<"radius">>], Texts(ern_shell:slot(<<"Circles.Round(">>))),
                    ?assertEqual([<<"diameter">>, <<"hole">>],
                                 Texts(ern_shell:slot(<<"Discs.Round(hole = true, ">>))),
                    ?assertEqual([<<"diameter">>, <<"hole">>],
                                 Texts(ern_shell:slot(<<"match s { Discs.Round(">>))),
                    ?assertEqual([<<"radius">>],
                                 Texts(ern_shell:slot(<<"match s { Circles.Round(">>))),
                    %% report §5.6, §5.10: a pun's name is a field's, after
                    %% its `=` and after a pun; written after the code
                    ?assertEqual([<<"diameter">>, <<"hole">>],
                                 Texts(ern_shell:slot(<<"Discs.Round(=">>))),
                    ?assertEqual([<<"diameter">>, <<"hole">>],
                                 Texts(ern_shell:slot(<<"Discs.Round(=hole, ">>))),
                    ?assertEqual([<<"radius">>],
                                 Texts(ern_shell:slot(<<"match s { Circles.Round(=">>))),
                    %% an unqualified `Round` is neither module's, and has
                    %% no fields
                    ?assertEqual('Expression', ern_shell:slot(<<"Round(">>))
                end).

%% report §11.2, §5.6: after the `.` of a path in a record update, the
%% fields offered are those of the type the path has reached, and none of a
%% type the path may not reach: an abstract type outside its module, and a
%% private type of another module, which a path reaches through a field
%% whose type is a variable, and so offers none of. A regression test: the
%% abstract type's fields were offered
path_fields_reached() ->
    Dir = ern_helpers:tmp("ern_path_fields_"),
    ok = file:write_file(filename:join(Dir, "lib.ern"),
                         "export abstract type Seed = Seed(value : Int)\n"
                         "export type Stats = Stats(hits : Int)\n"
                         "export type Holder = Holder(seed : Seed, stats : Stats)\n"
                         "export type Box(a) = Box(inner : a)\n"),
    with_loaded(Dir, [<<"Lib">>],
                fun(_) ->
                    ?assertMatch({'Fields', [{'Name', <<"hits">>, _, _}]},
                                 ern_shell:slot(<<"Lib.Holder(..h, stats.">>)),
                    ?assertEqual({'Fields', []}, ern_shell:slot(<<"Lib.Holder(..h, seed.">>)),
                    ?assertEqual({'Fields', []}, ern_shell:slot(<<"Lib.Box(..b, inner.">>))
                end).

%% report §11.2, §3.9: `:browse` prints a type whose parameter is no value
%% position as the checker does, so a variable found only there is an
%% effect variable. A regression test: the shell printed under the
%% prelude's state alone, which knows no module's types, and the printer
%% named a variable `e` only after `receiving`, so it was `a`
browse_effect_parameter() ->
    Dir = ern_helpers:tmp("ern_hooks_"),
    ok = file:write_file(filename:join(Dir, "hooks.ern"),
                         "export type H(e) = H(f : (Int) -> Unit receiving e)\n"
                         "export fn drop(h) = { let H(f = _) = h; Unit }\n"),
    with_loaded(Dir, [<<"Hooks">>],
                fun(Session) ->
                    {'Right', Lines} = ern_shell:browse(Session, <<"Hooks">>),
                    %% report §11.5: the type as the session writes it
                    ?assert(lists:member(<<"Hooks.drop(h : Hooks.H(e)) : Unit">>, Lines),
                            Lines)
                end).

%% report §11.2, §4.2: what a command is given that is not a name is
%% refused as one, and the refusal names what was given; a name longer
%% than any the host can hold among them. A regression test: `:load .`
%% was refused as ` is not a module name`, naming nothing, and a long name
%% raised the host's limit on a name out of the front end
not_a_name() ->
    Long = list_to_binary(lists:duplicate(300, $a)),
    with_loaded(ern_helpers:tmp("ern_not_a_name_"), [],
                fun(Session) ->
                    ?assertMatch({'Left', <<". is not a module name", _/binary>>},
                                 ern_shell:load(Session, <<".">>, 'Interrupted')),
                    ?assertMatch({'Left', <<". is not a module name", _/binary>>},
                                 ern_shell:browse(Session, <<".">>)),
                    ?assertMatch({'Left', _},
                                 ern_shell:load(Session, <<"A", Long/binary>>, 'Interrupted')),
                    ?assertMatch({'Left', _}, ern_shell:browse(Session, <<"A", Long/binary>>)),
                    ?assertMatch({'Left', _}, ern_shell:forget(Session, Long)),
                    ?assertMatch({'Left', _}, ern_shell:doc(Session, Long)),
                    ?assertMatch({'Left', _}, ern_shell:doc(Session, <<".">>)),
                    ?assertEqual('None', ern_shell:documentation(<<".">>)),
                    ?assertEqual('None', ern_shell:documentation(Long)),
                    ?assertEqual('None', ern_shell:documentation(<<"List.", Long/binary>>))
                end).

%% report §4.2, §11.2: `:load WordCount` finds `word_count.ern` under the
%% source root, a name that is not words beginning with a capital is
%% refused, and completion names the segment from the file
load_words_segment() ->
    Dir = ern_helpers:tmp("ern_words_"),
    ok = file:write_file(filename:join(Dir, "word_count.ern"), "export fn size() : Int = 2\n"),
    with_loaded(Dir, [<<"WordCount">>],
                fun(Session) ->
                    ?assertMatch({'Left', <<"Word_Count is not a module name", _/binary>>},
                                 ern_shell:load(Session, <<"Word_Count">>, 'Interrupted')),
                    ?assertMatch({'Left', <<"wordCount is not a module name", _/binary>>},
                                 ern_shell:load(Session, <<"wordCount">>, 'Interrupted')),
                    ?assertEqual({'Some', <<"WordCount">>}, ern_shell:segment(<<"word_count">>))
                end).

%% report §11.2: `:load` given a module's file by its name or its path
%% under the source root, with `.ern` or without, or the module's name with
%% `.ern`, is refused with the help of the `:load` that loads it, a `.` in
%% the path naming the directory it stands in; given a file's name where no
%% source stands, a path through `..`, or text of neither form, it is
%% refused without one. A regression test for the `.`: `./counter.ern` had
%% no help
load_module_file() ->
    Dir = ern_helpers:tmp("ern_load_file_"),
    ok = file:write_file(filename:join(Dir, "counter.ern"), "export fn one() : Int = 1\n"),
    ok = filelib:ensure_path(filename:join(Dir, "net")),
    ok = file:write_file(filename:join(Dir, "net/http_client.ern"), "export fn two() : Int = 2\n"),
    Refusal = fun(Given) ->
                      <<Given/binary, " is not a module name: each segment of one is words"
                        " beginning with a capital letter, as in Http.Parser or OrderedSet">>
              end,
    Counter = <<"; `:load Counter` loads counter.ern">>,
    HttpClient = <<"; `:load Net.HttpClient` loads net/http_client.ern">>,
    with_loaded(Dir, [],
                fun(Session) ->
                    [?assertEqual({'Left', <<(Refusal(Given))/binary, Help/binary>>},
                                  ern_shell:load(Session, Given, 'Interrupted'))
                     || {Given, Help} <- [{<<"counter">>, Counter},
                                          {<<"counter.ern">>, Counter},
                                          {<<"Counter.ern">>, Counter},
                                          {<<"net/http_client.ern">>, HttpClient},
                                          {<<"net/http_client">>, HttpClient},
                                          {<<"Net.HttpClient.ern">>, HttpClient},
                                          {<<"gauge.ern">>, <<>>},
                                          {<<"Gauge.ern">>, <<>>},
                                          {<<"./counter.ern">>, Counter},
                                          {<<"./counter">>, Counter},
                                          {<<"net/./http_client.ern">>, HttpClient},
                                          {<<"../counter.ern">>, <<>>},
                                          {<<"net/../counter.ern">>, <<>>},
                                          {<<"./.ern">>, <<>>},
                                          {<<"net.http_client">>, <<>>}]]
                end).

%% Report §11.2: Work given a session begun with the modules of Dir loaded
%% by `:load`, one after the other, kept where completion reads it, run as
%% a plain shell runs its session, in a launch of the runtime's, beside a
%% local half that reads the source root on this node, as the shell's does
%% (src/shell/ernest/shell.ern's `localHalf`); the front end's state goes
%% with it, so that a test leaves none behind for the next.
with_loaded(Dir, Modules, Work) ->
    ern_shell:loaded(#loaded{source_root = Dir}),
    Self = self(),
    Main = fun() ->
               Local = ern_rt:spawn(fun local_files/0, <<"local half">>),
               {ok, Cwd} = file:get_cwd(),
               Started = ern_shell:start(Local, Local, {'Path', ern_shell:given_source_root()},
                                         {'Path', list_to_binary(Cwd)}, false, erlang:self()),
               Session = lists:foldl(fun(Module, Session) ->
                                         {'Right', {Session1, _}} =
                                             ern_shell:load(Session, Module, 'Interrupted'),
                                         Session1
                                     end, Started, Modules),
               Worked = try Work(Session) of
                            _ -> ok
                        catch
                            Class:Reason:Stack -> {failed, Class, Reason, Stack}
                        end,
               Self ! {worked, Worked}
           end,
    try
        ok = ern_rt:run_main(Main, <<"main">>, #{stdout => fun(_) -> ok end})
    after
        persistent_term:erase({ern_shell, loaded})
    end,
    receive
        {worked, {failed, Class, Reason, Stack}} -> erlang:raise(Class, Reason, Stack);
        {worked, ok} -> ok
    end.

%% The local half's answers for the files of the source root, as
%% `Fs.read` and `Fs.stat` give them on this node.
local_files() ->
    receive
        {'Read', {'Path', Path}, Reply} ->
            ern_rt:answer(Reply, case file:read_file(Path) of
                                     {ok, Bytes} -> {'Right', Bytes};
                                     {error, _} -> {'Left', 'NotFound'}
                                 end);
        {'Stat', {'Path', Path}, Reply} ->
            ern_rt:answer(Reply, case file:read_file_info(Path, [{time, posix}]) of
                                     {ok, #file_info{type = regular, mtime = Modified}} ->
                                         {'Right', {'Entry', {'Path', Path}, Modified * 1000, 0,
                                                    'File', 0, 0}};
                                     {ok, _} ->
                                         {'Right', {'Entry', {'Path', Path}, 0, 0, 'Directory',
                                                    0, 0}};
                                     {error, _} ->
                                         {'Left', 'NotFound'}
                                 end)
    end,
    local_files().

%% report §11.2: on a terminal the shell reads keys, paints what is typed,
%% takes Backspace and C-d, and reads the interrupt as a key, which kills a
%% running input and leaves the session standing
terminal_test_() ->
    ern_harness:counted_test({waits, 7}, fun terminal/0).

terminal() ->
    %% it says when it is running, so the interrupt is sent then and not
    %% on a guess at how long the checking took; the text is joined as it
    %% runs, so that the input's echo is not it
    Long = "{ Io.println(\"run\" <> \"ning\"); List.foldLeft(List.range(1, 200000000), 0,"
           " fn(a, b) = a + b) }",
    %% every step waits for what the screen shows, so that a shell slower
    %% under load is waited for rather than raced
    Screen = pty(alone("../bin/ern shell"),
                 [{expect, "> "},
                  {send, hex("1 + 5")},
                  {expect, "1 + 5"},
                  {send, hex([127]) ++ hex("2\r")},     % Backspace, then 2, Enter
                  {expect, "3 : Int"},
                  {send, hex(Long ++ "\r")},
                  {expect, "running"},
                  {send, "03"},                         % the interrupt
                  {expect, "Killed"},
                  {send, hex("1 + 1\r")},
                  {expect, "2 : Int"},
                  {send, "04"}]),
    has(Screen, <<"3 : Int">>),
    %% the interrupt reached the shell as a key: the session was not ended,
    %% answered the next input, and ended at `C-d` with status 0, which
    %% raw/4 asserts
    has(Screen, <<"Killed">>),
    has(Screen, <<"2 : Int">>),
    %% report §11.2: the input ran and did not wait, so its line names no
    %% wait
    lacks(Screen, <<"Killed,">>).

%% report §11.2, §12.4: an input the interrupt ends answers `Killed`, and
%% where its process waited, its waiting frame, and where it waited in a
%% call, `on` and the callee's spawn site, as a deadlock's line writes
%% them, a frame where the stack shows one: a call in tail position leaves
%% its caller's frame off the stack. Each input says when it is about to
%% wait, and the interrupt is sent then. A regression test: the interrupt
%% answered `Killed` alone
interrupt_names_the_wait_test_() ->
    ern_harness:counted_test({waits, 9}, fun interrupt_names_the_wait/0).

interrupt_names_the_wait() ->
    Dir = ern_helpers:tmp("ern_stuck_"),
    stuck_module(Dir),
    Screen = pty(alone("../bin/ern shell --source-root " ++ Dir),
                 [{expect, "> "},
                  {send, hex(":load Stuck\r")},
                  {expect, "compiled from"},
                  {send, hex("Stuck.wait()\r")},
                  {expect, "waiting"},
                  {send, "03"},
                  {expect, "Killed, waiting in Stuck.wait:27"},
                  {send, hex("Stuck.ask(Stuck.start())\r")},
                  {expect, "asking"},
                  {send, "03"},
                  {expect, "Killed, waiting in Stuck.ask:15 on Stuck.start:6"},
                  {send, hex("Stuck.askLast(Stuck.start())\r")},
                  {expect, "asking last"},
                  {send, "03"},
                  {expect, "Killed, waiting on Stuck.start:6"},
                  {send, "04"}]),
    %% a `receive` names no callee
    lacks(Screen, <<"Stuck.wait:27 on">>).

%% A module whose functions wait for ever, each saying first that it is
%% about to: `wait` in a `receive` on line 27, and `ask` in a call on line
%% 15 of the server `start` spawns on line 6, and `askLast` in the same
%% call in tail position (report §12.4).
stuck_module(Dir) ->
    ok = file:write_file(filename:join(Dir, "stuck.ern"),
                         ["//! A server that never answers, and a wait for nothing.\n",
                          "\n",
                          "export type Msg = Ask(Reply(Int)) | Other\n",
                          "\n",
                          "export fn start() : Address(Msg) =\n",
                          "    spawn(serve)\n",
                          "\n",
                          "fn serve() : Unit receiving Msg =\n",
                          "    receive {\n",
                          "        Other -> serve()\n",
                          "    }\n",
                          "\n",
                          "export fn ask(server : Address(Msg)) : Int = {\n",
                          "    Io.println(\"asking\");\n",
                          "    let answer = Address.callForever(server, Ask);\n",
                          "    Io.println(\"answered\");\n",
                          "    answer\n",
                          "}\n",
                          "\n",
                          "export fn askLast(server : Address(Msg)) : Int = {\n",
                          "    Io.println(\"asking last\");\n",
                          "    Address.callForever(server, Ask)\n",
                          "}\n",
                          "\n",
                          "export fn wait() : Unit receiving Msg = {\n",
                          "    Io.println(\"waiting\");\n",
                          "    receive {\n",
                          "        Other -> Unit\n",
                          "    }\n",
                          "}\n"]).

%% report §11.2: `C-d` on an empty input, entered while an input runs,
%% waits as an input typed meanwhile does: the input runs to its end, and
%% then the session ends. A regression test: `C-d` ended the reader, whose
%% end killed the input. The input waits for `cat` to read a named pipe to
%% its end, which the test opens once `C-d` is sent, and each text the test
%% waits for is joined at run time, so that the input's echo is not it
end_of_input_waits_test_() ->
    ern_harness:counted_test({waits, 4}, fun end_of_input_waits/0).

end_of_input_waits() ->
    Pipe = scratch_name("ern_ending_"),
    [] = os:cmd("mkfifo " ++ Pipe),
    Input = "{ Io.println(\"run\" <> \"ning\"); let _ = Os.run(Os.command(\"cat\", [\""
            ++ Pipe ++ "\"]), " ++ ern_harness:wait_ms_text()
            ++ "); Io.println(\"fin\" <> \"ished\") }\r",
    Screen = pty(alone("../bin/ern shell"),
                 [{expect, "> "},
                  {send, hex(Input)},
                  {expect, "running"},
                  {send, "04"},
                  {put, Pipe},
                  {expect, "finished"}]),
    lacks(Screen, <<"Killed">>).

%% report §11.2, §6.4: `C-c` abandons the line, whose end the reader
%% draws, its prompt staying for the line typed next, so two held in one
%% read leave two prompts, each on a row of its own, and the reader takes
%% the next input after them. A regression test: the reader drew the
%% line's end and the session the prompt, and two drew `> > `
interrupts_in_one_read_test_() ->
    ern_harness:counted_test({waits, 6}, fun interrupts_in_one_read/0).

interrupts_in_one_read() ->
    Screen = screen(alone("../bin/ern shell"),
                    [{expect, "> "},
                     {send, hex("1")},
                     {expect, "1"},
                     {send, "0303"},
                     {expect, "> "},
                     {expect, "> "},
                     {send, hex("2 + 2\r")},
                     {expect, "4 : Int"},
                     {send, "04"}],
                    {24, 80}),
    Lines = binary:split(Screen, <<"\n">>, [global]),
    lacks(Screen, <<"> >">>),
    ?assert(lists:member(<<"> 1">>, Lines)),
    ?assert(lists:member(<<"> 2 + 2">>, Lines)).

%% report §11.2 *Loading and reloading*: the interrupt kills the evaluator
%% that runs in a `:load`, which answers with the binding's site and `was
%% killed`, loads nothing, and leaves the session standing. The binding
%% says when it waits, and the interrupt is sent then. Written with the
%% code: before it the session took no key while a load ran, and the
%% binding held the shell for ever
load_interrupted_test_() ->
    ern_harness:counted_test({waits, 5}, fun load_interrupted/0).

load_interrupted() ->
    Dir = ern_helpers:tmp("ern_load_interrupted_"),
    hang_module(Dir, "hang.ern"),
    Screen = screen(alone("../bin/ern shell --source-root " ++ Dir),
                    [{expect, "> "},
                     {send, hex(":load Hang\r")},
                     {expect, "waiting"},
                     {send, "03"},
                     {expect, "Hang.waited:1 was killed; nothing was loaded"},
                     {send, hex("1 + 1\r")},
                     {expect, "2 : Int"},
                     {send, "04"}],
                    {24, 80}),
    ?assertMatch({[<<"> :load Hang">>, <<"waiting">>,
                   <<"Hang.waited:1 was killed; nothing was loaded">>, <<"> 1 + 1">>,
                   <<"2 : Int">> | _], _},
                 {lists:dropwhile(fun(Row) -> Row =/= <<"> :load Hang">> end, rows(Screen)),
                  Screen}).

%% report §11.2 *Loading and reloading*, §6.9: one interrupt ends the whole
%% `:load`: in a load of three modules, dependencies first, it kills the
%% second's evaluator, the process the first's binding spawned is killed
%% and named, and the third's evaluator never starts. Written with the
%% code, as load_interrupted_test_ is
load_interrupted_in_its_second_module_test_() ->
    ern_harness:counted_test({waits, 5}, fun load_interrupted_in_its_second_module/0).

load_interrupted_in_its_second_module() ->
    Dir = ern_helpers:tmp("ern_load_second_"),
    ok = file:write_file(filename:join(Dir, "base.ern"),
                         "export let worker : Address(Int) = spawn(fn() : Unit receiving Int =\n"
                         "    receive { _ -> Unit })\n"),
    %% the binding the interrupt ends sleeps an hour, a wait timed so that it
    %% is no deadlock, which nothing but the interrupt is meant to end
    ok = file:write_file(filename:join(Dir, "mid.ern"),
                         "export let waited : Unit = {\n"
                         "    let _ = Base.worker;\n"
                         "    Io.println(\"waiting\");\n"
                         "    Clock.sleep(3600000)\n"
                         "}\n"),
    ok = file:write_file(filename:join(Dir, "top.ern"),
                         "export let ran : Unit = {\n"
                         "    Io.println(\"top ran\");\n"
                         "    Mid.waited\n"
                         "}\n"),
    Screen = pty(alone("../bin/ern shell --source-root " ++ Dir),
                 [{expect, "> "},
                  {send, hex(":load Top\r")},
                  {expect, "waiting"},
                  {send, "03"},
                  {expect, "Mid.waited:1 was killed; nothing was loaded, and the process spawned"
                           " at Base.worker:1 was killed"},
                  {send, hex(":processes\r")},
                  {expect, "no process of the session's is running"},
                  {send, "04"}]),
    lacks(Screen, <<"top ran">>).

%% report §11.2 *Loading and reloading*: an interrupt that comes before the
%% first evaluator starts, here sent with the line and so taken while the
%% load compiles, kills that evaluator as it starts, and the answer names
%% its first binding's site, every time: the evaluator says it begins its
%% first binding, the site written first, and only then is the interrupt
%% taken (ern_rt:evaluate/3). Written with the code, as
%% load_interrupted_test_ is
load_interrupted_while_it_compiles_test_() ->
    ern_harness:counted_test({waits, 5}, fun load_interrupted_while_it_compiles/0).

load_interrupted_while_it_compiles() ->
    Dir = ern_helpers:tmp("ern_load_compiling_"),
    %% the binding the interrupt ends sleeps an hour, a wait timed so that it
    %% is no deadlock, which nothing but the interrupt is meant to end
    ok = file:write_file(filename:join(Dir, "late.ern"),
                         "export let limit : Int = 3\n"
                         "\n"
                         "export let first : Int = List.size(List.range(1, limit))\n"
                         "\n"
                         "export let waited : Unit = Clock.sleep(3600000)\n"),
    Screen = screen(alone("../bin/ern shell --source-root " ++ Dir),
                    [{expect, "> "},
                     {send, hex(":load Late\r") ++ "03"},
                     {expect, "Late.first:3 was killed; nothing was loaded"},
                     {expect, "> "},
                     {send, hex("1 + 1\r")},
                     {expect, "2 : Int"},
                     {send, "04"}],
                    {24, 80}),
    %% the interrupt that killed is dropped with the command: it draws no
    %% prompt of its own
    ?assertMatch({[<<"> :load Late">>, <<"Late.first:3 was killed; nothing was loaded">>,
                   <<"> 1 + 1">> | _], _},
                 {lists:dropwhile(fun(Row) -> Row =/= <<"> :load Late">> end, rows(Screen)),
                  Screen}).

%% report §11.2 *Loading and reloading*: a `:load` that evaluates no
%% binding, of a module of functions alone and of one whose bindings are
%% all constants (§4.6), is not ended by an interrupt that comes while it
%% runs, sent with the line: the modules are loaded, and the interrupt is
%% dropped, drawing no prompt of its own. Written with the code: before it
%% the interrupt waited for the prompt, and drew one there
load_without_a_binding_test_() ->
    ern_harness:counted_test({waits, 4}, fun load_without_a_binding/0).

load_without_a_binding() ->
    Dir = ern_helpers:tmp("ern_load_unevaluated_"),
    ok = file:write_file(filename:join(Dir, "consts.ern"), "export let limit : Int = 5\n"),
    ok = file:write_file(filename:join(Dir, "plain.ern"),
                         "export fn twice() : Int =\n    Consts.limit * 2\n"),
    Screen = screen(alone("../bin/ern shell --source-root " ++ Dir),
                    [{expect, "> "},
                     {send, hex(":load Plain\r") ++ "03"},
                     {expect, "Plain, compiled"},
                     {send, hex("Plain.twice()\r")},
                     {expect, "10 : Int"},
                     {send, "04"}],
                    {24, 80}),
    %% between the command and the next input, the load's lines alone, a
    %% module's each
    [<<"> :load Plain">> | Rows] =
        lists:dropwhile(fun(Row) -> Row =/= <<"> :load Plain">> end, rows(Screen)),
    Answer = lists:takewhile(fun(Row) -> Row =/= <<"> Plain.twice()">> end, Rows),
    ?assertEqual({[], Screen},
                 {[Row || Row <- Answer, binary:match(Row, <<", compiled from ">>) =:= nomatch],
                  Screen}).

%% report §11.2 *Loading and reloading*, §6.9, Appendix G.7: a `:reload`
%% whose new version's binding the interrupt kills says so by its site and
%% `was killed`, and the bindings before it keep their new values, the
%% killed one being without one; the process an earlier binding of the same
%% version spawned runs on, as §6.9 says of any process, and the one a
%% binding started with `Proxy.start` ends with the evaluator that started
%% it, as G.7 says, as it does where the binding faults. Written with the
%% code, as load_interrupted_test_ is
reload_interrupted_test_() ->
    ern_harness:counted_test({waits, 10}, fun reload_interrupted/0).

reload_interrupted() ->
    Dir = ern_helpers:tmp("ern_reload_interrupted_"),
    ok = file:write_file(filename:join(Dir, "r.ern"), "export let ready : Int = 1\n"),
    %% the binding the interrupt ends sleeps an hour, a wait timed so that it
    %% is no deadlock, which nothing but the interrupt is meant to end
    Second = "export let ready : Int = 2\n"
             "export let worker : Address(Int) = spawn(fn() : Unit receiving Int =\n"
             "    receive { _ -> Unit })\n"
             "export let proxy : Address(Int) = Proxy.start(Peer.service(\"r\"), 100)\n"
             "export let waited : Unit = {\n"
             "    Io.println(\"waiting\");\n"
             "    Clock.sleep(3600000)\n"
             "}\n",
    Write = lists:flatten(string:replace(lists:flatten(write_source(Dir, "r.ern", Second)),
                                         "\n", "\r", trailing)),
    Screen = pty(alone("../bin/ern shell --source-root " ++ Dir),
                 [{expect, "> "},
                  {send, hex(":load R\r")},
                  {expect, "R, compiled"},
                  {send, hex(Write)},
                  {expect, "Right(Unit)"},
                  {send, hex(":reload\r")},
                  {expect, "waiting"},
                  {send, "03"},
                  {expect, "R$2.waited:5 was killed; it and the bindings after it whose hash"
                           " changed, or which are new, are without a value, but one compiled to"
                           " its value has it, and the rest keep the values of the previous"
                           " version"},
                  %% the proxy has ended once its end is told
                  {send, hex("{ monitor(Process.fromAddress(R.proxy), fn(_) = Unit); receive { _ ->"
                             " Io.println(\"the proxy \" <> \"ended\") } }\r")},
                  {expect, "the proxy ended"},
                  {send, hex(":processes\r")},
                  {expect, "R$2.worker:2"},
                  {send, hex("R.ready\r")},
                  {expect, "2 : Int"},
                  {send, hex("R.waited\r")},
                  {expect, "the binding has no value"},
                  {send, "04"}]),
    lacks(Screen, <<"Proxy.start:">>).

%% report §11.2 *Loading and reloading*: where the interrupt kills the
%% evaluator of a module a `:reload` loads for the first time, nothing is
%% reloaded, and the module that came to use it keeps its previous
%% version. Written with the code, as load_interrupted_test_ is
reload_interrupted_in_a_new_module_test_() ->
    ern_harness:counted_test({waits, 7}, fun reload_interrupted_in_a_new_module/0).

reload_interrupted_in_a_new_module() ->
    Dir = ern_helpers:tmp("ern_reload_fresh_"),
    ok = file:write_file(filename:join(Dir, "top.ern"), "export let y : Int = 1\n"),
    hang_module(Dir, "fresh.ern"),
    Write = lists:flatten(string:replace(
                            lists:flatten(write_source(Dir, "top.ern",
                                                       "export let y : Unit = Fresh.waited\n")),
                            "\n", "\r", trailing)),
    pty(alone("../bin/ern shell --source-root " ++ Dir),
        [{expect, "> "},
         {send, hex(":load Top\r")},
         {expect, "Top, compiled"},
         {send, hex(Write)},
         {expect, "Right(Unit)"},
         {send, hex(":reload\r")},
         {expect, "waiting"},
         {send, "03"},
         {expect, "Fresh.waited:1 was killed; nothing was reloaded"},
         {send, hex("Top.y\r")},
         {expect, "1 : Int"},
         {send, "04"}]).

%% report §11.2 *Startup and history*, *Loading and reloading*: the
%% interrupt ends a startup file's running `:load` as it ends a typed one,
%% and the refusal is named by the file and the line, as a startup input's
%% failure is; the next startup input runs, and is not ended. Written with
%% the code: before it the load held the shell's start for ever
startup_load_interrupted_test_() ->
    ern_harness:counted_test({waits, 5}, fun startup_load_interrupted/0).

startup_load_interrupted() ->
    Home = fresh_home(),
    Dir = ern_helpers:tmp("ern_startup_load_"),
    hang_module(Dir, "hang.ern"),
    startup_file(filename:join([Home, ".ernest", "startup"]),
                 ":load Hang\nIo.println(\"after \" <> \"the load\")\n"),
    Screen = pty("HOME=" ++ Home ++ " ../bin/ern shell --source-root " ++ Dir,
                 [{expect, "waiting"},
                  {send, "03"},
                  {expect, ".ernest/startup:1: Hang.waited:1 was killed; nothing was loaded"},
                  {expect, "after the load"},
                  {send, hex("1 + 1\r")},
                  {expect, "2 : Int"},
                  {send, "04"}]),
    lacks(Screen, <<"Killed">>).

%% report §11.2 *Inputs*, *Loading and reloading*: an input entered while a
%% `:load` runs waits, and runs after the load's answer, which the
%% interrupt gave; the interrupt ends no input after it, here one that
%% waits for `cat` to read a named pipe to its end, which the test opens
%% once the answer is in. A line being typed when the interrupt comes is
%% abandoned and stays on its row, as at an input's interrupt, and is not
%% run. Written with the code, as load_interrupted_test_ is
input_typed_while_a_load_runs_test_() ->
    ern_harness:counted_test({waits, 6}, fun input_typed_while_a_load_runs/0).

input_typed_while_a_load_runs() ->
    Dir = ern_helpers:tmp("ern_load_typed_"),
    hang_module(Dir, "hang.ern"),
    Pipe = scratch_name("ern_typed_"),
    [] = os:cmd("mkfifo " ++ Pipe),
    Input = "{ let _ = Os.run(Os.command(\"cat\", [\"" ++ Pipe ++ "\"]), "
            ++ ern_harness:wait_ms_text() ++ "); Io.println(\"fin\" <> \"ished\") }",
    Screen = screen(alone("../bin/ern shell --source-root " ++ Dir),
                    [{expect, "> "},
                     {send, hex(":load Hang\r")},
                     {expect, "waiting"},
                     {send, hex(Input ++ "\r")},
                     {send, hex("2 + 2")},
                     {expect, "2 + 2"},
                     {send, "03"},
                     {expect, "Hang.waited:1 was killed; nothing was loaded"},
                     {put, Pipe},
                     {expect, "finished"},
                     {send, "04"}],
                    {24, 80}),
    lacks(Screen, <<"Killed">>),
    lacks(Screen, <<"4 : Int">>),
    ?assertMatch({[<<"waiting">>, _, <<"2 + 2">>,
                   <<"Hang.waited:1 was killed; nothing was loaded">>, <<"finished">> | _], _},
                 {lists:dropwhile(fun(Row) -> Row =/= <<"waiting">> end, rows(Screen)), Screen}).

%% report §11.2 *Loading and reloading*: two interrupts in one read while a
%% `:load` runs end it once, and the second is dropped with the command,
%% reaching neither the prompt nor the next input: the answer is followed
%% by one prompt, where the next input is typed. Written with the code, as
%% load_interrupted_test_ is
two_interrupts_while_a_load_runs_test_() ->
    ern_harness:counted_test({waits, 5}, fun two_interrupts_while_a_load_runs/0).

two_interrupts_while_a_load_runs() ->
    Dir = ern_helpers:tmp("ern_load_twice_"),
    hang_module(Dir, "hang.ern"),
    Screen = screen(alone("../bin/ern shell --source-root " ++ Dir),
                    [{expect, "> "},
                     {send, hex(":load Hang\r")},
                     {expect, "waiting"},
                     {send, "0303"},
                     {expect, "Hang.waited:1 was killed; nothing was loaded"},
                     {send, hex("1 + 1\r")},
                     {expect, "2 : Int"},
                     {send, "04"}],
                    {24, 80}),
    ?assertMatch({[<<"waiting">>, <<"Hang.waited:1 was killed; nothing was loaded">>,
                   <<"> 1 + 1">>, <<"2 : Int">> | _], _},
                 {lists:dropwhile(fun(Row) -> Row =/= <<"waiting">> end, rows(Screen)), Screen}).

%% report §11.2 *Editing*, *Loading and reloading*, *Startup and history*:
%% `C-c` abandons the line being typed, which stays on its row as it was
%% typed, and the keys typed after it, here in the same read, are the next
%% input's, standing on the prompt, where `Enter` runs them: at the prompt,
%% and while a `:load` runs, whose answer the prompt follows. The interrupt
%% ends the binding that holds the load. Written before the mend: the
%% session drew the abandoned line's end once it took the interrupt, after
%% the reader had drawn the keys typed after it, so the abandoned row showed
%% those keys and the prompt stood empty over an editor that held them
typed_after_an_interrupt_test_() ->
    ern_harness:counted_test({waits, 10}, fun typed_after_an_interrupt/0).

typed_after_an_interrupt() ->
    Dir = ern_helpers:tmp("ern_typed_after_"),
    hang_module(Dir, "hang.ern"),
    Screen = screen(alone("../bin/ern shell --source-root " ++ Dir),
                    [{expect, "> "},
                     {send, hex("1")},
                     {expect, "1"},
                     {send, "03" ++ hex("3 + 3")},
                     {expect, "3 + 3"},
                     {send, hex("\r")},
                     {expect, "6 : Int"},
                     {send, hex(":load Hang\r")},
                     {expect, "waiting"},
                     {send, hex("1 + 1")},
                     {expect, "1 + 1"},
                     {send, "03" ++ hex("2 + 2")},
                     {expect, "Hang.waited:1 was killed; nothing was loaded"},
                     {expect, "> "},
                     {send, hex("\r")},
                     {expect, "4 : Int"},
                     {send, "04"}],
                    {24, 80}),
    ?assertMatch({[<<"> 1">>, <<"> 3 + 3">>, <<"6 : Int">>, <<"> :load Hang">>, <<"waiting">>,
                   <<"1 + 1">>, <<"Hang.waited:1 was killed; nothing was loaded">>,
                   <<"> 2 + 2">>, <<"4 : Int">> | _], _},
                 {lists:dropwhile(fun(Row) -> Row =/= <<"> 1">> end, rows(Screen)), Screen}).

%% A module in Dir's File whose one binding waits for an hour, saying first
%% that it does, `waited` on line 1, its namespace the file's name: a wait
%% timed so that it is no deadlock, which an interrupt ends.
hang_module(Dir, File) ->
    ok = file:write_file(filename:join(Dir, File),
                         "export let waited : Unit = {\n"
                         "    Io.println(\"waiting\");\n"
                         "    Clock.sleep(3600000)\n"
                         "}\n").

%% The rows of a screen, each as screen/3 gives it.
rows(Screen) ->
    binary:split(Screen, <<"\n">>, [global]).

%% report §11.2, §12.5: the start line names the toolchain's version text,
%% the one `VERSION` holds, with the mark of a build that is no release
%% after it, as the repository's is, and a session at a terminal without
%% `HOME`, or with one
%% that is no absolute path, says once that it keeps no history, and which
%% of the two. A regression test: the version was written into the shell
%% by hand, a missing home was passed over in silence, and then an unset
%% one was called no absolute path
no_home_test_() ->
    ern_harness:counted_test({waits, 5}, fun no_home/0).

no_home() ->
    {ok, Version} = file:read_file("../VERSION"),
    Screen = pty("env -u HOME ../bin/ern shell",
                 [{expect, "HOME is not set"},
                  {send, hex("1 + 1\r")},
                  {expect, "2 : Int"},
                  {send, "04"}]),
    has(Screen, <<"Ernest ", (string:trim(Version))/binary,
                  "-dev, session 1.">>),
    ?assertEqual(1, length(binary:matches(Screen, <<"the history is not kept">>))),
    Relative = pty("HOME=relative ../bin/ern shell",
                   [{expect, "HOME is no absolute path"},
                    {send, "04"}]),
    has(Relative, <<"the history is not kept, since HOME is no"
                    " absolute path">>).

%% report §11.2: a session started under the run's own home, as
%% test/run.mk's AREA_RUN gives every area and the roots' unit tests, runs
%% that home's startup file, fixtures/session/startup, which prints its line
%% and ends the session before its first input. The run's home is the guard
%% against a test that names no home, and this is the one test besides
%% no_home that names none. Written with the guard, and red without it. It
%% does not cover a session that ends before its startup files run, which
%% the guard lets through
inherited_home_test_() ->
    ern_harness:counted_test({waits, 1}, fun inherited_home/0).

inherited_home() ->
    {ok, Startup} = file:read_file("fixtures/session/startup"),
    {match, [Line]} = re:run(Startup, "^Io\\.println\\(\"(.*)\"\\)$",
                             [multiline, {capture, all_but_first, binary}]),
    {0, Output} = fed("../bin/ern shell", "1\n"),
    has(Output, Line),
    lacks(Output, <<"1 : Int">>).

%% A terminal session with a home of its own, so that a test neither
%% reads nor writes the person's startup files or history (report §11.2).
alone(Command) ->
    "HOME=" ++ fresh_home() ++ " " ++ Command.

%% A home of its own, which holds no history but the session's.
fresh_home() ->
    ern_helpers:tmp("ern_home_").

%% The shell in line mode (report §11.2), started with the options Options
%% and the home Home, given the inputs Inputs: its status and what it
%% wrote. Options is empty or begins with a space. The two-argument form
%% gives a home of its own, as alone/1 does, and the one-argument form no
%% option.
line_session(Inputs) ->
    line_session("", Inputs).

line_session(Options, Inputs) ->
    line_session(fresh_home(), Options, Inputs).

line_session(Home, Options, Inputs) ->
    fed("HOME=" ++ Home ++ " ../bin/ern shell" ++ Options, Inputs).

%% line_session/2 started in the working directory Dir, which the session
%% names each file from (report §11.2, §11.5).
line_session_in(Dir, Options, Inputs) ->
    fed("cd " ++ Dir ++ " && " ++ alone(filename:absname("../bin/ern") ++ " shell" ++ Options),
        Inputs).

%% Command run with the inputs Inputs on its standard input, from a file
%% of its own: its status and what it wrote.
fed(Command, Inputs) ->
    InputFile = scratch_file("ern_session_"),
    ok = file:write_file(InputFile, Inputs),
    ern_pty:sh(Command ++ " < " ++ InputFile).

%% The shell started with the source root Dir and a `--load-path` for each
%% root of LoadPath, in its order, given the inputs Inputs: its status and
%% what it wrote. The two-argument form gives no load path.
source_root_session(Dir, Inputs) ->
    source_root_session(Dir, [], Inputs).

source_root_session(Dir, LoadPath, Inputs) ->
    Options = lists:append([" --load-path " ++ Root || Root <- LoadPath]),
    line_session(" --source-root " ++ Dir ++ Options, Inputs).

%% A startup file the shell runs (report §11.2), its directory made where
%% it is not there.
startup_file(File, Text) ->
    ok = filelib:ensure_path(filename:dirname(File)),
    ok = file:write_file(File, Text),
    %% its owner's alone to write, whatever the umask, as a configuration
    %% directory's must be to run (report §11.2)
    ok = file:change_mode(File, 8#644).

hex(Text) ->
    lists:flatten([io_lib:format("~2.16.0b", [Char]) || Char <- Text]).

%% What the terminal was sent, as a reader sees it: the sequences that only
%% color the text are left out. `raw/2` keeps them, for a test of the
%% color itself. The terminal is the harness's size, 24 rows and 80
%% columns, where no size is given, and a size is {Rows, Columns}, as
%% screen/3 takes it.
pty(Command, Steps) ->
    uncolored(raw(Command, Steps, [])).

pty(Command, Steps, {Rows, Columns}) ->
    uncolored(raw(Command, Steps, [{size, Rows, Columns}])).

%% The screen of Rows and Columns as a reader sees it, rather than every
%% write: a shell that paints its panes writes a line many times over.
screen(Command, Steps, {Rows, Columns}) ->
    raw(Command, Steps, [screen, {size, Rows, Columns}]).

uncolored(Bytes) ->
    re:replace(Bytes, "\e\\[[0-9;]*m", "", [global, {return, binary}]).

raw(Command, Steps) ->
    raw(Command, Steps, []).

%% Report §11.2: every terminal session ends as its test ends it, by
%% `C-d` or a command, with status 0, so a shell that no longer ends, which
%% the harness kills, fails its test.
raw(Command, Steps, Options) ->
    {Status, Data} = ern_pty:run(Command, Steps, Options),
    ?assertEqual(0, Status),
    Data.

%% Report §8.3, §11.2: a configuration directory `ern config` made, for a
%% shell started with it; it does not listen, so that the shells the tests
%% start side by side take no port each other wants.
node_dir(Dir) ->
    _ = ern_node:create(Dir, none, fun(_) -> ok end).

%% Whether Output holds Text, as binary:match/2 finds it, each process's
%% number masked (ern_helpers:unnumbered/1), and whether it lacks it: a
%% failure carries Output whole, so that a red that comes under the full
%% run's load alone is diagnosed.
has(Output, Text) ->
    case binary:match(ern_helpers:unnumbered(Output), Text) of
        nomatch -> erlang:error({not_held, Text, Output});
        _ -> ok
    end.

lacks(Output, Text) ->
    case binary:match(Output, Text) of
        nomatch -> ok;
        _ -> erlang:error({held, Text, Output})
    end.
