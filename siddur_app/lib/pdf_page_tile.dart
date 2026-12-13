import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

class PdfPageTile extends StatefulWidget {
  final String cacheKey;
  final Uint8List? Function(String key) getCachedBytes;
  final Future<Uint8List?> Function() renderPage;
  final bool debounce;
  final double fadeTopFraction;
  final double fadeBottomFraction;

  const PdfPageTile({
    super.key,
    required this.cacheKey,
    required this.getCachedBytes,
    required this.renderPage,
    this.debounce = true,
    this.fadeTopFraction = 0.0,
    this.fadeBottomFraction = 1.0,
  });

  @override
  State<PdfPageTile> createState() => _PdfPageTileState();
}

class _PdfPageTileState extends State<PdfPageTile> {
  static const Color _primaryColor = Color(0xFF2E241E);
  static const Color _goldColor = Color(0xFF8C6D58);

  Uint8List? _bytes;
  bool _loading = false;
  bool _failed = false;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _initOrLoad();
  }

  @override
  void didUpdateWidget(covariant PdfPageTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cacheKey != widget.cacheKey) {
      _initOrLoad();
    }
  }

  void _initOrLoad() {
    _debounceTimer?.cancel();
    final cached = widget.getCachedBytes(widget.cacheKey);
    if (cached != null) {
      _bytes = cached;
      _loading = false;
      _failed = false;
      return;
    }

    _bytes = null;
    _loading = true;
    _failed = false;

    if (!widget.debounce) {
      _startRender();
    } else {
      _debounceTimer = Timer(const Duration(milliseconds: 24), _startRender);
    }
  }

  Future<void> _startRender() async {
    if (!mounted) return;
    final cachedNow = widget.getCachedBytes(widget.cacheKey);
    if (cachedNow != null) {
      setState(() {
        _bytes = cachedNow;
        _loading = false;
        _failed = false;
      });
      return;
    }

    if (!_loading && mounted) {
      setState(() {
        _loading = true;
        _failed = false;
      });
    }

    final targetKey = widget.cacheKey;
    final res = await widget.renderPage();
    if (!mounted || widget.cacheKey != targetKey) return;

    setState(() {
      _bytes = res;
      _loading = false;
      _failed = res == null;
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes ?? widget.getCachedBytes(widget.cacheKey);
    if (bytes != null) {
      final hasFade = widget.fadeTopFraction > 0.01 || widget.fadeBottomFraction < 0.99;
      final img = Image.memory(
        bytes,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
      );

      return Container(
        color: Colors.white,
        alignment: Alignment.center,
        child: hasFade
            ? Stack(
                fit: StackFit.expand,
                children: [
                  img,
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _SectionFadePainter(
                        fadeTop: widget.fadeTopFraction.clamp(0.0, 1.0),
                        fadeBottom: widget.fadeBottomFraction.clamp(0.0, 1.0),
                      ),
                    ),
                  ),
                ],
              )
            : img,
      );
    }

    if (_failed) {
      return Container(
        color: Colors.white,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.broken_image_outlined, size: 36, color: _primaryColor),
              const SizedBox(height: 8),
              const Text(
                'לא ניתן להציג עמוד זה',
                style: TextStyle(fontSize: 13, color: _primaryColor),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('נסה שוב'),
                onPressed: _startRender,
              ),
            ],
          ),
        ),
      );
    }

    return const DecoratedBox(
      decoration: BoxDecoration(color: Colors.white),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.2, color: _goldColor),
        ),
      ),
    );
  }
}

class _SectionFadePainter extends CustomPainter {
  final double fadeTop;
  final double fadeBottom;

  const _SectionFadePainter({
    required this.fadeTop,
    required this.fadeBottom,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.78)
      ..style = PaintingStyle.fill;

    if (fadeTop > 0.01) {
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height * fadeTop), paint);
    }
    if (fadeBottom < 0.99) {
      final yBot = size.height * fadeBottom;
      canvas.drawRect(Rect.fromLTWH(0, yBot, size.width, size.height - yBot), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SectionFadePainter oldDelegate) {
    return fadeTop != oldDelegate.fadeTop || fadeBottom != oldDelegate.fadeBottom;
  }
}
