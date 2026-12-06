
import 'package:flutter_test/flutter_test.dart';

import 'package:agente_tareas/main.dart';

void main() {
  test('La configuración de la aplicación está disponible', () {
    expect(modo, 'simulado');
  });
}
