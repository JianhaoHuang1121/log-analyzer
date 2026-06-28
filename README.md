# Log Analyzer

A PowerShell tool that scans Windows event logs, finds errors and warnings, groups them by source to locate the noisiest component, and generates an HTML report.

## Motivation

When systems fail, the first step is finding the root cause from logs. This tool automates log analysis — quickly identifying which component produces the most errors, supporting faster root cause analysis (RCA).

## Features

- Scans System/Application event logs
- Counts errors and warnings
- Groups errors by source (finds the top offenders)
- Shows recent error details
- HTML visual report (auto-opens)

## Usage

```powershell
powershell -ExecutionPolicy Bypass -File .\LogAnalyzer.ps1
```

## Tech

PowerShell 5.1+ | Windows Event Log

Core cmdlets: `Get-WinEvent`, `Group-Object`, `Sort-Object`
