
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dominio/gasto.dart';
import '../estado/providers.dart';

/// Lista de gastos registrados y almacenados en memoria.
class TareasScreen extends ConsumerWidget {
  const TareasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gastos = ref.watch(gastosProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis gastos'),
      ),
      body: switch (gastos) {
        AsyncData(:final value) when value.isEmpty =>
          const Center(
            child: Text('Todavía no hay gastos registrados.'),
          ),
        AsyncData(:final value) => ListView.separated(
            itemCount: value.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) => _FilaGasto(gasto: value[i]),
          ),
        AsyncError(:final error) =>
          Center(child: Text('Error: $error')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _FilaGasto extends StatelessWidget {
  const _FilaGasto({required this.gasto});

  final Gasto gasto;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        child: Text('#${gasto.id}'),
      ),
      title: Text(gasto.descripcion),
      subtitle: Text('Categoría: ${gasto.categoria}'),
      trailing: Text(
        '\$${gasto.monto.toStringAsFixed(2)}',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
