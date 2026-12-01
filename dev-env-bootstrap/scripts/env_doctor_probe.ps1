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

# Read converged control plane choice from host_vars or bootstrap.env, else auto-detect
$controlPlane = ""
$orcaBindMode = "loopback"
$paseoMode = "tailscale"
$hvPath = Join-Path $WorkspaceRoot "ops\host_vars\local-workstation.yml"
if (Test-Path $hvPath) {
  foreach ($line in Get-Content $hvPath -ErrorAction SilentlyContinue) {
    if ($line -match '^\s*ops_control_plane_choice:\s*"?([A-Za-z]+)"?') { $controlPlane = $Matches[1].ToLowerInvariant() }
    elseif ($line -match '^\s*orca_bind_mode:\s*"?([A-Za-z]+)"?') { $orcaBindMode = $Matches[1].ToLowerInvariant() }
    elseif ($line -match '^\s*paseo_mobile_connect_mode:\s*"?([A-Za-z]+)"?') { $paseoMode = $Matches[1].ToLowerInvariant() }
  }
}
$bootEnvPath = Join-Path $WorkspaceRoot "ops\.local-secrets\bootstrap.env"
if ([string]::IsNullOrWhiteSpace($controlPlane) -and (Test-Path $bootEnvPath)) {
  foreach ($line in Get-Content $bootEnvPath -ErrorAction SilentlyContinue) {
    if ($line -match "^CONTROL_PLANE_CHOICE=['`"]?([A-Za-z]+)['`"]?") { $controlPlane = $Matches[1].ToLowerInvariant() }
    elseif ($line -match "^ORCA_BIND_MODE=['`"]?([A-Za-z]+)['`"]?") { $orcaBindMode = $Matches[1].ToLowerInvariant() }
    elseif ($line -match "^MOBILE_CONNECT_MODE=['`"]?([A-Za-z]+)['`"]?") { $paseoMode = $Matches[1].ToLowerInvariant() }
  }
}

$orcaCmd = [bool](Get-Command orca-ide -ErrorAction SilentlyContinue) -or [bool](Get-Command orca -ErrorAction SilentlyContinue)
$orcaExePath = Join-Path $env:LOCALAPPDATA "Programs\Orca\Orca.exe"
$orcaInstalled = $orcaCmd -or (Test-Path $orcaExePath)
$paseoCmd = [bool](Get-Command paseo -ErrorAction SilentlyContinue)
$paseoCfgPath = Join-Path $HOME ".paseo\config.json"
$paseoInstalled = $paseoCmd -or (Test-Path $paseoCfgPath)

if ($controlPlane -notin @("orca", "paseo", "both", "none")) {
  if ($orcaInstalled -and $paseoInstalled) { $controlPlane = "both" }
  elseif ($paseoInstalled -and -not $orcaInstalled) { $controlPlane = "paseo" }
  else { $controlPlane = "orca" }
}

# Stage 4: Overlay Network & Remote Access Mode (Tailscale vs Loopback / Relay)
$tsCmd = [bool](Get-Command tailscale -ErrorAction SilentlyContinue)
$tsIp = if ($tsCmd) { (& tailscale ip -4 2>$null | Select-Object -First 1) } else { "" }
if ($tsIp) { $tsIp = $tsIp.Trim() }
$relayEnabled = $false
$unsafePaseoBind = $true
$hasBcryptPassword = $false
if (Test-Path $paseoCfgPath) {
  try {
    $cfgObj = Get-Content $paseoCfgPath -Raw | ConvertFrom-Json
    $relayEnabled = [bool]$cfgObj.daemon.relay.enabled
    $rawPw = [string]$cfgObj.daemon.auth.password
    $hasBcryptPassword = $rawPw -match '^\$2[aby]\$\d{2}\$[./A-Za-z0-9]{53}$'
    $rawListen = $cfgObj.daemon.listen
    if ($null -eq $rawListen -or ($rawListen -is [string] -and $rawListen -match '^(127\.0\.0\.1|localhost|100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d{1,3}\.\d{1,3}):\d+$')) {
      $unsafePaseoBind = $false
    }
  } catch {
    $unsafePaseoBind = $true
  }
}
$orcaNeedsTs = ($controlPlane -in @("orca", "both")) -and ($orcaBindMode -eq "tailscale")
$paseoNeedsTs = ($controlPlane -in @("paseo", "both")) -and ($paseoMode -eq "tailscale") -and (-not $relayEnabled)
$s4Pass = (-not [string]::IsNullOrWhiteSpace($tsIp)) -or ($controlPlane -eq "none") -or ((-not $orcaNeedsTs) -and (-not $paseoNeedsTs)) -or (($controlPlane -eq "paseo") -and $relayEnabled)
$results += @{
  stage = "STAGE_4_NETWORK"
  status = if ($s4Pass) { "pass" } else { "warn" }
  error_code = if ($s4Pass) { $null } else { "ERR_TAILSCALE_RELAY_ONLY" }
  facts = @{ control_plane_choice = $controlPlane; tailscale_installed = $tsCmd; tailscale_ipv4 = $tsIp; orca_bind_mode = $orcaBindMode; official_relay_enabled = $relayEnabled }
}

# Stage 5: Optional Control Plane (Orca Recommended, Paseo Optional)
if ($controlPlane -eq "none") {
  $results += @{
    stage = "STAGE_5_CONTROL_PLANE"
    status = "pass"
    error_code = $null
    facts = @{ control_plane_choice = "none"; skipped_by_user = $true }
  }
} else {
  $s5Facts = @{ control_plane_choice = $controlPlane }
  $s5Pass = $true
  $s5Err = $null

  if ($controlPlane -in @("orca", "both")) {
    $telemVal = [Environment]::GetEnvironmentVariable("ORCA_TELEMETRY_DISABLED", "User")
    if (-not $telemVal) { $telemVal = $env:ORCA_TELEMETRY_DISABLED }
    $dntVal = [Environment]::GetEnvironmentVariable("DO_NOT_TRACK", "User")
    if (-not $dntVal) { $dntVal = $env:DO_NOT_TRACK }
    $privacyOk = ($telemVal -eq "1") -and ($dntVal -eq "1")

    $orcaUnsafeListen = $false
    if (Get-Command Get-NetTCPConnection -ErrorAction SilentlyContinue) {
      $conns = Get-NetTCPConnection -LocalPort 6867 -State Listen -ErrorAction SilentlyContinue
      foreach ($c in $conns) {
        if ($c.LocalAddress -in @("0.0.0.0", "::", "*")) { $orcaUnsafeListen = $true }
      }
    }

    $orcaOk = $orcaInstalled -and $privacyOk -and (-not $orcaUnsafeListen)
    $s5Facts["orca"] = @{
      orca_installed = $orcaInstalled
      privacy_env_configured = $privacyOk
      zero_wildcard_bind = (-not $orcaUnsafeListen)
    }
    if (-not $orcaOk) {
      $s5Pass = $false
      $s5Err = if ($orcaUnsafeListen -or ($orcaInstalled -and -not $privacyOk)) { "ERR_ORCA_UNSAFE_BIND" } else { "ERR_ORCA_NOT_INSTALLED" }
    }
  }

  if ($controlPlane -in @("paseo", "both")) {
    $cfgPresent = Test-Path $paseoCfgPath
    $paseoOk = $paseoCmd -and $cfgPresent -and (-not $unsafePaseoBind) -and $hasBcryptPassword
    $s5Facts["paseo"] = @{
      paseo_cli_installed = $paseoCmd
      config_present = $cfgPresent
      zero_wildcard_bind = (-not $unsafePaseoBind)
      bcrypt_password_configured = $hasBcryptPassword
    }
    if (-not $paseoOk) {
      $s5Pass = $false
      if ($s5Err -ne "ERR_ORCA_UNSAFE_BIND") {
        $s5Err = if ($unsafePaseoBind -or -not $hasBcryptPassword) { "ERR_PASEO_UNSAFE_BIND" } else { "ERR_PASEO_PROVIDER_MISSING" }
      }
    }
  }

  $results += @{
    stage = "STAGE_5_CONTROL_PLANE"
    status = if ($s5Pass) { "pass" } else { "fail" }
    error_code = $s5Err
    facts = $s5Facts
  }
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
