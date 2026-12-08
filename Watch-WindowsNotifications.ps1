#Requires -Version 5.1
[CmdletBinding()]
param([switch]$Check)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$listener = [Windows.UI.Notifications.Management.UserNotificationListener,Windows.UI.Notifications,ContentType=WindowsRuntime]::Current
$kind = [Windows.UI.Notifications.NotificationKinds,Windows.UI.Notifications,ContentType=WindowsRuntime]::Toast
$notificationType = [Windows.UI.Notifications.UserNotification,Windows.UI.Notifications,ContentType=WindowsRuntime]
$listType = [Collections.Generic.IReadOnlyList[object]].GetGenericTypeDefinition().MakeGenericType($notificationType)
$asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.IsGenericMethodDefinition -and
    $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'
} | Select-Object -First 1
$notificationTask = $asTask.MakeGenericMethod($listType)

function Get-ToastNotifications {
    if ($listener.GetAccessStatus() -ne 'Allowed') {
        throw 'Windows notification access is unavailable. Check Settings > Privacy & security > Notifications.'
    }
    $task = $notificationTask.Invoke($null, @($listener.GetNotificationsAsync($kind)))
    if (-not $task.Wait(5000)) { throw 'Windows notification query timed out.' }
    $task.GetAwaiter().GetResult()
}

function Limit-Text([string]$Text, [int]$Length) {
    if ($Text.Length -gt $Length) { $Text = $Text.Substring(0, $Length) }
    $Text
}

$initial = @(Get-ToastNotifications)
if ($Check) {
    Write-Output "Windows notification access is allowed. Current toasts: $($initial.Count)."
    return
}

function Get-NotificationKey($Notification) {
    '{0}:{1}' -f $Notification.Id, $Notification.CreationTime.UtcTicks
}

# Start with the existing notification center as a baseline, so starting the
# bridge does not replay old alerts. Keep notification text in memory only.
$forwarded = @{}
foreach ($notification in $initial) { $forwarded[(Get-NotificationKey $notification)] = $true }

while ($true) {
    Start-Sleep -Seconds 3
    try { $notifications = @(Get-ToastNotifications) }
    catch {
        Start-Sleep -Seconds 12
        continue
    }

    $previous = $forwarded
    $forwarded = @{}
    foreach ($notification in ($notifications | Sort-Object CreationTime)) {
        $key = Get-NotificationKey $notification
        if ($previous.ContainsKey($key)) {
            $forwarded[$key] = $true
            continue
        }

        try {
            $binding = $notification.Notification.Visual.GetBinding('ToastGeneric')
            if (-not $binding) {
                $forwarded[$key] = $true
                continue
            }
            $app = $notification.AppInfo.DisplayInfo.DisplayName
            $lines = @($binding.GetTextElements() | ForEach-Object Text | Where-Object { $_ })
            $title = if ($lines.Count -gt 0) { "$app - $($lines[0])" } else { $app }
            $text = ($lines | Select-Object -Skip 1) -join ' '
        }
        catch {
            $forwarded[$key] = $true
            continue
        }

        try {
            $body = @{
                title = Limit-Text $title 150
                text = Limit-Text $text 600
                sound = $false
                vibrate = $false
            } | ConvertTo-Json -Compress
            Invoke-RestMethod 'http://127.0.0.1:8765/api/notify' -Method Post -TimeoutSec 3 -MaximumRedirection 0 -ContentType 'application/json; charset=utf-8' -Body ([Text.Encoding]::UTF8.GetBytes($body)) | Out-Null
            $forwarded[$key] = $true
        }
        catch { break }
    }
    # If the agent was unavailable mid-pass, retain already delivered keys for
    # subsequent toasts which are still present in Windows.
    foreach ($notification in $notifications) {
        $key = Get-NotificationKey $notification
        if ($previous.ContainsKey($key)) { $forwarded[$key] = $true }
    }
}
