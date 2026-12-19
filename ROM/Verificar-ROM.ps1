param([Parameter(Mandatory=$true)][string]$Ruta)
$ErrorActionPreference = 'Stop'
$f = Get-Item -LiteralPath $Ruta
if ($f.PSIsContainer -or $f.Extension -ne '.BIN') { throw 'Seleccione un BIN final, no un TMP.' }
if ($f.Length -ne 65536 -and $f.Length -ne 33554432) { throw "Tamano inesperado: $($f.Length) bytes" }
# Read only. No data is written to the source file or sent to any service.
$bytes = [System.IO.File]::ReadAllBytes($f.FullName)
if ($bytes.Length -ne $f.Length) { throw 'El tamano del archivo cambio durante la lectura.' }
$sha = [System.Security.Cryptography.SHA256]::Create()
try { $hash = [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-','') }
finally { $sha.Dispose() }
$first = $bytes[0]
$vary = $false
for ($i=1; $i -lt 65536; $i++) {
  if ($bytes[$i] -ne $first) { $vary = $true; break }
}
if (-not $vary) { throw 'El primer bloque es uniforme; no dar por valida la lectura.' }
[PSCustomObject]@{ Archivo=$f.Name; Bytes=$bytes.Length; SHA256=$hash } | Format-List
if ($bytes.Length -eq 65536) {
  Write-Output 'MUESTRA: tamano correcto y contenido no uniforme. No valida la ROM completa.'
  return
}
$version = [System.Text.Encoding]::ASCII.GetString($bytes,0x15c1f9,7)
if ($version -cne 'GM1.00H') { throw "Version inesperada: $version; se requiere GM1.00H." }
# CRC-32/ISO-HDLC. Reference: CHDK platform/sx60hs/sub/100h/firmware_crc_data.h.
if (-not ('SX60RomCrc32' -as [type])) {
  Add-Type -TypeDefinition @'
public static class SX60RomCrc32 {
  private static readonly uint[] Table = MakeTable();
  private static uint[] MakeTable() {
    var table = new uint[256];
    for (uint i = 0; i < 256; ++i) {
      uint c = i;
      for (int j = 0; j < 8; ++j)
        c = (c & 1) != 0 ? (c >> 1) ^ 0xEDB88320u : c >> 1;
      table[i] = c;
    }
    return table;
  }
  public static uint Compute(byte[] data, int offset, int length) {
    if (data == null || offset < 0 || length < 0 || offset > data.Length - length)
      throw new System.ArgumentOutOfRangeException();
    uint c = 0xffffffffu;
    for (int i = offset; i < offset + length; ++i)
      c = Table[(c ^ data[i]) & 255u] ^ (c >> 8);
    return c ^ 0xffffffffu;
  }
}
'@
}
$regions = @(
  @{ Nombre='ROMCODE'; Offset=0x020000; Longitud=0x55bea8; Esperado='48B8905B' },
  @{ Nombre='OMAR'; Offset=0x57c0d0; Longitud=0x4fc8c; Esperado='8B847CF2' },
  @{ Nombre='ZICO'; Offset=0xad2af0; Longitud=0x112388; Esperado='568E698C' },
  @{ Nombre='RAM DATA/CODE'; Offset=0xcec5a8; Longitud=0x570b0; Esperado='91E51FD1' }
)
$results = @(
  foreach ($r in $regions) {
    $got = [SX60RomCrc32]::Compute($bytes,$r.Offset,$r.Longitud).ToString('X8')
    [PSCustomObject]@{ Region=$r.Nombre; Esperado=$r.Esperado; Obtenido=$got; Coincide=($got -ceq $r.Esperado) }
  }
)
$results | Format-Table -AutoSize
if (@($results | Where-Object { -not $_.Coincide }).Count -ne 0) {
  throw 'CRC incorrecto en una o mas regiones. No usar la ROM para desarrollo hasta revisarla.'
}
Write-Output 'VALIDADO: GM1.00H, 32 MiB, 4/4 CRC de referencia. No certifica cada byte fuera de las regiones comprobadas ni autoriza restaurar firmware.'
