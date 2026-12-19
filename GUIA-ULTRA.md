# SX60 Ultra v0.1 — primera interfaz gráfica para SX60 HS

**Compatible inicialmente con Canon PowerShot SX60 HS / firmware GM1.00H / CHDK 1.6.1 rev. 6355.** Esta es una aplicación Lua que funciona sobre CHDK. No reemplaza la interfaz Canon, no modifica la ROM ni necesita el BIN extraído para funcionar. No es necesario reinstalar CHDK.

![Vista previa del menú de SX60 Ultra, simulada desde las llamadas de dibujo](docs/SX60-Ultra-v01-preview.png)

La imagen es un render del código de dibujo ejecutado en la simulación. No es una foto de la pantalla: colores, tamaño de letra y refresco deben verificarse en la cámara real. La pantalla inicial usa cuatro tarjetas, selección azul y textos en español (sin tildes en la cámara por compatibilidad con la fuente de CHDK).

## A. Instalación (solo un archivo)

1. Apaga la cámara. Espera a que el LED de actividad de la tarjeta se apague; extrae la SD.
2. Pasa la pestaña LOCK a desbloqueado e inserta la tarjeta en el lector de Windows.
3. Descomprime el paquete. Copia `CHDK/SCRIPTS/SX60ULT.LUA` en la carpeta **CHDK/SCRIPTS** existente de la tarjeta. Mantén los scripts de diagnóstico y los archivos CHDK existentes; no copies DISKBOOT.BIN, no formatees ni subas ROM/LOG privados.
4. Expulsa la tarjeta desde Windows, devuelve la pestaña a LOCK y vuelve a insertarla.

## B. Primera prueba: interfaz sin tomar fotos

1. Enciende con el botón de reproducción (triángulo ►, junto al visor), dejando el objetivo retraído.
2. Cuando aparezca CHDK, pulsa brevemente reproducción otra vez para entrar en ALT.
3. Pulsa FUNC/SET, en el centro de las cuatro flechas traseras. En **Load Script from File...** selecciona `SX60ULT.LUA` y confirma con FUNC/SET.
4. Autostart = Off y Restart Lua on error desmarcado. Presiona MENU para regresar al ALT.
5. Verifica que el título sea SX60 Ultra v0.1. Presiona el disparador a fondo **una vez**; esto inicia la interfaz, no toma una fotografía.
6. Usa las flechas de arriba, abajo, izquierda y derecha para mover el recuadro azul. FUNC/SET abre; MENU vuelve o sale del menú inicial. Selecciona **Estado** para ver las lecturas. En reproducción, las lecturas de zoom y disponibilidad pueden no representar la captura.
7. Selecciona **Ayuda**, luego vuelve con MENU. Abre el temporizador o intervalo y modifica los números con las flechas, pero **no ejecutes la confirmación de captura**. MENU vuelve.
8. Desde inicio, MENU cierra Ultra. Si necesitas terminar el script, el disparador a fondo es la salida de script habitual de CHDK. No extraigas la SD si se está escribiendo.

Si el dibujo tiene texto recortado, parpadea, no responde a las flechas o muestra error, toma una foto/video de pantalla y apaga normalmente. No realices la prueba de captura todavía. El script tiene salida por inactividad de tres minutos en los menús. La consola indica el cierre.

## C. Segunda prueba: captura (solo tras validar la interfaz)

