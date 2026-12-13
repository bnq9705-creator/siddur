import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:kosher_dart/kosher_dart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'tehillim_data.dart';

/// מזהה בלוק סדר אמירת התהילים בסיום שחרית (ניתן לגרירה וסידור בהגדרות)
class TehillimOrderBlock {
  static const String rebbe = 'rebbe';
  static const String daily = 'daily';
  static const String elulTishrei = 'elul_tishrei';
  static const String personal = 'personal';

  static const List<String> defaultOrder = [
    rebbe,
    daily,
    elulTishrei,
    personal,
  ];

  static String titleFor(String key) {
    switch (key) {
      case rebbe:
        return 'פרק הרבי שליט״א מה״מ';
      case daily:
        return 'שיעור תהילים יומי (חודשי)';
      case elulTishrei:
        return 'ג׳ פרקים דאלול–תשרי (בעונתם)';
      case personal:
        return 'פרקים אישיים';
      default:
        return key;
    }
  }
}

class PersonalChapterItem {
  final String id;
  final String name;
  final int? fixedChapter; // 1..150 if manually specified
  final DateTime? birthDate; // Gregorian birth date
  final int? hebrewBirthDay; // 1..30
  final int? hebrewBirthMonth; // 1..13
  final int? fixedAge; // Age at referenceHebrewYear (or base age if legacy)
  final int? referenceHebrewYear; // Hebrew year when fixedAge was entered
  final int? birthHebrewYear; // Exact Hebrew birth year (when known)
  final bool isRebbe;
  final bool isMyOwn;
  final bool includeInShacharit;

