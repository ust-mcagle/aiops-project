param(
  [Parameter(Mandatory)][string]$DiffFile,
  [Parameter(Mandatory)][string]$OutFile,
  [string]$Model = 'gemini-3.8-flash'
)
$ErrorActionPreference = 'Stop'

$knowledge = Get-Content (Join-Path $PSScriptRoot '../knowledge/well-architected.md') -Raw
$diff = Get-Content $DiffFile -Raw
if ([string]::IsNullOrWhiteSpace($diff)) { $diff = '(no changes)' }
if ($diff.Length -gt 30000) { $diff = $diff.Substring(0, 30000) }

$prompt = @"
You are an AWS Well-Architected code reviewer.
Use only the knowledge base below. Review the pull request diff.
For each finding give: pillar, pattern or anti-pattern, file, and the recommended change.
Be direct and keep it under 200 words. If there are no findings, say so.

KNOWLEDGE BASE:
$knowledge

PULL REQUEST DIFF:
$diff
"@

$body = @{ contents = @(@{ parts = @(@{ text = $prompt }) }) } | ConvertTo-Json -Depth 10
$uri = "https://generativelanguage.googleapis.com/v1beta/models/${Model}:generateContent"

$resp = $null
for ($i = 1; $i -le 3 -and -not $resp; $i++) {
  try {
    $resp = Invoke-RestMethod -Method Post -Uri $uri -Headers @{ 'x-goog-api-key' = $env:GEMINI_API_KEY } -ContentType 'application/json' -Body $body
  } catch {
    Write-Host "Attempt $i failed: $($_.Exception.Message)"
    if ($i -eq 3) { throw }
    Start-Sleep -Seconds 20
  }
}

$text = ($resp.candidates[0].content.parts | Where-Object { $_.text } | ForEach-Object { $_.text }) -join "`n"
"## AI coding agent review ($Model)`n`n$text" | Set-Content $OutFile
Write-Host $text
