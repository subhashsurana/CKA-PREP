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

echo "Validating sidecar deployment changes..."

if ! kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" >/dev/null 2>&1; then
  echo "FAIL: Deployment $DEPLOYMENT not found in namespace $NAMESPACE"
  exit 1
fi

CONTAINERS="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.containers[*].name}')"
if [[ " $CONTAINERS " == *" sidecar "* ]]; then
  pass "Sidecar container exists"
else
  fail "Sidecar container named sidecar is missing"
fi

IMAGE="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.containers[?(@.name=="sidecar")].image}')"
if [[ "$IMAGE" == "busybox:stable" ]]; then
  pass "Sidecar uses busybox:stable"
else
  fail "Sidecar image is $IMAGE, expected busybox:stable"
fi

SIDECAR_CMD="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.containers[?(@.name=="sidecar")].command[*]} {.spec.template.spec.containers[?(@.name=="sidecar")].args[*]}')"
if [[ "$SIDECAR_CMD" == *"/bin/sh"* && "$SIDECAR_CMD" == *"tail -f /var/log/wordpress.log"* ]]; then
  pass "Sidecar command tails /var/log/wordpress.log"
else
  fail "Sidecar command does not match '/bin/sh -c tail -f /var/log/wordpress.log'"
fi

EMPTYDIR_VOLUME="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.volumes[?(@.emptyDir)].name}')"
if [[ -n "$EMPTYDIR_VOLUME" ]]; then
  pass "Deployment defines an emptyDir volume for shared logs"
else
  fail "Deployment does not define an emptyDir log volume"
fi

MAIN_MOUNT_NAME="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.containers[?(@.name=="wordpress")].volumeMounts[?(@.mountPath=="/var/log")].name}')"
SIDECAR_MOUNT_NAME="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.containers[?(@.name=="sidecar")].volumeMounts[?(@.mountPath=="/var/log")].name}')"

if [[ -n "$MAIN_MOUNT_NAME" ]]; then
  pass "Main container mounts /var/log"
else
  fail "Main container does not mount /var/log"
fi

if [[ -n "$SIDECAR_MOUNT_NAME" ]]; then
  pass "Sidecar mounts /var/log"
else
  fail "Sidecar does not mount /var/log"
fi

if [[ -n "$EMPTYDIR_VOLUME" && "$MAIN_MOUNT_NAME" == "$EMPTYDIR_VOLUME" && "$SIDECAR_MOUNT_NAME" == "$EMPTYDIR_VOLUME" ]]; then
  pass "Main container and sidecar share the same emptyDir volume"
else
  fail "Containers are not sharing the same emptyDir volume at /var/log"
fi

if [[ "$PASS" == true ]]; then
  echo "SUCCESS: Question-2 validation passed"
  exit 0
fi

echo "FAILURE: Question-2 validation failed"
exit 1
