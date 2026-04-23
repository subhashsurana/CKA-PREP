#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="backend"
POLICY_NAME="policy-z"
SOURCE_FILE="/root/network-policies/network-policy-3.yaml"

echo "Validating least-permissive NetworkPolicy selection..."

[[ -f "$SOURCE_FILE" ]] || {
  echo "FAIL: Expected source file $SOURCE_FILE does not exist"
  exit 1
}

kubectl get networkpolicy "$POLICY_NAME" -n "$NAMESPACE" >/dev/null 2>&1 || {
  echo "FAIL: NetworkPolicy $POLICY_NAME not found in namespace $NAMESPACE"
  exit 1
}

if kubectl get networkpolicy policy-x -n "$NAMESPACE" >/dev/null 2>&1 || kubectl get networkpolicy policy-y -n "$NAMESPACE" >/dev/null 2>&1; then
  echo "FAIL: Overly permissive candidate policies were deployed"
  exit 1
fi

BACKEND_SELECTOR="$(kubectl get networkpolicy "$POLICY_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.podSelector.matchLabels.app}')"
NS_SELECTOR="$(kubectl get networkpolicy "$POLICY_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.ingress[0].from[0].namespaceSelector.matchLabels.kubernetes\.io/metadata\.name}')"
POD_SELECTOR="$(kubectl get networkpolicy "$POLICY_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.ingress[0].from[1].podSelector.matchLabels.app}')"
PORT="$(kubectl get networkpolicy "$POLICY_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.ingress[0].ports[0].port}')"

[[ "$BACKEND_SELECTOR" == "backend" ]] || {
  echo "FAIL: policy-z does not target backend pods"
  exit 1
}

[[ "$NS_SELECTOR" == "frontend" ]] || {
  echo "FAIL: policy-z does not restrict traffic to the frontend namespace"
  exit 1
}

[[ "$POD_SELECTOR" == "frontend" ]] || {
  echo "FAIL: policy-z does not include the frontend pod selector from the provided file"
  exit 1
}

[[ "$PORT" == "80" ]] || {
  echo "FAIL: policy-z does not restrict ingress to TCP/80"
  exit 1
}

echo "SUCCESS: Question-9 validation passed"
