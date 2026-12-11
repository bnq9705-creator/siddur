import 'package:kosher_dart/kosher_dart.dart';

/// מנוע תאריכים והלכות תפילה לפי מנהג חב"ד (תחנון, הלל, יעלה ויבוא, ברך עלינו, עומר ועוד)
class ChabadDates {
  static final TefilaRules _tefilaRules = TefilaRules(
    tachanunRecitedEndOfTishrei: false,
    tachanunRecitedWeekAfterShavuos: false,
    tachanunRecited13SivanOutOfIsrael: false,
    tachanunRecitedPesachSheni: false,
    tachanunRecited15IyarOutOfIsrael: true,
    tachanunRecitedMinchaErevLagBaomer: false,
    tachanunRecitedShivasYemeiHamiluim: true,
    tachanunRecitedWeekOfHod: true,
    tachanunRecitedWeekOfPurim: true,
    tachanunRecitedFridays: true,
    tachanunRecitedSundays: true,
    tachanunRecitedMinchaAllYear: true,
  );

  /// ימים מיוחדים בלוח חב"ד (תאריכי החסידות) שבהם לא אומרים תחנון.
  static bool isChabadNoTachanunDay(JewishCalendar jCal) {
    final month = jCal.getJewishMonth();
    final day = jCal.getJewishDayOfMonth();
    final isLeap = jCal.isJewishLeapYear();

    // ט-י כסלו (חג הגאולה והילולת אדמו"ר האמצעי), יט-כ כסלו (חג הגאולה ח"י-י"ט-כ')
    if (month == JewishDate.KISLEV && (day == 9 || day == 10 || day == 19 || day == 20)) {
      return true;
    }

    // ה' טבת (דידן נצח)
    if (month == JewishDate.TEVES && day == 5) {
      return true;
    }

    // י' שבט (יום קבלת הנשיאות), כ"ב שבט (יארצייט הרבנית חיה מושקא)
    if (month == JewishDate.SHEVAT && (day == 10 || day == 22)) {
      return true;
    }

    // פורים קטן / שושן פורים קטן באדר א'
    if (isLeap && month == JewishDate.ADAR && (day == 14 || day == 15)) {
      return true;
    }

    // פורים / שושן פורים (אדר בשנה פשוטה, אדר ב' במעוברת)
    if ((!isLeap && month == JewishDate.ADAR || isLeap && month == JewishDate.ADAR_II) &&
        (day == 14 || day == 15)) {
      return true;
    }

    // י"א ניסן / חודש ניסן כולו ממילא ללא תחנון
    if (month == JewishDate.NISSAN) {
      return true;
    }

    // ל"ג בעומר (י"ח אייר) ופסח שני (י"ד אייר)
    if (month == JewishDate.IYAR && (day == 14 || day == 18)) {
      return true;
    }

    // י"ב-י"ג תמוז (חג הגאולה אדמו"ר הריי"צ)
    if (month == JewishDate.TAMMUZ && (day == 12 || day == 13)) {
      return true;
    }

    // ח"י אלול (יום הולדת הבעש"ט ואדמו"ר הזקן)
    if (month == JewishDate.ELUL && day == 18) {
      return true;
    }

    return false;
  }

  /// בדיקת ימי חב"ד נוספים שלמחרתם לא אומרים תחנון (להשמטת תחנון במנחה של ערב יום שמחה)
  static bool isTachanunRecitedShacharit(JewishCalendar jCal) {
    if (isChabadNoTachanunDay(jCal)) return false;
    return _tefilaRules.isTachanunRecitedShacharis(jCal);
  }

  /// תחנון במנחה: לא נאמר בימים שאין בהם תחנון בשחרית, בערב שבת (יום שישי),
  /// וכן בערב יום שאין אומרים בו תחנון (למעט ערב ר"ה וערב יו"כ שבהם כן אומרים תחנון במנחה קודם).
  static bool isTachanunRecitedMincha(JewishCalendar jCal) {
    if (jCal.getDayOfWeek() == JewishDate.friday) return false;
    if (!isTachanunRecitedShacharit(jCal)) return false;

    final tomorrow = jCal.clone();
    tomorrow.forward(Calendar.DATE, 1);

    // במנחה ערב ח"י אלול / י"ט כסלו / י"ב תמוז / ר"ח / חג אין אומרים תחנון
    if (!isTachanunRecitedShacharit(tomorrow)) {
      final yomTovTomorrow = tomorrow.getYomTovIndex();
      // בערב ר"ה, ערב יו"כ ובערב פסח שני (לנוהגים לומר או עכ"פ כפסק אדה"ז)
      if (yomTovTomorrow != JewishCalendar.EREV_ROSH_HASHANA &&
          yomTovTomorrow != JewishCalendar.EREV_YOM_KIPPUR &&
          yomTovTomorrow != JewishCalendar.EREV_PESACH) {
        return false;
      }
    }
    return true;
  }

