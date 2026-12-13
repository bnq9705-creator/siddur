import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfx/pdfx.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'app_theme.dart';
import 'pdf_manager.dart';
import 'pdf_page_tile.dart';
import 'prayer_engine.dart';
import 'smooth_pdf_reader.dart';
import 'tehillim_screen.dart';
import 'tzedakah_dialog.dart';

class SiddurScreen extends StatefulWidget {
  final bool isInIsrael;
  final bool isWalledCity;
  final DateTime? simulatedDate;
  final bool isBirchotHashacharOnly;
  final bool isContinuousScroll;
  final bool isMincha;
  final bool isDevMode;
  final List<PrayerPage>? customPlaylist;
  final String? customTitle;
  final int initialPage;
  final String? bookmarkKey;

  const SiddurScreen({
    super.key,
    this.isInIsrael = true,
    this.isWalledCity = false,
    this.simulatedDate,
    this.isBirchotHashacharOnly = false,
    this.isContinuousScroll = true,
    this.isMincha = false,
    this.isDevMode = false,
    this.customPlaylist,
    this.customTitle,
    this.initialPage = 0,
    this.bookmarkKey,
  });

  @override
  State<SiddurScreen> createState() => _SiddurScreenState();
}

class _SiddurScreenState extends State<SiddurScreen> {
  static const Color _primaryColor = AppTheme.inkPrimary;
  static const Color _goldColor = AppTheme.accentLeather;

  late List<PrayerPage> _playlist;
  late final ValueNotifier<int> _pageNotifier;
  bool _isLoading = true;
  double _downloadProgress = 0.0;
  String? _loadingStatus;
  String? _errorMsg;
  bool _keepAwake = true;
  int? _resumeCandidateIndex;

  late PageController _pageController;
  late ScrollController _scrollController;
  double _itemExtent = 600.0;

  final Map<String, PdfDocument> _openDocuments = {};
  final Map<String, Future<PdfDocument>> _openingFutures = {};
  final Map<String, Uint8List> _pageCache = {};
  final Map<String, Future<Uint8List?>> _pendingRenders = {};
  final List<String> _lruKeys = [];
  static const int _maxCacheSize = 24;

  @override
  void initState() {
    super.initState();
    _playlist = _buildPlaylist();
    final initial = _playlist.isEmpty ? 0 : widget.initialPage.clamp(0, _playlist.length - 1);
    _pageNotifier = ValueNotifier<int>(initial);
    _pageController = PageController(initialPage: initial);
    _scrollController = ScrollController()..addListener(_onScrollChanged);
    _initSession();
  }

  List<PrayerPage> _buildPlaylist() {
    if (widget.customPlaylist != null && widget.customPlaylist!.isNotEmpty) {
      return widget.customPlaylist!;
    }
    if (widget.isBirchotHashacharOnly) {
      return PrayerEngine.generateBirchotHashacharPlaylist();
    }
    if (widget.isMincha) {
      return PrayerEngine.generateMinchaPlaylist(
        isInIsrael: widget.isInIsrael,
        isWalledCity: widget.isWalledCity,
        simulatedDate: widget.simulatedDate,
      );
    }
    return PrayerEngine.generateShacharitPlaylist(
      isInIsrael: widget.isInIsrael,
      isWalledCity: widget.isWalledCity,
      simulatedDate: widget.simulatedDate,
    );
  }

