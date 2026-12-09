# Contributing to Stand-Up Timer

Stand-Up Timer is a [Flutter] desktop application.

## Test

To test the application, run:

```shell
# Run tests
flutter test

# Analyze code
flutter analyze
```

## Build

To build the application locally, run:

```shell
flutter build linux
```

## Package

To package Stand-Up Timer, install [`snapcraft`][snapcraft] and run:

```shell
snapcraft pack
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
[pull request template]: .github/pull_request_template.md
[sign commits]: https://docs.github.com/en/authentication/managing-commit-signature-verification/signing-commits
[snapcraft]: https://github.com/canonical/snapcraft
