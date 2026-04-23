#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="relative"
DEPLOYMENT="nodeport-deployment"
SERVICE="nodeport-service"

echo "Validating NodePort service task..."

kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" >/dev/null 2>&1 || {
  echo "FAIL: Deployment $DEPLOYMENT not found in namespace $NAMESPACE"
  exit 1
}

PORT_NAME="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.containers[0].ports[0].name}')"
CONTAINER_PORT="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.containers[0].ports[0].containerPort}')"
PROTOCOL="$(kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.containers[0].ports[0].protocol}')"

[[ "$PORT_NAME" == "http" ]] || { echo "FAIL: Deployment port name is $PORT_NAME, expected http"; exit 1; }
[[ "$CONTAINER_PORT" == "80" ]] || { echo "FAIL: Deployment containerPort is $CONTAINER_PORT, expected 80"; exit 1; }
[[ "$PROTOCOL" == "TCP" ]] || { echo "FAIL: Deployment port protocol is $PROTOCOL, expected TCP"; exit 1; }

kubectl get service "$SERVICE" -n "$NAMESPACE" >/dev/null 2>&1 || {
  echo "FAIL: Service $SERVICE not found in namespace $NAMESPACE"
  exit 1
}

TYPE="$(kubectl get service "$SERVICE" -n "$NAMESPACE" -o jsonpath='{.spec.type}')"
NODEPORT="$(kubectl get service "$SERVICE" -n "$NAMESPACE" -o jsonpath='{.spec.ports[0].nodePort}')"
PORT="$(kubectl get service "$SERVICE" -n "$NAMESPACE" -o jsonpath='{.spec.ports[0].port}')"
TARGETPORT="$(kubectl get service "$SERVICE" -n "$NAMESPACE" -o jsonpath='{.spec.ports[0].targetPort}')"
SELECTOR_APP="$(kubectl get service "$SERVICE" -n "$NAMESPACE" -o jsonpath='{.spec.selector.app}')"
ENDPOINTS="$(kubectl get endpoints "$SERVICE" -n "$NAMESPACE" -o jsonpath='{.subsets[*].addresses[*].ip}')"

[[ "$TYPE" == "NodePort" ]] || { echo "FAIL: Service type is $TYPE, expected NodePort"; exit 1; }
[[ "$NODEPORT" == "30080" ]] || { echo "FAIL: Service nodePort is $NODEPORT, expected 30080"; exit 1; }
[[ "$PORT" == "80" ]] || { echo "FAIL: Service port is $PORT, expected 80"; exit 1; }
[[ "$TARGETPORT" == "80" ]] || { echo "FAIL: Service targetPort is $TARGETPORT, expected 80"; exit 1; }
[[ "$SELECTOR_APP" == "$DEPLOYMENT" ]] || { echo "FAIL: Service selector app=$SELECTOR_APP, expected $DEPLOYMENT"; exit 1; }
[[ -n "$ENDPOINTS" ]] || { echo "FAIL: Service does not expose any pod endpoints"; exit 1; }

echo "SUCCESS: Question-16 validation passed"
