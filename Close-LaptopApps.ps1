#Requires -Version 5.1
[CmdletBinding()]
param(
    [switch]$Preview,
    [ValidateRange(1, 2147483647)]
    [int]$OnlyProcessId
)

$ErrorActionPreference = 'Stop'
if (-not ('LaptopDeck.Windows' -as [type])) {
    Add-Type -Namespace LaptopDeck -Name Windows -MemberDefinition @'
        private const uint CloseMessage = 0x0010;
        private const uint GetOwner = 4;
        private const int ExtendedStyle = -20;
        private const int ToolWindow = 0x80;
        private const int CloakedAttribute = 14;
        private delegate bool EnumCallback(System.IntPtr window, System.IntPtr parameter);

        [System.Runtime.InteropServices.DllImport("user32.dll")]
        private static extern bool EnumWindows(EnumCallback callback, System.IntPtr parameter);
        [System.Runtime.InteropServices.DllImport("user32.dll")]
        private static extern bool IsWindowVisible(System.IntPtr window);
        [System.Runtime.InteropServices.DllImport("user32.dll")]
        private static extern System.IntPtr GetWindow(System.IntPtr window, uint command);
        [System.Runtime.InteropServices.DllImport("user32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
        private static extern int GetWindowTextLength(System.IntPtr window);
        [System.Runtime.InteropServices.DllImport("user32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
        private static extern int GetWindowLong(System.IntPtr window, int index);
        [System.Runtime.InteropServices.DllImport("user32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
        private static extern int GetClassName(System.IntPtr window, System.Text.StringBuilder name, int length);
        [System.Runtime.InteropServices.DllImport("user32.dll")]
        private static extern uint GetWindowThreadProcessId(System.IntPtr window, out uint process);
        [System.Runtime.InteropServices.DllImport("user32.dll", SetLastError = true)]
        private static extern bool PostMessage(System.IntPtr window, uint message, System.IntPtr wParam, System.IntPtr lParam);
        [System.Runtime.InteropServices.DllImport("dwmapi.dll")]
        private static extern int DwmGetWindowAttribute(System.IntPtr window, int attribute, out int value, int length);

        public static System.Collections.Generic.Dictionary<System.IntPtr, uint> ListAppWindows() {
            var windows = new System.Collections.Generic.Dictionary<System.IntPtr, uint>();
            EnumWindows((window, ignored) => {
                if (!IsWindowVisible(window) || GetWindow(window, GetOwner) != System.IntPtr.Zero ||
                    (GetWindowLong(window, ExtendedStyle) & ToolWindow) != 0 || GetWindowTextLength(window) == 0)
                    return true;
                int cloaked;
                if (DwmGetWindowAttribute(window, CloakedAttribute, out cloaked, sizeof(int)) == 0 && cloaked != 0)
                    return true;
                var className = new System.Text.StringBuilder(128);
                GetClassName(window, className, className.Capacity);
                switch (className.ToString()) {
                    case "Progman": case "WorkerW": case "Shell_TrayWnd": case "Shell_SecondaryTrayWnd":
                    case "#32770":
                        return true;
                }
                uint process;
                if (GetWindowThreadProcessId(window, out process) != 0)
                    windows[window] = process;
                return true;
            }, System.IntPtr.Zero);
            return windows;
        }

        public static bool RequestClose(System.IntPtr window, uint originalProcess) {
            uint currentProcess;
            return IsWindowVisible(window) && GetWindowThreadProcessId(window, out currentProcess) != 0 &&
                currentProcess == originalProcess && PostMessage(window, CloseMessage, System.IntPtr.Zero, System.IntPtr.Zero);
        }
'@
}

$session = [Diagnostics.Process]::GetCurrentProcess().SessionId
$keep = @('PhoneBox', 'PhoneBox.Agent', 'PhoneBoxAgent', 'ShellExperienceHost', 'StartMenuExperienceHost',
    'SearchHost', 'SearchApp', 'SearchUI', 'TextInputHost', 'LockApp', 'dwm', 'sihost', 'RuntimeBroker')
$targets = @([LaptopDeck.Windows]::ListAppWindows().GetEnumerator() | Where-Object {
    if ($OnlyProcessId -and $_.Value -ne $OnlyProcessId) { return $false }
    $process = Get-Process -Id $_.Value -ErrorAction SilentlyContinue
    $process -and $process.SessionId -eq $session -and $process.Id -ne $PID -and $process.ProcessName -notin $keep
})

if ($Preview) {
    Write-Output "Eligible app windows: $($targets.Count)"
    return
}

$requested = 0
foreach ($target in $targets) {
    if ([LaptopDeck.Windows]::RequestClose($target.Key, $target.Value)) { $requested++ }
}
Write-Output "Close requested for $requested of $($targets.Count) visible app windows."
