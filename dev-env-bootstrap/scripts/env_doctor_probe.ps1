<#
.SYNOPSIS
  Windows Deterministic Outside Judge for dev-env-bootstrap (Stage 0 -> Stage 6).
#>
param(
  [string]$WorkspaceRoot = "$HOME\dev\main",
  [switch]$Json
)

$ErrorActionPreference = "Stop"

$results = @()

# Stage 0: PowerShell 7 & Git invariants
$pwshOk = $PSVersionTable.PSVersion.Major -ge 7
$gitOk = [bool](Get-Command git -ErrorAction SilentlyContinue)
$autocrlf = if ($gitOk) { (& git config --global --get core.autocrlf 2>$null) } else { "" }
$longpaths = if ($gitOk) { (& git config --global --get core.longpaths 2>$null) } else { "" }
$s0Pass = $pwshOk -and $gitOk -and ($autocrlf -ne "true") -and ($longpaths -eq "true")
$results += @{
  stage = "STAGE_0_OS"
  status = if ($s0Pass) { "pass" } else { "fail" }
  error_code = if ($s0Pass) { $null } else { "ERR_WIN_SHELL_LEGACY" }
  facts = @{ pwsh7 = $pwshOk; git = $gitOk; autocrlf = $autocrlf; longpaths = $longpaths }
}

# Stage 1A: Mirrors
$npmrc = Test-Path (Join-Path $HOME ".npmrc")
$pipIni = Test-Path (Join-Path $env:APPDATA "pip\pip.ini")
$results += @{
  stage = "STAGE_1A_MIRRORS"
  status = if ($npmrc -or $pipIni) { "pass" } else { "warn" }
  error_code = if ($npmrc -or $pipIni) { $null } else { "WARN_MIRRORS_UNCONFIGURED" }
  facts = @{ npmrc = $npmrc; pip_ini = $pipIni }
}

# Stage 1B: Split-Tunnel Proxy
$proxyEnv = [bool]($env:HTTPS_PROXY -or $env:HTTP_PROXY -or $env:ALL_PROXY)
$wslCfg = Test-Path (Join-Path $HOME ".wslconfig")
$results += @{
  stage = "STAGE_1B_PROXY"
  status = if ($proxyEnv -or $wslCfg) { "pass" } else { "warn" }
  error_code = if ($proxyEnv -or $wslCfg) { $null } else { "ERR_PROXY_SPLIT_FAILED" }
  facts = @{ proxy_env_present = $proxyEnv; wslconfig_present = $wslCfg }
}

# Stage 2: Workspace
$wsOk = (Test-Path $WorkspaceRoot) -and (Test-Path (Join-Path $WorkspaceRoot ".worktrees")) -and (Test-Path (Join-Path $WorkspaceRoot "ops\.local-secrets"))
$results += @{
  stage = "STAGE_2_WORKSPACE"
  status = if ($wsOk) { "pass" } else { "fail" }
  error_code = if ($wsOk) { $null } else { "ERR_WORKSPACE_CONTRACT_INCOMPLETE" }
  facts = @{ workspace_root = $WorkspaceRoot; valid = $wsOk }
}

# Stage 3: Agents
$agents = @("codex", "claude", "pi", "agy", "opencode", "browse", "codebuddy") | Where-Object { Get-Command $_ -ErrorAction SilentlyContinue }
$results += @{
  stage = "STAGE_3_AGENTS"
  status = if ($agents.Count -ge 1) { "pass" } else { "fail" }
  error_code = if ($agents.Count -ge 1) { $null } else { "ERR_PASEO_PROVIDER_MISSING" }
  facts = @{ installed_agents = $agents }
}

# Stage 4: Mobile Connectivity Mode (Tailscale vs Official Relay)
$tsCmd = [bool](Get-Command tailscale -ErrorAction SilentlyContinue)
$tsIp = if ($tsCmd) { (& tailscale ip -4 2>$null | Select-Object -First 1) } else { "" }
if ($tsIp) { $tsIp = $tsIp.Trim() }
$paseoCfgPath = Join-Path $HOME ".paseo\config.json"
$relayEnabled = $false
$unsafeBind = $true
$hasBcryptPassword = $false
if (Test-Path $paseoCfgPath) {
  try {
    $cfgObj = Get-Content $paseoCfgPath -Raw | ConvertFrom-Json
    $relayEnabled = [bool]$cfgObj.daemon.relay.enabled
    $rawPw = [string]$cfgObj.daemon.auth.password
    $hasBcryptPassword = $rawPw -match '^\$2[aby]\$\d{2}\$[./A-Za-z0-9]{53}$'
    $rawListen = $cfgObj.daemon.listen
    if ($null -eq $rawListen -or ($rawListen -is [string] -and $rawListen -match '^(127\.0\.0\.1|localhost|100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d{1,3}\.\d{1,3}):\d+$')) {
      $unsafeBind = $false
    }
  } catch {
    $unsafeBind = $true
  }
}
$s4Pass = (-not [string]::IsNullOrWhiteSpace($tsIp)) -or $relayEnabled
$results += @{
  stage = "STAGE_4_NETWORK"
  status = if ($s4Pass) { "pass" } else { "warn" }
  error_code = if ($s4Pass) { $null } else { "ERR_TAILSCALE_RELAY_ONLY" }
  facts = @{ tailscale_installed = $tsCmd; tailscale_ipv4 = $tsIp; official_relay_enabled = $relayEnabled }
}

# Stage 5: Paseo config safety & bcrypt password
$cfgPresent = Test-Path $paseoCfgPath
$paseoCmd = [bool](Get-Command paseo -ErrorAction SilentlyContinue)
$s5Pass = $paseoCmd -and $cfgPresent -and (-not $unsafeBind) -and $hasBcryptPassword
$results += @{
  stage = "STAGE_5_PASEO"
  status = if ($s5Pass) { "pass" } else { "fail" }
  error_code = if ($s5Pass) { $null } else { "ERR_PASEO_UNSAFE_BIND" }
  facts = @{ paseo_cli_installed = $paseoCmd; config_present = $cfgPresent; zero_wildcard_bind = (-not $unsafeBind); bcrypt_password_configured = $hasBcryptPassword }
}

# Stage 6: Ansible IaC Control Plane
$siteYml = Test-Path (Join-Path $WorkspaceRoot "ops\site.yml")
$results += @{
  stage = "STAGE_6_IAC"
  status = if ($siteYml) { "pass" } else { "warn" }
  error_code = if ($siteYml) { $null } else { "ERR_ANSIBLE_SYNTAX" }
  facts = @{ ops_site_yml_exists = $siteYml }
}

$overall = if ($results | Where-Object { $_.status -eq "fail" }) { "fail" } else { "pass" }
$report = @{
  timestamp = (Get-Date).ToUniversalTime().ToString("o")
  workspace_root = $WorkspaceRoot
  overall_status = $overall
  stages = $results
}

$secretsDir = Join-Path $WorkspaceRoot "ops\.local-secrets"
if (Test-Path $secretsDir) {
  $stateFile = Join-Path $secretsDir ".bootstrap-state.json"
  $report | ConvertTo-Json -Depth 6 | Set-Content -Path $stateFile -Encoding UTF8
}

if ($Json) {
  $report | ConvertTo-Json -Depth 6
} else {
  Write-Host "=== Windows Multi-Agent Dev Environment Doctor ($($overall.ToUpper())) ===" -ForegroundColor Cyan
  foreach ($r in $results) {
    Write-Host "  [$($r.status.ToUpper())] $($r.stage)"
  }
}
if ($overall -eq "fail") { exit 1 }
