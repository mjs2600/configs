;; -*- mode: emacs-lisp; lexical-binding: t -*-
;; This file is loaded by Spacemacs at startup.
;; It must be stored in your home directory.

(defun mjs/copilot-sensitive-file-p ()
  "Skip automatic suggestions in environment, credential, and key files."
  (and buffer-file-name
       (string-match-p
        (rx (or (seq string-start
                     (or (seq ".env" (or "." string-end)) (seq ".netrc" string-end)
                         (seq "credentials" (or "." "-" string-end))
                         "secret." "secrets." "id_rsa" "id_ed25519" "id_ecdsa"))
                (seq (or ".key" ".pem" ".p12") string-end)))
        (downcase (file-name-nondirectory buffer-file-name)))))

(defun mjs/copilot-servers ()
  "Configure both Copilot Chat and the MCP hub through the github-copilot layer."
  ;; Install the npm packages with `just emacs-mcp'.
  `(("filesystem"
     . (:command "npx"
        :args ("-y" "@modelcontextprotocol/server-filesystem"
               ,(expand-file-name "~/Code")
               ,(expand-file-name "~/configs")
               ,(expand-file-name "~/org"))))
    ("git" . (:command "npx" :args ("-y" "@cyanheads/git-mcp-server")))
    ("fetch" . (:command "npx" :args ("-y" "@kazuph/mcp-fetch")))
    ("sequential-thinking"
     . (:command "npx" :args ("-y" "@modelcontextprotocol/server-sequential-thinking")))))