  Future<void> _initSession() async {
    final prefs = await SharedPreferences.getInstance();
    _keepAwake = prefs.getBool('keepScreenAwake') ?? true;
    if (_keepAwake) {
      try {
        await WakelockPlus.enable();
      } catch (_) {}
    }

    // בדיקת סימניה מהיום אם לא סופק initialPage מפורש
    if (widget.bookmarkKey != null && widget.initialPage == 0) {
      final today = _todayStamp();
      final savedDay = prefs.getString('${widget.bookmarkKey}_day');
      final savedIdx = prefs.getInt('${widget.bookmarkKey}_idx');
      if (savedDay == today && savedIdx != null && savedIdx > 1 && savedIdx < _playlist.length) {
        _resumeCandidateIndex = savedIdx;
      }
    }

    // פתיחת המסמך הראשון בלבד לפני הצגת המסך כדי שייפתח מיידית!
    try {
      if (_playlist.isNotEmpty) {
        final firstAsset = _playlist[_pageNotifier.value].pdfAssetPath;
        if (mounted) {
          setState(() {
            _loadingStatus = 'טוען: ${PdfManager.getFileTitle(firstAsset.split('/').last)}';
          });
        }
        await _ensureDocumentOpen(firstAsset);
      }

      if (!mounted) return;
      setState(() => _isLoading = false);

      // חימום שאר המסמכים המצורפים והעמודים הקרובים ברקע בלי לעכב את עמוד א'
      _prewarmNeighbors(_pageNotifier.value);
      final uniqueAssets = _playlist.map((p) => p.pdfAssetPath).toSet();
      unawaited(_warmUpDocuments(uniqueAssets));

      if (_pageNotifier.value > 0) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _jumpToIndex(_pageNotifier.value, animate: false),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMsg = 'שגיאה בטעינת קבצי התפילה.\nבדוק את החיבור לרשת להשלמת קבצים חסרים:\n$e';
        _isLoading = false;
      });
    }
  }

  Future<void> _warmUpDocuments(Set<String> assets) async {
    for (final asset in assets) {
      if (!mounted) return;
      try {
        await _ensureDocumentOpen(asset);
      } catch (e) {
        debugPrint('Warmup PDF skipped ($asset): $e');
      }
    }
  }

  String _todayStamp() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  Future<void> _saveBookmark(int idx) async {
    if (widget.bookmarkKey == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('${widget.bookmarkKey}_day', _todayStamp());
      await prefs.setInt('${widget.bookmarkKey}_idx', idx);
    } catch (_) {}
  }

  Future<PdfDocument> _ensureDocumentOpen(String assetPath) async {
    final cached = _openDocuments[assetPath];
    if (cached != null) return cached;
    final inFlight = _openingFutures[assetPath];
    if (inFlight != null) return inFlight;

    final future = () async {
      String path = await PdfManager.getPdfPath(
        assetPath,
        onProgress: (p) {
          if (mounted) setState(() => _downloadProgress = p);
        },
      );
      try {
        final doc = await PdfDocument.openFile(path);
        _openDocuments[assetPath] = doc;
        return doc;
      } catch (_) {
        path = await PdfManager.forceReExtractOrDownload(
          assetPath,
          onProgress: (p) {
            if (mounted) setState(() => _downloadProgress = p);
          },
        );
        final doc = await PdfDocument.openFile(path);
        _openDocuments[assetPath] = doc;
        return doc;
      }
    }();

    _openingFutures[assetPath] = future;
    try {
      return await future;
    } finally {
      _openingFutures.remove(assetPath);
    }
  }

  Future<Uint8List?> _renderPage(PrayerPage item) async {
    final key = '${item.pdfAssetPath}::${item.pageNumber}';
    if (_pageCache.containsKey(key)) {
      _lruKeys.remove(key);
      _lruKeys.add(key);
      return _pageCache[key];
    }
    if (_pendingRenders.containsKey(key)) {
      return _pendingRenders[key];
    }

    final future = () async {
      try {
        final doc = await _ensureDocumentOpen(item.pdfAssetPath);
        if (item.pageNumber < 1 || item.pageNumber > doc.pagesCount) {
          debugPrint('Out-of-range PDF page $key (pagesCount=${doc.pagesCount})');
          return null;
        }
        final page = await doc.getPage(item.pageNumber);
        final img = await page.render(
          width: page.width * 2.2,
          height: page.height * 2.2,
          format: PdfPageImageFormat.jpeg,
          backgroundColor: '#FFFFFF',
          quality: 90,
        );
        await page.close();
        if (img != null) {
          _pageCache[key] = img.bytes;
          _lruKeys.add(key);
          while (_lruKeys.length > _maxCacheSize) {
            final oldest = _lruKeys.removeAt(0);
            _pageCache.remove(oldest);
          }
          return img.bytes;
        }
      } catch (e) {
        debugPrint('Siddur render error $key: $e');
      }
      return null;
    }();

    _pendingRenders[key] = future;
    try {
      return await future;
    } finally {
      _pendingRenders.remove(key);
    }
  }

  void _prewarmNeighbors(int curIdx) {
    if (_playlist.isEmpty) return;
    for (final offset in [0, 1, 2, -1]) {
      final i = curIdx + offset;
      if (i >= 0 && i < _playlist.length) {
        final item = _playlist[i];
        final key = '${item.pdfAssetPath}::${item.pageNumber}';
        if (!_pageCache.containsKey(key) && !_pendingRenders.containsKey(key)) {
          unawaited(_renderPage(item));
        }
      }
    }
  }

  void _onScrollChanged() {
    if (!widget.isContinuousScroll || !_scrollController.hasClients || _playlist.isEmpty) return;
    final idx = (_scrollController.offset / _itemExtent).round().clamp(0, _playlist.length - 1);
    if (idx != _pageNotifier.value) {
      _pageNotifier.value = idx;
      _saveBookmark(idx);
      _prewarmNeighbors(idx);
    }
  }

  void _jumpToIndex(int idx, {bool animate = true}) {
    if (_playlist.isEmpty) return;
    final target = idx.clamp(0, _playlist.length - 1);
    final prev = _pageNotifier.value;
    _pageNotifier.value = target;
    if (_resumeCandidateIndex != null) {
      setState(() => _resumeCandidateIndex = null);
    }
    _saveBookmark(target);

    if (widget.isContinuousScroll) {
      if (_scrollController.hasClients) {
        final offset = target * _itemExtent;
        if (animate && (target - prev).abs() <= 2) {
          _scrollController.animateTo(offset, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
        } else {
          _scrollController.jumpTo(offset);
        }
      }
    } else if (_pageController.hasClients) {
      if (animate && (target - prev).abs() <= 2) {
        _pageController.animateToPage(target, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      } else {
        _pageController.jumpToPage(target);
      }
    }
  }

  List<_PlaylistJumpItem> _extractSectionJumps() {
    final jumps = <_PlaylistJumpItem>[];
    String? lastTitle;
    for (int i = 0; i < _playlist.length; i++) {
      final p = _playlist[i];
      final label = p.sectionLabel;
      if (label != null && label.isNotEmpty && label != lastTitle) {
        jumps.add(_PlaylistJumpItem(title: label, index: i));
        lastTitle = label;
      }
    }
    return jumps;
  }

  void _showShortcutsMenu() {
    final jumps = _extractSectionJumps();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.72),
        child: Material(
          color: AppTheme.bgParchment,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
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
            Row(
              children: [
                const Text(
                  'ניווט מהיר בתפילה',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _primaryColor),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _jumpToIndex(0);
                  },
                  child: const Text('להתחלה'),
                ),
              ],
            ),
            const Divider(),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  ...jumps.map((j) {
                    final curIdx = _pageNotifier.value;
                    final isCurrent = j.index <= curIdx &&
                        (jumps.last == j ||
                            jumps[jumps.indexOf(j) + 1].index > curIdx);
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        isCurrent ? Icons.play_arrow_rounded : Icons.bookmark_border,
                        color: isCurrent ? _goldColor : _primaryColor,
                      ),
                      title: Text(
                        j.title,
                        style: TextStyle(
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                          color: _primaryColor,
                        ),
                      ),
                      trailing: Text('עמ\' ${j.index + 1}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                      onTap: () {
                        Navigator.pop(ctx);
                        _jumpToIndex(j.index);
                      },
                    );
                  }),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.menu_book, color: _goldColor),
                    title: const Text('פתח ספר תהילים המלא', style: TextStyle(fontWeight: FontWeight.bold)),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TehillimScreen(
                            simulatedDate: widget.simulatedDate,
                            isContinuousScroll: widget.isContinuousScroll,
                            isDevMode: widget.isDevMode,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
          ),
        ),
      ),
    );
  }

  String _headerTitle() {
    if (widget.customTitle != null && widget.customTitle!.isNotEmpty) {
      return widget.customTitle!;
    }
    if (widget.isBirchotHashacharOnly) return 'ברכות השחר';
    if (widget.isMincha) return 'תפילת מנחה';
    return 'תפילת שחרית';
  }

  @override
  void dispose() {
    if (_keepAwake) {
      WakelockPlus.disable().catchError((_) {});
    }
    _pageController.dispose();
    _scrollController.dispose();
    _pageNotifier.dispose();
    for (final doc in _openDocuments.values) {
      doc.close();
    }
    _openDocuments.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.bgParchment,
        appBar: AppBar(
          backgroundColor: AppTheme.appBarParchment,
          foregroundColor: _primaryColor,
          title: ValueListenableBuilder<int>(
            valueListenable: _pageNotifier,
            builder: (ctx, curIdx, _) {
              final subtitleLabel = _playlist.isNotEmpty ? _playlist[curIdx].sectionLabel : null;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_headerTitle(), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _primaryColor)),
                  if (subtitleLabel != null && subtitleLabel.isNotEmpty)
                    Text(
                      subtitleLabel,
                      style: const TextStyle(fontSize: 11.5, color: AppTheme.inkSecondary),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              );
            },
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.volunteer_activism_outlined),
              tooltip: 'צדקה קודם / באמצע התפילה',
              onPressed: () => showTzedakahDialog(context),
            ),
            IconButton(
              icon: const Icon(Icons.list_alt),
              tooltip: 'ניווט מהיר לקטעים',
              onPressed: _showShortcutsMenu,
            ),
            IconButton(
              icon: const Icon(Icons.help_outline),
              tooltip: 'הדרכה קצרה',
              onPressed: () => _showHelpSheet(context),
            ),
          ],
        ),
        body: _isLoading
            ? _buildLoading()
            : _errorMsg != null
                ? _buildError()
                : Column(
                    children: [
                      if (_resumeCandidateIndex != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          color: _primaryColor.withValues(alpha: 0.08),
                          child: Row(
                            children: [
                              const Icon(Icons.bookmark, size: 17, color: _primaryColor),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'עצרת מוקדם יותר בעמוד ${_resumeCandidateIndex! + 1}',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _primaryColor),
                                ),
                              ),
                              TextButton(
                                onPressed: () => _jumpToIndex(_resumeCandidateIndex!),
                                child: const Text('קפוץ לשם', style: TextStyle(fontWeight: FontWeight.bold)),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, size: 16),
                                onPressed: () => setState(() => _resumeCandidateIndex = null),
                              ),
                            ],
                          ),
                        ),
                      ValueListenableBuilder<int>(
                        valueListenable: _pageNotifier,
                        builder: (ctx, curIdx, _) {
                          final skipHint = _playlist.isNotEmpty ? _playlist[curIdx].skipInstruction : null;
                          if (skipHint == null || skipHint.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: _goldColor.withValues(alpha: 0.18),
                              border: Border(bottom: BorderSide(color: _goldColor.withValues(alpha: 0.4))),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.info_outline, size: 17, color: _primaryColor),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    skipHint,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _primaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      Expanded(child: _buildReader()),
                    ],
                  ),
        bottomNavigationBar: (!_isLoading && _errorMsg == null && _playlist.isNotEmpty)
            ? _buildBottomBar(bottomPad)
            : null,
      ),
    );
  }

  Widget _buildReader() {
    return SmoothPdfReader(
      isContinuousScroll: widget.isContinuousScroll,
      itemCount: _playlist.length,
      scrollController: _scrollController,
      pageController: _pageController,
      onItemExtentResolved: (ext) => _itemExtent = ext,
      onPageChanged: (idx) {
        _pageNotifier.value = idx;
        _saveBookmark(idx);
        _prewarmNeighbors(idx);
      },
      itemBuilder: (ctx, idx, debounce) => _buildPageWidget(_playlist[idx], debounce: debounce),
    );
  }

  Widget _buildPageWidget(PrayerPage item, {bool debounce = false}) {
    final key = '${item.pdfAssetPath}::${item.pageNumber}';
    return PdfPageTile(
      key: ValueKey('$key::${item.fadeTopFraction}::${item.fadeBottomFraction}'),
      cacheKey: key,
      getCachedBytes: (k) => _pageCache[k],
      renderPage: () => _renderPage(item),
      debounce: debounce,
      fadeTopFraction: item.fadeTopFraction,
      fadeBottomFraction: item.fadeBottomFraction,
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
        builder: (ctx, curIdx, _) => SizedBox(
          height: 52,
          child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_right, color: _primaryColor),
              tooltip: 'עמוד קודם',
              onPressed: curIdx > 0 ? () => _jumpToIndex(curIdx - 1) : null,
            ),
            Text(
              '${curIdx + 1} / ${_playlist.length}',
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontWeight: FontWeight.bold, color: _primaryColor, fontSize: 13),
            ),
            if (_playlist.length > 1)
              Expanded(
                child: Slider(
                  value: curIdx.toDouble(),
                  min: 0,
                  max: (_playlist.length - 1).toDouble(),
                  activeColor: _goldColor,
                  inactiveColor: Colors.grey.shade300,
                  onChanged: (v) => _jumpToIndex(v.round(), animate: false),
                ),
              )
            else
              const Spacer(),
            IconButton(
              icon: const Icon(Icons.chevron_left, color: _primaryColor),
              tooltip: 'עמוד הבא',
              onPressed: curIdx < _playlist.length - 1 ? () => _jumpToIndex(curIdx + 1) : null,
            ),
          ],
        ),
        ),
      ),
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
              _loadingStatus ?? 'מכין את דפי התפילה...',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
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
            const Icon(Icons.error_outline, size: 52, color: Colors.redAccent),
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
                _initSession();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showHelpSheet(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => const HelpOverlay(),
    );
  }
}