1. Sal de Ultra, luego de ALT con pulsación breve de reproducción. Apaga y enciende con ON/OFF en modo fotografía; coloca el dial superior en **P**. Retira la tapa del objetivo y apunta a una escena bien iluminada (no al sol). En los controles Canon, elige disparo individual (no ráfaga ni temporizador Canon) y flash apagado; no grabes vídeo.
2. En fotografía, pulsa reproducción brevemente para entrar en ALT. Si el título SX60 Ultra v0.1 ya está seleccionado, inicia con disparador a fondo una vez. Si no, repite B3–B5.
3. Selecciona **Disparo**, entra con FUNC/SET. Flechas izquierda/derecha cambian el retraso (2, 5, 10, 15 o 30 s); el valor inicial es 5 s.
4. FUNC/SET abre la pantalla de confirmación. Lee el plan y pulsa FUNC/SET una segunda vez para iniciar; MENU regresa sin captura. MENU cancela durante la cuenta atrás, antes del disparo.
5. La cámara debe tomar una sola fotografía con los ajustes Canon vigentes. El resultado muestra el número de llamadas de captura confirmadas por CHDK. Revisa que se haya guardado realmente una fotografía. No desconectes la SD mientras se escribe.
6. Si la prueba individual es correcta, abre **Intervalo**. Arriba/abajo eligen cantidad o pausa; izquierda/derecha cambian su valor. Para el primer ensayo usa 2 fotos y 10 s de pausa. Confirma dos veces. Primera captura tras 3 s; las siguientes esperan la pausa configurada **después** de que CHDK complete el disparo anterior. No es una cadencia absoluta ni un vídeo timelapse generado en la cámara.
7. MENU cancela durante una espera. Si una exposición ya comenzó, deja terminar esa fotografía; una operación de CHDK en curso puede impedir que el script lea MENU inmediatamente. Ante error de captura se detiene sin reintentar ni forzar ajustes. Espera el final de escritura antes de apagar.

Las funciones de captura se bloquean fuera de P, con vídeo activo, ráfaga/temporizador, flash encendido, cámara ocupada, voltaje bajo (umbral conservador 7500 mV al iniciar, 7350 mV durante la serie), o espacio SD insuficiente (128 MiB de margen + 64 MiB por foto restante). Las series están limitadas a 2, 3, 5 o 10 fotos y pausas de 5, 10, 20, 30 o 60 s en esta primera prueba. No escribe parámetros Canon ni modifica ISO, exposición, RAW, zoom o calibraciones; las capturas sí crean fotografías en la SD.

## D. Controles nuevos y arquitectura

- Cuadrícula gráfica de 2×2: Disparo / Intervalo / Estado / Ayuda.
- Estado: modo, voltaje mV (no porcentaje estimado), temperatura de sensor, espacio disponible, estimación de fotos y paso de zoom.
- CHDK carga Ultra desde la SD. Ultra usa las APIs de gráfico, botones, espera y captura documentadas; no usa peek/poke ni llamadas nativas.
- Menú Canon original permanece intacto. En próximas etapas se estudiarán ayudas de exposición, perfiles y un módulo CHDK integrado; no se promete integración dentro de los menús propietarios Canon ni ampliación de vídeo. M-Film queda fuera.
- El script es independiente del diagnóstico. Los archivos de ROM permanecen privados y no son parte del paquete.

### Referencias

- [Referencias de Lua CHDK](https://chdk.fandom.com/wiki/Lua/Lua_Reference)
- [API de dibujo y teclas en el código CHDK](https://github.com/strobecat/chdk/blob/trunk/modules/luascript.c)
- [Modos de captura](https://github.com/strobecat/chdk/blob/trunk/include/modelist.h)
- [Máscara de modo](https://github.com/strobecat/chdk/blob/trunk/include/modes.h)
- [Mapa de teclas SX60HS](https://github.com/strobecat/chdk/blob/trunk/platform/sx60hs/kbd.c)
- [Acción de disparo](https://github.com/strobecat/chdk/blob/trunk/core/action_stack.c)

### Validación

La simulación reproduce las APIs de la cámara, elimina la biblioteca math, prohíbe ceder el control dentro de pcall, y comprueba navegación, entradas, texto dentro de los límites de pantalla, controles, cancelaciones, diferentes resoluciones, captura simulada, errores y cierre por inactividad. No prueba la cámara física, la reproducción de colores, la latencia real de los botones ni la captura del sensor. La fase B es el siguiente ensayo real.
