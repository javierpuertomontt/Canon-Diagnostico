# SX60 Ultra V1.0

[Distribución compilada, controles y prueba en cámara](ULTRA/README.md). El contenido que sigue documenta las versiones anteriores.

# SX60 Ultra — Canon PowerShot SX60 HS

## Proyecto vigente — SX60 Ultra V1.0

La dirección actual es una distribución propia y compilada a partir de CHDK para SX60 HS GM1.00H, con interfaz gráfica nueva en español y acceso directo mediante un botón físico. El producto final será la única distribución adicional instalada en la SD, con una estructura mínima y sin mantener la interfaz clásica de CHDK como opción paralela.

**[CONTEXTO_SX60_ULTRA_CODEX.md](CONTEXTO_SX60_ULTRA_CODEX.md)** es el encargo vigente para continuar el desarrollo desde Codex local en Windows. La investigación de integración en FUNC./SET y las pruebas N0.2–N0.4 quedan abandonadas. No instalar los paquetes históricos como si fueran la nueva versión.

---

## Historial de diagnóstico y prototipos

Lo que sigue se conserva como antecedente técnico. Estas instrucciones corresponden a las etapas anteriores, no al objetivo V1.0.

Herramienta local para Canon PowerShot SX60 HS, firmware Canon 1.00H (100h). Usa CHDK 1.6.1 como dependencia, no reemplaza firmware ni modifica ajustes de captura. No incluye CHDK binario ni firmware Canon. La cámara no necesita Internet. No hay telemetría.

## SX60 Ultra N0.4 · FUNC./SET en la vista de disparo

El objetivo es elegir nuevos modos y ajustes de calidad desde el panel rápido de Canon. Se mantiene la vista en vivo, con categorías a la izquierda, opciones abajo y ayuda para el dial de modos. MENU y la estrella quedan fuera del flujo. El acceso habitual prescindirá de ALT y del lanzamiento manual de scripts.

[Investigación del panel FUNC.](NATIVE/README.md) · Fase experimental. El código de diagnóstico observa estados y las pruebas de escritorio simulan avisos de la rueda. Todavía no hay opciones nuevas en la cámara. El artefacto independiente **SX60-FUNC-N04-Preparador** de Actions permite preparar una sesión de prueba de 45 segundos con CHDK 1.6.1 r6355. Requiere respaldo y una SD que acepte fotos sin errores. El paquete v0.1 sigue siendo el prototipo anterior.

## SX60 Ultra v0.1 (prototipo Lua anterior)

Nueva interfaz en español para la SX60 HS/100h: cuadrícula de 4 tarjetas, temporizador configurable, intervalómetro de prueba, estado y ayuda. Funciona sobre la instalación CHDK existente; solo hay que copiar `CHDK/SCRIPTS/SX60ULT.LUA`. No cambia ajustes de Canon ni escribe firmware; la captura requiere doble confirmación y modo P. Primera prueba física: solo navegación y estado en reproducción. Consulta [GUIA-ULTRA.md](GUIA-ULTRA.md) antes de capturar.

![Vista previa simulada de la interfaz SX60 Ultra](docs/SX60-Ultra-v01-preview.png)

## Actualización ROM v2.2

Los registros físicos v2.1 de ambos modos alcanzaron 65 536 bytes y se interrumpieron justo antes del cálculo de porcentaje. Se elimina math.floor (no disponible en la biblioteca reducida documentada de Lua para CHDK) y se protege el mensaje de avance. El LOG incluye el segundo bloque de 64 KiB y las etapas de cierre, verificación y renombrado. La muestra y el modo completo se prueban sin biblioteca math, con fallo simulado de consola y con fallo de lectura. La extracción completa de 32 MiB ya terminó correctamente en una SX60 HS 100h real y se verificaron los cuatro CRC32 de referencia. Sustituye únicamente SX60ROM.LUA, conserva los archivos previos y sigue la guía.

## Actualización desde V1 (CHDK ya instalado)

La primera prueba física V1 en SX60 HS/100h terminó con un informe COMPLETO. No necesitas reinstalar CHDK ni formatear la SD. Copia los nuevos scripts siguiendo [la guía V2](GUIA-V2.md). Primero ejecuta ADV y luego realiza solamente la prueba ROM de 64 KiB; espera revisión antes de la extracción completa. Las herramientas son independientes.

## Instalación inicial en Windows 11 (V1)

