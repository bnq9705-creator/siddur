import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'zmanim_service.dart';

class ZmanimScreen extends StatefulWidget {
  final DateTime? simulatedDate;
  final bool defaultIsInIsrael;

  const ZmanimScreen({
    super.key,
    this.simulatedDate,
    this.defaultIsInIsrael = true,
  });

  @override
  State<ZmanimScreen> createState() => _ZmanimScreenState();
}

class _ZmanimScreenState extends State<ZmanimScreen> {
  static const Color _primaryColor = AppTheme.inkPrimary;
  static const Color _goldColor = AppTheme.accentLeather;

  late DateTime _selectedDate;
  ZmanimCity? _city;
  DailyZmanimReport? _report;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.simulatedDate ?? DateTime.now();
    _loadInitial();
  }

  Future<void> _loadInitial({bool forceRefresh = false}) async {
    if (mounted && _report == null) {
      setState(() => _isLoading = true);
    }
    _city ??= await ZmanimService.getSelectedCity(defaultIsrael: widget.defaultIsInIsrael);
    final live = await ZmanimService.getZmanimForDate(
      _city!,
      _selectedDate,
      forceRefresh: forceRefresh,
    );
    if (!mounted) return;
    setState(() {
      _report = live;
      _isLoading = false;
    });
    if (live.isFromWeb && _city != null) {
      ZmanimService.getZmanimForDate(
        _city!,
        DateTime.now().add(const Duration(days: 1)),
      );
    }
  }

  Future<void> _pickCity() async {
    final allCities = await ZmanimService.getAllZmanimOrgCities();
    if (!mounted) return;

    final chosen = await showModalBottomSheet<ZmanimCity>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        String query = '';
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final q = query.trim().toLowerCase();
            final filtered = allCities.where((c) {
              if (q.isEmpty) return true;
              return c.nameHe.toLowerCase().contains(q) ||
                  c.cityName.toLowerCase().contains(q) ||
                  c.countryLabel.toLowerCase().contains(q);
            }).toList();

            return Container(
              height: MediaQuery.of(ctx).size.height * 0.80,
              decoration: const BoxDecoration(
                color: Color(0xFFFCFBF8),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Row(
                      children: [
                        Text(
                          'בחירת עיר (${allCities.length} ערים באתר)',
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _primaryColor),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          icon: const Icon(Icons.my_location, size: 18),
                          label: const Text('GPS'),
                          onPressed: () async {
                            final gpsCity = await ZmanimService.detectGpsCity();
                            if (ctx.mounted && gpsCity != null) {
                              Navigator.pop(ctx, gpsCity);
                            } else if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(content: Text('בחר את עירך מתוך רשימת zmanim.org.il')),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      textDirection: TextDirection.rtl,
                      decoration: InputDecoration(
                        hintText: 'חפש כל עיר בארץ או בעולם...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onChanged: (v) => setModalState(() => query = v),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) {
                        final city = filtered[i];
                        final isSel = _city?.continentId == city.continentId &&
                            _city?.cityName == city.cityName;
                        return ListTile(
                          leading: Icon(
                            Icons.location_on,
                            color: isSel ? _goldColor : _primaryColor,
                          ),
                          title: Text(
                            city.nameHe,
                            style: TextStyle(
                              fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                              color: _primaryColor,
                            ),
                          ),
                          subtitle: Text('${city.countryLabel} • zmanim.org.il'),
                          trailing: isSel ? const Icon(Icons.check_circle, color: _goldColor) : null,
                          onTap: () => Navigator.pop(ctx, city),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (chosen != null) {
      await ZmanimService.saveSelectedCity(chosen);
      setState(() {
        _city = chosen;
        _report = null;
        _isLoading = true;
      });
      await _loadInitial(forceRefresh: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    final now = DateTime.now();
    final isToday = _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;
    final nextZman = isToday && report != null && report.isFromWeb ? report.getNextUpcomingZman(now) : null;
    final minAllowedDate = now.subtract(const Duration(days: 7));
    final maxAllowedDate = now.add(const Duration(days: 7));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.bgParchment,
        appBar: AppBar(
          backgroundColor: AppTheme.appBarParchment,
          foregroundColor: _primaryColor,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('זמני היום (אדמו״ר הזקן)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.inkPrimary)),
              if (_city != null)
                Text(
                  '${_city!.nameHe}${report?.isFromWeb == true ? " • zmanim.org.il מדויק" : " • אין חיבור"}',
                  style: const TextStyle(fontSize: 11, color: AppTheme.inkSecondary),
                ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.location_city),
              tooltip: 'בחר עיר',
              onPressed: _pickCity,
            ),
            IconButton(
              icon: const Icon(Icons.calendar_month),
              tooltip: 'בחר תאריך (±7 ימים)',
              onPressed: () async {
                final clampedInitial = _selectedDate.isBefore(minAllowedDate)
                    ? minAllowedDate
                    : (_selectedDate.isAfter(maxAllowedDate) ? maxAllowedDate : _selectedDate);
                final picked = await showDatePicker(
                  context: context,
                  initialDate: clampedInitial,
                  firstDate: minAllowedDate,
                  lastDate: maxAllowedDate,
                );
                if (picked != null && mounted) {
                  setState(() {
                    _selectedDate = picked;
                    _report = null;
                    _isLoading = true;
                  });
                  await _loadInitial();
                }
              },
            ),
          ],
        ),
        body: _isLoading || report == null
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: _primaryColor),
                    SizedBox(height: 12),
                    Text('טוען זמנים מדויקים מ-zmanim.org.il...', style: TextStyle(fontSize: 14)),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: () => _loadInitial(forceRefresh: true),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  children: [
                    // כרטיסיית תאריך עברי, פרשה וזמן קרוב
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.sandCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.borderSand),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            report.hebrewDateFull,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${report.parashaTitle} • ${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                            style: const TextStyle(fontSize: 13, color: AppTheme.inkSecondary),
                          ),
                          if (nextZman != null && nextZman.time != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.borderWarm),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.schedule, color: _goldColor, size: 17),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'הזמן הבא: ${nextZman.titleHe} בשעה ${nextZman.formattedTime}',
                                      style: const TextStyle(
                                        color: AppTheme.inkPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _dateNavChip('אתמול', () async {
                                final prev = _selectedDate.subtract(const Duration(days: 1));
                                if (prev.isBefore(minAllowedDate)) return;
                                setState(() {
                                  _selectedDate = prev;
                                  _report = null;
                                  _isLoading = true;
                                });
                                await _loadInitial();
                              }),
                              const SizedBox(width: 8),
                              _dateNavChip('היום', () async {
                                setState(() {
                                  _selectedDate = DateTime.now();
                                  _report = null;
                                  _isLoading = true;
                                });
                                await _loadInitial();
                              }, active: isToday),
                              const SizedBox(width: 8),
                              _dateNavChip('מחר', () async {
                                final next = _selectedDate.add(const Duration(days: 1));
                                if (next.isAfter(maxAllowedDate)) return;
                                setState(() {
                                  _selectedDate = next;
                                  _report = null;
                                  _isLoading = true;
                                });
                                await _loadInitial();
                              }),
                            ],
                          ),
                        ],
                      ),
                    ),

                    if (report.halachicReminders.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: report.halachicReminders
                            .map((r) => Chip(
                                  backgroundColor: _goldColor.withValues(alpha: 0.16),
                                  side: BorderSide(color: _goldColor.withValues(alpha: 0.4)),
                                  label: Text(
                                    r,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _primaryColor,
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                    ],

                    const SizedBox(height: 14),

                    if (report.isFromWeb) ...[
                      Material(
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: const BorderSide(color: Color(0xFFE5DFD3)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: report.entries.length,
                          separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey.shade200),
                          itemBuilder: (ctx, i) {
                            final e = report.entries[i];
                            final isPassed = isToday && e.time != null && e.time!.isBefore(now);
                            return ListTile(
                              tileColor: e.isHighlighted ? _goldColor.withValues(alpha: 0.08) : null,
                              title: Text(
                                e.titleHe,
                                style: TextStyle(
                                  fontWeight: e.isHighlighted ? FontWeight.bold : FontWeight.w600,
                                  color: isPassed ? Colors.grey : _primaryColor,
                                ),
                              ),
                              subtitle: Text(
                                e.subtitleHe,
                                style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: isPassed
                                      ? Colors.grey.shade200
                                      : (e.isHighlighted ? _primaryColor : const Color(0xFFF3EFE6)),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  e.formattedTime,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: isPassed
                                        ? Colors.grey.shade700
                                        : (e.isHighlighted ? Colors.white : _primaryColor),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'הזמנים מסונכרנים 100% מול אתר zmanim.org.il (בשיטת כ״ק אדמו״ר הזקן) ונשמרים במכשיר.',
                        style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                        textAlign: TextAlign.center,
                      ),
                    ] else
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE5DFD3)),
                        ),
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            const Icon(Icons.wifi_off_rounded, size: 38, color: Colors.deepOrange),
                            const SizedBox(height: 12),
                            const Text(
                              'נדרש חיבור לאינטרנט להצגת זמני היום',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _primaryColor,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'כדי להבטיח דיוק הלכתי מלא ולמנוע טעויות, הזמנים מוצגים אך ורק מתוך הסנכרון הרשמי של אתר zmanim.org.il (ונשמרים אוטומטית במכשיר לאחר הטעינה).',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.45),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () => _loadInitial(forceRefresh: true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _primaryColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              icon: const Icon(Icons.refresh),
                              label: const Text('נסה שוב'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _dateNavChip(String label, VoidCallback onTap, {bool active = false}) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: active ? _goldColor : Colors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? _goldColor : AppTheme.borderWarm),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: active ? Colors.white : AppTheme.inkPrimary,
          ),
        ),
      ),
    );
  }
}
