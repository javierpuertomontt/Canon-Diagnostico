# Diagnóstico avanzado y extracción de ROM — SX60 HS 1.00H (ROM v2.2)

Requiere **la instalación que ya funcionó**: CHDK 1.6.1, revisión 6355, sx60hs/100h. No formatees ni sustituyas DISKBOOT.BIN. Batería completamente cargada, cámara sin cable USB, respaldo de la SD, nada de M-Film. No se incluyen firmware Canon ni binarios de CHDK.

## Actualización ROM v2.2

Los registros de v2.1 confirman que la muestra y la extracción completa terminan inesperadamente justo después de registrar 64 KiB. La siguiente instrucción usaba math.floor para el porcentaje, no documentada en la biblioteca reducida de CHDK. Se elimina el cálculo y se registran etapas posteriores; un fallo de visualización no detiene la copia. Sustituye únicamente SX60ROM.LUA; conserva los informes ADV, el BIN de prueba y los TMP/LOG previos. Primero prueba con casilla desmarcada y confirma que existe el nuevo BIN de 65 536 bytes y su LOG dice COMPLETO. Luego prueba completa con casilla marcada. Si se detiene, conserva el TMP, el LOG y toma una foto del error en pantalla. Si vuelve a fallar, no repitas: alternativa USB con chdkptp. No se elimina ningún límite de batería, tamaño ni confirmación.

## 1. Copiar los scripts

Apaga la cámara, espera a que termine toda escritura, retira la SD, quita LOCK y ponla en el lector de Windows. Descarga el ZIP del repositorio, descomprime y copia solamente estos dos archivos a la carpeta existente CHDK/SCRIPTS de la SD: SX60ADV.LUA y SX60ROM.LUA. Conserva SX60DIAG.LUA. Expulsa la SD y vuelve a poner LOCK antes de insertarla.

## 2. Diagnóstico avanzado (primero)

1. Enciende con ON/OFF (modo fotografía), deja el dial en P o M, sin grabar vídeo. Si tienes la tapa del objetivo puesta, quítala. Deja el zoom en gran angular y apunta a una escena bien iluminada. No apuntes al Sol.
2. Pulsa brevemente reproducción (triángulo azul, a la derecha del visor); aparece ALT. Si estás en reproducción, sal de ALT y pasa a modo foto normalmente antes de volver a ALT.
3. FUNC/SET, Load Script from File, selecciona SX60ADV.LUA y confirma con FUNC/SET. Autostart Off. MENU para volver a ALT. Verifica que abajo figure SX60 Diagnostico V2, no Intervalometer.
4. Pulsa el disparador a fondo una sola vez. Deberían verse los nombres de las secciones y luego "Informe listo: A/ADV_001.TXT". No toma fotografías ni acciona el objetivo. Si hay error, toma foto del mensaje y guarda el TXT parcial.
5. Opcional (solo si todo funciona): sal de ALT con una pulsación breve de reproducción; modifica manualmente el zoom con su palanca al extremo tele en una escena bien iluminada; vuelve a ALT y ejecuta el mismo script. Obtendrás ADV_002.TXT. No se fuerza el motor ni se modifican calibraciones.
6. Apaga, espera a que termine la escritura, retira SD, desbloquea y envía ambos TXT en privado.

Los valores de enfoque y exposición pueden estar desactualizados porque el script no simula medio disparo ni realiza capturas. DOF y RAW son metadatos, no lecturas del búfer de píxeles. N/D significa no disponible, no necesariamente incompatible. No se prueban límites ni se escriben PropertyCases. No se enumeran datos privados o parámetros desconocidos.

## 3. ROM: primera prueba de lectura (64 KiB)

Realízala en una sesión separada, tras comprobar los TXT. La lectura directa tiene riesgo de bloqueo aun siendo de solo lectura; no hay garantía de que un rango completo sea accesible en tu unidad. No autoriza escribir ROM, tocar MMIO ni desactivar protecciones.

