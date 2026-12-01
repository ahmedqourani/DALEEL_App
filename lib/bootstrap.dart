import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/widgets/startup_splash.dart';
import 'providers/app_providers.dart';

// Show the splash before Firebase starts.
class DalilBootstrap extends StatefulWidget {
  const DalilBootstrap({super.key});
  @override
  State<DalilBootstrap> createState() => _DalilBootstrapState();
}

class _DalilBootstrapState extends State<DalilBootstrap> {
  bool _ready = false;
  bool _failed = false;
  bool _slow = false;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  Future<void> _initialize() async {
    setState(() {
      _failed = false;
      _slow = false;
    });
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 12), () {
      if (mounted && !_ready) setState(() => _slow = true);
    });
    try {
      await Firebase.initializeApp();
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return StartupSplash(
        failed: _failed,
        slow: _slow,
        onRetry: _initialize,
      );
    }
    return const AppProviders();
  }
}
