;;; reindent.el --- Reindent Ernest sources and report what moved  -*- lexical-binding: t; -*-

;; The repository's own sources are indented as the style guide says, so
;; reindenting one with the mode must leave it unchanged
;; (docs/design/emacs_mode.md, the table of tests), and so must the
;; cases below, laid out by `ern format', which no source holds.  Run
;; from `editors/emacs/':
;;
;;     emacs -Q -batch -l test/reindent.el ../../src/stdlib/*.ern
;;
;; With SHOW set in the environment, every line that moved is printed as
;; `file:line: old -> new'.

;;; Code:

(require 'cl-lib)
(add-to-list 'load-path (expand-file-name "."))
(require 'ernest-mode)

(defvar ernest-reindent-show (getenv "SHOW")
  "Print every line that moved, not only the count.")

(defconst ernest-reindent-cases
  ;; a head's `=' after the head's line comment, in the column the head
  ;; began in (report §11.6)
  '(("comment-heads.ern" . "type U // why
= A | B

type alias V // a
= Int

fn f() : Int // c
=
    1

fn long(alpha : Int,
        beta : Int) : Int // l
=
    alpha + beta

let x // d
= 1

foreign fn self() : Int // e
=
    \"erlang:self/0\"

export fn main() : Unit = {
    fn g() : Int // f
    =
        2;
    let y : Int // g
    = 3;
    let h =
        fn(n : Int) : Int // h
        = n + 1;
    Io.println(Int.toString(f() + g() + y + h(x) + long(1, 2)))
}
")
    ;; a block comment that code follows on its line ends no line, and
    ;; the `use's stand in column zero (report §11.6)
    ("block-comments.ern" . "//! A module.

use Net.Http
use Lib.Box

/// The sum.
fn f() : Int = {
    let y = /* a */ 1;
    let z = 2 /* b */ + /* c */ 3;
    y + z + Http.size(Box.open())
}
")
    ;; a block comment that only a line comment follows ends the code
    ;; before it, so the line ends in its operator (report §11.6); written
    ;; with the fix, the line after it moved to the block's column without
    ("trailing-comments.ern" . "fn f(x : Int) : Int = {
    let y =
        x
            + /* a */ // b
            2;
    y
}
"))
  "Texts as `ern format' lays them out, each its name and its text.")

(let ((total 0) (moved 0) (files 0) (dirty 0))
  (dolist (source (append (mapcar #'list command-line-args-left) ernest-reindent-cases))
    (with-temp-buffer
      (if (cdr source)
          (insert (cdr source))
        (insert-file-contents (car source)))
      (ernest-mode)
      (let* ((before (split-string (buffer-string) "\n"))
             (was moved))
        (let ((inhibit-message t)) (indent-region (point-min) (point-max)))
        (let ((after (split-string (buffer-string) "\n"))
              (line 0))
          (setq total (+ total (length before)) files (1+ files))
          (cl-loop for b in before for a in after
                   do (setq line (1+ line))
                   unless (string= a b)
                   do (setq moved (1+ moved))
                   and when ernest-reindent-show
                   do (message "%s:%d: %d -> %d |%s"
                               (file-name-nondirectory (car source)) line
                               (- (length b) (length (string-trim-left b)))
                               (- (length a) (length (string-trim-left a)))
                               (string-trim-left a))))
        (unless (= was moved) (setq dirty (1+ dirty))))))
  (message "%d of %d lines moved, %d of %d files touched" moved total dirty files)
  (kill-emacs (if (zerop moved) 0 1)))

;;; reindent.el ends here
