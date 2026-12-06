import 'package:agente_tareas/agente/agente.dart';
import 'package:agente_tareas/agente/herramienta.dart';
import 'package:agente_tareas/agente/herramientas_gastos.dart';
import 'package:agente_tareas/agente/mensajes.dart';
import 'package:agente_tareas/agente/modelo_agente.dart';
import 'package:agente_tareas/datos/repositorio_memoria_gastos.dart';
import 'package:flutter_test/flutter_test.dart';

class ModeloGuionado implements ModeloAgente {
  ModeloGuionado(this._guion);

  final List<MensajeModelo> _guion;
  final recibido = <List<MensajeAgente>>[];
  var _turno = 0;

  @override
  Future<MensajeModelo> responder(
    List<MensajeAgente> historial,
    List<HerramientaAgente> herramientas,
  ) async {
    recibido.add(historial);
    return _turno < _guion.length
        ? _guion[_turno++]
        : _guion.last;
  }

  String ultimoResultado() =>
      (recibido.last.last as MensajeResultados)
          .resultados.last.resultado;
}

void main() {
  late RepositorioMemoriaGastos repo;
  late List<String> confirmaciones;

  setUp(() {
    repo = RepositorioMemoriaGastos();
    confirmaciones = [];
  });

  AgenteTareas crearAgente(
    ModeloAgente modelo, {
    required bool aprobar,
    int max = 8,
  }) {
    return AgenteTareas(
      modelo: modelo,
      herramientas: herramientasDeGastos(repo),
      confirmar: (accion) async {
        confirmaciones.add(accion.descripcion);
        return aprobar;
      },
      maxIteraciones: max,
    );
  }

  const fin = MensajeModelo(texto: 'Listo.');

  const llamadaGasto = MensajeModelo(
    llamadas: [
      LlamadaHerramienta('agregar_gasto', {
        'descripcion': 'almuerzo',
        'monto': 5.50,
        'categoria': 'alimentacion',
      }),
    ],
  );

  test('registra un gasto después de recibir aprobación', () async {
    final modelo = ModeloGuionado([llamadaGasto, fin]);

    expect(
      await crearAgente(modelo, aprobar: true).enviar('Registra un gasto'),
      'Listo.',
    );

    expect(confirmaciones, hasLength(1));
    expect(confirmaciones.single, contains('almuerzo'));

    final gastos = await repo.todos();
    expect(gastos, hasLength(1));
    expect(gastos.single.descripcion, 'almuerzo');
  });

  test('una acción rechazada no modifica el repositorio', () async {
    final modelo = ModeloGuionado([llamadaGasto, fin]);

    await crearAgente(modelo, aprobar: false).enviar('Registra un gasto');

    expect(confirmaciones, hasLength(1));
    expect(await repo.todos(), isEmpty);
    expect(modelo.ultimoResultado(), contains('RECHAZÓ'));
  });

  test('argumentos inválidos no solicitan confirmación', () async {
    final modelo = ModeloGuionado([
      const MensajeModelo(
        llamadas: [
          LlamadaHerramienta('agregar_gasto', {
            'descripcion': 'almuerzo',
            'monto': -5.0,
            'categoria': 'alimentacion',
          }),
        ],
      ),
      fin,
    ]);

    await crearAgente(modelo, aprobar: true).enviar('Registra un gasto');

    expect(confirmaciones, isEmpty);
    expect(await repo.todos(), isEmpty);
    expect(modelo.ultimoResultado(), startsWith('Error:'));
  });

  test('una herramienta inexistente devuelve un error controlado', () async {
    final modelo = ModeloGuionado([
      const MensajeModelo(
        llamadas: [LlamadaHerramienta('borrar_todo', {})],
      ),
      fin,
    ]);

    expect(
      await crearAgente(modelo, aprobar: true).enviar('Borra todo'),
      'Listo.',
    );

    expect(
      modelo.ultimoResultado(),
      contains('no existe la herramienta'),
    );
    expect(await repo.todos(), isEmpty);
  });

  test('el límite de iteraciones detiene un modelo en bucle', () async {
    final enBucle = ModeloGuionado([ 
      const MensajeModelo(
        llamadas: [
          LlamadaHerramienta('agregar_gasto', {
            'descripcion': 'café',
            'monto': 2.0,
            'categoria': 'alimentacion',
          }),
        ],
      ),
    ]);

    await expectLater(
      crearAgente(enBucle, aprobar: false, max: 3)
          .enviar('Registra un gasto'),
      throwsA(isA<AgenteException>()),
    );

    expect(enBucle.recibido, hasLength(3));
    expect(await repo.todos(), isEmpty);
  });
}
