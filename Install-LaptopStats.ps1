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

$page = $settings.pages | Where-Object id -eq 'desk'
if (-not $page) {
    $page = [pscustomobject]@{ id = 'desk'; title = 'Laptop'; enabled = $true; widgets = @() }
    $settings.pages += $page
}
$page.title = 'Laptop'
$page.enabled = $true
$page.widgets = @([pscustomobject]@{
    id = 'laptop-stats'
    type = 'html'
    x = 0
    y = 0
    w = 12
    h = 6
    options = @{ html = $html; transparent = $true }
    appearance = @{ style = 'seamless'; padding = 0; border = $false; shadow = $false }
})

$body = [Text.Encoding]::UTF8.GetBytes(($settings | ConvertTo-Json -Depth 100))
Invoke-RestMethod -Uri $endpoint -Method Put -Headers @{ 'X-Config-Version' = $version } `
    -ContentType 'application/json; charset=utf-8' -Body $body -TimeoutSec 20 | Out-Null

Write-Output 'Laptop stats installed on the Desk page.'
