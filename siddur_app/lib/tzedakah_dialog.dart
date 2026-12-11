import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_theme.dart';
import 'pdf_manager.dart';

class TzedakahStats {
  final int pendingCoins;
  final int totalSettledCoins;
  final int todayCoins;

  const TzedakahStats({
    this.pendingCoins = 0,
    this.totalSettledCoins = 0,
    this.todayCoins = 0,
  });
}

class TzedakahManager {
  static const String _kPending = 'tzedakah_pending_coins_v1';
  static const String _kSettled = 'tzedakah_total_settled_v1';
  static const String _kTodayDate = 'tzedakah_today_date_v1';
  static const String _kTodayCount = 'tzedakah_today_count_v1';

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  static Future<TzedakahStats> loadStats() async {
    final prefs = await SharedPreferences.getInstance();
    final savedDay = prefs.getString(_kTodayDate);
    final today = _todayKey();
    final todayCount = (savedDay == today) ? (prefs.getInt(_kTodayCount) ?? 0) : 0;

    return TzedakahStats(
      pendingCoins: prefs.getInt(_kPending) ?? 0,
      totalSettledCoins: prefs.getInt(_kSettled) ?? 0,
      todayCoins: todayCount,
    );
  }

  static Future<TzedakahStats> pledgeCoins(int amount) async {
    final prefs = await SharedPreferences.getInstance();
    final currentPending = prefs.getInt(_kPending) ?? 0;
    final settled = prefs.getInt(_kSettled) ?? 0;
    final today = _todayKey();
    final savedDay = prefs.getString(_kTodayDate);
    final currentToday = (savedDay == today) ? (prefs.getInt(_kTodayCount) ?? 0) : 0;

    final nextPending = currentPending + amount;
    final nextToday = currentToday + amount;

    await prefs.setInt(_kPending, nextPending);
    await prefs.setString(_kTodayDate, today);
    await prefs.setInt(_kTodayCount, nextToday);

    return TzedakahStats(
      pendingCoins: nextPending,
      totalSettledCoins: settled,
      todayCoins: nextToday,
    );
  }

  static Future<TzedakahStats> settlePendingToBox() async {
    final prefs = await SharedPreferences.getInstance();
    final pending = prefs.getInt(_kPending) ?? 0;
    final settled = (prefs.getInt(_kSettled) ?? 0) + pending;
    final today = _todayKey();
    final savedDay = prefs.getString(_kTodayDate);
    final currentToday = (savedDay == today) ? (prefs.getInt(_kTodayCount) ?? 0) : 0;

    await prefs.setInt(_kPending, 0);
    await prefs.setInt(_kSettled, settled);

    return TzedakahStats(
      pendingCoins: 0,
      totalSettledCoins: settled,
      todayCoins: currentToday,
    );
  }
}

Future<void> showTzedakahDialog(BuildContext context) async {
  TzedakahStats stats = await TzedakahManager.loadStats();
  if (!context.mounted) return;

  final config = PdfManager.config.tzedakah;
  const primaryColor = AppTheme.inkPrimary;
  const goldColor = AppTheme.accentLeather;

  await showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: const Color(0xFFFCFBF8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: goldColor.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.volunteer_activism, color: primaryColor, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    config.title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: primaryColor),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    config.subtitle,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: goldColor.withValues(alpha: 0.45)),
                    ),
                    child: const Text(
                      '"יהיב פרוטה לעני והדר מצלי" — המנהג לתת צדקה (או להפריש בלי נדר במעקב כאן ולהכניס לקופת הצדקה לאחר התפילה) קודם שחרית וקודם "ויברך דוד".',
                      style: TextStyle(fontSize: 12, color: primaryColor, fontWeight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE5DFD3)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('להכנסה לקופה לאחר התפילה:', style: TextStyle(fontSize: 13)),
                            Text(
                              '${stats.pendingCoins} ₪',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('הופרש היום:', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                            Text(
                              '${stats.todayCoins} ₪  •  סה"כ שולם לקופה: ${stats.totalSettledCoins} ₪',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'סמן סכום להפרשה (בלי נדר):',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: primaryColor),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final amt in [1, 5, 10])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFF3EFE6),
                                foregroundColor: primaryColor,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () async {
                                final next = await TzedakahManager.pledgeCoins(amt);
                                setDialogState(() => stats = next);
                              },
                              child: Text('+$amt ₪', style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (stats.pendingCoins > 0) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: Text('הכנסתי ${stats.pendingCoins} ₪ לקופת הצדקה'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.green.shade800,
                        side: BorderSide(color: Colors.green.shade300),
                      ),
                      onPressed: () async {
                        final settledAmt = stats.pendingCoins;
                        final next = await TzedakahManager.settlePendingToBox();
                        setDialogState(() => stats = next);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text('תזכו למצוות! נרשמו $settledAmt ₪ בקופה.')),
                          );
                        }
                      },
                    ),
                  ],
                  if (config.donateUrl.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: Text(config.donateLabel.isNotEmpty ? config.donateLabel : 'תרומה מקוונת לצדקה'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: goldColor,
                        foregroundColor: primaryColor,
                      ),
                      onPressed: () async {
                        final uri = Uri.tryParse(config.donateUrl);
                        if (uri != null && await canLaunchUrl(uri)) {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('סגור וחזור לתפילה'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
