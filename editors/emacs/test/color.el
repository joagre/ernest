;;; color.el --- What ernest-mode paints, and what it must not  -*- lexical-binding: t; -*-

;; Indentation can be measured against the repository; color cannot, so
;; it is pinned here: the face of one of each kind of token, and what
;; must not be painted.  Run from `editors/emacs/':
;;
;;     emacs -Q -batch -l test/color.el

;;; Code:

(add-to-list 'load-path (expand-file-name "."))
(require 'ernest-mode)
(load (expand-file-name "test/check.el") nil t)

(defconst ernest-color-sample "\
//! The module's doc block.
use Libsodium.SecretBox
use Net.Http
use
    Lib.Box

/// A list in order, smallest first.
type Shape = Dot | Circle(radius : Int)

// It isn't a string, and neither is what follows it.
//// A ruler, which is no doc comment.
export fn merge(left : List(a), right : List(a), less : (a, a) -> Bool) : List(a) =
    let tag = 'a';
    let name = \"circle\";
    let flag = true; /// refused after code, and no doc comment
    let note = 1; //! refused after code, a module's no more
    let size = 0x1F_2A;
    let big = 1.0e1_0;
    let upper = 0X1F;
    let raw = `C:\\`;
    merge(left, right)

export fn Int.<>(a : Int, b : Int) : Int = a

/* a note */ /// after a note, a doc comment as the lexer reads it
type Task = Task(needs : List(String), alias : String, done : Bool) derives compare
export abstract type Name = Name(String) derives equality
fn largest(list : List(a)) : Option(a) needs a.compare = List.last(list)
export type Quiet
export type alias Pair(a) = #(a, a)
export foreign type Pid
foreign fn self() : Pid = \"erlang:self/0\"
export let answer = 42
fn call(f : (Int) -> Int receiving m) : Int receiving m = f(1)
type Event = Event(kind : String, receiving : Int)
fn named(kind : Int, x : receiving) : receiving = if kind > 0 then receiving else x
let wrong = f(type, abstract, foreign, record.export)
let use = SecretBox.seal
fn gleam() = { use x <- f(); x }
"
  "A buffer holding one of everything the keywords claim to paint.")

(defun ernest-color-painted (text want)
  "Check that the first occurrence of TEXT, in its case, is painted WANT."
  (goto-char (point-min))
  (if (not (let ((case-fold-search nil)) (search-forward text nil t)))
      (ernest-test-fail "%-16s is not in the source" text)
    (let ((got (get-text-property (match-beginning 0) 'face)))
      (unless (eq got want)
        (ernest-test-fail "%-16s painted %s, wanted %s" text got want)))))

(with-temp-buffer
  (insert ernest-color-sample)
  (ernest-mode)
  (font-lock-ensure)
  (ernest-color-painted "/// A list" 'ernest-doc-comment-face)
  ;; a module's doc comment is painted as a doc comment is (report §2.2)
  (ernest-color-painted "//! The module" 'ernest-doc-comment-face)
  (ernest-color-painted "//! refused" 'font-lock-comment-delimiter-face)
  (ernest-color-painted "type" 'font-lock-keyword-face)
  (ernest-color-painted "Shape" 'font-lock-type-face)
  (ernest-color-painted "// It isn't" 'font-lock-comment-delimiter-face)
  (ernest-color-painted "//// A ruler" 'font-lock-comment-delimiter-face)
  (ernest-color-painted "/// refused" 'font-lock-comment-delimiter-face)
  (ernest-color-painted "merge" 'font-lock-function-name-face)
  (ernest-color-painted "List(a)" 'font-lock-type-face)
  (ernest-color-painted "->" 'font-lock-operator-face)
  (ernest-color-painted "'a'" 'font-lock-string-face)
  (ernest-color-painted "\"circle\"" 'font-lock-string-face)
  (ernest-color-painted "true" 'font-lock-constant-face)
  (ernest-color-painted "0x1F_2A" 'font-lock-constant-face)
  ;; an exponent's digits are grouped as any decimal's, report §2.5
  (ernest-color-painted "e1_0" 'font-lock-constant-face)
  ;; a block comment before `///' leaves it a doc comment (report §2.2)
  (ernest-color-painted "/// after a note" 'ernest-doc-comment-face)
  ;; an operator a type declares, report §4.8
  (ernest-color-painted "Int.<>" 'font-lock-type-face)
  (ernest-color-painted "<>(a" 'font-lock-function-name-face)
  ;; the prefix is lowercase, report §2.5
  (ernest-color-painted "0X1F" nil)
  (ernest-color-painted "`C:" 'font-lock-string-face)
  ;; `needs' and `derives' are words only where they stand (report
  ;; §2.4): a field named `needs' is no keyword
  (ernest-color-painted "needs :" nil)
  (ernest-color-painted "derives compare" 'font-lock-keyword-face)
  (ernest-color-painted "derives equality" 'font-lock-keyword-face)
  ;; a type with no constructor, declared without `=' (report §3.5)
  (ernest-color-painted "type Quiet" 'font-lock-keyword-face)
  (ernest-color-painted "Quiet" 'font-lock-type-face)
  (ernest-color-painted "needs a.compare" 'font-lock-keyword-face)
  ;; `alias' is a word after `type' alone (report §2.4, §3.12): a field
  ;; named `alias' is no keyword
  (ernest-color-painted "alias Pair" 'font-lock-keyword-face)
  (ernest-color-painted "Pair(a)" 'font-lock-type-face)
  (ernest-color-painted "alias :" nil)
  ;; `type', `abstract', `foreign' and `export' are reserved words,
  ;; painted by their spelling wherever they stand, and `receiving' is a
  ;; word only where it stands (report §2.4), and a name everywhere else
  (ernest-color-painted "abstract type" 'font-lock-keyword-face)
  (ernest-color-painted "export foreign" 'font-lock-keyword-face)
  (ernest-color-painted "foreign type Pid" 'font-lock-keyword-face)
  (ernest-color-painted "type Pid" 'font-lock-keyword-face)
  (ernest-color-painted "foreign fn self" 'font-lock-keyword-face)
  (ernest-color-painted "export let" 'font-lock-keyword-face)
  (ernest-color-painted "receiving m)" 'font-lock-keyword-face)
  (ernest-color-painted "receiving m =" 'font-lock-keyword-face)
  (ernest-color-painted "type, abstract" 'font-lock-keyword-face)
  (ernest-color-painted "abstract, foreign" 'font-lock-keyword-face)
  (ernest-color-painted "foreign, record" 'font-lock-keyword-face)
  (ernest-color-painted "export)" 'font-lock-keyword-face)
  (ernest-color-painted "receiving : Int" nil)
  (ernest-color-painted "kind > 0" nil)
  (ernest-color-painted "receiving) :" nil)
  (ernest-color-painted "receiving =" nil)
  (ernest-color-painted "receiving else" nil)
  ;; `use' is a word before its target alone (report §2.4, §4.2), and
  ;; the target is painted as any qualified name of type names
  (ernest-color-painted "use Libsodium" 'font-lock-keyword-face)
  (ernest-color-painted "Libsodium.SecretBox" 'font-lock-type-face)
  (ernest-color-painted "SecretBox\n" 'font-lock-type-face)
  (ernest-color-painted "use Net" 'font-lock-keyword-face)
  ;; and across a line break, which decides nothing (report §2.1); written
  ;; with the fix, which painted it on the target's line alone
  (ernest-color-painted "use\n" 'font-lock-keyword-face)
  (ernest-color-painted "use =" 'font-lock-variable-name-face)
  (ernest-color-painted "use x" nil)
  ;; neither the apostrophe in the comment above nor the backslash that
  ;; ends the raw string may leave the rest of the buffer inside a string
  (goto-char (point-min))
  (search-forward "merge(left, right)")
  (when (nth 3 (syntax-ppss (match-beginning 0)))
    (ernest-test-fail "the buffer was left in a string")))

(ernest-test-finish "color")

;;; color.el ends here
