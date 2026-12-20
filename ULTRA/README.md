# SX60 Ultra V1.0 · candidata para prueba física

El paquete se compila para PowerShot SX60 HS GM1.00H. La base es el árbol CHDK 1.6.1 de Anda2012 en cc5012cda189a364418ff5d903bb13256234efe6. La equivalencia con SVN r6355 sigue pendiente de acreditación. El directorio ULTRA contiene las modificaciones distribuidas bajo la GPL. La licencia del árbol original acompaña al paquete.

Desde la raíz del proyecto, clonar la revisión indicada en chdk-src y ejecutar sh ULTRA/build.sh en Ubuntu 22.04 con los paquetes enumerados en el flujo de Actions. El manifiesto cubre los dos archivos que se instalan, DISKBOOT.BIN y SX60/MODULES/FWCRC.FLT. El segundo verifica el firmware en el primer arranque. La cámara guarda sus preferencias en SX60. Cada prueba empieza con el manifiesto del artefacto correspondiente a ese commit.

## Prueba en cámara

En modo foto, abre Ultra con S. SET guarda como referencia el valor de luminosidad Bv de Canon. Cambia el encuadre y pulsa SET para comparar en pasos EV. Abajo borra la referencia. Izquierda y derecha cambian de página y MENU sale. Comprueba la estabilidad del texto al dejar el menú quieto y al cambiar de página. La medición depende de la actualización del exposímetro de Canon.
