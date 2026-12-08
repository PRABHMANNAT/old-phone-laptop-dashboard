#Requires -Version 7.0
[CmdletBinding()]
param(
    [ValidatePattern('^[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,37}[a-zA-Z0-9])?$')]
    [string]$Login = 'PRABHMANNAT'
)

$ErrorActionPreference = 'Stop'
$endpoint = 'http://127.0.0.1:8765/api/settings'
$pageId = 'github-activity'
$node = Get-Command node.exe
if ([int](& $node.Source -p 'process.versions.node.split(".")[0]') -lt 18) {
    throw 'The GitHub activity collector needs Node.js 18 or newer.'
}
$html = (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'github-activity.html') -Raw -Encoding UTF8).Replace('PRABHMANNAT', $Login)
$snapshot = Invoke-WebRequest -Uri $endpoint -TimeoutSec 10
$settings = $snapshot.Content | ConvertFrom-Json
$version = @($snapshot.Headers['X-Config-Version'])[0]
if (-not $version -or $null -eq $settings.pages) {
    throw 'The agent did not return a supported PhoneBox configuration.'
}

$page = $settings.pages | Where-Object id -eq $pageId
if ($page -and ($page.widgets.Count -ne 1 -or $page.widgets[0].type -ne 'html' -or $page.widgets[0].id -ne $pageId)) {
    throw "Page '$pageId' is already in use."
}
if (-not $page) {
    $page = [pscustomobject]@{ id = $pageId; title = 'GitHub'; enabled = $true; widgets = @() }
    $position = [Array]::FindIndex([object[]]$settings.pages, [Predicate[object]]{ param($p) $p.id -eq 'services' })
    $pages = [Collections.Generic.List[object]]::new([object[]]$settings.pages)
    if ($position -lt 0) { $pages.Add($page) } else { $pages.Insert($position, $page) }
    $settings.pages = $pages.ToArray()
}
$page.enabled = $true
$page.widgets = @([pscustomobject]@{
    id = $pageId
    type = 'html'
    x = 0
    y = 0
    w = 12
    h = 6
    options = @{ html = $html; transparent = $true }
    appearance = @{ style = 'seamless'; padding = 0; border = $false; shadow = $false }
})

$directory = Join-Path $env:LOCALAPPDATA 'PhoneBox/dashboard'
[IO.Directory]::CreateDirectory($directory) | Out-Null
$collector = Join-Path $directory 'Update-GitHubActivity.cjs'
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Update-GitHubActivity.cjs') -Destination $collector -Force
$user = [Security.Principal.WindowsIdentity]::GetCurrent().Name
$repeat = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddHours(1)) -RepetitionInterval (New-TimeSpan -Hours 1)
$logon = New-ScheduledTaskTrigger -AtLogOn -User $user
$logon.Delay = 'PT30S'
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
$taskSettings = New-ScheduledTaskSettingsSet -StartWhenAvailable -MultipleInstances IgnoreNew `
    -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 2)
$launch = "& '$($node.Source.Replace("'", "''"))' '$($collector.Replace("'", "''"))' '$Login'; exit " + '$LASTEXITCODE'
$action = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" `
    -Argument ('-NoLogo -NoProfile -NonInteractive -WindowStyle Hidden -Command "' + $launch + '"')
Register-ScheduledTask -TaskName 'PhoneBox GitHub Activity' -Action $action -Trigger @($logon, $repeat) `
    -Principal $principal -Settings $taskSettings -Description 'Refreshes the public GitHub activity panel.' -Force | Out-Null

$body = [Text.Encoding]::UTF8.GetBytes(($settings | ConvertTo-Json -Depth 100))
Invoke-RestMethod -Uri $endpoint -Method Put -Headers @{ 'X-Config-Version' = $version } `
    -ContentType 'application/json; charset=utf-8' -Body $body -TimeoutSec 20 | Out-Null
Start-ScheduledTask -TaskName 'PhoneBox GitHub Activity'
Write-Output "GitHub page installed for $Login with hourly refresh."
