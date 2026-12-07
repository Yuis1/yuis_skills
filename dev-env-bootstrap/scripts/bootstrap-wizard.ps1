<#
.SYNOPSIS
  Windows Multi-Agent Development Environment Bootstrap Wizard (PowerShell 7 / Git Bash / WSL2).
.DESCRIPTION
  Walks a Windows developer through Stage 0 -> Stage 6 in strict causal dependency order:
  Stage 0: PowerShell 7 (pwsh), Git for Windows (Git Bash), UTF-8 & longpaths invariants, OpenSSH Agent, optional WSL2.
  Stage 1A: Domestic package mirrors FIRST (npm, pip/uv, Go, Cargo, Flutter).
  Stage 1B: Split-tunnel proxy SECOND (v2rayN TUN / LAN sharing for WSL2 & Git Bash).
  Stage 2: Canonical workspace directory contract (D:\dev\<namespace> or ~\dev\<namespace>, .worktrees, ops/, .local-secrets/).
  Stage 3: Core runtimes & Coding Agent CLIs (Codex, Claude, Pi, Antigravity, OpenCode + Browse, CodeBuddy) BEFORE Orca/Paseo.
  Stage 4: Overlay network & remote access mode selection (Tailscale Direct vs Loopback / Paseo Relay).
  Stage 5: Optional Agent Control Plane — Orca Desktop/CLI (Recommended, telemetry-off privacy env, Tailscale-first) and/or Paseo Daemon (0600 boundary, bcrypt password).
  Stage 6: Ansible IaC host_vars convergence, end-to-end outside judge probe (env_doctor_probe.ps1), and self-ejection.
#>
param(
  [string]$WorkspaceRoot = "$HOME\dev\main",
  [string]$Namespace = "main"
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Write-Stage([int]$Index, [int]$Total, [string]$Title) {
  Clear-Host
  Write-Host "`n▸ Stage $Index/$Total · $Title" -ForegroundColor Cyan
}

function Read-SecretPlain([string]$PromptText) {
  $sec = Read-Host -Prompt "  $PromptText (hidden)" -AsSecureString
  if (-not $sec -or $sec.Length -eq 0) { return "" }
  $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
  try {
    return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
  } finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
  }
}

$TotalStages = 8

# ── Stage 1/8 (Stage 0): Windows Shell, PowerShell 7, Git Bash & Invariants ──
Write-Stage 1 $TotalStages "Stage 0 · PowerShell 7, Git Bash, OpenSSH Agent & Filesystem Invariants"
if ($PSVersionTable.PSVersion.Major -lt 7) {
  Write-Warning "You are running legacy Windows PowerShell $($PSVersionTable.PSVersion). PowerShell 7 (pwsh) is strongly recommended."
  if (Get-Command winget -ErrorAction SilentlyContinue) {
    $ans = Read-Host "  Install PowerShell 7 via winget now? [y/N]"
    if ($ans -match '^[Yy]') {
      winget install --id Microsoft.PowerShell --source winget
    }
  } else {
    Start-Process "https://learn.microsoft.com/en-us/powershell/scripting/install/installing-powershell-on-windows"
  }
} else {
  Write-Host "  ✓ PowerShell $($PSVersionTable.PSVersion) detected." -ForegroundColor Green
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
  Write-Warning "Git for Windows (Git Bash) not found."
  if (Get-Command winget -ErrorAction SilentlyContinue) {
    $ans = Read-Host "  Install Git for Windows via winget now? [y/N]"
    if ($ans -match '^[Yy]') {
      winget install --id Git.Git --source winget
    }
  } else {
    Start-Process "https://gitforwindows.org/"
  }
}

if (Get-Command git -ErrorAction SilentlyContinue) {
  & git config --global core.autocrlf false
  & git config --global core.longpaths true
  & git config --global i18n.commitEncoding utf-8
  & git config --global i18n.logOutputEncoding utf-8
  Write-Host "  ✓ Git invariants applied (core.autocrlf=false, core.longpaths=true, utf-8)." -ForegroundColor Green
}

