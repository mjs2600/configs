;;; tool-path.el --- Find mise tools in Emacs and its subprocesses -*- lexical-binding: t; -*-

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

(defun mjs/rust-toolchain ()
  "Honor project toolchains even when Emacs started in a different project."
  (unless (file-remote-p default-directory)
    (setq-local exec-path (copy-sequence exec-path)
                process-environment (copy-sequence process-environment))
    (mjs/use-mise-shims)
    ;; Temporary compilation buffers can lose the source buffer's exec-path.
    (setq-local rustic-cargo-bin (or (executable-find "cargo") "cargo")
                rustic-rustfmt-bin (or (executable-find "rustfmt") "rustfmt"))))

(add-hook 'rust-mode-hook #'mjs/rust-toolchain)
(add-hook 'rust-ts-mode-hook #'mjs/rust-toolchain)
