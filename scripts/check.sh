#!/usr/bin/env bash
# Run the kube-linter lessons. A "failure" from kube-linter is success for the
# bad, optional, and custom lessons: those manifests exist to be caught.
set -euo pipefail

cd "$(dirname "$0")/.."

KUBE_LINTER="${KUBE_LINTER:-kube-linter}"

if ! command -v "$KUBE_LINTER" >/dev/null 2>&1; then
  echo "kube-linter is not on PATH. Install it with: brew install kube-linter" >&2
  exit 127
fi

expect_fail() {
  local title="$1"
  shift
  printf '\n======== %s ========\n' "$title"
  set +e
  "$@"
  local rc=$?
  set -e
  if [[ "$rc" -eq 0 ]]; then
    echo "ERROR: expected findings for: ${title}" >&2
    exit 1
  fi
  echo "(exit ${rc}, findings expected)"
}

expect_pass() {
  local title="$1"
  shift
  printf '\n======== %s ========\n' "$title"
  "$@"
  echo "(clean)"
}

lint() {
  "$KUBE_LINTER" lint --fail-if-no-objects-found "$@"
}

good() {
  expect_pass "plain YAML (team policy)" lint --config .kube-linter.yaml examples/good/web
  expect_pass "Helm chart (team policy)" lint --config .kube-linter.yaml charts/web
  expect_pass "Kustomize (team policy)" lint --config .kube-linter.yaml kustomize/web
}

bad() {
  expect_fail "default checks" lint --config configs/defaults.yaml examples/bad/default
}

optional_one() {
  local title="$1"
  local dir="$2"
  shift 2
  expect_fail "$title" lint --config configs/no-defaults.yaml "$@" "$dir"
}

optional() {
  optional_one "use-namespace" examples/optional/use-namespace --include use-namespace
  optional_one "default-service-account" examples/optional/default-service-account --include default-service-account
  optional_one "built-in owner label and email annotation" examples/optional/ownership \
    --include required-label-owner --include required-annotation-email
  optional_one "RBAC" examples/optional/rbac \
    --include wildcard-in-rules \
    --include access-to-secrets \
    --include access-to-create-pods \
    --include cluster-admin-role-binding
  optional_one "dangling-ingress" examples/optional/dangling-ingress --include dangling-ingress
  optional_one "dangling-horizontalpodautoscaler" examples/optional/dangling-hpa --include dangling-horizontalpodautoscaler
  optional_one "network policy" examples/optional/networkpolicy \
    --include dangling-networkpolicy \
    --include dangling-networkpolicypeer-podselector \
    --include non-isolated-pod
  optional_one "replica floors" examples/optional/replicas \
    --include minimum-three-replicas --include hpa-minimum-three-replicas
  optional_one "exposed-services" examples/optional/exposure --include exposed-services
  optional_one "read-secret-from-env-var" examples/optional/secrets --include read-secret-from-env-var
  optional_one "env-value-from" examples/optional/missing-config --include env-value-from
  optional_one "probes" examples/optional/probes \
    --include no-liveness-probe --include no-readiness-probe
  optional_one "host access" examples/optional/host-access \
    --include writable-host-mount \
    --include privileged-ports \
    --include unsafe-proc-mount \
    --include no-node-affinity
}

ignore() {
  expect_pass "ignored privileged container" lint --config configs/defaults.yaml examples/ignore/justified.yaml
  expect_pass "ignore-all" lint --config configs/defaults.yaml examples/ignore/ignore-all.yaml
  expect_fail "privileged without an ignore annotation" lint --config configs/defaults.yaml examples/ignore/unjustified.yaml
}

custom() {
  expect_fail "missing team metadata" lint --config configs/custom-lessons.yaml examples/custom/missing-owner.yaml
  expect_fail "one replica" lint --config configs/custom-lessons.yaml examples/custom/one-replica.yaml
  expect_fail "NodePort" lint --config configs/custom-lessons.yaml examples/custom/nodeport.yaml
  expect_fail "imagePullPolicy Always" lint --config configs/custom-lessons.yaml examples/custom/pull-always.yaml
  expect_fail "CEL below three replicas" lint --config configs/cel.yaml examples/custom/cel/low-replicas.yaml
  expect_pass "CEL at three replicas" lint --config configs/cel.yaml examples/custom/cel/ok.yaml
}

target="${1:-check}"
echo "kube-linter $("$KUBE_LINTER" version) — ${target}"

case "$target" in
  check)
    good
    bad
    optional
    ignore
    custom
    ;;
  lint-good) good ;;
  lint-bad) bad ;;
  lint-optional) optional ;;
  lint-ignore) ignore ;;
  lint-custom) custom ;;
  *)
    echo "usage: $0 {check|lint-good|lint-bad|lint-optional|lint-ignore|lint-custom}" >&2
    exit 2
    ;;
esac

printf '\nok: %s\n' "$target"