1. Con la SD preparada y bloqueada, enciende con reproducción (triángulo azul), objetivo retraído. Carga completa. Si ves M/P/imagen en directo, apaga y vuelve a encender en reproducción. No cambies el dial durante la lectura.
2. Pulsa brevemente reproducción de nuevo para ALT. FUNC/SET > Load Script from File > SX60ROM.LUA. Configura Autostart Off y deja desmarcada la casilla Lectura 0=prueba 1=ROM (0 = prueba). MENU, comprueba SX60 ROM v2.2 y ALT.
3. Pulsa disparador una vez. El script anuncia Prueba ROM: 64 KiB. Pulsa FUNC/SET para confirmar (MENU cancela). Si no confirmas en unos 30 s no se inicia.
4. Espera "Lectura terminada: A/ROMP001.BIN". Apaga solo tras terminar y ver que la SD no está activa. Si aparece error o se bloquea, no repitas; no retires SD mientras está siendo escrita. Un TMP denota salida incompleta.
5. Retira SD, desbloquea, copia ROMP001.BIN al PC y adjúntalo en privado. Tamaño exacto: 65 536 bytes. NO subas a GitHub firmware o ROM de la cámara.

**Detente si la muestra no termina con BIN de 65 536 bytes y LOG COMPLETO.** En esta unidad 100h ya se revisó la muestra inicial; si la nueva muestra termina correctamente puedes seguir con la extracción completa.

## 4. ROM completa (solo después de revisar la prueba)

Conserva ROMP001.BIN en la SD. Misma sesión de reproducción y selección SX60ROM.LUA, ahora casilla Lectura marcada (=1) y Autostart Off. Disparador, y SET confirma explícitamente. El script exige una muestra previa del tamaño correcto con primera palabra coincidente; esto es una comprobación mínima, no sustituye el análisis de la muestra.

El script lee únicamente el intervalo de ROM documentado de la SX60 HS (0xFC000000 a 0xFDFFFFFF, 32 MiB), por palabras alineadas, bloques de 4 KiB, y escribe un TMP en la SD. No usa poke ni llamadas nativas ni escribe memoria interna. Cada 64 KiB comprueba batería y modo, y cede tiempo; el avance en bytes se muestra a los 64 KiB y a partir de ahí cada 256 KiB. La lectura de 8 388 608 palabras por Lua puede tardar varios minutos o más. Si hay progreso, no confundas eso con un bloqueo. Si necesitas cancelar, mantén MENU hasta que se muestre la cancelación; espera a que termine la escritura. No extraigas SD antes. Si se congela realmente, intenta apagar normalmente; batería solo último recurso. Nunca consideres un TMP completo.

Al terminar: ROMF001.BIN (33 554 432 bytes). El número puede aumentar para evitar sobrescribir. Conserva también el archivo LOG con el mismo número. Guarda el BIN en privado. Opcional: en PowerShell, desde la carpeta descomprimida, ejecuta `powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\ROM\Verificar-ROM.ps1 -Ruta "E:\ROMF001.BIN"` (adapta la letra de SD). Si Windows bloquea el archivo por haberlo descargado, puedes usar directamente `Get-FileHash -Algorithm SHA256 -LiteralPath "E:\ROMF001.BIN"` y Propiedades para verificar tamaño sin cambiar políticas. El verificador v2.2.1 comprueba además GM1.00H y cuatro CRC32 con los valores de referencia de CHDK. Los cuatro coincidieron en una extracción física. Las zonas no cubiertas por esos CRC no se certifican. No sirve para restaurar firmware. Adjunta el BIN comprimido como ZIP/RAR en el chat, nunca al repo público.

## Referencias técnicas

- Mapa ROM y dump real de SX60 HS: https://chdk.setepontos.com/d/12142-sx60-hs-100b-fw-dump/1 y https://chdk.setepontos.com/d/12994 (otras revisiones del mismo modelo; la accesibilidad en 100h aún debe probarse).
- Port 100h: https://chdk.setepontos.com/d/12532-sx60hs-porting-sx60hs/837
- Lua del CHDK: https://www.aggregate.org/DIT/CHDK/chdkluaref.pdf (peek, bitshru, get_meminfo y consultas).
- Documentación actual de CHDK: https://chdk.fandom.com/wiki/Lua/Lua_Reference
- Alternativa de lectura por USB si Lua resulta demasiado lento: chdkptp, https://chdk.setepontos.com/d/14768-how-to-dump-buffer-data-imagery ; no se requiere instalar drivers para este paquete.
