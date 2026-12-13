import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kosher_dart/kosher_dart.dart';
import 'package:pdfx/pdfx.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'app_theme.dart';
import 'chabad_dates.dart';
import 'pdf_manager.dart';
import 'pdf_page_tile.dart';
import 'personal_chapters_manager.dart';
import 'smooth_pdf_reader.dart';
import 'tehillim_data.dart';

enum TehillimMode {
  byChapter,
  monthly,
  weekly,
  elulTishrei,
  personal,
}

class TehillimScreen extends StatefulWidget {
  final DateTime? simulatedDate;
  final bool isContinuousScroll;
  final bool isDevMode;
  final int? initialChapter;
  final TehillimMode? initialMode;
  final bool autoOpenSelection;
  final VoidCallback? onOpenPersonalChaptersSettings;

  const TehillimScreen({
    super.key,
    this.simulatedDate,
    this.isContinuousScroll = true,
    this.isDevMode = false,
    this.initialChapter,
    this.initialMode,
    this.autoOpenSelection = false,
    this.onOpenPersonalChaptersSettings,
  });

  @override
  State<TehillimScreen> createState() => _TehillimScreenState();
}

class _TehillimScreenState extends State<TehillimScreen> {
  static const Color _primaryColor = AppTheme.inkPrimary;
  static const Color _goldColor = AppTheme.accentLeather;

  late TehillimMode _currentMode;
  late int _selectedChapter;
  late int _selectedMonthDay;
  late int _selectedWeekDay;
  String? _selectedPersonalId;

  List<int> _playlistPages = [];
  final ValueNotifier<int> _pageNotifier = ValueNotifier<int>(0);

  late PageController _pageController;
  late ScrollController _scrollController;
  double _itemExtent = 600.0;

  PdfDocument? _document;
  bool _isLoading = true;
  double _downloadProgress = 0.0;
  String? _errorMsg;
  bool _keepAwake = true;
  bool _isShortMonthCombinedDay29 = false;

  final Map<int, Uint8List> _pageCache = {};
  final Map<int, Future<Uint8List?>> _pendingRenders = {};
  final List<int> _lruKeys = [];
  static const int _maxCacheSize = 24;

  late DateTime _effectiveNow;
  late JewishCalendar _jCal;

  @override
  void initState() {
    super.initState();
    _effectiveNow = widget.simulatedDate ?? DateTime.now();
    _jCal = JewishCalendar.fromDateTime(_effectiveNow)..inIsrael = true;

    _selectedMonthDay = _jCal.getJewishDayOfMonth();
    _selectedWeekDay = _effectiveNow.weekday == DateTime.sunday ? 1 : (_effectiveNow.weekday + 1);
    _selectedChapter = widget.initialChapter ?? 20;

    if (widget.initialMode != null) {
      if (widget.initialMode == TehillimMode.elulTishrei && !isElulTishreiPeriod(_jCal)) {
        _currentMode = TehillimMode.monthly;
      } else {
        _currentMode = widget.initialMode!;
      }
    } else if (widget.initialChapter != null) {
      _currentMode = TehillimMode.byChapter;
    } else {
      _currentMode = TehillimMode.monthly;
    }

    _pageController = PageController(initialPage: 0);
    _scrollController = ScrollController()..addListener(_onScrollChanged);

    _initTehillim();
  }

