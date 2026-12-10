# Preface

Local development, checks, packaging, and contribution instructions and guidelines.

IMPORTANT: Read the `.kb/agents.md` file.

# Concepts

## Environment

- This is a Flutter/Dart desktop application (`pubspec.yaml`, `linux/`).
- `justfile` provides the supported command shortcuts.
- `.pre-commit-config.yaml` provides pre-commit hooks.
- `CONTRIBUTING.md` has contributor requirements.

## Just Recipes

IMPORTANT: Do not bypass just recipes that require confirmation `[confirm(...)]` with a `--yes` flag, escalate that confirmation before executing these recipes.

- `just help` lists the recipes available for the project.
- `just --usage <recipe>` provides usage information for a specific recipe.

Common recipes:

- `just install-hooks` installs the pre-commit hooks.
- `just pre-commit --all-files` runs all pre-commit hooks.
- `just test` runs unit tests with coverage.
- `just integration` runs the Flutter app integration tests. The tests use isolated mock shared preferences so they do not change saved user settings.
- `just analyze` analyzes the code.
- `just format` formats the code.
- `just run` runs the application.
- `just build` builds the Flutter package.
- `just snap` packages the Snap package.

Prefer `just` recipes over the underlying commands where possible. Recommend adding new recipes where necessary.

## CI

- `.github/workflows/test.yml` runs hooks and tests on pull requests and main.
- `.github/workflows/build.yml` builds Linux and snap artifacts and publishes the snap to beta from main.

## Pull Request

### Branch

Follow the [conventional branch](https://conventionalbranch.org/) specification for branch names.

### Commit

Follow the [conventional commits](https://www.conventionalcommits.org/en/v1.0.0/) specification for commits.

Ensure pre-commit hooks run and pass.

### Stack

The [official quick start](https://docs.github.com/en/pull-requests/get-started/stacked-prs-quickstart) is authoritative for installation and command behavior.

```
gh extension install github/gh-stack
```

Initialize the bottom branch, commit the base requirements, then add and commit one branch for each deliverable in dependency order:

```
gh stack init feature/reqs
# commit requirements/NNN-slug/requirements.md and durable knowledge-base decisions

gh stack add feature/storage
# implement and commit the first deliverable

gh stack add feature/api
# implement and commit the next deliverable

gh stack push
gh stack submit
gh stack view
```

`gh stack init` creates and checks out the bottom branch and uses the repository's default branch as its trunk. `gh stack add` creates the next layer on top of the current one. `gh stack submit` opens or updates every pull request with the correct base, and `gh stack view` confirms their order and links. Agents with access to GitHub's skill installer can also install the official integration with `gh skill install github/gh-stack`.
