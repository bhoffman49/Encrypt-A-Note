# check_encoding.ps1 - fail if any Pascal/DFM source holds non-ASCII bytes
# without a UTF-8 BOM. Such a file compiles as Windows-1252, turning an em-dash
# into mojibake (the RegisterForm hint bug of 2026-12-08). Run from the project
# root; exits 1 and lists offenders when any is found, 0 when all are clean.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot   # tools\.. = project root
$dirs = @((Join-Path $root 'src'), (Join-Path $root 'tools'))
$bad = @()

foreach ($dir in $dirs) {
  if (-not (Test-Path $dir)) { continue }
  Get-ChildItem -Path $dir -Recurse -Include *.pas, *.dpr, *.dfm -File | ForEach-Object {
    $bytes = [System.IO.File]::ReadAllBytes($_.FullName)
    $hasBom = ($bytes.Length -ge 3) -and ($bytes[0] -eq 0xEF) -and
              ($bytes[1] -eq 0xBB) -and ($bytes[2] -eq 0xBF)
    if (-not $hasBom) {
      foreach ($b in $bytes) {
        if ($b -ge 0x80) {
          $bad += $_.FullName.Substring($root.Length + 1)
          break
        }
      }
    }
  }
}

if ($bad.Count -gt 0) {
  Write-Host 'ENCODING CHECK FAILED: non-ASCII bytes without a UTF-8 BOM:'
  $bad | ForEach-Object { Write-Host ('  ' + $_) }
  Write-Host 'Save these files as UTF-8 with BOM, or keep them pure ASCII.'
  exit 1
}
exit 0
