# SX60 Ultra V1.0 — Contexto y encargo para Codex

## 1. Objetivo vigente

Crear **SX60 Ultra** como distribución propia y compilada para la Canon PowerShot SX60 HS. Aprovechar la base técnica de CHDK, que ya permite ejecutar código adicional desde la tarjeta SD, y desarrollar una interfaz, navegación e identidad visual propias.

SX60 Ultra será el único producto adicional instalado en la cámara cuando termine la migración. El usuario quiere usarlo de forma habitual y no desea mantener la interfaz clásica de CHDK, dos instalaciones paralelas ni una función para alternar entre ambas. Tampoco quiere depender del lanzamiento manual de scripts o entrar manualmente en ALT para acceder a las nuevas funciones.

El firmware de fábrica de Canon se mantiene. SX60 Ultra es una distribución cargada desde SD, construida a partir del código fuente de CHDK y sus capacidades compatibles. No se pretende reescribir toda la ROM de Canon ni modificarla de forma permanente. Se respetarán las licencias y los avisos de autoría de los componentes reutilizados.

El desarrollo vigente reemplaza el plan de insertar opciones en el FUNC./SET interno de Canon. La nueva interfaz tendrá un diseño original inspirado en la claridad de navegación de las cámaras. No necesita copiar de manera exacta sus menús, recursos gráficos ni iconos.

## 2. Datos técnicos y entorno

| Dato | Información confirmada |
|---|---|
| Cámara | Canon PowerShot SX60 HS |
| Firmware Canon | GM1.00H (`100h`) |
| Plataforma CHDK | `sx60hs` |
| Procesador | DIGIC 6 |
| Identificador de plataforma | 12954 |
| Propiedades de cámara | Propset 8 |
| CHDK instalado actualmente | 1.6.1, revisión 6355 |
| Tarjeta | SD de 64 GB FAT32 con arranque automático de CHDK mediante pestaña LOCK |
| Estado de la cámara | Funciona y guarda fotografías normalmente, según la última prueba del usuario |
| Computador | Notebook con Windows 11 y lector SD |
| USB Canon | Disponible |
| Repositorio | https://github.com/javierpuertomontt/Canon-Diagnostico |
| Flujo Git | Actualizaciones en `main`, conservando el historial del proyecto existente |

Codex deberá ejecutarse como proyecto local en Windows para acceder a la tarjeta física. La letra de unidad debe identificarse al conectar la SD. No se conoce de antemano.

La ROM original y los informes físicos se manejaron en privado. Si ya existen en el notebook, no se deben subir al repositorio, enviarlos a servicios externos ni incluirlos en los paquetes.

## 3. Trabajo realizado y decisiones tomadas

- La instalación y los diagnósticos generales de CHDK funcionaron en la SX60 HS.
- La extracción completa de la ROM GM1.00H (32 MiB) finalizó y pasó cuatro comprobaciones CRC de referencia.
- El primer prototipo SX60 Ultra v0.1 fue una interfaz Lua. No constituye la distribución final.
- Se investigó el menú rápido original de Canon con las sondas N0.2, N0.3 y N0.4. Los últimos dos intentos físicos no generaron ningún registro. En N0.3 el usuario confirmó que ALT apareció y desapareció automáticamente y que podía guardar fotos normales.
- Se descarta continuar la investigación y la inserción de opciones en el panel nativo. No volver a solicitar los archivos UFN o UF4 ni nuevas extracciones de ROM para esta fase.
- GitHub Actions ya compiló una sonda experimental para SX60HS 100h a partir de una copia fija de CHDK 1.6.1. La equivalencia de esa copia con SVN r6355 no quedó acreditada. Usar ese antecedente para preparar la compilación, sin tratar la sonda previa como un binario validado en la cámara.
- El repositorio conserva código, documentos, pruebas y antecedentes anteriores por utilidad histórica. Esos scripts y paquetes no deben formar parte de la nueva instalación final.
- El proyecto m-film se deja fuera de esta fase.

## 4. Experiencia de usuario de SX60 Ultra

Diseñar una interfaz gráfica nueva, en español, con texto legible, iconos originales, estados claramente visibles y navegación optimizada para los botones físicos de la SX60 HS. La resolución lógica documentada en el port CHDK de referencia es 640 × 480. Comprobar dimensiones, fuentes, colores, opacidad y comportamiento del redibujado en la cámara.

Propuesta de organización, ajustable conforme se comprueben funciones:

- Fotografía y modos especiales.
- Calidad de imagen, formato, RAW/DNG y opciones compatibles.
- Exposición y enfoque.
- Vídeo.
- Herramientas de captura y temporizadores.
- Configuración y estado de SX60 Ultra.

El menú debe indicar si una opción requiere situar la rueda selectora en P, M, Av, Tv o vídeo, y comprobar el modo efectivo antes de habilitarla. Conservar las funciones nativas de fotografía de Canon y la navegación normal al cerrar SX60 Ultra.

El acceso a SX60 Ultra debe ser mediante un botón físico, sin iniciar un script cada vez. Evaluar primero el botón configurable de acceso directo (S/Shortcut) u otra asignación disponible en el port, con una acción de salida clara. Mantener el FUNC./SET nativo por defecto para evitar que la nueva interfaz impida acceder al menú rápido normal. La elección definitiva del botón depende de los conflictos observados en la cámara y de las preferencias del usuario.

El diseño puede reutilizar internamente el sistema gráfico, los manejadores de teclas, los módulos y las funciones de captura de CHDK. No es necesario conservar su menú clásico visible. No simular opciones de calidad, resolución, ISO, velocidad o vídeo como si estuvieran desbloqueadas. Mostrar solamente funciones soportadas o señalar claramente las experimentales.

## 5. Organización del desarrollo

1. Abrir el repositorio existente como proyecto local y leer el código, documentación y pruebas relevantes. Dar prioridad a este documento cuando existan instrucciones históricas contradictorias.
2. Identificar una fuente de CHDK compatible con SX60HS 100h, verificando procedencia, licencia, revisión y port. Mantener una revisión reproducible y documentar cualquier diferencia con el CHDK instalado.
3. Construir la nueva distribución. Priorizar la interfaz gráfica compilada y la navegación, aprovechando los componentes gráficos y de menú existentes cuando resulte conveniente. Evitar que el producto final dependa de un script Lua que genere una apariencia alternativa.
4. Preparar una vista previa de diseño y un primer paquete de prueba sin reemplazar permanentemente el firmware de Canon. Comprobar que el acceso, navegación, salida, arranque y captura normal funcionan en el hardware real.
5. Integrar progresivamente las funciones compatibles. Probar cambios reproducibles y las indicaciones de modo requerido.
6. Empaquetar SX60 Ultra con un manifiesto de los archivos necesarios y una compilación reproducible. Mantener el proyecto, las pruebas y las actualizaciones en GitHub, en `main`. Conservar la licencia GPL y los avisos aplicables del código y recursos reutilizados.

Referencias de partida de la investigación previa, sin asumir que representan exactamente r6355:

- [CHDK 1.6.1, copia Git fija usada en compilación](https://github.com/Anda2012/CHDK/tree/cc5012cda189a364418ff5d903bb13256234efe6).
- `core/gui.c`, `core/gui_menu.c`, `core/gui_draw.c`, definiciones del port `platform/sx60hs` y los manejadores de teclas de CHDK.
- [Repositorio del proyecto y sus ejecuciones de GitHub Actions](https://github.com/javierpuertomontt/Canon-Diagnostico/actions).

## 6. Analizar y simplificar la SD

La intención es dejar solamente los archivos necesarios de SX60 Ultra y los datos propios de la cámara. Evitar instalaciones duplicadas, ejemplos, recursos sin uso, scripts antiguos, archivos de pruebas, ROM de diagnóstico, binarios de desarrollo, registros y archivos temporales innecesarios. El número mínimo real de archivos dependerá de las funciones que se seleccionen y sus dependencias.

### Antes de cambiar los archivos

- Identificar la unidad real en Windows mediante su tipo/tamaño y las carpetas y archivos esperados. Confirmar que corresponde a la tarjeta SD si existen varias unidades candidatas.
- Inventariar las rutas, tamaños y tipos. Diferenciar datos de usuario o de Canon, componentes del CHDK instalado y restos de pruebas anteriores.
- Proteger las fotos, vídeos e información personal con una copia local comprobada cuando corresponda. Mantener las particiones, FAT32, datos de arranque de la SD y mecanismo LOCK. No formatear ni editar sectores de arranque para la limpieza ordinaria.
- Preparar el nuevo paquete en una carpeta del notebook antes de copiarlo a la SD. Para desarrollar no es necesario borrar inmediatamente el CHDK funcional. Una vez disponible el sustituto, instalar y comprobar la nueva compilación antes de considerar completa la migración.
- El usuario no solicita función de regreso, menú de conmutación o segunda instalación de CHDK. Una eventual copia temporal local para proteger archivos durante la instalación no formará parte de SX60 Ultra ni de su estructura final. No convertir la conservación indefinida del CHDK antiguo en un requisito del proyecto.

### Estructura y limpieza final

- Usar el nombre de arranque `DISKBOOT.BIN` cuando lo requiera el mecanismo existente del modelo. El nombre del archivo no define la marca del producto.
- Incluir solo la configuración, los módulos, recursos gráficos, idiomas y bibliotecas que realmente necesite SX60 Ultra. `CCHDK4.CFG` es el nombre de una configuración interna de CHDK, no un programa ni la interfaz. Puede mantenerse internamente por compatibilidad técnica; no renombrarlo sin adaptar y probar todas sus referencias.
- Conservar `DCIM` y las carpetas de datos correspondientes a Canon. No eliminar archivos desconocidos por el simple hecho de que no estén en el manifiesto de SX60 Ultra.
- Retirar de la tarjeta únicamente las instalaciones anteriores y restos de pruebas cuya función y falta de dependencia estén comprobadas, incluidos los scripts de diagnóstico abandonados y sus registros si existen. Los informes o archivos personales que se quieran conservar deberán quedar en el notebook.
- No copiar el código fuente, herramientas de compilación, archivos de Git, paquetes ZIP, ni documentación de desarrollo a la SD de producción cuando no sean requeridos en la cámara.
- Tras la verificación física, dejar el mínimo paquete funcional y comprobar que su inventario coincide con el manifiesto. Evitar mantener una instalación clásica de CHDK junto a SX60 Ultra.

## 7. Criterios para considerar lista una primera versión

- Paquete compilado reproducible específicamente para SX60HS 100h, con fuente identificada y validaciones automatizadas.
- Arranque mediante la SD en la cámara real, sin alterar el firmware Canon.
- Interfaz SX60 Ultra visible, en español, con identidad propia.
- Acceso mediante un botón y regreso a la vista normal de Canon sin ALT manual ni selección manual de scripts.
- Navegación vertical/horizontal y confirmación funcionales. Sin parpadeos graves, bloqueos ni cambios inesperados al usar los controles.
- Funciones anunciadas conectadas a mecanismos compatibles o explícitamente marcadas como pendientes. Fotografías normales guardadas y reproducidas correctamente.
- Inventario final documentado, con los archivos de la nueva distribución estrictamente necesarios. Sin una segunda instalación clásica de CHDK ni archivos de pruebas abandonados en la SD.
- Código y avances almacenados en el repositorio. No distribuir la ROM de Canon, fotos ni registros personales.

Las pruebas de escritorio y de compilación no acreditan por sí solas el funcionamiento físico. Informar de lo verificado y de lo que aún requiere la cámara. Si una comprobación física necesita interacción del usuario, dar pasos concretos con los botones y avanzar entretanto en el trabajo de escritorio.

## 8. Petición inicial para Codex local

> Continúa el proyecto SX60 Ultra V1.0 en mi repositorio Canon-Diagnostico usando este documento como contexto vigente. Quiero una distribución nueva y propia basada en el código de CHDK, con nueva interfaz gráfica, menús originales nuestros, navegación intuitiva en español y acceso mediante un botón físico, sin tener que ejecutar scripts o entrar manualmente en ALT.
>
> La investigación de integración en el FUNC./SET nativo y los diagnósticos N0.2–N0.4 quedan abandonados. No vuelvas a esa línea. Usa los antecedentes que ya sean útiles para el desarrollo.
>
> Trabaja localmente en mi notebook Windows 11. Detecta y analiza la SD de 64 GB de mi Canon SX60 HS GM1.00H. Comienza con el inventario y protege mis fotos y datos. Prepara y compila SX60 Ultra, valida la distribución y deja, después de la prueba en la cámara, solo sus archivos necesarios junto a los datos de Canon. No quiero una instalación paralela ni una función para regresar al CHDK clásico.
>
> Lleva el desarrollo en main de mi repositorio, prueba la compilación y la interfaz, e informa los archivos imprescindibles y los que pueden retirarse. Actúa de forma autónoma dentro de lo autorizado, sin borrar archivos personales ni intervenir otra unidad. Si necesitas que pruebe algo físicamente, indícame los botones concretos y el resultado que esperas.
