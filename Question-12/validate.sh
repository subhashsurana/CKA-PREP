#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="mariadb"
PVC_NAME="mariadb"
DEPLOYMENT="mariadb"
PV_NAME="mariadb-pv"
DEPLOY_FILE="$HOME/mariadb-deploy.yaml"

echo "Validating MariaDB recovery task..."

kubectl get namespace "$NAMESPACE" >/dev/null 2>&1 || {
  echo "FAIL: Namespace $NAMESPACE does not exist"
  exit 1
}

kubectl get pv "$PV_NAME" >/dev/null 2>&1 || {
  echo "FAIL: PersistentVolume $PV_NAME does not exist"
  exit 1
}

PV_CAPACITY="$(kubectl get pv "$PV_NAME" -o jsonpath='{.spec.capacity.storage}')"
PV_RECLAIM="$(kubectl get pv "$PV_NAME" -o jsonpath='{.spec.persistentVolumeReclaimPolicy}')"
PV_STORAGE_CLASS="$(kubectl get pv "$PV_NAME" -o jsonpath='{.spec.storageClassName}')"
PV_CLAIM_NAME="$(kubectl get pv "$PV_NAME" -o jsonpath='{.spec.claimRef.name}')"
PV_CLAIM_NAMESPACE="$(kubectl get pv "$PV_NAME" -o jsonpath='{.spec.claimRef.namespace}')"

[[ "$PV_CAPACITY" == "250Mi" ]] || { echo "FAIL: PV capacity is $PV_CAPACITY, expected 250Mi"; exit 1; }
[[ "$PV_RECLAIM" == "Retain" ]] || { echo "FAIL: PV reclaim policy is $PV_RECLAIM, expected Retain"; exit 1; }
[[ -z "$PV_STORAGE_CLASS" ]] || { echo "FAIL: PV storageClassName should be empty, found '$PV_STORAGE_CLASS'"; exit 1; }
[[ "$PV_CLAIM_NAME" == "$PVC_NAME" && "$PV_CLAIM_NAMESPACE" == "$NAMESPACE" ]] || {
  echo "FAIL: PV is not rebound to $NAMESPACE/$PVC_NAME"
  exit 1
}

kubectl get pvc "$PVC_NAME" -n "$NAMESPACE" >/dev/null 2>&1 || {
  echo "FAIL: PVC $PVC_NAME not found in namespace $NAMESPACE"
  exit 1
}

PVC_ACCESS="$(kubectl get pvc "$PVC_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.accessModes[0]}')"
PVC_STORAGE="$(kubectl get pvc "$PVC_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.resources.requests.storage}')"
PVC_STATUS="$(kubectl get pvc "$PVC_NAME" -n "$NAMESPACE" -o jsonpath='{.status.phase}')"
PVC_STORAGE_CLASS="$(kubectl get pvc "$PVC_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.storageClassName}')"
BOUND_PV="$(kubectl get pvc "$PVC_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.volumeName}')"

[[ "$PVC_ACCESS" == "ReadWriteOnce" ]] || { echo "FAIL: PVC access mode is $PVC_ACCESS, expected ReadWriteOnce"; exit 1; }
[[ "$PVC_STORAGE" == "250Mi" ]] || { echo "FAIL: PVC requested storage is $PVC_STORAGE, expected 250Mi"; exit 1; }
[[ "$PVC_STATUS" == "Bound" ]] || { echo "FAIL: PVC status is $PVC_STATUS, expected Bound"; exit 1; }
[[ -z "$PVC_STORAGE_CLASS" ]] || { echo "FAIL: PVC storageClassName should be empty, found '$PVC_STORAGE_CLASS'"; exit 1; }
[[ "$BOUND_PV" == "$PV_NAME" ]] || { echo "FAIL: PVC is bound to $BOUND_PV, expected $PV_NAME"; exit 1; }

[[ -s "$DEPLOY_FILE" ]] || { echo "FAIL: Deployment file $DEPLOY_FILE is missing or empty"; exit 1; }
grep -q 'claimName: mariadb' "$DEPLOY_FILE" || { echo "FAIL: $DEPLOY_FILE does not reference claimName: mariadb"; exit 1; }

kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" >/dev/null 2>&1 || {
  echo "FAIL: Deployment $DEPLOYMENT not found in namespace $NAMESPACE"
  exit 1
}

CLAIM="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.volumes[*].persistentVolumeClaim.claimName}')"
READY="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.status.readyReplicas}')"
DESIRED="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.replicas}')"

echo "$CLAIM" | grep -qw "$PVC_NAME" || {
  echo "FAIL: Deployment does not mount PVC $PVC_NAME"
  exit 1
}

[[ "$READY" == "$DESIRED" && -n "$DESIRED" ]] || {
  echo "FAIL: Deployment is not stable (ready=$READY desired=$DESIRED)"
  exit 1
}

echo "SUCCESS: Question-12 validation passed"
