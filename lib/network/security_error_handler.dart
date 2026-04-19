import 'dart:io';

import 'package:dio/dio.dart';

class SecurityErrorHandler {
  static String interpretar(dynamic error) {
    if (error is DioException) {
      if (error.error is HandshakeException) {
        return 'Conexion rechazada: el certificado del servidor no es confiable. '
            'Por favor, contacte al soporte tecnico.';
      }

      if (error.type == DioExceptionType.connectionTimeout) {
        return 'El servidor no responde. Verifique su conexion a internet.';
      }

      if (error.type == DioExceptionType.receiveTimeout) {
        return 'La respuesta del servidor tardo demasiado. Intente de nuevo.';
      }

      if (error.response?.statusCode == 401) {
        return 'Sesion expirada. Por favor inicie sesion nuevamente.';
      }
    }

    return 'Error de conexion. Intente de nuevo mas tarde.';
  }

  static bool esFalloCertificado(dynamic error) {
    return error is DioException && error.error is HandshakeException;
  }
}