  PersonalChapterItem({
    required this.id,
    required this.name,
    this.fixedChapter,
    this.birthDate,
    this.hebrewBirthDay,
    this.hebrewBirthMonth,
    this.fixedAge,
    this.referenceHebrewYear,
    this.birthHebrewYear,
    this.isRebbe = false,
    this.isMyOwn = false,
    this.includeInShacharit = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'fixedChapter': fixedChapter,
        'birthDate': birthDate?.toIso8601String(),
        'hebrewBirthDay': hebrewBirthDay,
        'hebrewBirthMonth': hebrewBirthMonth,
        'fixedAge': fixedAge,
        'referenceHebrewYear': referenceHebrewYear,
        'birthHebrewYear': birthHebrewYear,
        'isRebbe': isRebbe,
        'isMyOwn': isMyOwn,
        'includeInShacharit': includeInShacharit,
      };

  factory PersonalChapterItem.fromJson(Map<String, dynamic> json) => PersonalChapterItem(
        id: json['id'] ?? '',
        name: json['name'] ?? '',
        fixedChapter: json['fixedChapter'],
        birthDate: json['birthDate'] != null ? DateTime.tryParse(json['birthDate']) : null,
        hebrewBirthDay: json['hebrewBirthDay'],
        hebrewBirthMonth: json['hebrewBirthMonth'],
        fixedAge: json['fixedAge'],
        referenceHebrewYear: json['referenceHebrewYear'],
        birthHebrewYear: json['birthHebrewYear'],
        isRebbe: json['isRebbe'] ?? false,
        isMyOwn: json['isMyOwn'] ?? false,
        includeInShacharit: json['includeInShacharit'] ?? true,
      );

  PersonalChapterItem copyWith({
    String? name,
    int? fixedChapter,
    DateTime? birthDate,
    int? hebrewBirthDay,
    int? hebrewBirthMonth,
    int? fixedAge,
    int? referenceHebrewYear,
    int? birthHebrewYear,
    bool? isRebbe,
    bool? isMyOwn,
    bool? includeInShacharit,
  }) {
    return PersonalChapterItem(
      id: id,
      name: name ?? this.name,
      fixedChapter: fixedChapter ?? this.fixedChapter,
      birthDate: birthDate ?? this.birthDate,
      hebrewBirthDay: hebrewBirthDay ?? this.hebrewBirthDay,
      hebrewBirthMonth: hebrewBirthMonth ?? this.hebrewBirthMonth,
      fixedAge: fixedAge ?? this.fixedAge,
      referenceHebrewYear: referenceHebrewYear ?? this.referenceHebrewYear,
      birthHebrewYear: birthHebrewYear ?? this.birthHebrewYear,
      isRebbe: isRebbe ?? this.isRebbe,
      isMyOwn: isMyOwn ?? this.isMyOwn,
      includeInShacharit: includeInShacharit ?? this.includeInShacharit,
    );
  }

  /// מחזיר את רשימת הפרקים שיש לומר היום (כולל 2 פרקים ביום ההולדת)
  List<int> getChaptersForDate(DateTime now, JewishCalendar jCal) {
    if (isRebbe) {
      return getRebbeChapters(now, jCal);
    }

    if (fixedChapter != null && fixedChapter! >= 1 && fixedChapter! <= 150) {
      return [fixedChapter!];
    }

    if (birthDate != null) {
      return getChaptersByBirthDate(birthDate!, now);
    }

    if (hebrewBirthDay != null && hebrewBirthMonth != null) {
      return getChaptersByHebrewBirthday(
        hebrewBirthDay!,
        hebrewBirthMonth!,
        jCal,
        fixedAge ?? 0,
        referenceHebrewYear: referenceHebrewYear,
        birthHebrewYear: birthHebrewYear,
      );
    }

    if (fixedAge != null && fixedAge! >= 0) {
      final currentChapter = (fixedAge! + 1).clamp(1, 150);
      return [currentChapter];
    }

    return [];
  }
}

/// מיפוי סדר חודשי השנה העברית מתשרי (0) עד אלול (11)
/// הערה חשובה: ב-kosher_dart חודש ניסן הוא 1 ותשרי הוא 7!
int _hebrewMonthCivilIndex(int jewishMonth) {
  if (jewishMonth >= JewishDate.TISHREI) {
    return jewishMonth - JewishDate.TISHREI; // TISHREI=0..ADAR_II=6
  }
  return jewishMonth + 6; // NISSAN=7..ELUL=12
}

/// חישוב פרק הרבי מליובאוויטש שליט"א מלך המשיח (נולד י"א ניסן תרס"ב - 5662)
/// עד י' ניסן תשפ"ז = פרק קכ"ה (125); בי"א ניסן תשפ"ז = פרק קכ"ו (126).
List<int> getRebbeChapters(DateTime now, JewishCalendar jCal) {
  final currentHebrewYear = jCal.getJewishYear();
  final currentHebrewMonth = jCal.getJewishMonth();
  final currentHebrewDay = jCal.getJewishDayOfMonth();

  const birthYear = 5662; // י"א ניסן תרס"ב
  // בתשרי-אדר עדיין לא חל י"א ניסן של שנה עברית זו, ולכן הגיל לפני י"א ניסן הוא year - 5662 - 1 (בתשפ"ז: 124 -> פרק 125).
  final ageBeforeBirthdayInThisYear = currentHebrewYear - birthYear - 1;

  final isBefore11Nissan = currentHebrewMonth >= JewishDate.TISHREI ||
      (currentHebrewMonth == JewishDate.NISSAN && currentHebrewDay < 11);
  final isExactly11Nissan =
      currentHebrewMonth == JewishDate.NISSAN && currentHebrewDay == 11;

  if (isBefore11Nissan) {
    return [(ageBeforeBirthdayInThisYear + 1).clamp(1, 150)];
  } else if (isExactly11Nissan) {
    // ביום ההולדת י"א ניסן נהוג לומר הפרק היוצא והפרק הנכנס (או הפרק החדש משחרית י"א ניסן)
    final chNew = (ageBeforeBirthdayInThisYear + 2).clamp(1, 150);
    return [chNew];
  } else {
    final ch = (ageBeforeBirthdayInThisYear + 2).clamp(1, 150);
    return [ch];
  }
}

/// חישוב פרק אישי לפי תאריך לידה לועזי
List<int> getChaptersByBirthDate(DateTime birthDate, DateTime now) {
  int age = now.year - birthDate.year;
  if (now.month < birthDate.month || (now.month == birthDate.month && now.day < birthDate.day)) {
    age--;
  }
  if (age < 0) age = 0;

  final isBirthdayToday = now.month == birthDate.month && now.day == birthDate.day;
  if (isBirthdayToday) {
    final chOld = age.clamp(1, 150);
    final chNew = (age + 1).clamp(1, 150);
    return chOld == chNew ? [chNew] : [chOld, chNew];
  }

  final ch = (age + 1).clamp(1, 150);
  return [ch];
}

/// חישוב פרק אישי לפי תאריך יום הולדת עברי (מתחלף אך ורק ביום ההולדת העברי!)
List<int> getChaptersByHebrewBirthday(
  int bDay,
  int bMonth,
  JewishCalendar jCal,
  int baseAge, {
  int? referenceHebrewYear,
  int? birthHebrewYear,
}) {
  final curYear = jCal.getJewishYear();
  final curMonth = jCal.getJewishMonth();
  final curDay = jCal.getJewishDayOfMonth();

  // בשנה פשוטה, אדר ב' הופך לאדר; בשנה מעוברת, יליד אדר רגיל מציין באדר ב' (ע"פ שו"ע)
  int effectiveBMonth = bMonth;
  if (!jCal.isJewishLeapYear() && bMonth == JewishDate.ADAR_II) {
    effectiveBMonth = JewishDate.ADAR;
  } else if (jCal.isJewishLeapYear() && bMonth == JewishDate.ADAR) {
    effectiveBMonth = JewishDate.ADAR_II;
  }
  final effectiveCurMonth = (!jCal.isJewishLeapYear() && curMonth == JewishDate.ADAR_II)
      ? JewishDate.ADAR
      : curMonth;

  final isBirthdayToday = effectiveCurMonth == effectiveBMonth && curDay == bDay;
  final curIdx = _hebrewMonthCivilIndex(effectiveCurMonth);
  final bIdx = _hebrewMonthCivilIndex(effectiveBMonth);
  final isBeforeBirthdayThisYear = curIdx < bIdx || (curIdx == bIdx && curDay < bDay);

  int currentAge = baseAge;
  if (birthHebrewYear != null) {
    currentAge = (curYear - birthHebrewYear - (isBeforeBirthdayThisYear ? 1 : 0)).clamp(0, 149);
  } else if (referenceHebrewYear != null) {
    // הנחת גיל בעת ההזנה בהתאמה לשנה: מעלים גיל מהשנה השוטפת אך ורק אם כבר הגיע יום ההולדת השנה
    final yearDiff = curYear - referenceHebrewYear;
    if (yearDiff == 0) {
      currentAge = baseAge;
    } else {
      currentAge = (baseAge + yearDiff - (isBeforeBirthdayThisYear ? 1 : 0)).clamp(0, 149);
    }
  }

  if (isBirthdayToday) {
    final chOld = currentAge.clamp(1, 150);
    final chNew = (currentAge + 1).clamp(1, 150);
    return chOld == chNew ? [chNew] : [chOld, chNew];
  }

  return [(currentAge + 1).clamp(1, 150)];
}

/// חישוב פרקי אלול ותשרי (3 פרקים ביום מ-א' אלול ועד יוה"כ - מנהג חב"ד)
List<int> getElulTishreiChapters(JewishCalendar jCal) {
  final month = jCal.getJewishMonth();
  final day = jCal.getJewishDayOfMonth();

  // חודש אלול (חודש 6 בלוח השנה העברי)
  if (month == JewishDate.ELUL) {
    if (day >= 1 && day <= 29) {
      final start = 3 * day - 2;
      return [start, start + 1, start + 2].where((c) => c <= 150).toList();
    }
  }

  // חודש תשרי (חודש 7)
  if (month == JewishDate.TISHREI) {
    if (day == 1) return [88, 89, 90];
    if (day == 2) return [91, 92, 93];
    if (day == 3) return [94, 95, 96];
    if (day == 4) return [97, 98, 99];
    if (day == 5) return [100, 101, 102];
    if (day == 6) return [103, 104, 105];
    if (day == 7) return [106, 107, 108];
    if (day == 8) return [109, 110, 111];
    if (day == 9) return [112, 113, 114];
    if (day == 10) {
      // יום כיפור: 36 הפרקים הנותרים מ-115 עד 150
      return [for (int i = 115; i <= 150; i++) i];
    }
  }

  return [];
}

/// בדיקה האם היום נמצא בתקופת אלול-תשרי לקריאת 3 פרקי תהילים (א' אלול עד י' תשרי - יום כיפור)
bool isElulTishreiPeriod(JewishCalendar jCal) {
  final month = jCal.getJewishMonth();
  final day = jCal.getJewishDayOfMonth();
  if (month == JewishDate.ELUL) return true;
  if (month == JewishDate.TISHREI && day <= 10) return true;
  return false;
}

/// בדיקה האם אומרים 'לדוד ה' אורי וישעי' (מ-א' דר"ח אלול [ל' אב] ועד הושענא רבה - כ"א תשרי כולל)
bool isLeDavidPeriod(JewishCalendar jCal) {
  final month = jCal.getJewishMonth();
  final day = jCal.getJewishDayOfMonth();
  if (month == JewishDate.AV && day == 30) return true; // יום א' דר"ח אלול
  if (month == JewishDate.ELUL) return true;
  if (month == JewishDate.TISHREI && day <= 21) return true;
  return false;
}

/// מנהל פרקים אישיים, סדר אמירת תהילים בשחרית, ושמירה ב-SharedPreferences
class PersonalChaptersManager {
  static const String _keyPersonalChapters = 'personal_chapters_list_v1';
  static const String _keyAlwaysIncludeChapter20 = 'always_include_chapter_20';
  static const String _keyIncludeElulInShacharit = 'include_elul_in_shacharit';
  static const String _keyShacharitTehillimOrder = 'shacharit_tehillim_order_v1';

