/// אינדקס מאומת ומפורט של כל דפי הסידור והקבצים המודולריים.
/// כל רשומה מתארת במדויק מה מופיע בכל עמוד PDF כדי למנוע פספוסים או דילוגים שגויים.
class SiddurPageDoc {
  final String pdfAssetPath;
  final int pageNumber;
  final String title;
  final String details;

  const SiddurPageDoc({
    required this.pdfAssetPath,
    required this.pageNumber,
    required this.title,
    required this.details,
  });
}

enum SiddurCategory {
  daily('תפילות היום', 'שחרית, מנחה, ערבית, ק"ש וברכת המזון'),
  studyAndTools('תהילים, תניא וכלים', 'לימוד יומי, זמני הלכה ומצפן'),
  holidaysAndFast('ראש חודש ומועדים בחול', 'הלל, מוסף, חנוכה, פורים, ספירת העומר, חוה"מ ותעניות'),
  occasionsAndBlessings('ברכות ואירועים', 'קידוש לבנה, ברכות הנהנין, שבע ברכות ויארצייט');

  final String title;
  final String subtitle;

  const SiddurCategory(this.title, this.subtitle);
}

enum SiddurActionType {
  shacharit,
  mincha,
  arvit,
  birchotHashachar,
  kriatShemaMita,
  birkatHamazon,
  meeinShalosh,
  tehillim,
  tanya,
  zmanim,
  compass,
  kiddushLevana,
  chanukahCandles,
  megillahBlessings,
  sefiratHaOmer,
  roshChodeshHallelMusaf,
  musafCholHaMoed,
  hoshanot,
  fastDaySelichot,
  eruvTavshilin,
  shevaBrachot,
  birchotHaNehenin,
  netilatYadayim,
  yahrzeitAshkava,
  kelMaleh,
  haggadah,
  tefilatHaDerech,
  shnaimMikraOrTorah,
}

class SiddurIndexEntry {
  final String id;
  final String title;
  final String subtitle;
  final String searchKeywords;
  final SiddurCategory category;
  final SiddurActionType action;
  final String? pdfFileName;
  final int? startPage;

  const SiddurIndexEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.searchKeywords,
    required this.category,
    required this.action,
    this.pdfFileName,
    this.startPage,
  });
}

class SiddurCatalog {
  static const String baseShacharitPdf = 'assets/pdfs/02_shacharit_chol.pdf';
  static const String minchaPdf = 'assets/pdfs/03_mincha_chol.pdf';
  static const String arvitPdf = 'assets/pdfs/04_arvit_chol.pdf';
  static const String kriatShemaMitaPdf = 'assets/pdfs/05_kriat_shema_mita.pdf';
  static const String birkatAmazonPdf = 'assets/pdfs/birkat_amazon.pdf';
  static const String roshChodeshPdf = 'assets/pdfs/rosh_chodesh.pdf';
  static const String torahReadingsPdf = 'assets/pdfs/torah_readings.pdf';
  static const String specialReadingsPdf = 'assets/pdfs/special_readings.pdf';
  static const String taanitSelichotPdf = 'assets/pdfs/taanit_selichot.pdf';
  static const String tehillimPdf = 'assets/pdfs/tehillim.pdf';
  static const String tanyaPdf = 'assets/pdfs/tanya.pdf';
  static const String kiddushLevanaPdf = 'assets/pdfs/kiddush_levana.pdf';
  static const String shevaBrachotPdf = 'assets/pdfs/sheva_brachot.pdf';
  static const String yahrzeitAshkavaPdf = 'assets/pdfs/yahrzeit_ashkava.pdf';
  static const String chanukahPurimOmerPdf = 'assets/pdfs/chanukah_purim_omer.pdf';
  static const String musafCholHaMoedPdf = 'assets/pdfs/musaf_chol_hamoed.pdf';
  static const String hoshanotPdf = 'assets/pdfs/hoshanot.pdf';
  static const String birchotHaNeheninPdf = 'assets/pdfs/birchot_hanehenin.pdf';
  static const String haggadahPdf = 'assets/pdfs/haggadah.pdf';

