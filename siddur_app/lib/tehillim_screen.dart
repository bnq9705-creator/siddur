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

  const TehillimScreen({
    super.key,
    this.simulatedDate,
    this.isContinuousScroll = true,
    this.isDevMode = false,
    this.initialChapter,
    this.initialMode,
    this.autoOpenSelection = false,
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
  bool _isMenuExpanded = true;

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
      _currentMode = widget.initialMode!;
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
      } catch (openErr) {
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

      if (widget.autoOpenSelection) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _currentMode == TehillimMode.byChapter) {
            _openFullChapterPicker();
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
        // תיקון מרכזי: בחודש בן 29 יום אומרים ביום כ"ט גם את שיעור יום ל'!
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
          // מחוץ לאלול-תשרי מציג ברירת מחדל "לדוד ה' אורי" (כ"ז) + כ'
          for (final ch in [27]) {
            final info = tehillimChaptersMap[ch];
            if (info != null) addUnique(info.pages);
          }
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
            final rebbeChapters = getRebbeChapters(_effectiveNow, _jCal);
            for (final ch in rebbeChapters) {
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

  void _onScrollChanged() {
    if (!widget.isContinuousScroll || !_scrollController.hasClients || _playlistPages.isEmpty) return;
    final idx = (_scrollController.offset / _itemExtent).round().clamp(0, _playlistPages.length - 1);
    if (idx != _pageNotifier.value) {
      _pageNotifier.value = idx;
    }
  }

  void _jumpToPlaylistIndex(int idx, {bool animate = true}) {
    if (_playlistPages.isEmpty) return;
    final target = idx.clamp(0, _playlistPages.length - 1);
    final prev = _pageNotifier.value;
    _pageNotifier.value = target;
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
        final chList = dayToChaptersMap[_selectedMonthDay];
        final rangeText = (chList != null && chList.isNotEmpty)
            ? 'פרקים ${tehillimChaptersMap[chList.first]?.hebrewNumber ?? chList.first}–${tehillimChaptersMap[chList.last]?.hebrewNumber ?? chList.last}'
            : '';
        return 'תהילים חודשי • יום $hebDay${rangeText.isNotEmpty ? ' ($rangeText)' : ''}';
      case TehillimMode.weekly:
        const days = ['', 'ראשון', 'שני', 'שלישי', 'רביעי', 'חמישי', 'שישי', 'שבת'];
        final dayName = days[_selectedWeekDay.clamp(1, 7)];
        return 'תהילים יומי בשבוע • יום $dayName';
      case TehillimMode.byChapter:
        final info = tehillimChaptersMap[_selectedChapter];
        return 'תהילים פרק ${info?.hebrewNumber ?? _selectedChapter}';
      case TehillimMode.elulTishrei:
        final list = getElulTishreiChapters(_jCal);
        if (list.isEmpty) {
          return 'תהילים אלול–תשרי (מזמור לדוד ה׳ אורי)';
        }
        return 'פרקי אלול–תשרי להיום (${list.length} פרקים)';
      case TehillimMode.personal:
        if (_selectedPersonalId != null) {
          final found = PersonalChaptersManager.getChapters()
              .where((e) => e.id == _selectedPersonalId)
              .toList();
          if (found.isNotEmpty) {
            final item = found.first;
            final chs = item.getChaptersForDate(_effectiveNow, _jCal);
            return '${item.name} (פרק ${chs.join(", ")})';
          }
        }
        return 'פרקים אישיים ותהילים לרבי';
    }
  }

  void _openFullChapterPicker() {
    String searchQuery = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final entries = tehillimChaptersMap.values.where((info) {
            if (searchQuery.trim().isEmpty) return true;
            final q = searchQuery.trim();
            return info.chapter.toString().contains(q) ||
                info.hebrewNumber.replaceAll('"', '').replaceAll("'", '').contains(
                      q.replaceAll('"', '').replaceAll("'", ''),
                    );
          }).toList();

          return Container(
            height: MediaQuery.of(ctx).size.height * 0.78,
            decoration: const BoxDecoration(
              color: Color(0xFFFCFBF8),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Row(
                    children: [
                      const Text(
                        'בחירת פרק תהילים (א׳–ק״נ)',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _primaryColor),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    textDirection: TextDirection.rtl,
                    decoration: InputDecoration(
                      hintText: 'חפש לפי אותיות או מספר (למשל: כ, 20, כג, צא)...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                    onChanged: (v) => setModalState(() => searchQuery = v),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(14),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 1.55,
                    ),
                    itemCount: entries.length,
                    itemBuilder: (ctx, i) {
                      final info = entries[i];
                      final isSelected = _currentMode == TehillimMode.byChapter &&
                          _selectedChapter == info.chapter;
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
                            color: isSelected ? _primaryColor : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? _primaryColor : const Color(0xFFE0D7C6),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                info.hebrewNumber,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: isSelected ? Colors.white : _primaryColor,
                                ),
                              ),
                              Text(
                                '${info.chapter}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isSelected ? Colors.white70 : Colors.grey.shade600,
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
            ),
          );
        },
      ),
    );
  }

  void _showReportErrorDialog() {
    final controller = TextEditingController();
    final idx = _pageNotifier.value;
    final pageNum = (_playlistPages.isNotEmpty && idx < _playlistPages.length) ? _playlistPages[idx] : 0;
    final contactEmail = PdfManager.config.dedication.contactEmail.isNotEmpty
        ? PdfManager.config.dedication.contactEmail
        : 'kokiyechi@gmail.com';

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
              icon: Icon(_isMenuExpanded ? Icons.expand_less : Icons.tune),
              tooltip: 'אפשרויות בחירה',
              onPressed: () => setState(() => _isMenuExpanded = !_isMenuExpanded),
            ),
            IconButton(
              icon: const Icon(Icons.search),
              tooltip: 'בחירת פרק 1–150',
              onPressed: _openFullChapterPicker,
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
                      if (_isMenuExpanded) _buildTopControlStrip(),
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

  Widget _buildTopControlStrip() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                _modeChip('יומי בחודש', TehillimMode.monthly, Icons.calendar_today),
                const SizedBox(width: 8),
                _modeChip('לפי פרק', TehillimMode.byChapter, Icons.menu_book),
                const SizedBox(width: 8),
                _modeChip('אישיים והרבי', TehillimMode.personal, Icons.person_outline),
                const SizedBox(width: 8),
                _modeChip('שבועי', TehillimMode.weekly, Icons.date_range),
                const SizedBox(width: 8),
                _modeChip('אלול–תשרי', TehillimMode.elulTishrei, Icons.star_border),
              ],
            ),
          ),
          _buildSubSelectorBar(),
        ],
      ),
    );
  }

  Widget _modeChip(String label, TehillimMode mode, IconData icon) {
    final selected = _currentMode == mode;
    return ChoiceChip(
      avatar: Icon(icon, size: 15, color: selected ? Colors.white : _primaryColor),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          color: selected ? Colors.white : _primaryColor,
        ),
      ),
      selected: selected,
      selectedColor: _primaryColor,
      backgroundColor: const Color(0xFFF3EFE6),
      onSelected: (_) {
        setState(() {
          _currentMode = mode;
          if (mode != TehillimMode.personal) _selectedPersonalId = null;
        });
        _rebuildPlaylist(resetIndex: true);
      },
    );
  }

  Widget _buildSubSelectorBar() {
    switch (_currentMode) {
      case TehillimMode.monthly:
        return SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(right: 12, left: 12, bottom: 8),
            itemCount: 30,
            separatorBuilder: (context, index) => const SizedBox(width: 6),
            itemBuilder: (ctx, i) {
              final d = i + 1;
              final selected = _selectedMonthDay == d;
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  setState(() => _selectedMonthDay = d);
                  _rebuildPlaylist(resetIndex: true);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? _goldColor : const Color(0xFFF6F4EE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    ChabadDates.formatDayOfMonthHeb(d),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: selected ? Colors.white : _primaryColor,
                    ),
                  ),
                ),
              );
            },
          ),
        );

      case TehillimMode.weekly:
        const dayNames = ['א׳', 'ב׳', 'ג׳', 'ד׳', 'ה׳', 'ו׳', 'שבת'];
        return SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(right: 12, left: 12, bottom: 8),
            itemCount: 7,
            separatorBuilder: (context, index) => const SizedBox(width: 6),
            itemBuilder: (ctx, i) {
              final d = i + 1;
              final selected = _selectedWeekDay == d;
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  setState(() => _selectedWeekDay = d);
                  _rebuildPlaylist(resetIndex: true);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? _goldColor : const Color(0xFFF6F4EE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'יום ${dayNames[i]}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: selected ? Colors.white : _primaryColor,
                    ),
                  ),
                ),
              );
            },
          ),
        );

      case TehillimMode.byChapter:
        const popularChapters = [1, 20, 23, 27, 91, 100, 119, 121, 130, 145, 150];
        return SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(right: 12, left: 12, bottom: 8),
            children: [
              InkWell(
                onTap: _openFullChapterPicker,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  margin: const EdgeInsets.only(left: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.apps, size: 14, color: _primaryColor),
                      SizedBox(width: 4),
                      Text('כל הפרקים', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _primaryColor)),
                    ],
                  ),
                ),
              ),
              ...popularChapters.map((ch) {
                final selected = _selectedChapter == ch;
                final heb = tehillimChaptersMap[ch]?.hebrewNumber ?? '$ch';
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      setState(() => _selectedChapter = ch);
                      _rebuildPlaylist(resetIndex: true);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? _goldColor : const Color(0xFFF6F4EE),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'פרק $heb',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: selected ? Colors.white : _primaryColor,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );

      case TehillimMode.personal:
        final items = PersonalChaptersManager.getChapters();
        return SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(right: 12, left: 12, bottom: 8),
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    setState(() => _selectedPersonalId = null);
                    _rebuildPlaylist(resetIndex: true);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _selectedPersonalId == null ? _goldColor : const Color(0xFFF6F4EE),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'כל הפרקים יחד',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _selectedPersonalId == null ? Colors.white : _primaryColor,
                      ),
                    ),
                  ),
                ),
              ),
              ...items.map((item) {
                final selected = _selectedPersonalId == item.id;
                final chs = item.getChaptersForDate(_effectiveNow, _jCal);
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      setState(() => _selectedPersonalId = item.id);
                      _rebuildPlaylist(resetIndex: true);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? _goldColor : const Color(0xFFF6F4EE),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${item.name} (${chs.join("+")})',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: selected ? Colors.white : _primaryColor,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );

      case TehillimMode.elulTishrei:
        return const SizedBox.shrink();
    }
  }

  Widget _buildPdfBody() {
    if (widget.isContinuousScroll) {
      return LayoutBuilder(
        builder: (ctx, constraints) {
          _itemExtent = (constraints.maxWidth * 1.50).clamp(420.0, 1100.0);
          return ListView.builder(
            controller: _scrollController,
            cacheExtent: _itemExtent * 1.5,
            itemCount: _playlistPages.length,
            itemExtent: _itemExtent,
            itemBuilder: (ctx, idx) => _buildPageWidget(_playlistPages[idx]),
          );
        },
      );
    }

    return PageView.builder(
      controller: _pageController,
      itemCount: _playlistPages.length,
      onPageChanged: (idx) => _pageNotifier.value = idx,
      itemBuilder: (ctx, idx) => _ZoomableTehillimPage(
        child: _buildPageWidget(_playlistPages[idx]),
      ),
    );
  }

  Widget _buildPageWidget(int pageNumber) {
    final key = 'tehillim_$pageNumber';
    return PdfPageTile(
      key: ValueKey(key),
      cacheKey: key,
      getCachedBytes: (_) => _pageCache[pageNumber],
      renderPage: () => _renderPdfPage(pageNumber),
      debounce: widget.isContinuousScroll,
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

class _ZoomableTehillimPage extends StatefulWidget {
  final Widget child;
  const _ZoomableTehillimPage({required this.child});

  @override
  State<_ZoomableTehillimPage> createState() => _ZoomableTehillimPageState();
}

class _ZoomableTehillimPageState extends State<_ZoomableTehillimPage>
    with SingleTickerProviderStateMixin {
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
