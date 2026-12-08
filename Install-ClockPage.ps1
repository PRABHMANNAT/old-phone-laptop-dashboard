#Requires -Version 7.0
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$endpoint = 'http://127.0.0.1:8765/api/settings'
$pageId = 'dual-clock'
$widgetId = 'india-sydney'
$html = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'clock.html') -Raw -Encoding UTF8
foreach ($filename in @('golden-temple.webp', 'sydney-opera-house.webp')) {
    $asset = "assets/$filename"
    $bytes = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot $asset))
    $html = $html.Replace('src="' + $asset + '"', 'src="data:image/webp;base64,' + [Convert]::ToBase64String($bytes) + '"')
}

$snapshot = Invoke-WebRequest -UseBasicParsing -Uri $endpoint -TimeoutSec 10
$settings = $snapshot.Content | ConvertFrom-Json
$version = @($snapshot.Headers['X-Config-Version'])[0]
if (-not $version -or -not $settings.display -or $null -eq $settings.pages) {
    throw 'The agent did not return a supported PhoneBox configuration.'
}

$page = $settings.pages | Where-Object id -eq $pageId
if ($page) {
    if (@($page.widgets).Count -ne 1 -or $page.widgets[0].id -ne $widgetId -or $page.widgets[0].type -ne 'html') {
        throw "Page '$pageId' is already in use."
    }
} else {
    $page = [pscustomobject]@{
        id = $pageId
        title = 'World Clock'
        enabled = $true
        idleSec = 0
        widgets = @([pscustomobject]@{
            id = $widgetId
            type = 'html'
            x = 0
            y = 0
            w = 12
            h = 6
        })
    }
}

$page.enabled = $true
$page | Add-Member -NotePropertyName appearance -NotePropertyValue @{ pagePadding = 4 } -Force
$page.widgets[0] | Add-Member -NotePropertyName appearance -NotePropertyValue @{
    style = 'seamless'
    padding = 0
    radius = 0
    border = $false
    shadow = $false
    useGlobalFill = $false
    widgetFill = 0
} -Force
$page.widgets[0] | Add-Member -NotePropertyName options -NotePropertyValue @{
    html = $html
    transparent = $true
} -Force
$settings.pages = @($page) + @($settings.pages | Where-Object id -ne $pageId)
$settings.display | Add-Member -NotePropertyName homePage -NotePropertyValue $pageId -Force
$body = [Text.Encoding]::UTF8.GetBytes(($settings | ConvertTo-Json -Depth 100))
Invoke-RestMethod -Uri $endpoint -Method Put -Headers @{ 'X-Config-Version' = $version } `
    -ContentType 'application/json; charset=utf-8' -Body $body -TimeoutSec 20 | Out-Null

Write-Output 'World Clock is now the first PhoneBox page.'