class _PlaylistJumpItem {
  final String title;
  final int index;
  const _PlaylistJumpItem({required this.title, required this.index});
}

class ZoomablePageWrapper extends StatefulWidget {
  final Widget child;
  const ZoomablePageWrapper({super.key, required this.child});

  @override
  State<ZoomablePageWrapper> createState() => _ZoomablePageWrapperState();
}

class _ZoomablePageWrapperState extends State<ZoomablePageWrapper> {
  final TransformationController _controller = TransformationController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: _controller,
      minScale: 1.0,
      maxScale: 4.0,
      child: widget.child,
    );
  }
}

class HelpOverlay extends StatelessWidget {
  const HelpOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: const Color(0xFFFCFBF8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'התמצאות בסידור החכם',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.inkPrimary),
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('• הסידור מתאים את עצמו אוטומטית לתאריך: ימי שני וחמישי, תחנון או ללא תחנון, ראש חודש, חנוכה, פורים, חוה"מ ותעניות.'),
            SizedBox(height: 8),
            Text('• הפס העליון מתריע מראש בכל מקום שיש לדלג או להוסיף ("יעלה ויבוא", "על הנסים", השלמות ועוד).'),
            SizedBox(height: 8),
            Text('• ניתן לקפוץ לכל קטע בלחיצה על כפתור הרשימה בסרגל העליון, ולהפריש פרוטה לצדקה קודם התפילה.'),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.inkPrimary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('הבנתי'),
          ),
        ],
      ),
    );
  }
}
