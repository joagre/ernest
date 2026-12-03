%% Io.Error for a reason of the host's (report Appendix E.1), as the
%% runtime's ern_io maps it.
-module(ern_io_tests).

-include_lib("eunit/include/eunit.hrl").

%% report Appendix E.1: a line feed in the host's description, with the
%% white space around it, is one space: a line feed with spaces on both
%% sides, two line feeds in a run, and a carriage return with a line feed;
%% a run of spaces with no line feed, and a text with none, are left as
%% they are
folded_test() ->
    ?assertEqual(<<"Bad Certificate selfsigned_peer">>,
                 ern_io:folded(<<"Bad Certificate \n selfsigned_peer">>)),
    ?assertEqual(<<"a b">>, ern_io:folded(<<"a\n\nb">>)),
    ?assertEqual(<<"a b">>, ern_io:folded(<<"a \n \t\n b">>)),
    ?assertEqual(<<"a b">>, ern_io:folded(<<"a\r\nb">>)),
    ?assertEqual(<<"a   b c">>, ern_io:folded(<<"a   b\nc">>)),
    ?assertEqual(<<"address already in use">>, ern_io:folded(<<"address already in use">>)).

%% report Appendix E.1: a description a module's format_error gives is
%% held on one line, as the helper's words of the host are
described_on_one_line_test() ->
    ?assertEqual({'Other', <<"a b">>}, ern_io:other(eweird, fun(eweird) -> "a \n b" end)),
    ?assertEqual({'Other', <<"No such device or address here">>},
                 ern_io:helper_error(<<"No such device\r\n or address here">>)).
