import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ExitAppScope extends StatefulWidget {
  const ExitAppScope({super.key, required this.child});

  final Widget child;

  @override
  State<ExitAppScope> createState() => _ExitAppScopeState();
}

class _ExitAppScopeState extends State<ExitAppScope> {
  bool _dialogOpen = false;

  Future<void> _confirmExit(bool didPop, Object? result) async {
    if (didPop || _dialogOpen) return;
    _dialogOpen = true;
    final shouldExit = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Exit app?'),
        content: const Text('Are you sure you want to exit the app?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
    if (mounted) _dialogOpen = false;
    if (shouldExit == true) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: _confirmExit,
      child: widget.child,
    );
  }
}
