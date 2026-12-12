# Configuration and custom checks

Upstream: [Configuring KubeLinter](https://github.com/stackrox/kube-linter/blob/main/docs/configuring-kubelinter.md).

## Which file is which

| File | Role |
| --- | --- |
| `.kube-linter.yaml` | Team policy. Auto-loaded from the repo root. Used by `make lint-good` and the ready CI job. |
| `configs/defaults.yaml` | Built-in defaults, no custom checks. Used on `examples/bad` and `examples/ignore`. |
| `configs/no-defaults.yaml` | No built-ins. Add rules with `--include`. Used on `examples/optional`. |
| `configs/custom-lessons.yaml` | The custom checks alone, so a lesson is not buried under default findings. |
| `configs/cel.yaml` | One CEL check. CEL returns a string, not a boolean. |
| `configs/all-built-in.yaml` | `addAllBuiltIn: true`. Exploratory. The ready app is not written to pass it. |

Passing `--config` replaces discovery. It does not merge with `.kube-linter.yaml`.

## The two sections

`customChecks` are yours. They are included automatically.

`checks` controls the built-ins:

- `doNotAutoAddDefaults: true` starts from an empty built-in set. Same as `--do-not-auto-add-defaults`.
- `addAllBuiltIn: true` enables every built-in. It wins if both flags are true. Same as `--add-all-built-in`.
- `include` adds checks by name.
- `exclude` removes checks by name and wins over `include`.

```bash
kube-linter lint --do-not-auto-add-defaults --include privileged-container examples/ignore/unjustified.yaml
```

`--include` can be repeated. Names are the check names from `kube-linter checks list`, not template names. `image-pull-policy` is a template. The team check built on it is named `forbid-image-pull-always`.

## Team policy

`.kube-linter.yaml` keeps the defaults and adds:

**Custom**

- `required-label-app-name` — template `required-label`, key `app\.kubernetes\.io/name`
- `required-annotation-owner` — template `required-annotation`, key `company\.io/owner`, value is an email regex
- `deployment-minimum-three-replicas` — template `minimum-replicas`, `minReplicas: 3`, scope `Deployment` only, so Jobs are not required to have three replicas
- `forbid-nodeport-and-loadbalancer` — template `forbidden-service-types`. The built-in with the same idea is `exposed-services`, which is what `examples/optional/exposure` includes. The team file uses a custom name so the remediation text is ours.
- `forbid-image-pull-always` — template `image-pull-policy`
- `drop-sys-admin` — template `verify-container-capabilities`. Dropping `ALL` satisfies it.

**Extra built-ins** (`checks.include`)

`no-liveness-probe`, `no-readiness-probe`, `use-namespace`, `default-service-account`, `non-isolated-pod`, `read-secret-from-env-var`, `wildcard-in-rules`, `cluster-admin-role-binding`, `access-to-secrets`, `access-to-create-pods`, `dangling-networkpolicy`, `dangling-networkpolicypeer-podselector`, `dangling-horizontalpodautoscaler`, `dangling-ingress`, `hpa-minimum-three-replicas`.

`exclude` is empty. The moment a check is too noisy, add it there instead of deleting the manifest's fix. `exclude` is how you record an accepted exception for the whole repo. An annotation is how you record an exception for one object.

This file does not set `ignorePaths`. Ignoring `examples/bad/**` would also hide those files from `kube-linter lint examples/bad`, because the ignore list is part of the config, not part of the path you meant to skip. CI names the directories that must pass.

## Custom check shape

```yaml
customChecks:
  - name: required-annotation-owner
    template: required-annotation
    params:
      key: 'company\.io/owner'
      value: '[a-zA-Z0-9_.+-]+@[a-zA-Z0-9-]+\.[a-zA-Z0-9-.]+'
    remediation: Set company.io/owner to the email of the team that runs the object.
    scope:
      objectKinds:
        - Deployment
```

`scope` is optional. Without it, `required-annotation` applies to every object the template supports (`Any`). The replica check is scoped to `Deployment` so a Service in the same lint run is not evaluated. `kube-linter templates list` shows the parameters and the object kinds.

`remediation` is the text appended to the finding. Write it as the next step for the person reading CI logs.

Keys and values on `required-label` and `required-annotation` are regular expressions. Escape dots. The finding prints the pattern, which is how you notice a typo in the regex.

## CEL

Template key: `cel-expression`. Variables: `object` (the object being linted) and `objects` (everything in the run). Both are maps produced from the JSON form of the object, so a Deployment's containers are at `object.spec.template.spec.containers`, and `object.spec.replicas` is the Deployment replica count.

Return a string:

```yaml
params:
  check: |
    object.kind == "Deployment" && has(object.spec.replicas) && object.spec.replicas < 3
      ? "spec.replicas must be at least 3"
      : ""
```

Use CEL when no template fits. Prefer a template when one does. Templates already know which fields matter and how to word the finding.

## Ignoring one object

```yaml
metadata:
  annotations:
    ignore-check.kube-linter.io/<check-name>: "why this object is an exception"
```

`<check-name>` is the check name, including a custom check name. `kube-linter.io/ignore-all` skips every check on that object. See `examples/ignore` and the walkthrough.

## Ignore paths

```yaml
checks:
  ignorePaths:
    - examples/generated/**
```

Globs use `**`. The CLI form is `--ignore-paths`. This repo leaves the list empty on purpose.
