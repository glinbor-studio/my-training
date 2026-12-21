# My Training

App Flutter (Android) con la rutina Push / Pull / Legs de Guillermo
(domingo a jueves, descanso viernes y sábado), registro por series,
historial por ejercicio y temporizador de descanso. Los datos se guardan
en el móvil (`shared_preferences`), sin cuentas ni servidor.

Este repo sigue las normas de trabajo de Streamore
(`glinbor-studio/streamore`). Si algo de aquí choca con una instrucción
directa de Guillermo para un caso concreto, manda lo que él diga en ese caso.

## Antes de trabajar: mostrar el resultado final

Antes de empezar un cambio, enseñarle a Guillermo el resultado final
esperado tal como lo verá él (p. ej. el comentario de la PR con las
capturas antes/después, o el botón «Descargar APK PR <nº>» de descarga
directa), para que lo valide. Una vez validado, ejecutar de una vez sin
volver a pedirle permiso para lo mismo.

## Comandos

```sh
flutter pub get
flutter analyze        # debe quedar limpio
flutter test           # todos los tests en verde
flutter run
flutter build apk --release
```

La carpeta `android/` puede no estar en el repo: se genera con
`flutter create --platforms=android --project-name my_training .`
(el workflow Build APK lo hace automáticamente antes de compilar).

## Estructura

- `lib/main.dart` — app, pantallas y widgets (inicio, tarjeta de
  ejercicio, historial, temporizador de descanso) y el almacén local.
- `lib/routine.dart` — la rutina: días, ejercicios, series y descansos.
  Notas de la rutina: 0 extensiones de rodilla, sin peso muerto rumano,
  1 solo día de pierna, hombro y tríceps protegidos.
- `test/` — tests de la rutina y, en `test/screenshots/`, el render de
  capturas de las pantallas principales (ver «Capturas en las PR»).

## Estética consistente

Todo componente nuevo sigue la estética existente de la app, sin
introducir estilos ajenos:

- Tema oscuro Material 3 con semilla `0xFF4FC3F7` (definido en
  `MyTrainingApp`); no crear paletas ni temas paralelos.
- Reutilizar los componentes ya presentes y su aspecto: tarjetas
  (`Card`) de ejercicio, selectores de día (`ChoiceChip`), campos de
  peso/repeticiones, botones y hojas inferiores (historial y
  temporizador). Colores, fondos, bordes y tipografía salen del tema,
  no de valores sueltos por widget.
- Si un componente nuevo necesita un estilo que no existe, derivarlo
  del tema y de los componentes vecinos, y enseñarlo en las capturas
  de la PR para que Guillermo lo juzgue ahí.

## Capturas en las PR (antes / después)

Cada PR publica un comentario con capturas **antes/después únicamente
de las pantallas que cambian**; si ninguna pantalla difiere de la base,
el comentario dice «Sin cambios visuales». Nada de volcar todas las
capturas ni de esconder la evidencia en artefactos de CI.

- Lo hace el workflow **Screenshots** (`.github/workflows/screenshots.yml`):
  renderiza las pantallas de la PR y de la rama base con
  `test/screenshots/`, compara los PNG por hash y publica la tabla
  Antes | Después solo con las pantallas distintas (las nuevas sin
  «antes» se marcan como nuevas).
- Las capturas se generan con `SCREENSHOTS_DIR=<dir> flutter test
  test/screenshots`; sin esa variable el test se salta, para que
  `flutter test` normal siga rápido.
- Mismo estado y mismo tamaño de pantalla en el antes y el después:
  los datos de ejemplo del test son fijos y deterministas. Si un cambio
  añade una pantalla o un estado visible que el test no captura,
  ampliar `test/screenshots/` en la misma PR.
- Lo que CI no pueda ejercitar (p. ej. comportamiento solo en el móvil)
  se dice en la PR y se nombra la prueba manual que queda.

## APK de prueba de una PR: comentario `/apk`

Para probar una PR en el móvil antes de mergear, comentar `/apk` en la
PR. El workflow **PR APK** (`.github/workflows/pr-apk.yml`):

- Solo lo puede disparar un colaborador (OWNER / MEMBER /
  COLLABORATOR) con el comentario exacto `/apk`, y solo compila PR
  abiertas cuya rama pertenezca a este repositorio: nunca código de un
  fork, para que ningún código externo se compile con permisos de
  escritura.
- Publica el APK como asset de una prerelease por PR (tag `pr-<nº>`,
  recreada en cada `/apk`) y deja un **comentario nuevo** en la PR con
  el botón «Descargar APK PR <nº>» de descarga directa al `.apk`
  (nada de artefacto ZIP de Actions). Comentario nuevo siempre, no
  editar uno anterior: el comentario editado en su sitio no se
  encuentra en la app de GitHub.
- El APK se nombra `my-training-pr<nº>-<rama>.apk` y la app instalada
  se ve como «My Training PR<nº>», para saber qué se está probando.
- Hoy no hay keystore propio: el APK va firmado con la clave debug que
  genera CI, así que puede pedir desinstalar la versión anterior antes
  de instalar (y eso borra los datos guardados). Si Guillermo quiere
  instalar encima conservando datos, habrá que crear un keystore de
  release y guardarlo como secreto de Actions, como en Streamore.

## Releases: solo cuando Guillermo las pida

No publicar releases por iniciativa propia: solo cuando Guillermo lo
pida expresamente. Mergear PRs no implica release, y las prereleases
`pr-<nº>` del `/apk` son solo APK de prueba, no releases de la app.

## Flujo de trabajo

- Trabajar en rama (`feat/`, `fix/`, `chore/`, `docs/`, `ci/`, `perf/`),
  nunca directamente en `main`. Una preocupación por PR; si hay
  dependencias, decir el orden de mergeo (infraestructura de CI y
  capturas antes que la funcionalidad que la necesita).
- No mergear ninguna PR sin el visto bueno de Guillermo para esa PR,
  salvo que en ese caso autorice expresamente mergear tras verificar.
  Antes de pedir el mergeo: qué se ha hecho, qué prueba CI, qué
  enseñan las capturas y qué queda por probar a mano.
- Formatear solo los archivos tocados; mensajes de commit
  convencionales (`fix(...)`, `feat(...)`, `ci(...)`).
- Textos de cara al usuario en español, como el resto de la app.

## Nunca commitear

- Datos personales, registros de entrenamiento reales, keystores ni
  credenciales. En tests y capturas, solo datos de ejemplo inventados.
