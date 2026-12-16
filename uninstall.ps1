# Removes what install.ps1 added: the scheduled task, the Program Files folder, the desktop shortcut
# and the Start at sign-in entry.
$ErrorActionPreference = 'Stop'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    $p = Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $argList -Wait -PassThru
    if ($p.ExitCode -eq 0) { Write-Host 'switch2mouse removed.' } else { Write-Host "Uninstall failed (exit code $($p.ExitCode))." }
    exit $p.ExitCode
}

try {
    $running = Get-Process -Name switch2mouse -ErrorAction SilentlyContinue
    if ($running) {
        $running | Stop-Process -Force
        $running | ForEach-Object { $_.WaitForExit(5000) | Out-Null }
    }
    if (Get-ScheduledTask -TaskName 'switch2mouse' -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName 'switch2mouse' -Confirm:$false
    }
    $programFiles = [Environment]::GetFolderPath('ProgramFiles')
    if (-not $programFiles) { throw 'Could not find the Program Files folder.' }
    $dir = Join-Path $programFiles 'switch2mouse'
    if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
    $lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'switch2mouse.lnk'
    if (Test-Path -LiteralPath $lnk) { Remove-Item -LiteralPath $lnk -Force }

    # The signed-in user's Start at sign-in entry (HKEY_USERS: this may run as another administrator).
    $user = (Get-CimInstance Win32_ComputerSystem).UserName
    if (-not $user) { $user = [Security.Principal.WindowsIdentity]::GetCurrent().Name }
    $sid = (New-Object Security.Principal.NTAccount($user)).Translate([Security.Principal.SecurityIdentifier]).Value
    foreach ($key in 'Run', 'Explorer\StartupApproved\Run') {
        $path = "Registry::HKEY_USERS\$sid\Software\Microsoft\Windows\CurrentVersion\$key"
        if (Get-ItemProperty -LiteralPath $path -Name 'switch2mouse' -ErrorAction SilentlyContinue) {
            Remove-ItemProperty -LiteralPath $path -Name 'switch2mouse'
        }
    }
    Write-Host 'switch2mouse removed.'
    exit 0
}
catch {
    Write-Host "Uninstall failed: $($_.Exception.Message)" -ForegroundColor Red
    Read-Host 'Press Enter to close'
    exit 1
}
