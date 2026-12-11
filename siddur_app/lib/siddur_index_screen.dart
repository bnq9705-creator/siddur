import 'package:flutter/material.dart';

import 'siddur_catalog.dart';

class SiddurIndexScreen extends StatefulWidget {
  final Future<void> Function(SiddurIndexEntry entry) onSelectEntry;

  const SiddurIndexScreen({
    super.key,
    required this.onSelectEntry,
  });

  @override
  State<SiddurIndexScreen> createState() => _SiddurIndexScreenState();
}

class _SiddurIndexScreenState extends State<SiddurIndexScreen> {
  static const Color _primaryColor = Color(0xFF1A237E);
  static const Color _goldColor = Color(0xFFC5A059);

  String _searchQuery = '';
  SiddurCategory? _selectedCategory;

  IconData _iconForAction(SiddurActionType action) {
    switch (action) {
      case SiddurActionType.shacharit:
      case SiddurActionType.birchotHashachar:
        return Icons.wb_sunny_outlined;
      case SiddurActionType.mincha:
        return Icons.wb_twilight;
      case SiddurActionType.arvit:
      case SiddurActionType.kriatShemaMita:
        return Icons.nights_stay_outlined;
      case SiddurActionType.birkatHamazon:
      case SiddurActionType.meeinShalosh:
      case SiddurActionType.birchotHaNehenin:
      case SiddurActionType.netilatYadayim:
        return Icons.bakery_dining_outlined;
      case SiddurActionType.tehillim:
      case SiddurActionType.tanya:
      case SiddurActionType.shnaimMikraOrTorah:
        return Icons.menu_book;
      case SiddurActionType.zmanim:
        return Icons.access_time;
      case SiddurActionType.compass:
        return Icons.explore_outlined;
      case SiddurActionType.kiddushLevana:
        return Icons.brightness_3;
      case SiddurActionType.chanukahCandles:
        return Icons.local_fire_department_outlined;
      case SiddurActionType.shevaBrachot:
        return Icons.favorite_border;
      case SiddurActionType.tefilatHaDerech:
        return Icons.directions_car_outlined;
      case SiddurActionType.yahrzeitAshkava:
      case SiddurActionType.kelMaleh:
        return Icons.flare_outlined;
      default:
        return Icons.auto_stories_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = SiddurCatalog.indexEntries.where((entry) {
      if (_selectedCategory != null && entry.category != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      return entry.title.toLowerCase().contains(q) ||
          entry.subtitle.toLowerCase().contains(q) ||
          entry.searchKeywords.toLowerCase().contains(q);
    }).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFFAF8F5),
        appBar: AppBar(
          backgroundColor: _primaryColor,
          foregroundColor: Colors.white,
          title: const Text('מפתח הסידור המלא', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        body: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Column(
                children: [
                  TextField(
                    textDirection: TextDirection.rtl,
                    decoration: InputDecoration(
                      hintText: 'חפש תפילה, ברכה, מועד או הלכה (למשל: הלל, לבנה, שבע ברכות)...',
                      prefixIcon: const Icon(Icons.search, color: _primaryColor),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () => setState(() => _searchQuery = ''),
                            )
                          : null,
                      filled: true,
                      fillColor: const Color(0xFFF6F4EE),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: Text(
                            'הכל (${SiddurCatalog.indexEntries.length})',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _selectedCategory == null ? Colors.white : _primaryColor,
                            ),
                          ),
                          selected: _selectedCategory == null,
                          selectedColor: _primaryColor,
                          backgroundColor: const Color(0xFFF3EFE6),
                          onSelected: (_) => setState(() => _selectedCategory = null),
                        ),
                        const SizedBox(width: 8),
                        ...SiddurCategory.values.map((cat) {
                          final sel = _selectedCategory == cat;
                          return Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: ChoiceChip(
                              label: Text(
                                cat.title,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: sel ? Colors.white : _primaryColor,
                                ),
                              ),
                              selected: sel,
                              selectedColor: _primaryColor,
                              backgroundColor: const Color(0xFFF3EFE6),
                              onSelected: (_) => setState(() => _selectedCategory = sel ? null : cat),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'לא נמצאו תוצאות מתאימות במפתח הסידור.',
                        style: TextStyle(fontSize: 15, color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) {
                        final item = filtered[i];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          elevation: 0,
                          color: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: const BorderSide(color: Color(0xFFE7E1D5)),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            leading: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: _goldColor.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(_iconForAction(item.action), color: _primaryColor),
                            ),
                            title: Text(
                              item.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: _primaryColor,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 2),
                                Text(item.subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                                const SizedBox(height: 4),
                                Text(
                                  item.category.title,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: _goldColor,
                                  ),
                                ),
                              ],
                            ),
                            trailing: const Icon(Icons.chevron_left, color: _goldColor),
                            onTap: () => widget.onSelectEntry(item),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
