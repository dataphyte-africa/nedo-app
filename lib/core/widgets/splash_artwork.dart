import 'package:flutter/material.dart';

class SplashArtwork extends StatelessWidget {
  const SplashArtwork({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              image: true,
              label: 'NEDO Nigeria Election Data Observatory splash screen',
              child: Image.asset(
                'assets/images/splash_screen.png',
                fit: BoxFit.cover,
                alignment: Alignment.center,
                filterQuality: FilterQuality.high,
              ),
            ),
            // The supplied splash export is the background artwork only. Keep
            // the brand mark as a separate layer so it remains crisp and
            // reusable across different screen sizes.
            LayoutBuilder(
              builder: (context, constraints) {
                return Align(
                  alignment: const Alignment(0, -0.14),
                  child: SizedBox(
                    width: constraints.maxWidth * 0.40,
                    child: Semantics(
                      image: true,
                      label: 'NEDO logo',
                      child: Image.asset(
                        'assets/images/nedo_logo_blue.png',
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
