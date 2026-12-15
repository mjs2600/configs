;;; emacs.el --- Check editor hooks in an isolated home -*- lexical-binding: t; -*-

(require 'cl-lib)
(cl-assert (memq #'mjs/start-harper text-mode-hook))
(cl-assert (memq #'mjs/python-setup python-mode-hook))
(cl-assert (memq #'mjs/python-setup python-ts-mode-hook))

(dolist (name '(".env" ".env.local" "credentials.json" "id_ed25519" "private.pem"))
  (let ((buffer-file-name name)) (cl-assert (mjs/copilot-sensitive-file-p))))

(let ((original (getenv "VIRTUAL_ENV"))
      (venv (expand-file-name "sample project/.venv")))
  (make-directory (expand-file-name "bin" venv) t)
  (make-symbolic-link (executable-find "python3") (expand-file-name "bin/python" venv))
  (with-temp-buffer
    (setq buffer-file-name (expand-file-name "sample project/example.py"))
    (python-mode)
    (cl-assert (equal (getenv "VIRTUAL_ENV") venv))
    (cl-assert (equal python-shell-interpreter (expand-file-name "bin/python" venv)))
    (cl-assert (string-prefix-p "uv run " python-pytest-executable))
    (cl-assert (not (mjs/copilot-sensitive-file-p)))
    (when (executable-find "ruff")
      (insert "import sys\nimport os\n\nx=1\n")
      (run-hooks 'before-save-hook)
      (cl-assert (equal (buffer-string) "import os\nimport sys\n\nx = 1\n"))
      ;; A syntax error must leave even the import order untouched.
      (erase-buffer)
      (insert "import sys\nimport os\n\nx = (\n")
      (let ((before (buffer-string)))
        (ignore-errors (mjs/ruff-format))
        (cl-assert (equal (buffer-string) before)))))
  (cl-assert (equal (getenv "VIRTUAL_ENV") original)))
