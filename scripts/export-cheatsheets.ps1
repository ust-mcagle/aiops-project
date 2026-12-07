$aws = 'AWS.Tools.EC2','AWS.Tools.S3'
Install-Module $aws -Scope CurrentUser -Force

$modules = @('Microsoft.PowerShell.Management','Microsoft.PowerShell.Utility') + $aws
$rows = foreach ($m in $modules) {
  Import-Module $m -ErrorAction SilentlyContinue
  foreach ($c in Get-Command -Module $m -CommandType Cmdlet, Function) {
    $h  = Get-Help $c.Name -ErrorAction SilentlyContinue
    $ex = @($h.examples.example)[0]
    [pscustomobject]@{
      module      = $m
      command     = $c.Name
      description = ("$($h.Synopsis)" -replace '\s+', ' ').Trim()
      example     = ("$($ex.code)" -replace '\s+', ' ').Trim()
    }
  }
}
$rows | Export-Csv "$PSScriptRoot/../data/cheatsheets.csv" -NoTypeInformation
"$($rows.Count) rows written"
