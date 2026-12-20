;;; ernest-mode.el --- Major mode for Ernest  -*- lexical-binding: t; -*-

;;; Commentary:

;; The mode for `.ern' files.  docs/design/emacs_mode.md designs it, and
;; says what it does.
;;
;; A buffer being edited is broken most of the time, so coloring and
;; indentation are the buffer's own work.  The toolchain is reached in
;; two places: `ernest-format-buffer' runs `ern format', and `M-x
;; compile' the compiler, whose diagnostics
;; `compilation-error-regexp-alist' takes.

;;; Installation:

;; `make install' puts this file in `share/emacs/site-lisp' under its
;; prefix, which an Emacs built for that prefix has on its `load-path'.
;; Another Emacs is given that directory, `PREFIX/share/emacs/site-lisp',
;; here for the default prefix, `/usr/local':
;;
;;     (add-to-list 'load-path "/usr/local/share/emacs/site-lisp")
;;
;; An Emacs that loads the mode from a checkout is given the checkout's
;; `editors/emacs':
;;
;;     (add-to-list 'load-path "~/src/ernest/editors/emacs")
;;
;; These two lines in your init file load the mode when a `.ern' file is
;; opened:
;;
;;     (autoload 'ernest-mode "ernest-mode" "Major mode for Ernest." t)
;;     (add-to-list 'auto-mode-alist '("\\.ern\\'" . ernest-mode))
;;
;; This line lays out each Ernest buffer as it is saved, with `ern
;; format':
;;
;;     (add-hook 'ernest-mode-hook #'ernest-format-on-save-mode)
;;
;; `ern' is looked for on `exec-path', where an Emacs started from a
;; desktop menu may not have a checkout's `bin/', nor an installation's
;; where the prefix's `bin' is not on it.  This line names it:
;;
;;     (setq ernest-format-command (expand-file-name "~/src/ernest/bin/ern"))
;;
;; The mode turns nothing on, so a tab pasted in, or a line past 100
;; characters, is shown only by what you enable.  These lines show both:
;;
;;     (add-hook 'ernest-mode-hook #'display-fill-column-indicator-mode)
;;     (add-hook 'ernest-mode-hook
;;               (lambda ()
;;                 (setq-local whitespace-style '(face tabs lines-tail)
;;                             whitespace-line-column nil)
;;                 (whitespace-mode)))
;;
;; The indicator stands at the mode's `fill-column', 100, and
;; `whitespace-line-column' nil makes `whitespace-mode' mark a line past
;; it rather than past 80.

;;; Code:

(require 'compile)

(defgroup ernest nil
  "Editing Ernest source."
  :group 'languages)

(defcustom ernest-indent-offset 4
  "Spaces per level.  The style guide says four, and no tabs."
  :type 'integer
  :group 'ernest)

(defcustom ernest-clause-offset 2
  "Spaces before a `|' that leads a clause, so the clause aligns with the first."
  :type 'integer
  :group 'ernest)

(defcustom ernest-format-command "ern"
  "The `ern' to run: a name on the variable `exec-path', or a file."
  :type 'string
  :group 'ernest)

;;; Words and operators.  These restate report §2.4 and §2.6, so
;;; `emacs_mode_mirrors_the_lexer_test' in test/ern_style_tests.erl
;;; checks them against the lexer's.

(defconst ernest-reserved-words
  '("match" "when" "receive" "after" "or" "as" "if" "then" "else" "fn" "let")
  "Ernest's reserved words, report §2.4, but `true' and `false'.
The words read by their position, `type', `export' and the rest, are
painted where they stand, by `ernest-font-lock-keywords'.")

(defconst ernest-operators
  '("->" "<-" "::" "<>" "|>" "==" "!=" "<=" ">=" "&&" "||" "..")
  "The operators font lock paints, a subset of report §2.6's.")

(defconst ernest--precedence
  '(("*" . 7) ("/" . 7) ("%" . 7) ("+" . 6) ("-" . 6) ("<>" . 6) ("::" . 5)
    ("==" . 4) ("!=" . 4) ("<" . 4) ("<=" . 4) (">" . 4) (">=" . 4)
    ("&&" . 3) ("||" . 2) ("|>" . 1))
  "How tightly each binary operator binds, higher tighter (report §2.6).
It restates the parser's table, which `emacs_mode_mirrors_the_parser_test'
in test/ern_style_tests.erl checks.")

(defconst ernest-constants
  '("true" "false")
  "The literals that read as words (report §2.5).")

(defconst ernest--userop-re "\\(?:<>\\|[-+*/%]\\)"
  "An operator a type may declare, `userop' in report §2.6.")

(defconst ernest--decl-name-re
  (concat "\\(?:[a-z_][A-Za-z0-9_]*"
          "\\|[A-Z][A-Za-z0-9_]*\\.\\(?:[a-z_][A-Za-z0-9_]*\\|" ernest--userop-re "\\)\\)")
  "The name a `fn' or a `let' declares, `DeclName' in Appendix A.
It is an identifier, or a type name, a dot, and an identifier or an
operator: `merge', `Int.+', `Distance.<>'.")

;;; Syntax

(defvar ernest-mode-syntax-table
  (let ((table (make-syntax-table)))
    ;; `//' to end of line, `/* */' nesting (report §2.2)
    (modify-syntax-entry ?/ ". 124" table)
    (modify-syntax-entry ?* ". 23bn" table)
    (modify-syntax-entry ?\n ">" table)
    ;; a string, and a raw string that may span lines
    (modify-syntax-entry ?\" "\"" table)
    (modify-syntax-entry ?` "\"" table)
    (modify-syntax-entry ?\\ "\\" table)
    ;; an apostrophe is punctuation until `ernest-syntax-propertize'
    ;; makes a char literal of it, so prose cannot unbalance a buffer
    (modify-syntax-entry ?' "." table)
    (modify-syntax-entry ?_ "_" table)
    (dolist (c '(?+ ?- ?< ?> ?= ?! ?& ?| ?: ?%))
      (modify-syntax-entry c "." table))
    table)
  "Syntax table for `ernest-mode'.")

(defun ernest-syntax-propertize (start end)
  "Give char literals and raw strings between START and END their syntax.
An apostrophe is punctuation until it is found to quote a char literal,
so prose in a comment cannot unbalance a buffer.  A quote marked inside
a comment or a string is harmless: a scanner already in one ignores it.
A backslash in a raw string is punctuation, since a raw string has no
escapes (report §2.5).  A bitstring's `<<' and `>>' are a
bracket pair (report §5.11)."
  (funcall
   (syntax-propertize-rules
    ;; a char literal, report §2.5: 'a', '\n', '\u{1b}'
    ("\\('\\)\\(?:\\\\u{[[:xdigit:]]+}\\|\\\\.\\|[^'\\\\\n]\\)\\('\\)"
     (1 "\"") (2 "\""))
    ("\\\\"
     (0 (when (eq (nth 3 (save-excursion
                            (save-match-data (syntax-ppss (match-beginning 0)))))
                  ?`)
          (string-to-syntax "."))))
    ;; `->', `|>' and `<-' are taken whole first, so that the `>' of `->>'
    ;; is no bitstring's end, as the lexer reads them (report §2.6)
    ("->\\||>\\|<-" (0 (ignore)))
    ;; a bitstring's `<<' and `>>' are a bracket pair, report §5.11
    ("\\(<\\)<" (1 "(>"))
    ("\\(>\\)>" (1 ")<")))
   start end))

;;; Color

(defface ernest-doc-comment-face
  '((t :inherit font-lock-doc-face))
  "Face for `///' doc comments."
  :group 'ernest)

(defun ernest-syntactic-face (state)
  "The face for the string or comment STATE describes.
A comment opening with `///', and no fourth slash, is a doc comment
where no code stands before it on its line, block comments aside;
`////' opens an ordinary one, and a `///' after code is an error, as
report §2.2 says."
  (cond ((nth 3 state) 'font-lock-string-face)
        ((nth 4 state)
         (save-excursion
           (goto-char (nth 8 state))
           (if (and (looking-at-p "///\\(?:[^/]\\|$\\)")
                    (ernest--no-code-before-p))
               'ernest-doc-comment-face
             'font-lock-comment-face)))))

(defun ernest--no-code-before-p ()
  "Whether no code stands before point on its line.
White space and block comments are passed over, a block comment that
began on a line above among them, as the lexer passes them over."
  (let ((line-start (line-beginning-position))
        (result 'unknown))
    (while (eq result 'unknown)
      (skip-chars-backward " \t")
      (cond ((<= (point) line-start) (setq result t))
            ((looking-back "\\*/" line-start)
             (let ((start (nth 8 (syntax-ppss (1- (point))))))
               (cond ((null start) (setq result nil))
                     ((< start line-start) (setq result t))
                     (t (goto-char start)))))
            (t (setq result nil))))
    result))

(defun ernest--type-end-before-p (position)
  "Whether a type may end just before POSITION.
That is a `)' or a name, a type's or a variable's, which no reserved
word is (report §2.4): only white space may stand between."
  (save-excursion
    (goto-char position)
    (skip-chars-backward " \t\n")
    (or (eq (char-before) ?\))
        (let ((end (point)))
          (skip-syntax-backward "w_")
          (and (< (point) end)
               (looking-at-p "[A-Za-z_]")
               (not (member (buffer-substring-no-properties (point) end)
                            (append ernest-reserved-words ernest-constants))))))))

(defun ernest--receiving-p (position)
  "Whether the `receiving' at POSITION is the word, not a name.
It is a word after a type and before one (report §2.4, §3.4): `Int
receiving Msg', where a name, a `(' or a `#(' follows it and no
reserved word does; a name elsewhere, `f(receiving)'."
  (save-excursion
    (goto-char (+ position (length "receiving")))
    (skip-chars-forward " \t\n")
    (and (looking-at-p "[A-Za-z_(#]")
         (not (looking-at-p (regexp-opt ernest-reserved-words 'symbols)))
         (ernest--type-end-before-p position))))

(defun ernest--receiving-matcher (limit)
  "Find the next `receiving' before LIMIT that is the word, for font lock."
  (let ((found nil))
    (while (and (not found) (re-search-forward "\\_<receiving\\_>" limit t))
      (when (save-match-data (ernest--receiving-p (match-beginning 0)))
        (setq found t)))
    found))

(defconst ernest-font-lock-keywords
  (let ((upper "[A-Z][A-Za-z0-9_]*")
        (lower "[a-z_][A-Za-z0-9_]*"))
    `(;; a declaration's name, so the eye finds definitions; in `Int.+'
      ;; the type is painted as a type, below
      (,(concat "\\_<fn\\_>[ \t]+\\(?:" upper "\\.\\)?\\(" lower "\\|"
                ernest--userop-re "\\)")
       1 'font-lock-function-name-face)
      (,(concat "\\_<let\\_>[ \t]+\\(?:" upper "\\.\\)?\\(" lower "\\)")
       1 'font-lock-variable-name-face)
      (,(concat "\\_<\\(?:abstract[ \t]+\\|foreign[ \t]+\\)?type\\_>[ \t]+"
                "\\(?:alias[ \t]+\\)?\\(" upper "\\)")
       1 'font-lock-type-face)
      ;; reserved words and the two word literals
      (,(regexp-opt ernest-reserved-words 'symbols) . 'font-lock-keyword-face)
      ;; the words read by their position are words only where they
      ;; stand (report §2.4): `type' before a type's name or `alias',
      ;; `abstract' before `type', `foreign' before `type' or `fn',
      ;; `export' before what it exports, `needs' before a member,
      ;; `derives' before `compare' or `equality', `alias' after `type',
      ;; `receiving' after a type and before one, and `use' before its
      ;; target's first type name (report §4.2)
      ("\\_<\\(type\\)[ \t]+\\(?:alias\\_>\\|[A-Z]\\)" 1 'font-lock-keyword-face)
      ("\\_<\\(use\\)[ \t]+[A-Z]" 1 'font-lock-keyword-face)
      ("\\_<\\(abstract\\)[ \t]+type\\_>" 1 'font-lock-keyword-face)
      ("\\_<\\(foreign\\)[ \t]+\\(?:type\\|fn\\)\\_>" 1 'font-lock-keyword-face)
      ("\\_<\\(export\\)[ \t]+\\(?:type\\|abstract\\|foreign\\|fn\\|let\\)\\_>"
       1 'font-lock-keyword-face)
      (,(concat "\\_<\\(needs\\)[ \t]+" lower "\\.") 1 'font-lock-keyword-face)
      ("\\_<\\(derives\\)[ \t]+\\(?:compare\\|equality\\)\\_>" 1 'font-lock-keyword-face)
      ("\\_<type[ \t]+\\(alias\\)\\_>" 1 'font-lock-keyword-face)
      (ernest--receiving-matcher 0 'font-lock-keyword-face)
      (,(regexp-opt ernest-constants 'symbols) . 'font-lock-constant-face)
      ;; a qualified name: every uppercase segment is a namespace or a type
      (,(concat "\\_<" upper "\\(?:\\." upper "\\)*") . 'font-lock-type-face)
      ;; the numeric literals of section 2.5, with digit separators
      ("\\_<0x[0-9a-fA-F_]+\\_>" . 'font-lock-constant-face)
      ("\\_<0o[0-7_]+\\_>" . 'font-lock-constant-face)
      ("\\_<0b[01_]+\\_>" . 'font-lock-constant-face)
      ("\\_<[0-9][0-9_]*\\(?:\\.[0-9][0-9_]*\\)?\\(?:[eE][-+]?[0-9][0-9_]*\\)?\\_>"
       . 'font-lock-constant-face)
      ;; the operators a reader looks for
      (,(regexp-opt ernest-operators) . 'font-lock-operator-face)))
  "Font-lock keywords for `ernest-mode'.")

;;; Indentation
;;
;; The line is placed from three things: the bracket that encloses it,
;; which `syntax-ppss' knows even where the buffer below is broken; the
;; line's own first token; and the previous line's last token.  Nothing
;; is parsed, so a half-typed buffer is placed as well as a whole one,
;; and a line whose place cannot be decided keeps the indentation it has.

(defconst ernest--walk-limit 100
  "How many lines a walk back over a construct takes at most.
A broken buffer, whose brackets never close, ends the walk there.")

(defconst ernest--body-opener-re
  (concat "\\(?:->\\|<-\\|[^=<>!+*/%-]="
          "\\|\\_<then\\_>\\|\\_<else\\_>\\)")
  "What a line ends with when a body follows on the next line.")

(defconst ernest--continuation-re
  (concat "\\(?:[-+*%=]\\|/[^/*]\\|<[^<]\\|>[^>]\\|!=\\|&&\\|||\\||>\\|::"
          "\\|\\_<receiving\\_>\\)")
  "What a line opens with when it carries the line above on.
That is a binary operator of report §2.6, or the `->', `=' or
`receiving' of a signature broken over lines.  `//' and `/*' open comments,
and `<<' and `>>' are brackets.")

(defun ernest--line-empty-p ()
  "Whether the current line is only whitespace."
  (save-excursion
    (beginning-of-line)
    (looking-at-p "[ \t]*$")))

(defun ernest--clause-bar-p ()
  "Whether point is on a `|' that leads a clause, and not on `||' or `|>'."
  (and (eq (char-after) ?|)
       (not (memq (char-after (1+ (point))) '(?| ?>)))
       (not (eq (char-before) ?|))))

(defun ernest--line-base ()
  "The column of this line's content, a leading clause bar skipped.
A brace opened on a clause's line belongs to the clause and not to the
bar, so `| x -> {' anchors its body at `x'."
  (save-excursion
    (back-to-indentation)
    (when (ernest--clause-bar-p)
      (forward-char 1)
      (skip-chars-forward " \t"))
    (current-column)))

(defun ernest--code-line-end ()
  "The end of the code on this line, a trailing comment left out.
A block comment that code follows on the line, `let y = /* a */ 1;',
is passed over, so the code ends after it."
  (save-excursion
    (let* ((limit (line-end-position))
           (state (syntax-ppss (line-beginning-position)))
           (end nil))
      (goto-char (line-beginning-position))
      ;; `parse-partial-sexp' stops just inside the next comment to open,
      ;; and a string on the way is walked past
      (while (null end)
        (setq state (parse-partial-sexp (point) limit nil nil state t))
        (if (not (nth 4 state))
            (setq end limit)
          (let ((comment (nth 8 state)))
            (goto-char comment)
            ;; a comment that runs to the line's end, or that does not
            ;; close, ends the code
            (if (or (not (forward-comment 1))
                    (progn (skip-chars-forward " \t") (>= (point) limit)))
                (setq end comment)
              (setq state (syntax-ppss (point)))))))
      (goto-char end)
      (skip-chars-backward " \t")
      (point))))

(defun ernest--code-line (step)
  "Move STEP lines at a time, -1 or 1, to the nearest line holding code.
Return non-nil when there is one."
  (let ((found nil))
    (while (and (not found) (zerop (forward-line step)))
      (unless (or (ernest--line-empty-p)
                  (save-excursion
                    (back-to-indentation)
                    (or (looking-at-p "//")
                        (nth 8 (syntax-ppss (point))))))
        (setq found t)))
    found))

(defun ernest--previous-code-line ()
  "Move to the previous line holding code, and return non-nil when there is one."
  (ernest--code-line -1))

(defun ernest--next-code-line ()
  "Move to the next line holding code, and return non-nil when there is one."
  (ernest--code-line 1))

(defun ernest--closer-p ()
  "Whether this line opens with a closing bracket."
  (save-excursion
    (back-to-indentation)
    (memq (char-after) '(?\) ?\] ?\}))))

(defun ernest--after-separator-p ()
  "Whether the code line above ends where a new element begins.
After `,', `;' or an opening bracket a leading `-' is a negation, and
the line starts an element rather than carrying the line above on."
  (save-excursion
    (and (ernest--previous-code-line)
         (let ((end (ernest--code-line-end)))
           (and (> end (line-beginning-position))
                (memq (char-before end) '(?, ?\; ?\( ?\[ ?\{)))))))

(defun ernest--opens-body-p ()
  "Whether the code on this line ends where a body or a continuation follows."
  (let ((end (ernest--code-line-end)))
    (and (> end (line-beginning-position))
         (save-excursion
           (goto-char end)
           (looking-back ernest--body-opener-re (max (point-min) (- end 5)))))))

(defconst ernest--operator-end-re
  "\\(?:[-+*%]\\|[^/*]/\\|<>\\|[=!<>]=\\|[^<]<\\|[^>-]>\\|&&\\|||\\|::\\)"
  "What a line's code ends with when a binary operator ends it.
A trailing comment after the operator puts its right operand on the
next line.  The operators are report §2.6's, but `=' and `->',
which open a body, and `<<' and `>>', which are brackets.")

(defun ernest--ends-in-operator-p ()
  "Whether the code on this line ends in a binary operator."
  (let ((end (ernest--code-line-end)))
    (and (> end (line-beginning-position))
         (save-excursion
           (goto-char end)
           (looking-back ernest--operator-end-re (max (point-min) (- end 3)))))))

(defconst ernest--declaration-re
  "\\(?:export[ \t]+\\)?\\(?:foreign[ \t]+\\|abstract[ \t]+\\)*\\(?:fn\\|type\\|let\\)\\_>"
  "How a declaration opens, in column zero (report §4).")

(defun ernest--head-ended-p (start end)
  "Whether the `=' that ends a declaration's head lies between START and END."
  (save-excursion
    (goto-char start)
    (let ((found nil) (depth (car (syntax-ppss start))))
      (while (and (not found) (re-search-forward "[^=<>!+*/%-]=[^=]" end t))
        (goto-char (1- (point)))
        (let ((state (save-excursion (syntax-ppss (1- (point))))))
          (when (and (not (nth 8 state)) (= (car state) depth))
            (setq found t))))
      found)))

(defconst ernest--type-declaration-re
  "\\(?:export[ \t]+\\)?\\(?:foreign[ \t]+\\|abstract[ \t]+\\)*type\\_>"
  "How a type's declaration opens, in column zero (report §4.3).")

(defun ernest--in-head-p ()
  "Whether this line carries a declaration's head on, its `=' not yet reached.
A signature broken over lines is the only place this happens.  A type's
head may have no `=' (report §3.5, §3.8), and ends with its line
outside its parameters' parentheses."
  (save-excursion
    (beginning-of-line)
    (let ((here (point))
          (start (ernest--declaration-start)))
      (and (< start here)
           (save-excursion
             (goto-char start)
             (and (looking-at-p ernest--declaration-re)
                  (not (and (looking-at-p ernest--type-declaration-re)
                            (zerop (car (syntax-ppss here)))))))
           (not (ernest--head-ended-p start here))))))

(defun ernest--result-open ()
  "The `(' of the parameters whose head this line's result type ends, or nil.
A line opening with a lone `:' after a line whose code ends in the
closing parenthesis of a head's parameters, a function's, a lambda's or
a `foreign fn''s, holds the head's result type, which `ern format' puts
on a line of its own where it does not fit beside them (report §11.6)."
  (save-excursion
    (back-to-indentation)
    (when (and (eq (char-after) ?:)
               (not (eq (char-after (1+ (point))) ?:))
               (ernest--previous-code-line))
      (let* ((end (ernest--code-line-end))
             (open (and (eq (char-before end) ?\))
                        (ignore-errors (scan-lists end -1 0)))))
        (when (and open
                   (save-excursion
                     (goto-char open)
                     (looking-back (concat "\\_<fn\\(?:[ \t]+" ernest--decl-name-re "\\)?[ \t]*")
                                   (line-beginning-position))))
          open)))))

(defun ernest--head-equals-column (open)
  "The column of the head's `=' this line opens with, or nil.
A line opening with a lone `=' after a line whose code ends in a `//'
comment, where the construct that line belongs to inside OPEN begins
with a head whose `=' is not yet written, a declaration's, a local
function's, a `let''s or a lambda's, holds the head's `=', which `ern
format' puts in the column the head began in (report §11.6)."
  (save-excursion
    (back-to-indentation)
    (when (and (looking-at-p "=\\(?:[^=]\\|$\\)")
               (ernest--previous-code-line)
               (save-excursion
                 (goto-char (ernest--code-line-end))
                 (skip-chars-forward " \t")
                 (looking-at-p "//")))
      (let ((end (ernest--code-line-end)))
        (ernest--climb open)
        (back-to-indentation)
        (when (and (looking-at-p ernest--declaration-re)
                   (not (ernest--head-ended-p (point) end)))
          (ernest--anchor-base nil open))))))

(defun ernest--operator-line-p ()
  "Whether this line opens with an operator that carries the line above on.
A `receiving' carries a signature on only after a type, and is a name
elsewhere (report §2.4)."
  (save-excursion
    (back-to-indentation)
    (and (looking-at-p ernest--continuation-re)
         (not (ernest--clause-bar-p))
         (not (ernest--after-separator-p))
         (or (not (looking-at-p "receiving\\_>"))
             (ernest--receiving-p (point))))))

(defun ernest--continues-p ()
  "Whether this line carries the line above on rather than starting something.
A line opening with an operator carries on, and so does the operand
after a line whose code ends in one, before a trailing comment, which
`ern format' lays out at the operator's step; and so does a
declaration's head broken over lines, but for an item of a bracket that
aligns its items.  A body under `=' or `then' does not: it is a new
logical line, one step in."
  (or (ernest--operator-line-p)
      (save-excursion
        (and (ernest--previous-code-line) (ernest--ends-in-operator-p)))
      (and (ernest--in-head-p)
           (save-excursion
             (back-to-indentation)
             (let ((open (nth 1 (syntax-ppss))))
               (not (and open (ernest--first-item-column open))))))))

(defun ernest--declaration-p ()
  "Whether point, at a line's first token, opens a declaration.
`fn' before a bracket opens a lambda, not a declaration, and `type'
alone opens one only before a type's name or `alias', being a name
elsewhere (report §2.4)."
  (and (looking-at-p ernest--declaration-re)
       (not (looking-at-p "fn[ \t]*("))
       (or (not (looking-at-p "type\\_>"))
           (looking-at-p "type[ \t]+\\(?:alias\\_>\\|[A-Z]\\)"))))

(defun ernest--anchor-base (&optional carried open)
  "The base column of the logical line point is on.
A declaration's head broken over lines is one logical line, so its body
is not carried out to the right.  With CARRIED, so is a line an operator
carries on, which puts every such line at one step; a bracket opened on
one steps in from where it stands.  With OPEN, the walk stops at the
line OPEN opened on, where no construct inside it can have begun before,
and a bracket that aligns its items gives the column of its first item,
which stands as if it began the line.  A head's result type on a line of
its own carries on the head, lambda's or local function's, that its
parameters began (`ernest--result-open')."
  (save-excursion
    (let ((seen 0))
      (while (and (not (ernest--opened-here-p open))
                  (if carried
                      (or (ernest--operator-line-p) (ernest--in-head-p))
                    (ernest--in-head-p))
                  (< seen ernest--walk-limit)
                  (save-excursion (ernest--previous-code-line)))
        (setq seen (1+ seen))
        (ernest--previous-code-line))
      (or (and (ernest--opened-here-p open)
               (ernest--first-item-column open))
          (let ((head (ernest--result-open)))
            (and head (ernest--brace-base head)))
          (ernest--line-base)))))

(defun ernest--carried-base (open)
  "The base column of the expression the operator line point is on carries on.
The walk goes back past the lines an operator binding at least as tightly
opens, which carry the same expression on, and stops at the line an
operator binding more loosely opens, whose operand this line carries on:
`&& x' above `== y' begins the operand `x == y'.  It stops, too, at the
line OPEN opened on."
  (let ((binds (ernest--precedence-here))
        (seen 0))
    (ernest--expression-line open)
    (while (and (not (ernest--opened-here-p open))
                (or (and (ernest--operator-line-p) (>= (ernest--precedence-here) binds))
                    (ernest--in-head-p))
                (< seen ernest--walk-limit)
                (save-excursion (ernest--previous-code-line)))
      (setq seen (1+ seen))
      (ernest--expression-line open))
    (or (and (ernest--opened-here-p open) (ernest--first-item-column open))
        (ernest--line-base))))

(defun ernest--precedence-here ()
  "How tightly the operator this line opens with binds, or 0 for none."
  (save-excursion
    (back-to-indentation)
    (let ((best 0) (longest 0))
      (dolist (entry ernest--precedence best)
        (when (and (> (length (car entry)) longest)
                   (looking-at-p (regexp-quote (car entry))))
          (setq best (cdr entry)
                longest (length (car entry))))))))

(defun ernest--opened-here-p (open)
  "Whether the bracket at OPEN opened on the line point is on."
  (and open (<= (line-beginning-position) open (line-end-position))))

(defun ernest--expression-line (open)
  "Move to the line the expression a line inside OPEN carries on begins on.
That is the previous code line, or, where that line begins inside a
bracket deeper than OPEN, the line that bracket opened on."
  (ernest--previous-code-line)
  (ernest--climb open))

(defun ernest--climb (open)
  "Move to the line the construct on this line began on, inside OPEN.
Where the line begins inside a bracket deeper than OPEN, that bracket
closed on it, and what it closes began on the line the bracket opened on."
  (let ((seen 0) inner)
    (while (and (setq inner (save-excursion (back-to-indentation) (nth 1 (syntax-ppss))))
                (or (null open) (> inner open))
                (< seen ernest--walk-limit))
      (setq seen (1+ seen))
      (goto-char inner)
      (beginning-of-line))))

(defun ernest--brace-base (brace)
  "The column the contents of the brace at BRACE step in from.
It is the base of the line the construct holding the brace began on,
past a bracket closed before the brace, as a match's scrutinee broken
over lines, and past a clause's guard broken over lines.  Of the
brackets opened on that line around the brace, the innermost whose
first item holds the brace and which aligns its items gives the column
of that item, which counts as beginning a line there (report §11.6),
and the brace steps from it (`ernest--aligns-p'); where none does, the
brace steps from the line.  BRACE may be the `(' of a head's parameters,
from whose column the head's result type on a line of its own steps in
\(`ernest--result-open')."
  (save-excursion
    (goto-char brace)
    (let ((open (nth 1 (syntax-ppss brace)))
          (depth (car (syntax-ppss brace)))
          (inner brace)
          (base nil))
      (ernest--climb open)
      (while (and (null base) open (ernest--opened-here-p open))
        (when (and (ernest--first-item-p open inner) (ernest--aligns-p open inner))
          (setq base (ernest--first-item-column open)))
        (setq inner open
              open (nth 1 (syntax-ppss open))))
      (or base (ernest--anchor-base (ernest--clause-line-p depth))))))

(defun ernest--aligns-p (open inner)
  "Whether the bracket at OPEN aligns its items, its first holding INNER.
INNER is the brace being placed, or a bracket around it opened on OPEN's
line.  A parenthesized expression's `(' aligns what it holds always, and
a brace aligns nothing.  Any other bracket that holds a further item
hugs where its second item stands on the line of the comma before it,
and otherwise aligns; one that holds no further item hugs where its item
ends its first line at the brace (`ernest--hugs-p'), and otherwise
aligns (report §11.6).  Where nothing follows INNER yet the item is
taken as the only one."
  (let ((kind (ernest--bracket-kind open)))
    (cond ((eq kind 'brace) nil)
          ((eq kind 'alone) t)
          (t (let* ((closed (ignore-errors (scan-lists inner 1 0)))
                    (comma (and closed
                                (ernest--comma-between
                                 open closed (or (ignore-errors (scan-lists closed 1 1))
                                                 (point-max))))))
               (if comma
                   (ernest--ends-line-p comma)
                 (not (ernest--hugs-p open inner closed))))))))

(defun ernest--bracket-kind (pos)
  "How the bracket at POS lays out its items: `brace', `alone', `list' or `call'.
A brace holds statements or clauses.  A parenthesized expression's `('
is `alone', aligning what it holds and hugging nothing.  A list's `[', a
tuple's `#(' and a bitstring's `<<' are a `list'.  A `(' after a name or
a closing bracket is a `call', a call's, a constructor's or a lambda's
parameters'."
  (let ((before (char-before pos)))
    (cond ((eq (char-after pos) ?{) 'brace)
          ((memq (char-after pos) '(?\[ ?<)) 'list)
          ((eq before ?#) 'list)
          ((and before (or (memq (char-syntax before) '(?w ?_))
                           (memq before '(?\) ?\] ?\}))))
           'call)
          (t 'alone))))

(defun ernest--hugs-p (open inner closed)
  "Whether the item at OPEN holding INNER ends its first line at the brace.
Such an item is the brace's own `match', `receive' or block, a lambda
whose body ends so, or a call, a constructor or a field whose last
argument or value ends so, INNER being the brace or such a call's
parenthesis.  A list, a tuple, a bitstring and a parenthesized
expression are not, nor is an operation or an `if', nor an item that
goes on past INNER's closing bracket, which ends before CLOSED (report
section 11.6)."
  (and (memq (ernest--bracket-kind inner) '(brace call))
       (not (ernest--operation-before-p open inner))
       (not (and closed (ernest--carried-past-p closed)))))

(defconst ernest--operation-re
  "\\_<\\(?:if\\|match\\|receive\\)\\_>\\|->\\|[-+*%!<>=&|:]+\\|/[^/*]"
  "A token that `ernest--operation-before-p' reads.
It is a word that opens an expression, a function type's `->', or an
operator.")

(defun ernest--operation-before-p (open inner)
  "Whether the item of the bracket at OPEN is an operation, read before INNER.
An operator of report §2.6, a prefix `-' or `!', or an `if',
outside every bracket of the item, makes it one; a lambda's or a
field's `=', an annotation's `:' and a function type's `->' do not.  The
reading stops at a `match' or a `receive', whose own the rest is."
  (save-excursion
    (goto-char (+ open (if (eq (char-after open) ?<) 2 1)))
    (let ((found nil) (done nil))
      (while (and (not done) (re-search-forward ernest--operation-re inner t))
        ;; the token is read before `syntax-ppss', which may propertize
        ;; and so change the match data
        (let ((token (match-string 0))
              (state (save-excursion (syntax-ppss (match-beginning 0)))))
          (unless (or (nth 8 state) (not (eql (nth 1 state) open)))
            (cond ((member token '("match" "receive")) (setq done t))
                  ((member token '("=" ":" "->")))
                  (t (setq found t done t))))))
      found)))

(defun ernest--carried-past-p (closed)
  "Whether code other than a closing bracket follows CLOSED.
CLOSED is where a bracket's closing ends.  A selection, an operator or a
call there carries on the item the bracket stands in, as `f(x).y' does."
  (save-excursion
    (goto-char closed)
    (forward-comment (buffer-size))
    (not (or (eobp) (eq (syntax-class (syntax-after (point))) 5)))))

(defun ernest--ends-line-p (pos)
  "Whether no code follows the character at POS on its line."
  (save-excursion
    (goto-char pos)
    (<= (ernest--code-line-end) (1+ pos))))

(defun ernest--clause-line-p (depth)
  "Whether a clause's `->' at bracket DEPTH stands on the line point is on.
A clause of a match or a receive, its `after' among them, began on its
pattern's line, and a block its body opens on the arrow's line steps in
from there however many lines its guard takes, as `ern format' lays it
out (report §11.6).  A brace an operator opens, `&& {', steps in
from its own line."
  (save-excursion
    (let ((found nil)
          (end (line-end-position)))
      (beginning-of-line)
      (while (and (not found) (search-forward "->" end t))
        (let ((state (save-excursion (syntax-ppss (match-beginning 0)))))
          (when (and (not (nth 8 state)) (= (car state) depth))
            (setq found t))))
      found)))

(defun ernest--comma-between (open from to)
  "The first comma of the bracket at OPEN between FROM and TO, or nil."
  (save-excursion
    (let ((found nil))
      (goto-char from)
      (while (and (not found) (re-search-forward "," to t))
        (let ((state (save-excursion (syntax-ppss (match-beginning 0)))))
          (when (and (not (nth 8 state)) (eql (nth 1 state) open))
            (setq found (match-beginning 0)))))
      found)))

(defun ernest--first-item-p (open pos)
  "Whether POS lies in the first item of the bracket at OPEN."
  (not (ernest--comma-between open (1+ open) pos)))

(defun ernest--first-item-column (open)
  "The column of the first item after the bracket at OPEN, or nil.
A parenthesis, a square bracket or a bitstring's `<<' whose first item
follows it on its line, after a block comment or not, aligns its items
under that one.  A brace, and a bracket whose line ends after it or
after a comment, align nothing, as `ern format' lays them out (report
§11.6)."
  (save-excursion
    (goto-char open)
    (when (or (memq (char-after) '(?\( ?\[)) (looking-at-p "<<"))
      (forward-char (if (looking-at-p "<<") 2 1))
      (skip-chars-forward " \t")
      (while (and (looking-at-p "/\\*") (forward-comment 1))
        (skip-chars-forward " \t"))
      (unless (or (eolp) (looking-at-p "/[/*]"))
        (current-column)))))

(defun ernest--content-column (open)
  "The column ordinary content sits at inside the bracket at OPEN.
Under the bracket's first item when it aligns its items, and otherwise a
step in from the line the bracket opened on.  With OPEN nil it is a
declaration's body, which is a step in from the declaration's own line."
  (if open
      (or (ernest--first-item-column open)
          (if (eq (char-after open) ?{)
              (+ (ernest--brace-base open) ernest-indent-offset)
            (save-excursion
              (goto-char open)
              (+ (ernest--anchor-base) ernest-indent-offset))))
    (let ((start (ernest--declaration-start)))
      (if (< start (line-beginning-position))
          ernest-indent-offset
        0))))

(defun ernest--declaration-start ()
  "The start of the declaration the line point is on belongs to.
A line opening a declaration outside every bracket starts one itself.
Otherwise the nearest line above whose code begins in column zero does,
which is the one thing a broken buffer still says plainly; a line of a
string or a comment there does not.  The line's own indentation is not
read, so a line typed in column zero is placed as any other."
  (save-excursion
    (back-to-indentation)
    (if (and (zerop (car (syntax-ppss))) (ernest--declaration-p))
        (line-beginning-position)
      (beginning-of-line)
      (while (and (not (bobp))
                  (progn (forward-line -1)
                         (or (not (looking-at-p "[^ \t\n]"))
                             (nth 8 (save-excursion (syntax-ppss (point))))))))
      (point))))

(defun ernest--matching-if-base (limit depth word)
  "The base column of the `if' this WORD belongs to, or nil.
WORD is \"then\" or \"else\".  LIMIT bounds the search and DEPTH is the
bracket depth WORD sits at; an `if' deeper in brackets, or in a string
or a comment, is skipped, and so is one an earlier WORD has taken."
  (save-excursion
    (let ((pending 0) (base nil)
          (re (concat "\\_<\\(if\\|" word "\\)\\_>")))
      (while (and (null base) (re-search-backward re limit t))
        ;; the word is read before `syntax-ppss', which may propertize
        ;; and so change the match data
        (let* ((found (match-string 1))
               (state (save-excursion (syntax-ppss (point)))))
          (unless (or (nth 8 state) (/= (car state) depth))
            (if (equal found word)
                (setq pending (1+ pending))
              (if (> pending 0)
                  (setq pending (1- pending))
                (setq base (ernest--anchor-base nil (nth 1 state))))))))
      base)))

(defun ernest-calculate-indent ()
  "The column this line belongs at, or nil when it cannot be decided.
Case decides between a word and a constructor, `let' and `Let', so the
regexps here match it whatever `case-fold-search' the user has."
  (save-excursion
    (back-to-indentation)
    (let* ((case-fold-search nil)
           (state (syntax-ppss (point)))
           (open (nth 1 state))
           (first (char-after)))
      (cond
       ;; inside a string, including a raw one, or a block comment: the
       ;; line's indentation is the author's business
       ((nth 3 state) nil)
       ((nth 4 state) nil)
       ;; a comment goes where the code it introduces goes; before a
       ;; closing bracket it stays with the content it follows
       ((and (looking-at-p "//")
             (save-excursion
               (and (ernest--next-code-line) (not (ernest--closer-p)))))
        (save-excursion (ernest--next-code-line) (ernest-calculate-indent)))
       ;; a declaration begins in column zero
       ((and (null open) (ernest--declaration-p)) 0)
       ;; a closing bracket returns to the line its opener began on
       ((and open (eq first ?\}))
        (ernest--brace-base open))
       ((and open (memq first '(?\) ?\])))
        (save-excursion (goto-char open) (ernest--anchor-base)))
       ;; a clause's bar sits two spaces to the left of the clauses
       ((ernest--clause-bar-p)
        (max 0 (- (ernest--content-column open) ernest-clause-offset)))
       ;; a `then' or an `else' returns to its `if'
       ((looking-at "\\_<\\(then\\|else\\)\\_>")
        (let ((word (match-string 1)))
          (or (ernest--matching-if-base (or open (ernest--declaration-start))
                                        (car state) word)
              (ernest--content-column open))))
       ;; a head's `=' on a line of its own after the head's line comment,
       ;; in the column the head began in
       ((ernest--head-equals-column open))
       ;; a head's result type on a line of its own, a step in from where
       ;; the head began
       ((let ((head (ernest--result-open)))
          (and head (+ (ernest--brace-base head) ernest-indent-offset))))
       ;; an operator or a broken head carries the line above on, a step
       ;; in from where that line's expression begins
       ((ernest--continues-p)
        (+ (save-excursion (ernest--carried-base open)) ernest-indent-offset))
       ;; a body opened at the end of the line before, a step in from the
       ;; line its construct began on
       ((save-excursion
          (and (ernest--previous-code-line)
               (ernest--opens-body-p)))
        (+ (save-excursion (ernest--expression-line open) (ernest--anchor-base t open))
           ernest-indent-offset))
       ;; inside a bracket, its content; outside every bracket, with no
       ;; body or continuation pending, the next declaration
       (open (ernest--content-column open))
       (t 0)))))

(defun ernest-indent-line ()
  "Indent the current line as Ernest.
A line whose place cannot be decided keeps the indentation it has."
  (interactive)
  (let ((indent (ernest-calculate-indent)))
    (when indent
      ;; point in the indentation ends up at the first word, as everywhere
      (if (<= (current-column) (current-indentation))
          (indent-line-to indent)
        (save-excursion (indent-line-to indent))))))

;;; Moving over declarations

(defun ernest--next-declaration (backward)
  "Move to the next line in column zero that opens a declaration.
Move back instead when BACKWARD, and return non-nil when there is one.
A line inside a string or a comment opens none, though a raw string's
line may begin in column zero with `fn'."
  (let ((re (concat "^" ernest--declaration-re))
        (case-fold-search nil)
        (found nil))
    (while (and (not found)
                (if backward
                    (re-search-backward re nil 'move)
                  (re-search-forward re nil 'move)))
      (goto-char (match-beginning 0))
      (if (and (not (nth 8 (save-excursion (syntax-ppss (point)))))
               (ernest--declaration-p))
          (setq found t)
        (unless backward (end-of-line))))
    found))

(defun ernest-beginning-of-defun (&optional count)
  "Move back to the start of a declaration, COUNT of them.
A negative COUNT moves forward.  Return non-nil when every one was found."
  (interactive "p")
  (let ((count (or count 1))
        (found t))
    (if (< count 0)
        (dotimes (_ (- count))
          (end-of-line)
          (unless (ernest--next-declaration nil)
            (setq found nil)))
      (dotimes (_ count)
        (unless (ernest--next-declaration t)
          (setq found nil))))
    found))

(defun ernest-end-of-defun ()
  "Move past the end of the declaration point is at.
A doc block or a blank line before the next declaration belongs to it,
not to this one."
  (forward-line 1)
  (if (not (ernest--next-declaration nil))
      (goto-char (point-max))
    (while (and (not (bobp))
                (save-excursion
                  (forward-line -1)
                  (or (ernest--line-empty-p)
                      (progn (back-to-indentation) (looking-at-p "//")))))
      (forward-line -1))))

(defun ernest-current-defun ()
  "The name of the declaration point is in, or nil.
`add-log' and `which-function-mode' ask for this."
  (save-excursion
    (ernest-beginning-of-defun)
    (when (let ((case-fold-search nil))
            (looking-at (concat "^" ernest--declaration-re "[ \t]+\\(?:alias[ \t]+\\)?\\("
                                ernest--decl-name-re "\\|[A-Z][A-Za-z0-9_]*\\)")))
      (match-string-no-properties 1))))

(defconst ernest-imenu-generic-expression
  (let ((exported "^\\(?:export[ \t]+\\)?")
        (name (concat "\\(" ernest--decl-name-re "\\)"))
        (upper "\\([A-Z][A-Za-z0-9_]*\\)"))
    `(("Function" ,(concat exported "\\(?:foreign[ \t]+\\)?fn[ \t]+" name) 1)
      ("Type" ,(concat exported "\\(?:abstract[ \t]+\\|foreign[ \t]+\\)?type[ \t]+"
                       "\\(?:alias[ \t]+\\)?" upper) 1)
      ("Value" ,(concat exported "let[ \t]+" name) 1)))
  "What `imenu' offers: the declarations, by kind.")

;;; Formatting.  `ern format -' lays out the buffer from standard input,
;;; since a buffer being saved is not yet its file (report §11.6).

(defconst ernest--format-errors-buffer "*ern format*"
  "The buffer that shows why the buffer last laid out was not.")

(defconst ernest--format-space " \t\r\n"
  "The white space between tokens, all that `ern format' changes.")

(defun ernest-format-buffer ()
  "Lay out the buffer as `ern format' does, keeping point on its text.
Only the white space that differs is replaced, so point, the mark and
every window stay where they were in the text.  A buffer that does not
parse is left as it is, and the formatter's diagnostic is shown in the
buffer `*ern format*'."
  (interactive)
  (let ((out (generate-new-buffer " *ern format output*" t))
        (err (make-temp-file "ern-format"))
        (name (if buffer-file-name
                  (file-name-nondirectory buffer-file-name)
                (buffer-name)))
        (coding-system-for-read 'utf-8)
        (coding-system-for-write 'utf-8))
    (unwind-protect
        (save-restriction
          (widen)
          (if (eql 0 (call-process-region (point-min) (point-max) ernest-format-command
                                          nil (list out err) nil "format" "-"))
              (progn
                (ernest--format-apply out)
                (ernest--format-clear))
            (ernest--format-show (with-temp-buffer
                                   (insert-file-contents err)
                                   (buffer-string))
                                 name default-directory)))
      (kill-buffer out)
      (delete-file err))))

(defun ernest--format-apply (out)
  "Make the buffer's text the text of the buffer OUT, the formatter's.
The two hold the same characters but for white space, so both are
walked together and each run of white space that differs is replaced.
Anything else that differs is an error, and the buffer is left as it
was."
  (let ((word (concat "^" ernest--format-space))
        (edits nil))
    (save-excursion
      (goto-char (point-min))
      (with-current-buffer out (goto-char (point-min)))
      ;; a run of white space, which may differ, then a run of the rest,
      ;; which may not
      (while (let ((start (point))
                   (want (ernest--format-take out ernest--format-space)))
               (skip-chars-forward ernest--format-space)
               (unless (string= (buffer-substring-no-properties start (point)) want)
                 (push (list start (point) want) edits))
               (not (and (eobp) (with-current-buffer out (eobp)))))
        (let* ((here (point))
               (there (with-current-buffer out (point)))
               (run (min (- (save-excursion (skip-chars-forward word) (point)) here)
                         (with-current-buffer out
                           (- (save-excursion (skip-chars-forward word) (point)) there)))))
          (unless (and (> run 0)
                       (eql 0 (compare-buffer-substrings nil here (+ here run)
                                                         out there (+ there run))))
            (error "The formatter changed more than white space at %d" here))
          (forward-char run)
          (with-current-buffer out (forward-char run)))))
    ;; from the last to the first, so each edit's positions still hold
    (save-excursion
      (dolist (edit edits)
        (apply #'ernest--format-replace edit)))))

(defun ernest--format-take (out chars)
  "The run of CHARS at point in the buffer OUT, with point left past it."
  (with-current-buffer out
    (let ((start (point)))
      (skip-chars-forward chars)
      (buffer-substring-no-properties start (point)))))

(defun ernest--format-replace (start end want)
  "Make the white space from START to END WANT, changing only what differs.
What the two share at either end stays, so a line whose indentation
alone changes keeps its line break, and a point after the change stays
on the token after it."
  (let* ((have (buffer-substring-no-properties start end))
         (prefix (1- (abs (compare-strings have nil nil want nil nil))))
         (limit (- (min (length have) (length want)) prefix))
         (suffix 0))
    (while (and (< suffix limit)
                (eq (aref have (- (length have) suffix 1))
                    (aref want (- (length want) suffix 1))))
      (setq suffix (1+ suffix)))
    (goto-char (+ start prefix))
    (delete-region (point) (- end suffix))
    (insert-before-markers (substring want prefix (- (length want) suffix)))))

(defun ernest--format-show (text name directory)
  "Show TEXT, why the buffer NAME in DIRECTORY was not laid out.
It is the formatter's diagnostic, or why the formatter did not run.
The formatter names standard input `-', so NAME takes its place, and
the diagnostic's position can be followed as a compilation's can."
  (let ((errors (get-buffer-create ernest--format-errors-buffer)))
    (with-current-buffer errors
      (let ((inhibit-read-only t))
        (erase-buffer)
        (insert text)
        (goto-char (point-min))
        (when (looking-at-p "-:")
          (delete-char 1)
          (insert name)))
      (compilation-mode)
      (setq default-directory directory))
    (display-buffer errors)))

(defun ernest--format-clear ()
  "Take away the diagnostic of a buffer not laid out, now that one was."
  (let ((errors (get-buffer ernest--format-errors-buffer)))
    (when errors
      (let ((window (get-buffer-window errors)))
        (if window
            (quit-window t window)
          (kill-buffer errors))))))

(defun ernest--format-before-save ()
  "Lay out the buffer as it is saved.  Nothing here refuses the save.
A formatter that cannot run is reported in the buffer `*ern format*',
since a message would be hidden at once by the save's own."
  (condition-case failure
      (ernest-format-buffer)
    (error
     (ernest--format-show (format "Not laid out: %s\n" (error-message-string failure))
                          (buffer-name) default-directory))))

(define-minor-mode ernest-format-on-save-mode
  "Lay out the buffer with `ernest-format-buffer' each time it is saved.
A buffer that does not parse is saved as it was typed."
  :group 'ernest
  (if ernest-format-on-save-mode
      (add-hook 'before-save-hook #'ernest--format-before-save nil t)
    (remove-hook 'before-save-hook #'ernest--format-before-save t)))

;;; The mode

;;;###autoload
(add-to-list 'auto-mode-alist '("\\.ern\\'" . ernest-mode))

;;;###autoload
(define-derived-mode ernest-mode prog-mode "Ernest"
  "Major mode for Ernest source."
  :syntax-table ernest-mode-syntax-table
  (setq-local comment-start "// ")
  (setq-local comment-end "")
  (setq-local comment-start-skip "//+[ \t]*")
  (setq-local font-lock-defaults
              '(ernest-font-lock-keywords nil nil nil nil
                (font-lock-syntactic-face-function . ernest-syntactic-face)))
  (setq-local syntax-propertize-function #'ernest-syntax-propertize)
  (setq-local indent-line-function #'ernest-indent-line)
  (setq-local indent-tabs-mode nil)
  (setq-local tab-width ernest-indent-offset)
  (setq-local fill-column 100)
  ;; `>' places a line again once `|' has become `|>'
  (setq-local electric-indent-chars
              (append '(?} ?\) ?\] ?| ?>) electric-indent-chars))
  (setq-local beginning-of-defun-function #'ernest-beginning-of-defun)
  (setq-local end-of-defun-function #'ernest-end-of-defun)
  (setq-local add-log-current-defun-function #'ernest-current-defun)
  (setq-local imenu-generic-expression ernest-imenu-generic-expression))

;; Emacs's own `gnu' entry refuses a file name with a space in it.  A `|'
;; before the first colon is the source gutter under a diagnostic, not a
;; file name (report §11.5).
(add-to-list 'compilation-error-regexp-alist-alist
             '(ernest "^\\([^:|\n]+\\):\\([0-9]+\\):\\([0-9]+\\): " 1 2 3))
(add-to-list 'compilation-error-regexp-alist 'ernest)

(provide 'ernest-mode)

;;; ernest-mode.el ends here
