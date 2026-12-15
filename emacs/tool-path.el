;;; tool-path.el --- Find mise tools in Emacs and its subprocesses -*- lexical-binding: t; -*-

(defvar-local mjs/toolchain-label nil)
(add-to-list 'minor-mode-alist '(mjs/toolchain-label mjs/toolchain-label))

(defun mjs/use-mise-shims ()
  "Resolve tools in the working directory of each subprocess."
  (let* ((data (or (getenv "XDG_DATA_HOME") "~/.local/share"))
         (mise (or (getenv "MISE_DATA_DIR") (expand-file-name "mise" data)))
         (shims (expand-file-name "shims" mise)))
    (when (file-directory-p shims)
      ;; Emacs searches exec-path, while subprocesses search PATH.
      (setq exec-path (cons shims (remove shims exec-path)))
      (let ((dirs (split-string (getenv "PATH") path-separator t)))
        (setenv "PATH" (mapconcat #'identity (cons shims (remove shims dirs)) path-separator))))))

(defun mjs/gui-mise-path ()
  "Find newly installed tools even when the GUI cached an older shell PATH."
  (when (display-graphic-p) (mjs/use-mise-shims)))

(defun mjs/mise-current (tool)
  "Return the version mise selects for TOOL in this directory, if configured."
  (when-let* ((mise (executable-find "mise")))
    (ignore-errors (car (last (process-lines mise "current" tool))))))

(defun mjs/project-tools (tool label &optional environment)
  "Use local mise shims and show ENVIRONMENT or the selected TOOL version."
  (setq-local exec-path (copy-sequence exec-path)
              process-environment (copy-sequence process-environment))
  (mjs/use-mise-shims)
  (when-let* ((selection (or environment (mjs/mise-current tool))))
    (setq-local mjs/toolchain-label (format " %s:%s" label selection))))

(defun mjs/rust-toolchain ()
  "Honor project toolchains even when Emacs started in a different project."
  (unless (file-remote-p default-directory)
    (mjs/project-tools "rust" "Rust")
    ;; Temporary compilation buffers can lose the source buffer's exec-path.
    (setq-local rustic-cargo-bin (or (executable-find "cargo") "cargo")
                rustic-rustfmt-bin (or (executable-find "rustfmt") "rustfmt"))))

(add-hook 'rust-mode-hook #'mjs/rust-toolchain)
(add-hook 'rust-ts-mode-hook #'mjs/rust-toolchain)
