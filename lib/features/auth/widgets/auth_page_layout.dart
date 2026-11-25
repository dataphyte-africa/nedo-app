import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AuthPageLayout extends StatelessWidget {
  const AuthPageLayout({
    super.key,
    required this.child,
    this.padding,
    this.fillViewport = true,
    this.useListView = false,
  });

  final Widget child;
  final EdgeInsets? padding;
  final bool fillViewport;
  final bool useListView;

  @override
  Widget build(BuildContext context) {
    final contentPadding =
        padding ?? EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 18.h);

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (useListView) {
            return ListView(
              padding: contentPadding,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const AlwaysScrollableScrollPhysics(),
              children: [child],
            );
          }

          return SingleChildScrollView(
            padding: contentPadding,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const AlwaysScrollableScrollPhysics(),
            child: fillViewport
                ? ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(child: child),
                  )
                : child,
          );
        },
      ),
    );
  }
}
