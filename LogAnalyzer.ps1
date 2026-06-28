<#
================================================================
  Log Analyzer - Windows Event Log Analysis Tool
  Author: Jian-Hao Huang
  
  Scans Windows System/Application logs, finds errors & warnings,
  summarizes by source, and generates an HTML report.
  
  Usage:  .\LogAnalyzer.ps1
================================================================
#>

# ===== Settings =====
$LogName       = "System"      # which log: System or Application
$LookbackHours = 48            # how many hours back to scan
$TopN          = 10            # show top N error sources
$ReportDir     = "$env:USERPROFILE\LogAnalyzer"

# ===== Init =====
$now   = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$stamp = Get-Date -Format "yyyyMMdd_HHmmss"
if (-not (Test-Path $ReportDir)) { New-Item -ItemType Directory -Path $ReportDir | Out-Null }
$reportFile = "$ReportDir\LogReport_$stamp.html"
$since = (Get-Date).AddHours(-$LookbackHours)

Write-Host "Scanning $LogName log (last $LookbackHours hours)..." -ForegroundColor Cyan

# ===== Collect events: Level 2 = Error, Level 3 = Warning =====
$errors   = @()
$warnings = @()
try {
    $errors = Get-WinEvent -FilterHashtable @{LogName=$LogName; Level=2; StartTime=$since} -ErrorAction SilentlyContinue
    $warnings = Get-WinEvent -FilterHashtable @{LogName=$LogName; Level=3; StartTime=$since} -ErrorAction SilentlyContinue
} catch {
    Write-Host "Note: reading event log may need admin rights" -ForegroundColor Yellow
}

$errorCount = if ($errors) { $errors.Count } else { 0 }
$warnCount  = if ($warnings) { $warnings.Count } else { 0 }

# ===== Group errors by source (find the noisiest source) =====
$bySourceHtml = ""
if ($errors) {
    $grouped = $errors | Group-Object -Property ProviderName | Sort-Object Count -Descending | Select-Object -First $TopN
    foreach ($g in $grouped) {
        $bySourceHtml += "<tr><td>$($g.Name)</td><td style='text-align:center'>$($g.Count)</td></tr>"
    }
} else {
    $bySourceHtml = "<tr><td colspan='2' class='ok'>No errors found</td></tr>"
}

# ===== Recent error details (latest 8) =====
$detailHtml = ""
if ($errors) {
    $recent = $errors | Sort-Object TimeCreated -Descending | Select-Object -First 8
    foreach ($e in $recent) {
        $msg = if ($e.Message) { ($e.Message -split "`n")[0] } else { "(no message)" }
        if ($msg.Length -gt 90) { $msg = $msg.Substring(0,90) + "..." }
        $detailHtml += "<tr><td>$($e.TimeCreated.ToString('MM-dd HH:mm'))</td><td>$($e.ProviderName)</td><td>$msg</td></tr>"
    }
} else {
    $detailHtml = "<tr><td colspan='3' class='ok'>No error details</td></tr>"
}

# ===== Summary status =====
if ($errorCount -eq 0) { $sumCls = "summary-green"; $sumText = "No errors - system log healthy" }
elseif ($errorCount -le 5) { $sumCls = "summary-amber"; $sumText = "$errorCount errors found - minor" }
else { $sumCls = "summary-red"; $sumText = "$errorCount errors found - needs attention" }

# ===== Build HTML =====
$html = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>Log Analysis Report</title>
<style>
  body { font-family: 'Segoe UI', sans-serif; background:#f0f4f8; margin:0; padding:30px; color:#212121; }
  .container { max-width:820px; margin:0 auto; background:#fff; border-radius:12px; box-shadow:0 4px 20px rgba(0,0,0,0.08); overflow:hidden; }
  .header { background:#003d7a; color:#fff; padding:24px 30px; }
  .header h1 { margin:0; font-size:22px; }
  .header p { margin:6px 0 0; color:#cadcfc; font-size:13px; }
  .summary { padding:16px 30px; font-size:16px; font-weight:bold; }
  .summary-green { background:#e6f4ea; color:#1e7e34; }
  .summary-amber { background:#fff8e1; color:#b8860b; }
  .summary-red { background:#fdecea; color:#c62828; }
  .cards { display:flex; gap:16px; padding:20px 30px; }
  .card { flex:1; background:#f2f6fa; border-radius:10px; padding:18px; text-align:center; }
  .card .num { font-size:30px; font-weight:bold; }
  .card.err .num { color:#c62828; } .card.warn .num { color:#b8860b; }
  .card .lbl { font-size:12px; color:#666; margin-top:4px; }
  .section { padding:18px 30px; border-top:1px solid #eee; }
  .section h2 { font-size:15px; color:#003d7a; margin:0 0 12px; }
  table { width:100%; border-collapse:collapse; font-size:12.5px; }
  th { text-align:left; color:#003d7a; border-bottom:2px solid #003d7a; padding:6px 4px; }
  td { padding:7px 4px; border-bottom:1px solid #f0f0f0; }
  .ok { color:#1e7e34; text-align:center; }
  .footer { padding:14px 30px; font-size:11px; color:#999; text-align:center; }
</style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>Log Analysis Report</h1>
      <p>Computer: $env:COMPUTERNAME &nbsp;|&nbsp; Log: $LogName &nbsp;|&nbsp; Last $LookbackHours h &nbsp;|&nbsp; $now</p>
    </div>
    <div class="summary $sumCls">$sumText</div>
    <div class="cards">
      <div class="card err"><div class="num">$errorCount</div><div class="lbl">Errors</div></div>
      <div class="card warn"><div class="num">$warnCount</div><div class="lbl">Warnings</div></div>
    </div>
    <div class="section">
      <h2>Top Error Sources</h2>
      <table><tr><th>Source</th><th style="text-align:center">Count</th></tr>$bySourceHtml</table>
    </div>
    <div class="section">
      <h2>Recent Error Details</h2>
      <table><tr><th>Time</th><th>Source</th><th>Message</th></tr>$detailHtml</table>
    </div>
    <div class="footer">Generated by LogAnalyzer.ps1 | Jian-Hao Huang</div>
  </div>
</body>
</html>
"@

$html | Out-File -FilePath $reportFile -Encoding UTF8
Write-Host "Report saved to: $reportFile" -ForegroundColor Green
Start-Process $reportFile
