import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../shared/theme/showcard_tokens.dart';

class StartupSplash extends StatelessWidget {
  const StartupSplash({super.key});

  static const wordmarkWidth = 280.0;
  static const wordmarkHeight = 60.0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: ShowcardTokens.canvas,
        fontFamily: ShowcardType.bodyFamily,
        colorScheme: const ColorScheme.dark(
          primary: ShowcardTokens.textSoft,
          surface: ShowcardTokens.canvas,
        ),
      ),
      home: Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(
                'assets/images/showcard_wordmark.svg',
                width: wordmarkWidth,
                height: wordmarkHeight,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Text(
                  'SHOWCARD',
                  style: TextStyle(
                    color: ShowcardTokens.text,
                    fontFamily: ShowcardType.displayFamily,
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 4.2,
                  ),
                ),
              ),
              SizedBox(height: 28),
              SizedBox(
                width: 132,
                child: LinearProgressIndicator(
                  minHeight: 3,
                  backgroundColor: ShowcardTokens.lineStrong,
                  color: ShowcardTokens.textSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