  static List<PersonalChapterItem> _cachedChapters = [];
  static List<String> _shacharitTehillimOrder = List.from(TehillimOrderBlock.defaultOrder);
  static bool _alwaysIncludeChapter20 = false;
  static bool _includeElulInShacharit = true;
  static bool _isLoaded = false;

  static bool get alwaysIncludeChapter20 => _alwaysIncludeChapter20;
  static bool get includeElulInShacharit => _includeElulInShacharit;
  static List<String> get shacharitTehillimOrder => List.unmodifiable(_shacharitTehillimOrder);

  static List<PersonalChapterItem> _defaultList() => [
        PersonalChapterItem(
          id: 'rebbe',
          name: 'פרק הרבי שליט״א מה״מ',
          isRebbe: true,
          includeInShacharit: true,
        ),
      ];

  static Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _alwaysIncludeChapter20 = prefs.getBool(_keyAlwaysIncludeChapter20) ?? false;
    _includeElulInShacharit = prefs.getBool(_keyIncludeElulInShacharit) ?? true;

    final savedOrder = prefs.getStringList(_keyShacharitTehillimOrder);
    if (savedOrder != null && savedOrder.isNotEmpty) {
      final valid = savedOrder.where((k) => TehillimOrderBlock.defaultOrder.contains(k)).toList();
      for (final def in TehillimOrderBlock.defaultOrder) {
        if (!valid.contains(def)) valid.add(def);
      }
      _shacharitTehillimOrder = valid;
    } else {
      _shacharitTehillimOrder = List.from(TehillimOrderBlock.defaultOrder);
    }

