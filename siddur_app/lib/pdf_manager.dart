import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WeddingBannerConfig {
  final bool enabled;
  final String badge;
  final String title;
  final String subtitle;
  final String details;

  const WeddingBannerConfig({
    this.enabled = true,
    this.badge = 'ה׳ טבת • שנת הארבעים',
    this.title = 'לכבוד 40 שנה ה׳ טבת דידן נצח',
    this.subtitle = 'יחי אדוננו מורנו ורבינו מלך המשיח לעולם ועד',
    this.details =
        'סידור תהלת ה׳ בנוסח האר״י ז״ל — מוגש לכבוד 40 שנה לה׳ טבת דידן נצח, להצלחת כלל ישראל ולזירוז התגלות משיח צדקנו.',
  });

  factory WeddingBannerConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const WeddingBannerConfig();
    return WeddingBannerConfig(
      enabled: json['enabled'] as bool? ?? true,
      badge: json['badge'] as String? ?? 'ה׳ טבת • שנת הארבעים',
      title: json['title'] as String? ?? 'לכבוד 40 שנה ה׳ טבת דידן נצח',
      subtitle: json['subtitle'] as String? ?? 'יחי אדוננו מורנו ורבינו מלך המשיח לעולם ועד',
      details: json['details'] as String? ??
          'סידור תהלת ה׳ בנוסח האר״י ז״ל — מוגש לכבוד 40 שנה לה׳ טבת דידן נצח, להצלחת כלל ישראל ולזירוז התגלות משיח צדקנו.',
    );
  }
}

class DedicationConfig {
  final bool enabled;
  final String title;
  final String subtitle;
  final String body;
  final String contactEmail;
  final String emailSubject;
  final String whatsappUrl;

  const DedicationConfig({
    this.enabled = true,
    this.title = 'הקדשה וזכות התפילה בסידור',
    this.subtitle = 'לעילוי נשמת, לרפואה שלימה, להצלחה או להוספת הקדשות',
    this.body =
        'ניתן להקדיש דפים מהסידור, פרקי תהילים או שיעורי תניא לעילוי נשמת יקיריכם, לרפואה שלימה או להצלחה.',
    this.contactEmail = 'siddurth770@gmail.com',
    this.emailSubject = 'הקדשה או פנייה - סידור תהלת ה׳',
    this.whatsappUrl = '',
  });

  factory DedicationConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const DedicationConfig();
    return DedicationConfig(
      enabled: json['enabled'] as bool? ?? true,
      title: json['title'] as String? ?? 'הקדשה וזכות התפילה בסידור',
      subtitle: json['subtitle'] as String? ?? 'לעילוי נשמת, לרפואה שלימה, להצלחה או להוספת הקדשות',
      body: json['body'] as String? ??
          'ניתן להקדיש דפים מהסידור, פרקי תהילים או שיעורי תניא לעילוי נשמת יקיריכם, לרפואה שלימה או להצלחה.',
      contactEmail: json['contact_email'] as String? ?? 'siddurth770@gmail.com',
      emailSubject: json['email_subject'] as String? ?? 'הקדשה או פנייה - סידור תהלת ה׳',
      whatsappUrl: json['whatsapp_url'] as String? ?? '',
    );
  }
}

class TzedakahConfig {
  final bool enabled;
  final String title;
  final String subtitle;
  final String donateUrl;
  final String donateLabel;

  const TzedakahConfig({
    this.enabled = true,
    this.title = 'צדקה קודם התפילה',
    this.subtitle = 'מנהג חסידי לתת פרוטה לצדקה לפני תפילת שחרית וכן קודם אמירת ויברך דוד',
    this.donateUrl = '',
    this.donateLabel = 'תרומה מקוונת לצדקה',
  });

  factory TzedakahConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const TzedakahConfig();
    return TzedakahConfig(
      enabled: json['enabled'] as bool? ?? true,
      title: json['title'] as String? ?? 'צדקה קודם התפילה',
      subtitle: json['subtitle'] as String? ??
          'מנהג חסידי לתת פרוטה לצדקה לפני תפילת שחרית וכן קודם אמירת ויברך דוד',
      donateUrl: json['donate_url'] as String? ?? '',
      donateLabel: json['donate_label'] as String? ?? 'תרומה מקוונת לצדקה',
    );
  }
}

