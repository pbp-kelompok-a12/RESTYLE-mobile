import 'dart:async';

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

enum AppToastType { success, error, loading }

/// A lightweight app-wide toast matching the RE:STYLE web toast.
///
/// Inserted into the root overlay so it stays visible above route sheets and
/// can be reused from any feature. The default position clears the floating
/// bottom navigation bar used by the authenticated shell.
abstract final class AppToast {
  static AppToastHandle show(
    BuildContext context,
    String message, {
    AppToastType type = AppToastType.success,
    Duration duration = const Duration(seconds: 4),
    double bottomOffset = 114,
  }) {
    final overlay = Overlay.of(context, rootOverlay: true);
    final handle = AppToastHandle._(
      message: message,
      type: type,
      duration: duration,
    );
    handle._entry = OverlayEntry(
      builder: (context) => _ToastPositioned(
        handle: handle,
        bottomOffset: bottomOffset + MediaQuery.paddingOf(context).bottom,
      ),
    );
    overlay.insert(handle._entry!);
    handle._startTimer();
    return handle;
  }
}

class AppToastHandle {
  AppToastHandle._({
    required this.message,
    required this.type,
    required this.duration,
  });

  String message;
  AppToastType type;
  final Duration duration;
  OverlayEntry? _entry;
  Timer? _timer;
  Timer? _removeTimer;
  bool _visible = true;
  bool _removed = false;

  bool get isActive => !_removed;

  void update(String nextMessage, {required AppToastType type}) {
    if (_removed) return;
    _removeTimer?.cancel();
    _removeTimer = null;
    message = nextMessage;
    this.type = type;
    _visible = true;
    _entry?.markNeedsBuild();
    _startTimer();
  }

  void dismiss() {
    if (_removed) return;
    _timer?.cancel();
    _visible = false;
    _entry?.markNeedsBuild();
    _removeTimer = Timer(const Duration(milliseconds: 250), () {
      if (_removed) return;
      _removed = true;
      _entry?.remove();
      _entry = null;
    });
  }

  void _startTimer() {
    _timer?.cancel();
    if (type == AppToastType.loading) return;
    _timer = Timer(duration, dismiss);
  }
}

class _ToastPositioned extends StatelessWidget {
  const _ToastPositioned({required this.handle, required this.bottomOffset});

  final AppToastHandle handle;
  final double bottomOffset;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 16,
    right: 16,
    bottom: bottomOffset,
    child: IgnorePointer(
      child: AnimatedOpacity(
        opacity: handle._visible ? 1 : 0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        child: AnimatedSlide(
          offset: handle._visible ? Offset.zero : const Offset(0, 0.2),
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _backgroundColor(handle.type),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.azureMartinique6,
                      blurRadius: 18,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 14,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (handle.type == AppToastType.loading)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.whiteSolid,
                          ),
                        )
                      else
                        Icon(
                          handle.type == AppToastType.success
                              ? Icons.check_circle_rounded
                              : Icons.error_rounded,
                          size: 18,
                          color: AppColors.whiteSolid,
                        ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          handle.message,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.whiteSolid,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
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

  Color _backgroundColor(AppToastType type) => switch (type) {
    AppToastType.success => AppColors.greenEcoLeaf,
    AppToastType.error => AppColors.redCherry,
    AppToastType.loading => AppColors.azureDolphin,
  };
}
