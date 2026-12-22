# AnyDesk helper for the /anydesk Claude Code skill (Windows).
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File anydesk.ps1 [on|off|status|new-password]
# Prints KEY=value lines: ID, STATUS, PASSWORD, UNATTENDED, NOTE, ERROR.

param([string]$Action = 'on')
$ErrorActionPreference = 'Continue'
$Action = $Action.Trim().ToLower()
if ($Action -eq '') { $Action = 'on' }
if ($Action -notin @('on', 'off', 'status', 'new-password')) {
    Write-Output "ERROR=bad_action ($Action). Use on, off, status or new-password."
    exit 2
}

function Find-AnyDesk {
    $candidates = @(
        $env:ANYDESK_PATH,
        "${env:ProgramFiles(x86)}\AnyDesk\AnyDesk.exe",
        "$env:ProgramFiles\AnyDesk\AnyDesk.exe",
        "$env:LOCALAPPDATA\AnyDesk\AnyDesk.exe",
        "$env:USERPROFILE\Downloads\AnyDesk.exe",
        "$env:USERPROFILE\Desktop\AnyDesk.exe"
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path -LiteralPath $c)) { return $c }
    }
    $cmd = Get-Command AnyDesk.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    # Last resort: any AnyDesk.exe in Downloads (portable versions are often renamed AnyDesk (1).exe)
    $found = Get-ChildItem "$env:USERPROFILE\Downloads" -Filter 'AnyDesk*.exe' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($found) { return $found.FullName }
    return $null
}

function Invoke-AD([string[]]$AdArgs) {
    # AnyDesk is a GUI app: piping makes PowerShell wait for it and capture stdout.
    $out = & $script:Exe @AdArgs 2>$null | Out-String
    return $out.Trim()
}

function Get-Id {
    $raw = Invoke-AD @('--get-id')
    if ($raw -match '(\d{6,12})') { return $Matches[1] }
    # Newer versions can also have an alias like name@ad
    if ($raw -match '(\S+@ad)') { return $Matches[1] }
    return $null
}

function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    return (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
}

function New-RandomPassword {
    $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789'.ToCharArray()
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    $bytes = New-Object byte[] 14
    $rng.GetBytes($bytes)
    return -join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] })
}

function Set-Password([string]$pw) {
    # AnyDesk 7+ expects a permission profile; older versions take no argument.
    $pw | & $script:Exe --set-password _full_access 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { return $true }
    $pw | & $script:Exe --set-password 2>$null | Out-Null
    return ($LASTEXITCODE -eq 0)
}

$script:Exe = Find-AnyDesk
if (-not $script:Exe) {
    Write-Output 'ERROR=not_found'
    Write-Output 'NOTE=AnyDesk introuvable. Installe-le ou definis ANYDESK_PATH vers AnyDesk.exe.'
    exit 1
}
Write-Output "NOTE=AnyDesk: $script:Exe"

if ($Action -eq 'off') {
    if (Test-Admin) {
        if (Set-Password (New-RandomPassword)) { Write-Output 'NOTE=Mot de passe change: l''ancien ne fonctionne plus.' }
    } else {
        Write-Output 'NOTE=Pas admin: mot de passe non change.'
    }
    # Never stop the AnyDesk service: restarting it needs a UAC prompt that nobody
    # can accept remotely. Only close the AnyDesk windows of the user session.
    $svcInfo = Get-CimInstance Win32_Service -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like 'AnyDesk*' } | Select-Object -First 1
    if ($svcInfo) {
        $svcPid = [int]$svcInfo.ProcessId
        Get-Process -Name 'AnyDesk*' -ErrorAction SilentlyContinue |
            Where-Object { $_.SessionId -ne 0 -and $_.Id -ne $svcPid } |
            Stop-Process -Force -ErrorAction SilentlyContinue
        Write-Output 'STATUS=window_closed'
        if ($svcInfo.State -eq 'Running') {
            Write-Output 'NOTE=Fenetre AnyDesk fermee. Le service reste actif: le PC reste joignable avec le mot de passe d''acces sans surveillance, et /anydesk on marchera sans demande admin.'
        } else {
            Write-Output "NOTE=Fenetre AnyDesk fermee. Le service est deja arrete ($($svcInfo.State))."
        }
        exit 0
    }
    # Portable AnyDesk (no service): closing the processes closes access.
    Get-Process -Name 'AnyDesk*' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    if (Get-Process -Name 'AnyDesk*' -ErrorAction SilentlyContinue) {
        Write-Output 'STATUS=still_running'
    } else {
        Write-Output 'STATUS=stopped'
    }
    exit 0
}

# Installed AnyDesk runs as a Windows service. If that service is stopped, launching
# AnyDesk.exe pops a UAC prompt that nobody can accept remotely: report it instead.
$svc = Get-Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'AnyDesk*' } | Select-Object -First 1
if ($svc -and $svc.Status -ne 'Running') {
    if ($Action -ne 'status' -and (Test-Admin)) {
        try {
            Start-Service -Name $svc.Name -ErrorAction Stop
            Write-Output 'NOTE=Service AnyDesk redemarre.'
        } catch {
            Write-Output "NOTE=Echec du demarrage du service: $($_.Exception.Message)"
        }
        $svc.Refresh()
    }
    if ($svc.Status -ne 'Running') {
        Write-Output 'STATUS=service_stopped'
        Write-Output 'ERROR=service_stopped'
        Write-Output "NOTE=Le service $($svc.Name) est arrete. Le redemarrer demande les droits admin: Claude Code lance en administrateur, ou quelqu'un devant le PC."
        exit 1
    }
}

if ($Action -ne 'status') {
    if (-not (Get-Process -Name 'AnyDesk*' -ErrorAction SilentlyContinue)) {
        Start-Process -FilePath $script:Exe | Out-Null
        Write-Output 'NOTE=AnyDesk demarre.'
    }
}

# Wait until AnyDesk reports an ID and is online (up to ~45 s).
$id = $null; $status = ''
for ($i = 0; $i -lt 15; $i++) {
    $id = Get-Id
    $status = (Invoke-AD @('--get-status')).ToLower()
    if ($id -and $status -match 'online') { break }
    if ($Action -eq 'status') { break }
    Start-Sleep -Seconds 3
}

if ($id) { Write-Output "ID=$id" } else { Write-Output 'ERROR=no_id' }
if ($status -match 'online') { Write-Output 'STATUS=online' }
elseif ($status) { Write-Output "STATUS=$status" }
else { Write-Output 'STATUS=unknown' }

if ($Action -eq 'new-password') {
    if (Test-Admin) {
        $pw = New-RandomPassword
        if (Set-Password $pw) {
            Write-Output "PASSWORD=$pw"
            Write-Output 'UNATTENDED=yes'
        } else {
            Write-Output 'PASSWORD=unchanged'
            Write-Output 'ERROR=set_password_failed'
        }
    } else {
        Write-Output 'PASSWORD=unchanged'
        Write-Output 'ERROR=not_admin'
        Write-Output 'NOTE=Lance Claude Code en administrateur pour changer le mot de passe a distance.'
    }
} else {
    Write-Output 'PASSWORD=unchanged'
    Write-Output 'UNATTENDED=unknown'
}
exit 0