class RemoteAppConfig {
  final int manifestVersion;
  final int minVersion;
  final bool isAppDisabled;
  final String disableMessage;
  final String storeUrl;
  final String storeUrlAndroid;
  final String storeUrlIos;
  final WeddingBannerConfig weddingBanner;
  final DedicationConfig dedication;
  final TzedakahConfig tzedakah;

  const RemoteAppConfig({
    this.manifestVersion = 2,
    this.minVersion = 1,
    this.isAppDisabled = false,
    this.disableMessage =
        'גרסה זו אינה נתמכת עוד. אנא הורד את הגרסה הרשמית והמעודכנת של הסידור מחנות האפליקציות.',
    this.storeUrl = 'https://play.google.com/store/apps/details?id=com.mendyn.siddur.siddur_app_online',
    this.storeUrlAndroid =
        'https://play.google.com/store/apps/details?id=com.mendyn.siddur.siddur_app_online',
    this.storeUrlIos = '',
    this.weddingBanner = const WeddingBannerConfig(),
    this.dedication = const DedicationConfig(),
    this.tzedakah = const TzedakahConfig(),
  });

  factory RemoteAppConfig.fromJson(Map<String, dynamic> json) {
    return RemoteAppConfig(
      manifestVersion: json['manifest_version'] as int? ?? 2,
      minVersion: json['min_version'] as int? ?? 1,
      isAppDisabled: json['is_app_disabled'] as bool? ?? false,
      disableMessage: json['disable_message'] as String? ??
          'גרסה זו אינה נתמכת עוד. אנא הורד את הגרסה הרשמית והמעודכנת של הסידור מחנות האפליקציות.',
      storeUrl: json['store_url'] as String? ?? '',
      storeUrlAndroid: json['store_url_android'] as String? ?? (json['store_url'] as String? ?? ''),
      storeUrlIos: json['store_url_ios'] as String? ?? (json['store_url'] as String? ?? ''),
      weddingBanner: WeddingBannerConfig.fromJson(json['wedding_banner'] as Map<String, dynamic>?),
      dedication: DedicationConfig.fromJson(json['dedication'] as Map<String, dynamic>?),
      tzedakah: TzedakahConfig.fromJson(json['tzedakah'] as Map<String, dynamic>?),
    );
  }
}

class PdfManager {
  static String baseUrl =
      'https://raw.githubusercontent.com/bnq9705-creator/siddur/shortcuts-test/pdfs/';

  /// כל 18 קבצי הסידור, התורה, התהילים והתניא מצורפים בבאנדל לשימוש מיידי אופליין (ויכולים להתעדכן מרחוק!)
  static const Set<String> bundledPdfFiles = {
    '02_shacharit_chol.pdf',
    '03_mincha_chol.pdf',
    '04_arvit_chol.pdf',
    '05_kriat_shema_mita.pdf',
    'birkat_amazon.pdf',
    'rosh_chodesh.pdf',
    'kiddush_levana.pdf',
    'sheva_brachot.pdf',
    'yahrzeit_ashkava.pdf',
    'chanukah_purim_omer.pdf',
    'torah_readings.pdf',
    'special_readings.pdf',
    'tehillim.pdf',
    'tanya.pdf',
    'birchot_hanehenin.pdf',
    'musaf_chol_hamoed.pdf',
    'hoshanot.pdf',
    'haggadah.pdf',
    'taanit_selichot.pdf',
  };

  /// כל הקבצים הנתמכים בסידור המלא (19 מודולים)
  static const List<String> pdfFiles = [
    '02_shacharit_chol.pdf',
    '03_mincha_chol.pdf',
    '04_arvit_chol.pdf',
    '05_kriat_shema_mita.pdf',
    'birkat_amazon.pdf',
    'rosh_chodesh.pdf',
    'kiddush_levana.pdf',
    'sheva_brachot.pdf',
    'yahrzeit_ashkava.pdf',
    'chanukah_purim_omer.pdf',
    'torah_readings.pdf',
    'special_readings.pdf',
    'taanit_selichot.pdf',
    'tehillim.pdf',
    'tanya.pdf',
    'birchot_hanehenin.pdf',
    'musaf_chol_hamoed.pdf',
    'hoshanot.pdf',
    'haggadah.pdf',
  ];