$sshAgent = Get-Service -Name ssh-agent -ErrorAction SilentlyContinue
if ($sshAgent -and $sshAgent.Status -ne 'Running') {
  Write-Host "  • Note: Run 'Set-Service -Name ssh-agent -StartupType Automatic; Start-Service ssh-agent' in an elevated shell if needed." -ForegroundColor DarkGray
}
Read-Host "  Press Enter to continue" | Out-Null

# ── Stage 2/8 (Stage 1A): Domestic Mirrors First ─────────────────────────────
Write-Stage 2 $TotalStages "Stage 1A · Domestic Package Mirrors First (npm, pip/uv, Go, Flutter)"
$npmMirror = Read-Host "  NPM registry mirror [Enter keeps https://registry.npmmirror.com]"
if ([string]::IsNullOrWhiteSpace($npmMirror)) { $npmMirror = "https://registry.npmmirror.com" }
$pipMirror = Read-Host "  PyPI / uv mirror [Enter keeps https://pypi.tuna.tsinghua.edu.cn/simple]"
if ([string]::IsNullOrWhiteSpace($pipMirror)) { $pipMirror = "https://pypi.tuna.tsinghua.edu.cn/simple" }

$npmrcPath = Join-Path $HOME ".npmrc"
if (-not (Test-Path $npmrcPath) -or -not ((Get-Content $npmrcPath -Raw) -match 'OPS MIRRORS NPM')) {
  Add-Content -Path $npmrcPath -Encoding UTF8 -Value @(
    "# BEGIN OPS MIRRORS NPM",
    "prefix=$HOME\.local",
    "registry=$npmMirror",
    "fetch-retries=3",
    "fetch-retry-maxtimeout=60000",
    "# END OPS MIRRORS NPM"
  )
}
$pipDir = Join-Path $env:APPDATA "pip"
New-Item -ItemType Directory -Force -Path $pipDir | Out-Null
$pipIniPath = Join-Path $pipDir "pip.ini"
if (-not (Test-Path $pipIniPath) -or -not ((Get-Content $pipIniPath -Raw) -match 'OPS MIRRORS PIP')) {
  Add-Content -Path $pipIniPath -Encoding UTF8 -Value @(
    "# BEGIN OPS MIRRORS PIP",
    "[global]",
    "index-url = $pipMirror",
    "timeout = 60",
    "# END OPS MIRRORS PIP"
  )
}
[Environment]::SetEnvironmentVariable("GOPROXY", "https://goproxy.cn,direct", "User")
[Environment]::SetEnvironmentVariable("PUB_HOSTED_URL", "https://pub.flutter-io.cn", "User")
[Environment]::SetEnvironmentVariable("FLUTTER_STORAGE_BASE_URL", "https://storage.flutter-io.cn", "User")
Write-Host "  ✓ Domestic mirrors configured for npm, pip, Go, and Flutter." -ForegroundColor Green
Read-Host "  Press Enter to continue" | Out-Null

# ── Stage 3/8 (Stage 1B): Split-Tunnel Proxy Second (v2rayN & WSL2 Bridge) ───
Write-Stage 3 $TotalStages "Stage 1B · Split-Tunnel Proxy Second (v2rayN & WSL2 Mirrored Networking)"
Write-Host "  • Ensure v2rayN is running in TUN mode or 'Routing: Bypass Mainland China' mode."
Write-Host "  • If using WSL2, enable 'Allow LAN connections' in v2rayN or configure mirrored networking in ~/.wslconfig."
$proxyUrl = Read-Host "  Local HTTP proxy URL [Enter keeps http://127.0.0.1:10809]"
if ([string]::IsNullOrWhiteSpace($proxyUrl)) { $proxyUrl = "http://127.0.0.1:10809" }

$wslConfigPath = Join-Path $HOME ".wslconfig"
if (-not (Test-Path $wslConfigPath)) {
  $writeWsl = Read-Host "  Create ~/.wslconfig with networkingMode=mirrored so WSL2 shares host proxy & localhost seamlessly? [y/N]"
  if ($writeWsl -match '^[Yy]') {
    Set-Content -Path $wslConfigPath -Encoding UTF8 -Value @(
      "[wsl2]",
      "networkingMode=mirrored",
      "dnsTunneling=true",
      "autoProxy=true"
    )
    Write-Host "  ✓ Wrote $wslConfigPath" -ForegroundColor Green
  }
}

