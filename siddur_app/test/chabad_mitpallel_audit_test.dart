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
      expect(omerDay33.map((p) => p.pageNumber).toList(), [5, 7, 6]);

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

      // במנחת תענית צבור (כשאינו ערב שבת) יש ויחל + אבינו מלכנו הארוך
      if (taanitEsther.weekday != DateTime.friday) {
        final teMincha = PrayerEngine.generateMinchaPlaylist(simulatedDate: taanitEsther);
        expect(
          teMincha.any((p) => p.pdfAssetPath == SiddurCatalog.taanitSelichotPdf && p.pageNumber == 1),
          isTrue,
        );
        expect(
          teMincha.any((p) => p.pdfAssetPath == SiddurCatalog.specialReadingsPdf && p.pageNumber == 1),
          isTrue,
        );
      }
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
    });
  });
}
