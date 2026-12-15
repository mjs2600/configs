;;; python-tools.el --- Python support shared by Spacemacs and Doom -*- lexical-binding: t; -*-

;; lsp-mode's empty arrays override Ruff's default and project rule sets.
(with-eval-after-load 'lsp-ruff
  (setq lsp-ruff-lint-select nil
        lsp-ruff-lint-extend-select nil
        lsp-ruff-lint-ignore nil))

(defun mjs/ruff-filter (ruff filename &rest args)
  "Pipe a temporary buffer through Ruff using FILENAME's project settings."
  (let ((command (append args (list "--force-exclude" "--stdin-filename" filename "-"))))
    (unless (equal 0 (apply #'call-process-region
                            (point-min) (point-max) ruff t '(t nil) nil command))
      (user-error "Ruff could not %s %s" (car args) filename))))

(defun mjs/ruff-format ()
  "Sort imports and format this buffer. Apply changes only if both steps succeed."
  (interactive)
  (save-restriction
    (widen)
    (let ((source (current-buffer))
          (ruff (or (executable-find "ruff") (user-error "Ruff is unavailable")))
          (filename buffer-file-name))
      (with-temp-buffer
        (insert-buffer-substring source)
        (mjs/ruff-filter ruff filename "check" "--select=I001" "--fix-only" "--no-cache")
        (mjs/ruff-filter ruff filename "format")
        (let ((formatted (current-buffer)))
          (with-current-buffer source (replace-buffer-contents formatted)))))))

(defun mjs/python-venv ()
  "Prefer a local .venv and ignore a .venv inherited from another project."
  (let* ((root (locate-dominating-file buffer-file-name ".venv"))
         (local (when root (expand-file-name ".venv" root)))
         (active (when-let* ((path (getenv "VIRTUAL_ENV"))) (directory-file-name path))))
    (cond
     ((and local (file-executable-p (expand-file-name "bin/python" local))) local)
     ((and active (not (equal active "")) (not (equal (file-name-nondirectory active) ".venv"))
           (file-executable-p (expand-file-name "bin/python" active))) active))))

(defun mjs/python-setup ()
  "Use the closest project environment without changing other buffers."
  (when (and buffer-file-name (not (file-remote-p buffer-file-name)))
    (let* ((venv (mjs/python-venv))
           (label (when venv (file-relative-name venv (expand-file-name "../.." venv)))))
      (mjs/project-tools "python" "Py" label)
      (setenv "VIRTUAL_ENV" venv)
      (when venv (setq-local python-shell-interpreter (expand-file-name "bin/python" venv))))
    (setq-local python-pytest-executable "uv run --with pytest python -m pytest")
    (when (executable-find "ruff")
      (add-hook 'before-save-hook #'mjs/ruff-format nil t))
    (when (require 'lsp-mode nil t)
      (setq-local lsp-enabled-clients '(ty-ls ruff harper-ls)
                  lsp-auto-guess-root t)
      (lsp-deferred))))

(add-hook 'python-mode-hook #'mjs/python-setup)
(add-hook 'python-ts-mode-hook #'mjs/python-setup)
