#Requires -Version 7.0
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$api = 'http://127.0.0.1:8765/api'
$pageId = 'ai-launcher'
$widgetId = 'ai-launcher-grid'
$apps = @(Get-StartApps)
$explorer = Join-Path $env:SystemRoot 'explorer.exe'
$curl = Join-Path $env:SystemRoot 'System32/curl.exe'

# Keep these entries in order. Their positions identify the shortcuts in saved layouts.
$entries = @(
    @{ id = 'codex'; name = 'Codex'; file = 'codex-color.svg'; app = '^OpenAI\.Codex_' }
    @{ id = 'claude-app'; name = 'Claude App'; file = 'claude-color.svg'; app = '^(Claude_|Anthropic\.Claude_)' }
    @{ id = 'chatgpt'; name = 'ChatGPT Web'; file = 'openai.svg'; tint = '#f2f4f3'; url = 'https://chatgpt.com/' }
    @{ id = 'vscode'; name = 'VS Code'; file = 'vscode.svg'; app = '^Microsoft\.VisualStudioCode$' }
    @{ id = 'cursor'; name = 'Cursor'; file = 'cursor.svg'; tint = '#f1f4f7'; app = '^Anysphere\.Cursor$' }
    @{ id = 'terminal'; name = 'Terminal'; file = 'terminal.svg'; app = '^Microsoft\.WindowsTerminal_' }
    @{ id = 'claude-web'; name = 'Claude Web'; file = 'claude-color.svg'; url = 'https://claude.ai/' }
    @{ id = 'gemini'; name = 'Gemini'; file = 'gemini-color.svg'; url = 'https://gemini.google.com/' }
    @{ id = 'grok'; name = 'Grok'; file = 'grok.svg'; tint = '#edf0f4'; url = 'https://grok.com/' }
    @{ id = 'qwen'; name = 'Qwen'; file = 'qwen-color.svg'; url = 'https://chat.qwen.ai/' }
    @{ id = 'deepseek'; name = 'DeepSeek'; file = 'deepseek-color.svg'; url = 'https://chat.deepseek.com/' }
    @{ id = 'kimi'; name = 'Kimi'; file = 'kimi-color.svg'; tint = '#eff3f8'; url = 'https://www.kimi.com/' }
    @{ id = 'ai-studio'; name = 'AI Studio'; file = 'aistudio.svg'; tint = '#a9c6ff'; url = 'https://aistudio.google.com/' }
    @{ id = 'notebooklm'; name = 'NotebookLM'; file = 'notebooklm.svg'; tint = '#f0f3ef'; url = 'https://notebooklm.google.com/' }
    @{ id = 'groq'; name = 'GroqCloud'; file = 'groq.svg'; tint = '#ff866c'; url = 'https://console.groq.com/' }
    @{ id = 'mistral'; name = 'Mistral Vibe'; file = 'mistral-color.svg'; url = 'https://chat.mistral.ai/' }
)
$shortcuts = [Collections.Generic.List[object]]::new()
$catalog = foreach ($entry in $entries) {
    $shortcut = @{ id = 'ai-launcher-' + $entry.id; label = 'Open ' + $entry.name }
    $mode = 'Website on Windows'
    if ($entry.app) {
        $mode = 'Windows app'
        $app = $apps | Where-Object AppID -Match $entry.app | Select-Object -First 1
        if ($app -and $app.AppID -match '^[A-Za-z0-9_.!-]+$') {
            $shortcut.cmd = $explorer
            $shortcut.args = 'shell:AppsFolder\' + $app.AppID
        }
    } else {
        $shortcut.cmd = $entry.url
    }
    if ($shortcut.cmd) { $shortcuts.Add($shortcut) }

    $file = Join-Path $PSScriptRoot "assets/launcher/$($entry.file)"
    $svg = [IO.File]::ReadAllText($file)
    if ($entry.tint) { $svg = $svg.Replace('currentColor', $entry.tint) }
    $icon = 'data:image/svg+xml;base64,' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($svg))
    @{ id = $entry.id; name = $entry.name; mode = $mode; icon = $icon; available = [bool]$shortcut.cmd }
}
$shortcuts.Add(@{
    id = 'ai-launcher-save'; label = 'Save AI launcher'; cmd = $curl
    args = '--silent --show-error --fail --max-time 4 --request POST --header "Content-Type: application/json" --data {value} ' + "$api/push/ai-launcher-visible"
    value = @{ min = 0; max = (1 -shl $entries.Count) - 1; step = 1 }
})

$html = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'ai-launcher.html') -Raw -Encoding UTF8
$font = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'assets/geist-latin.woff2'))
$html = $html.Replace('assets/geist-latin.woff2', 'data:font/woff2;base64,' + [Convert]::ToBase64String($font))
$html = $html.Replace('__LAUNCHER_CATALOG__', (ConvertTo-Json -InputObject @($catalog) -Compress -Depth 5))

$snapshot = Invoke-WebRequest "$api/settings" -TimeoutSec 10
$settings = $snapshot.Content | ConvertFrom-Json
$version = @($snapshot.Headers['X-Config-Version'])[0]
if (-not $version -or $null -eq $settings.pages -or $null -eq $settings.shortcuts) {
    throw 'The agent did not return a supported PhoneBox configuration.'
}
$anchor = $settings.pages | Where-Object id -eq 'laptop-system-controls'
if (-not $anchor) { throw 'Install Laptop Controls before installing the AI & Apps page.' }
$oldPage = $settings.pages | Where-Object id -eq $pageId
if ($oldPage -and ($oldPage.widgets.Count -ne 1 -or $oldPage.widgets[0].id -ne $widgetId -or $oldPage.widgets[0].type -ne 'html')) {
    throw "Page '$pageId' is already in use."
}
foreach ($shortcut in $shortcuts) {
    $existing = $settings.shortcuts | Where-Object id -eq $shortcut.id
    if ($existing) {
        if ($existing.cmd -ne $shortcut.cmd -or [string]$existing.args -ne [string]$shortcut.args -or
            $existing.toggle -or $existing.cwd -or
            $existing.value.min -ne $shortcut.value.min -or $existing.value.max -ne $shortcut.value.max -or
            $existing.value.step -ne $shortcut.value.step) {
            throw "Shortcut '$($shortcut.id)' is already in use."
        }
    } else {
        $settings.shortcuts += $shortcut
    }
}

$page = [pscustomobject]@{
    id = $pageId; title = 'AI & Apps'; enabled = $true
    appearance = @{ pagePadding = 6 }
    widgets = @(@{
        id = $widgetId; type = 'html'; x = 0; y = 0; w = 12; h = 6
        appearance = @{ style = 'borderless'; border = $false; padding = 0 }
        options = @{ html = $html; transparent = $true }
    })
}
$pages = [Collections.Generic.List[object]]::new([object[]]@($settings.pages | Where-Object id -ne $pageId))
$pages.Insert(($pages.IndexOf($anchor) + 1), $page)
$settings.pages = $pages.ToArray()
$body = [Text.Encoding]::UTF8.GetBytes(($settings | ConvertTo-Json -Depth 100))
Invoke-RestMethod "$api/settings" -Method Put -Headers @{ 'X-Config-Version' = $version } `
    -ContentType 'application/json; charset=utf-8' -Body $body -TimeoutSec 20 | Out-Null
Write-Output "Inserted AI & Apps after Laptop Controls with $(@($catalog | Where-Object available).Count) available shortcuts."
