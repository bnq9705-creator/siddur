import 'package:kosher_dart/kosher_dart.dart';

/// מנוע תאריכים והלכות תפילה לפי מנהג חב"ד (תחנון, הלל, יעלה ויבוא, ברך עלינו, עומר, עשי"ת ועוד)
class ChabadDates {
  static final TefilaRules _tefilaRules = TefilaRules(
    tachanunRecitedEndOfTishrei: false,
    tachanunRecitedWeekAfterShavuos: false,
    tachanunRecited13SivanOutOfIsrael: true,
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
  /// בערב (מ-17:00, צאת הכוכבים בחורף ועד חצות), אם אין סימולציה מפורשת, היום העברי כבר התחלף!
  static JewishCalendar effectiveArvitCalendar(
    DateTime now, {
    required bool isInIsrael,
    required bool isSimulated,
  }) {
    final cal = JewishCalendar.fromDateTime(now)..inIsrael = isInIsrael;
    if (!isSimulated && now.hour >= 17) {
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
    // ממוצאי שבת (17:00) ועד שעות הלילה המאוחרות של מוצ"ש (00:00–03:59 ביום א')
    return (now.weekday == DateTime.saturday && now.hour >= 17) ||
        (now.weekday == DateTime.sunday && now.hour < 4);
  }

  /// במוצאי שבת לא אומרים "ויהי נועם" ו"ואתה קדוש" אם חל יום טוב באחד מימי השבוע הבא (ימים א'–ו')
  static bool hasYomTovInComingWeek(JewishCalendar arvitCal) {
    final probe = arvitCal.clone();
    // מוודאים שבדיקת השבוע הקרוב מתחילה מיום א' (ימים א'–ו'), גם אם הלוח המועבר היה שבת (כמו בסימולציה)
    if (probe.getDayOfWeek() == JewishDate.saturday) {
      probe.forward(Calendar.DATE, 1);
    }
    for (int d = 0; d < 6; d++) {
      if (probe.isYomTovAssurBemelacha()) {
        return true;
      }
      probe.forward(Calendar.DATE, 1);
    }
    return false;
  }

  /// ימים שאין אומרים בהם תחנון לפי לוח כולל חב"ד ומנהג 770
  static bool isChabadNoTachanunDay(JewishCalendar jCal, {bool isWalledCity = false}) {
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

    // י' כסלו (חג הגאולה אדמו"ר האמצעי; בט' כסלו שחרית אומרים, ובמנחה של ט' כסלו מדלגים!) וכן י"ט–כ' כסלו
    if (month == JewishDate.KISLEV && (day == 10 || day == 19 || day == 20)) {
      return true;
    }

    // ה' טבת (דידן נצח — מנהג רווח בקהילות אנ"ש)
    if (month == JewishDate.TEVES && day == 5) {
      return true;
    }

    // ט"ו בשבט (ראשי שנה לאילנות; בי' שבט וכ"ב שבט ימי הילולא אומרים תחנון לפי לוח כולל חב"ד)
    if (month == JewishDate.SHEVAT && day == 15) {
      return true;
    }

    // פורים קטן / שושן פורים קטן באדר א'
    if (isLeap && month == JewishDate.ADAR && (day == 14 || day == 15)) {
      return true;
    }

    // פורים / שושן פורים (אדר בשנה פשוטה, אדר ב' במעוברת), ופורים משולש בירושלים (ט"ז אדר ביום א')
    final isMainAdar = (!isLeap && month == JewishDate.ADAR) || (isLeap && month == JewishDate.ADAR_II);
    if (isMainAdar && (day == 14 || day == 15)) {
      return true;
    }
    if (isWalledCity && isMainAdar && day == 16 && jCal.getDayOfWeek() == JewishDate.sunday) {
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

    // כ"ט אלול (ערב ראש השנה; בי"ח אלול אומרים תחנון לפי לוח כולל חב"ד)
    if (month == JewishDate.ELUL && day == 29) {
      return true;
    }

    return false;
  }

  /// בדיקת תחנון בשחרית לפי מנהג חב"ד
  static bool isTachanunRecitedShacharit(JewishCalendar jCal, {bool isWalledCity = false}) {
    if (isChabadNoTachanunDay(jCal, isWalledCity: isWalledCity)) return false;
    return _tefilaRules.isTachanunRecitedShacharis(jCal);
  }

  /// תחנון במנחה: לא נאמר בימים שאין בהם תחנון בשחרית, בערב שבת (יום שישי),
  /// וכן בערב יום שאין אומרים בו תחנון (למעט ערב ר"ה וערב יו"כ — ובערב פסח שני וערב י' כסלו אין תחנון במנחה!).
  static bool isTachanunRecitedMincha(JewishCalendar jCal, {bool isWalledCity = false}) {
    if (jCal.getDayOfWeek() == JewishDate.friday) return false;
    if (!isTachanunRecitedShacharit(jCal, isWalledCity: isWalledCity)) return false;

    final tomorrow = jCal.clone();
    tomorrow.forward(Calendar.DATE, 1);

    if (!isTachanunRecitedShacharit(tomorrow, isWalledCity: isWalledCity)) {
      final yomTovTomorrow = tomorrow.getYomTovIndex();
      // בערב ר"ה (כ"ח אלול במנחה) וערב יו"כ (ח' תשרי במנחה) אומרים תחנון; בשאר ערבי ימים ללא תחנון אין אומרים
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

  /// יעלה ויבוא: ר"ח, חול המועד (כולל הושענא רבה) ויום טוב האסור במלאכה בלבד — לא בחנוכה, פורים או ערבי יו"ט!
  static bool isYaalehVeYavo(JewishCalendar jCal) =>
      jCal.isRoshChodesh() ||
      jCal.isCholHamoed() ||
      jCal.getYomTovIndex() == JewishCalendar.HOSHANA_RABBA ||
      jCal.isYomTovAssurBemelacha();

  static bool isAlHaNisim(JewishCalendar jCal, {bool isWalledCity = false}) =>
      jCal.isChanukah() || isPurim(jCal, isWalledCity: isWalledCity);

  /// אבינו מלכנו הארוך (בעשי"ת ובתענית ציבור — למעט ת"ב, שבת, ערב יו"כ (אלא בשחרית כשיו"כ בשבת), ומנחה כשאין תחנון כגון ערב שבת וערב פורים!)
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
    // במנחה של ע"ש או י"ג אדר (תענית אסתר שחלה בערב פורים): כשאין תחנון במנחה אין אומרים א"מ
    if (isMincha && !isTachanunRecitedMincha(jCal)) return false;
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
    } else if (isWalledCity && isPurim(jCal, isWalledCity: false)) {
      reminders.add('פורים דפרזים (אין תחנון)');
    } else if (!isWalledCity && isShushanPurim(jCal)) {
      reminders.add('שושן פורים (אין תחנון)');
    }
    if (jCal.getYomTovIndex() == JewishCalendar.HOSHANA_RABBA) {
      reminders.add('הושענא רבה (יעלה ויבוא, הלל שלם, הושענות ומוסף)');
    } else if (jCal.isCholHamoed()) {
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

    final shacharitTachanun = isTachanunRecitedShacharit(jCal, isWalledCity: isWalledCity);
    final minchaTachanun = isTachanunRecitedMincha(jCal, isWalledCity: isWalledCity);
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