1. Usa una batería completamente cargada y preferiblemente una tarjeta SD de prueba de 8–32 GB. Haz una copia de seguridad antes de tocar cualquier tarjeta. La SD de 64 GB puede usarse con una sola partición FAT32 arrancable, pero suele venir exFAT; no formatees la tarjeta con fotos sin respaldo.
2. Descarga el paquete **completo** de CHDK estable para **SX60HS 100h** desde https://build.chdk.photos/ (rama release) o https://hacki.someserver.de/ (archivo sx60hs-100h-1.6.1-6355-full.zip). No utilices otra versión de firmware.
3. Prepara la tarjeta con el método de arranque automático explicado en https://chdk.fandom.com/wiki/Prepare_your_SD_card . En Windows se puede utilizar CHIMP (https://github.com/CHDKUtil/CHIMP/releases) o STICK, seleccionando exclusivamente la tarjeta correcta y verificando el modelo/firmware. Si el instalador antiguo no logra descargar CHDK, sigue el procedimiento manual de la wiki con el ZIP completo descargado. No uses el método de actualización de firmware del menú Canon en este modelo DIGIC 6.
4. Descarga este repositorio con Code > Download ZIP. Extrae el ZIP y copia únicamente CHDK/SCRIPTS/SX60DIAG.LUA a la carpeta CHDK/SCRIPTS de la tarjeta ya preparada. No reemplaces DISKBOOT.BIN ni otras carpetas de CHDK.
5. Expulsa la tarjeta desde Windows, mueve la pestaña física a LOCK, insértala con la cámara apagada y enciende usando el botón de reproducción (triángulo azul). Debe verse el inicio de CHDK. Si no aparece, apaga y revisa la preparación; no pruebes firmwares diferentes.
6. En reproducción, pulsa brevemente el botón de reproducción para entrar en ALT. Pulsa FUNC/SET, elige Load Script from File y selecciona SX60DIAG.LUA. Sal del menú de script y, con ALT visible, pulsa el disparador a fondo para ejecutar. No habilites Script Autostart. No grabes video durante el diagnóstico.
7. Al terminar debe aparecer Informe listo y A/SX60_001.TXT (el número aumenta si ya existe un informe). Apaga la cámara antes de extraer la SD. Desbloquea la SD para leerla en el computador y envía el TXT por un canal privado, no lo subas al repositorio público.

Para regresar al uso normal, apaga la cámara, retira la SD, desbloquéala y vuelve a insertarla; o utiliza otra tarjeta. CHDK normalmente no se carga con la tarjeta desbloqueada. Si se congela, espera a que termine cualquier escritura antes de apagar; retira la batería solo como último recurso. CHDK es software no oficial y no está exento de riesgos.

## Qué recoge

- Identidad de compilación CHDK, modelo objetivo, firmware objetivo, sistema operativo y propset.
- Información de heaps de memoria, no la RAM física total.
- Voltaje de batería y lecturas térmicas expuestas por CHDK.
- Capacidad y espacio libre de la SD; estimaciones de fotografías.
- Estado del modo, posición y pasos de zoom, tipo de filtro ND, estado RAW y vídeo.
- Presencia de APIs fotográficas, sin ejecutar capturas ni probar límites mecánicos.
- Los datos no disponibles se marcan N/D. Las lecturas en reproducción pueden no ser representativas de captura. Un informe COMPLETO significa que terminó la rutina, no que todas las APIs funcionaron.

El script rechaza un modelo/firmware objetivo diferente, el modo de captura, batería por debajo de un umbral conservador de 7000 mV y poco espacio. Solo crea un informe nuevo en la SD. No usa peek/poke, llamadas nativas arbitrarias, cambios de ajustes ni carga automática.

## Diagnóstico avanzado y ROM

- `SX60ADV.LUA`: consultas de captura, óptica, propiedades documentadas, geometría RAW y memoria; genera ADV_001.TXT.
- `SX60ROM.LUA`: lectura fija de ROM con prueba inicial de 64 KiB; modo completo de 32 MiB separado, confirmación SET y archivo temporal con validación de tamaño. No escribe memoria interna.
- `ROM/Verificar-ROM.ps1`: tamaño, SHA-256, versión interna y cuatro CRC32 de referencia en Windows. No certifica las zonas no cubiertas ni autoriza restaurar firmware.

Consulta [GUIA-V2.md](GUIA-V2.md) antes de ejecutar. No publicar ROM ni informes privados. La V2 y el dumper ya tuvieron una prueba física exitosa; el rango ROM de 32 MiB está documentado y fue extraído en una unidad 100h.

## Validación

La prueba de Lua 5.1 simula APIs y escritura en SD; no es una prueba sobre hardware. La V1, los informes ADV y la lectura completa ROM finalizaron sobre una cámara real. La prueba de CRC cubre las cuatro regiones de referencia de CHDK, no toda la ROM. GitHub Actions comprueba sintaxis, ejecuta las pruebas y empaqueta los scripts, guías y verificador, sin incluir CHDK.

Fuentes: https://chdk.fandom.com/wiki/SX60HS ; https://chdk.fandom.com/wiki/Lua/Lua_Reference ; https://chdk.fandom.com/wiki/Script_commands ; https://chdk.setepontos.com/d/13525-cant-find-firmware-version-power-shot-sx60-hs/20

## Verificación ROM v2.2.1

No cambia el script de la cámara (sigue v2.2). El verificador local comprueba GM1.00H y cuatro CRC32 definidos en [el código de referencia CHDK](https://github.com/strobecat/chdk/blob/trunk/platform/sx60hs/sub/100h/firmware_crc_data.h). Una muestra de 64 KiB solo se clasifica como muestra. El firmware original y registros privados no se incluyen. La lectura de 32 MiB y los 4 CRC coincidentes no implican que se pueda restaurar la memoria interna ni que todos los bytes fuera de esas regiones sean idénticos a una referencia.