  /// הלל שלם / חצי הלל (לא כולל ימים מודרניים של הציונות הדתית, לפי נוהג חב"ד בסידור)
  static bool isHallelRecited(JewishCalendar jCal) {
    final cal = jCal.clone();
    cal.setUseModernHolidays(false);
    return _tefilaRules.isHallelRecited(cal);
  }

  static bool isHallelShalemRecited(JewishCalendar jCal) {
    final cal = jCal.clone();
    cal.setUseModernHolidays(false);
    return _tefilaRules.isHallelShalemRecited(cal);
  }

  static bool isPurim(JewishCalendar jCal) {
    final m = jCal.getJewishMonth();
    final d = jCal.getJewishDayOfMonth();
    final isLeap = jCal.isJewishLeapYear();
    return ((!isLeap && m == JewishDate.ADAR) || (isLeap && m == JewishDate.ADAR_II)) &&
        (d == 14 || d == 15);
  }

  static bool isFastDay(JewishCalendar jCal) {
    final yti = jCal.getYomTovIndex();
    return jCal.isTaanis() && yti != JewishCalendar.YOM_KIPPUR;
  }

  static bool isTishaBeav(JewishCalendar jCal) =>
      jCal.getYomTovIndex() == JewishCalendar.TISHA_BEAV;

  static bool isYaalehVeYavo(JewishCalendar jCal) =>
      jCal.isRoshChodesh() || jCal.isCholHamoed() || jCal.isYomTov();

  static bool isAlHaNisim(JewishCalendar jCal) =>
      jCal.isChanukah() || isPurim(jCal);

  static bool isMashivHaruach(JewishCalendar jCal) =>
      _tefilaRules.isMashivHaruachRecited(jCal);

  static bool isVeseinTalUmatar(JewishCalendar jCal) =>
      _tefilaRules.isVeseinTalUmatarRecited(jCal);

  static int getOmerDay(JewishCalendar jCal) => jCal.getDayOfOmer();

  static String formatHebrewDateFull(JewishCalendar jCal) {
    final hdf = HebrewDateFormatter()..hebrewFormat = true;
    return hdf.format(jCal);
  }

  static String formatDayOfMonthHeb(int day) {
    final hdf = HebrewDateFormatter()..hebrewFormat = true;
    return hdf.formatHebrewNumber(day);
  }

  /// מחזיר תמצית הלכתית יומית מסודרת להצגה בראש מסך הבית ובזמני היום
  static List<String> getDailyHalachicReminders(JewishCalendar jCal) {
    final reminders = <String>[];

    if (jCal.isRoshChodesh()) {
      reminders.add('ראש חודש (הלל, יעלה ויבוא ומוסף)');
    }
    if (jCal.isChanukah()) {
      reminders.add('חנוכה יום ${jCal.getDayOfChanukah()} (הלל שלם ועל הנסים)');
    }
    if (isPurim(jCal)) {
      reminders.add(jCal.getJewishDayOfMonth() == 14 ? 'פורים (על הנסים וקריאה)' : 'שושן פורים (אין תחנון)');
    }
    if (jCal.isCholHamoed()) {
      reminders.add('חול המועד (יעלה ויבוא, הלל ומוסף)');
    }
    if (isFastDay(jCal)) {
      reminders.add(isTishaBeav(jCal) ? 'תשעה באב (עננו ונחם במנחה)' : 'תענית ציבור (עננו וקה"ת ויחל)');
    }

    final shacharitTachanun = isTachanunRecitedShacharit(jCal);
    final minchaTachanun = isTachanunRecitedMincha(jCal);
    if (!shacharitTachanun) {
      reminders.add('אין אומרים תחנון');
    } else if (!minchaTachanun) {
      reminders.add('אומרים תחנון בשחרית (אין תחנון במנחה)');
    } else {
      reminders.add('אומרים תחנון');
    }

    reminders.add(isMashivHaruach(jCal) ? 'משיב הרוח ומוריד הגשם' : 'מוריד הטל');
    reminders.add(isVeseinTalUmatar(jCal) ? 'טל ומטר לברכה' : 'ברכנו (קיץ)');

    final omer = getOmerDay(jCal);
    if (omer > 0) {
      reminders.add('ספירת העומר: יום $omer לעומר');
    }

    return reminders;
  }
}
