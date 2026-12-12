# Checks exercised here

`kube-linter checks list` is the catalog for the binary you have installed. The tables below are the 0.8.3 checks this repo actually triggers, and where.

A check is either on by default or not. The team policy in `.kube-linter.yaml` keeps the defaults, adds the custom checks, and turns on the extra built-ins in the third table.

## On by default

Caught by `make lint-bad` (`examples/bad/default`).

| Check | Sample |
| --- | --- |
| `privileged-container` | `security.yaml` |
| `privilege-escalation-container` | `security.yaml` |
| `run-as-non-root` | `security.yaml` |
| `no-read-only-root-fs` | `security.yaml` |
| `host-network` | `security.yaml` |
| `host-pid` | `security.yaml` |
| `host-ipc` | `security.yaml` |
| `docker-sock` | `security.yaml` |
| `sensitive-host-mounts` | `security.yaml` (`/etc`, and a few other root paths) |
| `drop-net-raw-capability` | `security.yaml` |
| `unsafe-sysctls` | `security.yaml` |
| `latest-tag` | `image-and-resources.yaml` |
| `unset-cpu-requirements` | `image-and-resources.yaml` |
| `unset-memory-requirements` | `image-and-resources.yaml` |
| `liveness-port` | `probes-and-ports.yaml` |
| `readiness-port` | `probes-and-ports.yaml` |
| `startup-port` | `probes-and-ports.yaml` |
| `ssh-port` | `probes-and-ports.yaml` (container port 22/TCP) |
| `invalid-target-ports` | `selectors.yaml` (port name `Bad_Name`) |
| `mismatching-selector` | `selectors.yaml` |
| `dangling-service` | `selectors.yaml` |
| `duplicate-env-var` | `workload-config.yaml` |
| `env-var-secret` | `workload-config.yaml` |
| `deprecated-service-account-field` | `workload-config.yaml` |
| `no-anti-affinity` | `spread.yaml` |
| `pdb-min-available` | `pdb.yaml` |
| `pdb-max-unavailable` | `pdb.yaml` |
| `pdb-unhealthy-pod-eviction-policy` | `pdb.yaml` |
| `job-ttl-seconds-after-finished` | `jobs.yaml` |
| `non-existent-service-account` | `missing-service-account.yaml` |
| `no-extensions-v1beta` | `extensions-v1beta1.yaml` |

`sensitive-host-mounts` matches the host path, not the mount path. The patterns are `/`, `/boot`, `/dev`, `/etc`, `/lib`, `/proc`, `/sys`, and `/usr`. `/var/run/docker.sock` is `docker-sock`, not this check.

## Off by default, demonstrated under `examples/optional`

`make lint-optional` turns the defaults off and includes only the checks for that directory.

| Check | Sample |
| --- | --- |
| `use-namespace` | `use-namespace` |
| `default-service-account` | `default-service-account` |
| `required-label-owner` | `ownership` (label key `owner`) |
| `required-annotation-email` | `ownership` (annotation key `email`) |
| `wildcard-in-rules` | `rbac` |
| `access-to-secrets` | `rbac` (needs a binding) |
| `access-to-create-pods` | `rbac` (needs a binding) |
| `cluster-admin-role-binding` | `rbac` |
| `dangling-ingress` | `dangling-ingress` |
| `dangling-horizontalpodautoscaler` | `dangling-hpa` |
| `dangling-networkpolicy` | `networkpolicy` |
| `dangling-networkpolicypeer-podselector` | `networkpolicy` |
| `non-isolated-pod` | `networkpolicy` |
| `minimum-three-replicas` | `replicas` |
| `hpa-minimum-three-replicas` | `replicas` |
| `exposed-services` | `exposure` |
| `read-secret-from-env-var` | `secrets` |
| `env-value-from` | `missing-config` |
| `no-liveness-probe` | `probes` |
| `no-readiness-probe` | `probes` |
| `writable-host-mount` | `host-access` |
| `privileged-ports` | `host-access` (port 80) |
| `unsafe-proc-mount` | `host-access` |
| `no-node-affinity` | `host-access` |

The team policy turns a subset of these on for `examples/good`, `charts/web`, and `kustomize/web`. It does not enable `minimum-three-replicas` itself. Deployments are covered by the custom check `deployment-minimum-three-replicas`, which is scoped to `Deployment` so Jobs are left alone. `exposed-services` is the built-in form of the custom check `forbid-nodeport-and-loadbalancer`.

## Custom checks

Defined in `.kube-linter.yaml` and, without the built-ins, in `configs/custom-lessons.yaml`.

| Check | Template |
| --- | --- |
| `required-label-app-name` | `required-label` |
| `required-annotation-owner` | `required-annotation` |
| `deployment-minimum-three-replicas` | `minimum-replicas` |
| `forbid-nodeport-and-loadbalancer` | `forbidden-service-types` |
| `forbid-image-pull-always` | `image-pull-policy` |
| `drop-sys-admin` | `verify-container-capabilities` |
| `cel-deployment-replicas` | `cel-expression` (`configs/cel.yaml` only) |

## Built-ins this repo does not stage

Still listed by `kube-linter checks list` on 0.8.3, and not given a fixture here:

`dangling-servicemonitor`, `dnsconfig-options`, `no-rolling-update-strategy`, `priority-class-name`, `restart-policy`, `scc-deny-privileged-container`, `schema-validation`, `sorted-keys`.

`schema-validation` runs kubeconform and may download schemas. `configs/all-built-in.yaml` enables the whole built-in set, including that one, when you want to see it.

Templates that are not wrapped as a built-in check (`cel-expression`, `image-pull-policy`, `forbidden-service-types`, …) show up in `kube-linter templates list`. That is where custom checks come from.
