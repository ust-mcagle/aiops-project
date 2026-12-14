param(
  [Parameter(Mandatory)][string]$DbInstanceId,
  [string]$AlarmName = 'cheatsheet-db-cpu-high',
  [string]$LoadTestFile = '',
  [string]$OutFile = 'aiops-suggestion.md',
  [string[]]$Models = @('gemini-3.8-flash', 'gemini-3.6-flash', 'gemini-3.5-flash-lite')
)
$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot '..'

$key = $env:GEMINI_API_KEY
if (-not $key) { $key = (& security find-generic-password -a $env:USER -s GEMINI_API_KEY -w).Trim() }

$knowledge = Get-Content (Join-Path $root 'knowledge/aiops.md') -Raw
$terraform = (Get-ChildItem -Path (Join-Path $root 'terraform/*') -Include '*.tf', '*.sh' -File |
  ForEach-Object { "### $($_.Name)`n" + (Get-Content $_ -Raw) }) -join "`n"

$alarm = aws cloudwatch describe-alarms --alarm-names $AlarmName --query 'MetricAlarms[0].[StateValue,StateReason]' --output text
$end = (Get-Date).ToUniversalTime()
$start = $end.AddMinutes(-30)
$stats = aws cloudwatch get-metric-statistics --namespace AWS/EC2 --metric-name CPUUtilization `
  --dimensions "Name=InstanceId,Value=$DbInstanceId" `
  --start-time $start.ToString('yyyy-MM-ddTHH:mm:ssZ') --end-time $end.ToString('yyyy-MM-ddTHH:mm:ssZ') `
  --period 60 --statistics Average --output json | ConvertFrom-Json
$cpu = ($stats.Datapoints | Sort-Object Timestamp | ForEach-Object { '{0} {1:N1}%' -f $_.Timestamp, $_.Average }) -join "`n"

$loadTest = ''
if ($LoadTestFile -and (Test-Path $LoadTestFile)) { $loadTest = Get-Content $LoadTestFile -Raw }

$prompt = @"
You are an AIOps engineer. A CloudWatch alarm was raised on the database server of a two-tier web application.
Use only the knowledge base below. Explain the likely cause from the evidence, then recommend one infrastructure change.
Be direct and keep it under 200 words.

KNOWLEDGE BASE:
$knowledge

ALARM STATE AND REASON:
$alarm

DATABASE SERVER CPU, LAST 30 MINUTES (one-minute averages):
$cpu

LOAD TEST RESULT:
$loadTest

CURRENT TERRAFORM FILES:
$terraform
"@

$body = @{ contents = @(@{ parts = @(@{ text = $prompt }) }) } | ConvertTo-Json -Depth 10
$resp = $null
$used = $null
foreach ($m in $Models) {
  for ($i = 1; $i -le 2 -and -not $resp; $i++) {
    try {
      $uri = "https://generativelanguage.googleapis.com/v1beta/models/${m}:generateContent"
      $resp = Invoke-RestMethod -Method Post -Uri $uri -Headers @{ 'x-goog-api-key' = $key } -ContentType 'application/json' -Body $body -TimeoutSec 60
      $used = $m
    } catch {
      Write-Host "$m attempt $i failed: $($_.Exception.Message)"
      Start-Sleep -Seconds 10
    }
  }
  if ($resp) { break }
}
if (-not $resp) { throw 'All models failed.' }

$text = ($resp.candidates[0].content.parts | Where-Object { $_.text } | ForEach-Object { $_.text }) -join "`n"
"## AIOps agent suggestion ($used)`n`n$text" | Set-Content $OutFile
Write-Host "Alarm: $alarm"
Write-Host "Model used: $used`n"
Write-Host $text
