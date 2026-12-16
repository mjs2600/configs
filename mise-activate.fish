# Fish runs the user conf.d file instead of a vendor script with the same name.
# Choose the binary before activation embeds its path in functions and hooks.
if test (uname) = Darwin
    fish_add_path --path --append /opt/homebrew/bin $HOME/.local/bin
else
    # On exec fish, restore the parent shell's base PATH before changing it.
    # Otherwise activation can undo our path change while replacing an old mise.
    if test "$MISE_SHELL" = fish; and test -x "$HOME/.local/bin/mise"
        "$HOME/.local/bin/mise" deactivate | source
    end
    fish_add_path --path --move --prepend $HOME/.local/bin
end

if command -q mise
    command mise activate fish | source
end
