# SX60 Ultra — integración nativa, fase N0.1

Objetivo: encender normalmente la Canon PowerShot SX60 HS, presionar MENU y acceder a nuevas funciones dentro de su estructura de menús original **sin ALT, sin iniciar scripts, sin sustituir la interfaz Canon**. Un dibujo superpuesto o un menú de CHDK abierto mediante interceptación no cuentan como integración nativa. El prototipo Lua v0.1 anterior se conserva como trabajo separado, pero no es la arquitectura principal.

## Resultados de la investigación estática

Se estudió localmente una extracción física de 32 MiB de GM1.00H que superó las cuatro referencias CRC32 de CHDK. La ROM Canon, su hash individual, sus registros y cualquier imagen personal NO se publican. Las direcciones son referencias técnicas de la versión, no comandos para escribir en la cámara.

La búsqueda encontró 20 identificadores relevantes, incluidos los siguientes:

| Identificador | Dirección ROM de la cadena | Rol hipotético |
|---|---:|---|
| RecMenu.c | 0xFC1E92AC | Menú de fotografía |
| RecMyMenu.c | 0xFC1EA124 | Mi menú |
| MenuContainer.c | 0xFC2ADC70 | Contenedor de menús |
| BaseMenu.c | 0xFC30F6BC | Componente base |
| MenuTab.c | 0xFC3B5D78 | Pestañas |
| MenuItemList.c | 0xFC3C88A0 | Lista de elementos |
| RecMenuItem.c | 0xFC3C9100 | Elementos del menú de fotografía |
| MyMenuRegist.c | 0xFC3C9E2C | Registro de Mi menú |
| MyMenuSort.c | 0xFC3CA6A4 | Ordenación de Mi menú |
| SetupMenu.c | 0xFC3CC594 | Menú de configuración |

Son **cadenas** y candidatos a referencias, no direcciones de funciones invocables ni prueba de un registro extensible. Se localizaron referencias Thumb ADR de 16 bits a varias cadenas, incluyendo cuatro de RecMenu y tres de RecMyMenu; pueden incluir falsos positivos si no se comprueba la desensamblación alrededor. El código de la ROM se desensambló localmente como Thumb-2 usando LLVM.

La comprobación más sólida es que la rutina de la ROM compara, en 0xFC2F55F2, el contenido de una variable RAM con el valor centinela 0x0000C23C. El literal de base se encuentra en 0xFC2F58D8, y arroja 0x0000C238; la variable concreta está a +8 (0x0000C240). Coincide con el símbolo canon_menu_active que CHDK ya usa en el port SX60HS/100h. En la misma rutina, una llamada a 0xFC2AE13E devuelve un valor que se almacena en la variable en 0xFC2F562E. Esta es una pista para estudiar el contenedor, NO un punto autorizado para invocar, interceptar ni modificar: firmas y ciclo de vida aún desconocidos.

El manual de Canon documenta que Mi menú (pestaña de estrella) admite hasta cinco elementos Canon existentes. Es el candidato inicial para estudiar el registro de un nuevo elemento; **no prueba que Canon admita elementos externos**, ni que se pueda ampliar el límite. Alternativa a investigar: agregar un elemento en el menú de fotografía con un descriptor y manejador válidos. No se alterará la tabla de fábrica ni se llamarán funciones de firmware por direcciones deducidas sin verificar.

## Herramientas incluidas

- `analyze_menu.py`: análisis de archivo estrictamente local, Python 3, sin librerías adicionales. Rechaza tamaños, versión y CRC distintos. Calcula referencias candidatas y el estado de menú leyendo instrucciones, no modifica ni transmite nada. No requiere conectar la cámara.

```powershell
python .\NATIVE\analyze_menu.py "C:\ruta\privada\ROMF003.BIN"
```

