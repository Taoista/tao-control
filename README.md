# TAO Control

Mando horizontal para controlar aplicaciones y volumen del ordenador. El administrador macOS configura las 18 teclas, sus iconos, el tema y el reloj del dispositivo.

| Carpeta | Proyecto | Cómo abrirlo |
| --- | --- | --- |
| iphone/ | Mando SwiftUI y pruebas de interfaz | TaoControl.xcodeproj, esquema TaoControl |
| android/ | Mando nativo Kotlin | Abrir android/ en Android Studio |
| macos/ | Administrador SwiftUI, conexión USB e instalador | TaoControl.xcodeproj, esquema TaoHost |
| windows/ | Espacio reservado para el administrador Windows | Pendiente de implementación |
| Shared/ | Modelos Swift que comparten iPhone y Mac | Incluidos en ambos targets de Xcode |
| specs/ | Especificaciones y criterios de aceptación | Una carpeta por cambio funcional |

El proyecto Xcode de la raíz agrupa los dos targets Apple. Para regenerarlo después de cambiar las rutas, ejecuta `xcodegen generate` desde la raíz.

## Instalar y vincular Android

1. En Android Studio instala el SDK 36 y Android SDK Platform-Tools. En el teléfono (Android 8 o posterior), activa las opciones de desarrollador y la depuración por USB.
2. Abre android/ en Android Studio, selecciona el dispositivo y pulsa Run. Desde una terminal con el JDK y el SDK configurados también puedes ejecutar `cd android && ./gradlew installDebug`. El APK queda en app/build/outputs/apk/debug/.
3. Acepta la autorización USB del Mac en Android. Abre el administrador macOS de esta versión, elige **Configurar dispositivo…**, selecciona tu Android y pulsa **Probar y sincronizar**. El asistente también reconoce emuladores iniciados.
4. El mando abre la botonera. Desliza a la derecha para el calendario o a la izquierda para el reloj. Puedes modificar las teclas o el reloj desde el administrador.

Esta versión intercambia archivos privados con el APK de depuración mediante ADB. El administrador busca adb en ANDROID_HOME, ANDROID_SDK_ROOT, ~/Library/Android/sdk y las ubicaciones habituales de Homebrew. La conexión requiere un dispositivo autorizado. Un APK de producción para distribución pública requerirá otro transporte.

## Desarrollo guiado por especificaciones

Mantén un solo repositorio mientras los mandos y los administradores compartan el protocolo. Antes de implementar una función, registra en specs/ el comportamiento esperado, las plataformas afectadas, los cambios de contrato y cómo verificarla. En el mismo cambio de Git incluye la implementación y la evidencia de las pruebas. Cada plataforma puede generar sus propios instaladores y tener su propia versión.

La especificación [002](specs/002-android/spec.md) cubre Android y la reorganización. La [001](specs/001-youtube/spec.md) conserva el historial de evolución del mando Apple.
