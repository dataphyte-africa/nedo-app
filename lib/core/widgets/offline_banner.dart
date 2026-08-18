import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../network/dio_client.dart';

class OfflineBanner extends StatefulWidget {
  const OfflineBanner({super.key, required this.child});

  final Widget child;

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _timer;
  bool _offline = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _checkConnectivity();
    _subscription = Connectivity().onConnectivityChanged.listen(_update);
    _timer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _checkConnectivity(),
    );
  }

  Future<void> _checkConnectivity() async {
    _update(await Connectivity().checkConnectivity());
  }

  Future<void> _update(List<ConnectivityResult> results) async {
    if (results.isEmpty || results.contains(ConnectivityResult.none)) {
      _setOffline(true);
      return;
    }
    if (_checking) return;
    _checking = true;
    try {
      final uri = Uri.parse(DioClient.configuredBaseUrl);
      final port = uri.hasPort
          ? uri.port
          : uri.scheme.toLowerCase() == 'http'
          ? 80
          : 443;
      final socket = await Socket.connect(
        uri.host,
        port,
        timeout: const Duration(seconds: 3),
      );
      socket.destroy();
      _setOffline(false);
    } catch (_) {
      _setOffline(true);
    } finally {
      _checking = false;
    }
  }

  void _setOffline(bool value) {
    if (mounted && value != _offline) setState(() => _offline = value);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_offline)
          SafeArea(
            bottom: false,
            child: Container(
              width: double.infinity,
              color: AppColors.warning,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.cloud_off_rounded, color: Colors.white, size: 14),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Offline. Changes will sync when reconnected.',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Expanded(child: widget.child),
      ],
    );
  }
}
