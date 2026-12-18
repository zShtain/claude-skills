<#
Keeps a Windows machine fully awake, display included, for an unattended run.

An app's "keep awake" or a system-only power request blocks sleep, but on a Modern Standby
laptop the display can still time out, and screen-off standby can freeze new processes until
someone wakes the machine. This script holds a display-required request
(ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED) until a deadline passes or a stop
file appears, then releases it. Start it as a background process that outlives your turn.

  powershell -NoProfile -ExecutionPolicy Bypass -File keep_awake.ps1 -Until "2030-01-15 08:00" -StopFile C:\runs\review\stop_awake.txt

Check while it runs (no admin rights needed; powercfg /requests needs them): the system
execution state should read 0x00000003 (SYSTEM | DISPLAY) while held and drop when released.

  Add-Type -Namespace T -Name P -MemberDefinition '[System.Runtime.InteropServices.DllImport("powrprof.dll")] public static extern uint CallNtPowerInformation(int l, System.IntPtr i, uint il, out uint o, uint ol);'
  $o = [uint32]0; [void][T.P]::CallNtPowerInformation(16, [IntPtr]::Zero, 0, [ref]$o, 4); "0x{0:X8}" -f $o
#>
param(
    [Parameter(Mandatory = $true)][datetime]$Until,
    [string]$StopFile = "",
    [int]$PollSeconds = 30
)

Add-Type -Namespace KeepAwake -Name Power -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("kernel32.dll")]
public static extern uint SetThreadExecutionState(uint esFlags);
'@

$CONTINUOUS = [uint32]2147483648          # 0x80000000
$HOLD = [uint32]2147483651                # 0x80000003 = CONTINUOUS | SYSTEM_REQUIRED | DISPLAY_REQUIRED

if ([KeepAwake.Power]::SetThreadExecutionState($HOLD) -eq 0) { throw "SetThreadExecutionState failed" }
Write-Output "keep-awake held from $(Get-Date -Format s) until $($Until.ToString('s'))$(if ($StopFile) { " or until $StopFile exists" })"
try {
    while ((Get-Date) -lt $Until -and -not ($StopFile -and (Test-Path $StopFile))) {
        Start-Sleep -Seconds $PollSeconds   # same thread, so the request stays attached to it
    }
}
finally {
    [void][KeepAwake.Power]::SetThreadExecutionState($CONTINUOUS)
    Write-Output "keep-awake released at $(Get-Date -Format s)"
}
