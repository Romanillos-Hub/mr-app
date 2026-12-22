import 'package:material_ui/material_ui.dart';

import '../backend/api_client.dart';
import '../flutter_flow/flutter_flow_theme.dart';

/// The approved comments of a video, or why there is none to show.
class CommentList extends StatefulWidget {
  const CommentList({super.key, required this.videoId, required this.api});

  final String videoId;
  final ApiClient api;

  @override
  State<CommentList> createState() => _CommentListState();
}

class _CommentListState extends State<CommentList> {
  late Future<List<Comment>> _comments = _load();

  Future<List<Comment>> _load() => widget.api.comments(widget.videoId);

  void _retry() => setState(() {
        _comments = _load();
      });

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final style = theme.bodyText2;
    return FutureBuilder<List<Comment>>(
      future: _comments,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: CircularProgressIndicator(
                color: theme.primaryColor,
                semanticsLabel: 'Cargando los comentarios',
              ),
            ),
          );
        }
        if (snapshot.hasError) {
          return Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('No he podido cargar los comentarios.', style: style),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: theme.primaryColor,
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: _retry,
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          );
        }
        final comments = snapshot.requireData;
        if (comments.isEmpty) {
          return Text('Todavía no hay comentarios.', style: style);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final comment in comments)
              MergeSemantics(
                key: ValueKey(comment.id),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        comment.name,
                        style: style.copyWith(fontWeight: FontWeight.bold),
                      ),
                      // Plain text, as it was written: never as HTML.
                      Text(comment.text, style: style),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
