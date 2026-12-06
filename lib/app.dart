import 'package:flutter/material.dart';

import 'pantallas/asistente_screen.dart';

class AgenteTareasApp extends StatelessWidget {
  const AgenteTareasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Registro de gastos',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF2C215C),
        useMaterial3: true,
      ),
      home: const AsistenteScreen(),
    );
  }
}
