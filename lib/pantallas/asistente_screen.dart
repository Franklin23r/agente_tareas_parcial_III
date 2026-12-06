
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estado/providers.dart';

/// Chat con el asistente para registrar gastos.
class AsistenteScreen extends ConsumerStatefulWidget {
  const AsistenteScreen({super.key});

  @override
  ConsumerState<AsistenteScreen> createState() => _AsistenteScreenState();
}

class _AsistenteScreenState extends ConsumerState<AsistenteScreen> {
  final _texto = TextEditingController();
  final _scroll = ScrollController();

  static const _sugerencias = [
    'Registra gasto: almuerzo, 5.50, alimentacion',
    'Registra gasto: autobús, 1.00, transporte',
    'Registra gasto: cuaderno, 3.75, estudio',
    '¿Qué categorías puedo utilizar?',
    'Hola, ¿qué puedes hacer?',
    'Registra gasto: consulta médica, -5, salud',
  ];

  @override
  void dispose() {
    _texto.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _enviar([String? texto]) {
    final mensaje = texto ?? _texto.text;
    if (mensaje.trim().isEmpty) return;
    _texto.clear();
    unawaited(ref.read(asistenteProvider.notifier).enviar(mensaje));
  }

  void _bajarAlFinal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        unawaited(_scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        ));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(asistenteProvider);
    final modo = ref.watch(modoAgenteProvider);
    final notifier = ref.read(asistenteProvider.notifier);
    final ocupado = estado.fase is! Inactivo;

    ref.listen(asistenteProvider, (_, _) => _bajarAlFinal());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asistente de gastos'),
        actions: [
          IconButton(
            tooltip: 'Nueva conversación',
            icon: const Icon(Icons.refresh),
            onPressed: ocupado ? null : notifier.nuevaConversacion,
          ),
        ],
      ),
      body: Column(
        children: [
          _AvisoPrivacidad(modo: modo),
          Expanded(
            child: estado.mensajes.isEmpty
                ? _Sugerencias(
                    sugerencias: _sugerencias,
                    alElegir: ocupado ? null : _enviar,
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(12),
                    itemCount: estado.mensajes.length,
                    itemBuilder: (context, i) =>
                        _Burbuja(mensaje: estado.mensajes[i]),
                  ),
          ),
          switch (estado.fase) {
            Inactivo() => const SizedBox.shrink(),
            Pensando() => const _LineaEstado(
                icono: Icons.psychology,
                texto: 'Pensando…',
              ),
            EjecutandoHerramienta(:final nombre) => _LineaEstado(
                icono: Icons.build,
                texto: 'Usando $nombre…',
              ),
            EsperandoConfirmacion(:final accion) => _TarjetaConfirmacion(
                descripcion: accion.descripcion,
                irreversible: accion.irreversible,
                alResponder: notifier.responderConfirmacion,
              ),
          },
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _texto,
                      enabled: !ocupado,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _enviar(),
                      decoration: const InputDecoration(
                        hintText: 'Escribe el gasto que deseas registrar…',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Enviar',
                    onPressed: ocupado ? null : _enviar,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvisoPrivacidad extends StatelessWidget {
  const _AvisoPrivacidad({required this.modo});
  final String modo;

  @override
  Widget build(BuildContext context) {
    final esGemini = modo == 'gemini';

    return Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.secondaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Text(
        esGemini
            ? 'Gemini: tus mensajes y datos de gastos se envían a Google para responder. '
                'Nada se registra sin tu aprobación.'
            : 'Modo simulado: reglas fijas, sin IA ni internet. '
                'Nada se registra sin tu aprobación.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}

class _Sugerencias extends StatelessWidget {
  const _Sugerencias({
    required this.sugerencias,
    required this.alElegir,
  });

  final List<String> sugerencias;
  final void Function(String)? alElegir;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Prueba con estas instrucciones:',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in sugerencias)
                ActionChip(
                  label: Text(s),
                  onPressed: alElegir == null ? null : () => alElegir!(s),
                ),
            ],
          ),
        ],
      );
}

class _Burbuja extends StatelessWidget {
  const _Burbuja({required this.mensaje});
  final MensajeChat mensaje;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;

    final (icono, etiqueta, fondo, alineacion) = switch (mensaje.tipo) {
      TipoMensajeChat.usuario =>
        (null, null, esquema.primaryContainer, Alignment.centerRight),
      TipoMensajeChat.asistente =>
        (null, null, esquema.surfaceContainerHighest, Alignment.centerLeft),
      TipoMensajeChat.herramienta =>
        (Icons.build, 'Herramienta', esquema.surface, Alignment.centerLeft),
      TipoMensajeChat.resultado =>
        (Icons.check_circle_outline, 'Resultado', esquema.surface, Alignment.centerLeft),
      TipoMensajeChat.decision =>
        (Icons.how_to_reg, 'Tu decisión', esquema.surface, Alignment.centerLeft),
      TipoMensajeChat.error =>
        (Icons.error_outline, 'Error', esquema.errorContainer, Alignment.centerLeft),
    };

    return Align(
      alignment: alineacion,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.85,
        ),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(10),
          border: icono == null
              ? null
              : Border.all(color: esquema.outlineVariant),
        ),
        child: icono == null
            ? SelectableText(mensaje.texto)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icono, size: 18, semanticLabel: etiqueta),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      mensaje.texto,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _LineaEstado extends StatelessWidget {
  const _LineaEstado({
    required this.icono,
    required this.texto,
  });

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 10),
            Icon(icono, size: 18),
            const SizedBox(width: 6),
            Text(texto),
          ],
        ),
      );
}

class _TarjetaConfirmacion extends StatelessWidget {
  const _TarjetaConfirmacion({
    required this.descripcion,
    required this.irreversible,
    required this.alResponder,
  });

  final String descripcion;
  final bool irreversible;
  final void Function(bool aprobada) alResponder;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.all(12),
      color: irreversible
          ? esquema.errorContainer
          : esquema.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  irreversible ? Icons.warning_amber : Icons.front_hand,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'El asistente quiere registrar un gasto',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(descripcion),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => alResponder(false),
                  child: const Text('Rechazar'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => alResponder(true),
                  child: const Text('Aprobar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