  Future<void> _initTehillim() async {
    await PersonalChaptersManager.loadSettings();
    final prefs = await SharedPreferences.getInstance();
    _keepAwake = prefs.getBool('keepScreenAwake') ?? true;
    if (_keepAwake) {
      try {
        await WakelockPlus.enable();
      } catch (_) {}
    }

    _rebuildPlaylist(resetIndex: true);

    try {
      String localPath = await PdfManager.getPdfPath(
        'tehillim.pdf',
        onProgress: (p) {
          if (mounted) setState(() => _downloadProgress = p);
        },
      );

      PdfDocument doc;
      try {
        doc = await PdfDocument.openFile(localPath);
      } catch (_) {
        localPath = await PdfManager.forceReExtractOrDownload(
          'tehillim.pdf',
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
        _isLoading = false;
      });
      _prewarmNeighbors(0);

      if (widget.autoOpenSelection) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _openTehillimNestedMenu(initialLevel: _currentMode == TehillimMode.byChapter ? 'books' : null);
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMsg = 'שגיאה בטעינת ספר התהילים.\nוודא חיבור אינטרנט להורדה הראשונית: $e';
        _isLoading = false;
      });
    }
  }

  void _rebuildPlaylist({bool resetIndex = true}) {
    final pages = <int>[];
    bool combinedDay29 = false;

    void addUnique(Iterable<int> pList) {
      for (final p in pList) {
        if (!pages.contains(p)) pages.add(p);
      }
    }

    switch (_currentMode) {
      case TehillimMode.monthly:
        final base = tehillimMap[_selectedMonthDay];
        if (base != null) addUnique(base);
        if (_selectedMonthDay == 29 &&
            _jCal.getJewishDayOfMonth() == 29 &&
            _jCal.getDaysInJewishMonth() == 29) {
          final day30 = tehillimMap[30];
          if (day30 != null) {
            addUnique(day30);
            combinedDay29 = true;
          }
        }
        break;

      case TehillimMode.weekly:
        final wPages = tehillimWeeklyMap[_selectedWeekDay];
        if (wPages != null) addUnique(wPages);
        break;

      case TehillimMode.byChapter:
        final info = tehillimChaptersMap[_selectedChapter];
        if (info != null) addUnique(info.pages);
        break;

      case TehillimMode.elulTishrei:
        final elulChapters = getElulTishreiChapters(_jCal);
        if (elulChapters.isNotEmpty) {
          for (final ch in elulChapters) {
            final info = tehillimChaptersMap[ch];
            if (info != null) addUnique(info.pages);
          }
        } else {
          final info = tehillimChaptersMap[27];
          if (info != null) addUnique(info.pages);
        }
        break;

      case TehillimMode.personal:
        if (_selectedPersonalId != null) {
          final allItems = PersonalChaptersManager.getChapters();
          final found = allItems.where((e) => e.id == _selectedPersonalId).toList();
          if (found.isNotEmpty) {
            for (final ch in found.first.getChaptersForDate(_effectiveNow, _jCal)) {
              final info = tehillimChaptersMap[ch];
              if (info != null) addUnique(info.pages);
            }
          }
        } else {
          final allPages = PersonalChaptersManager.getShacharitPersonalPages(_effectiveNow, _jCal);
          addUnique(allPages);
          if (pages.isEmpty) {
            for (final ch in getRebbeChapters(_effectiveNow, _jCal)) {
              final info = tehillimChaptersMap[ch];
              if (info != null) addUnique(info.pages);
            }
          }
        }
        break;
    }

    if (pages.isEmpty) {
      pages.addAll(tehillimChaptersMap[1]!.pages);
    }

    setState(() {
      _playlistPages = pages;
      _isShortMonthCombinedDay29 = combinedDay29;
      if (resetIndex) {
        _pageNotifier.value = 0;
      } else {
        _pageNotifier.value = _pageNotifier.value.clamp(0, pages.length - 1);
      }
    });

    if (_document != null) {
      _prewarmNeighbors(_pageNotifier.value);
    }

    if (resetIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.isContinuousScroll && _scrollController.hasClients) {
          _scrollController.jumpTo(0);
        } else if (!widget.isContinuousScroll && _pageController.hasClients) {
          _pageController.jumpToPage(0);
        }
      });
    }
  }

  void _prewarmNeighbors(int curIdx) {
    if (_playlistPages.isEmpty || _document == null) return;
    for (final off in [0, 1, 2, -1]) {
      final i = curIdx + off;
      if (i >= 0 && i < _playlistPages.length) {
        final p = _playlistPages[i];
        if (!_pageCache.containsKey(p) && !_pendingRenders.containsKey(p)) {
          unawaited(_renderPdfPage(p));
        }
      }
    }
  }

  void _onScrollChanged() {
    if (!widget.isContinuousScroll || !_scrollController.hasClients || _playlistPages.isEmpty) return;
    final idx = (_scrollController.offset / _itemExtent).round().clamp(0, _playlistPages.length - 1);
    if (idx != _pageNotifier.value) {
      _pageNotifier.value = idx;
      _prewarmNeighbors(idx);
    }
  }

  void _jumpToPlaylistIndex(int idx, {bool animate = true}) {
    if (_playlistPages.isEmpty) return;
    final target = idx.clamp(0, _playlistPages.length - 1);
    final prev = _pageNotifier.value;
    _pageNotifier.value = target;
    _prewarmNeighbors(target);
    if (widget.isContinuousScroll) {
      if (_scrollController.hasClients) {
        final offset = target * _itemExtent;
        if (animate && (target - prev).abs() <= 2) {
          _scrollController.animateTo(
            offset,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        } else {
          _scrollController.jumpTo(offset);
        }
      }
    } else if (_pageController.hasClients) {
      if (animate && (target - prev).abs() <= 2) {
        _pageController.animateToPage(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      } else {
        _pageController.jumpToPage(target);
      }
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
        final pageImg = await page.render(
          width: page.width * 2.2,
          height: page.height * 2.2,
          format: PdfPageImageFormat.jpeg,
          backgroundColor: '#FFFFFF',
          quality: 90,
        );
        await page.close();
        if (pageImg != null) {
          _pageCache[pageNumber] = pageImg.bytes;
          _lruKeys.add(pageNumber);
          while (_lruKeys.length > _maxCacheSize) {
            final oldest = _lruKeys.removeAt(0);
            _pageCache.remove(oldest);
          }
          return pageImg.bytes;
        }
      } catch (e) {
        debugPrint('Tehillim render error p.$pageNumber: $e');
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

  String _modeHeadline() {
    switch (_currentMode) {
      case TehillimMode.monthly:
        final hebDay = ChabadDates.formatDayOfMonthHeb(_selectedMonthDay);
        final chList = List<int>.from(dayToChaptersMap[_selectedMonthDay] ?? const []);
        final combine30 = _selectedMonthDay == 29 &&
            _jCal.getJewishDayOfMonth() == 29 &&
            _jCal.getDaysInJewishMonth() == 29;
        if (combine30) {
          chList.addAll(dayToChaptersMap[30] ?? const []);
        }
        String rangeText = '';
        if (chList.isNotEmpty) {
          final firstHeb = tehillimChaptersMap[chList.first]?.hebrewNumber ?? '${chList.first}';
          final lastHeb = tehillimChaptersMap[chList.last]?.hebrewNumber ?? '${chList.last}';
          rangeText = chList.first == chList.last ? 'פרק $firstHeb' : 'פרקים $firstHeb–$lastHeb';
        }
        return 'חודשי • יום $hebDay${rangeText.isNotEmpty ? ' ($rangeText)' : ''}';
      case TehillimMode.weekly:
        const days = ['', 'ראשון', 'שני', 'שלישי', 'רביעי', 'חמישי', 'שישי', 'שבת'];
        final dayName = days[_selectedWeekDay.clamp(1, 7)];
        return 'שבועי • יום $dayName';
      case TehillimMode.byChapter:
        final info = tehillimChaptersMap[_selectedChapter];
        return 'פרק ${info?.hebrewNumber ?? _selectedChapter} ($_selectedChapter)';
      case TehillimMode.elulTishrei:
        final list = getElulTishreiChapters(_jCal);
        return 'אלול–תשרי (${list.length} פרקים)';
      case TehillimMode.personal:
        if (_selectedPersonalId != null) {
          final found = PersonalChaptersManager.getChapters()
              .where((e) => e.id == _selectedPersonalId)
              .toList();
          if (found.isNotEmpty) {
            final item = found.first;
            final chs = item.getChaptersForDate(_effectiveNow, _jCal);
            final hebList = chs.map((c) => tehillimChaptersMap[c]?.hebrewNumber ?? '$c').join(', ');
            return '${item.name} ($hebList)';
          }
        }
        final rebbeChs = getRebbeChapters(_effectiveNow, _jCal);
        final rebbeHeb = tehillimChaptersMap[rebbeChs.first]?.hebrewNumber ?? '${rebbeChs.first}';
        return 'פרק הרבי ($rebbeHeb) ואישיים';
    }
  }

  /// תפריט בתוך תפריט לבחירת סוג הלימוד והפרקים בתהילים
  void _openTehillimNestedMenu({String? initialLevel}) {
    String? level = initialLevel; // null | 'monthly' | 'personal' | 'books' | 'chapters_grid' | 'weekly'
    int? selectedBookStart;
    int? selectedBookEnd;
    String selectedBookTitle = 'כל הפרקים (א׳–ק״נ)';
    String searchQuery = '';

    const books = [
      (title: 'ספר ראשון', range: 'פרקים א׳–מ״א (1–41)', start: 1, end: 41),
      (title: 'ספר שני', range: 'פרקים מ״ב–ע״ב (42–72)', start: 42, end: 72),
      (title: 'ספר שלישי', range: 'פרקים ע״ג–פ״ט (73–89)', start: 73, end: 89),
      (title: 'ספר רביעי', range: 'פרקים צ׳–ק״ו (90–106)', start: 90, end: 106),
      (title: 'ספר חמישי', range: 'פרקים ק״ז–ק״נ (107–150)', start: 107, end: 150),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final rebbeCh = getRebbeChapters(_effectiveNow, _jCal).first;
          final rebbeHeb = tehillimChaptersMap[rebbeCh]?.hebrewNumber ?? '$rebbeCh';
          final todayMonthHeb = ChabadDates.formatDayOfMonthHeb(_jCal.getJewishDayOfMonth());
          final showElul = isElulTishreiPeriod(_jCal);

          String sheetTitle() {
            switch (level) {
              case 'monthly':
                return 'תהילים חודשי (לפי יום בחודש)';
              case 'personal':
                return 'פרק הרבי ופרקים אישיים';
              case 'books':
                return 'בחירה לפי חמישה ספרי תהילים';
              case 'chapters_grid':
                return selectedBookTitle;
              case 'weekly':
                return 'חלוקה שבועית';
              default:
                return 'בחר מסלול בתהילים';
            }
          }

          void goBack() {
            setModalState(() {
              if (level == 'chapters_grid') {
                level = 'books';
              } else {
                level = null;
              }
            });
          }

          Widget buildRootMenu() {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              children: [
                _nestedMenuTile(
                  title: 'שיעור יומי בחודש',
                  subtitle: 'היום: יום $todayMonthHeb • לבחירת כל יום בחודש (א׳–ל׳)',
                  trailingText: 'א׳–ל׳',
                  isSelected: _currentMode == TehillimMode.monthly,
                  onTap: () => setModalState(() => level = 'monthly'),
                ),
                const SizedBox(height: 8),
                _nestedMenuTile(
                  title: 'פרק הרבי ופרקים אישיים',
                  subtitle: 'פרק הרבי שליט״א ($rebbeHeb) ופרקי בני הבית',
                  trailingText: rebbeHeb,
                  isSelected: _currentMode == TehillimMode.personal,
                  onTap: () => setModalState(() => level = 'personal'),
                ),
                const SizedBox(height: 8),
                _nestedMenuTile(
                  title: 'לפי ספר ופרק (א׳–ק״נ)',
                  subtitle: 'חמשת ספרי תהילים, פרקים נבחרים וחיפוש פרק',
                  trailingText: 'ה׳ ספרים',
                  isSelected: _currentMode == TehillimMode.byChapter,
                  onTap: () => setModalState(() => level = 'books'),
                ),
                const SizedBox(height: 8),
                _nestedMenuTile(
                  title: 'חלוקה שבועית',
                  subtitle: 'ליום ראשון עד שבת לפי חלוקת ימי השבוע',
                  isSelected: _currentMode == TehillimMode.weekly,
                  onTap: () => setModalState(() => level = 'weekly'),
                ),
                if (showElul) ...[
                  const SizedBox(height: 8),
                  _nestedMenuTile(
                    title: 'פרקי אלול–תשרי להיום',
                    subtitle: 'מנהג חב״ד מראש חודש אלול עד יום כיפור (${getElulTishreiChapters(_jCal).length} פרקים)',
                    isSelected: _currentMode == TehillimMode.elulTishrei,
                    onTap: () {
                      setState(() => _currentMode = TehillimMode.elulTishrei);
                      _rebuildPlaylist(resetIndex: true);
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ],
            );
          }

          Widget buildMonthlySubmenu() {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _primaryColor,
                        side: const BorderSide(color: AppTheme.borderSand),
                        backgroundColor: AppTheme.sandCard,
                      ),
                      onPressed: () {
                        setState(() {
                          _currentMode = TehillimMode.monthly;
                          _selectedMonthDay = _jCal.getJewishDayOfMonth();
                        });
                        _rebuildPlaylist(resetIndex: true);
                        Navigator.pop(ctx);
                      },
                      child: Text('פתח שיעור היום (יום $todayMonthHeb)'),
                    ),
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 1.25,
                    ),
                    itemCount: 30,
                    itemBuilder: (_, i) {
                      final d = i + 1;
                      final sel = _currentMode == TehillimMode.monthly && _selectedMonthDay == d;
                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          setState(() {
                            _currentMode = TehillimMode.monthly;
                            _selectedMonthDay = d;
                          });
                          _rebuildPlaylist(resetIndex: true);
                          Navigator.pop(ctx);
                        },
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: sel ? _primaryColor : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: sel ? _primaryColor : AppTheme.borderWarm),
                          ),
                          child: Text(
                            ChabadDates.formatDayOfMonthHeb(d),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: sel ? Colors.white : _primaryColor,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          }

          Widget buildPersonalSubmenu() {
            final items = PersonalChaptersManager.getChapters();
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              children: [
                _nestedMenuTile(
                  title: 'כל הפרקים יחד (פרק הרבי ואישיים)',
                  subtitle: 'רצף הפרקים המוגדר לאמירה בסיום התפילה',
                  isSelected: _currentMode == TehillimMode.personal && _selectedPersonalId == null,
                  onTap: () {
                    setState(() {
                      _currentMode = TehillimMode.personal;
                      _selectedPersonalId = null;
                    });
                    _rebuildPlaylist(resetIndex: true);
                    Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 8),
                ...items.map((item) {
                  final chs = item.getChaptersForDate(_effectiveNow, _jCal);
                  final hebNums = chs.map((c) => tehillimChaptersMap[c]?.hebrewNumber ?? '$c').join(', ');
                  final sel = _currentMode == TehillimMode.personal && _selectedPersonalId == item.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _nestedMenuTile(
                      title: item.name,
                      subtitle: 'פרק להיום: $hebNums (${chs.join(", ")})',
                      trailingText: hebNums,
                      isSelected: sel,
                      onTap: () {
                        setState(() {
                          _currentMode = TehillimMode.personal;
                          _selectedPersonalId = item.id;
                        });
                        _rebuildPlaylist(resetIndex: true);
                        Navigator.pop(ctx);
                      },
                    ),
                  );
                }),
                if (widget.onOpenPersonalChaptersSettings != null) ...[
                  const SizedBox(height: 6),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _primaryColor,
                      side: const BorderSide(color: AppTheme.borderWarm),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      widget.onOpenPersonalChaptersSettings!();
                    },
                    child: const Text('ניהול והוספת פרקים אישיים'),
                  ),
                ],
              ],
            );
          }

          Widget buildBooksSubmenu() {
            const popular = [20, 23, 27, 91, 100, 121, 130, 145];
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              children: [
                const Text(
                  'קפיצה מהירה לפרקים נבחרים',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.inkSecondary),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final ch in popular)
                      ActionChip(
                        backgroundColor: AppTheme.sandCard,
                        label: Text(
                          'פרק ${tehillimChaptersMap[ch]?.hebrewNumber ?? ch}',
                          style: const TextStyle(color: _primaryColor, fontWeight: FontWeight.w600, fontSize: 12),
                        ),
                        onPressed: () {
                          setState(() {
                            _currentMode = TehillimMode.byChapter;
                            _selectedChapter = ch;
                          });
                          _rebuildPlaylist(resetIndex: true);
                          Navigator.pop(ctx);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                _nestedMenuTile(
                  title: 'כל הפרקים (חיפוש לפי שם או מספר)',
                  subtitle: 'א׳–ק״נ (1–150)',
                  onTap: () => setModalState(() {
                    selectedBookStart = 1;
                    selectedBookEnd = 150;
                    selectedBookTitle = 'כל הפרקים (א׳–ק״נ)';
                    searchQuery = '';
                    level = 'chapters_grid';
                  }),
                ),
                const SizedBox(height: 8),
                for (final b in books) ...[
                  _nestedMenuTile(
                    title: b.title,
                    subtitle: b.range,
                    onTap: () => setModalState(() {
                      selectedBookStart = b.start;
                      selectedBookEnd = b.end;
                      selectedBookTitle = '${b.title} (${b.range})';
                      searchQuery = '';
                      level = 'chapters_grid';
                    }),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            );
          }

          Widget buildChaptersGrid() {
            final start = selectedBookStart ?? 1;
            final end = selectedBookEnd ?? 150;
            final entries = tehillimChaptersMap.values.where((info) {
              if (info.chapter < start || info.chapter > end) return false;
              if (searchQuery.trim().isEmpty) return true;
              final q = searchQuery.trim();
              return info.chapter.toString().contains(q) ||
                  info.hebrewNumber.replaceAll('"', '').replaceAll("'", '').contains(
                        q.replaceAll('"', '').replaceAll("'", ''),
                      );
            }).toList();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    textDirection: TextDirection.rtl,
                    decoration: InputDecoration(
                      hintText: 'חפש לפי אותיות או מספר (למשל: קכה, 20, צא)...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppTheme.borderWarm),
                      ),
                    ),
                    onChanged: (v) => setModalState(() => searchQuery = v),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 1.55,
                    ),
                    itemCount: entries.length,
                    itemBuilder: (_, i) {
                      final info = entries[i];
                      final sel = _currentMode == TehillimMode.byChapter && _selectedChapter == info.chapter;
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          setState(() {
                            _currentMode = TehillimMode.byChapter;
                            _selectedChapter = info.chapter;
                          });
                          _rebuildPlaylist(resetIndex: true);
                          Navigator.pop(ctx);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: sel ? _primaryColor : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: sel ? _primaryColor : AppTheme.borderWarm),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                info.hebrewNumber,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: sel ? Colors.white : _primaryColor,
                                ),
                              ),
                              Text(
                                '${info.chapter}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: sel ? Colors.white70 : AppTheme.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          }

          Widget buildWeeklySubmenu() {
            const dayNames = ['ראשון', 'שני', 'שלישי', 'רביעי', 'חמישי', 'שישי', 'שבת'];
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              itemCount: 7,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final d = i + 1;
                final sel = _currentMode == TehillimMode.weekly && _selectedWeekDay == d;
                return _nestedMenuTile(
                  title: 'יום ${dayNames[i]}',
                  subtitle: 'סדר תהילים ליום ${dayNames[i]} בשבוע',
                  isSelected: sel,
                  onTap: () {
                    setState(() {
                      _currentMode = TehillimMode.weekly;
                      _selectedWeekDay = d;
                    });
                    _rebuildPlaylist(resetIndex: true);
                    Navigator.pop(ctx);
                  },
                );
              },
            );
          }

          Widget content() {
            switch (level) {
              case 'monthly':
                return buildMonthlySubmenu();
              case 'personal':
                return buildPersonalSubmenu();
              case 'books':
                return buildBooksSubmenu();
              case 'chapters_grid':
                return buildChaptersGrid();
              case 'weekly':
                return buildWeeklySubmenu();
              default:
                return buildRootMenu();
            }
          }

          return Directionality(
            textDirection: TextDirection.rtl,
            child: Material(
              color: AppTheme.bgParchment,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * 0.78,
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.borderSand,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                      child: Row(
                        children: [
                          if (level != null)
                            IconButton(
                              icon: const Icon(Icons.arrow_forward, color: _primaryColor),
                              tooltip: 'חזרה לתפריט הראשי',
                              onPressed: goBack,
                            )
                          else
                            const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              sheetTitle(),
                              style: const TextStyle(
                                fontSize: 17.5,
                                fontWeight: FontWeight.bold,
                                color: _primaryColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: AppTheme.inkSecondary),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    const SizedBox(height: 8),
                    Expanded(child: content()),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _nestedMenuTile({
    required String title,
    required String subtitle,
    String? trailingText,
    bool isSelected = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.sandCard : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? _goldColor : AppTheme.borderWarm,
            width: isSelected ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _primaryColor),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: AppTheme.inkSecondary),
                  ),
                ],
              ),
            ),
            if (trailingText != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.bgParchment,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.borderWarm),
                ),
                child: Text(
                  trailingText,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: _goldColor),
                ),
              ),
            ],
            const SizedBox(width: 6),
            const Icon(Icons.chevron_left, color: AppTheme.inkMuted),
          ],
        ),
      ),
    );
  }

  void _showReportErrorDialog() {
    final controller = TextEditingController();
    final idx = _pageNotifier.value;
    final pageNum = (_playlistPages.isNotEmpty && idx < _playlistPages.length) ? _playlistPages[idx] : 0;
    final contactEmail = PdfManager.config.dedication.contactEmail.isNotEmpty
        ? PdfManager.config.dedication.contactEmail
        : 'siddurth770@gmail.com';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('דיווח על טעות בעמוד תהילים'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('מצב: ${_modeHeadline()}\nעמוד PDF: $pageNum', style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              maxLines: 3,
              textDirection: TextDirection.rtl,
              decoration: const InputDecoration(
                hintText: 'תאר בקצרה את הבעיה...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('ביטול')),
          ElevatedButton.icon(
            icon: const Icon(Icons.send, size: 16),
            label: const Text('שלח במייל'),
            onPressed: () async {
              final body =
                  'דיווח תהילים — ${_modeHeadline()}, עמוד PDF $pageNum\n\nתיאור: ${controller.text.trim()}';
              final uri = Uri(
                scheme: 'mailto',
                path: contactEmail,
                query: 'subject=${Uri.encodeComponent("דיווח שגיאה בתהילים")}&body=${Uri.encodeComponent(body)}',
              );
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri);
              } else {
                await Clipboard.setData(ClipboardData(text: '$contactEmail\n\n$body'));
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('פרטי הדיווח וכתובת המייל הועתקו ללוח')),
                  );
                }
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
        ],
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
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.bgParchment,
        appBar: AppBar(
          backgroundColor: AppTheme.appBarParchment,
          foregroundColor: _primaryColor,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('תהילים', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _primaryColor)),
              Text(
                _modeHeadline(),
                style: const TextStyle(fontSize: 11, color: AppTheme.inkSecondary),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.tune),
              tooltip: 'בחירת מסלול ופרקים',
              onPressed: () => _openTehillimNestedMenu(),
            ),
            IconButton(
              icon: const Icon(Icons.flag_outlined),
              tooltip: 'דיווח טעות',
              onPressed: _showReportErrorDialog,
            ),
          ],
        ),
        body: _isLoading
            ? _buildLoadingView()
            : _errorMsg != null
                ? _buildErrorView()
                : Column(
                    children: [
                      _buildCompactSelectorBar(),
                      if (_isShortMonthCombinedDay29)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          color: _goldColor.withValues(alpha: 0.18),
                          child: const Text(
                            'חודש בן כ"ט ימים: צורף אוטומטית גם תהילים של יום ל׳',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _primaryColor,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      Expanded(child: _buildPdfBody()),
                    ],
                  ),
        bottomNavigationBar: (!_isLoading && _errorMsg == null && _playlistPages.isNotEmpty)
            ? _buildBottomBar(bottomPadding)
            : null,
      ),
    );
  }

  Widget _buildCompactSelectorBar() {
    final canStep = _currentMode == TehillimMode.monthly ||
        _currentMode == TehillimMode.byChapter ||
        _currentMode == TehillimMode.weekly;

    void stepDelta(int delta) {
      setState(() {
        if (_currentMode == TehillimMode.monthly) {
          _selectedMonthDay = ((_selectedMonthDay - 1 + delta) % 30 + 30) % 30 + 1;
        } else if (_currentMode == TehillimMode.weekly) {
          _selectedWeekDay = ((_selectedWeekDay - 1 + delta) % 7 + 7) % 7 + 1;
        } else if (_currentMode == TehillimMode.byChapter) {
          _selectedChapter = ((_selectedChapter - 1 + delta) % 150 + 150) % 150 + 1;
        }
      });
      _rebuildPlaylist(resetIndex: true);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: const BoxDecoration(
        color: AppTheme.bgParchment,
        border: Border(bottom: BorderSide(color: AppTheme.borderWarm)),
      ),
      child: Row(
        children: [
          if (canStep)
            InkWell(
              onTap: () => stepDelta(-1),
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.chevron_right, size: 20, color: _primaryColor),
              ),
            ),
          Expanded(
            child: InkWell(
              onTap: () => _openTehillimNestedMenu(),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.borderWarm),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _modeHeadline(),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: _primaryColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'בחירה ▾',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _goldColor),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (canStep)
            InkWell(
              onTap: () => stepDelta(1),
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.chevron_left, size: 20, color: _primaryColor),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLoadingView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: _primaryColor),
            const SizedBox(height: 18),
            Text(
              _downloadProgress > 0 && _downloadProgress < 1
                  ? 'מוריד את ספר התהילים (${(_downloadProgress * 100).toStringAsFixed(0)}%)...'
                  : 'פותח ספר תהילים...',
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

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off, size: 52, color: Colors.redAccent),
            const SizedBox(height: 14),
            Text(
              _errorMsg!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 18),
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
                _initTehillim();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPdfBody() {
    return SmoothPdfReader(
      isContinuousScroll: widget.isContinuousScroll,
      itemCount: _playlistPages.length,
      scrollController: _scrollController,
      pageController: _pageController,
      onItemExtentResolved: (ext) => _itemExtent = ext,
      onPageChanged: (idx) {
        _pageNotifier.value = idx;
        _prewarmNeighbors(idx);
      },
      itemBuilder: (ctx, idx, debounce) => _buildPageWidget(_playlistPages[idx], debounce: debounce),
    );
  }

  Widget _buildPageWidget(int pageNumber, {bool debounce = false}) {
    final key = 'tehillim_$pageNumber';
    return PdfPageTile(
      key: ValueKey(key),
      cacheKey: key,
      getCachedBytes: (_) => _pageCache[pageNumber],
      renderPage: () => _renderPdfPage(pageNumber),
      debounce: debounce,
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
                onPressed: curIdx > 0 ? () => _jumpToPlaylistIndex(curIdx - 1) : null,
              ),
              Text(
                '${curIdx + 1} / ${_playlistPages.length}',
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontWeight: FontWeight.bold, color: _primaryColor, fontSize: 13),
              ),
              if (_playlistPages.length > 1)
                Expanded(
                  child: Slider(
                    value: curIdx.toDouble(),
                    min: 0,
                    max: (_playlistPages.length - 1).toDouble(),
                    activeColor: _goldColor,
                    inactiveColor: Colors.grey.shade300,
                    onChanged: (v) => _jumpToPlaylistIndex(v.round(), animate: false),
                  ),
                )
              else
                const Spacer(),
              IconButton(
                icon: const Icon(Icons.chevron_left, color: _primaryColor),
                tooltip: 'עמוד הבא',
                onPressed: curIdx < _playlistPages.length - 1
                    ? () => _jumpToPlaylistIndex(curIdx + 1)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
