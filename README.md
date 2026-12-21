# My Training

App Flutter Android con mi rutina Push / Pull / Legs (domingo a jueves,
descanso viernes y sábado), pensada para recomposición corporal.

## Qué hace

- Abre en el día de hoy, con tira semanal para moverte entre días y semanas.
- Cada ejercicio va dividido por series: apuntas peso y repeticiones en
  la serie 1, la 2, la 3… y marcas cada serie como hecha.
- Al marcar una serie arranca el temporizador de descanso de ese ejercicio.
- Al terminar el descanso avisa con una notificación con sonido y vibración,
  aunque el móvil esté bloqueado o en otra app (la primera vez pide el
  permiso de notificaciones). Si cierras el temporizador antes de tiempo,
  el aviso se cancela.
- Historial por ejercicio con los pesos y repeticiones de sesiones anteriores.
- Los datos se guardan en el móvil (shared_preferences), sin cuentas ni servidor.

Notas de la rutina: 0 extensiones de rodilla, sin peso muerto rumano,
1 solo día de pierna, hombro y tríceps protegidos.

## Instalar el APK

1. En GitHub, pestaña **Actions** → workflow **Build APK** → última ejecución
   en verde → artefacto `my-training-apk` (o la release si hay una publicada).
2. Descarga el `.apk` en el móvil y ábrelo para instalarlo
   (Android pedirá permitir instalar desde esa fuente la primera vez).

## Desarrollo

```sh
flutter pub get
flutter test
flutter run
flutter build apk --release
```

La carpeta `android/` está versionada (sin binarios: `gradlew`,
`gradle-wrapper.jar` y `GeneratedPluginRegistrant.java` los regenera la
herramienta de Flutter) porque el aviso de fin de descanso necesita permisos
y receivers en el `AndroidManifest.xml` y desugaring en Gradle. El workflow
de CI solo genera `android/` si falta, así que compila tal cual lo versionado.
