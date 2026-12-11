import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kosher_dart/kosher_dart.dart';
import 'package:pdfx/pdfx.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'chabad_dates.dart';
import 'pdf_manager.dart';
import 'pdf_page_tile.dart';
import 'tanya_data.dart';

class TanyaScreen extends StatefulWidget {
  final DateTime? initialDate;
  final bool isContinuousScroll;

  const TanyaScreen({
    super.key,
    this.initialDate,
    this.isContinuousScroll = false,
  });

  @override
  State<TanyaScreen> createState() => _TanyaScreenState();
}

class _TanyaScreenState extends State<TanyaScreen> {
  static const Color _primaryColor = Color(0xFF1A237E);
  static const Color _goldColor = Color(0xFFC5A059);

  late DateTime _selectedDate;
  late JewishCalendar _jCal;
  late TanyaDailyPortion _portion;
  late bool _isLeapCycle;

  PdfDocument? _document;
  int _totalPages = 364;
  late final ValueNotifier<int> _pageNotifier;
  bool _isLoading = true;
  double _downloadProgress = 0.0;
  String? _errorMsg;
  bool _keepAwake = true;

  late PageController _pageController;
  late ScrollController _scrollController;
  double _itemExtent = 600.0;

  final Map<int, Uint8List> _pageCache = {};
  final Map<int, Future<Uint8List?>> _pendingRenders = {};
  final List<int> _lruKeys = [];
  static const int _maxCacheSize = 24;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate ?? DateTime.now();
    _recomputePortion(updateNotifier: false);
    _pageNotifier = ValueNotifier<int>(_portion.pdfPage);
    _pageController = PageController(initialPage: (_portion.pdfPage - 1).clamp(0, _totalPages - 1));
    _scrollController = ScrollController()..addListener(_onScrollChanged);
    _initTanya();
  }

  void _recomputePortion({bool updateNotifier = true}) {
    _jCal = JewishCalendar.fromDateTime(_selectedDate)..inIsrael = true;
    _isLeapCycle = TanyaData.isTanyaLeapCycle(_jCal);
    _portion = TanyaData.getPortionForDate(_jCal);
    if (updateNotifier) {
      _pageNotifier.value = _portion.pdfPage;
    }
  }

  Future<void> _initTanya() async {
    final prefs = await SharedPreferences.getInstance();
    _keepAwake = prefs.getBool('keepScreenAwake') ?? true;
    if (_keepAwake) {
      try {
        await WakelockPlus.enable();
      } catch (_) {}
    }

    try {
      String localPath = await PdfManager.getPdfPath(
        'tanya.pdf',
        onProgress: (p) {
          if (mounted) setState(() => _downloadProgress = p);
        },
      );

      PdfDocument doc;
      try {
        doc = await PdfDocument.openFile(localPath);
      } catch (_) {
        localPath = await PdfManager.forceReExtractOrDownload(
          'tanya.pdf',
          onProgress: (p) {
            if (mounted) setState(() => _downloadProgress = p);
          },
        );
        doc = await PdfDocument.openFile(localPath);
      }

      if (!mounted) {
        await doc.close();
        return;
      }

      setState(() {
        _document = doc;
        _totalPages = doc.pagesCount;
        _isLoading = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToPdfPage(_portion.pdfPage, animate: false));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMsg = 'שגיאה בטעינת ספר התניא.\nוודא חיבור רשת להורדה הראשונית: $e';
        _isLoading = false;
      });
    }
  }

  void _setSelectedDate(DateTime date) {
    setState(() {
      _selectedDate = date;
      _recomputePortion();
    });
    _jumpToPdfPage(_portion.pdfPage, animate: false);
  }

  void _jumpToPdfPage(int pdfPage, {bool animate = true}) {
    final target = pdfPage.clamp(1, _totalPages);
    final prev = _pageNotifier.value;
    _pageNotifier.value = target;
    final idx = target - 1;

    if (widget.isContinuousScroll) {
      if (_scrollController.hasClients) {
        final offset = idx * _itemExtent;
        if (animate && (target - prev).abs() <= 2) {
          _scrollController.animateTo(offset, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
        } else {
          _scrollController.jumpTo(offset);
        }
      }
    } else if (_pageController.hasClients) {
      if (animate && (target - prev).abs() <= 2) {
        _pageController.animateToPage(idx, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      } else {
        _pageController.jumpToPage(idx);
      }
    }
  }

  void _onScrollChanged() {
    if (!widget.isContinuousScroll || !_scrollController.hasClients) return;
    final page = (_scrollController.offset / _itemExtent).round() + 1;
    final clamped = page.clamp(1, _totalPages);
    if (clamped != _pageNotifier.value) {
      _pageNotifier.value = clamped;
    }
  }

  Future<Uint8List?> _renderPdfPage(int pageNumber) async {
    if (_pageCache.containsKey(pageNumber)) {
      _lruKeys.remove(pageNumber);
      _lruKeys.add(pageNumber);
      return _pageCache[pageNumber];
    }
    if (_pendingRenders.containsKey(pageNumber)) {
      return _pendingRenders[pageNumber];
    }
    if (_document == null) return null;

    final future = () async {
      try {
        if (pageNumber < 1 || pageNumber > _document!.pagesCount) return null;
        final page = await _document!.getPage(pageNumber);
        final img = await page.render(
          width: page.width * 2.2,
          height: page.height * 2.2,
          format: PdfPageImageFormat.jpeg,
          backgroundColor: '#FFFFFF',
          quality: 90,
        );
        await page.close();
        if (img != null) {
          _pageCache[pageNumber] = img.bytes;
          _lruKeys.add(pageNumber);
          while (_lruKeys.length > _maxCacheSize) {
            final oldest = _lruKeys.removeAt(0);
            _pageCache.remove(oldest);
          }
          return img.bytes;
        }
      } catch (e) {
        debugPrint('Tanya render error p.$pageNumber: $e');
      }
      return null;
    }();

    _pendingRenders[pageNumber] = future;
    try {
      return await future;
    } finally {
      _pendingRenders.remove(pageNumber);
    }
  }

  void _openSectionsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFCFBF8),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'חלקי ספר התניא קדישא',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _primaryColor),
              ),
              const SizedBox(height: 10),
              ...TanyaData.sectionBookmarks.map((b) => ListTile(
                    leading: const Icon(Icons.bookmark_outline, color: _goldColor),
                    title: Text(b.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(b.subtitle, style: const TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () {
                      Navigator.pop(ctx);
                      _jumpToPdfPage(b.pdfPage);
                    },
                  )),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    if (_keepAwake) {
      WakelockPlus.disable().catchError((_) {});
    }
    _pageController.dispose();
    _scrollController.dispose();
    _pageNotifier.dispose();
    _document?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFFAF8F5),
        appBar: AppBar(
          backgroundColor: _primaryColor,
          foregroundColor: Colors.white,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('תניא יומי', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              Text(
                '${ChabadDates.formatHebrewDateFull(_jCal)} • ${_isLeapCycle ? "מחזור מעוברת" : "מחזור פשוטה"}',
                style: const TextStyle(fontSize: 11, color: Colors.white70),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.menu_book),
              tooltip: 'חלקי הספר',
              onPressed: _openSectionsSheet,
            ),
            IconButton(
              icon: const Icon(Icons.calendar_month),
              tooltip: 'שיעור ליום אחר',
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2035),
                );
                if (picked != null && mounted) _setSelectedDate(picked);
              },
            ),
          ],
        ),
        body: _isLoading
            ? _buildLoading()
            : _errorMsg != null
                ? _buildError()
                : Column(
                    children: [
                      ValueListenableBuilder<int>(
                        valueListenable: _pageNotifier,
                        builder: (ctx, curPage, _) {
                          final inTodayRange = curPage >= _portion.pdfPage &&
                              curPage <= (_portion.extraPdfPageEnd ?? _portion.pdfPage);
                          return _buildPortionHeaderCard(inTodayRange);
                        },
                      ),
                      Expanded(child: _buildReader()),
                    ],
                  ),
        bottomNavigationBar: (!_isLoading && _errorMsg == null) ? _buildBottomBar(bottomPad) : null,
      ),
    );
  }

  Widget _buildPortionHeaderCard(bool inTodayRange) {
    final endPage = _portion.extraPdfPageEnd ?? _portion.pdfPage;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _portion.title,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _primaryColor),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'מתחילים ב: ${_portion.openingWords} (עמוד PDF ${_portion.pdfPage}–$endPage)',
                      style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              if (!inTodayRange)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: _goldColor.withValues(alpha: 0.16),
                    foregroundColor: _primaryColor,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                  icon: const Icon(Icons.my_location, size: 14),
                  label: const Text('חזרה לשיעור', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  onPressed: () => _jumpToPdfPage(_portion.pdfPage),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _dayQuickButton('אתמול', () => _setSelectedDate(_selectedDate.subtract(const Duration(days: 1)))),
              const SizedBox(width: 6),
              _dayQuickButton('היום', () => _setSelectedDate(DateTime.now()), highlight: true),
              const SizedBox(width: 6),
              _dayQuickButton('מחר', () => _setSelectedDate(_selectedDate.add(const Duration(days: 1)))),
            ],
          ),
          if (_portion.footnote != null) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _goldColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _portion.footnote!,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: _primaryColor),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dayQuickButton(String label, VoidCallback onTap, {bool highlight = false}) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: highlight ? _primaryColor : const Color(0xFFF3EFE6),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: highlight ? Colors.white : _primaryColor,
          ),
        ),
      ),
    );
  }

  Widget _buildReader() {
    if (widget.isContinuousScroll) {
      return LayoutBuilder(
        builder: (ctx, constraints) {
          _itemExtent = (constraints.maxWidth * 1.50).clamp(420.0, 1100.0);
          return ListView.builder(
            controller: _scrollController,
            cacheExtent: _itemExtent * 1.5,
            itemCount: _totalPages,
            itemExtent: _itemExtent,
            itemBuilder: (ctx, i) => _buildPageWidget(i + 1),
          );
        },
      );
    }

    return PageView.builder(
      controller: _pageController,
      itemCount: _totalPages,
      onPageChanged: (idx) => _pageNotifier.value = idx + 1,
      itemBuilder: (ctx, i) => InteractiveViewer(
        minScale: 1.0,
        maxScale: 4.0,
        child: _buildPageWidget(i + 1),
      ),
    );
  }

  Widget _buildPageWidget(int pageNum) {
    final key = 'tanya_$pageNum';
    return PdfPageTile(
      key: ValueKey(key),
      cacheKey: key,
      getCachedBytes: (_) => _pageCache[pageNum],
      renderPage: () => _renderPdfPage(pageNum),
      debounce: widget.isContinuousScroll,
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: _primaryColor),
            const SizedBox(height: 16),
            Text(
              _downloadProgress > 0 && _downloadProgress < 1
                  ? 'מוריד את ספר התניא (${(_downloadProgress * 100).toStringAsFixed(0)}%)...'
                  : 'פותח ספר תניא...',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            if (_downloadProgress > 0 && _downloadProgress < 1) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(value: _downloadProgress, color: _goldColor),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off, size: 52, color: Colors.redAccent),
            const SizedBox(height: 14),
            Text(_errorMsg!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('נסה שוב'),
              style: ElevatedButton.styleFrom(backgroundColor: _primaryColor, foregroundColor: Colors.white),
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _errorMsg = null;
                  _downloadProgress = 0;
                });
                _initTanya();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(double bottomPad) {
    return Container(
      padding: EdgeInsets.fromLTRB(12, 6, 12, 8 + bottomPad),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: ValueListenableBuilder<int>(
        valueListenable: _pageNotifier,
        builder: (ctx, curPage, _) => SizedBox(
          height: 52,
          child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_right, color: _primaryColor),
              tooltip: 'עמוד קודם',
              onPressed: curPage > 1 ? () => _jumpToPdfPage(curPage - 1) : null,
            ),
            Text(
              'עמ\' $curPage / $_totalPages',
              style: const TextStyle(fontWeight: FontWeight.bold, color: _primaryColor, fontSize: 13),
            ),
            Expanded(
              child: Slider(
                value: curPage.toDouble(),
                min: 1,
                max: _totalPages.toDouble(),
                activeColor: _goldColor,
                inactiveColor: Colors.grey.shade300,
                onChanged: (v) => _jumpToPdfPage(v.round(), animate: false),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_left, color: _primaryColor),
              tooltip: 'עמוד הבא',
              onPressed: curPage < _totalPages ? () => _jumpToPdfPage(curPage + 1) : null,
            ),
          ],
        ),
        ),
      ),
    );
  }
}
