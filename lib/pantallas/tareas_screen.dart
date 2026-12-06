import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dominio/fechas.dart';
import '../dominio/tarea.dart';
import '../estado/providers.dart';

/// Lista de solo lectura: muestra el efecto real de cada acción que el
/// usuario aprueba en el asistente. El id (#) es el que usa el agente.
class TareasScreen extends ConsumerWidget {
  const TareasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tareas = ref.watch(tareasProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Mis tareas')),
      body: switch (tareas) {
        AsyncData(:final value) when value.isEmpty =>
          const Center(child: Text('No hay tareas. Pídele al asistente que cree una.')),
        AsyncData(:final value) => ListView.separated(
            itemCount: value.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) => _FilaTarea(tarea: value[i]),
          ),
        AsyncError(:final error) => Center(child: Text('Error: $error')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _FilaTarea extends StatelessWidget {
  const _FilaTarea({required this.tarea});
  final Tarea tarea;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final vencida = !tarea.completada &&
        soloFecha(tarea.fechaLimite).isBefore(soloFecha(DateTime.now()));
    return ListTile(
      leading: CircleAvatar(child: Text('#${tarea.id}')),
      title: Text(
        tarea.titulo,
        style: tarea.completada ? const TextStyle(decoration: TextDecoration.lineThrough) : null,
      ),
      subtitle: Text(
        'Vence ${nombreDia(tarea.fechaLimite)} ${formatearFecha(tarea.fechaLimite)} · '
        'prioridad ${tarea.etiquetaPrioridad}${vencida ? ' · VENCIDA' : ''}',
        style: vencida ? TextStyle(color: esquema.error) : null,
      ),
      trailing: tarea.completada
          ? Icon(Icons.check_circle, color: esquema.primary, semanticLabel: 'Completada')
          : null,
    );
  }
}
