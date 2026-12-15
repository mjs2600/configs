;;; python-tools.el --- Python support shared by Spacemacs and Doom -*- lexical-binding: t; -*-

(defun mjs/gui-mise-path ()
  "Find newly installed tools even when the GUI cached an older shell PATH."
  (let* ((data (or (getenv "XDG_DATA_HOME") "~/.local/share"))
         (mise (or (getenv "MISE_DATA_DIR") (expand-file-name "mise" data)))
         (shims (expand-file-name "shims" mise)))
    (when (and (display-graphic-p) (file-directory-p shims))
      ;; Emacs searches exec-path, while subprocesses search PATH.
      (setq exec-path (cons shims (remove shims exec-path)))
      (let ((dirs (split-string (getenv "PATH") path-separator t)))
        (setenv "PATH" (mapconcat #'identity (cons shims (remove shims dirs)) path-separator))))))

(defvar-local mjs/python-environment nil)
(add-to-list 'minor-mode-alist '(mjs/python-environment mjs/python-environment))

;; lsp-mode's empty arrays override Ruff's default and project rule sets.
(with-eval-after-load 'lsp-ruff
  (setq lsp-ruff-lint-select nil
        lsp-ruff-lint-extend-select nil
        lsp-ruff-lint-ignore nil))

(defun mjs/ruff-filter (filename &rest args)
  "Pipe a temporary buffer through Ruff using FILENAME's project settings."
  (let ((command (append args (list "--force-exclude" "--stdin-filename" filename "-"))))
    (unless (equal 0 (apply #'call-process-region
                            (point-min) (point-max) "ruff" t '(t nil) nil command))
      (user-error "Ruff could not %s %s" (car args) filename))))

(defun mjs/ruff-format ()
  "Sort imports and format this buffer. Apply changes only if both steps succeed."
  (interactive)
  (save-restriction
    (widen)
    (let ((source (current-buffer))
          (filename buffer-file-name))
      (with-temp-buffer
        (insert-buffer-substring source)
        (mjs/ruff-filter filename "check" "--select=I001" "--fix-only" "--no-cache")
        (mjs/ruff-filter filename "format")
        (let ((formatted (current-buffer)))
          (with-current-buffer source (replace-buffer-contents formatted)))))))

(defun mjs/python-setup ()
  "Use the closest project environment without changing other buffers."
  (when (and buffer-file-name (not (file-remote-p buffer-file-name)))
    (let* ((root (locate-dominating-file buffer-file-name ".venv"))
           (venv (when root (expand-file-name ".venv" root)))
           (python (when venv (expand-file-name "bin/python" venv))))
      (when (and python (file-executable-p python))
        (setq-local process-environment (copy-sequence process-environment)
                    python-shell-interpreter python
                    mjs/python-environment
                    (format " Py:%s/.venv" (file-name-nondirectory (directory-file-name root))))
        (setenv "VIRTUAL_ENV" venv)))
    (setq-local python-pytest-executable "uv run --with pytest python -m pytest")
    (when (executable-find "ruff")
      (add-hook 'before-save-hook #'mjs/ruff-format nil t))
    (when (require 'lsp-mode nil t)
      (setq-local lsp-enabled-clients '(ty-ls ruff harper-ls)
                  lsp-auto-guess-root t)
      (lsp-deferred))))

(add-hook 'python-mode-hook #'mjs/python-setup)
(add-hook 'python-ts-mode-hook #'mjs/python-setup)
