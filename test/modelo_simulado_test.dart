import 'package:agente_tareas/agente/agente.dart';
import 'package:agente_tareas/agente/herramientas_gastos.dart';
import 'package:agente_tareas/datos/repositorio_memoria_gastos.dart';
import 'package:agente_tareas/ia/modelo_simulado.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late RepositorioMemoriaGastos repo;
  late List<String> herramientasUsadas;
  late List<String> confirmaciones;
  late AgenteTareas agente;

  setUp(() {
    repo = RepositorioMemoriaGastos();
    herramientasUsadas = [];
    confirmaciones = [];

    agente = AgenteTareas(
      modelo: ModeloSimulado(latencia: Duration.zero),
      herramientas: herramientasDeGastos(repo),
      confirmar: (accion) async {
        confirmaciones.add(accion.descripcion);
        return true;
      },
      alEvento: (evento) {
        if (evento is EventoHerramienta) {
          herramientasUsadas.add(evento.nombre);
        }
      },
    );
  });

  test('registra un gasto con los tres datos y pide confirmación', () async {
    await agente.enviar('Registra gasto: almuerzo, 5.50, alimentacion');

    expect(herramientasUsadas, ['agregar_gasto']);
    expect(confirmaciones, hasLength(1));

    final gastos = await repo.todos();
    expect(gastos, hasLength(1));
    expect(gastos.first.descripcion, 'almuerzo');
    expect(gastos.first.monto, 5.50);
    expect(gastos.first.categoria, 'alimentacion');
  });

  test('un saludo no ejecuta herramientas', () async {
    final respuesta = await agente.enviar('Hola');

    expect(herramientasUsadas, isEmpty);
    expect(await repo.todos(), isEmpty);
    expect(respuesta, contains('Hola'));
  });

  test('una solicitud sin los datos completos no registra gastos', () async {
    final respuesta = await agente.enviar('Quiero registrar un gasto');

    expect(herramientasUsadas, isEmpty);
    expect(confirmaciones, isEmpty);
    expect(await repo.todos(), isEmpty);
    expect(respuesta, contains('categorías disponibles'));
  });

  test('una solicitud ajena al registro no ejecuta herramientas', () async {
    await agente.enviar('Explícame qué es una base de datos');

    expect(herramientasUsadas, isEmpty);
    expect(confirmaciones, isEmpty);
    expect(await repo.todos(), isEmpty);
  });
}
