import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../network/api_client.dart';
import '../network/security_error_handler.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _testBaseUrl = 'https://api.bancasegura.test:8443';
  static const _tokenTemporal = 'eyJhbGciOiJIUzI1Ni.demo.token.largo';
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  String _estado = 'Sin prueba ejecutada';
  bool _cargando = false;

  Future<void> _probarConexionRechazada() async {
    setState(() {
      _cargando = true;
      _estado = 'Probando rechazo de certificado...';
    });

    try {
      // Fuerza el uso del certificado impostado para simular MITM.
      ApiClient.setBaseUrlForTesting(_testBaseUrl);
      ApiClient.setPinnedCertificateForTesting('assets/certs/evil_cert.pem');
      final dio = await ApiClient.getInstance();
      await _storage.write(
        key: 'access_token',
        value: _tokenTemporal,
      );
      await dio.get('/health');

      if (!mounted) return;
      setState(() {
        _estado = 'La conexion no fue rechazada (revisar entorno de prueba).';
      });
    } catch (e) {
      final mensaje = e is DioException
          ? (e.requestOptions.extra['userMessage'] as String? ??
              SecurityErrorHandler.interpretar(e))
          : SecurityErrorHandler.interpretar(e);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(mensaje),
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 4),
        ),
      );

      debugPrint('Error tipo: ${e.runtimeType}');
      if (e is DioException) {
        debugPrint('Causa: ${e.error}');
        debugPrint('Tipo causa: ${e.error.runtimeType}');
        debugPrint('Es error de certificado: '
            '${e.requestOptions.extra['isCertificateError']}');
      }

      setState(() {
        _estado = mensaje;
      });
    } finally {
      await _storage.delete(key: 'access_token');
      ApiClient.resetPinnedCertificate();
      ApiClient.resetBaseUrl();
      if (mounted) {
        setState(() {
          _cargando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Banca Segura - Paso 5')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Prueba de rechazo de certificado invalido (MITM):',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _cargando ? null : _probarConexionRechazada,
              child: const Text('Probar conexion'),
            ),
            const SizedBox(height: 16),
            Text(_estado),
          ],
        ),
      ),
    );
  }
}


