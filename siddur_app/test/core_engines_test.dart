import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosher_dart/kosher_dart.dart';
import 'package:siddur_app/chabad_dates.dart';
import 'package:siddur_app/parashot_data.dart';
import 'package:siddur_app/pdf_manager.dart';
import 'package:siddur_app/prayer_engine.dart';
import 'package:siddur_app/siddur_catalog.dart';
import 'package:siddur_app/tanya_data.dart';
import 'package:siddur_app/tehillim_data.dart';
import 'package:siddur_app/zmanim_service.dart';

void main() {
  group('TanyaData verification', () {
    test('Simple & Leap year PDF page sequences stay in 9..334 and non-decreasing', () {
      final simple = TanyaData.debugSimplePdfPages();
      final leap = TanyaData.debugLeapPdfPages();

      expect(simple.length, greaterThanOrEqualTo(350));
      expect(leap.length, greaterThanOrEqualTo(375));

      for (int i = 0; i < simple.length; i++) {
        expect(simple[i], inInclusiveRange(9, 334),
            reason: 'Simple index $i out of bounds: ${simple[i]}');
        if (i > 0) {
          expect(simple[i], greaterThanOrEqualTo(simple[i - 1]),
              reason: 'Simple page went backwards at index $i: ${simple[i - 1]} -> ${simple[i]}');
        }
      }

      for (int i = 0; i < leap.length; i++) {
        expect(leap[i], inInclusiveRange(9, 334),
            reason: 'Leap index $i out of bounds: ${leap[i]}');
        if (i > 0) {
          expect(leap[i], greaterThanOrEqualTo(leap[i - 1]),
              reason: 'Leap page went backwards at index $i: ${leap[i - 1]} -> ${leap[i]}');
        }
      }
      for (final r in TanyaData.debugSimpleRanges()) {
        expect(r.$1, inInclusiveRange(9, 334));
        expect(r.$2, inInclusiveRange(r.$1, 334));
      }
      for (final r in TanyaData.debugLeapRanges()) {
        expect(r.$1, inInclusiveRange(9, 334));
        expect(r.$2, inInclusiveRange(r.$1, 334));
      }
      for (final leap in [false, true]) {
        final bounds = TanyaData.debugPortionBounds(leap: leap);
        for (int i = 0; i < bounds.length; i++) {
          final b = bounds[i];
          expect(b.$1, inInclusiveRange(9, 333), reason: 'leap=$leap[$i] start page');
          expect(b.$2, inInclusiveRange(b.$1, 333), reason: 'leap=$leap[$i] end page');
          if (b.$1 == b.$2) {
            final validSamePage = (b.$6 > b.$4 - 0.001) ||
                ((b.$6 - b.$3).abs() < 0.002 && (b.$7 - b.$4).abs() < 0.002 && b.$8 < b.$5);
            expect(validSamePage, isTrue, reason: 'leap=$leap[$i] invalid same-page order: $b');
          }
        }
      }
    });

    test('Leap 1 Tevet 5787 (2026-12-11) opens on PDF p.23 (folio 8a) and scopes strictly to [23, 24] with boundary fractions', () {
      final cal = JewishCalendar.fromDateTime(DateTime(2026, 12, 11))..inIsrael = true;
      final portion = TanyaData.getPortionForDate(cal);
      expect(portion.startPdfPage, 23);
      expect(portion.endPdfPage, 24);
      expect(portion.relevantPdfPages, [23, 24]);
      expect(portion.startWords, contains('והנה שלשה'));
      expect(portion.endWords, contains('בשלשה'));
      expect(portion.startYFraction, closeTo(0.717, 0.03));
      expect(portion.endYFraction, closeTo(0.447, 0.03));
      expect(portion.startXFraction, closeTo(0.718, 0.03));
      expect(portion.endXFraction, closeTo(0.179, 0.03));
    });

    test('Leap 2 Tevet & 3 Tevet 5787 (2026-12-12..13) split cleanly after המלובשים בתורתו ומצותיה on p.25 line 2', () {
      final tevet2 = JewishCalendar.fromDateTime(DateTime(2026, 12, 12))..inIsrael = true;
      final p2 = TanyaData.getPortionForDate(tevet2);
      expect(p2.relevantPdfPages, [24, 25]);
      expect(p2.endWords, contains('המלובשים בתורתו ומצותי'));
      expect(p2.endLineTop, inInclusiveRange(0.11, 0.14));
      expect(p2.endLineBot, inInclusiveRange(0.14, 0.17));
      expect(p2.endXFraction, inInclusiveRange(0.43, 0.47));

      final tevet3 = JewishCalendar.fromDateTime(DateTime(2026, 12, 13))..inIsrael = true;
      final p3 = TanyaData.getPortionForDate(tevet3);
      expect(p3.relevantPdfPages, [25]);
      expect(p3.startWords, contains('ולכן אמרו יפה'));
      expect(p3.startLineTop, p2.endLineTop);
      expect(p3.startLineBot, p2.endLineBot);
      expect(p3.startXFraction, p2.endXFraction);
      expect(p3.endLineTop, inInclusiveRange(0.58, 0.62));
      expect(p3.endXFraction, 0.0);
    });

    test('Chassidic calendar leap cycle pivots on 19 Kislev', () {
      // 5785 (non-leap) followed by 5786 (non-leap), 5787 (leap: Adar I & II).
      // 18 Kislev 5787 belongs to 5786 cycle (not leap!).
      final kislev18_5787 = JewishCalendar.initDate(
        5787,
        JewishDate.KISLEV,
        18,
      );
      expect(TanyaData.isTanyaLeapCycle(kislev18_5787), isFalse);

      // 19 Kislev 5787 starts the 5787 cycle (leap!).
      final kislev19_5787 = JewishCalendar.initDate(
        5787,
        JewishDate.KISLEV,
        19,
      );
      expect(TanyaData.isTanyaLeapCycle(kislev19_5787), isTrue);

      // 18 Kislev 5788 (next year, before 19 Kislev 5788) is STILL in the 5787 leap cycle!
      final kislev18_5788 = JewishCalendar.initDate(
        5788,
        JewishDate.KISLEV,
        18,
      );
      expect(TanyaData.isTanyaLeapCycle(kislev18_5788), isTrue);

      // 19 Kislev 5788 starts the 5788 non-leap cycle!
      final kislev19_5788 = JewishCalendar.initDate(
        5788,
        JewishDate.KISLEV,
        19,
      );
      expect(TanyaData.isTanyaLeapCycle(kislev19_5788), isFalse);
    });

    test('29-day Kislev/Cheshvan combines day 29 with day 30', () {
      // Find a Hebrew year where Cheshvan has 29 days
      JewishCalendar? shortCheshvan;
      for (int y = 5784; y <= 5790; y++) {
        final c = JewishCalendar.initDate(
          y,
          JewishDate.CHESHVAN,
          29,
        );
        if (c.getDaysInJewishMonth() == 29) {
          shortCheshvan = c;
          break;
        }
      }
      expect(shortCheshvan, isNotNull);
      final portion = TanyaData.getPortionForDate(shortCheshvan!);
      expect(portion.combinedWithNextDay, isTrue);
      expect(portion.footnote, isNotNull);
    });
  });

  group('ParashotData & TehillimData verification', () {
    test('Every weekly & double Parsha maps to valid torah_readings.pdf pages 1..24', () {
      const specialShabbatot = {
        Parsha.NONE,
        Parsha.SHKALIM,
        Parsha.ZACHOR,
        Parsha.PARA,
        Parsha.HACHODESH,
      };
      for (final p in Parsha.values) {
        if (specialShabbatot.contains(p)) continue;
        final data = parashotByEnum[p];
        expect(data, isNotNull, reason: 'Missing Parsha $p in parashotByEnum');
        expect(data!.pages, isNotEmpty);
        for (final pg in data.pages) {
          expect(pg, inInclusiveRange(1, 24), reason: '$p page $pg out of range');
        }
      }
      // Verify getUpcomingParashaData succeeds across an entire leap year and simple year
      for (int offset = 0; offset < 400; offset++) {
        final d = DateTime(2026, 10, 1).add(Duration(days: offset));
        expect(getUpcomingParashaData(d, isInIsrael: true), isNotNull, reason: 'Israel failed on $d');
        expect(getUpcomingParashaData(d, isInIsrael: false), isNotNull, reason: 'Chul failed on $d');
      }
    });

    test('Tehillim chapters (1..150) & monthly (1..30) map to pages 1..173', () {
      expect(tehillimChaptersMap.length, 150);
      for (int ch = 1; ch <= 150; ch++) {
        final info = tehillimChaptersMap[ch];
        expect(info, isNotNull, reason: 'Missing Tehillim chapter $ch');
        for (final pg in info!.pages) {
          expect(pg, inInclusiveRange(1, 173));
        }
      }
      expect(tehillimMap.length, 30);
      for (int d = 1; d <= 30; d++) {
        for (final pg in tehillimMap[d]!) {
          expect(pg, inInclusiveRange(1, 173));
        }
      }
    });

    test('SiddurCatalog shacharitPages covers 1..81 without gaps', () {
      expect(SiddurCatalog.shacharitPages.length, 81);
      for (int p = 1; p <= 81; p++) {
        expect(SiddurCatalog.shacharitPages.containsKey(p), isTrue, reason: 'Missing Shacharit p.$p');
      }
      expect(SiddurCatalog.indexEntries.length, greaterThanOrEqualTo(20));
    });
  });

  group('PrayerEngine Chabad playlist accuracy', () {
    List<int> shacharitNums(List<PrayerPage> list) => list
        .where((p) => p.pdfAssetPath == PrayerEngine.baseShacharitPdf)
        .map((p) => p.pageNumber)
        .toList();

    test('Regular Sunday includes Tachanun WITHOUT Mon/Thu Vehu Rachum (58..62) & keeps 67..71', () {
      // Find a regular Sunday with Tachanun
      DateTime sunday = DateTime(2026, 12, 13); // 3 Tevet 5787 (not Chanukah yet? Wait 25 Kislev 5787 is Dec 5, so Dec 13 is regular Sunday)
      final cal = JewishCalendar.fromDateTime(sunday)..inIsrael = true;
      expect(sunday.weekday, DateTime.sunday);
      expect(ChabadDates.isTachanunRecitedShacharit(cal), isTrue);

      final playlist = PrayerEngine.generateShacharitPlaylist(
        simulatedDate: sunday,
        includePersonalChapters: false,
        includeElulTehillim: false,
        alwaysIncludeChapter20: false,
      );
      final nums = shacharitNums(playlist);
      // Must NOT include Mon/Thu Vehu Rachum 58..62
      expect(nums.contains(58), isFalse);
      expect(nums.contains(59), isFalse);
      expect(nums.contains(60), isFalse);
      expect(nums.contains(61), isFalse);
      expect(nums.contains(62), isFalse);
      // Must include 57, 63 (Avinu Malkeinu/Vaanachnu/Kaddish), 67..71 (Uva LeTzion + Sunday Shir Shel Yom)
      expect(nums.contains(57), isTrue);
      expect(nums.contains(63), isTrue);
      expect(nums.contains(67), isTrue);
      expect(nums.contains(71), isTrue);
      // Must NOT include other days' Shir Shel Yom (72, 73, 74)
      expect(nums.contains(72), isFalse);
      expect(nums.contains(73), isFalse);
      expect(nums.contains(74), isFalse);
    });

    test('Regular Monday includes Mon/Thu Vehu Rachum (58..62) & Torah reading & Monday Shir Shel Yom (71,72)', () {
      final monday = DateTime(2026, 12, 14);
      final cal = JewishCalendar.fromDateTime(monday)..inIsrael = true;
      expect(monday.weekday, DateTime.monday);
      expect(ChabadDates.isTachanunRecitedShacharit(cal), isTrue);

      final playlist = PrayerEngine.generateShacharitPlaylist(
        simulatedDate: monday,
        includePersonalChapters: false,
        includeElulTehillim: false,
        alwaysIncludeChapter20: false,
      );
      final nums = shacharitNums(playlist);
      expect(nums.contains(58), isTrue);
      expect(nums.contains(62), isTrue);
      expect(nums.contains(64), isTrue); // Torah Vayehi Binsoa
      expect(nums.contains(71), isTrue); // Monday Shir Shel Yom
      expect(nums.contains(72), isTrue);
      expect(nums.contains(73), isFalse);
      expect(playlist.any((p) => p.pdfAssetPath == PrayerEngine.torahReadingsPdf), isTrue);
    });

    test('No-Tachanun weekday (e.g., 19 Kislev) skips Tachanun 57..62 & keeps Uva LeTzion (67)', () {
      // 19 Kislev 5787 = Nov 29, 2026 (Sunday!)
      final kislev19 = DateTime(2026, 11, 29);
      final cal = JewishCalendar.fromDateTime(kislev19)..inIsrael = true;
      expect(cal.getJewishMonth(), JewishDate.KISLEV);
      expect(cal.getJewishDayOfMonth(), 19);
      expect(ChabadDates.isTachanunRecitedShacharit(cal), isFalse);

      final playlist = PrayerEngine.generateShacharitPlaylist(
        simulatedDate: kislev19,
        includePersonalChapters: false,
        includeElulTehillim: false,
        alwaysIncludeChapter20: false,
      );
      final nums = shacharitNums(playlist);
      expect(nums.contains(57), isFalse);
      expect(nums.contains(58), isFalse);
      expect(nums.contains(67), isTrue);
    });

    test('Rosh Chodesh includes Hallel (no dup of p.76), Torah, and Musaf (starts at p.5 after Torah)', () {
      // 30 Kislev 5787 = Rosh Chodesh Tevet Day 1 (Thursday)
      DateTime dt = DateTime(2026, 12, 10);
      final cal = JewishCalendar.fromDateTime(dt)..inIsrael = true;
      expect(cal.isRoshChodesh(), isTrue);

      final playlist = PrayerEngine.generateShacharitPlaylist(
        simulatedDate: dt,
        includePersonalChapters: false,
        includeElulTehillim: false,
      );
      final rcPages = playlist
          .where((p) => p.pdfAssetPath == PrayerEngine.roshChodeshPdf)
          .map((p) => p.pageNumber)
          .toList();
      // Hallel ends at p.5, then Torah+UvaLeTzion run, then Musaf returns to p.5..9
      expect(rcPages, [1, 2, 3, 4, 5, 5, 6, 7, 8, 9]);
      final sNums = shacharitNums(playlist);
      expect(sNums.where((x) => x == 76).length, 1); // No duplication of p.76!
      expect(sNums.contains(74), isTrue); // Barchi Nafshi
    });

    test('Chanukah days 1..8 map cleanly to special_readings.pdf', () {
      // 25 Kislev 5787 = Dec 5, 2026 (Saturday) -> use Dec 7 (Day 3), Dec 8 (Day 4), Dec 9 (Day 5), Dec 12 (Day 8)
      final day4 = DateTime(2026, 12, 8);
      final c4 = JewishCalendar.fromDateTime(day4)..inIsrael = true;
      expect(c4.getDayOfChanukah(), 4);
      final p4 = PrayerEngine.generateShacharitPlaylist(
        simulatedDate: day4,
        includePersonalChapters: false,
      );
      final sr4 = p4.where((p) => p.pdfAssetPath == PrayerEngine.specialReadingsPdf).map((p) => p.pageNumber).toList();
      expect(sr4, [4]); // Day 4 is only page 4 (not page 5!)

      final day8 = DateTime(2026, 12, 12); // Zos Chanukah
      final c8 = JewishCalendar.fromDateTime(day8)..inIsrael = true;
      expect(c8.getDayOfChanukah(), 8);
      final p8 = PrayerEngine.generateShacharitPlaylist(
        simulatedDate: day8,
        includePersonalChapters: false,
      );
      final sr8 = p8.where((p) => p.pdfAssetPath == PrayerEngine.specialReadingsPdf).map((p) => p.pageNumber).toList();
      expect(sr8, [5, 6]);
    });

    test('Mincha places LeDavid before Aleinu & skips Tachanun page 9 on Erev Rosh Chodesh', () {
      // Erev Rosh Chodesh Tevet: 29 Kislev 5787 = Dec 9, 2026 (Wednesday)
      final erevRc = DateTime(2026, 12, 9);
      final cal = JewishCalendar.fromDateTime(erevRc)..inIsrael = true;
      expect(ChabadDates.isTachanunRecitedShacharit(cal), isFalse); // Wait Dec 9 is Chanukah too!
      // Pick 29 Cheshvan 5787 = Nov 9, 2026 (Monday) - Erev Rosh Chodesh Kislev!
      final erevRcKislev = DateTime(2026, 11, 9);
      final cErev = JewishCalendar.fromDateTime(erevRcKislev)..inIsrael = true;
      expect(ChabadDates.isTachanunRecitedShacharit(cErev), isTrue);
      expect(ChabadDates.isTachanunRecitedMincha(cErev), isFalse);

      final minchaNoTach = PrayerEngine.generateMinchaPlaylist(simulatedDate: erevRcKislev);
      final minchaPages = minchaNoTach
          .where((p) => p.pdfAssetPath == PrayerEngine.minchaPdf)
          .map((p) => p.pageNumber)
          .toList();
      expect(minchaPages.contains(9), isFalse); // No Tachanun p.9!
      expect(minchaPages.contains(8), isTrue); // Elokai Netzor!

      // Check Elul LeDavid ordering (say Elul 5, 5786 = Aug 18, 2026 Tuesday)
      final elul5 = DateTime(2026, 8, 18);
      final minchaElul = PrayerEngine.generateMinchaPlaylist(simulatedDate: elul5);
      final leDavidIdx = minchaElul.indexWhere(
          (p) => p.pdfAssetPath == PrayerEngine.baseShacharitPdf && p.pageNumber == 76);
      final aleinuLastIdx = minchaElul.lastIndexWhere(
          (p) => p.pdfAssetPath == PrayerEngine.minchaPdf && p.pageNumber == 10);
      expect(leDavidIdx, isNonNegative);
      expect(aleinuLastIdx, greaterThan(leDavidIdx));
    });
  });

  group('ZmanimService & RemoteAppConfig verification', () {
    test('Offline Alter Rebbe Zmanim for Jerusalem 2026-12-11 align closely with zmanim.org.il', () {
      final jer = ZmanimService.curatedCities.first;
      final report = ZmanimService.computeOfflineZmanim(jer, DateTime(2026, 12, 11));
      String? hm(String k) => report.findEntry(k)?.formattedTime;
      final dump = {for (final e in report.entries) e.key: e.formattedTime};

      expect(hm('alotHashachar'), isNotNull, reason: 'dump=$dump');
      expect(hm('chatzot'), '11:32', reason: 'dump=$dump');
      expect(hm('sofZmanKriatShma')?.startsWith('08:5'), isTrue, reason: 'dump=$dump');
      expect(hm('shkiaAmitit')?.startsWith('16:4'), isTrue, reason: 'dump=$dump');
      expect(hm('tzeitHaKochavim')?.startsWith('17:0'), isTrue, reason: 'dump=$dump');
      // Verify trueSunset is strictly after visibleSunset (even at 780m elevation)
      final shkiaNireit = report.findEntry('shkiaNireit')!.time!;
      final shkiaAmitit = report.findEntry('shkiaAmitit')!.time!;
      expect(shkiaAmitit.isAfter(shkiaNireit), isTrue);
    });

    test('RemoteAppConfig parses wedding banner, dedication & tzedakah from manifest', () {
      final cfg = RemoteAppConfig.fromJson({
        'manifest_version': 2,
        'min_version': 1,
        'is_app_disabled': false,
        'wedding_banner': {
          'enabled': true,
          'title': 'מנחם מענדל ורבקה נמירובסקי',
          'subtitle': 'י״ט טבת תשפ״ז',
        },
        'dedication': {
          'contact_email': 'siddurth770@gmail.com',
        },
        'tzedakah': {
          'enabled': true,
          'donate_url': 'https://example.org/tzedakah',
        },
      });
      expect(cfg.weddingBanner.title, contains('נמירובסקי'));
      expect(cfg.dedication.contactEmail, 'siddurth770@gmail.com');
      expect(cfg.tzedakah.donateUrl, 'https://example.org/tzedakah');
    });

    test('All 19 PDFs are bundled in assets/pdfs/, valid in size, and catalog startPages fit page counts', () {
      expect(PdfManager.bundledPdfFiles.length, 19);
      for (final fileName in PdfManager.bundledPdfFiles) {
        final f = File('assets/pdfs/$fileName');
        expect(f.existsSync(), isTrue, reason: 'Missing bundled PDF: $fileName');
        expect(f.lengthSync(), greaterThan(10 * 1024), reason: 'PDF too small: $fileName');
        final count = SiddurCatalog.pdfPageCounts[fileName];
        expect(count, isNotNull, reason: 'Missing pdfPageCounts entry for $fileName');
        expect(SiddurCatalog.pageCountFor(fileName), count);
      }

      for (final entry in SiddurCatalog.indexEntries) {
        if (entry.pdfFileName != null && entry.startPage != null) {
          final maxPage = SiddurCatalog.pageCountFor(entry.pdfFileName!);
          expect(
            entry.startPage,
            inInclusiveRange(1, maxPage),
            reason: 'Entry ${entry.id} startPage=${entry.startPage} exceeds $maxPage for ${entry.pdfFileName}',
          );
        }
      }
    });
  });
}
