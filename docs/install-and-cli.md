# Install and CLI

Upstream install notes: [kube-linter README](https://github.com/stackrox/kube-linter#installing-kubelinter). Usage: [Using KubeLinter](https://github.com/stackrox/kube-linter/blob/main/docs/using-kubelinter.md).

## macOS with Homebrew

```bash
brew install kube-linter
kube-linter version
```

This repo was written against **0.8.3**. CI downloads release tag `v0.8.3`. The CLI prints the version without the `v`.

Other installs, if you are not on Homebrew:

```bash
go install golang.stackrox.io/kube-linter/cmd/kube-linter@v0.8.3
docker pull stackrox/kube-linter:v0.8.3
```

## What the binary can do

```bash
kube-linter --help
kube-linter lint --help
kube-linter checks list
kube-linter templates list
```

`checks` are the named rules (`privileged-container`, `latest-tag`, …). `templates` are the implementations those rules are built from. A custom check is a template plus parameters, a name, and an optional scope.

## Lint paths

```bash
# one manifest
kube-linter lint examples/bad/default/spread.yaml

# a directory of YAML
kube-linter lint examples/good/web

# a Helm chart (the directory that contains Chart.yaml)
kube-linter lint charts/web

# a Kustomize directory (the directory that contains kustomization.yaml)
kube-linter lint kustomize/web
```

kube-linter renders Helm and Kustomize before it lints. Its Kustomize loader only reads files inside the directory you pass. An overlay that points at `../../somewhere-else` fails with "not in or below". `kustomize/web` is self-contained for that reason. `kustomize/web/resources` is a copy of `examples/good/web`. Refresh it with `make sync-kustomize` after you edit the plain YAML.

Several checks only work when related objects are linted together. A Service with no matching Deployment is `dangling-service`. A `serviceAccountName` with no ServiceAccount object is `non-existent-service-account`. Lint the app directory.

## Config discovery

If you do not pass `--config`, kube-linter looks in the **current working directory**, in order:

1. `.kube-linter.yaml`
2. `.kube-linter.yml`
3. the built-in defaults

It does not look next to the file you are linting. From this repo root, `kube-linter lint examples/good/web` uses the team policy. To see defaults on the bad samples:

```bash
kube-linter lint --config configs/defaults.yaml examples/bad/default
```

`--fail-if-no-objects-found` makes an empty directory a failure. `make lint-good` sets it so a path typo cannot look like a clean run.

## Output

Plain text is the default. JSON and SARIF go to stdout, and the "found N lint errors" line goes to stderr.

```bash
kube-linter lint --format json examples/bad/default/spread.yaml

mkdir -p results
kube-linter lint \
  --format sarif --output results/kube-linter.sarif \
  --format plain --output results/kube-linter.txt \
  examples/bad/default
```

Repeat `--format` and `--output` the same number of times. One `--format` with no `--output` prints to stdout. Mixing several formats on stdout is an error, because the streams would not parse.

`results/` is gitignored.

## Exit code

No findings: exit 0, and plain output says `No lint errors found!`.

Findings: exit 1. Scripts in this repo treat that exit code as the expected result for `examples/bad`, `examples/optional`, and most of `examples/custom`.
