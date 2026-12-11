import 'dart:convert';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:kosher_dart/kosher_dart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'chabad_dates.dart';
import 'parashot_data.dart';

class ZmanimCity {
  final String id;
  final String continentId;
  final String cityName;
  final String nameHe;
  final String countryLabel;
  final double lat;
  final double lon;
  final double elevation;
  final bool isInIsrael;
  final String timeZoneId;

  const ZmanimCity({
    required this.id,
    required this.continentId,
    required this.cityName,
    required this.nameHe,
    required this.countryLabel,
    this.lat = 31.7781,
    this.lon = 35.2353,
    this.elevation = 0,
    required this.isInIsrael,
    this.timeZoneId = 'Asia/Jerusalem',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'continentId': continentId,
        'cityName': cityName,
        'nameHe': nameHe,
        'countryLabel': countryLabel,
        'lat': lat,
        'lon': lon,
        'elevation': elevation,
        'isInIsrael': isInIsrael,
        'timeZoneId': timeZoneId,
      };

  factory ZmanimCity.fromJson(Map<String, dynamic> json) {
    final continent = json['continentId'] as String? ?? 'israel';
    return ZmanimCity(
      id: json['id'] as String? ?? 'jerusalem',
      continentId: continent,
      cityName: json['cityName'] as String? ?? 'Jerusalem',
      nameHe: json['nameHe'] as String? ?? 'ירושלים',
      countryLabel: json['countryLabel'] as String? ?? (continent == 'israel' ? 'ישראל' : 'חו"ל'),
      lat: (json['lat'] as num?)?.toDouble() ?? 31.7781,
      lon: (json['lon'] as num?)?.toDouble() ?? 35.2353,
      elevation: (json['elevation'] as num?)?.toDouble() ?? 0.0,
      isInIsrael: json['isInIsrael'] as bool? ?? (continent == 'israel'),
      timeZoneId: json['timeZoneId'] as String? ?? (continent == 'israel' ? 'Asia/Jerusalem' : ''),
    );
  }
}

class ZmanEntry {
  final String key;
  final String titleHe;
  final String subtitleHe;
  final DateTime? time;
  final String formattedTime;
  final bool isHighlighted;

  const ZmanEntry({
    required this.key,
    required this.titleHe,
    required this.subtitleHe,
    required this.time,
    required this.formattedTime,
    this.isHighlighted = false,
  });
}

class DailyZmanimReport {
  final ZmanimCity city;
  final DateTime date;
  final String hebrewDateFull;
  final String parashaTitle;
  final List<String> halachicReminders;
  final List<ZmanEntry> entries;
  final bool isFromWeb;
  final String clockTypeLabel;

  const DailyZmanimReport({
    required this.city,
    required this.date,
    required this.hebrewDateFull,
    required this.parashaTitle,
    required this.halachicReminders,
    required this.entries,
    required this.isFromWeb,
    this.clockTypeLabel = '',
  });

  ZmanEntry? findEntry(String key) {
    for (final e in entries) {
      if (e.key == key) return e;
    }
    return null;
  }

  ZmanEntry? getNextUpcomingZman(DateTime now) {
    for (final e in entries) {
      final t = e.time;
      if (t != null && t.isAfter(now)) return e;
    }
    return null;
  }
}

class ZmanimService {
  static const String _apiBase = 'https://zmanei-halacha-backend.onrender.com/api';
  static bool _tzInitialized = false;

  static void ensureTimeZonesInitialized() {
    if (!_tzInitialized) {
      tzdata.initializeTimeZones();
      _tzInitialized = true;
    }
  }

  static const String _prefCityKey = 'selected_zmanim_city_json_v2';
  static const String _cachePrefix = 'zmanim_api_v2_';
  static const String _initCitiesCacheKey = 'zmanim_init_cities_v1';

