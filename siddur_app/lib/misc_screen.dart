import 'package:flutter/material.dart';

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

  static const Color _primaryColor = Color(0xFF1A237E);
  static const Color _goldColor = Color(0xFFC5A059);

  @override
  Widget build(BuildContext context) {
    final items = <_MiscTileItem>[
      _MiscTileItem(
        title: 'זמני היום (אדמו״ר הזקן)',
        subtitle: 'עלות, ק"ש, חצות, שקיעה ונרות',
        icon: Icons.access_time_filled,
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
        icon: Icons.auto_stories,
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
        icon: Icons.explore,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CompassScreen()),
        ),
      ),
      _MiscTileItem(
        title: 'סדר קידוש לבנה',
        subtitle: 'ברכת הלבנה ופסוקי השמירה',
        icon: Icons.brightness_3,
        onTap: () => _openDoc(context, 'סדר קידוש לבנה', SiddurCatalog.kiddushLevanaPdf),
      ),
      _MiscTileItem(
        title: 'חנוכה, מגילה וספירת העומר',
        subtitle: 'ברכות הדלקה, ברכות המגילה ונוסח העומר',
        icon: Icons.local_fire_department_outlined,
        onTap: () => _openDoc(context, 'מועדים: חנוכה, מגילה והעומר', SiddurCatalog.chanukahPurimOmerPdf),
      ),
      _MiscTileItem(
        title: 'הלל ומוסף לראש חודש',
        subtitle: 'נוסח הלל ומוסף ראש חודש מלא',
        icon: Icons.auto_awesome,
        onTap: () => _openDoc(context, 'הלל ומוסף לראש חודש', SiddurCatalog.roshChodeshPdf),
      ),
      _MiscTileItem(
        title: 'מוסף חול המועד והושענות',
        subtitle: 'תפילות חוה"מ פסח וסוכות וסדר הושענות',
        icon: Icons.park_outlined,
        onTap: () => _showCholHaMoedChooser(context),
      ),
      _MiscTileItem(
        title: 'שבע ברכות וברכת אירוסין',
        subtitle: 'נוסח מלא לחופה ולסעודת חתן וכלה',
        icon: Icons.favorite_border,
        onTap: () => _openDoc(context, 'שבע ברכות וברכת אירוסין', SiddurCatalog.shevaBrachotPdf),
      ),
      _MiscTileItem(
        title: 'ברכות הנהנין ונטילת ידים',
        subtitle: 'לוח ודיני ברכות על מאכל, משקה וריח',
        icon: Icons.bakery_dining_outlined,
        onTap: () => _openDoc(context, 'סדר ברכת הנהנין', SiddurCatalog.birchotHaNeheninPdf),
      ),
      _MiscTileItem(
        title: 'לימוד יארצייט ואל מלא רחמים',
        subtitle: 'משניות לאבל, תנא דבי אליהו, אשכבה וקדיש',
        icon: Icons.flare_outlined,
        onTap: () => _openDoc(context, 'סדר לימוד ואשכבה ליארצייט', SiddurCatalog.yahrzeitAshkavaPdf),
      ),
      _MiscTileItem(
        title: 'תפילת הדרך',
        subtitle: 'נוסח תפילת הדרך ושש זכירות',
        icon: Icons.directions_car_outlined,
        onTap: () => _openSinglePage(
          context,
          'תפילת הדרך',
          SiddurCatalog.baseShacharitPdf,
          81,
          note: 'תפילת הדרך מופיעה בראש העמוד ולאחריה ג׳ תנועות ושש זכירות',
        ),
      ),
      _MiscTileItem(
        title: 'הגדה של פסח',
        subtitle: 'נוסח האריז״ל ורבינו הזקן לפסח ולהכנה',
        icon: Icons.menu_book_outlined,
        onTap: () => _openDoc(context, 'הגדה של פסח', SiddurCatalog.haggadahPdf),
      ),
      _MiscTileItem(
        title: 'מפתח הסידור המלא',
        subtitle: 'חיפוש מהיר בכל חלקי הסידור והברכות',
        icon: Icons.search,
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
        backgroundColor: const Color(0xFFFAF8F5),
        appBar: AppBar(
          title: const Text('כלים, ברכות ומועדים', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          backgroundColor: _primaryColor,
          foregroundColor: Colors.white,
        ),
        body: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (ctx, i) {
            final item = items[i];
            return InkWell(
              onTap: item.onTap,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5DFD3)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: _goldColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(item.icon, color: _primaryColor, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                            style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_left, color: _goldColor),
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

  void _openSinglePage(
    BuildContext context,
    String title,
    String assetPath,
    int page, {
    String? note,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SiddurScreen(
          customTitle: title,
          customPlaylist: [
            PrayerPage(
              pdfAssetPath: assetPath,
              pageNumber: page,
              sectionLabel: title,
              skipInstruction: note,
            ),
          ],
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
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFCFBF8),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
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
    );
  }
}

class _MiscTileItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _MiscTileItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
}
