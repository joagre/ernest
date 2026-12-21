;;; editing.el --- What the mode gives beyond color and indentation  -*- lexical-binding: t; -*-

;; Moving over declarations, `imenu', naming the declaration point is in,
;; and the regexp `M-x compile' reads `ern build' with.  Run from `editors/emacs/':
;;
;;     emacs -Q -batch -l test/editing.el

;;; Code:

(require 'compile)
(require 'imenu)
(add-to-list 'load-path (expand-file-name "."))
(require 'ernest-mode)
(load (expand-file-name "test/check.el") nil t)

(with-temp-buffer
  (insert-file-contents "../../src/stdlib/list.ern")
  (ernest-mode)
  ;; the declaration point is in, from the middle of a body
  (goto-char (point-min))
  (search-forward "head :: rest -> if index == 0")
  (ernest-test-want "the declaration at the cursor" (ernest-current-defun) "get")
  ;; C-M-a from there lands on its own line
  (ernest-beginning-of-defun)
  (ernest-test-want "beginning-of-defun"
                    (buffer-substring (point) (+ (point) 18)) "export fn get(list")
  ;; C-M-a with a negative count moves forward, to the next declaration
  (save-excursion
    (ernest-beginning-of-defun -1)
    (ernest-test-want "beginning-of-defun -1"
                      (and (bolp) (looking-at-p "export fn ")
                           (not (looking-at-p "export fn get(")))
                      t))
  ;; C-M-e stops before the next declaration's doc block
  (ernest-end-of-defun)
  (forward-line -1)
  (ernest-test-want "end-of-defun" (string-trim (thing-at-point 'line t)) "}")
  ;; imenu finds every exported function
  (let* ((index (let ((imenu-generic-expression ernest-imenu-generic-expression))
                  (imenu--generic-function ernest-imenu-generic-expression)))
         (names (mapcar #'car (cdr (assoc "Function" index)))))
    (dolist (want '("get" "map" "sort" "forEach"))
      (unless (member want names)
        (ernest-test-fail "imenu has no %s" want)))))

;; an operator a type declares is a declaration like any other, report
;; §4.8 and Appendix A's DeclName
(with-temp-buffer
  (insert-file-contents "../../src/stdlib/int.ern")
  (ernest-mode)
  (goto-char (point-min))
  (search-forward "export fn Int.+(")
  (end-of-line)
  (ernest-test-want "the declaration at an operator" (ernest-current-defun) "Int.+")
  (let* ((index (imenu--generic-function ernest-imenu-generic-expression))
         (names (mapcar #'car (cdr (assoc "Function" index)))))
    (dolist (want '("Int.+" "Int.-" "abs"))
      (unless (member want names)
        (ernest-test-fail "imenu has no %s" want)))))

;; a raw string's line in column zero is not a declaration, though it
;; opens with `fn'
(with-temp-buffer
  (insert "let usage = `ern file.erc\nfn fake() = 1\n`\n\nfn real(x : Int) : Int =\n"
          "    x\n")
  (ernest-mode)
  (goto-char (point-max))
  (ernest-test-want "the declaration after a raw string" (ernest-current-defun) "real")
  (ernest-beginning-of-defun 2)
  (ernest-test-want "C-M-a over a raw string" (looking-at-p "let usage") t)
  (goto-char (point-min))
  (ernest-end-of-defun)
  (ernest-test-want "C-M-e over a raw string" (line-number-at-pos) 4)
  (let ((names (mapcar #'car (cdr (assoc "Function" (imenu--generic-function
                                                      ernest-imenu-generic-expression))))))
    (ernest-test-want "imenu over a raw string" names '("real"))))

;; an alias, `type alias' and its name (report §3.12), is named by its
;; name, and imenu lists it with the types (docs/design/emacs_mode.md)
(with-temp-buffer
  (insert "export type alias Pair(a) = #(a, a)\n\ntype Quiet\n\nfn f() =\n    1\n")
  (ernest-mode)
  (goto-char (point-min))
  (end-of-line)
  (ernest-test-want "the declaration at an alias" (ernest-current-defun) "Pair")
  (let ((names (mapcar #'car (cdr (assoc "Type" (imenu--generic-function
                                                  ernest-imenu-generic-expression))))))
    (ernest-test-want "imenu's types" names '("Pair" "Quiet"))))

;; a `use' is no declaration (report §4.2, Appendix A): imenu lists none,
;; and declaration movement passes over it
(with-temp-buffer
  (insert "//! A module.\n\nuse Net.Http\nuse Lib.Box\n\nfn get() =\n    Http.get(Box.open())\n")
  (ernest-mode)
  (goto-char (point-min))
  (search-forward "use Lib")
  (ernest-test-want "the declaration at a use" (ernest-current-defun) nil)
  (goto-char (point-max))
  (ernest-test-want "C-M-a past the uses" (ernest-beginning-of-defun 2) nil)
  (ernest-test-want "C-M-a stops at no use" (point) (point-min))
  (goto-char (point-min))
  (ernest-beginning-of-defun -1)
  (ernest-test-want "C-M-a -1 over the uses" (looking-at-p "fn get") t)
  (let ((index (imenu--generic-function ernest-imenu-generic-expression)))
    (ernest-test-want "imenu over the uses" (mapcar #'car (cdr (assoc "Function" index)))
                      '("get"))
    (ernest-test-want "imenu's kinds over the uses" (mapcar #'car index) '("Function"))))

;; a doc block with blank lines and a comment among its lines is one
;; block, which belongs to the declaration after it: C-M-e stops before
;; it (report §2.2)
(with-temp-buffer
  (insert "fn f() =\n    1\n\n/// G.\n\n// a note\n/// More.\n\nfn g() =\n    2\n")
  (ernest-mode)
  (goto-char (point-min))
  (ernest-end-of-defun)
  (ernest-test-want "C-M-e before a doc block with blank lines" (line-number-at-pos) 3))

;; M-j continues a doc comment, `///' and a module's `//!' alike, and
;; M-q fills one under its own opener (report §2.2)
(dolist (opener '("///" "//!"))
  (with-temp-buffer
    (ernest-mode)
    (insert opener " One.")
    (comment-indent-new-line)
    (insert "Two.")
    (ernest-test-want (format "M-j continues %s" opener) (buffer-string)
                      (format "%s One.\n%s Two." opener opener))
    (erase-buffer)
    (insert opener " " (mapconcat #'identity (make-list 30 "word") " ") "\n"
            "fn f() =\n    1\n")
    (goto-char (point-min))
    (fill-paragraph)
    (goto-char (point-min))
    (ernest-test-want (format "M-q fills %s" opener)
                      (and (looking-at-p (concat opener " word"))
                           (progn (forward-line 1) (looking-at-p (concat opener " word"))))
                      t)))

;; the diagnostic `ern build' prints, read the way `M-x compile' reads it
(let* ((entry (assq 'ernest compilation-error-regexp-alist-alist))
       (re (nth 1 entry))
       (line "/home/a person/src/ernest/src/stdlib/list.ern:2:13: [unknown-name] unknown name y"))
  (ernest-test-want "the error regexp is registered" (and entry t) t)
  (ernest-test-want "compilation-error-regexp-alist names it"
                    (and (memq 'ernest compilation-error-regexp-alist) t) t)
  (if (not (string-match re line))
      (ernest-test-fail "the error regexp does not match %S" line)
    (ernest-test-want "the file" (match-string 1 line)
                      "/home/a person/src/ernest/src/stdlib/list.ern")
    (ernest-test-want "the line" (match-string 2 line) "2")
    (ernest-test-want "the column" (match-string 3 line) "13"))
  ;; the source gutter under a diagnostic is not a file name
  (ernest-test-want "a gutter line" (string-match re "1 | fn f(a:1:2: x)") nil))

(ernest-test-finish "editing")

;;; editing.el ends here
