param(
    [string]$Helm = 'helm',
    [string]$Kubeconfig = (Join-Path $PSScriptRoot '../.local/kubeconfig')
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$namespace = 'unisabana-monitoreo'
$project = 'unisabana-devops-javierjimenez'
$install = @(
    'upgrade', '--install', $namespace, 'oci://ghcr.io/prometheus-community/charts/kube-prometheus-stack',
    '--version', '75.15.0', '--namespace', $namespace, '--create-namespace',
    '--kubeconfig', $Kubeconfig, '-f', (Join-Path $root 'monitoring/values.yaml'), '--wait', '--timeout', '10m'
)
& $Helm @install
if ($LASTEXITCODE -ne 0) { throw 'La instalación de monitoreo falló.' }
$dashboard = Join-Path $root 'monitoring/dashboard.json'
$manifestJson = kubectl --kubeconfig $Kubeconfig -n $namespace create configmap "$project-dashboard" "--from-file=$dashboard" --dry-run=client -o json
if ($LASTEXITCODE -ne 0) { throw 'No se pudo generar el ConfigMap del dashboard.' }
$manifest = $manifestJson | ConvertFrom-Json
$manifest.metadata | Add-Member -NotePropertyName labels -NotePropertyValue @{ grafana_dashboard = '1' }
$manifest | ConvertTo-Json -Depth 15 | kubectl --kubeconfig $Kubeconfig -n $namespace apply -f -
if ($LASTEXITCODE -ne 0) { throw 'No se pudo publicar el dashboard.' }
