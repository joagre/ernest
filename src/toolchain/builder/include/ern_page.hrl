%% Report §11.4, §11.9: a page a directory's job may write, `ern doc`'s or
%% `ern install`'s, as ern_page:pages/7 lists it: its file; what makes it,
%% a function of the compiled modules by namespace; the times of what it
%% is made from of its own, its module's source and .erc, and the
%% `VERSION` a manual page's footer names; whose it is, the module's
%% namespace or `prelude`; and a manual page's `.TH` line, which holds its
%% footer, or none for a document.

-ifndef(ERN_PAGE_HRL).
-define(ERN_PAGE_HRL, true).

-record(page, {file :: file:filename(),
               make :: fun((#{[atom()] => binary()}) -> unicode:chardata()),
               modified :: [integer()],
               namespace :: [atom()] | prelude,
               title_line = none :: binary() | none}).

-endif.
