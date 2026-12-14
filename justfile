[doc('Describe usage and list the available recipes.')]
help:
    @echo '{{ BOLD }}Canonical Stand-Up Timer Project{{ NORMAL }}'
    @echo
    @just --list --unsorted
    @echo
    @echo 'To see specific usage of a recipe, run {{ CYAN }}just --usage <recipe>{{ NORMAL }}.'

pre-commit := `command -v prek || echo pre-commit`

[doc('Install pre-commit hooks.')]
install-hooks:
    @{{ pre-commit }} install --overwrite

alias prek := pre-commit

[doc('Run pre-commit hooks.')]
[positional-arguments]
pre-commit *args:
    @{{ pre-commit }} run "$@"

[confirm('Install dependencies?')]
[doc('Install project dependencies.')]
setup:
    sudo apt-get update
    sudo apt-get install -y clang cmake ninja-build libgtk-3-dev libstdc++-12-dev
    sudo snap install --classic flutter

[doc('Run unit tests.')]
[positional-arguments]
test *args="--coverage":
    @flutter test "$@"

[doc('Run integration tests.')]
[positional-arguments]
integration *args:
    @flutter test integration_test "$@"

[doc('Run build command.')]
[positional-arguments]
build *args="linux":
    @flutter build "$@"

[doc('Clean the build artifacts.')]
clean:
    @flutter clean

[doc('Run the application.')]
[positional-arguments]
run *args:
    @flutter run "$@"

[doc('Analyze the code.')]
analyze: (pre-commit "--all-files" "flutter-analyze")

[doc('Format the code.')]
format: (pre-commit "--all-files" "dart-format")

[doc('Package snap.')]
[positional-arguments]
snap *args:
    @snapcraft pack "$@"
