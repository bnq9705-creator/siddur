import 'package:flutter_test/flutter_test.dart';
import 'package:kosher_dart/kosher_dart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_app/chabad_dates.dart';
import 'package:siddur_app/personal_chapters_manager.dart';
import 'package:siddur_app/prayer_engine.dart';
import 'package:siddur_app/siddur_catalog.dart';

DateTime _hebrewToGregorian(int jewishYear, int jewishMonth, int jewishDay, {int hour = 12}) {
  final jc = JewishCalendar.initDate(jewishYear, jewishMonth, jewishDay);
  final g = jc.getGregorianCalendar();
  return DateTime(g.year, g.month, g.day, hour, 0);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PersonalChaptersManager.loadSettings();
  });

  group('Chabad Mitpallel 750-Day Halachic & Page Bounds Audit', () {
    test('750-day sweep (5787 Leap + 5788 Simple) across Kfar Chabad, Jerusalem, and Chul produces valid scoped pages with zero stray Hakafot/Omer/Purim leaks', () {
      final start = DateTime(2026, 9, 1, 10, 0);
      final profiles = <(String, bool, bool)>[
        ('Kfar Chabad (Israel)', true, false),
        ('Jerusalem (Walled)', true, true),
        ('770 New York (Chul)', false, false),
      ];

      int checkedDays = 0;

      for (final profile in profiles) {
        final (label, isInIsrael, isWalledCity) = profile;

        for (int offset = 0; offset < 750; offset++) {
          final dt = start.add(Duration(days: offset));
          final jCal = JewishCalendar.fromDateTime(dt)..inIsrael = isInIsrael;

          // מדלגים על שבת ויום טוב שאסור במלאכה (מכשיר אלקטרוני אינו בשימוש בשבת ויו"ט)
          if (dt.weekday == DateTime.saturday || jCal.isYomTovAssurBemelacha()) {
            continue;
          }
          checkedDays++;

          final shacharit = PrayerEngine.generateShacharitPlaylist(
            isInIsrael: isInIsrael,
            isWalledCity: isWalledCity,
            simulatedDate: dt,
          );
          final mincha = PrayerEngine.generateMinchaPlaylist(
            isInIsrael: isInIsrael,
            isWalledCity: isWalledCity,
            simulatedDate: dt,
          );
          final arvit = PrayerEngine.generateArvitPlaylist(
            isInIsrael: isInIsrael,
            isWalledCity: isWalledCity,
            simulatedDate: dt,
          );
          final bm = PrayerEngine.generateBirkatHamazonPlaylist(
            isInIsrael: isInIsrael,
            isWalledCity: isWalledCity,
            simulatedDate: dt,
          );

          for (final entry in <(String, List<PrayerPage>)>[
            ('Shacharit', shacharit),
            ('Mincha', mincha),
            ('Arvit', arvit),
            ('BirkatHamazon', bm),
          ]) {
            final (prayerName, pages) = entry;
            expect(pages, isNotEmpty, reason: '$label $dt $prayerName was empty');

            for (final page in pages) {
              final maxPages = SiddurCatalog.pageCountFor(page.pdfAssetPath);
              expect(
                maxPages,
                greaterThan(0),
                reason: '$label $dt $prayerName unknown PDF asset: ${page.pdfAssetPath}',
              );
              expect(
                page.pageNumber,
                inInclusiveRange(1, maxPages),
                reason: '$label $dt $prayerName page out of bounds: ${page.pdfAssetPath} p.${page.pageNumber} (max=$maxPages)',
              );
              expect(page.fadeTopFraction, inInclusiveRange(0.0, 0.95));
              expect(page.fadeBottomFraction, inInclusiveRange(0.05, 1.0));
              expect(
                page.fadeBottomFraction - page.fadeTopFraction,
                greaterThan(0.05),
                reason: '$label $dt $prayerName inverted/empty crop on ${page.pdfAssetPath} p.${page.pageNumber}',
              );

              // הקפות שמחת תורה (עמ' 1..2 ב-chanukah_purim_omer.pdf) ומגילה/חנוכה (עמ' 3..4) לעולם לא יופיעו בתפילות חול/מועדים
              if (page.pdfAssetPath == SiddurCatalog.chanukahPurimOmerPdf) {
                expect(
                  page.pageNumber,
                  isNot(anyOf([1, 2, 3, 4])),
                  reason: '$label $dt $prayerName leaked chanukah_purim_omer p.${page.pageNumber}',
                );
              }
            }
          }

          // בדיקת ספירת העומר בערבית: רק בימי העומר (16 ניסן עד 4 סיון, סה"כ 49 ימים), ורק עמ' 5..7
          final omerDay = ChabadDates.getOmerDay(jCal);
          final arvitOmerPages = arvit
              .where((p) => p.pdfAssetPath == SiddurCatalog.chanukahPurimOmerPdf)
              .map((p) => p.pageNumber)
              .toList();
          if (omerDay > 0) {
            expect(
              arvitOmerPages,
              isNotEmpty,
              reason: '$label $dt Omer day $omerDay missing from Arvit',
            );
            expect(arvitOmerPages.every((n) => n >= 5 && n <= 7), isTrue);
          } else {
            expect(
              arvitOmerPages,
              isEmpty,
              reason: '$label $dt Arvit had Omer outside Omer period',
            );
          }
        }
      }

      expect(checkedDays, greaterThan(1800));
    });
  });

  group('Rebbe Tehillim chapter, Elul-Tishrei seasonal gating & drag-reorder', () {
    test('Rebbe chapter is 125 on 3 Tevet 5787 and 10 Nissan 5787, and switches to 126 on 11 Nissan 5787', () {
      final tevet3Dt = _hebrewToGregorian(5787, JewishDate.TEVES, 3);
      final tevet3Cal = JewishCalendar.fromDateTime(tevet3Dt)..inIsrael = true;
      expect(getRebbeChapters(tevet3Dt, tevet3Cal), [125]);

      final nissan10Dt = _hebrewToGregorian(5787, JewishDate.NISSAN, 10);
      final nissan10Cal = JewishCalendar.fromDateTime(nissan10Dt)..inIsrael = true;
      expect(getRebbeChapters(nissan10Dt, nissan10Cal), [125]);

      final nissan11Dt = _hebrewToGregorian(5787, JewishDate.NISSAN, 11);
      final nissan11Cal = JewishCalendar.fromDateTime(nissan11Dt)..inIsrael = true;
      expect(getRebbeChapters(nissan11Dt, nissan11Cal), [126]);
    });

    test('Shacharit orders Rebbe chapter before Daily Tehillim and personal chapters after, and honors custom drag order', () async {
      await PersonalChaptersManager.saveChapters([
        PersonalChapterItem(
          id: 'rebbe',
          name: 'פרק הרבי שליט״א מה״מ',
          isRebbe: true,
          includeInShacharit: true,
        ),
        PersonalChapterItem(
          id: 'custom_148',
          name: 'אישי פרק 148',
          fixedChapter: 148,
          includeInShacharit: true,
        ),
      ]);

      // תאריך 3 טבת תשפ"ז — יום ג' בחודש (תהילים יומי: פרקים יח–כב), פרק הרבי: קכה, אישי: קמח
      final tevet3Dt = _hebrewToGregorian(5787, JewishDate.TEVES, 3);

      final defaultPlaylist = PrayerEngine.generateShacharitPlaylist(
        simulatedDate: tevet3Dt,
        includeElulTehillim: false,
      );
      final defaultLabels = defaultPlaylist.map((p) => p.sectionLabel ?? '').toList();
      final rebbeIdx = defaultLabels.indexWhere((l) => l.contains('הרבי'));
      final dailyIdx = defaultLabels.indexWhere((l) => l.contains('תהילים יומי'));
      final personalIdx = defaultLabels.indexWhere((l) => l.contains('אישי'));

      expect(rebbeIdx, isNonNegative);
      expect(dailyIdx, isNonNegative);
      expect(personalIdx, isNonNegative);
      expect(rebbeIdx, lessThan(dailyIdx), reason: 'Rebbe chapter must precede daily Tehillim by default');
      expect(dailyIdx, lessThan(personalIdx), reason: 'Personal chapters must follow daily Tehillim by default');

      // שמירת סדר מותאם מגרירה בהגדרות: יומי -> אישי -> הרבי
      await PersonalChaptersManager.saveShacharitTehillimOrder([
        TehillimOrderBlock.daily,
        TehillimOrderBlock.personal,
        TehillimOrderBlock.rebbe,
        TehillimOrderBlock.elulTishrei,
      ]);

      final customPlaylist = PrayerEngine.generateShacharitPlaylist(
        simulatedDate: tevet3Dt,
        includeElulTehillim: false,
      );
      final customLabels = customPlaylist.map((p) => p.sectionLabel ?? '').toList();
      final cDailyIdx = customLabels.indexWhere((l) => l.contains('תהילים יומי'));
      final cPersonalIdx = customLabels.indexWhere((l) => l.contains('אישי'));
      final cRebbeIdx = customLabels.indexWhere((l) => l.contains('הרבי'));

      expect(cDailyIdx, lessThan(cPersonalIdx));
      expect(cPersonalIdx, lessThan(cRebbeIdx));
    });

    test('Elul-Tishrei 3 chapters appear ONLY during 1 Elul - 10 Tishrei (even with includeElulTehillim: true)', () {
      final elul5 = _hebrewToGregorian(5787, JewishDate.ELUL, 5);
      final tishrei7 = _hebrewToGregorian(5788, JewishDate.TISHREI, 7);
      final tevet3 = _hebrewToGregorian(5787, JewishDate.TEVES, 3);
      final tishrei15 = _hebrewToGregorian(5788, JewishDate.TISHREI, 15);

      expect(isElulTishreiPeriod(JewishCalendar.fromDateTime(elul5)), isTrue);
      expect(isElulTishreiPeriod(JewishCalendar.fromDateTime(tishrei7)), isTrue);
      expect(isElulTishreiPeriod(JewishCalendar.fromDateTime(tevet3)), isFalse);
      expect(isElulTishreiPeriod(JewishCalendar.fromDateTime(tishrei15)), isFalse);

      final inElul = PrayerEngine.generateShacharitPlaylist(
        simulatedDate: elul5,
        includeElulTehillim: true,
      );
      final inTevet = PrayerEngine.generateShacharitPlaylist(
        simulatedDate: tevet3,
        includeElulTehillim: true,
      );

      expect(inElul.any((p) => (p.sectionLabel ?? '').contains('אלול–תשרי')), isTrue);
      expect(inTevet.any((p) => (p.sectionLabel ?? '').contains('אלול–תשרי')), isFalse);
    });
  });

  group('Scoped Holiday & Misc Playlists', () {
    test('Chanukah candles, Megillah, Omer, and Kiddush Levana are tightly scoped with zero Hakafot/extra pages', () {
      final chanukah = PrayerEngine.generateChanukahCandlesPlaylist();
      expect(chanukah.length, 1);
      expect(chanukah.single.pdfAssetPath, SiddurCatalog.chanukahPurimOmerPdf);
      expect(chanukah.single.pageNumber, 3);
      expect(chanukah.single.fadeTopFraction, greaterThan(0.1));
      expect(chanukah.single.fadeBottomFraction, lessThan(0.9));

      final megillah = PrayerEngine.generateMegillahBlessingsPlaylist();
      expect(megillah.map((p) => p.pageNumber).toList(), [3, 4]);
      expect(megillah.every((p) => p.pdfAssetPath == SiddurCatalog.chanukahPurimOmerPdf), isTrue);

      final omerDay1 = PrayerEngine.generateSefiratHaOmerPlaylist(omerDay: 1);
      expect(omerDay1.map((p) => p.pageNumber).toList(), [5, 6]);
      final omerDay33 = PrayerEngine.generateSefiratHaOmerPlaylist(omerDay: 33);
      expect(omerDay33.map((p) => p.pageNumber).toList(), [5, 7, 5, 6]);

      final kiddushLevana = PrayerEngine.generateKiddushLevanaPlaylist();
      expect(kiddushLevana.map((p) => p.pageNumber).toList(), [1, 2, 3]);
      expect(kiddushLevana.last.fadeBottomFraction, closeTo(0.700, 0.01));
      expect(kiddushLevana.every((p) => p.pdfAssetPath == SiddurCatalog.kiddushLevanaPdf), isTrue);
    });
  });

  group('Arvit Evening Rollover, Motzei Shabbat, Fast Days, Rosh Chodesh, Purim & Chabad No-Tachanun', () {
    test('effectiveArvitCalendar rolls over to next Hebrew day after 18:00 when unsimulated', () {
      final nissan15Noon = _hebrewToGregorian(5787, JewishDate.NISSAN, 15, hour: 12);
      final nissan15Evening = DateTime(nissan15Noon.year, nissan15Noon.month, nissan15Noon.day, 20, 0);

      final calEvening = ChabadDates.effectiveArvitCalendar(
        nissan15Evening,
        isInIsrael: true,
        isSimulated: false,
      );
      expect(calEvening.getJewishDayOfMonth(), 16);
      expect(ChabadDates.getOmerDay(calEvening), 1);

      final calSim = ChabadDates.effectiveArvitCalendar(
        nissan15Evening,
        isInIsrael: true,
        isSimulated: true,
      );
      expect(calSim.getJewishDayOfMonth(), 15);
    });

    test('Motzei Shabbat before a week containing Yom Tov omits Vihi Noam / VeAta Kadosh', () {
      // מוצאי שבת בערב שלפני שבוע של סוכות (שבי"ג תשרי תשפ"ח למשל, חל יו"ט ט"ו תשרי בשבוע הבא)
      final tishrei13Dt = _hebrewToGregorian(5788, JewishDate.TISHREI, 13, hour: 20);
      // מוודאים בחיפוש את מוצ"ש האחרון לפני ט"ו תשרי 5788
      var probe = tishrei13Dt;
      while (probe.weekday != DateTime.saturday) {
        probe = probe.subtract(const Duration(days: 1));
      }
      final motzei = DateTime(probe.year, probe.month, probe.day, 20, 0);
      final arvit = PrayerEngine.generateArvitPlaylist(isInIsrael: true, simulatedDate: motzei);
      final p11 = arvit.firstWhere((p) => p.pdfAssetPath == SiddurCatalog.arvitPdf && p.pageNumber == 11);
      final p12 = arvit.firstWhere((p) => p.pdfAssetPath == SiddurCatalog.arvitPdf && p.pageNumber == 12);
      expect(p11.fadeBottomFraction, lessThan(0.55));
      expect(p12.fadeTopFraction, greaterThan(0.60));
    });

    test('Fast days (10 Tevet, Taanit Esther, 17 Tammuz) include taanit_selichot.pdf & Long Avinu Malkeinu properly', () {
      final tevet10 = _hebrewToGregorian(5787, JewishDate.TEVES, 10);
      final tevet10Shacharit = PrayerEngine.generateShacharitPlaylist(simulatedDate: tevet10);
      final tsPages10T = tevet10Shacharit
          .where((p) => p.pdfAssetPath == SiddurCatalog.taanitSelichotPdf)
          .map((p) => p.pageNumber)
          .toList();
      expect(tsPages10T, containsAll([1, 2, 3, 4, 5, 6]));
      expect(
        tevet10Shacharit.any((p) => p.pdfAssetPath == SiddurCatalog.specialReadingsPdf && p.pageNumber == 1),
        isTrue,
      );

      final taanitEsther = _hebrewToGregorian(5787, JewishDate.ADAR_II, 13);
      final teShacharit = PrayerEngine.generateShacharitPlaylist(simulatedDate: taanitEsther);
      final tsPagesTE = teShacharit
          .where((p) => p.pdfAssetPath == SiddurCatalog.taanitSelichotPdf)
          .map((p) => p.pageNumber)
          .toList();
      expect(tsPagesTE, containsAll([7, 8, 9, 10]));

      // במנחת י׳ בטבת יש ויחל (לפני עמידה) + חצי קדיש (p.2 עם fadeTop) + אבינו מלכנו הארוך
      if (tevet10.weekday != DateTime.friday) {
        final t10Mincha = PrayerEngine.generateMinchaPlaylist(simulatedDate: tevet10);
        expect(
          t10Mincha.any((p) => p.pdfAssetPath == SiddurCatalog.taanitSelichotPdf && p.pageNumber == 1),
          isTrue,
        );
        expect(
          t10Mincha.any((p) => p.pdfAssetPath == SiddurCatalog.specialReadingsPdf && p.pageNumber == 1),
          isTrue,
        );
        final vIdx = t10Mincha.indexWhere((p) => p.pdfAssetPath == SiddurCatalog.specialReadingsPdf && p.pageNumber == 1);
        final cIdx = t10Mincha.indexWhere((p) =>
            p.pdfAssetPath == SiddurCatalog.minchaPdf && p.pageNumber == 2 && p.fadeTopFraction > 0.1);
        final aIdx = t10Mincha.indexWhere((p) => p.pdfAssetPath == SiddurCatalog.minchaPdf && p.pageNumber == 3);
        expect(cIdx, greaterThan(vIdx));
        expect(aIdx, greaterThan(cIdx));
      }
      // במנחת תענית אסתר (ערב פורים י״ג אדר) אין אבינו מלכנו ואין תחנון!
      final teMincha = PrayerEngine.generateMinchaPlaylist(simulatedDate: taanitEsther);
      expect(
        teMincha.any((p) => p.pdfAssetPath == SiddurCatalog.taanitSelichotPdf),
        isFalse,
      );
    });

    test('Rosh Chodesh includes Hallel, Chatzi Kaddish before Musaf, and Musaf (without Eruv Tavshilin)', () {
      final rchShevat = _hebrewToGregorian(5787, JewishDate.SHEVAT, 1);
      final shacharit = PrayerEngine.generateShacharitPlaylist(simulatedDate: rchShevat);

      expect(shacharit.any((p) => p.pdfAssetPath == SiddurCatalog.roshChodeshPdf && p.pageNumber == 1), isTrue);
      expect(
        shacharit.any((p) => p.pdfAssetPath == SiddurCatalog.baseShacharitPdf && p.pageNumber == 63 && (p.sectionLabel?.contains('מוסף') ?? false)),
        isTrue,
      );
      expect(shacharit.any((p) => p.pdfAssetPath == SiddurCatalog.roshChodeshPdf && p.pageNumber == 9), isTrue);
    });

    test('Chol HaMoed Sukkot shows Hoshanot p.1..3 only; Hoshana Rabbah shows p.1..10', () {
      var sukkotChm1 = _hebrewToGregorian(5788, JewishDate.TISHREI, 17);
      if (sukkotChm1.weekday == DateTime.saturday) {
        sukkotChm1 = _hebrewToGregorian(5788, JewishDate.TISHREI, 18);
      }
      final chmShacharit = PrayerEngine.generateShacharitPlaylist(isInIsrael: true, simulatedDate: sukkotChm1);
      final chmHosh = chmShacharit
          .where((p) => p.pdfAssetPath == SiddurCatalog.hoshanotPdf)
          .map((p) => p.pageNumber)
          .toList();
      expect(chmHosh, [1, 2, 3]);

      final hoshanaRabbah = _hebrewToGregorian(5788, JewishDate.TISHREI, 21);
      final hrShacharit = PrayerEngine.generateShacharitPlaylist(isInIsrael: true, simulatedDate: hoshanaRabbah);
      final hrHosh = hrShacharit
          .where((p) => p.pdfAssetPath == SiddurCatalog.hoshanotPdf)
          .map((p) => p.pageNumber)
          .toList();
      expect(hrHosh, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
    });

    test('Purim vs Shushan Purim (Jerusalem walled vs non-walled) & Chabad no-Tachanun days', () {
      final adar14Dt = _hebrewToGregorian(5787, JewishDate.ADAR_II, 14);
      final adar15Dt = _hebrewToGregorian(5787, JewishDate.ADAR_II, 15);
      final adar14Cal = JewishCalendar.fromDateTime(adar14Dt)..inIsrael = true;
      final adar15Cal = JewishCalendar.fromDateTime(adar15Dt)..inIsrael = true;

      expect(ChabadDates.isPurim(adar14Cal, isWalledCity: false), isTrue);
      expect(ChabadDates.isAlHaNisim(adar14Cal, isWalledCity: false), isTrue);
      expect(ChabadDates.isPurim(adar14Cal, isWalledCity: true), isFalse);

      expect(ChabadDates.isPurim(adar15Cal, isWalledCity: true), isTrue);
      expect(ChabadDates.isAlHaNisim(adar15Cal, isWalledCity: true), isTrue);
      expect(ChabadDates.isPurim(adar15Cal, isWalledCity: false), isFalse);
      expect(ChabadDates.isAlHaNisim(adar15Cal, isWalledCity: false), isFalse);
      expect(ChabadDates.isTachanunRecitedShacharit(adar15Cal), isFalse);

      // ימי אי-אמירת תחנון בחב"ד: א'–י"ב סיון, ט"ו בשבט, ט"ו באב, ט' באב, כ"ט אלול, י"ט כסלו, י"ד אייר, י"ח אייר
      for (final d in <(int, int, int)>[
        (5787, JewishDate.SIVAN, 1),
        (5787, JewishDate.SIVAN, 12),
        (5787, JewishDate.SHEVAT, 15),
        (5787, JewishDate.AV, 15),
        (5787, JewishDate.AV, 9),
        (5787, JewishDate.ELUL, 29),
        (5787, JewishDate.KISLEV, 19),
        (5787, JewishDate.IYAR, 14),
        (5787, JewishDate.IYAR, 18),
      ]) {
        final cal = JewishCalendar.initDate(d.$1, d.$2, d.$3)..inIsrael = true;
        expect(
          ChabadDates.isTachanunRecitedShacharit(cal),
          isFalse,
          reason: 'Expected no Tachanun on $d',
        );
      }

      // ימי אמירת תחנון לפי לוח כולל חב"ד: י"ג סיון (גם בחו"ל), ט' כסלו שחרית, י' שבט, כ"ב שבט, י"ח אלול
      for (final d in <(int, int, int, bool)>[
        (5787, JewishDate.SIVAN, 13, false), // 13 Sivan Chul (Sunday)
        (5787, JewishDate.KISLEV, 9, true), // 9 Kislev morning (Wed)
        (5787, JewishDate.SHEVAT, 10, false), // 10 Shevat (Sun/Mon)
        (5787, JewishDate.SHEVAT, 22, true), // 22 Shevat (Fri)
        (5787, JewishDate.ELUL, 18, true), // 18 Elul (Mon)
      ]) {
        final cal = JewishCalendar.initDate(d.$1, d.$2, d.$3)..inIsrael = d.$4;
        if (cal.getDayOfWeek() != JewishDate.saturday) {
          expect(
            ChabadDates.isTachanunRecitedShacharit(cal),
            isTrue,
            reason: 'Expected Tachanun in Luach Kolel Chabad on $d',
          );
        }
      }
      // 9 Kislev Mincha omits Tachanun (Erev 10 Kislev)
      final kislev9 = JewishCalendar.initDate(5787, JewishDate.KISLEV, 9)..inIsrael = true;
      expect(ChabadDates.isTachanunRecitedMincha(kislev9), isFalse);
    });

    test('Extended Chabad Audit: Yaaleh VeYavo, Hoshanot post-Musaf, Tzom Gedalyah, Chanukah Kaddish, Arvit Omer pre-Aleinu, Chol HaMoed Pesach 5786 shift, 30 Av LeDavid, BM, Tisha BAv, Hebrew Bday', () {
      // 1.1 Yaaleh VeYavo must be false on Chanukah, Purim, Tu BiShvat, Erev Yom Tov; true on Hoshana Rabbah & R"Ch
      for (final d in <(int, int, int)>[
        (5787, JewishDate.KISLEV, 27), // Chanukah
        (5787, JewishDate.ADAR_II, 14), // Purim
        (5787, JewishDate.SHEVAT, 15), // Tu BiShvat
        (5787, JewishDate.NISSAN, 14), // Erev Pesach
      ]) {
        final cal = JewishCalendar.initDate(d.$1, d.$2, d.$3)..inIsrael = true;
        expect(ChabadDates.isYaalehVeYavo(cal), isFalse, reason: 'No Yaaleh VeYavo on $d');
      }
      final hr = JewishCalendar.initDate(5788, JewishDate.TISHREI, 21)..inIsrael = true;
      expect(ChabadDates.isYaalehVeYavo(hr), isTrue);

      // 1.2 Hoshanot appear AFTER Musaf in Sukkot CHM & Hoshana Rabbah
      final hrDt = _hebrewToGregorian(5788, JewishDate.TISHREI, 21);
      final hrShach = PrayerEngine.generateShacharitPlaylist(isInIsrael: true, simulatedDate: hrDt);
      final lastMusafIdx = hrShach.lastIndexWhere((p) => p.pdfAssetPath == SiddurCatalog.musafCholHaMoedPdf);
      final firstHoshIdx = hrShach.indexWhere((p) => p.pdfAssetPath == SiddurCatalog.hoshanotPdf);
      expect(lastMusafIdx, isNonNegative);
      expect(firstHoshIdx, greaterThan(lastMusafIdx));

      // 1.4 Tzom Gedalyah includes Long AM (p.1..3) ONLY without 10 Tevet/Esther/Tammuz Selichot (p.4..12)
      final gedalyah = _hebrewToGregorian(5788, JewishDate.TISHREI, 3);
      final gedShach = PrayerEngine.generateShacharitPlaylist(simulatedDate: gedalyah);
      final gedTs = gedShach
          .where((p) => p.pdfAssetPath == SiddurCatalog.taanitSelichotPdf)
          .map((p) => p.pageNumber)
          .toList();
      expect(gedTs, [1, 2, 3]);

      // 1.6 Regular Chanukah has Chatzi Kaddish after Hallel & single Kaddish Titkabel after Uva LeTzion
      final chanDay3 = _hebrewToGregorian(5787, JewishDate.KISLEV, 27);
      final chanShach = PrayerEngine.generateShacharitPlaylist(simulatedDate: chanDay3);
      final tkAfterHallel = chanShach.where(
        (p) => p.pdfAssetPath == SiddurCatalog.baseShacharitPdf && p.pageNumber == 69 && p.fadeTopFraction > 0.5,
      );
      expect(tkAfterHallel, isEmpty);

      // 1.8 Chol HaMoed Pesach Thursday shift (5786: 15 Nissan = Thu Apr 2, 2026 -> 18 Nissan is Sun -> Kadesh Li!)
      final nissan18_5786 = _hebrewToGregorian(5786, JewishDate.NISSAN, 18);
      expect(nissan18_5786.weekday, DateTime.sunday);
      final chmP5786 = PrayerEngine.generateShacharitPlaylist(isInIsrael: false, simulatedDate: nissan18_5786);
      expect(
        chmP5786.any((p) => p.pdfAssetPath == SiddurCatalog.specialReadingsPdf && p.pageNumber == 27 && (p.sectionLabel?.contains('קדש לי') ?? false)),
        isTrue,
      );

      // 1.9 Arvit Omer appears BEFORE Aleinu
      final nissan17Eve = _hebrewToGregorian(5787, JewishDate.NISSAN, 17, hour: 12);
      final arvitOmer = PrayerEngine.generateArvitPlaylist(isInIsrael: true, simulatedDate: nissan17Eve);
      final firstOmerIdx = arvitOmer.indexWhere((p) => p.pdfAssetPath == SiddurCatalog.chanukahPurimOmerPdf);
      final aleinuIdx = arvitOmer.indexWhere((p) =>
          p.pdfAssetPath == SiddurCatalog.arvitPdf && p.pageNumber == 12 && p.fadeTopFraction > 0.5);
      expect(firstOmerIdx, isNonNegative);
      expect(firstOmerIdx, lessThan(aleinuIdx));

      // 1.11 Motzei Shabbat Tisha B'Av (5789: 9 Av = Sat Jul 21 -> fast pushed to Sun 10 Av = Jul 22) omits Vihi Noam & keeps VeAta Kadosh
      final tb5789 = _hebrewToGregorian(5789, JewishDate.AV, 10, hour: 10);
      expect(tb5789.weekday, DateTime.sunday);
      final motzeiTb = DateTime(tb5789.year, tb5789.month, tb5789.day - 1, 20, 0);
      final arvitTb = PrayerEngine.generateArvitPlaylist(isInIsrael: true, simulatedDate: motzeiTb);
      final tbP11 = arvitTb.firstWhere((p) => p.pdfAssetPath == SiddurCatalog.arvitPdf && p.pageNumber == 11);
      final tbP12 = arvitTb.firstWhere((p) => p.pdfAssetPath == SiddurCatalog.arvitPdf && p.pageNumber == 12);
      expect(tbP11.fadeBottomFraction, lessThan(0.5));
      expect(tbP12.fadeTopFraction, 0.0);

      // 1.12 30 Av starts LeDavid HaShem Ori
      final av30Cal = JewishCalendar.initDate(5787, JewishDate.AV, 30)..inIsrael = true;
      expect(isLeDavidPeriod(av30Cal), isTrue);

      // 1.13 Birkat HaMazon: Chanukah says Magdil (weekday) & Al HaNisim on p.3; R"Ch says Migdol & Yaaleh VeYavo on p.4
      final chanBm = PrayerEngine.generateBirkatHamazonPlaylist(simulatedDate: chanDay3);
      expect(chanBm.firstWhere((p) => p.pageNumber == 3).skipInstruction, contains('על הנסים'));
      expect(chanBm.last.skipInstruction, contains('מַגְדִּיל'));
      final rchBm = PrayerEngine.generateBirkatHamazonPlaylist(simulatedDate: _hebrewToGregorian(5787, JewishDate.SHEVAT, 1));
      expect(rchBm.firstWhere((p) => p.pageNumber == 4).skipInstruction, contains('יעלה ויבוא'));
      expect(rchBm.last.skipInstruction, contains('מִגְדּוֹל'));

      // 1.14 Tisha B'Av Shacharit omits Shir Shel Yom (71..75) & Tehillim
      final tbShach = PrayerEngine.generateShacharitPlaylist(simulatedDate: tb5789);
      expect(tbShach.any((p) => p.pdfAssetPath == SiddurCatalog.tehillimPdf), isFalse);
      expect(tbShach.any((p) => p.pdfAssetPath == SiddurCatalog.baseShacharitPdf && p.pageNumber == 71), isFalse);

      // 1.15 Chol HaMoed skips Tefillin note on p.7
      final chmDay = _hebrewToGregorian(5788, JewishDate.TISHREI, 18);
      final chmP = PrayerEngine.generateShacharitPlaylist(isInIsrael: true, simulatedDate: chmDay);
      expect(chmP.firstWhere((p) => p.pdfAssetPath == SiddurCatalog.baseShacharitPdf && p.pageNumber == 7).skipInstruction, contains('אין מניחים תפילין'));

      // 1.17 Hebrew birthday advances on actual Hebrew birthday, NOT Rosh Hashanah
      final cal10Tishrei = JewishCalendar.initDate(5788, JewishDate.TISHREI, 10)..inIsrael = true;
      final cal20Tevet = JewishCalendar.initDate(5788, JewishDate.TEVES, 20)..inIsrael = true;
      final cal21Tevet = JewishCalendar.initDate(5788, JewishDate.TEVES, 21)..inIsrael = true;
      // נולד ב-כ' טבת (בשנת תשפ"ז היה בן 25 -> שנת לידה תשס"ב = 5762)
      expect(getChaptersByHebrewBirthday(20, JewishDate.TEVES, cal10Tishrei, 25, birthHebrewYear: 5762), [26]); // עדיין בן 25 לפני כ' טבת תשפ"ח -> פרק 26!
      expect(getChaptersByHebrewBirthday(20, JewishDate.TEVES, cal20Tevet, 25, birthHebrewYear: 5762), [26, 27]); // ביום ההולדת כ' טבת תשפ"ח: 26 ו-27!
      expect(getChaptersByHebrewBirthday(20, JewishDate.TEVES, cal21Tevet, 25, birthHebrewYear: 5762), [27]); // אחרי יום ההולדת: פרק 27!
    });
  });
}
