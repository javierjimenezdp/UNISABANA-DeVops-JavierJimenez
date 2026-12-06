#!/usr/bin/env bash
set -euo pipefail
remote_sha=$(git ls-remote origin refs/heads/main | cut -f1)
[[ $REVISION == "$remote_sha" ]] || { echo "main cambió: $remote_sha"; exit 1; }
mkdir -p reports/cd
rm -f reports/cd/{diagnostico,events,helm,kubernetes,revision,smoke}.txt
KUBECONFIG=$(mktemp)
export KUBECONFIG
trap 'rm -f "$KUBECONFIG"' EXIT
kind get kubeconfig --internal --name "$LAB" > "$KUBECONFIG"
kind load docker-image --name "$LAB" "$LAB-web:$REVISION" "$LAB-services:$REVISION"
helm lint deploy --set-string imageTag="$REVISION"
helm upgrade --install "$LAB" deploy --namespace "$LAB" --create-namespace \
  --set-string imageTag="$REVISION" --atomic --wait --timeout 3m &
helm_pid=$!
while kill -0 "$helm_pid" 2>/dev/null; do
  if kubectl --namespace "$LAB" get pods -o name 2>/dev/null | grep -q '^pod/'; then
    {
      kubectl --namespace "$LAB" describe pods
      kubectl --namespace "$LAB" logs -l "app.kubernetes.io/instance=$LAB" --all-containers --prefix --tail=15
    } > reports/cd/diagnostico.txt 2>&1 || true
  fi
  sleep 5
done
if ! wait "$helm_pid"; then
  kubectl --namespace "$LAB" get events --sort-by=.metadata.creationTimestamp > reports/cd/events.txt || true
  if [[ -s reports/cd/diagnostico.txt ]]; then tail -100 reports/cd/diagnostico.txt; fi
  exit 1
fi
helm status "$LAB" --namespace "$LAB" > reports/cd/helm.txt
kubectl --namespace "$LAB" get deployments,pods,services,pvc -o wide | tee reports/cd/kubernetes.txt
smoke_pod=$(kubectl --namespace "$LAB" get pods -l "batch.kubernetes.io/job-name=$LAB-smoke" \
  --field-selector=status.phase=Succeeded -o jsonpath='{.items[0].metadata.name}')
kubectl --namespace "$LAB" logs "$smoke_pod" | tee reports/cd/smoke.txt
printf '%s\n' "$REVISION" > reports/cd/revision.txt
