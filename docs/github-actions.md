# GitHub Actions

Workflow: `.github/workflows/kube-linter.yml`.

It runs on push to `main` or `master`, on pull requests, and on `workflow_dispatch` so you can start it from the Actions tab while learning. Three jobs:

| Job | What it proves |
| --- | --- |
| `lesson-suite` | Installs kube-linter `v0.8.3` and runs `scripts/check.sh check`. Same contract as `make check`. |
| `action-ready` | `stackrox/kube-linter-action` on the plain YAML, the Helm chart, and the Kustomize directory. A finding fails the job. |
| `action-findings` | The action on `examples/bad/default`. Findings are required. SARIF is uploaded for code scanning. |

Copy `action-ready` into an application repository. Point `directory` at your manifests and `config` at your policy. Do not point a blocking job at this repo's `examples/bad`. Those files are supposed to fail.

## Install the binary yourself

`lesson-suite` does this so CI matches `brew install kube-linter`:

```bash
curl -sSfL -o kube-linter.tar.gz \
  https://github.com/stackrox/kube-linter/releases/download/v0.8.3/kube-linter-linux.tar.gz
sudo tar -xzf kube-linter.tar.gz -C /usr/local/bin kube-linter
kube-linter version   # prints 0.8.3
```

The tag has a `v`. The version string does not. The action's `version` input is passed to the GitHub releases API as a tag, so it must be `v0.8.3`. `0.8.3` returns 404.

The tarball contains `LICENSE`, `README.md`, and `kube-linter` at the top level. Extract the binary only.

## The official action

[stackrox/kube-linter-action](https://github.com/stackrox/kube-linter-action) `v1.0.7` downloads the release and runs `kube-linter lint`. Inputs this repo uses:

| Input | Meaning |
| --- | --- |
| `directory` | One file or directory. Run the action again for a second path. |
| `config` | Optional. When set, discovery of `.kube-linter.yaml` does not also apply. |
| `format` | `plain` (default), `json`, or `sarif`. |
| `output-file` | Where stdout is copied. Create the directory first. `tee` does not create parent directories. |
| `version` | Release tag, for example `v0.8.3`. Default is the latest release. |

`action-ready` uses a matrix so the three ready paths stay one job definition. `fail-fast: false` lets you see all three results when one path regresses.

Plain format is what you read in the job log. SARIF is what GitHub code scanning ingests.

## SARIF and a job that is supposed to fail

`action-findings` scans `examples/bad/default` with `configs/defaults.yaml` and `format: sarif`.

`continue-on-error: true` is a **step** key, next to `uses` and `with`. It is not an input of the action. The official sample is easy to mis-indent. Under `with:`, GitHub rejects it as an unexpected input.

The scan step's outcome is `failure` when kube-linter finds issues. `continue-on-error` lets the upload run anyway. The following step then requires that outcome:

```yaml
- name: Confirm the bad samples are still caught
  if: always()
  run: |
    if [[ "${{ steps.bad-scan.outcome }}" != "failure" ]]; then
      echo "examples/bad/default produced no findings."
      exit 1
    fi
```

A green `action-findings` job means the bad samples are still bad. A red job means they unexpectedly passed, or the action crashed before it could lint.

GitHub's `shell: bash` is invoked with `pipefail`. That matters because the action pipes kube-linter into `tee`. Without `pipefail`, `tee` would hide kube-linter's exit code and a blocking scan would go green. Do not switch that step to `sh`.

Stdout for `--format sarif` is the SARIF document. The `Error: found N lint errors` line is stderr, so it shows in the log and is not prepended to the file.

## Code scanning

`github/codeql-action/upload-sarif@v4` needs `security-events: write`. The workflow sets that on `action-findings` only.

Public repositories can show the alerts under Security → Code scanning. Private repositories need GitHub Advanced Security, otherwise the upload fails. The upload step is `continue-on-error: true` so a missing code-scanning entitlement does not hide the lesson. The assertion above still runs (`if: always()`).

`category: kube-linter-bad-samples` keeps this report distinct if you later upload another SARIF file from the ready manifests.

The official action sample writes SARIF to `../results` because older `upload-sarif` releases searched that directory by default. This workflow sets `sarif_file: results/kube-linter-bad.sarif` and keeps the file inside the workspace.

## What not to lint in the blocking job

`kube-linter lint .` from the repo root fails. `examples/bad`, `examples/optional`, and most of `examples/custom` are intentional findings, and `.kube-linter.yaml` does not ignore them.

The blocking paths are:

- `examples/good/web`
- `charts/web`
- `kustomize/web`

That is `make lint-good` and the `action-ready` matrix.

## Local command that matches CI

```bash
make check
```

`lesson-suite` runs that script after installing the Linux binary of tag `v0.8.3`. When a sample and the docs disagree, fix the sample or the doc and let this job fail until they match.