(defun dotspacemacs/layers ()
  "Layer configuration:
This function should only modify configuration layer settings."
  (setq-default
   ;; Base distribution to use. This is a layer contained in the directory
   ;; `+distribution'. For now available distributions are `spacemacs-base'
   ;; or `spacemacs'. (default 'spacemacs)
   dotspacemacs-distribution 'spacemacs

   ;; Lazy installation of layers (i.e. layers are installed only when a file
   ;; with a supported type is opened). Possible values are `all', `unused'
   ;; and `nil'. `unused' will lazy install only unused layers (i.e. layers
   ;; not listed in variable `dotspacemacs-configuration-layers'), `all' will
   ;; lazy install any layer that support lazy installation even the layers
   ;; listed in `dotspacemacs-configuration-layers'. `nil' disable the lazy
   ;; installation feature and you have to explicitly list a layer in the
   ;; variable `dotspacemacs-configuration-layers' to install it.
   ;; (default 'unused)
   dotspacemacs-enable-lazy-installation 'unused

   ;; If non-nil then Spacemacs will ask for confirmation before installing
   ;; a layer lazily. (default t)
   dotspacemacs-ask-for-lazy-installation t

   ;; List of additional paths where to look for configuration layers.
   ;; Paths must have a trailing slash (i.e. "~/.mycontribs/")
   dotspacemacs-configuration-layer-path '()

   ;; List of configuration layers to load.
   dotspacemacs-configuration-layers
   `(
     (auto-completion :variables
                      auto-completion-return-key-behavior 'complete
                      auto-completion-tab-key-behavior 'cycle
                      auto-completion-complete-with-key-sequence-delay 0.1
                      auto-completion-minimum-prefix-length 2
                      auto-completion-idle-delay 0.2
                      auto-completion-enable-snippets-in-popup t
                      auto-completion-enable-help-tooltip t
                      auto-completion-use-company-box t
                      auto-completion-enable-sort-by-usage t)
     better-defaults
     emacs-lisp
     evil-commentary
     (git :variables
          git-magit-status-fullscreen t
          magit-diff-refine-hunk t
          git-enable-magit-todos-plugin t
          git-enable-magit-delta-plugin t)
     (github-copilot :variables
                     github-copilot-enable-commit-messages 'golem
                     github-copilot-mcp-servers (mjs/copilot-servers))
     (helm :variables
           helm-enable-auto-resize t
           helm-no-header t
           helm-use-fuzzy 'always
           helm-position 'bottom)
     (lsp :variables
          lsp-lens-enable t
          lsp-headerline-breadcrumb-enable t
          lsp-modeline-code-actions-enable t
          lsp-ui-doc-enable t
          lsp-ui-doc-show-with-cursor t
          lsp-ui-sideline-enable t
          lsp-ui-sideline-show-hover nil
          lsp-ui-sideline-show-code-actions t
          lsp-eldoc-enable-hover t
          lsp-signature-auto-activate t
          lsp-signature-render-documentation t)
     dap
     (markdown :variables
               markdown-live-preview-engine 'vmd
               markdown-command "pandoc")
     multiple-cursors
     (org :variables
          org-enable-roam-support t
          org-enable-roam-ui t
          org-enable-roam-protocol t
          org-enable-org-journal-support t
          org-enable-modern-support t
          org-enable-github-support t
          org-enable-hugo-support t
          org-enable-reveal-js-support t
          org-enable-epub-support t
          org-enable-notifications t
          org-enable-appear-support t
          org-enable-valign t
          org-enable-sticky-header t
          org-want-todo-bindings t)
     ,@(when (eq system-type 'darwin) '(osx))
     ;; The layer's server switch only supports pylsp and Pyright.
     ;; python-tools.el starts ty, Ruff, and Harper directly through lsp-mode.
     (python :variables
             python-backend nil
             python-enable-tools '(uv)
             python-auto-set-local-pyenv-version nil
             python-auto-set-local-pyvenv-virtualenv nil
             python-formatter 'ruff
             python-test-runner 'pytest)
     (shell :variables
            shell-default-shell 'vterm
            shell-default-term-shell (or (executable-find "zsh") shell-file-name)
            shell-default-height 30
            shell-default-position 'bottom
            shell-enable-smart-eshell t)
     (spell-checking :variables
                     spell-checking-enable-by-default nil
                     enable-flyspell-auto-completion t
                     spell-checking-enable-auto-dictionary t)
     (syntax-checking :variables
                      syntax-checking-enable-by-default t
                      syntax-checking-enable-tooltips t)
     (version-control :variables
                      version-control-diff-tool 'diff-hl
                      version-control-diff-side 'left
                      version-control-global-margin t)
     vinegar
     (treemacs :variables
               treemacs-use-follow-mode t
               treemacs-use-filewatch-mode t
               treemacs-use-collapsed-directories 3
               treemacs-use-git-mode 'deferred
               treemacs-use-icons-dired t
               treemacs-use-all-the-icons-theme t)
     ;; --- "Live in Emacs" layers ---
     ranger
     (ibuffer :variables ibuffer-group-buffers-by 'projects)
     pdf
     epub
     (elfeed :variables
             rmh-elfeed-org-files (list "~/org/elfeed.org")
             elfeed-enable-web-interface t
             elfeed-enable-goodies t)
     ,@(when (or (locate-library "mu4e") (executable-find "mu"))
         '((mu4e :variables
                 mu4e-installation-path
                 (seq-find #'file-directory-p
                           '("/opt/homebrew/share/emacs/site-lisp/mu/mu4e"
                             "/usr/share/emacs/site-lisp/mu4e"))
                 mu4e-enable-mode-line t
                 mu4e-enable-notifications t
                 mu4e-use-maildirs-extension t
                 mu4e-modeline-support t
                 mu4e-org-support t)))
     erc
     ;; web browsing inside Emacs (eww + xwidgets-webkit if compiled in)
     (chrome :variables chrome-exec-path 'eww)
     command-log
     (colors :variables colors-enable-rainbow-identifiers nil)
     finance
     html
     yaml
     csv
     ;; --- Languages I touch often ---
     (go :variables
         go-backend 'lsp
         go-format-before-save t
         gofmt-command "goimports"
         go-tab-width 4)
     (rust :variables
           rust-backend 'lsp
           ;; Spacemacs already starts lsp-mode for Rustic buffers.
           rustic-lsp-setup-p nil
           rustic-format-trigger 'on-save
           lsp-rust-analyzer-cargo-watch-command "clippy")
     (typescript :variables
                 typescript-backend 'lsp
                 typescript-linter 'eslint
                 typescript-fmt-on-save t
                 typescript-fmt-tool 'prettier)
     (javascript :variables
                 javascript-backend 'lsp
                 javascript-fmt-tool 'prettier
                 javascript-fmt-on-save t
                 js2-basic-offset 2
                 js-indent-level 2)
     (sql :variables
          sql-capitalize-keywords t
          sql-auto-indent t)
     (docker :variables
             docker-dockerfile-backend 'lsp)
     kubernetes
     (terraform :variables
                terraform-auto-format-on-save t
                terraform-backend 'lsp)
     restclient
     nginx
     (json :variables json-fmt-tool 'prettier json-fmt-on-save t)
     (lua :variables lua-backend 'lsp)
     ;; --- IDE-ish niceties ---
     prettier
     graphviz
     plantuml
     (themes-megapack :variables themes-megapack-extra-themes '(catppuccin))
     ;; --- Fun ---
     xkcd
     spotify)


   ;; Extra packages outside the layer system (none for now).
   dotspacemacs-additional-packages '()
   dotspacemacs-frozen-packages '()
   dotspacemacs-excluded-packages '(py-isort)
   dotspacemacs-install-packages 'used-only))

(defun dotspacemacs/init ()
  "Spacemacs settings — only the values I've changed from defaults.
See `~/.emacs.d/core/core-dotspacemacs.el' or DOCUMENTATION.org for the
full set of supported variables."
  (setq-default
   ;; Vim editing style with a few quality-of-life tweaks.
   dotspacemacs-editing-style '(vim :variables
                                    vim-style-enable-undo-region t
                                    vim-style-retain-visual-state-on-shift t
                                    vim-style-visual-line-move-text t
                                    vim-style-ex-substitute-global t)

   ;; Useful things to land on at startup.
   dotspacemacs-startup-lists '((recents . 10)
                                (projects . 10)
                                (agenda . 10)
                                (todos . 10)
                                (bookmarks . 7))

   ;; Doom themes first, Spacemacs as fallback. `SPC T n' cycles.
   dotspacemacs-themes '(doom-tokyo-night
                         doom-one
                         doom-gruvbox
                         catppuccin
                         spacemacs-dark
                         spacemacs-light)

   dotspacemacs-default-font '("JetBrainsMono Nerd Font"
                               :size 14.0
                               :weight normal
                               :width normal)

   ;; Persistent layouts (workspaces) auto-restore on startup.
   dotspacemacs-auto-resume-layouts t
   dotspacemacs-auto-generate-layout-names t

   ;; Relative line numbers in code, off in reading/UI buffers.
   dotspacemacs-line-numbers '(:relative t
                               :disabled-for-modes dired-mode
                                                   doc-view-mode
                                                   pdf-view-mode
                                                   eww-mode
                                                   elfeed-show-mode
                                                   org-mode)

   ;; Run as a daemon; emacsclient -nc attaches.
   dotspacemacs-enable-server t
   dotspacemacs-persistent-server t))

(defun dotspacemacs/user-env ()
  "Load environment variables from `~/.spacemacs.env'."
  (spacemacs/load-spacemacs-env)
  (mjs/gui-mise-path))

(defun dotspacemacs/user-init ()
  "Pre-layer initialization. Set things that must exist before packages load."
  ;; Homebrew GCC upgrades can change the path baked into Emacs's native compiler.
  (when (eq system-type 'darwin)
    (with-eval-after-load 'comp
      (dolist (lib (file-expand-wildcards
                    "/opt/homebrew/opt/gcc/lib/gcc/current/gcc/*/*/libemutls_w.a"))
        (add-to-list 'native-comp-driver-options
                     (concat "-L" (file-name-directory lib))))))

  (load "~/.config/harper/emacs.el" nil 'nomessage)
  (load "~/.config/emacs-tools/tool-path.el" nil 'nomessage)
  (load "~/.config/emacs-tools/python-tools.el" nil 'nomessage)
  (load "~/.config/emacs-tools/shortcuts.el" nil 'nomessage)

  ;; Rustic loads Org during startup. Batch Emacs has no background color
  ;; for Org Modern's label borders, which can interrupt Rust mode setup.
  (when noninteractive
    (advice-add 'org-modern-mode :override #'ignore))

  ;; Faster startup / snappier LSP.
  (setq gc-cons-threshold 100000000
        read-process-output-max (* 4 1024 1024))

  ;; macOS dired needs GNU ls for --group-directories-first.
  (when (and (eq system-type 'darwin)
             (executable-find "gls"))
    (setq insert-directory-program "gls"
          dired-use-ls-dired t))

  ;; Org locations -- set early so org/org-roam/agenda pick them up.
  (setq org-directory "~/org/"
        org-default-notes-file "~/org/inbox.org"
        org-agenda-files '("~/org/")
        org-roam-directory "~/org/roam/"
        org-roam-dailies-directory "journal/"))

(defun dotspacemacs/user-config ()
  "Post-layer user configuration."

  ;; --- General quality of life --------------------------------------------
  (setq-default
   indent-tabs-mode nil
   tab-width 2
   fill-column 100
   require-final-newline t)

  (setq inhibit-startup-screen t
        ring-bell-function 'ignore
        use-short-answers t
        confirm-kill-emacs nil
        create-lockfiles nil
        backup-by-copying t
        backup-directory-alist `((".*" . ,(locate-user-emacs-file "backups")))
        auto-save-file-name-transforms `((".*" ,(locate-user-emacs-file "auto-saves/") t))
        custom-file (locate-user-emacs-file "custom.el"))
  (when (file-exists-p custom-file) (load custom-file 'noerror))

  ;; Auto-revert buffers when files change on disk (great with magit / git pulls).
  (global-auto-revert-mode 1)
  (setq global-auto-revert-non-file-buffers t
        auto-revert-verbose nil)

  ;; Remember point in files / recent files / minibuffer history.
  (save-place-mode 1)
  (savehist-mode 1)
  (recentf-mode 1)
  (setq recentf-max-saved-items 500)

  ;; Smooth, mouse-friendly scrolling.
  (when (fboundp 'pixel-scroll-precision-mode)
    (pixel-scroll-precision-mode 1))

  ;; macOS sane modifiers.
  (when (eq system-type 'darwin)
    (setq mac-command-modifier 'meta
          mac-option-modifier 'super
          ns-pop-up-frames nil
          dired-use-ls-dired (and (executable-find "gls") t)))

  ;; --- Projectile: discover projects automatically ------------------------
  (with-eval-after-load 'projectile
    (setq projectile-project-search-path '("~/Code/" ("~/configs" . 0))
          projectile-enable-caching t
          projectile-sort-order 'recently-active)
    (projectile-mode 1))

  ;; --- Org: agenda + capture for daily-driver use -------------------------
  (with-eval-after-load 'org
    (setq org-startup-indented t
          org-hide-emphasis-markers t
          org-pretty-entities t
          org-log-done 'time
          org-log-into-drawer t
          org-todo-keywords
          '((sequence "TODO(t)" "NEXT(n)" "WAIT(w@/!)" "|" "DONE(d!)" "CANCELED(c@)"))
          org-capture-templates
          '(("t" "Task (inbox)" entry
             (file+headline "~/org/inbox.org" "Inbox")
             "* TODO %?\n  %U\n  %i\n  %a")
            ("n" "Note" entry
             (file+headline "~/org/notes.org" "Notes")
             "* %?\n  %U\n  %i")
            ("j" "Journal" entry
             (file+olp+datetree "~/org/journal.org")
             "* %?\n  %U\n  %i")
            ("l" "Link" entry
             (file+headline "~/org/inbox.org" "Links")
             "* %a %?\n  %U")
            ("m" "Meeting" entry
             (file+headline "~/org/meetings.org" "Meetings")
             "* MEETING %? :meeting:\n  %U")))
    (add-hook 'org-mode-hook #'visual-line-mode))

  ;; --- Magit: open in current window, fullscreen status -------------------
  (with-eval-after-load 'magit
    (setq magit-display-buffer-function
          #'magit-display-buffer-fullframe-status-v1
          magit-save-repository-buffers 'dontask))

  ;; --- Dired: a real file manager -----------------------------------------
  (with-eval-after-load 'dired
    (setq dired-kill-when-opening-new-dired-buffer t
          dired-listing-switches (if (or (eq system-type 'gnu/linux) (executable-find "gls"))
                                     "-aBhl --group-directories-first"
                                   "-ahl")
          dired-recursive-copies 'always
          dired-recursive-deletes 'always
          dired-dwim-target t)
    (add-hook 'dired-mode-hook #'dired-hide-details-mode))

  ;; --- vterm / eat: integrate shell with Emacs ----------------------------
  (with-eval-after-load 'vterm
    (setq vterm-max-scrollback 100000
          vterm-buffer-name-string "vterm: %s"))

  ;; --- eww (built-in browser) ---------------------------------------------
  (with-eval-after-load 'eww
    (setq eww-search-prefix "https://duckduckgo.com/html/?q="
          shr-use-fonts nil
          shr-max-image-proportion 0.6
          browse-url-browser-function 'eww-browse-url))

  ;; --- elfeed (RSS) -------------------------------------------------------
  (with-eval-after-load 'elfeed
    (setq elfeed-search-filter "@2-weeks-ago +unread"))

  ;; --- pdf-tools ----------------------------------------------------------
  (with-eval-after-load 'pdf-tools
    (pdf-loader-install))

  ;; --- Personal commands under SPC o --------------------------------------
  (spacemacs/declare-prefix "o" "user/own")
  (when (configuration-layer/layer-used-p 'mu4e)
    (spacemacs/set-leader-keys "om" #'mu4e))
  (spacemacs/set-leader-keys
    "oa" #'org-agenda
    "oc" #'org-capture
    "ot" #'org-todo-list
    "oe" #'elfeed
    "ob" #'eww
    "of" #'eww-open-file
    "od" #'dired
    "oj" #'org-journal-new-entry
    "or" #'org-roam-node-find
    "oR" #'org-roam-buffer-toggle
    "oi" #'org-roam-node-insert
    "ov" #'multi-vterm
    "os" #'scratch-buffer
    ;; quick layouts (workspaces)
    "olo" #'spacemacs/layout-switch-to
    "olw" #'persp-save-state-to-file
    "olr" #'persp-load-state-from-file)

  ;; Make `,' (major-mode leader) and `SPC m' fall back to nicer ergonomics.
  (setq evil-want-C-u-scroll t
        evil-want-C-i-jump t
        evil-respect-visual-line-mode t)

  ;; Persistent layouts: save/restore named layouts across sessions.
  (with-eval-after-load 'persp-mode
    (setq persp-autokill-buffer-on-remove 'kill-weak
          persp-auto-resume-time 1.0
          persp-auto-save-opt 1))

  ;; Spacemacs popwin: keep helm/magit/etc. in tidy popups.
  (with-eval-after-load 'popwin
    (push '("*helm-ag-edit*" :dedicated t :position bottom :stick t :height 0.4)
          popwin:special-display-config)
    (push '("*helpful*" :dedicated t :position right :width 0.4)
          popwin:special-display-config))

  ;; Treemacs: show on the left, follow current file.
  (with-eval-after-load 'treemacs
    (treemacs-follow-mode 1)
    (treemacs-filewatch-mode 1)
    (treemacs-fringe-indicator-mode 'always))

  ;; --- Window management: golden ratio when many splits -------------------
  (when (fboundp 'golden-ratio-mode)
    (golden-ratio-mode 1))

  ;; --- which-key tweaks ---------------------------------------------------
  (with-eval-after-load 'which-key
    (setq which-key-idle-delay 0.3))

  ;; --- GitHub Copilot integration -----------------------------------------
  (with-eval-after-load 'copilot
    (setq copilot-indent-offset-warning-disable t
          copilot-max-char 1000000
          copilot-idle-delay 0.2)

    ;; Disable Copilot in noisy / sensitive modes.
    (dolist (mode '(magit-status-mode
                    magit-revision-mode
                    magit-log-mode
                    vterm-mode
                    eshell-mode
                    minibuffer-mode
                    treemacs-mode
                    pdf-view-mode
                    elfeed-search-mode
                    elfeed-show-mode
                    mu4e-headers-mode
                    mu4e-view-mode))
      (add-to-list 'copilot-disable-predicates
                   `(lambda () (eq major-mode ',mode))))

    (add-to-list 'copilot-disable-predicates #'mjs/copilot-sensitive-file-p)

    ;; Leave normal indentation, snippet, and Org keys alone without a suggestion.
    (define-key copilot-completion-map (kbd "TAB") #'copilot-accept-completion)
    (define-key copilot-completion-map (kbd "<tab>") #'copilot-accept-completion)
    (define-key copilot-completion-map (kbd "M-n") #'copilot-next-completion)
    (define-key copilot-completion-map (kbd "M-p") #'copilot-previous-completion)
    (define-key copilot-completion-map (kbd "M-RET") #'copilot-accept-completion-by-line)
    (define-key copilot-completion-map (kbd "M-w") #'copilot-accept-completion-by-word)
    (define-key copilot-completion-map (kbd "C-g") #'copilot-clear-overlay))

  ;; Friendly leader bindings for Copilot under SPC $ (already declared by layer).
  (spacemacs/set-leader-keys
    "$$"  #'copilot-mode                     ;; toggle inline completions
    "$l"  #'copilot-login                    ;; sign-in flow
    "$d"  #'copilot-diagnose                 ;; diagnose connection
    "$i"  #'copilot-install-server           ;; (re)install LSP
    "$c"  #'copilot-chat-transient           ;; chat menu
    "$o"  #'copilot-chat-display             ;; open chat side window
    "$p"  #'copilot-chat-custom-prompt-mini-buffer
    "$e"  #'copilot-chat-explain             ;; explain region
    "$r"  #'copilot-chat-review              ;; code review
    "$f"  #'copilot-chat-fix                 ;; suggest a fix
    "$t"  #'copilot-chat-test                ;; generate tests
    "$D"  #'copilot-chat-doc                 ;; write docstring
    "$O"  #'copilot-chat-optimize            ;; optimize region
    "$x"  #'copilot-chat-custom-prompt-selection ;; custom prompt on region
    "$m"  #'mcp-hub                          ;; manage MCP servers
    "$k"  #'copilot-chat-kill-instance)

  (mjs/install-shortcuts)

  ;; --- Treesitter (Emacs 29+) ---------------------------------------------
  (when (and (fboundp 'treesit-available-p) (treesit-available-p))
    (setq treesit-font-lock-level 4)))


;; Do not write anything past this comment. This is where Emacs will
;; auto-generate custom variable definitions.
(defun dotspacemacs/emacs-custom-settings ()
  "Emacs custom settings.
This is an auto-generated function, do not modify its content directly, use
Emacs customize menu instead.
This function is called at the very end of Spacemacs initialization."
  (custom-set-variables
   '(package-selected-packages nil))
  (custom-set-faces))
