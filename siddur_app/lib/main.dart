import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kosher_dart/kosher_dart.dart';
import 'package:pdfx/pdfx.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_screen.dart';
import 'chabad_dates.dart';
import 'compass_screen.dart';
import 'firebase_options.dart';
import 'misc_screen.dart';
import 'notification_service.dart';
import 'parashot_data.dart';
import 'pdf_manager.dart';
import 'personal_chapters_manager.dart';
import 'prayer_engine.dart';
import 'siddur_catalog.dart';
import 'siddur_index_screen.dart';
import 'siddur_screen.dart';
import 'tanya_data.dart';
import 'tanya_screen.dart';
import 'tehillim_screen.dart';
import 'tzedakah_dialog.dart';
import 'zmanim_screen.dart';
import 'zmanim_service.dart';

bool isFirebaseAvailable = true;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ZmanimService.ensureTimeZonesInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    isFirebaseAvailable = false;
    debugPrint('Firebase initialization failed/skipped: $e');
  }

  await PersonalChaptersManager.loadSettings();
  await PdfManager.loadCachedConfig();
  await NotificationService.init();

  PdfManager.startBackgroundDownloadQueue();
  unawaited(NotificationService.rescheduleAll());

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'תהלת ה\'',
      theme: ThemeData(
        primaryColor: const Color(0xFF1A237E),
        scaffoldBackgroundColor: const Color(0xFFFAF8F5),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1A237E),
          primary: const Color(0xFF1A237E),
          secondary: const Color(0xFFC5A059),
          surface: const Color(0xFFFAF8F5),
        ),
        useMaterial3: true,
      ),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const SiddurHomePage(),
    );
  }
}

class SiddurHomePage extends StatefulWidget {
  const SiddurHomePage({super.key});

  @override
  State<SiddurHomePage> createState() => _SiddurHomePageState();
}

class _SiddurHomePageState extends State<SiddurHomePage> {
  static const Color _primaryColor = Color(0xFF1A237E);
  static const Color _goldColor = Color(0xFFC5A059);

  bool isInIsrael = true;
  bool isContinuousScroll = true;
  bool keepScreenAwake = true;
  bool _isDeveloperModeEnabled = false;
  int _logoTapCount = 0;
  DateTime? testDate;
  bool _isAppLocked = false;
  String? _lockMessage;
  String? _storeUrl;

  ZmanimCity? _selectedCity;
  DailyZmanimReport? _todayZmanim;
  NotificationSettingsState _notifState = const NotificationSettingsState();

  @override
  void initState() {
    super.initState();
    _loadPreferences();
    _checkRemoteGateAndRefresh();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final savedIsrael = prefs.getBool('isInIsrael') ?? true;
    final savedScroll = prefs.getBool('isContinuousScroll') ?? true;
    final savedAwake = prefs.getBool('keepScreenAwake') ?? true;
    final savedDev = prefs.getBool('isDeveloperModeEnabled') ?? false;
    final city = await ZmanimService.getSelectedCity(defaultIsrael: savedIsrael);
    final notif = await NotificationService.loadSettings();

    final effectiveNow = testDate ?? DateTime.now();

    if (!mounted) return;
    setState(() {
      isInIsrael = savedIsrael;
      isContinuousScroll = savedScroll;
      keepScreenAwake = savedAwake;
      _isDeveloperModeEnabled = savedDev;
      _selectedCity = city;
      _todayZmanim = null;
      _notifState = notif;
    });

    final liveReport = await ZmanimService.getZmanimForDate(city, effectiveNow);
    if (!mounted) return;
    setState(() => _todayZmanim = liveReport);
  }

  Future<void> _refreshZmanimOnly() async {
    final city = _selectedCity ?? ZmanimService.defaultCity(isInIsrael: isInIsrael);
    final effectiveNow = testDate ?? DateTime.now();
    if (mounted) setState(() => _todayZmanim = null);
    final live = await ZmanimService.getZmanimForDate(city, effectiveNow);
    if (mounted) setState(() => _todayZmanim = live);
  }

  Future<void> _checkRemoteGateAndRefresh() async {
    await PdfManager.fetchManifest(forceRefresh: true);
    if (!mounted) return;
    if (PdfManager.isAppDisabled()) {
      setState(() {
        _isAppLocked = true;
        _lockMessage = PdfManager.getDisableMessage();
        _storeUrl = PdfManager.getStoreUrl();
      });
      return;
    }
    if (PdfManager.currentAppVersion < PdfManager.getMinVersion()) {
      setState(() {
        _isAppLocked = true;
        _lockMessage = 'גרסה זו ישנה מדי ואינה נתמכת עוד.\nאנא עדכן לגרסה האחרונה של סידור "תהלת ה׳" בחנות האפליקציות.';
        _storeUrl = PdfManager.getStoreUrl();
      });
    }
  }

