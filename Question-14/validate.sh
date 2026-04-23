#!/usr/bin/env bash
set -euo pipefail

MANIFEST="/etc/kubernetes/manifests/kube-apiserver.yaml"

echo "Validating kube-apiserver recovery..."

sudo test -f "$MANIFEST" || {
  echo "FAIL: kube-apiserver manifest $MANIFEST does not exist"
  exit 1
}

sudo grep -q -- '--etcd-servers=https://127.0.0.1:2379' "$MANIFEST" || {
  echo "FAIL: kube-apiserver manifest does not point to etcd client port 2379"
  exit 1
}

if sudo grep -q -- '--etcd-servers=https://127.0.0.1:2380' "$MANIFEST"; then
  echo "FAIL: kube-apiserver manifest still points to etcd peer port 2380"
  exit 1
fi

kubectl get nodes >/dev/null 2>&1 || {
  echo "FAIL: kubectl still cannot reach the API server"
  exit 1
}

echo "SUCCESS: Question-14 validation passed"
