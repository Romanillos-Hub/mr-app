import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'flutter_flow/flutter_flow_theme.dart';
import 'flutter_flow/flutter_flow_util.dart';
import 'flutter_flow/internationalization.dart';
import 'index.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  // This widget is the root of your application.
  @override
  State<MyApp> createState() => _MyAppState();

  static _MyAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<_MyAppState>();
}

class _MyAppState extends State<MyApp> {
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
      // flutter_html, page_transition and google_maps_flutter still use
      // package:flutter/material.dart; the bridge passes them our theme
      // and localizations.
      builder: (context, child) =>
          MaterialUiCompatibilityBridge(child: child!),
      locale: _locale,
      supportedLocales: const [Locale('en', '')],
      theme: ThemeData(brightness: Brightness.light),
      themeMode: _themeMode,
      home: HomePageWidget(),
    );
  }
}
