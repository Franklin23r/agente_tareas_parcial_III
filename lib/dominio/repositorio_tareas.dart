import 'tarea.dart';

/// Contrato de acceso a las tareas (patrón Repository, Semana 16).
///
/// Las herramientas del agente trabajan contra esta interfaz: no saben si
/// las tareas están en memoria, en SQLite o en Firestore.
abstract interface class RepositorioTareas {
  /// Emite la lista completa cada vez que cambia (para la pantalla).
  Stream<List<Tarea>> observar();

  /// Todas las tareas, ordenadas por fecha límite.
  Future<List<Tarea>> todas();

  Future<Tarea?> porId(int id);

  Future<Tarea> crear({
    required String titulo,
    required DateTime fechaLimite,
    String descripcion = '',
    int prioridad = 2,
  });

  Future<void> actualizar(Tarea tarea);

  Future<void> eliminar(int id);
}
