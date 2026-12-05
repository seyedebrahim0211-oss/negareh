import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/fonts.dart';
import 'ui/home_page.dart';
import 'ui/widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FontRegistry.init();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: kSurface,
  ));
  runApp(const NegarehApp());
}

class NegarehApp extends StatelessWidget {
  const NegarehApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: kGold,
      brightness: Brightness.dark,
      primary: kGold,
      secondary: kCoral,
      surface: kSurface,
    );
    return MaterialApp(
      title: 'نگاره',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [Locale('fa', 'IR'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        fontFamily: FontRegistry.uiFamily,
        scaffoldBackgroundColor: kBg,
        sliderTheme: const SliderThemeData(trackHeight: 3, thumbColor: kGold, activeTrackColor: kGold),
        chipTheme: ChipThemeData(
          selectedColor: kGold.withValues(alpha: .25),
          backgroundColor: kSurface2,
          side: BorderSide.none,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
      ),
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const HomePage(),
    );
  }
}
