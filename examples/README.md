# Examples

Lint a directory, not a single Deployment, when the check compares objects. Service selectors, ServiceAccounts, NetworkPolicies, HPAs, and PDBs are only visible if those objects are in the paths you pass.

| Command | Expect |
| --- | --- |
| `make lint-good` | Clean. Uses `.kube-linter.yaml`. |
| `make lint-bad` | Findings. Uses `configs/defaults.yaml` on `examples/bad/default`. |
| `make lint-optional` | Findings, one directory at a time, defaults turned off. |
| `make lint-ignore` | `justified.yaml` and `ignore-all.yaml` are clean. `unjustified.yaml` is not. |
| `make lint-custom` | Custom checks and CEL. |

From the repo root, kube-linter loads `.kube-linter.yaml` by itself. Pass `--config` when you want a different policy. `configs/defaults.yaml` is the built-in set with no custom checks. `configs/no-defaults.yaml` starts empty so `--include` is the whole policy.

The header comment on each manifest names the checks that file is there to trigger.
