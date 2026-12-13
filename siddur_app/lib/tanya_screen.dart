import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kosher_dart/kosher_dart.dart';
import 'package:pdfx/pdfx.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'app_theme.dart';
import 'chabad_dates.dart';
import 'pdf_manager.dart';
import 'pdf_page_tile.dart';
import 'smooth_pdf_reader.dart';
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
  static const Color _primaryColor = AppTheme.inkPrimary;
  static const Color _goldColor = AppTheme.accentLeather;
  static const double _tanyaPageAspect = 425.2 / 637.8;

  late DateTime _selectedDate;
  late JewishCalendar _jCal;
  late TanyaDailyPortion _portion;
  late bool _isLeapCycle;

  bool _onlyRelevantPages = true;
  bool _showBoundaryFade = true;

  PdfDocument? _document;
  int _totalPages = 364;
  late final ValueNotifier<int> _fullBookPageNotifier;
  bool _isLoading = true;
  double _downloadProgress = 0.0;
  String? _errorMsg;
  bool _keepAwake = true;

  late PageController _pageController;
  late ScrollController _scrollController;
  late ScrollController _scopedScrollController;
  double _itemExtent = 600.0;
  final GlobalKey _sheetHeadingKey = GlobalKey();

  final Map<int, Uint8List> _pageCache = {};
  final Map<int, Future<Uint8List?>> _pendingRenders = {};
  final List<int> _lruKeys = [];
  static const int _maxCacheSize = 24;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate ?? DateTime.now();
    _recomputePortion(updateNotifier: false);
    _fullBookPageNotifier = ValueNotifier<int>(_portion.startPdfPage);
    _pageController = PageController(initialPage: (_portion.startPdfPage - 1).clamp(0, _totalPages - 1));
    _scrollController = ScrollController()..addListener(_onFullBookScrollChanged);
    _scopedScrollController = ScrollController();
    _initTanya();
  }

  void _recomputePortion({bool updateNotifier = true}) {
    _jCal = JewishCalendar.fromDateTime(_selectedDate)..inIsrael = true;
    _isLeapCycle = TanyaData.isTanyaLeapCycle(_jCal);
    _portion = TanyaData.getPortionForDate(_jCal);
    if (updateNotifier) {
      _fullBookPageNotifier.value = _portion.startPdfPage;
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

      // טעינה מוקדמת של כל עמודי השיעור של היום למניעת הבהוב
      for (final p in _portion.relevantPdfPages) {
        _renderPdfPage(p);
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_onlyRelevantPages) {
          _scrollToDailyStart();
        } else {
          _jumpToFullBookPage(_portion.startPdfPage, animate: false);
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMsg = 'שגיאה בטעינת ספר התניא.\nוודא חיבור רשת להורדה הראשונית: $e';
        _isLoading = false;
      });
    }
  }

  void _scrollToDailyStart() {
    if (!mounted || !_onlyRelevantPages || !_scopedScrollController.hasClients) return;
    final pos = _scopedScrollController.position;
    if (_portion.startLineTop <= 0.22) {
      _scopedScrollController.jumpTo(0.0);
      return;
    }
    final width = MediaQuery.of(context).size.width;
    final pageHeight = width / _tanyaPageAspect;
    final headerHeight = _sheetHeadingKey.currentContext?.size?.height ?? 68.0;
    // השארת כ-6 שורות רקע מעל שורת ההתחלה של היום (בדומה ל-chabad.fm)
    final target = (headerHeight + (_portion.startLineTop - 0.22) * pageHeight)
        .clamp(0.0, pos.maxScrollExtent);
    _scopedScrollController.jumpTo(target);
  }

  void _setSelectedDate(DateTime date) {
    setState(() {
      _selectedDate = date;
      _onlyRelevantPages = true;
      _recomputePortion();
    });
    for (final p in _portion.relevantPdfPages) {
      _renderPdfPage(p);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToDailyStart());
  }

  void _jumpToFullBookPage(int pdfPage, {bool animate = true}) {
    final target = pdfPage.clamp(1, _totalPages);
    final prev = _fullBookPageNotifier.value;
    _fullBookPageNotifier.value = target;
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

  void _switchToFullBook({int? jumpToPage}) {
    final target = jumpToPage ?? _portion.startPdfPage;
    setState(() {
      _onlyRelevantPages = false;
      _fullBookPageNotifier.value = target.clamp(1, _totalPages);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToFullBookPage(target, animate: false));
  }

  void _switchToDailyPortion() {
    setState(() => _onlyRelevantPages = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToDailyStart());
  }

  void _onFullBookScrollChanged() {
    if (_onlyRelevantPages || !widget.isContinuousScroll || !_scrollController.hasClients) return;
    final page = ((_scrollController.offset / _itemExtent).round() + 1).clamp(1, _totalPages);
    if (page != _fullBookPageNotifier.value) {
      _fullBookPageNotifier.value = page;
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
      builder: (ctx) => Material(
        color: AppTheme.bgParchment,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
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
                      title: Text(b.title, style: const TextStyle(fontWeight: FontWeight.bold, color: _primaryColor)),
                      subtitle: Text(b.subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.inkSecondary)),
                      trailing: const Icon(Icons.chevron_left, color: AppTheme.inkMuted),
                      onTap: () {
                        Navigator.pop(ctx);
                        _switchToFullBook(jumpToPage: b.pdfPage);
                      },
                    )),
              ],
            ),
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
    _scopedScrollController.dispose();
    _fullBookPageNotifier.dispose();
    _document?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _onlyRelevantPages ? Colors.white : AppTheme.bgParchment,
        appBar: AppBar(
          backgroundColor: AppTheme.appBarParchment,
          foregroundColor: _primaryColor,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _onlyRelevantPages ? 'תניא יומי' : 'ספר התניא',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _primaryColor),
              ),
              Text(
                '${ChabadDates.formatHebrewDateFull(_jCal)} • ${_isLeapCycle ? "מעוברת" : "פשוטה"}',
                style: const TextStyle(fontSize: 11, color: AppTheme.inkSecondary),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          actions: [
            if (_onlyRelevantPages)
              IconButton(
                icon: Icon(
                  _showBoundaryFade ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: AppTheme.inkSecondary,
                ),
                tooltip: _showBoundaryFade ? 'בטל אפרור שיעור אתמול/מחר' : 'הצג אפרור שיעור אתמול/מחר',
                onPressed: () => setState(() => _showBoundaryFade = !_showBoundaryFade),
              ),
            IconButton(
              icon: Icon(
                _onlyRelevantPages ? Icons.auto_stories_outlined : Icons.today_outlined,
                color: AppTheme.inkSecondary,
              ),
              tooltip: _onlyRelevantPages ? 'פתח את הספר המלא' : 'חזור לעמודי היום בלבד',
              onPressed: _onlyRelevantPages ? () => _switchToFullBook() : _switchToDailyPortion,
            ),
            IconButton(
              icon: const Icon(Icons.menu_book_outlined, color: AppTheme.inkSecondary),
              tooltip: 'חלקי הספר',
              onPressed: _openSectionsSheet,
            ),
            IconButton(
              icon: const Icon(Icons.calendar_month_outlined, color: AppTheme.inkSecondary),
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
                : (_onlyRelevantPages ? _buildScopedDailySheet(bottomPad) : _buildFullBookReader()),
        bottomNavigationBar: (!_isLoading && _errorMsg == null && !_onlyRelevantPages)
            ? _buildFullBookBottomBar(bottomPad)
            : null,
      ),
    );
  }

  /// תצוגת התניא היומי הממוקדת בסגנון chabad.fm:
  /// עמודי היום בלבד ברצף אנכי לבן נקי, עם שטיפה לבנה-שקופה מדויקת (כולל חיתוך אמצע-שורה) על הטקסט של אתמול ומחר.
  Widget _buildScopedDailySheet(double bottomPad) {
    final pages = _portion.relevantPdfPages;
    return Container(
      color: Colors.white,
      child: InteractiveViewer(
        minScale: 1.0,
        maxScale: 3.5,
        panEnabled: true,
        child: SingleChildScrollView(
          controller: _scopedScrollController,
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCompactSheetHeading(),
              if (_portion.footnote != null)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppTheme.sandCard,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.borderSand),
                  ),
                  child: Text(
                    _portion.footnote!,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _primaryColor),
                  ),
                ),
              for (final pdfPage in pages)
                AspectRatio(
                  aspectRatio: _tanyaPageAspect,
                  child: _buildScopedPageWithFade(pdfPage),
                ),
              _buildDailyFooter(bottomPad),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactSheetHeading() {
    return Container(
      key: _sheetHeadingKey,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: const BoxDecoration(
        color: AppTheme.bgParchment,
        border: Border(bottom: BorderSide(color: AppTheme.borderWarm)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                _portion.title,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _primaryColor),
              ),
              const Spacer(),
              Text(
                '${_portion.relevantPdfPages.length} עמ׳ לשיעור היום',
                style: const TextStyle(fontSize: 11.5, color: AppTheme.inkSecondary),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            _portion.openingWords,
            style: const TextStyle(fontSize: 12.5, color: AppTheme.inkSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildScopedPageWithFade(int pdfPage) {
    final tile = _buildRawPageTile(pdfPage, debounce: false);
    if (!_showBoundaryFade) return tile;

    final fadeStart = pdfPage == _portion.startPdfPage &&
        (_portion.startLineTop > 0.02 || _portion.startXFraction < 0.98);
    final fadeEnd = pdfPage == _portion.endPdfPage &&
        (_portion.endLineBot < 0.98 || _portion.endXFraction > 0.02);

    if (!fadeStart && !fadeEnd) return tile;

    return Stack(
      fit: StackFit.expand,
      children: [
        tile,
        IgnorePointer(
          child: CustomPaint(
            painter: _TanyaWhiteWashPainter(
              fadeStart: fadeStart,
              startLineTop: _portion.startLineTop,
              startLineBot: _portion.startLineBot,
              startXFraction: _portion.startXFraction,
              fadeEnd: fadeEnd,
              endLineTop: _portion.endLineTop,
              endLineBot: _portion.endLineBot,
              endXFraction: _portion.endXFraction,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDailyFooter(double bottomPad) {
    final prevDate = _selectedDate.subtract(const Duration(days: 1));
    final nextDate = _selectedDate.add(const Duration(days: 1));
    final prevPortion = TanyaData.getPortionForDate(JewishCalendar.fromDateTime(prevDate)..inIsrael = true);
    final nextPortion = TanyaData.getPortionForDate(JewishCalendar.fromDateTime(nextDate)..inIsrael = true);
    final now = DateTime.now();
    final isToday = _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;

    return Container(
      margin: EdgeInsets.fromLTRB(16, 14, 16, 18 + bottomPad),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.bgParchment,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderWarm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _setSelectedDate(prevDate),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.borderWarm),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('יום קודם', style: TextStyle(fontSize: 10.5, color: AppTheme.inkSecondary)),
                        Text(
                          prevPortion.title.replaceFirst('שיעור תניא יומי • ', ''),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _primaryColor),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => _setSelectedDate(DateTime.now()),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  decoration: BoxDecoration(
                    color: isToday ? _primaryColor : AppTheme.sandCard,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: isToday ? _primaryColor : AppTheme.borderSand),
                  ),
                  child: Text(
                    'היום',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: isToday ? Colors.white : _primaryColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _setSelectedDate(nextDate),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.borderWarm),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('יום הבא', style: TextStyle(fontSize: 10.5, color: AppTheme.inkSecondary)),
                        Text(
                          nextPortion.title.replaceFirst('שיעור תניא יומי • ', ''),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _primaryColor),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: _primaryColor,
              side: const BorderSide(color: AppTheme.borderWarm),
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => _switchToFullBook(),
            child: Text('לעיון בספר התניא המלא ($_totalPages עמ׳)'),
          ),
        ],
      ),
    );
  }

  Widget _buildFullBookReader() {
    return SmoothPdfReader(
      isContinuousScroll: widget.isContinuousScroll,
      itemCount: _totalPages,
      scrollController: _scrollController,
      pageController: _pageController,
      onItemExtentResolved: (ext) => _itemExtent = ext,
      onPageChanged: (idx) {
        _fullBookPageNotifier.value = idx + 1;
        for (final off in [1, 2, -1]) {
          final p = idx + 1 + off;
          if (p >= 1 && p <= _totalPages && !_pageCache.containsKey(p)) {
            _renderPdfPage(p);
          }
        }
      },
      itemBuilder: (ctx, i, debounce) => _buildRawPageTile(i + 1, debounce: debounce),
    );
  }

  Widget _buildRawPageTile(int pdfPage, {required bool debounce}) {
    final key = 'tanya_$pdfPage';
    return PdfPageTile(
      key: ValueKey(key),
      cacheKey: key,
      getCachedBytes: (_) => _pageCache[pdfPage],
      renderPage: () => _renderPdfPage(pdfPage),
      debounce: debounce,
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
                  ? 'טוען את ספר התניא (${(_downloadProgress * 100).toStringAsFixed(0)}%)...'
                  : 'פותח שיעור תניא יומי...',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _primaryColor),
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
            const Icon(Icons.cloud_off, size: 48, color: AppTheme.inkSecondary),
            const SizedBox(height: 14),
            Text(_errorMsg!, textAlign: TextAlign.center, style: const TextStyle(color: _primaryColor)),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _primaryColor, foregroundColor: Colors.white),
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _errorMsg = null;
                  _downloadProgress = 0;
                });
                _initTanya();
              },
              child: const Text('נסה שוב'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullBookBottomBar(double bottomPad) {
    return Container(
      padding: EdgeInsets.fromLTRB(12, 6, 12, 8 + bottomPad),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppTheme.borderWarm)),
      ),
      child: ValueListenableBuilder<int>(
        valueListenable: _fullBookPageNotifier,
        builder: (ctx, curPage, _) {
          final safePage = curPage.clamp(1, _totalPages);
          return SizedBox(
            height: 52,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_right, color: _primaryColor),
                  tooltip: 'עמוד קודם',
                  onPressed: safePage > 1 ? () => _jumpToFullBookPage(safePage - 1) : null,
                ),
                Text(
                  '$safePage / $_totalPages',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontWeight: FontWeight.bold, color: _primaryColor, fontSize: 13),
                ),
                Expanded(
                  child: Slider(
                    value: safePage.toDouble(),
                    min: 1,
                    max: math.max(1, _totalPages).toDouble(),
                    activeColor: _goldColor,
                    inactiveColor: AppTheme.borderWarm,
                    onChanged: (v) => _jumpToFullBookPage(v.round(), animate: false),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_left, color: _primaryColor),
                  tooltip: 'עמוד הבא',
                  onPressed: safePage < _totalPages ? () => _jumpToFullBookPage(safePage + 1) : null,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// צובע שטיפה לבנה-שקופה בצורת L על הטקסט של אתמול/מחר —
/// הופך את הדיו השחור של אתמול ומחר לאפור בהיר ועדין על רקע דף לבן חלק, ללא קווים או תיבות.
class _TanyaWhiteWashPainter extends CustomPainter {
  final bool fadeStart;
  final double startLineTop;
  final double startLineBot;
  final double startXFraction;
  final bool fadeEnd;
  final double endLineTop;
  final double endLineBot;
  final double endXFraction;

  const _TanyaWhiteWashPainter({
    required this.fadeStart,
    required this.startLineTop,
    required this.startLineBot,
    required this.startXFraction,
    required this.fadeEnd,
    required this.endLineTop,
    required this.endLineBot,
    required this.endXFraction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.76)
      ..style = PaintingStyle.fill;

    if (fadeStart) {
      if (startLineTop > 0.01) {
        canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height * startLineTop), paint);
      }
      if (startLineBot > startLineTop && startXFraction < 0.98) {
        final xLeft = size.width * startXFraction;
        canvas.drawRect(
          Rect.fromLTWH(
            xLeft,
            size.height * startLineTop,
            size.width - xLeft,
            size.height * (startLineBot - startLineTop),
          ),
          paint,
        );
      }
    }

    if (fadeEnd) {
      if (endLineBot > endLineTop && endXFraction > 0.02) {
        canvas.drawRect(
          Rect.fromLTWH(
            0,
            size.height * endLineTop,
            size.width * endXFraction,
            size.height * (endLineBot - endLineTop),
          ),
          paint,
        );
      }
      if (endLineBot < 0.98) {
        final yBot = size.height * endLineBot;
        canvas.drawRect(
          Rect.fromLTWH(0, yBot, size.width, size.height - yBot),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TanyaWhiteWashPainter oldDelegate) {
    return fadeStart != oldDelegate.fadeStart ||
        startLineTop != oldDelegate.startLineTop ||
        startLineBot != oldDelegate.startLineBot ||
        startXFraction != oldDelegate.startXFraction ||
        fadeEnd != oldDelegate.fadeEnd ||
        endLineTop != oldDelegate.endLineTop ||
        endLineBot != oldDelegate.endLineBot ||
        endXFraction != oldDelegate.endXFraction;
  }
}
