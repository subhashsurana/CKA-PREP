#!/usr/bin/env bash
set -euo pipefail

NODE="node01"
TAINT_KEY="PERMISSION"
TAINT_VALUE="granted"
TAINT_EFFECT="NoSchedule"

echo "Validating taints and tolerations..."

kubectl get node "$NODE" >/dev/null 2>&1 || {
  echo "FAIL: Node $NODE not found"
  exit 1
}

VALUE="$(kubectl get node "$NODE" -o jsonpath='{.spec.taints[?(@.key=="'"$TAINT_KEY"'")].value}')"
EFFECT="$(kubectl get node "$NODE" -o jsonpath='{.spec.taints[?(@.key=="'"$TAINT_KEY"'")].effect}')"

[[ "$VALUE" == "$TAINT_VALUE" ]] || {
  echo "FAIL: Node taint value is $VALUE, expected $TAINT_VALUE"
  exit 1
}

[[ "$EFFECT" == "$TAINT_EFFECT" ]] || {
  echo "FAIL: Node taint effect is $EFFECT, expected $TAINT_EFFECT"
  exit 1
}

POD_INFO="$(
  kubectl get pods -A --field-selector spec.nodeName="$NODE" \
    -o jsonpath='{range .items[*]}{.metadata.namespace}{" "}{.metadata.name}{"\n"}{end}' \
  | grep -v '^kube-system ' || true
)" 

POD_INFO="$(
  printf '%s\n' "$POD_INFO" \
  | while read -r ns name; do
      [[ -z "$ns" || -z "$name" ]] && continue
      tol_key="$(kubectl get pod "$name" -n "$ns" -o jsonpath='{.spec.tolerations[?(@.key=="'"$TAINT_KEY"'")].key}')"
      tol_value="$(kubectl get pod "$name" -n "$ns" -o jsonpath='{.spec.tolerations[?(@.key=="'"$TAINT_KEY"'")].value}')"
      tol_effect="$(kubectl get pod "$name" -n "$ns" -o jsonpath='{.spec.tolerations[?(@.key=="'"$TAINT_KEY"'")].effect}')"
      if [[ "$tol_key" == "$TAINT_KEY" && "$tol_value" == "$TAINT_VALUE" && "$tol_effect" == "$TAINT_EFFECT" ]]; then
        echo "$ns $name"
        break
      fi
    done
)"

[[ -n "$POD_INFO" ]] || {
  echo "FAIL: No non-system pod scheduled on $NODE was found with the required toleration"
  exit 1
}

echo "SUCCESS: Question-15 validation passed using pod ${POD_INFO#* } in namespace ${POD_INFO%% *}"
