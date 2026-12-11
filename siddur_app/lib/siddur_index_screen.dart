import 'package:flutter/material.dart';

import 'app_theme.dart';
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
  static const Color _primaryColor = AppTheme.inkPrimary;
  static const Color _goldColor = AppTheme.accentLeather;

  String _searchQuery = '';
  SiddurCategory? _selectedCategory;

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
        backgroundColor: AppTheme.bgParchment,
        appBar: AppBar(
          backgroundColor: AppTheme.appBarParchment,
          foregroundColor: _primaryColor,
          title: const Text('מפתח הסידור המלא', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _primaryColor)),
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
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            title: Text(
                              item.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: _primaryColor,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: 2),
                                Text(item.subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.inkSecondary)),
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
                            trailing: const Icon(Icons.chevron_left, color: AppTheme.inkMuted),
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
