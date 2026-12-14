# Cuarenta Royal Edition 0.3.1 · Android ARM64

**Este ZIP contiene el proyecto y un generador para Windows, NO un APK compilado.** No se pudo ejecutar Godot ni Android SDK en el entorno de creación. Conserva los recursos y las reglas de V0.3; se ajustó el código de entrada, los botones y la orientación. El diseño conserva una proporción 16:9, con bandas laterales en pantallas más anchas. No se ha probado en un teléfono ni se garantiza 60 FPS.

## Exportar una vez en tu PC

1. Descomprime el ZIP. Copia la carpeta `.engine` de tu versión de PC dentro de esta carpeta si la tienes, o utiliza la ruta al ejecutable de Godot 4.4.1 Standard. Abre el proyecto `project.godot` con ese editor (no solo con JUGAR.cmd).
2. Instala OpenJDK 17 y Android SDK. Si ya tienes Android Studio, abre SDK Manager e instala Platform-Tools, Build-Tools 34.0.0, Android 34, Command-line Tools (latest), NDK 23.2.8568313 y CMake 3.10.2.4988404 según la guía de Godot 4.4. No hace falta borrar SDK 35 ni otras versiones. La exportación no usa Gradle personalizado.
3. En Godot: Editor > Manage Export Templates > Download and Install. Deben corresponder exactamente a la versión de tu editor (4.4.1.stable si utilizas el motor de la V0.3). En Editor > Editor Settings > Export > Android, configura Java SDK Path y Android SDK Path (normalmente `%LOCALAPPDATA%\Android\Sdk`). Si Godot exige una clave debug, genera una con el comando de abajo y configura su ruta en Debug Keystore. Guarda esos ajustes.
4. Cierra Godot y ejecuta `GENERAR_APK.cmd`. Si el ejecutable no se detecta, pega su ruta completa. El resultado, si la exportación es correcta, queda en `build/Cuarenta_Monte_Carlo_Android.apk`. También puedes exportar manualmente desde Project > Export > Android ARM64 > Export Project, marcado Export With Debug.
5. Transfiere el APK al teléfono. Abre el APK y, si Android lo requiere, permite instalar apps de esa fuente de confianza. No desactives Play Protect. El APK debug es para uso personal, no para Google Play. Conserva la misma clave para actualizar sin desinstalar.

### Clave debug (solo si Godot no tiene una)
En PowerShell, con keytool de JDK 17 en PATH:

```powershell
keytool -genkeypair -v -keystore "$env:USERPROFILE\.android\debug.keystore" -storepass android -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
```
Crea antes la carpeta `.android` si no existe. No sobrescribas una clave existente. Para publicar, utiliza una clave de release privada y un AAB.

## Control táctil
- Gira el teléfono horizontalmente. Toca una carta, selecciona la opción de captura y pulsa Jugar carta. No necesita teclado. El doble toque no confirma automáticamente en Android.
- Academia conserva las explicaciones, ritmo y pausa de la V0.3.
- El límite de FPS de 60/120 depende de la pantalla y dispositivo.
- Partidas y estadísticas se guardan localmente en `user://`.
- Sin permisos de red solicitados por el preset; diseñado para jugar offline.

## Si falla
Envía `android-import.log` y `android-export.log`. Verifica que las plantillas y versión del editor coinciden y que SDK y Java están configurados. No hay APK incluido en este ZIP.

Documentación oficial: https://docs.godotengine.org/es/4.4/tutorials/export/exporting_for_android.html
