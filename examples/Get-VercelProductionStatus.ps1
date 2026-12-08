#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^prj_[A-Za-z0-9_-]+$')]
    [string[]]$ProjectId,

    [ValidatePattern('^team_[A-Za-z0-9_-]+$')]
    [string]$TeamId
)

$ErrorActionPreference = 'Stop'
$cli = Get-Command vercel.cmd, vercel.exe -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $cli) {
    'Vercel CLI unavailable'
    return
}

$team = if ($TeamId) { "&teamId=$TeamId" }
foreach ($id in $ProjectId) {
    try {
        $path = "/v7/deployments?target=production&limit=1&projectId=$id$team"
        # npm's Windows shim runs under cmd, where an unquoted ampersand separates commands.
        if ($cli.Extension -eq '.cmd') { $path = '"' + $path + '"' }
        $output = & $cli.Source api $path 2>$null
        if ($LASTEXITCODE -ne 0) { throw 'Vercel query failed' }
        $response = $output -join "`n" | ConvertFrom-Json
        $latest = $response.deployments | Select-Object -First 1
        if (-not $latest.state) {
            "$id   No production deployment"
            continue
        }
        $date = [DateTimeOffset]::FromUnixTimeMilliseconds($latest.created).ToLocalTime().ToString('dd MMM')
        "$($latest.name)   $($latest.state)   $date"
    } catch {
        "$id   Unavailable"
    }
}
