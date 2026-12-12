import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:amauta_ai/services/gemini_service.dart';
import 'package:http/http.dart' as http;

import 'agentes.dart';

Future<String> leerClave() async {
  final configurada = (Platform.environment['GEMINI_API_KEY'] ?? claveGemini)
      .trim();
  if (configurada.isNotEmpty || !Platform.isMacOS) return configurada;
  final resultado = await Process.run('/usr/bin/security', [
    'find-generic-password',
    '-s',
    'Amauta.Gemini',
    '-a',
    'amauta',
    '-w',
  ]);
  return resultado.exitCode == 0 ? (resultado.stdout as String).trim() : '';
}

void responder(HttpResponse salida, int estado, Json datos) {
  salida.statusCode = estado;
  salida.headers.contentType = ContentType.json;
  salida.write(jsonEncode(datos));
}

class Servidor {
  Servidor(this.raiz, this.origen, this.cliente, {this.invitacion});
  final String? invitacion;
  final String raiz, origen;
  final http.Client cliente;
  int activas = 0;
  final recientes = <DateTime>[];

  Future<void> atender(HttpRequest r) async {
    final salida = r.response;
    salida.headers.set('Cache-Control', 'no-store');
    salida.headers.set('X-Content-Type-Options', 'nosniff');
    salida.headers.set('X-Frame-Options', 'DENY');
    try {
      if (r.headers.value('host') != Uri.parse(origen).authority) {
        salida.statusCode = 403;
        return;
      }
      final ruta = r.uri.path;
      final acceso = invitacion;
      if (acceso != null) {
        salida.headers.set('Referrer-Policy', 'no-referrer');
        if (r.method == 'GET' && ruta == '/entrar/$acceso') {
          salida.cookies.add(
            Cookie('amauta_sesion', acceso)
              ..path = '/'
              ..httpOnly = true
              ..sameSite = SameSite.lax,
          );
          salida.statusCode = 303;
          salida.headers.set('Location', '/');
          return;
        }
        if (!r.cookies.any(
          (c) => c.name == 'amauta_sesion' && c.value == acceso,
        )) {
          salida.statusCode = 403;
          salida.headers.contentType = ContentType.text;
          salida.write(
            'Abre el enlace de invitación de esta sesión de Amauta.',
          );
          return;
        }
      }
      if (ruta == '/api/estado' && r.method == 'GET') {
        responder(salida, 200, {
          'amauta': true,
          'configurada': (await leerClave()).isNotEmpty,
        });
        return;
      }
      if (ruta.startsWith('/api/')) {
        if (r.method != 'POST' ||
            r.headers.value('origin') != origen ||
            r.headers.contentType?.mimeType != 'application/json') {
          salida.statusCode = 403;
          return;
        }
        final agente = Agente.values
            .where((a) => ruta == '/api/${a.name}')
            .firstOrNull;
        if (agente == null) {
          salida.statusCode = 404;
          return;
        }
        final ahora = DateTime.now();
        recientes.removeWhere((t) => ahora.difference(t).inSeconds >= 60);
        if (activas >= 3 || recientes.length >= 30) {
          responder(salida, 429, {
            'error':
                'Hay varias solicitudes. Vuelve a intentarlo en un minuto.',
          });
          return;
        }
        recientes.add(ahora);
        activas++;
        try {
          final bytes = <int>[];
          await for (final parte in r.timeout(const Duration(seconds: 15))) {
            if (bytes.length + parte.length > 512000) {
              salida.statusCode = 413;
              return;
            }
            bytes.addAll(parte);
          }
          final datos = jsonDecode(utf8.decode(bytes));
          if (datos is! Json) throw const FormatException();
          final clave = await leerClave();
          if (clave.isEmpty) {
            throw const ErrorGemini(
              'Configura Gemini con Amauta.command y recarga la página.',
            );
          }
          final servicio = GeminiService(cliente, clave: clave);
          final resultado = await servicio.consultar(
            agente,
            instruccion(agente),
            datos,
            esquema(agente),
          );
          responder(salida, 200, {'resultado': resultado});
        } finally {
          activas--;
        }
        return;
      }
      if (r.method != 'GET' && r.method != 'HEAD') {
        salida.statusCode = 405;
        return;
      }
      final segmentos = r.uri.pathSegments;
      if (segmentos.any(
        (s) => s.startsWith('.') || s.contains('/') || s.contains('\\'),
      )) {
        salida.statusCode = 404;
        return;
      }
      final archivo = File(
        '$raiz/${ruta == '/' ? 'index.html' : segmentos.join('/')}',
      );
      if (!await archivo.exists() ||
          !(await archivo.resolveSymbolicLinks()).startsWith('$raiz/')) {
        salida.statusCode = 404;
        return;
      }
      final extension = archivo.path.split('.').last;
      salida.headers.set(
        'Content-Type',
        const {
              'html': 'text/html; charset=utf-8',
              'js': 'application/javascript',
              'json': 'application/json',
              'wasm': 'application/wasm',
              'png': 'image/png',
              'svg': 'image/svg+xml',
              'css': 'text/css',
              'ttf': 'font/ttf',
              'otf': 'font/otf',
              'woff2': 'font/woff2',
            }[extension] ??
            'application/octet-stream',
      );
      salida.contentLength = await archivo.length();
      if (r.method == 'GET') await salida.addStream(archivo.openRead());
    } on ErrorGemini catch (e) {
      responder(salida, 502, {'error': e.mensaje});
    } on FormatException {
      responder(salida, 422, {'error': 'Respuesta incompleta del agente.'});
    } catch (_) {
      if (salida.statusCode == 200 && salida.contentLength < 0) {
        responder(salida, 500, {'error': 'Error del servidor de Amauta.'});
      }
    } finally {
      await salida.close();
    }
  }
}

