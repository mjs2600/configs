;;; harper.el --- Shared prose checks for Spacemacs and Doom -*- lexical-binding: t; -*-

(defconst mjs/commit-message-pattern (rx "/" (or "COMMIT_EDITMSG" "MERGE_MSG") string-end))
;; Give plain Git invocations a fallback when Magit hasn't set a major mode.
(add-to-list 'auto-mode-alist (cons mjs/commit-message-pattern 'text-mode) t)

(with-eval-after-load 'lsp-mode
  (add-to-list 'lsp-language-id-configuration (cons mjs/commit-message-pattern "git-commit"))
  ;; Run alongside the normal language server in source buffers.
  (lsp-register-client
   (make-lsp-client
    :server-id 'harper-ls
    :new-connection (lsp-stdio-connection '("harper-ls" "--stdio"))
    :add-on? t
    :activation-fn (lsp-activate-on
                    "markdown" "org" "plaintext" "git-commit" "latex" "tex" "html"
                    "c" "cpp" "elixir" "go" "haskell" "java" "javascript" "javascriptreact"
                    "lua" "python" "ruby" "rust" "shellscript" "terraform" "hcl" "toml"
                    "typescript" "typescriptreact"))))

(defun mjs/start-harper ()
  "Check local prose files without prompting to import a project."
  (when (and buffer-file-name
             (not (file-remote-p buffer-file-name))
             (memq major-mode '(text-mode markdown-mode markdown-ts-mode gfm-mode org-mode))
             (executable-find "harper-ls")
             (require 'lsp-mode nil t))
    (setq-local lsp-auto-guess-root t
                lsp-enable-file-watchers nil
                lsp-enabled-clients '(harper-ls))
    (lsp-deferred)))

(add-hook 'text-mode-hook #'mjs/start-harper)
