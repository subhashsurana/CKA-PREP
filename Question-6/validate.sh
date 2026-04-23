#!/usr/bin/env bash
set -euo pipefail

DEPLOYMENT="busybox-logger"
NAMESPACE="priority"
PC_NAME="high-priority"

echo "Validating PriorityClass setup..."

kubectl get priorityclass "$PC_NAME" >/dev/null 2>&1 || {
  echo "FAIL: PriorityClass $PC_NAME not found"
  exit 1
}

BASELINE_CLASSES="$(kubectl get priorityclass -o jsonpath='{range .items[*]}{.metadata.name}{"="}{.value}{"\n"}{end}' | grep -vE '^(system-cluster-critical|system-node-critical|'"$PC_NAME"')=')"

if [[ -z "$BASELINE_CLASSES" ]]; then
  echo "FAIL: No baseline user-defined PriorityClasses were found to compare against"
  exit 1
fi

HIGHEST_BASELINE="$(echo "$BASELINE_CLASSES" | awk -F= '{print $2}' | sort -nr | head -n1)"
EXPECTED_VALUE=$((HIGHEST_BASELINE - 1))
ACTUAL_VALUE="$(kubectl get priorityclass "$PC_NAME" -o jsonpath='{.value}')"

if [[ "$ACTUAL_VALUE" != "$EXPECTED_VALUE" ]]; then
  echo "FAIL: PriorityClass $PC_NAME has value $ACTUAL_VALUE, expected $EXPECTED_VALUE"
  exit 1
fi

kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" >/dev/null 2>&1 || {
  echo "FAIL: Deployment $DEPLOYMENT not found in namespace $NAMESPACE"
  exit 1
}

DEPLOYMENT_PC="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.priorityClassName}')"
if [[ "$DEPLOYMENT_PC" != "$PC_NAME" ]]; then
  echo "FAIL: Deployment uses priorityClassName=$DEPLOYMENT_PC, expected $PC_NAME"
  exit 1
fi

echo "SUCCESS: Question-6 validation passed"