bool privada(InternetAddress direccion) {
  final ip = direccion.rawAddress;
  return ip[0] == 10 ||
      ip[0] == 172 && ip[1] >= 16 && ip[1] < 32 ||
      ip[0] == 192 && ip[1] == 168;
}

Future<void> compartir(String raiz) async {
  final redes = await NetworkInterface.list(type: InternetAddressType.IPv4);
  final direcciones = redes
      .where((red) => red.name.startsWith('en'))
      .expand((red) => red.addresses)
      .where(privada);
  if (direcciones.isEmpty) {
    stderr.writeln(
      'Conecta tu Mac a una red Wi-Fi privada e inténtalo de nuevo.',
    );
    exitCode = 1;
    return;
  }
  final direccion = direcciones.first;
  final aleatorio = Random.secure();
  final token = base64Url.encode(
    List.generate(24, (_) => aleatorio.nextInt(256)),
  );
  final servidor = await HttpServer.bind(direccion, 52501);
  final origen = 'http://${direccion.address}:${servidor.port}';
  final app = Servidor(raiz, origen, http.Client(), invitacion: token);
  stdout.writeln(
    'Comparte este enlace solo con docentes de tu red privada. Usa datos ficticios en esta conexión HTTP.\n$origen/entrar/$token\nPara cerrar el acceso pulsa Control+C en esta ventana.',
  );
  servidor.listen(app.atender);
}

Future<void> main(List<String> argumentos) async {
  final puerto = int.parse(Platform.environment['AMAUTA_PORT'] ?? '52500');
  final origen =
      Platform.environment['AMAUTA_ORIGIN'] ?? 'http://localhost:$puerto';
  final raiz = await Directory('build/web').resolveSymbolicLinks();
  if (argumentos.contains('--compartir')) return compartir(raiz);
  final app = Servidor(raiz, origen, http.Client());
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, puerto);
  stdout.writeln('Amauta disponible en $origen');
  server.listen(app.atender);
}