# ── Stage 4/8 (Stage 2): Canonical Workspace Topology & Local Secrets ────────
Write-Stage 4 $TotalStages "Stage 2 · Canonical Workspace Topology (.worktrees, ops/, .local-secrets/)"
$inputRoot = Read-Host "  Workspace root directory [Enter keeps $WorkspaceRoot]"
if (-not [string]::IsNullOrWhiteSpace($inputRoot)) { $WorkspaceRoot = $inputRoot }
if ($WorkspaceRoot -match 'Desktop|Downloads|Temp|\s') {
  throw "ERR_UNSAFE_WORKSPACE_PATH: Refusing to initialize workspace inside Desktop, Downloads, Temp, or a path containing spaces: $WorkspaceRoot"
}

$WorktreesDir = Join-Path $WorkspaceRoot ".worktrees"
$OpsDir = Join-Path $WorkspaceRoot "ops"
$SecretsDir = Join-Path $OpsDir ".local-secrets"
$SkillsDir = Join-Path $WorkspaceRoot "skills"
foreach ($dir in @($WorkspaceRoot, $WorktreesDir, $OpsDir, $SecretsDir, $SkillsDir)) {
  New-Item -ItemType Directory -Force -Path $dir | Out-Null
}
$TemplateOps = Join-Path (Split-Path $PSScriptRoot -Parent) "templates\ops-skeleton"
if (Test-Path $TemplateOps) {
  Copy-Item -Path "$TemplateOps\*" -Destination $OpsDir -Recurse -Force
}
Write-Host "  ✓ Workspace initialized at $WorkspaceRoot" -ForegroundColor Green
Read-Host "  Press Enter to continue" | Out-Null

# ── Stage 5/8 (Stage 3): Coding Agent CLIs & Out-of-Band Keys ────────────────
Write-Stage 5 $TotalStages "Stage 3 · Coding Agent CLIs (Installed Before Orca/Paseo Startup)"
if (Get-Command npm -ErrorAction SilentlyContinue) {
  $inst = Read-Host "  Install/update Codex, Claude Code, Pi, CodeBuddy, OpenCode, and Browse globally via npm? [y/N]"
  if ($inst -match '^[Yy]') {
    npm install -g @openai/codex @anthropic-ai/claude-code @earendil-works/pi-coding-agent @tencent-ai/codebuddy-code opencode-ai @opencode/browse
  }
}
$envLines = @(
  "WORKSPACE_ROOT='$WorkspaceRoot'",
  "WORKSPACE_NAMESPACE='$Namespace'",
  "NPM_REGISTRY_URL='$npmMirror'",
  "PIP_INDEX_URL='$pipMirror'",
  "PROXY_HTTP_URL='$proxyUrl'"
)
$openaiKey = Read-SecretPlain "Optional OPENAI_API_KEY (leave blank if using OAuth)"
if ($openaiKey) { $envLines += "OPENAI_API_KEY='$openaiKey'" }
$deepseekKey = Read-SecretPlain "Optional DEEPSEEK_API_KEY"
if ($deepseekKey) { $envLines += "DEEPSEEK_API_KEY='$deepseekKey'" }

# ── Stage 6/8 (Stage 4): Overlay Network & Remote Access Mode ────────────────
Write-Stage 6 $TotalStages "Stage 4 · Overlay Network & Remote Access Mode (Tailscale Direct vs Loopback / Relay)"
Write-Host "  • tailscale: Private mesh access (recommended for cross-device / mobile access)." -ForegroundColor DarkGray
Write-Host "  • loopback:  Local-only 127.0.0.1 mode (ideal for local Orca Desktop/CLI workstations)." -ForegroundColor DarkGray
Write-Host "  • relay:     No Tailscale; keep listener on 127.0.0.1 and use Paseo Official Relay." -ForegroundColor DarkGray
$mode = Read-Host "  Connectivity mode ('tailscale', 'loopback', or 'relay') [Enter keeps tailscale]"
if ([string]::IsNullOrWhiteSpace($mode)) { $mode = "tailscale" }
if ($mode -notin @("tailscale", "loopback", "relay")) {
  Write-Warning "Unrecognized mode '$mode'; defaulting to 'tailscale'."
  $mode = "tailscale"
}
$tsIp = ""
if ($mode -eq "tailscale") {
  if (Get-Command tailscale -ErrorAction SilentlyContinue) {
    $tsIp = (& tailscale ip -4 2>$null | Select-Object -First 1)
    if ($tsIp) { $tsIp = $tsIp.Trim() }
  }
  if ([string]::IsNullOrWhiteSpace($tsIp)) {
    $tsIp = Read-Host "  Tailscale IPv4 (100.x.y.z, or leave blank to switch to loopback)"
  }
  if ($tsIp -notmatch '^100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d{1,3}\.\d{1,3}$') {
    Write-Warning "No valid Tailscale CGNAT IPv4 (100.64.0.0/10); falling back to loopback mode."
    $tsIp = ""
    $mode = "loopback"
  }
}

