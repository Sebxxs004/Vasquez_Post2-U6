import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'security_error_handler.dart';
import 'token_interceptor.dart';

String redactSensitiveLogLine(String line) {
  final bearerRegex = RegExp(
    r'(Authorization\s*:\s*Bearer\s+)([^\s,}]+)',
    caseSensitive: false,
  );
  return line.replaceAllMapped(bearerRegex, (match) {
    final prefix = match.group(1) ?? 'Authorization: Bearer ';
    return '$prefix***REDACTED***';
  });
}

class ApiClient {
  static Dio? _instance;
  static String _pinnedCertAssetPath = 'assets/certs/server_cert.pem';
  static String _baseUrl = 'https://api.bancasegura.test';

  static void setPinnedCertificateForTesting(String assetPath) {
    _pinnedCertAssetPath = assetPath;
    _instance = null;
  }

  static void resetPinnedCertificate() {
    setPinnedCertificateForTesting('assets/certs/server_cert.pem');
  }

  static void setBaseUrlForTesting(String baseUrl) {
    _baseUrl = baseUrl;
    _instance = null;
  }

  static void resetBaseUrl() {
    setBaseUrlForTesting('https://api.bancasegura.test');
  }

  static Future<Dio> getInstance() async {
    if (_instance != null) return _instance!;

    _instance = await _crearDioSeguro();
    return _instance!;
  }

  static Future<Dio> _crearDioSeguro() async {
    // Cargar certificado desde assets del proyecto.
    final certData = await rootBundle.load(_pinnedCertAssetPath);
    final certBytes = certData.buffer.asUint8List();

    // SecurityContext sin roots del sistema: solo confiamos en nuestro certificado.
    final secCtx = SecurityContext(withTrustedRoots: false)
      ..setTrustedCertificatesBytes(certBytes);

    final httpClient = HttpClient(context: secCtx)
      ..connectionTimeout = const Duration(seconds: 10);

    final adapter = IOHttpClientAdapter(
      createHttpClient: () => httpClient,
    );

    final dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    )..httpClientAdapter = adapter;

    dio.interceptors.add(TokenInterceptor());

    dio.interceptors.add(
      InterceptorsWrapper(
        onError: (error, handler) {
          // Adjunta metadatos amigables para UI sin ocultar el error original.
          error.requestOptions.extra['userMessage'] =
              SecurityErrorHandler.interpretar(error);
          error.requestOptions.extra['isCertificateError'] =
              SecurityErrorHandler.esFalloCertificado(error);
          handler.next(error);
        },
      ),
    );

    // Logging solo en debug para inspeccionar requests/responses.
    assert(() {
      dio.interceptors.add(
        LogInterceptor(
          requestHeader: true,
          responseBody: false,
          logPrint: (obj) => debugPrint(redactSensitiveLogLine(obj.toString())),
        ),
      );
      return true;
    }());

    return dio;
  }
}

