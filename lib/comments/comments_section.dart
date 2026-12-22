import 'package:material_ui/material_ui.dart';

import '../backend/api_client.dart';
import '../flutter_flow/flutter_flow_theme.dart';
import 'comment_form.dart';
import 'comment_list.dart';

/// The comments of a video and the form to write one. It loads and fails on
/// its own: the video above it does not depend on it.
class CommentsSection extends StatelessWidget {
  const CommentsSection({super.key, required this.videoId, required this.api});

  final String videoId;
  final ApiClient api;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Semantics(
            header: true,
            child: Text(
              text,
              style: theme.title1.override(
                fontFamily: 'Playfair Display',
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 30, thickness: 0.5, color: theme.tertiaryColor),
        heading('Comentarios'),
        CommentList(videoId: videoId, api: api),
        const SizedBox(height: 20),
        heading('Escribe un comentario'),
        CommentForm(videoId: videoId, api: api),
        const SizedBox(height: 20),
      ],
    );
  }
}
