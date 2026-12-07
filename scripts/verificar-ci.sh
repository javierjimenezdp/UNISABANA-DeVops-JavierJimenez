#!/usr/bin/env bash
set -euo pipefail
repo=javierjimenezdp/UNISABANA-DeVops-JavierJimenez
remote_sha=$(git ls-remote origin refs/heads/main | cut -f1)
[[ $REVISION == "$remote_sha" ]] || { echo "main cambió: $remote_sha"; exit 1; }
headers=(-H 'Accept: application/vnd.github+json')
if [[ -n ${GITHUB_ACTIONS_READ_TOKEN:-} ]]; then
  headers+=(-H "Authorization: Bearer $GITHUB_ACTIONS_READ_TOKEN")
fi
for attempt in {1..40}; do
  data=$(curl -fsS --retry 2 --max-time 20 "${headers[@]}" \
    "https://api.github.com/repos/$repo/actions/workflows/ci.yml/runs?branch=main&event=push&head_sha=$REVISION&per_page=1")
  status=$(jq -r '.workflow_runs[0].status // "pendiente"' <<<"$data")
  if [[ $status == completed ]]; then
    result=$(jq -r '.workflow_runs[0].conclusion' <<<"$data")
    url=$(jq -r '.workflow_runs[0].html_url' <<<"$data")
    echo "CI de $REVISION: $result ($url)"
    [[ $result == success ]]
    exit
  fi
  echo "CI de $REVISION: $status (consulta $attempt/40)"
  sleep 20
done
echo 'GitHub Actions no completó el CI en el tiempo de espera.'
exit 1