  /// מספרי עמודים מאומתים לכל קבצי ה-PDF המודולריים
  static const Map<String, int> pdfPageCounts = {
    '02_shacharit_chol.pdf': 81,
    '03_mincha_chol.pdf': 11,
    '04_arvit_chol.pdf': 13,
    '05_kriat_shema_mita.pdf': 7,
    'birchot_hanehenin.pdf': 34,
    'birkat_amazon.pdf': 8,
    'chanukah_purim_omer.pdf': 7,
    'haggadah.pdf': 24,
    'hoshanot.pdf': 10,
    'kiddush_levana.pdf': 3,
    'musaf_chol_hamoed.pdf': 10,
    'rosh_chodesh.pdf': 9,
    'sheva_brachot.pdf': 1,
    'special_readings.pdf': 35,
    'taanit_selichot.pdf': 12,
    'tanya.pdf': 364,
    'tehillim.pdf': 173,
    'torah_readings.pdf': 24,
    'yahrzeit_ashkava.pdf': 6,
  };

  static int pageCountFor(String pathOrFile) {
    final clean = pathOrFile.contains('/') ? pathOrFile.split('/').last : pathOrFile;
    return pdfPageCounts[clean] ?? 1;
  }

  /// מיפוי מפורש של כל עמודי שחרית לחול (1..81)
  static final Map<int, SiddurPageDoc> shacharitPages = {
    for (int p = 1; p <= 5; p++)
      p: SiddurPageDoc(
        pdfAssetPath: baseShacharitPdf,
        pageNumber: p,
        title: 'ברכות השחר',
        details: 'מודה אני, נטילת ידים, אשר יצר, אלהי נשמה, ברכות השחר וברכות התורה',
      ),
    6: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 6,
      title: 'ציצית וטלית גדול',
      details: 'הלכות ציצית וסדר לבישת טלית גדול',
    ),
    7: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 7,
      title: 'הנחת תפילין ותפלת השחר',
      details: 'ברכות הנחת תפילין, מה טובו ואדון עולם',
    ),
    8: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 8,
      title: 'אדון עולם והעקדה',
      details: 'סיום אדון עולם ופתיחת פרשת העקדה',
    ),
    for (int p = 9; p <= 12; p++)
      p: SiddurPageDoc(
        pdfAssetPath: baseShacharitPdf,
        pageNumber: p,
        title: 'פרשת העקדה וקריאת שמע דרבי יהודה הנשיא',
        details: 'זכור לנו אהבת הקדמונים, שמע ישראל, אתה הוא',
      ),
    for (int p = 13; p <= 17; p++)
      p: SiddurPageDoc(
        pdfAssetPath: baseShacharitPdf,
        pageNumber: p,
        title: 'סדר הקורבנות',
        details: 'כיור, תמיד, קטורת, אביי הוה מסדר ואנא בכח',
      ),
    for (int p = 18; p <= 21; p++)
      p: SiddurPageDoc(
        pdfAssetPath: baseShacharitPdf,
        pageNumber: p,
        title: 'איזהו מקומן ורבי ישמעאל',
        details: 'ברייתא דרבי ישמעאל וקדיש דרבנן',
      ),
    for (int p = 22; p <= 24; p++)
      p: SiddurPageDoc(
        pdfAssetPath: baseShacharitPdf,
        pageNumber: p,
        title: 'הודו לה\' ומזמור שיר חנוכת הבית',
        details: 'פתיחת פסוקי דזמרה בנוסח האר"י',
      ),
    for (int p = 25; p <= 36; p++)
      p: SiddurPageDoc(
        pdfAssetPath: baseShacharitPdf,
        pageNumber: p,
        title: 'פסוקי דזמרה ושירת הים',
        details: 'ברוך שאמר, מזמור לתודה, אשרי, הללויה, ויברך דוד, אז ישיר וישתבח',
      ),
    for (int p = 37; p <= 44; p++)
      p: SiddurPageDoc(
        pdfAssetPath: baseShacharitPdf,
        pageNumber: p,
        title: 'ברכו, ברכות קריאת שמע ושמע ישראל',
        details: 'יוצר אור, אהבת עולם, שמע ואמת ויציב',
      ),
    for (int p = 45; p <= 55; p++)
      p: SiddurPageDoc(
        pdfAssetPath: baseShacharitPdf,
        pageNumber: p,
        title: 'שמונה עשרה לשחרית',
        details: 'עמידה כולל משיב הרוח/טל, יעלה ויבוא, על הנסים ועננו',
      ),
    56: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 56,
      title: 'אלהי נצור ותחילת תחנון',
      details: 'סיום עמידה (אלהי נצור, עושה שלום) ופתיחת וידוי תחנון (אשמנו)',
    ),
    57: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 57,
      title: 'תחנון — י"ג מדות ונפילת אפים',
      details: 'סרנו, ויעבור, רחום וחנון ולדוד אליך ה\' נפשי אשא',
    ),
    for (int p = 58; p <= 62; p++)
      p: SiddurPageDoc(
        pdfAssetPath: baseShacharitPdf,
        pageNumber: p,
        title: 'והוא רחום (לשני וחמישי בלבד)',
        details: 'נאמר אך ורק בימי שני וחמישי כשאומרים תחנון',
      ),
    63: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 63,
      title: 'סיום תחנון וחצי קדיש',
      details: 'ראש העמוד: סוף והוא רחום (לב\' וה\'); אמצע: אבינו מלכנו ואנחנו לא נדע; תחתית: חצי קדיש',
    ),
    64: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 64,
      title: 'אל ארך אפים והוצאת ספר תורה',
      details: 'ראש העמוד: אל ארך אפים (לב\' וה\' בתחנון); אמצע: ויהי בנסע הארון, בריך שמיה וגדלו',
    ),
    65: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 65,
      title: 'ברכות התורה והגומל',
      details: 'אב הרחמים, ברכו, ברכות התורה, ברכת הגומל וזאת התורה',
    ),
    66: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 66,
      title: 'אשרי ולמנצח (פרק כ\')',
      details: 'אשרי יושבי ביתך ופרק כ\' למנצח (מדלגים כשאין תחנון)',
    ),
    67: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 67,
      title: 'סוף למנצח ותחילת ובא לציון',
      details: '2 שורות עליונות: סוף פרק כ\'; המשך העמוד: ובא לציון גואל',
    ),
    68: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 68,
      title: 'ובא לציון (המשך)',
      details: 'מאחר בית שכינתה עד ונהיה ונראה',
    ),
    69: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 69,
      title: 'סיום ובא לציון וקדיש תתקבל',
      details: 'סוף ובא לציון ותחילת קדיש תתקבל',
    ),
    70: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 70,
      title: 'קדיש תתקבל, יהללו ותפלה לדוד',
      details: 'סוף קדיש תתקבל, יהללו (בהכנסת ס"ת), ותפלה לדוד (כשיש תחנון)',
    ),
    71: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 71,
      title: 'בית יעקב ושיר של יום ראשון',
      details: 'סוף תפלה לדוד, בית יעקב, לולי ה\', שיר של יום א\' והושיענו',
    ),
    72: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 72,
      title: 'שיר של יום שני ושלישי',
      details: 'קדיש יתום, שיר של יום ב\' (גדול ה\') ושיר של יום ג\' (אלקים נצב)',
    ),
    73: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 73,
      title: 'שיר של יום רביעי וחמישי',
      details: 'שיר של יום ד\' (אל נקמות) ותחילת יום ה\' (הרנינו)',
    ),
    74: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 74,
      title: 'שיר של יום ששי וברכי נפשי',
      details: 'סוף יום ה\', יום ו\' (ה\' מלך גאות לבש), ותחילת ברכי נפשי (בראש חודש)',
    ),
    75: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 75,
      title: 'ברכי נפשי לראש חודש (המשך)',
      details: 'המשך מזמור ק"ד ברכי נפשי',
    ),
    76: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 76,
      title: 'לדוד ה\' אורי ואין כאלהינו',
      details: 'סוף ברכי נפשי, לדוד ה\' אורי (אלול–הוש"ר), קוה אל ה\' ופתיחת אין כאלהינו',
    ),
    77: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 77,
      title: 'אין כאלהינו ופטום הקטורת',
      details: 'אין כאלהינו ופטום הקטורת',
    ),
    78: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 78,
      title: 'סיום קטורת וקדיש דרבנן',
      details: 'אמר רבי אלעזר וקדיש דרבנן',
    ),
    79: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 79,
      title: 'עלינו לשבח',
      details: 'עלינו לשבח ועל כן נקוה',
    ),
    80: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 80,
      title: 'אל תירא ופרשת התפילין',
      details: 'סוף עלינו, קדיש יתום, אל תירא ופרשת קדש לי',
    ),
    81: const SiddurPageDoc(
      pdfAssetPath: baseShacharitPdf,
      pageNumber: 81,
      title: 'שש זכירות ותפלת הדרך',
      details: 'סיום פרשת והיה כי יביאך, שש זכירות ותפלת הדרך',
    ),
  };

  /// אינדקס מאורגן עבור "מפתח הסידור המלא"
  static const List<SiddurIndexEntry> indexEntries = [
    // --- תפילות היום ---
    SiddurIndexEntry(
      id: 'birchot_hashachar',
      title: 'ברכות השחר',
      subtitle: 'מודה אני, נטילת ידים, אשר יצר וברכות התורה',
      searchKeywords: 'בוקר מודה אני אשר יצר נטילת ידים',
      category: SiddurCategory.daily,
      action: SiddurActionType.birchotHashachar,
    ),
    SiddurIndexEntry(
      id: 'shacharit',
      title: 'שחרית לחול',
      subtitle: 'מותאם אוטומטית ללוח היום (ר"ח, חנוכה, חוה"מ, תחנון, קה"ת, שיר של יום)',
      searchKeywords: 'שחרית תפילה הבוקר עמידה תחנון שיר של יום קריאת התורה',
      category: SiddurCategory.daily,
      action: SiddurActionType.shacharit,
    ),
    SiddurIndexEntry(
      id: 'mincha',
      title: 'מנחה לחול',
      subtitle: 'קורבנות, אשרי, עמידה, תחנון/ויחל/לדוד ועלינו לפי לוח היום',
      searchKeywords: 'מנחה צהרים אשרי עמידה תענית ויחל',
      category: SiddurCategory.daily,
      action: SiddurActionType.mincha,
    ),
    SiddurIndexEntry(
      id: 'arvit',
      title: 'ערבית לחול (ומוצאי שבת)',
      subtitle: 'שמע, עמידה, ויהי נועם במוצ"ש ועלינו',
      searchKeywords: 'ערבית מעריב לילה ערב מוצאי שבת ויהי נועם',
      category: SiddurCategory.daily,
      action: SiddurActionType.arvit,
    ),
    SiddurIndexEntry(
      id: 'kriat_shema_mita',
      title: 'קריאת שמע על המיטה',
      subtitle: 'רבון של עולם, השכיבנו, פסוקים וברכת המפיל',
      searchKeywords: 'לילה שינה המפיל קריאת שמע',
      category: SiddurCategory.daily,
      action: SiddurActionType.kriatShemaMita,
    ),
    SiddurIndexEntry(
      id: 'birkat_amazon',
      title: 'ברכת המזון',
      subtitle: 'שיר המעלות, זימון, ברכת המזון (יעלה ויבוא / על הנסים)',
      searchKeywords: 'ברכת המזון אוכל סעודה לחם המוציא זימון',
      category: SiddurCategory.daily,
      action: SiddurActionType.birkatHamazon,
    ),
    SiddurIndexEntry(
      id: 'meein_shalosh',
      title: 'ברכה אחרונה (מעין שלוש ובורא נפשות)',
      subtitle: 'על המחיה, על הגפן, על העץ ובורא נפשות רבות',
      searchKeywords: 'מעין שלוש על המחיה בורא נפשות ברכה אחרונה מזונות',
      category: SiddurCategory.daily,
      action: SiddurActionType.meeinShalosh,
    ),

    // --- תהילים, תניא וכלים ---
    SiddurIndexEntry(
      id: 'tehillim',
      title: 'ספר תהילים',
      subtitle: 'יומי, שבועי, לפי פרק (א–קנ), אלול-תשרי ופרקים אישיים',
      searchKeywords: 'תהילים קאפיטל תהלים פרק אישי רבי אלול',
      category: SiddurCategory.studyAndTools,
      action: SiddurActionType.tehillim,
    ),
    SiddurIndexEntry(
      id: 'tanya',
      title: 'תניא היומי (מורה שיעור)',
      subtitle: 'ספר התניא המלא עם קפיצה אוטומטית לשיעור היום מ-י"ט כסלו',
      searchKeywords: 'תניא חתת שיעור יומי לקוטי אמרים מורה שיעור אדמור הזקן',
      category: SiddurCategory.studyAndTools,
      action: SiddurActionType.tanya,
    ),
    SiddurIndexEntry(
      id: 'zmanim',
      title: 'זמני היום (שיטת אדמו"ר הזקן)',
      subtitle: 'עלות, נץ, ק"ש, חצות, מנחה, שקיעה, צאת הכוכבים וזמני שבת',
      searchKeywords: 'זמני היום הלכה זמנים שחרית קריאת שמע שקיעה צאת שבת נרות',
      category: SiddurCategory.studyAndTools,
      action: SiddurActionType.zmanim,
    ),
    SiddurIndexEntry(
      id: 'compass',
      title: 'מצפן תפילה (ירושלים ו-770)',
      subtitle: 'מציאת כיוון התפילה המדויק ומרחק לירושלים ולבית משיח',
      searchKeywords: 'מצפן כיוון מזרח ירושלים 770',
      category: SiddurCategory.studyAndTools,
      action: SiddurActionType.compass,
    ),

    // --- ראש חודש ומועדים בחול ---
    SiddurIndexEntry(
      id: 'rosh_chodesh',
      title: 'הלל ומוסף לראש חודש',
      subtitle: 'סדר הלל (עם דילוגים) ותפילת מוסף לראש חודש',
      searchKeywords: 'ראש חודש הלל מוסף יעלה ויבוא ברכי נפשי',
      category: SiddurCategory.holidaysAndFast,
      action: SiddurActionType.roshChodeshHallelMusaf,
      pdfFileName: 'rosh_chodesh.pdf',
      startPage: 1,
    ),
    SiddurIndexEntry(
      id: 'chanukah_candles',
      title: 'דיני והדלקת נרות חנוכה',
      subtitle: 'הלכות, ברכות ההדלקה והנרות הללו',
      searchKeywords: 'חנוכה נרות הדלקה על הנסים מעוז צור',
      category: SiddurCategory.holidaysAndFast,
      action: SiddurActionType.chanukahCandles,
      pdfFileName: 'chanukah_purim_omer.pdf',
      startPage: 1,
    ),
    SiddurIndexEntry(
      id: 'megillah',
      title: 'דיני וברכות מגילת אסתר (פורים)',
      subtitle: 'ברכות לפני ואחרי קריאת המגילה',
      searchKeywords: 'פורים מגילה אסתר ברכות',
      category: SiddurCategory.holidaysAndFast,
      action: SiddurActionType.megillahBlessings,
      pdfFileName: 'chanukah_purim_omer.pdf',
      startPage: 2,
    ),
    SiddurIndexEntry(
      id: 'sefirat_haomer',
      title: 'סדר ספירת העומר',
      subtitle: 'כוונת הספירה, נוסח הברכה וכל 49 ימי הספירה',
      searchKeywords: 'ספירת העומר ספירה עומר פסח שבועות',
      category: SiddurCategory.holidaysAndFast,
      action: SiddurActionType.sefiratHaOmer,
      pdfFileName: 'chanukah_purim_omer.pdf',
      startPage: 3,
    ),
    SiddurIndexEntry(
      id: 'musaf_chol_hamoed',
      title: 'מוסף לחול המועד (פסח וסוכות)',
      subtitle: 'תפילת מוסף לשלש רגלים (כולל קריאת הקורבנות לכל יום)',
      searchKeywords: 'חול המועד מוסף פסח סוכות רגלים',
      category: SiddurCategory.holidaysAndFast,
      action: SiddurActionType.musafCholHaMoed,
      pdfFileName: 'musaf_chol_hamoed.pdf',
      startPage: 1,
    ),
    SiddurIndexEntry(
      id: 'hoshanot',
      title: 'סדר הושענות והושענא רבה',
      subtitle: 'נטילת לולב, הושענות לימי חול המועד וסדר הושענא רבה',
      searchKeywords: 'הושענות לולב סוכות הושענא רבה חול המועד',
      category: SiddurCategory.holidaysAndFast,
      action: SiddurActionType.hoshanot,
      pdfFileName: 'hoshanot.pdf',
      startPage: 1,
    ),
    SiddurIndexEntry(
      id: 'haggadah',
      title: 'הגדה של פסח (ללימוד והכנה)',
      subtitle: 'נוסח ההגדה השלם ע"פ נוסח האר"י וסידור אדה"ז',
      searchKeywords: 'הגדה פסח ליל הסדר',
      category: SiddurCategory.holidaysAndFast,
      action: SiddurActionType.haggadah,
      pdfFileName: 'haggadah.pdf',
      startPage: 1,
    ),
    SiddurIndexEntry(
      id: 'torah_reading_weekly',
      title: 'קריאת התורה לשני וחמישי',
      subtitle: 'פרשת השבוע לפי לוח השנה (עברית/חו"ל)',
      searchKeywords: 'פרשה קריאת התורה שני חמישי ספר תורה',
      category: SiddurCategory.holidaysAndFast,
      action: SiddurActionType.shnaimMikraOrTorah,
      pdfFileName: 'torah_readings.pdf',
    ),
    SiddurIndexEntry(
      id: 'fast_day_selichot',
      title: 'אבינו מלכנו וסליחות לתעניות',
      subtitle: 'אבינו מלכנו הארוך (עשי"ת ותענית) וסליחות י׳ בטבת, תענית אסתר וי״ז בתמוז',
      searchKeywords: 'סליחות תענית צום עשרה בטבת תענית אסתר יז בתמוז אבינו מלכנו עשי"ת',
      category: SiddurCategory.holidaysAndFast,
      action: SiddurActionType.fastDaySelichot,
      pdfFileName: 'taanit_selichot.pdf',
      startPage: 1,
    ),
    SiddurIndexEntry(
      id: 'eruv_tavshilin',
      title: 'סדר עירוב תבשילין',
      subtitle: 'כשחל יום טוב בערב שבת (רביעי-שישי / חמישי-שישי)',
      searchKeywords: 'עירוב תבשילין עירוב ערב חג שבת',
      category: SiddurCategory.holidaysAndFast,
      action: SiddurActionType.eruvTavshilin,
      pdfFileName: 'rosh_chodesh.pdf',
      startPage: 9,
    ),

    // --- ברכות ואירועים ---
    SiddurIndexEntry(
      id: 'kiddush_levana',
      title: 'סדר קידוש לבנה',
      subtitle: 'ברכת הלבנה ופסוקי השמירה הנאמרים במוצאי שבת או בחול',
      searchKeywords: 'קידוש לבנה ירח חודש',
      category: SiddurCategory.occasionsAndBlessings,
      action: SiddurActionType.kiddushLevana,
      pdfFileName: 'kiddush_levana.pdf',
      startPage: 1,
    ),
    SiddurIndexEntry(
      id: 'sheva_brachot',
      title: 'ברכת אירוסין ונשואין (שבע ברכות)',
      subtitle: 'חופה, קידושין ושבע ברכות לסעודת חתן וכלה',
      searchKeywords: 'חתונה שבע ברכות חופה אירוסין נישואין כלה חתן',
      category: SiddurCategory.occasionsAndBlessings,
      action: SiddurActionType.shevaBrachot,
      pdfFileName: 'sheva_brachot.pdf',
      startPage: 1,
    ),
    SiddurIndexEntry(
      id: 'tefilat_haderech',
      title: 'תפילת הדרך',
      subtitle: 'תפילת הדרך ושש זכירות (לנוסעים בדרך)',
      searchKeywords: 'תפילת הדרך נסיעה דרך רכב טיסה',
      category: SiddurCategory.occasionsAndBlessings,
      action: SiddurActionType.tefilatHaDerech,
      pdfFileName: '02_shacharit_chol.pdf',
      startPage: 81,
    ),
    SiddurIndexEntry(
      id: 'netilat_yadayim',
      title: 'סדר נטילת ידיים לסעודה',
      subtitle: 'דיני נטילה, הלכות בציעת הפת וברכת המוציא',
      searchKeywords: 'נטילת ידים סעודה לחם המוציא ברכות',
      category: SiddurCategory.occasionsAndBlessings,
      action: SiddurActionType.netilatYadayim,
      pdfFileName: 'birchot_hanehenin.pdf',
      startPage: 3,
    ),
    SiddurIndexEntry(
      id: 'birchot_hanehenin',
      title: 'סדר ברכת הנהנין (מפתח ודינים)',
      subtitle: 'נוסח אדה"ז המלא על מאכל, משקה, ריח וראייה',
      searchKeywords: 'ברכת הנהנין ברכות שהכל מזונות בורא פרי העץ האדמה ריח',
      category: SiddurCategory.occasionsAndBlessings,
      action: SiddurActionType.birchotHaNehenin,
      pdfFileName: 'birchot_hanehenin.pdf',
      startPage: 1,
    ),
    SiddurIndexEntry(
      id: 'yahrzeit_ashkava',
      title: 'סדר לימוד לאבל ויארצייט',
      subtitle: 'הוראות, משניות, תנא דבי אליהו וקדיש דרבנן',
      searchKeywords: 'יארצייט אזכרה אבל עילוי נשמה משניות קדיש',
      category: SiddurCategory.occasionsAndBlessings,
      action: SiddurActionType.yahrzeitAshkava,
      pdfFileName: 'yahrzeit_ashkava.pdf',
      startPage: 1,
    ),
    SiddurIndexEntry(
      id: 'kel_maleh',
      title: 'אל מלא רחמים (אשכבה)',
      subtitle: 'נוסח תפילת אל מלא רחמים לעילוי נשמה',
      searchKeywords: 'אל מלא רחמים אשכבה קבר בית עלמין נשמה',
      category: SiddurCategory.occasionsAndBlessings,
      action: SiddurActionType.kelMaleh,
      pdfFileName: 'yahrzeit_ashkava.pdf',
      startPage: 6,
    ),
  ];
}
