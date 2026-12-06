$ErrorActionPreference = 'Stop'
$project = 'UNISABANA-DeVops-JavierJimenez'
$lab = $project.ToLowerInvariant()
$container = "$lab-sonarqube"
$sonar = 'http://127.0.0.1:9000'
$local = Join-Path $PSScriptRoot '../.local'
New-Item -ItemType Directory -Path $local -Force | Out-Null

$existing = docker container ls -a --filter "name=^/$container$" --format '{{.Names}}'
if ($LASTEXITCODE -ne 0) { throw 'Docker no responde.' }
if ($existing -eq $container) {
    docker start $container | Out-Null
} else {
    $sonarOptions = @(
        'run', '-d', '--name', $container, '--restart', 'unless-stopped',
        '--network', 'kind', '-p', '127.0.0.1:9000:9000',
        '-e', 'SONAR_ES_BOOTSTRAP_CHECKS_DISABLE=true',
        '-v', "$lab-sonar-data`:/opt/sonarqube/data",
        '-v', "$lab-sonar-extensions`:/opt/sonarqube/extensions",
        'sonarqube:25.12.0.117093-community'
    )
    docker @sonarOptions | Out-Null
}
if ($LASTEXITCODE -ne 0) { throw 'SonarQube no pudo arrancar.' }
$network = docker inspect --format '{{if index .NetworkSettings.Networks "kind"}}ok{{end}}' $container
if ($network -ne 'ok') {
    docker network connect kind $container
    if ($LASTEXITCODE -ne 0) { throw 'SonarQube no pudo acceder a la red kind.' }
}

$ready = $false
for ($attempt = 0; $attempt -lt 60; $attempt++) {
    try {
        $ready = (Invoke-RestMethod "$sonar/api/system/status" -TimeoutSec 4).status -eq 'UP'
    } catch {
        $ready = $false
    }
    if ($ready) { break }
    Start-Sleep -Seconds 5
}
if (-not $ready) { throw 'SonarQube no está listo. Revise docker logs.' }

function Get-AuthHeader([string]$Password) {
    $encoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("admin:$Password"))
    @{ Authorization = "Basic $encoded" }
}
function New-LabPassword {
    $bytes = New-Object byte[] 24
    $random = [Security.Cryptography.RandomNumberGenerator]::Create()
    try { $random.GetBytes($bytes) } finally { $random.Dispose() }
    [Convert]::ToBase64String($bytes) + 'aA9!'
}
function Write-LocalSecret([string]$Name, [string]$Value) {
    [IO.File]::WriteAllText((Join-Path $local $Name), $Value, [Text.UTF8Encoding]::new($false))
}

$adminFile = Join-Path $local 'sonar-admin'
if (!(Test-Path -LiteralPath $adminFile)) {
    $password = New-LabPassword
    $change = @{ login = 'admin'; previousPassword = 'admin'; password = $password }
    Invoke-RestMethod "$sonar/api/users/change_password" -Method Post -Headers (Get-AuthHeader 'admin') -Body $change | Out-Null
    Write-LocalSecret 'sonar-admin' $password
}
$password = [IO.File]::ReadAllText($adminFile).Trim()
$adminHeaders = Get-AuthHeader $password
$found = Invoke-RestMethod "$sonar/api/projects/search?projects=$project" -Headers $adminHeaders
if (@($found.components).Count -eq 0) {
    $newProject = @{ name = $project; project = $project; mainBranch = 'main' }
    Invoke-RestMethod "$sonar/api/projects/create" -Method Post -Headers $adminHeaders -Body $newProject | Out-Null
}
if (!(Test-Path -LiteralPath (Join-Path $local 'sonar-token'))) {
    $newToken = @{ name = $lab; type = 'PROJECT_ANALYSIS_TOKEN'; projectKey = $project }
    $token = Invoke-RestMethod "$sonar/api/user_tokens/generate" -Method Post -Headers $adminHeaders -Body $newToken
    Write-LocalSecret 'sonar-token' $token.token
}
if (!(Test-Path -LiteralPath (Join-Path $local 'sonar-report-token'))) {
    $reader = 'unisabana-lector'
    $users = Invoke-RestMethod "$sonar/api/users/search?q=$reader" -Headers $adminHeaders
    if (!($users.users | Where-Object { $_.login -eq $reader })) {
        $newUser = @{ login = $reader; name = 'Lector de resultados'; password = New-LabPassword }
        Invoke-RestMethod "$sonar/api/users/create" -Method Post -Headers $adminHeaders -Body $newUser | Out-Null
    }
    $newToken = @{ name = "$lab-reporte"; login = $reader; type = 'USER_TOKEN' }
    $token = Invoke-RestMethod "$sonar/api/user_tokens/generate" -Method Post -Headers $adminHeaders -Body $newToken
    Write-LocalSecret 'sonar-report-token' $token.token
}
if (!(Test-Path -LiteralPath (Join-Path $local 'jenkins-admin'))) {
    Write-LocalSecret 'jenkins-admin' (New-LabPassword)
}
Write-Host "$project · SonarQube y credenciales locales preparados."
