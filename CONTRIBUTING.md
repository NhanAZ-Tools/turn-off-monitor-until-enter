# Contributing

Thanks for helping improve Turn Off Monitor Until Enter.

## Before opening an issue

- Search existing issues first.
- Include your Windows and PowerShell versions.
- Describe the expected and actual monitor behavior.
- Attach the complete error output, but remove personal or sensitive data.

## Development workflow

1. Fork the repository and create a focused branch.
2. Keep the utility dependency-free and compatible with Windows PowerShell 5.1.
3. Use English for code, documentation, issues, and pull requests.
4. Run the safe validation command:

   ```powershell
   powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass `
     -File .\TurnOffMonitorUntilEnter.ps1 -DryRun
   ```

5. Test the real monitor-off and Enter-to-exit flow on Windows.
6. Explain the change and validation performed in the pull request.

By contributing, you agree that your contribution will be licensed under the
MIT License used by this repository.
