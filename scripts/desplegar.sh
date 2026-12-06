#!/usr/bin/env bash
set -euo pipefail
remote_sha=$(git ls-remote origin refs/heads/main | cut -f1)
[[ $REVISION == "$remote_sha" ]] || { echo "main cambió: $remote_sha"; exit 1; }
mkdir -p reports/cd
KUBECONFIG=$(mktemp)
export KUBECONFIG
trap 'rm -f "$KUBECONFIG"' EXIT
kind get kubeconfig --internal --name "$LAB" > "$KUBECONFIG"
kind load docker-image --name "$LAB" "$LAB-web:$REVISION" "$LAB-services:$REVISION"
helm lint deploy --set-string imageTag="$REVISION"
if helm upgrade --install "$LAB" deploy --namespace "$LAB" --create-namespace \
   --set-string imageTag="$REVISION" --atomic --wait --timeout 5m; then
  helm status "$LAB" --namespace "$LAB" > reports/cd/helm.txt
else
  kubectl --namespace "$LAB" get events --sort-by=.metadata.creationTimestamp > reports/cd/events.txt || true
  exit 1
fi
kubectl --namespace "$LAB" get deployments,pods,services,pvc -o wide | tee reports/cd/kubernetes.txt
kubectl --namespace "$LAB" logs "job/$LAB-smoke" | tee reports/cd/smoke.txt
printf '%s\n' "$REVISION" > reports/cd/revision.txt
