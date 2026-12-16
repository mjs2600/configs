# Linked as ~/Code/justfile. A nearer justfile always takes precedence.
set positional-arguments

default:
    @just --list

# Pass --python or --rust first in a mixed project.
[no-cd]
test *args:
    @python3 "$HOME/configs/scripts/project_tasks.py" test "$@"

[no-cd]
lint *args:
    @python3 "$HOME/configs/scripts/project_tasks.py" lint "$@"

[no-cd]
fmt *args:
    @python3 "$HOME/configs/scripts/project_tasks.py" fmt "$@"

[no-cd]
check *args:
    @python3 "$HOME/configs/scripts/project_tasks.py" check "$@"

[no-cd]
coverage *args:
    @python3 "$HOME/configs/scripts/project_tasks.py" coverage "$@"

[no-cd]
run *args:
    @python3 "$HOME/configs/scripts/project_tasks.py" run "$@"