# ── Stage 7/8 (Stage 5): Optional Control Plane (Orca Recommended, Paseo Optional)
Write-Stage 7 $TotalStages "Stage 5 · Optional Agent Control Plane (Orca Recommended, Paseo Optional)"
Write-Host "  • orca  [Recommended]: Local-first Orca Desktop/CLI (port 6867, telemetry off, zero cloud login)." -ForegroundColor Green
Write-Host "  • paseo [Optional]:    Paseo background daemon (@getpaseo/cli, port 6768, bcrypt password + mobile)."
Write-Host "  • both  [Dual-Plane]:  Run Orca (6867) and Paseo (6768) side by side cleanly."
Write-Host "  • none  [CLI-Only]:    Skip both control planes."
$controlPlane = Read-Host "  Choose control plane ('orca' [recommended], 'paseo', 'both', or 'none') [Enter keeps orca]"
if ([string]::IsNullOrWhiteSpace($controlPlane)) { $controlPlane = "orca" }
if ($controlPlane -notin @("orca", "paseo", "both", "none")) {
  Write-Warning "Unrecognized choice '$controlPlane'; defaulting to 'orca'."
  $controlPlane = "orca"
}

$enableOrcaDesktop = $false
$enableOrcaServer = $false
$enablePaseoDaemon = $false

$envLines += "MOBILE_CONNECT_MODE='$mode'"
$envLines += "TAILSCALE_IPV4='$tsIp'"
$envLines += "CONTROL_PLANE_CHOICE='$controlPlane'"
$envLines += "ORCA_BIND_MODE='loopback'"
$envLines += "ORCA_LISTEN_PORT='6867'"
$envLines += "ORCA_MOBILE_PAIRING_CONNECTION_MODE='local-only'"

if ($controlPlane -eq "orca" -or $controlPlane -eq "both") {
  $enableOrcaDesktop = $true
  [Environment]::SetEnvironmentVariable("ORCA_TELEMETRY_DISABLED", "1", "User")
  [Environment]::SetEnvironmentVariable("DO_NOT_TRACK", "1", "User")
  $env:ORCA_TELEMETRY_DISABLED = "1"
  $env:DO_NOT_TRACK = "1"
  Write-Host "  ✓ Set User environment ORCA_TELEMETRY_DISABLED=1 and DO_NOT_TRACK=1 (official sign-in allowed; telemetry hard-blocked)." -ForegroundColor Green

  $orcaExe = Get-Command orca -ErrorAction SilentlyContinue
  $orcaLocalExe = Join-Path $env:LOCALAPPDATA "Programs\Orca\Orca.exe"
  if ($orcaExe -or (Test-Path $orcaLocalExe)) {
    Write-Host "  ✓ Orca Desktop/CLI detected." -ForegroundColor Green
    $instOrcaSkills = Read-Host "  Install the 5 curated official Orca skills globally (unmodified triggers)? [y/N]"
    if ($instOrcaSkills -match '^[Yy]') {
      $orcaCmdPath = if ($orcaExe) { $orcaExe.Source } else { $orcaLocalExe }
      & $orcaCmdPath skills install --skill=orca-cli --skill=orca-computer-use --skill=orchestration --skill=orca-emulator --skill=orca-emulator-android
    }
  } else {
    Write-Host "  • Download official Orca Desktop installer from: https://github.com/stablyai/orca/releases" -ForegroundColor Yellow
    Write-Host "  • Privacy & proxy defaults: official Orca account sign-in is allowed while telemetry remains hard-blocked; rely on local 'gh'/'glab' CLIs (add .ts.net and internal Git hosts like git.internal.example to NO_PROXY)." -ForegroundColor DarkGray
    Write-Host "  • Multi-device default: set mobilePairingConnectionMode='local-only' (custom address null) so Orca prefers Tailscale/LAN (100.x.y.z) over Orca Relay." -ForegroundColor DarkGray
    Write-Host "  • Curated global skills (no separate browser install needed): orca skills install --skill=orca-cli --skill=orca-computer-use --skill=orchestration --skill=orca-emulator --skill=orca-emulator-android" -ForegroundColor DarkGray
    $openOrca = Read-Host "  Open https://github.com/stablyai/orca/releases in browser now? [y/N]"
    if ($openOrca -match '^[Yy]') {
      Start-Process "https://github.com/stablyai/orca/releases"
    }
  }
  Write-Host "  • Optional worktree hooks template: $($OpsDir)\templates\orca\orca.yaml.example (Orca built-in browser is driven by orca-cli)." -ForegroundColor DarkGray
}

