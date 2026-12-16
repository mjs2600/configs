# Run in the Ubuntu CI home with both the distribution and local mise installed.
set -l binary (command -s mise)
set -l shell_version (mise --version | string collect)
set -l external_version (command mise --version | string collect)
echo "Fish $version resolved $binary"
echo "Fish function: $shell_version"
echo "External command: $external_version"

test "$binary" = "$HOME/.local/bin/mise"; or exit 1
test "$shell_version" = "$external_version"; or exit 1
mise current ty; and mise current cargo-nextest
