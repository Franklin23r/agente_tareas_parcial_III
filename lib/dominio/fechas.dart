// Utilidades de fechas sin paquetes externos.

final _fecha = RegExp(r'\b(\d{1,2})[/-](\d{1,2})[/-](\d{4})\b');

DateTime? leerFecha(String texto) {
  final m = _fecha.firstMatch(texto);
  if (m == null) return null;

  final dia = int.parse(m[1]!);
  final mes = int.parse(m[2]!);
  final anio = int.parse(m[3]!);

  final fecha = DateTime(anio, mes, dia);

  return (fecha.day == dia && fecha.month == mes) ? fecha : null;
}

String formatearFecha(DateTime fecha) {
  final dia = fecha.day.toString().padLeft(2, '0');
  final mes = fecha.month.toString().padLeft(2, '0');
  return '$dia/$mes/${fecha.year}';
}

DateTime soloFecha(DateTime f) => DateTime(f.year, f.month, f.day);

String nombreDia(DateTime f) => const [
      'lunes',
      'martes',
      'miércoles',
      'jueves',
      'viernes',
      'sábado',
      'domingo',
    ][f.weekday - 1];