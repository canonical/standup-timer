# Contributing to Stand-Up Timer

Stand-Up Timer is a [Flutter] desktop application.

## Recommendations

### Just Recipes

[Just] recipes are provided to wrap common development operations.

You can install `just` as a snap:

```shell
sudo snap install --classic just
```

To see the recipes provided by this repository, run:

```shell
just help
```

### Pre-commit Hooks

[Pre-commit] hooks are provided to ensure the code you commit and push follows our requirements.

We recommend you install [prek], as it is faster than pre-commit.

You can install the pre-commit hooks with the following just recipe:

```shell
just install-hooks
```

To run all pre-commit hooks, run the following just recipe:

```shell
# just pre-commit [*args]
just pre-commit --all-files
```

### Workshop

This project includes a [Workshop] definition to set up a consistent, containerized development environment. Install the `workshop` snap:

```shell
# Requires lxd>=6.10 (channel latest/stable or 6/stable)
sudo snap install --classic workshop
```

Then you can launch the workshop and do your work within the container:

```shell
workshop launch

# Connect the desktop interface to run standup-timer from within the workshop
workshop connect standup-timer/flutter:desktop

# Run commands within the workshop
workshop exec -- just run

# Run an interactive terminal session within the workshop
workshop shell
```

> [!TIP]
> If you use VS Code, you can easily integrate Workshop into your workflow with the [Workshop VS Code extension].

## Test

### Lint

To analyze the code, run:

```shell
just analyze
```

> [!TIP]
> The provided pre-commit hooks will analyze your code automatically.

### Format

To format the code, run:

```shell
just format
```

> [!TIP]
> The provided pre-commit hooks will format your code automatically.

### Unit Tests

To test the application, run:

```shell
just test
```

## Build

To build the application locally, run:

```shell
just build
```

## Package

To package Stand-Up Timer, install [`snapcraft`][snapcraft] and run:

```shell
just snap
```

The above command will create a `standup-timer_*.snap` file, install it with
`snap`:

```shell
sudo snap install --dangerous ./standup-timer_*.snap
```

## Pull Requests

Please follow the [pull request template] provided by this repository.

### Commits

Make sure you have configured your git client to [sign commits].

### Canonical CLA

To contribute to Stand-Up Timer you must sign the [Canonical CLA] (Contributor License Agreement).

[canonical cla]: https://ubuntu.com/legal/contributors
[flutter]: https://flutter.dev/
[just]: https://github.com/casey/just
[pre-commit]: https://pre-commit.com/
[prek]: https://github.com/j178/prek
[pull request template]: .github/pull_request_template.md
[sign commits]: https://docs.github.com/en/authentication/managing-commit-signature-verification/signing-commits
[snapcraft]: https://github.com/canonical/snapcraft
[workshop]: https://github.com/canonical/workshop
[workshop vs code extension]: https://github.com/canonical/vscode-workshop
