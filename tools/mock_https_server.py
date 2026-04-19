#!/usr/bin/env python3
"""Servidor HTTPS local minimo para pruebas de pinning TLS."""

from __future__ import annotations

import argparse
import json
import ssl
from http.server import BaseHTTPRequestHandler, HTTPServer


class HealthHandler(BaseHTTPRequestHandler):
    def _write_json(self, status_code: int, payload: dict) -> None:
        body = json.dumps(payload).encode("utf-8")
        self.send_response(status_code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:  # noqa: N802 - required by BaseHTTPRequestHandler
        if self.path == "/health":
            self._write_json(200, {"status": "ok", "service": "banca-segura-mock"})
            return

        self._write_json(404, {"error": "not_found", "path": self.path})

    def log_message(self, format: str, *args) -> None:
        # Log simple en stdout para capturas de laboratorio.
        print("[mock-https] %s - - %s" % (self.address_string(), format % args))


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Mock HTTPS server para laboratorio")
    parser.add_argument("--host", default="127.0.0.1", help="Host de escucha")
    parser.add_argument("--port", type=int, default=8443, help="Puerto HTTPS")
    parser.add_argument("--cert", required=True, help="Ruta al certificado PEM")
    parser.add_argument("--key", required=True, help="Ruta a la clave privada PEM")
    return parser.parse_args()


def main() -> None:
    args = parse_args()

    httpd = HTTPServer((args.host, args.port), HealthHandler)
    tls_context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    tls_context.load_cert_chain(certfile=args.cert, keyfile=args.key)
    httpd.socket = tls_context.wrap_socket(httpd.socket, server_side=True)

    print(
        f"[mock-https] Listening on https://{args.host}:{args.port} "
        f"(cert={args.cert}, key={args.key})"
    )
    httpd.serve_forever()


if __name__ == "__main__":
    main()

