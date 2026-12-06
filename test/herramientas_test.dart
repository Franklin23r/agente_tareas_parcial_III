import 'package:agente_tareas/agente/herramienta.dart';
import 'package:agente_tareas/agente/herramientas_gastos.dart';
import 'package:agente_tareas/datos/repositorio_memoria_gastos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late RepositorioMemoriaGastos repo;
  late Map<String, HerramientaAgente> herramientas;

  setUp(() {
    repo = RepositorioMemoriaGastos();
    herramientas = {
      for (final h in herramientasDeGastos(repo)) h.nombre: h,
    };
  });

  test('el catálogo contiene únicamente agregar_gasto', () {
    expect(herramientas.keys, ['agregar_gasto']);
    expect(
      RegExp(r'^[a-z0-9_]+$').hasMatch(herramientas.keys.single),
      isTrue,
    );
  });

  test('acepta un gasto válido sin guardarlo todavía', () async {
    final accion = await herramientas['agregar_gasto']!.preparar({
      'descripcion': 'Almuerzo',
      'monto': 5.50,
      'categoria': 'alimentacion',
    });

    expect(accion, isA<AccionModificacion>());
    expect(await repo.todos(), isEmpty);

    final resultado = await (accion as AccionModificacion).ejecutar();

    expect(resultado, contains('registrado correctamente'));
    expect(await repo.todos(), hasLength(1));
  });

  test('rechaza una descripción vacía', () async {
    final accion = await herramientas['agregar_gasto']!.preparar({
      'descripcion': '   ',
      'monto': 5.0,
      'categoria': 'alimentacion',
    });

    expect(accion, isA<AccionInvalida>());
  });

  test('rechaza una descripción de más de 120 caracteres', () async {
    final accion = await herramientas['agregar_gasto']!.preparar({
      'descripcion': 'a' * 121,
      'monto': 5.0,
      'categoria': 'alimentacion',
    });

    expect(accion, isA<AccionInvalida>());
  });

  test('rechaza montos iguales o menores que cero', () async {
    for (final monto in [0, -5, 0.0, -2.5]) {
      final accion = await herramientas['agregar_gasto']!.preparar({
        'descripcion': 'Almuerzo',
        'monto': monto,
        'categoria': 'alimentacion',
      });

      expect(accion, isA<AccionInvalida>());
    }
  });

  test('rechaza un monto que no sea numérico', () async {
    final accion = await herramientas['agregar_gasto']!.preparar({
      'descripcion': 'Almuerzo',
      'monto': 'cinco',
      'categoria': 'alimentacion',
    });

    expect(accion, isA<AccionInvalida>());
  });

  test('rechaza una categoría no permitida', () async {
    final accion = await herramientas['agregar_gasto']!.preparar({
      'descripcion': 'Almuerzo',
      'monto': 5.0,
      'categoria': 'diversion',
    });

    expect(accion, isA<AccionInvalida>());
  });

  test('acepta todas las categorías permitidas', () async {
    for (final categoria in AgregarGasto.categorias) {
      final accion = await herramientas['agregar_gasto']!.preparar({
        'descripcion': 'Gasto de prueba',
        'monto': 1.0,
        'categoria': categoria,
      });

      expect(accion, isA<AccionModificacion>());
    }

    expect(await repo.todos(), isEmpty);
  });

  test('normaliza espacios y mayúsculas de la categoría', () async {
    final accion = await herramientas['agregar_gasto']!.preparar({
      'descripcion': '  Almuerzo  ',
      'monto': 5.0,
      'categoria': ' ALIMENTACION ',
    });

    expect(accion, isA<AccionModificacion>());

    await (accion as AccionModificacion).ejecutar();

    final gastos = await repo.todos();
    expect(gastos.single.descripcion, 'Almuerzo');
    expect(gastos.single.categoria, 'alimentacion');
  });
}
