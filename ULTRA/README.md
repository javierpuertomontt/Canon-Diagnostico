# SX60 Ultra V1.0 · candidata para prueba física

El paquete se compila para PowerShot SX60 HS GM1.00H. La base es el árbol CHDK 1.6.1 de Anda2012 en cc5012cda189a364418ff5d903bb13256234efe6. La equivalencia con SVN r6355 sigue pendiente de acreditación. El directorio ULTRA contiene las modificaciones distribuidas bajo la GPL. La licencia del árbol original acompaña al paquete.

Desde la raíz del proyecto, clonar la revisión indicada en chdk-src y ejecutar sh ULTRA/build.sh en Ubuntu 22.04 con los paquetes enumerados en el flujo de Actions. El manifiesto cubre los dos archivos que se instalan, DISKBOOT.BIN y SX60/MODULES/FWCRC.FLT. El segundo verifica el firmware en el primer arranque. La cámara guarda sus preferencias en SX60. Cada prueba empieza con el manifiesto del artefacto correspondiente a ese commit.

## Comprobación en la SX60

1. Con la cámara apagada, insertar la tarjeta preparada, poner LOCK y encender en modo foto P.
2. Pulsar y soltar S/Shortcut. Debe aparecer SX60 Ultra. Arriba y abajo seleccionan la guía de tercios y el reloj. SET cambia el valor. Izquierda y derecha cambian entre Fotografía y Estado.
3. Abrir Estado y pulsar SET. Comprobar el espacio libre y el voltaje de la batería. Salir con MENU. Repetir la apertura y salir con S.
4. Comprobar la guía y el reloj en la vista de foto, abrir y cerrar FUNC./SET de Canon y verificar que los controles siguen respondiendo. Desactivar las ayudas. Tomar una foto y reproducirla.
5. Reiniciar y verificar que se conservaron las preferencias. Registrar cualquier recorte, parpadeo o conflicto de teclas antes de retirar restos históricos de la SD.

La cuadrícula y el reloj se pintan en pantalla. Los archivos de imagen permanecen bajo el control de Canon.
