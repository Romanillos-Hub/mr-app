import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:page_transition/page_transition.dart';

import '../backend/api_client.dart';
import '../flutter_flow/flutter_flow_theme.dart';
import '../location/location_widget.dart';

class HomePageWidget extends StatefulWidget {
  const HomePageWidget({super.key, required this.api});

  final ApiClient api;

  @override
  State<HomePageWidget> createState() => _HomePageWidgetState();
}

class _HomePageWidgetState extends State<HomePageWidget> {
  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    // The photo runs under the status bar; the title starts below it.
    final topInset = MediaQuery.paddingOf(context).top;
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: FlutterFlowTheme.of(context).secondaryColor,
      body: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.max,
          children: [
            Stack(
              children: [
                Align(
                  alignment: AlignmentDirectional(0, 0),
                  child: Image.asset(
                    'assets/images/romanillos-soria-ni-imaginas-1.jpeg',
                    width: double.infinity,
                    height: 255 + topInset,
                    fit: BoxFit.cover,
                  ),
                ),
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    25,
                    25 + topInset,
                    25,
                    0,
                  ),
                  child: Container(
                    width: MediaQuery.of(context).size.width,
                    height: 150,
                    decoration: BoxDecoration(
                      color: Color(0x7A000000),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional(0, 0),
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      20,
                      30 + topInset,
                      20,
                      0,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        Align(
                          alignment: AlignmentDirectional(0, 0),
                          // At 45 points it is large already: much larger
                          // would not fit over the photo.
                          child: MediaQuery.withClampedTextScaling(
                            maxScaleFactor: 1.3,
                            child: Text(
                              'Romanillos siempre abierto',
                              textAlign: TextAlign.center,
                              style: FlutterFlowTheme.of(context)
                                  .bodyText1
                                  .override(
                                    fontFamily: 'Playfair Display',
                                    color: FlutterFlowTheme.of(
                                      context,
                                    ).secondaryColor,
                                    fontSize: 45,
                                    fontWeight: FontWeight.w300,
                                    fontStyle: FontStyle.italic,
                                  ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsetsDirectional.fromSTEB(0, 30, 0, 0),
                          child: VideoList(api: widget.api),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Every video, or why there is none to show.
class VideoList extends StatefulWidget {
  const VideoList({super.key, required this.api});

  final ApiClient api;

  @override
  State<VideoList> createState() => _VideoListState();
}

class _VideoListState extends State<VideoList> {
  late Future<List<Video>> _videos = widget.api.videos();

  void _retry() => setState(() {
        _videos = widget.api.videos();
      });

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Video>>(
        future: _videos,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(
              child: SizedBox(
                width: 50,
                height: 50,
                child: CircularProgressIndicator(
                  color: FlutterFlowTheme.of(context).primaryColor,
                  semanticsLabel: 'Cargando los vídeos',
                ),
              ),
            );
          }
          if (snapshot.hasError) {
            return _Notice(
              'No he podido cargar los vídeos.',
              action: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: FlutterFlowTheme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(48, 48),
                ),
                onPressed: _retry,
                child: const Text('Reintentar'),
              ),
            );
          }
          final videos = snapshot.requireData;
          if (videos.isEmpty) return const _Notice('Todavía no hay vídeos.');
          return _VideoGrid(videos: videos, api: widget.api);
        },
      );
}

/// A message on a card of its own, so that it reads over the photo too.
class _Notice extends StatelessWidget {
  const _Notice(this.message, {this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Card(
          color: Colors.white,
          elevation: 5,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: FlutterFlowTheme.of(context).title2.override(
                        fontFamily: 'Poppins',
                        fontSize: 18,
                      ),
                ),
                if (action != null) ...[const SizedBox(height: 12), action!],
              ],
            ),
          ),
        ),
      );
}

class _VideoGrid extends StatelessWidget {
  const _VideoGrid({required this.videos, required this.api});

  final List<Video> videos;
  final ApiClient api;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(18) / 18;
          // With large text, one video a row; and in any case room for a title
          // of three lines above its picture.
          final columns = scale > 1.3 ? 1 : 2;
          final width = (constraints.maxWidth - 10 * (columns - 1)) / columns;
          return GridView.builder(
            padding: EdgeInsets.zero,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              mainAxisExtent: max(width / 1.35, 38 + 78 * scale),
            ),
            primary: false,
            shrinkWrap: true,
            scrollDirection: Axis.vertical,
            itemCount: videos.length,
            itemBuilder: (context, index) =>
                _VideoCard(video: videos[index], api: api),
          );
        },
      );
}

class _VideoCard extends StatelessWidget {
  const _VideoCard({required this.video, required this.api});

  final Video video;
  final ApiClient api;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: () async {
              // Navegate to the video
              await Navigator.push(
                context,
                PageTransition(
                  type: PageTransitionType.leftToRight,
                  duration: Duration(milliseconds: 100),
                  reverseDuration: Duration(milliseconds: 100),
                  child: LocationWidget(video: video, api: api),
                ),
              );
            },
            child: Card(
              clipBehavior: Clip.antiAliasWithSaveLayer,
              color: Colors.white,
              elevation: 5,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6)),
              child: Stack(
                children: [
                  Align(
                    alignment: AlignmentDirectional(0, 1),
                    child: Hero(
                      tag: video.id,
                      transitionOnUserGestures: true,
                      child: Image.network(
                        video.imageUrl,
                        width: MediaQuery.of(context).size.width,
                        height: 30,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) => const SizedBox(height: 30),
                      ),
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional(0, -0.7),
                    child: Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(5, 0, 5, 0),
                      child: Text(
                        video.title,
                        textAlign: TextAlign.center,
                        style: FlutterFlowTheme.of(context).title2.override(
                              fontFamily: 'Poppins',
                              fontSize: 18,
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
