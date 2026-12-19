$ErrorActionPreference = 'Stop'
$verify = Join-Path $PSScriptRoot '../ROM/Verificar-ROM.ps1'
$dir = Join-Path ([System.IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString())
[void][System.IO.Directory]::CreateDirectory($dir)
try {
  $sample = Join-Path $dir 'PROBE.BIN'
  $b = New-Object byte[] 65536
  $b[1] = 1
  [IO.File]::WriteAllBytes($sample,$b)
  $sampleOutput = (& $verify -Ruta $sample | Out-String)
  if ($sampleOutput -notmatch 'MUESTRA:') { throw 'Probe classification failed' }
  $bad = Join-Path $dir 'BAD.BIN'
  $b = New-Object byte[] 33554432
  $b[1] = 1
  [Text.Encoding]::ASCII.GetBytes('GM1.00H').CopyTo($b,0x15c1f9)
  [IO.File]::WriteAllBytes($bad,$b)
  $rejected = $false
  try { & $verify -Ruta $bad | Out-Null } catch {
    if ($_.Exception.Message -like 'CRC incorrecto*') { $rejected = $true }
    else { throw }
  }
  if (-not $rejected) { throw 'Corrupt ROM not rejected' }
  $vector = [Text.Encoding]::ASCII.GetBytes('123456789')
  if ([SX60RomCrc32]::Compute($vector,0,$vector.Length).ToString('X8') -cne 'CBF43926') { throw 'CRC32 known vector failed' }
  Write-Output 'ROM verifier: sample accepted as sample, corrupt firmware rejected, CRC32 known vector passed.'
} finally {
  Remove-Item -LiteralPath $dir -Recurse -Force
}
