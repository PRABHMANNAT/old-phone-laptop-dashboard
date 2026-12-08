#Requires -Version 7.0
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$endpoint = 'http://127.0.0.1:8765/api/settings'
$html = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'codex-usage.html') -Raw -Encoding UTF8
$node = Get-Command node.exe
if ([int](& $node.Source -p 'process.versions.node.split(".")[0]') -lt 18) {
    throw 'The Codex usage collector needs Node.js 18 or newer.'
}

$snapshot = Invoke-WebRequest -Uri $endpoint -TimeoutSec 10
$settings = $snapshot.Content | ConvertFrom-Json
$version = @($snapshot.Headers['X-Config-Version'])[0]
if (-not $version -or $null -eq $settings.pages) {
    throw 'The agent did not return a supported PhoneBox configuration.'
}

$page = $settings.pages | Where-Object id -eq 'usage'
if (-not $page) {
    $page = [pscustomobject]@{ id = 'usage'; title = 'Usage'; enabled = $true; widgets = @() }
    $settings.pages += $page
}
$native = @($page.widgets | Where-Object {
    $_.id -ne 'codex-dashboard' -and -not (
        $_.type -eq 'quotas' -and ($_.id -eq 'quota' -or 'codex' -in $_.options.providers))
})
if ($native.Count -gt 1 -or ($native.Count -eq 1 -and $native[0].id -ne 'claude-local')) {
    throw 'The Usage page contains other widgets. Move them to a different page before installing this layout.'
}
if ($native.Count) {
    $native[0].x = 0
    $native[0].y = 5
    $native[0].w = 12
    $native[0].h = 1
}
$page.widgets = @([pscustomobject]@{
    id = 'codex-dashboard'
    type = 'html'
    x = 0
    y = 0
    w = 12
    h = 6 - $native.Count
    options = @{ html = $html; transparent = $true }
    appearance = @{ style = 'seamless'; padding = 0; border = $false; shadow = $false }
}) + $native
$page.enabled = $true
$settings.codexBar | Add-Member -NotePropertyName codexLiveQuota -NotePropertyValue $true -Force
$settings.codexBar.providers = @($settings.codexBar.providers + 'codex' | Select-Object -Unique)

$directory = Join-Path $env:LOCALAPPDATA 'PhoneBox/dashboard'
[IO.Directory]::CreateDirectory($directory) | Out-Null
$collector = Join-Path $directory 'Update-CodexUsage.cjs'
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Update-CodexUsage.cjs') -Destination $collector -Force

$user = [Security.Principal.WindowsIdentity]::GetCurrent().Name
$repeat = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddMinutes(15)) -RepetitionInterval (New-TimeSpan -Minutes 15)
$logon = New-ScheduledTaskTrigger -AtLogOn -User $user
$logon.Delay = 'PT20S'
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
$taskSettings = New-ScheduledTaskSettingsSet -StartWhenAvailable -MultipleInstances IgnoreNew `
    -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 1)
$launch = "& '$($node.Source.Replace("'", "''"))' '$($collector.Replace("'", "''"))'; exit " + '$LASTEXITCODE'
$action = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" `
    -Argument ('-NoLogo -NoProfile -NonInteractive -WindowStyle Hidden -Command "' + $launch + '"')
Register-ScheduledTask -TaskName 'PhoneBox Codex Usage' -Action $action -Trigger @($logon, $repeat) `
    -Principal $principal -Settings $taskSettings -Description 'Refreshes the local PhoneBox Codex usage display.' -Force | Out-Null

$body = [Text.Encoding]::UTF8.GetBytes(($settings | ConvertTo-Json -Depth 100))
Invoke-RestMethod -Uri $endpoint -Method Put -Headers @{ 'X-Config-Version' = $version } `
    -ContentType 'application/json; charset=utf-8' -Body $body -TimeoutSec 20 | Out-Null
Start-ScheduledTask -TaskName 'PhoneBox Codex Usage'
Write-Output 'Codex usage page installed and refresh scheduled.'
