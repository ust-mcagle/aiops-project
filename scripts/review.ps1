param(
  [Parameter(Mandatory)][string]$DiffFile,
  [Parameter(Mandatory)][string]$OutFile,
  [string]$ContextFile = '',
  [string[]]$Models = @('gemini-3.8-flash', 'gemini-3.6-flash', 'gemini-3.5-flash-lite')
)
$ErrorActionPreference = 'Stop'

$knowledge = Get-Content (Join-Path $PSScriptRoot '../knowledge/well-architected.md') -Raw
$diff = Get-Content $DiffFile -Raw
if ([string]::IsNullOrWhiteSpace($diff)) { $diff = '(no changes)' }
if ($diff.Length -gt 30000) { $diff = $diff.Substring(0, 30000) }
$context = ''
if ($ContextFile -and (Test-Path $ContextFile)) { $context = Get-Content $ContextFile -Raw }
if ($context.Length -gt 20000) { $context = $context.Substring(0, 20000) }

$prompt = @"
You are an AWS Well-Architected code reviewer.
Use only the knowledge base below. Review the architecture shown in the repository files and the pull request diff.
For each finding give: pillar, pattern or anti-pattern, file, and the recommended change.
Be direct and keep it under 200 words. If there are no findings, say so.

KNOWLEDGE BASE:
$knowledge

REPOSITORY FILES:
$context

PULL REQUEST DIFF:
$diff
"@

$body = @{ contents = @(@{ parts = @(@{ text = $prompt }) }) } | ConvertTo-Json -Depth 10

$resp = $null
$used = $null
foreach ($m in $Models) {
  for ($i = 1; $i -le 2 -and -not $resp; $i++) {
    try {
      $uri = "https://generativelanguage.googleapis.com/v1beta/models/${m}:generateContent"
      $resp = Invoke-RestMethod -Method Post -Uri $uri -Headers @{ 'x-goog-api-key' = $env:GEMINI_API_KEY } -ContentType 'application/json' -Body $body -TimeoutSec 60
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
"## AI coding agent review ($used)`n`n$text" | Set-Content $OutFile
Write-Host "Model used: $used"
Write-Host $text
