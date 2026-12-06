import 'package:flutter/material.dart';

import 'pantallas/asistente_screen.dart';
import 'pantallas/tareas_screen.dart';

class AgenteTareasApp extends StatelessWidget {
  const AgenteTareasApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Agente de tareas',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: const Color(0xFF2C215C)),
        home: const _Inicio(),
      );
}

/// Dos pestañas: la lista (efecto real) y el asistente (las decisiones).
class _Inicio extends StatefulWidget {
  const _Inicio();

  @override
  State<_Inicio> createState() => _InicioState();
}

class _InicioState extends State<_Inicio> {
  var _indice = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(
          index: _indice,
          children: const [TareasScreen(), AsistenteScreen()],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _indice,
          onDestinationSelected: (i) => setState(() => _indice = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.checklist), label: 'Tareas'),
            NavigationDestination(icon: Icon(Icons.smart_toy_outlined), label: 'Asistente'),
          ],
        ),
      );
}
