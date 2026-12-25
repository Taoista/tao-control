# Mando Android y organización por plataforma

El móvil Android debe controlar el administrador del Mac mediante el mismo diseño que iPhone. macOS conserva la edición y el emparejamiento. Windows queda reservado para un administrador futuro.

## Criterios de aceptación

- Android nativo en Kotlin, horizontal y con pantalla activa mientras la actividad está visible.
- El administrador detecta dispositivos Android autorizados por ADB y permite elegir uno. Al vincularlo abre la app y envía el diseño.
- La página inicial tiene 18 posiciones (3 × 6), respeta las vacías y los iconos del administrador, y deja el volumen a la derecha. Pulsaciones independientes, sin cola global bloqueante en la interfaz.
- Deslizar muestra el calendario y el reloj en español con hora y zona del Mac. El diseño del reloj se selecciona en macOS.
- Se mantiene el contrato Swift Codable: playback.json lleva diseño y recibos, transport.json contiene peticiones con UUID, revisión y posición desde cero, y volume.json contiene el último nivel 0–100. Las fechas son segundos desde 2001-01-01 UTC.
- Los proyectos de móvil y escritorio residen en carpetas independientes. Un cambio al protocolo se revisa junto con ambos clientes en el mismo repositorio.

## Verificación realizada

El APK de depuración se instaló en el emulador Pixel_10_Pro_XL. Se usaron el descubrimiento, el emparejamiento y el bucle de intercambio reales del administrador macOS, con una botonera de prueba aislada. Dos pulsaciones consecutivas de una aplicación de prueba ausente produjeron dos recibos diferentes con el error esperado y dejaron la cola vacía. Una posición sin asignar quedó inactiva. El control de volumen envió el nivel actual y CoreAudio lo confirmó. Se verificó por accesibilidad el cambio a reloj y calendario en español con zona America/Santiago.

La app iPhone compiló para simulador después del traslado. El administrador compiló para arm64 y x86_64. El DMG pasó hdiutil verify. Queda pendiente la prueba de uso con un Android físico.
