#!/usr/bin/env bash
set -euo pipefail

DEPLOYMENT="wordpress"
NAMESPACE="default"
PASS=true

fail() {
  echo "FAIL: $1"
  PASS=false
}

pass() {
  echo "PASS: $1"
}

echo "Validating resource requests and limits for the WordPress deployment..."

if ! kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" >/dev/null 2>&1; then
  echo "FAIL: Deployment $DEPLOYMENT not found in namespace $NAMESPACE"
  exit 1
fi

REPLICAS="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.replicas}')"
READY="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.status.readyReplicas}')"

[[ "$REPLICAS" == "3" ]] && pass "Deployment is scaled back to 3 replicas" || fail "Deployment replicas=$REPLICAS, expected 3"
[[ "$READY" == "3" ]] && pass "All 3 replicas are ready" || fail "Deployment readyReplicas=$READY, expected 3"

MAIN_CPU_REQUEST="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.containers[0].resources.requests.cpu}')"
MAIN_MEM_REQUEST="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.containers[0].resources.requests.memory}')"
MAIN_CPU_LIMIT="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.containers[0].resources.limits.cpu}')"
MAIN_MEM_LIMIT="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.containers[0].resources.limits.memory}')"

INIT_CPU_REQUEST="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.initContainers[0].resources.requests.cpu}')"
INIT_MEM_REQUEST="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.initContainers[0].resources.requests.memory}')"
INIT_CPU_LIMIT="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.initContainers[0].resources.limits.cpu}')"
INIT_MEM_LIMIT="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.initContainers[0].resources.limits.memory}')"

for value_name in MAIN_CPU_REQUEST MAIN_MEM_REQUEST MAIN_CPU_LIMIT MAIN_MEM_LIMIT INIT_CPU_REQUEST INIT_MEM_REQUEST INIT_CPU_LIMIT INIT_MEM_LIMIT; do
  if [[ -n "${!value_name}" ]]; then
    pass "$value_name is set to ${!value_name}"
  else
    fail "$value_name is not set"
  fi
done

[[ "$MAIN_CPU_REQUEST" == "$INIT_CPU_REQUEST" ]] && pass "CPU requests match between main and init containers" || fail "CPU requests differ between main and init containers"
[[ "$MAIN_MEM_REQUEST" == "$INIT_MEM_REQUEST" ]] && pass "Memory requests match between main and init containers" || fail "Memory requests differ between main and init containers"
[[ "$MAIN_CPU_LIMIT" == "$INIT_CPU_LIMIT" ]] && pass "CPU limits match between main and init containers" || fail "CPU limits differ between main and init containers"
[[ "$MAIN_MEM_LIMIT" == "$INIT_MEM_LIMIT" ]] && pass "Memory limits match between main and init containers" || fail "Memory limits differ between main and init containers"

if [[ "$PASS" == true ]]; then
  echo "SUCCESS: Question-4 validation passed"
  exit 0
fi

echo "FAILURE: Question-4 validation failed"
exit 1
