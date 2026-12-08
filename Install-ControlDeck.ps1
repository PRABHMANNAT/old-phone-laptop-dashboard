#Requires -Version 7.0
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$endpoint = 'http://127.0.0.1:8765/api/settings'
$html = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'control-deck-header.html') -Raw -Encoding UTF8
$font = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'assets/geist-latin.woff2'))
$html = $html.Replace('assets/geist-latin.woff2', 'data:font/woff2;base64,' + [Convert]::ToBase64String($font))
$icons = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'assets/windows-controls-icons.png'))
$dashboardDirectory = Join-Path $env:LOCALAPPDATA 'PhoneBox/dashboard'
$closeScript = Join-Path $dashboardDirectory 'Close-LaptopApps.ps1'
$windowsPowerShell = Join-Path $env:SystemRoot 'System32/WindowsPowerShell/v1.0/powershell.exe'

$snapshot = Invoke-WebRequest -Uri $endpoint -TimeoutSec 10
$settings = $snapshot.Content | ConvertFrom-Json
$version = @($snapshot.Headers['X-Config-Version'])[0]
if (-not $version -or $null -eq $settings.pages -or $null -eq $settings.shortcuts) {
    throw 'The agent did not return a supported PhoneBox configuration.'
}

$shortcuts = @(
    @{ id = 'laptop-deck-lock'; label = 'Lock PC'; cmd = 'builtin:lock' }
    @{ id = 'laptop-deck-sound-settings'; label = 'Sound settings'; cmd = 'ms-settings:sound' }
    @{ id = 'laptop-deck-desktop'; label = 'Show desktop'; cmd = 'builtin:keys'; args = 'win+d' }
    @{ id = 'laptop-deck-explorer'; label = 'File Explorer'; cmd = 'builtin:keys'; args = 'win+e' }
    @{ id = 'laptop-deck-task-manager'; label = 'Task Manager'; cmd = 'taskmgr.exe' }
    @{ id = 'laptop-deck-quick-settings'; label = 'Quick Settings'; cmd = 'builtin:keys'; args = 'win+a' }
    @{ id = 'laptop-deck-windows-settings'; label = 'Windows Settings'; cmd = 'builtin:keys'; args = 'win+i' }
    @{ id = 'laptop-deck-display-reset'; label = 'Reset Display'; cmd = 'builtin:keys'; args = 'win+ctrl+shift+b' }
    @{ id = 'laptop-deck-screenshot'; label = 'Screenshot'; cmd = 'builtin:keys'; args = 'win+printscreen' }
    @{ id = 'laptop-deck-snip'; label = 'Snip Area'; cmd = 'builtin:keys'; args = 'win+shift+s' }
    @{ id = 'laptop-deck-display-mode'; label = 'Display Mode'; cmd = 'builtin:keys'; args = 'win+p' }
    @{ id = 'laptop-deck-windows-notifications'; label = 'Notifications'; cmd = 'builtin:keys'; args = 'win+n' }
    @{ id = 'laptop-deck-close-apps'; label = 'Close Apps'; cmd = $windowsPowerShell
       args = "-NoLogo -NoProfile -NonInteractive -WindowStyle Hidden -File `"$closeScript`"" }
)
foreach ($shortcut in $shortcuts) {
    $existing = $settings.shortcuts | Where-Object id -eq $shortcut.id
    if ($existing -and ($existing.cmd -ne $shortcut.cmd -or [string]$existing.args -ne [string]$shortcut.args -or $existing.toggle -or $existing.value -or $existing.cwd)) {
        throw "Shortcut '$($shortcut.id)' is already in use."
    }
    if (-not $existing) { $settings.shortcuts += $shortcut }
}

$card = @{
    style = 'flat'; radius = 14; border = $true; shadow = $false
    font = 'sans'; fontScale = 120; controlColor = '#f1f1f1'; controlFill = 10
    sliderColor = '#f1f1f1'; sliderFill = 88
}
$mixerCard = $card.Clone()
$mixerCard.fontScale = 113
$mixerCard.padding = 12
$outputCard = $card.Clone()
$outputCard.padding = 11
$outputLabels = @()
try {
    $deck = Invoke-RestMethod 'http://127.0.0.1:8765/api/controls/state' -TimeoutSec 4
    $outputLabels = @($deck.audio.devices | Where-Object direction -eq 'output' | ForEach-Object {
        $name = $_.name -replace '[\r\n]', ' '
        $label = $name -replace '\s+\(.*\)$', '' -replace '^Speaker$', 'Speakers'
        if ($label -and $label -ne $name) { "$name = $label" }
    })
} catch {
    # The native picker can display full names when discovery has not completed.
}

$headerAppearance = @{ style = 'borderless'; padding = 0; border = $false; shadow = $false }
$audioWidgets = @(
    @{ id = 'laptop-deck-header'; type = 'html'; x = 0; y = 0; w = 12; h = 1
       options = @{ html = $html; transparent = $true }; appearance = $headerAppearance }
    @{ id = 'laptop-deck-mic'; type = 'microphone'; x = 0; y = 1; w = 5; h = 5
       options = @{ title = 'Microphone'; layout = 'mute' }; appearance = $card }
    @{ id = 'laptop-deck-volume'; type = 'volume'; x = 5; y = 1; w = 7; h = 2
       options = @{}; appearance = $card }
    @{ id = 'laptop-deck-output'; type = 'audio-outputs'; x = 5; y = 3; w = 7; h = 3
       options = @{ title = 'Audio output'; layout = 'horizontal'; role = 'all'; labels = $outputLabels -join "`n" }; appearance = $outputCard }
)
$mediaHtml = $html.Replace('<body data-view="audio">', '<body data-view="media">')
$mediaWidgets = @(
    @{ id = 'laptop-media-header'; type = 'html'; x = 0; y = 0; w = 12; h = 1
       options = @{ html = $mediaHtml; transparent = $true }; appearance = $headerAppearance }
    @{ id = 'laptop-deck-media'; type = 'media'; x = 0; y = 1; w = 7; h = 5
       options = @{ align = 'center' }; appearance = $card }
    @{ id = 'laptop-deck-mixer'; type = 'audio-mixer'; x = 7; y = 1; w = 5; h = 5
       options = @{ title = 'App mixer'; layout = 'vertical' }; appearance = $mixerCard }
)
$systemHtml = $html.Replace('<body data-view="audio">', '<body data-view="system">')
$systemHtml = $systemHtml.Replace('assets/windows-controls-icons.png', 'data:image/png;base64,' + [Convert]::ToBase64String($icons))
$systemWidgets = @(
    @{ id = 'laptop-system-panel'; type = 'html'; x = 0; y = 0; w = 12; h = 6
       options = @{ html = $systemHtml; transparent = $true }; appearance = $headerAppearance }
)

$layouts = @(
    @{ Id = 'laptop-control-deck'; Title = 'Audio Controls'; Widgets = $audioWidgets }
    @{ Id = 'laptop-media-system'; Title = 'Media & Sound'; Widgets = $mediaWidgets }
    @{ Id = 'laptop-system-controls'; Title = 'Laptop Controls'; Widgets = $systemWidgets }
)
$pages = [Collections.Generic.List[object]]::new([object[]]$settings.pages)
$anchor = $settings.pages | Where-Object id -eq 'laptop-storage'
if (-not $anchor) { $anchor = $settings.pages | Where-Object id -eq 'desk' }
foreach ($layout in $layouts) {
    $page = $pages | Where-Object id -eq $layout.Id
    if ($page -and -not ($page.widgets | Where-Object id -eq $layout.Widgets[0].id)) {
        throw "Page '$($layout.Id)' is already in use."
    }
    if (-not $page) {
        $page = [pscustomobject]@{ id = $layout.Id; title = $layout.Title; enabled = $true; widgets = @() }
        if ($anchor) { $pages.Insert(($pages.IndexOf($anchor) + 1), $page) }
        else { $pages.Add($page) }
    }
    $page.title = $layout.Title
    $page.enabled = $true
    $page | Add-Member -NotePropertyName appearance -NotePropertyValue @{ gap = 8; pagePadding = 11 } -Force
    $page.widgets = $layout.Widgets
    $anchor = $page
}
$settings.pages = $pages.ToArray()

$body = [Text.Encoding]::UTF8.GetBytes(($settings | ConvertTo-Json -Depth 100))
$request = @{
    Uri = $endpoint; Method = 'Put'; Headers = @{ 'X-Config-Version' = $version }
    ContentType = 'application/json; charset=utf-8'; Body = $body; TimeoutSec = 20
}
[IO.Directory]::CreateDirectory($dashboardDirectory) | Out-Null
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Close-LaptopApps.ps1') -Destination $closeScript -Force
Invoke-RestMethod @request | Out-Null
Write-Output 'Installed Audio Controls, Media & Sound, and Laptop Controls.'