  Future<void> _saveBoolPref(String key, bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, val);
  }

  void _logEvent(String name, [Map<String, Object>? params]) {
    if (!isFirebaseAvailable) return;
    try {
      FirebaseAnalytics.instance.logEvent(name: name, parameters: params);
    } catch (_) {}
  }

  Future<void> _handleIndexAction(SiddurIndexEntry entry) async {
    final effectiveNow = testDate ?? DateTime.now();
    final jCal = JewishCalendar.fromDateTime(effectiveNow)..inIsrael = isInIsrael;

    void pushScreen(Widget screen) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    }

    switch (entry.action) {
      case SiddurActionType.shacharit:
        _logEvent('open_siddur_shacharit');
        pushScreen(SiddurScreen(
          isInIsrael: isInIsrael,
          simulatedDate: testDate,
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
          bookmarkKey: 'bookmark_shacharit',
        ));
        break;
      case SiddurActionType.birchotHashachar:
        pushScreen(SiddurScreen(
          isInIsrael: isInIsrael,
          simulatedDate: testDate,
          isBirchotHashacharOnly: true,
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.mincha:
        _logEvent('open_siddur_mincha');
        pushScreen(SiddurScreen(
          isInIsrael: isInIsrael,
          simulatedDate: testDate,
          isMincha: true,
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
          bookmarkKey: 'bookmark_mincha',
        ));
        break;
      case SiddurActionType.arvit:
        _logEvent('open_siddur_arvit');
        pushScreen(SiddurScreen(
          customTitle: 'תפילת ערבית',
          customPlaylist: PrayerEngine.generateArvitPlaylist(
            isInIsrael: isInIsrael,
            simulatedDate: testDate,
          ),
          isInIsrael: isInIsrael,
          simulatedDate: testDate,
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
          bookmarkKey: 'bookmark_arvit',
        ));
        break;
      case SiddurActionType.kriatShemaMita:
        pushScreen(SiddurScreen(
          customTitle: 'קריאת שמע על המיטה',
          customPlaylist: PrayerEngine.generateKriatShemaMitaPlaylist(),
          isInIsrael: isInIsrael,
          simulatedDate: testDate,
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.birkatHamazon:
        pushScreen(SiddurScreen(
          customTitle: 'ברכת המזון',
          customPlaylist: PrayerEngine.generateBirkatHamazonPlaylist(
            simulatedDate: testDate,
            isInIsrael: isInIsrael,
          ),
          isInIsrael: isInIsrael,
          simulatedDate: testDate,
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.meeinShalosh:
        pushScreen(SiddurScreen(
          customTitle: 'ברכת מעין שלוש ובורא נפשות',
          customPlaylist: PrayerEngine.generateBirkatHamazonPlaylist(
            simulatedDate: testDate,
            isInIsrael: isInIsrael,
            startAtMeeinShalosh: true,
          ),
          isInIsrael: isInIsrael,
          simulatedDate: testDate,
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.tehillim:
        pushScreen(TehillimScreen(
          simulatedDate: testDate,
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.tanya:
        pushScreen(TanyaScreen(
          initialDate: testDate,
          isContinuousScroll: isContinuousScroll,
        ));
        break;
      case SiddurActionType.zmanim:
        pushScreen(ZmanimScreen(
          simulatedDate: testDate,
          defaultIsInIsrael: isInIsrael,
        ));
        break;
      case SiddurActionType.compass:
        pushScreen(const CompassScreen());
        break;
      case SiddurActionType.kiddushLevana:
        pushScreen(SiddurScreen(
          customTitle: 'סדר קידוש לבנה',
          customPlaylist: PrayerEngine.generateSimpleDocumentPlaylist(
            SiddurCatalog.kiddushLevanaPdf,
            SiddurCatalog.pageCountFor(SiddurCatalog.kiddushLevanaPdf),
            sectionLabel: 'סדר קידוש לבנה',
          ),
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.chanukahCandles:
        pushScreen(SiddurScreen(
          customTitle: 'הדלקת נרות חנוכה',
          customPlaylist: PrayerEngine.generateSimpleDocumentPlaylist(
            SiddurCatalog.chanukahPurimOmerPdf,
            SiddurCatalog.pageCountFor(SiddurCatalog.chanukahPurimOmerPdf),
            sectionLabel: 'הדלקת נרות חנוכה',
          ),
          initialPage: 0,
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.megillahBlessings:
        pushScreen(SiddurScreen(
          customTitle: 'ברכות מגילת אסתר',
          customPlaylist: PrayerEngine.generateSimpleDocumentPlaylist(
            SiddurCatalog.chanukahPurimOmerPdf,
            SiddurCatalog.pageCountFor(SiddurCatalog.chanukahPurimOmerPdf),
            sectionLabel: 'ברכות המגילה ופורים',
          ),
          initialPage: 1,
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.sefiratHaOmer:
        final omerDay = ChabadDates.getOmerDay(jCal);
        pushScreen(SiddurScreen(
          customTitle: omerDay > 0 ? 'ספירת העומר • יום $omerDay' : 'סדר ספירת העומר',
          customPlaylist: PrayerEngine.generateSimpleDocumentPlaylist(
            SiddurCatalog.chanukahPurimOmerPdf,
            SiddurCatalog.pageCountFor(SiddurCatalog.chanukahPurimOmerPdf),
            sectionLabel: 'סדר ספירת העומר',
          ),
          initialPage: 2,
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.roshChodeshHallelMusaf:
        pushScreen(SiddurScreen(
          customTitle: 'הלל ומוסף לראש חודש',
          customPlaylist: PrayerEngine.generateSimpleDocumentPlaylist(
            SiddurCatalog.roshChodeshPdf,
            SiddurCatalog.pageCountFor(SiddurCatalog.roshChodeshPdf),
            sectionLabel: 'הלל ומוסף לראש חודש',
          ),
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.musafCholHaMoed:
        pushScreen(SiddurScreen(
          customTitle: 'מוסף לחול המועד',
          customPlaylist: PrayerEngine.generateSimpleDocumentPlaylist(
            SiddurCatalog.musafCholHaMoedPdf,
            SiddurCatalog.pageCountFor(SiddurCatalog.musafCholHaMoedPdf),
            sectionLabel: 'מוסף לחול המועד',
          ),
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.hoshanot:
        pushScreen(SiddurScreen(
          customTitle: 'סדר הושענות',
          customPlaylist: PrayerEngine.generateSimpleDocumentPlaylist(
            SiddurCatalog.hoshanotPdf,
            SiddurCatalog.pageCountFor(SiddurCatalog.hoshanotPdf),
            sectionLabel: 'סדר הושענות',
          ),
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.shevaBrachot:
        pushScreen(SiddurScreen(
          customTitle: 'ברכת אירוסין ונשואין (שבע ברכות)',
          customPlaylist: PrayerEngine.generateSimpleDocumentPlaylist(
            SiddurCatalog.shevaBrachotPdf,
            SiddurCatalog.pageCountFor(SiddurCatalog.shevaBrachotPdf),
            sectionLabel: 'שבע ברכות',
          ),
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.birchotHaNehenin:
        pushScreen(SiddurScreen(
          customTitle: 'סדר ברכת הנהנין',
          customPlaylist: PrayerEngine.generateSimpleDocumentPlaylist(
            SiddurCatalog.birchotHaNeheninPdf,
            SiddurCatalog.pageCountFor(SiddurCatalog.birchotHaNeheninPdf),
            sectionLabel: 'סדר ברכת הנהנין',
          ),
          initialPage: 0,
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.netilatYadayim:
        pushScreen(SiddurScreen(
          customTitle: 'נטילת ידיים לסעודה וברכת המוציא',
          customPlaylist: PrayerEngine.generateSimpleDocumentPlaylist(
            SiddurCatalog.birchotHaNeheninPdf,
            SiddurCatalog.pageCountFor(SiddurCatalog.birchotHaNeheninPdf),
            sectionLabel: 'נטילת ידיים והמוציא',
          ),
          initialPage: 2,
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.yahrzeitAshkava:
        pushScreen(SiddurScreen(
          customTitle: 'סדר לימוד לאבל ויארצייט',
          customPlaylist: PrayerEngine.generateSimpleDocumentPlaylist(
            SiddurCatalog.yahrzeitAshkavaPdf,
            SiddurCatalog.pageCountFor(SiddurCatalog.yahrzeitAshkavaPdf),
            sectionLabel: 'סדר לימוד ליארצייט',
          ),
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.kelMaleh:
        pushScreen(SiddurScreen(
          customTitle: 'אל מלא רחמים (אשכבה)',
          customPlaylist: PrayerEngine.generateSimpleDocumentPlaylist(
            SiddurCatalog.yahrzeitAshkavaPdf,
            SiddurCatalog.pageCountFor(SiddurCatalog.yahrzeitAshkavaPdf),
            sectionLabel: 'אל מלא רחמים',
          ),
          initialPage: 5,
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.haggadah:
        pushScreen(SiddurScreen(
          customTitle: 'הגדה של פסח',
          customPlaylist: PrayerEngine.generateSimpleDocumentPlaylist(
            SiddurCatalog.haggadahPdf,
            SiddurCatalog.pageCountFor(SiddurCatalog.haggadahPdf),
            sectionLabel: 'הגדה של פסח',
          ),
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.tefilatHaDerech:
        pushScreen(SiddurScreen(
          customTitle: 'תפילת הדרך ושש זכירות',
          customPlaylist: const [
            PrayerPage(
              pdfAssetPath: SiddurCatalog.baseShacharitPdf,
              pageNumber: 81,
              sectionLabel: 'תפילת הדרך',
              skipInstruction: 'תפילת הדרך בראש העמוד; בהמשך ג׳ תנועות ושש זכירות',
            ),
          ],
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
      case SiddurActionType.shnaimMikraOrTorah:
        final parasha = getUpcomingParashaData(effectiveNow, isInIsrael: isInIsrael);
        final pages = parasha?.pages ?? [1];
        pushScreen(SiddurScreen(
          customTitle: parasha != null ? 'קריאת התורה • פרשת ${parasha.hebrewName}' : 'קריאת התורה',
          customPlaylist: [
            PrayerPage(
              pdfAssetPath: SiddurCatalog.baseShacharitPdf,
              pageNumber: 65,
              sectionLabel: 'ברכות התורה',
            ),
            for (final p in pages)
              PrayerPage(
                pdfAssetPath: SiddurCatalog.torahReadingsPdf,
                pageNumber: p,
                sectionLabel: parasha != null ? 'פרשת ${parasha.hebrewName}' : 'קריאת התורה',
              ),
          ],
          isContinuousScroll: isContinuousScroll,
          isDevMode: _isDeveloperModeEnabled,
        ));
        break;
    }
  }

  String _recommendedPrayerKey(DateTime now) {
    final h = now.hour;
    if (h >= 5 && h < 12) return 'shacharit';
    if (h >= 12 && h < 18) return 'mincha';
    return 'arvit';
  }

  @override
  Widget build(BuildContext context) {
    if (_isAppLocked) {
      return LockoutScreen(
        message: _lockMessage ?? 'הגרסה אינה נתמכת עוד',
        storeUrl: _storeUrl,
      );
    }

    final effectiveNow = testDate ?? DateTime.now();
    final jCal = JewishCalendar.fromDateTime(effectiveNow)..inIsrael = isInIsrael;
    final hebrewDate = ChabadDates.formatHebrewDateFull(jCal);
    final parasha = getUpcomingParashaData(effectiveNow, isInIsrael: isInIsrael);
    final reminders = ChabadDates.getDailyHalachicReminders(jCal);
    final tanyaPortion = TanyaData.getPortionForDate(jCal);
    final nextZman = (_todayZmanim?.isFromWeb == true)
        ? _todayZmanim!.getNextUpcomingZman(DateTime.now())
        : null;
    final recommended = _recommendedPrayerKey(DateTime.now());

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
      backgroundColor: const Color(0xFFFAF8F5),
      appBar: AppBar(
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: GestureDetector(
          onTap: () {
            _logoTapCount++;
            if (_logoTapCount >= 7) {
              _logoTapCount = 0;
              setState(() => _isDeveloperModeEnabled = !_isDeveloperModeEnabled);
              _saveBoolPref('isDeveloperModeEnabled', _isDeveloperModeEnabled);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(_isDeveloperModeEnabled ? 'מצב מפתחים הופעל' : 'מצב מפתחים כובה'),
                ),
              );
            }
          },
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'סידור תהלת ה׳',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              Text(
                'נוסח האר״י ז״ל • חב״ד (חול ומועדים)',
                style: TextStyle(fontSize: 11, color: Colors.white70),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.volunteer_activism_outlined),
            tooltip: 'פרוטה לצדקה',
            onPressed: () => showTzedakahDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'מפתח הסידור המלא',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SiddurIndexScreen(onSelectEntry: _handleIndexAction),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'הגדרות',
            onPressed: _showSettingsBottomSheet,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await PdfManager.fetchManifest(forceRefresh: true);
          await _refreshZmanimOnly();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            // כרטיס הלכה וזמנים יומי מרוכז
            _buildDailyHeaderCard(
              hebrewDate: hebrewDate,
              parashaName: parasha != null ? 'פרשת ${parasha.hebrewName}' : '',
              reminders: reminders,
              nextZman: nextZman,
            ),

            if (testDate != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.amber.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade700),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.science, size: 18, color: Colors.brown),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'מצב סימולציה: ${testDate!.day}/${testDate!.month}/${testDate!.year}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Colors.brown),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() => testDate = null);
                        _refreshZmanimOnly();
                      },
                      child: const Text('אפס להיום'),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),

            // באנר תשורת החתונה (ניתן לעדכון מרחוק דרך manifest.json)
            ValueListenableBuilder<RemoteAppConfig>(
              valueListenable: PdfManager.configNotifier,
              builder: (context, config, _) {
                if (!config.weddingBanner.enabled) return const SizedBox.shrink();
                return _buildWeddingBannerCard(config.weddingBanner);
              },
            ),

            const SizedBox(height: 16),

            const Text(
              'תפילות היום',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _primaryColor),
            ),
            const SizedBox(height: 10),

            // כרטיסיות התפילות העיקריות 2x2
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.18,
              children: [
                _buildPrayerCard(
                  title: 'שחרית',
                  subtitle: 'כולל קריאה, הלל ומוסף לפי היום',
                  icon: Icons.wb_sunny_outlined,
                  isHighlighted: recommended == 'shacharit',
                  secondaryChipLabel: 'ברכות השחר',
                  onTap: () => _openAction(SiddurActionType.shacharit),
                  onSecondaryTap: () => _openAction(SiddurActionType.birchotHashachar),
                ),
                _buildPrayerCard(
                  title: 'מנחה',
                  subtitle: 'מותאם לתחנון, תענית ואלול',
                  icon: Icons.wb_twilight,
                  isHighlighted: recommended == 'mincha',
                  onTap: () => _openAction(SiddurActionType.mincha),
                ),
                _buildPrayerCard(
                  title: 'ערבית',
                  subtitle: ChabadDates.getOmerDay(jCal) > 0
                      ? 'כולל ספירת העומר'
                      : (effectiveNow.weekday == DateTime.saturday ? 'כולל אתה חוננתנו' : 'תפילת ערבית לחול'),
                  icon: Icons.nights_stay_outlined,
                  isHighlighted: recommended == 'arvit',
                  secondaryChipLabel: 'ק״ש על המיטה',
                  onTap: () => _openAction(SiddurActionType.arvit),
                  onSecondaryTap: () => _openAction(SiddurActionType.kriatShemaMita),
                ),
                _buildPrayerCard(
                  title: 'ברכת המזון',
                  subtitle: ChabadDates.isYaalehVeYavo(jCal)
                      ? 'עם יעלה ויבוא'
                      : (ChabadDates.isAlHaNisim(jCal) ? 'עם על הנסים' : 'סדר ברכת המזון המלא'),
                  icon: Icons.bakery_dining_outlined,
                  secondaryChipLabel: 'מעין שלוש',
                  onTap: () => _openAction(SiddurActionType.birkatHamazon),
                  onSecondaryTap: () => _openAction(SiddurActionType.meeinShalosh),
                ),
              ],
            ),

            const SizedBox(height: 18),

            const Text(
              'לימוד יומי, זמנים וכלים',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _primaryColor),
            ),
            const SizedBox(height: 10),

            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.55,
              children: [
                _buildUtilityCard(
                  title: 'תהילים',
                  subtitle: 'חודשי, שבועי, פרק ואישי',
                  icon: Icons.menu_book,
                  onTap: () => _openAction(SiddurActionType.tehillim),
                ),
                _buildUtilityCard(
                  title: 'תניא יומי',
                  subtitle: tanyaPortion.openingWords,
                  icon: Icons.auto_stories,
                  onTap: () => _openAction(SiddurActionType.tanya),
                ),
                _buildUtilityCard(
                  title: 'זמני היום',
                  subtitle: _selectedCity != null ? _selectedCity!.nameHe : 'לפי אדה״ז',
                  icon: Icons.access_time,
                  onTap: () => _openAction(SiddurActionType.zmanim),
                ),
                _buildUtilityCard(
                  title: 'מצפן תפילה',
                  subtitle: 'כיוון לירושלים ול-770',
                  icon: Icons.explore_outlined,
                  onTap: () => _openAction(SiddurActionType.compass),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // לחצן מפתח הסידור המלא + ברכות ומועדים
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.search),
                    label: const Text(
                      'מפתח הסידור המלא',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SiddurIndexScreen(onSelectEntry: _handleIndexAction),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _primaryColor,
                      side: const BorderSide(color: _goldColor, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      backgroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.apps),
                    label: const Text(
                      'מועדים וברכות',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MiscScreen(
                          isContinuousScroll: isContinuousScroll,
                          isDevMode: _isDeveloperModeEnabled,
                          isInIsrael: isInIsrael,
                          simulatedDate: testDate,
                          onSelectIndexEntry: _handleIndexAction,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // באנר הקדשה ותמיכה (מתעדכן מרחוק מ-manifest.json)
            _buildDedicationBanner(),
          ],
        ),
      ),
      ),
    );
  }

  void _openAction(SiddurActionType action) {
    final entry = SiddurCatalog.indexEntries.firstWhere(
      (e) => e.action == action,
      orElse: () => SiddurCatalog.indexEntries.first,
    );
    _handleIndexAction(entry);
  }

  Widget _buildDailyHeaderCard({
    required String hebrewDate,
    required String parashaName,
    required List<String> reminders,
    required ZmanEntry? nextZman,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_primaryColor, Color(0xFF283593)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _primaryColor.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      hebrewDate,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    if (parashaName.isNotEmpty)
                      Text(
                        '$parashaName • ${_selectedCity?.nameHe ?? (isInIsrael ? "ארץ ישראל" : "חו״ל")}',
                        style: const TextStyle(fontSize: 12.5, color: Colors.white70),
                      ),
                  ],
                ),
              ),
              if (nextZman != null)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _openAction(SiddurActionType.zmanim),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _goldColor.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _goldColor.withValues(alpha: 0.55)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          nextZman.titleHe,
                          style: const TextStyle(fontSize: 10.5, color: Colors.white70),
                        ),
                        Text(
                          nextZman.formattedTime,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (reminders.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: reminders.take(4).map((r) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    r,
                    style: const TextStyle(fontSize: 11.5, color: Colors.white, fontWeight: FontWeight.w500),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWeddingBannerCard(WeddingBannerConfig banner) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        showDialog(
          context: context,
          builder: (ctx) => Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: const Color(0xFFFCFBF8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              title: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: _goldColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      banner.badge,
                      style: const TextStyle(fontWeight: FontWeight.bold, color: _primaryColor),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    banner.title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _primaryColor),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    banner.subtitle,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: _goldColor),
                  ),
                  const Divider(height: 20),
                  Text(banner.details, style: const TextStyle(fontSize: 14, height: 1.45)),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _showDedicationDialog();
                  },
                  child: const Text('להקדשה ויצירת קשר'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: _primaryColor, foregroundColor: Colors.white),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('מזל טוב!'),
                ),
              ],
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: const Color(0xFFFDF8EE),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _goldColor.withValues(alpha: 0.7), width: 1.3),
          boxShadow: [
            BoxShadow(
              color: _goldColor.withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _goldColor.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome, color: _primaryColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    banner.badge,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _goldColor),
                  ),
                  Text(
                    banner.title,
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold, color: _primaryColor),
                  ),
                  Text(
                    banner.subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left, color: _goldColor),
          ],
        ),
      ),
    );
  }

  Widget _buildPrayerCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
    bool isHighlighted = false,
    String? secondaryChipLabel,
    VoidCallback? onSecondaryTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isHighlighted ? _goldColor : const Color(0xFFE5DFD3),
            width: isHighlighted ? 1.8 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (isHighlighted ? _goldColor : _primaryColor).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, color: _primaryColor, size: 22),
                ),
                const Spacer(),
                if (isHighlighted)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: _goldColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'עכשיו',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _primaryColor),
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _primaryColor),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (secondaryChipLabel != null && onSecondaryTap != null) ...[
              const SizedBox(height: 6),
              InkWell(
                onTap: onSecondaryTap,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3EFE6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    secondaryChipLabel,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: _primaryColor,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildUtilityCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5DFD3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, color: _goldColor, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _primaryColor),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDedicationBanner() {
    return ValueListenableBuilder<RemoteAppConfig>(
      valueListenable: PdfManager.configNotifier,
      builder: (context, config, _) {
        final ded = config.dedication;
        if (!ded.enabled) return const SizedBox.shrink();
        return InkWell(
          onTap: _showDedicationDialog,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5DFD3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.mail_outline, color: _primaryColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        ded.title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _primaryColor),
                      ),
                      Text(
                        ded.subtitle,
                        style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_left, color: _goldColor),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDedicationDialog() {
    final ded = PdfManager.config.dedication;
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFFFCFBF8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            ded.title,
            style: const TextStyle(fontWeight: FontWeight.bold, color: _primaryColor),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(ded.body, style: const TextStyle(fontSize: 14, height: 1.45)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3EFE6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.email_outlined, size: 17, color: _primaryColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SelectableText(
                        ded.contactEmail,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: _primaryColor),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy, size: 18, color: _primaryColor),
                      tooltip: 'העתק מייל',
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: ded.contactEmail));
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(content: Text('כתובת המייל הועתקה ללוח')),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
              if (ded.whatsappUrl.isNotEmpty) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.chat_outlined, color: Colors.green),
                  label: const Text('פנייה בוואטסאפ'),
                  onPressed: () async {
                    final uri = Uri.tryParse(ded.whatsappUrl);
                    if (uri != null && await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('סגור')),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: _primaryColor, foregroundColor: Colors.white),
              icon: const Icon(Icons.send, size: 16),
              label: const Text('פתח אפליקציית מייל'),
              onPressed: () async {
                final uri = Uri(
                  scheme: 'mailto',
                  path: ded.contactEmail,
                  query: 'subject=${Uri.encodeComponent(ded.emailSubject)}',
                );
                bool launched = false;
                try {
                  launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
                } catch (_) {
                  launched = false;
                }
                if (!launched) {
                  await Clipboard.setData(ClipboardData(text: ded.contactEmail));
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('לא נמצאה אפליקציית מייל במכשיר — הכתובת הועתקה ללוח'),
                      ),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showSettingsBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final currentUser = isFirebaseAvailable ? FirebaseAuth.instance.currentUser : null;

          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            maxChildSize: 0.94,
            minChildSize: 0.5,
            builder: (ctx, scrollController) => Container(
              decoration: const BoxDecoration(
                color: Color(0xFFFCFBF8),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'הגדרות והתאמה אישית',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _primaryColor),
                  ),
                  const SizedBox(height: 14),

                  _sectionHeader('מיקום, תצוגה וקריאה'),
                  SwitchListTile(
                    title: const Text('בארץ ישראל (משפיע על חו״מ, פרשה ובריך עלינו)'),
                    value: isInIsrael,
                    activeTrackColor: _goldColor,
                    onChanged: (v) async {
                      setState(() => isInIsrael = v);
                      setSheetState(() {});
                      await _saveBoolPref('isInIsrael', v);
                      await _refreshZmanimOnly();
                    },
                  ),
                  SwitchListTile(
                    title: const Text('גלילה רציפה אנכית בסידור'),
                    subtitle: const Text('כבוי = דפדוף עמוד-אחר-עמוד עם זום'),
                    value: isContinuousScroll,
                    activeTrackColor: _goldColor,
                    onChanged: (v) async {
                      setState(() => isContinuousScroll = v);
                      setSheetState(() {});
                      await _saveBoolPref('isContinuousScroll', v);
                    },
                  ),
                  SwitchListTile(
                    title: const Text('שמור מסך דולק בזמן התפילה'),
                    value: keepScreenAwake,
                    activeTrackColor: _goldColor,
                    onChanged: (v) async {
                      setState(() => keepScreenAwake = v);
                      setSheetState(() {});
                      await _saveBoolPref('keepScreenAwake', v);
                    },
                  ),
                  SwitchListTile(
                    title: const Text('תמיד להוסיף "למנצח" פרק כ׳ בשחרית'),
                    value: PersonalChaptersManager.alwaysIncludeChapter20,
                    activeTrackColor: _goldColor,
                    onChanged: (v) async {
                      await PersonalChaptersManager.setAlwaysIncludeChapter20(v);
                      setSheetState(() {});
                    },
                  ),
                  SwitchListTile(
                    title: const Text('לכלול פרקי תהילים דאלול–תשרי בשחרית'),
                    value: PersonalChaptersManager.includeElulInShacharit,
                    activeTrackColor: _goldColor,
                    onChanged: (v) async {
                      await PersonalChaptersManager.setIncludeElulInShacharit(v);
                      setSheetState(() {});
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.people_outline, color: _primaryColor),
                    title: const Text('פרקי תהילים אישיים (רבי / יום הולדת / משפחה)'),
                    subtitle: Text('${PersonalChaptersManager.getChapters().length} מוגדרים'),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => _showPersonalChaptersDialog(),
                  ),

                  const Divider(height: 24),
                  _sectionHeader('תזכורות והתראות יומיות'),
                  SwitchListTile(
                    title: Text('התראה לפני סוף זמן ק״ש (${_notifState.shemaMinutesBefore} דק׳)'),
                    subtitle: Text('מותאם לעיר הנבחרת (${_selectedCity?.nameHe ?? "ירושלים"})'),
                    value: _notifState.shemaEnabled,
                    activeTrackColor: _goldColor,
                    onChanged: (v) async {
                      final next = NotificationSettingsState(
                        shemaEnabled: v,
                        shemaMinutesBefore: _notifState.shemaMinutesBefore,
                        omerEnabled: _notifState.omerEnabled,
                        tanyaEnabled: _notifState.tanyaEnabled,
                        tanyaHour: _notifState.tanyaHour,
                        tanyaMinute: _notifState.tanyaMinute,
                        candlesEnabled: _notifState.candlesEnabled,
                      );
                      setState(() => _notifState = next);
                      setSheetState(() {});
                      await NotificationService.saveAndReschedule(next);
                    },
                  ),
                  if (_notifState.shemaEnabled)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          const Text('התרע מראש:', style: TextStyle(fontSize: 13)),
                          const Spacer(),
                          for (final mins in [10, 15, 30])
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text('$mins דק׳'),
                                selected: _notifState.shemaMinutesBefore == mins,
                                onSelected: (_) async {
                                  final next = NotificationSettingsState(
                                    shemaEnabled: _notifState.shemaEnabled,
                                    shemaMinutesBefore: mins,
                                    omerEnabled: _notifState.omerEnabled,
                                    tanyaEnabled: _notifState.tanyaEnabled,
                                    tanyaHour: _notifState.tanyaHour,
                                    tanyaMinute: _notifState.tanyaMinute,
                                    candlesEnabled: _notifState.candlesEnabled,
                                  );
                                  setState(() => _notifState = next);
                                  setSheetState(() {});
                                  await NotificationService.saveAndReschedule(next);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  SwitchListTile(
                    title: const Text('תזכורת ספירת העומר (בצאת הכוכבים)'),
                    value: _notifState.omerEnabled,
                    activeTrackColor: _goldColor,
                    onChanged: (v) async {
                      final next = NotificationSettingsState(
                        shemaEnabled: _notifState.shemaEnabled,
                        shemaMinutesBefore: _notifState.shemaMinutesBefore,
                        omerEnabled: v,
                        tanyaEnabled: _notifState.tanyaEnabled,
                        tanyaHour: _notifState.tanyaHour,
                        tanyaMinute: _notifState.tanyaMinute,
                        candlesEnabled: _notifState.candlesEnabled,
                      );
                      setState(() => _notifState = next);
                      setSheetState(() {});
                      await NotificationService.saveAndReschedule(next);
                    },
                  ),
                  SwitchListTile(
                    title: const Text('תזכורת יומית לתניא (09:00)'),
                    value: _notifState.tanyaEnabled,
                    activeTrackColor: _goldColor,
                    onChanged: (v) async {
                      final next = NotificationSettingsState(
                        shemaEnabled: _notifState.shemaEnabled,
                        shemaMinutesBefore: _notifState.shemaMinutesBefore,
                        omerEnabled: _notifState.omerEnabled,
                        tanyaEnabled: v,
                        tanyaHour: _notifState.tanyaHour,
                        tanyaMinute: _notifState.tanyaMinute,
                        candlesEnabled: _notifState.candlesEnabled,
                      );
                      setState(() => _notifState = next);
                      setSheetState(() {});
                      await NotificationService.saveAndReschedule(next);
                    },
                  ),
                  SwitchListTile(
                    title: const Text('תזכורת הדלקת נרות שבת'),
                    value: _notifState.candlesEnabled,
                    activeTrackColor: _goldColor,
                    onChanged: (v) async {
                      final next = NotificationSettingsState(
                        shemaEnabled: _notifState.shemaEnabled,
                        shemaMinutesBefore: _notifState.shemaMinutesBefore,
                        omerEnabled: _notifState.omerEnabled,
                        tanyaEnabled: _notifState.tanyaEnabled,
                        tanyaHour: _notifState.tanyaHour,
                        tanyaMinute: _notifState.tanyaMinute,
                        candlesEnabled: v,
                      );
                      setState(() => _notifState = next);
                      setSheetState(() {});
                      await NotificationService.saveAndReschedule(next);
                    },
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.notifications_active_outlined, size: 18),
                    label: const Text('שלח התראת ניסיון כעת'),
                    onPressed: () async {
                      await NotificationService.sendTestNotification();
                    },
                  ),

                  const Divider(height: 24),
                  _sectionHeader('ספרי אופליין ועדכונים מרחוק'),
                  FutureBuilder<int>(
                    future: PdfManager.countAvailableLocally(),
                    builder: (ctx, snap) => ListTile(
                      leading: const Icon(Icons.offline_pin, color: _primaryColor),
                      title: const Text('הורד את כל הספרים לשימוש ללא אינטרנט'),
                      subtitle: Text('זמינים במכשיר כעת: ${snap.data ?? "..."} מתוך ${PdfManager.pdfFiles.length} קבצים'),
                      trailing: const Icon(Icons.download),
                      onTap: () => _downloadAllOfflineDialog(ctx, setSheetState),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.sync, color: _primaryColor),
                    title: const Text('סנכרן הקדשות ועדכוני סידור מהענן'),
                    onTap: () async {
                      await PdfManager.fetchManifest(forceRefresh: true);
                      await PdfManager.checkForUpdates();
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('ההקדשות והגרסאות עודכנו מהענן')),
                        );
                      }
                    },
                  ),

                  if (isFirebaseAvailable) ...[
                    const Divider(height: 24),
                    _sectionHeader('חשבון אופציונלי'),
                    if (currentUser != null)
                      ListTile(
                        leading: const Icon(Icons.account_circle, color: _primaryColor),
                        title: Text(currentUser.email ?? 'משתמש מחובר'),
                        trailing: TextButton(
                          onPressed: () async {
                            await FirebaseAuth.instance.signOut();
                            setSheetState(() {});
                          },
                          child: const Text('התנתק', style: TextStyle(color: Colors.red)),
                        ),
                      )
                    else
                      ListTile(
                        leading: const Icon(Icons.login, color: _primaryColor),
                        title: const Text('התחברות לסנכרון אישי'),
                        onTap: () async {
                          Navigator.pop(ctx);
                          await Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const AuthScreen()),
                          );
                        },
                      ),
                  ],

                  if (_isDeveloperModeEnabled) ...[
                    const Divider(height: 24),
                    _sectionHeader('כלי בדיקה למפתחים'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _simDateChip('היום (אפס)', null, setSheetState),
                        _simDateChip('י״ט כסלו', DateTime(2026, 11, 29), setSheetState),
                        _simDateChip('ראש חודש טבת', DateTime(2026, 12, 10), setSheetState),
                        _simDateChip('זאת חנוכה', DateTime(2026, 12, 12), setSheetState),
                        _simDateChip('תענית אסתר', DateTime(2027, 3, 22), setSheetState),
                        _simDateChip('בחר תאריך', DateTime(2000), setSheetState, pickCustom: true),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        title,
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: _goldColor),
      ),
    );
  }

  Widget _simDateChip(String label, DateTime? dt, StateSetter setSheetState, {bool pickCustom = false}) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      onPressed: () async {
        if (pickCustom) {
          final picked = await showDatePicker(
            context: context,
            initialDate: testDate ?? DateTime.now(),
            firstDate: DateTime(2020),
            lastDate: DateTime(2035),
          );
          if (picked == null) return;
          setState(() => testDate = picked);
        } else {
          setState(() => testDate = dt);
        }
        setSheetState(() {});
        await _refreshZmanimOnly();
      },
    );
  }

  Future<void> _downloadAllOfflineDialog(BuildContext sheetCtx, StateSetter setSheetState) async {
    String status = 'מתחיל הורדה...';
    double prog = 0.0;
    bool started = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          if (!started) {
            started = true;
            PdfManager.downloadAllMissingNow(
              onFileProgress: (completed, total, title) {
                if (ctx.mounted) {
                  setDlgState(() {
                    status = 'מוריד ($completed/$total): $title';
                    prog = completed / total;
                  });
                }
              },
            ).then((_) {
              if (ctx.mounted) Navigator.pop(ctx);
              setSheetState(() {});
            }).catchError((e) {
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('שגיאה בהורדה: $e')),
                );
              }
            });
          }

          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              title: const Text('הכנת ספרים לאופליין'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(status),
                  const SizedBox(height: 14),
                  LinearProgressIndicator(value: prog > 0 ? prog : null, color: _goldColor),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showPersonalChaptersDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final items = PersonalChaptersManager.getChapters();
          final now = testDate ?? DateTime.now();
          final jCal = JewishCalendar.fromDateTime(now)..inIsrael = isInIsrael;

          return Container(
            height: MediaQuery.of(ctx).size.height * 0.72,
            decoration: const BoxDecoration(
              color: Color(0xFFFCFBF8),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text(
                      'פרקי תהילים אישיים',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _primaryColor),
                    ),
                    const Spacer(),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('הוסף'),
                      style: ElevatedButton.styleFrom(backgroundColor: _primaryColor, foregroundColor: Colors.white),
                      onPressed: () => _showAddPersonalChapterDialog(setSheetState),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (ctx, i) {
                      final item = items[i];
                      final chs = item.getChaptersForDate(now, jCal);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('פרק להיום: ${chs.join(" ו-")}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Switch(
                                value: item.includeInShacharit,
                                activeTrackColor: _goldColor,
                                onChanged: (v) async {
                                  final updated = items
                                      .map((e) => e.id == item.id ? e.copyWith(includeInShacharit: v) : e)
                                      .toList();
                                  await PersonalChaptersManager.saveChapters(updated);
                                  setSheetState(() {});
                                },
                              ),
                              if (!item.isRebbe)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  onPressed: () async {
                                    final updated = List<PersonalChapterItem>.from(items)
                                      ..removeWhere((e) => e.id == item.id);
                                    await PersonalChaptersManager.saveChapters(updated);
                                    setSheetState(() {});
                                  },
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

  void _showAddPersonalChapterDialog(StateSetter setParentState) {
    final nameController = TextEditingController();
    final valueController = TextEditingController();
    String mode = 'hebrew_bday'; // 'hebrew_bday' | 'gregorian_bday' | 'fixed_chapter'
    DateTime? selectedBirthDate;
    int selectedHebDay = 1;
    int selectedHebMonth = JewishDate.NISSAN;

    const hebMonths = <int, String>{
      JewishDate.NISSAN: 'ניסן',
      JewishDate.IYAR: 'אייר',
      JewishDate.SIVAN: 'סיון',
      JewishDate.TAMMUZ: 'תמוז',
      JewishDate.AV: 'אב',
      JewishDate.ELUL: 'אלול',
      JewishDate.TISHREI: 'תשרי',
      JewishDate.CHESHVAN: 'חשון',
      JewishDate.KISLEV: 'כסלו',
      JewishDate.TEVES: 'טבת',
      JewishDate.SHEVAT: 'שבט',
      JewishDate.ADAR: 'אדר / אדר א׳',
      JewishDate.ADAR_II: 'אדר ב׳',
    };

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('הוספת פרק תהילים אישי'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: nameController,
                    textDirection: TextDirection.rtl,
                    decoration: const InputDecoration(
                      labelText: 'שם (לדוגמה: הפרק שלי / בנימין)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: mode,
                    decoration: const InputDecoration(labelText: 'אופן החישוב', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'hebrew_bday', child: Text('תאריך לידה עברי + גיל (חב״ד)')),
                      DropdownMenuItem(value: 'gregorian_bday', child: Text('תאריך לידה לועזי')),
                      DropdownMenuItem(value: 'fixed_chapter', child: Text('פרק קבוע (1–150)')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDlgState(() => mode = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  if (mode == 'hebrew_bday') ...[
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: selectedHebDay,
                            decoration: const InputDecoration(labelText: 'יום בחודש', border: OutlineInputBorder()),
                            items: [
                              for (int d = 1; d <= 30; d++)
                                DropdownMenuItem(value: d, child: Text(ChabadDates.formatDayOfMonthHeb(d))),
                            ],
                            onChanged: (v) {
                              if (v != null) setDlgState(() => selectedHebDay = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<int>(
                            initialValue: selectedHebMonth,
                            decoration: const InputDecoration(labelText: 'חודש עברי', border: OutlineInputBorder()),
                            items: hebMonths.entries
                                .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setDlgState(() => selectedHebMonth = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: valueController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'גיל נוכחי בשנים (יגדיל אוטומטית כל שנה!)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ] else if (mode == 'gregorian_bday') ...[
                    OutlinedButton.icon(
                      icon: const Icon(Icons.cake),
                      label: Text(
                        selectedBirthDate != null
                            ? '${selectedBirthDate!.day}/${selectedBirthDate!.month}/${selectedBirthDate!.year}'
                            : 'בחר תאריך לידה לועזי',
                      ),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: DateTime(1998, 1, 1),
                          firstDate: DateTime(1920),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) setDlgState(() => selectedBirthDate = picked);
                      },
                    ),
                  ] else ...[
                    TextField(
                      controller: valueController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'מספר פרק (1–150)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('ביטול')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: _primaryColor, foregroundColor: Colors.white),
                onPressed: () async {
                  final name = nameController.text.trim();
                  if (name.isEmpty) return;

                  PersonalChapterItem? item;
                  final id = DateTime.now().millisecondsSinceEpoch.toString();

                  if (mode == 'hebrew_bday') {
                    final age = int.tryParse(valueController.text.trim()) ?? 0;
                    item = PersonalChapterItem(
                      id: id,
                      name: name,
                      hebrewBirthDay: selectedHebDay,
                      hebrewBirthMonth: selectedHebMonth,
                      fixedAge: age.clamp(0, 149),
                    );
                  } else if (mode == 'gregorian_bday' && selectedBirthDate != null) {
                    item = PersonalChapterItem(id: id, name: name, birthDate: selectedBirthDate);
                  } else if (mode == 'fixed_chapter') {
                    final ch = int.tryParse(valueController.text.trim());
                    if (ch != null && ch >= 1 && ch <= 150) {
                      item = PersonalChapterItem(id: id, name: name, fixedChapter: ch);
                    }
                  }

                  if (item == null) return;
                  final current = List<PersonalChapterItem>.from(PersonalChaptersManager.getChapters())
                    ..add(item);
                  await PersonalChaptersManager.saveChapters(current);
                  setParentState(() {});
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('שמור'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PdfViewerScreen extends StatefulWidget {
  final String title;
  final String filePath;
  final bool isContinuousScroll;
  final bool isDevMode;

  const PdfViewerScreen({
    super.key,
    required this.title,
    required this.filePath,
    this.isContinuousScroll = true,
    this.isDevMode = false,
  });

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  int _currentPage = 1;
  PdfController? _pdfController;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _initDoc();
  }

  Future<void> _initDoc() async {
    try {
      final path = await PdfManager.getPdfPath(widget.filePath);
      final doc = PdfDocument.openFile(path);
      if (!mounted) return;
      setState(() {
        _pdfController = PdfController(document: doc);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMsg = 'לא ניתן לטעון את המסמך: $e');
    }
  }

  @override
  void dispose() {
    _pdfController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
        title: Text(widget.title),
      ),
      body: _errorMsg != null
          ? Center(child: Text(_errorMsg!))
          : _pdfController == null
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    Expanded(
                      child: PdfView(
                        controller: _pdfController!,
                        scrollDirection: widget.isContinuousScroll ? Axis.vertical : Axis.horizontal,
                        onPageChanged: (p) => setState(() => _currentPage = p),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 8, top: 6),
                      child: Text('עמוד $_currentPage'),
                    ),
                  ],
                ),
    );
  }
}

class LockoutScreen extends StatelessWidget {
  final String message;
  final String? storeUrl;

  const LockoutScreen({super.key, required this.message, this.storeUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF8F5),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.system_update, size: 64, color: Color(0xFF1A237E)),
              const SizedBox(height: 18),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              if (storeUrl != null && storeUrl!.isNotEmpty) ...[
                const SizedBox(height: 22),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A237E),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  ),
                  onPressed: () async {
                    final uri = Uri.tryParse(storeUrl!);
                    if (uri != null && await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                  child: const Text('עדכן כעת'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
