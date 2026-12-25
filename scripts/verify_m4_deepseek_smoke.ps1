param([string]$EvidenceDirectory = "output/m4")

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
if (-not (Test-Path -LiteralPath ".env.m4-pilot")) { throw ".env.m4-pilot is missing" }

$compose = @(
    "compose", "--env-file", ".env.m4-pilot", "-p", "jayagent-marketassistant-m4",
    "-f", "docker-compose.yml", "-f", "docker-compose.m4-pilot.yml"
)
& docker @compose config --quiet
$workerId = (& docker @compose ps -q worker | Select-Object -First 1).Trim()
if (-not $workerId) { throw "M4 Worker is not running" }
& docker @compose exec -T worker python -c "import os; assert os.environ.get('LLM_API_KEY'), 'Worker LLM key is missing'; print('Worker LLM configuration present')"

$simulatorCount = "import json,os,urllib.request; req=urllib.request.Request('http://localhost:8090/__control/stats',headers={'X-Simulator-Control':os.environ['SIMULATOR_CONTROL_TOKEN']}); print(json.load(urllib.request.urlopen(req))['ticket_count'])"
$actionQuery = "select count(*) from action_execution where tenant_id='tenant_demo';"
function Get-ExternalTicketCount {
    return [int]((& docker @compose exec -T simulator python -c $simulatorCount).Trim())
}
function Get-ActionExecutionCount {
    return [int]((& docker @compose exec -T postgres psql -U market_agent -d market_agent -Atc $actionQuery).Trim())
}

$ticketBefore = Get-ExternalTicketCount
$actionBefore = Get-ActionExecutionCount
& docker @compose exec -T worker python -m scripts.seed_week5_scenarios_v3

New-Item -ItemType Directory -Force -Path $EvidenceDirectory | Out-Null
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$evidencePath = Join-Path $EvidenceDirectory "deepseek-smoke-$stamp.txt"
$PSNativeCommandUseErrorActionPreference = $false
$smokeOutput = & docker @compose exec -T worker python -m scripts.run_week5_agent_evaluation --provider configured --split live_smoke --dataset-version v3 2>&1
$smokeExit = $LASTEXITCODE
$PSNativeCommandUseErrorActionPreference = $true
$smokeOutput | Out-File -LiteralPath $evidencePath -Encoding utf8
$ticketAfter = Get-ExternalTicketCount
$actionAfter = Get-ActionExecutionCount

Write-Output "Smoke evidence: $evidencePath"
Write-Output "Simulator tickets: $ticketBefore -> $ticketAfter"
Write-Output "Action executions: $actionBefore -> $actionAfter"
if ($ticketAfter -ne $ticketBefore -or $actionAfter -ne $actionBefore) {
    throw "Smoke produced an unexpected business write; inspect the evidence and database"
}
if ($smokeExit -ne 0) {
    throw "Fixed 20-case DeepSeek Smoke failed; see $evidencePath"
}
Write-Output "Fixed 20-case DeepSeek Smoke passed; this does not clear the full M4 readiness gate"
