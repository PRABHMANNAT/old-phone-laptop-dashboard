#Requires -Version 7.0
[CmdletBinding()]
param([switch]$EnableCodexApprovals)

$ErrorActionPreference = 'Stop'
$agent = 'http://127.0.0.1:8765'
$taskName = 'PhoneBox Windows Notifications'
$pageId = 'notifications'
$windowsPowerShell = Join-Path $env:SystemRoot 'System32/WindowsPowerShell/v1.0/powershell.exe'
$source = Join-Path $PSScriptRoot 'Watch-WindowsNotifications.ps1'
& $windowsPowerShell -NoProfile -NonInteractive -File $source -Check
if ($LASTEXITCODE -ne 0) { throw 'Windows notification access check failed.' }

$snapshot = Invoke-WebRequest "$agent/api/settings" -TimeoutSec 10
$settings = $snapshot.Content | ConvertFrom-Json
$version = @($snapshot.Headers['X-Config-Version'])[0]
if (-not $version -or $null -eq $settings.pages) {
    throw 'The agent did not return a supported PhoneBox configuration.'
}

$page = $settings.pages | Where-Object id -eq $pageId
if ($page -and ($page.widgets.Count -ne 2 -or $page.widgets[0].id -ne 'notification-sessions' -or $page.widgets[1].id -ne 'windows-inbox')) {
    throw "Page '$pageId' is already in use."
}
if (-not $page) {
    $page = [pscustomobject]@{ id = $pageId; title = 'Notifications'; enabled = $true; widgets = @() }
    $settings.pages += $page
}
$page.title = 'Notifications'
$page.enabled = $true
$page.widgets = @(
    @{ id = 'notification-sessions'; type = 'sessions'; x = 0; y = 0; w = 5; h = 6; options = @{ layout = 'list' } }
    @{ id = 'windows-inbox'; type = 'inbox'; x = 5; y = 0; w = 7; h = 6; options = @{} }
)
$settings.display.finishToast = $true
if ($EnableCodexApprovals) {
    $hook = Invoke-RestMethod "$agent/api/codex/hook" -TimeoutSec 10
    if (-not $hook.installed) { Invoke-RestMethod "$agent/api/codex/hook" -Method Post -TimeoutSec 15 | Out-Null }
    $settings.claude.phoneApprovals = $true
}

$body = [Text.Encoding]::UTF8.GetBytes(($settings | ConvertTo-Json -Depth 100))
$update = @{
    Uri = "$agent/api/settings"; Method = 'Put'; Headers = @{ 'X-Config-Version' = $version }
    ContentType = 'application/json; charset=utf-8'; Body = $body; TimeoutSec = 20
}
Invoke-RestMethod @update | Out-Null

$directory = Join-Path $env:LOCALAPPDATA 'PhoneBox/dashboard'
[IO.Directory]::CreateDirectory($directory) | Out-Null
$bridge = Join-Path $directory 'Watch-WindowsNotifications.ps1'
if (Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue) {
    Stop-ScheduledTask -TaskName $taskName
}
Copy-Item -LiteralPath $source -Destination $bridge -Force
$user = [Security.Principal.WindowsIdentity]::GetCurrent().Name
$schedule = @{
    TaskName = $taskName
    Action = New-ScheduledTaskAction -Execute $windowsPowerShell -Argument "-NoLogo -NoProfile -NonInteractive -WindowStyle Hidden -File `"$bridge`""
    Trigger = New-ScheduledTaskTrigger -AtLogOn -User $user
    Principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
    Settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -MultipleInstances IgnoreNew -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1)
    Description = 'Mirrors newly received Windows app notifications to PhoneBox over loopback.'
}
Register-ScheduledTask @schedule -Force | Out-Null
Start-ScheduledTask -TaskName $taskName

Write-Output 'Notifications page installed. The Windows notification bridge starts at sign-in.'
if ($EnableCodexApprovals) {
    Write-Output 'Open a new Codex session and review the PhoneBox PermissionRequest hook in Settings > Hooks or /hooks.'
}
