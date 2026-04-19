import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:banca_segura/network/security_error_handler.dart';

void main() {
  group('SecurityErrorHandler.interpretar', () {
    test('devuelve mensaje de certificado para HandshakeException', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '/login'),
        error: HandshakeException('bad cert'),
      );

      final mensaje = SecurityErrorHandler.interpretar(error);

      expect(mensaje, contains('certificado del servidor no es confiable'));
      expect(SecurityErrorHandler.esFalloCertificado(error), isTrue);
    });

    test('devuelve mensaje para connectionTimeout', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '/status'),
        type: DioExceptionType.connectionTimeout,
      );

      final mensaje = SecurityErrorHandler.interpretar(error);

      expect(mensaje, contains('no responde'));
    });

    test('devuelve mensaje para receiveTimeout', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '/status'),
        type: DioExceptionType.receiveTimeout,
      );

      final mensaje = SecurityErrorHandler.interpretar(error);

      expect(mensaje, contains('tardo demasiado'));
    });

    test('devuelve mensaje para 401', () {
      final req = RequestOptions(path: '/me');
      final error = DioException(
        requestOptions: req,
        response: Response<dynamic>(
          requestOptions: req,
          statusCode: 401,
        ),
      );

      final mensaje = SecurityErrorHandler.interpretar(error);

      expect(mensaje, contains('Sesion expirada'));
    });

    test('usa fallback para errores no clasificados', () {
      final mensaje = SecurityErrorHandler.interpretar(Exception('boom'));

      expect(mensaje, 'Error de conexion. Intente de nuevo mas tarde.');
      expect(SecurityErrorHandler.esFalloCertificado(Exception('boom')), isFalse);
    });
  });
}

