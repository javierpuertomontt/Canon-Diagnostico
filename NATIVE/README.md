# SX60 Ultra N0.2 · FUNC./SET en la vista de disparo

Objetivo para la PowerShot SX60 HS GM1.00H. Con la cámara encendida y en modo foto, una pulsación normal del botón central FUNC./SET debe abrir el panel rápido original, sobre la escena en vivo. Las funciones nuevas deben convivir con las de Canon. Se descartan MENU, Mi menú, ALT, la pulsación larga y un panel dibujado aparte como mecanismos de acceso.

## Experiencia prevista

- Arriba y abajo recorren las filas del lado izquierdo. Izquierda y derecha recorren sus alternativas en la franja inferior. FUNC./SET confirma.
- Los modos de foto adicionales aparecerían en una fila de modos. Los ajustes de calidad se agruparían con su función correspondiente. Se conservan los elementos nativos, sus iconos y la personalización del usuario.
- Formato de archivo (JPEG, RAW, RAW + JPEG), tamaño de foto (L/M1/M2/S), compresión JPEG y calidad de vídeo son ajustes distintos. Una combinación de ajustes existentes es un perfil. Una opción nueva de captura exige comprobar su resultado en los archivos. No hay resoluciones nuevas verificadas.
- Cada opción define los modos compatibles y su modo recomendado. En el área de ayuda se indicaría el cambio cuando hace falta, por ejemplo «Gira la rueda a M». Al girar la rueda se vuelve a comprobar la compatibilidad. No se cambia el modo de disparo por software ni se dispara. La confirmación debe ser nueva. Si Canon cierra FUNC. durante el giro, se vuelve a entrar con FUNC./SET.
- El modo de exposición efectivo puede diferir de la inscripción de la rueda, en particular en C1/C2. Si el modo se desconoce, se impide la confirmación. La reproducción, ALT, las capturas en curso y el menú general quedan fuera del flujo.

## Estado experimental

No se ha instalado una fila ni se ha mostrado un aviso nuevo en la cámara. El código de orientación es una lógica independiente en C que se prueba en PC. La sonda C observa el estado del panel y los botones sin interceptarlos. No activa las opciones ni modifica tablas de Canon. La documentación de Canon permite personalizar y ordenar funciones existentes. No garantiza la incorporación de nuevas funciones.

La extracción GM1.00H de 32 MiB se analiza en privado, sin compartir el firmware, archivos personales ni registros. El estudio de N0.1 localizó el indicador general de MENU, que se usa únicamente para excluir esa pantalla. El port SX60HS 100h de CHDK 1.6.1 de referencia declara un valor ficticio para canon_shoot_menu_active. Una pulsación de SET tampoco basta para saber si está abierto el panel.

La desensamblación local de RecFuncMenu aporta evidencias de una tabla con 35 identificadores de 68 bytes y otra con pares de 16 bits, además de un recorrido de 14 posiciones. No son 35 opciones disponibles ni 14 espacios libres. La ubicación de cada fila puede cambiar con la personalización. La rutina de registro comprueba el límite, por lo que añadir el identificador 35 al final queda descartado. Hay que verificar las asociaciones de item, posición, grupo y opción en la cámara.

## Pruebas

- [func_policy.h](func_policy.h) aplica la regla del dial a solicitudes de modo de foto, calidad y vídeo. Las combinaciones de las pruebas son ejemplos. El mensaje no está conectado al renderizador de Canon.
- [probe_logic.h](probe_logic.h) correlaciona una transición de SET desde la vista de disparo con señales candidatas de FUNC. y descarta MENU, reproducción, ALT y captura. Hasta 128 eventos en 90 segundos, muestreados como máximo cada 30 ms. Las pulsaciones muy breves se pueden perder.
- [probe_chdk.h](probe_chdk.h) comprueba modelo, subversión, cadena GM1.00H y marcador voluntario ULFPROBE.TXT. Lee campos escalares fijos, sin seguir punteros del panel, y se limita a un archivo ULFnnn.LOG en la SD al volver a una vista de foto en reposo. Si falta la línea END, el registro está incompleto. Los campos y su interpretación requieren validación física.
- [apply_probe.py](apply_probe.py) prepara una copia de fuentes. Por defecto exige SVN limpio de release-1_6 r6355. La alternativa explícita de compilación usa [una revisión Git fija de CHDK 1.6.1](https://github.com/Anda2012/CHDK/tree/cc5012cda189a364418ff5d903bb13256234efe6). No está acreditada su equivalencia con SVN r6355. El ensayo de integración continua no genera un paquete instalable para el usuario.
- [analyze_menu.py](analyze_menu.py) valida en local tamaño, versión y cuatro CRC de referencia. Los nombres y las direcciones no son interfaces invocables. No se escribe en la ROM.

Para reproducir las pruebas de lógica desde la raíz con Python 3 y un compilador C99 en Linux:

```sh
python3 NATIVE/tests/test_analyze.py
cc -std=c99 -Wall -Wextra -Werror NATIVE/tests/test_probe.c -o /tmp/test-func
/tmp/test-func
```

Para avanzar se necesita comprobar las transiciones reales de apertura, selección vertical y horizontal y cierre. El control negativo será abrir MENU sin pasar por FUNC. Después habrá que validar los elementos y el texto de ayuda antes de intentar una opción inocua. Las pruebas físicas se harán solo sobre una SD de prueba operativa, con respaldo previo. Si se muestra un error de tarjeta se suspende la prueba. No instalar la sonda experimental.

## Referencias

- [Guía Canon en español, p. 29](https://gdlp01.c-wss.com/gds/4/0300016704/01/PowerShot_SX60_HS_Camera_User_Guide_ES.pdf#page=29) y [personalización, pp. 97–98](https://gdlp01.c-wss.com/gds/4/0300016704/01/PowerShot_SX60_HS_Camera_User_Guide_ES.pdf#page=97).
- CHDK 1.6.1 de referencia para la [tecla SET](https://github.com/Anda2012/CHDK/blob/cc5012cda189a364418ff5d903bb13256234efe6/platform/sx60hs/kbd.c), [mapa de modos](https://github.com/Anda2012/CHDK/blob/cc5012cda189a364418ff5d903bb13256234efe6/platform/sx60hs/shooting.c), [símbolos](https://github.com/Anda2012/CHDK/blob/cc5012cda189a364418ff5d903bb13256234efe6/platform/sx60hs/sub/100h/stubs_min.S) y [CRC](https://github.com/Anda2012/CHDK/blob/cc5012cda189a364418ff5d903bb13256234efe6/platform/sx60hs/sub/100h/firmware_crc_data.h).
