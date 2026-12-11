import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:kosher_dart/kosher_dart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'chabad_dates.dart';
import 'tanya_data.dart';
import 'zmanim_service.dart';

class NotificationSettingsState {
  final bool shemaEnabled;
  final int shemaMinutesBefore;
  final bool omerEnabled;
  final bool tanyaEnabled;
  final int tanyaHour;
  final int tanyaMinute;
  final bool candlesEnabled;

  const NotificationSettingsState({
    this.shemaEnabled = false,
    this.shemaMinutesBefore = 15,
    this.omerEnabled = false,
    this.tanyaEnabled = false,
    this.tanyaHour = 9,
    this.tanyaMinute = 0,
    this.candlesEnabled = false,
  });

  bool get anyEnabled => shemaEnabled || omerEnabled || tanyaEnabled || candlesEnabled;
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const String _kShemaEnabled = 'notif_shema_enabled';
  static const String _kShemaMinutes = 'notif_shema_minutes_before';
  static const String _kOmerEnabled = 'notif_omer_enabled';
  static const String _kTanyaEnabled = 'notif_tanya_enabled';
  static const String _kTanyaHour = 'notif_tanya_hour';
  static const String _kTanyaMinute = 'notif_tanya_minute';
  static const String _kCandlesEnabled = 'notif_candles_enabled';

  static Future<void> init() async {
    if (_initialized) return;
    ZmanimService.ensureTimeZonesInitialized();
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(android: androidInit, iOS: darwinInit);
    try {
      await _plugin.initialize(settings);
      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init warning: $e');
    }
  }