if ($controlPlane -eq "paseo" -or $controlPlane -eq "both") {
  $enablePaseoDaemon = $true
  if (Get-Command npm -ErrorAction SilentlyContinue) {
    if (-not (Get-Command paseo -ErrorAction SilentlyContinue)) {
      npm install -g --ignore-scripts @getpaseo/cli
    }
  }
  $paseoPass = ""
  while ([string]::IsNullOrWhiteSpace($paseoPass)) {
    $paseoPass = Read-SecretPlain "Enter strong Paseo connection password (required, non-empty)"
    if ([string]::IsNullOrWhiteSpace($paseoPass)) {
      Write-Warning "Paseo connection password cannot be empty."
    }
  }

  $paseoHash = $paseoPass
  if ($paseoPass -notmatch '^\$2[aby]\$\d{2}\$[./A-Za-z0-9]{53}$') {
    $env:PASEO_RAW_PASS = $paseoPass
    $paseoHash = (& node -e "const b=require('bcryptjs'); console.log(b.hashSync(process.env.PASEO_RAW_PASS, 12));" 2>$null)
    Remove-Item Env:\PASEO_RAW_PASS -ErrorAction SilentlyContinue
    if (-not $paseoHash -or $paseoHash -notmatch '^\$2[aby]\$\d{2}\$[./A-Za-z0-9]{53}$') {
      Write-Host "  • Running 'paseo daemon set-password' to store a bcrypt hash directly..." -ForegroundColor Yellow
      if (Get-Command paseo -ErrorAction SilentlyContinue) { & paseo daemon set-password }
    }
  }
  $paseoPass = $null

  $paseoDir = Join-Path $HOME ".paseo"
  New-Item -ItemType Directory -Force -Path $paseoDir | Out-Null
  $cfgFile = Join-Path $paseoDir "config.json"
  $cfgObj = @{}
  if (Test-Path $cfgFile) {
    try { $cfgObj = Get-Content $cfgFile -Raw | ConvertFrom-Json -AsHashtable } catch { $cfgObj = @{} }
  }
  if (-not $cfgObj.ContainsKey("daemon")) { $cfgObj["daemon"] = @{} }
  $cfgObj["daemon"]["listen"] = if ($mode -eq "tailscale" -and $tsIp) { "${tsIp}:6768" } else { "127.0.0.1:6768" }
  if (-not $cfgObj["daemon"].ContainsKey("auth")) { $cfgObj["daemon"]["auth"] = @{} }
  if ($paseoHash -match '^\$2[aby]\$\d{2}\$[./A-Za-z0-9]{53}$') {
    $cfgObj["daemon"]["auth"]["password"] = $paseoHash.Trim()
  }
  if (-not $cfgObj["daemon"].ContainsKey("relay")) { $cfgObj["daemon"]["relay"] = @{} }
  $cfgObj["daemon"]["relay"]["enabled"] = ($mode -eq "relay")
  $cfgObj | ConvertTo-Json -Depth 8 | Set-Content -Path $cfgFile -Encoding UTF8
  Write-Host "  ✓ Configured ~/.paseo/config.json (string listen, bcrypt hash, mode=$mode, zero 0.0.0.0 exposure)." -ForegroundColor Green

  if (Get-Command paseo -ErrorAction SilentlyContinue) {
    & paseo daemon start
  }
  if ($mode -eq "tailscale") {
    Write-Host "  📱 Mobile Pairing: Install Tailscale & Paseo on your phone -> Connect to ${tsIp}:6768 with your password." -ForegroundColor Yellow
  } elseif ($mode -eq "relay") {
    Write-Host "  📱 Mobile Pairing: Install Paseo on your phone -> Run 'paseo pair --relay' for QR code/link and enter your password." -ForegroundColor Yellow
    if (Get-Command paseo -ErrorAction SilentlyContinue) { & paseo pair --relay }
  } else {
    Write-Host "  • Paseo listener bound strictly to loopback 127.0.0.1:6768." -ForegroundColor DarkGray
  }
}

