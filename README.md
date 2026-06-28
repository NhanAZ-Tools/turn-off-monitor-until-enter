# Turn Off Monitor Until Enter

[![CI](https://github.com/NhanAZ-Tools/turn-off-monitor-until-enter/actions/workflows/ci.yml/badge.svg)](https://github.com/NhanAZ-Tools/turn-off-monitor-until-enter/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Platform: Windows](https://img.shields.io/badge/platform-Windows-0078D6.svg)](https://www.microsoft.com/windows)

A tiny Windows utility that turns off the monitor, keeps the computer awake,
and waits for you to press **Enter** before restoring the display and exiting.

## Features

- Turns off the monitor after a configurable delay.
- Keeps Windows awake without forcing the display to stay on.
- Detects Enter globally as well as through the console input buffer.
- Turns the monitor off again if mouse or keyboard input wakes it accidentally.
- Restores the monitor and execution state even when an error occurs.
- Requires no installation, administrator access, or network connection.

## Requirements

- Windows 10 or Windows 11
- Windows PowerShell 5.1 or later

## Usage

1. Download or clone this repository.
2. Double-click `TurnOffMonitor.bat`.
3. Press **Enter** when you want to turn the monitor back on and close the tool.

You can also run the PowerShell script directly:

```powershell
.\TurnOffMonitorUntilEnter.ps1
```

Use a custom delay from 0 to 60 seconds:

```powershell
.\TurnOffMonitorUntilEnter.ps1 -DelaySeconds 5
```

Validate the script without changing the monitor power state:

```powershell
.\TurnOffMonitorUntilEnter.ps1 -DryRun
```

## How it works

The script uses documented Windows APIs to:

- send the `SC_MONITORPOWER` system command;
- keep the system awake with `SetThreadExecutionState`;
- detect Enter with `GetAsyncKeyState` and console input; and
- notice other input with `GetLastInputInfo` so the monitor can be turned off
  again.

The batch launcher applies `ExecutionPolicy Bypass` only to its child
PowerShell process. It does not change the machine or user execution policy.

## Limitations

- Monitor firmware, graphics drivers, remote desktop sessions, or Windows power
  policy may ignore or override the monitor command.
- Other input can wake the display briefly before the tool turns it off again.
- The tool controls the display power state; it does not lock Windows or put the
  computer to sleep.

## Contributing

Bug reports and focused pull requests are welcome. See
[CONTRIBUTING.md](CONTRIBUTING.md) before submitting a change.

## License

Released under the [MIT License](LICENSE).
