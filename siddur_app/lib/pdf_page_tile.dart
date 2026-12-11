import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

class PdfPageTile extends StatefulWidget {
  final String cacheKey;
  final Uint8List? Function(String key) getCachedBytes;
  final Future<Uint8List?> Function() renderPage;
  final bool debounce;

  const PdfPageTile({
    super.key,
    required this.cacheKey,
    required this.getCachedBytes,
    required this.renderPage,
    this.debounce = true,
  });

  @override
  State<PdfPageTile> createState() => _PdfPageTileState();
}

class _PdfPageTileState extends State<PdfPageTile> {
  static const Color _primaryColor = Color(0xFF1A237E);
  static const Color _goldColor = Color(0xFFC5A059);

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
      _debounceTimer = Timer(const Duration(milliseconds: 65), _startRender);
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
      return Container(
        color: Colors.white,
        alignment: Alignment.center,
        child: Image.memory(
          bytes,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
        ),
      );
    }

    if (_failed) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade200),
        ),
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

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: const Center(
        child: CircularProgressIndicator(color: _goldColor),
      ),
    );
  }
}
