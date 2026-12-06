/// Una tarea del usuario. Es Dart puro: no depende de Flutter ni de Firebase.
class Tarea {
  const Tarea({
    required this.id,
    required this.titulo,
    required this.fechaLimite,
    this.descripcion = '',
    this.prioridad = 2,
    this.completada = false,
  }) : assert(prioridad >= 1 && prioridad <= 3, 'La prioridad va de 1 a 3.');

  /// Identificador numérico. El agente lo usa para completar, reprogramar o
  /// eliminar sin ambigüedad: dos tareas pueden llamarse casi igual, pero
  /// nunca tienen el mismo id.
  final int id;
  final String titulo;
  final String descripcion;
  final DateTime fechaLimite;

  /// 1 = baja, 2 = media, 3 = alta.
  final int prioridad;
  final bool completada;

  String get etiquetaPrioridad => switch (prioridad) {
        1 => 'baja',
        3 => 'alta',
        _ => 'media',
      };

  Tarea copyWith({
    String? titulo,
    String? descripcion,
    DateTime? fechaLimite,
    int? prioridad,
    bool? completada,
  }) =>
      Tarea(
        id: id,
        titulo: titulo ?? this.titulo,
        descripcion: descripcion ?? this.descripcion,
        fechaLimite: fechaLimite ?? this.fechaLimite,
        prioridad: prioridad ?? this.prioridad,
        completada: completada ?? this.completada,
      );
}
