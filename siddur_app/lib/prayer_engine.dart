import 'package:kosher_dart/kosher_dart.dart';
import 'chabad_dates.dart';
import 'parashot_data.dart';
import 'personal_chapters_manager.dart';
import 'siddur_catalog.dart';
import 'tehillim_data.dart';

class PrayerPage {
  final String pdfAssetPath;
  final int pageNumber;
  final String? sectionLabel;
  final String? skipInstruction;

  const PrayerPage({
    required this.pdfAssetPath,
    required this.pageNumber,
    this.sectionLabel,
    this.skipInstruction,
  });
}

/// מנוע תפילות חב"ד מדויק המתבסס על SiddurCatalog המאומת ועל ChabadDates.
class PrayerEngine {
  static const String baseShacharitPdf = SiddurCatalog.baseShacharitPdf;
  static const String torahReadingsPdf = SiddurCatalog.torahReadingsPdf;
  static const String tehillimPdf = SiddurCatalog.tehillimPdf;
  static const String specialReadingsPdf = SiddurCatalog.specialReadingsPdf;
  static const String roshChodeshPdf = SiddurCatalog.roshChodeshPdf;
  static const String minchaPdf = SiddurCatalog.minchaPdf;
  static const String arvitPdf = SiddurCatalog.arvitPdf;
  static const String kriatShemaMitaPdf = SiddurCatalog.kriatShemaMitaPdf;
  static const String birkatAmazonPdf = SiddurCatalog.birkatAmazonPdf;

  static PrayerPage _shacharitPage(int page, {String? skipInstruction}) {
    final doc = SiddurCatalog.shacharitPages[page];
    return PrayerPage(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: page,
      sectionLabel: doc?.title,
      skipInstruction: skipInstruction,
    );
  }

  /// ברכות השחר (עמודים 1–6)
  static List<PrayerPage> generateBirchotHashacharPlaylist() {
    return [
      for (int i = 1; i <= 6; i++) _shacharitPage(i),
    ];
  }

  /// קריאת שמע על המיטה (עמודים 1–7, עם הערה על תחילת/סיום הדף)
  static List<PrayerPage> generateKriatShemaMitaPlaylist() {
    return const [
      PrayerPage(
        pdfAssetPath: kriatShemaMitaPdf,
        pageNumber: 1,
        sectionLabel: 'סדר קריאת שמע על המיטה',
        skipInstruction: 'מתחילים מ"סדר קריאת שמע על המיטה" באמצע העמוד (רבון של עולם)',
      ),
      PrayerPage(pdfAssetPath: kriatShemaMitaPdf, pageNumber: 2, sectionLabel: 'שמע ישראל ופסוקי שמירה'),
      PrayerPage(pdfAssetPath: kriatShemaMitaPdf, pageNumber: 3, sectionLabel: 'וידוי וקריאת שמע'),
      PrayerPage(pdfAssetPath: kriatShemaMitaPdf, pageNumber: 4, sectionLabel: 'שיר למעלות והנה מטתו'),
      PrayerPage(pdfAssetPath: kriatShemaMitaPdf, pageNumber: 5, sectionLabel: 'למנצח בנגינות וברכך ה\''),
      PrayerPage(pdfAssetPath: kriatShemaMitaPdf, pageNumber: 6, sectionLabel: 'הודיעני וברכת המפיל'),
      PrayerPage(
        pdfAssetPath: kriatShemaMitaPdf,
        pageNumber: 7,
        sectionLabel: 'סיום ברכת המפיל',
        skipInstruction: 'מסתיימת ברכת המפיל בחלק העליון ("המאיר לעולם כלו בכבודו")',
      ),
    ];
  }

  /// ברכת המזון (או קפיצה ישירה למעין שלוש / בורא נפשות)
  static List<PrayerPage> generateBirkatHamazonPlaylist({
    DateTime? simulatedDate,
    bool isInIsrael = true,
    bool startAtMeeinShalosh = false,
  }) {
    final now = simulatedDate ?? DateTime.now();
    final jCal = JewishCalendar.fromDateTime(now)..inIsrael = isInIsrael;

    if (startAtMeeinShalosh) {
      return const [
        PrayerPage(
          pdfAssetPath: birkatAmazonPdf,
          pageNumber: 7,
          sectionLabel: 'ברכה אחרונה — מעין שלוש',
          skipInstruction: 'מתחילים מ"נוסח ברכה אחרונה מעין שלוש" בחצי התחתון',
        ),
        PrayerPage(
          pdfAssetPath: birkatAmazonPdf,
          pageNumber: 8,
          sectionLabel: 'סיום מעין שלוש ובורא נפשות',
        ),
      ];
    }

    final yaaleh = ChabadDates.isYaalehVeYavo(jCal);
    final alHaNisim = ChabadDates.isAlHaNisim(jCal);
    final extraNote = [
      if (yaaleh) 'זכור להוסיף "יעלה ויבוא"',
      if (alHaNisim) 'זכור להוסיף "על הנסים"',
    ].join(' • ');

    return [
      const PrayerPage(
        pdfAssetPath: birkatAmazonPdf,
        pageNumber: 1,
        sectionLabel: 'שיר המעלות',
        skipInstruction: 'בימים שאין תחנון אומרים "שיר המעלות בשוב ה\'"; בימים שאומרים תחנון אומרים "על נהרות בבל"',
      ),
      const PrayerPage(pdfAssetPath: birkatAmazonPdf, pageNumber: 2, sectionLabel: 'זימון והזן את הכל'),
      const PrayerPage(
        pdfAssetPath: birkatAmazonPdf,
        pageNumber: 3,
        sectionLabel: 'נודה לך ורצה',
        skipInstruction: null,
      ),
      const PrayerPage(pdfAssetPath: birkatAmazonPdf, pageNumber: 4, sectionLabel: 'רצה והטוב והמטיב'),
      PrayerPage(
        pdfAssetPath: birkatAmazonPdf,
        pageNumber: 5,
        sectionLabel: 'תוספות המועד וברכה רביעית',
        skipInstruction: extraNote.isNotEmpty ? extraNote : null,
      ),
      PrayerPage(
        pdfAssetPath: birkatAmazonPdf,
        pageNumber: 6,
        sectionLabel: 'הרחמן',
        skipInstruction: alHaNisim ? 'זכור "על הנסים" ב"על כולם" (אין בעמוד זה - צוין בעמ\' קודם)' : null,
      ),
      const PrayerPage(
        pdfAssetPath: birkatAmazonPdf,
        pageNumber: 7,
        sectionLabel: 'סיום ברכת המזון',
        skipInstruction: 'ברכת המזון מסתיימת ב"בורא פרי הגפן" (בהמשך העמוד מתחיל מעין שלוש)',
      ),
    ];
  }

