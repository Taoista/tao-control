<p align="center">
  <img src="branding/TAO-Control.png" width="104" alt="Logo de TAO Control">
</p>
<h1 align="center">TAO Control</h1>
<p align="center"><strong>Tu iPhone o Android, convertido en una botonera para el Mac.</strong></p>

Abre YouTube, Discord o tu editor con un toque. Ajusta el volumen del Mac desde el lateral. Tú decides qué aplicación ocupa cada tecla y qué huecos prefieres dejar libres.

![Botonera Android en horizontal con tres filas de seis teclas y el volumen del Mac a la derecha](docs/screenshots/botonera.png)

## Tres pantallas, un solo mando

La botonera se abre en el centro y mantiene la pantalla encendida mientras la usas. Desliza a la derecha para consultar el mes o a la izquierda para ver el reloj. La hora y la zona horaria vienen del Mac.

| Calendario | Reloj |
| :---: | :---: |
| ![Calendario mensual en español con el día actual resaltado](docs/screenshots/calendario.png) | ![Reloj analógico de puntos con la fecha en español](docs/screenshots/reloj.png) |

*Capturas de la aplicación Kotlin en un Pixel emulado, sincronizado con el administrador de macOS.*

## Configura tu botonera

En el administrador del Mac puedes arrastrar las teclas para reordenarlas, elegir una aplicación por su icono o dejar una posición vacía. El mismo editor controla las cuatro plantillas de color y los siete diseños de reloj.

### Empezar desde el código

1. **En el Mac** (macOS 14 o posterior), abre `TaoControl.xcodeproj` en Xcode, selecciona el esquema `TaoHost` y ejecútalo.
2. **Instala el mando** siguiendo la fila de tu teléfono.

   | Dispositivo | Instalación |
   | --- | --- |
   | **iPhone · iOS 17+** | En el mismo proyecto de Xcode, selecciona el esquema `TaoControl`, tu equipo de firma y el iPhone como destino. Activa el modo de desarrollador, confía en el Mac y pulsa **Run**. |
   | **Android · 8+** | Abre `android/` en Android Studio. Instala el SDK 36 y Platform-Tools. Activa la depuración USB en el teléfono, autoriza el Mac y pulsa **Run**. |

3. **Vincula el teléfono.** Conéctalo por USB. En el administrador, abre **Configurar dispositivo…**, elige el teléfono y pulsa **Probar y sincronizar**.

Para instalar Android desde la terminal con el JDK y el SDK configurados:

```sh
cd android
./gradlew installDebug
```

El APK se genera en `android/app/build/outputs/apk/debug/`. Esta versión usa ADB y el APK de depuración para intercambiar el diseño y las pulsaciones. El asistente también admite emuladores Android.

## Proyectos del repositorio

| Carpeta | Contenido |
| --- | --- |
| [iphone/](iphone/) | Mando SwiftUI y pruebas de interfaz |
| [android/](android/) | Mando Kotlin y proyecto Gradle |
| [macos/](macos/) | Administrador SwiftUI, sincronización USB y empaquetado DMG |
| [windows/](windows/) | Carpeta reservada para el futuro administrador Windows |
| [Shared/](Shared/) | Modelos Swift compartidos por iPhone y Mac |
| [specs/](specs/) | Especificaciones, criterios de aceptación y resultados de verificación |

Los dos proyectos Apple comparten el proyecto Xcode de la raíz. Si cambias las rutas de sus fuentes, actualiza `project.yml` y ejecuta `xcodegen generate`.

### Desarrollo guiado por especificaciones

Antes de cambiar una función, registra el comportamiento esperado, las plataformas afectadas y cómo verificarlo. Si cambia el protocolo entre el mando y el ordenador, incluye en el mismo cambio los clientes afectados y la evidencia de prueba.

[Historia del mando Apple](specs/001-youtube/spec.md) · [Mando Android y organización por plataforma](specs/002-android/spec.md)