  /// סדר עדיפות ההורדה ברקע: קודם קבצי העזר החיוניים ליומיום ורק אח"כ ספרים כבדים
  static const List<String> orderedPdfFiles = [
    '02_shacharit_chol.pdf',
    '03_mincha_chol.pdf',
    '04_arvit_chol.pdf',
    '05_kriat_shema_mita.pdf',
    'birkat_amazon.pdf',
    'rosh_chodesh.pdf',
    'kiddush_levana.pdf',
    'chanukah_purim_omer.pdf',
    'sheva_brachot.pdf',
    'yahrzeit_ashkava.pdf',
    'torah_readings.pdf',
    'special_readings.pdf',
    'taanit_selichot.pdf',
    'musaf_chol_hamoed.pdf',
    'hoshanot.pdf',
    'birchot_hanehenin.pdf',
    'tehillim.pdf',
    'tanya.pdf',
    'haggadah.pdf',
  ];

  static const Map<String, String> _defaultTitles = {
    '02_shacharit_chol.pdf': 'ברכות השחר ושחרית לחול',
    '03_mincha_chol.pdf': 'מנחה לחול',
    '04_arvit_chol.pdf': 'ערבית לחול',
    '05_kriat_shema_mita.pdf': 'קריאת שמע על המיטה',
    'birkat_amazon.pdf': 'ברכת המזון ומעין שלוש',
    'rosh_chodesh.pdf': 'הלל ומוסף לראש חודש',
    'kiddush_levana.pdf': 'קידוש לבנה',
    'sheva_brachot.pdf': 'שבע ברכות וברכת אירוסין',
    'yahrzeit_ashkava.pdf': 'לימוד ליארצייט / אל מלא רחמים',
    'chanukah_purim_omer.pdf': 'חנוכה, מגילה וספירת העומר',
    'torah_readings.pdf': 'קריאת התורה לשני וחמישי',
    'special_readings.pdf': 'קריאות התורה למועדים ותעניות',
    'taanit_selichot.pdf': 'אבינו מלכנו וסליחות לתעניות',
    'tehillim.pdf': 'ספר תהילים המלא',
    'tanya.pdf': 'ספר התניא — לקוטי אמרים',
    'birchot_hanehenin.pdf': 'ברכות הנהנין ונטילת ידים',
    'musaf_chol_hamoed.pdf': 'מוסף לחול המועד',
    'hoshanot.pdf': 'סדר הושענות והושענא רבה',
    'haggadah.pdf': 'הגדה של פסח',
  };

  static final StreamController<Map<String, dynamic>> downloadProgressStream =
      StreamController<Map<String, dynamic>>.broadcast();

  static final ValueNotifier<RemoteAppConfig> configNotifier =
      ValueNotifier<RemoteAppConfig>(const RemoteAppConfig());

  static RemoteAppConfig get config => configNotifier.value;

  static const String _cachedManifestKey = 'cached_manifest_json_v2';
  static const int currentAppVersion = 1;

  static bool _isQueueRunning = false;
  static Future<Map<String, dynamic>?>? _inFlightManifestFetch;
  static Map<String, dynamic>? _remoteManifest;
  static final Map<String, Future<String>> _inFlightFileTasks = {};