- `probe_logic.h`: lógica C independiente del hardware, registro de transiciones acotado a 96 eventos y 90 s; el archivo sólo se guarda una vez, con el menú cerrado, interfaz normal y sin captura.
- `probe_chdk.h`: adaptador que lee exclusivamente el símbolo de estado de menú ya utilizado por CHDK, sin desreferenciar su valor, sin interceptar botones, sin dibujar, sin acceder a memoria de firmware escribible y sin cambiar parámetros Canon. Solo se habilita si el usuario coloca un marcador `ULNPROBE.TXT` en la SD. Escribe un registro separado ULNnnn.LOG con tiempo, estado bruto, modo reproducción/control normal. Si no hay marcador, no actúa.
- `apply_probe.py`: prepara una copia de código fuente de CHDK; exige revisión SVN 6355, versión 1.6.1, símbolo y CRC del modelo correcto y marcadores de código esperados. No funciona sobre un DISKBOOT.BIN ni modifica ninguna cámara. Compilar solo para sx60hs / 100h. La prueba de compilación CI, si consigue el código fuente exacto, es un ensayo **sin distribuir un binario de arranque**.

Las pruebas en PC verifican la decodificación del patrón, rechazo de ROM equivocada y lógica de estados (límite, modo normal, menú cerrado, ocupación, timeout y reloj con desbordamiento). No prueban la ABI de Canon ni el comportamiento del código C en la cámara. La ROM real se analizó en privado, no se requiere incluirla en tests ni en el repositorio.

## Criterios de avance (no saltar)

1. N0.1 — analizar ROM y encontrar conocidos puntos de referencia del menú. Hecho.
2. N0.2 — compilar una base CHDK exacta y la sonda sin instrumentación de botones. Validar en hardware con SD de prueba/back-up, arranque normal (sin ALT), navegación por MENU/estrella y log de transiciones. Pendiente de verificación de compilación y prueba física. No usar un binario de 1.7 en sustitución silenciosa de 1.6.1.
3. N0.3 — identificar estructura, inicialización, enumeración, etiqueta, acción de selección y ciclo de vida de un descriptor válido en memoria. La dirección de retorno de la rutina no autoriza llamar a código sin conocer argumentos, asignación y contexto. Primero analizar y observar; luego diseñar un único elemento no destructivo, sin modificar tablas de ROM ni guardar en NVRAM.
4. N0.4 — comprobar una entrada realmente nativa seleccionable por MENU y FUNC/SET y una acción inocua. Pruebas P y reproducción, reinicio, navegación, salida y arranque sin SD de prueba; demostrar que los menús de Canon siguen funcionando. Solo entonces estudiar integración de funciones fotográficas.

No se ha creado ni instalado una entrada nativa. No se ha escrito memoria interna ni actualizado CHDK de la cámara. No realizar cambios adicionales en la cámara hasta que se disponga de una compilación revisada. M-Film sigue apartado.

## Referencias públicas

- Código CHDK: [stubs SX60HS/100h](https://github.com/strobecat/chdk/blob/trunk/platform/sx60hs/sub/100h/stubs_entry.S), [gui_osd](https://github.com/strobecat/chdk/blob/trunk/core/gui_osd.c), [core/main.c](https://github.com/strobecat/chdk/blob/trunk/core/main.c), [CRC](https://github.com/strobecat/chdk/blob/trunk/platform/sx60hs/sub/100h/firmware_crc_data.h). El mirror trunk es 1.7 y se usa únicamente como referencia; la sonda exige 1.6.1 r6355.
- [Manual Canon PowerShot SX60 HS, Mi menú, p.99](https://gdlp01.c-wss.com/gds/8/0300016698/01/PowerShot_SX60_HS_Camera_User_Guide_EN.pdf).
- [CHDK 1.6 release](https://chdk.setepontos.com/d/14634-chdk-16-release--bug-reports).
- [Build CHDK en Debian](https://www.guyrutenberg.com/2018/08/21/compiling-chdk-on-debian/).
