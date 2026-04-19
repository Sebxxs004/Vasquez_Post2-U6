# Banca Segura - Laboratorio de Certificate Pinning

Proyecto Flutter para demostrar seguridad en cliente HTTP con:

- pinning de certificado TLS
- rechazo de certificado invalido (simulacion MITM)
- manejo de errores de seguridad para UI
- token en `flutter_secure_storage` y envio en header `Authorization`

## Como funciona

### Flujo principal

1. `ApiClient` crea un `SecurityContext` con `withTrustedRoots: false`.
2. Solo confia en el certificado cargado desde assets (`server_cert.pem` o `evil_cert.pem` en prueba).
3. `Dio` usa ese contexto TLS por medio de `IOHttpClientAdapter`.
4. `TokenInterceptor` agrega `Authorization: Bearer <token>` si existe `access_token`.
5. `SecurityErrorHandler` traduce errores TLS/red a mensajes amigables.

### Archivos clave

- `lib/network/api_client.dart`: cliente seguro, pinning, interceptores y log con redaccion de token.
- `lib/network/token_interceptor.dart`: lee token seguro y lo inyecta en headers.
- `lib/network/security_error_handler.dart`: interpreta `HandshakeException`, timeouts y 401.
- `lib/screens/home_screen.dart`: boton de prueba de rechazo de certificado.
- `tools/mock_https_server.py`: servidor HTTPS local para pruebas (`/health`).

## Requisitos

- Flutter estable instalado
- Android SDK + emulador Android activo
- Python 3

Dependencias del proyecto (ya declaradas en `pubspec.yaml`):

- `dio`
- `flutter_secure_storage`

## Ejecucion rapida (Windows + PowerShell)

### 1) Instalar paquetes Flutter

```powershell
Push-Location "C:\Users\sebas\AndroidStudioProjects\banca_segura"
flutter pub get
```

### 2) Iniciar emulador Android

```powershell
$sdk = "C:\Users\sebas\AppData\Local\Android\Sdk"
$env:Path = "$sdk\platform-tools;$sdk\emulator;$env:Path"
emulator -list-avds
emulator -avd "Medium_Phone_API_36.1" -no-snapshot-load
```

En otra terminal:

```powershell
adb devices
flutter devices
```

### 3) Levantar mock HTTPS valido (certificado confiable)

```powershell
Push-Location "C:\Users\sebas\AndroidStudioProjects\banca_segura"
python tools\mock_https_server.py --host 0.0.0.0 --port 8443 --cert assets\certs\server_cert.pem --key assets\certs\server_key.pem
```

### 4) Ejecutar app Flutter en emulador

```powershell
Push-Location "C:\Users\sebas\AndroidStudioProjects\banca_segura"
flutter run -d emulator-5554
```

## Prueba de rechazo de certificado invalido (MITM)

La pantalla principal ya incluye boton `Probar conexion` para el escenario de rechazo.

Internamente, el flujo de prueba hace esto:

- cambia temporalmente el certificado pineado a `assets/certs/evil_cert.pem`
- usa base URL de prueba HTTPS
- dispara request `GET /health`
- captura `HandshakeException` y muestra `SnackBar` rojo con mensaje amigable

## Checkpoints sugeridos (capturas)

### Checkpoint A - Conexion valida (HTTP 200)

Evidencia esperada:

- log del mock server con request a `/health` y codigo 200
- log de `Dio` con request/respuesta exitosa

### Checkpoint B - Rechazo de certificado invalido

Evidencia esperada:

- `SnackBar` con mensaje tipo: "Conexion rechazada: el certificado del servidor no es confiable..."
- log con tipo de error (`DioException`) y causa (`HandshakeException`)

### Checkpoint C - Header Authorization presente sin exponer token

Evidencia esperada:

- en log debug aparece header `Authorization: Bearer ***REDACTED***`
- no se muestra el valor real completo del token

## Nota sobre logs y seguridad

`api_client.dart` aplica redaccion de token en logs (`redactSensitiveLogLine`) para evitar fuga de secretos durante la captura de evidencias.

## Politica de certificados en repositorio

- Se permite versionar solo `assets/certs/server_cert.pem` (certificado publico).
- No se deben subir claves privadas (`*_key.pem`) ni certificados de ataque para pruebas.
- Los archivos locales para laboratorio pueden generarse de nuevo en cada maquina.

## Hook para bloquear claves privadas (recomendado)

Activa el hook incluido en `.githooks/pre-commit`:

```powershell
Push-Location "C:\Users\sebas\AndroidStudioProjects\banca_segura"
git config core.hooksPath .githooks
```

Con esto, Git bloqueara commits que incluyan archivos como `assets/certs/server_key.pem` o contenido `PRIVATE KEY`.

## Si `flutter run` se queda en `assembleDebug`

Probar este flujo rapido:

```powershell
Push-Location "C:\Users\sebas\AndroidStudioProjects\banca_segura"
flutter clean
flutter pub get
Push-Location ".\android"
.\gradlew.bat --stop
.\gradlew.bat assembleDebug --info --stacktrace --no-daemon
Pop-Location
```

Luego reintentar:

```powershell
flutter run -d emulator-5554
```
