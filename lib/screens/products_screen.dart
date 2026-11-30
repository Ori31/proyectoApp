import 'package:flutter/material.dart';

import '../config/api_config.dart';

/// Pantalla base del catálogo de productos.
/// La conexión completa a Spring Boot y el cierre de sesión se integrarán en los
/// siguientes commits del Hito 1.
class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Catálogo de Productos')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Sesión iniciada correctamente.\nAPI configurada en: ${ApiConfig.baseUrl}',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
