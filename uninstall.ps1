# Removes what install.ps1 added: the scheduled task, the Program Files folder and the desktop shortcut.
$ErrorActionPreference = 'Stop'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    $p = Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $argList -Wait -PassThru
    if ($p.ExitCode -eq 0) { Write-Host 'padmouse removed.' } else { Write-Host "Uninstall failed (exit code $($p.ExitCode))." }
    exit $p.ExitCode
}

try {
    $running = Get-Process -Name padmouse -ErrorAction SilentlyContinue
    if ($running) {
        $running | Stop-Process -Force
        $running | ForEach-Object { $_.WaitForExit(5000) | Out-Null }
    }
    if (Get-ScheduledTask -TaskName 'padmouse' -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName 'padmouse' -Confirm:$false
    }
    $programFiles = [Environment]::GetFolderPath('ProgramFiles')
    if (-not $programFiles) { throw 'Could not find the Program Files folder.' }
    $dir = Join-Path $programFiles 'padmouse'
    if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
    $lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'padmouse.lnk'
    if (Test-Path -LiteralPath $lnk) { Remove-Item -LiteralPath $lnk -Force }
    Write-Host 'padmouse removed.'
    exit 0
}
catch {
    Write-Host "Uninstall failed: $($_.Exception.Message)" -ForegroundColor Red
    Read-Host 'Press Enter to close'
    exit 1
}
