import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/foundation.dart';
import 'api.dart';
import 'app_settings.dart';
import 'screens.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GlowlyApp());
}

class GlowlyApp extends StatefulWidget {
  const GlowlyApp({super.key});
  @override
  State<GlowlyApp> createState() => _GlowlyAppState();
}

class _GlowlyAppState extends State<GlowlyApp> {
  bool loading = true;
  @override
  void initState() {
    super.initState();
    appSettings.addListener(_settingsChanged);
    Future.wait([api.restore(), appSettings.restore()]).whenComplete(() {
      if (mounted) setState(() => loading = false);
    });
  }

  void _settingsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    appSettings.removeListener(_settingsChanged);
    super.dispose();
  }

  void refresh() => setState(() {});

  ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xff1687d9),
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      scaffoldBackgroundColor: dark
          ? const Color(0xff101820)
          : const Color(0xfff3f8fd),
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? const Color(0xff17232e) : Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xff1b2935) : Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
      cardTheme: CardThemeData(
        color: dark ? const Color(0xff17232e) : Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Glowly',
    locale: Locale(appSettings.khmer ? 'km' : 'en'),
    supportedLocales: const [Locale('en'), Locale('km')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    themeMode: appSettings.dark ? ThemeMode.dark : ThemeMode.light,
    builder: (context, child) {
      if (child == null) return const SizedBox.shrink();
      return LayoutBuilder(
        builder: (context, c) {
          if (!kIsWeb || c.maxWidth < 600) return child;
          final scale = (c.maxHeight / 956).clamp(0.1, 1.0).toDouble();
          return ColoredBox(
            color: const Color(0xffdceaf6),
            child: Center(
              child: SizedBox(
                width: 440 * scale,
                height: 956 * scale,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xff17263a),
                    borderRadius: BorderRadius.circular(36),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: LayoutBuilder(
                      builder: (context, inner) => MediaQuery(
                        data: MediaQuery.of(
                          context,
                        ).copyWith(size: Size(inner.maxWidth, inner.maxHeight)),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
    home: loading
        ? const Scaffold(body: Center(child: CircularProgressIndicator()))
        : api.token == null && !api.demo
        ? AuthPage(onChange: refresh)
        : Shell(onChange: refresh),
  );
}