  static const List<ZmanimCity> curatedCities = [
    ZmanimCity(
      id: 'jerusalem',
      continentId: 'israel',
      cityName: 'Jerusalem',
      nameHe: 'ירושלים',
      countryLabel: 'ישראל',
      lat: 31.7781,
      lon: 35.2353,
      elevation: 780,
      isInIsrael: true,
      timeZoneId: 'Asia/Jerusalem',
    ),
    ZmanimCity(
      id: 'kfar-habad',
      continentId: 'israel',
      cityName: 'Kfar Habad',
      nameHe: 'כפר חב"ד',
      countryLabel: 'ישראל',
      lat: 31.9922,
      lon: 34.8511,
      elevation: 40,
      isInIsrael: true,
      timeZoneId: 'Asia/Jerusalem',
    ),
    ZmanimCity(
      id: 'tel-aviv-yafo',
      continentId: 'israel',
      cityName: 'Tel Aviv-Yafo',
      nameHe: 'תל אביב',
      countryLabel: 'ישראל',
      lat: 32.0853,
      lon: 34.7818,
      elevation: 15,
      isInIsrael: true,
      timeZoneId: 'Asia/Jerusalem',
    ),
    ZmanimCity(
      id: 'bnei-brak',
      continentId: 'israel',
      cityName: 'Bnei Brak',
      nameHe: 'בני ברק',
      countryLabel: 'ישראל',
      lat: 32.0807,
      lon: 34.8338,
      elevation: 35,
      isInIsrael: true,
      timeZoneId: 'Asia/Jerusalem',
    ),
    ZmanimCity(
      id: 'safed',
      continentId: 'israel',
      cityName: 'Safed',
      nameHe: 'צפת',
      countryLabel: 'ישראל',
      lat: 32.9646,
      lon: 35.4960,
      elevation: 850,
      isInIsrael: true,
      timeZoneId: 'Asia/Jerusalem',
    ),
    ZmanimCity(
      id: 'haifa',
      continentId: 'israel',
      cityName: 'Haifa',
      nameHe: 'חיפה',
      countryLabel: 'ישראל',
      lat: 32.7940,
      lon: 34.9896,
      elevation: 120,
      isInIsrael: true,
      timeZoneId: 'Asia/Jerusalem',
    ),
    ZmanimCity(
      id: 'rehovot',
      continentId: 'israel',
      cityName: 'Rehovot',
      nameHe: 'רחובות',
      countryLabel: 'ישראל',
      lat: 31.8928,
      lon: 34.8113,
      elevation: 45,
      isInIsrael: true,
      timeZoneId: 'Asia/Jerusalem',
    ),
    ZmanimCity(
      id: 'kiryat-malakhi',
      continentId: 'israel',
      cityName: 'Kiryat Malakhi',
      nameHe: 'קריית מלאכי',
      countryLabel: 'ישראל',
      lat: 31.7307,
      lon: 34.7460,
      elevation: 65,
      isInIsrael: true,
      timeZoneId: 'Asia/Jerusalem',
    ),
    ZmanimCity(
      id: 'migdal-haemek',
      continentId: 'israel',
      cityName: 'Migdal HaEmek',
      nameHe: 'מגדל העמק',
      countryLabel: 'ישראל',
      lat: 32.6776,
      lon: 35.2407,
      elevation: 240,
      isInIsrael: true,
      timeZoneId: 'Asia/Jerusalem',
    ),
    ZmanimCity(
      id: 'petah-tikva',
      continentId: 'israel',
      cityName: 'Petah Tikva',
      nameHe: 'פתח תקווה',
      countryLabel: 'ישראל',
      lat: 32.0840,
      lon: 34.8878,
      elevation: 50,
      isInIsrael: true,
      timeZoneId: 'Asia/Jerusalem',
    ),
    ZmanimCity(
      id: 'ashdod',
      continentId: 'israel',
      cityName: 'Ashdod',
      nameHe: 'אשדוד',
      countryLabel: 'ישראל',
      lat: 31.8044,
      lon: 34.6553,
      elevation: 20,
      isInIsrael: true,
      timeZoneId: 'Asia/Jerusalem',
    ),
    ZmanimCity(
      id: 'eilat',
      continentId: 'israel',
      cityName: 'Eilat',
      nameHe: 'אילת',
      countryLabel: 'ישראל',
      lat: 29.5577,
      lon: 34.9519,
      elevation: 15,
      isInIsrael: true,
      timeZoneId: 'Asia/Jerusalem',
    ),
    ZmanimCity(
      id: 'ny-brooklyn',
      continentId: 'northAmerica',
      cityName: 'NY, Brooklyn',
      nameHe: 'ניו יורק, ברוקלין (770)',
      countryLabel: 'צפון אמריקה',
      lat: 40.6690,
      lon: -73.9429,
      elevation: 20,
      isInIsrael: false,
      timeZoneId: 'America/New_York',
    ),
    ZmanimCity(
      id: 'fl-miami',
      continentId: 'northAmerica',
      cityName: 'FL, Miami',
      nameHe: 'פלורידה, מיאמי',
      countryLabel: 'צפון אמריקה',
      lat: 25.7617,
      lon: -80.1918,
      elevation: 2,
      isInIsrael: false,
      timeZoneId: 'America/New_York',
    ),
    ZmanimCity(
      id: 'uk-london',
      continentId: 'europe',
      cityName: 'UK, London',
      nameHe: 'בריטניה, לונדון',
      countryLabel: 'אירופה',
      lat: 51.5074,
      lon: -0.1278,
      elevation: 25,
      isInIsrael: false,
      timeZoneId: 'Europe/London',
    ),
    ZmanimCity(
      id: 'france-paris',
      continentId: 'europe',
      cityName: 'France, Paris',
      nameHe: 'צרפת, פריז',
      countryLabel: 'אירופה',
      lat: 48.8566,
      lon: 2.3522,
      elevation: 35,
      isInIsrael: false,
      timeZoneId: 'Europe/Paris',
    ),
  ];

