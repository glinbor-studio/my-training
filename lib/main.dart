import 'dart:async';
import 'dart:convert';

// material.dart está deprecado en Flutter 3.50 a favor de material_ui;
// la migración queda fuera de esta PR, pero sin este ignore
// `flutter analyze` (CI) falla.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'rest_notifications.dart';
import 'rest_timer.dart';
import 'routine.dart';

void main() => runApp(const MyTrainingApp());

class MyTrainingApp extends StatelessWidget {
  const MyTrainingApp({super.key, this.home});

  /// Pantalla inicial alternativa; solo para las capturas de
  /// `test/screenshots/`, que necesitan una fecha fija.
  final Widget? home;
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'My Training',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true).copyWith(
          colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF4FC3F7), brightness: Brightness.dark),
        ),
        home: home ?? const HomeScreen(),
      );
}

/// Registro por serie: clave "yyyy-MM-dd|ejercicio|serie" ->
/// {"weight": "62.5", "reps": "8", "done": true}
class Store {
  Store(this._prefs);
  final SharedPreferences _prefs;
  static const _key = 'set_logs_v1';
  Map<String, dynamic> get _all =>
      jsonDecode(_prefs.getString(_key) ?? '{}') as Map<String, dynamic>;

  Map<String, dynamic>? get(String k) =>
      (_all[k] as Map?)?.cast<String, dynamic>();

  Future<void> put(String k, Map<String, dynamic> v) async {
    final all = _all..[k] = v;
    await _prefs.setString(_key, jsonEncode(all));
  }

  /// Historial de un ejercicio: fechas con series registradas, recientes primero.
  List<String> historyDates(String exercise) {
    final dates = <String>{};
    for (final k in _all.keys) {
      final parts = k.split('|');
      if (parts.length == 3 && parts[1] == exercise) dates.add(parts[0]);
    }
    return dates.toList()..sort((a, b) => b.compareTo(a));
  }
}

String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialDate});

  /// Día con el que abrir en vez de hoy; solo para las capturas de
  /// `test/screenshots/` (antes/después determinista).
  final DateTime? initialDate;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late DateTime _date = widget.initialDate ?? DateTime.now();
  Store? _store;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _store = Store(p));
    });
  }

  @override
  Widget build(BuildContext context) {
    final day = dayFor(_date);
    return Scaffold(
      appBar: AppBar(title: const Text('My Training')),
      body: _store == null
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              _WeekStrip(
                  selected: _date,
                  onPick: (d) => setState(() => _date = d)),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(day.title,
                        style: Theme.of(context).textTheme.titleLarge)),
              ),
              Expanded(
                child: day.isRest
                    ? const Center(
                        child: Text('Descanso total de pesas.\n'
                            'Mantén 8.000–10.000 pasos.'))
                    : ListView.builder(
                        itemCount: day.exercises.length,
                        itemBuilder: (_, i) => ExerciseCard(
                            exercise: day.exercises[i],
                            date: _date,
                            store: _store!),
                      ),
              ),
            ]),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.selected, required this.onPick});
  final DateTime selected;
  final ValueChanged<DateTime> onPick;
  static const _labels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final monday =
        selected.subtract(Duration(days: selected.weekday - 1));
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () =>
                onPick(selected.subtract(const Duration(days: 7)))),
        for (var i = 0; i < 7; i++)
          ChoiceChip(
            label: Text(_labels[i]),
            selected: monday.add(Duration(days: i)).day == selected.day &&
                monday.add(Duration(days: i)).month == selected.month,
            onSelected: (_) => onPick(monday.add(Duration(days: i))),
          ),
        IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () => onPick(selected.add(const Duration(days: 7)))),
      ],
    );
  }
}

class ExerciseCard extends StatefulWidget {
  const ExerciseCard(
      {super.key,
      required this.exercise,
      required this.date,
      required this.store});
  final Exercise exercise;
  final DateTime date;
  final Store store;
  @override
  State<ExerciseCard> createState() => _ExerciseCardState();
}

class _ExerciseCardState extends State<ExerciseCard> {
  String _k(int set) =>
      '${dateKey(widget.date)}|${widget.exercise.name}|$set';

