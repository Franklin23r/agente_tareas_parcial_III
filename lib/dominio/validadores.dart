import 'fechas.dart';

/// Las mismas reglas valen para el formulario y para el agente: el modelo de
/// IA no tiene más permisos que el usuario. Devuelven null si el dato es
/// válido, o el motivo del error.
abstract final class Validadores {
  static String? titulo(String titulo) {
    final t = titulo.trim();
    if (t.length < 3) return 'el título debe tener al menos 3 caracteres.';
    if (t.length > 60) return 'el título no puede superar 60 caracteres.';
    return null;
  }

  static String? fechaLimite(DateTime fecha, {required DateTime hoy}) =>
      soloFecha(fecha).isBefore(soloFecha(hoy))
          ? 'la fecha límite no puede estar en el pasado (hoy es ${formatearFecha(hoy)}).'
          : null;

  static String? descripcion(String descripcion) =>
      descripcion.length > 200 ? 'la descripción no puede superar 200 caracteres.' : null;
}
