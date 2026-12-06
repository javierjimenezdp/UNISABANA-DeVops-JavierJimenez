#!/usr/bin/env bash
set -euo pipefail
lab=unisabana-devops-javierjimenez
project=UNISABANA-DeVops-JavierJimenez
output=.local/evidencia
mkdir -p "$output"
jenkins=http://127.0.0.1:8088
job=$jenkins/job/$project
password=$(< .local/jenkins-admin)
echo "::add-mask::$password"
cookies=$(mktemp)
trap 'rm -f "$cookies"' EXIT
api() {
  curl --silent --show-error --fail --max-time 20 -u "laboratorio:$password" "$@"
}
for attempt in {1..60}; do
  if api "$job/api/json" > /dev/null 2>&1; then break; fi
  sleep 5
done
crumb=$(api --cookie-jar "$cookies" "$jenkins/crumbIssuer/api/json" | jq -r '.crumbRequestField + ": " + .crumb')
build=$(api "$job/api/json" | jq -r '.nextBuildNumber')
api --cookie "$cookies" -H "$crumb" -X POST "$job/build"
printf '%s\n' "$build" > .local/jenkins-build
if [[ ${CAPTURAR_JENKINS_EN_EJECUCION:-false} == true ]]; then
  for attempt in {1..30}; do
    data=$(api "$job/$build/api/json" 2>/dev/null || true)
    if [[ -n "$data" ]] && jq -e '.building' <<<"$data" >/dev/null; then
      node scripts/capturar-laboratorio.mjs --en-ejecucion ||
        echo 'No se pudo capturar Jenkins mientras se ejecutaba.'
      break
    fi
    sleep 2
  done
fi
result=null
for attempt in {1..135}; do
  data=$(api "$job/$build/api/json" 2>/dev/null || true)
  if [[ -n "$data" ]]; then
    result=$(jq -r '.result' <<<"$data")
    if [[ "$result" != null ]]; then break; fi
  fi
  sleep 10
done
api "$job/$build/consoleText" > "$output/jenkins-consola.txt"
for report in sonar-compute sonar-quality-gate sonar-measures sonar-issues sonar-hotspots; do
  if ! api "$job/$build/artifact/reports/ci/security/$report.json" > "$output/$report.json"; then
    rm -f "$output/$report.json"
  fi
done
echo "Jenkins #$build: $result"
if [[ $result != SUCCESS ]]; then
  api "$job/$build/artifact/reports/cd/events.txt" > "$output/eventos-kubernetes.txt" 2>/dev/null ||
    rm -f "$output/eventos-kubernetes.txt"
  api "$job/$build/artifact/reports/cd/diagnostico.txt" > "$output/diagnostico-kubernetes.txt" 2>/dev/null ||
    rm -f "$output/diagnostico-kubernetes.txt"
  tail -80 "$output/jenkins-consola.txt"
  exit 1
fi

kubectl --kubeconfig .local/kubeconfig -n "$lab" get deployments,pods,svc,pvc -o wide | tee "$output/kubernetes.txt"
api "$job/$build/artifact/reports/cd/smoke.txt" | tee "$output/smoke.txt"
monitoring=unisabana-monitoreo
kubectl --kubeconfig .local/kubeconfig -n "$monitoring" get prometheusrules > "$output/reglas-kubernetes.txt"
for attempt in {1..30}; do
  kubectl --kubeconfig .local/kubeconfig -n "$monitoring" get svc "$monitoring-kube-p-prometheus" >/dev/null 2>&1 && break
  sleep 2
done
