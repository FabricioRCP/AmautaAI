import 'package:material_ui/material_ui.dart';

import '../models/borrador_perfil.dart';
import '../widgets/accion_principal.dart';

class BorradorLocal extends StatefulWidget {
  const BorradorLocal(this.propuesta, {super.key, this.conIA = false});
  final bool conIA;
  final BorradorPerfil propuesta;
  @override
  State<BorradorLocal> createState() => _BorradorLocalState();
}

class _BorradorLocalState extends State<BorradorLocal> {
  late final zona = TextEditingController(text: widget.propuesta.zona);
  late final grupo = TextEditingController(text: widget.propuesta.estudiantes);
  late final temas = TextEditingController(
    text: widget.propuesta.refuerzos.join('\n'),
  );

  @override
  void dispose() {
    zona.dispose();
    grupo.dispose();
    temas.dispose();
    super.dispose();
  }

  void aplicar() {
    Navigator.pop(
      context,
      BorradorPerfil(
        zona.text.trim(),
        grupo.text.trim(),
        temasUnicos(temas.text.split('\n')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: CloseButton(onPressed: () => Navigator.pop(context)),
        title: Text(widget.conIA ? 'Borrador de Gemini' : 'Borrador local'),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Revisa y corrige el borrador',
                style: t.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                widget.conIA
                    ? 'Borrador generado por IA. Revísalo y corrígelo.'
                    : 'Se preparó en este dispositivo con los datos de tu perfil, sin IA. Al aplicarlo se actualizarán solo estos tres apartados.',
              ),
              for (final (control, nombre, pista) in [
                (
                  zona,
                  'Contexto de la zona',
                  'Describe el entorno de la escuela.',
                ),
                (
                  grupo,
                  'Contexto de los estudiantes',
                  'Describe al grupo sin incluir nombres.',
                ),
                (temas, 'Temas por reforzar', 'Escribe un tema por línea.'),
              ]) ...[
                const SizedBox(height: 20),
                TextField(
                  controller: control,
                  minLines: 3,
                  maxLines: 8,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: nombre,
                    alignLabelWithHint: true,
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    hintText: pista,
                    hintMaxLines: 3,
                    helperText: control == temas ? 'Un tema por línea' : null,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              AccionPrincipal(
                'Aplicar borrador',
                Icons.check_rounded,
                alPulsar: aplicar,
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
