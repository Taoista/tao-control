# TAO Control · Mando de YouTube
El iPhone 11 funciona como mando de un reproductor de YouTube dedicado en el Mac. El mando y el receptor son aplicaciones SwiftUI nativas. Para esta prueba, Xcode transporta los mensajes por el enlace emparejado del iPhone. En simulador se usa el contenedor de la misma app.

## TC-01 · Panel horizontal
En horizontal se muestran título, avance, tiempo y controles táctiles sobre un panel oscuro con acentos turquesa y ámbar. La app iOS declara ambas orientaciones horizontales.

## TC-02 · Reproducción en el Mac
Desde el Mac el usuario puede cargar una URL de vídeo de YouTube, reproducir, pausar, avanzar y retroceder diez segundos. El panel refleja el estado que devuelve el reproductor. Ante desconexión, bloqueo de reproducción o vídeo incompatible, muestra el estado o error observado. El receptor del Mac solo admite comandos de reproducción predefinidos.

## Validación
Comprobar la interfaz en ambas orientaciones, el intercambio mando–receptor y la reproducción y pausa de un vídeo real en el Mac desde el iPhone. Registrar por separado las pruebas automáticas y la verificación física.

## TC-03 · Detectar YouTube abierto en el Mac
Detectar vídeos en Chrome y Safari, priorizar el que se reproduce y conservar la selección al pausar. Ofrecer abrir YouTube si falta una pestaña y orientar cuando el navegador requiere permiso.

## TC-04 · Rueda de volumen general del Mac
Mostrar el nivel real de la salida de audio del Mac y ajustar su volumen desde una rueda SwiftUI, independientemente de YouTube. Mostrar si la salida carece de volumen ajustable.

## TC-05 · Botonera, volumen directo y pantalla activa
Cuatro teclas de YouTube en una cuadrícula horizontal; fader vertical a la derecha. El nivel responde durante el arrastre y el Mac aplica el último valor por un canal separado del reproductor. La pantalla permanece activa mientras el mando está en primer plano y recupera el comportamiento normal al salir.

## TC-06 · Teclas de aplicaciones
Seis teclas cuadradas para YouTube, silencio de la salida del Mac, Discord, Claude, Codex y Notion. Los lanzadores muestran su marca y abren o activan la aplicación correspondiente. Silenciar conserva el nivel del fader. Los controles de reproducción y el fader derecho siguen accesibles.

## TC-07 · Calendario, botonera y reloj
Abrir en la página central. Deslizar al calendario mensual navegable o al reloj local en vivo.

## TC-08 · Botonera 3 × 4
Mostrar 12 teclas cuadradas en tres filas y cuatro columnas, con fader derecho. Retirar título, progreso y mandos de reproducción.

## TC-09 · Administrador de escritorio
Editar en macOS el nombre, aplicación y orden de las teclas, guardar el diseño y sincronizarlo con el iPhone emparejado.

## TC-10 · Teclas independientes, quinta columna y reloj analógico
Aceptar pulsaciones consecutivas y entregarlas en orden con confirmación individual. Ampliar la botonera y el editor a tres filas de cinco, conservando las asignaciones anteriores. Mostrar la hora local con esfera, índices y tres agujas.

## TC-11 · Editor visual, plantillas y reloj del Mac
Reordenar teclas por arrastre o alfabéticamente. Seleccionar aplicaciones instaladas por nombre e icono. Guardar y sincronizar las plantillas Verde, Morado, Oscuro y Blanco. Usar hora y zona del Mac con formato español. Retirar la franja inferior del paginador, llevar el volumen al extremo derecho y comprobar una matriz de 3 × 6 con teclas táctiles de al menos 44 puntos.

## TC-12 · Quitar una aplicación de la botonera
El editor permite vaciar la tecla seleccionada, guardar incluso las 18 posiciones vacías y reasignarlas posteriormente. El iPhone conserva el espacio y no ejecuta acciones al tocarlo.

## TC-13 · Iconos sin la flecha de acceso directo
El selector, el editor y la botonera muestran el icono de la aplicación original para enlaces simbólicos y alias de Finder. Mantener nombre, posición y acción de las teclas existentes y renovar las imágenes guardadas.

## TC-14 · Diseños y colores del reloj
Conservar el reloj clásico y añadir Puntos, Segmentos, Fichas, Anillos, Tipográfico y Binario. Permitir seleccionar diseño y color desde el reloj y recordar las preferencias. Todas las vistas usan la misma hora del Mac y la fecha en español.

## TC-15 · Identidad del administrador, reloj y primera conexión
Usar el logo de TAO Control en macOS. Mostrar el reloj integrado en el fondo de la plantilla; el administrador guarda y sincroniza diseño y color. Incorporar un asistente de selección, prueba y vinculación de iPhone físico accesible en la primera apertura y desde el editor.
