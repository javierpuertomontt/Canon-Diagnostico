# SX60 Ultra N0.4 · FUNC./SET en la vista de disparo

Objetivo para la PowerShot SX60 HS GM1.00H. Con la cámara encendida y en modo foto, una pulsación normal del botón central FUNC./SET debe abrir el panel rápido original, sobre la escena en vivo. Las funciones nuevas deben convivir con las de Canon. Se descartan MENU, Mi menú, ALT, la pulsación larga y un panel dibujado aparte como mecanismos de acceso.

## Prueba de una sesión con CHDK instalado

Requiere una SX60 HS 1.00H, CHDK 1.6.1 r6355 funcional con arranque por SD y acceso a un lector. Solo realizar la prueba después de respaldar fotos y configuración y verificar que una foto normal se guarda y se abre. Ante «Error tarjeta memoria» o cero disparos disponibles, suspender la prueba. No formatear la SD.

1. Descarga el artefacto **SX60-FUNC-N04-Preparador** de una ejecución correcta en [Actions](https://github.com/javierpuertomontt/Canon-Diagnostico/actions/workflows/diagnostico.yml). También puedes generar el HTML desde la raíz del repositorio con `python3 NATIVE/build_kit.py SX60_FUNC_Prueba_N04.html`. El archivo `preparar.html` del repositorio es una plantilla.
2. Abre **SX60_FUNC_Prueba_N04.html** en Chrome o Edge del notebook. En el lector, copia `CHDK/CCHDK4.CFG` al disco del notebook y selecciona la copia. El procesamiento es local. Extrae el ZIP en el notebook. Guarda la carpeta RESPALDO-PC. En PRUEBA hay solo dos archivos que debes copiar a las mismas rutas de la SD, primero el nuevo `CHDK/SCRIPTS/SX60FUNC.LUA` y luego el `CHDK/CCHDK4.CFG` temporal. Si ya se usó N0.3, reemplaza SX60FUNC.LUA con N0.4; conserva cualquier script ajeno. No reemplaces DISKBOOT.BIN.
3. Expulsa la SD, devuelve la pestaña a LOCK y usa ON/OFF con batería cargada, tapa retirada y dial en P. CHDK entra brevemente en ALT al arrancar la prueba. El script solicita salir y comprueba el modo antes de registrar datos. A los 12 segundos, si la cámara muestra la escena en P sin ALT ni errores, sigue la secuencia de la guía con el botón central y las flechas. El aviso de la consola puede estar oculto fuera de ALT. Deja el valor original seleccionado antes de confirmar. El registro dura 45 segundos, con un límite adicional de 160 cambios. La captura de teclas es por muestreo. No se pulsa el disparador.
4. Espera 90 segundos desde el encendido y a que termine la escritura. Apaga normalmente. Copia el nuevo UF4nnn.LOG de la raíz de la SD. La herramienta permite revisar las teclas detectadas sin subir el archivo. El nuevo registro se abre y se cierra desde el inicio del script; conserva incluso intentos interrumpidos. Si falta END, la prueba quedó incompleta. El modo de inicio único se desactiva al arrancar si la SD acepta la escritura. De todos modos, restaura el CCHDK4.CFG original y retira el script de prueba antes del siguiente uso. La copia restaura la configuración principal de CHDK, no los cambios manuales del menú Canon.

El ZIP personal contiene una copia exacta de la configuración y otra con los campos 53 y 54 ajustados. No lo compartas. La estructura se contrasta con [conf.c](https://github.com/Anda2012/CHDK/blob/cc5012cda189a364418ff5d903bb13256234efe6/core/conf.c), [conf.h](https://github.com/Anda2012/CHDK/blob/cc5012cda189a364418ff5d903bb13256234efe6/include/conf.h) y el [arranque de CHDK](https://github.com/Anda2012/CHDK/blob/cc5012cda189a364418ff5d903bb13256234efe6/core/main.c) de referencia. Las pruebas de configuración usan datos sintéticos. La compatibilidad física con r6355 debe verificarse.

La versión N0.3 solo escribía después de la sesión. Eso podía ocultar fallos de arranque, batería, estado y lectura. N0.4 guarda primero START, identificación, alimentación, el estado antes y después de exit_alt, la comprobación de ROM y lotes de hasta 10 eventos o tres segundos. Cada escritura se cierra y comprueba el tamaño. El registro guarda milisegundos, seis valores experimentales del panel, teclas, modo efectivo, indicador de menú general y los valores de formato, tamaño y compresión. La máscara de teclas suma 1 para SET, 2 para arriba, 4 para abajo, 8 para izquierda, 16 para derecha y 32 para MENU. Un cierre END con reason=time indica que se agotaron los 45 segundos. Otros motivos indican una sesión parcial. Un registro completo por sí solo no valida la interpretación de los campos.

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
- [analyze_menu.py](analyze_menu.py) valida en local tamaño, versión y cuatro CRC de referencia. También contrasta las cuatro referencias de FUNC. con sus cargas de datos, el límite de 35 en tres rutinas y la separación entre las dos tablas. Son comprobaciones estáticas. Los nombres y las direcciones no son interfaces invocables. No se escribe en la ROM.

Para reproducir las pruebas de lógica desde la raíz con Python 3, Lua 5.1, Node y un compilador C99 en Linux.

```sh
lua5.1 NATIVE/tests/test_func.lua
node NATIVE/tests/test_kit.js
python3 NATIVE/tests/test_analyze.py
cc -std=c99 -Wall -Wextra -Werror NATIVE/tests/test_probe.c -o /tmp/test-func
/tmp/test-func
```

Para avanzar se necesita comprobar las transiciones reales de apertura, selección vertical y horizontal y cierre. El control negativo será abrir MENU sin pasar por FUNC. Después habrá que validar los elementos y el texto de ayuda antes de intentar una opción inocua. Las pruebas físicas se harán solo sobre una SD de prueba operativa, con respaldo previo. Si se muestra un error de tarjeta se suspende la prueba. La sonda C sigue reservada para compilación. La prueba N0.4 utiliza el CHDK ya instalado y el script independiente.

## Referencias

- [Guía Canon en español, p. 29](https://gdlp01.c-wss.com/gds/4/0300016704/01/PowerShot_SX60_HS_Camera_User_Guide_ES.pdf#page=29) y [personalización, pp. 97–98](https://gdlp01.c-wss.com/gds/4/0300016704/01/PowerShot_SX60_HS_Camera_User_Guide_ES.pdf#page=97).
- CHDK 1.6.1 de referencia para la [tecla SET](https://github.com/Anda2012/CHDK/blob/cc5012cda189a364418ff5d903bb13256234efe6/platform/sx60hs/kbd.c), [mapa de modos](https://github.com/Anda2012/CHDK/blob/cc5012cda189a364418ff5d903bb13256234efe6/platform/sx60hs/shooting.c), [símbolos](https://github.com/Anda2012/CHDK/blob/cc5012cda189a364418ff5d903bb13256234efe6/platform/sx60hs/sub/100h/stubs_min.S) y [CRC](https://github.com/Anda2012/CHDK/blob/cc5012cda189a364418ff5d903bb13256234efe6/platform/sx60hs/sub/100h/firmware_crc_data.h).
