#!/usr/bin/env bash
set -euo pipefail

MANIFEST="/root/argo-helm.yaml"
PASS=true

fail() {
  echo "FAIL: $1"
  PASS=false
}

pass() {
  echo "PASS: $1"
}

echo "Validating Argo CD Helm templating task..."

if helm repo list 2>/dev/null | awk '$1 == "argocd" && $2 == "https://argoproj.github.io/argo-helm" {found=1} END {exit found ? 0 : 1}'; then
  pass "Helm repo argocd points to the official Argo CD chart repository"
else
  fail "Helm repo argocd was not added with https://argoproj.github.io/argo-helm"
fi

if [[ -s "$MANIFEST" ]]; then
  pass "$MANIFEST exists and is not empty"
else
  fail "$MANIFEST is missing or empty"
fi

if [[ -s "$MANIFEST" ]]; then
  if grep -Eq 'helm\.sh/chart: argo-cd-7\.7\.3' "$MANIFEST"; then
    pass "Manifest contains Argo CD chart version 7.7.3"
  else
    fail "Manifest does not show chart version 7.7.3"
  fi

  if grep -q 'app.kubernetes.io/instance: argocd' "$MANIFEST"; then
    pass "Manifest is templated for release name argocd"
  else
    fail "Manifest does not look like a Helm render for release argocd"
  fi

  if grep -q '^  namespace: argocd$' "$MANIFEST" || grep -q '^namespace: argocd$' "$MANIFEST"; then
    pass "Manifest targets the argocd namespace"
  else
    fail "Manifest does not target the argocd namespace"
  fi

  if grep -q 'kind: CustomResourceDefinition' "$MANIFEST" || grep -q 'apiextensions.k8s.io/v1' "$MANIFEST"; then
    fail "Manifest still contains CRDs"
  else
    pass "Manifest excludes CRDs"
  fi
fi

if [[ "$PASS" == true ]]; then
  echo "SUCCESS: Question-1 validation passed"
  exit 0
fi

echo "FAILURE: Question-1 validation failed"
exit 1
