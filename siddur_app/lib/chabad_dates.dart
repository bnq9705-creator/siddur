import 'package:kosher_dart/kosher_dart.dart';

/// מנוע תאריכים והלכות תפילה לפי מנהג חב"ד (תחנון, הלל, יעלה ויבוא, ברך עלינו, עומר, עשי"ת ועוד)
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

  /// החזרת לוח השנה העברי האפקטיבי לתפילת ערבית וספירת העומר:
  /// בשעות הערב (אחרי 18:00, כשכבר לילה וצאת הכוכבים לפני חצות), אם אין סימולציה מפורשת, היום העברי כבר התחלף!
  static JewishCalendar effectiveArvitCalendar(
    DateTime now, {
    required bool isInIsrael,
    required bool isSimulated,
  }) {
    final cal = JewishCalendar.fromDateTime(now)..inIsrael = isInIsrael;
    if (!isSimulated && now.hour >= 18) {
      cal.forward(Calendar.DATE, 1);
    }
    return cal;
  }

  /// האם ליל התפילה הנבדק הוא מוצאי שבת (עבור אתה חוננתנו / ויהי נועם / ואתה קדוש)
  static bool isMotzeiShabbatForArvit(
    DateTime now, {
    required bool isSimulated,
  }) {
    if (isSimulated) {
      return now.weekday == DateTime.saturday;
    }
    // בליל מוצאי שבת לפני חצות, השעה היא מוצ"ש (שבת בערב אחרי 17:00)
    return now.weekday == DateTime.saturday && now.hour >= 17;
  }

  /// במוצאי שבת לא אומרים "ויהי נועם" ו"ואתה קדוש" אם חל יום טוב באחד מימי השבוע הבא (ימים א'–ו')
  static bool hasYomTovInComingWeek(JewishCalendar arvitCal) {
    final probe = arvitCal.clone();
    // arvitCal כבר מכוון ליום ראשון (ליל מוצ"ש), בודקים 6 ימים קדימה (א'–ו')
    for (int d = 0; d < 6; d++) {
      if (probe.isYomTovAssurBemelacha()) {
        return true;
      }
      probe.forward(Calendar.DATE, 1);
    }
    return false;
  }

  /// ימים שאין אומרים בהם תחנון לפי מנהג חב"ד (תאריכי החסידות, סיון א'–י"ב, ט"ו בשבט/באב, י"ט כסלו ועוד)
  static bool isChabadNoTachanunDay(JewishCalendar jCal) {
    final month = jCal.getJewishMonth();
    final day = jCal.getJewishDayOfMonth();
    final isLeap = jCal.isJewishLeapYear();

    // תשעה באב (או דחוי)
    if (isTishaBeav(jCal)) {
      return true;
    }

    // ערב יו"כ, יו"כ, וממוצאי יו"כ עד סוף חודש תשרי (ט'–ל' תשרי)
    if (month == JewishDate.TISHREI && day >= 9) {
      return true;
    }

    // ט-י כסלו (חג הגאולה והילולת אדמו"ר האמצעי), יט-כ כסלו (חג הגאולה ח"י-י"ט-כ')
    if (month == JewishDate.KISLEV && (day == 9 || day == 10 || day == 19 || day == 20)) {
      return true;
    }

    // ה' טבת (דידן נצח)
    if (month == JewishDate.TEVES && day == 5) {
      return true;
    }

    // י' שבט (יום קבלת הנשיאות), ט"ו בשבט, כ"ב שבט (יארצייט הרבנית חיה מושקא)
    if (month == JewishDate.SHEVAT && (day == 10 || day == 15 || day == 22)) {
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

    // כל חודש ניסן (כולל י"א ניסן ואסרו חג פסח)
    if (month == JewishDate.NISSAN) {
      return true;
    }

    // י"ד אייר (פסח שני) וי"ח אייר (ל"ג בעומר)
    if (month == JewishDate.IYAR && (day == 14 || day == 18)) {
      return true;
    }

    // א'–י"ב סיון (ר"ח, יום המיוחס, שלשת ימי הגבלה, שבועות ואסרו חג / ימי תשלומין לפי מנהג חב"ד)
    if (month == JewishDate.SIVAN && day <= 12) {
      return true;
    }

    // י"ב–י"ג תמוז (חג הגאולה אדמו"ר הריי"צ)
    if (month == JewishDate.TAMMUZ && (day == 12 || day == 13)) {
      return true;
    }

    // ט"ו באב
    if (month == JewishDate.AV && day == 15) {
      return true;
    }

    // ח"י אלול וכ"ט אלול (ערב ראש השנה)
    if (month == JewishDate.ELUL && (day == 18 || day == 29)) {
      return true;
    }

    return false;
  }

  /// בדיקת תחנון בשחרית לפי מנהג חב"ד
  static bool isTachanunRecitedShacharit(JewishCalendar jCal) {
    if (isChabadNoTachanunDay(jCal)) return false;
    return _tefilaRules.isTachanunRecitedShacharis(jCal);
  }

  /// תחנון במנחה: לא נאמר בימים שאין בהם תחנון בשחרית, בערב שבת (יום שישי),
  /// וכן בערב יום שאין אומרים בו תחנון (למעט ערב ר"ה וערב יו"כ — ובערב פסח שני אין תחנון במנחה בחב"ד!).
  static bool isTachanunRecitedMincha(JewishCalendar jCal) {
    if (jCal.getDayOfWeek() == JewishDate.friday) return false;
    if (!isTachanunRecitedShacharit(jCal)) return false;

    final tomorrow = jCal.clone();
    tomorrow.forward(Calendar.DATE, 1);

    if (!isTachanunRecitedShacharit(tomorrow)) {
      final yomTovTomorrow = tomorrow.getYomTovIndex();
      // ערב פסח (י"ג בניסן? ניסן כולו ללא תחנון ממילא), ערב ר"ה (כ"ט אלול) וערב יו"כ: תפילת מנחה קודמת לימים הנ"ל עדיין אומרת?
      // בערב ר"ה (כ"ח אלול במנחה) אומרים תחנון; בערב יו"כ (ח' תשרי במנחה) אומרים תחנון; בערב תשעה באב (ח' אב) לא אומרים!
      if (yomTovTomorrow != JewishCalendar.EREV_ROSH_HASHANA &&
          yomTovTomorrow != JewishCalendar.EREV_YOM_KIPPUR) {
        return false;
      }
    }
    return true;
  }

  /// הלל שלם / חצי הלל (לא כולל ימים מודרניים, לפי נוהג חב"ד בסידור)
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

  /// פורים מעיקר הדין (י"ד באדר בפרזים / ט"ו באדר במוקפין כירושלים — רק אז אומרים "על הנסים" וקוראים "ויבא עמלק"!)
  static bool isPurim(JewishCalendar jCal, {bool isWalledCity = false}) {
    final m = jCal.getJewishMonth();
    final d = jCal.getJewishDayOfMonth();
    final isLeap = jCal.isJewishLeapYear();
    final targetDay = isWalledCity ? 15 : 14;
    return ((!isLeap && m == JewishDate.ADAR) || (isLeap && m == JewishDate.ADAR_II)) &&
        d == targetDay;
  }

  static bool isShushanPurim(JewishCalendar jCal) {
    final m = jCal.getJewishMonth();
    final d = jCal.getJewishDayOfMonth();
    final isLeap = jCal.isJewishLeapYear();
    return ((!isLeap && m == JewishDate.ADAR) || (isLeap && m == JewishDate.ADAR_II)) && d == 15;
  }

  static bool isAseretYemeiTeshuvah(JewishCalendar jCal) {
    final m = jCal.getJewishMonth();
    final d = jCal.getJewishDayOfMonth();
    return m == JewishDate.TISHREI && d >= 1 && d <= 10;
  }

  static bool isErevPesachOrErevYomKippur(JewishCalendar jCal) {
    final m = jCal.getJewishMonth();
    final d = jCal.getJewishDayOfMonth();
    return (m == JewishDate.NISSAN && d == 14) || (m == JewishDate.TISHREI && d == 9);
  }

  static bool isMizmorLeTodahRecited(JewishCalendar jCal) {
    if (jCal.getDayOfWeek() == JewishDate.saturday || jCal.isYomTovAssurBemelacha()) {
      return false;
    }
    if (isErevPesachOrErevYomKippur(jCal)) return false;
    if (jCal.isCholHamoed() && jCal.getJewishMonth() == JewishDate.NISSAN) {
      return false;
    }
    return true;
  }

  static bool isFastDay(JewishCalendar jCal) {
    final yti = jCal.getYomTovIndex();
    return jCal.isTaanis() && yti != JewishCalendar.YOM_KIPPUR;
  }

  static bool isTishaBeav(JewishCalendar jCal) =>
      jCal.getYomTovIndex() == JewishCalendar.TISHA_BEAV;

  static bool isYaalehVeYavo(JewishCalendar jCal) =>
      jCal.isRoshChodesh() || jCal.isCholHamoed() || jCal.isYomTov();

  static bool isAlHaNisim(JewishCalendar jCal, {bool isWalledCity = false}) =>
      jCal.isChanukah() || isPurim(jCal, isWalledCity: isWalledCity);

  /// אבינו מלכנו הארוך (בעשי"ת ובתענית ציבור — למעט ת"ב, שבת, ערב שבת במנחה וערב יו"כ מלבד שחרית כשחל יו"כ בשבת)
  static bool isLongAvinuMalkeinuRecited(JewishCalendar jCal, {required bool isMincha}) {
    if (jCal.getDayOfWeek() == JewishDate.saturday) return false;
    final m = jCal.getJewishMonth();
    final d = jCal.getJewishDayOfMonth();
    if (m == JewishDate.TISHREI && d == 9) {
      // ערב יו"כ: אומרים א"מ רק בשחרית כשחל יו"כ בשבת (כלומר ט' תשרי חל ביום שישי)
      return !isMincha && jCal.getDayOfWeek() == JewishDate.friday;
    }
    final isEseretDays = isAseretYemeiTeshuvah(jCal) && !jCal.isYomTovAssurBemelacha();
    final isRegularFast = isFastDay(jCal) && !isTishaBeav(jCal);
    if (!isEseretDays && !isRegularFast) return false;
    if (isMincha && jCal.getDayOfWeek() == JewishDate.friday) return false;
    return true;
  }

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
  static List<String> getDailyHalachicReminders(
    JewishCalendar jCal, {
    bool isWalledCity = false,
  }) {
    final reminders = <String>[];

    if (jCal.isRoshChodesh()) {
      reminders.add('ראש חודש (הלל, יעלה ויבוא ומוסף)');
    }
    if (jCal.isChanukah()) {
      reminders.add('חנוכה יום ${jCal.getDayOfChanukah()} (הלל שלם ועל הנסים)');
    }
    if (isPurim(jCal, isWalledCity: isWalledCity)) {
      reminders.add(isWalledCity ? 'שושן פורים דמוקפין (על הנסים וקריאה)' : 'פורים (על הנסים וקריאה)');
    } else if (!isWalledCity && isShushanPurim(jCal)) {
      reminders.add('שושן פורים (אין תחנון)');
    }
    if (jCal.isCholHamoed()) {
      reminders.add('חול המועד (יעלה ויבוא, הלל ומוסף)');
    }
    if (isAseretYemeiTeshuvah(jCal) && !jCal.isYomTovAssurBemelacha()) {
      reminders.add('עשי״ת (המלך הקדוש, המלך המשפט וא״מ)');
    }
    if (isFastDay(jCal)) {
      reminders.add(isTishaBeav(jCal)
          ? 'תשעה באב (תפילין במנחה, עננו ונחם)'
          : 'תענית ציבור (סליחות, א״מ, עננו במנחה וויחל)');
    }
    if (!isMizmorLeTodahRecited(jCal)) {
      reminders.add('אין אומרים מזמור לתודה');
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