  @override
  Widget build(BuildContext context) {
    final ex = widget.exercise;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(ex.name,
                    style: Theme.of(context).textTheme.titleMedium)),
            Text('${ex.sets} × ${ex.reps}'),
            IconButton(
              icon: const Icon(Icons.history),
              tooltip: 'Historial',
              onPressed: () => _showHistory(context),
            ),
            if (ex.restSeconds > 0)
              IconButton(
                icon: const Icon(Icons.timer_outlined),
                tooltip: 'Descanso ${ex.restSeconds}s',
                onPressed: () => showRestTimer(context, ex.restSeconds,
                    exerciseName: ex.name),
              ),
          ]),
          for (var s = 1; s <= ex.sets; s++) _setRow(s),
        ]),
      ),
    );
  }

  Widget _setRow(int set) {
    final log = widget.store.get(_k(set)) ?? {};
    return Row(children: [
      SizedBox(width: 56, child: Text('Serie $set')),
      Expanded(
          child: _Field(
              label: widget.exercise.cardio ? 'Minutos' : 'Peso kg',
              initial: '${log['weight'] ?? ''}',
              onChanged: (v) => _save(set, 'weight', v))),
      const SizedBox(width: 8),
      Expanded(
          child: _Field(
              label: 'Reps',
              initial: '${log['reps'] ?? ''}',
              onChanged: (v) => _save(set, 'reps', v))),
      Checkbox(
        value: log['done'] == true,
        onChanged: (v) {
          _save(set, 'done', v ?? false);
          setState(() {});
          if (v == true && widget.exercise.restSeconds > 0) {
            showRestTimer(context, widget.exercise.restSeconds,
                exerciseName: widget.exercise.name);
          }
        },
      ),
    ]);
  }

  void _save(int set, String field, Object value) {
    final log = widget.store.get(_k(set)) ?? {};
    log[field] = value;
    widget.store.put(_k(set), log);
  }

  void _showHistory(BuildContext context) {
    final ex = widget.exercise;
    final dates = widget.store.historyDates(ex.name);
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: [
          Text('Historial · ${ex.name}',
              style: Theme.of(context).textTheme.titleMedium),
          if (dates.isEmpty) const Text('Sin registros todavía.'),
          for (final d in dates.take(10))
            ListTile(
              title: Text(d),
              subtitle: Text([
                for (var s = 1; s <= ex.sets; s++)
                  if (widget.store.get('$d|${ex.name}|$s') != null)
                    'S$s: ${widget.store.get('$d|${ex.name}|$s')!['weight'] ?? '-'} kg × '
                        '${widget.store.get('$d|${ex.name}|$s')!['reps'] ?? '-'}',
              ].join(' · ')),
            ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field(
      {required this.label, required this.initial, required this.onChanged});
  final String label;
  final String initial;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => TextFormField(
        initialValue: initial,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label, isDense: true),
        onChanged: onChanged,
      );
}

void showRestTimer(BuildContext context, int seconds,
    {String? exerciseName}) {
  showModalBottomSheet<void>(
    context: context,
    isDismissible: true,
    builder: (_) => _RestTimer(seconds: seconds, exerciseName: exerciseName),
  );
}

class _RestTimer extends StatefulWidget {
  const _RestTimer({required this.seconds, this.exerciseName});
  final int seconds;
  final String? exerciseName;
  @override
  State<_RestTimer> createState() => _RestTimerState();
}

class _RestTimerState extends State<_RestTimer> {
  late final RestCountdown _countdown = RestCountdown.starting(
      Duration(seconds: widget.seconds), DateTime.now());
  Timer? _timer;
  bool _notificationsDenied = false;

  @override
  void initState() {
    super.initState();
    _scheduleNotification();
    // El restante se recalcula desde la hora de fin en cada tick, así que
    // sigue siendo correcto aunque la app haya estado en segundo plano.
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      setState(() {});
      if (_countdown.isFinishedAt(DateTime.now())) _timer?.cancel();
    });
  }

  /// Programa el aviso de fin de descanso para que suene aunque el móvil
  /// esté bloqueado o en otra app. Pedir el permiso aquí, al empezar el
  /// descanso, es el momento en el que el aviso tiene sentido.
  Future<void> _scheduleNotification() async {
    final granted = await RestNotifications.instance.requestPermission();
    if (mounted && !granted) setState(() => _notificationsDenied = true);
    await RestNotifications.instance
        .scheduleRestEnd(_countdown.endsAt, exerciseName: widget.exerciseName);
  }

  @override
  void dispose() {
    _timer?.cancel();
    // Cerrar el temporizador antes de tiempo anula el aviso; si ya terminó,
    // también retira la notificación mostrada.
    unawaited(RestNotifications.instance.cancelRestEnd());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final left = _countdown.secondsLeftAt(now);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(left > 0 ? 'Descanso' : '¡A por la siguiente serie!',
            style: theme.textTheme.titleLarge),
        Text(formatRestTime(left), style: theme.textTheme.displayLarge),
        LinearProgressIndicator(value: _countdown.progressAt(now)),
        if (_notificationsDenied) ...[
          const SizedBox(height: 12),
          Text(
            'Sin permiso de notificaciones no podré avisarte si bloqueas '
            'el móvil o cambias de app.',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 12),
        FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar')),
      ]),
    );
  }
}
