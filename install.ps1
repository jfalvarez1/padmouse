# Installs switch2mouse so it runs with administrator rights without a UAC prompt on every start.
# Copies switch2mouse.exe to Program Files (only administrators can change files there) and registers
# a scheduled task named "switch2mouse" that starts it with highest privileges for the current user.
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
    if ($p.ExitCode -eq 0) { Write-Host 'switch2mouse installed.' } else { Write-Host "Install failed (exit code $($p.ExitCode))." }
    exit $p.ExitCode
}

try {
    $source = Join-Path $PSScriptRoot 'switch2mouse.exe'
    if (-not (Test-Path -LiteralPath $source)) {
        throw 'switch2mouse.exe was not found next to install.ps1. Build it first with build.cmd.'
    }
    $programFiles = [Environment]::GetFolderPath('ProgramFiles')
    if (-not $programFiles) { throw 'Could not find the Program Files folder.' }
    $dir = Join-Path $programFiles 'switch2mouse'
    $exe = Join-Path $dir 'switch2mouse.exe'

    $running = Get-Process -Name switch2mouse -ErrorAction SilentlyContinue
    if ($running) {
        $running | Stop-Process -Force
        $running | ForEach-Object { $_.WaitForExit(5000) | Out-Null }
    }

    # Earlier versions were called padmouse. Remove such an install, so two copies do not both move
    # the cursor, and carry its settings over.
    $old = Get-Process -Name padmouse -ErrorAction SilentlyContinue
    if ($old) {
        $old | Stop-Process -Force
        $old | ForEach-Object { $_.WaitForExit(5000) | Out-Null }
    }
    if (Get-ScheduledTask -TaskName 'padmouse' -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName 'padmouse' -Confirm:$false
    }
    $oldDir = Join-Path $programFiles 'padmouse'
    if (Test-Path -LiteralPath (Join-Path $oldDir 'padmouse.exe')) {
        $oldIni = Join-Path $oldDir 'padmouse.ini'
        $newIni = Join-Path $dir 'switch2mouse.ini'
        if ((Test-Path -LiteralPath $oldIni) -and -not (Test-Path -LiteralPath $newIni)) {
            New-Item -ItemType Directory -Force -Path $dir | Out-Null
            Copy-Item -LiteralPath $oldIni -Destination $newIni
            Write-Host "Carried your settings over from $oldIni"
        }
        Remove-Item -LiteralPath $oldDir -Recurse -Force
    }
    $oldLnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'padmouse.lnk'
    if (Test-Path -LiteralPath $oldLnk) { Remove-Item -LiteralPath $oldLnk -Force }

    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Copy-Item -LiteralPath $source -Destination $exe -Force

    $iniSource = Join-Path $PSScriptRoot 'switch2mouse.ini'
    $iniTarget = Join-Path $dir 'switch2mouse.ini'
    if (Test-Path -LiteralPath $iniTarget) {
        Write-Host "Kept your existing settings: $iniTarget"
    } elseif (Test-Path -LiteralPath $iniSource) {
        Copy-Item -LiteralPath $iniSource -Destination $iniTarget
    } else {
        Write-Host 'switch2mouse.ini not found next to install.ps1; switch2mouse will use its built-in defaults.'
    }

    $user = (Get-CimInstance Win32_ComputerSystem).UserName
    if (-not $user) { $user = [Security.Principal.WindowsIdentity]::GetCurrent().Name }

    $task = @{
        TaskName    = 'switch2mouse'
        Description = 'Switch 2 Pro Controller as a mouse (switch2mouse)'
        Action      = New-ScheduledTaskAction -Execute $exe -Argument '--from-task' -WorkingDirectory $dir
        Principal   = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Highest
        Settings    = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -Priority 4 `
                          -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew
        Force       = $true
    }
    if ($StartAtLogon) { $task.Trigger = New-ScheduledTaskTrigger -AtLogOn -User $user }
    Register-ScheduledTask @task | Out-Null

    $shell = New-Object -ComObject WScript.Shell
    $lnk = $shell.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'switch2mouse.lnk'))
    $lnk.TargetPath = $exe
    $lnk.WorkingDirectory = $dir
    $lnk.Description = 'Controller as mouse (Capture toggles)'
    $icon = Join-Path ([Environment]::GetFolderPath('System')) 'joy.cpl'
    if (Test-Path -LiteralPath $icon) { $lnk.IconLocation = "$icon,0" }
    $lnk.Save()

    Start-ScheduledTask -TaskName 'switch2mouse'
    Write-Host "Installed to $exe and started."
    if ($StartAtLogon) { Write-Host 'switch2mouse will also start when you sign in.' }
    exit 0
}
catch {
    Write-Host "Install failed: $($_.Exception.Message)" -ForegroundColor Red
    Read-Host 'Press Enter to close'
    exit 1
}
