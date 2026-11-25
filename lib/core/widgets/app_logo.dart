import 'package:flutter/material.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'NEDO logo',
      child: Image.asset(
        'assets/images/nedo_logo_blue.png',
        width: width,
        height: height,
        fit: BoxFit.contain,
      ),
    );
  }
}
