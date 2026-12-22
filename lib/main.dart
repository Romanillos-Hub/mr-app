import 'package:material_ui/material_ui.dart';
import 'backend/api_client.dart';
import 'flutter_flow/internationalization.dart';
import 'index.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  // This widget is the root of your application.
  const MyApp({super.key, this.api});

  /// The server; the tests give their own.
  final ApiClient? api;

  @override
  State<MyApp> createState() => _MyAppState();

  static _MyAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<_MyAppState>();
}

class _MyAppState extends State<MyApp> {
  late final ApiClient _api = widget.api ?? ApiClient();
  Locale? _locale;
  ThemeMode _themeMode = ThemeMode.system;

  void setLocale(Locale value) => setState(() => _locale = value);
  void setThemeMode(ThemeMode mode) => setState(() {
        _themeMode = mode;
      });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'romanillos',
      localizationsDelegates: [
        FFLocalizationsDelegate(),
        // Material, Cupertino and Widgets localizations from material_ui.
        ...GlobalMaterialLocalizations.delegates,
      ],
      // flutter_widget_from_html_core, page_transition and google_maps_flutter use
      // package:flutter/material.dart; the bridge passes them our theme
      // and localizations.
      builder: (context, child) => MaterialUiCompatibilityBridge(child: child!),
      locale: _locale,
      supportedLocales: const [Locale('en', '')],
      theme: ThemeData(brightness: Brightness.light),
      themeMode: _themeMode,
      home: HomePageWidget(api: _api),
    );
  }
}
