import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:kosher_dart/kosher_dart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'tehillim_data.dart';

class PersonalChapterItem {
  final String id;
  final String name;
  final int? fixedChapter; // 1..150 if manually specified
  final DateTime? birthDate; // Gregorian birth date
  final int? hebrewBirthDay; // 1..30
  final int? hebrewBirthMonth; // 1..13
  final int? fixedAge; // If user just entered current age (e.g. 24)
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
      return getChaptersByHebrewBirthday(hebrewBirthDay!, hebrewBirthMonth!, jCal, fixedAge ?? 0);
    }

    if (fixedAge != null && fixedAge! >= 0) {
      final currentChapter = (fixedAge! + 1).clamp(1, 150);
      return [currentChapter];
    }

    return [];
  }
}

/// חישוב פרק הרבי מליובאוויטש (נולד י"א ניסן תרס"ב - 18.04.1902)
List<int> getRebbeChapters(DateTime now, JewishCalendar jCal) {
  final currentHebrewYear = jCal.getJewishYear();
  final currentHebrewMonth = jCal.getJewishMonth();
  final currentHebrewDay = jCal.getJewishDayOfMonth();

  final birthYear = 5662; // תרס"ב
  int ageYears = currentHebrewYear - birthYear - 1;

  final isBefore11Nissan = currentHebrewMonth < JewishDate.NISSAN ||
      (currentHebrewMonth == JewishDate.NISSAN && currentHebrewDay < 11);
  final isExactly11Nissan = currentHebrewMonth == JewishDate.NISSAN && currentHebrewDay == 11;

  if (isBefore11Nissan) {
    final ch = (ageYears + 1).clamp(1, 150);
    return [ch];
  } else if (isExactly11Nissan) {
    final chOld = (ageYears + 1).clamp(1, 150);
    final chNew = (ageYears + 2).clamp(1, 150);
    return chOld == chNew ? [chOld] : [chOld, chNew];
  } else {
    final ch = (ageYears + 2).clamp(1, 150);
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
    final chOld = (age).clamp(1, 150);
    final chNew = (age + 1).clamp(1, 150);
    return [chOld, chNew];
  }

  final ch = (age + 1).clamp(1, 150);
  return [ch];
}

/// חישוב פרק אישי לפי תאריך יום הולדת עברי
List<int> getChaptersByHebrewBirthday(int bDay, int bMonth, JewishCalendar jCal, int baseAge) {
  final currentDay = jCal.getJewishDayOfMonth();
  final currentMonth = jCal.getJewishMonth();

  final isBirthdayToday = currentMonth == bMonth && currentDay == bDay;
  if (isBirthdayToday) {
    final chOld = (baseAge).clamp(1, 150);
    final chNew = (baseAge + 1).clamp(1, 150);
    return [chOld, chNew];
  }

  final ch = (baseAge + 1).clamp(1, 150);
  return [ch];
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

/// בדיקה האם אומרים 'לדוד ה' אורי וישעי' (מ-א' אלול ועד הושענא רבה - כ"א תשרי כולל)
bool isLeDavidPeriod(JewishCalendar jCal) {
  final month = jCal.getJewishMonth();
  final day = jCal.getJewishDayOfMonth();
  if (month == JewishDate.ELUL) return true;
  if (month == JewishDate.TISHREI && day <= 21) return true;
  return false;
}

/// מנהל פרקים אישיים ושמירה ב-SharedPreferences
class PersonalChaptersManager {
  static const String _keyPersonalChapters = 'personal_chapters_list_v1';
  static const String _keyAlwaysIncludeChapter20 = 'always_include_chapter_20';
  static const String _keyIncludeElulInShacharit = 'include_elul_in_shacharit';

  static List<PersonalChapterItem> _cachedChapters = [];
  static bool _alwaysIncludeChapter20 = false;
  static bool _includeElulInShacharit = true;
  static bool _isLoaded = false;

  static bool get alwaysIncludeChapter20 => _alwaysIncludeChapter20;
  static bool get includeElulInShacharit => _includeElulInShacharit;

  static Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _alwaysIncludeChapter20 = prefs.getBool(_keyAlwaysIncludeChapter20) ?? false;
    _includeElulInShacharit = prefs.getBool(_keyIncludeElulInShacharit) ?? true;

    final jsonStr = prefs.getString(_keyPersonalChapters);
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final List<dynamic> list = jsonDecode(jsonStr);
        _cachedChapters = list.map((e) => PersonalChapterItem.fromJson(e)).toList();
      } catch (e) {
        debugPrint('Error decoding personal chapters: $e');
        _cachedChapters = [];
      }
    } else {
      // ברירת מחדל: פרק הרבי מופעל כברירת מחדל
      _cachedChapters = [
        PersonalChapterItem(
          id: 'rebbe',
          name: "פרק כ\"ק אדמו\"ר מליובאוויטש",
          isRebbe: true,
          includeInShacharit: true,
        ),
      ];
      await _saveChaptersInternal(prefs);
    }
    _isLoaded = true;
  }

  static List<PersonalChapterItem> getChapters() {
    if (!_isLoaded) {
      return [
        PersonalChapterItem(
          id: 'rebbe',
          name: "פרק כ\"ק אדמו\"ר מליובאוויטש",
          isRebbe: true,
          includeInShacharit: true,
        ),
      ];
    }
    return List.unmodifiable(_cachedChapters);
  }

  static Future<void> saveChapters(List<PersonalChapterItem> items) async {
    _cachedChapters = List.from(items);
    final prefs = await SharedPreferences.getInstance();
    await _saveChaptersInternal(prefs);
  }

  static Future<void> _saveChaptersInternal(SharedPreferences prefs) async {
    final jsonList = _cachedChapters.map((e) => e.toJson()).toList();
    await prefs.setString(_keyPersonalChapters, jsonEncode(jsonList));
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

  /// מחזיר את כל עמודי ה-PDF של הפרקים האישיים שיש לומר היום בשחרית
  static List<int> getShacharitPersonalPages(DateTime now, JewishCalendar jCal) {
    final List<int> pages = [];
    for (final item in _cachedChapters) {
      if (item.includeInShacharit) {
        final chapters = item.getChaptersForDate(now, jCal);
        for (final ch in chapters) {
          final info = tehillimChaptersMap[ch];
          if (info != null) {
            for (final p in info.pages) {
              if (!pages.contains(p)) {
                pages.add(p);
              }
            }
          }
        }
      }
    }
    return pages;
  }
}
