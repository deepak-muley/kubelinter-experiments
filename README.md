# kube-linter experiments

Hands-on examples for [kube-linter](https://docs.kubelinter.io/#/) 0.8.3. The samples show the default checks, a team policy, custom checks, CEL, Helm, Kustomize, ignore annotations, and GitHub Actions.

kube-linter reads YAML, Helm charts, and Kustomize directories. It reports misconfiguration and exits non-zero. It does not apply anything to a cluster, and it does not scan container images for CVEs. Admission policies (Kyverno, Gatekeeper, or Pod Security Admission) are the runtime counterpart.

These lessons were run against kube-linter **0.8.3** (`brew install kube-linter`, release tag `v0.8.3`). A newer release can add checks that the ready manifests do not satisfy yet.

## Try it

```bash
brew install kube-linter
kube-linter version

make lint-bad     # default checks; findings are the point
make lint-good    # team policy; this must be clean
make check        # every lesson
```

`make lint-bad` loads `configs/defaults.yaml` so you see the built-in defaults, not the extra team rules. From this directory, a bare `kube-linter lint` loads `.kube-linter.yaml` automatically.

## Layout

| Path | What it is |
| --- | --- |
| `examples/good/web` | A small app that passes the team policy |
| `examples/bad/default` | One theme per file, caught by the default checks |
| `examples/optional` | Built-in checks that are off unless you `--include` them |
| `examples/custom` | Custom checks and a CEL rule |
| `examples/ignore` | Per-check ignore annotations, and `ignore-all` |
| `charts/web` | The same kind of app as a Helm chart |
| `kustomize/web` | Kustomize render of those manifests |
| `.kube-linter.yaml` | Team policy used by `make lint-good` and CI |
| `.github/workflows/kube-linter.yml` | Lesson suite plus `stackrox/kube-linter-action` |

## Docs

- [Install and CLI](docs/install-and-cli.md)
- [Walkthrough](docs/walkthrough.md)
- [Configuration and custom checks](docs/configuration.md)
- [Checks exercised here](docs/checks.md)
- [GitHub Actions](docs/github-actions.md)

Upstream docs: [https://docs.kubelinter.io/#/](https://docs.kubelinter.io/#/). Project: [stackrox/kube-linter](https://github.com/stackrox/kube-linter). Action: [stackrox/kube-linter-action](https://github.com/stackrox/kube-linter-action).

## A finding

```text
examples/bad/default/security.yaml: (object: demo/insecure apps/v1, Kind=Deployment) container "app" is privileged (check: privileged-container, remediation: Do not run your container as privileged unless it is required.)
```

The line is the file, the object, the check name, and a remediation. `make lint-bad` prints the full set (35 findings on the default samples).

## GitHub

This tree is meant for [github.com/deepak-muley/kubelinter-experiments](https://github.com/deepak-muley/kubelinter-experiments). CI is in `.github/workflows/kube-linter.yml`. Push to `main` or open a pull request and the lesson suite plus the GitHub Action both run.
