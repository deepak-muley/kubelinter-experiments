# Walkthrough

Run these from the repository root. `make lint-bad` and `make lint-good` are the same commands the scripts use.

## Default checks

```bash
kube-linter lint --config configs/defaults.yaml examples/bad/default/security.yaml
```

That Deployment pins a real image tag and sets CPU and memory, so those checks stay quiet. Everything else about the pod is hostile: privileged, host namespaces, `/etc`, the Docker socket, `NET_RAW`, and an unsafe sysctl. One object produces a pile of findings. That is the useful part. A clean-looking image tag does not make the pod safe.

The other files under `examples/bad/default` each aim at a smaller set, so you can see one idea at a time.

| File | Checks |
| --- | --- |
| `security.yaml` | `privileged-container`, `privilege-escalation-container`, `run-as-non-root`, `no-read-only-root-fs`, `host-network`, `host-pid`, `host-ipc`, `docker-sock`, `sensitive-host-mounts`, `drop-net-raw-capability`, `unsafe-sysctls` |
| `image-and-resources.yaml` | `latest-tag` (`nginx:latest` and untagged `nginx`), `unset-cpu-requirements`, `unset-memory-requirements` |
| `probes-and-ports.yaml` | `liveness-port`, `readiness-port`, `startup-port`, `ssh-port` |
| `selectors.yaml` | `mismatching-selector`, `dangling-service`, `invalid-target-ports` |
| `workload-config.yaml` | `duplicate-env-var`, `env-var-secret`, `deprecated-service-account-field` |
| `spread.yaml` | `no-anti-affinity` (fires at 2 replicas or more) |
| `pdb.yaml` | `pdb-min-available`, `pdb-max-unavailable`, `pdb-unhealthy-pod-eviction-policy` |
| `jobs.yaml` | `job-ttl-seconds-after-finished` (set it on a Job, do not set it on a CronJob's job template) |
| `missing-service-account.yaml` | `non-existent-service-account` |
| `extensions-v1beta1.yaml` | `no-extensions-v1beta` |

`latest-tag` blocks `:latest`, a name with no tag (`nginx`), and a registry path with no tag. `nginxinc/nginx-unprivileged:1.27.3` passes.

`env-var-secret` matches an environment **name** containing `secret` (any case) with a literal value, such as `DB_SECRET=hunter2`. Reading a Secret with `secretKeyRef` is a different check, `read-secret-from-env-var`, and it is off by default. See `examples/optional/secrets`.

`privileged: true` also fails `privilege-escalation-container`, even when `allowPrivilegeEscalation` is false. The ignore sample has to suppress both. See below.

```bash
make lint-bad
```

## Ready manifests

```bash
kube-linter lint examples/good/web
```

That directory is one app: Deployment, Service, ServiceAccount, Role, RoleBinding, ConfigMap, NetworkPolicy, PodDisruptionBudget, HorizontalPodAutoscaler, Job, and CronJob. It passes the built-in defaults and the team policy in `.kube-linter.yaml`.

Things the policy is actually checking, beyond the defaults:

- `app.kubernetes.io/name` on every object, and `company.io/owner` set to an email
- at least three replicas on Deployments
- liveness and readiness probes
- a namespace other than `default`
- a ServiceAccount that is not `default`, and that exists in the lint set
- ClusterIP only
- `imagePullPolicy` is not `Always`
- `SYS_ADMIN` is dropped (`drop: [ALL]` covers it)
- a NetworkPolicy selects the pods, and peer selectors name pods that exist
- the HPA targets the Deployment and its `minReplicas` is at least 3
- the PDB can still evict a pod (`minAvailable: 2` with 3 replicas) and sets `unhealthyPodEvictionPolicy`
- the Role only reads ConfigMaps. No wildcard, no Secret access, no `create` on pods

Lint the directory. `serviceAccountName: web` fails `non-existent-service-account` if you pass only `deployment.yaml`.

The container is `nginxinc/nginx-unprivileged:1.27.3` (uid 101, port 8080) with a read-only root filesystem and emptyDir volumes for the paths nginx writes. kube-linter does not start the container. A manifest can satisfy the linter and still crash at runtime if those mounts are wrong. The checks are static.

## Helm

```bash
kube-linter lint charts/web
```

Point at the directory that contains `Chart.yaml`. kube-linter renders the chart with `values.yaml` and lints the result. There is no `NOTES.txt`. A non-YAML template in `templates/` is a good way to produce a parse error you did not mean to teach.

The chart is the web Deployment, Service, ServiceAccount, NetworkPolicy, PDB, and HPA. It does not include the Job or the Role. Those are in the plain YAML so the batch and RBAC checks have something to look at.

## Kustomize

```bash
kube-linter lint kustomize/web
```

`kustomize/web/kustomization.yaml` sets `namespace`, `replicas`, and an `environment: prod` annotation, then lists the manifests under `resources/`. Those files are a copy of `examples/good/web`. After you change the plain YAML:

```bash
make sync-kustomize
kube-linter lint kustomize/web
```

Building an overlay whose `resources:` entries live outside that directory fails:

```text
file '…/examples/good/web/serviceaccount.yaml' is not in or below '…/kustomize/overlays/prod'
```

Keep the kustomization and the files it renders in one directory tree.

## Checks that are off by default

```bash
make lint-optional
```

Each directory is linted with `configs/no-defaults.yaml` and an explicit `--include`, so the output is that lesson and not the 30 default findings. The interesting ones:

| Directory | Include |
| --- | --- |
| `use-namespace` | `use-namespace` (`namespace: default`) |
| `default-service-account` | `default-service-account` |
| `ownership` | `required-label-owner`, `required-annotation-email` |
| `rbac` | `wildcard-in-rules`, `access-to-secrets`, `access-to-create-pods`, `cluster-admin-role-binding` |
| `dangling-ingress` | `dangling-ingress` |
| `dangling-hpa` | `dangling-horizontalpodautoscaler` |
| `networkpolicy` | `dangling-networkpolicy`, `dangling-networkpolicypeer-podselector`, `non-isolated-pod` |
| `replicas` | `minimum-three-replicas`, `hpa-minimum-three-replicas` |
| `exposure` | `exposed-services` (NodePort / LoadBalancer) |
| `secrets` | `read-secret-from-env-var` |
| `missing-config` | `env-value-from` |
| `probes` | `no-liveness-probe`, `no-readiness-probe` |
| `host-access` | `writable-host-mount`, `privileged-ports`, `unsafe-proc-mount`, `no-node-affinity` |

`access-to-secrets` and `access-to-create-pods` follow a **binding** to a subject. A Role with no RoleBinding is not access yet. The sample binds both roles.

`required-label-owner` wants a label named `owner`. `required-annotation-email` wants an annotation named `email`. The team policy does **not** use those two built-ins. It defines its own checks for `app.kubernetes.io/name` and `company.io/owner`. Same templates, different parameters.

`configs/all-built-in.yaml` turns on every built-in, including `schema-validation` (kubeconform, which downloads schemas). The ready manifests are not written to pass that whole set (`dnsconfig-options`, `sorted-keys`, `no-node-affinity`, `priority-class-name`, and others). Run it when you want the long report:

```bash
kube-linter lint --config configs/all-built-in.yaml examples/good/web
```

## Ignoring a check

```bash
kube-linter lint --config configs/defaults.yaml examples/ignore/unjustified.yaml
kube-linter lint --config configs/defaults.yaml examples/ignore/justified.yaml
kube-linter lint --config configs/defaults.yaml examples/ignore/ignore-all.yaml
```

Put the annotation on the object, not only on the pod template:

```yaml
metadata:
  annotations:
    ignore-check.kube-linter.io/privileged-container: "Needs privileged mode to program the NIC. Reviewed 2026-12-12."
    ignore-check.kube-linter.io/privilege-escalation-container: "privileged: true is reported as privilege escalation. Same exception."
```

The value should say why. Other checks still run. `justified.yaml` is otherwise hardened, so with those two annotations it is clean.

`kube-linter.io/ignore-all` skips every check on that object. `ignore-all.yaml` is a privileged `:latest` Deployment with no resources, and it lints clean. That is a footgun. Keep it for fixtures.

These files are linted with `configs/defaults.yaml`. The team policy would also ask for labels, probes, three replicas, and a NetworkPolicy, which hides the annotation lesson.

## Custom checks and CEL

```bash
make lint-custom
```

`configs/custom-lessons.yaml` is the custom half of the team policy with built-ins turned off, so each file fails one idea:

| File | Finding |
| --- | --- |
| `missing-owner.yaml` | no `app.kubernetes.io/name`, no `company.io/owner` email |
| `one-replica.yaml` | Deployment has 1 replica; the check is scoped to `Deployment` |
| `nodeport.yaml` | `forbid-nodeport-and-loadbalancer` |
| `pull-always.yaml` | `imagePullPolicy: Always` |

CEL is separate, in `configs/cel.yaml`. The expression must return a **string**. A non-empty string is the finding. An empty string passes. A boolean is an error (`expected string, got true`).

```yaml
check: |
  object.kind == "Deployment" && has(object.spec.replicas) && object.spec.replicas < 3
    ? "spec.replicas must be at least 3"
    : ""
```

`examples/custom/cel/low-replicas.yaml` returns the message. `examples/custom/cel/ok.yaml` returns `""`.

Label and annotation keys are regular expressions. Dots are escaped in the team policy (`app\.kubernetes\.io/name`) so the key is literal.
