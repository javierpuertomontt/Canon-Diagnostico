param([Parameter(Mandatory=$true)][string]$Ruta)
$ErrorActionPreference = 'Stop'
$f = Get-Item -LiteralPath $Ruta
if ($f.PSIsContainer -or $f.Extension -ne '.BIN') { throw 'Seleccione un BIN final, no un TMP.' }
if ($f.Length -ne 65536 -and $f.Length -ne 33554432) { throw "Tamano inesperado: $($f.Length) bytes" }
$hash = Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256
$stream = [System.IO.File]::OpenRead($f.FullName)
try {
  $bytes = New-Object byte[] 65536
  $n = $stream.Read($bytes, 0, $bytes.Length)
  if ($n -ne 65536) { throw 'No se pudo leer la muestra inicial.' }
  $first = $bytes[0]
  $vary = $false
  foreach ($byte in $bytes) { if ($byte -ne $first) { $vary = $true; break } }
  if (-not $vary) { throw 'El primer bloque es uniforme; no dar por valida la lectura.' }
} finally { $stream.Dispose() }
[PSCustomObject]@{ Archivo=$f.Name; Bytes=$f.Length; SHA256=$hash.Hash; Resultado='Tamano y muestra inicial plausibles; no certifica que toda la ROM sea correcta' } | Format-List
