# Installs padmouse so it runs with administrator rights without a UAC prompt on every start.
# Copies padmouse.exe to Program Files (only administrators can change files there) and registers
# a scheduled task named "padmouse" that starts it with highest privileges for the current user.
param(
    [switch]$StartAtLogon
)
$ErrorActionPreference = 'Stop'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    if ($StartAtLogon) { $argList += '-StartAtLogon' }
    $p = Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $argList -Wait -PassThru
    if ($p.ExitCode -eq 0) { Write-Host 'padmouse installed.' } else { Write-Host "Install failed (exit code $($p.ExitCode))." }
    exit $p.ExitCode
}

try {
    $source = Join-Path $PSScriptRoot 'padmouse.exe'
    if (-not (Test-Path -LiteralPath $source)) {
        throw 'padmouse.exe was not found next to install.ps1. Build it first with build.cmd.'
    }
    $programFiles = [Environment]::GetFolderPath('ProgramFiles')
    if (-not $programFiles) { throw 'Could not find the Program Files folder.' }
    $dir = Join-Path $programFiles 'padmouse'
    $exe = Join-Path $dir 'padmouse.exe'

    $running = Get-Process -Name padmouse -ErrorAction SilentlyContinue
    if ($running) {
        $running | Stop-Process -Force
        $running | ForEach-Object { $_.WaitForExit(5000) | Out-Null }
    }

    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Copy-Item -LiteralPath $source -Destination $exe -Force

    $iniSource = Join-Path $PSScriptRoot 'padmouse.ini'
    $iniTarget = Join-Path $dir 'padmouse.ini'
    if (Test-Path -LiteralPath $iniTarget) {
        Write-Host "Kept your existing settings: $iniTarget"
    } elseif (Test-Path -LiteralPath $iniSource) {
        Copy-Item -LiteralPath $iniSource -Destination $iniTarget
    } else {
        Write-Host 'padmouse.ini not found next to install.ps1; padmouse will use its built-in defaults.'
    }

    $user = (Get-CimInstance Win32_ComputerSystem).UserName
    if (-not $user) { $user = [Security.Principal.WindowsIdentity]::GetCurrent().Name }

    $task = @{
        TaskName    = 'padmouse'
        Description = 'Switch 2 Pro Controller as a mouse (padmouse)'
        Action      = New-ScheduledTaskAction -Execute $exe -Argument '--from-task' -WorkingDirectory $dir
        Principal   = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Highest
        Settings    = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -Priority 4 `
                          -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew
        Force       = $true
    }
    if ($StartAtLogon) { $task.Trigger = New-ScheduledTaskTrigger -AtLogOn -User $user }
    Register-ScheduledTask @task | Out-Null

    $shell = New-Object -ComObject WScript.Shell
    $lnk = $shell.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'padmouse.lnk'))
    $lnk.TargetPath = $exe
    $lnk.WorkingDirectory = $dir
    $lnk.Description = 'Controller as mouse (Capture toggles)'
    $icon = Join-Path ([Environment]::GetFolderPath('System')) 'joy.cpl'
    if (Test-Path -LiteralPath $icon) { $lnk.IconLocation = "$icon,0" }
    $lnk.Save()

    Start-ScheduledTask -TaskName 'padmouse'
    Write-Host "Installed to $exe and started."
    if ($StartAtLogon) { Write-Host 'padmouse will also start when you sign in.' }
    exit 0
}
catch {
    Write-Host "Install failed: $($_.Exception.Message)" -ForegroundColor Red
    Read-Host 'Press Enter to close'
    exit 1
}
