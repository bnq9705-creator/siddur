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
  final double fadeTopFraction;
  final double fadeBottomFraction;

  const PrayerPage({
    required this.pdfAssetPath,
    required this.pageNumber,
    this.sectionLabel,
    this.skipInstruction,
    this.fadeTopFraction = 0.0,
    this.fadeBottomFraction = 1.0,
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
  static const String taanitSelichotPdf = SiddurCatalog.taanitSelichotPdf;

  static PrayerPage _shacharitPage(
    int page, {
    String? sectionLabel,
    String? skipInstruction,
    double fadeTopFraction = 0.0,
    double fadeBottomFraction = 1.0,
  }) {
    final doc = SiddurCatalog.shacharitPages[page];
    return PrayerPage(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: page,
      sectionLabel: sectionLabel ?? doc?.title,
      skipInstruction: skipInstruction,
      fadeTopFraction: fadeTopFraction,
      fadeBottomFraction: fadeBottomFraction,
    );
  }

  /// ברכות השחר (עמודים 1–6)
  static List<PrayerPage> generateBirchotHashacharPlaylist() {
    return [
      for (int i = 1; i <= 6; i++) _shacharitPage(i),
    ];
  }

  /// קריאת שמע על המיטה (ממוקד במדויק: מ"סדר קריאת שמע על המיטה" בעמ' 1 עד סיום המפיל בעמ' 7)
  static List<PrayerPage> generateKriatShemaMitaPlaylist() {
    return const [
      PrayerPage(
        pdfAssetPath: kriatShemaMitaPdf,
        pageNumber: 1,
        sectionLabel: 'סדר קריאת שמע על המיטה',
        skipInstruction: 'מתחילים מ"סדר קריאת שמע על המיטה" (רבון של עולם)',
        fadeTopFraction: 0.345,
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
        skipInstruction: 'ק"ש על המיטה מסתיימת לפני "הודו לה\' כי טוב"',
        fadeBottomFraction: 0.298,
      ),
    ];
  }

  /// הדלקת נרות חנוכה (עמוד 3 ממוקד — ללא הקפות שמחת תורה וללא מגילת אסתר!)
  static List<PrayerPage> generateChanukahCandlesPlaylist() {
    return const [
      PrayerPage(
        pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
        pageNumber: 3,
        sectionLabel: 'דיני וסדר הדלקת נרות חנוכה',
        skipInstruction: 'בליל א׳ מברכים ג׳ ברכות (כולל שהחיינו); בשאר הלילות ב׳ ברכות, ואומרים "הנרות הללו"',
        fadeTopFraction: 0.165,
        fadeBottomFraction: 0.832,
      ),
    ];
  }

  /// ברכות מגילת אסתר (חלק תחתון בעמ' 3 + חלק עליון בעמ' 4 — ללא ספירת העומר!)
  static List<PrayerPage> generateMegillahBlessingsPlaylist() {
    return const [
      PrayerPage(
        pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
        pageNumber: 3,
        sectionLabel: 'דיני קריאת המגילה',
        fadeTopFraction: 0.832,
      ),
      PrayerPage(
        pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
        pageNumber: 4,
        sectionLabel: 'ברכות לפני ואחרי המגילה ושושנת יעקב',
        fadeBottomFraction: 0.785,
      ),
    ];
  }

  /// סדר ספירת העומר המדויק (ללא דפי שמחת תורה / חנוכה / מגילה!)
  static List<PrayerPage> generateSefiratHaOmerPlaylist({int omerDay = 0}) {
    if (omerDay == 1) {
      return const [
        PrayerPage(
          pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
          pageNumber: 5,
          sectionLabel: 'ספירת העומר — יום 1 לעומר',
          skipInstruction: 'מברכים וסופרים יום א׳ לעומר, לשם יחוד, למנצח ואנא בכח',
        ),
        PrayerPage(
          pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
          pageNumber: 6,
          sectionLabel: 'סיום רבונו של עולם',
          fadeBottomFraction: 0.165,
        ),
      ];
    }
    if (omerDay >= 2 && omerDay <= 25) {
      return [
        PrayerPage(
          pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
          pageNumber: 5,
          sectionLabel: 'ספירת העומר — יום $omerDay לעומר',
          skipInstruction: 'מברכים ומכוונים בעמוד זה, סופרים "היום $omerDay ימים" בעמוד הבא',
        ),
        PrayerPage(
          pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
          pageNumber: 6,
          sectionLabel: 'נוסח הספירה — יום $omerDay לעומר',
          skipInstruction: 'סופרים את יום $omerDay לעומר, וממשיכים ל"למנצח" ו"אנא בכח"',
        ),
        const PrayerPage(
          pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
          pageNumber: 5,
          sectionLabel: 'למנצח ואנא בכח',
          fadeTopFraction: 0.45,
        ),
        const PrayerPage(
          pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
          pageNumber: 6,
          sectionLabel: 'סיום רבונו של עולם',
          fadeBottomFraction: 0.165,
        ),
      ];
    }
    if (omerDay >= 26 && omerDay <= 49) {
      return [
        PrayerPage(
          pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
          pageNumber: 5,
          sectionLabel: 'ספירת העומר — יום $omerDay לעומר',
          skipInstruction: 'מברכים ומכוונים בעמוד זה, סופרים "היום $omerDay ימים" בעמוד הבא',
        ),
        PrayerPage(
          pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
          pageNumber: 7,
          sectionLabel: 'נוסח הספירה — יום $omerDay לעומר',
        ),
        const PrayerPage(
          pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
          pageNumber: 5,
          sectionLabel: 'למנצח ואנא בכח',
          fadeTopFraction: 0.45,
        ),
        const PrayerPage(
          pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
          pageNumber: 6,
          sectionLabel: 'סיום רבונו של עולם',
          fadeBottomFraction: 0.165,
        ),
      ];
    }
    // מחוץ לימי הספירה (בעיון מהמפתח)
    return const [
      PrayerPage(
        pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
        pageNumber: 4,
        sectionLabel: 'הלכות ספירת העומר',
        fadeTopFraction: 0.785,
      ),
      PrayerPage(
        pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
        pageNumber: 5,
        sectionLabel: 'ברכה, ספירה ולמנצח',
      ),
      PrayerPage(
        pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
        pageNumber: 6,
        sectionLabel: 'ימי הספירה ב׳–כ״ה',
      ),
      PrayerPage(
        pdfAssetPath: SiddurCatalog.chanukahPurimOmerPdf,
        pageNumber: 7,
        sectionLabel: 'ימי הספירה כ״ו–מ״ט',
      ),
    ];
  }

  /// סדר קידוש לבנה (ממוקד ללא דיני לולב שבתחתית עמ' 3)
  static List<PrayerPage> generateKiddushLevanaPlaylist() {
    return const [
      PrayerPage(pdfAssetPath: SiddurCatalog.kiddushLevanaPdf, pageNumber: 1, sectionLabel: 'סדר קידוש לבנה'),
      PrayerPage(pdfAssetPath: SiddurCatalog.kiddushLevanaPdf, pageNumber: 2, sectionLabel: 'סדר קידוש לבנה'),
      PrayerPage(
        pdfAssetPath: SiddurCatalog.kiddushLevanaPdf,
        pageNumber: 3,
        sectionLabel: 'סיום קידוש לבנה (עלינו וקדיש יתום)',
        fadeBottomFraction: 0.700,
      ),
    ];
  }

  /// סדר נטילת ידים לסעודה והמוציא (ממוקד לעמ' 2–5 בלבדמתוך ברכת הנהנין)
  static List<PrayerPage> generateNetilatYadayimPlaylist() {
    return [
      for (int p = 2; p <= 5; p++)
        PrayerPage(
          pdfAssetPath: SiddurCatalog.birchotHaNeheninPdf,
          pageNumber: p,
          sectionLabel: 'נטילת ידים לסעודה והלכותיה',
        ),
    ];
  }

  /// אל מלא רחמים בלבד (תחתית עמ' 6 ביארצייט)
  static List<PrayerPage> generateKelMalehPlaylist() {
    return const [
      PrayerPage(
        pdfAssetPath: SiddurCatalog.yahrzeitAshkavaPdf,
        pageNumber: 6,
        sectionLabel: 'תפילת אל מלא רחמים',
        fadeTopFraction: 0.735,
      ),
    ];
  }

  /// סדר עירוב תבשילין בלבד (תחתית עמ' 9 בר"ח)
  static List<PrayerPage> generateEruvTavshilinPlaylist() {
    return const [
      PrayerPage(
        pdfAssetPath: roshChodeshPdf,
        pageNumber: 9,
        sectionLabel: 'סדר עירוב תבשילין',
        fadeTopFraction: 0.612,
      ),
    ];
  }

  /// אבינו מלכנו הארוך (3 עמ׳ מתוך taanit_selichot.pdf)
  static List<PrayerPage> generateLongAvinuMalkeinuPages({bool isAseret = false}) {
    final instruction = isAseret
        ? 'פותחין הארון: אומרים "חדש עלינו שנה טובה" ו"כתבנו בספר..." (נוסח עשי״ת)'
        : 'בתענית ציבור: אומרים "ברך עלינו שנה טובה" ו"זכרנו לחיים טובים" (ומדלגים על "כתבנו")';
    return [
      PrayerPage(
        pdfAssetPath: taanitSelichotPdf,
        pageNumber: 1,
        sectionLabel: 'אבינו מלכנו (הארוך)',
        skipInstruction: instruction,
        fadeTopFraction: 0.578,
      ),
      const PrayerPage(
        pdfAssetPath: taanitSelichotPdf,
        pageNumber: 2,
        sectionLabel: 'אבינו מלכנו (המשך)',
      ),
      const PrayerPage(
        pdfAssetPath: taanitSelichotPdf,
        pageNumber: 3,
        sectionLabel: 'סיום אבינו מלכנו',
        fadeBottomFraction: 0.728,
      ),
    ];
  }

  /// סליחות לתעניות ציבור (י׳ בטבת, תענית אסתר, י״ז בתמוז) ואבינו מלכנו (בצום גדליה: אבינו מלכנו בלבד)
  static List<PrayerPage> generateFastDaySelichotPlaylist(JewishCalendar jCal) {
    final yti = jCal.getYomTovIndex();

    // צום גדליה (עשי״ת): אין סליחות בתוך שחרית — רק אבינו מלכנו הארוך בנוסח עשי״ת
    if (yti == JewishCalendar.FAST_OF_GEDALYAH) {
      return generateLongAvinuMalkeinuPages(isAseret: true);
    }

    // עשרה בטבת
    if (yti == JewishCalendar.TENTH_OF_TEVES) {
      return [
        for (int p = 4; p <= 6; p++)
          PrayerPage(
            pdfAssetPath: taanitSelichotPdf,
            pageNumber: p,
            sectionLabel: 'סליחות לעשרה בטבת',
          ),
        ...generateLongAvinuMalkeinuPages(),
      ];
    }
    // תענית אסתר (י״ג אדר או מוקדם י״א אדר)
    if (yti == JewishCalendar.FAST_OF_ESTHER) {
      return [
        for (int p = 7; p <= 9; p++)
          PrayerPage(
            pdfAssetPath: taanitSelichotPdf,
            pageNumber: p,
            sectionLabel: 'סליחות לתענית אסתר',
          ),
        const PrayerPage(
          pdfAssetPath: taanitSelichotPdf,
          pageNumber: 10,
          sectionLabel: 'סיום סליחות לתענית אסתר',
          fadeBottomFraction: 0.195,
        ),
        ...generateLongAvinuMalkeinuPages(),
      ];
    }
    // שבעה עשר בתמוז (י״ז או נדחה י״ח)
    if (yti == JewishCalendar.SEVENTEEN_OF_TAMMUZ) {
      return [
        const PrayerPage(
          pdfAssetPath: taanitSelichotPdf,
          pageNumber: 10,
          sectionLabel: 'סליחות לשבעה עשר בתמוז',
          fadeTopFraction: 0.195,
        ),
        const PrayerPage(
          pdfAssetPath: taanitSelichotPdf,
          pageNumber: 11,
          sectionLabel: 'סליחות לשבעה עשר בתמוז',
        ),
        const PrayerPage(
          pdfAssetPath: taanitSelichotPdf,
          pageNumber: 12,
          sectionLabel: 'סליחות לשבעה עשר בתמוז',
        ),
        ...generateLongAvinuMalkeinuPages(),
      ];
    }

    // עיון כללי מתוך המפתח
    return [
      ...generateLongAvinuMalkeinuPages(),
      for (int p = 4; p <= 12; p++)
        PrayerPage(
          pdfAssetPath: taanitSelichotPdf,
          pageNumber: p,
          sectionLabel: p <= 6
              ? 'סליחות לעשרה בטבת'
              : (p <= 9 ? 'סליחות לתענית אסתר' : 'סליחות לתענית אסתר וי״ז בתמוז'),
        ),
    ];
  }

  /// ברכת המזון (או קפיצה ישירה למעין שלוש / בורא נפשות), מתואמת לשעת לילה ודיני מגדיל/מגדול
  static List<PrayerPage> generateBirkatHamazonPlaylist({
    DateTime? simulatedDate,
    bool isInIsrael = true,
    bool isWalledCity = false,
    bool startAtMeeinShalosh = false,
  }) {
    final now = simulatedDate ?? DateTime.now();
    final jCal = ChabadDates.effectiveArvitCalendar(
      now,
      isInIsrael: isInIsrael,
      isSimulated: simulatedDate != null,
    );
    final yaaleh = ChabadDates.isYaalehVeYavo(jCal);
    final alHaNisim = ChabadDates.isAlHaNisim(jCal, isWalledCity: isWalledCity);
    final hasMusaf = jCal.isRoshChodesh() ||
        jCal.isCholHamoed() ||
        jCal.getYomTovIndex() == JewishCalendar.HOSHANA_RABBA ||
        jCal.isYomTovAssurBemelacha();

    if (startAtMeeinShalosh) {
      return [
        PrayerPage(
          pdfAssetPath: birkatAmazonPdf,
          pageNumber: 7,
          sectionLabel: 'ברכה אחרונה — מעין שלוש',
          skipInstruction: yaaleh
              ? 'היום מוסיפים "וזכרנו לטובה" (לר״ח / מועד) בתוך ברכת על הארץ'
              : null,
          fadeTopFraction: 0.345,
        ),
        const PrayerPage(
          pdfAssetPath: birkatAmazonPdf,
          pageNumber: 8,
          sectionLabel: 'סיום מעין שלוש ובורא נפשות',
          fadeBottomFraction: 0.362,
        ),
      ];
    }

    final sayTachanun = ChabadDates.isTachanunRecitedShacharit(jCal, isWalledCity: isWalledCity);

    return [
      PrayerPage(
        pdfAssetPath: birkatAmazonPdf,
        pageNumber: 1,
        sectionLabel: sayTachanun ? 'על נהרות בבל' : 'שיר המעלות בשוב ה׳',
        skipInstruction: sayTachanun
            ? 'היום אומרים תחנון: מתחילים מ"על נהרות בבל" בראש העמוד'
            : 'היום אין אומרים תחנון: מתחילים מ"שיר המעלות בשוב ה\'"',
      ),
      const PrayerPage(pdfAssetPath: birkatAmazonPdf, pageNumber: 2, sectionLabel: 'זימון והזן את הכל'),
      PrayerPage(
        pdfAssetPath: birkatAmazonPdf,
        pageNumber: 3,
        sectionLabel: 'נודה לך ורחם',
        skipInstruction: alHaNisim ? 'זכור להוסיף כאן "על הנסים" (לפני "ועל הכל")' : null,
      ),
      PrayerPage(
        pdfAssetPath: birkatAmazonPdf,
        pageNumber: 4,
        sectionLabel: 'רחם, יעלה ויבוא והטוב והמטיב',
        skipInstruction: yaaleh ? 'זכור להוסיף כאן "יעלה ויבוא" בתוך ברכת רחם' : null,
      ),
      const PrayerPage(
        pdfAssetPath: birkatAmazonPdf,
        pageNumber: 5,
        sectionLabel: 'הרחמן',
      ),
      PrayerPage(
        pdfAssetPath: birkatAmazonPdf,
        pageNumber: 6,
        sectionLabel: 'הרחמן (מועדים וברכות)',
        skipInstruction: yaaleh ? 'היום מוסיפים "הרחמן הוא יחדש / ינחילנו"' : null,
      ),
      PrayerPage(
        pdfAssetPath: birkatAmazonPdf,
        pageNumber: 7,
        sectionLabel: 'סיום ברכת המזון',
        skipInstruction: hasMusaf
            ? 'היום (ר״ח / חוה״מ / יו״ט) אומרים "מִגְדּוֹל" (מסתיימת לפני מעין שלוש)'
            : 'ביום חול (כולל חנוכה ופורים) אומרים "מַגְדִּיל" (מסתיימת לפני מעין שלוש)',
        fadeBottomFraction: 0.345,
      ),
    ];
  }

  /// תפילת ערבית לחול (מתואמת לשעת הערב, מוצאי שבת עם/בלי יום טוב בשבוע, ט"ב במוצ"ש, עשי"ת, יעלה ויבוא, על הנסים וספירת העומר לפני עלינו)
  static List<PrayerPage> generateArvitPlaylist({
    bool isInIsrael = true,
    bool isWalledCity = false,
    DateTime? simulatedDate,
  }) {
    final now = simulatedDate ?? DateTime.now();
    final isSimulated = simulatedDate != null;
    final jCal = ChabadDates.effectiveArvitCalendar(
      now,
      isInIsrael: isInIsrael,
      isSimulated: isSimulated,
    );
    final isMotzeiShabbat = ChabadDates.isMotzeiShabbatForArvit(now, isSimulated: isSimulated);
    final nextCal = jCal.clone()..forward(Calendar.DATE, 1);
    final isTishaBeav = ChabadDates.isTishaBeav(jCal) ||
        (isSimulated && isMotzeiShabbat && now.weekday == DateTime.saturday && ChabadDates.isTishaBeav(nextCal));
    final hasYomTovWeek = isMotzeiShabbat && ChabadDates.hasYomTovInComingWeek(jCal);
    final showVihiNoam = isMotzeiShabbat && !hasYomTovWeek && !isTishaBeav;
    final showVeAtaKadosh = isMotzeiShabbat && !hasYomTovWeek; // בט"ב במוצ"ש אומרים ואתה קדוש בלי ויהי נועם!

    final omerDay = ChabadDates.getOmerDay(jCal);
    final yaaleh = ChabadDates.isYaalehVeYavo(jCal);
    final alHaNisim = ChabadDates.isAlHaNisim(jCal, isWalledCity: isWalledCity);
    final isAseret = ChabadDates.isAseretYemeiTeshuvah(jCal) && !jCal.isYomTovAssurBemelacha();
    final isMashiv = ChabadDates.isMashivHaruach(jCal);
    final isTalUmatar = ChabadDates.isVeseinTalUmatar(jCal);

    final playlist = <PrayerPage>[
      const PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 1,
        sectionLabel: 'פתיחת ערבית וברכו',
        skipInstruction: 'מתחילים מ"תפלת ערבית לחול" (והוא רחום, שיר המעלות)',
        fadeTopFraction: 0.305,
      ),
      const PrayerPage(pdfAssetPath: arvitPdf, pageNumber: 2, sectionLabel: 'מעריב ערבים וקריאת שמע'),
      const PrayerPage(pdfAssetPath: arvitPdf, pageNumber: 3, sectionLabel: 'קריאת שמע ואמת ואמונה'),
      const PrayerPage(pdfAssetPath: arvitPdf, pageNumber: 4, sectionLabel: 'מי כמוכה והשכיבנו'),
      PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 5,
        sectionLabel: 'עמידה לערבית',
        skipInstruction: isAseret
            ? 'עשי״ת: אומרים "זכרנו לחיים"; וכן ${isMashiv ? "משיב הרוח ומוריד הגשם" : "מוריד הטל"}'
            : (isMashiv ? 'אומרים "משיב הרוח ומוריד הגשם"' : 'אומרים "מוריד הטל"'),
      ),
      PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 6,
        sectionLabel: 'עמידה — הקדוש, אתה חונן',
        skipInstruction: [
          if (isAseret) 'עשי״ת: "מי כמוך אב הרחמן" ו"המלך הקדוש!"',
          if (isMotzeiShabbat) 'מוצאי שבת: מוסיפים "אתה חוננתנו"',
        ].join(' • ').isEmpty
            ? null
            : [
                if (isAseret) 'עשי״ת: "מי כמוך אב הרחמן" ו"המלך הקדוש!"',
                if (isMotzeiShabbat) 'מוצאי שבת: מוסיפים "אתה חוננתנו"',
              ].join(' • '),
      ),
      PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 7,
        sectionLabel: 'עמידה — רפאנו וברך עלינו',
        skipInstruction: [
          isTalUmatar ? 'אומרים "ותן טל ומטר לברכה"' : 'אומרים "ותן ברכה"',
          if (isAseret) 'המלך המשפט!',
        ].join(' • '),
      ),
      PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 8,
        sectionLabel: 'עמידה — תקע בשופר ורצה',
        skipInstruction: yaaleh ? 'בתחתית העמוד (רצה) מוסיפים "יעלה ויבוא"' : null,
      ),
      PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 9,
        sectionLabel: 'עמידה — מודים / יעלה ויבוא / על הנסים',
        skipInstruction: [
          if (yaaleh) 'הלילה מוסיפים "יעלה ויבוא"',
          if (alHaNisim) 'הלילה מוסיפים "על הנסים"',
        ].join(' • ').isEmpty
            ? null
            : [
                if (yaaleh) 'הלילה מוסיפים "יעלה ויבוא"',
                if (alHaNisim) 'הלילה מוסיפים "על הנסים"',
              ].join(' • '),
      ),
      PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 10,
        sectionLabel: 'עמידה — שים שלום',
        skipInstruction: isAseret ? 'עשי״ת: אומרים "וכתוב לחיים טובים" ו"בספר חיים"' : null,
      ),
      PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 11,
        sectionLabel: showVihiNoam ? 'אלהי נצור, קדיש תתקבל וויהי נועם' : 'אלהי נצור וקדיש תתקבל',
        skipInstruction: showVihiNoam
            ? 'מוצאי שבת: אומרים "ויהי נועם" בתחתית העמוד'
            : (isTishaBeav
                ? (isMotzeiShabbat
                    ? 'מוצאי שבת ט׳ באב: קוראים איכה, אין אומרים "ויהי נועם" — ממשיכים ל"ואתה קדוש" בעמוד הבא'
                    : 'ליל תשעה באב: מדלגים על "תתקבל" בקדיש, קוראים איכה ואומרים "ואתה קדוש"')
                : (hasYomTovWeek
                    ? 'מוצאי שבת לפני שבוע עם יום טוב: אין אומרים "ויהי נועם" ו"ואתה קדוש" — מדלגים לעלינו'
                    : (omerDay > 0
                        ? 'מסיימים קדיש שלם וסופרים ספירת העומר (בעמוד הבא) לפני עלינו לשבח'
                        : 'ביום חול מדלגים על "ויהי נועם" לעלינו לשבח בעמוד הבא'))),
        fadeBottomFraction: showVihiNoam ? 1.0 : 0.435,
      ),
    ];

    if (omerDay > 0) {
      if (showVeAtaKadosh) {
        playlist.add(const PrayerPage(
          pdfAssetPath: arvitPdf,
          pageNumber: 12,
          sectionLabel: 'ואתה קדוש (מוצאי שבת)',
          skipInstruction: 'אומרים "ואתה קדוש" וקדיש, ולאחר מכן סופרים ספירת העומר לפני עלינו',
          fadeBottomFraction: 0.678,
        ));
      }
      // בחב"ד סופרים ספירת העומר לפני "עלינו לשבח"!
      playlist.addAll(generateSefiratHaOmerPlaylist(omerDay: omerDay));
      playlist.add(const PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 12,
        sectionLabel: 'עלינו לשבח',
        skipInstruction: 'לאחר ספירת העומר אומרים "עלינו לשבח"',
        fadeTopFraction: 0.678,
      ));
    } else {
      playlist.add(PrayerPage(
        pdfAssetPath: arvitPdf,
        pageNumber: 12,
        sectionLabel: showVeAtaKadosh ? 'ואתה קדוש ועלינו לשבח' : 'עלינו לשבח',
        skipInstruction: showVeAtaKadosh
            ? (isTishaBeav ? 'במוצ״ש ט׳ באב אומרים "ואתה קדוש" לאחר איכה, ומסיימים בעלינו' : null)
            : 'מתחילים מ"עלינו לשבח" בחלק התחתון',
        fadeTopFraction: showVeAtaKadosh ? 0.0 : 0.678,
      ));
    }

    playlist.add(const PrayerPage(
      pdfAssetPath: arvitPdf,
      pageNumber: 13,
      sectionLabel: 'סיום ערבית ואל תירא',
      skipInstruction: 'התפילה מסתיימת ב"אך צדיקים יודו לשמך" לפני ק"ש על המיטה',
      fadeBottomFraction: 0.345,
    ));

    return playlist;
  }

  /// תפילת מנחה לחול (קורבנות, אשרי, עמידה, ויחל בתענית, תחנון / א״מ ארוך, לדוד ה׳ אורי לפני עלינו!)
  static List<PrayerPage> generateMinchaPlaylist({
    bool isInIsrael = true,
    bool isWalledCity = false,
    DateTime? simulatedDate,
  }) {
    final playlist = <PrayerPage>[];
    final now = simulatedDate ?? DateTime.now();
    final jCal = JewishCalendar.fromDateTime(now)..inIsrael = isInIsrael;

    final sayTachanun = ChabadDates.isTachanunRecitedMincha(jCal, isWalledCity: isWalledCity);
    final isFastDay = ChabadDates.isFastDay(jCal);
    final isTishaBeav = ChabadDates.isTishaBeav(jCal);
    final isErevYomKippur = jCal.getJewishMonth() == JewishDate.TISHREI && jCal.getJewishDayOfMonth() == 9;
    final isLeDavid = isLeDavidPeriod(jCal);
    final yaaleh = ChabadDates.isYaalehVeYavo(jCal);
    final alHaNisim = ChabadDates.isAlHaNisim(jCal, isWalledCity: isWalledCity);
    final isAseret = ChabadDates.isAseretYemeiTeshuvah(jCal) && !jCal.isYomTovAssurBemelacha();
    final isLongAM = ChabadDates.isLongAvinuMalkeinuRecited(jCal, isMincha: true);
    final isMashiv = ChabadDates.isMashivHaruach(jCal);
    final isTalUmatar = ChabadDates.isVeseinTalUmatar(jCal);

    // 1. קורבנות משחרית (14..17 — עד פטום הקטורת, ללא איזהו מקומן)
    for (int i = 14; i <= 17; i++) {
      String? note;
      if (i == 14 && isTishaBeav) {
        note = 'תשעה באב במנחה: מניחים טלית ותפילין בברכה (ובסיום משלימים שיר של יום ובית יעקב)';
      }
      playlist.add(_shacharitPage(i, skipInstruction: note));
    }

    // 2. אשרי, ואם תענית ציבור: ויחל והפטרה לפני חצי קדיש ועמידה!
    playlist.add(const PrayerPage(pdfAssetPath: minchaPdf, pageNumber: 1, sectionLabel: 'מנחה — אשרי'));
    if (isFastDay) {
      playlist.add(const PrayerPage(
        pdfAssetPath: minchaPdf,
        pageNumber: 2,
        sectionLabel: 'סיום אשרי (לפני ויחל)',
        skipInstruction: 'בתענית ציבור מדלגים על חצי קדיש כאן ומוציאים ספר תורה לקריאת "ויחל"',
        fadeBottomFraction: 0.14,
      ));
      playlist.add(_shacharitPage(
        64,
        skipInstruction: 'תענית ציבור במנחה: מדלגים על "אל ארך אפים" ומתחילים מ"ויהי בנסע הארון"',
        fadeTopFraction: 0.45,
      ));
      playlist.add(_shacharitPage(65));
      playlist.add(const PrayerPage(
        pdfAssetPath: specialReadingsPdf,
        pageNumber: 1,
        sectionLabel: 'קריאה לתענית צבור — ויחל',
        skipInstruction: 'מתחילים מ"קריאה לתענית צבור" בחלק התחתון',
        fadeTopFraction: 0.615,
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
        skipInstruction: 'מסיימים ברכת "מגן דוד" וממשיכים ליהללו, חצי קדיש ועמידה',
        fadeBottomFraction: 0.568,
      ));
      playlist.add(_shacharitPage(
        70,
        sectionLabel: 'הכנסת ספר תורה — יהללו',
        skipInstruction: 'אומרים "יהללו" וחוזרים לחצי קדיש ועמידה (בעמוד הבא)',
        fadeTopFraction: 0.340,
        fadeBottomFraction: 0.505,
      ));
      playlist.add(PrayerPage(
        pdfAssetPath: minchaPdf,
        pageNumber: 2,
        sectionLabel: 'חצי קדיש ותחילת עמידה',
        skipInstruction: isAseret
            ? 'עשי״ת: "זכרנו", "מי כמוך"; וכן ${isMashiv ? "משיב הרוח ומוריד הגשם" : "מוריד הטל"}'
            : (isMashiv ? 'אומרים "משיב הרוח ומוריד הגשם"' : 'אומרים "מוריד הטל"'),
        fadeTopFraction: 0.13,
      ));
    } else {
      playlist.add(PrayerPage(
        pdfAssetPath: minchaPdf,
        pageNumber: 2,
        sectionLabel: 'חצי קדיש ותחילת עמידה',
        skipInstruction: isAseret
            ? 'עשי״ת: "זכרנו", "מי כמוך"; וכן ${isMashiv ? "משיב הרוח ומוריד הגשם" : "מוריד הטל"}'
            : (isMashiv ? 'אומרים "משיב הרוח ומוריד הגשם"' : 'אומרים "מוריד הטל"'),
      ));
    }

    // 4. עמידה (עמודים 3 עד 7)
    for (int i = 3; i <= 7; i++) {
      final notes = <String>[];
      if (i == 3) {
        if (isAseret) notes.add('המלך הקדוש!');
        if (isFastDay) notes.add('תענית ציבור: הש״ץ אומר "עננו" בין גואל לרפאנו');
      }
      if (i == 4) {
        notes.add(isTalUmatar ? 'אומרים "ברך עלינו (ותן טל ומטר לברכה)"' : 'אומרים "ברכנו (ותן ברכה)"');
        if (isAseret) notes.add('המלך המשפט!');
      }
      if (i == 5) {
        if (isTishaBeav) notes.add('תשעה באב במנחה: אומרים "נחם" בבונה ירושלים');
        if (isFastDay) notes.add('תענית ציבור: היחיד אומר "עננו" בתוך "שומע תפלה"');
      }
      if (i == 6) {
        if (yaaleh) notes.add('היום מוסיפים "יעלה ויבוא"');
        if (alHaNisim) notes.add('היום מוסיפים "על הנסים"');
      }
      if (i == 7) {
        if (isAseret) notes.add('עשי״ת: אומרים "וכתוב לחיים טובים"');
        if (isFastDay) notes.add('בחזרת הש״ץ (במנחה קטנה) אומר הש״ץ "אלהינו... ברכנו בברכה המשולשת"');
      }
      playlist.add(PrayerPage(
        pdfAssetPath: minchaPdf,
        pageNumber: i,
        sectionLabel: 'עמידה למנחה',
        skipInstruction: notes.isEmpty ? null : notes.join(' • '),
      ));
    }

    // 5. סוף עמידה, תחנון ואבינו מלכנו הארוך (בעשי"ת או בתענית ציבור)
    if (sayTachanun) {
      playlist.add(PrayerPage(
        pdfAssetPath: minchaPdf,
        pageNumber: 8,
        sectionLabel: 'סיום עמידה ותחילת תחנון',
        skipInstruction: isAseret ? 'עשי״ת: אומרים "בספר חיים" (ו"עושה השלום")' : null,
      ));
      playlist.add(const PrayerPage(
        pdfAssetPath: minchaPdf,
        pageNumber: 9,
        sectionLabel: 'תחנון למנחה',
      ));
      if (isLongAM) {
        playlist.addAll(generateLongAvinuMalkeinuPages(isAseret: isAseret));
      }
      if (isLeDavid) {
        playlist.add(PrayerPage(
          pdfAssetPath: minchaPdf,
          pageNumber: 10,
          sectionLabel: 'סיום תחנון (לפני עלינו)',
          skipInstruction: 'מסיימים תחנון ("ואנחנו לא נדע"), ואומרים "לדוד ה\' אורי" לפני עלינו',
          fadeTopFraction: isLongAM ? 0.14 : 0.0,
          fadeBottomFraction: 0.45,
        ));
        playlist.add(_shacharitPage(
          76,
          sectionLabel: 'לדוד ה\' אורי וישעי',
          skipInstruction: 'אומרים "לדוד ה\' אורי וישעי" וחוזרים לעלינו לשבח',
          fadeTopFraction: 0.14,
          fadeBottomFraction: 0.56,
        ));
        playlist.add(const PrayerPage(
          pdfAssetPath: minchaPdf,
          pageNumber: 10,
          sectionLabel: 'עלינו לשבח',
          fadeTopFraction: 0.45,
        ));
      } else {
        playlist.add(PrayerPage(
          pdfAssetPath: minchaPdf,
          pageNumber: 10,
          sectionLabel: 'סיום תחנון ועלינו לשבח',
          skipInstruction: isLongAM ? 'ממשיכים מ"ואנחנו לא נדע" וקדיש שלם לעלינו לשבח' : null,
          fadeTopFraction: isLongAM ? 0.14 : 0.0,
        ));
      }
    } else {
      playlist.add(PrayerPage(
        pdfAssetPath: minchaPdf,
        pageNumber: 8,
        sectionLabel: 'סיום עמידה (אלהי נצור)',
        skipInstruction: isErevYomKippur
            ? 'ערב יום כיפור במנחה: אומרים וידוי ("אשמנו / על חטא") לפני "יהיו לרצון" האחרון שבתום אלהי נצור'
            : [
                if (isAseret) 'עשי״ת: אומרים "בספר חיים"',
                'אין אומרים תחנון במנחה היום: מסיימים "עושה שלום" ומדלגים ישר להמשך',
              ].join(' • '),
        fadeBottomFraction: 0.69,
      ));
      if (isLongAM) {
        playlist.addAll(generateLongAvinuMalkeinuPages(isAseret: isAseret));
      }
      if (isLeDavid) {
        playlist.add(_shacharitPage(
          76,
          sectionLabel: 'לדוד ה\' אורי וישעי',
          skipInstruction: 'אומרים "לדוד ה\' אורי וישעי" לפני עלינו לשבח',
          fadeTopFraction: 0.14,
          fadeBottomFraction: 0.56,
        ));
      }
      playlist.add(const PrayerPage(
        pdfAssetPath: minchaPdf,
        pageNumber: 10,
        sectionLabel: 'עלינו לשבח',
        skipInstruction: 'מתחילים מ"עלינו לשבח" בחצי התחתון של העמוד (מדלגים על תחנון)',
        fadeTopFraction: 0.45,
      ));
    }

    // 6. סיום עלינו וקדיש יתום (עמוד 11 — ללא התחלת ערבית בתחתית!)
    playlist.add(const PrayerPage(
      pdfAssetPath: minchaPdf,
      pageNumber: 11,
      sectionLabel: 'סיום עלינו לשבח וקדיש יתום',
      skipInstruction: 'התפילה מסתיימת ב"אך צדיקים יודו לשמך" לפני תפלת ערבית',
      fadeBottomFraction: 0.305,
    ));

    if (isTishaBeav) {
      playlist.addAll(_getShirShelYomPages(now.weekday, isRoshChodesh: false, sayTachanun: false));
    }

    return playlist;
  }

  /// תפילת שחרית לחול דינמית ומאומתת במלואה לכל יום ומועד בשנה (כולל הלל, סליחות, אבינו מלכנו הארוך, קה"ת, מוסף, וסדר תהילים הניתן לגרירה)
  static List<PrayerPage> generateShacharitPlaylist({
    bool isInIsrael = true,
    bool isWalledCity = false,
    DateTime? simulatedDate,
    bool? alwaysIncludeChapter20,
    bool? includePersonalChapters,
    bool? includeElulTehillim,
    List<String>? tehillimOrderOverride,
  }) {
    final playlist = <PrayerPage>[];
    final now = simulatedDate ?? DateTime.now();
    final jCal = JewishCalendar.fromDateTime(now)..inIsrael = isInIsrael;

    final forceChapter20 = alwaysIncludeChapter20 ?? PersonalChaptersManager.alwaysIncludeChapter20;
    final allowElul = includeElulTehillim ?? PersonalChaptersManager.includeElulInShacharit;
    final allowPersonal = includePersonalChapters ?? true;

    final yti = jCal.getYomTovIndex();
    final isHoshanaRabbah = yti == JewishCalendar.HOSHANA_RABBA;
    final isRoshChodesh = jCal.isRoshChodesh();
    final isCholHaMoed = jCal.isCholHamoed() || isHoshanaRabbah;
    final hasMusaf = isRoshChodesh || isCholHaMoed;
    final isChanukah = jCal.isChanukah();
    final isPurim = ChabadDates.isPurim(jCal, isWalledCity: isWalledCity);
    final isTishaBeav = ChabadDates.isTishaBeav(jCal);
    final isFastDay = ChabadDates.isFastDay(jCal);
    final isAseret = ChabadDates.isAseretYemeiTeshuvah(jCal) && !jCal.isYomTovAssurBemelacha();
    final isLongAM = ChabadDates.isLongAvinuMalkeinuRecited(jCal, isMincha: false);
    final sayMizmorLeTodah = ChabadDates.isMizmorLeTodahRecited(jCal);
    final sayTachanun = ChabadDates.isTachanunRecitedShacharit(jCal, isWalledCity: isWalledCity);
    final sayHallel = ChabadDates.isHallelRecited(jCal) || isHoshanaRabbah;
    final sayHallelShalem = ChabadDates.isHallelShalemRecited(jCal) || isHoshanaRabbah;
    final isMonThu = now.weekday == DateTime.monday || now.weekday == DateTime.thursday;
    final hasTorahReading = isMonThu || isRoshChodesh || isCholHaMoed || isChanukah || isPurim || isFastDay;
    final isMashiv = ChabadDates.isMashivHaruach(jCal);
    final isTalUmatar = ChabadDates.isVeseinTalUmatar(jCal);

    final isSukkotChmOrHR = isCholHaMoed &&
        (yti == JewishCalendar.SUCCOS ||
            yti == JewishCalendar.CHOL_HAMOED_SUCCOS ||
            isHoshanaRabbah);

    // 1. ברכות השחר ופסוקי דזמרה עד סוף גאל ישראל (1..44)
    for (int i = 1; i <= 44; i++) {
      String? note;
      if (isTishaBeav && (i == 6 || i == 7)) {
        note = 'תשעה באב בשחרית: אין מניחים טלית ותפילין בבוקר (מניחים במנחה)';
      } else if (isCholHaMoed && i == 7) {
        note = 'חול המועד: לפי מנהג חב״ד אין מניחים תפילין כלל (לא רש״י ולא ר״ת)';
      } else if (i == 24 && isHoshanaRabbah) {
        note = 'הושענא רבה: מוסיפים מזמורי שבת בפסוקי דזמרה, אומרים "מזמור לתודה", ומדלגים על "נשמת כל חי"';
      } else if (i == 26 && !sayMizmorLeTodah) {
        note = 'היום מדלגים על "מזמור לתודה" (מדלגים ישר ל"יהי כבוד")!';
      }
      playlist.add(_shacharitPage(i, skipInstruction: note));
    }

    // 2. עמידה (45..55)
    for (int i = 45; i <= 55; i++) {
      final notes = <String>[];
      if (i == 46) {
        if (isAseret) notes.add('עשי״ת: "זכרנו לחיים"');
        notes.add(isMashiv ? 'משיב הרוח ומוריד הגשם' : 'מוריד הטל');
      }
      if (i == 47 && isAseret) {
        notes.add('עשי״ת: "מי כמוך אב הרחמן" והמלך הקדוש!');
      }
      if (i == 48 && isFastDay) {
        notes.add('תענית ציבור בשחרית: הש״ץ בלבד אומר "עננו" בין גואל לרפאנו (היחיד אינו אומר בשחרית)');
      }
      if (i == 49) {
        notes.add(isTalUmatar ? 'אומרים "ברך עלינו (ותן טל ומטר)"' : 'אומרים "ברכנו (ותן ברכה)"');
      }
      if (i == 50 && isAseret) {
        notes.add('המלך המשפט!');
      }
      if (i == 54) {
        if (isRoshChodesh || isCholHaMoed) notes.add('מוסיפים "יעלה ויבוא"');
        if (isChanukah || isPurim) notes.add('מוסיפים "על הנסים"');
        if (isAseret) notes.add('עשי״ת: אומרים "וכתוב לחיים טובים"');
      }
      if (i == 55 && isAseret) {
        notes.add('עשי״ת: אומרים "בספר חיים" (ו"עושה השלום")');
      }
      playlist.add(_shacharitPage(i, skipInstruction: notes.isEmpty ? null : notes.join(' • ')));
    }

    // 3. אלהי נצור, תחנון, סליחות בתענית, אבינו מלכנו הארוך (בעשי"ת ותענית) וחצי קדיש
    if (sayTachanun) {
      playlist.add(_shacharitPage(56));
      if (isFastDay && !isTishaBeav && yti != JewishCalendar.FAST_OF_GEDALYAH) {
        // בתענית ציבור רגילה (י׳ טבת, תענית אסתר, י״ז תמוז): סליחות התענית ואבינו מלכנו הארוך
        playlist.add(_shacharitPage(
          57,
          skipInstruction: isMonThu
              ? 'שני וחמישי: ממשיכים ל"והוא רחום" בעמוד הבא'
              : 'ממשיכים לסליחות התענית ואבינו מלכנו (מדלגים על "והוא רחום")',
        ));
        if (isMonThu) {
          for (int i = 58; i <= 62; i++) {
            playlist.add(_shacharitPage(i));
          }
          playlist.add(_shacharitPage(
            63,
            skipInstruction: 'סליחות התענית ואבינו מלכנו הארוך מופיעים מיד בעמודים הבאים',
            fadeBottomFraction: 0.365,
          ));
        }
        playlist.addAll(generateFastDaySelichotPlaylist(jCal));
        playlist.add(_shacharitPage(
          63,
          sectionLabel: 'סיום תחנון וחצי קדיש',
          skipInstruction: 'ממשיכים מ"ואנחנו לא נדע" וחצי קדיש',
          fadeTopFraction: 0.42,
        ));
      } else {
        playlist.add(_shacharitPage(
          57,
          skipInstruction: isMonThu
              ? 'שני וחמישי: ממשיכים ל"והוא רחום" בעמוד הבא'
              : 'היום ממשיכים מיד ל"אבינו מלכנו / ואנחנו לא נדע" בעמוד הבא (מדלגים על והוא רחום)',
        ));
        if (isMonThu) {
          for (int i = 58; i <= 62; i++) {
            playlist.add(_shacharitPage(i));
          }
          playlist.add(_shacharitPage(
            63,
            fadeBottomFraction: isLongAM ? 0.365 : 1.0,
          ));
        } else if (!isLongAM) {
          playlist.add(_shacharitPage(
            63,
            skipInstruction: 'מתחילים מ"אבינו מלכנו אבינו אתה... ואנחנו לא נדע" וחצי קדיש',
            fadeTopFraction: 0.36,
          ));
        }
        if (isLongAM) {
          playlist.addAll(generateLongAvinuMalkeinuPages(isAseret: isAseret));
          playlist.add(_shacharitPage(
            63,
            sectionLabel: 'ואנחנו לא נדע וחצי קדיש',
            skipInstruction: 'ממשיכים מ"ואנחנו לא נדע" וחצי קדיש',
            fadeTopFraction: 0.45,
          ));
        }
      }
    } else {
      // אין תחנון
      playlist.add(_shacharitPage(
        56,
        skipInstruction: sayHallel
            ? 'אין תחנון היום: מסיימים "עושה שלום" ומדלגים ישר ל"סדר הלל"!'
            : (isLongAM
                ? 'אין תחנון היום: מסיימים "עושה שלום", אומרים "אבינו מלכנו" הארוך בעמודים הבאים וממשיכים לחצי קדיש'
                : 'אין תחנון היום: מסיימים "עושה שלום" ומדלגים לחצי קדיש'),
        fadeBottomFraction: 0.35,
      ));
      if (isLongAM) {
        playlist.addAll(generateLongAvinuMalkeinuPages(isAseret: isAseret));
      }
      if (!sayHallel) {
        playlist.add(_shacharitPage(
          63,
          sectionLabel: 'חצי קדיש',
          skipInstruction: 'מתחילים מ"חצי קדיש" בתחתית העמוד בלבד',
          fadeTopFraction: 0.760,
        ));
      }
    }

    // 4. הלל (ראש חודש / חנוכה / חול המועד פסח וסוכות) + קדיש תתקבל (בימי מוסף) או חצי קדיש (בחנוכה ללא מוסף)
    if (sayHallel) {
      final hallelLabel = sayHallelShalem ? 'הלל שלם' : 'חצי הלל (מדלגים לא לנו / אהבתי)';
      playlist.add(PrayerPage(
        pdfAssetPath: roshChodeshPdf,
        pageNumber: 1,
        sectionLabel: 'סדר $hallelLabel',
        skipInstruction: isSukkotChmOrHR
            ? 'בחול המועד סוכות מברכים על הלולב בראש העמוד לפני ההלל'
            : 'מתחילים מ"סדר הלל" (מדלגים על נטילת לולב)',
        fadeTopFraction: isSukkotChmOrHR ? 0.0 : 0.292,
      ));
      playlist.add(PrayerPage(
        pdfAssetPath: roshChodeshPdf,
        pageNumber: 2,
        sectionLabel: hallelLabel,
        skipInstruction: sayHallelShalem ? null : 'מדלגים על קטע "לא לנו" (מצאת ישראל מדלגים ל"ה׳ זכרנו יברך")',
      ));
      playlist.add(PrayerPage(
        pdfAssetPath: roshChodeshPdf,
        pageNumber: 3,
        sectionLabel: hallelLabel,
        skipInstruction: sayHallelShalem ? null : 'מדלגים על קטע "אהבתי" (מה אשיב -> הללו את ה׳)',
      ));
      playlist.add(PrayerPage(pdfAssetPath: roshChodeshPdf, pageNumber: 4, sectionLabel: hallelLabel));
      playlist.add(PrayerPage(
        pdfAssetPath: roshChodeshPdf,
        pageNumber: 5,
        sectionLabel: 'סיום ההלל',
        skipInstruction: 'סיום ההלל עד "מלך מהולל בתשבחות"',
        fadeBottomFraction: 0.605,
      ));
      if (hasMusaf) {
        playlist.add(_shacharitPage(
          69,
          sectionLabel: 'קדיש תתקבל (לאחר הלל)',
          skipInstruction: 'בימים שיש מוסף אומרים "קדיש תתקבל" בחלק התחתון לפני ספר תורה',
          fadeTopFraction: 0.708,
        ));
        playlist.add(_shacharitPage(
          70,
          sectionLabel: 'סיום קדיש תתקבל',
          skipInstruction: 'מסיימים קדיש תתקבל וממשיכים להוצאת ספר תורה',
          fadeBottomFraction: 0.340,
        ));
      } else {
        // חנוכה ללא מוסף: חצי קדיש בלבד אחרי הלל (קדיש תתקבל נאמר רק אחרי ובא לציון)
        playlist.add(_shacharitPage(
          63,
          sectionLabel: 'חצי קדיש (לאחר הלל)',
          skipInstruction: 'בחנוכה (שאין בו מוסף) אומרים חצי קדיש בלבד וממשיכים להוצאת ספר תורה',
          fadeTopFraction: 0.760,
        ));
      }
    }

    // 5. קריאת התורה (שני וחמישי / ראש חודש / חנוכה / פורים / חוה"מ / תעניות)
    if (hasTorahReading) {
      final keepAlErech = isMonThu && sayTachanun;
      playlist.add(_shacharitPage(
        64,
        skipInstruction: keepAlErech
            ? null
            : 'מדלגים על "אל ארך אפים" ומתחילים מ"ויהי בנסע הארון" באמצע העמוד',
        fadeTopFraction: keepAlErech ? 0.0 : 0.45,
      ));
      playlist.add(_shacharitPage(
        65,
        skipInstruction: isTishaBeav
            ? 'תשעה באב: קוראים ג׳ עולים מ"כי תוליד בנים" (דברים ד, כה–מ) והפטרת "אסוף אסיפם" מתוך חומש או סדר קינות'
            : null,
      ));

      if (isRoshChodesh && isChanukah) {
        final dayOfChanukah = jCal.getDayOfChanukah();
        playlist.add(const PrayerPage(
          pdfAssetPath: specialReadingsPdf,
          pageNumber: 1,
          sectionLabel: 'קריאת ראש חודש טבת (ג׳ עולים ראשונים)',
          skipInstruction: 'קוראים ג׳ עולים מ"בראשי חדשיכם" וממשיכים לרביעי של חנוכה בעמוד הבא',
          fadeBottomFraction: 0.615,
        ));
        playlist.add(PrayerPage(
          pdfAssetPath: specialReadingsPdf,
          pageNumber: 5,
          sectionLabel: 'קריאת חנוכה — יום $dayOfChanukah (רביעי — ר״ח טבת)',
        ));
      } else if (isRoshChodesh) {
        playlist.add(const PrayerPage(
          pdfAssetPath: specialReadingsPdf,
          pageNumber: 1,
          sectionLabel: 'קריאת התורה לראש חודש',
          skipInstruction: 'קריאת ראש חודש בלבד (חלק עליון)',
          fadeBottomFraction: 0.615,
        ));
      } else if (isChanukah) {
        final dayOfChanukah = jCal.getDayOfChanukah();
        if (dayOfChanukah == 1) {
          playlist.add(const PrayerPage(
            pdfAssetPath: specialReadingsPdf,
            pageNumber: 3,
            sectionLabel: 'קריאת חנוכה — יום א׳',
            skipInstruction: 'מתחילים מ"קריאה לימי חנוכה" בתחתית העמוד',
            fadeTopFraction: 0.568,
          ));
          playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 4, sectionLabel: 'נשיא יום א׳'));
        } else if (dayOfChanukah >= 2 && dayOfChanukah <= 4) {
          playlist.add(PrayerPage(
            pdfAssetPath: specialReadingsPdf,
            pageNumber: 4,
            sectionLabel: 'קריאת חנוכה — יום $dayOfChanukah',
          ));
        } else if (dayOfChanukah == 5) {
          playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 4, sectionLabel: 'קריאת חנוכה — יום ה׳'));
          playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 5, sectionLabel: 'סיום נשיא יום ה׳'));
        } else if (dayOfChanukah == 6 || dayOfChanukah == 7) {
          playlist.add(PrayerPage(
            pdfAssetPath: specialReadingsPdf,
            pageNumber: 5,
            sectionLabel: 'קריאת חנוכה — יום $dayOfChanukah',
          ));
        } else {
          playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 5, sectionLabel: 'קריאת זאת חנוכה — יום ח׳'));
          playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 6, sectionLabel: 'פרשת המנורה — זאת חנוכה'));
        }
      } else if (isPurim) {
        playlist.add(const PrayerPage(
          pdfAssetPath: specialReadingsPdf,
          pageNumber: 7,
          sectionLabel: 'קריאת פורים (ויבא עמלק)',
          skipInstruction: 'קריאת פורים בלבד (עד הכנת קריאת המגילה)',
          fadeBottomFraction: 0.732,
        ));
      } else if (isTishaBeav) {
        // ההפניה והקריאה תועדו על עמ' 65 לעיל (שכן פרשת "כי תוליד" והפטרת "אסוף אסיפם" אינן בקובץ ב׳ וה׳)
      } else if (isFastDay) {
        playlist.add(const PrayerPage(
          pdfAssetPath: specialReadingsPdf,
          pageNumber: 1,
          sectionLabel: 'קריאת תענית צבור — ויחל',
          skipInstruction: 'מתחילים מ"קריאה לתענית צבור" בתחתית העמוד',
          fadeTopFraction: 0.615,
        ));
        playlist.add(const PrayerPage(
          pdfAssetPath: specialReadingsPdf,
          pageNumber: 2,
          sectionLabel: 'סיום ויחל',
          skipInstruction: 'בשחרית קוראים ויחל בלבד (ללא הפטרה — ההפטרה היא במנחה)',
          fadeBottomFraction: 0.72,
        ));
      } else if (isCholHaMoed) {
        if (isSukkotChmOrHR) {
          playlist.add(PrayerPage(
            pdfAssetPath: specialReadingsPdf,
            pageNumber: 11,
            sectionLabel: 'קריאת חוה"מ סוכות',
            skipInstruction: isInIsrael
                ? 'בא״י קוראים את קורבנות היום בלבד (מתחילים מ"קריאה לחול המועד של סוכות")'
                : 'בחו״ל קוראים את קורבנות היום והיום הסמוך (ספיקא דיומא)',
            fadeTopFraction: 0.630,
          ));
          playlist.add(const PrayerPage(
            pdfAssetPath: specialReadingsPdf,
            pageNumber: 12,
            sectionLabel: 'קריאת חוה"מ סוכות (המשך)',
          ));
        } else {
          final day = jCal.getJewishDayOfMonth();
          final dow = jCal.getDayOfWeek();
          // בשנה שט"ו ניסן חל בחמישי: י"ז ניסן הוא שבת, ולכן י"ח (יום א') קוראים "קדש לי" וי"ט (יום ב') "אם כסף"
          final isShabbatOn17NissanYear =
              (day == 18 && dow == JewishDate.sunday) || (day == 19 && dow == JewishDate.monday);
          if (day == 16 && isInIsrael) {
            playlist.add(const PrayerPage(
              pdfAssetPath: specialReadingsPdf,
              pageNumber: 7,
              sectionLabel: 'חוה"מ פסח יום א׳ (בא"י) — שור או כשב',
              fadeTopFraction: 0.732,
            ));
            playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 8));
            playlist.add(const PrayerPage(
              pdfAssetPath: specialReadingsPdf,
              pageNumber: 24,
              sectionLabel: 'קריאת הרביעי — והקרבתם אשה (ללא הפטרה)',
              skipInstruction: 'העולה הרביעי קורא "והקרבתם אשה" (בחוה״מ אין אומרים מפטיר ואין הפטרה)',
            ));
          } else if (day == 17 || (day == 18 && isShabbatOn17NissanYear)) {
            playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 27, sectionLabel: 'חוה"מ פסח — קדש לי'));
          } else if (day == 18 || (day == 19 && isShabbatOn17NissanYear)) {
            playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 27, sectionLabel: 'חוה"מ פסח — אם כסף'));
            playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 28));
          } else if (day == 19) {
            playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 28, sectionLabel: 'חוה"מ פסח — פסל לך'));
            playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 29));
          } else {
            playlist.add(const PrayerPage(pdfAssetPath: specialReadingsPdf, pageNumber: 29, sectionLabel: 'חוה"מ פסח — במדבר סיני'));
          }
        }
      } else {
        // קריאה רגילה של שני וחמישי: פרשת השבוע הקרובה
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
    final includeCh20 = sayTachanun || forceChapter20;
    playlist.add(_shacharitPage(
      66,
      skipInstruction: includeCh20
          ? null
          : 'אין תחנון היום: מסיימים "אשרי", מדלגים על "למנצח" וממשיכים ל"ובא לציון"',
    ));
    playlist.add(_shacharitPage(
      67,
      skipInstruction: includeCh20
          ? null
          : 'מדלגים על 2 השורות העליונות (סוף למנצח) ומתחילים מ"ובא לציון גואל"',
    ));
    playlist.add(_shacharitPage(
      68,
      skipInstruction: isTishaBeav ? 'תשעה באב: מדלגים על הפסוק "ואני זאת בריתי אותם"' : null,
    ));

    if (hasMusaf) {
      // בראש חודש ובחול המועד: מסיימים "ובא לציון" בעמ' 69, אומרים "יהללו" (70), חצי קדיש (63), ואז מוסף!
      playlist.add(_shacharitPage(
        69,
        sectionLabel: 'סיום ובא לציון (לפני חצי קדיש למוסף)',
        skipInstruction: 'בימים שיש מוסף מדלגים על "קדיש תתקבל" כאן, אומרים "יהללו" וחצי קדיש למוסף',
        fadeBottomFraction: 0.708,
      ));
      playlist.add(_shacharitPage(
        70,
        sectionLabel: 'הכנסת ספר תורה — יהללו',
        skipInstruction: 'אומרים "יהללו" בהכנסת הס"ת, וממשיכים ל"חצי קדיש" שלפני מוסף',
        fadeTopFraction: 0.340,
        fadeBottomFraction: 0.505,
      ));
      playlist.add(_shacharitPage(
        63,
        sectionLabel: 'חצי קדיש לפני מוסף',
        skipInstruction: isRoshChodesh
            ? 'חצי קדיש בתחתית העמוד — וחולצים תפילין לפני מוסף'
            : 'חצי קדיש בתחתית העמוד לפני מוסף חול המועד',
        fadeTopFraction: 0.760,
      ));
    } else {
      playlist.add(_shacharitPage(
        69,
        skipInstruction: isTishaBeav
            ? 'תשעה באב: אומרים קדיש ללא "תתקבל", ואומרים קינות לפני שממשיכים לעלינו'
            : null,
      ));
      String? p70Note;
      if (isTishaBeav) {
        p70Note = 'הכנסת ספר תורה — יהללו (מדלגים על תפלה לדוד; ממשיכים לקינות ועלינו)';
      } else if (hasTorahReading && !sayTachanun) {
        p70Note = 'אומרים "יהללו" בהכנסת הס"ת, ומדלגים על "תפלה לדוד" (אין תחנון היום)';
      } else if (!hasTorahReading && !sayTachanun) {
        p70Note = 'היום אין הכנסת ס"ת ואין "תפלה לדוד" — ממשיכים מ"קדיש תתקבל" הישר ל"בית יעקב"';
      } else if (!hasTorahReading && sayTachanun) {
        p70Note = 'מדלגים על "יהללו" ואומרים "תפלה לדוד"';
      }
      playlist.add(_shacharitPage(
        70,
        skipInstruction: p70Note,
        fadeBottomFraction: sayTachanun ? 1.0 : 0.505,
      ));
    }

    // 7. מוסף (ראש חודש או חול המועד) — ובחוה"מ סוכות והוש"ר: הושענות נאמרות *אחרי* מוסף!
    if (isRoshChodesh) {
      playlist.add(const PrayerPage(
        pdfAssetPath: roshChodeshPdf,
        pageNumber: 5,
        sectionLabel: 'מוסף לראש חודש',
        skipInstruction: 'חולצים תפילין לפני מוסף ומתחילים מ"מוסף לראש חודש"',
        fadeTopFraction: 0.605,
      ));
      for (int p = 6; p <= 8; p++) {
        playlist.add(PrayerPage(pdfAssetPath: roshChodeshPdf, pageNumber: p, sectionLabel: 'מוסף לראש חודש'));
      }
      playlist.add(const PrayerPage(
        pdfAssetPath: roshChodeshPdf,
        pageNumber: 9,
        sectionLabel: 'סיום מוסף ראש חודש',
        skipInstruction: 'מסיימים מוסף (וקדיש תתקבל לפני שיר של יום) — ללא עירוב תבשילין',
        fadeBottomFraction: 0.612,
      ));
    } else if (isCholHaMoed) {
      playlist.add(const PrayerPage(
        pdfAssetPath: SiddurCatalog.musafCholHaMoedPdf,
        pageNumber: 1,
        sectionLabel: 'מוסף לחול המועד',
        skipInstruction: 'מדלגים על יזכור ומתחילים מ"אדני שפתי תפתח / תפילת מוסף"',
        fadeTopFraction: 0.805,
      ));
      for (int p = 2; p <= 4; p++) {
        playlist.add(PrayerPage(
          pdfAssetPath: SiddurCatalog.musafCholHaMoedPdf,
          pageNumber: p,
          sectionLabel: 'מוסף לחול המועד',
        ));
      }
      // דפי הקורבנות המדויקים בלבד לחוה"מ פסח מול חוה"מ סוכות
      if (isSukkotChmOrHR) {
        final tishreiDay = jCal.getJewishDayOfMonth();
        if (tishreiDay <= 19) {
          playlist.add(PrayerPage(
            pdfAssetPath: SiddurCatalog.musafCholHaMoedPdf,
            pageNumber: 6,
            sectionLabel: 'קורבנות מוסף לחוה"מ סוכות (יום ${tishreiDay - 15})',
          ));
        } else {
          playlist.add(PrayerPage(
            pdfAssetPath: SiddurCatalog.musafCholHaMoedPdf,
            pageNumber: 7,
            sectionLabel: isHoshanaRabbah ? 'קורבנות מוסף להושענא רבה' : 'קורבנות מוסף לחוה"מ סוכות',
            fadeBottomFraction: 0.65,
          ));
        }
      } else {
        playlist.add(const PrayerPage(
          pdfAssetPath: SiddurCatalog.musafCholHaMoedPdf,
          pageNumber: 5,
          sectionLabel: 'קורבנות מוסף לחול המועד פסח',
          skipInstruction: 'בחול המועד פסח אומרים "והקרבתם אשה..." בעמוד זה',
        ));
        playlist.add(const PrayerPage(
          pdfAssetPath: SiddurCatalog.musafCholHaMoedPdf,
          pageNumber: 6,
          sectionLabel: 'סיום הקורבנות (ומלכנו א"א)',
          fadeBottomFraction: 0.25,
        ));
      }
      for (int p = 8; p <= 10; p++) {
        playlist.add(PrayerPage(
          pdfAssetPath: SiddurCatalog.musafCholHaMoedPdf,
          pageNumber: p,
          sectionLabel: 'מוסף לחול המועד (המשך)',
        ));
      }

      // במנהג חב״ד הושענות נאמרות *אחרי* תפילת מוסף (ימי חוה״מ עמ׳ 1..3; הושענא רבה עמ׳ 1..10)!
      if (isSukkotChmOrHR) {
        final maxHoshPage = isHoshanaRabbah ? 10 : 3;
        playlist.add(PrayerPage(
          pdfAssetPath: SiddurCatalog.hoshanotPdf,
          pageNumber: 1,
          sectionLabel: isHoshanaRabbah ? 'סדר הושענא רבה (אחרי מוסף)' : 'סדר הושענות לחוה״מ סוכות (אחרי מוסף)',
          skipInstruction: 'לאחר מוסף מתחילים מ"סדר הושענות" בחצי התחתון',
          fadeTopFraction: 0.435,
        ));
        for (int p = 2; p <= maxHoshPage; p++) {
          playlist.add(PrayerPage(
            pdfAssetPath: SiddurCatalog.hoshanotPdf,
            pageNumber: p,
            sectionLabel: isHoshanaRabbah ? 'סדר הושענא רבה' : 'סדר הושענות',
          ));
        }
      }
    }

    if (isTishaBeav) {
      // בתשעה באב בשחרית: אין שיר של יום, אין כאלהינו, פטום הקטורת ותהילים בבוקר — מסיימים בעלינו וקינות
      playlist.add(_shacharitPage(79, sectionLabel: 'עלינו לשבח'));
      playlist.add(_shacharitPage(
        80,
        sectionLabel: 'סיום עלינו לשבח',
        skipInstruction: 'תשעה באב בשחרית: מדלגים על תפילין דר״ת ותהילים (נאמרים במנחה/אחרי חצות)',
        fadeBottomFraction: 0.35,
      ));
      return playlist;
    }

    // 8. בית יעקב + שיר של יום (מותאם ליום השבוע הספציפי)
    playlist.addAll(_getShirShelYomPages(now.weekday, isRoshChodesh: isRoshChodesh, sayTachanun: sayTachanun));

    // 9. ברכי נפשי (בראש חודש בלבד — מופיע אחרי שיר של יום)
    if (isRoshChodesh) {
      final alreadyOn74 = playlist.isNotEmpty &&
          playlist.last.pdfAssetPath == baseShacharitPdf &&
          playlist.last.pageNumber == 74;
      if (!alreadyOn74) {
        playlist.add(_shacharitPage(74, skipInstruction: 'בראש חודש: אומרים "ברכי נפשי" מהחצי התחתון'));
      }
      playlist.add(_shacharitPage(75));
      playlist.add(_shacharitPage(
        76,
        skipInstruction: isLeDavidPeriod(jCal)
            ? 'סיום "ברכי נפשי", ולאחריו "לדוד ה\' אורי וישעי" ואין כאלהינו'
            : 'סיום "ברכי נפשי", מדלגים ל"קוה אל ה\'" ו"אין כאלהינו"',
      ));
    }

    // 10. לדוד ה' אורי (אלול עד הוש"ר), קווה אל ה', אין כאלהינו, פטום הקטורת, עלינו, שש זכירות ותפלת הדרך (76..81)
    final leDavid = isLeDavidPeriod(jCal);
    if (!isRoshChodesh) {
      playlist.add(_shacharitPage(
        76,
        skipInstruction: leDavid
            ? 'אומרים "לדוד ה\' אורי וישעי" (אלול–הוש"ר), קוה ואין כאלהינו'
            : 'מדלגים על "ברכי נפשי" ו"לדוד ה\' אורי", מתחילים מ"קוה אל ה\'" ו"אין כאלהינו"',
        fadeTopFraction: leDavid ? 0.14 : 0.56,
      ));
    }

    for (int i = 77; i <= 81; i++) {
      playlist.add(_shacharitPage(
        i,
        skipInstruction: (i == 80 && !isCholHaMoed)
            ? 'לאחר "אל תירא" יש פרשיות התפילין (לתפילין דר"ת) ושש זכירות'
            : null,
      ));
    }

    // 11. אמירת תהילים בסיום שחרית לפי סדר המשתמש (ברירת מחדל: פרק הרבי -> תהילים יומי -> אלול-תשרי -> פרקים אישיים)
    try {
      final order = tehillimOrderOverride ?? PersonalChaptersManager.shacharitTehillimOrder;

      void appendTehillimPage(int p, String label) {
        // מונע כפילות רק של אותו עמוד בדיוק ברצף מיידי (כגון קאפיטל שמשתרע על עמ' אחד),
        // אך מאפשר לכל חלק להופיע במקומו המלא בסדר שנבחר!
        if (playlist.isNotEmpty &&
            playlist.last.pdfAssetPath == tehillimPdf &&
            playlist.last.pageNumber == p &&
            playlist.last.sectionLabel == label) {
          return;
        }
        playlist.add(PrayerPage(
          pdfAssetPath: tehillimPdf,
          pageNumber: p,
          sectionLabel: label,
        ));
      }

      for (final block in order) {
        switch (block) {
          case TehillimOrderBlock.rebbe:
            if (allowPersonal) {
              for (final e in PersonalChaptersManager.getRebbeChapterEntries(now, jCal)) {
                final hebCh = tehillimChaptersMap[e.chapter]?.hebrewNumber ?? '${e.chapter}';
                appendTehillimPage(e.page, 'פרק הרבי שליט״א מה״מ (פרק $hebCh)');
              }
            }
            break;

          case TehillimOrderBlock.daily:
            final dayOfMonth = jCal.getJewishDayOfMonth();
            final dayHeb = ChabadDates.formatDayOfMonthHeb(dayOfMonth);
            if (tehillimMap.containsKey(dayOfMonth)) {
              for (final p in tehillimMap[dayOfMonth]!) {
                appendTehillimPage(p, 'תהילים יומי — יום $dayHeb');
              }
            }
            if (jCal.getDaysInJewishMonth() == 29 && dayOfMonth == 29) {
              if (tehillimMap.containsKey(30)) {
                for (final p in tehillimMap[30]!) {
                  appendTehillimPage(p, 'תהילים יומי — השלמת יום ל׳ בחודש חסר');
                }
              }
            }
            break;

          case TehillimOrderBlock.elulTishrei:
            if (allowElul && isElulTishreiPeriod(jCal)) {
              for (final ch in getElulTishreiChapters(jCal)) {
                final info = tehillimChaptersMap[ch];
                if (info != null) {
                  for (final p in info.pages) {
                    appendTehillimPage(p, 'תהילים אלול–תשרי — פרק ${info.hebrewNumber}');
                  }
                }
              }
            }
            break;

          case TehillimOrderBlock.personal:
            if (allowPersonal) {
              for (final e in PersonalChaptersManager.getNonRebbePersonalEntries(now, jCal)) {
                final hebCh = tehillimChaptersMap[e.chapter]?.hebrewNumber ?? '${e.chapter}';
                appendTehillimPage(e.page, 'תהילים אישי — ${e.name} (פרק $hebCh)');
              }
            }
            break;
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
              : 'אין תחנון: מדלגים על סוף תפלה לדוד ("למען אמתך") ומתחילים מ"בית יעקב" ושיר של יום ראשון',
        ));
        break;
      case DateTime.monday:
        pages.add(_shacharitPage(
          71,
          skipInstruction: sayTachanun
              ? 'אומרים "בית יעקב" (ושיר המעלות לולי ה\'), ומדלגים לשיר של יום שני בעמוד הבא'
              : 'אין תחנון: מדלגים על סוף תפלה לדוד, אומרים "בית יעקב" ומדלגים לשיר של יום שני בעמוד הבא',
        ));
        pages.add(_shacharitPage(
          72,
          skipInstruction: 'שיר של יום שני נמצא בחצי העליון ("שיר מזמור לבני קרח")',
        ));
        break;
      case DateTime.tuesday:
        pages.add(_shacharitPage(
          71,
          skipInstruction: sayTachanun
              ? 'אומרים "בית יעקב", ומדלגים לשיר של יום שלישי בעמוד הבא'
              : 'אין תחנון: מדלגים על סוף תפלה לדוד, אומרים "בית יעקב" ומדלגים לשיר של יום שלישי בעמוד הבא',
        ));
        pages.add(_shacharitPage(
          72,
          skipInstruction: 'שיר של יום שלישי נמצא בחצי התחתון ("מזמור לאסף אלקים נצב")',
        ));
        break;
      case DateTime.wednesday:
        pages.add(_shacharitPage(
          71,
          skipInstruction: sayTachanun
              ? 'אומרים "בית יעקב", ומדלגים לשיר של יום רביעי בעמוד 73'
              : 'אין תחנון: מדלגים על סוף תפלה לדוד, אומרים "בית יעקב" ומדלגים לשיר של יום רביעי בעמוד 73',
        ));
        pages.add(_shacharitPage(
          73,
          skipInstruction: 'שיר של יום רביעי נמצא בחצי העליון ("אל נקמות ה\'")',
        ));
        break;
      case DateTime.thursday:
        pages.add(_shacharitPage(
          71,
          skipInstruction: sayTachanun
              ? 'אומרים "בית יעקב", ומדלגים לשיר של יום חמישי בעמוד 73'
              : 'אין תחנון: מדלגים על סוף תפלה לדוד, אומרים "בית יעקב" ומדלגים לשיר של יום חמישי בעמוד 73',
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
          skipInstruction: sayTachanun
              ? 'אומרים "בית יעקב", ומדלגים לשיר של יום ששי בעמוד 74'
              : 'אין תחנון: מדלגים על סוף תפלה לדוד, אומרים "בית יעקב" ומדלגים לשיר של יום ששי בעמוד 74',
        ));
        pages.add(_shacharitPage(
          74,
          skipInstruction: isRoshChodesh
              ? 'שיר של יום ששי ("ה\' מלך") ולאחריו מיד "ברכי נפשי"'
              : 'שיר של יום ששי נמצא במרכז העמוד ("ה\' מלך גאות לבש")',
        ));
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
