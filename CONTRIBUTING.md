# Contributing to Stand-Up Timer

Stand-Up Timer is a [Flutter] desktop application.

## Recommendations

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

[flutter]: https://flutter.dev/
[snapcraft]: https://github.com/canonical/snapcraft
[workshop]: https://github.com/canonical/workshop
[workshop vs code extension]: https://github.com/canonical/vscode-workshop