  static Future<Directory> _getPdfDir() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final pdfDir = Directory('${docsDir.path}/siddur_pdfs');
    if (!await pdfDir.exists()) {
      await pdfDir.create(recursive: true);
    }
    return pdfDir;
  }

  /// טוען את קונפיגורציית האפליקציה השמורה בזיכרון המכשיר כדי שתהיה זמינה מיד גם ללא רשת.
  static Future<void> loadCachedConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cachedManifestKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _remoteManifest = decoded;
          configNotifier.value = RemoteAppConfig.fromJson(decoded);
        }
      }
    } catch (_) {}
  }

  static String getFileTitle(String fileName) {
    final files = _remoteManifest?['files'];
    if (files is Map && files[fileName] is Map) {
      final t = files[fileName]['title'] as String?;
      if (t != null && t.trim().isNotEmpty) return t;
    }
    return _defaultTitles[fileName] ?? fileName;
  }

  static bool isBundled(String fileName) => bundledPdfFiles.contains(fileName);

  /// מושך את manifest.json מהשרת (או מחזיר קאש אם הטעינה נכשלת).
  static Future<Map<String, dynamic>?> fetchManifest({bool forceRefresh = false}) async {
    if (!forceRefresh && _remoteManifest != null) {
      return _remoteManifest;
    }
    if (_inFlightManifestFetch != null) {
      return _inFlightManifestFetch!;
    }
    _inFlightManifestFetch = _doFetchManifest(forceRefresh: forceRefresh);
    try {
      return await _inFlightManifestFetch!;
    } finally {
      _inFlightManifestFetch = null;
    }
  }

  static Future<Map<String, dynamic>?> _doFetchManifest({bool forceRefresh = false}) async {
    try {
      final suffix = forceRefresh ? '?t=${DateTime.now().millisecondsSinceEpoch}' : '';
      final url = '${baseUrl}manifest.json$suffix';
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) {
          _remoteManifest = decoded;
          configNotifier.value = RemoteAppConfig.fromJson(decoded);
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(_cachedManifestKey, jsonEncode(decoded));
          } catch (_) {}
          return _remoteManifest;
        }
      }
    } catch (_) {}

    if (_remoteManifest == null) {
      await loadCachedConfig();
    }
    return _remoteManifest;
  }

  static int getMinVersion() => config.minVersion;
  static bool isAppDisabled() => config.isAppDisabled;
  static String getDisableMessage() => config.disableMessage;

  static String getStoreUrl() {
    if (Platform.isIOS && config.storeUrlIos.isNotEmpty) {
      return config.storeUrlIos;
    }
    if (config.storeUrlAndroid.isNotEmpty) {
      return config.storeUrlAndroid;
    }
    return config.storeUrl;
  }

  /// מעתיק קבצי ליבה מתוך ה-assets למסלול ה-Documents אם הם טרם הועתקו
  static Future<String?> _ensureBundledExtracted(String fileName) async {
    if (!bundledPdfFiles.contains(fileName)) return null;
    final dir = await _getPdfDir();
    final target = File('${dir.path}/$fileName');
    final prefs = await SharedPreferences.getInstance();
    final localVer = prefs.getInt('pdf_version_$fileName') ?? 0;

    if (await target.exists() && await target.length() > 100 && localVer >= 1) {
      return target.path;
    }

    try {
      final byteData = await rootBundle.load('assets/pdfs/$fileName');
      final bytes = byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes);
      final tmp = File('${dir.path}/$fileName.asset.tmp');
      await tmp.writeAsBytes(bytes, flush: true);
      if (await target.exists()) {
        await target.delete();
      }
      await tmp.rename(target.path);
      if (localVer < 1) {
        await prefs.setInt('pdf_version_$fileName', 1);
      }
      return target.path;
    } catch (_) {
      return (await target.exists() && await target.length() > 100) ? target.path : null;
    }
  }

  /// מוחק עותק פגום מקומית ומחלץ מחדש מהבאנדל או מוריד מחדש מהרשת
  static Future<String> forceReExtractOrDownload(
    String fileName, {
    void Function(double progress)? onProgress,
  }) async {
    final cleanName = fileName.contains('/') ? fileName.split('/').last : fileName;
    final dir = await _getPdfDir();
    final target = File('${dir.path}/$cleanName');
    if (await target.exists()) {
      await target.delete();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('pdf_version_$cleanName');
    return getPdfPath(cleanName, onProgress: onProgress);
  }

  static Future<void> extractAllBundledAssets() async {
    for (final fileName in bundledPdfFiles) {
      await _ensureBundledExtracted(fileName);
    }
  }

  static Future<void> syncSilentlyInBackground({bool force = false}) async {
    final now = DateTime.now();
    if (!force &&
        _lastSilentSync != null &&
        now.difference(_lastSilentSync!) < const Duration(minutes: 15)) {
      return;
    }
    _lastSilentSync = now;
    try {
      await fetchManifest(forceRefresh: true);
      await checkForUpdates();
    } catch (_) {}
  }

  static DateTime? _lastSilentSync;

  /// בדיקת עדכונים מהשרת + חילוץ קבצי הליבה מהבאנדל + הורדת קבצים נדרשים ברקע
  static void startBackgroundDownloadQueue() {
    if (_isQueueRunning) return;
    _isQueueRunning = true;
    _runQueue().whenComplete(() => _isQueueRunning = false);
  }

  static Future<void> _runQueue() async {
    await loadCachedConfig();
    await extractAllBundledAssets();
    await fetchManifest(forceRefresh: true);

    final filesMap = _remoteManifest?['files'] as Map<String, dynamic>?;
    final prefs = await SharedPreferences.getInstance();

    int doneCount = 0;
    for (final fileName in orderedPdfFiles) {
      try {
        final localVer = prefs.getInt('pdf_version_$fileName') ?? 0;
        final remoteVer = _remoteVersionFor(filesMap, fileName) ?? (isBundled(fileName) ? 1 : 0);
        final alreadyLocal = await isFileDownloaded(fileName);

        if (!alreadyLocal || (remoteVer > localVer && remoteVer > 0)) {
          await getPdfPath(fileName, onProgress: (p) {
            downloadProgressStream.add({
              'file': fileName,
              'title': getFileTitle(fileName),
              'progress': p,
              'index': doneCount + 1,
              'total': orderedPdfFiles.length,
            });
          });
        }
      } catch (_) {
        // ממשיכים לקובץ הבא מבלי להקריס את תור הרקע
      }
      doneCount++;
    }
  }

  static int? _remoteVersionFor(Map<String, dynamic>? filesMap, String fileName) {
    final entry = filesMap?[fileName];
    if (entry is Map && entry['version'] is int) {
      return entry['version'] as int;
    }
    return null;
  }

  static String _remoteUrlFor(Map<String, dynamic>? filesMap, String fileName) {
    final entry = filesMap?[fileName];
    if (entry is Map && entry['url'] is String && (entry['url'] as String).isNotEmpty) {
      return entry['url'] as String;
    }
    return '$baseUrl$fileName';
  }

  /// בודק ומוריד עדכונים לקבצים שכבר קיימים במכשיר (אם גרסת המניפסט עלתה)
  static Future<void> checkForUpdates() async {
    final manifest = await fetchManifest(forceRefresh: true);
    if (manifest == null) return;

    final filesMap = manifest['files'] as Map<String, dynamic>?;
    if (filesMap == null) return;

    final prefs = await SharedPreferences.getInstance();
    for (final fileName in orderedPdfFiles) {
      final remoteVer = _remoteVersionFor(filesMap, fileName);
      if (remoteVer == null) continue;
      final localVer = prefs.getInt('pdf_version_$fileName') ?? 0;
      if (await isFileDownloaded(fileName) && remoteVer > localVer) {
        try {
          await _downloadFromNetwork(
            fileName: fileName,
            url: _remoteUrlFor(filesMap, fileName),
            targetVersion: remoteVer,
          );
        } catch (_) {}
      }
    }
  }

  static Future<bool> isFileDownloaded(String fileName) async {
    final dir = await _getPdfDir();
    final file = File('${dir.path}/$fileName');
    if (await file.exists()) return true;
    return isBundled(fileName);
  }

  /// מחזיר האם הקובץ קיים פיזית כרגע בדיסק (ללא הסתמכות על ה-asset bundle בלבד)
  static Future<bool> isFileCachedOnDisk(String fileName) async {
    final dir = await _getPdfDir();
    return File('${dir.path}/$fileName').exists();
  }

  static Future<bool> areAllFilesDownloaded() async {
    for (final fileName in orderedPdfFiles) {
      if (!await isFileCachedOnDisk(fileName) && !isBundled(fileName)) {
        return false;
      }
    }
    return true;
  }

  static Future<int> countAvailableLocally() async {
    int count = 0;
    for (final fileName in pdfFiles) {
      if (await isFileCachedOnDisk(fileName) || isBundled(fileName)) {
        count++;
      }
    }
    return count;
  }

  /// מחזיר את הנתיב המקומי לקובץ (מתחיל מחילוץ asset מובנה או מהורדה עם תמיכת עדכון גרסה)
  static Future<String> getPdfPath(
    String fileName, {
    void Function(double progress)? onProgress,
  }) {
    final cleanName = fileName.contains('/') ? fileName.split('/').last : fileName;
    final inFlight = _inFlightFileTasks[cleanName];
    if (inFlight != null) {
      return inFlight;
    }
    final task = _resolvePdfPath(cleanName, onProgress: onProgress);
    _inFlightFileTasks[cleanName] = task;
    return task.whenComplete(() => _inFlightFileTasks.remove(cleanName));
  }

  static Future<String> _resolvePdfPath(
    String cleanName, {
    void Function(double progress)? onProgress,
  }) async {
    final dir = await _getPdfDir();
    final localFile = File('${dir.path}/$cleanName');

    // 1. אם זה קובץ ליבה מובנה וטרם חולץ — מחלצים מיד אופליין!
    if (isBundled(cleanName) && !await localFile.exists()) {
      final extracted = await _ensureBundledExtracted(cleanName);
      if (extracted != null) {
        onProgress?.call(1.0);
        return extracted;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final localVer = prefs.getInt('pdf_version_$cleanName') ?? (await localFile.exists() ? 1 : 0);
    final filesMap = _remoteManifest?['files'] as Map<String, dynamic>?;
    final remoteVer = _remoteVersionFor(filesMap, cleanName);

    // 2. אם הקובץ קיים ואין גרסה חדשה יותר ידועה — מחזירים מיד
    if (await localFile.exists() && (remoteVer == null || localVer >= remoteVer)) {
      onProgress?.call(1.0);
      return localFile.path;
    }

    // 3. מנסים להוריד מהרשת (בין אם חסר ובין אם יצאה גרסה חדשה במניפסט)
    final targetVer = remoteVer ?? 1;
    final downloadUrl = _remoteUrlFor(filesMap, cleanName);
    try {
      return await _downloadFromNetwork(
        fileName: cleanName,
        url: downloadUrl,
        targetVersion: targetVer,
        onProgress: onProgress,
      );
    } catch (e) {
      // אם יש גרסה מקומית ישנה יותר והמשתמש ללא רשת — לא חוסמים את התפילה!
      if (await localFile.exists()) {
        onProgress?.call(1.0);
        return localFile.path;
      }
      rethrow;
    }
  }

  static Future<String> _downloadFromNetwork({
    required String fileName,
    required String url,
    required int targetVersion,
    void Function(double progress)? onProgress,
  }) async {
    final dir = await _getPdfDir();
    final localFile = File('${dir.path}/$fileName');
    final tempFile = File('${dir.path}/$fileName.tmp');

    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request).timeout(const Duration(seconds: 25));

      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode} בעת הורדת $fileName');
      }

      final totalBytes = response.contentLength ?? 0;
      int receivedBytes = 0;

      final sink = tempFile.openWrite();
      try {
        await for (final chunk in response.stream) {
          sink.add(chunk);
          receivedBytes += chunk.length;
          if (totalBytes > 0) {
            onProgress?.call((receivedBytes / totalBytes).clamp(0.0, 1.0));
          }
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      if (await localFile.exists()) {
        await localFile.delete();
      }
      await tempFile.rename(localFile.path);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('pdf_version_$fileName', targetVersion);
      onProgress?.call(1.0);
      return localFile.path;
    } catch (e) {
      if (await tempFile.exists()) {
        try {
          await tempFile.delete();
        } catch (_) {}
      }
      rethrow;
    } finally {
      client.close();
    }
  }

  /// מוריד מיידית את כל הקבצים המשניים החסרים למכשיר (למשתמשים שרוצים את הכל אופליין)
  static Future<void> downloadAllMissingNow({
    void Function(int completed, int total, String currentFile)? onFileProgress,
  }) async {
    await fetchManifest(forceRefresh: true);
    int i = 0;
    for (final fileName in orderedPdfFiles) {
      i++;
      onFileProgress?.call(i, orderedPdfFiles.length, getFileTitle(fileName));
      await getPdfPath(fileName);
    }
  }

  /// ניקוי קבצים שהורדו מהרשת (קבצי הליבה יחולצו מחדש מהאפליקציה לפי הצורך)
  static Future<void> clearCache() async {
    final dir = await _getPdfDir();
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
    final prefs = await SharedPreferences.getInstance();
    for (final file in pdfFiles) {
      await prefs.remove('pdf_version_$file');
    }
  }
}
