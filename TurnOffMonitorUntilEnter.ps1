<#
.SYNOPSIS
Turns off the Windows monitor until Enter is pressed.

.DESCRIPTION
Keeps the computer awake while turning off the monitor. Input other than Enter
may wake the display briefly; the script turns it off again. Pressing Enter
restores the display and exits cleanly.

.PARAMETER DryRun
Loads and validates the native Windows API declarations without changing the
monitor power state.

.PARAMETER DelaySeconds
Number of seconds to wait before turning off the monitor. The allowed range is
0 through 60, and the default is 3.

.EXAMPLE
.\TurnOffMonitorUntilEnter.ps1

.EXAMPLE
.\TurnOffMonitorUntilEnter.ps1 -DelaySeconds 5

.EXAMPLE
.\TurnOffMonitorUntilEnter.ps1 -DryRun
#>

#Requires -Version 5.1

param(
    [switch] $DryRun,

    [ValidateRange(0, 60)]
    [int] $DelaySeconds = 3
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($env:OS -ne 'Windows_NT') {
    throw 'Turn Off Monitor Until Enter supports Windows only.'
}

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

namespace MonitorTool
{
    [StructLayout(LayoutKind.Sequential)]
    public struct LASTINPUTINFO
    {
        public uint cbSize;
        public uint dwTime;
    }

    public static class NativeMethods
    {
        [DllImport("user32.dll", SetLastError = true)]
        public static extern IntPtr SendMessageTimeout(
            IntPtr hWnd,
            uint Msg,
            UIntPtr wParam,
            IntPtr lParam,
            uint fuFlags,
            uint uTimeout,
            out UIntPtr lpdwResult);

        [DllImport("user32.dll")]
        public static extern short GetAsyncKeyState(int vKey);

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        public static extern bool GetLastInputInfo(ref LASTINPUTINFO plii);

        [DllImport("kernel32.dll", SetLastError = true)]
        public static extern uint SetThreadExecutionState(uint esFlags);
    }
}
'@

$HWND_BROADCAST = [IntPtr] 0xffff
$WM_SYSCOMMAND = [uint32] 0x0112
$SC_MONITORPOWER = [UIntPtr]::new([uint64] 0xF170)
$MONITOR_OFF = [IntPtr] 2
$MONITOR_ON = [IntPtr] (-1)
$SMTO_ABORTIFHUNG = [uint32] 0x0002
$VK_RETURN = 0x0D

$ES_CONTINUOUS = [uint32] 2147483648
$ES_SYSTEM_REQUIRED = [uint32] 0x00000001

function Send-MonitorPowerCommand {
    param(
        [Parameter(Mandatory)]
        [IntPtr] $State
    )

    $messageResult = [UIntPtr]::Zero
    [void] [MonitorTool.NativeMethods]::SendMessageTimeout(
        $HWND_BROADCAST,
        $WM_SYSCOMMAND,
        $SC_MONITORPOWER,
        $State,
        $SMTO_ABORTIFHUNG,
        1000,
        [ref] $messageResult
    )
}

function Get-LastInputTick {
    $inputInfo = New-Object MonitorTool.LASTINPUTINFO
    $inputInfo.cbSize = [Runtime.InteropServices.Marshal]::SizeOf($inputInfo)

    if (-not [MonitorTool.NativeMethods]::GetLastInputInfo([ref] $inputInfo)) {
        throw 'Windows could not report the last input time.'
    }

    return $inputInfo.dwTime
}

function Test-EnterPressed {
    $state = [int] [MonitorTool.NativeMethods]::GetAsyncKeyState($VK_RETURN)

    # High bit: currently down. Low bit: pressed since the previous check.
    if ((($state -band 0x8000) -ne 0) -or (($state -band 0x0001) -ne 0)) {
        return $true
    }

    # Also support Enter delivered through a console/terminal input buffer.
    try {
        while ([Console]::KeyAvailable) {
            if ([Console]::ReadKey($true).Key -eq [ConsoleKey]::Enter) {
                return $true
            }
        }
    }
    catch [InvalidOperationException] {
        # There is no interactive console. Global key-state detection still works.
    }

    return $false
}

if ($DryRun) {
    [void] (Get-LastInputTick)
    [void] (Test-EnterPressed)
    Write-Host 'Dry run OK. WinAPI declarations and input detection are working.'
    return
}

$executionStateChanged = $false

try {
    $executionState = [MonitorTool.NativeMethods]::SetThreadExecutionState(
        $ES_CONTINUOUS -bor $ES_SYSTEM_REQUIRED
    )

    if ($executionState -eq 0) {
        throw 'Windows could not keep the computer awake.'
    }
    $executionStateChanged = $true

    Clear-Host
    Write-Host "The monitor will turn off in $DelaySeconds second(s)."
    Write-Host 'Press Enter at any time to turn it back on and close this window.'

    # Clear an old key-state flag before the countdown starts.
    [void] (Test-EnterPressed)

    if ($DelaySeconds -gt 0) {
        Start-Sleep -Seconds $DelaySeconds
    }

    if (Test-EnterPressed) {
        return
    }

    $lastInputTick = Get-LastInputTick
    $lastPowerCommandAt = [Diagnostics.Stopwatch]::StartNew()
    Send-MonitorPowerCommand -State $MONITOR_OFF

    while (-not (Test-EnterPressed)) {
        Start-Sleep -Milliseconds 50

        $currentInputTick = Get-LastInputTick
        $inputOccurred = $currentInputTick -ne $lastInputTick
        $safetyRefreshDue = $lastPowerCommandAt.ElapsedMilliseconds -ge 2000

        if ($inputOccurred -or $safetyRefreshDue) {
            $lastInputTick = $currentInputTick

            # Give Windows a moment to process the wake event before turning off again.
            if ($inputOccurred) {
                Start-Sleep -Milliseconds 150
                if (Test-EnterPressed) {
                    break
                }
            }

            Send-MonitorPowerCommand -State $MONITOR_OFF
            $lastPowerCommandAt.Restart()
        }
    }
}
finally {
    Send-MonitorPowerCommand -State $MONITOR_ON

    if ($executionStateChanged) {
        [void] [MonitorTool.NativeMethods]::SetThreadExecutionState($ES_CONTINUOUS)
    }
}
