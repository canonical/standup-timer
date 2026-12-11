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