  static Future<bool> requestPermissionIfNeeded() async {
    await init();
    bool granted = true;
    try {
      if (Platform.isAndroid) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final res = await androidImpl?.requestNotificationsPermission();
        if (res != null) granted = res;
      } else if (Platform.isIOS) {
        final iosImpl =
            _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
        final res = await iosImpl?.requestPermissions(alert: true, badge: true, sound: true);
        if (res != null) granted = res;
      }
    } catch (_) {}
    return granted;
  }

  static Future<NotificationSettingsState> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return NotificationSettingsState(
      shemaEnabled: prefs.getBool(_kShemaEnabled) ?? false,
      shemaMinutesBefore: prefs.getInt(_kShemaMinutes) ?? 15,
      omerEnabled: prefs.getBool(_kOmerEnabled) ?? false,
      tanyaEnabled: prefs.getBool(_kTanyaEnabled) ?? false,
      tanyaHour: prefs.getInt(_kTanyaHour) ?? 9,
      tanyaMinute: prefs.getInt(_kTanyaMinute) ?? 0,
      candlesEnabled: prefs.getBool(_kCandlesEnabled) ?? false,
    );
  }

  static Future<void> saveAndReschedule(NotificationSettingsState state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kShemaEnabled, state.shemaEnabled);
    await prefs.setInt(_kShemaMinutes, state.shemaMinutesBefore);
    await prefs.setBool(_kOmerEnabled, state.omerEnabled);
    await prefs.setBool(_kTanyaEnabled, state.tanyaEnabled);
    await prefs.setInt(_kTanyaHour, state.tanyaHour);
    await prefs.setInt(_kTanyaMinute, state.tanyaMinute);
    await prefs.setBool(_kCandlesEnabled, state.candlesEnabled);

    if (state.anyEnabled) {
      await requestPermissionIfNeeded();
    }
    await rescheduleAll(state: state);
  }

  static NotificationDetails _channelDetails(String channelId, String channelName, String desc) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: desc,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  /// מתזמן התראות ל-7 הימים הקרובים (סוף זמן ק"ש, ספירת העומר, תניא יומי, נרות שבת).
  static Future<void> rescheduleAll({NotificationSettingsState? state}) async {
    await init();
    if (!_initialized) return;

    final cfg = state ?? await loadSettings();
    try {
      await _plugin.cancelAll();
    } catch (_) {}

    if (!cfg.anyEnabled) return;

    final city = await ZmanimService.getSelectedCity();
    final now = DateTime.now();
    final baseLocation = tz.local;

    for (int offset = 0; offset < 7; offset++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: offset));
      final report = await ZmanimService.getZmanimForDate(city, day);

      // 1. התראת סוף זמן קריאת שמע (לבעל התניא)
      if (cfg.shemaEnabled) {
        final shemaEntry = report.findEntry('sofZmanKriatShma');
        final dt = shemaEntry?.time;
        if (dt != null) {
          final fireAt = dt.subtract(Duration(minutes: cfg.shemaMinutesBefore));
          if (fireAt.isAfter(now.add(const Duration(minutes: 1)))) {
            final tzFire = tz.TZDateTime.from(fireAt.toUtc(), baseLocation);
            await _safeSchedule(
              id: 100 + offset,
              title: 'תזכורת סוף זמן קריאת שמע',
              body:
                  'בעוד ${cfg.shemaMinutesBefore} דקות מסתיים זמן ק"ש ב${city.nameHe} (${shemaEntry!.formattedTime})',
              scheduledDate: tzFire,
              details: _channelDetails('zmanim_shema', 'זמני קריאת שמע', 'התראה לפני סוף זמן ק"ש'),
            );
          }
        }
      }

      // 2. תזכורת ספירת העומר בערב (אחרי צאת הכוכבים של אותו ערב!)
      if (cfg.omerEnabled) {
        final nextMorning = day.add(const Duration(days: 1));
        final nightJCal = JewishCalendar.fromDateTime(nextMorning)..inIsrael = city.isInIsrael;
        final omerDay = ChabadDates.getOmerDay(nightJCal);
        if (omerDay > 0) {
          final tzais = report.findEntry('tzeitHaKochavim')?.time;
          if (tzais != null) {
            final fireAt = tzais.add(const Duration(minutes: 10));
            if (fireAt.isAfter(now.add(const Duration(minutes: 1)))) {
              final tzFire = tz.TZDateTime.from(fireAt.toUtc(), baseLocation);
              await _safeSchedule(
                id: 200 + offset,
                title: 'זמן ספירת העומר',
                body: 'צאת הכוכבים עבר — הלילה סופרים יום $omerDay לעומר',
                scheduledDate: tzFire,
                details: _channelDetails('omer_channel', 'ספירת העומר', 'תזכורת יומית לספירת העומר'),
              );
            }
          }
        }
      }

      // 3. תזכורת תניא יומי
      if (cfg.tanyaEnabled) {
        final fireLocal = DateTime(day.year, day.month, day.day, cfg.tanyaHour, cfg.tanyaMinute);
        if (fireLocal.isAfter(now.add(const Duration(minutes: 1)))) {
          final jCal = JewishCalendar.fromDateTime(day)..inIsrael = city.isInIsrael;
          final portion = TanyaData.getPortionForDate(jCal);
          final tzFire = tz.TZDateTime.from(fireLocal.toUtc(), baseLocation);
          await _safeSchedule(
            id: 300 + offset,
            title: 'תניא יומי',
            body: '${portion.title} — ${portion.openingWords}',
            scheduledDate: tzFire,
            details: _channelDetails('tanya_channel', 'שיעור תניא יומי', 'תזכורת יומית ללימוד חת"ת'),
          );
        }
      }

      // 4. תזכורת הדלקת נרות בערב שבת (30 דק' לפני זמן ההדלקה)
      if (cfg.candlesEnabled && day.weekday == DateTime.friday) {
        final candlesEntry = report.findEntry('hadlakatNerot');
        final dt = candlesEntry?.time;
        if (dt != null) {
          final fireAt = dt.subtract(const Duration(minutes: 30));
          if (fireAt.isAfter(now.add(const Duration(minutes: 1)))) {
            final tzFire = tz.TZDateTime.from(fireAt.toUtc(), baseLocation);
            await _safeSchedule(
              id: 400 + offset,
              title: 'שבת שלום! תזכורת הדלקת נרות',
              body:
                  'בעוד חצי שעה הדלקת נרות שבת ב${city.nameHe} (${candlesEntry!.formattedTime}). ${report.parashaTitle}',
              scheduledDate: tzFire,
              details: _channelDetails('candles_channel', 'הדלקת נרות שבת', 'תזכורת לפני כניסת שבת'),
            );
          }
        }
      }
    }
  }

  static Future<void> _safeSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('Failed to schedule notification #$id: $e');
    }
  }

  static Future<void> sendTestNotification() async {
    await requestPermissionIfNeeded();
    if (!_initialized) return;
    await _plugin.show(
      999,
      'סידור תהלת ה׳',
      'ההתראות פועלות בהצלחה! זמני ההלכה והתזכורות מוכנים.',
      _channelDetails('test_channel', 'בדיקת התראות', 'בדיקת פעולת ההתראות באפליקציה'),
    );
  }
}
