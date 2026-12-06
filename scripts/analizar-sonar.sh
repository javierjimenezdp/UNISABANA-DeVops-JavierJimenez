#!/usr/bin/env bash
set -euo pipefail
project=UNISABANA-DeVops-JavierJimenez
output=reports/ci/security
mkdir -p "$output"
rm -f "$output"/sonar-*
npm ci --no-audit
NOTIFYQA_COVERAGE_DIR=reports/ci/coverage npm exec -- vitest run tests/unit --coverage

scanner_status=0
docker run --rm --network kind --volumes-from "$LAB-jenkins" \
  --user "$(id -u):$(id -g)" --workdir "$PWD" \
  -e SONAR_USER_HOME=/tmp/sonar -e SONAR_HOST_URL -e SONAR_TOKEN \
  sonarsource/sonar-scanner-cli:11.5.0.2154_7.3.0 \
  -Dsonar.scm.revision="$REVISION" \
  -Dsonar.scanner.metadataFilePath="$PWD/$output/sonar-task.properties" || scanner_status=$?

if [[ -s "$output/sonar-task.properties" ]]; then
  get() {
    curl --fail-with-body --silent --show-error --retry 2 --max-time 30 -H "Authorization: Bearer $SONAR_REPORT_TOKEN" \
      "$SONAR_HOST_URL/api/$1"
  }
  task_id=$(sed -n 's/^ceTaskId=//p' "$output/sonar-task.properties")
  get "ce/task?id=$task_id" > "$output/sonar-compute.json"
  analysis_id=$(jq -r '.task.analysisId // empty' "$output/sonar-compute.json")
  if [[ -n $analysis_id ]]; then
    get "qualitygates/project_status?analysisId=$analysis_id" > "$output/sonar-quality-gate.json"
    get "measures/component?component=$project&metricKeys=bugs,vulnerabilities,code_smells,security_hotspots,coverage,duplicated_lines_density" > "$output/sonar-measures.json"
    get "issues/search?componentKeys=$project&resolved=false&ps=100" > "$output/sonar-issues.json"
    get "hotspots/search?projectKey=$project&ps=100" > "$output/sonar-hotspots.json"
    jq -r '"Quality Gate: " + .projectStatus.status' "$output/sonar-quality-gate.json"
    jq -r '.component.measures[] | "\(.metric): \(.value)"' "$output/sonar-measures.json"
    jq -e '.projectStatus.status == "OK"' "$output/sonar-quality-gate.json" >/dev/null || scanner_status=1
  fi
fi
if [[ ! -s "$output/sonar-quality-gate.json" && $scanner_status == 0 ]]; then
  echo 'El escáner terminó sin una decisión verificable del Quality Gate.'
  exit 1
fi
exit "$scanner_status"
