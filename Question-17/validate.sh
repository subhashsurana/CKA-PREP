#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="nginx-static"
CONFIGMAP="nginx-config"
SERVICE="nginx-service"
HOSTNAME="ckaquestion.k8s.local"
URL="https://$HOSTNAME"

echo "Validating TLS hardening task..."

kubectl get configmap "$CONFIGMAP" -n "$NAMESPACE" >/dev/null 2>&1 || {
  echo "FAIL: ConfigMap $CONFIGMAP not found in namespace $NAMESPACE"
  exit 1
}

CONFIG="$(kubectl get configmap "$CONFIGMAP" -n "$NAMESPACE" -o jsonpath='{.data.nginx\.conf}')"
[[ "$CONFIG" == *"ssl_protocols TLSv1.3;"* ]] || {
  echo "FAIL: ConfigMap does not restrict nginx to TLSv1.3 only"
  exit 1
}

if [[ "$CONFIG" == *"TLSv1.2"* ]]; then
  echo "FAIL: ConfigMap still contains TLSv1.2"
  exit 1
fi

kubectl get service "$SERVICE" -n "$NAMESPACE" >/dev/null 2>&1 || {
  echo "FAIL: Service $SERVICE not found in namespace $NAMESPACE"
  exit 1
}

SERVICE_IP="$(kubectl get service "$SERVICE" -n "$NAMESPACE" -o jsonpath='{.spec.clusterIP}')"
grep -Eq "^[[:space:]]*$SERVICE_IP[[:space:]]+$HOSTNAME([[:space:]]|\$)" /etc/hosts || {
  echo "FAIL: /etc/hosts does not map $HOSTNAME to service IP $SERVICE_IP"
  exit 1
}

if curl -sk --tls-max 1.2 "$URL" >/dev/null 2>&1; then
  echo "FAIL: TLS 1.2 connection succeeded and should have failed"
  exit 1
fi

if ! curl -sk --tlsv1.3 "$URL" >/dev/null 2>&1; then
  echo "FAIL: TLS 1.3 connection failed"
  exit 1
fi

echo "SUCCESS: Question-17 validation passed"
