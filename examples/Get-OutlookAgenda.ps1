#Requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
try {
    $outlook = New-Object -ComObject Outlook.Application
    $items = $outlook.GetNamespace('MAPI').GetDefaultFolder(9).Items
    $items.Sort('[Start]')
    $items.IncludeRecurrences = $true
    $now = Get-Date
    $window = $items.Restrict("[Start] < '$($now.AddDays(7).ToString('g'))' AND [End] > '$($now.ToString('g'))'")
    $entry = $window.GetFirst()
    if (-not $entry) {
        'No events in the next 7 days'
        return
    }
    for ($i = 0; $i -lt 4 -and $entry; $i++) {
        $when = if ($entry.AllDayEvent) { $entry.Start.ToString('ddd dd MMM') } else { $entry.Start.ToString('ddd HH:mm') }
        $label = if ($entry.Sensitivity -eq 0) { $entry.Subject } else { 'Busy' }
        "$when   $label"
        $entry = $window.GetNext()
    }
} catch {
    'Classic Outlook calendar unavailable'
}
