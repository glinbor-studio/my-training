/// Rutina Push / Pull / Legs de Guillermo (domingo a jueves).
/// Objetivo: recomposición corporal. Notas: 0 extensiones de rodilla,
/// sin peso muerto rumano, 1 día de pierna, hombro y tríceps protegidos.
class Exercise {
  const Exercise(this.name, this.sets, this.reps, this.restSeconds,
      {this.cardio = false});
  final String name;
  final int sets;
  final String reps;
  final int restSeconds;
  final bool cardio;
}

class TrainingDay {
  const TrainingDay(this.weekday, this.title, this.exercises);
  final int weekday; // DateTime.weekday: 1 lunes ... 7 domingo
  final String title;
  final List<Exercise> exercises;
  bool get isRest => exercises.isEmpty;
}

const _pushA = [
  Exercise('Press inclinado en multipower', 3, '6–8', 150),
  Exercise('Press plano en máquina', 3, '8–10', 120),
  Exercise('Aperturas (pec deck o polea)', 3, '12–15', 90),
  Exercise('Elevaciones laterales con mancuernas', 4, '12–15', 75),
  Exercise('Press militar en máquina', 3, '8–10', 120),
  Exercise('Extensión de tríceps tras nuca (cuerda)', 3, '10–12', 75),
  Exercise('Extensión de tríceps en polea alta (V)', 3, '10–12', 60),
];
const _pull = [
  Exercise('Jalón al pecho (ancho o neutro)', 3, '8–10', 120),
  Exercise('Remo con pecho apoyado', 3, '8–10', 120),
  Exercise('Remo en polea baja (triángulo)', 3, '10–12', 90),
  Exercise('Pájaros en máquina o face pull', 3, '12–15', 75),
  Exercise('Curl de bíceps con barra Z', 4, '8–10', 90),
  Exercise('Curl martillo', 3, '10–12', 75),
];

const routine = <TrainingDay>[
  TrainingDay(DateTime.sunday, 'Push A · Pecho, hombro, tríceps', _pushA),
  TrainingDay(DateTime.monday, 'Pull A · Espalda y bíceps', _pull),
  TrainingDay(DateTime.tuesday, 'Pierna + abdomen + cardio', [
    Exercise('Sentadilla (talones elevados)', 3, '6–8', 150),
    Exercise('Prensa inclinada (pies altos)', 3, '10–12', 120),
    Exercise('Gemelo', 4, '12–15', 60),
    Exercise('Crunch abdominal en polea alta', 3, '12–15', 60),
    Exercise('Cardio cinta inclinada o bici', 1, '20–25 min', 0, cardio: true),
  ]),
  TrainingDay(DateTime.wednesday, 'Push B + cardio', [
    Exercise('Press inclinado en multipower', 3, '6–8', 150),
    Exercise('Press plano en máquina', 3, '8–10', 120),
    Exercise('Aperturas (pec deck o polea)', 3, '12–15', 90),
    Exercise('Elevaciones laterales con mancuernas', 4, '12–15', 75),
    Exercise('Extensión de tríceps tras nuca (cuerda)', 3, '10–12', 75),
    Exercise('Extensión de tríceps en polea alta (V)', 3, '10–12', 60),
    Exercise('Cardio cinta inclinada o bici', 1, '20 min', 0, cardio: true),
  ]),
  TrainingDay(DateTime.thursday, 'Pull B + abdomen', [
    ..._pull,
    Exercise('Elevación de rodillas colgado', 3, '10–15', 60),
  ]),
  TrainingDay(DateTime.friday, 'Descanso · 8.000–10.000 pasos', []),
  TrainingDay(DateTime.saturday, 'Descanso · 8.000–10.000 pasos', []),
];

TrainingDay dayFor(DateTime date) =>
    routine.firstWhere((d) => d.weekday == date.weekday);
