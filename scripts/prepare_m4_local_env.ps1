param([string]$JaycodeEnv = "D:\JayAgent\Jaycode\.env")

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$target = Join-Path $root ".env.m4-pilot"
if (Test-Path -LiteralPath $target) { throw "M4 local config already exists; refusing to overwrite it" }
if (-not (Test-Path -LiteralPath $JaycodeEnv)) { throw "Jaycode local config not found" }

$source = Get-Content -LiteralPath $JaycodeEnv | Where-Object { $_ -match '^OPENAI_API_KEY=' } | Select-Object -First 1
if (-not $source) { throw "Jaycode OPENAI_API_KEY is missing" }
$apiKey = ($source -split '=', 2)[1].Trim().Trim('"', "'")
if (-not $apiKey -or $apiKey -match 'replace|placeholder') { throw "Jaycode OPENAI_API_KEY is not configured" }

function New-LocalSecret {
    $bytes = [System.Security.Cryptography.RandomNumberGenerator]::GetBytes(32)
    return [Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_')
}

$values = @{
    POSTGRES_PASSWORD = New-LocalSecret
    KEYCLOAK_ADMIN_PASSWORD = New-LocalSecret
    PILOT_CUSTOMER_PASSWORD = New-LocalSecret
    PILOT_AGENT_PASSWORD = New-LocalSecret
    PILOT_TENANT_ADMIN_PASSWORD = New-LocalSecret
    SIMULATOR_CONTROL_TOKEN = New-LocalSecret
    LLM_API_KEY = $apiKey
    # Conservative USD estimate: peak cache-miss input and peak output for deepseek-flash.
    LLM_INPUT_COST_PER_MILLION = '0.30'
    LLM_OUTPUT_COST_PER_MILLION = '1.20'
}
$template = Join-Path $root ".env.m4-pilot.example"
$lines = foreach ($line in Get-Content -LiteralPath $template) {
    if ($line -match '^([A-Z_][A-Z0-9_]*)=') {
        $name = $Matches[1]
        if ($values.ContainsKey($name)) { "$name=$($values[$name])"; continue }
    }
    $line
}
[System.IO.File]::WriteAllLines($target, [string[]]$lines, [System.Text.UTF8Encoding]::new($false))
Write-Host "Created ignored .env.m4-pilot with local random secrets and Jaycode DeepSeek key."
Write-Host "Cost rates are conservative USD estimates; consent remains false and no release was frozen."