if ($controlPlane -eq "none") {
  Write-Host "  • Skipped both Orca and Paseo control planes (CLI-only mode)." -ForegroundColor DarkGray
}

Set-Content -Path (Join-Path $SecretsDir "bootstrap.env") -Encoding UTF8 -Value $envLines
Read-Host "  Press Enter to run Stage 6 Convergence & Outside Judge Probe" | Out-Null

# ── Stage 8/8 (Stage 6): Ansible IaC Convergence, Judge Probe & Self-Ejection ─
$proxyEnable = (-not [string]::IsNullOrWhiteSpace($proxyUrl)) -and ($proxyUrl -ne "none")
Write-Stage 8 $TotalStages "Stage 6 · Ansible IaC Convergence, Outside Judge Verification & Self-Ejection"
$hostVarsDir = Join-Path $OpsDir "host_vars"
New-Item -ItemType Directory -Force -Path $hostVarsDir | Out-Null
Set-Content -Path (Join-Path $hostVarsDir "local-workstation.yml") -Encoding UTF8 -Value @(
  "---",
  "ops_workspace_root: `"$($WorkspaceRoot -replace '\\','/')`"",
  "ops_control_plane_choice: `"$controlPlane`"",
  "ops_enable_orca_desktop: $($enableOrcaDesktop.ToString().ToLowerInvariant())",
  "ops_enable_orca_server: $($enableOrcaServer.ToString().ToLowerInvariant())",
  "ops_enable_paseo_daemon: $($enablePaseoDaemon.ToString().ToLowerInvariant())",
  "npm_registry_url: `"$npmMirror`"",
  "pip_index_url: `"$pipMirror`"",
  "workstation_proxy_http_url: `"$proxyUrl`"",
  "workstation_tailscale_ipv4: `"$tsIp`"",
  "orca_bind_mode: `"loopback`"",
  "orca_listen_port: 6867",
  "orca_desktop_proxy_enable: $($proxyEnable.ToString().ToLowerInvariant())",
  "orca_server_proxy_enable: $($proxyEnable.ToString().ToLowerInvariant())",
  "orca_mobile_pairing_connection_mode: `"local-only`"",
  "paseo_mobile_connect_mode: `"$mode`"",
  "paseo_tailscale_ipv4: `"$tsIp`"",
  "paseo_listen_port: 6768"
)
& pwsh -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "env_doctor_probe.ps1") -WorkspaceRoot $WorkspaceRoot
if ($LASTEXITCODE -eq 0) {
  $eject = Read-Host "  All checks passed! Self-eject dev-env-bootstrap from daily skill discovery (~/.agents/skills) now? [y/N]"
  if ($eject -match '^[Yy]') {
    foreach ($linkPath in @(
      (Join-Path $HOME ".agents\skills\dev-env-bootstrap"),
      (Join-Path $HOME ".claude\skills\dev-env-bootstrap")
    )) {
      if ((Test-Path $linkPath) -and ((Get-Item $linkPath).LinkType)) { Remove-Item -Path $linkPath -Force }
    }
    Write-Host "  ✓ Unlinked dev-env-bootstrap from daily skill discovery paths." -ForegroundColor Green
  }
} else {
  Write-Warning "Outside judge reported failing checks; keeping dev-env-bootstrap linked until all checks pass."
}
