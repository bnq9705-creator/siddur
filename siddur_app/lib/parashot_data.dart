import 'package:kosher_dart/kosher_dart.dart';

class ParashaData {
  final String hebrewName;
  final List<int> pages;

  const ParashaData({
    required this.hebrewName,
    required this.pages,
  });
}

/// מפת פרשות השבוע מאומתת מול כותרות כל 24 העמודים בקובץ torah_readings.pdf
/// כולל פרשות מחוברות והשמות המדויקים של enum Parsha מתוך kosher_dart.
const Map<Parsha, ParashaData> parashotByEnum = {
  // חומש בראשית
  Parsha.BERESHIS: ParashaData(hebrewName: 'בראשית', pages: [1]),
  Parsha.NOACH: ParashaData(hebrewName: 'נח', pages: [1]),
  Parsha.LECH_LECHA: ParashaData(hebrewName: 'לך לך', pages: [1, 2]),
  Parsha.VAYERA: ParashaData(hebrewName: 'וירא', pages: [2]),
  Parsha.CHAYEI_SARA: ParashaData(hebrewName: 'חיי שרה', pages: [2, 3]),
  Parsha.TOLDOS: ParashaData(hebrewName: 'תולדות', pages: [3]),
  Parsha.VAYETZEI: ParashaData(hebrewName: 'ויצא', pages: [3, 4]),
  Parsha.VAYISHLACH: ParashaData(hebrewName: 'וישלח', pages: [4]),
  Parsha.VAYESHEV: ParashaData(hebrewName: 'וישב', pages: [4]),
  Parsha.MIKETZ: ParashaData(hebrewName: 'מקץ', pages: [4, 5]),
  Parsha.VAYIGASH: ParashaData(hebrewName: 'ויגש', pages: [5]),
  Parsha.VAYECHI: ParashaData(hebrewName: 'ויחי', pages: [5]),

  // חומש שמות
  Parsha.SHEMOS: ParashaData(hebrewName: 'שמות', pages: [5, 6]),
  Parsha.VAERA: ParashaData(hebrewName: 'וארא', pages: [6]),
  Parsha.BO: ParashaData(hebrewName: 'בא', pages: [6, 7]),
  Parsha.BESHALACH: ParashaData(hebrewName: 'בשלח', pages: [7]),
  Parsha.YISRO: ParashaData(hebrewName: 'יתרו', pages: [7]),
  Parsha.MISHPATIM: ParashaData(hebrewName: 'משפטים', pages: [7, 8]),
  Parsha.TERUMAH: ParashaData(hebrewName: 'תרומה', pages: [8]),
  Parsha.TETZAVEH: ParashaData(hebrewName: 'תצוה', pages: [8, 9]),
  Parsha.KI_SISA: ParashaData(hebrewName: 'כי תשא', pages: [9]),
  Parsha.VAYAKHEL: ParashaData(hebrewName: 'ויקהל', pages: [9]),
  Parsha.PEKUDEI: ParashaData(hebrewName: 'פקודי', pages: [10]),
  Parsha.VAYAKHEL_PEKUDEI: ParashaData(hebrewName: 'ויקהל-פקודי', pages: [9]),

  // חומש ויקרא
  Parsha.VAYIKRA: ParashaData(hebrewName: 'ויקרא', pages: [10]),
  Parsha.TZAV: ParashaData(hebrewName: 'צו', pages: [10, 11]),
  Parsha.SHMINI: ParashaData(hebrewName: 'שמיני', pages: [11]),
  Parsha.TAZRIA: ParashaData(hebrewName: 'תזריע', pages: [11, 12]),
  Parsha.METZORA: ParashaData(hebrewName: 'מצורע', pages: [12]),
  Parsha.TAZRIA_METZORA: ParashaData(hebrewName: 'תזריע-מצורע', pages: [11, 12]),
  Parsha.ACHREI_MOS: ParashaData(hebrewName: 'אחרי מות', pages: [12, 13]),
  Parsha.KEDOSHIM: ParashaData(hebrewName: 'קדושים', pages: [13]),
  Parsha.ACHREI_MOS_KEDOSHIM: ParashaData(hebrewName: 'אחרי מות-קדושים', pages: [12, 13]),
  Parsha.EMOR: ParashaData(hebrewName: 'אמור', pages: [13]),
  Parsha.BEHAR: ParashaData(hebrewName: 'בהר', pages: [13, 14]),
  Parsha.BECHUKOSAI: ParashaData(hebrewName: 'בחוקותי', pages: [14]),
  Parsha.BEHAR_BECHUKOSAI: ParashaData(hebrewName: 'בהר-בחוקותי', pages: [13, 14]),

  // חומש במדבר
  Parsha.BAMIDBAR: ParashaData(hebrewName: 'במדבר', pages: [14]),
  Parsha.NASSO: ParashaData(hebrewName: 'נשא', pages: [14, 15]),
  Parsha.BEHAALOSCHA: ParashaData(hebrewName: 'בהעלותך', pages: [15]),
  Parsha.SHLACH: ParashaData(hebrewName: 'שלח', pages: [15]),
  Parsha.KORACH: ParashaData(hebrewName: 'קרח', pages: [15, 16]),
  Parsha.CHUKAS: ParashaData(hebrewName: 'חקת', pages: [16]),
  Parsha.BALAK: ParashaData(hebrewName: 'בלק', pages: [16, 17]),
  Parsha.CHUKAS_BALAK: ParashaData(hebrewName: 'חקת-בלק', pages: [16]),
  Parsha.PINCHAS: ParashaData(hebrewName: 'פינחס', pages: [17]),
  Parsha.MATOS: ParashaData(hebrewName: 'מטות', pages: [17, 18]),
  Parsha.MASEI: ParashaData(hebrewName: 'מסעי', pages: [18, 19]),
  Parsha.MATOS_MASEI: ParashaData(hebrewName: 'מטות-מסעי', pages: [17, 18]),

  // חומש דברים
  Parsha.DEVARIM: ParashaData(hebrewName: 'דברים', pages: [19]),
  Parsha.VAESCHANAN: ParashaData(hebrewName: 'ואתחנן', pages: [19, 20]),
  Parsha.EIKEV: ParashaData(hebrewName: 'עקב', pages: [20]),
  Parsha.REEH: ParashaData(hebrewName: 'ראה', pages: [20, 21]),
  Parsha.SHOFTIM: ParashaData(hebrewName: 'שופטים', pages: [21, 22]),
  Parsha.KI_SEITZEI: ParashaData(hebrewName: 'כי תצא', pages: [22]),
  Parsha.KI_SAVO: ParashaData(hebrewName: 'כי תבוא', pages: [22]),
  Parsha.NITZAVIM: ParashaData(hebrewName: 'נצבים', pages: [23]),
  Parsha.VAYEILECH: ParashaData(hebrewName: 'וילך', pages: [23, 24]),
  Parsha.NITZAVIM_VAYEILECH: ParashaData(hebrewName: 'נצבים-וילך', pages: [23]),
  Parsha.HAAZINU: ParashaData(hebrewName: 'האזינו', pages: [24]),
  Parsha.VZOS_HABERACHA: ParashaData(hebrewName: 'וזאת הברכה', pages: [24]),
};

/// מחזיר את פרשת השבוע הקרובה לתאריך הנתון (כולל שם בעברית והעמודים).
/// בתקופה שאחרי שבת האזינו ועד שמחת תורה מחזיר את "וזאת הברכה".
ParashaData? getUpcomingParashaData(DateTime date, {bool isInIsrael = true}) {
  final tempCal = JewishCalendar.fromDateTime(date);
  tempCal.inIsrael = isInIsrael;
  final simchatTorahDay = isInIsrael ? 22 : 23;
  for (int i = 0; i < 40; i++) {
    final parsha = tempCal.getParshah();
    if (parsha != Parsha.NONE && parashotByEnum.containsKey(parsha)) {
      return parashotByEnum[parsha];
    }
    if (tempCal.getJewishMonth() == JewishDate.TISHREI &&
        tempCal.getJewishDayOfMonth() == simchatTorahDay) {
      return parashotByEnum[Parsha.VZOS_HABERACHA];
    }
    tempCal.forward(Calendar.DATE, 1);
  }
  return null;
}
