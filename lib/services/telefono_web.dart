import 'dart:js_interop';

@JS('window.open')
external JSObject? _abrir(JSString enlace, JSString destino);
Future<bool> marcar(String numero) async {
  _abrir('tel:$numero'.toJS, '_self'.toJS);
  return true;
}
