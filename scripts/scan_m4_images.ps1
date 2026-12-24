param(
    [string]$OutputDirectory = "output/m4/scout"
)

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $false
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$envFile = ".env.m4-pilot"
if (-not (Test-Path -LiteralPath $envFile)) { throw "$envFile is missing" }
$compose = @(
    "compose", "--env-file", $envFile, "-p", "jayagent-marketassistant-m4",
    "-f", "docker-compose.yml", "-f", "docker-compose.m4-pilot.yml"
)
$services = @("api", "web", "simulator", "caddy")
$runId = (Get-Date).ToUniversalTime().ToString("yyyyMMddTHHmmssZ")
$reportDirectory = Join-Path $OutputDirectory $runId
New-Item -ItemType Directory -Path $reportDirectory -Force | Out-Null

function Get-Count([string]$Text, [string]$Severity) {
    $matches = [regex]::Matches($Text, "(?m)^\s*$Severity\s+(\d+)\s*$")
    if ($matches.Count -eq 0) { return 0 }
    return [int]$matches[$matches.Count - 1].Groups[1].Value
}

$results = @()
foreach ($service in $services) {
    $containerId = (& docker @compose ps -q $service).Trim()
    if ($LASTEXITCODE -ne 0 -or -not $containerId) { throw "M4 $service container is not running" }
    $imageId = (& docker inspect --format '{{.Image}}' $containerId).Trim()
    if ($LASTEXITCODE -ne 0 -or -not $imageId) { throw "Cannot inspect M4 $service image" }

    $scannedAt = (Get-Date).ToUniversalTime().ToString("o")
    $gateOutput = (& docker scout cves --ignore-base --only-fixed --only-severity critical,high --exit-code $imageId 2>&1 | Out-String)
    $gateExitCode = $LASTEXITCODE
    $fullOutput = (& docker scout cves --only-severity critical,high $imageId 2>&1 | Out-String)
    $fullExitCode = $LASTEXITCODE
    Set-Content -LiteralPath (Join-Path $reportDirectory "$service-gate.txt") -Value $gateOutput -Encoding utf8
    Set-Content -LiteralPath (Join-Path $reportDirectory "$service-full.txt") -Value $fullOutput -Encoding utf8

    $results += [pscustomobject]@{
        service = $service
        container_id = $containerId
        image_id = $imageId
        scanned_at_utc = $scannedAt
        gate_exit_code = $gateExitCode
        gate_critical = (Get-Count $gateOutput "CRITICAL")
        gate_high = (Get-Count $gateOutput "HIGH")
        full_exit_code = $fullExitCode
        full_critical = (Get-Count $fullOutput "CRITICAL")
        full_high = (Get-Count $fullOutput "HIGH")
        cve_ids = @([regex]::Matches($fullOutput, 'CVE-\d{4}-\d+') | ForEach-Object Value | Sort-Object -Unique)
        fixed_versions = @([regex]::Matches($fullOutput, '(?m)Fixed version\s*:\s*([^\r\n]+)') | ForEach-Object { $_.Groups[1].Value.Trim() } | Sort-Object -Unique)
    }
}

$report = [pscustomobject]@{
    project = "jayagent-marketassistant-m4"
    run_id = $runId
    generated_at_utc = (Get-Date).ToUniversalTime().ToString("o")
    scout_version = ((& docker scout version) | Select-String '^version:').ToString().Trim()
    results = $results
}
$report | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $reportDirectory "report.json") -Encoding utf8
$lines = @(
    "# M4 Docker Scout 镜像扫描 $runId",
    "",
    "扫描对象为运行中的 M4 容器实际镜像 ID。门禁使用 `--ignore-base --only-fixed --only-severity critical,high --exit-code`；完整记录包含基础镜像发现。",
    "",
    "| 服务 | 镜像 ID | 门禁 C/H | 门禁退出码 | 完整 C/H | 完整退出码 |",
    "| --- | --- | ---: | ---: | ---: | ---: |"
)
foreach ($result in $results) {
    $lines += "| $($result.service) | ``$($result.image_id)`` | $($result.gate_critical)/$($result.gate_high) | $($result.gate_exit_code) | $($result.full_critical)/$($result.full_high) | $($result.full_exit_code) |"
}
$lines += ""
$lines += "每个服务的 `*-gate.txt` 和 `*-full.txt` 保留完整命令输出、CVE 与修复版本。"
Set-Content -LiteralPath (Join-Path $reportDirectory "report.md") -Value $lines -Encoding utf8

Write-Output (Join-Path $reportDirectory "report.json")
if ($results | Where-Object { $_.gate_exit_code -ne 0 -or $_.full_exit_code -ne 0 }) {
    throw "M4 image scan did not pass; see $reportDirectory"
}
