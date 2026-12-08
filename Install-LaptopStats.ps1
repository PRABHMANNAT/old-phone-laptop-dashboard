#Requires -Version 7.0
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$endpoint = 'http://127.0.0.1:8765/api/settings'
$html = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'laptop-stats.html') -Raw -Encoding UTF8
$font = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'assets/geist-latin.woff2'))
$html = $html.Replace('assets/geist-latin.woff2', 'data:font/woff2;base64,' + [Convert]::ToBase64String($font))
$snapshot = Invoke-WebRequest -Uri $endpoint -TimeoutSec 10
$settings = $snapshot.Content | ConvertFrom-Json
$version = @($snapshot.Headers['X-Config-Version'])[0]
if (-not $version -or $null -eq $settings.pages) {
    throw 'The agent did not return a supported PhoneBox configuration.'
}

$laptop = $settings.pages | Where-Object id -eq 'desk'
if (-not $laptop) {
    $laptop = [pscustomobject]@{ id = 'desk'; title = 'Laptop'; enabled = $true; widgets = @() }
    $settings.pages += $laptop
}
$storage = $settings.pages | Where-Object id -eq 'laptop-storage'
if ($storage -and ($storage.widgets.Count -ne 1 -or $storage.widgets[0].id -ne 'laptop-storage')) {
    throw "Page 'laptop-storage' is already in use."
}
if (-not $storage) {
    $storage = [pscustomobject]@{ id = 'laptop-storage'; title = 'Storage & Network'; enabled = $true; widgets = @() }
    $pages = [Collections.Generic.List[object]]::new([object[]]$settings.pages)
    $pages.Insert(($pages.IndexOf($laptop) + 1), $storage)
    $settings.pages = $pages.ToArray()
}

$storageHtml = $html.Replace('data-view="performance"', 'data-view="io"')
$storageHtml = $storageHtml.Replace('Laptop performance', 'Storage &amp; network')
$panels = @(
    @{ Page = $laptop; Title = 'Laptop'; Widget = 'laptop-stats'; Html = $html }
    @{ Page = $storage; Title = 'Storage & Network'; Widget = 'laptop-storage'; Html = $storageHtml }
)
foreach ($panel in $panels) {
    $panel.Page.title = $panel.Title
    $panel.Page.enabled = $true
    $panel.Page.widgets = @([pscustomobject]@{
        id = $panel.Widget
        type = 'html'
        x = 0
        y = 0
        w = 12
        h = 6
        options = @{ html = $panel.Html; transparent = $true }
        appearance = @{ style = 'seamless'; padding = 0; border = $false; shadow = $false }
    })
}

$body = [Text.Encoding]::UTF8.GetBytes(($settings | ConvertTo-Json -Depth 100))
Invoke-RestMethod -Uri $endpoint -Method Put -Headers @{ 'X-Config-Version' = $version } `
    -ContentType 'application/json; charset=utf-8' -Body $body -TimeoutSec 20 | Out-Null

Write-Output 'Installed Laptop and Storage & Network.'
