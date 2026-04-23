#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="web-app"
INGRESS_NAME="web"
GATEWAY_NAME="web-gateway"
HTTPROUTE_NAME="web-route"
PASS=true

fail() {
  echo "FAIL: $1"
  PASS=false
}

pass() {
  echo "PASS: $1"
}

echo "Validating Gateway API migration..."

kubectl get ingress "$INGRESS_NAME" -n "$NAMESPACE" >/dev/null 2>&1 || {
  echo "FAIL: Source Ingress $INGRESS_NAME is missing in namespace $NAMESPACE"
  exit 1
}

INGRESS_HOST="$(kubectl get ingress "$INGRESS_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.rules[0].host}')"
INGRESS_PATH="$(kubectl get ingress "$INGRESS_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.rules[0].http.paths[0].path}')"
INGRESS_SERVICE="$(kubectl get ingress "$INGRESS_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.rules[0].http.paths[0].backend.service.name}')"
INGRESS_PORT="$(kubectl get ingress "$INGRESS_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.rules[0].http.paths[0].backend.service.port.number}')"
INGRESS_TLS_SECRET="$(kubectl get ingress "$INGRESS_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.tls[0].secretName}')"

kubectl get gateway "$GATEWAY_NAME" -n "$NAMESPACE" >/dev/null 2>&1 || fail "Gateway $GATEWAY_NAME is missing"
kubectl get httproute "$HTTPROUTE_NAME" -n "$NAMESPACE" >/dev/null 2>&1 || fail "HTTPRoute $HTTPROUTE_NAME is missing"

if [[ "$PASS" == true ]]; then
  GATEWAY_CLASS="$(kubectl get gateway "$GATEWAY_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.gatewayClassName}')"
  [[ "$GATEWAY_CLASS" == "nginx-class" ]] && pass "Gateway uses nginx-class" || fail "GatewayClass is $GATEWAY_CLASS, expected nginx-class"

  GW_HOST="$(kubectl get gateway "$GATEWAY_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.listeners[0].hostname}')"
  GW_PORT="$(kubectl get gateway "$GATEWAY_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.listeners[0].port}')"
  GW_PROTOCOL="$(kubectl get gateway "$GATEWAY_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.listeners[0].protocol}')"
  GW_TLS_MODE="$(kubectl get gateway "$GATEWAY_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.listeners[0].tls.mode}')"
  GW_TLS_SECRET="$(kubectl get gateway "$GATEWAY_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.listeners[0].tls.certificateRefs[0].name}')"

  [[ "$GW_HOST" == "$INGRESS_HOST" ]] && pass "Gateway hostname matches the original Ingress" || fail "Gateway hostname $GW_HOST does not match Ingress hostname $INGRESS_HOST"
  [[ "$GW_PORT" == "443" ]] && pass "Gateway listens on port 443" || fail "Gateway listener port is $GW_PORT, expected 443"
  [[ "$GW_PROTOCOL" == "HTTPS" ]] && pass "Gateway uses HTTPS listener" || fail "Gateway listener protocol is $GW_PROTOCOL, expected HTTPS"
  [[ "$GW_TLS_MODE" == "Terminate" ]] && pass "Gateway terminates TLS" || fail "Gateway TLS mode is $GW_TLS_MODE, expected Terminate"
  [[ "$GW_TLS_SECRET" == "$INGRESS_TLS_SECRET" ]] && pass "Gateway reuses the Ingress TLS secret" || fail "Gateway TLS secret is $GW_TLS_SECRET, expected $INGRESS_TLS_SECRET"

  ROUTE_PARENT="$(kubectl get httproute "$HTTPROUTE_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.parentRefs[0].name}')"
  ROUTE_HOST="$(kubectl get httproute "$HTTPROUTE_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.hostnames[0]}')"
  ROUTE_PATH_TYPE="$(kubectl get httproute "$HTTPROUTE_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.rules[0].matches[0].path.type}')"
  ROUTE_PATH_VALUE="$(kubectl get httproute "$HTTPROUTE_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.rules[0].matches[0].path.value}')"
  ROUTE_BACKEND="$(kubectl get httproute "$HTTPROUTE_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.rules[0].backendRefs[0].name}')"
  ROUTE_BACKEND_PORT="$(kubectl get httproute "$HTTPROUTE_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.rules[0].backendRefs[0].port}')"

  [[ "$ROUTE_PARENT" == "$GATEWAY_NAME" ]] && pass "HTTPRoute attaches to web-gateway" || fail "HTTPRoute parentRef is $ROUTE_PARENT, expected $GATEWAY_NAME"
  [[ "$ROUTE_HOST" == "$INGRESS_HOST" ]] && pass "HTTPRoute hostname matches the original Ingress" || fail "HTTPRoute hostname $ROUTE_HOST does not match Ingress hostname $INGRESS_HOST"
  [[ "$ROUTE_PATH_TYPE" == "PathPrefix" ]] && pass "HTTPRoute uses PathPrefix matching" || fail "HTTPRoute path type is $ROUTE_PATH_TYPE, expected PathPrefix"
  [[ "$ROUTE_PATH_VALUE" == "$INGRESS_PATH" ]] && pass "HTTPRoute path matches the original Ingress" || fail "HTTPRoute path $ROUTE_PATH_VALUE does not match Ingress path $INGRESS_PATH"
  [[ "$ROUTE_BACKEND" == "$INGRESS_SERVICE" ]] && pass "HTTPRoute backend service matches the original Ingress" || fail "HTTPRoute backend $ROUTE_BACKEND does not match Ingress backend $INGRESS_SERVICE"
  [[ "$ROUTE_BACKEND_PORT" == "$INGRESS_PORT" ]] && pass "HTTPRoute backend port matches the original Ingress" || fail "HTTPRoute backend port $ROUTE_BACKEND_PORT does not match Ingress port $INGRESS_PORT"
fi

if [[ "$PASS" == true ]]; then
  echo "SUCCESS: Question-3 validation passed"
  exit 0
fi

echo "FAILURE: Question-3 validation failed"
exit 1
