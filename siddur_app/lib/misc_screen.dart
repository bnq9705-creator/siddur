import 'package:flutter/material.dart';
import 'package:kosher_dart/kosher_dart.dart';

import 'app_theme.dart';
import 'chabad_dates.dart';
import 'compass_screen.dart';
import 'prayer_engine.dart';
import 'siddur_catalog.dart';
import 'siddur_index_screen.dart';
import 'siddur_screen.dart';
import 'tanya_screen.dart';
import 'tehillim_screen.dart';
import 'zmanim_screen.dart';

class MiscScreen extends StatelessWidget {
  final bool isContinuousScroll;
  final bool isDevMode;
  final bool isInIsrael;
  final DateTime? simulatedDate;
  final Future<void> Function(SiddurIndexEntry entry)? onSelectIndexEntry;

  const MiscScreen({
    super.key,
    this.isContinuousScroll = true,
    this.isDevMode = false,
    this.isInIsrael = true,
    this.simulatedDate,
    this.onSelectIndexEntry,
  });

  static const Color _primaryColor = AppTheme.inkPrimary;
  static const Color _goldColor = AppTheme.accentLeather;

  @override
  Widget build(BuildContext context) {
    final now = simulatedDate ?? DateTime.now();
    final jCal = JewishCalendar.fromDateTime(now)..inIsrael = isInIsrael;
    final eveningCal = ChabadDates.effectiveArvitCalendar(
      now,
      isInIsrael: isInIsrael,
      isSimulated: simulatedDate != null,
    );
    final omerDay = ChabadDates.getOmerDay(eveningCal);

    final items = <_MiscTileItem>[
      _MiscTileItem(
        title: 'זמני היום (אדמו״ר הזקן)',
        subtitle: 'עלות, ק"ש, חצות, שקיעה ונרות',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ZmanimScreen(
              simulatedDate: simulatedDate,
              defaultIsInIsrael: isInIsrael,
            ),
          ),
        ),
      ),
      _MiscTileItem(
        title: 'תניא יומי (חת״ת)',
        subtitle: 'ע"פ מורה שיעור החסידי מי"ט כסלו',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TanyaScreen(
              initialDate: simulatedDate,
              isContinuousScroll: isContinuousScroll,
            ),
          ),
        ),
      ),
      _MiscTileItem(
        title: 'מצפן תפילה (ירושלים / 770)',
        subtitle: 'איתור כיוון מדויק למקום המקדש ול-770',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CompassScreen()),
        ),
      ),
      _MiscTileItem(
        title: 'סדר קידוש לבנה',
        subtitle: 'ברכת הלבנה ופסוקי השמירה (ממוקד)',
        onTap: () => _openPlaylist(context, 'סדר קידוש לבנה', PrayerEngine.generateKiddushLevanaPlaylist()),
      ),
      _MiscTileItem(
        title: 'הדלקת נרות חנוכה',
        subtitle: 'דינים, ברכות ההדלקה והנרות הללו',
        onTap: () => _openPlaylist(context, 'הדלקת נרות חנוכה', PrayerEngine.generateChanukahCandlesPlaylist()),
      ),
      _MiscTileItem(
        title: 'ברכות מגילת אסתר',
        subtitle: 'דיני המגילה, ברכות לפני ואחרי ושושנת יעקב',
        onTap: () => _openPlaylist(context, 'ברכות מגילת אסתר', PrayerEngine.generateMegillahBlessingsPlaylist()),
      ),
      _MiscTileItem(
        title: 'סדר ספירת העומר',
        subtitle: omerDay > 0 ? 'מוכוון ליום $omerDay לעומר כולל למנצח ואנא בכח' : 'כוונת הספירה, ברכה וכל מ״ט ימי העומר',
        onTap: () => _openPlaylist(
          context,
          omerDay > 0 ? 'ספירת העומר • יום $omerDay' : 'סדר ספירת העומר',
          PrayerEngine.generateSefiratHaOmerPlaylist(omerDay: omerDay),
        ),
      ),
      _MiscTileItem(
        title: 'אבינו מלכנו וסליחות לתעניות',
        subtitle: 'אבינו מלכנו הארוך (עשי״ת ותענית) וסליחות לצומות',
        onTap: () => _openPlaylist(
          context,
          'אבינו מלכנו וסליחות לתעניות',
          PrayerEngine.generateFastDaySelichotPlaylist(jCal),
        ),
      ),
      _MiscTileItem(
        title: 'הלל ומוסף לראש חודש',
        subtitle: 'סדר הלל ומוסף ראש חודש (ללא לולב ועירוב תבשילין)',
        onTap: () => _openPlaylist(
          context,
          'הלל ומוסף לראש חודש',
          const [
            PrayerPage(
              pdfAssetPath: SiddurCatalog.roshChodeshPdf,
              pageNumber: 1,
              sectionLabel: 'סדר הלל',
              fadeTopFraction: 0.292,
            ),
            PrayerPage(pdfAssetPath: SiddurCatalog.roshChodeshPdf, pageNumber: 2, sectionLabel: 'הלל'),
            PrayerPage(pdfAssetPath: SiddurCatalog.roshChodeshPdf, pageNumber: 3, sectionLabel: 'הלל'),
            PrayerPage(pdfAssetPath: SiddurCatalog.roshChodeshPdf, pageNumber: 4, sectionLabel: 'הלל'),
            PrayerPage(pdfAssetPath: SiddurCatalog.roshChodeshPdf, pageNumber: 5, sectionLabel: 'סיום הלל ומוסף לראש חודש'),
            PrayerPage(pdfAssetPath: SiddurCatalog.roshChodeshPdf, pageNumber: 6, sectionLabel: 'מוסף לראש חודש'),
            PrayerPage(pdfAssetPath: SiddurCatalog.roshChodeshPdf, pageNumber: 7, sectionLabel: 'מוסף לראש חודש'),
            PrayerPage(pdfAssetPath: SiddurCatalog.roshChodeshPdf, pageNumber: 8, sectionLabel: 'מוסף לראש חודש'),
            PrayerPage(
              pdfAssetPath: SiddurCatalog.roshChodeshPdf,
              pageNumber: 9,
              sectionLabel: 'סיום מוסף לראש חודש',
              fadeBottomFraction: 0.612,
            ),
          ],
        ),
      ),
      _MiscTileItem(
        title: 'מוסף חול המועד והושענות',
        subtitle: 'תפילות חוה"מ פסח וסוכות וסדר הושענות',
        onTap: () => _showCholHaMoedChooser(context),
      ),
      _MiscTileItem(
        title: 'שבע ברכות וברכת אירוסין',
        subtitle: 'נוסח מלא לחופה ולסעודת חתן וכלה',
        onTap: () => _openDoc(context, 'שבע ברכות וברכת אירוסין', SiddurCatalog.shevaBrachotPdf),
      ),
      _MiscTileItem(
        title: 'ברכות הנהנין ונטילת ידים',
        subtitle: 'לוח ודיני ברכות על מאכל, משקה וריח',
        onTap: () => _openDoc(context, 'סדר ברכת הנהנין', SiddurCatalog.birchotHaNeheninPdf),
      ),
      _MiscTileItem(
        title: 'סדר עירוב תבשילין',
        subtitle: 'נוסח ודיני עירוב כשיו״ט סמוך לשבת',
        onTap: () => _openPlaylist(context, 'סדר עירוב תבשילין', PrayerEngine.generateEruvTavshilinPlaylist()),
      ),
      _MiscTileItem(
        title: 'לימוד יארצייט ואל מלא רחמים',
        subtitle: 'משניות לאבל, תנא דבי אליהו, אשכבה וקדיש',
        onTap: () => _openDoc(context, 'סדר לימוד ואשכבה ליארצייט', SiddurCatalog.yahrzeitAshkavaPdf),
      ),
      _MiscTileItem(
        title: 'תפילת הדרך',
        subtitle: 'נוסח תפילת הדרך ושש זכירות',
        onTap: () => _openPlaylist(
          context,
          'תפילת הדרך',
          const [
            PrayerPage(
              pdfAssetPath: SiddurCatalog.baseShacharitPdf,
              pageNumber: 81,
              sectionLabel: 'תפילת הדרך',
              skipInstruction: 'סיום שש זכירות בראש העמוד, ולאחריו "תפילת הדרך" החל משורה 4',
              fadeTopFraction: 0.14,
            ),
          ],
        ),
      ),
      _MiscTileItem(
        title: 'הגדה של פסח',
        subtitle: 'נוסח האריז״ל ורבינו הזקן לפסח ולהכנה',
        onTap: () => _openDoc(context, 'הגדה של פסח', SiddurCatalog.haggadahPdf),
      ),
      _MiscTileItem(
        title: 'מפתח הסידור המלא',
        subtitle: 'חיפוש מהיר בכל חלקי הסידור והברכות',
        onTap: () {
          if (onSelectIndexEntry != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SiddurIndexScreen(onSelectEntry: onSelectIndexEntry!),
              ),
            );
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TehillimScreen(
                  simulatedDate: simulatedDate,
                  isContinuousScroll: isContinuousScroll,
                  isDevMode: isDevMode,
                ),
              ),
            );
          }
        },
      ),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.bgParchment,
        appBar: AppBar(
          title: const Text('כלים, ברכות ומועדים', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: _primaryColor)),
          backgroundColor: AppTheme.appBarParchment,
          foregroundColor: _primaryColor,
        ),
        body: ListView.separated(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (ctx, i) {
            final item = items[i];
            return InkWell(
              onTap: item.onTap,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderWarm),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                              color: _primaryColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.subtitle,
                            style: const TextStyle(fontSize: 12.5, color: AppTheme.inkSecondary),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_left, color: AppTheme.inkMuted),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _openDoc(BuildContext context, String title, String assetPath) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SiddurScreen(
          customTitle: title,
          customPlaylist: PrayerEngine.generateSimpleDocumentPlaylist(
            assetPath,
            SiddurCatalog.pageCountFor(assetPath),
            sectionLabel: title,
          ),
          isContinuousScroll: isContinuousScroll,
          isDevMode: isDevMode,
          isInIsrael: isInIsrael,
          simulatedDate: simulatedDate,
        ),
      ),
    );
  }

  void _openPlaylist(BuildContext context, String title, List<PrayerPage> playlist) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SiddurScreen(
          customTitle: title,
          customPlaylist: playlist,
          isContinuousScroll: isContinuousScroll,
          isDevMode: isDevMode,
          isInIsrael: isInIsrael,
          simulatedDate: simulatedDate,
        ),
      ),
    );
  }

  void _showCholHaMoedChooser(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Material(
        color: AppTheme.bgParchment,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'חול המועד',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _primaryColor),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.menu_book, color: _goldColor),
                title: const Text('מוסף לשלש רגלים (חול המועד)'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () {
                  Navigator.pop(ctx);
                  _openDoc(context, 'מוסף לחול המועד', SiddurCatalog.musafCholHaMoedPdf);
                },
              ),
              ListTile(
                leading: const Icon(Icons.park_outlined, color: _goldColor),
                title: const Text('סדר הושענות והושענא רבה'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () {
                  Navigator.pop(ctx);
                  _openDoc(context, 'סדר הושענות והושענא רבה', SiddurCatalog.hoshanotPdf);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiscTileItem {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MiscTileItem({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
}
