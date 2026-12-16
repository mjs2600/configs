;;; shortcuts.el --- Shared shortcuts for Spacemacs and Neovim -*- lexical-binding: t; -*-

(defun mjs/shortcuts ()
  (interactive)
  (find-file "~/configs/SHORTCUTS.md"))

(defun mjs/switch-project ()
  "Offer the same repositories and worktrees as tmux, in zoxide order."
  (interactive)
  (let ((projects (process-lines (expand-file-name "~/.tmux/project") "--list")))
    (unless projects (user-error "No projects found under ~/Code"))
    (projectile-switch-project-by-name
     (file-name-as-directory (completing-read "Project: " projects nil t)))))

(defun mjs/notes-directory ()
  (let ((dir (expand-file-name "~/Notes/")))
    (unless (file-directory-p dir) (user-error "No vault at ~/Notes"))
    dir))

(defun mjs/find-note ()
  (interactive)
  (let* ((default-directory (mjs/notes-directory))
         (notes (process-lines "fd" "--type" "f" "-e" "md" "-e" "markdown")))
    (unless notes (user-error "No Markdown notes found"))
    (find-file (completing-read "Note: " notes nil t))))

(defun mjs/search-notes ()
  (interactive)
  (spacemacs/helm-files-do-rg (mjs/notes-directory)))

(defun mjs/markdown-keys ()
  "Use language server navigation for both project links and note links."
  (visual-line-mode 1)
  (evil-local-set-key 'normal (kbd "gd") #'lsp-find-definition)
  (evil-local-set-key 'normal (kbd "gr") #'lsp-find-references)
  (evil-local-set-key 'normal (kbd "]d") #'flycheck-next-error)
  (evil-local-set-key 'normal (kbd "[d") #'flycheck-previous-error))

(defun mjs/rust-test-module ()
  "Run the current Cargo target or filter tests by the conventional module path."
  (interactive)
  (require 'rustic-cargo)
  (let* ((root (or (locate-dominating-file buffer-file-name "Cargo.toml")
                   (user-error "No Cargo.toml for this file")))
         (file (file-relative-name buffer-file-name root)))
    (cond
     ((equal file "src/lib.rs") (rustic-cargo-test-run "--lib"))
     ((equal file "src/main.rs") (rustic-cargo-test-run "--bins"))
     ((string-match "^tests/\\([^/]+\\)\\.rs$" file)
      (rustic-cargo-run-test (list "--test" (match-string 1 file))))
     ((string-prefix-p "src/" file)
      (let* ((stem (string-remove-suffix "/mod" (file-name-sans-extension (substring file 4))))
             (module (string-replace "/" "::" stem)))
        (rustic-cargo-run-test (concat module "::"))))
     (t (user-error "No conventional Cargo module for %s" file)))))

(defun mjs/rust-failed-tests ()
  "Collect test names from the Nextest summary without recording test output on disk."
  (let (names)
    (save-excursion
      (goto-char (point-min))
      (while (re-search-forward
              (rx line-start (* space) "FAIL" (+ space) "[" (+ (not (any "]"))) "]"
                  (+ space) (? "(" (+ digit) "/" (+ digit) ")" (+ space))
                  (+ (not space)) (+ space) (group (+ nonl)) line-end)
              nil t)
        (push (match-string-no-properties 1) names)))
    (delete-dups names)))

(defun mjs/rust-retry ()
  (interactive)
  (require 'rustic-cargo)
  (let ((buffer (get-buffer rustic-test-buffer-name))
        (root (projectile-project-root)))
    (unless (and buffer root (file-in-directory-p (buffer-local-value 'default-directory buffer) root))
      (user-error "No Rust test results for this project"))
    (let ((names (with-current-buffer buffer (mjs/rust-failed-tests))))
      (unless names (user-error "No failed Nextest tests found"))
      (rustic-cargo-run-test (append '("--" "--exact") names)))))

(defun mjs/install-shortcuts ()
  "Keep existing application prefixes, toggle keys and quit commands available."
  (spacemacs/set-leader-keys
    "fk" #'mjs/shortcuts
    "fo" #'mjs/find-note
    "pp" #'mjs/switch-project
    "pf" #'projectile-find-file
    "ps" #'spacemacs/helm-project-do-rg
    "qS" #'spacemacs/layout-switch-to)
  ;; Some layers use application keys as prefixes, e.g. SPC a e for email.
  (dolist (binding '(("ab" . copilot-mode)
                     ("aa" . copilot-chat-display)
                     ("aq" . copilot-chat-custom-prompt-mini-buffer)
                     ("ae" . copilot-chat-explain)
                     ("aR" . copilot-chat-review)
                     ("af" . copilot-chat-fix)
                     ("ao" . copilot-chat-optimize)
                     ("ad" . copilot-chat-doc)
                     ("at" . copilot-chat-test)))
    (unless (lookup-key spacemacs-default-map (kbd (car binding)))
      (spacemacs/set-leader-keys (car binding) (cdr binding))))
  (dolist (mode '(markdown-mode gfm-mode markdown-ts-mode))
    (add-hook (intern (concat (symbol-name mode) "-hook")) #'mjs/markdown-keys)
    (spacemacs/set-leader-keys-for-major-mode mode
      "ss" #'imenu
      "so" #'mjs/search-notes
      "uw" #'visual-line-mode
      "us" #'flyspell-mode))
  (dolist (mode '(python-mode python-ts-mode))
    (spacemacs/set-leader-keys-for-major-mode mode
      "tt" #'spacemacs/python-test-one
      "tm" #'spacemacs/python-test-module
      "ta" #'spacemacs/python-test-all
      "tr" #'spacemacs/python-test-last-failed
      "tl" #'spacemacs/python-test-last))
  (setq rustic-cargo-test-runner 'nextest)
  (spacemacs/set-leader-keys-for-major-mode 'rustic-mode
    "tt" #'rustic-cargo-current-test
    "ta" #'rustic-cargo-test-run
    "tm" #'mjs/rust-test-module
    "tr" #'mjs/rust-retry))