  /// תפילת ערבית לחול (כולל התאמת מוצאי שבת, יעלה ויבוא, על הנסים וספירת העומר)
  static List<PrayerPage> generateArvitPlaylist({
    bool isInIsrael = true,
    DateTime? simulatedDate,
  }) {
    final now = simulatedDate ?? DateTime.now();
    final jCal = JewishCalendar.fromDateTime(now)..inIsrael = isInIsrael;
    final isMotzeiShabbat = now.weekday == DateTime.saturday;
    final omerDay = ChabadDates.getOmerDay(jCal);
    final yaaleh = ChabadDates.isYaalehVeYavo(jCal);
    final alHaNisim = ChabadDates.isAlHaNisim(jCal);

    final playlist = <PrayerPage>[
      const PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 1,
        sectionLabel: 'פתיחת ערבית וברכו',
        skipInstruction: 'מתחילים מ"תפלת ערבית לחול" (והוא רחום, שיר המעלות)',
      ),
      const PrayerPage(pdfAssetPath: arvitPdf, pageNumber: 2, sectionLabel: 'מעריב ערבים וקריאת שמע'),
      const PrayerPage(pdfAssetPath: arvitPdf, pageNumber: 3, sectionLabel: 'קריאת שמע ואמת ואמונה'),
      const PrayerPage(pdfAssetPath: arvitPdf, pageNumber: 4, sectionLabel: 'מי כמוכה והשכיבנו'),
      const PrayerPage(pdfAssetPath: arvitPdf, pageNumber: 5, sectionLabel: 'עמידה לערבית'),
      PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 6,
        sectionLabel: 'עמידה — אתה חונן',
        skipInstruction: isMotzeiShabbat ? 'מוצאי שבת: מוסיפים "אתה חוננתנו"' : null,
      ),
      const PrayerPage(pdfAssetPath: arvitPdf, pageNumber: 7, sectionLabel: 'עמידה — רפאנו וברך עלינו'),
      const PrayerPage(pdfAssetPath: arvitPdf, pageNumber: 8, sectionLabel: 'עמידה — תקע בשופר'),
      PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 9,
        sectionLabel: 'עמידה — מודים / יעלה ויבוא / על הנסים',
        skipInstruction: [
          if (yaaleh) 'היום מוסיפים "יעלה ויבוא"',
          if (alHaNisim) 'היום מוסיפים "על הנסים"',
        ].join(' • ').isEmpty
            ? null
            : [
                if (yaaleh) 'היום מוסיפים "יעלה ויבוא"',
                if (alHaNisim) 'היום מוסיפים "על הנסים"',
              ].join(' • '),
      ),
      const PrayerPage(pdfAssetPath: arvitPdf, pageNumber: 10, sectionLabel: 'עמידה — שים שלום'),
      PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 11,
        sectionLabel: isMotzeiShabbat ? 'אלהי נצור, קדיש תתקבל וויהי נועם' : 'אלהי נצור וקדיש תתקבל',
        skipInstruction: isMotzeiShabbat
            ? 'מוצאי שבת: אומרים "ויהי נועם" ו"יושב בסתר" בתחתית העמוד'
            : 'ביום חול מדלגים אחרי "קדיש תתקבל" לעלינו לשבח בעמוד הבא (ויהי נועם נאמר רק במוצ"ש)',
      ),
      PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 12,
        sectionLabel: isMotzeiShabbat ? 'ואתה קדוש ועלינו לשבח' : 'עלינו לשבח',
        skipInstruction: isMotzeiShabbat ? null : 'מדלגים על "ואתה קדוש" (של מוצ"ש) ומתחילים מ"עלינו לשבח"',
      ),
      PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 13,
        sectionLabel: 'סיום ערבית ואל תירא',
        skipInstruction: omerDay > 0
            ? 'לא לשכוח ספירת העומר (מפתח הסידור ← סדר ספירת העומר)! מסתיים לפני "סדר קריאת שמע על המטה"'
            : 'התפילה מסתיימת ב"אך צדיקים יודו לשמך" לפני ק"ש על המיטה',
      ),
    ];

    // בתקופת ספירת העומר מצרפים אוטומטית את דפי ספירת העומר בסיום ערבית
    if (omerDay > 0) {
      playlist.add(const PrayerPage(
        pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
        pageNumber: 3,
        sectionLabel: 'סדר ספירת העומר',
        skipInstruction: 'ספירת העומר מתחילה בתחתית העמוד',
      ));
      for (int p = 4; p <= 7; p++) {
        playlist.add(PrayerPage(
          pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
          pageNumber: p,
          sectionLabel: 'ספירת העומר — יום $omerDay לעומר',
        ));
      }
    }

    return playlist;
  }

  /// תפילת מנחה לחול (מתוקנת לחלוטין: קורבנות, אשרי, עמידה, ויחל בתענית, תחנון רק כשצריך, לדוד ה' אורי לפני עלינו!)
  static List<PrayerPage> generateMinchaPlaylist({
    bool isInIsrael = true,
    DateTime? simulatedDate,
  }) {
    final playlist = <PrayerPage>[];
    final now = simulatedDate ?? DateTime.now();
    final jCal = JewishCalendar.fromDateTime(now)..inIsrael = isInIsrael;

    final sayTachanun = ChabadDates.isTachanunRecitedMincha(jCal);
    final isFastDay = ChabadDates.isFastDay(jCal);
    final isLeDavid = isLeDavidPeriod(jCal);
    final yaaleh = ChabadDates.isYaalehVeYavo(jCal);
    final alHaNisim = ChabadDates.isAlHaNisim(jCal);

    // 1. קורבנות משחרית (14..17 — עד פטום הקטורת, ללא איזהו מקומן שבעמוד 18)
    for (int i = 14; i <= 17; i++) {
      playlist.add(_shacharitPage(i));
    }

    // 2. אשרי וחצי קדיש (1..2 במנחה)
    playlist.add(const PrayerPage(pdfAssetPath: minchaPdf, pageNumber: 1, sectionLabel: 'מנחה — אשרי'));
    playlist.add(const PrayerPage(
      pdfAssetPath: minchaPdf,
      pageNumber: 2,
      sectionLabel: 'חצי קדיש ותחילת עמידה',
    ));

    // 3. תענית ציבור: קריאת ויחל וההפטרה לפני עמידה
    if (isFastDay) {
      playlist.add(_shacharitPage(64, skipInstruction: 'תענית ציבור: מדלגים על "אל ארך אפים" ומתחילים מ"ויהי בנסע הארון"'));
      playlist.add(_shacharitPage(65));
      playlist.add(const PrayerPage(
        pdfAssetPath: specialReadingsPdf,
        pageNumber: 1,
        sectionLabel: 'קריאה לתענית צבור — ויחל',
        skipInstruction: 'מתחילים מ"קריאה לתענית צבור" בחלק התחתון',
      ));
      playlist.add(const PrayerPage(
        pdfAssetPath: specialReadingsPdf,
        pageNumber: 2,
        sectionLabel: 'ויחל והפטרת דרשו בהמצאו',
      ));
      playlist.add(const PrayerPage(
        pdfAssetPath: specialReadingsPdf,
        pageNumber: 3,
        sectionLabel: 'סיום הפטרת תענית צבור',
        skipInstruction: 'מסיימים הברכה האחרונה ("ברוך אתה ה\' מגן דוד") וחוזרים לחצי קדיש ולעמידה',
      ));
      playlist.add(_shacharitPage(70, skipInstruction: 'הכנסת ספר תורה — יהללו'));
    }

    // 4. עמידה (עמודים 3 עד 7)
    for (int i = 3; i <= 7; i++) {
      String? note;
      if (i == 3 && isFastDay) note = 'תענית ציבור: אומרים "עננו" בשומע תפלה';
      if (i == 5 && ChabadDates.isTishaBeav(jCal)) note = 'תשעה באב במנחה: אומרים "נחם" בבונה ירושלים';
      if (i == 6 && yaaleh) note = 'היום מוסיפים "יעלה ויבוא"';
      if (i == 7 && alHaNisim) note = 'היום מוסיפים "על הנסים"';
      playlist.add(PrayerPage(
        pdfAssetPath: minchaPdf,
        pageNumber: i,
        sectionLabel: 'עמידה למנחה',
        skipInstruction: note,
      ));
    }

    // 5. סוף עמידה ותחנון (עמוד 8 מכיל אלהי נצור בחצי העליון + תחנון בחצי התחתון!)
    if (sayTachanun) {
      playlist.add(const PrayerPage(
        pdfAssetPath: minchaPdf,
        pageNumber: 8,
        sectionLabel: 'אלהי נצור ותחילת תחנון',
      ));
      playlist.add(const PrayerPage(
        pdfAssetPath: minchaPdf,
        pageNumber: 9,
        sectionLabel: 'תחנון למנחה',
      ));
      // בחודש אלול עד הושענא רבה - לדוד ה' אורי נאמר לפני עלינו!
      if (isLeDavid) {
        playlist.add(const PrayerPage(
          pdfAssetPath: minchaPdf,
          pageNumber: 10,
          sectionLabel: 'סיום תחנון (לפני עלינו)',
          skipInstruction: 'מסיימים תחנון ("ואנחנו לא נדע"), ובדף הבא אומרים "לדוד ה\' אורי" לפני עלינו',
        ));
        playlist.add(_shacharitPage(76, skipInstruction: 'אומרים "לדוד ה\' אורי וישעי" וחוזרים לעלינו לשבח'));
      }
      playlist.add(PrayerPage(
        pdfAssetPath: minchaPdf,
        pageNumber: 10,
        sectionLabel: isLeDavid ? 'עלינו לשבח' : 'סיום תחנון ועלינו לשבח',
      ));
    } else {
      // אין תחנון במנחה: אומרים אלהי נצור בעמוד 8 ומדלגים על עמוד 9!
      playlist.add(const PrayerPage(
        pdfAssetPath: minchaPdf,
        pageNumber: 8,
        sectionLabel: 'סיום עמידה (אלהי נצור)',
        skipInstruction: 'אין אומרים תחנון היום: מסיימים "עושה שלום" ומדלגים ישר לעמוד הבא (ולעלינו)',
      ));
      if (isLeDavid) {
        playlist.add(_shacharitPage(76, skipInstruction: 'אומרים "לדוד ה\' אורי וישעי" לפני עלינו לשבח'));
      }
      playlist.add(const PrayerPage(
        pdfAssetPath: minchaPdf,
        pageNumber: 10,
        sectionLabel: 'עלינו לשבח',
        skipInstruction: 'מתחילים מ"עלינו לשבח" בחצי התחתון של העמוד (מדלגים על תחנון)',
      ));
    }

    // 6. סיום עלינו וקדיש יתום (עמוד 11)
    playlist.add(const PrayerPage(
      pdfAssetPath: minchaPdf,
      pageNumber: 11,
      sectionLabel: 'סיום עלינו לשבח וקדיש יתום',
      skipInstruction: 'התפילה מסתיימת ב"אך צדיקים יודו לשמך" לפני תפלת ערבית',
    ));

    return playlist;
  }

  /// תפילת שחרית לחול דינמית ומאומתת במלואה לכל יום ומועד בשנה
  static List<PrayerPage> generateShacharitPlaylist({
    bool isInIsrael = true,
    DateTime? simulatedDate,
    bool? alwaysIncludeChapter20,
    bool? includePersonalChapters,
    bool? includeElulTehillim,
  }) {
    final playlist = <PrayerPage>[];
    final now = simulatedDate ?? DateTime.now();
    final jCal = JewishCalendar.fromDateTime(now)..inIsrael = isInIsrael;

    final forceChapter20 = alwaysIncludeChapter20 ?? PersonalChaptersManager.alwaysIncludeChapter20;
    final allowElul = includeElulTehillim ?? PersonalChaptersManager.includeElulInShacharit;
    final allowPersonal = includePersonalChapters ?? true;

    final isRoshChodesh = jCal.isRoshChodesh();
    final isCholHaMoed = jCal.isCholHamoed();
    final isChanukah = jCal.isChanukah();
    final isPurim = ChabadDates.isPurim(jCal);
    final isTishaBeav = ChabadDates.isTishaBeav(jCal);
    final isFastDay = ChabadDates.isFastDay(jCal);
    final sayTachanun = ChabadDates.isTachanunRecitedShacharit(jCal);
    final sayHallel = ChabadDates.isHallelRecited(jCal);
    final sayHallelShalem = ChabadDates.isHallelShalemRecited(jCal);
    final isMonThu = now.weekday == DateTime.monday || now.weekday == DateTime.thursday;
    final hasTorahReading = isMonThu || isRoshChodesh || isCholHaMoed || isChanukah || isPurim || isFastDay;

    // 1. ברכות השחר ופסוקי דזמרה עד סוף גאל ישראל (1..44)
    for (int i = 1; i <= 44; i++) {
      String? note;
      if (i == 24) {
        note = 'מזמור לתודה (עמ\' 31): מדלגים בערבי פסחים, חוה"מ פסח וערב יו"כ בלבד';
      }
      playlist.add(_shacharitPage(i, skipInstruction: note));
    }

    // 2. עמידה (45..55)
    for (int i = 45; i <= 55; i++) {
      String? note;
      if (i == 53 && isFastDay) note = 'תענית ציבור: אומרים "עננו" בשומע תפלה';
      if (i == 54 && (isRoshChodesh || isCholHaMoed)) note = 'מוסיפים "יעלה ויבוא"';
      if (i == 54 && (isChanukah || isPurim)) note = 'מוסיפים "על הנסים"';
      playlist.add(_shacharitPage(i, skipInstruction: note));
    }

    // 3. אלהי נצור + תחנון (עמ' 56) ודיני תחנון / חצי קדיש (57..63)
    if (sayTachanun) {
      playlist.add(_shacharitPage(56));
      playlist.add(_shacharitPage(
        57,
        skipInstruction: isMonThu
            ? 'שני וחמישי: ממשיכים ל"והוא רחום" בעמוד הבא'
            : 'היום ממשיכים מיד ל"אבינו מלכנו / ואנחנו לא נדע" בעמוד הבא (מדלגים על והוא רחום)',
      ));
      if (isMonThu) {
        // שני וחמישי: והוא רחום (58, 59, 60, 61, 62) + עמוד 63 (סיום + ואנחנו לא נדע + חצי קדיש)
        for (int i = 58; i <= 63; i++) {
          playlist.add(_shacharitPage(i));
        }
      } else {
        // ראשון/שלישי/רביעי/שישי: מדלגים על 58..62 הישר לעמוד 63 (מאבינו מלכנו ועד חצי קדיש)
        playlist.add(_shacharitPage(
          63,
          skipInstruction: 'מתחילים מ"אבינו מלכנו אבינו אתה... ואנחנו לא נדע" וחצי קדיש',
        ));
      }
    } else {
      // אין תחנון: אומרים אלהי נצור בעמ' 56 ומדלגים ישר לחצי קדיש בעמ' 63 (או הלל בחלק הבא)
      playlist.add(_shacharitPage(
        56,
        skipInstruction: sayHallel
            ? 'אין תחנון היום: מסיימים "עושה שלום" ומדלגים ישר ל"סדר הלל"!'
            : 'אין תחנון היום: מסיימים "עושה שלום" ומדלגים לחצי קדיש בעמוד הבא',
      ));
      if (!sayHallel) {
        playlist.add(_shacharitPage(
          63,
          skipInstruction: 'מתחילים מ"חצי קדיש" בתחתית העמוד בלבד',
        ));
      }
    }

    // 4. הלל (ראש חודש / חנוכה / חול המועד פסח וסוכות) + קדיש תתקבל
    if (sayHallel) {
      final hallelLabel = sayHallelShalem ? 'הלל שלם' : 'חצי הלל (מדלגים לא לנו / אהבתי)';
      playlist.add(PrayerPage(
        pdfAssetPath: roshChodeshPdf,
        pageNumber: 1,
        sectionLabel: 'סדר $hallelLabel',
        skipInstruction: isCholHaMoed && jCal.getYomTovIndex() != JewishCalendar.CHOL_HAMOED_PESACH
            ? 'בחול המועד סוכות מברכים על הלולב בראש העמוד לפני ההלל'
            : 'מתחילים מ"סדר הלל" בחלק התחתון (מדלגים על נטילת לולב)',
      ));
      playlist.add(PrayerPage(
        pdfAssetPath: roshChodeshPdf,
        pageNumber: 2,
        sectionLabel: hallelLabel,
        skipInstruction: sayHallelShalem ? null : 'מדלגים על קטע "לא לנו" (בצאת ישראל -> מוסיף עליכם)',
      ));
      playlist.add(PrayerPage(
        pdfAssetPath: roshChodeshPdf,
        pageNumber: 3,
        sectionLabel: hallelLabel,
        skipInstruction: sayHallelShalem ? null : 'מדלגים על קטע "אהבתי" (מה אשיב -> הודו לה\')',
      ));
      playlist.add(PrayerPage(pdfAssetPath: roshChodeshPdf, pageNumber: 4, sectionLabel: hallelLabel));
      playlist.add(PrayerPage(
        pdfAssetPath: roshChodeshPdf,
        pageNumber: 5,
        sectionLabel: 'סיום ההלל',
        skipInstruction: 'סיום ההלל עד "מלך מהולל בתשבחות" (המשך העמוד הוא מוסף שייאמר לאחר קה"ת)',
      ));
      playlist.add(_shacharitPage(69, skipInstruction: 'מתחילים מ"קדיש תתקבל" בחלק התחתון'));
      playlist.add(_shacharitPage(70, skipInstruction: 'סיום "קדיש תתקבל" (וממשיכים להוצאת ספר תורה)'));
    }

    // 5. קריאת התורה (שני וחמישי / ראש חודש / חנוכה / פורים / חוה"מ / תעניות)
    if (hasTorahReading) {
      playlist.add(_shacharitPage(
        64,
        skipInstruction: (isMonThu && sayTachanun)
            ? null
            : 'מדלגים על "אל ארך אפים" ומתחילים מ"ויהי בנסע הארון" באמצע העמוד',
      ));
      playlist.add(_shacharitPage(65));

      if (isRoshChodesh && isChanukah) {
        // ו' או ז' דחנוכה שחל בר"ח טבת — קוראים גם ר"ח וגם חנוכה
        playlist.add(const PrayerPage(
          pdfAssetPath: specialReadingsPdf,
          pageNumber: 1,
          sectionLabel: 'קריאת ראש חודש טבת',
          skipInstruction: 'המשך העמוד של תענית אינו שייך — ממשיכים מיד לנשיא של חנוכה',
        ));
        playlist.add(const PrayerPage(
          pdfAssetPath: specialReadingsPdf,
          pageNumber: 5,
          sectionLabel: 'קריאת חנוכה (ראש חודש)',
        ));
      } else if (isRoshChodesh) {
        playlist.add(const PrayerPage(
          pdfAssetPath: specialReadingsPdf,
          pageNumber: 1,
          sectionLabel: 'קריאת התורה לראש חודש',
          skipInstruction: 'קריאת ראש חודש מסתיימת בסוף פסקה ראשונה ("ויהי בשני... ואחריו...")',
        ));
      } else if (isChanukah) {
        final dayOfChanukah = jCal.getDayOfChanukah();
        if (dayOfChanukah == 1) {
          playlist.add(const PrayerPage(
            pdfAssetPath: specialReadingsPdf,
            pageNumber: 3,
            sectionLabel: 'קריאת חנוכה — יום א\'',
            skipInstruction: 'מתחילים ב"קריאה לימי חנוכה" בתחתית העמוד',
          ));
          playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 4, sectionLabel: 'נשיא יום א\''));
        } else if (dayOfChanukah >= 2 && dayOfChanukah <= 4) {
          playlist.add(PrayerPage(
            pdfAssetPath: specialReadingsPdf,
            pageNumber: 4,
            sectionLabel: 'קריאת חנוכה — יום $dayOfChanukah',
          ));
        } else if (dayOfChanukah == 5) {
          playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 4, sectionLabel: 'קריאת חנוכה — יום ה\''));
          playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 5, sectionLabel: 'סיום נשיא יום ה\''));
        } else if (dayOfChanukah == 6 || dayOfChanukah == 7) {
          playlist.add(PrayerPage(
            pdfAssetPath: specialReadingsPdf,
            pageNumber: 5,
            sectionLabel: 'קריאת חנוכה — יום $dayOfChanukah',
          ));
        } else {
          // יום ח' — זאת חנוכה
          playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 5, sectionLabel: 'קריאת זאת חנוכה — יום ח\''));
          playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 6, sectionLabel: 'פרשת המנורה — זאת חנוכה'));
        }
      } else if (isPurim) {
        playlist.add(const PrayerPage(
          pdfAssetPath: specialReadingsPdf,
          pageNumber: 7,
          sectionLabel: 'קריאת פורים (ויבא עמלק)',
          skipInstruction: 'קריאת פורים נמצאת בחלק העליון של העמוד בלבד',
        ));
      } else if (isTishaBeav) {
        // ת"ב: בשחרית קוראים "כי תוליד בנים" (דברים ד כ"ה-מ) והפטרה
        playlist.add(const PrayerPage(
          pdfAssetPath: torahReadingsPdf,
          pageNumber: 19,
          sectionLabel: 'תשעה באב — פרשת ואתחנן ("כי תוליד בנים")',
          skipInstruction: 'קוראים מ"כי תוליד בנים" (דברים ד, כה-מ) בחומש, וכן הפטרת אסף אסיפם',
        ));
      } else if (isFastDay) {
        playlist.add(const PrayerPage(
          pdfAssetPath: specialReadingsPdf,
          pageNumber: 1,
          sectionLabel: 'קריאת תענית צבור — ויחל',
          skipInstruction: 'מתחילים מ"קריאה לתענית צבור" בתחתית העמוד',
        ));
        playlist.add(const PrayerPage(
          pdfAssetPath: specialReadingsPdf,
          pageNumber: 2,
          sectionLabel: 'סיום ויחל',
          skipInstruction: 'בבקר (שחרית) אומרים ויחל בלבד; ההפטרה היא למנחה',
        ));
      } else if (isCholHaMoed) {
        final yti = jCal.getYomTovIndex();
        final isSukkot = yti == JewishCalendar.SUCCOS ||
            yti == JewishCalendar.CHOL_HAMOED_SUCCOS ||
            yti == JewishCalendar.HOSHANA_RABBA;
        if (isSukkot) {
          playlist.add(const PrayerPage(
            pdfAssetPath: specialReadingsPdf,
            pageNumber: 11,
            sectionLabel: 'קריאת חוה"מ סוכות',
            skipInstruction: 'מתחילים מ"קריאה לחול המועד של סוכות" בחלק התחתון',
          ));
          playlist.add(const PrayerPage(
            pdfAssetPath: specialReadingsPdf,
            pageNumber: 12,
            sectionLabel: 'קריאת חוה"מ סוכות (המשך)',
          ));
        } else {
          // חוה"מ פסח לפי ימי החודש והלוח המודפס בעמ' 26
          final day = jCal.getJewishDayOfMonth();
          if (day == 16 && isInIsrael) {
            // ט"ז ניסן בא"י = שור או כשב (הנמצא בעמוד 7-8) + במוסף "ובחדש הראשון" (עמ' 24)
            playlist.add(const PrayerPage(
              pdfAssetPath: specialReadingsPdf,
              pageNumber: 7,
              sectionLabel: 'חוה"מ פסח יום א\' (בא"י) — שור או כשב',
            ));
            playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 8));
            playlist.add(const PrayerPage(
              pdfAssetPath: specialReadingsPdf,
              pageNumber: 24,
              sectionLabel: 'קריאת המפטיר (ובחדש הראשון)',
            ));
          } else if (day == 17) {
            playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 27, sectionLabel: 'חוה"מ פסח — קדש לי'));
          } else if (day == 18) {
            playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 27, sectionLabel: 'חוה"מ פסח — אם כסף'));
            playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 28));
          } else if (day == 19) {
            playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 28, sectionLabel: 'חוה"מ פסח — פסל לך'));
            playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 29));
          } else {
            // כ' ניסן (במדבר סיני)
            playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 29, sectionLabel: 'חוה"מ פסח — במדבר סיני'));
          }
        }
      } else {
        // קריאה רגילה של שני וחמישי: פרשת השבוע הקרובה מתוך torah_readings.pdf
        final parasha = getUpcomingParashaData(now, isInIsrael: isInIsrael);
        if (parasha != null) {
          for (final p in parasha.pages) {
            playlist.add(PrayerPage(
              pdfAssetPath: torahReadingsPdf,
              pageNumber: p,
              sectionLabel: 'פרשת ${parasha.hebrewName}',
            ));
          }
        }
      }
    }

    // 6. אשרי (66), למנצח פרק כ' (רק בתחנון או בהגדרת משתמש), ובא לציון (67..70)
    // תיקון חשוב: עמוד 67 מכיל את תחילת "ובא לציון" ולכן נכלל תמיד!
    playlist.add(_shacharitPage(
      66,
      skipInstruction: (sayTachanun || forceChapter20)
          ? null
          : 'אין תחנון היום: מסיימים "אשרי", מדלגים על "למנצח" וממשיכים ל"ובא לציון" בעמוד הבא',
    ));
    playlist.add(_shacharitPage(
      67,
      skipInstruction: (sayTachanun || forceChapter20)
          ? null
          : 'מדלגים על 2 השורות העליונות (סוף למנצח) ומתחילים מ"ובא לציון גואל"',
    ));
    playlist.add(_shacharitPage(68));
    playlist.add(_shacharitPage(69));

    // עמוד 70: סוף קדיש תתקבל + יהללו (בקריאת התורה) + תפלה לדוד (רק כשיש תחנון!)
    String? p70Note;
    if (hasTorahReading && !sayTachanun) {
      p70Note = 'אומרים "יהללו" בהכנסת ספר התורה, ומדלגים על "תפלה לדוד" (אין תחנון היום)';
    } else if (!hasTorahReading && !sayTachanun) {
      p70Note = 'היום אין הכנסת ס"ת ואין "תפלה לדוד" — ממשיכים מ"קדיש תתקבל" הישר ל"בית יעקב" בעמוד הבא';
    } else if (!hasTorahReading && sayTachanun) {
      p70Note = 'מדלגים על "יהללו" ואומרים "תפלה לדוד" (אלא אם מתפללים ביחיד)';
    }
    playlist.add(_shacharitPage(70, skipInstruction: p70Note));

    // 7. מוסף (בראש חודש או בחוה"מ) + הושענות בחוה"מ סוכות (בחול המועד שלם)
    if (isRoshChodesh) {
      playlist.add(const PrayerPage(
        pdfAssetPath: roshChodeshPdf,
        pageNumber: 5,
        sectionLabel: 'מוסף לראש חודש',
        skipInstruction: 'חולצים תפילין לפני מוסף ומתחילים מ"מוסף לראש חודש" בחצי התחתון',
      ));
      for (int p = 6; p <= 8; p++) {
        playlist.add(PrayerPage(pdfAssetPath: roshChodeshPdf, pageNumber: p, sectionLabel: 'מוסף לראש חודש'));
      }
      playlist.add(const PrayerPage(
        pdfAssetPath: roshChodeshPdf,
        pageNumber: 9,
        sectionLabel: 'סיום מוסף ראש חודש',
        skipInstruction: 'מסיימים מוסף לפני "סדר עירוב תבשילין"',
      ));
    } else if (isCholHaMoed) {
      // הושענות לפני מוסף או אחרי מוסף לפי חוה"מ סוכות (בסוכות אומרים הושענות אחר הלל/מוסף — בחב"ד הושענות מיד אחר הושענא או אחר מוסף, כאן מנגישים את מוסף חוה"מ!)
      for (int p = 1; p <= 10; p++) {
        playlist.add(PrayerPage(
          pdfAssetPath: SiddurCatalog.musafCholHaMoedPdf,
          pageNumber: p,
          sectionLabel: 'מוסף לחול המועד',
        ));
      }
      final yti = jCal.getYomTovIndex();
      if (yti == JewishCalendar.SUCCOS ||
          yti == JewishCalendar.CHOL_HAMOED_SUCCOS ||
          yti == JewishCalendar.HOSHANA_RABBA) {
        for (int p = 1; p <= 10; p++) {
          playlist.add(PrayerPage(
            pdfAssetPath: SiddurCatalog.hoshanotPdf,
            pageNumber: p,
            sectionLabel: yti == JewishCalendar.HOSHANA_RABBA ? 'סדר הושענא רבה' : 'סדר הושענות',
          ));
        }
      }
    }

    // 8. בית יעקב + שיר של יום (אחרי מוסף בראש חודש או אחרי תפלה לדוד בימים רגילים, לפי הדף הספציפי של היום!)
    playlist.addAll(_getShirShelYomPages(now.weekday, isRoshChodesh: isRoshChodesh, sayTachanun: sayTachanun));

    // 9. ברכי נפשי (בראש חודש בלבד — מופיע אחרי שיר של יום)
    if (isRoshChodesh) {
      final alreadyOn74 = playlist.isNotEmpty &&
          playlist.last.pdfAssetPath == baseShacharitPdf &&
          playlist.last.pageNumber == 74;
      if (!alreadyOn74) {
        playlist.add(_shacharitPage(74, skipInstruction: 'בראש חודש: אומרים "ברכי נפשי" מהחצי התחתון של העמוד'));
      }
      playlist.add(_shacharitPage(75));
      playlist.add(_shacharitPage(
        76,
        skipInstruction: isLeDavidPeriod(jCal)
            ? 'סיום "ברכי נפשי", ולאחריו "לדוד ה\' אורי וישעי" ואין כאלהינו'
            : 'סיום "ברכי נפשי" (2 שורות עליונות), מדלגים ל"קוה אל ה\'" ו"אין כאלהינו" בתחתית העמוד',
      ));
    }

    // 10. לדוד ה' אורי (אלול עד הוש"ר), קווה אל ה', אין כאלהינו, פטום הקטורת, עלינו, שש זכירות ותפלת הדרך (76..81)
    final leDavid = isLeDavidPeriod(jCal);
    if (!isRoshChodesh) {
      playlist.add(_shacharitPage(
        76,
        skipInstruction: leDavid
            ? 'מתחילים מ"לדוד ה\' אורי וישעי" (אלול–הוש"ר), קוה ואין כאלהינו'
            : 'מדלגים על "ברכי נפשי" ו"לדוד ה\' אורי", מתחילים מ"קוה אל ה\'" ו"אין כאלהינו" בתחתית העמוד',
      ));
    } else if (leDavid) {
      // בראש חודש אלול (א' אלול / ב' דר"ח) כבר היינו ב-76 עבור סיום ברכי נפשי — ממשיכים ללא כפילות
    }

    for (int i = 77; i <= 81; i++) {
      playlist.add(_shacharitPage(
        i,
        skipInstruction: i == 80
            ? 'לאחר "אל תירא" יש פרשיות התפילין (למי שמתפלל עם תפילין דר"ת) ושש זכירות'
            : null,
      ));
    }

    // 11. תהילים יומי, אלול-תשרי ופרקים אישיים בסיום שחרית
    try {
      final dayOfMonth = jCal.getJewishDayOfMonth();
      if (tehillimMap.containsKey(dayOfMonth)) {
        for (final p in tehillimMap[dayOfMonth]!) {
          playlist.add(PrayerPage(
            pdfAssetPath: tehillimPdf,
            pageNumber: p,
            sectionLabel: 'תהילים יומי — יום ${ChabadDates.formatDayOfMonthHeb(dayOfMonth)}',
          ));
        }
      }
      if (jCal.getDaysInJewishMonth() == 29 && dayOfMonth == 29) {
        if (tehillimMap.containsKey(30)) {
          for (final p in tehillimMap[30]!) {
            playlist.add(PrayerPage(
              pdfAssetPath: tehillimPdf,
              pageNumber: p,
              sectionLabel: 'תהילים יומי — השלמת יום ל\' בחודש חסר',
            ));
          }
        }
      }

      if (allowElul && isElulTishreiPeriod(jCal)) {
        final elulChapters = getElulTishreiChapters(jCal);
        for (final ch in elulChapters) {
          final info = tehillimChaptersMap[ch];
          if (info != null) {
            for (final p in info.pages) {
              if (!playlist.any((item) => item.pdfAssetPath == tehillimPdf && item.pageNumber == p)) {
                playlist.add(PrayerPage(
                  pdfAssetPath: tehillimPdf,
                  pageNumber: p,
                  sectionLabel: 'תהילים אלול–תשרי — פרק ${info.hebrewNumber}',
                ));
              }
            }
          }
        }
      }

      if (allowPersonal) {
        final personalPages = PersonalChaptersManager.getShacharitPersonalPages(now, jCal);
        for (final p in personalPages) {
          if (!playlist.any((item) => item.pdfAssetPath == tehillimPdf && item.pageNumber == p)) {
            playlist.add(PrayerPage(
              pdfAssetPath: tehillimPdf,
              pageNumber: p,
              sectionLabel: 'פרק תהילים אישי',
            ));
          }
        }
      }
    } catch (_) {}

    return playlist;
  }

  /// מחזיר אך ורק את דפי "שיר של יום" המתאימים ליום השבוע הספציפי (בלי להעמיס ימים אחרים!)
  static List<PrayerPage> _getShirShelYomPages(
    int weekday, {
    required bool isRoshChodesh,
    required bool sayTachanun,
  }) {
    final pages = <PrayerPage>[];
    switch (weekday) {
      case DateTime.sunday:
        pages.add(_shacharitPage(
          71,
          skipInstruction: sayTachanun
              ? 'מתחילים מ"בית יעקב" ושיר של יום ראשון'
              : 'אין תחנון: מדלגים על "למן אמתך" ומתחילים מ"בית יעקב" ושיר של יום ראשון',
        ));
        break;
      case DateTime.monday:
        pages.add(_shacharitPage(
          71,
          skipInstruction: 'אומרים "בית יעקב" (ושיר המעלות לולי ה\'), ומדלגים לשיר של יום שני בעמוד הבא',
        ));
        pages.add(_shacharitPage(
          72,
          skipInstruction: 'שיר של יום שני נמצא בחצי העליון ("שיר מזמור לבני קרח")',
        ));
        break;
      case DateTime.tuesday:
        pages.add(_shacharitPage(
          71,
          skipInstruction: 'אומרים "בית יעקב", ומדלגים לשיר של יום שלישי בעמוד הבא',
        ));
        pages.add(_shacharitPage(
          72,
          skipInstruction: 'שיר של יום שלישי נמצא בחצי התחתון ("מזמור לאסף אלקים נצב")',
        ));
        break;
      case DateTime.wednesday:
        pages.add(_shacharitPage(
          71,
          skipInstruction: 'אומרים "בית יעקב", ומדלגים לשיר של יום רביעי בעמוד 73',
        ));
        pages.add(_shacharitPage(
          73,
          skipInstruction: 'שיר של יום רביעי נמצא בחצי העליון ("אל נקמות ה\'")',
        ));
        break;
      case DateTime.thursday:
        pages.add(_shacharitPage(
          71,
          skipInstruction: 'אומרים "בית יעקב", ומדלגים לשיר של יום חמישי בעמוד 73',
        ));
        pages.add(_shacharitPage(
          73,
          skipInstruction: 'שיר של יום חמישי מתחיל בחצי התחתון ("למנצח על הגתית")',
        ));
        pages.add(_shacharitPage(
          74,
          skipInstruction: isRoshChodesh
              ? 'סוף יום חמישי בראש העמוד — ובהמשך העמוד "ברכי נפשי"'
              : 'סוף יום חמישי בראש העמוד בלבד (עד "ומצור דבש אשביעך")',
        ));
        break;
      case DateTime.friday:
        pages.add(_shacharitPage(
          71,
          skipInstruction: 'אומרים "בית יעקב", ומדלגים לשיר של יום ששי בעמוד 74',
        ));
        if (!isRoshChodesh) {
          pages.add(_shacharitPage(
            74,
            skipInstruction: 'שיר של יום ששי נמצא במרכז העמוד ("ה\' מלך גאות לבש")',
          ));
        } else {
          // בראש חודש: 74 מתווסף מיד בהמשך עבור יום ו' + ברכי נפשי יחד!
          pages.add(_shacharitPage(
            74,
            skipInstruction: 'שיר של יום ששי ("ה\' מלך") ולאחריו מיד "ברכי נפשי"',
          ));
        }
        break;
      default:
        pages.add(_shacharitPage(71));
    }
    return pages;
  }

  /// יוצר פלייליסט פשוט לכל קובץ מודולרי מ"מפתח הסידור"
  static List<PrayerPage> generateSimpleDocumentPlaylist(
    String pdfAssetPath,
    int totalPages, {
    String? sectionLabel,
  }) {
    return [
      for (int i = 1; i <= totalPages; i++)
        PrayerPage(
          pdfAssetPath: pdfAssetPath,
          pageNumber: i,
          sectionLabel: sectionLabel,
        ),
    ];
  }
}
