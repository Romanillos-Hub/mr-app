import 'dart:async';

import 'package:flutter/services.dart' show MaxLengthEnforcement;
import 'package:material_ui/material_ui.dart';

import '../backend/api_client.dart';
import '../backend/ids.dart';
import '../flutter_flow/flutter_flow_theme.dart';

/// Sends a comment about a video. What is written stays until the server has
/// it.
class CommentForm extends StatefulWidget {
  const CommentForm({super.key, required this.videoId, required this.api});

  final String videoId;
  final ApiClient api;

  @override
  State<CommentForm> createState() => _CommentFormState();
}

class _CommentFormState extends State<CommentForm> {
  final _name = TextEditingController();
  final _text = TextEditingController();
  String? _nameError;
  String? _textError;

  /// What happened with the last try.
  String? _message;
  bool _sending = false;

  /// The id of the comment being written: the same on every try, so that
  /// one whose answer was lost is not created twice.
  String _id = newCommentId();

  /// What was sent with [_id] without knowing whether it arrived.
  final _unanswered = <(String, String)>{};

  /// Seconds left before the server takes another one.
  int _wait = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _name.dispose();
    _text.dispose();
    super.dispose();
  }

  String? _check(String value, String missing, int max) {
    if (value.isEmpty) return missing;
    final over = value.runes.length - max;
    if (over <= 0) return null;
    return over == 1 ? 'Te sobra 1 carácter.' : 'Te sobran $over caracteres.';
  }

  Future<void> _submit() async {
    // The button is disabled meanwhile, but two taps can come before that.
    if (_sending || _wait > 0) return;
    final name = _name.text.trim();
    final text = _text.text.trim();
    setState(() {
      _message = null;
      _nameError = _check(name, 'Escribe tu nombre.', Comment.maxName);
      _textError = _check(text, 'Escribe el comentario.', Comment.maxText);
      _sending = _nameError == null && _textError == null;
    });
    if (!_sending) return;
    // Without the keyboard, the answer is not hidden behind it.
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      await widget.api.sendComment(
        id: _id,
        videoId: widget.videoId,
        name: name,
        text: text,
      );
      if (mounted) _sent();
    } on ApiException catch (error) {
      if (mounted) _refused(error, (name, text));
    }
  }

  void _newDraft() {
    _id = newCommentId();
    _unanswered.clear();
  }

  void _sent() => setState(() {
        _sending = false;
        _newDraft();
        _name.clear();
        _text.clear();
        _message = '¡Gracias! Lo publico en cuanto lo revise.';
      });

  void _refused(ApiException error, (String, String) content) {
    if (error.code == 'comment-already-exists') {
      // An earlier try did arrive. If it said the same, this one is done.
      if (_unanswered.every((sent) => sent == content)) return _sent();
      setState(() {
        _sending = false;
        _newDraft();
        _message = 'Ya me había llegado tu comentario antes de este cambio. Si '
            'quieres que reciba también esta versión, envíala otra vez.';
      });
      return;
    }
    final status = error.status;
    if (status == null || status < 400 || status >= 500) {
      _unanswered.add(content);
    }
    setState(() {
      _sending = false;
      for (final code in error.codes) {
        switch (code) {
          case 'comment-name-required':
            _nameError = 'Escribe tu nombre.';
          case 'comment-name-too-long':
            _nameError = 'El nombre puede tener ${Comment.maxName} caracteres '
                'como mucho.';
          case 'comment-text-required':
            _textError = 'Escribe el comentario.';
          case 'comment-text-too-long':
            _textError =
                'El comentario puede tener ${Comment.maxText} caracteres '
                'como mucho.';
        }
      }
      if (_nameError != null || _textError != null) return;
      if (status == 429) {
        _startWaiting(error.retryAfter?.inSeconds ?? 60);
      } else if (error.code == ApiException.noConnection) {
        _message =
            'No he podido enviarlo. Revisa tu conexión y vuelve a intentarlo.';
      } else if (error.code == 'comment-video-unknown') {
        _message =
            'Este vídeo ya no está disponible, así que no puedo recibir tu '
            'comentario.';
      } else {
        _message = 'No he podido enviarlo. Inténtalo otra vez en un rato.';
      }
    });
  }

  static String _duration(int seconds) => seconds < 60
      ? '$seconds s'
      : '${seconds ~/ 60} min ${seconds % 60} s';

  void _startWaiting(int seconds) {
    _timer?.cancel();
    _wait = seconds < 1 ? 1 : seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _wait--);
      if (_wait <= 0) timer.cancel();
    });
  }

  InputDecoration _decoration(String label, String? error) {
    final color = FlutterFlowTheme.of(context).primaryColor;
    return InputDecoration(
      labelText: label,
      errorText: error,
      errorMaxLines: 4,
      filled: true,
      fillColor: Colors.white,
      // Red only while writing in the field, or it would look like an error.
      floatingLabelStyle: WidgetStateTextStyle.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? TextStyle(color: color)
            : const TextStyle(),
      ),
      alignLabelWithHint: true,
      border: const OutlineInputBorder(),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: color, width: 2),
      ),
    );
  }

  /// The length as the server counts it: in Unicode characters.
  InputCounterWidgetBuilder _counter(TextEditingController controller) =>
      (context, {required currentLength, required isFocused, maxLength}) =>
          Text('${controller.text.runes.length}/$maxLength');

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final waiting = _wait > 0;
    final message = waiting
        ? 'Has enviado varios seguidos. Espera ${_duration(_wait)} y vuelve a intentarlo.'
        : _message;
    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('comment-name'),
          controller: _name,
          readOnly: _sending,
          decoration: _decoration('Nombre', _nameError),
          maxLength: Comment.maxName,
          maxLengthEnforcement: MaxLengthEnforcement.none,
          buildCounter: _counter(_name),
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() => _nameError = null),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('comment-text'),
          controller: _text,
          readOnly: _sending,
          decoration: _decoration('Comentario', _textError),
          maxLength: Comment.maxText,
          maxLengthEnforcement: MaxLengthEnforcement.none,
          buildCounter: _counter(_text),
          textCapitalization: TextCapitalization.sentences,
          keyboardType: TextInputType.multiline,
          minLines: 3,
          maxLines: 8,
          onChanged: (_) => setState(() => _textError = null),
        ),
        if (message != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Semantics(
              // Announced once, not on every second of the wait.
              liveRegion: !waiting,
              child: Text(message, style: theme.bodyText2),
            ),
          ),
        const SizedBox(height: 4),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: theme.primaryColor,
            foregroundColor: Colors.white,
            minimumSize: const Size(48, 48),
          ),
          onPressed: _sending || waiting ? null : _submit,
          child: Text(_sending ? 'Enviando…' : 'Enviar'),
        ),
      ],
    );
    // The cursor in the colour of the app, not in the default purple.
    return TextSelectionTheme(
      data: TextSelectionThemeData(
        cursorColor: theme.primaryColor,
        selectionColor: theme.primaryColor.withValues(alpha: 0.3),
        selectionHandleColor: theme.primaryColor,
      ),
      child: form,
    );
  }
}
