#!/usr/bin/env bash
set -euo pipefail

echo "Validating CNI installation choice..."

kubectl get deployment tigera-operator -n tigera-operator >/dev/null 2>&1 || {
  echo "FAIL: Calico operator deployment tigera-operator is missing"
  exit 1
}

kubectl get installations.operator.tigera.io default >/dev/null 2>&1 || {
  echo "FAIL: Calico Installation resource 'default' is missing"
  exit 1
}

kubectl get daemonset calico-node -n calico-system >/dev/null 2>&1 || {
  echo "FAIL: Calico daemonset calico-node is missing"
  exit 1
}

READY="$(kubectl get daemonset calico-node -n calico-system -o jsonpath='{.status.numberReady}')"
DESIRED="$(kubectl get daemonset calico-node -n calico-system -o jsonpath='{.status.desiredNumberScheduled}')"

[[ -n "$DESIRED" && "$DESIRED" != "0" ]] || {
  echo "FAIL: Calico daemonset has no scheduled pods"
  exit 1
}

[[ "$READY" == "$DESIRED" ]] || {
  echo "FAIL: Calico daemonset is not fully ready (ready=$READY desired=$DESIRED)"
  exit 1
}

echo "SUCCESS: Question-11 validation passed"