    final jsonStr = prefs.getString(_keyPersonalChapters);
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final List<dynamic> list = jsonDecode(jsonStr);
        _cachedChapters = list.map((e) => PersonalChapterItem.fromJson(e)).toList();
      } catch (e) {
        debugPrint('Error decoding personal chapters: $e');
        _cachedChapters = _defaultList();
      }
    } else {
      _cachedChapters = _defaultList();
      await _saveChaptersInternal(prefs);
    }
    _isLoaded = true;
  }

  static List<PersonalChapterItem> getChapters() {
    if (!_isLoaded && _cachedChapters.isEmpty) {
      return _defaultList();
    }
    return List.unmodifiable(_cachedChapters);
  }

  static Future<void> saveChapters(List<PersonalChapterItem> items) async {
    _cachedChapters = List.from(items);
    _isLoaded = true;
    final prefs = await SharedPreferences.getInstance();
    await _saveChaptersInternal(prefs);
  }

  static Future<void> _saveChaptersInternal(SharedPreferences prefs) async {
    final jsonList = _cachedChapters.map((e) => e.toJson()).toList();
    await prefs.setString(_keyPersonalChapters, jsonEncode(jsonList));
  }

  static Future<void> saveShacharitTehillimOrder(List<String> order) async {
    final cleaned = <String>[];
    for (final k in order) {
      if (TehillimOrderBlock.defaultOrder.contains(k) && !cleaned.contains(k)) {
        cleaned.add(k);
      }
    }
    for (final k in TehillimOrderBlock.defaultOrder) {
      if (!cleaned.contains(k)) cleaned.add(k);
    }
    _shacharitTehillimOrder = cleaned;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyShacharitTehillimOrder, cleaned);
  }

  static Future<void> setAlwaysIncludeChapter20(bool value) async {
    _alwaysIncludeChapter20 = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyAlwaysIncludeChapter20, value);
  }

  static Future<void> setIncludeElulInShacharit(bool value) async {
    _includeElulInShacharit = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIncludeElulInShacharit, value);
  }

  /// מחזיר את עמודי פרק הרבי שליט"א לשחרית (אם מופעל ברשימה)
  static List<({int chapter, int page})> getRebbeChapterEntries(DateTime now, JewishCalendar jCal) {
    final items = getChapters();
    final rebbeItems = items.where((e) => e.isRebbe).toList();
    if (rebbeItems.isNotEmpty && !rebbeItems.first.includeInShacharit) {
      return const [];
    }
    final chapters = getRebbeChapters(now, jCal);
    final entries = <({int chapter, int page})>[];
    for (final ch in chapters) {
      final info = tehillimChaptersMap[ch];
      if (info != null) {
        for (final p in info.pages) {
          entries.add((chapter: ch, page: p));
        }
      }
    }
    return entries;
  }

  /// מחזיר את הפרקים האישיים (שאינם פרק הרבי) בסדר שנבחר ע"י המשתמש
  static List<({String name, int chapter, int page})> getNonRebbePersonalEntries(
    DateTime now,
    JewishCalendar jCal,
  ) {
    final entries = <({String name, int chapter, int page})>[];
    for (final item in getChapters()) {
      if (item.isRebbe || !item.includeInShacharit) continue;
      final chapters = item.getChaptersForDate(now, jCal);
      for (final ch in chapters) {
        final info = tehillimChaptersMap[ch];
        if (info != null) {
          for (final p in info.pages) {
            entries.add((name: item.name, chapter: ch, page: p));
          }
        }
      }
    }
    return entries;
  }

  /// מחזיר את כל עמודי ה-PDF של הפרקים האישיים לפי הסדר (כולל פרק הרבי ואחריו הפרקים האישיים)
  static List<int> getShacharitPersonalPages(DateTime now, JewishCalendar jCal) {
    final pages = <int>[];
    for (final e in getRebbeChapterEntries(now, jCal)) {
      if (!pages.contains(e.page)) pages.add(e.page);
    }
    for (final e in getNonRebbePersonalEntries(now, jCal)) {
      if (!pages.contains(e.page)) pages.add(e.page);
    }
    return pages;
  }
}
