import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'update_service.dart';

/// Banner sukses sinkronisasi yang meluncur dari atas selama 3 detik.
/// Tidak menangkap sentuhan (IgnorePointer), jadi tidak menghalangi layar.
class SyncToast {
  SyncToast._();

  static OverlayEntry? _current;

  static void showSuccess(int count) {
    final overlay = UpdateService.navigatorKey.currentState?.overlay;
    if (overlay == null) return;
    _dismiss();
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _SyncToastBanner(
        message: '$count data terkirim ke Server',
        onDone: () {
          if (identical(_current, entry)) _dismiss();
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }

  static void _dismiss() {
    _current?.remove();
    _current = null;
  }
}

class _SyncToastBanner extends StatefulWidget {
  final String message;
  final VoidCallback onDone;

  const _SyncToastBanner({required this.message, required this.onDone});

  @override
  State<_SyncToastBanner> createState() => _SyncToastBannerState();
}

class _SyncToastBannerState extends State<_SyncToastBanner>
    with SingleTickerProviderStateMixin {
  static const Duration _inDuration = Duration(milliseconds: 250);
  static const Duration _hold = Duration(milliseconds: 2500);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _inDuration,
  );
  late final Animation<double> _curve =
      CurvedAnimation(parent: _controller, curve: Curves.easeOut);

  @override
  void initState() {
    super.initState();
    unawaited(_run());
  }

  // Total tampil 3 detik: masuk 250 ms + tahan 2500 ms + keluar 250 ms.
  Future<void> _run() async {
    await _controller.forward();
    await Future<void>.delayed(_hold);
    if (!mounted) return;
    await _controller.reverse();
    if (!mounted) return;
    widget.onDone();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    const travel = 0.0;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(
            bottom: false,
            child: Center(
            child: AnimatedBuilder(
              animation: _curve,
              builder: (context, child) {
                final t = _curve.value;
                return Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, -(1 - t) * 24),
                    child: child,
                  ),
                );
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_done_outlined, color: Colors.white, size: 18),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          widget.message,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ),
        ),
      ),
    );
  }
}
