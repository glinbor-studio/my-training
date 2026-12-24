// Renderiza las pantallas principales de la app a PNG para el comentario
// antes/después de las PR (norma de Streamore, ver CLAUDE.md).
//
// Se salta salvo que SCREENSHOTS_DIR esté definida:
//   SCREENSHOTS_DIR=build/screenshots flutter test test/screenshots
// El workflow Screenshots lo ejecuta sobre la PR y sobre la base,
// compara los PNG por hash y publica solo las pantallas que difieren.
//
// Estado fijo y determinista (misma fecha y mismos datos de ejemplo en
// el antes y el después) para que un hash distinto signifique un cambio
// visual real, no ruido. Datos inventados: nunca registros reales.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_training/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

final String? _outDir = Platform.environment['SCREENSHOTS_DIR'];
final GlobalKey _boundary = GlobalKey();

/// Semana fija de ejemplo: domingo 2026-12-20 (Push A) a sábado 26.
DateTime _day(int day) => DateTime(2026, 12, day);

/// Registros de ejemplo: series de hoy a medias e historial de la
/// semana anterior para la hoja de historial.
String _seededLogs() => jsonEncode({
      '2026-12-20|Press inclinado en multipower|1': {
        'weight': '62.5',
        'reps': '8',
        'done': true,
      },
      '2026-12-20|Press inclinado en multipower|2': {
        'weight': '62.5',
        'reps': '7',
        'done': true,
      },
      '2026-12-13|Press inclinado en multipower|1': {
        'weight': '60',
        'reps': '8',
        'done': true,
      },
      '2026-12-13|Press inclinado en multipower|2': {
        'weight': '60',
        'reps': '8',
        'done': true,
      },
      '2026-12-13|Press inclinado en multipower|3': {
        'weight': '57.5',
        'reps': '7',
        'done': true,
      },
    });

Directory _fontsDir() {
  // .../flutter/bin/cache/dart-sdk/bin/dart -> .../flutter
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 6; i++) {
    final candidate = Directory('${dir.path}/cache/artifacts/material_fonts');
    if (candidate.existsSync()) return candidate;
    dir = dir.parent;
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  return Directory('$root/bin/cache/artifacts/material_fonts');
}

/// Sin fuentes reales el render sale con la fuente de test (cajas), que
/// no se parece a la app; se cargan Roboto y MaterialIcons del SDK.
Future<void> _loadFonts(WidgetTester tester) async {
  final files = _fontsDir().listSync().whereType<File>().toList();
  File find(String name) =>
      files.firstWhere((f) => f.uri.pathSegments.last.toLowerCase() == name);

  Future<void> load(String family, List<String> names) async {
    final loader = FontLoader(family);
    for (final n in names) {
      final bytes = find(n).readAsBytesSync();
      loader.addFont(Future.syncValue(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await tester.runAsync(() async {
    await load('Roboto', [
      'roboto-regular.ttf',
      'roboto-medium.ttf',
      'roboto-bold.ttf',
      'roboto-black.ttf',
    ]);
    await load('MaterialIcons', ['materialicons-regular.otf']);
  });
}

Future<void> _pumpDay(WidgetTester tester, DateTime date) async {
  SharedPreferences.setMockInitialValues({'set_logs_v1': _seededLogs()});
  tester.view
    ..physicalSize = const Size(412, 892) * 2
    ..devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundary,
      child: MyTrainingApp(home: HomeScreen(initialDate: date)),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final boundary =
        _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_outDir/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  await _capture(tester, name);
}

void main() {
  if (_outDir == null) {
    test('capturas omitidas (SCREENSHOTS_DIR no definida)', () {},
        skip: true);
    return;
  }

  testWidgets('capturas de las pantallas principales', (tester) async {
    await _loadFonts(tester);

    // Días de entrenamiento y descanso de la semana de ejemplo.
    await _pumpDay(tester, _day(20)); // domingo: Push A
    await _shot(tester, '01-push-a');
    await _pumpDay(tester, _day(21)); // lunes: Pull A
    await _shot(tester, '02-pull-a');
    await _pumpDay(tester, _day(22)); // martes: pierna + abdomen + cardio
    await _shot(tester, '03-pierna');
    await _pumpDay(tester, _day(25)); // viernes: descanso
    await _shot(tester, '04-descanso');

    // Hojas inferiores: historial y temporizador de descanso.
    await _pumpDay(tester, _day(20));
    await tester.tap(find.byIcon(Icons.history).first);
    await _shot(tester, '05-historial');
    await tester.tapAt(const Offset(20, 20)); // fuera de la hoja: cierra
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.timer_outlined).first);
    // El temporizador corre con Timer.periodic: no hay pumpAndSettle
    // posible; se captura tras la animación de la hoja, a 2:30.
    await tester.pump(const Duration(milliseconds: 500));
    await _capture(tester, '06-temporizador');
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
  });
}