  static const Map<String, String> _continentLabels = {
    'israel': 'ישראל',
    'northAmerica': 'צפון אמריקה',
    'europe': 'אירופה',
    'southAmerica': 'דרום אמריקה',
    'centralAmerica': 'מרכז אמריקה',
    'asia': 'אסיה',
    'africa': 'אפריקה',
    'australia': 'אוסטרליה',
  };

  static ZmanimCity defaultCity({bool isInIsrael = true}) =>
      isInIsrael ? curatedCities.first : curatedCities[12];

  static Future<ZmanimCity> getSelectedCity({bool defaultIsrael = true}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefCityKey);
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw);
        if (map is Map<String, dynamic>) {
          final id = map['id'] as String?;
          final continentId = map['continentId'] as String?;
          final cityName = map['cityName'] as String?;
          if (id != null &&
              !id.startsWith('gps_') &&
              continentId != null &&
              continentId.isNotEmpty &&
              cityName != null &&
              cityName.isNotEmpty) {
            return ZmanimCity.fromJson(map);
          }
        }
      }
    } catch (_) {}
    final def = defaultCity(isInIsrael: defaultIsrael);
    await saveSelectedCity(def);
    return def;
  }

  static Future<void> saveSelectedCity(ZmanimCity city) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefCityKey, jsonEncode(city.toJson()));
    } catch (_) {}
  }

  /// טוען את כל 400+ הערים של zmanim.org.il (שמור בקאש) עם עדיפות לערים בישראל ולערים מרכזיות
  static Future<List<ZmanimCity>> getAllZmanimOrgCities() async {
    Map<String, dynamic>? decoded;
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_initCitiesCacheKey);
    if (cached != null && cached.isNotEmpty) {
      try {
        final obj = jsonDecode(cached);
        if (obj is Map<String, dynamic>) decoded = obj;
      } catch (_) {}
    }

    try {
      final resp = await http.get(Uri.parse('$_apiBase/init')).timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final obj = jsonDecode(utf8.decode(resp.bodyBytes));
        if (obj is Map<String, dynamic> && obj['cities'] is Map) {
          decoded = obj;
          await prefs.setString(_initCitiesCacheKey, jsonEncode(obj));
        }
      }
    } catch (_) {}

    if (decoded == null || decoded['cities'] is! Map) {
      return curatedCities;
    }

    final citiesByContinent = decoded['cities'] as Map<String, dynamic>;
    final curatedMap = <String, ZmanimCity>{
      for (final c in curatedCities) '${c.continentId}::${c.cityName}': c,
    };

    final result = <ZmanimCity>[];
    final seen = <String>{};

    const order = [
      'israel',
      'northAmerica',
      'europe',
      'asia',
      'southAmerica',
      'centralAmerica',
      'africa',
      'australia',
    ];

    for (final contId in order) {
      final list = citiesByContinent[contId];
      if (list is! List) continue;
      for (final item in list) {
        if (item is! Map) continue;
        final cityName = item['cityName']?.toString() ?? '';
        final cityNameHe = item['cityNameHe']?.toString() ?? cityName;
        if (cityName.isEmpty) continue;
        final key = '$contId::$cityName';
        if (!seen.add(key)) continue;

        final known = curatedMap[key];
        if (known != null) {
          result.add(known);
        } else {
          result.add(ZmanimCity(
            id: '${contId}_$cityName'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_'),
            continentId: contId,
            cityName: cityName,
            nameHe: cityNameHe,
            countryLabel: _continentLabels[contId] ?? contId,
            isInIsrael: contId == 'israel',
            timeZoneId: contId == 'israel' ? 'Asia/Jerusalem' : '',
          ));
        }
      }
    }

    return result.isNotEmpty ? result : curatedCities;
  }

  /// מאתר GPS וננעל על העיר הרשמית הקרובה ביותר מבין הערים של zmanim.org.il (עד 150 ק"מ).
  /// אם המשתמש רחוק מכל עיר מוכרת (למשל סימולטור בסן פרנסיסקו) מחזיר null כדי לשמור על דיוק האתר.
  static Future<ZmanimCity?> detectGpsCity() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      return null;
    }

    Position? pos = await Geolocator.getLastKnownPosition();
    pos ??= await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.low),
    ).timeout(const Duration(seconds: 7));

    ZmanimCity? nearest;
    double bestKm = double.infinity;
    for (final c in curatedCities) {
      final km = _distanceKm(pos.latitude, pos.longitude, c.lat, c.lon);
      if (km < bestKm) {
        bestKm = km;
        nearest = c;
      }
    }

    if (nearest != null && bestKm <= 150.0) {
      await saveSelectedCity(nearest);
      return nearest;
    }
    return null;
  }

  static double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    const rad = math.pi / 180.0;
    final dLat = (lat2 - lat1) * rad;
    final dLon = (lon2 - lon1) * rad;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * rad) * math.cos(lat2 * rad) * math.sin(dLon / 2) * math.sin(dLon / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static String _formatHm(DateTime? dt, tz.Location? location) {
    if (dt == null) return '--:--';
    final zoned = location != null ? tz.TZDateTime.from(dt.toUtc(), location) : dt;
    return '${zoned.hour.toString().padLeft(2, '0')}:${zoned.minute.toString().padLeft(2, '0')}';
  }

  static tz.Location? _resolveLocation(String timeZoneId) {
    if (timeZoneId.isEmpty) return null;
    ensureTimeZonesInitialized();
    try {
      return tz.getLocation(timeZoneId);
    } catch (_) {
      return null;
    }
  }

  static DateTime _parseWebHm(DateTime date, String hm, tz.Location? loc) {
    final parts = hm.trim().split(':');
    final h = int.tryParse(parts.isNotEmpty ? parts[0] : '0') ?? 0;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    if (loc != null) {
      return tz.TZDateTime(loc, date.year, date.month, date.day, h, m);
    }
    return DateTime(date.year, date.month, date.day, h, m);
  }

  static String _formatPadHm(String hm) {
    final parts = hm.trim().split(':');
    if (parts.length < 2) return hm;
    return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
  }

  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// מושך זמנים מדויקים 100% מ-API של zmanim.org.il (עבור -7..+7 ימים), עם קאש יומי מקומי.
  /// למערכת התראות פנימית (מעבר ל-7 ימים או ללא אינטרנט) חוזר לחישוב מקומי עם isFromWeb=false.
  static Future<DailyZmanimReport> getZmanimForDate(
    ZmanimCity city,
    DateTime date, {
    bool forceRefresh = false,
  }) async {
    final offline = computeOfflineZmanim(city, date);
    final now = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);
    final targetMidnight = DateTime(date.year, date.month, date.day);
    final dayOffset = targetMidnight.difference(todayMidnight).inDays;

    if (dayOffset < -7 || dayOffset > 7) {
      return offline;
    }

    final cacheKey =
        '$_cachePrefix${city.continentId}_${city.cityName.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}_${_dateKey(targetMidnight)}';

    try {
      final prefs = await SharedPreferences.getInstance();
      if (!forceRefresh) {
        final cached = prefs.getString(cacheKey);
        if (cached != null && cached.isNotEmpty) {
          final parsed = jsonDecode(cached);
          if (parsed is Map<String, dynamic>) {
            return _buildReportFromApiResponse(offline, parsed);
          }
        }
      }

      final contEncoded = Uri.encodeComponent(city.continentId);
      final cityEncoded = Uri.encodeComponent(city.cityName);
      final query = dayOffset != 0 ? '?offset=$dayOffset' : '';
      final url = '$_apiBase/zmanim/$contEncoded/$cityEncoded$query';

      final resp = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
        if (decoded is Map<String, dynamic> &&
            decoded['success'] == true &&
            decoded['data'] is Map<String, dynamic>) {
          await prefs.setString(cacheKey, jsonEncode(decoded));
          return _buildReportFromApiResponse(offline, decoded);
        }
      }
    } catch (_) {}

    // גיבוי אונליין משני: עמוד האתר עצמו אם היום המבוקש הוא היום
    if (dayOffset == 0 && city.continentId == 'israel') {
      try {
        final slug = city.cityName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
        final resp = await http
            .get(Uri.parse('https://www.zmanim.org.il/zmanim/israel/$slug'))
            .timeout(const Duration(seconds: 8));
        if (resp.statusCode == 200) {
          final body = utf8.decode(resp.bodyBytes).replaceAll(r'\"', '"');
          final marker = '"initialZmanim":';
          final idx = body.indexOf(marker);
          if (idx != -1) {
            final sub = body.substring(idx + marker.length);
            final endIdx = sub.indexOf(',"initialParsha":');
            final jsonStr = endIdx != -1 ? sub.substring(0, endIdx) : sub;
            final dataObj = jsonDecode(jsonStr);
            if (dataObj is Map<String, dynamic> && dataObj['zmanim'] is Map) {
              return _buildReportFromApiResponse(offline, {'success': true, 'data': dataObj});
            }
          }
        }
      } catch (_) {}
    }

    return offline;
  }

  static DailyZmanimReport _buildReportFromApiResponse(
    DailyZmanimReport baseOffline,
    Map<String, dynamic> apiResponse,
  ) {
    final data = apiResponse['data'] as Map<String, dynamic>? ?? {};
    final z = data['zmanim'] as Map<String, dynamic>? ?? {};
    final dateInfo = apiResponse['dateInfo'] as Map<String, dynamic>? ?? {};
    final clockType = data['clockType'] as String? ?? '';
    final loc = _resolveLocation(baseOffline.city.timeZoneId);

    final hebrewDateFull = (dateInfo['hebrewDate'] as String?)?.isNotEmpty == true
        ? dateInfo['hebrewDate'] as String
        : baseOffline.hebrewDateFull;
    final parashaTitle = (dateInfo['parsha'] as String?)?.isNotEmpty == true
        ? dateInfo['parsha'] as String
        : baseOffline.parashaTitle;

    ZmanEntry? makeWebEntry(String key, String title, String sub, {bool highlight = false}) {
      final raw = z[key]?.toString().trim();
      if (raw == null || raw.isEmpty || !raw.contains(':')) return null;
      return ZmanEntry(
        key: key,
        titleHe: title,
        subtitleHe: sub,
        time: _parseWebHm(baseOffline.date, raw, loc),
        formattedTime: _formatPadHm(raw),
        isHighlighted: highlight,
      );
    }

    final jCal = JewishCalendar.fromDateTime(baseOffline.date)..inIsrael = baseOffline.city.isInIsrael;
    final showCandles = jCal.getDayOfWeek() == JewishDate.friday || jCal.isErevYomTov();
    final showTzeitShabbat = jCal.getDayOfWeek() == JewishDate.saturday || jCal.isYomTov();

    final entries = <ZmanEntry>[
      ?makeWebEntry('alotHashachar', 'עלות השחר', 'שיטת אדמו״ר הזקן (zmanim.org.il)'),
      ?makeWebEntry('zricha', 'נץ החמה (זריחה)', 'זמן הנץ הנראה במקום'),
      ?makeWebEntry('sofZmanKriatShma', 'סוף זמן קריאת שמע', '3 שעות זמניות לבעל התניא', highlight: true),
      ?makeWebEntry('chatzot', 'חצות היום והלילה', 'מחצית היום של אדה״ז'),
      ?makeWebEntry('minchaGedola', 'מנחה גדולה', 'זמן תחילת מנחה'),
      ?makeWebEntry('minchaKetana', 'מנחה קטנה', '9.5 שעות זמניות'),
      ?makeWebEntry('plagHaMincha', 'פלג המנחה', '10.75 שעות זמניות'),
      if (showCandles)
        ?makeWebEntry('hadlakatNerot', 'הדלקת נרות שבת', 'זמן ההדלקה הרשמי במקום', highlight: true),
      ?makeWebEntry('shkiaNireit', 'שקיעת החמה (נראית)', 'לסיום זמן מנחה והתחלת בין השמשות', highlight: true),
      ?makeWebEntry('shkiaAmitit', 'שקיעה אמיתית (אדה״ז)', 'לחישוב השעות הזמניות'),
      ?makeWebEntry('tzeitHaKochavim', 'צאת הכוכבים', 'זמן ערבית וקריאת שמע של לילה', highlight: true),
      if (showTzeitShabbat)
        ?makeWebEntry('tzeitShabbat', 'צאת השבת', 'צאת הכוכבים ותוספת שבת', highlight: true),
    ];

    if (entries.isEmpty) {
      return baseOffline;
    }

    return DailyZmanimReport(
      city: baseOffline.city,
      date: baseOffline.date,
      hebrewDateFull: hebrewDateFull,
      parashaTitle: parashaTitle,
      halachicReminders: baseOffline.halachicReminders,
      entries: entries,
      isFromWeb: true,
      clockTypeLabel: clockType,
    );
  }

  /// חישוב זמנים אופליין פנימי (בעיקר להתראות רקע או מעבר לטווח 7 ימים) לפי kosher_dart.
  static DailyZmanimReport computeOfflineZmanim(ZmanimCity city, DateTime date) {
    final loc = _resolveLocation(city.timeZoneId);
    final target = loc != null
        ? tz.TZDateTime(loc, date.year, date.month, date.day, 12)
        : DateTime(date.year, date.month, date.day, 12);

    final geo = GeoLocation.setLocation(
      city.nameHe,
      city.lat,
      city.lon,
      target,
      city.elevation,
    );
    final czc = ComplexZmanimCalendar.intGeoLocation(geo)..setCalendar(target);

    final jCal = JewishCalendar.fromDateTime(date)..inIsrael = city.isInIsrael;
    final hebrewDateFull = ChabadDates.formatHebrewDateFull(jCal);
    final parasha = getUpcomingParashaData(date, isInIsrael: city.isInIsrael);
    final reminders = ChabadDates.getDailyHalachicReminders(jCal);

    final alos26 = czc.getAlos26Degrees() ?? czc.getAlosBaalHatanya();
    final visibleSunrise = czc.getSunrise() ?? czc.getSunriseBaalHatanya();
    final sofShma = czc.getSofZmanShmaBaalHatanya();
    final chatzos = czc.getChatzos();
    final minchaGedola = czc.getMinchaGedolaBaalHatanya();
    final minchaKetana = czc.getMinchaKetanaBaalHatanya();
    final plag = czc.getPlagHaminchaBaalHatanya();
    final visibleSunset = czc.getSunset() ?? czc.getSunsetBaalHatanya();
    final rawTrueSunset = czc.getSunsetBaalHatanya();
    final trueSunset = (visibleSunset != null &&
            (rawTrueSunset == null || !rawTrueSunset.isAfter(visibleSunset)))
        ? visibleSunset.add(const Duration(minutes: 4))
        : rawTrueSunset;
    final tzais = czc.getSunsetOffsetByDegrees(96.833) ?? czc.getTzaisBaalHatanya();
    final candleLighting = visibleSunset?.subtract(const Duration(minutes: 18));
    final tzeitShabbat = tzais?.add(const Duration(minutes: 5));

    ZmanEntry make(String key, String title, String sub, DateTime? dt, {bool highlight = false}) {
      final zonedDt = (dt != null && loc != null) ? tz.TZDateTime.from(dt.toUtc(), loc) : dt;
      return ZmanEntry(
        key: key,
        titleHe: title,
        subtitleHe: sub,
        time: zonedDt,
        formattedTime: _formatHm(dt, loc),
        isHighlighted: highlight,
      );
    }

    final isErevShabbat = jCal.getDayOfWeek() == JewishDate.friday;
    final isShabbat = jCal.getDayOfWeek() == JewishDate.saturday;

    final entries = <ZmanEntry>[
      make('alotHashachar', 'עלות השחר', '120 דקות זמניות (26°) לפני הזריחה', alos26),
      make('zricha', 'נץ החמה (זריחה)', 'זמן הנץ הנראה במקום', visibleSunrise),
      make('sofZmanKriatShma', 'סוף זמן קריאת שמע', '3 שעות זמניות לבעל התניא', sofShma, highlight: true),
      make('chatzot', 'חצות היום והלילה', 'מחצית היום של אדה״ז', chatzos),
      make('minchaGedola', 'מנחה גדולה', 'מחצית השעה אחר חצות', minchaGedola),
      make('minchaKetana', 'מנחה קטנה', '9.5 שעות זמניות', minchaKetana),
      make('plagHaMincha', 'פלג המנחה', '10.75 שעות זמניות', plag),
      if (isErevShabbat)
        make('hadlakatNerot', 'הדלקת נרות שבת', '18 דקות לפני השקיעה הנראית', candleLighting, highlight: true),
      make('shkiaNireit', 'שקיעת החמה (נראית)', 'לסיום זמן מנחה והתחלת בין השמשות', visibleSunset, highlight: true),
      make('shkiaAmitit', 'שקיעה אמיתית (אדה״ז)', 'לחישוב השעות הזמניות', trueSunset),
      make('tzeitHaKochavim', 'צאת הכוכבים', 'שקיעת השמש 6° (זמן ערבית וק״ש)', tzais, highlight: true),
      if (isShabbat)
        make('tzeitShabbat', 'צאת השבת', 'צאת הכוכבים + תוספת שבת', tzeitShabbat, highlight: true),
    ];

    return DailyZmanimReport(
      city: city,
      date: date,
      hebrewDateFull: hebrewDateFull,
      parashaTitle: parasha != null ? 'פרשת ${parasha.hebrewName}' : '',
      halachicReminders: reminders,
      entries: entries,
      isFromWeb: false,
    );
  }
}
