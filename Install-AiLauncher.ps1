#Requires -Version 7.0
[CmdletBinding()]
param([ValidateSet('AI', 'Websites', 'Projects')][string]$Screen = 'AI')

$ErrorActionPreference = 'Stop'
$api = 'http://127.0.0.1:8765/api'
$explorer = Join-Path $env:SystemRoot 'explorer.exe'
$curl = Join-Path $env:SystemRoot 'System32/curl.exe'
$dailyLabel = 'Daily'
$apps = @()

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
if ($Screen -eq 'Websites') {
    $pageId = 'web-launcher'
    $title = 'Websites'
    $anchorId = 'ai-launcher'
    $anchorTitle = 'AI & Apps'
    $assetFolder = 'websites'
    $moreLabel = ''
    $dailyIds = @()
    $entries = @(
        @{ id = 'youtube'; name = 'YouTube'; file = 'youtube.svg'; accent = '#e74c4c'; url = 'https://www.youtube.com/' }
        @{ id = 'gmail'; name = 'Gmail'; file = 'gmail.svg'; accent = '#eab177'; url = 'https://mail.google.com/mail/' }
        @{ id = 'whatsapp'; name = 'WhatsApp'; file = 'whatsapp.svg'; accent = '#59c68c'; url = 'https://web.whatsapp.com/' }
        @{ id = 'outlook'; name = 'Outlook'; file = 'outlook.svg'; accent = '#6ca8eb'; url = 'https://outlook.cloud.microsoft/mail/?culture=en-in&country=in' }
        @{ id = 'drive'; name = 'Google Drive'; file = 'drive.svg'; accent = '#80bda3'; url = 'https://drive.google.com/drive/my-drive' }
        @{ id = 'telegram'; name = 'Telegram'; file = 'telegram.svg'; accent = '#65badf'; url = 'https://web.telegram.org/' }
        @{ id = 'linkedin'; name = 'LinkedIn'; file = 'linkedin.svg'; accent = '#78ace6'; url = 'https://www.linkedin.com/feed/' }
        @{ id = 'udemy'; name = 'Udemy'; file = 'udemy.svg'; accent = '#ae83e6'; url = 'https://www.udemy.com/home/my-courses/learning/' }
        @{ id = 'pinterest'; name = 'Pinterest'; file = 'pinterest.svg'; accent = '#ee7583'; url = 'https://in.pinterest.com/homefeed/' }
        @{ id = 'titan'; name = 'Titan Mail'; file = 'titan.svg'; accent = '#6b9ef8'; url = 'https://secureserver.titan.email/mail/' }
        @{ id = 'github'; name = 'My GitHub'; file = 'github.svg'; accent = '#b0bbd0'; url = 'https://github.com/PRABHMANNAT' }
        @{ id = 'vercel'; name = 'Vercel'; file = 'vercel.svg'; accent = '#c0c5ce'; url = 'https://vercel.com/dashboard' }
        @{ id = 'instagram'; name = 'Instagram'; file = 'instagram.svg'; accent = '#e17a9c'; url = 'https://www.instagram.com/' }
    )
} elseif ($Screen -eq 'Projects') {
    $pageId = 'project-launcher'
    $title = 'Projects'
    $anchorId = 'web-launcher'
    $anchorTitle = 'Websites'
    $assetFolder = 'projects'
    $dailyLabel = 'Main sites'
    $moreLabel = 'More projects'
    $dailyIds = @('prabh-world', 'playground', 'playground-meet', 'playground-crm')
    $entries = @(
        @{ id = 'prabh-world'; name = 'Prabh World'; accent = '#92a9e4'; url = 'https://prabh.world/' }
        @{ id = 'playground'; name = 'Playground'; accent = '#8fd5b9'; url = 'https://tryplayground.net/' }
        @{ id = 'playground-meet'; name = 'Playground Meet'; accent = '#86bcf5'; url = 'https://meet.tryplayground.net/' }
        @{ id = 'playground-crm'; name = 'Playground CRM'; accent = '#b7a2e8'; url = 'https://crm.tryplayground.net/' }
        @{ id = 'market-research'; name = 'Market Research'; accent = '#91c9af'; url = 'https://market-research-five-pi.vercel.app/' }
        @{ id = 'open-carto'; name = 'OpenCarto'; accent = '#9bc8e9'; url = 'https://mapcreatingsoftware.vercel.app/' }
        @{ id = 'whiteboard'; name = 'Whiteboard'; accent = '#9faec2'; url = 'https://whiteboard-seven-ecru.vercel.app/' }
        @{ id = 'tasksight'; name = 'TaskSight'; accent = '#c1aef5'; url = 'https://tasksight.vercel.app/' }
        @{ id = 'kesar'; name = 'Kesar Da Dhaba'; accent = '#cba574'; url = 'https://kesar-da-dhaba.vercel.app/' }
        @{ id = 'webstell'; name = 'Webstell'; accent = '#93b3db'; url = 'https://webstell-studio.com/' }
        @{ id = 'pokedex'; name = 'Pokédex'; accent = '#dfa1a0'; url = 'https://pokemon-pokedex-blue.vercel.app/' }
        @{ id = 'business-card'; name = '3D Business Card'; accent = '#b8c1d5'; url = 'https://business-card-3d-visual.vercel.app/' }
    )
} else {
    $pageId = 'ai-launcher'
    $title = 'AI & Apps'
    $anchorId = 'laptop-system-controls'
    $anchorTitle = 'Laptop Controls'
    $assetFolder = 'launcher'
    $moreLabel = 'More apps'
    $dailyIds = @('codex', 'chatgpt', 'terminal', 'gemini', 'grok', 'qwen')
    $apps = @(Get-StartApps)
}
$widgetId = "$pageId-grid"
$visibleKey = "$pageId-visible"
$shortcuts = [Collections.Generic.List[object]]::new()
$catalog = foreach ($entry in $entries) {
    $shortcut = @{ id = "$pageId-$($entry.id)"; label = 'Open ' + $entry.name }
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

    $fileName = $entry.file ?? ($entry.id + '.svg')
    $file = Join-Path $PSScriptRoot "assets/$assetFolder/$fileName"
    $svg = [IO.File]::ReadAllText($file)
    if ($entry.tint) { $svg = $svg.Replace('currentColor', $entry.tint) }
    $icon = 'data:image/svg+xml;base64,' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($svg))
    $domain = $null
    if ($Screen -eq 'Projects') {
        $domain = ([uri]$entry.url).DnsSafeHost
    }
    @{
        id = $entry.id; name = $entry.name; mode = $mode; icon = $icon
        available = [bool]$shortcut.cmd; daily = $entry.id -in $dailyIds
        accent = $entry.accent; domain = $domain
    }
}
$shortcuts.Add(@{
    id = "$pageId-save"; label = "Save $title launcher"; cmd = $curl
    args = '--silent --show-error --fail --max-time 4 --request POST --header "Content-Type: application/json" --data {value} ' + "$api/push/$visibleKey"
    value = @{ min = 0; max = [Math]::Max(65535, (1 -shl $entries.Count) - 1); step = 1 }
})

$html = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'ai-launcher.html') -Raw -Encoding UTF8
$font = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'assets/geist-latin.woff2'))
$html = $html.Replace('assets/geist-latin.woff2', 'data:font/woff2;base64,' + [Convert]::ToBase64String($font))
$options = @{ id = $pageId; title = $title; dailyLabel = $dailyLabel; moreLabel = $moreLabel; items = @($catalog) }
$html = $html.Replace('__LAUNCHER_OPTIONS__', (ConvertTo-Json -InputObject $options -Compress -Depth 5 -EscapeHandling EscapeHtml))

$snapshot = Invoke-WebRequest "$api/settings" -TimeoutSec 10
$settings = $snapshot.Content | ConvertFrom-Json
$version = @($snapshot.Headers['X-Config-Version'])[0]
if (-not $version -or $null -eq $settings.pages -or $null -eq $settings.shortcuts) {
    throw 'The agent did not return a supported PhoneBox configuration.'
}
$anchor = $settings.pages | Where-Object id -eq $anchorId
if (-not $anchor) { throw "Install $anchorTitle before installing the $title page." }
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
    id = $pageId; title = $title; enabled = $true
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
Write-Output "Inserted $title after $anchorTitle with $(@($catalog | Where-Object available).Count) available shortcuts."
