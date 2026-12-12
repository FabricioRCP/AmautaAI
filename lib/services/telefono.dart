import 'package:flutter/services.dart';

Future<bool> marcar(String numero) async {
  try {
    return await const MethodChannel('amauta/telefono')
            .invokeMethod<bool>('marcar', numero) ??
        false;
  } catch (_) {
    return false;
  }
}
